"""Exercise the standalone script and every localized production choice history."""
from collections import Counter
from copy import deepcopy
import json
from pathlib import Path
import re
import sys

DATA = Path(__file__).with_name("episode_ko.json")
MEMORIES = {"daeun_supportive", "daeun_guarded", "daeun_understood", "daeun_deflected"}


def render(scene, source, flags):
    def fragment(marker):
        variants = scene["inserts"][marker[1]]
        matches = [v for k, v in variants.items() if k in flags]
        assert len(matches) <= 1, (scene["id"], marker[1])
        return matches[0] if matches else variants.get("default", "")

    text = re.sub(r"\[\[(\w+)\]\]", fragment, source).strip()
    assert text and "[[" not in text and "]]" not in text and "{" not in text.replace("{name}", "")
    return text


def exercise(rows, edition):
    korean = edition in ("app", "ko")
    scenes = {e["id"]: e for e in rows}
    assert len(scenes) == len(rows) == 9
    visited = set()
    totals = Counter()

    def walk(key, flags, affinity, paid, path):
        assert key not in path, (path, key)
        scene = scenes[key]
        body = render(scene, scene["description"], flags)
        if key == "ep4_witness":
            assert ("ep4_spoke" in flags) != ("ep4_water" in flags)
            assert "37" in body
        if key == "ep4_envelope":
            assert "daeun_kept_distance" in flags and "ep4_witness" not in path
            if korean:
                assert ("어, {name} 씨" in body) == ("ep4_signed" in flags)
            assert scene["inserts"]["called"]["ep4_signed" if "ep4_signed" in flags else "default"] in body
        if key == "ep4_bus":
            assert ("ep4_repaired" in flags) == ("ep4_envelope" in path)
            if korean:
                assert ("모금함" in body) == ("ep4_receipt" in flags)
                assert ("봉투" in body) == ("ep4_repaired" in flags)
        for index, choice in enumerate(scene["choices"]):
            visited.add((key, index))
            render(scene, choice["text"], flags)
            outcome = render(scene, choice["result_text"], flags)
            pages = outcome.split("\n\n")
            for cue in ("result_cg_reveal_paragraph", "result_exit_at", "result_portrait_exit_paragraph"):
                assert 0 <= choice.get(cue, 0) < len(pages), (key, index, cue)
            if key == "ep4_envelope" and index == 0:
                if korean:
                    assert ("아직 기억" in outcome) == ("ep4_signed" in flags)
                assert scene["inserts"]["names"]["ep4_signed" if "ep4_signed" in flags else "default"] in outcome
            cast = choice.get("cast_effects", {}).get("daeun", {})
            assert cast.get("stage", "acquaintance") == "acquaintance"
            score = affinity + cast.get("affinity", 0)
            cost = paid - choice.get("effects", {}).get("money", 0)
            seen = flags.union(choice.get("flags", []))
            if key == "ep4_silence" and edition != "app":
                # Production resumes normal play here. StoryScheduleCheck covers
                # the real autumn window, including absent and duplicate visits.
                assert not choice.get("follow_up_event") and "ep4_wait" in seen
                walk("ep4_envelope", seen, score, cost, path + [key])
                continue
            if "follow_up_event" in choice:
                walk(choice["follow_up_event"], seen, score, cost, path + [key])
                continue
            assert {"arc_daeun_met", "arc_daeun_01_seen", "daeun_met", "met_daeun"} <= seen
            assert ("daeun_first_kind" in seen) != ("daeun_kept_distance" in seen)
            assert ("arc_daeun_regular_seen" in seen) == (key != "ep4_envelope")
            if edition != "app":
                assert ("ep4_returned" in seen) == ("ep4_silence" in path)
                assert ("ep4_lunch" in seen) == bool({"daeun_supportive", "daeun_guarded"} & seen)
            expected = 1700 + 1250 * ("ep4_receipt" in seen) + 1100 * ("ep4_water" in seen)
            expected += 5000 * ("daeun_supportive" in seen) + 1500 * ("daeun_guarded" in seen)
            assert cost == expected, (path, index, cost)
            memories = MEMORIES & seen
            assert len(memories) <= 1
            assert (score >= 12) == ("ep4_coin" in seen) == bool(memories)
            totals[next(iter(memories), key)] += 1

    walk("ep4_tuna", set(), 0, 0, [])
    assert len(visited) == sum(len(row["choices"]) for row in rows) == 22
    assert totals == {**{m: 72 for m in MEMORIES}, "ep4_envelope": 24, "ep4_bus": 72}, totals
    print("DAEUN_EP4_CHECK_OK", edition, len(rows), "scenes,", len(visited), "choices,",
          sum(totals.values()), "paths,", len(totals), "outcomes")


def localized(base, translation):
    """Leave the production money, conditions and flags on the Korean rows."""
    assert [r["id"] for r in base] == [r["id"] for r in translation]
    rows = deepcopy(base)
    for row, translated in zip(rows, translation):
        def apply(owner, text, field):
            a, b = owner[field], text[field]
            assert b.strip() and a.count("\n") == b.count("\n"), (row["id"], field)
            assert Counter(re.findall(r"\[\[\w+\]\]", a)) == Counter(re.findall(r"\[\[\w+\]\]", b))
            owner[field] = b
        for field in ("title", "description"):
            apply(row, translated, field)
        assert len(row["choices"]) == len(translated["choices"])
        for i, (choice, other) in enumerate(zip(row["choices"], translated["choices"])):
            for field in ("text", "result_text"):
                apply(choice, other, field)
            if "result_exit_at" in choice:
                assert choice["result_exit_background"] and translated["store_lines"][f"result_exit_caption_{i}"]
        lines = row["store_lines"]
        assert lines.keys() == translated["store_lines"].keys()
        for field in lines:
            apply(lines, translated["store_lines"], field)
            if ":" in field:
                token, flag = field.split(":")
                row.setdefault("inserts", {}).setdefault(token, {})[flag] = lines[field]
    return rows


def validate_quantities(rows, translated, lang):
    # Exercise the actual translation validator, including the condition
    # fragments that are only shown on a subset of the 384 routes.
    from full_game_localization import Leaf, translation_errors

    wrong = {
        ("ep4_witness", "description"): ("37", "38"),
        ("ep4_receipt", "description"): ("12", "13"),
        ("ep4_bus", "choices", 0, "result_text"): ("4,500", "4,501"),
        ("ep4_goal", "description"): ("30", "31"),
        ("ep4_clock", "choices", 0, "text"): ("5", "6") if lang == "ja" else ("五", "六"),
        ("ep4_envelope", "store_lines", "called:ep4_signed"): ("{name}", ""),
    }
    for src, dst in zip(rows, translated):
        def validate(path, source, target):
            leaf = Leaf("events", src["id"], "content/events/daeun_store.json", path, source, "story")
            errors = translation_errors(leaf, lang, target)
            assert not errors, (leaf.id, lang, errors)
            mutation = wrong.pop((src["id"], *path), None)
            if mutation:
                old, new = mutation
                assert old in target, (leaf.id, lang)
                assert translation_errors(leaf, lang, target.replace(old, new, 1)), (leaf.id, lang, new)

        for field in ("title", "description"):
            validate((field,), src[field], dst[field])
        for field in src["store_lines"]:
            validate(("store_lines", field), src["store_lines"][field], dst["store_lines"][field])
        for i, (choice, other) in enumerate(zip(src["choices"], dst["choices"])):
            for field in ("text", "result_text"):
                validate(("choices", i, field), choice[field], other[field])
    assert not wrong


def main():
    exercise(json.loads(DATA.read_text(encoding="utf-8")), "app")
    sys.path.insert(0, str(DATA.parents[1]))
    content = DATA.parents[2] / "content"
    def events(locale):
        return json.loads((content / ("events" + locale) / "daeun_store.json").read_text(encoding="utf-8"))
    base = events("")
    for lang in ("ko", "en", "ja", "zh-CN", "zh-TW"):
        translated = base if lang == "ko" else events("_" + lang)
        exercise(localized(base, translated), lang)
        if lang in ("ja", "zh-CN", "zh-TW"):
            validate_quantities(base, translated, lang)


if __name__ == "__main__":
    main()
