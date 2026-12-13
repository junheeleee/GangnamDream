extends RefCounted
## Paid responsibilities grow out of dated decisions. Keep the original job id
## and start date across promotions so payroll, Hanbit duty and saves agree.
const WORDS := preload("res://locale/career_life.json")
const BOOK := "career_decisions"
const SHOP_PRICE := 12000000
const WEDDING := "arc_daeun_wedding_prep"
const BUDGET := preload("res://systems/LivingBudget.gd")
const DATES := [54, 68, 83, 98, 113, 126, 142, 157, 174, 191, 204, 222, 234]
const BG := {"store": "convenience_night", "office": "office", "field": "warehouse_inventory_night",
	"rider": "convenience_night_steps", "found": "office_night", "money": "current_housing"}


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func book() -> Dictionary:
	return GameState.flags.get(BOOK, {})


static func answer(key: String) -> int:
	return int(book().get(key, {}).get("pick", -1))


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


static func _due(week: int, track: String) -> String:
	var f := GameState.flags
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
					if track == "store" and answer("store_keys") == 0 and GameState.money >= SHOP_PRICE + BUDGET.position().due + 200000:
						return "buy_shop"
					return track + "_offer"
				204: return "shop_books" if answer("buy_shop") == 0 else track + "_lead"
				222: return track + "_handover"
				234: return "shop_last" if answer("buy_shop") == 0 else track + "_last"
	return ""


static func _remaining_team() -> String:
	if answer("key") < 0: return "key"
	return "team" if answer("team") < 0 else ""


static func scene(week: int) -> Dictionary:
	if week != GameState.turn or week not in DATES or not GameState._full_story_run():
		return {}
	for entry in book().values():
		if entry.week == week: return {}
	var track := field()
	var key := _due(week, track)
	if key.is_empty() or book().has(key): return {}
	var where := "found" if founder() else track
	if key in ["table", "ledger", "reserve"]: where = "money"
	var prompt := line(key)
	if key == "buy_shop": prompt += "\n" + line("payback")
	if key == "invoice":
		prompt += "\n" + line("wage" if track.is_empty() else "dividend")
	if key == "renew":
		prompt += "\n" + line("renew_wage" if track.is_empty() else "renew_pay") % line("invoice_" + ("a" if answer("invoice") == 0 else "b"))
	var echo := ""
	match key:
		"store_letter", "office_letter":
			var door: Dictionary = preload("res://systems/YearOneFilm.gd").choice_receipt("arc_y1_current_route_open_door")
			if door.get("choice_index", -1) in [0, 1, 2]: echo = line("door" + str(door.choice_index))
		"office_return", "store_return":
			if answer(track + "_count") >= 0: echo = line("count" + str(answer(track + "_count")))
		"office_trust", "store_trust":
			if answer(track + "_junior") >= 0: echo = line("training" + str(answer(track + "_junior")))
		"rider_return":
			if answer("rain") >= 0: echo = line("rain" + str(answer("rain")))
		"field_return":
			if answer("dock") >= 0: echo = line("dock" + str(answer("dock")))
		"refund":
			if answer("invoice") >= 0: echo = line("scope" + str(answer("invoice")))
		"renew":
			if answer("hiring") >= 0: echo = line("team" + str(answer("hiring")))
		"team":
			if answer("key") >= 0: echo = line("access" + str(answer("key")))
		"office_handover", "store_handover", "field_handover", "rider_handover":
			var lead := "shop_books" if answer("buy_shop") == 0 else track + "_lead"
			if answer(lead) >= 0: echo = line("lead" + str(answer(lead)))
		"ledger", "reserve", "buy_shop", "table":
			echo = line("liquid") % LocaleManager.format_whole_won(roundi(GameState.money))
	if not echo.is_empty(): prompt = echo + "\n\n" + prompt
	return {"id": key, "text": prompt, "bg": BG[where], "choices": [line(key+"_a"), line(key+"_b")]}


static func commit(week: int, id: String, pick: int) -> String:
	if pick not in [0, 1] or id.is_empty() or scene(week).get("id") != id:
		return ""
	var records := book()
	records[id] = {"week": week, "pick": pick}
	GameState.flags[BOOK] = records
	var a := pick == 0
	var gain := 0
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
			var fee := 900000 if answer("invoice") == pick else 450000
			if GameState.current_job.get("work_title") == "builder":
				set_role("partner", fee)
			else: gain = fee
		"refund":
			if not a: gain = 100000
		"office_offer", "store_offer", "rider_offer":
			if a: set_role("mentor_" + field(), 150000)
		"field_offer":
			if not a: appoint("job_02", "courier", 1780000)
		"ledger", "table", "reserve":
			if a: GameState.modify_stat("mental", 3)
			else: GameState.modify_stat("investment_skill", 1)
		_:
			if not GameState.current_job.is_empty():
				GameState.work_performance = clampi(GameState.work_performance + (4 if a else 1), 0, 100)
			if not a: GameState.modify_stat("mental", 2)
	if gain > 0: GameState.add_settled_cash(gain)
	records[id]["gain"] = gain
	var selected := id + ("_a" if a else "_b")
	var result := "result_" + selected
	var outcome := line(result) if WORDS.data.has(result) else line(selected)
	if gain > 0: outcome += "  +" + LocaleManager.format_whole_won(gain)
	if not GameState.current_job.is_empty():
		outcome += "\n" + GameState.get_job_display_name() + "  ·  " + line("salary") % LocaleManager.format_whole_won(roundi(GameState.monthly_income))
	GameState.add_log(outcome, "job")
	GameState.stats_changed.emit()
	return outcome


static func wedding_label(event: Dictionary, index: int, original: String) -> String:
	if event.get("id") != WEDDING or index >= event.choices.size():
		return original
	var cost := -int(event.choices[index].get("effects", {}).get("money", 0))
	if cost <= 0: return original
	var left := floori(GameState.money) - cost
	return original + "  ·  " + line("left" if left >= 0 else "gap") % [BUDGET.won(cost), BUDGET.won(absi(left))]
