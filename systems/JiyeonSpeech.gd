extends RefCounted
## The reunion at the gate and the later café invitation are alternative firsts.
## Both already have durable receipts. Never infer familiarity from a date, a
## romance score, or the marriage conversation (which is shared with Daeun).
const VISITS := preload("res://systems/StoryVisits.gd")
const WORDS := preload("res://locale/jiyeon_speech.json")
const RECORD := "jiyeon_plain_speech"
const POLITE := "jiyeon_polite_speech"
const READINGS := [RECORD, POLITE]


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
	return VISITS.any_flag(["jiyeon_lovers_acknowledged", "jiyeon_romance_started"])


static func owns(id: String) -> bool:
	return WORDS.data[RECORD].has(id) or WORDS.data[POLITE].has(id)


static func live(id: String) -> String:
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


static func spoken_choice(id: String, index: int, choice: Dictionary, reading: String) -> Dictionary:
	var row: Dictionary = WORDS.data[reading][id]
	var out := choice.duplicate()
	for field in ["text", "result_text"]:
		if choice.has(field):
			out[field] = _text(row, field + str(index), choice[field])
	return out


static func spoken_event(event: Dictionary, reading: String) -> Dictionary:
	var id := str(event.get("id", ""))
	if reading.is_empty() or not WORDS.data[reading].has(id):
		return event
	# Only text is projected. Leave the registry, option indices, branching,
	# costs and all other authored fields intact.
	var row: Dictionary = WORDS.data[reading][id]
	var out := event.duplicate()
	out.description = _text(row, "description", event.description)
	if event.has("description_if_known"):
		out.description_if_known = event.description_if_known.duplicate()
		for selector in out.description_if_known:
			out.description_if_known[selector] = _text(row, "known/" + selector, event.description_if_known[selector])
	out.choices = event.choices.duplicate()
	for i in out.choices.size():
		out.choices[i] = spoken_choice(id, i, event.choices[i], reading)
	return out


static func pick_key(person: String, lead: int) -> String:
	var family := "PickClose" if person == "jiyeon" and close_now() else "Pick"
	return person + family + str(lead)
