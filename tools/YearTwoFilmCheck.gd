extends Node
## 2년차 영화 편성: 1년차·2년차에 실제로 읽은 장면과 선택만 다음 장면을 여는지 확인한다.

const MainGameScript = preload("res://scenes/MainGame.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const Y2 := preload("res://systems/YearTwoFilm.gd")

var _failures: Array[String] = []


func _ready() -> void:
	_check_sangchul_line()
	_check_cost_by_choice()
	_check_no_door_line()
	_check_jiyeon_door()
	_check_legacy_phone_exchange()
	_check_hospital()
	_check_localized()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("YEAR_TWO_FILM_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("YEAR_TWO_FILM_CHECK_OK sangchul=3 cost=3 none=1 jiyeon=4 hospital=4 localized=32 legacy_phone=2")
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
	var actual := Y2.scheduled(week, father_passed)
	if actual != expected:
		_fail("%s: W%d expected %s, got %s" % [label, week, expected, actual])


func _check_sangchul_line() -> void:
	_fresh()
	_expect(54, "", "no Y1 door")
	_receipt(45, Y2.Y1_SANGCHUL_DOOR, 1)
	_expect(53, "", "outside source window")
	_expect(54, Y2.SOURCE_REVIEW, "Y1 Sangchul door opens the source review")
	var game: Object = MainGameScript.new()
	GameState.turn = 54
	if game._next_arc_id(54, true) != Y2.SOURCE_REVIEW:
		_fail("MainGame did not route W54 to the source review (got %s)" % game._next_arc_id(54, true))
	game.free()
	_receipt(54, Y2.SOURCE_REVIEW, 0)
	_expect(55, "", "source review closes after reading")
	_expect(78, Y2.SANGCHUL_DOOR, "source review opens the second Sangchul door")
	_fresh()
	_receipt(54, Y2.SOURCE_REVIEW, 2)
	_expect(78, "", "declining undocumented terms keeps the next door closed")


func _check_cost_by_choice() -> void:
	var event: Dictionary = DataRegistry.find_event(Y2.SANGCHUL_DOOR)
	for pair in [[0, Y2.COST_EXPLANATION], [1, Y2.COST], [2, Y2.COST_CANCEL]]:
		_fresh()
		event = DataRegistry.find_event(Y2.SANGCHUL_DOOR)
		GameState.apply_choice(event, event.choices[int(pair[0])])
		_receipt(78, Y2.SANGCHUL_DOOR, int(pair[0]))
		_expect(83, str(pair[1]), "M20 choice %d" % int(pair[0]))
		_receipt(83, str(pair[1]))
		_expect(84, "", "cost closes after reading")


func _check_no_door_line() -> void:
	_fresh()
	_receipt(45, Y2.Y1_NO_DOOR, 2)
	_expect(78, Y2.DOOR_NONE, "Y1 missed doors return in M20")
	_receipt(78, Y2.DOOR_NONE)
	_expect(79, "", "missed-door scene closes")


func _check_jiyeon_door() -> void:
	_fresh()
	_receipt(40, Y2.Y1_JIYEON_TABLE, 1)
	_expect(78, "", "declined Friday table does not open Jiyeon's door")
	_fresh()
	_receipt(40, Y2.Y1_JIYEON_TABLE, 0)
	_receipt(45, Y2.Y1_NO_DOOR, 2)
	_expect(78, Y2.JIYEON_DOOR, "Friday table opens Jiyeon's M20 door before the missed door")
	var event: Dictionary = DataRegistry.find_event(Y2.JIYEON_DOOR)
	GameState.apply_choice(event, event.choices[2])
	_receipt(78, Y2.JIYEON_DOOR, 2)
	_expect(79, "", "one M20 door per run")
	if not bool(GameState.flags.get("arc_y2_jiyeon_door_seen", false)):
		_fail("Jiyeon door choice did not leave its memory for M22")
	var offer: Dictionary = DataRegistry.find_event("arc_jiyeon_03_offer")
	var known: Dictionary = offer.get("description_if_known", {})
	if str(known.keys()[0]) != "arc_y2_jiyeon_door_seen":
		_fail("M22 coffee scene does not read the briefing memory first")
	_fresh()
	_receipt(40, Y2.Y1_JIYEON_TABLE, 0)
	_receipt(45, Y2.Y1_SANGCHUL_DOOR, 1)
	_receipt(54, Y2.SOURCE_REVIEW, 0)
	_expect(78, Y2.SANGCHUL_DOOR, "Sangchul line keeps M20 priority")


func _check_legacy_phone_exchange() -> void:
	const Choices := preload("res://systems/YearTwoChoices.gd")
	_fresh()
	GameState.turn = 85
	# The old first invitation included the exchange but wrote no phone flag.
	_receipt(39, Choices.FILM.JIYEON)
	var event: Dictionary = DataRegistry.find_event(Choices.OFFER)
	var original: String = event.choices[2].result_text
	if Choices.result(Choices.OFFER, 2, original) != original.rsplit("\n\n", true, 1)[0]:
		_fail("old invitation receipt did not preserve the earlier phone exchange")
	# An already-completed result without the new field must reopen as shown.
	GameState.event_log.append({"turn": 85, "event_id": Choices.OFFER, "choice_index": 2})
	if Choices.result(Choices.OFFER, 2, original) != original:
		_fail("old completed offer was rewritten on resume")


func _check_hospital() -> void:
	_fresh()
	_expect(91, "", "no hospital stay read")
	_receipt(89, Y2.FATHER_HOSPITAL, 0)
	_expect(91, "", "first-train visit at W89 needs no weekend door")
	_fresh()
	_receipt(89, Y2.FATHER_HOSPITAL, 1)
	_expect(91, Y2.HOSPITAL, "hospital weekend after the W89 promise")
	_expect(91, "", "father passed", true)
	var event: Dictionary = DataRegistry.find_event(Y2.HOSPITAL)
	GameState.apply_choice(event, event.choices[0])
	if not bool(GameState.flags.get("y2_hospital_weekend_visited", false)):
		_fail("Saturday visit did not leave its memory for W96")
	var visit: Dictionary = DataRegistry.find_event("arc_father_04_visit")
	if not (visit.get("description_if_known", {}) as Dictionary).has("y2_hospital_weekend_visited"):
		_fail("W96 visit does not read the Saturday visit")


func _check_localized() -> void:
	var ids := [Y2.SOURCE_REVIEW, Y2.SANGCHUL_DOOR, Y2.JIYEON_DOOR, Y2.DOOR_NONE, Y2.COST, Y2.COST_EXPLANATION, Y2.COST_CANCEL, Y2.HOSPITAL]
	LocaleManager.language = "ko"
	DataRegistry.reload()
	var korean := {}
	for id in ids:
		korean[id] = str(DataRegistry.find_event(id).get("title", ""))
		if korean[id].is_empty():
			_fail("%s missing in Korean" % id)
	for lang in ["en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		for id in ids:
			var title := str(DataRegistry.find_event(id).get("title", ""))
			if title.is_empty() or title == korean[id]:
				_fail("%s not localized in %s" % [id, lang])
	LocaleManager.language = "ko"
	DataRegistry.reload()


func _fail(message: String) -> void:
	_failures.append(message)
