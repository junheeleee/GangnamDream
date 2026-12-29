"""Review only the April trips replacing the four old Daeun appointments."""
from copy import deepcopy

from story_order_deadline import ALTERNATES, STRAIN, revised_route
from story_order_visit import require

PARENT = "772a70a11c753e649da53fc60fb6cc5e2f4283c02fd2362bdb0b8122d2f8b277"
ROOT = "arc_daeun_hometown_1"
OLD = ("arc_daeun_05_together", "arc_daeun_year3_together", "arc_daeun_first_night",
       "arc_daeun_hometown_2")


def apply_weekend(reference, data, fingerprint):
    prior = {**reference["routes"], **{k: reference[k] for k in ("rest", *ALTERNATES, *STRAIN)}}
    require(fingerprint(prior) == data["parent"] == PARENT, "wrong pre-trip campaigns")
    rows = data["campaigns"]
    expected = {k for k, v in prior.items() if OLD[0] in v["weeks"][97]}
    require(rows.keys() == expected and expected <= reference["routes"].keys(), "wrong weekend routes")
    routes = reference["routes"].copy()
    friday = reference["deadline"].copy()
    for name, patch in rows.items():
        previous = routes[name]
        weeks = list(previous["weeks"])
        # Only W98 and W99 predate Friday. Keep the previous Friday checks
        # for all later weeks, including the follow-up and father's call.
        later = dict(patch, weeks=patch["weeks"].copy())
        for week in (98, 99):
            if str(week) in later["weeks"]:
                ids = later["weeks"].pop(str(week))
                require(isinstance(ids, list) and ids != weeks[week-1], f"{name}: unchanged week {week}")
                weeks[week-1] = ids
        route = revised_route(name, dict(previous, weeks=weeks), later)
        places = [(w, k) for w, ids in enumerate(route["weeks"], 1) for k in ids
                  if k in OLD or k == ROOT or k.startswith("arc_daeun_first_night_")]
        require(places == [(109, ROOT)], f"{name}: wrong trip or duplicate appointment")
        if not route.get("terminal"):
            route.pop("terminal", None)
        routes[name] = route
        friday[name] = dict(friday[name], before=patch["friday_before"], answers=patch["answers"])
    return dict(reference, routes=routes, deadline=friday, weekend=rows)


def check_reading(name, ticket, records):
    paper = any(r["event_id"] == "ep4_receipt" and 1 <= r["turn"] <= 48 and
                r["choice_index"] in (0, 1) for r in records)
    accompanied = any(r["event_id"] == "arc_y2_autumn_store" and
                      len(r["autumn_answers"]) == 5 and r["autumn_answers"].endswith("1")
                      for r in records)
    require(ticket["receipt"] is paper and ticket["together"] is accompanied,
            f"{name}: receipt or companion from the wrong run")


def check_payment(name, row, flags):
    require(row["turn"] == 109 and row["event_id"] == ROOT and row["choice_cash"] == -36000,
            f"{name}: wrong fare or passbook entered as income")
    stamp = row["weekend"]
    path = stamp["path"]
    require(stamp["home"] in ("goshiwon_room", "apartment", "gangnam_apartment")
            and set(path) <= {"0", "1"} and row["choice_index"] in (0, 1), f"{name}: invalid reply")
    timing = {"0": "mother", "10": "bus", "110": "door", "11": "held"}.get(path[3:])
    require(timing and (timing != "held" or row["choice_index"] == 1), f"{name}: wrong timing")
    require([i for i in ("mother", "bus", "door", "held") if flags.get("daeun_envelope_" + i)] == [timing]
            and flags.get("daeun_hometown_visited") and flags.get("daeun_april_weekend")
            and all(bool(flags.get(k)) == (timing != "held")
                    for k in ("daeun_first_night", "daeun_year3_stable")),
            f"{name}: reply did not reach the correct night")


class WeekendTrace:
    def __init__(self, name, patch):
        self.name = name
        self.patch = patch
        self.paid = []

    def observe(self, week, state):
        for row in state["event_log"]:
            if row["turn"] == week and "weekend" in row:
                check_payment(self.name, row, state["flags"])
                self.paid.append([week, row["event_id"], row["choice_index"], row["weekend"]])

    def verify(self, final, choices, fingerprint):
        records = [e for rows in final["flags"]["full_story_flow_preview"]["read_receipts"].values()
                   for e in rows]
        saved = [[r["turn"], r["event_id"], r["choice_index"], r["weekend"]]
                 for r in records if "weekend" in r]
        require(saved == self.paid and len(saved) == int(self.patch is not None),
                f"{self.name}: missing or repeated trip")
        if self.patch is not None:
            require(fingerprint([r for r in choices if r[0] < 98]) == self.patch["prior_choices"],
                    f"{self.name}: changed choices before the first removed scene")
            require([c for c in choices if c[1] == ROOT] == [saved[0][:3]] and
                    saved[0][2:] == self.patch["trip"], f"{self.name}: changed weekend reply")
            check_reading(self.name, saved[0][3], records)


def check_controls(reference, data, fingerprint):
    for bad in ({"97": []}, {"109": []}, {"110": [ROOT]}, {"116": [OLD[2]]}):
        wrong = deepcopy(data)
        next(iter(wrong["campaigns"].values()))["weeks"].update(bad)
        try:
            apply_weekend(reference, wrong, fingerprint)
        except ValueError:
            continue
        raise ValueError("accepted a displaced or duplicated weekend")
    ticket = dict(home="apartment", path="1100", receipt=True, together=False)
    record = dict(turn=109, event_id=ROOT, choice_index=1, choice_cash=-36000, weekend=ticket)
    flags = dict(daeun_hometown_visited=True, daeun_april_weekend=True, daeun_first_night=True,
                 daeun_year3_stable=True, daeun_envelope_mother=True)
    check_payment("fare", record, flags)
    for answer in (0, 1):
        check_reading("receipt", ticket, [dict(event_id="ep4_receipt", choice_index=answer, turn=17)])
    for broken in (
        lambda: check_reading("missing", ticket, []),
        lambda: check_payment("principal", dict(record, choice_cash=11964000), flags),
        lambda: check_payment("secret", record, dict(flags, daeun_envelope_held=True)),
    ):
        try:
            broken()
        except ValueError:
            continue
        raise ValueError("accepted a wrong receipt or payment")
