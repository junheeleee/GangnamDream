extends RefCounted
## ORDER-834 B2.5 — free-week habit visits (DECISIONS 2026-11-26).
##
## The branch beats (InvestBranchBeats / GambleBranchBeats) are authored scenes
## the story opens once. This is the player's own repetition: once a full run has
## entered the racetrack, the hold'em room, Jeongseon or a brokerage account, a
## free week may offer one short habit scene. Going opens the real minigame or a
## real trade; refusing is always a choice. An activity the player went to calls
## again on the next free week, up to max_streak calls in a row; then it waits
## return_gap_after_streak weeks so the same prose never runs for a month. A
## refusal buys return_gap_after_skip quiet weeks. One activity calls at most
## max_calls_per_year times in a story year (48 weeks): QA 2026-11-27 read the
## same habit prose 10-45 times in one run (user-approved cap; prose variants
## by money, year and streak are the follow-up).
## After habitual_visits weeks the regular variant (heavier cost) replaces the first.
##
## Deterministic (no RNG). Whether the player went is read back from the event log
## (the offered event's choice index on the offered turn). State lives in one flag
## read and written only here:
##   flags["branch_habit_state"] = {
##     "offers": {activity: {"turn": int, "event": id, "settled": bool, "went": bool,
##                           "streak": int}},
##     "visits": {activity: int},
##     "calls": {activity: {story_year: int}}}

const LEDGER_PATH := "res://content/meta/branch_habit_ledger.json"
const STATE_FLAG := "branch_habit_state"
## The only scenes this engine may play. The ledger orders and gates them; a
## ledger id outside this list never plays (BranchHabitCheck keeps them equal).
const HABIT_EVENT_IDS := [
	"habit_race_saturday", "habit_race_regular",
	"habit_holdem_night", "habit_holdem_regular",
	"habit_casino_trip", "habit_casino_regular",
	"habit_portfolio_check", "habit_portfolio_regular",
]

const RACE_EVENTS := ["habit_race_saturday", "habit_race_regular"]

const GAMBLING_HABITS := [
	"habit_race_saturday", "habit_race_regular", "habit_holdem_night",
	"habit_holdem_regular", "habit_casino_trip", "habit_casino_regular",
]

## Set by the portfolio habit's delete-the-app choice (ORDER-839 T4).
const TRADING_APP_DELETED_FLAG := "trading_app_deleted"
## Set by "I have my own way" in Sangchul's first investment talk.
const SELF_DIRECTED_INVESTOR_FLAG := "invest_self_directed"
static var _ledger_cache: Dictionary = {}


# Selection is read-only. StoryFacts records a choice once, whereas the UI
# rebuilds the body on page changes, language changes and interrupted saves.
static func description_slot(event: Dictionary, facts: Dictionary, history: Array, week: int) -> int:
	var cycle: Variant = event.get("description_cycle")
	if not cycle is Array or cycle.is_empty():
		return 0
	var id := str(event.get("id", ""))
	var row: Dictionary = facts.get("scenes", {}).get(id, {})
	var count: int = maxi(0, int(row.get("count", 0)))
	# A resumed result must still refer to the story that preceded its choice.
	if row.get("last_week") == week:
		count = maxi(0, count - 1)
	# Saves predating the permanent count can still prove individual choices.
	# The recent log is capped at 100 rows. Never add it to the full count.
	var weeks := {}
	for entry in history:
		if not entry is Dictionary or entry.get("event_id") != id:
			continue
		var turn: Variant = entry.get("turn")
		if not (turn is int or turn is float) or int(turn) != turn or turn < 1 or turn >= week:
			continue
		if weeks.has(int(turn)) or entry.get("choice_index") not in [0, 1, 0.0, 1.0]:
			return count % (cycle.size() + 1)
		weeks[int(turn)] = true
	return maxi(count, weeks.size()) % (cycle.size() + 1)


static func ledger() -> Dictionary:
	if _ledger_cache.is_empty():
		var text := FileAccess.get_file_as_string(LEDGER_PATH)
		var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
		_ledger_cache = parsed if parsed is Dictionary else {}
	return _ledger_cache


static func _state(flags: Dictionary) -> Dictionary:
	var raw: Variant = flags.get(STATE_FLAG, {})
	var state: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	if not state.get("offers", null) is Dictionary:
		state["offers"] = {}
	if not state.get("visits", null) is Dictionary:
		state["visits"] = {}
	if not state.get("calls", null) is Dictionary:
		state["calls"] = {}
	return state


## Weeks after a visit before the activity calls again; an activity may set its
## own (the trading board moves monthly, ORDER-839 T1).
static func _gap_after_go(source: Dictionary, activity: Dictionary) -> int:
	return int(activity.get("return_gap_after_go", source.get("return_gap_after_go", 1)))


static func _story_year(turn: int) -> String:
	return str(int((maxi(turn, 1) - 1) / 48) + 1)


static func _calls_this_year(state: Dictionary, activity_id: String, turn: int) -> int:
	var raw: Variant = (state["calls"] as Dictionary).get(activity_id, {})
	return int((raw as Dictionary).get(_story_year(turn), 0)) if raw is Dictionary else 0


static func visits(flags: Dictionary, activity_id: String) -> int:
	return int((_state(flags)["visits"] as Dictionary).get(activity_id, 0))


static func _in_rest(source: Dictionary, turn: int) -> bool:
	for raw in source.get("rest_weeks", []):
		if raw is Array and (raw as Array).size() == 2 \
				and turn >= int(raw[0]) and turn <= int(raw[1]):
			return true
	return false


static func _go_indexes(activity: Dictionary, event_id: String) -> Array:
	for raw in activity.get("events", []):
		if raw is Dictionary and str((raw as Dictionary).get("event_id", "")) == event_id:
			return (raw as Dictionary).get("go", [])
	return []


## Reads each past, unsettled offer back from the event log exactly once.
static func _settle(state: Dictionary, source: Dictionary, turn: int, event_log: Array) -> void:
	var offers: Dictionary = state["offers"]
	var counts: Dictionary = state["visits"]
	for raw in source.get("activities", []):
		if not raw is Dictionary:
			continue
		var activity: Dictionary = raw
		var activity_id := str(activity.get("id", ""))
		var offer: Variant = offers.get(activity_id, null)
		if not offer is Dictionary or bool((offer as Dictionary).get("settled", false)) \
				or int((offer as Dictionary).get("turn", 0)) >= turn:
			continue
		var offered: Dictionary = offer
		var went := false
		var go: Array = _go_indexes(activity, str(offered.get("event", "")))
		for logged in event_log:
			if logged is Dictionary \
					and str((logged as Dictionary).get("event_id", "")) == str(offered.get("event", "")) \
					and int((logged as Dictionary).get("turn", -1)) == int(offered.get("turn", -2)):
				var picked := int((logged as Dictionary).get("choice_index", -1))
				for index in go:
					if int(index) == picked:
						went = true
		offered["settled"] = true
		offered["went"] = went
		offers[activity_id] = offered
		if went:
			counts[activity_id] = int(counts.get(activity_id, 0)) + 1
	state["offers"] = offers
	state["visits"] = counts


static func _eligible(activity: Dictionary, flags: Dictionary, has_portfolio: bool) -> bool:
	if activity.get("id") == "jeongseon_casino" and not preload("res://systems/JeongseonVisit.gd").completed(flags).is_empty() \
			and preload("res://systems/GambleSettlement.gd").casino_rounds(flags) == 0:
		return false
	var any: Array = activity.get("requires_any", [])
	if not any.is_empty():
		var found := false
		for flag_id in any:
			if bool(flags.get(str(flag_id), false)):
				found = true
		if not found:
			return false
	for flag_id in activity.get("requires_all", []):
		if not bool(flags.get(str(flag_id), false)):
			return false
	var waived := false
	for flag_id in activity.get("forbids_unless", []):
		if bool(flags.get(str(flag_id), false)):
			waived = true
	for flag_id in activity.get("forbids", []):
		if not waived and bool(flags.get(str(flag_id), false)):
			return false
	if not bool(activity.get("portfolio", false)):
		return true
	# "Sell everything and delete the app" closes the trading board for good.
	if bool(flags.get(TRADING_APP_DELETED_FLAG, false)):
		return false
	if has_portfolio:
		return true
	# Refusing Sangchul's lesson with "I have my own way" is still investing: that
	# run meets the board without a first holding (ORDER-839 T4).
	if bool(flags.get(SELF_DIRECTED_INVESTOR_FLAG, false)):
		return true
	# A run that has already used the trading board keeps it while all in
	# cash: selling out in a bear market must not lock the board (ORDER-839 T4).
	for flag_id in activity.get("portfolio_or_any", []):
		if bool(flags.get(str(flag_id), false)):
			return true
	return false


## Read the saved choices, including durable receipts after the recent log rolls over.
## A free visit made after declining in the same week starts a new sequence.
static func race_history(flags: Dictionary, turn: int, event_log: Array) -> Dictionary:
	var flow: Dictionary = flags.get(preload("res://systems/FullStoryFlow.gd").STATE_KEY, {})
	var reads: Dictionary = flow.get("read_receipts", {})
	var activities: Dictionary = flow.get("activity_receipts", {})
	var visits_by_week: Dictionary = flags.get(preload("res://systems/GambleSettlement.gd").FREE_VISITS, {}).get("weeks", {})
	var choices := {}
	for row: Dictionary in event_log:
		if row.get("event_id") in RACE_EVENTS:
			choices[int(row.turn)] = int(row.get("choice_index", -1))
	var history := {"declines": 0, "last": ""}
	for week in range(turn - 1, 0, -1):
		var key := str(week)
		var picked := int(choices.get(week, -1))
		if picked == -1:
			for read: Dictionary in reads.get(key, []):
				if read.get("event_id") in RACE_EVENTS:
					picked = int(read.get("choice_index", -1))
		var free: Dictionary = visits_by_week.get(key, {}).get("racetrack", {})
		if picked == 1 and (free.is_empty() or int(free.get("after_decline", -1)) == 0):
			if history.last == "":
				history.last = "passed"
			history.declines += 1
			if history.declines == 2:
				break
		var venue: Dictionary = activities.get(key, {})
		var scheduled: bool = venue.get("activity_id") == "racetrack" and venue.get("status") in ["closed", "cancelled"]
		if not free.is_empty() and (not scheduled or bool(free.get("after_scheduled", false))):
			if history.last == "":
				if free.has("last_rounds") or int(free.get("closed", 0)) == 1:
					history.last = "bet" if int(free.get("last_rounds", free.get("rounds", 0))) > 0 else "watch"
					if free.has("last_net") or int(free.get("closed", 0)) == 1:
						history["net"] = int(free.get("last_net", free.get("net", 0)))
				else:
					# Older multi-visit rows only know the week's totals.
					history.last = "visited"
			break
		if scheduled:
			if history.last == "":
				history.last = "bet" if int(venue.get("rounds", 0)) > 0 else "watch"
				if venue.has("net"):
					history["net"] = int(venue.net)
			break
		if picked == 0:
			break
	return history


## Returns this free week's habit scene ("" for none) and records the offer.
## `event_exists` filters ids the data registry cannot resolve.
static func take_scene(flags: Dictionary, turn: int, has_portfolio: bool, event_log: Array,
		event_exists: Callable, data: Dictionary = {}) -> String:
	var source: Dictionary = data if not data.is_empty() else ledger()
	if source.is_empty():
		return ""
	var state := _state(flags)
	_settle(state, source, turn, event_log)
	flags[STATE_FLAG] = state
	# Leave the ledger evening free after a recent gambling decision.
	if turn == 140:
		for row in event_log:
			if int(row.get("turn", 0)) in range(137, 140) and row.get("event_id") in GAMBLING_HABITS:
				return ""
	if _in_rest(source, turn):
		return ""
	var offers: Dictionary = state["offers"]
	var best: Dictionary = {}
	var best_last := 0
	for raw in source.get("activities", []):
		if not raw is Dictionary or not _eligible(raw as Dictionary, flags, has_portfolio):
			continue
		var activity: Dictionary = raw
		var activity_id := str(activity.get("id", ""))
		if activity_id in ["holdem", "jeongseon_casino"] and not preload("res://systems/BuildFlavor.gd").venue_available_in_build(activity_id):
			continue
		if activity_id == "racetrack" and int(race_history(flags, turn, event_log).declines) >= 2:
			continue
		var last := -100
		var gap := 0
		var offer: Variant = offers.get(activity_id, null)
		if offer is Dictionary:
			last = int((offer as Dictionary).get("turn", -100))
			if not bool((offer as Dictionary).get("went", false)):
				gap = int(source.get("return_gap_after_skip", 4))
			elif int((offer as Dictionary).get("streak", 1)) >= int(source.get("max_streak", 2)):
				gap = maxi(int(source.get("return_gap_after_streak", 3)),
					_gap_after_go(source, activity))
			else:
				gap = _gap_after_go(source, activity)
		if turn <= 48 and activity_id == "racetrack":
			gap = maxi(gap, 2)
		if turn - last < gap or turn == last:
			continue
		if _calls_this_year(state, activity_id, turn) >= int(source.get("max_calls_per_year", 6)):
			continue
		if best.is_empty() or last < best_last:
			best = activity
			best_last = last
	if best.is_empty():
		return ""
	var activity_id := str(best.get("id", ""))
	var habitual := int((state["visits"] as Dictionary).get(activity_id, 0)) \
		>= int(source.get("habitual_visits", 4))
	var chosen := ""
	for raw in best.get("events", []):
		if raw is Dictionary and bool((raw as Dictionary).get("habitual", false)) == habitual:
			chosen = str((raw as Dictionary).get("event_id", ""))
			break
	if chosen.is_empty() or not HABIT_EVENT_IDS.has(chosen) \
			or not bool(event_exists.call(chosen)):
		return ""
	var streak := 1
	var previous: Variant = offers.get(activity_id, null)
	if previous is Dictionary and bool((previous as Dictionary).get("went", false)) \
			and turn - int((previous as Dictionary).get("turn", -100)) \
				<= _gap_after_go(source, best) + 1:
		streak = int((previous as Dictionary).get("streak", 1)) + 1
	offers[activity_id] = {"turn": turn, "event": chosen, "settled": false, "went": false,
		"streak": streak}
	state["offers"] = offers
	var calls: Dictionary = state["calls"]
	var by_year: Dictionary = (calls.get(activity_id, {}) as Dictionary).duplicate() \
		if calls.get(activity_id, {}) is Dictionary else {}
	by_year[_story_year(turn)] = _calls_this_year(state, activity_id, turn) + 1
	calls[activity_id] = by_year
	state["calls"] = calls
	flags[STATE_FLAG] = state
	return chosen
