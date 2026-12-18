extends "res://tools/FullGameRuntimeTrace.gd"
## Rendered branch comparisons use prepared story-entry saves, with ordinary inputs after entry.
const FLOW := preload("res://systems/FullStoryFlow.gd")
const OUT := preload("res://systems/LaterOutings.gd")
const MENU := preload("res://scenes/ui/FreeActivities.gd")
const CLICK_GUARD := preload("res://scenes/ui/ChoiceClickGuard.gd")
const CASES := [
	["fees", 54, "arc_y2_sangchul_source_review", 0],
	["coffee", 85, "arc_jiyeon_03_offer", 1],
	["pitch", 105, "arc_jaehyuk_03_pitch", -1],
	["ticket", 111, "arc_y3_jiyeon_departure", -1],
	["copy", 153, "arc_y4_three_promises", 2],
	["clinic", 164, "arc_y4_body_witness", 0],
	["soup", 200, "hyunsu_year5_call", 0],
	["ward", 216, "arc_endgame_sixmonths", 1],
]
var story: Control
var directory := OS.get_environment("LATER_OUTINGS_EVIDENCE")
var base_path := OS.get_environment("LATER_OUTINGS_BASE")
var lang := OS.get_environment("LATER_OUTINGS_LANGUAGE")
var pad := false

func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		push_error("LaterOutingsCheck requires the isolated QA bootstrap")
		get_tree().quit(2)
		return
	if directory.is_empty() or base_path.is_empty() or not FileAccess.file_exists(base_path):
		push_error("Set LATER_OUTINGS_EVIDENCE and LATER_OUTINGS_BASE (completed year-one save)")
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
	if not _missing_clues_stay_closed():
		push_error("LATER_OUTINGS_CHECK_FAIL missing clue")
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


func _pad(button: JoyButton, hold_seconds := 0.0) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		if down and hold_seconds > 0.0:
			await get_tree().create_timer(hold_seconds + 0.1).timeout


func _answer(index: int) -> void:
	# Repeated confirm presses extend the live dialogue guard. Let the
	# original burst expire, then query the buttons on the settled screen.
	await get_tree().create_timer(CLICK_GUARD.CONFIRM_PAUSE_SECONDS).timeout
	await get_tree().process_frame
	if not story._showing_choices:
		return
	for button in _visible_choice_buttons(story):
		if int(button.get_meta("choice_index")) != index:
			continue
		if pad:
			button.grab_focus()
			if button.has_focus():
				await _pad(JOY_BUTTON_A, float(button.get_meta("hold_choice_seconds", 0.0)))
		else:
			await _activate_button(button)
		return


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
	for frame in 240:
		if is_instance_valid(story._activities):
			await get_tree().create_timer(0.28).timeout
			break
		if not story._transitioning and not story._story_scene_transition_active and not story._typing and not is_instance_valid(story._time_card):
			break
		await get_tree().process_frame
	await get_tree().create_timer(0.22).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(directory.path_join(tag + ".png"))


func _case(row: Array) -> bool:
	var key := str(row[0])
	var id := str(row[2])
	SaveManager.clear_loaded_resume_context()
	GameState.start_new_game()
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base_path))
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
	var restored_coffee := false
	var saw_message := false
	var saw_thought := false
	for frame in 600:
		if key == "ticket" and not story._showing_choices:
			var source: int = story._story_source_paragraph_index(story._para_index)
			if source == 1 and story._name_panel.visible:
				saw_message = story._name_tag.text == ImageRegistry.get_person_info("jiyeon_normal").name
			if source == story._thought_source and story._name_panel.visible:
				saw_thought = story._name_tag.text.ends_with(story.MINJUN_THOUGHTS.data.label[lang])
		if story._available_outing() == key and story.can_manual_save_story() and not story._typing:
			break
		if is_instance_valid(story._interaction_beat):
			await _drive_story_beat(story._interaction_beat)
		elif story._showing_choices and int(row[3]) >= 0:
			if key == "coffee" and not restored_coffee:
				# A restored choice is on the final thought, not one page past it.
				if not await _save_and_resume(id):
					return false
				restored_coffee = true
				story._set_story_language("ko" if lang == "en" else "en")
				if story._name_panel.visible:
					return false
				story._set_story_language(lang)
			await _answer(int(row[3]))
		elif not story._showing_choices and not story._transitioning and not story._story_scene_transition_active:
			await _send_key(KEY_ENTER)
		await get_tree().create_timer(0.025).timeout
	if story._available_outing() != key:
		print("MISSING ", story._current.get("id"), " choice=",story._showing_choices," post=",story._pending_after_result," idx=",story._pending_result_choice_index)
		return false
	if key == "ticket" and not (saw_message and saw_thought):
		print("Missing incoming message or inner voice ",saw_message," ",saw_thought)
		return false
	if key == "coffee" and (not restored_coffee or not story._name_panel.visible \
			or story._name_tag.text != ImageRegistry.get_person_info("jiyeon_warm").name):
		print("Wrong café identity after choice restore ",story._name_tag.text)
		return false
	var context: Dictionary = story.build_save_resume_context()
	if context.is_empty() or not SaveManager.save_game(1, context):
		return false
	DirAccess.copy_absolute(SaveManager.slot_path(1), directory.path_join(key + "-before.json"))
	if not await _open(key):
		return false
	if key == "clinic" and not _clinic_companion():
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
		if old == 0 and not OUT.next_step(key).is_empty():
			await _close()
			await _drop()
			if not SaveManager.load_game(0) or OUT.stage(key) != old + 1:
				return false
			await _fixture(id)
			if not await _resume_open(key):
				return false
	if key == "clinic" and not _clinic_companion():
		return false
	await _capture(key + "-after")
	var end := OUT.stage(key)
	DirAccess.copy_absolute(SaveManager.slot_path(0), directory.path_join(key + "-after.json"))
	await _close()
	await _drop()
	if not SaveManager.load_game(0) or OUT.stage(key) != end or not is_equal_approx(cash, GameState.money):
		return false
	print("RELOAD ", key, " ", end, " cash=", cash)
	for acted in [false, true]:
		for answer in (3 if key == "ticket" else 1):
			if not await _follow(row, acted, answer):
				print("FOLLOW FAILED ", key, " acted=", acted, " answer=",answer)
				return false
	return true

func _clinic_companion() -> bool:
	var menu: Node = story._activities
	return is_instance_valid(menu.clerk) and menu.clerk.is_visible_in_tree() \
			and menu.clerk.texture != null and menu.clerk.texture.resource_path == ImageRegistry.get_portrait("daeun_hometown_worried") \
			and menu.outing_panel.texture != null and menu.outing_panel.texture.resource_path == ImageRegistry.get_background("hospital") \
			and BGMPlayer._current_ambience_key == "hospital"


func _resume_open(key: String) -> bool:
	for frame in 200:
		if story.can_manual_save_story() and story._available_outing() == key:
			return await _open(key)
		await get_tree().process_frame
	return false

func _pick(idx: int) -> bool:
	for frame in 700:
		if story._pending_after_result:
			return story._pending_result_choice_index == idx
		if is_instance_valid(story._interaction_beat):
			await _drive_story_beat(story._interaction_beat)
		elif story._showing_choices:
			await _answer(idx)
		elif not story._transitioning and not story._story_scene_transition_active:
			await _send_key(KEY_ENTER)
		await get_tree().create_timer(0.025).timeout
	return false

func _save_and_resume(id: String) -> bool:
	for frame in 180:
		if story.can_manual_save_story() and not story._typing:
			break
		await get_tree().process_frame
	var context: Dictionary = story.build_save_resume_context()
	if context.is_empty() or not SaveManager.save_game(2, context):
		return false
	await _drop()
	if not SaveManager.load_game(2):
		return false
	await _fixture(id)
	return true


func _departure_line(at_station: bool, answer: int) -> bool:
	if not story._pending_after_result or story._pending_result_choice_index != answer:
		return false
	if story._current_presentation.get("channel") != ("in_person" if at_station else "message") \
			or story._portrait_remote_inset == at_station or story._communication_badge.visible == at_station:
		return false
	var source: int = story._story_source_paragraph_index(story._para_index)
	if at_station or source > 0:
		return not story._name_panel.visible
	return story._name_panel.visible and story._name_tag.text == LocaleManager.localize_player_name(GameState.player_name)


func _verify_departure(acted: bool, answer: int) -> bool:
	if not _departure_line(acted, answer):
		return false
	if not await _save_and_resume(OUT.JIYEON_DEPARTURE) or not _departure_line(acted, answer):
		return false
	for locale in ["ko" if lang == "en" else "en", lang]:
		story._set_story_language(locale)
		await get_tree().process_frame
		if LocaleManager.language != locale or not _departure_line(acted, answer):
			return false
	if not acted:
		# The reply and subsequent narration must not inherit the sender's name.
		for frame in 80:
			if story._story_source_paragraph_index(story._para_index) == 2:
				return _departure_line(false, answer)
			await _send_key(KEY_ENTER)
			await get_tree().create_timer(0.05).timeout
			if not _departure_line(false, answer):
				return false
		return false
	return true


func _at_home_after_pitch() -> bool:
	return story._is_m27_pitch_home_result() and not story._current_uses_cg \
		and story._event_background_id == story._resolve_story_background_id("current_housing") \
		and not story._portrait_frame.visible and not story._name_panel.visible


func _verify_pitch_cut(tag: String) -> bool:
	var cut: int = story._result_location_cut_page
	if cut < 1 or story._is_m27_pitch_home_result() or not story._current_uses_cg:
		return false
	for frame in 80:
		if story._para_index >= cut:
			break
		await _send_key(KEY_ENTER)
		await get_tree().create_timer(0.05).timeout
	if story._para_index != cut or not _at_home_after_pitch():
		return false
	await _capture(tag + "-home")
	if not await _save_and_resume("arc_jaehyuk_03_pitch") or not _at_home_after_pitch():
		return false
	for locale in ["ko" if lang == "en" else "en", lang]:
		story._set_story_language(locale)
		await get_tree().process_frame
		if LocaleManager.language != locale or not _at_home_after_pitch():
			return false
	return true


func _follow(row: Array, acted: bool, answer: int) -> bool:
	var key := str(row[0])
	var filename := key + ("-after.json" if acted else "-before.json")
	var slot := 0 if acted else 1
	if DirAccess.copy_absolute(directory.path_join(filename), SaveManager.slot_path(slot)) != OK or not SaveManager.load_game(slot):
		return false
	var id := str(row[2])
	var suffix := "-acted" if acted else "-skipped"
	if key in ["ticket", "pitch"]:
		await _fixture(id)
		var idx := answer if key == "ticket" else 2
		if not await _pick(idx):
			return false
		var result_text := _runtime_story_pages(story)
		var expected := OUT.line("gate_text_" + str(answer) if key == "ticket" else "pitch_home")
		print("FOLLOW ",key,suffix," ",result_text)
		await _capture(key + suffix + ("" if answer == 0 else str(answer)))
		if key == "ticket" and not await _verify_departure(acted, answer):
			return false
		if key == "pitch" and not await _verify_pitch_cut(key + suffix):
			print("Pitch cut failed page=",story._para_index," cut=",story._result_location_cut_page," background=",story._event_background_id)
			return false
		await _drop()
		return result_text.contains(expected) == acted
	if key == "clinic":
		return (OUT.stage(key) == 1) == acted and GameState.flags.get("arc_y4_body_chose_care", false)
	SaveManager.clear_loaded_resume_context()
	if not FLOW.close_result(id, int(row[3]), GameState.is_expression_choice(DataRegistry.find_event(id).choices[int(row[3])])) or not FLOW.close_chain():
		print("chain refused ", FLOW.snapshot().chain)
		return false
	var dates := {"coffee": 88, "fees": 78, "copy": 177, "soup": 209, "ward": 217}
	var ids := {"coffee": "arc_34_two_years_in", "fees": "arc_y2_sangchul_chosen_door",
		"copy": "arc_y4_borrowed_name_self", "soup": OUT.Y5.GUKBAP, "ward": OUT.Y5.TRAY}
	while GameState.turn < dates[key]:
		var previous := int(GameState.turn)
		if not FLOW.apply_background_for_turn(previous):
			return false
		GameState.advance_calendar()
		if not FLOW.complete_turn(previous):
			return false
	if key in ["soup", "ward"]:
		var scheduled := OUT.Y5.scheduled(GameState.turn, false)
		print("FOLLOW ",key,suffix," W",GameState.turn," event=",scheduled)
		if not acted:
			return scheduled != ids[key]
		if scheduled != ids[key]:
			return false
	if not FLOW.begin_chain([ids[key]]):
		return false
	await _fixture(ids[key])
	if key in ["soup", "ward"] and (not story._appointment_in_progress() or story._activities_button.visible):
		return false
	if key == "soup" and not _runtime_story_pages(story).contains(OUT.line("soup_table")):
		return false
	if key == "coffee":
		if not await _pick(0):
			return false
		for frame in 400:
			if story._para_index >= story._paragraphs.size() - 1 and not story._typing:
				break
			await _send_key(KEY_ENTER)
			await get_tree().create_timer(0.035).timeout
		if (story._available_outing() == "coffee") != acted:
			return false
		if acted:
			if not await _resume_open(key):
				return false
			await _press(story._activities.outing_page.get_node("visit_coffee"))
			if OUT.stage(key) != 3:
				return false
			print("FOLLOW coffee ", OUT.page(key))
			await _capture("coffee-meeting")
			await _close()
	elif key == "fees":
		if not await _pick(0) or _runtime_story_pages(story).contains(OUT.line("fee_answer")) != acted:
			return false
	elif key == "copy":
		if _runtime_story_pages(story).contains(OUT.line("copy_compare")) != acted:
			return false
	await _capture(key + suffix)
	await _drop()
	print("FOLLOW ", key, suffix," W",GameState.turn," ",ids[key])
	return true

func _missing_clues_stay_closed() -> bool:
	GameState.start_new_game()
	for entry in [[54, "arc_y2_sangchul_source_review", 2], [85, "arc_jiyeon_03_offer", 0],
			[153, "arc_y4_three_promises", 0], [164, "arc_y4_body_witness_hyunsu", 0],
			[164, "arc_y4_body_witness", 1], [200, "hyunsu_year5_call", 0], [216, "arc_endgame_sixmonths", 0]]:
		GameState.turn = entry[0]
		if not OUT.available(entry[1], false, true, entry[2], true).is_empty():
			return false
	GameState.turn = 48
	if not OUT.available("arc_y2_sangchul_source_review", false, true, 0, true).is_empty():
		return false
	print("ABSENT clues and first-year boundary: 8 closed")
	return true
