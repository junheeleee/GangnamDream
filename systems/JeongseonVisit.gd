extends RefCounted
## A trip is a conversation. We commit it once at the reply from home.
## A save from the old invitation has no trip_replies and keeps its old choices.

const WORDS := preload("res://locale/jeongseon_visit.json")
const DECISION := "arc_sangchul_casino_decision"
const ARRIVAL := "arc_sangchul_casino_arrival"
const OPTIONS := [3, 2, 3, 2]
const HELP_COST := [50000, 20000, 0]
const POTATOES := 8000
const END := 4
const HOME := "current_housing"
const BUS := "intercity_coach_window"
const TERMINAL := "seoul_bus_terminal_departure"
const HILL := "jeongseon_casino_exterior"
const DOOR := "jeongseon_casino_entrance"
const HALL := "casino"
const SOUP := "gukbap_restaurant_night"


# Speakers are indexed within each passage, before the text wraps. The
# stranger tells Minjun his surname at the end of the conversation.
const VOICES := {
	"sms": {0:"sangchul", 2:"sangchul", 3:"player", 4:"sangchul", 5:"player", 7:"sangchul"},
	"accepted": {0:"sangchul"}, "declined": {0:"sangchul", 3:"sangchul", 4:"player", 5:"sangchul"},
	"seat": {1:"player", 2:"sangchul", 3:"player", 6:"sangchul", 7:"player", 8:"sangchul",
		10:"sangchul", 11:"player", 12:"sangchul"},
	"dust": {1:"player", 2:"sangchul"},
	"colleagues": {1:"jo", 3:"sangchul", 5:"heo"},
	"accepted_fee": {0:"jo"}, "asked": {0:"jo"},
	"queue": {1:"player", 2:"sangchul"}, "limit_reply1": {0:"sangchul"},
	"no_clock": {3:"neighbor", 7:"neighbor", 9:"player", 10:"neighbor", 11:"player", 12:"neighbor", 14:"oh"},
	"hours_reply0": {0:"oh"}, "hours_reply1": {0:"oh"},
	"glasses": {1:"oh", 2:"player", 3:"oh", 5:"oh", 7:"player", 8:"oh"},
	"loan_reply1": {0:"oh", 1:"player", 4:"oh", 6:"oh"}, "loan_reply2": {0:"oh", 2:"oh"},
	"mist": {2:"sangchul", 3:"player", 4:"sangchul", 6:"sangchul", 8:"sangchul",
		9:"player", 10:"sangchul"},
	"why": {1:"sangchul"}, "answer0": {0:"sangchul"}, "answer1": {0:"sangchul"},
	"answer2": {0:"sangchul"}, "profession": {0:"sangchul"},
	"missing": {1:"player", 3:"sangchul"}, "aboard": {1:"oh", 5:"oh"},
	"waving": {1:"sangchul"}, "eleven": {2:"sangchul"},
	"next_reply": {1:"sangchul"}, "fare_reply": {0:"sangchul"},
}


static func cut(scene: Dictionary, result: int, source: int) -> Dictionary:
	var key := ""
	var index := source
	if result >= 0:
		if scene.id == DECISION:
			key = "accepted" if result == 0 else "declined"
		elif valid_ticket(str(scene.trip_replies)):
			key = "next_reply" if scene.trip_replies.ends_with("0") else "fare_reply"
	elif source >= 0 and source < scene.trip_pages.size():
		var page: Array = scene.trip_pages[source]
		key = page[0]
		index = page[1]
	var actor: String = VOICES.get(key, {}).get(index, "")
	var portrait := ""
	var remote := key in ["sms", "accepted", "next_reply", "fare_reply"] \
		or (key == "declined" and index < 2) or (key == "eleven" and index >= 1)
	# The passenger is beside the camera on the bus. Keep the empty seat
	# visible. The broker comes into view at the door and by the railing.
	if key == "colleagues" and index < 2:
		portrait = "director_jo"
	elif (key == "declined" and index in [2, 3, 4, 5]) or (key == "dust" and index in [1, 2]) \
			or (key == "colleagues" and index in [2, 3, 4]) or (key == "queue" and index < 3) \
			or (key == "mist" and index > 0) or key in ["why", "answer0", "answer1", "answer2", "praise", "profession"]:
		portrait = "sangchul_normal"
	var face := "jo" if portrait == "director_jo" else "sangchul"
	var channel := "message" if remote else ("narration" if portrait == "" else "in_person")
	var shot := {"channel": channel, "participants": ["player"], "portrait_role": "none",
		"trip_portrait": portrait, "trip_speaker": actor}
	if remote:
		shot.remote_actor = "sangchul"
		shot.state = "sent" if actor == "player" else "received"
		shot.participants.append("sangchul")
	elif portrait != "":
		shot.portrait_role = "present"
		shot.participants.append(face)
	return shot


static func caption(actor: String, player_name: String) -> String:
	if actor == "player":
		return LocaleManager.localize_player_name(player_name)
	if actor == "sangchul":
		return str(ImageRegistry.get_person_info("sangchul_normal").get("name", ""))
	return line("name_" + actor, LocaleManager.language) if actor != "" else ""


static func valid(path: String) -> bool:
	if path.length() > END:
		return false
	for i in path.length():
		if path.unicode_at(i) < 48 or path.unicode_at(i) >= 48 + OPTIONS[i]:
			return false
	return true


# ARRIVAL has a single authored result in all previous saves. Keep its
# index zero even when the player asks for an account number (reply 1).
static func valid_ticket(ticket: String) -> bool:
	return ticket.length() == END + 1 and valid(ticket.left(END)) and ticket[END] in ["0", "1"]


static func cost(ticket: String) -> int:
	if not valid_ticket(ticket):
		return -1
	return POTATOES + int(HELP_COST[int(ticket[2])])


static func close_trip(scene: Dictionary, language: String, reply: int) -> Dictionary:
	var path := str(scene.get("trip_replies", ""))
	if scene.get("id", "") != ARRIVAL or reply not in [0, 1] or not valid_ticket(path + str(reply)):
		return {}
	var ticket := path + str(reply)
	var event := scene.duplicate(true)
	event.trip_replies = ticket
	var option := {"text": line("next_month" if reply == 0 else "fare", language),
		"result_text": line("next_reply" if reply == 0 else "fare_reply", language),
		"result_background": HOME, "effects": {"money": -cost(ticket)}}
	if path[0] != "2":
		option.flags = ["casino_set_limit" if path[0] == "0" else "casino_chips_loaded"]
	event.choices = [option]
	return event


static func resume(source: Dictionary, language: String, context: Dictionary, result: bool,
		receipt: Dictionary, fee: int, waived: bool) -> Dictionary:
	var stored := receipt if result else context
	if stored.get("event_id", stored.get("id", "")) != source.id or not stored.has("trip_replies"):
		return source
	if not stored.trip_replies is String:
		return {}
	var path: String = stored.trip_replies
	if result and source.id == ARRIVAL:
		if not valid_ticket(path) or stored.get("choice_index", -1) != 0:
			return {}
		var last := page(source, language, path.left(END), fee, waived)
		return close_trip(last, language, int(path[END]))
	return page(source, language, path, fee, waived)


static func line(key: String, language: String) -> String:
	return WORDS.data[key][language]


# Cuts follow the source paragraphs. A page can wrap several times in translation.
static func _add(scene: Dictionary, language: String, key: String, where: String,
		cuts: Dictionary = {}) -> void:
	var text := line(key, language)
	if scene.description != "":
		scene.description += "\n\n"
	scene.description += text
	for i in text.split("\n\n", false).size():
		where = cuts.get(i, where)
		scene.paragraph_backgrounds.append(where)
		scene.trip_pages.append([key, i])


static func _prompt(scene: Dictionary, language: String, prefix: String, count: int) -> void:
	for i in count:
		scene.choices.append({"text": line(prefix + str(i), language),
			"choice_kind": "expression", "scene_prompt": true})


static func page(source: Dictionary, language: String, path: String, fee: int, waived: bool) -> Dictionary:
	if not valid(path) or not source.get("id", "") in [DECISION, ARRIVAL]:
		return {}
	var scene := source.duplicate(true)
	for key in ["description_if_known", "description_orthodox", "description_unorthodox"]:
		scene.erase(key)
	scene.portrait = ""
	scene.trip_replies = path
	scene.description = ""
	scene.paragraph_backgrounds = []
	scene.trip_pages = []
	scene.choices = []
	if source.id == DECISION:
		if path != "" or source.choices.size() != 2:
			return {}
		scene.title = line("invite_title", language)
		_add(scene, language, "sms", HOME)
		for i in 2:
			var option: Dictionary = source.choices[i].duplicate(true)
			option.text = line("go" if i == 0 else "stay", language)
			option.result_text = line("accepted" if i == 0 else "declined", language)
			option.result_background = HOME
			if i == 1:
				# Thursday at home, Monday outside the agency, then back home.
				option.result_paragraph_backgrounds = [HOME, HOME, "realestate_office_night",
					"realestate_office_night", "realestate_office_night", "realestate_office_night", HOME]
			scene.choices.append(option)
	else:
		match path.length():
			0:
				scene.title = line("coach_title", language)
				_add(scene, language, "seat", BUS)
				_add(scene, language, "dust", HILL)
				if fee in [0, 1]:
					_add(scene, language, "colleagues", DOOR)
					_add(scene, language, "accepted_fee" if fee == 0 else "asked", DOOR)
					_add(scene, language, "worth", DOOR)
				_add(scene, language, "queue", DOOR)
				_prompt(scene, language, "limit_choice", OPTIONS[0])
			1:
				scene.title = line("time_title", language)
				_add(scene, language, "limit_reply" + path[0], DOOR)
				_add(scene, language, "no_clock", HALL)
				_prompt(scene, language, "hours_choice", OPTIONS[1])
			2:
				scene.title = line("glasses_title", language)
				_add(scene, language, "hours_reply" + path[1], HALL)
				_add(scene, language, "glasses", HALL)
				_prompt(scene, language, "loan_choice", OPTIONS[2])
			3:
				scene.title = line("introduction_title", language)
				_add(scene, language, "loan_reply" + path[2], HALL,
					{3: SOUP, 5: HILL} if path[2] == "1" else {})
				_add(scene, language, "mist", HILL)
				for id in ["ask_why", "ask_me"]:
					scene.choices.append({"text": line(id, language),
						"choice_kind": "expression", "scene_prompt": true})
			END:
				scene.title = line("ride_title", language)
				if path[3] == "0":
					_add(scene, language, "why", HILL)
				else:
					_add(scene, language, "answer" + path[0], HILL)
					_add(scene, language, "praise", HILL)
				_add(scene, language, "profession", HILL)
				_add(scene, language, "departure", BUS)
				_add(scene, language, ["missing", "aboard", "waving"][int(path[2])], BUS,
					{4: TERMINAL} if path[2] == "1" else {})
				_add(scene, language, "ledger", HOME)
				_add(scene, language, "owed" if waived else "paid", HOME)
				_add(scene, language, "eleven", HOME)
				# Only this reply settles the trip. Do not expose it as a preview.
				for key in ["next_month", "fare"]:
					scene.choices.append({"text": line(key, language), "trip_commit": true})
	scene.background = scene.paragraph_backgrounds[0]
	return scene


static func current_receipt(id: String) -> Dictionary:
	for entry in GameState.event_log:
		if entry.get("turn") == GameState.turn and entry.get("event_id") == id:
			return entry
	return {}


static func completed(flags: Dictionary) -> String:
	if not flags.get("casino_arrived", false):
		return ""
	const FLOW := preload("res://systems/FullStoryFlow.gd")
	for rows in flags.get(FLOW.STATE_KEY, {}).get("read_receipts", {}).values():
		for row in rows:
			if row.get("event_id") == ARRIVAL:
				var ticket := str(row.get("trip_replies", ""))
				return ticket if valid_ticket(ticket) else ""
	return ""


static func resolve(source: Dictionary, context: Dictionary, result: bool) -> Dictionary:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const FLOW := preload("res://systems/FullStoryFlow.gd")
	var language: String = LocaleManager.language
	var fee := int(FILM.choice_receipt("arc_y2_fee_price").get("choice_index", -1))
	var waived: bool = FILM.choice_receipt("arc_y1_room_viewing").get("choice_index", -1) == 0
	var id := str(source.id)
	if result:
		return resume(source, language, {}, true, current_receipt(id), fee, waived)
	if context.get("event_id", context.get("id")) == id:
		return resume(source, language, context, false, {}, fee, waived)
	if id == DECISION:
		# The old decision was a follow-up to the people or budget question.
		if not DECISION in FLOW.snapshot().get("chain", {}).get("roots", []):
			return source
	elif id == ARRIVAL:
		var decision := current_receipt(DECISION)
		if decision.get("trip_replies") != "" or decision.get("choice_index") != 0:
			return source
	else:
		return source
	return page(source, language, "", fee, waived)


static func step(scene: Dictionary, index: int) -> Dictionary:
	if scene.id != ARRIVAL or not scene.has("trip_replies"):
		return {}
	var path: String = scene.trip_replies
	if not valid(path) or index < 0 or index >= scene.choices.size():
		return {}
	if path.length() == END:
		return close_trip(scene, LocaleManager.language, index)
	var source: Dictionary = DataRegistry.find_event(ARRIVAL)
	return resolve(source, {"event_id": ARRIVAL, "trip_replies": path + str(index)}, false)


static func can_commit(scene: Dictionary, option: Dictionary) -> bool:
	if not current_receipt(scene.id).is_empty() or option.get("scene_prompt", false):
		return false
	if scene.id == DECISION:
		return scene.trip_replies == "" and option in scene.choices
	if scene.id != ARRIVAL or not valid_ticket(str(scene.trip_replies)):
		return false
	var record := current_receipt(DECISION)
	if record.get("trip_replies") != "" or record.get("choice_index") != 0:
		return false
	var ticket := str(scene.trip_replies)
	return close_trip({"id": ARRIVAL, "trip_replies": ticket.left(END)},
		LocaleManager.language, int(ticket[END])).choices[0] == option
