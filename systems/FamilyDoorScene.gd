extends RefCounted
## A menu can contain an intermediate question. Only an answer with
## family_choice may be applied, at the original catalog index.
const H := preload("res://systems/FamilyDoorHistory.gd")
const TEXT := preload("res://systems/FamilyDoorPassages.gd")
const EFFECTS := preload("res://systems/FamilyDoorEffects.gd")
const STAGE := preload("res://systems/FamilyDoorStage.gd")
const WORDS := preload("res://locale/family_door.json")
const ACTING := preload("res://content/meta/family_door_lines.json")


static func passage(keys: Array, language: String) -> Dictionary:
	var text := PackedStringArray()
	var pages := []
	for key in keys:
		var actors: Dictionary = ACTING.data.get(key, {})
		var part: String = WORDS.data.get(key, {}).get(language, "")
		if actors.has("answer") or part.is_empty() or actors.get("voice", []).size() != part.split("\n\n", false).size():
			return {}
		for i in actors.voice.size():
			pages.append([key, i, actors.voice[i]])
		text.append(part)
	return {"text":"\n\n".join(text), "pages":pages} if not pages.is_empty() else {}


static func _choices(id: String, prior: Dictionary, stamp: Dictionary, at: int) -> Array:
	var initial: Array = DataRegistry.find_event(id).get("choices", [])
	if initial.size() != H.COUNTS[H.ORDER.find(id)]:
		return []
	match id:
		H.VISIT: return EFFECTS.meal(initial)
		H.TRAVEL: return EFFECTS.travel(initial, stamp.contact)
		H.WARD: return EFFECTS.door(initial, prior[H.TRAVEL].choice_index == 2)
		H.PHONE: return EFFECTS.father(initial, prior[H.WARD].choice_index != 3, at)
		H.CLOSE: return initial.duplicate(true)
	return []


static func _sections(id: String, prior: Dictionary, stamp: Dictionary, ward: int) -> Array:
	match id:
		H.VISIT: return [TEXT.supper(stamp.home == H.HOMES[0]), ["invite","hide"]]
		H.TRAVEL: return [["collapse"], TEXT.travel_choices(stamp.contact)]
		H.WARD:
			var way: int = prior[H.TRAVEL].choice_index
			if ward == -1:
				return [TEXT.corridor(way == 2), ["stamp","promise","cups","outside"]]
			return [TEXT.bedside(ward, prior[H.VISIT].choice_index == 1, way == 3), ["knock","knee"]]
		H.PHONE: return [["call","pears"], ["hand","fixed"]]
		H.CLOSE: return [TEXT.notebook(prior[H.VISIT].family_door.scarf, prior[H.TRAVEL].choice_index == 3, stamp.greet), []]
	return []


static func menu(id: String, at: int, prior: Dictionary, stamp: Dictionary, lang: String, ward: int = -1) -> Dictionary:
	if not H.valid_start(id, stamp) or H.ORDER.find(id) != prior.size() or H.due(id, prior) != at:
		return {}
	if ward != -1 and (ward not in [0, 1, 2] or id != H.WARD):
		return {}
	var parts := _sections(id, prior, stamp, ward)
	var body := passage(parts[0], lang)
	if body.is_empty():
		return {}
	var start := STAGE.cut(body.pages.front(), stamp.home)
	if start.is_empty():
		return {}
	var event: Dictionary = {"id":id, "title":DataRegistry.find_event(id).get("title",""),
		"description":body.text, "background":start.background, "family_pages":body.pages,
		"family_door":stamp.duplicate(), "choices":[]}
	if ward != -1:
		event.family_ward = ward
	if id == H.CLOSE:
		event.choices = _choices(id, prior, stamp, at)
	else:
		for key: String in parts[1]:
			var label: String = WORDS.data.get(key, {}).get(lang, "")
			if label.is_empty() or ACTING.data[key].get("answer") != event.choices.size():
				return {}
			event.choices.append({"text":label, "choice_kind":"expression", "scene_prompt":true})
		if id == H.VISIT or (id == H.WARD and ward == -1):
			var options := _choices(id, prior, stamp, at)
			for i in options.size():
				event.choices[i].family_cost = -int(options[i].effects.money)
		if id == H.TRAVEL:
			for i in [0, 2]:
				var price := EFFECTS.TICKET if i == 0 else EFFECTS.TRANSFER
				event.choices[i].family_fare = price
				event.choices[i].conditions = {"min_money":price}
	return event


static func _result(id: String, prior: Dictionary, stamp: Dictionary, answer: int) -> Array:
	match id:
		H.VISIT: return TEXT.room(answer == 1, stamp.home == H.HOMES[0])
		H.TRAVEL: return TEXT.travel(answer, stamp.contact, stamp.fare)
		H.WARD:
			if answer == 3:
				return TEXT.bedside(3, false, false)
			return TEXT.mother_reply(answer, int(stamp.mother))
		H.PHONE:
			return TEXT.father_reply(answer, prior[H.WARD].choice_index != 3,
				prior[H.VISIT].choice_index == 1, prior[H.VISIT].family_door.told)
	return []


# Rebuild from the immutable receipt rather than testing the wallet twice.
static func paid(id: String, at: int, prior: Dictionary, stamp: Dictionary, answer: int, lang: String) -> Dictionary:
	if not H.valid_record(id, at, answer, stamp):
		return {}
	var opening := stamp.duplicate()
	var ward := -1
	if id == H.WARD and answer < 3:
		ward = answer
		opening.erase("mother")
	var event := menu(id, at, prior, opening, lang, ward)
	if event.is_empty():
		return {}
	event.family_choice = answer
	event.family_door = H.saved(stamp)
	if id == H.CLOSE:
		event.family_result_pages = []
		var diary: String = event.choices[answer].result_text
		for i in diary.split("\n\n",false).size():
			event.family_result_pages.append(["diary_reply",i,"_"])
		return event
	var options := _choices(id, prior, stamp, at)
	if answer >= options.size():
		return {}
	# The meal returns options in manuscript order. Convert to the original
	# catalog order only when writing a receipt. Hide remains choice zero.
	if id == H.VISIT:
		options.reverse()
	var shown := 1 - answer if id == H.VISIT else answer
	if ward != -1:
		shown = int(stamp.mother)
	var reply := passage(_result(id, prior, stamp, answer), lang)
	if reply.is_empty():
		return {}
	for choice in options:
		for key in ["result_background","result_cg","result_text","text"]:
			choice.erase(key)
	options[answer].text = event.choices[shown].text
	options[answer].result_text = reply.text
	event.choices = options
	event.family_result_pages = reply.pages
	return event


static func press(event: Dictionary, at: int, prior: Dictionary, index: int, lang: String, cash: float) -> Dictionary:
	if event.has("family_choice") or not event.get("family_door") is Dictionary:
		return {}
	var id: String = event.id
	var stamp: Dictionary = event.family_door.duplicate()
	var ward: Variant = event.get("family_ward", -1)
	if event.has("family_ward") and not H._index(ward, 3):
		return {}
	var fresh := menu(id, at, prior, stamp, lang, int(ward))
	if fresh.is_empty() or index < 0 or index >= fresh.choices.size():
		return {}
	var selected: Dictionary = fresh.choices[index]
	if selected.has("family_fare") and (not is_finite(cash) or cash < selected.family_fare):
		return {}
	var answer := 1 - index if id == H.VISIT else index
	if id == H.WARD:
		if ward == -1 and index < 3:
			return menu(id, at, prior, stamp, lang, index)
		if ward != -1:
			stamp["mother"] = index
			answer = int(ward)
	return paid(id, at, prior, stamp, answer, lang)
