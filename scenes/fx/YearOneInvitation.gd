extends ColorRect

signal selected(event_id: String)
const FILM := preload("res://systems/YearOneFilm.gd")
var _guard := preload("res://scenes/ui/ChoiceClickGuard.gd").new()
var buttons := {}
var dismiss_button: Button
var reopen_button: Button
var _list: VBoxContainer
var _last_choice: Button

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
	list.custom_minimum_size.x = 360 if root == FILM.DOOR else 280
	list.add_theme_constant_override("separation", 10)
	center.add_child(list)
	_list = list
	var header := HBoxContainer.new()
	list.add_child(header)
	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = FILM.label("calendar" if root == FILM.DOOR else "contacts")
	if root in [FILM.DAEUN, FILM.DAEUN_REGULAR]:
		title.text = LocaleManager.ui("새벽 외출", "Out before dawn")
	header.add_child(title)
	if root == FILM.DOOR:
		UIStyle.override_font_size(title, "font_size", 22)
		dismiss_button = Button.new()
		UIStyle.override_font_size(dismiss_button, "font_size", 18)
		dismiss_button.text = FILM.label("close")
		dismiss_button.flat = true
		dismiss_button.custom_minimum_size.y = 44
		header.add_child(dismiss_button)
		dismiss_button.pressed.connect(_fold_calendar)
		reopen_button = Button.new()
		reopen_button.text = LocaleManager.ui("일정 다시 보기", "Reopen calendar")
		reopen_button.custom_minimum_size = Vector2(240, 52)
		UIStyle.override_font_size(reopen_button, "font_size", 20)
		center.add_child(reopen_button)
		reopen_button.hide()
		reopen_button.pressed.connect(_open_calendar)
	for id: String in options:
		var button := Button.new()
		button.text = FILM.label(options[id])
		if id in [FILM.DAEUN, FILM.DAEUN_REGULAR] or (root == FILM.REENTRY and id == "arc_daeun_02_regular" and not FILM.has_first_name()):
			button.text = LocaleManager.ui("편의점에 들른다", "Stop by the convenience store")
		if options[id] == "close":
			button.text = FILM.line("stay_home" if root in [FILM.DAEUN, FILM.DAEUN_REGULAR] else "leave_phone")
		if root == FILM.FRIDAY:
			button.text = FILM.line("decline_friday" if id == FILM.PASS else "keep_friday")
		button.custom_minimum_size.y = 52 if root == FILM.DOOR else 44
		if root == FILM.DOOR:
			UIStyle.override_font_size(button, "font_size", 20)
		list.add_child(button)
		buttons[options[id]] = button
		button.pressed.connect(_choose.bind(id))
	var values := buttons.values()
	for index in values.size():
		var button: Button = values[index]
		button.focus_neighbor_top = button.get_path_to(values[posmod(index - 1, values.size())])
		button.focus_neighbor_bottom = button.get_path_to(values[(index + 1) % values.size()])
	if is_instance_valid(dismiss_button):
		var first: Button = values.front()
		var last: Button = values.back()
		first.focus_neighbor_top = first.get_path_to(dismiss_button)
		last.focus_neighbor_bottom = last.get_path_to(dismiss_button)
		dismiss_button.focus_neighbor_bottom = dismiss_button.get_path_to(first)
		dismiss_button.focus_neighbor_top = dismiss_button.get_path_to(last)
	_guard.open(get_viewport().get_mouse_position())
	values[0].grab_focus()

func _input(event: InputEvent) -> void:
	if is_instance_valid(_list) and _list.visible and _guard.consumes(event, _list.get_global_rect()):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(dismiss_button) and not is_queued_for_deletion() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _list.visible:
			_fold_calendar()

func _fold_calendar() -> void:
	var focused := get_viewport().gui_get_focus_owner() as Button
	_last_choice = focused if focused in buttons.values() else buttons.values().front()
	_list.hide()
	reopen_button.show()
	reopen_button.grab_focus()

func _open_calendar() -> void:
	reopen_button.hide()
	_list.show()
	_last_choice.grab_focus()

func _choose(id: String) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	selected.emit(id)
