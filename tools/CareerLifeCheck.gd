extends Node
## Fixtures check gates and settlement. The separate product runs start at the title.
const LIFE := preload("res://systems/CareerLife.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const CONTRACT := preload("res://systems/CareerContract.gd")
const CLUB := preload("res://scenes/HoldemClub.gd")
const MAIN := preload("res://scenes/MainGame.gd")
var failures: Array[String] = []


func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)


func begin(week: int, cash: int) -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.turn = week
	GameState.add_settled_cash(cash - GameState.money)


func _ready() -> void:
	var qa := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file() != qa:
		push_error("CareerLifeCheck requires the isolated StoryNameplateBootstrap.")
		get_tree().quit(1)
		return
	AudioManager.sfx_enabled = false
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		for key in LIFE.WORDS.data:
			check(not LIFE.line(key).is_empty(), lang + " missing " + key)
		_wedding()
		_shop()
		_startup()
		_ending()
	await _holdem()
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("CAREER_LIFE_OK languages=5 wedding store startup save shortage holdem")
	get_tree().quit(0 if failures.is_empty() else 1)


func _wedding() -> void:
	begin(175, 6756804)
	var event: Dictionary = DataRegistry.find_event(LIFE.WEDDING)
	check(event.choices.size() == 3, "wedding choices")
	if event.choices.size() != 3: return
	for i in [0, 1]:
		check(not GameState.apply_choice(event, event.choices[i]), "unfunded ceremony")
		check(GameState.money == 6756804, "refusal charged")
	check(GameState.apply_choice(event, event.choices[2]), "no-cost promise")
	check(GameState.money == 6756804 and GameState.flags.get("daeun_wedding_small", false), "promise continuity")
	for i in [0, 1]:
		var cost := 8000000 if i == 0 else 31000000
		begin(175, cost + 1234567)
		check(LIFE.wedding_label(event, i, "").contains(LIFE.BUDGET.won(1234567)), "quote")
		check(GameState.apply_choice(event, event.choices[i]) and GameState.money == 1234567, "ceremony cash")


func _shop() -> void:
	begin(98, 20000000)
	LIFE.appoint("job_01", "store1", 1470000)
	check(not CONTRACT.corporate(), "retail offered corporate transfer")
	LIFE.commit(98, "store_keys", 0)
	GameState.turn = 191
	check(LIFE.scene(191).get("id") == "buy_shop", "missing partnership")
	var state: Dictionary = GameState.serialize().duplicate(true)
	GameState.add_settled_cash(-9000000)
	check(LIFE.commit(191, "buy_shop", 0).is_empty(), "stale quote spent rent")
	GameState.load_from_dict(state)
	check(LIFE.answer("store_keys") == 0 and LIFE.role(GameState.current_job) == LIFE.line("keyholder"), "lost responsibility")
	LIFE.commit(191, "buy_shop", 0)
	check(GameState.money == 8000000 and GameState.get_payable_job_salary() == 2190000, "shop economics")
	check(LIFE.commit(191, "buy_shop", 0).is_empty() and GameState.money == 8000000, "double purchase")
	check(SaveManager.save_game(10, {}, {"qa_fixture": true}), "save owner")
	GameState.start_new_game()
	check(SaveManager.load_game(10), "load owner")
	check(LIFE.answer("buy_shop") == 0 and GameState.money == 8000000 and LIFE.role(GameState.current_job) == LIFE.line("owner"), "disk receipt")
	check(LIFE.scene(191).is_empty(), "purchase offered on reload")


func _startup() -> void:
	begin(99, 10000000)
	LIFE.appoint("job_03", "office1", 2530000)
	var event: Dictionary = DataRegistry.find_event("drama_startup_offer")
	check(GameState.apply_choice(event, event.choices[0]), "option offer refused")
	check(not GameState.current_job.is_empty() and GameState.monthly_income == 0, "option salary")
	check(not CONTRACT.corporate(), "founder received transfer")
	GameState.flags["startup_growing"] = true
	for week in [113, 126, 142, 157, 174]:
		GameState.turn = week
		var day := LIFE.scene(week)
		check(not day.is_empty(), "missing startup decision")
		if day.is_empty(): return
		LIFE.commit(week, day.id, 0 if week < 174 else 1)
	check(GameState.get_payable_job_salary() == 1350000, "pivot renewal salary")
	check(GameState.leave_current_job(false) and GameState.monthly_income == 0, "residual pay")


func _ending() -> void:
	begin(39, 0)
	GameState.health = 0
	GameState.flags["living_weeks"] = {"38": {"streak": 3}}
	var main := MAIN.new()
	var original := {"id": "burnout", "title": "work"}
	check(main._gamble_ending_display(original).title == LIFE.line("empty_title"), "hunger title")
	GameState.flags["living_weeks"].clear()
	check(main._gamble_ending_display(original).title == "work", "real overwork replaced")
	main.free()


func _holdem() -> void:
	begin(153, 48460000)
	for id in ["casino_club_introduced", "gamble_high_room_accepted", "gamble_high_stakes_seen"]:
		GameState.flags[id] = true
	GameState.flags["branch_habit_state"] = {"visits": {"holdem": 9}}
	var club := CLUB.new()
	add_child(club)
	await get_tree().process_frame
	club._apply_stake_ladder()
	club._open_session()
	club._show_buyin_screen()
	check(50000 in club._affordable_buyins() and 50000000 not in club._affordable_buyins(), "low stakes unavailable")
	GameState.add_settled_cash(3140000)
	club._buy_in = 50000000
	club._start_hand()
	check(club._armed_buyin == 50000000 and club._hands_played == 0 and club._big_blind() == 1000000, "risk confirmation")
	club._pad_cycle_buyin(-1)
	check(club._armed_buyin == 0 and club._big_blind() == 100000, "wrong high blinds")
	club._buy_in = 50000
	club._sync_buyin_to_affordable()
	check(club._big_blind() == 10000, "wrong entry blinds")
	club.queue_free()
