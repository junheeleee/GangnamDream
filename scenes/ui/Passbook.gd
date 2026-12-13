extends ColorRect
## Requests are reversible and have no cash effect. StoryMode owns time and focus.
signal dismissed
const B := preload("res://systems/LivingBudget.gd")
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const PAPER := Brand.PAPER
const MUTED := Color("#aab4b0")
const GOLD := Brand.GOLD
const DEBIT := Color("#eea696")
var page := VBoxContainer.new()
var close_button: Button
var roster := preload("res://scenes/ui/LivingPlan.gd").new()


func _ready() -> void:
	name = "Passbook"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 125
	color = Color(Color.BLACK, 0.66)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.custom_minimum_size.x = minf(get_viewport_rect().size.x * 0.9, 730.0)
	var surface := UIStyle.beat_surface(Color(Brand.INK, 0.98), Vector4(29, 16, 29, 16))
	surface.border_color = Color(GOLD, 0.44)
	card.add_theme_stylebox_override("panel", surface)
	card.add_child(page)
	page.add_theme_constant_override("separation", 5)
	var view := B.position()
	var job := "" if GameState.current_job.is_empty() else "  ·  " + GameState.get_job_display_name()
	_row(B.phrase("bank") + job, B.line("title") % [GameState.year, GameState.month, GameState.week_of_month], GOLD)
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
	_row(B.phrase("roster"), B.phrase("allowance") % B.won(view.week), GOLD)
	page.add_child(roster)
	_line(B.phrase("help"), 15, MUTED)
	close_button = UIStyle.make_button(B.phrase("close") + "   [" + ControllerHints.east() + "]", "#36342f", 18)
	close_button.custom_minimum_size.y = 42
	close_button.mouse_entered.connect(close_button.grab_focus)
	page.add_child(close_button)
	close_button.pressed.connect(func(): dismissed.emit())
	ControllerHints.input_mode_changed.connect(func(_mode, _brand):
		close_button.text = B.phrase("close") + "   [" + ControllerHints.east() + "]")
	roster.link_close(close_button)
	close_button.call_deferred("grab_focus")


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
