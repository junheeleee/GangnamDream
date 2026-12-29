extends "res://tools/StoryPlaybackCheck.gd"

const NewsFixture := preload("res://tools/GuarantorRouteCheck.gd")
const Autumn := preload("res://systems/AutumnMeetings.gd")
const AutumnFixture := preload("res://tools/AutumnMeetingsCheck.gd")
const CausalFixture := preload("res://tools/Chapter5CausalRouteCheck.gd")
const FinaleFixture := preload("res://tools/Chapter5FinaleRouteCheck.gd")

# Exercise the same index through the original button callback and through the
# last page's advance action, including a save stranded on the old choice rail.
func _ready() -> void:
	var qa_namespace := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	var pattern := RegEx.new()
	pattern.compile("^GangnamDream_StoryNameplateQA_[0-9a-f]{32}$")
	if pattern.search(qa_namespace) == null or OS.get_user_data_dir().get_file() != qa_namespace:
		_fail("Single-choice comparison requires an isolated CI user directory")
		return
	print("STORY_NAMEPLATE_QA_USER_DIR=", OS.get_user_data_dir())
	await get_tree().process_frame
	AudioManager.sfx_enabled = false
	LocaleManager.set_language("ko")
	GameState.start_new_game()
	var initial: Dictionary = GameState.serialize().duplicate(true)
	# Prepare the real W116 no-photograph branch before any playback
	# fixture installs a story queue. A catalog stub cannot commit it.
	var news := NewsFixture.new()
	var has_news := news._prepare() and news.start_news(false, "ko")
	news.free()
	if not has_news:
		_fail("Missing W116 news")
		return
	var news_start: Dictionary = GameState.serialize().duplicate(true)
	GameState.call("_restore_serialized_snapshot_exact", initial, false)
	var event_ids := PackedStringArray()
	for event in DataRegistry.get_all_events():
		if event.get("choices", []).size() == 1:
			event_ids.append(str(event.id))
	event_ids.sort()
	# The registry stores one receipt per encounter. Play up to each actual
	# prompt before testing whether the last page can commit without a choice.
	var starts := {}
	for id in Autumn.SCENES.values():
		starts[id] = null
	var route := AutumnFixture.new()
	var prepared := route.prepare_route() and route._path(
		"lunch", ["00001", "001", "0", "10", "1", ""], 18000, "daeun", starts)
	route.free()
	if not prepared or starts.values().has(null):
		_fail("Autumn pre-choice states missing")
		return
	var prompts := 0
	var applied := 0
	var chapter_cards := 0
	for id in event_ids:
		var observations: Array[Dictionary] = []
		GameState.call("_restore_serialized_snapshot_exact", initial, false)
		var start: Dictionary
		if id == NewsFixture.S.REPORT:
			start = news_start
		else:
			start = starts[id] if starts.has(id) else _prepare_choice_state(id)
		if starts.has(id) and id != Autumn.SCENES.nov:
			GameState.call("_restore_serialized_snapshot_exact", start, false)
			if not await _spawn_story_fixture(id):
				return
			var current: Dictionary = _story.get("_current")
			if current.get("autumn_question", "") == "" or current.choices.size() != 2 \
					or _story.call("_direct_continue_choice_index") != -1:
				_fail("Dynamic prompt treated as a receipt for " + id)
				return
			_last_page()
			_story.call("_on_advance")
			if not _story.get("_showing_choices") or GameState.events_seen != start.events_seen:
				_fail("Advanced past unanswered prompt for " + id)
				return
			await _free_story_fixture()
			prompts += 1
			continue
		for mode in ["button", "advance", "saved"]:
			BGMPlayer.enter_ambient_bed(0.0)
			GameState.call("_restore_serialized_snapshot_exact", start, false)
			seed(842)
			var live := id.begins_with("chapter_card_") or id in [Autumn.SCENES.nov, NewsFixture.S.REPORT]
			if not await _spawn_story_fixture(id if live else "story_pressure"):
				return
			var event: Dictionary = DataRegistry.find_event(id)
			if id == Autumn.SCENES.nov:
				event = _story.get("_current")
				if event.get("autumn_answers") != "" or event.get("autumn_question") != "":
					_fail("Missing live package")
					return
				_story.set_meta("_screenshot_qa_static_surface", true)
			elif id == NewsFixture.S.REPORT:
				event = _story.get("_current")
				if event.get("guarantor", {}).get("train") != false or event.choices.size() != 1:
					_fail("Expected news without the first-train photograph")
					return
				_story.set_meta("_screenshot_qa_static_surface", true)
			elif not live:
				_story.set("_current", event)
				_story.set("_direction", event.get("direction", {}))
				_story.call("_render_current")
			if bool(_story.get("_is_chapter_card")):
				# Chapter cards have always committed with a single confirm.
				# Their own handler applies the same authored choice then exits.
				_story.set("_queue", ["story_pressure"])
				if mode == "button":
					_story.call("_chapter_card_advance")
				else:
					_story.call("_on_advance")
				observations.append({"state": GameState.serialize().duplicate(true)})
			else:
				var pages: Array = _story.get("_paragraphs")
				# The fixture jumps to the choice rail. Reproduce the score cues
				# a reader passed before reaching it, including in the old save.
				for page in range(1, pages.size()):
					BGMPlayer.play_scene_paragraph_music(event, str(_story.get("_event_cg_id")), page)
				_last_page()
				if int(_story.call("_direct_continue_choice_index")) != 0:
					_fail("No direct authored choice for " + id)
					return
				if mode == "saved":
					# Save the shape actually written by the old button rail.
					_story.set("_showing_choices", true)
					var context: Dictionary = _story.call("build_save_resume_context")
					if context.get("phase") != "choices" or context.get("event_id") != id:
						_fail("Could not save the legacy choice context for " + id)
						return
					_story.set("_showing_choices", false)
					_story.call("_apply_story_resume_context", context)
					if bool(_story.get("_showing_choices")) or not (_story.get("_continue_hint") as Label).visible:
						_fail("Legacy single-choice save reopened the rail for " + id)
						return
					if bool(_story.get("_story_scene_transition_active")):
						_fail("Resume replayed a cut and blocked the first confirmation for " + id)
						return
					if start.get("events_seen") != GameState.events_seen:
						_fail("Restore committed an unread choice for " + id)
						return
				if mode == "button":
					_story.call("_on_choice", 0)
				else:
					_story.call("_on_advance")
				if id == Autumn.SCENES.nov and not Autumn.FLOW.ready_to_advance():
					_fail("The package left a pending choice in " + mode)
					return
				observations.append({
					"state": GameState.serialize().duplicate(true),
					"choice": _story.get("_pending_result_choice_index"),
					"follow_up": _story.get("_pending_follow_up"),
					"result": _story.get("_pending_after_result"),
					"pages": (_story.get("_paragraphs") as Array).duplicate(),
					"queue": (_story.get("_queue") as Array).duplicate(),
				})
			await _free_story_fixture()
		if observations[0] != observations[1] or observations[0] != observations[2]:
			_fail("Button, direct or saved choice differs for " + id)
			return
		if id.begins_with("chapter_card_"):
			chapter_cards += 1
		elif id == Autumn.SCENES.nov:
			var state: Dictionary = observations[0].state
			if state.events_seen != start.events_seen + 1 or not state.flags.get("autumn_package_seen", false) \
					or state.event_log.back().get("event_id") != id or state.event_log.back().get("autumn_answers") != "" \
					or state.money != start.money or observations[0].result:
				_fail("The package must commit once without a second result page")
				return
			applied += 1
		elif observations[0].result:
			applied += 1
		else:
			_fail("Choice did not commit its authored result for " + id)
			return
	# The founder can now keep the offer private or take it to the team.
	var founder_offer: Dictionary = DataRegistry.find_event("arc_y5_startup_offer_c0")
	if founder_offer.get("choices", []).size() != 2:
		_fail("Founder offer must let the player choose whether to tell the team.")
		return
	if event_ids.size() - prompts < 140 or prompts != Autumn.SCENES.size() - 1:
		_fail("Lost single-choice cases: %d" % event_ids.size())
		return
	if not await _check_hint_and_timer():
		return
	await AudioManager.drain_pending_timers_for_exit()
	await _stop_test_audio()
	# The audio thread retires streamed Ogg playback on its own mix clock.
	await get_tree().create_timer(0.3).timeout
	print("SINGLE_CHOICE_CONTINUATION_OK cases=%d applied=%d chapter_cards=%d legacy_save=1 hints=ko_en_keyboard_pad timer=1 prompts=%d" % [event_ids.size() - prompts, applied, chapter_cards, prompts])
	get_tree().quit()

func _last_page() -> void:
	_story.set("_para_index", (_story.get("_paragraphs") as Array).size() - 1)
	_story.set("_typing", false)
	_story.set("_direction_hold_active", false)
	_story.set("_direction_beat_waiting", false)


func _check_hint_and_timer() -> bool:
	for language in ["ko", "en"]:
		LocaleManager.set_language(language)
		if not await _spawn_story_fixture("story_arrival"):
			return false
		var hint := _story.get("_continue_hint") as Label
		for pad in [false, true]:
			if pad:
				ControllerHints.force_brand_for_qa(ControllerHints.Brand.XBOX)
			else:
				ControllerHints.clear_qa_override()
				ControllerHints.call("_set_input_mode", ControllerHints.InputMode.KEYBOARD_MOUSE)
			_story.set("_paragraphs", ["first", "last"])
			_story.set("_para_index", 0)
			_story.call("_refresh_continue_hint_text")
			var middle := hint.text
			var action := str(_story.call("_direct_continue_action_text"))
			_story.set("_para_index", 1)
			_story.call("_refresh_continue_hint_text")
			if action.is_empty() or middle.contains(action) or not hint.text.contains(action):
				_fail("Premature or missing last-page action for %s/pad=%s" % [language, pad])
				return false
		await _free_story_fixture()
	ControllerHints.clear_qa_override()
	if not await _spawn_story_fixture("arc_temptation_01"):
		return false
	_story.call("_show_choices")
	if not bool(_story.get("_showing_choices")) or int(_story.get("_choice_countdown_deadline_msec")) <= 0:
		_fail("Timed decision must still open choices with its countdown")
		return false
	await _free_story_fixture()
	return true

func _prepare_choice_state(id: String) -> Dictionary:
	var causal_index := CausalFixture.ROOT_IDS.find(id)
	if causal_index >= 0:
		var fixture := CausalFixture.new()
		fixture._prepare_chapter5_product_path()
		var decisions := {}
		for i in range(CausalFixture.ROOT_IDS.size()):
			decisions[CausalFixture.ROOT_IDS[i]] = CausalFixture.HAPPY_CHOICES[i]
		GameState.chapter5_causal_state = fixture._state_before_target(causal_index, decisions)
		GameState.turn = CausalFixture.ROOT_TURNS[causal_index]
		fixture.free()
	elif id == FinaleFixture.W235_NOTICE:
		var fixture := FinaleFixture.new()
		fixture._seed_father_trace_entry(fixture._father_trace_source_state(1), "alive", "called")
		for i in range(4):
			GameState.turn = [221, 224, 227, 230][i]
			GameState.record_chapter5_finale_choice(FinaleFixture.ALIVE_EVENTS[i], FinaleFixture.PATH_CHOICES[i])
		GameState.turn = 235
		fixture.free()
	return GameState.serialize().duplicate(true)
