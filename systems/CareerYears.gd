extends RefCounted
## The first choice leaves evidence. A second request depends on that evidence,
## and only the person who stayed for the assignment can take pay or time off.
## The final decision belongs to both the lead and the person who handed over.
const CONSEQUENCES := preload("res://systems/AfterChoice.gd")
const CODA := preload("res://locale/career_afterword.json")
const PREMIUM := 180000
const TEXT := preload("res://locale/career_years.json")
const CLOCK := preload("res://systems/CareerTiming.gd")
const OPEN := CLOCK.OPEN
const TAKE := CLOCK.TAKE
const CLOSE := CLOCK.CLOSE
const RELIEF := [184, 208, 232]
const STORY := "career_decisions"
const SWITCH := 250000


static func words(key: String) -> String:
	return TEXT.data[key][LocaleManager.language]


# Keep the signature chapter intact for the job ending. A published signature
# remembers its own prompt, even when revisited in another language.
const THREADS := {"job_03": ["lane", "slot"], "job_01": ["till", "clock"]}


static func _thread(job: String) -> String:
	if not THREADS.has(job) or chapter(2) != job + "_3": return ""
	var opening := row(job + "_2")
	var done := row(job + "_2_close")
	if opening.get("chapter") != job + "_2" or done.get("chapter") != "mentor": return ""
	if done.get("week", 999) >= GameState.turn or assignment(1).get("pick") != 0: return ""
	return THREADS[job][int(opening.pick)]


static func extra(key: String) -> String:
	var job := key.left(6)
	return signed_text(key, row(job + "_3_close") if THREADS.has(job) else {})


# Active work looks at the current employment only. An ending has already
# paired the signed receipt with its original job, start date and deadline.
static func signed_text(key: String, close: Dictionary) -> String:
	var job := key.left(6)
	var follow := str(close.get("follow", ""))
	if follow != "" and follow in THREADS.get(job, []) and close.get("week", 999) <= GameState.turn \
			and close.get("job") == job and close.get("chapter") == job + "_signature":
		match key.trim_prefix(job):
			"_signature_a": return CONSEQUENCES.text(follow + "_a")
			"_signature_b": return CONSEQUENCES.text(follow + "_b")
			"_end0", "_end1", "_after0", "_after1":
				return CONSEQUENCES.text(follow + key.trim_prefix(job))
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
	var review: Dictionary = records().get(key + "_review", {})
	var followup := ""
	if review.get("week", 999) <= GameState.turn:
		followup = " · " + label(review.chapter, review.pick)
	var incident: Dictionary = records().get(key + "_incident", {})
	if incident.get("week", 999) <= GameState.turn:
		followup += " · " + label(incident.chapter, incident.pick)
	if paid.get("week", 999) <= GameState.turn and paid.get("chapter", "") != key + "_close" and paid.has("chapter"):
		return " · ".join([label(task.chapter, task.pick), recorded_label(paid, paid.chapter, paid.pick)]) + followup
	if int(task.pick) == 1: return words("passed") % words(stem + "_pass") + followup
	if paid.is_empty() or paid.week > GameState.turn: return words(stem + follow) + followup
	return words("remember" + str(int(paid.pick))) % words(stem + follow) + followup


static func active_support(week: int) -> bool:
	var job: Dictionary = GameState.current_job
	if job.get("work_title") != "partner" or GameState.flags.get("startup_exit", false): return false
	var renewal := row("renew")
	for date in RELIEF:
		if date <= week and row("relief_" + str(date)).get("pick") == 0: return false
	return renewal.get("support_cost") == 100000 and renewal.get("week", 999) <= week


static func schedule(year: int) -> Dictionary:
	return CLOCK.plan(row(prefix(year)), year)


static func first_week(year: int) -> int:
	return CLOCK.opening(GameState.current_job.id, year, assignment(year - 1).get("pick") == 1)


static func _already_open(year: int) -> bool:
	var book := records()
	for key in book:
		if key == str(book[key].get("job", "")) + "_" + str(year + 1) or key.ends_with("_case" + str(year + 1)):
			return true
	return false


static func due(week: int) -> String:
	if week in RELIEF and active_support(week): return "relief_" + str(week)
	if week < 97 or week > 226: return ""
	var year := floori(float(week - 97) / 48)
	var base := prefix(year)
	if base.is_empty(): return ""
	var first := row(base)
	if first.is_empty():
		if week in [first_week(year), OPEN[year]] and not _already_open(year): return base
		return ""
	var plan := schedule(year)
	if plan.is_empty(): return ""
	if week == plan.start: return base + "_take" + str(int(first.pick))
	var task := assignment(year)
	if task.is_empty(): return ""
	if week == plan.review and not CLOCK.review_kind(plan, year, task).is_empty():
		return base + "_review"
	if week == CLOCK.incident_week(plan, task, row(base + "_review")):
		return base + "_incident"
	if week == plan.finish and (task.pick == 0 or year == 2): return base + "_close"
	return ""


static func assignment(year: int) -> Dictionary:
	if year < 0: return {}
	var base := prefix(year)
	if base.is_empty() or row(base).is_empty(): return {}
	var task := row(base + "_take" + str(int(row(base).pick)))
	if task.is_empty() or schedule(year).get("start") != task.week: return {}
	return task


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


const NIGHT_DUTY := [Vector2i(1, 4), Vector2i(1, 3), Vector2i(1, 3), Vector2i.ZERO]


static func pressure(week: int) -> Vector2i:
	if active_support(week):
		# Three weeks on, one off. Keep the payroll contract active over rest.
		var slot := (week - int(row("renew").week)) % 4
		return NIGHT_DUTY[slot]
	if week < 97 or week > 226: return Vector2i.ZERO
	var y := floori(float(week - 97) / 48)
	var task := assignment(y)
	if task.is_empty(): return Vector2i.ZERO
	var plan := schedule(y)
	if y == 1 and week >= plan.finish and week < plan.finish + 4:
		var call := row(prefix(1) + "_close")
		if call.get("chapter") == "mentor" and call.week == plan.finish and call.pick == 0:
			return Vector2i(1, 2)
	var review := row(prefix(y) + "_review")
	var load := CLOCK.effort(plan, task, review, week, y)
	if week == CLOCK.incident_week(plan, task, review):
		var follow := row(prefix(y) + "_incident")
		if follow.get("week") == week and follow.get("pick") == 0:
			var rule: Array = CLOCK.INCIDENT[task.job]
			load += Vector2i(rule[2], rule[3])
	return load


# History belongs to the signed assignment, even after leaving or rejoining.
# The live prompt still uses the current employment through label().
static func recorded_label(entry: Dictionary, chapter: String, pick: int) -> String:
	if chapter.ends_with("_signature"):
		return signed_text(chapter + ("_a" if pick == 0 else "_b"), entry)
	return label(chapter, pick)


static func label(key: String, pick: int) -> String:
	if CLOCK.TEXT.data.has(key + "_a"): return CLOCK.review_label(key, pick)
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
	var follow := ""
	var story := ""
	var cards := []
	var year := floori(float(week - 97) / 48)
	var plan := schedule(year) if not key.begins_with("relief_") else {}
	if key.ends_with("_incident"):
		return CLOCK.incident_scene(key, plan.job, bg, words("body") % [GameState.health, GameState.mental])
	if key.ends_with("_review"):
		var kind := CLOCK.review_kind(plan, year, assignment(year))
		return CLOCK.question(key, GameState.current_job.id, kind, bg, words("body") % [GameState.health, GameState.mental], plan)
	if not key.begins_with("relief_") and key == prefix(year):
		prose = chapter(year)
		story = words(prose)
		cards = CLOCK.first_terms()
		body = story + "\n" + terms
	elif key.contains("_take"):
		var detail := conditions(year)
		prose = chapter(year) + "_take" + str(int(row(prefix(year)).pick))
		body = words(chapter(year) + "_reply" + str(int(row(prefix(year)).pick)))
		if detail.shared: body += "\n" + words("shared")
		if detail.covered: body += "\n" + extra("covered")
		story = body
		if plan.fresh: story += "\n" + CLOCK.text("pattern" + str(plan.pattern)) + " · " + CLOCK.card("end") % plan.finish
		var take := {"when": CLOCK.card("shift"), "hp": -detail.hp, "mind": -detail.strain,
			"note": CLOCK.card("bonus"), "won": detail.pay}
		if not plan.fresh or plan.relay or year != 2:
			cards = [take, CLOCK.delegate_terms(plan, year)]
		var fee := LocaleManager.format_whole_won(detail.pay)
		if plan.fresh:
			body += "\n" + CLOCK.text("pattern" + str(plan.pattern)) + " · " + CLOCK.text("quote") % [plan.finish, fee, detail.hp, detail.strain]
			body += "\n" + (CLOCK.preview(plan) if plan.relay else CLOCK.text("delegate" if year == 2 else "pass"))
		else:
			body += "\n" + words("quote") % [fee, detail.hp, detail.strain]
	elif key.ends_with("_close"):
		var task := assignment(year)
		var amount := LocaleManager.format_whole_won(task.pay) if task.pick == 0 else ""
		if task.pick == 0: body = closing(year, task) + "\n"
		var review := row(prefix(year) + "_review")
		if not review.is_empty() and task.pick == 1:
			body = closing(year, task) + "\n"
			if plan.relay:
				var incident := row(prefix(year) + "_incident")
				if not incident.is_empty():
					body = CLOCK.text(incident.chapter + str(int(incident.pick))) + "\n"

		match year:
			0:
				story = body + extra("cover")
				cards = [{"when": CLOCK.card("as_is"), "note": CLOCK.card("payday"), "won": task.pay},
					{"when": CLOCK.card("off"), "hp": 10, "mind": 12, "note": CLOCK.card("payday"), "won": int(task.pay) / 2}]
				body += words("balance") % [amount, LocaleManager.format_whole_won(int(task.pay) / 2)] + "\n" + extra("cover")
			1:
				prose = "mentor"
				# Keep the night duty decision on screen with both cards.
				story = (body.strip_edges() + " " + extra("mentor_call")).strip_edges()
				story += "\n" + extra("fee") % amount
				cards = [{"when": CLOCK.card("mentor"), "hp": -1, "mind": -2, "note": CLOCK.card("reward"), "won": PREMIUM},
					{"when": CLOCK.card("no_call"), "note": CLOCK.card("train")}]
				body += extra("mentor") % amount
			2:
				prose = str(task.job) + "_signature"
				follow = _thread(str(task.job))
				if follow == "":
					body += extra(prose) + "\n"
				else:
					if body != "": body += "\n"
					# A blank line would leave only the fee above the choices.
					body += CONSEQUENCES.text(follow) + "\n"
				if task.pick == 0: body += extra("fee") % amount
				elif plan.relay: body += CLOCK.text("relay_pay") % LocaleManager.format_whole_won(task.get("pay", 0))
				else: body += CLOCK.text("paid_back") if task.get("pay", 0) > 0 else extra("no_fee")
	else:
		story = words(key)
		cards = [{"when": CLOCK.card("hand"), "note": CLOCK.card("month"), "won": -SWITCH},
			{"when": CLOCK.card("rest"), "night": NIGHT_DUTY, "note": CLOCK.card("rotation")}]
		body = words(key) + "\n" + words("switch")
		bg = "office_night"
	if cards.is_empty(): story = body
	body += "\n" + words("body") % [GameState.health, GameState.mental]
	var options := [label(prose, 0), label(prose, 1)]
	if follow != "":
		options = [CONSEQUENCES.text(follow + "_a"), CONSEQUENCES.text(follow + "_b")]
	return {"id": key, "bg": bg, "story": story, "terms": cards, "text": body, "choices": options, "chapter": prose}


static func resolve(week: int, pick: int, entry: Dictionary) -> String:
	var a := pick == 0
	var result := label(entry.chapter, pick)
	var year := floori(float(week - 97) / 48)
	var plan := schedule(year) if not entry.chapter.begins_with("relief_") else {}
	if entry.chapter.ends_with("_incident"):
		var task := assignment(year)
		if a: task.pay += CLOCK.INCIDENT[entry.job][4]
		return result + "\n" + CLOCK.text("relay_pay") % LocaleManager.format_whole_won(task.pay)
	if entry.chapter.ends_with("_work") or entry.chapter.ends_with("_back") or entry.chapter.ends_with("_relay"):
		var task := assignment(year)
		var kind := CLOCK.review_kind(plan, year, task)
		if plan.relay and task.pick == 1:
			task["pay"] = CLOCK.HANDOVER[entry.job][pick + 1][3]
			return result + "\n" + CLOCK.terms(plan, pick)
		var change := CLOCK.adjustment(kind, pick)
		if task.pick == 0: task.pay += change
		else: task["pay"] = change
		entry["result"] = kind + str(pick)
		return result + "\n" + CLOCK.text(entry.result)
	if TEXT.data.has(entry.chapter + "_reply0"):
		entry["calendar"] = 2 if year == 2 else 1
		if a: entry["gain"] = 180000
		GameState.modify_stat("mental", -3 if a else 3)
		if not a: GameState.modify_stat("intelligence", 2)
	elif entry.chapter.contains("_take"):
		if a:
			entry.merge(conditions(year))
			result += "\n" + (words("start") if year == 0 else extra("deadline")) % plan.finish
			if entry.covered: result += "\n" + extra("covered")
		else:
			if plan.relay: return result + "\n" + CLOCK.preview(plan)
			if plan.fresh and year == 2:
				var dates := PackedStringArray()
				for i in range(plan.mid - 2, plan.mid + 3):
					dates.append(str(plan.shifts[i]))
				return result + "\n" + CLOCK.text("due") % ["·".join(dates), plan.review, plan.finish]
			GameState.modify_stat("mental", 4)
			result = closing(year, entry)
	elif week == plan.get("finish"):
		var pay: int = assignment(year).get("pay", 0)
		if year == 2:
			entry["gain"] = pay
			var follow := _thread(entry.job)
			if follow != "":
				entry["follow"] = follow
				return CONSEQUENCES.text(follow + "_" + str(pick))
			return result
		if year == 1:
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
