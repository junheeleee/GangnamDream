"""Review the three Fridays without replacing any of the earlier recordings."""
from __future__ import annotations

from copy import deepcopy
from story_order_visit import ALTERNATES, CHASE_ID, WARNING as BURNOUT_WARNING, require

STRAIN = {"overtime": "pressure", "days_off": "rested"}

PITCH, SUPPER, WARNING = EPISODE = (
    "arc_jaehyuk_03_pitch", "arc_jaehyuk_wait", "arc_jaehyuk_hyunsu_warning",
)
GHOST, COUNTER = "arc_jaehyuk_04a_ghost", "arc_jaehyuk_04b_counter"
PARENT = "50acc345d5f94d26763e7a08de5b074f93f090f3957f7d694a7fd94d8a6870c6"


def episode_turns(answers):
    """Dinner and the call to withdraw cannot create money without a transfer."""
    path, paid, dinner, call = answers
    require(path in ("00", "01", "02", "10", "11", "12")
            and all(type(i) is int and i in range(3) for i in (paid, call)), "invalid Friday answer")
    require(dinner is None if paid == 2 else type(dinner) is int and dinner in (0, 1),
            "supper without a transfer or paid route without supper")
    expected = [(100, PITCH, paid, (-3000000, -1000000, 0)[paid])]
    if paid != 2:
        expected.append((104, SUPPER, dinner, (300000, 100000)[paid] - 60000 - 70000))
    expected.append((108, WARNING, call, 500000 if paid != 2 and call == 0 else 0))
    return expected


def revised_route(name, previous, patch):
    weeks = list(previous["weeks"])
    length = patch["closed"]
    require(type(length) is int and 116 <= length <= 240, f"{name}: duration")
    weeks = weeks[:length] + [None] * max(0, length - len(weeks))
    for key, ids in patch["weeks"].items():
        w = int(key)
        require(str(w) == key and 100 <= w <= length and ids != weeks[w-1] and type(ids) is list
                and all(type(k) is str and k for k in ids), f"{name}: invalid change at W{key}")
        weeks[w-1] = ids
    require(None not in weeks, f"{name}: missing week")
    turns = episode_turns(patch["answers"])
    sequence = [(w, k) for w, ids in enumerate(weeks, 1) for k in ids]
    require([(w, k) for w, k in sequence if k in EPISODE] == [(w, k) for w, k, _, _ in turns],
            f"{name}: missing or duplicated Friday")
    consequence = COUNTER if patch["answers"][1] == 2 else GHOST
    responses = [(w, k) for w, k in sequence if k in (GHOST, COUNTER)]
    require(len(responses) == 1 and responses[0][1] == consequence and responses[0][0] >= 116,
            f"{name}: wrong follow-up")
    require([p for p in sequence if p[1] in ("arc_father_06_confession", "arc_y3_father_avoidance_document")]
            == [(w, k) for w, ids in enumerate(previous["weeks"], 1) for k in ids
                if k in ("arc_father_06_confession", "arc_y3_father_avoidance_document")],
            f"{name}: displaced family visit")
    route = dict(previous, weeks=weeks, decisions=patch["decisions"],
                 ending=patch["ending"], observed=patch["observed"])
    require((length < 240) == ("terminal" in patch) == (route["ending"] in ("startup_exit", "burnout")),
            f"{name}: missing ending")
    if length < 240:
        route["terminal"] = patch["terminal"]
    else:
        route.pop("terminal", None)
    return route


def apply_deadline(reference, data, fingerprint, controls):
    previous = {**reference["routes"], **{k: reference[k] for k in ("rest", *ALTERNATES)}}
    rows = data["campaigns"]
    require(fingerprint(previous) == data["parent"] == PARENT and rows.keys() == previous.keys() | STRAIN.keys(),
            "wrong pre-Friday recordings")
    routes = {k: revised_route(k, v, rows[k]) for k, v in previous.items()}
    require(rows[CHASE_ID] == rows["rest"], "changed answer without a warning")
    # The old pair now make it to week 240 without the warning. Keep them
    # intact. A second pair share the same earlier choices about their health.
    overrides = data["overrides"]
    require(BURNOUT_WARNING not in overrides and all(type(i) is int and i >= 0 for i in overrides.values()),
            "overrides cannot dictate the comparison outcome")
    for name, side in STRAIN.items():
        case = deepcopy(controls[side])
        case["choice_overrides"].update({k: {"index": v, "selection_mode": "direct"}
                                         for k, v in overrides.items()})
        controls[name] = case
        require(rows[name]["before"] == rows[side]["before"], "different history before the offer")
        route = revised_route(name, previous[side], rows[name])
        routes[name] = dict(route, policy=fingerprint(case))
    return dict(reference, routes={k: routes[k] for k in reference["routes"]},
                **{k: routes[k] for k in ("rest", *controls)})


class DeadlineTrace:
    def __init__(self, name, patch):
        self.name = name
        self.patch = patch
        self.actual = []
        self.stamps = []
        self.memory = {}

    def observe(self, week, state):
        if week not in (4, 50, 80, 96, 100, 104, 108):
            return
        events = [r for r in state["event_log"] if r["turn"] == week]
        for row in events:
            key = row["event_id"]
            if key == "arc_temptation_01":
                self.memory["envelope"] = row["choice_index"] == 1
            if key == "arc_jaehyuk_01_reunion" and row.get("reunion_replies"):
                self.memory["train"] = True
                self.memory["answered"] = row["reunion_replies"][1] == "0"
            if key == "arc_jaehyuk_02b_favor":
                self.memory["card"] = True
            if key == "arc_father_05_after_visit" and "family_door" in row:
                self.memory["pears"] = True
            if key not in EPISODE:
                continue
            stamp = row.get("deadline", {})
            require(stamp.get("home") in ("goshiwon_room", "apartment", "gangnam_apartment"),
                    f"{self.name}: no room")
            for bit in {PITCH: ("answered", "train", "card", "pears"), SUPPER: ("envelope",),
                        WARNING: ("train",)}[key]:
                require(stamp.get(bit) is self.memory.get(bit, False), f"{self.name}: wrong {bit} in {key}")
            path, paid = self.patch["answers"][:2]
            require(stamp.get("path") == (path if key == PITCH else "")
                    and stamp.get("payment") == (-1 if key == PITCH else paid)
                    and (key == PITCH or stamp.get("friend") is True), f"{self.name}: changed Friday memory")
            self.actual.append((week, key, row["choice_index"], row.get("choice_cash", 0)))
            self.stamps.append((week, key, row["choice_index"], stamp))

    def verify(self, final, choices, fingerprint):
        require(fingerprint([r for r in choices if r[0] < 100]) == self.patch["before"],
                f"{self.name}: earlier answers changed")
        expected = episode_turns(self.patch["answers"])
        require(self.actual == expected and [c for c in choices if c[1] in EPISODE]
                == [[w, k, i] for w, k, i, _ in expected], f"{self.name}: wrong transfer or dinner")
        records = final["flags"]["full_story_flow_preview"]["read_receipts"]
        saved = [(r["turn"], r["event_id"], r["choice_index"], r.get("deadline"))
                 for rows in records.values() for r in rows if r["event_id"] in EPISODE]
        require(sorted(saved, key=lambda r: r[0]) == self.stamps, f"{self.name}: lost saved reply")


def check_controls(reference, data):
    rows = data["campaigns"]
    before = reference["routes"]
    paid = next(k for k in before if rows[k]["answers"][1] < 2)
    refused = next(k for k in before if rows[k]["answers"][1] == 2)
    for name, alter in (
        (paid, lambda p: p["weeks"].update({"99": [PITCH]})),
        (paid, lambda p: p["weeks"].update({"104": []})),
        (refused, lambda p: p["weeks"].update({"104": [SUPPER]})),
        (refused, lambda p: p["answers"].__setitem__(2, 0)),
        (paid, lambda p: p["answers"].__setitem__(0, "03")),
        (paid, lambda p: p["weeks"].update({"108": [WARNING, WARNING]})),
    ):
        patch = deepcopy(rows[name])
        alter(patch)
        try:
            revised_route(name, before[name], patch)
        except ValueError:
            continue
        raise ValueError(f"{name}: accepted a contradictory Friday")
