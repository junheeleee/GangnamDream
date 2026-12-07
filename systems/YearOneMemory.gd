extends RefCounted
## The run owns the still. Recalling it never enters the original event.
const KEY := "year_one_memory_cuts"
const CRASH := "arc_jiyeon_01_crash"
const WHEEL := "sinchon_crash_impact_rain_dusk"
const INSERT := preload("res://scenes/ui/FirstYearObjectInsert.gd")
const PHONE := preload("res://scenes/ui/DecisionPhone.gd")

static func _cuts() -> Dictionary:
	var stored: Variant = GameState.flags.get(KEY)
	return stored if stored is Dictionary else {}

static func remember(id: String, texture: Texture2D, priority: int) -> void:
	if texture == null or id.is_empty():
		return
	var cuts := _cuts()
	var old: Variant = cuts.get(id)
	if old is Dictionary and int(old.get("priority", -1)) >= priority:
		return
	var path := texture.resource_path
	if not _valid_path(path):
		return
	cuts[id] = {"path": path, "priority": priority}
	GameState.flags[KEY] = cuts

static func _valid_path(path: String) -> bool:
	if path != path.simplify_path() or path.get_extension() not in ["jpg", "png", "webp"]:
		return false
	return ImageRegistry.BACKGROUNDS.find_key(path) != null or ImageRegistry.CG.find_key(path) != null or path in [INSERT.TAG.resource_path, INSERT.CUPS.resource_path, PHONE.CHAIR.resource_path]

static func selected_path() -> String:
	var id := GameState.get_year_scene_selection(1)
	if id.is_empty() or id not in GameState.run_seen_scenes_by_year.get("1", []):
		return ""
	var cuts := _cuts()
	var stored: Variant = cuts.get(id)
	var path := str(stored.get("path", "")) if stored is Dictionary else ""
	if _valid_path(path) and ImageRegistry.has_texture(path):
		return path
	# Older checkpoints only recorded the event and decision. Reconstruct a
	# known cut; never borrow a current house or an unchosen result painting.
	var event: Dictionary = DataRegistry.find_event(id)
	if id == CRASH:
		return ImageRegistry.get_background(WHEEL)
	var cg := str(event.get("cg", ""))
	if not cg.is_empty():
		return ImageRegistry.get_cg(cg)
	var place := str(event.get("background", ""))
	for i in range(GameState.event_log.size() - 1, -1, -1):
		var row: Dictionary = GameState.event_log[i]
		if row.get("event_id") != id:
			continue
		var index := int(row.get("choice_index", -1))
		var choices: Array = event.get("choices", [])
		if index >= 0 and index < choices.size():
			var result_place := str(choices[index].get("result_background", ""))
			if result_place in ImageRegistry.BACKGROUNDS and not result_place.begins_with("current_"):
				place = result_place
		break
	if place == "current_housing" and GameState.housing_months.size() == 1 and GameState.housing_months.has(GameState.housing):
		return ImageRegistry.get_background(place)
	if place in ImageRegistry.BACKGROUNDS and not place.begins_with("current_"):
		return ImageRegistry.get_background(place)
	return ""
