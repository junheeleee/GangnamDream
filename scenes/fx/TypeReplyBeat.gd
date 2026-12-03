extends Control
## Hands-on beat: type a chosen reply on the phone (ORDER-843 I7).
##
## The words are already decided by the choice; the hand still has to put them
## down. Any key, any pad face button, a click or a tap types the next few
## characters. Hold Send to post the finished line. Release to cancel.
## No on-screen keyboard is ever needed (Steam Deck). StoryMode._on_advance()
## finishes at once.

signal completed(text: String)

const CHARS_PER_PRESS := 2
const SEND_SECONDS := 0.85

var reply_text := ""
var header_text := ""

var _shown := 0
var _done := false
var _field: Label = null
var _send: Button = null
var _holding_send := false
var _send_elapsed := 0.0
var _send_ink := ColorRect.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_focus_neighbor(side, NodePath("."))
	var veil := ColorRect.new()
	veil.color = Color(0.0, 0.0, 0.0, 0.5)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	_build_phone()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	call_deferred("grab_focus")


func _build_phone() -> void:
	var phone := PanelContainer.new()
	phone.name = "PhoneReply"
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bool(get_meta("hands_on_backdrop", false)):
		phone.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var center := float(get_meta("phone_glass_center", 0.4975))
		var half_width := 0.101 if has_meta("phone_glass_center") else 0.1055
		phone.anchor_left = center - half_width
		phone.anchor_right = center + half_width
		phone.anchor_top = 0.205
		phone.anchor_bottom = 0.80
	else:
		UIStyle.beat_panel(phone, Color(0.09, 0.10, 0.12, 0.97), Vector4(22, 22, 22, 22))
		phone.anchor_left = 0.5
		phone.anchor_right = 0.5
		phone.anchor_top = 0.45
		phone.anchor_bottom = 0.45
		phone.offset_left = -230
		phone.offset_right = 230
		phone.offset_top = -150
		phone.offset_bottom = 150
	add_child(phone)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 16)
	phone.add_child(column)
	if not header_text.is_empty():
		var header := Label.new()
		header.text = header_text
		header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIStyle.beat_text(header, 14, Color(0.72, 0.71, 0.67, 1.0))
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(header)

	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.beat_panel(box, Color(0.16, 0.17, 0.2, 1.0), Vector4(14, 12, 14, 12))
	column.add_child(box)
	_field = Label.new()
	_field.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_field.custom_minimum_size = Vector2(0, 74)
	UIStyle.beat_text(_field, 18, Color(UIStyle.UI_INK_FOCUS))
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_field)

	_send = Button.new()
	_send.text = LocaleManager.ui("보내기", "Send")
	_send.disabled = true
	_send.size_flags_horizontal = Control.SIZE_SHRINK_END
	_send.custom_minimum_size = Vector2(120, 44)
	_send.button_down.connect(_begin_send)
	_send.button_up.connect(_cancel_send)
	_send_ink.color = Color(UIStyle.UI_INK_FOCUS)
	_send_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_send_ink.anchor_top = 1.0
	_send_ink.anchor_bottom = 1.0
	_send_ink.offset_top = -3.0
	_send.add_child(_send_ink)
	column.add_child(_send)
	_refresh()


func _refresh() -> void:
	_field.text = reply_text.substr(0, _shown) + ("" if _done else "▍")
	_send.disabled = _shown < reply_text.length() or _done


func _type_more() -> void:
	if _done or _shown >= reply_text.length():
		return
	_shown = mini(reply_text.length(), _shown + CHARS_PER_PRESS)
	AudioManager.play("keyboard_phone", -12.0)
	AudioManager._pulse_gamepad(0.05, 0.0, 0.03)
	_refresh()
	if _shown >= reply_text.length():
		_send.call_deferred("grab_focus")


func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_type_more()
		accept_event()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_type_more()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if _shown >= reply_text.length() and event.is_action("ui_accept") and not event.is_echo():
		if event.is_pressed():
			_begin_send()
		else:
			_cancel_send()
	elif (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed):
		_type_more()
	else:
		return
	get_viewport().set_input_as_handled()


func _begin_send() -> void:
	if not _done and _shown >= reply_text.length():
		_holding_send = true


func _cancel_send() -> void:
	_holding_send = false
	_send_elapsed = 0.0
	_send_ink.anchor_right = 0.0


func _process(delta: float) -> void:
	if not _holding_send or _done:
		return
	_send_elapsed += delta
	_send_ink.anchor_right = minf(1.0, _send_elapsed / SEND_SECONDS)
	if _send_elapsed >= SEND_SECONDS:
		_send_reply()


func auto_complete() -> void:
	if _done:
		return
	_shown = reply_text.length()
	_send_reply(true)


func _send_reply(instant: bool = false) -> void:
	if _done or _shown < reply_text.length():
		return
	_done = true
	_refresh()
	AudioManager.play("phone_notification", -9.0)
	AudioManager._pulse_gamepad(0.3, 0.2, 0.1)
	if instant:
		completed.emit(reply_text)
		return
	_send.text = LocaleManager.ui("전송됨", "Sent")
	var tween := create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): completed.emit(reply_text))
