extends ColorRect
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## Requests are reversible and have no cash effect. StoryMode owns time and focus.
signal dismissed
const B := preload("res://systems/LivingBudget.gd")
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const PAPER := Brand.PAPER
const MUTED := Color("#aab4b0")
const GOLD := Brand.GOLD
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
	card.custom_minimum_size.x = minf(get_viewport_rect().size.x * 0.9, 840.0)
	var surface := UIStyle.beat_surface(Color(Brand.INK, 0.98), Vector4(29, 16, 29, 16))
	surface.border_color = Color(GOLD, 0.44)
	card.add_theme_stylebox_override("panel", surface)
	card.add_child(page)
	page.add_theme_constant_override("separation", 4)
	var view := B.position()
	var job := "" if GameState.current_job.is_empty() else "  ·  " + GameState.get_job_display_name()
	_row(B.phrase("bank") + job, B.line("title") % [GameState.year, GameState.month, GameState.week_of_month], GOLD)
	page.add_child(HSeparator.new())
	var overview := Readout.row(page, 22)
	Readout.field(overview, B.phrase("now"), B.won(view.available), GOLD, 29, true)
	Readout._line(overview, Vector2(1, 0))
	var condition := Readout.vitals(overview)
	condition.size_flags_horizontal = SIZE_EXPAND_FILL
	condition.size_flags_stretch_ratio = 1.25
	condition.size_flags_vertical = SIZE_SHRINK_CENTER
	_line(B.phrase("note"), 16, MUTED)
	page.add_child(HSeparator.new())
	_row(B.line("owed" if view.debt else "cash"), B.won(view.debt if view.debt else view.cash), Readout.LOSS if view.debt else GOLD)
	if view.grant:
		_row(B.line("grant"), "+" + B.won(view.grant), Readout.GAIN)
	if view.income:
		_row(B.line("income"), LocaleManager.format_whole_won(view.income, true), Readout.sign_color(view.income))
	_row(B.line("due"), "−" + B.won(view.due), Readout.LOSS)
	_row(B.phrase("food"), "−" + B.won(view.reserve), Readout.LOSS)
	page.add_child(HSeparator.new())
	_row(B.phrase("need" if view.shortfall else "free"), B.won(view.shortfall if view.shortfall else view.free), Readout.LOSS if view.shortfall else Readout.GAIN, 21)
	if view.gap > view.shortfall:
		_row(B.phrase("gap"), B.won(view.gap), Readout.LOSS)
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
		close_button.text = ControllerHints.legend(B.phrase("close") + "   [" + ControllerHints.east() + "]"))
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
