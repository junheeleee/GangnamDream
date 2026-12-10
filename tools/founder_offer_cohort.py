#!/usr/bin/env python3
"""Conditional founder Monte Carlo over real full-story no-acquisition continuations.

Each control starts at the public new game button. Only a QA copy is instrumented:
the ordinary product draw still consumes its random number, but its acquisition
result stays quiet. Until a simulated first hit this is the matching no-offer
path. A hit accepts the authored acquisition amount and exits. State, calendar,
competing weights and paths without an offer come from the underlying control.
"""
import argparse
from collections import Counter
from pathlib import Path
import json
import random

TARGET = "startup_acquisition_offer"
WEIGHTS = (2.0, 1.0, 0.5, 0.25, 0.15, 0.1, 0.075, 0.05, 0.035, 0.025, 0.015, 0.01)
PREFIX = "FOUNDER_DRAW_OPPORTUNITY "


def instrument(copy: Path):
    if (copy / ".git").exists():
        raise ValueError("Supply an expendable export of the product sources")
    router = copy / "scenes/MainGame.gd"
    manager = copy / "autoloads/EventManager.gd"
    old = f'var drawn: Dictionary = EventManager.select_random_event()\n\treturn drawn.get("id") == "{TARGET}"'
    source = router.read_text()
    assert source.count(old) == 1
    picker = manager.read_text()
    anchor = "var roll = randf() * total"
    assert picker.count(anchor) == 1
    # Limit the observer to this call site. Other random requests retain their exact behavior.
    router.write_text(source.replace(old, 'EventManager.set_meta("founder_cohort_control", true)\n\tEventManager.select_random_event()\n\tEventManager.remove_meta("founder_cohort_control")\n\treturn false'))
    probe = '''if has_meta("founder_cohort_control"):
		var row := {"unit_roll": roll / total, "week": GameState.turn, "net": GameState.get_total_asset_value(), "peak": GameState.peak_asset, "alternatives": {}}
		for i in weighted_events.size():
			if weighted_events[i].id != "startup_acquisition_offer":
				continue
			row["competitors"] = total - float(weights[i])
			row["before"] = 0.0
			for j in i:
				row.before += float(weights[j])
			for trial_weight in WEIGHTS:
				var trial: Dictionary = weighted_events[i].duplicate()
				trial.weight = trial_weight
				row.alternatives[str(trial_weight)] = _effective_weight(trial)
		print("FOUNDER_DRAW_OPPORTUNITY ", JSON.stringify(row))
	'''.replace("in WEIGHTS:", "in " + json.dumps(WEIGHTS) + ":")
    manager.write_text(picker.replace(anchor, anchor + "\n\t" + probe.rstrip()))


def measure(root, folders, count, seed, founder_only=False):
    terms = next(x for x in json.loads((root / "content/events/life_events.json").read_text()) if x["id"] == TARGET)
    payout = terms["choices"][0]["effects"]["money"]
    assert "startup_exit" in terms["choices"][0]["flags"]
    paths = []
    for path in folders:
        trace = list(map(json.loads, (path / "trace.jsonl").read_text().splitlines()))
        log = (path / "engine.log").read_text().splitlines()
        assert trace[0]["kind"] == "run_start" and trace[-1]["kind"] == "run_end" and not trace[-1]["errors"], path
        founded = any(r["event"] == "startup_opportunity" and r["choice"] == 0 and r["founded"] for r in trace)
        draws = [json.loads(x.split(PREFIX)[1]) for x in log if x.startswith(PREFIX)]
        assert len({x["week"] for x in draws}) == len(draws) and (founded or not draws), path
        final = trace[-1]
        paths.append((founded, draws, final))
    samples = [p for p in paths if p[0]] if founder_only else paths
    if not samples:
        raise ValueError("No founder continuations were recorded")
    results = {}
    for weight in WEIGHTS:
        stats = Counter()
        for index in range(count):
            founded, draws, final = samples[index % len(samples)]
            # One independent RNG stream per model game. Identical streams across
            # weights intentionally pair the before and after comparison.
            rng = random.Random(seed + index)
            stats["new_games"] += 1
            stats["founded"] += int(founded)
            terminal_assets = final["total_assets"]
            peak = max(terminal_assets, final["peak_net_won"])
            for row in draws:
                chances = {float(k): v for k, v in row["alternatives"].items()}
                if weight not in chances:
                    continue
                chance = chances[weight] / (row["competitors"] + chances[weight])
                if rng.random() >= chance:
                    continue
                stats["offered"] += 1
                stats["startup_exit"] += 1
                terminal_assets = row["net"] + payout
                peak = max(row["peak"], terminal_assets)
                break
            else:
                stats["startup_exit"] += int(final["ending"] == "startup_exit")
            reached_goal = terminal_assets >= 3_000_000_000
            stats["peak_goal"] += int(peak >= 3_000_000_000)
            stats["goal"] += int(reached_goal)
            stats["founder_goal"] += int(founded and reached_goal)
        results[str(weight)] = dict(stats)
    return {"control_count": len(paths), "control_founded": sum(p[0] for p in paths),
            "eligible_weeks_per_control": [sum(bool(d["alternatives"]) for d in p[1]) for p in paths],
            "counterfactual_control_paths": [str(p) for p in folders], "model_games": count, "founder_only": founder_only,
            "seed": seed, "payout": payout, "weights": results}


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    modes = p.add_subparsers(dest="mode", required=True)
    modes.add_parser("instrument").add_argument("staging_copy", type=Path)
    run = modes.add_parser("measure")
    run.add_argument("controls", type=Path, nargs="+")
    run.add_argument("--games", default=1000, type=int)
    run.add_argument("--seed", default=84426001, type=int)
    run.add_argument("--founder-only", action="store_true", help="Measure exactly N games conditional on founding")
    args = p.parse_args()
    if args.mode == "instrument":
        instrument(args.staging_copy)
    else:
        print(json.dumps(measure(Path(__file__).resolve().parents[1], args.controls, args.games, args.seed, args.founder_only), indent=2))
