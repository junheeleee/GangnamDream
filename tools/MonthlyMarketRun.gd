extends "res://tools/FullStoryPolicyRun.gd"
## ORDER-840. Drive the venues the player actually has on the closing bill.
## Only for the gamble_* policies. No injected wallet, access flags or save.
const VENUES := preload("res://scenes/ui/FreeActivities.gd")
const ROTATION := ["race", "holdem", "casino"]
var _last_bill := -1
var _next_place := 0
var _venue_filter := OS.get_environment("MARKET_VENUE")
# Optional counterfactual. It can choose only a presented answer, and never
# restores a save, grants a job, unlocks a room or injects a balance.
var _support := OS.get_environment("MARKET_SUPPORT")
var _horse_target := -1
var _challenge := OS.get_environment("MARKET_CHALLENGE") == "1"

# Give every strategy the same fallback if the rescue job is actually offered.
func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	var pick := super(current, visible_indices)
	if _support in ["group", "family"]:
		var branch := int(_support == "family")
		var preferred := -1
		match str(current.get("id", "")):
			"gambling_rock_bottom", "gambling_rock_bottom_father_passed", "recovery_first_week":
				preferred = branch
			"recovery_relapse_test":
				preferred = 0
		if preferred in visible_indices:
			print("SUPPORT_CHOICE ", GameState.turn, " ", current.id, " ", preferred)
			_policy_pick_by_occurrence[_story_occurrence_id] = preferred
			return preferred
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
	if _support in ["group", "family"] and GameState.flags.get("in_recovery_started", false):
		return await super(main)
	var occasional := int(_profile.get("gamble_visit_gap_weeks", 0)) > 0
	if not desk.offer_broker or GameState.money < 10000 or (occasional and bill % 8 != 0):
		return await super(main)
	for offset in ROTATION.size():
		var index := (_next_place + offset) % ROTATION.size()
		var key: String = ROTATION[index]
		if not _venue_filter.is_empty() and _venue_filter != key:
			continue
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
	var start_pressure := int(GameState.addiction_tendency)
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
		print("RETURN_PAUSE ", bill, " ", key, " ", VENUES.Risk.recovering(GameState.flags))
		if VENUES.Risk.recovering(GameState.flags) and _gamble_strategy() != "chase":
			await _send_key(KEY_ESCAPE)
		else:
			await _activate_button(sheet.controls.back())
	var proxy := CasinoControls.new()
	if is_instance_valid(hub) and is_instance_valid(hub.session) and key == "casino":
		proxy.jeongseon_casino = hub.session
		proxy.slot_machine_game = hub.session.slot_machine_game
		proxy.blackjack_table = hub.session.blackjack_table
	var seat_tried := false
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
			if _challenge and not seat_tried:
				seat_tried = true
				await _choose_stand(hub.session)
			if hub.session._phase == TRACK.Phase.RACE and tickets.size() == hub.session._completed_races:
				tickets.append(hub.session._bet_stake)
			if _challenge and hub.session._seat == "private":
				await _challenge_ticket(hub.session)
			else:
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
	print("VENUE_PRESSURE ", bill, " ", key, " ", start_pressure, " ", GameState.addiction_tendency, " ", GameState.get_total_asset_value(), " ", GameState.money)
	print("BILL_END ", bill, " ", key, " ", roundi(GameState.money) - before, " tickets=", tickets, " buyins=", buy_ins)

# No effective strength, true form or result is visible to this policy.
static func form_pick(horses: Array) -> int:
	var best := -1.0
	var pick := 0
	for i in horses.size():
		var h: Dictionary = horses[i]
		var score: float = (0.55 + 0.27 * h.star_class) * (0.75 + 0.10 * h.star_dist) \
			* (0.75 + 0.10 * h.star_cond) * (0.85 + 0.05 * h.star_jockey) * float(h.odds)
		if score > best:
			pick = i
			best = score
	return pick


func _drive_racetrack(track: TRACK) -> void:
	if track._phase == RACE_PHASE_BETTING and track._picks.is_empty() and GameState.money >= int(track._session_stakes[0]):
		if _horse_target < 0:
			var horses: Array = track._race.horses
			_horse_target = 0
			if _profile_id.begins_with("gamble_skilled"):
				_horse_target = track._value_pick()
				if _horse_target < 0:
					_horse_target = form_pick(horses)
			elif _gamble_strategy() == "random":
				_horse_target = hash([_profile.seed, GameState.turn, track._completed_races]) % horses.size()
			print("HORSE ", GameState.turn, " ", track._completed_races, " ", _horse_target)
		if track._pad_horse_idx != _horse_target:
			await _send_key(KEY_DOWN)
			return
	else:
		_horse_target = -1
	await super(track)

# The challenge still has to earn the invitation, 30M and a high seat.
# One private ticket per visit, bibs 1/2/3. No outcome or hidden state lookup.
func _choose_stand(track: TRACK) -> void:
	print("STAND_AVAILABLE ", GameState.turn, " ", GameState.money, " ", track._seats.keys(), " pressure=", GameState.addiction_tendency)
	if not track._seat_button.visible:
		return
	for key in [KEY_X, KEY_ENTER]:
		await _send_key(key)
	var sheet := track.get_node_or_null("CasinoSheet")
	if not is_instance_valid(sheet):
		_fail("Seat picker missing")
		return
	await _activate_button(sheet.controls[-2])
	print("STAND_CHOSEN ", GameState.turn, " ", track._seat)


func _challenge_ticket(track: TRACK) -> void:
	if track._phase == TRACK.Phase.RACE:
		await get_tree().process_frame
		return
	if track._phase == TRACK.Phase.RESULT:
		print("CHALLENGE_RESULT ", GameState.turn, " cash=", GameState.money, " pressure=", GameState.addiction_tendency, " assets=", GameState.get_total_asset_value())
		await _send_key(KEY_ESCAPE)
		return
	var sheet := track.get_node_or_null("CasinoSheet")
	if is_instance_valid(sheet):
		await _activate_button(sheet.controls.back())
	elif track._bet_type != TRACK.BetType.TRIFECTA:
		await _send_key(KEY_RIGHT)
	elif track._picks.size() < 3:
		await _send_key(KEY_DOWN if track._picks.has(track._pad_horse_idx) else KEY_ENTER)
	elif track._pad_stake_idx == 0 and GameState.money >= 30000000:
		await _send_key(KEY_PAGEDOWN)
	else:
		print("CHALLENGE_ODDS ", GameState.turn, " ", track._current_odds())
		await _send_key(KEY_ENTER)
