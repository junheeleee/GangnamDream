extends RefCounted
## Stop a burst of prose clicks before Button receives button_down (including
## hold-to-confirm choices). A pause or aiming at another answer ends the burst.
const APPEAR_MSEC := 180
const PAUSE_MSEC := 450
const JITTER := 18.0

var _opened := -1
var _last_press := -1
var _anchor := Vector2.ZERO
var _blocked_down := false


func open(pointer: Vector2) -> void:
	_opened = Time.get_ticks_msec()
	_last_press = _opened
	_anchor = pointer
	_blocked_down = false


func consumes(event: InputEvent, area: Rect2) -> bool:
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
