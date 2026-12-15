extends RefCounted
## ORDER-840 G1 — the stakes grow with the run (no big table on day one).
## Full run only: the racetrack’s maximum tier and the hold’em buy-ins and
## blinds come from the highest tier the run has opened in
## content/meta/gamble_stake_ledger.json (turn, story flags, habit visits,
## cash). Outside a full run the tables keep their fixed lists.

const LEDGER_PATH := "res://content/meta/gamble_stake_ledger.json"
const HABIT_STATE_FLAG := "branch_habit_state"
## Set once a table opens at the high-stakes tier or above; the private tier
## needs it (ORDER-840 G1, 30억 tail opened by user decision 2026-11-28).
const HIGH_STAKES_SEEN_FLAG := "gamble_high_stakes_seen"
const HIGH_TIERS := ["high_stakes", "private"]

static var _ledger_cache: Dictionary = {}


static func ledger() -> Dictionary:
	if _ledger_cache.is_empty():
		var text := FileAccess.get_file_as_string(LEDGER_PATH)
		var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
		_ledger_cache = parsed if parsed is Dictionary else {}
	return _ledger_cache


static func _visits(flags: Dictionary, activity_id: String) -> int:
	var state: Variant = flags.get(HABIT_STATE_FLAG, {})
	if not state is Dictionary:
		return 0
	var visits: Variant = (state as Dictionary).get("visits", {})
	return int((visits as Dictionary).get(activity_id, 0)) if visits is Dictionary else 0


## The highest tier open for this activity ("racetrack", "holdem" or "jeongseon_casino").
static func tier(activity_id: String, flags: Dictionary, turn: int, money: float,
		data: Dictionary = {}) -> Dictionary:
	var source: Dictionary = data if not data.is_empty() else ledger()
	var best: Dictionary = {}
	for raw in source.get("tiers", []):
		if not raw is Dictionary:
			continue
		var row: Dictionary = raw
		if turn < int(row.get("min_turn", 0)) or money < float(row.get("min_cash", 0)):
			continue
		if _visits(flags, activity_id) < int(row.get("min_visits", 0)):
			continue
		var any: Array = row.get("requires_any", [])
		var found := any.is_empty()
		for flag_id in any:
			if bool(flags.get(str(flag_id), false)):
				found = true
		if found:
			best = row
	return best


static func race_stakes(flags: Dictionary, turn: int, money: float) -> Array:
	return _ints(tier("racetrack", flags, turn, money).get("race_stakes", []))


# Entry and regular share one stand. Never treat qualification as consent.
static func race_seats(flags: Dictionary, turn: int, money: float) -> Dictionary:
	var seats := {}
	for row in ledger().get("tiers", []):
		var open := tier("racetrack", flags, turn, money, {"tiers": [row]})
		if open.is_empty():
			continue
		var id := str(open.id)
		if id == "private" and not flags.get("gamble_high_room_accepted", false):
			continue
		seats["entry" if id == "regular" else id] = _ints(open.race_stakes)
	return seats


# Keep every qualifying table selectable. Blinds belong to the seat, not the wallet.
static func holdem_tables(flags: Dictionary, turn: int, money: float) -> Dictionary:
	var tables := {}
	for row in ledger().get("tiers", []):
		var open := tier("holdem", flags, turn, money, {"tiers": [row]})
		for amount in _ints(open.get("holdem_buyins", [])):
			tables[amount] = maxi(1, int(open.get("holdem_blind_scale", 1)))
	return tables


static func holdem_buyins(flags: Dictionary, turn: int, money: float) -> Array:
	return _ints(tier("holdem", flags, turn, money).get("holdem_buyins", []))


## ORDER-840 G3: Jeongseon blackjack/baccarat bet sizes (habit activity "jeongseon_casino").
static func casino_stakes(flags: Dictionary, turn: int, money: float) -> Array:
	# VIP expands the chip tray. A larger balance must not force a wager
	# above the player's own spending limit for the evening.
	var chips := _ints(tier("jeongseon_casino", flags, turn, money).get("casino_stakes", []))
	for chip in _ints(tier("jeongseon_casino", {}, 0, 0).get("casino_stakes", [])):
		if not chips.has(chip):
			chips.append(chip)
	chips.sort()
	return chips


static func casino_vip(flags: Dictionary, turn: int, money: float) -> bool:
	return HIGH_TIERS.has(str(tier("jeongseon_casino", flags, turn, money).get("id", "")))


static func holdem_blind_scale(flags: Dictionary, turn: int, money: float) -> int:
	return maxi(1, int(tier("holdem", flags, turn, money).get("holdem_blind_scale", 1)))


static func _ints(values: Array) -> Array:
	var out: Array = []
	for value in values:
		out.append(int(value))
	return out


## Called when a table opens in a full run: records a high-stakes visit.
static func note_open(activity_id: String, flags: Dictionary, turn: int, money: float) -> void:
	if HIGH_TIERS.has(str(tier(activity_id, flags, turn, money).get("id", ""))):
		flags[HIGH_STAKES_SEEN_FLAG] = true
