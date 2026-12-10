"""Compare live ORDER-846 facts with independently observed scene entries and choices."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path

import scene_presupposition_audit as audit


def check_run(path, events, sources):
    counts = Counter()
    errors = []
    history = {"seen": {}, "chose": set(), "knows": {}}
    indices = defaultdict(set)
    weeks = defaultdict(list)
    lines = path.read_text().splitlines()
    books = [json.loads(line.removeprefix("FACT_BOOK ")) for line in lines if line.startswith("FACT_BOOK ")]
    if len(books) != 1 or not any(line == "Y1_DONE" or line.startswith("RUN_DONE week=") for line in lines):
        return counts, ["missing final ledger or completion marker"]
    for scene in audit.parse_run(path):
        eid = scene["id"]
        weeks[eid].append(scene["week"])
        results = []
        for check in events.get(eid, {}).get("checks", []):
            verdicts = [audit.eval_clause(c, scene["state"], history)[0] for c in check["require"]]
            results.append(verdicts)
            counts["clauses"] += len(verdicts)
        if results != scene["state"].get("fact_verdicts"):
            errors.append(f"W{scene['week']} {eid}: expected {results}, runtime {scene['state'].get('fact_verdicts')}")
        audit.observe(history, scene, sources)
        if scene["choice"] is not None:
            indices[eid].add(scene["choice"])
        counts["entries"] += 1
    facts = books[0].get("scenes", {})
    seen = history["seen"].keys()
    if books[0].get("knows", {}) != history["knows"]:
        errors.append("knowledge ledger differs from observed authored choices")
    for eid in sorted(facts.keys() - seen):
        errors.append(f"unobserved scene in ledger: {eid}")
    if not seen:
        errors.append("no scene entries")
    for eid in seen:
        if eid not in facts:
            errors.append(f"missing visited scene {eid}")
            continue
        row = facts[eid]
        dates = weeks[eid]
        observed = (len(dates), dates[0], dates[-1])
        stored = (row.get("count"), row.get("first_week"), row.get("last_week"))
        if stored != observed:
            errors.append(f"{eid}: observed visits/first/last {observed}, stored {stored}")
        if not indices[eid].issubset(row.get("choices", [])):
            errors.append(f"{eid}: observed {sorted(indices[eid])}, stored {facts[eid]}")
    counts["choices"] += len(history["chose"])
    return counts, errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--all-profiles", action="store_true")
    args = parser.parse_args()
    files = sorted(args.directory.glob("*.log"))
    if not files:
        parser.error("no policy logs")
    if args.all_profiles:
        profiles = json.loads((audit.ROOT / "tools/full_story_policy_profiles.json").read_text())["profiles"]
        if {p["id"] for p in profiles} != {p.stem for p in files}:
            parser.error("incomplete policy roster")
    totals = Counter()
    failures = []
    events = json.loads(audit.LEDGER.read_text())["events"]
    sources = audit.knowledge_sources()
    for path in files:
        counts, errors = check_run(path, events, sources)
        totals.update(counts)
        failures.extend(f"{path.stem}: {error}" for error in errors)
    for error in failures:
        print(error)
    print("STORY_FACT_PARITY_" + ("FAIL" if failures else "OK"), f"runs={len(files)}", dict(totals))
    return bool(failures)


if __name__ == "__main__":
    raise SystemExit(main())
