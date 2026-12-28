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
	_check_saturday()
	_check_portfolio_order()
	_check_notebook_names()
	_check_photographs()
	_check_final_conversation()
	_check_ending_replies()
	await _check_caption_bounds()
	_check_receipts()
	_check_time_record()
	_check_run_card_months()
	_check_first_run_hints()
	_check_ending_discovery()
	_check_play_achievements()
	_check_notebook()
	_check_print_retry()
	_check_walk_home()
	_check_shifts()
	_check_couple()
	_check_daeun_evenings()
	_check_markets()
	_check_trade_memory()
	_check_diner_memory()
	_check_ending_work()
	_check_father_weekend()
	_check_contract()
	_check_paths()
	_check_moving_day()
	_check_jiyeon_home()
	_check_last_message()
	_check_jiyeon_dating_ending()
	_check_jiyeon_married_afterword()
	_check_hyunsu_afterword()
	_check_weekly_friend_receipts()
	_check_petition_afterword()
	_check_jaehyuk_afterword()
	_check_friend_names()
	_check_ending_names()
	_check_family_names()
	_check_fifth()
	_check_seoul()
	_check_outing_records()
	_check_record_prizes()
	_check_eyewear()
	_check_fashion()
	await _release_audio_for_exit()
	for failure in _failures: push_error(failure)
	if _failures.is_empty():
		print("LIFE_REVIEW_OK locales=5 print_retry=2 dated_family=2 contract=3 idempotent mastery losses wedding proposal_cards founder")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_print_retry() -> void:
	const PRINTS := preload("res://systems/LifePrints.gd")
	var previous := MetaProgression.data
	var stage := ProjectSettings.globalize_path(MetaProgression.meta_save_path() + ".pending")
	if DirAccess.make_dir_absolute(stage) != OK:
		_expect(false, "could not block print storage in isolated fixture")
		return
	MetaProgression.data = DataRegistry.default_meta.duplicate(true)
	MetaProgression.data["art_turns"] = {"existing": 8}
	var prior := MetaProgression.data.duplicate(true)
	_expect(not PRINTS.keep("storeJoin") and MetaProgression.data == prior,
		"lost print was marked collected")
	_expect(not PRINTS.keep_walk_home() and MetaProgression.data == prior,
		"lost walk home left a photo or date behind")
	DirAccess.remove_absolute(stage)
	_expect(PRINTS.keep("storeJoin") and PRINTS.keep_walk_home(), "live print retry blocked")
	MetaProgression.load_meta()
	_expect(PRINTS.has_replay(PRINTS.STOP_PHOTO) and PRINTS.earned() == [PRINTS.STOP_PHOTO, "storeJoin"]
			and MetaProgression.art_turn("existing") == 8, "print retry did not survive reload")
	MetaProgression.data = previous
	_expect(MetaProgression.save_meta(), "could not restore isolated print fixture")


func _check_walk_home() -> void:
	const FILM := preload("res://scenes/fx/DaeunAfterCredits.gd")
	const PRINTS := preload("res://systems/LifePrints.gd")
	var before := MetaProgression.data.duplicate(true)
	reset_life(241)
	var flags := GameState.flags
	var receipt := {"page": "daeunEnd", "road": "daeun", "pick": 0.0, "week": 212.0}
	flags[PATHS.BOOK] = {"daeun2": receipt}
	flags["full_story_ending_id"] = "with_daeun"
	var required := ["daeun_married", "arc_daeun_our_home_seen", "arc_daeun_wedding_day_seen", "arc_daeun_wedding_night_seen"]
	for key in required: flags[key] = true
	_expect(not REVIEW.walk_home("with_daeun"), "unsealed ending")
	GameState.is_game_over = true
	_expect(REVIEW.walk_home("with_daeun") and not REVIEW.walk_home("jiyeon_man"), "wrong ending")
	GameState.turn = 239
	_expect(not REVIEW.walk_home("with_daeun"), "early ending")
	GameState.turn = 240
	for key in required:
		flags.erase(key)
		_expect(not REVIEW.walk_home("with_daeun"), "missing " + key)
		flags[key] = true
	for key in ["daeun_divorced", "daeun_ended", "arc_daeun_hometown_1_seen"]:
		flags[key] = true
		_expect(not REVIEW.walk_home("with_daeun"), "wrong location or partner " + key)
		flags.erase(key)
	for invalid in [1, -1, false, null, "0", 0.5]:
		receipt["pick"] = invalid
		_expect(not REVIEW.walk_home("with_daeun"), "unearned bread")
	receipt["pick"] = 0
	receipt["week"] = 241
	_expect(not REVIEW.walk_home("with_daeun"), "future receipt")
	receipt["week"] = 214
	_expect(REVIEW.walk_home("with_daeun"), "late bread")
	MetaProgression.data.erase(PRINTS.ALBUM)
	MetaProgression.data.erase(PRINTS.WALK_HOME)
	_expect(PRINTS.keep_walk_home() and PRINTS.keep_walk_home(), "write walk home")
	MetaProgression.data.erase(PRINTS.ALBUM)
	MetaProgression.data.erase(PRINTS.WALK_HOME)
	MetaProgression.load_meta()
	_expect(PRINTS.earned() == [PRINTS.STOP_PHOTO] and PRINTS.has_replay(PRINTS.STOP_PHOTO)
			and not PRINTS.has_replay("daeunEnd1"), "replay persistence")
	flags.erase(PATHS.BOOK)
	_expect(not REVIEW.walk_home("with_daeun"), "another life inherited the scene")
	reset_life(1)
	_expect(not REVIEW.walk_home("with_daeun") and PRINTS.has_replay(PRINTS.STOP_PHOTO), "new run cleared album")
	for path in [ImageRegistry.DAEUN_WALK_HOME, ImageRegistry.DAEUN_SLEEVE]:
		var image := ImageRegistry.load_texture(path, 240)
		_expect(image != null and image.get_width() >= 1280 and image.get_height() >= 800, "missing " + path)
	var old_lang := LocaleManager.language
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		for row in FILM.LINES:
			_expect(not LIFE.line(row[2]).strip_edges().is_empty(), "empty caption " + lang)
		for key in ["walkPause", "walkResume", "walkSkip", "walkReplay", "walkAlbum"]:
			_expect(not LIFE.line(key).strip_edges().is_empty(), "empty control " + lang)
	LocaleManager.set_language(old_lang)
	MetaProgression.data = before
	MetaProgression.save_meta()


func _check_notebook() -> void:
	const OPEN := preload("res://systems/YearOneFilm.gd")
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		reset_life(1)
		var echoes := {}
		for choice in 3:
			var motive: String = ["notebook_motive_family", "notebook_motive_proof", "notebook_motive_survival"][choice]
			GameState.flags[motive] = true
			var source := str(DataRegistry.find_event("arc_intro_02_dad_call").description)
			var revised := OPEN.opening_page("arc_intro_02_dad_call", source)
			_expect(revised != source and revised.ends_with(source.split("\n\n")[-1]), "lost calculation or call " + lang)
			echoes[revised] = true
			GameState.flags.erase(motive)
		_expect(echoes.size() == 3, "same reason for three wishes")
		for meal in 2:
			GameState.event_log = [{"event_id":"story_prologue_meal", "turn":1, "choice_index":meal}]
			GameState.money = 498800 if meal == 0 else 500000
			var gap := 151200 if meal == 0 else 150000
			_expect(LIFE.won(gap) in OPEN.opening_page("story_pressure", "rent"), "wrong rent gap " + lang)
			_expect(OPEN.line("answer_meal_" + str(meal)) in OPEN.opening_result("arc_y5_first_call", 0, "meal"), "wrong supper " + lang)
			_expect(OPEN.opening_result("arc_y5_first_call", 1, "bye") == "bye", "conversation after hanging up")
		reset_life(240)
		var places := {}
		for scenario in 3:
			GameState.event_log = [{"event_id":"arc_daeun_year4_together","turn":147,"choice_index":int(scenario==0)},
				{"event_id":"arc_daeun_wedding_night","turn":216,"choice_index":int(scenario==1)}]
			if scenario == 1:
				GameState.event_log.append({"event_id":"callback_daeun_gangnam_first_echo","turn":155,"choice_index":0})
			var scene := REVIEW._opening("daeunEnd0","with_daeun")
			_expect(not scene.is_empty() and not scene.line.is_empty() and not scene.title.is_empty(), "Daeun opening missing " + lang)
			places[scene.place] = true
			var photos := {"beats":[], "images":[], "titles":[], "aftermath":[], "opening":scene}
			GameState.flags["daeun_romance_started"] = true
			GameState.cast["daeun"] = {"met":true,"stage":"honest_together"}
			const PAGES := preload("res://systems/LifePaths.gd")
			GameState.flags[PAGES.BOOK] = {"daeun2":{"week":212,"pick":0}}
			PAGES._notebook({"id":"with_daeun","title":"base"}, photos)
			_expect(photos.get("keepsake_index", 0) == 1 and photos.titles == [scene.title, PAGES.title("daeun")], "photo title leaked onto the preceding memory")
			_expect(REVIEW._opening("daeunEnd0","ordinary_life").is_empty(), "wrong ending")
		_expect(places.size()==3, "Daeun opening repeated")
		GameState.flags.daeun_divorced = true
		_expect(REVIEW._opening("daeunEnd0","with_daeun").is_empty(), "divorced couple")
		GameState.event_log = []
		_expect(REVIEW._opening("familyEnd0","ordinary_life").is_empty(), "invented memory")
	LocaleManager.set_language("ko")
	print("NOTEBOOK_OK rent=2 wishes=3 places=3 locales=5")


func _check_ending_discovery() -> void:
	var data := MetaProgression.data.duplicate(true)
	var receipt := MetaProgression._new_this_run.duplicate(true)
	var language := LocaleManager.language
	var game: Object = load("res://scenes/MainGame.gd").new()
	var id := "healthy_retirement"
	reset_life(241)
	GameState.flags.full_story_ending_id = id
	MetaProgression.data.discovered_endings = []
	MetaProgression.data.achievements = DataRegistry.achievements_by_id.keys()
	MetaProgression.data.achievements.erase("drawer_truth")
	GameState.finish_run(id)
	game.set("_ending_id", id)
	var original := MetaProgression.data.duplicate(true)
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		var title := LIFE.line("paceTitle")
		game.set("_ending_data", {"id": id, "title": title})
		var lines := _discovery_lines(game)
		var empty := LocaleManager.ui("새로 열린 기록 없음", "No newly opened records")
		_expect(lines.count(title) == 1 and not lines.contains(empty),
			"first discovery missing its edition " + lang)
		var photo := preload("res://systems/LifePrints.gd").label("daeunEnd0Title")
		game.set("_walk_home_shown", true)
		for variant in [title, photo]:
			game.set("_ending_data", {"id": id, "title": variant})
			var together := _discovery_lines(game)
			_expect(together.count(variant) == 1 and together.count(photo) == 1
				and together.count(LIFE.line("walkReplay")) == 1, "duplicate walk title " + lang)
		game.set("_walk_home_shown", false)
		game.set("_ending_data", {"id": id, "title": title})
		game.set("_ending_id", "second_love")
		var other := _discovery_lines(game)
		_expect(not other.contains(title) and other.contains(empty), "borrowed a different ending " + lang)
		game.set("_ending_id", id)
	_expect(MetaProgression.data == original, "display changed the collection")
	# A post-credits award happens after the first page has been built.
	game.call("_unlock_drawer_truth_achievement")
	_discovery_lines(game)
	_expect(game.get("_ending_new_achievements") == ["drawer_truth"], "post-credits achievement missing")
	GameState.is_game_over = false
	_expect(MetaProgression.get_new_unlocks() == {"achievements": []}, "finished unlocks before ending")
	GameState.is_game_over = true
	GameState.flags.full_story_ending_id = "second_love"
	_expect(MetaProgression.get_new_unlocks() == {"achievements": []}, "other ending in this life")
	reset_life(241)
	GameState.flags.full_story_ending_id = id
	GameState.is_game_over = true
	_expect(MetaProgression.get_new_unlocks() == {"achievements": []}, "same ending in another life")
	GameState.finish_run(id)
	_expect(MetaProgression.get_new_unlocks() == {"achievements": []}, "repeat discovery")
	_expect(MetaProgression.get_discovered_endings() == [id], "duplicate collection entry")
	MetaProgression.data = data
	MetaProgression._new_this_run = receipt
	MetaProgression.save_meta()
	LocaleManager.set_language(language)
	game.free()


func _check_play_achievements() -> void:
	var original := MetaProgression.data.duplicate(true)
	var previous := MetaProgression._new_this_run.duplicate(true)
	var language := LocaleManager.language
	var game: Object = load("res://scenes/MainGame.gd").new()
	var ending := "healthy_retirement"
	reset_life(4)
	MetaProgression.data.achievements = DataRegistry.achievements_by_id.keys()
	for id in ["first_pay", "drawer_truth", "kept_evidence"]:
		MetaProgression.data.achievements.erase(id)
	MetaProgression.data.erase("achievement_origins")
	MetaProgression.data.discovered_endings = []
	_expect(SaveManager.save_game(8), "before first pay")
	GameState.flags.living_weeks = {"1":{"settled":true, "short":false, "worked":1, "earned":60000}}
	var keepsakes := preload("res://systems/EveningKeepsakes.gd")
	keepsakes.collect(4)
	_expect(MetaProgression.play_awards() == ["first_pay"], "first pay did not reach this run")
	_expect(SaveManager.save_game(9), "after first pay")
	var wallet := MetaProgression.data.duplicate(true)
	_expect(SaveManager.load_game(8) and MetaProgression.play_awards().is_empty(),
		"rewound save showed a later award in the same week")
	_expect(SaveManager.load_game(9) and MetaProgression.play_awards() == ["first_pay"], "lost first pay on load")
	MetaProgression.restore_play_awards(["first_pay", "first_pay", "month_clear", 1, "unknown"])
	_expect(MetaProgression.play_awards() == ["first_pay"], "invented, duplicated or pre-existing award")
	GameState.turn = 3
	_expect(MetaProgression.play_awards().is_empty(), "award before its week")
	GameState.turn = 4
	MetaProgression.restore_play_awards(null)
	keepsakes.collect(4)
	_expect(MetaProgression.play_awards() == ["first_pay"] and MetaProgression.data == wallet,
		"reopening month-end failed to recover a display without granting twice")
	reset_life(4)
	MetaProgression.restore_play_awards(["first_pay"])
	_expect(MetaProgression.play_awards().is_empty(), "another run borrowed first pay")
	MetaProgression.load_meta()
	_expect(SaveManager.load_game(9) and MetaProgression.play_awards() == ["first_pay"], "cold restore lost first pay")
	GameState.turn = 241
	GameState.flags.full_story_ending_id = ending
	GameState.flags.presented_artifact_correct = true
	GameState.finish_run(ending)
	_expect(SaveManager.save_game(10), "terminal award checkpoint")
	game.set("_ending_id", ending)
	game.set("_ending_data", EndingSystem.get_ending(ending))
	game.call("_unlock_drawer_truth_achievement")
	var collected := MetaProgression.data.duplicate(true)
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		var lines := _discovery_lines(game)
		_expect(game.get("_ending_new_achievements") == ["first_pay","kept_evidence","drawer_truth"],
			"live, final or post-credits award missing " + lang)
		for id in ["first_pay","kept_evidence","drawer_truth"]:
			_expect(lines.count(game.call("_achievement_display_name", id)) == 1, "award count " + id + lang)
		_expect(MetaProgression.get_new_unlocks("second_love").achievements.is_empty(), "wrong ending " + lang)
	_expect(MetaProgression.data == collected, "display re-granted an achievement")
	MetaProgression._new_this_run = {"achievements":[]}
	reset_life(1)
	_expect(SaveManager.load_game(10) and MetaProgression.get_new_unlocks(ending) == {"achievements":["first_pay"]},
		"resuming a finished save lost first pay or announced a second discovery")
	_expect(SaveManager.load_game(8) and MetaProgression.get_new_unlocks().achievements.is_empty(),
		"old slot inherited ending awards")
	MetaProgression.data = original
	MetaProgression._new_this_run = previous
	MetaProgression.save_meta()
	LocaleManager.set_language(language)
	game.free()


func _discovery_lines(game: Object) -> String:
	var panel := VBoxContainer.new()
	game.call("_ending_playstyle", panel)
	game.call("_ending_add_unlocks", panel)
	var lines := PackedStringArray()
	for label: Label in panel.find_children("*", "Label", true, false):
		lines.append(label.text)
	panel.free()
	return "\n".join(lines)


func _check_first_run_hints() -> void:
	var game: Object = load("res://scenes/MainGame.gd").new()
	var original: Dictionary = MetaProgression.data.duplicate(true)
	var language := LocaleManager.language
	MetaProgression.data.total_runs = 0
	reset_life(241)
	GameState.investment_skill = 100
	var flags := GameState.flags
	flags.sangchul_truth_known = true
	flags.father_passed = true
	flags.daeun_let_her_go = true
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		# record_run has already counted the current life before the UI opens.
		for row in [[1, false, 4], [2, true, 0], [2, false, 0], [0, true, 0], [0, false, 4]]:
			MetaProgression.data.total_runs = row[0]
			if row[1]: flags.is_repeat_run = true
			else: flags.erase("is_repeat_run")
			var box := VBoxContainer.new()
			game.call("_ending_next_run_hints", box)
			_expect(box.find_children("*", "Label", true, false).size() == row[2],
				"first-run hint boundary " + lang + str(row))
			box.free()
		flags.is_veteran_run = true
		var veteran := VBoxContainer.new()
		game.call("_ending_next_run_hints", veteran)
		_expect(veteran.get_child_count() == 0, "lost veteran flag " + lang)
		flags.erase("is_veteran_run")
		veteran.free()
		flags.is_repeat_run = true
		GameState.investment_skill = 0
		var repeat := VBoxContainer.new()
		game.call("_ending_next_run_hints", repeat)
		_expect(repeat.find_children("*", "Label", true, false).size() == 2, "lost investment hint " + lang)
		repeat.free()
		GameState.investment_skill = 100
	MetaProgression.data = original
	LocaleManager.set_language(language)
	game.free()


func _check_run_card_months() -> void:
	var game: Object = load("res://scenes/MainGame.gd").new()
	var old := LocaleManager.language
	reset_life(1)
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		var header := LocaleManager.ui("플레이어: %s  |  33세 → %d세  |  %d개월", "Player: %s  |  age 33 → %d  |  %d months")
		for row in [[4,33,1,1], [5,33,2,2], [121,35,7,31], [240,37,12,60], [241,38,1,60]]:
			GameState.turn = row[0]
			GameState.age = row[1]
			GameState.month = row[2]
			var card: String = game.call("_run_card_text", "ordinary_life")
			var expected := header % [GameState.player_name, row[1], row[3]]
			_expect(card.split("\n").has(expected), "wrong copied duration " + lang + str(row[0]))
	LocaleManager.set_language(old)
	game.free()


func _check_time_record() -> void:
	reset_life(241)
	GameState.year = 2031
	GameState.month = 1
	GameState.week_of_month = 1
	var text := {"event_id":"arc_y1_jiyeon_second_crossing","turn":66,"choice_index":2}
	var no_call := {"event_id":"arc_father_call_on_ktx_number","turn":78,"choice_index":1}
	var flow: Dictionary = GameState.flags[FULL.STATE_KEY]
	flow.read_receipts = {"66":[text],"78":[no_call]}
	flow.routine_receipts = {
		"1":{"status":"applied","turn":1,"job_id":""},
		"2":{"status":"applied","turn":2,"job_id":"job_03"},
		"3":{"status":"pending","turn":3,"job_id":"job_03"},
		"241":{"status":"applied","turn":241,"job_id":"job_03"}}
	GameState.event_log = [text.duplicate(), {"event_id":"arc_father_call_on_ktx_number","turn":78,"choice_index":0}]
	GameState.story_facts = {"scenes":{"arc_year1_close":{"count":1,"choice":1,"first_week":48}}}
	GameState.flags.living_weeks = {"1":{"worked":3,"short":true},"2":{"worked":5},"241":{"worked":4}}
	GameState.flags[LIFE.BOOK] = {"map":{"week":105,"pick":0,"id":"map"},"last":{"week":231,"pick":1,"id":"last"}}
	GameState.contact_counts = {"hyunsu":3,"daeun":1}
	var before: Dictionary = GameState.serialize().duplicate(true)
	var data := REVIEW.time_record(240)
	_expect(data.jobs == 1 and data.shifts == 8 and data.missed == 1 and data.kept == 1, "work or promises counted twice")
	_expect(data.direct == 4 and data.moments == [{"week":48,"key":"newYearCall"},{"week":66,"key":"wroteJiyeon"}],
		"dated calls conflated with menu contacts, duplicated or ignored a refusal")
	_expect(REVIEW.time_record(65).moments.size() == 1, "ledger read a future scene")
	_expect(before == GameState.serialize(), "reading the ledger changed the save")
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		_expect(REVIEW.date_at(240) == LocaleManager.ui("%d년 %d월 %d주차", "%04d-%02d W%d") % [2030,12,4], "calendar rollover "+lang)
		_expect(REVIEW.date_at(241) == GameState.get_date_string(), "terminal date drift "+lang)
		_expect(not (LIFE.line("ledgerDate") % [REVIEW.date_at(240),240]).is_empty(), "ledger footer "+lang)
		_expect(not (LIFE.line("weekEntry") % [66,LIFE.line("wroteJiyeon")]).is_empty(), "dated contact "+lang)
	LocaleManager.set_language("ko")
	GameState.flags[LIFE.MARKET] = {"87trade":{"kind":"trade","week":87,"net":-100000},
		"89bet":{"kind":"bet","week":89,"net":1500000}}
	var loss := REVIEW._margin("trade","tradeEnd0","ordinary_life","")
	_expect("100,000원을" in loss and "원를" not in loss, "trading gain, loss or particle")
	for answer in 2:
		GameState.event_log = [{"event_id":"arc_daeun_wedding_night_choice","turn":216,"choice_index":answer}]
		_expect(REVIEW._margin("daeun","daeunEnd0","with_daeun","") == LIFE.line(["shyHands","sleeveJoke"][answer]), "Daeun keepsake missed the chosen reply")
		_expect(REVIEW._margin("daeun","daeunEnd1","with_daeun","") == "", "sugar on the wrong photograph")
		_expect(REVIEW._margin("daeun","daeunEnd0","ordinary_life","") == "", "wedding crossed a route")
	print("TIME_RECORD_OK locales=5 dated=2 separate=4 boundary=240")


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


# Verify the final conversation and the separate character cards against
# the same record. No ending or relationship is unlocked by this check.
func _check_daeun_evenings() -> void:
	const ANSWER := "arc_daeun_proposal_answer"
	var game: Node = load("res://scenes/MainGame.gd").new()
	var old := LocaleManager.language
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		reset_life(241)
		var saved: Dictionary = EndingSystem.get_ending("with_daeun")
		var before := saved.duplicate(true)
		var flags := GameState.flags
		flags.daeun_romance_started = true
		flags.arc_daeun_proposal_seen = true
		flags.father_reconciled = true
		var dinner: String = game.call("_resolved_ending_description", saved)
		_expect(dinner == saved.description_if_known.father_reconciled, "assumed proposal from seen flag " + lang)
		GameState.event_log.append(_applied(ANSWER, 201, 1))
		var later := dinner + "\n\n" + LIFE.line("heldDinner")
		_expect(game.call("_resolved_ending_description", saved) == later, "lost old choice " + lang)
		var scenes := {ANSWER: {"last_week": 201.0, "choice": 1.0}}
		GameState.story_facts["scenes"] = scenes
		GameState.event_log[0].choice_index = 0
		_expect(REVIEW.daeun_evening() == "", "conflicting history " + lang)
		GameState.event_log.clear()
		for invalid in [[201,0], [242,1], [201,1.5], [201.5,1], [0,1], [201,true]]:
			scenes[ANSWER] = {"last_week":invalid[0], "choice":invalid[1]}
			_expect(REVIEW.daeun_evening() == "", "invalid proposal " + lang + str(invalid))
		scenes[ANSWER] = {"last_week":201.0, "choice":1.0}
		_expect(game.call("_resolved_ending_description", saved) == later, "lost dinner memory " + lang)
		flags.father_passed = true
		_expect(game.call("_resolved_ending_description", saved) == saved.description + "\n\n" + LIFE.line("heldDinner"),
			"phone call after father's death " + lang)
		GameState.player_name = "준하"
		for stage in ["held", "vow", "wed", "apart", "friend"]:
			if stage == "vow": flags.daeun_married = true
			if stage == "wed": flags.arc_daeun_wedding_day_seen = true
			if stage == "apart": flags.daeun_divorced = true
			if stage == "friend":
				for flag in ["daeun_married","arc_daeun_wedding_day_seen","daeun_divorced","daeun_romance_started"]:
					flags.erase(flag)
				GameState.cast.daeun.stage = "close"
			var id := "ordinary_life" if stage in ["apart","friend"] else "with_daeun"
			if stage == "vow" or stage == "wed":
				var expected: String = LIFE.line("waiting") if stage == "vow" else saved.description_if_known.daeun_married
				_expect(game.call("_resolved_ending_description", saved) == expected, "wrong ceremony " + stage + lang)
			var panel := VBoxContainer.new()
			game.call("_ending_cast_epilogue", panel, id, true)
			var cards: Array[String] = []
			for label in panel.find_children("*", "Label", true, false):
				cards.append(label.text)
			panel.free()
			for variant in ["held","vow","wed"]:
				_expect(cards.count(LIFE.line(variant + "After")) == int(variant == stage),
					"wrong card " + stage + " " + variant + " " + lang)
			if stage in ["held", "vow", "wed"]:
				var note := LIFE.line(stage + "After")
				_expect("준하" in note and "{name}" not in note, "Daeun saved name " + stage + lang)
				if lang == "ko":
					_expect(("준하는 " if stage == "vow" else "준하가 ") in note, "Daeun particle " + stage)
		_expect(saved == before, "overwrote ending " + lang)
	LocaleManager.set_language(old)
	game.free()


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


func _check_diner_memory() -> void:
	var old := LocaleManager.language
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		reset_life(231)
		LIFE.commit(231, "last", 1, 0)
		_cold_load()
		var opening := LIFE.line("chair1")
		_expect(REVIEW._diner_memory(1) == PackedStringArray([opening]), "declined was counted " + lang)
		LIFE.notes()["rain"] = {"id":"rain", "week":151.0, "pick":0.0, "cost":0.0}
		_expect(REVIEW._diner_memory(0)[0] == opening + " " + LIFE.line("firstHelp"), "single commitment " + lang)
		LIFE.notes()["staff"] = {"id":"staff", "week":214.0, "pick":1.0, "cost":1200000.0}
		LIFE.notes()["seat"] = {"id":"seat", "week":199, "pick":1, "afternoon":true, "cost":0}
		LIFE.notes()["map"] = {"id":"map", "week":105, "pick":0, "weeks":2, "cost":0}
		LIFE.notes()["other"] = {"id":"map", "week":105, "pick":0, "cost":300000}
		var expected := opening + " " + LIFE.line("tally") % 2 + " " + LIFE.line("paidHelp") % LIFE.won(1200000)
		_expect(REVIEW._diner_memory(0)[0] == expected, "diner time and spending " + lang)
		GameState.turn = 230
		_expect(REVIEW._diner_memory(0).is_empty(), "premature opening " + lang)
		GameState.turn = 241
		LIFE.notes().last.pick = 0.0
		var served := REVIEW._diner_memory(1)
		_expect(served.size() == 2 and served[1] == LIFE.line("fedAgain") and served[0].begins_with(LIFE.line("chair0")), "shared dinner " + lang)
		LIFE.notes().last.week = 231.5
		_expect(REVIEW._diner_memory(0).is_empty(), "invalid opening " + lang)
	LocaleManager.set_language(old)


func _check_trade_memory() -> void:
	reset_life(241)
	var old := LocaleManager.language
	GameState.flags[PATHS.BOOK] = {
		"trade1":{"week":92, "pick":0, "road":"trade", "page":"tradeStart"},
		"trade2":{"week":209, "pick":0, "road":"trade", "page":"tradeEnd"},
		"pin":{"week":230, "road":"trade", "pick":0}}
	GameState.flags[REVIEW.CONSEQUENCES.BOOK] = {"fine":{"week":184, "pick":0}}
	_expect(REVIEW._trade_opening().is_empty(), "no trade evidence")
	GameState.flags["free_trade_cash_legs"] = {"69":{"purchase":-200000}, "73":{"purchase":-100000}}
	GameState.flags[LIFE.MARKET] = {"77bet":{"week":77, "kind":"bet", "net":-9000000}}
	_cold_load()
	var source := {"id":"ordinary_life","title":"first"}
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		var work := GameState.CAREER_AFTERWORD.read()
		REVIEW.edition(source, work)
		_expect(work.titles[0] == PATHS.line("tradeGoal") and work.beats[0].contains(PATHS.line("tradeStart0")), "buys only " + lang)
		_expect(work.keepsake == "tradeEnd0" and work.keepsake_index == 1, "notebook changed the photo")
		_expect(work.images[0] == "investment_phone" and "gangnam_boulevard_final_notebook" not in work.images, "trading at the crosswalk")
		_expect(work.aftermath.has(REVIEW.date_at(184) + "\n" + REVIEW.CONSEQUENCES.text("fine_a")), "lost document choice")
	GameState.flags.free_trade_cash_legs["95"] = {"sale":300000}
	_expect(REVIEW._trade_opening().is_empty(), "gross proceeds became realized profit or a buy-only story")
	GameState.flags[LIFE.MARKET].clear()
	for value in [-5442767, 5442767]:
		GameState.flags[LIFE.MARKET]["141trade"] = {"kind":"trade","net":value,"week":141}
		for option in 2:
			GameState.flags[LIFE.BOOK] = {"141trade":{"id":"141trade","kind":"trade","week":142,"net":value,"pick":option}}
			_cold_load()
			for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
				LocaleManager.set_language(lang)
				var work := GameState.CAREER_AFTERWORD.read()
				var shown := REVIEW.edition(source, work)
				var reply := LIFE.line(("repay" if value < 0 else "windfall") + str(option))
				var total := LIFE.won(absi(value))
				_expect(work.beats[0].contains(total) and work.beats[0].ends_with(reply), "lost decision " + lang)
				_expect(("\n".join(work.beats) + "\n".join(work.aftermath)).count(total) == 1, "settlement repeated")
				_expect(shown.id == source.id and source.title == "first" and work.keepsake_index == 1, "changed route")
			LIFE.notes()["141trade"].week = 145
			_expect(REVIEW._trade_opening().is_empty(), "late answer")
			LIFE.notes()["141trade"].week = 142
			LIFE.notes()["141trade"].net = -value
			_expect(REVIEW._trade_opening().is_empty(), "stale settlement")
	var fallback := GameState.CAREER_AFTERWORD.read()
	REVIEW.edition(source, fallback)
	_expect(fallback.beats[0] == REVIEW.CONSEQUENCES.text("fine_a") and fallback.titles[0] == REVIEW.date_at(184), "old save lost its opening")
	GameState.flags[REVIEW.CONSEQUENCES.BOOK].fine.pick = 1
	_expect(REVIEW._opening("tradeEnd1", "ordinary_life").line == REVIEW.CONSEQUENCES.text("fine_b"), "wrong rule")
	GameState.flags[REVIEW.CONSEQUENCES.BOOK].fine.week = 245
	_expect(REVIEW._opening("tradeEnd1", "ordinary_life").is_empty(), "invented decision")
	LocaleManager.set_language(old)


func _check_ending_work() -> void:
	var game: Object = load("res://scenes/MainGame.gd").new()
	var old := LocaleManager.language
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		reset_life(241)
		GameState.investment_skill = 0
		GameState.housing = "gosiwon"
		GameState.current_job = {}
		_check_work_panel(game, "", false, false)
		var book := {"trial": {"road": "store"}, "open": {"pick": 0, "cost": PATHS.FEE.store, "week": 144}}
		GameState.flags[PATHS.BOOK] = book
		_check_work_panel(game, PATHS.line("storeRole"), false, false)
		book.open.pick = 1
		book.open.cost = 3000000
		_check_work_panel(game, PATHS.line("storePartnerRole"), false, false)
		book.exit = {"pick": 1}
		_check_work_panel(game, PATHS.line("handoff"), true, false)
		book.erase("exit")
		book.closed = {"week": 190}
		_check_work_panel(game, PATHS.line("handoff"), true, false)
		GameState.current_job = DataRegistry.get_job("job_03").duplicate(true)
		GameState.current_job.work_title = "mentor_office"
		_check_work_panel(game, GameState.get_job_display_name(), false, false)
		book.clear()
		GameState.current_job = DataRegistry.get_job("job_11").duplicate(true)
		book.transfer = {"pick": 0}
		_check_work_panel(game, PATHS.line("handoff"), true, true)
		book.clear()
		GameState.flags.startup_exit = true
		_check_work_panel(game, PATHS.line("earlyVenture"), true, true)
		GameState.current_job = {}
		_check_work_panel(game, PATHS.line("earlyVenture"), true, false)
	LocaleManager.set_language(old)
	game.free()


func _check_work_panel(game: Object, value: String, result: bool, keep_job: bool) -> void:
	var before: Dictionary = GameState.serialize().duplicate(true)
	var record := PATHS.occupation_record()
	var page := VBoxContainer.new()
	game.call("_ending_stat_grid", page, record)
	var pair := page.get_child(0).get_child(1)
	var title := LocaleManager.ui("결과", "Result") if result else LocaleManager.ui("마지막 일", "Final Work")
	var display := LocaleManager.ui("다음 일을 찾는 중", "Between jobs") if value.is_empty() else value
	var context := LocaleManager.language + " " + display
	_expect(PATHS.occupation() == value and pair.get_child(0).text == title and pair.get_child(1).text == display,
		"lost work or mixed up the outcome " + context)
	game.call("_ending_milestones", page, record.is_result)
	var listed := 0
	var job := LocaleManager.ui("마지막 일: %s", "Final work: %s") % GameState.get_job_display_name()
	for label in page.find_children("*", "Label", true, false):
		if label.text.ends_with(job): listed += 1
	_expect(listed == int(keep_job), "repeated or omitted position " + context)
	if not keep_job and not GameState.flags.get("startup_exit", false):
		_expect(page.get_child_count() == 1, "empty milestones section " + context)
	_expect(before == GameState.serialize(), "record changed save " + context)
	page.free()


func _check_father_weekend() -> void:
	const ID := "arc_36_father_comes_to_seoul"
	const FLAGS := ["made_time_for_father", "delayed_father_visit", "brief_father_meeting"]
	const PLACES := ["family_soup_restaurant_w167", "goshiwon_room", "seoul_station_parents_concourse"]
	var old := LocaleManager.language
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		var source: Dictionary = DataRegistry.get_ending("late_call")
		var original := source.duplicate(true)
		for i in 3:
			reset_life(241)
			GameState.is_game_over = true
			GameState.housing = "gangnam"
			var flags := GameState.flags
			flags.full_story_ending_id = "late_call"
			flags.father_reconciled = true
			flags[FLAGS[i]] = true
			flags.later_year_memory_cuts = {"4": {ID: {"path": ImageRegistry.BACKGROUNDS.goshiwon_room}}}
			var receipt := {"event_id": ID, "turn": 178.0 if i == 2 else 155.0, "choice_index": float(i)}
			GameState.event_log.append(receipt)
			GameState.event_log.append({"event_id": "arc_y4_father_crisis_contact", "turn": 185, "choice_index": 0})
			GameState.event_log.append({"event_id": "arc_y4_father_crisis_stabilized", "turn": 188, "choice_index": 0})
			var text := GameState.format_event_text(DataRegistry.find_event(ID).choices[i].result_text)
			var plain := GameState.CAREER_AFTERWORD.read()
			REVIEW.edition(source, plain)
			_expect(text not in plain.beats, "weekend already in phone call " + lang)
			for prior in ["sangchul_used_fully", "sangchul_network_finally_cut", "sangchul_truth_known", "jaehyuk_trusted_fully"]:
				flags[prior] = true
				var work := GameState.CAREER_AFTERWORD.read()
				var shown := REVIEW.edition(source, work)
				var at: int = work.beats.find(text)
				_expect(shown.description_if_known == original.description_if_known and source == original, "call changed " + prior)
				_expect(at >= 0 and work.beats.count(text) == 1 and at + 1 == work.beats.find(LIFE.line("visit")) \
						and work.images[at] == PLACES[i] and work.titles[at] == ("2029.09" if i == 2 else "2029.03"), "weekend " + lang + prior + str(i))
				flags.erase(prior)
			flags.sangchul_truth_known = true
			var other := GameState.CAREER_AFTERWORD.read()
			REVIEW.edition(DataRegistry.get_ending("ordinary_life"), other)
			_expect(text not in other.beats, "weekend in another ending")
			if lang != "ko" or i != 1: continue
			var baseline := flags.duplicate(true)
			for invalid in ["unsealed", "passed", "other", "unconfirmed", "duplicate", "stale", "week", "answer", "photo", "missing"]:
				GameState.is_game_over = true
				flags.clear()
				flags.merge(baseline, true)
				GameState.story_facts.scenes = {}
				receipt.turn = 155
				receipt.choice_index = i
				match invalid:
					"unsealed": GameState.is_game_over = false
					"passed": flags.arc_father_passing_seen = true
					"other": flags.full_story_ending_id = "ordinary_life"
					"unconfirmed": flags.erase(FLAGS[i])
					"duplicate": flags[FLAGS[0]] = true
					"stale": GameState.story_facts.scenes = {ID: {"choice": 2, "count": 1, "first_week": 155, "last_week": 155}}
					"week": receipt.turn = 154
					"answer": receipt.choice_index = 1.5
					"photo": flags.erase("later_year_memory_cuts")
					"missing": GameState.event_log.clear()
				var skipped := GameState.CAREER_AFTERWORD.read()
				REVIEW.edition(source, skipped)
				_expect(text not in skipped.beats, "unsafe weekend " + invalid)
	LocaleManager.set_language(old)


func _check_contract() -> void:
	reset_life(240)
	GameState.event_log.append({"event_id":"arc_y4_father_crisis_contact", "turn":185, "choice_index":0})
	GameState.event_log.append({"event_id":"arc_y4_father_crisis_stabilized", "turn":188, "choice_index":0})
	GameState.flags.arc_father_passing_seen = true
	_expect(REVIEW._father().is_empty(), "revived a deceased father in an older save")
	GameState.event_log.append({"event_id":"arc_father_passing", "turn":188, "choice_index":0})
	_expect(REVIEW._father() == "train", "lost the train on a legacy bereavement")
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
		for route in [
			[0, -1, "train", "toDeal"], [1, -1, "deal", "toTrain"],
			[0, 2, "train", "toDeal"], [1, 2, "deal", "toTrain"],
			[0, 0, "train", "toDeal"], [0, 1, "leftPlatform", "toTrain"],
			[1, 0, "train", "toTrain"], [1, 1, "deal", "toTrain"],
		]:
			GameState.event_log.clear()
			GameState.event_log.append({"event_id": "arc_father_passing", "turn": 188, "choice_index": route[0]})
			if route[1] >= 0:
				var next := "arc_father_passing_platform" if route[0] == 0 else "arc_father_passing_deal_room"
				GameState.event_log.append({"event_id": next, "turn": 188, "choice_index": route[1]})
			var work := GameState.CAREER_AFTERWORD.read()
			var edition := REVIEW.edition({"id": "ordinary_life"}, work)
			var key: String = route[2]
			var hints := REVIEW.hints()
			_expect(hints.has(LIFE.line(route[3])) and hints.has(LIFE.line("toDeal")) != hints.has(LIFE.line("toTrain")), "father alternative " + str(route))
			_check_father_note(work, LIFE.line(key + "After"))
			_expect(edition.title == LIFE.line(key + "Title") and work.beats[0] == LIFE.line(key) and work.aftermath.has(LIFE.line(key + "After")), "father receipt")


func _check_father_note(work: Dictionary, expected: String) -> void:
	var game: Object = load("res://scenes/MainGame.gd").new()
	var original := work.duplicate(true)
	game.set("_ending_work", work)
	for opening in 2:
		var page := VBoxContainer.new()
		game.call("_ending_cast_epilogue", page, "ordinary_life", true)
		var cards := 0
		var matches := 0
		for node in page.find_children("*", "VBoxContainer", true, false):
			if node.get_meta("ending_person", "") != "father": continue
			cards += 1
			var labels := node.find_children("*", "Label", true, false)
			_expect(labels.size() == 2 and labels[0].text == ImageRegistry.get_person_info("father").name
				and labels[1].text == expected, "father's actual choice under his own name")
		for label in page.find_children("*", "Label", true, false):
			if label.text == expected: matches += 1
		_expect(cards == 1 and matches == 1 and original == work, "lost or repeated father note on open %d" % opening)
		page.free()
	game.free()


const PATHS := preload("res://systems/LifePaths.gd")


func _path_choice(week: int, id: String, option: int) -> void:
	GameState.turn = week
	var cash: int = BUDGET.position().free
	var offer := PATHS.scene(week,cash)
	_expect(offer.get("id","") == id, "expected %s at %d, got %s" % [id,week,offer.get("id","none")])
	if offer.is_empty(): return
	_expect(not PATHS.commit(offer,option,cash).is_empty(), "empty response " + id)
	var paid: float = GameState.money
	_expect(PATHS.commit(offer,option,cash) == "" and GameState.money == paid, "duplicate " + id)


func _check_jiyeon_home() -> void:
	var original := LocaleManager.language
	reset_life(213)
	GameState.money = 8200000
	GameState.flags.jiyeon_romance_started = true
	GameState.flags.arc_y4_marriage_talk_seen = true
	GameState.flags.arc_jiyeon_wedding_guest_list_seen = true
	var cash: int = BUDGET.position().free
	var before: float = GameState.get_total_asset_value()
	var expense := GameState.get_housing_info().duplicate(true)
	_expect(not GameState.uses_shared_home_presentation() and PATHS.scene(213, cash).get("id") == "moveoneroom",
		"planning the guest list moved Minjun")
	GameState.flags.arc_jiyeon_wedding_gap_seen = true
	preload("res://systems/StoryFacts.gd").record(GameState.story_facts, "arc_jiyeon_wedding_gap_decision", 1, 205)
	_cold_load()
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		_expect(GameState.uses_shared_home_presentation() and not GameState.uses_daeun_shared_home_presentation(), "wrong spouse " + lang)
		_expect(GameState.get_presentation_home_name() == PATHS.line("jiyeonHome")
			and GameState.get_presentation_home_display_name() == PATHS.line("jiyeonHomeShort")
			and GameState.get_presentation_home_display_name() != GameState.get_housing_display_name(), "lease shown as home " + lang)
		for place in ["current_housing", "current_home_cooking"]:
			_expect(ImageRegistry.resolve_contextual_background_id(place) == "jiyeon_newlywed_home", "wrong home backdrop " + lang)
		_expect(GameState.get_presentation_home_ambience_housing_id() == "apartment" and PATHS.scene(213,cash).get("road") != "move",
			"asked to leave the shared home " + lang)
	_expect(GameState.housing == "gosiwon" and GameState.money == 8200000 and GameState.get_total_asset_value() == before
		and GameState.get_housing_info() == expense, "marriage changed the economic contract")
	GameState.turn = 204
	_expect(not GameState.uses_shared_home_presentation(), "future ceremony")
	GameState.turn = 229
	preload("res://systems/StoryFacts.gd").record(GameState.story_facts, "arc_jiyeon_verdict_decision", 1, 228)
	_cold_load()
	_expect(not GameState.uses_shared_home_presentation() and GameState.get_presentation_home_display_name() == GameState.get_housing_display_name()
		and ImageRegistry.resolve_contextual_background_id("current_home_cooking") == "goshiwon_shared_kitchen", "stale home after separation")
	GameState.story_facts = {}
	GameState.flags.jiyeon_left = true
	_expect(not GameState.uses_shared_home_presentation(), "legacy separation")
	GameState.flags.erase("jiyeon_left")
	GameState.flags.erase("arc_jiyeon_wedding_gap_seen")
	GameState.flags.arc_jiyeon_wedding_night_seen = true
	_expect(GameState.uses_jiyeon_shared_home_presentation(), "legacy wedding night")
	GameState.flags.arc_daeun_wedding_day_seen = true
	_expect(GameState.get_presentation_home_background_id() == "daeun_newlywed_home" and not GameState.uses_jiyeon_shared_home_presentation(),
		"conflicting save changed Daeun's home")
	LocaleManager.set_language(original)


func _check_last_message() -> void:
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	const PERSONAL := preload("res://systems/Chapter5FinaleRoute.gd").JIYEON_OUTBOUND
	var original := LocaleManager.language
	for event in [PERSONAL, "arc_final_week"]:
		for index in 3:
			reset_life(240)
			GameState.flags.arc_final_week_seen = true
			GameState.event_log.append({"turn": 240, "event_id": event, "choice_index": index})
			var key: String = ["jiyeon_meal" if event == PERSONAL else "meal", "sorry", "eight"][index]
			_expect(YEAR.final_message() == YEAR.line(key), "last message before save " + key)
			_cold_load()
			for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
				LocaleManager.set_language(lang)
				_expect(YEAR.final_message() == YEAR.line(key) and YEAR.final_message() != "", "last message on disk " + lang + key)
			for invalid in [-1, 3, 0.5, 1.5, "1", true, null, NAN, INF]:
				GameState.event_log.back().choice_index = invalid
				_expect(YEAR.final_message() == "", "invalid message " + str(invalid))
	reset_life(240)
	GameState.event_log.append({"turn": 240, "event_id": PERSONAL, "choice_index": 1.0})
	_expect(YEAR.final_message() == "", "uncommitted message")
	GameState.flags.arc_final_week_seen = true
	GameState.r3_property_settlement = {"status": "registered"}
	GameState.flags[GameState.R3_READS] = {"outbound": {"event_id": PERSONAL, "choice_index": 2}}
	_expect(YEAR.final_message() == "", "wrong receipt for the last message")
	GameState.event_log.back().choice_index = 2.0
	_expect(YEAR.final_message() == YEAR.line("eight"), "matching last message")
	reset_life(1)
	LocaleManager.set_language(original)


func _check_jiyeon_dating_ending() -> void:
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	const TALK := "arc_y4_marriage_talk"
	const SENT := preload("res://systems/Chapter5FinaleRoute.gd").JIYEON_OUTBOUND
	var game: Object = load("res://scenes/MainGame.gd").new()
	var original := LocaleManager.language
	var ending := {"id":"jiyeon_man", "cg":"cg_ending_jiyeon_man", "description":"base",
		"description_if_known":{"jiyeon_gangnam_together":"married"}}
	for talk in 2:
		for message in 3:
			reset_life(240)
			GameState.flags.merge({"jiyeon_romance_started":true, "jiyeon_gangnam_together":true,
				"arc_y4_marriage_talk_seen":true, "arc_final_week_seen":true})
			GameState.event_log.append({"event_id":TALK, "turn":197, "choice_index":talk, "jiyeon_plain_speech":true})
			GameState.event_log.append({"event_id":SENT, "turn":240, "choice_index":message})
			var before: String = game._resolved_ending_description(ending)
			_cold_load()
			_expect(game._resolved_ending_description(ending) == before, "saved couple lost their last evening")
			for lang in ["ko","en","ja","zh-CN","zh-TW"]:
				LocaleManager.set_language(lang)
				var start := YEAR.line(["talkLater", "talkWait"][talk])
				var finish := YEAR.line(["dinnerPlace", "nameOnPaper", "callFirst"][message])
				var prose: String = game._resolved_ending_description(ending)
				_expect(prose == start + "\n\n" + finish and game._ending_description_beats(prose).size() == 2,
					"wrong café memory or letter " + lang)
				_expect(game._get_ending_cg_path(ending) == ImageRegistry.get_background("current_housing")
					and game._ending_run_summary("jiyeon_man") == YEAR.line("datingRecord")
					and not game._should_show_drawer_truth(), "wrong setting before wedding " + lang)
	GameState.event_log.clear()
	GameState.event_log.append({"event_id":TALK, "turn":181, "choice_index":0})
	_expect(YEAR.jiyeon_talk().is_empty() and YEAR.dating_finale().ends_with(YEAR.line("beforeCalling")),
		"assumed Jiyeon attended a shared conversation or got a letter")
	GameState.event_log.back().turn = 197
	_expect(YEAR.jiyeon_talk() == "talkYear", "inferred the plain speech proposal")
	GameState.event_log.back().choice_index = 0.5
	_expect(YEAR.jiyeon_talk().is_empty(), "fractional talk")
	GameState.event_log.clear()
	for flag in ["arc_jiyeon_wedding_gap_seen", "arc_jiyeon_wedding_night_seen",
			"jiyeon_kept_by_diminishing", "jiyeon_stayed_as_selves"]:
		GameState.flags[flag] = true
		_expect(game._resolved_ending_description(ending) == "married"
			and game._get_ending_cg_path(ending) == ImageRegistry.get_cg(ending.cg), "lost marriage " + flag)
		GameState.flags.erase(flag)
	for event in [YEAR.WEDDING, YEAR.VISITS.VERDICT]:
		GameState.event_log.append({"event_id":event, "turn":228, "choice_index":0})
		_expect(not YEAR.dating_ending("jiyeon_man"), "lost dated choice " + event)
		GameState.event_log.clear()
	GameState.flags.jiyeon_left = true
	_expect(not YEAR.dating_ending("jiyeon_man") and not YEAR.dating_ending("ordinary_life"), "reunited after leaving")
	game.free()
	reset_life(1)
	LocaleManager.set_language(original)


func _check_jiyeon_married_afterword() -> void:
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	const FACTS := preload("res://systems/StoryFacts.gd")
	const VERDICT := YEAR.VISITS.VERDICT
	var original := LocaleManager.language
	for choice in [0, 1, 2, -1]:
		reset_life(241)
		GameState.flags.arc_jiyeon_wedding_night_seen = true
		FACTS.record(GameState.story_facts, YEAR.WEDDING, 1, 206)
		if choice >= 0:
			FACTS.record(GameState.story_facts, VERDICT, choice, 228)
			GameState.event_log.append({"event_id":VERDICT, "turn":228, "choice_index":choice})
		_cold_load()
		var before := JSON.stringify(GameState.story_facts)
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			LocaleManager.set_language(lang)
			var expected := "guestList"
			if choice == 0: expected = "fatherOffice"
			if choice == 2: expected = "firstTextTogether"
			_expect(YEAR.married_afterword() == ("" if choice == 1 else YEAR.line(expected)),
				"marriage memory %s %s" % [choice, lang])
		_expect(before == JSON.stringify(GameState.story_facts), "reading a memory changed the wedding")
	LocaleManager.set_language(original)
	reset_life(240)
	GameState.flags.jiyeon_romance_started = true
	_expect(YEAR.married_afterword().is_empty(), "dating implied a wedding")
	GameState.flags.arc_jiyeon_wedding_gap_seen = true
	_expect(YEAR.married_afterword() == YEAR.line("notebookEdge"), "invented an old guest list")
	GameState.event_log.append({"event_id":YEAR.WEDDING, "turn":205, "choice_index":0})
	_cold_load()
	_expect(YEAR.married_afterword() == YEAR.line("groomGuests"), "lost the groom's guests")
	GameState.flags.jiyeon_kept_by_diminishing = true
	_cold_load()
	_expect(YEAR.married_afterword() == YEAR.line("fatherOffice"), "old decision lost")
	GameState.flags.jiyeon_stayed_as_selves = true
	_expect(YEAR.married_afterword() == YEAR.line("notebookEdge"), "contradictory outcomes")
	GameState.flags.erase("jiyeon_kept_by_diminishing")
	_expect(YEAR.married_afterword() == YEAR.line("firstTextTogether"), "old text lost")
	FACTS.record(GameState.story_facts, VERDICT, 0, 228)
	_expect(YEAR.married_afterword() == YEAR.line("notebookEdge"), "flag opposed dated verdict")
	GameState.flags.erase("jiyeon_stayed_as_selves")
	GameState.event_log.append({"event_id":VERDICT, "turn":228, "choice_index":2})
	_expect(YEAR.married_afterword() == YEAR.line("notebookEdge"), "two different verdict receipts")
	GameState.event_log.pop_back()
	for week in [227, 228.5, 241]:
		GameState.story_facts.scenes[VERDICT].last_week = week
		_expect(YEAR.married_afterword() == YEAR.line("notebookEdge"), "invalid decision week")
	GameState.story_facts.scenes[VERDICT].last_week = 228
	GameState.story_facts.scenes[VERDICT].choice = 0.5
	_expect(YEAR.married_afterword() == YEAR.line("notebookEdge"), "fractional decision")
	reset_life(1)


func _check_weekly_friend_receipts() -> void:
	const Y := preload("res://systems/YearFiveChoices.gd")
	var original := LocaleManager.language
	reset_life(240)
	# The summary and last hundred log entries no longer contain these events.
	GameState.flags[FULL.STATE_KEY].read_receipts = {
		"73":[{"event_id":"hyunsu_reunion_memory","turn":73,"choice_index":0}],
		"118":[{"event_id":Y.JH_COUNTER,"turn":118,"choice_index":1}],
		"127":[{"event_id":Y.JH_MIRROR,"turn":127,"choice_index":0}],
		"130":[{"event_id":Y.JH_RETURN,"turn":130,"choice_index":1}],
		"163":[{"event_id":Y.HY_HELP,"turn":163,"choice_index":1}],
		"200":[{"event_id":Y.HY_VIDEO,"turn":200,"choice_index":0}],
	}
	_cold_load()
	var reads: Dictionary = GameState.flags[FULL.STATE_KEY].read_receipts
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		_expect(Y.hyunsu_afterword() == Y.line("hyDoor"), "missed later video call " + lang)
		_expect(Y.jaehyuk_afterword("blackmailed") == Y.line("jhSettledNo"), "lost refusal " + lang)
	LocaleManager.set_language(original)
	reads["209"] = reads["127"]
	reads.erase("127")
	reads["209"][0].turn = 209
	_expect(Y.jaehyuk_afterword("blackmailed") == Y.line("jhSettled"), "late guarantee moved before refund")
	reads["130"][0].turn = 129
	_expect(Y.jaehyuk_afterword("blackmailed") == Y.line("jhDemand"), "refund too early for actual counteroffer")
	reads.erase("163")
	GameState.event_log.append({"event_id":Y.HY_VIDEO, "turn":200, "choice_index":1})
	_expect(Y.hyunsu_afterword().is_empty(), "conflicting video call answers")
	GameState.event_log.clear()
	reads["200"][0].choice_index = 0.5
	_expect(Y.hyunsu_afterword().is_empty(), "fractional video call reply")
	reset_life(1)


func _check_friend_names() -> void:
	const Y := preload("res://systems/YearFiveChoices.gd")
	const FACTS := preload("res://systems/StoryFacts.gd")
	const GIVEN := {"ko":"민준", "en":"Minjun", "ja":"ミンジュン", "zh-CN":"敏俊", "zh-TW":"敏俊"}
	var original := LocaleManager.language
	reset_life(241)
	FACTS.record(GameState.story_facts, Y.JH_COUNTER, 1, 116)
	FACTS.record(GameState.story_facts, Y.HY_MEET, 1, 73)
	FACTS.record(GameState.story_facts, Y.HY_HELP, 0, 223)
	for lang in GIVEN:
		LocaleManager.set_language(lang)
		for note in [Y.hyunsu_afterword(), Y.jaehyuk_afterword("blackmailed")]:
			_expect(GIVEN[lang] in note and GameState.player_name not in note, "friend given name " + lang)
	GameState.player_name = "준하"
	_cold_load()
	for lang in GIVEN:
		LocaleManager.set_language(lang)
		for note in [Y.hyunsu_afterword(), Y.jaehyuk_afterword("blackmailed")]:
			_expect("준하" in note and GIVEN[lang] not in note and "{name}" not in note, "saved friend name " + lang)
	LocaleManager.set_language("ko")
	_expect("준하였다." in Y.hyunsu_afterword() and "준하는 " in Y.jaehyuk_afterword("blackmailed"), "friend vowel")
	_expect("준하가 " in Y.line("jhReportNo"), "friend subject")
	GameState.player_name = "한별"
	_expect("한별이었다." in Y.hyunsu_afterword() and "한별은 " in Y.jaehyuk_afterword("blackmailed"), "friend consonant")
	GameState.player_name = "봄{name}"
	_expect(Y.jaehyuk_afterword("blackmailed").count("봄{name}") == 2, "reparsed player input")
	_expect("{name}" in Y.line("old_casino_result_0"), "expanded a story template too early")
	LocaleManager.set_language(original)
	reset_life(1)


func _check_ending_names() -> void:
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	const FILM := preload("res://systems/YearFiveFilm.gd")
	const FACTS := preload("res://systems/StoryFacts.gd")
	var original := LocaleManager.language
	reset_life(241)
	GameState.player_name = "봄{name}"
	GameState.flags.arc_jiyeon_wedding_gap_seen = true
	FACTS.record(GameState.story_facts, YEAR.WEDDING, 1, 206)
	FACTS.record(GameState.story_facts, FILM.PETITION, 0, 230)
	_cold_load()
	for lang in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(lang)
		var label := YEAR.married_afterword()
		var petition := YEAR.petition_afterword()
		_expect("봄{name}" in label and "봄{name}" in petition, "unresolved ending label " + lang)
		var narration := YEAR.dating_finale()
		_expect("봄" not in narration and "봄{name}" in GameState.format_event_text(narration), "ending narration " + lang)
	LocaleManager.set_language("ko")
	var payment := YEAR.payment_text(YEAR.WEDDING, "", {"cost":2000000, "cash":600000, "gap":0})
	_expect("봄" not in payment and "봄{name}" in GameState.format_event_text(payment), "wedding receipt name")
	_expect("봄{name}" in YEAR.line("datingRecord") and "봄{name}" in YEAR.line("eight"), "record and message")
	LocaleManager.set_language(original)
	reset_life(1)


func _check_family_names() -> void:
	var original := LocaleManager.language
	var game: Object = load("res://scenes/MainGame.gd").new()
	reset_life(241)
	GameState.player_name = "준하"
	for who in ["father", "daeun"]:
		GameState.get_cast_stage(who)
		GameState.cast[who].stage = "close"
	GameState.flags[PATHS.BOOK] = {"movevilla":{"week":165, "pick":0}}
	_cold_load()
	for lang in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(lang)
		var page := VBoxContainer.new()
		game._ending_cast_epilogue(page, "balanced_life", true)
		var names := {}
		for entry in page.find_children("*", "VBoxContainer", true, false):
			if entry.has_meta("ending_person"):
				names[entry.get_meta("ending_person")] = entry.get_child(-1).text
		page.free()
		for who in ["father", "daeun"]:
			var text := str(names.get(who, ""))
			_expect("준하" in text and "{name}" not in text, "saved family name " + lang + who)
		if lang == "ko":
			_expect("준하가 " in names.father and "준하는 " in names.daeun, "family note particles")
		_expect(("준하" in PATHS._moving_day()) == (lang in ["en", "zh-CN", "zh-TW"]), "moving name " + lang)
	game.free()
	LocaleManager.set_language(original)
	reset_life(1)


func _check_hyunsu_afterword() -> void:
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	const FACTS := preload("res://systems/StoryFacts.gd")
	var original := LocaleManager.language
	# The second call can come before or after the video call. Neither
	# Father's present status nor a phone number proves what was said.
	var cases := [
		["hyPhoto", ["hyunsu_reunion_photo", 0, 73], [YEAR.HY_VIDEO, 0, 200]],
		["hyDoor", ["hyunsu_reunion_memory", 0, 73], [YEAR.HY_VIDEO, 0, 200]],
		["hyKitchen", ["arc_hyunsu_night_talk", 2, 12], [YEAR.HY_VIDEO, 0, 200]],
		["hyThanks", [YEAR.HY_VIDEO, 0, 200]],
		["hySoon", [YEAR.HY_HELP, 1, 163], [YEAR.HY_VIDEO, 1, 200]],
		["hyBereaved", [YEAR.HY_BEREAVED, 0, 200]],
		["hyBereavedSoon", [YEAR.HY_BEREAVED, 1, 200]],
		["hyKeptCall", [YEAR.HY_MEET, 1, 73], [YEAR.HY_VIDEO, 0, 200], [YEAR.HY_HELP, 0, 223]],
		["hyHelp", [YEAR.HY_MEET, 0, 73], [YEAR.HY_HELP, 0, 223]],
		["hyNoCall", [YEAR.HY_VIDEO, 0, 200], [YEAR.HY_HELP, 1, 223]],
		["hyCard", [YEAR.HY_MEET, 0, 73]],
		["hyFirstJob", ["hyunsu_reunion_later", 1, 73]],
		["hyExam", ["hyunsu_result_pass", 0, 27]],
		["hySoup", ["hyunsu_pass_news", 0, 81]],
		["hyBoxes", ["hyunsu_pass_news", 1, 81]],
		["", [YEAR.HY_VIDEO, 1, 199]],
		["", [YEAR.HY_VIDEO, 0, 200], [YEAR.HY_BEREAVED, 1, 200]],
		["", [YEAR.HY_HELP, 2, 223]],
	]
	for scenario in cases:
		reset_life(241)
		for event in scenario.slice(1):
			FACTS.record(GameState.story_facts, event[0], event[1], event[2])
		if scenario[0] == "hyNoCall": GameState.flags.called_hyunsu_for_help = true
		if scenario[0] == "hyThanks": GameState.flags.father_passed = true
		_cold_load()
		var before := JSON.stringify([GameState.story_facts, GameState.flags, GameState.money])
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			LocaleManager.set_language(lang)
			var expected := "" if scenario[0] == "" else YEAR.line(scenario[0])
			_expect(YEAR.hyunsu_afterword() == expected, "Hyunsu " + lang + " " + str(scenario))
		_expect(before == JSON.stringify([GameState.story_facts, GameState.flags, GameState.money]), "Hyunsu history changed")
	LocaleManager.set_language(original)
	reset_life(240)
	GameState.flags.hyunsu_pivoted = true
	_expect(YEAR.hyunsu_afterword().is_empty(), "career change alone became a hiring notice")
	GameState.event_log.append({"event_id":YEAR.HY_VIDEO, "choice_index":1, "turn":200})
	_cold_load()
	_expect(YEAR.hyunsu_afterword() == YEAR.line("hySoon"), "lost legacy video call")
	FACTS.record(GameState.story_facts, YEAR.HY_VIDEO, 0, 200)
	_expect(YEAR.hyunsu_afterword().is_empty(), "contradictory call")
	GameState.event_log.clear()
	GameState.story_facts.scenes[YEAR.HY_VIDEO].choice = 0.5
	_expect(YEAR.hyunsu_afterword().is_empty(), "rounded a damaged answer")
	GameState.story_facts.scenes[YEAR.HY_VIDEO].choice = 0
	GameState.turn = 199
	_expect(YEAR.hyunsu_afterword().is_empty(), "future call")
	reset_life(1)


func _check_petition_afterword() -> void:
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	const Y5 := preload("res://systems/YearFiveFilm.gd")
	const FACTS := preload("res://systems/StoryFacts.gd")
	const PAST := {
		"arc_y3_cost_after_repaid": ["cleared_father_debt_from_sangchul", "deposit"],
		"arc_y3_cost_after_forgiven": ["sangchul_forgiven", "coffee"],
		"arc_y3_cost_after_leveraged": ["sangchul_leveraged", "badge"],
		"arc_y3_cost_after_buried": ["sangchul_truth_buried", "seat"],
		"arc_y3_cost_after_distanced": ["sangchul_quietly_distanced", "mail"],
	}
	const ANSWERS := ["Signed", "Declined", "Waited"]
	var language := LocaleManager.language
	var seen := {}
	for id: String in PAST:
		for i in ANSWERS.size():
			reset_life(241)
			GameState.flags[PAST[id][0]] = true
			if id == "arc_y3_cost_after_leveraged": GameState.flags.sangchul_used_fully = true
			FACTS.record(GameState.story_facts, id, 0, 133 + i)
			_expect(YEAR.petition_afterword().is_empty(), "year three invented a later meeting")
			GameState.flags[Y5.PETITION_FLAGS[i]] = true
			FACTS.record(GameState.story_facts, Y5.PETITION, i, 229 + i)
			_cold_load()
			var before := JSON.stringify([GameState.flags, GameState.story_facts, GameState.money])
			for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
				LocaleManager.set_language(lang)
				var notebook := Y5.ending_coda(GameState.flags)
				var card := YEAR.petition_afterword()
				_expect(card == YEAR.line(PAST[id][1] + ANSWERS[i]), "petition " + id + lang + str(i))
				_expect(not card.is_empty() and not seen.has(card) and card != notebook, "repeated petition " + id)
				seen[card] = true
			_expect(before == JSON.stringify([GameState.flags, GameState.story_facts, GameState.money]), "petition state changed")
	LocaleManager.set_language(language)
	for i in ANSWERS.size():
		reset_life(241)
		GameState.flags[Y5.PETITION_FLAGS[i]] = true
		GameState.flags.sangchul_forgiven = true
		_cold_load()
		_expect(YEAR.petition_afterword() == YEAR.line("petition" + ANSWERS[i]), "flag invented coffee")
	reset_life(241)
	GameState.event_log.append({"turn":232, "event_id":Y5.PETITION, "choice_index":1})
	_cold_load()
	_expect(YEAR.petition_afterword() == YEAR.line("petitionDeclined"), "legacy refusal")
	FACTS.record(GameState.story_facts, Y5.PETITION, 0, 232)
	_expect(YEAR.petition_afterword() == YEAR.line("petitionCafe"), "conflicting receipt")
	GameState.event_log.clear()
	GameState.flags.y5_far_refused_petition = true
	_expect(YEAR.petition_afterword() == YEAR.line("petitionCafe"), "contradictory petition")
	GameState.flags.y5_far_signed_petition = true
	_expect(YEAR.petition_afterword() == YEAR.line("petitionCafe"), "two answers")
	GameState.flags.erase("y5_far_refused_petition")
	FACTS.record(GameState.story_facts, Y5.Y3.COST_BURIED, 0, 136)
	_expect(YEAR.petition_afterword() == YEAR.line("seatSigned"), "dated visit lost")
	FACTS.record(GameState.story_facts, Y5.Y3.COST_REPAID, 0, 133)
	_expect(YEAR.petition_afterword() == YEAR.line("petitionSigned"), "contradictory earlier visits")
	for week in [228, 233]:
		GameState.story_facts.scenes[Y5.PETITION].last_week = week
		_expect(YEAR.petition_afterword().is_empty(), "out of window petition")
	GameState.story_facts.scenes[Y5.PETITION].last_week = 232
	GameState.turn = 121
	_expect(YEAR.petition_afterword().is_empty(), "early ending")
	GameState.turn = 241
	GameState.flags.sangchul_reported = true
	_expect(YEAR.petition_afterword().is_empty(), "reported Sangchul sought signature")
	reset_life(1)


func _check_jaehyuk_afterword() -> void:
	const Y := preload("res://systems/YearFiveChoices.gd")
	const FACTS := preload("res://systems/StoryFacts.gd")
	const AFTER := preload("res://systems/AfterChoice.gd")
	var original := LocaleManager.language
	var cases := [
		["reported", "jhReport"],
		["reported", "jhCourt", [Y.JH_WITNESS, 0, 237]],
		["reported", "jhStatement", [Y.JH_WITNESS, 1, 233]],
		["reported", "jhReportNo", [Y.JH_MIRROR, 0, 209]],
		["reported", "jhReportSigned", [Y.JH_MIRROR, 1, 119]],
		["reported", "jhReportUnread", [Y.JH_MIRROR, 2, 118]],
		["blackmailed", "jhDemand"],
		["blackmailed", "jhTransfer", [Y.JH_RETURN, 0, 128]],
		["blackmailed", "jhSettled", [Y.JH_RETURN, 1, 128], [Y.JH_MIRROR, 1, 209]],
		["blackmailed", "jhSettledNo", [Y.JH_MIRROR, 0, 119], [Y.JH_RETURN, 1, 128]],
		["blackmailed", "jhSettledSigned", [Y.JH_MIRROR, 1, 119], [Y.JH_RETURN, 1, 128]],
		["blackmailed", "jhSettledUnread", [Y.JH_MIRROR, 2, 118], [Y.JH_RETURN, 1, 128]],
		["partner_in_crime", "jhPartner"],
		["partner_in_crime", "jhRecording", [Y.JH_PARTNER, 0, 130]],
		["partner_in_crime", "jhShort", [Y.JH_PARTNER, 1, 130]],
		["betrayed", "jhLoss"],
		["betrayed", "jhDeleted", [Y.JH_PHOTO, 1, 116]],
		["betrayed", "jhKept", [Y.JH_PHOTO, 0, 116]],
		["betrayed", "jhPhotoNote", [Y.JH_PHOTO, 0, 116], [Y.JH_RECOVERY, 0, 125]],
		["betrayed", "jhPhotoAlarm", [Y.JH_PHOTO, 0, 116], [Y.JH_RECOVERY, 1, 125]],
		["reported", "jhTable", [Y.JH_COUNTER, 2, 116]],
	]
	var seen := {}
	for c in cases:
		reset_life(241)
		var branch := ["reported", "blackmailed", "partner_in_crime"].find(c[0])
		if branch >= 0: FACTS.record(GameState.story_facts, Y.JH_COUNTER, branch, 116)
		for event in c.slice(2):
			FACTS.record(GameState.story_facts, event[0], event[1], event[2])
		_cold_load()
		var before := JSON.stringify([GameState.story_facts, GameState.flags, GameState.money])
		for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
			LocaleManager.set_language(lang)
			var card := Y.jaehyuk_afterword(c[0])
			_expect(not card.is_empty() and card == Y.line(c[1]), "Jaehyuk " + lang + " " + str(c))
			_expect(not seen.has(card), "same Jaehyuk memory " + str(c))
			seen[card] = true
		_expect(before == JSON.stringify([GameState.story_facts, GameState.flags, GameState.money]), "Jaehyuk changed save")
	LocaleManager.set_language(original)
	reset_life(121)
	FACTS.record(GameState.story_facts, Y.JH_COUNTER, 0, 116)
	FACTS.record(GameState.story_facts, Y.JH_WITNESS, 0, 237)
	_expect(Y.jaehyuk_afterword("reported") == Y.line("jhReport"), "future testimony")
	GameState.turn = 241
	GameState.event_log.append({"event_id":Y.JH_WITNESS, "turn":237, "choice_index":1})
	_cold_load()
	_expect(Y.jaehyuk_afterword("reported") == Y.line("jhReport"), "witness receipt conflict")
	reset_life(241)
	GameState.flags.jaehyuk_exploited = true
	GameState.flags.vouched_jaehyuk_guarantee = true
	_expect(Y.jaehyuk_afterword("reported") == Y.line("jhReportSigned"), "guarantee became extortion")
	_expect(Y.jaehyuk_afterword("unknown").is_empty(), "invented a meeting")
	FACTS.record(GameState.story_facts, Y.JH_RETURN, 0, 128)
	_expect(Y.jaehyuk_afterword("partner_in_crime") == Y.line("jhPartner"), "confused settlement with refund")
	reset_life(241)
	GameState.flags.jaehyuk_night_was_real = true
	GameState.flags.deleted_jaehyuk_photo = true
	GameState.flags[FULL.STATE_KEY].read_receipts = {"125":[{"event_id":Y.JH_RECOVERY, "turn":125, "choice_index":1}]}
	_cold_load()
	_expect(Y.jaehyuk_afterword("betrayed") == AFTER.text("memory_alarm"), "old alarm or disputed photo")
	GameState.flags.erase("jaehyuk_night_was_real")
	GameState.flags[FULL.STATE_KEY].read_receipts.clear()
	FACTS.record(GameState.story_facts, Y.JH_RECOVERY, 0, 125)
	_expect(Y.jaehyuk_afterword("betrayed") == AFTER.text("memory_note"), "deleted photo returned")
	reset_life(1)


func _check_moving_day() -> void:
	var original := LocaleManager.language
	reset_life(53)
	GameState.money = 8200000
	_path_choice(53, "moveoneroom", 1)
	_expect(PATHS._moving_day().is_empty(), "declined move recalled")
	_path_choice(101, "moveoneroom", 0)
	_cold_load()
	var ledger := PATHS.book()
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		GameState.turn = 241
		GameState.flags.erase("arc_daeun_wedding_day_seen")
		GameState.flags.erase("daeun_divorced")
		ledger.erase("movevilla")
		ledger.erase("moveapartment")
		var studio := PATHS.line("movedStudio")
		var villa := PATHS.line("movedVilla")
		var flat := PATHS.line("movedApartment")
		var work := {"aftermath":[]}
		PATHS._notebook({"id":"ordinary_life"}, work)
		_expect(work.aftermath == [studio], "retry without another notebook page " + lang)
		for bad in [false, 0.5, "0", 1, null]:
			ledger.movevilla = {"week":165.0, "pick":bad}
			_expect(PATHS._moving_day() == studio, "invalid move choice " + lang)
		for bad in [53.5, 164, 189, 237, "165", null]:
			ledger.movevilla = {"week":bad, "pick":0.0}
			_expect(PATHS._moving_day() == studio, "invalid move week " + lang)
		ledger.movevilla = {"week":165.0, "pick":0.0}
		GameState.turn = 164
		_expect(PATHS._moving_day() == studio, "future address " + lang)
		GameState.turn = 241
		GameState.flags.arc_daeun_wedding_day_seen = true
		GameState.story_facts = {}
		preload("res://systems/StoryFacts.gd").record(GameState.story_facts, "arc_daeun_wedding_day", 0, 200)
		var home := GameState.get_presentation_home_name()
		_expect(PATHS._moving_day() == villa and home != GameState.get_housing_name(), "pre-wedding letter " + lang)
		ledger.moveapartment = {"week":205, "pick":0, "road":"move", "page":"move"}
		_expect(PATHS._moving_day() == villa and GameState.get_presentation_home_name() == home, "shared home " + lang)
		GameState.flags.daeun_divorced = true
		_expect(PATHS._moving_day() == flat, "later apartment " + lang)
		ledger.moveapartment.road = "trade"
		_expect(PATHS._moving_day() == villa, "unrelated move " + lang)
	LocaleManager.set_language(original)


func _check_paths() -> void:
	var photos := PATHS.PRINTS
	var original := MetaProgression.data.duplicate(true)
	MetaProgression.data[photos.ALBUM] = ["missing", 7]
	_expect(photos.earned().is_empty() and not photos.keep("missing"),"bogus print")
	_expect(photos.keep("storeJoin") and not photos.keep("storeJoin"),"duplicate print")
	MetaProgression.load_meta()
	_expect(photos.earned() == ["storeJoin"],"lost print")
	MetaProgression.data = original
	MetaProgression.save_meta()
	var unique := {}
	for key in photos.SHEETS:
		var slot := 0
		for item in photos.SHEETS[key]:
			var photo := photos.picture(item) as AtlasTexture
			_expect(photo != null and not unique.has(item) and photo.region.size == Vector2(758,502) and photo.region.position == Vector2(5+(slot%2)*768,5+floori(slot/2.0)*512), "photo "+item)
			unique[item]=true
			slot += 1
	_expect(unique.size()==44, "missing keepsake")
	for key in photos.OBJECTS:
		var object := photos.picture(key,true) as AtlasTexture
		_expect(unique.has(key) and object.region.size == Vector2(758,502) and object.atlas != (photos.picture(key) as AtlasTexture).atlas, "finale "+key)
	reset_life(240)
	GameState.flags[PATHS.BOOK]={"jiyeon2":{"week":217,"pick":0},"daeun2":{"week":212,"pick":1},"pin":{"road":"jiyeon"}}
	GameState.flags.jiyeon_romance_started=true
	GameState.flags.daeun_married=true
	_expect(PATHS._achievements()==["daeun"] and PATHS._chosen()=="daeun", "stale romance after marriage")
	GameState.flags.daeun_married=false
	_expect(PATHS._chosen()=="jiyeon", "missing relationship")
	GameState.event_log.append({"event_id":"arc_jiyeon_verdict_decision","choice_index":1})
	_expect(PATHS._chosen()=="", "separation ignored")
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		for item in unique:
			_expect(PATHS.line(item+"Title")!="" and PATHS.line(item+"After")!="", "print label "+item)
		for key in PATHS.TEXT.data:
			# A literal percent (or the words “fifteen percent”) is not a placeholder.
			for token in ["%s", "%d"]:
				_expect(PATHS.line(key) != "" and PATHS.line(key).count(token) == PATHS.TEXT.data[key].ko.count(token),"path translation "+key)
		for k in PATHS.OPEN:
			for suffix in ["Start","End"]:
				for which in ["","A","B","0","1"]:
					_expect(not PATHS.line(k+suffix+which).is_empty(), k+suffix+which)
			for i in 2:
				_expect(PATHS.line(k+"End"+str(i)+"Title") != PATHS.line(k+"End"+str(1-i)+"Title"),k+" endings")
		for trade in PATHS.TRADES:
			reset_life(39)
			GameState.money = 24000000.0
			var covers := {}
			var paid := {}
			for i in 37:
				var date := str(i+1)
				covers[date] = [{"kind":trade,"returns":0}]
				paid[date] = {"worked":4,"settled":true}
			GameState.flags[BUDGET.COVER] = covers
			_expect(PATHS.scene(39,10000000).is_empty(),"unconfirmed labor opened a route")
			GameState.flags[BUDGET.BOOK] = paid
			_path_choice(39,"trial",0)
			_expect(PATHS.trade() == trade,"wrong trade")
			_path_choice(74,"training",0)
			GameState.turn = 102
			_expect(PATHS.scene(102,0).is_empty(), "sold without room for rent")
			var offer := PATHS.scene(102,BUDGET.position().free)
			_expect(PATHS.commit(offer,0,0) == "","accepted stale price")
			_path_choice(102,"bid",0)
			_expect(PATHS.working() and PATHS.margin(trade,2) == 16000 and PATHS.equity_value() > 0,"owner")
			var value: float = GameState.get_total_asset_value()
			_cold_load()
			_expect(GameState.get_total_asset_value() == value and PATHS.working() and PATHS.scene(102,99999999).is_empty(),"ownership after reload")
			_path_choice(161,"staff",int(trade=="cover"))
			_expect(PATHS.reward("staff") == ("" if trade == "cover" else trade+"Join"), "unearned hire")
			_path_choice(200,"risk",int(trade=="cover"))
			_expect(PATHS.reward("risk") == ("closed" if trade == "cover" else ""), "wrong closure")
			if trade != "cover": _path_choice(224,"exit",int(trade=="delivery"))
			if trade != "cover":
				_expect(PATHS.reward("exit")==("storeSecond" if trade=="store" else "deliveryHand"),"wrong shop")
				if trade == "store":
					var net := int(PATHS.book().exit.cost) - PATHS.EXPANSION_DEPOSIT
					_expect(net == 120000 and PATHS.margin(trade,2) == 34000, "expansion math")
					_expect(PATHS.equity_value() == int(PATHS.book().open.cost * 0.65) + 2000000,"deposit")
					GameState.flags[PATHS.BOOK].exit.cost = 3000000
					_expect(PATHS.equity_value() == int(PATHS.book().open.cost * 0.65) + 2000000,"legacy equity")
					GameState.flags[PATHS.BOOK].exit.cost = 0
					_expect(PATHS.margin(trade,2) == 22000,"free expansion on stay")
			if trade != "store":
				_expect(PATHS.equity_value() == 0 and not PATHS.working() and PATHS.margin(trade,4)==0,"disposed business still pays")
			GameState.turn = 240
			var work := GameState.CAREER_AFTERWORD.read()
			var edition := REVIEW.edition({"id":"ordinary_life","title":"initial"},work)
			_expect(edition.title == PATHS.title(trade) and edition.id == "ordinary_life" and work.beats[0]==PATHS.line(PATHS._page(trade)+"After"),"route echo")
			_expect(not edition.has("finale_title"), "ordinary ending lost its notebook heading")
		reset_life(53)
		GameState.money = 8200000
		var assets: float = GameState.get_total_asset_value()
		_path_choice(53,"moveoneroom",0)
		_expect(GameState.housing=="oneroom" and GameState.get_total_asset_value()==assets and GameState.money==3200000,"move should preserve net assets")
		reset_life(61)
		GameState.flags.notebook_motive_family = true
		_path_choice(61,"family1",0)
		GameState.flags.father_passed = true
		GameState.turn = 182
		_expect(PATHS.scene(182,0).get("road","")!="family","contacted deceased parent")
		for mode in 3:
			reset_life(236)
			GameState.flags[GameState.FOUNDER_CONTRACT.RESERVED]=201
			GameState.event_log.append({"event_id":GameState.FOUNDER_CONTRACT.SALE,"turn":235,"choice_index":1})
			var before: float = GameState.money
			_path_choice(236,"equity",int(mode>0))
			if mode>0: _path_choice(238,"transfer",int(mode==2))
			_cold_load()
			_expect(GameState.money==before+[800000000,160000000,0][mode] and not GameState.flags.get("startup_exit",false),"alternative sale")
		reset_life(230)
		var archived := {}
		for k in ["bet","trade","crew"]: archived[k+"2"]={"week":217,"pick":1}
		GameState.flags[PATHS.BOOK]=archived
		_path_choice(230,"pin",2)
		_expect(PATHS._chosen()==PATHS.book().pin.road, "ignored pinned memory")
		GameState.turn = 240
		var work := GameState.CAREER_AFTERWORD.read()
		var dated_work := GameState.CAREER_AFTERWORD.read()
		GameState.flags.startup_launched=true
		GameState.flags[PATHS.BOOK]={"found2":{"week":221,"pick":1}}
		GameState.flags["living_weeks"] = {"2":{"worked":1,"short":true}}
		GameState.flags["notebook_motive_family"] = true
		GameState.flags["father_passed"] = true
		REVIEW.edition({"id":"ordinary_life","title":"base","description":"base"},dated_work)
		_expect(dated_work.get("summary","")==PATHS.line("datedEntry") % [221,PATHS.line("foundEnd1")], "founded business described as abandoned")
		_expect(LIFE.line("firstNotebook") in "\n".join(dated_work.aftermath), "first-year wish became a present promise")
		GameState.flags.erase("father_passed")
		GameState.flags.erase("notebook_motive_family")
		GameState.flags.erase("living_weeks")
		GameState.flags[PATHS.BOOK]=archived
		var paired := REVIEW.edition({"id":"jiyeon_man","title":"relationship","description":"original"},work)
		_expect(work.get("keepsake","")==PATHS._page(PATHS._chosen()),"lost photo")
		_expect(paired.title == PATHS.title(PATHS._chosen()) and paired.description=="original" and paired.id=="jiyeon_man","relationship masked chosen page")
		_expect(paired.get("finale_title") == "relationship" and work.titles[work.get("keepsake_index", 0)] == paired.title,
			"notebook heading replaced the couple's closing scene " + lang)
	LocaleManager.set_language("ko")
	print("LIFE_PATHS_CHECKED languages=5 industries=3 alternatives=3")


func _check_fifth() -> void:
	reset_life(240)
	var history := {}
	for i in 96:
		history[str(i+1)] = {"worked":5,"settled":true}
	GameState.flags[BUDGET.BOOK] = history
	var work := GameState.CAREER_AFTERWORD.read()
	REVIEW.edition({"id":"ordinary_life"},work)
	_expect(PATHS.fifth_progress() == Vector2i(96,2) and not work.has("fifth_start"),"two-year rush")
	history["96"].worked = 4
	history["097"] = {"worked":5,"settled":true}
	history["241"] = {"worked":5,"settled":true}
	history["98"] = {"worked":6,"settled":true}
	history["240"] = {"worked":5,"settled":false}
	_expect(PATHS.fifth_progress() == Vector2i(95,2),"unsettled, invalid or future credit")
	history["240"].settled = true
	_cold_load()
	_expect(PATHS.fifth_progress() == Vector2i(96,3),"final-week credit lost on load")
	_expect(PATHS.tooltip().contains(PATHS.line("quotaMet")),"weekly challenge still prompts overtime")
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		for pair in [["with_daeun","Peer"],["jiyeon_man","Lead"],["ordinary_life","Owner"]]:
			var log := {}
			if pair[1] == "Lead": log["roster"] = {"pick":0,"week":201}
			if pair[1] == "Owner":
				log["trial"] = {"pick":0,"road":"store","week":39}
				log["open"] = {"pick":0,"cost":12000000,"week":106}
			GameState.flags[PATHS.BOOK] = log
			work = GameState.CAREER_AFTERWORD.read()
			var shown := REVIEW.edition({"id":pair[0],"title":"base","description":"kept"},work)
			_expect(work.has("fifth_start") and work.beats[-2] == PATHS.line("ask"+pair[1]), "invented job "+lang)
			_expect(shown.id == pair[0] and (pair[0] == "ordinary_life" or shown.description == "kept") and work.images.size() == work.titles.size() and work.images.size() == work.beats.size(),"replaced ending "+lang)
	LocaleManager.set_language("ko")
	work = GameState.CAREER_AFTERWORD.read()
	REVIEW.edition({"id":"burnout"},work)
	_expect(not work.has("fifth_start"),"premature burnout unlock")
	GameState.flags.erase(FULL.STATE_KEY)
	REVIEW.edition({"id":"ordinary_life"},work)
	_expect(not work.has("fifth_start"),"demo unlock")
	# JSON restores choice indices as floats. Switch language once per set
	# of careers, and compare both replies before and after serialization.
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		_check_career_returns(lang)
	LocaleManager.set_language("ko")
	print("FIFTH_CHECKED years=2/3 weeks=95/96 locales=5 careers=15 roles=3")


func _check_career_returns(lang: String) -> void:
	for n in range(1,16):
		reset_life(181)
		var job := "job_%02d" % n
		GameState.current_job = {"id":job}
		var key := "support" if n == 11 else job + "_2"
		GameState.flags.career_decisions = {key:{"job":job,"started":0,"pick":0,"week":154}}
		var offer := PATHS._career_return(181,0)
		_expect(offer.get("id","") == "case4" and offer.text.contains(PATHS.line(job+"Replay")), "job missing "+job)
		if offer.is_empty(): continue
		GameState.flags[PATHS.BOOK] = {"case4":{"week":181,"job":job,"page":offer.page,"started":0,"pick":1}}
		GameState.turn = 216
		var later := PATHS._career_return(216,0)
		_expect(later.get("nights",false) and not PATHS.PRINTS.sheet(later.photo).is_empty(), "bad callback "+job)
		for answer in [0, 1]:
			GameState.flags[PATHS.BOOK].case4.pick = answer
			var original := PATHS._career_return(216, 60000)
			var expected := PATHS.line(job+"Replay") + "\n" + PATHS.line(offer.page + str(answer)) + "\n\n"
			GameState.flags[PATHS.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[PATHS.BOOK]))
			var restored := PATHS._career_return(216, 60000)
			_expect(restored == original and str(restored.get("text", "")).begins_with(expected),
				"career replay after reload %s %s %d" % [job, lang, answer])
		GameState.flags.job_started_turn = 185
		_expect(PATHS._career_return(216,999999).is_empty(),"old employer "+job)

const CITY := preload("res://systems/SeoulOuting.gd")
const TRIP_GAME := preload("res://scenes/ui/SeoulChallenge.gd")
const KEEPSAKES := preload("res://systems/EveningKeepsakes.gd")


func _check_seoul() -> void:
	reset_life(121)
	MetaProgression.data.erase(KEEPSAKES.KEY)
	var initial_cash: float = GameState.money
	_expect(not CITY.purchase(0,120) and not CITY.purchase(-1,120),"payment outside settlement")
	_expect(not CITY.record(0,1,100) and not CITY.record(0,0,101),"skip locked level or exceed cap")
	_expect(CITY.record(0,0,59) and CITY.stamps()==0,"premature stamp")
	for index in 4:
		for level in 3:
			var game := TRIP_GAME.new()
			game.setup(index,level)
			add_child(game)
			var scores := []
			game.scored.connect(func(points: int): scores.append(points))
			game.start()
			game.start()
			if index==3:
				game.confirm()
				_expect(game.cancel_pick() and game.step == 0,"cancel selected tile")
				for cell in 9:
					if game.tiles[cell] != cell:
						game.cursor = cell
						game.confirm()
						game.cursor = game.tiles.find(cell)
						game.confirm()
				_expect(game.step == game.total,"wrong minimum swap count")
			else:
				for action in game.total:
					if index==0:
						game.progress = 1
						game.lane = game.order[game.step]
						game._process(0)
					else:
						if index==1: game.progress = game.target
						else: game.lane = game.order[game.step]
						game.confirm()
			game.confirm()
			_expect(not game.active and scores==[100],"unsolvable or duplicate finish %d/%d" % [index,level])
			_expect(CITY.record(index,level,100,game.attempt),"save a clean completion")
			_expect(CITY.R.personal(index,level) == game.attempt,"lost personal result")
			game.free()
			_expect(CITY.record(index,level,100) and CITY.record(index,level,40) and CITY.best(index,level)==100,"high score overwritten")
			_expect(CITY.rank_count(index)==level+1 and CITY.stamps()==index+1,"level or stamp count")
			_expect(("seoulMap" in KEEPSAKES.album())==(index==3),"postcard threshold")
	_expect(CITY.meal(120).is_empty() and not CITY.purchase(CITY.MARKET,120,"invalid"),"dish without purchase")
	_expect(KEEPSAKES.pin("seoulMap") and not KEEPSAKES.pin("unearned"),"invalid pin")
	_expect(GameState.turn==121 and GameState.money==initial_cash,"replays consumed time or money")
	GameState.flags[CITY.BOOK] = {"120":{"river":4500,"tower":6500},"124":{"market":3500}}
	_expect(CITY.expenses(117,120)==0 and CITY.expenses(121,124)==11000 and CITY.expenses(125,128)==3500,"wrong month for trip bill")
	_expect(CITY.meal(124)=="market","original fish cake receipt")
	for id in CITY.DISHES:
		GameState.flags[CITY.BOOK]["124"]["dish"] = id
		_expect(CITY.meal(124)==id and CITY.expenses(125,128)==3500,"order charged twice "+id)
	GameState.flags[CITY.BOOK]["124"]["dish"] = "invalid"
	_expect(CITY.meal(124)=="market","bad dish fallback")
	reset_life(121)
	MetaProgression.load_meta()
	_expect(CITY.stamps()==4 and KEEPSAKES.pinned()=="seoulMap" and CITY.expenses(121,124)==0,"replay ownership")
	_expect(not KEEPSAKES.photograph("bridge",Vector2(NAN,0)) and not KEEPSAKES.photograph("none",Vector2.ZERO),"accepted bad shot")
	for key in KEEPSAKES.SUBJECTS: KEEPSAKES.photograph(key,KEEPSAKES.SUBJECTS[key])
	_expect(KEEPSAKES.walk_ids().size()==16,"unreachable camera target")
	for pid in ["daeun","jiyeon"]:
		var looks := KEEPSAKES.styles(pid)
		_expect(not KEEPSAKES.choose(pid,looks[0]),"wardrobe before relationship")
		GameState.flags[pid+"_romance_started"] = true
		_expect(not KEEPSAKES.choose(pid,looks[1]) and not KEEPSAKES.buy(pid,looks[1],120),"gift without checkout")
		var receipts := {}
		for id in looks:
			if KEEPSAKES.PRICES.has(id): receipts[id] = {"turn":121,"amount":KEEPSAKES.PRICES[id]}
		GameState.flags[KEEPSAKES.PURCHASES] = receipts
		for id in looks:
			_expect(KEEPSAKES.choose(pid,id),"invalid outfit "+id)
			for pose in 2:
				_expect(KEEPSAKES.print_for(pid,id,pose)!=null and KEEPSAKES.pair_photo(pid,id,pose,120),"missing photo "+id)
				_expect(KEEPSAKES.memory(pid,id).get("pose",-1)==pose,"lost pose")
				var sheet: String = KEEPSAKES.SESSIONS[pid][looks.find(id) / 2]
				for at in [96, 100, 192, 196]:
					var frame := KEEPSAKES.print_for(pid, id, pose, at)
					var suffix := "" if at <= 96 else ("_y3" if at <= 192 else "_y5")
					_expect(frame != null and frame.atlas.resource_path.ends_with("/" + sheet + suffix + ".png"),
						"wrong sitting " + id + " at " + str(at))
			_expect(not KEEPSAKES.pair_photo(pid,id,2,120) and not KEEPSAKES.pair_photo(pid,id,0,121),"bad pose or week")
		MetaProgression.load_meta()
		GameState.turn = 228
		for id in looks:
			var shot := KEEPSAKES.memory(pid,id)
			_expect(shot.get("pose",-1)==1 and shot.get("week",-1)==120,"lost photo on reload "+id)
			if not shot.is_empty():
				var old := KEEPSAKES.print_for(pid, id, int(shot.pose), int(shot.week))
				_expect(old.atlas.resource_path.ends_with("_y3.png"), "saved photo changed " + id)
		GameState.turn = 121
		GameState.flags["daeun_let_her_go" if pid=="daeun" else "jiyeon_left"] = true
		_expect(KEEPSAKES.partner()=="" and KEEPSAKES.memory(pid,looks[0]).is_empty(),"stale relationship")
	print("SEOUL_CHECKED stages=12 photos=16 poses=32")


func _check_outing_records() -> void:
	reset_life(121)
	var before: float = GameState.money
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		for id in CITY.M.CARDS:
			for key in ["","Ask","a","b","aEnd","bEnd"]:
				_expect(not CITY.M.line(id+key).is_empty(),"missing outing text "+id+key)
			if id == "noodle": continue
			for pid in ["jiyeon","daeun"]:
				_expect(not CITY.M.line(id+pid).is_empty(),"missing date "+id+pid)
				if CITY.M.CARDS.find(id) < 8:
					for option in ["a","b"]:
						_expect(not CITY.M.line(id+pid+option).is_empty(),"missing reaction")
						_expect(not CITY.M.line(id+option+"Again").is_empty(),"missing echo")
	LocaleManager.set_language("ko")
	for y in 5:
		for month in range(1,13):
			var w := y*48+4*month
			_expect(CITY.M.unlocked(w)==2*y,"early destination")
			var season := ["steam","steam","picnic","picnic","picnic","cycle","cycle","cycle","spark","spark","spark","steam"][month-1] as String
			_expect(CITY.M.season(w)==season,"wrong month")
	GameState.flags[CITY.WALKS] = {"112":{"market":true,"mail_":"a","mail_daeun":"b"},"116":{"market":true}}
	GameState.flags[CITY.BOOK] = {"116":{"market":3500},"120":{"market":3500}}
	_expect(CITY.visits(2,120)==3 and CITY.expenses(113,121)==7000,"free visit or legacy receipt duplicated")
	_expect(CITY.earlier("mail",120,"")=="a" and CITY.earlier("mail",120,"daeun")=="b" and CITY.earlier("mail",112,"")=="","crossed memories")
	_expect(not CITY.remember("market",116) and not CITY.remember("mail",120,"jiyeon","b"),"stale visit or absent date")
	GameState.flags["jiyeon_romance_started"] = true
	GameState.flags["arc_y3_jiyeon_departure_seen"] = true
	_expect(CITY.companion().is_empty(),"long distance date")
	GameState.flags["arc_jiyeon_year5_return_seen"] = true
	_expect(CITY.companion()=="jiyeon","return date missing")
	for id in CITY.M.CARDS:
		_expect(KEEPSAKES.keep_card(id) and KEEPSAKES.keep_card(id) and KEEPSAKES.album().count(id)==1,"duplicate card")
		var art := KEEPSAKES.picture(id) as AtlasTexture
		_expect(art != null and art.region.size.x <= 768 and art.region.size.y <= 512 and art.filter_clip,"sheet leak")
	_expect(KEEPSAKES.pin("mail") and not KEEPSAKES.keep_card("other"),"invalid card")
	var game := TRIP_GAME.new()
	add_child(game)
	game.setup(0,3)
	game.start()
	var result := []
	game.scored.connect(func(points: int): result.append(points))
	for tick in 300:
		game.lane = game.order[0]
		game.progress = 1.0
		game._process(0.0)
	game.lane = (game.order[0]+1)%3
	game.progress = 1.0
	game._process(0.0)
	_expect(result==[300] and game.order.size()==4,"endless ride, wrong gate count or unbounded memory")
	game.free()
	game = TRIP_GAME.new()
	add_child(game)
	game.setup(2,2)
	game.start()
	game.assist()
	for step in game.total:
		game.lane = game.order[step]
		game.confirm()
	_expect(not game.active and game.attempt.is_empty(),"aided record")
	game.free()
	var clean := CITY.R.personal(3,0)
	_expect(not CITY.R.beats(3,0,{"value":3,"ms":1}) and not CITY.R.beats(3,0,{"value":1,"ms":1}),"wrong swap direction")
	_expect(not CITY.R.beats(3,0,{"value":2,"ms":clean.ms+1}),"slower time")
	_expect(CITY.R.beats(3,0,{"value":2,"ms":clean.ms-1}) if clean.ms>1 else true,"faster time")
	_expect(not CITY.R.beats(1,0,{"value":10001,"ms":1}),"invalid precision")
	GameState.flags["dispatch_cover"] = {"1":[{"kind":"day","sorted":4,"returns":0},{"kind":"delivery","sorted":2,"returns":0}],
		"3":[{"kind":"store","sorted":5,"returns":0},{"kind":"store","sorted":5,"returns":1}],
		"4":[{"kind":"store","sorted":4,"returns":0}],"5":[{"kind":"store","sorted":4,"returns":0},{"kind":"store","sorted":4,"returns":0}]}
	_expect(CITY.R.shifts(4).get("store")==2 and CITY.R.shifts(5).get("store")==3,"shift ordering, break or future")
	var peaks := {"distance":300}
	CITY.R.visit(peaks,"trading",{"rounds":4,"trade_book":{"orders":[{"side":"buy","profit":5000},{"side":"sell","profit":2000,"cost_estimated":true},{"side":"sell","profit":1000,"cost_estimated":false},{"side":"sell","profit":-30}]}})
	CITY.R.visit(peaks,"race",{"rounds":0,"net":600})
	CITY.R.visit(peaks,"holdem",{"rounds":1,"net":-60})
	CITY.R.visit(peaks,"casino",{"rounds":4,"net":5000,"table_peaks":{"blackjack":900,"slot":100}})
	_expect(CITY.R.merge(peaks) and CITY.R.merge({"trading":500,"slot":50,"distance":250}),"personal best write")
	_expect(CITY.R.training("resume",7,12) and CITY.R.training("resume",0,12) and CITY.R.training("interview",0,15),"training record")
	_expect(not CITY.R.training("resume",16,15) and not CITY.R.training("other",1,2),"invalid training")
	GameState.flags["dispatch_cover"]["1"][0]["crew"] = {"cash":32000,"invest":17000}
	_expect(CITY.R.merge(CITY.R.shifts(4)) and CITY.R.best("crew")==32000,"crew cash")
	var prior := CITY.R.book().duplicate(true)
	reset_life(5)
	MetaProgression.load_meta()
	# JSON has a single number type. Compare the full roundtrip as JSON numbers.
	_expect(JSON.parse_string(JSON.stringify(prior)) == CITY.R.book(),"changed all-time records on disk")
	_expect(CITY.R.best("slot")==100 and CITY.R.best("blackjack")==900 and not CITY.R.best("race") and not CITY.R.best("holdem"),"merged or empty wins")
	_expect(CITY.R.best("trading")==1000 and CITY.R.best("distance")==300 and CITY.R.personal(3,0)==clean,"rollback after replay")
	_expect(KEEPSAKES.pinned()=="mail" and CITY.visits(2,120)==0 and CITY.earlier("mail",120,"")=="","carried run visit")
	_expect(GameState.turn==5 and GameState.money==before,"record affected wallet or turn")
	_expect(CITY.R.best("resume")==5833 and CITY.R.book().has("interview") and CITY.R.best("interview")==0,"training best changed")
	print("OUTING_RECORDS_OK locales=5 months=60 cards=16 endless=300 personal=12")


const PRIZES := KEEPSAKES.P


func _check_record_prizes() -> void:
	var old := KEEPSAKES.state().duplicate(true)
	var perks := MetaProgression.get_unlocked_titles().duplicate()
	var cash: float = GameState.money
	var turn: int = GameState.turn
	_expect("terrace" in KEEPSAKES.album() and "lastChip" in KEEPSAKES.album(),"retroactive photo missing")
	_expect("indigo" in KEEPSAKES.unseen() and "claret" not in KEEPSAKES.unseen(),"prior best or failed interview ignored")
	_expect(KEEPSAKES._store({"seoul_scores":{"market0":100},"pin":"hotcake","badge":"reader","border":"night","coat":"claret"}),"empty prize case")
	_expect(KEEPSAKES.pinned()=="" and KEEPSAKES.ornament("badge")=="" and KEEPSAKES.ornament("border")=="" and KEEPSAKES.outfit()[0]=="auto","locked item equipped")
	_expect(not KEEPSAKES.apply_prize("hotcake") and KEEPSAKES.picture("hotcake")==null and not KEEPSAKES.pin("hotcake"),"assisted score gave photo")
	_expect(not KEEPSAKES.apply_prize("unknown") and not KEEPSAKES.dress("claret","none"),"unearned outfit")
	var peaks := {}
	for id in PRIZES.GOALS:
		var metric: String = PRIZES.GOALS[id][0]
		if metric == "casino": metric = "slot"
		var n: int = PRIZES.GOALS[id][1]
		var short := n+1 if metric.begins_with("swaps") else n-1
		var stage := metric.right(1).is_valid_int()
		var test := {metric:{"value":short,"ms":1} if stage else short}
		_expect(not PRIZES.earned(id,{"personal_bests":test}),"early reward "+id)
		peaks[metric] = {"value":n,"ms":1000} if stage else n
		_expect(PRIZES.earned(id,{"personal_bests":peaks}),"threshold "+id)
	for raw in [null,"10000",true,-1,9000.5,10001,INF]:
		_expect(not PRIZES.earned("ginkgo",{"personal_bests":{"precision0":{"value":raw,"ms":100}}}),"invalid precision earned reward")
	_expect(not PRIZES.earned("terrace",{"personal_bests":{"swaps0":{"value":1,"ms":500}}}),"impossible swaps")
	_expect(PRIZES.display_target("ginkgo")==90 and PRIZES.display_target("artisan")==95 and PRIZES.display_target("linen")==80,"percentage scales")
	_expect(KEEPSAKES._store({"personal_bests":peaks}),"legacy record write")
	_expect(KEEPSAKES.unseen().size()==26,"catalogue size")
	var room := preload("res://scenes/ui/EveningRoom.gd").new()
	add_child(room)
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		for id in PRIZES.GOALS:
			var goal := room._goal(id)
			_expect(not PRIZES.line(id).is_empty() and not goal.is_empty() and not goal.contains("00%"),"prize condition "+id+lang)
	LocaleManager.set_language("ko")
	room._prizes(0)
	var first: Button = room.items.indigo
	_expect(first.get_node(first.focus_neighbor_top)==room.items.looks and room.items.looks.get_node(room.items.looks.focus_neighbor_right)==room.items.borders,"reward focus")
	_expect(KEEPSAKES.unseen().size()==20 and KEEPSAKES.outfit()==["auto","none"],"preview equipped or hid a different tab")
	room.free()
	for i in 4:
		for id in PRIZES.group(i):
			_expect(KEEPSAKES.apply_prize(id),"apply prize "+id)
			if i == 3:
				var pic := KEEPSAKES.picture(id) as AtlasTexture
				_expect(pic and pic.filter_clip and pic.region.size.x<768 and pic.region.size.y<512 and KEEPSAKES.album().count(id)==1,"photo crop "+id)
		_expect(KEEPSAKES.see_group(i),"viewed tab")
	_expect(CITY.R.merge({"distance":1,"slot":0}),"lower best")
	MetaProgression.load_meta()
	_expect(KEEPSAKES.unseen().is_empty() and KEEPSAKES.outfit()==["claret","smoke"] and KEEPSAKES.pinned()=="lastChip","lost prizes on reload")
	_expect(KEEPSAKES.ornament("border")=="night" and KEEPSAKES.ornament("badge")=="reader","lost accessories")
	for id in ["reader","night","lastChip"]: _expect(KEEPSAKES.apply_prize(id),"remove prize")
	_expect(KEEPSAKES.ornament("border")=="" and KEEPSAKES.ornament("badge")=="" and KEEPSAKES.pinned()=="","display not removed")
	_expect(MetaProgression.get_unlocked_titles()==perks and GameState.turn==turn and GameState.money==cash,"cosmetic granted perks or changed run")
	_expect(KEEPSAKES._store(old),"restore album")
	print("RECORD_PRIZES_OK items=26 locales=5 photos=8 retroactive=1 reload=1")


func _check_eyewear() -> void:
	const MODEL := preload("res://scenes/ui/EveningPortrait.gd")
	var portrait := MODEL.new()
	var other := MODEL.new()
	var selected := KEEPSAKES.outfit()
	var count := 0
	var weeks := [4,100,228]
	for age in weeks.size():
		var week: int = weeks[age]
		for coat in KEEPSAKES.COATS:
			var base: String = PRIZES.CLOTH.get(coat,coat)
			var actor := ImageRegistry.get_player_context_portrait_id(week) if base == "auto" else "player_"+base
			var slot := ["player_unemployed","player_part_time","player_office","player_corporate"].find(actor)
			for rim in KEEPSAKES.FRAMES:
				portrait.show_look(week,coat,rim)
				count += 1
				_expect(portrait.face != null and slot >= 0,"missing portrait for "+actor)
				var mat := portrait.material as ShaderMaterial
				var visible_rim: bool = rim != "none"
				_expect((mat != null and mat.get_shader_parameter("wearing")==true)==visible_rim,"wrong rim visibility "+rim)
				if not mat or not visible_rim or slot < 0: continue
				_expect(portrait.glasses==rim and mat.get_shader_parameter("eyes")==MODEL.EYES[age][slot],"wrong fit "+actor+" "+rim)
				_expect(mat.get_shader_parameter("metal")==(rim in ["silver","gold","copper"]),"wrong rim material "+rim)
				_expect(mat.get_shader_parameter("dye")==MODEL.DYES.get(coat,Vector3.ZERO),"stale clothing pigment")
	other.show_look(100,"claret","copper")
	portrait.show_look(228,"indigo","jade")
	_expect(portrait.material!=other.material and other.finish.get_shader_parameter("metal")==true,"shared preview changed another face")
	portrait.show_look(228,"indigo","none")
	_expect(portrait.finish.get_shader_parameter("wearing")==false and portrait.material!=null,"residual frame or missing dye")
	portrait.show_look(4,"unemployed","none")
	_expect(portrait.material==null and selected==KEEPSAKES.outfit(),"preview changed equipment or original face")
	portrait.free()
	other.free()
	print("EYEWEAR_CHECKED combinations=",count)


func _check_fashion() -> void:
	const MODEL := preload("res://scenes/ui/EveningPortrait.gd")
	const F := KEEPSAKES.F
	var old := MetaProgression.data.duplicate(true)
	reset_life(121)
	MetaProgression.data.discovered_endings = []
	KEEPSAKES._store({})
	var defaults := ["unemployed","part_time","corporate","ink","silver","gold"].filter(KEEPSAKES.available)
	_expect(KEEPSAKES.collection()==Vector2i(defaults.size(),90),"collection totals or free controls")
	_expect(not KEEPSAKES.dress("end_guardian","none") and not KEEPSAKES.dress("auto","none","pin_job_01"),"locked outfit")
	_expect(F.JOBS.size()==DataRegistry.jobs_by_id.size() and F.ENDINGS.size()==DataRegistry.endings_by_id.size(),"catalogue drift")
	_expect(F.for_sale(0,"").is_empty() and F.for_sale(1,"").size()==2 and F.for_sale(1,"daeun").size()==3,"partner shop visibility")
	_expect(not KEEPSAKES.shop(2,"linenBlue",120) and not KEEPSAKES.shop(1,"linenBlue",116),"invalid district or stale receipt")
	_expect(not KEEPSAKES.shop(1,"daeun_sea",120) and not KEEPSAKES.buy("daeun","daeun_sea",120),"partner gate")
	GameState.flags[KEEPSAKES.PURCHASES] = {"linenBlue":{"turn":121,"amount":79000},"mint":{"turn":125,"amount":29000},"kiln":{"turn":121,"amount":1},"bad":false}
	_expect(KEEPSAKES.recover_gifts() and KEEPSAKES.available("linenBlue") and not KEEPSAKES.available("mint") and not KEEPSAKES.available("kiln"),"receipt recovery")
	_expect(KEEPSAKES.expenses(121,124)==79000 and KEEPSAKES.expenses(117,120)==0,"receipt totals")
	GameState.flags.career_decisions={"done":{"week":40,"job":"job_02"},"future":{"week":122,"job":"job_03"}}
	GameState.current_job = DataRegistry.get_job("job_01").duplicate(true)
	GameState.flags.job_started_turn = 121
	KEEPSAKES.collect_jobs(120)
	_expect(KEEPSAKES.available("pin_job_02") and not KEEPSAKES.available("job_01") and not KEEPSAKES.available("job_03"),"career dates")
	KEEPSAKES.collect_jobs(124)
	_expect(KEEPSAKES.dress("job_01","none","pin_job_02"),"mix job and pin")
	reset_life(5)
	MetaProgression.load_meta()
	_expect(KEEPSAKES.lapel()=="pin_job_02" and KEEPSAKES.outfit()[0]=="job_01" and KEEPSAKES.available("linenBlue") and KEEPSAKES.expenses(5,8)==0,"new game ownership or cost")
	_expect(KEEPSAKES.dress("linenBlue","none") and KEEPSAKES.lapel()=="pin_job_02","lost pin")
	_expect(KEEPSAKES.dress("auto","none","noPin") and KEEPSAKES.lapel()=="noPin","remove pin")
	var prior := KEEPSAKES.state().duplicate(true)
	prior.seoul_postcard=true
	prior.personal_bests={"distance":15}
	KEEPSAKES._store(prior)
	for secret in F.SECRET: _expect(not KEEPSAKES.available(secret),"premature secret")
	KEEPSAKES.keep_card("cycle")
	KEEPSAKES.keep_card("mail")
	for key in KEEPSAKES.SUBJECTS: KEEPSAKES.photograph(key,KEEPSAKES.SUBJECTS[key])
	for secret in F.SECRET:
		_expect(KEEPSAKES.available(secret)==(secret not in ["apricot","blueHour"]),"secret gate "+secret)
	var portrait := MODEL.new()
	var seen := {}
	MetaProgression.data.discovered_endings = DataRegistry.endings_by_id.keys()
	for job in F.JOBS:
		_expect(job in DataRegistry.jobs_by_id and not F.name_of("pin_"+job).is_empty(),"invalid pin "+job)
	for id in KEEPSAKES.rack(2)+KEEPSAKES.rack(3)+KEEPSAKES.rack(5):
		var recipe := F.recipe(id)
		_expect(not F.name_of(id).is_empty() and not seen.has(str(recipe)),"missing or repeated recipe "+id)
		seen[str(recipe)] = true
		if id.begins_with("end_"): _expect(KEEPSAKES.available(id),"retroactive ending "+id)
		for week in [4,96,97,192,193,240]:
			portrait.show_look(week,id,"gold","pin_job_03")
			var expected: String = "player_"+F.CUTS[recipe[0]]
			_expect(portrait.face==ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(expected,week)) and portrait.glasses=="gold" and portrait.badge=="job_03","age, frame or pin "+id)
			_expect(portrait.finish.get_shader_parameter("weave")==recipe[2],"wrong fabric "+id)
	portrait.free()
	MetaProgression.data = old
	MetaProgression.save_meta()
	print("FASHION_CHECKED designs=%d ages=3 boundaries=6 jobs=15 pins=15 endings=35" % seen.size())


func _check_portfolio_order() -> void:
	reset_life(180)
	var held := ["sp500", "kospi_3x", "kospi_etf"]
	for asset in held:
		GameState.portfolio[asset] = {"quantity": 2.0, "avg_price": 12500.0, "cost_won": 25000}
	var before := GameState.portfolio.duplicate(true)
	_expect(SaveManager.save_game(7), "could not save the three holdings")
	GameState.portfolio.clear()
	_expect(SaveManager.load_game(7), "could not restore the three holdings")
	_expect(GameState.portfolio.keys() == held, "first holding or sale order changed on reload")
	# A JSON number can return as a float. Compare each value without
	# requiring the integer and floating point representations to match.
	for asset in held:
		var loaded: Dictionary = GameState.portfolio.get(asset, {})
		_expect(loaded.size() == before[asset].size(), "holding fields changed for " + asset)
		for field in before[asset]:
			_expect(loaded.get(field) == before[asset][field], "holding changed for %s %s" % [asset, field])


func _check_saturday() -> void:
	const AFTER := REVIEW.CONSEQUENCES
	reset_life(240)
	var book := {"saturday":{"week":154,"pick":0}, "sat_plan":{"week":163,"pick":0,"road":"mother"},
		"sat_act":{"week":179,"pick":1,"road":"mother"}}
	GameState.flags[AFTER.BOOK] = book
	var original := {"id":"ordinary_life","title":"base"}
	var work := GameState.CAREER_AFTERWORD.read()
	var words := REVIEW._notebook_text(AFTER.FOUR.line("mother_end1"))
	REVIEW.edition(original,work)
	_expect(words not in work.beats, "unfinished Saturday")
	book.sat_return = {"week":219,"pick":1,"road":"mother"}
	_cold_load()
	work = GameState.CAREER_AFTERWORD.read()
	REVIEW.edition(original,work)
	_expect(work.beats.count(words) == 1 and AFTER.FOUR.line("mother_right") in work.titles, "Saturday missing after reload")
	_expect(original.title == "base", "Saturday mutated original ending")

func _check_notebook_names() -> void:
	const A := REVIEW.CONSEQUENCES
	const GIVEN := {"ko":"민준", "en":"Minjun", "ja":"ミンジュン", "zh-CN":"敏俊", "zh-TW":"敏俊"}
	var old := LocaleManager.language
	for lang in GIVEN:
		LocaleManager.set_language(lang)
		reset_life(241)
		for key in ["daeun2End", "rent2End"]:
			GameState.player_name = LocaleManager.DEFAULT_NAME_KO
			var original := A.VISIT.line(key)
			var shown := REVIEW._notebook_text(A.VISIT._ending_echo(key))
			_expect(GIVEN[lang] in shown and shown == REVIEW._notebook_text(original), "default note " + key + lang)
			GameState.player_name = "봄{name}"
			var custom := REVIEW._notebook_text(A.VISIT._ending_echo(key))
			# The Korean dishwashing note names both the person on duty
			# and the person who drew the glass.
			var mentions := 2 if key == "daeun2End" and lang == "ko" else 1
			_expect(custom.count("봄{name}") == mentions and GIVEN[lang] not in custom and "김봄" not in custom, "custom note " + key + lang)
			if mentions == 2:
				_expect("봄{name}" in custom.get_slice("’", 0) and "봄{name}" in custom.get_slice("’", 1), "dishwashing note owner")
		GameState.player_name = LocaleManager.DEFAULT_NAME_KO
		var memory := A.FOUR.line("mother_end1")
		_expect(GIVEN[lang] in REVIEW._notebook_text(memory), "mother's video, default name " + lang)
		GameState.player_name = "준하"
		GameState.flags[A.BOOK] = {
			"saturday":{"week":154,"pick":0}, "sat_plan":{"week":163,"pick":0,"road":"mother"},
			"sat_act":{"week":179,"pick":1,"road":"mother"}, "sat_return":{"week":219,"pick":1,"road":"mother"}}
		_cold_load()
		var work := GameState.CAREER_AFTERWORD.read()
		REVIEW.edition({"id":"ordinary_life","title":"base"}, work)
		var saved := REVIEW._notebook_text(memory)
		_expect("준하" in saved and GIVEN[lang] not in saved and work.beats.count(saved) == 1, "saved video " + lang)
		GameState.player_name = "봄{name}"
		var ride := A.FIFTH.line("ride0")
		_expect("봄" not in ride and GameState.format_event_text(ride).count("봄{name}") == 1, "train dialogue " + lang)
		var task := REVIEW._notebook_text(A.THREAD.line("job_11_end"))
		_expect(task.count("봄{name}") == 1, "work notebook " + lang)
	LocaleManager.set_language("ko")
	var signed := A.VISIT.line("page10End")
	for pair in [["김민준","김민준과 오늘의 김민준이"], ["준하","준하와 오늘의 준하가"], ["한별","한별과 오늘의 한별이"]]:
		GameState.player_name = pair[0]
		# The current line describes two signatures without spelling out
		# the name. Keep old saves with both name tokens covered as well.
		_expect(not signed.is_empty() and "{name}" not in signed and REVIEW._notebook_text(signed) == signed,
			"notebook compares handwriting " + pair[0])
		_expect(pair[1] in REVIEW._notebook_text("다섯 해 전의 {name}과 오늘의 {name}이"), "both signatures " + pair[0])
	GameState.player_name = "준하"
	_expect("준하는 " in REVIEW._notebook_text(A.LATE.line("reliefEnd0")), "Saturday roster")
	_expect(REVIEW._notebook_text(A.VISIT.line("daeunHome")).count("준하") == 2, "Daeun reads aloud")
	LocaleManager.set_language(old)
	reset_life(240)


func _check_photographs() -> void:
	const ALBUM := REVIEW.ALBUM
	reset_life(240)
	var pos := ALBUM.spot("leather","a")
	var solo := ALBUM.key("leather","","a")
	var couple := ALBUM.key("leather","daeun","a")
	var walks := {"48":{"leather_":"a"}, "52":{"leather_daeun":"a"}}
	GameState.flags[ALBUM.CITY.WALKS] = walks
	GameState.flags.daeun_romance_started = true
	_expect(REVIEW._photograph().is_empty(), "walk alone supplied a photo")
	GameState.flags[ALBUM.STORE] = {solo:[48,pos.x,pos.y],couple:[52,pos.x,pos.y]}
	_expect(REVIEW._photograph().get("code") == solo, "earliest photo")
	GameState.flags[ALBUM.STORE].display = couple
	_cold_load()
	var frame := REVIEW._photograph()
	_expect(frame.get("code") == couple, "lost pinned photograph")
	if not frame.is_empty(): _expect(ALBUM.crop(frame.id,frame.pos) != null, "invalid crop")
	GameState.flags.daeun_divorced = true
	_expect(REVIEW._photograph().get("code") == solo, "ex in the notebook")
	GameState.flags[ALBUM.STORE][solo][0] = 244
	_expect(REVIEW._photograph().is_empty(), "future photo")
	GameState.flags[ALBUM.STORE][solo][0] = 48
	GameState.flags[ALBUM.CITY.WALKS].erase("48")
	_expect(REVIEW._photograph().is_empty(), "missing outing")


func _check_final_conversation() -> void:
	const Y5 := preload("res://systems/YearFiveFilm.gd")
	var game: Object = load("res://scenes/MainGame.gd").new()
	var previous := LocaleManager.language
	reset_life(241)
	GameState.flags.y5_far_father_told = true
	GameState.flags.y5_far_signed_petition = true
	GameState.current_job = DataRegistry.get_job("job_03").duplicate(true)
	GameState.current_job.career_contract_start = 235
	_cold_load()
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		var work := GameState.CAREER_AFTERWORD.read()
		var source := {"id":"with_daeun","title":"scene","description":"question\n\nanswer"}
		var shown := REVIEW.edition(source,work)
		var closing: String = game._ending_description_with_year_five(shown)
		_expect(closing == source.description and not source.has("notes_in_book"), "interrupted dialogue "+lang)
		for marker in ["y5_far_father_told","y5_far_signed_petition"]:
			var note := GameState.format_event_text(Y5.ending_coda({marker:true}))
			_expect(work.beats.count(note) == 1 and "{name}" not in note, "missing or repeated note "+lang)
		var notes := REVIEW.contract_notes(source)
		_expect(notes.size() == 1 and work.beats.count(notes[0]) == 1, "contract displaced ending")
		_expect(work.beats.size() == work.titles.size() and work.images.size() == work.beats.size(), "note art")
	LocaleManager.set_language(previous)
	game.free()


func _check_caption_bounds() -> void:
	var game: Object = load("res://scenes/MainGame.gd").new()
	game._load_fonts()
	game._ending_data = {"title":"A conversation"}
	game._ending_finale_beats.append("1\n2\n3\n4\n5\n6\n7")
	var page := VBoxContainer.new()
	page.size = Vector2(1208,620)
	add_child(page)
	game._ending_add_finale_stage(page)
	for i in 5:
		await get_tree().process_frame
	var frame: Control = page.get_child(0)
	var labels := frame.find_children("*","Label",true,false)
	_expect(labels.size() >= 2, "missing title or caption")
	for label in labels:
		_expect(frame.get_global_rect().grow(1).encloses(label.get_global_rect()), "ending caption clipped")
	var shade_top := 1.0
	for layer in frame.find_children("*","ColorRect",true,false):
		if layer.material is ShaderMaterial:
			shade_top = layer.material.get_shader_parameter("caption_top")
	_expect(shade_top > 0.0 and shade_top < 0.69, "shade did not follow long caption")
	page.free()
	game.free()

func _check_ending_replies() -> void:
	const A := REVIEW.CONSEQUENCES
	const P := A.FIFTH
	var old := LocaleManager.language
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		reset_life(241)
		var flags := GameState.flags
		flags.full_story_ending_id = "jiyeon_man"
		flags.jiyeon_stayed_as_selves = true
		var reply := "old message\n" + P.line("oldReply") + "\nrest"
		var saved := {"id":"jiyeon_man","description_if_known":{"jiyeon_stayed_as_selves":reply, "other":reply}}
		for speech in [-1, 1, 0]:
			GameState.event_log.clear()
			if speech >= 0:
				GameState.event_log.append(_applied(P.FOUR.VISITS.SEOUL, 165, speech))
			var display := saved.duplicate(true)
			P.close(display,{})
			var answer := P.line("closeReply" if speech == 0 else "oldReply")
			_expect(display.description_if_known.jiyeon_stayed_as_selves == "old message\n"+answer+"\nrest", "Seoul speech at ending "+lang)
			_expect(display.description_if_known.other == reply, "changed other Jiyeon ending")
		flags.jiyeon_left = true
		var apart := saved.duplicate(true)
		P.close(apart,{})
		_expect(apart == saved, "speech after separation")
		reset_life(241)
		flags = GameState.flags
		flags.full_story_ending_id = "with_daeun"
		flags.daeun_married = true
		flags.arc_daeun_wedding_day_seen = true
		flags.arc_daeun_wedding_night_seen = true
		var original := {"id":"with_daeun","description_if_known":{"daeun_married":"question\n\nanswer"}}
		for road in ["mother","daeun"]:
			for pick in 2:
				var book := {"saturday":{"week":154,"pick":0},"sat_plan":{"week":163,"pick":0,"road":road},
					"sat_act":{"week":P.FOUR.WEEKS[road][0],"pick":1,"road":road},
					"sat_return":{"week":219,"pick":pick,"road":road}}
				var copy := original.duplicate(true)
				P.close(copy,book)
				var expected := P.line(("stove" if road == "mother" else "kitchen")+str(pick))
				_expect(copy.description_if_known.daeun_married == "question\n\n"+expected, "changed marriage question "+road)
				for marker in ["arc_daeun_wedding_day_seen","arc_daeun_wedding_night_seen","daeun_married"]:
					flags[marker] = false
					copy = original.duplicate(true)
					P.close(copy,book)
					_expect(copy == original,"marriage before "+marker)
					flags[marker] = true
				book.sat_return.week = 242
				copy = original.duplicate(true)
				P.close(copy,book)
				_expect(copy == original,"future kitchen")
		reset_life(241)
		flags = GameState.flags
		flags.full_story_ending_id = "late_call"
		flags.sangchul_truth_known = true
		flags.sangchul_leveraged = true
		flags.sangchul_leverage_stopped = true
		var past := {"id":"late_call","description_if_known":{
			"sangchul_network_finally_cut":"released","sangchul_truth_known":"truth"}}
		var missing := past.duplicate(true)
		P.close(missing,{})
		_expect(missing == past, "unrecorded phone call invented")
		for test in [[75,1,false],[146,0,false],[146,1,true],[241,1,false]]:
			GameState.event_log.append(_applied("callback_sangchul_leveraged_cost",test[0],test[1]))
			var seen := past.duplicate(true)
			P.close(seen,{})
			_expect(seen.description_if_known.sangchul_truth_known == ("released" if test[2] else "truth"),
				"last phone call without a petition " + str(test))
			GameState.event_log.pop_back()
		GameState.event_log.append(_applied("callback_sangchul_leveraged_cost",146,1))
		GameState.event_log.append(_applied(P.YEAR.PETITION,229,1))
		flags.y5_far_refused_petition = true
		var family_answer := {P.FAMILY:{"week":229,"pick":0,"at":229,"source":1}}
		var stopped := past.duplicate(true)
		P.close(stopped,family_answer)
		_expect(stopped.description_if_known.sangchul_truth_known == "released\n\n"+P.line("ride0"),
			"family reply lost the last call")
		_expect(not flags.has("sangchul_network_finally_cut"), "invented consultant refusal")
		for blocked in ["father_passed","sangchul_reported"]:
			flags[blocked] = true
			var other := past.duplicate(true)
			P.close(other,{})
			_expect(other == past, "unrelated refusal " + blocked)
			flags.erase(blocked)
		reset_life(241)
		flags = GameState.flags
		flags.full_story_ending_id = "late_call"
		flags.sangchul_used_fully = true
		flags.y5_far_refused_petition = true
		GameState.event_log.append(_applied(P.YEAR.PETITION,229,1))
		var train := {"id":"late_call","description_if_known":{"sangchul_used_fully":"train"}}
		var refused := train.duplicate(true)
		refused.description_if_known.sangchul_network_finally_cut = "refused"
		flags.sangchul_network_finally_cut = true
		var no_call := refused.duplicate(true)
		P.close(no_call,{})
		_expect(no_call.description_if_known == {"sangchul_network_finally_cut":"refused"}, "refusal without petition")
		_expect(flags.sangchul_used_fully and flags.sangchul_network_finally_cut, "keep both decisions")
		flags.erase("sangchul_network_finally_cut")
		for call in 2:
			var book := {P.FAMILY:{"week":229,"pick":call,"at":229,"source":1}}
			var shown := train.duplicate(true)
			P.close(shown,book)
			_expect(shown.description_if_known.sangchul_used_fully == "train\n\n"+P.line("ride"+str(call)),"late call")
			flags.sangchul_network_finally_cut = true
			shown = refused.duplicate(true)
			P.close(shown,book)
			_expect(shown.description_if_known == {"sangchul_network_finally_cut":"refused\n\n"+P.line("ride"+str(call))}, "refusal with petition")
			flags.erase("sangchul_network_finally_cut")
			flags.father_passed = true
			shown = train.duplicate(true)
			P.close(shown,book)
			_expect(shown == train, "late call after death")
			flags.erase("father_passed")
			book[P.FAMILY].source = 2
			P.close(shown,book)
			_expect(shown == train, "other petition in train")
	LocaleManager.set_language(old)
