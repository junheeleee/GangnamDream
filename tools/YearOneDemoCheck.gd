extends "res://tools/FullStoryPolicyRun.gd"
## Fresh-title playback of the published year, including the two-page exit.

const FLAVOR = preload("res://systems/BuildFlavor.gd")
const FLOW = preload("res://systems/FullStoryFlow.gd")
var free_visits_checked := false
var pages_read: Array[String] = []
var reloaded_closing := false
var closing_money: float
var receipts_checked: Array[int] = []

func _prepare_contract() -> bool:
	if not super():
		return false
	var locale := OS.get_environment("YEAR_ONE_CHECK_LOCALE")
	if not FLAVOR.is_year_one_demo() or locale not in LocaleManager.get_selectable_languages():
		_errors.append("year-one release configuration or locale missing")
		return false
	_profile["locale"] = locale
	return true

func _drive_story(story: Node) -> void:
	if OS.get_environment("FREE_ACTIVITY_CHECK") == "1" and not free_visits_checked \
			and story._current.get("id", "") == "story_pressure" and story.can_manual_save_story():
		free_visits_checked = true
		if not await _check_free_visits(story):
			_fail("first-week activity entry, repeated settlement, save or return differs")
			return
	await super(story)


func _check_free_visits(story: Node) -> bool:
	var week: int = GameState.turn
	var before: float = GameState.money
	var ap: int = GameState.action_points
	var paragraph: int = story._para_index
	await _press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	var hub: Node = story._activities
	if not is_instance_valid(hub) or not hub.buttons.trading.has_focus():
		_fail("free activities: menu focus")
		return false
	await _press_pad(JOY_BUTTON_A)
	var board: Node = hub.session
	if not is_instance_valid(board) or not board._asset_ids().has("kospi_etf"):
		_fail("free activities: open board")
		return false
	await _press_pad(JOY_BUTTON_A)
	for i in range(4):
		await _press_pad(JOY_BUTTON_A)
	if board.filled_orders() != 4 or GameState.money >= before:
		_fail("free activities: four consecutive fills")
		return false
	var trading_net: float = GameState.money - before
	await _press_pad(JOY_BUTTON_B)
	if not hub.buttons.trading.has_focus():
		_fail("free activities: trading return")
		return false
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	await _press_pad(JOY_BUTTON_A)
	if not is_instance_valid(hub.session) or not hub.session.has_method("_new_race"):
		_fail("free activities: racetrack entry")
		return false
	hub.session._on_exit()
	await get_tree().process_frame
	await get_tree().process_frame
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	await _press_pad(JOY_BUTTON_A)
	if not is_instance_valid(hub.session) or not hub.session.has_method("_close_session"):
		_fail("free activities: holdem entry, focus=%s session=%s" % [get_viewport().gui_get_focus_owner(), hub.session])
		return false
	hub.session._close_session()
	await get_tree().process_frame
	await get_tree().process_frame
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	await _press_pad(JOY_BUTTON_A)
	var casino: Node = hub.session
	if not is_instance_valid(casino) or not is_instance_valid(casino.roulette_table):
		_fail("free activities: casino tables")
		return false
	casino._launch_roulette()
	var wheel: Node = casino.roulette_table
	var casino_entry: float = GameState.money
	for i in range(5):
		wheel._select_bet_type(1)
		wheel._select_stake(10000)
		wheel._do_bet()
		wheel._do_spin()
		for frame in range(1200):
			await get_tree().process_frame
			if wheel._phase == 0:
				break
		if wheel._phase != 0 or wheel.get_session_summary().rounds != i + 1:
			_fail("free activities: roulette round")
			return false
	wheel._on_exit()
	casino._close()
	await _press_pad(JOY_BUTTON_B)
	if get_tree().paused or story._para_index != paragraph or GameState.turn != week or GameState.action_points != ap:
		_fail("free activities: story position")
		return false
	await _press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _press_pad(JOY_BUTTON_A)
	if not is_instance_valid(story._activities.session) or not GameState.portfolio.has("kospi_etf"):
		_fail("free activities: second visit")
		return false
	await _press_pad(JOY_BUTTON_B)
	await _press_pad(JOY_BUTTON_B)
	var totals: Dictionary = GameState.flags["free_activity_cash"][str(week)]
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.slot_path(0)))
	if not SaveManager.get_save_info(0).get("compatible", false) or totals.trading != trading_net or totals.get("gambling", 0) != GameState.money - casino_entry \
			or save.state.money != GameState.money or save.state.flags.free_activity_cash[str(week)].trading != trading_net \
			or save.state.flags.free_activity_cash[str(week)].get("gambling", 0) != totals.get("gambling", 0):
		_fail("free activities: disk cash ledger wallet=%s saved=%s observed=%s / %s totals=%s" % [GameState.money, save.state.money, trading_net, GameState.money-casino_entry, totals])
		return false
	print("FREE_ACTIVITIES_CHECK_OK week=%d orders=4 roulette=5 venues=3 reopen=1 save=1" % week)
	return true


func _drive_main(main: Node) -> bool:
	if SceneTransition.card_blocks_input():
		return false
	if OS.get_environment("YEAR_ONE_CHECK_CONFIRM") == "pad":
		var receipt: Node = main.modal_layer.get_node_or_null("JanuaryReceipt")
		if is_instance_valid(receipt) and receipt.is_visible_in_tree():
			var closing_week := int(receipt.continue_button.get_meta("full_story_month_cash_confirm"))
			if closing_week in [4, 8, 12] and closing_week not in receipts_checked:
				if receipt.continue_button.disabled or not receipt.continue_button.has_focus():
					return false
				if not await _check_receipt_details(main, receipt):
					_fail("receipt value or pad return differs at W%d" % closing_week)
				receipts_checked.append(closing_week)
				return false
	var card := main.get_node_or_null("YearOneReading")
	if not is_instance_valid(card) or not card.get_meta("year_close", false) or card.advance.disabled:
		return await super(main)
	var info := SaveManager.get_save_info(0)
	if not info.get("compatible", false) or info.get("year_one_finished", true) or FLOW.snapshot().get("last_completed_turn") != FLAVOR.YEAR_ONE_WEEKS:
		_fail("missing recoverable W48 autosave: %s" % info.get("reason", "missing"))
		return false
	if not reloaded_closing:
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.slot_path(0)))
		var invalid: Dictionary = raw.state.duplicate(true)
		invalid["turn"] = 50
		var foreign: Dictionary = raw.duplicate()
		foreign["build_flavor"] = "full"
		foreign["save_namespace"] = "legacy"
		if SaveManager.inspect_payload_compatibility(raw, invalid).compatible or SaveManager.inspect_payload_compatibility(foreign, raw.state).compatible:
			_fail("demo admitted a post-year or foreign checkpoint")
			return false
		reloaded_closing = true
		closing_money = GameState.money
		if not SaveManager.load_game(0):
			_fail("could not reload the frozen month closing from disk")
			return false
		SceneTransition.go(SaveManager.loaded_scene_path())
		# Do not send a second input to the outgoing scene during its fade.
		while is_instance_valid(main) and get_tree().current_scene == main:
			await get_tree().process_frame
		return false
	if GameState.money != closing_money:
		_fail("W48 settlement changed on resume")
		return false
	var index := int(card.page_index)
	var button: Button = card.advance
	var device := OS.get_environment("YEAR_ONE_CHECK_CONFIRM")
	if device == "mouse":
		var move := InputEventMouseMotion.new()
		move.position = button.get_global_rect().get_center()
		move.global_position = move.position
		get_viewport().push_input(move, true)
		await get_tree().process_frame
		if get_viewport().gui_get_hovered_control() != button:
			return false
	pages_read.append(card.passage.text)
	if device == "mouse":
		var point := button.get_global_rect().get_center()
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = point
			click.global_position = point
			click.pressed = pressed
			get_viewport().push_input(click, true)
			await get_tree().process_frame
	elif device == "pad":
		await _press_pad(JOY_BUTTON_A)
	else:
		await _send_key(KEY_ENTER)
	if index == 0:
		return false
	for frame in range(240):
		await get_tree().process_frame
		var menu := get_tree().current_scene
		if not is_instance_valid(menu) or _scene_script_path(menu) != START_MENU_SCRIPT:
			continue
		var finished := SaveManager.get_save_info(0)
		var state := FLOW.snapshot()
		if OS.get_environment("FREE_ACTIVITY_CHECK") == "1" and not free_visits_checked:
			_fail("the free activity probe did not reach its story passage")
			return false
		if device == "pad" and receipts_checked != [4, 8, 12]:
			_fail("missing monthly pad checks")
			return false
		if pages_read != [LocaleManager.ui("1년차 끝", "End of year one"), LocaleManager.ui("알 수 없는 번호 · 부재중 전화 1통", "Unknown number · 1 missed call")] or not finished.get("compatible", false) or not finished.get("year_one_finished", false) or state.completed_turns.size() != 48 or state.routine_receipts.has("49"):
			_fail("ending pages %s, finished %s, compatible %s, completed %d, week49 %s" % [pages_read, finished.get("year_one_finished"), finished.get("compatible"), state.completed_turns.size(), state.routine_receipts.has("49")])
			return false
		print("YEAR_ONE_DEMO_CHECK_OK locale=%s confirm=%s settled=48 opening49=0 resumed=1 pages=%s" % [LocaleManager.language, device, JSON.stringify(pages_read)])
		await _graceful_shutdown(0)
		return true
	_fail("did not return to the title after the player's last confirmation")
	return false

func _press_pad(key: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame

func _check_receipt_details(main: Node, receipt: Node) -> bool:
	var amount := receipt.find_child("ReceiptNetWorth", true, false) as Label
	if amount == null or not amount.is_visible_in_tree() or amount.text != LocaleManager.format_whole_won(roundi(GameState.get_total_asset_value())):
		return false
	var snap: Dictionary = GameState.flags["full_story_month_cash_view"]["pending"]
	var cash := receipt.find_child("ReceiptCashChange", true, false) as Label
	var causes := receipt.find_child("ReceiptCashSources", true, false) as GridContainer
	if not cash or not cash.text.contains(main._full_story_cash_signed(snap.cash_change)) or not causes:
		return false
	var visible_lines := {}
	for i in range(0, causes.get_child_count(), 2):
		visible_lines[causes.get_child(i).text] = causes.get_child(i + 1).text
	if snap.closing_turn == 4 and free_visits_checked:
		var played: Dictionary = GameState.flags["free_activity_cash"]["1"]
		for kind in played:
			if int(snap.activity_cash.get(kind, 0)) != int(played[kind]):
				return false
	if snap.closing_turn == 4:
		if visible_lines.get(LocaleManager.ui("정착 지원금", "Settlement grant")) != main._full_story_cash_signed(GameState.INITIAL_SETTLEMENT_SUBSIDY):
			return false
		if visible_lines.get(LocaleManager.ui("단기 일당", "Short-shift pay")) != main._full_story_cash_signed(snap.routine_cash):
			return false
		for entry in GameState.event_log:
			if entry.get("event_id") != "arc_temptation_01" or not entry.has("choice_cash"):
				continue
			var event: Dictionary = DataRegistry.find_event("arc_temptation_01")
			var action := str(event.choices[int(entry.choice_index)].text).strip_edges()
			if visible_lines.get(action) != main._full_story_cash_signed(entry.choice_cash):
				return false
		var sum := 0.0
		for value in main._month_cash_causes(snap).values():
			sum += float(value)
		if sum != float(snap.cash_change):
			return false
	var turn: int = GameState.turn
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	if not receipt.holdings_button.has_focus():
		return false
	await _press_pad(JOY_BUTTON_A)
	if not receipt.get_node("MonthPortfolio").is_visible_in_tree():
		return false
	await _press_pad(JOY_BUTTON_B)
	if not receipt.holdings_button.has_focus() or GameState.turn != turn:
		return false
	await _press_pad(JOY_BUTTON_DPAD_LEFT)
	if not receipt.details_button.has_focus():
		return false
	await _press_pad(JOY_BUTTON_A)
	if not main.modal_panel.is_visible_in_tree():
		return false
	await _press_pad(JOY_BUTTON_B)
	if not receipt.is_visible_in_tree() or not receipt.details_button.has_focus() or GameState.turn != turn:
		return false
	await _press_pad(JOY_BUTTON_DPAD_LEFT)
	return receipt.continue_button.has_focus()
