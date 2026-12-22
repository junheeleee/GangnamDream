extends "res://scenes/StoryMode.gd"

# This cut is packaged separately. Keep the shipped game's saves, album and calendar untouched.
const EPISODE_HOME := "GangnamDream_DaeunEP4_KO"
const FIRST := "ep4_tuna"
const CHECKPOINTS := ["ep4_bill", "ep4_envelope", "ep4_bus"]
var _originals: Dictionary = {}


func _ready() -> void:
	if OS.get_user_data_dir().get_file() != EPISODE_HOME:
		push_error("Open the isolated Daeun playtest build")
		get_tree().quit(1)
		return
	LocaleManager.set_language("ko")
	SaveManager.clear_loaded_resume_context()
	var entry := str(get_tree().get_meta("ep4_start", FIRST))
	get_tree().set_meta("ep4_start", FIRST)
	if entry in CHECKPOINTS and get_tree().has_meta(entry):
		GameState._restore_serialized_snapshot_exact(get_tree().get_meta(entry))
	else:
		entry = FIRST
		GameState.start_new_game()
		GameState.turn = 17
		GameState.month = 5
	for point in CHECKPOINTS:
		if entry == FIRST or CHECKPOINTS.find(point) > CHECKPOINTS.find(entry):
			if get_tree().has_meta(point):
				get_tree().remove_meta(point)
	var path := "res://ep4/episode_ko.json"
	var chapter: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	for event: Dictionary in chapter:
		_originals[event.id] = event
		DataRegistry.events_by_id[event.id] = event
	GameState.pending_story_queue = [entry]
	GameState.story_return_scene = "res://ep4/After.tscn"
	GameState.returning_from_story = false
	BGMPlayer.start()
	super._ready()


# Resolve a memory only at scene entry. Never reuse text from a previous run.
func _load_next_event():
	if not _queue.is_empty():
		var key := str(_queue.front())
		if key == "ep4_envelope":
			GameState.turn = 36
			GameState.month = 9
			GameState.week_of_month = 4
		if key in CHECKPOINTS:
			get_tree().set_meta(key, GameState.serialize().duplicate(true))
		if _originals.has(key):
			var event: Dictionary = _originals[key].duplicate(true)
			for token in event.get("inserts", {}):
				var variants: Dictionary = event.inserts[token]
				var fragment := str(variants.get("default", ""))
				for flag in variants:
					if flag != "default" and GameState.flags.get(flag, false):
						fragment = variants[flag]
						break
				var marker := "[[%s]]" % token
				event.description = _insert(event.description, marker, fragment)
				for choice in event.choices:
					choice.result_text = _insert(choice.result_text, marker, fragment)
			for choice in event.choices:
				if choice.has("result_exit_background"):
					var locations := []
					locations.resize(int(choice.result_exit_at))
					locations.fill("")
					locations.append(choice.result_exit_background)
					choice.result_paragraph_backgrounds = locations
			DataRegistry.events_by_id[key] = event
	super._load_next_event()


static func _insert(source: String, marker: String, fragment: String) -> String:
	return source.replace(marker, fragment).replace("\n\n\n\n", "\n\n").strip_edges()


# Several people speak within one paragraph. Date the passage instead of naming
# the person in the portrait as the speaker, especially before the introduction.
func _sync_dialogue_band_speaker() -> bool:
	if not is_instance_valid(_name_tag) or not _current.has("caption"):
		return super._sync_dialogue_band_speaker()
	var caption: String = _current.caption
	if _pending_after_result and _pending_result_choice_index >= 0:
		var branch: Dictionary = _current.choices[_pending_result_choice_index]
		var page := _story_source_paragraph_index(_para_index)
		if branch.has("result_exit_at") and page >= int(branch.result_exit_at):
			caption = branch.result_exit_caption
		elif page >= int(branch.get("result_cg_reveal_paragraph", 0)):
			caption = branch.get("result_caption", caption)
	_name_tag.text = caption
	_name_panel.visible = not _showing_choices
	_communication_badge.hide()
	return true


func _apply_authored_result_location(play_cut_cue: bool = false) -> void:
	# The last stop can be the same storefront we left before the illustration.
	if _pending_after_result and _current_uses_cg and _pending_result_choice_index >= 0:
		var choice: Dictionary = _current.choices[_pending_result_choice_index]
		if choice.has("result_exit_at") and _story_source_paragraph_index(_para_index) >= int(choice.result_exit_at):
			_current_uses_cg = false
			_event_cg_id = ""
			_event_cg_path = ""
			_event_background_id = ""
	super._apply_authored_result_location(play_cut_cue)


# StoryMode starts the illustration's audio as soon as it knows the CG id.
# The first paragraph still takes place at home, before the shop and its fridge.
func _resolved_event_cg_id() -> String:
	if int(_current.get("cg_reveal_paragraph", 0)) > 0:
		return ""
	return super._resolved_event_cg_id()


func _maybe_reveal_event_cg(paragraph_index: int, animate := true) -> void:
	if not _pending_after_result and _event_cg_reveal_paragraph > 0 \
			and paragraph_index >= _event_cg_reveal_paragraph and _event_cg_id.is_empty():
		_event_cg_id = super._resolved_event_cg_id()
		_event_cg_path = ImageRegistry.get_cg(_event_cg_id)
	super._maybe_reveal_event_cg(paragraph_index, animate)


func _story_selectable_languages() -> Array[String]:
	return ["ko"]


func _wire_story_settings_focus(
		save_load_button: Button, close_button: Button, focus_key: String) -> void:
	super._wire_story_settings_focus(save_load_button, close_button, focus_key)
	save_load_button.text = "다시 볼 장면 선택  ›"


func _open_story_save_load() -> void:
	# Keep the current paragraph and focus owner until the player actually chooses a cut.
	for child in _audio_settings_popup.get_children():
		child.hide()
	var chapters: Control = load("res://ep4/After.tscn").instantiate()
	chapters.set_meta("reading", true)
	chapters.resume_requested.connect(_close_audio_settings)
	_audio_settings_popup.add_child(chapters)
