extends RefCounted
## One optional cash goal. The target is the rent the player saw when they
## chose it. Moving house or spending that money never changes that promise.
const WORDS := preload("res://locale/rent_reserve.json")

static func line(key: String) -> String:
	# The demo and ordinary rentals still call it rent. A jeonse tenant
	# sets aside housing costs even though the deposit remains an asset.
	if GameState.housing in ["villa", "apartment", "gangnam"]:
		key = "housing_" + key
	return WORDS.data[key][LocaleManager.language]


static func offer(view: Dictionary, closed: int, last: int, rent: int) -> bool:
	return closed > 0 and closed + 4 <= last and rent > 0 and not view.has("rent_reserve_receipt")


static func close_month(view: Dictionary, pending: Dictionary) -> void:
	var existing: Dictionary = view.get("rent_reserve_receipt", {})
	if int(existing.get("closing_turn", -1)) == int(pending.closing_turn):
		pending["rent_reserve"] = existing.duplicate()
		return
	var goal: Dictionary = view.get("rent_reserve", {})
	if goal.is_empty() or int(goal.due) != int(pending.closing_turn):
		return
	var receipt := {"closing_turn": int(goal.due), "amount": int(goal.amount), "cash": roundi(pending.closing_money)}
	pending["rent_reserve"] = receipt.duplicate()
	view["rent_reserve_receipt"] = receipt
	view.erase("rent_reserve")


static func result(receipt: Dictionary) -> String:
	var amount := int(receipt.amount)
	var gap := int(receipt.cash) - amount
	var target := LocaleManager.format_whole_won(amount)
	if gap == 0:
		return line("exact") % target
	return line("above" if gap > 0 else "below") % [target, LocaleManager.format_whole_won(absi(gap))]
