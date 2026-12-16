extends VBoxContainer
## Each point is one observed monthly quote. Month labels count back from the
## most recent monthly update, including when an older save kept a short history.
const COPY := preload("res://locale/trading_bank.json")
const CLOSE := Color("#86cfbc")
const FAST := Color("#e2b66d")
const SLOW := Color("#acb4e0")
const COST := Color("#e9dfc6")
const AXIS := Color("#aab6ba")
const GRID := Color("#354044")
const AXIS_SIZE := 16

var _asset_id := ""
var _closes := PackedFloat64Array()
var _avg_price := 0.0
var _title := Label.new()
var _head := HBoxContainer.new()
var _plot := Control.new()
var _legend := HFlowContainer.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_color_override("font_color", CLOSE)
	add_child(_head)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_head.add_child(_title)
	_plot.custom_minimum_size = Vector2(224, 104)
	_plot.size_flags_vertical = SIZE_EXPAND_FILL
	_plot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plot.draw.connect(_draw_plot)
	_plot.resized.connect(_plot.queue_redraw)
	add_child(_plot)
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.add_theme_constant_override("h_separation", 14)
	_legend.add_theme_constant_override("v_separation", 2)
	add_child(_legend)
	if not _asset_id.is_empty():
		refresh(_asset_id)


func _copy(key: String) -> String:
	var entry: Dictionary = COPY.data["trading.chart." + key]
	return str(entry.get(LocaleManager.language, entry["en"]))


func refresh(asset_id: String) -> void:
	_asset_id = asset_id
	if not _plot.is_inside_tree():
		return
	_closes = PackedFloat64Array(GameState.price_history.get(asset_id, []))
	var position_data: Dictionary = GameState.portfolio.get(asset_id, {})
	_avg_price = float(position_data.get("avg_price", 0.0)) if float(position_data.get("quantity", 0.0)) > 0 else 0.0
	_title.add_theme_font_override("font", FontKit.ui_semibold())
	_title.text = _copy("title")
	if _closes.size() > 1:
		_title.text += "   ·   " + (_copy("span") % _closes.size())
	for item in _legend.get_children():
		_legend.remove_child(item)
		item.queue_free()
	if _closes.size() >= 5:
		_add_key(FAST, _copy("ma") % 5)
	if _closes.size() >= 20:
		_add_key(SLOW, _copy("ma") % 20)
	if _avg_price > 0.0:
		_add_key(COST, _copy("cost") % _price(_avg_price), true)
	_legend.visible = _legend.get_child_count() > 0
	_plot.queue_redraw()


func _add_key(color: Color, caption: String, dashed := false) -> void:
	var key := HBoxContainer.new()
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_theme_constant_override("separation", 4)
	_legend.add_child(key)
	var swatch := Control.new()
	swatch.custom_minimum_size.x = 16
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.draw.connect(func():
		var start := Vector2(0, roundf(swatch.size.y / 2.0))
		var end := start + Vector2(16, 0)
		if dashed:
			swatch.draw_dashed_line(start, end, color, 2, 4)
		else:
			swatch.draw_line(start, end, color, 2))
	key.add_child(swatch)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_override("font", FontKit.ui_regular())
	label.add_theme_font_size_override("font_size", AXIS_SIZE)
	label.add_theme_color_override("font_color", AXIS)
	key.add_child(label)


func _price(value: float) -> String:
	return LocaleManager.format_whole_won(roundi(value))


func last_month() -> int:
	var last_update := int(GameState.flags.get("monthly_economy_turn", GameState.turn))
	var age_months := floori((GameState.turn - 1) / 4.0) - floori((last_update - 1) / 4.0)
	return int(GameState.year) * 12 + int(GameState.month) - 1 - age_months


func _month(index: int) -> String:
	var month_index := last_month() - (_closes.size() - 1 - index)
	return "%04d.%02d" % [floori(month_index / 12.0), posmod(month_index, 12) + 1]


func _draw_plot() -> void:
	var font := FontKit.ui_regular()
	var box := _plot.size
	if _closes.size() < 2:
		var price := float(GameState.market_prices.get(_asset_id, 0.0))
		var next_week: int = GameState.turn + 5 - GameState.week_of_month
		_plot.draw_string(font, Vector2(0, box.y / 2.0 - 4), _price(price), HORIZONTAL_ALIGNMENT_CENTER, box.x, 23, CLOSE)
		if next_week <= GameState.RUN_TURN_LIMIT:
			_plot.draw_string(font, Vector2(0, box.y / 2.0 + 21), _copy("next") % next_week, HORIZONTAL_ALIGNMENT_CENTER, box.x, 15, AXIS)
		return
	var low := _closes[0]
	var high := low
	for value in _closes:
		low = minf(low, value)
		high = maxf(high, value)
	if _avg_price > 0.0:
		low = minf(low, _avg_price)
		high = maxf(high, _avg_price)
	var padding := maxf((high - low) * 0.08, maxf(high * 0.003, 1.0))
	low = maxf(0, floorf(low - padding))
	high = ceilf(high + padding)
	var labels := [_price(high), _price((high + low) / 2.0), _price(low)]
	var y_label_width := 0.0
	for label: String in labels:
		y_label_width = maxf(y_label_width, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, AXIS_SIZE).x)
	var plot := Rect2(4, 10, box.x - y_label_width - 16, box.y - 36)
	if plot.size.x < 12 or plot.size.y < 12:
		return
	for tick in range(3):
		var y := plot.position.y + plot.size.y * float(tick) / 2.0
		_plot.draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), GRID, 1)
		_plot.draw_string(font, Vector2(plot.end.x + 8, y + 4), labels[tick], HORIZONTAL_ALIGNMENT_RIGHT, y_label_width, AXIS_SIZE, AXIS)
	if _avg_price > 0.0:
		var cost_y := _point(plot, 0, _avg_price, low, high).y
		_plot.draw_dashed_line(Vector2(plot.position.x, cost_y), Vector2(plot.end.x, cost_y), COST, 1.5, 6, true, true)
	if _closes.size() >= 20:
		_draw_series(plot, low, high, 20, SLOW, 1.5)
	if _closes.size() >= 5:
		_draw_series(plot, low, high, 5, FAST, 1.5)
	_draw_series(plot, low, high, 1, CLOSE, 2.5)
	var last := _closes.size() - 1
	var start_label := _month(0)
	var end_label := _month(last)
	var label_y := box.y - 3.0
	_plot.draw_string(font, Vector2(plot.position.x, label_y), start_label, HORIZONTAL_ALIGNMENT_LEFT, -1, AXIS_SIZE, AXIS)
	var last_width := font.get_string_size(end_label, HORIZONTAL_ALIGNMENT_LEFT, -1, AXIS_SIZE).x
	_plot.draw_string(font, Vector2(plot.end.x - last_width, label_y), end_label, HORIZONTAL_ALIGNMENT_LEFT, -1, AXIS_SIZE, AXIS)
	if last >= 4 and plot.size.x >= 260:
		var middle := floori(last / 2.0)
		var x := _point(plot, middle, low, low, high).x
		var label := _month(middle)
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, AXIS_SIZE).x
		_plot.draw_string(font, Vector2(x - width / 2.0, label_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, AXIS_SIZE, AXIS)


func _point(plot: Rect2, index: int, value: float, low: float, high: float) -> Vector2:
	return plot.position + plot.size * Vector2(float(index) / float(_closes.size() - 1), 1.0 - inverse_lerp(low, high, value))


func _draw_series(plot: Rect2, low: float, high: float, periods: int, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	var sum := 0.0
	for index in _closes.size():
		sum += _closes[index]
		if index >= periods:
			sum -= _closes[index - periods]
		if index + 1 >= periods:
			points.append(_point(plot, index, sum / float(periods), low, high))
	if points.size() > 1:
		_plot.draw_polyline(points, color, width, true)
	if points.size() == 1 or periods == 1:
		_plot.draw_circle(points[-1], width + 1.5, color, true, -1, true)
