extends ColorRect
## The scene underneath owns no typing/input until this card has closed.
signal revealing
signal finished

var _animation: Tween
var _reduced_motion := false
var _closing := false


func present(line: Label, reduced_motion: bool) -> void:
	_reduced_motion = reduced_motion
	name = "PrologueTimeCard"
	color = Color.BLACK
	z_index = 1000
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_animation = create_tween()
	if reduced_motion:
		_animation.tween_interval(1.2)
	else:
		line.modulate.a = 0.0
		_animation.tween_interval(0.4)
		_animation.tween_property(line, "modulate:a", 1.0, 0.6)
		_animation.tween_interval(1.2)
		_animation.tween_property(line, "modulate:a", 0.0, 0.6)
	_animation.tween_callback(finish)


func finish() -> void:
	if _closing:
		return
	_closing = true
	if _animation:
		_animation.kill()
	get_child(0).hide()
	revealing.emit()
	if _reduced_motion:
		_close()
		return
	_animation = create_tween()
	_animation.tween_property(self, "color:a", 0.0, 0.45)
	_animation.tween_callback(_close)


func _close() -> void:
	hide()
	queue_free()
	finished.emit()
