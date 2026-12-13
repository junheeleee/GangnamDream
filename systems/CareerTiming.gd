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
	if note.get("calendar") != 1: return false
	return note.week == opening(note.job, year, false) or note.week == opening(note.job, year, true)


static func plan(note: Dictionary, year: int) -> Dictionary:
	if not valid_start(note, year): return {}
	var id: String = note.job
	var rules: Array = ROSTER[id]
	var season: Array = rules[3 + year]
	var pattern := 0
	var start: int = TAKE[year]
	var fresh: bool = note.get("calendar") == 1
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
		"review": shifts[mid], "mid": mid, "fresh": fresh,
		"mode": rules[0] if fresh and rules[1] == year else ""}


static func review_kind(schedule: Dictionary, year: int, task: Dictionary) -> String:
	if task.is_empty() or not schedule.fresh: return ""
	if task.pick == 0: return schedule.mode
	return "return" if year == 2 else ""


static func review_label(key: String, pick: int) -> String:
	return text(key + ("_a" if pick == 0 else "_b"))


static func question(id: String, job: String, kind: String, bg: String, stats: String, calendar: Dictionary) -> Dictionary:
	var key := job + ("_back" if kind == "return" else "_work")
	var terms := text(kind)
	if kind == "return":
		terms = terms % [calendar.shifts[calendar.mid + 3], calendar.shifts[calendar.mid + 4]]
	return {"id": id, "chapter": key, "bg": bg,
		"text": text(key) + "\n" + terms + "\n" + stats,
		"choices": [review_label(key, 0), review_label(key, 1)]}


static func effort(plan_data: Dictionary, task: Dictionary, review: Dictionary, week: int, year: int) -> Vector2i:
	var i: int = plan_data.shifts.find(week)
	if i < 0: return Vector2i.ZERO
	var mid: int = plan_data.mid
	var answer: int = int(review.pick) if review.get("week", 999) <= week else -1
	var kind := review_kind(plan_data, year, task)
	if task.pick == 1:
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
