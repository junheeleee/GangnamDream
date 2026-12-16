extends ColorRect
## Read-only inspection of completed auctions. The sole focus owner is the
## chart cursor. Buttons are equivalent mouse targets for its pad shortcuts.
signal dismissed
const Tape := preload("res://systems/MarketTape.gd")
const COPY := preload("res://locale/trading_bank.json")
const STRIDES := [1, 5, 20]
const FRAMES := ["day", "week", "month"]
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
const PAPER := Brand.PAPER
const GOLD := Brand.GOLD
const NOTE := Color("#b8c1cb")
const GRID := Color(Brand.PAPER, 0.17)
static var panel := Brand.INK.lerp(NOTE, 0.10)
static var averages := [GOLD, NOTE.lerp(Color.CORNFLOWER_BLUE, 0.7), Color(UIStyle.C_ACCENT_PURPLE).lerp(PAPER, 0.32)]
const COUNT := 72
var _symbol := ""
var _style := ""
var _sessions := []
var _bars := []
var _tabs: Array[Button] = []
var _latest := Button.new()
var _back := Button.new()
var _frame := 0
var _cursor := 0
var _start := 0
var _month_index := 0
var _cost := 0.0
var _plot := Rect2()
var _pitch := 0.0


static func word(key: String) -> String:
	var row: Dictionary = COPY.data["trading.tape." + key]
	return str(row.get(LocaleManager.language, row.en))


func open(id: String, title: String, last_month: int, cost: float) -> void:
	_symbol = title
	_style = word(Tape.STYLES[id])
	_month_index = last_month
	_cost = cost
	_sessions = Tape.days(id)
	if _sessions.is_empty():
		dismissed.emit()
		return
	color = Brand.INK
	focus_mode = Control.FOCUS_ALL
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in FRAMES.size():
		var tab := Button.new()
		_tabs.append(tab)
		_add_button(tab, _select.bind(i))
		tab.text = word(FRAMES[i])
	_add_button(_latest, _go_latest)
	_add_button(_back, dismissed.emit)
	resized.connect(_layout)
	ControllerHints.input_mode_changed.connect(_hints)
	_hints()
	_layout()
	_select(0)
	grab_focus()


func _add_button(button: Button, action: Callable) -> void:
	add_child(button)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", FontKit.ui_semibold())
	UIStyle.override_font_size(button, "font_size", 18)
	button.pressed.connect(action)


func _paint_button(button: Button, active: bool) -> void:
	var surface := UIStyle.beat_surface(panel, Vector4.ZERO)
	surface.bg_color = Brand.INK.lerp(GOLD,0.24) if active else panel
	surface.border_color = GOLD
	surface.border_width_bottom = 3 if active else 0
	UIStyle.override_stylebox(button, "normal", surface)
	UIStyle.override_color(button, "font_color", GOLD if active else PAPER)
	var hover := surface.duplicate() as StyleBoxFlat
	hover.bg_color = panel.lerp(NOTE,0.17)
	UIStyle.override_stylebox(button, "hover", hover)
	UIStyle.override_stylebox(button, "pressed", hover)


func _hints(_mode = null, _brand = null) -> void:
	_latest.text = ControllerHints.legend("%s  [%s]" % [word("latest"), ControllerHints.south()])
	_back.text = ControllerHints.legend("%s  [%s]" % [LocaleManager.ui("닫기", "Close"), ControllerHints.east()])
	queue_redraw()


func _layout() -> void:
	var right := size.x - 24
	for button: Button in [_back, _latest, _tabs[2], _tabs[1], _tabs[0]]:
		var width := 104 if button in _tabs else 164
		button.size = Vector2(width, 46)
		right -= button.size.x
		button.position = Vector2(right, 18)
		right -= 8
	_plot = Rect2(38, 211, size.x - 222, size.y - 468)
	queue_redraw()


func _select(frame: int) -> void:
	# Anchor the selected trading day when switching aggregation. On a coarser
	# interval the cursor represents its close.
	var end_day := (_cursor + 1) * int(STRIDES[_frame]) if not _bars.is_empty() else _sessions.size()
	_frame = frame
	var stride: int = STRIDES[frame]
	_bars = Tape.bars(_sessions, stride)
	_pitch = _plot.size.x / mini(_bars.size(), COUNT)
	_cursor = floori((end_day - 1) / float(stride))
	for i in _tabs.size():
		_paint_button(_tabs[i], i == frame)
	_paint_button(_latest, false)
	_paint_button(_back, false)
	_start = clampi(_cursor - COUNT / 2, 0, maxi(0, _bars.size() - COUNT))
	queue_redraw()


func _go_latest() -> void:
	_seek(_bars.size() - 1)


func _seek(index: int) -> void:
	_cursor = clampi(index, 0, _bars.size() - 1)
	_start = clampi(_start, maxi(0, _cursor - COUNT + 1), _cursor)
	_start = mini(_start, maxi(0, _bars.size() - COUNT))
	queue_redraw()


func route(event: InputEvent) -> void:
	if event is InputEventMouse:
		return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		ControllerHints.route_table_stick(event, self)
		return
	ControllerHints.track_input_source(event)
	get_viewport().set_input_as_handled()
	var page := ControllerHints.major_direction(event)
	if page:
		_seek(_cursor + page * COUNT)
	elif event.is_action_pressed("ui_cancel") or ControllerHints.details_pressed(event):
		dismissed.emit()
	elif event.is_action_pressed("ui_accept"):
		_go_latest()
	elif event.is_action_pressed("ui_left", true):
		_seek(_cursor - 1)
	elif event.is_action_pressed("ui_right", true):
		_seek(_cursor + 1)
	elif event.is_action_pressed("ui_up", true):
		_seek(_cursor - COUNT)
	elif event.is_action_pressed("ui_down", true):
		_seek(_cursor + COUNT)
	elif event.is_action_pressed("gd_tab_prev") or _shoulder(event, JOY_BUTTON_LEFT_SHOULDER):
		_select(posmod(_frame - 1, 3))
	elif event.is_action_pressed("gd_tab_next") or _shoulder(event, JOY_BUTTON_RIGHT_SHOULDER):
		_select(posmod(_frame + 1, 3))


func _shoulder(event: InputEvent, key: JoyButton) -> bool:
	return event is InputEventJoypadButton and event.pressed and event.button_index == key


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_seek(_cursor + (-10 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 10))
			return
	if event is InputEventMouse and _pitch > 0 and _plot.grow_side(SIDE_BOTTOM, 86).has_point(event.position):
		_seek(_start + floori((event.position.x - _plot.position.x) / _pitch))


func _date(i: int) -> String:
	var day := (i + 1) * int(STRIDES[_frame]) - 1
	var m := _month_index - floori((_sessions.size() - 1 - day) / 20.0)
	var stamp := "%04d.%02d" % [floori(m / 12.0), posmod(m, 12) + 1]
	if _frame == 0:
		return stamp + "  D%02d" % (day % 20 + 1)
	if _frame == 1:
		return stamp + "  W%d" % (floori(day / 5.0) % 4 + 1)
	return stamp


func _digits(value: float) -> String:
	var digits := str(roundi(value))
	var at := digits.length() - 3
	while at > 0:
		digits = digits.insert(at, ",")
		at -= 3
	return digits


func _text(x: float, y: float, caption: String, width: float, ink := PAPER, points := 18, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := FontKit.ui_semibold() if bold else FontKit.ui_regular()
	while points > 15 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > width:
		points -= 1
	draw_string(font, Vector2(roundf(x),roundf(y)), caption, align, width, points, ink)


func _draw() -> void:
	if _bars.is_empty() or _plot.size.y < 60:
		return
	var b: Dictionary = _bars[_cursor]
	var header_end := _tabs[0].position.x - 42
	_text(28, 49, _symbol, header_end - 148, PAPER, 26, true)
	_text(header_end - 128, 48, _style, 122, GOLD, 18, true, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(24, 80, size.x - 48, 76), panel)
	var col := (size.x - 68) / 6.0
	var previous: float = _bars[_cursor - 1].c if _cursor > 0 else b.o
	_text(40, 108, _date(_cursor), col-10, PAPER, 19, true)
	_text(40, 139, "%d / %d" % [_cursor+1,_bars.size()], col-10, NOTE)
	var keys := ["o","h","l","c","v"]
	for j in keys.size():
		var key: String = keys[j]
		var x := 40 + col * (j + 1)
		var caption := word(key)
		if key == "o": caption += "  (KRW)"
		if key == "c" and _cursor > 0:
			caption += "   %+.2f%%" % ((b.c / previous - 1.0) * 100)
		_text(x, 108, caption, col-12, NOTE)
		var ink := _tone(b.c,previous) if key == "c" else PAPER
		_text(x, 139, _digits(b[key]), col-12, ink, 23, true)
	var slot := (size.x - 60) / 6.0
	for j in 3:
		var value := _digits(b.ma[j]) if b.ma[j] > 0 else "—"
		_text(32+slot*j, 187, "MA%d   %s" % [Tape.WINDOWS[j], value], slot-8, averages[j], 18, true)
	if _cost > 0:
		var basis: String = COPY.data["trading.chart.cost"][LocaleManager.language] % _digits(_cost)
		_text(32 + slot*3, 187, basis, slot*1.3, PAPER)
	var signal_name := _signal_at(b)
	_text(size.x-354, 187, signal_name, 324, GOLD, 19, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_graph()
	_draw_notes()


func _signal_at(bar: Dictionary) -> String:
	var labels := PackedStringArray()
	if bar.cross:
		labels.append(word("gold" if bar.cross > 0 else "dead"))
	if bar.panic:
		labels.append(word("panic"))
	elif bar.failed_break:
		labels.append(word("failure"))
	elif bar.relative_volume >= 1.6:
		labels.append(word("spike"))
	return "  ·  ".join(labels)


func _tone(value: float, reference: float) -> Color:
	if is_equal_approx(value, reference):
		return NOTE
	return Readout.sign_color(value - reference)


func _draw_graph() -> void:
	var end := mini(_start+COUNT, _bars.size())
	var highest := 0.0
	var lowest := INF
	var peak := 1
	_pitch = _plot.size.x / mini(_bars.size(), COUNT)
	for i in range(_start, end):
		var bar: Dictionary = _bars[i]
		highest = maxf(highest, bar.h)
		lowest = minf(lowest, bar.l)
		peak = maxi(peak, bar.v)
		for ma: float in bar.ma:
			if ma > 0:
				highest = maxf(highest, ma)
				lowest = minf(lowest, ma)
	var pad := maxf((highest-lowest)*0.08, highest*0.0001)
	highest += pad
	lowest = maxf(0, lowest-pad)
	var scale_y := _plot.size.y / (highest-lowest)
	var left := _plot.position.x
	var right := _plot.end.x
	var baseline := _plot.end.y+85
	var body_width := minf(34.0, _pitch * 0.64)
	var cursor_x := left + (_cursor-_start+0.5)*_pitch
	var cursor_y: float = _plot.end.y - (_bars[_cursor].c-lowest)*scale_y
	for tick in 5:
		var y := _plot.position.y + tick*_plot.size.y/4.0
		draw_line(Vector2(left,y),Vector2(right,y),GRID)
		if absf(y-cursor_y) > 30:
			_text(right+10, y+6, _digits(lerpf(highest,lowest,tick/4.0)), 142, NOTE, 17, false, HORIZONTAL_ALIGNMENT_RIGHT)
	if _cost > lowest and _cost < highest:
		var cost_y: float = _plot.end.y - (_cost-lowest)*scale_y
		draw_dashed_line(Vector2(left,cost_y), Vector2(right,cost_y),PAPER,1.5,6)
	draw_line(Vector2(left,baseline),Vector2(right,baseline),GRID)
	draw_rect(Rect2(cursor_x-body_width*0.75,_plot.position.y,body_width*1.5,baseline-_plot.position.y),Color(GOLD,0.12))
	var markers := []
	var lines := [PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
	for i in range(_start,end):
		var x := left + (i-_start+0.5)*_pitch
		var b: Dictionary = _bars[i]
		var ink := _tone(b.c,b.o)
		var high_y: float = _plot.end.y - (b.h-lowest)*scale_y
		var low_y: float = _plot.end.y - (b.l-lowest)*scale_y
		draw_line(Vector2(x,high_y),Vector2(x,low_y),ink,1.6)
		var top: float = _plot.end.y - (maxf(b.o,b.c)-lowest)*scale_y
		var body := Rect2(x-body_width*0.5,top,body_width,maxf(2,absf(b.o-b.c)*scale_y))
		draw_rect(body,ink)
		if b.c > b.o and body.size.y > 5:
			draw_rect(body.grow(-1.6),color)
		var height := float(b.v)/peak*66
		draw_rect(Rect2(body.position.x,baseline-height,body.size.x,height),Color(ink,0.75))
		if b.relative_volume >= 1.6:
			draw_circle(Vector2(x,baseline-height-5),3,GOLD)
		for j in 3:
			if b.ma[j] > 0:
				var y: float = _plot.end.y-(b.ma[j]-lowest)*scale_y
				lines[j].append(Vector2(x,y))
		if b.cross:
			var sign_y: float = _plot.end.y-(b.ma[0]-lowest)*scale_y
			markers.append(Vector3(x, sign_y, b.cross))
	for j in 3:
		if lines[j].size() > 1:
			draw_polyline(lines[j],averages[j],2,true)
		elif lines[j].size() == 1:
			draw_circle(lines[j][0],3,averages[j])
	for mark: Vector3 in markers:
		var tip := Vector2(mark.x,mark.y + 3 * mark.z)
		var base := tip + Vector2(0, 14 * mark.z)
		var points := PackedVector2Array([tip,base+Vector2(-8,0),base+Vector2(8,0),tip])
		draw_polyline(points,color,4,true)
		draw_colored_polygon(points.slice(0,3),Readout.sign_color(mark.z))
	draw_dashed_line(Vector2(left,cursor_y),Vector2(right,cursor_y),Color(GOLD,0.8),1,4)
	draw_rect(Rect2(right+7,cursor_y-15,152,30),GOLD)
	_text(right+9, cursor_y+6, _digits(_bars[_cursor].c),148,color,19,true,HORIZONTAL_ALIGNMENT_CENTER)
	_text(right+12,baseline-36,word("v"),140,NOTE,17,false,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(right+12,baseline-10,_digits(_bars[_cursor].v),140,PAPER,18,true,HORIZONTAL_ALIGNMENT_RIGHT)
	if end - _start > 1:
		_text(left,baseline+28,_date(_start),180,NOTE)
		_text(right-180,baseline+28,_date(end-1),180,NOTE,18,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if (_cursor != _start and _cursor != end-1 and cursor_x > left+230 and cursor_x < right-230) or end == 1:
		_text(cursor_x-100,baseline+28,_date(_cursor),200,GOLD,18,true,HORIZONTAL_ALIGNMENT_CENTER)


func _draw_notes() -> void:
	var values := []
	for needed in [21,20,20]:
		values.append(word("warmup") % maxi(0,needed-_cursor-1))
	if _cursor >= 20:
		values[0] = "%.2f×" % _bars[_cursor].relative_volume
	if _cursor >= 19:
		var high := 0.0
		var total := 0
		var rising := 0
		for i in range(_cursor-19,_cursor+1):
			var b: Dictionary = _bars[i]
			high = maxf(high,b.h)
			total += b.v
			if b.c > b.o:
				rising += b.v
		values[1] = "%+.2f%%" % ((_bars[_cursor].c/high-1.0)*100)
		values[2] = "%.1f%%" % (100.0*rising/total)
	var flags: Dictionary = GameState.flags
	if not flags.get("investment_lesson_1",false) and GameState.investment_skill < 25:
		values[0] = word("study")
	if GameState.current_job.get("id","") != "job_07" and GameState.investment_skill < 40:
		values[1] = word("work")
	if not flags.get("pb_access",false) and not flags.get("took_gray_tip",false):
		values[2] = word("network")
	var width := (size.x - 48)/3
	for j in 3:
		var x := 24+width*j
		draw_rect(Rect2(x,size.y-126,width-4,76),panel)
		var heading := word(["rel","high","share"][j]) % word("span_" + FRAMES[_frame])
		_text(x+16,size.y-99,heading,width-32,NOTE,17)
		_text(x+16,size.y-66,values[j],width-32,PAPER,20,true)
	var hints := ControllerHints.legend("%s %s  %s     ← →  %s     %s %s  %s" % [
		ControllerHints.shoulder_l(), ControllerHints.shoulder_r(), word("period"),word("move"),
		ControllerHints.trigger_l(),ControllerHints.trigger_r(),word("page")])
	if not ControllerHints.is_pad_active(): hints += "     " + ControllerHints.wheel() + "  ±10"
	_text(30,size.y-18,hints,size.x-690,NOTE,17)
	_text(size.x-660,size.y-18,"●  %s   ·   ▲  %s    ▼  %s   ·   MA5 / 20" % [word("spike"),word("gold"),word("dead")],630,NOTE,17,false,HORIZONTAL_ALIGNMENT_RIGHT)
