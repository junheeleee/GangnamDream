extends ColorRect
## An illustrated, player-paced reading with no choice or result transaction.
signal finished

var pages: PackedStringArray
var page_index := 0
var passage := Label.new()
var advance := Button.new()

func present(text: String, background: String = "") -> void:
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
	await get_tree().process_frame
	while Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	advance.disabled = false
	advance.grab_focus()

func _next_page() -> void:
	page_index += 1
	if page_index >= pages.size():
		advance.disabled = true
		queue_free()
		finished.emit()
	else:
		passage.text = pages[page_index]
		if get_meta("year_close", false):
			AudioManager.play("phone_vibrate", -8.0)
