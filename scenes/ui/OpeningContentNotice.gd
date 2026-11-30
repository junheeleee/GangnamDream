extends ColorRect

signal accepted
signal dismissed

func _ready() -> void:
	name = "ContentNotice"
	color = Color.BLACK
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.anchor_left = 0.18
	layout.anchor_right = 0.82
	layout.anchor_top = 0.23
	layout.anchor_bottom = 0.77
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 28)
	add_child(layout)
	var text := Label.new()
	text.text = LocaleManager.ui("이 이야기에는 빚, 가족의 죽음, 도박과 정신적 고통에 관한 묘사가 있습니다.", "This story depicts debt, the death of a parent, gambling, and mental distress.")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_override("font", FontKit.ui_regular())
	text.add_theme_font_size_override("font_size", 20)
	layout.add_child(text)
	var confirm := Button.new()
	confirm.name = "NoticeContinue"
	confirm.text = LocaleManager.ui("계속", "Continue")
	confirm.size_flags_horizontal = SIZE_SHRINK_CENTER
	confirm.custom_minimum_size = Vector2(168, 48)
	layout.add_child(confirm)
	for direction in ["top", "bottom", "left", "right"]:
		confirm.set("focus_neighbor_" + direction, NodePath("."))
	confirm.focus_next = NodePath(".")
	confirm.focus_previous = NodePath(".")
	confirm.pressed.connect(func(): accepted.emit(), CONNECT_ONE_SHOT)
	BGMPlayer.enter_ambient_bed(0)
	BGMPlayer.clear_ambience_immediate()
	confirm.call_deferred("grab_focus")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		dismissed.emit()
