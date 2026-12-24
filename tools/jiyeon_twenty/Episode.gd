extends "res://scenes/StoryMode.gd"
## Standalone reading of Jiyeon's second-year encounter. No retail calendar or save slots.
const INVITATION := preload("res://locale/twenty_window.json")
const FIRST := "arc_y2_twenty_signal"
const BUS := "arc_y2_twenty_bus"
const WINDOW := "arc_y1_jiyeon_last_table"
var _visited: Array[String] = []
var _offers := {}
var _sound_log := {}
var _picks := {}
var _ending_cut := false
var _cut_language := ""


func _ready() -> void:
	var slot := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	_cut_language = OS.get_environment("TWENTY_LANG")
	if not slot.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file() != slot \
			or _cut_language not in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		push_error("Launch via tools/jiyeon_twenty/play.py in isolated storage.")
		get_tree().quit(1)
		return
	LocaleManager.set_language(_cut_language)
	SaveManager.clear_loaded_resume_context()
	if OS.has_environment("TWENTY_NAME"):
		GameState.start_new_game(OS.get_environment("TWENTY_NAME"))
	else:
		GameState.start_new_game()
	GameState.money = OS.get_environment("TWENTY_CASH").to_int()
	_set_week(63)
	BGMPlayer.start()
	for step in ["arc_y2_twenty_message", BUS]:
		var event: Dictionary = DataRegistry.find_event(step)
		var full_name := LocaleManager.localize_player_name(GameState.player_name)
		for n in [0, 2] if step == BUS else [0, 1]:
			if not full_name in _fmt(event.choices[n].result_text):
				push_error("Wrong introduction " + step)
				get_tree().quit(1)
				return
	GameState.pending_story_queue = [FIRST]
	GameState.returning_from_story = false
	super._ready()
	if OS.has_environment("TWENTY_ANSWERS"):
		_picks = JSON.parse_string(OS.get_environment("TWENTY_ANSWERS"))
		_drive.call_deferred()


func _set_week(week: int) -> void:
	GameState.turn = week
	GameState.year = 2027
	GameState.month = 1 + ((week - 1) % 48) / 4
	GameState.week_of_month = 1 + ((week - 1) % 4)


func _load_next_event():
	if not _queue.is_empty():
		var key := str(_queue.front())
		_visited.append(key)
		var event: Dictionary = DataRegistry.find_event(key)
		if event.is_empty() or (_visited.size() == 1 and OS.has_environment("TWENTY_NAME") \
				and not OS.get_environment("TWENTY_NAME") in _fmt(event.description)):
			push_error("Missing cut or wrong player name in " + key)
			get_tree().quit(1)
			return
	super._load_next_event()


func _finish_all(_dropped_casino_root: bool = false):
	if _ending_cut:
		return
	if GameState.flags.get("twenty_inflated", false) and BUS not in _visited:
		_set_week(74)
		# The fixture may model intervening bills. Never give back spent cash.
		if OS.has_environment("TWENTY_SUMMER"):
			GameState.money = OS.get_environment("TWENTY_SUMMER").to_int()
		_queue.push_back(BUS)
		_load_next_event.call_deferred()
		return
	if GameState.flags.get("jiyeon_kept_cafe_appointment", false) and WINDOW not in _visited:
		_set_week(GameState.turn + 1)
		_queue.push_back(WINDOW)
		_load_next_event.call_deferred()
		return
	_ending_cut = true
	var decisions := []
	for row in GameState.event_log:
		decisions.append([row.event_id, row.choice_index, row.turn])
	print("TWENTY_RESULT ", JSON.stringify({"visits": _visited, "answers": decisions, "offers": _offers,
		"lang": LocaleManager.language, "sound": _sound_log, "money": GameState.money, "flags": GameState.flags,
		"affinity": GameState.cast.get("jiyeon", {}).get("affinity", 0)}))
	_transitioning = true
	_end_reading.call_deferred()


func _end_reading() -> void:
	var tree := get_tree()
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(tree)
	tree.quit()


func _drive() -> void:
	var preview := OS.get_environment("TWENTY_CAPTURE")
	var pages := {}
	for frame in 7000:
		await get_tree().process_frame
		if _ending_cut:
			return
		if _transitioning or _story_scene_transition_active or _current.is_empty():
			continue
		if not _showing_choices:
			if not _typing and _body_lbl.is_visible_in_tree() and not _body_lbl.text.is_empty():
				var tag := "%s_%d" % [_current.id, _para_index]
				if not _pending_after_result and not pages.has(tag):
					pages[tag] = true
					if not preview.is_empty() and _para_index == 2:
						await get_tree().create_timer(0.5).timeout
						await RenderingServer.frame_post_draw
						if get_viewport().get_texture().get_image().save_png(preview.path_join(tag + ".png")) != OK:
							get_tree().quit(1)
							return
				if _body_lbl.get_content_height() > _body_lbl.size.y + 2 or "{name}" in _body_lbl.text:
					push_error("Unfitted text at %s (%s/%s): %s" % [tag, _body_lbl.get_content_height(), _body_lbl.size.y, _body_lbl.text])
					get_tree().quit(1)
					return
			_on_advance()
			continue
		var key: String = _current.id
		if _offers.has(key):
			continue
		await get_tree().create_timer(0.35).timeout
		var options := []
		var pick: Button
		for node in _choice_box.find_children("*", "Button", true, false):
			if node.is_visible_in_tree() and not node.disabled and node.has_meta("choice_index"):
				var n := int(node.get_meta("choice_index"))
				options.append(n)
				if n == _picks.get(key, -1):
					pick = node
		if not is_instance_valid(pick):
			push_error("Choice missing at %s: %s" % [key, options])
			get_tree().quit(1)
			return
		if key == WINDOW:
			var invitation := str(INVITATION.data.message[_cut_language])
			var matched := false
			for label in _decision_phone.find_children("*", "Label", true, false):
				if label.text == invitation:
					matched = label.is_visible_in_tree() and label.get_global_rect().end.y <= pick.get_global_rect().position.y
			if not matched:
				push_error("The new invitation was missing or crossed the reply rail.")
				get_tree().quit(1)
				return
		_sound_log[key] = [BGMPlayer._current_ambience_key, AudioManager._story_audio_seen.keys()]
		_offers[key] = options
		pick.grab_focus()
		if not preview.is_empty():
			await RenderingServer.frame_post_draw
			if get_viewport().get_texture().get_image().save_png(preview.path_join(key + ".png")) != OK:
				get_tree().quit(1)
				return
		pick.pressed.emit()
	push_error("Reading stalled at %s, paragraph %d" % [_current.get("id", ""), _para_index])
	get_tree().quit(1)
