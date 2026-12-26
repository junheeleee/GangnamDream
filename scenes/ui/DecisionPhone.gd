extends Control
## A story prop under the live choice rail. StoryMode still owns input and saves.
const STRINGS := preload("res://locale/hands_on.json")
const CHAIR := preload("res://assets/interaction/jiyeon_chair.jpg")
const RENT_DESK := preload("res://assets/interaction/rent_offer_desk.jpg")
const OFFICE_KEY := preload("res://assets/interaction/jiyeon_office_key.jpg")
const TICKET := "arc_y3_jiyeon_departure"
const CALL := "arc_jiyeon_year4_call"
const KEY_PHOTO := "arc_jiyeon_year5_return"
const REMOTE_OBJECTS := [TICKET, CALL, KEY_PHOTO]
const WINDOW := preload("res://locale/twenty_window.json")

static func _second_friday() -> bool:
	return GameState.flags.get("twenty_repair_advance", false) and GameState.flags.get("jiyeon_kept_cafe_appointment", false)

const TABLE := "arc_y1_jiyeon_last_table"
const OFFER := "arc_temptation_01"
const JOB_APP := "story_pressure"
const SHIFT := "arc_temptation_clean"

static func line(key: String) -> String:
	return str(STRINGS.data["decision." + key][LocaleManager.language])

static func shift_at_dawn(event_id: String, choice: int, result: bool) -> bool:
	return result and choice == 0 and event_id in [OFFER, SHIFT]

static func can_book_cart() -> bool:
	if GameState.turn not in [37, 69]:
		return false
	for row in GameState.event_log:
		if int(row.get("turn", 0)) in range(1 if GameState.turn == 37 else 49, GameState.turn) and row.get("event_id", "") == "arc_y1_jiyeon_relationship_reentry" and row.get("choice_index", -1) == 0:
			return true
	return false

static func overlapping_evening() -> String:
	if GameState.turn not in [39, 71]:
		return ""
	for row in GameState.event_log:
		if row.get("turn", -1) == GameState.turn - 2 and row.get("event_id", "") == "callback_accepted_job_grind_echo" and row.get("choice_index", -1) == 2:
			return line("evening_booking")
	return ""

static func scene_opening(id: String, original: String) -> String:
	# This recall can also fill a quiet week with only the two fridge choices.
	if id == "callback_accepted_job_grind_echo" and not can_book_cart():
		var next_paragraph := original.find("\n\n")
		if next_paragraph >= 0:
			return line("cart_no_booking") + original.substr(next_paragraph)
	if id == TABLE and _second_friday():
		return WINDOW.data.scene[LocaleManager.language]
	if id == "arc_intro_03_sns":
		return line("sns_open")
	if id == SHIFT and int(GameState.flags.get("casino_shift_travel_week", -1)) == 4:
		return line("journey_echo") + "\n\n" + original
	if id == "health_sleep_debt":
		# A band warning and a crisis can put the same scene in adjacent weeks.
		# Read the latest prior answer, even after resuming an older save.
		for i in range(GameState.event_log.size() - 1, -1, -1):
			var row: Dictionary = GameState.event_log[i]
			if row.get("event_id") != id:
				continue
			var week = row.get("turn")
			if not (week is int or week is float) or week < 1 or week >= GameState.turn or int(week) != week:
				continue
			if row.get("choice_index") == 0: return line("sleep_again")
			if row.get("choice_index") == 1: return line("coffee_again")
			return original
	if id in ["health_exercise_choice", "health_checkup_reminder"]:
		for entry in GameState.event_log:
			if int(entry.get("turn", -1)) == GameState.turn - 1 and entry.get("event_id") == "health_sleep_debt":
				if entry.get("choice_index") == 0 and id == "health_exercise_choice":
					return line("rested") + "\n\n" + original
				if entry.get("choice_index") == 1 and id == "health_checkup_reminder":
					return line("strained") + "\n\n" + original
	return original

static func cart_location() -> String:
	return "seoul_bus_terminal_night" if missed_table() else "convenience_delivery_cart"

static func missed_table() -> bool:
	return GameState.turn in [39, 71] and GameState.flags.get("casino_cart_missed_week", 0) == GameState.turn

func _place(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

class PhoneGlass extends Control:
	func _draw() -> void:
		var shell := UIStyle.panel_style("#151a20", "#8a8984", 26)
		shell.set_border_width_all(3)
		shell.shadow_size = 7
		draw_style_box(shell, Rect2(Vector2.ZERO, size))
		draw_line(Vector2(size.x * 0.42, 14), Vector2(size.x * 0.58, 14), Color("#394047ec"), 4)
		draw_line(Vector2(size.x * 0.40, size.y - 9), Vector2(size.x * 0.60, size.y - 9), Color("#62696f"), 3)

func _paper(parent: Control, color: String, rect: Rect2, rounded: int) -> Panel:
	var p := Panel.new()
	parent.add_child(p)
	_place(p, rect.position.x, rect.position.y, rect.end.x, rect.end.y)
	UIStyle.override_stylebox(p, "panel", UIStyle.panel_style(color, "#777068", rounded))
	return p

func _caption(parent: Control, value: String, color: String, rect: Rect2, font_size: int) -> void:
	var label := UIStyle.make_label(value, font_size, color)
	parent.add_child(label)
	_place(label, rect.position.x, rect.position.y, rect.end.x, rect.end.y)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func display_sender() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var notice := _paper(self, "#202327", Rect2(0.33, 0.17, 0.34, 0.09), 12)
	_caption(notice, "18:47     " + line("contact"), "#f1e9da", Rect2(0.08, 0, 0.84, 1), 22)

func display_question(question: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := _paper(self, "#1a1b1b", Rect2(0.08, 0.28, 0.48, 0.11), 3)
	_caption(band, question, "#f4eade", Rect2(0.05, 0, 0.9, 1), 26)

func display_wallet(wallet: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slip := _paper(self, "#ddd2b8", Rect2(0.09, 0.16, 0.66, 0.12), 2)
	slip.material = UIStyle.ui_material_for("document")
	_caption(slip, wallet, "#302a22", Rect2(0.04, 0, 0.92, 1), 22)

func display(event_id: String, conflict: String, reply: String = "", answer: String = "", reading: bool = false) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if event_id == OFFER:
		var desk := TextureRect.new()
		add_child(desk)
		_place(desk, 0, 0, 1, 1)
		desk.texture = RENT_DESK
		desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		desk.stretch_mode = TextureRect.STRETCH_SCALE
		_caption(self, line("rent_memo"), "#322c24", Rect2(0.13, 0.34, 0.33, 0.17), 27)
		_caption(self, line("offer_sms"), "#f1ede4", Rect2(0.607, 0.13, 0.134, 0.40), 19)
		return
	var phone := PhoneGlass.new()
	add_child(phone)
	_place(phone, 0.27, 0.045, 0.73, (0.73 if reading else 0.95) if reply.is_empty() else 0.60)
	_caption(phone, (line("late") if event_id == TABLE and missed_table() else "18:47") + "     " + line("contact"), "#eee5d4", Rect2(0.06, 0.015, 0.88, 0.095), 21)
	if not reply.is_empty():
		_caption(phone, reply, "#e3d2b6", Rect2(0.16, 0.16, 0.76, 0.30), 21)
		_caption(phone, answer, "#f3efdf", Rect2(0.06, 0.50, 0.84, 0.38), 22)
		return
	var image := TextureRect.new()
	phone.add_child(image)
	_place(image, 0.04, 0.13, 0.96, 0.70 if reading else 0.53)
	image.texture = CHAIR
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_caption(phone, WINDOW.data.message[LocaleManager.language] if _second_friday() else line("chair_invite"), "#f5eee0", Rect2(0.06, 0.72 if reading else 0.54, 0.88, 0.11), 22)
	if not reading and not conflict.is_empty():
		_caption(phone, conflict, "#d8bb91", Rect2(0.06, 0.65, 0.88, 0.075), 17)

func display_remote(id: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var phone := PhoneGlass.new()
	add_child(phone)
	_place(phone, 0.33, 0.055, 0.67, 0.59)
	_caption(phone, line("contact"), "#eee5d4", Rect2(0.08, 0.07, 0.84, 0.16), 24)
	if id == KEY_PHOTO:
		var photo := TextureRect.new()
		phone.add_child(photo)
		_place(photo, 0.045, 0.26, 0.955, 0.77)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.texture = OFFICE_KEY
		_caption(phone, line("key_district"), "#e4dfd0", Rect2(0.08, 0.78, 0.86, 0.14), 18)
	elif id == TICKET:
		var ticket := _paper(phone, "#d7d6cb", Rect2(0.055, 0.29, 0.89, 0.50), 3)
		_caption(ticket, line("seoul_busan"), "#202425", Rect2(0.07, 0.08, 0.88, 0.51), 28)
		_caption(ticket, line("one_way"), "#495050", Rect2(0.08, 0.60, 0.84, 0.30), 19)
	else:
		_caption(phone, line("voice_call"), "#bac9c7", Rect2(0.08, 0.39, 0.84, 0.25), 23)
