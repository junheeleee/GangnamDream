extends RefCounted
## Only the silver pin entitlement is visible to the wardrobe. No practice
## balance, score or event enters a story save, achievement or Steam statistic.
const PATH := "user://casino_practice_v1.json"
const START := 10_000_000
const GOAL := 100_000_000
const OPENING_LIMIT := 500_000
const GAMES := ["blackjack", "baccarat", "roulette", "daisai", "bigwheel", "slot"]
var current := {}
var life := {}
var dirty := false


static func points(value: float, signed := false) -> String:
	var whole := roundi(value)
	var digits := str(absi(whole))
	for pos in range(digits.length() - 3, 0, -3):
		digits = digits.insert(pos, ",")
	return ("-" if whole < 0 else ("+" if signed and whole > 0 else "")) + digits + " P"


static func unlocked() -> bool:
	return FileAccess.file_exists(PATH)


static func owns_silver_pin() -> bool:
	# Read the existing ledger without creating a practice account from the wardrobe.
	return unlocked() and new().has_silver_pin()


func has_silver_pin() -> bool:
	return life.peak >= GOAL


static func unlock() -> void:
	if not unlocked():
		var book := new()
		book.store()


static func _fresh() -> Dictionary:
	return {"balance": START, "peak": START, "games": {}, "rounds": 0}


func _init() -> void:
	current = _fresh()
	life = {"attempts": 0, "peak": START, "games": {}, "rounds": 0}
	if not unlocked():
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary or data.get("version") != 1:
		return
	for key in ["current", "life"]:
		var section: Variant = data.get(key)
		if not section is Dictionary or not section.get("games") is Dictionary:
			continue
		var target := current if key == "current" else life
		for field in target:
			if field != "games":
				target[field] = maxi(0, int(section.get(field, target[field])))
		for game in GAMES:
			var row: Variant = section.games.get(game)
			if row is Dictionary:
				target.games[game] = {
					"rounds": maxi(0, int(row.get("rounds", 0))),
					"wins": maxi(0, int(row.get("wins", 0))),
					"best": maxi(0, int(row.get("best", 0))),
					"net": int(row.get("net", 0)),
				}
	current.peak = maxi(START, maxi(current.balance, current.peak))
	life.peak = maxi(life.peak, current.peak)


func record(game: String, net: int) -> void:
	# Record one settled hand, never the temporary gross credit on a win.
	if current.rounds == 0:
		life.attempts += 1
	current.balance += net
	for section: Dictionary in [current, life]:
		section.peak = maxi(section.peak, current.balance)
		section.rounds += 1
		var row: Dictionary = section.games.get(game, {"rounds":0, "wins":0, "best":0, "net":0})
		row.rounds += 1
		row.net += net
		if net > 0:
			row.wins += 1
		row.best = maxi(row.best, net)
		section.games[game] = row
	store()


func reset() -> void:
	var previous := current
	current = _fresh()
	if not store():
		current = previous


# While a hand is live, only the on-disk balance excludes committed points.
# A completed hand replaces that fallback with the net result exactly once.
func store(reserved := 0) -> bool:
	dirty = true
	var temp := PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var snapshot := current.duplicate()
	snapshot.balance = maxi(0, int(current.balance) - reserved)
	var ok := file.store_string(JSON.stringify({"version":1, "current":snapshot, "life":life}))
	file.flush()
	ok = ok and file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(PATH)) != OK:
		return false
	dirty = false
	return true


func reached_goal() -> bool:
	return current.peak >= GOAL


func growth() -> String:
	var rate := (int(current.balance) - START) * 100.0 / START
	return ("%+.3f%%" if rate != 0 and absf(rate) < 0.01 else "%+.2f%%") % rate
