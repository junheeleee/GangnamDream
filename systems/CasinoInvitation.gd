extends RefCounted
## A scorecard, not a second wallet. One stamp per resolved table round.
## An unfinished invitation waits across months. Ordinary hands never count.
const KEY := "jeongseon_invitation"
const TABLES := ["blackjack", "baccarat"]
const Ladder := preload("res://systems/GambleStakeLadder.gd")
const Flow := preload("res://systems/FullStoryFlow.gd")


static func period() -> int:
	return int(GameState.year) * 100 + int(GameState.month)


static func qualified() -> bool:
	return Flow.is_full_run() and bool(GameState.flags.get("gamble_high_room_accepted", false)) \
		and Ladder.casino_vip(GameState.flags, GameState.turn, GameState.money)


static func record() -> Dictionary:
	return GameState.flags.get(KEY, {})


static func open_card(row: Dictionary) -> bool:
	return row.get("marks", []).size() in [1, 2]


static func next_table(row: Dictionary) -> String:
	return str(row.first) if row.marks.size() == 2 else other(row.first)


static func other(id: String) -> String:
	return "baccarat" if id == "blackjack" else "blackjack"


static func can_start(row: Dictionary) -> bool:
	return not open_card(row) and int(row.get("finished", -1)) != period() and qualified()


static func accepts(id: String) -> bool:
	if not Flow.is_full_run() or id not in TABLES:
		return false
	var row := record()
	if open_card(row):
		return id == next_table(row)
	return can_start(row)


# Captured by the hub before a bet. Cash may fall through the VIP entry
# threshold while a hand is being played, including the very first one.
static func stamp(id: String, net: int) -> void:
	var row := record().duplicate(true)
	if not open_card(row):
		if int(row.get("finished", -1)) == period():
			return
		row.first = id
		row.marks = []
		row.net = 0
	elif next_table(row) != id:
		return
	# A card started on an old save only has signs. Never invent its cash total.
	if row.has("net"):
		row.net = int(row.net) + net
	row.marks.append(signi(net))
	if row.marks.size() == 3:
		row.finished = period()
		row.played = int(row.get("played", 0)) + 1
		var score := result(row)
		if score > 0:
			row.won = int(row.get("won", 0)) + 1
		row.best = maxi(int(row.get("best", 0)), wins(row))
		if wins(row) >= 2 and int(row.get("net", 0)) > 0:
			var seals: Dictionary = row.get("seals", {})
			seals[row.first] = period()
			row.seals = seals
	GameState.flags[KEY] = row


static func result(row: Dictionary) -> int:
	var score := 0
	for mark in row.marks:
		score += int(mark)
	return score


static func wins(row: Dictionary) -> int:
	var n := 0
	for mark in row.marks:
		n += int(int(mark) > 0)
	return n
