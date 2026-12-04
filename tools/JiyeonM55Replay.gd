extends "res://tools/FullStoryPolicyRun.gd"
## Each fresh full-game title uses the same romance policy
## and seed until the player chooses how to file Jiyeon's signed scope.

const M55_FILING := "arc_y5_name_on_line_jiyeon"
const M55_EXPECTED_WEEKS := {
	"arc_y5_final_offer_jiyeon_reference": 208,
	"arc_y5_three_in_room_other_actor": 217,
	"arc_y5_three_in_room_decision_other_actor": 219,
	"arc_y5_room_consent_receipt_jiyeon": 220,
	M55_FILING: 227,
}


var _signed_terms := {}
var _filing_choice := -1


func _prepare_contract() -> bool:
	if not super():
		return false
	for arg in OS.get_cmdline_user_args():
		if arg == "--jiyeon-filing=0":
			_filing_choice = 0
		elif arg == "--jiyeon-filing=1":
			_filing_choice = 1
		elif arg == "--jiyeon-filing=2":
			_filing_choice = 2
	if _filing_choice == -1:
		_errors.append("Choose withdrawal (0), filing within scope (1), or filing outside scope (2)")
		return false
	return true


func _open_week(week: int, snapshot: Dictionary, boundary_source: String) -> void:
	super(week, snapshot, boundary_source)
	if week == 221:
		_signed_terms = GameState.joint_credit_terms().duplicate(true)


func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	var authored_index := -1
	match str(current.get("id")):
		"arc_jiyeon_year4_seoul", "arc_jiyeon_year5_return", "arc_jiyeon_y5_feelings":
			# Meet Jiyeon when she returns, through either real opening.
			authored_index = 0
		"arc_jiyeon_verdict_decision":
			authored_index = 2 if 2 in visible_indices else 0
		"arc_y3_cost_of_knowing":
			# Continue using the network instead of cutting off its proposer.
			authored_index = 0
		"arc_sangchul_stairwell", "arc_sangchul_reckoning":
			authored_index = 1
		"arc_jaehyuk_mirror_decision", "arc_y5_jaehyuk_guarantee_decision_reference":
			# Decline the guarantee and keep contact so he can bring his PDF.
			authored_index = 0
		"arc_y5_three_in_room_decision_other_actor":
			authored_index = 0
		M55_FILING:
			authored_index = _filing_choice
	if authored_index in visible_indices:
		return authored_index
	return super(current, visible_indices)


func _drive_main(main: Node) -> bool:
	if int(GameState.turn) >= 228:
		var result := {}
		var terms := GameState.joint_credit_terms()
		var reads: Dictionary = preload("res://systems/FullStoryFlow.gd").snapshot().get("read_receipts", {})
		var expected_terms := {"actor": "jiyeon", "income": 4200000, "limit": 300000000}
		var success := _signed_terms == expected_terms
		for event_id: String in M55_EXPECTED_WEEKS:
			var week: int = M55_EXPECTED_WEEKS[event_id]
			var entries: Array = reads.get(str(week), [])
			var matches := entries.filter(func(row): return row.get("event_id") == event_id)
			if matches.size() != 1:
				success = false
			else:
				result[event_id] = {"week": week, "choice": matches[0].get("choice_index")}
		var choice := _filing_choice
		success = success and result.get(M55_FILING, {}).get("choice") == choice
		if choice == 1:
			success = success and terms == expected_terms
		else:
			success = success and terms.is_empty()
		var payload := {"profile": _profile_id, "week": GameState.turn, "events": result, "credit": terms,
			"requested_choice": choice, "after_signature": _signed_terms, "success": success}
		_record("jiyeon_filing", "jiyeon:filing", payload)
		print("JIYEON_M55_REPLAY ", JSON.stringify(payload))
		if _trace_file != null:
			_trace_file.flush()
			_trace_file.close()
			_trace_file = null
		_shutdown_started = true
		call_deferred("_graceful_shutdown", 0 if success else 1)
		return true
	return await super(main)
