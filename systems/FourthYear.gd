extends RefCounted
## The free Saturday from week 154. Store facts rather than translated
## paragraphs. Never infer an old answer from the current job or balance.
const THREAD := preload("res://systems/LifeThreads.gd")
const COPY := preload("res://locale/fourth_year.json")
const VISITS := preload("res://systems/StoryVisits.gd")
const LIFE := preload("res://systems/LifeDecisions.gd")
const PLAN := "sat_plan"
const ACT := "sat_act"
const RETURN := "sat_return"
const HOME := "current_housing"
const WEEKS := {
	"trade":[176,215], "bet":[179,219], "daeun":[176,219], "jiyeon":[179,215],
	"job":[176,215], "mother":[179,219], "solo":[176,219],
}


static func line(key: String) -> String:
	return COPY.data[key][LocaleManager.language]


static func _valid(row: Dictionary, week: int) -> bool:
	# Godot reads JSON numbers as floats. Array.has() distinguishes 0.0 from 0.
	var choice: Variant = row.get("pick")
	return row.get("week") == week and (choice == 0 or choice == 1)


# Gross stakes, estimates, practice points and unrealized gains are never
# compared here. Only non-zero net settlements already booked this run.
static func _pair(road: String) -> Array:
	var by_week := {}
	for result in LIFE.market().values():
		var w := int(result.get("week", 0))
		if result.get("kind") == road and w > 0 and w < 163 and int(result.get("net",0)) != 0:
			by_week[w] = int(result.net)
	if by_week.size() < 2: return []
	var weeks := by_week.keys()
	weeks.sort()
	var rows := []
	for w in [weeks[-2], weeks[-1]]:
		rows.append({"week":w, "net":by_week[w]})
	return rows


static func _caption(row: Dictionary) -> String:
	var slot := int(GameState.year) * 48 + (int(GameState.month) - 1) * 4 + int(GameState.week_of_month) - 1
	slot -= int(GameState.turn) - int(row.week)
	var date := LocaleManager.ui("%d년 %d월 %d주차", "%04d-%02d W%d") % [
		floori(slot / 48.0), floori((slot % 48) / 4.0) + 1, slot % 4 + 1]
	return date + "   " + ("+" if row.net > 0 else "−") + LIFE.won(absi(int(row.net)))


static func _available(road: String, source: Dictionary, week: int) -> bool:
	match road:
		"daeun","jiyeon":
			if VISITS.channel(road, week) not in ["phone","local","busan"]: return false
			if VISITS.partner() == road: return true
			# Warm answers to her Busan call precede the relationship label.
			# No in-person date, and no invitation after choosing distance.
			return road == "jiyeon" and VISITS.partner() == "" and _busan_call(week)
		"job":
			var job: String = GameState.current_job.get("id","")
			var start := int(GameState.flags.get("job_started_turn",0))
			return job != "" and job == source.get("job") and start == source.get("started") and start > 0 and start <= 151
		"mother": return VISITS.channel("mother", week) != ""
	return road in WEEKS


static func _busan_call(week: int) -> bool:
	if VISITS.jiyeon_status() in ["apart","left"]: return false
	if not (0 < VISITS.when(VISITS.CALL) and VISITS.when(VISITS.CALL) < week): return false
	if VISITS.chose(VISITS.CALL) not in [0,1]: return false
	if week > 193 and VISITS.chose(VISITS.RETURN) != 0: return false
	return VISITS.chose(VISITS.SEOUL) in [-1,0]


static func _plan(first: int) -> Dictionary:
	var source: Dictionary = {"job":GameState.current_job.get("id",""), "started":int(GameState.flags.get("job_started_turn",0))}
	var options := []
	for road in ["trade","bet"]:
		var history := _pair(road)
		if history.size() == 2:
			options.append({"road":road,"history":history})
	if options.size() == 2 and options[1].history.back().week > options[0].history.back().week:
		options.reverse()
	var partner := VISITS.partner()
	if partner == "" and _busan_call(163): partner = "jiyeon"
	if partner != "" and _available(partner, {}, 163):
		options.append({"road":partner})
	if _available("job", source, 163):
		var assignment := {"road":"job","job":source.job,"started":source.started}
		if THREAD.COPY.data.has(source.job): assignment["case"] = source.job
		options.append(assignment)
	if _available("mother", {}, 163):
		options.append({"road":"mother"})
	options.append({"road":"solo"})
	if options.size() < 2: return {}
	var alternative: Dictionary = options[1] if first == 0 else options.back()
	return {"id":PLAN, "text":line("hour" if first == 0 else "day"), "bg":HOME,
		"choices":[line(options[0].road), line(alternative.road)], "records":[options[0],alternative]}


static func _history(plan: Dictionary) -> Array:
	var entries: Array = plan.get("history", [])
	if entries.size() != 2 or not entries[0] is Dictionary or not entries[1] is Dictionary: return []
	var settled := _pair(plan.road)
	if settled.size() != 2: return []
	# Compare individual numbers. JSON reloads ints as floats and container
	# equality would silently lose real decisions made before a save.
	for i in 2:
		if entries[i].get("week") != settled[i].week or entries[i].get("net") != settled[i].net: return []
	return settled


static func _site(road: String) -> String:
	return "street_day" if road in ["jiyeon","solo"] else HOME


# A job chosen before the new cases shipped keeps the original question.
# A completed handover survives retirement, but a new hire cannot finish it.
static func _case(plan: Dictionary) -> String:
	var id: Variant = plan.get("case", "")
	if not id is String or plan.get("road") != "job" or id != plan.get("job") or not THREAD.COPY.data.has(id): return ""
	return id


static func _assignment(id: String, week: int, book: Dictionary) -> Dictionary:
	var day := {"id":ACT, "road":"job", "bg":HOME, "case":id}
	if week == WEEKS.job[0]:
		day.text = THREAD.line("handoff") + "\n\n" + THREAD.line(id)
		day.choices = [THREAD.line(id+"a"), THREAD.line(id+"b")]
		return day
	var act: Dictionary = book.get(ACT, {})
	if not _valid(act, WEEKS.job[0]) or act.get("road") != "job" or act.get("case") != id: return {}
	var method := "guide" if act.pick == 0 else "try"
	day.id = RETURN
	day.method = method
	day.memory = THREAD.line(id+("a" if act.pick == 0 else "b"))
	day.text = THREAD.line(id+"_later") + "\n\n" + THREAD.line(method)
	day.choices = [THREAD.line(method+"0"), THREAD.line(method+"1")]
	return day


static func scene(week: int, book: Dictionary) -> Dictionary:
	var first: Dictionary = book.get("saturday", {})
	if not _valid(first, 154): return {}
	if week == 163: return _plan(int(first.pick))
	var plan: Dictionary = book.get(PLAN, {})
	var road: String = plan.get("road", "")
	if not _valid(plan, 163) or not WEEKS.has(road) or week not in WEEKS[road]: return {}
	if not _available(road, plan, week): return {}
	var task := _case(plan)
	if plan.has("case") and task == "": return {}
	if task != "": return _assignment(task, week, book)
	var ledger := road in ["trade","bet"]
	var rows := _history(plan) if ledger else []
	if ledger and rows.is_empty(): return {}
	if week == WEEKS[road][0]:
		var labels := [_caption(rows[0]),_caption(rows[1])] if ledger else [line(road+"_left"),line(road+"_right")]
		return {"id":ACT, "road":road, "text":line(road+"_open"), "bg":_site(road), "choices":labels}
	var act: Dictionary = book.get(ACT, {})
	if not _valid(act, WEEKS[road][0]) or act.get("road") != road or act.has("case"): return {}
	var choice := int(act.pick)
	var intro := _caption(rows[choice]) if ledger else line(road + ("_left" if choice == 0 else "_right"))
	var follow := "trade_again1" if road == "trade" and choice == 1 else road+"_again"
	return {"id":RETURN, "road":road, "text":line(follow), "memory":intro, "bg":_site(road),
		"choices":[line(road+"_a"),line(road+"_b")]}


static func result(day: Dictionary, pick: int, record: Dictionary) -> String:
	if day.id == PLAN:
		record.merge(day.records[pick])
		return line(record.road+"_start")
	record.road = day.road
	if day.has("case"):
		record.case = day.case
		if day.id == ACT: return THREAD.line(day.case+("a" if pick == 0 else "b")+"_done")
		return THREAD.line(day.method+"_did"+str(pick))
	return line(day.road + ("_mark" if day.id == ACT else "_") + str(pick))


static func place(day: Dictionary, pick: int) -> String:
	return _site(day.records[pick].road) if day.id == PLAN else day.bg


static func memory(book: Dictionary) -> Dictionary:
	if GameState.turn < 240: return {}
	var plan: Dictionary = book.get(PLAN,{})
	var act: Dictionary = book.get(ACT,{})
	var last: Dictionary = book.get(RETURN,{})
	var road: String = plan.get("road","")
	if not WEEKS.has(road) or not _valid(book.get("saturday",{}),154) or not _valid(plan,163): return {}
	if not _valid(act,WEEKS[road][0]) or not _valid(last,WEEKS[road][1]): return {}
	if act.get("road") != road or last.get("road") != road: return {}
	var task := _case(plan)
	if plan.has("case") and task == "": return {}
	if task != "":
		if act.get("case") != task or last.get("case") != task: return {}
		var method := "guide" if act.pick == 0 else "try"
		return {"title":THREAD.line(task+("a" if act.pick == 0 else "b")), "place":HOME,
			"line":THREAD.line(task+"_end") + " " + THREAD.line(method+"_end"+str(int(last.pick)))}
	if act.has("case") or last.has("case"): return {}
	var title := ""
	if road in ["trade","bet"]:
		var rows := _history(plan)
		if rows.is_empty(): return {}
		title = _caption(rows[int(act.pick)])
	else:
		title = line(road + ("_left" if act.pick == 0 else "_right"))
	# These are keepsakes, never a new visit to an ex or a former workplace.
	return {"title":title, "place":HOME, "line":line(road+"_end"+str(int(last.pick)))}
