#!/usr/bin/env python3
"""Print a 240-week TSV from two verified FullStoryPolicyRun summary files."""

import argparse
import csv
import gzip
import hashlib
import json
from pathlib import Path
import sys


def verified_run(summary_path, commit):
    summary = json.loads(summary_path.read_bytes())
    name = summary["profile_id"]
    if summary_path.name != name + ".summary.json" or summary.get("id") != name:
        raise ValueError(f"{summary_path}: profile identity mismatch")
    if summary.get("engine_verified") is not True or summary.get("errors") or summary.get("candidate_commit") != commit:
        raise ValueError(f"{name}: unsuccessful run or mismatched commit")
    trace_path = summary_path.with_name(name + ".jsonl.gz")
    digest = hashlib.sha256()
    opened = set()
    last = None
    with gzip.open(trace_path, "rb") as stream:
        for line in stream:
            digest.update(line)
            last = json.loads(line)
            if last["candidate_commit"] != commit or last["candidate_dirty"] is not False or last["profile_id"] != name:
                raise ValueError(f"{name}: mixed trace identity")
            if last["record_type"] == "week_open":
                opened.add(last["week"])
    if digest.hexdigest() != summary.get("trace_sha256") or not last or last["record_type"] != "run_end":
        raise ValueError(f"{name}: incomplete or changed trace")
    terminal = last["payload"]
    if terminal["status"] != "pass" or terminal["errors"] or terminal["state_injection_detected"]:
        raise ValueError(f"{name}: invalid terminal receipt")
    flow = terminal["final_state"]["flags"]["full_story_flow_preview"]
    completed = {int(w) for w in flow["completed_turns"]}
    if completed != set(range(1, summary["last_week"] + 1)):
        raise ValueError(f"{name}: discontinuous completion receipts")
    rows = {}
    for week in range(1, 241):
        key = str(week)
        receipts = flow["read_receipts"].get(key, [])
        events = []
        for row in receipts:
            event, choice = row["event_id"], row["choice_index"]
            if row["turn"] != week or type(choice) is not int or choice < 0 or not event:
                raise ValueError(f"{name} week {week}: invalid read receipt")
            events.append(f"{event}:{choice}")
        if week in completed:
            state = "completed"
        elif key in flow.get("routine_receipts", {}) and not events:
            state = "routine_only"
        elif events or week in opened:
            state = "observed"
        else:
            state = "unobserved"
        rows[week] = (state, " ".join(events))
    return name, rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--commit", required=True, help="full source commit SHA")
    parser.add_argument("summaries", type=Path, nargs=2)
    args = parser.parse_args()
    try:
        a, b = [verified_run(path, args.commit) for path in args.summaries]
        if a[0] == b[0]:
            raise ValueError("two different profiles required")
        writer = csv.writer(sys.stdout, delimiter="\t", lineterminator="\n", quoting=csv.QUOTE_NONNUMERIC)
        writer.writerow(["week", "month", a[0] + "_status", a[0] + "_event_id:zero_based_choice",
                         b[0] + "_status", b[0] + "_event_id:zero_based_choice"])
        for week in range(1, 241):
            writer.writerow([week, (week + 3) // 4, *a[1][week], *b[1][week]])
    except (KeyError, ValueError, OSError) as exc:
        parser.exit(1, f"FOREGROUND_WEEKS_ERROR {exc}\n")


if __name__ == "__main__":
    main()
