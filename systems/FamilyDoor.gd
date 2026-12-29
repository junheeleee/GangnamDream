extends RefCounted
## Bind the story to a particular family visit. A chain opened by a previous
## build keeps the old choices, even at the same date and with the same ID.
const H := preload("res://systems/FamilyDoorHistory.gd")
const SCENE := preload("res://systems/FamilyDoorScene.gd")
const MEMORY := preload("res://systems/FamilyDoorMemory.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")


static func father_here() -> bool:
	return not GameState.flags.get("father_passed", false) \
		and not GameState.flags.get("arc_father_passing_seen", false) \
		and GameState.cast.get("father", {}).get("stage", "") != "passed"


static func _state() -> Dictionary:
	return GameState.flags.get(FLOW.STATE_KEY, {})


static func history(state: Dictionary) -> Variant:
	var reads := {}
	var receipts: Dictionary = state.get("read_receipts", {})
	for key in ["89","91","92","96"]:
		if receipts.has(key):
			reads[key] = receipts[key]
	return H.read(reads, GameState.event_log)


static func _chain_is_new(state: Dictionary) -> bool:
	var chain: Dictionary = state.get("chain", {})
	return chain.get("family_visit") is bool and chain.family_visit and chain.get("turn") == 89 \
		and H.VISIT in chain.get("roots", [])


static func active(id: String) -> bool:
	if id not in H.ORDER or not FLOW.is_full_run():
		return false
	var state := _state()
	if _chain_is_new(state):
		return true
	for row in state.get("read_receipts",{}).get("89",[]):
		if row is Dictionary and row.get("event_id") == H.VISIT and row.has("family_door"):
			return true
	return false


static func _current(id: String) -> bool:
	var chain: Dictionary = _state().get("chain", {})
	var pending: Array = chain.get("pending_event_ids", [])
	return active(id) and chain.get("turn") == GameState.turn and not chain.get("closed", true) \
		and not pending.is_empty() and pending.front() == id and father_here()


static func _stamp(id: String) -> Dictionary:
	var stamp := {"home": ImageRegistry._housing_background_id(GameState.housing)}
	match id:
		H.VISIT:
			stamp["told"] = MEMORY.told_last_december(GameState.event_log)
			stamp["scarf"] = MEMORY.received_scarf()
		H.TRAVEL:
			stamp["contact"] = MEMORY.can_call(GameState.turn)
			stamp["fare"] = MEMORY.heard_fare(GameState.flags)
		H.CLOSE:
			stamp["greet"] = MEMORY.can_call(GameState.turn)
	return stamp


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not active(id):
		return {} if context.has("family_door") else source
	if not context.get("event_id", id) == id:
		return {}
	var prior: Variant = history(_state())
	if prior == null:
		return {}
	if result:
		if not prior.has(id):
			return {}
		var row: Dictionary = prior[id]
		if GameState.turn != row.turn or context.get("pending_result_choice_index") != row.choice_index \
				or not context.get("family_door") is Dictionary:
			return {}
		if not H.valid_record(id, row.turn, row.choice_index, context.family_door) \
				or H.saved(context.family_door) != row.family_door:
			return {}
		return SCENE.paid(id, row.turn, H.before(id, prior), row.family_door, row.choice_index, lang)
	if not _current(id) or prior.has(id):
		return {}
	var stamp := _stamp(id)
	if context.has("family_door") and context.family_door != stamp:
		return {}
	if context.has("family_ward") and not H._index(context.family_ward, 3):
		return {}
	return SCENE.menu(id, GameState.turn, prior, stamp, lang, int(context.get("family_ward", -1)))


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	var id: String = event.get("id", "")
	if not _current(id) or event.get("family_door") != _stamp(id):
		return {}
	var prior: Variant = history(_state())
	if prior == null or prior.has(id):
		return {}
	return SCENE.press(event, GameState.turn, prior, index, lang, GameState.money)


# Build the selected answer again from the original menu, so a stored scene
# cannot submit an amount, grant a reply or change its choice index.
static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id", "")
	if not active(id):
		return not event.has("family_door") and not event.has("family_choice")
	if not H._index(event.get("family_choice"), H.COUNTS[H.ORDER.find(id)]):
		return false
	var answer := int(event.family_choice)
	if not H.valid_record(id, GameState.turn, answer, event.get("family_door")):
		return false
	var current := {"id":id, "family_door":event.family_door.duplicate()}
	var pick := 1 - answer if id == H.VISIT else answer
	if id == H.WARD and answer != 3:
		current.family_ward = answer
		pick = int(current.family_door.mother)
		current.family_door.erase("mother")
	var next := advance(current, pick, lang)
	if next.get("family_choice") != answer or next.choices != event.get("choices"):
		return false
	return event.choices.find(choice) == answer and not choice.has("scene_prompt")


# The existing story slot determines which other scene owns the week.
# Preserve its place even if the hospital visit falls on the same Saturday.
static func due(week: int) -> String:
	if week not in [91, 92, 96] or week != GameState.turn or not active(H.WARD):
		return ""
	var prior: Variant = history(_state())
	if prior == null:
		return ""
	var id := preload("res://systems/StoryScheduler.gd").pick("family_door",week,GameState.flags,{"father_passed":not father_here()})
	if id.is_empty() or H.ORDER.find(id) != prior.size() or H.due(id,prior) != week:
		return ""
	return id


static func hospital_week(week: int) -> String:
	var scheduled := due(week)
	if scheduled.is_empty():
		return ""
	const SCHEDULE := preload("res://systems/StoryScheduler.gd")
	if week == 92:
		# Leave the usual selectors in charge of the parcel or peer scene.
		var parcel := preload("res://systems/AutumnMeetings.gd").new().due(week)
		if not parcel.is_empty():
			return parcel
		if not SCHEDULE.pick("midpoint_and_peers",week,GameState.flags).is_empty():
			return ""
	if week == 91 and not SCHEDULE.pick("jiyeon_disclosure",week,GameState.flags).is_empty():
		return ""
	return scheduled


static func prepend(roots: Array) -> bool:
	var id := due(GameState.turn)
	if id == "" or roots.has(id) or (id == H.PHONE and not roots.has(H.CLOSE)):
		return false
	roots.push_front(id)
	return true


static func applied(id: String, answer: int) -> Dictionary:
	var prior: Variant = history(_state())
	if prior == null or not prior.has(id):
		return {}
	var row: Dictionary = prior[id]
	if row.turn != GameState.turn or answer != row.choice_index:
		return {}
	return {"family_door":row.family_door.duplicate()}
