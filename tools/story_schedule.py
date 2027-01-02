"""The weekly table is executable only where the director returns its choice."""
from __future__ import annotations

import json
import re
from pathlib import Path

from scene_presupposition_audit import scalar_test

ROOT = Path(__file__).resolve().parents[1]
TABLE = ROOT / "content/meta/story_schedule.json"
FATHER_CONTEXT = ', {"father_passed": father_is_passed}'
EXAM_PROBE = ', {"hyunsu_receipt": _core_loop_v2_hyunsu_result_evidence}'
EXAM_SNAPSHOT = ', {"hyunsu_receipt": v2_hyunsu_receipt_known}'
PAY_QUERY = ', {"paid_job": _has_pay_for_story}'
LOSS_QUERY = ', {"unrealized_loss": _has_current_investment_loss}'
WORK_QUERY = ', {"father_passed": father_is_passed, "story_rule": _story_event_prerequisites_met}'
RULE_QUERY = ', {"story_rule": _story_event_prerequisites_met}'
AGE_QUERY = ', {"preview_only": preview_only}'
FINALE_QUERY = ', {"finale_locked": chapter5_finale_locked, "w220_reserved": _chapter5_general_w220_reserves_generic}'
SLOT_CONTEXT = {
    "family_door": FATHER_CONTEXT,
    "final_half": FINALE_QUERY, "third_year_returns": FATHER_CONTEXT,
    "year_boundary": AGE_QUERY, "asset_milestones": FATHER_CONTEXT,
    "specialization": RULE_QUERY, "specialization_outcomes": RULE_QUERY,
    "first_salary": PAY_QUERY, "first_loss": LOSS_QUERY,
    "work_and_assets": WORK_QUERY, "wealth_isolation": FATHER_CONTEXT,
    "opening": FATHER_CONTEXT, "new_game_plus": FATHER_CONTEXT, "father_calls": FATHER_CONTEXT,
    "parents_visit": FATHER_CONTEXT, "year_two_close": FATHER_CONTEXT,
    "exam_calendar": EXAM_PROBE, "study_and_exam": EXAM_SNAPSHOT,
    "third_year_memories": FATHER_CONTEXT, "fourth_year_pressures": FATHER_CONTEXT,
}
CALL = re.compile(r'var (\w+) := STORY_SCHEDULER\.pick\("(\w+)", (?:t|GameState\.turn), f(?:' +
                  "|".join(map(re.escape, dict.fromkeys(SLOT_CONTEXT.values()))) + r')?\)')
META_FLAGS = frozenset(re.findall(r'data\["(\w+)"\] = true',
                                  (ROOT / "autoloads/MetaProgression.gd").read_text(encoding="utf-8")))
KEYS = ("present", "all", "none")
FILM_CHECKS = ("unread_introduction", "track_visited", "second_shop_visit", "free_week", "has_invitations",
               "jiyeon_shared_number", "pending_invitation", "room_for_introduction", "reunion_photo", "first_year_office")
# Each bridge slot can consume a choice and then fall through to the next.
BRIDGE_SLOTS = ("first_settlement", "thin_wall", "investment_guidance",
                "first_salary", "office_routine", "night_routine")
STORY_RULES = json.loads((ROOT / "content/meta/story_rules.json").read_text(encoding="utf-8"))["events"]


def gd_flag_list(path, key):
    body = (ROOT / path).read_text(encoding="utf-8").split("const " + key + " := [", 1)[1].split("]", 1)[0]
    return set(re.findall(r'"([a-z0-9_]+)"', body))


# Use the same separation receipts as StoryVisits.daeun_ended and arc_flow_sim.
DAEUN_EXITS = (gd_flag_list("autoloads/GameState.gd", "DAEUN_CHOICE_SEPARATION_FLAGS")
               | gd_flag_list("systems/StoryVisits.gd", "DA_END"))
SANGCHUL_CLOSED = gd_flag_list("systems/StoryVisits.gd", "SANGCHUL_CLOSED")


def require(ok, where):
    if not ok:
        raise ValueError("invalid story schedule: " + where)


def name(key):
    return isinstance(key, str) and bool(re.fullmatch("[a-zA-Z0-9_]+", key))


def validate_conditions(conditions, where, *, alternative=False):
    require(isinstance(conditions, dict) and set(conditions) <= {
        "max_mental", "has_item", "daeun_photo_ready", "daeun_recall_ready",
        *KEYS, *FILM_CHECKS, "week_after_choice", "can_upgrade_housing", "age", "job", "min_money", "max_money", "relationship", "hanbit_rescue",
        "first_line", "closed_visit", "full_run", "changwon", "door212", "first_arrival", "three_paths", "daeun_weekend", "player_route", "tendency", "any_of", "unless_daeun_ended", "unless_sangchul_closed", "min_assets", "assets_below", "housing",
        "meta", "first_meeting", "after_meeting", "hanbit", "hanbit_requires", "meeting_receipt", "unless_read", "choice_receipt", "unmet",
        "unless_finale_locked", "unless_w220_reserved", "unless_chapter5_product", "father_passed", "available_in_build", "exclude_housing", "unless_shared_home",
        "hyunsu_receipt", "unless_deferred", "unless_deferred_event", "from_week", "guarantee_reserved",
        "min_job_tenure", "max_job_tenure", "exclude_job_category", "paid_job", "standard_pay_window",
        "min_money_weeks", "min_human_weeks", "max_human_weeks", "min_money_week_lead", "has_local_partner",
        "min_grind_streak_weeks", "min_investment_skill", "unrealized_loss", "story_rule", "min_route_total", "orthodox_at_least_tied",
        "after_flag_week", "through_week", "unless_consumed", "unless_completed"}, where)
    for field in ("min_money_weeks", "min_human_weeks", "max_human_weeks"):
        if field in conditions:
            count = conditions[field]
            require(type(count) is int and 0 <= count <= 240, where + " " + field)
    require(conditions.get("min_human_weeks", 0) <= conditions.get("max_human_weeks", 240),
            where + " human week range")
    for field in ("min_grind_streak_weeks", "min_money_week_lead"):
        if field in conditions:
            count = conditions[field]
            require(type(count) is int and 1 <= count <= 240, where + " " + field)
    if "max_mental" in conditions:
        limit = conditions["max_mental"]
        require(type(limit) is int and 0 <= limit <= 100, where + " max_mental")
    for field in ("has_item", "week_after_choice", "after_flag_week", "unless_consumed", "unless_completed", "hanbit_requires"):
        if field in conditions:
            require(name(conditions[field]), where + " " + field)
    for field in ("from_week", "through_week"):
        if field in conditions:
            week = conditions[field]
            require(alternative and type(week) is int and 1 <= week <= 240, where + " " + field)
    if "from_week" in conditions and "through_week" in conditions:
        require(conditions["from_week"] <= conditions["through_week"], where + " week interval")
    for field in ("min_job_tenure", "max_job_tenure", "min_investment_skill", "min_route_total"):
        if field in conditions:
            require(type(conditions[field]) is int and conditions[field] >= 0, where + " " + field)
    for field in (*FILM_CHECKS, "daeun_photo_ready", "daeun_recall_ready", "has_local_partner",
                  "unless_daeun_ended", "unless_sangchul_closed", "unless_finale_locked", "unless_w220_reserved", "unless_chapter5_product",
                  "can_upgrade_housing", "paid_job", "standard_pay_window",
                  "unrealized_loss", "story_rule", "unless_shared_home", "orthodox_at_least_tied"):
        if field in conditions:
            require(conditions[field] is True, where + " " + field)
    if "exclude_job_category" in conditions:
        require(name(conditions["exclude_job_category"]), where + " job category")
    if "max_job_tenure" in conditions:
        require(conditions.get("min_job_tenure", 0) <= conditions["max_job_tenure"], where + " tenure")
    if any(field in conditions for field in ("min_job_tenure", "max_job_tenure", "exclude_job_category", "paid_job")):
        require(conditions.get("job") != "", where + " incompatible job requirements")
    if "guarantee_reserved" in conditions:
        require(type(conditions["guarantee_reserved"]) is bool, where + " guarantee reservation")
    if "hyunsu_receipt" in conditions:
        require(type(conditions["hyunsu_receipt"]) is bool, where + " exam evidence")
    if "unless_deferred" in conditions:
        require(conditions["unless_deferred"] is True, where + " pending event")
    if "unless_deferred_event" in conditions:
        require(name(conditions["unless_deferred_event"]) and "unless_deferred" not in conditions,
                where + " named pending event")
    if "meta" in conditions:
        require(name(conditions["meta"]) and conditions["meta"] in META_FLAGS, where + " meta")
    if "first_meeting" in conditions:
        require(conditions["first_meeting"] in ("sangchul", "daeun"), where + " first meeting")
    if "first_line" in conditions:
        require(not alternative and conditions.get("full_run") is True and
                conditions["first_line"] in ("refused", "returned", "handed_over"),
                where + " January decision")
    if "closed_visit" in conditions:
        rule = conditions["closed_visit"]
        require(not alternative and conditions.get("full_run") is True and isinstance(rule, dict)
                and set(rule) == {"after", "activity", "min_weeks"} and name(rule["after"])
                and rule["activity"] in ("racetrack", "holdem", "jeongseon_casino")
                and type(rule["min_weeks"]) is int and 1 <= rule["min_weeks"] <= 240,
                where + " closed visit")
    if "unmet" in conditions:
        require(not alternative and conditions.get("unread_introduction") and conditions.get("free_week")
                and conditions["unmet"] in ("sangchul", "daeun", "hyunsu", "mentor", "jiyeon", "jaehyuk"),
                where + " unmet character")
    if "choice_receipt" in conditions:
        reply = conditions["choice_receipt"]
        require(not alternative and conditions.get("full_run") is True and isinstance(reply, dict)
                and set(reply) == {"event", "index", "min_week"} and name(reply["event"])
                and type(reply["index"]) is int and reply["index"] >= 0
                and type(reply["min_week"]) is int and 1 <= reply["min_week"] <= 240,
                where + " choice receipt")
    if "meeting_receipt" in conditions:
        receipt = conditions["meeting_receipt"]
        require(not alternative and conditions.get("full_run") is True
                and isinstance(receipt, dict) and set(receipt) == {"event", "weeks_ago"}
                and name(receipt["event"]), where + " meeting receipt")
        span = receipt["weeks_ago"]
        require(isinstance(span, list) and len(span) == 2
                and all(type(n) is int for n in span) and 1 <= span[0] <= span[1] <= 240,
                where + " receipt interval")
    if "unless_read" in conditions:
        blocked = conditions["unless_read"]
        require(not alternative and conditions.get("full_run") is True and
                (name(blocked) or (isinstance(blocked, list) and len(blocked) >= 2
                 and all(map(name, blocked)) and len(set(blocked)) == len(blocked))),
                where + " prior reading")
    if "after_meeting" in conditions:
        delay = conditions["after_meeting"]
        require(isinstance(delay, dict) and set(delay) == {"person", "weeks"}
                and delay["person"] in ("sangchul", "daeun", "hyunsu", "mentor", "jiyeon", "jaehyuk")
                and type(delay["weeks"]) is int and 1 <= delay["weeks"] <= 240,
                where + " meeting interval")
    if "father_passed" in conditions:
        require(type(conditions["father_passed"]) is bool, where + " father")
    if "available_in_build" in conditions:
        require(conditions["available_in_build"] is True, where + " build gate")
    if "age" in conditions:
        require(type(conditions["age"]) is int and 33 <= conditions["age"] <= 37, where + " age")
    for field in ("housing", "exclude_housing"):
        if field in conditions:
            require(name(conditions[field]), where + " " + field)
    require(not {"housing", "exclude_housing"} <= conditions.keys(), where + " conflicting housing filters")
    require(type(conditions.get("daeun_weekend", False)) is bool, where + " April visit")
    if "changwon" in conditions:
        require(not alternative and conditions.get("full_run") is True and conditions["changwon"] is True,
                where + " changwon")
    if "door212" in conditions:
        require(not alternative and conditions.get("full_run") is True and conditions["door212"] is True,
                where + " door212")
    if "three_paths" in conditions:
        require(not alternative and conditions.get("full_run") is True and conditions["three_paths"] is True,
                where + " three_paths")
    if "first_arrival" in conditions:
        require(not alternative and conditions.get("full_run") is True and conditions["first_arrival"] is True,
                where + " first_arrival")
    require(type(conditions.get("full_run", False)) is bool, where + " full_run")
    if "player_route" in conditions:
        require(conditions["player_route"] in ("none", "직장형", "투자형", "창업형"), where + " player route")
    require(conditions.get("tendency", "") in ("", "career", "invest", "found"),
            where + " tendency")
    if "any_of" in conditions:
        branches = conditions["any_of"]
        require(not alternative and isinstance(branches, list) and len(branches) >= 2,
                where + " any_of")
        for branch in branches:
            require(branch, where + " empty alternative")
            validate_conditions(branch, where, alternative=True)
    for key in KEYS:
        items = conditions.get(key, [])
        require(type(items) is list and all(name(k) for k in items)
                and len(set(items)) == len(items), where)
    require(not set(conditions.get("all", [])) & set(conditions.get("none", [])), where)
    job = conditions.get("job", "")
    require(job == "" or name(job), where)
    for key in ("min_money", "max_money", "min_assets", "assets_below"):
        require(type(conditions.get(key, 0)) is int, where)
    if {"min_money", "max_money"} <= conditions.keys():
        require(conditions["min_money"] <= conditions["max_money"], where)
    require(conditions.get("hanbit_rescue", True) is True, where)
    if {"min_assets", "assets_below"} <= conditions.keys():
        require(conditions["min_assets"] < conditions["assets_below"], where + " assets")
    if "relationship" in conditions:
        r = conditions["relationship"]
        require(isinstance(r, dict) and set(r) <= {"person", "min_affinity", "stages", "shop_invitation", "read_stage", "read_affinity"}
                and name(r.get("person")) and len(r) > 1, where)
        require(type(r.get("min_affinity", 0)) is int, where)
        if "read_stage" in r:
            require(alternative and r["read_stage"] is True and set(conditions) == {"relationship"}
                    and set(r) == {"person", "stages", "read_stage"}, where + " legacy stage read")
        if "read_affinity" in r:
            require(not alternative and r["read_affinity"] is True
                    and set(r) == {"person", "min_affinity", "read_affinity"}
                    and "all" in conditions and set(conditions) <= {"all", "relationship", "none"},
                    where + " read affinity after prerequisites")
        if "shop_invitation" in r:
            require(r["shop_invitation"] is True and r["person"] == "daeun"
                    and "min_affinity" in r, where + " shop invitation")
        if "stages" in r:
            require(type(r["stages"]) is list and r["stages"] and all(map(name, r["stages"])), where)


def rule_clauses(event_id):
    """Mirror only supported prerequisite facts. The story ledger owns their values."""
    rule = STORY_RULES.get(event_id, {}).get("logic", {}).get("prerequisites", {})
    require(set(rule) == {"all"} and rule["all"], event_id + " prerequisite group")
    for clause in rule["all"]:
        path = clause.get("path", "")
        require(path in ("turn", "player.job.id", "player.investment_skill") or
                (path.startswith("flags.") and name(path[6:])), event_id + " fact path")
        require(set(clause) == {"path", "op", "value"} and
                clause["op"] in ("gte", "lte", "in", "eq", "neq"), event_id + " fact operator")
    return rule["all"]


def validate_rule_window(row, where):
    # An undated rule (a pending decision) and an open-ended result both
    # lack a deadline. Never let the schedule silently add or drop one.
    bounds = {"gte": 1, "lte": None}
    seen = set()
    for clause in rule_clauses(row["id"]):
        if clause["path"] != "turn":
            continue
        op = clause["op"]
        require(op in bounds and op not in seen and type(clause["value"]) is int,
                where + " ambiguous rule window")
        seen.add(op)
        bounds[op] = clause["value"]
    require(row["weeks"] == [bounds["gte"], bounds["lte"]], where + " story rule window")


def _routing_source(main):
    """Inspect the recovery helper where the weekly director consumes its result."""
    def body(method):
        parts = main.split("func " + method + "(")
        require(len(parts) == 2, "missing or duplicate " + method)
        return parts[1].split("\nfunc ", 1)[0]

    director = body("_next_arc_id")
    graph = body("_story_graph_contract_event_id")
    call = "var graph_contract_id := _story_graph_contract_event_id("
    route = (call + "\n\t\tt, f, father_is_passed)\n"
             "\tif not graph_contract_id.is_empty():\n\t\treturn graph_contract_id")
    require(director.count("_story_graph_contract_event_id(") == 1 and route in director,
            "unwired graph recovery")
    head, tail = director.split(call)
    require(0 <= head.find("return spring") < head.find('STORY_SCHEDULER.pick("jiyeon_promises"')
            < head.find('STORY_SCHEDULER.pick("first_year_reunion"'), "keep contact after spring and before reunion")
    # A reunion already earned takes precedence over an otherwise free week.
    require(0 <= head.find("return reunion") < head.find('STORY_SCHEDULER.pick("first_year_choices"')
            < head.find('STORY_SCHEDULER.pick("first_year_returns"') < head.find("YEAR_TWO_FILM.scheduled("),
            "first-year choices must follow the reunion and precede the first-line callback")
    recall = body("_full_story_rhythm_recall_id")
    require('STORY_SCHEDULER.reserved("first_year_returns", GameState.turn, GameState.flags)' in recall
            and 'reservations = reservations + [{"event_id": reserved}]' in recall
            and "EventManager.deferred_event_is_eligible, [], reservations)" in recall,
            "earned callbacks must stay out of ordinary recall before their scheduled week")
    require('STORY_SCHEDULER.pick("year_boundary"' in head,
            "chapter cards and last nights must precede recovery")
    require('STORY_SCHEDULER.pick("first_month_home"' in graph,
            "the first month belongs to the monthly story router")
    return head + "\n" + graph + "\n" + tail


def validate_hanbit(rows):
    """Both the story picker and the demo appointment lookup must yield a single date."""
    interview, offer = "v2_hanbit_interview", "v2_hanbit_offer_message"
    legacy, interviews, replies = {}, {}, {}
    weeks = set()
    for row in rows:
        event = row["id"]
        first, last = row["weeks"]
        when = row["when"]
        where = f"hanbit_recruitment/{event} W{first}"
        require(first == last and first not in weeks and event in (interview, offer)
                and set(when) == {"full_run", "hanbit"} and when["full_run"] is True
                and "prefer" not in row, where + " unique appointment")
        weeks.add(first)
        rule = when["hanbit"]
        require(isinstance(rule, dict), where)
        if "legacy" in rule:
            require(set(rule) == {"legacy"} and rule["legacy"] is True and event not in legacy,
                    where + " legacy appointment")
            legacy[event] = first
            continue
        require(all(type(value) is int and 1 <= value < first for value in rule.values()), where + " prior weeks")
        if event == interview:
            require(set(rule) == {"submitted", "practiced"} and rule["submitted"] < rule["practiced"],
                    where + " application and practice")
            interviews[first] = rule["submitted"]
        else:
            require(set(rule) == {"interviewed"} and rule["interviewed"] not in replies, where + " interview")
            replies[rule["interviewed"]] = first
    require(set(legacy) == {interview, offer} and 1 < legacy[interview] < legacy[offer], "legacy hiring order")
    require(interviews and interviews.keys() == replies.keys(), "each interview must have its own reply")
    previous = 1
    for week in sorted(interviews):
        require(previous < interviews[week], "overlapping application rounds")
        previous = replies[week]


def _autumn_call(block, slots):
    """Trace the receipt-gated pick inside YearTwoFilm, before the legacy fork."""
    director = ("var year_two := YEAR_TWO_FILM.scheduled(t, father_is_passed)\n"
                "\t\tif not year_two.is_empty():\n\t\t\treturn year_two")
    require(block.count(director) == 1 and 0 <= block.find('pick("first_year_returns"')
            < block.find(director) < block.find('pick("fork_receipts"'), "autumn priority")
    film = (ROOT / "systems/YearTwoFilm.gd").read_text(encoding="utf-8")
    film = film.partition("static func scheduled(")[2].split("\nstatic func ", 1)[0]
    handoff = ('if week >= 81 and week <= 92:\n'
               '\t\treturn preload("res://systems/AutumnMeetings.gd").new().due(week)')
    require(handoff in film, "missing autumn week window")
    source = (ROOT / "systems/AutumnMeetings.gd").read_text(encoding="utf-8")
    due = source.partition("func due(")[2].split("\nfunc ", 1)[0]
    pick = 'var id := SCHEDULE.pick("autumn_meetings", week, GameState.flags)'
    require(source.count(pick) == 1 and 0 <= due.find(pick) < due.find("committed(seed)")
            < due.find("show(seed, paid, day,") < due.find("return id if"),
            "autumn must return only an earned encounter")
    rows = slots.get("autumn_meetings")
    require(isinstance(rows, list) and rows, "autumn schedule missing")
    owners = source.partition("const SCENES := {")[2].split("}", 1)[0]
    expected = set(re.findall(r'"(arc_y2_autumn_\w+)"', owners))
    require(len(rows) == len(expected) and all(
        isinstance(row, dict) and isinstance(row.get("when"), dict)
        and row["when"].get("full_run") is True and "fallback" not in row for row in rows)
        and {row.get("id") for row in rows} == expected, "invalid autumn receipt calendar")


def _family_call(slots):
    """Check the extra December root separately from the old W96 visit."""
    controller = (ROOT / "systems/FamilyDoor.gd").read_text(encoding="utf-8")
    film = (ROOT / "systems/YearTwoFilm.gd").read_text(encoding="utf-8")
    flow = (ROOT / "systems/FullStoryFlow.gd").read_text(encoding="utf-8")
    require('pick("family_door",week,GameState.flags,{"father_passed":not father_here()})' in controller
            and 'H.due(id,prior) != week' in controller
            and 'DOOR.hospital_week(week)' in film
            and 'FAMILY.prepend(roots)' in flow, "visit must use the family receipts")
    rows = slots.get("family_door")
    ward = "arc_father_04_visit"
    require(isinstance(rows, list) and len(rows) == 3 and all(isinstance(row, dict) for row in rows)
            and [(row.get("id"), row.get("weeks")) for row in rows] == [
                (ward, [91, 91]), (ward, [92, 92]), ("arc_father_05_after_visit", [96, 96])],
            "family visit, delayed visit and December call")
    for row in rows:
        condition = row.get("when", {})
        require(condition.get("full_run") is True and condition.get("father_passed") is False
                and "arc_father_03_seen" in condition.get("all", []) and "fallback" not in row,
                "only after a living father's hospital call")
    require("sent_money_instead" in rows[0]["when"].get("none", [])
            and "sent_money_instead" in rows[1]["when"].get("all", []),
            "send money first and visit the following Saturday")
    require(all(set(row["when"].get("none", [])) >= {"visited_father", "father_visit_deferred"}
                for row in rows[:2]), "one visit only")
    require(rows[2]["when"].get("any_of") == [{"all": ["visited_father"]}, {"all": ["father_visit_deferred"]}]
            and "arc_father_05_seen" in rows[2]["when"].get("none", []),
            "call after either hospital choice, once")


def validate(table, main):
    block = _routing_source(main)
    require(set(table) == {"schema_version", "slots"} and table["schema_version"] == 1,
            "schema")
    slots = table["slots"]
    require(isinstance(slots, dict), "slots")
    _autumn_call(block, slots)
    _family_call(slots)
    picnic = (ROOT / "systems/HanRiverPicnic.gd").read_text(encoding="utf-8")
    flow = (ROOT / "systems/FullStoryFlow.gd").read_text(encoding="utf-8")
    require('pick("april_sunday", GameState.turn, GameState.flags)' in picnic
            and 'PICNIC.due()' in flow and 'roots.push_front(PICNIC.ID)' in flow,
            "April Sunday must use the story schedule")
    guarantor = (ROOT / "systems/GuarantorStory.gd").read_text(encoding="utf-8")
    family_slots = ["shovel", "imga", "imga_dawn"]
    require(all(guarantor.count(f'SCHEDULE.pick("{slot}",') == 1 for slot in family_slots)
            and "GUARANTOR.prepend(roots)" in flow, "unwired guarantor story")
    calls = CALL.findall(block) + [(None, "autumn_meetings"), (None, "family_door"), (None, "april_sunday")]
    arrival = (ROOT / "systems/FirstArrival.gd").read_text(encoding="utf-8")
    require('SCHEDULE.pick("first_arrival",' in arrival and "ARRIVAL.due()" in flow
            and all(row["when"].get("first_arrival") for row in slots.get("first_arrival", [])),
            "unwired first arrival")
    paths = (ROOT / "systems/ThreePaths.gd").read_text(encoding="utf-8")
    require('SCHEDULE.pick("three_paths",' in paths and "THREE.due()" in flow
            and len(slots.get("three_paths", [])) == 10
            and all(row["when"].get("three_paths") for row in slots["three_paths"]),
            "unwired three paths")
    night = (ROOT / "systems/Door212.gd").read_text(encoding="utf-8")
    require('SCHEDULE.pick("door212",' in night and "NIGHT_DOOR.due()" in flow
            and len(slots.get("door212", [])) == 4
            and all(row["when"].get("door212") and row["weeks"] == [161, 161] for row in slots["door212"]),
            "unwired Thursday night")
    spring = (ROOT / "systems/LastCoin.gd").read_text(encoding="utf-8")
    require('SCHEDULE.pick("last_coin",' in spring and "LAST_COIN.due()" in flow
            and [(r["id"],r["weeks"],r["when"]) for r in slots.get("last_coin", [])]
            == [(key,[week,week],{"full_run": True}) for week,key in (
                (197,"arc_y5_daeun_magnet"), (199,"arc_daeun_wedding_prep"),
                (203,"arc_daeun_wedding_day"))], "unwired spring wedding")
    calls.append((None, "last_coin"))
    owner = (ROOT / "systems/HouseOwner.gd").read_text(encoding="utf-8")
    require('.pick("house_owner",' in owner and "OWNER.due()" in spring
            and [(r["id"],r["weeks"],r["when"]) for r in slots.get("house_owner", [])]
            == [("arc_y5_owner_"+key,[week,week],{"full_run": True})
                for key,week in (("window",221),("call",226),("visit",227),("book",231),("door",235))], "unwired House Owner")
    calls.append((None, "house_owner"))
    eight = (ROOT / "systems/EightHomes.gd").read_text(encoding="utf-8")
    require('.pick("eight_homes",' in eight and "EIGHT.due()" in spring
            and [(r["id"],r["weeks"],r["when"]) for r in slots.get("eight_homes", [])]
            == [("arc_y5_eight_"+key,[week,week],{"full_run": True})
                for key,week in (("market",212),("pen",213),("door",216))], "unwired Eight Homes")
    calls.append((None, "eight_homes"))
    referral = (ROOT / "systems/HouseReferral.gd").read_text(encoding="utf-8")
    require('.pick("house_referral",' in referral and "REFERRAL.due()" in spring
            and [(r["id"],r["weeks"],r["when"]) for r in slots.get("house_referral", [])]
            == [("arc_y5_house_referral", [209,209], {"full_run": True})], "unwired May referral")
    calls.append((None, "house_referral"))
    birthday = (ROOT / "systems/LateBirthday.gd").read_text(encoding="utf-8")
    require('.pick("late_birthday",' in birthday and "SOUP.due()" in spring
            and [(r["id"],r["weeks"],r["when"]) for r in slots.get("late_birthday", [])]
            == [("arc_y5_late_birthday", [203,203], {"full_run": True})], "unwired March birthday dinner")
    calls.append((None, "late_birthday"))
    guest = (ROOT / "systems/FirstGuest.gd").read_text(encoding="utf-8")
    require('.pick("first_guest",' in guest and "GUEST.due()" in spring
            and [(r["id"],r["weeks"],r["when"]) for r in slots.get("first_guest", [])]
            == [(event,[w,w],{"full_run":True}) for event,w in [
                ("arc_jiyeon_year5_return",197), ("arc_jiyeon_wedding_gap_decision",199),
                ("arc_jiyeon_wedding_night_choice",203)]], "first guest spring schedule")
    calls.append((None, "first_guest"))
    first_day = (ROOT / "systems/FirstDay.gd").read_text(encoding="utf-8")
    require('SCHEDULE.pick("first_day",' in first_day and "FIRST_DAY.due()" in flow
            and [(r["id"],r["weeks"],r["when"]) for r in slots.get("first_day", [])]
            == [("arc_y5_first_table", [194,196], {"full_run": True})], "unwired first weekend")
    calls.append((None, "first_day"))
    episode = (ROOT / "systems/Changwon.gd").read_text(encoding="utf-8")
    require('SCHEDULE.pick("changwon",' in episode and "CHANGWON.due(roots)" in flow
            and [r["weeks"][0] for r in slots.get("changwon", [])] == [174,181,181,181,185,188,188,192,192]
            and all(r["when"].get("changwon") and r["weeks"][0] == r["weeks"][1] for r in slots["changwon"]),
            "unwired Changwon dates")
    calls.append((None, "changwon"))
    calls.append((None, "door212"))
    calls.append((None, "three_paths"))
    calls.append((None, "first_arrival"))
    calls += [(None, slot) for slot in family_slots]
    require(slots and len(slots) == len(calls)
            and set(slots) == {slot for _, slot in calls}, "unwired or duplicate slot")
    require(tuple(slot for _, slot in calls if slot in BRIDGE_SLOTS) == BRIDGE_SLOTS,
            "bridge slot order")
    order = [slot for _, slot in calls]
    require(order.index("before_recruitment") < order.index("hanbit_recruitment") < order.index("exam_calendar"),
            "recruitment priority")
    require(order.index("exam_calendar") < order.index("spring_meetings") < order.index("jiyeon_promises")
            < order.index("first_year_reunion") < order.index("first_year_choices")
            < order.index("first_year_returns") < order.index("year_boundary")
            < order.index("first_night_recovery") < order.index("first_month_home")
            < order.index("move_out"), "year and moving-day priority")
    require(order.index("work_and_assets") < order.index("midpoint_and_peers")
            < order.index("exam_recovery") < order.index("night_routine")
            < order.index("goal_review") < order.index("study_and_exam"),
            "midpoint and goal review must stay on opposite sides of the night bridge")
    require(order.index("study_and_exam") < order.index("jaehyuk_recovery") < order.index("wealth_isolation"),
            "Jaehyuk recovery priority")
    require(order.index("father_calls") < order.index("jiyeon_recovery")
            < order.index("visit_followups") < order.index("first_salary"),
            "Gangnam visit recovery priority")
    require(order.index("office_routine") < order.index("jeongseon_invitation")
            < order.index("sangchul_jiyeon") < order.index("work_and_assets"),
            "Jeongseon must follow the office bridge and precede the revelation")
    require(order.index("first_salary") < order.index("first_loss") < order.index("office_routine"),
            "first loss must follow salary and precede office routine")
    require(order.index("specialization") < order.index("first_shift")
            < order.index("track_regular") < order.index("new_game_plus"),
            "first shift priority")
    require(order.index("wealth_isolation") < order.index("resignation")
            < order.index("asset_milestones") < order.index("jiyeon_disclosure")
            < order.index("specialization_outcomes"),
            "resignation and asset milestone priority")
    require(order.index("exam_recovery") < order.index("specialization_outcomes")
            < order.index("jaehyuk_consequences") < order.index("friend_check_ins")
            < order.index("second_year_memories") < order.index("third_year_memories")
            < order.index("fourth_year_opening") < order.index("fourth_year_pressures")
            < order.index("late_recovery") < order.index("final_half") < order.index("third_year_returns"),
            "memories and finale recovery must precede Sangchul and Jiyeon returning")
    require(order.index("third_year_returns") < order.index("minseo_meetings") < order.index("late_year_reactions"),
            "Minseo follows returning characters and precedes late reactions")
    require(0 <= block.find("_hometown_special_arc_id(t, f)")
            < block.find('STORY_SCHEDULER.pick("minseo_meetings"')
            < block.find('STORY_SCHEDULER.pick("jiyeon_records"')
            < block.find("_jiyeon_narrow_room_arc_id(t, f)")
            < block.find('STORY_SCHEDULER.pick("minseo_arrival"')
            < block.find('STORY_SCHEDULER.pick("late_year_reactions"'),
            "keep the meetings and article before the narrow room, then Minseo's answer")
    require(order.index("first_month_home") < order.index("parents_visit")
            < order.index("fork_receipts") < order.index("fork_opening")
            < order.index("year_two_close") < order.index("corner_store") < order.index("daeun_future"),
            "recover the prior answer before a new invitation or follow-up date")
    pending_sources = set()
    for var, slot in calls:
        bridge = ""
        if slot in BRIDGE_SLOTS:
            bridge = (rf" and not _resolve_demo_narrative_bridge\(\n"
                      rf"\1\t\t{var}, t, preview_only, resolve_bridges\)")
        # Only a live, selected resignation consumes the pending notice.
        effect = ""
        if slot == "resignation":
            effect = r'\1\tif not preview_only:\n\1\t\tGameState\.flags\.erase\("just_quit_job"\)\n'
        context = re.escape(SLOT_CONTEXT.get(slot, ""))
        week = r"GameState\.turn" if slot == "specialization" else "t"
        pattern = (rf'(?m)^(\t+)var {var} := STORY_SCHEDULER\.pick\("{slot}", {week}, f{context}\)\n'
                   rf'\1if not {var}\.is_empty\(\){bridge}:\n{effect}\1\treturn {var}$')
        if var is not None:  # Indirect call checked against its real owner above.
            require(re.search(pattern, block), slot + " must return the chosen event")
        priorities = set()
        lazy_cast = False
        require(isinstance(slots[slot], list) and slots[slot], slot)
        for row in slots[slot]:
            core = {"id", "weeks", "priority", "when"}
            require(set(row) in (core, core | {"prefer", "fallback"}, core | {"reserve_from"},
                                 core | {"read_affinity_first"}), slot)
            where = slot + "/" + str(row["id"])
            require(name(row["id"]), where)
            priority = row["priority"]
            require(type(priority) is int and priority not in priorities, where + " priority")
            priorities.add(priority)
            weeks = row["weeks"]
            require(type(weeks) is list and len(weeks) == 2, where)
            first, last = weeks
            require(type(first) is int and 1 <= first <= 240 and
                    (last is None or type(last) is int and first <= last <= 240), where + " weeks")
            if slot == "autumn_meetings":
                require(last is not None and 81 <= first <= last <= 92, where + " outside film window")
            validate_conditions(row["when"], where)
            if slot == "final_half":
                require(row["when"].get("unless_finale_locked"), where + " missing finale lock")
                require(("unless_w220_reserved" in row["when"]) == (row["id"] == "arc_endgame_sixmonths"),
                        where + " W220 replaces only the six-month scene")
            if "read_affinity_first" in row:
                relation = row["when"].get("relationship", {})
                require(slot == "asset_milestones" and row["read_affinity_first"] is True
                        and "min_affinity" in relation and not relation.get("shop_invitation"),
                        where + " early affinity read")
            if SLOT_CONTEXT.get(slot) in (WORK_QUERY, RULE_QUERY):
                logic = STORY_RULES.get(row["id"], {}).get("logic", {})
                if logic.get("prerequisites"):
                    require(row["when"].get("story_rule"), where + " missing ledger gate")
            require(("meeting_receipt" in row["when"]) == (slot == "first_year_reunion"),
                    where + " meeting order requires a receipt for every reunion")
            if "meeting_receipt" in row["when"]:
                require(row["when"]["meeting_receipt"]["event"] != row["id"]
                        and "fallback" not in row, where + " ambiguous reunion")
            if slot == "spring_meetings":
                require(row["when"].get("free_week") and "prefer" not in row, where + " occupied spring week")
            if "choice_receipt" in row["when"]:
                choice = row["when"]["choice_receipt"]
                require(choice["event"] != row["id"] and choice["min_week"] < first
                        and row["when"].get("pending_invitation"), where + " prior invitation answer")
            if slot == "jiyeon_promises":
                require(row["when"].get("pending_invitation") and not row["when"].get("free_week"),
                        where + " promised contact must check its own read and pass history")
                sources = {"jiyeon_shared_number", "week_after_choice", "choice_receipt"} & row["when"].keys()
                require(len(sources) == 1, where + " needs exactly one contact or prior answer")
            require(("first_line" in row["when"]) == ("reserve_from" in row), where + " missing reservation")
            if "reserve_from" in row:
                require(slot == "first_year_returns" and first == last
                        and type(row["reserve_from"]) is int and 1 <= row["reserve_from"] < first
                        and set(row["when"]) == {"full_run", "first_line"}, where + " callback window")
            if "closed_visit" in row["when"]:
                require(row["when"].get("free_week") and row["when"].get("unless_read") == row["id"]
                        and row["when"]["closed_visit"]["after"] != row["id"] and "fallback" not in row,
                        where + " return requires a free week and a prior visit")
            if slot == "first_year_choices":
                require(row["when"].get("free_week"), where + " missing choice history")
            if slot == "resignation":
                require("just_quit_job" in row["when"].get("all", []), where + " missing pending notice")
            if slot in ("father_calls", "parents_visit") or row["id"] == "arc_father_04_visit":
                require(row["when"].get("father_passed") is False, where + " living father")
            if slot == "new_game_plus":
                require("meta" in row["when"], where + " missing previous run")
            if "prefer" in row:
                require(name(row["fallback"]) and row["fallback"] != row["id"]
                        and row["prefer"], where + " fallback")
                validate_conditions(row["prefer"], where)
                require(not {"meeting_receipt", "choice_receipt", "unmet", "unless_read", "first_line", "closed_visit"} & row["prefer"].keys(),
                        where + " receipt must gate the whole row")
            for guard in (row["when"], row.get("prefer", {})):
                for condition in (guard, *guard.get("any_of", [])):
                    if condition.get("relationship", {}).get("read_affinity"):
                        require(guard is row["when"] and "read_affinity_first" not in row,
                                where + " only one cast read")
                        lazy_cast = True
                    if condition.get("relationship", {}).get("read_stage"):
                        require(condition is guard["any_of"][-1], where + " stage read must come last")
                        lazy_cast = True
                    if any(field in condition for field in FILM_CHECKS):
                        # The disclosure also accepts a phone exchange saved before
                        # FullStoryFlow. The invitation itself still needs a live session.
                        legacy_contact = (slot == "jiyeon_disclosure" and guard is row["when"]
                                          and condition is not guard and condition == {"jiyeon_shared_number": True})
                        require(legacy_contact or (row["when"].get("full_run") is True
                                                   and condition.get("full_run", True)),
                                where + " requires a full run")
                    if "hanbit" in condition:
                        require(slot == "hanbit_recruitment" and condition is row["when"], where + " hiring gate")
                    if "week_after_choice" in condition:
                        require(row["when"].get("full_run") and condition is row["when"]
                                and condition["week_after_choice"] != row["id"], where + " choice receipt")
                    if "pending_invitation" in condition:
                        require("fallback" not in row and condition is row["when"], where + " invitation target")
                    if "can_upgrade_housing" in condition:
                        require(row["when"].get("full_run") is True and row["when"].get("housing")
                                and row["when"].get("unless_shared_home"), where + " housing context")
                    if "has_invitations" in condition:
                        require("fallback" not in row and condition is row["when"]
                                and condition.get("free_week"), where + " unguarded invitation")
                    for gate, target in (("daeun_photo_ready", "arc_daeun_year3_apart"),
                                         ("daeun_recall_ready", "arc_daeun_later_echo")):
                        if gate in condition:
                            require(condition is row["when"] and row["id"] == target,
                                    where + " invalid Daeun memory")
                    if "reunion_photo" in condition:
                        require(condition is row["when"] and row["id"] == "arc_y1_jaehyuk_photo_reply"
                                and slot == "spring_meetings", where + " invalid photo reply")
                    if "unread_introduction" in condition:
                        require("fallback" not in row and condition is row["when"],
                                where + " ambiguous introduction")
                    if "unless_finale_locked" in condition or "unless_w220_reserved" in condition:
                        require(SLOT_CONTEXT.get(slot) == FINALE_QUERY and condition is row["when"],
                                where + " missing finale context or partial gate")
                    if "age" in condition:
                        require(SLOT_CONTEXT.get(slot) == AGE_QUERY, where + " missing preview context")
                    if "father_passed" in condition:
                        require(SLOT_CONTEXT.get(slot) in (FATHER_CONTEXT, WORK_QUERY),
                                where + " missing father context")
                    for key, binding in (("paid_job", PAY_QUERY), ("unrealized_loss", LOSS_QUERY)):
                        if key in condition:
                            require(SLOT_CONTEXT.get(slot) == binding, where + " missing " + key)
                    if "story_rule" in condition:
                        require(SLOT_CONTEXT.get(slot) in (WORK_QUERY, RULE_QUERY), where + " missing rule context")
                        require("fallback" not in row and condition is row["when"],
                                where + " ambiguous rule target")
                        validate_rule_window(row, where)
                    if "hyunsu_receipt" in condition:
                        require(SLOT_CONTEXT.get(slot) in (EXAM_PROBE, EXAM_SNAPSHOT),
                                where + " missing exam context")
                    if "unless_deferred_event" in condition:
                        pending_sources.add(condition["unless_deferred_event"])
                    if "unless_deferred" in condition:
                        require("fallback" not in row, where + " ambiguous pending target")
        # Rows with a lazy cast read must run after all higher-priority rows.
        if lazy_cast or any("read_affinity_first" in row for row in slots[slot]):
            require([row["priority"] for row in slots[slot]] == sorted(priorities),
                    slot + " lazy cast read requires priority order")
    scheduled = {event for rows in slots.values() for event in targets(rows)}
    require(pending_sources <= scheduled, "unknown deferred event " + str(sorted(pending_sources - scheduled)))
    validate_hanbit(slots["hanbit_recruitment"])
    return slots


def read(main=None):
    if main is None:
        main = (ROOT / "scenes/MainGame.gd").read_text(encoding="utf-8")
    return validate(json.loads(TABLE.read_text(encoding="utf-8")), main)


def targets(rows):
    for row in rows:
        yield row["id"]
        if "fallback" in row:
            yield row["fallback"]


def flag_reads():
    for slot, rows in read().items():
        for row in rows:
            for guard in (row["when"], row.get("prefer", {})):
                for branch in (guard, *guard.get("any_of", [])):
                    if branch.get("story_rule"):
                        for clause in rule_clauses(row["id"]):
                            if clause["path"].startswith("flags."):
                                yield clause["path"][6:], f"story_rules.json [{slot}/{row['id']}]"
                    if branch.get("daeun_recall_ready"):
                        yield "arc_daeun_year5_apart_seen", f"story_schedule.json [{slot}/{row['id']}]"
                    if branch.get("daeun_photo_ready"):
                        for flag in ("daeun_let_her_go", "daeun_let_drift"):
                            yield flag, f"story_schedule.json [{slot}/{row['id']}]"
                    if branch.get("unless_daeun_ended"):
                        for flag in sorted(DAEUN_EXITS):
                            yield flag, f"story_schedule.json [{slot}/{row['id']}]"
                    if branch.get("unless_sangchul_closed"):
                        for flag in sorted(SANGCHUL_CLOSED):
                            yield flag, f"story_schedule.json [{slot}/{row['id']}]"
                    if branch.get("jiyeon_shared_number"):
                        yield "jiyeon_shared_phone", f"story_schedule.json [{slot}/{row['id']}]"
                    if branch.get("pending_invitation"):
                        yield "year_one_passed_invitations", f"story_schedule.json [{slot}/{row['id']}]"
                    if branch.get("closed_visit"):
                        yield "free_gamble_visits", f"story_schedule.json [{slot}/{row['id']}]"
                    if branch.get("track_visited"):
                        yield "horse_world", f"story_schedule.json [{slot}/{row['id']}]"
                    for field in ("after_flag_week", "hanbit_requires"):
                        if field in branch:
                            yield branch[field], f"story_schedule.json [{slot}/{row['id']}]"
                    for field in KEYS:
                        for flag in branch.get(field, []):
                            yield flag, f"story_schedule.json [{slot}/{row['id']}]"


def legacy_pick(rows, state, *, father_passed=None, finale_locked=None, local_partner=None):
    """arc_flow_sim has no FullStoryFlow session, so Hanbit never blocks rescue."""
    def matches(c):
        # The legacy simulation never enters a FullStoryFlow session.
        if c.get("daeun_weekend", False) != bool(state.flags.get("daeun_april_weekend")):
            return False
        if c.get("full_run", False):
            return False
        # FullStoryFlow alone checks meeting dates, Hanbit applications and
        # prior shop visits. Legacy traces still require the affinity threshold.
        if c.get("jiyeon_shared_number") and not state.flags.get("jiyeon_shared_phone"):
            return False
        if "meta" in c and not getattr(state, "meta", {}).get(c["meta"]):
            return False
        if "father_passed" in c and father_passed != c["father_passed"]:
            return False
        if c.get("available_in_build") and getattr(state, "demo_build", False):
            return False
        if "age" in c and state.age != c["age"]:
            return False
        if "exclude_housing" in c and state.housing == c["exclude_housing"]:
            return False
        if c.get("unless_shared_home") and state.uses_shared_home_presentation():
            return False
        if c.get("unless_finale_locked") and finale_locked is not False:
            return False
        if any(key not in state.flags for key in c.get("present", [])):
            return False
        if not all(state.flags.get(k) for k in c.get("all", [])):
            return False
        if c.get("unless_chapter5_product") and state.chapter5_causal_product_path_available():
            return False
        relation = c.get("relationship", {})
        if relation.get("read_affinity") and state.get_cast_affinity(relation["person"]) < relation["min_affinity"]:
            return False
        if any(state.flags.get(k) for k in c.get("none", [])):
            return False
        if c.get("unless_w220_reserved") and state.t <= 220 and state.chapter5_general_finale_w220_available(220):
            return False
        if "max_job_tenure" in c and (not state.current_job or state.job_tenure > c["max_job_tenure"]):
            return False
        if "after_flag_week" in c and state.t <= int(state.flags.get(c["after_flag_week"], -1)):
            return False
        if "from_week" in c and state.t < c["from_week"]:
            return False
        if c.get("unless_deferred") and state.has_deferred_event(row["id"]):
            return False
        if "unless_deferred_event" in c and state.has_deferred_event(c["unless_deferred_event"]):
            return False
        if "guarantee_reserved" in c and c["guarantee_reserved"] != state.chapter5_causal_guarantee_relocation_reserved():
            return False
        # Legacy A/B runs have no V2 exam receipt.
        if "hyunsu_receipt" in c and c["hyunsu_receipt"] != getattr(state, "hyunsu_receipt", False):
            return False
        if "through_week" in c and state.t > c["through_week"]:
            return False
        # The historical A/B model treats unmodelled V2 evidence as unknown.
        # An explicit empty save, unlike absent evidence, allows old fallbacks.
        if "unless_consumed" in c or "unless_completed" in c:
            v2 = getattr(state, "core_loop_v2_state", None)
            if v2 is None:
                return False
            if "unless_consumed" in c:
                key = c["unless_consumed"]
                receipts = v2.get("consequence_receipts", {})
                receipt = receipts.get(key) if isinstance(receipts, dict) else None
                if (isinstance(receipt, dict) and receipt.get("consequence_id") == key
                        and receipt.get("status") == "consumed"):
                    return False
            completed = v2.get("completed_bundles", [])
            if ("unless_completed" in c and isinstance(completed, list)
                    and c["unless_completed"] in completed):
                return False
        if "min_route_total" in c and state.route_orthodox + state.route_unorthodox < c["min_route_total"]:
            return False
        if c.get("orthodox_at_least_tied") and state.route_orthodox < state.route_unorthodox:
            return False
        if "player_route" in c and c["player_route"] != state.player_route:
            return False
        if "tendency" in c and c["tendency"] != getattr(state, "tendency_realized", ""):
            return False
        # The old spine traces do not simulate mental changes. A missing
        # reading is not evidence for a low-mental event.
        if "max_mental" in c and (getattr(state, "mental", None) is None or state.mental > c["max_mental"]):
            return False
        if "has_item" in c and not state.has_item(c["has_item"]):
            return False
        # A trace without visit history cannot decide a dated memory. An
        # empty history on an old save is different: the week-121 fallback applies.
        if c.get("daeun_photo_ready") or c.get("daeun_recall_ready"):
            if getattr(state, "visit_dates", None) is None:
                return False
        if c.get("daeun_recall_ready") and state.flags.get("arc_daeun_year5_apart_seen"):
            crossing = state.visit_dates.get("arc_daeun_year5_apart", 0)
            if crossing and state.t < crossing + 8:
                return False
        if c.get("daeun_photo_ready"):
            move = "callback_daeun_deferred_silence"
            if state.has_deferred_event(move):
                return False
            departure = "arc_daeun_05_breaking"
            if state.flags.get("daeun_let_her_go"):
                departure = "arc_daeun_ghost"
            elif state.flags.get("daeun_let_drift"):
                departure = "arc_daeun_05_uncertain"
            news = max(state.visit_dates.get(departure, 0), state.visit_dates.get(move, 0))
            if state.t < (news + 24 if news > 0 else 121):
                return False
        if c.get("has_local_partner") and (local_partner is None or not local_partner(state.t)):
            return False
        if c.get("unless_daeun_ended") and any(state.flags.get(k) for k in DAEUN_EXITS):
            return False
        if c.get("unless_sangchul_closed") and any(state.flags.get(k) for k in SANGCHUL_CLOSED):
            return False
        if "any_of" in c and not any(matches(branch) for branch in c["any_of"]):
            return False
        if "job" in c:
            if not c["job"] and state.current_job:
                return False
            if c["job"] and c["job"] != state.current_job.get("id"):
                return False
        if c.get("standard_pay_window") and (getattr(state, "demo_build", False)
                                             or (getattr(state, "core_loop_v2_state", None) or {}).get("enabled")):
            return False
        if c.get("paid_job") and (not state.current_job or not state.flags.get("has_received_paycheck")):
            return False
        if "min_job_tenure" in c or "exclude_job_category" in c:
            if not state.current_job or state.job_tenure < c.get("min_job_tenure", 0):
                return False
            if "exclude_job_category" in c and state.current_job.get("category") == c["exclude_job_category"]:
                return False
        # A trace that only tracks total work weeks cannot prove a streak.
        if "min_grind_streak_weeks" in c and getattr(state, "grind_streak_weeks", 0) < c["min_grind_streak_weeks"]:
            return False
        # Missing totals in an old trace do not prove either bound, including a maximum.
        if "min_money_weeks" in c:
            money_weeks = getattr(state, "money_weeks_total", None)
            if money_weeks is None or money_weeks < c["min_money_weeks"]:
                return False
        if "min_human_weeks" in c or "max_human_weeks" in c:
            human_weeks = getattr(state, "human_weeks_total", None)
            if human_weeks is None or not c.get("min_human_weeks", 0) <= human_weeks <= c.get("max_human_weeks", 240):
                return False
        if "min_money_week_lead" in c:
            money_weeks = getattr(state, "money_weeks_total", None)
            human_weeks = getattr(state, "human_weeks_total", None)
            if money_weeks is None or human_weeks is None or money_weeks - human_weeks < c["min_money_week_lead"]:
                return False
        if "min_investment_skill" in c and state.investment_skill < c["min_investment_skill"]:
            return False
        if c.get("unrealized_loss") and not state.has_current_investment_loss():
            return False
        if c.get("story_rule"):
            facts = {"turn": state.t, "player.job.id": state.current_job.get("id"),
                     "player.investment_skill": state.investment_skill}
            for clause in rule_clauses(row["id"]):
                path = clause["path"]
                value = state.flags.get(path[6:]) if path.startswith("flags.") else facts[path]
                if not scalar_test(value, clause):
                    return False
        if not c.get("min_money", state.money) <= state.money <= c.get("max_money", state.money):
            return False
        if "housing" in c and state.housing != c["housing"]:
            return False
        if "min_assets" in c and state.nav < c["min_assets"]:
            return False
        if "assets_below" in c and state.nav >= c["assets_below"]:
            return False
        if relation and not relation.get("read_affinity"):
            r = relation
            if "stages" in r and state.get_cast_stage(r["person"]) not in r["stages"]:
                return False
            if "min_affinity" in r and state.get_cast_affinity(r["person"]) < r["min_affinity"]:
                return False
        return True

    for row in sorted(rows, key=lambda r: r["priority"]):
        first, last = row["weeks"]
        if first <= state.t and (last is None or state.t <= last) and matches(row["when"]):
            if "father_passed" in row.get("prefer", {}) and type(father_passed) is not bool:
                continue
            return row["id"] if matches(row.get("prefer", {})) else row["fallback"]
    return ""
