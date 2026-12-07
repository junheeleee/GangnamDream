extends Control
## A photo feed sits inside the phone glass. A separate result hook owns deletion.
signal completed(value: Variant)

var params: Dictionary
var _index := 0
var _photo := TextureRect.new()
var _screen := VBoxContainer.new()
var _position := Label.new()
var _next: Button
const PHONE := preload("res://scenes/ui/DecisionPhone.gd")
var _hold := 0.0
var _holding := false
var _done := false
var _start := Vector2.ZERO
var _pointer_down := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var desk := Control.new()
	add_child(desk)
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop := TextureRect.new()
	backdrop.texture = load(params.backdrop_path)
	if has_meta("hands_on_grade"):
		backdrop.material = get_meta("hands_on_grade")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.add_child(backdrop)
	_screen.anchor_left = 0.387
	_screen.anchor_right = 0.606
	_screen.anchor_top = 0.205
	_screen.anchor_bottom = 0.81
	if params.get("delete", false):
		_screen.anchor_left = 0.437
		_screen.anchor_right = 0.567
		_screen.anchor_top = 0.34
		_screen.anchor_bottom = 0.60
	if has_meta("phone_glass_center"):
		var center := float(get_meta("phone_glass_center"))
		var half_width: float = 0.065 if params.get("delete", false) else 0.101
		_screen.anchor_left = center - half_width
		_screen.anchor_right = center + half_width
	_screen.clip_contents = true
	_screen.alignment = BoxContainer.ALIGNMENT_CENTER
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desk.add_child(_screen)
	if params.get("can_put_down", false):
		backdrop.self_modulate = Color(0.77, 0.79, 0.82)
		desk.scale = Vector2(1.27, 1.27)
		var center := Vector2((_screen.anchor_left + _screen.anchor_right) * 0.5, 0.5)
		desk.pivot_offset = desk.size * center
		desk.resized.connect(func(): desk.pivot_offset = desk.size * center)
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_photo)
	_position.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_position.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_position)
	if params.get("can_put_down", false):
		var actions := HBoxContainer.new()
		add_child(actions)
		actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		actions.offset_top = -70
		actions.offset_bottom = -18
		actions.alignment = BoxContainer.ALIGNMENT_CENTER
		_next = Button.new()
		_next.custom_minimum_size = Vector2(180, 44)
		actions.add_child(_next)
		_next.pressed.connect(_page.bind(1))
		var stop := Button.new()
		actions.add_child(stop)
		stop.custom_minimum_size = Vector2(180, 44)
		stop.text = PHONE.line("put_down")
		stop.pressed.connect(auto_complete)
		_next.call_deferred("grab_focus")
	else:
		call_deferred("grab_focus")
	_refresh()


func _refresh() -> void:
	_photo.texture = load(params.images[_index])
	if is_instance_valid(_next):
		_next.text = PHONE.line("last_post" if _index == params.images.size() - 1 else "next_post")
	if params.get("delete", false):
		_position.text = "●".repeat(clampi(int(_hold * 5.0), 0, 5)) + "○".repeat(5 - clampi(int(_hold * 5.0), 0, 5))
	else:
		_position.text = "%d / %d" % [_index + 1, params.images.size()]
		if is_instance_valid(_next):
			_position.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_position.text = PHONE.line("post%d" % (_index + 1)) + "\n" + _position.text


func _process(delta: float) -> void:
	if not _holding or _done:
		return
	_hold = minf(_hold + delta / float(params.get("seconds", 1.0)), 1.0)
	_photo.pivot_offset = _photo.size * 0.5
	_photo.rotation = 0.045 * sin(_hold * 40.0)
	_position.text = "●".repeat(int(_hold * 5.0)) + "○".repeat(5 - int(_hold * 5.0))
	if _hold >= 1.0:
		_photo.hide()
		auto_complete()


func _page(step: int) -> void:
	if _index + step >= params.images.size():
		auto_complete()
	else:
		_index = maxi(0, _index + step)
		_refresh()


func _press(pressed: bool) -> void:
	if params.get("delete", false):
		_holding = pressed
		if not pressed:
			_hold = 0.0
			_photo.rotation = 0.0
			_refresh()
	elif pressed:
		_page(1)


func _input(event: InputEvent) -> void:
	if not _done and params.get("can_put_down", false) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		auto_complete()

func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action("ui_accept") and not event.is_echo():
		_press(event.is_pressed())
	elif event.is_action_pressed("ui_right") and not params.get("delete", false):
		_page(1)
	elif event.is_action_pressed("ui_left") and not params.get("delete", false):
		_page(-1)
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed and not params.get("delete", false):
			_page(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif _holding and (event is InputEventScreenDrag or event is InputEventMouseMotion):
		if not _screen.get_rect().has_point(event.position):
			_press(false)
	elif event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:
			_start = event.position
			_pointer_down = true
			if params.get("delete", false):
				_holding = _screen.get_rect().has_point(event.position)
		elif _pointer_down:
			_pointer_down = false
			if params.get("delete", false):
				_press(false)
			else:
				_page(-1 if event.position.x - _start.x > 40.0 else 1)
	else:
		return
	accept_event()


func auto_complete() -> void:
	if _done:
		return
	_done = true
	completed.emit(null)
