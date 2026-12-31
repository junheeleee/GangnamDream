"""Verify the January weekend, preserving both the water answer and the loan."""
from copy import deepcopy

from story_order_arrival import CONTROLS, with_answers
from story_order_changwon import check_recovery as check_winter
from story_order_spring import campaigns
from story_order_visit import require

PARENT = "4c75873daee451e118ea5e8262940a9b298d3ac58b518c377d2b075c4b589679"
TABLE = "arc_y5_first_table"
REPLACED = {TABLE, "arc_y5_first_call", "arc_y5_first_map"}


def _records(rows):
    return [[r["turn"], r["event_id"], r["choice_index"], r["first_day"]] for r in rows if "first_day" in r]


class FirstDayTrace:
    def __init__(self, name):
        self.name = name
        self.live, self.logged = [], []

    def observe(self, kind, week, data):
        if kind == "week_close" and 194 <= week <= 196:
            self.logged.extend(_records(r for r in data["state_after"]["event_log"] if r["turn"] == week))
        if kind != "story_choice":
            return
        delta = data.get("state_delta", {})
        tail = _records(delta.get("event_log", {}).get("appended_tail", []))
        if data["event_id"] not in REPLACED and not tail and "first_day" not in data:
            return
        m, button, loan = data["first_day"], data["authored_index"], data["first_day_choice"]
        require(data["event_id"] == TABLE and 194 <= week <= 196 and not self.live
                and type(button) is int and button in (0, 1) and data["display_index"] == button+1
                and m["reply"] == str(button) and data["choice_text"].strip()
                and type(loan) is int and loan in (0, 1) and len(m["path"]) == 3
                and set(m["path"]) <= {"0", "1"} and m["path"][2] == str(loan)
                and tail == [[week, TABLE, loan, m]], f"{self.name}: wrong weekend answer or loan receipt")
        money = delta["scalar"]["changed"]["money"]
        require(m["funds"] is (money["before"] >= 5_001_700) and (loan or m["funds"])
                and money["before"] - money["after"] == (1700 if loan else 5_001_700),
                f"{self.name}: wrong meal or loan charge")
        self.live.extend(tail)

    def compare(self, final, choices, expected, winter, fingerprint):
        prior, patch = expected
        log = [r for group in final["flags"]["full_story_flow_preview"]["read_receipts"].values() for r in group]
        require(self.live == self.logged == _records(log) and fingerprint(self.live) == patch["stamp"]
                and len(self.live) == int(len(prior["weeks"]) >= 194),
                f"{self.name}: different January encounter in saved game")
        if self.live:
            stamp = self.live[0][-1]
            met = {r["event_id"] for r in log if r["turn"] < 194}
            require(stamp["post"] is bool(met & {"arc_y4_first_room", "arc_y4_first_window", "arc_y4_first_list"})
                    and stamp["store"] is bool(met & {"arc_daeun_01_meet", "ep4_tuna"}),
                    f"{self.name}: invented or missing earlier meeting")
        previous = with_answers(self.name, prior["weeks"], choices, patch["undo"])
        require(fingerprint(previous) == prior["decisions"], f"{self.name}: pre-January answers changed")
        # Keep the live answers for the W194 partner check and later callbacks.
        earlier, base = winter
        original = with_answers(self.name, earlier["weeks"], previous, base["undo"])
        undo = {}
        for w in base["undo"].keys() | patch["undo"].keys():
            old = [r for r in original if r[0] == int(w)]
            if old != [r for r in choices if r[0] == int(w)]:
                undo[w] = [r[2] for r in old]
        return earlier, dict(base, undo=undo)


def apply_first_day(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == changes["parent"] == PARENT and prior.keys() == changes["routes"].keys(),
            "wrong campaigns before the January weekend")
    result = deepcopy(source)
    result["first_day"] = {}
    result["hp_before_weekend"] = changes["hp"]
    for name, patch in changes["routes"].items():
        old = prior[name]
        weeks = old["weeks"][:]
        for key in patch["weeks"].keys() | patch["undo"].keys():
            require(str(int(key)) == key and 194 <= int(key) <= len(weeks), f"{name}: unrelated week {key}")
        for key, page in patch["weeks"].items():
            i = int(key)-1
            require(page != weeks[i] and type(page) is list and all(type(k) is str and k for k in page),
                    f"{name}: invalid week {key}")
            weeks[i] = page
        visits = [(w, k) for w, page in enumerate(weeks, 1) for k in page if k in REPLACED]
        require(visits == ([(194, TABLE)] if len(weeks) >= 194 else []), f"{name}: duplicate or displaced weekend")
        result["first_day"][name] = (old, patch)
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
    return result


def check_recovery(reference, selections, choices, hp, endings):
    past, health, previous = {}, {}, {}
    for name in CONTROLS:
        prior, patch = reference["first_day"][name]
        past[name] = with_answers(name, prior["weeks"], choices[name], patch["undo"])
        key = "pressure" if name in ("pressure", "rested") else "overtime"
        health[name] = hp[name][:193] + reference["hp_before_weekend"][key]
        previous[name] = prior["ending"]
    check_winter(reference, selections, past, health, previous)
    for a, b in (("pressure", "rested"), ("overtime", "days_off")):
        require(choices[a] == choices[b] and hp[a] == hp[b] and len(hp[a]) == 240 and endings[a] == endings[b],
                f"{a}: different outcomes for the same choices")


def check_controls(source, changes, fingerprint):
    for edit in ({"undo":{"193":[]}}, {"weeks":{"194":[]}}, {"weeks":{"194":[TABLE,TABLE]}},
                 {"weeks":{"194":[TABLE],"218":["arc_y5_first_map"]}}):
        invalid = deepcopy(changes)
        invalid["routes"]["care_s01"].update(edit)
        try:
            apply_first_day(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError("accepted a broken January route")
