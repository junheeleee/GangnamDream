"""Verify the return, venue and wedding against the same player's prior choices."""
from copy import deepcopy

from story_order_arrival import SEOUL, CONTROLS, with_answers
from story_order_spring import campaigns
from story_order_visit import require

PARENT = "4be18987c08c851b62060fdf1ee2dfc5c1f89ce00e42b0c150c6fe10e50674fb"
HOUSE = "arc_jiyeon_year5_return"
MEAL = "arc_jiyeon_wedding_gap_decision"
NIGHT = "arc_jiyeon_wedding_night_choice"
WEEKS = {HOUSE: 197, MEAL: 199, NIGHT: 203}
OLD = {"arc_jiyeon_wedding_gap", "arc_jiyeon_wedding_guest_list", "arc_jiyeon_wedding_night",
       "arc_jiyeon_wedding_night_window", "arc_jiyeon_wedding_night_glass"}


def charge(name, event, index, delta):
    if event != MEAL:
        return
    cash = delta["scalar"]["changed"].get("money", {})
    row = delta["event_log"]["appended_tail"][-1]
    loan = row.get("year_five_payment", {}).get("gap", 0)
    require(cash.get("before", 0) - cash.get("after", 0) + loan == (20_000_000, 168_000)[index],
            f"{name}: venue cost and loan do not reconcile")


def check_guest(name, rows, choices, flags):
    require([150, SEOUL, 0] in choices and flags.get("jiyeon_exam_accepted"), f"{name}: missing invitation")
    accepted = rows[0][2] == 0
    require([r[1] for r in rows] == (list(WEEKS) if accepted else [HOUSE])
            and not any(event in OLD for _, event, _ in choices)
            and rows[0][3]["path"] in ("0", "1"), f"{name}: repeat or missing visit")
    hotel = bool(flags.get("jiyeon_hotel_chosen"))
    noodles = bool(flags.get("jiyeon_noodles_chosen"))
    require(hotel == (accepted and rows[1][2] == 0) and noodles == (accepted and rows[1][2] == 1)
            and bool(flags.get("arc_jiyeon_wedding_gap_seen")) == accepted
            and bool(flags.get("arc_jiyeon_wedding_night_seen")) == accepted, f"{name}: wrong wedding")
    if accepted:
        meal, night = rows[1][-1], rows[2][-1]
        require(meal["alive"] == night["alive"] == (not flags.get("father_passed"))
                and bool(meal["path"]) != meal["alive"] and meal["notice"] == night["notice"]
                and night["noodles"] == noodles and not night["path"], f"{name}: inconsistent guest list")


def apply_first_guest(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == changes["parent"] == PARENT and prior.keys() == changes["routes"].keys(),
            "wrong campaigns before the hilltop visit")
    result = deepcopy(source)
    for name, patch in changes["routes"].items():
        old = prior[name]
        weeks = old["weeks"][:]
        invited = any(HOUSE in page for page in weeks)
        if not invited:
            require(not patch["weeks"] and not patch["undo"] and patch["stamp"] == fingerprint([])
                    and all(patch[k] == old[k] for k in ("decisions", "ending")), f"{name}: unrelated route")
            continue
        for key in patch["weeks"].keys() | patch["undo"].keys():
            require(str(int(key)) == key and 194 <= int(key) <= len(weeks), f"{name}: earlier week {key}")
        for key, page in patch["weeks"].items():
            i = int(key)-1
            require(page != weeks[i] and type(page) is list and all(type(k) is str and k for k in page)
                    and not OLD.intersection(page), f"{name}: invalid week {key}")
            weeks[i] = page
        visits = [(k, w) for w, page in enumerate(weeks, 1) for k in page if k in WEEKS]
        require(visits in (list(WEEKS.items()), [(HOUSE, 197)]) and not any(OLD.intersection(page) for page in weeks),
                f"{name}: unexpected visit or duplicate wedding")
        # The two wedding branches are disjoint. Verify the prior record
        # really was unchanged before sharing the same spring trace slot.
        parent, previous = source["last_coin"][name]
        require(not previous["weeks"] and not previous["undo"] and previous["stamp"] == fingerprint([])
                and all(old[k] == parent[k] for k in ("weeks", "decisions", "ending")),
                f"{name}: overlapping wedding recordings")
        result["last_coin"][name] = (old, patch)
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
    return result


def previous_choices(reference, choices):
    result = {}
    for name in CONTROLS:
        old, patch = reference["last_coin"][name]
        result[name] = with_answers(name, old["weeks"], choices[name], patch["undo"])
    for a, b in (("pressure", "rested"), ("overtime", "days_off")):
        require(choices[a] == choices[b], f"{a}: spring answers diverged")
    return result


def check_controls(source, changes, fingerprint):
    for name, key, week, value in (("care_s01", "undo", "197", []), ("pressure", "undo", "193", []),
                                   ("pressure", "weeks", "197", []), ("pressure", "weeks", "203", [MEAL, NIGHT]),
                                   ("pressure", "weeks", "205", ["arc_jiyeon_wedding_guest_list"])):
        invalid = deepcopy(changes)
        invalid["routes"][name][key][week] = value
        try:
            apply_first_guest(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"accepted a broken visit at {week}")
