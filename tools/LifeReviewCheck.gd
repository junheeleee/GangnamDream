extends "res://tools/R3PropertyFinanceCheck.gd"
## Boundary fixtures only. Never counted as a playthrough.
const REVIEW := preload("res://systems/LifeReview.gd")
const LIFE := preload("res://systems/LifeDecisions.gd")
const BUDGET := preload("res://systems/LivingBudget.gd")
const FULL := preload("res://systems/FullStoryFlow.gd")


func reset_life(at: int) -> void:
	GameState.start_new_game()
	GameState.flags[FULL.STATE_KEY] = {"profile": FULL.PROFILE_FULL}
	GameState.turn = at


func _ready() -> void:
	var qa := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file() != qa:
		push_error("LifeReviewCheck requires the isolated StoryNameplateBootstrap.")
		get_tree().quit(1)
		return
	AudioManager.sfx_enabled = false
	_check_receipts()
	_check_shifts()
	_check_couple()
	_check_markets()
	_check_contract()
	await _release_audio_for_exit()
	for failure in _failures: push_error(failure)
	if _failures.is_empty():
		print("LIFE_REVIEW_OK locales=5 dated_family=2 contract=3 idempotent mastery losses wedding founder")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_receipts() -> void:
	reset_life(121)
	_expect(LIFE.scene(121, 0).cost == 0, "offered spending food money")
	var balance: float = GameState.money
	LIFE.commit(121, "proof", 1, 150000)
	_expect(GameState.money == balance - 140000, "once")
	_cold_load()
	LIFE.commit(121, "proof", 1, 150000)
	_expect(GameState.money == balance - 140000 and LIFE.scene(121, 150000).is_empty(), "duplicate after reload")
	GameState.turn = 137
	LIFE.commit(137, "route", 0, 0)
	_expect(LIFE.burden(138).x > 0 and LIFE.burden(139) == Vector2i.ZERO, "work promise not bounded")


func _check_shifts() -> void:
	reset_life(96)
	var rows := {}
	for w in 24:
		rows[str(w + 1)] = [{"returns": 0, "kind": "store"}]
	GameState.flags[BUDGET.COVER] = rows
	_expect(BUDGET.load_size("store", 0) == 5, "year two changed")
	GameState.turn = 97
	_expect(BUDGET.grade("store") == 2 and BUDGET.load_size("store", 0) == 5 and BUDGET.load_size("cover", 0) == 9, "wrong mastery")
	_expect(BUDGET.load_size("store", 0, "store", 1) == 6, "recheck")
	for w in range(24, 48):
		rows[str(w + 1)] = [{"returns": 0, "kind": "store"}]
	GameState.turn = 145
	_expect(BUDGET.grade("store") == 3 and BUDGET.load_size("store", 0) == 5 and BUDGET.load_size("store", 0, "store", 1) == 6, "veteran")
	_expect(BUDGET.wage("store", 0) == 70000 and BUDGET.MAX_SHIFTS == 5, "pay or limit")


func _check_couple() -> void:
	reset_life(194)
	for entry in [["y5_feelings", 194, "feelings", 197], ["first_night", 197, "proposal", 201],
			["proposal", 201, "home", 205], ["our_home", 205, "meet", 208],
			["families_meet", 208, "prep", 211], ["wedding_prep", 211, "day", 216]]:
		GameState.event_log.append({"event_id": "arc_daeun_" + entry[0], "turn": entry[1], "choice_index": 0})
		GameState.turn = entry[3]
		if entry[0] == "families_meet": GameState.flags["arc_daeun_families_seen"] = true
		if entry[0] == "wedding_prep": GameState.flags["arc_daeun_wedding_seen"] = true
		_expect(not LIFE.ready(entry[2], entry[3] - 1, false) and LIFE.ready(entry[2], entry[3], false), "date " + entry[2])
	GameState.flags["daeun_married"] = true
	_expect(REVIEW._couple() == "promise", "engagement became a wedding")
	GameState.flags["arc_daeun_wedding_day_seen"] = true
	_expect(REVIEW._couple() == "tomorrow", "late wedding")
	var receipt := {"title": "base", "id": "with_daeun"}
	var before := REVIEW.edition(receipt, GameState.CAREER_AFTERWORD.read())
	for row in GameState.event_log:
		if row.event_id == "arc_daeun_our_home": row.choice_index = 1
		if row.event_id == "arc_daeun_wedding_prep": row.choice_index = 2
	var after := REVIEW.edition(receipt, GameState.CAREER_AFTERWORD.read())
	_expect(before.title != after.title and after.title == LIFE.line("sharedTitle"), "family finances")
	GameState.flags["daeun_divorced"] = true
	_expect(REVIEW._couple() == "", "restored a divorce")


func _check_markets() -> void:
	reset_life(237)
	LIFE.record_visit("trading", {"trade_book": {"orders": [
		{"side": "buy", "cash": -100000000}, {"side": "sell", "cost_estimated": true, "profit": -999999}],
		"bank": {"borrowed_won": 10000000}}}, 237)
	_expect(LIFE.market().is_empty(), "principal, loan or estimated basis counted as profit")
	LIFE.record_visit("trading", {"trade_book": {"orders": [{"side": "sell", "profit": 1100000}, {"side": "sell", "profit": -900000}]}}, 237)
	_expect(LIFE.market()["237trade"].net == 200000, "realized net")
	LIFE.record_visit("holdem", {"rounds": 2, "net": -100000000}, 237)
	_expect(LIFE.scene(237, 50000).is_empty(), "same week")
	GameState.turn = 238
	LIFE.commit(238, "237bet", 1, 0)
	_cold_load()
	_expect(LIFE.burden(238).y > LIFE.burden(239).y and LIFE.burden(242).y == 0, "aftershock")
	_expect(LIFE.scene(238, 0).is_empty(), "duplicate response")
	reset_life(201)
	GameState.flags["startup_founded"] = true
	GameState.flags["startup_growing"] = true
	GameState.flags["career_decisions"] = {"invoice": {"week": 126, "pick": 1}, "renew": {"week": 174, "pick": 1}, "ownership": {"week": 191, "pick": 0}}
	_expect(not LIFE._offer(201, LIFE.FEE - 1), "food encroachment")
	GameState.add_settled_cash(LIFE.FEE)
	LIFE.commit(201, "audit", 0, LIFE.FEE)
	_expect(GameState.FOUNDER_CONTRACT.reserved() and GameState.FOUNDER_CONTRACT.next_event(207) != "", "earned reservation")


func _check_contract() -> void:
	reset_life(240)
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		for key in LIFE.COPY.data:
			_expect(not LIFE.line(key).is_empty() and LIFE.line(key).count("%") == LIFE.COPY.data[key].ko.count("%"), lang + key)
		var original := {"title": "original", "id": "healthy_retirement", "description": "original"}
		var titles := {}
		for i in 3:
			GameState.career_contract_receipts["235"] = {"event_id": "arc_y5_contract_execution_career", "choice_index": i}
			var work := GameState.CAREER_AFTERWORD.read()
			var edition := REVIEW.edition(original, work)
			titles[edition.title] = true
			_expect(edition.id == original.id and original.title == "original" and work.beats.size() == work.images.size() and work.beats.size() == work.titles.size(), "edition")
		_expect(titles.size() == 3, "three contracts shared title")
		GameState.career_contract_receipts.clear()
		GameState.flags["father_passed"] = true
		for i in 2:
			GameState.event_log.clear()
			GameState.event_log.append({"event_id": "arc_father_passing", "turn": 188, "choice_index": i})
			var work := GameState.CAREER_AFTERWORD.read()
			var edition := REVIEW.edition({"id": "ordinary_life"}, work)
			var key := "train" if i == 0 else "deal"
			_expect(edition.title == LIFE.line(key + "Title") and work.beats[0] == LIFE.line(key) and work.aftermath.has(LIFE.line(key + "After")), "father receipt")
