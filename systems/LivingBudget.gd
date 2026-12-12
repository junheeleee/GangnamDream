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


static func position(cost := -1) -> Dictionary:
	var view := figures(roundi(GameState.money) - maxi(0, cost), roundi(GameState.get_housing_expense()),
		roundi(GameState.get_monthly_loan_interest()), GameState.get_monthly_payable_income(),
		4 - (GameState.turn - 1) % 4)
	view["grant"] = roundi(GameState.pending_initial_settlement_subsidy())
	view.left += view.grant
	var later := 0
	var turn: int = GameState.turn
	for at_week in range(turn + (1 if cost >= 0 else 0), turn + 4 - (turn - 1) % 4):
		if due(at_week):
			later += int(COST[0] * 1.5) if at_week == 2 else int(COST[0])
	view["reserve"] = later
	view["week"] = weekly_limit(view, 4 - (turn - 1) % 4)
	return view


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


static func work_sheet(week: int, rank: int) -> Array:
	# Shuffle the set locally. Looking at a slip cannot reroll the market.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711 * week + rank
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
	return slips


static func check_shift(parent: Node, week: int) -> Array:
	var work: Dictionary = GameState.flags.hanbit_fieldwork
	var passes := int(work.get("passes", 0))
	var rank := rank_for(passes)
	var slips := work_sheet(week, rank)
	var correct := 0
	var last := line("duty_begin") if not work.has("passes") else ""
	for i in slips.size():
		var row: Dictionary = slips[i]
		var screen := preload("res://scenes/fx/YearOneReading.gd").new()
		parent.add_child(screen)
		screen.set_meta("handover", i)
		screen.choices.assign([line("approve"), line("review")])
		var heading := line("duty%d" % rank) + "    %d / %d" % [i + 1, slips.size()]
		screen.present((last + "\n\n" + heading + "\n" + row.text).strip_edges(), "office_night")
		await screen.finished
		var ok: bool = (screen.selected_option == 0) == row.accept
		correct += int(ok)
		last = line(("clear" if row.accept else "catch") if ok else "miss") + "\n" + line("proof") + "    " + row.proof
	passes += int(correct >= slips.size() - 1)
	work["passes"] = passes
	var amount := base_pay(rank) + correct * 6000
	var note := line("accuracy") % [correct, slips.size(), won(amount)]
	var next := rank_for(passes)
	if next != rank:
		note += "\n" + line("promote") % line("duty%d" % next)
	else:
		note += "\n" + line("perfect" if correct == slips.size() else "late")
	var close := preload("res://scenes/fx/YearOneReading.gd").new()
	parent.add_child(close)
	close.present(last + "\n\n" + note, "office_night")
	await close.finished
	return [amount, slips.size() - correct, -1, correct]
