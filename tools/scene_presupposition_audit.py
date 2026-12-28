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
      Weekly GATE_WEEK snapshots separately measure authored event prerequisites
      even for events the scheduler never displayed. --all-profiles requires the
      full policy roster. Older logs retain their quote audits without gate rates;
      --all-profiles and --require-gates reject missing gate evidence. A fully sampled zero and a proved contradiction fail;
      zero in a partial window or a positive rate below 5% warn.

The ledger is audit data only; the runtime never reads it.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
import tempfile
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


def choice_exists(event: dict, index: str) -> bool:
    # Receipts use the original zero-based ID, even if an earlier button was hidden.
    return index in {str(i) for i in range(len(event.get("choices", [])))}


def validate_clause(clause: Any, where: str, errors: list[str],
                    known_facts: set[tuple[str, str]], events: dict[str, dict[str, Any]]) -> None:
    if not isinstance(clause, dict):
        errors.append(f"{where}: clause must be an object")
        return
    if "any" in clause:
        if not isinstance(clause["any"], list) or not clause["any"]:
            errors.append(f"{where}: any must be a non-empty list")
            return
        for i, sub in enumerate(clause["any"]):
            validate_clause(sub, f"{where}.any[{i}]", errors, known_facts, events)
        return
    path = clause.get("path")
    if not isinstance(path, str) or not re.fullmatch(
        r"week|turn|month|money|assets|holdings|inventory|housing|job|health|mental|log|flags|seen|chose"
        r"|loans\.[\w-]+|cast\.[\w-]+\.(met|stage)|(?:knows|since)\.[\w-]+", path
    ):
        errors.append(f"{where}: unknown fact path {path!r}")
    elif path == "seen" and clause.get("op") in {"has", "lacks"}:
        event_id = clause.get("value")
        if not isinstance(event_id, str) or event_id not in events:
            errors.append(f"{where}: unknown seen event {event_id!r}")
    elif path.startswith("since.") and path[6:] not in events:
        errors.append(f"{where}: unknown elapsed-time event {path[6:]!r}")
    elif path == "chose" and clause.get("op") in {"has", "lacks"}:
        ref = clause.get("value")
        source, _, index = ref.rpartition(":") if isinstance(ref, str) else ("", "", "")
        if not choice_exists(events.get(source, {}), index):
            errors.append(f"{where}: unknown authored choice {ref!r}")
    elif path.startswith("knows."):
        who = path.split(".", 1)[1]
        fact = clause.get("value")
        if clause.get("op") in {"has", "lacks"} and (not isinstance(fact, str) or (who, fact) not in known_facts):
            errors.append(f"{where}: no authored producer for {who}.{fact}")
    if clause.get("op") in ("in", "not_in") and not isinstance(clause.get("value"), list):
        errors.append(f"{where}: membership choices must be a list")
    if clause.get("op") not in OPS:
        errors.append(f"{where}: unknown op {clause.get('op')!r}")
    if clause.get("op") not in {"truthy", "falsy"} and "value" not in clause:
        errors.append(f"{where}: missing value")


def optional_roots(events: dict[str, dict]) -> set[str]:
    # Load only for a block directive. The schedule parser also uses scalar_test.
    import event_director_audit as director
    import story_schedule

    manifest = json.loads(director.MANIFEST.read_text(encoding="utf-8"))
    followups = director.follow_up_targets(list(events.values()))
    candidates = {eid for eid, event in events.items()
                  if director.is_foreground_random(event, manifest, followups)
                  or director.is_bridge_random(event, manifest, followups)}
    ledger = json.loads((ROOT / "content/meta/rhythm_recall_ledger.json").read_text(encoding="utf-8"))
    candidates.update(row["event_id"] for row in ledger["recalls"])
    fixed = {eid for rows in story_schedule.read().values() for eid in story_schedule.targets(rows)}
    return candidates - fixed


def validate_action(action: Any, event: dict, optional: set[str], where: str, errors: list[str]) -> None:
    if action == "audit_only":
        return
    if action == "block":
        if event["id"] not in optional:
            errors.append(f"{where}: cannot block a fixed or non-optional event")
        return
    verb, _, key = action.partition(":") if isinstance(action, str) else ("", "", "")
    if verb == "hide_choice":
        if not choice_exists(event, key) or len(event["choices"]) < 2:
            errors.append(f"{where}: cannot hide missing or only choice {key!r}")
    elif verb == "variant":
        sources = [event.get("description_if_fact")]
        sources.extend(choice.get("result_text_if_fact") for choice in event.get("choices", []))
        if not key or not any(isinstance(src, dict) and isinstance(src.get(key), str)
                              and src[key].strip() for src in sources):
            errors.append(f"{where}: missing fact variant {key!r}")
    else:
        errors.append(f"{where}: unknown on_fail action {action!r}")


def static_check(ledger: dict[str, Any], events: dict[str, dict[str, Any]]) -> list[str]:
    errors: list[str] = []
    if ledger.get("schema_version") != 1:
        errors.append("schema_version must be 1")
    entries = ledger.get("events")
    if not isinstance(entries, dict):
        return errors + ["events must be an object"]
    known_facts = {pair for pairs in knowledge_sources().values() for pair in pairs}
    optional = None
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
        hidden: dict[str, set[str]] = defaultdict(set)
        for i, check in enumerate(checks):
            where = f"{event_id}.checks[{i}]"
            if not isinstance(check, dict):
                errors.append(f"{where}: check must be an object")
                continue
            action = check.get("on_fail", "audit_only")
            if action == "block" and optional is None:
                optional = optional_roots(events)
            validate_action(action, event, optional or set(), where, errors)
            # A shared failed condition can hide several authored answers at once.
            if isinstance(action, str) and action.startswith("hide_choice:"):
                group = json.dumps(check.get("require"), sort_keys=True)
                hidden[group].add(action.partition(":")[2])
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
                before = len(errors)
                for j, clause in enumerate(req):
                    validate_clause(clause, f"{where}.require[{j}]", errors, known_facts, events)
                if len(errors) == before:
                    weeks, reasons = candidate_calendar({"all": req})
                    if not weeks:
                        errors.append(f"{where}: contradictory quote prerequisite: {', '.join(dict.fromkeys(reasons))}")
        indices = set(map(str, range(len(event.get("choices", [])))))
        if indices and any(indices <= group for group in hidden.values()):
            errors.append(f"{event_id}: one failed condition hides every choice")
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


def dated_record(text: str) -> bool:
    """A dated entry or a page being opened need not be the current month."""
    return bool(re.match(
        r"^(?:[1-9]|1[0-2])월 (?:"
        r"월세 옆에(?:는)? [^.!?]{1,64}라고 적혀 있었다(?:[.]|$)"
        r"|달력을 (?:열어|펴서) [^.!?]{1,64}에 [^.!?]{1,32} 적었다(?:[.]|$))",
        text))


def run_check(ledger: dict[str, Any], runs_dir: Path,
              events: dict[str, dict[str, Any]]) -> dict[str, Any]:
    entries = ledger.get("events", {})
    violations: list[dict[str, Any]] = []
    auto: list[dict[str, Any]] = []
    records: list[dict[str, Any]] = []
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
                    findings = records if dated_record(text) else auto
                    findings.append({"run": log.stem, "week": scene["week"], "event": eid,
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
    return {"violations": violations, "auto": auto, "dated_records": records, "fired": len(fired),
            "scenes_seen": len(seen_events), "unreviewed": unreviewed}


def dedupe(rows: list[dict[str, Any]], keys: tuple[str, ...]) -> list[tuple[tuple, list[str]]]:
    grouped: dict[tuple, list[str]] = defaultdict(list)
    for r in rows:
        grouped[tuple(r[k] for k in keys)].append(f"{r['run']}@W{r['week']}")
    return sorted(grouped.items(), key=lambda kv: -len(kv[1]))


def gate_rules() -> dict[str, dict]:
    doc = json.loads((ROOT / "content/meta/story_rules.json").read_text())
    return {eid: event["logic"]["prerequisites"] for eid, event in doc["events"].items()
            if event.get("logic", {}).get("prerequisites")}


def alternative_branches(all_clauses: list, any_clauses: list) -> list[list[dict]]:
    """One conjunction per alternative. A nested any cannot contradict its siblings."""
    branches = [[]]
    groups = list(all_clauses)
    if any_clauses:
        groups.append({"any": any_clauses})
    for clause in groups:
        alternatives = [[clause]]
        # Expand the alternatives individually instead of treating all as mandatory.
        if "any" in clause:
            alternatives = [branch for sub in clause["any"] for branch in alternative_branches([sub], [])]
        branches = [prior + option for prior in branches for option in alternatives]
    return branches


def scalar_test(value: Any, clause: dict) -> bool:
    op = clause.get("op", "eq")
    expected = clause.get("value")
    if op == "eq":
        return value == expected
    if op == "neq":
        return value != expected
    if op in ("in", "not_in") and isinstance(expected, list):
        return (value in expected) == (op == "in")
    if op in ("gte", "lte"):
        if type(value) not in (int, float) or type(expected) not in (int, float):
            return False
        return value >= expected if op == "gte" else value <= expected
    if op in ("truthy", "falsy"):
        return bool(value) == (op == "truthy")
    return True  # No static deduction for other operand types.


def possible_week(branch: list[dict], week: int) -> bool:
    return all(scalar_test(month_of(week) if c["path"] == "month" else week, c) for c in branch
               if c["path"] in ("week", "turn", "month"))


def contradictory(branch: list[dict]) -> str:
    by_path = defaultdict(list)
    for clause in branch:
        path, op = clause["path"], clause.get("op")
        if path == "flags" and op in ("has", "lacks") and isinstance(clause.get("value"), str):
            # The live evaluator treats membership in flags as a truthy stored flag.
            path = "flags." + clause["value"]
            clause = {"path": path, "op": "truthy" if op == "has" else "falsy"}
        by_path[path].append(clause)
    for path, clauses in by_path.items():
        ops = {c.get("op", "eq") for c in clauses}
        if {"truthy", "falsy"} <= ops:
            return f"{path}: both truthy and falsy"
        for positive, negative in [("has", "lacks"), ("contains", "not_contains")]:
            required = [c["value"] for c in clauses if c.get("op") == positive]
            if any(c["value"] in required for c in clauses if c.get("op") == negative):
                return f"{path}: opposite {positive}/{negative} for the same value"
        values = [c for c in clauses if c.get("op", "eq") in ("eq", "in")]
        if values:
            first = values[0]
            candidates = first["value"] if first.get("op") == "in" else [first["value"]]
            if not isinstance(candidates, list):
                return f"{path}: in requires a list of literal values"
            if not any(all(scalar_test(v, c) for c in clauses) for v in candidates):
                return f"{path}: no compatible literal value"
        lows = [c["value"] for c in clauses if c.get("op") == "gte" and type(c["value"]) in (int, float)]
        highs = [c["value"] for c in clauses if c.get("op") == "lte" and type(c["value"]) in (int, float)]
        if lows and highs:
            lower, upper = max(lows), min(highs)
            if lower > upper:
                return f"{path}: incompatible lower and upper bounds"
            if lower == upper and not all(scalar_test(lower, c) for c in clauses):
                return f"{path}: the only value within bounds is excluded"
    return ""


def candidate_calendar(rule: dict) -> tuple[set[int], list[str]]:
    weeks, reasons = set(), []
    for branch in alternative_branches(rule.get("all", []), rule.get("any", [])):
        reason = contradictory(branch)
        if reason:
            reasons.append(reason)
            continue
        calendar = {w for w in range(1, 241) if possible_week(branch, w)}
        if not calendar:
            reasons.append("no matching week in W1–240")
        weeks.update(calendar)
    return weeks, reasons


def week_ranges(weeks: set[int]) -> list[list[int]]:
    ranges = []
    for week in sorted(weeks):
        if ranges and week == ranges[-1][1] + 1:
            ranges[-1][1] = week
        else:
            ranges.append([week, week])
    return ranges


def early_stop(lines: list[str], profile: str) -> int | None:
    """Require both the live ending and the trace driver's independent success report."""
    receipts = [i for i, line in enumerate(lines) if line.startswith("FACT_EARLY ")]
    if not receipts:
        return None
    if len(receipts) != 1 or sum(line.startswith("FACT_BOOK ") for line in lines) != 1:
        raise ValueError("invalid early ending ledger")
    at = receipts[0]
    receipt = json.loads(lines[at].removeprefix("FACT_EARLY "))
    week, ending = receipt["week"], receipt["ending"]
    if type(week) is not int or not 1 <= week < 240 or not isinstance(ending, str) or not ending:
        raise ValueError("invalid terminal receipt")
    terminal = [i for i, line in enumerate(lines) if line.startswith("FULL_GAME_RUNTIME_TRACE_RUN_OK ")]
    if len(terminal) != 1 or terminal[0] <= at or not at or not lines[at - 1].startswith("FACT_BOOK "):
        raise ValueError("missing or misplaced terminal evidence")
    if any(line.startswith(("GATE_", "STATE ", "CHOICE ", "SURF ")) for line in lines[at+1:]):
        raise ValueError("gameplay after terminal receipt")
    footer = rf"FULL_GAME_RUNTIME_TRACE_RUN_OK profile={re.escape(profile)} weeks={week-1} " \
             rf"story_occurrences=\d+ ending={re.escape(ending)} product_go=HOLD human_density_gate=OPEN terminal_week={week}"
    if not re.fullmatch(footer, lines[terminal[0]].strip()):
        raise ValueError("early ending and trace disagree")
    return week


def gate_observations(path: Path, ids: set[str], digest: str) -> tuple[dict | None, set, set]:
    scope = None
    opened, seen, sampled, done = defaultdict(set), set(), set(), []
    has_surface = False
    last_scene_week = 0
    evidence = []
    with path.open(encoding="utf-8") as stream:
        for line in stream:
            if line.startswith(("FACT_BOOK ", "FACT_EARLY ", "FULL_GAME_RUNTIME_TRACE_RUN_OK ")):
                evidence.append(line)
            elif evidence and line.startswith(("GATE_", "STATE ", "SURF ", "CHOICE ")):
                evidence.append(line)
            # Older native probes sometimes released sound resources after a valid end
            # marker. This specific shutdown diagnostic cannot affect the recorded prose.
            if scope is None and done and re.fullmatch(
                r"ERROR: \d+ resources? still in use at exit \(run with --verbose for details\)\.", line.strip()
            ):
                continue
            if done and line.startswith(("GATE_", "STATE ", "SURF ", "CHOICE ")):
                raise ValueError("gameplay after completion marker")
            if line.startswith(("ERROR:", "SCRIPT ERROR:", "FULL_STORY_POLICY_WATCHDOG", "FULL_GAME_RUNTIME_TRACE_RUN_FAIL")):
                raise ValueError(f"engine error: {line.strip()}")
            if line.startswith("GATE_SCOPE "):
                if scope is not None:
                    raise ValueError("duplicate gate scope")
                scope = json.loads(line[len("GATE_SCOPE "):])
                if scope.get("rules_sha256") != digest or scope.get("events") != sorted(ids):
                    raise ValueError("gate scope differs from current rules")
            elif line.startswith("GATE_WEEK "):
                sample = json.loads(line[len("GATE_WEEK "):])
                week = sample["week"]
                if not scope or not 1 <= week <= scope["end_week"] or not set(sample["open"]) <= ids:
                    raise ValueError("invalid gate observation")
                sampled.add(week)
                for eid in sample["open"]:
                    opened[eid].add(week)
            elif line.startswith("GATE_"):
                raise ValueError("unrecognized gate record")
            elif line.startswith("STATE "):
                state = json.loads(line[6:])
                if not isinstance(state["id"], str) or not state["id"] or type(state["week"]) is not int:
                    raise ValueError("invalid state record")
                if not max(1, last_scene_week) <= state["week"] <= 241:
                    raise ValueError("invalid scene week order")
                last_scene_week = state["week"]
                seen.add(state["id"])
            elif line.startswith("SURF "):
                surf = json.loads(line[5:])
                if not isinstance(surf["id"], str) or not isinstance(surf["text"], str):
                    raise ValueError("invalid surface record")
                has_surface |= surf["id"] in seen
            elif line.strip() == "Y1_DONE":
                done.append(48)
            elif line.startswith("RUN_DONE week="):
                done.append(int(line.split("=")[1]))
            elif line.startswith("FULL_GAME_RUNTIME_TRACE_RUN_OK "):
                terminal = re.search(r"\bending=\S+.*\bterminal_week=(\d+)\s*$", line)
                if not terminal:
                    raise ValueError("invalid terminal ending marker")
                done.append(int(terminal[1]))
    if not seen or not has_surface:
        raise ValueError("log lacks scene and surface evidence")
    if scope is None:
        if len(done) != 1 or not last_scene_week <= done[0] <= 241:
            raise ValueError("legacy log lacks scene evidence or a valid completion marker")
        return None, seen, set()
    stop = early_stop(evidence, path.stem)
    end = scope["end_week"] if stop is None else stop
    if done != [end] or end > scope["end_week"] or last_scene_week > end or max(sampled, default=0) > end:
        raise ValueError("missing or mismatched completion marker")
    missing = set(range(1, end + 1)) - sampled
    if missing:
        raise ValueError(f"missing sampled weeks {week_ranges(missing)}")
    return opened, seen, sampled


def gate_status(observed_weeks: set[int], hits: int, complete: int, total: int) -> str:
    if not observed_weeks:
        return "outside_observation"
    if hits == 0:
        return "zero" if complete == total else "zero_in_sampled_window"
    if hits * 100 < 5 * total:
        return "under_5_percent"
    return "observed_open"


def measure_gates(rules: dict, runs_dir: Path, require_roster: bool, require_gates: bool = False) -> dict:
    errors, runs, legacy = [], {}, []
    ids = set(rules)
    digest = hashlib.sha256((ROOT / "content/meta/story_rules.json").read_bytes()).hexdigest()
    paths = sorted(runs_dir.glob("*.log"))
    if require_roster:
        roster = {p["id"] for p in json.loads((ROOT / "tools/full_story_policy_profiles.json").read_text())["profiles"]}
        actual = {p.stem for p in paths}
        if actual != roster:
            errors.append(f"roster mismatch: missing={sorted(roster - actual)} extra={sorted(actual - roster)}")
    for path in paths:
        try:
            observation = gate_observations(path, ids, digest)
            if observation[0] is None:
                legacy.append(path.stem)
            else:
                runs[path.stem] = observation
        except (ValueError, KeyError, TypeError, AttributeError) as error:
            errors.append(f"{path.stem}: {error}")
    if legacy and (runs or require_roster or require_gates):
        errors.append(f"{len(legacy)} logs lack gate evidence; mixed or strict cohorts require GATE_SCOPE in every log")
    if legacy or errors:
        return {"status": "invalid_input" if errors else "no_gate_evidence", "total_runs": len(paths),
                "validated_runs": len(runs), "legacy_profiles": legacy, "events": {}, "errors": errors}
    rows = {}
    for eid, rule in rules.items():
        calendar, _ = candidate_calendar(rule)
        opened, seen, observed = {}, [], set()
        observed_runs = full_window_runs = 0
        for name, (gates, events, weeks) in runs.items():
            samples = weeks & calendar
            observed |= samples
            observed_runs += bool(samples)
            full_window_runs += samples == calendar
            if eid in events:
                seen.append(name)
            if gates.get(eid, set()) - calendar:
                errors.append(f"{name}/{eid}: live gate outside calculated calendar")
            if gates.get(eid):
                opened[name] = week_ranges(gates[eid])
        # A zero sample outside the recorded calendar cannot demonstrate a locked condition.
        status = gate_status(observed, len(opened), full_window_runs, len(paths))
        rows[eid] = {"candidate_weeks": week_ranges(calendar), "observed_weeks": week_ranges(observed),
                     "unsampled_weeks": week_ranges(calendar - observed), "status": status,
                     "observed_runs": observed_runs, "full_window_runs": full_window_runs,
                     "opened_runs": len(opened) if observed else None, "entered_runs": len(seen),
                     "open_weeks_by_run": opened, "entered_profiles": seen}
    all_weeks = {w for _, _, weeks in runs.values() for w in weeks}
    return {"status": "measured", "predicate": "story_rules.events.*.logic.prerequisites", "rules_sha256": digest,
            "sample_points": ["turn_advanced", "main_drive", "story_entry"],
            "observed_weeks": week_ranges(all_weeks), "total_runs": len(paths),
            "validated_runs": len(runs), "events": rows, "errors": errors}


def fact_reference_self_test() -> None:
    event = {"id": "root", "choices": [{}, {"result_text_if_fact": {"knew": "Already met."}}],
             "description_if_fact": {"met": "Again.", "blank": " "}}
    for action in ("audit_only", "variant:met", "variant:knew", "hide_choice:1"):
        errors: list[str] = []
        validate_action(action, event, set(), "fixture", errors)
        assert not errors, errors
    optional: set[str] = {"root"}
    validate_action("block", event, optional, "fixture", errors)
    assert not errors
    for action in ("block", "variant:missing", "variant:blank", "hide_choice:2", "hide_choice:-1",
                   "hide_choice:01", None, "skip"):
        errors = []
        validate_action(action, event, set(), "fixture", errors)
        assert errors, action
    errors = []
    validate_action("hide_choice:0", {"choices": [{}]}, set(), "fixture", errors)
    assert errors
    source = dict(event, description="Fixture text")
    checks = [{"kind": "time", "quote": "Fixture", "on_fail": f"hide_choice:{i}",
               "require": [{"path": "week", "op": "gte", "value": 2}]} for i in range(2)]
    ledger = {"schema_version": 1, "events": {"root": {"checks": checks, "reviewed": "test"}}}
    assert static_check(ledger, {"root": source}) == ["root: one failed condition hides every choice"]
    checks.pop()
    assert not static_check(ledger, {"root": source})
    for path, op, value, valid in [
        ("since.root", "gte", 2, True), ("since.removed", "gte", 2, False),
        ("chose", "lacks", "root:1", True), ("chose", "lacks", "root:2", False),
        ("chose", "has", "removed:0", False), ("chose", "has", None, False),
        ("knows.friend", "has", "name", True), ("knows.friend", "has", "unknown", False),
    ]:
        errors = []
        validate_clause({"any": [{"path": path, "op": op, "value": value}]},
                        "fixture", errors, {("friend", "name")}, {"root": event})
        assert valid == (not errors), (path, value, errors)


def month_reference_self_test() -> None:
    for text in ("1월 월세 옆에는 새벽 4시 20분이라고 적혀 있었다.",
                 "1월 월세 옆에 ‘아침 조 6시 반’이라고 적혀 있었다.",
                 "10월 달력을 열어 토요일 하나에 주소를 적었다."):
        assert dated_record(text)
    for text in ("1월 월세를 냈다.", "1월 1일. 월세 옆에 ‘6시’라고 적혀 있었다.",
                 "1월 월세 옆에는 금액을 적었다.", "1월 월세 옆에서 만났다. 반장이라고 적혀 있었다.",
                 "1월 달력을 열어 봤다.", "10월 첫째 주. 달력을 열어 토요일 하나에 주소를 적었다.",
                 "13월 월세 옆에는 4시라고 적혀 있었다.", "2026년 1월, 서울"):
        assert not dated_record(text)


def gate_self_test() -> None:
    def clause(path, op, value):
        return {"path": path, "op": op, "value": value}

    high = clause("money", "gte", 100)
    low = clause("money", "lte", 99)
    yes = clause("flags", "has", "contact")
    no = clause("flags", "lacks", "contact")
    jan = clause("month", "eq", 1)
    week5 = clause("turn", "eq", 5)
    week3 = clause("week", "eq", 3)
    assert not candidate_calendar({"all": [high, low]})[0]
    assert not candidate_calendar({"all": [high, clause("money", "lte", 100), clause("money", "neq", 100)]})[0]
    assert not candidate_calendar({"all": [yes, no]})[0]
    assert not candidate_calendar({"all": [yes, clause("flags.contact", "eq", False)]})[0]
    assert not candidate_calendar({"all": [jan, week5]})[0]
    assert candidate_calendar({"all": [high, week3], "any": [low, yes]})[0] == {3}
    assert candidate_calendar({"all": [jan, {"any": [week5, week3]}]})[0] == {3}
    assert gate_status({37}, 0, 54, 54) == "zero"
    assert gate_status({37}, 2, 54, 54) == "under_5_percent"
    assert gate_status({37}, 1, 20, 20) == "observed_open"  # Exactly 5%.
    assert gate_status({37}, 0, 0, 54) == "zero_in_sampled_window"
    assert gate_status(set(), 0, 0, 54) == "outside_observation"
    # A scene that loses scheduler priority still has a measured, open gate.
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "policy.log"
        scope = 'GATE_SCOPE {"events":["candidate"],"end_week":2,"rules_sha256":"test"}'
        sample = 'GATE_WEEK {"week":1,"open":["candidate"]}'
        seen = 'STATE {"id":"higher_priority","week":1}'
        surface = 'SURF {"id":"higher_priority","text":"sample","week":1}'
        second = 'GATE_WEEK {"week":2,"open":[]}'
        def write(*lines):
            path.write_text("\n".join(lines) + "\n")
        write(scope, sample, seen, surface, second, "RUN_DONE week=2")
        opened, exposed, weeks = gate_observations(path, {"candidate"}, "test")
        assert opened["candidate"] == {1} and exposed == {"higher_priority"} and weeks == {1, 2}
        receipt = 'FACT_EARLY {"week":1,"ending":"burnout"}'
        footer = ("FULL_GAME_RUNTIME_TRACE_RUN_OK profile=policy weeks=0 story_occurrences=1 "
                  "ending=burnout product_go=HOLD human_density_gate=OPEN terminal_week=1")
        write(scope, sample, seen, surface, "FACT_BOOK {}", receipt, footer)
        assert gate_observations(path, {"candidate"}, "test")[2] == {1}
        for tail in [(footer,), (receipt, footer), ("FACT_BOOK {}", receipt),
                     ("FACT_BOOK {}", receipt, second, footer),
                     ("FACT_BOOK {}", receipt, footer.replace("burnout", "other")),
                     ("FACT_BOOK {}", receipt, footer.replace("weeks=0", "weeks=1"))]:
            write(scope, sample, seen, surface, *tail)
            try:
                gate_observations(path, {"candidate"}, "test")
            except ValueError:
                continue
            raise AssertionError("incomplete early ending accepted")
        write(scope, sample, seen, surface, "RUN_DONE week=2")
        try:
            gate_observations(path, {"candidate"}, "test")
        except ValueError as error:
            assert "missing sampled weeks" in str(error)
        else:
            raise AssertionError("a missing week was counted as a closed condition")
        write(seen, surface, "RUN_DONE week=96")
        assert gate_observations(path, {"candidate"}, "test")[0] is None
        rules = {"candidate": {"all": [week3]}}
        assert measure_gates(rules, path.parent, False)["status"] == "no_gate_evidence"
        exit_leak = "ERROR: 2 resources still in use at exit (run with --verbose for details)."
        write(seen, surface, "FULL_GAME_RUNTIME_TRACE_RUN_OK profile=test ending=burnout terminal_week=159", exit_leak)
        assert measure_gates(rules, path.parent, False)["status"] == "no_gate_evidence"
        write(seen, surface, exit_leak, "RUN_DONE week=96")
        assert measure_gates(rules, path.parent, False)["errors"]
        write(seen, surface, "RUN_DONE week=96")
        assert measure_gates(rules, path.parent, False, require_gates=True)["errors"]
        digest = hashlib.sha256((ROOT / "content/meta/story_rules.json").read_bytes()).hexdigest()
        fresh = path.with_name("fresh.log")
        fresh.write_text("\n".join([scope.replace("test", digest), sample, seen, surface, second, "RUN_DONE week=2"]))
        assert any("mixed" in error for error in measure_gates(rules, path.parent, False)["errors"])
        fresh.unlink()
        write(seen, surface)
        assert measure_gates(rules, path.parent, False)["status"] == "invalid_input"



def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=Path)
    ap.add_argument("--json", type=Path)
    ap.add_argument("--all-profiles", action="store_true", help="require the complete policy roster")
    ap.add_argument("--require-gates", action="store_true", help="require weekly gate evidence even for a subset of profiles")
    ap.add_argument("--self-test", action="store_true", help="exercise contradictory, alternative and missing observations")
    args = ap.parse_args()
    if (args.require_gates or args.all_profiles) and not args.runs:
        ap.error("--require-gates and --all-profiles require --runs DIR")
    if args.self_test:
        fact_reference_self_test()
        gate_self_test()
        month_reference_self_test()
        print("GATE_REACHABILITY_SELF_TEST_OK")
    ledger = json.loads(LEDGER.read_text(encoding="utf-8"))
    events = load_events()
    errors = static_check(ledger, events)
    rules = gate_rules()
    for eid, rule in rules.items():
        weeks, reasons = candidate_calendar(rule)
        if not weeks:
            errors.append(f"{eid}: contradictory event prerequisite: {', '.join(dict.fromkeys(reasons))}")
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
    try:
        result = run_check(ledger, args.runs, events)
    except (ValueError, KeyError, TypeError, AttributeError) as error:
        ap.error(f"invalid scene evidence: {error}")
    if not result["scenes_seen"]:
        ap.error(f"policy logs contain no scene entries in {args.runs}")
    gates = measure_gates(rules, args.runs, args.all_profiles, args.require_gates)
    result["gate_reachability"] = gates
    print("GATE_SCOPE_RESULT predicate=story_rules.logic.prerequisites "
          f"status={gates['status']} rules={len(rules)} validated_runs={gates['validated_runs']}/{gates['total_runs']}")
    if gates["status"] == "no_gate_evidence":
        print("GATE_EVIDENCE_UNAVAILABLE legacy logs contain no weekly gate samples; quote and automatic audits retained")
    for error in gates["errors"]:
        print("GATE_INPUT_ERROR", error)
    for eid, row in gates["events"].items():
        count = "unobserved" if row["opened_runs"] is None else f"{row['opened_runs']}/{gates['total_runs']}"
        level = {"zero": "ERROR", "zero_in_sampled_window": "WARN", "under_5_percent": "WARN"}.get(row["status"], "INFO")
        print(f"GATE {eid} level={level} status={row['status']} open={count} "
              f"entered={row['entered_runs']} candidate={row['candidate_weeks']} "
              f"sampled={row['observed_weeks']} observed_runs={row['observed_runs']} "
              f"full_window_runs={row['full_window_runs']}")
    if args.json:
        args.json.write_text(json.dumps(result, ensure_ascii=False, indent=1), encoding="utf-8")
    for key, runs in dedupe(result["violations"], ("event", "kind", "quote", "failed")):
        print(f"VIOLATION {key[0]} [{key[1]}] '{key[2]}' :: {key[3]} :: {len(runs)} runs e.g. {runs[0]}")
    for key, runs in dedupe(result["dated_records"], ("event", "detail")):
        print(f"RECORD_MONTH {key[0]} :: {key[1]} :: {len(runs)} runs e.g. {runs[0]}")
    for key, runs in dedupe(result["auto"], ("event", "rule", "detail")):
        print(f"AUTO {key[1]} {key[0]} :: {key[2]} :: {len(runs)} runs e.g. {runs[0]}")
    print(f"SCENE_PRESUPPOSITION_RUNS events={len(ledger['events'])} checks={n_checks} "
          f"fired={result['fired']} scenes_seen={result['scenes_seen']} "
          f"unreviewed={len(result['unreviewed'])} violations={len(result['violations'])} auto={len(result['auto'])}")
    return int(bool(result["violations"] or gates["errors"] or any(
        row["status"] == "zero" for row in gates["events"].values())))


if __name__ == "__main__":
    sys.exit(main())
