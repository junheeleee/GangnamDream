extends "res://scenes/ui/WorkShift.gd"
## Hands-on cover jobs share clock-out, the release gate and physical feedback.
## Only a completed item advances. Setting up a shift never touches global RNG.
const PANEL := Color(INK, 0.96)
const SCANNER := Rect2(342, 211, 596, 285)
const HANDOVER := Rect2(874, 526, 295, 75)
const GRID := Vector2i(5, 4)
const ORIGIN := Vector2(158, 201)
const STEP := Vector2(142, 124)
var rider := Vector2i(0, 1)
var barriers: Array[Vector2i] = []
var trail: Array[Vector2] = []
var pointer := -1
var failed_item := false
var proof := ""
var rank := 0
var serial := 0
var blocked := false
var steps := 0
var budget := 0
var late := false


func setup(id: String, wage: int, week: int) -> void:
	name = "WorkShift"
	kind = id
	next_kind = kind
	pay = wage
	lanes = 2
	selected = 0
	serial = week * 10 + shift_number
	var rng := RandomNumberGenerator.new()
	rng.seed = 7193 * serial
	level = B.grade(kind)
	var amount := B.load_size(kind, B.passes())
	match kind:
		"store", "day":
			# The scanner feeds the next item after three clean shifts.
			auto_scan = amount < B.PIECES[kind]
			held = auto_scan
			var expired := rng.randi_range(2, 3)
			for n in amount:
				var now := (810 if kind == "day" else 1150) + n * 9 + rng.randi_range(0, 6)
				var life := rng.randi_range(1, 94)
				var discard := rng.randi_range(1, amount - n) <= expired
				expired -= int(discard)
				var buffer := 0 if not level else 15 + 5 * ((serial + n) % 4)
				var lot := rng.randi_range(1, 4) if level else 0
				var recall := 1 + serial % 4
				var temp := rng.randi_range(2, 10) if level >= 3 else 0
				var limit := 8 if level < 4 else 5 + (n + serial) % 4
				var expiry := now - life if discard else now + life
				if level:
					# At least one fresh-looking item fails the handoff window.
					var special := serial % amount
					if n == special:
						expiry = now + buffer - 5
					elif n == (special + 1) % amount:
						expiry = now + buffer + 8
						lot = recall % 4 + 1
						temp = mini(limit, temp)
					elif n == (special + 2) % amount and level >= 2:
						expiry = now + buffer + 5
						lot = recall
					elif n == (special + 3) % amount and level >= 3:
						expiry = now + buffer + 5
						temp = limit + 1
					discard = expiry < now + buffer or (level >= 2 and lot == recall) or temp > limit
				boxes.append({"now": now, "expiry": expiry, "product": (n + serial) % 4,
					"target": int(discard), "heavy": false, "limit": limit, "lot": lot, "temp": temp,
					"recall": recall, "handoff": now + buffer})
		"delivery":
			# Each blocked block is inland. The perimeter always connects all
			# unblocked intersections, even when both closures are adjacent.
			barriers.assign([Vector2i(rng.randi_range(1, 3), 1), Vector2i(rng.randi_range(1, 3), 2)])
			var last := rider
			var stops := [rider]
			for n in amount:
				var pool: Array[Vector2i] = []
				for x in GRID.x:
					for y in GRID.y:
						var cell := Vector2i(x, y)
						if cell not in barriers and cell not in stops and cell.distance_squared_to(last) >= 4:
							pool.append(cell)
				last = pool[rng.randi_range(0, pool.size() - 1)]
				stops.append(last)
				boxes.append({"stop": last, "heavy": false})
			trail.append(_map_point(rider))
			if level:
				stops.pop_front()
				budget = _best(rider, stops, level >= 3) + (3 if level == 1 else 2)
		"duty":
			rank = B.rank_for(B.passes())
			for row in B.work_sheet(week, rank, shift_number, level):
				row["target"] = 0 if row.accept else 1
				row["heavy"] = false
				boxes.append(row)


# Follow the same two open orders the map shows. An express delivery
# pins the first stop. The budget is always attainable, even on a recheck.
func _distance(start: Vector2i, finish: Vector2i) -> int:
	var queue: Array[Vector2i] = [start]
	var dist := {start: 0}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == finish:
			return dist[cell]
		for delta: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + delta
			if Rect2i(Vector2i.ZERO, GRID).has_point(next) and next not in barriers and not dist.has(next):
				dist[next] = dist[cell] + 1
				queue.append(next)
	return 1000


func _best(start: Vector2i, stops: Array, express: bool) -> int:
	if stops.is_empty():
		return 0
	var best := 1000
	for i in mini(stops.size(), 1 if express else 2):
		var rest := stops.duplicate()
		var next: Vector2i = rest.pop_at(i)
		best = mini(best, _distance(start, next) + _best(next, rest, false))
	return best


func _background() -> String:
	return {"store": "convenience_night", "day": "convenience_afternoon", "delivery": "aruba_delivery", "duty": "office_night"}[kind]


func _pick() -> void:
	held = true
	wrong = false
	AudioManager.play("register_scan", 2.0)
	queue_redraw()

func _play_land_sound() -> void:
	match kind:
		"duty": AudioManager.play("document_stamp", -9.0)
		"delivery": AudioManager.play_varied("parcel", -4.0)
		_:
			if auto_scan:
				AudioManager.play("register_scan", 2.0)
			else:
				AudioManager.play_varied("parcel", -9.0)

func _on_land() -> void:
	if kind == "delivery":
		trail.assign([_map_point(rider)])
	else:
		counts[selected] += 1
		if kind == "duty":
			proof = boxes[index].proof
			if not failed_item:
				correct += 1
				pay += B.CHECK_BONUS
				week_total += B.CHECK_BONUS
	failed_item = false
	wrong = false
	blocked = false


func _closing_line() -> String:
	match kind:
		"store", "day": return B.phrase("store_end") % [counts[0], counts[1]]
		"delivery": return B.phrase("delivery_end")
	var next := B.rank_for(_next_passes())
	var line := B.line("promote") % B.line("duty%d" % next) if next > rank else B.line("perfect" if not returns else "late")
	return B.phrase("verified") % [correct, boxes.size(), B.won(correct * B.CHECK_BONUS)] + "\n" + line


func _vertical(direction: int) -> void:
	if phase == "idle" and kind == "delivery":
		_ride(Vector2i(0, direction))
	else:
		super(direction)


func _move(direction: int) -> void:
	if phase == "idle" and kind == "delivery":
		_ride(Vector2i(direction, 0))
	else:
		super(direction)


func _ride(delta: Vector2i) -> void:
	var cell := rider + delta
	blocked = not Rect2i(Vector2i.ZERO, GRID).has_point(cell) or cell in barriers
	wrong = false
	if not blocked:
		steps += 1
		if level and steps > budget and not late:
			late = true
			returns += 1
		rider = cell
		trail.append(_map_point(rider))
		if trail.size() > 40:
			trail.pop_front()
	else:
		AudioManager.play("cloth_shift", -6.0)
	queue_redraw()


# Both highlighted customers can take their order. Visiting the second
# first keeps the other address live and never credits it twice.
func _alternate() -> Vector2i:
	if index == 0 and level >= 3:
		return Vector2i(-1, -1)
	if index + 1 < boxes.size():
		return boxes[index + 1].stop
	return Vector2i(-1, -1)


func _confirm() -> void:
	if kind in ["store", "day"] and not held:
		_pick()
		return
	blocked = false
	if kind == "delivery" and rider == _alternate():
		var later := boxes[index + 1]
		boxes[index + 1] = boxes[index]
		boxes[index] = later
	var row := boxes[index]
	wrong = rider != row.stop if kind == "delivery" else selected != row.target
	if wrong:
		returns += 1
		failed_item = true
		if kind == "duty":
			proof = row.proof
		AudioManager.play("cloth_shift", -3.0)
		_begin("return", 0.25)
	else:
		_begin("land", 0.32)


func _hit(at: Vector2) -> int:
	if kind == "delivery":
		if HANDOVER.has_point(at):
			return 2
		for x in GRID.x:
			for y in GRID.y:
				var cell := Vector2i(x, y)
				if at.distance_to(_map_point(cell)) < 50.0:
					return 10 + y * GRID.x + x
	elif kind in ["store", "day"] and not held:
		if SCANNER.has_point(at):
			return 2
	else:
		for i in 2:
			if _action(i).has_point(at):
				return i
	return -1


func _service_input(event: InputEvent) -> bool:
	if event is InputEventMouse:
		var at := _point(get_global_transform_with_canvas().affine_inverse() * event.position)
		var hit := _hit(at)
		if event is InputEventMouseMotion and hit in [0, 1] and event.relative.length() > 0.1:
			selected = hit
			queue_redraw()
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pointer = hit
			else:
				var ok := pointer == hit and hit >= 0
				pointer = -1
				if ok and hit >= 10:
					var cell := Vector2i((hit - 10) % GRID.x, (hit - 10) / GRID.x)
					if cell == rider and cell in [boxes[index].stop, _alternate()]:
						_confirm()
					elif cell.distance_squared_to(rider) == 1:
						_ride(cell - rider)
					else:
						blocked = true
						queue_redraw()
				elif ok:
					if hit < 2:
						selected = hit
					_confirm()
		return true
	pointer = -1
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_move(1 if event.is_action_pressed("ui_right") else -1)
	elif event.is_action_pressed("ui_accept"):
		ControllerHints.track_input_source(event)
		_confirm()
	elif event.is_action_pressed("ui_cancel") and kind in ["store", "day"] and not auto_scan:
		held = false
		wrong = false
		queue_redraw()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pointer = -1


func _action(i: int) -> Rect2:
	return Rect2(172 + 477 * i, 540, 459, 76)


func _map_point(cell: Vector2i) -> Vector2:
	return ORIGIN + Vector2(cell) * STEP


func _draw_service() -> bool:
	if index >= boxes.size():
		return true
	var row := boxes[index]
	draw_rect(Rect2(0, 93, 1280, 567), Color(INK, 0.51))
	if kind == "delivery":
		_draw_map(row.stop)
		return true
	var scanning := kind in ["store", "day"] and not held
	if kind in ["store", "day"]:
		_draw_counter(row)
	else:
		_draw_slip(row)
	if not scanning:
		for i in 2:
			var r := _action(i)
			var lit := selected == i
			var tint := MINT if i == 0 else RED
			var title := B.line("approve" if i == 0 else "review") if kind == "duty" else B.phrase("sell" if i == 0 else "discard")
			draw_rect(r, tint if lit else PANEL)
			draw_rect(r, tint, false, 2)
			if lit:
				draw_rect(r.grow(5), GOLD, false, 2)
				title += "   [" + ControllerHints.south() + "]"
			_text(title, r.position.x + 14, 587, r.size.x - 28, 24, INK if lit else tint, HORIZONTAL_ALIGNMENT_CENTER, true)
	var help := B.phrase("verify" if kind == "duty" else "inspect")
	if wrong:
		help = B.phrase("fix" if kind == "duty" else "recheck")
	elif phase == "land":
		help = B.phrase("checked")
	if level and kind != "duty":
		help = _rule()
	elif row.has("audit"):
		help = D.word("audit%d" % row.audit)
	_text(help, 65, 714, 1150, 23, RED if wrong else PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
	var tip := B.phrase("scan_hint") if scanning else "←   →      ·      [" + ControllerHints.south() + "]  " + B.phrase("commit")
	if kind == "duty":
		tip += "      ·      " + B.phrase("bonus") % B.won(B.CHECK_BONUS)
	_text(tip, 65, 761, 1150, 19, GOLD)
	return true


func _clock(minutes: int) -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func _draw_counter(row: Dictionary) -> void:
	var r := SCANNER
	var accent: Color = [MINT.darkened(0.5), KRAFT.darkened(0.15), TINT[2].darkened(0.55), Brand.GOLD_ON_PAPER][row.product]
	draw_rect(Rect2(172, 126, 936, 65), PANEL)
	_text(B.phrase("counter") + "    " + _clock(row.now), 198, 168, 395, 26, MINT, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase("count") % [counts[0], counts[1]], 598, 167, 482, 21, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(r.grow(8), Color(INK, 0.8))
	draw_rect(r, PAPER.lightened(0.2))
	draw_rect(Rect2(342, 211, 596, 78), accent)
	_text(B.phrase("item%d" % row.product), 358, 261, 564, 32, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true)
	for n in 87:
		var thickness := 1 if ((n * 47 + serial + index * 3) % 13) < 7 else 3
		draw_rect(Rect2(425 + 5 * n, 315, thickness, 68), INK)
	if held:
		if level >= 2:
			var batch: String = "LOT  0%d" % row.lot
			if level >= 3: batch += "     /     %d °C" % row.temp
			_text(batch, 358, 414, 564, 21, INK, HORIZONTAL_ALIGNMENT_CENTER, true)
		_text(B.phrase("expiry") + "    " + _clock(row.expiry), 352, 456, 576, 32, INK, HORIZONTAL_ALIGNMENT_CENTER, true)
		draw_rect(Rect2(397, 346, 486, 4), Color(RED.darkened(0.25), 0.86))
	else:
		draw_rect(Rect2(382, 400, 516, 73), INK)
		_text("[" + ControllerHints.south() + "]    " + B.phrase("scan"), 390, 446, 500, 25, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
		draw_rect(r.grow(4), GOLD, false, 3)
		_text(B.phrase("scan_wait"), 188, 582, 904, 22, PAPER)


func _draw_slip(row: Dictionary) -> void:
	draw_rect(Rect2(182, 136, 936, 362), Color(INK, 0.75))
	draw_rect(Rect2(172, 126, 936, 362), PAPER.lightened(0.28))
	draw_rect(Rect2(172, 126, 936, 10), KRAFT)
	_text(B.line("duty%d" % rank), 224, 197, 522, 26, INK, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text("HB   /   %04d – %02d" % [serial, index + 1], 744, 195, 312, 20, INK, HORIZONTAL_ALIGNMENT_RIGHT)
	for y in [221, 399]:
		draw_line(Vector2(224, y), Vector2(1056, y), PAPER.darkened(0.32), 2)
	draw_multiline_string(FontKit.ui_regular(), Vector2(224, 269), row.text, HORIZONTAL_ALIGNMENT_LEFT, 832, 24, 4, INK)
	var footer := B.phrase("check_rule")
	if not proof.is_empty():
		footer = B.phrase("proof_now" if wrong else "proof_last") + "    " + proof
	_text(footer, 224, 452, 832, 23, Color("#8e2828") if wrong else MINT.darkened(0.64), HORIZONTAL_ALIGNMENT_LEFT, true)


func _draw_map(stop: Vector2i) -> void:
	draw_rect(Rect2(80, 127, 726, 508), PANEL)
	for x in GRID.x:
		for y in GRID.y:
			var cell := Vector2i(x, y)
			var pos := _map_point(cell)
			for offset in [Vector2i.RIGHT, Vector2i.DOWN]:
				var dest: Vector2i = cell + offset
				if dest.x < GRID.x and dest.y < GRID.y:
					draw_line(pos, _map_point(dest), METAL.darkened(0.38), 18)
					draw_dashed_line(pos, _map_point(dest), METAL.lightened(0.14), 1, 9)
	if trail.size() > 1:
		draw_polyline(PackedVector2Array(trail), MINT, 4, true)
	for x in GRID.x:
		for y in GRID.y:
			var cell := Vector2i(x, y)
			var pos := _map_point(cell)
			var goal := cell == stop or cell == _alternate()
			var later := false
			for n in range(index + 1, boxes.size()):
				if cell == boxes[n].stop and not goal: later = true
			var tint := RED if cell in barriers else (GOLD if goal else MINT if rider.distance_squared_to(cell) == 1 else METAL.lightened(0.3))
			if level and later:
				draw_arc(pos, 40, 0, TAU, 32, METAL.lightened(0.48), 2, true)
			draw_circle(pos, 35, INK)
			draw_arc(pos, 34, 0, TAU, 48, tint, 4 if goal else 2, true)
			var label := "×" if cell in barriers else _address(cell)
			_text(label, pos.x - 32, pos.y + 8, 64, 21, tint, HORIZONTAL_ALIGNMENT_CENTER, true)
			if cell == rider:
				draw_arc(pos, 42, 0, TAU, 48, MINT, 6, true)
				draw_circle(pos + Vector2(0, -42), 8, MINT)
	draw_rect(Rect2(838, 127, 366, 508), PANEL)
	var stop_title := D.word("express") if index == 0 and level >= 3 else B.phrase("stop")
	_text(stop_title, 865, 199, 312, 22, GOLD)
	var pair := _alternate().x >= 0
	var address := _address(stop)
	if pair:
		address += "  /  " + _address(_alternate())
	_text(address, 865, 287, 312, 46, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	draw_line(Vector2(874, 330), Vector2(1169, 330), METAL.darkened(0.14), 1)
	_text(B.phrase("here"), 865, 391, 312, 22, MINT)
	_text(_address(rider), 865, 463, 312, 42, MINT, HORIZONTAL_ALIGNMENT_CENTER, true)
	var arrived := stop == rider or rider == _alternate()
	draw_rect(HANDOVER, GOLD if arrived else INK.lightened(0.13))
	_text(B.phrase("drop") + "   [" + ControllerHints.south() + "]", 882, 573, 279, 22, INK if arrived else PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(B.phrase("detour" if blocked else "not_here" if wrong else "arrived" if arrived else "either" if pair else "navigate"), 52, 714, 1176, 24, RED if wrong or blocked else PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
	var detail := "←   ↑   ↓   →     ·     " + B.phrase("directions")
	if level:
		detail = D.word("route") % [steps, budget]
		if late: detail += "   /   " + D.word("late")
		elif index == 0 and level >= 3: detail += "   /   " + D.word("express")
	_text(detail, 52, 760, 1176, 19, RED if late else GOLD)


func _address(cell: Vector2i) -> String:
	return "%s%d" % [char(65 + cell.y), cell.x + 1]

func _rule() -> String:
	var row := boxes[index]
	var text := D.word("fresh") % _clock(row.handoff)
	if level >= 2: text += "    /    " + D.word("recall") % row.recall
	if level >= 3: text += "    /    " + D.word("chill") % row.limit
	return text


func _first_stop() -> String:
	var tip := "← ↑ ↓ →      " + _address(boxes[index].stop)
	if _alternate().x >= 0: tip += "  /  " + _address(_alternate())
	if level: tip += "     " + D.word("route") % [steps, budget]
	return tip + "     [" + ControllerHints.confirm_keys() + "]  " + B.phrase("drop")
