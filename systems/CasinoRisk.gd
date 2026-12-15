extends RefCounted
## One limit per open calendar week, shared across games and returns, even after loading.
## Store the wager history as a fixed-size summary. Stake and net include all hands
## of a split and all side bets. Baccarat net already excludes outstanding commission.
const KEY := "casino_evening"
const CREDIT := "casino_recent_credit"
const RECOVERY_SCENES := ["recovery_first_week", "recovery_relapse_test", "recovery_one_month_clean"]


static func recovering(flags: Dictionary) -> bool:
	return not flags.get("relapsed", false) and (flags.get("in_recovery_started", false) \
		or flags.get("recovery_holding", false) or flags.get("recovery_proven", false) \
		or flags.get("beat_addiction", false) or flags.get("recovery_week_passed", false))


static func played(flags: Dictionary, week: int) -> void:
	if not recovering(flags):
		return
	flags["relapsed"] = true
	flags["recovery_broken_week"] = week
	for k in ["recovery_proven", "recovery_holding", "beat_addiction", "recovery_complete"]:
		flags.erase(k)


static func note_credit(flags: Dictionary, week: int, amount: int) -> void:
	var previous: Dictionary = flags.get(CREDIT, {})
	var carry := int(previous.get("amount", 0)) if previous.get("week") == week else 0
	flags[CREDIT] = {"week": week, "amount": carry + amount}


static func fresh(week: int, cash: int, limit: int, assets: int) -> Dictionary:
	return {"week": week, "limit": limit, "cash": cash, "assets": maxi(1, assets),
		"net": 0, "peak_loss": 0, "hands": 0, "visits": 0, "last_loss": 0,
		"chases": 0, "over": 0, "bills": false, "credit": false, "charged": 0}


static func is_chase(last_loss: int, stake: int) -> bool:
	return last_loss > 0 and stake >= last_loss * 2


static func race_pressure(last_loss: int, stake: int, trifecta: bool) -> int:
	return 3 + (2 if trifecta else 0) + (8 if is_chase(last_loss, stake) else 0)


static func settle(row: Dictionary, stake: int, net: int, first: bool, bills: bool, credit: bool, over: bool) -> int:
	if first:
		row.visits += 1
	row.hands += 1
	row.net += net
	row.peak_loss = maxi(int(row.peak_loss), -int(row.net))
	if is_chase(int(row.last_loss), stake):
		row.chases += 1
	row.last_loss = stake if net < 0 else 0
	if over:
		row.over += 1
	row.bills = row.bills or bills
	row.credit = row.credit or credit
	# Only charge the change. Going back to the lobby cannot erase losses or
	# multiply a visit charge. Ordinary pushes and small losses have no flat fee.
	var share := float(row.peak_loss) / float(row.assets)
	var financial := mini(30, floori(share * 60.0))
	var duration := mini(8, int(row.hands) / 20) + mini(3, int(row.visits) / 4)
	var pressure := mini(18, int(row.chases) * 4) + mini(24, int(row.over) * 8)
	var total := financial + duration + pressure + (15 if row.bills else 0) + (20 if row.credit else 0)
	var delta := maxi(0, total - int(row.charged))
	row.charged = total
	return delta
