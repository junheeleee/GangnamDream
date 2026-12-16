extends ColorRect
## Private stand. Owns a playback clock and two cursors into completed starts.
## It never asks the race model to simulate or the table to alter the ticket.
const Study := preload("res://systems/RaceStudy.gd")
const HR := preload("res://systems/HorseRace.gd")
const HW := preload("res://systems/HorseWorld.gd")
const Oval := preload("res://scenes/ui/RaceOval.gd")
const Sheet := preload("res://scenes/ui/CasinoSheet.gd")
const Read := preload("res://scenes/ui/StatusReadout.gd")
const INK := Read.Brand.INK
const GOLD := Read.Brand.GOLD
const PAPER := Read.Brand.PAPER
const WIDTH := 552
const REEL_H := 188
const RAIL_START := 850
var _desk: Control
var _host: Control
var _host_input: bool
var _host_unhandled: bool
var _oval := Oval.new()
var _cols: Array[Dictionary] = []
var _rows := [[], [], []]
var _at := 0.0
var _duration := 0.0
var _playing := false
var _slow := false
var _from_bend := true
var _actions: Array[Button] = []
var _hint: Label
var _muted_motion: bool


static func word(key: String) -> String:
	return Sheet.line("study_" + key)


func open_on(host: Control, first: int, second: int) -> void:
	name = "RaceLounge"
	_host = host
	_host_input = host.is_processing_input()
	_host_unhandled = host.is_processing_unhandled_input()
	host.set_process_input(false)
	host.set_process_unhandled_input(false)
	host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = INK
	z_index = 200
	_muted_motion = SaveManager.get_setting("reduce_motion", SaveManager.get_setting("reduced_motion", false))
	_oval.reduce_motion = _muted_motion
	_oval.font = host._font_bold
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_desk = Control.new()
	_desk.custom_minimum_size = Vector2(1184, 774)
	center.add_child(_desk)
	_block(Rect2(0, 0, 1184, 774), INK.lerp(host._lounge_ink(), 0.52))
	_block(Rect2(0, 0, 1184, 3), GOLD)
	_text(Rect2(30, 14, 545, 44), word("title"), 30, PAPER, true)
	var card: Dictionary = host._race
	var today := "%s   /   %d m   ·   %s   ·   %s" % [word("today"), int(card.distance),
		HW.track_name(card.track_i), host.day_text(card.weather)]
	_text(Rect2(584, 15, 568, 42), today, 20, GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var gate: int = card.scout_gate
	_block(Rect2(28, 64, 1128, 39), INK.lerp(GOLD, 0.14))
	_text(Rect2(44, 64, 195, 39), word("private"), 17, GOLD, true)
	_text(Rect2(244, 64, 220, 39), "%s  %s" % [host._bib(gate), host._horse_name(card.horses[gate])], 19, host._silk(gate), true)
	_text(Rect2(468, 64, 676, 39), word(card.scout_note), 18, PAPER)
	var body := Control.new()
	_desk.add_child(body)
	body.position.y = 42
	body.size = Vector2(1184, 732)
	_desk = body
	_build_column(0, first)
	_build_column(1, second)
	var labels := ["start", "bend", "play", "speed", "back"]
	var calls := [_cue.bind(false), _cue.bind(true), _toggle, _speed, _leave]
	for i in labels.size():
		var btn := _button(Rect2(28 + 228 * i, 624, 216, 52), word(labels[i]), calls[i], 2)
		_actions.append(btn)
	_hint = _text(Rect2(28, 685, 1128, 33), "", 17, Read.MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	ControllerHints.input_mode_changed.connect(_captions.unbind(2))
	_cue(true, not _muted_motion)
	_rows[0][1].grab_focus()


func _block(bounds: Rect2, fill: Color) -> ColorRect:
	var node := ColorRect.new()
	_desk.add_child(node)
	node.position = bounds.position
	node.size = bounds.size
	node.color = fill
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return node


func _text(bounds: Rect2, value: String, px: int, ink: Color, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := UIStyle.make_label(value, px, ink.to_html(), bold, align)
	_desk.add_child(node)
	node.position = bounds.position
	node.size = bounds.size
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return node


func _button(bounds: Rect2, value: String, action: Callable, row: int) -> Button:
	var btn := Button.new()
	var fill: Color = _host._lounge_ink()
	_host._style(btn, fill.lerp(PAPER, 0.10 if row < 2 else 0.15).to_html(false), INK.lerp(GOLD, 0.36).to_html(false))
	var ring := btn.get_theme_stylebox("focus").duplicate() as StyleBoxFlat
	ring.set_border_width_all(3)
	ring.bg_color = INK.lerp(GOLD, 0.32)
	ring.border_color = GOLD
	UIStyle.override_stylebox(btn, "focus", ring)
	# A stationary mouse must not look like a second pad cursor.
	UIStyle.override_stylebox(btn, "hover", btn.get_theme_stylebox("normal"))
	btn.focus_mode = FOCUS_ALL
	btn.focus_entered.connect(_captions)
	btn.pressed.connect(action)
	btn.mouse_entered.connect(func():
		if not btn.disabled and not ControllerHints.is_pad_active():
			btn.grab_focus())
	_desk.add_child(btn)
	btn.position = bounds.position
	btn.size = bounds.size
	btn.text = value
	_rows[row].append(btn)
	return btn


func _build_column(side: int, gate: int) -> void:
	var x := 28 + side * 576
	_block(Rect2(x, 72, WIDTH, 532), INK.lerp(PAPER, 0.09))
	var col := {"gate": gate, "index": 0, "skip": 0.0}
	_cols.append(col)
	col.accent = _block(Rect2(x, 72, WIDTH, 3), PAPER)
	col.nameplate = _text(Rect2(x+70, 75, WIDTH-140, 34), "", 22, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	col.market = _text(Rect2(x+70, 107, WIDTH-140, 28), "", 17, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	col.screen = _block(Rect2(x, 136, WIDTH, REEL_H), INK)
	col.screen.clip_contents = true
	col.screen.draw.connect(_project.bind(side))
	col.caption = _text(Rect2(x+66, 334, WIDTH-132, 44), "", 18, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER)
	col.arrows = []
	for direction in [-1, 1]:
		var left := x + (10 if direction < 0 else WIDTH - 62)
		var arrow := "◀" if direction < 0 else "▶"
		_button(Rect2(left, 82, 52, 48), arrow, _move_horse.bind(side, direction), 0)
		col.arrows.append(_button(Rect2(left, 334, 52, 44), arrow, _move_race.bind(side, direction), 1))
	_block(Rect2(x+18, 388, WIDTH-36, 1), Read.LINE)
	col.form = _text(Rect2(x+18, 396, WIDTH-36, 33), "", 19, PAPER, true)
	col.rider = _text(Rect2(x+18, 431, WIDTH-36, 34), "", 18, Read.COOL)
	_block(Rect2(x+18, 480, WIDTH-36, 107), INK.lerp(GOLD, 0.14))
	col.heading = _text(Rect2(x+32, 487, WIDTH-64, 30), word("scout"), 17, GOLD, true)
	col.note = _text(Rect2(x+32, 519, WIDTH-64, 62), "", 19, PAPER)
	col.note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_select(side, gate)


func _select(side: int, gate: int) -> void:
	var col := _cols[side]
	col.gate = gate
	var h: Dictionary = _host._race.horses[gate]
	var surface: int = _host._race.track_i
	var silk: Color = _host._silk(gate)
	col.accent.color = silk
	UIStyle.override_color(col.nameplate, "font_color", silk)
	col.nameplate.text = "%s  %s" % [word("current") % (gate + 1), _host._horse_name(h)]
	var band := str(h.get("price_band", ""))
	col.market.text = word("win_price") % float(h.odds)
	if not band.is_empty():
		col.market.text += "    ·    " + word(band)
	var finishes := Study.finishes(h.history, surface)
	col.form.text = "%s   ·   %s" % [word("form") % HW.track_name(surface),
		word("none") if finishes.is_empty() else "   ".join(finishes)]
	var day: Dictionary = _host._race
	var demanding: bool = day.weather in ["wind", "squall"] or surface == 2 or day.front >= 3
	col.rider.text = "%s  ★%d    /    %s" % [word("rider"), int(h.star_jockey), word(Study.partnership(h, demanding))]
	for arrow in col.arrows:
		arrow.disabled = h.history.size() < 2
	_select_race(side, Study.comparable(h.history, surface))


func _select_race(side: int, index: int) -> void:
	var col := _cols[side]
	col.index = index
	var card: Dictionary = _host._race
	var h: Dictionary = card.horses[col.gate]
	var row: Dictionary = {} if h.history.is_empty() else h.history[index]
	col.row = row
	col.film = Study.film_for(row)
	if row.is_empty():
		col.caption.text = Sheet.line("box_debut")
	else:
		var surface := Study.going(row)
		var going := HW.track_name(surface) if surface >= 0 else "—"
		col.caption.text = "%d/%d    ·    %d m    ·    %s    ·    %s" % [
			index+1, h.history.size(), int(row.dist), going, word("place") % [int(row.pos), int(row.n)]]
	var note := Study.report(h, row, col.film, card.track_i, card.front)
	col.note.text = word(note[0]) % note[1] if note.size() > 1 else word(note[0])
	col.screen.queue_redraw()


func _move_horse(side: int, direction: int) -> void:
	var gate := posmod(_cols[side].gate + direction, _host._race.horses.size())
	if gate == _cols[1-side].gate:
		gate = posmod(gate + direction, _host._race.horses.size())
	_select(side, gate)
	_cue(true, not _muted_motion)


func _move_race(side: int, direction: int) -> void:
	var col := _cols[side]
	var starts: int = _host._race.horses[col.gate].history.size()
	if starts > 1:
		_select_race(side, posmod(col.index + direction, starts))
		_cue(true, not _muted_motion)


func _cue(bend: bool, play := true) -> void:
	_duration = 0.0
	_at = 0.0
	_from_bend = bend
	for col in _cols:
		col.heading.text = word("scout")
		col.bend_seen = false
		if col.film.is_empty():
			continue
		col.skip = Study.seek(col.film, col.row.dist, RAIL_START) if bend else 0.0
		_duration = maxf(_duration, col.film.splits.back() - col.skip)
		col.screen.queue_redraw()
	_playing = play and _duration > 0
	_captions()


func _toggle() -> void:
	if _duration <= 0:
		return
	if _at >= _duration:
		_cue(_from_bend)
		return
	_playing = not _playing
	_captions()


func _speed() -> void:
	_slow = not _slow
	_captions()


func _captions() -> void:
	for i in 4:
		_actions[i].disabled = _duration <= 0
	_actions[2].text = ControllerHints.legend("[%s]  %s" % [ControllerHints.west(), word("pause" if _playing else "play")])
	_actions[3].text = "%s   ×%s" % [word("speed"), "0.5" if _slow else "1"]
	_actions[4].text = ControllerHints.legend("[%s]  %s" % [ControllerHints.east(), word("back")])
	var focus := get_viewport().gui_get_focus_owner()
	var arrow: int = _rows[0].find(focus)
	var key := "select"
	if arrow >= 0:
		key = "prev_horse" if arrow % 2 == 0 else "next_horse"
	else:
		arrow = _rows[1].find(focus)
		if arrow >= 0:
			var col := _cols[arrow / 2]
			var last: int = _host._race.horses[col.gate].history.size() - 1
			if arrow % 2 == 0:
				key = "oldest" if col.index == 0 else "prev_run"
			else:
				key = "newest" if col.index == last else "next_run"
		elif focus == _actions[4]:
			key = "back"
	var args := [ControllerHints.confirm_keys(), word(key)]
	if _duration > 0:
		args.append(ControllerHints.north())
		_hint.text = ControllerHints.legend(word("hint") % args)
	else:
		_hint.text = ControllerHints.legend(word("empty_hint") % args)


func _process(delta: float) -> void:
	if not _playing:
		return
	_at = minf(_duration, _at + delta * (0.5 if _slow else 1.0))
	for col in _cols:
		if not col.film.is_empty():
			if not col.bend_seen:
				var remaining := float(col.row.dist) * (1.0 - HR.progress(col.film, _at + col.skip))
				if remaining <= 600.0:
					col.heading.text = word(Study.bend_note(col.film, _host._race.track_i, remaining, _host._race.front))
					col.bend_seen = true
			col.screen.queue_redraw()
	if _at >= _duration:
		_playing = false
		_captions()


func _leave() -> void:
	if not visible:
		return
	hide()
	ControllerHints.suspend_table_stick(_host)
	_host.set_process_input(_host_input)
	_host.set_process_unhandled_input(_host_unhandled)
	queue_free()
	_host._render()


# Three short rows. A disabled history or an empty replay must never trap
# the cursor. Keep the host suspended even when switching input devices.
func _navigate(dx: int, dy: int) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	for row in _rows.size():
		var at: int = _rows[row].find(focus)
		if at < 0:
			continue
		if dx:
			for i in _rows[row].size():
				at = posmod(at + dx, _rows[row].size())
				var next: Button = _rows[row][at]
				if not next.disabled:
					next.grab_focus()
					return
		else:
			var x := focus.get_rect().get_center().x
			for step in range(1, 4):
				var target_row := posmod(row + dy * step, _rows.size())
				var target: Array = _rows[target_row]
				# Moving vertically within one panel should never jump
				# across to a different horse to find an enabled replay.
				if row == 0 and target_row == 1 and target[at].disabled:
					continue
				var nearest: Button
				for candidate: Button in target:
					if candidate.disabled:
						continue
					if not nearest or absf(candidate.get_rect().get_center().x - x) < absf(nearest.get_rect().get_center().x - x):
						nearest = candidate
				if nearest:
					nearest.grab_focus()
					return
	_rows[0][1].grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or event is InputEventMouse:
		return
	if event is InputEventJoypadMotion:
		# Reuse the host's neutral latch across open and close. Otherwise a
		# held stick repeats as a new press as soon as the owner changes.
		ControllerHints.route_table_stick(event, _host)
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		_leave()
	elif ControllerHints.secondary_pressed(event):
		_toggle()
	elif ControllerHints.details_pressed(event):
		_cue(true)
	elif event.is_action_pressed("ui_up"):
		_navigate(0, -1)
	elif event.is_action_pressed("ui_down"):
		_navigate(0, 1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_focus_prev"):
		_navigate(-1, 0)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_focus_next"):
		_navigate(1, 0)
	else:
		return
	get_viewport().set_input_as_handled()


func _project(side: int) -> void:
	var col := _cols[side]
	var view: Control = col.screen
	var film: Dictionary = col.film
	_oval.canvas = view
	if film.is_empty():
		# Today's colours are a still reference. No invented footage for
		# a debutant or for a save that predates measured split times.
		var runner: Dictionary = _host._race.horses[col.gate]
		var ink: Color = _host._silk(col.gate)
		var key := "no_start" if col.row.is_empty() else "no_film"
		view.draw_rect(Rect2(0, 0, WIDTH, 134), Oval.track_sand(_host._race.track_i).darkened(0.22))
		view.draw_rect(Rect2(0, 0, WIDTH, 78), Oval.track_turf().lerp(PAPER, 0.14))
		view.draw_line(Vector2(0, 59), Vector2(WIDTH, 59), Color(PAPER, 0.55), 3)
		for x in range(16, WIDTH, 80):
			view.draw_line(Vector2(x, 48), Vector2(x, 79), Color(PAPER, 0.5), 3)
		_oval.draw_side(_host.HORSE_TEX, runner, col.gate, ink, Vector2(147, 72), 175, 0)
		view.draw_rect(Rect2(280, 22, 250, 92), Color(INK, 0.89))
		_oval._label(Vector2(405, 49), word("today"), ink, 17)
		_oval._label(Vector2(405, 87), "%s   ·   %s" % [_host.day_text("family%d" % runner.family), HW.style_name(runner.style)], PAPER, 19)
		_oval._label(Vector2(WIDTH/2, 161), word(key), Read.MUTED, 18)
		_oval.canvas = null
		return
	var t := minf(float(film.splits.back()), _at + col.skip)
	var metres := float(col.row.dist) * HR.progress(film, t)
	var left := float(col.row.dist) - metres
	var silk: Color = _host._silk(col.gate)
	var going := Study.going(col.row)
	var area := Rect2(0, 36, WIDTH, REEL_H - 36)
	var ground: Color = Oval.track_sand(going)
	view.draw_rect(area, Oval.track_turf().lerp(PAPER, 0.12))
	var sand := Rect2(0, 94, WIDTH, REEL_H - 94)
	view.draw_rect(sand, ground)
	for i in 7:
		var y := 96 + i * 13
		view.draw_line(Vector2(0, y), Vector2(WIDTH, y), Color(INK, 0.085), 1.5)
	for i in 10:
		var x := fposmod(i * 60.0 - metres * 1.4, 600.0) - 15
		view.draw_line(Vector2(x, 40), Vector2(x, 96), Color(PAPER, 0.65), 3)
	for y in [47, 76]:
		view.draw_line(Vector2(0, y), Vector2(WIDTH, y), Color(PAPER, 0.78), 4)
	if going == 2:
		_oval._rain(area, t, film.weather == "squall")
	var foot := Vector2(WIDTH * 0.63, 145 + HR.bend_line(film, left) * 18.5)
	_oval._footprints(film, Rect2(0, 56, WIDTH, 116), foot, left, silk)
	view.draw_set_transform(foot, 0.0, Vector2(62, 5))
	view.draw_circle(Vector2.ZERO, 1, Color(INK, 0.35))
	view.draw_set_transform(Vector2.ZERO, 0)
	var h: Dictionary = _host._race.horses[col.gate]
	_oval.draw_side(_host.HORSE_TEX, h, int(film.gate), silk, foot - Vector2(0, 43), 152, metres)
	view.draw_rect(Rect2(0, REEL_H - 4, WIDTH * metres / float(col.row.dist), 4), silk)
	var data := "%s    ·    %s    ·    %s ★%d" % [word("then") % (int(film.gate)+1),
		_host.day_text(str(film.weather)), word("rider"), int(film.rider)]
	view.draw_string(_oval.font, Vector2(16, 25), data, HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 124, 17, PAPER)
	var remain: String = _host.day_text("finish") if left <= 0 else "%d m" % ceili(left)
	view.draw_string(_oval.font, Vector2(0, 25), remain, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH-16, 18, silk)
	_oval.canvas = null
