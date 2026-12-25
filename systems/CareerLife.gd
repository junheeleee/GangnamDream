extends RefCounted
## Paid responsibilities grow out of dated decisions. Keep the original job id
## and start date across promotions so payroll, Hanbit duty and saves agree.
const YEARS := preload("res://systems/CareerYears.gd")
const WORDS := preload("res://locale/career_life.json")
const BOOK := "career_decisions"
const SHOP_PRICE := 12000000
const WEDDING := "arc_daeun_wedding_prep"
const BUDGET := preload("res://systems/LivingBudget.gd")
const DATES := [60, 118, 164, 211, 54, 68, 83, 98, 113, 126, 142, 157, 174, 191, 204, 222, 234]
const BG := {"store": "convenience_night", "office": "office", "field": "warehouse_inventory_night",
	"rider": "convenience_night_steps", "found": "office_night", "money": "current_housing"}


const START_PERCENT := [100, 100, 85, 75, 65]


static func starting_salary(job: Dictionary) -> int:
	return roundi(float(job.get("base_salary", 0)) * START_PERCENT[int(job.get("tier", 1))] / 100.0)


static func start_contract(job: Dictionary) -> int:
	var wage := starting_salary(job)
	var balance := int(job.get("base_salary", 0)) - wage
	if balance > 0:
		job["review_balance"] = balance
		job["review_months"] = 0
		GameState.add_log(line("review") % BUDGET.won(balance), "job")
	job["effective_salary"] = wage
	return wage


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func book() -> Dictionary:
	return GameState.flags.get(BOOK, {})


# Historical receipts survive a job change. Only decisions in this posting
# can earn a bonus or supply the previous shift for a live prompt. Receipts
# before job_started_turn was recorded still carry the job and decision week.
static func _work_pick(key: String) -> int:
	var note: Dictionary = book().get(key, {})
	if note.get("job") != GameState.current_job.get("id", ""): return -1
	var hired := int(GameState.flags.get("job_started_turn", 0))
	var week := int(note.get("week", 0))
	if week < maxi(1, hired) or week > GameState.turn or note.get("started", hired) != hired: return -1
	return int(note.get("pick", -1))


static func answer(key: String) -> int:
	if key in ["store_case1", "store_case2", "office_case2"]:
		var slot := ("job_01_" if key.begins_with("store") else "job_03_") + key.right(1)
		if not book().has(slot): return _work_pick(key)
		# A late hire's first assignment can occupy the second calendar slot.
		if book()[slot].get("chapter", slot) != slot: return -1
		return _work_pick(slot)
	return int(book().get(key, {}).get("pick", -1))


static func owns_shop() -> bool:
	return field() == "store" and _work_pick("buy_shop") == 0


static func role(job: Dictionary) -> String:
	if job.has("career_contract_start"):
		return line("director")
	var name_key: String = job.get("work_title", "")
	return line(name_key) if not name_key.is_empty() and WORDS.data.has(name_key) else ""


static func field() -> String:
	match GameState.current_job.get("id", ""):
		"job_01": return "store"
		"job_02": return "rider"
		"job_03": return "office" if BUDGET.on_staff() else ""
		"": return "field"
	return ""


static func appoint(id: String, title: String, wage: int) -> void:
	# No catalogue salary or signing bonus for an unpaid options contract.
	var job: Dictionary = DataRegistry.get_job(id).duplicate(true)
	job["base_salary"] = wage
	job["effective_salary"] = wage
	job["work_title"] = title
	job["max_promotions"] = 0
	job["promotion_count"] = 0
	job["stat_gains"] = {}
	job["stress_per_month"] = 5
	GameState.current_job = job
	GameState.flags["job_started_turn"] = GameState.turn
	GameState.flags["has_job"] = true
	GameState.flags.erase("just_quit_job")
	GameState.job_tenure = 0
	GameState.work_performance = 50
	GameState.monthly_income += wage


static func set_role(title: String, raise_by := 0) -> void:
	var job: Dictionary = GameState.current_job
	if job.is_empty():
		return
	job["work_title"] = title
	var old := float(job.get("effective_salary", job.get("base_salary", 0)))
	job["effective_salary"] = old + raise_by
	GameState.monthly_income += raise_by


static func after_promotion(rank: int) -> void:
	if not GameState._full_story_run():
		return
	var track := field()
	if GameState.current_job.get("work_title", "") in ["keyholder", "planner", "mentor_office", "mentor_store"]:
		return
	if track in ["office", "store"] and not GameState.current_job.has("career_contract_start"):
		set_role(track + str(clampi(rank, 1, 3)))


static func founder() -> bool:
	return GameState.flags.get("startup_founded", false) or GameState.current_job.get("work_title", "") in ["options", "builder", "partner"]


const PROJECT_WEEKS := [60, 118, 164, 211]
const RETURNS := ["arc_year2_scene", "arc_year3_scene", "arc_year4_scene", "arc_year5_scene"]


static func project(week: int, track: String) -> String:
	if founder(): return "support" if not GameState.flags.get("startup_exit", false) and week == 164 and answer("invoice") == 1 and answer("hiring") >= 0 else ""
	if week in YEARS.OPEN and not YEARS.prefix(YEARS.OPEN.find(week)).is_empty(): return ""
	if track in ["store", "office", "rider", "field"]: return track + "_case" + str(PROJECT_WEEKS.find(week))
	if not GameState.current_job.is_empty(): return "case" + str(PROJECT_WEEKS.find(week))
	return ""


static func context(key: String, track: String) -> String:
	var subject: String = GameState.current_job.get("id", "")
	if key.begins_with("case") and WORDS.data.has(subject):
		return line(subject) + "\n"
	if key == "support": return line("team" + str(answer("hiring"))) + "\n"
	if GameState.turn in PROJECT_WEEKS:
		var previous := PROJECT_WEEKS.find(GameState.turn) - 1
		if previous >= 0:
			var old := project(PROJECT_WEEKS[previous], track)
			var pick := _work_pick(old)
			if pick >= 0:
				return "「" + line(old + ("_a" if pick == 0 else "_b")) + "」\n"
	return ""


static func year_memory(event_id: String, text: String) -> String:
	var i := RETURNS.find(event_id)
	if i < 0 or not GameState._full_story_run(): return text
	for id in book():
		var row: Dictionary = book()[id]
		if int(row.week) > GameState.turn: continue
		if YEARS.TEXT.data.has(id):
			if i > 0 and id == str(row.job) + "_" + str(i) and YEARS.CLOCK.valid_start(row, i - 1):
				return text + "\n" + YEARS.memory(id)
			continue
		if int(row.week) != PROJECT_WEEKS[i]: continue
		var key := str(id) + "_echo" + str(int(row.pick))
		if WORDS.data.has(key): return text + "\n" + line(key)
	return text


static func _due(week: int, track: String) -> String:
	var f := GameState.flags
	if week in PROJECT_WEEKS: return project(week, track)
	match week:
		54:
			if track in ["office", "store"]:
				return track + "_letter"
			if track == "field": return "dock"
		68:
			if track == "field" and BUDGET.practice("delivery").clean >= 3: return "route"
			if track == "field": return "scan"
			if track in ["office", "store"]: return track + "_count"
		83:
			if track == "rider": return "rain"
			if track == "field": return "scan" if answer("scan") < 0 else "dock_help"
			if track in ["office", "store"]: return track + "_junior"
		98:
			if track == "office": return "office_transfer"
			if track == "store": return "store_keys"
			if track == "rider": return "rider_dispatch"
			if track == "field": return "dock_help" if answer("dock_help") < 0 else "dispatch"
		113, 126, 142, 157, 174, 191, 204, 222, 234:
			if founder() and not f.get("startup_exit", false):
				if week == 113: return "prototype"
				if not f.get("startup_growing", false): return ""
				for step in ["invoice", "refund", "hiring", "renew", "ownership", "key", "team"]:
					if answer(step) < 0:
						if step == "ownership" and not f.get("startup_founded", false): return "options_review" if answer("options_review") < 0 else _remaining_team()
						return step
				return ""
			if track.is_empty(): return ""
			match week:
				113: return track + "_return"
				126: return track + "_cost"
				142: return "ledger" if not GameState.portfolio.is_empty() else "reserve"
				157: return track + "_trust"
				174: return "table" if preload("res://systems/GambleSettlement.gd").is_gamble_run(f) else track + "_turn"
				191:
					if track == "store" and _work_pick("store_keys") == 0 and GameState.money >= SHOP_PRICE + BUDGET.position().due + 200000:
						return "buy_shop"
					return track + "_offer"
				204: return "shop_books" if owns_shop() else track + "_lead"
				222: return track + "_handover"
				234: return "shop_last" if owns_shop() else track + "_last"
	return ""


static func _remaining_team() -> String:
	if answer("key") < 0: return "key"
	return "team" if answer("team") < 0 else ""


static func _annual(key: String) -> bool:
	return YEARS.TEXT.data.has(key) or (key.begins_with("job_") and (
		key.ends_with("_close") or key.ends_with("_review") or key.ends_with("_incident")))


static func scene(week: int) -> Dictionary:
	if week != GameState.turn or not GameState._full_story_run():
		return {}
	for entry in book().values():
		if entry.week == week: return {}
	var track := field()
	var key := YEARS.due(week) if (not founder() or week in YEARS.RELIEF) else ""
	if key.is_empty():
		if week not in DATES: return {}
		key = _due(week, track)
	if key.is_empty() or book().has(key): return {}
	var where := "found" if founder() else ("office" if track.is_empty() else track)
	if key in ["table", "ledger", "reserve"]: where = "money"
	if _annual(key):
		return YEARS.scene(week, key, line("work_terms"), BG[where])
	var prompt := context(key, track) + line(key)
	if key == "shop_books" and _breakfast(): prompt += "\n" + line("breakfast")
	if key == "office_offer" and answer("office_case2") == 1: prompt += "\n" + line("route_credit")
	if key == "buy_shop": prompt += "\n" + line("payback")
	if key == "support":
		prompt += "\n" + YEARS.CLOCK.card("estimate")
	if key == "invoice":
		prompt += "\n" + line("wage" if GameState.current_job.get("work_title") == "options" else "dividend")
	if key in ["invoice", "ownership"] and GameState.flags.get("startup_founded", false) and (key == "invoice" or (answer("invoice") == 1 and answer("renew") == 1)):
		var review := preload("res://systems/LifeDecisions.gd")
		prompt += "\n" + review.line("guide") % review.won(review.FEE)
	if key == "renew":
		prompt += "\n" + line("renew_wage" if _on_product_payroll() else "renew_pay") % line("invoice_" + ("a" if answer("invoice") == 0 else "b"))
	if key == "renew" and answer("support") >= 0:
		prompt += "\n" + line("quote" + str(answer("support")) + ("_salary" if _on_product_payroll() else "_share"))
	if key == "support" and answer("refund") >= 0:
		prompt = line("referral" + str(answer("refund"))) + "\n" + prompt
	var echo := ""
	match key:
		"store_letter", "office_letter":
			var door: Dictionary = preload("res://systems/YearOneFilm.gd").choice_receipt("arc_y1_current_route_open_door")
			if door.get("choice_index", -1) in [0, 1, 2]: echo = line("door" + str(door.choice_index))
		"office_return", "store_return":
			var prior := _work_pick(track + "_count")
			if prior >= 0: echo = line("count" + str(prior))
		"office_trust", "store_trust":
			var prior := _work_pick(track + "_junior")
			if prior >= 0: echo = line("training" + str(prior))
		"rider_return":
			var prior := _work_pick("rain")
			if prior >= 0: echo = line("rain" + str(prior))
		"field_return":
			if answer("dock") >= 0: echo = line("dock" + str(answer("dock")))
		"refund":
			if answer("invoice") >= 0: echo = line("scope" + str(answer("invoice")))
		"renew":
			if answer("hiring") >= 0: echo = line("team" + str(answer("hiring")))
		"team":
			if answer("key") >= 0: echo = line("access" + str(answer("key")))
		"office_handover", "store_handover", "field_handover", "rider_handover":
			var lead := "shop_books" if owns_shop() else track + "_lead"
			var prior := _work_pick(lead)
			if prior >= 0: echo = line("lead" + str(prior))
		"ledger", "reserve", "buy_shop", "table":
			echo = line("liquid") % BUDGET.won(roundi(GameState.money))
	var story := prompt
	var cards := []
	if key == "support" or key == "renew":
		cards = _shop_terms(key)
		if key == "support" and _on_product_payroll():
			story += "\n" + YEARS.CLOCK.card("cycle")
			prompt += "\n" + YEARS.words("oncall")
		if key == "renew":
			story = line(key) + "\n" + YEARS.CLOCK.card("first") % line("invoice_" + ("a" if answer("invoice") == 0 else "b"))
			if _on_product_payroll() and answer("support") == 1: story += "\n" + YEARS.CLOCK.card("cycle")
	elif week in PROJECT_WEEKS:
		prompt += "\n" + line("work_terms")
		cards = YEARS.CLOCK.first_terms()
	if not echo.is_empty() and key not in ["ledger", "reserve", "buy_shop", "table"]:
		story = echo + "\n\n" + story
	if not echo.is_empty(): prompt = echo + "\n\n" + prompt
	return {"id": key, "story": story, "terms": cards, "text": prompt, "bg": BG[where], "choices": [line(key+"_a"), line(key+"_b")]}


static func _breakfast() -> bool:
	return owns_shop() and answer("store_case1") >= 0 and answer("store_case2") >= 0


static func _support_cost(pick: int) -> int:
	return 350000 if pick == 0 else 100000


static func _renewal_fee(pick: int) -> int:
	var amount := 900000 if answer("invoice") == pick else 450000
	if pick == 1 and answer("invoice") == 1 and answer("support") >= 0:
		amount += 950000 - _support_cost(answer("support"))
	return amount


static func _shop_terms(key: String) -> Array:
	var result := []
	for pick in [0, 1]:
		var item := {"note": YEARS.CLOCK.card("net_month" if _on_product_payroll() else "net_once")}
		var duty: int = pick if key == "support" else (answer("support") if pick == 1 and answer("invoice") == 1 else -1)
		item["won"] = 950000 - _support_cost(pick) if key == "support" else _renewal_fee(pick)
		if duty == 1:
			item["when"] = YEARS.CLOCK.card("start")
			item["mind"] = -5
			if _on_product_payroll(): item["night"] = YEARS.NIGHT_DUTY
		else:
			item["when"] = YEARS.CLOCK.card("external" if duty == 0 else "no_call")
		result.append(item)
	return result


static func _on_product_payroll() -> bool:
	return GameState.current_job.get("work_title") == "builder"


# The weekly work receipts in the full story replaced the old action panel.
# Only credit an extra assignment the player accepted. The actual offer
# still needs twelve months of paid work and its own specialization choice.
static func _career_commitment(id: String, pick: int) -> bool:
	if founder() or not GameState.tendency_realized.is_empty(): return false
	var accepted := pick == 0 and (id in ["office_case0", "case0", "office_junior", "office_offer"]
		or (id.begins_with("job_") and id.contains("_take")))
	if not accepted and not (id == "office_transfer" and pick == 1): return false
	var rule := DataRegistry.find_story_rule("arc_spec_career")
	for clause in rule.get("logic", {}).get("prerequisites", {}).get("all", []):
		if clause.get("path") == "player.job.id" and clause.get("op") == "in":
			return GameState.current_job.get("id", "") in clause.value
	return false


static func commit(week: int, id: String, pick: int) -> String:
	var day := scene(week)
	if pick not in [0, 1] or id.is_empty() or day.get("id") != id:
		return ""
	var records := book()
	records[id] = {"started": GameState.flags.get("job_started_turn", 0), "week": week, "pick": pick, "job": GameState.current_job.get("id", "")}
	GameState.flags[BOOK] = records
	var a := pick == 0
	var gain := 0
	var personal := ""
	match id:
		"route":
			if not a: appoint("job_02", "courier", 1780000)
		"store_keys":
			if a: set_role("keyholder", 120000)
		"buy_shop":
			if a:
				GameState.add_settled_cash(-SHOP_PRICE)
				GameState.current_job["max_promotions"] = 0
				set_role("owner", 600000)
		"shop_books":
			if a and _breakfast():
				set_role("owner", 550000)
				GameState.modify_stat("mental", -5)
			elif not a: GameState.modify_stat("mental", 3)
		"office_transfer":
			if not a: set_role("planner", 120000)
		"rider_dispatch":
			if a: set_role("courier_lead", 150000)
		"invoice":
			if GameState.current_job.get("work_title") == "options":
				set_role("builder", 900000 if a else 600000)
			else:
				gain = 240000 if a else 120000
		"renew":
			var fee := _renewal_fee(pick)
			if not a and answer("invoice") == 1 and answer("support") >= 0:
				var support_cost := _support_cost(answer("support"))
				records[id]["client_fee"] = 950000
				records[id]["support_cost"] = support_cost
				if answer("support") == 1: GameState.modify_stat("mental", -5)
			if _on_product_payroll():
				set_role("partner", fee)
			else: gain = fee
		"support":
			pass # Quote only. Second client pays on renewal, never before.
		"refund":
			if not a: gain = 100000
		"office_offer", "store_offer", "rider_offer":
			if a: set_role("mentor_" + field(), 150000)
			elif id == "office_offer" and answer("office_case2") == 1: gain = 900000
		"field_offer":
			if not a: appoint("job_02", "courier", 1780000)
		"ledger", "table", "reserve":
			if a: GameState.modify_stat("mental", 3)
			else: GameState.modify_stat("investment_skill", 1)
		_ when _annual(id):
			records[id]["chapter"] = day.chapter
			personal = YEARS.resolve(week, pick, records[id])
			gain = records[id].get("gain", 0)
			GameState.work_performance = clampi(GameState.work_performance + (4 if a else 1), 0, 100)
		_:
			if week in PROJECT_WEEKS:
				if a:
					gain = 180000
					GameState.modify_stat("mental", -3)
				else:
					GameState.modify_stat("mental", 3)
					GameState.modify_stat("intelligence", 2)
			if not GameState.current_job.is_empty():
				GameState.work_performance = clampi(GameState.work_performance + (4 if a else 1), 0, 100)
			if not a and week not in PROJECT_WEEKS: GameState.modify_stat("mental", 2)
	if gain > 0: GameState.add_settled_cash(gain)
	records[id]["gain"] = gain
	if _career_commitment(id, pick):
		records[id]["career_points"] = GameState.TENDENCY_DELIBERATE_ACTION_WEIGHT
		GameState.add_deliberate_tendency("career")
	var selected := id + ("_a" if a else "_b")
	var result := "result_" + selected
	var outcome := personal if not personal.is_empty() else (line(result) if WORDS.data.has(result) else line(selected))
	if id == "shop_books" and a and _breakfast(): outcome = line("breakfast_result")
	if id == "renew" and records[id].has("client_fee"):
		outcome += "\n" + line("second") % BUDGET.won(int(records[id].support_cost))
	if gain > 0: outcome += "  +" + BUDGET.won(gain)
	if not GameState.current_job.is_empty():
		outcome += "\n" + GameState.get_job_display_name() + "  ·  " + line("salary") % BUDGET.won(roundi(GameState.monthly_income))
	GameState.add_log(outcome, "job")
	GameState.stats_changed.emit()
	return outcome


static func label(key: String, pick: int) -> String:
	if _annual(key):
		var entry: Dictionary = book().get(key, {})
		return YEARS.recorded_label(entry, entry.get("chapter", key), pick)
	return line(key + ("_a" if pick == 0 else "_b"))


static func wedding_terms(event: Dictionary, index: int) -> Dictionary:
	if event.get("id") != WEDDING or index >= event.choices.size(): return {}
	var cost: int = -int(event.choices[index].get("effects", {}).get("money", 0))
	return {"cost": cost, "left": floori(GameState.money) - cost} if cost > 0 else {}


static func wedding_label(event: Dictionary, index: int, original: String) -> String:
	var quote := wedding_terms(event, index)
	if quote.is_empty(): return original
	var cost: int = quote.cost
	var left: int = quote.left
	return original + "  ·  " + line("left" if left >= 0 else "gap") % [BUDGET.won(cost), BUDGET.won(absi(left))]
