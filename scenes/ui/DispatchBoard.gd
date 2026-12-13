extends RefCounted
## Drawn on WorkShift's 1280x800 canvas so the receipt, focus and shift
## share one input owner. Discarding this draft costs nothing.
const D := preload("res://systems/DispatchCrew.gd")
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const INK := Brand.INK
const GOLD := Brand.GOLD
const PAPER := Brand.PAPER
const MINT := Color("#a0d4be")
const FAINT := Color("#bdb6ae")
const RED := Color("#f9a59a")
const SWATCH := [Color("#cb926c"), Color("#80a694"), Color("#8e9fbb"), Color("#c296a5")]
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
var day := {}
var plan := {}
var result := {}
var widgets: Array[String] = []
var hit := {}
var focus := 0
var pressed := -1
var stick := Vector2.ZERO
var warning := false


func setup(offer: Dictionary) -> void:
	day = offer
	plan = D.blank()
	var width: float = 738.0 / day.need.size()
	for i in day.need.size():
		_add("shop%d" % i, Rect2(63 + width * i, 158, width - 10, 201))
	var options := ["build"]
	if day.year >= 2 and not day.last: options.append("stock")
	if day.year >= 3: options.append("help")
	if day.year >= 4 and not day.last: options.append("book")
	if day.goal == 0: options.erase("build")
	for i in options.size():
		_add(options[i], Rect2(830, 153 + 94 * i, 384, 83))
	_add("back", Rect2(63, 686, 251, 65))
	_add("send", Rect2(830, 686, 384, 65))
	result = D.quote(day, plan)


func _add(key: String, rect: Rect2) -> void:
	widgets.append(key)
	hit[key] = rect


func _step(dx: int, dy: int) -> void:
	var stops: int = day.need.size()
	var back := widgets.size() - 2
	if focus < stops:
		if dx:
			focus = clampi(focus + dx, 0, stops)
		elif dy > 0:
			focus = back
		else:
			focus = back + 1
	elif focus < back:
		if dx < 0: focus = stops - 1
		elif dy < 0 and focus == stops: focus = stops - 1
		elif dy > 0 and focus == back - 1: focus = back + 1
		else: focus += dy
	elif dx:
		focus = back + int(dx > 0)
	elif focus == back or dy > 0 or back == stops:
		focus = 0
	else:
		focus = back - 1
	pressed = -1
	warning = false


func _toggle(key: String) -> int:
	warning = false
	match key:
		"back": return -1
		"send":
			if result.reason.is_empty():
				return 1
			warning = true
			AudioManager.play("cloth_shift", -5.0)
			return 0
		"stock", "help": plan[key] = not plan[key]
		"book": plan.book = (plan.book + 2) % (day.need.size() + 1) - 1
		"build": plan.build = (plan.build + 1) % 3
		_: plan.mask ^= 1 << widgets.find(key)
	result = D.quote(day, plan)
	AudioManager.play("click", -8.0)
	return 0


func handle(event: InputEvent, point: Vector2, major: int) -> int:
	if major == 1:
		return _toggle("send")
	if event is InputEventMouse:
		var index := -1
		for i in widgets.size():
			if hit[widgets[i]].has_point(point):
				index = i
				break
		if event is InputEventMouseMotion and event.relative.length() > 0.1 and index >= 0:
			focus = index
			warning = false
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed = index
				if index >= 0: focus = index
			else:
				var click := pressed == index and index >= 0
				pressed = -1
				if click:
					focus = index
					return _toggle(widgets[focus])
		return 0
	if event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var idle := stick == Vector2.ZERO
			stick[event.axis] = event.axis_value if absf(event.axis_value) > (0.64 if idle else 0.35) else 0.0
			if idle and stick != Vector2.ZERO:
				_step(signi(int(stick.x * 10)), signi(int(stick.y * 10)))
		return 0
	pressed = -1
	if event.is_action_pressed("ui_accept"): return _toggle(widgets[focus])
	if event.is_action_pressed("ui_cancel"): return -1
	if event.is_action_pressed("ui_left"): _step(-1, 0)
	elif event.is_action_pressed("ui_right"): _step(1, 0)
	elif event.is_action_pressed("ui_up"): _step(0, -1)
	elif event.is_action_pressed("ui_down"): _step(0, 1)
	return 0


func _won(amount: int) -> String:
	return LocaleManager.format_whole_won(amount)


func _frame(c, key: String, active := false) -> Rect2:
	var rect: Rect2 = hit[key]
	c.draw_rect(rect, INK.lerp(MINT if active else PAPER, 0.18 if active else 0.075))
	c.draw_rect(rect, MINT if active else INK.lerp(FAINT, 0.4), false, 1.5)
	if key == widgets[focus]:
		c.draw_rect(rect.grow(4), GOLD, false, 3)
	return rect


func _shop(c, i: int) -> void:
	var active := (int(plan.mask) & (1 << i)) != 0
	var rect := _frame(c, widgets[i], active)
	var x := rect.get_center().x
	var tint: Color = SWATCH[i]
	var light := GOLD if active else PAPER.darkened(0.63)
	# Shopfront, counter, lit windows and loading bay.
	c.draw_rect(Rect2(x - 42, 186, 84, 50), tint.darkened(0.45))
	for j in 3:
		c.draw_rect(Rect2(x - 36 + 24 * j, 197, 19, 36 if j == 2 else 24), light)
	for j in 8:
		c.draw_rect(Rect2(x - 48 + j * 12, 180, 12, 15), tint if j % 2 == 0 else PAPER.darkened(0.12))
	if active:
		c.draw_circle(Vector2(rect.end.x - 18, 177), 7, MINT)
	var label := D.word(widgets[i])
	if i == day.due: label += "  ◆"
	c._text(label, rect.position.x + 5, 269, rect.size.x - 10, 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
	c._text(D.word("boxes") % day.need[i], rect.position.x + 4, 304, rect.size.x - 8, 19, FAINT)
	c._text("+" + _won(day.price[i]), rect.position.x + 4, 337, rect.size.x - 8, 21, MINT if active else GOLD)


func _truck(c) -> void:
	var alert: bool = result.load > day.cap
	var tint := RED if alert else MINT
	c.draw_rect(Rect2(74, 438, 414, 12), FAINT)
	c.draw_rect(Rect2(487, 392, 60, 58), GOLD.darkened(0.21))
	c.draw_rect(Rect2(500, 399, 39, 22), INK)
	c.draw_rect(Rect2(534, 422, 34, 28), GOLD.darkened(0.21))
	for x in [112, 151, 516]:
		c.draw_circle(Vector2(x, 453), 15, INK)
		c.draw_arc(Vector2(x, 453), 14, 0, TAU, 32, FAINT, 3, true)
	var each := 407.0 / maxi(day.cap, result.load)
	for i in maxi(day.cap, result.load):
		var r := Rect2(76 + i * each, 390, each - 5, 44)
		if i < result.load:
			c.draw_rect(r, Color("#ad7252") if i < day.cap else RED)
			c.draw_rect(Rect2(r.get_center().x - 3, r.position.y, 6, r.size.y), GOLD)
		else:
			c.draw_rect(r, FAINT.darkened(0.36), false, 1.5)
	c._text(D.word("loaded"), 580, 408, 210, 19, FAINT)
	c._text("%d / %d" % [result.load, day.cap], 580, 448, 210, 32, tint, HORIZONTAL_ALIGNMENT_CENTER, true)


func _option(c, key: String) -> void:
	var selected: bool = plan[key] >= 0 if key == "book" else bool(plan[key])
	var r := _frame(c, key, selected)
	var label := D.word(key)
	var info := ""
	match key:
		"build":
			label += "    " + _won(day.fund + result.invest) + " / " + _won(day.goal)
			info = D.word("invest%d" % plan.build)
		"stock":
			label += "    −" + _won(day.cost)
			info = D.word("stockTip")
		"help":
			label += "    −" + _won(day.aid)
			info = D.word("aid") % D.word("shop%d" % day.busy)
		"book":
			label += "    −" + _won(day.deposit)
			info = D.word("shop%d" % plan.book) if selected else D.word("none")
	c._text(label, r.position.x + 17, r.position.y + 32, 352, 19, MINT if selected else PAPER, LEFT, true)
	c._text(info, r.position.x + 17, r.position.y + 64, 352, 18, GOLD if selected else FAINT, LEFT)


func paint(c) -> void:
	c.draw_rect(Rect2(0, 0, 1280, 800), Color(INK, 0.95))
	c._text(D.word("stage%d" % day.year), 252, 60, 490, 31, PAPER, LEFT, true)
	c._text(D.word("open") % [day.year, "%02d / 48" % ((day.week - 1) % 48 + 1)], 768, 67, 445, 21, GOLD, RIGHT)
	c._text(D.word("intro"), 63, 122, 734, 21, FAINT, LEFT)
	c._text(D.word("owned") % [day.cart, day.signboard], 830, 122, 384, 20, GOLD, LEFT)
	for i in day.need.size(): _shop(c, i)
	_truck(c)
	var notes := PackedStringArray()
	if day.due >= 0: notes.append("◆ " + D.word("due") % D.word("shop%d" % day.due))
	if day.year == 5: notes.append(D.word("return") % D.word("shop%d" % day.partner))
	if day.stock: notes.append(D.word("extra"))
	c._text("   ·   ".join(notes) if notes.size() else D.word("safe"), 65, 505, 730, 19, GOLD, LEFT)
	for key in ["build", "stock", "help", "book"]:
		if hit.has(key): _option(c, key)
	var top: int = 166 + 94 * (widgets.size() - day.need.size() - 2)
	if top < 432:
		c._text(D.word("soon") if not day.last else D.word("last"), 833, top + 30, 380, 20, FAINT, LEFT)
		for y in range(day.year + 1, 6):
			c._text("%02d     %s" % [y, D.word("stage%d" % y)], 833, top + 32 + (y - day.year) * 38, 378, 19, GOLD if y == day.year + 1 else FAINT, LEFT)
	c.draw_line(Vector2(63, 535), Vector2(1214, 535), FAINT.darkened(0.45), 1.5)
	for i in 4:
		var x := 63 + 292 * i
		c._text(D.word(["margin", "costs", "invest", "pay"][i]), x, 568, 270, 19, FAINT, LEFT)
		var value: int = [result.gross, result.costs, result.invest, result.cash][i]
		c._text(_won(value), x, 605, 270, 27, MINT if i == 3 else PAPER, LEFT, true)
	var tip := D.word("crew%d" % (day.year - 1)) if day.new else D.word("shopTip")
	if widgets[focus] in ["build", "stock", "book", "help"]: tip = D.word(widgets[focus] + "Hint")
	if result.reason not in ["", "select"] or warning: tip = D.word(result.reason)
	c._text(tip, 63, 653, 1150, 21, RED if warning or result.reason not in ["", "select"] else GOLD, LEFT)
	_frame(c, "back")
	_frame(c, "send", result.reason.is_empty())
	c._text("[%s]   %s" % [ControllerHints.east(), D.word("back")], 71, 727, 235, 21, PAPER)
	c._text("← ↑ ↓ →     [%s]  %s" % [ControllerHints.south(), D.word("toggle")], 328, 727, 490, 19, FAINT)
	c._text("[%s]   %s" % [ControllerHints.trigger_r(), D.word("send")], 841, 727, 362, 22, MINT if result.reason.is_empty() else FAINT, HORIZONTAL_ALIGNMENT_CENTER, true)
