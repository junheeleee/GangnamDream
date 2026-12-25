extends Node
## Fixtures check gates and settlement. The separate product runs start at the title.
const LIFE := preload("res://systems/CareerLife.gd")
const YEARS := preload("res://systems/CareerYears.gd")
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
		_employment_changes()
		_startup()
		_work_history()
		_work_years()
		_career_evidence()
		_second_shop()
		_calendars()
		_saved_calendar()
		_incident_restore()
		_career_years()
		_afterword()
		_ending()
	await _holdem()
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("CAREER_LIFE_OK languages=5 career_evidence=1 wedding store startup save shortage holdem annual=15x4 second_shop=8 tiers=3 cases=45x2 night=3on1off relay=15 incidents=5 duty_save=disk signature=15x2 calendars=15x4x5 patterns=6 legacy handoff history")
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


func _employment_changes() -> void:
	# A first assignment in the fourth year still concerns returned shoes.
	# It occupies the same calendar slot as the later shift-planning choice.
	for late in [false, true]:
		_office()
		if late:
			GameState.turn = 139
			GameState.leave_current_job(true)
			LIFE.appoint("job_03", "", 2200000)
			GameState.flags.hanbit_fieldwork.started = 139
		else:
			GameState.turn = 107
			LIFE.commit(107, "job_03_1", 0)
		GameState.turn = 149
		LIFE.commit(149, "job_03_2", 1)
		check(LIFE.book().job_03_2.chapter == ("job_03_1" if late else "job_03_2"), "office case fixture")
		GameState.load_from_dict(GameState.serialize().duplicate(true))
		GameState.turn = 191
		var before: float = GameState.money
		check(LIFE.scene(191).story.contains(LIFE.line("route_credit")) == (not late), "bonus promised for wrong case")
		LIFE.commit(191, "office_offer", 1)
		check(GameState.money == before + (0 if late else 900000), "bonus paid for wrong case")
		check(LIFE.commit(191, "office_offer", 1).is_empty(), "bonus paid twice")
	# Older receipts had a job and a week but no hire date.
	for hired in [25, 187]:
		_office()
		GameState.flags.job_started_turn = hired
		GameState.flags.hanbit_fieldwork.started = hired
		GameState.flags[LIFE.BOOK] = {"office_case2": {"job": "job_03", "week": 164, "pick": 1}}
		GameState.turn = 191
		check(LIFE.scene(191).story.contains(LIFE.line("route_credit")) == (hired == 25), "legacy bonus from previous posting")
	begin(98, 20000000)
	LIFE.appoint("job_01", "store1", 1470000)
	LIFE.commit(98, "store_keys", 0)
	var keys: Dictionary = GameState.serialize().duplicate(true)
	GameState.turn = 139
	GameState.leave_current_job(true)
	LIFE.appoint("job_01", "store1", 1470000)
	GameState.turn = 191
	check(LIFE.scene(191).id == "store_offer" and LIFE.commit(191, "buy_shop", 0).is_empty(), "old keys purchased a new store")
	GameState.load_from_dict(keys)
	GameState.turn = 191
	LIFE.commit(191, "buy_shop", 0)
	var owner: Dictionary = GameState.serialize().duplicate(true)
	for track in ["store", "rider", "field"]:
		GameState.load_from_dict(owner.duplicate(true))
		GameState.turn = 199
		GameState.leave_current_job(true)
		if track != "field": LIFE.appoint("job_01" if track == "store" else "job_02", "", 1500000)
		GameState.turn = 204
		check(LIFE.scene(204).id == track + "_lead" and LIFE.commit(204, "shop_books", 0).is_empty(), "former store ledger " + track)
		check(LIFE.book().buy_shop.pick == 0, "lost past purchase")
		GameState.turn = 234
		check(LIFE.scene(234).id == track + "_last", "former store ending " + track)
	GameState.load_from_dict(owner.duplicate(true))
	GameState.turn = 204
	check(not LIFE.commit(204, "shop_books", 0).is_empty(), "owner lost shop books")
	GameState.turn = 222
	check(LIFE.scene(222).story.contains(LIFE.line("lead0")), "owner lost own rota")
	GameState.leave_current_job(true)
	LIFE.appoint("job_01", "store1", 1470000)
	check(not LIFE.scene(222).story.contains(LIFE.line("lead0")), "inherited former store rota")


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
			var week: int = 60 if i == 0 else YEARS.first_week(i - 1)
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


func _office() -> void:
	begin(25, 5000000)
	LIFE.appoint("job_03", "", 2200000)
	GameState.flags["hanbit_fieldwork"] = {"started": 25}


func _career_evidence() -> void:
	_office()
	GameState.turn = 54
	LIFE.commit(54, "office_letter", 0)
	check(GameState.tendency.career == 0, "ordinary office work counted as specialization")
	GameState.turn = 60
	check(LIFE.commit(60, "office_junior", 0).is_empty() and LIFE.commit(60, "office_case0", -1).is_empty(),
			"stale or cancelled project accepted")
	var prior: Dictionary = GameState.serialize().duplicate(true)
	LIFE.commit(60, "office_case0", 1)
	check(GameState.tendency.career == 0, "alternative to overtime counted")
	GameState.load_from_dict(prior)
	LIFE.commit(60, "office_case0", 0)
	check(GameState.tendency.career == 4 and LIFE.book().office_case0.get("career_points") == 4,
			"missing voluntary project")
	GameState.load_from_dict(GameState.serialize().duplicate(true))
	check(LIFE.commit(60, "office_case0", 0).is_empty() and GameState.tendency.career == 4,
			"reloaded project awarded twice")
	GameState.turn = 83
	LIFE.commit(83, "office_junior", 0)
	check(GameState.tendency.career == 8 and GameState.tendency_realized == "", "two decisions are not three")
	# Crossing the threshold during the result page must not queue the
	# legacy modal: closing that modal advances a second calendar.
	var main := MAIN.new()
	main._full_story_advancing = true
	main._planning = true
	GameState.tendency_awakened.connect(main._on_tendency_awakened)
	GameState.turn = 98
	LIFE.commit(98, "office_transfer", 1)
	check(main._pending_tendency_kind.is_empty(), "career result queued a second modal")
	GameState.tendency_awakened.disconnect(main._on_tendency_awakened)
	check(GameState.tendency.career == 12 and GameState.tendency_realized == "career"
			and GameState.flags.get("pending_spec_career", false), "third decision did not queue specialization")
	check(not MetaProgression._check_title_condition("spec_elite_title"), "awarded before the specialization choice")
	GameState.flags["career_months_total"] = 11
	check(not main._career_specialization_ready(GameState.flags), "short tenure bypassed")
	GameState.flags["career_months_total"] = 12
	check(main._career_specialization_ready(GameState.flags), "eligible office route missing")
	var event: Dictionary = DataRegistry.find_event("arc_spec_career")
	GameState.reputation = 20
	var unlocked: Dictionary = GameState.serialize().duplicate(true)
	for i in [0, 1]:
		GameState.load_from_dict(unlocked.duplicate(true))
		check(GameState.apply_choice(event, event.choices[i]), "specialization refused")
		check(not main._career_specialization_ready(GameState.flags), "choice offered twice")
		check(MetaProgression._check_title_condition("spec_elite_title") == (i == 0), "specialization title mismatch")
	main.free()
	for kind in ["found", "invest"]:
		_office()
		for step in 3: GameState.add_deliberate_tendency(kind)
		GameState.turn = 60
		LIFE.commit(60, "office_case0", 0)
		check(GameState.tendency_realized == kind and not GameState.flags.has("pending_spec_career")
				and GameState.tendency.career == 0, "changed settled route " + kind)
	_office()
	GameState.add_tendency("career", 8)
	GameState.add_tendency("invest", 9)
	GameState.turn = 60
	LIFE.commit(60, "office_case0", 0)
	check(GameState.tendency.career == 12 and GameState.tendency_realized == "", "three point lead is not four")
	begin(60, 5000000)
	LIFE.appoint("job_01", "", 1600000)
	LIFE.commit(60, "store_case0", 0)
	check(GameState.tendency.career == 0, "non-office work forced office specialization")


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
					if week == 164:
						check(day.terms[support].won == (600000 if support == 0 else 850000), "wrong support quote")
					LIFE.commit(week, day.id, support if week == 164 else 1)
				GameState.turn = 174
				var restored: Dictionary = GameState.serialize().duplicate(true)
				GameState.load_from_dict(restored)
				var cash: float = GameState.money
				var pay: float = GameState.monthly_income
				var fee := 450000 if renew == 0 else 900000 + (600000 if support == 0 else 850000)
				var offer: Dictionary = LIFE.scene(174).terms[renew]
				check(offer.won == fee and offer.get("mind", 0) == (-5 if support == 1 and renew == 1 else 0), "wrong renewal card")
				check(not LIFE.commit(174, "renew", renew).is_empty(), "renewal missing")
				check(LIFE.commit(174, "renew", renew).is_empty(), "duplicated renewal")
				check(GameState.money == cash + (fee if split else 0) and GameState.monthly_income == pay + (0 if split else fee), "support ledger")
				check(LIFE.book().renew.has("support_cost") == (renew == 1), "pivot still charged support")
				var self_support: bool = not split and support == 1 and renew == 1
				check(offer.has("night") == self_support, "night terms on wrong card")
				check(YEARS.pressure(178) == (Vector2i(1, 4) if self_support else Vector2i.ZERO), "support duration")
				GameState.turn = 184
				check(LIFE.scene(184).is_empty() != self_support, "unearned relief")
				if self_support:
					for w in range(174, 241):
						var expected: Vector2i = [Vector2i(1, 4), Vector2i(1, 3), Vector2i(1, 3), Vector2i.ZERO][(w - 174) % 4]
						check(YEARS.active_support(w) and YEARS.pressure(w) == expected, "night rota " + str(w))
					var prior: float = GameState.monthly_income
					LIFE.commit(184, "relief_184", 1)
					check(GameState.monthly_income == prior and YEARS.active_support(195), "coverage switched early")
					GameState.turn = 208
					LIFE.commit(208, "relief_208", 0)
					var snapshot: Dictionary = GameState.serialize().duplicate(true)
					GameState.load_from_dict(snapshot)
					check(GameState.monthly_income == prior - 250000 and GameState.get_payable_job_salary() == prior - 250000, "night payroll")
					check(not YEARS.active_support(208) and LIFE.scene(208).is_empty(), "repeat relief")
					GameState.turn = 232
					check(LIFE.scene(232).is_empty(), "night call after handoff")


func _saved_calendar() -> void:
	begin(97, 20000000)
	LIFE.appoint("job_06", "", 2100000)
	# Open with another person, then hand over: the second request moves a week.
	for w in [109, 119, 153, 161, 163]:
		GameState.turn = w
		var day := LIFE.scene(w)
		check(day.has("chapter"), "delivery missing at " + str(w))
		if not day.has("chapter"): return
		LIFE.commit(w, day.id, int(w < 145))
		if w == 119:
			GameState.turn = 152
			check(LIFE.scene(152).is_empty(), "ignored prior handover")
	var amount := int(GameState.money)
	check(SaveManager.save_game(10, {}, {"qa_fixture": true}), "disk mid-review")
	GameState.start_new_game()
	check(SaveManager.load_game(10), "load mid-review")
	check(LIFE.scene(163).is_empty() and YEARS.pressure(163) == Vector2i(3, 8), "duplicate or lost audit")
	check(YEARS.pressure(164) == Vector2i(3, 8) and YEARS.pressure(165) == Vector2i(2, 5), "audit window")
	check(YEARS.pressure(168) == Vector2i.ZERO and YEARS.pressure(169) == Vector2i(2, 5), "scheduled break")
	GameState.turn = 172
	var pay := LIFE.scene(172)
	check(pay.get("id") == "job_06_2_close" and pay.text.contains(LIFE.BUDGET.won(1020000)), "audit fee on disk")
	LIFE.commit(172, "job_06_2_close", 1)
	check(GameState.money == amount + 1020000 and LIFE.scene(172).is_empty(), "audit paid once")
	GameState.turn = 197
	LIFE.commit(197, "job_06_3", 1)
	# V1 players already agreed to five checks and two optional visits.
	LIFE.book().job_06_3["calendar"] = 1
	GameState.turn = 207
	LIFE.commit(207, "job_06_3_take1", 1)
	GameState.turn = 210
	var back := LIFE.scene(210)
	check(back.get("id") == "job_06_3_review", "missing check-in")
	LIFE.commit(210, "job_06_3_review", 0)
	check(SaveManager.save_game(10, {}, {"qa_fixture": true}), "save paid check-in")
	GameState.start_new_game()
	check(SaveManager.load_game(10) and LIFE.scene(210).is_empty(), "repeat check-in")
	check(YEARS.pressure(214) == Vector2i(3, 5) and YEARS.pressure(216) == Vector2i(3, 5), "two extra visits")
	var state: Dictionary = GameState.serialize().duplicate(true)
	var prior := int(GameState.money)
	GameState.turn = 216
	LIFE.appoint("job_06", "", 2200000)
	check(YEARS.pressure(216) == Vector2i.ZERO, "new employer inherited check-in")
	GameState.turn = 221
	check(LIFE.scene(221).is_empty(), "new employer paid previous visit")
	GameState.load_from_dict(state)
	GameState.turn = 221
	LIFE.commit(221, "job_06_3_close", 1)
	check(GameState.money == prior + 150000, "missing check-in pay")
	GameState.turn = 240
	var work := GameState.CAREER_AFTERWORD.read()
	check(work.people.contains(YEARS.CLOCK.text("echo0")) and GameState.CAREER_AFTERWORD.route().is_empty(), "lost visit or false lead")


# Receipts saved before individual calendars carried no calendar version.
func _old_open(key: String) -> void:
	check(LIFE.book().has(key), "v9 opening absent " + key)
	if LIFE.book().has(key): LIFE.book()[key].erase("calendar")


func _incident_restore() -> void:
	begin(197, 30000000)
	LIFE.appoint("job_06", "", 2100000)
	for w in [197, 207, 210]:
		GameState.turn = w
		var day := LIFE.scene(w)
		check(not day.is_empty(), "missing developer case")
		if day.is_empty(): return
		LIFE.commit(w, day.id, int(w != 210))
	GameState.turn = 213
	var before := int(GameState.money)
	var day := LIFE.scene(213)
	check(day.get("id") == "job_06_3_incident", "rollback did not uncover duplicate")
	if day.is_empty(): return
	var state: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	for pick in 2:
		GameState.load_from_dict(state.duplicate(true))
		check(LIFE.scene(213) == day, "pending duplicate lost in restore")
		LIFE.commit(213, day.id, pick)
		check(LIFE.scene(213).is_empty() and GameState.money == before, "incident paid early")
		check(SaveManager.save_game(10, {}, {"qa_fixture": true}), "save after incident")
		GameState.start_new_game()
		check(SaveManager.load_game(10) and LIFE.scene(213).is_empty(), "incident replay")
		var duty := Vector2i(4, 6) if pick else Vector2i(5, 11)
		check(YEARS.pressure(213) == duty and YEARS.pressure(214) == Vector2i.ZERO, "rollback effort")
		var forecast := LIFE.BUDGET.forecast(0, 0)
		var paid := LIFE.BUDGET.settle_week(213)
		check(forecast.health == GameState.health and paid.health == -duty.x and forecast.stress == paid.stress, "late duty forecast")
		var prior := int(GameState.money)
		GameState.turn = 221
		var close := LIFE.scene(221)
		check(close.get("text", "").contains(YEARS.CLOCK.text("job_06_incident" + str(pick))), "missing result")
		LIFE.commit(221, "job_06_3_close", 0)
		check(GameState.money == prior + (210000 if pick else 310000), "rollback pay")
		check(LIFE.commit(221, "job_06_3_close", 0).is_empty(), "duplicate fee")
		GameState.turn = 240
		var after := GameState.CAREER_AFTERWORD.read()
		check(after.people.contains(YEARS.CLOCK.text("job_06_later" + str(pick))), "lost rollback")
	GameState.load_from_dict(state)
	LIFE.appoint("job_06", "", 2200000)
	check(LIFE.scene(213).is_empty() and YEARS.pressure(213) == Vector2i.ZERO, "rehire leaked incident")


func _calendars() -> void:
	var calendars := {}
	var types := {}
	for key in YEARS.CLOCK.TEXT.data:
		check(not YEARS.CLOCK.text(key).strip_edges().is_empty(), "missing clock translation " + key)
	for n in range(1, 16):
		var id := "job_%02d" % n
		for route in 4:
			begin(97, 130000000)
			LIFE.appoint(id, "", 1800000)
			var first_answer := route % 2
			var handoff := route >= 2
			var slots: Array[int] = []
			var fees := 0
			var checks := 0
			var delta := 0
			var roles := 0
			var incidents := 0
			var contract: Array = YEARS.CLOCK.HANDOVER[id]
			var option: Array = contract[first_answer + 1]
			var branch: Array = YEARS.CLOCK.INCIDENT.get(id, [])
			var follow: bool = handoff and not branch.is_empty() and branch[0] == first_answer
			var from := 0
			var finish := 0
			for week in range(97, 241):
				GameState.turn = week
				var y := floori(float(week - 97) / 48)
				var day := LIFE.scene(week)
				if day.get("id", "").begins_with("job_"):
					var key: String = day.id
					var is_start := key == YEARS.prefix(y)
					var is_offer := key.contains("_take")
					var is_review := key.ends_with("_review")
					var pick := int(handoff) if is_offer else first_answer
					check(week not in [98, 113, 126, 139, 142, 157, 174, 187, 188, 191, 192, 204, 222, 227, 234], "conflict " + key)
					check(day.choices[0] != day.choices[1] and not day.text.contains("%d"), "copy " + key)
					check(not day.story.is_empty() and not day.story.contains(YEARS.words("body") % [GameState.health, GameState.mental]), "inline stats " + key)
					if key.ends_with("_close"):
						var last_page: String = day.story.split("\n\n", false)[-1]
						if y == 1:
							check(last_page.contains(YEARS.extra("mentor_call")), "missing night call " + key)
						if y == 2 and YEARS.THREADS.has(id) and not handoff:
							var topic: String = YEARS.THREADS[id][first_answer]
							var prompt: String = YEARS.CONSEQUENCES.text(topic).split("\n\n", false)[-1]
							check(last_page.contains(prompt), "choice separated from " + topic)
					if not (y == 2 and key.ends_with("_close")):
						check(day.terms.size() == 2, "missing choice costs " + key)
					slots.append(week)
					var before: float = GameState.money
					var reply := LIFE.commit(week, key, pick)
					check(not reply.is_empty() and LIFE.scene(week).is_empty(), "uncommitted " + key)
					check(LIFE.commit(week, key, pick).is_empty() and LIFE.label(key, pick) == day.choices[pick], "replayed " + key)
					var expect := 0
					if is_start:
						if not pick: expect = 180000
						var plan := YEARS.schedule(y)
						from = plan.start
						finish = plan.finish
						check(week < from and finish <= [138, 178, 226][y], "late " + key)
						check(plan.shifts.size() == 10 and plan.shifts[9] == finish - 1, "hours " + key)
						types[plan.pattern] = true
						delta = 0
					elif is_offer:
						check(from == week and day.text.contains(str(finish)), "callback " + key)
					elif is_review:
						var kind: String = "return" if handoff else YEARS.CLOCK.ROSTER[id][0]
						if kind == "audit" and not pick: delta = 120000
						if kind == "split" and pick: delta = -150000
						if kind == "return":
							delta = option[3]
							var offer: Dictionary = day.terms[pick]
							check(offer.won == delta and offer.hp == -option[1] and offer.mind == -option[2] and offer.has("dates"), "wrong card " + key)
							check(day.text.contains(YEARS.CLOCK.terms(YEARS.schedule(y), pick)), "unquoted duty")
						check(YEARS.memory(YEARS.prefix(y)).contains(day.choices[pick]), "review not remembered " + key)
						check(YEARS.pressure(week) != Vector2i.ZERO, "free adjustment")
						checks += 1
						if n == 6:
							var save: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
							GameState.load_from_dict(save)
							check(LIFE.scene(week).is_empty() and YEARS.pressure(week) != Vector2i.ZERO, "replay after reload")
					elif key.ends_with("_incident"):
						incidents += 1
						check(day.terms[0].hp == -branch[2] and day.terms[0].mind == -branch[3] and day.terms[0].won == branch[4] and not day.terms[1].has("won"), "wrong extra cost " + key)
						check(follow and week == YEARS.schedule(y).shifts[branch[1]], "wrong incident " + id)
						if not pick: delta += branch[4]
						check(YEARS.memory(YEARS.prefix(y)).contains(day.choices[pick]), "lost intervention")
					else:
						check(week == finish and key.ends_with("_close"), "deadline " + key)
						expect = delta
						if not handoff:
							expect += 450000 + int(GameState.current_job.tier) * 150000 + (0 if first_answer else 150000)
							if y == 0 and pick: expect /= 2
							if y == 1 and not pick: expect += 180000
						fees += 1
					check(GameState.money == before + expect, "wrong pay " + key)
				if week in [186, 187, 188, 189]:
					check(YEARS.pressure(week) == Vector2i.ZERO, "crisis overlap " + id)
				if week >= 193 and YEARS.pressure(week) != Vector2i.ZERO: roles += 1
			check(checks == 1 and fees == (1 if handoff else 3), "review count " + id)
			check(incidents == int(follow), "incident count " + id)
			check(roles == (contract[0].size() + option[0].size() if handoff else 10), "unbalanced handover " + id)
			var work := GameState.CAREER_AFTERWORD.read()
			check(work.people.contains(YEARS.extra(id + "_after" + str(first_answer))), "wrong signer " + id)
			if handoff:
				var echo := id + ("_later" if follow else "_left") + str(first_answer)
				check(work.people.contains(YEARS.CLOCK.text(echo)), "missing return " + id)
				check(GameState.CAREER_AFTERWORD.route().is_empty(), "paid route after handoff")
			else:
				check(GameState.CAREER_AFTERWORD.route() == ("balanced_life" if first_answer else "career_climber"), "missing signed route " + id)
			calendars[str(slots)] = true
	check(types.size() == 6 and calendars.size() == 60, "calendar variety")


func _career_years() -> void:
	var seen := {}
	for n in range(1, 16):
		var id := "job_%02d" % n
		for route in [0, 1]:
			begin(118, 30000000)
			LIFE.appoint(id, "", 1800000)
			for y in 3:
				var first: int = YEARS.OPEN[y]
				var start: int = YEARS.TAKE[y]
				var finish: int = YEARS.CLOSE[y]
				GameState.turn = first
				var day := LIFE.scene(first)
				if day.is_empty():
					check(false, "career absent " + id)
					continue
				var key := id + "_" + str(y + 1)
				check(day.id == key and day.chapter == key, "wrong employer " + key)
				if not route:
					var question: String = day.text.split("\n")[0]
					check(not seen.has(question), "repeated job scene " + question)
					seen[question] = true
				check(not LIFE.commit(first, key, route).is_empty(), "choice " + key)
				_old_open(key)
				GameState.turn = start
				day = LIFE.scene(start)
				if day.is_empty():
					check(false, "missing callback " + key)
					continue
				check(day.text.contains(YEARS.words(key + "_reply" + str(route))), "wrong reply " + key)
				check(day.choices[0] == YEARS.words(key + "_take" + str(route)), "wrong offer " + key)
				check(day.choices[0] != YEARS.words(key + "_take" + str(1 - route)), "identical offers " + key)
				var before: float = GameState.money
				LIFE.commit(start, day.id, 0)
				var eligible := n not in [1, 2, 11, 13]
				check(GameState.tendency.career == (4 * (y + 1) if eligible else 0), "career assignment evidence " + key)
				check(before == GameState.money, "premature pay")
				var duty := Vector2i(3, 6) if route == 0 else Vector2i(2, 5)
				if route == 1 and y == 2: duty = Vector2i(2, 4)
				var relief: bool = y == 1 and route == 1
				for week in range(start, finish):
					var expected := Vector2i.ZERO if relief and week in [start, finish - 1] else duty
					check(YEARS.pressure(week) == expected, "missing duty " + id)
				check(YEARS.pressure(finish) == Vector2i.ZERO, "endless duty " + id)
				var plan := LIFE.BUDGET.workload(start, 0, false)
				if relief: duty = Vector2i.ZERO
				check(plan.health == -duty.x and plan.stress == duty.y, "wrong estimate")
				var paid := LIFE.BUDGET.settle_week(start)
				check(paid.health == plan.health and paid.stress == plan.stress and LIFE.BUDGET.settle_week(start).is_empty(), "weekly settlement")
				GameState.turn = finish
				day = LIFE.scene(finish)
				if day.is_empty():
					check(false, "unpaid " + key)
					continue
				var fee: int = YEARS.assignment(y).pay
				before = GameState.money
				GameState.mental = 42
				GameState.health = 53
				LIFE.commit(finish, day.id, route)
				var expected_pay: int = fee / 2 if route == 1 and y == 0 else fee
				if y == 1 and route == 0: expected_pay += 180000
				check(GameState.money == before + expected_pay, "fee " + key)
				if y == 1:
					for date in range(186, 191):
						check(YEARS.pressure(date) == (Vector2i(1, 2) if route == 0 and date < 190 else Vector2i.ZERO), "call window")
				if y == 2:
					check(GameState.CAREER_AFTERWORD.route().is_empty(), "early work ending")
					GameState.turn = 240
					var work := GameState.CAREER_AFTERWORD.read()
					check(YEARS.extra(id + "_end" + str(route)) in work.beats, "missing final beat " + id)
					check(work.people.contains(YEARS.extra(id + "_after" + str(route))), "missing aftermath " + id)
					check(work.people.contains(YEARS.extra(id + "_trace" + str(route))), "missing first year-five decision")
					check(work.people.contains(YEARS.extra("shelter")) == (route == 1), "lost cover")
					check(GameState.CAREER_AFTERWORD.route() == ("career_climber" if not route else "balanced_life"), "route")
					GameState.turn = finish
				var leave := int(y == 0 and route == 1)
				check(GameState.mental == 42 + 12 * leave and GameState.health == 53 + 10 * leave, "leave " + key)
				check(LIFE.commit(finish, day.id, route).is_empty(), "duplicate salary " + key)
				check(YEARS.memory(key).contains(YEARS.words(key + "_take" + str(route))), "lost recollection " + key)
	check(seen.size() == 45, "unique prompts")
	begin(118, 30000000)
	LIFE.appoint("job_06", "", 3000000)
	LIFE.commit(118, "job_06_1", 1)
	_old_open("job_06_1")
	GameState.turn = 128
	LIFE.commit(128, "job_06_1_take1", 1)
	GameState.turn = 138
	check(LIFE.scene(138).is_empty() and YEARS.pressure(132) == Vector2i.ZERO, "handed off")
	GameState.turn = 164
	LIFE.commit(164, "job_06_2", 0)
	_old_open("job_06_2")
	GameState.turn = 176
	check(YEARS.conditions(1).shared, "handover lost")
	LIFE.commit(176, "job_06_2_take0", 0)
	var save: Dictionary = GameState.serialize().duplicate(true)
	GameState.load_from_dict(save)
	check(YEARS.pressure(182) == Vector2i(2, 5), "restored coverage")
	check(SaveManager.save_game(10, {}, {"qa_fixture": true}), "save assignment")
	GameState.start_new_game()
	check(SaveManager.load_game(10), "load assignment")
	check(YEARS.pressure(182) == Vector2i(2, 5), "disk lost the shared duty")
	GameState.turn = 186
	var payment := LIFE.scene(186)
	check(payment.get("id") == "job_06_2_close" and payment.text.contains(LIFE.BUDGET.won(900000)), "loaded quote")
	var previous_cash: float = GameState.money
	LIFE.commit(186, "job_06_2_close", 1)
	check(GameState.money == previous_cash + 900000, "restored training pay")
	check(SaveManager.save_game(10, {}, {"qa_fixture": true}), "save paid")
	GameState.start_new_game()
	check(SaveManager.load_game(10) and LIFE.scene(186).is_empty() and GameState.money == previous_cash + 900000, "repeat payment on disk")
	GameState.load_from_dict(save)
	GameState.turn = 182
	LIFE.appoint("job_06", "", 3500000)
	check(YEARS.pressure(182) == Vector2i.ZERO, "same id rehire kept night duty")
	GameState.turn = 186
	check(LIFE.scene(186).is_empty(), "rehire claimed assignment")
	GameState.turn = 211
	LIFE.appoint("job_13", "", 5000000)
	var intro := LIFE.scene(211)
	check(intro.get("chapter") == "job_13_1", "late hire inherits strangers")
	if not intro.has("id"): return
	LIFE.commit(211, intro.id, 0)
	_old_open(intro.id)
	check(LIFE.label(intro.id, 0) == intro.choices[0], "late hire month replay")
	GameState.turn = 216
	var request := LIFE.scene(216)
	check(request.get("chapter") == "job_13_1_take0", "late hire sequel")
	if not request.has("id"): return
	LIFE.commit(216, request.id, 0)
	GameState.turn = 226
	LIFE.commit(226, "job_13_3_close", 1)
	check(LIFE.year_memory("arc_year5_scene", "").contains(YEARS.words("job_13_1_take0")), "late year memory")
	var original: String = LocaleManager.language
	LocaleManager.set_language("en" if original != "en" else "ko")
	check(LIFE.label(intro.id, 0) == YEARS.words("job_13_1_a"), "month after switching language")
	check(LIFE.year_memory("arc_year5_scene", "").contains(YEARS.words("job_13_1_take0")), "year after switching language")
	LocaleManager.set_language(original)


func _afterword() -> void:
	for key in YEARS.CODA.data:
		check(not YEARS.extra(key).strip_edges().is_empty(), "missing work translation " + key)
	# A handover cannot erase the final say or collect the other person's pay.
	begin(118, 130000000)
	LIFE.appoint("job_06", "", 3000000)
	for week in [118, 128, 138, 164, 176, 211, 216]:
		GameState.turn = week
		var day := LIFE.scene(week)
		check(not day.is_empty(), "no date " + str(week))
		if day.is_empty(): return
		LIFE.commit(week, day.id, int(week in [138, 176, 216]))
		if week in YEARS.OPEN: _old_open(day.id)
	var before: float = GameState.money
	GameState.turn = 226
	var sign := LIFE.scene(226)
	check(sign.get("chapter") == "job_06_signature" and sign.text.contains(YEARS.extra("no_fee")), "handoff final say")
	var save: Dictionary = GameState.serialize().duplicate(true)
	LIFE.commit(226, sign.id, 1)
	check(before == GameState.money and LIFE.scene(226).is_empty(), "unearned pay")
	check(SaveManager.save_game(10, {}, {"qa_fixture": true}), "save signature")
	GameState.start_new_game()
	check(SaveManager.load_game(10) and LIFE.scene(226).is_empty(), "signature replay on disk")
	GameState.turn = 240
	var work := GameState.CAREER_AFTERWORD.read()

	check(work.people == YEARS.extra("job_06_trace0") + " " + YEARS.extra("job_06_after1") and work.beats.has(YEARS.extra("job_06_end1")), "wrong delegate")
	check(work.images.size() == work.beats.size() and work.titles.size() == work.beats.size(), "lost background")
	check(GameState.CAREER_AFTERWORD.route().is_empty(), "handoff claimed duty")
	GameState.load_from_dict(save)
	LIFE.commit(226, sign.id, 0)
	GameState.turn = 240
	var other := GameState.CAREER_AFTERWORD.read()
	check(before == GameState.money and other.beats != work.beats and other.people != work.people, "cosmetic signature")
	# The first two covered shifts follow the next accepted task, even after
	# an intervening year was passed. Neither the old contract nor a rehire pays.
	GameState.load_from_dict(save)
	LIFE.book().erase("job_06_3_take0")
	GameState.turn = 216
	LIFE.commit(216, "job_06_3_take0", 0)
	check(YEARS.pressure(216) == Vector2i.ZERO and YEARS.pressure(217) == Vector2i(2, 5) and YEARS.pressure(225) == Vector2i.ZERO, "carry to fifth year")
	GameState.turn = 226
	LIFE.commit(226, sign.id, 0)
	GameState.turn = 240
	check(GameState.CAREER_AFTERWORD.read().people.contains(YEARS.extra("shelter")), "no return after leave")
	GameState.load_from_dict(save)
	LIFE.book()["job_06_1_close"].erase("cover")
	LIFE.book().erase("job_06_3_take0")
	GameState.turn = 216
	LIFE.commit(216, "job_06_3_take0", 0)
	check(YEARS.pressure(216) != Vector2i.ZERO, "legacy retroactive paid leave")
	GameState.turn = 226
	LIFE.commit(226, sign.id, 0)
	var old := LIFE.book()
	old[sign.id].chapter = sign.id
	old[sign.id].pick = 1
	GameState.turn = 240
	check(LIFE.label(sign.id, 1) == YEARS.words("leave"), "legacy label")
	check(not GameState.CAREER_AFTERWORD.read().people.contains(YEARS.extra("job_06_after1")), "invented signature")
	check(GameState.CAREER_AFTERWORD.route().is_empty(), "invented ending")
	# Three employers. Earlier entries should survive without being assigned
	# to the final hire. A subsequent rehire cannot earn the signed route.
	begin(118, 150000000)
	for i in 3:
		GameState.turn = YEARS.OPEN[i]
		LIFE.appoint(["job_01", "job_06", "job_14"][i], "", 3000000)
		for week in [YEARS.OPEN[i], YEARS.TAKE[i], YEARS.CLOSE[i]]:
			GameState.turn = week
			var current := LIFE.scene(week)
			LIFE.commit(week, current.id, 0)
			if week in YEARS.OPEN: _old_open(current.id)
	GameState.turn = 240
	var changed := GameState.CAREER_AFTERWORD.read()
	var notes := "\n".join(changed.beats)
	for job in ["job_01", "job_06", "job_14"]:
		check(notes.contains(YEARS.words(job + "_1_a")), "missing former work " + job)
	check(not changed.people.contains(YEARS.extra("job_14_trace0")), "late hire inherited colleague")
	check(not notes.contains(YEARS.words("job_14_3_a")), "inherited third incident")
	check(GameState.CAREER_AFTERWORD.route().is_empty(), "combined two employers")
	GameState.turn = 210
	var earlier := GameState.CAREER_AFTERWORD.read()
	check(not "\n".join(earlier.beats).contains(YEARS.words("job_14_1_a")) and not earlier.people.contains(YEARS.extra("job_14_after0")), "future revealed")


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
