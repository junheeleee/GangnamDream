extends RefCounted
## Five stories told in dated scenes and the intervening month-end journal.
## These are memory choices, never a second source of cash or relationship state.
const VISITS := preload("res://systems/StoryVisits.gd")
const PAGES := preload("res://locale/chapter_story.json")
const FILM := preload("res://systems/YearOneFilm.gd")
const READING := preload("res://scenes/fx/YearOneReading.gd")
const BOOK := "chapter_readings"


static func _reply(book: Dictionary, month: int) -> String:
	return "a" if int(book.get(str(month), -1)) == 0 else "b"


static func _shop(book: Dictionary) -> bool:
	return book.get("shop", false)


static func _shop_known() -> bool:
	var choice := FILM.choice_receipt(FILM.DAEUN_REGULAR)
	return int(choice.get("choice_index", -1)) in [0, 1, 2] and FILM.read(FILM.DAEUN) and FILM.has_first_name()


static func _route(month: int, book: Dictionary) -> String:
	var flags := GameState.flags
	match month:
		4:
			if not FILM.read("arc_intro_04_hyunsu"):
				return "solo"
		5, 6:
			return _reply(book, 4)
		9, 10:
			return _reply(book, 8)
		12:
			return _reply(book, 4) + _reply(book, 8)
		13:
			return "shop" if _shop_known() else "home"
		14, 15, 17:
			return ("shop" if _shop(book) else "home") + _reply(book, 13)
		19:
			return "shop" if _shop(book) else "home"
		20, 21:
			return ("shop" if _shop(book) else "home") + _reply(book, 19)
		22, 24:
			if flags.get("daeun_chose_her", false) and not VISITS.daeun_ended():
				return "stay"
			if flags.get("arc_daeun_fork_seen", false):
				return "part"
			if flags.get("arc_jiyeon_offer_seen", false):
				return "rain"
			return "home"
		27:
			var index := int(FILM.choice_receipt("arc_jaehyuk_03_pitch").get("choice_index", -1))
			if index in [0, 1, 2]:
				return str(index)
		28, 29:
			return _reply(book, 25)
		32, 34:
			return _reply(book, 31)
		36:
			return _reply(book, 25) + _reply(book, 31)
		41, 42:
			return _reply(book, 39)
		44, 46:
			return _reply(book, 43)
		48:
			return _reply(book, 39) + _reply(book, 43)
		51:
			return _reply(book, 49)
		54, 56:
			if flags.get("arc_daeun_wedding_day_seen", false) and not VISITS.daeun_ended():
				return "daeun"
			if flags.get("arc_jiyeon_wedding_gap_seen", false) and VISITS.jiyeon_status()=="together" and not VISITS.busan(GameState.turn):
				return "jiyeon"
		57, 59:
			return _reply(book, 56)
		60:
			return _reply(book, 49) + _reply(book, 56)
	return "body"


static func _text(row: Dictionary, key: String) -> String:
	return str(row.get(key, {}).get(LocaleManager.language, ""))


static func _page(month: int, row: Dictionary, book: Dictionary) -> Dictionary:
	# A pre-update save can enter on any week. Start with the next whole
	# chapter instead of inventing an earlier conversation or response.
	var previous := int(row.get("previous", 0))
	if previous > 0 and not book.has(str(previous)):
		return {}
	var route := _route(month, book)
	var body := _text(row, route)
	if body.is_empty():
		return {}
	var tail := _text(row, "tail")
	if not tail.is_empty():
		body += "\n\n" + tail
	var options: Array[String] = []
	for letter in ["left", "right"]:
		var option := _text(row, route + "_" + letter)
		if option.is_empty():
			option = _text(row, letter)
		if not option.is_empty():
			options.append(option)
	var place := str(row.get("place", "current_housing"))
	if route.begins_with("shop"):
		place = "convenience_night"
	return {"month": month, "route": route, "text": GameState.format_event_text(body), "options": options, "place": place}


static func scene(week: int) -> Dictionary:
	var month := ceili(float(week) / 4.0)
	var row: Dictionary = PAGES.data.get(str(month), {})
	var book: Dictionary = GameState.flags.get(BOOK, {})
	if book.has(str(month)) or row.get("week", -1) != week:
		return {}
	return _page(month, row, book)


static func journal(week: int) -> String:
	var month := ceili(float(week) / 4.0)
	var row: Dictionary = PAGES.data.get(str(month), {})
	if row.is_empty() or row.has("week") or week != month * 4:
		return ""
	return str(_page(month, row, GameState.flags.get(BOOK, {})).get("text", ""))


static func present(parent: Node, beat: Dictionary) -> Control:
	var reading := READING.new()
	parent.add_child(reading)
	reading.set_meta("chapter_month", beat.month)
	reading.set_meta("chapter_route", beat.route)
	reading.choices.assign(beat.options)
	if beat.place == "convenience_night":
		BGMPlayer.set_ambience("convenience")
		reading.finished.connect(BGMPlayer.update_idle_ambience, CONNECT_ONE_SHOT)
	reading.present(beat.text, beat.place)
	return reading


static func finish(beat: Dictionary, choice: int) -> void:
	var book: Dictionary = GameState.flags.get(BOOK, {})
	if book.has(str(beat.month)) or not beat.options.is_empty() and choice not in [0, 1]:
		return
	book[str(beat.month)] = choice
	if beat.month == 13:
		book.shop = beat.route == "shop"
	GameState.flags[BOOK] = book
