extends Control
## Baselines and the worn corner are measured in the actual illustration's UVs.
## Draw the guide, ink and pen tip in the same page space at every window size.
var page: Dictionary
var writing_font: Font
var inscription: String
var year: int
var progress := 0.0
var _paragraph := TextParagraph.new()
var _width := 1.0
var _font_size := 24

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_typeset)
	_typeset()

func _point(p: Array) -> Vector2:
	return Vector2(p[0], p[1]) * size

func _typeset() -> void:
	if size.x < 1 or size.y < 1:
		return
	var safe_width := INF
	for rule: Array in page.baselines:
		safe_width = minf(safe_width, _point(rule[0]).distance_to(_point(rule[1])))
	_font_size = maxi(12, roundi(size.y / 800.0 * float(page.pen_size)))
	while true:
		_paragraph.clear()
		_paragraph.width = safe_width
		_paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		_paragraph.add_string(inscription, writing_font, _font_size, LocaleManager.language)
		if _paragraph.get_line_count() <= page.baselines.size() or _font_size <= 1:
			break
		_font_size -= 1
	_width = 0.0
	for i in _paragraph.get_line_count():
		_width += _paragraph.get_line_size(i).x
	_width = maxf(1.0, _width)
	queue_redraw()

func _row_transform(i: int) -> Transform2D:
	var rules: Array = page.baselines
	var rule: Array = rules[i]
	var origin := _point(rule[0])
	var along := (_point(rule[1]) - origin).normalized()
	var down := (_point(rules.back()[0]) - _point(rules.front()[0])).normalized()
	return Transform2D(along, down * float(page.foreshortening), origin)

func drag_fraction(delta: Vector2) -> float:
	var written := _width * progress
	for i in _paragraph.get_line_count():
		written -= _paragraph.get_line_size(i).x
		if written <= 0:
			return delta.dot(_row_transform(i).x) / _width
	return 0.0

func set_written(value: float) -> void:
	if progress != value:
		progress = value
		queue_redraw()

func _draw() -> void:
	if page.is_empty() or size.x < 1:
		return
	if year > 1:
		_draw_worn_corner()
	var ink := Color(0.085, 0.09, 0.105, 0.95)
	var remaining := _width * progress
	var server := TextServerManager.get_primary_interface()
	var tip_drawn := false
	for i in _paragraph.get_line_count():
		var rid := _paragraph.get_line_rid(i)
		var width := _paragraph.get_line_size(i).x
		draw_set_transform_matrix(_row_transform(i))
		server.shaped_text_draw(rid, get_canvas_item(), Vector2.ZERO, -1, -1, Color(0.13, 0.12, 0.11, 0.24))
		if remaining > 0:
			server.shaped_text_draw(rid, get_canvas_item(), Vector2.ZERO, -1, minf(width, remaining), ink)
		if not tip_drawn and remaining <= width and progress < 1.0:
			var tip := Vector2(maxf(0.0, remaining), 0)
			draw_line(tip, tip + Vector2(2.5, -4.0) * size.y / 800.0, ink, 1.35, true)
			tip_drawn = true
		remaining -= width

func _draw_worn_corner() -> void:
	# Wear follows the paper edges, so the tabletop and ruled writing stay clean.
	var corner := _point(page.corner)
	var along := _point(page.rim) - corner
	var up := _point(page.outer) - corner
	var wear := (year - 1) / 4.0
	draw_set_transform_matrix(Transform2D(along, up, corner))
	var wash := Color(0.23, 0.16, 0.09, 0.53 * wear)
	var clear := Color(wash.r, wash.g, wash.b, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(0.48, 0.38), Vector2(0, 1)]),
			PackedColorArray([wash, clear, clear, clear]))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# A crease catches the lamp on one edge. Repeated handling broadens the same fold.
	var fold := 0.13 + 0.57 * wear
	var folded_edge := PackedVector2Array([corner + along * fold, corner + along * fold * 0.46 + up * fold * 0.39,
			corner + up * fold * 0.84])
	draw_polygon(PackedVector2Array([corner, folded_edge[0], folded_edge[1], folded_edge[2]]),
			PackedColorArray([Color(0.71, 0.64, 0.49, wear * 0.39), clear,
			Color(0.74, 0.68, 0.57, wear * 0.20), clear]))
	var width := maxf(0.8, size.y / 670.0)
	draw_polyline(folded_edge, Color(0.21, 0.16, 0.115, wear * 0.57), width, true)
	for i in folded_edge.size():
		folded_edge[i] += up.normalized() * width * 1.45
	draw_polyline(folded_edge, Color(0.81, 0.75, 0.62, wear * 0.35), width, true)
	# Short lifted fibres break the cut edge; the first year retains the painted original.
	for i in range((year - 1) * 3):
		var t := float(i + 1) * 0.048
		var start := corner + along * t + up * (0.018 + 0.009 * sin(i * 2.1))
		draw_line(start, start + along * 0.022 + up * 0.025,
				Color(0.83, 0.78, 0.68, wear * 0.40), width, true)
