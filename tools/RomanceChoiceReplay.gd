extends "res://tools/FullStoryPolicyRun.gd"

## Restore a real choice-phase slot. Change one offered input and read the next
## three complete narrative scenes with the same subsequent input policy.

var moments: Array[Dictionary] = []
var decisions: Array[Dictionary] = []
var root_offer: Array[int] = []
var root_picked := -1
var fork_id := ""
var finished := false

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	var source := OS.get_environment("ROMANCE_SOURCE_SAVE")
	var slot := ProjectSettings.globalize_path(SaveManager.slot_path(8))
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		push_error("Romance replay requires isolated StoryNameplateBootstrap storage.")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(slot.get_base_dir())
	if DirAccess.copy_absolute(source, slot) != OK or not SaveManager.load_game(8):
		_done("failed to restore the original slot")
		return
	_profile_id = OS.get_environment("ROMANCE_PROFILE")
	var profiles: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://tools/full_story_policy_profiles.json"))
	for row: Dictionary in profiles["profiles"]:
		if str(row.get("id", "")) == _profile_id:
			_profile = row
	if _profile.is_empty():
		_done("missing profile")
		return
	_set_language(OS.get_environment("ROMANCE_LANGUAGE") if OS.has_environment("ROMANCE_LANGUAGE") else "ko")
	seed(int(_profile["seed"]))
	var context := SaveManager.peek_loaded_resume_context()
	fork_id = str(context.get("event_id", ""))
	if fork_id.is_empty() or context.get("phase") != "choices":
		_done("slot is not at a player choice")
		return
	var scene: Node = load(SaveManager.loaded_scene_path()).instantiate()
	get_tree().root.add_child.call_deferred(scene)
	await get_tree().process_frame
	get_tree().current_scene = scene
	for _step in range(MAX_DRIVER_STEPS):
		await get_tree().create_timer(0.008).timeout
		if finished:
			return
		if _fatal:
			_done(str(_errors))
			return
		var current := get_tree().current_scene
		if not is_instance_valid(current):
			continue
		var path := _scene_script_path(current)
		if path == STORY_SCRIPT:
			await _drive_story(current)
		elif path == MAIN_SCRIPT:
			if GameState.is_game_over:
				_done("ending")
				return
			await _drive_main(current)
		else:
			var focus := get_viewport().gui_get_focus_owner() as Button
			if _button_is_usable(focus) and current.is_ancestor_of(focus):
				await _activate_button(focus)
	_done("step limit")

func _require_active_week(_week: int) -> bool:
	return true

func _asset(story: Node, property_name: String) -> String:
	var image := story.get(property_name) as TextureRect
	if not is_instance_valid(image) or not image.is_visible_in_tree() or image.texture == null:
		return ""
	return image.texture.resource_path

func _drive_story(story: Node) -> void:
	var evt: Dictionary = story.get("_current")
	var id := str(evt.get("id", ""))
	if root_picked >= 0 and id != fork_id and not id.is_empty() \
			and not _story_is_control(story, evt) and not bool(story.get("_pending_after_result")) \
			and not bool(story.get("_transitioning")) and not bool(story.get("_story_scene_transition_active")):
		var text := _runtime_story_pages(story)
		if not text.is_empty():
			var sig := "%d:%d" % [story.get_instance_id(), int(story.get("_dialogue_log_event_serial"))]
			if moments.is_empty() or moments.back()["instance"] != sig:
				if moments.size() >= 3:
					_done("three")
					return
				moments.append({
					"event": id, "week": GameState.turn, "text": text,
					"instance": sig, "portraits": [], "backgrounds": [],
				})
			var row: Dictionary = moments.back()
			for field in ["portraits", "backgrounds"]:
				var art := _asset(story, "_portrait" if field == "portraits" else "_bg_img")
				if not art.is_empty() and art not in row[field]:
					row[field].append(art)
	await super(story)

func _drive_story_direct_choice(_story: Node, current: Dictionary, idx: int) -> void:
	if moments.size() == 3 and str(current["id"]) == str(moments.back()["event"]):
		_done("three")
		return
	if not _story_choice_recorded.has(_story_occurrence_id):
		decisions.append({"event": current["id"], "index": idx})
		_story_choice_recorded[_story_occurrence_id] = true
	await _send_key(KEY_ENTER)

func _drive_story_choices(story: Node, current: Dictionary) -> void:
	if moments.size() == 3 and str(current["id"]) == str(moments.back()["event"]):
		_done("three")
		return
	if _story_choice_recorded.has(_story_occurrence_id):
		return
	# A loaded choice is already open. A follow-up revealed by Enter still
	# has the same short repeat guard the ordinary policy runner respects.
	if root_picked >= 0:
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(story) or story != get_tree().current_scene \
				or not story.get("_showing_choices") or story.get("_current") != current:
			return
	var buttons := _visible_choice_buttons(story)
	if buttons.is_empty():
		return
	var picked := buttons[0]
	if root_picked < 0:
		if str(current["id"]) != fork_id:
			_done("restored at wrong fork")
			return
		for button in buttons:
			root_offer.append(int(button.get_meta("choice_index")))
		var ordinal := OS.get_environment("ROMANCE_PICK").to_int()
		if ordinal < 0 or ordinal >= buttons.size():
			_done("missing choice")
			return
		picked = buttons[ordinal]
	var idx := int(picked.get_meta("choice_index"))
	var decision := {"event": current["id"], "index": idx, "text": picked.text}
	await _activate_button(picked)
	await get_tree().process_frame
	if is_instance_valid(story) and story.get("_current") == current and story.get("_showing_choices"):
		_done("choice remained open after confirm: %s[%d]" % [current["id"], idx])
		return
	if root_picked < 0:
		root_picked = idx
	decisions.append(decision)
	_story_choice_recorded[_story_occurrence_id] = true

func _done(status: String) -> void:
	if finished:
		return
	finished = true
	for row in moments:
		row.erase("instance")
	var receipt := {
		"status": status, "root": fork_id, "seed": _profile.get("seed", 0),
		"root_offer": root_offer, "root_index": root_picked,
		"decisions": decisions, "next": moments,
	}
	receipt["language"] = LocaleManager.language
	receipt["save_sha256"] = FileAccess.get_sha256(OS.get_environment("ROMANCE_SOURCE_SAVE"))
	var output := FileAccess.open(OS.get_environment("ROMANCE_PAIR_OUT"), FileAccess.WRITE)
	if output == null:
		push_error("Cannot write replay receipt.")
		get_tree().quit(1)
		return
	output.store_string(JSON.stringify(receipt, "  "))
	output.close()
	_shutdown_started = true
	_graceful_shutdown(0 if status in ["ending", "three"] else 1)
