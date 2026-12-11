extends "res://tools/R3PropertyFinanceCheck.gd"

const CONTRACT := preload("res://systems/FounderContract.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")


func _pick(week: int, index: int) -> void:
	GameState.turn = week
	var id: String = CONTRACT.WEEKS[week]
	var event: Dictionary = DataRegistry.find_event(id)
	_expect(not event.is_empty() and GameState.chapter5_finale_next_event_for_turn() == id, "calendar: " + id)
	if event.is_empty():
		return
	_expect(GameState.apply_choice(event, event.choices[index]), "apply: " + id)
	_expect(GameState.record_chapter5_finale_choice(id, index).get("ok"), "missing receipt: " + id)
	_expect(not GameState.apply_choice(event, event.choices[index]), "duplicate: " + id)
	_cold_load()
	_expect(CONTRACT.choice(week) == index, "restore: " + id)


func _ready() -> void:
	AudioManager.sfx_enabled = false
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.flags["startup_founded"] = true
	GameState.flags["startup_growing"] = true
	GameState.turn = 194
	_expect(not CONTRACT.can_reserve(), "reserved an offer before the investment route lock")
	GameState.turn = 207
	_expect(CONTRACT.next_event(207) == "", "unearned acquisition")
	GameState.flags[CONTRACT.RESERVED] = 199
	_pick(207, 0)
	var offer: Dictionary = GameState.serialize().duplicate(true)
	for team in 3:
		GameState.load_from_dict(offer.duplicate(true))
		_pick(219, team)
		var decision: Dictionary = GameState.serialize().duplicate(true)
		var before: float = GameState.money
		_pick(235, 1)
		_expect(GameState.money == before and CONTRACT.next_event(240) == "", "refusal paid or opened the dinner")
		GameState.load_from_dict(decision.duplicate(true))
		_pick(235, 0)
		_expect(GameState.money == before + CONTRACT.PROCEEDS and GameState.chapter5_finale_holds_ending(), "sale or early ending")
		_pick(240, team)
		GameState.flags["arc_final_week_seen"] = true
		_expect(not GameState.chapter5_finale_holds_ending() and GameState.money == before + CONTRACT.PROCEEDS, "final evening or duplicate transfer")
	await _release_audio_for_exit()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("FOUNDER_CONTRACT_OK 207/219/235/240 sold/refused, three evenings, restored and paid once")
	get_tree().quit(0 if _failures.is_empty() else 1)
