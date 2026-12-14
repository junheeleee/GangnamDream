extends RefCounted
## Receipt-side excursions. Calendar and economy belong to the run. Only the
## best challenge scores and postcard belong to the cross-run collection.
const K := preload("res://systems/EveningKeepsakes.gd")
const TEXT := preload("res://locale/seoul.json")
const IDS := ["river","atelier","market","tower"]
const BG := ["hangang_riverside","trip_seongsu","trip_myeongdong","gangnam_night"]
const SOUNDS := ["hangang","street","street","street"]
const PRICES := [4500,12000,3500,6500]
const MARKS := [Vector2(.466,.657),Vector2(.787,.335),Vector2(.323,.191),Vector2(.679,.799)]
const BOOK := "seoul_receipts"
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


static func record(index: int, tier: int, score: int) -> bool:
	if index < 0 or index >= IDS.size() or tier < 0 or tier > 2 or tier > rank_count(index) or score < 0 or score > 100: return false
	if score <= best(index,tier): return true
	var next := K.state().duplicate(true)
	if not next.get(RANK) is Dictionary: next[RANK] = {}
	next[RANK][IDS[index]+str(tier)] = score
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
		if bought(index,at): count += 1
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


static func purchase(index: int, week: int, dish := "") -> bool:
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
	next[str(week)] = row
	return K.pay(BOOK,next,amount)
