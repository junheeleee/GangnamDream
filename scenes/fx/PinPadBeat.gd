extends Control
## Hands-on beat: a bank counter PIN pad (ORDER-843 I1).
##
## Every input reaches the same keys: pad (D-pad/stick moves, South presses,
## East deletes), mouse/touch (click a key), keyboard (digits, Backspace, Enter).
## Any four digits are accepted; the act of entering them is the beat. The
## story never stops here: StoryMode._on_advance() completes the beat at once,
## which keeps automated flows and the "simplify interactions" path moving.
##
## Input lives on the physical terminal or on the phone at the active story location.

signal completed(pin: String)

const BANK_ART := "res://assets/interaction/bank_keypad.jpg"
const LOCATIONS: JSON = preload("res://content/meta/hands_on_locations.json")
const BANK_CANVAS := Vector2(1280, 800)
const DIGITS := 4
const KEY_ROWS := [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["del", "0", "ok"]]

var balance_after := 0.0
var backdrop_path := ""
## Optional: the PIN this pad must receive (the player's own, entered at the
## bank). A wrong entry shows `wrong_reply`; the third attempt always passes.
var expected_pin := ""
var wrong_reply := ""
var prompt_text := ""
## "transfer" shows the bank result; "send" shows a sent message.
var mode := "transfer"
const MAX_ATTEMPTS := 3
var _attempts := 0

@onready var _key_audio := AudioStreamPlayer.new()
var _entered := ""
var _done := false
var _dots: Array[Label] = []
var _status: Label = null
var _keys: Dictionary = {}


func _ready() -> void:
	add_child(_key_audio)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var veil := ColorRect.new()
	veil.color = Color(0.0, 0.0, 0.0, 0.55)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var surface: Control = self
	if not backdrop_path.is_empty() and ResourceLoader.exists(backdrop_path):
		var art := TextureRect.new()
		art.texture = load(backdrop_path)
		if has_meta("hands_on_grade"):
			art.material = get_meta("hands_on_grade")
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		# Keep the physical controls registered to the painted face at every aspect ratio.
		surface = art
		art.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		art.size = BANK_CANVAS
		resized.connect(_fit_bank_canvas.bind(art))
		_fit_bank_canvas(art)
	_build_pad(surface)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	_focus_key("1")


func _fit_bank_canvas(art: TextureRect) -> void:
	var zoom := maxf(size.x / BANK_CANVAS.x, size.y / BANK_CANVAS.y)
	art.scale = Vector2.ONE * zoom
	art.position = (size - BANK_CANVAS * zoom) * 0.5


func _build_pad(surface: Control) -> void:
	var surface_id := backdrop_path.get_file().get_basename()
	var glass: Array = LOCATIONS.data.pin_glass_rects.get(surface_id, [])
	var registered := surface != self and glass.size() == 4
	var bank := registered and backdrop_path == BANK_ART
	var panel := PanelContainer.new()
	panel.name = "PinPad"
	if registered:
		# Both the glass and the keys inherit the same art-space cover transform.
		var center := CenterContainer.new()
		center.name = "PinGlass"
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.position = Vector2(glass[0], glass[1])
		center.size = Vector2(glass[2], glass[3])
		surface.add_child(center)
		center.add_child(panel)
		UIStyle.beat_panel(panel, Color.TRANSPARENT, Vector4.ZERO)
		panel.custom_minimum_size.x = 356.0 if bank else 269.0
	else:
		surface.add_child(panel)
		UIStyle.beat_panel(panel, Color(0.09, 0.10, 0.12, 0.97), Vector4(28, 24, 28, 24))
		panel.custom_minimum_size = Vector2(340, 0)
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.offset_left = -170
		panel.offset_right = 170
		panel.offset_top = -250
		panel.offset_bottom = 250

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1 if bank else 8)
	panel.add_child(column)

	_status = Label.new()
	_status.text = prompt_text if not prompt_text.is_empty() \
		else LocaleManager.ui("비밀번호 4자리", "Enter 4-digit PIN")
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.beat_text(_status, 18, Color(UIStyle.UI_INK_FOCUS))
	if registered:
		_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_status.custom_minimum_size.y = 24
		_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_status.add_theme_color_override("font_color", Color("#e1e5d5"))
	column.add_child(_status)

	var dots_row := HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 18)
	column.add_child(dots_row)
	for i in DIGITS:
		var dot := Label.new()
		dot.text = "○"
		UIStyle.beat_text(dot, 16 if bank else 22, Color(UIStyle.UI_INK_FOCUS))
		dots_row.add_child(dot)
		_dots.append(dot)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 3 if bank else 8)
	column.add_child(grid)
	for row in KEY_ROWS:
		for key in row:
			var button := Button.new()
			button.name = "Key_" + str(key)
			button.custom_minimum_size = Vector2(112, 51) if bank else Vector2(83, 55)
			if registered:
				_style_bank_key(button)
			button.text = _key_label(str(key))
			button.add_theme_font_size_override("font_size", 24 if str(key).is_valid_int() else 16)
			button.mouse_entered.connect(button.grab_focus)
			button.pressed.connect(_press.bind(str(key)))
			grid.add_child(button)
			_keys[str(key)] = button


func _style_bank_key(button: Button) -> void:
	var cap := UIStyle.beat_surface(Color("#555962"), Vector4(4, 2, 4, 3))
	cap.border_color = Color("#262932")
	cap.border_width_bottom = 4
	var down := cap.duplicate() as StyleBoxFlat
	down.bg_color = Color("#40454e")
	down.border_width_bottom = 1
	button.add_theme_stylebox_override("normal", cap)
	button.add_theme_stylebox_override("hover", cap)
	button.add_theme_stylebox_override("pressed", down)
	button.add_theme_stylebox_override("disabled", down)


func _key_label(key: String) -> String:
	match key:
		"del":
			return LocaleManager.ui("지움", "Delete")
		"ok":
			return LocaleManager.ui("확인", "OK")
	return key


func _focus_key(key: String) -> void:
	var button: Button = _keys.get(key)
	if is_instance_valid(button):
		button.call_deferred("grab_focus")


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		var code := key_event.keycode
		if code >= KEY_0 and code <= KEY_9:
			_press(str(code - KEY_0))
			get_viewport().set_input_as_handled()
			return
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			_press(str(code - KEY_KP_0))
			get_viewport().set_input_as_handled()
			return
		if code == KEY_BACKSPACE:
			_press("del")
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		_press("del")
		get_viewport().set_input_as_handled()


func _play_key(volume_db: float) -> void:
	# Physical terminal keys and phone taps have distinct recorded attacks.
	AudioManager.play_on(_key_audio, "keyboard_phone" if mode == "send" else "choice_made", volume_db)


func _press(key: String) -> void:
	if _done:
		return
	if key == "del":
		if not _entered.is_empty():
			_entered = _entered.substr(0, _entered.length() - 1)
			_play_key(-10.0)
		_refresh_dots()
		return
	if key == "ok":
		if _entered.length() < DIGITS:
			AudioManager._pulse_gamepad(0.2, 0.0, 0.08)
			_status.text = LocaleManager.ui("네 자리를 눌러 주세요", "Enter all four digits")
			return
		_attempts += 1
		if not expected_pin.is_empty() and _entered != expected_pin and _attempts < MAX_ATTEMPTS:
			AudioManager.play_on(_key_audio, "phone_notification", -8.0)
			AudioManager._pulse_gamepad(0.25, 0.1, 0.12)
			_status.text = wrong_reply
			_entered = ""
			_refresh_dots()
			_focus_key("1")
			return
		_finish()
		return
	if _entered.length() >= DIGITS:
		return
	_entered += key
	_play_key(-9.0)
	AudioManager._pulse_gamepad(0.08, 0.0, 0.04)
	_refresh_dots()
	if _entered.length() == DIGITS:
		_focus_key("ok")


func _refresh_dots() -> void:
	for i in _dots.size():
		_dots[i].text = "●" if i < _entered.length() else "○"


## Story advance (automation, auto-simplify) finishes with a plain PIN.
func auto_complete() -> void:
	if _done:
		return
	if not expected_pin.is_empty():
		_entered = expected_pin
	while _entered.length() < DIGITS:
		_entered += "0"
	_refresh_dots()
	_finish(true)


func _finish(instant: bool = false) -> void:
	_done = true
	if mode != "send":
		_play_key(-6.0)
	AudioManager._pulse_gamepad(0.4, 0.5, 0.14)
	for key in _keys:
		(_keys[key] as Button).disabled = true
	if instant:
		completed.emit(_entered)
		return
	var tween := create_tween()
	if mode == "send":
		_status.text = LocaleManager.ui("전송됨", "Sent")
		AudioManager.play_on(_key_audio, "phone_notification", -9.0)
		tween.tween_interval(1.4)
	else:
		_status.text = LocaleManager.ui("처리 중", "Processing")
		tween.tween_interval(0.7)
		tween.tween_callback(func():
			AudioManager.play_on(_key_audio, "queue_chime", -8.0)
			_status.text = LocaleManager.ui("이체 완료", "Transfer complete") + "\n" \
				+ LocaleManager.ui("잔액", "Balance") + "  " + LocaleManager.format_money(balance_after))
		tween.tween_interval(1.8)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): completed.emit(_entered))
