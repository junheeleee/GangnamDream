extends Control
## Living-scene layer: light and air that belong to a background, not to an
## event. It is a child of StoryMode's background TextureRect, so it follows
## every camera push, drift and fade of that image. Positions are in the
## background texture's UV space and survive any window size.
##
## Prototype (Claude, 2026-12-01). Presets are keyed by background id, so a
## preset written once applies to every scene drawn on that room.

const PRESETS := {
	"goshiwon_room": {
		# Desk lamp bulb and its pool on the desk; the phone lies by the charger.
		"lamp": {"uv": Vector2(0.773, 0.628), "radius": 250.0,
			"color": Color("#f0d18a"), "alpha": 0.30},
		"pool": {"uv": Vector2(0.735, 0.835), "radius": 210.0,
			"color": Color("#f0d2a0"), "alpha": 0.16},
		"dust": {"uv": Vector2(0.755, 0.735), "extent": Vector2(70.0, 80.0)},
		# The phone lies below the dialogue panel; its light spills up onto the
		# charger and wall, which stay visible above the panel.
		"phone": {"uv": Vector2(0.79, 0.79), "radius": 190.0,
			"color": Color("#8fc7ff"), "alpha": 0.75},
	},
	"cafe": {
		"lamp": {"uv": Vector2(0.512, 0.16), "radius": 150.0,
			"color": Color("#f0d18a"), "alpha": 0.22},
		"rain": [{"uv": Vector2(0.735, 0.33), "extent": Vector2(300.0, 230.0), "amount": 70}],
	},
	"convenience_night": {
		"tubes": [
			{"uv": Vector2(0.086, 0.36), "radius": 170.0, "color": Color(0.86, 0.93, 1.0), "alpha": 0.16},
			{"uv": Vector2(0.25, 0.08), "radius": 140.0, "color": Color(0.86, 0.93, 1.0), "alpha": 0.14,
				"flicker": true},
		],
		"rain": [{"uv": Vector2(0.78, 0.38), "extent": Vector2(270.0, 270.0), "amount": 80}],
	},
	"realestate_office": {
		"tubes": [
			{"uv": Vector2(0.555, 0.03), "radius": 170.0, "color": Color(0.86, 0.93, 1.0), "alpha": 0.15,
				"flicker": true},
		],
		"rain": [{"uv": Vector2(0.76, 0.30), "extent": Vector2(240.0, 200.0), "amount": 60}],
	},
	"street_rainy": {
		"lamp": {"uv": Vector2(0.223, 0.318), "radius": 140.0,
			"color": Color("#f0d18a"), "alpha": 0.26},
		"rain": [{"uv": Vector2(0.5, 0.45), "extent": Vector2(660.0, 380.0), "amount": 240,
			"alpha": 0.36, "length": 38}],
	},
}

var _preset: Dictionary = {}
var _lamp: TextureRect = null
var _pool: TextureRect = null
var _phone: TextureRect = null
var _dust: CPUParticles2D = null
var _tubes: Array[TextureRect] = []
var _time := 0.0
var _phone_tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)


func configure(background_id: String) -> void:
	_clear()
	_preset = PRESETS.get(background_id, {})
	visible = not _preset.is_empty()
	if _preset.is_empty():
		return
	if _preset.has("lamp"):
		_lamp = _glow(_preset["lamp"])
	if _preset.has("pool"):
		_pool = _glow(_preset["pool"])
	if _preset.has("phone"):
		_phone = _glow(_preset["phone"])
		_phone.modulate.a = 0.0
	if _preset.has("dust"):
		_dust = _make_dust(_preset["dust"])
	for tube_spec in _preset.get("tubes", []):
		_tubes.append(_glow(tube_spec))
	for rain_spec in _preset.get("rain", []):
		_make_rain(rain_spec)
	_layout()
	call_deferred("_layout")


func has_preset() -> bool:
	return not _preset.is_empty()


## The phone on the desk lights up with each vibration of a paragraph cue.
func pulse_phone() -> void:
	if not is_instance_valid(_phone):
		return
	if _phone_tween:
		_phone_tween.kill()
	var peak: float = float((_preset["phone"] as Dictionary).get("alpha", 0.5))
	_phone_tween = create_tween()
	for i in 2:
		_phone_tween.tween_property(_phone, "modulate:a", peak, 0.08)
		_phone_tween.tween_property(_phone, "modulate:a", peak * 0.45, 0.45)
	_phone_tween.tween_property(_phone, "modulate:a", 0.0, 2.6)


func _process(delta: float) -> void:
	if _preset.is_empty():
		return
	_time += delta
	# The lamp breathes a little and catches the odd mains flicker.
	if is_instance_valid(_lamp):
		var base: float = float((_preset["lamp"] as Dictionary).get("alpha", 0.2))
		var breathe := 0.92 + 0.08 * sin(_time * 0.8)
		var flicker := 1.0 - 0.10 * maxf(0.0, sin(_time * 23.0) * sin(_time * 3.1) - 0.85) * 6.0
		_lamp.modulate.a = base * breathe * flicker
	# Fluorescent tubes hum steady; a tired one drops out now and then.
	for i in _tubes.size():
		var tube := _tubes[i]
		if not is_instance_valid(tube):
			continue
		var spec: Dictionary = tube.get_meta("presence_spec")
		var tube_base: float = float(spec.get("alpha", 0.15))
		var level := 0.96 + 0.04 * sin(_time * 50.0 + float(i))
		if bool(spec.get("flicker", false)):
			var phase := fmod(_time + float(i) * 2.3, 6.7)
			if phase > 6.25 and fmod(phase * 18.0, 1.0) < 0.55:
				level = 0.25
		tube.modulate.a = tube_base * level
	if is_instance_valid(_pool):
		var pool_base: float = float((_preset["pool"] as Dictionary).get("alpha", 0.1))
		_pool.modulate.a = pool_base * (0.94 + 0.06 * sin(_time * 0.8))


func _clear() -> void:
	for child in get_children():
		child.queue_free()
	_lamp = null
	_pool = null
	_phone = null
	_dust = null
	_tubes.clear()


func _glow(spec: Dictionary) -> TextureRect:
	var gradient := Gradient.new()
	var color: Color = spec.get("color", Color.WHITE)
	gradient.set_color(0, Color(color.r, color.g, color.b, 1.0))
	gradient.set_color(1, Color(color.r, color.g, color.b, 0.0))
	gradient.add_point(0.35, Color(color.r, color.g, color.b, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rect.material = additive
	rect.modulate.a = float(spec.get("alpha", 0.2))
	rect.set_meta("presence_spec", spec)
	add_child(rect)
	return rect


func _make_dust(spec: Dictionary) -> CPUParticles2D:
	var dust := CPUParticles2D.new()
	dust.amount = 22
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = spec.get("extent", Vector2(60, 60))
	dust.direction = Vector2(0.3, -1.0)
	dust.spread = 70.0
	dust.gravity = Vector2(0.0, -1.5)
	dust.initial_velocity_min = 1.5
	dust.initial_velocity_max = 5.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.86, 0.62, 0.0))
	ramp.add_point(0.25, Color(1.0, 0.86, 0.62, 0.42))
	ramp.add_point(0.75, Color(1.0, 0.86, 0.62, 0.30))
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.86, 0.62, 0.0))
	dust.color_ramp = ramp
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	dust.material = additive
	dust.set_meta("presence_spec", spec)
	add_child(dust)
	return dust


func _make_rain(spec: Dictionary) -> CPUParticles2D:
	# A thin falling streak, brighter at its head.
	var streak := Gradient.new()
	streak.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	streak.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
	var texture := GradientTexture2D.new()
	texture.gradient = streak
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 2
	texture.height = int(spec.get("length", 26))
	var rain := CPUParticles2D.new()
	rain.texture = texture
	rain.amount = int(spec.get("amount", 80))
	rain.lifetime = 0.42
	rain.preprocess = 0.5
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = spec.get("extent", Vector2(200, 200))
	rain.direction = Vector2(0.08, 1.0)
	rain.spread = 2.0
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 820.0
	rain.initial_velocity_max = 1100.0
	rain.particle_flag_align_y = true
	var fade := Gradient.new()
	fade.set_color(0, Color(0.85, 0.9, 1.0, 0.0))
	fade.add_point(0.2, Color(0.85, 0.9, 1.0, float(spec.get("alpha", 0.22))))
	fade.set_color(fade.get_point_count() - 1, Color(0.85, 0.9, 1.0, 0.0))
	rain.color_ramp = fade
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rain.material = additive
	rain.set_meta("presence_spec", spec)
	add_child(rain)
	return rain


## Map a UV of the parent's texture to local pixels under STRETCH_KEEP_ASPECT_COVERED.
func _uv_to_local(uv: Vector2) -> Vector2:
	var parent_rect := get_parent() as TextureRect
	var area := size
	if parent_rect == null or parent_rect.texture == null:
		return uv * area
	var tex_size := parent_rect.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return uv * area
	var cover := maxf(area.x / tex_size.x, area.y / tex_size.y)
	var drawn := tex_size * cover
	return (area - drawn) * 0.5 + uv * drawn


func _cover_scale() -> float:
	var parent_rect := get_parent() as TextureRect
	if parent_rect == null or parent_rect.texture == null:
		return 1.0
	var tex_size := parent_rect.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return 1.0
	return maxf(size.x / tex_size.x, size.y / tex_size.y)


func _layout() -> void:
	var cover := _cover_scale()
	for child in get_children():
		if not child.has_meta("presence_spec"):
			continue
		var spec: Dictionary = child.get_meta("presence_spec")
		var center: Vector2 = _uv_to_local(spec.get("uv", Vector2(0.5, 0.5)))
		if child is TextureRect:
			var radius: float = float(spec.get("radius", 120.0)) * cover
			(child as TextureRect).position = center - Vector2(radius, radius)
			(child as TextureRect).size = Vector2(radius, radius) * 2.0
		elif child is CPUParticles2D:
			(child as CPUParticles2D).position = center
			(child as CPUParticles2D).scale = Vector2(cover, cover)
