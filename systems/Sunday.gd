extends RefCounted
## A reply to a specific Saturday. Keep only decisions in saves, including
## the source of each reply. An older save never acquires an unseen exchange.
const P := preload("res://systems/FifthPromises.gd")
const FOUR := P.FOUR
const VISITS := FOUR.VISITS
const WORDS := preload("res://locale/sunday.json")
const INVITE := "sunday_invite"
const REPLY := "sunday_reply"
const HOME := "sunday_home"
const PRACTICE := "sunday_paper"
const KEYS := [INVITE, REPLY, HOME, PRACTICE]


static func line(key: String) -> String:
	var text: String = WORDS.data[key][LocaleManager.language]
	if text.contains("{signature}"):
		# The photographed note is signed in full. The Korean caption
		# quotes its final written character, which can span code points.
		var signature := LocaleManager.localize_player_name(GameState.player_name)
		if text.contains("{last_letter}"):
			var last := RegEx.create_from_string(r"\X\z").search(signature.strip_edges())
			text = text.replace("{last_letter}", last.get_string() if last else "")
		return text.replace("{signature}", signature)
	return LocaleManager.format_story_player_name(text, GameState.player_name)


static func _day(id: String, route: String, place: String, memory := "") -> Dictionary:
	return {"id":id, "route":route, "bg":place, "memory":memory, "text":line(route),
		"choices":[line(route+"0"), line(route+"1")]}


static func _pick(book: Dictionary, key: String, week: int, route: String) -> int:
	var result := P._choice(book, key, week)
	if result < 0 or book[key].get("route") != route: return -1
	return result


static func _source(book: Dictionary) -> String:
	if P._choice(book,"saturday",154) < 0 or P._choice(book,FOUR.PLAN,163) < 0: return ""
	var plan: Dictionary = book[FOUR.PLAN]
	var act := P._choice(book,FOUR.ACT,176)
	if act < 0 or book[FOUR.ACT].get("road") != plan.get("road"): return ""
	if plan.get("road") == "trade" and plan.get("history") is Array and not FOUR._history(plan).is_empty():
		return "clock" if act == 0 else "bill"
	if plan.get("road") == "job" and FOUR._case(plan) != "" and book[FOUR.ACT].get("case") == plan.job:
		return "sheet" if act == 0 else "drill"
	return ""


static func _follow(book: Dictionary, route: String) -> Dictionary:
	var first := _pick(book,INVITE,180,route)
	if first < 0: return {}
	if route in ["clock","bill"]:
		return {"week":199 if route == "clock" else 202, "route":route+str(first)+"Back",
			"place":"library" if first == 0 else FOUR.HOME}
	# A missing contract is not proof of a rejection. In that case only
	# tell the coworker's story, without describing an offer or dismissal.
	var appointed := P._contact(book) >= 0
	return {"week":212 if appointed else 216, "route":("desk" if appointed else "bag")+str(first)+"Back",
		"place":"office" if appointed else "subway"}


static func _home(book: Dictionary) -> String:
	var partner := VISITS.partner()
	if partner not in ["daeun","jiyeon"] or not FOUR._available(partner, {}, 226): return ""
	if P._choice(book,"saturday",154) < 0 or P._choice(book,FOUR.PLAN,163) < 0: return ""
	var road: String = book[FOUR.PLAN].get("road","")
	if road != partner and not (road == "mother" and partner == "daeun"): return ""
	if P._choice(book,FOUR.ACT,FOUR.WEEKS[road][0]) < 0 or book[FOUR.ACT].get("road") != road: return ""
	var last := P._choice(book,FOUR.RETURN,FOUR.WEEKS[road][1])
	if last < 0 or book[FOUR.RETURN].get("road") != road: return ""
	if road == "jiyeon": return "rain"
	return "eggs" if road == "mother" else "sink"


# Only the live conversation is changed. A missed or delayed call keeps
# its original timing and never mentions a visit from another playthrough.
static func phone(day: Dictionary, book: Dictionary) -> void:
	if day.source != 1 or day.at != 229 or GameState.turn != 229: return
	var home := _home(book)
	if home not in ["sink","eggs"] or _pick(book,HOME,226,home) < 0: return
	day.text = P.line("ink1")+"\n\n"+line(home+"Call")


static func _paper(book: Dictionary) -> String:
	var logbook := P._choice(book,FOUR.RETURN,215)
	if logbook < 0 or book[FOUR.RETURN].get("road") != "trade": return ""
	return "edition" if logbook == 0 else "rentDay"


static func _paper_week(route: String) -> int:
	return 218 if route == "edition" else 223


static func scene(week: int, book: Dictionary) -> Dictionary:
	if week == 226:
		var home := _home(book)
		if home == "": return {}
		var road: String = book[FOUR.PLAN].road
		return _day(HOME,home,FOUR.HOME,FOUR.line(road+("_a" if book[FOUR.RETURN].pick == 0 else "_b")))
	if week not in [180,199,202,212,216,218,223]: return {}
	var route := _source(book)
	if route == "": return {}
	var plan: Dictionary = book[FOUR.PLAN]
	if not FOUR._available(plan.road,plan,week): return {}
	if week == 180:
		if plan.road == "trade":
			var row: Dictionary = plan.history[int(book[FOUR.ACT].pick)]
			var day := _day(INVITE,route,"library" if route == "clock" else FOUR.HOME,FOUR._caption(row))
			day.text = line("gain" if row.net > 0 else "loss")+"\n\n"+day.text
			return day
		return _day(INVITE,route,FOUR.HOME,FOUR.THREAD.line(plan.job+("a" if route == "sheet" else "b")))
	var next := _follow(book,route)
	if next.is_empty(): return {}
	if week in [218,223]:
		var paper := _paper(book)
		if plan.road != "trade" or paper == "" or _paper_week(paper) != week: return {}
		if _pick(book,REPLY,next.week,next.route) < 0: return {}
		return _day(PRACTICE,paper,"library" if paper == "edition" else FOUR.HOME,
			FOUR.line("trade_a" if paper == "edition" else "trade_b"))
	if next.week != week: return {}
	if plan.road == "job" and week == 212 and not P._same_team(book): return {}
	var reply := _day(REPLY,next.route,next.place,line(route+str(int(book[INVITE].pick))))
	if plan.road == "job":
		reply.text = line(plan.job)+"\n\n"+reply.text
	return reply


static func result(day: Dictionary, option: int, record: Dictionary) -> String:
	record.route = day.route
	return line(day.route+"Did"+str(option))


static func _shot(cell: int, title: String, text: String) -> Dictionary:
	return {"cell":cell,"title":line(title),"text":text}


static func _couple(book: Dictionary, ending: String) -> Dictionary:
	var home := _home(book)
	if home == "" or VISITS.local_partner(240) != VISITS.partner(): return {}
	var picked := _pick(book,HOME,226,home)
	if picked < 0: return {}
	if home == "rain":
		const SPEECH := preload("res://systems/JiyeonSpeech.gd")
		if ending != "jiyeon_man" or not SPEECH.close_now(): return {}
		for key in ["jiyeon_stayed_as_selves","arc_jiyeon_wedding_gap_seen","arc_jiyeon_wedding_night_seen"]:
			if not is_same(GameState.flags.get(key), true): return {}
		return _shot(0,"fish",line("rainEnd"+str(picked)))
	if ending != "with_daeun" or VISITS.daeun_ended() or not GameState.uses_daeun_shared_home_presentation(): return {}
	for key in ["daeun_married","arc_daeun_wedding_day_seen","arc_daeun_wedding_night_seen"]:
		if not is_same(GameState.flags.get(key), true): return {}
	return _shot(1,"bowls",line(home+"End"+str(picked)))


static func cookie(ending: String, book: Dictionary) -> Dictionary:
	if GameState.turn < 240 or not GameState.is_game_over or not P.FILM.FLOW.is_full_run(): return {}
	if ending == "" or GameState.flags.get("full_story_ending_id") != ending: return {}
	for key in ["saturday",FOUR.PLAN,FOUR.ACT,FOUR.RETURN]:
		if not book.get(key) is Dictionary: return {}
	if book[FOUR.PLAN].get("road") in ["trade","bet"] and not book[FOUR.PLAN].get("history") is Array: return {}
	if FOUR.memory(book).is_empty(): return {}
	var couple := _couple(book,ending)
	if not couple.is_empty(): return couple
	var route := _source(book)
	if route != "":
		var next := _follow(book,route)
		if next.is_empty(): return {}
		var last := _pick(book,REPLY,next.week,next.route)
		if last < 0: return {}
		var echo := line(next.route+"End"+str(last))
		if route in ["clock","bill"]:
			var note := line("note"+str(int(book[FOUR.RETURN].pick)))
			var paper := _paper(book)
			var action := _pick(book,PRACTICE,_paper_week(paper),paper)
			if action >= 0: note = line(paper+"End"+str(action))
			return _shot(2,"pencil",note+"\n"+echo)
		return _shot(3,"bus",echo)
	if book[FOUR.PLAN].road != "bet": return {}
	var meal := P.FILM.choice_receipt("story_prologue_meal")
	var first: int = P._index(meal.get("choice_index"),2)
	if first < 0 or meal.get("turn") != 1: return {}
	return _shot(3,"bus",line("meal"+str(first))+"\n"+line("alarm"+str(int(book[FOUR.RETURN].pick))))
