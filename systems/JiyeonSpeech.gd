extends RefCounted
## The reunion at the gate and the later café invitation are alternative firsts.
## Both already have durable receipts. Never infer familiarity from a date, a
## romance score, or the marriage conversation (which is shared with Daeun).
const VISITS := preload("res://systems/StoryVisits.gd")
const WORDS := preload("res://locale/jiyeon_speech.json")
const RECORD := "jiyeon_plain_speech"
const POLITE := "jiyeon_polite_speech"
const ARTICLE := "arc_jiyeon_father_records"
const CALL := "jiyeon_article_call"
const CALL_PLAIN := "jiyeon_article_call_plain"
const TICKET := "jiyeon_exam_ticket"
const READINGS := [RECORD, POLITE, CALL, CALL_PLAIN, TICKET]


static func close_now() -> bool:
	if VISITS.daeun_live() or VISITS.any_flag(VISITS.J_END) or VISITS.jiyeon_status() in ["apart", "left"]:
		return false
	var seoul := VISITS.chose(VISITS.SEOUL)
	var cafe := VISITS.chose(VISITS.FEELINGS)
	# An explicit choice outweighs stale flags on an older save.
	if seoul >= 0:
		return seoul == 0
	if cafe >= 0:
		return cafe == 0
	var back := VISITS.chose(VISITS.RETURN)
	if back >= 0:
		return back == 0
	# Dating after the exam is not consent to switch registers.
	if GameState.flags.get("jiyeon_exam_accepted", false):
		return false
	return VISITS.any_flag(["jiyeon_lovers_acknowledged", "jiyeon_romance_started"])


static func owns(id: String) -> bool:
	return id == VISITS.DEPART or WORDS.data[RECORD].has(id) or WORDS.data[POLITE].has(id)


static func live(id: String) -> String:
	# Only a live encounter consults the itinerary. A saved choice and a
	# gallery snapshot carry the exact combination of place and register.
	if id == VISITS.DEPART:
		return TICKET if VISITS.exam_couple() else ""
	if id == ARTICLE and VISITS.busan(GameState.turn):
		return CALL_PLAIN if close_now() else CALL
	if not owns(id):
		return ""
	var reading := RECORD if close_now() else POLITE
	return reading if WORDS.data[reading].has(id) else ""


static func at_result(id: String) -> String:
	if not owns(id) or GameState.event_log.is_empty():
		return ""
	var receipt: Dictionary = GameState.event_log.back()
	if receipt.get("event_id") == id:
		for reading in READINGS:
			if receipt.get(reading) == true:
				return reading
	return ""


static func _text(row: Dictionary, key: String, original: String) -> String:
	# Languages without a change in register share the original line.
	return row.get(key, {}).get(LocaleManager.language, original)


static func _line(id: String, reading: String, key: String, original: String) -> String:
	if reading == CALL_PLAIN:
		# The choice itself is shared with Seoul. Only Korean and Japanese
		# have separate informal replies. Other languages still need the call.
		if key == "text0":
			return _text(WORDS.data[RECORD][id], key, original)
		original = _text(WORDS.data[CALL][id], key, original)
	return _text(WORDS.data[reading][id], key, original)


static func article_presentation(choice: int = -1, paragraph: int = 0) -> Dictionary:
	if choice == 1 and paragraph >= 2:
		return {"channel": "narration", "portrait_role": "none", "nameplate_role": "hidden",
			"scene_location": "current_housing"}
	var reply := choice == 0 and paragraph >= 3
	return {"channel": "message" if reply else "phone", "state": "received" if reply else "connected",
		"scene_location": "current_housing", "remote_actor": "jiyeon", "remote_location": "busan",
		"portrait_role": "remote"}


static func spoken_choice(id: String, index: int, choice: Dictionary, reading: String) -> Dictionary:
	var out := choice.duplicate()
	for field in ["text", "result_text"]:
		if choice.has(field):
			out[field] = _line(id, reading, field + str(index), choice[field])
	return out


static func spoken_event(event: Dictionary, reading: String) -> Dictionary:
	var id := str(event.get("id", ""))
	if reading.is_empty() or not WORDS.data[reading].has(id):
		return event
	# Do not mutate the registry or the choice payload used for effects.
	var out := event.duplicate()
	if reading == TICKET:
		out[TICKET] = true
		out.title = _line(id, reading, "title", event.title)
	if reading in [CALL, CALL_PLAIN]:
		out[CALL] = true
		out.background = "current_housing"
	out.description = _line(id, reading, "description", event.description)
	if event.has("description_if_known"):
		out.description_if_known = event.description_if_known.duplicate()
		for selector in out.description_if_known:
			out.description_if_known[selector] = _line(id, reading, "known/" + selector, event.description_if_known[selector])
	out.choices = event.choices.duplicate()
	for i in out.choices.size():
		out.choices[i] = spoken_choice(id, i, event.choices[i], reading)
	return out


static func pick_key(person: String, lead: int) -> String:
	var family := "PickClose" if person == "jiyeon" and close_now() else "Pick"
	return person + family + str(lead)
