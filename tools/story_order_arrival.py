"""Check the fourth spring against each playthrough's own choices and receipts."""
from copy import deepcopy

from story_order_spring import campaigns
from story_order_visit import require

PARENT = "22266e48e89c2fb15fe13229e26bdc980470c2f29f44810e19f6856161b95e2a"
DAEUN = "arc_daeun_year4_together"
PROPOSAL = "arc_daeun_proposal_answer"
CALL = "arc_jiyeon_year4_call"
SEOUL = "arc_jiyeon_year4_seoul"
ALONE = "hyunsu_year4_echo"
CONTROLS = {"pressure", "rested", "overtime", "days_off"}

WEEKS = {DAEUN: 148, CALL: 148, ALONE: 148, PROPOSAL: 150, SEOUL: 150}
ANSWERS = {DAEUN: 2, PROPOSAL: 2, CALL: 1, SEOUL: 3, ALONE: 2}
PAIR = {DAEUN: (DAEUN, PROPOSAL), CALL: (CALL, SEOUL), ALONE: (ALONE,)}
FINISH = ("jiyeon_lovers_acknowledged", "jiyeon_beautifully_apart", "jiyeon_respectfully_distanced")
OLD = {"arc_daeun_proposal", "arc_daeun_proposal_last_cup", "callback_daeun_gangnam_first_echo"}


def carry_call(controls, reference, fingerprint):
    # All four independent health controls accepted the exam-day invitation.
    # Their first call now has a single continue. Preserve the choice in Seoul.
    require(set(controls) == CONTROLS, "missing arrival control")
    for key, case in controls.items():
        picks = case["choice_overrides"]
        require(reference[key]["policy"] == fingerprint(case)
                and picks[CALL] == {"index": 2, "selection_mode": "direct"}
                and picks[SEOUL] == {"index": 0, "selection_mode": "direct"},
                f"{key}: changed inputs before carrying the call")
        picks[CALL] = {"index": 0, "selection_mode": "direct"}
        reference[key]["policy"] = fingerprint(case)


def spring_selections(selections):
    require(selections[CALL] == [146, 2], "original call changed")
    return {**selections, CALL: [148, 0]}


def first_scene(source, name):
    # Read the independent autumn answers, not the choice of a new scene.
    route = name if name in source["routes"] else "gamble_chase_job"
    replies = {k: s for w, k, s, cash in source["autumn"]["routes"][route]["visits"]}
    if replies.get("stall", "").endswith("0"):
        return DAEUN
    exam = replies.get("exam", "")
    return CALL if len(exam) == 2 and exam.endswith("0") else ALONE


def check_calendar(name, first, weeks):
    visits = [(w, k) for w, page in enumerate(weeks, 1) for k in page]
    # Friends can have an ordinary call, and couples can still get the old
    # Hyunsu visit. Only a stamped meeting belongs to this episode.
    sequence = PAIR[first]
    require([(w, k) for w, k in visits if k in sequence] == [(WEEKS[k], k) for k in sequence]
            and not any(k in OLD or (k in PAIR[DAEUN] and first != DAEUN) for _, k in visits),
            f"{name}: missing, repeated or displaced spring visit")
    if first != ALONE:
        friend = [w for w, k in visits if k == ALONE]
        require(len(friend) == 1 and friend[0] > 148, f"{name}: lost the separate Hyunsu visit")


def with_answers(name, weeks, choices, undo):
    # Rebuild the old choice stream using *only* the reviewed answer changes.
    # A chapter card has no choice. All other turns keep their original order.
    live = {}
    for w, event, index in choices:
        live.setdefault(w, []).append([w, event, index])
    result = []
    for w in range(1, max(len(weeks), max(live, default=0)) + 1):
        page = weeks[w-1] if w <= len(weeks) else []
        if str(w) not in undo:
            result.extend(live.get(w, []))
            continue
        ids = [k for k in page if not k.startswith("chapter_card_")]
        row = undo[str(w)]
        require(len(row) == len(ids) and all(type(v) is int and v >= 0 for v in row),
                f"{name}: malformed original choices W{w}")
        old = [[w, k, i] for k, i in zip(ids, row)]
        require(old != live.get(w, []), f"{name}: redundant choice override W{w}")
        result.extend(old)
    return result


def apply_arrival(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == changes["parent"] == PARENT and prior.keys() == changes["routes"].keys(),
            "wrong pre-arrival campaigns")
    output = deepcopy(source)
    output["arrival"] = {}
    for name, patch in changes["routes"].items():
        original = prior[name]
        weeks = list(original["weeks"])
        if name in ("firm_water", "firm_job"):
            # W148 frees a slot for insomnia. Following the new engagement,
            # these two startup careers now reach zero health at W181.
            require(len(weeks) == 177 and original["ending"] == "burnout",
                    f"{name}: wrong original startup outcome")
            weeks.extend([None] * 4)
            output["weekend"][name]["health"] = {"159": 24, "161": 23}
        if name == "overtime":
            require(len(weeks) == 217 and original["ending"] == "burnout", "wrong original overtime")
            weeks = weeks[:210]
        first = first_scene(source, name)
        require(name not in CONTROLS or first == CALL, f"{name}: control did not take the exam route")
        for key in patch["weeks"].keys() | patch["undo"].keys():
            end = len(weeks) if key in patch["weeks"] else max(len(weeks), len(original["weeks"]))
            require(str(int(key)) == key and 145 <= int(key) <= end,
                    f"{name}: unrelated arrival change W{key}")
        for key, ids in patch["weeks"].items():
            w = int(key)
            require(ids != weeks[w-1] and type(ids) is list and all(type(k) is str and k for k in ids),
                    f"{name}: invalid arrival week {key}")
            weeks[w-1] = ids
        require(None not in weeks, f"{name}: incomplete spring campaign")
        check_calendar(name, first, weeks)
        output["arrival"][name] = (first, original, patch)
        target = output["routes"][name] if name in output["routes"] else output[name]
        target.update(weeks=weeks, decisions=patch["decisions"])
        if name in ("gamble_chase_job", "rest", "pressure", "rested", "days_off"):
            prior_ending = "sangchul_reckoning" if name in CONTROLS else "ordinary_life"
            require(first == CALL and original["ending"] == prior_ending, f"{name}: wrong original verdict")
            target["ending"] = "jiyeon_man"
        if len(weeks) >= 188:
            result = {key for key in weeks[187] if key in ("arc_father_passing", "arc_y4_father_crisis_stabilized")}
            require(len(result) == 1, f"{name}: missing or contradictory outcome at W188")
            family = "father_passed" if "arc_father_passing" in result else "father_alive"
            evidence = set(original["observed"]) - {"father_alive", "father_passed"}
            target["observed"] = sorted(evidence | {family})
    return output


def _rows(records):
    return sorted([r["turn"], r["event_id"], r["choice_index"], r["arrival"]]
                  for r in records if "arrival" in r)


class ArrivalTrace:
    def __init__(self, name):
        self.name = name
        self.live = []
        self.logged = []
        self.flags = {}
        self.ward_button = 2

    def observe(self, kind, w, data):
        if kind == "story_choice":
            k, i = data["event_id"], data["authored_index"]
            if w == 181 and k.startswith("arc_y4_bill_night") and "changwon" in data:
                self.ward_button = 1  # the second visible answer commits legacy index 2
            recorded = _rows(data.get("state_delta", {}).get("event_log", {}).get("appended_tail", []))
            if not recorded and "arrival" not in data and "arrival_choice" not in data:
                return
            require(k in WEEKS and WEEKS[k] == w and type(i) is int and i in range(ANSWERS[k])
                    and len(recorded) == 1 and recorded[0][:3] == [w, k, i],
                    f"{self.name}: incorrect final button or misplaced visit {k}")
            # Single-action calls commit via direct_continue. Their reply is in
            # the state delta, with no intervening menu or arrival_choice.
            if k == CALL:
                require(data.get("surface_kind") == "direct_continue", f"{self.name}: unexpected call menu")
            else:
                require(data.get("arrival_choice") == i and recorded[0][3] == data.get("arrival"),
                        f"{self.name}: invalid spring menu result {k}")
            self.live.extend(recorded)
        if kind == "week_close":
            state = data["state_after"]
            if w in (144, 148, 150, 187):
                self.flags[w] = state["flags"]
            self.logged.extend(_rows(r for r in state["event_log"] if r["turn"] == w))

    def verify(self, final, choices, first):
        name = self.name
        log = [r for group in final["flags"]["full_story_flow_preview"]["read_receipts"].values()
               for r in group]
        require(self.logged == self.live == _rows(log) and tuple(x[1] for x in self.live) == PAIR[first]
                and [x[:3] for x in self.live] == [x for x in choices if x[1] in PAIR[first]],
                f"{name}: lost, repeated or crossed spring replies")
        before, start, finish = (self.flags[w] for w in (144, 148, 150))
        require(bool(before.get("daeun_romance_started")) == (first == DAEUN)
                and bool(before.get("jiyeon_exam_accepted")) == (first == CALL)
                and not any(before.get(k) for k in (*FINISH, "jiyeon_left", "daeun_ended", "daeun_married"))
                and start.get(first + "_seen") is True, f"{name}: wrong companion before spring")
        stamps = {k: m for w, k, i, m in self.live}
        for k, m in stamps.items():
            require(m["home"] in ("goshiwon_room", "apartment", "gangnam_apartment")
                    and type(m["job"]) is str and (k == DAEUN or m["path"] == ""),
                    f"{name}: invalid setting {k}")
        answer = self.live[-1][2]
        if first == DAEUN:
            plaza, ring = stamps[DAEUN], stamps[PROPOSAL]
            path = plaza["path"]
            goal = [r["choice_index"] for r in log if r["event_id"] == "ep4_goal" and r["turn"] <= 48]
            bus = [r["choice_index"] for r in log if r["event_id"] == "ep4_bus" and r["turn"] <= 48]
            agreed = (bus == [2] and goal == [0]) or (bus in ([0], [1]) and bool(before.get("ep4_lunch")))
            require(plaza["gangnam"] is ring["gangnam"] and path in ("", "0", "1")
                    and plaza["gangnam"] is (path == "") and bool(start.get("daeun_gangnam_first")) == (path == "0")
                    and ring["coin"] is bool(agreed and before.get("ep4_coin") and not before.get("daeun_let_her_go"))
                    and finish.get("arc_daeun_proposal_seen") and bool(finish.get("daeun_married")) == (answer == 0),
                    f"{name}: invalid plaza, coin or engagement")
        elif first == CALL:
            used = [132, "arc_y3_imga_cafe", 2] in choices
            require(stamps[SEOUL]["leveraged"] is used
                    and used == any(r["event_id"] == "arc_y3_cost_after_leveraged" for r in log)
                    and finish.get("arc_jiyeon_year4_seoul_seen")
                    and [k for k in FINISH if finish.get(k)] == [FINISH[answer]],
                    f"{name}: wrong noodle-shop memory or station outcome")
        else:
            stayed = any(r["event_id"] == "arc_y2_autumn_stall" and r["autumn_answers"].endswith("1")
                         for r in log)
            require(before.get("arc_intro_hyunsu_seen") and stamps[ALONE]["friend"] is stayed,
                    f"{name}: unearned housewarming or text from Daeun")

    def check_family(self, choices, final):
        # Engagement and the return to Seoul change the bill-night version.
        # The actual coordination decision, never the partner, must supply the
        # third piece of medical evidence for the hospital scene and wedding.
        if 187 not in self.flags:
            return
        facts = self.flags[187]
        called = bool(facts.get("called_about_medication"))
        visited = bool(facts.get("visited_for_medication"))
        paid = bool(facts.get("sangchul_helped_with_father"))
        care = bool(facts.get("father_care_coordinated"))
        bills = [i for w, k, i in choices if w == 181 and k.startswith("arc_y4_bill_night")]
        require(not (called and visited) and care != bool(facts.get("father_care_left_open"))
                and len(bills) == 1 and care == (bills[0] == self.ward_button), f"{self.name}: incorrect care decision")
        alive = sum((called or visited, paid, care)) >= 2
        hospital = "arc_y4_father_crisis_stabilized" if alive else "arc_father_passing"
        require(any(w == 188 and k == hospital for w, k, _ in choices),
                f"{self.name}: father outcome disagrees with care")
        aisle = "arc_daeun_wedding_groom_side"
        wedding = [r["last_coin"] for page in final["flags"]["full_story_flow_preview"]["read_receipts"].values()
                   for r in page if r["event_id"] == "arc_daeun_wedding_day" and "last_coin" in r]
        if wedding:
            require(len(wedding) == 1 and wedding[0]["alive"] is alive
                    and not any(k.startswith(aisle) for _, k, _ in choices),
                    f"{self.name}: wrong or duplicate walk down the aisle")
        elif any(k == "arc_daeun_wedding_day" for _, k, _ in choices):
            require([k for _, k, _ in choices if k.startswith(aisle)]
                    == [aisle if alive else aisle + "_father_passed"],
                    f"{self.name}: wrong groom's seat after the hospital")

    def compare(self, final, choices, expected, fingerprint):
        first, prior, patch = expected
        self.verify(final, choices, first)
        self.check_family(choices, final)
        if final["ending_id"] == "jiyeon_man":
            flags = final["flags"]
            require(first == CALL and flags.get("jiyeon_romance_started")
                    and not flags.get("jiyeon_left") and [228, "arc_jiyeon_verdict_decision", 0] in choices,
                    f"{self.name}: ending without the accepted verdict")
        require(fingerprint(self.live) == patch["stamp"], f"{self.name}: arrival path or memory changed")
        original = with_answers(self.name, prior["weeks"], choices, patch["undo"])
        if first != CALL:
            # Meeting as friends must not import the exam couple's phone call.
            def old_calls(records):
                return [row for row in records if row[1] in PAIR[CALL]]
            require(old_calls(original) == old_calls(choices), f"{self.name}: altered legacy Jiyeon visit")
        require(fingerprint(original) == prior["decisions"],
                f"{self.name}: a choice outside the reviewed weeks changed")


def check_controls(source, changes, fingerprint):
    def sample(first):
        return next(name for name in changes["routes"] if first_scene(source, name) == first)

    couple, exam, single = (sample(key) for key in (DAEUN, CALL, ALONE))
    for name, table, w, page in (
        (exam, "weeks", 144, [CALL]),
        (single, "undo", 144, [0]),
        (couple, "weeks", 148, [DAEUN, DAEUN]),
        (couple, "weeks", 150, []),
        (couple, "weeks", 153, ["arc_daeun_proposal"]),
        (exam, "weeks", 148, [ALONE]),
        (exam, "weeks", 150, [SEOUL, SEOUL]),
        (single, "weeks", 148, [DAEUN]),
        (single, "weeks", 150, [PROPOSAL]),
    ):
        broken = deepcopy(changes)
        broken["routes"][name][table][str(w)] = page
        try:
            apply_arrival(source, broken, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"{name}: accepted unrelated or duplicate arrival W{w}")
