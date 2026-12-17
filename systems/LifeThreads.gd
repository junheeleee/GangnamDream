extends RefCounted
## One exchange on the Seoul newcomers' board. Its dates are separate from
## the Saturday outing. Nothing in a gallery, other run or wallet is evidence.
const COPY := preload("res://locale/life_threads.json")
const LIFE := preload("res://systems/LifeDecisions.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const STEPS := ["board_first", "board_proof", "board_copy", "board_note", "board_answer", "board_post"]
const DATES := [117, 138, 156, 182, 206, 222]
const HOME := "current_housing"


static func line(key: String) -> String:
	return COPY.data[key][LocaleManager.language]


static func number(value: Variant) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and is_finite(value) and value == int(value)


static func _opening(id: String, count: int) -> int:
	var row := FILM.choice_receipt(id)
	if not number(row.get("turn")) or row.turn < 1 or row.turn > 48: return -1
	if not number(row.get("choice_index")) or row.choice_index < 0 or row.choice_index >= count: return -1
	return int(row.choice_index)


# Freeze the figures at the night he wrote the reply. A purchase is an
# outflow, never a realized loss. All amounts below are from closed weeks.
static func _statement() -> Dictionary:
	var sums := {"bet":0, "trade":0, "buy":0}
	var last := {"bet":0, "trade":0, "buy":0}
	var counts := {"bet":0, "trade":0, "buy":0}
	for row in LIFE.market().values():
		if not row is Dictionary or row.get("kind") not in ["trade","bet"]: continue
		if not number(row.get("week")) or row.week < 1 or row.week >= DATES[0]: continue
		if not number(row.get("net")) or row.net == 0: continue
		sums[row.kind] += int(row.net)
		last[row.kind] = maxi(last[row.kind], int(row.week))
		counts[row.kind] += 1
	var legs: Dictionary = GameState.flags.get("free_trade_cash_legs", {})
	var sold: bool = last.trade > 0
	for key in legs:
		if not str(key).is_valid_int() or int(key) < 1 or int(key) >= DATES[0]: continue
		var fill: Variant = legs[key]
		if not fill is Dictionary: continue
		if fill.get("sale", 0) != 0: sold = true
		if not number(fill.get("purchase")) or fill.purchase >= 0: continue
		sums.buy -= int(fill.purchase)
		last.buy = maxi(last.buy, int(key))
		counts.buy += 1
	var topic := "trade" if sold else "buy"
	if last.bet > last[topic] or (counts[topic] < 2 and last.bet > 0): topic = "bet"
	if last[topic] == 0 or (topic == "buy" and counts.buy < 2): return {}
	return {"topic":topic, "total":sums[topic], "through":last[topic]}


static func _source() -> Dictionary:
	var facts := _statement()
	if not facts.is_empty(): return facts
	var job: String = GameState.current_job.get("id", "")
	var hired: Variant = GameState.flags.get("job_started_turn")
	if number(hired) and hired >= 1 and hired < DATES[0] and COPY.data.has(job):
		return {"topic":"work", "job":job, "started":int(hired)}
	return {"topic":"room"}


static func _date(index: int, picks: Array) -> int:
	if index == 2 and picks[1] == 1: return 161
	if index == 4 and picks[2] == 1: return 210
	return DATES[index]


static func _past(book: Dictionary, count: int) -> Dictionary:
	var first: Variant = book.get(STEPS[0])
	if not first is Dictionary or not first.get("source") is Dictionary: return {}
	var facts: Dictionary = first.source
	var topic: Variant = facts.get("topic")
	if topic == "work":
		if not number(facts.get("started")) or facts.started < 1 or facts.started >= DATES[0]: return {}
		if not facts.get("job") is String or not facts.job.begins_with("job_") or not COPY.data.has(facts.job): return {}
	elif topic == "room":
		if facts.size() != 1: return {}
	else:
		var actual := _statement()
		if actual.get("topic") != topic or actual.get("total") != facts.get("total") or actual.get("through") != facts.get("through"): return {}
	if topic not in ["work","room","bet","buy","trade"]: return {}
	var picks := []
	for i in count:
		var row: Variant = book.get(STEPS[i])
		if not row is Dictionary or row.get("topic") != topic: return {}
		if row.get("week") != _date(i, picks) or not number(row.get("pick")): return {}
		if int(row.pick) not in [0,1] or not row.get("prior") is Array or row.prior.size() != i: return {}
		for j in i:
			if row.prior[j] != picks[j]: return {}
		picks.append(int(row.pick))
	return {"facts":facts,"picks":picks}


static func _figure(facts: Dictionary) -> String:
	if not facts.has("total"): return ""
	var cash := int(facts.total)
	var sign := "" if facts.topic == "buy" or cash == 0 else ("+" if cash > 0 else "−")
	return line(facts.topic + "_sum") + "   " + sign + LIFE.won(absi(cash))


static func _happened(id: String, week: int) -> bool:
	var row := FILM.choice_receipt(id)
	return number(row.get("turn")) and row.turn == 188 and row.turn < week and number(row.get("choice_index")) and int(row.choice_index) in [0,1]


# The question Minjun can now answer is the one he learned to ask.
static func _subject(picks: Array) -> String:
	if picks[3] == 0: return "bowl" if picks[4] == 0 else "cup"
	return "call" if picks[4] == 0 else "post"


static func scene(week: int, book: Dictionary) -> Dictionary:
	var i := 2 if week == 161 else (4 if week == 210 else DATES.find(week))
	if i < 0 or book.has(STEPS[i]): return {}
	var past := _past(book, i) if i > 0 else {"facts":_source(),"picks":[]}
	if past.is_empty() or week != _date(i, past.picks): return {}
	var p: Array = past.picks
	var facts: Dictionary = past.facts
	var topic: String = facts.topic
	var pages := PackedStringArray()
	var stem := ""
	var heading := ""
	match i:
		0:
			pages.append(line("board"))
			if topic == "work": pages.append(line(facts.job + "_first"))
			pages.append(line(topic + "_ask"))
			stem = topic
			heading = _figure(facts)
		1:
			heading = line(topic + str(p[0]))
			pages.append(line(topic + "_echo" + str(p[0])))
			pages.append(line("request"))
			stem = "proof"
		2:
			stem = "print" if p[1] == 0 else "private"
			pages.append(line(stem + "_back"))
			if topic == "work" and (GameState.current_job.get("id") != facts.job or GameState.flags.get("job_started_turn") != facts.started):
				pages.append(line("former"))
			else:
				pages.append(line(topic + "_detail"))
			heading = line("proof" + str(p[1]))
		3:
			var copy := "print" if p[1] == 0 else "private"
			heading = line(copy + str(p[2]))
			pages.append(line(copy + "_reply" + str(p[2])))
			pages.append(line("turn"))
			stem = "question"
		4:
			heading = line("question" + str(p[3]))
			pages.append(line("letter" + str(p[3])))
			if p[3] == 1:
				var flags := GameState.flags
				if flags.get("father_passed",false) and _happened("arc_father_passing",week):
					pages.append(line("fatherGone"))
				elif not flags.get("father_passed",false) and _happened("arc_y4_father_crisis_stabilized",week):
					pages.append(line("fatherHere"))
			pages.append(line(topic + "_late" + str(p[0])))
			stem = "kitchen" if p[3] == 0 else "night"
		5:
			var last := "kitchen" if p[3] == 0 else "night"
			heading = line(last + str(p[4]))
			pages.append(line(last + "_reply" + str(p[4])))
			var first_meal := _opening("story_prologue_meal", 2)
			if first_meal >= 0: pages.append(line("meal" + str(first_meal)))
			pages.append(line("return"))
			stem = _subject(p)
	return {"id":STEPS[i], "bg":HOME, "memory":heading, "text":"\n\n".join(pages),
		"choices":[line(stem+"0"),line("post1" if i == 5 else stem+"1")], "stem":stem,"source":facts,"prior":p}


static func result(day: Dictionary, pick: int, record: Dictionary) -> String:
	if day.id == STEPS[0]: record.source = day.source.duplicate(true)
	record.topic = day.source.topic
	record.prior = day.prior.duplicate()
	if day.id == STEPS[5] and pick == 1: return line("post_did1")
	return line(day.stem + "_did" + str(pick))


static func ending(book: Dictionary) -> Array:
	if GameState.turn < 240: return []
	var past := _past(book, STEPS.size())
	if past.is_empty(): return []
	var p: Array = past.picks
	var motive := _opening(FILM.FIRST_PAGE, 3)
	var first := line("wish" + str(motive)) if motive >= 0 else line("wish")
	var last := "kitchen" if p[3] == 0 else "night"
	var reply: String = [["print_note","taken_down"],["private_note","private_room"]][p[1]][p[2]]
	return [
		{"title":line("caption"+str(p[1])), "line":line(past.facts.topic + "_end" + str(p[0])) + "\n" + line(reply)},
		{"title":line(last+"_title"+str(p[4])), "line":first + "\n" + line(_subject(p)+"_end"+str(p[5]))},
	]
