extends RefCounted
## Rebuild from dated receipts at read time. A change of language, job or
## employment term must never turn an earlier decision into a new one.
const YEARS := preload("res://systems/CareerYears.gd")
const LIFE := preload("res://locale/career_life.json")


static func _choice(key: String, week: int = 0) -> Dictionary:
	var note: Dictionary = YEARS.records().get(key, {})
	# JSON reloads 0 and 1 as floats. Array.has is type-sensitive.
	var pick: Variant = note.get("pick")
	if typeof(pick) not in [TYPE_INT, TYPE_FLOAT] or (pick != 0 and pick != 1): return {}
	var date := int(note.get("week", 0))
	if date < 1 or date > GameState.turn or (week > 0 and date != week): return {}
	return note


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and not b.is_empty() and a.job == b.job and a.get("started", 0) == b.get("started", 0)


static func _years() -> Array[Dictionary]:
	var years: Array[Dictionary] = []
	var book := YEARS.records()
	for i in YEARS.OPEN.size():
		for key in book:
			var start := _choice(key)
			if start.is_empty() or key != str(start.job) + "_" + str(i + 1): continue
			var calendar := YEARS.CLOCK.plan(start, i)
			if calendar.is_empty(): continue
			var chapter: String = start.get("chapter", key)
			if not YEARS.TEXT.data.has(chapter) or not chapter.begins_with(str(start.job) + "_"): continue
			var task := _choice(key + "_take" + str(int(start.pick)), calendar.start)
			if not _same(start, task): task = {}
			var review := _choice(key + "_review", calendar.review)
			if not _same(task, review): review = {}
			var incident := _choice(key + "_incident", YEARS.CLOCK.incident_week(calendar, task, review))
			if not _same(task, incident) or incident.get("chapter") != str(start.job) + "_incident": incident = {}
			var close := _choice(key + "_close", calendar.finish)
			if not _same(task, close): close = {}
			years.append({"i": i, "start": start, "task": task, "close": close, "review": review, "incident": incident, "relay": calendar.relay,
				"line": YEARS.label(chapter, int(start.pick))})
			break
	return years


# Only newly signed decisions can qualify. Preserve family, health crises,
# investment and other established routes above the general health fallback.
static func route() -> String:
	if GameState.turn < 240 or not GameState._full_story_run(): return ""
	var id: String = GameState.current_job.get("id", "")
	var fourth := YEARS.row(id + "_2_close")
	var fifth := YEARS.row(id + "_3_close")
	if fourth.get("chapter") != "mentor" or fifth.get("chapter") != id + "_signature": return ""
	if fourth.week != YEARS.schedule(1).get("finish") or fifth.week != YEARS.schedule(2).get("finish"): return ""
	if YEARS.assignment(1).get("pick") != 0 or YEARS.assignment(2).get("pick") != 0: return ""
	if fourth.pick == 0 and fifth.pick == 0: return "career_climber"
	if fourth.pick == 1 and fifth.pick == 1 and YEARS.assignment(2).get("shared", false):
		return "balanced_life"
	return ""


static func _line(key: String) -> String:
	return YEARS.extra(key)


static func _last(key: String, text: String = "") -> String:
	var entry := _choice(key)
	if entry.is_empty(): return ""
	return _line((key if text.is_empty() else text) + str(int(entry.pick)))


static func _founder() -> String:
	var renewed := _choice("renew")
	if renewed.get("support_cost") == 350000: return _line("hired")
	if renewed.get("support_cost") == 100000:
		for week in YEARS.RELIEF:
			var relief := _choice("relief_" + str(week), week)
			if _same(renewed, relief) and relief.pick == 0: return _line("changed")
		return _line("night")
	return ""


static func _notebook(years: Array[Dictionary]) -> String:
	var first := years.front() as Dictionary
	var last := years.back() as Dictionary
	var notes := PackedStringArray()
	for item in years:
		if not _same(item.start, last.start):
			var job: Dictionary = DataRegistry.get_job(item.start.job)
			notes.append(_line("moved") % [str(job.get("name", "")), item.line])
		elif item == first or item.i < 2 or not _same(first.start, last.start):
			notes.append(_line("slip" if notes.is_empty() else "next") % item.line)
		if not item.review.is_empty():
			notes.append(YEARS.CLOCK.text("note") % YEARS.label(item.review.chapter, int(item.review.pick)))
	return "\n".join(notes)


static func _cost(years: Array[Dictionary]) -> String:
	var pieces := PackedStringArray()
	for item in years:
		if item.i == 0:
			if not item.close.is_empty():
				pieces.append(_line("all" if item.close.pick == 0 else "trade"))
			elif item.task.get("pick") == 1: pieces.append(_line("gave"))
		if item.i == 1:
			if item.close.get("chapter") == "mentor":
				pieces.append(_line("phone" if item.close.pick == 0 else "pupil"))
			elif item.task.get("pick") == 1: pieces.append(_line("split"))
	return " ".join(pieces)


const BACKDROPS := {
	"job_01": "convenience_night", "job_02": "aruba_delivery",
	"job_03": "warehouse_inventory_night", "job_04": "office",
	"job_05": "hagwon_street", "job_06": "office_night",
	"job_07": "warehouse_inventory_night", "job_08": "meeting",
	"job_09": "finale_notice_desk", "job_10": "rental_viewing",
	"job_11": "convenience_rear_table_clear", "job_12": "warehouse_inventory_night",
	"job_13": "convenience_night_steps", "job_14": "office_interview_day",
	"job_15": "office_night"
}


static func read() -> Dictionary:
	var beats: Array[String] = []
	var people := PackedStringArray()
	var images: Array[String] = []
	var titles: Array[String] = []
	var years := _years()
	for key in ["store_case0", "office_case0", "rider_case0", "field_case0"]:
		var early := _choice(key, 60)
		if not early.is_empty():
			images.append(str(BACKDROPS.get(early.job, "warehouse_inventory_night")))
			titles.append(_line("work"))
			beats.append(LIFE.data[key + "_echo" + str(int(early.pick))][LocaleManager.language])
			break
	if not years.is_empty():
		beats.append(_notebook(years))
		var last: Dictionary = years.back()
		var id: String = last.start.job
		images.append(BACKDROPS.get(id, "current_housing"))
		titles.append(_line("work"))
		var cost := _cost(years)
		var signed: bool = last.i == 2 and last.close.get("chapter") == id + "_signature"
		if signed:
			cost = (cost + " " + _line("own" if last.task.pick == 0 else "sent")).strip_edges()
		var title := str(DataRegistry.get_job(id).get("name", _line("work")))
		if not cost.is_empty():
			beats.append(cost)
			images.append(BACKDROPS[id])
			titles.append(title)
		if signed:
			var which := str(int(last.close.pick))
			beats.append(YEARS.signed_text(id + "_end" + which, last.close))
			images.append(BACKDROPS[id])
			titles.append(YEARS.signed_text(id + ("_signature_a" if last.close.pick == 0 else "_signature_b"), last.close))
			# Only the third incident in this profession has the returning
			# colleague. A late hire keeps the actual earlier request instead.
			if last.start.get("chapter") == id + "_3":
				people.append(_line(id + "_trace" + str(int(last.start.pick))))
			people.append(YEARS.signed_text(id + "_after" + which, last.close))
			if not last.review.is_empty():
				if not last.incident.is_empty():
					people.append(YEARS.CLOCK.text(id + "_later" + str(int(last.incident.pick))))
				elif last.relay:
					people.append(YEARS.CLOCK.text(id + "_left" + str(int(last.review.pick))))
				else:
					people.append(YEARS.CLOCK.text("echo" + str(int(last.review.pick))))
			if years.any(func(y): return y.task.get("covered", false) and not y.close.is_empty()):
				people.append(_line("shelter"))
		elif not last.task.is_empty() and not last.close.is_empty():
			beats.append(YEARS.words(str(last.start.chapter) + "_end0"))
			images.append(BACKDROPS[id])
			titles.append(title)
			people.append(_line("carry"))
	var founder := _founder()
	if not founder.is_empty():
		beats.append(founder)
		images.append("office_night")
		titles.append(_line("work"))
	var field := _last("field_last")
	if not field.is_empty():
		beats.append(field)
		images.append("warehouse_inventory_night")
		titles.append(_line("work"))
	for line in [_last("shop_last"), _last("office_last"), _last("store_last"), _last("rider_last"), _last("team"), _last("field_last", "field_after")]:
		if not line.is_empty(): people.append(line)
	if founder.is_empty() and not _choice("team").is_empty():
		var key := "key"
		var note := _choice(key)
		if not note.is_empty():
			var choice: String = LIFE.data[key + ("_a" if note.pick == 0 else "_b")][LocaleManager.language]
			beats.append(_line("slip") % choice)
			images.append("office_night")
			titles.append(_line("work"))
	return {"beats": beats, "images": images, "titles": titles, "people": " ".join(people)}
