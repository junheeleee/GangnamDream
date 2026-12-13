extends RefCounted
## A dated assignment is pinned by its first answer. Keep this version readable
## for existing calendars. No RNG or UI lookups when reading a saved receipt.
const TEXT := preload("res://locale/career_timing.json")
const OPEN := [118, 164, 211]
const TAKE := [128, 176, 216]
const CLOSE := [138, 186, 226]
# Ten paid shifts. Entries are the number of booked weeks before each pause.
const PAUSES := [[], [5, 5], [3, 7], [2, 4, 6, 8], [4, 4, 4], [7]]
# Profession: kind of decision, season (0 = year 3), zero-based review shift,
# then three seasons [opening, after delegation, A offer, A pattern, B offer, B pattern].
const ROSTER := {
	"job_01": ["split", 0, 2, [104, 105, 109, 3, 112, 0], [147, 148, 154, 1, 158, 4], [196, 197, 201, 4, 203, 1]],
	"job_02": ["split", 1, 3, [108, 109, 115, 2, 118, 0], [151, 152, 155, 3, 158, 1], [199, 200, 205, 2, 208, 0]],
	"job_03": ["front", 1, 4, [107, 108, 115, 4, 117, 0], [149, 150, 152, 0, 156, 2], [201, 202, 208, 1, 211, 3]],
	"job_04": ["audit", 0, 3, [100, 101, 105, 0, 108, 3], [154, 155, 160, 2, 162, 5], [196, 197, 202, 3, 205, 0]],
	"job_05": ["front", 0, 5, [115, 116, 120, 1, 123, 5], [148, 149, 156, 4, 159, 2], [206, 207, 210, 5, 212, 3]],
	"job_06": ["audit", 1, 2, [109, 110, 116, 1, 119, 3], [152, 153, 161, 5, 164, 1], [197, 198, 203, 1, 207, 3]],
	"job_07": ["audit", 0, 4, [105, 106, 111, 5, 115, 2], [146, 147, 150, 1, 153, 4], [196, 197, 199, 0, 203, 3]],
	"job_08": ["split", 1, 2, [111, 112, 119, 4, 122, 2], [156, 158, 161, 1, 164, 5], [202, 203, 208, 0, 211, 4]],
	"job_09": ["front", 0, 3, [102, 103, 109, 0, 112, 2], [151, 152, 158, 0, 161, 2], [194, 195, 199, 4, 203, 0]],
	"job_10": ["audit", 1, 5, [114, 115, 120, 5, 124, 2], [146, 147, 154, 4, 156, 1], [203, 205, 209, 2, 212, 5]],
	"job_11": ["front", 0, 2, [106, 107, 110, 2, 114, 0], [153, 154, 159, 2, 162, 0], [198, 199, 201, 5, 205, 3]],
	"job_12": ["split", 0, 5, [103, 104, 109, 1, 111, 3], [150, 151, 156, 3, 158, 5], [200, 201, 207, 3, 209, 5]],
	"job_13": ["audit", 1, 4, [101, 102, 107, 2, 110, 5], [145, 146, 149, 5, 151, 2], [195, 196, 200, 2, 203, 5]],
	"job_14": ["split", 0, 4, [112, 114, 120, 0, 123, 4], [155, 156, 162, 0, 165, 4], [205, 206, 211, 0, 213, 4]],
	"job_15": ["front", 1, 3, [110, 111, 116, 5, 119, 1], [148, 149, 152, 2, 155, 4], [197, 198, 203, 5, 206, 1]],
}
# Handovers in new fifth-year calendars. Before the decision, only the listed
# shifts cost 3/5. After it, each option owns its dates, effort and closing pay.
# Dates index the booked shifts, never the calendar gaps between them.
const HANDOVER := {
	"job_01": [[0, 1], [[2, 3, 4, 5, 6], 3, 5, 150000], [[2, 3, 4], 3, 5, 0]],
	"job_02": [[1, 2], [[3, 4, 6, 8], 4, 4, 180000], [[3, 5, 7], 2, 6, 60000]],
	"job_03": [[0, 3], [[4, 5, 6], 5, 4, 120000], [[4, 5, 6, 7], 4, 5, 110000]],
	"job_04": [[0, 1, 2], [[3, 4, 5, 6, 7], 3, 7, 220000], [[3, 5, 6, 8], 4, 5, 100000]],
	"job_05": [[2, 4], [[5, 7, 9], 3, 5, 60000], [[5, 6, 8], 3, 7, 110000]],
	"job_06": [[0, 1], [[2, 3, 4, 6, 7], 4, 6, 210000], [[2, 3, 5, 7, 8, 9], 3, 5, 130000]],
	"job_07": [[0, 1, 3], [[4, 5, 7, 9], 4, 7, 160000], [[4, 5, 6, 7, 9], 4, 5, 180000]],
	"job_08": [[1], [[2, 3, 7, 8, 9], 3, 5, 160000], [[2, 4, 6, 8], 2, 6, 90000]],
	"job_09": [[0, 2], [[3, 4, 5, 6], 4, 4, 120000], [[3, 4, 6, 9], 3, 5, 80000]],
	"job_10": [[0, 1, 2, 4], [[5, 7, 9], 5, 5, 170000], [[5, 6, 7, 8], 3, 6, 120000]],
	"job_11": [[0, 1], [[2, 3, 4, 5, 6, 7], 3, 6, 200000], [[2, 4, 5, 7, 9], 4, 5, 110000]],
	"job_12": [[0, 2, 4], [[5, 6, 7, 8], 3, 5, 160000], [[5, 6, 7, 9], 3, 6, 130000]],
	"job_13": [[1, 2], [[4, 6, 9], 2, 7, 70000], [[4, 5, 6, 7], 3, 5, 130000]],
	"job_14": [[0, 3], [[4, 5, 7, 8], 3, 6, 140000], [[4, 5, 6], 2, 5, 40000]],
	"job_15": [[0, 2], [[3, 4, 7, 9], 4, 5, 180000], [[3, 5, 6, 8], 2, 6, 90000]],
}
# One course uncovers another problem. Prior answer, shift, additional
# effort *this week* and fee due on completion for taking the intervention.
const INCIDENT := {
	"job_04": [1, 6, 2, 4, 80000],
	"job_06": [0, 4, 1, 5, 100000],
	"job_07": [0, 7, 3, 3, 70000],
	"job_10": [1, 7, 4, 2, 90000],
	"job_11": [1, 9, 2, 5, 120000],
}
const SHARE := 150000
const EXTRA := 120000
const COVER := 150000


static func text(key: String) -> String:
	return TEXT.data[key][LocaleManager.language]


static func opening(id: String, year: int, delegated: bool) -> int:
	return ROSTER[id][3 + year][int(delegated)]


static func valid_start(note: Dictionary, year: int) -> bool:
	if not ROSTER.has(note.get("job", "")): return false
	if note.week == OPEN[year]: return true
	if note.get("calendar") != 1 and note.get("calendar") != 2: return false
	return note.week == opening(note.job, year, false) or note.week == opening(note.job, year, true)


static func plan(note: Dictionary, year: int) -> Dictionary:
	if not valid_start(note, year): return {}
	var id: String = note.job
	var rules: Array = ROSTER[id]
	var season: Array = rules[3 + year]
	var pattern := 0
	var start: int = TAKE[year]
	var fresh: bool = note.get("calendar") == 1 or note.get("calendar") == 2
	if fresh:
		if note.week == OPEN[year]:
			# Late entry or a save that passed its new opening before migration.
			if year == 1: start = 168
		else:
			var offset := 2 + int(note.pick) * 2
			start = season[offset]
			pattern = season[offset + 1]
	var shifts: Array[int] = []
	for i in 10:
		var date := start + i
		for pause in PAUSES[pattern]:
			if pause <= i: date += 1
		shifts.append(date)
	var mid: int = rules[2]
	return {"start": start, "finish": shifts[9] + 1, "shifts": shifts, "pattern": pattern,
		"relay": year == 2 and note.get("calendar") == 2, "job": id,
		"review": shifts[mid], "mid": mid, "fresh": fresh,
		"mode": rules[0] if fresh and rules[1] == year else ""}


static func review_kind(schedule: Dictionary, year: int, task: Dictionary) -> String:
	if task.is_empty() or not schedule.fresh: return ""
	if task.pick == 0: return schedule.mode
	return "return" if year == 2 else ""


static func review_label(key: String, pick: int) -> String:
	return text(key + ("_a" if pick == 0 else "_b"))


static func incident_week(calendar: Dictionary, task: Dictionary, review: Dictionary) -> int:
	if not calendar.get("relay", false) or task.get("pick") != 1 or not INCIDENT.has(calendar.job): return -1
	var incident: Array = INCIDENT[calendar.job]
	if review.get("week") != calendar.review or review.get("pick") != incident[0]: return -1
	return calendar.shifts[incident[1]]


static func _dates(calendar: Dictionary, slots: Array) -> String:
	var dates := PackedStringArray()
	for i in slots: dates.append(str(calendar.shifts[i]))
	return "·".join(dates)


static func preview(calendar: Dictionary) -> String:
	return text("relay_due") % [_dates(calendar, HANDOVER[calendar.job][0]), calendar.review]


static func terms(calendar: Dictionary, pick: int) -> String:
	var option: Array = HANDOVER[calendar.job][pick + 1]
	return text("relay_terms") % [_dates(calendar, option[0]), option[1], option[2], LocaleManager.format_whole_won(option[3])]


# The plain reading remains available to history and text-only consumers.
# Pass signed amounts separately so clients never infer prices from prose.
static func card(key: String) -> String:
	return text("card_" + key)


static func first_terms() -> Array:
	return [{"when": card("today"), "mind": -3, "note": card("reward"), "won": 180000},
		{"when": card("today"), "mind": 3, "intel": 2, "note": card("free")}]


static func delegate_terms(calendar: Dictionary, year: int) -> Dictionary:
	if year != 2 or not calendar.fresh: return {"when": card("today"), "mind": 4, "note": card("free")}
	if not calendar.relay: return {"when": text("delegate")}
	return {"dates": card("check") % _dates(calendar, HANDOVER[calendar.job][0]), "hp": -3, "mind": -5,
		"note": card("next") % calendar.review}


static func _review_terms(kind: String, calendar: Dictionary) -> Array:
	var keep := {"when": card("keep"), "note": card("same")}
	match kind:
		"return":
			if not calendar.relay:
				var extra := [calendar.mid + 3, calendar.mid + 4]
				return [{"dates": card("days") % _dates(calendar, extra), "hp": -3, "mind": -5,
					"note": card("more"), "won": COVER}, keep]
			var options := []
			for i in [1, 2]:
				var row: Array = HANDOVER[calendar.job][i]
				options.append({"dates": card("days") % _dates(calendar, row[0]),
					"hp": -row[1], "mind": -row[2], "note": card("bonus"), "won": row[3]})
			return options
		"audit":
			return [{"when": card("two"), "hp": -1, "mind": -3, "note": card("more"), "won": EXTRA}, keep]
		"split":
			return [keep, {"when": card("less"), "hp": 1, "mind": 2, "note": card("split"), "won": -SHARE}]
		"front":
			return [{"when": card("double"), "note": card("skip")}, keep]
	return []


static func incident_scene(id: String, job: String, bg: String, stats: String) -> Dictionary:
	var key := job + "_incident"
	var rule: Array = INCIDENT[job]
	return {"id": id, "bg": bg, "chapter": key,
		"story": text(job + "_left" + str(rule[0])) + "\n" + text(key),
		"terms": [{"when": card("plus"), "hp": -rule[2], "mind": -rule[3], "note": card("more"), "won": rule[4]},
			{"when": card("as_is"), "note": card("same")}],
		"choices": [review_label(key, 0), review_label(key, 1)],
		"text": text(job + "_left" + str(rule[0])) + "\n" + text(key) + "\n" + text("incident_terms") % [rule[2], rule[3], LocaleManager.format_whole_won(rule[4])] + "\n" + stats}


static func question(id: String, job: String, kind: String, bg: String, stats: String, calendar: Dictionary) -> Dictionary:
	var key := job + ("_back" if kind == "return" else "_work")
	var detail := text(kind)
	if kind == "return":
		if calendar.relay:
			if TEXT.data.has(job + "_relay"): key = job + "_relay"
			detail = "① " + terms(calendar, 0) + "\n② " + terms(calendar, 1)
		else:
			detail = detail % [calendar.shifts[calendar.mid + 3], calendar.shifts[calendar.mid + 4]]
	return {"id": id, "chapter": key, "bg": bg,
		"story": text(key), "terms": _review_terms(kind, calendar),
		"text": text(key) + "\n" + detail + "\n" + stats,
		"choices": [review_label(key, 0), review_label(key, 1)]}


static func effort(plan_data: Dictionary, task: Dictionary, review: Dictionary, week: int, year: int) -> Vector2i:
	var i: int = plan_data.shifts.find(week)
	if i < 0: return Vector2i.ZERO
	var mid: int = plan_data.mid
	var answer: int = int(review.pick) if review.get("week", 999) <= week else -1
	var kind := review_kind(plan_data, year, task)
	if task.pick == 1:
		if kind == "return" and plan_data.relay:
			var shifts: Array = HANDOVER[plan_data.job]
			if i < mid: return Vector2i(3, 5) if i in shifts[0] else Vector2i.ZERO
			if answer < 0: return Vector2i.ZERO
			var option: Array = shifts[answer + 1]
			return Vector2i(option[1], option[2]) if i in option[0] else Vector2i.ZERO
		if kind == "return" and i >= mid - 2 and i <= mid + (4 if answer == 0 else 2):
			return Vector2i(3, 5)
		return Vector2i.ZERO
	if task.get("covered", false) and i in [0, 9]: return Vector2i.ZERO
	var burden := Vector2i(task.hp, task.strain)
	if i < mid or answer < 0: return burden
	match kind:
		"front":
			if answer == 0:
				if i in [7, 8]: return Vector2i.ZERO
				if i < mid + 2: return burden * 2
		"split":
			if answer == 1: return burden - Vector2i(1, 2)
		"audit":
			if answer == 0 and i < mid + 2: return burden + Vector2i(1, 3)
	return burden


static func adjustment(kind: String, pick: int) -> int:
	if kind == "split" and pick == 1: return -SHARE
	if kind == "audit" and pick == 0: return EXTRA
	if kind == "return" and pick == 0: return COVER
	return 0
