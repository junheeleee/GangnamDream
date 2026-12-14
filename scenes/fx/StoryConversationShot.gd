extends TextureRect
## Dialogue coverage is indexed by source paragraph. The room underneath
## continues to own travel, ambience and resume. Never unlock a gallery CG.
var current_id := ""
var _move: Tween
var _view := Vector3(0.5, 0.5, 1.0)
var _goal := Vector3.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_COVERED
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_reframe)
	hide()


func grade(base: ShaderMaterial, black: float, white: float) -> void:
	if not material:
		material = base.duplicate()
	var ink := material as ShaderMaterial
	ink.set_shader_parameter("use_authored_exposure", true)
	ink.set_shader_parameter("desaturation", 0.08 + 0.76 * black - 0.06 * white)
	ink.set_shader_parameter("brightness", 1.02 - 0.06 * black + 0.04 * white)
	ink.set_shader_parameter("mid_gamma", 0.98)
	ink.set_shader_parameter("grain_amount", 0.005 + 0.035 * black)
	ink.set_shader_parameter("ink_bleed", 0.012 + 0.12 * black)
	ink.set_shader_parameter("tint_amount", black * 0.07 + white * 0.035)
	ink.set_shader_parameter("tint_color", Color("#020303").lerp(Color("#f7fbff"), white))
	ink.set_shader_parameter("seed", base.get_shader_parameter("seed"))


func clear() -> void:
	if current_id.is_empty():
		return
	_stop()
	current_id = ""
	texture = null
	_goal = Vector3.ZERO
	hide()


func _stop() -> void:
	if _move and _move.is_valid():
		_move.kill()
	_move = null


func _reframe() -> void:
	pivot_offset = Vector2(_view.x, _view.y) * size
	scale = Vector2.ONE * _view.z


func _frame(view: Vector3) -> void:
	_view = view
	_reframe()


static func shot_id(section: Dictionary, source: int, room: String) -> String:
	var shots: Array = section.get("shots", [])
	if source < 0 or source >= shots.size() or room in section.get("inserts", []):
		return ""
	var cue: Variant = shots[source]
	return str(cue.get(room, "")) if cue is Dictionary else str(cue)


func present(section: Dictionary, source: int, room: String, speaker: String,
		turn: int, immediate: bool) -> bool:
	var id := shot_id(section, source, room)
	if id.is_empty():
		clear()
		return false
	var changed := current_id != id
	if changed:
		var path := ImageRegistry.get_cg(id)
		texture = ImageRegistry.load_texture(path, turn) if not path.is_empty() else null
		if texture == null:
			clear()
			return false
		current_id = id
		show()
	var view := Vector3(0.5, 0.65, 1.0)
	# A hard detail cut on the saucer, then return to the mother's face.
	# Never animate the large magnification across the table.
	if id == "cg_cast_teacup" and source == 1:
		view = Vector3(0.25, 1.0, 1.87)
	elif speaker in ["eun_mom", "yeon_mom", "father"]:
		view = Vector3(0.26, 0.42, 1.045)
	elif speaker in ["jiyeon", "daeun", "mother"]:
		view = Vector3(0.73, 0.46, 1.04)
	elif speaker == "player":
		view = Vector3(0.52, 0.54, 1.018)
	if view == _goal and not changed and not immediate:
		return true
	_goal = view
	_stop()
	if immediate or changed or absf(view.z - _view.z) > 0.1:
		_frame(view)
	else:
		_move = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_move.tween_method(_frame, _view, view, 0.36)
	return true
