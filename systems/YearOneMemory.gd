extends RefCounted
## The run owns the still. Recalling it never enters the original event.
const KEY := "year_one_memory_cuts"
const CRASH := "arc_jiyeon_01_crash"
const WHEEL := "sinchon_crash_impact_rain_dusk"
const INSERT := preload("res://scenes/ui/FirstYearObjectInsert.gd")
const PHONE := preload("res://scenes/ui/DecisionPhone.gd")

static func _cuts(year: int) -> Dictionary:
	var by_year: Dictionary = GameState.flags.get("later_year_memory_cuts", {})
	var stored: Variant = GameState.flags.get(KEY) if year == 1 else by_year.get(str(year))
	return stored if stored is Dictionary else {}

static func remember(id: String, texture: Texture2D, priority: int) -> void:
	if texture == null or id.is_empty():
		return
	var year := GameState.get_run_year_index()
	var cuts := _cuts(year)
	var old: Variant = cuts.get(id)
	if old is Dictionary and int(old.get("priority", -1)) >= priority:
		return
	var path := texture.resource_path
	if not _valid_path(path):
		return
	cuts[id] = {"path": path, "priority": priority}
	if year == 1:
		GameState.flags[KEY] = cuts
	else:
		var by_year: Dictionary = GameState.flags.get("later_year_memory_cuts", {})
		by_year[str(year)] = cuts
		GameState.flags["later_year_memory_cuts"] = by_year

static func _valid_path(path: String) -> bool:
	if path != path.simplify_path() or path.get_extension() not in ["jpg", "png", "webp"]:
		return false
	return ImageRegistry.BACKGROUNDS.find_key(path) != null or ImageRegistry.CG.find_key(path) != null or path in [INSERT.TAG.resource_path, INSERT.CUPS.resource_path, PHONE.CHAIR.resource_path, PHONE.OFFICE_KEY.resource_path]

static func selected_path(year: int = 1) -> String:
	var id := GameState.get_year_scene_selection(year)
	if id.is_empty() or id not in GameState.run_seen_scenes_by_year.get(str(year), []):
		return ""
	var cuts := _cuts(year)
	var stored: Variant = cuts.get(id)
	var path := str(stored.get("path", "")) if stored is Dictionary else ""
	# Original delivery checkpoints stored the public shop entrance for the handcart.
	if year == 1 and id == PHONE.TABLE and path in ["", ImageRegistry.get_background("convenience_night_steps")]:
		var film := preload("res://systems/YearOneFilm.gd")
		if film.keepsake_title(id) == film.LINES.data["handcart"]:
			return ImageRegistry.get_background("convenience_delivery_cart")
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
		if row.get("event_id") != id or ceili(float(row.get("turn", 0)) / 48.0) != year:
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
