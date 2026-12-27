extends RefCounted
## Short, dated scenes between the day's story and the first shift.
## No scheduled income, menu selection or route label counts as a completed job.
const VISITS := preload("res://systems/StoryVisits.gd")
const TEXT := preload("res://locale/life_paths.json")
const PRINTS := preload("res://systems/LifePrints.gd")
const BOOK := "life_path_receipts"
const CREW := preload("res://systems/DispatchCrew.gd")
const SALE := preload("res://systems/FounderContract.gd")
const TRADES := ["store", "delivery", "cover"]
const PLACES := {"store":"convenience_night", "delivery":"convenience_night_steps",
	"cover":"warehouse_inventory_night", "crew":"warehouse_inventory_night",
	"office":"office", "pro":"office_night", "found":"office_night",
	"equity":"office_night", "transfer":"office_night", "free":"gukbap_restaurant_night"}
const CERTIFIED := ["job_06","job_07","job_09","job_10","job_12","job_14"]
const FEE := {"store":12000000, "delivery":8000000, "cover":10000000}
const EXPANSION_DEPOSIT := 2000000
const FIT_OUT := 120000
const FIFTH_WEEKS := 96
const FIFTH_YEARS := 3
const RESERVED_WEEKS := [47,48,91,95,96,139,143,144,187,188,189,191,192,207,219,227,235]
const MOVE_MEMORIES := {"oneroom":"movedStudio", "villa":"movedVilla", "apartment":"movedApartment"}
const CAREER := preload("res://systems/CareerYears.gd")
const OPEN := {"office":76,"pro":79,"free":70,"trade":92,"bet":102,"family":61,
	"daeun":125,"jiyeon":128,"found":152,"crew":115}
const RETURN := {"office":173,"pro":176,"free":185,"trade":206,"bet":209,"family":182,
	"daeun":212,"jiyeon":217,"found":221,"crew":226}


const SETTLEMENT := preload("res://systems/GambleSettlement.gd")
const TRACK_LINES := ["betStart", "betEnd", "betEndA", "betEnd0", "betEnd0After"]


static func line(key: String) -> String:
	if key in TRACK_LINES:
		# A table visited after publication cannot change what was sent.
		var published: Dictionary = book().get("bet2", {})
		var track := bool(published.get("race_only", false)) if not published.is_empty() else SETTLEMENT.race_only(GameState.flags)
		if track:
			key = "race" + key.trim_prefix("bet")
	var text: String = TEXT.data[key][LocaleManager.language]
	# A name can contain a percent sign. Substitute the rent destination first.
	if key == "move": return text
	return LocaleManager.saved_story_line(text)


static func book() -> Dictionary:
	return GameState.flags.get(BOOK, {})


static func pick(key: String) -> int:
	return int(book().get(key, {}).get("pick", -1))


static func trade() -> String:
	return book().get("trial", {}).get("road", "")


static func working() -> bool:
	return pick("open") >= 0 and pick("exit") != 1 and not book().has("closed") and GameState.current_job.is_empty()


static func margin(kind: String, level: int) -> int:
	if level < 1 or not working(): return 0
	var road := trade()
	if not (kind == road or (road == "cover" and kind in ["regular","base"]) or (road == "store" and kind == "day")): return 0
	var share := 16000 if pick("open") == 0 else 7000
	if pick("staff") == 0: share += 6000
	elif pick("staff") == 1: share += 10000
	if pick("exit") == 0 and int(book().exit.cost) > 0: share += 12000
	return share


static func _proof() -> Dictionary:
	var stats := {"store":0,"delivery":0,"cover":0,"quiet":0,"worked":0}
	var f := GameState.flags
	for key in f.get("living_weeks", {}):
		var week: Dictionary = f.living_weeks[key]
		if not week.get("settled",false) or int(key) >= GameState.turn: continue
		stats.worked += int(week.get("worked",0))
		if int(week.get("worked",0)) <= 3 and not week.get("short",false): stats.quiet += 1
		for row in f.get("dispatch_cover",{}).get(key,[]):
			if int(row.get("returns",1)) > 0: continue
			var kind: String = row.get("kind","")
			if kind == "day": kind = "store"
			if kind in TRADES: stats[kind] += 1
	return stats


static func _active(road: String) -> bool:
	var f := GameState.flags
	var job: String = GameState.current_job.get("id","")
	var founder: bool = job == "job_11" or f.get("startup_founded",false)
	match road:
		"trade","bet":
			var months := {}
			for row in f.get("life_settlements",{}).values():
				if row.kind == road and int(row.net) != 0: months[int((int(row.week)-1)/4)] = true
			if road == "trade":
				for date in f.get("free_trade_cash_legs",{}):
					var leg: Dictionary = f.free_trade_cash_legs[date]
					if leg.get("purchase",0) != 0 or leg.get("sale",0) != 0: months[int((int(date)-1)/4)] = true
			return months.size() >= 2
		"daeun","jiyeon": return VISITS.local_partner(GameState.turn) == road
		"family": return f.get("notebook_motive_family", false) and VISITS.channel("father",GameState.turn)!=""
		"free": return job in ["","job_01","job_02"] and _proof().quiet >= 28
		"found": return founder and not f.get("startup_exit",false)
		"office": return job != "" and job not in ["job_01","job_02"] and job not in CERTIFIED and not founder
		"pro": return job in CERTIFIED
		"crew": return int(CREW.state().get("runs",0)) >= 32
	return false


static func _offer(id: String, road: String, page: String, cost := 0, alt := 0) -> Dictionary:
	var choices := [line(page+"A"),line(page+"B")]
	var show_cost := cost != 0 and road != "move"
	var separator := "\n" if show_cost and alt != 0 else "  "
	if show_cost: choices[0] += separator + _money(-cost)
	if alt != 0: choices[1] += separator + _money(-alt)
	return {"id":id, "road":road, "page":page, "text":line(page),
		"choices":choices,"costs":[cost,alt],"bg":PLACES.get(road,"current_housing"),
		"direction":{"pace":"beat"}}


static func _money(amount: int) -> String:
	return ("+" if amount >= 0 else "−") + LocaleManager.format_whole_won(absi(amount))


static func _work(week: int, free: int) -> Dictionary:
	if not GameState.current_job.is_empty(): return {}
	var road := trade()
	if road != "" and pick("trial") == 0 and week in range(73,96) and pick("training") < 0:
		return _offer("training",road,road+"Learn")
	if week >= 39 and week <= 115 and road == "" and week % 4 == 3:
		var proof := _proof()
		for k in TRADES:
			if proof[k] >= 12 and (road == "" or proof[k] > proof[road]): road = k
		if road != "": return _offer("trial",road,road+"Trial")
	if road == "" or pick("trial") != 0: return {}
	if pick("open") < 0 and week >= 100 and week <= 176 and week % 4 == 2:
		if _proof()[road] < 36: return {}
		var cost: int = FEE[road] - (500000 if pick("training") == 0 else 0)
		if free >= cost + 1000000 and pick("bid") < 0 and pick("partner") != 0:
			return _offer("bid",road,road+"Bid",cost)
		if week >= 130 and free >= 4000000 and pick("partner") < 0 and (pick("bid") != 1 or week > book().bid.week + 6):
			return _offer("partner",road,road+"Partner",3000000)
	if not working(): return {}
	if week >= 161 and week < 198 and week >= book().open.week + 8 and pick("staff") < 0:
		if free >= 1500000: return _offer("staff",road,road+"Staff",1200000)
	if week >= 200 and pick("risk") < 0 and not book().has("closed"):
		var reserve := 900000 if pick("staff") == 1 else 450000
		if free < reserve: return _offer("risk",road,"rescue")
		var offer := _offer("risk",road,road+"Risk",reserve)
		if pick("staff") == 1: offer.choices[1] = line("shutChoice")
		return offer
	if week >= 224 and pick("risk") >= 0 and pick("exit") < 0:
		var equity: int = book().open.cost
		var price := EXPANSION_DEPOSIT + FIT_OUT
		if free >= price + 400000 and pick("risk") == 0:
			var growth := _offer("exit",road,road+"Grow",price,-int(equity*0.65))
			growth.text += "\n" + line("deposit") % [LocaleManager.format_whole_won(EXPANSION_DEPOSIT), LocaleManager.format_whole_won(FIT_OUT)]
			return growth
		return _offer("exit",road,road+"Stay",0,-int(equity*0.50))
	return {}


static func _move_week(week: int) -> bool:
	return week >= 53 and week <= 215 and week % 8 == 5 and week not in RESERVED_WEEKS


static func scene(week: int, free: int) -> Dictionary:
	if GameState.turn != week or week < 39 or week > 239 or not GameState._full_story_run(): return {}
	if GameState.flags.get("living_weeks",{}).has(str(week)): return {}
	var log := book()
	for r in log.values():
		if r.week == week: return {}
	if week >= 236 and SALE.choice(235) == 1 and not GameState.flags.get("startup_exit",false):
		if pick("equity") < 0: return _offer("equity","equity","equity",-800000000)
		if pick("equity") == 1 and week >= 238 and pick("transfer") < 0:
			return _offer("transfer","transfer","transfer", -160000000)
	if week in [230,232,233] and pick("pin") < 0:
		var roads := _achievements()
		if roads.size() >= 2:
			var page := _offer("pin", "pin", "pin")
			page["options"] = roads
			page.choices.clear()
			for road in roads: page.choices.append(title(road))
			return page
	if week >= 236 or week in RESERVED_WEEKS: return {}
	for row in log.values():
		if week - row.week < 4: return {}
	var job_scene := _work(week,free)
	if not job_scene.is_empty(): return job_scene
	if _move_week(week) and not GameState.uses_shared_home_presentation():
		var lease := GameState.next_housing_quote()
		var next: String = lease.get("id","")
		var move_id := "move"+next
		var revisit: bool = pick(move_id)==1 and week >= int(log[move_id].week)+48
		if next != "" and (not log.has(move_id) or revisit) and GameState.can_upgrade_housing():
			if free >= lease.due + lease.monthly * 2:
				var move := _offer(move_id,"move","move",lease.due)
				move["lease"] = lease
				move.text = LocaleManager.saved_story_line(line("move") % GameState.get_housing_display_name(next))
				if revisit: move.text = line("secondroom") + "\n\n" + move.text
				return move
	for k in RETURN:
		var start: String = k+"1"
		if week < RETURN[k] or not log.has(start) or log.has(k+"2") or week < log[start].week + 14: continue
		if not _active(k): continue
		if k in ["office","pro"] and (log[start].job != GameState.current_job.get("id","") or int(GameState.flags.get("job_started_turn",0)) > int(log[start].week)): continue
		if k == "crew" and int(CREW.state().get("links",0)) < 2: continue
		var needs: bool = k in ["office","pro","crew","found","free","trade"] and pick(start)==1
		var quote := 380000 if k=="found" else 90000
		var end := _offer(k+"2",k,k+"End",quote if needs and free >= quote else 0)
		if needs:
			end["nights"] = free < quote
			end.text += "\n" + (line("solo") if end.nights else line("invoice") % LocaleManager.format_whole_won(quote))
		var echo := line(k+"Start"+str(pick(start)))
		if k in ["trade","bet","crew"]: echo += "\n" + _ledger(k)
		end.text = echo + "\n\n" + end.text
		return end
	var extra := _late_scene(week, free)
	if not extra.is_empty(): return extra
	for k in OPEN:
		if log.has(k+"1") or week < OPEN[k] or week > mini(RETURN[k]-15, OPEN[k]+80) or not _active(k): continue
		var cost := 0
		if k in ["pro","crew","office","found","trade","free"]: cost = 180000 if k!="found" else 680000
		if free < cost: continue
		return _offer(k+"1",k,k+"Start",cost)
	return {}


static func commit(day: Dictionary, choice: int, free: int) -> String:
	if day.is_empty() or choice < 0: return ""
	var week: int = GameState.turn
	var live := scene(week,free)
	if live.is_empty() or live != day or choice >= live.choices.size(): return ""
	var cost: int = 0 if live.id == "pin" else live.costs[choice]
	if cost > 0 and cost > mini(free,roundi(GameState.money)): return ""
	var log := book()
	var id: String = live.id
	var row := {"week":week, "road":live.road,"page":live.page,"pick":choice,"cost":cost,
		"job":GameState.current_job.get("id","")}
	if id == "bet2" and SETTLEMENT.race_only(GameState.flags):
		row["race_only"] = true
	if live.road == "move" and log.has(id):
		row["prior"] = log[id].get("prior",[]) + [log[id].week]
	if live.road == "move" and choice == 0:
		if not GameState.upgrade_housing().success: return ""
	elif cost != 0:
		GameState.add_settled_cash(-cost)
	if live.has("photo"): row["photo"] = live.photo
	if id == "case4": row["started"] = GameState.flags.get("job_started_turn",0)
	if id == "pin": row.road = live.options[choice]
	if id == "exit" or id == "risk" or id in ["staff","partner","bid"]:
		row["experience"] = _proof().get(live.road,0)
	log[id] = row
	if id in ["bid","partner"] and choice == 0:
		log.open = row.duplicate()
		log.open.pick = int(id == "partner")
	if id == "risk" and ((live.page == "rescue" and choice == 1) or (live.page != "rescue" and choice == 1 and pick("staff") == 1)):
		log.closed = row.duplicate()
	if id == "training" and choice == 0: GameState.modify_stat("health",-3)
	if id == "staff" and choice == 1: GameState.modify_hidden_stat("stress",4)
	if live.page == "rescue" and choice == 0: GameState.modify_stat("health",-4)
	if choice == 0 and live.get("nights",false): GameState.modify_stat("health",-2)
	GameState.flags[BOOK] = log
	var response := line("pinOK") if id == "pin" else line(live.page+str(choice))
	if id == "trial" and choice == 0: response += "\n\n" + line("brief")
	if id == "training": response += "\n" + line("qualify") % mini(36,int(_proof()[live.road]))
	if id == "bid" and choice == 1 and pick("partner") < 0: response += "\n" + line("joint")
	if live.road == "move" and choice == 0:
		response += "\n" + line("leaseReceipt") % [
			LocaleManager.format_whole_won(cost), LocaleManager.format_whole_won(roundi(GameState.money))]
	elif cost != 0: response += "\n" + line("spent" if cost > 0 else "sold") % LocaleManager.format_whole_won(absi(cost))
	if live.road == "move" and choice == 1 and week >= 168: response = line("movePass")
	if id == "risk" and choice == 1 and live.page != "rescue":
		response = line("shut" if log.has("closed") else "slow")
	GameState.add_log(line("record") + " · " + response,"system")
	return response


static func reward(id: String) -> String:
	var row: Dictionary = book().get(id,{})
	if row.is_empty() or int(row.week) != GameState.turn: return ""
	if row.has("photo"): return row.photo
	if id == "staff" and pick("staff") == 0: return trade()+"Join"
	if id == "risk" and book().has("closed"): return "closed"
	if id == "exit" or id in ["equity","transfer"] or id == row.road+"2":
		if row.road in _achievements(): return _page(row.road)
	return ""


static func _achievements() -> Array[String]:
	var recent: Array[String] = []
	for key in RETURN:
		if pick(key+"2") < 0: continue
		if key in ["daeun","jiyeon"] and not _active(key): continue
		recent.append(key)
	recent.sort_custom(func(a,b): return book()[a+"2"].week > book()[b+"2"].week)
	if book().has("open") and (book().has("exit") or book().has("closed")):
		recent.push_front(trade())
	if pick("equity") == 0: recent.push_front("equity")
	if pick("transfer") >= 0: recent.push_front("transfer")
	return recent


static func _page(road: String) -> String:
	if road in TRADES:
		if book().has("closed"): return "closed"
		if pick("exit") == 1: return road+"Hand"
		return road + ("Second" if book().exit.cost > 0 else "Keep")
	if road in ["equity","transfer"]: return road+str(pick(road))
	return road+"End"+str(pick(road+"2"))


static func title(road: String) -> String:
	return line(_page(road)+"Title")


static func _promised() -> String:
	if GameState.flags.get("notebook_motive_family", false): return line("familyNote")
	if GameState.flags.get("notebook_motive_proof", false): return line("proofNote")
	if GameState.flags.get("notebook_motive_survival", false): return line("survivalNote")
	return ""


static func _chosen() -> String:
	var roads := _achievements()
	if roads.is_empty(): return ""
	var pinned: String = book().get("pin",{}).get("road","")
	return pinned if pinned in roads and roads[0] not in ["transfer","equity"] else roads[0]


static func present(ending: Dictionary, work: Dictionary) -> void:
	_notebook(ending, work)
	_last_shift(ending, work)


# A past lease can outlive a change of household. Keep the day of the
# move, without turning the economic housing tier into today's address.
static func _moving_day() -> String:
	var log := book()
	var wedding := 0
	if GameState.uses_daeun_shared_home_presentation():
		wedding = GameState._daeun_choice_week("arc_daeun_wedding_day", [0])
	elif GameState.uses_jiyeon_shared_home_presentation():
		wedding = VISITS.when(VISITS.WEDDING)
	var latest := 0
	var memory := ""
	for home in MOVE_MEMORIES:
		var row: Variant = log.get("move" + home)
		if not row is Dictionary: continue
		# Older saves can have only week and pick. JSON numbers may be floats.
		if row.get("road", "move") != "move" or row.get("page", "move") != "move": continue
		var answer: Variant = row.get("pick")
		if typeof(answer) not in [TYPE_INT, TYPE_FLOAT] or answer != 0: continue
		var when: Variant = row.get("week")
		if typeof(when) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(when) \
				or when <= latest or when > GameState.turn or when != int(when):
			continue
		var week := int(when)
		if not _move_week(week) or (wedding > 0 and week >= wedding): continue
		latest = week
		memory = MOVE_MEMORIES[home]
	return line(memory) if memory != "" else ""


static func _notebook(ending: Dictionary, work: Dictionary) -> void:
	if book().is_empty(): return
	var chosen := _chosen()
	var neutral: bool = ending.id in ["ordinary_life","healthy_retirement","balanced_life","orthodox_hollow"]
	var lead := ""
	if chosen != "":
		lead = line(_page(chosen)+"After")
		if not str(work.get("margin", "")).is_empty():
			lead += "\n" + work.margin
		# A named ending still owns its story and unlock. The player titles
		# the notebook. A sale, a collapse or a rare finale keeps its headline.
		if neutral or ending.id in ["with_daeun","jiyeon_man","late_call","sangchul_reckoning",
				"career_climber","early_retirement","writer","reputation_legend","investment_master","stable_success"]:
			if not neutral and ending.get("title","") != "" and ending.title != title(chosen):
				# A pinned page names the notebook and the run. The separate
				# scene that follows still has its own localized heading.
				ending["finale_title"] = ending.title
				work.aftermath.append(line("otherTitle") % ending.title)
			ending.title = title(chosen)
		# Leave living costs in the ledger so the selected answer closes the notebook.
		if chosen in RETURN and ending.get("title","") == title(chosen) and str(work.get("summary","")).is_empty():
			var when := int(book()[chosen+"2"].week)
			work["summary"] = line("datedEntry") % [when,line(_page(chosen))]
		for road in _achievements():
			if road != chosen: work.aftermath.append(line(_page(road)+"After"))
		if neutral:
			# The pinned page answers the opening wish. Keep the separate
			# father / contract / hospital beats from the actual playthrough.
			ending.description = line("binding") + "\n\n" + line("last")
			ending.erase("description_if_known")
		work["keepsake"] = _page(chosen)
		work.beats.push_front(lead)
		work.images.push_front(PLACES.get(chosen,"current_housing"))
		work.titles.push_front(ending.title)
		# Show the place remembered before the chosen photograph. The album
		# and ending ID still belong to the same decision.
		var opening: Dictionary = work.get("opening", {})
		if not opening.is_empty():
			work["keepsake_index"] = 1
			work.beats.push_front(opening.line)
			work.images.push_front(opening.place)
			work.titles.push_front(opening.title)
	var move := _moving_day()
	if move != "": work.aftermath.append(move)
	if book().has("open"):
		work.aftermath.append(line("sign") % [line(trade()+("Role" if pick("open")==0 else "PartnerRole")), LocaleManager.format_whole_won(earnings())])
		if working(): work.aftermath.append(line("margin") % LocaleManager.format_whole_won(equity_value()))
	if pick("equity") == 0 or pick("transfer") == 0:
		work.aftermath.append(line("sold") % LocaleManager.format_whole_won(800000000 if pick("equity") == 0 else 160000000))
	for card in ["rice", "case5"]:
		if book().has(card):
			work.aftermath.append(line(book()[card].page + str(pick(card))))
	if _promised() != "":
		var heading := preload("res://systems/LifeDecisions.gd").line("firstNotebook")
		var first := heading + "  ·  " + GameState.notebook_motive_sentence()
		if GameState.turn >= GameState.RUN_TURN_LIMIT and not preload("res://systems/YearOneFilm.gd").choice_receipt("story_prologue_goal").is_empty():
			first = preload("res://systems/LifeDecisions.gd").line("openAgain") + "\n" + first
		work.aftermath.append(first + "\n" + _promised())


static func earnings() -> int:
	var total := 0
	for row in GameState.flags.get("living_weeks",{}).values(): total += int(row.get("margin",0))
	return total


static func occupation() -> String:
	return occupation_record().value


# A sale or handoff can take precedence while the last position is still on file.
static func occupation_record() -> Dictionary:
	if pick("transfer") == 0:
		return {"value": line("handoff"), "is_result": true}
	if working():
		return {"value": line(trade()+("Role" if pick("open") == 0 else "PartnerRole")), "is_result": false}
	if GameState.flags.get("startup_exit",false):
		return {"value": line("earlyVenture"), "is_result": true}
	if not GameState.current_job.is_empty():
		return {"value": GameState.get_job_display_name(), "is_result": false}
	if book().has("closed") or pick("exit") == 1:
		return {"value": line("handoff"), "is_result": true}
	return {"value": _independent_work(), "is_result": false}


static func _independent_work() -> String:
	if pick("trade2") >= 0 and _chosen() == "trade":
		return line("tradeRole" if pick("trade2") == 0 else "marketRole")
	if int(CREW.state().get("runs",0)) >= 4 and int(CREW.state().get("week",0)) >= GameState.turn - 12: return line("crewRole")
	if _proof().worked >= 48: return line("shiftRole")
	return ""


static func target() -> String:
	if working(): return occupation()
	if pick("bid") == 1 and pick("partner") < 0 and GameState.turn <= 176 and GameState.current_job.is_empty(): return line("duty")
	if pick("trial") == 0 and pick("open") < 0 and GameState.current_job.is_empty() and GameState.turn < 177 and pick("bid") < 0:
		return line(trade()+"Goal")
	var recent_week := 0
	var prompt := ""
	for k in OPEN:
		var receipt: Dictionary = book().get(k+"1",{})
		if receipt.get("week",0) > recent_week and pick(k+"2") < 0 and GameState.turn <= RETURN[k]+8:
			if k in ["daeun","jiyeon","family","office","pro","found"] and not _active(k): continue
			recent_week = receipt.week
			prompt = line(k+"Goal")
	return prompt if prompt != "" else line("net")


static func tooltip() -> String:
	var rung := GameState.get_financial_rung()
	var hint := GameState.notebook_motive_sentence()
	if GameState._full_story_run():
		var count := fifth_progress()
		if count.x >= FIFTH_WEEKS and count.y >= FIFTH_YEARS:
			hint += "\n" + line("quotaMet")
		elif count.x > 0:
			hint += "\n" + line("optional") % [mini(count.x,FIFTH_WEEKS),FIFTH_WEEKS,mini(count.y,FIFTH_YEARS),FIFTH_YEARS]
	if pick("bid")==1 and pick("partner")<0 and GameState.turn <= 176 and GameState.current_job.is_empty(): hint += "\n" + line("joint")
	if equity_value() > 0: hint += "\n" + line("margin") % LocaleManager.format_whole_won(equity_value())
	if working(): hint += "\n" + line("quote") % LocaleManager.format_whole_won(margin(trade(),1))
	if pick("trial") == 0 and pick("open") < 0 and GameState.turn < 177 and pick("bid") < 0 and GameState.current_job.is_empty():
		hint += "\n" + line("price") % LocaleManager.format_whole_won(FEE[trade()] + 1000000 - (500000 if pick("training") == 0 else 0))
	return "%s · %s\n%s" % [rung.label,GameState.format_money(rung.target),hint]


static func preview(road: String) -> String:
	if road in TRADES: return line("sign") % [line(road+("Role" if pick("open")==0 else "PartnerRole")), LocaleManager.format_whole_won(earnings())]
	return line(road+"End"+str(pick(road+"2")))


static func equity_value() -> int:
	# Carried at buyback value. Never available to monthly spending or credit.
	var log := book()
	if not log.has("open") or log.has("closed") or pick("exit") == 1: return 0
	var value: int = int(log.open.cost) * (65 if pick("risk")==0 else 50) / 100
	# Legacy expansions also held 2M in equipment. Staying puts up no deposit.
	return value + (EXPANSION_DEPOSIT if pick("exit")==0 and int(log.exit.cost) >= EXPANSION_DEPOSIT else 0)


static func _ledger(road: String) -> String:
	if road == "crew":
		var state := CREW.state()
		return line("crewData") % [int(state.runs),int(state.links)]
	if road == "trade":
		var sums := [0,0,0]
		for leg in GameState.flags.get("free_trade_cash_legs",{}).values():
			for i in 3: sums[i] += absi(int(leg.get(["purchase","sale","fees"][i],0)))
		return line("tradeData") % [LocaleManager.format_whole_won(sums[0]),LocaleManager.format_whole_won(sums[1]),LocaleManager.format_whole_won(sums[2])]
	var weeks := 0
	var net := 0
	for row in GameState.flags.get("life_settlements",{}).values():
		if row.kind == "bet":
			weeks += 1
			net += int(row.net)
	return line("betData") % [weeks,_money(net)]


# Recount the settled week book, including old saves. Changes of job, days
# off and repeated openings of the same save cannot reset or add to it.
static func fifth_progress() -> Vector2i:
	var ledger: Dictionary = GameState.flags.get("living_weeks", {})
	var years := {}
	var weeks := 0
	for week in range(1, mini(GameState.turn, 240) + 1):
		var row: Dictionary = ledger.get(str(week), {})
		if row.get("settled",false) and row.get("worked",0) == 5:
			weeks += 1
			years[(week - 1) / 48] = true
	return Vector2i(weeks, years.size())


static func _fed_again(week: int) -> bool:
	var ledger: Dictionary = GameState.flags.get("living_weeks", {})
	var missed := 0
	var stable := 0
	for i in range(1,week):
		var row: Dictionary = ledger.get(str(i), {})
		if not row.get("settled",false):
			stable = 0
		elif row.get("short",false):
			missed += 1
			stable = 0
		else:
			stable += 1
	return missed >= 2 and stable >= 8


static func _late_scene(week: int, free: int) -> Dictionary:
	if week >= 58 and week <= 140 and pick("rice") < 0 and free >= 9000 and _fed_again(week):
		var meal := _offer("rice","free","rice",9000)
		meal["photo"] = "hotRice"
		return meal
	var count := fifth_progress()
	var offer := {}
	if week in range(100,140) and count.x >= 40 and pick("lunch") < 0:
		offer = _offer("lunch","free","lunchMeet")
		offer["photo"] = "lunch"
	elif week in range(149,184) and count.x >= 64 and pick("firstBus") < 0:
		offer = _offer("firstBus","crew","busMeet")
		offer.bg = "sinchon_bus_stop_distant_bus_night"
		if pick("lunch") >= 0: offer.text = line("bring"+str(pick("lunch"))) + "\n" + offer.text
		offer["photo"] = "firstBus"
	elif week in range(197,230) and count.x >= 84 and pick("roster") < 0:
		offer = _offer("roster","crew","planShift")
		if pick("firstBus") >= 0: offer.text = line("coffee"+str(pick("firstBus"))) + "\n" + offer.text
		offer["photo"] = "roster"
	if not offer.is_empty(): return offer
	return _career_return(week,free)


# A real case from this employment returns on a different week per trade.
# Starting over at the same company must not resurrect the old assignment.
static func _career_return(week: int, free: int) -> Dictionary:
	if week < 145 or week > 226: return {}
	var job: String = GameState.current_job.get("id","")
	var key := "support" if job == "job_11" else CAREER.prefix(1)
	if key == "" or CAREER.row(key).is_empty(): return {}
	var number := int(job.right(2))
	var site := job in ["job_01","job_02"]
	var study := job in ["job_05","job_06","job_07","job_09","job_12"]
	var photo := "crate" if site else ("errata" if study else "chair")
	var room := "pro" if study else "office"
	if site and job == "job_01": room = "store"
	if site and job == "job_02": room = "delivery"
	if pick("case4") < 0:
		if week < 155 + number % 12 or week > 184: return {}
		var start := _offer("case4",room,photo+"Start")
		start.text = line(job+"Replay") + "\n" + start.text
		return start
	var prior: Dictionary = book().case4
	if week < 198 + number * 7 % 15 or pick("case5") >= 0 or prior.job != job \
			or prior.started != GameState.flags.get("job_started_turn",0): return {}
	var pay := 60000 if pick("case4") == 1 else 0
	var end := _offer("case5",room,photo+"Return",pay if free >= pay else 0)
	end.text = line(job+"Replay") + "\n" + line(prior.page+str(prior.pick)) + "\n\n" + end.text
	if pay > 0:
		end["nights"] = free < pay
		end.text += "\n" + (line("solo") if end.nights else line("invoice") % LocaleManager.format_whole_won(pay))
	end["photo"] = photo
	return end


static func _last_shift(ending: Dictionary, work: Dictionary) -> void:
	if GameState.turn < 240 or not GameState._full_story_run(): return
	if ending.id in ["bankruptcy","debt_spiral","burnout","career_burnout","mental_break"]: return
	var count := fifth_progress()
	if count.x < FIFTH_WEEKS or count.y < FIFTH_YEARS: return
	var recall := "quiet"
	for key in ["roster","firstBus","lunch"]:
		if pick(key) >= 0:
			recall = key + str(pick(key))
			break
	var role := "Owner" if working() and pick("open") == 0 else "Peer"
	if role == "Peer" and pick("roster") == 0: role = "Lead"
	var opening := line("fridayCount") % [count.x,count.y] + "\n" + line("friday"+recall)
	work["fifth_start"] = work.beats.size()
	work["fifth_images"] = ["firstBus","roster","fifth"]
	for paragraph in [opening,line("ask"+role),line("answer"+role)]:
		work.beats.append(paragraph)
		work.images.append("warehouse_inventory_night")
		work.titles.append(line("fifthTitle"))
	work.aftermath.append(line("fifthAfter"))


static func record_special(work: Dictionary) -> void:
	if work.has("fifth_start"):
		PRINTS.keep("fifth")
		MetaProgression.unlock_achievement("fifth_slot")


# Return only memories already seen on this run. Never alter the authored
# choice list or the source indices used by sound, art and dialogue history.
static func _night_plan() -> String:
	const FILM := preload("res://systems/YearOneFilm.gd")
	const FLAGS := ["reaffirmed_motive", "deferred_question", "opened_other_door"]
	const WORDS := ["nightKeep", "nightLater", "nightHome"]
	var row := FILM.choice_receipt("arc_36_night_doubt")
	var choice: Variant = row.get("choice_index")
	if GameState.turn <= 180 or row.get("turn") != 180 or (not choice is int and not choice is float):
		return ""
	if choice != 0 and choice != 1 and choice != 2:
		return ""
	for i in FLAGS.size():
		if bool(GameState.flags.get(FLAGS[i], false)) != (i == choice):
			return ""
	return line(WORDS[int(choice)])


static func thought(id: String) -> String:
	match id:
		"arc_35_path_cost":
			if pick("rice") >= 0: return line("costRice")
			if pick("lunch") >= 0: return line("costFive")
			if pick("free1") >= 0: return line("costQuiet")
		"arc_36_night_doubt":
			if pick("firstBus") >= 0: return line("nightCrew")
			if pick("trade1") >= 0 or pick("bet1") >= 0: return line("nightCash")
			var key := CAREER.prefix(1)
			if key != "" and not CAREER.row(key).is_empty():
				return line("nightJob") % CAREER.label(CAREER.row(key).get("chapter", key),CAREER.row(key).pick)
		"arc_final_year_start":
			if pick("case4") >= 0: return line("newNote") % line(book().case4.page + str(pick("case4")))
			if working() and pick("staff") == 0: return line("newRisk")
		"arc_37_burn_or_light":
			var meal := line("lightMeal") if pick("lunch") == 0 else ""
			# The earlier dinner takes precedence in description_if_known.
			# Restore the night decision only when that dinner displaced it.
			if GameState.flags.get("improved_diet", false):
				var plan := _night_plan()
				if not plan.is_empty():
					return plan if meal.is_empty() else meal + "\n" + plan
			return meal
		"arc_37_ending_peace":
			if pick("roster") >= 0: return line("peaceFriday")
			if pick("case5") >= 0: return line("peaceWork") % line(book().case5.job+"Replay")
	return ""
