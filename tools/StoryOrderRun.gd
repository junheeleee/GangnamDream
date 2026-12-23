extends "res://tools/FullStoryPolicyRun.gd"
## Exercise real orders and settled races from the month-end menu.
## Merely receiving an invitation or entering the lobby does not count.
const VENUES := preload("res://scenes/ui/FreeActivities.gd")
var _last_bill := -1


func _drive_main(main: Node) -> bool:
	var venue := str(_profile.get("monthly_venue", ""))
	if venue.is_empty():
		return await super(main)
	if SceneTransition.card_blocks_input():
		return false
	var desk: Node = main.modal_layer.get_node_or_null("JanuaryReceipt")
	if not is_instance_valid(desk) or not desk.is_visible_in_tree() or desk.continue_button.disabled:
		return await super(main)
	var bill := int(desk.continue_button.get_meta("full_story_month_cash_confirm", 0))
	if bill <= _last_bill:
		return await super(main)
	_last_bill = bill
	if not desk.offer_broker or GameState.money < 10000 or not VENUES.venue_available(venue):
		return await super(main)
	await _activate_button(desk.find_child("OpenBrokerage", true, false))
	var hub: VENUES = main._payday_broker
	if not is_instance_valid(hub) or not hub.buttons.has(venue):
		_fail("Missing monthly venue at W%d: %s" % [bill, venue])
		return false
	if hub.menu.visible:
		await _activate_button(hub.buttons[venue])
	# A return after the player banked a win can ask for confirmation.
	# Only answer that reminder. A replay guard or failed save must stop QA.
	var sheet := hub.get_node_or_null("CasinoSheet")
	if is_instance_valid(sheet) and sheet.is_visible_in_tree():
		var proceed := sheet.find_child("Proceed", true, false) as Button
		if venue != "race" or not sheet is VENUES.Sheet \
				or sheet.heading.text != VENUES.Sheet.line("pause") or not _button_is_usable(proceed):
			_fail("Unexpected venue prompt at W%d: %s" % [bill, venue])
			return false
		print("STORY_ORDER_VISIT_CONFIRM ", bill, " ", sheet.heading.text)
		await _activate_button(proceed)
		if not is_instance_valid(hub.session):
			_fail("Return to race not confirmed at W%d" % bill)
			return false
	var settled := 0
	for step in 4500:
		if not is_instance_valid(hub) or not is_instance_valid(hub.session) or _fatal:
			break
		if is_instance_valid(_active_main_tutorial_overlay(main)):
			await _send_key(KEY_ENTER)
			await get_tree().create_timer(0.15).timeout
		elif venue == "trading":
			await _drive_trading(hub.session)
		elif venue == "race":
			settled = maxi(settled, int(hub.session._completed_races))
			await _drive_racetrack(hub.session)
	if settled > 0:
		_record("race_settled", "track:%d" % bill, {"rounds": settled}, MAIN_SCRIPT)
	if is_instance_valid(hub):
		if is_instance_valid(hub.session) or hub.save_warning.visible:
			_fail("Venue did not close or save at W%d: %s" % [bill, venue])
			return false
		await _activate_button(hub.buttons.back)
	return false
