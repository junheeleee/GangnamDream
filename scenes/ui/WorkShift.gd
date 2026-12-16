extends Control
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## The belt never times the player out. Each box leaves only on the correct
## cart. The caller, not this surface, owns the week and its single payment.
signal completed(count: int, returns: int, again: bool)
const B := preload("res://systems/LivingBudget.gd")
const D := preload("res://systems/DispatchCrew.gd")
const BOARD := preload("res://scenes/ui/DispatchBoard.gd")
const CREW_AREA := Rect2(246, 239, 788, 44)
const PAGE := Vector2(1280, 800)
const TRAY := Vector2(640, 542)
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const PAPER := Brand.PAPER
const GOLD := Brand.GOLD
const INK := Brand.INK
const MINT := Color("#9ec4a9")
const RED := Color("#eea696")
const METAL := Color("#777870")
const KRAFT := Color("#9a633d")
const TAPE := Color("#e2b66d")
const TINT := [TAPE, MINT, Color("#b1c0cc"), RED]
const CODE := ["A 01", "B 02", "C 03", "!"]
const LABEL := ["route0", "route1", "route2", "fragile"]
const EXIT := Rect2(500, 654, 280, 62)
const LEAVE := Rect2(288, 654, 335, 62)
const MORE := Rect2(657, 654, 335, 62)
const PREV_JOB := Rect2(288, 504, 72, 60)
const NEXT_JOB := Rect2(920, 504, 72, 60)
const HELP_RECT := Rect2(63, 18, 167, 53)
const RESUME := Rect2(423, 630, 434, 62)
var reading := false
var guide_down := false
var coaching := false
var lesson := 0
var level := 0
var skill_pay := 0
var dispatch_plan := {}
var dispatch_cash := 0
var board: BOARD
var crew_down := false
var routine: Dictionary = {}
var risk_armed := false
var risk_frame := 0
var auto_scan := false
var next_kind := "cover"
var options: Array = []
var correct := 0
var picker_down := 0
var shift_number := 1
var week_total := 0
var reserved_next := false
var closed_book := false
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
var stick := Vector2.ZERO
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
	level = B.grade(kind)
	if level > 0:
		lanes = 4
	var amount := B.load_size(kind, B.passes())
	var rng := RandomNumberGenerator.new()
	rng.seed = 113 + week * 17 + (shift_number * 211 if kind == "cover" else 0)
	var previous := -1
	for n in amount:
		var address := rng.randi_range(0, 2)
		if address == previous:
			address = (address + rng.randi_range(1, 2)) % 3
		var target := 3 if lanes == 4 and n % 6 == 2 else address
		boxes.append({"address": address, "target": target, "heavy": n % 5 == 3 and target != 3, "serial": rng.randi_range(102034, 989412)})
		if level > 0:
			_route(boxes.back(), week, n)
		previous = target


# A diverted truck, weight exception and serial split are read from the
# waybill. On the final stage the diversion changes after the first truck.
func _route(item: Dictionary, week: int, n: int) -> void:
	var offset := (week + shift_number) % 3
	var truck := (offset + int(level == 4 and n >= 2)) % 3
	var detour := (truck + 1 + (week % 2)) % 3
	var odd := (week + shift_number) % 2
	var split := level >= 3
	var slot := (n + week * 2 + shift_number) % 3
	item.heavy = level >= 2 and slot == 1
	if slot == 0 and n < 3:
		item.address = truck
		item.serial = int(item.serial) / 2 * 2 + odd
	if slot == 1 and level >= 2:
		item.address = truck
	var fragile := slot == 2 and (n + week + shift_number) % 2 == 0
	item.target = item.address
	if fragile:
		item.target = 3
	elif item.heavy:
		item.target = (detour + 1) % 3
	elif item.address == truck and (not split or item.serial % 2 == odd):
		item.target = detour
	var rule: String = CODE[truck] + " → " + CODE[detour]
	if split:
		rule += "  (" + D.word("odd" if odd else "even") + ")"
	if level >= 2:
		rule += "     /     " + B.phrase("weight") + " → " + CODE[(detour + 1) % 3]
	item["rule"] = rule + "     /     " + B.phrase("fragile") + " → !"


var _shift_room := ""
var _shift_score := ""

func _open_shift_audio() -> void:
	match kind:
		"store", "day": _shift_score = "store"
		"delivery": _shift_score = "delivery"
		"duty": _shift_score = "trading"
		_: _shift_score = "warehouse"
	_shift_room = BGMPlayer.ACTIVITY_ROOMS[_shift_score]
	# The first few seconds introduce the physical task without accompaniment.
	var delayed := shift_number == 1
	BGMPlayer.enter_activity_ambience(_shift_room, "" if delayed else _shift_score)
	if delayed:
		get_tree().create_timer(6.0, false).timeout.connect(_start_shift_score)

func _start_shift_score() -> void:
	if is_inside_tree() and not _shift_room.is_empty() and phase not in ["done", "closed", "rest"]:
		BGMPlayer.play_activity_score(_shift_score)

func _close_shift_audio() -> void:
	if not _shift_room.is_empty():
		BGMPlayer.leave_activity_ambience(_shift_room)
		_shift_room = ""

func _exit_tree() -> void:
	_close_shift_audio()

func _ready() -> void:
	lesson = B.rank_for(B.passes()) if kind == "duty" else level
	coaching = not _already_taught()
	_open_shift_audio()
	options = B.available(GameState.turn, shift_number + 1)
	if next_kind not in options:
		next_kind = options[0]
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 220
	mouse_filter = MOUSE_FILTER_STOP
	floor_art = ImageRegistry.load_texture(ImageRegistry.get_background(_background()))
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
	ControllerHints.input_mode_changed.connect(func(_mode, _brand): queue_redraw())


func _background() -> String:
	return "warehouse_inventory_night"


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
			_play_land_sound()
			AudioManager.play_haptic(&"commit_action" if boxes[index].heavy else &"physical_card")
			_on_land()
			index += 1
			held = auto_scan
			if index == boxes.size():
				_begin("rest", 0.48)
			else:
				_begin("enter", 0.29)
		"rest":
			skill_pay = B.premium(kind, level, returns)
			week_total += skill_pay
			pay += skill_pay
			phase = "done"
		_:
			phase = "idle"


func _play_land_sound() -> void:
	AudioManager.play_varied("box_heavy" if boxes[index].heavy else "box_land", -4.0)

func _on_land() -> void:
	counts[selected] += 1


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
	AudioManager.play_varied("box_lift", -5.0)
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


func _select_next(direction: int) -> void:
	if not _can_add() or risk_armed:
		return
	if options.size() < 2:
		return
	next_kind = options[posmod(options.find(next_kind) + direction, options.size())]
	more_focus = true
	AudioManager.play("click", -10.0)
	queue_redraw()


func _can_add() -> bool:
	return not closed_book and not reserved_next and shift_number < B.MAX_SHIFTS


func projection(again: bool) -> Dictionary:
	# Future Hanbit bonuses aren't earned yet. Quote the guaranteed rate.
	var amount := week_total + (B.wage(next_kind, _next_passes()) if again else 0)
	var pending := [{"kind": kind, "sorted": boxes.size()}]
	if again:
		pending.append({"kind": next_kind, "sorted": B.load_size(next_kind, _next_passes(), kind, returns)})
	return B.forecast(shift_number + int(again), amount, routine, pending)


func _finish(again := false) -> void:
	if phase != "done":
		return
	if again and _can_add() and projection(true).risk:
		if not risk_armed:
			risk_armed = true
			risk_frame = Engine.get_process_frames()
			more_focus = false
			queue_redraw()
			return
		# A held trigger, the release click, or South on the default button
		# cannot confirm a lethal shift. Require a deliberate second action.
		if not more_focus and Engine.get_process_frames() - risk_frame < 18:
			return
	phase = "closed"
	if again and _can_add():
		_shift_room = "" # The next shift takes over this room without restarting the same track.
	else:
		_close_shift_audio()
	ControllerHints.reset_major_input_state()
	active = false
	set_process_input(false)
	hide()
	name = "ShiftClosed"
	queue_free()
	completed.emit(index, returns, again and _can_add())


# Recovery saves without a grade get one refresher. Opening help, a
# calendar reservation, and an abandoned load never count as a lesson.
func _already_taught() -> bool:
	if kind == "duty" and B.passes() in [0, 2, 6, 12]:
		return false
	for w in range(GameState.turn, 0, -1):
		var key := str(w)
		var rows: Array = GameState.flags.get(B.COVER, {}).get(key, []).duplicate()
		for ledger in [B.BASE_WORK, B.WORK]:
			var row: Dictionary = GameState.flags.get(ledger, {}).get(key, {})
			if not row.is_empty(): rows.append(row)
		for entry in rows:
			if B.trade(str(entry.get("kind", ""))) == B.trade(kind) and int(entry.get("grade", -1)) == level:
				return true
	return false


func _lesson_key() -> String:
	return ("crew" + str(board.day.year - 1)) if board != null else (B.trade(kind) + str(lesson))


func _help_input(event: InputEvent) -> bool:
	if (phase != "idle" and board == null) or dragging:
		return false
	var toggle := ControllerHints.details_pressed(event)
	if reading and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		toggle = true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point := _point(get_global_transform_with_canvas().affine_inverse() * event.position)
		var hit := (RESUME if reading else HELP_RECT).has_point(point)
		if event.pressed:
			guide_down = hit
		elif guide_down:
			guide_down = false
			toggle = hit
			if not hit: return true
		if guide_down: return true
	if toggle:
		reading = not reading
		guide_down = false
		stick = Vector2.ZERO
		if board != null: board.pressed = -1
		AudioManager.play("click", -9.0)
		queue_redraw()
		return true
	return reading


func _help_link() -> void:
	draw_rect(HELP_RECT, INK.lerp(GOLD, 0.13))
	draw_rect(HELP_RECT, GOLD.darkened(0.35), false, 1.5)
	_text("[%s]  %s" % [ControllerHints.north(), D.word("guide")], 70, 52, 153, 19, GOLD)


func _draw_guide() -> void:
	var crew := board != null
	var stage: int = int(board.day.year) - 1 if crew else lesson
	var prefix := "crew" if crew else B.trade(kind)
	var title := D.word("stage%d" % (stage + 1)) if crew else B.phrase(kind)
	draw_rect(Rect2(Vector2.ZERO, PAGE), Color(INK, 0.87))
	draw_rect(Rect2(103, 66, 1074, 665), INK)
	draw_rect(Rect2(103, 66, 1074, 665), GOLD.darkened(0.33), false, 2)
	_text(D.word("guide") + "     /     " + title, 156, 143, 974, 30, GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)
	for n in range(stage + 1):
		var y := 208 + n * 72
		if n == stage: draw_rect(Rect2(140, y - 38, 1000, 58), INK.lerp(GOLD, 0.13))
		_text("%02d" % (n + 1), 151, y, 66, 21, GOLD)
		_text(D.word(prefix + str(n)), 228, y, 885, 23, PAPER, HORIZONTAL_ALIGNMENT_LEFT, n == stage)
	if kind == "duty" and level and not crew:
		_text(D.word("audit%d" % level), 149, 504, 982, 22, GOLD)
		_text(D.word("skillRule"), 149, 542, 982, 19, PAPER)
	var key := "safe" if crew else ("deskRule" if kind == "duty" else ("skillRule" if level else "firstRule"))
	_text(D.word(key), 149, 578, 982, 22, MINT)
	draw_rect(RESUME, GOLD)
	_text("[%s]   %s" % [ControllerHints.confirm_keys(), D.word("again")], RESUME.position.x + 5, 670, RESUME.size.x - 10, 22, INK, HORIZONTAL_ALIGNMENT_CENTER, true)


func _coach() -> void:
	if index >= boxes.size() or not coaching: return
	var audit := kind == "duty" and level and index == 1
	var change := B.trade(kind) == "cover" and level == 4 and index == 2
	if index > 0 and not wrong and not change and not audit: return
	var tip := D.word("audit%d" % level) if audit else D.word(_lesson_key())
	var action := "[%s]  " % ControllerHints.confirm_keys()
	var item: Dictionary = boxes[index]
	var detail := ""
	if kind == "delivery":
		detail = _first_stop()
	elif kind == "duty":
		detail = item.proof + "     →     " + action + B.line("approve" if item.target == 0 else "review")
	elif kind in ["store", "day"]:
		detail = action + B.phrase("scan") if not held else ("←  →    " + action + B.phrase("sell" if item.target == 0 else "discard"))
	else:
		detail = ("" if held else action + B.phrase("take") + "     ") + "←  →    " + action + CODE[item.target] + "   " + B.phrase(LABEL[item.target])
	draw_rect(Rect2(0, 663, 1280, 137), INK)
	_text(D.word("recheck" if wrong else ("guide" if index else "sample")) + "      " + tip, 55, 699, 1170, 22, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	if level and kind not in ["delivery", "duty"]:
		_text(_rule(), 55, 736, 1170, 20, PAPER)
	_text(detail, 60, 775 if level and kind not in ["delivery", "duty"] else 754, 1160, 22, MINT, HORIZONTAL_ALIGNMENT_CENTER, true)


func _rule() -> String:
	return boxes[index].get("rule", "")


func _first_stop() -> String:
	return ""


func _can_dispatch() -> bool:
	return not risk_armed and dispatch_plan.is_empty() and D.available(GameState.turn, kind)


func _open_board() -> void:
	board = BOARD.new()
	board.setup(D.offer(GameState.turn, kind))
	finish_down = false
	more_down = false
	picker_down = 0
	crew_down = false
	more_focus = false
	AudioManager.play("click", -9.0)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if not (event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	# This surface consumes the event before the autoload receives it.
	ControllerHints.track_input_source(event)
	get_viewport().set_input_as_handled()
	# Keep the trigger release even while the next load is entering under a fade.
	var major := ControllerHints.major_direction(event)
	if not active or SceneTransition.card_blocks_input() or event.is_echo():
		return
	if _help_input(event): return
	if board != null:
		var point := Vector2.ZERO
		if event is InputEventMouse:
			point = _point(get_global_transform_with_canvas().affine_inverse() * event.position)
		var outcome: int = board.handle(event, point, major)
		if outcome > 0:
			dispatch_plan = board.plan.duplicate()
			dispatch_cash = board.result.cash
			pay += dispatch_cash
			week_total += dispatch_cash
			AudioManager.play_varied("box_land", -3.0)
		if outcome != 0:
			board = null
			stick = Vector2.ZERO
			crew_down = false
		queue_redraw()
		return
	if phase == "done" and _can_dispatch() and ControllerHints.secondary_pressed(event):
		_open_board()
		return
	if phase == "done" and _can_add() and not risk_armed and major == 1:
		_finish(true)
		return
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			return
		var was_idle := stick == Vector2.ZERO
		stick[event.axis] = 0.0 if absf(event.axis_value) < (0.65 if was_idle else 0.35) else event.axis_value
		if phase in ["idle", "done"] and was_idle and stick != Vector2.ZERO and not dragging:
			if stick.x:
				_move(1 if stick.x > 0.0 else -1)
			else:
				_vertical(1 if stick.y > 0.0 else -1)
		return
	if phase not in ["idle", "done"]:
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		if not dragging:
			_vertical(1 if event.is_action_pressed("ui_down") else -1)
		return
	if phase == "idle" and _service_input(event):
		return
	if event is InputEventMouse:
		var at := _point(get_global_transform_with_canvas().affine_inverse() * event.position)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if phase == "done":
				if event.pressed:
					crew_down = _can_dispatch() and CREW_AREA.has_point(at)
				elif crew_down:
					crew_down = false
					if _can_dispatch() and CREW_AREA.has_point(at):
						_open_board()
					return
				var leave := LEAVE if _can_add() else EXIT
				var arrow := -1 if PREV_JOB.has_point(at) else (1 if NEXT_JOB.has_point(at) else 0)
				if event.pressed:
					picker_down = arrow
					finish_down = leave.has_point(at)
					more_down = _can_add() and MORE.has_point(at) and (not risk_armed or Engine.get_process_frames() - risk_frame >= 18)
				else:
					if picker_down != 0 and picker_down == arrow:
						_select_next(arrow)
					elif finish_down and leave.has_point(at):
						_finish()
					elif more_down and _can_add() and MORE.has_point(at):
						_finish(true)
					picker_down = 0
					finish_down = false
					more_down = false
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
	finish_down = false
	more_down = false
	picker_down = 0
	if event.is_action_pressed("ui_accept"):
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


func _vertical(direction: int) -> void:
	if phase == "done":
		_select_next(direction)


func _service_input(_event: InputEvent) -> bool:
	return false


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
		guide_down = false
		crew_down = false
		if board != null:
			board.pressed = -1
			board.stick = Vector2.ZERO
		finish_down = false
		more_down = false
		picker_down = 0
		stick = Vector2.ZERO
		risk_armed = false
		more_focus = false
		active = false
		release_needed = true
		queue_redraw()


func _text(value: String, x: float, y: float, width: float, px: int, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER, bold := false) -> void:
	var font := FontKit.ui_semibold() if bold else FontKit.ui_regular()
	value = ControllerHints.legend(value)
	while px > 14 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	draw_string(font, Vector2(x, y), value, align, width, px, tint)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	draw_set_transform((size - PAGE * _zoom()) * 0.5, 0, Vector2.ONE * _zoom())
	draw_texture_rect(floor_art, Rect2(Vector2.ZERO, PAGE), false, PAPER.lightened(0.5))
	draw_rect(Rect2(0, 0, 1280, 93), Color(INK, 0.90))
	draw_rect(Rect2(0, 660, 1280, 140), Color(INK, 0.87))
	if reading:
		_draw_guide()
		return
	if board != null:
		board.paint(self)
		_help_link()
		return
	var job := B.phrase(kind)
	var amount := B.phrase("assigned") % B.won(pay)
	if level > 0:
		job += "   /   " + D.word("grade") % (level + 1)
		amount += "   + " + B.won(B.premium(kind, level, returns))
	if phase not in ["done", "rest"]:
		_help_link()
	_text(job, 246, 56, 300, 23, PAPER, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(amount, 554, 55, 359, 21, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("%s   %02d / %02d" % [B.phrase("progress" if kind in ["store", "day", "delivery", "duty"] else "job"), index, boxes.size()], 932, 55, 266, 22, PAPER, HORIZONTAL_ALIGNMENT_RIGHT, true)
	draw_rect(Rect2(76, 78, 1128, 3), METAL.darkened(0.45))
	draw_rect(Rect2(76, 78, 1128.0 * index / boxes.size(), 3), GOLD)
	if _draw_service():
		_coach()
		if phase == "done":
			_draw_receipt()
		return
	for lane in lanes:
		_draw_cart(lane)
	draw_rect(Rect2(0, 423, 1280, 246), INK.lightened(0.04))
	var shift := 0
	if not reduced and phase == "enter":
		shift = roundi(38.0 * progress)
	for j in range(-2, 35):
		var x := j * 38 + shift
		for band in 16:
			var lum := 0.10 + 0.24 * sin(PI * (float(band) / 16.0))
			draw_rect(Rect2(x + band * 2, 433, 2.2, 216), Color(lum, lum + 0.01, lum + 0.016))
		draw_rect(Rect2(x + 9, 433, 2, 216), Color(METAL, 0.48))
	for j in 16:
		var tint := Color(0.03, 0.02, 0.015, (16 - j) * 0.036)
		draw_rect(Rect2(0, 433 + 4 * j, 1280, 4), tint)
		draw_rect(Rect2(0, 644 - 4 * j, 1280, 4), tint)
		draw_rect(Rect2(j * 21, 433, 21, 216), tint)
		draw_rect(Rect2(1259 - j * 21, 433, 21, 216), tint)
	for y in [424, 648]:
		draw_rect(Rect2(0, y, 1280, 13), METAL.darkened(0.12))
		draw_rect(Rect2(0, y, 1280, 3), PAPER.darkened(0.25))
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
		_text(item.get("rule", B.phrase(tip)), 48, 716, 1184, 24, RED if wrong else PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
		var hint := "[%s]  %s     ·     ←   →     ·     [%s]  %s" % [ControllerHints.south(), B.phrase("take"), ControllerHints.south(), B.phrase("put")]
		hint += "     ·     " + ("[%s]  %s" % [ControllerHints.east(), B.phrase("return")] if held else B.phrase("drag"))
		_text(hint, 48, 760, 1184, 19, GOLD)
	_coach()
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
		draw_circle(Vector2(wheel, y + 249), 13, INK)
		draw_circle(Vector2(wheel, y + 249), 6, METAL.darkened(0.12))
	draw_rect(Rect2(x - 2, y + 250, w + 4, 14), Color(Color.BLACK, 0.45))
	draw_rect(r, Color(INK, 0.61))
	for j in range(14, int(w), 19):
		draw_line(Vector2(x + j, y + 65), Vector2(x + j, y + 237), Color(INK, 0.78), 3)
		draw_line(Vector2(x + j, y + 65), Vector2(x + j, y + 237), Color(PAPER, 0.46), 1)
	draw_rect(Rect2(x, y, w, 66), tint if lit else tint.darkened(0.72))
	var ink := INK if lit else tint
	_text(CODE[i], x + 14, y + 42, 64, 21, ink, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase(LABEL[i]), x + 64, y + 42, w - 116, 25, ink, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text("%02d" % counts[i], x + w - 51, y + 41, 35, 18, ink)
	var cw := (w - 38) / 3.0
	for j in mini(counts[i], 12):
		var a := x + 15 + (cw + 4) * (j % 3)
		var b := y + 192 - 40 * (j / 3)
		draw_rect(Rect2(a, b, cw, 38), KRAFT.lightened(0.12).lightened((j % 3) * 0.08))
		draw_rect(Rect2(a, b + 31, cw, 7), Color(KRAFT.darkened(0.6), 0.5))
		draw_rect(Rect2(a + cw * 0.43, b, 12, 31), TAPE)
		draw_rect(Rect2(a, b, cw, 2), TAPE.lightened(0.2))
		draw_rect(Rect2(a + 5, b + 8, 17, 13), PAPER)
	draw_rect(Rect2(x, y + 231, w, 11), METAL)
	for side in [x, x + w - 6]:
		draw_rect(Rect2(side, y, 6, 242), METAL.darkened(0.15))
		draw_rect(Rect2(side + 2, y, 2, 242), METAL.lightened(0.38))
	for dx in [15, w - 15]:
		for dy in [10, 56, 236]:
			draw_circle(Vector2(x + dx, y + dy), 3, METAL)
			draw_circle(Vector2(x + dx, y + dy), 1.5, INK.lightened(0.07))
	draw_rect(r, GOLD if lit else METAL, false, 5 if lit else 2)
	if lit:
		draw_rect(r.grow(7), GOLD, false, 2)


func _draw_box(pos: Vector2, item: Dictionary, s: float) -> void:
	var zoom := _zoom()
	draw_set_transform((size - PAGE * zoom) * 0.5 + pos * zoom, 0, Vector2.ONE * zoom * s)
	var rect := Rect2(-144, -88, 288, 167)
	for edge in 10:
		draw_rect(Rect2(-140, -78, 293, 185).grow(edge * 2), Color(INK, 0.085))
	draw_rect(Rect2(-144, -80, 288, 175), KRAFT.darkened(0.15))
	draw_rect(rect, KRAFT.lightened(0.2))
	for j in range(-87, 78, 4):
		draw_line(Vector2(-143, j), Vector2(143, j), Color(KRAFT, 0.12), 1)
	draw_rect(Rect2(-27, -88, 54, 183), TAPE)
	draw_line(Vector2(0, -88), Vector2(0, 94), Brand.GOLD_ON_PAPER, 1)
	draw_rect(rect, TAPE.lightened(0.12), false, 2)
	for n in 12:
		draw_line(Vector2(-142, -86 + n), Vector2(141, -86 + n), Color(0.99, 0.84, 0.60, 0.16 - 0.013 * n), 1.0)
		draw_line(Vector2(-142, 78 - n), Vector2(141, 78 - n), Color(0.10, 0.05, 0.01, 0.26 - 0.021 * n), 1.0)
	draw_rect(Rect2(-115, -62, 230, 118), Color(INK, 0.38))
	draw_rect(Rect2(-118, -65, 230, 118), PAPER.lightened(0.22))
	_text(CODE[item.address], -106, -18, 73, 26, INK, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase(LABEL[item.address]), -27, -17, 127, 32, INK, HORIZONTAL_ALIGNMENT_RIGHT, true)
	draw_line(Vector2(-105, -4), Vector2(99, -4), INK, 1.5)
	for i in 35:
		var width := 1 if (int(item.serial) >> (i % 11)) & 1 else 3
		draw_rect(Rect2(-103 + 3 * i, 8, width, 29), INK)
	_text(str(item.serial), 5, 31, 94, 18, INK)
	if item.target == 3 or item.heavy:
		draw_rect(Rect2(-84, 46, 168, 37), Color("#8e2828") if item.target == 3 else INK)
		_text(B.phrase("fragile" if item.target == 3 else "weight"), -78, 72, 156, 21, PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
	draw_set_transform((size - PAGE * zoom) * 0.5, 0, Vector2.ONE * zoom)


func _draw_service() -> bool:
	return false


func _closing_line() -> String:
	if kind == "regular" and not returns:
		return B.phrase("repeat")
	if kind in ["intro", "night"]:
		return B.phrase("first_end" if kind == "intro" else "night_end")
	return B.phrase("retry_end" if returns else "clean_end")


func _next_passes() -> int:
	return B.passes() + int(kind == "duty" and correct >= boxes.size() - 1)


func _forecast_row(label: String, current: String, following: String, y: int, alert := false, current_alert := false) -> void:
	_text(label, 260, y, 244, 18, METAL.lightened(0.48), HORIZONTAL_ALIGNMENT_LEFT)
	_text(current, 510, y, 228, 20, RED if current_alert else PAPER, HORIZONTAL_ALIGNMENT_RIGHT, true)
	if _can_add():
		_text(following, 763, y, 253, 20, RED if alert else GOLD, HORIZONTAL_ALIGNMENT_RIGHT, true)


func _progress_text() -> String:
	if kind == "duty":
		return D.word("bonus") % B.won(skill_pay) if level else ""
	var result := B.practice(kind, kind, returns)
	if result.clean < B.CLEAN_REQUIRED:
		return B.phrase("practice") % [result.clean, B.CLEAN_REQUIRED]
	if level > 0:
		return D.word("grade") % (level + 1) + "   ·   " + D.word("bonus") % B.won(skill_pay)
	if result.recheck:
		return B.phrase("recount")
	return B.phrase("fast_" + B.trade(kind))


func _draw_receipt() -> void:
	draw_rect(Rect2(0, 0, 1280, 800), Color(INK, 0.8))
	var paper := Rect2(212, 45, 856, 708)
	draw_rect(paper, Color(INK, 0.99))
	draw_rect(paper, GOLD.darkened(0.26), false, 2)
	_text(B.phrase("finish") + "    /    " + B.phrase(kind), 255, 98, 540, 25, PAPER, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase("weekly") % [shift_number, B.MAX_SHIFTS], 797, 98, 221, 18, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(256, 119), Vector2(1024, 119), Brand.GOLD_ON_PAPER, 1)
	_text("+" + B.won(pay), 253, 176, 358, 36, GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(B.phrase("work_total") % B.won(week_total), 615, 171, 403, 22, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	if _can_dispatch() or not dispatch_plan.is_empty():
		var detail := _progress_text()
		if level > 0:
			detail = D.word("bonus") % B.won(skill_pay) + "   ·   " + D.word("errors") % returns
		_text(detail, 253, 216, 770, 19, MINT)
		if not dispatch_plan.is_empty():
			_text(D.word("done") % B.won(dispatch_cash), 252, 269, 776, 20, GOLD)
		else:
			var day := D.offer(GameState.turn, kind)
			var title := D.word("open") % [day.year, D.word("stage%d" % day.year)]
			draw_rect(CREW_AREA, GOLD.darkened(0.77))
			draw_rect(CREW_AREA, GOLD if day.new else METAL, false, 1)
			_text("[" + ControllerHints.west() + "]    " + title, 252, 268, 776, 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
	else:
		draw_multiline_string(FontKit.ui_regular(), Vector2(255, 215), _closing_line(), HORIZONTAL_ALIGNMENT_CENTER, 770, 19, 2, PAPER)
		_text(_progress_text(), 254, 269, 772, 18, MINT)
	var now := projection(false)
	var after := projection(true) if _can_add() else now
	draw_rect(Rect2(241, 290, 798, 193), INK.lerp(PAPER, 0.052))
	_forecast_row(B.phrase("estimate"), B.phrase("so_far"), B.phrase("one_more"), 323)
	_forecast_row(B.phrase("health_week") % GameState.health, str(now.health), str(after.health), 369, after.health <= 15)
	_forecast_row(B.phrase("week_stress"), "+%d" % now.stress, "+%d" % after.stress, 413)
	_forecast_row(B.phrase("month_left"), B.won(now.left), B.won(after.left), 457, after.left < 0, now.left < 0)
	if _can_add():
		var passed := _next_passes()
		if not risk_armed and options.size() > 1:
			for r in [PREV_JOB, NEXT_JOB]:
				draw_rect(r, INK.lerp(PAPER, 0.15))
				draw_rect(r, GOLD.darkened(0.48), false, 2)
				_text("↑" if r == PREV_JOB else "↓", r.position.x, 543, r.size.x, 25, GOLD)
		_text(B.phrase(next_kind) + "    ·    " + B.quote_pay(next_kind, passed, kind, returns), 366, 526, 548, 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER, true)
		if not risk_armed:
			var qty := B.load_size(next_kind, passed, kind, returns)
			if next_kind == "early":
				_text(B.phrase("early_" + B.evening(GameState.turn)) % qty, 323, 560, 634, 17, PAPER)
			else:
				var effort := B.effort(next_kind, qty)
				_text(B.phrase("load") % qty, 368, 559, 222, 16, PAPER)
				_text(Readout.word("effort"), 592, 559, 99, 15, Readout.MUTED)
				_text(Readout.title("hp") + " " + Readout.pips(effort.x), 695, 559, 106, 15, Readout.GAIN)
				_text(Readout.title("mind") + " " + Readout.pips(effort.y), 805, 559, 108, 15, Readout.COOL)
	elif shift_number >= B.MAX_SHIFTS:
		_text(B.phrase("limit"), 256, 544, 768, 21, GOLD)
	else:
		_text(B.phrase("next_job" if reserved_next else "finish"), 256, 544, 768, 21, GOLD)
	var hint := "budget_note"
	if risk_armed:
		hint = "confirm_risk"
	elif now.risk or after.risk:
		hint = "fatal" if now.risk else "overwork"
	elif now.short:
		hint = "missing_week"
	elif mini(now.health, after.health) <= 15:
		hint = "low"
	var side := not GameState.current_job.is_empty() and hint == "budget_note"
	var note := B.EVENINGS.line("extraHint") if side else B.phrase(hint)
	if hint == "budget_note" and GameState.turn <= 48 and _can_add() and not reserved_next:
		if kind == "intro":
			note = B.phrase("intro_extra")
		elif now.left < 0 and after.left > now.left:
			note = B.phrase("cover_extra") if after.left >= 0 else B.phrase("short_extra") % [B.won(-now.left), B.won(-after.left)]
	_text(note, 249, 616, 782, 19, RED if hint != "budget_note" else METAL.lightened(0.44))
	_exit_button(LEAVE if _can_add() else EXIT, B.phrase("next_job" if reserved_next else "clock"), not more_focus)
	if _can_add():
		var more := B.phrase("risk_yes") if risk_armed else B.phrase("more") + "  [" + ControllerHints.trigger_r() + "]"
		_exit_button(MORE, more, more_focus)


func _exit_button(area: Rect2, text: String, focused: bool) -> void:
	draw_rect(area, GOLD if focused else INK.lerp(PAPER, 0.17))
	draw_rect(area, GOLD if focused else GOLD.darkened(0.48), false, 2)
	_text(text + ("  [" + ControllerHints.south() + "]" if focused else ""), area.position.x + 8, area.position.y + 39, area.size.x - 16, 20, INK if focused else PAPER, HORIZONTAL_ALIGNMENT_CENTER, true)
