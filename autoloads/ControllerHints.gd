extends Node
## ControllerHints — 연결된 패드 브랜드를 감지해 올바른 버튼 레이블을 반환한다.
## Face buttons follow south/east/west/north. An unknown layout shows physical positions.

enum Brand { GENERIC, XBOX, PLAYSTATION, NINTENDO }
enum InputMode { KEYBOARD_MOUSE, GAMEPAD }

signal input_mode_changed(mode: InputMode, brand: Brand)

var _brand: Brand = Brand.GENERIC
var _last_pad_device := -1
var _art_row := PICTURES.NEUTRAL
var _qa_art_row := -1
var _published_row := -1
var _published_brand: Brand = Brand.GENERIC
var _input_mode: InputMode = InputMode.KEYBOARD_MOUSE
var _qa_brand_override: int = -1
var _major_trigger_down: Dictionary = {}
var _major_last_event_id: int = 0
var _major_last_direction: int = 0
var _major_last_consumed: bool = true

# [south, east, west, north, r_shoulder, start, l_shoulder, l_trigger, r_trigger]
const PICTURES := preload("res://autoloads/PadPictures.gd")
const _KEYBOARD_ACTIONS: Dictionary = {
	"gd_tab_prev": KEY_Q,
	"gd_tab_next": KEY_E,
	"gd_major_prev": KEY_PAGEUP,
	"gd_major_next": KEY_PAGEDOWN,
	"gd_secondary": KEY_X,
	"gd_details": KEY_Y,
	"gd_menu": KEY_F10,
	"gd_next_month": KEY_N,
}
const MAJOR_TRIGGER_PRESS_THRESHOLD := 0.55
const MAJOR_TRIGGER_RELEASE_THRESHOLD := 0.35
const _MAJOR_TRIGGER_AXES: Dictionary = {
	"gd_major_prev": JOY_AXIS_TRIGGER_LEFT,
	"gd_major_next": JOY_AXIS_TRIGGER_RIGHT,
}

func _ready() -> void:
	# Free activities pause the week while their controls remain interactive.
	process_mode = PROCESS_MODE_ALWAYS
	_ensure_keyboard_actions()
	_ensure_pad_buttons()
	_ensure_major_trigger_actions()
	Input.joy_connection_changed.connect(_on_joy_changed)
	_detect()
	_input_mode = InputMode.GAMEPAD if not Input.get_connected_joypads().is_empty() else InputMode.KEYBOARD_MOUSE

# Table cursors and trading controls share one repeat timer per active surface.
const STICK_PRESS := 0.55
const STICK_RELEASE := 0.35
const STICK_REPEAT_DELAY := 0.38
const STICK_REPEAT_INTERVAL := 0.12
var _stick_owner: WeakRef
var _stick_device := -1
var _stick_axes := Vector2.ZERO
var _stick_action: StringName = &""
var _stick_wait := 0.0
var _stick_needs_neutral := false

# A modal can appear during a held direction. Keep the real axis values
# while it is open so dismissing it cannot resume a bet or order selection.
func suspend_table_stick(table: Control, motion: InputEventJoypadMotion = null) -> void:
	if motion != null:
		if motion.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			return
		if _stick_device != motion.device or not _stick_owner or _stick_owner.get_ref() != table:
			_reset_table_stick()
			_stick_owner = weakref(table)
			_stick_device = motion.device
		_stick_axes[motion.axis] = motion.axis_value
	if _stick_owner and _stick_owner.get_ref() == table:
		_stick_action = &""
		_stick_needs_neutral = maxf(absf(_stick_axes.x), absf(_stick_axes.y)) >= STICK_RELEASE


func route_table_stick(event: InputEvent, table: Control) -> void:
	if not table.is_visible_in_tree() or not event is InputEventJoypadMotion:
		return
	var motion := event as InputEventJoypadMotion
	if motion.axis != JOY_AXIS_LEFT_X and motion.axis != JOY_AXIS_LEFT_Y:
		return
	if not _stick_owner or _stick_owner.get_ref() != table or motion.device != _stick_device:
		_reset_table_stick()
		_stick_owner = weakref(table)
		_stick_device = motion.device
	_stick_axes[motion.axis] = motion.axis_value
	if _stick_needs_neutral:
		_stick_needs_neutral = maxf(absf(_stick_axes.x), absf(_stick_axes.y)) >= STICK_RELEASE
		table.get_viewport().set_input_as_handled()
		return
	var horizontal := absf(_stick_axes.x) >= absf(_stick_axes.y)
	# Around a diagonal keep the current axis until the other clearly dominates.
	if not _stick_action.is_empty() and absf(absf(_stick_axes.x) - absf(_stick_axes.y)) < 0.15:
		horizontal = _stick_action in [&"ui_left", &"ui_right"]
	var value := _stick_axes.x if horizontal else _stick_axes.y
	var direction: StringName = (&"ui_right" if value > 0 else &"ui_left") if horizontal else (&"ui_down" if value > 0 else &"ui_up")
	if absf(value) < STICK_RELEASE or (absf(value) < STICK_PRESS and direction != _stick_action):
		_stick_action = &""
	elif absf(value) >= STICK_PRESS and direction != _stick_action:
		track_input_source(event)
		_stick_action = direction
		_stick_wait = STICK_REPEAT_DELAY
		_send_table_step(table)
	table.get_viewport().set_input_as_handled()

func _send_table_step(table: Control) -> void:
	var step := InputEventAction.new()
	step.action = _stick_action
	step.device = _stick_device
	step.pressed = true
	table.get_viewport().push_input(step, true)
	var release := step.duplicate() as InputEventAction
	release.pressed = false
	table.get_viewport().push_input(release, true)

func _process(delta: float) -> void:
	if _stick_action.is_empty():
		return
	var table := _stick_owner.get_ref() as Control if _stick_owner else null
	if not is_instance_valid(table) or not table.is_visible_in_tree() or not table.can_process():
		_reset_table_stick()
		return
	_stick_wait -= delta
	if _stick_wait <= 0:
		_stick_wait = STICK_REPEAT_INTERVAL
		_send_table_step(table)

func _reset_table_stick() -> void:
	_stick_needs_neutral = false
	_stick_owner = null
	_stick_axes = Vector2.ZERO
	_stick_action = &""

func _on_joy_changed(device: int, connected: bool) -> void:
	if not connected and device == _stick_device:
		_reset_table_stick()
	if connected:
		# Seed from the physical state instead of assuming both triggers are held.
		# A held reconnect remains suppressed until release, while a neutral
		# reconnect keeps the first intentional press available.
		_seed_major_trigger_connection_state(
			device,
			Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT),
			Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT))
	else:
		for direction in [-1, 1]:
			_major_trigger_down.erase("%d:%d" % [device, direction])
	_detect()
	if connected:
		_set_input_mode(InputMode.GAMEPAD)
	elif Input.get_connected_joypads().is_empty():
		_set_input_mode(InputMode.KEYBOARD_MOUSE)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		_set_input_mode(_input_mode)

func _seed_major_trigger_connection_state(
		device: int, left_value: float, right_value: float) -> void:
	_major_trigger_down["%d:-1" % device] = \
		left_value > MAJOR_TRIGGER_RELEASE_THRESHOLD
	_major_trigger_down["%d:1" % device] = \
		right_value > MAJOR_TRIGGER_RELEASE_THRESHOLD

func _detect() -> void:
	var connected := Input.get_connected_joypads()
	if connected.is_empty():
		_last_pad_device = -1
		_brand = Brand.GENERIC
		_art_row = PICTURES.NEUTRAL
		return
	if not connected.has(_last_pad_device):
		_last_pad_device = connected[0]
	_read_device(_last_pad_device)


func _read_device(device: int) -> void:
	var model := identify(Input.get_joy_name(device), Input.get_joy_info(device))
	_brand = brand_from_device_name(model)
	_art_row = artwork_for(model, _brand)


# Steam Input and dongles can expose a different, virtual layout. Prefer the
# mapped device in that case. Use raw identity to refine an ambiguous name.
static func identify(mapped: String, info: Dictionary) -> String:
	var raw: String = str(info.get("raw_name",""))
	var brand := brand_from_device_name(mapped)
	if brand == Brand.XBOX and artwork_for(raw, Brand.XBOX) == PICTURES.DECK:
		return raw
	if brand == Brand.GENERIC and brand_from_device_name(raw) != Brand.GENERIC:
		return raw
	if brand in [Brand.GENERIC, Brand.PLAYSTATION] and int(info.get("vendor_id",0)) == 0x054c:
		if int(info.get("product_id",0)) in [0x0ce6,0x0df2]: return "DualSense"
		return mapped + " Sony " + raw
	if brand == Brand.GENERIC and int(info.get("vendor_id",0)) == 0x057e: return "Nintendo"
	if brand == Brand.PLAYSTATION: return mapped + " " + raw
	return mapped


static func artwork_for(model: String, brand: Brand) -> int:
	if brand == Brand.GENERIC: return PICTURES.NEUTRAL
	var n := model.to_lower()
	if brand == Brand.PLAYSTATION and ("dualsense" in n or "ps5" in n or "playstation 5" in n):
		return PICTURES.DUALSENSE
	if brand == Brand.XBOX and ("steam deck" in n or "steamdeck" in n):
		return PICTURES.DECK
	return maxi(0, int(brand) - 1)


static func brand_from_device_name(device_name: String) -> Brand:
	var name := device_name.to_lower().strip_edges()
	if "playstation" in name or "dualshock" in name or "dualsense" in name or "sony" in name \
			or "ps3" in name or "ps4" in name or "ps5" in name:
		return Brand.PLAYSTATION
	# Match controller names, never the host PC. External controllers on a
	# handheld keep their own layout. Detached single halves are ambiguous.
	if "legion go" in name and ("left" in name or "right" in name): return Brand.GENERIC
	if "rog ally" in name or "legion go" in name or "msi claw" in name: return Brand.XBOX
	if "xbox" in name or "x-box" in name or "xinput" in name or "x-input" in name \
			or "steam deck" in name or "steamdeck" in name:
		return Brand.XBOX
	if "nintendo" in name or "switch" in name or name == "pro controller" or "joycon" in name or "joy-con" in name:
		return Brand.NINTENDO
	return Brand.GENERIC

func is_pad_active() -> bool:
	if _qa_brand_override >= 0:
		return true
	return _input_mode == InputMode.GAMEPAD

func input_mode_name() -> String:
	return "gamepad" if is_pad_active() else "keyboard_mouse"

func force_brand_for_qa(brand: Brand, model := "") -> void:
	_qa_art_row = artwork_for(model, brand)
	_qa_brand_override = int(brand)
	_set_input_mode(InputMode.GAMEPAD)

func clear_qa_override() -> void:
	_qa_brand_override = -1
	_qa_art_row = -1
	_detect()
	_set_input_mode(
		InputMode.GAMEPAD if not Input.get_connected_joypads().is_empty() else InputMode.KEYBOARD_MOUSE)

func _active_brand() -> Brand:
	match _qa_brand_override:
		int(Brand.XBOX): return Brand.XBOX
		int(Brand.PLAYSTATION): return Brand.PLAYSTATION
		int(Brand.NINTENDO): return Brand.NINTENDO
		int(Brand.GENERIC): return Brand.GENERIC
	return _brand

func _ensure_keyboard_actions() -> void:
	for action_name in _KEYBOARD_ACTIONS:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var physical_key := int(_KEYBOARD_ACTIONS[action_name])
		var has_key := false
		for mapped_event in InputMap.action_get_events(action_name):
			if mapped_event is InputEventKey:
				var mapped_key := mapped_event as InputEventKey
				if int(mapped_key.physical_keycode) == physical_key \
						or int(mapped_key.keycode) == physical_key:
					has_key = true
					break
		if not has_key:
			var key_event := InputEventKey.new()
			key_event.physical_keycode = physical_key
			InputMap.action_add_event(action_name, key_event)

func _ensure_pad_buttons() -> void:
	# Earlier input presets used the Back/Guide buttons for tabs and RB for
	# advancing time. Replace only those old bindings, keeping keyboard inputs.
	var defaults := {
		"ui_cancel": [JOY_BUTTON_B, -1],
		"gd_tab_prev": [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_BACK],
		"gd_tab_next": [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_GUIDE],
		"gd_next_month": [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_RIGHT_SHOULDER],
	}
	for action: String in defaults:
		var expected: JoyButton = defaults[action][0]
		var legacy: int = defaults[action][1]
		var mapped := false
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton and event.device == -1:
				if event.button_index == legacy:
					InputMap.action_erase_event(action, event)
				elif event.button_index == expected:
					mapped = true
		if not mapped:
			var binding := InputEventJoypadButton.new()
			binding.device = -1
			binding.button_index = expected
			InputMap.action_add_event(action, binding)

func _ensure_major_trigger_actions() -> void:
	for action_name in _MAJOR_TRIGGER_AXES:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name, MAJOR_TRIGGER_PRESS_THRESHOLD)
		InputMap.action_set_deadzone(action_name, MAJOR_TRIGGER_PRESS_THRESHOLD)
		var expected_axis := int(_MAJOR_TRIGGER_AXES[action_name])
		var has_axis := false
		for mapped_event in InputMap.action_get_events(action_name):
			if mapped_event is InputEventJoypadMotion \
					and int((mapped_event as InputEventJoypadMotion).axis) == expected_axis \
					and (mapped_event as InputEventJoypadMotion).axis_value > 0.0:
				has_axis = true
				break
		if not has_axis:
			var motion := InputEventJoypadMotion.new()
			motion.device = -1
			motion.axis = expected_axis as JoyAxis
			motion.axis_value = 1.0
			InputMap.action_add_event(action_name, motion)

func secondary_pressed(event: InputEvent) -> bool:
	return event.is_action_pressed("gd_secondary") \
			or _joy_button_pressed(event, JOY_BUTTON_X)

func details_pressed(event: InputEvent) -> bool:
	return event.is_action_pressed("gd_details") \
			or _joy_button_pressed(event, JOY_BUTTON_Y)

func _joy_button_pressed(event: InputEvent, button_index: int) -> bool:
	if not (event is InputEventJoypadButton):
		return false
	var joy := event as InputEventJoypadButton
	return joy.pressed and int(joy.button_index) == button_index

## L2/R2 또는 PageUp/PageDown의 한 번짜리 큰 단위 입력.
## analog trigger는 0.55에서 눌리고 0.35 아래로 놓인 뒤에만 다시 반응한다.
func major_direction(event: InputEvent) -> int:
	_process_major_event(event)
	if _major_last_direction == 0 or _major_last_consumed:
		return 0
	_major_last_consumed = true
	return _major_last_direction

func _process_major_event(event: InputEvent) -> void:
	var event_id := int(event.get_instance_id())
	if event_id == _major_last_event_id:
		return
	_major_last_event_id = event_id
	_major_last_direction = 0
	_major_last_consumed = false
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var direction := 0
		if motion.axis == JOY_AXIS_TRIGGER_LEFT:
			direction = -1
		elif motion.axis == JOY_AXIS_TRIGGER_RIGHT:
			direction = 1
		if direction == 0:
			return
		var gate_key := "%d:%d" % [motion.device, direction]
		var down := bool(_major_trigger_down.get(gate_key, false))
		if motion.axis_value <= MAJOR_TRIGGER_RELEASE_THRESHOLD:
			_major_trigger_down[gate_key] = false
		elif motion.axis_value >= MAJOR_TRIGGER_PRESS_THRESHOLD and not down:
			_major_trigger_down[gate_key] = true
			_major_last_direction = direction
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if event.is_action_pressed("gd_major_prev"):
			_major_last_direction = -1
		elif event.is_action_pressed("gd_major_next"):
			_major_last_direction = 1
		return
	if event is InputEventJoypadButton:
		var joy := event as InputEventJoypadButton
		for action_data in [["gd_major_prev", -1], ["gd_major_next", 1]]:
			var action_name := str(action_data[0])
			var direction := int(action_data[1])
			if not event.is_action(action_name):
				continue
			var gate_key := "%d:%d" % [joy.device, direction]
			if not joy.pressed:
				_major_trigger_down[gate_key] = false
			elif not bool(_major_trigger_down.get(gate_key, false)):
				_major_trigger_down[gate_key] = true
				_major_last_direction = direction
			return

func reset_major_input_state() -> void:
	_major_trigger_down.clear()
	_major_last_event_id = 0
	_major_last_direction = 0
	_major_last_consumed = true

func _active_labels() -> Array:
	return PICTURES.LABELS[_qa_art_row if _qa_art_row >= 0 else _art_row]

func keycap(key: String) -> String:
	return PICTURES.picture("Key" + key)


func click() -> String:
	return PICTURES.picture("MouseLeft")


func wheel() -> String:
	return PICTURES.picture("MouseWheel")


func _button(index: int) -> String:
	if not is_pad_active(): return keycap(PICTURES.DESKTOP[index])
	return PICTURES.picture(_active_labels()[index])

func directions(axis := "D-pad") -> String:
	return PICTURES.picture(axis) if is_pad_active() else keycap(axis)


## 확인 버튼 (South): A / ✕ / B
# Both keys are bound to ui_accept. Keep the shorter glyph on narrow
# controls and advertise the alternative on onboarding and dialogue.
func confirm_keys() -> String:
	return south() if is_pad_active() else south() + " " + keycap("Space")

func south()     -> String: return _button(0)
## 취소 버튼 (East): B / ○ / A
func east()      -> String: return _button(1)
## 보조 버튼 (West): X / □ / Y
func west()      -> String: return _button(2)
## 상세/규칙 버튼 (North): Y / △ / X
func north()     -> String: return _button(3)
## 오른쪽 어깨 (RB/R1/R)
func shoulder_r()-> String: return _button(4)
## 스타트/옵션/+ 버튼
func start_btn() -> String: return _button(5)
## 왼쪽 어깨 (LB/L1/L)
func shoulder_l()-> String: return _button(6)
## 왼쪽 트리거 (LT/L2/ZL)
func trigger_l() -> String: return _button(7)
## 오른쪽 트리거 (RT/R2/ZR)
func trigger_r() -> String: return _button(8)
## 오른쪽 스틱 클릭 (R3 — 모든 패드 동일)
func r3()        -> String: return _button(9)

func advance_inputs() -> String:
	return south() if is_pad_active() else confirm_keys() + " " + click()


# The public demo owns these translations. Resolve the control names in its
# short template before the caller inserts any story or action text.
func desktop_caption(template: String) -> String:
	var out := template.trim_prefix("▼").strip_edges().replace("Enter", confirm_keys())
	for word in ["클릭", "click", "クリック", "点击", "點擊"]:
		if word in out: return out.replace(word, click())
	return out


func phone_caption(template: String) -> String:
	var keys := "" if is_pad_active() else keycap("P") + "/"
	return template.replace("P / ",keys).replace("P/",keys)


func navigation_hint(include_back: bool = false) -> String:
	var hint := directions() + "    %s %s" % [advance_inputs(), LocaleManager.ui("선택", "Select")]
	if include_back:
		hint += "    %s %s" % [east(), LocaleManager.ui("뒤로", "Back")]
	return hint

## 현재 브랜드 이름 (UI 디버그용)
func brand_name() -> String:
	match _active_brand():
		Brand.XBOX:        return "Xbox"
		Brand.PLAYSTATION: return "PlayStation"
		Brand.NINTENDO:    return "Nintendo"
	return "Generic"

## 패드 조작 시 마우스 커서 자동 숨김 / 마우스 이동 시 다시 표시
func _input(event: InputEvent) -> void:
	if not _stick_action.is_empty() and event.is_pressed() and (event is InputEventJoypadButton or event is InputEventKey or event is InputEventMouseButton):
		_stick_needs_neutral = true
		_stick_action = &""
	_process_major_event(event)
	track_input_source(event)

func track_input_source(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.pressed) or \
			(event is InputEventJoypadMotion and absf(event.axis_value) >= 0.5):
		if event.device != _last_pad_device and Input.get_connected_joypads().has(event.device):
			_last_pad_device = event.device
			_read_device(event.device)
		_set_input_mode(InputMode.GAMEPAD)
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	elif (event is InputEventMouseButton and event.pressed) or \
			(event is InputEventMouseMotion and event.relative.length_squared() > 4.0):
		_set_input_mode(InputMode.KEYBOARD_MOUSE)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif event is InputEventKey and event.pressed and not event.echo:
		_set_input_mode(InputMode.KEYBOARD_MOUSE)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _set_input_mode(mode: InputMode) -> void:
	var brand := _active_brand()
	var art := _qa_art_row if _qa_art_row >= 0 else _art_row
	if _input_mode == mode and _published_brand == brand and _published_row == art:
		return
	_input_mode = mode
	_published_brand = brand
	_published_row = art
	input_mode_changed.emit(mode, brand)

# Betting panels are frequently replaced. Reformat just the live label on a
# hot swap and drop its subscription as soon as the panel leaves the tree.
func bind_table_hint(label: RichTextLabel, caption: Callable, visible_now: Callable) -> void:
	table_strip(label)
	var refresh := func(_mode, _brand):
		if not is_instance_valid(label) or not caption.is_valid() or not visible_now.is_valid():
			return
		label.visible = visible_now.call()
		if label.visible:
			label.text = caption.call()
	input_mode_changed.connect(refresh)
	label.tree_exiting.connect(input_mode_changed.disconnect.bind(refresh), CONNECT_ONE_SHOT)
	refresh.call(_input_mode, _active_brand())


# Only format control captions after localization. Keep
# amount brackets, inline RichText tags and ordinary story text intact.
var _caps := RegEx.create_from_string("\\[([\uE900-\uE97F](?:[/ ][\uE900-\uE97F−])*)\\]")

func legend(caption: String) -> String:
	var output := caption
	if not ("[" in output or "←" in output or "↑" in output or "↔" in output or "↕" in output or "D-" in output or "LB/RB" in output):
		return caption
	if "LB/RB" in output:
		output = output.replace("LB/RB", shoulder_l() + "/" + shoulder_r())
	for prompt in ["D-pad", "D-PAD", "←   ↑   ↓   →", "← ↑ ↓ →", "↔ ↕"]:
		output = output.replace(prompt, directions())
	for prompt in ["←→","← →","←  →","←   →","↔"]:
		output = output.replace(prompt, directions("horizontal"))
	for prompt in ["↑↓","↑ ↓","↕"]:
		output = output.replace(prompt, directions("vertical"))
	return _caps.sub(output, "$1", true) if "[" in output else output


# Consistent contrast over felt, timber, slot lights and race footage.
func table_strip(label: RichTextLabel) -> void:
	const Palette := preload("res://assets/branding/GangnamPalette.gd")
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.override_color(label, "default_color", Palette.PAPER.lightened(0.7))
	UIStyle.override_stylebox(label, "normal", UIStyle.beat_surface(Color(Palette.INK,0.9), Vector4(5,2,5,2)))
