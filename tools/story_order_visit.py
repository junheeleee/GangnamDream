"""Check a reviewed family episode against the previous calendar. No baseline writes."""
from __future__ import annotations
from copy import deepcopy
from story_order_door import MEAL, CALL, WARD, PHONE, CLOSE, EVENTS, CONFESSION, DOCUMENT

PARENT = "4511d291217fdbe74220abf86f25061c3630979a8f6b79b684e01363d8d3a50f"


def require(cond, message):
    if not cond:
        raise ValueError(message)


def changed_route(label, original, diff):
    """All unchanged weeks come from the accepted autumn and older references."""
    weeks = deepcopy(original["weeks"])
    duration = diff["closed"]
    require(type(duration) is int and 112 <= duration <= 240, f"{label}: incomplete campaign")
    weeks = weeks[:duration] + [None] * max(0, duration - len(weeks))
    for key, scenes in diff["weeks"].items():
        w = int(key)
        require(str(w) == key and 89 <= w <= duration and weeks[w-1] != scenes
                and type(scenes) is list and all(type(e) is str and e for e in scenes),
                f"{label}: invalid change to W{key}")
        weeks[w-1] = scenes
    require(None not in weeks, f"{label}: missing intervening weeks")
    answers = diff["visit"]
    require(type(answers) is list and len(answers) == 6, f"{label}: unrecorded visit")
    meal, travel, door, mother, phone, diary = answers
    require(all(type(x) is int and x in range(y)
                for x, y in zip((meal, travel, door, phone, diary), (2, 4, 4, 2, 3)))
            and (mother is None if door == 3 else type(mother) is int and mother in (0, 1)),
            f"{label}: reply without entering or invalid visit")
    day = 92 if travel == 2 else 91
    expected = [(89, MEAL), (89, CALL), (day, WARD), (96, PHONE), (96, CLOSE),
                (100, DOCUMENT) if door == 3 else (112, CONFESSION)]
    valid = {*EVENTS, DOCUMENT, CONFESSION, "arc_y2_hospital_door"}
    require([(w, k) for w, rows in enumerate(weeks, 1) for k in rows if k in valid] == expected
            and weeks[95][:3] == [PHONE, CLOSE, "arc_year2_scene"],
            f"{label}: missing father or notebook sequence")
    require(weeks[88][:2] == [MEAL, CALL] and weeks[day-1][0] == WARD,
            f"{label}: another event displaced the family")
    parcel = "arc_y2_autumn_package"
    require([w for w, ids in enumerate(weeks,1) for eid in ids if eid == parcel]
            == ([92] if parcel in original["weeks"][91] else []),
            f"{label}: parcel added, lost or duplicated")
    if day == 92 and parcel in weeks[91]:
        require(weeks[91][:2] == [WARD, parcel], f"{label}: delivered before the visit")
    early = duration < 240
    sale = diff["ending"] == "startup_exit"
    require(early == (sale or diff["ending"] == "burnout") and ("terminal" in diff) == early,
            f"{label}: terminal boundary")
    if early:
        require(isinstance(diff["terminal"],list) and all(type(e) is str and e for e in diff["terminal"]),
                f"{label}: terminal events")
        if sale:
            require(diff["terminal"] == ["startup_acquisition_offer"], f"{label}: missing acquisition")
    route = dict(original, weeks=weeks, ending=diff["ending"], decisions=diff["decisions"], observed=diff["observed"])
    if early:
        route["terminal"] = diff["terminal"]
    else:
        route.pop("terminal",None)
    return route



def check_family_controls(previous, data):
    """Mutate one field at a time without changing the recording or its signature."""
    campaigns = data["campaigns"]
    def case(column, value):
        return next(k for k in previous["routes"] if campaigns[k]["visit"][column] == value)

    sent, outside, inside = case(1, 2), case(2, 3), case(2, 0)
    for name, mutate in (
        (sent, lambda d: d["weeks"].update({"88": [WARD]})),
        (sent, lambda d: d["weeks"].update({"91": [WARD]})),
        (sent, lambda d: d["weeks"].update({"92": ["arc_y2_autumn_package", WARD]})),
        (sent, lambda d: d["weeks"].update({"92": [WARD]})),
        (sent, lambda d: d["visit"].__setitem__(1, 1)),
        (outside, lambda d: d["visit"].__setitem__(3, 0)),
        (outside, lambda d: d["weeks"].update({"100": [CONFESSION]})),
        (inside, lambda d: d["weeks"].update({"96": [CLOSE, PHONE, "arc_year2_scene"]})),
        (inside, lambda d: d["weeks"].update({"112": [DOCUMENT]})),
        (inside, lambda d: d["visit"].__setitem__(3, False)),
    ):
        row = deepcopy(campaigns[name])
        mutate(row)
        try:
            changed_route(name, previous["routes"][name], row)
        except ValueError:
            continue
        raise ValueError(f"{name}: accepted a contradictory hospital visit")


CHASE_ID = "gamble_chase_job"
WARNING = "drama_burnout_warning"
ALTERNATES = ("pressure", "rested")


def recovery_cases(profiles, selections):
    original = next(p for p in profiles if p["id"] == CHASE_ID)
    if ("choice_overrides" in original or WARNING in selections or len(selections) != 67
            or selections.get("drama_startup_offer") != [98, 1] or any(
                type(week) is not int or not 91 <= week <= 170 or type(index) is not int or index < 0
                for week, index in selections.values())):
        raise ValueError("wrong inputs for the independent warning comparison")
    result = {}
    for answer, key in enumerate(ALTERNATES, 1):
        row = deepcopy(original)
        row["choice_overrides"] = {k: {"index": i, "selection_mode": "direct"}
                                   for k, (_, i) in selections.items()}
        row["choice_overrides"][WARNING] = {"index": answer, "selection_mode": "direct"}
        result[key] = row
    return result


def check_recovery(decisions, choices, hp, endings):
    a, b = (choices[k] for k in ALTERNATES)
    # The original pair now finish without seeing the warning. Retain both
    # recorded profiles, including the answers that did not get used.
    require(len(a) == 230 and a == b and all(k != WARNING for _, k, _ in a),
            "different replies in the original control without a warning")
    selected = [(key, index) for _, key, index in a if key in decisions]
    missed = set(decisions).difference(k for k, _ in selected)
    require(len(selected) == 64 and missed == {
                "age_35_checkpoint", "arc_y4_family_table_missed",
                "arc_jiyeon_05_epilogue", "arc_jiyeon_year3"}
            and all(i == decisions[k][1] for k, i in selected), "prior response not preserved")
    left, right = (hp[k] for k in ALTERNATES)
    require(len(left) == 240 and left == right and left[212:214] == [44, 56]
            and all(endings[key] == "sangchul_reckoning" for key in ALTERNATES),
            "changed health on the two original controls")

    # Defer the same health check on both sides. The first difference must
    # be the response to the warning, not money or a prior story choice.
    pair = ("overtime", "days_off")
    a, b = (choices[k] for k in pair)
    require(a[:181] == b[:181] and a[181:182] == [[167, WARNING, 1]]
            and b[181:182] == [[167, WARNING, 2]], "expected identical choices until W167")
    selected = [(key, index) for _, key, index in a[:181] if key in decisions]
    require(len(selected) == 61 and all(i == decisions[k][1] for k, i in selected),
            "wrong responses before the warning")
    left, right = (hp[k] for k in pair)
    require(left[:166] == right[:166] and left[165:170] == [21, 15, 10, 8, 6]
            and right[165:170] == [21, 32, 33, 34, 35], "changed recovery at W167")
    require(len(left) == 212 and len(right) == 240 and left[-1] == 1 and right[211] == 58
            and endings["overtime"] == "burnout" and endings["days_off"] == "sangchul_reckoning",
            "push through and rest must lead to different outcomes")
