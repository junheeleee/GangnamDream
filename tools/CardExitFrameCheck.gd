extends "res://tools/YearOneDemoCheck.gd"
## Record consecutive drawn frames around the public first-year boundaries.
var output := ""
var frames: FileAccess
var frame_index := 0
var tail := 0

func _ready() -> void:
	output = OS.get_environment("CARD_EXIT_FRAMES")
	if output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		get_tree().quit(1)
		return
	frames = FileAccess.open(output.path_join("frames.jsonl"), FileAccess.WRITE)
	RenderingServer.frame_post_draw.connect(_sample)
	await super()

func _drive_story(story: Node) -> void:
	# Let the four captions play at their authored speed in this recording.
	if is_instance_valid(story.get("_time_card")) or SceneTransition.card_blocks_input() or (story._is_chapter_card and SceneTransition._transition_alpha > 0.0):
		return
	await super(story)

func _drive_main(main: Node) -> bool:
	# Give each new reading/settlement page one fully uncovered rendered frame.
	if SceneTransition._transition_alpha > 0.0:
		return false
	return await super(main)

func _graceful_shutdown(exit_code: int) -> void:
	for i in 20:
		await get_tree().process_frame
	await super(exit_code)

func _sample() -> void:
	frame_index += 1
	var scene := get_tree().current_scene
	var path := _scene_script_path(scene) if is_instance_valid(scene) else ""
	var surface := ""
	var art := ""
	var event := ""
	var snapshot := ""
	var local_alpha := 0.0
	var typing := false
	var text := ""
	var turn := int(GameState.turn)
	if path == STORY_SCRIPT:
		event = str(scene._current.get("id", ""))
		if is_instance_valid(scene._time_card):
			surface = "time-" + event
			local_alpha = scene._time_card.color.a
		elif scene._is_chapter_card:
			surface = "chapter"
		if scene._bg_img.texture:
			art = scene._bg_img.texture.resource_path
		if scene._story_transition_snapshot.visible and scene._story_transition_snapshot.texture:
			snapshot = scene._story_transition_snapshot.texture.resource_path
		typing = scene._typing
		text = scene._body_lbl.text
	elif path == MAIN_SCRIPT:
		var reading = scene.get_node_or_null("YearOneReading")
		if is_instance_valid(reading) and reading.is_visible_in_tree():
			surface = "year-end" if reading.get_meta("year_close", false) else "reading-%s" % reading.get_meta("breather_month", 0)
			if reading.get_child(0) is TextureRect:
				art = reading.get_child(0).texture.resource_path
		elif is_instance_valid(scene.get_node_or_null("YearOneInvitation")):
			surface = "invitation"
		elif scene.modal_layer.visible and scene._modal_kind == "full_story_month_cash":
			surface = "settlement"
	var watched := surface.begins_with("time-") or surface in ["chapter", "reading-1", "reading-2", "year-end"] or (surface == "settlement" and turn >= 48) or (turn == 48 and path == STORY_SCRIPT) or (turn == 6 and surface == "invitation")
	if watched:
		tail = 18
	elif tail > 0:
		tail -= 1
	var row := {"frame": frame_index, "turn": turn, "scene": path.get_file(), "surface": surface, "event": event, "art": art.get_file(), "snapshot": snapshot.get_file(), "card": local_alpha, "cover": SceneTransition._transition_alpha, "typing": typing, "letters": text.length()}
	if watched or tail > 0:
		var image := get_viewport().get_texture().get_image()
		if image.get_size() != Vector2i(1280, 800):
			_fail("expected 1280x800, got %s" % image.get_size())
			return
		var file := "%07d.jpg" % frame_index
		if image.save_jpg(output.path_join(file), 0.86) != OK:
			_fail("cannot save " + file)
			return
		row["image"] = file
	frames.store_line(JSON.stringify(row))
	frames.flush()
