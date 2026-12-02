extends Control
## Hands-on beat: carry an item to the register scanner (ORDER-843 I3).
##
## The item slides toward the scanner as the hand moves it: mouse/touch drag to
## the right, left stick or D-pad right, or hold South / Enter. Reaching the red
## line beeps and shows the price. StoryMode._on_advance() finishes at once.
##
## Art: a paper tag and a dark scanner drawn with the shared UI material until
## Codex delivers the counter close-up and the item cut-out (`item_path`).

signal completed(price: float)

const CARRY_SPEED := 0.55
const STICK_DEADZONE := 0.35

var item_label := ""
var price := 0.0
var item_path := ""

var _progress := 0.0
var _done := false
var _dragging := false
var _held := false
var _track: Control = null
var _item: Control = null
var _scanner: ColorRect = null
var _beam: ColorRect = null
var _price_label: Label = null
var _rustle_cooldown := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_focus_neighbor(side, NodePath("."))
	var veil := ColorRect.new()
	veil.color = Color(0.0, 0.0, 0.0, 0.45)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	_build_counter()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	call_deferred("grab_focus")


func _build_counter() -> void:
	_track = Control.new()
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var painted := bool(get_meta("hands_on_backdrop", false))
	_track.anchor_left = 0.83 if painted else 0.5
	_track.anchor_right = _track.anchor_left
	_track.anchor_top = 0.36 if painted else 0.45
	_track.anchor_bottom = _track.anchor_top
	_track.offset_left = -630 if painted else -360
	_track.offset_right = _track.offset_left + 720
	_track.offset_top = -90
	_track.offset_bottom = 90
	add_child(_track)

	_scanner = ColorRect.new()
	_scanner.color = Color.TRANSPARENT if painted else Color(0.07, 0.08, 0.09, 0.96)
	_scanner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scanner.position = Vector2(540, 10)
	_scanner.size = Vector2(180, 160)
	_track.add_child(_scanner)
	_beam = ColorRect.new()
	_beam.color = Color(0.85, 0.15, 0.12, 0.75)
	_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beam.position = Vector2(86, 12)
	_beam.size = Vector2(3, 136)
	if painted:
		_beam.position = Vector2(50, 74)
		_beam.size = Vector2(78, 2)
		_beam.rotation = deg_to_rad(17)
	_scanner.add_child(_beam)
	_price_label = Label.new()
	_price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_price_label.position = Vector2(0, 176)
	_price_label.size = Vector2(180, 30)
	_price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.beat_text(_price_label, 22, Color(UIStyle.UI_INK_FOCUS))
	_scanner.add_child(_price_label)

	if not item_path.is_empty() and ResourceLoader.exists(item_path):
		var art := TextureRect.new()
		art.texture = load(item_path)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.size = Vector2(150, 150)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_item = art
	else:
		var tag := PanelContainer.new()
		UIStyle.beat_panel(tag, Color(0.86, 0.83, 0.76, 0.95), Vector4(14, 18, 14, 18))
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_label := Label.new()
		name_label.text = item_label
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size = Vector2(120, 0)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UIStyle.beat_text(name_label, 18, Color(0.1, 0.12, 0.2, 1.0))
		tag.add_child(name_label)
		tag.size = Vector2(150, 150)
		_item = tag
	_track.add_child(_item)
	_layout_item()


func _travel() -> float:
	return _scanner.position.x + _scanner.size.x * 0.5 - 75.0


func _layout_item() -> void:
	if not is_instance_valid(_item):
		return
	_item.position = Vector2(_travel() * _progress, 15)
	_item.rotation = deg_to_rad(-4.0 * (1.0 - _progress))


func _process(delta: float) -> void:
	if _done:
		return
	var push := 0.0
	if _held:
		push = CARRY_SPEED
	var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if stick > STICK_DEADZONE:
		push = maxf(push, CARRY_SPEED * stick)
	if Input.is_action_pressed("ui_right"):
		push = maxf(push, CARRY_SPEED)
	if push > 0.0:
		_advance(push * delta)
	_rustle_cooldown = maxf(0.0, _rustle_cooldown - delta)
	_layout_item()


func _advance(amount: float) -> void:
	if _done or amount <= 0.0:
		return
	_progress = clampf(_progress + amount, 0.0, 1.0)
	if _rustle_cooldown <= 0.0:
		AudioManager.play("paper_handle", -14.0)
		_rustle_cooldown = 0.5
	if _progress >= 1.0:
		_finish()


func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var dx := (event as InputEventMouseMotion).relative.x
		if dx > 0.0:
			_advance(dx / maxf(1.0, _travel()))
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := (event as InputEventScreenDrag).relative.x
		if drag > 0.0:
			_advance(drag / maxf(1.0, _travel()))
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action("ui_accept"):
		_held = event.is_pressed()
		get_viewport().set_input_as_handled()


func auto_complete() -> void:
	if _done:
		return
	_progress = 1.0
	_layout_item()
	_finish(true)


func _finish(instant: bool = false) -> void:
	_done = true
	_held = false
	AudioManager.play("register_scan", -6.0)
	AudioManager._pulse_gamepad(0.3, 0.2, 0.08)
	_price_label.text = LocaleManager.format_money(price)
	if instant:
		completed.emit(price)
		return
	var flash := create_tween()
	flash.tween_property(_beam, "color:a", 1.0, 0.05)
	flash.tween_property(_beam, "color:a", 0.75, 0.25)
	var tween := create_tween()
	tween.tween_interval(1.3)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): completed.emit(price))
