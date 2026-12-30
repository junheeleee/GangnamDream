"""W161. Compare the last visible reply, the committed decision and the payment separately."""
from copy import deepcopy

from story_order_arrival import CONTROLS, with_answers
from story_order_spring import campaigns
from story_order_three import check_dates, check_three_recovery
from story_order_visit import require

PARENT = "e4690f37895df3a20bdd537f79fde416f4cb10aa55a34613d6c8d8a4f4cb4ea7"
TRAIN = "arc_36_body_signal"
NIGHT = "arc_y4_body_witness"
VISITOR = {"daeun": NIGHT, "jiyeon": NIGHT + "_jiyeon", "": NIGHT + "_hyunsu"}
EVENTS = {TRAIN, *VISITOR.values()}


def carry_seat(controls, reference, fingerprint):
    # The old third option skipped the break. Stay on board instead of
    # sitting out four trains on the platform. Do not override the later texts.
    require(set(controls) == CONTROLS, "missing health controls")
    for name, row in controls.items():
        selection = row["choice_overrides"][TRAIN]
        require(selection == {"index": 2, "selection_mode": "direct"}
                and reference[name]["policy"] == fingerprint(row), f"{name}: old station controls changed")
        selection["index"] = 0
        reference[name]["policy"] = fingerprint(row)


def _records(rows):
    return [[r["turn"], r["event_id"], r["choice_index"], r["door212"]] for r in rows if "door212" in r]


def _fee(stamp):
    path, reply = stamp["path"], stamp["reply"]
    if stamp["part"] == "train":
        return 0
    return -62_000 if path.startswith("0") or path.endswith("0") or reply == "0" else 0


class NightTrace:
    def __init__(self, name):
        self.name = name
        self.live, self.logged = [], []
        self.flags = {}

    def observe(self, kind, week, data):
        if kind == "week_close" and week == 161:
            state = data["state_after"]
            self.flags = state["flags"]
            self.logged = _records(e for e in state["event_log"] if e["turn"] == week)
        if kind != "story_choice":
            return
        delta = data.get("state_delta", {})
        tail = delta.get("event_log", {}).get("appended_tail", [])
        events = _records(tail)
        event = data["event_id"]
        if event not in EVENTS and not events and "door212" not in data:
            return
        stamp = data["door212"]
        answer, button = data["door212_choice"], data["authored_index"]
        payment = delta["scalar"]["changed"].get("money")
        total = payment["after"] - payment["before"] if payment else 0
        require(week == 161 and type(button) is int and button in (0, 1)
                and data["display_index"] == button + 1 and bool(data["choice_text"].strip())
                and type(answer) is int and stamp["reply"] == str(button)
                and events == [[week, event, answer, stamp]]
                and [r.get("choice_cash", 0) for r in tail if "door212" in r] == [total] == [_fee(stamp)],
                f"{self.name}: reply, receipt or night fee changed")
        self.live.extend(events)

    def compare(self, final, choices, expected, three, fingerprint):
        prior, patch = expected
        history = [r for rows in final["flags"]["full_story_flow_preview"]["read_receipts"].values() for r in rows]
        require(self.live == self.logged == sorted(_records(history)) and len(self.live) == 2
                and fingerprint(self.live) == patch["night"], f"{self.name}: conflicting night records")
        (_, ride, seat, first), (_, visit, action, last) = self.live
        partner = first["partner"]
        route = last["path"]
        opened = "0" if partner == "daeun" else "0kk"
        flags = self.flags
        require(ride == TRAIN and first["part"] == "train" and first["path"] == ""
                and seat == int(first["reply"]) and visit == VISITOR[partner]
                and last == dict(first, part="night", path=route, reply=last["reply"])
                and (partner == "daeun" or first["friend"]) and first["father"]
                and route in (opened, "10", "11", "20", "21") and action == int(route[0])
                and flags.get(TRAIN + "_seen") and flags.get(NIGHT + "_seen")
                and [i for i, label in enumerate(("care", "deadline", "alone"))
                     if flags.get("arc_y4_body_chose_" + label)] == [action]
                and bool(flags.get("door212_clinic")) == bool(_fee(last))
                and bool(flags.get("door212_told_father")) == (last["reply"] == "0"),
                f"{self.name}: different visitor, signal or care")
        # Check the previous story in full before folding the two reviewed
        # edits together. The actual W177 record still gets checked by ThreeTrace.
        previous = with_answers(self.name, prior["weeks"], choices, patch["undo"])
        require(fingerprint(previous) == prior["decisions"], f"{self.name}: unrelated change before W161")
        spring, march = three
        original = with_answers(self.name, spring["weeks"], previous, march["undo"])
        folded = {}
        for w in patch["undo"].keys() | march["undo"].keys():
            old = [r for r in original if r[0] == int(w)]
            if old != [r for r in choices if r[0] == int(w)]:
                folded[w] = [r[2] for r in old]
        return spring, dict(march, undo=folded, stamp=patch["three"], duration=patch["duration"])


def apply_night(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == PARENT == changes["parent"] and prior.keys() == changes["routes"].keys(),
            "wrong campaigns before Door 2:12")
    result = deepcopy(source)
    result["night"] = {}
    health = changes["health_after_160"]
    require(set(health) == CONTROLS - {"days_off"} and all(len(h) == 80 for h in health.values()),
            "incomplete earlier controls")
    result["health_after_160"] = health
    for name, patch in changes["routes"].items():
        old = prior[name]
        duration = 173 if name in ("firm_job", "firm_water") else 240
        require(patch["duration"] == duration and len(old["weeks"]) == (183 if duration == 173 else 240),
                f"{name}: unexpected campaign length")
        weeks = old["weeks"][:duration]
        for key in patch["weeks"].keys() | patch["undo"].keys():
            limit = duration if key in patch["weeks"] else len(old["weeks"])
            require(str(int(key)) == key and 161 <= int(key) <= limit, f"{name}: unrelated change W{key}")
        for key, ids in patch["weeks"].items():
            i = int(key) - 1
            require(ids != weeks[i] and type(ids) is list and all(type(k) is str and k for k in ids),
                    f"{name}: malformed week {key}")
            weeks[i] = ids
        check_dates(name, source["arrival"][name][0], weeks)
        visits = [(w, k) for w, events in enumerate(weeks, 1) for k in events if k in EVENTS]
        require(len(visits) == 2 and visits[0] == (161, TRAIN)
                and visits[1][0] == 161 and visits[1][1] in VISITOR.values(),
                f"{name}: wrong station or night visitor")
        result["night"][name] = (old, patch)
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"])
        if name in ("diligent_s01", "gamble_small_job"):
            target["ending"] = "late_call"
        elif name == "romance_jiyeon_s01":
            target["ending"] = "healthy_retirement"
        if duration >= 188:
            hospital = {"arc_father_passing", "arc_y4_father_crisis_stabilized"}.intersection(weeks[187])
            require(len(hospital) == 1, f"{name}: missing or conflicting visit at W188")
            status = "father_passed" if "arc_father_passing" in hospital else "father_alive"
            seen = set(old["observed"]) - {"father_alive", "father_passed"}
            target["observed"] = sorted(seen | {status})
    return result


def check_night_recovery(reference, selections, choices, hp, endings):
    past, health, verdicts = {}, {}, {}
    for name in CONTROLS:
        prior, changes = reference["night"][name]
        past[name] = with_answers(name, prior["weeks"], choices[name], changes["undo"])
        tail = "overtime" if name == "days_off" else name
        health[name] = hp[name][:160] + reference["health_after_160"][tail]
        verdicts[name] = prior["ending"]
    check_three_recovery(reference, selections, past, health, verdicts)
    # Both pairs now make the dawn call. No later warning was offered, so
    # the two unused warning overrides must not change any later outcome.
    for a, b, size, readings, reminder, ending in (
        ("pressure", "rested", 224, [60, 67, 68, 80], [217, "health_checkup_reminder", 0], "sangchul_reckoning"),
        ("overtime", "days_off", 230, [62, 69, 70, 51], [218, "health_checkup_reminder", 1], "jiyeon_man"),
    ):
        require(choices[a] == choices[b] and len(choices[a]) == size
                and [161, TRAIN, 0] in choices[a] and reminder in choices[a]
                and not any(k == "drama_burnout_warning" for _, k, _ in choices[a])
                and hp[a] == hp[b] and len(hp[a]) == 240
                and [hp[a][w-1] for w in (161, 170, 187, 240)] == readings
                and endings[a] == endings[b] == ending, f"{a}: unexpected divergence after the dawn call")


def check_controls(source, changes, fingerprint):
    for edit in ({"weeks": {"160": []}}, {"undo": {"160": [1]}}, {"duration": 241},
                 {"weeks": {"161": [TRAIN]}}, {"weeks": {"161": [NIGHT, TRAIN]}},
                 {"weeks": {"161": [TRAIN, "wrong"]}}, {"weeks": {"164": [NIGHT]}}):
        broken = deepcopy(changes)
        next(iter(broken["routes"].values())).update(edit)
        try:
            apply_night(source, broken, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"accepted invalid night update {edit}")
