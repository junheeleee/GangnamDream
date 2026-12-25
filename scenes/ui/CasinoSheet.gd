extends ColorRect
## Modal above the current table. No hand is started while this is visible.
const Pin := preload("res://scenes/ui/EveningInsignia.gd")
const Words := preload("res://locale/casino_visit.json")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
const GOLD := Readout.Brand.GOLD
const PAPER := Readout.Brand.PAPER
var heading: Label
var body := VBoxContainer.new()
var back: Callable
var previous: Control
var controls: Array[Control] = []
var host_input := false
var host_unhandled := false


static func line(key: String) -> String:
	var row: Dictionary = Words.data[key]
	return LocaleManager.saved_story_line(str(row.get(LocaleManager.language, row.en)))


# Use the same notice for scripted visits and free time. The optional
# proceed action allows browsing rules and form without accepting a bet.
static func wager_notice(host: Node, barrier: int, proceed := Callable()) -> void:
	if not is_instance_valid(host):
		return
	var existing := host.get_node_or_null("CasinoSheet")
	if is_instance_valid(existing) and not existing.is_queued_for_deletion():
		return
	var sheet := new()
	sheet.show_on(host, "replay_title" if barrier > 0 else "wager_error", func(): pass)
	if barrier > 0:
		var w := barrier - 1
		var note_text := line("replay_week") % [2026 + floori(w / 48.0), 1 + floori((w % 48) / 4.0), 1 + w % 4]
		sheet.body.add_child(UIStyle.make_wrap_label(note_text, 20, PAPER.to_html()))
	else:
		sheet.note("no_stake", true)
	if proceed.is_valid():
		sheet.actions("enter", proceed)
	else:
		sheet.actions("", Callable(), "pin_ok")


static func accept_wager(host: Control) -> bool:
	var barrier := SaveManager.wager_barrier(true)
	if barrier != 0:
		wager_notice(host, barrier)
	return barrier == 0


# The practice room outlives the lobby and all six tables, including transitions
# to rules and result overlays. The marker has no input or focus target.
static func mark_practice(room: Control) -> void:
	var badge := PanelContainer.new()
	badge.name = "PracticeIndicator"
	room.add_child(badge)
	badge.z_index = 3000
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.beat_panel(badge, Readout.COOL, Vector4(18, 4, 18, 4))
	var label := UIStyle.make_label(line("mode"), 20, Readout.Brand.INK_HEX, true)
	label.clip_text = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(label)


func show_on(host: Node, title: String, cancel: Callable) -> void:
	name = "CasinoSheet"
	back = cancel
	previous = host.get_viewport().gui_get_focus_owner()
	host_input = host.is_processing_input()
	host_unhandled = host.is_processing_unhandled_input()
	host.set_process_input(false)
	host.set_process_unhandled_input(false)
	host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 200
	color = Color(0.015, 0.018, 0.025, 0.84)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	UIStyle.beat_panel(panel, Color(UIStyle.C_BG_PANEL), Vector4(32, 26, 32, 26))
	panel.add_child(body)
	body.custom_minimum_size.x = minf(652, get_viewport_rect().size.x - 100)
	UIStyle.apply_notice_spacing(body, 14)
	heading = UIStyle.make_wrap_label(line(title), 26, GOLD.to_html(), true)
	body.add_child(heading)
	body.add_child(HSeparator.new())


func note(key: String, alert := false) -> void:
	body.add_child(UIStyle.make_wrap_label(line(key), 19, (Readout.LOSS if alert else PAPER).to_html()))


func amount(key: String, value: int, ink := PAPER) -> Label:
	return Readout.field(body, line(key), Readout.won(value, key == "net"), ink, 22)


func _close(next: Callable) -> void:
	if not visible:
		return
	hide()
	var host := get_parent()
	host.set_process_input(host_input)
	host.set_process_unhandled_input(host_unhandled)
	if is_instance_valid(previous) and previous.is_visible_in_tree():
		previous.grab_focus()
	queue_free()
	next.call()


func _cancel() -> void:
	_close(back)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
	elif event is InputEventJoypadMotion:
		ControllerHints.route_table_stick(event, self)


func actions(key: String, yes: Callable, no := "leave", safe := true) -> void:
	var row := HBoxContainer.new()
	body.add_child(row)
	UIStyle.apply_notice_spacing(row, 12)
	for ok in [false, true]:
		if ok and key.is_empty():
			break
		var button := UIStyle.make_button(line(key if ok else no), UIStyle.C_BTN_ACTION if ok and key == "set" else UIStyle.C_BG_PANEL_ALT, 19)
		button.name = "Proceed" if ok else "Back"
		button.custom_minimum_size.y = 52
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_close.bind(yes) if ok else _cancel)
		row.add_child(button)
		controls.append(button)
	_focus_actions(safe)


func _focus_actions(safe: bool) -> void:
	for i in controls.size():
		var item := controls[i]
		var first := item.get_path_to(controls[0])
		var last := item.get_path_to(controls.back())
		item.focus_neighbor_top = first
		item.focus_neighbor_bottom = item.get_path_to(controls[1]) if i == 0 and controls[0] is HSlider else last
		item.focus_neighbor_left = item.get_path_to(controls[maxi(0,i-1)])
		item.focus_neighbor_right = item.get_path_to(controls[mini(controls.size()-1,i+1)])
		item.focus_next = item.get_path_to(controls[(i+1)%controls.size()])
		item.focus_previous = item.get_path_to(controls[i-1])
	controls[0 if safe else -1].grab_focus()


# Each row is one actual choice. A switch never buys a ticket.
func race_seats(host: Control, seats: Dictionary, current: String, choose: Callable, cancel: Callable) -> void:
	show_on(host, "stand", cancel)
	# The seat preview uses the same course and time of day as the live card.
	var center := get_child(0) as CenterContainer
	center.offset_right = -maxf(0, get_viewport_rect().size.x - body.custom_minimum_size.x - 140)
	var view := TextureRect.new()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(view, 0)
	var detail := UIStyle.make_wrap_label("", 18, PAPER.to_html())
	var preview := func(id: String):
		view.texture = host.seat_view(id)
		detail.text = line(id + "_detail")
	var cash := int(GameState.money)
	var bills := roundi(GameState.get_monthly_required_cash())
	amount("cash", cash)
	amount("bills", bills, Readout.MUTED)
	note("seat_arrival")
	var grid := GridContainer.new()
	grid.columns = 3
	UIStyle.apply_grid_spacing(grid, 16, 8)
	body.add_child(grid)
	grid.add_child(Control.new())
	for key in ["min_ticket", "left_ticket"]:
		_seat_value(grid, line(key), Readout.MUTED)
	for id: String in seats:
		var floor_price := int(seats[id][0])
		var row := UIStyle.make_button(("✓  " if current == id else "") + line(id), UIStyle.C_BG_PANEL_ALT, 19)
		row.custom_minimum_size = Vector2(182, 48)
		row.pressed.connect(_close.bind(choose.bind(id)))
		row.focus_entered.connect(preview.bind(id))
		row.mouse_entered.connect(func():
			if not ControllerHints.is_pad_active():
				row.grab_focus())
		grid.add_child(row)
		controls.append(row)
		_seat_value(grid, Readout.won(floor_price), GOLD)
		var left := cash - bills - floor_price
		_seat_value(grid, Readout.won(left), Readout.cash_color(left))
	body.add_child(detail)
	var leave := UIStyle.make_button(line("leave"), UIStyle.C_BG_PANEL_ALT, 19)
	leave.custom_minimum_size.y = 46
	leave.pressed.connect(_cancel)
	leave.focus_entered.connect(preview.bind(current))
	body.add_child(leave)
	controls.append(leave)
	for i in controls.size():
		var item := controls[i]
		item.focus_neighbor_top = item.get_path_to(controls[maxi(0, i - 1)])
		item.focus_neighbor_bottom = item.get_path_to(controls[mini(controls.size() - 1, i + 1)])
		item.focus_neighbor_left = item.get_path_to(item)
		item.focus_neighbor_right = item.get_path_to(item)
		item.focus_next = item.get_path_to(controls[(i + 1) % controls.size()])
		item.focus_previous = item.get_path_to(controls[i - 1])
	controls[0].grab_focus()


func _seat_value(grid: GridContainer, text: String, ink: Color) -> void:
	var label := UIStyle.make_label(text, 19, ink.to_html(), true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(label)


func ticket(host: Control, price: int, buy: Callable, cancel: Callable) -> void:
	show_on(host, "ticket_check", cancel)
	var bills := roundi(GameState.get_monthly_required_cash())
	var cash := int(GameState.money)
	amount("cash", cash)
	amount("ticket_cost", price, GOLD)
	amount("bills", bills, Readout.MUTED)
	var left := cash - price - bills
	amount("left_ticket", left, Readout.cash_color(left))
	actions("buy_ticket", buy)


func budget(host: Control, chosen: Callable, cancel: Callable) -> void:
	show_on(host, "budget", cancel)
	var cash := int(GameState.money)
	var bills := roundi(GameState.get_monthly_required_cash())
	amount("cash", cash)
	amount("bills", bills, Readout.MUTED)
	amount("headroom", cash - bills, Readout.cash_color(cash - bills))
	body.add_child(HSeparator.new())
	if cash < 1000:
		note("small")
		actions("", cancel)
		return
	var options: Array[int] = []
	for step: int in [1000, 5000, 10000, 30000, 50000, 100000, 200000, 500000, 1000000, 2000000, 5000000, 10000000, 30000000, 50000000, 100000000]:
		if step <= cash:
			options.append(step)
	var slider := HSlider.new()
	slider.name = "Limit"
	slider.max_value = options.size() - 1
	slider.step = 1
	slider.tick_count = options.size() if options.size() > 1 else 0
	slider.scrollable = false
	slider.custom_minimum_size.y = 36
	var amount_label := amount("cap", options[0], GOLD)
	var update := func(i: float):
		amount_label.text = Readout.won(options[int(i)])
		UIStyle.override_color(amount_label, "font_color", Readout.LOSS if options[int(i)] > cash - bills else GOLD)
	slider.value_changed.connect(update)
	slider.value = maxi(0, options.bsearch(mini(50000, cash-bills), false) - 1)
	body.add_child(slider)
	update.call(slider.value)
	controls.append(slider)
	note("policy")
	actions("set", func(): chosen.call(options[int(slider.value)]))
	slider.gui_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_accept"):
			slider.accept_event()
			controls.back().grab_focus())


func warning(host: Control, wallet, stake: int, after: int, over: bool, bills: bool, loan: bool, recovery: bool, yes: Callable) -> void:
	show_on(host, "spent" if over else ("beyond" if bills else ("borrowed" if loan else "pause")), func(): wallet.pending = false)
	amount("cap", wallet.row.limit)
	amount("net", wallet.row.net, Readout.cash_color(wallet.row.net))
	amount("risk", stake, GOLD)
	amount("left", after, Readout.LOSS if bills else PAPER)
	amount("bills", roundi(GameState.get_monthly_required_cash()), Readout.MUTED)
	if loan and (over or bills):
		note("borrowed", true)
	if recovery:
		note("recover", true)
	actions("approve", yes, "keep")


func souvenir(host: Control, id: String, done: Callable) -> void:
	show_on(host, "souvenir", done)
	var gold := id == Pin.F.GOLD
	var ink := GOLD if gold else Readout.COOL
	var display := PanelContainer.new()
	UIStyle.beat_panel(display, Readout.Brand.INK, Vector4.ZERO)
	display.custom_minimum_size.y = 176
	body.add_child(display)
	display.draw.connect(func():
		var center := display.size * .5
		for side in [-1,1]:
			display.draw_line(center + Vector2(side*98,0), center + Vector2(side*210,0), Color(ink,.36), 1.0)
		Pin.spade(display, center, 6.25, gold))
	var lines := [Pin.F.name_of(id), line("gold_pin" if gold else "silver_pin"), line("pin_room")]
	for i in lines.size():
		var label := UIStyle.make_wrap_label(lines[i], 25 if i == 0 else 19, (ink if i == 0 else PAPER).to_html(), i == 0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(label)
	actions("", done, "pin_ok")


func records(host: Control, book, restart: Callable) -> void:
	show_on(host, "trial_stats", func(): pass)
	heading.text += "   ·   " + line("reached" if book.reached_goal() else "goal")
	heading.text += "   ·   " + line("tries") % book.life.attempts
	body.custom_minimum_size.x = minf(824, get_viewport_rect().size.x - 100)
	var top := HBoxContainer.new()
	body.add_child(top)
	var net := int(book.current.balance) - int(book.START)
	Readout.field(top, line("current"), book.points(book.current.balance), PAPER, 22, true)
	Readout.field(top, line("profit"), book.points(net, true), Readout.sign_color(net), 22, true)
	Readout.field(top, line("all_best"), book.points(book.life.peak), GOLD, 22, true)
	body.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 5
	UIStyle.apply_grid_spacing(grid, 22, 11)
	body.add_child(grid)
	var header := ["game","this_run","profit","all_runs","best"]
	for name_key in header:
		_stat_cell(grid, line(name_key), GOLD)
	for id in book.GAMES:
		var run: Dictionary = book.current.games.get(id, {})
		var life: Dictionary = book.life.games.get(id, {})
		var change := int(run.get("net", 0))
		_stat_cell(grid, line(id), PAPER)
		_stat_cell(grid, _wins(run), PAPER)
		_stat_cell(grid, book.points(change, true), Readout.sign_color(change))
		_stat_cell(grid, _wins(life), Readout.MUTED)
		_stat_cell(grid, book.points(life.get("best", 0)), Readout.MUTED)
	if book.has_silver_pin():
		var row := Readout.row(body, 10)
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(34, 34)
		row.add_child(icon)
		icon.draw.connect(func(): Pin.spade(icon, icon.size * .5, 1.24, false))
		row.add_child(UIStyle.make_wrap_label(Pin.F.name_of(Pin.F.SILVER) + "   ·   " + line("pin_room"), 18, Readout.COOL.to_html()))
	note("stats_hint")
	if book.dirty:
		note("failed", true)
	actions("reset", restart)


func _stat_cell(grid: GridContainer, text: String, ink: Color) -> void:
	var label := UIStyle.make_label(text, 19, ink.to_html())
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if grid.get_child_count() % grid.columns == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(label)


func _wins(record: Dictionary) -> String:
	return "%d / %d" % [int(record.get("wins", 0)), int(record.get("rounds", 0))]

# Use the same brass inlay and cloth on the chip selector and live felt.
# This is drawn under the game controls and never becomes an input target.
static func cloth(private_room: bool) -> Color:
	var tint := UIStyle.C_ACCENT_RED if private_room else UIStyle.C_ACCENT_GREEN
	return Readout.Brand.INK.lerp(Color(tint), 0.19 if private_room else 0.16)


static func vip_mat(ctrl: Control, rect: Rect2) -> void:
	var velvet := cloth(true)
	ctrl.draw_rect(rect, velvet.darkened(0.38))
	ctrl.draw_rect(rect.grow(-4), velvet)
	ctrl.draw_rect(rect, GOLD, false, 2.0)
	ctrl.draw_rect(rect.grow(-6), Color(GOLD, 0.52), false, 1.0)
	# Short inlaid corner lines, outside both the cards and chip targets.
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := rect.get_center() + (rect.size * 0.5 - Vector2(6, 6)) * Vector2(x, y)
			var a := corner - Vector2(12 * x, 0)
			var b := corner - Vector2(0, 12 * y)
			ctrl.draw_line(a, b, GOLD, 1.4, true)
			ctrl.draw_circle(corner, 2.8, PAPER, true, -1, true)


const MatchCard := preload("res://systems/CasinoInvitation.gd")


func invitation(host: Control, launch: Callable) -> void:
	show_on(host, "vip_title", func(): pass)
	var record := MatchCard.record()
	# The three squares preserve the best finished card across invitations.
	var top := HBoxContainer.new()
	body.add_child(top)
	body.move_child(top, 0)
	heading.reparent(top)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var crest := Control.new()
	crest.custom_minimum_size = Vector2(90, 64)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(crest)
	var best := int(record.get("best", 0))
	crest.draw.connect(func(): _engrave(crest, best))
	var marks: Array = record.get("marks", [])
	var active := MatchCard.open_card(record)
	var offered := MatchCard.can_start(record)
	var note_key := "vip_pick" if offered else "vip_wait"
	# One score strip per invitation. No projection of a future deal.
	if not marks.is_empty():
		var score := MatchCard.result(record)
		var verdict := "vip_draw" if score == 0 else ("vip_victory" if score > 0 else "vip_defeat")
		if not active:
			note_key = "vip_sweep" if score == 3 else verdict
			var stamp := int(record.finished)
			heading.text += "     %04d.%02d" % [stamp / 100, stamp % 100]
		var band := PanelContainer.new()
		UIStyle.beat_panel(band, cloth(true), Vector4(14, 12, 14, 12))
		body.add_child(band)
		var strip := HBoxContainer.new()
		band.add_child(strip)
		for i in 3:
			if i > 0:
				strip.add_child(VSeparator.new())
			var cell := VBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			strip.add_child(cell)
			var game := str(record.first) if i != 1 else MatchCard.other(record.first)
			cell.add_child(UIStyle.make_label("%02d   %s" % [i + 1, line(game)], 17, PAPER.to_html(), true, HORIZONTAL_ALIGNMENT_CENTER))
			var result := line("vip_turn") if i == marks.size() else "—"
			var ink := Readout.MUTED
			if i < marks.size():
				var value := int(marks[i])
				result = line("vip_push" if value == 0 else ("vip_win" if value > 0 else "vip_loss"))
				ink = GOLD if value > 0 else (Readout.LOSS if value < 0 else PAPER)
			cell.add_child(UIStyle.make_label(result, 22, ink.to_html(), true, HORIZONTAL_ALIGNMENT_CENTER))
	note(note_key)
	if active or offered:
		note("vip_rules")
	if not active:
		note("vip_once")
	var seals: Dictionary = record.get("seals", {})
	var challenge := line("vip_pair") % seals.size()
	if record.has("net") and not marks.is_empty():
		challenge = Readout.won(record.net, true) + "    " + challenge
	body.add_child(UIStyle.make_wrap_label(challenge, 17, PAPER.to_html(), false))
	var history: String = line("vip_record") % [record.get("played", 0), record.get("won", 0), record.get("best", 0)]
	body.add_child(UIStyle.make_wrap_label(history, 18, GOLD.to_html(), true))
	if offered:
		_invite_buttons(["blackjack", "baccarat"], launch)
	elif active:
		_invite_buttons([MatchCard.next_table(record)], launch)
	else:
		actions("", func(): pass)


func _invite_buttons(games: Array, launch: Callable) -> void:
	var row := HBoxContainer.new()
	body.add_child(row)
	UIStyle.apply_notice_spacing(row, 12)
	for id in ["leave"] + games:
		var earned: bool = MatchCard.record().get("seals", {}).has(id) and games.size() == 2
		var button := UIStyle.make_button(("✓  " if earned else "") + line(id), UIStyle.C_BG_PANEL_ALT if id == "leave" else UIStyle.C_BTN_ACTION, 19)
		button.name = id
		button.custom_minimum_size.y = 52
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_cancel if id == "leave" else _close.bind(launch.bind(id)))
		row.add_child(button)
		controls.append(button)
	_focus_actions(games.size() != 1)

static func _engrave(canvas: Control, best: int) -> void:
	var center := canvas.size * 0.5
	var foil := GOLD if best == 3 else PAPER
	canvas.draw_set_transform(center, -0.11)
	canvas.draw_circle(Vector2.ZERO, 30, cloth(true), true, -1, true)
	for radius in [26, 30]:
		canvas.draw_arc(Vector2.ZERO, radius, 0, TAU, 96, foil, 1.2, true)
	for i in 24:
		var offset := Vector2.from_angle(i * TAU / 24) * 28
		canvas.draw_circle(offset, 0.7, foil, true, -1, true)
	canvas.draw_string(ThemeDB.fallback_font, Vector2(-24, 4), "VIP", HORIZONTAL_ALIGNMENT_CENTER, 48, 17, foil)
	for i in 3:
		var point := Vector2((i - 1) * 10, 13)
		canvas.draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), GOLD, i < best, -1.0 if i < best else 0.9, true)
	canvas.draw_set_transform(Vector2.ZERO)
