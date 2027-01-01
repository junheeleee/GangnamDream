extends RefCounted
## Keep the source decision with each reply. An older save can have the
## appointment or the petition without having made the evening choice.
const WORDS := preload("res://locale/fifth_promises.json")
const FOUR := preload("res://systems/FourthYear.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const YEAR := preload("res://systems/YearFiveFilm.gd")
const CONTACT := "night_contact"
const FAMILY := "petition_phone"
const HANDOVER := "night_handover"
const KEYS := [CONTACT, FAMILY, HANDOVER]


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func _index(value: Variant, limit: int) -> int:
	if not FOUR.THREAD.number(value) or value < 0 or value >= limit: return -1
	return int(value)


static func _choice(book: Dictionary, key: String, at: int) -> int:
	var row: Variant = book.get(key)
	if not row is Dictionary or row.get("week") != at: return -1
	return _index(row.get("pick"), 2)


static func _job(at: int) -> int:
	var spec: Dictionary = GameState.CAREER_CONTRACT.STORY.data
	if at != spec.offer_week and at != spec.execution_week: return -1
	var id: String = spec.offer if at == spec.offer_week else spec.execution
	var row: Variant = GameState.career_contract_receipts.get(str(at))
	if not row is Dictionary or row.get("event_id") != id: return -1
	var choice := _index(row.get("choice_index"), 3)
	var read := FILM.choice_receipt(id)
	if not read.is_empty() and (read.get("turn") != at or read.get("choice_index") != choice):
		return -1
	return choice


static func _petition() -> Dictionary:
	const EIGHT := preload("res://systems/EightHomes.gd")
	if EIGHT.started():
		var answer := EIGHT.answer()
		if answer not in [0,1,2]: return {}
		for i in EIGHT.MARKS.size():
			if GameState.flags.get(EIGHT.MARKS[i],false) != (i == answer): return {}
		var evening: int = EIGHT.WEEK[EIGHT.PEN]
		return {"source":answer, "at":evening, "night":evening}
	var read := FILM.choice_receipt(YEAR.PETITION)
	var source := _index(read.get("choice_index"), 3)
	var at := _index(read.get("turn"), 233)
	if source < 0 or at not in YEAR.PETITION_WEEKS or at > GameState.turn: return {}
	for i in YEAR.PETITION_FLAGS.size():
		if GameState.flags.get(YEAR.PETITION_FLAGS[i], false) != (source == i): return {}
	# The crossing at 230 and the October keepsake at 232 own those evenings.
	var night := 229 if at == 229 else (231 if at <= 231 else 236)
	return {"source":source, "at":at, "night":night}


static func _contact(book: Dictionary) -> int:
	var choice := _choice(book, CONTACT, 207)
	var source := _job(207)
	if choice < 0 or source < 0 or book[CONTACT].get("source") != source: return -1
	if _index(book[CONTACT].get("start"),208) < 1 or book[CONTACT].get("job","") == "": return -1
	return choice


static func _same_team(book: Dictionary) -> bool:
	var contact: Dictionary = book[CONTACT]
	return contact.get("job", "") != "" and contact.get("job") == GameState.current_job.get("id") \
		and contact.get("start", 0) > 0 and contact.get("start") == GameState.flags.get("job_started_turn")


static func _meeting(book: Dictionary) -> String:
	var act := _choice(book, FOUR.ACT, 176)
	if act == -1 or _choice(book, FOUR.PLAN, 163) == -1 or _choice(book,"saturday",154) == -1: return "rota"
	var plan: Dictionary = book[FOUR.PLAN]
	var done: Dictionary = book[FOUR.ACT]
	if done.get("road") != plan.get("road"): return "rota"
	if plan.get("road") == "job" and FOUR._available("job",plan,207) and done.get("case") == plan.get("job"):
		return "teach"
	if plan.get("road") == "trade" and plan.get("history") is Array and not FOUR._history(plan).is_empty():
		return "clock" if act == 0 else "wait"
	return "rota"


# Only alter the dramatized passage. Leave the offer, amounts, signature
# terms, original choices, and the actor's reply in the localized event.
static func description(id: String, original: String, book: Dictionary) -> String:
	var parts := original.split("\n\n")
	var spec: Dictionary = GameState.CAREER_CONTRACT.STORY.data
	if id == spec.offer:
		if GameState.turn == spec.offer_week and parts.size() == 3:
			parts[2] = line(_meeting(book))
	elif id == spec.execution:
		if GameState.turn == spec.execution_week and parts.size() == 3:
			var contact := _contact(book)
			if contact >= 0 and _same_team(book):
				parts[2] = line("hand" if contact == 0 else "count")
	elif id == YEAR.PETITION:
		if int(GameState.turn) not in YEAR.PETITION_WEEKS or original.is_empty(): return original
		# A prior encounter can insert a paragraph before the signature
		# and a separate memory after it. Only touch the actual pen beat.
		var event: Dictionary = DataRegistry.find_event(YEAR.PETITION)
		var pen := str(event.get("description","")).rsplit("\n\n",false,1)
		var slot := parts.find(pen[1]) if pen.size() == 2 else -1
		if slot < 0: return original
		var box := _choice(book, "box", 140)
		if box >= 0:
			parts[slot] = line("name" if box == 0 else "question")
		if GameState.flags.get("sangchul_used_fully", false):
			parts[slot] += "\n" + line("used")
	return "\n\n".join(parts)


static func scene(week: int, book: Dictionary) -> Dictionary:
	if week == 207:
		var meet := _job(207)
		var start := _index(GameState.flags.get("job_started_turn"), 208)
		var job: String = GameState.current_job.get("id","")
		if meet < 0 or start < 1 or job.is_empty(): return {}
		return {"id":CONTACT, "bg":"current_housing", "source":meet, "job":job, "start":start,
			"text":line("meet"+str(meet))+"\n\n"+line("blank"), "choices":[line("direct"),line("log")]}
	if week in [213,229,231,236]:
		var paper := _petition()
		if paper.get("night") != week or FOUR.VISITS.channel("mother", week) == "": return {}
		var variant: String = "" if paper.source == 0 else str(paper.source)
		var opening := line("ink"+str(paper.source))
		if paper.at != week: opening = line("later")+"\n\n"+opening
		return {"id":FAMILY, "bg":"current_housing", "source":paper.source, "at":paper.at,
			"text":opening+"\n\n"+line("voice"+variant), "choices":[line("say"+variant),line("keep"+variant)]}
	if week == 235:
		var offer := _job(235)
		var contact := _contact(book)
		if offer < 0 or contact < 0: return {}
		# Resignation clears current_job but retains the start week of the job just left.
		if offer == 2:
			if not GameState.current_job.is_empty() or book[CONTACT].start != GameState.flags.get("job_started_turn"): return {}
		elif not _same_team(book): return {}
		var path := "hand" if contact == 0 else "count"
		return {"id":HANDOVER, "bg":"office" if offer != 2 else "street_day", "source":offer, "via":contact,
			"text":line("door"+str(offer)), "choices":[line(path+"0"),line(path+"1")]}
	return {}


static func result(day: Dictionary, pick: int, record: Dictionary) -> String:
	record.source = day.source
	match day.id:
		CONTACT:
			record.job = day.job
			record.start = day.start
			return line("directDone" if pick == 0 else "logDone")
		FAMILY:
			record.at = day.at
			var variant: String = "" if day.source == 0 else str(day.source)
			return line(("sayDone" if pick == 0 else "keepDone")+variant)
		HANDOVER:
			record.via = day.via
			return line(("handDone" if day.via == 0 else "countDone")+str(pick))
	return ""


static func _call(book: Dictionary, paper: Dictionary) -> int:
	if paper.is_empty(): return -1
	var response := _choice(book,FAMILY,paper.night)
	if response < 0 or book[FAMILY].get("source") != paper.source or book[FAMILY].get("at") != paper.at: return -1
	return response


static func _handover(book: Dictionary) -> String:
	var via := _contact(book)
	var final := _choice(book,HANDOVER,235)
	var offer := _job(235)
	if via < 0 or final < 0 or offer < 0: return ""
	if book[HANDOVER].get("source") != offer or book[HANDOVER].get("via") != via: return ""
	return ("handEnd" if via == 0 else "countEnd")+str(final)


static func notes(book: Dictionary) -> Array:
	var beats := []
	if GameState.turn < 240: return beats
	var result := _handover(book)
	if result != "":
		beats.append({"title":line("nightTitle"), "text":line(result)})
	var paper := _petition()
	var call := _call(book,paper)
	if call >= 0:
		beats.append({"title":line("momTitle"), "text":line("heard"+str(paper.source) if call == 0 else "unheard")})
	return beats


static func _stopped_by_phone() -> bool:
	var flags := GameState.flags
	if not is_same(flags.get("sangchul_leverage_stopped"), true) \
			or not is_same(flags.get("sangchul_leveraged"), true) \
			or not is_same(flags.get("sangchul_truth_known"), true) \
			or flags.get("sangchul_used_fully", false) or flags.get("sangchul_reported", false):
		return false
	var read := FILM.choice_receipt("callback_sangchul_leveraged_cost")
	return _index(read.get("turn"), 241) >= 76 and _index(read.get("choice_index"), 2) == 1


# Only the copy used by the current finale is edited. Never replace a base
# ending, a replay from the gallery, or a proposal without the wedding.
static func close(ending: Dictionary, book: Dictionary) -> void:
	var id: String = ending.get("id","")
	if GameState.turn < 240 or GameState.flags.get("full_story_ending_id") != id: return
	var variants: Variant = ending.get("description_if_known")
	if not variants is Dictionary: return
	if id == "gangnam_dream":
		var bath := FILM.choice_receipt("arc_y3_truth_heard_by_father")
		if bath.has("guarantor") and bath.get("choice_index") == 0:
			variants.erase("sangchul_truth_buried")
	if id == "jiyeon_man":
		const SPEECH := preload("res://systems/JiyeonSpeech.gd")
		const TOGETHER := "jiyeon_stayed_as_selves"
		if not GameState.flags.get(TOGETHER, false) or not SPEECH.close_now(): return
		var reply: String = variants.get(TOGETHER, "")
		var before := "\n" + line("oldReply") + "\n"
		if reply.count(before) == 1:
			variants[TOGETHER] = reply.replace(before, "\n" + line("closeReply") + "\n")
		return
	if id == "late_call":
		if EventManager.father_death_is_monotonic(): return
		# The later refusal supersedes the earlier introduction even without a petition.
		# Only the presentation copy changes. Both decisions stay in the save.
		if is_same(GameState.flags.get("sangchul_used_fully"), true) \
				and is_same(GameState.flags.get("sangchul_network_finally_cut"), true) \
				and not str(variants.get("sangchul_network_finally_cut", "")).is_empty():
			variants.erase("sangchul_used_fully")
		# He can end the relationship on the phone before the consultant writes
		# again. Reuse the translated memory, without claiming he got that offer.
		var stopped: bool = _stopped_by_phone() and variants.has("sangchul_truth_known") \
				and not str(variants.get("sangchul_network_finally_cut", "")).is_empty()
		if stopped:
			variants["sangchul_truth_known"] = variants["sangchul_network_finally_cut"]
		var call := _call(book,_petition())
		if call < 0: return
		for key in ["sangchul_used_fully","sangchul_network_finally_cut","sangchul_truth_known"]:
			if not variants.has(key) or not GameState.flags.get(key,false): continue
			var prose: String = variants[key]
			if key == "sangchul_truth_known" and not stopped: prose = prose.rsplit("\n\n",true,1)[0]
			match _handover(book):
				"handEnd0": prose += "\n\n" + line("noRing")
				"countEnd1": prose += "\n\n" + line("noClock")
			variants[key] = prose + "\n\n" + line("ride"+str(call))
			return
	if id != "with_daeun" or not variants.has("daeun_married") or FOUR.VISITS.daeun_ended(): return
	for key in ["daeun_married","arc_daeun_wedding_day_seen","arc_daeun_wedding_night_seen"]:
		if not is_same(GameState.flags.get(key),true): return
	for entry in ["saturday",FOUR.PLAN,FOUR.ACT,FOUR.RETURN]:
		if not book.get(entry) is Dictionary: return
	if book[FOUR.PLAN].get("road") not in ["daeun","mother"] or FOUR.memory(book).is_empty(): return
	var road: String = book[FOUR.RETURN].road
	if road not in ["daeun","mother"]: return
	var prefix := "kitchen" if road == "daeun" else "stove"
	var last := _choice(book, FOUR.RETURN, 219)
	var married: String = variants.daeun_married
	var cut := married.rfind("\n\n")
	if last >= 0 and cut > 0:
		variants.daeun_married = married.substr(0,cut+2) + line(prefix+str(last))
