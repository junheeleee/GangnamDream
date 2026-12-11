extends RefCounted
## Facts observed during one run. A missing week or choice in a legacy save stays unknown.

static func from_save(data: Dictionary) -> Dictionary:
	if data.get("story_facts") is Dictionary:
		var book: Dictionary = data.story_facts
		if book.is_empty():
			return {}
		var scenes := {}
		if book.get("scenes") is Dictionary:
			for id in book.scenes:
				var raw: Variant = book.scenes[id]
				if not raw is Dictionary or not raw.get("count") is float and not raw.get("count") is int:
					continue
				var row: Dictionary = raw.duplicate(true)
				var indices: Array = []
				var stored: Variant = row.get("choices", [row.get("choice")])
				if stored is Array:
					for index in stored:
						if (index is int or index is float) and index >= 0 and int(index) not in indices:
							indices.append(int(index))
				row.choices = indices
				scenes[id] = row
		var knows := {}
		if book.get("knows") is Dictionary:
			for person in book.knows:
				if book.knows[person] is Dictionary:
					knows[person] = book.knows[person].duplicate()
		return {"scenes": scenes, "knows": knows}
	var scenes := {}
	var flags: Variant = data.get("flags", {})
	if flags is Dictionary:
		for key in flags:
			if key is String and key.ends_with("_seen") and flags[key]:
				var id: String = key.trim_suffix("_seen")
				if not DataRegistry.find_event(id).is_empty():
					scenes[id] = {"first_week": null, "last_week": null, "count": 1, "choice": null, "choices": []}
	return {} if scenes.is_empty() else {"scenes": scenes, "knows": {}}

static func record(book: Dictionary, id: String, index: int, week: int) -> void:
	if id.is_empty():
		return
	if not book.has("scenes"):
		book.scenes = {}
	if not book.has("knows"):
		book.knows = {}
	var row: Dictionary = book.scenes.get(id, {"first_week": week, "count": 0})
	row.last_week = week
	row.count = int(row.count) + 1
	row.choice = index if index >= 0 else null
	var choices: Array = row.get("choices", [])
	if index >= 0 and index not in choices:
		choices.append(index)
	row.choices = choices
	book.scenes[id] = row
	var rules: Dictionary = DataRegistry.find_story_rule(id).get("choices", {})
	var facts: Dictionary = rules.get(str(index), {}).get("facts", {})
	for item in facts.get("establish", []):
		var known: Dictionary = book.knows.get(item.who, {})
		if not known.has(item.fact):
			known[item.fact] = week
		book.knows[item.who] = known

# M22 may end at the bus stop without exchanging numbers. Older saves may
# instead have completed the lease-renewal scene on the unattached route.
static func _m22_ended_without_contact(flags: Dictionary) -> bool:
	if not flags.get("arc_jiyeon_offer_seen", false):
		return bool(flags.get("arc_y2_relationship_fork_unattached_seen", false))
	if not flags.get("jiyeon_refused_coffee", false):
		return false
	if flags.get("jiyeon_shared_phone", false) or flags.get("jiyeon_had_coffee", false) \
			or flags.get("jiyeon_honest", false) or flags.get("jiyeon_kept_cafe_appointment", false):
		return false
	# Old first-year invitations could exchange numbers before the flag existed.
	return not preload("res://systems/YearOneFilm.gd").read("arc_y1_jiyeon_second_crossing")


static func context(at_turn: int, flags: Variant = null) -> Dictionary:
	var job := GameState.current_job.duplicate()
	job.tenure = GameState.job_tenure
	var assets: float = GameState.get_total_asset_value()
	var scenes: Dictionary = GameState.story_facts.get("scenes", {})
	var chose := {}
	var since := {}
	for id in scenes:
		var scene: Dictionary = scenes[id]
		for index in scene.get("choices", [scene.get("choice")]):
			if index != null:
				chose["%s:%d" % [id, int(index)]] = true
		since[id] = null if scene.get("first_week") == null else at_turn - int(scene.first_week)
	var current_flags: Dictionary = GameState.flags if flags == null else flags
	return {
		"w112_unattached": at_turn == 112 and _m22_ended_without_contact(current_flags),
		"turn": at_turn, "week": at_turn, "month": floori(float(at_turn - 1) / 4.0) % 12 + 1,
		"money": GameState.money, "assets": assets, "loans": GameState.loans,
		"log": GameState.action_log.slice(maxi(0, GameState.action_log.size() - 8)).map(
			func(entry): return "%s|%s" % [entry.get("turn", ""), entry.get("message", "")]),
		"holdings": GameState.portfolio, "inventory": GameState.inventory, "housing": GameState.housing,
		"job": GameState.current_job.get("id", ""), "health": GameState.health, "mental": GameState.mental,
		"player": {"job": job, "investment_skill": GameState.investment_skill, "total_asset_value": assets},
		"cast": GameState.cast, "flags": current_flags,
		"seen": scenes, "chose": chose, "since": since, "knows": GameState.story_facts.get("knows", {})
	}
