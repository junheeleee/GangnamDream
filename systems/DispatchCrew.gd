extends RefCounted
## A dispatch is attached to a real shift. Quotes are pure, including on
## W48 resumes. No personal money is spent. Only LivingBudget pays cash.
const COPY := preload("res://locale/dispatch_crew.json")
const KEY := "neighborhood_dispatch"
const GIGS := ["base", "cover", "store", "day", "delivery", "regular"]
const INVEST := [0, 6000, 15000, 30000, 48000, 70000]


static func word(id: String) -> String:
	return COPY.data[id][LocaleManager.language]


static func accepts(kind: String) -> bool:
	return kind in GIGS


static func state() -> Dictionary:
	return GameState.flags.get(KEY, {})


static func has_run(week: int) -> bool:
	return int(state().get("week", -1)) == week


static func paid(week: int) -> int:
	return int(state().get("cash", 0)) if has_run(week) else 0


static func available(week: int, kind: String) -> bool:
	return accepts(kind) and week == GameState.turn and week >= 2 and week <= 240 \
		and int(state().get("week", 0)) < week and not GameState.flags.get("living_weeks", {}).has(str(week))


static func offer(week: int, kind: String) -> Dictionary:
	var old := state()
	var year := 1 + (week - 1) / 48
	var unit := year * 100
	var rng := RandomNumberGenerator.new()
	rng.seed = week * 131 + 1009
	var cart := int(old.get("cart", 0))
	var signboard := int(old.get("signboard", 0))
	var level := cart + signboard
	var need := []
	var price := []
	var partner := rng.randi_range(0, 2)
	var due := int(old.get("contract", -1))
	# The offers are fixed for the week. Choosing a different shift can
	# provide a trade advantage, never reroll an expensive customer.
	var busy := rng.randi_range(0, 2)
	var trade := 2 if kind == "delivery" else (1 if kind in ["store", "day"] else 0)
	for i in (4 if year == 5 else 3):
		var size := rng.randi_range(2, 4) + int(year >= 3) + int(year >= 4 and i == busy)
		if i == due:
			size = 4 + int(year >= 4)
		var margin := size * rng.randi_range(2, 4) + signboard + 2 * int(i == trade)
		margin += 5 * int(i == busy) + 12 * int(i == due)
		need.append(size)
		price.append(margin * unit)
	if old.is_empty() and year == 1:
		need = [2, 3, 4]
		price = [700, 800, 1300]
	# Make sure two stops always fit a new driver's truck.
	if need.min() + maxi(need[0], need[1]) > 5 + int(year >= 3):
		var light := 1 if due == 0 else 0
		need[light] = 2
		price[light] = (6 + signboard + 2 * int(light == trade)) * unit
		var second := 2 if due in [0, 1] else 1
		if need[second] > 3 + int(year >= 3):
			need[second] = 3 + int(year >= 3)
	var stock: int = 2 if old.get("stock", false) else 0
	return {"year": year, "week": week, "kind": kind, "need": need, "price": price,
		"cap": 5 + int(year >= 3) + cart + stock, "stock": stock, "cart": cart,
		"signboard": signboard, "fund": int(old.get("fund", 0)), "due": due,
		"partner": partner, "aid": (5 if int(old.get("helper", -1)) == busy else 8) * unit,
		"busy": busy, "cost": rng.randi_range(3, 9) * unit, "deposit": 5 * unit,
		"goal": INVEST[level + 1] if level < year and week < 240 else 0,
		"last": week == 240, "new": int(old.get("year", 0)) < year}


# Route mask, prepacked stock, courier, next reservation, reinvestment.
static func blank() -> Dictionary:
	return {"mask": 0, "stock": false, "help": false, "book": -1, "build": 0}


static func quote(day: Dictionary, choice: Dictionary) -> Dictionary:
	var plan := blank()
	if choice.size() != plan.size():
		return {}
	for key in plan:
		if typeof(choice.get(key)) != typeof(plan[key]):
			return {}
	var mask := int(choice.mask)
	var book := int(choice.book)
	var build := int(choice.build)
	if mask < 0 or mask >= (1 << day.need.size()) or book < -1 or book >= day.need.size() \
			or (choice.stock and (day.year < 2 or day.last)) or (choice.help and day.year < 3) \
			or (book >= 0 and (day.year < 4 or day.last)) or build < 0 or build > 2 or (build != 0 and day.goal == 0):
		return {}
	var gross := 0
	var crates := 0
	var stores := 0
	for i in day.need.size():
		if mask & (1 << i):
			crates += int(day.need[i])
			gross += int(day.price[i])
			stores += 1
	var backhaul: int = mini(day.need[3], day.need[day.partner]) if (mask & 8) and (mask & (1 << day.partner)) else 0
	var assist := 0
	if choice.help and (mask & (1 << day.busy)):
		assist = mini(3, day.need[day.busy])
	# One load cannot ride both the partner's bike and the returning truck.
	if day.partner == day.busy and backhaul:
		assist = mini(assist, day.need[day.busy] - backhaul)
	var costs: int = (day.cost if choice.stock else 0) + (day.aid if choice.help else 0) + (day.deposit if book >= 0 else 0)
	var net := gross - costs
	var invest := mini(maxi(net, 0), day.goal - day.fund) if build else 0
	var load_count := crates - backhaul - assist
	var reason := ""
	if not mask: reason = "select"
	elif load_count > day.cap: reason = "over"
	elif choice.help and assist == 0: reason = "idle"
	elif net < 0: reason = "unpaid"
	elif build and invest == 0: reason = "unpaid"
	return {"reason": reason, "load": load_count, "gross": gross, "costs": costs, "invest": invest,
		"cash": net - invest, "assist": assist, "crates": crates, "stores": stores, "link": backhaul,
		"kept": day.due >= 0 and (mask & (1 << day.due)) != 0}


# Called immediately after the matching work ledger accepts the shift.
# Both the proof and rebuilt quote must succeed before advancing the crew.
static func commit(week: int, kind: String, plan: Dictionary) -> bool:
	if not available(week, kind):
		return false
	var key := str(week)
	var ledger := "warehouse_basics" if kind == "base" else "field_shifts"
	var row: Dictionary = GameState.flags.get(ledger, {}).get(key, {})
	var covers: Array = GameState.flags.get("dispatch_cover", {}).get(key, [])
	if not covers.is_empty():
		row = covers.back()
	if row.get("kind") != kind or int(row.get("sorted", 0)) <= 0:
		return false
	var day := offer(week, kind)
	var result := quote(day, plan)
	if result.is_empty() or not result.reason.is_empty():
		return false
	var old := state()
	var fund: int = day.fund + result.invest
	var finished: bool = day.goal > 0 and fund >= day.goal
	GameState.flags[KEY] = {"week": week, "year": day.year, "cash": result.cash,
		"cart": day.cart + int(finished and plan.build == 1),
		"signboard": day.signboard + int(finished and plan.build == 2),
		"fund": 0 if finished else fund, "stock": plan.stock, "contract": plan.book,
		"helper": day.busy if plan.help else -1, "runs": int(old.get("runs", 0)) + 1,
		"links": int(old.get("links", 0)) + int(result.link > 0),
		"kept": int(old.get("kept", 0)) + int(result.kept), "total": int(old.get("total", 0)) + result.cash}
	row["crew"] = {"orders": plan.mask, "cost": result.costs, "invest": result.invest, "cash": result.cash}
	return true
