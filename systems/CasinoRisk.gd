extends RefCounted
## One limit per open calendar week, shared across games and returns, even after loading.
## Keep one bounded weekly summary per venue. Compare opening stakes only.
## Net includes all split hands, doubles, side bets and outstanding commission.
const KEY := "casino_evening"
const TRACK := "track_evening"
const CLUB := "holdem_evening"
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


static func credit_at_risk(after: int) -> bool:
	var recent: Dictionary = GameState.flags.get(CREDIT, {})
	return recent.get("week") == GameState.turn and after < mini(int(recent.get("amount", 0)), roundi(GameState.get_loan_total()))


# Only a settled result can change the lifetime high. Do not run ending checks
# while the table still owns the controls or credit the wallet a second time.
static func remember_peak(assets: float) -> void:
	GameState.peak_asset = maxf(GameState.peak_asset, assets)


static func evening(key: String) -> Dictionary:
	var row: Dictionary = GameState.flags.get(key, {})
	if row.get("week") != GameState.turn:
		row = fresh(GameState.turn, roundi(GameState.money), 0, roundi(GameState.get_total_asset_value()))
		GameState.flags[key] = row
	return row


# Race and poker have no player-set casino limit. Use the actual cash exposed
# at the time of commitment, not the ticket payout or the entire poker stack.
static func settle_outside(row: Dictionary, opening: int, net: int, first: bool, exposed_cash: int) -> void:
	var bills := exposed_cash < roundi(GameState.get_monthly_required_cash())
	var delta := settle(row, opening, net, first, bills, credit_at_risk(exposed_cash), false)
	if delta > 0:
		GameState.modify_hidden_stat("addiction_tendency", delta)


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
