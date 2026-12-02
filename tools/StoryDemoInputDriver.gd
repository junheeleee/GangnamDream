extends Node
## Observe real demo controls and send raw device events. The product owns the
## schedule, choices, settlement and scene transitions.
const TITLE := "res://playtests/order124/StoryChoiceM1M6Playtest.tscn"
const STORY := "res://scenes/StoryMode.tscn"
const RULES: JSON = preload("res://content/meta/hands_on_beats.json")
const FLAVOR := preload("res://systems/BuildFlavor.gd")
var device := OS.get_environment("STORY_DEMO_INPUT_DEVICE")
var completed := {}
var attached := {}
var started := false
var last_event := ""
var failed := false

func _ready() -> void:
	if FLAVOR.build_flavor_id() != "demo" or device not in ["keyboard", "pad"]:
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


func _activate(button: Button, seconds := 0.0) -> void:
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:
		return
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
				var screen: String = scene.qa_screen()
				if screen == "recap":
					await _finish(scene)
					return
				var button := get_viewport().gui_get_focus_owner() as Button
				if not started:
					for candidate: Button in scene.find_children("*", "Button", true, false):
						if candidate.is_visible_in_tree() and candidate.text in ["처음부터", "Start new"]:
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
	var current: Dictionary = scene.get("_current")
	var event := str(current.get("id", ""))
	if last_event != event and not event.is_empty():
		last_event = event
		print("STORY_DEMO_INPUT_EVENT ", event)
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
		var index := 1 if event == "arc_temptation_01" else 0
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
	match kind:
		"PinPadBeat.gd":
			var keys: Dictionary = beat.get("_keys")
			for digit in 4:
				await _activate(keys["1"])
			await _activate(keys["ok"])
		"TraceWriteBeat.gd", "ScanBeat.gd":
			await _input_button(KEY_RIGHT, JOY_BUTTON_A, 3.0)
		"TypeReplyBeat.gd":
			var send := beat.get("_send") as Button
			await _input_button(KEY_ENTER, JOY_BUTTON_A, 1.0 if not send.disabled else 0.0)
		"FeedBeat.gd":
			await _input_button(KEY_ENTER, JOY_BUTTON_A, 1.5 if row.params.get("delete", false) else 0.0)
		_:
			_fail("unknown control: " + kind)


func _finish(scene: Node) -> void:
	var snapshot: Dictionary = scene.qa_session_snapshot()
	var missing: Array[String] = []
	for rule: Dictionary in RULES.data:
		if int(rule.get("month") if rule.get("month") != null else 1) <= 6 and not completed.has(rule.id):
			missing.append(rule.id)
	print("STORY_DEMO_INPUT_RECAP device=%s weeks=%s settlements=%s completed=%s missing=%s" % [
		device, snapshot.get("elapsed_weeks"), snapshot.get("monthly_pressure_count"), completed.keys(), missing])
	await scene.call("_stop_smoke_audio", true)
	await get_tree().process_frame
	await get_tree().process_frame
	if not started or snapshot.get("elapsed_weeks") != 24 or snapshot.get("monthly_pressure_count") != 6 or not missing.is_empty():
		_fail("incomplete M01–M06 input coverage: " + str(missing))
		return
	print("STORY_DEMO_INPUT_OK ", device)
	get_tree().quit()
