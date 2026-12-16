extends RefCounted

const WORDS := preload("res://locale/living_plan.json")
const BOOK := "living_weeks"
const COST := [70000, 132000, 196000, 0]
const HEALTH := [0, 1, 2, -2]
const STRAIN := [1, 0, -2, 3]


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func won(value: int) -> String:
	return LocaleManager.format_whole_won(value)


# Match the single net pay/rent settlement, including a prorated first wage.
# Negative cash is arrears. Unpaid shifts, investments and asset sales are
# deliberately absent, and future salary cannot be spent ahead of its deposit.
static func figures(cash: int, rent: int, interest: int, pay: float, weeks: int) -> Dictionary:
	var net := roundi(GameState.settle_cash(pay - rent))
	var after := cash + net - interest
	var free := maxi(0, mini(cash, after))
	return {"cash": maxi(0, cash), "debt": maxi(0, -cash), "due": rent + interest,
		"income": net + rent, "left": after, "week": floori(float(free) / maxi(1, weeks))}


static func price(index: int) -> int:
	return int(COST[index] * 1.5) if GameState.turn == 2 else int(COST[index])


const WORK := "field_shifts"
const COPY := preload("res://locale/first_shifts.json")
const WEEKLY := 50000
const SHORT_PAY := 40000
const EXTRA_PAY := 120000
const COVER_PAY := 70000
const MAX_SHIFTS := 5
const COVER := "dispatch_cover"
const REQUESTS := "dispatch_requests"
const PIECES := {"base": 5, "relief": 9, "intro": 7, "dock": 10, "night": 24, "extra": 14, "regular": 12, "cover": 9, "store": 8, "day": 10, "early": 4, "delivery": 4}
# Only finished, error-free shifts qualify. Old receipts remain valid as-is.
const BASE_WORK := "warehouse_basics"
const CLEAN_REQUIRED := 3
const CREW := preload("res://systems/DispatchCrew.gd")
const CERTIFIED := [0, 6, 12, 24, 48]
const PREMIUM := [0, 5000, 10000, 16000, 24000]
const PATHS := preload("res://systems/LifePaths.gd")
const EVENINGS := preload("res://systems/LifeDecisions.gd")
const BATCH := {"base": 3, "relief": 5, "dock": 6, "night": 9, "extra": 7, "regular": 6, "cover": 5, "store": 5, "day": 7, "early": 2, "delivery": 2}
# The regular weekly routine already grants recovery and charges its base
# shift. A salaried worker gives up evenings in addition to that routine.
const REST := [2, 2, 1, 1, 1, 0]
const OVERTIME := [0, -1, -2, -3, -5, -7]
const STRAIN_GIG := [0, 0, 0, 1, 1, 1]
const STRAIN_STAFF := [0, 1, 2, 3, 5, 7]
const GIGS := ["cover", "store", "delivery", "duty", "day", "early"]
const CHECK_BONUS := 6000


static func jobs() -> Array:
	var options := ["cover", "store", "delivery"]
	if on_staff():
		options.append("duty")
	options.append("day")
	return options


# Only an evening the player actually spent can displace the last full shift.
# No dated booking, unresolved offer or old dinner may take away an option.
static func evening(week: int) -> String:
	var prep: Dictionary = GameState.flags.get("hanbit_fieldwork", {})
	if int(prep.get("study_week", -1)) == week:
		return "study"
	var reads: Dictionary = GameState.flags.get("full_story_flow_preview", {}).get("read_receipts", {})
	for row in reads.get(str(week), []):
		if row.get("event_id") == "arc_daeun_02_regular" and int(row.get("choice_index", -1)) in [0, 2]:
			return "dinner"
	return ""


static func available(week: int, number: int) -> Array:
	if number == MAX_SHIFTS and not evening(week).is_empty():
		return ["early"]
	return jobs()


static func passes() -> int:
	return int(GameState.flags.get("hanbit_fieldwork", {}).get("passes", 0))


static func trade(kind: String) -> String:
	if kind == "day":
		return "store"
	return kind if kind in ["store", "delivery", "duty"] else "cover"


# The receipt is rendered before MainGame records this shift. Pass its result
# only when quoting the next load. Do not grant progress on an offer or retry.
static func practice(kind: String, pending := "", errors := 0) -> Dictionary:
	var job := trade(kind)
	var clean := 0
	var last_bad := false
	var seen := false
	if pending != "" and trade(pending) == job:
		last_bad = errors > 0
		seen = true
		clean = int(not last_bad)
	var covers: Dictionary = GameState.flags.get(COVER, {})
	var basics: Dictionary = GameState.flags.get(BASE_WORK, {})
	var named: Dictionary = GameState.flags.get(WORK, {})
	for week in range(GameState.turn, 0, -1):
		var key := str(week)
		var rows: Array = covers.get(key, []).duplicate()
		rows.reverse()
		if named.has(key):
			rows.append(named[key])
		if basics.has(key):
			rows.append(basics[key])
		for row in rows:
			if trade(str(row.get("kind", "cover"))) != job:
				continue
			var bad: bool = row.get("returns", 1) != 0
			if not seen:
				last_bad = bad
				seen = true
			if not bad:
				clean += 1
				if clean >= CERTIFIED.back():
					return {"clean": clean, "recheck": last_bad}
	return {"clean": clean, "recheck": last_bad and clean >= CLEAN_REQUIRED}


# The calendar opens a job. A worker qualifies in that trade, even when
# the first day on the job comes late in a run. Quotes can include the
# just-finished shift, which is not in the ledger until clock-out.
static func grade(kind: String, pending := "", errors := 0) -> int:
	if GameState.turn < 49 or (not CREW.accepts(kind) and kind != "duty"):
		return 0
	var clean: int = practice(kind, pending, errors).clean
	var level := mini(4, (GameState.turn - 1) / 48)
	while level > 0 and clean < CERTIFIED[level]:
		level -= 1
	return level


static func trained(kind: String) -> bool:
	if trade(kind) not in ["store", "cover"]:
		return false
	var receipts: Dictionary = GameState.flags.get("career_decisions", {})
	return receipts.get("scan", {}).get("pick", -1) == 0 or receipts.get("dock_help", {}).get("pick", -1) == 0


static func premium(kind: String, level: int, errors: int) -> int:
	if level <= 0 or (not CREW.accepts(kind) and kind != "duty"):
		return 0
	var extra: int = PREMIUM[level] + PATHS.margin(kind, level) + (2000 if trained(kind) else 0)
	return extra * maxi(0, 2 - errors) / 2


static func load_size(kind: String, passed: int, pending := "", errors := 0) -> int:
	if kind == "duty":
		return 3 + rank_for(passed)
	if BATCH.has(kind):
		var progress := practice(kind, pending, errors)
		if progress.clean >= CLEAN_REQUIRED:
			var batch := int(BATCH[kind])
			if kind == "delivery":
				var level := grade(kind, pending, errors)
				if level > 0:
					# A navigation miss already costs part of the premium.
					# Adding another stop compounds that miss on the next run.
					return batch + int(level >= 2) + int(level >= 4)
			return batch + int(progress.recheck)
	return int(PIECES.get(kind, 0))


static func wage(kind: String, passed: int, correct := 0) -> int:
	if kind == "early":
		return SHORT_PAY
	return base_pay(rank_for(passed)) + correct * CHECK_BONUS if kind == "duty" else COVER_PAY


static func quote_pay(kind: String, passed: int, pending := "", errors := 0) -> String:
	var minimum := won(wage(kind, passed))
	if kind == "duty":
		return minimum + " – " + won(wage(kind, passed, load_size(kind, passed)) + premium(kind, grade(kind, pending, errors), 0))
	var bonus := premium(kind, grade(kind, pending, errors), 0)
	return minimum + " – " + won(wage(kind, passed) + bonus) if bonus > 0 else minimum


static func phrase(key: String) -> String:
	return COPY.data[key][LocaleManager.language]


# Older saves paid ahead at W2 (three weeks), then on odd weeks (two).
# Never charge a covered week again, including after resuming mid-month.
static func basic_cost(week: int) -> int:
	if week <= 1:
		return 0
	var first := 2 if week <= 4 else (week - 1) / 2 * 2 + 1
	var history: Dictionary = GameState.flags.get(BOOK, {})
	var prior: Dictionary = history.get(str(first), {})
	if prior.has("food") or history.get(str(week), {}).has("settled"):
		return 0
	return WEEKLY


static func position(cost := 0) -> Dictionary:
	var weeks: int = 4 - (GameState.turn - 1) % 4
	var view := figures(roundi(GameState.money) - maxi(0, cost), roundi(GameState.get_housing_expense()),
		roundi(GameState.get_monthly_loan_interest()), GameState.get_monthly_payable_income(), weeks)
	view["grant"] = roundi(GameState.pending_initial_settlement_subsidy())
	view.left += view.grant
	view["reserve"] = 0
	for week in range(GameState.turn, GameState.turn + weeks):
		view.reserve += basic_cost(week)
	view["available"] = maxi(0, mini(view.cash, view.left))
	view["free"] = maxi(0, view.available - view.reserve)
	view["shortfall"] = maxi(0, view.reserve - view.left)
	view["gap"] = maxi(0, view.reserve + view.debt - view.cash)
	view["week"] = weekly_limit(view, weeks)
	return view


# A cash comparison, not position(): no future wages, food or loan interest.
# Negative cash already includes the overdue amount. Never count it twice.
static func rent_now(cash: int, rent: int) -> Dictionary:
	if rent <= 0: return {}
	var left := cash - rent
	return {"rent": rent, "left": left, "basis": "rent_arrears" if cash < 0 else "rent_basis",
		"label": "rent_need" if left < 0 else ("rent_exact" if left == 0 else "rent_left")}


# Match apply_effects in authored order. Weekly recovery, meals and routine
# costs happen separately and must not be promised by the choice preview.
static func immediate_body(effects: Dictionary, hp: int, mind: int) -> Dictionary:
	const Bands := preload("res://systems/BodyBandScenes.gd")
	var body := hp
	var mood := mind
	for key in effects:
		match key:
			"health": body = clampi(body + int(effects[key]), 0, 100)
			"mental": mood = clampi(mood + int(effects[key]), 0, 100)
			"stress": mood = clampi(mood - int(effects[key]), 0, 100)
	var risks := {}
	if body < hp and Bands.band_of(body) == Bands.BAND_COLLAPSE:
		risks["hp"] = "push_risk"
	if mood < mind and Bands.band_of(mood) == Bands.BAND_COLLAPSE:
		risks["mind"] = "mind_risk"
	# Keep the original primary warning for readers that accept one reason.
	return {"health": body, "mental": mood, "risks": risks,
		"risk": risks.get("hp", risks.get("mind", "")),
		"pay": maxi(0, roundi(GameState.settle_cash(float(effects.get("money", 0)))))}


static func choice_note(choice: Dictionary) -> Dictionary:
	if choice.has("market_buy") or choice.has("housing_upgrade") or choice.has("opportunity"):
		return {}
	var cost: int = -roundi(GameState.settle_cash(float(choice.get("effects", {}).get("money", 0))))
	if cost <= 0: return {}
	var view := position(cost)
	var missing := maxi(view.shortfall, view.gap)
	return {"cost": cost, "caption": phrase("short" if missing else "after"), "left": -missing if missing else view.free}


static func extra_due(week: int) -> bool:
	return (week in [2, 6] and GameState.flags.get("extra_dispatch_pair", false) == true) \
		or (week in [17, 33] and int(GameState.flags.get("hanbit_fieldwork", {}).get("dispatch_week", 0)) == week)


static func shift_record(week: int) -> Dictionary:
	return GameState.flags.get(WORK, {}).get(str(week), {})


static func record_shift(week: int, kind: String, sorted_count: int, returns: int) -> bool:
	if kind == "extra" and not extra_due(week):
		return false
	if week != GameState.turn or not PIECES.has(kind) or sorted_count != load_size(kind, passes()) or returns < 0:
		return false
	if cover_count(week) + int(GameState.flags.get(BASE_WORK, {}).has(str(week))) >= MAX_SHIFTS:
		return false
	if kind in GIGS or not shift_record(week).is_empty() or GameState.flags.get(BOOK, {}).get(str(week), {}).get("settled", false):
		return false
	var ledger := BASE_WORK if kind == "base" else WORK
	var history: Dictionary = GameState.flags.get(ledger, {})
	if history.has(str(week)):
		return false
	var level := grade(kind)
	history[str(week)] = {"kind": kind, "sorted": sorted_count, "returns": returns,
		"grade": level, "premium": premium(kind, level, returns)}
	GameState.flags[ledger] = history
	return true


# A request is reversible and never pays. Only the current week's completed
# loads are eligible at closing. Calendar keys survive save/load and rollover.
static func request_kind(week: int) -> String:
	var value: Variant = GameState.flags.get(REQUESTS, {}).get(str(week), "")
	if value is bool:
		return "cover" if value else "" # First-shift prototype
	return value if value is String and value in GIGS and value != "early" else ""


static func requested(week: int) -> bool:
	return not request_kind(week).is_empty()


static func toggle_request(week: int, kind := "cover") -> void:
	if week < GameState.turn or week >= GameState.turn + 4 or week > GameState.RUN_TURN_LIMIT \
			or kind not in jobs() or GameState.flags.get(BOOK, {}).has(str(week)) or cover_count(week) > 0:
		return
	var plans: Dictionary = GameState.flags.get(REQUESTS, {})
	if request_kind(week) == kind:
		plans.erase(str(week))
	else:
		plans[str(week)] = kind
	GameState.flags[REQUESTS] = plans


static func cover_count(week: int) -> int:
	return GameState.flags.get(COVER, {}).get(str(week), []).size()


static func cover_pay(week: int) -> int:
	var total := 0
	for shift in GameState.flags.get(COVER, {}).get(str(week), []):
		total += int(shift.get("pay", COVER_PAY))
	return total


# The caller owns scheduled slots. This ledger owns completed optional work
# and derives pay again from validated quantities, never from a UI amount.
static func add_cover(week: int, booked: int, count: int, returns: int, kind := "cover", correct := 0) -> bool:
	var done := int(GameState.flags.get(BASE_WORK, {}).has(str(week))) + int(not shift_record(week).is_empty())
	var number := maxi(done, booked) + cover_count(week) + 1
	if week != GameState.turn or booked < 0 or number > MAX_SHIFTS \
			or kind not in available(week, number) or returns < 0 or count != load_size(kind, passes()) \
			or GameState.flags.get(BOOK, {}).has(str(week)):
		return false
	if kind == "duty":
		if correct < 0 or correct > count or returns < count - correct or (correct == count and returns > 0):
			return false
	elif correct != 0:
		return false
	var book: Dictionary = GameState.flags.get(COVER, {})
	var rows: Array = book.get(str(week), [])
	var level := grade(kind)
	var bonus := premium(kind, level, returns)
	var entry := {"kind": kind, "sorted": count, "returns": returns, "grade": level,
		"premium": bonus, "pay": wage(kind, passes(), correct) + bonus}
	if kind == "duty":
		entry["correct"] = correct
		if correct >= count - 1:
			GameState.flags.hanbit_fieldwork["passes"] = passes() + 1
	rows.append(entry)
	book[str(week)] = rows
	GameState.flags[COVER] = book
	return true


# Packed loads prove which shifts started with the shortcut. A third clean
# finish never discounts its own effort retroactively. A spot check still
# has fewer items than the original load. Office checks use the earned rank.
static func effort(kind: String, quantity: int) -> Vector2i:
	var skilled: bool = (quantity > 0 and quantity < int(PIECES.get(kind, 0))) or (kind == "delivery" and grade(kind) > 0)
	match kind:
		"early": return Vector2i(1, 0)
		"night", "extra": return Vector2i(3 if skilled else 4, 2)
		"day": return Vector2i(0, 1 if skilled else 2)
		"store": return Vector2i(1, 2 if skilled else 3)
		"delivery": return Vector2i(1 if skilled else 2, 1)
		"duty": return Vector2i(0, 2 if quantity > 3 else 3)
		_: return Vector2i(2 if skilled else 3, 0)


static func week_effort(week: int, worked: int, pending: Array) -> Vector2i:
	var key := str(week)
	var rows: Array = GameState.flags.get(COVER, {}).get(key, []).duplicate()
	for book in [BASE_WORK, WORK]:
		var shift: Dictionary = GameState.flags.get(book, {}).get(key, {})
		if not shift.is_empty():
			rows.append(shift)
	rows.append_array(pending)
	# Older calendar saves need not have an itemized base shift.
	var load := effort("base", 0) * maxi(0, worked - rows.size())
	for row in rows:
		load += effort(str(row.get("kind", "cover")), int(row.get("sorted", 0)))
	return load


static func workload(week: int, worked: int, short: bool, pending: Array = []) -> Dictionary:
	var employed := not GameState.current_job.is_empty()
	var shifts := clampi(worked, 0, MAX_SHIFTS)
	var load := week_effort(week, shifts, pending)
	var hp := int(OVERTIME[shifts] if employed else REST[shifts])
	var stress := int(STRAIN_STAFF[shifts] if employed else STRAIN_GIG[shifts])
	hp -= int(load.x >= 9) + int(load.x >= 12)
	stress += int(load.y >= 4) + int(load.y >= 6) + int(load.y >= 8) + int(load.y >= 11)
	var duty := preload("res://systems/CareerYears.gd").pressure(week)
	duty += EVENINGS.burden(week)
	hp -= duty.x
	stress += duty.y
	var streak := 0
	if short:
		var prior: Dictionary = GameState.flags.get(BOOK, {}).get(str(week - 1), {})
		streak = 1 + int(prior.get("streak", int(prior.get("short", false))))
		hp = mini(hp, 0) - mini(streak, 5)
		stress += mini(1 + streak, 6)
		if streak >= 2:
			# Older saves have already seen the missed-meal scene.
			var legacy := "meal" if GameState.flags.has("first_meal_shortage") else ""
			match GameState.flags.get("short_week_plan", legacy):
				"meal": hp += 1
				"walk": stress -= 2
	return {"health": hp, "stress": stress, "streak": streak}


# Estimate the cash left after reserving all remaining basics, even if they
# cannot be paid. Health covers this week only. Do not draw a random event.
static func forecast(worked: int, earnings: int, routine: Dictionary = {}, pending: Array = []) -> Dictionary:
	var week := int(GameState.turn)
	var view := position()
	var available: int = earnings + int(routine.get("money", 0))
	var short := basic_cost(week) > maxi(0, roundi(GameState.money) + available)
	var impact := workload(week, worked, short, pending)
	var health: int = clampi(int(GameState.health) + int(routine.get("health", 0)), 0, 100)
	health = clampi(health + int(impact.health), 0, 100)
	var tide := preload("res://systems/BodyTide.gd").take_week(GameState.flags.duplicate(), week, GameState.event_log)
	health = clampi(health + tide, 0, 100)
	if week % 4 == 0:
		health = clampi(health + int(GameState.get_difficulty_data().get("pressure_health", -2)), 0, 100)
	var mental: int = clampi(int(GameState.mental) + int(routine.get("mental", 0)), 0, 100)
	# Include known month-end pressures in the safety check. Optional or
	# random relief (promotion, relationship, etc.) must not be assumed.
	if week % 4 == 0:
		var job: Dictionary = GameState.current_job
		if not job.is_empty():
			mental -= int(job.get("stress_per_month", 6)) / 2
		mental += int(GameState.get_difficulty_data().get("pressure_mental", -3))
		mental -= 2 if GameState.housing == "gosiwon" else 0
		mental -= 2 if GameState.monthly_income == 0 else 0
		mental -= int(GameState.get_monthly_loan_interest() > 0)
		var cash := int(view.left) + available - mini(basic_cost(week), maxi(0, roundi(GameState.money) + available))
		mental -= 4 if cash < 0 else (2 if cash < view.due else (1 if cash < 3 * view.due else 0))
	return {"health": health, "left": int(view.left) - int(view.reserve) + available,
		"short": short, "stress": impact.stress, "risk": health <= 0 or mental <= int(impact.stress)}


static func scheduled_bonus(week: int) -> int:
	var base: Dictionary = GameState.flags.get(BASE_WORK, {}).get(str(week), {})
	return int(base.get("premium", 0)) + int(shift_record(week).get("premium", 0)) + CREW.paid(week)


# The routine owner already paid standing and named W3/W8 shifts.
static func settle_week(week: int, scheduled := 0) -> Dictionary:
	var history: Dictionary = GameState.flags.get(BOOK, {})
	if week != GameState.turn or history.has(str(week)):
		return {}
	var shift := shift_record(week)
	var extra: int = EXTRA_PAY if (week in [2, 6] or extra_due(week)) and shift.get("kind") == "extra" else 0
	var covers := cover_count(week)
	extra += cover_pay(week) + scheduled_bonus(week)
	var due_now := basic_cost(week)
	var paid := mini(due_now, maxi(0, roundi(GameState.money) + extra))
	var skipped := paid < due_now
	var row: Dictionary = {"settled": true, "action": shift.get("kind", ""), "cost": paid, "earned": extra, "short": skipped}
	row["covers"] = covers
	if CREW.has_run(week):
		row["dispatch"] = CREW.paid(week)
	row["premium"] = scheduled_bonus(week) - CREW.paid(week)
	for item in GameState.flags.get(COVER, {}).get(str(week), []):
		row.premium += int(item.get("premium", 0))
	var recorded := int(not shift.is_empty()) + int(GameState.flags.get(BASE_WORK, {}).has(str(week)))
	var worked := maxi(scheduled, recorded) + covers
	var impact := workload(week, worked, skipped)
	if PATHS.working():
		var active: Array = GameState.flags.get(COVER, {}).get(str(week), []).duplicate()
		active.append(GameState.flags.get(BASE_WORK, {}).get(str(week), {}))
		active.append(shift)
		var margin := 0
		for item in active:
			margin += PATHS.margin(item.get("kind",""), item.get("grade",0)) * maxi(0,2-int(item.get("returns",0))) / 2
		row["margin"] = margin
	row["worked"] = worked
	row["appearance"] = ImageRegistry.get_player_context_portrait_id(week)
	row.merge(impact)
	history[str(week)] = row
	GameState.flags[BOOK] = history
	GameState.flags.get(REQUESTS, {}).erase(str(week))
	if extra != paid:
		GameState.add_settled_cash(extra - paid)
	GameState.modify_stat("health", impact.health)
	GameState.modify_hidden_stat("stress", impact.stress)
	return row


# Living costs are paid before payday. A future wage can cover rent on
# settlement day, but it cannot cover food in the meantime.
static func weekly_limit(view: Dictionary, weeks: int) -> int:
	var liquid := maxi(0, mini(view.cash, view.left) - int(view.reserve))
	return floori(float(liquid) / maxi(1, weeks))


static func balance(view: Dictionary, extra := 0) -> String:
	var net: int = view.left - view.reserve + extra
	return line("short" if net < 0 else "left") + "  " + won(absi(net))


static func cash_label(view: Dictionary) -> String:
	return line("owed" if view.debt else "cash") + "  " + won(view.debt if view.debt else view.cash)


static func summary(view: Dictionary) -> String:
	var parts := PackedStringArray([cash_label(view)])
	if not view.grant or view.income:
		parts.append(line("income") + "  " + won(view.income))
	if view.grant:
		parts.append(line("grant") + "  " + won(view.grant))
	parts.append(line("due") + "  " + won(view.due))
	return "     ".join(parts)


static func status(view: Dictionary) -> String:
	var provision := (line("reserve") % won(view.reserve) + "    ") if view.reserve > 0 else ""
	return provision + balance(view) + "     " + line("week") + "  " + won(view.week)


static func due(turn: int) -> bool:
	return (turn == 2 or turn >= 5 and turn % 2 == 1) and not GameState.flags.get(BOOK, {}).has(str(turn))


static func apply(turn: int, food: int, action: String, result: Array) -> void:
	if not due(turn) or turn != GameState.turn or food not in range(4) or price(food) > GameState.get_available_cash():
		return
	var earned := 0
	var stress: int = STRAIN[food]
	var health: int = HEALTH[food]
	var quality := -1
	match action:
		"store", "delivery", "duty":
			if action == "duty":
				quality = int(result[3])
			earned = int(result[0])
			stress += int(result[1])
			health += int(result[2])
		"apply", "practice":
			stress += int(result[0])
			quality = int(result[1])
		"rest":
			health += 2
			stress -= 3
		_: return
	var book: Dictionary = GameState.flags.get(BOOK, {})
	book[str(turn)] = {"action": action, "food": food, "cost": price(food), "earned": earned, "quality": quality}
	GameState.flags[BOOK] = book
	GameState.add_settled_cash(earned - price(food))
	GameState.modify_stat("health", health)
	GameState.modify_stat("stress", stress)


static func totals(from_week: int, to_week: int) -> Dictionary:
	var book: Dictionary = GameState.flags.get(BOOK, {})
	var result := {"earned": 0, "cost": 0}
	for week in range(from_week, to_week + 1):
		var entry: Dictionary = book.get(str(week), {})
		for key in result:
			result[key] += int(entry.get(key, 0))
	return result


# Paid inventory work is available only to a player who actually accepted
# this contract and still works there. A different job_03 is not Hanbit.
static func on_staff() -> bool:
	return GameState.flags.get("hanbit_fieldwork", {}).has("started") and GameState.current_job.get("id", "") == "job_03" and GameState.flags.hanbit_fieldwork.started == GameState.flags.get("job_started_turn", -1)


static func rank_for(passes: int) -> int:
	return int(passes >= 2) + int(passes >= 6) + int(passes >= 12)


static func base_pay(rank: int) -> int:
	return 48000 + rank * 12000


static func work_sheet(week: int, rank: int, serial := 0, level := 0) -> Array:
	# Shuffle the set locally. Looking at a slip cannot reroll the market.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711 * week + rank + 821 * serial
	var pool := [0, 1, 2, 5]
	if rank >= 1:
		pool.append_array([3, 4])
	if rank >= 2:
		pool.append_array([6, 7])
	var slips := []
	for i in range(3 + rank):
		var kind: int = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var a := rng.randi_range(18, 42) + 12 * rank
		var b := rng.randi_range(2, 9)
		var c := rng.randi_range(1, 7)
		var total := 0
		var formula := ""
		var threshold := false
		match kind:
			0:
				total = a + b - c
				formula = "%d + %d − %d" % [a, b, c]
			1, 5, 7:
				total = a - b - c
				formula = "%d − %d − %d" % [a, b, c]
			2:
				a = rng.randi_range(3, 9 + rank)
				total = a * b + c
				formula = "%d × %d + %d" % [a, b, c]
			3:
				b += 6
				c += 3
				a = b + c + rng.randi_range(6, 18)
				total = a - b - c
				formula = "%d − %d − %d" % [a, b, c]
				threshold = true
			4:
				c += 5
				total = ceili(float(a + b) / c)
				formula = "⌈(%d + %d) ÷ %d⌉" % [a, b, c]
				threshold = true
			6:
				a = rng.randi_range(5, 19)
				b = rng.randi_range(2, 3)
				total = a * b - c
				formula = "%d × %d − %d" % [a, b, c]
				threshold = true
		var right := rng.randi_range(0, 1) == 0
		var printed := total
		if kind == 3:
			printed += rng.randi_range(-2, 0) if right else rng.randi_range(1, 3)
		elif threshold:
			printed += rng.randi_range(0, 1) if right else -1
		elif not right:
			printed += 1 if rng.randi_range(0, 1) == 0 else -1
		slips.append({"text": line("desk%d" % kind) % [a, b, c, printed],
			"accept": right, "proof": formula + " = " + str(total), "kind": kind})
	# The second slip tests this year's new rule. Earlier checks return
	# later in the stack, within the existing rank's paid sheet count.
	for i in mini(level, slips.size() - 1):
		var step := level - i
		var a := rng.randi_range(4, 13)
		var b := rng.randi_range(3, 9)
		var c := rng.randi_range(2, 7)
		var answers := [0, a * b - c, ceili(float(a) / b) + c, maxi(a, b) + c, ceili(float(a * b) / c)]
		var expressions := ["", "%d × %d − %d", "⌈%d ÷ %d⌉ + %d", "max(%d, %d) + %d", "⌈%d × %d ÷ %d⌉"]
		var offset := rng.randi_range(-1, 1)
		slips[i + 1] = {"text": CREW.word("slip%d" % step) % [a, b, c, answers[step] + offset],
			"proof": (expressions[step] % [a, b, c]) + " = " + str(answers[step]),
			"accept": offset == 0, "kind": 7 + step, "audit": step}
	return slips
