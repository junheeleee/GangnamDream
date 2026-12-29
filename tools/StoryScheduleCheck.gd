extends Node
## A save may have an empty preparation record, both account actions or a
## pending interview. Never manufacture a choice, job or relationship on read.

const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const HANBIT := preload("res://systems/HanbitRecruitment.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
var errors: Array[String] = []


func _expect(actual: String, expected: String, test: String) -> void:
	if actual != expected:
		errors.append("%s expected %s, got %s" % [test, expected, actual])


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	GameState.current_job = {}
	_check_opening()
	_check_first_year()
	_check_route_reactions()
	_check_row_selection()
	_check_settlement_and_wall()
	_check_previous_run()
	_check_first_meetings()
	_check_legacy_fork()
	_check_daeun_future()
	_check_daeun_delayed_reply()
	_check_father_calls()
	_check_family_windows()
	_check_exam_calendar()
	_check_exam_recovery()
	_check_jeongseon_invitation()
	_check_sangchul_followups()
	_check_salary_and_office()
	_check_work_and_assets()
	_check_midpoint_and_goal()
	_check_specialization()
	_check_employment_changes()
	_check_moving_day()
	_check_calendar()
	_check_encounters()
	_check_jiyeon_promises()
	_check_cart_appointment()
	_check_jiyeon_window()
	_check_jiyeon_disclosure()
	_check_first_year_reunion()
	_check_store()
	_check_first_year_choices()
	_check_first_line()
	_check_first_locker()
	_check_barracks_reunion()
	_check_december_call()
	_check_race_return()
	_check_hanbit_recruitment()
	_check_spring_meetings()
	_check_scam_and_final_investment()
	_check_asset_milestones()
	_check_jaehyuk_approach()
	_check_jaehyuk_investment_order()
	_check_jaehyuk_consequences()
	_check_hyunsu_recovery()
	_check_friend_memories()
	_check_second_year_memories()
	_check_third_year_memories()
	_check_route_weight()
	_check_fourth_year_opening()
	_check_fourth_year_pressures()
	_check_late_recovery()
	_check_final_half()
	_check_third_year_returns()
	_check_minseo_meetings()
	_check_jiyeon_records()
	_check_minseo_arrival()
	_check_late_year_reactions()
	_check_third_year_reactions()
	_check_fourth_year_reactions()
	_check_first_and_busan_calls()
	_check_jiyeon_seoul()
	_check_paper_cup()
	_check_reunion_photo_inventory()
	_check_first_fee()
	_check_twenty()
	_check_exam_ticket()
	if errors.is_empty():
		print("STORY_SCHEDULE_CHECK_OK")
	else:
		push_error("STORY_SCHEDULE_CHECK_FAIL " + str(errors))
	get_tree().quit(0 if errors.is_empty() else 1)


func _check_twenty() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const WORDS := preload("res://locale/twenty_window.json")
	var bus: Dictionary = DataRegistry.find_event("arc_y2_twenty_bus")
	var menu: Dictionary = DataRegistry.find_event("arc_y2_twenty_menu")
	GameState.flags = {}
	_expect(FILM.jiyeon_second_meeting("old"), "old", "prior relationship")
	GameState.turn = 74
	GameState.story_facts = {}
	GameState.event_log = []
	GameState.flags = {"twenty_inflated":true, "twenty_bicycle_fixed":true, "twenty_repair_advance":true}
	if GameState.choice_available(bus, bus.choices[1]):
		errors.append("Summer reunion without a receipt")
	GameState.event_log = [{"turn":63, "event_id":"arc_y2_twenty_receipt", "choice_index":1}]
	for balance in [0, 36999, 36999.5, 37000, 43000]:
		GameState.money = balance
		for i in range(3):
			var expected: bool = i == 1 or (i == 0 and balance >= 37000) or (i == 2 and balance < 37000)
			if GameState.choice_available(bus, bus.choices[i]) != expected:
				errors.append("Summer offer %d with %s" % [i, balance])
	GameState.turn = 73
	if GameState.choice_available(bus, bus.choices[1]):
		errors.append("Summer receipt spent a week early")
	GameState.turn = 74
	GameState.flags.twenty_medical = true
	if GameState.choice_available(bus, bus.choices[0]):
		errors.append("Refund reoffered after accepting medical costs")
	GameState.event_log.append({"turn":74, "event_id":bus.id, "choice_index":2})
	for balance in [0, 5999, 6000]:
		GameState.money = balance
		if GameState.choice_available(menu, menu.choices[0]) != (balance >= 6000) or not GameState.choice_available(menu, menu.choices[1]):
			errors.append("Noodles with %d" % balance)
	GameState.flags.arc_jiyeon_store_seen = true
	GameState.flags.jiyeon_kept_cafe_appointment = true
	_expect(FILM.jiyeon_second_meeting("stop"), "stop", "summer encounter")
	GameState.flags = {"twenty_repair_advance":true}
	_expect(FILM.jiyeon_second_meeting("stop"), WORDS.data.meeting[LocaleManager.language], "no spoiler")
	GameState.flags.jiyeon_kept_cafe_appointment = true
	_expect(FILM.jiyeon_second_meeting("stop"), WORDS.data.meal[LocaleManager.language], "honest encounter")


func _fee_start() -> void:
	GameState.turn = 57
	GameState.money = 0
	GameState.cast = {}
	GameState.housing = "gosiwon"
	GameState.story_facts = {}
	GameState.event_log = [{"event_id":"arc_sangchul_01_meet", "turn":15, "choice_index":0}]
	GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}, "arc_sangchul_met_seen":true,
		"arc_intro_hyunsu_seen":true, "ep4_lunch":true}


func _check_first_fee() -> void:
	const SLOT := "spring_meetings"
	const FIRST := "arc_y2_fee_invoice"
	_fee_start()
	for week in [56, 57, 58, 59]:
		if (SCHEDULE.pick(SLOT, week, GameState.flags) == FIRST) != (week in [57, 58]):
			errors.append("Office visit window W%d" % week)
	for key in ["sangchul_cut_ties", "father_passed", "y2_fee_invoice_seen"]:
		GameState.flags[key] = true
		_expect(SCHEDULE.pick(SLOT, 57, GameState.flags), "", "office visit after " + key)
		GameState.flags.erase(key)
	GameState.event_log[0].turn = 49
	_expect(SCHEDULE.pick(SLOT, 57, GameState.flags), "", "broker met too late")
	GameState.event_log = [{"event_id":"arc_sangchul_02_coffee", "turn":40, "choice_index":1}]
	_expect(SCHEDULE.pick(SLOT, 57, GameState.flags), FIRST, "old coffee receipt")
	var dinner: Dictionary = DataRegistry.find_event("arc_y2_fee_dinner")
	GameState.flags.erase("ep4_lunch")
	GameState.housing = "oneroom"
	for i in range(3):
		if GameState.choice_available(dinner, dinner.choices[i]) != (i == 2):
			errors.append("Dinner partner without a shared lunch or a room next door")
	var call: Dictionary = DataRegistry.find_event("arc_y2_fee_call")
	for amount in [499999, 500000]:
		GameState.money = amount
		if GameState.choice_available(call, call.choices[0]) != (amount == 500000) \
				or not GameState.choice_available(call, call.choices[1]):
			errors.append("Transfer boundary %d" % amount)
	# Last test, inside the isolated profile. Exercise every authored path,
	# including replaying the result and attempting an out-of-order payment.
	var language := LocaleManager.language
	for locale in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(locale)
		for mask in range(16):
			for guest in range(3):
				_check_fee_path([mask & 1, (mask >> 1) & 1, guest, (mask >> 2) & 1, (mask >> 3) & 1])
	LocaleManager.set_language(language)


func _check_fee_path(picks: Array) -> void:
	const STEPS := preload("res://systems/YearTwoChoices.gd").FEE_STEPS
	const CASH := [[0,0], [1200000,2200000], [-147000,-147000,-98000], [-35000,-25000], [-500000,0]]
	_fee_start()
	var price: Dictionary = DataRegistry.find_event(STEPS[1])
	if GameState.apply_choice(price, price.choices[1]):
		errors.append("Fee paid without the invoice")
	var balance := 0
	for i in range(STEPS.size()):
		var event: Dictionary = DataRegistry.find_event(STEPS[i])
		var option: Dictionary = event.choices[picks[i]]
		balance += int(CASH[i][picks[i]])
		if option.get("follow_up_event", "") != (STEPS[i+1] if i+1 < STEPS.size() else "") \
				or not GameState.apply_choice(event, option) or GameState.apply_choice(event, option) \
				or GameState.money != balance or GameState.event_log.size() != i+2 \
				or GameState.event_log[-1].get("choice_index") != picks[i]:
			errors.append("Fee path %s %s %s cash=%s" % [LocaleManager.language, picks, STEPS[i], GameState.money])
			return


# The route selects Minjun's observation. A quote screen or a filled order
# changes only the conversation that follows it, never the observation.
func _check_paper_cup() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	var story: Control = preload("res://scenes/StoryMode.gd").new()
	var language := LocaleManager.language
	var flags := GameState.flags
	var portfolio := GameState.portfolio
	var orthodox := GameState.route_orthodox
	var unorthodox := GameState.route_unorthodox
	GameState.portfolio = {}
	for locale in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(locale)
		_check_returning_broker(story, locale)
		var event: Dictionary = DataRegistry.events_by_id.get("arc_invest_guidance", {})
		for field in ["description", "description_orthodox", "description_unorthodox"]:
			GameState.route_orthodox = 30 if field == "description_orthodox" else 0
			GameState.route_unorthodox = 30 if field == "description_unorthodox" else 0
			var blocks := str(event.get(field, "")).split("\n\n")
			if blocks.size() != 5:
				errors.append("Missing coffee conversation in %s %s" % [locale, field])
				continue
			for advice in ["", "advice_quote", "advice_fill"]:
				GameState.flags = {}
				if advice != "":
					GameState.flags.trading_board_opened = true
				if advice == "advice_fill":
					GameState.flags.full_story_market_purchase_completed = true
				var tail := "\n\n".join(blocks.slice(3)) if advice == "" else FILM.line(advice)
				var expected := "\n\n".join(blocks.slice(0, 3)) + "\n\n" + tail
				_expect(story.call("_resolved_story_description", event), story.call("_fmt", expected),
					"paper cup %s %s %s" % [locale, field, advice])
			# Reopening an old page cannot borrow an order from this run.
			story.set("_read_only_replay", true)
			story.set("_gallery_replay_snapshot", {
				"player_name": "Minjun", "selector_matches": {"arc_invest_guidance": [field]},
			})
			_expect(story.call("_resolved_story_description", event), story.call("_fmt", event[field]),
				"paper cup replay %s %s" % [locale, field])
			story.set("_read_only_replay", false)
			story.set("_gallery_replay_snapshot", {})
	LocaleManager.set_language(language)
	GameState.flags = flags
	GameState.portfolio = portfolio
	GameState.route_orthodox = orthodox
	GameState.route_unorthodox = unorthodox
	story.free()


# The return visit must use the stored version and name even after the player
# starts another run with the opposite knowledge of Sangchul's past.
func _check_returning_broker(story: Control, locale: String) -> void:
	var intro: Dictionary = DataRegistry.events_by_id.get("arc_sangchul_ng_meet", {})
	var coffee: Dictionary = DataRegistry.events_by_id.get("arc_sangchul_02_coffee", {})
	var known: String = coffee.get("description_if_known", {}).get("sangchul_truth_known", "")
	var first: String = coffee.get("description", "")
	if known.is_empty() or first.is_empty() or first == known:
		errors.append("Missing separate coffee invitation in " + locale)
		return
	var dinner: Dictionary = DataRegistry.events_by_id.get("arc_sangchul_03_network", {})
	var name := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
	var invitation: String = dinner.get("description_if_known", {}).get("sangchul_truth_known", "")
	if str(intro.get("description", "")).contains(name) or known.contains(name) or invitation.contains(name):
		errors.append("Fixed player name in returning broker visit in " + locale)
	var answers: Array = intro.get("choices", [])
	if answers.size() != 2:
		errors.append("Missing response to the broker's card in " + locale)
	for answer in answers:
		if str(answer.get("result_text", "")).contains(name):
			errors.append("Fixed player name in broker response in " + locale)
		if "sangchul_truth_known" not in answer.get("flags", []):
			errors.append("Returning introduction lost Sangchul's history in " + locale)
	story.set("_current", coffee)
	for remembers in [false, true]:
		var prose := known if remembers else first
		GameState.flags = {"sangchul_truth_known": remembers}
		_expect(story.call("_resolved_story_description", coffee), story.call("_fmt", prose),
			"coffee invitation %s %s" % [locale, remembers])
		GameState.flags = {"sangchul_truth_known": not remembers}
		story.set("_read_only_replay", true)
		story.set("_gallery_replay_snapshot", {
			"player_name": "서준",
			"selector_matches": {"arc_sangchul_02_coffee": ["sangchul_truth_known"] if remembers else []},
		})
		_expect(story.call("_resolved_story_description", coffee),
			LocaleManager.format_story_player_name(prose, "서준"),
			"saved coffee invitation %s %s" % [locale, remembers])
		story.set("_read_only_replay", false)
		story.set("_gallery_replay_snapshot", {})
	story.set("_current", {})


func _check_opening() -> void:
	var lived := {"father_passed": false}
	var flags := {"opening_interview_application_sent": true, "opening_interview_application_turn": 2}
	GameState.flags = flags
	GameState.core_loop_v2_state = {}
	_expect(SCHEDULE.pick("opening", 2, flags, lived), "", "same week as application")
	_expect(SCHEDULE.pick("opening", 3, flags, lived), "arc_intro_01_meal", "following week")
	GameState.current_job = {"id": "job_01"}
	_expect(SCHEDULE.pick("opening", 3, flags, lived), "", "already employed")
	GameState.current_job = {}
	flags.erase("opening_interview_application_turn")
	_expect(SCHEDULE.pick("opening", 8, flags, lived), "arc_intro_01_meal", "old application")
	_expect(SCHEDULE.pick("opening", 9, flags, lived), "arc_temptation_01", "meal expired")
	flags.clear()
	flags.story_job_unlocked = true
	_expect(SCHEDULE.pick("opening", 3, flags, lived), "", "no early call outside full run")
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	_expect(SCHEDULE.pick("opening", 8, flags, lived), "arc_intro_02_dad_call", "job unlocked")
	_expect(SCHEDULE.pick("opening", 9, flags, lived), "arc_temptation_01", "job shortcut expired")
	flags.arc_intro_meal_seen = true
	_expect(SCHEDULE.pick("opening", 31, flags), "arc_temptation_01", "father context required")
	_expect(SCHEDULE.pick("opening", 31, flags, {"father_passed": true}), "arc_temptation_01", "father passed")
	_expect(SCHEDULE.pick("opening", 31, flags, lived), "arc_intro_02_dad_call", "late recovery")
	var receipt := {"status": "consumed", "consequence_id": "other"}
	GameState.core_loop_v2_state = {"consequence_receipts": {"opening_interview_math": receipt}}
	_expect(SCHEDULE.pick("opening", 31, flags, lived), "arc_intro_02_dad_call", "different receipt")
	receipt.consequence_id = "opening_interview_math"
	receipt.status = "presented"
	_expect(SCHEDULE.pick("opening", 31, flags, lived), "arc_intro_02_dad_call", "pending")
	receipt.status = "consumed"
	_expect(SCHEDULE.pick("opening", 31, flags, lived), "arc_temptation_01", "spent interview")
	flags.arc_temptation_seen = true
	_expect(SCHEDULE.pick("opening", 5, flags, lived), "arc_intro_03_sns", "social media")
	flags.arc_intro_sns_seen = true
	_expect(SCHEDULE.pick("opening", 6, flags, lived), "cafe_00", "cafe")
	flags.cafe_scenario_seen = true
	_expect(SCHEDULE.pick("opening", 8, flags, lived), "", "early Hyunsu")
	_expect(SCHEDULE.pick("opening", 9, flags, lived), "arc_intro_04_hyunsu", "first meeting")
	flags.arc_intro_hyunsu_seen = true
	_expect(SCHEDULE.pick("opening", 9, flags, lived), "arc_chapter1_close", "legacy close")
	GameState.core_loop_v2_state.completed_bundles = ["hyunsu_first_meet"]
	flags.cafe_humiliated = true
	flags.cafe_got_card_honest = true
	flags.cafe_stole_lead = true
	_expect(SCHEDULE.pick("opening", 12, flags, lived), "", "no duplicate close or early callback")
	_expect(SCHEDULE.pick("opening", 13, flags, lived), "cafe_cb_stole_00", "theft first")
	flags.erase("cafe_stole_lead")
	_expect(SCHEDULE.pick("opening", 13, flags, lived), "cafe_cb_honest_00", "card second")
	flags.erase("cafe_got_card_honest")
	_expect(SCHEDULE.pick("opening", 13, flags, lived), "cafe_cb_humiliated_00", "humiliation third")
	flags.cafe_callback_seen = true
	_expect(SCHEDULE.pick("opening", 13, flags, lived), "", "callback spent")
	GameState.core_loop_v2_state = {}
	GameState.flags = {}


func _check_first_year() -> void:
	var flags := {HANBIT.PREP: {}}
	for week in range(1, 12):
		var expected: String = {7: "arc_job_first_rejection", 10: "arc_rescue_job"}.get(week, "")
		_expect(SCHEDULE.pick("before_recruitment", week, flags), expected, "week %d" % week)
		_expect(SCHEDULE.pick("before_recruitment", week, {}), "", "no preparation")
	for key in ["startup_intent", "creator_started", "arc_rescue_job_seen"]:
		flags[key] = true
		_expect(SCHEDULE.pick("before_recruitment", 10, flags), "", key)
		_expect(SCHEDULE.pick("after_wall", 28, flags), "", key)
		flags.erase(key)
	var both := {"lent_account": true, "kept_clean_hands": true}
	_expect(SCHEDULE.pick("after_cafe", 7, both), "", "early")
	_expect(SCHEDULE.pick("after_cafe", 8, both), "arc_temptation_fallout", "conflicting history")
	both.arc_temptation_fallout_seen = true
	_expect(SCHEDULE.pick("after_cafe", 8, both), "arc_job_first_rejection", "no false refusal")
	both.lent_account = false
	_expect(SCHEDULE.pick("after_cafe", 8, both), "arc_temptation_clean", "refused")
	flags[HANBIT.RECEIPT[HANBIT.INTERVIEW]] = true
	_expect(SCHEDULE.pick("after_wall", 12, flags), "arc_rescue_job", "legacy")
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.flags = flags
	_expect(SCHEDULE.pick("after_wall", 12, flags), "", "pending offer")
	_expect(SCHEDULE.pick("before_recruitment", 10, flags), "arc_rescue_job", "dated takes precedence")
	GameState.current_job = {"id": "job_01"}
	_expect(SCHEDULE.pick("before_recruitment", 7, flags), "", "employed")
	_expect(SCHEDULE.pick("after_cafe", 12, {}), "", "employed legacy")
	_expect(SCHEDULE.pick("after_wall", 12, {}), "", "employed rescue")


func _check_route_reactions() -> void:
	var flags := {
		"route_invest": true, "route_career": true, "route_startup": true,
		"theme_network_run": true, "theme_invest_run": true,
	}
	GameState.flags = flags
	GameState.current_job = {}
	_expect(SCHEDULE.pick("after_cafe", 7, flags), "", "no route before week 8")
	_expect(SCHEDULE.pick("after_cafe", 8, flags), "arc_job_first_rejection", "mail before route")
	GameState.current_job = {"id": "job_01"}
	var order := [
		["arc_ch1_invest_first_chart", "arc_ch1_invest_chart_seen"],
		["arc_ch1_career_first_spec", "arc_ch1_career_spec_seen"],
		["arc_ch1_startup_first_idea", "arc_ch1_startup_idea_seen"],
		["arc_ch1_theme_network_first", "arc_ch1_network_first_seen"],
		["arc_ch1_theme_invest_deep", "arc_ch1_invest_deep_seen"],
	]
	for pair in order:
		_expect(SCHEDULE.pick("after_cafe", 8, flags), pair[0], "route priority")
		_expect(SCHEDULE.pick("after_cafe", 240, flags), pair[0], "late receipt")
		flags[pair[1]] = true
	_expect(SCHEDULE.pick("after_cafe", 8, flags), "", "no route repeated")
	flags = {"mindset_founder": true}
	GameState.flags = flags
	GameState.tendency_realized = ""
	_expect(SCHEDULE.pick("after_cafe", 8, flags), "", "legacy mindset")
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_THIRD_MONTH}
	_expect(SCHEDULE.pick("after_cafe", 8, flags), "", "preview mindset")
	flags[FLOW.STATE_KEY].profile = FLOW.PROFILE_FULL
	var idea := "arc_ch1_startup_first_idea"
	_expect(SCHEDULE.pick("after_cafe", 8, flags), idea, "uncommitted founder")
	GameState.tendency_realized = "career"
	_expect(SCHEDULE.pick("after_cafe", 8, flags), "", "already committed")
	flags.route_startup = true
	_expect(SCHEDULE.pick("after_cafe", 8, flags), idea, "explicit route")
	flags.arc_ch1_startup_idea_seen = true
	GameState.tendency_realized = ""
	_expect(SCHEDULE.pick("after_cafe", 8, flags), "", "both paths already seen")


func _check_row_selection() -> void:
	var rows := [
		{"id": "later", "weeks": [1, null], "priority": 20, "when": {}},
		{"id": "first", "weeks": [2, 4], "priority": 10,
		"when": {"job": "job_01", "min_money": 10, "max_money": 15, "all": ["asked"]},
		"prefer": {"relationship": {"person": "friend", "stages": ["close"], "min_affinity": 8}},
		"fallback": "alone"},
	]
	var flags := {"asked": true}
	GameState.cast = {}
	GameState.money = 10
	_expect(SCHEDULE.select(rows, 2, flags), "alone", "eligible fallback")
	_expect(str(GameState.cast.size()), "0", "no preview write")
	GameState.cast = {"friend": {"stage": "close", "affinity": 8}}
	_expect(SCHEDULE.select(rows, 4, flags), "first", "priority and inclusive end")
	_expect(SCHEDULE.select(rows, 5, flags), "later", "outside window")
	_expect(SCHEDULE.select(rows, 3, {}), "later", "no fallback outside eligibility")
	GameState.cast.friend.affinity = 7
	_expect(SCHEDULE.select(rows, 3, flags), "alone", "low affinity")
	for amount in [9, 16]:
		GameState.money = amount
		_expect(SCHEDULE.select(rows, 3, flags), "later", "money outside range")


func _check_settlement_and_wall() -> void:
	var saved_money: float = GameState.money
	var saved_home: String = GameState.housing
	var saved_loans := GameState.loans
	GameState.loans = {"bank": 8000000.0}
	GameState.housing = "gosiwon"
	GameState.money = 0.0
	var offset: float = GameState.get_total_asset_value()
	for pair in [
		[-100.0, "low"], [999999.5, "low"], [1000000.0, "mid"],
		[29999999.5, "mid"], [30000000.0, "high"], [30000000.5, "high"],
	]:
		GameState.money = pair[0] - offset
		var expected := "arc_money_check_" + str(pair[1])
		_expect(SCHEDULE.pick("first_settlement", 8, {}), "", "too early")
		_expect(SCHEDULE.pick("first_settlement", 9, {}), expected, "net assets, not cash")
		_expect(SCHEDULE.pick("first_settlement", 240, {}), expected, "late settlement")
		_expect(SCHEDULE.pick("first_settlement", 11, {"arc_money_check_seen": true}), "", "settled")
	_expect(SCHEDULE.pick("thin_wall", 10, {}), "", "wall before week 11")
	_expect(SCHEDULE.pick("thin_wall", 11, {}), "arc_gosiwon_wall", "still living here")
	_expect(SCHEDULE.pick("thin_wall", 12, {"arc_gosiwon_wall_seen": true}), "", "wall already seen")
	GameState.housing = "oneroom"
	_expect(SCHEDULE.pick("thin_wall", 11, {}), "", "moved out")
	GameState.housing = saved_home
	GameState.money = saved_money
	GameState.loans = saved_loans


func _check_first_meetings() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	var flags := {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}, "looked_up_sinchon_room": true}
	GameState.flags = flags
	GameState.cast = {}
	GameState.event_log = []
	_expect(SCHEDULE.pick("broker_meeting", 14, flags), "", "early in full story")
	_expect(SCHEDULE.pick("broker_meeting", 15, flags), "arc_sangchul_01_meet", "agency first")
	_expect(SCHEDULE.pick("corner_store", 15, flags), "", "other meeting waits")
	flags.looked_up_sinchon_room = false
	flags.mindset_founder = true
	_expect(SCHEDULE.pick("broker_meeting", 15, flags), "", "agency waits")
	_expect(SCHEDULE.pick("corner_store", 15, flags), "ep4_tuna", "shop first")
	flags.arc_sangchul_met_seen = true
	GameState.event_log = [{"event_id": "arc_sangchul_ng_meet", "turn": 16}]
	_expect(SCHEDULE.pick("investment_guidance", 17, flags), "", "too soon after meeting")
	_expect(SCHEDULE.pick("investment_guidance", 18, flags), FILM.BROKER_CONVERSATION, "two weeks later")
	flags[HANBIT.RECEIPT[HANBIT.APPLICATION]] = true
	_expect(SCHEDULE.pick("investment_guidance", 18, flags), "", "first paycheck pending")
	flags.has_received_paycheck = true
	_expect(SCHEDULE.pick("investment_guidance", 18, flags), FILM.BROKER_CONVERSATION, "paid")
	flags.arc_invest_guidance_seen = true
	_expect(SCHEDULE.pick("investment_guidance", 19, flags), "", "already discussed")
	_expect(SCHEDULE.pick("corner_store", 20, flags), "", "recent meeting")
	_expect(SCHEDULE.pick("corner_store", 21, flags), "ep4_tuna", "space between introductions")

	flags.arc_daeun_met = true
	GameState.cast.daeun = {"affinity": 8}
	GameState.turn = 34
	_expect(SCHEDULE.pick("corner_store", 34, flags), "", "no visit")
	flags.year_one_corner_store = {"week": 31, "spoke": true}
	_expect(SCHEDULE.pick("corner_store", 34, flags), "", "four weeks needed")
	GameState.turn = 35
	_expect(SCHEDULE.pick("corner_store", 35, flags), FILM.DAEUN_REGULAR, "regular customer")
	for invitation in [FILM.DAEUN, FILM.DAEUN_REGULAR]:
		flags.year_one_passed_invitations = {invitation: true}
		_expect(SCHEDULE.pick("corner_store", 35, flags), "", "passed invitation")
	flags.erase("year_one_passed_invitations")
	flags.erase("year_one_corner_store")
	GameState.event_log = [{"event_id": FILM.DAEUN, "turn": 31}]
	_expect(SCHEDULE.pick("corner_store", 35, flags), FILM.DAEUN_REGULAR, "old visit log")
	GameState.cast.daeun.affinity = 7
	_expect(SCHEDULE.pick("corner_store", 35, flags), "", "below invitation threshold")
	GameState.event_log = []
	GameState.flags = {}
	GameState.turn = 1
	_expect(SCHEDULE.pick("broker_meeting", 10, {}), "arc_sangchul_01_meet", "legacy agency")
	_expect(SCHEDULE.pick("corner_store", 12, {}), FILM.DAEUN_FIRST, "legacy shop")
	_expect(SCHEDULE.pick("investment_guidance", 12, {
		"arc_sangchul_met_seen": true, HANBIT.RECEIPT[HANBIT.APPLICATION]: true,
	}), FILM.BROKER_CONVERSATION, "legacy guidance")


func _check_legacy_fork() -> void:
	var game = load("res://scenes/MainGame.gd").new()
	var previous_cast := GameState.cast
	var previous_flags := GameState.flags
	GameState.cast = {}
	var flags := {"arc_daeun_regular_seen": true, "jiyeon_kept_cafe_appointment": true}
	GameState.flags = flags
	flags.daeun_chose_her = true
	_expect(game._story_graph_contract_event_id(85, flags, false), "", "missing original decision")
	if GameState.cast.has("daeun"):
		errors.append("incomplete branch read a missing affinity")
	flags.arc_daeun_fork_seen = true
	_expect(game._story_graph_contract_event_id(86, flags, false),
			"arc_daeun_03_fork_hold_receipt", "recover the invitation to stay")
	flags.daeun_let_her_go = true
	_expect(game._story_graph_contract_event_id(86, flags, false), "", "conflicting answers")
	flags.erase("daeun_chose_her")
	_expect(game._story_graph_contract_event_id(88, flags, false),
			"arc_daeun_03_fork_release_receipt", "finish saying goodbye before the Friday offer")
	flags.arc_daeun_fork_receipt_seen = true
	_expect(game._story_graph_contract_event_id(87, flags, false), "", "give the photo time")
	_expect(game._story_graph_contract_event_id(88, flags, false),
			"arc_jiyeon_03_offer", "last week with a Friday appointment")
	flags.arc_daeun_regret_seen = true
	_expect(game._story_graph_contract_event_id(87, flags, false),
			"arc_jiyeon_03_offer", "Friday appointment after the draft")
	flags.arc_jiyeon_offer_seen = true
	_expect(game._story_graph_contract_event_id(88, flags, false), "", "do not invite twice")
	if GameState.cast.has("daeun"):
		errors.append("a completed fork created a cast record")
	flags.clear()
	flags.arc_daeun_regular_seen = true
	_expect(game._story_graph_contract_event_id(85, flags, false),
			"arc_y2_relationship_fork_unattached", "no qualifying relationship")
	if not GameState.cast.has("daeun"):
		errors.append("eligible fork skipped the old affinity lookup")
	flags.arc_jiyeon_store_seen = true
	for affinity in [11, 12]:
		GameState.cast.daeun = {"affinity": affinity}
		_expect(game._story_graph_contract_event_id(85, flags, false),
				"arc_daeun_03_fork" if affinity == 12 else "arc_jiyeon_03_offer", "regular threshold")
	var held := {"daeun_chose_her": true, "daeun_together_path": true}
	_expect(SCHEDULE.pick("daeun_future", 67, held), "", "before first date")
	_expect(SCHEDULE.pick("daeun_future", 68, held), "arc_daeun_03b_date", "first date")
	_expect(SCHEDULE.pick("daeun_future", 86, held), "arc_daeun_03b_date", "recover earlier date")
	held.arc_daeun_03b_seen = true
	_expect(SCHEDULE.pick("daeun_future", 75, held), "", "before morning")
	_expect(SCHEDULE.pick("daeun_future", 76, held), "arc_daeun_04_morning", "morning")
	held.arc_daeun_04_seen = true
	held.erase("arc_daeun_03b_seen")
	_expect(SCHEDULE.pick("daeun_future", 86, held), "arc_daeun_04b_future", "morning outranks missing date")
	GameState.cast = previous_cast
	GameState.flags = previous_flags
	game.free()


func _check_daeun_future() -> void:
	const SLOT := "daeun_future"
	const FUTURE := "arc_daeun_04b_future"
	const NEWS := "arc_daeun_ghost"
	const DRAFT := "arc_daeun_regret_draft"
	var flags := {"daeun_let_her_go": true}
	_expect(SCHEDULE.pick(SLOT, 71, flags), "", "before the photo")
	_expect(SCHEDULE.pick(SLOT, 72, flags), NEWS, "the photo is available")
	_expect(SCHEDULE.pick(SLOT, 84, flags), NEWS, "late photo before the draft")
	flags.arc_daeun_ghost_seen = true
	_expect(SCHEDULE.pick(SLOT, 83, flags), "", "wait after seeing the photo")
	_expect(SCHEDULE.pick(SLOT, 84, flags), DRAFT, "draft after either photo choice")
	flags.arc_daeun_regret_seen = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), "", "do not repeat the draft")
	flags = {"daeun_together_path": true}
	_expect(SCHEDULE.pick(SLOT, 85, flags), "", "before the future conversation")
	_expect(SCHEDULE.pick(SLOT, 86, flags), FUTURE, "future without a separation")
	flags.daeun_let_her_go = true
	_expect(SCHEDULE.pick(SLOT, 85, flags), NEWS, "mixed save before week 86")
	_expect(SCHEDULE.pick(SLOT, 86, flags), FUTURE, "future before the photo")
	flags.arc_daeun_ghost_seen = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), FUTURE, "future before a late draft")
	flags.arc_daeun_04b_seen = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), DRAFT, "the two receipts are independent")
	flags.erase("daeun_let_her_go")
	_expect(SCHEDULE.pick(SLOT, 240, flags), "", "a photo receipt alone cannot open a draft")


func _check_daeun_delayed_reply() -> void:
	const SLOT := "daeun_delayed_reply"
	const BREAKING := "arc_daeun_05_breaking"
	const UNCERTAIN := "arc_daeun_05_uncertain"
	_expect(SCHEDULE.pick(SLOT, 92, {}), "", "no reply without the earlier choice")
	var flags := {"daeun_deferred": true}
	_expect(SCHEDULE.pick(SLOT, 91, flags), "", "too early to end the wait")
	_expect(SCHEDULE.pick(SLOT, 92, flags), BREAKING, "asked Daeun to wait")
	flags.arc_daeun_05_breaking_seen = true
	_expect(SCHEDULE.pick(SLOT, 93, flags), "", "do not repeat the breakup")
	flags = {"daeun_uncertain": true}
	_expect(SCHEDULE.pick(SLOT, 91, flags), "", "too early for the street encounter")
	_expect(SCHEDULE.pick(SLOT, 92, flags), UNCERTAIN, "asked for time to think")
	flags.daeun_deferred = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), BREAKING, "both choices in a late save")
	flags.arc_daeun_05_breaking_seen = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), UNCERTAIN, "separate receipts in a late save")
	flags.arc_daeun_05_uncertain_seen = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), "", "both replies already seen")


func _check_father_calls() -> void:
	var living := {"father_passed": false}
	var flags := {}
	_expect(SCHEDULE.pick("father_calls", 13, flags, living), "", "early")
	_expect(SCHEDULE.pick("father_calls", 14, flags, living), "arc_father_01_call", "call")
	_expect(SCHEDULE.pick("father_calls", 21, flags, living), "arc_father_01_call", "late call first")
	flags.arc_father_01_seen = true
	_expect(SCHEDULE.pick("father_calls", 15, flags, living), "", "quiet call not yet")
	for week in [16, 19]:
		_expect(SCHEDULE.pick("father_calls", week, flags, living), "arc_father_quiet_call", "quiet")
	_expect(SCHEDULE.pick("father_calls", 20, flags, living), "", "quiet call expired")
	_expect(SCHEDULE.pick("father_calls", 21, flags, living), "arc_father_02_signal", "signal")
	for unavailable in [{}, {"father_passed": true}]:
		_expect(SCHEDULE.pick("father_calls", 14, {}, unavailable), "", "no first call")
		_expect(SCHEDULE.pick("father_calls", 16, flags, unavailable), "", "no second call")
		_expect(SCHEDULE.pick("father_calls", 21, flags, unavailable), "", "no signal")
	flags.arc_father_02_done = true
	_expect(SCHEDULE.pick("father_calls", 21, flags, living), "", "already received")


func _check_family_windows() -> void:
	var living := {"father_passed": false}
	var passed := {"father_passed": true}
	var flags := {"arc_father_02_done": true, "arc_father_medication_seen": true}
	_expect(SCHEDULE.pick("parents_visit", 88, flags, living), "", "old save needs visit")
	for week in [89, 92]:
		_expect(SCHEDULE.pick("parents_visit", week, flags, living), "arc_34_parents_visit", "parents arrive")
		_expect(SCHEDULE.pick("parents_visit", week, flags, passed), "", "no visit after death")
	flags.arc_father_03_seen = true
	_expect(SCHEDULE.pick("parents_visit", 89, flags, living), "", "do not replay parents after call")
	flags.erase("arc_father_03_seen")
	flags.arc_34_parents_visit_seen = true
	for week in [82, 88, 89, 92]:
		_expect(SCHEDULE.pick("parents_visit", week, flags, living), "arc_father_03_hospital", "call once")
		_expect(SCHEDULE.pick("parents_visit", week, flags, passed), "", "no call after death")
	for week in [81, 93]:
		_expect(SCHEDULE.pick("parents_visit", week, flags, living), "", "outside recovery")
	flags.arc_father_03_seen = true
	_expect(SCHEDULE.pick("parents_visit", 92, flags, living), "", "already called")
	_expect(SCHEDULE.pick("year_two_close", 96, flags, living), "arc_father_04_visit", "door before close")
	_expect(SCHEDULE.pick("year_two_close", 96, flags, passed), "arc_year2_close", "close still due")
	flags.father_visit_deferred = true
	_expect(SCHEDULE.pick("year_two_close", 96, flags, living), "arc_year2_close", "deferred")
	flags.arc_year2_close_seen = true
	_expect(SCHEDULE.pick("year_two_close", 96, flags, living), "", "no repeat close")
	flags.arc_father_01_seen = true
	_expect(SCHEDULE.pick("father_calls", 100, flags, living), "", "deferred visit is not a visit")
	flags.erase("father_visit_deferred")
	flags.visited_father = true
	_expect(SCHEDULE.pick("father_calls", 99, flags, living), "", "too early after visit")
	_expect(SCHEDULE.pick("father_calls", 100, flags, living), "arc_father_05_after_visit", "after visit")
	_expect(SCHEDULE.pick("father_calls", 100, flags, passed), "", "no contact after death")
	flags.arc_father_05_seen = true
	_expect(SCHEDULE.pick("father_calls", 100, flags, living), "", "no repeat after visit")


func _check_exam_calendar() -> void:
	var flags := {
		FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL},
		"arc_intro_hyunsu_seen": true, "arc_gangnam_visit_alone_seen": true,
	}
	GameState.flags = flags
	var calls := [0]
	var evidence := {"hyunsu_receipt": func() -> bool:
		calls[0] += 1
		return true
	}
	var legacy := {"hyunsu_receipt": false}
	var slot := "study_and_exam"
	_expect(SCHEDULE.pick(slot, 10, flags), "", "before study")
	_expect(SCHEDULE.pick(slot, 11, flags), "hyunsu_study_together", "study")
	_expect(SCHEDULE.pick(slot, 19, flags), "", "study expired")
	_expect(SCHEDULE.pick(slot, 20, flags), "arc_hyunsu_night_talk", "late meal")
	flags.arc_hyunsu_night_seen = true
	_expect(SCHEDULE.pick(slot, 24, flags), "", "full run waits")
	_expect(SCHEDULE.pick("exam_calendar", 25, flags, evidence), "", "before reserved week")
	_expect(SCHEDULE.pick("exam_calendar", 26, flags, evidence), "hyunsu_exam_day", "exam")
	_expect(SCHEDULE.pick("exam_calendar", 29, flags, evidence), "", "exam expired")
	flags.hyunsu_exam_day_seen = true
	flags.hyunsu_encouraged = true
	_expect(str(calls[0]), "0", "no outcome lookup before the exam")
	_expect(SCHEDULE.pick("exam_calendar", 29, flags, evidence), "", "encouragement respects V2 timing")
	_expect(str(calls[0]), "1", "check evidence even after encouragement")
	_expect(SCHEDULE.pick("exam_calendar", 29, flags, legacy), "hyunsu_result_fail", "encouraged")
	_expect(SCHEDULE.pick(slot, 30, flags, legacy), "hyunsu_result_fail", "encouraged delayed result")
	_expect(SCHEDULE.pick(slot, 30, flags, evidence), "", "defer to V2 after encouragement")
	for resolved in ["hyunsu_failed", "hyunsu_passed"]:
		flags[resolved] = true
		_expect(SCHEDULE.pick("exam_calendar", 29, flags, legacy), "", "old result stays resolved")
		_expect(SCHEDULE.pick(slot, 30, flags, legacy), "", "no second result in old save")
		flags.erase(resolved)
	flags.erase("hyunsu_encouraged")
	_expect(SCHEDULE.pick("exam_calendar", 29, flags, evidence), "", "V2 handles this result")
	_expect(str(calls[0]), "3", "on-demand outcome check")
	_expect(SCHEDULE.pick("exam_calendar", 29, flags, legacy), "hyunsu_result_fail", "no evidence")
	_expect(SCHEDULE.pick("exam_calendar", 30, flags, legacy), "", "reservation ended")
	_expect(SCHEDULE.pick(slot, 30, flags), "", "missing context")
	_expect(SCHEDULE.pick(slot, 30, flags, {"hyunsu_receipt": true}), "", "recovered receipt")
	_expect(SCHEDULE.pick(slot, 30, flags, legacy), "hyunsu_result_fail", "late result")
	flags.erase(FLOW.STATE_KEY)
	_expect(SCHEDULE.pick("exam_calendar", 26, flags, legacy), "", "no full-run reservation")
	flags.erase("hyunsu_exam_day_seen")
	_expect(SCHEDULE.pick(slot, 24, flags), "hyunsu_exam_day", "old save exam")
	flags.erase("arc_gangnam_visit_alone_seen")
	_expect(SCHEDULE.pick(slot, 24, flags), "arc_gangnam_visit_alone", "first trip wins")
	flags.arc_gangnam_visit_alone_seen = true
	flags.hyunsu_exam_day_seen = true
	_expect(SCHEDULE.pick(slot, 24, flags, legacy), "", "no premature failure")
	_expect(SCHEDULE.pick(slot, 25, flags, legacy), "hyunsu_result_fail", "old save result")
	flags.hyunsu_encouraged = true
	_expect(SCHEDULE.pick(slot, 25, flags, legacy), "hyunsu_result_fail", "unresolved legacy encouragement")
	for resolved in ["hyunsu_failed", "hyunsu_passed"]:
		flags[resolved] = true
		_expect(SCHEDULE.pick(slot, 25, flags, legacy), "", "already received")
		flags.erase(resolved)


func _check_exam_recovery() -> void:
	var slot := "exam_recovery"
	var flags := {"hyunsu_failed": true}
	GameState.flags = flags
	for step in [
		[25, 45, "arc_hyunsu_exam_fail"],
		[30, 50, "arc_hyunsu_drift"],
		[36, 56, "arc_hyunsu_new_path"],
	]:
		var event_id: String = step[2]
		var first: int = step[0]
		var last: int = step[1]
		_expect(SCHEDULE.pick(slot, first - 1, flags), "", event_id + " too soon")
		_expect(SCHEDULE.pick(slot, last + 1, flags), "", event_id + " expired")
		for week in [first, last]:
			_expect(SCHEDULE.pick(slot, week, flags), event_id, "recover missing appointment")
			GameState.deferred_events = [{"event_id": event_id, "trigger_turn": week + 2}]
			_expect(SCHEDULE.pick(slot, week, flags), "", "future appointment wins")
			_expect(str(GameState.deferred_events.size()), "1", "appointment untouched")
			GameState.deferred_events = []
		flags[event_id + "_seen"] = true
	_expect(SCHEDULE.pick(slot, 36, flags), "", "completed chain")


func _check_jeongseon_invitation() -> void:
	const VISITS := preload("res://systems/StoryVisits.gd")
	const SLOT := "jeongseon_invitation"
	const INVITE := "arc_sangchul_casino_decision"
	var saved: Variant = GameState.money
	for cash in [2999999, 3000000, 3000001]:
		GameState.money = cash
		for week in [75, 76, 77, 124, 240]:
			var flags := {"arc_sangchul_02_seen": true}
			var expected := INVITE if cash >= 3000000 and week >= 76 else ""
			_expect(SCHEDULE.pick(SLOT, week, flags), expected, "invitation %s/%s" % [week, cash])
			var knows := flags.duplicate()
			knows.sangchul_truth_known = true
			var original := "arc_sangchul_casino_invite" if expected != "" else ""
			_expect(SCHEDULE.pick(SLOT, week, knows), original, "past introduction known")
			_expect(SCHEDULE.pick(SLOT, week, {}), "", "no second coffee")
			for key in VISITS.SANGCHUL_CLOSED + ["arc_sangchul_casino_seen"]:
				var closed := flags.duplicate()
				closed[key] = true
				_expect(SCHEDULE.pick(SLOT, week, closed), "", "invitation closed " + key)
	GameState.money = saved


func _check_sangchul_followups() -> void:
	const VISITS := preload("res://systems/StoryVisits.gd")
	var met := {"arc_sangchul_03_seen": true, "arc_jiyeon_offer_seen": true}
	_expect(SCHEDULE.pick("sangchul_family", 65, {}), "", "no network meeting")
	_expect(SCHEDULE.pick("sangchul_family", 64, met), "", "before son's call")
	for week in [65, 240]:
		_expect(SCHEDULE.pick("sangchul_family", week, met), "arc_sangchul_offguard", "son's call")
	_expect(SCHEDULE.pick("sangchul_jiyeon", 123, met), "", "before surname")
	for week in [124, 240]:
		_expect(SCHEDULE.pick("sangchul_jiyeon", week, met), "arc_sangchul_jiyeon_reveal", "surname")
	for missing in met:
		var partial := met.duplicate()
		partial.erase(missing)
		_expect(SCHEDULE.pick("sangchul_jiyeon", 124, partial), "", missing)
	for key in VISITS.SANGCHUL_CLOSED:
		var closed := met.duplicate()
		closed[key] = true
		_expect(SCHEDULE.pick("sangchul_family", 72, closed), "", key)
		_expect(SCHEDULE.pick("sangchul_jiyeon", 124, closed), "", key)
	met.arc_sangchul_jiyeon_reveal_seen = true
	_expect(SCHEDULE.pick("sangchul_jiyeon", 124, met), "", "surname already heard")

	# Old saves can retain just the phone call. The meal has its own window.
	var called := {"arc_sangchul_offguard_seen": true}
	for week in [71, 72, 96, 97]:
		var meal := "arc_sangchul_human" if week in [72, 96] else ""
		_expect(SCHEDULE.pick("sangchul_family", week, called), meal, "meal week %d" % week)
	called.arc_sangchul_human_seen = true
	called.arc_sangchul_03_seen = true
	_expect(SCHEDULE.pick("sangchul_family", 72, called), "", "family already seen")

	const REFLEX := "arc_sangchul_known_reflex"
	var known := {"sangchul_truth_known": true, "arc_sangchul_known_offer_seen": true}
	var previous := GameState.deferred_events
	GameState.deferred_events = [{"event_id": "arc_sangchul_human", "trigger_turn": 122}]
	for week in [119, 120, 132, 133]:
		var expected := REFLEX if week in [120, 132] else ""
		_expect(SCHEDULE.pick("sangchul_reflex", week, known), expected, "reflex week %d" % week)
	for key in known:
		var missing := known.duplicate()
		missing.erase(key)
		_expect(SCHEDULE.pick("sangchul_reflex", 120, missing), "", key)
	for key in ["arc_sangchul_confrontation_seen", "arc_sangchul_known_reflex_seen"]:
		var finished := known.duplicate()
		finished[key] = true
		_expect(SCHEDULE.pick("sangchul_reflex", 120, finished), "", key)
	GameState.deferred_events = [{"event_id": REFLEX, "trigger_turn": 122}]
	for week in [120, 122, 132]:
		_expect(SCHEDULE.pick("sangchul_reflex", week, known), "", "do not duplicate a reservation")
	GameState.deferred_events = previous


func _check_salary_and_office() -> void:
	var flags := {"has_received_paycheck": true}
	GameState.flags = flags
	GameState.current_job = {"id": "job_03", "category": "office"}
	GameState.core_loop_v2_state = {}
	var game = load("res://scenes/MainGame.gd").new()
	var pay := {"paid_job": game._has_pay_for_story}
	var salary := "arc_paycheck_reality"
	_expect(SCHEDULE.pick("first_salary", 13, flags, pay), "", "before first salary")
	_expect(SCHEDULE.pick("first_salary", 14, flags, pay), salary, "salary opens")
	_expect(SCHEDULE.pick("first_salary", 14, flags), "", "no pay query")
	_expect(SCHEDULE.pick("first_salary", 25, flags, pay), "" if GameState.is_demo_build() else salary, "late hiring")
	GameState.core_loop_v2_state = {"enabled": true}
	_expect(SCHEDULE.pick("first_salary", 17, flags, pay), salary, "last V2 salary week")
	_expect(SCHEDULE.pick("first_salary", 18, flags, pay), "", "frozen V2 window")
	GameState.core_loop_v2_state = {}
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "routine_receipts": {}}
	flags.full_story_month_cash_view = {"first_salary_turn": 0}
	_expect(SCHEDULE.pick("first_salary", 16, flags, pay), "", "missing full salary")
	flags.full_story_month_cash_view.first_salary_turn = 12
	_expect(SCHEDULE.pick("first_salary", 16, flags, pay), salary, "confirmed full salary")
	flags.arc_paycheck_reality_seen = true
	_expect(SCHEDULE.pick("first_salary", 16, flags, pay), "", "already saw pay")
	GameState.job_tenure = 2
	_expect(SCHEDULE.pick("office_routine", 16, flags), "", "not three weeks yet")
	GameState.job_tenure = 3
	for week in [15, 16, 19, 20]:
		_expect(SCHEDULE.pick("office_routine", week, flags),
				"arc_office_routine" if week in [16, 19] else "", "office window")
	GameState.current_job.category = "survival"
	_expect(SCHEDULE.pick("office_routine", 17, flags), "", "survival work")
	GameState.current_job = {}
	flags.erase("arc_paycheck_reality_seen")
	_expect(SCHEDULE.pick("office_routine", 17, flags), "", "old tenure without job")
	_expect(SCHEDULE.pick("first_salary", 17, flags, pay), "", "old pay without job")
	game.free()


func _check_work_and_assets() -> void:
	var flags := {}
	GameState.flags = flags
	GameState.current_job = {"id": "job_03"}
	GameState.investment_skill = 10
	GameState.portfolio = {}
	GameState.money += 50_000_000 - GameState.get_total_asset_value()
	var game = load("res://scenes/MainGame.gd").new()
	var ctx := {"father_passed": false, "story_rule": game._story_event_prerequisites_met}
	var slot := "work_and_assets"
	var win := "arc_first_real_win"
	_expect(SCHEDULE.pick(slot, 14, flags, ctx), "", "before first win")
	_expect(SCHEDULE.pick(slot, 15, flags, ctx), win, "first win opens")
	_expect(SCHEDULE.pick(slot, 19, flags), "", "no father evidence")
	for week in [19, 20, 30, 31]:
		_expect(SCHEDULE.pick(slot, week, flags, ctx),
				"arc_job_vs_invest" if week in [20, 30] else win, "ledger before wealth")
	GameState.investment_skill = 9
	_expect(SCHEDULE.pick(slot, 20, flags, ctx), win, "below skill threshold")
	GameState.investment_skill = 10
	GameState.current_job.id = "job_01"
	_expect(SCHEDULE.pick(slot, 20, flags, ctx), win, "not an eligible job")
	GameState.current_job.id = "job_03"
	flags.arc_job_invest_clash_seen = true
	_expect(SCHEDULE.pick(slot, 20, flags, ctx), win, "already faced the conflict")
	ctx.father_passed = true
	_expect(SCHEDULE.pick(slot, 20, flags, ctx), win + "_father_passed", "first win alone")
	GameState.money -= 1
	_expect(SCHEDULE.pick(slot, 20, flags, ctx), "", "one won short")
	GameState.money += 50_000_000
	_expect(SCHEDULE.pick("wealth_isolation", 20, flags, ctx), "", "just below 100 million")
	GameState.money += 1
	_expect(SCHEDULE.pick("wealth_isolation", 19, flags, ctx), "", "too early")
	_expect(SCHEDULE.pick("wealth_isolation", 20, flags, ctx), "arc_money_loneliness_father_passed", "late father")
	ctx.father_passed = false
	_expect(SCHEDULE.pick("wealth_isolation", 20, flags, ctx), "arc_money_loneliness", "living father")
	flags.arc_money_loneliness_seen = true
	flags.arc_first_real_win_seen = true
	_expect(SCHEDULE.pick("wealth_isolation", 21, flags, ctx), "", "already saw isolation")
	_expect(SCHEDULE.pick(slot, 21, flags, ctx), "", "already saw first win")
	game.free()


func _check_midpoint_and_goal() -> void:
	const SLOT := "midpoint_and_peers"
	const PEERS := "arc_social_comparison"
	const MIDPOINT := "arc_midpoint_reckoning"
	const GOAL := "arc_goal_vertigo"
	var previous := GameState.deferred_events
	# Only the midpoint and goal check for an existing reservation.
	GameState.deferred_events = [{"event_id": PEERS, "trigger_turn": 100}]
	for week in [91, 92, 104, 105]:
		_expect(SCHEDULE.pick(SLOT, week, {}), PEERS if week in [92, 104] else "", "peers %d" % week)
	_expect(SCHEDULE.pick(SLOT, 92, {"arc_social_comparison_seen": true}), "", "already met")
	_expect(SCHEDULE.pick(SLOT, 120, {}), "", "before midpoint")
	for week in [121, 240]:
		_expect(SCHEDULE.pick(SLOT, week, {}), MIDPOINT, "midpoint %d" % week)
	var read := {"arc_midpoint_reckoning_seen": true, "arc_year_two_half_seen": true}
	_expect(SCHEDULE.pick(SLOT, 121, read), "", "already at midpoint")
	for week in [125, 126, 144, 145]:
		var expected := GOAL if week in [126, 144] else ""
		_expect(SCHEDULE.pick("goal_review", week, read), expected, "goal %d" % week)
	for key in read:
		var partial := read.duplicate()
		partial.erase(key)
		_expect(SCHEDULE.pick("goal_review", 126, partial), "", "missing " + key)
	GameState.deferred_events = [{"event_id": MIDPOINT, "trigger_turn": 125}]
	_expect(SCHEDULE.pick(SLOT, 121, {}), "", "midpoint reserved")
	_expect(SCHEDULE.pick("goal_review", 126, read), GOAL, "unrelated reservation")
	GameState.deferred_events = [{"event_id": GOAL, "trigger_turn": 130}]
	_expect(SCHEDULE.pick("goal_review", 126, read), "", "goal reserved")
	GameState.deferred_events = []
	read.arc_goal_vertigo_seen = true
	_expect(SCHEDULE.pick("goal_review", 126, read), "", "already reviewed")
	GameState.deferred_events = previous


func _check_specialization() -> void:
	var game = load("res://scenes/MainGame.gd").new()
	var context := {"story_rule": game._story_event_prerequisites_met}
	var choices := "specialization"
	var results := "specialization_outcomes"
	GameState.turn = 24
	GameState.current_job = {"id": "job_03"}
	var flags := {"pending_spec_career": true, "pending_spec_invest": true,
			"pending_spec_found": true, "career_months_total": 11}
	GameState.flags = flags
	_expect(SCHEDULE.pick(choices, 24, flags, context), "arc_spec_invest", "one month short")
	flags.career_months_total = 12
	_expect(SCHEDULE.pick(choices, 24, flags, context), "arc_spec_career", "qualified career first")
	GameState.current_job = {"id": "job_11"}
	_expect(SCHEDULE.pick(choices, 24, flags, context), "arc_spec_invest", "not an office route")
	GameState.current_job = {"id": "job_15"}
	flags.pending_spec_career_done = true
	_expect(SCHEDULE.pick(choices, 24, flags, context), "arc_spec_invest", "career already chosen")
	flags.pending_spec_invest_done = true
	_expect(SCHEDULE.pick(choices, 24, flags, context), "arc_spec_found", "founder still pending")
	flags.pending_spec_found_done = true
	_expect(SCHEDULE.pick(choices, 24, flags, context), "", "all choices committed")

	# Read the real choice flags, including the two differently named social routes.
	var paths := {
		"arc_spec_career": ["arc_spec_elite_result", "arc_spec_climber_result"],
		"arc_spec_invest": ["arc_spec_quant_result", "arc_spec_speculator_result"],
		"arc_spec_found": ["arc_spec_tech_result", "arc_spec_social_result"],
	}
	flags.clear()
	for source: String in paths:
		var event: Dictionary = DataRegistry.find_event(source)
		for index in 2:
			var expected: String = paths[source][index]
			var selected := {}
			for key in event.choices[index].flags:
				selected[key] = true
				flags[key] = true
			var saved_job: Dictionary = GameState.current_job
			GameState.current_job = {}
			_expect(SCHEDULE.pick(results, 25, selected, context),
					"" if source == "arc_spec_career" else expected, "quit before " + expected)
			GameState.current_job = saved_job
			_expect(SCHEDULE.pick(results, 24, selected, context), "", "before " + expected)
			_expect(SCHEDULE.pick(results, 25, selected, context), expected, "first week " + expected)
			_expect(SCHEDULE.pick(results, 240, selected, context), expected, "late save " + expected)
			selected[expected + "_seen"] = true
			_expect(SCHEDULE.pick(results, 25, selected, context), "", "repeat " + expected)
	# A migrated save can carry more than one choice. Only show the first unread result.
	for route: Array in paths.values():
		for expected: String in route:
			var before := flags.duplicate(true)
			_expect(SCHEDULE.pick(results, 25, flags, context), expected, "priority " + expected)
			_expect(str(flags == before), "true", "read-only " + expected)
			flags[expected + "_seen"] = true
	_expect(SCHEDULE.pick(results, 25, flags, context), "", "all outcomes seen")
	game.free()


func _check_previous_run() -> void:
	var original_meta := MetaProgression.data
	var demo_key := "application/config/year_one_demo"
	var original_demo: Variant = ProjectSettings.get_setting(demo_key, null)
	ProjectSettings.set_setting(demo_key, false)
	var slot := "new_game_plus"
	var alive := {"father_passed": false}
	GameState.flags = {}
	GameState.cast = {}
	MetaProgression.data = {}
	_expect(SCHEDULE.pick(slot, 40, {"beat_addiction_ever": true, "ng_gambling_refused": true}, alive),
			"", "a save flag is not a previous run")
	MetaProgression.data = {"sangchul_truth_ever_known": true, "daeun_ending_ever_seen": true}
	_expect(SCHEDULE.pick(slot, 8, {}, alive), "", "early")
	_expect(SCHEDULE.pick(slot, 9, {}, alive), "arc_daeun_ng_meet", "old shop window")
	_expect(SCHEDULE.pick(slot, 10, {}, alive), "arc_sangchul_ng_meet", "agency priority")
	GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}, "looked_up_sinchon_room": true}
	_expect(SCHEDULE.pick(slot, 14, GameState.flags, alive), "", "film waits")
	_expect(SCHEDULE.pick(slot, 15, GameState.flags, alive), "arc_sangchul_ng_meet", "room listing")
	GameState.flags.looked_up_sinchon_room = false
	GameState.flags.mindset_founder = true
	_expect(SCHEDULE.pick(slot, 15, GameState.flags, alive), "arc_daeun_ng_meet", "shop before agency")
	GameState.flags = {}
	MetaProgression.data = {"father_passed_ever": true}
	_expect(SCHEDULE.pick(slot, 10, {}, alive), "", "not yet time to call")
	_expect(SCHEDULE.pick(slot, 11, {}, alive), "arc_father_ng_call", "previous loss")
	_expect(SCHEDULE.pick(slot, 11, {}), "", "missing death context")
	_expect(SCHEDULE.pick(slot, 11, {}, {"father_passed": true}), "", "old death receipt")
	_expect(SCHEDULE.pick(slot, 11, {"arc_father_01_seen": true}, alive), "", "already spoke")
	MetaProgression.data = {"beat_addiction_ever": true}
	var met := {"arc_sangchul_met_seen": true}
	_expect(SCHEDULE.pick(slot, 13, met, alive), "", "before invitation")
	_expect(SCHEDULE.pick(slot, 14, met, alive), "ng_gambling_premonition", "previous recovery")
	ProjectSettings.set_setting(demo_key, true)
	_expect(SCHEDULE.pick(slot, 14, met, alive), "", "no casino in demo")
	ProjectSettings.set_setting(demo_key, original_demo)
	var refused := {"ng_gambling_refused": true}
	_expect(SCHEDULE.pick(slot, 19, refused, alive), "", "before mentor")
	_expect(SCHEDULE.pick(slot, 20, refused, alive), "ng_recovery_mentor_moment", "mentor")
	refused.ng_recovery_mentor_seen = true
	_expect(SCHEDULE.pick(slot, 29, refused, alive), "", "before echo")
	_expect(SCHEDULE.pick(slot, 34, refused, alive), "ng_recovery_echo", "echo before discipline")
	refused.ng_recovery_maintained = true
	_expect(SCHEDULE.pick(slot, 33, refused, alive), "", "before discipline")
	_expect(SCHEDULE.pick(slot, 34, refused, alive), "ng_recovery_discipline", "discipline")
	refused.ng_recovery_discipline_seen = true
	_expect(SCHEDULE.pick(slot, 80, refused, alive), "", "no repeat")
	MetaProgression.data = original_meta


func _check_employment_changes() -> void:
	var flags := {"job_started_turn": 6}
	var rows: Array = SCHEDULE.TABLE.data.slots.first_shift.duplicate(true)
	rows.reverse() # The generic job must lose on priority, not file order.
	GameState.turn = 6
	GameState.current_job = {}
	GameState.job_tenure = 0
	_expect(SCHEDULE.pick("first_shift", 7, flags), "", "no job, even with a hire date")
	for pair in [
		[{"id": "job_01"}, "arc_first_job_week_convenience"],
		[{"id": "job_02"}, "arc_first_job_week_delivery"],
		[{"id": "job_03"}, "arc_first_job_week"],
		[{"title": "legacy"}, "arc_first_job_week"],
	]:
		GameState.current_job = pair[0]
		GameState.job_tenure = 0
		_expect(SCHEDULE.pick("first_shift", 5, flags), "", "future appointment")
		_expect(SCHEDULE.pick("first_shift", 6, flags), "", "hiring week")
		_expect(SCHEDULE.select(rows, 7, flags), pair[1], "next week preview")
		_expect(SCHEDULE.pick("first_shift", 2, {}), "", "interview takes precedence")
		_expect(SCHEDULE.pick("first_shift", 3, {}), pair[1], "old job without a date")
		GameState.job_tenure = 1
		_expect(SCHEDULE.pick("first_shift", 7, flags), pair[1], "one payroll")
		_expect(SCHEDULE.pick("first_shift", 7, {"arc_first_job_week_seen": true}), "", "already worked")
		GameState.job_tenure = 2
		_expect(SCHEDULE.pick("first_shift", 7, flags), "", "two payrolls")
	GameState.current_job = {}
	var notice := {"just_quit_job": true}
	_expect(SCHEDULE.pick("resignation", 40, {}), "", "no voluntary resignation")
	for week in [1, 40, 240]:
		_expect(SCHEDULE.pick("resignation", week, notice), "arc_quit_job", "peek preserves notice")
	notice.arc_quit_job_seen = true
	_expect(SCHEDULE.pick("resignation", 40, notice), "", "already resigned")


func _check_moving_day() -> void:
	GameState.turn = 120
	GameState.event_log = []
	GameState.story_facts = {}
	var goodbye := "arc_goshiwon_goodbye"
	var night := "arc_housing_new_life"
	# The raw housing field can lag an old save's receipt. It gates leaving,
	# never the recovery of the second half of the same evening.
	for home in ["gosiwon", "oneroom", "gangnam"]:
		GameState.housing = home
		for pair in [
			[{}, false],
			[{"arc_daeun_wedding_day_seen": true}, true],
			[{"arc_daeun_wedding_day_seen": true, "daeun_divorced": true}, false],
			[{"arc_jiyeon_wedding_gap_seen": true}, true],
			[{"arc_jiyeon_wedding_night_seen": true}, true],
			[{"arc_jiyeon_wedding_gap_seen": true, "jiyeon_left": true}, false],
		]:
			GameState.flags = pair[0].duplicate(true)
			var flags := GameState.flags
			var shared: bool = pair[1]
			var expected := goodbye if home != "gosiwon" and not shared else ""
			_expect(SCHEDULE.pick("move_out", 999, flags), expected, "late move %s" % home)
			_expect(SCHEDULE.pick("first_night_recovery", 25, flags), "", "no move receipt")
			flags.arc_goshiwon_goodbye_seen = true
			_expect(SCHEDULE.pick("move_out", 25, flags), "", "left once")
			for week in [24, 25, 193, 240, 241]:
				var due: bool = week >= 25 and week <= 240 and not shared
				_expect(SCHEDULE.pick("first_night_recovery", week, flags),
						night if due else "", "first night %s W%d" % [home, week])
			flags.arc_housing_new_life_seen = true
			_expect(SCHEDULE.pick("first_night_recovery", 25, flags), "", "settled once")
			flags.erase("arc_goshiwon_goodbye_seen")
			_expect(SCHEDULE.pick("move_out", 25, flags), "", "already settled")


func _check_calendar() -> void:
	var slot := "year_boundary"
	var preview := {"preview_only": true}
	var live := {"preview_only": false}
	GameState.age = 35
	_expect(SCHEDULE.pick(slot, 48, {}, live), "chapter_card_35", "use the saved age")
	_expect(SCHEDULE.pick(slot, 48, {}, preview), "arc_year1_close", "preview a different year")
	var reversed: Array = SCHEDULE.TABLE.data.slots[slot].duplicate(true)
	reversed.reverse()
	_expect(SCHEDULE.select(reversed, 48, {"prologue_done": true}, live),
			"chapter_card_33", "missing first card before birthday and closing")
	_expect(SCHEDULE.select(reversed, 48, {"prologue_done": true, "chapter_33_seen": true}, live),
			"chapter_card_35", "birthday before closing regardless of row order")
	var flags := {"prologue_done": true, "chapter_33_seen": true}
	for age in range(34, 38):
		var week := 1 + (age - 33) * 48
		_expect(SCHEDULE.pick(slot, week, flags, preview), "chapter_card_%d" % age, "birthday")
		_expect(SCHEDULE.pick(slot, week + 1, flags, preview), "chapter_card_%d" % age, "late birthday")
		flags["chapter_%d_seen" % age] = true
		_expect(SCHEDULE.pick(slot, week, flags, preview), "", "no second birthday")
	_expect(str(GameState.age), "35", "preview never ages the player")
	for week in range(1, 242):
		# W96 belongs to the separate Year 2 sequence. W240 has its own finale.
		var expected := "arc_year%d_close" % (week / 48) if week in [48, 144, 192] else ""
		_expect(SCHEDULE.pick(slot, week, flags, preview), expected, "last night W%d" % week)
		if not expected.is_empty():
			flags[expected + "_seen"] = true
			_expect(SCHEDULE.pick(slot, week, flags, preview), "", "last night once")
	flags = {"arc_gangnam_visit_alone_seen": true}
	_expect(SCHEDULE.pick("visit_followups", 21, flags), "", "before the visit window")
	_expect(SCHEDULE.pick("visit_followups", 22, {}), "", "missing visit")
	for week in [22, 48, 241]:
		_expect(SCHEDULE.pick("visit_followups", week, flags), "arc_four_months_in", "lost follow-up")
	flags.arc_four_months_seen = true
	_expect(SCHEDULE.pick("visit_followups", 22, flags), "", "already followed up")
	flags = {"arc_housing_new_life_seen": true}
	GameState.housing = "gosiwon"
	_expect(SCHEDULE.pick("first_month_home", 37, flags), "", "back in the gosiwon")
	GameState.housing = "oneroom"
	_expect(SCHEDULE.pick("first_month_home", 37, {}), "", "missing first night")
	for week in [36, 37, 38]:
		_expect(SCHEDULE.pick("first_month_home", week, flags),
				"arc_y1_new_room_first_month" if week == 37 else "", "first month W%d" % week)
	flags.arc_y1_new_room_first_month_seen = true
	_expect(SCHEDULE.pick("first_month_home", 37, flags), "", "first month once")


func _check_encounters() -> void:
	var flags := {"arc_sangchul_met_seen": true}
	_expect(SCHEDULE.pick("visit_followups", 27, flags), "", "early coffee")
	_expect(SCHEDULE.pick("visit_followups", 28, {}), "", "never met Sangchul")
	flags.arc_gangnam_visit_alone_seen = true
	var rows: Array = SCHEDULE.TABLE.data.slots.visit_followups.duplicate(true)
	rows.reverse()
	_expect(SCHEDULE.select(rows, 28, flags), "arc_sangchul_02_coffee", "coffee before recovery")
	flags.arc_sangchul_02_seen = true
	_expect(SCHEDULE.pick("visit_followups", 28, flags), "arc_four_months_in", "coffee already served")

	var slot := "track_regular"
	var event := "racetrack_mentor_meet"
	flags = {"gambling_tempted": true}
	GameState.flags = flags
	GameState.event_log = []
	GameState.money = 999999
	_expect(SCHEDULE.pick(slot, 12, flags), "", "one won short")
	GameState.money = 1000000
	_expect(SCHEDULE.pick(slot, 11, flags), "", "before the legacy window")
	_expect(SCHEDULE.pick(slot, 12, flags), event, "exact legacy threshold")
	_expect(SCHEDULE.pick(slot, 52, flags), event, "full-run break does not affect old saves")
	_expect(SCHEDULE.pick(slot, 52, {}), "", "money alone")
	var reads := {}
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	_expect(SCHEDULE.pick(slot, 64, flags), "", "legacy threshold cannot unlock a full run")
	GameState.money = 0
	flags.horse_world = {"roster": []}
	_expect(SCHEDULE.pick(slot, 24, flags), "", "empty roster")
	flags.horse_world.roster = [{"id": "horse"}]
	flags.erase("gambling_tempted")
	for week in range(1, 242):
		var open := (week >= 24 and week <= 45) or week >= 64
		_expect(SCHEDULE.pick(slot, week, flags), event if open else "", "visited W%d" % week)
	GameState.event_log = [{"turn": 60, "event_id": "arc_sangchul_01_meet"}]
	_expect(SCHEDULE.pick(slot, 64, flags), "", "another introduction four weeks ago")
	_expect(SCHEDULE.pick(slot, 65, flags), event, "five weeks apart")
	GameState.event_log = []
	flags.erase("horse_world")
	reads["24"] = [{"event_id": "arc_y1_daeun_second_crossing"}]
	_expect(SCHEDULE.pick(slot, 64, flags), "", "shop receipt alone")
	flags.gambling_tempted = true
	_expect(SCHEDULE.pick(slot, 63, flags), "", "shop route during the break")
	_expect(SCHEDULE.pick(slot, 64, flags), event, "returning customer without cash")
	for receipt in ["racetrack_mentor_done", "racetrack_guide_met"]:
		flags[receipt] = true
		_expect(SCHEDULE.pick(slot, 64, flags), "", receipt)
		flags.erase(receipt)
	reads["29"] = [{"event_id": event}]
	var before := flags.duplicate(true)
	_expect(SCHEDULE.pick(slot, 64, flags), "", "read receipt without flags")
	if GameState.flags != before:
		errors.append("meeting lookup changed the save")


func _check_jiyeon_promises() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	var slot := "jiyeon_promises"
	var rows: Array = SCHEDULE.TABLE.data.slots[slot].duplicate(true)
	rows.reverse()
	var reads := {}
	var flags := {"jiyeon_shared_phone": true}
	GameState.flags = flags
	GameState.event_log = []
	GameState.turn = 19
	_expect(SCHEDULE.pick(slot, 20, flags), "", "legacy profile without the film")
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	for week in range(1, 241):
		var expected := FILM.JIYEON if (week >= 20 and week <= 34) or week in [66, 67] else ""
		_expect(SCHEDULE.select(rows, week, flags), expected, "phone window %d" % week)
	flags.year_one_passed_invitations = {FILM.JIYEON: true}
	_expect(SCHEDULE.pick(slot, 66, flags), "", "declined first contact")
	flags.erase("year_one_passed_invitations")
	flags.erase("jiyeon_shared_phone")
	_expect(SCHEDULE.pick(slot, 66, flags), "", "no phone number")
	# A prior meeting is enough for the appointment even without a phone
	# flag. A conflicting log entry loses to the weekly receipt.
	GameState.event_log = [{"event_id": FILM.JIYEON, "turn": 34}]
	_expect(SCHEDULE.pick(slot, 35, flags), FILM.FRIDAY, "log-only save before the free week")
	_expect(SCHEDULE.pick(slot, 36, flags), "", "appointment cannot drift")
	GameState.event_log[0].erase("turn")
	_expect(SCHEDULE.pick(slot, 1, flags), "", "undated log")
	GameState.event_log[0].turn = 66
	flags.jiyeon_shared_phone = true
	_expect(SCHEDULE.select(rows, 67, flags), FILM.JIYEON, "contact wins a log-only overlap")
	for choice in range(3):
		reads["34"] = [{"event_id": FILM.JIYEON, "turn": 34, "choice_index": choice}]
		reads["35"] = [{"event_id": "arc_four_months_in", "turn": 35}]
		var before := flags.duplicate(true)
		_expect(SCHEDULE.pick(slot, 34, flags), "", "already answered")
		_expect(SCHEDULE.pick(slot, 35, flags), FILM.FRIDAY, "promise before free week")
		_expect(SCHEDULE.pick(slot, 67, flags), "", "ignore superseded log")
		if flags != before or FILM.dinner_booked() != (choice == 2):
			errors.append("appointment lookup changed the choice")
	reads.clear()
	reads["67"] = [{"event_id": FILM.JIYEON, "turn": 67}]
	_expect(SCHEDULE.pick(slot, 68, flags), FILM.FRIDAY, "after last phone week")
	flags.year_one_passed_invitations = {FILM.FRIDAY: true}
	_expect(SCHEDULE.pick(slot, 68, flags), "", "declined Friday")
	flags.erase("year_one_passed_invitations")
	reads["68"] = [{"event_id": FILM.FRIDAY, "turn": 68}]
	_expect(SCHEDULE.pick(slot, 68, flags), "", "already met")


func _check_cart_appointment() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const PHONE := preload("res://scenes/ui/DecisionPhone.gd")
	const CART := "callback_accepted_job_grind_echo"
	var saved_turn: int = GameState.turn
	var saved_flags := GameState.flags
	var saved_log := GameState.event_log
	var original: String = DataRegistry.find_event(CART).description
	var quiet := PHONE.line("cart_no_booking") + original.substr(original.find("\n\n"))
	for week: int in [37, 69]:
		GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL, "read_receipts": {}},
				"accepted_job_grind": true}
		GameState.turn = week
		GameState.event_log = []
		_expect(PHONE.scene_opening(CART, original), quiet, "no delivery before the invitation")
		var visit := {"event_id": FILM.FRIDAY, "turn": week - 2, "choice_index": 0}
		GameState.event_log = [visit]
		_expect(FILM.dated_october_scene(), CART, "staff offers the cart at week %d" % week)
		_expect(PHONE.scene_opening(CART, original), original, "staff gives the date before the player")
		for answer in range(3):
			GameState.event_log = [visit, {"event_id": CART, "turn": week, "choice_index": answer}]
			for offset: int in [1, 2, 3]:
				GameState.turn = week + offset
				var booked := answer == 2 and offset == 2
				_expect(PHONE.overlapping_evening(), PHONE.line("evening_booking") if booked else "",
						"only accepting the cart books the second Friday")
				if booked:
					_expect(FILM.dated_october_scene(), PHONE.TABLE, "show the clash two weeks later")
				_expect(PHONE.scene_opening(CART, original), quiet, "ordinary recall on a different week")
	GameState.turn = saved_turn
	GameState.flags = saved_flags
	GameState.event_log = saved_log


func _check_jiyeon_window() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const YEAR_TWO := preload("res://systems/YearTwoFilm.gd")
	const TABLE := "arc_y1_jiyeon_last_table"
	GameState.event_log = []
	for visit in [67, 68]:
		for answer in range(3):
			var reads := {}
			reads[str(visit)] = [{"event_id": FILM.FRIDAY, "turn": visit, "choice_index": answer}]
			GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}}
			for week in [70, 71, 72]:
				GameState.turn = week
				var expected := TABLE if week == 71 and answer == 0 else ""
				_expect(FILM.dated_october_scene(), expected, "legacy Friday %d/%d week %d" % [visit, answer, week])
	for answer in range(2):
		var reads := {"71": [{"event_id": TABLE, "turn": 71, "choice_index": answer}],
				"67": [{"event_id": FILM.FRIDAY, "turn": 67, "choice_index": 0}]}
		GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}}
		GameState.turn = 71
		_expect(FILM.dated_october_scene(), "", "do not offer the same window seat twice")
		for week in [77, 78, 79, 80]:
			GameState.turn = week
			var expected := YEAR_TWO.JIYEON_DOOR if week in [78, 79] and answer == 0 else ""
			_expect(YEAR_TWO.scheduled(week, false), expected, "legacy window %d week %d" % [answer, week])
		GameState.turn = 79
		GameState.flags.daeun_romance_started = true
		_expect(YEAR_TWO.scheduled(79, false), "", "Daeun relationship after window")
		GameState.flags.erase("daeun_romance_started")
		reads["54"] = [{"event_id": YEAR_TWO.SOURCE_REVIEW, "turn": 54, "choice_index": 0}]
		_expect(YEAR_TWO.scheduled(79, false), YEAR_TWO.SANGCHUL_DOOR, "Sangchul takes priority")
		reads.erase("54")
		reads["78"] = [{"event_id": YEAR_TWO.JIYEON_DOOR, "turn": 78, "choice_index": 0}]
		_expect(YEAR_TWO.scheduled(79, false), "", "do not offer the same door twice")


func _check_jiyeon_disclosure() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const SLOT := "jiyeon_disclosure"
	const WARNED := "arc_jiyeon_truth_warned"
	const MOMENT := "arc_jiyeon_truth_moment"
	const AFTER := "arc_jiyeon_05_epilogue"
	var flags := {"arc_jiyeon_offer_seen": true}
	GameState.flags = flags
	GameState.event_log = []
	# Sangchul's reveal controls timing. The earlier warning controls the scene.
	for warned in [false, true]:
		flags.warned_about_jiyeon = warned
		var expected := WARNED if warned else MOMENT
		for contact in ["jiyeon_shared_phone", "jiyeon_had_coffee", "jiyeon_honest"]:
			flags[contact] = true
			for reveal in [false, true]:
				flags.arc_sangchul_jiyeon_reveal_seen = reveal
				var start := 56 if reveal else 70
				for week in [55, 56, 63, 64, 69, 70, 240]:
					_expect(SCHEDULE.pick(SLOT, week, flags), expected if week >= start else "",
							"disclosure %s warning %s reveal %s week %d" % [contact, warned, reveal, week])
			flags.erase(contact)
		_expect(SCHEDULE.pick(SLOT, 70, flags), "", "a warning is not contact")
	var reads := {"31": [{"event_id": FILM.JIYEON, "turn": 31}]}
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	var before := flags.duplicate(true)
	_expect(SCHEDULE.pick(SLOT, 56, flags), WARNED, "weekly receipt without a phone flag")
	if flags != before:
		errors.append("disclosure preview changed the contact record")
	flags.erase("arc_jiyeon_offer_seen")
	_expect(SCHEDULE.pick(SLOT, 70, flags), "", "the offer must precede disclosure")
	# The postscript only needs the completed disclosure, even in an old save.
	flags.clear()
	flags.arc_jiyeon_truth_seen = true
	_expect(SCHEDULE.pick(SLOT, 63, flags), "", "too early for Jiyeon's message")
	_expect(SCHEDULE.pick(SLOT, 64, flags), AFTER, "first possible message")
	flags.arc_jiyeon_offer_seen = true
	flags.jiyeon_had_coffee = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), AFTER, "no repeated disclosure")
	flags.arc_jiyeon_epilogue_seen = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), "", "no repeated message")


func _check_store() -> void:
	const SHOP := preload("res://systems/DaeunStore.gd")
	const SLOT := "first_year_reunion"
	var previous_flags: Dictionary = GameState.flags
	var flags := {"ep4_wait": true, "ep4_customer": true, "arc_daeun_met": true}
	var reads := {}
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	GameState.flags = flags
	_expect(SCHEDULE.pick(SLOT, 36, flags), "", "no visit based on flags alone")
	reads["17"] = [{"event_id": "ep4_silence"}]
	for week in [35, 36, 40, 41]:
		var expected := "ep4_envelope" if week in [36, 40] else ""
		_expect(SCHEDULE.pick(SLOT, week, flags), expected, "autumn window %s" % week)
	reads["36"] = [{"event_id": "ep4_envelope"}]
	_expect(SCHEDULE.pick(SLOT, 37, flags), "", "never return the envelope twice")
	reads.clear()
	reads["17"] = [{"event_id": "ep4_bus"}]
	flags.erase("ep4_wait")
	_expect(SCHEDULE.pick(SLOT, 21, flags), "", "no dinner memory on a walk")
	flags.daeun_supportive = true
	_expect(SCHEDULE.pick(SLOT, 20, flags), "", "dinner memory too soon")
	_expect(SCHEDULE.pick(SLOT, 21, flags), "callback_daeun_supportive_warmth", "dinner memory")
	var envelope: Dictionary = DataRegistry.find_event("ep4_envelope")
	_expect(SHOP.caption(envelope, -1, 0, 36), envelope.store_lines.caption, "September Friday")
	for week in [37, 40]:
		if SHOP.caption(envelope, -1, 0, week) == envelope.store_lines.caption:
			errors.append("late envelope still says September")
	var article: Dictionary = DataRegistry.find_event(SHOP.MEMORY)
	for flag in ["ep4_spoke", "ep4_water"]:
		var recall := SHOP.remember(article, {flag: true})
		if not "37" in recall.description or recall.choices[0].effects != article.choices[0].effects:
			errors.append("witness recall or reward missing for " + flag)
	if "37" in article.description or SHOP.remember(article, {"daeun_first_kind": true}) != article:
		errors.append("old save acquired the incident report")
	GameState.flags = previous_flags


func _check_first_year_reunion() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const TALK := "arc_hyunsu_night_talk"
	var slot := "first_year_reunion"
	var rows: Array = SCHEDULE.TABLE.data.slots[slot].duplicate(true)
	rows.reverse()
	var hyunsu := {"event_id": "arc_intro_04_hyunsu"}
	var daeun := {"event_id": "arc_daeun_01_meet"}
	var jiyeon := {"event_id": "arc_jiyeon_01_crash"}
	var flags := {"arc_intro_hyunsu_seen": true, "arc_daeun_met": true, "arc_jiyeon_crash_seen": true}
	var reads := {}
	GameState.flags = flags
	GameState.turn = 19
	GameState.housing = "gosiwon"
	GameState.event_log = [{"event_id": hyunsu.event_id, "turn": 20}]
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	_expect(SCHEDULE.pick(slot, 24, flags), "", "the log cannot replace a missing weekly record")
	# The preview week, not the live turn or the date in a log entry, sets the window.
	for week in range(3, 30):
		for delay in range(1, 6):
			var first := week - delay
			var in_range := first >= 1 and week <= 28 and delay >= 2 and delay <= 4
			for meeting in [hyunsu, daeun, jiyeon]:
				reads.clear()
				reads[str(first)] = [meeting]
				var expected := ""
				if in_range:
					if meeting == hyunsu and week >= mini(12, first + 4):
						expected = TALK
					if meeting == daeun and delay == 4:
						expected = FILM.DAEUN
					if meeting == jiyeon and week >= mini(24, first + 4):
						expected = FILM.STOP
				_expect(SCHEDULE.select(rows, week, flags), expected,
						"%s first met %d, preview %d" % [meeting.event_id, first, week])
	reads.clear()
	reads["22"] = [hyunsu]
	reads["20"] = [jiyeon, daeun, jiyeon]
	var before := flags.duplicate(true)
	_expect(SCHEDULE.pick(slot, 24, flags), FILM.STOP, "oldest week, then first record")
	_expect(SCHEDULE.select(rows, 24, flags), FILM.STOP, "table order cannot reorder meetings")
	if before != flags:
		errors.append("looking up a reunion rewrote the history")
	reads["20"] = [daeun, jiyeon]
	_expect(SCHEDULE.pick(slot, 24, flags), FILM.DAEUN, "reversed records")
	flags.year_one_passed_invitations = {FILM.DAEUN: true}
	_expect(SCHEDULE.pick(slot, 24, flags), FILM.STOP, "skip declined invitation")
	flags.erase("year_one_passed_invitations")
	reads["21"] = [{"event_id": FILM.DAEUN}]
	_expect(SCHEDULE.pick(slot, 24, flags), FILM.STOP, "skip completed shop visit")
	reads["21"].append({"event_id": FILM.JIYEON})
	_expect(SCHEDULE.pick(slot, 24, flags), TALK, "skip the stop after a later meeting")
	GameState.housing = "oneroom"
	_expect(SCHEDULE.pick(slot, 24, flags), "", "no gosiwon conversation after moving out")
	GameState.housing = "gosiwon"
	flags.arc_hyunsu_night_seen = true
	_expect(SCHEDULE.pick(slot, 24, flags), "", "no repeated conversation")
	flags.erase("arc_hyunsu_night_seen")
	flags[FLOW.STATE_KEY].profile = ""
	_expect(SCHEDULE.pick(slot, 24, flags), "", "stale receipts outside a full run")


func _check_first_year_choices() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	var slot := "first_year_choices"
	var reads := {}
	var flags := {}
	GameState.turn = 34
	GameState.housing = "gosiwon"
	GameState.current_job = {}
	GameState.event_log = []
	GameState.inventory = []
	GameState.cast = {}
	GameState.story_facts = {}
	GameState.flags = flags
	var required := int(GameState.next_housing_quote().required_cash)
	GameState.money = required
	_expect(SCHEDULE.pick(slot, 35, flags), "", "no invitation in a legacy run")
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	var rows: Array = SCHEDULE.TABLE.data.slots[slot].duplicate(true)
	rows.reverse()
	for week in range(1, 49):
		var expected := FILM.ROOM_VIEWING if week >= 25 and week <= 43 else ""
		if week == 35:
			expected = FILM.REENTRY
		_expect(SCHEDULE.select(rows, week, flags), expected, "open week %d" % week)
		reads[str(week)] = [{"event_id": "arc_four_months_in"}]
		GameState.cast = {}
		_expect(SCHEDULE.pick(slot, week, flags), "", "occupied week %d" % week)
		if not GameState.cast.is_empty():
			errors.append("occupied week initialized an invitation contact")
		reads.clear()
	reads["34"] = [{"event_id": "arc_four_months_in"}]
	_expect(SCHEDULE.pick(slot, 35, flags), FILM.REENTRY, "preview checks the requested week")
	_expect(SCHEDULE.pick(slot, 36, flags), FILM.ROOM_VIEWING, "room still available after contact")
	reads.clear()
	GameState.money = required - 1
	_expect(SCHEDULE.pick(slot, 33, flags), "", "one won short of moving")
	GameState.money = required
	for key in ["arc_daeun_wedding_day_seen", "arc_jiyeon_wedding_gap_seen", "arc_y1_room_viewing_seen"]:
		flags[key] = true
		_expect(SCHEDULE.pick(slot, 33, flags), "", key)
		flags.erase(key)
	GameState.housing = "oneroom"
	GameState.money = int(GameState.next_housing_quote().required_cash)
	_expect(SCHEDULE.pick(slot, 33, flags), "", "no second viewing after moving")
	for job in ["job_11", "job_13"]:
		GameState.current_job = {"id": job}
		_expect(SCHEDULE.pick(slot, 45, flags), "", "no employer for " + job)
	GameState.current_job = {"id": "job_03"}
	_expect(SCHEDULE.pick(slot, 45, flags), FILM.DOOR, "contract offer")
	GameState.current_job = {}
	flags.jaehyuk_office_invited = true
	_expect(SCHEDULE.pick(slot, 45, flags), FILM.DOOR, "office invitation")
	flags.erase("jaehyuk_office_invited")
	reads["22"] = [{"event_id": "arc_sangchul_01_meet"}]
	_expect(SCHEDULE.pick(slot, 45, flags), FILM.DOOR, "old meeting receipt")
	reads["45"] = [{"event_id": "arc_y1_sangchul_open_door"}]
	_expect(SCHEDULE.pick(slot, 45, flags), "", "already answered the invitation")


func _check_first_line() -> void:
	const SLOT := "first_year_returns"
	const REFUSED := "callback_refused_first_line_year_end"
	const RETURNED := "callback_escaped_dirty_money_echo"
	const HANDED := "callback_crossed_line_early_echo"
	var decline := {"event_id": "arc_temptation_01", "choice_index": 0}
	var accept := {"event_id": "arc_temptation_01", "choice_index": 1}
	var refund := {"event_id": "arc_temptation_fallout", "choice_index": 0}
	var hand_over := {"event_id": "arc_temptation_fallout", "choice_index": 1}
	var reads := {"4": [decline, accept]}
	var flags := {}
	GameState.flags = flags
	GameState.event_log = []
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	var before := flags.duplicate(true)
	for week in range(1, 241):
		GameState.turn = week
		var held := REFUSED if week >= 8 and week < 47 else ""
		_expect(SCHEDULE.reserved(SLOT, week, flags), held, "refusal reservation %d" % week)
		_expect(SCHEDULE.pick(SLOT, week, flags), REFUSED if week == 47 else "", "refusal %d" % week)
	if before != flags:
		errors.append("reserving a callback rewrote the decision")
	GameState.turn = 46
	_expect(SCHEDULE.pick(SLOT, 47, flags), "", "a reservation cannot bypass the live min_turn")
	reads["4"] = [accept, decline]
	_expect(SCHEDULE.reserved(SLOT, 46, flags), "", "no aftermath yet")
	reads["8"] = [refund, hand_over]
	_expect(SCHEDULE.reserved(SLOT, 46, flags), RETURNED, "first matching choice in the week")
	GameState.turn = 47
	_expect(SCHEDULE.pick(SLOT, 47, flags), "", "missing live condition")
	flags.escaped_dirty_money = true
	reads["41"] = [{"event_id": HANDED}]
	_expect(SCHEDULE.pick(SLOT, 47, flags), RETURNED, "a different callback does not spend this one")
	reads["7"] = [refund]
	reads["8"] = [hand_over]
	flags.crossed_line_early = true
	_expect(SCHEDULE.pick(SLOT, 47, flags), "", "already seen earlier")
	reads.erase("41")
	_expect(SCHEDULE.pick(SLOT, 47, flags), HANDED, "last recorded response")
	reads["47"] = [{"event_id": HANDED}]
	GameState.turn = 46
	_expect(SCHEDULE.reserved(SLOT, 46, flags), HANDED, "future receipt cannot cancel the reservation")
	GameState.turn = 47
	_expect(SCHEDULE.pick(SLOT, 47, flags), "", "already seen this week")
	reads.erase("47")
	reads.erase("4")
	_expect(SCHEDULE.pick(SLOT, 47, flags), "", "aftermath without an offer")
	reads["4"] = [decline]
	reads["5"] = [accept]
	_expect(SCHEDULE.pick(SLOT, 47, flags), HANDED, "later acceptance supersedes the refusal")
	flags[FLOW.STATE_KEY].profile = ""
	_expect(SCHEDULE.reserved(SLOT, 46, flags), "", "no reservation outside a full run")
	_expect(SCHEDULE.pick(SLOT, 47, flags), "", "no callback outside a full run")


# The same weekly slot now has reversible prompts before the old decision.
func _check_barracks_reunion() -> void:
	const N := preload("res://systems/BarracksReunion.gd")
	const FILM := preload("res://systems/YearOneFilm.gd")
	var before := [GameState.turn, GameState.event_log, GameState.cast, GameState.flags, LocaleManager.language]
	GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}}
	for lang in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(lang)
		for key in N.WORDS.data:
			var text := N.line(key)
			var ko: String = N.WORDS.data[key].ko
			if text.is_empty() or text.count("{name}") != ko.count("{name}") or text.count("\n\n") != ko.count("\n\n"):
				errors.append("Different reunion paragraph or name count " + key + " " + lang)
		var original: Dictionary = DataRegistry.find_event(N.FIRST)
		var snapshot := original.duplicate(true)
		GameState.cast = {}
		GameState.turn = 19
		GameState.event_log = []
		if N.resolve(original, {}, false) != snapshot:
			errors.append("Replaced a legacy W19 meeting")
		GameState.turn = 50
		if N.resolve(original, {"event_id": N.FIRST}, false) != snapshot or N.resolve(original, {}, true) != snapshot:
			errors.append("Replaced an old reunion in progress")
		if not N.resolve(original, {}, false).description.begins_with(N.line("ring")):
			errors.append("Missing call for save without the midnight conversation")
		var previous := {"turn": 48, "event_id": FILM.FIRST_CLOSE, "choice_index": 1, "december_call": true}
		for mask in range(32):
			GameState.event_log = [previous]
			GameState.cast = {}
			var path := ""
			var final: Dictionary
			for step in range(N.LAST + 1):
				var event := N.resolve(original, {"event_id": N.FIRST, "reunion_replies": path}, false)
				if event.description.split("\n\n").size() != event.paragraph_backgrounds.size() or event != N.resolve(original, event, false):
					errors.append("Reunion restore lost its place " + lang + path)
				var choice: Dictionary = event.choices[(mask >> step) & 1]
				if step < N.LAST:
					if not choice.get("scene_prompt", false) or GameState.apply_choice(event, choice):
						errors.append("Early reply committed a week")
					if step == 0 and not event.description.begins_with(N.line("midnight")):
						errors.append("Midnight call restarted")
					if step == 3 and (event.choices[0].text == N.line("unsaid")) != (path[2] == "1"):
						errors.append("Family disclosure was assumed")
					path += str((mask >> step) & 1)
				else:
					final = event
					if N.PRINT not in event.paragraph_backgrounds or not N.line("reply" + path[1]) in event.description:
						errors.append("Lost photo or call response " + lang)
					if choice.effects != snapshot.choices[0].effects or choice.give_items != ["artifact_jaehyuk_photo"] \
							or choice.cast_effects.jaehyuk.affinity != 12 or "kept_distance" in choice.cast_effects.jaehyuk.flags:
						errors.append("Nickname cost the friendship " + lang)
					GameState.apply_cast_effect("jaehyuk", choice.cast_effects.jaehyuk)
			GameState.event_log.append({"event_id": N.FIRST, "turn": 50, "reunion_replies": path, "choice_index": mask >> N.LAST})
			if N.resolve(original, {}, true) != final or GameState.apply_choice(final, final.choices[0]):
				errors.append("Reopened the first train settlement")
			const AFTER := preload("res://systems/AfterChoice.gd")
			var nickname := mask >> N.LAST
			for answer in [0, 1]:
				GameState.flags.erase(AFTER.BOOK)
				var evening := AFTER.scene(50)
				if evening.get("bg") != N.HOME or evening.get("source_pick") != nickname \
						or not str(evening.get("text")).begins_with(N.line("call" + str(nickname))) \
						or AFTER.commit(50, "cup", answer) != N.line("bus" + str(answer)) \
						or not AFTER.scene(50).is_empty():
					errors.append("Replayed the old bus stop after the first train " + lang)
					continue
				GameState.turn = 103
				var call := AFTER.scene(103)
				if not str(call.get("text")).begins_with(N.line("caller" + str(nickname))) \
						or N.line("echo" + str(answer)) not in str(call.get("text")):
					errors.append("Lost caller ID or the discharge memory " + lang)
				GameState.turn = 50
			GameState.flags.erase(AFTER.BOOK)
			if not FILM.photo_due(55):
				errors.append("Lost the invitation after a nickname")
			var reply := N.resolve(DataRegistry.find_event(N.PHOTO), {}, false)
			if N.line("rice" if path[1] == "0" else "holiday") not in reply.description:
				errors.append("Wrong follow-up after the call")
			for id in N.FOLLOW:
				var old: Dictionary = DataRegistry.find_event(id)
				var new := N.resolve(old, {}, false)
				if id == N.GHOST:
					if new.choices[2].result_text != N.line("search") or new.choices[2].requires_item != "artifact_jaehyuk_photo":
						errors.append("Photo decision lost the station")
				elif id == N.RECOVERY:
					if new.description_if_known.jaehyuk_night_was_real != N.line("note_keep") \
							or new.description_if_known.deleted_jaehyuk_photo != N.line("note_delete"):
						errors.append("Wrong page in the loss notebook")
				elif id == N.ECHO:
					if N.line("echo") not in new.description or N.line("echo") not in new.description_if_known.arc_jaehyuk_aftermath_seen:
						errors.append("Recalled a former confession")
				elif new.description == old.description:
					errors.append("Old text on " + id)
				if new.choices.size() != old.choices.size():
					errors.append("Lost continuation " + id)
				for i in range(old.choices.size()):
					for field in ["effects", "flags", "cast_effects", "give_items", "follow_up_event"]:
						if new.choices[i].get(field) != old.choices[i].get(field):
							errors.append("Changed continuation " + id + "/" + field)
		_check_station_memory(lang)
		if original != snapshot:
			errors.append("Reunion changed the catalog")
	GameState.turn = before[0]
	GameState.event_log = before[1]
	GameState.cast = before[2]
	GameState.flags = before[3]
	LocaleManager.set_language(before[4])



func _check_reunion_photo_inventory() -> void:
	# Last test in the isolated QA profile. Commit both versions of the scene.
	const N := preload("res://systems/BarracksReunion.gd")
	const PHOTO := "artifact_jaehyuk_photo"
	for first_train in [false, true]:
		for pick in [0, 1]:
			GameState.turn = 116
			GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}}
			GameState.event_log = []
			GameState.cast = {}
			GameState.inventory = [{"id": PHOTO, "quantity": 1}, {"id": "other", "quantity": 1}]
			if first_train:
				GameState.apply_cast_effect("jaehyuk", {"flags": ["first_train"]})
			var event := N.resolve(DataRegistry.find_event(N.DARK), {}, false)
			if N.recorded() != first_train or not GameState.has_item(PHOTO) \
					or not GameState.apply_choice(event, event.choices[pick]) \
					or GameState.has_item(PHOTO) != (pick == 0) or not GameState.has_item("other"):
				errors.append("Reunion inventory mismatch %s/%d" % [first_train, pick])


func _check_station_memory(lang: String) -> void:
	const N := preload("res://systems/BarracksReunion.gd")
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	var old := [GameState.flags, GameState.event_log, GameState.turn]
	var photo := {"id":"artifact_jaehyuk_photo"}
	if DataRegistry.get_inventory_display_name(photo, "") != N.line("print_title") \
			or DataRegistry.get_inventory_display_name({"id":42}, "original") != "original" \
			or DataRegistry.get_inventory_display_name({"id":photo.id,"name":"personal"}, "personal") != "personal":
		errors.append("First train inventory name " + lang)
	for choice in [0, 1]:
		GameState.turn = 230
		GameState.event_log = [{"event_id":N.DARK,"turn":116,"choice_index":choice}]
		GameState.flags = {}
		if YEAR._jaehyuk_loss() != N.line("jhKept" if choice == 0 else "jhDeleted"):
			errors.append("Lost the station decision " + lang)
		for recovery in [0, 1]:
			GameState.event_log.append({"event_id":N.RECOVERY,"turn":124,"choice_index":recovery})
			var line := YEAR._jaehyuk_loss()
			if choice == 0 and line != N.line("jhPhotoNote" if recovery == 0 else "jhPhotoAlarm"):
				errors.append("Lost the station recovery " + lang)
			if choice == 1 and line in [N.line("jhPhotoNote"), N.line("jhPhotoAlarm"), N.line("jhKept")]:
				errors.append("Resurrected a deleted picture " + lang)
			GameState.event_log.pop_back()
	GameState.flags = old[0]
	GameState.event_log = old[1]
	GameState.turn = old[2]


func _check_first_locker() -> void:
	const L := preload("res://systems/FirstLocker.gd")
	const FILM := preload("res://systems/YearOneFilm.gd")
	var story: Control = preload("res://scenes/StoryMode.gd").new()
	var previous: Array = [GameState.turn, GameState.event_log, GameState.money, GameState.flags]
	GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}}
	var language := LocaleManager.language
	for balance in [-1, 0, 1, 649999, 650000, 650001, 1499999, 1500000, 1500001, 2000000, 2150000, 2650000, 7500000]:
		var paid := []
		for item in L.amounts(balance, 650000):
			if item.amount in paid or item.amount < 0 or item.amount > clampi(balance, 0, L.LIMIT):
				errors.append("Impossible locker refund at %d" % balance)
			paid.append(item.amount)
		if not clampi(balance, 0, L.LIMIT) in paid or (balance > 650000 and not mini(balance - 650000, L.LIMIT) in paid):
			errors.append("Missing full or rent-reserved refund at %d" % balance)
	for locale in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(locale)
		GameState.turn = 4
		GameState.event_log = []
		var offer: Dictionary = DataRegistry.find_event(L.OFFER)
		var snapshot := offer.duplicate(true)
		var question := L.resolve(offer, {}, false)
		if L.resolve(offer, {"event_id": L.OFFER}, false) != snapshot or L.resolve(offer, {}, true) != snapshot:
			errors.append("Old January save acquired a new question " + locale)
		var room := L.next_step(question, 0)
		var silent := L.next_step(question, 1)
		var station := L.next_step(silent, 1)
		if room.description == silent.description or station.background != L.LOCKERS or station.choices[1].effects.money != 2000000:
			errors.append("The last station decision was moved to the phone " + locale)
		for scene in [question, room, silent, station]:
			if scene != L.resolve(offer, scene, false) or offer != snapshot:
				errors.append("January choice did not restore " + locale)
		for scene in [question, room, station]:
			story.set("_current", scene)
			var data: Dictionary = story.call("_with_minjun_thought", {"source_indices": [0], "pages": ["..."]})
			if data.has("thought_source") != (scene.locker_step == "message"):
				errors.append("Repeated rent calculation " + locale)
		story.set("_dialogue_log_event_serial", 7)
		story.set("_showing_choices", true)
		story.set("_dialogue_log_entries", [
			{"kind": "choice", "seq": 1, "event_id": L.OFFER, "event_serial": 7},
			{"kind": "prose", "seq": 2, "event_id": L.OFFER, "event_serial": 7},
			{"kind": "choice", "seq": 3, "event_id": L.OFFER, "event_serial": 7},
			{"kind": "result", "seq": 4, "event_id": L.OFFER, "event_serial": 7},
		])
		var visible: Array = story.call("_dialogue_log_display_entries")
		if visible.size() != 3 or visible.back().kind != "choice":
			errors.append("Hidden previous reply or leaked result " + locale)
		for stop in ["room", "station"]:
			GameState.event_log = [{"event_id": L.OFFER, "turn": 4, "choice_index": 0, "locker_step": stop}]
			var call: Dictionary = DataRegistry.find_event(FILM.DECEMBER_CALLBACKS.refused).duplicate(true)
			FILM._december_conversation(call, "refused")
			if (FILM.line("dec_pen") in call.description) != (stop == "station"):
				errors.append("December remembered an unseen witness " + locale)
			var alone := FILM.locker_record(DataRegistry.find_event("arc_year1_close_father_passed"))
			if (L.line("six") in alone.description_if_known.kept_clean_hands) != (stop == "station"):
				errors.append("Wrong shift in the solo notebook " + locale)
		GameState.turn = 8
		GameState.event_log = []
		GameState.money = 2572300
		var raw: Dictionary = DataRegistry.find_event(L.BANK)
		var bank := L.resolve(raw, {}, false)
		var form := L.next_step(bank, 0)
		if L.next_step(form, form.choices.size() - 1) != bank or L.resolve(raw, form, false) != form:
			errors.append("Refund preview/back changed the decision " + locale)
		if L.resolve(raw, {"event_id": L.BANK}, false) != raw or L.resolve(raw, {}, true) != raw:
			errors.append("Old February save was re-priced " + locale)
		for cash in [0, 423000, 2572300]:
			GameState.money = cash
			form = L.next_step(bank, 0)
			for i in range(form.choices.size() - 1):
				var signed_event := L.next_step(form, i)
				var payment := int(form.choices[i].locker_amount)
				var choice: Dictionary = signed_event.choices[0]
				if choice.effects.money != -payment or choice.flags != raw.choices[0].flags \
						or choice.deferred_follow_up != L.TRACE or choice.deferred_delay != 16:
					errors.append("Refund changed the June link " + locale)
				GameState.event_log = [{"event_id": L.BANK, "turn": 8, "choice_index": 0,
					"locker_step": "signed", "locker_label": signed_event.locker_label, "choice_cash": -payment}]
				GameState.money = cash - payment
				if L.returned() != payment or L.resolve(raw, {}, true).choices[0] != choice:
					errors.append("February refund depended on today's balance " + locale)
				var call: Dictionary = DataRegistry.find_event(FILM.DECEMBER_CALLBACKS.returned).duplicate(true)
				FILM._december_conversation(call, "returned")
				var book := {}
				book.choices = [{}, {}, {}]
				FILM._december_notebook(book, "returned", 0)
				var june := L.resolve(DataRegistry.find_event(L.TRACE), {}, false)
				if payment > 0 and payment != L.ORIGINAL:
					var alone := FILM.locker_record(DataRegistry.find_event("arc_year1_close_father_passed"))
					for passage in [june.choices[0].result_text, call.description, book.description, alone.description_if_known.escaped_dirty_money]:
						if L.won(payment) not in passage:
							errors.append("Wrong remembered payment " + locale + " " + str(payment))
				if payment == 0 and (L.line("date") not in book.description or L.line("no_cash") not in call.choices[0].result_text):
					errors.append("Empty balance was called a refund " + locale)
				GameState.event_log = []
				GameState.money = cash
	story.free()
	GameState.turn = previous[0]
	GameState.event_log = previous[1]
	GameState.money = previous[2]
	GameState.flags = previous[3]
	LocaleManager.set_language(language)


# Old saves at the same choice index contain a different conversation.
# Neither an account flag nor last run's gallery can supply this year's call.
func _check_december_call() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	var story: Control = preload("res://scenes/StoryMode.gd").new()
	var language := LocaleManager.language
	var previous: Array = [GameState.turn, GameState.flags, GameState.event_log]
	for locale in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(locale)
		for route in FILM.DECEMBER_CALLBACKS:
			GameState.turn = 47
			var reads := {"4": [{"event_id":"arc_temptation_01", "choice_index":0 if route == "refused" else 1}]}
			if route != "refused":
				reads["8"] = [{"event_id":"arc_temptation_fallout", "choice_index":0 if route == "returned" else 1}]
			GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}}
			GameState.event_log = []
			var id: String = FILM.DECEMBER_CALLBACKS[route]
			var raw: Dictionary = DataRegistry.find_event(id)
			var old: Dictionary = raw.duplicate(true)
			var call: Dictionary = story.call("_spoken_event", raw, false)
			var label := "%s/%s" % [locale, route]
			if not call.get("december_call", false) or not call.description.begins_with(FILM.line("dec_" + route)):
				errors.append("Wrong January memory " + label)
				continue
			var greeting: String = story.call("_fmt", call.description)
			if not LocaleManager.localize_player_name("김민준") in greeting or "{name}" in greeting:
				errors.append("Missing formal greeting " + label)
			if LocaleManager.format_story_player_name(call.description, "Robin") != call.description.replace("{name}", "Robin"):
				errors.append("Custom greeting " + label)
			if (FILM.line("dec_pen") in call.description) != (route != "refused") or call.choices[0].has("result_background"):
				errors.append("Unwitnessed police visit " + label)
			if route != "refused":
				var places: Array = call.get("paragraph_backgrounds", [])
				var counter := "police_evidence_reception"
				if places != ["current_housing", "current_housing", counter, counter, counter, counter, "current_housing"] or not call.description.split("\n\n")[6] in FILM.line("dec_pen"):
					errors.append("Wrong statement or home location " + label)
			story.set("_read_only_replay", true)
			if story.call("_spoken_event", raw, false) != old:
				errors.append("Gallery borrowed a live call " + label)
			story.set("_read_only_replay", false)
			story.set("_pending_restore_context", {"event_id":id, "phase":"choices"})
			if story.call("_spoken_event", raw, false) != old:
				errors.append("Old decision replaced " + label)
			story.set("_pending_restore_context", {})
			GameState.flags.father_passed = true
			if story.call("_spoken_event", raw, false).get("december_call", false):
				errors.append("Call after death " + label)
			GameState.flags.erase("father_passed")
			var close: Dictionary = DataRegistry.find_event(FILM.FIRST_CLOSE)
			for index in range(call.choices.size()):
				GameState.turn = 47
				GameState.event_log = [{"turn":47, "event_id":id, "choice_index":index}]
				if story.call("_spoken_event", raw, true) != old:
					errors.append("Old result replaced " + label)
				GameState.turn = 48
				if story.call("_spoken_event", close, false) != close:
					errors.append("Old receipt invented a phone call " + label)
				GameState.event_log[0].december_call = true
				GameState.turn = 47
				if story.call("_spoken_event", raw, true) != call:
					errors.append("Call changed on restore " + label)
				GameState.turn = 48
				var night: Dictionary = story.call("_spoken_event", close, false)
				var memory: String = [("dec_heard" if route=="refused" else "dec_hanger"), "dec_unsaid", "dec_laugh"][index]
				if not FILM.line(memory) in night.description or not "{notebook_motive}" in night.description or not "{assets}" in night.description:
					errors.append("Missing December memory " + label)
				for i in range(3):
					if not night.choices[i].result_text.ends_with(FILM.line("dec_midnight")) or night.choices[i].get("flags") != close.choices[i].get("flags"):
						errors.append("Closing choice " + label)
				if night.get("description_memory_if_known") != close.get("description_memory_if_known"):
					errors.append("Lost a June receipt " + label)
			if raw != old:
				errors.append("Changed registry data " + id)
			GameState.turn = 50
			var reunion: Dictionary = DataRegistry.find_event(FILM.REUNION)
			# An existing save at the old message keeps its exact route variant,
			# including the December-specific replacement when the phone rang.
			story.set("_pending_restore_context", {"event_id": FILM.REUNION, "december_call": true})
			if story.call("_spoken_event", reunion, false) != reunion:
				errors.append("Missed midnight call became a memory " + label)
			GameState.event_log.append({"turn":48, "event_id":FILM.FIRST_CLOSE, "choice_index":1, "december_call":true})
			var reply: Dictionary = story.call("_spoken_event", reunion, false)
			for variant in ["description", "description_orthodox", "description_unorthodox"]:
				if not str(reply.get(variant, "")).begins_with(FILM.line("dec_reunion")):
					errors.append("Unidentified midnight caller " + label)
				var given := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
				if given in str(reply.get(variant, "")):
					errors.append("Hardcoded player name " + label)
			story.set("_pending_restore_context", {})
			const NIGHT := preload("res://systems/BarracksReunion.gd")
			var fresh: Dictionary = story.call("_spoken_event", reunion, false)
			if fresh.description != NIGHT.line("midnight") + "\n\n" + NIGHT.line("uniform") \
					or fresh.has("description_orthodox") or fresh.has("description_unorthodox"):
				errors.append("The new reunion lost the midnight call " + label)
			GameState.turn = 48
			var late: Dictionary = story.call("_spoken_event", DataRegistry.find_event(FILM.CALL), false)
			if late.get("description") != FILM.line("dec_hyunsu"):
				errors.append("Hyunsu rewound the clock after midnight " + label)
	story.free()
	GameState.turn = previous[0]
	GameState.flags = previous[1]
	GameState.event_log = previous[2]
	LocaleManager.set_language(language)


func _check_race_return() -> void:
	const SLOT := "first_year_returns"
	const BOARD := "race_number_three"
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	var visits := {}
	var reads := {}
	var flags := {"free_gamble_visits": {"weeks": visits}}
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	GameState.flags = flags
	GameState.turn = 40
	GameState.event_log = [{"event_id": "race_first_visit", "turn": 38}]
	visits["38"] = {"racetrack": {"closed": 1}}
	for week in range(1, 241):
		var expected := BOARD if week in [41, 42, 43, 44, 46] else ""
		_expect(SCHEDULE.select(rows, week, flags), expected, "log-only racetrack return %d" % week)
	reads["38"] = [{"event_id": "race_first_visit", "turn": 39}]
	_expect(SCHEDULE.pick(SLOT, 41, flags), "", "weekly receipt beats an older log entry")
	visits["39"] = {"racetrack": {"closed": 1}}
	_expect(SCHEDULE.pick(SLOT, 41, flags), "", "only two weeks since first visit")
	_expect(SCHEDULE.pick(SLOT, 42, flags), BOARD, "three weeks since first visit")
	visits["39"].racetrack.closed = 0
	visits["40"] = {"holdem": {"closed": 1}}
	visits["42"] = {"racetrack": {"closed": 1}}
	_expect(SCHEDULE.pick(SLOT, 42, flags), "", "earlier, open, other venue and same-week visits")
	_expect(SCHEDULE.pick(SLOT, 43, flags), BOARD, "closed on a previous week")
	reads["43"] = [{"event_id": "arc_four_months_in"}]
	_expect(SCHEDULE.pick(SLOT, 43, flags), "", "occupied week")
	reads["43"] = [{"event_id": BOARD}]
	_expect(SCHEDULE.pick(SLOT, 46, flags), "", "do not repeat the form board")
	reads.clear()
	GameState.event_log = []
	_expect(SCHEDULE.pick(SLOT, 46, flags), "", "closed visit without a first encounter")


func _check_hanbit_recruitment() -> void:
	const SLOT := "hanbit_recruitment"
	const INTERVIEW := HANBIT.INTERVIEW
	const OFFER := HANBIT.OFFER
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	var flags := {HANBIT.RECEIPT[HANBIT.APPLICATION]: true}
	GameState.flags = flags
	GameState.current_job = {"id": "job_03"}
	_expect(SCHEDULE.pick(SLOT, 5, flags), "", "story director needs a full run")
	_expect(HANBIT.scheduled_event(5, flags), INTERVIEW, "demo retains legacy appointment")
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	_expect(SCHEDULE.pick(SLOT, 17, flags), "", "legacy applicant has not interviewed")
	_expect(SCHEDULE.pick(SLOT, 5, flags), INTERVIEW, "legacy applicant keeps the original date")
	HANBIT.completed(INTERVIEW, 5, flags, 1)
	_expect(SCHEDULE.pick(SLOT, 5, flags), "", "suppress completed interview")
	_expect(HANBIT.scheduled_event(5, flags), INTERVIEW, "raw date survives a read receipt")
	_expect(SCHEDULE.pick(SLOT, 17, flags), OFFER, "legacy reply")
	HANBIT.completed(OFFER, 17, flags, 1)
	_expect(SCHEDULE.pick(SLOT, 17, flags), "", "suppress completed legacy reply")
	flags[HANBIT.PREP] = {}
	flags.erase(HANBIT.RECEIPT[OFFER])
	_expect(SCHEDULE.pick(SLOT, 17, flags), "", "empty preparation still selects the new calendar")
	GameState.current_job = {}
	for dates in [[13, 17, 18, 25], [29, 33, 38, 41]]:
		var meeting: int = dates[2]
		var reply: int = dates[3]
		var work := {"submitted": dates[0]}
		flags = {HANBIT.PREP: work, FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}}
		GameState.flags = flags
		_expect(HANBIT.opportunity(dates[1], flags), "practice", "application unlocks practice")
		_expect(SCHEDULE.pick(SLOT, meeting, flags), "", "missing practice")
		work.practiced = str(dates[1])
		_expect(SCHEDULE.pick(SLOT, meeting, flags), "", "text is not a saved week")
		work.practiced = float(dates[1])
		for week in range(1, 49):
			_expect(SCHEDULE.select(rows, week, flags), INTERVIEW if week == meeting else "", "scheduled interview %d" % week)
		for job in ["job_01", "job_02", "job_03"]:
			GameState.current_job = {"id": job}
			_expect(SCHEDULE.pick(SLOT, meeting, flags), "" if job == "job_03" else INTERVIEW, "applicant " + job)
		GameState.current_job = {}
		flags.startup_founded = true
		_expect(SCHEDULE.pick(SLOT, meeting, flags), "", "founder does not interview")
		flags.erase("startup_founded")
		HANBIT.completed(INTERVIEW, meeting, flags, 0)
		_expect(SCHEDULE.pick(SLOT, meeting, flags), "", "interview receipt")
		for week in range(1, 49):
			_expect(SCHEDULE.select(rows, week, flags), OFFER if week == reply else "", "scheduled reply %d" % week)
		var declined := flags.duplicate(true)
		HANBIT.completed(OFFER, reply, declined, 1)
		var refusal := [{"event_id": OFFER, "choice_index": 1}]
		if HANBIT.allows_rescue(declined, {"read_receipts": {str(reply - 1): refusal}}) \
				or not HANBIT.allows_rescue(declined, {"read_receipts": {str(reply): refusal}}):
			errors.append("rescue requires refusal on week %d" % reply)
		GameState.current_job = {"id": "job_03"}
		_expect(SCHEDULE.pick(SLOT, reply, flags), "", "already employed")
		HANBIT.completed(OFFER, reply, flags, 0)
		if work.get("started", 0) != reply or not flags.get(HANBIT.RECEIPT[OFFER], false):
			errors.append("acceptance after job change lost the start date")
		GameState.current_job = {}
		_expect(SCHEDULE.pick(SLOT, reply, flags), "", "accepted offer is not repeated")


func _check_spring_meetings() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const SPRING := "spring_meetings"
	const CRASH := "arc_jiyeon_01_crash"
	var flags := {}
	var reads := {}
	var rows: Array = SCHEDULE.TABLE.data.slots[SPRING].duplicate(true)
	rows.reverse()
	GameState.flags = flags
	GameState.event_log = []
	GameState.cast = {}
	GameState.turn = 49
	_expect(SCHEDULE.pick(SPRING, 50, flags), "", "legacy profile does not reserve spring")
	_expect(SCHEDULE.pick("jiyeon_recovery", 16, flags), "", "legacy accident too early")
	_expect(SCHEDULE.pick("jiyeon_recovery", 17, flags), CRASH, "legacy accident")
	_expect(SCHEDULE.pick("jaehyuk_recovery", 18, flags), "", "legacy reunion too early")
	_expect(SCHEDULE.pick("jaehyuk_recovery", 19, flags), FILM.REUNION, "legacy reunion")
	flags.arc_jiyeon_crash_seen = true
	_expect(SCHEDULE.pick("jiyeon_recovery", 49, flags), FILM.STOP, "legacy stop has no year-two hold")
	flags.clear()
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": reads}
	for week in range(1, 241):
		var expected := FILM.REUNION if week in [50, 51, 52] else ""
		if week >= 63 and week <= 73:
			expected = "arc_y2_twenty_signal"
		elif week >= 74 and week <= 80:
			expected = CRASH
		_expect(SCHEDULE.select(rows, week, flags), expected, "unmet at week %d" % week)
		_expect(SCHEDULE.pick("jaehyuk_recovery", week, flags),
				FILM.REUNION if week >= 50 else "", "catch up with Jaehyuk %d" % week)
	GameState.event_log = [{"event_id": FILM.DAEUN_FIRST, "turn": 48}]
	_expect(SCHEDULE.pick(SPRING, 52, flags), "", "another introduction four weeks ago")
	_expect(SCHEDULE.pick("jaehyuk_recovery", 52, flags), "", "recovery respects the spacing")
	_expect(SCHEDULE.pick("jaehyuk_recovery", 53, flags), FILM.REUNION, "five weeks apart")
	GameState.event_log = []
	reads["50"] = [{"event_id": FILM.REUNION, "turn": 50, "choice_index": 0}]
	_expect(SCHEDULE.pick(SPRING, 51, flags), "", "do not replay a recorded reunion")
	flags.arc_jaehyuk_reunion_seen = true
	for week in range(50, 58):
		if FILM.photo_due(week) != (week in [53, 54, 55, 56]):
			errors.append("photo fallback changed at %d" % week)
		_expect(SCHEDULE.pick(SPRING, week, flags), FILM.PHOTO if week in [55, 56] else "", "photo priority %d" % week)
	reads["50"][0].choice_index = 1
	_expect(SCHEDULE.pick(SPRING, 55, flags), "", "kept distance")
	reads.clear()
	GameState.event_log = [{"event_id": FILM.PHOTO, "turn": 55, "choice_index": 0}]
	_expect(SCHEDULE.pick(SPRING, 57, flags), FILM.OFFICE, "old log records sending the photo")
	reads["55"] = [{"event_id": FILM.PHOTO, "turn": 55, "choice_index": 1}]
	_expect(SCHEDULE.pick(SPRING, 57, flags), "", "did not send, despite old log")
	reads["55"][0].choice_index = 0
	reads["55"][0].turn = 48
	_expect(SCHEDULE.pick(SPRING, 57, flags), "", "last year's photo cannot open the office")
	reads["55"][0].turn = 55
	_expect(SCHEDULE.pick(SPRING, 57, flags), FILM.OFFICE, "office invitation after sending the photo")
	flags.year_one_passed_invitations = {FILM.OFFICE: true}
	_expect(SCHEDULE.pick(SPRING, 57, flags), "", "office declined")
	flags.erase("year_one_passed_invitations")
	reads["57"] = [{"event_id": "arc_father_medication", "turn": 57}]
	_expect(SCHEDULE.pick(SPRING, 57, flags), "", "another choice occupies the evening")
	reads["56"] = [{"event_id": FILM.OFFICE, "turn": 56}]
	reads.erase("57")
	_expect(SCHEDULE.pick(SPRING, 57, flags), "", "already visited")
	reads.clear()
	GameState.cast = {}
	GameState.event_log = []
	reads["63"] = [{"event_id": "arc_father_medication", "turn": 63}]
	_expect(SCHEDULE.pick(SPRING, 63, flags), "", "no introduction on a busy week")
	_expect(SCHEDULE.pick(SPRING, 64, flags), "arc_y2_twenty_signal", "first open evening after a busy week")
	GameState.cast = {}
	reads["63"][0].event_id = "arc_y2_twenty_signal"
	_expect(SCHEDULE.pick(SPRING, 64, flags), "", "crash already read")
	_expect(SCHEDULE.pick(SPRING, 74, flags), "", "new accident precludes legacy recovery")
	reads["63"][0].event_id = CRASH
	_expect(SCHEDULE.pick(SPRING, 74, flags), "", "old accident already read")
	_expect(SCHEDULE.pick(SPRING, 65, flags), "", "no new advance after the old accident")
	if GameState.cast.has("jiyeon"):
		errors.append("blocked preview initialized Jiyeon")
	reads.clear()
	GameState.cast.jiyeon = {"met": true}
	_expect(SCHEDULE.pick(SPRING, 63, flags), "", "old save already knows Jiyeon")
	flags.arc_jiyeon_crash_seen = true
	GameState.event_log = [{"event_id": CRASH, "turn": 61}]
	_expect(SCHEDULE.pick(SPRING, 63, flags), "", "only two weeks since the accident")
	_expect(SCHEDULE.pick(SPRING, 64, flags), FILM.STOP, "bus stop after three weeks")
	for week in [33, 34, 48, 49, 62, 63, 81]:
		_expect(SCHEDULE.pick("jiyeon_recovery", week, flags),
				FILM.STOP if week in [34, 48, 63, 81] else "", "stop recovery %d" % week)
	reads["66"] = [{"event_id": FILM.JIYEON, "turn": 66}]
	_expect(SCHEDULE.pick(SPRING, 67, flags), "", "second meeting supersedes bus stop")
	_expect(SCHEDULE.pick("jiyeon_recovery", 81, flags), "", "do not recover after second meeting")
	reads.clear()
	flags.twenty_repair_advance = true
	flags.twenty_inflated = true
	_expect(SCHEDULE.pick(SPRING, 64, flags), "", "no old accident follow-up on the repair route")
	_expect(SCHEDULE.pick("jiyeon_recovery", 81, flags), "", "no duplicate after the missed evening")
	_expect(SCHEDULE.pick("jiyeon_promises", 74, flags), "", "flag alone cannot schedule an encounter")
	reads["63"] = [{"event_id":"arc_y2_twenty_receipt","turn":63,"choice_index":1}]
	for t in [73,74,75]:
		_expect(SCHEDULE.pick("jiyeon_promises", t, flags), "arc_y2_twenty_bus" if t == 74 else "", "summer re-entry %d" % t)
	flags.twenty_closed = true
	_expect(SCHEDULE.pick("jiyeon_promises", 74, flags), "", "closed door stays shut")
	flags.erase("twenty_closed")
	flags.jiyeon_shared_phone = true
	flags.arc_jiyeon_store_seen = true
	flags.jiyeon_kept_cafe_appointment = true
	_expect(SCHEDULE.pick("jiyeon_promises", 66, flags), "", "the new receipt supersedes an old invitation")
	for week in [63,74]:
		reads[str(week)] = [{"event_id":"arc_y2_twenty_goodbye","turn":week,"choice_index":1}]
		_expect(SCHEDULE.pick("jiyeon_promises", week+1, flags), "arc_y1_jiyeon_last_table", "next Friday %d" % week)
		_expect(SCHEDULE.pick("jiyeon_promises", week+2, flags), "", "no second invitation")
		reads.clear()


func _check_scam_and_final_investment() -> void:
	const LOSS := "wealth_isolation"
	const ASSETS := "asset_milestones"
	const PUSH := "arc_late_game_push"
	const FIRST := "arc_almost_there"
	var ctx := {"father_passed": false}
	var original_route = GameState.player_route
	var original_money = GameState.money
	var original_cast = GameState.cast
	GameState.money += 2_799_999_999 - GameState.get_total_asset_value()
	var scammed := {"arc_jaehyuk_ghost_seen": true, "jaehyuk_scammed": true}
	_expect(SCHEDULE.pick(LOSS, 119, scammed, ctx), "arc_money_loneliness", "before scam reflection")
	for week in [120, 240]:
		_expect(SCHEDULE.pick(LOSS, week, scammed, ctx), "arc_after_scam", "loss before wealth")
	for key in scammed:
		var partial := scammed.duplicate()
		partial.erase(key)
		_expect(SCHEDULE.pick(LOSS, 120, partial, ctx), "arc_money_loneliness", "missing " + key)
	scammed.arc_after_scam_seen = true
	_expect(SCHEDULE.pick(LOSS, 120, scammed, {"father_passed": true}),
			"arc_money_loneliness_father_passed", "loss already read")

	var ready := {"arc_37_reckoning_seen": true, "arc_final_year_start_seen": true, "route_invest": true}
	GameState.cast = {}
	for route in ["none", "직장형", "창업형"]:
		GameState.player_route = route
		_expect(SCHEDULE.pick(ASSETS, 205, ready, ctx), FIRST, "old investment flag on " + route)
	GameState.player_route = GameState.CHAPTER5_CAUSAL_ROUTE.ENTRY_PLAYER_ROUTE
	for week in [204, 205, 215, 216]:
		_expect(SCHEDULE.pick(ASSETS, week, ready, ctx), PUSH if week in [205, 215] else FIRST,
				"investment review %d" % week)
	for key in ready:
		var missing := ready.duplicate()
		missing.erase(key)
		_expect(SCHEDULE.pick(ASSETS, 205, missing, ctx), FIRST, "missing " + key)
	GameState.money += 1
	_expect(SCHEDULE.pick(ASSETS, 205, ready, ctx), FIRST, "asset ceiling is exclusive")
	GameState.loans.bank += 1
	_expect(SCHEDULE.pick(ASSETS, 205, ready, ctx), PUSH, "debt brings net assets below ceiling")
	ready.arc_late_game_push_seen = true
	_expect(SCHEDULE.pick(ASSETS, 205, ready, ctx), FIRST, "investment review cannot repeat")
	if GameState.cast.has("jiyeon"):
		errors.append("early asset choice must not initialize presale affinity")
	GameState.loans.bank -= 1
	GameState.cast = original_cast
	GameState.money = original_money
	GameState.player_route = original_route


func _check_asset_milestones() -> void:
	const SLOT := "asset_milestones"
	const HOME := "arc_gangnam_real_estate"
	const OFFER := "arc_opp_jiyeon_bunyang"
	const TRACE := "arc_daeun_trace"
	var ctx := {"father_passed": false}
	var flags := {}
	GameState.flags = flags
	GameState.portfolio = {}
	GameState.cast = {}
	GameState.money += 1_000_000_000 - GameState.get_total_asset_value()
	_expect(SCHEDULE.pick(SLOT, 24, flags, ctx), "", "before first billion")
	if not GameState.cast.has("jiyeon") or GameState.cast.jiyeon.met:
		errors.append("presale affinity lookup must initialize an unmet record even before week 45")
	GameState.cast.clear()
	_expect(SCHEDULE.pick(SLOT, 25, flags, ctx), "arc_almost_there", "first billion")
	GameState.money += 1_500_000_000
	flags.daeun_let_her_go = true
	flags.arc_daeun_ghost_seen = true
	_expect(SCHEDULE.pick(SLOT, 76, flags, ctx), "arc_almost_there", "first billion precedes trace")
	flags.arc_almost_there_seen = true
	for week in [75, 76, 84, 85]:
		_expect(SCHEDULE.pick(SLOT, week, flags, ctx),
				TRACE if week in [76, 84] else "arc_final_stretch", "trace window %d" % week)
	flags.arc_daeun_trace_seen = true
	_expect(SCHEDULE.pick(SLOT, 76, flags, ctx), "arc_final_stretch", "trace cannot repeat")
	if GameState.cast.has("jiyeon"):
		errors.append("earlier milestone initialized Jiyeon")
	_expect(SCHEDULE.pick(SLOT, 46, flags, ctx), "", "second billion too early")
	_expect(SCHEDULE.pick(SLOT, 47, flags, ctx), "arc_final_stretch", "second billion before home")
	flags.arc_final_stretch_seen = true
	_expect(SCHEDULE.pick(SLOT, 49, flags, ctx), "", "home too early")
	_expect(SCHEDULE.pick(SLOT, 50, flags), "", "no evidence of father's state")
	_expect(SCHEDULE.pick(SLOT, 50, flags, ctx), HOME, "living father")
	ctx.father_passed = true
	_expect(SCHEDULE.pick(SLOT, 50, flags, ctx), HOME + "_father_passed", "father passed")
	GameState.loans.bank += 1
	_expect(SCHEDULE.pick(SLOT, 50, flags, ctx), "", "net assets one won short")
	GameState.cast.jiyeon.affinity = 24
	GameState.money += 200_000_000 - GameState.get_total_asset_value()
	_expect(SCHEDULE.pick(SLOT, 45, flags, ctx), "", "presale affinity one short")
	GameState.cast.jiyeon.affinity = 25
	_expect(SCHEDULE.pick(SLOT, 44, flags, ctx), "", "presale one week early")
	_expect(SCHEDULE.pick(SLOT, 45, flags, ctx), OFFER, "presale on both thresholds")
	GameState.money -= 1
	_expect(SCHEDULE.pick(SLOT, 45, flags, ctx), "", "presale one won short")
	flags.jiyeon_deal_lost = true
	_expect(SCHEDULE.pick(SLOT, 45, flags, ctx), "", "result without offer")
	flags.arc_opp_jiyeon_seen = true
	GameState.cast.clear()
	_expect(SCHEDULE.pick(SLOT, 44, flags, ctx), "arc_opp_jiyeon_lose", "old result has no week gate")
	if not GameState.cast.has("jiyeon"):
		errors.append("presale receipt suppressed the old affinity read")
	flags.jiyeon_deal_won = true
	_expect(SCHEDULE.pick(SLOT, 46, flags, ctx), "arc_opp_jiyeon_win", "win wins a conflicting save")
	flags.arc_opp_jiyeon_result_seen = true
	_expect(SCHEDULE.pick(SLOT, 46, flags, ctx), "", "presale result only once")


func _check_friend_memories() -> void:
	const FRIENDS := "friend_check_ins"
	const RETURNS := "third_year_returns"
	const PHONE := "arc_hyunsu_lifeline_call"
	const ECHO := "arc_daeun_later_echo"
	const TOGETHER := "arc_daeun_year3_together"
	const PHOTO := "arc_daeun_year3_apart"
	const MOVE := "callback_daeun_deferred_silence"
	var prior := [GameState.flags, GameState.inventory, GameState.mental, GameState.deferred_events,
		GameState.event_log, GameState.story_facts, GameState.turn]
	var flags := {"hyunsu_reconnected": true}
	GameState.flags = flags
	GameState.inventory = [{"id":"artifact_hyunsu_card","quantity":0}]
	GameState.mental = 35
	GameState.deferred_events = []
	GameState.event_log = []
	GameState.story_facts = {"scenes":{}}
	GameState.turn = 144
	_expect(SCHEDULE.pick(FRIENDS, 145, flags), "", "empty card stack")
	GameState.inventory[0].quantity = 1
	_expect(SCHEDULE.pick(FRIENDS, 144, flags), "", "before the first phone week")
	_expect(SCHEDULE.pick(FRIENDS, 145, flags), PHONE, "mental 35 with the card")
	GameState.mental = 36
	_expect(SCHEDULE.pick(FRIENDS, 145, flags), "", "above the threshold")
	GameState.mental = 34
	flags.hyunsu_reconnected = false
	_expect(SCHEDULE.pick(FRIENDS, 145, flags), "", "card without renewed contact")
	flags.hyunsu_reconnected = true
	flags.arc_final_stretch_seen = true
	flags.arc_daeun_04_seen = true
	_expect(SCHEDULE.pick(FRIENDS, 192, flags), PHONE, "before the final year")
	_expect(SCHEDULE.pick(FRIENDS, 193, flags), ECHO, "store memory before the call")
	flags.arc_daeun_04_seen = false
	flags.arc_daeun_ghost_seen = true
	flags.arc_daeun_year5_apart_seen = true
	GameState.event_log = [{"event_id":"arc_daeun_year5_apart","turn":193}]
	_expect(SCHEDULE.pick(FRIENDS, 200, flags), PHONE, "crossing only seven weeks ago")
	_expect(SCHEDULE.pick(FRIENDS, 201, flags), ECHO, "eight weeks since the crossing")
	flags.arc_daeun_later_echo_seen = true
	flags.arc_hyunsu_lifeline_call_seen = true
	_expect(SCHEDULE.pick(FRIENDS, 202, flags), "", "both already seen")

	flags.clear()
	flags.daeun_close_bond = true
	_expect(SCHEDULE.pick(RETURNS, 99, flags), "", "before second anniversary")
	_expect(SCHEDULE.pick(RETURNS, 100, flags), TOGETHER, "still close")
	flags.arc_jiyeon_epilogue_seen = true
	_expect(SCHEDULE.pick(RETURNS, 100, flags), "arc_jiyeon_year3", "prior Jiyeon call")
	flags.erase("arc_jiyeon_epilogue_seen")
	flags.daeun_let_her_go = true
	_expect(SCHEDULE.pick(RETURNS, 121, flags), "", "wait for actual departure despite stale bond")
	flags.arc_daeun_ghost_seen = true
	_expect(SCHEDULE.pick(RETURNS, 120, flags), "", "undated older save")
	_expect(SCHEDULE.pick(RETURNS, 121, flags), PHOTO, "undated fallback")
	GameState.story_facts.scenes.arc_daeun_ghost = {"last_week":101,"choice":0}
	GameState.deferred_events = [{"event_id":MOVE,"trigger_turn":110}]
	_expect(SCHEDULE.pick(RETURNS, 125, flags), "", "late Busan message still queued")
	GameState.deferred_events = []
	flags[FLOW.STATE_KEY] = {"read_receipts":{"110":[{"event_id":MOVE,"turn":110}]}}
	_expect(SCHEDULE.pick(RETURNS, 133, flags), "", "last news came after departure")
	_expect(SCHEDULE.pick(RETURNS, 134, flags), PHOTO, "24 weeks after Busan message")
	flags.arc_daeun_year3_apart_seen = true
	_expect(SCHEDULE.pick(RETURNS, 135, flags), "", "already saw photo")
	GameState.flags = prior[0]
	GameState.inventory = prior[1]
	GameState.mental = prior[2]
	GameState.deferred_events = prior[3]
	GameState.event_log = prior[4]
	GameState.story_facts = prior[5]
	GameState.turn = prior[6]


func _check_hyunsu_recovery() -> void:
	const SLOT := "friend_check_ins"
	const EXAM := "arc_hyunsu_exam_fail"
	const PIVOT := "hyunsu_pivot"
	const REUNION := "hyunsu_reunion_later"
	var saved_queue := GameState.deferred_events
	GameState.deferred_events = []
	var flags := {"hyunsu_failed": true}
	_expect(SCHEDULE.pick(SLOT, 35, {}), "", "no failed exam")
	_expect(SCHEDULE.pick(SLOT, 34, flags), "", "too early for old career change")
	_expect(SCHEDULE.pick("exam_recovery", 45, flags), EXAM, "regular exam takes precedence")
	_expect(SCHEDULE.pick("exam_recovery", 46, flags), "", "regular exam expired")
	for week in [35, 45, 46, 50]:
		_expect(SCHEDULE.pick(SLOT, week, flags), PIVOT, "missing exam in old save")
		for due in [week - 1, week, week + 1]:
			var pending := [{"event_id": PIVOT, "trigger_turn": week + 1}]
			GameState.deferred_events = pending.duplicate(true)
			_expect(SCHEDULE.pick(SLOT, week, flags), PIVOT, "only the exam blocks the fallback")
			pending.append({"event_id": EXAM, "trigger_turn": due})
			GameState.deferred_events = pending.duplicate(true)
			_expect(SCHEDULE.pick(SLOT, week, flags), "", "deferred exam still owns the transition")
			if GameState.deferred_events != pending:
				errors.append("checking the exam changed the deferred queue")
		GameState.deferred_events = []
	_expect(SCHEDULE.pick(SLOT, 51, flags), "", "old career change expired")
	flags.arc_hyunsu_exam_fail_seen = true
	_expect(SCHEDULE.pick(SLOT, 46, flags), "", "already read the exam result")
	_expect(SCHEDULE.pick(SLOT, 73, flags), "", "failure alone cannot trigger reunion")
	flags.erase("arc_hyunsu_exam_fail_seen")
	flags.hyunsu_pivoted = true
	_expect(SCHEDULE.pick(SLOT, 46, flags), "", "already changed career")
	flags.erase("hyunsu_failed")
	_expect(SCHEDULE.pick(SLOT, 72, flags), "", "no early reunion")
	GameState.deferred_events = [{"event_id": EXAM, "trigger_turn": 74}]
	for week in [73, 240]:
		_expect(SCHEDULE.pick(SLOT, week, flags), REUNION, "reunion needs only the career change")
	flags.hyunsu_reconnected = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), "", "reunion only once")
	GameState.deferred_events = saved_queue


func _check_second_year_memories() -> void:
	const SLOT := "second_year_memories"
	const HABITS := "arc_year_one_half"
	const ROUTINE := "arc_34_routine_trap"
	const MEMORY := "arc_34_two_years_in"
	const INVITATION := "arc_year_two_pressure"
	var queue := GameState.deferred_events
	GameState.deferred_events = []
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	var flags := {}
	_expect(SCHEDULE.select(rows, 61, flags), "", "before the routine")
	for week in [62, 67]:
		_expect(SCHEDULE.select(rows, week, flags), ROUTINE, "early routine")
	for week in [68, 76, 77, 89, 90]:
		_expect(SCHEDULE.select(rows, week, flags), HABITS, "habits win both overlaps")
	flags.arc_year_one_half_seen = true
	_expect(SCHEDULE.select(rows, 76, flags), ROUTINE, "last chance for routine")
	_expect(SCHEDULE.select(rows, 77, flags), "", "expired routine")
	_expect(SCHEDULE.select(rows, 88, flags), "", "no early unscheduled memory")
	for week in [89, 90, 91, 100]:
		# The 18-week callback can come before or after the direct window opens.
		for due in [week - 1, week, week + 1]:
			var held := [{"event_id": MEMORY, "trigger_turn": due}]
			GameState.deferred_events = held.duplicate(true)
			_expect(SCHEDULE.select(rows, week, flags), "", "reserved memory")
			if GameState.deferred_events != held:
				errors.append("memory selection consumed the reservation")
		GameState.deferred_events = [{"event_id": "arc_year_two_half", "trigger_turn": week}]
		_expect(SCHEDULE.select(rows, week, flags), MEMORY, "unrelated booking does not block memory")
	GameState.deferred_events = []
	_expect(SCHEDULE.select(rows, 91, {}), MEMORY, "old save without the first scene")
	_expect(SCHEDULE.select(rows, 101, flags), "", "expired memory")
	_expect(SCHEDULE.select(rows, 104, flags), "", "before the invitation")
	for week in [105, 112, 115]:
		_expect(SCHEDULE.select(rows, week, flags), INVITATION, "Mingi's invitation")
	_expect(SCHEDULE.select(rows, 116, flags), "", "expired invitation")
	flags.arc_34_routine_trap_seen = true
	flags.arc_34_two_years_in_seen = true
	flags.arc_year_two_pressure_seen = true
	for week in [62, 68, 89, 105]:
		_expect(SCHEDULE.pick(SLOT, week, flags), "", "no repeats after loading")
	GameState.deferred_events = queue


func _check_third_year_memories() -> void:
	const SLOT := "third_year_memories"
	const BIRTHDAY := "arc_35_birthday"
	const HALF := "arc_year_two_half"
	const ALONE := "arc_35_alone"
	const WHY := "arc_why_gangnam_real"
	var queue := GameState.deferred_events
	GameState.deferred_events = []
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	var living := {"father_passed": false}
	var flags := {}
	_expect(SCHEDULE.select(rows, 99, flags, living), "", "before birthday")
	for week in [100, 105, 112]:
		_expect(SCHEDULE.select(rows, week, flags, living), BIRTHDAY, "birthday with father")
		_expect(SCHEDULE.select(rows, week, flags, {"father_passed": true}), "", "birthday after father's death")
		_expect(SCHEDULE.select(rows, week, flags), "", "no birthday without reconciled family state")
	_expect(SCHEDULE.select(rows, 113, flags, living), "", "birthday expired")
	_expect(SCHEDULE.select(rows, 114, flags), "", "no early fallback for the Gangnam question")
	_expect(SCHEDULE.select(rows, 115, flags), WHY, "first Gangnam fallback")
	for week in [116, 122, 128]:
		_expect(SCHEDULE.select(rows, week, flags), ALONE, "weekend before Gangnam without midpoint")
	_expect(SCHEDULE.select(rows, 129, flags), WHY, "weekend expired, midpoint missing")
	flags.arc_midpoint_reckoning_seen = true
	_expect(SCHEDULE.select(rows, 121, flags), ALONE, "no early midpoint fallback")
	for week in [122, 128, 129, 140]:
		_expect(SCHEDULE.select(rows, week, flags), HALF, "midpoint follow-up has priority")
		for due in [week - 1, week, week + 1]:
			var held := [{"event_id": HALF, "trigger_turn": due}]
			GameState.deferred_events = held.duplicate(true)
			_expect(SCHEDULE.select(rows, week, flags), ALONE if week <= 128 else WHY, "reserved midpoint")
			if GameState.deferred_events != held:
				errors.append("midpoint selection consumed a reservation")
		GameState.deferred_events = [{"event_id": WHY, "trigger_turn": week}]
		_expect(SCHEDULE.select(rows, week, flags), HALF, "Gangnam reservation is independent")
		GameState.deferred_events = []
	_expect(SCHEDULE.select(rows, 141, flags), "", "both recoveries expired")
	flags.arc_year_two_half_seen = true
	flags.arc_35_alone_seen = true
	for week in [115, 122, 140]:
		GameState.deferred_events = [{"event_id": WHY, "trigger_turn": week + 1}]
		_expect(SCHEDULE.select(rows, week, flags), "", "reserved Gangnam question")
		GameState.deferred_events = []
		_expect(SCHEDULE.select(rows, week, flags), WHY, "old save without Gangnam reservation")
	flags.arc_why_gangnam_real_seen = true
	flags.arc_35_birthday_seen = true
	for week in [100, 115, 116, 122, 140]:
		_expect(SCHEDULE.pick(SLOT, week, flags, living), "", "no third-year repeats after loading")
	GameState.deferred_events = queue


func _check_route_weight() -> void:
	const SLOT := "third_year_memories"
	const ORTHODOX := "arc_35_orthodox_weight"
	const UNORTHODOX := "arc_35_unorthodox_weight"
	var orthodox := GameState.route_orthodox
	var unorthodox := GameState.route_unorthodox
	var queue := GameState.deferred_events
	GameState.deferred_events = []
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	var flags := {
		"arc_35_birthday_seen": true, "arc_year_two_half_seen": true,
		"arc_35_alone_seen": true, "arc_why_gangnam_real_seen": true,
	}
	for scores in [[0, 0], [3, 0], [0, 3], [2, 1], [1, 2]]:
		GameState.route_orthodox = scores[0]
		GameState.route_unorthodox = scores[1]
		_expect(SCHEDULE.select(rows, 108, flags), "", "too few route decisions")
	for pair in [[4, 0, ORTHODOX], [2, 2, ORTHODOX], [3, 3, ORTHODOX], [1, 3, UNORTHODOX], [0, 4, UNORTHODOX]]:
		GameState.route_orthodox = pair[0]
		GameState.route_unorthodox = pair[1]
		_expect(SCHEDULE.select(rows, 107, flags), "", "before route window")
		_expect(SCHEDULE.select(rows, 139, flags), "", "after route window")
		for week in [108, 115, 122, 138]:
			_expect(SCHEDULE.select(rows, week, flags), pair[2], "route decision")
		for seen in ["arc_35_orthodox_weight_seen", "arc_35_unorthodox_weight_seen"]:
			flags[seen] = true
			_expect(SCHEDULE.pick(SLOT, 109, flags), "", "old save blocks both routes even after a change")
			flags.erase(seen)
		_expect(SCHEDULE.select(rows, 108, {}, {"father_passed": false}), "arc_35_birthday", "birthday first")
		_expect(SCHEDULE.select(rows, 115, {}), "arc_why_gangnam_real", "Gangnam first")
		_expect(SCHEDULE.select(rows, 116, {}), "arc_35_alone", "weekend first")
		var midpoint := {"arc_midpoint_reckoning_seen": true}
		_expect(SCHEDULE.select(rows, 122, midpoint), "arc_year_two_half", "midpoint first")
		var held := [{"event_id": "arc_why_gangnam_real", "trigger_turn": 121}]
		GameState.deferred_events = held.duplicate(true)
		_expect(SCHEDULE.select(rows, 115, {}), pair[2], "reserved question still leaves room for a route")
		if GameState.deferred_events != held:
			errors.append("route selection consumed the Gangnam reservation")
		GameState.deferred_events = []
	GameState.route_orthodox = orthodox
	GameState.route_unorthodox = unorthodox
	GameState.deferred_events = queue


func _check_fourth_year_opening() -> void:
	const SLOT := "fourth_year_opening"
	const RECEIPT := "arc_35_path_cost"
	const HABIT := "arc_35_habit_check"
	const REALITY := "arc_36_reality_check"
	const CROSSROADS := "arc_year_three_crossroads"
	var queue := GameState.deferred_events
	GameState.deferred_events = []
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	_expect(SCHEDULE.pick(SLOT, 154, {}), "", "no fourth-year recovery without a prior scene")
	# An old save needs only the immediately preceding scene, even if an older flag is missing.
	for step in [
		[RECEIPT, "arc_goal_vertigo_seen", 148, 160],
		[HABIT, "arc_35_path_cost_seen", 151, 164],
		[REALITY, "arc_35_habit_check_seen", 154, 166],
		[CROSSROADS, "arc_36_reality_check_seen", 154, 170],
	]:
		var flags := {}
		flags[step[1]] = true
		_expect(SCHEDULE.select(rows, step[2] - 1, flags), "", "before recovery window")
		_expect(SCHEDULE.select(rows, step[3] + 1, flags), "", "after recovery window")
		for week in [step[2], 154, step[3]]:
			_expect(SCHEDULE.select(rows, week, flags), step[0], "recover from the previous scene")
			if step[0] in [RECEIPT, HABIT]:
				for due in [week - 1, week, week + 1]:
					var held := [{"event_id": step[0], "trigger_turn": due}]
					GameState.deferred_events = held.duplicate(true)
					_expect(SCHEDULE.select(rows, week, flags), "", "reservation owns the follow-up")
					if GameState.deferred_events != held:
						errors.append("receipt or habit reservation changed during selection")
				GameState.deferred_events = []
	# Some old saves have gaps. The first missing scene wins unless already reserved.
	var gaps := {"arc_goal_vertigo_seen": true, "arc_35_habit_check_seen": true}
	_expect(SCHEDULE.select(rows, 154, gaps), RECEIPT, "receipt before reality")
	GameState.deferred_events = [{"event_id": RECEIPT, "trigger_turn": 155}]
	_expect(SCHEDULE.select(rows, 154, gaps), REALITY, "other reservations do not block reality")
	gaps = {"arc_35_path_cost_seen": true, "arc_36_reality_check_seen": true}
	_expect(SCHEDULE.select(rows, 154, gaps), HABIT, "habit before crossroads")
	GameState.deferred_events = [{"event_id": HABIT, "trigger_turn": 155}]
	_expect(SCHEDULE.select(rows, 154, gaps), CROSSROADS, "recover a missed immediate follow-up")
	GameState.deferred_events = []
	var progress := {"arc_goal_vertigo_seen": true}
	for event_id in [RECEIPT, HABIT, REALITY, CROSSROADS]:
		_expect(SCHEDULE.pick(SLOT, 154, progress), event_id, "recovery order at the crossroads")
		progress[event_id + "_seen"] = true
	_expect(SCHEDULE.pick(SLOT, 154, progress), "", "already completed crossroads cannot replay")
	GameState.deferred_events = queue


func _check_fourth_year_pressures() -> void:
	const SLOT := "fourth_year_pressures"
	const VISIT := "arc_36_father_comes_to_seoul"
	const BILLION := "arc_1b_isolation"
	const WARNING := "arc_36_body_signal"
	const TRUST := "arc_36_trust_crack"
	var queue := GameState.deferred_events
	var cash = GameState.money
	var debt = GameState.loans.bank
	GameState.deferred_events = []
	GameState.money += 1_000_000_000 - GameState.get_total_asset_value()
	var living := {"father_passed": false}
	var flags := {"arc_father_01_seen": true}
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	# The director reconciles terminal evidence before querying the table. The
	# live event resolver, not this slot, chooses the bereavement variant.
	for week in [155, 163, 178]:
		_expect(SCHEDULE.select(rows, week, flags, living), VISIT, "living father before the billion")
		_expect(SCHEDULE.select(rows, week, flags), BILLION, "no visit without family evidence")
		_expect(SCHEDULE.select(rows, week, flags, {"father_passed": true}), BILLION, "no visit after death")
		_expect(SCHEDULE.select(rows, week, {}, living), BILLION, "no visit before first call")
	_expect(SCHEDULE.pick(SLOT, 154, flags, living), BILLION, "before visit")
	_expect(SCHEDULE.pick(SLOT, 179, flags, living), BILLION, "after visit")
	flags.arc_36_father_visit_seen = true
	_expect(SCHEDULE.pick(SLOT, 144, flags, living), "", "too early for recovery")
	_expect(SCHEDULE.pick(SLOT, 186, flags, living), "", "too late for recovery")
	for week in [145, 163, 185]:
		_expect(SCHEDULE.select(rows, week, flags, living), BILLION, "exact net assets")
		GameState.loans.bank += 1
		_expect(SCHEDULE.select(rows, week, flags, living),
				WARNING if week == 163 else "", "one won below after debt")
		GameState.loans.bank = debt
	for due in [162, 163, 164]:
		var held := [{"event_id": BILLION, "trigger_turn": due}]
		GameState.deferred_events = held.duplicate(true)
		_expect(SCHEDULE.select(rows, 163, flags, living), WARNING, "pending billion cannot open twice")
		if GameState.deferred_events != held:
			errors.append("selecting a fourth-year recovery changed the reservation")
	GameState.deferred_events = []
	flags.arc_1b_isolation_seen = true
	# W161 belongs to the earlier fixed branch. The recovery starts at W163.
	for week in [149, 150, 161, 162, 163, 172, 173, 178, 179]:
		var expected := TRUST if week >= 150 and week <= 178 else ""
		if week >= 163 and week <= 172:
			expected = WARNING
		_expect(SCHEDULE.select(rows, week, flags, living), expected, "recovery window %d" % week)
	flags.arc_36_body_signal_seen = true
	_expect(SCHEDULE.pick(SLOT, 163, flags, living), TRUST, "already saw the warning")
	flags.arc_36_trust_crack_seen = true
	_expect(SCHEDULE.pick(SLOT, 163, flags, living), "", "all four scenes seen")
	GameState.money = cash
	GameState.deferred_events = queue


func _check_late_recovery() -> void:
	const SLOT := "late_recovery"
	const HALF := "arc_year_three_half"
	const DOUBT := "arc_36_night_doubt"
	const BURN := "arc_37_burn_or_light"
	var queue := GameState.deferred_events
	GameState.deferred_events = []
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	var saw_half := {"arc_year_three_half_seen": true}
	for week in [168, 169, 179, 180, 184, 185, 187, 188]:
		var doubt := DOUBT if week >= 180 and week <= 187 else ""
		_expect(SCHEDULE.select(rows, week, {}), HALF if week >= 169 and week <= 184 else doubt,
				"midpoint priority at week %d" % week)
		_expect(SCHEDULE.pick(SLOT, week, saw_half), doubt, "after midpoint at week %d" % week)
	_expect(SCHEDULE.pick(SLOT, 180, {"arc_year_three_half_seen": true,
			"arc_36_night_doubt_seen": true}), "", "neither scene repeats")
	for due in [179, 180, 181]:
		var held := [{"event_id": DOUBT, "trigger_turn": due}]
		GameState.deferred_events = held.duplicate(true)
		_expect(SCHEDULE.select(rows, 180, {}), HALF, "pending doubt cannot displace midpoint")
		_expect(SCHEDULE.select(rows, 180, saw_half), "", "pending doubt waits")
		held.append({"event_id": HALF, "trigger_turn": due})
		GameState.deferred_events = held.duplicate(true)
		_expect(SCHEDULE.select(rows, 180, {}), "", "both scenes pending")
		if GameState.deferred_events != held:
			errors.append("selecting a late scene changed the reservations")
		GameState.deferred_events = [held[1]]
		_expect(SCHEDULE.select(rows, 180, {}), DOUBT, "only midpoint pending")
	# The last window depends only on the week and seen flag, even with an old reservation.
	GameState.deferred_events = [{"event_id": BURN, "trigger_turn": 204}]
	for week in [203, 204, 214, 215]:
		_expect(SCHEDULE.pick(SLOT, week, {}), BURN if week in [204, 214] else "",
				"final burn window at week %d" % week)
	_expect(SCHEDULE.pick(SLOT, 204, {"arc_37_burn_or_light_seen": true}), "", "already decided")
	GameState.deferred_events = queue


func _check_final_half() -> void:
	const SLOT := "final_half"
	const PEACE := "arc_37_ending_peace"
	const SIX := "arc_endgame_sixmonths"
	var queried := []
	var held := func(week: int) -> bool:
		queried.append(week)
		return week <= 220
	var context := {"finale_locked": false, "w220_reserved": held}
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	_expect(SCHEDULE.pick(SLOT, 222, {}), "", "unknown finale ownership")
	_expect(SCHEDULE.pick(SLOT, 216, {}, {"finale_locked": false}), "", "missing W220 reader")
	for week: int in [215, 216, 219, 220, 221, 222, 236, 237, 238]:
		var peace_due := week >= 222 and week <= 236
		var six_due := week >= 216 and week <= 237
		queried.clear()
		context.finale_locked = true
		_expect(SCHEDULE.pick(SLOT, week, {}, context), "", "finale owns week %d" % week)
		context.finale_locked = false
		_expect(SCHEDULE.pick(SLOT, week, {"arc_endgame_sixmonths_seen": true}, context),
				PEACE if peace_due else "", "generic stop already seen")
		if not queried.is_empty():
			errors.append("read W220 history for a locked or already seen scene")
		_expect(SCHEDULE.pick(SLOT, week, {"arc_37_ending_peace_seen": true}, context),
				SIX if six_due and week > 220 else "", "missed W220 releases the stop at W221")
		if queried != ([week] if six_due else []):
			errors.append("W220 reservation used the wrong preview week %d" % week)
		var free := {"finale_locked": false, "w220_reserved": func(_week: int): return false}
		var expected := SIX if six_due else ""
		_expect(SCHEDULE.select(rows, week, {}, free), PEACE if peace_due else expected,
				"peace precedes a missed stop at week %d" % week)


func _check_late_year_reactions() -> void:
	const SLOT := "late_year_reactions"
	const FAVOR := "arc_y2_sangchul_first_favor"
	const FACE := "arc_y2_worn_face"
	const BUS := "arc_y2_hyunsu_night_bus"
	var prior_streak := GameState.grind_streak_weeks
	var flags := {"entered_network":true, "arc_intro_hyunsu_seen":true, "daeun_supportive":true}
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	GameState.grind_streak_weeks = 3
	_expect(SCHEDULE.pick(SLOT, 73, flags), "", "no early favor")
	_expect(SCHEDULE.pick(SLOT, 74, flags), FAVOR, "first week of the favor")
	_expect(SCHEDULE.select(rows, 95, flags), FAVOR, "favor wins even when all three are open")
	_expect(SCHEDULE.select(rows, 96, flags), "", "do not carry these scenes into year close")
	flags.sangchul_truth_known = true
	_expect(SCHEDULE.pick(SLOT, 78, flags), "", "knowing the truth rules out the favor")
	_expect(SCHEDULE.pick(SLOT, 79, flags), FACE, "Daeun at exactly three weeks")
	flags.erase("sangchul_truth_known")
	flags.arc_y2_sangchul_first_favor_seen = true
	flags.erase("daeun_supportive")
	_expect(SCHEDULE.pick(SLOT, 81, flags), "", "a streak alone cannot start the cafe visit")
	for history in ["daeun_supportive", "daeun_understood", "daeun_chose_her"]:
		flags[history] = true
		GameState.grind_streak_weeks = 2
		_expect(SCHEDULE.pick(SLOT, 81, flags), "", "two weeks and no early bus")
		_expect(SCHEDULE.pick(SLOT, 82, flags), BUS, "bus before the streak threshold")
		GameState.grind_streak_weeks = 4
		_expect(SCHEDULE.select(rows, 95, flags), FACE, "Daeun before the bus with " + history)
		flags.erase(history)
	flags.daeun_understood = true
	flags.arc_y2_worn_face_seen = true
	flags.arc_intro_hyunsu_seen = false
	_expect(SCHEDULE.pick(SLOT, 95, flags), "", "no call before meeting Hyunsu")
	flags.arc_intro_hyunsu_seen = true
	_expect(SCHEDULE.pick(SLOT, 95, flags), BUS, "last bus week")
	flags.arc_y2_hyunsu_night_bus_seen = true
	_expect(SCHEDULE.pick(SLOT, 95, flags), "", "all three already seen")
	if GameState.grind_streak_weeks != 4:
		errors.append("checking a late-year reaction changed the streak")
	GameState.grind_streak_weeks = prior_streak


func _check_third_year_reactions() -> void:
	const SLOT := "late_year_reactions"
	const GRIND := "arc_y3_ledger_grind"
	const KEPT := "arc_y3_ledger_kept"
	const ROOM := "arc_y3_sangchul_deeper_room"
	const VERDICT := "arc_y3_hyunsu_verdict"
	const VISITS := preload("res://systems/StoryVisits.gd")
	var prior_money := GameState.money_weeks_total
	var prior_human := GameState.human_weeks_total
	var prior_pending := GameState.deferred_events
	GameState.deferred_events = []
	var flags := {"arc_intro_hyunsu_seen":true, "arc_y2_hyunsu_night_bus_seen":true, "sangchul_truth_known":true}
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	GameState.money_weeks_total = 29
	GameState.human_weeks_total = 8
	_expect(SCHEDULE.pick(SLOT, 122, flags), "", "below the money threshold")
	GameState.money_weeks_total = 30
	_expect(SCHEDULE.pick(SLOT, 121, flags), "", "before either ledger")
	_expect(SCHEDULE.pick(SLOT, 122, flags), GRIND, "both ledger limits are inclusive")
	_expect(SCHEDULE.select(rows, 140, flags), GRIND, "ledger before the room and verdict")
	_expect(SCHEDULE.pick(SLOT, 141, flags), "", "third-year window closed")
	flags.arc_y3_ledger_grind_seen = true
	_expect(SCHEDULE.pick(SLOT, 122, flags), "", "first ledger already read")
	flags.erase("arc_y3_ledger_grind_seen")
	for weeks in [9, 19]:
		GameState.human_weeks_total = weeks
		_expect(SCHEDULE.pick(SLOT, 127, flags), "", "neither ledger and no early invitation")
	GameState.human_weeks_total = 20
	_expect(SCHEDULE.pick(SLOT, 122, flags), KEPT, "first kept ledger week")
	_expect(SCHEDULE.select(rows, 140, flags), KEPT, "kept ledger also wins both ties")
	flags.arc_y3_ledger_kept_seen = true
	_expect(SCHEDULE.pick(SLOT, 128, flags), ROOM, "truth known")
	flags.erase("sangchul_truth_known")
	_expect(SCHEDULE.pick(SLOT, 132, flags), "", "neither reason and no early verdict")
	flags.used_sangchul_knowingly = true
	_expect(SCHEDULE.select(rows, 140, flags), ROOM, "used Sangchul before verdict")
	for closed in VISITS.SANGCHUL_CLOSED:
		flags[closed] = true
		_expect(SCHEDULE.pick(SLOT, 133, flags), VERDICT, "skip contact after " + closed)
		flags.erase(closed)
	for due in [132, 133, 141]:
		GameState.deferred_events = [{"event_id":ROOM, "trigger_turn":due}]
		_expect(SCHEDULE.pick(SLOT, 133, flags), VERDICT, "pending invitation stays reserved")
		_expect(str(GameState.deferred_events.size()), "1", "do not consume an invitation")
	GameState.deferred_events = [{"event_id":GRIND, "trigger_turn":133}]
	_expect(SCHEDULE.pick(SLOT, 133, flags), ROOM, "other reservations do not close contact")
	flags.arc_y3_sangchul_deeper_room_seen = true
	_expect(SCHEDULE.pick(SLOT, 140, flags), VERDICT, "last week after the terminal call")
	for needed in ["arc_intro_hyunsu_seen", "arc_y2_hyunsu_night_bus_seen"]:
		flags[needed] = false
		_expect(SCHEDULE.pick(SLOT, 133, flags), "", "requires " + needed)
		flags[needed] = true
	for blocked in ["hyunsu_passed", "hyunsu_pivoted", "arc_y3_hyunsu_verdict_seen"]:
		flags[blocked] = true
		_expect(SCHEDULE.pick(SLOT, 133, flags), "", "honor saved history " + blocked)
		flags.erase(blocked)
	if GameState.money_weeks_total != 30 or GameState.human_weeks_total != 20:
		errors.append("reading the ledger changed the week totals")
	GameState.money_weeks_total = prior_money
	GameState.human_weeks_total = prior_human
	GameState.deferred_events = prior_pending


func _check_fourth_year_reactions() -> void:
	const SLOT := "late_year_reactions"
	const BILL := "arc_y4_network_bill"
	const TALK := "arc_y4_marriage_talk"
	const TIME := "arc_y4_folded_time"
	var prior_flags := GameState.flags
	var prior_cast := GameState.cast
	var prior_log := GameState.event_log
	var prior_facts := GameState.story_facts
	var prior_money := GameState.money_weeks_total
	var prior_human := GameState.human_weeks_total
	var prior_streak := GameState.grind_streak_weeks
	var prior_turn: int = GameState.turn
	GameState.turn = 176
	GameState.cast = {}
	GameState.event_log = []
	GameState.story_facts = {"scenes":{}}
	GameState.money_weeks_total = 55
	GameState.human_weeks_total = 15
	GameState.grind_streak_weeks = 4
	var flags := {"entered_network":true, "sangchul_truth_known":true, "daeun_romance_started":true}
	GameState.flags = flags
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	_expect(SCHEDULE.pick(SLOT, 169, flags), "", "before the business card")
	_expect(SCHEDULE.pick(SLOT, 170, flags), BILL, "the card survives learning the truth")
	_expect(SCHEDULE.select(rows, 188, flags), BILL, "card first when all three match")
	_expect(SCHEDULE.pick(SLOT, 189, flags), "", "late reactions end before the year closes")
	flags.arc_y4_network_bill_seen = true
	_expect(SCHEDULE.pick(SLOT, 174, flags), "", "not yet time to talk")
	_expect(SCHEDULE.pick(SLOT, 175, flags), TALK, "local Daeun")
	_expect(SCHEDULE.select(rows, 188, flags), TALK, "relationship before time")
	for blocker in ["daeun_married", "daeun_ended", "arc_daeun_hometown_1_seen", "arc_y4_marriage_talk_seen"]:
		flags[blocker] = true
		_expect(SCHEDULE.pick(SLOT, 178, flags), "", "no conversation or early reflection: " + blocker)
		_expect(SCHEDULE.pick(SLOT, 179, flags), TIME, "reflection still available: " + blocker)
		flags.erase(blocker)
	flags.clear()
	_expect(SCHEDULE.pick(SLOT, 175, flags), "", "no partner")
	flags.jiyeon_romance_started = true
	_expect(SCHEDULE.pick(SLOT, 175, flags), TALK, "local Jiyeon")
	flags.arc_jiyeon_year4_call_seen = true
	_expect(SCHEDULE.pick(SLOT, 175, flags), "", "call from Busan")
	GameState.event_log = [{"event_id":"arc_jiyeon_year5_return", "turn":176, "choice_index":0}]
	_expect(SCHEDULE.pick(SLOT, 176, flags), "", "old log still in the month of the return")
	_expect(SCHEDULE.pick(SLOT, 177, flags), TALK, "preview checks the requested week")
	_expect(SCHEDULE.pick(SLOT, 193, flags), "", "leave year five to the separate catch-up")
	flags.jiyeon_left = true
	GameState.grind_streak_weeks = 3
	_expect(SCHEDULE.pick(SLOT, 179, flags), TIME, "exactly forty weeks ahead without a streak")
	GameState.human_weeks_total = 16
	_expect(SCHEDULE.pick(SLOT, 179, flags), "", "neither threshold")
	GameState.grind_streak_weeks = 4
	_expect(SCHEDULE.pick(SLOT, 188, flags), TIME, "four weeks even without the lead")
	flags.arc_y4_folded_time_seen = true
	_expect(SCHEDULE.pick(SLOT, 188, flags), "", "already reflected")
	GameState.flags = prior_flags
	GameState.cast = prior_cast
	GameState.event_log = prior_log
	GameState.story_facts = prior_facts
	GameState.money_weeks_total = prior_money
	GameState.human_weeks_total = prior_human
	GameState.grind_streak_weeks = prior_streak
	GameState.turn = prior_turn


func _check_jiyeon_records() -> void:
	const SLOT := "jiyeon_records"
	const ARTICLE := "arc_jiyeon_father_records"
	var previous := GameState.cast
	GameState.cast = {}
	var flags := {"arc_sangchul_jiyeon_reveal_seen": true, "sangchul_truth_known": true}
	_expect(SCHEDULE.pick(SLOT, 99, flags), "", "before the article")
	for key in flags:
		var missing := flags.duplicate()
		missing.erase(key)
		_expect(SCHEDULE.pick(SLOT, 100, missing), "", "missing fact " + key)
	if not GameState.cast.is_empty():
		errors.append("article created Jiyeon before both facts were known")
	flags.arc_jiyeon_father_records_seen = true
	_expect(SCHEDULE.pick(SLOT, 100, flags), "", "old save with article already seen")
	if not GameState.cast.has("jiyeon"):
		errors.append("article must read affinity before testing its seen flag")
	GameState.cast.jiyeon = {"affinity": 40}
	_expect(SCHEDULE.pick(SLOT, 100, flags), "", "no repeated article at the threshold")
	flags.erase("arc_jiyeon_father_records_seen")
	for week: int in [100, 145, 160, 193, 196, 200, 240]:
		GameState.cast.jiyeon.affinity = 39
		_expect(SCHEDULE.pick(SLOT, week, flags), "", "not close enough")
		GameState.cast.jiyeon.affinity = 40
		_expect(SCHEDULE.pick(SLOT, week, flags), ARTICLE, "article at threshold")
	_expect(SCHEDULE.reserved(SLOT, 99, flags), "", "article cannot reserve the previous week")
	GameState.cast = previous


func _check_minseo_arrival() -> void:
	const SLOT := "minseo_arrival"
	const ARRIVED := "arc_minseo_03_arrival"
	const SHORT := "arc_minseo_03b_not_arrived"
	var old_flags := GameState.flags
	var old_route: String = GameState.player_route
	var old_money: float = GameState.money
	var old_state := GameState.chapter5_causal_state
	var old_turn: int = GameState.turn
	GameState.chapter5_causal_state = GameState.CHAPTER5_CAUSAL_ROUTE.default_state()
	GameState.player_route = GameState.CHAPTER5_CAUSAL_ROUTE.ENTRY_PLAYER_ROUTE
	GameState.flags = {"arc_minseo_02_seen": true}
	var flags := GameState.flags
	GameState.money += 2_000_000_000 - GameState.get_total_asset_value()
	_expect(SCHEDULE.pick(SLOT, 199, flags), "", "before the last message")
	_expect(SCHEDULE.reserved(SLOT, 199, flags), "", "no advance reservation")
	_expect(SCHEDULE.pick(SLOT, 200, {}), "", "no cafe receipt")
	_expect(SCHEDULE.pick(SLOT, 200, flags), ARRIVED, "exactly two billion")
	flags.arc_minseo_03_seen = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), "", "do not repeat the meeting")
	flags.erase("arc_minseo_03_seen")
	GameState.money -= 1
	_expect(SCHEDULE.pick(SLOT, 200, flags), SHORT, "one won short")
	_expect(SCHEDULE.pick(SLOT, 240, flags), SHORT, "no expiry")
	for key in ["route_invest", "arc_sangchul_met_seen", "arc_daeun_met", "daeun_together_path",
			"arc_jaehyuk_reunion_seen", "arc_jaehyuk_aftermath_seen"]:
		flags[key] = true
	_expect(SCHEDULE.pick(SLOT, 200, flags), SHORT, "below threshold before locking")
	GameState.money += 1
	_expect(SCHEDULE.pick(SLOT, 200, flags), "", "eligible property story owns the meeting")
	GameState.turn = 195
	if not GameState.prepare_chapter5_causal_route_entry():
		errors.append("could not prepare the W195 property route")
	GameState.turn = 200
	GameState.money -= 1
	var saved := GameState.chapter5_causal_state.duplicate(true)
	_expect(SCHEDULE.pick(SLOT, 200, flags), "", "price drop after entry")
	if saved != GameState.chapter5_causal_state:
		errors.append("checking the meeting must not change a locked entry")
	GameState.turn = old_turn
	GameState.chapter5_causal_state = old_state
	GameState.player_route = old_route
	GameState.flags = old_flags
	GameState.money = old_money


func _check_minseo_meetings() -> void:
	const SLOT := "minseo_meetings"
	const MEET := "arc_minseo_01_meet"
	const AGAIN := "arc_minseo_02_real"
	var flags := {}
	_expect(SCHEDULE.pick(SLOT, 144, flags), "", "before the seminar")
	_expect(SCHEDULE.pick(SLOT, 145, flags), MEET, "seminar opens")
	_expect(SCHEDULE.pick(SLOT, 160, flags), MEET, "catch up the introduction first")
	_expect(SCHEDULE.pick(SLOT, 200, flags), MEET, "late save before either meeting")
	flags.arc_minseo_01_seen = true
	_expect(SCHEDULE.pick(SLOT, 159, flags), "", "too early for the cafe")
	_expect(SCHEDULE.pick(SLOT, 160, flags), AGAIN, "cafe after the seminar")
	_expect(SCHEDULE.pick(SLOT, 240, flags), AGAIN, "no expiry on a missed reunion")
	flags.arc_minseo_02_seen = true
	for week: int in [160, 199, 200, 240]:
		_expect(SCHEDULE.pick(SLOT, week, flags), "", "leave arrival to its later stage")
	flags.erase("arc_minseo_01_seen")
	_expect(SCHEDULE.pick(SLOT, 160, flags), MEET, "old save with only the second receipt")
	if flags != {"arc_minseo_02_seen": true}:
		errors.append("previewing Minseo must not repair or consume receipts")


func _check_third_year_returns() -> void:
	const SLOT := "third_year_returns"
	const ARTICLE := "arc_sangchul_year3"
	const CONTACT := "arc_jiyeon_year3"
	const REASON := "arc_jiyeon_real_reason"
	const DEPARTURE := "arc_y3_jiyeon_departure"
	var queue := GameState.deferred_events
	GameState.deferred_events = []
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	var living := {"father_passed": false}
	var flags := {"arc_sangchul_confrontation_seen": true, "arc_jiyeon_epilogue_seen": true}
	_expect(SCHEDULE.pick(SLOT, 100, {}, living), "", "no prior encounters")
	_expect(SCHEDULE.pick(SLOT, 74, flags, living), "", "too early to hear the reason")
	for week: int in [75, 99]:
		_expect(SCHEDULE.pick(SLOT, week, flags, living), REASON, "before either return")
	# An unread article is recovered from the original reservation key even after a death.
	var replacement: String = EventManager.FATHER_PASSED_EVENT_VARIANTS[ARTICLE]
	for passed in [false, true]:
		var context := {"father_passed": passed}
		var expected := replacement if passed else ARTICLE
		_expect(SCHEDULE.select(rows, 100, flags, context), expected, "article before both messages")
		_expect(SCHEDULE.pick(SLOT, 239, flags, context), expected, "late save after confrontation")
		GameState.deferred_events = [{"event_id": ARTICLE, "trigger_turn": 134}]
		_expect(SCHEDULE.pick(SLOT, 105, flags, context), CONTACT, "reserved article leaves room for contact")
		GameState.deferred_events = []
	flags.arc_sangchul_year3_seen = true
	_expect(SCHEDULE.select(rows, 100, flags, living), CONTACT, "contact precedes reason")
	_expect(SCHEDULE.pick(SLOT, 239, flags, living), CONTACT, "contact still due in a late save")
	flags.arc_jiyeon_year3_seen = true
	_expect(SCHEDULE.pick(SLOT, 105, flags, living), REASON, "last week to hear the reason")
	_expect(SCHEDULE.pick(SLOT, 106, flags, living), "", "reason expired")
	_expect(SCHEDULE.pick(SLOT, 110, flags, living), "", "no departure before reason")
	flags.arc_jiyeon_real_reason_seen = true
	_expect(SCHEDULE.pick(SLOT, 109, flags, living), "", "too early for Busan")
	for week: int in [110, 135]:
		_expect(SCHEDULE.pick(SLOT, week, flags, living), DEPARTURE, "Busan window")
	_expect(SCHEDULE.pick(SLOT, 136, flags, living), "arc_minjun_first_call", "first call after departure window")
	GameState.deferred_events = [{"event_id": DEPARTURE, "trigger_turn": 120}]
	_expect(SCHEDULE.pick(SLOT, 110, flags, living), "", "reserved departure")
	GameState.deferred_events = []
	flags.arc_y3_jiyeon_departure_seen = true
	_expect(SCHEDULE.pick(SLOT, 135, flags, living), "arc_minjun_first_call", "no repeated departure")
	GameState.deferred_events = queue


func _check_first_and_busan_calls() -> void:
	const SLOT := "third_year_returns"
	const FIRST := "arc_minjun_first_call"
	const BUSAN := "arc_jiyeon_year4_call"
	var living := {"father_passed": false}
	var passed := {"father_passed": true}
	var flags := {"arc_y3_jiyeon_departure_seen": true}
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	_expect(SCHEDULE.pick(SLOT, 130, {}), "", "unknown father state")
	_expect(SCHEDULE.pick(SLOT, 130, {}, living), FIRST, "first call independent of Jiyeon")
	_expect(SCHEDULE.pick(SLOT, 156, {}, living), "", "no Busan call before departure")
	for week: int in [129, 130, 144, 145, 155, 156, 239]:
		var from_busan := BUSAN if week >= 145 else ""
		var expected := FIRST if week >= 130 and week <= 155 else from_busan
		_expect(SCHEDULE.select(rows, week, flags, living), expected, "call priority at week %d" % week)
		_expect(SCHEDULE.pick(SLOT, week, flags, passed), from_busan, "only Jiyeon can call at week %d" % week)
	flags.arc_minjun_first_call_seen = true
	_expect(SCHEDULE.pick(SLOT, 144, flags, living), "", "too soon for Busan")
	_expect(SCHEDULE.pick(SLOT, 145, flags, living), BUSAN, "first call already made")
	flags.arc_jiyeon_year4_call_seen = true
	_expect(SCHEDULE.pick(SLOT, 145, flags, living), "", "neither call repeats")


func _check_jiyeon_seoul() -> void:
	const SLOT := "third_year_returns"
	const VISIT := "arc_jiyeon_year4_seoul"
	const TWO := "arc_jiyeon_year4_seoul_daeun"
	const RETURNING := "arc_jiyeon_year5_return"
	const NEWS := "arc_jiyeon_year5_news"
	var prior_cast := GameState.cast
	var prior_flags := GameState.flags
	var flags := {"arc_jiyeon_year4_call_seen": true, "arc_daeun_year3_together_seen": true}
	GameState.flags = flags
	GameState.cast = {}
	_expect(SCHEDULE.pick(SLOT, 164, flags), "", "visit not yet open")
	flags.arc_jiyeon_epilogue_seen = true
	_expect(SCHEDULE.pick(SLOT, 165, flags), "arc_jiyeon_year3", "earlier call wins")
	flags.arc_jiyeon_year3_seen = true
	flags.daeun_close_bond = true
	flags.jiyeon_year4_wants_more = true
	_expect(SCHEDULE.pick(SLOT, 165, flags), TWO, "Daeun before Jiyeon")
	flags.arc_jiyeon_year4_seoul_seen = true
	_expect(SCHEDULE.pick(SLOT, 192, flags), "", "both visits share a receipt")
	flags.erase("arc_jiyeon_year4_seoul_seen")
	if not GameState.cast.is_empty():
		errors.append("a prior receipt or an explicit choice must skip the stage read")
	flags.erase("daeun_close_bond")
	_expect(SCHEDULE.pick(SLOT, 192, flags), VISIT, "visit on the last possible week")
	if not GameState.cast.has("daeun") or GameState.cast.has("jiyeon"):
		errors.append("only Daeun needs a legacy stage read when Jiyeon was invited")
	flags.erase("jiyeon_year4_wants_more")
	_expect(SCHEDULE.pick(SLOT, 165, flags), "", "neither path is open yet")
	if not GameState.cast.has("jiyeon"):
		errors.append("unresolved legacy visit should consult Jiyeon's stage")
	flags.jiyeon_exam_accepted = true
	_expect(SCHEDULE.pick(SLOT, 165, flags), "", "an old farewell did not give a new ticket")
	flags.jiyeon_exam_ticket = true
	_expect(SCHEDULE.pick(SLOT, 165, flags), VISIT, "an exam couple can meet without a presale confession")
	for stop in preload("res://systems/StoryVisits.gd").J_END:
		flags[stop] = true
		_expect(SCHEDULE.pick(SLOT, 165, flags), "", "no new invitation after " + stop)
		flags.erase(stop)
	flags.erase("jiyeon_exam_ticket")
	flags.erase("jiyeon_exam_accepted")
	GameState.cast.daeun.stage = "together"
	GameState.cast.jiyeon.stage = "trust"
	_expect(SCHEDULE.pick(SLOT, 165, flags), TWO, "partner from an old save")
	flags.daeun_together_path = true
	for separation in GameState.DAEUN_CHOICE_SEPARATION_FLAGS + preload("res://systems/StoryVisits.gd").DA_END:
		flags[separation] = true
		_expect(SCHEDULE.pick(SLOT, 165, flags), VISIT, "stale partner after %s" % separation)
		flags.erase(separation)
	GameState.cast = {}
	flags.erase("arc_jiyeon_year4_call_seen")
	_expect(SCHEDULE.pick(SLOT, 165, flags), "", "no visit before the call")
	_expect(SCHEDULE.pick(SLOT, 193, flags), "", "no news before the call")
	flags.arc_jiyeon_year4_call_seen = true
	_expect(SCHEDULE.pick(SLOT, 193, flags), NEWS, "news without a visit")
	flags.jiyeon_lovers_acknowledged = true
	_expect(SCHEDULE.pick(SLOT, 240, flags), RETURNING, "return in a late save")
	for receipt in ["arc_jiyeon_year5_return_seen", "arc_jiyeon_year5_news_seen"]:
		flags[receipt] = true
		_expect(SCHEDULE.pick(SLOT, 194, flags), "", "do not repeat " + receipt)
		flags.erase(receipt)
	if not GameState.cast.is_empty():
		errors.append("a skipped or expired visit must not create a cast record")
	GameState.cast = prior_cast
	GameState.flags = prior_flags


func _check_jaehyuk_approach() -> void:
	const SLOT := "jaehyuk_recovery"
	const HISTORY := "arc_jaehyuk_01b_real_face"
	const BOND := "arc_jaehyuk_02_bond"
	const FAVOR := "arc_jaehyuk_02b_favor"
	const PITCH := "arc_jaehyuk_03_pitch"
	var rows: Array = SCHEDULE.TABLE.data.slots[SLOT].duplicate(true)
	rows.reverse()
	GameState.event_log = []
	for full in [false, true]:
		var flags := {"arc_jaehyuk_reunion_seen": true}
		if full:
			flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL, "read_receipts": {}}
		GameState.flags = flags
		var start := 60 if full else 56
		_expect(SCHEDULE.select(rows, start - 1, flags), "", "too early for his past")
		_expect(SCHEDULE.select(rows, start, flags), HISTORY, "past after reunion")
		# A late reunion must still reveal his part in the scam before the offer.
		_expect(SCHEDULE.select(rows, 104, flags), HISTORY, "past before friendship")
		flags.arc_jaehyuk_01b_seen = true
		_expect(SCHEDULE.select(rows, 67, flags), "", "too early for friendship")
		_expect(SCHEDULE.select(rows, 68, flags), BOND, "friendship after disclosure")
		_expect(SCHEDULE.select(rows, 104, flags), BOND, "friendship before favor")
		flags.arc_jaehyuk_bond_seen = true
		flags.erase("arc_jaehyuk_01b_seen")
		_expect(SCHEDULE.select(rows, 79, flags), "", "no retroactive history in old saves")
		_expect(SCHEDULE.select(rows, 80, flags), FAVOR, "first favor")
		_expect(SCHEDULE.select(rows, 104, flags), FAVOR, "favor wins late overlap")
		flags.arc_jaehyuk_02b_seen = true
		_expect(SCHEDULE.select(rows, 103, flags), "", "no early offer")
		var before := flags.duplicate(true)
		_expect(SCHEDULE.select(rows, 104, flags), PITCH, "first offer")
		_expect(SCHEDULE.select(rows, 240, flags), PITCH, "late offer")
		if before != flags:
			errors.append("preview consumed the offer")
		flags.arc_jaehyuk_pitch_seen = true
		flags.erase("arc_jaehyuk_02b_seen")
		_expect(SCHEDULE.select(rows, 105, flags), "", "do not replay favor or offer")
		flags.erase("arc_jaehyuk_bond_seen")
		flags.arc_jaehyuk_01b_seen = true
		_expect(SCHEDULE.select(rows, 105, flags), BOND, "missing bond remains recoverable")
		flags.erase("arc_jaehyuk_reunion_seen")
		GameState.event_log = [{"event_id": preload("res://systems/YearOneFilm.gd").DAEUN_FIRST, "turn": 101}]
		_expect(SCHEDULE.select(rows, 105, flags), "" if full else "arc_jaehyuk_01_reunion",
				"missing reunion must not skip to friendship")
		GameState.event_log = []


func _check_jaehyuk_investment_order() -> void:
	const WAIT := "arc_jaehyuk_wait"
	const WARNING := "arc_jaehyuk_hyunsu_warning"
	const GHOST := "arc_jaehyuk_04a_ghost"
	var saved_flags := GameState.flags
	var saved_cast := GameState.cast
	var saved_log := GameState.event_log
	var saved_queue := GameState.deferred_events
	var saved_turn: int = GameState.turn
	var game = load("res://scenes/MainGame.gd").new()
	GameState.cast = {"jaehyuk": {"flags": {"invested": true}}}
	for paid_flag in ["jaehyuk_partial", "jaehyuk_trusted_fully"]:
		for start in [104, 107, 112, 113, 116]:
			var flags := {"arc_jaehyuk_pitch_seen": true}
			flags[paid_flag] = true
			GameState.flags = flags
			GameState.event_log = [{"event_id": "arc_jaehyuk_03_pitch", "turn": start,
					"choice_index": 1 if paid_flag == "jaehyuk_partial" else 0}]
			GameState.deferred_events = []
			for stage in [[WAIT, 2], [WARNING, 4], [GHOST, 12]]:
				var due: int = start + stage[1]
				GameState.deferred_events = [{"event_id": stage[0], "trigger_turn": due}]
				_expect(game._jaehyuk_investment_event_id(due - 1, flags), "", "pending " + stage[0])
				_expect(str(GameState.deferred_events.size()), "1", "preview kept " + stage[0])
				GameState.turn = due
				GameState.claim_deferred_event(stage[0], due)
				_expect(game._jaehyuk_investment_event_id(due, flags), stage[0], "due " + stage[0])
				flags["arc_jaehyuk_ghost_seen" if stage[0] == GHOST else stage[0] + "_seen"] = true
			_expect(game._jaehyuk_investment_event_id(start + 13, flags), "", "no repeat after loss")
	GameState.event_log = []
	var old := {"arc_jaehyuk_pitch_seen": true, "jaehyuk_partial": true}
	GameState.flags = old
	_expect(game._jaehyuk_investment_event_id(115, old), WARNING, "undated late save")
	old.arc_jaehyuk_hyunsu_warning_seen = true
	_expect(game._jaehyuk_investment_event_id(109, old), "", "old warning predated wait")
	_expect(game._jaehyuk_investment_event_id(116, old), GHOST, "old investment still resolves")
	GameState.flags = saved_flags
	GameState.cast = saved_cast
	GameState.event_log = saved_log
	GameState.deferred_events = saved_queue
	GameState.turn = saved_turn
	game.free()


func _check_jaehyuk_consequences() -> void:
	const SLOT := "jaehyuk_consequences"
	const NEWS := "arc_jaehyuk_aftermath"
	const MIRROR := "arc_jaehyuk_mirror"
	var saved_flags := GameState.flags
	var saved_queue := GameState.deferred_events
	var saved_route: String = GameState.player_route
	var flags := {}
	GameState.flags = flags
	GameState.deferred_events = []
	GameState.player_route = "직장형"
	_expect(SCHEDULE.pick(SLOT, 60, flags), "", "no prior fallout")
	for prior in ["arc_jaehyuk_ghost_seen", "arc_jaehyuk_counter_seen"]:
		flags[prior] = true
		_expect(SCHEDULE.pick(SLOT, 49, flags), "", "no early news")
		_expect(SCHEDULE.pick(SLOT, 50, flags), NEWS, prior)
		GameState.deferred_events = [{"event_id": NEWS, "trigger_turn": 119}]
		_expect(SCHEDULE.pick(SLOT, 118, flags), "", "news already queued")
		GameState.deferred_events = []
		flags.erase(prior)
	flags.arc_jaehyuk_aftermath_seen = true
	_expect(SCHEDULE.pick(SLOT, 59, flags), "", "news alone does not move the date")
	_expect(SCHEDULE.pick(SLOT, 60, flags), MIRROR, "old guarantee request")
	flags.merge({"route_invest": true, "arc_daeun_met": true, "daeun_chose_her": true,
			"arc_jaehyuk_reunion_seen": true})
	GameState.player_route = "투자형"
	_expect(SCHEDULE.pick(SLOT, 208, flags), "", "leave the expanded decision open")
	_expect(SCHEDULE.pick(SLOT, 209, flags), MIRROR, "missed property entry")
	flags.daeun_let_her_go = true
	_expect(SCHEDULE.pick(SLOT, 60, flags), MIRROR, "separated before the reservation")
	flags.erase("daeun_let_her_go")
	for due in [208, 209, 210]:
		var pending := [{"event_id": MIRROR, "trigger_turn": due}]
		GameState.deferred_events = pending.duplicate(true)
		_expect(SCHEDULE.pick(SLOT, 209, flags), "", "queued guarantee takes precedence")
		if GameState.deferred_events != pending:
			errors.append("preview consumed the guarantee")
	GameState.deferred_events = []
	for flag in ["arc_jaehyuk_mirror_seen", "refused_jaehyuk_guarantee",
			"vouched_jaehyuk_guarantee", "blocked_jaehyuk_guarantee"]:
		flags[flag] = true
		_expect(SCHEDULE.pick(SLOT, 240, flags), "", "single receipt resolves guarantee: " + flag)
		flags.erase(flag)
	GameState.player_route = saved_route
	GameState.flags = saved_flags
	GameState.deferred_events = saved_queue


func _check_exam_ticket() -> void:
	const SPEECH := preload("res://systems/JiyeonSpeech.gd")
	const OUT := preload("res://systems/LaterOutings.gd")
	const ID := OUT.JIYEON_DEPARTURE
	const POSTCARD := SPEECH.VISITS.BUSAN_POSTCARD
	const SLOT := "third_year_returns"
	var original_language := LocaleManager.language
	GameState.start_new_game()
	GameState.turn = 110
	var f := {"arc_jiyeon_offer_seen":true, "jiyeon_had_coffee":true,
		"autumn_guest_seen":true, "arc_jiyeon_real_reason_seen":true}
	GameState.flags = f
	for warned in [true,false]:
		f.warned_about_jiyeon = warned
		for week in [86,90,91,94,102,110,240]:
			_expect(SCHEDULE.pick("jiyeon_disclosure", week, f), "", "no disclosure after noodles")
	_expect(SCHEDULE.pick(SLOT,102,f),"","no year-three reunion after noodles")
	_expect(SCHEDULE.pick(SLOT,110,f),ID,"a move without the presale")
	f.arc_jiyeon_truth_seen = true
	_expect(SCHEDULE.pick("jiyeon_disclosure",91,f),"arc_jiyeon_05_epilogue","prior disclosure")
	f.arc_jiyeon_epilogue_seen = true
	_expect(SCHEDULE.pick(SLOT,102,f),"arc_jiyeon_year3","prior epilogue")
	f.erase("arc_jiyeon_truth_seen")
	_expect(SCHEDULE.pick(SLOT,102,f),"","a stale flag cannot start a new reunion")
	f.jiyeon_romance_started = true
	_expect(SPEECH.live(ID),"","no exam answer")
	f.jiyeon_exam_accepted = true
	for flag in SPEECH.VISITS.J_END + ["daeun_romance_started"]:
		f[flag] = true
		_expect(SPEECH.live(ID),"","not dating after " + str(flag))
		f.erase(flag)
	_expect(SPEECH.live(ID),SPEECH.TICKET,"dating since the exam")
	var original: Dictionary = DataRegistry.find_event(ID)
	var untouched := original.duplicate(true)
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		var event := SPEECH.spoken_event(original, SPEECH.live(ID))
		var words: Dictionary = SPEECH.WORDS.data[SPEECH.TICKET][ID]
		_expect(event.title,words.title[lang],"ticket title " + lang)
		_expect(event.description,words.description[lang],"ticket body " + lang)
		for n in 3:
			var wanted: Dictionary = original.choices[n].duplicate(true)
			wanted.text = words["text"+str(n)][lang]
			wanted.result_text = words["result_text"+str(n)][lang]
			if event.choices[n] != wanted:
				errors.append("farewell choice, order or effects changed")
			f[OUT.STATE] = {"ticket":{"stage":1}}
			_expect(OUT.page("ticket"),OUT.line("couple_ticket_1"),"station message")
			GameState.event_log = [{"event_id":ID, "choice_index":n, SPEECH.TICKET:true}]
			_expect(OUT.result(ID,n,wanted.result_text),wanted.result_text,"farewell by phone")
			f[OUT.STATE].ticket.stage = 2
			_expect(OUT.result(ID,n,wanted.result_text,event.get(SPEECH.TICKET,false)),OUT.line("couple_gate_text_"+str(n)),"gate")
			GameState.event_log.back().erase(SPEECH.TICKET)
			_expect(SPEECH.at_result(ID),"","old result stays unchanged")
			_expect(OUT.result(ID,n,""),OUT.line("gate_text_"+str(n)),"old station receipt")
	if original != untouched:
		errors.append("ticket leaked into another run")
	LocaleManager.language = original_language
	GameState.turn = 150
	f.jiyeon_sent_off_well = true
	GameState.add_deferred_event(POSTCARD,16)
	if GameState.has_deferred_event(POSTCARD) or EventManager.deferred_event_is_eligible(POSTCARD):
		errors.append("partner learned about the office before the business card")
	f.erase("jiyeon_exam_accepted")
	GameState.add_deferred_event(POSTCARD,16)
	if not GameState.has_deferred_event(POSTCARD) or not EventManager.deferred_event_is_eligible(POSTCARD):
		errors.append("missing postcard for a legacy acquaintance")
	f.jiyeon_exam_accepted = true
	if EventManager.deferred_event_is_eligible(POSTCARD):
		errors.append("stale queued postcard reached the partner")
	GameState.turn = 225
	f.arc_jiyeon_year5_news_seen = true
	f[SPEECH.TICKET] = true
	GameState.deferred_events.clear()
	GameState.add_deferred_event(POSTCARD, 1)
	if SPEECH.VISITS.exam_couple() or GameState.has_deferred_event(POSTCARD) or EventManager.deferred_event_is_eligible(POSTCARD):
		errors.append("the W194 separation made the W110 farewell news again")
