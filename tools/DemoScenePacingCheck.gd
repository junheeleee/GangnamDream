extends Node
## Run through StoryNameplateBootstrap with fresh storage. Captions are injected
## only into this process, so unpublished translations never enter the game.
const STORY := preload("res://scenes/StoryMode.tscn")
const CARDS := preload("res://content/meta/prologue_time_cards.json")
const JUMPS := ["story_flashforward", "story_arrival", "story_knee_door", "story_last_payment_wait"]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	GameState.start_new_game()
	LocaleManager.set_language("ko")
	var captions: Dictionary = CARDS.data
	for id in captions:
		var entry: Variant = captions[id]
		if id not in JUMPS or not entry is Dictionary:
			_fail("unknown time jump or invalid caption map: " + str(id))
			return
		if not entry.is_empty():
			for language in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
				if str(entry.get(language, "")).strip_edges().is_empty():
					_fail("missing localized caption: %s/%s" % [id, language])
					return
	for i in JUMPS.size():
		var id: String = JUMPS[i]
		captions[id] = {"ko": "QA " + id}
		SaveManager.set_setting("reduce_motion", i == 2)
		GameState.pending_story_queue = [id]
		var story = STORY.instantiate()
		add_child(story)
		await get_tree().process_frame
		var card: ColorRect = story._time_card
		if not is_instance_valid(card) or card.color != Color.BLACK or story.can_manual_save_story():
			_fail("missing black card or active save: " + id)
			return
		var caption := card.get_child(0) as Label
		if caption.text != "QA " + id:
			_fail("wrong caption: " + id)
			return
		if i == 0:
			await get_tree().create_timer(1.15).timeout
			if caption.modulate.a < 0.95:
				_fail("unreadable caption during hold")
				return
			await get_tree().create_timer(1.9).timeout
		elif i == 2:
			if caption.modulate.a != 1.0:
				_fail("reduced motion starts transparent")
				return
			await get_tree().create_timer(1.4).timeout
		else:
			var press: InputEvent
			if i == 1:
				press = InputEventMouseButton.new()
				press.button_index = MOUSE_BUTTON_LEFT
			else:
				press = InputEventJoypadButton.new()
				press.button_index = JOY_BUTTON_A
			press.pressed = true
			Input.parse_input_event(press)
			await get_tree().process_frame
			press.pressed = false
			Input.parse_input_event(press)
			await get_tree().process_frame
		if is_instance_valid(story._time_card) or story._current.id != id or story._para_index != 0:
			_fail("skip/timeout failed to reveal exactly first paragraph: " + id)
			return
		story.queue_free()
		await get_tree().process_frame
		captions.erase(id)
	GameState.pending_story_queue = ["story_knee_choice", "story_last_payment_wait"]
	var story = STORY.instantiate()
	add_child(story)
	await get_tree().create_timer(0.8).timeout
	for step in 100:
		if story._scene_end_remaining > 0:
			break
		if story._showing_choices:
			story._on_choice(0)
		else:
			story._on_advance()
		await get_tree().create_timer(0.06).timeout
	if story._scene_end_remaining < 1.0:
		_fail("decision result skipped its hold")
		return
	var remaining: float = story._scene_end_remaining
	story._on_advance()
	if story._scene_end_remaining != remaining or story.can_manual_save_story():
		_fail("second confirmation changed pending outcome")
		return
	await get_tree().create_timer(2.3).timeout
	if story._current.id == "story_knee_choice" or story._scene_end_remaining > 0:
		_fail("scene failed to progress after hold")
		return
	print("DEMO_SCENE_PACING_OK jumps=4 normal reduced_motion mouse pad result_hold")
	story.queue_free()
	await get_tree().process_frame
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	get_tree().quit()

func _fail(message: String) -> void:
	push_error("DEMO_SCENE_PACING_FAIL " + message)
	get_tree().quit(1)
