"""W86 noodle shop removes the sales pitch. Check the station and picnic separately."""
from copy import deepcopy

from story_order_deadline import ALTERNATES, STRAIN
from story_order_visit import require

PARENT = "74f1c392808b06c8832fe7b905b626c894765e60dc2e900893c3f1a5e7995220"
PICNIC = "arc_y3_hyunsu_picnic"
GUEST = "arc_y2_autumn_guest"
BUS = "arc_y3_jiyeon_departure"
CARD = "callback_jiyeon_busan_postcard"
RETIRED = {"arc_jiyeon_truth_moment", "arc_jiyeon_truth_warned", "arc_jiyeon_05_epilogue", "arc_jiyeon_year3"}
TICKET = "jiyeon_exam_ticket"


def campaigns(reference):
    return {**reference["routes"], **{k: reference[k] for k in ("rest", *ALTERNATES, *STRAIN)}}


def apply_spring(source, changes, fingerprint):
    routes = campaigns(source)
    require(changes["parent"] == PARENT == fingerprint(routes), "wrong recordings before spring")
    reference = deepcopy(source)
    for name, patch in changes["routes"].items():
        parent = routes[name]
        guest = GUEST in parent["weeks"][85]
        length = patch["closed"]
        require(type(length) is int and 115 <= length <= 240, f"{name}: invalid length")
        weeks = (parent["weeks"] + [None] * 240)[:length]
        for key, ids in patch["weeks"].items():
            week = int(key)
            require(str(week) == key and 90 <= week <= length and type(ids) is list and
                    ids != weeks[week-1] and all(type(k) is str and k for k in ids),
                    f"{name}: unrelated week {key}")
            weeks[week-1] = ids
        require(None not in weeks, f"{name}: missing weeks")
        turns = [(w, k) for w, ids in enumerate(weeks, 1) for k in ids]
        if guest:
            require(not any(k in RETIRED for w, k in turns), f"{name}: obsolete disclosure")
            departures = [w for w, k in turns if k == BUS]
            require(len(departures) == 1 and 110 <= departures[0] <= 135, f"{name}: missing station")
        else:
            clean = [[k for k in week if k != PICNIC] for week in weeks]
            require(parent["weeks"] == clean and weeks[108] == [PICNIC, *clean[108]] and
                    sum(ids.count(PICNIC) for ids in weeks) == 1, f"{name}: unexpected change outside picnic")
        revised = dict(parent, weeks=weeks, decisions=patch["decisions"],
                       observed=patch["observed"], ending=patch["ending"])
        revised.pop("terminal", None)
        if length < 240:
            require(patch["ending"] in ("startup_exit", "burnout"), f"{name}: wrong early ending")
            if patch["terminal"]:
                revised["terminal"] = patch["terminal"]
        if name in reference["routes"]:
            reference["routes"][name] = revised
        else:
            reference[name] = revised
        reference["deadline"][name]["before"] = patch["before"]
        if "answers" in patch:
            reference["deadline"][name]["answers"] = patch["answers"]
        if name in reference["weekend"]:
            reference["weekend"][name].update(
                prior_choices=patch["prior_choices"], trip=patch["trip"], ending=patch["ending"],
                health=patch.get("health", {}))
    require(all(not any(set(ids) & RETIRED for ids in r["weeks"]) for r in campaigns(reference).values()
                if GUEST in r["weeks"][85]), "incomplete station update")
    return reference


def check_controls(source, changes, fingerprint):
    guest = next(k for k, v in campaigns(source).items() if GUEST in v["weeks"][85])
    alone = next(k for k, v in changes["routes"].items() if PICNIC in v["weeks"].get("109", []))
    for route, week, scene in ((guest, 89, []), (guest, 90, ["arc_jiyeon_truth_moment"]),
                               (guest, 102, ["arc_jiyeon_year3"]), (alone, 109, [PICNIC, PICNIC])):
        bad = deepcopy(changes)
        bad["routes"][route]["weeks"][str(week)] = scene
        try:
            apply_spring(source, bad, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"{route}: accepted an invalid spring week {week}")


class SpringTrace:
    def __init__(self, name):
        self.name = name
        self.ticket = False
        self.photo = []
        self.departures = []

    def observe(self, week, state):
        flags = state["flags"]
        for e in state["event_log"]:
            if e["turn"] != week:
                continue
            k = e["event_id"]
            if k == BUS:
                self.departures.append(week)
                self.ticket = bool(e.get(TICKET))
                require(self.ticket == bool(flags.get("jiyeon_exam_accepted")) and
                        bool(flags.get(TICKET)) == self.ticket, f"{self.name}: incorrect departure text")
            if k == PICNIC:
                answer = e["choice_index"]
                stamp = e["picnic"]
                require(109 <= week <= 112 and e["choice_cash"] == -300 and
                        answer in (0, 1) and stamp["reply"] in ("0", "1") and
                        flags.get("hyunsu_sunday_call") and flags.get("hyunsu_picnic_seen") and
                        bool(flags.get("hyunsu_photo_by_goal")) == (answer == 0) and
                        bool(flags.get("hyunsu_photo_by_door")) == (answer == 1),
                        f"{self.name}: duplicate or incorrect photo charge")
                self.photo.append([week, answer, stamp])
        if self.ticket:
            require(not any(e["event_id"] == CARD for e in state["deferred_events"]),
                    f"{self.name}: postcard scheduled after station")

    def verify(self, final, choices):
        ids = [k for w, k, i in choices]
        require(not (GUEST in ids and RETIRED.intersection(ids)), f"{self.name}: sales pitch after noodles")
        require(len(self.departures) <= 1 and (not self.ticket or CARD not in ids),
                f"{self.name}: duplicate departure news")
        records = [e for group in final["flags"]["full_story_flow_preview"]["read_receipts"].values()
                   for e in group]
        saved = [[e["turn"], e["choice_index"], e["picnic"]] for e in records if e["event_id"] == PICNIC]
        require(len(saved) <= 1 and self.photo == saved and len(saved) == ids.count(PICNIC),
                f"{self.name}: missing picnic reply")
        if saved:
            paid = any(e["event_id"] == "arc_jaehyuk_03_pitch" and e["choice_index"] in (0, 1)
                       for e in records)
            require(saved[0][2]["sent"] is paid, f"{self.name}: wrong investment memory")
