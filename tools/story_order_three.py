"""Three Paths: keep the pre-March campaign, check the new buttons against saved answers."""
from copy import deepcopy

from story_order_arrival import CALL, CONTROLS, DAEUN, SEOUL, check_calendar, with_answers
from story_order_spring import campaigns
from story_order_visit import WARNING, check_recovery, require

PARENT = "07415403dc068eba5f484578889bba9ddb5670ab66a68a3dfd713b40a252e7ff"
SAT = "arc_y4_three_promises"
FLOOR = SAT + "_deal_only"
MON = "arc_36_unexpected_hand"
DESK = "arc_y4_borrowed_name"
OLD = {"arc_36_father_comes_to_seoul", "arc_y4_family_table_missed",
       "arc_y4_family_partner_collision", "arc_y4_family_partner_collision_jiyeon",
       "arc_y4_family_commitment_none", "arc_daeun_the_test"}
DAYS = (153, 157, 177)
COST = "arc_y3_cost_after_"
CLOSED = {"sangchul_network_finally_cut", "sangchul_network_fully_cut", "sangchul_reported",
          "sangchul_cut_ties", "sangchul_quietly_distanced", "sangchul_leverage_stopped",
          "sangchul_forgiven", "cleared_father_debt_from_sangchul"}


def carry_floor(controls, reference, fingerprint):
    # Direct controls select visible buttons. Carry the blue train to its
    # new position. Its saved choice remains 2, and Monday still visits Dad.
    require(set(controls) == CONTROLS, "missing Saturday control")
    for name, profile in controls.items():
        picks = profile["choice_overrides"]
        require(reference[name]["policy"] == fingerprint(profile)
                and picks[FLOOR] == {"index": 2, "selection_mode": "direct"}
                and picks[MON] == {"index": 0, "selection_mode": "direct"},
                f"{name}: changed inputs before carrying the train")
        picks[FLOOR]["index"] = 1
        reference[name]["policy"] = fingerprint(profile)


def _train_selections(records):
    require(records[FLOOR] == [153, 2] and records[MON] == [157, 0], "wrong original train controls")
    return {**records, FLOOR: [153, 1]}


def _dates(name, duration):
    if name in ("firm_water", "firm_job") and duration == 173:
        return [153, 157]
    return list(DAYS)


def check_dates(name, first, weeks):
    check_calendar(name, first, weeks)
    entries = [(w, k) for w, page in enumerate(weeks, 1) for k in page]
    dates = [(w, k) for w, k in entries if k.startswith((SAT, MON, DESK))]
    require([w for w, _ in dates] == _dates(name, len(weeks)) and not OLD.intersection(k for _, k in entries)
            and dates[0][1] == (SAT if first == DAEUN else FLOOR)
            and dates[1][1].startswith(MON) and (len(weeks) < 177 or dates[2][1].startswith(DESK)),
            f"{name}: lost, repeated, or obsolete Three Paths meeting")


def _rows(records):
    return sorted([r["turn"], r["event_id"], r["choice_index"], r["three_paths"]]
                  for r in records if "three_paths" in r)


def _desk(partner, original, path):
    if not partner:
        return ("_self", [1, 2]) if original else ("_document_gap", [1, 2, 0])
    stem = "_jiyeon" if partner == "jiyeon" else ""
    if not original:
        stem += "_document_gap"
    if partner == "jiyeon" and path == "ask":
        return stem, [3, 4]
    menu = [1, 0, 2] if original else [0, 1, 2]
    if partner == "daeun":
        menu.append(3)
    return stem, menu


def _flag_group(flags, prefix, expected):
    return {k[len(prefix):] for k in flags if k.startswith(prefix) and flags[k]} == set(expected)


class ThreeTrace:
    def __init__(self, name):
        self.name = name
        self.live = []
        self.buttons = []
        self.logged = []
        self.flags = {}
        self.reason = None

    def observe(self, kind, week, data):
        if kind == "story_enter" and data["event_id"] in (SAT, FLOOR):
            state = data["state_before"]
            flags = state["flags"]
            card = flags.get("jeongseon_invitation", {})
            if card.get("played", 0) > 0 or card.get("marks"):
                self.reason = 47
            elif any(pos.get("quantity", 0) > 0 for pos in state["market"]["portfolio"].values()):
                self.reason = 48
            elif flags.get("y2_fee_invoice_seen"):
                self.reason = 49
            else:
                self.reason = 50
        if kind == "week_close":
            state = data["state_after"]
            if week in DAYS:
                self.flags[week] = state["flags"]
            self.logged.extend(_rows(r for r in state["event_log"] if r["turn"] == week))
        if kind != "story_choice":
            return
        event = data["event_id"]
        events = data.get("state_delta", {}).get("event_log", {}).get("appended_tail", [])
        rows = _rows(events)
        if not rows and "three_paths" not in data and "three_paths_choice" not in data:
            return
        button, answer = data["authored_index"], data["three_paths_choice"]
        require(week in DAYS and type(button) is int and type(answer) is int
                and data["display_index"] == button + 1 and data["choice_text"].strip()
                and rows == [[week, event, answer, data["three_paths"]]],
                f"{self.name}: uncommitted button W{week}")
        cash = 0
        if week == 153 and answer == 2:
            cash = 1_800_000
        if week == 177 and answer == 3 and data["three_paths"]["partner"] == "daeun":
            cash = 30_000_000
        changed = data["state_delta"]["scalar"]["changed"].get("money")
        require([e.get("choice_cash", 0) for e in events if "three_paths" in e] == [cash]
                and (changed["after"] - changed["before"] if changed else 0) == cash,
                f"{self.name}: unexpected amount for train or signature W{week}")
        self.live.extend(rows)
        self.buttons.append(button)

    def _meetings(self, partner, receipts):
        (_, sat, picked, start), (_, mon, repaired, monday) = self.live[:2]
        train, second = self.buttons[:2]
        before, after = self.flags[153], self.flags[157]
        targets = ["father", "deal", "person"]
        missed = [v for i, v in enumerate(targets) if i != train]
        require(train in range(3) and picked == [0, 2, 1][train]
                and all(r[3]["partner"] == partner for r in self.live)
                and start["part"] == "sat" and start["path"] == "" and before.get(SAT + "_seen")
                and sat == (SAT if partner == "daeun" else FLOOR)
                and _flag_group(before, SAT + "_protected_", [targets[train]])
                and _flag_group(before, SAT + "_missed_", missed)
                and before.get("arc_36_father_visit_seen")
                and bool(before.get("made_time_for_father")) == (train == 0)
                and bool(before.get("delayed_father_visit")) == (train == 1),
                f"{self.name}: wrong train or missed appointment")
        require(second in (0, 1) and repaired == (1-second if train == 0 else second)
                and monday["part"] == "mon" and monday["path"] == "" and monday["protected"] == train
                and mon == MON + ["_person_deal", "", "_father_deal"][train]
                and monday["broker"] == start["broker"] and monday["held"] is start["held"]
                and after.get("arc_36_unexpected_hand_seen") and after.get("arc_y4_missed_cost_seen")
                and _flag_group(after, "arc_y4_missed_cost_repaired_", [missed[second]]),
                f"{self.name}: Monday must repair exactly one missed meeting")
        if len(self.live) == 2:
            self._memories(receipts, start, None)
            return
        _, desk, answer, paper = self.live[2]
        button, signed = self.buttons[2], self.flags[177]
        original = train == 1 or missed[second] == "deal"
        suffix, targets = _desk(partner, original, paper["path"])
        asked = partner == "jiyeon" and answer in (3, 4)
        took = partner == "daeun" and answer == 3
        require(paper["part"] == "desk" and paper["original"] is original and desk == DESK + suffix
                and paper["path"] == ("ask" if asked else "")
                and button in range(len(targets)) and answer == targets[button]
                and signed.get(DESK + "_seen") and not signed.get("arc_y4_family_table_seen")
                and bool(signed.get("three_paths_daeun_signed")) == took
                and bool(signed.get("arc_daeun_test_seen")) == took
                and (not took or (signed.get("crossed_line") and signed.get("used_daeun_as_means")))
                and bool(signed.get("three_paths_jiyeon_asked")) == asked
                and bool(signed.get("three_paths_jiyeon_admitted")) == (asked and answer == 3)
                and bool(signed.get("three_paths_jiyeon_lied")) == (asked and answer == 4),
                f"{self.name}: unearned form, signature or confession")
        label = None
        if answer == 2:
            label = "withdrew_request"
        elif not partner and answer == 1:
            label = "own_name_counteroffer"
        elif original and answer == 1:
            label = "partner_review_only"
        elif answer in (0, 1):
            label = "requested_complete_terms" if answer == 0 and not original else "reduced_to_self"
        require(_flag_group(signed, DESK + "_", ["seen"] + ([label] if label else [])),
                f"{self.name}: wrong contract flags")
        self._memories(receipts, start, paper)

    def _memories(self, receipts, start, paper):
        events = {r["event_id"]: r for r in receipts if r["turn"] < 153}
        picks = {k: r["choice_index"] for k, r in events.items()}
        bike = picks.get("arc_y2_twenty_receipt")
        bus = picks.get("arc_y2_twenty_bus")
        bicycle = 230 if bike == 0 else 231 if bike == 1 and bus in (0, 2) else 0
        prior = self.flags[153]
        held = prior.get("daeun_envelope_held") and not any(prior.get("daeun_envelope_" + k)
                                                           for k in ("mother", "bus", "door"))
        witness = "callback_jaehyuk_reported_witness" in picks
        known = picks.get("arc_y2_fee_price") in (0, 1)
        store = events.get("arc_y2_autumn_store", {}).get("autumn_answers", "")
        hill = events.get("arc_y2_autumn_hill", {}).get("autumn_answers", "")
        told = len(store) == 5 and picks.get("ep4_bus") == 2 and picks.get("ep4_goal") == 0
        require(start["held"] is bool(held) and start["news"] is witness
                and start["knows_jo"] is known and start["reason"] == self.reason
                and (not known or start["reason"] != 50)
                and start["friend"] is bool(prior.get("arc_intro_hyunsu_seen")),
                f"{self.name}: wrong envelope, witness, friend or reason")
        if paper is not None:
            require(paper["bike"] == bicycle
                and paper["knows_sangchul"] is ("arc_y3_imga_cafe" in picks)
                and paper["told"] is told and paper["learned"] is (picks.get("arc_invest_guidance") == 0)
                and paper["slippers"] is (len(hill) == 3 and not prior.get("autumn_package_seen"))
                and start["friend"] is paper["friend"]
                and paper["engaged"] is (paper["partner"] == "daeun" and bool(self.flags[177].get("daeun_married")))
                and paper["room"] is (paper["home"] == "goshiwon_room"),
                f"{self.name}: wrong envelope, trial, witness or memory")
        for week, m in ((153, start), (177, paper)):
            if m is None:
                continue
            flags = self.flags[week]
            shut = any(flags.get(k) for k in CLOSED) or (not flags.get("sangchul_used_fully")
                    and (flags.get("cut_sangchul_network") or flags.get("sangchul_network_final_use")))
            broker = next((k for k in ("leveraged", "buried") if COST + k in picks and not shut), "jo")
            require(m["broker"] == broker, f"{self.name}: incorrect broker at W{week}")

    def compare(self, final, choices, arrival, expected, fingerprint):
        first, prior, spring = arrival
        last, patch = expected
        log = [r for group in final["flags"]["full_story_flow_preview"]["read_receipts"].values() for r in group]
        dates = _dates(self.name, patch.get("duration", 240))
        if 177 not in dates:
            require(final["ending_id"] == "burnout" and 177 not in self.flags
                    and not final["flags"].get(DESK + "_seen")
                    and not final["flags"].get("three_paths_daeun_signed"),
                    f"{self.name}: signature after an early ending")
        require(self.logged == self.live == _rows(log) and [row[0] for row in self.live] == dates
                and fingerprint(self.live) == patch["stamp"], f"{self.name}: missing or changed Three Paths receipt")
        partner = "daeun" if first == DAEUN else "jiyeon" if first == CALL and [150, SEOUL, 0] in choices else ""
        self._meetings(partner, log)
        flags = final["flags"]
        if partner == "jiyeon":
            returns = [r for r in choices if r[1] == "arc_jiyeon_year5_return"]
            week = 197 if any("last_coin" in r and r["event_id"] == "arc_jiyeon_year5_return"
                              for page in flags["full_story_flow_preview"]["read_receipts"].values()
                              for r in page) else 194
            stayed = returns == [[week, "arc_jiyeon_year5_return", 0]]
            require((stayed or returns == [[week, "arc_jiyeon_year5_return", 1]])
                    and bool(flags.get("arc_jiyeon_wedding_gap_seen")) == stayed
                    and bool(flags.get("arc_jiyeon_wedding_night_seen")) == stayed,
                    f"{self.name}: wedding inconsistent with the reply on returning to Seoul")
        if final["ending_id"] == "sangchul_reckoning":
            require(not flags.get("father_passed")
                    and (flags.get("sangchul_reported") or flags.get("cleared_father_debt_from_sangchul")),
                    f"{self.name}: no debt resolution before the ending")
        # A follow-up on a signed name still needs the earlier wedding and
        # the actual signature. Merely appearing in a review is not consent.
        wedding = any(k == "arc_daeun_wedding_day" for _, k, _ in choices)
        later = [w for w, k, _ in choices if k == "arc_daeun_final_choice_decision"]
        signed = self.flags.get(177, {}).get("three_paths_daeun_signed")
        released = flags.get("daeun_name_released")
        require(later == ([228] if signed and wedding and not released else []),
                f"{self.name}: missing or unexpected second signature decision")

        # Check each intermediate campaign exactly. Fold the two reviewed
        # changes only for the earlier check so it still verifies LIVE family,
        # hospital, station and verdict choices rather than the old answers.
        previous = with_answers(self.name, last["weeks"], choices, patch["undo"])
        require(fingerprint(previous) == last["decisions"], f"{self.name}: unrelated choice changed")
        old = with_answers(self.name, prior["weeks"], previous, spring["undo"])
        joined = {}
        for key in spring["undo"].keys() | patch["undo"].keys():
            a = [r for r in old if r[0] == int(key)]
            if a != [r for r in choices if r[0] == int(key)]:
                joined[key] = [r[2] for r in a]
        return first, prior, dict(spring, undo=joined)


def apply_three(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == PARENT == changes["parent"] and prior.keys() == changes["routes"].keys(),
            "wrong campaigns before Three Paths")
    result = deepcopy(source)
    result["three"] = {}
    result["health_after_152"] = changes["health_after_152"]
    require({k: len(v) for k, v in result["health_after_152"].items()}
            == {"pressure": 88, "overtime": 58, "days_off": 88}, "missing historical health readings")
    for name, patch in changes["routes"].items():
        old = prior[name]
        duration = len(old["weeks"])
        if name in ("firm_job", "firm_water"):
            # The second trip to meet Dad is gone. The pressure signal is
            # earlier, before both the wedding preparations and the signature.
            require(old["ending"] == "burnout" and duration == 181, "wrong pre-March startup")
            duration = 183
            result["weekend"][name]["health"] = {"159": 21, "161": 20}
        if name == "overtime":
            require(old["ending"] == "burnout" and duration == 210, "wrong pre-March overtime")
            duration = 240
        weeks = (old["weeks"] + [None] * max(0, duration - len(old["weeks"])))[:duration]
        for key in patch["weeks"].keys() | patch["undo"].keys():
            limit = duration if key in patch["weeks"] else max(duration, len(old["weeks"]))
            require(str(int(key)) == key and 153 <= int(key) <= limit, f"{name}: unrelated change W{key}")
        for key, ids in patch["weeks"].items():
            i = int(key) - 1
            require(ids != weeks[i] and type(ids) is list and all(type(k) is str and k for k in ids),
                    f"{name}: malformed Three Paths week {key}")
            weeks[i] = ids
        require(None not in weeks, f"{name}: missing intervening week")
        check_dates(name, source["arrival"][name][0], weeks)
        result["three"][name] = (old, patch)
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"])
        if name == "overtime":
            target["ending"] = "jiyeon_man"
        elif name in ("rest", "gamble_chase_job", "pressure", "rested"):
            require(old["ending"] == "jiyeon_man", f"{name}: wrong original return to Seoul")
            target["ending"] = "sangchul_reckoning"
        elif name in ("diligent_s01", "gamble_small_job"):
            # Both no longer choose to coordinate care at W181, closing
            # the late phone call. ArrivalTrace checks the medical facts.
            require(old["ending"] == "late_call" and "arc_father_passing" in weeks[187]
                    and patch["undo"].get("181") == [2],
                    f"{name}: wrong original care coordination")
            target["ending"] = "career_climber" if name == "diligent_s01" else "ordinary_life"
        if duration >= 188:
            hospital = {"arc_father_passing", "arc_y4_father_crisis_stabilized"}.intersection(weeks[187])
            require(len(hospital) == 1, f"{name}: missing or conflicting visit at W188")
            status = "father_passed" if "arc_father_passing" in hospital else "father_alive"
            seen = set(old["observed"]) - {"father_alive", "father_passed"}
            target["observed"] = sorted(seen | {status})
    return result


def check_three_recovery(reference, selections, choices, hp, endings):
    # Keep the former W166 split executable. The same inputs no longer draw
    # that warning. Never substitute old health for a current measurement.
    past, health, verdicts = {}, {}, {}
    for name in CONTROLS:
        prior, changes = reference["three"][name]
        past[name] = with_answers(name, prior["weeks"], choices[name], changes["undo"])
        tail = "pressure" if name == "rested" else name
        health[name] = hp[name][:152] + reference["health_after_152"][tail]
        verdicts[name] = prior["ending"]
    check_recovery(selections, past, health, verdicts, arrival=True)
    # Start from the checked EP1 controls. The separate Seoul trip is now
    # inside the Saturday scene. No other registered intent may disappear.
    picks = _train_selections(selections)
    active = {k for _, k, _ in past["pressure"] if k in picks} - {"arc_36_father_comes_to_seoul"}
    require(len(active) == 50 and set(choices) == CONTROLS, "missing registered responses")
    for key, records in choices.items():
        decided = [r for r in records if r[1] in picks]
        extra = [[228, "work_burnout_monday", 0]] if key == "pressure" else []
        require({k for _, k, _ in decided} == active and len(decided) == 50 + len(extra)
                and [r for r in decided if r[0] >= 212] == extra
                and all(i == picks[k][1] for _, k, i in decided)
                and [153, FLOOR, 1] in records and [157, MON, 0] in records
                and [177, DESK + "_jiyeon", 0] in records,
                f"{key}: changed control, appointment, or signature")

    # This pair now reaches the warning in the final year.
    # Both survive, but the warning must be the first different decision.
    a, b = choices["pressure"], choices["rested"]
    require((len(a), len(b)) == (230, 226) and a[:209] == b[:209]
            and [126, "health_checkup_00", 0] in a[:209] and [202, "health_checkup_reminder", 1] in a[:209]
            and [194, "arc_jiyeon_year5_return", 1] in a[:209]
            and a[209] == [217, WARNING, 1] and b[209] == [217, WARNING, 2]
            and [218, "health_burnout_signal", 1] in a and [228, "work_burnout_monday", 0] in a,
            "first different choice should be the W217 warning")
    left, right = hp["pressure"], hp["rested"]
    require(len(left) == len(right) == 240 and left[:216] == right[:216] and left[212:214] == [46, 44]
            and left[215:223] == [32, 20, 14, 11, 6, 6, 6, 6]
            and right[215:223] == [32, 37, 37, 37, 38, 41, 44, 45]
            and (left[-1], right[-1]) == (25, 52)
            and endings["pressure"] == endings["rested"] == "sangchul_reckoning",
            "wrong rest and overtime consequences after W217")

    # The other pair books the W158 checkup. Neither gets a warning, so
    # their unused warning overrides must not influence later decisions.
    a, b = choices["overtime"], choices["days_off"]
    left, right = hp["overtime"], hp["days_off"]
    require(a == b and len(a) == 232 and all(k != WARNING for _, k, _ in a)
            and [126, "health_checkup_00", 1] in a and [156, "health_sleep_debt", 0] in a
            and [158, "health_checkup_reminder", 0] in a and [173, "work_burnout_monday", 0] in a
            and [194, "arc_jiyeon_year5_return", 0] in a and [202, "health_checkup_reminder", 0] in a
            and left == right and len(left) == 240 and left[156:159] == [41, 53, 56]
            and left[170:174] == [40, 39, 42, 45] and left[212:214] == [71, 69] and left[-1] == 45
            and endings["overtime"] == endings["days_off"] == "jiyeon_man",
            "changed checkup, health or ending for the pair without a warning")


def check_controls(source, changes, fingerprint):
    key = next(iter(changes["routes"]))
    for table, week, events in (
        ("weeks", 144, [SAT]), ("undo", 152, [0]), ("weeks", 153, []),
        ("weeks", 154, [SAT]), ("weeks", 157, [MON, MON]),
        ("weeks", 158, ["arc_36_father_comes_to_seoul"]),
        ("weeks", 167, ["arc_y4_family_table_missed"]),
        ("weeks", 177, []), ("weeks", 182, ["arc_daeun_the_test"]),
    ):
        broken = deepcopy(changes)
        broken["routes"][key][table][str(week)] = events
        try:
            apply_three(source, broken, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"{key}: accepted unrelated or duplicate Three Paths entry W{week}")
