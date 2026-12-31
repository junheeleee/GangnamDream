extends RefCounted
## Only dated, completed decisions are saved. Money is booked exactly once.
const COPY := preload("res://locale/life_review.json")
const BOOK := "life_evenings"
const MARKET := "life_settlements"
const MEALS := {105: "map", 121: "proof", 137: "route", 151: "rain", 169: "keys",
	181: "light", 199: "seat", 214: "staff", 231: "last"}
const COST := {"proof": 140000, "route": 280000, "keys": 420000, "light": 600000, "staff": 1200000, "last": 1500000}
const FEE := 3000000


static func line(key: String) -> String:
	if key in ["visit", "call", "later"]:
		var contact := preload("res://systems/YearOneFilm.gd").choice_receipt("arc_y4_father_crisis_contact")
		if contact.has("changwon") and contact.get("turn") == 185:
			key = {"visit":"visitLace", "call":"callWard", "later":"laterWard"}[key]
	var text: String = COPY.data[key][LocaleManager.language]
	return LocaleManager.saved_story_line(text)


static func won(amount: int) -> String:
	return LocaleManager.format_whole_won(amount)


static func notes() -> Dictionary:
	return GameState.flags.get(BOOK, {})


static func market() -> Dictionary:
	return GameState.flags.get(MARKET, {})


static func record_visit(venue: String, result: Dictionary, week: int) -> void:
	if not GameState._full_story_run() or week != GameState.turn:
		return
	var amount := 0
	var kind := "trade" if venue == "trading" else "bet"
	if kind == "trade":
		for fill in result.get("trade_book", {}).get("orders", []):
			if fill.get("side") == "sell" and not fill.get("cost_estimated", false):
				amount += roundi(fill.get("profit", 0))
	elif venue in ["race", "casino", "holdem"] and result.get("rounds", 0) > 0:
		amount = roundi(result.get("net", 0))
	if amount == 0:
		return
	var ledger := market()
	var id := str(week) + kind
	var row: Dictionary = ledger.get(id, {"week": week, "kind": kind, "net": 0})
	row.net += amount
	# A visit can be reopened. Judge the combined result, not the worst hand.
	var before := maxi(1, roundi(GameState.money) - int(row.net))
	row["level"] = 0
	if absi(row.net) >= 1000000:
		row.level = 3 if absi(row.net) * 2 >= before else (2 if absi(row.net) * 6 >= before else 1)
	ledger[id] = row
	GameState.flags[MARKET] = ledger


static func _shock(week: int) -> String:
	var best := ""
	for id in market():
		var row: Dictionary = market()[id]
		if row.level < 1 or week <= row.week or week > row.week + 3 or notes().has(id):
			continue
		if row.level == 1 and absi(row.net) < 5000000:
			continue
		var repeat := false
		for note in notes().values():
			if note.get("kind") == row.kind and signi(note.net) == signi(row.net) and note.week + 12 > week and note.level >= row.level:
				repeat = true
		if not repeat and (best == "" or row.net < market()[best].net):
			best = id
	return best


static func _offer(week: int, free: int) -> bool:
	if week < 201 or week > 206 or free < FEE or not GameState.flags.get("startup_founded", false):
		return false
	if GameState.FOUNDER_CONTRACT.reserved() or not GameState.FOUNDER_CONTRACT.can_reserve() \
			or not GameState.chapter5_finale_entry_snapshot().is_empty() or not GameState.career_contract_receipts.is_empty():
		return false
	var records: Dictionary = GameState.flags.get("career_decisions", {})
	var prior := 0
	for id in ["invoice", "renew", "ownership"]:
		var term: Dictionary = records.get(id, {})
		if term.get("week", 0) <= prior or term.week >= week or int(term.get("pick", -1)) not in [0, 1]:
			return false
		if id != "ownership" and term.pick != 1:
			return false
		prior = int(term.week)
	return true


static func scene(week: int, free: int) -> Dictionary:
	if week != GameState.turn or week >= 240 or not GameState._full_story_run():
		return {}
	for old in notes().values():
		if old.week == week: return {}
	if not notes().has("audit") and _offer(week, free):
		return {"id": "audit", "text": line("audit") % won(FEE), "bg": "office_night",
			"choices": [line("submit"), line("keep")], "cost": FEE}
	var id := _shock(week)
	if not id.is_empty():
		var row: Dictionary = market()[id]
		var loss: bool = row.net < 0
		var text := line(row.kind + ("Down" if loss else "Up")) % won(absi(row.net))
		var cost := 0 if loss else mini(free, mini(700000, int(row.net) / 10))
		if cost < 70000: cost = 0
		var a := line("sleep" if loss else "share") if cost == 0 else line("pay") % won(cost)
		return {"id": id, "text": text + "\n" + line("spare") % won(free), "bg": "current_housing",
			"choices": [a, line("again" if loss else "save")], "cost": cost, "kind": row.kind, "level": row.level, "net": row.net}
	for start in MEALS:
		id = MEALS[start]
		if week < start or week > start + 3 or notes().has(id):
			continue
		var index := MEALS.keys().find(start)
		var prev: Dictionary = notes().get(MEALS.values()[index - 1], {}) if index > 0 else {}
		var story := line(id)
		if index == 0 or prev.is_empty():
			story = line("intro") + "\n" + story
		else:
			story = line(str(prev.id) + str(int(prev.pick))) + "\n" + story
		if not COST.has(id):
			var length := 2 if id == "map" else 3
			if id == "seat":
				for meal in GameState.flags.get("living_weeks", {}).values():
					if meal.get("short", false):
						story += "\n" + line("fed")
						break
			return {"id": id, "text": story + "\n" + line("volunteer") % length,
				"choices": [line(id + "A"), line(id + "B")], "cost": 0, "weeks": length, "bg": "gukbap_restaurant_night"}
		var price := int(COST[id])
		var cost := price if free >= price else 0
		var weeks := 2 if start < 145 else (3 if start < 193 else 4)
		var b := line("pay") % won(price) if cost > 0 else line("decline")
		return {"id": id, "text": story + "\n" + line("terms") % [weeks, won(free)], "bg": "gukbap_restaurant_night",
			"choices": [line("help"), b], "cost": cost, "weeks": weeks}
	return {}


static func commit(week: int, id: String, pick: int, free: int) -> String:
	if pick < 0 or pick > 1: return ""
	var day := scene(week, free)
	if day.get("id", "") != id or id.is_empty(): return ""
	var row := {"week": week, "id": id, "pick": pick, "cost": 0}
	var reply := ""
	if id == "audit":
		if pick == 0:
			row.cost = day.cost
			GameState.flags[GameState.FOUNDER_CONTRACT.RESERVED] = week
		reply = line("audit" + str(pick))
	elif day.has("kind"):
		row.merge({"kind": day.kind, "net": day.net, "level": day.level})
		if pick == 0:
			row.cost = day.cost
			if day.net > 0: GameState.modify_stat("mental", 4)
		reply = line(("loss" if day.net < 0 else "gain") + str(pick))
	else:
		if pick == 0:
			row["weeks"] = day.weeks
		elif not COST.has(id):
			row["afternoon"] = true
		else:
			row.cost = day.cost
		if id == "last": reply = line("last" + str(pick))
	if row.cost > 0:
		GameState.add_settled_cash(-row.cost)
	var book := notes()
	book[id] = row
	GameState.flags[BOOK] = book
	return reply


# Called by both the forecast and the once-only settlement. No stacking
# several venues into an extra month of forced losses.
static func burden(week: int) -> Vector2i:
	var duty := Vector2i.ZERO
	var worry := 0
	for row in notes().values():
		var age := week - int(row.week)
		if age < 0: continue
		if age == 0 and row.get("afternoon", false): duty = Vector2i(1, 1)
		if age < row.get("weeks", 0):
			duty = Vector2i(3, 5) if row.week >= 193 else Vector2i(2, 4)
		if row.get("net", 0) < 0 and age <= row.level:
			var weight := int(row.level) * 3 - age * 2
			worry = maxi(worry, weight + (2 if row.pick == 1 else 0))
	return duty + Vector2i(0, worry)


# Existing early couples retain the original calendar. A saved flag without
# its historical date must not lock a legacy playthrough.
static func ready(step: String, week: int, bereaved: bool) -> bool:
	var ids := {
		"feelings": {"y5_feelings": 3},
		"proposal": {"y5_feelings": 7, "first_night": 4},
		"home": {"proposal": 4},
		"meet": {"our_home": 3, "our_home_father_passed": 3},
		"prep": {"our_home": 6, "our_home_father_passed": 6, "families_meet": 3},
		"day": {"wedding_prep": 5},
	}
	var f: Dictionary = GameState.flags
	# Only the new W150 proposal reserves the spring ceremony. Old
	# proposals and already open wedding chapters keep their old queue.
	if week <= 203 and step in ["prep","day","home","meet"] and preload("res://systems/LastCoin.gd").reserved():
		if step in ["prep","day"] or week >= 197: return false
	if step == "prep" and not bereaved and not f.get("arc_daeun_families_seen", false):
		return false
	if step == "day" and not f.get("arc_daeun_wedding_seen", false):
		return false
	for suffix in ids[step]:
		var row := preload("res://systems/YearOneFilm.gd").choice_receipt("arc_daeun_" + suffix)
		if not row.is_empty() and week < int(row.get("turn", 0)) + int(ids[step][suffix]):
			return false
	return true
