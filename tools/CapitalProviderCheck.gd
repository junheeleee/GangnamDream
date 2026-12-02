extends Node

const CREDIT := preload("res://systems/CapitalLadderCredit.gd")
const CAUSAL := preload("res://systems/Chapter5CausalRoute.gd")
const BOARD := preload("res://scenes/TradingFloor.gd")

var errors: Array[String] = []


func _expect(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)


func _ready() -> void:
	GameState.start_new_game()
	GameState.money = 12_000_000.0
	GameState.monthly_income = 2_000_000.0
	GameState.turn = 220
	var reads := [{"event_id": "arc_sangchul_03_network", "choice_index": 0}]
	GameState.flags["full_story_flow_preview"] = {"profile": "full_story_flow", "read_receipts": {"53": reads}}
	GameState.flags["entered_network"] = true
	GameState.chapter5_causal_state = _property_source()
	_expect(GameState.get_sangchul_bridge_offer_limit() == 100_000_000, "actual introduction and M52 offer did not produce the credit offer")
	var before := float(GameState.money)
	_expect(not GameState.borrow("sangchul_bridge", 1) and GameState.money == before, "review-only M52 accepted debt")
	reads[0]["choice_index"] = 1
	_expect(GameState.get_sangchul_bridge_offer_limit() == 0, "shadow-investor answer produced the introduction")
	reads[0]["choice_index"] = 0
	var bridge: Dictionary = CREDIT.providers()["sangchul_bridge"].duplicate(true)
	bridge["acceptance_receipt"] = "fixture-signed-offer"
	_expect(CREDIT.bridge_accepted(bridge, {"receipts": [{"receipt_id": "fixture-signed-offer"}]}), "explicit acceptance not recognized")
	_expect(not CREDIT.bridge_accepted(bridge, {"receipts": []}), "missing acceptance authorized credit")
	_expect(is_equal_approx(GameState.get_loan_rate("sangchul_bridge"),
		minf(GameState.LEGAL_MAX_MONTHLY_RATE, 2 * GameState.get_loan_rate("bank"))), "wrong bridge interest")

	var baseline: float = GameState.get_loan_limit("bank")
	var solo_mortgage := BOARD.mortgage_loan_for(3_000_000)
	_expect(GameState.joint_credit_terms().is_empty(), "signed document with unspecified amounts grants spending power")
	# Supply numerical terms for this isolated fixture only. Keep the actual earned
	# Daeun root, choice, document and actor as the input under test.
	var spec: Dictionary = CREDIT.providers()["joint_consent"][0]
	spec["monthly_income_won"] = 2_000_000
	spec["joint_limit_won"] = 7_000_000
	spec["valid_through_week"] = 222
	_expect(GameState.get_loan_limit("bank") > baseline and GameState.get_loan_limit("bank") <= baseline + 7_000_000, "joint bank limit exceeded signed cap or did not read income")
	_expect(BOARD.mortgage_loan_for(3_000_000) == solo_mortgage + 7_000_000, "collateral quote ignored capped signed consent")
	spec["monthly_income_won"] = null
	_expect(GameState.get_loan_limit("bank") == baseline and GameState.joint_mortgage_allowance() == 7_000_000,
		"unknown income changed bank capacity or cancelled a separate signed collateral amount")
	spec["monthly_income_won"] = 2_000_000
	_expect(GameState.borrow("bank", baseline + 3_000_000), "earned bank facility refused an in-limit draw")
	_expect(GameState.joint_mortgage_allowance() == 4_000_000, "bank and mortgage did not share the same signed limit")
	var save: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.start_new_game()
	GameState.load_from_dict(save)
	_expect(GameState.joint_mortgage_allowance() == 4_000_000, "save/reload lost joint principal or typed consent")
	_expect(GameState.repay("bank", 1_000_000) and GameState.joint_mortgage_allowance() == 5_000_000,
		"repaying actual bank principal did not release shared capacity")
	GameState.turn = 223
	_expect(GameState.joint_credit_terms().is_empty() and GameState.joint_mortgage_allowance() == 0, "expired consent extended fresh credit")
	_expect(GameState.loans["bank"] == baseline + 2_000_000, "expiration erased existing debt")
	for key in ["monthly_income_won", "joint_limit_won", "valid_through_week"]:
		spec[key] = null
	for message in errors:
		push_error(message)
	if errors.is_empty():
		print("CAPITAL_PROVIDER_CHECK_OK")
	get_tree().quit(0 if errors.is_empty() else 1)


func _property_source() -> Dictionary:
	var locked := CAUSAL.lock_entry(CAUSAL.default_state(), 195, "투자형", true, true, 2_000_000_000.0)
	var state: Dictionary = locked["state"]
	for week in range(195, 221):
		for step in range(3):
			var id := CAUSAL.next_event_for_turn(state, week)
			if id.is_empty():
				break
			var choice := 1 if id == "arc_y5_three_in_room_decision" else 0
			var applied := CAUSAL.commit_choice(state, id, choice, week)
			if not applied.get("ok", false):
				_expect(false, "fixture could not earn " + id)
				return {}
			state = applied["state"]
	return state
