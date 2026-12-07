extends Control
## A story prop under the live choice rail. StoryMode still owns input and saves.
const STRINGS := preload("res://locale/hands_on.json")
const CHAIR := preload("res://assets/interaction/jiyeon_chair.jpg")
const TABLE := "arc_y1_jiyeon_last_table"
const OFFER := "arc_temptation_01"
const SHIFT := "arc_temptation_clean"

static func line(key: String) -> String:
	return str(STRINGS.data["decision." + key][LocaleManager.language])

static func shift_at_dawn(event_id: String, choice: int, result: bool) -> bool:
	return result and choice == 0 and event_id in [OFFER, SHIFT]

static func can_book_cart() -> bool:
	if GameState.turn != 37:
		return false
	for row in GameState.event_log:
		if row.get("turn", -1) == 35 and row.get("event_id", "") == "arc_y1_jiyeon_relationship_reentry" and row.get("choice_index", -1) == 0:
			return true
	return false

static func overlapping_evening() -> String:
	if GameState.turn != 39:
		return ""
	for row in GameState.event_log:
		if row.get("turn", -1) == 37 and row.get("event_id", "") == "callback_accepted_job_grind_echo" and row.get("choice_index", -1) == 2:
			return line("evening_booking")
	return ""

static func scene_opening(id: String, original: String) -> String:
	if id == "arc_intro_03_sns":
		return line("sns_open")
	if id == SHIFT and int(GameState.flags.get("casino_shift_travel_week", -1)) == 4:
		return line("journey_echo") + "\n\n" + original
	if id in ["health_exercise_choice", "health_checkup_reminder"]:
		for entry in GameState.event_log:
			if int(entry.get("turn", -1)) == GameState.turn - 1 and entry.get("event_id") == "health_sleep_debt":
				if entry.get("choice_index") == 0 and id == "health_exercise_choice":
					return line("rested") + "\n\n" + original
				if entry.get("choice_index") == 1 and id == "health_checkup_reminder":
					return line("strained") + "\n\n" + original
	return original

static func cart_location() -> String:
	return "seoul_bus_terminal_night" if missed_table() else "convenience_night_steps"

static func missed_table() -> bool:
	return GameState.turn == 39 and GameState.flags.get("casino_cart_missed_week", 0) == GameState.turn

func _place(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

class PhoneGlass extends Control:
	func _draw() -> void:
		var shell := StyleBoxFlat.new()
		shell.bg_color = Color("#151a20")
		shell.border_color = Color("#8a8984")
		shell.set_corner_radius_all(26)
		shell.set_border_width_all(3)
		shell.shadow_size = 7
		draw_style_box(shell, Rect2(Vector2.ZERO, size))
		draw_line(Vector2(size.x * 0.42, 14), Vector2(size.x * 0.58, 14), Color("#383e44"), 4)
		draw_line(Vector2(size.x * 0.40, size.y - 9), Vector2(size.x * 0.60, size.y - 9), Color("#767b7d"), 3)

func _paper(parent: Control, color: String, rect: Rect2, rounded: int) -> Panel:
	var p := Panel.new()
	parent.add_child(p)
	_place(p, rect.position.x, rect.position.y, rect.end.x, rect.end.y)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(rounded)
	style.border_color = Color("#777068")
	style.set_border_width_all(1)
	p.add_theme_stylebox_override("panel", style)
	return p

func _caption(parent: Control, value: String, color: String, rect: Rect2, font_size: int) -> void:
	var label := UIStyle.make_label(value, font_size, color)
	parent.add_child(label)
	_place(label, rect.position.x, rect.position.y, rect.end.x, rect.end.y)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func display_wallet(wallet: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slip := _paper(self, "#ddd2b8", Rect2(0.09, 0.16, 0.66, 0.12), 2)
	_caption(slip, wallet, "#302a22", Rect2(0.04, 0, 0.92, 1), 22)

func display(event_id: String, conflict: String, reply: String = "", answer: String = "") -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if event_id == OFFER:
		var memo := _paper(self, "#ddd2b8", Rect2(0.09, 0.15, 0.32, 0.16), 2)
		_caption(memo, line("rent_memo"), "#302a22", Rect2(0.07, 0, 0.88, 1), 23)
		var sms := _paper(self, "#242b32", Rect2(0.44, 0.15, 0.45, 0.22), 12)
		_caption(sms, line("offer_sms"), "#efece4", Rect2(0.06, 0, 0.89, 1), 22)
		return
	var phone := PhoneGlass.new()
	add_child(phone)
	_place(phone, 0.32, 0.07, 0.68, 0.95 if reply.is_empty() else 0.60)
	_caption(phone, (line("late") if event_id == TABLE and missed_table() else "18:47") + "     " + line("contact"), "#eee5d4", Rect2(0.06, 0.015, 0.88, 0.095), 21)
	if not reply.is_empty():
		_caption(phone, reply, "#e3d2b6", Rect2(0.16, 0.16, 0.76, 0.30), 21)
		_caption(phone, answer, "#f3efdf", Rect2(0.06, 0.50, 0.84, 0.38), 22)
		return
	var image := TextureRect.new()
	phone.add_child(image)
	_place(image, 0.05, 0.12, 0.95, 0.48)
	image.texture = CHAIR
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_caption(phone, line("chair_invite"), "#f5eee0", Rect2(0.06, 0.50, 0.88, 0.11), 22)
	if not conflict.is_empty():
		_caption(phone, conflict, "#d8bb91", Rect2(0.06, 0.61, 0.88, 0.08), 17)
