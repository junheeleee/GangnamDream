extends Control

signal continued
signal details_requested

var continue_button: Button

func _ready() -> void:
	name = "JanuaryReceipt"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var desk := TextureRect.new()
	desk.texture = ImageRegistry.load_texture(ImageRegistry.get_background("v2_first_bill_desk_closeup"))
	desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	desk.mouse_filter = MOUSE_FILTER_IGNORE
	desk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(desk)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.TRANSPARENT, Color("#06080beb")])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill_from = Vector2(0.5, 0.4)
	fade.fill_to = Vector2(0.5, 1)
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	column.grow_vertical = GROW_DIRECTION_BEGIN
	column.offset_left = 56
	column.offset_right = -56
	column.offset_top = -48
	column.offset_bottom = -48
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var title := Label.new()
	title.text = LocaleManager.ui("1월 말", "End of January")
	title.add_theme_font_override("font", FontKit.ui_bold())
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	var caption := Label.new()
	caption.text = LocaleManager.ui("월세 메모가 영수증 밑으로 밀려 나와 있었다.", "The rent note poked out from under the receipts.")
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 20)
	column.add_child(caption)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	continue_button = Button.new()
	continue_button.text = LocaleManager.ui("계속", "Continue")
	continue_button.custom_minimum_size = Vector2(176, 48)
	continue_button.pressed.connect(func(): continued.emit())
	row.add_child(continue_button)
	var details := Button.new()
	details.name = "ReceiptDetails"
	details.text = LocaleManager.ui("자세히", "Details")
	details.custom_minimum_size = Vector2(140, 48)
	details.pressed.connect(func(): details_requested.emit())
	row.add_child(details)
	continue_button.focus_neighbor_right = continue_button.get_path_to(details)
	details.focus_neighbor_left = details.get_path_to(continue_button)
