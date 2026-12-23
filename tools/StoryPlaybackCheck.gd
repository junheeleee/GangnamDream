extends Node

const CORE_LOOP := preload("res://systems/DemoCoreLoopV2.gd")
const STORY_MODE_SCRIPT := preload("res://scenes/StoryMode.gd")
const CHAPTER5_CAUSAL_FIXTURE := preload("res://systems/Chapter5CausalRoute.gd")
const AUTO_REPLAY_ROOT := "arc_date_park_daeun"
const DIRECT_CONTINUE_EVENTS := [
	"story_flashforward",
	"story_arrival",
	"story_knee_door",
	"story_knee_witness",
	"story_last_payment_wait",
	"story_last_payment_exit",
	"story_pressure",
	"v2_opening_application_send",
]
const DEMO_SAME_LOCATION_EDGES := [
	["story_knee_door", "story_knee_witness"],
	["story_knee_witness", "story_knee_choice"],
	["story_last_payment_wait", "story_last_payment_word"],
]
const DEMO_REMOTE_EDGES := [
	["story_last_payment_exit", "story_prologue_dad"],
]
const DEMO_CLASSIFIED_TRANSITION_EDGES := {
	"memory_cut": ["story_arrival", "story_knee_door"],
	"time_cut": ["story_knee_choice", "story_last_payment_wait"],
	"explicit_move": ["story_prologue_dad", "story_prologue_goal"],
}
const DEMO_QUEUE_ONLY_EDGES := [
	["story_prologue_meal", "v2_opening_application_send", "time_cut"],
	["v2_opening_application_send", "arc_intro_01_meal", "explicit_move"],
	["arc_intro_01_meal", "v2_opening_return_math", "time_cut"],
]

var _story: Control
var _chapter5_surface_cases := 0
var _chapter5_surface_pages := 0

func _ready() -> void:
	# A source-tree QA run must never borrow retail/manual slots, even on macOS
	# where XDG_DATA_HOME is not the platform's user:// namespace selector.
	# ProjectSettings changes stay in this process; project.godot is never saved.
	var qa_namespace := "GangnamDream_StoryPlaybackQA_%d_%d" % [
		OS.get_process_id(), int(Time.get_unix_time_from_system())]
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", qa_namespace)
	if not OS.get_user_data_dir().ends_with(qa_namespace) \
			or DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir()) != OK:
		_fail("StoryPlayback refused to run outside a new isolated QA namespace")
		return
	print("STORY_PLAYBACK_QA_USER_DIR=%s" % OS.get_user_data_dir())
	# Let deferred autoload settings load before the matrix selects KO/EN.
	await get_tree().process_frame
	if "--choice-recall-marker-only" in OS.get_cmdline_user_args():
		if not await _check_choice_recall_marker():
			return
		await _stop_test_audio()
		print("STORY_CHOICE_RECALL_MARKER_ONLY_OK cases=50 locales=5 no_choice_commit=1")
		get_tree().quit(0)
		return
	if "--chapter5-scene-context-only" in OS.get_cmdline_user_args():
		if not await _check_chapter5_scene_context_playback():
			return
		await _stop_test_audio()
		print("CHAPTER5_SCENE_CONTEXT_PLAYBACK_OK cases=%d pages=%d ko_en=1 homes=unmarried-wedding-divorced sequential_pages=1" % [
			_chapter5_surface_cases, _chapter5_surface_pages])
		get_tree().quit(0)
		return
	if not await _check_default_auto_contract():
		return
	await _free_story_fixture()
	if not await _check_story_header_and_clock():
		return
	if not await _check_story_text_pagination():
		return
	await _free_story_fixture()
	if not await _check_accept_hold_boundary():
		return
	await _free_story_fixture()
	if not await _check_choice_burst():
		return
	if not await _check_direction_hold_reading_boundary():
		return
	await _free_story_fixture()
	if not await _check_choice_recall_marker():
		return
	await _free_story_fixture()
	if not await _spawn_story_fixture():
		return

	_story.call("_set_auto_mode", true, false)
	for _step in range(12):
		if bool(_story.get("_showing_choices")):
			break
		if bool(_story.get("_typing")):
			_story.call("_complete_typing")
		_story.set("_auto_wait", 0.0)
		await get_tree().process_frame
		await get_tree().process_frame

	if not bool(_story.get("_showing_choices")):
		_fail("auto playback did not stop at the choice")
		return
	var event_id := str((_story.get("_current") as Dictionary).get("id", ""))
	await get_tree().create_timer(0.12).timeout
	if not bool(_story.get("_showing_choices")) or str((_story.get("_current") as Dictionary).get("id", "")) != event_id:
		_fail("auto playback selected or skipped a choice")
		return

	var toggle := InputEventKey.new()
	toggle.keycode = KEY_A
	toggle.pressed = true
	Input.parse_input_event(toggle)
	await get_tree().process_frame
	if bool(_story.get("_auto_mode")):
		_fail("keyboard auto toggle did not turn playback off")
		return
	await _free_story_fixture()
	if not await _check_direct_continue_contract():
		return
	await _free_story_fixture()
	if not await _check_classified_scene_transitions():
		return
	await _free_story_fixture()
	if not _check_queue_only_transition_contracts():
		return
	if not await _check_v2_fresh_guided_handoff():
		return
	await _free_story_fixture()
	if not await _check_same_location_handoff():
		return
	await _free_story_fixture()
	if not await _check_wallet_meal_consent_handoff():
		return
	await _free_story_fixture()
	if not await _check_chapter5_scene_context_playback():
		return
	await _stop_test_audio()
	# Covered handoff fixtures intentionally leave a deferred scene replacement
	# pending until quit. Keep their transition click silent so that final frame
	# does not strand a one-shot stream while still avoiding a scene flash.
	AudioManager.sfx_enabled = false
	if not _check_covered_story_handoff():
		return
	if not _check_v2_covered_preplan_handoff():
		return

	print(
		"STORY_PLAYBACK_CHECK_OK auto=manual_default/session_opt_in replay=manual direct=%d classified=%d queue_only=%d same_location=%d " % [
			DIRECT_CONTINUE_EVENTS.size(), DEMO_CLASSIFIED_TRANSITION_EDGES.size(),
			DEMO_QUEUE_ONLY_EDGES.size(), DEMO_SAME_LOCATION_EDGES.size()
		]
		+ "direct_commit=1 hints=ko_en_xbox_ps_nintendo choice_commit=0 "
		+ "fresh_guided=1 story_send_writes=0 legacy_paused_send=1 "
		+ "wallet_consent=invite-accept-arrival/decline-no-arrival "
		+ "chapter5_scene_context=%dcases/%dpages/ko-en/3homes " % [
			_chapter5_surface_cases, _chapter5_surface_pages]
		+ "legacy_covered=1 typed_w1_covered=1"
	)
	get_tree().quit(0)

func _check_story_text_pagination() -> bool:
	var original_size := str(SaveManager.get_setting("story_text_size", "standard"))
	if not await _spawn_story_fixture("arc_sangchul_01_answer"):
		return false
	var choices: Array = (_story.get("_current") as Dictionary).get("choices", [])
	if choices.is_empty():
		_fail("long-result fixture has no choice")
		return false
	# Exercise a guaranteed long paragraph even when the writer splits the
	# original speech into several exchanges. Also verify each real answer.
	var speech := str(choices[0].get("result_text", "")).replace("\n\n", " ")
	var stress := " ".join([speech, speech, speech])
	for size_level in ["standard", "large"]:
		_story.call("_set_story_text_size", size_level)
		if not _check_result_pages(stress, size_level, true):
			return false
		for choice in choices:
			if not _check_result_pages(str(choice.get("result_text", "")), size_level, false):
				return false
	_story.call("_show_story_result_record", choices[0])
	if _story.get("_result_record_card") != null:
		_fail("StoryMode recreated a mechanical result card over authored prose")
		return false
	_story.call("_set_story_text_size", original_size)
	return true

func _check_result_pages(text: String, size_level: String, require_split: bool) -> bool:
	var page_data: Dictionary = _story.call("_story_page_data", text)
	var pages: Array = page_data.get("pages", [])
	var indices: Array = page_data.get("source_indices", [])
	if text.strip_edges().is_empty() or pages.size() != indices.size() or (require_split and pages.size() < 2):
		_fail("%s story result missing text, page breaks or source indices" % size_level)
		return false
	var paragraphs := text.split("\n\n")
	var cursor := 0
	for source in paragraphs.size():
		var remaining := paragraphs[source].strip_edges()
		while cursor < pages.size() and int(indices[cursor]) == source:
			var page := str(pages[cursor])
			if page.is_empty() or not remaining.begins_with(page) or not _story.call("_story_page_fits", page):
				_fail("%s story page %d clipped or changed paragraph %d" % [size_level, cursor, source])
				return false
			remaining = remaining.substr(page.length()).strip_edges()
			cursor += 1
		if not remaining.is_empty():
			_fail("%s story pagination lost text from paragraph %d" % [size_level, source])
			return false
	if cursor != pages.size():
		_fail("%s story pagination returned stray pages" % size_level)
		return false
	return true


func _spawn_story_fixture(
		event_id: String = "story_prologue_dad",
		disable_auto: bool = true,
		replay_mode: bool = false) -> bool:
	GameState.story_replay_mode = replay_mode
	GameState.pending_story_queue = [event_id]
	GameState.story_return_scene = "res://scenes/MainGame.tscn"
	_story = load("res://scenes/StoryMode.tscn").instantiate() as Control
	add_child(_story)
	await get_tree().process_frame
	await get_tree().process_frame
	if str((_story.get("_current") as Dictionary).get("id", "")) != event_id:
		_fail("story fixture did not load %s: actual=%s replay=%s queue=%s health=%d mental=%d assets=%s addiction=%d fatal=%s" % [
			event_id,
			str((_story.get("_current") as Dictionary).get("id", "")),
			str(GameState.story_replay_mode),
			str(_story.get("_queue")),
			int(GameState.health), int(GameState.mental),
			str(GameState.get_total_asset_value()),
			int(GameState.addiction_tendency),
			str(_story.call("_story_has_pending_fatal_state")),
		])
		return false
	if disable_auto:
		_story.call("_set_auto_mode", false, false, false)
	await _dismiss_time_card()
	return true

func _dismiss_time_card() -> void:
	if is_instance_valid(_story.get("_time_card")):
		await _send_accept_action(true)
		await _send_accept_action(false)
		var card: Node = _story.get("_time_card")
		if is_instance_valid(card):
			await Signal(card, "finished")

func _free_story_fixture() -> void:
	if is_instance_valid(_story):
		_story.queue_free()
		await get_tree().process_frame
	_story = null

func _check_story_header_and_clock() -> bool:
	for event_id in ["arc_intro_03_sns", "cafe_00", "arc_temptation_01"]:
		if not await _spawn_story_fixture(event_id):
			return false
		var hud := _story.get("_hud_panel") as Control
		var history := _story.get("_dialogue_log_button") as Button
		var settings := _story.get("_audio_settings_button") as Button
		if hud.visible or not history.is_visible_in_tree() or not settings.is_visible_in_tree():
			_fail("%s mixed its numeric HUD and story controls" % event_id)
			return false
		if event_id == "arc_intro_03_sns" and ((_story.get("_portrait_frame") as Control).visible \
				or (_story.get("_name_panel") as Control).visible):
			_fail("the SNS update exposed the silent viewpoint as a speaker")
			return false
		if event_id == "arc_temptation_01":
			_story.call("_show_choices")
			var timer := _story.get("_choice_countdown_bar") as ProgressBar
			var label := _story.get("_choice_countdown_label") as Label
			if hud.visible or not is_instance_valid(timer) or not timer.is_visible_in_tree() \
					or not is_equal_approx(timer.max_value, 12.0) \
					or not is_instance_valid(label) or not label.is_visible_in_tree():
				_fail("the twelve-second decision clock must be visible independently of the numeric HUD")
				return false
		await _free_story_fixture()
	return true

func _check_default_auto_contract() -> bool:
	var original_replay_mode := GameState.story_replay_mode
	if not await _spawn_story_fixture("story_prologue_dad", false, false):
		return false
	if bool(_story.get("_auto_mode")):
		_fail("fresh story playback enabled auto before player consent")
		return false
	_story.call("_set_auto_mode", true, false, true)
	if not bool(_story.get("_auto_mode")):
		_fail("player could not enable auto for the current app session")
		return false
	await _free_story_fixture()

	var meta_before_gallery_fixture := MetaProgression.data.duplicate(true)
	if not _seed_gallery_replay_pair(AUTO_REPLAY_ROOT):
		_fail("auto contract could not seed a valid gallery replay pair")
		return false
	if not await _spawn_story_fixture(AUTO_REPLAY_ROOT, false, true):
		return false
	if bool(_story.get("_auto_mode")):
		_fail("read-only replay did not default to manual playback")
		return false
	await _free_story_fixture()
	# Later live fixtures legitimately persist their own seen scenes. Remove the
	# in-memory gallery seed first so it can never hitchhike into a developer's
	# real meta file during a direct test run.
	MetaProgression.data = meta_before_gallery_fixture

	if not await _spawn_story_fixture("story_prologue_dad", false, false):
		return false
	if not bool(_story.get("_auto_mode")):
		_fail("read-only replay overwrote the player-enabled session preference")
		return false
	GameState.story_replay_mode = original_replay_mode
	return true

func _seed_gallery_replay_pair(root_id: String) -> bool:
	var producer := STORY_MODE_SCRIPT.new()
	var selectors: Dictionary = {}
	var choices: Dictionary = {}
	for event_id in MetaProgression.gallery_replay_closure_ids(root_id):
		var event: Dictionary = DataRegistry.find_event(event_id)
		if event.is_empty():
			producer.free()
			return false
		selectors[event_id] = producer.call(
			"_live_gallery_selector_matches", event)
		choices[event_id] = producer.call(
			"_live_gallery_visible_choice_indices", event)
	producer.free()
	var snapshot := MetaProgression.build_scene_replay_snapshot(
		root_id, selectors, choices)
	if snapshot.is_empty():
		return false
	# This playback check owns only an in-memory fixture. Persistence and atomic
	# pairing are covered by GalleryReplaySnapshotCheck, so a direct developer
	# run must not write a gallery unlock into their real meta save.
	var raw_seen: Variant = MetaProgression.data.get("seen_scenes", [])
	var seen: Array = (raw_seen as Array).duplicate() if raw_seen is Array else []
	if not seen.has(root_id):
		seen.append(root_id)
	var raw_snapshots: Variant = MetaProgression.data.get(
		"scene_replay_snapshots", {})
	var snapshots: Dictionary = (raw_snapshots as Dictionary).duplicate(true) \
		if raw_snapshots is Dictionary else {}
	snapshots[root_id] = snapshot.duplicate(true)
	MetaProgression.data["seen_scenes"] = seen
	MetaProgression.data["scene_replay_snapshots"] = snapshots
	return MetaProgression.has_valid_scene_replay_pair(root_id)

func _check_accept_hold_boundary() -> bool:
	var original_language := LocaleManager.language
	LocaleManager.set_language("en")
	ControllerHints.force_brand_for_qa(ControllerHints.Brand.XBOX)
	if not await _spawn_story_fixture("hyunsu_reunion_meet"):
		return false
	var paragraphs: Array = _story.get("_paragraphs")
	if paragraphs.size() < 3:
		_fail("story fixture needs at least three prose paragraphs")
		return false
	_story.call("_complete_typing")
	var continue_hint := _story.get("_continue_hint") as Label
	if not is_instance_valid(continue_hint):
		_fail("story continue hint is missing")
		return false
	for hint_fixture in [
			[ControllerHints.Brand.XBOX, "A"],
			[ControllerHints.Brand.PLAYSTATION, "Cross"],
			[ControllerHints.Brand.NINTENDO, "MonoB"],
	]:
		ControllerHints.force_brand_for_qa(hint_fixture[0])
		var south_label := ControllerHints.PICTURES.picture(hint_fixture[1])
		LocaleManager.set_language("en")
		_story.call("_refresh_continue_hint_text")
		if continue_hint.text != "%s Advance · Hold to read" % south_label:
			_fail("English gamepad hold hint is missing or mislabeled for %s" % south_label)
			return false
		if not _hint_fits(continue_hint):
			_fail("English gamepad hold hint overflows for %s" % south_label)
			return false
		LocaleManager.set_language("ko")
		_story.call("_refresh_continue_hint_text")
		if continue_hint.text != "%s 진행 · 길게 읽기" % south_label:
			_fail("Korean gamepad hold hint is missing or mislabeled for %s" % south_label)
			return false
		if not _hint_fits(continue_hint):
			_fail("Korean gamepad hold hint overflows for %s" % south_label)
			return false
	ControllerHints.force_brand_for_qa(ControllerHints.Brand.XBOX)
	LocaleManager.set_language("en")
	_story.call("_refresh_continue_hint_text")
	var event_id := str((_story.get("_current") as Dictionary).get("id", ""))
	await _send_accept_action(true)
	for _step in range(16):
		_story.call("_process", 0.20)
		if not bool(_story.get("_advance_hold_active")):
			break
	var final_index := paragraphs.size() - 1
	if int(_story.get("_para_index")) != final_index or bool(_story.get("_typing")):
		_fail("one held accept did not flow to the final prose paragraph")
		return false
	if bool(_story.get("_showing_choices")) \
			or str((_story.get("_current") as Dictionary).get("id", "")) != event_id:
		_fail("held accept crossed the prose boundary")
		return false
	_story.call("_refresh_continue_hint_text")
	if continue_hint.text != ControllerHints.PICTURES.picture("A") + " Advance":
		_fail("final paragraph still advertises a hold that cannot cross the boundary")
		return false
	await _send_accept_action(false)
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space)
	await get_tree().process_frame
	if not bool(_story.get("_showing_choices")):
		_fail("a fresh accept did not open the choice after held prose")
		return false
	_story.call("_process", 1.0)
	if not bool(_story.get("_showing_choices")) \
			or str((_story.get("_current") as Dictionary).get("id", "")) != event_id:
		_fail("held prose input selected a choice or crossed events")
		return false
	var release := space.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await get_tree().process_frame
	if not bool(_story.get("_showing_choices")) or str((_story.get("_current") as Dictionary).get("id", "")) != event_id:
		_fail("Space release selected the newly visible choice")
		return false
	ControllerHints.clear_qa_override()
	LocaleManager.set_language(original_language)
	return true

func _tap_prose_button(key: Key = KEY_NONE, button: JoyButton = JOY_BUTTON_A) -> void:
	for down in [true, false]:
		if key == KEY_NONE:
			var pad := InputEventJoypadButton.new()
			pad.button_index = button
			pad.pressed = down
			get_viewport().push_input(pad, true)
		else:
			var keyboard := InputEventKey.new()
			keyboard.keycode = key
			keyboard.pressed = down
			get_viewport().push_input(keyboard, true)


func _check_choice_burst() -> bool:
	for key in [KEY_NONE, KEY_ENTER, KEY_SPACE]:
		GameState.start_new_game()
		if not await _spawn_story_fixture("story_knee_choice"):
			return false
		_story.call("_finish_story_scene_transition")
		_story.set("_para_index", (_story.get("_paragraphs") as Array).size() - 1)
		_story.call("_finish_direction_beat")
		_story.call("_complete_typing")
		if _story.get("_direction_hold_active"):
			_story.call("_process", 2.1)
		var before := GameState.events_seen
		_tap_prose_button(key)
		var first := get_viewport().gui_get_focus_owner()
		if not _story.get("_showing_choices") or first == null or first.get_meta("choice_index", -1) != 0:
			_fail("fresh prose press did not focus the first answer for %s" % key)
			return false
		for tap in range(4):
			_tap_prose_button(key)
			if not _story.get("_showing_choices") or GameState.events_seen != before \
					or get_viewport().gui_get_focus_owner() != first:
				_fail("prose burst chose an answer for %s at tap %d" % [key, tap])
				return false
		var expected := 0
		if key == KEY_NONE:
			_tap_prose_button(KEY_NONE, JOY_BUTTON_DPAD_DOWN)
			var next := get_viewport().gui_get_focus_owner()
			if next == null or next.get_meta("choice_index", -1) != 1:
				_fail("D-pad could not move off the first answer during a burst")
				return false
			expected = 1
		else:
			await get_tree().create_timer(0.26).timeout
		_tap_prose_button(key)
		if GameState.events_seen != before + 1 or _story.get("_pending_result_choice_index") != expected:
			_fail("fresh confirmation did not commit just the intended answer for %s" % key)
			return false
		await _free_story_fixture()
	print("STORY_BURST_OK devices=South/Enter/Space blocked=12 focus=0->1 commits=3")
	return true


func _check_direction_hold_reading_boundary() -> bool:
	# Contract regression only: the real localized multi-choice root must retain
	# its final page after authored hold. This is not a native/user repro claim.
	var state_before: Dictionary = GameState.serialize().duplicate(true)
	var pending_before: Array = GameState.pending_story_queue.duplicate(true)
	var return_before := GameState.story_return_scene
	var event_before: Dictionary = EventManager.current_event.duplicate(true)
	var meta_before: Dictionary = MetaProgression.data.duplicate(true)
	var language_before := LocaleManager.language
	var cases := [
		{"language": "ko", "mode": "natural"},
		{"language": "ko", "mode": "instant"},
		{"language": "en", "mode": "natural"},
		{"language": "en", "mode": "instant"},
		{"language": "en", "mode": "held"},
		{"language": "en", "mode": "auto"},
		{"language": "en", "mode": "settings"},
		{"language": "en", "mode": "history"},
	]
	var completed := 0
	var failure := ""
	for case in cases:
		await _free_story_fixture()
		LocaleManager.set_language(str(case["language"]))
		if not await _spawn_story_fixture("story_prologue_goal"):
			return false
		if bool(_story.get("_story_scene_transition_active")):
			_story.call("_finish_story_scene_transition")
		var mode := str(case["mode"])
		var pages: Array = _story.get("_paragraphs")
		var event: Dictionary = _story.get("_current")
		var context := "%s/%s" % [case["language"], mode]
		if pages.is_empty() or (event.get("choices", []) as Array).size() != 3 \
				or bool(event.get("timed", false)) \
				or float((event.get("direction", {}) as Dictionary).get("hold", 0.0)) < 0.5:
			failure = "%s: actual hold/multi-choice fixture contract changed" % context
			break
		# Decode every page in order; never substitute a synthetic final string or
		# jump _para_index past the text whose reading boundary is under test.
		for page_index in range(pages.size()):
			if int(_story.get("_para_index")) != page_index:
				failure = "%s: skipped decoded page %d" % [context, page_index]
				break
			if bool(_story.get("_direction_beat_waiting")):
				_story.call("_on_advance")
			if page_index + 1 < pages.size():
				_story.call("_complete_typing")
				_story.call("_on_advance")
				continue
			if mode == "auto":
				_story.call("_set_auto_mode", true, false, false)
			if mode == "natural":
				var interval := float(_story.call("_direction_type_interval"))
				_story.call("_process", interval * str(pages[page_index]).length() + 0.02)
			elif mode == "held":
				await _send_accept_action(true)
			else:
				_story.call("_on_advance")
		if not failure.is_empty():
			break
		var body := _story.get("_body_lbl") as RichTextLabel
		var panel := _story.get("_text_panel") as Control
		var hint := _story.get("_continue_hint") as Label
		var final_text := str(pages[-1])
		if bool(_story.get("_typing")) or not bool(_story.get("_direction_hold_active")) \
				or body.text != final_text or not panel.visible:
			failure = "%s: final text did not enter its visible authored hold" % context
			break
		var before_release: Dictionary = GameState.serialize().duplicate(true)
		if mode in ["settings", "history"]:
			var popup_key := "_audio_settings_popup" if mode == "settings" else "_dialogue_log_popup"
			_story.call("_open_audio_settings" if mode == "settings" else "_open_dialogue_log")
			await get_tree().process_frame
			var remaining := float(_story.get("_direction_hold_remaining"))
			if not is_instance_valid(_story.get(popup_key)):
				failure = "%s: actual modal did not open" % context
				break
			_story.call("_process", 10.0)
			if not is_equal_approx(float(_story.get("_direction_hold_remaining")), remaining) \
					or body.text != final_text or bool(_story.get("_showing_choices")):
				failure = "%s: authored hold advanced behind the modal" % context
				break
			_story.call("_close_audio_settings" if mode == "settings" else "_close_dialogue_log")
			await get_tree().process_frame
		_story.call("_process", float(_story.get("_direction_hold_remaining")) + 0.10)
		if bool(_story.get("_direction_hold_active")) or bool(_story.get("_showing_choices")) \
				or body.text != final_text or not panel.visible or not hint.visible \
				or int(_story.get("_para_index")) != pages.size() - 1 \
				or GameState.serialize() != before_release:
			failure = "%s: hold expiry hid or committed final prose before a reading advance" % context
			break
		if mode == "auto":
			var wait := float(_story.get("_auto_wait"))
			if wait <= 0.0:
				failure = "%s: AUTO lost its reading wait after the authored hold" % context
				break
			_story.call("_process", wait * 0.5)
			if bool(_story.get("_showing_choices")) or not panel.visible:
				failure = "%s: AUTO hid prose before its reading delay elapsed" % context
				break
			_story.call("_process", wait)
		else:
			_story.call("_process", 10.0)
			if bool(_story.get("_showing_choices")) or not panel.visible \
					or float(_story.get("_auto_wait")) >= 0.0:
				failure = "%s: manual prose advanced without fresh input" % context
				break
			await _send_accept_action(false)
			await _send_accept_action(true)
		var beat := _story.get("_interaction_beat") as Control
		if not is_instance_valid(beat) or beat.name != "TraceWriteBeat":
			failure = "%s: final goal page did not open the handwriting beat" % context
			break
		if mode == "held":
			if not await _check_notebook_confirm(beat):
				failure = "%s: notebook confirm hold, pause or release failed" % context
				break
		else:
			beat.call("auto_complete")
		if not bool(_story.get("_showing_choices")) \
				or bool(_story.get("_pending_after_result")) \
				or str((_story.get("_current") as Dictionary).get("id", "")) != "story_prologue_goal" \
				or GameState.serialize() != before_release:
			failure = "%s: fresh advance did not open only the authored choices" % context
			break
		_story.call("_process", 10.0)
		if not bool(_story.get("_showing_choices")) or bool(_story.get("_pending_after_result")) \
				or GameState.serialize() != before_release:
			failure = "%s: AUTO/held input committed a choice without a new choice action" % context
			break
		await _send_accept_action(false)
		completed += 1
	await _free_story_fixture()
	GameState.call("_restore_serialized_snapshot_exact", state_before)
	GameState.pending_story_queue = pending_before
	GameState.story_return_scene = return_before
	EventManager.current_event = event_before
	MetaProgression.data = meta_before
	LocaleManager.set_language(language_before)
	if not failure.is_empty():
		_fail(failure)
		return false
	if completed != cases.size():
		_fail("authored-hold reading fixture inventory did not complete")
		return false
	print("STORY_DIRECTION_HOLD_READING_OK cases=8 ko_en=1 manual=4 held=1 auto=1 modal=2")
	return true

func _check_choice_recall_marker() -> bool:
	# These are renderer contracts, not human or native-player observations.
	# The positive path uses a real localized event and its real selected flag;
	# copied-object edge cases never edit DataRegistry or commit a choice.
	var state_before: Dictionary = GameState.serialize().duplicate(true)
	var pending_before: Array = GameState.pending_story_queue.duplicate(true)
	var return_before := GameState.story_return_scene
	var event_before: Dictionary = EventManager.current_event.duplicate(true)
	var meta_before: Dictionary = MetaProgression.data.duplicate(true)
	var language_before := LocaleManager.language
	var labels := {
		"ko": "지난 선택", "en": "An earlier choice", "ja": "以前の選択",
		"zh-CN": "之前的选择", "zh-TW": "之前的選擇",
	}
	var event_id := "arc_housing_new_life"
	var memory_flags := [
		"m4_housing_priority_runway", "m4_housing_priority_privacy",
		"m4_housing_priority_time",
	]
	var completed := 0
	var pages_read := 0
	var failure := ""
	for language in labels:
		await _free_story_fixture()
		LocaleManager.set_language(str(language))
		for flag in memory_flags:
			GameState.flags.erase(flag)
		GameState.flags[memory_flags[0]] = true
		GameState.housing = "oneroom"
		if not await _spawn_story_fixture(event_id):
			return false
		if bool(_story.get("_story_scene_transition_active")):
			_story.call("_finish_story_scene_transition")
		var event: Dictionary = (_story.get("_current") as Dictionary).duplicate(true)
		var memory: Dictionary = event.get("description_memory_if_known", {})
		if memory.size() != 3 or not memory.has(memory_flags[0]) \
				or not memory.has(memory_flags[1]) or not memory.has(memory_flags[2]):
			failure = "%s: actual recall fixture lost its authored memory selectors" % language
			break
		var base := str(event.get("description", ""))
		var first := str(memory[memory_flags[0]]).strip_edges()
		var second := str(memory[memory_flags[1]]).strip_edges()
		var third := str(memory[memory_flags[2]]).strip_edges()
		var marker := "[color=#9aa4b2][i]%s[/i][/color]" % labels[language]
		var prefix := "\n\n" + marker + "\n"
		var actual_expected := base + prefix + first
		var live_flags: Dictionary = GameState.flags.duplicate(true)
		var selected := "obligation_receipt:recall_qa:selected:first"
		var selected_duplicate := "obligation_receipt:recall_qa:selected:second"
		var deferred := "obligation_receipt:recall_qa:deferred:third"
		var cases := [
			{"name": "matching", "flags": [memory_flags[0]],
				"expected": actual_expected, "markers": 1},
			{"name": "unmatched", "flags": [], "expected": base, "markers": 0},
			{"name": "empty", "flags": [memory_flags[0]],
				"memory": {memory_flags[0]: " \n\t "}, "expected": base, "markers": 0},
			{"name": "empty-before-valid", "flags": [memory_flags[0], memory_flags[1]],
				"memory": {memory_flags[0]: " ", memory_flags[1]: second},
				"expected": base + prefix + second, "markers": 1},
			{"name": "ordinary-duplicate", "flags": memory_flags,
				"expected": actual_expected, "markers": 1},
			{"name": "replacement-only", "flags": [memory_flags[0]],
				"replacement": second, "memory": {}, "expected": second, "markers": 0},
			{"name": "replacement-and-memory", "flags": [memory_flags[0]],
				"replacement": second, "expected": second + prefix + first, "markers": 1},
			{"name": "gallery-retained", "flags": [], "replay": [memory_flags[0]],
				"expected": actual_expected, "markers": 1},
			{"name": "gallery-unmatched-live-flag", "flags": [memory_flags[0]],
				"replay": [], "expected": base, "markers": 0},
			{"name": "gallery-disposition-order", "flags": [],
				"replay": [memory_flags[0], selected, selected_duplicate, deferred],
				"memory": {memory_flags[0]: first, selected: second,
					selected_duplicate: third, deferred: third},
				"expected": actual_expected + prefix + second + prefix + third, "markers": 3},
		]
		for case in cases:
			GameState.flags = live_flags.duplicate(true)
			for flag in memory_flags:
				GameState.flags.erase(flag)
			for flag in case["flags"]:
				GameState.flags[str(flag)] = true
			var candidate := event.duplicate(true)
			if case.has("memory"):
				candidate["description_memory_if_known"] = case["memory"]
			if case.has("replacement"):
				candidate["description_if_known"] = {memory_flags[0]: case["replacement"]}
			_story.set("_read_only_replay", case.has("replay"))
			# A synthetic saved-selector fixture exercises the existing gallery
			# reader independently of today's live flags; it is not a replay GO.
			var selectors := {}
			selectors[event_id] = case.get("replay", [])
			_story.set("_gallery_replay_snapshot", {"selector_matches": selectors})
			var candidate_before := candidate.duplicate(true)
			var state_at_resolve: Dictionary = GameState.serialize().duplicate(true)
			var resolved := str(_story.call("_resolved_story_description", candidate))
			var expected := str(_story.call("_fmt", str(case["expected"])))
			if resolved != expected or resolved.count(marker) != int(case["markers"]) \
					or candidate != candidate_before or GameState.serialize() != state_at_resolve \
					or (_story.get("_current") as Dictionary) != event \
					or bool(_story.get("_showing_choices")) \
					or bool(_story.get("_pending_after_result")):
				failure = "%s/%s: recall marker text/style/order/selection boundary changed" % [
					language, case["name"]]
				break
			completed += 1
		if not failure.is_empty():
			break
		GameState.flags = live_flags
		_story.set("_read_only_replay", false)
		_story.set("_gallery_replay_snapshot", {})
		var state_at_read: Dictionary = GameState.serialize().duplicate(true)
		var pages: Array = _story.get("_paragraphs")
		var body := _story.get("_body_lbl") as RichTextLabel
		var panel := _story.get("_text_panel") as Control
		var marker_pages := 0
		for page_index in range(pages.size()):
			if int(_story.get("_para_index")) != page_index:
				failure = "%s: recall playback skipped actual decoded page %d" % [language, page_index]
				break
			if bool(_story.get("_direction_beat_waiting")):
				_story.call("_on_advance")
			_story.call("_complete_typing")
			var page := str(pages[page_index])
			if body.text != page or not body.bbcode_enabled or not panel.visible \
					or bool(_story.get("_showing_choices")) \
					or bool(_story.get("_pending_after_result")) \
					or GameState.serialize() != state_at_read \
					or (_story.get("_current") as Dictionary) != event:
				failure = "%s: recall page changed original text/order/choice state" % language
				break
			if page.contains(marker):
				marker_pages += 1
				if not body.get_parsed_text().contains(str(labels[language])) \
						or body.get_parsed_text().contains("[color="):
					failure = "%s: recall marker did not parse as styled visible text" % language
					break
				# Reuse the opt-in existing capture route; no new launcher or path.
				var capture_error := await _capture_chapter5_surface(event_id, "memory", 0, "recall")
				if not capture_error.is_empty():
					failure = "%s: %s" % [language, capture_error]
					break
			pages_read += 1
			if page_index + 1 < pages.size():
				_story.call("_on_advance")
		if not failure.is_empty():
			break
		if marker_pages != 1:
			failure = "%s: actual selected memory did not render exactly one marker" % language
			break
	await _free_story_fixture()
	GameState.call("_restore_serialized_snapshot_exact", state_before)
	GameState.pending_story_queue = pending_before
	GameState.story_return_scene = return_before
	EventManager.current_event = event_before
	MetaProgression.data = meta_before
	LocaleManager.set_language(language_before)
	if not failure.is_empty():
		_fail(failure)
		return false
	if completed != labels.size() * 10:
		_fail("recall marker fixture inventory did not complete")
		return false
	print("STORY_CHOICE_RECALL_MARKER_OK cases=%d locales=5 actual_pages=%d no_choice_commit=1" % [
		completed, pages_read])
	return true

func _check_direct_continue_contract() -> bool:
	var original_language := LocaleManager.language
	var original_state: Dictionary = GameState.serialize().duplicate(true)
	LocaleManager.set_language("en")
	ControllerHints.force_brand_for_qa(ControllerHints.Brand.XBOX)
	if not await _spawn_story_fixture("story_pressure"):
		return false

	var continue_hint := _story.get("_continue_hint") as Label
	for language in ["ko", "en"]:
		LocaleManager.set_language(language)
		for event_id in DIRECT_CONTINUE_EVENTS:
			var localized: Dictionary = DataRegistry.find_event(event_id)
			if localized.is_empty():
				_fail("direct-continue event is missing: %s" % event_id)
				return false
			_set_direct_fixture_state(localized)
			for hint_fixture in [
				[ControllerHints.Brand.XBOX, "A"],
				[ControllerHints.Brand.PLAYSTATION, "Cross"],
				[ControllerHints.Brand.NINTENDO, "MonoB"],
			]:
				ControllerHints.force_brand_for_qa(hint_fixture[0])
				_story.call("_refresh_continue_hint_text")
				var action_text := str(_story.call("_direct_continue_action_text"))
				var expected := "%s %s" % [ControllerHints.PICTURES.picture(hint_fixture[1]), action_text]
				if continue_hint.text != expected:
					_fail("direct action hint drifted for %s/%s" % [language, event_id])
					return false
				if not _hint_fits(continue_hint):
					_fail("direct action hint overflows for %s/%s" % [language, event_id])
					return false

	LocaleManager.set_language("en")
	ControllerHints.force_brand_for_qa(ControllerHints.Brand.XBOX)
	_set_direct_fixture_state(DataRegistry.find_event("story_flashforward"))
	_story.call("_set_auto_mode", true, false, false)
	_story.call("_complete_typing")
	if not bool(_story.get("_direction_hold_active")):
		_fail("cinematic direct action did not begin its authored hold")
		return false
	_story.call("_process", 2.1)
	if float(_story.get("_auto_wait")) < 0.0:
		_fail("cinematic hold did not return a direct action to auto playback")
		return false

	_set_direct_fixture_state(DataRegistry.find_event("story_pressure"))
	_story.call("_set_auto_mode", true, false, false)
	_story.call("_refresh_continue_hint_text")
	if continue_hint.text != ControllerHints.PICTURES.picture("A") + " Continue":
		_fail("the single-action job-app scene lost its Continue hint")
		return false

	# This direct action survives only for an old save paused on the former Send
	# screen. Its exact adjacent queue is the provenance required by StoryMode.
	GameState.start_new_game()
	if not CORE_LOOP.initialize_for_run(true):
		_fail("legacy paused-Send fixture could not initialize")
		return false
	GameState.turn = 1
	GameState.flags["prologue_done"] = true
	var legacy_roots: Array = CORE_LOOP.fresh_preplan_opening_roots()
	if legacy_roots != ["arc_intro_01_meal", "v2_opening_return_math"] \
			or not CORE_LOOP.fresh_w1_onboarding_snapshot().is_empty():
		_fail("legacy paused-Send fixture lost its no-marker adjacent queue")
		return false
	_story.set("_queue", legacy_roots.duplicate())
	_set_direct_fixture_state(DataRegistry.find_event(
		CORE_LOOP.OPENING_APPLICATION_EVENT_ID))
	_story.call("_set_auto_mode", true, false, false)
	_story.call("_refresh_continue_hint_text")
	if continue_hint.text != ControllerHints.PICTURES.picture("A") + " Send an application to Mirae Industrial Tech":
		_fail("V2 direct action does not state the committed Send")
		return false

	var legacy_before: Dictionary = GameState.serialize().duplicate(true)
	var events_before: int = GameState.events_seen
	_story.call("_arm_auto_advance", "final")
	_story.set("_auto_wait", 0.0)
	_story.call("_process", 0.01)
	if bool(_story.get("_showing_choices")) or not bool(_story.get("_pending_after_result")):
		_fail("auto direct action opened a fake choice rail or skipped its result")
		return false
	if GameState.intelligence != int(legacy_before.get("intelligence", 0)) \
			or GameState.events_seen != events_before + 1 \
			or not bool(GameState.flags.get("story_job_unlocked", false)) \
			or not bool(GameState.flags.get(
				"opening_interview_application_sent", false)) \
			or CORE_LOOP.application_status(
				"mirae_industrial_tech") != "submitted" \
			or CORE_LOOP.active_bundle_id() \
				!= CORE_LOOP.OPENING_INTERVIEW_BUNDLE_ID \
			or not CORE_LOOP.action_receipt(
				CORE_LOOP.W1_ONBOARDING_BUNDLE_ID).is_empty() \
			or GameState.has_weekly_commitment_for_turn(1):
		_fail("legacy direct Send lost its exact non-weekly application provenance")
		return false
	var legacy_after: Dictionary = GameState.serialize().duplicate(true)
	for _step in range(4):
		_story.call("_process", 0.40)
	if GameState.serialize() != legacy_after:
		_fail("held legacy Send applied its transaction more than once")
		return false

	GameState.call("_restore_serialized_snapshot_exact", original_state)
	ControllerHints.clear_qa_override()
	LocaleManager.set_language(original_language)
	return true

func _set_direct_fixture_state(event: Dictionary) -> void:
	_story.set("_current", event)
	_story.set("_paragraphs", ["final"])
	_story.set("_para_index", 0)
	_story.set("_type_full", "final")
	_story.set("_type_pos", 5)
	_story.set("_typing", false)
	_story.set("_pending_after_result", false)
	_story.set("_showing_choices", false)
	_story.set("_is_chapter_card", false)
	_story.set("_direction_hold_active", false)
	_story.set("_direction_hold_consumed", false)
	_story.set("_direction_hold_remaining", 0.0)
	_story.set("_direction", event.get("direction", {}))

func _check_same_location_handoff() -> bool:
	for edge in DEMO_SAME_LOCATION_EDGES:
		var contract := DataRegistry.get_story_transition(str(edge[0]), str(edge[1]))
		if str(contract.get("mode", "")) != "same_location":
			_fail("same-location transition contract is missing: %s->%s" % edge)
			return false
	for edge in DEMO_REMOTE_EDGES:
		var contract := DataRegistry.get_story_transition(str(edge[0]), str(edge[1]))
		if str(contract.get("mode", "")) != "remote":
			_fail("remote no-wipe transition contract is missing: %s->%s" % edge)
			return false

	if not await _spawn_story_fixture("story_knee_door"):
		return false
	var paragraphs: Array = _story.get("_paragraphs")
	_story.set("_para_index", paragraphs.size() - 1)
	_story.call("_start_typing", str(paragraphs[-1]))
	_story.call("_complete_typing")
	_story.call("_on_advance")
	if not bool(_story.get("_pending_after_result")):
		_fail("same-location source did not expose its result before handoff")
		return false
	var result_paragraphs: Array = _story.get("_paragraphs")
	_story.set("_para_index", result_paragraphs.size() - 1)
	_story.call("_start_typing", str(result_paragraphs[-1]))
	_story.call("_complete_typing")
	var ink_tween := _story.get("_story_ink_transition_tween") as Tween
	if ink_tween != null:
		ink_tween.kill()
	_story.set("_story_ink_transition_tween", null)
	var ink_layer := _story.get("_story_ink_transition_layer") as Control
	ink_layer.visible = false
	_story.call("_on_advance")
	if str((_story.get("_current") as Dictionary).get("id", "")) != "story_knee_witness":
		_fail("same-location follow-up did not load")
		return false
	if str(_story.get("_current_transition_mode")) != "same_location":
		_fail("same-location mode was not consumed by the follow-up")
		return false
	if _story.get("_story_ink_transition_tween") != null or ink_layer.visible:
		_fail("same-location follow-up replayed the full scene ink transition")
		return false
	var background_snapshot := _story.get("_story_transition_snapshot") as TextureRect
	if bool(_story.get("_story_scene_transition_active")) \
			or (is_instance_valid(background_snapshot) and background_snapshot.visible):
		_fail("same-location follow-up captured a redundant scene snapshot")
		return false
	var text_panel := _story.get("_text_panel") as Control
	if not is_equal_approx(text_panel.modulate.a, 1.0):
		_fail("same-location follow-up replayed the text-panel fade")
		return false
	return true

func _check_classified_scene_transitions() -> bool:
	for mode in DEMO_CLASSIFIED_TRANSITION_EDGES:
		var edge: Array = DEMO_CLASSIFIED_TRANSITION_EDGES[mode]
		var contract := DataRegistry.get_story_transition(str(edge[0]), str(edge[1]))
		if str(contract.get("mode", "")) != mode:
			_fail("classified transition contract drifted: %s->%s" % edge)
			return false
		if not await _check_runtime_transition_handoff(
				str(edge[0]), str(edge[1]), str(mode)):
			return false

	if not await _spawn_story_fixture("story_arrival"):
		return false
	var original_reduce_motion := bool(SaveManager.get_setting("reduce_motion", false))
	SaveManager.set_setting("reduce_motion", false)
	var failure := ""
	var expected_seconds := {
		"memory_cut": 0.78,
		"time_cut": 0.86,
		"explicit_move": 0.54,
	}
	for mode in ["memory_cut", "time_cut", "explicit_move"]:
		var type_pos_before := int(_story.get("_type_pos"))
		_story.call("_begin_story_scene_transition", mode)
		var snapshot := _story.get("_story_transition_snapshot") as TextureRect
		var portrait_snapshot := _story.get("_story_transition_portrait_snapshot") as TextureRect
		if not bool(_story.get("_story_scene_transition_active")) \
				or not is_instance_valid(snapshot) or not snapshot.visible \
				or snapshot.texture == null:
			failure = "%s did not preserve the outgoing scene" % mode
			break
		if str(_story.get_meta("story_transition_mode", "")) != mode:
			failure = "%s did not reach the runtime transition grammar" % mode
			break
		var duration := float(_story.get_meta("story_transition_duration", 0.0))
		if not is_equal_approx(duration, float(expected_seconds[mode])):
			failure = "%s transition duration drifted" % mode
			break
		_story.call("_process", 0.50)
		if int(_story.get("_type_pos")) != type_pos_before:
			failure = "%s advanced prose behind the scene transition" % mode
			break
		_story.call("_set_story_ink_transition_progress", 0.50)
		if snapshot.modulate.a >= 1.0 or snapshot.modulate.a <= 0.0:
			failure = "%s did not cross-dissolve the outgoing background" % mode
			break
		if is_instance_valid(portrait_snapshot) and portrait_snapshot.visible:
			var captured: Color = _story.get("_story_transition_portrait_base_modulate")
			if not is_equal_approx(portrait_snapshot.modulate.a, captured.a * 0.5):
				failure = "%s changed the captured portrait opacity during the dissolve" % mode
				break
		_story.call("_finish_story_scene_transition")

	if failure.is_empty():
		SaveManager.set_setting("reduce_motion", true)
		_story.call("_begin_story_scene_transition", "memory_cut")
		var reduced_snapshot := _story.get("_story_transition_snapshot") as TextureRect
		var reduced_scale := reduced_snapshot.scale
		_story.call("_set_story_ink_transition_progress", 0.50)
		if float(_story.get_meta("story_transition_duration", 1.0)) > 0.25:
			failure = "Reduce Motion did not shorten the scene transition"
		elif reduced_snapshot.scale != reduced_scale:
			failure = "Reduce Motion left camera scaling in the scene transition"
		_story.call("_finish_story_scene_transition")

	SaveManager.set_setting("reduce_motion", original_reduce_motion)
	if not failure.is_empty():
		_fail(failure)
		return false
	return true

func _check_queue_only_transition_contracts() -> bool:
	var authored_contracts: Dictionary = DataRegistry.story_rules.get(
		"transition_contracts", {})
	for edge in DEMO_QUEUE_ONLY_EDGES:
		var edge_key := "%s->%s" % [edge[0], edge[1]]
		var contract := DataRegistry.get_story_transition(
			str(edge[0]), str(edge[1]))
		var authored: Dictionary = authored_contracts.get(edge_key, {})
		var expected_mode := str(edge[2])
		if str(contract.get("mode", "")) != expected_mode \
				or not bool(authored.get("queue_only", false)):
			_fail(
				"V2 opening transition is not queue-only mode %s: %s->%s" % [
					expected_mode, edge[0], edge[1],
				]
			)
			return false
		var legacy_send_edge := str(edge[0]) \
			== CORE_LOOP.OPENING_APPLICATION_EVENT_ID \
			or str(edge[1]) == CORE_LOOP.OPENING_APPLICATION_EVENT_ID
		if legacy_send_edge \
				and not bool(authored.get("legacy_only", false)):
			_fail("a retired Story Send edge is no longer legacy-only: %s" % [
				edge_key,
			])
			return false
	return true

func _check_v2_fresh_guided_handoff() -> bool:
	GameState.start_new_game()
	if not CORE_LOOP.initialize_for_run(true):
		_fail("fresh guided-W1 fixture could not initialize")
		return false
	GameState.turn = 1
	if not CORE_LOOP.begin_fresh_w1_onboarding():
		_fail("fresh guided-W1 fixture could not create its owner")
		return false
	GameState.flags["prologue_done"] = true
	var roots: Array = CORE_LOOP.fresh_preplan_opening_roots()
	if not roots.is_empty():
		_fail("fresh V2 queue reserved material before the W1 action")
		return false
	GameState.pending_story_queue = ["story_prologue_meal"]
	GameState.story_return_scene = "res://scenes/MainGame.tscn"
	_story = load("res://scenes/StoryMode.tscn").instantiate() as Control
	add_child(_story)
	await get_tree().process_frame
	await get_tree().process_frame
	var current: Dictionary = _story.get("_current")
	var reserved_queue: Array = _story.get("_queue")
	if str(current.get("id", "")) != "story_prologue_meal" \
			or not reserved_queue.is_empty():
		_fail("fresh StoryMode queued Send/interview/math/chapter before W1")
		return false
	var choices: Array = current.get("choices", [])
	if choices.size() != 2:
		_fail("prologue meal fixture lost its two authored choices")
		return false
	var before_follow_up: Dictionary = GameState.serialize().duplicate(true)
	var follow_up := str(_story.call(
		"_choice_follow_up_id", choices[0] as Dictionary,
		"story_prologue_meal", 0))
	if not follow_up.is_empty() \
			or CORE_LOOP.story_choice_commit_available(
				CORE_LOOP.OPENING_APPLICATION_EVENT_ID, 0, []) \
			or CORE_LOOP.note_story_choice(
				CORE_LOOP.OPENING_APPLICATION_EVENT_ID, 0, []) \
			or GameState.serialize() != before_follow_up:
		_fail("fresh prologue did not stop cleanly before the guided board")
		return false
	var before_choice: Dictionary = GameState.serialize().duplicate(true)
	_story.call("_on_choice", 0)
	var state_after_choice: Dictionary = GameState.core_loop_v2_state
	if not bool(_story.get("_pending_after_result")) \
			or GameState.serialize() == before_choice \
			or not (
				state_after_choice.get(
					"story_choice_receipts", {}) as Dictionary
			).is_empty():
		_fail("fresh prologue choice was blocked or minted a V2 owner receipt")
		return false
	var initialized := CORE_LOOP.initialize_seoul_cycle(1)
	if not bool(initialized.get("ok", false)) \
			or CORE_LOOP.fresh_w1_onboarding_phase() != "board" \
			or CORE_LOOP.application_status(
				"mirae_industrial_tech") != "" \
			or not CORE_LOOP.action_receipt(
				CORE_LOOP.W1_ONBOARDING_BUNDLE_ID).is_empty():
		_fail("fresh prologue did not hand off to an unallocated guided W1 board")
		return false
	return true

func _check_runtime_transition_handoff(
		source_id: String, target_id: String, expected_mode: String) -> bool:
	await _free_story_fixture()
	# Non-gallery events can no longer borrow the public replay flag as a
	# mutation-free fixture. Exercise the real live handoff, then restore the
	# exact run/meta snapshot after the transition assertion.
	var state_before: Dictionary = GameState.serialize().duplicate(true)
	var meta_before: Dictionary = MetaProgression.data.duplicate(true)
	if not await _spawn_story_fixture(source_id, true, false):
		return false
	var choices: Array = (_story.get("_current") as Dictionary).get("choices", [])
	if choices.is_empty():
		_fail("classified transition source has no authored continuation: %s" % source_id)
		return false
	_story.call("_on_choice", 0)
	var outgoing_result: Texture2D = null
	if source_id == "story_knee_choice":
		var source_snapshot := _story.get("_story_transition_snapshot") as TextureRect
		var result_background := _story.get("_bg_img") as TextureRect
		if not bool(_story.get("_pending_after_result")) \
				or not bool(_story.get("_story_scene_transition_active")) \
				or not is_instance_valid(source_snapshot) or not source_snapshot.visible \
				or source_snapshot.texture == null \
				or source_snapshot.texture.resource_path != ImageRegistry.get_cg("cg_story_knee_palm") \
				or result_background.texture == null \
				or result_background.texture.resource_path != ImageRegistry.get_cg("cg_story_knee_help"):
			_fail("knee choice did not start the palm-to-help result transition")
			return false
		var type_position := int(_story.get("_type_pos"))
		var was_typing := bool(_story.get("_typing"))
		_story.call("_on_advance")
		if int(_story.get("_para_index")) != 0 \
				or int(_story.get("_type_pos")) != type_position \
				or bool(_story.get("_typing")) != was_typing:
			_fail("knee result transition accepted advance before the help image settled")
			return false
		# Wait for the real result tween, not the separate authored next-scene cut.
		var deadline := Time.get_ticks_msec() + 2000
		while bool(_story.get("_story_scene_transition_active")) \
				and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		if bool(_story.get("_story_scene_transition_active")) \
				or source_snapshot.visible or source_snapshot.texture != null:
			_fail("knee result transition did not release its outgoing snapshot")
			return false
		outgoing_result = result_background.texture
	if bool(_story.get("_pending_after_result")):
		var result_paragraphs: Array = _story.get("_paragraphs")
		_story.set("_para_index", result_paragraphs.size() - 1)
		_story.call("_start_typing", str(result_paragraphs[-1]))
		_story.call("_complete_typing")
		_story.call("_on_advance")
	var current_id := str((_story.get("_current") as Dictionary).get("id", ""))
	if current_id != target_id:
		_fail("classified transition did not load %s from %s" % [target_id, source_id])
		return false
	var covered := is_instance_valid(_story.get("_time_card"))
	await _dismiss_time_card()
	if str(_story.get("_current_transition_mode")) != expected_mode \
			or str(_story.get_meta("story_transition_mode", "")) != expected_mode:
		_fail("classified transition mode was not consumed: %s->%s" % [source_id, target_id])
		return false
	var snapshot := _story.get("_story_transition_snapshot") as TextureRect
	if covered:
		if bool(_story.get("_story_scene_transition_active")) or snapshot.visible or snapshot.texture != null:
			_fail("time card replayed its outgoing snapshot: %s" % target_id)
			return false
	elif not bool(_story.get("_story_scene_transition_active")) \
			or not is_instance_valid(snapshot) or not snapshot.visible \
			or snapshot.texture == null:
		_fail("classified handoff hard-cut without an outgoing snapshot: %s" % expected_mode)
		return false
	if not covered and outgoing_result != null and snapshot.texture != outgoing_result:
		_fail("classified knee handoff did not leave from the settled help image")
		return false
	_story.call("_finish_story_scene_transition")
	await _free_story_fixture()
	GameState.call("_restore_serialized_snapshot_exact", state_before)
	MetaProgression.data = meta_before
	return true

func _check_wallet_meal_consent_handoff() -> bool:
	const INVITATION_ID := "chain_exec_meal"
	const ARRIVAL_ID := "chain_exec_meal_arrival"
	const SENTINEL_ID := "story_prologue_dad"
	var state_before: Dictionary = GameState.serialize().duplicate(true)
	var pending_before: Array = GameState.pending_story_queue.duplicate(true)
	var return_scene_before := GameState.story_return_scene
	var event_before: Dictionary = EventManager.current_event.duplicate(true)
	var meta_before: Dictionary = MetaProgression.data.duplicate(true)

	for case_value in [
		{"choice_index": 0, "expected_next": ARRIVAL_ID, "accepted": true},
		{"choice_index": 1, "expected_next": SENTINEL_ID, "accepted": false},
	]:
		var case: Dictionary = case_value
		await _free_story_fixture()
		GameState.start_new_game()
		GameState.turn = 32
		var wallet_seed: Dictionary = DataRegistry.find_event(
			"rare_wallet_executive")
		var seed_choices: Array = wallet_seed.get("choices", [])
		if seed_choices.is_empty() \
				or not GameState.apply_choice(wallet_seed, seed_choices[0]):
			_fail("wallet return did not schedule its invitation at runtime")
			return false
		GameState.turn = 40
		var main_game: Node = load("res://scenes/MainGame.gd").new()
		var routed_invitation := str(main_game.call(
			"_deferred_foreground_event_id", true))
		main_game.free()
		if routed_invitation != INVITATION_ID \
				or not GameState.deferred_events.is_empty():
			_fail("wallet return did not route the invitation before StoryMode")
			return false
		GameState.pending_story_queue = [routed_invitation, SENTINEL_ID]
		GameState.story_return_scene = "res://scenes/MainGame.tscn"
		_story = load("res://scenes/StoryMode.tscn").instantiate() as Control
		add_child(_story)
		await get_tree().process_frame
		await get_tree().process_frame
		_story.call("_set_auto_mode", false, false, false)

		var invitation: Dictionary = _story.get("_current")
		var title_label := _story.get("_title_lbl") as Label
		if str(invitation.get("id", "")) != INVITATION_ID \
				or bool(GameState.flags.get("chain_exec_meal_accepted", false)) \
				or _story.get("_queue") != [SENTINEL_ID] \
				or str(_story.get("_event_background_id")) == "restaurant" \
				or not is_instance_valid(title_label) \
				or title_label.text != "— %s —" % GameState.format_event_text(
					str(invitation.get("title", ""))):
			_fail("wallet invitation was not the visible StoryMode scene before consent")
			return false
		if EventManager.deferred_event_is_eligible(ARRIVAL_ID):
			_fail("wallet restaurant arrival was eligible before acceptance")
			return false

		var choices: Array = invitation.get("choices", [])
		var choice_index := int(case.get("choice_index", -1))
		if choices.size() != 2 or choice_index < 0 or choice_index >= choices.size():
			_fail("wallet invitation lost its two visible consent choices")
			return false
		_story.call("_on_choice", choice_index)
		var accepted := bool(case.get("accepted", false))
		var expected_follow_up := ARRIVAL_ID if accepted else ""
		if bool(GameState.flags.get("chain_exec_meal_accepted", false)) != accepted \
				or str(_story.get("_pending_follow_up")) != expected_follow_up \
				or not bool(_story.get("_pending_after_result")) \
				or not GameState.deferred_events.is_empty():
			_fail("wallet StoryMode choice did not own the expected consent receipt and edge")
			return false

		var result_paragraphs: Array = _story.get("_paragraphs")
		if result_paragraphs.is_empty():
			_fail("wallet invitation result was not rendered before its next scene")
			return false
		_story.set("_para_index", result_paragraphs.size() - 1)
		_story.call("_start_typing", str(result_paragraphs[-1]))
		_story.call("_complete_typing")
		_story.call("_on_advance")
		var expected_next := str(case.get("expected_next", ""))
		var actual_next := str((_story.get("_current") as Dictionary).get("id", ""))
		if actual_next != expected_next:
			_fail("wallet consent routed to %s instead of %s" % [
				actual_next, expected_next])
			return false
		if accepted:
			if str(_story.get("_event_background_id")) != "hanjeongsik_restaurant_day" \
					or str(_story.get("_current_transition_mode")) != "explicit_move" \
					or _story.get("_queue") != [SENTINEL_ID]:
				_fail("wallet acceptance did not visibly arrive at the restaurant first")
				return false
			if bool(_story.get("_story_scene_transition_active")):
				_story.call("_finish_story_scene_transition")
		elif bool(GameState.flags.get("chain_exec_meal_accepted", false)) \
				or ARRIVAL_ID in (_story.get("_queue") as Array) \
				or str(_story.get("_pending_follow_up")) == ARRIVAL_ID \
				or EventManager.deferred_event_is_eligible(ARRIVAL_ID):
			_fail("wallet decline still admitted a restaurant arrival")
			return false

	await _free_story_fixture()
	GameState.call("_restore_serialized_snapshot_exact", state_before)
	GameState.pending_story_queue = pending_before
	GameState.story_return_scene = return_scene_before
	EventManager.current_event = event_before
	MetaProgression.data = meta_before
	return true

func _check_chapter5_scene_context_playback() -> bool:
	# These are rendered StoryMode checks, not calls to the background resolver.
	# Each fixture starts at page zero and advances every decoded page in order;
	# no _para_index assignment or direct result-visual call may replace playback.
	var state_before: Dictionary = GameState.serialize().duplicate(true)
	var pending_before: Array = GameState.pending_story_queue.duplicate(true)
	var return_before := GameState.story_return_scene
	var event_before: Dictionary = EventManager.current_event.duplicate(true)
	var meta_before: Dictionary = MetaProgression.data.duplicate(true)
	var language_before := LocaleManager.language
	var failure := ""
	_chapter5_surface_cases = 0
	_chapter5_surface_pages = 0
	var milestone_variants := ["", "final_year_resolve", "final_year_realistic",
		"final_year_open", "accepted_current_path", "final_push_decided"]
	for language in ["ko", "en"]:
		LocaleManager.set_language(language)
		for home in ["unmarried", "wedding", "divorced"]:
			for variant_index in range(milestone_variants.size()):
				for choice_index in range(3):
					failure = await _play_chapter5_surface_case(
						"age_39_final", home, choice_index,
						213 + variant_index % 4, str(milestone_variants[variant_index]))
					if not failure.is_empty():
						break
				if not failure.is_empty():
					break
			if not failure.is_empty():
				break
			for event_id in ["arc_y5_father_trace_custody", "casino_comp_offer",
				"callback_casino_declined_comp_echo", "callback_casino_accepted_comp_echo"]:
				for choice_index in range(2):
					failure = await _play_chapter5_surface_case(
						event_id, home, choice_index,
						224 if event_id == "arc_y5_father_trace_custody" else 213)
					if not failure.is_empty():
						break
				if not failure.is_empty():
					break
			if not failure.is_empty():
				break
		if not failure.is_empty():
			break
	await _free_story_fixture()
	await _stop_test_audio()
	GameState.call("_restore_serialized_snapshot_exact", state_before)
	GameState.pending_story_queue = pending_before
	GameState.story_return_scene = return_before
	EventManager.current_event = event_before
	MetaProgression.data = meta_before
	LocaleManager.set_language(language_before)
	if not failure.is_empty():
		_fail(failure)
		return false
	if _chapter5_surface_cases != 156 or _chapter5_surface_pages < 312:
		_fail("Chapter 5 scene-context fixture inventory did not complete")
		return false
	return true

func _play_chapter5_surface_case(
		event_id: String, home: String, choice_index: int, turn: int,
		known_variant: String = "") -> String:
	await _free_story_fixture()
	GameState.start_new_game()
	GameState.turn = turn
	GameState.age = 37
	GameState.month = 8 if turn == 224 else 6
	GameState.housing = "gosiwon"
	GameState.money = 2_800_000_000.0
	GameState.health = 80
	GameState.mental = 80
	GameState.flags = {"prologue_done": true, "casino_club_introduced": true}
	if home != "unmarried":
		GameState.flags["arc_daeun_wedding_day_seen"] = true
	if home == "divorced":
		GameState.flags["daeun_divorced"] = true
	if not known_variant.is_empty():
		GameState.flags[known_variant] = true
	if event_id == "callback_casino_declined_comp_echo":
		GameState.flags["casino_declined_comp"] = true
	elif event_id == "callback_casino_accepted_comp_echo":
		GameState.flags["casino_accepted_comp"] = true
	if event_id == "arc_y5_father_trace_custody":
		var seed_error := _seed_chapter5_custody_surface()
		if not seed_error.is_empty():
			return seed_error
	GameState.story_replay_mode = false
	GameState.pending_story_queue = [event_id]
	GameState.story_return_scene = "res://scenes/MainGame.tscn"
	_story = load("res://scenes/StoryMode.tscn").instantiate() as Control
	add_child(_story)
	await get_tree().process_frame
	await get_tree().process_frame
	_story.call("_set_auto_mode", false, false, false)
	var context := "%s/%s/%s/choice%d/%s/W%d" % [
		LocaleManager.language, home, event_id, choice_index, known_variant, turn]
	var event: Dictionary = _story.get("_current")
	if str(event.get("id", "")) != event_id or bool(_story.get("_read_only_replay")):
		return "%s: actual StoryMode did not open the live root" % context
	var expected_background := "daeun_newlywed_home" if home == "wedding" else "goshiwon_room"
	var expected_ambience := "oneroom" if home == "wedding" else "room"
	if event_id == "arc_y5_father_trace_custody":
		expected_background = "convenience_rear_comparison"
		expected_ambience = ""
	var capture_case := home != "divorced" and known_variant.is_empty() \
		and (event_id == "casino_comp_offer" or (choice_index == 0 \
			and event_id in ["age_39_final", "arc_y5_father_trace_custody"]))
	if capture_case:
		var capture_error := await _capture_chapter5_surface(event_id, home, choice_index, "intro")
		if not capture_error.is_empty():
			return capture_error
	var intro_error := _read_chapter5_surface_pages(
		event_id, expected_background, expected_ambience, false, context)
	if not intro_error.is_empty():
		return intro_error
	if event_id == "age_39_final":
		var title := _story.get("_title_lbl") as Label
		var expected_title := "마지막 일곱 달" if LocaleManager.language == "ko" else "The Last Seven Months"
		var introduction: String = str(_story.call("_resolved_story_description", event))
		var expected_months := "이번 달을 포함해 일곱 달" if LocaleManager.language == "ko" else "seven months away, counting this month"
		if title.text != "— %s —" % expected_title \
				or not introduction.to_lower().contains(expected_months):
			return "%s: rendered milestone title/selected introduction lost the seven-month fact" % context
		var selected_intro := str(event.get("description", ""))
		if not known_variant.is_empty():
			selected_intro = str((event.get("description_if_known", {}) as Dictionary).get(known_variant, ""))
		if str(_story.call("_resolved_story_description", event)) \
				!= str(_story.call("_fmt", selected_intro)):
			return "%s: fixture did not exercise the requested introduction variant" % context
	if not bool(_story.get("_showing_choices")):
		_story.call("_on_advance")
	if not bool(_story.get("_showing_choices")):
		return "%s: sequential introduction did not reach the choice rail" % context
	var choices: Array = event.get("choices", [])
	if choice_index >= choices.size():
		return "%s: required choice is absent" % context
	var money_before: float = GameState.money
	var turn_before: int = GameState.turn
	var housing_before := GameState.housing
	var deferred_before: Array = GameState.deferred_events.duplicate(true)
	_story.call("_on_choice", choice_index)
	if not bool(_story.get("_pending_after_result")) \
			or int(_story.get("_pending_result_choice_index")) != choice_index:
		return "%s: choice did not produce its actual StoryMode result" % context
	var result_error := _read_chapter5_surface_pages(
		event_id, expected_background, expected_ambience, true, context)
	if not result_error.is_empty():
		return result_error
	if capture_case:
		var capture_error := await _capture_chapter5_surface(event_id, home, choice_index, "result")
		if not capture_error.is_empty():
			return capture_error
	if GameState.money != money_before or GameState.turn != turn_before \
			or GameState.housing != housing_before \
			or GameState.deferred_events != deferred_before \
			or not str(_story.get("_pending_follow_up")).is_empty() \
			or not (_story.get("_queue") as Array).is_empty():
		return "%s: scene-only choice invented money, housing, time, or a follow-up trip" % context
	_chapter5_surface_cases += 1
	return ""

func _capture_chapter5_surface(
		event_id: String, home: String, choice_index: int, phase: String) -> String:
	var output_dir := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--chapter5-scene-shots="):
			output_dir = argument.trim_prefix("--chapter5-scene-shots=")
	if output_dir.is_empty():
		return ""
	if not output_dir.is_absolute_path() or not DirAccess.dir_exists_absolute(output_dir):
		return "Chapter 5 screenshots require an existing absolute output directory"
	_story.call("_complete_typing")
	await get_tree().create_timer(0.65).timeout
	await RenderingServer.frame_post_draw
	var screenshot := get_viewport().get_texture().get_image()
	if screenshot == null or screenshot.is_empty() or screenshot.get_size() != Vector2i(1280, 800):
		return "Chapter 5 screenshot is not a rendered 1280x800 image"
	var filename := "%s_%s_%s_choice%d_%s.png" % [
		LocaleManager.language, home, event_id, choice_index, phase]
	if screenshot.save_png(output_dir.path_join(filename)) != OK:
		return "Chapter 5 screenshot could not be saved: %s" % filename
	return ""

func _read_chapter5_surface_pages(
		event_id: String, background_id: String, ambience: String,
		result: bool, context: String) -> String:
	var pages: Array = _story.get("_paragraphs")
	if pages.is_empty() or int(_story.get("_para_index")) != 0:
		return "%s: %s did not begin at decoded page zero" % [context, "result" if result else "intro"]
	var custody_cut := -1
	if result and event_id == "arc_y5_father_trace_custody":
		custody_cut = int(_story.get("_result_location_cut_page"))
		var choice := int(_story.get("_pending_result_choice_index"))
		var boundary_source: int = _story.call("_story_source_paragraph_index", custody_cut)
		if custody_cut < 1 or custody_cut >= pages.size() or boundary_source != (1 if choice == 0 else 0):
			return "%s: rear table has no exact filed-copy page boundary" % context
	for page_index in range(pages.size()):
		if int(_story.get("_para_index")) != page_index \
				or bool(_story.get("_pending_after_result")) != result:
			return "%s: sequential playback skipped decoded page %d" % [context, page_index]
		if bool(_story.get("_story_scene_transition_active")):
			return "%s: unexpected location transition on page %d" % [context, page_index]
		if bool(_story.get("_direction_beat_waiting")):
			_story.call("_on_advance")
		_story.call("_complete_typing")
		var body := _story.get("_body_lbl") as RichTextLabel
		var background := _story.get("_bg_img") as TextureRect
		var expected_surface := "convenience_rear_table_clear" \
			if custody_cut > 0 and page_index >= custody_cut else background_id
		if body.text != str(pages[page_index]) or body.text.is_empty() \
				or not is_instance_valid(background) or background.texture == null \
				or background.texture.resource_path != ImageRegistry.get_background(expected_surface) \
				or str(_story.get("_event_background_id")) != expected_surface \
				or str(BGMPlayer.get("_current_ambience_key")) != ambience:
			return "%s: page %d body/actual texture/ambience mismatch (background=%s ambience=%s)" % [
				context, page_index, str(_story.get("_event_background_id")),
				str(BGMPlayer.get("_current_ambience_key"))]
		if event_id == "arc_y5_father_trace_custody":
			for layer in ["_ambience_player", "_human_ambience_player", "_season_player"]:
				var player: AudioStreamPlayer = BGMPlayer.get(layer)
				if not is_instance_valid(player) or player.playing:
					return "%s: rear table leaked a playback layer %s on page %d" % [context, layer, page_index]
		if event_id == "age_39_final":
			var hud := _story.get("_hud_label") as Label
			var expected_hud := "남은 7개월" if LocaleManager.language == "ko" else "7 mo left"
			if hud.is_visible_in_tree() or not hud.text.contains(expected_hud):
				return "%s: M54 must keep seven remaining months in the hidden calendar HUD" % context
			for stale in ["반년", "24주", "스물네", "six months", "six-month", "half year", "half-year", "twenty-four", "24 weeks"]:
				if body.text.to_lower().contains(stale):
					return "%s: stale time fact on rendered page %d: %s" % [context, page_index, stale]
		if event_id == "casino_comp_offer":
			var badge := _story.get("_communication_badge") as Control
			var badge_label := _story.get("_communication_label") as Label
			var name_panel := _story.get("_name_panel") as Control
			var portrait := _story.get("_portrait") as TextureRect
			var expected_badge := "메시지" if LocaleManager.language == "ko" else "MESSAGE"
			if not badge.visible or badge_label.text != expected_badge \
					or name_panel.visible or bool(_story.get("_portrait_remote_inset")) \
					or portrait.texture == null \
					or portrait.texture.resource_path != ImageRegistry.get_portrait("player_normal"):
				return "%s: casino message did not retain local Minjun/hidden name/message badge" % context
		elif event_id.begins_with("callback_casino_"):
			var presentation: Dictionary = _story.get("_current_presentation")
			if str(presentation.get("channel", "")) != "internal" \
					or presentation.get("participants", []) != ["player"] \
					or (_story.get("_communication_badge") as Control).visible:
				return "%s: casino callback acquired a remote or physically present other actor" % context
		_chapter5_surface_pages += 1
		if bool(_story.get("_direction_hold_active")):
			# Exercise the actual authored-hold consumer; never force the choice rail.
			_story.call("_process", 2.1)
		if page_index + 1 < pages.size():
			_story.call("_on_advance")
	return ""

func _seed_chapter5_custody_surface() -> String:
	# Build the existing prerequisite receipt chain through its real reducer;
	# no invented choice dictionaries or bypass of StoryMode's transaction guard.
	var locked := CHAPTER5_CAUSAL_FIXTURE.lock_entry(
		CHAPTER5_CAUSAL_FIXTURE.default_state(), 195, "투자형", true, true, 2_800_000_000.0)
	if not bool(locked.get("ok", false)):
		return "custody surface fixture could not lock the source route"
	var state: Dictionary = locked["state"]
	for turn in range(195, 221):
		for _same_turn in range(3):
			var source_id := CHAPTER5_CAUSAL_FIXTURE.next_event_for_turn(state, turn)
			if source_id.is_empty():
				break
			var committed := CHAPTER5_CAUSAL_FIXTURE.commit_choice(state, source_id, 0, turn)
			if not bool(committed.get("ok", false)):
				return "custody surface fixture could not commit source %s" % source_id
			state = committed["state"]
	if not CHAPTER5_CAUSAL_FIXTURE.route_complete(state):
		return "custody surface fixture source route is incomplete"
	GameState.chapter5_causal_state = state
	GameState.flags["father_passed"] = true
	GameState.turn = 221
	if not GameState.prepare_chapter5_finale_route_entry():
		return "custody surface fixture could not lock the finale route"
	var father_id := GameState.chapter5_finale_next_event_for_turn()
	var father_choice := GameState.record_chapter5_finale_choice(father_id, 0)
	if not bool(father_choice.get("ok", false)):
		return "custody surface fixture could not record the preceding father scene"
	GameState.turn = 224
	if GameState.chapter5_finale_next_event_for_turn() != "arc_y5_father_trace_custody":
		return "custody surface fixture did not admit exact W224 ingress"
	return ""

func _hint_fits(hint: Label) -> bool:
	var font := hint.get_theme_font("font")
	var font_size := hint.get_theme_font_size("font_size")
	var text_width := font.get_string_size(
		hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	return text_width <= hint.size.x

func _check_notebook_confirm(beat: Control) -> bool:
	# The accept that opened the notebook is still down. Neither time nor a
	# repeat writes anything until a fresh confirm. No pointer or axis events.
	var repeat := InputEventKey.new()
	repeat.pressed = true
	repeat.echo = true
	for key in [KEY_ENTER, KEY_SPACE]:
		repeat.keycode = key
		get_viewport().push_input(repeat, true)
	await get_tree().create_timer(0.15).timeout
	if beat._progress != 0.0:
		return false
	await _send_accept_action(false)
	var south := InputEventJoypadButton.new()
	south.button_index = JOY_BUTTON_A
	south.pressed = true
	get_viewport().push_input(south, true)
	await get_tree().create_timer(0.45).timeout
	south.pressed = false
	get_viewport().push_input(south, true)
	var paused: float = beat._progress
	await get_tree().create_timer(0.25).timeout
	if paused <= 0.0 or paused >= 1.0 or beat._progress != paused:
		return false
	south.pressed = true
	get_viewport().push_input(south, true)
	await get_tree().create_timer(4.0).timeout
	south.pressed = false
	get_viewport().push_input(south, true)
	await get_tree().process_frame
	return not is_instance_valid(beat) and _story._showing_choices and not _story._pending_after_result


func _send_accept_action(pressed: bool) -> void:
	var action := InputEventAction.new()
	action.action = "ui_accept"
	action.pressed = pressed
	Input.parse_input_event(action)
	await get_tree().process_frame

func _check_covered_story_handoff() -> bool:
	# The preceding guided-W1 fixture deliberately enables V2. Reset to a
	# genuine legacy run so this handoff proves compatibility rather than
	# inheriting the new router through shared autoload state.
	GameState.start_new_game()
	GameState.turn = 3
	GameState.housing = "gosiwon"
	GameState.flags = {
		"prologue_done": true,
		"chapter_33_seen": true,
		"arc_intro_meal_seen": true,
	}
	GameState.pending_story_queue.clear()
	var active_tween := SceneTransition.get("_tween") as Tween
	if active_tween != null:
		active_tween.kill()
	SceneTransition.set("_tween", null)
	SceneTransition.call("_set_transition_alpha", 1.0)

	var main_script := load("res://scenes/MainGame.gd") as GDScript
	var main: Node = main_script.new()
	main.set_meta("_screenshot_qa_static_surface", true)
	main.call("_continue_after_story")
	var queued_id := str(GameState.pending_story_queue[0]) if not GameState.pending_story_queue.is_empty() else ""
	if queued_id != "arc_intro_02_dad_call":
		main.free()
		_fail("story return did not queue the next due arc behind the cover")
		return false
	if SceneTransition.get("_tween") != null or float(SceneTransition.get("_transition_alpha")) < 0.99:
		main.free()
		_fail("story return began revealing MainGame before the next arc")
		return false
	main.free()
	return true

func _check_v2_covered_preplan_handoff() -> bool:
	if not _prepare_fresh_w1_action_completed():
		_fail("typed W1 covered handoff fixture could not finish its action")
		return false
	GameState.pending_story_queue.clear()
	var active_tween := SceneTransition.get("_tween") as Tween
	if active_tween != null:
		active_tween.kill()
	SceneTransition.set("_tween", null)
	SceneTransition.call("_set_transition_alpha", 1.0)

	var main_script := load("res://scenes/MainGame.gd") as GDScript
	var main: Node = main_script.new()
	main.set_meta("_screenshot_qa_static_surface", true)
	main.call("_core_loop_v2_route_week")
	var receipt: Dictionary = (
		GameState.core_loop_v2_state.get(
			"consequence_receipts", {}) as Dictionary
	).get(CORE_LOOP.OPENING_INTERVIEW_BUNDLE_ID, {})
	var expected_queue := ["arc_intro_01_meal", "v2_opening_return_math"]
	var queue_is_exact := GameState.pending_story_queue == expected_queue
	var remained_covered := float(
		SceneTransition.get("_transition_alpha")) >= 0.99
	active_tween = SceneTransition.get("_tween") as Tween
	if active_tween != null:
		active_tween.kill()
	SceneTransition.set("_tween", null)
	main.free()
	if not queue_is_exact or not remained_covered \
			or CORE_LOOP.active_bundle_id() \
				!= CORE_LOOP.OPENING_INTERVIEW_BUNDLE_ID \
			or str(receipt.get("status", "")) != "presented" \
			or receipt.get("roots", []) != expected_queue \
			or str(receipt.get("claim_source", "")) \
				!= "typed_action_receipt":
		_fail(
			"Typed W1 Send did not queue exactly interview -> calculation "
			+ "behind the opaque cover")
		return false
	return true

func _prepare_fresh_w1_action_completed() -> bool:
	GameState.start_new_game()
	if not CORE_LOOP.initialize_for_run(true):
		return false
	GameState.turn = 1
	GameState.flags["prologue_done"] = true
	if not CORE_LOOP.begin_fresh_w1_onboarding():
		return false
	var initialized := CORE_LOOP.initialize_seoul_cycle(1)
	var capacities: Array = CORE_LOOP.seoul_cycle_snapshot(1).get(
		"capacities", [])
	if not bool(initialized.get("ok", false)) or capacities.is_empty():
		return false
	var capacity: Dictionary = capacities[0]
	var allocation := CORE_LOOP.commit_seoul_cycle_allocation(
		str(capacity.get("id", "")), CORE_LOOP.W1_ONBOARDING_NODE_ID, 1)
	if not bool(allocation.get("ok", false)):
		return false
	var claim := CORE_LOOP.claim_seoul_cycle_trigger()
	if not bool(claim.get("ok", false)) \
			or not CORE_LOOP.begin_seoul_cycle_trigger(
				CORE_LOOP.W1_ONBOARDING_BUNDLE_ID) \
			or not GameState.arm_weekly_commitment({
				"turn": 1,
				"pressure_id": CORE_LOOP.W1_ONBOARDING_BUNDLE_ID,
				"pressure_family": "growth",
				"choice_id": "resume",
				"forgone_ids": [],
				"supplemental_to_seoul_cycle": true,
			}) \
			or not CORE_LOOP.restart_fresh_w1_minigame():
		return false
	var transaction := CORE_LOOP.finalize_fresh_w1_application(2, 2)
	return bool(transaction.get("ok", false)) \
		and CORE_LOOP.complete_active_bundle() \
			== CORE_LOOP.W1_ONBOARDING_BUNDLE_ID \
		and CORE_LOOP.fresh_w1_onboarding_phase() == "action_completed"

func _stop_test_audio() -> void:
	BGMPlayer.stop()
	for owner in [AudioManager, BGMPlayer]:
		for child in owner.get_children():
			if child is AudioStreamPlayer:
				(child as AudioStreamPlayer).stop()
				(child as AudioStreamPlayer).stream = null
	for _frame in range(4):
		await get_tree().process_frame

func _fail(message: String) -> void:
	push_error("STORY_PLAYBACK_CHECK_FAIL: %s" % message)
	get_tree().quit(1)
