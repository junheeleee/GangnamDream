extends RefCounted
## Stop a burst of prose clicks before Button receives button_down (including
## hold-to-confirm choices). A pause or aiming at another answer ends the burst.
const APPEAR_MSEC := 180
const PAUSE_MSEC := 450
const JITTER := 18.0
const CONFIRM_PAUSE_SECONDS := 0.20

var _opened := -1
var _last_press := -1
var _anchor := Vector2.ZERO
var _blocked_down := false
var _burst: SceneTreeTimer
var _blocked_confirm := false


func open(pointer: Vector2) -> void:
	_opened = Time.get_ticks_msec()
	_last_press = _opened
	_anchor = pointer
	_blocked_down = false
	_burst = null
	_blocked_confirm = false


# Only a live prose press can start this burst. A cold save already shows a
# decision, and moving focus to another answer is a deliberate action.
func arm_confirm(first: Control) -> void:
	if first == null or not first.has_meta("choice_index"):
		return
	# Use the same scene clock as the answer fade and held choices.
	_burst = first.get_tree().create_timer(CONFIRM_PAUSE_SECONDS)
	first.focus_exited.connect(_stop_burst, CONNECT_ONE_SHOT)


func _stop_burst() -> void:
	_burst = null


func _consumes_confirm(event: InputEvent) -> bool:
	if not event.is_pressed():
		var swallowed := _blocked_confirm
		_blocked_confirm = false
		return swallowed
	if event.is_echo():
		return _blocked_confirm or _burst != null
	_blocked_confirm = _burst != null and _burst.time_left > 0.0
	if _blocked_confirm:
		_burst.time_left = CONFIRM_PAUSE_SECONDS
	else:
		_burst = null
	return _blocked_confirm


func consumes(event: InputEvent, area: Rect2) -> bool:
	if event.is_action("ui_accept"):
		return _consumes_confirm(event)
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if not event.pressed:
		var swallowed := _blocked_down
		_blocked_down = false
		return swallowed
	_blocked_down = false
	if _opened < 0 or not area.has_point(event.position):
		return false
	var now := Time.get_ticks_msec()
	var repeated: bool = event.position.distance_to(_anchor) <= JITTER and now - _last_press < PAUSE_MSEC
	if now - _opened >= APPEAR_MSEC and not repeated and not event.double_click:
		_opened = -1
		return false
	_anchor = event.position
	_last_press = now
	_blocked_down = true
	return true
