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
		_work_history()
		_work_years()
		_second_shop()
		_ending()
	await _holdem()
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("CAREER_LIFE_OK languages=5 wedding store startup save shortage holdem annual=15x4 second_shop=8 tiers=3")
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


func _work_history() -> void:
	begin(1, 10000000)
	var jobs := preload("res://systems/JobSystem.gd").new()
	GameState.intelligence = 85
	GameState.appearance = 60
	check(jobs.apply_for_job("job_01").success, "first job")
	for tier in [2, 3, 4]:
		var id := ["", "", "job_06", "job_12", "job_15"][tier] as String
		var months: int = jobs.EXPERIENCE[tier]
		var before: Dictionary = GameState.current_job.duplicate(true)
		var old_pay: float = GameState.monthly_income
		GameState.flags["career_months_total"] = months
		GameState.flags["paid_job_tier"] = tier - 2
		check(not jobs.apply_for_job(id).success, "skipped tier " + id)
		GameState.flags["paid_job_tier"] = tier - 1
		GameState.flags["career_months_total"] = months - 1
		check(not jobs.apply_for_job(id).success and GameState.current_job == before and GameState.monthly_income == old_pay, "premature application " + id)
		GameState.flags["career_months_total"] = months
		var job: Dictionary = DataRegistry.get_job(id)
		var quoted: Dictionary = jobs.get_available_jobs().filter(func(j): return j.id == id)[0]
		check(quoted.eligible and not quoted.locked and jobs.apply_for_job(id).success, "eligible experience " + id)
		check(GameState.get_payable_job_salary() == quoted.base_salary and quoted.base_salary < job.base_salary, "starting pay " + id)
		GameState.current_job["max_promotions"] = 0
		for month in range(6):
			GameState.work_performance = 0 if month == 5 else 100
			jobs.process_monthly_job()
			check(GameState.monthly_income == quoted.base_salary, "review awarded early " + id)
		var state: Dictionary = GameState.serialize().duplicate(true)
		GameState.load_from_dict(state)
		GameState.work_performance = 100
		jobs.process_monthly_job()
		jobs.process_monthly_job()
		check(GameState.monthly_income == job.base_salary and not GameState.current_job.has("review_balance"), "review not paid exactly once " + id)
	jobs.free()


func _work_years() -> void:
	for j in range(1, 16):
		begin(60, 30000000)
		var job := "job_%02d" % j
		LIFE.appoint(job, "", 1500000)
		if j == 3: GameState.flags["hanbit_fieldwork"] = {"started": 60}
		for i in LIFE.PROJECT_WEEKS.size():
			var week: int = LIFE.PROJECT_WEEKS[i]
			GameState.turn = week
			var beat := LIFE.scene(week)
			check(not beat.is_empty(), "missing work year " + job)
			if beat.is_empty(): break
			var pick := i % 2
			var state: Dictionary = GameState.serialize().duplicate(true)
			var before: float = GameState.money
			var reply := LIFE.commit(week, beat.id, pick)
			check(not reply.is_empty() and GameState.money == before + (180000 if pick == 0 else 0), "wrong work pay " + job)
			check(LIFE.commit(week, beat.id, pick).is_empty(), "duplicate shift " + job)
			var memory := LIFE.year_memory(LIFE.RETURNS[i], "...")
			check(memory != "...", "missing return " + job)
			GameState.load_from_dict(state)
			LIFE.commit(week, beat.id, 1 - pick)
			check(LIFE.year_memory(LIFE.RETURNS[i], "...") != memory, "same return " + job)


func _second_shop() -> void:
	for split in [true, false]:
		for support in [0, 1]:
			for renew in [0, 1]:
				begin(113, 10000000)
				if split:
					GameState.flags["startup_founded"] = true
					LIFE.appoint("job_03", "", 2200000)
				else:
					LIFE.appoint("job_11", "options", 0)
				GameState.flags["startup_growing"] = true
				for week in [113, 126, 142, 157, 164]:
					GameState.turn = week
					var day := LIFE.scene(week)
					check(not day.is_empty(), "second shop " + str(week))
					if day.is_empty(): return
					LIFE.commit(week, day.id, support if week == 164 else 1)
				GameState.turn = 174
				var restored: Dictionary = GameState.serialize().duplicate(true)
				GameState.load_from_dict(restored)
				var cash: float = GameState.money
				var pay: float = GameState.monthly_income
				var fee := 450000 if renew == 0 else 900000 + (600000 if support == 0 else 850000)
				check(not LIFE.commit(174, "renew", renew).is_empty(), "renewal missing")
				check(LIFE.commit(174, "renew", renew).is_empty(), "duplicated renewal")
				check(GameState.money == cash + (fee if split else 0) and GameState.monthly_income == pay + (0 if split else fee), "support ledger")
				check(LIFE.book().renew.has("support_cost") == (renew == 1), "pivot still charged support")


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
