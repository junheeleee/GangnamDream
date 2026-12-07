#!/usr/bin/env python3
"""Check the shared interaction and environment registries against product data."""
from __future__ import annotations

import argparse
from collections import Counter
from copy import deepcopy
import json
import math
from pathlib import Path
import re
import sys

from release_content_inventory import load_event_corpus

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ("scenes/StoryMode.gd", "scenes/fx/StoryPresence.gd")
LANGUAGES = {"ko", "en", "ja", "zh-CN", "zh-TW"}
HOOKS = {"before_choices", "result_start", "after_result", "body_end"}
KINDS = {"pin", "trace", "scan", "sign", "type", "feed", "hold"}


def read(path):
    return json.loads((ROOT / path).read_text())


def background_ids():
    script = (ROOT / "autoloads/ImageRegistry.gd").read_text()
    table = script.split("const BACKGROUNDS = {", 1)[1].split("\n}", 1)[0]
    return set(re.findall(r'^\s*"([^"]+)":', table, re.M))


def literal_counts(ids):
    result = {}
    for path in SOURCES:
        literals = re.findall(r'"([a-z0-9_]+)"', (ROOT / path).read_text())
        result[path] = dict(sorted(Counter(value for value in literals if value in ids).items()))
    return result


def validate_beats(rows, events, strings):
    errors = []
    seen = {}
    homes = read("content/meta/hands_on_locations.json")["home_surfaces"]
    hooks = set()
    chapters = {}
    for row in rows:
        rid, event_id, hook, kind = (row[k] for k in ("id", "event_id", "hook", "kind"))
        event = events.get(event_id)
        if not event or hook not in HOOKS or kind not in KINDS or rid in seen:
            errors.append(f"{rid}: invalid event, hook, kind or duplicate row id")
            continue
        n = len(event.get("choices", []))
        indices = row["choices"]
        if not isinstance(indices, list) or any(type(i) != int or not 0 <= i < n for i in indices):
            errors.append(f"{rid}: invalid choice")
            continue
        if hook == "body_end" and n:
            errors.append(f"{rid}: choice-free body required")
        if indices and hook == "before_choices" and kind != "hold":
            errors.append(f"{rid}: input precedes choice")
        for target in [event_id, *row.get("variants", [])]:
            if target not in events:
                errors.append(f"{rid}: missing shipping variant {target}")
                continue
            target_n = len(events[target].get("choices", []))
            if any(i >= target_n for i in indices):
                errors.append(f"{rid}: unavailable choice in {target}")
            for i in indices or range(max(1, target_n)):
                slot = (target, hook, kind == "hold", i)
                if slot in hooks:
                    errors.append(f"{rid}: overlapping hook")
                hooks.add(slot)
        params = row["params"]
        paths = [v for k, v in params.items() if k.endswith("_path") or k == "result_art"]
        overrides = row.get("event_backdrops", {})
        if set(overrides) - {event_id, *row.get("variants", [])}:
            errors.append(f"{rid}: override outside the row's event family")
        paths += list(overrides.values())
        for choice, path in row.get("choice_backdrops", {}).items():
            if choice not in {str(index) for index in indices}:
                errors.append(f"{rid}: override outside enabled choices")
            paths.append(path)
        if "home_surface" in params:
            family = homes.get(params["home_surface"], {})
            if set(family) != {"gosiwon", "oneroom", "villa", "apartment", "gangnam", "daeun_newlywed_home"}:
                errors.append(f"{rid}: incomplete housing set")
            paths += list(family.values())
        paths += params.get("images", [])
        for path in paths:
            if not path.startswith("res://assets/") or not (ROOT / path[6:]).is_file():
                errors.append(f"{rid}: missing asset {path}")
        if kind == "hold" and (hook != "before_choices" or not isinstance(params.get("seconds"), (int, float))
                               or not 0 < params["seconds"] <= 10):
            errors.append(f"{rid}: invalid hold duration or hook")
        for key, value in params.items():
            if key.endswith("_key") and (value not in strings or set(strings[value]) != LANGUAGES):
                errors.append(f"{rid}: missing locale key {value}")
        month = row["month"]
        if month is not None and (type(month) != int or not 1 <= month <= 60):
            errors.append(f"{rid}: invalid month")
            continue
        echo = row["echo_of"]
        if echo is not None:
            parent = seen.get(echo)
            # The original M01 bank prologue writes the PIN before W4 reads it.
            first_month_pin = kind == "pin" and month == 1 and parent and parent["month"] == 1
            if not parent or parent["kind"] != kind or not month or not parent["month"] or (
                parent["month"] >= month and not first_month_pin
            ):
                errors.append(f"{rid}: invalid echo")
        if month and month > 12:
            slot = row.get("variant_of", rid)
            if slot != rid:
                original = seen.get(slot)
                if not original or "variant_of" in original or any(
                    row.get(key) != original.get(key) for key in ("month", "kind", "hook", "echo_of", "params")
                ):
                    errors.append(f"{rid}: chapter slot must match the original gesture")
            chapters.setdefault((month - 1) // 12 + 1, set()).add((month, slot))
        seen[rid] = row
    for row in seen.values():
        readers = row["readers"]
        if readers or "write_flag" in row["params"]:
            flag = row["params"].get("write_flag")
            consumers = {target for r in seen.values()
                         if flag and r["params"].get("read_flag") == flag and r["kind"] == "pin"
                         for target in [r["event_id"], *r.get("variants", [])]}
            if not flag or row["kind"] != "pin" or not consumers or set(readers) != consumers:
                errors.append(f"{row['id']}: PIN reader mismatch")
        if "read_flag" in row["params"] and not any(
            item["params"].get("write_flag") == row["params"]["read_flag"]
            and row["event_id"] in item["readers"] for item in seen.values()
        ):
            errors.append(f"{row['id']}: orphaned input")
    for chapter, gestures in chapters.items():
        if not 3 <= len(gestures) <= 5:
            errors.append(f"chapter {chapter}: expected 3–5 gestures in an implemented chapter")
        active = {month for month, _ in gestures if month % 12}
        if any({m + 1, m + 2} <= active for m in active):
            errors.append(f"chapter {chapter}: three consecutive months")
    return errors


def validate_presence(scenes, ids):
    errors = []
    if set(scenes) != ids:
        errors.append(f"background coverage: {sorted(set(scenes) ^ ids)}")
    for key, scene in scenes.items():
        if scene["space"] not in {"indoor", "outdoor", "vehicle"}:
            errors.append(f"{key}: invalid space")
        for rect in scene["window"]:
            if len(rect) != 4 or not all(type(v) in (float, int) and math.isfinite(v) for v in rect):
                errors.append(f"{key}: malformed window UV")
                continue
            x, y, w, h = rect
            if min(x, y) < 0 or min(w, h) <= 0 or max(x + w, y + h) > 1:
                errors.append(f"{key}: window outside texture")
        if scene["rain"] and scene["space"] != "outdoor" and not scene["window"]:
            errors.append(f"{key}: indoor rain without a window")
        for layer in [*scene["lights"], *scene["rain"], scene["phone"], scene["dust"]]:
            if layer is not None and (not isinstance(layer, dict) or len(layer.get("uv", [])) != 2
                                      or not all(0 <= v <= 1 for v in layer["uv"])):
                errors.append(f"{key}: invalid layer UV")
        if any(light.get("role") not in {"lamp", "pool", "tube"} for light in scene["lights"]):
            errors.append(f"{key}: unknown light role")
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    rows = read("content/meta/hands_on_beats.json")
    presence = read("content/meta/scene_presence.json")
    events, _, _ = load_event_corpus(ROOT / "content/events")
    ids = background_ids()
    counts = literal_counts(events.keys() | ids)
    baseline = read("tools/experience_grammar_literals.json")
    for event_id in read("content/meta/event_lifecycle.json")["author_only_event_ids"]:
        events.pop(event_id, None)
    strings_path = "locale/hands_on.json"
    strings = read(strings_path) if (ROOT / strings_path).is_file() else {}
    errors = validate_beats(rows, events, strings) + validate_presence(presence, ids)
    # Conditional second-year cuts are resolved after the choice or on a later page.
    contact_places = events["arc_year_one_mark"]["choices"][2].get("contact_backgrounds", {})
    if set(contact_places) != {"cart", "counter"} or any(place not in ids for place in contact_places.values()):
        errors.append("arc_year_one_mark: each in-person contact needs a registered location")
    if events["arc_sangchul_human"]["choices"][3].get("shift_background") not in ids:
        errors.append("arc_sangchul_human: the worked shift needs a registered location")
    for path, actual in counts.items():
        for literal, count in actual.items():
            if count > baseline[path].get(literal, 0):
                errors.append(f"{path}: new product id literal {literal}")
    if errors:
        print("\n".join(errors))
        return 1
    if args.self_test:
        cases = [
            dict(event_id="missing"), dict(choices=[999]), dict(choices=[-1]), dict(kind="new"),
            dict(hook="missing"), dict(echo_of="future"), dict(readers=[]),
            dict(params={"title_key": "missing"}), dict(variants=["missing"]),
            dict(params={"item_path": "res://assets/missing.png"}),
        ]
        for replacement in cases:
            broken = deepcopy(rows)
            broken[0].update(replacement)
            if not validate_beats(broken, events, strings):
                raise AssertionError(replacement)
        for patch in [{"space": "unknown"}, {"rain": [{"uv": [.5,.5]}], "window": []},
                      {"window": [[.9, 0, .4, 1]]}]:
            broken = deepcopy(presence)
            broken["cafe"].update(patch)
            if not validate_presence(broken, ids):
                raise AssertionError(patch)
    print(f"EXPERIENCE_GRAMMAR_CHECK_OK rows={len(rows)} backgrounds={len(ids)} self_test={args.self_test}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
