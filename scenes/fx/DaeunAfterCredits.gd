extends CanvasLayer
## A short, self-contained film. No current-day cast, choices or scene visits
## are replayed when someone opens the photograph on a different run.
const LIFE := preload("res://systems/LifeDecisions.gd")
const PRINTS := preload("res://systems/LifePrints.gd")
const FRAME := Vector2(1280, 800)
const END := 33.5
const LINES := [
	[1.35, 5.55, "walkThen"],
	[6.35, 9.80, "walkBread"],
	[10.40, 13.85, "walkSugar"],
	[14.35, 16.95, "walkClock"],
	[17.55, 20.90, "walkTime"],
	[22.10, 25.70, "walkTogether"],
]
const CUES := [
	[2.95, "bus_arrival", -6.0],
	[6.05, "paper_handle", -10.0],
	[10.8, "cloth_shift", -7.0],
	[26.1, "footsteps_hall", -9.0],
	[28.7, "door_latch", -7.0],
]
var _stage := Control.new()
var _subtitle := Label.new()
var _controls := HBoxContainer.new()
var _resume := Label.new()
var _skip := Label.new()
var _shots: Array[Texture2D] = []
var _light := GradientTexture2D.new()
var _shade := GradientTexture2D.new()
var _rain: AudioStreamPlayer
var _theme: AudioStreamPlayer
var _home: AudioStreamPlayer
var _foley: AudioStreamPlayer
var _return_to: Callable
var _time := 0.0
var _next_cue := 0
var _gain := 1.0
var _music := 0.0
var _paused := false
var _leaving := false
var _still := false


static func play(host: Node, then: Callable) -> void:
	if host.has_node("DaeunAfterCredits"): return
	var film := new()
	film.name = "DaeunAfterCredits"
	film._return_to = then
	host.add_child(film)


func _ready() -> void:
	layer = 110
	_still = bool(SaveManager.get_setting("reduce_motion", false))
	_music = BGMPlayer.volume
	# Always show the actual year-five art, even in the title-screen album.
	for path in [ImageRegistry.get_background("sinchon_bus_stop_distant_bus_night"),
			ImageRegistry.DAEUN_WALK_HOME, ImageRegistry.get_background("sinchon_bus_stop_after_rain_night"),
			ImageRegistry.get_background("daeun_newlywed_home"), ImageRegistry.DAEUN_SLEEVE]:
		_shots.append(ImageRegistry.load_texture(path, GameState.RUN_TURN_LIMIT))
	_light.gradient = Gradient.new()
	_light.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	_light.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	_light.fill = GradientTexture2D.FILL_RADIAL
	_light.fill_from = Vector2(0.5, 0.5)
	_light.fill_to = Vector2(1, 0.5)
	_shade.gradient = Gradient.new()
	_shade.gradient.colors = PackedColorArray([Color(0.01, 0.01, 0.02, 0), Color(0.01, 0.01, 0.02, 0.0)])
	_shade.gradient.add_point(0.67, Color(0.01, 0.01, 0.02, 0.54))
	_shade.fill_to = Vector2.DOWN
	add_child(_stage)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.draw.connect(_paint)
	_style(_subtitle, 30)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stage.add_child(_subtitle)
	_stage.add_child(_controls)
	UIStyle.override_constant(_controls, "separation", 20)
	for item in [_resume, _skip]:
		_style(item, 19)
		item.custom_minimum_size = Vector2(208, 54)
		_controls.add_child(item)
	_stage.resized.connect(_layout)
	_layout()
	_rain = _bed(BGMPlayer.AMBIENCE_TRACKS.rain)
	_home = _bed(BGMPlayer.AMBIENCE_TRACKS.family_home)
	_theme = _bed(BGMPlayer.TRACKS.daeun)
	_foley = _bed("")
	get_window().focus_exited.connect(_pause_on_blur)
	_display()


func _style(label: Label, points: int) -> void:
	UIStyle.apply_font(label)
	UIStyle.beat_text(label, points, Color("#fff4df"))
	UIStyle.override_constant(label, "shadow_offset_y", 2)
	UIStyle.override_color(label, "font_shadow_color", Color(0, 0, 0, 0.95))
	UIStyle.override_constant(label, "outline_size", 5)
	UIStyle.override_color(label, "font_outline_color", Color(0.025, 0.02, 0.03, 0.75))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _layout() -> void:
	var frame := _frame()
	_subtitle.position = frame.position + frame.size * Vector2(0.08, 0.785)
	_subtitle.size = frame.size * Vector2(0.84, 0.16)
	_controls.position = frame.position + Vector2(frame.size.x - 480, 26)


func _frame() -> Rect2:
	var size := FRAME * minf(_stage.size.x / FRAME.x, _stage.size.y / FRAME.y)
	return Rect2((_stage.size - size) * 0.5, size)


func _bed(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	if path != "": player.stream = load(path)
	return player


func _mix(player: AudioStreamPlayer, start: float, end: float, level: float, fade: float) -> void:
	if _time < start or _time >= end or level <= 0.0 or not player.stream:
		if player.playing: player.stop()
		return
	var amount := smoothstep(start, start + fade, _time) * (1.0 - smoothstep(end - fade, end, _time))
	player.volume_linear = level * amount * _gain
	if not player.playing: player.play()


func _sound() -> void:
	# The score and menu transport keep their places. Only their mix changes.
	var duck := smoothstep(0.0, 1.4, _time) * (1.0 - smoothstep(32.4, END, _time))
	var gain := _music * (1.0 - duck * _gain)
	if not is_equal_approx(BGMPlayer.volume, gain): BGMPlayer.apply_volume(gain)
	var room := AudioManager.master_volume if AudioManager.sfx_enabled else 0.0
	_mix(_rain, 0.0, 28.7, room * 0.47, 1.4)
	_mix(_theme, 11.4, 30.8, _music * 0.76, 2.2)
	_mix(_home, 28.3, 33.2, room * 0.36, 0.9)
	while _next_cue < CUES.size() and _time >= CUES[_next_cue][0]:
		var cue: Array = CUES[_next_cue]
		_next_cue += 1
		if not _leaving: AudioManager.play_on(_foley, cue[1], cue[2])


func _process(delta: float) -> void:
	if _paused: return
	if _leaving:
		_gain = maxf(0.0, _gain - delta * 3.5)
		if _foley.playing: _foley.volume_linear *= _gain
	else:
		_time += delta
	if _time >= END or _gain <= 0:
		set_process(false)
		_finish.call_deferred()
		return
	_sound()
	_display()


func _finish() -> void:
	var then := _return_to
	get_parent().remove_child(self)
	queue_free()
	if then.is_valid(): then.call()


func _exit_tree() -> void:
	BGMPlayer.apply_volume(_music)


func _pause_on_blur() -> void:
	if not _leaving: _set_paused(true)


func _set_paused(value: bool) -> void:
	_paused = value
	for player in [_rain, _theme, _home, _foley]:
		player.stream_paused = value
	_display()


func _input(event: InputEvent) -> void:
	# Keep trigger releases in sync without paging the modal behind the film.
	ControllerHints.track_input_source(event)
	ControllerHints.major_direction(event)
	get_viewport().set_input_as_handled()
	if _leaving or _time < 0.35 and not _paused: return
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	var cancel := event.is_action_pressed("ui_cancel")
	if _paused and (cancel or (tap and _skip.get_global_rect().has_point(event.position))):
		_leaving = true
		_set_paused(false)
	elif tap or cancel or event.is_action_pressed("ui_accept"):
		_set_paused(not _paused)
	elif _paused:
		_display()


func _display() -> void:
	_controls.visible = _paused or (_time < 2.85 and not _leaving)
	_skip.visible = _paused
	if _controls.visible:
		_resume.text = "%s   %s" % [ControllerHints.south(), LIFE.line("walkResume" if _paused else "walkPause")]
		_skip.text = "%s   %s" % [ControllerHints.east(), LIFE.line("walkSkip")]
		_controls.modulate.a = 1.0 if _paused else 0.8 * (1.0 - smoothstep(2.2, 2.85, _time))
	_subtitle.visible = false
	for line in LINES:
		if _time < line[0] or _time >= line[1]: continue
		_subtitle.text = LIFE.line(line[2])
		_subtitle.visible = true
		var fade := minf(_time - line[0], line[1] - _time)
		_subtitle.modulate.a = smoothstep(0.0, 0.28, fade) * _gain
		break
	_stage.queue_redraw()


func _paint() -> void:
	var frame := _frame()
	_stage.draw_rect(Rect2(Vector2.ZERO, _stage.size), Color.BLACK)
	var scale := frame.size / FRAME
	_stage.draw_set_transform(frame.position, 0.0, scale)
	var full := Rect2(Vector2.ZERO, FRAME)
	var t := _time
	var a := smoothstep(0.2, 1.55, t) * (1.0 - smoothstep(31.0, 33.05, t))
	var meet := smoothstep(5.45, 6.42, t)
	var leave := smoothstep(25.25, 26.75, t)
	var home := smoothstep(28.65, 29.55, t)
	var sleeve := smoothstep(9.87, 10.28, t) * (1.0 - smoothstep(13.91, 14.32, t))
	if meet < 1.0: _shot(0, 1.0)
	if meet > 0.0 and leave < 1.0: _shot(1, meet)
	if sleeve > 0.0: _shot(4, sleeve)
	if leave > 0.0 and home < 1.0: _shot(2, leave)
	if home > 0.0:
		_shot(3, home)
		# The entry light comes on above the two pairs of shoes.
		var light := smoothstep(29.4, 29.95, t)
		_stage.draw_rect(full, Color(0.02, 0.025, 0.065, 0.46 * home * (1.0 - light)))
		if not _still: _glow(Vector2(972, 496), Vector2(385, 218), 0.13 * light)
	if not _still:
		if meet < 1.0:
			_weather(1.0 - meet, false)
			# Headlights and their reflection bloom before the cut.
			var arrival := smoothstep(2.4, 5.65, t) * (1.0 - meet)
			_glow(Vector2(450, 333), Vector2(132, 64) * (1.0 + 2.7 * arrival), 0.54 * arrival)
			_glow(Vector2(467, 449), Vector2(62, 298), 0.28 * arrival)
		if leave > 0.0 and home < 1.0: _weather(leave * (1.0 - home), true)
		if meet > 0.0 and leave < 1.0:
			# Only the exterior glass catches the runoff. Keep both faces dry.
			var glass := meet * (1.0 - leave) * (1.0 - sleeve)
			for i in 16:
				var pos := Vector2(6 + (i * 47) % 64, fposmod(i * 127.7 + (t + sin(t + i)) * (18 + i * 2), 720))
				_stage.draw_line(pos, pos - Vector2(0.5, 26), Color(0.94, 0.83, 0.68, 0.09 * glass), 1.1, true)
				_stage.draw_circle(pos, 1.5, Color(1, 0.86, 0.7, 0.45 * glass))
			_glow(Vector2(589, 330), Vector2(130, 74), glass * (0.11 + 0.05 * sin(t * 1.4)))
		if sleeve > 0.0: _sugar(t)
	if _subtitle.visible:
		_stage.draw_texture_rect(_shade, Rect2(0, 501, 1280, 279), false, Color(1, 1, 1, _subtitle.modulate.a))
	_stage.draw_rect(full, Color(0, 0, 0, 1.0 - a * _gain))
	if _paused: _stage.draw_rect(Rect2(785, 18, 466, 70), Color(0.03, 0.03, 0.04, 0.88))
	_stage.draw_set_transform(Vector2.ZERO, 0.0)


func _shot(index: int, opacity: float) -> void:
	if _shots[index]:
		_stage.draw_texture_rect(_shots[index], Rect2(Vector2.ZERO, FRAME), false, Color(1, 1, 1, opacity))


func _glow(center: Vector2, size: Vector2, opacity: float) -> void:
	_stage.draw_texture_rect(_light, Rect2(center - size * 0.5, size), false, Color(1.0, 0.8, 0.54, opacity))


func _sugar(t: float) -> void:
	# A single small scatter below her fingertips, not a looping particle effect.
	for i in 31:
		var age := t - 10.68 - 0.012 * i
		if age < 0.0 or age > 1.1: continue
		var velocity := Vector2(-42 - (i * 31) % 97, -94 - (i * 17) % 86)
		var pos := Vector2(798 - i * 2, 372) + velocity * age + Vector2(0, 330 * age * age)
		_stage.draw_circle(pos, 0.7 + 0.3 * (i % 3), Color(1, 0.88, 0.72, (1.1 - age) * 0.81))


func _weather(strength: float, shelter: bool) -> void:
	# A deterministic sequence so the film cannot consume the campaign RNG.
	var edge := 790.0 if shelter else 136.0
	for i in 225:
		var depth := fposmod(i * 0.618, 1.0)
		var y := fposmod(i * 317.63 + _time * (440 + 510 * depth), 812.0)
		var x := edge + fposmod(171.19 * i - y * 0.08, 1280.0 - edge)
		var tail := Vector2(0.8, -9) * (0.5 + depth)
		_stage.draw_line(Vector2(x, y), Vector2(x, y) + tail, Color(0.85, 0.87, 0.91, strength * (0.055 + 0.13 * depth)), 0.9, true)
	for i in 28:
		var age := fposmod(_time * 1.36 + i * 0.351, 1.0)
		var x := edge + fposmod(i * 291.5, 1262.0 - edge)
		var y := 412.0 + fposmod(i * 169.35, 370.0)
		_stage.draw_set_transform(_frame().position + Vector2(x, y) * _frame().size / FRAME, 0, _frame().size / FRAME * Vector2(1, 0.22))
		_stage.draw_arc(Vector2.ZERO, 1.5 + 12.0 * age, 0, TAU, 14, Color(1, 0.89, 0.7, 0.32 * (1.0 - age) * strength), -1, false)
	_stage.draw_set_transform(_frame().position, 0.0, _frame().size / FRAME)
