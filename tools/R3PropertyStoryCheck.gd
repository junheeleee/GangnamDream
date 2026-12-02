extends "res://tools/R3PropertyFinanceCheck.gd"
## Exercise the published events through the real transaction boundary.
func _ready() -> void:
	AudioManager.sfx_enabled = false
	var ids: Dictionary = GameState.R3_STORY.data
	for filing in ids.deposit:
		_expect(GameState._r3_pair_released(filing), "incomplete R3 manuscript for " + str(filing))
	_check_story_payment(3_000_000_000, "registered")
	_check_story_payment(851_399_999, "forfeited")
	_check_story_payment(3_000_000_000, "registered", "jiyeon", "passed")
	for index in [1, 2]:
		_setup(3_000_000_000)
		var cash_before: float = GameState.money
		var loans_before := GameState.loans.duplicate(true)
		_select_ingress(ids.deposit.self, index)
		_select_ingress(ids.notice, 0)
		_expect(GameState.r3_property_settlement.is_empty() and GameState.money == cash_before and GameState.loans == loans_before, "declining R3 moved money or debt")
	_setup(1)
	_expect(GameState.chapter5_finale_next_event_for_turn() == ids.notice, "unfunded run offered the deposit")
	await _release_audio_for_exit()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("R3_PROPERTY_STORY_OK published_catalog registered/forfeited/declined/withdrawn/unfunded")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _select_ingress(expected: String, index: int) -> void:
	var actual := GameState.chapter5_finale_next_event_for_turn()
	_expect(actual == expected, "expected %s, got %s" % [expected, actual])
	if actual != expected:
		return
	var event: Dictionary = DataRegistry.find_event(actual)
	_expect(GameState.chapter5_finale_choice_available(actual, index), "closed choice " + actual)
	_expect(GameState.apply_choice(event, event.choices[index]), "refused applied choice " + actual)
	_expect(GameState.record_chapter5_finale_choice(actual, index).get("ok", false), "missing receipt " + actual)


func _check_story_payment(cash: int, status: String, filing := "self", father := "alive") -> void:
	var ids: Dictionary = GameState.R3_STORY.data
	_setup(cash, filing == "jiyeon")
	if father == "passed":
		GameState.flags["father_passed"] = true
	_select_ingress(ids.deposit[filing], 0)
	_expect(GameState.chapter5_finale_week_completed() and GameState.chapter5_finale_holds_ending(), "deposit did not seal week")
	_cold_load()
	GameState.turn = 238
	# A stale cached receipt cannot skip W238 after the applied history reloads.
	GameState.flags[GameState.R3_READS]["238"] = {"event_id": ids.guarantee, "choice_index": 0}
	GameState.flags[GameState.R3_CONSUMED] = true
	_cold_load()
	_expect(not GameState.flags.has(GameState.R3_CONSUMED), "unwitnessed ending latch survived")
	_select_ingress(ids.guarantee, 0)
	GameState.turn = 239
	_select_ingress(ids.father[father], 0)
	GameState.turn = 240
	var signature: String = ids.signature[filing] if status == "registered" else ids.forfeited
	_select_ingress(signature, 0)
	_expect(GameState.r3_property_settlement.get("status") == status and not GameState.chapter5_finale_ending_ready(), "signature bypassed outbound decision")
	_cold_load()
	_select_ingress(ids.outbound, 0)
	var endings := []
	var observe := func(id: String): endings.append(id)
	GameState.game_over.connect(observe)
	_expect(GameState.consume_chapter5_finale_ending().get("ok", false), "missing ending release")
	GameState.check_game_over()
	GameState.check_game_over()
	GameState.game_over.disconnect(observe)
	_expect(endings.size() == 1 and GameState.chapter5_finale_ending_consumed(), "ending did not emit exactly once")
	print("R3_STORY_ENDING status=%s net=%d ending=%s" % [status, GameState.get_total_asset_value(), endings])
