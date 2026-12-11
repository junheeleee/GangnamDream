#!/usr/bin/env python3
"""Run fresh headless economic/story trajectories until the Nth founder.

The deterministic prefix of seeds includes every non-founder and every ending.
No existing save files or financial states are reused.
"""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import gzip
import json
import os
import secrets
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
MARKER = "FOUNDER_SERIES "


def run_one(seed, args):
    folder = args.out / str(seed)
    folder.mkdir(exist_ok=True)
    receipt = folder / "result.json"
    if receipt.exists():
        return json.loads(receipt.read_text())
    namespace = "GangnamDream_StoryNameplateQA_" + secrets.token_hex(16)
    command = [args.godot, "--headless", "--path", args.project,
               "--script", "res://tools/StoryNameplateBootstrap.gd",
               "--scene", "res://tools/FounderSeries.tscn", "--", str(seed),
               args.profile]
    run = subprocess.run(command, env={**os.environ, "STORY_NAMEPLATE_QA_NAMESPACE": namespace},
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=150, text=True)
    log = folder / "engine.log"
    if log.exists():
        previous = len(list(folder.glob("attempt-*.log"))) + 1
        log.rename(folder / f"attempt-{previous}.log")
    log.write_text(run.stdout)
    rows = [json.loads(line[len(MARKER):]) for line in run.stdout.splitlines() if line.startswith(MARKER)]
    if run.returncode or len(rows) != 1 or any(line.startswith(("ERROR:", "SCRIPT ERROR:", "FOUNDER_SERIES_FAIL"))
                                              for line in run.stdout.splitlines()):
        raise RuntimeError(f"Failed seed {seed}. Review {folder}/engine.log")
    row = rows[0]
    if row["seed"] != seed or not row["ending"] or not row["events"]:
        raise ValueError(f"Incomplete run {seed}")
    if row["offered"] and not row["founded"]:
        raise ValueError(f"Offer before founding for {seed}")
    if row["founded"] and not 97 <= row["found_week"] <= 144:
        raise ValueError(f"Wrong founding date for {seed}")
    if row["offered"] and not row["found_week"] < row["offer_week"] <= row["terminal_week"]:
        raise ValueError(f"Wrong sale date for {seed}")
    path_line = next(l for l in run.stdout.splitlines() if l.startswith("STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR="))
    namespace_path = Path(path_line.split("=", 1)[1])
    if namespace_path.name != namespace or not namespace_path.is_absolute() or namespace_path.is_symlink():
        raise ValueError(f"Unexpected fresh namespace {namespace_path}")
    # This UUID was created by this process. Only discard after a validated receipt.
    shutil.rmtree(namespace_path)
    row["retries"] = len(list(folder.glob("attempt-*.log")))
    receipt.write_text(json.dumps(row) + "\n")
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, required=True, help="disposable imported copy after stage_founder_cohort.py")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--profile", type=Path, required=True)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--start", type=int, default=84426001)
    parser.add_argument("--founders", type=int, default=1000)
    parser.add_argument("--workers", type=int, default=6)
    parser.add_argument("--compare", type=Path, help="compare measured per-seed outcomes with a previous .jsonl or .jsonl.gz")
    args = parser.parse_args()
    if min(args.start, args.founders, args.workers) < 1:
        parser.error("positive start, founders and workers required")
    args.out = args.out.resolve()
    args.project = args.project.resolve()
    args.profile = args.profile.resolve()
    args.out.mkdir(exist_ok=True, parents=True)
    inputs = [args.profile] + [args.project / s for s in (
        "scenes/MainGame.gd", "scenes/StoryMode.gd", "tools/FounderSeries.gd", "tools/FounderReplay.gd",
        "tools/FullGameRuntimeTrace.gd", "tools/FullStoryPolicyRun.gd", "systems/InvestmentSystem.gd",
        "systems/YearOneFilm.gd", "scenes/fx/YearOneInvitation.gd",
        "autoloads/GameState.gd", "autoloads/EventManager.gd", "autoloads/SaveManager.gd",
        "systems/FounderContract.gd", "systems/FullStoryFlow.gd", "systems/InvestBranchBeats.gd", "systems/BranchBeats.gd",
        "content/meta/invest_branch_ledger.json", "content/events/arc_events.json", "content/events/arc_pre_ending.json",
        "content/events/life_events.json", "content/events/drama_events.json", "content/meta/event_director.json")]
    identity = {str(p.relative_to(args.project)) if args.project in p.parents else "profile":
                hashlib.sha256(p.read_bytes()).hexdigest() for p in inputs}
    stamp = args.out / "inputs.json"
    if stamp.exists() and json.loads(stamp.read_text()) != identity:
        parser.error("resume directory uses different inputs")
    stamp.write_text(json.dumps(identity, indent=2) + "\n")
    rows = []
    counts = Counter()
    next_seed = args.start
    summary = args.out / "summary.json"
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        while counts["founded"] < args.founders:
            batch = range(next_seed, next_seed + args.workers)
            for row in pool.map(lambda seed: run_one(seed, args), batch):
                if counts["founded"] == args.founders:
                    break
                rows.append(row)
                counts["new_games"] += 1
                counts["retries"] += row.get("retries", 0)
                counts["founded"] += row["founded"]
                counts["not_founded"] += not row["founded"]
                counts["offered"] += row["offered"]
                counts["startup_exit"] += row["ending"] == "startup_exit"
                counts["startup_exit_founders"] += row["founded"] and row["ending"] == "startup_exit"
                counts["peak_goal_all"] += row["peak"] >= 3_000_000_000
                counts["goal_all"] += row["terminal_assets"] >= 3_000_000_000
                counts["goal_founders"] += row["founded"] and row["terminal_assets"] >= 3_000_000_000
            next_seed += args.workers
            partial = args.out / "summary.tmp"
            partial.write_text(json.dumps({"first_seed":args.start, "last_seed":rows[-1]["seed"],
                                           "target_founders":args.founders, "counts":dict(counts)}, indent=2) + "\n")
            partial.replace(summary)
            print("FOUNDER_SERIES_PROGRESS", dict(counts), flush=True)
    encoded = "".join(json.dumps(row) + "\n" for row in rows).encode()
    (args.out / "games.jsonl").write_bytes(encoded)
    (args.out / "games.jsonl.gz").write_bytes(gzip.compress(encoded, mtime=0))
    if args.compare:
        previous = args.compare.read_bytes()
        if args.compare.suffix == ".gz":
            previous = gzip.decompress(previous)
        expected = [json.loads(line) for line in previous.splitlines()]
        if len(expected) != len(rows):
            raise ValueError("Seed prefix length differs")
        for before, after in zip(expected, rows):
            # Old exports did not record terminal net worth. Compare the original
            # fields, without treating their peak as a closing balance.
            if "terminal_assets" not in before:
                after = {k: v for k, v in after.items() if k != "terminal_assets"}
            # Run-level retry bookkeeping need not match between computers.
            if {k: v for k, v in before.items() if k != "retries"} != {
                k: v for k, v in after.items() if k != "retries"
            }:
                raise ValueError(f"Different trajectory at seed {after['seed']}")
        print("FOUNDER_SERIES_COMPARE_OK", len(rows))


if __name__ == "__main__":
    main()
