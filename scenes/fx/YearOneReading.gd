extends ColorRect
## Illustrated reading with optional closing choices.
signal finished

const Work := preload("res://scenes/ui/WorkChoice.gd")
const PRINTS := preload("res://systems/LifePrints.gd")
var photo := ""
var _photo_view: TextureRect
var work: Dictionary = {}
var _center: CenterContainer
var _stack: VBoxContainer
var memory := ""
var _heading: Label
var _lease_panel: VBoxContainer
var _page_stamp: Label
var pages: PackedStringArray
var page_backgrounds: Dictionary = {}
var _backdrop: TextureRect
var page_index := 0
var choices: Array[String] = []
var choice_buttons: Array[Button] = []
var selected_option := -1
var passage := Label.new()
var mat := PanelContainer.new()
var advance := Button.new()
var close_timer: Timer
var _choice_click_guard := preload("res://scenes/ui/ChoiceClickGuard.gd").new()
var _choice_row: HBoxContainer

func present(text: String, background: String = "", arm_immediately: bool = true) -> void:
	name = "YearOneReading"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.BLACK
	z_index = 200
	pages = text.split("\n\n", false)
	if not background.is_empty():
		var image := TextureRect.new()
		_backdrop = image
		image.texture = load(ImageRegistry.get_background(page_backgrounds.get(0, background)))
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(image)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.modulate = Color(0.79, 0.79, 0.79)
	var center := CenterContainer.new()
	_center = center
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -48
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if has_meta("year_close"):
		center.add_child(mat)
	else:
		_stack = VBoxContainer.new()
		_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIStyle.override_constant(_stack, "separation", 14)
		center.add_child(_stack)
		_stack.add_child(mat)
		center.offset_bottom = 0
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := UIStyle.beat_surface(Color("#151619e8"), Vector4(32, 24, 32, 24))
	paper.border_color = Color("#a79b8185")
	paper.border_width_top = 1
	paper.shadow_color = Color(0, 0, 0, 0.25)
	paper.shadow_size = 8
	mat.add_theme_stylebox_override("panel", paper)
	if photo != "":
		_mount_photo()
	elif work.is_empty():
		if _stack == null:
			mat.add_child(passage)
		else:
			var sheet := VBoxContainer.new()
			UIStyle.apply_notice_spacing(sheet, 15)
			mat.add_child(sheet)
			if not memory.is_empty():
				_heading = UIStyle.make_wrap_label(memory, 18, Work.Brand.GOLD.to_html(), true)
				_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				sheet.add_child(_heading)
			sheet.add_child(passage)
	elif work.has("lease"):
		_lease_panel = Work.mount_lease(mat, passage, work.lease)
		_lease_panel.visible = pages.size() == 1
	else:
		Work.mount(mat, passage, work.get("facts", []))

	passage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit_passage)
	_fit_passage()
	passage.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if work.is_empty() and photo == "" and _stack != null else HORIZONTAL_ALIGNMENT_CENTER
	passage.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	passage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	passage.add_theme_font_override("font", FontKit.ui_regular())
	passage.add_theme_color_override("font_color", Color("#f4eee4"))
	passage.add_theme_constant_override("line_spacing", 5)
	passage.text = pages[0]
	if _stack == null:
		add_child(advance)
		advance.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		advance.offset_top = -76
		advance.offset_bottom = -28
		advance.offset_left = -92
		advance.offset_right = 92
	else:
		_stack.add_child(advance)
		Work.decorate(advance, {}, mat.custom_minimum_size.x, 56)
		if pages.size() > 1:
			_page_stamp = UIStyle.make_label("", 17, Work.MUTED.to_html())
			_page_stamp.mouse_filter = MOUSE_FILTER_IGNORE
			advance.add_child(_page_stamp)
			_page_stamp.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			_page_stamp.offset_left = 22
			_page_stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	advance.text = LocaleManager.ui("계속", "Continue")
	ControllerHints.input_mode_changed.connect(_refresh_prompt.unbind(2))
	_refresh_prompt()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		advance.set_focus_neighbor(side, NodePath("."))
	advance.pressed.connect(_next_page)
	advance.disabled = true
	if arm_immediately:
		_arm_advance()

func _refresh_prompt() -> void:
	if _page_stamp:
		_page_stamp.text = "%d  /  %d" % [mini(page_index + 1, pages.size()), pages.size()]
	if _stack != null:
		advance.text = ControllerHints.advance_inputs() + "   " + LocaleManager.ui("계속", "Continue")
	for button in choice_buttons:
		var marker := button.get_node("AcceptPicture") as Label
		var key := ControllerHints.south() if ControllerHints.is_pad_active() else ControllerHints.keycap("Return")
		marker.text = key if button.has_focus() else ""


func _mount_photo() -> void:
	var stack := VBoxContainer.new()
	mat.add_child(stack)
	stack.add_theme_constant_override("separation", 13)
	var heading := Label.new()
	heading.text = (PRINTS.label("kept") + "   ·   " if choices.is_empty() else "") + PRINTS.label(photo+"Title")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override("font", FontKit.ui_regular())
	heading.add_theme_font_size_override("font_size", 19)
	heading.add_theme_color_override("font_color", Color("#e2d1b7"))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(heading)
	_photo_view = TextureRect.new()
	_photo_view.texture = PRINTS.picture(photo, false, GameState.turn)
	_photo_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stack.add_child(_photo_view)
	stack.add_child(passage)
	_center.offset_bottom = 0


func _fit_passage() -> void:
	var viewport_width := get_viewport_rect().size.x
	if is_instance_valid(_photo_view):
		_photo_view.custom_minimum_size.y = minf(408.0, get_viewport_rect().size.y * 0.48)
	if not work.is_empty():
		var span := minf(Work.WIDTH, viewport_width - Work.EDGE * 2)
		mat.custom_minimum_size.x = span
		UIStyle.override_font_size(passage, "font_size", 25 if viewport_width >= 1100 else 21)
		for button in choice_buttons:
			button.custom_minimum_size.x = (span - Work.GAP * (choices.size() - 1)) / choices.size()
	else:
		mat.custom_minimum_size.x = minf(880.0, viewport_width * 0.88)
		UIStyle.override_font_size(passage, "font_size", 24 if viewport_width >= 1100 else 21)
		for button in choice_buttons:
			button.custom_minimum_size.x = _choice_width()
	if _stack != null:
		advance.custom_minimum_size.x = mat.custom_minimum_size.x


func _choice_width() -> float:
	var gap := 12 if work.is_empty() else Work.GAP
	return floorf((mat.custom_minimum_size.x - gap * (choices.size() - 1)) / maxi(1, choices.size()))


func _arm_advance() -> void:
	await get_tree().process_frame
	while Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	advance.disabled = false
	advance.grab_focus()

func _next_page() -> void:
	if advance.disabled:
		return
	page_index += 1
	if page_index >= pages.size():
		advance.disabled = true
		if not choices.is_empty():
			_offer_choices()
			return
		_release_page()
	else:
		if page_backgrounds.has(page_index) and is_instance_valid(_backdrop):
			_backdrop.texture = load(ImageRegistry.get_background(page_backgrounds[page_index]))
		passage.text = pages[page_index]
		if _lease_panel: _lease_panel.visible = page_index == pages.size() - 1
		_refresh_prompt()

# A second reading can open synchronously during finished.emit(). Free up
# its node name before invoking the next owner, not at the end of the frame.
func _release_page() -> void:
	hide()
	name = "FinishedReading" + str(get_instance_id())
	queue_free()
	finished.emit()


func _input(event: InputEvent) -> void:
	if is_instance_valid(_choice_row) and is_visible_in_tree() \
			and _choice_click_guard.consumes(event, _choice_row.get_global_rect()):
		get_viewport().set_input_as_handled()


func _offer_choices() -> void:
	advance.hide()
	var row := HBoxContainer.new()
	_choice_row = row
	_choice_click_guard.open(get_viewport().get_mouse_position())
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stack.add_child(row)
	var terms: Array = work.get("terms", [])
	var detailed := terms.size() == choices.size()
	UIStyle.override_constant(row, "separation", 12 if work.is_empty() else Work.GAP)
	for i in choices.size():
		var button := Button.new()
		button.text = choices[i]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Work.decorate(button, terms[i] if detailed else {}, _choice_width(), 72 if work.is_empty() else Work.height(terms))
		var marker := UIStyle.make_label("", 21, Color.WHITE.to_html())
		marker.name = "AcceptPicture"
		marker.mouse_filter = MOUSE_FILTER_IGNORE
		button.add_child(marker)
		marker.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		marker.offset_left = 12
		marker.offset_bottom = -(Work.height(terms) - 64) if detailed else 0
		marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.focus_entered.connect(_refresh_prompt)
		button.focus_exited.connect(_refresh_prompt)
		button.disabled = true
		row.add_child(button)
		choice_buttons.append(button)
		button.pressed.connect(func():
			if selected_option >= 0:
				return
			selected_option = i
			_release_page())
	await get_tree().process_frame
	while Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		await get_tree().process_frame
	for i in choice_buttons.size():
		var button := choice_buttons[i]
		button.disabled = false
		button.focus_neighbor_left = button.get_path_to(choice_buttons[posmod(i - 1, choice_buttons.size())])
		button.focus_neighbor_right = button.get_path_to(choice_buttons[(i + 1) % choice_buttons.size()])
		button.focus_neighbor_top = NodePath(".")
		button.focus_neighbor_bottom = NodePath(".")
	choice_buttons[0].grab_focus()


func present_close(texture_path: String, title: String, missed: String, year: int = 1) -> void:
	set_meta("year_close", true)
	present(missed, "", false)
	advance.hide()
	mat.hide()
	var image := TextureRect.new()
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if not texture_path.is_empty():
		image.texture = ImageRegistry.load_texture(texture_path, year * 48)
	var memory := GameState.get_year_scene_selection(year)
	var memory_title := ""
	for choice: Dictionary in GameState.build_year_scene_choices(year):
		if choice.year_scene.scene_id == memory:
			memory_title = str(choice.text)
			break
	var caption := UIStyle.make_label(memory_title, 23, "#f1eee6")
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left = 48
	caption.offset_top = -86
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.override_constant(caption, "outline_size", 4)
	UIStyle.override_color(caption, "font_outline_color", Color.BLACK)
	var reduced := bool(SaveManager.get_setting("reduce_motion", SaveManager.get_setting("reduced_motion", false)))
	close_timer = Timer.new()
	close_timer.one_shot = true
	add_child(close_timer)
	close_timer.start(2.15)
	await close_timer.timeout
	if year > 1:
		# Keep the selected image until the player is ready. No new call or receipt.
		pages = PackedStringArray([memory_title])
		passage.text = memory_title
		advance.show()
		_arm_advance()
		return
	if preload("res://systems/BuildFlavor.gd").is_year_one_demo():
		await _demo_close(image, caption, title, memory_title, reduced)
		return
	if not reduced:
		var fade := create_tween().set_parallel(true)
		fade.tween_property(image, "modulate:a", 0.0, 0.60)
		fade.tween_property(caption, "modulate:a", 0.0, 0.60)
		await fade.finished
	image.hide()
	caption.hide()
	close_timer.start(0.42)
	await close_timer.timeout
	caption.text = title
	caption.modulate.a = 1.0
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.anchor_top = 0.31
	caption.anchor_bottom = 0.43
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.override_color(caption, "font_color", Color("#9ea6ad"))
	caption.show()
	mat.show()
	AudioManager.play("phone_vibrate", -8.0)
	advance.show()
	_arm_advance()


# Leave the chosen still on screen for as long as the reader needs. The
# single confirmation still commits W48, never the start of the next week.
func _demo_close(image: TextureRect, caption: Label, title: String, memory_title: String, reduced: bool) -> void:
	var film := preload("res://systems/YearOneFilm.gd")
	var brand := preload("res://assets/branding/GangnamPalette.gd")
	move_child(image, 0)
	var tint := Color(0.56, 0.56, 0.56)
	if not reduced:
		var fade := create_tween().set_parallel(true)
		fade.tween_property(image, "modulate", tint, 0.6)
		fade.tween_property(caption, "modulate:a", 0.0, 0.6)
		await fade.finished
	image.modulate = tint
	caption.hide()
	var summary := VBoxContainer.new()
	summary.name = "DemoRecap"
	UIStyle.apply_notice_spacing(summary, 18)
	mat.add_child(summary)
	var heading := UIStyle.make_wrap_label(title + ("   ·   " + memory_title if memory_title != "" else ""),
		22, brand.GOLD.to_html(), true)
	heading.name = "KeptMemory"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_child(heading)
	var goal := int(film.choice_receipt("story_prologue_goal").get("choice_index", -1))
	if goal in [0, 1, 2]:
		var thought := UIStyle.make_wrap_label(film.line(["demo_goal_home", "demo_goal_name", "demo_goal_knee"][goal]), 21, brand.PAPER_HEX)
		thought.name = "FirstGoal"
		thought.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		summary.add_child(thought)
	var divider := ColorRect.new()
	divider.custom_minimum_size.y = 1
	divider.color = Color(brand.PAPER, 0.22)
	summary.add_child(divider)
	passage.reparent(summary, false)
	var next := UIStyle.make_wrap_label(film.next_year_preview(), 18, "#c6ced7")
	next.name = "YearTwoPreview"
	next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_child(next)
	mat.show()
	AudioManager.play("phone_vibrate", -8.0)
	advance.text = film.line("demo_return")
	advance.offset_left = -136
	advance.offset_right = 136
	advance.show()
	_arm_advance()
