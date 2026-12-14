extends RefCounted
## Receipt-side excursions. Calendar and economy belong to the run. Only the
## best challenge scores and postcards belong to the cross-run collection.
const K := preload("res://systems/EveningKeepsakes.gd")
const TEXT := preload("res://locale/seoul.json")
const IDS := ["river","atelier","market","tower"]
const BG := ["hangang_riverside","trip_seongsu","trip_myeongdong","gangnam_night"]
const SOUNDS := ["hangang","street","street","street"]
const PRICES := [4500,12000,3500,6500]
const MARKS := [Vector2(.466,.657),Vector2(.787,.335),Vector2(.323,.191),Vector2(.679,.799)]
const BOOK := "seoul_receipts"
const WALKS := "seoul_walks"
const M := K.WALKS
const R := preload("res://systems/SeoulRecords.gd")
const RANK := "seoul_scores"
const STAMP := 60
const MARKET := 2
# "market" is the original fish-cake purchase in existing saves.
const DISHES := ["tteok","market","hotteok"]

static func line(key: String) -> String:
	return TEXT.data[key][LocaleManager.language]


static func best(index: int, tier: int) -> int:
	if index < 0 or index >= IDS.size() or tier < 0 or tier > 2: return 0
	var results: Variant = K.state().get(RANK)
	if not results is Dictionary: return 0
	var points: Variant = results.get(IDS[index]+str(tier))
	return clampi(int(points),0,100) if typeof(points) in [TYPE_INT,TYPE_FLOAT] and is_finite(points) else 0


static func rank_count(index: int) -> int:
	for tier in 3:
		if best(index,tier) < STAMP: return tier
	return 3


static func stamps() -> int:
	var count := 0
	for i in IDS.size():
		if rank_count(i) > 0: count += 1
	return count


static func record(index: int, tier: int, score: int, attempt := {}) -> bool:
	if index < 0 or index >= IDS.size() or tier < 0 or tier > 2 or tier > rank_count(index) or score < 0 or score > 100: return false
	var improved := R.beats(index,tier,attempt)
	if score <= best(index,tier) and not improved: return true
	var next := K.state().duplicate(true)
	if not next.get(RANK) is Dictionary: next[RANK] = {}
	next[RANK][IDS[index]+str(tier)] = maxi(score,best(index,tier))
	if improved:
		if not next.get(R.STORE) is Dictionary: next[R.STORE] = {}
		next[R.STORE][R.METRICS[index]+str(tier)] = attempt.duplicate()
	if score >= STAMP:
		var complete := true
		for id in IDS:
			if id != IDS[index] and best(IDS.find(id),0) < STAMP: complete = false
		if complete: next["seoul_postcard"] = true
	return K._store(next)


static func receipt(week: int) -> Dictionary:
	var book: Variant = GameState.flags.get(BOOK)
	if not book is Dictionary: return {}
	var row: Variant = book.get(str(week))
	return row if row is Dictionary else {}


static func bought(index: int, week: int) -> bool:
	return receipt(week).get(IDS[index]) == PRICES[index]


static func visits(index: int, week: int) -> int:
	var count := 0
	for at in range(4,week+1,4):
		if bought(index,at) or walked(IDS[index],at): count += 1
	return count


static func expenses(first: int, last: int) -> int:
	# The month is already closed. The live wallet belongs to the next week.
	var total := 0
	for week in range(4,mini(last,240),4):
		if week + 1 < first: continue
		for i in IDS.size():
			if bought(i,week): total += PRICES[i]
	return total


static func meal(week: int) -> String:
	if not bought(MARKET,week): return ""
	var key: Variant = receipt(week).get("dish","market")
	return key if key in DISHES else "market"


static func purchase(index: int, week: int, dish := "", recipe := "") -> bool:
	if not recipe.is_empty() and (index != 0 or recipe not in ["a","b"]): return false
	if index == MARKET and dish not in DISHES: return false
	if index != MARKET and dish != "": return false
	if index < 0 or index >= IDS.size() or not K.can_spend(week) or bought(index,week): return false
	var amount: int = PRICES[index]
	if GameState.get_available_cash() < amount: return false
	var f: Dictionary = GameState.flags
	var prior: Variant = f.get(BOOK)
	if f.has(BOOK) and not prior is Dictionary: return false
	var next: Dictionary = prior.duplicate(true) if prior is Dictionary else {}
	var row := receipt(week).duplicate()
	row[IDS[index]] = amount
	if index == MARKET: row["dish"] = dish
	if not recipe.is_empty(): row["recipe"] = recipe
	next[str(week)] = row
	return K.pay(BOOK,next,amount)


static func companion() -> String:
	var pid := K.partner()
	var flags: Dictionary = GameState.flags
	if pid == "jiyeon" and flags.get("arc_y3_jiyeon_departure_seen",false) and not flags.get("arc_jiyeon_year5_return_seen",false):
		return ""
	return pid


static func _walks(week: int) -> Dictionary:
	var book: Variant = GameState.flags.get(WALKS)
	if not book is Dictionary: return {}
	var row: Variant = book.get(str(week))
	return row if row is Dictionary else {}


static func walked(id: String, week: int) -> bool:
	return _walks(week).get(id) == true


static func choice(id: String, week: int, pid: String) -> String:
	var value: Variant = _walks(week).get(id+"_"+pid)
	return value if value in ["a","b"] else ""


static func earlier(id: String, week: int, pid: String) -> String:
	for at in range(week-4,0,-4):
		var value := choice(id,at,pid)
		if value != "": return value
	return ""


static func remember(id: String, week: int, pid := "", answer := "") -> bool:
	if not K.open_receipt(week): return false
	var key := id
	var value: Variant = true
	if answer.is_empty():
		if id not in IDS or pid != "": return false
	else:
		if answer not in ["a","b"] or (pid != "" and pid != companion()): return false
		var idx := M.CARDS.find(id)
		if idx < 0 or idx == 4 or idx >= 8 + M.unlocked(week): return false
		if idx < 4 and id != M.season(week): return false
		key += "_"+pid
		value = answer
	var flags: Dictionary = GameState.flags
	var old: Variant = flags.get(WALKS,{})
	if not old is Dictionary or not old.get(str(week),{}) is Dictionary: return false
	var row := _walks(week).duplicate()
	if row.has(key): return row[key] == value
	row[key] = value
	var updated: Dictionary = old.duplicate()
	updated[str(week)] = row
	var had := flags.has(WALKS)
	flags[WALKS] = updated
	if SaveManager.autosave(): return true
	if had: flags[WALKS] = old
	else: flags.erase(WALKS)
	return false


static func arrival(index: int, week: int) -> String:
	var key: String = IDS[index]
	if bought(index,week):
		if index == 0 and receipt(week).get("recipe") in ["a","b"]:
			return M.line("noodle"+receipt(week).recipe+"End")
		return line((meal(week) if index == MARKET else key)+"Bought")
	for at in range(week-4,0,-4):
		var prior := choice(M.local_card(index,at),at,"")
		if prior != "": return M.line(M.local_card(index,at)+prior+"Again")
		if bought(index,at): return line(key+"Return")
		if walked(key,at): return M.line(key+"Walk")
	return line(key+"First")
