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
	_check_receipts()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("ROOM_VIEWING_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("ROOM_VIEWING_CHECK_OK offer=1 sign=1 decline=1 ineligible=2 localized=5 receipts=15")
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
	if event.is_empty() or event.get("choices", []).size() != 3:
		_fail("room viewing event missing or not a three-way decision")
		return
	if GameState.choice_available(event, event.choices[2]) or GameState.apply_choice(event, event.choices[2]):
		_fail("a stranger asked for Sangchul's fee")
	var before: float = float(GameState.money)
	GameState.apply_choice(event, event.choices[0])
	GameState.flags["arc_sangchul_met_seen"] = true
	if FILM.room_offer() or not FILM.room_echo().is_empty():
		_fail("an old lease acquired an offer retroactively")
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
	var event: Dictionary = DataRegistry.find_event(FILM.ROOM_VIEWING)
	GameState.flags["arc_sangchul_met_seen"] = true
	for index in [0, 2]:
		if GameState.apply_choice(event, event.choices[index]) or GameState.money != 7_000_000.0 or GameState.housing != "gosiwon":
			_fail("an unaffordable option charged cash or issued keys")
	poor.free()
	var moved: Object = _fresh_full_run(9_000_000.0)
	GameState.upgrade_housing()
	GameState.money = 9_000_000.0
	if _first_offer_week(moved) >= 0:
		_fail("the offer opened after Minjun had already moved")
	moved.free()


func _check_receipts() -> void:
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		for index in [0, 1, 2]:
			var game: Object = _fresh_full_run(8_000_000.0)
			LocaleManager.language = lang
			DataRegistry.reload()
			GameState.turn = 33
			GameState.flags["arc_sangchul_met_seen"] = true
			var event: Dictionary = DataRegistry.find_event(FILM.ROOM_VIEWING)
			var tag := "%s/%s " % [lang, index]
			var key := "arc_sangchul_met_seen"
			if event.get("portrait_if_known", {}).get(key) != "sangchul_normal" or str(event.get("description_if_known", {}).get(key, "")).split("\n\n").size() != 8:
				_fail(tag + "missing broker description or portrait")
			var choice: Dictionary = event.choices[index]
			var result := FILM.room_result(index, choice.result_text, FILM.room_offer())
			var assets := int(GameState.get_total_asset_value())
			if not GameState.apply_choice(event, choice):
				_fail(tag + "rejected at the cash threshold")
			var row := FILM.room_receipt()
			var fee := 340_000 if index == 2 else 0
			var deposit := 0 if index == 1 else 5_000_000
			if GameState.money != 8_000_000 - deposit - fee or int(GameState.get_total_asset_value()) != assets - fee:
				_fail(tag + "wrong cash or equity")
			if int(row.get("lease_cash", 0)) != -deposit or int(row.get("choice_cash", 0)) != -deposit - fee or int(row.get("room_fee", -1)) != (-1 if index == 1 else fee):
				_fail(tag + "ledger mixed fee and deposit")
			# Only the brokerage fee is spent. The deposit moves to the lease line.
			var cash: Dictionary = game._month_cash_causes({
				"baseline_turn": 33, "closing_turn": 36, "complete_month": true,
				"routine_cash": 0, "monthly_income": 0, "housing_expense": 0,
				"loan_interest": 0, "other_cash": -deposit - fee, "deposit_change": deposit,
			})
			if int(cash.get(FILM.line("lease_transfer"), 0)) != -deposit or int(cash.get(choice.text, 0)) != -fee:
				_fail(tag + "monthly cash lines lost or double-counted the fee")
			if not FILM.room_offer() or row.get("result") != GameState.format_event_text(result):
				_fail(tag + "wrong receipt prose")
			if GameState.apply_choice(event, choice) or GameState.money != 8_000_000 - deposit - fee:
				_fail(tag + "duplicate settlement")
			GameState.turn += 1
			if index == 1:
				if GameState.housing != "gosiwon" or not FILM.room_echo().is_empty():
					_fail(tag + "decline acquired a lease")
			else:
				var expected := FILM.line("room_paid_echo" if index == 2 else "room_waived_echo")
				var departure := preload("res://systems/YearOneReadings.gd").with_departure("arc_goshiwon_goodbye", "A\n\nB")
				if GameState.housing != "oneroom" or departure.count(expected) != 1:
					_fail(tag + "wrong moving day")
			game.free()
	LocaleManager.language = "ko"
	DataRegistry.reload()


func _fail(message: String) -> void:
	_failures.append(message)
