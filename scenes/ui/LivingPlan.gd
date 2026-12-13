extends VBoxContainer
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## Optional shift reservations embedded in the passbook. No AP or payment.
const B := preload("res://systems/LivingBudget.gd")
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const PAPER := Brand.PAPER
const GOLD := Brand.GOLD
const MUTED := Color("#aab4b0")
var plans: Array[Button] = []
var trades: Array[Button] = []
var jobs := B.jobs()
var trade := 0
var terms := VBoxContainer.new()


func _ready() -> void:
	var picker := HBoxContainer.new()
	picker.add_theme_constant_override("separation", 8)
	add_child(picker)
	for i in jobs.size():
		var tab := UIStyle.make_button(B.phrase("tab_" + jobs[i]), "#272a2a", 17)
		tab.custom_minimum_size.y = 43
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.pressed.connect(_select_job.bind(i))
		tab.mouse_entered.connect(tab.grab_focus)
		picker.add_child(tab)
		trades.append(tab)
	UIStyle.override_constant(terms, "separation", 3)
	terms.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(terms)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var weeks_left: int = preload("res://systems/FullStoryFlow.gd").last_turn() - GameState.turn + 1
	for delta in mini(4, weeks_left):
		var button := UIStyle.make_button("", "#272a2a", 16)
		button.custom_minimum_size.y = 55
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(_request.bind(delta))
		button.mouse_entered.connect(button.grab_focus)
		row.add_child(button)
		plans.append(button)
		_update_day(delta)


func link_close(close_button: Button) -> void:
	if not plans.is_empty():
		close_button.focus_neighbor_top = close_button.get_path_to(plans[0])
		close_button.focus_neighbor_bottom = NodePath(".")
		for i in trades.size():
			var tab := trades[i]
			tab.focus_neighbor_top = NodePath(".")
			tab.focus_neighbor_bottom = tab.get_path_to(plans[mini(i, plans.size() - 1)])
			tab.focus_neighbor_left = tab.get_path_to(trades[maxi(0, i - 1)])
			tab.focus_neighbor_right = tab.get_path_to(trades[mini(trades.size() - 1, i + 1)])
		for i in plans.size():
			var button := plans[i]
			button.focus_neighbor_left = button.get_path_to(plans[maxi(0, i - 1)])
			button.focus_neighbor_right = button.get_path_to(plans[mini(plans.size() - 1, i + 1)])
			button.focus_neighbor_bottom = button.get_path_to(close_button)
			button.focus_neighbor_top = button.get_path_to(trades[mini(i, trades.size() - 1)])
	_select_job(maxi(0, jobs.find(B.request_kind(GameState.turn))))


func _select_job(index: int) -> void:
	trade = index
	for i in trades.size():
		trades[i].text = ("●  " if i == index else "") + B.phrase("tab_" + jobs[i])
		trades[i].add_theme_color_override("font_color", GOLD if i == index else MUTED)
	var kind: String = jobs[index]
	var title := B.line("duty%d" % B.rank_for(B.passes())) if kind == "duty" else B.phrase(kind)
	var qty := B.load_size(kind, B.passes())
	Readout.clear(terms)
	if not GameState.current_job.is_empty():
		title = B.EVENINGS.line("extra") + " · " + title
	Readout.field(terms, title, B.quote_pay(kind, B.passes()), Readout.GAIN, 19)
	Readout.workload(terms, kind, qty)


func _request(delta: int) -> void:
	B.toggle_request(GameState.turn + delta, jobs[trade])
	_update_day(delta)


func _update_day(delta: int) -> void:
	var week: int = GameState.turn + delta
	var caption := B.phrase("this") if delta == 0 else B.phrase("next") % [((week - 1) / 4) % 12 + 1, (week - 1) % 4 + 1]
	var booked := B.requested(week)
	plans[delta].text = caption + "\n" + (B.phrase("tab_" + B.request_kind(week)) if booked else B.phrase("offer_shift"))
	plans[delta].add_theme_color_override("font_color", GOLD if booked else PAPER)
