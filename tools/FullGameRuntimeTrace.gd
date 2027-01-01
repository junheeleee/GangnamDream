extends Node
## Fresh-title, product-flow W1 -> W240 occurrence recorder.
##
## This tool instantiates the real StartMenu, confirms the first-run content
## notice through a visible Button, traverses OpeningCinematic, then drives only
## visible and enabled StoryMode/MainGame controls with physical keyboard input.
## It never loads a save, jumps a week, sets money/flags, calls a hidden AP
## action function, or turns on a demo/playtest build flavor.
##
## JSONL is append-only runtime evidence. A successful structural trace keeps
## product_go=HOLD and human_density_gate=OPEN.

const TRACE_SCHEMA_VERSION := 1
const START_MENU_SCENE := "res://scenes/StartMenu.tscn"
const START_MENU_SCRIPT := "res://scenes/StartMenu.gd"
const OPENING_SCRIPT := "res://scenes/OpeningCinematic.gd"
const STORY_SCRIPT := "res://scenes/StoryMode.gd"
const MAIN_SCRIPT := "res://scenes/MainGame.gd"
const TRACE_SCRIPT := "res://tools/FullGameRuntimeTrace.gd"
const TUTORIAL_OVERLAY_SCRIPT := "res://scenes/TutorialOverlay.gd"
const DEFAULT_PROFILES_PATH := "res://tools/full_game_runtime_trace_profiles.json"
const FORBIDDEN_USER_ARGS: Array[String] = [
	"--demo-build",
	"--core-loop-v2",
	"--core-loop-v2-playtest-build",
]
const VALID_PROVENANCE: Array[String] = [
	"main_ingress", "queued", "follow_up", "same_turn", "deferred",
]
const MAX_DRIVER_STEPS := 160000
const MAX_STAGNANT_STEPS := 2400
const MAX_MAIN_ACTION_FOCUS_ATTEMPTS := 3
const AUDIO_MIX_DRAIN_MARGIN_SECONDS := 0.02
const AUDIO_MIX_DRAIN_MAX_SECONDS := 0.25

var _profile_id := ""
var _profiles_path := DEFAULT_PROFILES_PATH
var _trace_output_path := ""
var _candidate_commit := ""
var _candidate_tree := ""
var _candidate_dirty := true
var _expected_profile_hash := ""
var _profile_hash := ""
var _profile: Dictionary = {}
var _trace_file: FileAccess = null
var _sequence := 0
var _errors: Array[String] = []
var _fatal := false
var _run_start_recorded := false
var _run_started_observed := false
var _new_story_selected := false
var _content_notice_confirmed := false
var _opening_seen := false
var _ending_id := ""
var _ending_open_recorded := false
var _ending_pages_seen: Array[int] = []
var _ending_page_occurrences: Dictionary = {}

var _story_occurrence_counter := 0
var _story_signature := ""
var _story_occurrence_id := ""
var _story_occurrences: Array[Dictionary] = []
var _story_offer_recorded: Dictionary = {}
var _story_choice_recorded: Dictionary = {}
var _story_result_recorded: Dictionary = {}
var _story_choice_by_occurrence: Dictionary = {}
var _previous_story_event_id := ""
var _previous_story_occurrence_id := ""
var _previous_story_instance_id := 0
var _previous_story_turn := 0
var _previous_selected_follow_up := ""
var _last_main_deferred_ids: Array[String] = []

var _week_opened: Dictionary = {}
var _week_closed: Dictionary = {}
var _week_open_state: Dictionary = {}
var _last_open_week := 0
var _pending_calendar_boundary: Dictionary = {}
var _typed_finale_save: Dictionary = {}
var _main_offer_signatures: Dictionary = {}
var _main_offer_counter := 0
var _main_commit_counter := 0
var _pending_main_action: Dictionary = {}
var _pending_main_action_state: Dictionary = {}
var _survival_recovery_active := false
var _asset_band_hold_active := false
var _main_selection_policy := "profile"
var _shutdown_started := false
var _audio_mix_drain_timer: Timer


func _ready() -> void:
	_parse_args()
	if not _prepare_contract():
		_finish_run(false)
		return
	AudioServer.set_bus_mute(0, true)
	if GameState.run_started.is_connected(_on_run_started):
		GameState.run_started.disconnect(_on_run_started)
	GameState.run_started.connect(_on_run_started)
	if GameState.weekly_commitment_finalized.is_connected(
			_on_weekly_commitment_finalized):
		GameState.weekly_commitment_finalized.disconnect(
			_on_weekly_commitment_finalized)
	GameState.weekly_commitment_finalized.connect(
		_on_weekly_commitment_finalized)
	if GameState.game_over.is_connected(_on_game_over):
		GameState.game_over.disconnect(_on_game_over)
	GameState.game_over.connect(_on_game_over)
	GameState.turn_advanced.connect(_on_calendar_advanced)
	SaveManager.save_completed.connect(_on_product_save_completed)
	seed(int(_profile.get("seed", 1)))
	_set_language(str(_profile.get("locale", "ko")))
	if not await _boot_fresh_title():
		_finish_run(false)
		return
	seed(int(_profile.get("seed", 1)))
	_record_run_start()
	_open_week(1, _state_snapshot(), "fresh_title")
	await _drive_product_run()


func _parse_args() -> void:
	for raw_arg in OS.get_cmdline_user_args():
		var arg := str(raw_arg).strip_edges()
		if arg.begins_with("--profile="):
			_profile_id = arg.substr(10)
		elif arg.begins_with("--profiles="):
			_profiles_path = arg.substr(11)
		elif arg.begins_with("--trace-output="):
			_trace_output_path = arg.substr(15)
		elif arg.begins_with("--candidate-commit="):
			_candidate_commit = arg.substr(19)
		elif arg.begins_with("--candidate-tree="):
			_candidate_tree = arg.substr(17)
		elif arg.begins_with("--candidate-dirty="):
			_candidate_dirty = arg.substr(18).to_lower() != "false"
		elif arg.begins_with("--profile-hash="):
			_expected_profile_hash = arg.substr(15)


func _requires_clean_candidate() -> bool:
	return true


func _prepare_contract() -> bool:
	if _profile_id.is_empty() or _trace_output_path.is_empty() \
			or _candidate_commit.length() != 40 \
			or _candidate_tree.length() != 40 \
			or (_requires_clean_candidate() and _candidate_dirty) \
			or _expected_profile_hash.length() != 64:
		_errors.append("runtime trace identity arguments are incomplete or dirty")
		return false
	for raw_arg in OS.get_cmdline_user_args():
		if str(raw_arg) in FORBIDDEN_USER_ARGS:
			_errors.append("forbidden build/state argument: %s" % str(raw_arg))
			return false
	if not FileAccess.file_exists(_profiles_path):
		_errors.append("profile file is missing: %s" % _profiles_path)
		return false
	var profile_bytes := FileAccess.get_file_as_bytes(_profiles_path)
	var hash_bytes := profile_bytes.duplicate()
	hash_bytes.append(0)
	hash_bytes.append_array(_profile_id.to_utf8_buffer())
	_profile_hash = _sha256_bytes(hash_bytes)
	if _profile_hash != _expected_profile_hash:
		_errors.append("profile hash mismatch")
		return false
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(_profiles_path))
	if not parsed is Dictionary:
		_errors.append("profile document is not an object")
		return false
	var rows: Variant = (parsed as Dictionary).get("profiles", [])
	if not rows is Array:
		_errors.append("profile document has no profile array")
		return false
	for raw_profile in rows as Array:
		if raw_profile is Dictionary \
				and str((raw_profile as Dictionary).get("id", "")) == _profile_id:
			_profile = (raw_profile as Dictionary).duplicate(true)
			break
	if _profile.is_empty():
		_errors.append("unknown trace profile: %s" % _profile_id)
		return false
	if str(_profile.get("locale", "")) != "ko" \
			or str(_profile.get("input_mode", "")) != "keyboard":
		_errors.append("R1 trace profile must use Korean keyboard input")
		return false
	if not _trace_output_path.is_absolute_path():
		_errors.append("trace output must be an absolute path")
		return false
	if FileAccess.file_exists(_trace_output_path):
		_errors.append("trace output already exists")
		return false
	_trace_file = FileAccess.open(_trace_output_path, FileAccess.WRITE)
	if _trace_file == null:
		_errors.append("could not open trace output")
		return false
	return true


func _set_language(locale: String) -> void:
	if SaveManager.has_method("set_setting"):
		SaveManager.set_setting("language", locale)
	if LocaleManager.has_method("set_language"):
		LocaleManager.set_language(locale)
	else:
		LocaleManager.language = locale
	DataRegistry.reload()


func _boot_fresh_title() -> bool:
	# A prior warning receipt means HOME/XDG isolation leaked. Do not erase it;
	# fail instead of manufacturing a fresh title.
	if bool(MetaProgression.data.get("content_warning_seen", false)):
		_fail("isolated fresh title already contains content_warning_seen")
		return false
	var packed := load(START_MENU_SCENE) as PackedScene
	if packed == null:
		_fail("could not load StartMenu.tscn")
		return false
	var menu := packed.instantiate()
	get_tree().root.add_child.call_deferred(menu)
	await get_tree().process_frame
	get_tree().current_scene = menu
	await get_tree().create_timer(0.30).timeout
	await _send_key(KEY_ENTER)
	await get_tree().create_timer(0.38).timeout
	if not is_instance_valid(menu):
		_fail("title splash and New Story were consumed by one input")
		return false
	var new_story := _find_visible_meta_value_button(
		menu, "build_entry_kind", "legacy")
	if new_story == null:
		_fail("actual StartMenu has no visible legacy New Story button")
		return false
	_new_story_selected = true
	await _activate_button(new_story)

	var notice_confirm: Button = null
	for _frame in range(240):
		await get_tree().process_frame
		if not is_instance_valid(menu):
			break
		var notice := menu.get_node_or_null("ContentNotice")
		if notice != null:
			notice_confirm = notice.find_child("NoticeContinue", true, false) as Button
		if _button_is_usable(notice_confirm):
			break
	if notice_confirm == null:
		_fail("fresh title did not expose the first-run content notice")
		return false
	_content_notice_confirmed = true
	await _activate_button(notice_confirm)

	var last_path := ""
	for _frame in range(2400):
		await get_tree().create_timer(0.01).timeout
		var current := get_tree().current_scene
		if not is_instance_valid(current):
			continue
		var path := _scene_script_path(current)
		if path != last_path:
			last_path = path
			print("FULL_GAME_RUNTIME_TRACE_BOOT profile=%s scene=%s" % [
				_profile_id, path])
		if path == STORY_SCRIPT:
			var opening: Dictionary = current.get("_current")
			if opening.is_empty():
				continue
			_opening_seen = str(opening.get("id", "")) == "story_flashforward"
			if not _opening_seen or not _run_started_observed:
				_fail("fresh title skipped the playable flashforward or run_started")
				return false
			if int(GameState.turn) != 1 or GameState.is_game_over:
				_fail("fresh title did not enter a live Week-1 run")
				return false
			return true
	_fail("fresh title boot stalled at %s" % last_path)
	return false


func _record_run_start() -> void:
	if _run_start_recorded:
		return
	_run_start_recorded = true
	_record("run_start", "run:%s:start" % _profile_id, {
		"state_source": "fresh_title",
		"fresh_title": true,
		"new_story_selected": _new_story_selected,
		"content_notice_confirmed": _content_notice_confirmed,
		"opening_seen": _opening_seen,
		"run_started_signal": _run_started_observed,
		"save_loaded": false,
		"user_args": OS.get_cmdline_user_args().duplicate(),
		"initial_state": _state_snapshot(),
	}, START_MENU_SCRIPT, 1)


func _drive_product_run() -> void:
	var last_signature := ""
	var stagnant_steps := 0
	for _step in range(MAX_DRIVER_STEPS):
		if _fatal:
			_finish_run(false)
			return
		await get_tree().create_timer(0.008).timeout
		var scene := get_tree().current_scene
		if not is_instance_valid(scene):
			continue
		var script_path := _scene_script_path(scene)
		var signature := "%s:%d" % [script_path, int(GameState.turn)]
		if script_path == STORY_SCRIPT:
			signature += _story_signature_for(scene)
			await _drive_story(scene)
		elif script_path == MAIN_SCRIPT:
			signature += _main_signature_for(scene)
			if await _drive_main(scene):
				return
		elif script_path == OPENING_SCRIPT:
			_fail("OpeningCinematic reopened after run_start")
		else:
			# A real action mini-game can temporarily become current_scene. Drive its
			# visible focused button, never a hidden function.
			var focused := get_viewport().gui_get_focus_owner() as Button
			if _button_is_usable(focused) and scene.is_ancestor_of(focused):
				await _activate_button(focused)

		if signature == last_signature:
			stagnant_steps += 1
		else:
			last_signature = signature
			stagnant_steps = 0
		if stagnant_steps > MAX_STAGNANT_STEPS:
			_fail("runtime driver stalled at %s" % signature)
			_finish_run(false)
			return
	_fail("runtime driver exceeded its safety step limit")
	_finish_run(false)


func _drive_story(story: Node) -> void:
	if is_instance_valid(story.get("_time_card")):
		await _send_key(KEY_ENTER)
		return
	if not _require_active_week(int(GameState.turn)):
		return
	var current_raw: Variant = story.get("_current")
	if not current_raw is Dictionary:
		return
	var current: Dictionary = current_raw
	var event_id := str(current.get("id", ""))
	var event_serial := int(story.get("_dialogue_log_event_serial"))
	if event_id.is_empty() or event_serial <= 0:
		return
	var scene_instance_id := int(story.get_instance_id())
	var signature := "%d:%d:%s" % [scene_instance_id, event_serial, event_id]
	if signature != _story_signature:
		_story_signature = signature
		_begin_story_occurrence(story, current, event_id, event_serial)
	var beat := story.get("_interaction_beat") as Control
	if is_instance_valid(beat):
		await _drive_story_beat(beat)
		return
	if bool(story.get("_transitioning")) \
			or bool(story.get("_story_scene_transition_active")) \
			or bool(story.get("_direction_hold_active")) \
			or bool(story.get("_direction_beat_waiting")):
		return
	var tutorial := story.get("_tutorial_popup") as Control
	if is_instance_valid(tutorial):
		var tutorial_button := _find_first_enabled_button(tutorial)
		if tutorial_button != null:
			await _activate_button(tutorial_button)
		return
	if bool(story.get("_showing_choices")):
		await _drive_story_choices(story, current)
		return
	if bool(story.get("_pending_after_result")):
		_record_story_result(story, current)
	var paragraphs_raw: Variant = story.get("_paragraphs")
	if not bool(story.get("_typing")) \
			and not bool(story.get("_pending_after_result")) \
			and paragraphs_raw is Array \
			and int(story.get("_para_index")) >= (paragraphs_raw as Array).size() - 1:
		var direct_choice_index := int(
			story.call("_direct_continue_choice_index"))
		if direct_choice_index >= 0:
			await _drive_story_direct_choice(
				story, current, direct_choice_index)
			return
	await _send_key(KEY_ENTER)


func _drive_story_beat(beat: Control) -> void:
	if bool(beat.get("_done")):
		return
	match beat.get_script():
		preload("res://scenes/fx/PinPadBeat.gd"):
			# Enter the same four digits on the original and its later echo.
			for digit in 4:
				await _send_key(KEY_1)
			await _send_key(KEY_ENTER)
		preload("res://scenes/fx/TraceWriteBeat.gd"), preload("res://scenes/fx/ScanBeat.gd"):
			await _send_key(KEY_ENTER, 2.6)
		preload("res://scenes/fx/FeedBeat.gd"):
			var params: Dictionary = beat.get("params")
			var seconds := float(params.get("seconds", 1.0)) if params.get("delete", false) else 0.0
			await _send_key(KEY_ENTER, seconds)
		preload("res://scenes/fx/TypeReplyBeat.gd"):
			var send := beat.get("_send") as Button
			var seconds := 0.0 if send.disabled else preload("res://scenes/fx/TypeReplyBeat.gd").SEND_SECONDS
			await _send_key(KEY_ENTER, seconds)
		_:
			_fail("unknown story interaction: %s" % beat.get_script().resource_path)


func _begin_story_occurrence(
		story: Node, current: Dictionary, event_id: String,
		event_serial: int) -> void:
	_story_occurrence_counter += 1
	_story_occurrence_id = "story:%s:%06d" % [
		_profile_id, _story_occurrence_counter]
	var scene_instance_id := int(story.get_instance_id())
	var provenance := "main_ingress"
	var parent_occurrence_id := ""
	var arrival_source := "pending_story_queue"
	if _previous_story_instance_id == scene_instance_id \
			and not _previous_story_occurrence_id.is_empty():
		parent_occurrence_id = _previous_story_occurrence_id
		if event_id == _previous_selected_follow_up \
				or event_id == str(DataRegistry.find_event(
					_previous_story_event_id).get("follow_up_event", "")):
			provenance = "follow_up"
			arrival_source = "choice_or_event_follow_up"
		elif _previous_story_turn == int(GameState.turn) \
				and _chapter5_same_turn_pair(_previous_story_event_id, event_id):
			provenance = "same_turn"
			arrival_source = "chapter5_reducer"
		else:
			provenance = "queued"
			arrival_source = "storymode_queue"
	elif event_id in _last_main_deferred_ids:
		provenance = "deferred"
		arrival_source = "deferred_queue"
	if provenance not in VALID_PROVENANCE:
		provenance = "main_ingress"
	var source_stats := _text_stats(_event_source_text(current))
	var runtime_stats := _text_stats(_runtime_story_pages(story))
	var volume_class := "control" if _story_is_control(story, current) else "narrative"
	var queue_snapshot: Array = []
	var raw_queue: Variant = story.get("_queue")
	if raw_queue is Array:
		queue_snapshot = (raw_queue as Array).duplicate(true)
	var payload := {
		"event_id": event_id,
		"event_serial": event_serial,
		"scene_instance_id": scene_instance_id,
		"provenance": provenance,
		"arrival_source": arrival_source,
		"parent_occurrence_id": parent_occurrence_id,
		"parent_event_id": _previous_story_event_id if not parent_occurrence_id.is_empty() else "",
		"entry_queue_after_pop": queue_snapshot,
		"source_paragraph_count": int(source_stats["paragraph_count"]),
		"source_char_count": int(source_stats["char_count"]),
		"source_sha256": str(source_stats["sha256"]),
		"runtime_page_count": int(runtime_stats["paragraph_count"]),
		"runtime_char_count": int(runtime_stats["char_count"]),
		"runtime_sha256": str(runtime_stats["sha256"]),
		"volume_class": volume_class,
		"narrative_volume_counted": volume_class == "narrative",
		"state_before": _state_snapshot(),
	}
	_record("story_enter", _story_occurrence_id, payload, STORY_SCRIPT)
	_story_occurrences.append({
		"event_id": event_id,
		"occurrence_id": _story_occurrence_id,
		"provenance": provenance,
	})
	_previous_story_event_id = event_id
	_previous_story_occurrence_id = _story_occurrence_id
	_previous_story_instance_id = scene_instance_id
	_previous_story_turn = int(GameState.turn)
	_previous_selected_follow_up = ""


# Intermediate replies have no commitment. The order runner records them
# separately. The standard runtime trace has a closed set of record types.
func _record_family_prompt(_reply: Dictionary) -> void:
	pass


func _drive_story_choices(story: Node, current: Dictionary) -> void:
	if _story_occurrence_id.is_empty() or _story_choice_recorded.has(_story_occurrence_id):
		return
	# Allow a fresh confirm after the reveal, including fixed-fps policy runs.
	await get_tree().create_timer(0.25).timeout
	if not is_instance_valid(story) or story != get_tree().current_scene \
			or not story.get("_showing_choices") or story.get("_current") != current:
		return
	var visible_buttons := _visible_choice_buttons(story)
	if visible_buttons.is_empty():
		_fail("StoryMode reports choices without visible enabled choice buttons")
		return
	var event_id := str(current.get("id", ""))
	var choice_contract: Dictionary = _profile.get(
		"choice_overrides", {}).get(
			event_id, _profile.get("default_choice", {}))
	var requested_index := int(choice_contract.get("index", 0))
	var selection_mode := str(choice_contract.get("selection_mode", "direct"))
	var selected_button: Button = null
	for button in visible_buttons:
		if int(button.get_meta("choice_index", -1)) == requested_index:
			selected_button = button
			break
	# Default to the first displayed option when conditions hide the preferred
	# original. Explicit event overrides must still match their authored index.
	if selected_button == null and not _profile.get("choice_overrides", {}).has(event_id):
		selected_button = visible_buttons[0]
		requested_index = int(selected_button.get_meta("choice_index", -1))
	if selected_button == null:
		_fail("profile choice %d is not visible for %s" % [
			requested_index, event_id])
		return
	var choices: Array = current.get("choices", [])
	if requested_index < 0 or requested_index >= choices.size() \
			or not choices[requested_index] is Dictionary:
		_fail("profile choice index is outside authored choices for %s" % event_id)
		return
	var authored_choice: Dictionary = choices[requested_index]
	var before := _state_snapshot()
	# A real button press may free the entire StoryMode scene immediately. Keep
	# the displayed identity before input instead of dereferencing a dead node.
	var displayed_index := int(selected_button.get_meta(
		"choice_display_num", requested_index + 1))
	var displayed_text := str(selected_button.text)
	# One scheduled decision can include a reply, a walk or a quote.
	# Exercise each real button. A preview cannot spend or settle the event.
	var family := {}
	var family_index := -1
	if current.has("family_door"):
		family = preload("res://systems/FamilyDoor.gd").advance(current, requested_index, LocaleManager.language)
		if family.is_empty():
			_fail("invalid family reply: %s[%d]" % [event_id, requested_index])
			return
		if family.has("family_choice"):
			family_index = int(family.family_choice)
			authored_choice = family.choices[family_index]
	var late_story := {}
	if current.has("late_story"):
		late_story = preload("res://systems/LateStory.gd").advance(current, requested_index, LocaleManager.language)
		if late_story.is_empty():
			_fail("invalid late_story reply: %s[%d]" % [event_id, requested_index])
			return
	var last_coin := {}
	if current.has("last_coin"):
		last_coin = preload("res://systems/LastCoin.gd").advance(current, requested_index, LocaleManager.language)
		if last_coin.is_empty():
			_fail("invalid last_coin reply: %s[%d]" % [event_id, requested_index])
			return
	var first_day := {}
	if current.has("first_day"):
		first_day = preload("res://systems/FirstDay.gd").advance(current, requested_index, LocaleManager.language)
		if first_day.is_empty():
			_fail("invalid first_day reply: %s[%d]" % [event_id, requested_index])
			return
	var changwon := {}
	if current.has("changwon"):
		changwon = preload("res://systems/Changwon.gd").advance(current, requested_index, LocaleManager.language)
		if changwon.is_empty():
			_fail("invalid changwon reply: %s[%d]" % [event_id, requested_index])
			return
	var door212 := {}
	if current.has("door212"):
		door212 = preload("res://systems/Door212.gd").advance(current, requested_index, LocaleManager.language)
		if door212.is_empty():
			_fail("invalid door212 reply: %s[%d]" % [event_id, requested_index])
			return
	var three_paths := {}
	if current.has("three_paths"):
		three_paths = preload("res://systems/ThreePaths.gd").advance(current, requested_index, LocaleManager.language)
		if three_paths.is_empty():
			_fail("invalid three_paths reply: %s[%d]" % [event_id, requested_index])
			return
	var arrival := {}
	if current.has("arrival"):
		arrival = preload("res://systems/FirstArrival.gd").advance(current, requested_index, LocaleManager.language)
		if arrival.is_empty():
			_fail("invalid arrival reply: %s[%d]" % [event_id, requested_index])
			return
	var guarantor := {}
	if current.has("guarantor"):
		guarantor = preload("res://systems/GuarantorStory.gd").advance(current, requested_index, LocaleManager.language)
		if guarantor.is_empty():
			_fail("invalid guarantor reply: %s[%d]" % [event_id, requested_index])
			return
	var autumn_commit := false
	var answers := ""
	if current.has("autumn_answers"):
		var follow: Dictionary = preload("res://systems/AutumnMeetings.gd").new().advance(
				current, requested_index, LocaleManager.language)
		if follow.is_empty():
			_fail("invalid autumn reply: %s[%d]" % [event_id, requested_index])
			return
		answers = str(current.autumn_answers) + str(requested_index)
		autumn_commit = follow.choices.size() == 1
	if authored_choice.get("locker_prompt", false) or (authored_choice.get("scene_prompt", false) and not autumn_commit):
		await _activate_button(selected_button)
		await get_tree().process_frame
		var preview := _state_snapshot()
		if not is_instance_valid(story) or story.get("_current") == current \
				or story.get("_current").get("id") != event_id or story.get("_pending_after_result") \
				or (current.has("autumn_answers") and story.get("_current").get("autumn_answers") != answers) \
				or (current.has("family_door") and story.get("_current").get("family_ward") != requested_index) \
				or (current.has("late_story") and story._current.get("late_story") != late_story.late_story) \
				or (current.has("last_coin") and story._current.get("last_coin") != last_coin.last_coin) \
				or (current.has("first_day") and story._current.get("first_day") != first_day.first_day) \
				or (current.has("changwon") and story._current.get("changwon") != changwon.changwon) \
				or (current.has("door212") and story._current.get("door212") != door212.door212) \
				or (current.has("three_paths") and story._current.get("three_paths") != three_paths.three_paths) \
				or (current.has("arrival") and story._current.get("arrival") != arrival.arrival) \
				or (current.has("guarantor") and story._current.get("guarantor") != guarantor.guarantor) \
				or preview.money != before.money or preview.turn != before.turn \
				or preview.event_log != before.event_log or preview.deferred_events != before.deferred_events:
			_fail("intermediate reply did not advance cleanly: %s" % event_id)
		elif current.has("family_door"):
			_record_family_prompt({
				"event_id":event_id, "ward":requested_index, "display_index":displayed_index,
				"choice_text":displayed_text, "choice_text_sha256":_sha256_text(displayed_text),
			})
		return
	if not _story_offer_recorded.has(_story_occurrence_id):
		var offer_rows: Array[Dictionary] = []
		for button in visible_buttons:
			offer_rows.append({
				"authored_index": int(button.get_meta("choice_index", -1)),
				"display_index": int(button.get_meta("choice_display_num", -1)),
				"text": str(button.text),
				"text_sha256": _sha256_text(str(button.text)),
			})
		_record("choice_offer", _story_occurrence_id, {
			"event_id": str(current.get("id", "")),
			"choices": offer_rows,
			"countdown_active": int(story.get("_choice_countdown_deadline_msec")) > 0,
		}, STORY_SCRIPT)
		_story_offer_recorded[_story_occurrence_id] = true
	var countdown_active := int(story.get(
		"_choice_countdown_deadline_msec")) > 0
	_previous_selected_follow_up = str(
		authored_choice.get("follow_up_event", ""))
	await _activate_button(selected_button)
	await get_tree().process_frame
	if is_instance_valid(story) and story.get("_current") == current and story.get("_showing_choices"):
		_fail("choice remained open after confirm: %s[%d]" % [event_id, requested_index])
		return
	var after := _state_snapshot()
	# Expression-only lines intentionally have no gameplay receipt.
	if autumn_commit or str(authored_choice.get("choice_kind", "")).strip_edges().to_lower() != "expression":
		var receipts := (after.event_log as Array).slice(before.event_log.size()).filter(func(row):
			return row.get("event_id") == event_id)
		var trip_commit := authored_choice.has("trip_commit")
		var committed := 0 if authored_choice.has("locker_amount") or trip_commit or autumn_commit else requested_index
		if family_index >= 0:
			committed = family_index
		if current.has("late_story"):
			committed = int(late_story.get("late_story_choice", -1))
		if current.has("last_coin"):
			committed = int(last_coin.get("last_coin_choice", -1))
		if current.has("first_day"):
			committed = int(first_day.get("first_day_choice", -1))
		if current.has("changwon"):
			committed = int(changwon.get("changwon_choice", -1))
		if current.has("door212"):
			committed = int(door212.get("door212_choice", -1))
		if current.has("three_paths"):
			committed = int(three_paths.get("three_paths_choice", -1))
		if current.has("arrival"):
			committed = int(arrival.get("arrival_choice", -1))
		if current.has("guarantor"):
			committed = int(guarantor.get("guarantor_choice", -1))
		if receipts.size() != 1 or receipts[0].get("choice_index") != committed \
				or (current.has("late_story") and receipts[0].get("late_story") != late_story.late_story) \
				or (current.has("last_coin") and receipts[0].get("last_coin") != last_coin.last_coin) \
				or (current.has("first_day") and receipts[0].get("first_day") != first_day.first_day) \
				or (current.has("changwon") and receipts[0].get("changwon") != changwon.changwon) \
				or (current.has("door212") and receipts[0].get("door212") != door212.door212) \
				or (current.has("three_paths") and receipts[0].get("three_paths") != three_paths.three_paths) \
				or (current.has("arrival") and receipts[0].get("arrival") != arrival.arrival) \
				or (current.has("guarantor") and receipts[0].get("guarantor") != guarantor.guarantor) \
				or (family_index >= 0 and receipts[0].get("family_door") != family.family_door) \
				or (autumn_commit and receipts[0].get("autumn_answers") != answers) \
				or (trip_commit and receipts[0].get("trip_replies") != str(current.trip_replies) + str(requested_index)) \
				or (authored_choice.has("locker_amount") and int(receipts[0].get("choice_cash", 0)) != -int(authored_choice.locker_amount)):
			_fail("unexpected choice receipt: %s[%d]" % [event_id, requested_index])
			return
	var answer := {
		"event_id": event_id,
		"authored_index": requested_index,
		"display_index": displayed_index,
		"selection_mode": selection_mode,
		"countdown_active": countdown_active,
		"choice_text": displayed_text,
		"choice_text_sha256": _sha256_text(displayed_text),
		"state_delta": _state_delta(before, after),
	}
	if family_index >= 0:
		answer.family_choice = family_index
		answer.family_door = family.family_door
	if current.has("late_story"):
		answer.late_story_choice = late_story.late_story_choice
		answer.late_story = late_story.late_story
	if current.has("last_coin"):
		answer.last_coin_choice = last_coin.last_coin_choice
		answer.last_coin = last_coin.last_coin
	if current.has("first_day"):
		answer.first_day_choice = first_day.first_day_choice
		answer.first_day = first_day.first_day
	if current.has("changwon"):
		answer.changwon_choice = changwon.changwon_choice
		answer.changwon = changwon.changwon
	if current.has("door212"):
		answer.door212_choice = door212.door212_choice
		answer.door212 = door212.door212
	if current.has("three_paths"):
		answer.three_paths_choice = three_paths.three_paths_choice
		answer.three_paths = three_paths.three_paths
	if current.has("arrival"):
		answer.arrival_choice = arrival.arrival_choice
		answer.arrival = arrival.arrival
	if current.has("guarantor"):
		answer.guarantor_choice = guarantor.guarantor_choice
		answer.guarantor = guarantor.guarantor
	_record("story_choice", _story_occurrence_id, answer, STORY_SCRIPT)
	_story_choice_by_occurrence[_story_occurrence_id] = requested_index
	_story_choice_recorded[_story_occurrence_id] = true


func _drive_story_direct_choice(
		story: Node, current: Dictionary, direct_choice_index: int) -> void:
	if _story_occurrence_id.is_empty() \
			or _story_choice_recorded.has(_story_occurrence_id):
		return
	var choices: Array = current.get("choices", [])
	if direct_choice_index < 0 or direct_choice_index >= choices.size() \
			or not choices[direct_choice_index] is Dictionary:
		_fail("direct continue lost authored choice identity")
		return
	var choice_contract: Dictionary = _profile.get(
		"choice_overrides", {}).get(
		str(current.get("id", "")), _profile.get("default_choice", {}))
	var requested_index := int(choice_contract.get("index", 0))
	if requested_index != direct_choice_index \
			and _profile.get("choice_overrides", {}).has(str(current.get("id", ""))):
		_fail("profile choice %d does not match direct continue %d for %s" % [
			requested_index, direct_choice_index, str(current.get("id", ""))])
		return
	var choice: Dictionary = choices[direct_choice_index]
	var displayed_text := GameState.format_event_text(str(choice.get("text", "")))
	if not _story_offer_recorded.has(_story_occurrence_id):
		_record("choice_offer", _story_occurrence_id, {
			"event_id": str(current.get("id", "")),
			"choices": [{
				"authored_index": direct_choice_index,
				"display_index": 1,
				"text": displayed_text,
				"text_sha256": _sha256_text(displayed_text),
			}],
			"countdown_active": false,
			"surface_kind": "direct_continue",
		}, STORY_SCRIPT)
		_story_offer_recorded[_story_occurrence_id] = true
	var before := _state_snapshot()
	await _send_key(KEY_ENTER)
	await get_tree().process_frame
	# A cover or a receipt can absorb the press. Only a committed choice
	# may advance the trace. The normal driver will try again once ready.
	if is_instance_valid(story) and story.get("_current") == current \
			and not bool(story.get("_transitioning")) \
			and not bool(story.get("_pending_after_result")) \
			and int(story.get("_pending_result_choice_index")) != direct_choice_index \
			and int(story.call("_direct_continue_choice_index")) == direct_choice_index:
		return
	_previous_selected_follow_up = str(choice.get("follow_up_event", ""))
	var after := _state_snapshot()
	_record("story_choice", _story_occurrence_id, {
		"event_id": str(current.get("id", "")),
		"authored_index": direct_choice_index,
		"display_index": 1,
		"selection_mode": str(choice_contract.get("selection_mode", "direct")),
		"countdown_active": false,
		"choice_text": displayed_text,
		"choice_text_sha256": _sha256_text(displayed_text),
		"surface_kind": "direct_continue",
		"state_delta": _state_delta(before, after),
	}, STORY_SCRIPT)
	_story_choice_by_occurrence[_story_occurrence_id] = direct_choice_index
	_story_choice_recorded[_story_occurrence_id] = true


func _record_story_result(story: Node, current: Dictionary) -> void:
	if _story_occurrence_id.is_empty() \
			or _story_result_recorded.has(_story_occurrence_id) \
			or not _story_choice_by_occurrence.has(_story_occurrence_id):
		return
	var choice_index := int(_story_choice_by_occurrence[_story_occurrence_id])
	# The bank and the trip preserve the displayed choice in the trace,
	# while their final receipt still uses the original result slot.
	var trip_signed: bool = current.has("trip_replies") and current.id == "arc_sangchul_casino_arrival"
	var single_result: bool = current.get("locker_step") == "signed" or trip_signed or current.has("autumn_answers")
	var result_index := 0 if single_result else choice_index
	if current.has("family_choice"):
		result_index = int(current.family_choice)
	var choices: Array = current.get("choices", [])
	if result_index < 0 or result_index >= choices.size() \
			or not choices[result_index] is Dictionary:
		_fail("result lost authored choice identity")
		return
	var choice: Dictionary = choices[result_index]
	var source_stats := _text_stats(str(choice.get("result_text", "")))
	var runtime_stats := _text_stats(_runtime_story_pages(story))
	_record("story_result", _story_occurrence_id, {
		"event_id": str(current.get("id", "")),
		"authored_index": choice_index,
		"source_paragraph_count": int(source_stats["paragraph_count"]),
		"source_char_count": int(source_stats["char_count"]),
		"source_sha256": str(source_stats["sha256"]),
		"runtime_page_count": int(runtime_stats["paragraph_count"]),
		"runtime_char_count": int(runtime_stats["char_count"]),
		"runtime_sha256": str(runtime_stats["sha256"]),
	}, STORY_SCRIPT)
	_story_result_recorded[_story_occurrence_id] = true


func _invitation_button(invitation: Node) -> Button:
	var preferences: Array = ["work", "daeun", "jiyeon", "skip_all", "close"]
	if _profile_id.begins_with("invest"):
		preferences = ["sangchul", "jiyeon", "skip_all", "close"]
	elif _profile_id.begins_with("people"):
		preferences = ["jaehyuk", "hyunsu", "jiyeon", "daeun", "skip_all", "close"]
	for key in preferences:
		if invitation.buttons.has(key):
			return invitation.buttons[key]
	return null


# Navigate with ordinary input. Search the visible street network from the
# destination, so an inaccessible address fails instead of teleporting there.
func _work_key(work: Node) -> Key:
	var row: Dictionary = work.boxes[work.index]
	if work.kind != "delivery":
		if work.kind != "duty" and not work.held:
			return KEY_ENTER
		return KEY_ENTER if work.selected == row.target else KEY_RIGHT
	if work.rider == row.stop:
		return KEY_ENTER
	var queue: Array[Vector2i] = [row.stop]
	var seen := {row.stop: true}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for delta: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var adjacent := cell + delta
			if adjacent == work.rider:
				return {Vector2i.RIGHT: KEY_LEFT, Vector2i.LEFT: KEY_RIGHT, Vector2i.UP: KEY_DOWN, Vector2i.DOWN: KEY_UP}[delta]
			if Rect2i(Vector2i.ZERO, work.GRID).has_point(adjacent) and adjacent not in work.barriers and not seen.has(adjacent):
				seen[adjacent] = true
				queue.append(adjacent)
	_fail("unreachable delivery stop")
	return KEY_NONE


func _drive_main(main: Node) -> bool:
	var work := main.get_node_or_null("WorkShift")
	if is_instance_valid(work):
		if not work.active:
			return false
		if work.phase == "done":
			print("FIELD_COMPLETE ", GameState.turn, " ", work.kind, " ", work.index, " ", work.returns, " cash_before=", GameState.money)
			await _send_key(KEY_ENTER)
		elif work.phase == "idle":
			await _send_key(_work_key(work))
		return false
	if main.get("_planning") and main.get("_minigame_overlay_active"):
		var job: Node = main.job_hunt_game
		var shift: Node = main.aruba_game
		if job.visible and job._q_idx < job._active_questions.size():
			if not job._waiting:
				var opts: Array = job._choices_for_question(job._q_idx)
				for i in opts.size():
					if opts[i].score == 3:
						await _activate_button(job._choice_vb.get_child(i))
						break
			return false
		if shift.visible and is_instance_valid(shift._del_confirm_btn) and shift._del_confirm_btn.is_visible_in_tree():
			if shift._del_selected.is_empty():
				await _activate_button(shift._del_order_btns[0])
			else:
				await _activate_button(shift._del_confirm_btn)
			return false
		var current := get_viewport().gui_get_focus_owner()
		if current is Button and (job.is_ancestor_of(current) or shift.is_ancestor_of(current)):
			await _activate_button(current)
		return false
	var invitation := main.get_node_or_null("YearOneInvitation")
	if is_instance_valid(invitation) and not invitation.is_queued_for_deletion():
		var button := _invitation_button(invitation)
		if button:
			await _activate_button(button)
		return false
	var reading := main.get_node_or_null("YearOneReading")
	if is_instance_valid(reading):
		if not reading.choice_buttons.is_empty() and not reading.choice_buttons[0].disabled:
			await _activate_button(reading.choice_buttons[0])
		elif not reading.advance.disabled:
			await _send_key(KEY_ENTER)
		return false
	var current_turn := int(GameState.turn)
	for raw_entry in GameState.deferred_events:
		if raw_entry is Dictionary:
			var deferred_id := str((raw_entry as Dictionary).get("event_id", ""))
			if not deferred_id.is_empty() and deferred_id not in _last_main_deferred_ids:
				_last_main_deferred_ids.append(deferred_id)
	if GameState.is_game_over:
		return await _drive_ending(main)
	if current_turn > 240:
		_fail("product advanced past exact Week 240")
		return false
	if not _require_active_week(current_turn):
		return false
	# January's receipt is a sibling of the hidden modal panel. Confirm the
	# visible month's receipt before waiting on its pending story handoff.
	if str(main.get("_modal_kind")) == "full_story_month_cash":
		var confirm := _find_visible_meta_button(main.get("modal_layer"), "full_story_month_cash_confirm")
		if confirm != null:
			await _activate_button(confirm)
		return false
	# MainGame can render the next week's action board for a few frames before
	# handing an already-queued story to StoryMode. A human cannot reliably
	# commit an action during that transition. Pressing the briefly visible card
	# here would arm a weekly commitment on a MainGame instance that is about to
	# be freed, leaving the fresh replacement with no live activity surface.
	# Wait for the product-owned story handoff instead of racing it.
	if not GameState.pending_story_queue.is_empty():
		return false

	# TutorialOverlay owns the entire visible input surface and deliberately
	# reclaims focus every frame. Drive its real enabled button first; cards
	# behind it can still report visible_in_tree but are not player-reachable.
	var tutorial_overlay := _active_main_tutorial_overlay(main)
	if tutorial_overlay != null:
		var tutorial_button := _focused_or_first_button(tutorial_overlay)
		if tutorial_button != null:
			await _activate_button(tutorial_button)
		return false

	var modal := main.get("modal_layer") as Control
	if is_instance_valid(modal) and modal.visible:
		var modal_body := main.get("modal_body") as Control
		var modal_surface: Node = (
			modal_body if is_instance_valid(modal_body) else modal)
		var modal_button := _select_visible_modal_button(
			modal_surface, str(main.get("_modal_kind")))
		if not _errors.is_empty():
			return false
		if modal_button != null:
			await _activate_button(modal_button)
		return false
	if bool(main.get("_minigame_overlay_active")):
		var active_overlay := _active_minigame_node(main)
		var activity_id := str(main.get("_active_activity_id"))
		if activity_id in ["trading", "holdem", "racetrack", "casino"] and is_instance_valid(active_overlay):
			# These story profiles do not specify orders, buy-ins or wagers.
			# Leave through the activity's real input and retain its receipt.
			await _send_key(KEY_ESCAPE)
			return false
		var minigame_button := _focused_or_first_button(
			active_overlay if is_instance_valid(active_overlay) else main)
		# Several real activities have an authored reveal/feedback delay during
		# which no control is enabled. The global stagnation guard owns a genuine
		# no-input stall; do not reject that valid interval on its first frame.
		if minigame_button != null:
			await _activate_button(minigame_button)
		return false
	var result_confirm := _find_visible_meta_button(main, "ap_result_confirm")
	if result_confirm != null:
		await _activate_button(result_confirm)
		return false
	if bool(main.get("_transient_bg_active")):
		var choice_surface := main.get("choice_box") as Control
		var transient_button := _focused_or_first_button(choice_surface)
		if transient_button != null:
			await _activate_button(transient_button)
		return false

	var cards_raw: Variant = main.get("_ap_grid_cards")
	var cards: Array[Button] = []
	if cards_raw is Array:
		for raw_card in cards_raw as Array:
			# MainGame rebuilds the action grid deferred; its backing array can
			# briefly retain a freed card between frames.
			if is_instance_valid(raw_card) and raw_card is Button \
					and _button_is_usable(raw_card as Button):
				cards.append(raw_card as Button)
	if not cards.is_empty():
		_record_main_action_offer(main, cards)
		if bool(main.call("_demo_director_requires_player_input")) \
				and int(GameState.action_points) > 0:
			var selected := _select_visible_main_action(cards)
			if selected == null:
				_fail("profile has no visible enabled MainGame action")
				return false
			_pending_main_action = _main_action_descriptor(selected)
			_pending_main_action["week"] = current_turn
			_pending_main_action["selection_policy"] = _main_selection_policy
			_pending_main_action_state = _state_snapshot()
			await _activate_settled_main_action_button(selected)
		return false

	var focused := get_viewport().gui_get_focus_owner() as Button
	var next_button := main.get("next_button") as Button
	if _button_is_usable(focused) and main.is_ancestor_of(focused) \
			and focused != next_button:
		await _activate_button(focused)
	return false


func _require_active_week(week: int) -> bool:
	if _fatal:
		return false
	if _pending_calendar_boundary.get("next_turn") == week:
		# A failed calendar autosave pauses the real surface. Do not record or
		# activate an action on the next week until its actual retry succeeds.
		return false
	if week != _last_open_week or not _week_opened.has(week) or _week_closed.has(week):
		_fail("visible product surface is outside its recorded week: %d" % week)
		return false
	return true


func _on_calendar_advanced(next_turn: int) -> void:
	if _fatal or _shutdown_started or not _run_start_recorded:
		return
	var week := next_turn - 1
	if not _pending_calendar_boundary.is_empty() or not _require_active_week(week) \
			or next_turn != int(GameState.turn):
		_fail("calendar advance is not the exact next boundary: %d" % next_turn)
		return
	# turn_advanced follows the prior week's settlement, but precedes
	# FullStoryFlow.complete_turn and any new-month opening economy. Never
	# attribute that later economy to the week being closed.
	var settled := _state_snapshot()
	var flow := _full_story_flow_state(settled)
	var routines: Dictionary = flow.get("routine_receipts", {})
	var routine: Dictionary = routines.get(str(week), {})
	if flow.get("profile") != "full_story_flow" \
			or int(flow.get("last_completed_turn", -1)) != week - 1 \
			or int(routine.get("turn", -1)) != week or routine.get("status") != "applied":
		_fail("calendar advance lacks the prior week's owned routine: %d" % week)
		return
	_pending_calendar_boundary = {"next_turn": next_turn, "settled": settled}


func _on_product_save_completed(success: bool, slot: int) -> void:
	if _fatal or _shutdown_started or not success or slot != SaveManager.AUTOSAVE_SLOT:
		return
	if _pending_calendar_boundary.is_empty():
		# Typed W240 creates no calendar receipt. Only the fresh game's matching
		# successful terminal autosave can seal this non-advancing boundary.
		if not _week_closed.has(240) and int(GameState.turn) == 240 \
				and GameState.is_game_over and not _ending_id.is_empty() \
				and GameState.flags.get("full_story_ending_id") == _ending_id \
				and GameState.flags.get("full_story_ending_save_pending") == null \
				and GameState.chapter5_finale_ending_consumed():
			_typed_finale_save = _state_snapshot()
		return
	var next_turn := int(_pending_calendar_boundary["next_turn"])
	var week := next_turn - 1
	var saved := _state_snapshot()
	var flow := _full_story_flow_state(saved)
	var completed: Dictionary = flow.get("completed_turns", {})
	var receipt: Dictionary = completed.get(str(week), {})
	if int(saved["turn"]) != next_turn or flow.get("profile") != "full_story_flow" \
			or int(flow.get("last_completed_turn", -1)) != week \
			or int(receipt.get("turn", -1)) != week \
			or int(receipt.get("next_turn", -1)) != next_turn:
		_fail("successful calendar autosave lacks the exact completion receipt: %d" % week)
		return
	var settled: Dictionary = _pending_calendar_boundary["settled"]
	_pending_calendar_boundary.clear()
	_close_week(week, settled, "calendar_autosave", receipt)
	if not _fatal and next_turn <= 240:
		_open_week(next_turn, saved, "calendar_autosave")


func _full_story_flow_state(snapshot: Dictionary) -> Dictionary:
	var flags: Dictionary = snapshot.get("flags", {})
	return flags.get("full_story_flow_preview", {})


func _open_week(week: int, snapshot: Dictionary, boundary_source: String) -> void:
	if week != _last_open_week + 1 or int(snapshot.get("turn", -1)) != week \
			or (week > 1 and not _week_closed.has(week - 1)):
		_fail("week sequence jumped from %d to %d" % [_last_open_week, week])
		return
	var flow := _full_story_flow_state(snapshot)
	if flow.get("profile") != "full_story_flow" \
			or int(flow.get("last_completed_turn", -1)) != week - 1:
		_fail("week %d lacks its actual FullStoryFlow opening state" % week)
		return
	_week_opened[week] = true
	_last_open_week = week
	_week_open_state[week] = snapshot
	_record("week_open", "week:%03d:open" % week, {
		"boundary_source": boundary_source,
		"state": snapshot,
		"pending_story_queue": snapshot["pending_story_queue"],
	}, TRACE_SCRIPT, week)


func _close_week(
		week: int, after: Dictionary, boundary_source: String,
		completion_receipt: Dictionary = {}) -> void:
	if week < 1 or week > 240 or not _require_active_week(week):
		return
	var before: Dictionary = _week_open_state.get(week, {})
	_week_closed[week] = true
	_week_open_state.erase(week)
	_record("week_close", "week:%03d:close" % week, {
		"boundary_source": boundary_source,
		"completion_receipt": completion_receipt,
		"state_delta": _state_delta(before, after),
		"state_after": after,
	}, TRACE_SCRIPT, week)


func _record_main_action_offer(main: Node, cards: Array[Button]) -> void:
	var descriptors: Array[Dictionary] = []
	var node_ids: Array[String] = []
	for card in cards:
		descriptors.append(_main_action_descriptor(card))
		node_ids.append(str(card.get_instance_id()))
	var signature := "%d:%d:%s" % [
		int(GameState.turn), int(main.get_instance_id()), ",".join(node_ids)]
	if _main_offer_signatures.has(signature):
		return
	_main_offer_signatures[signature] = true
	_main_offer_counter += 1
	_record("main_action_offer", "main:%s:offer:%06d" % [
		_profile_id, _main_offer_counter], {
		"volume_class": "control",
		"narrative_volume_counted": false,
		"actions": descriptors,
		"visible_enabled_only": true,
	}, MAIN_SCRIPT)


func _select_visible_main_action(cards: Array[Button]) -> Button:
	_main_selection_policy = "profile"
	if _survival_recovery_required():
		var survival_policy: Dictionary = _profile.get("survival_policy", {})
		var recovery_selected := _select_visible_by_priority(
			cards,
			survival_policy.get("action_priority", []),
			survival_policy.get("function_priority", []),
		)
		if recovery_selected != null:
			_main_selection_policy = "survival"
			return recovery_selected
		_main_selection_policy = "profile_fallback"
	if _asset_band_hold_required():
		var asset_band_policy: Dictionary = _profile.get(
			"asset_band_policy", {})
		var hold_selected := _select_visible_by_priority(
			cards,
			asset_band_policy.get("action_priority", []),
			asset_band_policy.get("function_priority", []),
		)
		if hold_selected == null:
			_fail("asset band policy has no visible safe action")
			return null
		_main_selection_policy = "asset_band_hold"
		return hold_selected
	var primary: Array[Button] = []
	for card in cards:
		if bool(card.get_meta("demo_pressure_primary", false)):
			primary.append(card)
	var candidates := primary if not primary.is_empty() else cards
	var selected := _select_visible_by_priority(
		candidates,
		_profile.get("main_action_priority", []),
		_profile.get("main_function_priority", []),
	)
	return selected if selected != null else (
		candidates[0] if not candidates.is_empty() else null)


func _select_visible_by_priority(cards: Array[Button], action_priority: Array,
		function_priority: Array) -> Button:
	for raw_action_id in action_priority:
		for card in cards:
			if str(card.get_meta("demo_action_id", "")) == str(raw_action_id):
				return card
	# Function names are metadata selectors only. They are never called.
	for raw_function in function_priority:
		for card in cards:
			if str(card.get_meta("ap_action_fn", "")) == str(raw_function):
				return card
	return null


func _survival_recovery_required() -> bool:
	var policy: Dictionary = _profile.get("survival_policy", {})
	var health := int(GameState.health)
	var mental := int(GameState.mental)
	if _survival_recovery_active:
		if health >= int(policy.get("resume_health_at_or_above", 50)) \
				and mental >= int(policy.get("resume_mental_at_or_above", 50)):
			_survival_recovery_active = false
	elif health <= int(policy.get("enter_health_at_or_below", 40)) \
			or mental <= int(policy.get("enter_mental_at_or_below", 40)):
		_survival_recovery_active = true
	return _survival_recovery_active


func _asset_band_hold_required() -> bool:
	var raw_policy: Variant = _profile.get("asset_band_policy")
	if raw_policy == null:
		return false
	if not raw_policy is Dictionary:
		_fail("asset band policy must be an object or null")
		return false
	var policy: Dictionary = raw_policy
	var activation_assets := float(
		policy.get("activate_at_total_assets", -1.0))
	if activation_assets < 0.0:
		_fail("asset band policy has an invalid activation threshold")
		return false
	if not _asset_band_hold_active \
			and float(GameState.get_total_asset_value()) >= activation_assets:
		_asset_band_hold_active = true
	return _asset_band_hold_active


func _main_action_descriptor(card: Button) -> Dictionary:
	return {
		"action_id": str(card.get_meta("demo_action_id", "")),
		"function": str(card.get_meta("ap_action_fn", "")),
		"grid_index": int(card.get_meta("ap_grid_index", -1)),
		"primary": bool(card.get_meta("demo_pressure_primary", false)),
		"label": str(card.text),
		"button_instance_id": int(card.get_instance_id()),
	}


func _identity_snapshot_from_state(state: Dictionary) -> Dictionary:
	var raw_flags: Variant = state.get("flags", {})
	var state_flags: Dictionary = raw_flags if raw_flags is Dictionary else {}
	return {
		"player_route": str(state.get("player_route", "")),
		"tendency": (
			(state.get("tendency", {}) as Dictionary).duplicate(true)
			if state.get("tendency", {}) is Dictionary else {}
		),
		"tendency_realized": str(state.get("tendency_realized", "")),
		"route_flags": {
			"route_career": bool(state_flags.get("route_career", false)),
			"route_invest": bool(state_flags.get("route_invest", false)),
			"route_startup": bool(state_flags.get("route_startup", false)),
		},
		"pending_flags": {
			"pending_spec_career": bool(state_flags.get(
				"pending_spec_career", false)),
			"pending_spec_invest": bool(state_flags.get(
				"pending_spec_invest", false)),
			"pending_spec_found": bool(state_flags.get(
				"pending_spec_found", false)),
		},
	}


func _on_weekly_commitment_finalized(commitment: Dictionary) -> void:
	if _trace_file == null or _pending_main_action.is_empty():
		return
	if GameState.is_story_weekly_commitment_record(commitment):
		return
	var expected_week := int(_pending_main_action.get("week", -1))
	if int(commitment.get("turn", -1)) != expected_week:
		_fail("visible MainGame action finalized on a different week")
		return
	var expected_action_id := str(
		_pending_main_action.get("action_id", "")).strip_edges()
	var committed_action_id := str(commitment.get("choice_id", "")).strip_edges()
	if expected_action_id.is_empty() or committed_action_id != expected_action_id:
		_fail(
			"visible MainGame action identity drift: "
			+ "week=%d selected=%s committed=%s grid=%d button=%d" % [
				expected_week,
				expected_action_id,
				committed_action_id,
				int(_pending_main_action.get("grid_index", -1)),
				int(_pending_main_action.get("button_instance_id", 0)),
			]
		)
		return
	_main_commit_counter += 1
	var after := _state_snapshot()
	_record("main_action_commit", "main:%s:commit:%06d" % [
		_profile_id, _main_commit_counter], {
		"volume_class": "control",
		"narrative_volume_counted": false,
		"action_id": committed_action_id,
		"actual_action_id": str(commitment.get("actual_action_id", "")),
		"details": (commitment.get("details", {}) as Dictionary).duplicate(true),
		"selection_policy": str(_pending_main_action.get(
			"selection_policy", "profile")),
		"visible_button": _pending_main_action.duplicate(true),
		"commitment": commitment.duplicate(true),
		"identity_before": _identity_snapshot_from_state(
			_pending_main_action_state),
		"identity_after": _identity_snapshot_from_state(after),
		"state_delta": _state_delta(_pending_main_action_state, after),
	}, MAIN_SCRIPT, expected_week)
	_pending_main_action.clear()
	_pending_main_action_state.clear()


func _drive_ending(main: Node) -> bool:
	var modal := main.get("modal_layer") as Control
	if not is_instance_valid(modal) or not modal.visible:
		return false
	if _pending_calendar_boundary.get("next_turn") == int(GameState.turn) \
			or GameState.flags.get("full_story_ending_save_pending") != null:
		return false
	if _ending_id.is_empty() or _last_open_week != 240 \
			or GameState.flags.get("full_story_ending_id") != _ending_id:
		_fail("visible ending lacks a fresh game-over signal at exact W240")
		return false
	if not _week_closed.has(240):
		# The typed finale ends on W240 without crossing a calendar boundary.
		if int(GameState.turn) != 240 or _typed_finale_save.is_empty():
			_fail("visible ending lacks a committed W240 calendar or typed boundary")
			return false
		_close_week(240, _typed_finale_save, "typed_finale_autosave")
		_typed_finale_save.clear()
		if _fatal:
			return false
	return await _drive_ending_pages(main, modal)


func _drive_ending_pages(main: Node, modal: Control, settled_through: int = 240) -> bool:
	var page_count := int(modal.get_meta("ending_page_count", 0))
	if not _ending_open_recorded:
		_ending_open_recorded = true
		_record("ending_open", "ending:%s:open" % _profile_id, {
			"ending_id": _ending_id,
			"page_count": page_count,
			"state": _state_snapshot(),
		}, MAIN_SCRIPT, 240)
	var page_index := int(main.get("_ending_page_index"))
	if not _ending_page_occurrences.has(page_index):
		_ending_page_occurrences[page_index] = true
		_ending_pages_seen.append(page_index)
		_record("ending_page", "ending:%s:page:%d" % [
			_profile_id, page_index], {
			"page_index": page_index,
			"page_count": page_count,
			"visible_text_sha256": _sha256_text(_collect_control_text(modal)),
		}, MAIN_SCRIPT, 240)
	if page_count != 6:
		_fail("ending exposed %d pages instead of six" % page_count)
		return false
	if page_index >= page_count - 1:
		var target_errors := _target_errors(settled_through)
		for message in target_errors:
			_fail(message)
		_finish_run(target_errors.is_empty())
		return true
	var next_button := _find_visible_meta_button(modal, "ending_nav")
	if next_button == null:
		_fail("ending page %d has no visible next button" % page_index)
		return false
	await _activate_button(next_button)
	return false


func _target_errors(settled_through: int = 240) -> Array[String]:
	var result: Array[String] = []
	var target: Dictionary = _profile.get("target", {})
	if int(GameState.turn) not in [240, 241]:
		result.append("profile ended outside the allowed Week 240/241 final-state boundary")
	if _ending_pages_seen != [0, 1, 2, 3, 4, 5]:
		result.append("ending pages were not traversed exactly 0..5")
	var event_ids: Array[String] = []
	for occurrence in _story_occurrences:
		event_ids.append(str(occurrence.get("event_id", "")))
	var required_sequence: Array = _profile.get("required_event_sequence", [])
	var cursor := 0
	for event_id in event_ids:
		if cursor < required_sequence.size() \
				and event_id == str(required_sequence[cursor]):
			cursor += 1
	if cursor != required_sequence.size():
		result.append("required story sequence is incomplete at %d/%d" % [
			cursor, required_sequence.size()])
	var counts: Dictionary = {}
	for event_id in event_ids:
		counts[event_id] = int(counts.get(event_id, 0)) + 1
	for raw_event_id in _profile.get("required_event_occurrences", {}).keys():
		var required_count := int(_profile[
			"required_event_occurrences"][raw_event_id])
		if int(counts.get(raw_event_id, 0)) < required_count:
			result.append("missing repeated occurrence %s %d/%d" % [
				raw_event_id, int(counts.get(raw_event_id, 0)), required_count])
	var total_assets := float(GameState.get_total_asset_value())
	var minimum_assets: Variant = target.get("minimum_total_assets")
	var maximum_assets: Variant = target.get("maximum_total_assets")
	if minimum_assets != null and total_assets < float(minimum_assets):
		result.append("asset floor missed: %.0f < %.0f" % [
			total_assets, float(minimum_assets)])
	if maximum_assets != null and total_assets > float(maximum_assets):
		result.append("asset ceiling missed: %.0f > %.0f" % [
			total_assets, float(maximum_assets)])
	for raw_flag in target.get("required_flags_true", []):
		if not bool(GameState.flags.get(str(raw_flag), false)):
			result.append("required final flag is false: %s" % str(raw_flag))
	for raw_flag in target.get("required_flags_false", []):
		if bool(GameState.flags.get(str(raw_flag), false)):
			result.append("required final flag is true: %s" % str(raw_flag))
	var required_endings: Array = target.get("required_ending_ids", [])
	if not required_endings.is_empty() and _ending_id not in required_endings:
		result.append("ending is outside profile allowlist: %s" % _ending_id)
	if _ending_id in target.get("forbidden_ending_ids", []):
		result.append("profile reached forbidden ending: %s" % _ending_id)
	for week in range(1, settled_through + 1):
		if not _week_opened.has(week) or not _week_closed.has(week):
			result.append("week %d lacks exact open/close occurrence" % week)
			break
	return result


func _finish_run(success: bool) -> void:
	if _shutdown_started:
		return
	_shutdown_started = true
	# The finale can advance the calendar to W241 after closing the last playable week.
	var terminal_week := clampi(int(GameState.turn), 1, 240)
	if _trace_file != null:
		if not success and _errors.is_empty():
			_fail("runtime trace ended without success")
		_record("run_end", "run:%s:end" % _profile_id, {
			"status": "pass" if success and _errors.is_empty() else "fail",
			"errors": _errors.duplicate(),
			"product_go": "HOLD",
			"human_density_gate": "OPEN",
			"state_injection_detected": false,
			"final_state": {
				"week": int(GameState.turn),
				"total_assets": float(GameState.get_total_asset_value()),
				"lifetime_peak_net_won": float(GameState.peak_asset),
				"player_route": str(GameState.player_route),
				"tendency": GameState.tendency.duplicate(true),
				"tendency_realized": str(GameState.tendency_realized),
				"flags": GameState.flags.duplicate(true),
				"ending_id": _ending_id,
			},
		}, _scene_script_path(get_tree().current_scene), terminal_week)
		_trace_file.flush()
		_trace_file.close()
		_trace_file = null
	if success and _errors.is_empty():
		print("FULL_GAME_RUNTIME_TRACE_RUN_OK profile=%s weeks=%d story_occurrences=%d ending=%s product_go=HOLD human_density_gate=OPEN terminal_week=%d" % [
			_profile_id, _week_closed.size(), _story_occurrences.size(), _ending_id, terminal_week])
		call_deferred("_graceful_shutdown", 0)
	else:
		print("FULL_GAME_RUNTIME_TRACE_RUN_FAIL profile=%s errors=%s product_go=HOLD human_density_gate=OPEN" % [
			_profile_id, str(_errors)])
		call_deferred("_graceful_shutdown", 1)


func _graceful_shutdown(exit_code: int) -> void:
	# Keep the success/failure marker provisional until Godot has actually
	# released active playback objects. The runner treats every engine ERROR as
	# PENDING, so immediate headless quit must not leave an ending stinger alive.
	if GameState.run_started.is_connected(_on_run_started):
		GameState.run_started.disconnect(_on_run_started)
	if GameState.weekly_commitment_finalized.is_connected(
			_on_weekly_commitment_finalized):
		GameState.weekly_commitment_finalized.disconnect(
			_on_weekly_commitment_finalized)
	if GameState.game_over.is_connected(_on_game_over):
		GameState.game_over.disconnect(_on_game_over)
	if GameState.turn_advanced.is_connected(_on_calendar_advanced):
		GameState.turn_advanced.disconnect(_on_calendar_advanced)
	if SaveManager.save_completed.is_connected(_on_product_save_completed):
		SaveManager.save_completed.disconnect(_on_product_save_completed)
	await _release_audio_for_exit()
	await _release_active_scene_for_exit()
	await preload("res://tools/AudioMixClock.gd").drain(get_tree())
	get_tree().quit(exit_code)


func _release_audio_for_exit() -> void:
	# MainGame can start the ending WAV on the same frame the sixth page is
	# observed. Stop every live player, detach its stream, and drain the audio
	# mix thread before quitting. This is teardown only; trace state is already
	# sealed and no gameplay outcome is changed.
	for raw_tween in get_tree().get_processed_tweens():
		if raw_tween is Tween and (raw_tween as Tween).is_valid():
			(raw_tween as Tween).kill()
	if BGMPlayer.has_method("stop"):
		BGMPlayer.stop()
	_detach_audio_streams(get_tree().root)
	var raw_pool: Variant = AudioManager.get("_pool")
	if raw_pool is Array:
		for raw_player in raw_pool:
			if raw_player is AudioStreamPlayer:
				var player := raw_player as AudioStreamPlayer
				player.stop()
				player.stream = null
	var raw_sounds: Variant = AudioManager.get("_sounds")
	if raw_sounds is Dictionary:
		(raw_sounds as Dictionary).clear()
	await AudioManager.drain_pending_timers_for_exit()
	await _drain_audio_server_after_stop()
	await get_tree().process_frame
	await get_tree().process_frame


func _drain_audio_server_after_stop() -> void:
	# Godot 4.6 observes a newly stopped playback on one audio-mix boundary and
	# can leave its deletion until the following boundary. Measure the current
	# phase plus one complete mix period, then let one owned Timer cross both
	# boundaries before quitting. The shell still fails closed on every leak.
	if not is_instance_valid(_audio_mix_drain_timer):
		_audio_mix_drain_timer = Timer.new()
		_audio_mix_drain_timer.name = "AudioMixDrainTimer"
		_audio_mix_drain_timer.one_shot = true
		_audio_mix_drain_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_audio_mix_drain_timer)
	# Read elapsed time first. If a mix lands between these two calls, the
	# resulting window grows conservatively instead of collapsing to the margin.
	var time_since_last_mix: float = maxf(
		0.0, float(AudioServer.get_time_since_last_mix()))
	var time_to_next_mix: float = maxf(
		0.0, float(AudioServer.get_time_to_next_mix()))
	var mix_period_seconds := time_since_last_mix + time_to_next_mix
	var drain_seconds := clampf(
		time_to_next_mix + mix_period_seconds
			+ AUDIO_MIX_DRAIN_MARGIN_SECONDS,
		AUDIO_MIX_DRAIN_MARGIN_SECONDS,
		AUDIO_MIX_DRAIN_MAX_SECONDS)
	_audio_mix_drain_timer.start(drain_seconds)
	await _audio_mix_drain_timer.timeout


func _detach_audio_streams(root: Node) -> void:
	if root is AudioStreamPlayer:
		(root as AudioStreamPlayer).stop()
		(root as AudioStreamPlayer).stream = null
	elif root is AudioStreamPlayer2D:
		(root as AudioStreamPlayer2D).stop()
		(root as AudioStreamPlayer2D).stream = null
	elif root is AudioStreamPlayer3D:
		(root as AudioStreamPlayer3D).stop()
		(root as AudioStreamPlayer3D).stream = null
	for child in root.get_children():
		_detach_audio_streams(child)


func _release_active_scene_for_exit() -> void:
	# A failed target can finish while the last ending surface still owns loaded
	# textures/resources. Release that product scene before the non-zero quit so
	# a profile failure stays a clean profile failure instead of an ObjectDB leak.
	var active_scene := get_tree().current_scene
	if not is_instance_valid(active_scene) or active_scene == self:
		return
	get_tree().current_scene = null
	active_scene.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _fail(message: String) -> void:
	if message.is_empty() or message in _errors:
		return
	_errors.append(message)
	_fatal = true
	if _trace_file != null:
		_record("trace_error", "error:%s:%06d" % [
			_profile_id, _errors.size()], {
			"message": message,
			"state": _state_snapshot(),
		}, _scene_script_path(get_tree().current_scene))


func _record(
		record_type: String, occurrence_id: String, payload: Dictionary,
		scene_path: String = "", forced_week: int = -1) -> void:
	if _trace_file == null:
		return
	_sequence += 1
	var week := forced_week if forced_week > 0 else int(GameState.turn)
	var resolved_scene_path := scene_path
	if resolved_scene_path.is_empty():
		resolved_scene_path = TRACE_SCRIPT
	var row := {
		"schema_version": TRACE_SCHEMA_VERSION,
		"record_type": record_type,
		"sequence": _sequence,
		"candidate_commit": _candidate_commit,
		"candidate_tree": _candidate_tree,
		"candidate_dirty": _candidate_dirty,
		"profile_id": _profile_id,
		"profile_hash": _profile_hash,
		"seed": int(_profile.get("seed", 0)),
		"locale": str(_profile.get("locale", "ko")),
		"week": week,
		"month": mini(60, int((week - 1) / 4) + 1),
		"chapter": mini(5, int((week - 1) / 48) + 1),
		"scene_path": resolved_scene_path,
		"occurrence_id": occurrence_id,
		"state_injection": false,
		"payload": payload,
	}
	_trace_file.store_line(JSON.stringify(row))
	_trace_file.flush()


func _state_snapshot() -> Dictionary:
	return {
		"turn": int(GameState.turn),
		"money": float(GameState.money),
		"total_assets": float(GameState.get_total_asset_value()),
		"health": int(GameState.health),
		"mental": int(GameState.mental),
		"player_route": str(GameState.player_route),
		"tendency": GameState.tendency.duplicate(true),
		"tendency_realized": str(GameState.tendency_realized),
		"week_routine": GameState.week_routine.duplicate(true),
		"flags": GameState.flags.duplicate(true),
		"event_log": GameState.event_log.duplicate(true),
		"deferred_events": GameState.deferred_events.duplicate(true),
		"pending_story_queue": GameState.pending_story_queue.duplicate(true),
		"pending_weekly_commitment": GameState.pending_weekly_commitment.duplicate(true),
		"weekly_commitments": GameState.weekly_commitments.duplicate(true),
		"chapter5_causal": GameState.chapter5_causal_state.duplicate(true),
		"chapter5_finale": GameState.chapter5_finale_state.duplicate(true),
	}


func _state_delta(before: Dictionary, after: Dictionary) -> Dictionary:
	return {
		"scalar": _dictionary_delta(
			{
				"turn": before.get("turn"),
				"money": before.get("money"),
				"total_assets": before.get("total_assets"),
				"health": before.get("health"),
				"mental": before.get("mental"),
				"player_route": before.get("player_route"),
				"tendency": before.get("tendency"),
				"tendency_realized": before.get("tendency_realized"),
			},
			{
				"turn": after.get("turn"),
				"money": after.get("money"),
				"total_assets": after.get("total_assets"),
				"health": after.get("health"),
				"mental": after.get("mental"),
				"player_route": after.get("player_route"),
				"tendency": after.get("tendency"),
				"tendency_realized": after.get("tendency_realized"),
			}),
		"flags": _dictionary_delta(
			before.get("flags", {}), after.get("flags", {})),
		"event_log": _array_delta(
			before.get("event_log", []), after.get("event_log", [])),
		"deferred": _array_delta(
			before.get("deferred_events", []), after.get("deferred_events", [])),
		"commitment": {
			"pending": _dictionary_delta(
				before.get("pending_weekly_commitment", {}),
				after.get("pending_weekly_commitment", {})),
			"ledger": _array_delta(
				before.get("weekly_commitments", []),
				after.get("weekly_commitments", [])),
		},
		"chapter5_causal": _dictionary_delta(
			before.get("chapter5_causal", {}),
			after.get("chapter5_causal", {})),
		"chapter5_finale": _dictionary_delta(
			before.get("chapter5_finale", {}),
			after.get("chapter5_finale", {})),
	}


func _dictionary_delta(before_raw: Variant, after_raw: Variant) -> Dictionary:
	var before: Dictionary = before_raw if before_raw is Dictionary else {}
	var after: Dictionary = after_raw if after_raw is Dictionary else {}
	var added := {}
	var removed: Array[String] = []
	var changed := {}
	for raw_key in after.keys():
		var key := str(raw_key)
		if not before.has(raw_key):
			added[key] = after[raw_key]
		elif JSON.stringify(before[raw_key]) != JSON.stringify(after[raw_key]):
			changed[key] = {"before": before[raw_key], "after": after[raw_key]}
	for raw_key in before.keys():
		if not after.has(raw_key):
			removed.append(str(raw_key))
	removed.sort()
	return {"added": added, "removed": removed, "changed": changed}


func _array_delta(before_raw: Variant, after_raw: Variant) -> Dictionary:
	var before: Array = before_raw if before_raw is Array else []
	var after: Array = after_raw if after_raw is Array else []
	var prefix := 0
	while prefix < before.size() and prefix < after.size() \
			and JSON.stringify(before[prefix]) == JSON.stringify(after[prefix]):
		prefix += 1
	return {
		"before_count": before.size(),
		"after_count": after.size(),
		"common_prefix_count": prefix,
		"removed_tail": before.slice(prefix),
		"appended_tail": after.slice(prefix),
	}


func _event_source_text(event: Dictionary) -> String:
	var fragments: Array[String] = []
	for key in ["description", "text"]:
		if event.has(key):
			_collect_variant_text(event[key], fragments)
	return "\n\n".join(fragments)


func _runtime_story_pages(story: Node) -> String:
	var fragments: Array[String] = []
	var raw_pages: Variant = story.get("_paragraphs")
	if raw_pages is Array:
		for raw_page in raw_pages as Array:
			_collect_variant_text(raw_page, fragments)
	return "\n\n".join(fragments)


func _collect_variant_text(value: Variant, output: Array[String]) -> void:
	if value is String:
		if not str(value).strip_edges().is_empty():
			output.append(str(value))
	elif value is Array:
		for item in value as Array:
			_collect_variant_text(item, output)
	elif value is Dictionary:
		var row: Dictionary = value
		for key in ["text", "body", "description"]:
			if row.has(key):
				_collect_variant_text(row[key], output)


func _text_stats(text: String) -> Dictionary:
	var normalized := text.replace("\r\n", "\n").replace("\r", "\n")
	var paragraphs: Array[String] = []
	for raw_paragraph in normalized.split("\n\n", false):
		var paragraph := str(raw_paragraph).strip_edges()
		if not paragraph.is_empty():
			paragraphs.append(paragraph)
	var joined := "\n\n".join(paragraphs)
	return {
		"paragraph_count": paragraphs.size(),
		"char_count": joined.length(),
		"sha256": _sha256_text(joined),
	}


func _story_is_control(story: Node, event: Dictionary) -> bool:
	var event_id := str(event.get("id", ""))
	return bool(story.get("_is_chapter_card")) \
		or event_id.begins_with("chapter_card_") \
		or str(event.get("category", "")) in ["chapter", "system", "tutorial"]


func _chapter5_same_turn_pair(previous_id: String, event_id: String) -> bool:
	if previous_id.is_empty() or event_id.is_empty():
		return false
	var previous_owned := GameState.chapter5_causal_is_owned_event(previous_id) \
		or GameState.chapter5_finale_is_owned_event(previous_id)
	var current_owned := GameState.chapter5_causal_is_owned_event(event_id) \
		or GameState.chapter5_finale_is_owned_event(event_id)
	return previous_owned and current_owned


func _scene_script_path(scene: Node) -> String:
	if not is_instance_valid(scene):
		return "res://tools/FullGameRuntimeTrace.gd"
	var script := scene.get_script() as Script
	return script.resource_path if script != null \
		else "res://tools/FullGameRuntimeTrace.gd"


func _story_signature_for(story: Node) -> String:
	var current: Variant = story.get("_current")
	return ":%s:%d:%d:%s:%s:%s:%s" % [
		str((current as Dictionary).get("id", "")) if current is Dictionary else "",
		int(story.get("_dialogue_log_event_serial")),
		int(story.get("_para_index")),
		str(story.get("_typing")),
		str(story.get("_showing_choices")),
		str(story.get("_pending_after_result")),
		str(story.get("_transitioning")),
	]


func _main_signature_for(main: Node) -> String:
	var shift := main.get_node_or_null("WorkShift")
	if is_instance_valid(shift):
		return ":field:%d:%s:%d:%s" % [shift.index, shift.phase, shift.selected, str(shift.rider if shift.kind == "delivery" else shift.held)]
	var modal := main.get("modal_layer") as Control
	var cards_raw: Variant = main.get("_ap_grid_cards")
	return ":%s:%s:%d:%d:%s:%s%s" % [
		str(is_instance_valid(modal) and modal.visible),
		str(main.get("_modal_kind")),
		(cards_raw as Array).size() if cards_raw is Array else 0,
		int(GameState.action_points),
		str(main.get("pending_result_text")),
		str(GameState.is_game_over),
		_active_minigame_signature(main),
	]


func _active_minigame_node(main: Node) -> Node:
	if not bool(main.get("_minigame_overlay_active")):
		return null
	match str(main.get("_active_activity_id")):
		"commitment_task":
			return main.get("_commitment_task") as Node
		"job_hunt":
			return main.get("job_hunt_game") as Node
		"delivery":
			return main.get("aruba_game") as Node
		"racetrack":
			return main.get("racetrack") as Node
		"holdem":
			return main.get("holdem_club") as Node
		"trading":
			return main.get("trading_floor") as Node
		"scalping":
			return main.get("scalping_game") as Node
		"casino":
			return main.get("jeongseon_casino") as Node
	return null


func _active_minigame_signature(main: Node) -> String:
	if not bool(main.get("_minigame_overlay_active")):
		return ":mini:none"
	var activity_id := str(main.get("_active_activity_id"))
	var overlay := _active_minigame_node(main)
	if not is_instance_valid(overlay):
		return ":mini:%s:missing" % activity_id
	var focused := get_viewport().gui_get_focus_owner()
	var focus_identity := "none"
	if is_instance_valid(focused) and focused is Button \
			and overlay.is_ancestor_of(focused):
		focus_identity = "%d:%s" % [
			int(focused.get_instance_id()), str((focused as Button).text)]
	var state_bits: Array[String] = []
	match activity_id:
		"delivery":
			state_bits = [
				str(overlay.get("_mode")),
				str(overlay.get("_card_idx")),
				str(overlay.get("_card_waiting")),
				str(overlay.get("_conv_served")),
				str(overlay.get("_conv_selected")),
				str(overlay.get("_conv_feedback_slot")),
				str((overlay.get("_del_selected") as Array).size()),
			]
		"job_hunt":
			state_bits = [
				str(overlay.get("current_mode")),
				str(overlay.get("_q_idx")),
				str(overlay.get("_waiting")),
			]
	return ":mini:%s:%s:%s:%s" % [
		activity_id,
		focus_identity,
		",".join(state_bits),
		_sha256_text(_collect_control_text(overlay)),
	]


func _visible_choice_buttons(story: Node) -> Array[Button]:
	var result: Array[Button] = []
	var choice_box := story.get("_choice_box") as Control
	if is_instance_valid(choice_box):
		_collect_choice_buttons(choice_box, result)
	result.sort_custom(func(left: Button, right: Button) -> bool:
		return int(left.get_meta("choice_display_num", 0)) \
			< int(right.get_meta("choice_display_num", 0)))
	return result


func _collect_choice_buttons(root: Node, output: Array[Button]) -> void:
	if root is Button:
		var button := root as Button
		if _button_is_usable(button) and button.has_meta("choice_index"):
			output.append(button)
	if root is Control and not (root as Control).is_visible_in_tree():
		return
	for child in root.get_children():
		_collect_choice_buttons(child, output)


func _button_is_usable(button_raw: Variant) -> bool:
	# A deferred UI rebuild can leave a freed Object in focus/card bookkeeping
	# for one frame. Validate before the `is Button` test: Godot itself errors
	# when a freed Object is used as the left operand of `is`.
	if not is_instance_valid(button_raw):
		return false
	if not button_raw is Button:
		return false
	var button := button_raw as Button
	return button.is_inside_tree() \
		and button.is_visible_in_tree() \
		and not button.disabled \
		and button.focus_mode != Control.FOCUS_NONE


func _active_main_tutorial_overlay(root: Node) -> Control:
	if not is_instance_valid(root):
		return null
	for child in root.get_children():
		if child is Control \
				and not child.is_queued_for_deletion() \
				and (child as Control).is_visible_in_tree() \
				and _scene_script_path(child) == TUTORIAL_OVERLAY_SCRIPT:
			return child as Control
		var nested := _active_main_tutorial_overlay(child)
		if nested != null:
			return nested
	return null


func _focused_or_first_button(root: Node) -> Button:
	if not is_instance_valid(root):
		return null
	var focused := get_viewport().gui_get_focus_owner() as Button
	if _button_is_usable(focused) and root.is_ancestor_of(focused):
		return focused
	return _find_first_enabled_button(root)


func _select_visible_modal_button(root: Node, modal_kind: String) -> Button:
	var job_buttons: Array[Button] = []
	_collect_visible_meta_buttons(root, "ap_job_id", job_buttons)
	if modal_kind == "jobs":
		if not job_buttons.is_empty():
			return job_buttons[0]
		_fail("visible job modal has no enabled keyboard-focusable application")
		return null
	var study_buttons: Array[Button] = []
	_collect_visible_meta_buttons(root, "ap_study_type", study_buttons)
	if study_buttons.is_empty():
		return _focused_or_first_button(root)
	var modal_policy: Dictionary = _profile.get("modal_policy", {})
	var expected_study_type := int(modal_policy.get("study_type", -1))
	for button in study_buttons:
		if int(button.get_meta("ap_study_type")) == expected_study_type:
			return button
	_fail("profile study_type %d is absent from the visible study modal" % expected_study_type)
	return null


func _collect_visible_meta_buttons(
		root: Node, meta_key: String, output: Array[Button]) -> void:
	if not is_instance_valid(root):
		return
	if root is Button and _button_is_usable(root as Button) \
			and root.has_meta(meta_key):
		output.append(root as Button)
	if root is Control and not (root as Control).is_visible_in_tree():
		return
	for child in root.get_children():
		_collect_visible_meta_buttons(child, meta_key, output)


func _find_first_enabled_button(root: Node) -> Button:
	if root is Button and _button_is_usable(root as Button):
		return root as Button
	if root is Control and not (root as Control).is_visible_in_tree():
		return null
	for child in root.get_children():
		var found := _find_first_enabled_button(child)
		if found != null:
			return found
	return null


func _find_button_with_any_text(root: Node, candidates: Array[String]) -> Button:
	if root is Button and _button_is_usable(root as Button) \
			and str((root as Button).text) in candidates:
		return root as Button
	if root is Control and not (root as Control).is_visible_in_tree():
		return null
	for child in root.get_children():
		var found := _find_button_with_any_text(child, candidates)
		if found != null:
			return found
	return null


func _find_visible_meta_button(root: Node, meta_key: String) -> Button:
	if root is Button and _button_is_usable(root as Button) \
			and bool(root.get_meta(meta_key, false)):
		return root as Button
	if root is Control and not (root as Control).is_visible_in_tree():
		return null
	for child in root.get_children():
		var found := _find_visible_meta_button(child, meta_key)
		if found != null:
			return found
	return null


func _find_visible_meta_value_button(
		root: Node, meta_key: String, expected: Variant) -> Button:
	if root is Button and _button_is_usable(root as Button) \
			and root.has_meta(meta_key) \
			and root.get_meta(meta_key) == expected:
		return root as Button
	if root is Control and not (root as Control).is_visible_in_tree():
		return null
	for child in root.get_children():
		var found := _find_visible_meta_value_button(child, meta_key, expected)
		if found != null:
			return found
	return null


func _activate_button(button_raw: Variant) -> void:
	if not _button_is_usable(button_raw):
		# The product may rebuild the same visible surface between discovery and
		# this coroutine. Let the next driver frame discover its replacement.
		return
	var button := button_raw as Button
	button.grab_focus()
	if not _button_is_usable(button):
		return
	if not button.has_focus():
		button.grab_focus()
	var focused := get_viewport().gui_get_focus_owner()
	if focused != button:
		return
	await _send_key(KEY_ENTER, float(button.get_meta("hold_choice_seconds", 0.0)))


func _activate_settled_main_action_button(button_raw: Variant) -> void:
	# MainGame assigns its default AP focus with call_deferred after rebuilding
	# the board. Drain that product-owned request before choosing the profile's
	# exact visible card; otherwise the queued Enter can land on grid slot zero.
	await get_tree().process_frame
	if not _button_is_usable(button_raw):
		_fail("selected MainGame action disappeared before exact keyboard focus")
		return
	var button := button_raw as Button
	for _attempt in range(MAX_MAIN_ACTION_FOCUS_ATTEMPTS):
		button.grab_focus()
		await get_tree().process_frame
		if not _button_is_usable(button):
			_fail("selected MainGame action disappeared while settling exact keyboard focus")
			return
		var focused := get_viewport().gui_get_focus_owner()
		if focused == button:
			await _send_key(KEY_ENTER)
			return
	_fail(
		"visible MainGame action could not retain exact keyboard focus: "
		+ "week=%d action=%s grid=%d button=%d" % [
			int(_pending_main_action.get("week", -1)),
			str(_pending_main_action.get("action_id", "")),
			int(_pending_main_action.get("grid_index", -1)),
			int(_pending_main_action.get("button_instance_id", 0)),
		]
	)


func _send_key(keycode: Key, hold_seconds: float = 0.0) -> void:
	var pressed := InputEventKey.new()
	pressed.keycode = keycode
	pressed.physical_keycode = keycode
	pressed.pressed = true
	Input.parse_input_event(pressed)
	await get_tree().process_frame
	if hold_seconds > 0.0:
		await get_tree().create_timer(hold_seconds + 0.1).timeout
	var released := pressed.duplicate() as InputEventKey
	released.pressed = false
	Input.parse_input_event(released)
	await get_tree().process_frame


func _collect_control_text(root: Node) -> String:
	var fragments: Array[String] = []
	_collect_control_text_recursive(root, fragments)
	return "\n".join(fragments)


func _collect_control_text_recursive(root: Node, output: Array[String]) -> void:
	if root is Label and (root as Label).is_visible_in_tree():
		output.append(str((root as Label).text))
	elif root is Button and (root as Button).is_visible_in_tree():
		output.append(str((root as Button).text))
	elif root is RichTextLabel and (root as RichTextLabel).is_visible_in_tree():
		output.append(str((root as RichTextLabel).get_parsed_text()))
	for child in root.get_children():
		_collect_control_text_recursive(child, output)


func _sha256_text(text: String) -> String:
	return _sha256_bytes(text.to_utf8_buffer())


func _sha256_bytes(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	# Godot reports an engine error for update(PackedByteArray()) even though
	# SHA-256 of the empty message is well-defined. finish() directly yields it.
	if not bytes.is_empty():
		context.update(bytes)
	return context.finish().hex_encode()


func _on_run_started() -> void:
	_run_started_observed = true


func _on_game_over(ending_id: String) -> void:
	_ending_id = ending_id
