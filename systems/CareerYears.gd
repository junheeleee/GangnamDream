extends RefCounted
## The first choice leaves evidence. A second request depends on that evidence,
## and only the person who stayed for the assignment can take pay or time off.
## The final decision belongs to both the lead and the person who handed over.
const CODA := preload("res://locale/career_afterword.json")
const PREMIUM := 180000
const TEXT := preload("res://locale/career_years.json")
const OPEN := [118, 164, 211]
const TAKE := [128, 176, 216]
const CLOSE := [138, 186, 226]
const RELIEF := [184, 208, 232]
const STORY := "career_decisions"
const SWITCH := 250000


static func words(key: String) -> String:
	return TEXT.data[key][LocaleManager.language]


static func extra(key: String) -> String:
	return CODA.data[key][LocaleManager.language]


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
	var paid: Dictionary = records().get(key + "_close", {})
	if paid.get("week", 999) <= GameState.turn and paid.get("chapter", "") != key + "_close" and paid.has("chapter"):
		return " · ".join([label(task.chapter, task.pick), label(paid.chapter, paid.pick)])
	if int(task.pick) == 1: return words("passed") % words(stem + "_pass")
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
		if base != "" and (assignment(year).get("pick") == 0 or (year == 2 and assignment(year).get("pick") == 1)):
			return base + "_close"
	return ""


static func assignment(year: int) -> Dictionary:
	if year < 0: return {}
	var base := prefix(year)
	if base.is_empty() or row(base).is_empty(): return {}
	return row(base + "_take" + str(int(row(base).pick)))


# Two shifts on the next assignment, once per contract. Old saves that
# received only two days off retain their original terms.
static func covered(year: int) -> bool:
	if year < 1 or not row(prefix(0) + "_close").get("cover", false): return false
	return year == 1 or not assignment(1).get("covered", false)


static func conditions(year: int) -> Dictionary:
	# Colleagues who took the last handover can cover part of the next one.
	var shared: bool = assignment(year - 1).get("pick") == 1
	if year == 2 and row(prefix(1) + "_close").get("chapter") == "mentor":
		shared = row(prefix(1) + "_close").pick == 1
	var independent: bool = row(prefix(year)).get("pick") == 0
	var grade := int(GameState.current_job.get("tier", 1))
	var gross := 450000 + 150000 * grade + (150000 if independent else 0)
	return {"pay": gross, "hp": 3 if independent and not shared else 2,
		"strain": (6 if independent else 5) - int(shared), "shared": shared, "covered": covered(year)}


static func pressure(week: int) -> Vector2i:
	if active_support(week): return Vector2i(1, 4)
	if CLOSE[1] <= week and week < CLOSE[1] + 4:
		var call := row(prefix(1) + "_close")
		if call.get("chapter") == "mentor" and call.pick == 0: return Vector2i(1, 2)
	for year in TAKE.size():
		if week < TAKE[year] or week >= CLOSE[year]: continue
		var job := assignment(year)
		if job.get("covered", false) and week in [TAKE[year], CLOSE[year] - 1]: return Vector2i.ZERO
		if job.get("pick") == 0: return Vector2i(job.hp, job.strain)
	return Vector2i.ZERO


static func label(key: String, pick: int) -> String:
	if key == "mentor" or key.ends_with("_signature"):
		return extra(key + ("_a" if pick == 0 else "_b"))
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
		if detail.covered: body += "\n" + extra("covered")
		body += "\n" + words("quote") % [LocaleManager.format_whole_won(detail.pay), detail.hp, detail.strain]
	elif week in CLOSE:
		var year := CLOSE.find(week)
		var task := assignment(year)
		var amount := LocaleManager.format_whole_won(task.pay) if task.pick == 0 else ""
		if task.pick == 0: body = closing(year, task) + "\n"
		match year:
			0:
				body += words("balance") % [amount, LocaleManager.format_whole_won(int(task.pay) / 2)] + "\n" + extra("cover")
			1:
				prose = "mentor"
				body += extra("mentor") % amount
			2:
				prose = str(task.job) + "_signature"
				body += extra(prose) + "\n" + (extra("fee") % amount if task.pick == 0 else extra("no_fee"))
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
			result += "\n" + (words("start") if week == TAKE[0] else extra("deadline")) % CLOSE[TAKE.find(week)]
			if entry.covered: result += "\n" + extra("covered")
		else:
			GameState.modify_stat("mental", 4)
			result = closing(TAKE.find(week), entry)
	elif week in CLOSE:
		var pay: int = assignment(CLOSE.find(week)).get("pay", 0)
		if week == CLOSE[2]:
			entry["gain"] = pay
			return result
		if week == CLOSE[1]:
			entry["gain"] = pay + (PREMIUM if a else 0)
			return extra("ring" if a else "taught")
		entry["gain"] = pay if a else pay / 2
		entry["cover"] = not a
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
