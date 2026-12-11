extends Node
## 3년차 영화 편성: W132 대면에서 실제로 고른 선택만 M34 대가 장면 하나를 여는지 확인한다.

const MainGameScript = preload("res://scenes/MainGame.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const Y3 := preload("res://systems/YearThreeFilm.gd")

var _failures: Array[String] = []


func _ready() -> void:
	_check_reckoning_choices()
	_check_silence_and_stairwell()
	_check_no_confrontation()
	_check_once()
	_check_main_game_route()
	_check_truth_listener()
	_check_localized()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("YEAR_THREE_FILM_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("YEAR_THREE_FILM_CHECK_OK reckoning=4 silence=1 stairwell=1 none=1 once=1 route=1 truth=4 localized=40")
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
	var actual := Y3.scheduled(week, father_passed)
	if actual != expected:
		_fail("%s: W%d expected %s, got %s" % [label, week, expected, actual])


func _check_reckoning_choices() -> void:
	for index in range(Y3.RECKONING_COSTS.size()):
		_fresh()
		_receipt(132, Y3.STAIRWELL, 1)
		_receipt(132, Y3.RECKONING, index)
		_expect(132, "", "confrontation week itself")
		_expect(133, str(Y3.RECKONING_COSTS[index]), "reckoning choice %d" % index)
		_expect(137, Y3.TRUTH_NONE, "M35 listener, not another cost")


func _check_silence_and_stairwell() -> void:
	_fresh()
	_receipt(132, Y3.BURIED_SILENCE, 0)
	_expect(133, Y3.COST_BURIED, "buried silence")
	_fresh()
	_receipt(132, Y3.STAIRWELL, 0)
	_expect(134, Y3.COST_DISTANCED, "stairwell exit")


func _check_no_confrontation() -> void:
	_fresh()
	_expect(133, "", "no confrontation read")


func _check_once() -> void:
	_fresh()
	_receipt(132, Y3.RECKONING, 1)
	_receipt(133, Y3.COST_FORGIVEN)
	_expect(134, "", "one cost scene per run")


func _check_main_game_route() -> void:
	_fresh()
	_receipt(132, Y3.RECKONING, 3)
	var game: Object = MainGameScript.new()
	GameState.turn = 133
	var routed: String = game._next_arc_id(133, false)
	if routed != Y3.COST_REPAID:
		_fail("MainGame did not route W133 to the repaid cost (got %s)" % routed)
	game.free()


func _check_food_memory_clauses() -> void:
	const MEMORIES := preload("res://systems/YearThreeChoices.gd")
	for id in MEMORIES.FOOD_MEMORIES:
		var event: Dictionary = DataRegistry.find_event(id)
		var source: String = event.get("description_if_known", {}).get("daeun_hometown_visited", "") if id == MEMORIES.WEDDING_NIGHT else event.get("description", "")
		var clause: String = MEMORIES.WORDS.data.daeun_home_memories[LocaleManager.language][id].clause
		if clause.is_empty() or source.count(clause) != 1:
			_fail("%s: update %s food-memory clause to match the authored prose" % [LocaleManager.language, id])


func _check_localized() -> void:
	LocaleManager.language = "ko"
	DataRegistry.reload()
	_check_food_memory_clauses()
	var korean := {}
	for id in Y3.ALL_COSTS + [Y3.TRUTH_FATHER, Y3.TRUTH_NONE]:
		var event: Dictionary = DataRegistry.find_event(id)
		korean[id] = str(event.get("title", ""))
		if korean[id].is_empty() or event.get("choices", []).is_empty():
			_fail("%s missing in Korean" % id)
	for lang in ["en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		_check_food_memory_clauses()
		for id in Y3.ALL_COSTS + [Y3.TRUTH_FATHER, Y3.TRUTH_NONE]:
			var title := str(DataRegistry.find_event(id).get("title", ""))
			if title.is_empty() or title == korean[id]:
				_fail("%s not localized in %s" % [id, lang])
	LocaleManager.language = "ko"
	DataRegistry.reload()


func _check_truth_listener() -> void:
	_fresh()
	_expect(137, "", "no confrontation, no listener scene")
	_receipt(132, Y3.RECKONING, 0)
	_receipt(133, Y3.COST_REPORTED)
	_receipt(134, Y3.NEWS, 1)
	_expect(137, Y3.TRUTH_FATHER, "called Father after the news")
	_expect(137, Y3.TRUTH_NONE, "Father passed", true)
	_receipt(137, Y3.TRUTH_FATHER, 2)
	_expect(138, "", "listener scene once")
	_fresh()
	_receipt(132, Y3.STAIRWELL, 0)
	_receipt(134, Y3.NEWS, 0)
	_expect(138, Y3.TRUTH_NONE, "closed the article")


func _fail(message: String) -> void:
	_failures.append(message)
