extends RefCounted
## Attach a read-only status strip to the passage. A choice is still one
## native Button, including its cost breakdown. No text parsing or new focus.
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const Clock := preload("res://systems/CareerTiming.gd")
const Budget := preload("res://systems/LivingBudget.gd")
const WIDTH := 1040.0
const GAP := 20
const EDGE := 32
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
	parent.add_child(label)
	return label


static func _line(parent: Control, minimum: Vector2, ink := LINE) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = ink
	rule.custom_minimum_size = minimum
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)
	return rule


static func _vital(parent: Control, key: String, amount: int, tone: Color) -> void:
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box(parent, group, 8)
	var numbers := HBoxContainer.new()
	_box(group, numbers, 12)
	_label(numbers, title(key), 20, MUTED, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ink := LOSS if amount <= 20 else tone
	_label(numbers, str(amount), 30, ink, true)
	var track := _line(group, Vector2(0, 6), LINE)
	var fill := _line(track, Vector2.ZERO, ink)
	fill.anchor_right = clampf(float(amount) / 100.0, 0, 1)
	fill.anchor_bottom = 1.0


static func mount(mat: PanelContainer, passage: Label) -> void:
	var body := VBoxContainer.new()
	_box(mat, body, 23)
	body.add_child(passage)
	_line(body, Vector2(0, 1))
	var strip := HBoxContainer.new()
	_box(body, strip, 30)
	_vital(strip, "hp", int(GameState.health), GAIN)
	_vital(strip, "mind", int(GameState.mental), COOL)
	_line(strip, Vector2(1, 0))
	var cash := HBoxContainer.new()
	cash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash.size_flags_stretch_ratio = 1.65
	_box(strip, cash, 12)
	_label(cash, title("bank"), 20, MUTED, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var balance := Budget.won(roundi(GameState.money))
	_label(cash, balance, 28 if balance.length() < 18 else 23, Brand.GOLD if GameState.money >= 0 else LOSS, true)


static func _delta(title_key: String, value: int) -> String:
	return title(title_key) + " " + ("+" if value >= 0 else "−") + str(absi(value))


static func _cost(parent: HBoxContainer, terms: Dictionary, key: String) -> void:
	if not terms.has(key): return
	var change := int(terms[key])
	_label(parent, _delta(key, change), 19, LOSS if change < 0 else GAIN, true)


static func height(terms: Array) -> int:
	if terms.size() != 2: return 76
	for item in terms:
		if item.has("dates") or item.has("night"): return 192
	return 158


static func _night_mind(shifts: Array) -> String:
	var losses := PackedStringArray()
	for shift in shifts:
		if shift != Vector2i.ZERO: losses.append("−" + str(shift.y))
	return title("mind") + " " + " · ".join(losses)


static func decorate(button: Button, terms: Dictionary, width: float, card_height: int) -> void:
	var inset := card_height - 64 if not terms.is_empty() else 16
	button.custom_minimum_size = Vector2(width, card_height)
	UIStyle.override_font_size(button, "font_size", 22)
	UIStyle.apply_font(button, true)
	for state in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
		var shade := Brand.INK.lightened(0.10 if state == "hover" else 0.04)
		var paper := UIStyle.beat_surface(Color(shade, 0.97), Vector4(18, 12, 18, inset))
		paper.border_color = LINE
		paper.set_border_width_all(1)
		UIStyle.override_stylebox(button, state, paper)
		UIStyle.override_color(button, "font_" + ("" if state == "normal" else state + "_") + "color", Brand.PAPER)
	var focus := UIStyle.btn_focus_style()
	focus.set_border_width_all(3)
	focus.border_color = Brand.GOLD
	UIStyle.override_stylebox(button, "focus", focus)
	UIStyle.override_color(button, "font_focus_color", Brand.PAPER)
	if terms.is_empty(): return
	var details := VBoxContainer.new()
	_box(button, details, 7)
	details.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	details.offset_left = 22
	details.offset_right = -22
	details.offset_top = -inset + 3
	details.offset_bottom = -11
	_line(details, Vector2(0, 1))
	if card_height == 192 and not terms.has("night"):
		_label(details, terms.get("dates", ""), 18, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var costs := HBoxContainer.new()
	costs.alignment = BoxContainer.ALIGNMENT_CENTER
	_box(details, costs, 17)
	if terms.has("dates"): _label(costs, title("each"), 18, MUTED)
	elif terms.has("when"): _label(costs, terms.when, 18, MUTED)
	for key in ["hp", "mind", "intel"]:
		_cost(costs, terms, key)
	if terms.has("night"):
		var duty := HBoxContainer.new()
		duty.alignment = BoxContainer.ALIGNMENT_CENTER
		_box(details, duty, 17)
		_label(duty, title("on_duty"), 18, MUTED)
		_label(duty, _delta("hp", -terms.night[0].x), 19, LOSS, true)
		_label(duty, _night_mind(terms.night), 19, LOSS, true)
	var reward := HBoxContainer.new()
	reward.alignment = BoxContainer.ALIGNMENT_CENTER
	_box(details, reward, 14)
	if terms.has("note"): _label(reward, terms.note, 18, MUTED)
	if terms.has("won"):
		var fee := int(terms.won)
		var value := ("+" if fee > 0 else ("−" if fee < 0 else "")) + Budget.won(absi(fee))
		_label(reward, value, 21, LOSS if fee < 0 else GAIN, true)
	button.accessibility_description = describe(terms)


static func describe(terms: Dictionary) -> String:
	var lines := PackedStringArray()
	if terms.has("dates"): lines.append(terms.dates + " " + title("each"))
	elif terms.has("when"): lines.append(terms.when)
	for key in ["hp", "mind", "intel"]:
		if terms.has(key): lines.append(_delta(key, int(terms[key])))
	if terms.has("night"):
		lines.append(title("on_duty") + " " + _delta("hp", -terms.night[0].x) + " " + _night_mind(terms.night))
	if terms.has("note"): lines.append(terms.note)
	if terms.has("won"): lines.append(Budget.won(int(terms.won)))
	return " · ".join(lines)
