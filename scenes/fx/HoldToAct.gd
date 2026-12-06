extends Control
## Shared confirm gesture for moving a prop continuously on a story surface.

var _done := false
var _held := false
var _dragging := false
var _hold_hint: Label
var _hint_key: String


func add_hold_hint(key: String) -> void:
	if bool(SaveManager.get_setting("simplify_hands_on", false)):
		return
	_hint_key = key
	_hold_hint = Label.new()
	_hold_hint.name = "HoldHint"
	_hold_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hold_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hold_hint.offset_top = -62
	_hold_hint.offset_bottom = -20
	UIStyle.beat_text(_hold_hint, 22, Color.WHITE)
	_hold_hint.add_theme_constant_override("outline_size", 5)
	_hold_hint.add_theme_color_override("font_outline_color", Color(0.07, 0.06, 0.05, 0.9))
	add_child(_hold_hint)
	ControllerHints.input_mode_changed.connect(_refresh_hold_hint)
	_refresh_hold_hint()


func _refresh_hold_hint(_mode := 0, _brand := 0) -> void:
	var strings: Dictionary = preload("res://locale/hands_on.json").data[_hint_key]
	_hold_hint.text = str(strings[LocaleManager.language]).format({"button": ControllerHints.south()})


func finish_hold() -> void:
	_done = true
	_held = false
	if is_instance_valid(_hold_hint):
		_hold_hint.hide()


func set_confirm_held(pressed: bool) -> void:
	_held = pressed and not _done


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held = false
		_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action("ui_accept"):
		if not event.is_echo():
			set_confirm_held(event.is_pressed())
		get_viewport().set_input_as_handled()
