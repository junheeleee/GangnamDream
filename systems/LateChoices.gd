extends RefCounted
## Decisions made at home. Keep the prompt and its evidence in the book,
## never a translated answer, a new loan or a second hospital payment.
const WORDS := preload("res://locale/late_choices.json")
const P := preload("res://systems/FifthPromises.gd")
const FOUR := P.FOUR
const V := FOUR.VISITS
const PAPER := preload("res://systems/YearFourChoices.gd")
const CAREER := preload("res://systems/CareerLife.gd")
const AT := {
	150:"copy", 155:"south", 160:"reader", 166:"ring", 171:"hour", 177:"train",
	191:"bed", 195:"return", 200:"room", 209:"offer", 213:"voice", 220:"review",
	228:"name", 238:"cash", 239:"key",
}
const WORK := ["office","shop","store","field"]
const RETURN_BY_ROAD := {
	"job":"relief","trade":"cashout","bet":"ride","daeun":"date","jiyeon":"listen",
	"mother":"dinner","solo":"alone",
}
const NIGHT := "arc_36_night_doubt"
const CROSSING := "arc_37_ending_peace"
const LAST := "arc_final_week"
# Use the recipient selected by the story, including a chain restored from disk.
const FINAL_LETTERS := [LAST, preload("res://systems/Chapter5FinaleRoute.gd").JIYEON_OUTBOUND]
const BRANCHES := {
	150:["friend","address","pencil"],155:["south"],160:["private","public"],166:["ring"],
	171:["office","shop","store","field","trade","bet","daeun","jiyeon","mother","solo"],
	177:["answered","silent"],191:["loss","ward"],
	195:["away","owner","relief","cashout","ride","date","listen","dinner","alone"],
	200:["lamp","rent"],209:["direct","closed","network","receipt"],213:["voice","quiet"],
	220:["blocked","cost"],228:["myName","together"],238:["pending","own"],239:["bell","steps"],
}


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func _read(event: String, lo: int, hi: int, count: int) -> int:
	var row := P.FILM.choice_receipt(event)
	var when: int = P._index(row.get("turn"), hi + 1)
	if when < lo or when > GameState.turn: return -1
	return P._index(row.get("choice_index"), count)


static func _id(week: int) -> String:
	return "late_" + AT[week]


# A return is tied to the actual prior version and answer. A save without
# that evening stays on the older path. Never guess from the current job.
static func _past(book: Dictionary, week: int) -> Dictionary:
	var key := _id(week)
	var choice := P._choice(book, key, week)
	if choice < 0 or week >= GameState.turn: return {}
	var row: Dictionary = book[key]
	var branch: Variant = row.get("branch")
	if not branch is String or branch not in BRANCHES[week]: return {}
	return row


static func _prompt(week: int, branch: String, lead: Array = [], facts := {}) -> Dictionary:
	var lines := PackedStringArray()
	for word in lead:
		if word != "": lines.append(line(word))
	lines.append(line(branch + "_ask"))
	return {"id":_id(week), "branch":branch, "facts":facts, "bg":FOUR.HOME,
		"text":"\n\n".join(lines), "choices":[line(branch+"_a"),line(branch+"_b")]}


static func result(day: Dictionary, option: int, record: Dictionary) -> String:
	record.branch = day.branch
	record.merge(day.facts)
	return line(day.branch + str(option))


static func _source() -> String:
	if _read("arc_minjun_first_call",129,144,3) == 1 and V.channel("hyunsu",GameState.turn) != "":
		return "friend"
	if _read("arc_jaehyuk_04a_ghost",110,144,3) >= 0 or V.any_flag(V.BLOCKED.jaehyuk):
		return "address"
	if _read("arc_jaehyuk_04b_counter",110,144,3) >= 0 or _read("arc_minjun_first_call",129,144,3) >= 0:
		return "pencil"
	return ""


static func _south() -> bool:
	return V.channel("jiyeon",GameState.turn) == "busan" and FOUR._available("jiyeon",{},GameState.turn) \
		and _read(V.CALL,145,154,3) in [0,1] and _read("arc_y4_three_promises_deal_only",153,153,3) >= 0


static func _hour(book: Dictionary) -> Dictionary:
	if P._choice(book,FOUR.PLAN,163) < 0 or P._choice(book,"saturday",154) < 0: return {}
	var plan: Dictionary = book[FOUR.PLAN]
	var road: Variant = plan.get("road")
	if not road is String or not FOUR.WEEKS.has(road) or not FOUR._available(road,plan,171): return {}
	if road in ["trade","bet"] and FOUR._history(plan).is_empty(): return {}
	var branch: String = road
	var facts := {"road":road}
	if road == "job":
		branch = "office" if GameState.CAREER_CONTRACT.corporate() else "field"
		if CAREER.field() == "store": branch = "store"
		if CAREER.founder() and not GameState.flags.get("startup_exit",false): branch = "shop"
		facts.job = plan.job
		facts.started = plan.started
	return _prompt(171,branch,[],facts)


static func _valid_hour(old: Dictionary, book: Dictionary) -> bool:
	if old.is_empty() or P._choice(book,FOUR.PLAN,163) < 0: return false
	var plan: Dictionary = book[FOUR.PLAN]
	var road: Variant = old.get("road")
	if not road is String or not FOUR.WEEKS.has(road) or plan.get("road") != road: return false
	if road == "job":
		return old.branch in WORK and old.get("job","") == plan.get("job") and old.get("started") == plan.get("started")
	return old.branch == road and (road not in ["trade","bet"] or not FOUR._history(plan).is_empty())


static func _return(book: Dictionary) -> Dictionary:
	var old := _past(book,171)
	if not _valid_hour(old,book): return {}
	var plan: Dictionary = book[FOUR.PLAN]
	var road: String = old.road
	var present := FOUR._available(road,plan,195)
	if old.branch == "shop" and (not CAREER.founder() or GameState.flags.get("startup_exit",false)): present = false
	var lead := str(old.branch)+"Back"+str(int(old.pick))
	if not present: return _prompt(195,"away",["leftJob" if road == "job" else "leftChat"])
	if road == "job" and CAREER.owns_shop():
		return _prompt(195,"owner",[lead])
	return _prompt(195,RETURN_BY_ROAD[road],[lead])


static func train_reply(allow_follow_only := false) -> String:
	var call := _read("arc_father_call_on_ktx_number",174,174,2)
	var heard := _read("arc_y4_father_call_answered_on_ktx",174,174,3)
	var missed := _read("arc_y4_father_call_missed_on_ktx",174,174,4)
	if call >= 0 and heard < 0 and missed < 0:
		var train := P.FILM.choice_receipt("arc_father_call_on_ktx_number")
		if train.has("changwon"):
			return "heardRiver" if call == 0 else "missedRiver"
	# The station used to read just the follow-up. Keep that path for an
	# older log with no dial entry, never for a conflicting or invalid dial.
	if allow_follow_only and call < 0 and P.FILM.choice_receipt("arc_father_call_on_ktx_number").is_empty():
		call = 0 if heard >= 0 else 1
	if call == 0 and heard >= 0 and missed < 0: return "heard"+str(heard)
	if call == 1 and missed >= 0 and heard < 0: return "missed"+str(missed)
	return ""


static func _bill() -> int:
	for id in ["arc_y4_bill_night_unattached","arc_y4_bill_night","arc_y4_bill_night_jiyeon"]:
		var i := _read(id,181,181,3)
		if i >= 0: return i
	return -1


static func _bed(book: Dictionary) -> Dictionary:
	var train := _past(book,177)
	var due := _bill()
	if due < 0 or train.is_empty() or train.get("call","") != train_reply() or train_reply() == "": return {}
	var lost := _read("arc_father_passing",188,188,2) >= 0
	var stable := _read("arc_y4_father_crisis_stabilized",188,188,2) >= 0
	if lost == stable or lost != EventManager.father_death_is_monotonic(): return {}
	return _prompt(191,"loss" if lost else "ward",["bill"+str(due),str(train.branch)+"Back"+str(int(train.pick))],
		{"bill":due,"call":train.call,"action":int(train.pick)})


static func _room() -> String:
	var first := _read("arc_y4_first_room",170,172,2)
	var window := _read("arc_y4_first_window",182,184,2)
	var list := _read("arc_y4_first_list",182,184,2)
	if first == 0 and window >= 0 and list < 0: return "night" if window == 0 else "morning"
	if first == 1 and list >= 0 and window < 0: return "blur" if list == 0 else "ask"
	return ""


# W177 is an old counterproposal. A copy, an offer and a receipt are
# different things. None of them certifies that money moved.
static func _paper() -> String:
	for id in [PAPER.SEOUL,PAPER.SEOUL_GAP,PAPER.CONTRACT,PAPER.DOCUMENT_GAP,"arc_y4_borrowed_name"]:
		var current := P.FILM.choice_receipt(id).has("three_paths")
		var index := _read(id,177,177,5 if current else 4)
		if index < 0: continue
		# The per-week read receipt only proves the selection. The event
		# log has the actual terms. Check that both describe the same answer.
		var signed := preload("res://systems/YearFiveChoices.gd").receipt(id,177)
		if signed.get("choice_index") != index or signed.get("turn") != 177: return ""
		if current or signed.has("three_paths"):
			var action := preload("res://systems/YearFiveChoices.gd").paths_paper(signed)
			if action == "": return ""
			# Only the single-name application got a filing number. The
			# general appointment still works without the old paper anecdote.
			return "filed" if action == "filed" else "three_paths"
		if index == 2: return "withdrawn"
		var terms: Variant = signed.get("contract_terms")
		if not terms is Dictionary: return "copyOnly"
		var kind := PAPER.contract_index(id,index)
		if kind == 1 and terms.get("stage") == "filed" and terms.get("owner") == "self" \
				and terms.get("principal") == PAPER.COUNTER_PRINCIPAL and terms.get("loss_cap") == PAPER.LOSS_CAP:
			return "filed"
		if kind == 0 and terms.get("stage") == "quote" and terms.get("owner") == "self" \
				and terms.get("principal") == PAPER.STANDALONE: return "quote"
		return "copyOnly"
	return ""


static func _offer(book: Dictionary) -> Dictionary:
	var reader := _past(book,160)
	var note := _past(book,150)
	var paper := _paper()
	if reader.is_empty() or note.is_empty() or paper == "" or reader.get("origin") != note.branch \
			or reader.get("side") != note.pick: return {}
	# The seven-page offer, Jiyeon's reference, and the startup have their own meetings.
	if not GameState.chapter5_causal_entry_snapshot().is_empty() or _read("arc_y5_final_offer_jiyeon_reference",208,208,4) >= 0 \
			or CAREER.founder(): return {}
	var branch := "direct"
	if V.any_flag(V.BLOCKED.sangchul) or GameState.flags.get("sangchul_truth_buried",false): branch = "closed"
	elif PAPER.negotiation() == "network": branch = "network"
	elif paper == "filed": branch = "receipt"
	var lead := "" if paper == "three_paths" else paper
	return _prompt(209,branch,[str(reader.branch)+"Back"+str(int(reader.pick)),lead],{"paper":paper})


static func _review(book: Dictionary) -> Dictionary:
	var offer := _past(book,209)
	if offer.is_empty() or offer.get("paper") != _paper() or offer.branch not in ["direct","closed","network","receipt"]: return {}
	var alone := V.any_flag(V.BLOCKED.jaehyuk)
	return _prompt(220,"blocked" if alone else "cost",[str(offer.branch)+"Back"+str(int(offer.pick))],
		{"paper":offer.paper,"offer":offer.branch,"answer":int(offer.pick)})


static func _name(book: Dictionary) -> Dictionary:
	var last := _past(book,220)
	var offer := _past(book,209)
	if last.is_empty() or offer.is_empty() or last.get("paper") != _paper() or last.get("offer") != offer.branch \
			or last.get("answer") != offer.pick or last.branch not in ["blocked","cost"]: return {}
	var lead := str(last.branch)+"Back"+str(int(last.pick))
	return _prompt(228,"myName" if V.partner()=="" else "together",[lead],{"paper":last.paper,
		"method":last.branch,"answer":int(last.pick)})


static func _cash(book: Dictionary) -> Dictionary:
	var last := _past(book,228)
	var review := _past(book,220)
	if last.is_empty() or last.get("paper") != _paper() or review.is_empty() or last.get("method") != review.branch \
			or last.get("answer") != review.pick or last.branch not in ["myName","together"]: return {}
	var lead := [str(last.branch)+"Back"+str(int(last.pick))]
	var job := P._job(235)
	if job >= 0: lead.append("post"+str(job))
	return _prompt(238,"pending" if last.paper=="filed" else "own",lead,{"paper":last.paper})


static func scene(week: int, book: Dictionary) -> Dictionary:
	if week != GameState.turn or not AT.has(week) or book.has(_id(week)): return {}
	match week:
		150:
			var source := _source()
			if source != "": return _prompt(week,source)
		155:
			if _south():
				const SAT := "arc_y4_three_promises_deal_only"
				# The visit at Seoul Station did not involve an evening clinic or a ward call.
				if P.FILM.choice_receipt(SAT).has("three_paths"): return _prompt(week,"south")
				return _prompt(week,"south",["clash"+str(_read(SAT,153,153,3))])
		160:
			var old := _past(book,150)
			if old.get("branch","") in ["friend","address","pencil"]:
				return _prompt(week,"private" if old.pick == 0 else "public",
					[str(old.branch)+"Back"+str(int(old.pick))],{"origin":old.branch,"side":int(old.pick)})
		166:
			var south := _past(book,155)
			var signaled := _read("arc_y4_body_witness_hyunsu",164,164,3)
			if south.get("branch")=="south" and _south() and signaled >= 0:
				return _prompt(week,"ring",["southBack"+str(int(south.pick)),"signal"+str(signaled)])
		171: return _hour(book)
		177:
			var call := train_reply()
			if call != "" and not EventManager.father_death_is_monotonic(): return _prompt(week,"answered" if call.begins_with("heard") else "silent",[call],{"call":call})
		191: return _bed(book)
		195: return _return(book)
		200:
			var room := _room()
			if room != "": return _prompt(week,"lamp" if room in ["morning","night"] else "rent",[room],{"room":room})
		209: return _offer(book)
		213:
			var bed := _past(book,191)
			if bed.is_empty() or bed.get("bill") != _bill() or bed.get("call") != train_reply() or bed.get("action") != P._choice(book,_id(177),177): return {}
			if (bed.branch == "loss") == EventManager.father_death_is_monotonic():
				return _prompt(week,"voice" if bed.branch == "ward" else "quiet",[str(bed.branch)+"Back"+str(int(bed.pick))],
					{"at_bed":int(bed.pick)})
		220: return _review(book)
		228: return _name(book)
		238: return _cash(book)
		239:
			var room := _past(book,200)
			if room.is_empty() or room.get("room") != _room() or room.branch not in ["lamp","rent"]: return {}
			return _prompt(week,"bell" if room.pick==0 else "steps",[str(room.branch)+"Back"+str(int(room.pick))],
				{"room":room.room,"side":int(room.pick)})
	return {}


# Several memories can be true on the final night. A signature or a letter
# to Jiyeon takes the lead, but does not erase earlier decisions.
const REST_FLAGS := ["final_burn","rested_finally","reflected_on_state"]
const REST_WORDS := ["lastSleep","lastRest","lastNote"]
const PLAN_FLAGS := ["final_gamble_taken","realistic_finish","drama_accepted"]
const PLAN_WORDS := ["riskAgain","budgetAgain","windowAgain"]


static func _recall(event: String, first: int, last: int, flags: Array, words: Array, lead: String) -> String:
	if lead in flags: return ""
	var choice := _read(event,first,last,flags.size())
	if choice < 0: return ""
	for i in flags.size():
		if GameState.flags.get(flags[i],false) != (i == choice): return ""
	return line(words[choice])


static func _last_evening(id: String, body: String, variants: Dictionary, birthday_shown := false) -> String:
	if GameState.turn != 240: return body
	var lead := ""
	if id == LAST:
		for flag in variants:
			if variants[flag] == body and GameState.flags.get(flag, false):
				lead = flag
				break
		if lead.is_empty(): return body
	elif id != FINAL_LETTERS[1] or body != DataRegistry.find_event(id).get("description"): return body
	var cut := body.find("\n\n")
	if cut < 0: return body
	var opening := body.left(cut)
	# Only drop a standalone countdown. Keep the signed opening, the
	# recipient's own words and both memories when the calendar came first.
	var countdown := str(variants.get("final_burn","")).get_slice("\n\n",0)
	if birthday_shown and id == LAST and (lead in PLAN_FLAGS or opening == countdown):
		opening = ""
	var rest := _recall("arc_37_burn_or_light",204,214,REST_FLAGS,REST_WORDS,lead)
	if rest != "": opening = rest if opening.is_empty() else opening+"\n"+rest
	var paragraphs := PackedStringArray()
	if not opening.is_empty(): paragraphs.append(opening)
	if GameState.flags.get("arc_endgame_sixmonths_seen",false) == true:
		var plan := _recall("arc_endgame_sixmonths",216,237,PLAN_FLAGS,PLAN_WORDS,lead)
		if plan != "": paragraphs.append(plan)
	paragraphs.append(body.substr(cut+2))
	return "\n\n".join(paragraphs)


# Keep the authored variants for earlier flags and the appended memory.
static func opening(id: String, original: String, book: Dictionary) -> String:
	var split := original.find("\n\n[color=")
	var memory := original.substr(split) if split >= 0 else ""
	var body := original.left(split) if split >= 0 else original
	var variants: Dictionary = DataRegistry.find_event(id).get("description_if_known",{})
	var known := body in variants.values()
	if id == NIGHT:
		var hour := _past(book,171)
		if hour.is_empty() or not _valid_hour(hour,book): return original
		var thought := line(str(hour.branch)+"Night"+str(int(hour.pick)))
		if known: return body+"\n\n"+thought+memory
		return line("nightStart")+"\n\n"+thought+"\n\n"+line("nightEnd")+memory
	if id == CROSSING:
		var voice := _past(book,213)
		var bed := _past(book,191)
		var echo := ""
		var loss := EventManager.father_death_is_monotonic()
		if not voice.is_empty() and not bed.is_empty() and voice.get("at_bed")==bed.pick \
				and (voice.branch=="quiet")==loss and (bed.branch=="loss")==loss \
				and bed.get("call")==train_reply() and bed.get("bill")==_bill():
			echo = line(("crossQuiet" if loss else "crossVoice")+str(int(voice.pick)))
		# The localized last paragraph starts the pedestrian countdown.
		# The father's memory belongs before it, the separate choice recap after it.
		var base: String = DataRegistry.find_event(id).get("description", "")
		var boundary := base.rfind("\n\n")
		if boundary < 0 or (not known and body != base):
			return original
		var start := body if known else body.left(boundary)
		if not echo.is_empty():
			start += "\n\n" + echo
		return start + base.substr(boundary) + memory
	if id in FINAL_LETTERS:
		var calendar := ""
		var cash := _past(book,238)
		var paper := _paper()
		if not cash.is_empty() and paper!="" and cash.get("paper")==paper and (cash.branch=="pending")== (paper=="filed"):
			calendar = line(str(cash.branch)+"Last"+str(int(cash.pick)))
		original = _last_evening(id,body,variants,not calendar.is_empty())+memory
		if not calendar.is_empty(): return calendar+"\n\n"+original
	return original


static func ending(id: String, book: Dictionary) -> Dictionary:
	if GameState.turn < 240 or id == "" or GameState.flags.get("full_story_ending_id") != id: return {}
	var room := _past(book,200)
	var last := _past(book,239)
	if last.is_empty() or room.is_empty() or last.get("room") != _room() or last.get("side") != room.pick \
			or last.branch != ("bell" if room.pick==0 else "steps"): return {}
	var tail := line(str(last.branch)+"End"+str(int(last.pick)))
	return {"title":line("title"),"text":tail}


# A memory of a Saturday belongs to its own page, even for an older
# save that never chose a room. No meeting is implied by the snapshot.
static func saturday(id: String, book: Dictionary) -> Dictionary:
	if GameState.turn < 240 or id == "" or GameState.flags.get("full_story_ending_id") != id: return {}
	var reply := _past(book,195)
	var old := _past(book,171)
	if reply.is_empty() or not _valid_hour(old,book): return {}
	var kind: String = reply.branch
	if kind != "away":
		if kind == "owner":
			if old.branch != "store": return {}
		elif kind != RETURN_BY_ROAD[old.road]: return {}
	return {"title":line("saturdayTitle"), "text":line(kind+"End"+str(int(reply.pick)))}
