extends Node
## Record registered controls on a localized StoryMode fixture, independently of
## scheduling. Use the same pre-autoload isolation bootstrap as the story checks.
const CLICK_GUARD = preload("res://scenes/ui/ChoiceClickGuard.gd")
const RULES: JSON = preload("res://content/meta/hands_on_beats.json")
var _story: Control
var _failed := false
var _cases := 0
var _device := ""
var _places_checked := false

func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		push_error("HANDS_ON_CHECK_FAIL isolated bootstrap required")
		get_tree().quit(1)
		return
	var suite:=OS.get_environment("HANDS_ON_QA_ACTIVITY")
	if suite!="":
		call_deferred("_activity",suite)
		return
	call_deferred("_run")


# Work shifts and the room do not live inside StoryMode. Observe a real pad
# press while each control is visible, in addition to its own gameplay checks.
var _surfaces: Array[WeakRef]=[]
var _reported: Dictionary={}


func _activity(suite: String) -> void:
	if suite not in ["ChapterStoryCheck","DispatchCrewCheck","SeoulTrailsCheck",
			"SeoulDateCheck","SeoulLocalsCheck","SeoulFairCheck"]:
		get_tree().quit(1)
		return
	get_tree().node_added.connect(_watch_control)
	get_window().window_input.connect(_pad_press)
	var scene:=load("res://tools/"+suite+".tscn") as PackedScene
	add_child(scene.instantiate())


func _watch_control(node: Node) -> void:
	if not (node is Control or node is CanvasLayer) or node.get_script()==null: return
	var path:=str(node.get_script().resource_path)
	if path.begins_with("res://scenes/ui/"):
		_surfaces.append(weakref(node))


func _pad_press(event: InputEvent) -> void:
	if not event is InputEventJoypadButton or not event.pressed: return
	for i in range(_surfaces.size()-1,-1,-1):
		var widget:=_surfaces[i].get_ref() as Node
		if widget==null:
			_surfaces.remove_at(i)
			continue
		if widget is Control and not widget.is_visible_in_tree(): continue
		if widget is CanvasLayer and (not widget.visible or not widget.is_inside_tree()): continue
		var path:=str(widget.get_script().resource_path)
		_report_surface(path)
		# The dispatch board is painted by WorkShift. It has no node.
		if path=="res://scenes/ui/WorkShift.gd":
			var board: Variant=widget.get("board")
			if board!=null: _report_surface(board.get_script().resource_path)
		else:
			_surfaces.remove_at(i)


func _report_surface(path: String) -> void:
	if _reported.has(path): return
	_reported[path]=true
	print("HANDS_ON_ACTIVITY ",path.trim_prefix("res://"))


func _run() -> void:
	Engine.time_scale = 4.0
	var chapter := int(OS.get_environment("HANDS_ON_QA_CHAPTER"))
	var lang := OS.get_environment("HANDS_ON_QA_LANGUAGE")
	var selected_row := OS.get_environment("HANDS_ON_QA_ROW")
	var langs := [lang] if not lang.is_empty() else ["ko", "en", "ja", "zh-CN", "zh-TW"]
	var device_filter := OS.get_environment("HANDS_ON_QA_DEVICE")
	var devices := [device_filter] if not device_filter.is_empty() else ["pad", "mouse"]
	if device_filter not in ["", "pad", "mouse"]:
		push_error("HANDS_ON_CHECK_FAIL unsupported device")
		get_tree().quit(1)
		return
	for language in langs:
		LocaleManager.set_language(language)
		for device in devices:
			_device = device
			if device == "pad":
				ControllerHints.force_brand_for_qa(ControllerHints.Brand.XBOX)
			else:
				ControllerHints.clear_qa_override()
			for row: Dictionary in RULES.data:
				var year := ceili(float(row.month if row.month != null else 1) / 12.0)
				if (chapter != 0 and year != chapter) or (not selected_row.is_empty() and row.id != selected_row):
					continue
				await _exercise_row(row)
				if _failed:
					get_tree().quit(1)
					return
	if _cases == 0:
		push_error("HANDS_ON_CHECK_FAIL no matching rows")
		get_tree().quit(1)
		return
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	print("HANDS_ON_CHECK_OK cases=%d devices=%s locales=%d chapter=%d" % [_cases, ",".join(devices), langs.size(), chapter])
	get_tree().quit()


func _exercise_row(row: Dictionary) -> void:
	var events: Array = [row.event_id]
	events.append_array(row.get("variants", []))
	var indices: Array = row.choices
	if indices.is_empty():
		indices = [0]
	elif row.hook == "before_choices":
		indices = [indices.front()]
	for event_id in events:
		for index in indices:
			await _case(row, str(event_id), int(index))
			if _failed:
				return


func _case(row: Dictionary, event_id: String, index: int) -> void:
	GameState.start_new_game()
	SaveManager.set_setting("simplify_hands_on", false)
	GameState.turn = maxi(1, int(row.month if row.month != null else 1) * 4)
	GameState.flags["player_pin"] = "1111"
	# A localized prior decision plus the current receipt seed the journal line.
	GameState.event_log = [
		{"turn": GameState.turn - 1, "event_id": "arc_temptation_01", "choice_index": 0},
		{"turn": GameState.turn, "event_id": event_id, "choice_index": 0}
	]
	GameState.pending_story_queue = ["story_prologue_dad", "story_prologue_dad"]
	var first_payment: bool = row.id == "story_last_payment_wait_pin"
	var play_outdoor: bool = row.kind == "trace" and int(row.month) in [24, 36, 48]
	if first_payment:
		GameState.pending_story_queue = [event_id, "story_prologue_meal"]
	if play_outdoor:
		GameState.flags["father_passed"] = event_id.ends_with("_father_passed")
		GameState.pending_story_queue = [event_id, "story_prologue_meal", "arc_intro_03_sns"]
	if row.id == "cafe_listen_01_hold":
		GameState.pending_story_queue = [event_id]
		GameState.event_log.clear()
	GameState.story_return_scene = "res://scenes/MainGame.tscn"
	_story = load("res://scenes/StoryMode.tscn").instantiate()
	add_child(_story)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_story.get("_time_card")):
		await _tap(get_viewport().get_visible_rect().get_center())
	_story.call("_finish_story_scene_transition")
	_story.call("_set_auto_mode", false, false)
	# Use a stable live StoryMode shell. Chapter-five routing requires a
	# genuine matching run; this fixture owns control playback only.
	if not _places_checked:
		_check_home_variants()
		_places_checked = true
	var current: Dictionary = DataRegistry.find_event(event_id)
	if current.is_empty():
		_fail(row, "localized product event missing")
		return
	_story.set("_current", current)
	if row.hook in ["result_start", "after_result"]:
		var allowed: Array = row.choices.map(func(value): return int(value))
		for other in current.choices.size():
			if not allowed.is_empty() and other not in allowed:
				var excluded: Dictionary = _story.call("_hands_on_rule", event_id, row.hook, other)
				if excluded.get("id") == row.id:
					_fail(row, "hook opened for excluded choice %d" % other)
					return
	if row.kind == "hold":
		_story.call("_show_choices")
		await get_tree().create_timer(0.35).timeout
		var held: Button
		var allowed: Array = row.choices.map(func(value): return int(value))
		for button in (_story.get("_choice_box") as VBoxContainer).find_children("*", "Button", true, false):
			if not button.has_meta("choice_index") or not button.is_visible_in_tree():
				continue
			var choice := int(button.get_meta("choice_index"))
			var should_hold := allowed.is_empty() or choice in allowed
			if button.has_meta("hold_choice_seconds") != should_hold:
				_fail(row, "unexpected hold state for choice %d" % choice)
				return
			if choice == index:
				held = button
		if held == null:
			_fail(row, "held choice missing")
			return
		if not await _reach(held, row): return
		if _device == "mouse":
			# Fixed frames and accelerated scene timers do not advance the
			# monotonic clock used to reject accidental clicks over new prose.
			OS.delay_msec(maxi(CLICK_GUARD.APPEAR_MSEC, CLICK_GUARD.PAUSE_MSEC))
			await get_tree().process_frame
		await _press(true, held.get_global_rect().get_center())
		await get_tree().create_timer(float(row.params.seconds) + 0.4).timeout
		await _press(false, held.get_global_rect().get_center() if is_instance_valid(held) else Vector2.ZERO)
		if bool(_story.get("_showing_choices")):
			_fail(row, "held choice did not commit")
			return
		if row.id == "cafe_listen_01_hold":
			await _check_cafe_folder_resume(row)
			if _failed:
				return
	else:
		match row.hook:
			"before_choices": _story.call("_show_choices")
			"after_result":
				if _story.get("_event_background_id") != "bank_service_counter_rainy_day":
					_fail(row, "first repayment did not enter the bank")
					return
				_story.call("_on_choice", index)
				for advance in 80:
					if is_instance_valid(_story.get("_interaction_beat")):
						break
					_story.call("_finish_story_scene_transition")
					_story.call("_on_advance")
					await get_tree().process_frame
			"result_start":
				if play_outdoor:
					if _story.get("_event_background_id") != current.get("background"):
						_fail(row, "wrong outdoor establishing shot")
						return
					_story.call("_on_choice", index)
				else:
					_story.set("_pending_result_choice_index", index)
					_story.set("_paragraphs", [str(current.choices[index].get("result_text", ""))])
					_story.call("_open_interaction_on_result_start", event_id, index)
		await get_tree().process_frame
		var beat: Control = _story.get("_interaction_beat")
		if not is_instance_valid(beat):
			_fail(row, "registered hook did not open")
			return
		if play_outdoor:
			var expected: String = row.get("choice_backdrops", {}).get(str(index), row.params.backdrop_path)
			var location: String = preload("res://content/meta/hands_on_locations.json").data.surface_locations[expected.get_file().get_basename()]
			if _story.get("_event_background_id") != location or beat.get_meta("hands_on_art_path") != expected or int(_story.get("_para_index")) != 0:
				_fail(row, "wrong prop or late outdoor cut")
				return
		if row.params.has("home_surface"):
			var location := GameState.get_presentation_home_background_id()
			if location.is_empty():
				location = GameState.housing
			var expected: String = row.get("event_backdrops", {}).get(event_id,
				preload("res://content/meta/hands_on_locations.json").data.home_surfaces[row.params.home_surface][location])
			if beat.get_meta("hands_on_art_path", "") != expected:
				_fail(row, "wrong place for %s in %s" % [event_id, location])
				return
		var paper_id := str(beat.get_meta("hands_on_art_path", "")).get_file().get_basename()
		const DESK := preload("res://scenes/fx/StudioDesk.gd")
		var shared := paper_id in DESK.ROOMS
		var base := "StudioDesk/Spread/" if shared else ""
		var paper := beat.get_node_or_null(base + "NotebookPage") as Control
		var notebook_pages: Dictionary = preload("res://content/meta/hands_on_locations.json").data.notebook_pages
		if notebook_pages.has(paper_id):
			if paper == null or paper.get_script() != preload("res://scenes/fx/NotebookWriting.gd"):
				_fail(row, "ruled artwork opened without registered handwriting")
				return
			var page: Dictionary = notebook_pages[paper_id]
			if shared:
				page = DESK.writing_page(notebook_pages.studio_notebook)
			var baseline: Transform2D = paper.call("_row_transform", 0)
			var finish: Array = page.baselines[0][1]
			var end := Vector2(finish[0], finish[1]) * paper.size
			var along := end - baseline.origin
			var art := beat.get_node_or_null(base + "HandsOnArtwork") as CanvasItem
			if shared and (not art is Polygon2D or not art.get_global_transform().is_equal_approx(paper.get_global_transform())):
				_fail(row, "studio handwriting and page transforms differ")
				return
			var expected_path := str(beat.get_meta("hands_on_art_path"))
			if GameState.turn > 96:
				var stage := 5 if GameState.turn > 192 else 3
				expected_path = "res://assets/interaction/notebook_wear/%s_y%d.jpg" % [paper_id, stage]
			if shared and paper_id != "studio_notebook":
				var room := beat.get_node("StudioDesk/Room") as Polygon2D
				if room.texture.resource_path != expected_path:
					_fail(row, "wrong room behind the book")
					return
				expected_path = expected_path.replace(paper_id, "studio_notebook")
			var lines: TextParagraph = paper.get("_paragraph")
			if baseline.x.dot(along.normalized()) < 0.999 or absf(paper.call("drag_fraction", along.orthogonal())) > 0.001 \
					or lines.get_line_count() > page.baselines.size() or art == null or art.get("texture") == null or art.get("texture").resource_path != expected_path:
				_fail(row, "ink, pen movement or wear escaped the ruled page")
				return
		var widget := beat.get_script().resource_path.trim_prefix("res://") as String
		await _operate(beat, row)
		if _failed: return
		print("HANDS_ON_WIDGET ", widget)
		if is_instance_valid(_story) and is_instance_valid(_story.get("_interaction_beat")):
			_fail(row, "input left beat open")
			return
		if first_payment and (_story.get("_current").id != "story_last_payment_word" or _story.get("_event_background_id") != "bank_service_counter_rainy_day"):
			_fail(row, "stamped receipt did not stay at the bank counter")
			return
		var locations: Array = current.choices[index].get("result_paragraph_backgrounds", [])
		if play_outdoor and not locations.is_empty():
			for advance in 80:
				if _story.call("_story_source_paragraph_index", _story.get("_para_index")) == 1:
					break
				_story.call("_finish_story_scene_transition")
				_story.call("_on_advance")
				await get_tree().process_frame
			if _story.get("_event_background_id") != locations[1]:
				_fail(row, "printed copy did not return to the river")
				return
	_cases += 1
	print("HANDS_ON_ROW %s %s %s event=%s choice=%d" % [LocaleManager.language, _device, row.id, event_id, index])
	if is_instance_valid(_story):
		_story.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _check_reunion_photos(row: Dictionary, phones: Dictionary) -> void:
	var original: Dictionary = _story.get("_current")
	var home := GameState.housing
	var photos := ["res://assets/interaction/feed_jaehyuk_uniform.jpg",
		"res://assets/interaction/feed_jaehyuk_profile.jpg"]
	for path in photos:
		if not load(path) is Texture2D:
			_fail(row, "missing reunion photo " + path)
	for address in ["gosiwon", "oneroom", "villa", "apartment", "gangnam"]:
		GameState.housing = address
		_story.set("_current", {"id": row.event_id, "reunion_replies": ""})
		var call: Dictionary = _story.call("_hands_on_rule", row.event_id, row.hook)
		if call.params.images != photos or call.params.backdrop_path != phones[address]:
			_fail(row, "wrong opening photo or phone for " + address)
	_story.set("_current", {"id": row.event_id, "reunion_replies": "0"})
	if not _story.call("_hands_on_rule", row.event_id, row.hook).is_empty():
		_fail(row, "phone repeated after first answer")
	_story.set("_current", {"id": row.event_id})
	var legacy: Dictionary = _story.call("_hands_on_rule", row.event_id, row.hook)
	if legacy.params.images != [photos[1], "res://assets/interaction/feed_jaehyuk_watch.jpg"] \
			or not str(legacy.params.backdrop_path).ends_with("/tent_phone.jpg"):
		_fail(row, "new photos leaked into old reunion")
	_story.set("_current", original)
	GameState.housing = home


func _check_home_variants() -> void:
	var original_housing := GameState.housing
	var original_flags := GameState.flags.duplicate(true)
	var locations: Dictionary = preload("res://content/meta/hands_on_locations.json").data
	for row: Dictionary in RULES.data:
		if row.id == "arc_jaehyuk_01_reunion_feed":
			_check_reunion_photos(row, locations.home_surfaces.phone)
		if not row.params.has("home_surface"):
			continue
		var surfaces: Dictionary = locations.home_surfaces[row.params.home_surface]
		for home: String in locations.home_locations:
			var shared := home == "daeun_newlywed_home"
			GameState.housing = "villa" if shared else home
			GameState.flags["arc_daeun_wedding_day_seen"] = shared
			GameState.flags["daeun_divorced"] = false
			var index := int(row.choices.front()) if not row.choices.is_empty() else -1
			var rule: Dictionary = _story.call("_hands_on_rule", row.event_id, row.hook, index)
			if rule.get("params", {}).get("backdrop_path") != surfaces[home]:
				_fail(row, "wrong housing variant: " + home)
			if shared:
				GameState.flags["daeun_divorced"] = true
				rule = _story.call("_hands_on_rule", row.event_id, row.hook, index)
				if rule.get("params", {}).get("backdrop_path") != surfaces.villa:
					_fail(row, "divorced save did not return to its current home")
	GameState.housing = original_housing
	GameState.flags = original_flags


func _check_cafe_folder_resume(row: Dictionary) -> void:
	var context: Dictionary = _story.build_save_resume_context()
	var folder: TextureRect = _story.get("_bg_img")
	if context.get("phase") != "result" or context.get("pending_follow_up") != "cafe_peek_01" \
			or context.get("pending_result_choice_index") != 0 or folder.texture == null \
			or folder.texture.resource_path != row.params.result_art or GameState.event_log.size() != 1:
		_fail(row, "opening the folder did not commit the localized result and close-up")
		return
	if not SaveManager.save_game(7, context):
		_fail(row, "could not save the folder result")
		return
	_story.queue_free()
	await get_tree().process_frame
	GameState.start_new_game()
	if not SaveManager.load_game(7):
		_fail(row, "could not reload the folder result")
		return
	_story = load("res://scenes/StoryMode.tscn").instantiate()
	add_child(_story)
	await get_tree().process_frame
	await get_tree().process_frame
	folder = _story.get("_bg_img")
	if not _story.get("_pending_after_result") or _story.get("_pending_follow_up") != "cafe_peek_01" \
			or folder.texture == null or folder.texture.resource_path != row.params.result_art \
			or GameState.event_log.size() != 1:
		_fail(row, "restoring the folder result lost its image/continuation or repeated the receipt")
		return
	print("CAFE_FOLDER_RESULT_RESUME_OK lang=%s device=%s choice=0 receipts=1" % [LocaleManager.language, _device])


func _pin_fits_glass(beat: Control) -> bool:
	var id := str(beat.get("backdrop_path")).get_file().get_basename()
	var rects: Dictionary = preload("res://content/meta/hands_on_locations.json").data.pin_glass_rects
	var coords: Array = rects.get(id, [])
	var panel := beat.find_child("PinPad", true, false) as Control
	if coords.size() != 4 or not panel:
		return false
	var art := panel.get_parent().get_parent() as TextureRect
	if not art:
		return false
	var glass := art.get_global_transform() * Rect2(coords[0], coords[1], coords[2], coords[3])
	if glass.get_center().distance_to(panel.get_global_rect().get_center()) > 2.0:
		return false
	for key: Button in beat.get("_keys").values():
		if not glass.encloses(key.get_global_rect()):
			return false
	return glass.encloses(panel.get_global_rect())


func _operate(beat: Control, row: Dictionary) -> void:
	var center := get_viewport().get_visible_rect().size * 0.5
	match row.kind:
		"pin":
			if not _pin_fits_glass(beat):
				_fail(row, "keypad exceeds or misses the center of the authored glass")
				return
			# Burst input must accept every digit while reusing the same keypad voice.
			for key in ["1", "2", "del", "del"]:
				beat.call("_press", key)
			var key_audio: AudioStreamPlayer = beat.get("_key_audio")
			if beat.get("_entered") != "" or not is_instance_valid(key_audio) or not key_audio.playing:
				_fail(row, "rapid keypad input did not clear the digits on a single voice")
				return
			for voice in AudioManager._pool:
				if voice.playing and voice.stream == key_audio.stream:
					_fail(row, "keypad taps overlapped in the shared sound pool")
					return
			if row.params.has("wrong_reply_key"):
				for key in ["2", "2", "2", "2", "ok"]:
					var wrong: Button = beat.get("_keys")[key]
					if not await _reach(wrong, row): return
					await _tap(wrong.get_global_rect().get_center())
				if beat.get("_done") or beat.get("_status").text != _story.call("_hands_on_text", row.params.wrong_reply_key):
					_fail(row, "wrong PIN must keep the keypad open with the localized rejection")
					return
			for key in ["1", "1", "1", "1", "ok"]:
				var btn: Button = beat.get("_keys")[key]
				if not await _reach(btn, row): return
				await _tap(btn.get_global_rect().get_center())
		"trace", "sign", "scan":
			if _device == "pad":
				await _press(true, center)
				await get_tree().create_timer(0.4).timeout
				await _press(false, center)
				var paused: float = beat.get("_progress")
				await get_tree().create_timer(0.2).timeout
				if paused <= 0 or paused >= 1 or float(beat.get("_progress")) != paused:
					_fail(row, "A must move, pause on release, and retain partial progress")
					return
				await _press(true, center)
				await get_tree().create_timer(3.0).timeout
				await _press(false, center)
			else:
				for attempt in 10:
					if not is_instance_valid(beat) or beat.get("_done"):
						break
					var start := center - Vector2(360, 0)
					await _press(true, start)
					var move := InputEventMouseMotion.new()
					move.position = center + Vector2(360, 0)
					move.relative = Vector2(720, 0)
					move.button_mask = MOUSE_BUTTON_MASK_LEFT
					get_viewport().push_input(move, true)
					await _press(false, move.position)
		"type":
			for pass_index in str(beat.get("reply_text")).length() + 1:
				if int(beat.get("_shown")) >= str(beat.get("reply_text")).length():
					break
				await _tap(Vector2(32, 64))
			var send := beat.get("_send") as Button
			if not await _reach(send, row): return
			var point := send.get_global_rect().get_center()
			await _tap(point)
			if bool(beat.get("_done")):
				_fail(row, "short Send press committed")
				return
			await _press(true, point)
			await get_tree().create_timer(1.0).timeout
			await _press(false, point)
		"feed":
			if row.params.get("delete", false):
				await _press(true, center)
				await get_tree().create_timer(1.4).timeout
				await _press(false, center)
			else:
				if _device == "mouse" and row.params.images.size() > 1:
					for direction in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
						await _wheel(direction, center)
						var expected := 1 if direction == MOUSE_BUTTON_WHEEL_DOWN else 0
						if not is_instance_valid(beat) or int(beat.get("_index")) != expected:
							_fail(row, "each wheel notch must page exactly once")
							return
				for card in row.params.images:
					await _tap(center)
		_:
			_fail(row, "missing input driver for " + str(row.kind))
			return
	await get_tree().create_timer(3.8).timeout


func _wheel(direction: MouseButton, where: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = direction
		event.pressed = down
		event.position = where
		event.global_position = where
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func _tap(where: Vector2) -> void:
	await _press(true, where)
	await _press(false, where)


## Discover a path from the actual initial focus; traverse it only with D-pad
## events so missing focus and disconnected controls fail the playback.
func _reach(target: Control, row: Dictionary) -> bool:
	if _device != "pad":
		return true
	await get_tree().process_frame
	var origin := get_viewport().gui_get_focus_owner()
	var scope: Control = _story._interaction_beat if is_instance_valid(_story._interaction_beat) else _story._choice_box
	if not is_instance_valid(origin) or (origin != scope and not scope.is_ancestor_of(origin)):
		_fail(row, "missing initial focus on active controls")
		return false
	var queue: Array[Control] = [origin]
	var paths := {origin: []}
	var buttons := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]
	while not queue.is_empty() and not paths.has(target):
		var here: Control = queue.pop_front()
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			var next := here.find_valid_focus_neighbor(side)
			if next and scope.is_ancestor_of(next) and not paths.has(next):
				paths[next] = paths[here] + [buttons[side]]
				queue.append(next)
	if not paths.has(target):
		_fail(row, "unreachable by D-pad: " + str(target.name))
		return false
	for button in paths[target]:
		for down in [true, false]:
			var event := InputEventJoypadButton.new()
			event.button_index = button
			event.pressed = down
			Input.parse_input_event(event)
			await get_tree().process_frame
	if get_viewport().gui_get_focus_owner() != target:
		_fail(row, "D-pad did not focus " + str(target.name))
		return false
	return true


func _press(down: bool, where: Vector2) -> void:
	if _device == "pad":
		var event := InputEventJoypadButton.new()
		event.device = 0
		event.button_index = JOY_BUTTON_A
		event.pressed = down
		Input.parse_input_event(event)
	else:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = where
		event.global_position = where
		event.pressed = down
		get_viewport().push_input(event, true)
	await get_tree().process_frame


func _fail(row: Dictionary, detail: String) -> void:
	_failed = true
	push_error("HANDS_ON_CHECK_FAIL %s %s %s: %s" % [LocaleManager.language, _device, row.id, detail])
