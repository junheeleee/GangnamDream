extends ColorRect

signal selected(event_id: String)
const FILM := preload("res://systems/YearOneFilm.gd")
var buttons := {}

func present(root: String, options: Dictionary) -> void:
	name = "YearOneInvitation"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.BLACK
	z_index = 200
	var image := TextureRect.new()
	image.texture = load(ImageRegistry.get_background("current_housing"))
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.modulate = Color(0.32, 0.32, 0.32)
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 280
	list.add_theme_constant_override("separation", 10)
	center.add_child(list)
	var title := Label.new()
	title.text = FILM.label("calendar" if root == FILM.DOOR else "contacts")
	if root == FILM.DAEUN:
		title.text = LocaleManager.ui("새벽 외출", "Out before dawn")
	list.add_child(title)
	for id: String in options:
		var button := Button.new()
		button.text = FILM.label(options[id])
		if root == FILM.DAEUN and id == FILM.DAEUN:
			button.text = LocaleManager.ui("편의점에 들른다", "Stop by the convenience store")
		button.custom_minimum_size.y = 44
		list.add_child(button)
		buttons[options[id]] = button
		button.pressed.connect(_choose.bind(id))
	var values := buttons.values()
	for index in values.size():
		var button: Button = values[index]
		button.focus_neighbor_top = button.get_path_to(values[posmod(index - 1, values.size())])
		button.focus_neighbor_bottom = button.get_path_to(values[(index + 1) % values.size()])
	values[0].grab_focus()

func _choose(id: String) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	selected.emit(id)
