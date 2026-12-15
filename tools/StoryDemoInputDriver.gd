extends Node
## Observe real demo controls and send raw device events. The product owns the
## schedule, choices, settlement and scene transitions.
const TITLE := "res://playtests/order124/StoryChoiceM1M6Playtest.tscn"
const STORY := "res://scenes/StoryMode.tscn"
const RULES: JSON = preload("res://content/meta/hands_on_beats.json")
const FLAVOR := preload("res://systems/BuildFlavor.gd")
var device := OS.get_environment("STORY_DEMO_INPUT_DEVICE")
const CAFE_CHOICES := {"peek": 0, "resume": 1, "leave": 2}
var cafe := OS.get_environment("STORY_DEMO_INPUT_CAFE")
var chronology: Array[String] = []
var event_turns := {}
var completed := {}
var attached := {}
var started := false
var last_event := ""
var failed := false

func _ready() -> void:
	if cafe.is_empty():
		cafe = "peek"
	if not CAFE_CHOICES.has(cafe) or FLAVOR.build_flavor_id() != "demo" or device not in ["keyboard", "pad", "mouse"]:
		_fail("expected demo flavor and a physical input event type")
		return
	get_tree().node_added.connect(_inspect_node)
	call_deferred("_run")


func _inspect_node(node: Node) -> void:
	var script: Script = node.get_script()
	if node.scene_file_path == "res://scenes/MainGame.tscn" or (script and "SeoulCycleBoard" in script.resource_path):
		_fail("weekly board or MainGame opened: " + node.scene_file_path)


func _fail(message: String) -> void:
	if not failed:
		failed = true
		push_error("STORY_DEMO_INPUT_FAIL " + message)
		get_tree().quit(1)


func _input_button(key: Key, joy: JoyButton, seconds := 0.0) -> void:
	for down in [true, false]:
		var event: InputEvent
		if device == "pad":
			var pad_event := InputEventJoypadButton.new()
			pad_event.device = 0
			pad_event.button_index = joy
			pad_event.pressed = down
			event = pad_event
		else:
			var key_event := InputEventKey.new()
			key_event.keycode = key
			key_event.physical_keycode = key
			key_event.pressed = down
			event = key_event
		Input.parse_input_event(event)
		await get_tree().process_frame
		if down and seconds > 0:
			await get_tree().create_timer(seconds).timeout


func _mouse_button(point: Vector2, down: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = point
	mouse.global_position = point
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = down
	get_viewport().push_input(mouse, true)
	await get_tree().process_frame


func _click(point: Vector2, seconds := 0.0) -> void:
	await _mouse_button(point, true)
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout
	await _mouse_button(point, false)


func _drag_page(center: Vector2) -> void:
	var delta := Vector2(get_viewport().get_visible_rect().size.x * 0.6, 0.0)
	var start := center - delta * 0.5
	await _mouse_button(start, true)
	var move := InputEventMouseMotion.new()
	move.position = start + delta
	move.global_position = move.position
	move.relative = delta
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(move, true)
	await _mouse_button(move.position, false)


func _activate(button: Button, seconds := 0.0) -> void:
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		return
	if device == "mouse":
		await _click(button.get_global_rect().get_center(), seconds)
		return
	if button.has_meta("choice_display_num"):
		# Exercise the actual initial focus and every intervening step. A direct
		# grab would let an unreachable second or third answer pass the test.
		var target := int(button.get_meta("choice_display_num"))
		for step in range(1, target):
			var current := get_viewport().gui_get_focus_owner()
			if current == null or current.get_meta("choice_display_num", -1) != step:
				_fail("unexpected story focus at %s, expected answer %d" % [last_event, step])
				return
			await _input_button(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
		if not is_instance_valid(button) or not button.has_focus():
			_fail("could not reach answer %d in %s" % [target, last_event])
			return
	else:
		button.grab_focus()
	await _input_button(KEY_ENTER, JOY_BUTTON_A, seconds)


func _run() -> void:
	var began := Time.get_ticks_msec()
	while not failed and Time.get_ticks_msec() - began < 300000:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if not is_instance_valid(scene):
			continue
		match scene.scene_file_path:
			TITLE:
				if not scene.get_meta("story_demo_public", false):
					_fail("non-public controller")
					return
				var reading := scene.get_node_or_null("YearOneReading")
				if is_instance_valid(reading):
					if not reading.advance.disabled:
						if reading.page_index == 0:
							print("STORY_DEMO_QUIET month=", reading.get_meta("breather_month"), " week=", GameState.turn)
						await _activate(reading.advance)
					continue
				var screen: String = scene.qa_screen()
				if screen == "recap":
					await _finish(scene)
					return
				var button := get_viewport().gui_get_focus_owner() as Button
				if not started:
					for candidate: Button in scene.find_children("*", "Button", true, false):
						if candidate.is_visible_in_tree() and candidate.name == "StartNew":
							started = true
							await _activate(candidate)
							break
				elif is_instance_valid(button):
					await _activate(button)
			STORY:
				if not started:
					_fail("StoryMode entered before the title button")
					return
				await _story(scene)
			_:
				_fail("unexpected scene: " + scene.scene_file_path)
	_fail("timed out at " + last_event)


func _story(scene: Node) -> void:
	if is_instance_valid(scene.get("_time_card")) or float(scene.get("_scene_end_remaining")) > 0.0:
		return
	var current: Dictionary = scene.get("_current")
	var event := str(current.get("id", ""))
	if last_event != event and not event.is_empty():
		last_event = event
		chronology.append(event)
		event_turns[event] = GameState.turn
		print("STORY_DEMO_INPUT_EVENT ", event, " turn=", GameState.turn)
	var beat := scene.get("_interaction_beat") as Control
	if is_instance_valid(beat):
		await _operate(beat, event)
		return
	if scene.get("_transitioning") or scene.get("_direction_hold_active") or scene.get("_story_scene_transition_active"):
		return
	var tutorial := scene.get("_tutorial_popup") as Control
	if is_instance_valid(tutorial):
		for button: Button in tutorial.find_children("*", "Button", true, false):
			if button.is_visible_in_tree() and not button.disabled:
				await _activate(button)
				return
	if scene.get("_showing_choices"):
		# Stop advancing prose while the answers appear. Recheck the scene
		# before pressing anything in case a timed choice has already resolved.
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(scene) or scene != get_tree().current_scene or not scene.get("_showing_choices"):
			return
		var index := 1 if event == "arc_temptation_01" else 0
		if event == "cafe_00":
			index = CAFE_CHOICES[cafe]
		var box: Control = scene.get("_choice_box")
		for button: Button in box.find_children("*", "Button", true, false):
			if button.get_meta("choice_index", -1) == index and button.is_visible_in_tree() and not button.disabled:
				var hold := float(button.get_meta("hold_choice_seconds", 0.0))
				await _activate(button, hold + 0.15 if hold > 0 else 0.0)
				if hold > 0 and GameState.event_log.any(func(row): return row.get("event_id") == event and row.get("choice_index") == index):
					for rule: Dictionary in RULES.data:
						if rule.event_id == event and rule.kind == "hold":
							completed[rule.id] = true
				return
		return
	if device == "mouse":
		await _click(get_viewport().get_visible_rect().size * Vector2(0.35, 0.46))
	else:
		await _input_button(KEY_ENTER, JOY_BUTTON_A)


func _operate(beat: Control, event: String) -> void:
	if bool(beat.get("_done")):
		return
	var kind: String = beat.get_script().resource_path.get_file()
	var row := {}
	for rule: Dictionary in RULES.data:
		if rule.event_id == event and rule.kind != "hold":
			if rule.kind == "feed" and rule.params.get("delete", false) != beat.get("params").get("delete", false):
				continue
			row = rule
			break
	if row.is_empty():
		_fail("unregistered interaction: " + event)
		return
	if not attached.has(beat.get_instance_id()):
		attached[beat.get_instance_id()] = true
		beat.connect("completed", func(_value):
			completed[row.id] = true
			print("STORY_DEMO_INPUT_BEAT ", row.id), CONNECT_ONE_SHOT)
	var center := get_viewport().get_visible_rect().size * 0.5
	match kind:
		"PinPadBeat.gd":
			var keys: Dictionary = beat.get("_keys")
			for digit in 4:
				await _activate(keys["1"])
			await _activate(keys["ok"])
		"TraceWriteBeat.gd", "ScanBeat.gd":
			if device == "mouse":
				await _drag_page(center)
			else:
				await _input_button(KEY_ENTER, JOY_BUTTON_A, 3.0)
		"TypeReplyBeat.gd":
			var send := beat.get("_send") as Button
			if device == "mouse":
				if send.disabled:
					await _click(Vector2(32, 64))
				else:
					await _activate(send, 1.0)
			else:
				await _input_button(KEY_ENTER, JOY_BUTTON_A, 1.0 if not send.disabled else 0.0)
		"FeedBeat.gd":
			var hold := 1.5 if row.params.get("delete", false) else 0.0
			if device == "mouse":
				await _click(center, hold)
			else:
				await _input_button(KEY_ENTER, JOY_BUTTON_A, hold)
		_:
			_fail("unknown control: " + kind)


func _finish(scene: Node) -> void:
	var snapshot: Dictionary = scene.qa_session_snapshot()
	var missing: Array[String] = []
	var errors: Array[String] = []
	for rule: Dictionary in RULES.data:
		if rule.event_id == "cafe_listen_01" and cafe != "peek":
			if completed.has(rule.id):
				errors.append("folder opened on " + cafe)
			continue
		var required := int(rule.get("month") if rule.get("month") != null else 1) <= 6
		required = required or (rule.hook == "before_choices" and rule.choices.is_empty() and chronology.has(rule.event_id))
		if required and not completed.has(rule.id):
			missing.append(rule.id)
	var previous := -1
	for id in ["story_pressure", "v2_hanbit_interview", "cafe_00", "v2_hanbit_offer_message"]:
		var position := chronology.find(id)
		if position <= previous or chronology.count(id) != 1:
			errors.append("missing, duplicated, or out of sequence: " + str(id))
		previous = position
	if event_turns.get("story_pressure") != 1 or event_turns.get("v2_hanbit_offer_message") != 17:
		errors.append("Hanbit opening or W17 offer moved")
	var interview := int(event_turns.get("v2_hanbit_interview", 0))
	if interview < 5 or interview > 7 or event_turns.get("arc_temptation_fallout") != 8:
		errors.append("interview and W8 choice require separate weeks in M02")
	var visit := int(event_turns.get("cafe_00", 0))
	if visit < 9 or visit > 12 or visit != event_turns.get("v2_gangnam_receipt_walk", 12):
		errors.append("cafe visit must follow the M03 walk in the same week or fall on W12")
	for folder_event in ["cafe_listen_01", "cafe_peek_01"]:
		if chronology.count(folder_event) != (1 if cafe == "peek" else 0):
			errors.append("unexpected folder path " + folder_event)
	if cafe == "resume" and chronology.count("cafe_mind_01") != 1:
		errors.append("resume selection did not reach its authored result")
	print("STORY_DEMO_INPUT_RECAP device=%s cafe=%s weeks=%s settlements=%s completed=%s missing=%s errors=%s" % [
		device, cafe, snapshot.get("elapsed_weeks"), snapshot.get("monthly_pressure_count"), completed.keys(), missing, errors])
	await scene.call("_stop_smoke_audio", true)
	await get_tree().process_frame
	await get_tree().process_frame
	if not started or snapshot.get("elapsed_weeks") != 24 or snapshot.get("monthly_pressure_count") != 6 or not missing.is_empty() or not errors.is_empty():
		_fail("incomplete M01–M06 input coverage: %s %s" % [missing, errors])
		return
	print("STORY_DEMO_INPUT_OK ", device)
	get_tree().quit()
