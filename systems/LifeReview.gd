extends RefCounted
## Rebuild the personal edition from this run, including old saves.
## Never mutate ending definitions, unlock IDs, decisions or cast state.
const LIFE := preload("res://systems/LifeDecisions.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const BOOK := "gangnam_boulevard_final_notebook"
const BUS := "sinchon_bus_stop_distant_bus_night"


static func pick(id: String) -> int:
	return int(FILM.choice_receipt(id).get("choice_index", -1))


static func contract() -> int:
	var contract_story: Dictionary = GameState.CAREER_CONTRACT.STORY.data
	var row: Dictionary = GameState.career_contract_receipts.get(str(int(contract_story.execution_week)), {})
	if row.get("event_id") != contract_story.execution: return -1
	return int(row.get("choice_index", -1))


static func _father() -> String:
	if GameState.flags.get("father_passed", false):
		match pick("arc_father_passing"):
			0: return "train"
			1: return "deal"
	elif pick("arc_y4_father_crisis_stabilized") >= 0:
		match pick("arc_y4_father_crisis_contact"):
			0: return "visit"
			1: return "call"
			2: return "later"
	return ""


static func _couple() -> String:
	if GameState.flags.get("daeun_divorced", false): return ""
	if not GameState.flags.get("arc_daeun_wedding_day_seen", false):
		return "promise" if GameState.flags.get("daeun_married", false) else ""
	if pick("arc_daeun_y5_feelings") == 0:
		return "fear" if pick("arc_daeun_proposal") == 1 else "tomorrow"
	return "long"


static func _work() -> String:
	match contract():
		0: return "new"
		1: return "same"
		2: return "out"
	match GameState.FOUNDER_CONTRACT.choice(235):
		0: return "sold"
		1: return "kept"
	match pick("drama_startup_offer"):
		0: return "option"
		1: return "safe"
		2: return "part"
	return ""


static func _swing() -> Dictionary:
	var most: Dictionary = {}
	for row in LIFE.market().values():
		if absi(row.net) > absi(most.get("net", 0)):
			most = row
	return most


static func _push(work: Dictionary, words: String, picture: String, title: String) -> void:
	work.beats.push_front(words)
	work.images.push_front(picture)
	work.titles.push_front(title)


static func _house_choice() -> int:
	var home := pick("arc_daeun_our_home")
	if home < 0: home = pick("arc_daeun_our_home_father_passed")
	return home


static func _home() -> String:
	var home := _house_choice()
	var prep := pick("arc_daeun_wedding_prep")
	var parts := PackedStringArray()
	if home in [0, 1]: parts.append(LIFE.line("room" + str(home)))
	if prep in [0, 1, 2]: parts.append(LIFE.line("guest" + str(prep)))
	return " ".join(parts)


static func edition(ending: Dictionary, work: Dictionary) -> Dictionary:
	var shown := ending.duplicate(true)
	var id: String = shown.get("id", "")
	var father := _father()
	var couple := _couple()
	var career := _work()
	var money := _swing()
	var focus := career
	var shifts := 0
	var missed := 0
	for row in GameState.flags.get("living_weeks", {}).values():
		shifts += int(row.get("worked", 0))
		missed += int(row.get("short", false))
	var gigs := GameState.current_job.is_empty() and shifts >= 240
	if id == "with_daeun" and couple != "":
		focus = couple
		if couple != "promise" and _house_choice() == 1 and pick("arc_daeun_wedding_prep") == 2:
			focus = "shared"
		elif career == "new" and couple in ["fear", "tomorrow"]:
			focus = "two"
	elif id == "ordinary_life" and career == "" and father != "":
		focus = father
	elif absi(money.get("net", 0)) >= 5000000 and (career == "" or id == "sangchul_reckoning"):
		focus = "down" if money.net < 0 else "up"
	elif focus == "":
		focus = "shift" if gigs else father
	if focus == "" and id == "healthy_retirement": focus = "pace"
	if id in ["ordinary_life", "healthy_retirement", "with_daeun"] and focus != "":
		shown.title = LIFE.line(focus + "Title")
	var title: String = shown.get("title", "")
	var after := PackedStringArray()
	work["father_reviewed"] = father != ""
	var dinner := GameState.FOUNDER_CONTRACT.choice(240)
	if career == "sold" and dinner in [0, 1, 2]: after.append(LIFE.line("dinner" + str(dinner)))
	var verses: Array[String] = []
	var images: Array[String] = []
	for key in [focus, father, couple if focus == "two" else career]:
		if key.is_empty() or key in verses: continue
		verses.append(key)
		images.append(BUS if key == father else ("office_night" if key == career else BOOK))
		if LIFE.COPY.data.has(key + "After"):
			after.append(LIFE.line(key + "After"))
	if couple != "" and couple != "promise":
		var home := _home()
		if home != "": after.append(home)
	if not money.is_empty():
		var key: String = money.kind + ("Loss" if money.net < 0 else "Win")
		var note := LIFE.line(key) % LIFE.won(absi(money.net))
		var decision: Dictionary = LIFE.notes().get(str(int(money.week)) + str(money.kind), {})
		if not decision.is_empty() and decision.net == money.net:
			note += " " + LIFE.line(("repay" if money.net < 0 else "windfall") + str(int(decision.pick)))
		after.append(note)
	var last: Dictionary = LIFE.notes().get("last", {})
	if not last.is_empty():
		var kept := 0
		var paid := 0
		for row in LIFE.notes().values():
			if row.id in LIFE.MEALS.values():
				kept += int(row.pick == 0)
				paid += int(row.cost)
		after.append(LIFE.line("chair" + str(int(last.pick))) + " " + LIFE.line("tally") % [kept, LIFE.won(paid)])
	if missed > 0 and last.get("pick") == 0:
		after.append(LIFE.line("fedAgain"))
	if missed > 0:
		work["summary"] = LIFE.line("hungry") % missed
	elif shifts >= 144:
		work["summary"] = LIFE.line("clock") % shifts
	const CREW := preload("res://systems/DispatchCrew.gd")
	var dispatch := CREW.state()
	if int(dispatch.get("links", 0)) > 0:
		after.append(CREW.word("relay") % dispatch.links)
	elif int(dispatch.get("runs", 0)) >= 4:
		after.append(CREW.word("memory") % dispatch.runs)
	work["aftermath"] = after
	for i in range(verses.size() - 1, -1, -1):
		var key := verses[i]
		var prose := LIFE.line(key)
		if key in ["up", "down"]: prose = prose % LIFE.won(absi(money.net))
		if key == "shift": prose = prose % shifts
		_push(work, prose, images[i], title)
	# Keep authored conditionals and the signature / hospital coda. Replace
	# only generic prose that guesses the rent, employer or wedding status.
	if id == "ordinary_life":
		shown.description = LIFE.line("room") + "\n\n" + LIFE.line("gig" if gigs else "evening") + "\n\n" + LIFE.line("rainEnd")
	if id == "with_daeun" and couple == "promise" and shown.has("description_if_known"):
		shown.description_if_known["daeun_married"] = LIFE.line("waiting")
	if id == "healthy_retirement" and contract() >= 0:
		shown.description = LIFE.line("bank") + "\n\n" + LIFE.line("jog")
	preload("res://systems/LifePaths.gd").present(shown,work)
	return shown


static func hints() -> Array:
	var paths := []
	if contract() >= 0: paths.append(LIFE.line("otherOffice" if contract() == 0 else "otherTeam"))
	if _father() in ["deal", "train"]: paths.append(LIFE.line("toTrain" if _father() == "deal" else "toDeal"))
	if pick("drama_startup_offer") >= 0: paths.append(LIFE.line("stay" if pick("drama_startup_offer") == 0 else "move"))
	if _couple() in ["fear", "tomorrow"]: paths.append(LIFE.line("earlier"))
	if LIFE.notes().has("audit"): paths.append(LIFE.line("otherSale"))
	return paths
