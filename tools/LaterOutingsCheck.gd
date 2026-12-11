extends "res://tools/FullGameRuntimeTrace.gd"
## Rendered branch comparisons use prepared story-entry saves, with ordinary inputs after entry.
const FLOW := preload("res://systems/FullStoryFlow.gd")
const OUT := preload("res://systems/LaterOutings.gd")
const MENU := preload("res://scenes/ui/FreeActivities.gd")
const CASES := [
	["fees", 54, "arc_y2_sangchul_source_review", 0],
	["coffee", 85, "arc_jiyeon_03_offer", 1],
	["pitch", 105, "arc_jaehyuk_03_pitch", -1],
	["ticket", 125, "arc_y3_jiyeon_departure", -1],
	["copy", 153, "arc_y4_three_promises", 2],
	["clinic", 164, "arc_y4_body_witness", 0],
	["soup", 200, "hyunsu_year5_call", 0],
	["ward", 216, "arc_endgame_sixmonths", 1],
]
var story: Control
var directory := OS.get_environment("LATER_OUTINGS_EVIDENCE")
var lang := OS.get_environment("LATER_OUTINGS_LANGUAGE")
var pad := false

func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_") or directory.is_empty():
		get_tree().quit(2)
		return
	if lang.is_empty():
		lang = "ko"
	pad = OS.get_environment("LATER_OUTINGS_PAD") == "1"
	directory = directory.path_join(lang)
	DirAccess.make_dir_recursive_absolute(directory)
	_set_language(lang)
	for row in CASES:
		if not await _case(row):
			push_error("LATER_OUTINGS_CHECK_FAIL %s %s stage=%s" % [str(row), lang, str(GameState.flags.get(OUT.STATE, {}))])
			get_tree().quit(1)
			return
	print("LATER_OUTINGS_CHECK_OK ", lang)
	await _graceful_shutdown(0)


func _fixture(event_id: String) -> void:
	GameState.pending_story_queue = [event_id]
	GameState.story_return_scene = "res://scenes/MainGame.tscn"
	story = load("res://scenes/StoryMode.tscn").instantiate()
	add_child(story)
	await get_tree().process_frame
	await get_tree().process_frame
	story._set_auto_mode(false, false, false)


func _drop() -> void:
	story.queue_free()
	await get_tree().process_frame


func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame


func _press(button: Button) -> void:
	button.grab_focus()
	await get_tree().process_frame
	if pad:
		await _pad(JOY_BUTTON_A)
	else:
		await _send_key(KEY_ENTER)


func _open(key: String) -> bool:
	if pad:
		await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	else:
		await _send_key(KEY_E)
	var menu: Node = story._activities
	if not is_instance_valid(menu):
		print("NO MENU ", story._available_outing(), " save=", story.can_manual_save_story(), " label=",story._activities_button.text)
		return false
	if not is_instance_valid(menu.outing_panel) and menu.buttons.has(key):
		await _press(menu.buttons[key])
	return is_instance_valid(menu.outing_panel)


func _close() -> void:
	if pad:
		await _pad(JOY_BUTTON_B)
	else:
		await _send_key(KEY_ESCAPE)
	await get_tree().process_frame


func _capture(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(tag + ".png"))


func _case(row: Array) -> bool:
	var key := str(row[0])
	var id := str(row[2])
	SaveManager.clear_loaded_resume_context()
	GameState.start_new_game()
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("LATER_OUTINGS_BASE")))
	GameState.load_from_dict(base.state)
	while GameState.turn < int(row[1]):
		var previous := int(GameState.turn)
		if not FLOW.apply_background_for_turn(previous):
			print("calendar stopped before ", previous)
			return false
		GameState.advance_calendar()
		if not FLOW.complete_turn(previous):
			return false
	if not FLOW.begin_chain([id]):
		return false
	GameState.turn = int(row[1])
	if key == "clinic":
		GameState.flags["daeun_romance_started"] = true
	if key == "ward":
		GameState.flags["father_crisis_stabilized"] = true
	if key == "soup":
		GameState.flags["hyunsu_reconnected"] = true
	await _fixture(id)
	for frame in 600:
		if story._available_outing() == key and story.can_manual_save_story() and not story._typing:
			break
		if is_instance_valid(story._interaction_beat):
			await _drive_story_beat(story._interaction_beat)
		elif story._showing_choices and int(row[3]) >= 0:
			for button in _visible_choice_buttons(story):
				if button.get_meta("choice_index") == row[3]:
					await _activate_button(button)
					break
		elif not story._showing_choices and not story._transitioning and not story._story_scene_transition_active:
			await _send_key(KEY_ENTER)
		await get_tree().create_timer(0.025).timeout
	if story._available_outing() != key:
		print("MISSING ", story._current.get("id"), " choice=",story._showing_choices," post=",story._pending_after_result," idx=",story._pending_result_choice_index)
		return false
	var context: Dictionary = story.build_save_resume_context()
	if context.is_empty() or not SaveManager.save_game(1, context):
		return false
	DirAccess.copy_absolute(SaveManager.slot_path(1), directory.path_join(key + "-before.json"))
	if not await _open(key):
		return false
	await _capture(key + "-preview")
	await _close()
	if OUT.stage(key) != 0 or is_instance_valid(story._activities):
		return false
	await _drop()
	if not SaveManager.load_game(1) or OUT.stage(key) != 0:
		return false
	await _fixture(id)
	for frame in 180:
		if story.can_manual_save_story() and story._available_outing() == key:
			break
		await get_tree().process_frame
	if not await _open(key):
		return false
	var cash := float(GameState.money)
	while not OUT.next_step(key).is_empty():
		var old := OUT.stage(key)
		var menu: Node = story._activities
		var step := OUT.next_step(key)
		var button := menu.outing_page.get_node_or_null(step) as Button
		if not is_instance_valid(button):
			return false
		await _press(button)
		if OUT.stage(key) != old + 1 or menu.save_warning.visible:
			return false
		print("INPUT ", key, " ", step, " -> ", OUT.page(key))
	await _capture(key + "-after")
	var end := OUT.stage(key)
	DirAccess.copy_absolute(SaveManager.slot_path(0), directory.path_join(key + "-after.json"))
	await _close()
	await _drop()
	if not SaveManager.load_game(0) or OUT.stage(key) != end or not is_equal_approx(cash, GameState.money):
		return false
	print("RELOAD ", key, " ", end, " cash=", cash)
	return true
