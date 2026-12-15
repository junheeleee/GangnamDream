extends RefCounted
## Read-only values. Callers supply the original amount, sign, and time
## basis. These views never transact, estimate a cost or take focus.
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const Clock := preload("res://systems/CareerTiming.gd")
const Budget := preload("res://systems/LivingBudget.gd")
static var MUTED := Color(UIStyle.C_TEXT_SECONDARY).lerp(Brand.PAPER, 0.43)
static var LOSS := Color(UIStyle.C_ACCENT_RED).lerp(Brand.PAPER, 0.58)
static var GAIN := Color(UIStyle.C_ACCENT_GREEN).lerp(Brand.PAPER, 0.48)
static var COOL := Color(UIStyle.C_TEXT_SECONDARY).lightened(0.32)
const LINE := Color(Brand.PAPER, 0.24)


static func title(key: String) -> String:
	return Clock.text("card_" + key)


static func _box(parent: Control, node: Container, gap: int) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.override_constant(node, "separation", gap)
	parent.add_child(node)


static func _label(parent: Control, value: String, size: int, ink: Color, bold := false) -> Label:
	var label := UIStyle.make_label(value, size, ink.to_html(), bold)
	label.clip_text = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_meta("metric", true)
	parent.add_child(label)
	return label


static func _line(parent: Control, minimum: Vector2, ink := LINE) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = ink
	rule.custom_minimum_size = minimum
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)
	return rule


static func _vital(parent: Control, key: String, amount: int, tone: Color, small := false) -> void:
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box(parent, group, 4 if small else 8)
	var numbers := HBoxContainer.new()
	_box(group, numbers, 12)
	_label(numbers, title(key), 17 if small else 20, MUTED, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ink := LOSS if amount <= 20 else tone
	_label(numbers, str(amount), 22 if small else 30, ink, true)
	var track := _line(group, Vector2(0, 5 if small else 6), LINE)
	var fill := _line(track, Vector2.ZERO, ink)
	fill.anchor_right = clampf(float(amount) / 100.0, 0, 1)
	fill.anchor_bottom = 1.0


static func word(key: String) -> String:
	return Budget.line("metric_" + key)


static func sign_color(change: float) -> Color:
	return GAIN if change > 0 else (LOSS if change < 0 else Brand.PAPER)


static func cash_color(balance: float) -> Color:
	return Brand.GOLD if balance >= 0 else LOSS


static func vitals(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	_box(parent, row, 24)
	_vital(row, "hp", GameState.health, GAIN, true)
	_vital(row, "mind", GameState.mental, COOL, true)
	return row


static func panel(parent: Container, pad := 16) -> VBoxContainer:
	var surface := PanelContainer.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.beat_panel(surface, Color(Brand.INK, 0.94), Vector4(pad, 10, pad, 10))
	parent.add_child(surface)
	var body := VBoxContainer.new()
	_box(surface, body, 9)
	return body


static func row(parent: Control, gap := 16) -> HBoxContainer:
	var bar := HBoxContainer.new()
	_box(parent, bar, gap)
	return bar


static func clear(parent: Container) -> void:
	for node in parent.get_children():
		parent.remove_child(node)
		node.queue_free()


static func field(parent: Container, caption: String, value: String, ink: Color, px := 20, stacked := false) -> Label:
	if parent is HBoxContainer and parent.get_child_count() > 0:
		_line(parent, Vector2(1, 0))
	var cell: BoxContainer = VBoxContainer.new() if stacked else HBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box(parent, cell, 3 if stacked else 10)
	if not caption.is_empty():
		var key := _label(cell, caption, clampi(px - 2, 16, 20), MUTED)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if stacked:
			key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var number := _label(cell, value, px, ink, true)
	if not stacked: number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return number


static func grid(parent: Container, gap := 6) -> GridContainer:
	var sheet := GridContainer.new()
	sheet.columns = 2
	UIStyle.apply_grid_spacing(sheet, 26, gap)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(sheet)
	return sheet


static func entry(sheet: GridContainer, caption: String, value: String, ink: Color, px := 19) -> Label:
	var key := _label(sheet, caption, px - 1, MUTED)
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var amount := _label(sheet, value, px, ink, true)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return amount


static func position_rows(sheet: GridContainer, values: Dictionary) -> void:
	clear(sheet)
	entry(sheet, word("cost"), values.cost, Brand.PAPER, 17)
	entry(sheet, word("value"), values.value, Brand.GOLD, 17)
	entry(sheet, word("gain"), values.gain, sign_color(values.sign), 17)


# Workload is an input to the weekly calculation, not a direct stat penalty.
static func pips(n: int) -> String:
	return "●".repeat(n) + "○".repeat(maxi(0, 4 - n))


static func workload(parent: Container, kind: String, qty: int) -> void:
	var effort := Budget.effort(kind, qty)
	var bar := row(parent, 12)
	_label(bar, word("items") % qty, 17, MUTED)
	_label(bar, word("effort"), 17, MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(bar, title("hp"), 16, MUTED)
	_label(bar, pips(effort.x), 17, GAIN, true)
	_label(bar, title("mind"), 16, MUTED)
	_label(bar, pips(effort.y), 17, COOL, true)


# Inline pairs fit under a choice without adding a second interaction target.
## Preserve odd-lot winnings, half-stakes and deferred fees down to one won.
static func won(amount: float, signed := false) -> String:
	var value := roundi(amount)
	return ("+" if signed and value > 0 else "") + Budget.won(value)


static func inline_value(bar: Container, caption: String, value: String, ink: Color, px := 18) -> void:
	var pair := HBoxContainer.new()
	_box(bar, pair, 8)
	_label(pair, caption, 16, MUTED)
	_label(pair, value, px, ink, true)


static func strip(parent: Control, docked := false) -> HBoxContainer:
	var bar := row(parent, 15)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	if docked:
		bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bar.offset_left = 16
		bar.offset_right = -16
	return bar


static func metrics(bar: HBoxContainer, cells: Array) -> void:
	if bar.get_meta("fields", []) == cells: return
	bar.set_meta("fields", cells.duplicate(true))
	clear(bar)
	for item in cells:
		if bar.get_child_count():
			var rule := _line(bar, Vector2(1, 18))
			rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if item[0] == "":
			_label(bar, item[1], 16, item[2], true)
		else:
			inline_value(bar, item[0], item[1], item[2], int(item[3]) if item.size() > 3 else 18)


static func table(bar: HBoxContainer, net: float, details: Array, wallet) -> void:
	# Keep the two decision amounts prominent without enlarging the round counters.
	var cells := [[wallet.caption() if wallet.practice else Budget.line("cash"), wallet.amount(wallet.money), cash_color(wallet.money), 22],
		[word("net"), wallet.amount(net, true), sign_color(net), 22]]
	metrics(bar, cells + details)


static func rich(caption: String, amount: String, ink: Color, px := 18) -> String:
	return "[color=#%s]%s[/color]   [color=#%s][font_size=%d][b]%s[/b][/font_size][/color]" % [
		MUTED.to_html(false), caption, ink.to_html(false), px, amount]
