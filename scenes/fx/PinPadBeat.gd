extends Control
## Hands-on beat: a bank counter PIN pad (ORDER-843 I1).
##
## Every input reaches the same keys: pad (D-pad/stick moves, South presses,
## East deletes), mouse/touch (click a key), keyboard (digits, Backspace, Enter).
## Any four digits are accepted; the act of entering them is the beat. The
## story never stops here: StoryMode._on_advance() completes the beat at once,
## which keeps automated flows and the "simplify interactions" path moving.
##
## Art: drawn with the shared paper/ink UI material until Codex delivers the
## counter close-up; then only `backdrop_path` changes.

signal completed(pin: String)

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

var _entered := ""
var _done := false
var _dots: Array[Label] = []
var _status: Label = null
var _keys: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var veil := ColorRect.new()
	veil.color = Color(0.0, 0.0, 0.0, 0.55)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	if not backdrop_path.is_empty() and ResourceLoader.exists(backdrop_path):
		var art := TextureRect.new()
		art.texture = load(backdrop_path)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
	_build_pad()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	_focus_key("1")


func _build_pad() -> void:
	var panel := PanelContainer.new()
	panel.name = "PinPad"
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.10, 0.12, 0.97)
	box.set_corner_radius_all(2)
	box.content_margin_left = 28
	box.content_margin_right = 28
	box.content_margin_top = 24
	box.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", box)
	panel.custom_minimum_size = Vector2(340, 0)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -170
	panel.offset_right = 170
	panel.offset_top = -250
	panel.offset_bottom = 250
	add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	_status = Label.new()
	_status.text = prompt_text if not prompt_text.is_empty() \
		else LocaleManager.ui("비밀번호 4자리", "Enter 4-digit PIN")
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 18)
	_status.add_theme_color_override("font_color", Color(UIStyle.UI_INK_FOCUS))
	column.add_child(_status)

	var dots_row := HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 18)
	column.add_child(dots_row)
	for i in DIGITS:
		var dot := Label.new()
		dot.text = "○"
		dot.add_theme_font_size_override("font_size", 26)
		dot.add_theme_color_override("font_color", Color(UIStyle.UI_INK_FOCUS))
		dots_row.add_child(dot)
		_dots.append(dot)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for row in KEY_ROWS:
		for key in row:
			var button := Button.new()
			button.name = "Key_" + str(key)
			button.custom_minimum_size = Vector2(88, 64)
			button.text = _key_label(str(key))
			button.add_theme_font_size_override("font_size", 24 if str(key).is_valid_int() else 16)
			button.focus_entered.connect(AudioManager.play_paper_focus)
			button.mouse_entered.connect(button.grab_focus)
			button.pressed.connect(_press.bind(str(key)))
			grid.add_child(button)
			_keys[str(key)] = button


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


func _press(key: String) -> void:
	if _done:
		return
	if key == "del":
		if not _entered.is_empty():
			_entered = _entered.substr(0, _entered.length() - 1)
			AudioManager.play("ink_close", -10.0)
		_refresh_dots()
		return
	if key == "ok":
		if _entered.length() < DIGITS:
			AudioManager._pulse_gamepad(0.2, 0.0, 0.08)
			_status.text = LocaleManager.ui("네 자리를 눌러 주세요", "Enter all four digits")
			return
		_attempts += 1
		if not expected_pin.is_empty() and _entered != expected_pin and _attempts < MAX_ATTEMPTS:
			AudioManager.play("phone_notification", -8.0)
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
	AudioManager.play("keyboard_short", -9.0)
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
	AudioManager.play("ink_decision", -6.0)
	AudioManager._pulse_gamepad(0.4, 0.5, 0.14)
	for key in _keys:
		(_keys[key] as Button).disabled = true
	if instant:
		completed.emit(_entered)
		return
	var tween := create_tween()
	if mode == "send":
		_status.text = LocaleManager.ui("전송됨", "Sent")
		AudioManager.play("phone_notification", -9.0)
		tween.tween_interval(1.4)
	else:
		_status.text = LocaleManager.ui("처리 중", "Processing")
		tween.tween_interval(0.7)
		tween.tween_callback(func():
			AudioManager.play("queue_chime", -8.0)
			_status.text = LocaleManager.ui("이체 완료", "Transfer complete") + "\n" \
				+ LocaleManager.ui("잔액", "Balance") + "  " + LocaleManager.format_money(balance_after))
		tween.tween_interval(1.8)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): completed.emit(_entered))
