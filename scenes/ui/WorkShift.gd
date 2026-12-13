extends Control
## The belt never times the player out. Each box leaves only on the correct
## cart. The caller, not this surface, owns the week and its single payment.
signal completed(count: int, returns: int, again: bool)
const B := preload("res://systems/LivingBudget.gd")
const PAGE := Vector2(1280, 800)
const TRAY := Vector2(640, 542)
const PAPER := Color("#f1e7d3")
const GOLD := Color("#f0bd75")
const INK := Color("#191e20")
const TINT := [Color("#e0b377"), Color("#9fbfb1"), Color("#acbdd2"), Color("#f49a83")]
const CODE := ["A 01", "B 02", "C 03", "!"]
const LABEL := ["route0", "route1", "route2", "fragile"]
const EXIT := Rect2(500, 600, 280, 62)
const LEAVE := Rect2(288, 600, 335, 62)
const MORE := Rect2(657, 600, 335, 62)
var shift_number := 1
var week_total := 0
var reserved_next := false
var more_focus := false
var more_down := false
var kind := "intro"
var pay := 0
var boxes: Array[Dictionary] = []
var counts := [0, 0, 0, 0]
var index := 0
var returns := 0
var selected := 1
var held := false
var dragging := false
var drag_point := Vector2.ZERO
var wrong := false
var reduced := false
var lanes := 3
var stick := 0
var phase := "enter"
var progress := 0.0
var duration := 0.0
var origin := TRAY
var release_needed := true
var active := false
var floor_art: Texture2D
var pointer_down := Vector2.ZERO
var finish_down := false


func setup(id: String, wage: int, week: int) -> void:
	kind = id
	pay = wage
	name = "WorkShift"
	lanes = 4 if kind in ["night", "regular"] or (kind == "cover" and shift_number % 2 == 0) or (kind == "extra" and week == 6) else 3
	var amount: int = B.PIECES[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 113 + week * 17 + (shift_number * 211 if kind == "cover" else 0)
	var previous := -1
	for n in amount:
		var address := rng.randi_range(0, 2)
		if address == previous:
			address = (address + rng.randi_range(1, 2)) % 3
		var target := 3 if lanes == 4 and n % 6 == 2 else address
		boxes.append({"address": address, "target": target, "heavy": n % 5 == 3 and target != 3, "serial": rng.randi_range(102034, 989412)})
		previous = target


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 220
	mouse_filter = MOUSE_FILTER_STOP
	floor_art = ImageRegistry.load_texture(ImageRegistry.get_background("warehouse_inventory_night"))
	var stock := ShaderMaterial.new()
	stock.shader = UIStyle.UI_MATERIAL_SHADER
	stock.set_shader_parameter("texture_strength", 0.66)
	stock.set_shader_parameter("grain_amount", 0.078)
	stock.set_shader_parameter("lift", 0.0)
	material = stock
	reduced = bool(SaveManager.get_setting("reduce_motion", SaveManager.get_setting("reduced_motion", false)))
	get_viewport().gui_release_focus()
	_begin("enter", 0.38)
	resized.connect(queue_redraw)


func _begin(next: String, seconds: float) -> void:
	phase = next
	progress = 0.0
	duration = 0.08 if reduced else seconds
	queue_redraw()


func _process(delta: float) -> void:
	if SceneTransition.card_blocks_input():
		return
	if release_needed:
		release_needed = Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not active:
		active = not release_needed
	if phase in ["idle", "done", "closed"]:
		return
	progress = minf(1.0, progress + delta / duration)
	queue_redraw()
	if progress < 1.0:
		return
	match phase:
		"land":
			AudioManager.play("document_stamp", -6.0 if boxes[index].heavy else -10.0)
			AudioManager.play_haptic(&"commit_action" if boxes[index].heavy else &"physical_card")
			counts[selected] += 1
			index += 1
			held = false
			if index == boxes.size():
				_begin("rest", 0.48)
			else:
				_begin("enter", 0.29)
		"rest":
			phase = "done"
			AudioManager.play("paper_handle", -6.0)
		_:
			phase = "idle"


func _zoom() -> float:
	return minf(size.x / PAGE.x, size.y / PAGE.y)


func _point(at: Vector2) -> Vector2:
	return (at - (size - PAGE * _zoom()) * 0.5) / _zoom()


func _cart(i: int) -> Rect2:
	var width := 1128.0 / lanes
	return Rect2(86.0 + width * i, 141, width - 20, 242)


func _over(at: Vector2) -> int:
	for i in lanes:
		if _cart(i).grow(6).has_point(at):
			return i
	return -1


func _carry() -> Vector2:
	return Vector2(_cart(selected).get_center().x, 477)


func _pick() -> void:
	held = true
	wrong = false
	AudioManager.play("paper_handle", -5.0)
	if boxes[index].heavy:
		AudioManager.play_haptic(&"commit_action")
	queue_redraw()


func _put(cart: int, pos: Vector2) -> void:
	origin = pos
	dragging = false
	if cart >= 0:
		selected = cart
	wrong = cart >= 0 and cart != boxes[index].target
	if cart < 0 or wrong:
		if wrong:
			returns += 1
			AudioManager.play("cloth_shift", -2.0)
		held = false
		_begin("return", 0.32)
	else:
		_begin("land", 0.39 if boxes[index].heavy else 0.22)


func _can_add() -> bool:
	return not reserved_next and shift_number < B.MAX_SHIFTS


func _finish(again := false) -> void:
	if phase != "done":
		return
	phase = "closed"
	ControllerHints.reset_major_input_state()
	active = false
	set_process_input(false)
	hide()
	name = "ShiftClosed"
	queue_free()
	completed.emit(index, returns, again and _can_add())


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not (event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	# Keep the trigger release even while the next load is entering under a fade.
	var major := ControllerHints.major_direction(event)
	if not active or SceneTransition.card_blocks_input() or event.is_echo():
		return
	if phase == "done" and _can_add() and major == 1:
		_finish(true)
		return
	if event is InputEventJoypadMotion:
		if event.axis != JOY_AXIS_LEFT_X:
			return
		if absf(event.axis_value) < 0.35:
			stick = 0
		if phase in ["idle", "done"] and absf(event.axis_value) > 0.65 and stick == 0:
			stick = signi(roundi(event.axis_value))
			_move(stick)
		return
	if phase not in ["idle", "done"]:
		return
	if event is InputEventMouse:
		var at := _point(get_global_transform_with_canvas().affine_inverse() * event.position)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if phase == "done":
				var leave := LEAVE if _can_add() else EXIT
				if event.pressed:
					finish_down = leave.has_point(at)
					more_down = _can_add() and MORE.has_point(at)
				elif finish_down and leave.has_point(at):
					_finish()
				elif more_down and _can_add() and MORE.has_point(at):
					_finish(true)
				return
			var lane := _over(at)
			if event.pressed:
				if held and lane >= 0:
					_put(lane, _carry())
				elif Rect2((_carry() if held else TRAY) - Vector2(150, 110), Vector2(300, 220)).has_point(at):
					pointer_down = at
					drag_point = at
					dragging = true
					_pick()
			elif dragging:
				dragging = false
				if lane >= 0 or at.distance_to(pointer_down) > 25:
					_put(lane, at)
				queue_redraw()
		elif event is InputEventMouseMotion and phase == "done" and _can_add() and event.relative.length() > 0.1:
			if MORE.has_point(at) or LEAVE.has_point(at):
				more_focus = MORE.has_point(at)
				queue_redraw()
		elif event is InputEventMouseMotion and phase == "idle" and event.relative.length() > 0.1:
			var lane := _over(at)
			if dragging:
				drag_point = at
			if lane >= 0:
				selected = lane
			queue_redraw()
		return
	if dragging:
		return
	if event.is_action_pressed("ui_accept"):
		ControllerHints.track_input_source(event)
		if phase == "done":
			_finish(more_focus)
		elif held:
			_put(selected, _carry())
		else:
			_pick()
		return
	if phase == "done":
		if event.is_action_pressed("ui_cancel"):
			_finish()
		elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			_move(1 if event.is_action_pressed("ui_right") else -1)
		return
	if event.is_action_pressed("ui_cancel") and held:
		_put(-1, _carry())
	elif event.is_action_pressed("ui_left"):
		_move(-1)
	elif event.is_action_pressed("ui_right"):
		_move(1)


func _move(direction: int) -> void:
	if phase == "done":
		more_focus = _can_add() and direction > 0
		queue_redraw()
		return
	selected = posmod(selected + direction, lanes)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		dragging = false
		finish_down = false
		more_down = false
		stick = 0
		active = false
		release_needed = true
		queue_redraw()


func _text(value: String, x: float, y: float, width: float, px: int, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER, bold := false) -> void:
	var font := FontKit.ui_semibold() if bold else FontKit.ui_regular()
	while px > 14 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	draw_string(font, Vector2(x, y), value, align, width, px, tint)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0f1315"))
	draw_set_transform((size - PAGE * _zoom()) * 0.5, 0, Vector2.ONE * _zoom())
	draw_texture_rect(floor_art, Rect2(Vector2.ZERO, PAGE), false, Color("#dfd9d0"))
	draw_rect(Rect2(0, 0, 1280, 93), Color("#0d1115e5"))
	draw_rect(Rect2(0, 660, 1280, 140), Color("#0d1115dd"))
	_text(B.phrase(kind), 76, 56, 500, 27, PAPER, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase("assigned") % B.won(pay), 595, 55, 318, 21, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("%s   %02d / %02d" % [B.phrase("job"), index, boxes.size()], 932, 55, 266, 22, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, true)
	draw_rect(Rect2(76, 78, 1128, 3), Color("#46443d"))
	draw_rect(Rect2(76, 78, 1128.0 * index / boxes.size(), 3), GOLD)
	for lane in lanes:
		_draw_cart(lane)
	draw_rect(Rect2(0, 423, 1280, 246), Color("#16191b"))
	var shift := 0
	if not reduced and phase == "enter":
		shift = roundi(38.0 * progress)
	for j in range(-2, 35):
		var x := j * 38 + shift
		for band in 16:
			var lum := 0.10 + 0.24 * sin(PI * (float(band) / 16.0))
			draw_rect(Rect2(x + band * 2, 433, 2.2, 216), Color(lum, lum + 0.01, lum + 0.016))
		draw_rect(Rect2(x + 9, 433, 2, 216), Color("#92948f62"))
	for j in 16:
		var tint := Color(0.03, 0.02, 0.015, (16 - j) * 0.036)
		draw_rect(Rect2(0, 433 + 4 * j, 1280, 4), tint)
		draw_rect(Rect2(0, 644 - 4 * j, 1280, 4), tint)
		draw_rect(Rect2(j * 21, 433, 21, 216), tint)
		draw_rect(Rect2(1259 - j * 21, 433, 21, 216), tint)
	for y in [424, 648]:
		draw_rect(Rect2(0, y, 1280, 13), Color("#69665b"))
		draw_rect(Rect2(0, y, 1280, 3), Color("#b2a897"))
		for x in range(12, 1280, 50):
			draw_circle(Vector2(x, y + 7), 3, INK)
	if index < boxes.size():
		var item: Dictionary = boxes[index]
		var pos := TRAY
		var scale_box := 1.0
		var t := smoothstep(0.0, 1.0, progress)
		if phase == "land":
			pos = origin.lerp(_cart(selected).get_center() + Vector2(0, 30), t)
			scale_box = lerpf(1.0, 0.36, t)
		elif phase == "return":
			pos = origin.lerp(TRAY, t)
		elif phase == "enter":
			pos.x -= 860 * (1.0 - t)
		elif held:
			pos = drag_point if dragging else _carry()
		if reduced and phase != "idle":
			pos = TRAY
			scale_box = 1
		_draw_box(pos, item, scale_box)
		var tip := "wrong" if wrong else ("glass" if item.target == 3 else "pick")
		_text(B.phrase(tip), 48, 716, 1184, 24, Color("#ffb195") if wrong else PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
		var hint := "[%s]  %s     ·     ←   →     ·     [%s]  %s" % [ControllerHints.south(), B.phrase("take"), ControllerHints.south(), B.phrase("put")]
		hint += "     ·     " + ("[%s]  %s" % [ControllerHints.east(), B.phrase("return")] if held else B.phrase("drag"))
		_text(hint, 48, 760, 1184, 19, GOLD)
	if phase == "done":
		_draw_receipt()


func _draw_cart(i: int) -> void:
	var r := _cart(i)
	var tint: Color = TINT[i]
	var lit := held and selected == i
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	for wheel in [x + 25, x + w - 25]:
		draw_circle(Vector2(wheel, y + 249), 13, Color("#101416"))
		draw_circle(Vector2(wheel, y + 249), 6, Color("#656561"))
	draw_rect(Rect2(x - 2, y + 250, w + 4, 14), Color("#09080872"))
	draw_rect(r, Color("#1215199b"))
	for j in range(14, int(w), 19):
		draw_line(Vector2(x + j, y + 65), Vector2(x + j, y + 237), Color("#151817c8"), 3)
		draw_line(Vector2(x + j, y + 65), Vector2(x + j, y + 237), Color("#b7b0a274"), 1)
	draw_rect(Rect2(x, y, w, 66), tint if lit else tint.darkened(0.72))
	var ink := INK if lit else tint
	_text(CODE[i], x + 14, y + 42, 64, 21, ink, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase(LABEL[i]), x + 64, y + 42, w - 116, 25, ink, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text("%02d" % counts[i], x + w - 51, y + 41, 35, 18, ink)
	var cw := (w - 38) / 3.0
	for j in mini(counts[i], 12):
		var a := x + 15 + (cw + 4) * (j % 3)
		var b := y + 192 - 40 * (j / 3)
		draw_rect(Rect2(a, b, cw, 38), Color("#ab794f").lightened((j % 3) * 0.08))
		draw_rect(Rect2(a, b + 31, cw, 7), Color("#492e2080"))
		draw_rect(Rect2(a + cw * 0.43, b, 12, 31), Color("#dcaf74"))
		draw_rect(Rect2(a, b, cw, 2), Color("#e1be91"))
		draw_rect(Rect2(a + 5, b + 8, 17, 13), PAPER)
	draw_rect(Rect2(x, y + 231, w, 11), Color("#737871"))
	for side in [x, x + w - 6]:
		draw_rect(Rect2(side, y, 6, 242), Color("#656861"))
		draw_rect(Rect2(side + 2, y, 2, 242), Color("#a7aaa3"))
	for dx in [15, w - 15]:
		for dy in [10, 56, 236]:
			draw_circle(Vector2(x + dx, y + dy), 3, Color("#7f807c"))
			draw_circle(Vector2(x + dx, y + dy), 1.5, Color("#222320"))
	draw_rect(r, GOLD if lit else Color("#777c72"), false, 5 if lit else 2)
	if lit:
		draw_rect(r.grow(7), GOLD, false, 2)


func _draw_box(pos: Vector2, item: Dictionary, s: float) -> void:
	var zoom := _zoom()
	draw_set_transform((size - PAGE * zoom) * 0.5 + pos * zoom, 0, Vector2.ONE * zoom * s)
	var rect := Rect2(-144, -88, 288, 167)
	for edge in 10:
		draw_rect(Rect2(-140, -78, 293, 185).grow(edge * 2), Color("#0e090516"))
	draw_rect(Rect2(-144, -80, 288, 175), Color("#895632"))
	draw_rect(rect, Color("#ac855e"))
	for j in range(-87, 78, 4):
		draw_line(Vector2(-143, j), Vector2(143, j), Color("#81532e1d"), 1)
	draw_rect(Rect2(-27, -88, 54, 183), Color("#d6af70"))
	draw_line(Vector2(0, -88), Vector2(0, 94), Color("#846640"), 1)
	draw_rect(rect, Color("#e8be82"), false, 2)
	for n in 12:
		draw_line(Vector2(-142, -86 + n), Vector2(141, -86 + n), Color(0.99, 0.84, 0.60, 0.16 - 0.013 * n), 1.0)
		draw_line(Vector2(-142, 78 - n), Vector2(141, 78 - n), Color(0.10, 0.05, 0.01, 0.26 - 0.021 * n), 1.0)
	draw_rect(Rect2(-115, -62, 230, 118), Color("#45322561"))
	draw_rect(Rect2(-118, -65, 230, 118), Color("#f3e7ce"))
	_text(CODE[item.address], -106, -18, 73, 26, INK, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase(LABEL[item.address]), -27, -17, 127, 32, INK, HORIZONTAL_ALIGNMENT_RIGHT, true)
	draw_line(Vector2(-105, -4), Vector2(99, -4), INK, 1.5)
	for i in 35:
		var width := 1 if (int(item.serial) >> (i % 11)) & 1 else 3
		draw_rect(Rect2(-103 + 3 * i, 8, width, 29), INK)
	_text(str(item.serial), 5, 31, 94, 18, INK)
	if item.target == 3 or item.heavy:
		draw_rect(Rect2(-84, 46, 168, 37), Color("#963b2b") if item.target == 3 else INK)
		_text(B.phrase("fragile" if item.target == 3 else "weight"), -78, 72, 156, 21, PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
	draw_set_transform((size - PAGE * zoom) * 0.5, 0, Vector2.ONE * zoom)


func _draw_receipt() -> void:
	draw_rect(Rect2(0, 0, 1280, 800), Color("#090e10c9"))
	draw_rect(Rect2(222, 125, 836, 559), Color("#161a1bfa"))
	draw_rect(Rect2(222, 125, 836, 559), Color("#ac936d"), false, 2)
	_text(B.phrase("finish"), 255, 204, 770, 30, PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(B.phrase(kind) + "    /    %02d" % index, 255, 249, 770, 19, GOLD)
	draw_line(Vector2(298, 285), Vector2(982, 285), Color("#776c59"), 1)
	var line := "retry_end" if returns else "clean_end"
	if kind == "regular" and not returns:
		line = "repeat"
	if kind in ["intro", "night"]:
		line = "first_end" if kind == "intro" else "night_end"
	draw_multiline_string(FontKit.ui_regular(), Vector2(298, 353), B.phrase(line), HORIZONTAL_ALIGNMENT_CENTER, 684, 23, 3, PAPER)
	_text(B.phrase("due") + "    ·    " + B.phrase("work_total") % B.won(week_total), 255, 477, 770, 19, PAPER)
	_text("+" + B.won(pay), 255, 537, 770, 40, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	var stamp := B.phrase("weekly") % [shift_number, B.MAX_SHIFTS]
	if _can_add():
		stamp += "    ·    " + B.phrase("load") % [B.PIECES.cover, B.COVER_STRAIN, B.COVER_STRAIN]
	elif not reserved_next:
		stamp += "    ·    " + B.phrase("limit")
	_text(stamp, 266, 579, 748, 17, PAPER)
	var leave_label := B.phrase("next_job") if reserved_next else B.phrase("clock")
	_exit_button(LEAVE if _can_add() else EXIT, leave_label, not more_focus)
	if _can_add():
		_exit_button(MORE, B.phrase("more") + "  +" + B.won(B.COVER_PAY) + "  [" + ControllerHints.trigger_r() + "]", more_focus)


func _exit_button(area: Rect2, text: String, focused: bool) -> void:
	draw_rect(area, GOLD if focused else Color("#38352e"))
	draw_rect(area, GOLD if focused else Color("#827364"), false, 2)
	_text(text + ("  [" + ControllerHints.south() + "]" if focused else ""), area.position.x + 8, 639, area.size.x - 16, 20, INK if focused else PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
