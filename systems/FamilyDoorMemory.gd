extends RefCounted
## Read at the visit, before applying its choice, and retain the answers in
## the visit record. A later gallery view must use that record, not this class.
const FIRST := preload("res://systems/YearOneFilm.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const TRIP := preload("res://systems/JeongseonVisit.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")


static func told_last_december(log: Array) -> bool:
	var found := false
	for row in log:
		if not row is Dictionary or row.get("event_id") not in FIRST.DECEMBER_CALLBACKS.values():
			continue
		var turn: Variant = row.get("turn")
		if typeof(turn) not in [TYPE_INT, TYPE_FLOAT] or turn != 47:
			continue
		var answer: Variant = row.get("choice_index")
		if found or not row.get("december_call") is bool or not row.december_call \
				or typeof(answer) not in [TYPE_INT, TYPE_FLOAT] or answer != 0:
			return false
		found = true
	return found


static func heard_fare(flags: Dictionary) -> bool:
	# A trip to Jeongseon alone is insufficient. A player has to have asked
	# for an account number on the journey back.
	var flow: Variant = flags.get(FLOW.STATE_KEY)
	if not flags.get("casino_arrived") is bool or not flags.casino_arrived or not flow is Dictionary:
		return false
	var receipts: Variant = flow.get("read_receipts")
	if not receipts is Dictionary:
		return false
	var found := false
	for week in receipts:
		var rows: Variant = receipts[week]
		if not rows is Array:
			return false
		for row in rows:
			if not row is Dictionary:
				return false
			if row.get("event_id") != TRIP.ARRIVAL:
				continue
			var turn: Variant = row.get("turn")
			var answer: Variant = row.get("choice_index")
			if found or not row.get("trip_replies") is String \
					or typeof(turn) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(turn) \
					or turn < 1 or turn > 240 or turn != int(turn) or str(int(turn)) != str(week) \
					or typeof(answer) not in [TYPE_INT, TYPE_FLOAT] or answer != 0:
				return false
			found = true
	return found and TRIP.completed(flags).ends_with("1")


static func can_call(week: int) -> bool:
	return VISITS.channel("sangchul", week) in ["phone", "local"]


# Same first_train marker as BarracksReunion.recorded(). Reading it must
# not create an actor in a save where the reunion never happened.
static func received_scarf() -> bool:
	var actor: Variant = GameState.cast.get("jaehyuk")
	var markers: Variant = actor.get("flags") if actor is Dictionary else null
	if not markers is Dictionary:
		return false
	var flag: Variant = markers.get("first_train")
	return flag is bool and flag


static func at_visit() -> Dictionary:
	return {
		"told": told_last_december(GameState.event_log),
		"scarf": received_scarf(),
		"fare": heard_fare(GameState.flags),
		"gosiwon": GameState.housing == "gosiwon",
		"contact": can_call(GameState.turn),
	}
