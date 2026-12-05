extends Node
## FlashforwardVisualCheck — 장면 로컬 Black 미래가 세이브와 다음 씬을 오염시키지 않는지 검증.

var _story: Node = null

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	GameState.start_new_game()
	BGMPlayer.update_idle_ambience()
	var original_tint: float = GameState.moral_tint
	GameState.pending_story_queue = ["story_flashforward"]
	var packed := load("res://scenes/StoryMode.tscn") as PackedScene
	_story = packed.instantiate()
	get_tree().root.add_child(_story)
	await get_tree().process_frame
	if not is_instance_valid(_story.get("_time_card")) or BGMPlayer._ambience_player.playing \
			or BGMPlayer._human_ambience_player.playing or BGMPlayer._season_player.playing:
		_fail("future time card inherited present-day sound")
		return
	await _wait_for_time_card()
	await get_tree().create_timer(0.25).timeout

	if BGMPlayer._current_ambience_key != "apartment" or not BGMPlayer._ambience_player.playing \
			or BGMPlayer._human_ambience_player.playing or BGMPlayer._season_player.playing:
		_fail("first interior did not open with its room tone alone")
		return

	var current: Dictionary = _story.get("_current")
	var direction: Dictionary = _story.get("_direction")
	if str(current.get("id", "")) != "story_flashforward" or str(direction.get("visual", "")) != "black_future":
		_fail("flashforward visual direction did not reach StoryMode")
		return
	if not bool(_story.get("_story_visual_override_active")):
		_fail("flashforward scene-local override is inactive")
		return
	var hud_panel := _story.get("_hud_panel") as Control
	if hud_panel == null or hud_panel.visible:
		_fail("flashforward exposed present-day HUD over the future scene")
		return
	var bg_img := _story.get("_bg_img") as TextureRect
	var expected_bg: String = ImageRegistry.get_background("penthouse")
	if bg_img == null or bg_img.texture == null or bg_img.texture.resource_path != expected_bg:
		_fail("flashforward did not use the high-floor interior background")
		return
	var portrait_frame := _story.get("_portrait_frame") as Control
	var portrait := _story.get("_portrait") as TextureRect
	var name_panel := _story.get("_name_panel") as Control
	if portrait_frame == null or portrait_frame.visible or name_panel == null or name_panel.visible:
		_fail("flashforward narration exposed a portrait or speaker name")
		return
	if not is_equal_approx(float(_story.get("_story_moral_norm")), -0.80):
		_fail("flashforward did not render at Black future intensity")
		return
	if not is_equal_approx(GameState.moral_tint, original_tint):
		_fail("flashforward mutated persistent moral_tint")
		return
	var bg_material := _story.get("_story_bg_material") as ShaderMaterial
	var surface_material := _story.get("_story_surface_material") as ShaderMaterial
	var black_brightness := (
		float(bg_material.get_shader_parameter("brightness"))
		if bg_material != null else 1.0)
	if bg_material == null or black_brightness <= 0.0 or black_brightness >= 1.0:
		_fail("flashforward background was not semantically darkened")
		return
	if surface_material == null or not is_equal_approx(float(surface_material.get_shader_parameter("black_intensity")), 0.80):
		_fail("flashforward surface shader did not receive Black override")
		return

	_story.call("_on_choice", 0)
	_story.call("_after_result")
	var arrival_card: Node = _story.get("_time_card")
	if not is_instance_valid(arrival_card):
		_fail("arrival is missing its opaque time card")
		return
	await Signal(arrival_card, "revealing")
	if _story._story_scene_transition_active or _story._story_transition_snapshot.visible \
			or _story._story_transition_portrait_snapshot.visible or _story._typing \
			or bg_img.texture.resource_path != ImageRegistry.get_background("goshiwon_room"):
		_fail("arrival was not prepared beneath its cover")
		return
	await Signal(arrival_card, "finished")
	await get_tree().process_frame
	current = _story.get("_current")
	if str(current.get("id", "")) != "story_arrival":
		_fail("flashforward did not continue to story_arrival")
		return
	if bool(_story.get("_story_visual_override_active")):
		_fail("scene-local override leaked into story_arrival")
		return
	if hud_panel == null or hud_panel.visible:
		_fail("story_arrival exposed the numeric HUD after the time cut")
		return
	if portrait == null or portrait.modulate != Color.WHITE or portrait_frame.visible or name_panel.visible:
		_fail("arrival narration retained a face treatment or exposed a speaker")
		return
	if not is_zero_approx(float(_story.get("_story_moral_norm"))):
		_fail("story_arrival did not return to persistent Gray state")
		return
	var arrival_brightness := float(bg_material.get_shader_parameter("brightness"))
	if arrival_brightness <= black_brightness + 0.05 or arrival_brightness > 1.16:
		_fail("story_arrival background did not restore a brighter Gray treatment")
		return
	if not is_equal_approx(GameState.moral_tint, original_tint):
		_fail("follow-up transition polluted persistent moral_tint")
		return

	_story.queue_free()
	await get_tree().process_frame
	await AudioManager.drain_pending_timers_for_exit()
	for player: AudioStreamPlayer in AudioManager._pool:
		player.stop()
		player.stream = null
	BGMPlayer.stop()
	await get_tree().create_timer(0.25).timeout
	print("FLASHFORWARD_VISUAL_OK local=-0.80 arrival=0.00 save_clean=1")
	get_tree().quit(0)

func _wait_for_time_card() -> void:
	var card: Node = _story.get("_time_card")
	if is_instance_valid(card):
		await Signal(card, "finished")

func _fail(message: String) -> void:
	push_error("FLASHFORWARD_VISUAL_FAIL " + message)
	get_tree().quit(1)
