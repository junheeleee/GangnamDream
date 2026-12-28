"""Check Saturday's door, the two replies and the one durable charge per visit."""
from __future__ import annotations

MEAL, CALL, WARD, PHONE, CLOSE = EVENTS = (
    "arc_34_parents_visit", "arc_father_03_hospital", "arc_father_04_visit",
    "arc_father_05_after_visit", "arc_year2_close",
)
CONFESSION = "arc_father_06_confession"
DOCUMENT = "arc_y3_father_avoidance_document"


def valid_stamp(key, choice, stamp):
    if not isinstance(stamp, dict) or stamp.get("home") not in ("goshiwon_room", "apartment", "gangnam_apartment"):
        return False
    bits = {MEAL: ("told", "scarf"), CALL: ("contact", "fare"), WARD: (), PHONE: (), CLOSE: ("greet",)}[key]
    keys = {"home", *bits}
    if key == WARD and choice != 3:
        keys.add("mother")
        if type(stamp.get("mother")) is not int or stamp["mother"] not in range(2):
            return False
    return keys == set(stamp) and all(type(stamp[bit]) is bool for bit in bits)


def check_week_flags(week, flags, picks):
    """The trip decision alone must not imply a hospital visit or a reconciliation."""
    if not 88 <= week <= 112:
        return
    room, travel, door, diary = (picks.get(k) for k in (MEAL, CALL, WARD, CLOSE))
    started = week >= 89
    arrived = week >= (92 if travel == 2 else 91)
    entered = arrived and door in (0, 1, 2)
    stayed_out = arrived and door == 3
    expected = {
        "arc_34_parents_visited": started,
        "hid_room_from_parents": room == 0,
        "showed_room_to_parents": room == 1,
        "rushed_to_father": travel == 0,
        "sent_money_instead": travel == 2,
        "sangchul_helped_with_father": travel == 3,
        "visited_father": entered,
        "promised_father_gangnam": door == 1,
        "father_reconciled_started": door == 0,
        "father_visit_deferred": stayed_out,
        "arc_father_05_seen": week >= 96,
        "father_reconciled": entered and week >= 96,
        "year2_confident": diary == 0,
        "year2_conflicted": diary == 1,
        "arc_y3_father_avoidance_document_seen": stayed_out and week >= 100,
        "father_confession_heard": entered and week == 112,
    }
    for key, value in expected.items():
        if flags.get(key, False) is not value:
            raise ValueError(f"W{week}: wrong family outcome for {key}")


class DoorTrace:
    def __init__(self, name):
        self.name = name
        self.questions = []
        self.answers = {}
        self.order = []
        self.past = {}

    def check(self, ok, detail):
        if not ok:
            raise ValueError(f"{self.name}: family visit {detail}")

    def check_receipts(self, state):
        flow = state["flags"]["full_story_flow_preview"]["read_receipts"]
        closed = []
        for page, entries in flow.items():
            for entry in entries:
                key = entry["event_id"]
                if key not in EVENTS:
                    continue
                answer = entry["choice_index"]
                self.check(type(entry["turn"]) is int and str(entry["turn"]) == page
                           and entry.get("expression") is False and type(answer) is int
                           and valid_stamp(key, answer, entry.get("family_door")), "invalid weekly receipt")
                closed.append((entry["turn"], key, answer, entry["family_door"]))
        closed.sort(key=lambda item: item[:2])
        self.check(closed == sorted((w, key, answer, stamp)
                                    for key, (w, answer, _, _, stamp, _) in self.answers.items()),
                   "read history lost or changed a paid choice")

    def month_memory(self, week, state):
        # Check a fresh run at the week of the original event, while the actual
        # receipt still exists in the bounded log. Both W50 nicknames count.
        if week == 47:
            calls = [r for r in state["event_log"] if r["turn"] == 47 and r.get("december_call") is True]
            self.check(len(calls) <= 1, "two December replies")
            self.past["told"] = bool(calls and calls[0]["choice_index"] == 0)
        elif week == 50:
            reunion = [r for r in state["event_log"] if r["turn"] == 50
                       and r["event_id"] == "arc_jaehyuk_01_reunion" and r.get("reunion_replies")]
            self.check(len(reunion) <= 1, "two reunions")
            self.past["scarf"] = bool(reunion)
        elif week == 76:
            records = state["flags"]["full_story_flow_preview"]["read_receipts"]
            tickets = [r["trip_replies"] for r in records.get("76", [])
                       if r["event_id"] == "arc_sangchul_casino_arrival"]
            self.check(len(tickets) <= 1, "two bus tickets")
            self.past["fare"] = bool(tickets and tickets[0].endswith("1"))
        elif week >= 89:
            self.check_receipts(state)

    def observe(self, kind, week, row):
        scene = row.get("event_id")
        if kind == "week_close":
            state = row["state_after"]
            self.month_memory(week, state)
            check_week_flags(week, state["flags"], {k: v[1] for k, v in self.answers.items()})
        elif kind == "story_enter":
            self.order.append((week, scene))
        elif kind == "family_prompt":
            self.check(scene == WARD and self.order[-1:] == [(week, WARD)] and not self.questions
                       and type(row["ward"]) is int and row["ward"] in range(3) and WARD not in self.answers,
                       "unexpected question")
            self.questions.append((week, row["ward"]))
        elif kind == "story_choice" and scene in EVENTS:
            self.check(scene not in self.answers and "family_choice" in row, "missing or duplicate choice")
            self.check(self.order[-1:] == [(week, scene)] and type(row["family_choice"]) is int
                       and type(row["authored_index"]) is int
                       and valid_stamp(scene, row["family_choice"], row.get("family_door")),
                       "mismatched scene, index or context")
            delta = row["state_delta"]
            cash = delta["scalar"]["changed"].get("money", {"before": 0, "after": 0})
            charge = cash["before"] - cash["after"]
            added = delta["event_log"]["appended_tail"]
            self.check(len(added) == 1, "one input must post once")
            record = added[0]
            self.check(record["event_id"] == scene and record["turn"] == week
                       and type(record["choice_index"]) is int and record["choice_index"] == row["family_choice"]
                       and valid_stamp(scene, record["choice_index"], record.get("family_door"))
                       and record["family_door"] == row["family_door"]
                       and -record.get("family_medical_cash", 0) == charge,
                       f"charge or answer differs on {scene}")
            later = [(v["trigger_turn"], v["event_id"]) for v in delta["deferred"]["appended_tail"]]
            self.answers[scene] = (week, row["family_choice"], row["authored_index"],
                                   charge, row["family_door"], later)

    def verify(self, final):
        self.check(tuple(self.answers) == EVENTS, "receipt order")
        room, way, door, phone, diary = (self.answers[key][1] for key in EVENTS)
        day = 92 if way == 2 else 91
        mother = self.answers[WARD][4].get("mother")
        self.check(self.questions == ([(day, door)] if door < 3 else []), "wrong side of door")
        self.check((door == 3 and "mother" not in self.answers[WARD][4])
                   or (door < 3 and type(mother) is int and mother in (0, 1)), "reply to mother")
        self.check(way != 3 or self.answers[CALL][4].get("contact") is True, "unavailable contact")
        due = (89, 89, day, 96, 96)
        displayed = (1 - room, way, mother if door < 3 else 3, phone, diary)
        costs = (48000 if room else 60000, (53000, 0, 300000, 0)[way], 61000 if way == 2 else 8000, 0, 0)
        self.check(self.past == {"told": self.answers[MEAL][4]["told"],
                                 "scarf": self.answers[MEAL][4]["scarf"],
                                 "fare": self.answers[CALL][4]["fare"]}, "wrong memory of last winter or the bus")
        self.check_receipts(final)
        for i, key in enumerate(EVENTS):
            week, pick, button, cost, stamp, follow = self.answers[key]
            self.check((week, button, cost) == (due[i], displayed[i], costs[i])
                       and pick in range((2, 4, 4, 2, 3)[i]), f"date, input or cost for {key}")
        self.check([row for row in self.order if row[1] in EVENTS] == list(zip(due, EVENTS)),
                   "late or duplicate scene")
        self.check(all(key != "arc_y2_hospital_door" for _, key in self.order), "old weekend scene")
        end = [key for w, key in self.order if w == 96]
        self.check(end[:3] == [PHONE, CLOSE, "arc_year2_scene"], "year-end notebook displaced")
        expected = {0: (103, "callback_rushed_to_father_echo"),
                    2: (99, "callback_sent_money_instead_echo")}.get(way)
        self.check(self.answers[CALL][-1] == ([expected] if expected else []), "journey callback date")
        echoes = {"callback_rushed_to_father_echo", "callback_sent_money_instead_echo"}
        self.check([(w, k) for w, k in self.order if k in echoes] == ([expected] if expected else []),
                   "reserved travel callback missing or doubled")
        self.check(self.answers[PHONE][-1] == ([(112, CONFESSION)] if door < 3 else []),
                   "wrong confession reservation")
        self.check([(w, k) for w, k in self.order if k in (CONFESSION, DOCUMENT)]
                   == [(112, CONFESSION) if door < 3 else (100, DOCUMENT)], "wrong follow-up")
        return [room, way, door, mother, phone, diary]
