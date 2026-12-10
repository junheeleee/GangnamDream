#!/usr/bin/env python3
"""Scene presupposition audit (Claude, 2026-12-10).

Every scene's prose assumes things about the run: who Minjun has met, what a
speaker was told, what happened, who is alive, how much money there is, where
he lives, the season. `content/meta/scene_presuppositions.json` records those
assumptions per event with a short Korean quote and a machine clause over the
live state. This tool has two modes:

  static (default): the ledger is well formed, every event exists, and every
      quote still appears in the current Korean event text. A rewrite that
      drops a quote fails here, so the entry must be re-reviewed with the edit.

  --runs DIR: read ConsistencyProbe logs (STATE/SURF/CHOICE lines from real
      policy runs) and evaluate each check at the moment its quote was shown.
      Also runs automatic checks that need no ledger entry (repeat scenes,
      a dead father physically present, season words against the calendar).

The ledger is audit data only; the runtime never reads it.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
LEDGER = ROOT / "content" / "meta" / "scene_presuppositions.json"
EVENT_DIR = ROOT / "content" / "events"

KINDS = {
    "knows",          # a speaker knows a fact about Minjun
    "met",            # treats someone as already met
    "first_meeting",  # treats someone as a stranger
    "happened",       # refers to a past event
    "choice_ref",     # refers to what Minjun chose
    "alive",          # a person is alive / reachable
    "relation",       # relationship stage or distance
    "money",          # cash / assets / debt level
    "possession",     # owns stock, car, item
    "housing",        # where Minjun lives
    "job",            # employment state
    "time",           # season, month, elapsed time
    "body",           # health / injury
    "place",          # physical location continuity
}
OPS = {"eq", "neq", "in", "not_in", "gte", "lte", "has", "lacks", "truthy", "falsy",
       "contains", "not_contains"}

SEASON_BY_MONTH = {12: "winter", 1: "winter", 2: "winter", 3: "spring", 4: "spring",
                   5: "spring", 6: "summer", 7: "summer", 8: "summer", 9: "autumn",
                   10: "autumn", 11: "autumn"}
SEASON_WORDS = {
    "winter": ["입김", "패딩", "겨울비", "눈발", "함박눈", "언 손", "얼어붙", "연탄", "성탄", "크리스마스", "송년"],
    "summer": ["장마(?!차)", "매미", "폭염", "에어컨 바람", "땀에 젖", "반팔", "열대야", "선풍기"],
    "spring": ["벚꽃", "새싹", "꽃샘", "봄비", "봄바람"],
    "autumn": ["단풍", "낙엽", "추석", "가을비"],
}
COMPATIBLE = {
    "winter": {"winter"}, "summer": {"summer"}, "spring": {"spring"}, "autumn": {"autumn"},
}
# Words that legitimately straddle a season boundary month.
BOUNDARY_OK = {3: {"winter"}, 11: {"winter"}, 9: {"summer"}, 6: {"spring"}, 5: {"summer"}, 2: {"spring"}, 12: {"autumn"}, 8: {"autumn"}}


def month_of(week: int) -> int:
    return (week - 1) // 4 % 12 + 1


def load_events() -> dict[str, dict[str, Any]]:
    out: dict[str, dict[str, Any]] = {}
    for path in sorted(EVENT_DIR.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        for event in data if isinstance(data, list) else []:
            if isinstance(event, dict) and event.get("id"):
                out[str(event["id"])] = event
    return out


def strings(value: Any) -> list[str]:
    if isinstance(value, str):
        return [value]
    if isinstance(value, list):
        return [s for v in value for s in strings(v)]
    if isinstance(value, dict):
        return [s for v in value.values() for s in strings(v)]
    return []


def norm(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def validate_clause(clause: Any, where: str, errors: list[str], known_facts=None) -> None:
    if not isinstance(clause, dict):
        errors.append(f"{where}: clause must be an object")
        return
    if "any" in clause:
        if not isinstance(clause["any"], list) or not clause["any"]:
            errors.append(f"{where}: any must be a non-empty list")
            return
        for i, sub in enumerate(clause["any"]):
            validate_clause(sub, f"{where}.any[{i}]", errors, known_facts)
        return
    path = clause.get("path")
    if not isinstance(path, str) or not re.fullmatch(
        r"week|turn|month|money|assets|holdings|inventory|housing|job|health|mental|log|flags|seen|chose"
        r"|loans\.[\w-]+|cast\.[\w-]+\.(met|stage)|(?:knows|since)\.[\w-]+", path
    ):
        errors.append(f"{where}: unknown fact path {path!r}")
    elif path.startswith("knows.") and known_facts is not None:
        who = path.split(".", 1)[1]
        fact = clause.get("value")
        if clause.get("op") in {"has", "lacks"} and (not isinstance(fact, str) or (who, fact) not in known_facts):
            errors.append(f"{where}: no authored producer for {who}.{fact}")
    if clause.get("op") not in OPS:
        errors.append(f"{where}: unknown op {clause.get('op')!r}")
    if clause.get("op") not in {"truthy", "falsy"} and "value" not in clause:
        errors.append(f"{where}: missing value")


def static_check(ledger: dict[str, Any], events: dict[str, dict[str, Any]]) -> list[str]:
    errors: list[str] = []
    if ledger.get("schema_version") != 1:
        errors.append("schema_version must be 1")
    entries = ledger.get("events")
    if not isinstance(entries, dict):
        return errors + ["events must be an object"]
    known_facts = {pair for pairs in knowledge_sources().values() for pair in pairs}
    for event_id, entry in entries.items():
        event = events.get(event_id)
        if event is None:
            errors.append(f"{event_id}: unknown event")
            continue
        text = norm(" ".join(strings(event)))
        if not isinstance(entry.get("reviewed"), str):
            errors.append(f"{event_id}: reviewed date missing")
        checks = entry.get("checks", [])
        if not isinstance(checks, list):
            errors.append(f"{event_id}: checks must be a list")
            continue
        for i, check in enumerate(checks):
            where = f"{event_id}.checks[{i}]"
            if check.get("kind") not in KINDS:
                errors.append(f"{where}: unknown kind {check.get('kind')!r}")
            quote = check.get("quote")
            if not isinstance(quote, str) or len(quote) < 4:
                errors.append(f"{where}: quote must be a Korean phrase of 4+ chars")
            elif norm(quote) not in text:
                errors.append(f"{where}: quote no longer in Korean text: {quote!r}")
            req = check.get("require")
            if not isinstance(req, list) or not req:
                errors.append(f"{where}: require must be a non-empty list")
            else:
                for j, clause in enumerate(req):
                    validate_clause(clause, f"{where}.require[{j}]", errors, known_facts)
    return errors


# ── run mode ─────────────────────────────────────────────────────────────

def parse_run(path: Path) -> list[dict[str, Any]]:
    """Return scene occurrences in order: state at entry, shown text, choice."""
    scenes: list[dict[str, Any]] = []
    current: dict[str, Any] | None = None
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("STATE "):
            state = json.loads(line[6:])
            current = {"id": state["id"], "week": state["week"], "state": state,
                       "texts": [], "cast": set(), "channel": set(), "choice": None}
            scenes.append(current)
        elif line.startswith("SURF ") and current is not None:
            surf = json.loads(line[5:])
            if surf.get("id") == current["id"]:
                current["texts"].append(norm(surf.get("text", "")))
                for c in surf.get("choices") or []:
                    current["texts"].append(norm(c))
                current["cast"].update(surf.get("cast") or [])
                if surf.get("channel"):
                    current["channel"].add(surf["channel"])
        elif line.startswith("CHOICE ") and current is not None:
            ch = json.loads(line[7:])
            if ch.get("id") == current["id"]:
                current["choice"] = ch.get("choice")
    return scenes


def knowledge_sources() -> dict[tuple[str, int], list[tuple[str, str]]]:
    rules = json.loads((ROOT / "content/meta/story_rules.json").read_text())["events"]
    return {
        (eid, int(index)): [(fact["who"], fact["fact"]) for fact in choice["facts"]["establish"]]
        for eid, event in rules.items()
        for index, choice in event.get("choices", {}).items()
        if choice.get("facts", {}).get("establish")
    }


def observe(history, scene, sources):
    eid, week, choice = scene["id"], scene["week"], scene["choice"]
    history["seen"].setdefault(eid, week)
    if choice is None or choice < 0:
        return
    history["chose"].add(f"{eid}:{choice}")
    for who, fact in sources.get((eid, choice), []):
        history["knows"].setdefault(who, {}).setdefault(fact, week)


def resolve(path: str, state: dict[str, Any], history: dict[str, Any]) -> Any:
    if path == "seen":
        return history["seen"]
    if path == "chose":
        return history["chose"]
    if path == "turn":
        return state["week"]
    if path.startswith("since."):
        first = history["seen"].get(path[6:])
        return None if first is None else state["week"] - first
    if path.startswith("knows."):
        return history["knows"].get(path[6:], {})
    if path == "month":
        return month_of(int(state["week"]))
    if path == "flags":
        return state.get("flags", [])
    node: Any = state
    for part in path.split("."):
        if isinstance(node, dict):
            node = node.get(part)
        else:
            return None
    return node


def flag_set(flags: list[str]) -> dict[str, str]:
    out = {}
    for f in flags:
        k, _, v = f.partition("=")
        out[k] = v or "true"
    return out


def eval_clause(clause: dict[str, Any], state: dict[str, Any], history: dict[str, Any]) -> tuple[bool, str]:
    if "any" in clause:
        notes = []
        for sub in clause["any"]:
            ok, note = eval_clause(sub, state, history)
            if ok:
                return True, ""
            notes.append(note)
        return False, " / ".join(notes)
    path, op, want = clause["path"], clause["op"], clause.get("value")
    got = resolve(path, state, history)
    if path == "flags":
        fs = flag_set(got or [])
        if op == "has":
            ok = want in fs
        elif op == "lacks":
            ok = want not in fs
        else:
            ok = False
        return ok, f"flags {op} {want}"
    if op == "eq":
        ok = got == want
    elif op == "neq":
        ok = got != want
    elif op == "in":
        ok = got in want
    elif op == "not_in":
        ok = got not in want
    elif op == "gte":
        ok = got is not None and float(got) >= float(want)
    elif op == "lte":
        ok = got is not None and float(got) <= float(want)
    elif op == "has":
        ok = got is not None and want in got
    elif op == "lacks":
        ok = got is None or want not in got
    elif op in ("contains", "not_contains"):
        items = got if isinstance(got, list) else [got or ""]
        found = any(str(want) in str(item) for item in items)
        ok = found if op == "contains" else not found
    elif op == "truthy":
        ok = bool(got)
    elif op == "falsy":
        ok = not got
    else:
        ok = False
    shown = got if not isinstance(got, (list, set)) else "[list]"
    return ok, f"{path} {op} {want} (actual {shown})"


def run_check(ledger: dict[str, Any], runs_dir: Path,
              events: dict[str, dict[str, Any]]) -> dict[str, Any]:
    entries = ledger.get("events", {})
    violations: list[dict[str, Any]] = []
    auto: list[dict[str, Any]] = []
    fired = Counter()
    seen_events: Counter = Counter()
    sources = knowledge_sources()
    for log in sorted(runs_dir.glob("*.log")):
        scenes = parse_run(log)
        history = {"seen": {}, "chose": set(), "knows": {}}
        count = Counter()
        for scene in scenes:
            eid, state = scene["id"], scene["state"]
            seen_events[eid] += 1
            shown = " ".join(scene["texts"])
            count[eid] += 1
            if count[eid] == 2 and "cooldown" not in events.get(eid, {}):
                auto.append({"run": log.stem, "week": scene["week"], "event": eid,
                             "rule": "repeat", "detail": "scene entered twice in one run"})
            flags = flag_set(state.get("flags", []))
            if "father_passed" in flags and "father" in scene["cast"] and "in_person" in scene["channel"]:
                auto.append({"run": log.stem, "week": scene["week"], "event": eid,
                             "rule": "dead_present", "detail": "father in person after father_passed"})
            month = month_of(int(scene["week"]))
            season = SEASON_BY_MONTH[month]
            for s, words in SEASON_WORDS.items():
                if s == season or s in BOUNDARY_OK.get(month, set()):
                    continue
                for w in words:
                    if re.search(w, shown):
                        auto.append({"run": log.stem, "week": scene["week"], "event": eid,
                                     "rule": "season", "detail": f"'{w}' ({s}) in month {month}"})
            for text in scene["texts"]:
                m = re.match(r"(?:\d{4}년 )?(\d{1,2})월[ ,.]", text)
                if m and int(m.group(1)) != month:
                    auto.append({"run": log.stem, "week": scene["week"], "event": eid,
                                 "rule": "month_word", "detail": f"text opens with {m.group(1)}월 in month {month}"})
            for check in entries.get(eid, {}).get("checks", []):
                if norm(check["quote"]) not in shown:
                    continue
                fired[(eid, check["quote"])] += 1
                for clause in check["require"]:
                    ok, note = eval_clause(clause, state, history)
                    if not ok:
                        violations.append({"run": log.stem, "week": scene["week"], "event": eid,
                                           "kind": check["kind"], "quote": check["quote"], "failed": note})
            observe(history, scene, sources)
    unreviewed = sorted(e for e in seen_events if e not in entries)
    return {"violations": violations, "auto": auto, "fired": len(fired),
            "scenes_seen": len(seen_events), "unreviewed": unreviewed}


def dedupe(rows: list[dict[str, Any]], keys: tuple[str, ...]) -> list[tuple[tuple, list[str]]]:
    grouped: dict[tuple, list[str]] = defaultdict(list)
    for r in rows:
        grouped[tuple(r[k] for k in keys)].append(f"{r['run']}@W{r['week']}")
    return sorted(grouped.items(), key=lambda kv: -len(kv[1]))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=Path)
    ap.add_argument("--json", type=Path)
    args = ap.parse_args()
    ledger = json.loads(LEDGER.read_text(encoding="utf-8"))
    events = load_events()
    errors = static_check(ledger, events)
    if errors:
        for e in errors:
            print("ERROR", e)
        print(f"SCENE_PRESUPPOSITION_AUDIT_FAIL errors={len(errors)}")
        return 1
    n_checks = sum(len(v.get("checks", [])) for v in ledger["events"].values())
    if not args.runs:
        print(f"SCENE_PRESUPPOSITION_AUDIT_OK events={len(ledger['events'])} checks={n_checks}")
        return 0
    if not any(args.runs.glob("*.log")):
        ap.error(f"no policy logs in {args.runs}")
    result = run_check(ledger, args.runs, events)
    if not result["scenes_seen"]:
        ap.error(f"policy logs contain no scene entries in {args.runs}")
    if args.json:
        args.json.write_text(json.dumps(result, ensure_ascii=False, indent=1), encoding="utf-8")
    for key, runs in dedupe(result["violations"], ("event", "kind", "quote", "failed")):
        print(f"VIOLATION {key[0]} [{key[1]}] '{key[2]}' :: {key[3]} :: {len(runs)} runs e.g. {runs[0]}")
    for key, runs in dedupe(result["auto"], ("event", "rule", "detail")):
        print(f"AUTO {key[1]} {key[0]} :: {key[2]} :: {len(runs)} runs e.g. {runs[0]}")
    print(f"SCENE_PRESUPPOSITION_RUNS events={len(ledger['events'])} checks={n_checks} "
          f"fired={result['fired']} scenes_seen={result['scenes_seen']} "
          f"unreviewed={len(result['unreviewed'])} violations={len(result['violations'])} auto={len(result['auto'])}")
    return 1 if result["violations"] else 0


if __name__ == "__main__":
    sys.exit(main())
