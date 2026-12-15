extends "res://tools/FullStoryPolicyRun.gd"
## ORDER-840. Drive the venues the player actually has on the closing bill.
## Only for the gamble_* policies. No injected wallet, access flags or save.
const VENUES := preload("res://scenes/ui/FreeActivities.gd")
const ROTATION := ["race", "holdem", "casino"]
var _last_bill := -1
var _next_place := 0

# Give every strategy the same fallback if the rescue job is actually offered.
func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	var pick := super(current, visible_indices)
	if current.get("id") == "arc_rescue_job" and not GameState.flags.get("has_job", false):
		for i in visible_indices:
			if not str(current.choices[i].get("grant_job", "")).is_empty():
				_policy_pick_by_occurrence[_story_occurrence_id] = i
				return i
	return pick


func _drive_main(main: Node) -> bool:
	if SceneTransition.card_blocks_input():
		return false
	if not _profile_id.begins_with("gamble_"):
		return await super(main)
	var desk: Node = main.modal_layer.get_node_or_null("JanuaryReceipt")
	if not is_instance_valid(desk) or not desk.is_visible_in_tree() or desk.continue_button.disabled:
		return await super(main)
	var bill := int(desk.continue_button.get_meta("full_story_month_cash_confirm", 0))
	if bill <= _last_bill:
		return await super(main)
	_last_bill = bill
	var occasional := int(_profile.get("gamble_visit_gap_weeks", 0)) > 0
	if not desk.offer_broker or GameState.money < 10000 or (occasional and bill % 8 != 0):
		return await super(main)
	for offset in ROTATION.size():
		var index := (_next_place + offset) % ROTATION.size()
		var key: String = ROTATION[index]
		if not VENUES.venue_available(key):
			continue
		_next_place = (index + 1) % ROTATION.size()
		await _visit_bill(main, desk, key, bill)
		return false
	return await super(main)


# Reuse the table driver with the three live controls created by FreeActivities.
class CasinoControls extends Node:
	var jeongseon_casino: Node
	var slot_machine_game: Node
	var blackjack_table: Node


func _visit_bill(main: Node, desk: Node, key: String, bill: int) -> void:
	var before := roundi(GameState.money)
	print("BILL_START ", bill, " ", key, " ", before)
	await _activate_button(desk.find_child("OpenBrokerage", true, false))
	var hub: VENUES = main._payday_broker
	if not is_instance_valid(hub) or not hub.buttons.has(key):
		_fail("missing venue: %s at %d" % [key, bill])
		return
	if hub.menu.visible:
		await _activate_button(hub.buttons[key])
	var sheet := hub.get_node_or_null("CasinoSheet")
	if is_instance_valid(sheet):
		if VENUES.Risk.recovering(GameState.flags) and _gamble_strategy() != "chase":
			await _send_key(KEY_ESCAPE)
		else:
			await _activate_button(sheet.controls.back())
	var proxy := CasinoControls.new()
	if is_instance_valid(hub) and is_instance_valid(hub.session) and key == "casino":
		proxy.jeongseon_casino = hub.session
		proxy.slot_machine_game = hub.session.slot_machine_game
		proxy.blackjack_table = hub.session.blackjack_table
	var tickets := []
	var buy_ins := []
	for step in 4500:
		if not is_instance_valid(hub) or not is_instance_valid(hub.session) or _fatal:
			break
		if is_instance_valid(_active_main_tutorial_overlay(main)):
			await _send_key(KEY_ENTER)
			await get_tree().create_timer(0.15).timeout
		elif key == "casino":
			if not await _drive_casino(proxy):
				await get_tree().process_frame
		elif key == "race":
			if hub.session._phase == TRACK.Phase.RACE and tickets.size() == hub.session._completed_races:
				tickets.append(hub.session._bet_stake)
			await _drive_racetrack(hub.session)
		else:
			var entering: bool = hub.session._phase == HOLDEM_PHASE_SETUP
			await _drive_holdem(hub.session)
			if entering and is_instance_valid(hub) and is_instance_valid(hub.session) and hub.session._phase != HOLDEM_PHASE_SETUP:
				buy_ins.append(hub.session._buy_in)
	proxy.free()
	if is_instance_valid(hub):
		if is_instance_valid(hub.session) or hub.save_warning.visible:
			_fail("venue did not close or save: %s at %d" % [key, bill])
			return
		await _activate_button(hub.buttons.back)
	print("BILL_END ", bill, " ", key, " ", roundi(GameState.money) - before, " tickets=", tickets, " buyins=", buy_ins)
