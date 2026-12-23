extends RefCounted
## One night, one weekly transaction. The short replies travel only with
## the open scene until the player names the contact at home.

const WORDS := preload("res://locale/barracks_reunion.json")
const FIRST := "arc_jaehyuk_01_reunion"
const PHOTO := "arc_y1_jaehyuk_photo_reply"
const VISIT := "arc_y1_jaehyuk_open_door"
const PAST := "arc_jaehyuk_01b_real_face"
const FAVOR := "arc_jaehyuk_02b_favor"
const DARK := "arc_jaehyuk_photo_in_dark"
const GHOST := "arc_jaehyuk_ghost_decision"
const RECOVERY := "arc_jaehyuk_04c_stand_up"
const ECHO := "arc_jaehyuk_sangchul_echo"
const FOLLOW := [PHOTO, VISIT, PAST, FAVOR, DARK, GHOST, RECOVERY, ECHO]
const HOME := "current_housing"
const BAR := "pojangmacha"
const RIVER := "year3_hangang_winter_night"
const PRINT := "jaehyuk_first_train"
const LAST := 4


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func valid(path: String) -> bool:
	return path.length() <= LAST and path.replace("0", "").replace("1", "").is_empty()


static func recorded() -> bool:
	return GameState.cast_has_flag("jaehyuk", "first_train")


static func receipt() -> Dictionary:
	for entry in GameState.event_log:
		if entry.get("turn") == GameState.turn and entry.get("event_id") == FIRST:
			return entry
	return {}


static func resolve(source: Dictionary, context: Dictionary, result: bool) -> Dictionary:
	if source.id != FIRST:
		return _later(source) if source.id in FOLLOW and recorded() else source
	if GameState.turn < 49:
		return source
	var path := ""
	if result:
		# A committed result takes precedence over stale UI data.
		var row := receipt()
		path = str(row.get("reunion_replies", ""))
		if path.length() != LAST:
			return source
	elif context.get("event_id", context.get("id")) == FIRST:
		if not context.has("reunion_replies"):
			return source # Already inside the old meeting.
		path = str(context.reunion_replies)
	if not valid(path):
		return source
	var scene := source.duplicate(true)
	scene.erase("description_orthodox")
	scene.erase("description_unorthodox")
	scene.title = line("title")
	scene.reunion_replies = path
	scene.portrait = ""
	var parts: Array[String] = []
	var places: Array[String] = []
	var step := path.length()
	match step:
		0:
			const FILM := preload("res://systems/YearOneFilm.gd")
			var midnight := FILM._december_record(48, FILM.FIRST_CLOSE) >= 0
			_add(parts, places, HOME, "midnight" if midnight else "ring")
			_add(parts, places, HOME, "uniform")
		1:
			_add(parts, places, HOME, "run" + path[0])
			scene.portrait = "jaehyuk_reunion_smile"
			scene.portrait_reveal_paragraph = parts.size()
			_add(parts, places, BAR, "stall")
			_add(parts, places, BAR, "card")
			scene.vibration_at = parts.size()
			_add(parts, places, BAR, "mother")
		2:
			scene.portrait = "jaehyuk_reunion_mom"
			_add(parts, places, BAR, "answer" + path[1])
			scene.portrait_cut = {"portrait": "", "source_paragraph": parts.size()}
			_add(parts, places, BAR, "bill")
			_add(parts, places, RIVER, "walk")
		3:
			_add(parts, places, RIVER, "tell" + path[2])
			scene.portrait = "jaehyuk_reunion_river"
			scene.portrait_reveal_paragraph = parts.size()
			_add(parts, places, RIVER, "coffee")
		LAST:
			_add(parts, places, RIVER, "listen" + path[3])
			_add(parts, places, "subway_station_stairs", "stairs")
			_add(parts, places, PRINT, "snapshot")
			_add(parts, places, "subway", "train")
			_add(parts, places, HOME, "return")
			_add(parts, places, HOME, "reply" + path[1])
	scene.description = "\n\n".join(parts)
	scene.paragraph_backgrounds = places
	scene.background = places[0]
	for i in range(2):
		var key := "pick%d%d" % [step, i]
		if step == 3 and i == 0 and path[2] == "1":
			key = "unsaid"
		if step != LAST:
			scene.choices[i] = {"text": line(key), "choice_kind": "expression", "scene_prompt": true}
			continue
		# Both nicknames mean friendship. The old second option kept distance.
		var option: Dictionary = source.choices[0].duplicate(true)
		option.cast_effects.jaehyuk.flags = ["first_train"]
		if path[1] == "0":
			option.cast_effects.jaehyuk.flags.append("answered_mother")
		option.text = line(key)
		option.result_text = line("saved" + str(i))
		option.result_background = HOME
		scene.choices[i] = option
	return scene


static func _add(parts: Array[String], places: Array[String], where: String, key: String) -> void:
	for paragraph in line(key).split("\n\n", false):
		parts.append(paragraph)
		places.append(where)


static func _later(source: Dictionary) -> Dictionary:
	var scene := source.duplicate(true)
	match source.id:
		PHOTO:
			scene.description = line("album") + "\n\n" + line("rice" if GameState.cast_has_flag("jaehyuk", "answered_mother") else "holiday")
			scene.choices[0].result_text = line("badge")
			scene.choices[1].result_text = line("closed")
		VISIT:
			scene.description = line("office")
			scene.choices[2].text = line("leave")
			scene.choices[2].result_text = line("extension")
		PAST:
			scene.title = line("next_title")
			scene.description = line("senior")
			# The scarf stayed with the player after the first train.
			scene.portrait = "jaehyuk_reunion_river"
			for i in range(2):
				scene.choices[i].text = line("ask" + str(i))
				scene.choices[i].result_text = line("heard" + str(i))
		FAVOR:
			scene.description = line("favor")
		ECHO:
			scene.description = _recall(source.description)
			for key in scene.description_if_known:
				scene.description_if_known[key] = _recall(source.description_if_known[key])
		GHOST:
			for choice in scene.choices:
				if choice.get("follow_up_event") == DARK:
					choice.text = line("find")
					choice.result_text = line("search")
		RECOVERY:
			scene.description_if_known.jaehyuk_night_was_real = line("note_keep")
			scene.description_if_known.deleted_jaehyuk_photo = line("note_delete")
		DARK:
			scene.description = line("dark")
			for i in range(2):
				scene.choices[i].text = line("keep" + str(i))
				scene.choices[i].result_text = line("kept" + str(i))
	return scene


static func _recall(text: String) -> String:
	# The two openings differ according to whether the news has broken.
	var parts := text.split("\n\n")
	if parts.size() != 6:
		return text
	parts[3] = line("echo")
	return "\n\n".join(parts)
