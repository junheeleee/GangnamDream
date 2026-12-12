extends ColorRect
## The player can compare the same fortnight's food, fares and shifts before
## committing. Only MainGame books the cash after a completed shift.
signal committed(food: int, action: String)
const B := preload("res://systems/LivingBudget.gd")
const H := preload("res://systems/HanbitRecruitment.gd")
const INK := Color("#efe7d6")
const GOLD := Color("#e3bd82")
var foods: Array[Button] = []
var actions: Dictionary = {}
var confirm := Button.new()
var projection := Label.new()
var shift_estimate := Label.new()
var without_grant := Label.new()
var selected_food := 0
var selected_action := ""
var active := false
var guard := preload("res://scenes/ui/ChoiceClickGuard.gd").new()
var page := VBoxContainer.new()


func _ready() -> void:
	name = "LivingPlan"
	z_index = 198
	color = Color.BLACK
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var room := TextureRect.new()
	room.texture = load(ImageRegistry.get_background("current_housing"))
	room.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	room.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	room.modulate = Color(0.60, 0.59, 0.56)
	add_child(room)
	room.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var mat := PanelContainer.new()
	center.add_child(mat)
	mat.custom_minimum_size.x = minf(get_viewport_rect().size.x * 0.91, 1024)
	mat.add_theme_stylebox_override("panel", UIStyle.beat_surface(Color("#161719f5"), Vector4(26, 18, 26, 18)))
	mat.add_child(page)
	page.add_theme_constant_override("separation", 9)
	var week: int = GameState.turn
	_line(B.line("title") % [GameState.year, GameState.month, (week - 1) % 4 + 1], 24, GOLD)
	_line(B.summary(B.position()), 18)
	_line(B.line("first" if week == 2 else "hint"), 15, Color("#c4bcb0"))
	page.add_child(HSeparator.new())
	_line(B.line("living3" if week == 2 else "living"), 18, GOLD)
	var row := _row()
	var poor: bool = GameState.money < B.price(0)
	for i in ([3] if poor else [0, 1, 2]):
		var button := _item(row, B.line("food%d" % i) + "    " + B.won(B.price(i)),
			"%s %+d   ·   %s %+d" % [B.line("health"), B.HEALTH[i], B.line("stress"), B.STRAIN[i]])
		button.set_meta("meal", i)
		button.disabled = GameState.get_available_cash() < B.price(i)
		button.pressed.connect(_pick_food.bind(i))
		foods.append(button)
	page.add_child(projection)
	_style_line(projection, 17, INK)
	page.add_child(without_grant)
	_style_line(without_grant, 16, Color("#d9c9b8"))
	_line(B.line("choice"), 18, GOLD)
	var opportunity := H.opportunity(week, GameState.flags)
	if not opportunity.is_empty():
		_line(B.line(opportunity if opportunity == "need" else opportunity + "_note"), 16)
	var jobs := _row()
	var pool := ["store", "delivery", "rest"]
	if opportunity in ["apply", "practice"]:
		pool.push_front(opportunity)
	elif B.on_staff():
		pool.push_front("duty")
	for id: String in pool:
		var detail := B.line("pay") % B.won(preload("res://scenes/ArubaGame.gd").BASE_PAY)
		if id == "rest":
			detail = B.line("rested")
		elif id in ["apply", "practice"]:
			detail = B.line("cv" if id == "apply" else "qa")
		var job_name := id
		if id == "duty":
			var rank := B.rank_for(int(GameState.flags.hanbit_fieldwork.get("passes", 0)))
			job_name = "duty%d" % rank
			detail = B.line("duty_cash") % B.won(B.base_pay(rank))
		var button := _item(jobs, B.line(job_name), detail)
		actions[id] = button
		button.pressed.connect(_pick_job.bind(id))
	page.add_child(shift_estimate)
	_style_line(shift_estimate, 16, GOLD)
	shift_estimate.text = B.line("hour")
	_confirm_label()
	ControllerHints.input_mode_changed.connect(_confirm_label.unbind(2))
	confirm.custom_minimum_size.y = 46
	confirm.add_theme_font_override("font", FontKit.ui_regular())
	UIStyle.override_font_size(confirm, "font_size", 18)
	page.add_child(confirm)
	confirm.disabled = true
	confirm.pressed.connect(_commit)
	_pick_food(3 if poor else 0)
	guard.open(get_viewport().get_mouse_position())
	await get_tree().process_frame
	while Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	active = true
	foods[0].grab_focus()


func _confirm_label() -> void:
	confirm.text = B.line("ready") + ("   [" + ControllerHints.trigger_r() + "]" if ControllerHints.is_pad_active() else "")


func _input(event: InputEvent) -> void:
	if active and visible and not confirm.disabled and event is InputEventJoypadMotion and ControllerHints.major_direction(event) == 1:
		get_viewport().set_input_as_handled()
		_commit()
		return
	if visible and guard.consumes(event, page.get_global_rect()):
		get_viewport().set_input_as_handled()


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	page.add_child(row)
	row.add_theme_constant_override("separation", 10)
	return row


func _style_line(label: Label, size_px: int, tint: Color) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", FontKit.ui_regular())
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", tint)


func _line(words: String, size_px: int, tint := INK) -> void:
	var label := Label.new()
	label.text = words
	_style_line(label, size_px, tint)
	page.add_child(label)


func _item(row: HBoxContainer, title: String, detail: String) -> Button:
	var button := Button.new()
	button.text = title + "\n" + detail
	button.toggle_mode = true
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 73
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_override("font", FontKit.ui_regular())
	UIStyle.override_font_size(button, "font_size", 16)
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var selected: bool = "pressed" in key
		var surface := StyleBoxFlat.new()
		surface.bg_color = Color("564532") if selected else Color("27292c")
		surface.border_color = GOLD if selected or key == "hover" else Color("464341")
		surface.set_border_width_all(1)
		surface.set_content_margin_all(7)
		if key == "focus":
			surface.draw_center = false
			surface.border_color = INK
			surface.set_border_width_all(2)
		button.add_theme_stylebox_override(key, surface)
	row.add_child(button)
	return button


func _pick_food(index: int) -> void:
	selected_food = index
	for button in foods:
		button.set_pressed_no_signal(button.get_meta("meal") == index)
	for button in actions.values():
		button.focus_neighbor_top = button.get_path_to(foods[0 if index == 3 else index])
	var view := B.position(B.price(index))
	without_grant.visible = view.grant > 0
	if without_grant.visible:
		without_grant.text = B.line("without") % B.balance(view, -view.grant)
	projection.text = B.line("balance") + "  " + B.won(view.cash) + "     " + B.status(view)
	projection.add_theme_color_override("font_color", Color("#f1aa96") if view.left < view.reserve else Color("#bddac4"))
	_preview_shift()


func _preview_shift() -> void:
	if selected_action not in ["duty", "store", "delivery"]:
		shift_estimate.text = B.line("hour")
		return
	var base := preload("res://scenes/ArubaGame.gd").BASE_PAY
	if selected_action == "duty":
		base = B.base_pay(B.rank_for(int(GameState.flags.hanbit_fieldwork.get("passes", 0))))
	var view := B.position(B.price(selected_food))
	shift_estimate.text = B.line("estimate") % [B.won(base), B.balance(view, base)]


func _pick_job(id: String) -> void:
	selected_action = id
	_preview_shift()
	for key in actions:
		actions[key].set_pressed_no_signal(key == id)
	confirm.disabled = false
	for food in foods:
		food.focus_neighbor_bottom = food.get_path_to(actions[id])
	confirm.focus_neighbor_top = confirm.get_path_to(actions[id])
	for button in actions.values():
		button.focus_neighbor_bottom = button.get_path_to(confirm)


func _commit() -> void:
	if not active or selected_action.is_empty():
		return
	active = false
	hide()
	committed.emit(selected_food, selected_action)
	queue_free()
