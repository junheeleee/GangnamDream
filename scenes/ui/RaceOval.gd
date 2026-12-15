extends RefCounted
## A compressed Seoul course, measured along the common rail. The camera
## projects every runner onto the same distance scale, including the bends.
const HR := preload("res://systems/HorseRace.gd")
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const Read := preload("res://scenes/ui/StatusReadout.gd")
const INK := Brand.INK
const PAPER := Brand.PAPER
const GOLD := Brand.GOLD
const STRAIGHT := 450.0
const RUN_IN := 400.0
var reduce_motion := false
var lap: float
var arc_length: float
var mid: Vector2
var half: float
var radius: float
var band: float
var canvas: Control
var font: Font
var view: Rect2
var turf: Color
var sand: Color
static var _silhouette: ImageTexture


# Coat and silk follow the roster. Saddle numbers follow the current gate.
static func coat(horse: Dictionary, fallback: int) -> Color:
	var id := int(horse.get("rid", fallback))
	var chestnut := Read.LOSS.lerp(GOLD, 0.38)
	var bay := GOLD.lerp(INK, 0.26)
	var shade := float(id / 4) * 0.16
	match id % 4:
		0: return INK.lerp(Read.COOL, 0.03 + shade * 0.61)
		1: return INK.lerp(chestnut, 0.28 + shade)
		2: return PAPER.darkened(0.07 + shade)
		_: return INK.lerp(bay, 0.26 + shade)


# The bundled strip is black with alpha. Cache its coverage as a tintable
# sprite once so all eight frames share the overhead coat, including replays.
static func draw_horse(surface: Control, atlas: Texture2D, dst: Rect2, src: Rect2, colour: Color) -> void:
	if not _silhouette:
		var mask := atlas.get_image()
		if mask.is_compressed():
			mask.decompress()
		mask.convert(Image.FORMAT_LA8)
		var pixels := mask.get_data()
		for pixel in range(0, pixels.size(), 2):
			pixels[pixel] = 255
		var white := Image.create_from_data(mask.get_width(), mask.get_height(), false, Image.FORMAT_LA8, pixels)
		_silhouette = ImageTexture.create_from_image(white)
	surface.draw_texture_rect_region(atlas, dst.grow(1.25), src)
	surface.draw_texture_rect_region(_silhouette, dst, src, colour)


static func inner(distance: int) -> bool:
	return distance in [1600, 1800]


# Starts vary by distance; an early crossing for a long race is not a finish.
func configure(rect: Rect2, distance: int) -> void:
	lap = 1600.0 if inner(distance) else 1800.0
	arc_length = lap * 0.5 - STRAIGHT
	view = rect
	mid = rect.get_center()
	var r := arc_length / PI
	var unit := minf((rect.size.x - 68.0) / (STRAIGHT + 2.0 * r), (rect.size.y - 68.0) / (2.0 * r))
	band = minf(rect.size.y * 0.116, rect.size.x * 0.078)
	radius = minf(r * unit, rect.size.y * 0.5 - band - 26.0)
	half = rect.size.x * 0.5 - radius - band - 36.0


func point(remaining: float, offset := 0.0) -> Vector2:
	var at := fposmod(RUN_IN - remaining, lap)
	var r := radius + offset
	if at < STRAIGHT:
		return mid + Vector2(lerpf(-half, half, at / STRAIGHT), r)
	at -= STRAIGHT
	if at < arc_length:
		return mid + Vector2(half, 0) + Vector2(sin(PI * at / arc_length), cos(PI * at / arc_length)) * r
	at -= arc_length
	if at < STRAIGHT:
		return mid + Vector2(lerpf(half, -half, at / STRAIGHT), -r)
	var angle := (at - STRAIGHT) * PI / arc_length
	return mid + Vector2(-half, 0) - Vector2(sin(angle), cos(angle)) * r


func _ring(offset: float, color: Color, thickness: float) -> void:
	var points := PackedVector2Array()
	for i in 161:
		points.append(point(lap * i / 160.0, offset))
	canvas.draw_polyline(points, color, thickness, true)


func _label(at: Vector2, value: String, ink: Color, px: int) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	canvas.draw_string(font, (at - Vector2(width * 0.5, -px * 0.34)).round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)


static func track_sand(track: int) -> Color:
	return [Color("#b28458"), Color("#a47c59"), Color("#856c57")][track]


static func track_turf() -> Color:
	return INK.lerp(Read.GAIN, 0.22)


func _base(track: int) -> void:
	sand = track_sand(track)
	turf = track_turf()
	canvas.draw_rect(view, Color(INK, 0.80))
	canvas.draw_rect(view, Color(PAPER, 0.18), false, 1)
	for side in [-1, 1]:
		canvas.draw_circle(mid + Vector2(half * side, 0), radius, turf)
	canvas.draw_rect(Rect2(mid - Vector2(half, radius), Vector2(half, radius) * 2), turf)
	var lawn := radius - band
	for stripe in 11:
		var x := mid.x + (stripe - 5) * (half * 0.2)
		canvas.draw_line(Vector2(x, mid.y - lawn), Vector2(x, mid.y + lawn), Color(PAPER, 0.035), half * 0.1)
	_ring(band + 8, Color(INK, 0.85), 16)
	_ring(-band - 13, Color(PAPER, 0.22), 1.0)
	_ring(0, sand, band * 2.0)
	for i in 12:
		_ring((i - 5.5) * (band / 6), Color(INK, 0.055 + 0.026 * (i % 3)), band / 8)
	for edge in [-1, 1]:
		var rail: float = band * edge
		_ring(rail - edge * 3.0, Color(INK, 0.29), 6.0)
		_ring(rail, PAPER.darkened(0.19), 2.5)
		for i in 84:
			var m := i * lap / 84.0
			canvas.draw_line(point(m, rail), point(m, rail + edge * 5), PAPER, 1.6, true)
	for m in range(200, int(lap), 200):
		canvas.draw_line(point(m, band + 1), point(m, band + 9), GOLD, 4.0, true)
		var loc := point(m, band + 20)
		var safe := Vector2(22, 10)
		_label(loc.clamp(view.position + safe, view.end - safe), str(m), PAPER, 15)
	# One finish stripe at the end of the home straight.
	var cell := band * 2 / 20.0
	var pos := point(0, -band)
	for row in 20:
		for col in 2:
			canvas.draw_rect(Rect2(pos + Vector2((col - 1) * cell, row * cell), Vector2.ONE * (cell + 0.2)), PAPER if (row + col) % 2 else INK)
	canvas.draw_line(point(0, -band - 7), point(0, band + 8), GOLD, 2.0, true)


# Tiny overhead horses. Two pairs of legs gather under the barrel and
# extend at different phases. Silks and markings identify each gate throughout the race.
func _runner(at: Vector2, heading: float, stride: float, silk: Color, coat: Color, marker: Color, scale: float, rid: int) -> void:
	canvas.draw_set_transform(at, heading, Vector2.ONE * scale)
	var nose := 14.0 + sin(stride) * 0.9
	if marker.a > 0.0:
		canvas.draw_line(Vector2(-14, 0), Vector2(-37, 0), Color(marker, 0.48), 7.5, true)
		canvas.draw_line(Vector2(-14, 0), Vector2(-30, 0), marker, 2, true)
	canvas.draw_line(Vector2(-10, 2), Vector2(11, 2), Color(INK, 0.50), 10, true)
	canvas.draw_line(Vector2(-9, 0), Vector2(-20, cos(stride) * 1.6), INK, 2.7, true)
	for i in [-1, 1]:
		var ends := 4.0 + 5.0 * sin(stride + i * 0.8)
		canvas.draw_line(Vector2(-6, 3 * i), Vector2(-8 - ends, 5 * i), coat, 2.4, true)
		canvas.draw_line(Vector2(5, 3 * i), Vector2(7 + ends, 5 * i), coat, 2.1, true)
	canvas.draw_line(Vector2(-8, 0), Vector2(6, 0), coat, 9.5, true)
	canvas.draw_circle(Vector2(-7, 0), 5.4, coat, true, -1, true)
	canvas.draw_line(Vector2(5, 0), Vector2(nose, 0), coat, 5.6, true)
	canvas.draw_line(Vector2(9, -1), Vector2(nose - 2, -1), INK, 2.0, true)
	canvas.draw_line(Vector2(nose - 1, -2.5), Vector2(nose - 1, 2.5), PAPER, 1.2)
	canvas.draw_rect(Rect2(-4, -5.5, 7, 11), silk)
	match rid % 3:
		0:
			canvas.draw_line(Vector2(-3, -5), Vector2(1, 5), INK, 1.6, true)
		1:
			canvas.draw_circle(Vector2(-1, 0), 2.2, INK, true, -1, true)
		2:
			for line in [-2, 2]:
				canvas.draw_line(Vector2(-4, line), Vector2(1, line), INK, 1.5)
	canvas.draw_circle(Vector2(3, 0), 4.3, INK, true, -1, true)
	canvas.draw_circle(Vector2(3, 0), 3.1, silk, true, -1, true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0)


# The running view shares the overhead clock. The rail is on the far
# side of the horse. Footfall relative to it shows the runner's line.
func _camera(owner: Control, order: Array, remaining: float, stage: String) -> void:
	var idx: int = owner._watch
	var horse: Dictionary = owner._race.horses[idx]
	var distance := float(owner._race.distance)
	var progress: float = owner._display_progress(horse, idx)
	var turn := HR.bend_line(horse, remaining)
	var silk: Color = owner._silk(idx)
	var wide := minf(half + 8.0, 204.0)
	var high := minf(radius - band - 20, 76.0)
	if high < 42 or wide < 126:
		_label(mid, "%d m" % ceili(remaining), PAPER, 23)
		return
	var panel := Rect2(mid - Vector2(wide, high), Vector2(wide, high) * 2)
	canvas.draw_rect(panel.grow(3), Color(INK, 0.65))
	var score := Vector2(mid.x - wide * 0.57, mid.y)
	var row := minf(32, high * 0.54)
	_label(score - Vector2(0, row), owner.day_text(stage), GOLD, 17)
	_label(score, "%d m" % ceili(remaining), PAPER, 25 if high < 60 else 32)
	var bar := Rect2(score.x - wide * 0.32, mid.y + row * 0.78, wide * 0.64, 3)
	canvas.draw_rect(bar, Color(PAPER, 0.23))
	bar.size.x *= 1.0 - remaining / distance
	canvas.draw_rect(bar, GOLD)
	if high > 61:
		_label(score + Vector2(0, row + 13), owner.day_text("inner" if inner(int(distance)) else "outer"), Read.COOL, 16)
	var side := Rect2(mid.x - wide * 0.14, panel.position.y, wide * 1.14, high * 2.0)
	var strip := Rect2(side.position, Vector2(side.size.x, 26))
	canvas.draw_rect(strip, INK)
	var label := "%s  %s   ·   %s" % [owner._bib(idx), owner._runner_names[idx], owner.Sheet.line("track_rank") % (order.find(idx) + 1)]
	owner._draw_runner_name(label, strip.position + Vector2(9, 19), strip.size.x - 14, silk, true)
	side.position.y += strip.size.y
	side.size.y -= strip.size.y
	canvas.draw_rect(side, turf.lerp(PAPER, 0.28))
	var ground := side
	ground.position.y += side.size.y * 0.48
	ground.size.y *= 0.52
	canvas.draw_rect(ground, sand.lerp(PAPER, 0.28))
	if int(owner._race.track_i) == 2:
		_rain(side, owner._race_t, owner._race.weather == "squall")
	for i in 5:
		var px := side.position.x + fposmod(i - (progress * distance * 0.021), 5.0) * side.size.x / 5.0
		canvas.draw_line(Vector2(px, side.position.y + 3), Vector2(px, ground.position.y + 2), Color(PAPER, 0.8), 2.5)
	for fraction in [0.12, 0.32]:
		var start := side.position + Vector2(0, side.size.y * fraction)
		canvas.draw_line(start, start + Vector2(side.size.x, 0), PAPER, 3.0)
	var size := minf(side.size.y * 0.96, side.size.x * 0.68)
	var foot := side.position + side.size * Vector2(0.62, 0.77 + turn * 0.16)
	var center := foot - Vector2(0, size * 0.282)
	_footprints(horse, side, foot, remaining, silk)
	canvas.draw_set_transform(foot, 0.0, Vector2(size * 0.35, size * 0.034))
	canvas.draw_circle(Vector2.ZERO, 1, Color(INK, 0.29))
	canvas.draw_set_transform(Vector2.ZERO, 0.0)
	_side_runner(owner, idx, center, size, progress * distance)
	canvas.draw_rect(Rect2(side.position, Vector2(3, side.size.y)), silk)


static func _stride(metres: float) -> int:
	return floori(metres * 0.16) % 8


func _rain(area: Rect2, clock: float, wind: bool) -> void:
	canvas.draw_rect(area, Color(Read.COOL, 0.15))
	if reduce_motion:
		return
	for i in 28:
		var drift := 124.0 if wind else 32.0
		var px := fposmod(i * 73.0 - clock * drift, area.size.x - 7.0)
		var py := fposmod(i * 41.0 + clock * (160.0 + (i % 3) * 16.0), area.size.y - 8.0)
		var drop := area.position + Vector2(px + 6.0, py)
		canvas.draw_line(drop, drop + Vector2(-5.5 if wind else -1.5, 7), Color(PAPER, 0.48), 1.2, true)


# Use only the distance already covered. One unit is the course's nominal
# pace in the compressed clock. No lookup of final rank or winning speed.
static func _pace(h: Dictionary, distance: float, t: float) -> float:
	if t <= 0.0:
		return 0.0
	var dt := minf(0.22, t)
	return (HR.progress(h, t) - HR.progress(h, t - dt)) * distance / (dt * 100.0)


func draw_watch(owner: Control, panel: Rect2) -> void:
	var idx: int = owner._watch
	var horse: Dictionary = owner._race.horses[idx]
	if not horse.has("splits"):
		return
	canvas = owner._track
	font = owner._font_bold
	var clock: float = owner._race_t
	var rival: int = HR.rival(horse, clock)
	var silk: Color = owner._silk(idx)
	canvas.draw_rect(panel, Color(INK, 0.96))
	canvas.draw_rect(Rect2(panel.position, Vector2(panel.size.x, 2)), silk)
	var origin := panel.position + Vector2(12, 25)
	var label := "%s  %s" % [owner._bib(idx), owner._runner_names[idx]]
	if rival >= 0:
		_draw_pair(owner, panel, idx, rival)
	else:
		owner._draw_runner_name(label, origin, panel.size.x * 0.49, silk, true)
		var distance := float(owner._race.distance)
		var t := minf(clock, float(horse._ftime))
		var change := _pace(horse, distance, t) - _pace(horse, distance, t - 0.50)
		var word := "cruising"
		if clock >= horse._ftime:
			word = "finish"
		elif t < 0.75:
			word = "launch"
		elif absf(change) >= 0.012:
			word = "gaining" if change > 0.0 else "easing"
		canvas.draw_string(font, origin, owner.day_text(word), HORIZONTAL_ALIGNMENT_RIGHT, panel.size.x - 24, 17, PAPER)
		var graph := Rect2(panel.position + Vector2(13, 36), Vector2(panel.size.x - 26, 42))
		_draw_speed(horse, t, distance, graph, silk)
		canvas.draw_string(font, origin + Vector2(0, 74), owner.day_text("pace_chart"), HORIZONTAL_ALIGNMENT_LEFT, graph.size.x, 15, Read.COOL)
	canvas = null


func _draw_speed(horse: Dictionary, t: float, distance: float, area: Rect2, silk: Color) -> void:
	canvas.draw_rect(area, Color(PAPER, 0.045))
	for n in [1, 2]:
		var tick := area.position + Vector2(area.size.x * n / 3.0, 0)
		canvas.draw_line(tick, tick + Vector2(0, area.size.y), Color(PAPER, 0.16))
	var ref := area.position + Vector2(0, area.size.y * 0.5)
	canvas.draw_dashed_line(ref, ref + Vector2(area.size.x, 0), Color(PAPER, 0.35), 1.0, 5)
	var trace := PackedVector2Array()
	for sample in 41:
		var dt := 3.0 * (1.0 - sample / 40.0)
		if t < dt:
			continue
		var speed := _pace(horse, distance, t - dt)
		var y := clampf(0.5 - (speed - 1.0) * 1.18, 0.04, 0.96)
		var sample_pos := area.position + area.size * Vector2(sample / 40.0, y)
		trace.append(sample_pos)
	if trace.size() > 1:
		var fill := trace.duplicate()
		fill.append(Vector2(trace[-1].x, area.end.y))
		fill.append(Vector2(trace[0].x, area.end.y))
		canvas.draw_colored_polygon(fill, Color(silk, 0.13))
		canvas.draw_polyline(trace, silk, 2.5, true)
	canvas.draw_circle(trace[-1], 3.8, PAPER, true, -1, true)


# Two lanes, same projection. Keep an actual tie level. Compress large
# gaps smoothly so neither runner leaves the close-up before it cuts back.
func _draw_pair(owner: Control, panel: Rect2, idx: int, other: int) -> void:
	var field: Array = owner._race.horses
	var distance := float(owner._race.distance)
	var a := float(owner._display_progress(field[idx], idx)) * distance
	var b := float(owner._display_progress(field[other], other)) * distance
	var gap := (a - b) * 0.5
	var caption: String = owner.day_text("close_race")
	if absf(gap) >= 0.6:
		caption = owner.day_text("edges_ahead") % owner._bib(idx if gap > 0 else other)
	_label(panel.get_center() - Vector2(0, 35), caption, PAPER, 16)
	var lane := Rect2(panel.position + Vector2(46, 33), panel.size - Vector2(58, 38))
	canvas.draw_rect(lane, sand.darkened(0.20))
	canvas.draw_dashed_line(Vector2(lane.position.x, lane.get_center().y), Vector2(lane.end.x, lane.get_center().y), Color(PAPER, 0.40), 1.0, 5)
	for gate in [idx, other]:
		var silk: Color = owner._silk(gate)
		var y := lane.get_center().y + (-17.0 if gate == idx else 17.0)
		var offset := tanh(gap / 5.0) * (lane.size.x * 0.5 - 28.0)
		var center := Vector2(lane.get_center().x + (offset if gate == idx else -offset), y)
		_label(Vector2(panel.position.x + 23, y), owner._bib(gate), silk, 17)
		_side_runner(owner, gate, center, 48.0, a if gate == idx else b)


# The camera and the duel are the same side view at different scales.
func _side_runner(owner: Control, idx: int, center: Vector2, size: float, metres: float) -> void:
	draw_side(owner.HORSE_TEX, owner._race.horses[idx], idx, owner._silk(idx), center, size, metres)


# The archive supplies the original saddle number with today's stable silks.
func draw_side(atlas: Texture2D, horse: Dictionary, idx: int, silk: Color, center: Vector2, size: float, metres: float) -> void:
	var frame := _stride(metres)
	var src := Rect2(frame * 128, 24, 128, 80)
	var dst := Rect2(center - Vector2(size * 0.50, size * 0.3125), Vector2(size, size * 0.625))
	draw_horse(canvas, atlas, dst, src, coat(horse, idx))
	_jockey(center, size / 128.0, frame, silk, idx, int(horse.get("rid", idx)))


# Last 450 m only. Larger remaining distances are in the past. This
# projection works at any playback speed and cannot reveal an upcoming turn.
func _footprints(horse: Dictionary, side: Rect2, foot: Vector2, metres: float, silk: Color) -> void:
	if metres >= RUN_IN + float(horse.get("arc_m", 0.0)):
		return
	var base := side.position.y + side.size.y * 0.77
	var start := side.position.x + 7.0
	canvas.draw_dashed_line(Vector2(start, base), Vector2(side.end.x - 3, base), Color(INK, 0.56), 1.5, 6.0)
	var trail := PackedVector2Array()
	for j in 31:
		var t := float(j) / 30.0
		var line: float = HR.bend_line(horse, metres + 450.0 * (1.0 - t))
		trail.append(Vector2(lerpf(start, foot.x, t), base + side.size.y * 0.16 * line))
	canvas.draw_polyline(trail, Color(INK, 0.86), 5.0, true)
	canvas.draw_polyline(trail, silk, 2.5, true)


func _jockey(at: Vector2, zoom: float, frame: int, silk: Color, gate: int, rid: int) -> void:
	var bob := cos(frame * PI * 0.25)
	canvas.draw_set_transform(at, 0, Vector2.ONE * zoom)
	var seat := Vector2(-11, -16 + bob * 1.7)
	var shoulder := Vector2(8, -27 + bob * 2.5)
	var head := shoulder + Vector2(7, -3)
	canvas.draw_rect(Rect2(-20, -13, 26, 19), INK)
	canvas.draw_rect(Rect2(-18, -11, 22, 15), silk)
	_label(Vector2(-10, -4), str(gate + 1), INK, 13)
	canvas.draw_line(seat, Vector2(7, -7), PAPER, 6, true)
	canvas.draw_line(Vector2(7, -8), Vector2(1, 4), INK, 5, true)
	canvas.draw_line(seat, shoulder, INK, 14, true)
	canvas.draw_line(seat, shoulder, silk, 10, true)
	if rid % 3 == 1:
		canvas.draw_circle(seat.lerp(shoulder, 0.5), 2.7, INK, true, -1, true)
	else:
		for t in ([0.5] if rid % 3 == 0 else [0.32, 0.68]):
			var stitch := seat.lerp(shoulder, t)
			canvas.draw_line(stitch - Vector2(2, 4), stitch + Vector2(2, 4), INK, 2, true)
	canvas.draw_line(shoulder, Vector2(17, -13), INK, 7, true)
	canvas.draw_line(shoulder, Vector2(17, -13), silk, 4, true)
	canvas.draw_circle(head, 6.5, INK, true, -1, true)
	canvas.draw_circle(head + Vector2(0, -1.5), 5.5, silk, true, -1, true)
	canvas.draw_line(head + Vector2(0, -2), head + Vector2(9, 1), INK, 2, true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0)


func draw(owner: Control, rect: Rect2, order: Array) -> void:
	canvas = owner._track
	font = owner._font_bold
	var race: Dictionary = owner._race
	var distance := int(race.distance)
	configure(rect, distance)
	_base(int(race.get("track_i", 1)))
	var horses: Array = race.horses
	# Name, distance, course stage and footprints all belong to the
	# watched horse, even if the leader has already crossed the line.
	var watched: int = owner._watch
	var remain := distance * (1.0 - float(owner._display_progress(horses[watched], watched)))
	var angle_at := fposmod(RUN_IN - remain, lap)
	var bend := (angle_at > STRAIGHT and angle_at < lap * 0.5) or angle_at > STRAIGHT + lap * 0.5
	var stage := "bend" if bend else "back"
	if remain <= RUN_IN:
		stage = "finish" if remain <= 0.0 else "home"
	elif distance - remain < 100.0:
		stage = "start"
	elif race.get("testing_bend", false) and remain <= RUN_IN + arc_length:
		stage = "wet_bend"
	_camera(owner, order, remain, stage)
	if owner._race_t < 0.8:
		canvas.draw_line(point(distance, -band), point(distance, band), Color(INK, 0.72), 4.0, true)
	var spots := PackedVector2Array()
	var angles := PackedFloat32Array()
	var strides := PackedFloat32Array()
	var reserved: Array[Rect2] = [Rect2(mid.x - half - 10, mid.y - radius + band + 16, 2 * half + 20, 2 * (radius - band - 16))]
	var scale := clampf(band * 2.0 / (14.0 * horses.size()), 0.78, 1.24)
	var numbers := {}
	for i in horses.size():
		var horse: Dictionary = horses[i]
		var progress: float = owner._display_progress(horse, i)
		var lane := band * ((2.0 * i + 1.0) / horses.size() - 1.0)
		var m := distance * (1.0 - progress)
		var movement: float = HR.bend_line(horse, m)
		lane += movement * band * 0.38 / horses.size()
		var at := point(m, lane)
		var heading := (point(m - 1, lane) - point(m + 1, lane)).angle()
		angles.append(heading)
		strides.append(progress * distance * 0.16 * TAU / 8.0)
		if i not in owner._picks:
			var number := at - Vector2.from_angle(heading) * scale * 19.0
			reserved.append(Rect2(number - Vector2.ONE * 9, Vector2.ONE * 18))
			numbers[i] = number
		spots.append(at)
	var markers := marker_positions(owner._picks, spots, reserved)
	for idx in markers:
		canvas.draw_line(spots[idx], markers[idx], INK, 4.0, true)
		canvas.draw_line(spots[idx], markers[idx], owner._ticket_color(idx), 2.0, true)
	# Route the ticket lines under the entire field. A line drawn over
	# a helmet can make it look as if the rider changed silks.
	for i in horses.size():
		var marker: Color = owner._ticket_color(i) if i in owner._picks else Color.TRANSPARENT
		var h: Dictionary = horses[i]
		_runner(spots[i], angles[i], strides[i], owner._silk(i), coat(h, i), marker, scale, int(h.get("rid", i)))
	# Paint every number above all the leader lines.
	for idx in numbers:
		canvas.draw_circle(numbers[idx], 8.0, INK, true, -1.0, true)
		_label(numbers[idx], str(idx + 1), owner._silk(idx), 14)
	for idx in markers:
		owner._draw_bib(markers[idx], idx)
	canvas = null


# Closed markers stay clear of one another, the infield and the field,
# including an exact three-way bunch at the break or the winning post.
func marker_positions(picks: Array, spots: PackedVector2Array, reserved: Array[Rect2]) -> Dictionary:
	var markers := {}
	var occupied := reserved.duplicate()
	for idx in picks:
		var at := spots[idx]
		var dir := (at - mid).normalized()
		for k in 80:
			var angle := (1.0 if k % 2 else -1.0) * ceilf((k % 16) / 2.0) * TAU / 16.0
			var candidate := at + dir.rotated(angle) * (48.0 + (k / 16) * 32.0)
			candidate = candidate.clamp(view.position + Vector2(26, 18), view.end - Vector2(26, 18))
			var box := Rect2(candidate - Vector2(25, 16), Vector2(50, 32))
			var free := true
			for area in occupied:
				if box.intersects(area):
					free = false
					break
			if not free:
				continue
			for spot in spots:
				if box.grow(11).has_point(spot):
					free = false
					break
			if free:
				markers[idx] = candidate
				occupied.append(box)
				break
	# The free rectangles work for every horse. Swap their owners if
	# this shortens the two leads, keeping labels in order in a bunch.
	# At most three picks, so at most six distinct assignments.
	if markers.size() > 1:
		var keys := markers.keys()
		for step in 6:
			var changed := false
			for i in keys.size():
				var a: int = keys[i]
				for j in range(i + 1, keys.size()):
					var b: int = keys[j]
					var cost := spots[a].distance_to(markers[a]) + spots[b].distance_to(markers[b])
					var swapped := spots[a].distance_to(markers[b]) + spots[b].distance_to(markers[a])
					if swapped + 0.001 < cost:
						var old: Vector2 = markers[a]
						markers[a] = markers[b]
						markers[b] = old
						changed = true
			if not changed:
				break
	return markers
