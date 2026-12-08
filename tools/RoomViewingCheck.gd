extends Node
## 첫해 원룸 자격 뒤 ‘방 보러 가는 토요일’이 열리고, 서명한 선택만 이사를 일으키는지 확인한다.

const MainGameScript = preload("res://scenes/MainGame.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const FILM := preload("res://systems/YearOneFilm.gd")

var _failures: Array[String] = []


func _ready() -> void:
	_check_offer_and_sign()
	_check_decline()
	_check_ineligible()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("ROOM_VIEWING_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("ROOM_VIEWING_CHECK_OK offer=1 sign=1 decline=1 ineligible=2 localized=5")
	get_tree().quit(0)


func _fresh_full_run(cash: float) -> Object:
	LocaleManager.language = "ko"
	DataRegistry.reload()
	GameState.start_new_game()
	if not FLOW.initialize_fresh_run():
		_fail("full story run could not start")
	GameState.money = cash
	return MainGameScript.new()


func _first_offer_week(game: Object) -> int:
	for week in range(25, 44):
		GameState.turn = week
		if game._next_arc_id(week, true) == FILM.ROOM_VIEWING:
			return week
	return -1


func _check_offer_and_sign() -> void:
	var game: Object = _fresh_full_run(9_000_000.0)
	var week: int = _first_offer_week(game)
	if week < 0:
		_fail("an eligible gosiwon run never reached the room viewing between W25 and W43")
		return
	var event: Dictionary = DataRegistry.find_event(FILM.ROOM_VIEWING)
	if event.is_empty() or event.get("choices", []).size() != 2:
		_fail("room viewing event missing or not a two-way decision")
		return
	var before: float = float(GameState.money)
	GameState.apply_choice(event, event.choices[0])
	if GameState.housing != "oneroom":
		_fail("signing did not move Minjun into the one-room studio")
	if not is_equal_approx(before - GameState.money, 5_000_000.0):
		_fail("signing did not charge exactly the 5,000,000 won deposit difference")
	if not GameState.flags.get("arc_y1_room_viewing_seen", false):
		_fail("signing did not close the offer")
	GameState.turn = week + 1
	if game._next_arc_id(week + 1, true) != "arc_goshiwon_goodbye":
		_fail("the existing departure scene did not follow the signed move")
	for lang in ["en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		var localized: Dictionary = DataRegistry.find_event(FILM.ROOM_VIEWING)
		if str(localized.get("title", "")) == str(event.get("title", "")):
			_fail("%s title was not localized" % lang)
	LocaleManager.language = "ko"
	DataRegistry.reload()
	game.free()


func _check_decline() -> void:
	var game: Object = _fresh_full_run(9_000_000.0)
	var week: int = _first_offer_week(game)
	var event: Dictionary = DataRegistry.find_event(FILM.ROOM_VIEWING)
	var before: float = float(GameState.money)
	GameState.apply_choice(event, event.choices[1])
	if GameState.housing != "gosiwon" or not is_equal_approx(before, GameState.money):
		_fail("declining moved Minjun or spent money")
	GameState.turn = week + 1
	if game._next_arc_id(week + 1, true) == FILM.ROOM_VIEWING:
		_fail("the declined offer reopened the next week")
	game.free()


func _check_ineligible() -> void:
	var poor: Object = _fresh_full_run(7_000_000.0)
	if _first_offer_week(poor) >= 0:
		_fail("the offer opened below the 8,000,000 won one-room requirement")
	poor.free()
	var moved: Object = _fresh_full_run(9_000_000.0)
	GameState.upgrade_housing()
	GameState.money = 9_000_000.0
	if _first_offer_week(moved) >= 0:
		_fail("the offer opened after Minjun had already moved")
	moved.free()


func _fail(message: String) -> void:
	_failures.append(message)
