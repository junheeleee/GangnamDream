"""Exercise every choice history of the isolated Korean first meeting."""
from collections import Counter
import json
from pathlib import Path
import re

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


def main():
    rows = json.loads(DATA.read_text(encoding="utf-8"))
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
            assert ("어, {name} 씨" in body) == ("ep4_signed" in flags)
        if key == "ep4_bus":
            assert ("ep4_repaired" in flags) == ("ep4_envelope" in path)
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
                assert ("아직 기억" in outcome) == ("ep4_signed" in flags)
            cast = choice.get("cast_effects", {}).get("daeun", {})
            assert cast.get("stage", "acquaintance") == "acquaintance"
            score = affinity + cast.get("affinity", 0)
            cost = paid - choice.get("effects", {}).get("money", 0)
            seen = flags.union(choice.get("flags", []))
            if "follow_up_event" in choice:
                walk(choice["follow_up_event"], seen, score, cost, path + [key])
                continue
            assert {"arc_daeun_met", "arc_daeun_01_seen", "daeun_met", "met_daeun"} <= seen
            assert ("daeun_first_kind" in seen) != ("daeun_kept_distance" in seen)
            assert ("arc_daeun_regular_seen" in seen) == (key != "ep4_envelope")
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
    print("DAEUN_EP4_CHECK_OK", len(rows), "scenes,", len(visited), "choices,",
          sum(totals.values()), "paths,", len(totals), "outcomes")


if __name__ == "__main__":
    main()
