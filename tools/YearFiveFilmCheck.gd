extends Node
## 5년차 영화 편성(목표에서 먼 판): 실제로 남은 사람만 M53 국밥집·M55 병실에 앉는지 확인한다.

const MainGameScript = preload("res://scenes/MainGame.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const Y5 := preload("res://systems/YearFiveFilm.gd")
const FATHER_CALL := "arc_pre_ending_father_call"
const CALL_KEYS := ["y5_far_father_told", "y5_far_father_unspoken", "y5_far_father_shown"]
const TRAY_KEYS := ["y5_far_hyunsu_told", "y5_far_hyunsu_front"]

var _failures: Array[String] = []


func _ready() -> void:
	_check_hyunsu()
	_check_father()
	_check_petition()
	_check_near_goal_excluded()
	_check_main_game_route()
	_check_father_call_route()
	_check_readers()
	_check_ending_coda()
	_check_localized()
	_check_sinchon_walk()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("YEAR_FIVE_FILM_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("YEAR_FIVE_FILM_CHECK_OK hyunsu=4 father=4 petition=5 near_goal=1 route=2 readers=5 coda=5 localized=15 walk_endings=20")
	get_tree().quit(0)


func _fresh() -> void:
	LocaleManager.language = "ko"
	DataRegistry.reload()
	GameState.start_new_game()
	if not FLOW.initialize_fresh_run():
		_fail("full story run could not start")


func _receipt(week: int, event_id: String, choice_index: int = 0) -> void:
	var state: Dictionary = GameState.flags[FLOW.STATE_KEY]
	var reads: Dictionary = state.get("read_receipts", {})
	var rows: Array = reads.get(str(week), [])
	rows.append({"event_id": event_id, "choice_index": choice_index})
	reads[str(week)] = rows
	state["read_receipts"] = reads
	GameState.flags[FLOW.STATE_KEY] = state


func _expect(week: int, expected: String, label: String, father_passed := false) -> void:
	var actual := Y5.scheduled(week, father_passed)
	if actual != expected:
		_fail("%s: W%d expected %s, got %s" % [label, week, expected, actual])


func _check_hyunsu() -> void:
	_fresh()
	GameState.flags["hyunsu_year5_call_seen"] = true
	_expect(209, "", "no reunion and no pass: never sat at the gukbap table")
	GameState.flags["hyunsu_reconnected"] = true
	_expect(208, "", "before M53")
	_expect(209, "", "no booking")
	GameState.flags["later_outings"] = {"soup": {"stage": 2}}
	_expect(209, Y5.GUKBAP, "reunited Hyunsu after the W200 call")
	_receipt(209, Y5.GUKBAP, 0)
	_expect(210, "", "gukbap scene once")
	_fresh()
	GameState.flags["hyunsu_passed"] = true
	_expect(211, "", "passed Hyunsu without the W200 call")
	GameState.flags["hyunsu_year5_call_seen"] = true
	_expect(211, "", "no booking")
	GameState.flags["later_outings"] = {"soup": {"stage": 2}}
	_expect(211, Y5.GUKBAP, "passed Hyunsu after the W200 call")


func _check_father() -> void:
	_fresh()
	_expect(217, "", "father never hospitalized")
	GameState.flags["father_crisis_stabilized"] = true
	_expect(217, "", "no booking")
	GameState.flags["later_outings"] = {"ward": {"stage": 2}}
	_expect(217, Y5.TRAY, "father still in the Changwon ward")
	_expect(217, "", "father passed", true)
	_receipt(217, Y5.TRAY, 1)
	_expect(218, "", "ward scene once")


func _check_petition() -> void:
	_fresh()
	GameState.flags["arc_sangchul_year3_seen"] = true
	GameState.flags["cleared_father_debt_from_sangchul"] = true
	_expect(229, "", "no M34 cost scene read")
	_receipt(133, Y5.Y3.COST_REPAID)
	_expect(228, "", "before M58")
	_expect(229, Y5.PETITION, "repaid branch after the M34 cost scene")
	GameState.flags["arc_jiyeon_verdict_seen"] = true
	_expect(229, "", "Jiyeon's verdict already owns this stretch")
	GameState.flags.erase("arc_jiyeon_verdict_seen")
	GameState.flags["sangchul_reported"] = true
	_expect(229, "", "reported branch never sits with Sangchul again")
	GameState.flags.erase("sangchul_reported")
	_receipt(229, Y5.PETITION, 1)
	_expect(230, "", "petition scene once")


func _check_near_goal_excluded() -> void:
	_fresh()
	GameState.flags["hyunsu_year5_call_seen"] = true
	GameState.flags["hyunsu_reconnected"] = true
	GameState.money = Y5.FAR_FROM_GOAL_WON + 1.0
	_expect(209, "", "near-goal runs keep the existing W211 general finale")


func _check_main_game_route() -> void:
	_fresh()
	GameState.flags["hyunsu_year5_call_seen"] = true
	GameState.flags["hyunsu_reconnected"] = true
	GameState.flags["later_outings"] = {"soup": {"stage": 2}}
	var game: Object = MainGameScript.new()
	GameState.turn = 209
	var routed: String = game._next_arc_id(209, false)
	if routed != Y5.GUKBAP:
		_fail("MainGame did not route W209 to the gukbap scene (got %s)" % routed)
	game.free()


func _check_father_call_route() -> void:
	# 화해 플래그가 없어도 M55 병실 선택을 한 판은 W235 통화가 그 선택을 읽는다.
	for flag in Y5.TRAY_FLAGS:
		if not Y5.tray_choice_made({flag: true}):
			_fail("%s does not count as an M55 ward choice" % flag)
	if Y5.tray_choice_made({}):
		_fail("an empty run counts as an M55 ward choice")
	var source := FileAccess.get_file_as_string("res://scenes/MainGame.gd")
	var gate := source.find("YEAR_FIVE_FILM.tray_choice_made(f)")
	var call := source.find("return \"%s\"" % FATHER_CALL)
	if gate < 0 or call < gate or call - gate > 400:
		_fail("W235 father call is not gated by the M55 ward choice")
	if source.find("_fmt(_ending_description_with_year_five(_ending_data))") < 0:
		_fail("the ending page does not read the M55 ward choice")


func _check_readers() -> void:
	# 결정 선택의 플래그는 다음 장면이 실제로 읽는다: M53 → M55 첫 장, M55 → W235 아버지 통화.
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		var tray: Dictionary = DataRegistry.find_event(Y5.TRAY).get("description_if_known", {})
		var call: Dictionary = DataRegistry.find_event(FATHER_CALL).get("description_if_known", {})
		for key in TRAY_KEYS:
			if str(tray.get(key, "")).is_empty():
				_fail("%s: M55 does not read %s" % [lang, key])
		for key in CALL_KEYS:
			if str(call.get(key, "")).is_empty():
				_fail("%s: W235 call does not read %s" % [lang, key])
	LocaleManager.language = "ko"
	DataRegistry.reload()


func _check_ending_coda() -> void:
	# 결말은 M55 선택을 마지막 문단 바로 앞 한 줄로 읽는다. 병실을 거치지 않은 판은 그대로다.
	var prose := "first\n\nmiddle\n\nlast line"
	if Y5.with_ending_coda(prose, {}) != prose:
		_fail("ending changed without an M55 ward choice")
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		for flag in Y5.TRAY_FLAGS:
			var coda := Y5.ending_coda({flag: true})
			var shown := Y5.with_ending_coda(prose, {flag: true})
			if coda.is_empty() or shown != "first\n\nmiddle\n\n" + coda + "\n\nlast line":
				_fail("%s: ending coda for %s is not placed before the last paragraph" % [lang, flag])
	var both := Y5.with_ending_coda(prose, {"y5_far_father_told": true, "y5_far_refused_petition": true})
	if both.count("\n\n") != 4:
		_fail("ward and petition codas do not both precede the last paragraph")
	LocaleManager.language = "ko"


func _check_localized() -> void:
	LocaleManager.language = "ko"
	DataRegistry.reload()
	var korean := {}
	for id in Y5.ALL:
		var event: Dictionary = DataRegistry.find_event(id)
		korean[id] = str(event.get("title", ""))
		if korean[id].is_empty() or event.get("choices", []).size() != 3:
			_fail("%s missing in Korean" % id)
	for lang in ["en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		for id in Y5.ALL:
			var event: Dictionary = DataRegistry.find_event(id)
			var title := str(event.get("title", ""))
			if title.is_empty() or title == korean[id]:
				_fail("%s not localized in %s" % [id, lang])
			if str(event.get("description_if_known", {}).get(_first_key(id), "")).is_empty():
				_fail("%s variant missing in %s" % [id, lang])
	LocaleManager.language = "ko"
	DataRegistry.reload()


func _check_sinchon_walk() -> void:
	_fresh()
	for language in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = language
		GameState.flags.erase("sinchon_walk")
		if Y5.walk_beat(53).get("options", []).size() != 2 or not Y5.walk_beat(55).is_empty() or not Y5.walk_beat(58).is_empty():
			_fail("late save invented an earlier trip in " + language)
		var endings: Array[String] = []
		for route in 2:
			GameState.flags["sinchon_walk"] = {"route": route}
			var next := Y5.walk_beat(55)
			if not Y5.walk_beat(53).is_empty() or next.get("options", []).size() != 2:
				_fail("return visit did not use the first choice")
			for memory in 2:
				GameState.flags["sinchon_walk"]["memory"] = memory
				var ending := Y5.walk_beat(58)
				var body := str(ending.get("text", ""))
				if body.is_empty() or body in endings:
					_fail("missing distinct walk ending in " + language)
				endings.append(body)
				GameState.flags["sinchon_walk"]["finished"] = true
				if not Y5.walk_beat(58).is_empty():
					_fail("completed trip reopened")
				GameState.flags["sinchon_walk"].erase("finished")
	LocaleManager.language = "ko"


func _first_key(id: String) -> String:
	if id == Y5.GUKBAP:
		return "hyunsu_passed"
	if id == Y5.PETITION:
		return Y5.PETITION_SOURCES[0]
	return TRAY_KEYS[0]


func _fail(message: String) -> void:
	_failures.append(message)
