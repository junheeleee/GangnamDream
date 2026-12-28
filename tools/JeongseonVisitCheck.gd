extends Node
## The prefix is a calendar fixture. From the invitation on, real choices
## and full-run receipts are used, including the save on the last reply.
const FLOW := preload("res://systems/FullStoryFlow.gd")
const TRIP := preload("res://systems/JeongseonVisit.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const SETTLEMENT := preload("res://systems/GambleSettlement.gd")
const FREE := preload("res://scenes/ui/FreeActivities.gd")
const LEGACY := "arc_sangchul_casino_invite"
const STORY := preload("res://scenes/StoryMode.tscn")

var story: Node
var prefix: Dictionary
var moves := 0
var confirms := 0
var buttons_checked := 0

func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _run():
	GameState.start_new_game()
	if not FLOW.initialize_fresh_run():
		return _fail("fresh run")
	var setup := preload("res://tools/ManualSaveCheck.gd").new()
	setup._purchase_prepared_reader(GameState.serialize().duplicate(true))
	setup._production_prepared_owner(GameState.serialize().duplicate(true), 76)
	if not setup._failures.is_empty():
		return _fail(str(setup._failures))
	setup.free()
	GameState.flags.arc_sangchul_02_seen = true
	GameState.flags.foreground_story_turn = 76
	GameState.money = 3000000
	prefix = GameState.serialize().duplicate(true)
	if not FLOW.valid_session():
		return _fail("prefix")
	for lang in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(lang)
		DataRegistry.reload()
		var door := TRIP.page(DataRegistry.find_event(TRIP.ARRIVAL), lang, "", 0, false)
		for part in ["jo", "heo"]:
			var location: int = door.trip_pages.find(["colleagues", 1 if part == "jo" else 5])
			if location < 0 or TRIP.cut(door, -1, location).trip_speaker != part or TRIP.caption(part, "").is_empty():
				return _fail("entrance " + part)
		for path in ["", "00000", "11111", "20210"]:
			if not await _test(path) or not _check_month_end(path):
				return
			await _remove()
			print("TRIP_PASS ", lang, " ", path if path != "" else "decline")
	for first in 2:
		if not await _legacy(first):
			return
	await AudioManager.drain_pending_timers_for_exit()
	BGMPlayer.stop()
	for owner in [AudioManager, BGMPlayer]:
		for child in owner.get_children():
			if child is AudioStreamPlayer:
				child.stop()
				child.stream = null
	# Fixed-fps QA can run much faster than the audio mixer. Wait for the
	# stopped phone and confirmation sounds to cross two actual mix cycles.
	var until := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < until:
		OS.delay_msec(5)
		await get_tree().process_frame
	for _frame in 4:
		await get_tree().process_frame
	print("JEONGSEON_VISIT_OK prepared_week=76 languages=5 trips=15 refused=5 legacy=2",
		" moves=", moves, " confirms=", confirms, " buttons=", buttons_checked, " frames=", Engine.get_process_frames())
	get_tree().quit()


func _check_month_end(path: String) -> bool:
	if SETTLEMENT.is_gamble_run(GameState.flags) or SETTLEMENT.gamble_net(GameState.flags) != 0:
		return _fail("sightseeing recorded as a wager")
	var before: int = GameState.turn
	for advance in [0, 3, 4]:
		GameState.turn = before + advance
		var alone: bool = path.is_empty() and advance == 4
		var available: bool = not path.is_empty() or alone
		if FREE.solo_trip() != alone or FREE.venue_available("casino") != available:
			return _fail("month-end access " + str([path, GameState.turn]))
	GameState.turn = before
	# The short log may no longer cover W76 by the time Oh returns.
	GameState.event_log.clear()
	if TRIP.completed(GameState.flags) != path:
		return _fail("lost visit after log rollover")
	return true


func _frame(key: String, index: int, actor: String, face: String = "", sms: bool = false) -> bool:
	var source: int = story._current.trip_pages.find([key, index])
	if source < 0:
		return _fail("missing paragraph " + str([key, index]))
	story._restore_story_paragraph({"source_paragraph_index": source, "source_text_progress": 0.0}, false)
	story._finish_story_scene_transition()
	return _cast(actor, face, sms, [key, index])


func _cast(actor: String, face: String, sms: bool, where: Array) -> bool:
	var nameplate := TRIP.caption(actor, GameState.player_name)
	if (actor != "" and nameplate == "") or story._name_panel.visible != (actor != "") \
			or story._name_tag.text != nameplate or story._visible_portrait_id != face \
			or story._portrait_frame.visible != (face != "") or story._communication_badge.visible != sms:
		return _fail("staging " + str([where, actor, nameplate, face, sms, story._name_tag.text,
			story._name_panel.visible, story._visible_portrait_id, story._portrait_frame.visible,
			story._communication_badge.visible]))
	return true


func _test(path: String) -> bool:
	GameState._restore_serialized_snapshot_exact(prefix.duplicate(true))
	var decision := SCHEDULE.pick("jeongseon_invitation", 76, GameState.flags)
	if decision != TRIP.DECISION or not FLOW.begin_chain([decision]):
		return _fail("invitation " + decision)
	if not await _open(decision):
		return false
	if not story._current.has("trip_replies"):
		return _fail("legacy message")
	if not _frame("sms", 0, "sangchul", "", true) or not _frame("sms", 3, "player", "", true):
		return false
	var answer := 1 if path == "" else 0
	await _press(answer)
	if not story._pending_after_result:
		return _fail("reply")
	if path == "":
		for idx in [2, 6]:
			story._restore_story_result({"pending_result_choice_index": answer,
				"source_paragraph_index": idx, "source_text_progress": 0.0})
			story._finish_story_scene_transition()
			if not _cast("", "sangchul_normal" if idx == 2 else "", false, ["declined", idx]):
				return false
			var place: String = "realestate_office_night" if idx == 2 else story._resolve_story_background_id(TRIP.HOME)
			if story._event_background_id != place:
				return _fail("declined location " + str([idx, story._event_background_id, place]))
	if not FLOW.close_result(decision, answer):
		return _fail("invitation receipt")
	await _remove()
	if path == "":
		if GameState.flags.get("casino_club_introduced", false) or GameState.money != 3000000 or not FLOW.close_chain():
			return _fail("refusal")
		return true
	if not await _open(TRIP.ARRIVAL):
		return false
	for n in 5:
		if story._current.get("trip_replies", "absent") != path.left(n):
			return _fail("step " + str(n))
		var places: Array = story._current.paragraph_backgrounds
		if places.size() != story._story_source_paragraph_count():
			return _fail("missing location " + str(n))
		if n == 0 and (story._event_background_id != TRIP.BUS or BGMPlayer._current_ambience_key != "car"):
			return _fail("coach " + str([story._event_background_id, BGMPlayer._current_ambience_key]))
		if n == 3 and (TRIP.SOUP in places) != (path[2] == "1"):
			return _fail("restaurant " + path)
		if n == 0:
			if not _frame("seat", 1, "player") or not _frame("dust", 1, "player", "sangchul_normal") \
					or not _frame("queue", 3, ""):
				return false
		if n == 1:
			if not _frame("no_clock", 3, "neighbor") or not _frame("no_clock", 12, "neighbor") \
					or not _frame("no_clock", 14, "oh"):
				return false
		if n == 3:
			if not _frame("mist", 2, "sangchul", "sangchul_normal") \
					or not _frame("mist", 3, "player", "sangchul_normal"):
				return false
		if n == 4:
			if not _frame("eleven", 2, "sangchul", "", true):
				return false
			if places[-1] != TRIP.HOME or (TRIP.TERMINAL in places) != (path[2] == "1"):
				return _fail("return route " + path)
			var bus := places.find(TRIP.BUS)
			if bus < 0:
				return _fail("missing coach")
			story._restore_story_paragraph({"source_paragraph_index": bus, "source_text_progress": 0.0}, false)
			story._finish_story_scene_transition()
		if not await _reload():
			return false
		if n == 4 and story._event_background_id != TRIP.BUS:
			return _fail("reloaded coach " + story._event_background_id)
		await _press(int(path[n]))
		if n < 4 and (GameState.money != 3000000 or story._pending_after_result):
			return _fail("charged on reply " + str(n))
	if not story._pending_after_result or story._pending_result_choice_index != 0:
		return _fail("last reply was not bound to the arrival")
	if not await _reload():
		return false
	if GameState.money != 3000000 - TRIP.cost(path) or GameState.apply_choice(story._current, story._current.choices[0]):
		return _fail("wrong or repeated charge")
	if not FLOW.close_result(TRIP.ARRIVAL, 0) or not FLOW.close_chain():
		return _fail("return")
	if not SaveManager.save_game(7) or not SaveManager.load_game(7) or not FLOW.valid_session():
		return _fail("saved week")
	if TRIP.completed(GameState.flags) != path or SETTLEMENT.casino_rounds(GameState.flags) != 0:
		return _fail("missing trip or fake bet")
	if GameState.flags.get("casino_set_limit", false) != (path[0] == "0") \
			or GameState.flags.get("casino_chips_loaded", false) != (path[0] == "1"):
		return _fail("cashier answer")
	const BRANCH := preload("res://systems/GambleBranchBeats.gd")
	const HABIT := preload("res://systems/BranchHabit.gd")
	var only_casino := func(id: String): return id in ["casino_chip_exchange", "casino_no_clocks", "habit_casino_trip"]
	for week in [77, 78, 79, 80, 100]:
		if not BRANCH.take_scene(GameState.flags.duplicate(true), week, false, only_casino).is_empty():
			return _fail("repeat cashier before a real bet")
		if not HABIT.take_scene(GameState.flags.duplicate(true), week, false, [], only_casino).is_empty():
			return _fail("habit before a real bet")
	var visit: Dictionary = GameState.flags.duplicate(true)
	visit.erase("holdem_visited")
	visit.erase("racetrack_visited")
	const VISITS := preload("res://systems/StoryVisits.gd")
	var elevator := func(id: String): return id == "gamble_high_room_invite"
	if BRANCH.take_scene(visit.duplicate(true), 100, false, elevator) != "gamble_high_room_invite":
		return _fail("missing introduction")
	for why in VISITS.SANGCHUL_CLOSED:
		var cut: Dictionary = visit.duplicate(true)
		cut[why] = true
		if not BRANCH.take_scene(cut, 100, false, elevator).is_empty():
			return _fail("invitation after " + why)
	for warning in ["drama_addiction_mirror", "drama_addiction_warning"]:
		var only_warning := func(id: String): return id == warning
		var risk := {"addiction": 67}
		if not BRANCH.take_scene(visit.duplicate(true), 100, false, only_warning, {}, risk).is_empty():
			return _fail("treated sightseeing as a bet")
		var other_table: Dictionary = visit.duplicate(true)
		other_table.holdem_visited = true
		if BRANCH.take_scene(other_table, 100, false, only_warning, {}, risk) != warning:
			return _fail("ignored existing hold'em warning")
	var legacy: Dictionary = GameState.flags.duplicate(true)
	legacy.erase("casino_arrived")
	if BRANCH.take_scene(legacy, 78, false, only_casino) != "casino_chip_exchange":
		return _fail("old visit lost its cashier")
	var played: Dictionary = GameState.flags.duplicate(true)
	played.free_casino_rounds = 1
	var expects_clock := "" if path[0] == "0" else "casino_no_clocks"
	if BRANCH.take_scene(played, 80, false, only_casino) != expects_clock:
		return _fail("clock on first real game")
	return true


# An invitation already queued before the update can follow either old branch.
# Save before picking the question and again on each follow-up.
func _legacy(first: int) -> bool:
	GameState._restore_serialized_snapshot_exact(prefix.duplicate(true))
	if not FLOW.begin_chain([LEGACY]):
		return _fail("old invitation")
	var question := "arc_sangchul_casino_people" if first == 0 else "arc_sangchul_casino_cost"
	for id in [LEGACY, question, TRIP.DECISION, TRIP.ARRIVAL]:
		if not await _open(id):
			return false
		for _frame in 90:
			if story.can_manual_save_story():
				break
			await get_tree().process_frame
		var context: Dictionary = story.build_save_resume_context()
		if context.has("trip_replies") or not SaveManager.save_game(7, context):
			return _fail("legacy save " + id)
		await _remove()
		if not SaveManager.load_game(7) or not await _open(id):
			return _fail("legacy load " + id)
		if story._current.has("trip_replies") or story._current.choices != DataRegistry.find_event(id).choices:
			return _fail("legacy choices " + id)
		var index := first if id == LEGACY else 0
		await _press(index)
		if not story._pending_after_result or not FLOW.close_result(id, index):
			return _fail("legacy choice " + id)
		await _remove()
	if not FLOW.close_chain() or not TRIP.completed(GameState.flags).is_empty() or GameState.money != 3000000:
		return _fail("legacy balance")
	return true


func _reload() -> bool:
	for _i in 90:
		if story.can_manual_save_story():
			break
		await get_tree().process_frame
	var context: Dictionary = story.build_save_resume_context()
	var ticket: String = story._current.trip_replies
	var committed: bool = story._pending_after_result
	var money: float = GameState.money
	if context.get("trip_replies") != ticket or not SaveManager.save_game(7, context):
		return _fail("no save " + str([ticket, story._transitioning, committed, story.can_manual_save_story(), story._story_scene_transition_active,context.get("trip_replies")]))
	await _remove()
	if not SaveManager.load_game(7):
		return _fail("reload " + ticket)
	if not await _open(TRIP.ARRIVAL):
		return false
	if story._current.get("trip_replies") != ticket or story._pending_after_result != committed or GameState.money != money:
		return _fail("different page " + ticket)
	return true


func _open(id: String) -> bool:
	GameState.pending_story_queue = [id]
	story = STORY.instantiate()
	get_tree().root.add_child(story)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(story) or story._current.get("id", "") != id:
		return _fail("start " + id)
	return true


func _press(index: int) -> void:
	for _i in 90:
		if not story._transitioning and not story._story_scene_transition_active:
			break
		await get_tree().process_frame
	story._show_choices()
	if not story._current.has("trip_replies"):
		story._on_choice(index)
		await get_tree().process_frame
		await get_tree().process_frame
		return
	# Wait for the last reply to finish moving into the dock before measuring it.
	for _frame_idx in 22:
		await get_tree().process_frame
	var before: String = story._current.trip_replies
	var buttons: Array[Button] = []
	var bounds := get_viewport().get_visible_rect().grow(1)
	for button: Button in story._choice_box.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree() or not button.has_meta("choice_index"):
			continue
		var rect := button.get_global_rect()
		if not bounds.encloses(rect) or rect.size.y < 28:
			_fail("out of bounds " + str([before, button.text, rect, bounds]))
			return
		for other in buttons:
			if rect.intersects(other.get_global_rect()):
				_fail("overlap " + str([before, button.text, other.text]))
				return
		buttons.append(button)
		buttons_checked += 1
	if buttons.size() != story._current.choices.size():
		_fail("missing reply " + before)
		return
	for i in index + 1:
		if i > 0:
			await _joy(JOY_BUTTON_DPAD_DOWN)
			moves += 1
		var who := get_viewport().gui_get_focus_owner()
		if who != buttons[i] or who.get_meta("choice_index", -1) != i or not story._showing_choices:
			_fail("focus " + str([story._current.id, before, index, i, who]))
			return
	await _joy(JOY_BUTTON_A)
	confirms += 1
	if story._showing_choices or (not story._pending_after_result and story._current.trip_replies != before + str(index)):
		_fail("confirm " + str([story._current.id, before, index, story._current.trip_replies]))


func _joy(code: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _remove() -> void:
	if is_instance_valid(story):
		story.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.pending_story_queue.clear()


func _fail(msg: String) -> bool:
	printerr("JEONGSEON_VISIT_FAIL ", msg)
	get_tree().quit(1)
	return false
