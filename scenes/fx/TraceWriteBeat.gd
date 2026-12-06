extends Control
## Hands-on beat: trace a short line of handwriting in the notebook (ORDER-843 I2).
##
## The ink follows the hand left to right over a faint guide. Every input moves
## the same pen: mouse/touch drag to the right, left stick or D-pad right, or
## hold South / Enter to let the pen run on its own. Letting go stops the pen
## where it is; nothing is lost. StoryMode._on_advance() completes the line at
## once for automated flows.
##
## Notebook artwork carries its own ruled-page coordinates.

signal completed(text: String)

const NOTEBOOK_WRITING := preload("res://scenes/fx/NotebookWriting.gd")
const LOCATIONS: JSON = preload("res://content/meta/hands_on_locations.json")

const PEN_SPEED := 0.42        # line fraction per second while held
const STICK_DEADZONE := 0.35

var line_text := ""
var file_record := false
## Optional heading above the line (a form's "Signature" box, for instance).
var caption := ""
var backdrop_path := ""
var font_path := ""

var _hold_hint: Label
var _phone_record := false
var _progress := 0.0
var _done := false
var _dragging := false
var _held := false
var _clip: Control = null
var _ink: Label = null
var _guide: Label = null
var _nib: ColorRect = null
var _writing: NOTEBOOK_WRITING
var _scratch_cooldown := 0.0


func _ready() -> void:
	var surfaces: Dictionary = LOCATIONS.data.notebook_pages
	var id := backdrop_path.get_file().get_basename()
	_phone_record = file_record and backdrop_path.ends_with("hangang_phone.jpg")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	# Right on the stick or D-pad moves the pen, never the focus.
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		set_focus_neighbor(side, NodePath("."))
	var veil := ColorRect.new()
	veil.color = Color(0.0, 0.0, 0.0, 0.5)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	if not backdrop_path.is_empty() and ResourceLoader.exists(backdrop_path):
		var art := TextureRect.new()
		art.name = "HandsOnArtwork"
		var path := ImageRegistry.notebook_art_for_year(backdrop_path, GameState.get_run_year_index()) if surfaces.has(id) else backdrop_path
		art.texture = load(path)
		if has_meta("hands_on_grade"):
			art.material = get_meta("hands_on_grade")
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
	if surfaces.has(id):
		_writing = NOTEBOOK_WRITING.new()
		_writing.name = "NotebookPage"
		_writing.page = surfaces[id]
		_writing.writing_font = load(font_path) if ResourceLoader.exists(font_path) else get_theme_default_font()
		_writing.inscription = line_text if caption.is_empty() else caption + "\n" + line_text
		add_child(_writing)
		if not bool(SaveManager.get_setting("simplify_hands_on", false)):
			_hold_hint = Label.new()
			_hold_hint.name = "WriteHoldHint"
			_hold_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_hold_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_hold_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
			_hold_hint.offset_top = -62
			_hold_hint.offset_bottom = -20
			UIStyle.beat_text(_hold_hint, 22, Color.WHITE)
			_hold_hint.add_theme_constant_override("outline_size", 5)
			_hold_hint.add_theme_color_override("font_outline_color", Color(0.07, 0.06, 0.05, 0.9))
			add_child(_hold_hint)
			ControllerHints.input_mode_changed.connect(_refresh_hold_hint)
			_refresh_hold_hint()
	else:
		_build_page()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	call_deferred("grab_focus")


func _refresh_hold_hint(_mode := 0, _brand := 0) -> void:
	var strings: Dictionary = preload("res://locale/hands_on.json").data["hands_on.notebook.hold"]
	_hold_hint.text = str(strings[LocaleManager.language]).format({"button": ControllerHints.south()})


func set_write_held(pressed: bool) -> void:
	_held = pressed and not _done


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held = false
		_dragging = false


func _build_page() -> void:
	var page := PanelContainer.new()
	page.name = "NotebookPage"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var painted := not backdrop_path.is_empty() and ResourceLoader.exists(backdrop_path)
	if painted:
		page.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		# Positions are on the physical page (or the W209 PDF field) in each insert.
		var line := Rect2(0.26, 0.57, 0.32, 0.0)
		match backdrop_path.get_file():
			"signature_form.jpg": line = Rect2(0.51, 0.695, 0.23, 0.0)
			"signature_review.jpg": line = Rect2(0.49, 0.80, 0.24, 0.0)
			"signature_electronic.jpg": line = Rect2(0.33, 0.457, 0.32, 0.0)
			"studio_signature_electronic.jpg": line = Rect2(0.315, 0.57, 0.30, 0.0)
			"villa_signature_electronic.jpg": line = Rect2(0.335, 0.559, 0.275, 0.0)
			"apartment_signature_electronic.jpg": line = Rect2(0.335, 0.511, 0.314, 0.0)
			"gangnam_signature_electronic.jpg": line = Rect2(0.33, 0.48, 0.34, 0.0)
			"newlywed_signature_electronic.jpg": line = Rect2(0.325, 0.574, 0.301, 0.0)
			"alley_statement.jpg": line = Rect2(0.39, 0.49, 0.34, 0.0)
			"hangang_phone.jpg": line = Rect2(0.39, 0.48, 0.22, 0.0)
			"shop_printout.jpg": line = Rect2(0.34, 0.55, 0.21, 0.0)
			"signature_intake.jpg": line = Rect2(0.24, 0.67, 0.48, 0.0)
		page.anchor_left = line.position.x
		page.anchor_right = line.end.x
		page.anchor_top = line.position.y
		page.anchor_bottom = page.anchor_top
	else:
		UIStyle.beat_panel(page, Color(0.86, 0.83, 0.76, 0.93), Vector4(48, 56, 48, 56))
		# Sits over the notebook in the scene, tilted like a page under the hand.
		page.anchor_left = 0.4
		page.anchor_right = 0.4
		page.anchor_top = 0.44
		page.anchor_bottom = 0.44
		page.offset_left = -330
		page.offset_right = 330
		page.offset_top = -170
		page.offset_bottom = 170
		page.pivot_offset = Vector2(330, 170)
		page.rotation = deg_to_rad(-2.5)
	add_child(page)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2 if painted else 26)
	page.add_child(column)
	if not caption.is_empty():
		var heading := Label.new()
		heading.text = caption
		UIStyle.beat_text(heading, 18, Color(0.18, 0.2, 0.26, 0.85))
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(heading)
	# The first line stays empty: its purpose is written by the next choice.
	var first_line := ColorRect.new()
	first_line.custom_minimum_size = Vector2(0, 2)
	first_line.color = Color(0.25, 0.27, 0.32, 0.35)
	first_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	first_line.visible = not painted
	column.add_child(first_line)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 72)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.clip_contents = true
	column.add_child(holder)
	var font: Font = null
	if not font_path.is_empty() and ResourceLoader.exists(font_path):
		font = load(font_path)
	_guide = _line_label(Color(0.18, 0.2, 0.26, 0.22), font)
	holder.add_child(_guide)
	if file_record:
		# The selected copy slides off the phone or down into the envelope.
		UIStyle.beat_text(_guide, 24, Color(UIStyle.C_TEXT_PRIMARY) if _phone_record else Color(UIStyle.C_BORDER_SUBTLE))
		_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.position = Vector2.ZERO
	_clip.size = Vector2(0, 72)
	holder.add_child(_clip)
	_ink = _line_label(Color(0.1, 0.12, 0.2, 1.0), font)
	_clip.add_child(_ink)
	_nib = ColorRect.new()
	_nib.color = Color(0.1, 0.12, 0.2, 0.85)
	_nib.size = Vector2(3, 46)
	_nib.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_nib)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.25, 0.27, 0.32, 0.35)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.visible = not painted
	column.add_child(rule)


func _line_label(color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = line_text
	UIStyle.beat_text(label, 32 if not caption.is_empty() else 42, color)
	if font != null:
		label.add_theme_font_override("font", font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(0, 6)
	return label


func _line_width() -> float:
	if not is_instance_valid(_guide):
		return 1.0
	return maxf(1.0, _guide.get_minimum_size().x)


func _process(delta: float) -> void:
	if _done:
		return
	var push := 0.0
	if _held:
		push = PEN_SPEED
	var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if stick > STICK_DEADZONE:
		push = maxf(push, PEN_SPEED * stick)
	if Input.is_action_pressed("ui_right"):
		push = maxf(push, PEN_SPEED)
	if push > 0.0:
		_advance(push * delta)
	_scratch_cooldown = maxf(0.0, _scratch_cooldown - delta)
	_layout_ink()


func _advance(amount: float) -> void:
	if _done or amount <= 0.0:
		return
	_progress = clampf(_progress + amount, 0.0, 1.0)
	if not file_record and _scratch_cooldown <= 0.0:
		AudioManager.play("pen_write", -12.0)
		AudioManager._pulse_gamepad(0.06, 0.0, 0.05)
		_scratch_cooldown = 0.32
	if _progress >= 1.0:
		_finish()


func _layout_ink() -> void:
	if is_instance_valid(_writing):
		_writing.set_written(_progress)
		return
	if not is_instance_valid(_clip):
		return
	if file_record:
		_nib.hide()
		_clip.hide()
		var holder := _guide.get_parent() as Control
		var distance := holder.size * _progress
		_guide.position = Vector2(distance.x, 0.0) if _phone_record else Vector2(0.0, distance.y)
		return
	var distance := _line_width() * _progress
	var available := maxf(1.0, (_clip.get_parent() as Control).size.x - 4.0)
	var scroll := maxf(0.0, distance - available)
	_guide.position.x = -scroll
	_ink.position.x = -scroll
	_clip.size = Vector2(minf(distance, available), 72)
	_nib.position = Vector2(_clip.size.x, 14)
	_nib.visible = not _done


func _gui_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_advance_drag((event as InputEventMouseMotion).relative)
		accept_event()
	elif event is InputEventScreenDrag:
		_advance_drag((event as InputEventScreenDrag).relative)
		accept_event()


func _advance_drag(delta: Vector2) -> void:
	_advance(_writing.drag_fraction(delta) if is_instance_valid(_writing) else delta.x / _line_width())


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action("ui_accept"):
		if not event.is_echo():
			set_write_held(event.is_pressed())
		get_viewport().set_input_as_handled()


## Story advance (automation, simplified interactions) writes the line at once.
func auto_complete() -> void:
	if _done:
		return
	_progress = 1.0
	_layout_ink()
	_finish(true)


func _finish(instant: bool = false) -> void:
	_done = true
	if is_instance_valid(_hold_hint):
		_hold_hint.hide()
	_held = false
	_layout_ink()
	var sound := "ink_decision"
	if file_record:
		sound = "keyboard_phone" if _phone_record else "paper_handle"
	AudioManager.play(sound, -8.0)
	if instant:
		completed.emit(line_text)
		return
	var tween := create_tween()
	tween.tween_interval(0.9)
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(func(): completed.emit(line_text))
