extends ColorRect
## Requests are reversible and have no cash effect. StoryMode owns time and focus.
signal dismissed
const B := preload("res://systems/LivingBudget.gd")
const PAPER := Color("#efe8db")
const MUTED := Color("#c2bbaf")
const GOLD := Color("#f4cd8d")
const DEBIT := Color("#ffb596")
var page := VBoxContainer.new()
var close_button: Button
var plans: Array[Button] = []


func _ready() -> void:
	name = "Passbook"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 125
	color = Color("#070909a8")
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.custom_minimum_size.x = minf(get_viewport_rect().size.x * 0.87, 610.0)
	var surface := UIStyle.beat_surface(Color("#181918fb"), Vector4(32, 23, 32, 23))
	surface.border_color = Color("#85725aba")
	card.add_theme_stylebox_override("panel", surface)
	card.add_child(page)
	page.add_theme_constant_override("separation", 9)
	var view := B.position()
	_row(B.phrase("bank"), B.line("title") % [GameState.year, GameState.month, GameState.week_of_month], GOLD)
	page.add_child(HSeparator.new())
	_line(B.phrase("now"), 18, PAPER)
	_line(B.won(view.available), 36, GOLD)
	_line(B.phrase("note"), 16, MUTED)
	page.add_child(HSeparator.new())
	_row(B.line("owed" if view.debt else "cash"), B.won(view.debt if view.debt else view.cash), DEBIT if view.debt else PAPER)
	if view.grant:
		_row(B.line("grant"), "+" + B.won(view.grant), PAPER)
	if view.income:
		_row(B.line("income"), LocaleManager.format_whole_won(view.income, true), PAPER)
	_row(B.line("due"), "−" + B.won(view.due), PAPER)
	_row(B.phrase("food"), "−" + B.won(view.reserve), PAPER)
	page.add_child(HSeparator.new())
	_row(B.phrase("need" if view.shortfall else "free"), B.won(view.shortfall if view.shortfall else view.free), DEBIT if view.shortfall else GOLD, 21)
	if view.gap > view.shortfall:
		_row(B.phrase("gap"), B.won(view.gap), DEBIT)
	page.add_child(HSeparator.new())
	_line(B.phrase("book") % B.won(B.COVER_PAY), 18, GOLD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	page.add_child(row)
	var weeks_left: int = preload("res://systems/FullStoryFlow.gd").last_turn() - GameState.turn + 1
	for delta in mini(4, weeks_left):
		var button := UIStyle.make_button("", "#272a2a", 16)
		button.custom_minimum_size.y = 58
		button.pressed.connect(_request.bind(delta))
		button.mouse_entered.connect(button.grab_focus)
		row.add_child(button)
		plans.append(button)
		_update_day(delta)
	_line(B.phrase("help"), 15, MUTED)
	close_button = UIStyle.make_button(B.phrase("close") + "   [" + ControllerHints.east() + "]", "#36342f", 18)
	close_button.custom_minimum_size.y = 46
	page.add_child(close_button)
	close_button.pressed.connect(func(): dismissed.emit())
	if not plans.is_empty():
		close_button.focus_neighbor_top = close_button.get_path_to(plans[0])
		for i in plans.size():
			var button := plans[i]
			button.focus_neighbor_left = button.get_path_to(plans[maxi(0, i - 1)])
			button.focus_neighbor_right = button.get_path_to(plans[mini(plans.size() - 1, i + 1)])
			button.focus_neighbor_bottom = button.get_path_to(close_button)
			button.focus_neighbor_top = NodePath(".")
	close_button.call_deferred("grab_focus")


func _request(delta: int) -> void:
	B.toggle_request(GameState.turn + delta)
	_update_day(delta)


func _update_day(delta: int) -> void:
	var week: int = GameState.turn + delta
	var caption := B.phrase("this") if delta == 0 else B.phrase("next") % [((week - 1) / 4) % 12 + 1, (week - 1) % 4 + 1]
	var booked := B.requested(week)
	plans[delta].text = caption + "\n" + B.phrase("booked" if booked else "offer_shift")
	plans[delta].add_theme_color_override("font_color", GOLD if booked else PAPER)


func _line(text: String, px: int, tint: Color) -> void:
	var label := UIStyle.make_label(text, px, tint.to_html(), px >= 20)
	label.clip_text = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(label)


func _row(caption: String, amount: String, tint: Color, px := 17) -> void:
	var row := HBoxContainer.new()
	page.add_child(row)
	row.add_theme_constant_override("separation", 14)
	var title := UIStyle.make_label(caption, px, MUTED.to_html())
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.clip_text = false
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	var value := UIStyle.make_label(amount, px, tint.to_html(), true)
	value.clip_text = false
	row.add_child(value)
