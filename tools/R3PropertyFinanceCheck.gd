extends "res://tools/Chapter5FinaleRouteCheck.gd"
## Finance fixture for the exact W235/W240 boundary. The archived manuscripts
## are still subject to separate product and five-language entry checks.

const R3 := preload("res://systems/R3PropertySettlement.gd")
const SELF := "arc_y5_contract_execution_property"
const LIMITED := "arc_y5_contract_execution_property_jiyeon_filing"

func _ready() -> void:
	AudioManager.sfx_enabled = false
	_check_cash_registration()
	_check_mortgage_boundary()
	_check_bridge_forfeiture()
	_check_limited_registration()
	_check_missing_and_damaged()
	await _release_audio_for_exit()
	for error in _failures:
		push_error(error)
	if _failures.is_empty():
		print("R3_PROPERTY_FINANCE_OK title=100% deposit=258000000 balance=2322000000 appraisal=3300000000 cold_replay=deposit/closing")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _applied(event_id: String, week: int, index: int) -> Dictionary:
	return {"event_id": event_id, "turn": week, "choice_index": index, "expression": false,
		"applied_tuple": {"turn": week, "event_id": event_id, "choice_index": index}, "applied_sequence": week}


func _setup(cash: int, limited: bool = false) -> void:
	GameState.start_new_game()
	GameState.chapter5_causal_state = _complete_source_route_state()
	var flow = load("res://systems/FullStoryFlow.gd")
	var reads := {"53": [_applied("arc_sangchul_03_network", 53, 0)]}
	GameState.flags[flow.STATE_KEY] = {"profile": "full_story_flow", "read_receipts": reads}
	GameState.flags["entered_network"] = true
	if limited:
		var jy: Dictionary = GameState.CAPITAL_CREDIT.providers().joint_consent[1]
		reads["220"] = [_applied(jy.event, 220, 0)]
		reads["227"] = [_applied(jy.filing_event, 227, 1)]
	else:
		GameState.turn = 221
		_expect(GameState.prepare_chapter5_finale_route_entry(), "M49 originals did not lock M56")
		for stage in range(4):
			GameState.turn = ACTIVE_TURNS[stage]
			var event_id := GameState.chapter5_finale_next_event_for_turn()
			var choice := 3 if stage == 2 else PATH_CHOICES[stage]
			var event: Dictionary = DataRegistry.find_event(event_id)
			_expect(GameState.apply_choice(event, event.choices[choice]), "real filing refused " + event_id)
			_expect(GameState.record_chapter5_finale_choice(event_id, choice).get("ok", false), "filing did not write")
	GameState.turn = 235
	GameState.money = cash


func _cold_load() -> void:
	var disk: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.start_new_game()
	GameState.load_from_dict(disk)


func _deposit(event_id: String, filing: String) -> void:
	_expect(not GameState.commit_r3_deposit(event_id, filing), "missing applied decision allowed debit")
	# Feed the same applied tuple StoryMode commits immediately before settlement.
	GameState.event_log.append({"turn": 235, "event_id": event_id, "choice_index": 0})
	_expect(GameState.commit_r3_deposit(event_id, filing), "accepted deposit refused " + filing)
	var money_before: float = GameState.money
	var loans_before: Dictionary = GameState.loans.duplicate(true)
	_cold_load()
	_expect(GameState.commit_r3_deposit(event_id, filing) and GameState.money == money_before and GameState.loans == loans_before,
		"cold replay duplicated W235 debit or debt")


func _close(expected: String) -> void:
	GameState.turn = 240
	var signature := R3.signature_id(GameState.r3_property_settlement.filing, expected)
	var unrelated := "fixture_unrelated_w240"
	GameState.event_log.append({"turn": 240, "event_id": unrelated, "choice_index": 0})
	_expect(not GameState.commit_r3_closing(unrelated, 0), "unrelated W240 choice recorded a deed")
	_expect(not GameState.commit_r3_closing(signature, 0), "missing W240 signature allowed settlement")
	GameState.event_log.append({"turn": 240, "event_id": signature, "choice_index": 0})
	_expect(GameState.r3_closing_quote().get("status") == expected, "wrong closing quote")
	_expect(GameState.commit_r3_closing(signature, 0) and GameState.r3_property_settlement.get("status") == expected, "closing failed")
	var money_before: float = GameState.money
	var loans_before: Dictionary = GameState.loans.duplicate(true)
	_cold_load()
	_expect(GameState.commit_r3_closing(signature, 0) and GameState.money == money_before and GameState.loans == loans_before,
		"cold replay duplicated W240 debit or deed")
	_expect(not GameState.commit_r3_closing(signature, 1), "different W240 choice replayed the same settlement")
	print("R3_CLOSE status=%s cash=%d net=%d loans=%s" % [expected, GameState.money, GameState.get_total_asset_value(), GameState.loans])


func _check_cash_registration() -> void:
	_setup(3_000_000_000)
	_deposit(SELF, "self")
	_expect(GameState.money == 2_742_000_000 and GameState.get_total_asset_value() == 3_000_000_000, "cash or escrow misvalued")
	_close("registered")
	_expect(GameState.money == 420_000_000 and GameState.get_loan_total() == 0 and GameState.get_total_asset_value() == 3_720_000_000,
		"cash deed appraisal or net wrong")
	var damaged: Dictionary = GameState.serialize().duplicate(true)
	damaged.event_log.pop_back()
	GameState.load_from_dict(damaged)
	_expect(GameState.r3_property_settlement.get("status") == "invalid" and GameState.get_total_asset_value() == 420_000_000,
		"unwitnessed registration retained its appraised title")


func _check_mortgage_boundary() -> void:
	_setup(851_400_000)
	_deposit(SELF, "self")
	_close("registered")
	_expect(GameState.money == 0 and GameState.loans.mortgage == 1_728_600_000 and GameState.get_total_asset_value() == 1_571_400_000,
		"exact solo LTV boundary rejected or double-counted")
	_setup(851_399_999)
	_deposit(SELF, "self")
	_close("forfeited")
	_expect(GameState.get_total_asset_value() == 593_399_999 and GameState.get_loan_total() == 0,
		"one-won shortfall drew partial mortgage or kept seller's deposit")


func _check_bridge_forfeiture() -> void:
	_setup(150_000_000)
	GameState.monthly_income = 5_000_000
	_expect(GameState.r3_deposit_quote(SELF, "self") == {"cash": 150_000_000, "bridge": 100_000_000, "bank": 8_000_000},
		"deposit did not use cash, then bridge, then bank")
	_deposit(SELF, "self")
	_expect(GameState.money == 0 and GameState.get_loan_total() == 108_000_000, "W235 loan draw mismatched tender")
	_close("forfeited")
	_expect(GameState.loans.sangchul_bridge == 100_000_000 and GameState.loans.bank == 8_000_000
		and GameState.get_total_asset_value() == -108_000_000, "forfeiture erased existing personal debt")


func _check_limited_registration() -> void:
	_setup(551_400_000, true)
	_expect(GameState.r3_deposit_quote(SELF, "self").is_empty(), "limited filing borrowed self manuscript")
	_deposit(LIMITED, "jiyeon")
	_close("registered")
	_expect(GameState.loans.mortgage == 2_028_600_000 and GameState.flags.get("joint_credit_mortgage") == 300_000_000
		and GameState.get_total_asset_value() == 1_271_400_000, "co-obligor received ownership or exceeded cap")


func _check_missing_and_damaged() -> void:
	_setup(1)
	var before: Dictionary = GameState.serialize().duplicate(true)
	_expect(GameState.r3_deposit_quote(SELF, "self").is_empty() and not GameState.commit_r3_deposit(SELF, "self")
		and GameState.serialize() == before, "unfunded choice mutated savings, debt or original")
	var legacy: Dictionary = GameState.serialize().duplicate(true)
	legacy.erase("r3_property_settlement")
	GameState.r3_property_settlement = {"status": "registered"}
	GameState.load_from_dict(legacy)
	_expect(GameState.r3_property_settlement.is_empty(), "legacy load inherited prior title")
	legacy["r3_property_settlement"] = {"status": "registered"}
	GameState.load_from_dict(legacy)
	_expect(GameState.r3_property_settlement.get("status") == "invalid" and GameState.get_total_asset_value() == 1,
		"malformed receipt granted a deed")
