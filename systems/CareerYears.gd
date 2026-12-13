extends RefCounted
## The first choice leaves evidence. A second request depends on that evidence,
## and only the person who stayed for the assignment can take pay or time off.
const TEXT := preload("res://locale/career_years.json")
const OPEN := [118, 164, 211]
const TAKE := [128, 176, 216]
const CLOSE := [138, 186, 226]
const RELIEF := [184, 208, 232]
const STORY := "career_decisions"
const SWITCH := 250000


static func words(key: String) -> String:
	return TEXT.data[key][LocaleManager.language]


static func records() -> Dictionary:
	return GameState.flags.get(STORY, {})


static func row(key: String) -> Dictionary:
	var previous: Dictionary = records().get(key, {})
	if previous.get("job") != GameState.current_job.get("id", ""): return {}
	if previous.get("started") != GameState.flags.get("job_started_turn", 0): return {}
	return previous


static func prefix(year: int) -> String:
	var id: String = GameState.current_job.get("id", "")
	if not TEXT.data.has(id + "_1"): return ""
	return id + "_" + str(year + 1)


# Keep the slot in the save key. A person hired late starts with the first
# case in that occupation. The month and year readers retain its actual text.
static func chapter(year: int) -> String:
	var id: String = GameState.current_job.get("id", "")
	var seen := 0
	for i in year:
		if not row(prefix(i)).is_empty(): seen += 1
	return id + "_" + str(seen + 1)


static func memory(key: String) -> String:
	var opening: Dictionary = records()[key]
	var stem: String = opening.get("chapter", key)
	var follow := "_take" + str(int(opening.pick))
	var task: Dictionary = records().get(key + follow, {})
	if task.is_empty() or task.week > GameState.turn: return label(stem, int(opening.pick))
	if int(task.pick) == 1: return words("passed") % words(stem + "_pass")
	var paid: Dictionary = records().get(key + "_close", {})
	if paid.is_empty() or paid.week > GameState.turn: return words(stem + follow)
	return words("remember" + str(int(paid.pick))) % words(stem + follow)


static func active_support(week: int) -> bool:
	var job: Dictionary = GameState.current_job
	if job.get("work_title") != "partner" or GameState.flags.get("startup_exit", false): return false
	var renewal := row("renew")
	for date in RELIEF:
		if date <= week and row("relief_" + str(date)).get("pick") == 0: return false
	return renewal.get("support_cost") == 100000 and renewal.get("week", 999) <= week


static func due(week: int) -> String:
	if week in RELIEF and active_support(week): return "relief_" + str(week)
	var year := TAKE.find(week)
	if year >= 0:
		var base := prefix(year)
		if base != "" and not row(base).is_empty():
			return base + "_take" + str(int(row(base).pick))
	year = CLOSE.find(week)
	if year >= 0:
		var base := prefix(year)
		if base != "" and assignment(year).get("pick") == 0:
			return base + "_close"
	return ""


static func assignment(year: int) -> Dictionary:
	if year < 0: return {}
	var base := prefix(year)
	if base.is_empty() or row(base).is_empty(): return {}
	return row(base + "_take" + str(int(row(base).pick)))


static func conditions(year: int) -> Dictionary:
	# Colleagues who took the last handover can cover part of the next one.
	var shared: bool = assignment(year - 1).get("pick") == 1
	var independent: bool = row(prefix(year)).get("pick") == 0
	var grade := int(GameState.current_job.get("tier", 1))
	var gross := 450000 + 150000 * grade + (150000 if independent else 0)
	return {"pay": gross, "hp": 3 if independent and not shared else 2,
		"strain": (6 if independent else 5) - int(shared), "shared": shared}


static func pressure(week: int) -> Vector2i:
	if active_support(week): return Vector2i(1, 4)
	for year in TAKE.size():
		if week < TAKE[year] or week >= CLOSE[year]: continue
		var job := assignment(year)
		if job.get("pick") == 0: return Vector2i(job.hp, job.strain)
	return Vector2i.ZERO


static func label(key: String, pick: int) -> String:
	if key.begins_with("relief_"): return words("swap" if pick == 0 else "stay")
	if key.ends_with("_close"): return words("cash" if pick == 0 else "leave")
	if key.contains("_take"):
		return words(key if pick == 0 else key.get_slice("_take", 0) + "_pass")
	return words(key + ("_a" if pick == 0 else "_b"))


static func closing(year: int, reply: Dictionary) -> String:
	return words(chapter(year) + "_end" + str(int(reply.pick)))


static func scene(week: int, key: String, terms: String, bg: String) -> Dictionary:
	var body := ""
	var prose := key
	if week in OPEN:
		prose = chapter(OPEN.find(week))
		body = words(prose) + "\n" + terms
	elif week in TAKE:
		var year := TAKE.find(week)
		var detail := conditions(year)
		prose = chapter(year) + "_take" + str(int(row(prefix(year)).pick))
		body = words(chapter(year) + "_reply" + str(int(row(prefix(year)).pick)))
		if detail.shared: body += "\n" + words("shared")
		body += "\n" + words("quote") % [LocaleManager.format_whole_won(detail.pay), detail.hp, detail.strain]
	elif week in CLOSE:
		var year := CLOSE.find(week)
		var task := assignment(year)
		body = closing(year, task) + "\n" + words("balance") % [LocaleManager.format_whole_won(task.pay), LocaleManager.format_whole_won(int(task.pay) / 2)]
	else:
		body = words(key) + "\n" + words("switch")
		bg = "office_night"
	body += "\n" + words("body") % [GameState.health, GameState.mental]
	return {"id": key, "bg": bg, "text": body, "choices": [label(prose, 0), label(prose, 1)], "chapter": prose}


static func resolve(week: int, pick: int, entry: Dictionary) -> String:
	var a := pick == 0
	var result := label(entry.chapter, pick)
	if week in OPEN:
		if a: entry["gain"] = 180000
		GameState.modify_stat("mental", -3 if a else 3)
		if not a: GameState.modify_stat("intelligence", 2)
	elif week in TAKE:
		if a:
			entry.merge(conditions(TAKE.find(week)))
			result += "\n" + words("start") % CLOSE[TAKE.find(week)]
		else:
			GameState.modify_stat("mental", 4)
			result = closing(TAKE.find(week), entry)
	elif week in CLOSE:
		var pay: int = assignment(CLOSE.find(week)).pay
		entry["gain"] = pay if a else pay / 2
		if not a:
			GameState.modify_stat("health", 10)
			GameState.modify_stat("mental", 12)
		result = words("deposit" if a else "day_off")
	elif a:
		GameState.current_job.effective_salary -= SWITCH
		GameState.monthly_income -= SWITCH
		result = words("first_night")
	else:
		result = words("alarm")
	return result
