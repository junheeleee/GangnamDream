extends ColorRect
## An illustrated, player-paced reading with no choice or result transaction.
signal finished

var pages: PackedStringArray
var page_index := 0
var passage := Label.new()
var advance := Button.new()
var close_timer: Timer

func present(text: String, background: String = "", arm_immediately: bool = true) -> void:
	name = "YearOneReading"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.BLACK
	z_index = 200
	pages = text.split("\n\n", false)
	if not background.is_empty():
		var image := TextureRect.new()
		image.texture = load(ImageRegistry.get_background(background))
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.modulate = Color(0.48, 0.48, 0.48)
	add_child(passage)
	passage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	passage.anchor_left = 0.12
	passage.anchor_right = 0.88
	passage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	passage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	passage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	passage.add_theme_font_size_override("font_size", 26)
	passage.add_theme_constant_override("outline_size", 4)
	passage.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	passage.text = pages[0]
	add_child(advance)
	advance.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	advance.offset_top = -76
	advance.offset_bottom = -28
	advance.offset_left = -80
	advance.offset_right = 80
	advance.text = LocaleManager.ui("계속", "Continue")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		advance.set_focus_neighbor(side, NodePath("."))
	advance.pressed.connect(_next_page)
	advance.disabled = true
	if arm_immediately:
		_arm_advance()

func _arm_advance() -> void:
	await get_tree().process_frame
	while Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	advance.disabled = false
	advance.grab_focus()

func _next_page() -> void:
	if advance.disabled:
		return
	page_index += 1
	if page_index >= pages.size():
		advance.disabled = true
		queue_free()
		finished.emit()
	else:
		passage.text = pages[page_index]

func present_close(texture_path: String, title: String, missed: String, year: int = 1) -> void:
	set_meta("year_close", true)
	present(missed, "", false)
	advance.hide()
	passage.hide()
	var image := TextureRect.new()
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if not texture_path.is_empty():
		image.texture = ImageRegistry.load_texture(texture_path)
	var memory := GameState.get_year_scene_selection(year)
	var memory_title := ""
	for choice: Dictionary in GameState.build_year_scene_choices(year):
		if choice.year_scene.scene_id == memory:
			memory_title = str(choice.text)
			break
	var caption := UIStyle.make_label(memory_title, 23, "#f1eee6")
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left = 48
	caption.offset_top = -86
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.override_constant(caption, "outline_size", 4)
	UIStyle.override_color(caption, "font_outline_color", Color.BLACK)
	var reduced := bool(SaveManager.get_setting("reduce_motion", SaveManager.get_setting("reduced_motion", false)))
	close_timer = Timer.new()
	close_timer.one_shot = true
	add_child(close_timer)
	close_timer.start(2.15)
	await close_timer.timeout
	if year > 1:
		# Keep the selected image until the player is ready. No new call or receipt.
		pages = PackedStringArray([memory_title])
		passage.text = memory_title
		advance.show()
		_arm_advance()
		return
	if not reduced:
		var fade := create_tween().set_parallel(true)
		fade.tween_property(image, "modulate:a", 0.0, 0.60)
		fade.tween_property(caption, "modulate:a", 0.0, 0.60)
		await fade.finished
	image.hide()
	caption.hide()
	close_timer.start(0.42)
	await close_timer.timeout
	caption.text = title
	caption.modulate.a = 1.0
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.anchor_top = 0.31
	caption.anchor_bottom = 0.43
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.override_color(caption, "font_color", Color("#9ea6ad"))
	caption.show()
	passage.show()
	AudioManager.play("phone_vibrate", -8.0)
	advance.show()
	_arm_advance()
