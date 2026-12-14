extends "res://tools/R3PropertyFinanceCheck.gd"

const CAREER := preload("res://systems/CareerContract.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const SALARY := 2_800_000


func _employee(source: String, index: int) -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.current_job = {"id": "office", "effective_salary": SALARY, "base_salary": SALARY}
	GameState.flags["has_job"] = true
	GameState.monthly_income = SALARY
	GameState.turn = 180
	var event: Dictionary = DataRegistry.find_event(source)
	_expect(GameState.apply_choice(event, event.choices[index]), "source choice refused")
	GameState.turn = 207


func _choose(stage: String, index: int) -> void:
	var id: String = CAREER.STORY.data[stage]
	_expect(GameState.chapter5_finale_next_event_for_turn() == id, stage + " not scheduled")
	var event: Dictionary = DataRegistry.find_event(id)
	_expect(not event.is_empty(), "missing " + id)
	if event.is_empty():
		return
	_expect(GameState.chapter5_finale_choice_available(id, index), "choice unavailable " + id)
	_expect(GameState.apply_choice(event, event.choices[index]), "choice did not apply " + id)
	_expect(GameState.record_chapter5_finale_choice(id, index).get("ok") == true, "receipt missing " + id)
	_expect(not GameState.apply_choice(event, event.choices[index]), "duplicate choice " + id)


func _ready() -> void:
	AudioManager.sfx_enabled = false
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		for stage in CAREER.STAGES:
			var file := "arc_midgame" if stage == "offer" else "arc_pre_ending"
			var folder := "events" if lang == "ko" else "events_" + str(lang)
			var translated: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/%s/%s.json" % [folder, file]))
			var id: String = CAREER.STORY.data[stage]
			var live: Dictionary = DataRegistry.find_event(id)
			if stage == "countdown":
				_expect(live.get("background") == "seoul_subway_platform_bench_w161", "last evening must begin on the platform")
				_expect(live.choices[0].get("result_background") == "office_night", "lost the return to work")
				_expect(live.choices[1].get("result_background") == "gukbap_restaurant_night", "lost supper with Hyunsu")
				_expect(live.choices[2].get("result_paragraph_backgrounds") == ["subway", "current_housing"]
					and live.choices[2].result_text.split("\n\n").size() == 2, "last train must end at the player's home")
			var found := false
			for row in translated:
				if row.id == id:
					found = true
					_expect(live.description == row.description, str(lang) + " description " + id)
					for choice in range(3):
						_expect(live.choices[choice].text == row.choices[choice].text and live.choices[choice].result_text == row.choices[choice].result_text, str(lang) + " choice/result " + id)
					break
			_expect(found, str(lang) + " missing row " + id)
	LocaleManager.set_language("ko")
	_employee("amb_headhunter_00", 1)
	GameState.flags["headhunted"] = true
	_expect(GameState.chapter5_finale_next_event_for_turn().is_empty(), "declined headhunter became an offer")
	_employee("amb_headhunter_00", 0)
	_expect(GameState.chapter5_finale_next_event_for_turn() == CAREER.STORY.data.offer, "headhunter appointment lost")
	GameState.flags["startup_founded"] = true
	GameState.flags["startup_growing"] = true
	_expect(GameState.chapter5_finale_next_event_for_turn().is_empty(), "founder's active company ignored")
	_employee("orthodox_promotion_mirror", 1)
	GameState.leave_current_job(true)
	_expect(GameState.chapter5_finale_next_event_for_turn().is_empty(), "unemployed received an appointment")
	_employee("orthodox_promotion_mirror", 0)
	_choose("offer", 1)
	var offer: Dictionary = GameState.serialize().duplicate(true)
	for index in range(3):
		GameState.load_from_dict(offer.duplicate(true))
		GameState.turn = 235
		_cold_load()
		var before: float = GameState.money
		_choose("execution", index)
		_cold_load()
		var expected := [SALARY + CAREER.ALLOWANCE, SALARY, 0]
		_expect(GameState.monthly_income == expected[index] and GameState.money == before, "wrong pay or up-front fee")
		_expect(GameState.current_job.is_empty() == (index == 2), "wrong employer after decision")
		print("CAREER_W235 choice=%s salary=%s cash_delta=%s" % [index, GameState.monthly_income, GameState.money - before])
		GameState.turn = 240
		if index != 0:
			_expect(GameState.chapter5_finale_next_event_for_turn() != CAREER.STORY.data.countdown, "unappointed countdown")
			continue
		var appointment: Dictionary = GameState.serialize().duplicate(true)
		var game: Object = load("res://scenes/MainGame.gd").new()
		for evening in range(3):
			GameState.load_from_dict(appointment.duplicate(true))
			_choose("countdown", evening)
			_cold_load()
			_expect(CAREER.ending_key("ordinary_life", GameState.career_contract_receipts) == CAREER.ENDING_KEYS[evening], "ending lost last evening")
			_expect(CAREER.ending_key("gangnam_dream", GameState.career_contract_receipts).is_empty(), "success ending rewritten")
			for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
				LocaleManager.set_language(lang)
				for id in ["stable_success", "ordinary_life"]:
					var ending: Dictionary = EndingSystem.get_ending(id)
					var rendered: String = game._ending_description_with_year_five(ending)
					for variant in range(CAREER.ENDING_KEYS.size()):
						var paragraph: String = ending.get("description_if_known", {}).get(CAREER.ENDING_KEYS[variant], "")
						_expect(not paragraph.is_empty() and rendered.count(paragraph) == int(variant == evening), "%s/%s evening %d" % [lang, id, evening])
			LocaleManager.set_language("ko")
		game.free()
		GameState.leave_current_job(true)
		_expect(GameState.money == before - CAREER.EARLY_EXIT_FEE and GameState.monthly_income == 0, "early exit did not settle the contract")
		_cold_load()
		_expect(not GameState.leave_current_job(true) and GameState.money == before - CAREER.EARLY_EXIT_FEE, "double training fee")
		GameState.load_from_dict(appointment.duplicate(true))
		GameState.turn = 235 + CAREER.TERM_WEEKS
		GameState.leave_current_job(true)
		_expect(GameState.money == before, "fee at maturity")
	_setup(3_000_000_000)
	_expect(not CAREER.owns(GameState.chapter5_finale_next_event_for_turn()), "career claimed R3 filing")
	await _release_audio_for_exit()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("CAREER_CONTRACT_OK admission appointment/refusal/resignation company/soup/home restore early_exit maturity R3")
	get_tree().quit(0 if _failures.is_empty() else 1)
