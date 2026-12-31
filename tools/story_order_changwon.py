"""W174–192. Check the displayed answer, its durable index and both sides of the ward door."""
from copy import deepcopy

from story_order_arrival import CONTROLS, with_answers
from story_order_door212 import check_night_recovery
from story_order_spring import campaigns
from story_order_three import check_dates
from story_order_visit import require

PARENT = "88891373293a63473ea9a5ab98a6b7323ee02115b75595b94e8f8763118a028b"
TRAIN = "arc_father_call_on_ktx_number"
BILL = "arc_y4_bill_night"
NOTICE = "arc_y4_father_crisis_contact"
WALK = "arc_y4_father_crisis_stabilized"
LOSS = "arc_father_passing"
ROOF = "arc_year4_close"
WEEKS = {174: (TRAIN,), 181: (BILL, BILL+"_jiyeon", BILL+"_unattached"), 185: (NOTICE,),
         188: (WALK, LOSS), 192: (ROOF, ROOF+"_father_passed")}
IDS = {k for keys in WEEKS.values() for k in keys}


def _records(rows):
    return [[r["turn"], r["event_id"], r["choice_index"], r["changwon"]] for r in rows if "changwon" in r]


def _calendar(name, weeks):
    seen = [(w, k) for w, page in enumerate(weeks, 1) for k in page if k in IDS]
    require([w for w, _ in seen] == [w for w in WEEKS if w <= len(weeks)]
            and all(k in WEEKS[w] for w, k in seen), f"{name}: missing or displaced Changwon scene")
    if seen:
        require((seen[-2][1] == LOSS) == (seen[-1][1] != ROOF),
                f"{name}: wrong New Year's Eve call")


class ChangwonTrace:
    def __init__(self, name):
        self.name = name
        self.live, self.logged = [], []

    def observe(self, kind, week, data):
        if kind == "week_close" and week in WEEKS:
            self.logged.extend(_records(r for r in data["state_after"]["event_log"] if r["turn"] == week))
        if kind != "story_choice":
            return
        delta = data.get("state_delta", {})
        tail = _records(delta.get("event_log", {}).get("appended_tail", []))
        key = data["event_id"]
        if key not in IDS and not tail and "changwon" not in data:
            return
        m, button, stored = data["changwon"], data["authored_index"], data["changwon_choice"]
        require(key in WEEKS.get(week, ()) and type(button) is int and button in range(2 if week in (174,188) else 3)
                and data["display_index"] == button+1 and m["reply"] == str(button)
                and type(stored) is int and tail == [[week, key, stored, m]]
                and data["choice_text"].strip(), f"{self.name}: W{week} choice or receipt")
        target = button
        if week == 181:
            target = (0, 2, 1)[button]
        if week == 185:
            target = 0 if m["path"] == "0" else button
        require(stored == target and m["path"] == ("0" if week == 185 and stored == 0 else ""),
                f"{self.name}: W{week} wrong answer mapping")
        money = delta["scalar"]["changed"].get("money")
        paid = money["after"] - money["before"] if money else 0
        charge = {(181, 0): -487300, (185, 0): -58000}.get((week, stored))
        if charge is not None or key == LOSS:
            require(paid == (charge if charge is not None else stored * 5000000),
                    f"{self.name}: W{week} wrong payment")
        self.live.extend(tail)

    def compare(self, final, choices, expected, night, fingerprint):
        prior, patch = expected
        log = [r for group in final["flags"]["full_story_flow_preview"]["read_receipts"].values() for r in group]
        require(self.live == self.logged == sorted(_records(log)) and fingerprint(self.live) == patch["stamp"],
                f"{self.name}: live and saved Changwon answers differ")
        if self.live:
            train, bill, contact, outcome, year = self.live
            passed = outcome[1] == LOSS
            flags = final["flags"]
            require(flags.get("arc_father_medication_seen") and bool(flags.get("father_passed")) == passed
                    and year[3]["passed"] is passed and (year[1] != ROOF) == passed
                    and bill[3]["clinic"] is bool(flags.get("door212_clinic"))
                    and (not passed or outcome[3]["called"] is (train[2] == 0)),
                    f"{self.name}: medical history, train or winter call changed")
        previous = with_answers(self.name, prior["weeks"], choices, patch["undo"])
        require(fingerprint(previous) == prior["decisions"], f"{self.name}: unrelated change in earlier campaign")
        # Fold reviewed W174+ deltas into the W161 comparison. Preserve the
        # actual W177 desk stamp and the actual later choices in ThreeTrace.
        earlier, base = night
        original = with_answers(self.name, earlier["weeks"], previous, base["undo"])
        undo = {}
        for w in base["undo"].keys() | patch["undo"].keys():
            old = [r for r in original if r[0] == int(w)]
            if old != [r for r in choices if r[0] == int(w)]:
                undo[w] = [r[2] for r in old]
        return earlier, dict(base, undo=undo, three=patch["desk"])


def apply_changwon(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == changes["parent"] == PARENT and prior.keys() == changes["routes"].keys(),
            "wrong campaigns before Changwon")
    result = deepcopy(source)
    result["changwon"] = {}
    result["hp_before_train"] = changes["hp"]
    for name, patch in changes["routes"].items():
        old = prior[name]
        weeks = old["weeks"][:]
        for key in patch["weeks"].keys() | patch["undo"].keys():
            require(str(int(key)) == key and 174 <= int(key) <= len(weeks), f"{name}: unrelated week {key}")
        for key, page in patch["weeks"].items():
            i = int(key)-1
            require(page != weeks[i] and type(page) is list and all(type(k) is str and k for k in page),
                    f"{name}: invalid week {key}")
            weeks[i] = page
        _calendar(name, weeks)
        check_dates(name, source["arrival"][name][0], weeks)
        result["changwon"][name] = (old, patch)
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
        if len(weeks) >= 188:
            status = "father_passed" if LOSS in weeks[187] else "father_alive"
            target["observed"] = sorted(set(old["observed"]) - {"father_alive", "father_passed"} | {status})
    return result


def check_recovery(reference, selections, choices, hp, endings):
    past, health, previous = {}, {}, {}
    for name in CONTROLS:
        prior, changes = reference["changwon"][name]
        past[name] = with_answers(name, prior["weeks"], choices[name], changes["undo"])
        key = "pressure" if name in ("pressure", "rested") else "overtime"
        health[name] = hp[name][:173] + reference["hp_before_train"][key]
        previous[name] = prior["ending"]
    check_night_recovery(reference, selections, past, health, previous)
    for a, b, size, readings, ending in (
        ("pressure", "rested", 230, [60,67,68,69], "ordinary_life"),
        ("overtime", "days_off", 219, [62,69,70,63], "sangchul_reckoning"),
    ):
        require(choices[a] == choices[b] and len(choices[a]) == size
                and [217, "health_checkup_reminder", 0] in choices[a]
                and hp[a] == hp[b] and len(hp[a]) == 240
                and [hp[a][w-1] for w in (161,170,187,240)] == readings
                and endings[a] == endings[b] == ending, f"{a}: different outcomes for the same choices")


def check_controls(source, changes, fingerprint):
    for edit in ({"undo":{"173":[]}}, {"weeks":{"174":[]}}, {"weeks":{"185":[NOTICE,NOTICE]}},
                 {"weeks":{"188":[LOSS,WALK]}}, {"weeks":{"192":[]}}):
        invalid = deepcopy(changes)
        invalid["routes"]["care_s01"].update(edit)
        try:
            apply_changwon(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError("accepted a broken Changwon route")
