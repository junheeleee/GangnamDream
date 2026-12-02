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
	var reads := [{"event_id":"arc_sangchul_03_network", "turn":53, "choice_index":0, "expression":false,
		"applied_tuple":{"turn":53, "event_id":"arc_sangchul_03_network", "choice_index":0}, "applied_sequence":53}]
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
	_expect(is_equal_approx(GameState.get_loan_rate("sangchul_bridge"),
		minf(GameState.LEGAL_MAX_MONTHLY_RATE, 2 * GameState.get_loan_rate("bank"))), "wrong bridge interest")

	var baseline: float = GameState.get_loan_limit("bank")
	var terms: Dictionary = GameState.joint_credit_terms()
	_expect(terms == {"actor":"daeun", "income":2800000, "limit":200000000}, "Daeun signed terms mismatch")
	GameState.flags["daeun_divorced"] = true
	var solo: float = GameState.get_loan_limit("bank")
	var solo_mortgage := BOARD.mortgage_loan_for(3_000_000)
	_expect(GameState.joint_credit_terms().is_empty(), "divorced Daeun still authorized fresh draws")
	GameState.flags.erase("daeun_divorced")
	_expect(baseline > solo and BOARD.mortgage_loan_for(3_000_000) == solo_mortgage + 200_000_000,
		"Daeun income and signed collateral did not affect distinct actual limits")
	_expect(GameState.borrow("bank", solo + 3_000_000), "signed bank draw failed")
	_expect(GameState.joint_mortgage_allowance() == 197_000_000, "shared cap did not count bank debt")
	var save: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.start_new_game()
	GameState.load_from_dict(save)
	_expect(GameState.joint_mortgage_allowance() == 197_000_000, "saved actual joint draw was lost")
	_expect(GameState.repay("bank", 1_000_000) and GameState.joint_mortgage_allowance() == 198_000_000, "repayment did not reopen shared capacity")
	GameState.turn = 240
	_expect(not GameState.joint_credit_terms().is_empty(), "consent expired before the last signature")
	GameState.flags["daeun_breakup_accepted"] = true
	_expect(GameState.joint_credit_terms().is_empty() and float(GameState.loans["bank"]) == solo + 2_000_000, "breakup cancelled debt or left new consent available")
	GameState.turn = 241
	GameState.flags.erase("daeun_breakup_accepted")
	_expect(GameState.joint_credit_terms().is_empty(), "expired consent authorized credit")

	var jy: Dictionary = CREDIT.providers()["joint_consent"][1]
	var approved := {"turn":220, "event_id":jy["event"], "choice_index":0, "expression":false,
		"applied_tuple":{"turn":220, "event_id":jy["event"], "choice_index":0}, "applied_sequence":60}
	GameState.chapter5_causal_state = CAUSAL.default_state()
	GameState.turn = 220
	GameState.flags["full_story_flow_preview"]["read_receipts"]["220"] = [approved]
	_expect(GameState.joint_credit_terms() == {"actor":"jiyeon", "income":4200000, "limit":300000000}, "Jiyeon actual limited receipt not recognized")
	var damaged := approved.duplicate(true)
	damaged["applied_tuple"] = []
	_expect(CREDIT.applied_read([damaged], str(jy["event"]), 220, 0).is_empty(), "malformed applied tuple authorized consent")
	damaged = approved.duplicate(true)
	damaged["applied_sequence"] = 0.5
	_expect(CREDIT.applied_read([damaged], str(jy["event"]), 220, 0).is_empty(), "fractional applied sequence authorized consent")
	GameState.flags["jiyeon_left"] = true
	_expect(GameState.joint_credit_terms().is_empty(), "departed Jiyeon authorized fresh debt")
	GameState.flags.erase("jiyeon_left")
	approved["applied_tuple"]["event_id"] = "mismatched_source"
	_expect(GameState.joint_credit_terms().is_empty(), "unapplied document or blocked review authorized credit")
	GameState.flags["full_story_flow_preview"]["read_receipts"]["220"] = []

	GameState.chapter5_causal_state = _property_source()
	GameState.turn = 235
	var event_id: String = bridge["execution_events"][0]
	var approval := {"event_id":event_id, "turn":235, "choice_index":0,
		"document_id":"GD-P25-R3", "receipt_id":"r3_deposit_execution_accepted"}
	_expect(GameState.property_execution_bridge_limit(event_id, 0)==100_000_000 and GameState.property_execution_bridge_limit(event_id, 1)==0, "wrong property quote")
	_expect(not GameState.draw_property_execution_bridge(event_id, {}, 1) and not GameState.borrow("sangchul_bridge", 1), "open offer allowed non-execution draw")
	GameState.turn = 236
	_expect(not GameState.draw_property_execution_bridge(event_id, approval, 1), "bridge survived execution week")
	GameState.turn = 235
	before = GameState.money
	_expect(not GameState.draw_property_execution_bridge(event_id, approval, 100_000_001), "over-limit draw allowed")
	_expect(GameState.draw_property_execution_bridge(event_id, approval, 20_000_000) and GameState.money == before+20_000_000 and GameState.loans["sangchul_bridge"]==20_000_000, "accepted R3 draw missing")
	_expect(GameState.repay("sangchul_bridge", 20_000_000) and GameState.property_execution_bridge_limit(event_id, 0)==0 and not GameState.draw_property_execution_bridge(event_id, approval, 1), "repayment reopened bridge")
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
