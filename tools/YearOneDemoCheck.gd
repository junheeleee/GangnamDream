extends "res://tools/FullStoryPolicyRun.gd"
## Fresh-title playback of the published year, including the two-page exit.

const FLAVOR = preload("res://systems/BuildFlavor.gd")
const FLOW = preload("res://systems/FullStoryFlow.gd")
var pages_read: Array[String] = []
var reloaded_closing := false
var closing_money: float

func _prepare_contract() -> bool:
	if not super():
		return false
	var locale := OS.get_environment("YEAR_ONE_CHECK_LOCALE")
	if not FLAVOR.is_year_one_demo() or locale not in LocaleManager.get_selectable_languages():
		_errors.append("year-one release configuration or locale missing")
		return false
	_profile["locale"] = locale
	return true

func _drive_main(main: Node) -> bool:
	if SceneTransition.card_blocks_input():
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
	pages_read.append(card.passage.text)
	var index := int(card.page_index)
	var button: Button = card.advance
	var device := OS.get_environment("YEAR_ONE_CHECK_CONFIRM")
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
		for pressed in [true, false]:
			var press := InputEventJoypadButton.new()
			press.button_index = JOY_BUTTON_A
			press.pressed = pressed
			Input.parse_input_event(press)
			await get_tree().process_frame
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
		if pages_read != [LocaleManager.ui("1년차 끝", "End of year one"), LocaleManager.ui("알 수 없는 번호 · 부재중 전화 1통", "Unknown number · 1 missed call")] or not finished.get("compatible", false) or not finished.get("year_one_finished", false) or state.completed_turns.size() != 48 or state.routine_receipts.has("49"):
			_fail("ending pages, final checkpoint or week limit differs")
			return false
		print("YEAR_ONE_DEMO_CHECK_OK locale=%s confirm=%s settled=48 opening49=0 resumed=1 pages=%s" % [LocaleManager.language, device, JSON.stringify(pages_read)])
		await _graceful_shutdown(0)
		return true
	_fail("did not return to the title after the player's last confirmation")
	return false
