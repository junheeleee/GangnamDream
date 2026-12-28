extends RefCounted

const CASH_CHECK_LOW := "arc_money_check_low"
const LOCKER := preload("res://systems/FirstLocker.gd")
const TEMPTATION_CLEAN := "arc_temptation_clean"
const RACE_WARNING := "race_addiction_warning"
const SHIFT_OFFER := "arc_rescue_job"
const BROKER_CONVERSATION := "arc_invest_guidance"
const FLOW := preload("res://systems/FullStoryFlow.gd")
const DAEUN_WARMTH := "callback_daeun_supportive_warmth"
const DAEUN_REGULAR := "arc_daeun_02_regular"
const DAEUN := "arc_y1_daeun_second_crossing"
const JIYEON := "arc_y1_jiyeon_second_crossing"
const PASS := "year_one_pass_invitation"
const FRIDAY := "arc_y1_jiyeon_relationship_reentry"
const STOP := "arc_jiyeon_02_store"
const LINES := preload("res://locale/year_one_continuity.json")
const REENTRY := "arc_y1_relationship_reentry_none"
const PHOTO := "arc_y1_jaehyuk_photo_reply"
const OFFICE := "arc_y1_jaehyuk_open_door"
const REUNION := "arc_jaehyuk_01_reunion"
const WORK_DOOR := "arc_y1_current_route_open_door"
const DOOR := "arc_y1_open_door_none"
const DAEUN_FIRST := "arc_daeun_01_meet"
const DAEUN_RETURN := "arc_daeun_ng_meet"
const ROOM_VIEWING := "arc_y1_room_viewing"
const DOCK_CLUE_EVENT := "story_pressure"
const FREE_EVENING_BACKGROUNDS := ["current_housing", "goshiwon_room", "goshiwon_hallway"]
const FREE_EVENING_EVENTS := ["arc_job_vs_invest", "arc_first_job_week"]
const CALL := "arc_y1_close_hyunsu_call"
const FIRST_MEETINGS := {
	"jiyeon": ["arc_jiyeon_01_crash", "arc_y2_twenty_signal"],
	"jaehyuk": ["arc_jaehyuk_01_reunion"],
	"hyunsu": ["arc_intro_04_hyunsu"],
	"mentor": ["racetrack_mentor_meet"],
	"sangchul": ["arc_sangchul_01_meet", "arc_sangchul_ng_meet", "sangchul_meet"],
	"daeun": [DAEUN_FIRST, DAEUN_RETURN, "ep4_tuna"],
}

const LABELS := {
	"contacts": ["연락처", "Contacts"],
	"calendar": ["일정", "Calendar"],
	"daeun": ["김다은", "Kim Daeun"],
	"jiyeon": ["한지연", "Han Jiyeon"],
	"hyunsu": ["현수", "Hyunsu"],
	"sangchul": ["임상철", "Im Sangchul"],
	"jaehyuk": ["최재혁", "Choi Jaehyuk"],
	"work": ["직장", "Work"],
	"close": ["닫기", "Close"],
}

# At the next month-end the notebook returns to exactly what this player did.
static func month_afterword(closed: int) -> Dictionary:
	for entry: Dictionary in GameState.event_log:
		var elapsed: int = closed - int(entry.get("turn", 0))
		if elapsed < 4 or elapsed > 7:
			continue
		var key: String = "echo_%s_%d" % [entry.get("event_id", ""), int(entry.get("choice_index", -1))]
		if LINES.data.has(key):
			return {"event": entry.event_id, "body": GameState.format_event_text(line(key))}
	return {}


static func notebook_line(event: String, index: int) -> String:
	var key := "note_%s_%d" % [event, index]
	return line(key) if LINES.data.has(key) else ""


static func notebook_return(closed: int) -> String:
	var note: Dictionary = GameState.flags.get("month_notebook", {}).get(str(closed - 4), {})
	if int(note.get("closed", 0)) != closed - 4:
		return ""
	return notebook_line(note.get("event", ""), 2 + int(note.get("index", -3)))


# Before the two beats were joined, the door choice alone gave affinity
# and a met flag, but no exchange of names. Offer the actual counter scene
# at the old contact window. Never infer it from a past life's collection.
static func legacy_shop_choice() -> bool:
	return GameState.flags.get("ng_committed_to_daeun", false) \
		and GameState.flags.get("arc_daeun_met", false) \
		and not GameState.flags.get("daeun_entered_shop", false) \
		and int(choice_receipt(DAEUN_RETURN).get("choice_index", -1)) == 0


static func ready_for_daeun_invitation() -> bool:
	# A player who personally went back at W35 already made a second visit.
	if legacy_shop_choice():
		var first := choice_receipt(DAEUN_FIRST)
		if int(first.get("turn", 0)) == 35 and int(first.get("choice_index", -1)) == 0:
			return GameState.turn >= 39
	var visit := shop_visit()
	var counter_week := int(choice_receipt(DAEUN).get("turn", 0))
	if counter_week > 0:
		return GameState.turn >= counter_week + 4
	return int(visit.get("week", 0)) > 0 and GameState.turn >= int(visit.week) + 4 and (visit.get("spoke", false) or visit.has("eggs_paid"))


static func jiyeon_second_meeting(bus_label: String) -> String:
	if not GameState.flags.get("twenty_repair_advance", false):
		return bus_label
	var words := preload("res://locale/twenty_window.json")
	if GameState.flags.get("twenty_inflated", false) and (GameState.flags.get("arc_jiyeon_store_seen", false) or GameState.flags.get("twenty_closed", false)):
		return bus_label
	if GameState.flags.get("jiyeon_kept_cafe_appointment", false):
		return words.data.meal[LocaleManager.language]
	return words.data.meeting[LocaleManager.language]


# The original invitation needs a previous visit. Give a returning customer
# the option to go independently, without inserting a compulsory encounter.
static func first_track_outing() -> bool:
	var closing: Dictionary = GameState.flags.get("full_story_month_cash_view", {}).get("pending", {})
	var week := int(closing.get("closing_turn", 0))
	if week < 28 or week > 44 or week % 4 != 0 or GameState.turn != week + 1 or not FLOW.is_full_run():
		return false
	# The solo trip also belongs to repeat players who walked past the shop.
	var returned_to_shop := read(DAEUN) or read(DAEUN_RETURN) or read("ep4_clock")
	return returned_to_shop and not read("racetrack_mentor_meet") and not GameState.flags.get("racetrack_mentor_done", false)


static func shop_regular_can_meet_mentor(week: int) -> bool:
	if week not in [28, 32, 33, 34, 41, 42] or not (read(DAEUN_FIRST) or read("ep4_tuna")):
		return false
	for row in GameState.event_log:
		if int(row.get("turn", 0)) >= week - 1 and row.get("event_id") in ["arc_jaehyuk_01_reunion", "arc_jiyeon_01_crash", "arc_y2_twenty_signal", "arc_daeun_01_meet", "ep4_tuna", "arc_sangchul_01_meet"]:
			return false
	return true

# choice_receipt keeps the log-only fallback for older saves. The session
# may be closed on the initial visit, but never on the week being offered.
static func has_closed_visit(week: int, rule: Dictionary) -> bool:
	var first := choice_receipt(rule.after)
	if first.is_empty():
		return false
	var start := int(first.get("turn", 0))
	if week - start < rule.min_weeks:
		return false
	var weeks: Dictionary = GameState.flags.get("free_gamble_visits", {}).get("weeks", {})
	for key in weeks:
		if int(key) >= start and int(key) < week and int(weeks[key].get(rule.activity, {}).get("closed", 0)) > 0:
			return true
	return false


static func race_story_matches_history(id: String) -> bool:
	match id:
		"callback_racetrack_bet_first_reflection":
			return _has_race_bet()
		RACE_WARNING, "race_last_bettor":
			for week in GameState.flags.get("free_gamble_visits", {}).get("weeks", {}).values():
				if int(week.get("racetrack", {}).get("net", 0)) < 0:
					return true
			for visit in FLOW.snapshot().get("activity_receipts", {}).values():
				if visit.get("activity_id") == "racetrack" and visit.get("status") == "closed" and int(visit.get("net", 0)) < 0:
					return true
			return choice_receipt("race_number_three").get("choice_index") == 0 or choice_receipt("race_early_lesson").get("choice_index") == 1
		"callback_racetrack_asked_tip_result":
			# This particular callback recalls checking a tip three times.
			var tips: Dictionary = GameState.flags.get("racetrack_tipster_record", {})
			return int(tips.get("asked", 0)) == 3 and int(tips.get("right", 0)) == 1
	return true


static func _has_race_bet() -> bool:
	if GameState.flags.get("racetrack_bet_settled", false):
		return true
	for visit in FLOW.snapshot().get("activity_receipts", {}).values():
		if visit.get("activity_id") == "racetrack" and visit.get("status") == "closed" and int(visit.get("rounds", 0)) > 0:
			return true
	for week in GameState.flags.get("free_gamble_visits", {}).get("weeks", {}).values():
		if int(week.get("racetrack", {}).get("rounds", 0)) > 0:
			return true
	# Before per-visit receipts, a paid race updated the horses' form cards.
	for horse in GameState.flags.get("horse_world", {}).get("roster", []):
		if not horse.get("history", []).is_empty():
			return true
	return false


static func race_return_text() -> String:
	if _has_race_bet():
		return line("race_bet")
	var first := choice_receipt("race_first_visit")
	if first.is_empty() or (first.get("turn") == GameState.turn and FLOW.pending_activity_id() == "racetrack"):
		return ""
	return line("race_watch")


static func has_traded() -> bool:
	if GameState.flags.get("full_story_market_purchase_completed", false):
		return true
	for legs in GameState.flags.get("free_trade_cash_legs", {}).values():
		if legs.get("purchase", 0) != 0 or legs.get("sale", 0) != 0:
			return true
	for receipt in FLOW.snapshot().get("activity_receipts", {}).values():
		if receipt.get("activity_id") == "trading_floor" and not receipt.get("trade_book", {}).get("orders", []).is_empty():
			return true
	return false


static func has_opened_broker() -> bool:
	if GameState.flags.get("trading_board_opened", false) or has_traded() or not GameState.portfolio.is_empty() or not GameState.flags.get("free_trade_cash_legs", {}).is_empty():
		return true
	# The salary scene can show quotes and close the app without placing an order.
	# Both flags are existing choice effects, including in pre-ledger saves.
	if GameState.flags.get("arc_paycheck_reality_seen", false) and GameState.flags.get("invest_mindset", false):
		return true
	return preload("res://systems/GambleSettlement.gd").sessions(GameState.flags, ["trading_floor"]) > 0


const FIRST_PAGE := "story_prologue_goal"
const MOTIVES := {"notebook_motive_family": "open_family", "notebook_motive_proof": "open_proof",
	"notebook_motive_survival": "open_survival"}


# Old completed viewings only have the anonymous broker's receipt. Meeting
# Sangchul later must never turn one of those into an offer or an expense.
static func room_receipt() -> Dictionary:
	for entry in GameState.event_log:
		if entry.get("event_id") == ROOM_VIEWING:
			return entry
	return {}

static func room_offer() -> bool:
	if GameState.flags.get("arc_y1_room_viewing_seen", false):
		return bool(room_receipt().get("room_offer", false))
	return bool(GameState.flags.get("arc_sangchul_met_seen", false))

static func room_result(idx: int, source: String, offered: bool) -> String:
	if offered and idx in [0, 1]:
		return line("room_waived" if idx == 0 else "room_wait")
	return source

static func room_echo() -> String:
	var entry := room_receipt()
	if not entry.get("room_offer", false) or not entry.has("room_fee") or int(entry.get("lease_cash", 0)) >= 0:
		return ""
	return line("room_paid_echo" if int(entry.room_fee) > 0 else "room_waived_echo")

static func opening_result(id: String, idx: int, source: String) -> String:
	if id == LOCKER.TRACE and idx == 1:
		return LOCKER.lawyer_result(source)
	if id == FIRST_PAGE and idx in [0, 1, 2]:
		return source + "\n\n" + line("open_date")
	if id == "arc_y5_first_call" and idx == 0:
		var meal: Variant = choice_receipt("story_prologue_meal").get("choice_index", -1)
		if meal == 0 or meal == 1:
			return source + " " + line("answer_meal_" + str(int(meal)))
	return source


# Live story only. A gallery replay must never borrow the current save's cash or motive.
static func opening_page(id: String, source: String) -> String:
	# The repeat visit already showed the doorway. In all five scripts the
	# remaining three paragraphs start at the counter, with the 1+1 offer.
	if id == DAEUN_FIRST and GameState.flags.get("daeun_entered_shop", false):
		var counter := source.split("\n\n")
		if counter.size() == 4:
			return "\n\n".join(counter.slice(1))
	if id == "story_pressure":
		var meal: Variant = choice_receipt("story_prologue_meal").get("choice_index", -1)
		var gap := roundi(GameState.get_housing_expense() - GameState.money)
		if gap > 0 and (meal == 0 or meal == 1):
			return source + "\n\n" + line("open_paid" if meal == 0 else "open_pass") % preload("res://systems/LifeDecisions.gd").won(gap)
	if id == "arc_intro_02_dad_call":
		# Keep the calculation and incoming call on their original beats.
		var beats := source.split("\n\n")
		if beats.size() == 7:
			for flag in MOTIVES:
				if GameState.flags.get(flag, false):
					beats[4] = line(MOTIVES[flag])
					return "\n\n".join(beats)
	return source


static func first_broker_conversation(event_id: String, source: String) -> String:
	if event_id != BROKER_CONVERSATION:
		return source
	var filled := has_traded()
	if not filled and not has_opened_broker():
		return source
	var paragraphs := source.split("\n\n")
	return "\n\n".join(paragraphs.slice(0, 3)) + "\n\n" + line("advice_fill" if filled else "advice_quote")

const SHIFT_WEEK := 3
const SHIFT_PAY := 30000
const EGG_PRICE := 2400

static func outing_line(key: String) -> String:
	return GameState.format_event_text(line(key).format({
		"pay": LocaleManager.format_whole_won(SHIFT_PAY),
		"price": LocaleManager.format_whole_won(EGG_PRICE)
	}))

static func shop_visit() -> Dictionary:
	return GameState.flags.get("year_one_corner_store", {})

static func shift_booked(week: int) -> bool:
	return week == SHIFT_WEEK and int(GameState.flags.get("warehouse_shift_week", 0)) == week

static func outing_for(id: String, free_evening: bool, after_result: bool) -> String:
	if GameState.turn == SHIFT_WEEK and id == "arc_intro_02_dad_call" and read("story_pressure"):
		return "dock"
	if not free_evening or not after_result or GameState.turn >= 48:
		return ""
	var visit := shop_visit()
	if not visit.is_empty() and not (visit.has("page") and int(visit.get("week", 0)) == GameState.turn):
		return ""
	var met := choice_receipt(DAEUN_FIRST)
	# He stays away until autumn. Even after a failed apology, don't let a
	# generic shop greeting invent an exchange of names.
	if GameState.flags.get("ep4_customer", false):
		met = choice_receipt("ep4_bus")
	if not met.is_empty() and GameState.turn > int(met.get("turn", GameState.turn)):
		return "store"
	return ""

static func with_store_greeting(id: String, source: String) -> String:
	if id == "arc_daeun_03_fork" and GameState.flags.get("ep4_coin", false):
		var memory: String = "store_lunch" if GameState.flags.get("ep4_lunch", false) else "store_fee"
		return source + "\n\n" + line(memory)
	if id not in [DAEUN, DAEUN_REGULAR]:
		return source
	if id == DAEUN_REGULAR:
		var last := -1
		for entry: Dictionary in GameState.event_log:
			if entry.get("event_id") == DAEUN and entry.get("counter_clock", false):
				last = int(entry.get("choice_index", -1))
				break
		if last >= 0 and last < 3:
			return line("counter_clock_%d" % last) + "\n\n" + source
	var visit := shop_visit()
	var other := DAEUN_REGULAR if id == DAEUN else DAEUN
	if visit.is_empty() or int(choice_receipt(other).get("turn", 0)) > int(visit.week):
		return source
	var greeting := ""
	if id == DAEUN_REGULAR and visit.get("exchanged_names", false):
		greeting = line("remember_named")
	elif visit.has("eggs_paid"):
		greeting = line("remember_eggs")
	elif visit.get("spoke", false) and not has_first_name():
		greeting = line("remember_hello")
	if greeting.is_empty():
		return source
	# At breakfast the greeting comes before the new introduction. Keep that
	# introduction for strangers and keep the original named greeting for friends.
	if id == DAEUN and not has_first_name():
		var end_of_greeting := source.find("\n")
		if end_of_greeting >= 0:
			return greeting + source.substr(end_of_greeting)
	return greeting + "\n\n" + source

static func knows_name_at_store() -> bool:
	var regular := choice_receipt(DAEUN_REGULAR)
	return has_first_name() or (not regular.is_empty() and int(regular.get("choice_index", -1)) in [0, 1, 2])


static func has_first_name() -> bool:
	return GameState.flags.get("daeun_first_kind", false) or GameState.flags.get("ep4_repaired", false) or shop_visit().get("exchanged_names", false) or read(DAEUN)

static func with_investment_advice(id: String, choice: int, source: String) -> String:
	if id == "arc_paycheck_reality" and choice == 1:
		if GameState.flags.get("investment_lesson_1", false):
			return line("lesson") + "\n\n" + source
		if GameState.flags.get("arc_invest_guidance_seen", false) and not GameState.flags.get("invest_self_directed", false):
			return line("save_first") + "\n\n" + source
	return source

static func with_last_weeks_visit(id: String, source: String, turn: int, history: Array) -> String:
	var key := "return_" + id
	if turn <= 48 or not LINES.data.has(key):
		return source
	# All four door scenes use choice zero for entering. An invitation or a
	# visit to the free-activity menu alone does not establish this memory.
	for row in history:
		if row.get("event_id") == id and row.get("turn") == turn - 1 and row.get("choice_index") == 0:
			var first_break := source.find("\n\n")
			return line(key) + (source.substr(first_break) if first_break >= 0 else "")
	return source

static func with_busan_memory(id: String, source: String) -> String:
	if id != "arc_daeun_year5_apart":
		return source
	var choice := int(choice_receipt("arc_daeun_year3_apart").get("choice_index", -1))
	# A long-running save may retain only the compact fact for this scene.
	if choice not in [0, 1]:
		choice = preload("res://systems/StoryVisits.gd").chose("arc_daeun_year3_apart")
	var paragraphs := source.split("\n\n")
	if choice not in [0, 1] or paragraphs.size() < 3:
		return source
	paragraphs[1] = line("busan_heart" if choice == 0 else "busan_closed")
	return "\n\n".join(paragraphs)

static func label(key: String) -> String:
	if key == "skip_all":
		return LocaleManager.ui("이번에는 어디에도 가지 않는다", "Skip all appointments this time")
	var entry: Array = LABELS[key]
	return LocaleManager.ui(entry[0], entry[1])

static func read(id: String) -> bool:
	var weeks: Dictionary = FLOW.snapshot().get("read_receipts", {})
	for records in weeks.values():
		for record in records:
			if record.get("event_id") == id:
				return true
	return false

static func line(key: String) -> String:
	var translations: Dictionary = LINES.data[key]
	return translations.get(LocaleManager.language, translations.en)

# Read only the current playthrough. Permanent collectibles can come
# from a different save, including a different relationship.
static func next_year_preview() -> String:
	var routes: Dictionary = GameState.flags.get(preload("res://systems/SeoulOuting.gd").WALKS, {})
	if routes.size() >= 2:
		return line("demo_city")
	if not GameState.portfolio.is_empty() and not GameState.flags.get("trading_app_deleted", false):
		return line("demo_stocks")
	var budget := preload("res://systems/LivingBudget.gd")
	if budget.cover_count(1) >= 3 or budget.passes() >= 5:
		return line("demo_desk")
	if int(choice_receipt(DAEUN_FIRST).get("choice_index", -1)) == 1 and read(DAEUN) and int(choice_receipt(DAEUN_REGULAR).get("choice_index", -1)) in [0, 1, 2]:
		return line("demo_date")
	return line("demo_next")


static func work_opening() -> String:
	var text := line("work_papers")
	if not GameState.current_job.is_empty():
		text = line("work_record").format({"job": GameState.get_job_display_name()}) + "\n\n" + text
	if int(choice_receipt("arc_temptation_01").get("choice_index", -1)) == 0:
		text += "\n\n" + (LOCKER.line("shift_note") if LOCKER.turned_back() else line("work_early_call"))
	elif int(FLOW.snapshot().get("routine_receipts", {}).get(str(SHIFT_WEEK), {}).get("warehouse_pay", 0)) > 0:
		text += "\n\n" + line("work_warehouse")
	return text


static func passed(root: String) -> bool:
	return GameState.flags.get("year_one_passed_invitations", {}).get(root, false)

static func pass_invitation(root: String) -> void:
	var invitations: Dictionary = GameState.flags.get("year_one_passed_invitations", {})
	invitations[root] = true
	GameState.flags["year_one_passed_invitations"] = invitations

static func shared_number() -> bool:
	# Previous versions showed the exchange inside the first phone invitation.
	return GameState.flags.get("jiyeon_shared_phone", false) or read(JIYEON)

static func father_message() -> String:
	if not FLOW.is_full_run() or GameState.turn > 48 or GameState.flags.get("year_one_father_ticket_read", false):
		return ""
	var previous: Array = FLOW.snapshot().get("read_receipts", {}).get(str(GameState.turn - 1), [])
	for row in previous:
		if row.get("event_id") == "arc_father_02_signal":
			match int(row.get("choice_index", -1)):
				0: return "father_book"
				2: return "father_wait"
	return ""

static func meeting_week(person: String) -> int:
	for row in GameState.event_log:
		if row.get("event_id") in FIRST_MEETINGS[person]:
			return int(row.turn)
	return 0


static func room_for_introduction(week: int) -> bool:
	for person: String in FIRST_MEETINGS:
		var previous := meeting_week(person)
		if previous > 0 and week >= previous and week - previous < 5:
			return false
	return true


static func first_meeting_due(person: String, week: int) -> bool:
	if week < 15 or GameState.cast_has_met(person) or not room_for_introduction(week):
		return false
	# Walking past the window closes this introduction without meeting her.
	# Entering delivers the actual counter scene within the same story chain.
	if person == "daeun" and read(DAEUN_RETURN):
		return false
	var other := "daeun" if person == "sangchul" else "sangchul"
	var other_week := meeting_week(other)
	if other_week > 0:
		return week >= other_week + 4
	# The player who pinned a room listing has an errand at the agency.
	# A late shift and a convenience-store supper put the shop on his way home.
	var shop_first := false
	if not GameState.flags.get("looked_up_sinchon_room", false):
		shop_first = GameState.flags.get("mindset_founder", false)
		if not shop_first and GameState.flags.get("arc_temptation_clean_seen", false):
			for row in GameState.event_log:
				if row.get("event_id") == "story_prologue_meal":
					shop_first = row.get("choice_index") == 0
					break
	var first := "daeun" if shop_first else "sangchul"
	return person == first or week >= 21


static func week_has_choice(week: int) -> bool:
	var records: Array = FLOW.snapshot().get("read_receipts", {}).get(str(week), [])
	return not records.is_empty()

static func keepsake_title(id: String) -> Dictionary:
	var key := ""
	if id == DAEUN_REGULAR:
		key = {0: "daeun_dinner_window", 2: "daeun_glass_door", 3: "eggs"}.get(int(choice_receipt(id).get("choice_index", -1)), "")
	elif id == "race_number_three":
		key = "race_ticket_three" if choice_receipt(id).get("choice_index") == 0 else "race_form_board"
	elif id == "race_first_visit":
		var first := choice_receipt(id)
		var session: Dictionary = FLOW.snapshot().get("activity_receipts", {}).get(str(first.get("turn", 0)), {})
		var bought: bool = session.get("activity_id") == "racetrack" and session.get("status") == "closed" and int(session.get("rounds", 0)) > 0
		key = "race_first_ticket" if bought else "race_rail"
	elif id == "arc_y1_jiyeon_last_table":
		var cart := choice_receipt("callback_accepted_job_grind_echo")
		var table := choice_receipt(id)
		if cart.get("turn") in [37, 69] and cart.get("choice_index") == 2 and table.get("turn") == int(cart.turn) + 2:
			if table.get("choice_index") == 0:
				key = "sugar"
			elif table.get("choice_index") == 1:
				key = "missed_bus" if GameState.flags.get("casino_cart_missed_week", 0) == table.turn else "handcart"
	return LINES.data.get(key, {})

static func dated_october_scene() -> String:
	var phone := preload("res://scenes/ui/DecisionPhone.gd")
	if GameState.turn in [37, 69] and GameState.flags.get("accepted_job_grind", false) and phone.can_book_cart() and not read("callback_accepted_job_grind_echo"):
		return "callback_accepted_job_grind_echo"
	var promised_seat: bool = GameState.turn == 71 and choice_receipt(FRIDAY).get("choice_index") == 0 and int(choice_receipt(FRIDAY).get("turn", 0)) > 48
	if (promised_seat or not phone.overlapping_evening().is_empty()) and not read("arc_y1_jiyeon_last_table"):
		return "arc_y1_jiyeon_last_table"
	return ""

# Only fill a free October evening after the actual September outing.
static func october_return() -> String:
	if GameState.turn not in [39, 40] or not FLOW.is_full_run():
		return ""
	var september: Array = FLOW.snapshot().get("read_receipts", {}).get("35", [])
	for record in september:
		if record.get("choice_index") != 0:
			continue
		var destination := ""
		match str(record.get("event_id")):
			DAEUN_REGULAR:
				destination = DAEUN_WARMTH
			"arc_y1_jiyeon_relationship_reentry":
				destination = "arc_y1_jiyeon_last_table"
		if not destination.is_empty() and not read(destination):
			return destination
	var visit := choice_receipt(FRIDAY)
	if visit.get("choice_index") == 0 and not read("arc_y1_jiyeon_last_table"):
		return "arc_y1_jiyeon_last_table"
	return ""

# The old photo and cast record survive saves from before the weekly receipts.
static func choice_receipt(id: String) -> Dictionary:
	for rows in FLOW.snapshot().get("read_receipts", {}).values():
		for row in rows:
			if row.get("event_id") == id:
				return row
	# Earlier saves can have the event log but no per-week read receipt.
	for row in GameState.event_log:
		if row.get("event_id") == id:
			return row
	return {}


static func appointment_week(previous_event: String = JIYEON) -> int:
	# Some saves only have the event log. A missing date cannot book week one.
	return int(choice_receipt(previous_event).get("turn", -10)) + 1

static func dinner_booked() -> bool:
	return choice_receipt(JIYEON).get("choice_index") == 2

static func _warm_reunion() -> bool:
	if GameState.cast_has_flag("jaehyuk", "first_train"):
		return true
	var first := choice_receipt(REUNION)
	if not first.is_empty():
		return first.get("choice_index") == 0
	return GameState.cast_has_met("jaehyuk") and GameState.has_item("artifact_jaehyuk_photo") and not GameState.cast_has_flag("jaehyuk", "kept_distance")


static func photo_due(week: int) -> bool:
	if not (week in range(33, 45) or week in range(53, 57)) or not _warm_reunion() or read(PHOTO):
		return false
	var reunion := int(choice_receipt(REUNION).get("turn", 0))
	return (week <= 44 or reunion >= 49) and week >= reunion + 3


static func _office_visit_available() -> bool:
	if GameState.flags.get("jaehyuk_office_invited", false):
		return true
	var photo := choice_receipt(PHOTO)
	if not photo.is_empty():
		return photo.get("choice_index") == 0
	# A player resuming beyond the photo week can still initiate the visit.
	return _warm_reunion()


static func options(root: String) -> Dictionary:
	var choices := {}
	match root:
		DAEUN, DAEUN_REGULAR:
			choices[root] = "daeun"
			choices[PASS] = "close"
		JIYEON:
			if shared_number():
				choices[JIYEON] = "jiyeon"
				choices[PASS] = "close"
		FRIDAY:
			if shared_number():
				choices[FRIDAY] = "jiyeon"
				choices[PASS] = "close"
		REENTRY:
			if not read(DAEUN_REGULAR) and not passed(DAEUN) and not passed(DAEUN_REGULAR):
				if read(DAEUN_FIRST):
					choices[DAEUN_REGULAR if ready_for_daeun_invitation() else DAEUN] = "daeun"
				elif GameState.turn == 35 and legacy_shop_choice() and not read(DAEUN):
					choices[DAEUN_FIRST] = "daeun"
			if shared_number() and not read(FRIDAY):
				choices[FRIDAY if read(JIYEON) else JIYEON] = "jiyeon"
			if GameState.housing != "gosiwon" and read("arc_housing_new_life") and read("arc_hyunsu_night_talk"):
				choices["arc_y1_hyunsu_relationship_reentry"] = "hyunsu"
			choices[REENTRY] = "close"
		OFFICE:
			if _office_visit_available():
				choices[OFFICE] = "jaehyuk"
				choices[PASS] = "close"
		DOOR:
			if GameState.cast_has_met("sangchul") or read("arc_sangchul_01_meet") or read("sangchul_meet"):
				choices["arc_y1_sangchul_open_door"] = "sangchul"
			if _office_visit_available():
				choices["arc_y1_jaehyuk_open_door"] = "jaehyuk"
			# Founders and solo creators have no manager offering a shift contract.
			if not GameState.current_job.is_empty() and GameState.current_job.get("id", "") not in ["job_11", "job_13"]:
				choices[WORK_DOOR] = "work"
			if not choices.is_empty():
				choices[DOOR] = "skip_all"
	return choices

# These callbacks also appear as ordinary cards. Only the reserved December
# performances use the conversation; a bare flag is not a memory of a call.
const DECEMBER_CALLBACKS := {
	"refused": "callback_refused_first_line_year_end",
	"returned": "callback_escaped_dirty_money_echo",
	"handed_over": "callback_crossed_line_early_echo",
}
const FIRST_CLOSE := "arc_year1_close"


static func _december_record(week: int, id: String) -> int:
	for record in GameState.event_log:
		if int(record.get("turn", 0)) == week and record.get("event_id") == id:
			return int(record.get("choice_index", -1)) if record.get("december_call", false) else -1
	return -1


static func _december_conversation(event: Dictionary, route: String) -> void:
	var blocked := route == "refused"
	var witness := blocked and LOCKER.turned_back()
	var scenes: Array[String] = [LOCKER.line("witness") if witness else line("dec_" + route)]
	if not blocked or witness:
		scenes.append(line("dec_pen"))
		# Call at home, statement and pen in the station, then home again.
		# Indices follow authored paragraphs, independent of display wrapping.
		var station := "police_evidence_reception"
		event.paragraph_backgrounds = ["current_housing", "current_housing",
			station, station, station, station, "current_housing"]
	scenes.append(line("dec_voice"))
	event.title = line("dec_title")
	event.description = "\n\n".join(scenes)
	# The old refusal's first result took place at a police station.
	var choices: Array = event.choices
	choices[0].erase("result_background")
	choices[0].text = line("dec_tell_refused" if blocked else "dec_tell")
	choices[0].result_text = line("dec_say_" + route)
	choices[1].text = line("dec_quiet")
	choices[1].result_text = line("dec_short")
	if witness:
		choices[0].text = line("dec_tell")
		choices[0].result_text = LOCKER.line("say")
	if blocked:
		choices[2].text = line("dec_ask")
		choices[2].result_text = line("dec_ask_back")
	else:
		choices[0].result_text += "\n\n" + line("dec_last_bus")
		for index in [0, 1]:
			choices[index].result_text += "\n\n" + line("dec_%s_%d" % [route, index])
	if route == "returned":
		LOCKER.reconcile(event)


# No call with Dad on a bereaved route. Its original paper-only callbacks
# still need to remember the station and the amount on the bank form.
static func locker_record(source: Dictionary) -> Dictionary:
	var id: String = source.get("id", "")
	if id not in [FIRST_CLOSE, "arc_year1_close_father_passed", DECEMBER_CALLBACKS.refused, DECEMBER_CALLBACKS.returned] \
			or source.get("december_call", false) or not FLOW.is_full_run():
		return source
	var stopped := LOCKER.receipt(LOCKER.OFFER)
	var paid := LOCKER.returned()
	if not stopped.has("locker_step") and paid == LOCKER.ORIGINAL:
		return source
	var event := source.duplicate(true)
	if id == DECEMBER_CALLBACKS.refused:
		var choices: Array = event.choices
		choices[0].result_text = LOCKER.line("refusal_form")
		choices[1].text = LOCKER.line("decline_call")
		choices[1].result_text = LOCKER.line("six") if LOCKER.turned_back() else line("dec_page_refused")
	elif id == DECEMBER_CALLBACKS.returned and paid != LOCKER.ORIGINAL:
		event.description = LOCKER.line("date") if paid == 0 else LOCKER.cash_text(event.description, paid)
		if paid == 0:
			event.choices[0].text = LOCKER.line("closure_note")
		event.choices[0].result_text = _bank_note(paid)
	else:
		var variants: Dictionary = event.get("description_if_known", {})
		if LOCKER.turned_back():
			var pages := str(variants.get("kept_clean_hands", "")).split("\n\n")
			if pages.size() == 3:
				pages[1] = LOCKER.line("six")
				variants.kept_clean_hands = "\n\n".join(pages)
		if paid != LOCKER.ORIGINAL and variants.has("escaped_dirty_money"):
			variants.escaped_dirty_money = line("dec_desk") + "\n\n" + _bank_note(paid)
	return event


static func _bank_note(amount: int) -> String:
	return LOCKER.line("date") if amount == 0 else LOCKER.cash_text(line("dec_page_returned"), amount)


static func _december_notebook(event: Dictionary, route: String, told: int) -> void:
	var entry := "dec_page_" + route
	if route == "handed_over" and told == 0:
		entry = "dec_written"
	var memory := "dec_heard" if route == "refused" else "dec_hanger"
	if told != 0:
		memory = "dec_unsaid" if told == 1 else "dec_laugh"
	var record := line(entry)
	if route == "refused" and LOCKER.turned_back():
		record = LOCKER.line("six")
	if route == "returned" and LOCKER.returned() != LOCKER.ORIGINAL:
		record = _bank_note(LOCKER.returned())
	event.description = "\n\n".join([line("dec_desk"), record, line(memory), line("dec_clock")])
	var labels := ["dec_keep", "dec_revise", "dec_shut"]
	var answers := ["dec_kept", "dec_revised", "dec_closed"]
	for index in range(3):
		event.choices[index].text = line(labels[index])
		event.choices[index].result_text = line(answers[index]) + "\n\n" + line("dec_midnight")


# Event IDs, decisions, effects and the year-scene queue stay in their original
# slots. The marker in the applied entry distinguishes old saves that chose
# the same index in the police interview from a conversation with Dad.
static func december_scene(source: Dictionary, result: bool) -> Dictionary:
	var id := str(source.get("id", ""))
	var week := int(GameState.turn)
	if week < 47 or (week > 48 and id != REUNION):
		return source
	if id not in [FIRST_CLOSE, CALL, REUNION] and id not in DECEMBER_CALLBACKS.values():
		return source
	if not FLOW.is_full_run() or (result and _december_record(week, id) < 0):
		return source
	if id in [CALL, REUNION]:
		if (id == CALL and week != 48) or (id == REUNION and week < 49):
			return source
		if _december_record(48, FIRST_CLOSE) < 0:
			return source
		var later := source.duplicate(true)
		if id == CALL:
			later.description = line("dec_hyunsu")
			for index in range(3):
				later.choices[index].result_text = line("dec_hyunsu_%d" % index)
		else:
			# Keep each route's original cut to the street bar.
			for field in ["description", "description_orthodox", "description_unorthodox"]:
				var blocks := str(later.get(field, "")).split("\n\n")
				if blocks.size() != 4:
					return source
				blocks[0] = line("dec_reunion")
				if field == "description":
					blocks[1] = line("dec_picture")
				elif field == "description_orthodox":
					blocks[1] = line("dec_meet")
				# The inherited water-glass passage still names the default
				# protagonist. Bind the template before formatting user input.
				var given := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
				blocks[2] = blocks[2].replace(given, "{name}")
				later[field] = "\n\n".join(blocks)
		later.december_call = true
		return later
	if week > 48 or GameState.flags.get("father_passed", false) \
			or GameState.flags.get("arc_father_passing_seen", false) or GameState.get_cast_stage("father") == "passed":
		return source
	var route := FLOW.year_one_first_line_outcome()
	if not DECEMBER_CALLBACKS.has(route):
		return source
	var callback: String = DECEMBER_CALLBACKS[route]
	var event := source.duplicate(true)
	if week == 47 and id == callback:
		_december_conversation(event, route)
	elif week == 48 and id == FIRST_CLOSE:
		var told := _december_record(47, callback)
		if told not in [0, 1] and not (route == "refused" and told == 2):
			return source
		_december_notebook(event, route, told)
	else:
		return source
	event.erase("description_if_known")
	event.december_call = true
	return event


static func closing_call() -> bool:
	return GameState.housing != "gosiwon" and read("arc_y1_hyunsu_relationship_reentry") and not read(CALL)
