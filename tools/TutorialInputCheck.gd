extends Node

var _underlying_pressed := false
var _completions := 0
var _parent: Control
var _underlying: Button

func _ready() -> void:
	_parent = Control.new()
	_parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_parent)

	_underlying = Button.new()
	_underlying.text = "Underlying action"
	_underlying.focus_mode = Control.FOCUS_ALL
	_underlying.pressed.connect(func(): _underlying_pressed = true)
	_parent.add_child(_underlying)
	_underlying.grab_focus()

	# The input that opened a tutorial can still be held when the overlay enters.
	# It must be released before the first slide accepts a fresh confirmation.
	_send_keyboard_accept_press()
	TutorialOverlay.force_show("main_game", _parent)
	await get_tree().process_frame
	await get_tree().process_frame
	var overlay := _find_overlay()
	if overlay == null:
		_fail("tutorial overlay did not open")
		return
	overlay.completed.connect(func(): _completions += 1)
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner == null or not overlay.is_ancestor_of(focus_owner):
		_fail("tutorial did not trap focus")
		return
	if int(overlay.get("_slide_idx")) != 0:
		_fail("held entry accept skipped the opening tutorial slide")
		return

	_send_keyboard_accept_press(true)
	await get_tree().process_frame
	await get_tree().process_frame
	if int(overlay.get("_slide_idx")) != 0:
		_fail("keyboard echo skipped the opening tutorial slide")
		return
	_send_keyboard_accept_release()
	await get_tree().process_frame
	await get_tree().process_frame
	if int(overlay.get("_slide_idx")) != 0:
		_fail("releasing the held entry accept advanced the tutorial")
		return

	_send_keyboard_accept()
	await get_tree().process_frame
	await get_tree().process_frame
	if _underlying_pressed:
		_fail("accept leaked to the underlying action")
		return
	if int(overlay.get("_slide_idx")) != 1:
		_fail("physical Enter did not advance exactly one tutorial slide")
		return

	_send_pad_accept_press()
	await get_tree().process_frame
	await get_tree().process_frame
	if int(overlay.get("_slide_idx")) != 2:
		_fail("pad South press did not advance exactly one tutorial slide")
		return
	_send_pad_accept_press()
	await get_tree().process_frame
	await get_tree().process_frame
	if int(overlay.get("_slide_idx")) != 2:
		_fail("held pad South skipped a tutorial slide")
		return
	_send_pad_accept_release()
	await get_tree().process_frame
	await get_tree().process_frame
	if int(overlay.get("_slide_idx")) != 2:
		_fail("releasing held pad South advanced the tutorial")
		return

	# The current guide has three slides. Check both dismissal paths in
	# separate visits so no input is sent through an already closed overlay.
	if (overlay.get("_slides") as Array).size() != 3:
		_fail("main tutorial no longer covers the three opening slides")
		return
	(overlay.get("_next_btn") as Button).pressed.emit()
	if not await _dismissed_once(1):
		return
	overlay = TutorialOverlay.force_show("main_game", _parent)
	overlay.completed.connect(func(): _completions += 1)
	for index in range(3):
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(overlay) or int(overlay.get("_slide_idx")) != index:
			_fail("tutorial skipped a slide on second visit")
			return
		if index == 0:
			(overlay.get("_next_btn") as Button).pressed.emit()
		else:
			_send_keyboard_accept()
	if not await _dismissed_once(2):
		return
	print("TUTORIAL_INPUT_CHECK_OK")
	get_tree().quit(0)

func _dismissed_once(expected: int) -> bool:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if _underlying_pressed or _find_overlay() != null or _completions != expected:
		_fail("tutorial did not dismiss exactly once or activated the underlying action")
		return false
	if get_viewport().gui_get_focus_owner() != _underlying:
		_fail("tutorial did not restore the previous focus")
		return false
	return true

func _find_overlay() -> TutorialOverlay:
	for child in _parent.get_children():
		if child is TutorialOverlay and not child.is_queued_for_deletion():
			return child as TutorialOverlay
	return null

func _send_keyboard_accept() -> void:
	_send_keyboard_accept_press()
	_send_keyboard_accept_release()

func _send_keyboard_accept_press(echo: bool = false) -> void:
	var press := InputEventKey.new()
	press.keycode = KEY_ENTER
	press.physical_keycode = KEY_ENTER
	press.pressed = true
	press.echo = echo
	Input.parse_input_event(press)

func _send_keyboard_accept_release() -> void:
	var release := InputEventKey.new()
	release.keycode = KEY_ENTER
	release.physical_keycode = KEY_ENTER
	release.pressed = false
	Input.parse_input_event(release)

func _send_pad_accept_press() -> void:
	# Headless CI has no physical joypad device, so feed the mapped South action.
	# Raw brand/button mapping is covered by InputMatrixCheck.
	var press := InputEventAction.new()
	press.action = "ui_accept"
	press.pressed = true
	Input.parse_input_event(press)

func _send_pad_accept_release() -> void:
	var release := InputEventAction.new()
	release.action = "ui_accept"
	release.pressed = false
	Input.parse_input_event(release)

func _fail(message: String) -> void:
	push_error("TUTORIAL_INPUT_CHECK_FAIL: %s" % message)
	get_tree().quit(1)
