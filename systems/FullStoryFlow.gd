extends RefCounted
## Story-owned full-game flow and the unchanged explicit W1-W8/W1-W12 previews.
## Existing v4 flags own these receipts; old unmarked saves are never enrolled.
## Mutators return true when the exact request succeeds OR was already completed
## identically. A duplicate never mutates state; false means stop, not fall back.

const BuildFlavorScript := preload("res://systems/BuildFlavor.gd")
const DemoCoreLoopV2Script := preload("res://systems/DemoCoreLoopV2.gd")
const STATE_KEY := "full_story_flow_preview"
const PROFILE := "full_story_flow_preview"
const PROFILE_THIRD_MONTH := "full_story_flow_third_month_preview"
const PROFILE_FULL := "full_story_flow"
const SCHEMA_VERSION := 1
const PREVIEW_ARG := "--full-story-flow-preview"
const THIRD_MONTH_ARG := "--full-story-flow-third-month-preview"
const MAX_TURN := 8
const THIRD_MONTH_MAX_TURN := 12
# SaveManager.save_game retains this many event-log entries, not the full run.
const SAVED_EVENT_LOG_LIMIT := 100
const CASINO_CLOCKS := "casino_no_clocks"
const LATE_STORY := preload("res://systems/LateStory.gd")
const LAST_COIN := preload("res://systems/LastCoin.gd")
const FIRST_DAY := preload("res://systems/FirstDay.gd")
const CHANGWON := preload("res://systems/Changwon.gd")
const NIGHT_DOOR := preload("res://systems/Door212.gd")
const THREE := preload("res://systems/ThreePaths.gd")
const ARRIVAL := preload("res://systems/FirstArrival.gd")
const GUARANTOR := preload("res://systems/GuarantorStory.gd")
const PROPERTY_OFFER := "arc_sangchul_known_offer"
const PROPERTY_TERM := 24
const PROPERTY_SHARE := 1800000
const INSTALLMENT := {"money": 75000, "health": -1, "mental": -1}
const COMMISSION_CLIENT := "callback_freelance_second_client"
const TRADING_SESSION := preload("res://systems/TradingSession.gd")
const ROUTINE_SOURCE := "automatic_livelihood_recovery"
const APPROVED_UNEMPLOYED := {"money": 70000, "health": -1, "mental": 1}
const APPROVED_EMPLOYED := {"work_performance": 1, "mental": 1}
const APPROVED_RECOVERY := {"health": 1, "mental": 3}


const HANBIT = preload("res://systems/HanbitRecruitment.gd")


static func initialize_fresh_preview() -> bool:
	if owns_session():
		return valid_session()
	if not OS.get_cmdline_user_args().has(PREVIEW_ARG) \
			or not _environment_allowed() or not _pristine_start():
		return false
	# Only a fresh, explicitly opted-in candidate gets the longer horizon.
	# A loaded eight-week marker returned above and is never promoted by args.
	var profile := PROFILE_THIRD_MONTH \
		if OS.get_cmdline_user_args().has(THIRD_MONTH_ARG) else PROFILE
	_store({
		"schema": SCHEMA_VERSION,
		"profile": profile,
		"start_turn": 1,
		"last_completed_turn": 0,
		"chain": {},
		"read_receipts": {},
		"routine_receipts": {},
		"completed_turns": {},
	})
	return true


static func initialize_fresh_run() -> bool:
	if owns_session():
		return is_full_run() and valid_session()
	# Explicit development entries retain their original initializer and horizon.
	if OS.get_cmdline_user_args().has(PREVIEW_ARG) \
			or OS.get_cmdline_user_args().has(THIRD_MONTH_ARG) \
			or not _environment_allowed(PROFILE_FULL) or not _pristine_start(PROFILE_FULL):
		return false
	# Never retrofit this marker while loading or resuming an old chain.
	GameState.flags[GUARANTOR.OPT_IN] = true
	# Decided before the first possible save, including the public year-one demo.
	const MARKET := preload("res://systems/MarketTape.gd")
	if not GameState.market_context.has(MARKET.RUN_SEED):
		GameState.market_context[MARKET.RUN_SEED] = randi()
	_store({
		"schema": SCHEMA_VERSION,
		"profile": PROFILE_FULL,
		"start_turn": 1,
		"last_completed_turn": 0,
		"chain": {},
		"read_receipts": {},
		"routine_receipts": {},
		"completed_turns": {},
		"activity_receipts": {},
	})
	return true


static func owns_session() -> bool:
	# Even an invalid marker owns the failure. Never reinterpret a damaged
	# development checkpoint as an ordinary retail/AP run.
	return GameState.flags.has(STATE_KEY)


static func _session_state() -> Dictionary:
	var raw: Variant = GameState.flags.get(STATE_KEY, null)
	return raw if raw is Dictionary else {}


static func snapshot() -> Dictionary:
	return _session_state().duplicate(true)


static func valid_session() -> bool:
	var state := snapshot()
	return owns_session() \
		and _environment_allowed(str(state.get("profile", ""))) and _valid_state(state)


static func is_full_run() -> bool:
	return _session_state().get("profile", null) == PROFILE_FULL


static func last_turn() -> int:
	return _last_turn_for_state(_session_state())


static func _last_turn_for_state(state: Dictionary) -> int:
	match state.get("profile", null):
		PROFILE:
			return MAX_TURN
		PROFILE_THIRD_MONTH:
			return THIRD_MONTH_MAX_TURN
		PROFILE_FULL:
			if BuildFlavorScript.is_year_one_demo():
				return BuildFlavorScript.YEAR_ONE_WEEKS
			return GameState.RUN_TURN_LIMIT
	return 0


## Activities a full-story choice may open on its own week (ORDER-834 B2).
## Each maps to the producer flag the choice sets and the exact (event, choice)
## reads that may open it; a receipt is valid only behind one of those reads.
## B2.5 adds the free-week habit scenes (systems/BranchHabit.gd) as sources.
## The racetrack row keeps its original single source, so older saves still load.
const ACTIVITY_FLAGS := {
	"racetrack": "open_racetrack_after_story",
	"holdem": "open_holdem_after_story",
	"jeongseon_casino": "open_casino_after_story",
	"trading_floor": "open_trading_after_story",
}
const ACTIVITY_SOURCES := {
	"racetrack": [["race_first_visit", 1],
		["habit_race_saturday", 0], ["habit_race_regular", 0]],
	"holdem": [["holdem_regular", 0],
		["habit_holdem_night", 0], ["habit_holdem_regular", 0]],
	"jeongseon_casino": [["casino_chip_exchange", 0], ["casino_chip_exchange", 1],
		["habit_casino_trip", 0], ["habit_casino_regular", 0], ["gamble_y5_last_table", 0]],
	# ORDER-839 T1: the portfolio habit's "open the app" choice opens the board.
	"trading_floor": [["habit_portfolio_check", 0], ["habit_portfolio_regular", 0]],
}


static func pending_activity_id() -> String:
	for activity_id in ACTIVITY_FLAGS:
		var pending: Variant = GameState.flags.get(ACTIVITY_FLAGS[activity_id], false)
		if pending is bool and pending:
			return activity_id
	return ""


static func has_activity_flag() -> bool:
	for flag_id in ACTIVITY_FLAGS.values():
		if GameState.flags.has(flag_id):
			return true
	return false


static func activity_flags_valid() -> bool:
	for flag_id in ACTIVITY_FLAGS.values():
		if GameState.flags.has(flag_id) and not GameState.flags[flag_id] is bool:
			return false
	return true


static func begin_activity(activity_id: String) -> bool:
	if not is_full_run() or not valid_session() or not ACTIVITY_SOURCES.has(activity_id) \
			or GameState.is_game_over or pending_activity_id() != activity_id:
		return false
	var state := snapshot()
	var source := _activity_source(state, GameState.turn, activity_id)
	if not _current_uncompleted_turn(state) or source.is_empty():
		return false
	var chain: Dictionary = state["chain"]
	if chain.is_empty() or not bool(chain["closed"]) \
			or (state["routine_receipts"] as Dictionary).has(str(GameState.turn)):
		return false
	var receipts: Dictionary = state.get("activity_receipts", {})
	var turn_key := str(GameState.turn)
	if receipts.has(turn_key):
		return str((receipts[turn_key] as Dictionary).get("status", "")) == "pending"
	receipts[turn_key] = {
		"turn": GameState.turn, "activity_id": activity_id,
		"source_event_id": str(source[0]), "choice_index": int(source[1]),
		"status": "pending", "rounds": 0, "net": 0,
	}
	state["activity_receipts"] = receipts
	_store(state)
	return true


static func close_activity(activity_id: String, rounds: int, net: float, trade_book: Dictionary = {}) -> bool:
	if not trade_book.is_empty() and (activity_id != "trading_floor" or not TRADING_SESSION.valid(trade_book, rounds)):
		return false
	# Racetrack already owns every wager and payout. This only closes its handoff.
	# Zero completed races can still include the existing tipster's real expense.
	if not is_full_run() or not valid_session() or not ACTIVITY_SOURCES.has(activity_id) \
			or rounds < 0 or not is_finite(net) or net != floor(net):
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state):
		return false
	var receipts: Dictionary = state.get("activity_receipts", {})
	var turn_key := str(GameState.turn)
	if not receipts.has(turn_key):
		return false
	var receipt: Dictionary = receipts[turn_key]
	# The exact activity owns idempotence too, not only its first close.
	if receipt.get("activity_id", null) != activity_id:
		return false
	var status := "closed" if rounds > 0 or trade_book.has("bank") else "cancelled"
	if receipt["status"] != "pending":
		return receipt["status"] == status \
			and _integer_equals(receipt["rounds"], rounds) \
			and float(receipt["net"]) == net \
			and (trade_book.is_empty() or TRADING_SESSION.same_persisted_book(receipt.get("trade_book", {}), trade_book))
	if pending_activity_id() != activity_id:
		return false
	receipt["status"] = status
	if not trade_book.is_empty():
		receipt["trade_book"] = trade_book.duplicate(true)
	receipt["rounds"] = rounds
	receipt["net"] = net
	receipts[turn_key] = receipt
	state["activity_receipts"] = receipts
	_store(state)
	if rounds > 0 and activity_id in ["jeongseon_casino", "racetrack", "holdem"]:
		preload("res://systems/CasinoRisk.gd").played(GameState.flags, GameState.turn)
	GameState.flags.erase(ACTIVITY_FLAGS[activity_id])
	return true


static func at_boundary() -> bool:
	return owns_session() and GameState.turn > last_turn()


static func begin_chain(event_ids: Array) -> bool:
	if not valid_session():
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state) or event_ids.is_empty() \
			or event_ids.size() > 64:
		return false
	var roots: Array = []
	for raw_id in event_ids:
		if not raw_id is String or str(raw_id).is_empty() \
				or roots.has(raw_id) or DataRegistry.find_event(raw_id).is_empty():
			return false
		roots.append(raw_id)
	const FAMILY := preload("res://systems/FamilyDoor.gd")
	var extended := FAMILY.prepend(roots)
	const DEADLINE := preload("res://systems/JaehyukDeadline.gd")
	var deadline := DEADLINE.due()
	if deadline != "" and not roots.has(deadline):
		roots.push_front(deadline)
		extended = true
	const WEEKEND := preload("res://systems/DaeunWeekend.gd")
	var weekend := WEEKEND.due()
	if weekend and not roots.has(WEEKEND.SCENE.ID):
		roots.push_front(WEEKEND.SCENE.ID)
		extended = true
	const PICNIC := preload("res://systems/HanRiverPicnic.gd")
	if not weekend and PICNIC.due() and not roots.has(PICNIC.ID):
		roots.push_front(PICNIC.ID)
		extended = true
	var late := LATE_STORY.due()
	if LATE_STORY.prepend(roots,late): extended = true
	var last_coin := LAST_COIN.due()
	if last_coin != "" and not roots.has(last_coin):
		# A migrated save may already have locked the contract opening.
		# Finish that queue before spending any money on the weekend.
		if GameState.chapter5_causal_is_owned_event(roots.front()):
			roots.append(last_coin)
		else:
			roots.push_front(last_coin)
		extended = true
	var first_day := FIRST_DAY.due()
	if first_day != "" and not roots.has(first_day):
		# A migrated save may already have locked the contract opening.
		# Finish that queue before spending any money on the weekend.
		if GameState.chapter5_causal_is_owned_event(roots.front()):
			roots.append(first_day)
		else:
			roots.push_front(first_day)
		extended = true
	var changwon := CHANGWON.due(roots)
	if CHANGWON.replace_root(roots,changwon): extended = true
	var pair := NIGHT_DOOR.due()
	if NIGHT_DOOR.prepend(roots,pair): extended = true
	var paths := THREE.due()
	if THREE.replace_root(roots,paths): extended = true
	var arrival := ARRIVAL.due()
	if arrival != "" and roots.front() != arrival:
		roots.erase(arrival)
		roots.push_front(arrival)
		extended = true
	if GUARANTOR.prepend(roots):
		extended = true
	if extended and (roots.size() > 64 or event_ids.is_read_only() or DataRegistry.find_event(roots[0]).is_empty()):
		return false
	var chain: Dictionary = state["chain"]
	if not chain.is_empty() and chain["roots"] == roots:
		if extended:
			event_ids.assign(roots)
		return true
	if not chain.is_empty() and not bool(chain["closed"]):
		return false
	if (state["routine_receipts"] as Dictionary).has(str(GameState.turn)):
		return false
	for root_id in roots:
		if _read_record(state, GameState.turn, str(root_id)) != {}:
			return false
	state["chain"] = {
		"turn": GameState.turn,
		"roots": roots,
		"pending_event_ids": roots.duplicate(),
		"closed_results": [],
		"closed": false,
	}
	const DOOR := preload("res://systems/FamilyDoor.gd")
	if late != "": state.chain.late_story = late
	if last_coin != "": state.chain.last_coin = last_coin
	if first_day != "": state.chain.first_day = first_day
	if changwon != "": state.chain.changwon = changwon
	if not pair.is_empty(): state.chain.door212 = NIGHT_DOOR.marked(pair)
	if paths != "": state.chain.three_paths = paths
	if arrival != "":
		state.chain.arrival = arrival
	if weekend:
		state.chain.daeun_weekend = true
	if deadline != "":
		state.chain.deadline_id = deadline
	if GameState.turn == 89 and is_full_run() and DOOR.H.VISIT in roots and DOOR.father_here():
		state.chain["family_visit"] = true
	_store(state)
	if extended:
		event_ids.assign(roots)
	return true


static func append_causal_ingress(
		source_event_id: String, choice_index: int, event_id: String) -> bool:
	# W210's return call and father's document are separate same-week roots.
	# Only the actual causal ledger can authorize the latter after the call.
	if not is_full_run() or not valid_session() \
			or GameState.turn != 210 or GameState.is_game_over \
			or source_event_id == event_id \
			or not GameState.chapter5_causal_is_owned_event(source_event_id) \
			or not GameState.chapter5_causal_is_owned_event(event_id) \
			or GameState.chapter5_causal_next_event_for_turn() != event_id \
			or not GameState.chapter5_causal_receipt_matches(
				source_event_id, choice_index, GameState.turn) \
			or _applied_choice_witness(source_event_id, choice_index, GameState.turn).is_empty() \
			or DataRegistry.find_event(event_id).is_empty():
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state) \
			or (state["routine_receipts"] as Dictionary).has(str(GameState.turn)) \
			or not _read_record(state, GameState.turn, event_id).is_empty():
		return false
	var chain: Dictionary = state["chain"]
	if chain.is_empty() or bool(chain["closed"]):
		return false
	return _insert_owned_successor(state, source_event_id, event_id)


static func append_finale_ingress(
		source_event_id: String, choice_index: int, event_id: String) -> bool:
	# The existing finale ledger, not authored follow_up_event, owns the second
	# W240 root. Admit it while the source's applied result is still unread.
	if not is_full_run() or not valid_session() \
			or GameState.turn not in [235, GameState.RUN_TURN_LIMIT] or GameState.is_game_over \
			or source_event_id == event_id \
			or not GameState.chapter5_finale_is_owned_event(source_event_id) \
			or not GameState.chapter5_finale_is_owned_event(event_id) \
			or GameState.chapter5_finale_next_event_for_turn() != event_id \
			or not GameState.chapter5_finale_receipt_matches(
				source_event_id, choice_index, GameState.turn) \
			or _applied_choice_witness(source_event_id, choice_index, GameState.turn).is_empty() \
			or DataRegistry.find_event(event_id).is_empty():
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state) \
			or (state["routine_receipts"] as Dictionary).has(str(GameState.turn)) \
			or not _read_record(state, GameState.turn, event_id).is_empty():
		return false
	var chain: Dictionary = state["chain"]
	if chain.is_empty() or bool(chain["closed"]):
		return false
	return _insert_owned_successor(state, source_event_id, event_id)


## Only a newly applied answer may add this root. A closed old save keeps
## its original chain, even if today's lesson would have led to the chart.
static func append_lesson_chart(event_id: String, choice_index: int) -> String:
	if event_id != "arc_invest_guidance" or choice_index != 0 or not is_full_run():
		return ""
	if GameState.is_game_over or not valid_session() \
			or _applied_choice_witness(event_id, choice_index, GameState.turn).is_empty():
		return ""
	var state := snapshot()
	if not _current_uncompleted_turn(state) or state.routine_receipts.has(str(GameState.turn)):
		return ""
	if state.chain.is_empty() or state.chain.closed:
		return ""
	var admit := func(chart: String) -> bool:
		return not DataRegistry.find_event(chart).is_empty() \
				and _read_record(state, GameState.turn, chart).is_empty() \
				and _insert_owned_successor(state, event_id, chart)
	return preload("res://systems/InvestBranchBeats.gd").take_lesson_chart(
			GameState.flags, GameState.turn, GameState.housing, admit)


static func _insert_owned_successor(state: Dictionary, source_event_id: String, event_id: String) -> bool:
	var chain: Dictionary = state["chain"]
	var pending: Array = chain["pending_event_ids"]
	var roots: Array = chain["roots"]
	var index := roots.find(source_event_id)
	if index < 0 or roots.count(source_event_id) != 1 or pending != roots.slice(index):
		return false
	if roots.has(event_id):
		return roots.count(event_id) == 1 and pending.size() > 1 and pending[1] == event_id
	if roots.size() >= 64:
		return false
	# StoryMode pushes the ledger-owned successor ahead of the existing
	# continuation. Preserve later roots, including the W210 cash notebook.
	roots.insert(index + 1, event_id)
	pending.insert(1, event_id)
	_store(state)
	return true


static func bind_current_live_root(event_id: String) -> bool:
	# Normal resume of an old, still-open root may carry the source ID while
	# StoryMode and its already-applied choice carry the declared live variant.
	# Rebind that one unread root, never historical receipts or arbitrary aliases.
	if not valid_session():
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state):
		return false
	var chain: Dictionary = state["chain"]
	if chain.is_empty() or bool(chain["closed"]):
		return false
	var pending: Array = chain["pending_event_ids"]
	if pending.is_empty():
		return false
	var authored_follow_up := _pending_authored_follow_up(chain)
	if str(pending.front()) == event_id:
		return authored_follow_up != event_id \
			or EventManager.live_event_variant_id(event_id) == event_id
	var source_id := str(pending.front())
	var roots: Array = chain["roots"]
	if EventManager.state_variant_source_event_id(event_id) != source_id \
			or EventManager.live_event_variant_id(source_id) != event_id \
			or pending.count(source_id) != 1 or pending.has(event_id) \
			or roots.has(event_id) \
			or not _read_record(state, GameState.turn, source_id).is_empty() \
			or not _read_record(state, GameState.turn, event_id).is_empty() \
			or (state["routine_receipts"] as Dictionary).has(str(GameState.turn)):
		return false
	for raw in GameState.event_log:
		if raw is Dictionary and (raw as Dictionary).get("event_id", "") == source_id \
				and _integer_equals((raw as Dictionary).get("turn", null), GameState.turn):
			return false
	# Authored follow-ups are replayed from the preceding receipt, not from
	# roots. Keep the authored source in pending; the read records the live ID.
	if authored_follow_up == source_id:
		return not roots.has(source_id)
	if roots.count(source_id) != 1:
		return false
	roots[roots.find(source_id)] = event_id
	pending[0] = event_id
	if not _valid_state(state):
		return false
	_store(state)
	return true


static func close_result(
		event_id: String, choice_index: int, expression: bool = false) -> bool:
	if not valid_session():
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state):
		return false
	var existing := _read_record(state, GameState.turn, event_id)
	if not existing.is_empty():
		return int(existing["choice_index"]) == choice_index \
			and bool(existing["expression"]) == expression
	var chain: Dictionary = state["chain"]
	if chain.is_empty() or bool(chain["closed"]):
		return false
	var pending: Array = chain["pending_event_ids"]
	if pending.is_empty():
		return false
	var pending_id := str(pending.front())
	var is_authored_follow_up := _pending_authored_follow_up(chain) == pending_id
	if is_authored_follow_up:
		if EventManager.live_event_variant_id(pending_id) != event_id \
				or not bind_current_live_root(event_id):
			return false
	elif pending_id != event_id:
		return false
	var event: Dictionary = DataRegistry.find_event(event_id)
	var choices: Variant = _event_choices(event,THREE.owns(event_id),CHANGWON.owns(event_id),LAST_COIN.owns(event_id),LATE_STORY.owns(event_id))
	if not choices is Array or choice_index < 0 \
			or choice_index >= (choices as Array).size():
		return false
	var choice: Dictionary = choices[choice_index]
	# Legacy prompts were expressions. The new visit commits once, including
	# the cost of travelling, and needs the same witness as a normal choice.
	var price := GUARANTOR.PRICE.owns(event_id) and GUARANTOR.owns(event_id)
	if (GameState.is_expression_choice(choice) and not price) != expression \
			or (not expression and not _applied_choice_exists(
				event_id, choice_index, GameState.turn)):
		return false
	var applied: Dictionary = {}
	if is_full_run() and not expression:
		applied = _applied_choice_witness(event_id, choice_index, GameState.turn)
		if applied.is_empty():
			return false
	var follow_up := _follow_up_id(choice)
	if not follow_up.is_empty() \
			and (DataRegistry.find_event(follow_up).is_empty() \
				or _read_record(state, GameState.turn, follow_up) != {} \
				or pending.has(follow_up)):
		return false
	var receipt := {
		"turn": GameState.turn,
		"event_id": event_id,
		"choice_index": choice_index,
		"expression": expression,
	}
	# Older accepts already paid cash, including saves still on the result page.
	if event_id == PROPERTY_OFFER and choice_index in [0, 1] and GameState.flags.get("sangchul_deferred_share", false):
		receipt["deferred_share"] = true
	const TRIP := preload("res://systems/JeongseonVisit.gd")
	if event_id == TRIP.ARRIVAL:
		var ticket := str(TRIP.current_receipt(event_id).get("trip_replies", ""))
		if TRIP.valid_ticket(ticket):
			receipt["trip_replies"] = ticket
	const DOOR := preload("res://systems/FamilyDoor.gd")
	const DEADLINE := preload("res://systems/JaehyukDeadline.gd")
	const WEEKEND := preload("res://systems/DaeunWeekend.gd")
	const PICNIC := preload("res://systems/HanRiverPicnic.gd")
	if applied.get("december_call",false):
		receipt.december_call = true
	if LATE_STORY.owns(event_id):
		var saved_paths: Variant = applied.get("late_story")
		if not LATE_STORY.valid_record(event_id,GameState.turn,choice_index,saved_paths):
			return false
		receipt.late_story = saved_paths.duplicate(true)
	if LAST_COIN.owns(event_id):
		var saved_paths: Variant = applied.get("last_coin")
		if not LAST_COIN.valid_record(event_id,GameState.turn,choice_index,saved_paths):
			return false
		receipt.last_coin = saved_paths.duplicate()
	if FIRST_DAY.owns(event_id):
		var saved_paths: Variant = applied.get("first_day")
		if not FIRST_DAY.valid_record(event_id,GameState.turn,choice_index,saved_paths):
			return false
		receipt.first_day = saved_paths.duplicate()
	if CHANGWON.owns(event_id):
		var saved_paths: Variant = applied.get("changwon")
		if not CHANGWON.valid_record(event_id,GameState.turn,choice_index,saved_paths):
			return false
		receipt.changwon = saved_paths.duplicate()
	if NIGHT_DOOR.owns(event_id):
		var saved_paths: Variant = applied.get("door212")
		if not NIGHT_DOOR.valid_record(event_id,GameState.turn,choice_index,saved_paths):
			return false
		receipt.door212 = saved_paths.duplicate()
	if THREE.owns(event_id):
		var saved_paths: Variant = applied.get("three_paths")
		if not THREE.valid_record(event_id,GameState.turn,choice_index,saved_paths):
			return false
		receipt.three_paths = saved_paths.duplicate()
	if ARRIVAL.owns(event_id):
		var branch: Variant = applied.get("arrival")
		if not ARRIVAL.valid_record(event_id,GameState.turn,choice_index,branch):
			return false
		receipt.arrival = branch.duplicate()
	if GUARANTOR.owns(event_id):
		var branch: Variant = applied.get("guarantor")
		if not GUARANTOR.valid_record(event_id,GameState.turn,choice_index,branch):
			return false
		receipt.guarantor = branch.duplicate()
	if event_id == PICNIC.ID:
		var ticket: Variant = applied.get("picnic")
		if not PICNIC.settled(choice_index) or not PICNIC.valid_record(GameState.turn,choice_index,ticket):
			return false
		receipt.picnic = ticket.duplicate()
	if event_id == WEEKEND.SCENE.ID and WEEKEND.active():
		var ticket := WEEKEND.proof(choice_index)
		if ticket.is_empty():
			return false
		receipt.weekend = ticket
	if DEADLINE.active(event_id):
		var ticket := DEADLINE.proof(event_id,choice_index)
		if ticket.is_empty():
			return false
		receipt.deadline = ticket
	if DOOR.active(event_id):
		var proof := DOOR.applied(event_id, choice_index)
		if proof.is_empty():
			return false
		receipt.merge(proof)
	if event_id.begins_with("arc_y2_autumn_"):
		var answers := preload("res://systems/AutumnMeetings.gd").new().current_read(event_id)
		if choice_index != 0 or not answers.get("autumn_answers") is String:
			return false
		receipt.merge(answers)
	if not applied.is_empty():
		receipt["applied_tuple"] = applied["tuple"]
		receipt["applied_sequence"] = applied["sequence"]
	if is_full_run() and event.has("year_scene_year"):
		# Bind the actual curated scene, not the catalog's placeholder option.
		receipt["year_scene"] = (choice.get("year_scene", {}) as Dictionary).duplicate(true)
	var turn_key := str(GameState.turn)
	var reads: Dictionary = state["read_receipts"]
	var turn_reads: Array = reads.get(turn_key, [])
	# Expression previews are state-free. Remember their authored index only once the
	# player leaves the result, alongside the existing read receipt.
	if expression:
		GameState.record_scene_fact(event_id, choice_index)
	turn_reads.append(receipt.duplicate(true))
	reads[turn_key] = turn_reads
	(chain["closed_results"] as Array).append(receipt.duplicate(true))
	pending.pop_front()
	if not follow_up.is_empty():
		pending.push_front(follow_up)
	if is_full_run() and not expression:
		HANBIT.completed(event_id, GameState.turn, GameState.flags, choice_index)
	_store(state)
	return true


## An old save may already be waiting inside the casino on the strength of a
## hold'em visit. Remove only its as-yet unanswered root, keeping other reads.
static func drop_unearned_last_table() -> bool:
	const ID := "gamble_y5_last_table"
	if not is_full_run() or not valid_session():
		return false
	if not _applied_choice_witness(ID, 0, GameState.turn).is_empty() or not _applied_choice_witness(ID, 1, GameState.turn).is_empty():
		return false
	return _drop_unanswered_root(ID)


## Old demo saves may stop on either side of a venue choice. Preserve the
## applied result witness and cash, or release only the still-unanswered root.
static func finish_unavailable_venue_root(id: String) -> bool:
	if preload("res://systems/GambleBranchBeats.gd").story_available_in_build(id) or not is_full_run() or not valid_session():
		return false
	var choices: Array = DataRegistry.find_event(id).get("choices", [])
	for i in choices.size():
		if not _applied_choice_witness(id, i, GameState.turn).is_empty():
			return close_result(id, i, GameState.is_expression_choice(choices[i]))
	return _drop_unanswered_root(id)


static func _drop_unanswered_root(id: String) -> bool:
	var state := snapshot()
	var chain: Dictionary = state.chain
	if chain.is_empty() or chain.closed or chain.pending_event_ids.is_empty():
		return false
	if chain.pending_event_ids.front() != id or not chain.roots.has(id):
		return false
	chain.pending_event_ids.pop_front()
	chain.roots.erase(id)
	if chain.roots.is_empty():
		state.chain = {}
	_store(state)
	return true


static func close_chain() -> bool:
	# The reader calls this only after StoryMode's real queue has been exhausted.
	# Separately tracking authored follow-ups prevents a root result from serving
	# as proof that its still-unread follow-up was completed.
	if not valid_session():
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state):
		return false
	var chain: Dictionary = state["chain"]
	if chain.is_empty() or not (chain["pending_event_ids"] as Array).is_empty():
		return false
	if bool(chain["closed"]):
		return true
	chain["closed"] = true
	_store(state)
	return true


static func read_quiet_month(month: int) -> bool:
	return _session_state().get("quiet_readings", {}).has(str(month))


static func finish_quiet_reading(month: int) -> void:
	var state := snapshot()
	var quiet: Dictionary = state.get("quiet_readings", {})
	quiet[str(month)] = GameState.turn
	state["quiet_readings"] = quiet
	_store(state)


static func ready_to_advance() -> bool:
	if not valid_session():
		return false
	var state := snapshot()
	if not _current_uncompleted_turn(state) or GameState.is_game_over \
			or not pending_activity_id().is_empty():
		return false
	var chain: Dictionary = state["chain"]
	if not chain.is_empty() and not bool(chain["closed"]):
		return false
	return _required_reads_closed(state, GameState.turn)


static func _required_reads_closed(state: Dictionary, at_turn: int) -> bool:
	# These are actual product readers, not entry flags. Other weeks retain the
	# existing MainGame arc selector; an empty week needs no invented choice.
	if at_turn == 1:
		return not _read_record(state, 1, "story_flashforward").is_empty() \
			and not _read_record(state, 1, "chapter_card_33").is_empty()
	if at_turn == 4:
		return not _read_record(state, 4, "arc_temptation_01").is_empty()
	if at_turn == 8:
		var consequence_id := ""
		if bool(GameState.flags.get("lent_account", false)):
			consequence_id = "arc_temptation_fallout"
		elif bool(GameState.flags.get("kept_clean_hands", false)):
			consequence_id = "arc_temptation_clean"
		return not consequence_id.is_empty() \
			and not _read_record(state, 8, consequence_id).is_empty()
	if at_turn == 9 and state.get("profile", null) in [PROFILE_THIRD_MONTH, PROFILE_FULL]:
		return not _read_record(state, 9, "arc_intro_04_hyunsu").is_empty() \
			and not _read_record(state, 9, "arc_chapter1_close").is_empty()
	return true


# MainGame plays the regular load as well as dated shifts before closing.
# Calendar-only simulations do not own UI. Saved receipts win on retry.
static func booked_work(week: int) -> int:
	# The W8 answer replaces the regular loading shift. W3 and the two
	# overtime dates are additional. A monthly office salary is not a gig.
	var state := _session_state()
	var regular := int(GameState.current_job.is_empty())
	if week == 8:
		var answer := _read_record(state, week, "arc_temptation_clean")
		if not answer.is_empty():
			regular = int(int(answer.choice_index) == 0)
	var extra := HANBIT.BUDGET.extra_due(week)
	return regular + int(extra) + int(preload("res://systems/YearOneFilm.gd").shift_booked(week)) + int(_dinner_shift_worked(state, week))


static func fieldwork_due(week: int) -> String:
	if week != GameState.turn or not is_full_run():
		return ""
	var state := _session_state()
	var key := str(week)
	if state["routine_receipts"].has(key) or GameState.flags.get(preload("res://systems/LivingBudget.gd").WORK, {}).has(key):
		return ""
	if week == 3 and preload("res://systems/YearOneFilm.gd").shift_booked(week):
		return "dock"
	if week == 8 and _integer_equals(_read_record(state, 8, "arc_temptation_clean").get("choice_index"), 0):
		return "night"
	if HANBIT.BUDGET.extra_due(week):
		return "extra"
	if _dinner_shift_worked(state, week):
		return "relief"
	if week in [1, 5] and GameState.current_job.is_empty() and not GameState.flags.get("living_weeks", {}).has(key):
		return "intro" if week == 1 else "regular"
	return ""


# The work receipt already includes all scheduled day wages. Only quote the
# other automatic effects here, including freelance income due this week.
static func field_adjustments(week: int) -> Dictionary:
	var state := _session_state()
	var regular := GameState.current_job.is_empty()
	if week == 8:
		var answer := _read_record(state, week, "arc_temptation_clean")
		if not answer.is_empty():
			regular = int(answer.choice_index) == 0
	var result := {"health": APPROVED_RECOVERY.health + (APPROVED_UNEMPLOYED.health if regular else 0),
		"mental": APPROVED_RECOVERY.mental + (0 if week == 8 and not regular else APPROVED_EMPLOYED.mental),
		"money": PROPERTY_SHARE if _property_share_due(state, week) else 0}
	if _installment_due(state, week):
		for key in INSTALLMENT:
			result[key] += INSTALLMENT[key]
	return result


static func apply_background_for_turn(expected_turn: int) -> bool:
	if GameState.turn != expected_turn or not ready_to_advance() or not fieldwork_due(expected_turn).is_empty():
		return false
	var state := snapshot()
	var receipts: Dictionary = state["routine_receipts"]
	var turn_key := str(expected_turn)
	if receipts.has(turn_key):
		return str((receipts[turn_key] as Dictionary).get("status", "")) == "applied"
	var effects := _approved_background_effects()
	if effects.is_empty() or not _valid_background_snapshot(_background_stat_snapshot()):
		return false
	var job_id := str(GameState.current_job.get("id", ""))
	if not GameState.current_job.is_empty() \
			and (not GameState.current_job.get("id", null) is String or job_id.is_empty()):
		return false
	var receipt := {
		"turn": expected_turn,
		"source": ROUTINE_SOURCE,
		"job_id": job_id,
		"status": "reserved",
		"units": [],
		"effects": {},
	}
	# Reserve before stats_changed can re-enter a consumer. A reserved/corrupt
	# receipt fails closed; it never licenses a second application.
	receipts[turn_key] = receipt.duplicate(true)
	_store(state)
	var scheduled := ["livelihood", "recovery"]
	if _installment_due(state, expected_turn):
		scheduled.append("side_work")
		effects["side_work"] = INSTALLMENT
	if preload("res://systems/YearOneFilm.gd").shift_booked(expected_turn):
		receipt["warehouse_pay"] = preload("res://systems/YearOneFilm.gd").SHIFT_PAY
		effects["livelihood"]["money"] = int(effects["livelihood"].get("money", 0)) + int(receipt.warehouse_pay)
	if _dinner_shift_worked(state, expected_turn):
		receipt["relief_shift_cash"] = APPROVED_UNEMPLOYED.money
		effects["livelihood"]["money"] = int(effects["livelihood"].get("money", 0)) + APPROVED_UNEMPLOYED.money
	if _property_share_due(state, expected_turn):
		receipt["property_share"] = PROPERTY_SHARE
		effects["livelihood"]["money"] = int(effects["livelihood"].get("money", 0)) + PROPERTY_SHARE
	# The night shift pays when the work week closes, through the weekly receipt.
	if expected_turn == 8:
		var decision := _read_record(state, 8, "arc_temptation_clean")
		if not decision.is_empty():
			var worked := int(decision["choice_index"]) == 0
			receipt["night_shift_worked"] = worked
			effects["livelihood"] = APPROVED_UNEMPLOYED if worked else {}
	var total: Dictionary = {}
	for kind in scheduled:
		var requested: Dictionary = effects[kind]
		var before := _background_stat_snapshot()
		GameState.apply_effects(requested)
		var after := _background_stat_snapshot()
		var actual: Dictionary = {}
		for key in requested:
			actual[key] = after[key] - before[key]
			total[key] = total.get(key, 0) + actual[key]
		(receipt["units"] as Array).append({
			"kind": kind,
			"requested_effects": requested.duplicate(true),
			"effects": actual,
			"before": before,
			"after": after,
		})
	receipt["effects"] = total
	receipt["status"] = "applied"
	# Preserve any independently emitted flags. Only this owned marker is written.
	state = snapshot()
	(state["routine_receipts"] as Dictionary)[turn_key] = receipt
	_store(state)
	if receipt.has("property_share"):
		var label: String = preload("res://locale/year_three_choices.json").data.share[LocaleManager.language]
		GameState.add_log("%s  +%s" % [label, LocaleManager.format_money(PROPERTY_SHARE)], "event")
	return true


static func _commission_week_free(state: Dictionary, week: int) -> bool:
	if week in range(188, 193) or week >= 238:
		return false
	for entry in state["read_receipts"].get(str(week), []):
		var id := str(entry["event_id"])
		if id.begins_with("arc_date_") or id.begins_with("arc_season_") or "first_kiss" in id \
				or "wedding_night" in id or "wedding_day" in id \
				or id.begins_with("arc_father_passing") or "hospital" in id:
			return false
	return true


static func _commission_accepted_week(state: Dictionary) -> int:
	for key in state["read_receipts"]:
		var decision := _read_record(state, int(key), COMMISSION_CLIENT)
		if int(decision.get("choice_index", -1)) == 2:
			return int(key)
	return 0


static func _installment_due(state: Dictionary, week: int) -> bool:
	if state.get("profile") != PROFILE_FULL or not GameState.flags.get("freelance_installments", false):
		return false
	var accepted := _commission_accepted_week(state)
	if accepted == 0 or week <= accepted or not _commission_week_free(state, week):
		return false
	var delivered := 0
	for receipt in state["routine_receipts"].values():
		if receipt["units"].size() == 3:
			delivered += 1
	return delivered < 4


static func complete_turn(expected_turn: int) -> bool:
	if not valid_session() or expected_turn < 1 or expected_turn > last_turn() \
			or GameState.turn != expected_turn + 1 \
			or not pending_activity_id().is_empty():
		return false
	var state := snapshot()
	var completed: Dictionary = state["completed_turns"]
	if completed.has(str(expected_turn)):
		return int(state["last_completed_turn"]) == expected_turn
	if int(state["last_completed_turn"]) != expected_turn - 1:
		return false
	var routines: Dictionary = state["routine_receipts"]
	if not routines.has(str(expected_turn)) \
			or str((routines[str(expected_turn)] as Dictionary).get(
				"status", "")) != "applied":
		return false
	var chain: Dictionary = state["chain"]
	if not chain.is_empty() and not bool(chain["closed"]):
		return false
	completed[str(expected_turn)] = {
		"turn": expected_turn, "next_turn": expected_turn + 1,
	}
	state["last_completed_turn"] = expected_turn
	state["chain"] = {}
	_store(state)
	return true


static func _environment_allowed(profile: String = PROFILE) -> bool:
	if BuildFlavorScript.is_year_one_demo():
		return profile == PROFILE_FULL and not DemoCoreLoopV2Script.requested()
	if BuildFlavorScript.build_flavor_id() != "full" \
			or DemoCoreLoopV2Script.requested():
		return false
	if profile == PROFILE_FULL:
		return true
	if profile not in [PROFILE, PROFILE_THIRD_MONTH]:
		return false
	var qa_namespace := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	var pattern := RegEx.new()
	return pattern.compile(
		"^GangnamDream_StoryNameplateQA_[0-9a-f]{32}$") == OK \
		and pattern.search(qa_namespace) != null \
		and bool(ProjectSettings.get_setting(
			"application/config/use_custom_user_dir", false)) \
		and str(ProjectSettings.get_setting(
			"application/config/custom_user_dir_name", "")) == qa_namespace \
		and OS.get_user_data_dir().get_file() == qa_namespace


static func _pristine_start(profile: String = PROFILE) -> bool:
	return GameState.turn == 1 and GameState.week_of_month == 1 \
		and GameState.month == 1 and GameState.year == 2026 \
		and GameState.age == 33 and not GameState.is_game_over \
		and GameState.events_seen == 0 and GameState.event_log.is_empty() \
		and _pristine_flags(profile) and GameState.current_job.is_empty() \
		and float(GameState.monthly_income) == 0.0 \
		and GameState.pending_story_queue.is_empty() \
		and GameState.pending_weekly_commitment.is_empty() \
		and GameState.weekly_commitments.is_empty() \
		and GameState.action_records_this_week.is_empty() \
		and not GameState.returning_from_story


static func _pristine_flags(profile: String) -> bool:
	if profile != PROFILE_FULL:
		return GameState.flags.is_empty()
	# Match start_new_game's exact NG+ producer; do not erase its rewards or
	# accept unrelated flags. Existing owned saves never enter this fresh check.
	var expected: Dictionary = {}
	var previous_runs := int(MetaProgression.data.get("total_runs", 0))
	if previous_runs >= 1:
		expected["is_repeat_run"] = true
	if previous_runs >= 4:
		expected["is_veteran_run"] = true
	if GameState.flags.size() != expected.size():
		return false
	for key in expected:
		var value: Variant = GameState.flags.get(key, null)
		if not value is bool or not value:
			return false
	return true


static func _store(state: Dictionary) -> void:
	GameState.flags[STATE_KEY] = state.duplicate(true)


static func _current_uncompleted_turn(state: Dictionary) -> bool:
	return GameState.turn >= 1 and GameState.turn <= _last_turn_for_state(state) \
		and GameState.turn == int(state["last_completed_turn"]) + 1


static func _property_share_due(state: Dictionary, week: int) -> bool:
	var contract := _read_record(state, week - PROPERTY_TERM, PROPERTY_OFFER)
	return contract.get("deferred_share") == true and int(contract.get("choice_index", -1)) in [0, 1]


static func _read_record(state: Dictionary, at_turn: int, event_id: String) -> Dictionary:
	var reads: Dictionary = state.get("read_receipts", {})
	var records: Variant = reads.get(str(at_turn), [])
	if not records is Array:
		return {}
	for raw_record in records:
		if raw_record is Dictionary \
				and str((raw_record as Dictionary).get("event_id", "")) == event_id:
			return raw_record as Dictionary
	return {}


static func _applied_choice_exists(event_id: String, choice_index: int, at_turn: int) -> bool:
	for raw_record in GameState.event_log:
		if not raw_record is Dictionary:
			continue
		var record: Dictionary = raw_record
		if str(record.get("event_id", "")) == event_id \
				and _integer_equals(record.get("turn", null), at_turn) \
				and _integer_equals(record.get("choice_index", null), choice_index):
			return true
	return false


static func _applied_choice_witness(
		event_id: String, choice_index: int, at_turn: int) -> Dictionary:
	# events_seen is the existing cumulative non-expression choice counter. The
	# retained log may start later after a cold load; its absolute ordinal does not.
	var log_size := GameState.event_log.size()
	if GameState.events_seen < log_size:
		return {}
	var witness: Dictionary = {}
	for log_index in range(log_size):
		var raw: Variant = GameState.event_log[log_index]
		if not raw is Dictionary:
			continue
		var record: Dictionary = raw
		if record.get("event_id", null) != event_id \
				or not _integer_equals(record.get("turn", null), at_turn) \
				or not _integer_equals(record.get("choice_index", null), choice_index):
			continue
		if not witness.is_empty():
			return {}
		witness = {
			"tuple": {"turn": at_turn, "event_id": event_id, "choice_index": choice_index},
			"sequence": GameState.events_seen - log_size + log_index + 1,
		}
		if record.has("late_story"):
			witness.late_story = record.late_story
		if record.has("last_coin"):
			witness.last_coin = record.last_coin
		if record.has("first_day"):
			witness.first_day = record.first_day
		if record.has("changwon"):
			witness.changwon = record.changwon
		if record.has("door212"):
			witness.door212 = record.door212
		if record.has("three_paths"):
			witness.three_paths = record.three_paths
		if record.has("arrival"):
			witness.arrival = record.arrival
		if record.has("guarantor"):
			witness.guarantor = record.guarantor
		if record.get("december_call",false):
			witness.december_call = true
		if record.has("picnic"):
			witness.picnic = record.picnic
	return witness


static func _read_application_valid(record: Dictionary, at_turn: int) -> bool:
	if bool(record.get("expression", false)):
		return true
	var event_id := str(record.get("event_id", ""))
	var choice_index := int(record.get("choice_index", -1))
	if not is_full_run():
		return _applied_choice_exists(event_id, choice_index, at_turn)
	var raw_tuple: Variant = record.get("applied_tuple", null)
	var sequence: Variant = record.get("applied_sequence", null)
	if not raw_tuple is Dictionary or (raw_tuple as Dictionary).size() != 3 \
			or not _integer_equals((raw_tuple as Dictionary).get("turn", null), at_turn) \
			or (raw_tuple as Dictionary).get("event_id", null) != event_id \
			or not _integer_equals((raw_tuple as Dictionary).get("choice_index", null), choice_index) \
			or not _bounded_integer(sequence, 1, GameState.events_seen):
		return false
	var witness := _applied_choice_witness(event_id, choice_index, at_turn)
	if not witness.is_empty():
		if record.get("late_story") != witness.get("late_story"): return false
		if record.get("last_coin") != witness.get("last_coin"): return false
		if record.get("first_day") != witness.get("first_day"): return false
		if record.get("changwon") != witness.get("changwon"): return false
		if record.get("door212") != witness.get("door212"): return false
		if record.get("three_paths") != witness.get("three_paths"): return false
		return _integer_equals(sequence, int(witness["sequence"]))
	# A conflicting retained entry is never replaced by a historical assertion.
	if _applied_choice_exists(event_id, choice_index, at_turn):
		return false
	var last: Variant = _session_state().get("last_completed_turn", null)
	if not _bounded_integer(last, 0, GameState.RUN_TURN_LIMIT) \
			or at_turn > int(last) or GameState.event_log.size() < SAVED_EVENT_LOG_LIMIT:
		return false
	var lost_prefix := GameState.events_seen - GameState.event_log.size()
	if lost_prefix <= 0 or int(sequence) > lost_prefix:
		return false
	# Only the genuinely truncated prefix is historical. Current/open-chain
	# results and entries still inside the retained suffix require the real log.
	var previous_turn := at_turn
	for raw in GameState.event_log:
		if not raw is Dictionary:
			return false
		var logged: Dictionary = raw
		if not _bounded_integer(logged.get("turn", null), previous_turn, GameState.turn) \
				or not logged.get("event_id", null) is String \
				or str(logged["event_id"]).is_empty() \
				or not _bounded_integer(logged.get("choice_index", null), 0, 2147483647):
			return false
		previous_turn = int(logged["turn"])
	return true


# A later accepted offer supersedes the initial refusal. Use the first
# record per week and the last recognized response across those weeks.
static func year_one_first_line_outcome() -> String:
	var state := _session_state()
	var outcome := ""
	var accepted := false
	var refused := false
	for week in range(1, 9):
		var offer := _read_record(state, week, "arc_temptation_01")
		if week == 4 and int(offer.get("choice_index", -1)) == 0:
			refused = true
		if int(offer.get("choice_index", -1)) == 1:
			accepted = true
		var aftermath := _read_record(state, week, "arc_temptation_fallout")
		match int(aftermath.get("choice_index", -1)):
			0: outcome = "returned"
			1: outcome = "handed_over"
	if accepted:
		return outcome
	return "refused" if refused else ""


static func read_through(event_id: String, last_week: int) -> bool:
	return read_in_session(_session_state(), event_id, last_week)


static func read_in_session(state: Dictionary, event_id: String, last_week: int) -> bool:
	for week in range(1, last_week + 1):
		if not _read_record(state, week, event_id).is_empty():
			return true
	return false


static func live_follow_up_id(event_id: String) -> String:
	# A chip exchange opens the playable table first. Only a pre-update
	# chain that already entered the late-night scene owns this old edge.
	if event_id == CASINO_CLOCKS and is_full_run():
		var casino_chain: Dictionary = _session_state().get("chain", {})
		if event_id in casino_chain.get("pending_event_ids", []):
			return event_id
		for record in casino_chain.get("closed_results", []):
			if record is Dictionary and record.get("event_id") == event_id:
				return event_id
		return ""
	# A repeat player can walk past the window. Only entering the shop
	# starts the week. Keep a queued or already completed pre-update cut.
	if event_id == "arc_daeun_01_meet" and is_full_run() and GameState.flags.get("daeun_entered_shop", false):
		var store_chain: Dictionary = _session_state().get("chain", {})
		if event_id in store_chain.get("pending_event_ids", []):
			return event_id
		for entry in store_chain.get("closed_results", []):
			if entry.get("event_id") == event_id:
				return event_id
		return "ep4_tuna"
	if event_id == "arc_final_week" and is_full_run():
		const FINALE := preload("res://systems/Chapter5FinaleRoute.gd")
		# The calendar advances to 241 before the terminal chain is sealed.
		# Replay the recipient already read, including pre-update solo saves.
		var session := _session_state()
		if not _read_record(session,240,FINALE.JIYEON_OUTBOUND).is_empty():
			return FINALE.JIYEON_OUTBOUND
		if not _read_record(session,240,event_id).is_empty(): return event_id
		var chain: Variant = session.get("chain")
		if chain is Dictionary and chain.get("turn") == 240 and event_id in chain.get("pending_event_ids", []):
			return event_id
		return FINALE.live_outbound(event_id)
	if event_id == "arc_hyunsu_night_talk" and is_full_run():
		var state := _session_state()
		for week in range(1, mini(20, GameState.turn)):
			if not _read_record(state, week, event_id).is_empty():
				return ""
	return event_id


static func _follow_up_id(choice: Dictionary) -> String:
	var required: Variant = choice.get("follow_up_requires_flags", [])
	if not required is Array:
		return ""
	for raw_flag in required as Array:
		if not raw_flag is String or str(raw_flag).is_empty() \
				or not bool(GameState.flags.get(raw_flag, false)):
			return ""
	return live_follow_up_id(str(choice.get("follow_up_event", "")))


static func _pending_authored_follow_up(chain: Dictionary) -> String:
	var closed_results: Array = chain["closed_results"]
	if closed_results.is_empty():
		return ""
	var last: Dictionary = closed_results.back()
	var previous: Dictionary = DataRegistry.find_event(last["event_id"])
	var choices := _event_choices(previous,last.has("three_paths"),last.has("changwon"),last.has("last_coin"),last.has("late_story"))
	var index := int(last["choice_index"])
	return _follow_up_id(choices[index]) if index >= 0 and index < choices.size() else ""


static func _event_choices(event: Dictionary, three_paths := false, changwon := false, last_coin := false, late := false) -> Array:
	if late and not event.is_empty(): return LATE_STORY.catalog(event)
	if last_coin and not event.is_empty(): return LAST_COIN.catalog(event)
	if changwon: return CHANGWON.catalog(event)
	if three_paths and not event.is_empty(): return THREE.catalog(event)
	if is_full_run() and event.has("year_scene_year"):
		var year_index: Variant = event.get("year_scene_year", null)
		return GameState.build_year_scene_choices(int(year_index)) \
			if _bounded_integer(year_index, 1, 5) else []
	var choices: Variant = event.get("choices", [])
	return choices if choices is Array else []


static func _source_read_valid(state: Dictionary, at_turn: int, event_id: String,
		choice_index: int) -> bool:
	var read := _read_record(state, at_turn, event_id)
	return not read.is_empty() and _integer_equals(read.get("choice_index", null), choice_index) \
		and read.get("expression", null) is bool and not bool(read["expression"]) \
		and _read_application_valid(read, at_turn)


## The (event, choice) read on `at_turn` that may open `activity_id`, or [].
static func _activity_source(state: Dictionary, at_turn: int, activity_id: String) -> Array:
	for pair in ACTIVITY_SOURCES.get(activity_id, []):
		if _source_read_valid(state, at_turn, str(pair[0]), int(pair[1])):
			return pair
	return []


static func _valid_activity_receipts(state: Dictionary, last: int) -> bool:
	if state.get("profile", null) != PROFILE_FULL:
		return true
	var raw_receipts: Variant = state.get("activity_receipts", {})
	if not raw_receipts is Dictionary:
		return false
	var receipts: Dictionary = raw_receipts
	for raw_key in receipts:
		if not raw_key is String or not str(raw_key).is_valid_int() \
				or str(int(raw_key)) != raw_key:
			return false
		var at_turn := int(raw_key)
		var raw_receipt: Variant = receipts[raw_key]
		if at_turn < 1 or at_turn > mini(last + 1, GameState.RUN_TURN_LIMIT) \
				or not raw_receipt is Dictionary:
			return false
		var receipt: Dictionary = raw_receipt
		var activity_id := str(receipt.get("activity_id", ""))
		var source_event: String = str(receipt.get("source_event_id", ""))
		var source_choice: Variant = receipt.get("choice_index", null)
		var listed := false
		for pair in ACTIVITY_SOURCES.get(activity_id, []):
			if str(pair[0]) == source_event and _integer_equals(source_choice, int(pair[1])):
				listed = true
		if not listed or not _source_read_valid(state, at_turn, source_event, int(source_choice)) \
				or not _integer_equals(receipt.get("turn", null), at_turn) \
				or not _bounded_integer(receipt.get("rounds", null), 0, 2147483647):
			return false
		if receipt.has("trade_book") and (activity_id != "trading_floor" or receipt.get("status") == "pending" \
				or not TRADING_SESSION.valid(receipt["trade_book"], int(receipt["rounds"]))):
			return false
		var net: Variant = receipt.get("net", null)
		if not (net is int or net is float) or not is_finite(float(net)) \
				or float(net) != floor(float(net)):
			return false
		var rounds := int(receipt["rounds"])
		var bank_activity: bool = receipt.get("trade_book", {}).has("bank")
		match receipt.get("status", null):
			"pending":
				var chain: Dictionary = state["chain"]
				if at_turn != last + 1 or GameState.turn != at_turn \
						or rounds != 0 or float(net) != 0.0 \
						or pending_activity_id() != activity_id \
						or chain.is_empty() or not bool(chain["closed"]) \
						or (state["routine_receipts"] as Dictionary).has(raw_key):
					return false
			# A settled receipt only forbids a pending flag on its own week. An
			# earlier week's settled racetrack must not void tonight's casino.
			"closed":
				if (rounds <= 0 and not bank_activity) or (at_turn == last + 1 and not pending_activity_id().is_empty()):
					return false
			"cancelled":
				if rounds != 0 or bank_activity or (at_turn == last + 1 and not pending_activity_id().is_empty()):
					return false
			_:
				return false
	return true


static func _calendar_values_match(profile: String, at_turn: int, week: Variant,
		month: Variant, year: Variant, age: Variant) -> bool:
	if profile == PROFILE_FULL:
		var month_index := int((at_turn - 1) / 4.0)
		var years_elapsed := int(month_index / 12.0)
		return at_turn >= 1 and at_turn <= GameState.RUN_TURN_LIMIT + 1 \
			and _integer_equals(week, (at_turn - 1) % 4 + 1) \
			and _integer_equals(month, month_index % 12 + 1) \
			and _integer_equals(year, 2026 + years_elapsed) \
			and _integer_equals(age, 33 + years_elapsed)
	if profile in [PROFILE, PROFILE_THIRD_MONTH]:
		var preview_limit := MAX_TURN if profile == PROFILE else THIRD_MONTH_MAX_TURN
		return at_turn >= 1 and at_turn <= preview_limit + 1 \
			and week == (at_turn - 1) % 4 + 1 \
			and month == 1 + int((at_turn - 1) / 4.0) and year == 2026 and age == 33
	return false


static func _approved_background_effects() -> Dictionary:
	# Reuse the approved balance data, never V2's plan/controller/receipt engine.
	var routine: Variant = DataRegistry.demo_core_loop_v2.get("routine", {})
	if not routine is Dictionary:
		return {}
	var options: Variant = (routine as Dictionary).get("options", {})
	if not options is Dictionary:
		return {}
	var livelihood: Variant = (options as Dictionary).get("livelihood", {})
	var recovery: Variant = (options as Dictionary).get("recovery", {})
	if not livelihood is Dictionary or not recovery is Dictionary:
		return {}
	var branches: Variant = (livelihood as Dictionary).get("weekly_effects", {})
	var recovery_effects: Variant = (recovery as Dictionary).get("weekly_effects", {})
	if not branches is Dictionary \
			or not _effect_values_match((branches as Dictionary).get(
				"unemployed", null), APPROVED_UNEMPLOYED) \
			or not _effect_values_match((branches as Dictionary).get(
				"employed", null), APPROVED_EMPLOYED) \
			or not _effect_values_match(recovery_effects, APPROVED_RECOVERY):
		return {}
	var employment_key := "unemployed" \
		if GameState.current_job.is_empty() else "employed"
	return {
		"livelihood": ((branches as Dictionary)[employment_key] as Dictionary).duplicate(true),
		"recovery": (recovery_effects as Dictionary).duplicate(true),
	}


static func _background_stat_snapshot() -> Dictionary:
	return {
		"money": float(GameState.money), "health": int(GameState.health),
		"mental": int(GameState.mental),
		"work_performance": int(GameState.work_performance),
	}


static func _effect_values_match(raw: Variant, expected: Dictionary) -> bool:
	if not raw is Dictionary or (raw as Dictionary).size() != expected.size():
		return false
	for key in expected:
		if not _integer_equals((raw as Dictionary).get(key, null), int(expected[key])):
			return false
	return true


static func _integer_equals(value: Variant, expected: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) \
		and float(value) == float(expected)


static func _bounded_integer(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) \
		and float(value) == floor(float(value)) \
		and float(value) >= minimum and float(value) <= maximum


static func _dinner_shift_worked(state: Dictionary, week: int) -> bool:
	return _read_record(state, week, "arc_sangchul_human").get("choice_index", -1) == 3


static func _valid_routine_receipt(receipt: Dictionary, at_turn: int, state: Dictionary) -> bool:
	if not _integer_equals(receipt.get("turn", null), at_turn) \
			or receipt.get("source", null) != ROUTINE_SOURCE \
			or not receipt.get("job_id", null) is String \
			or receipt.get("status", null) != "applied" \
			or not receipt.get("effects", null) is Dictionary \
			or not receipt.get("units", null) is Array \
			or (receipt["units"] as Array).size() not in [2, 3]:
		return false
	var approved: Dictionary = APPROVED_UNEMPLOYED \
		if str(receipt["job_id"]).is_empty() else APPROVED_EMPLOYED
	var total: Dictionary = {}
	var previous_after: Dictionary = {}
	var kinds := ["livelihood", "recovery", "side_work"]
	if receipt.has("night_shift_worked"):
		if at_turn != 8 or not receipt["night_shift_worked"] is bool:
			return false
		var decision := _read_record(state, 8, "arc_temptation_clean")
		var expected_index := 0 if receipt["night_shift_worked"] else 1
		if not _integer_equals(decision.get("choice_index"), expected_index):
			return false
		approved = APPROVED_UNEMPLOYED if receipt["night_shift_worked"] else {}
	elif at_turn == 8 and _integer_equals(_read_record(state, 8, "arc_temptation_clean").get("choice_index"), 1):
		# This option did not exist in saves predating the shift receipt.
		return false
	if preload("res://systems/YearOneFilm.gd").shift_booked(at_turn):
		if not _integer_equals(receipt.get("warehouse_pay"), preload("res://systems/YearOneFilm.gd").SHIFT_PAY):
			return false
		approved = approved.duplicate()
		approved["money"] = int(approved.get("money", 0)) + int(receipt.warehouse_pay)
	elif receipt.has("warehouse_pay"):
		return false
	if _dinner_shift_worked(state, at_turn):
		if not _integer_equals(receipt.get("relief_shift_cash"), APPROVED_UNEMPLOYED.money):
			return false
		approved = approved.duplicate()
		approved["money"] = int(approved.get("money", 0)) + APPROVED_UNEMPLOYED.money
	elif receipt.has("relief_shift_cash"):
		return false
	if _property_share_due(state, at_turn):
		if not _integer_equals(receipt.get("property_share"), PROPERTY_SHARE):
			return false
		approved = approved.duplicate()
		approved["money"] = int(approved.get("money", 0)) + PROPERTY_SHARE
	elif receipt.has("property_share"):
		return false
	var approved_units := [approved, APPROVED_RECOVERY, INSTALLMENT]
	for unit_index in (receipt["units"] as Array).size():
		var raw_unit: Variant = (receipt["units"] as Array)[unit_index]
		if not raw_unit is Dictionary:
			return false
		var unit: Dictionary = raw_unit
		var kind: String = kinds[unit_index]
		var requested: Dictionary = approved_units[unit_index]
		if unit.get("kind", null) != kind \
				or not _effect_values_match(unit.get("requested_effects", null), requested) \
				or not unit.get("effects", null) is Dictionary \
				or not _valid_background_snapshot(unit.get("before", null)) \
				or not _valid_background_snapshot(unit.get("after", null)):
			return false
		var before: Dictionary = unit["before"]
		var after: Dictionary = unit["after"]
		var actual: Dictionary = unit["effects"]
		if actual.size() != requested.size() \
				or (unit_index > 0 and before != previous_after):
			return false
		for key in before:
			var delta := int(requested.get(key, 0))
			var expected := float(before[key]) + delta
			if key != "money":
				expected = clampf(expected, 0.0, 100.0)
			if not _integer_equals(after[key], int(expected)):
				return false
			if requested.has(key):
				var actual_delta := int(after[key]) - int(before[key])
				if not _integer_equals(actual.get(key, null), actual_delta):
					return false
				total[key] = int(total.get(key, 0)) + actual_delta
		previous_after = after
	return _effect_values_match(receipt["effects"], total)


static func _valid_background_snapshot(raw: Variant) -> bool:
	if not raw is Dictionary or (raw as Dictionary).size() != 4:
		return false
	var values: Dictionary = raw
	var cash: Variant = values.get("money", null)
	if not (cash is int or cash is float) or not is_finite(float(cash)) \
			or float(cash) != floor(float(cash)):
		return false
	for key in ["health", "mental", "work_performance"]:
		if not _bounded_integer(values.get(key, null), 0, 100):
			return false
	return true


static func _valid_state(state: Dictionary) -> bool:
	var final_turn := _last_turn_for_state(state)
	if state.get("profile", null) == PROFILE_FULL \
			and (not _bounded_integer(GameState.turn, 1, GameState.RUN_TURN_LIMIT + 1) \
				or not activity_flags_valid()):
		return false
	if final_turn == 0 or GameState.turn < 1 or GameState.turn > final_turn + 1 \
			or not _calendar_values_match(str(state.get("profile", "")), GameState.turn,
				GameState.week_of_month, GameState.month, GameState.year, GameState.age) \
			or not _integer_equals(state.get("schema", null), SCHEMA_VERSION) \
			or not _integer_equals(state.get("start_turn", null), 1) \
			or not _bounded_integer(state.get("last_completed_turn", null), 0, final_turn):
		return false
	for key in ["chain", "read_receipts", "routine_receipts", "completed_turns"]:
		if not state.get(key, null) is Dictionary:
			return false
	var last := int(state["last_completed_turn"])
	var routines: Dictionary = state["routine_receipts"]
	var completed: Dictionary = state["completed_turns"]
	if completed.size() != last or routines.size() < last \
			or routines.size() > last + 1:
		return false
	for at_turn in range(1, last + 1):
		var raw: Variant = completed.get(str(at_turn), null)
		if not raw is Dictionary \
				or not _integer_equals((raw as Dictionary).get("turn", null), at_turn) \
				or not _integer_equals((raw as Dictionary).get("next_turn", null), at_turn + 1) \
				or not routines.has(str(at_turn)):
			return false
	var delivery_weeks: Array[int] = []
	for raw_key in routines:
		if not raw_key is String or not str(raw_key).is_valid_int():
			return false
		var at_turn := int(raw_key)
		if str(at_turn) != raw_key or at_turn < 1 or at_turn > final_turn \
				or at_turn > last + 1:
			return false
		var raw: Variant = routines[raw_key]
		if not raw is Dictionary:
			return false
		if not _valid_routine_receipt(raw as Dictionary, at_turn, state):
			return false
		if raw["units"].size() == 3:
			delivery_weeks.append(at_turn)
	var reads: Dictionary = state["read_receipts"]
	var applied_sequences: Dictionary = {}
	var has_family_visit := false
	for raw_key in reads:
		if not raw_key is String or not str(raw_key).is_valid_int() \
				or str(int(raw_key)) != raw_key:
			return false
		var at_turn := int(raw_key)
		var raw_records: Variant = reads[raw_key]
		if at_turn < 1 or at_turn > mini(last + 1, final_turn) \
				or not raw_records is Array or (raw_records as Array).size() > 64:
			return false
		var seen: Array = []
		for raw_record in raw_records as Array:
			if not _valid_read_record(raw_record, at_turn):
				return false
			var event_id := str((raw_record as Dictionary)["event_id"])
			if at_turn == 89 and raw_record.has("family_door"):
				has_family_visit = true
			if seen.has(event_id):
				return false
			seen.append(event_id)
			if state.get("profile", null) == PROFILE_FULL \
					and not bool((raw_record as Dictionary)["expression"]):
				var sequence := int((raw_record as Dictionary)["applied_sequence"])
				if applied_sequences.has(sequence):
					return false
				applied_sequences[sequence] = true
	if not delivery_weeks.is_empty():
		var accepted := _commission_accepted_week(state)
		if state.get("profile") != PROFILE_FULL or accepted == 0 or delivery_weeks.size() > 4:
			return false
		for week in delivery_weeks:
			if week <= accepted or not _commission_week_free(state, week):
				return false
	for at_turn in range(1, last + 1):
		if not _required_reads_closed(state, at_turn):
			return false
	const DOOR := preload("res://systems/FamilyDoor.gd")
	var chain: Dictionary = state["chain"]
	if chain.has("family_visit") and not DOOR._chain_is_new(state):
		return false
	if has_family_visit or chain.has("family_visit"):
		if DOOR.history(state) == null:
			return false
	if not chain.is_empty() and not _valid_chain(chain, state, last + 1):
		return false
	if not _valid_activity_receipts(state, last):
		return false
	if routines.has(str(last + 1)) \
			and (not _required_reads_closed(state, last + 1) \
				or (not chain.is_empty() and not bool(chain["closed"]))):
		return false
	if GameState.turn == last + 1:
		return GameState.turn >= 1 and GameState.turn <= final_turn + 1
	# A save may observe the existing calendar producer after advance_calendar
	# but before complete_turn. The already-applied routine licenses completion,
	# not another calendar advance or another income deposit.
	return last < final_turn and GameState.turn == last + 2 \
		and routines.has(str(last + 1)) \
		and (chain.is_empty() or bool(chain["closed"]))


static func _valid_read_record(raw: Variant, at_turn: int) -> bool:
	if not raw is Dictionary:
		return false
	var record: Dictionary = raw
	if not _integer_equals(record.get("turn", null), at_turn) \
			or not record.get("event_id", null) is String \
			or not record.get("expression", null) is bool:
		return false
	var event: Dictionary = DataRegistry.find_event(record["event_id"])
	var choices: Variant = _event_choices(event,record.has("three_paths"),record.has("changwon"),record.has("last_coin"),record.has("late_story"))
	if not choices is Array or not _bounded_integer(
			record.get("choice_index", null), 0, (choices as Array).size() - 1):
		return false
	var choice_index := int(record["choice_index"])
	if record.has("weekend"):
		const WEEKEND := preload("res://systems/DaeunWeekend.gd")
		if not WEEKEND.valid_record(record.event_id,at_turn,choice_index,record.weekend):
			return false
	const PICNIC := preload("res://systems/HanRiverPicnic.gd")
	if record.has("late_story") and not LATE_STORY.valid_record(record.event_id,at_turn,choice_index,record.late_story):
		return false
	if record.has("last_coin") and not LAST_COIN.valid_record(record.event_id,at_turn,choice_index,record.last_coin):
		return false
	if record.has("first_day") and not FIRST_DAY.valid_record(record.event_id,at_turn,choice_index,record.first_day):
		return false
	if record.has("changwon") and not CHANGWON.valid_record(record.event_id,at_turn,choice_index,record.changwon):
		return false
	if record.has("door212") and not NIGHT_DOOR.valid_record(record.event_id,at_turn,choice_index,record.door212):
		return false
	if record.has("three_paths") and not THREE.valid_record(record.event_id,at_turn,choice_index,record.three_paths):
		return false
	if record.has("arrival") and not ARRIVAL.valid_record(record.event_id,at_turn,choice_index,record.arrival):
		return false
	if record.has("guarantor") or record.event_id in GUARANTOR.I.ORDER or record.event_id in [GUARANTOR.S.REPORT,GUARANTOR.S.APPROACH]:
		if not GUARANTOR.valid_record(record.event_id,at_turn,choice_index,record.get("guarantor")):
			return false
	if record.event_id == PICNIC.ID or record.has("picnic"):
		if record.event_id != PICNIC.ID or not PICNIC.valid_record(at_turn,choice_index,record.get("picnic")):
			return false
	if record.has("deadline"):
		const DEADLINE := preload("res://systems/JaehyukDeadline.gd")
		if not DEADLINE.valid_record(record.event_id,at_turn,choice_index,record.deadline):
			return false
	if record.has("family_door"):
		const FAMILY := preload("res://systems/FamilyDoorHistory.gd")
		if not FAMILY.valid_record(record.event_id, at_turn, choice_index, record.family_door):
			return false
	if record.has("autumn_answers") or str(record.event_id).begins_with("arc_y2_autumn_"):
		const AUTUMN := preload("res://systems/AutumnMeetings.gd")
		if choice_index != 0 or not AUTUMN.valid_receipt(record.event_id, at_turn, record.get("autumn_answers")):
			return false
	if record.has("trip_replies"):
		const TRIP := preload("res://systems/JeongseonVisit.gd")
		if record.event_id != TRIP.ARRIVAL or not record.trip_replies is String or not TRIP.valid_ticket(record.trip_replies):
			return false
	if record.has("deferred_share") and (record["deferred_share"] != true or record["event_id"] != PROPERTY_OFFER or choice_index not in [0, 1]):
		return false
	if is_full_run() and event.has("year_scene_year"):
		# The curated rows are rebuilt from the scenes seen in that year so far.
		# Scenes still played after the curation (W237~W240 for year 5, always
		# arc_final_countdown) can reorder them, so the live row at the old index
		# is not the receipt's identity. Bind the receipt to the selection the
		# choice recorded; wrong year, type, scene or extra fields still fail.
		var saved_year_scene: Variant = record.get("year_scene", null)
		if not _bounded_integer(event.get("year_scene_year", null), 1, 5) \
				or not saved_year_scene is Dictionary \
				or (saved_year_scene as Dictionary).size() != 2 \
				or not _integer_equals((saved_year_scene as Dictionary).get("year", null),
					int(event["year_scene_year"])) \
				or not (saved_year_scene as Dictionary).get("scene_id", null) is String \
				or str((saved_year_scene as Dictionary)["scene_id"]).is_empty() \
				or GameState.get_year_scene_selection(int(event["year_scene_year"])) \
					!= str((saved_year_scene as Dictionary)["scene_id"]):
			return false
	var price := record.has("guarantor") and GUARANTOR.PRICE.owns(record.event_id)
	return (GameState.is_expression_choice(choices[choice_index]) and not price) == record["expression"] \
		and _read_application_valid(record, at_turn)


static func _valid_chain(chain: Dictionary, state: Dictionary, at_turn: int) -> bool:
	if not _integer_equals(chain.get("turn", null), at_turn) \
			or not chain.get("closed", null) is bool:
		return false
	for key in ["roots", "pending_event_ids", "closed_results"]:
		if not chain.get(key, null) is Array or (chain[key] as Array).size() > 64:
			return false
	var pending: Array = (chain["roots"] as Array).duplicate()
	if pending.is_empty():
		return false
	var unique_roots: Array = []
	for raw_id in pending:
		if not raw_id is String or str(raw_id).is_empty() \
				or unique_roots.has(raw_id) or DataRegistry.find_event(raw_id).is_empty():
			return false
		unique_roots.append(raw_id)
	var authored_follow_up := ""
	for raw_record in chain["closed_results"] as Array:
		if not _valid_read_record(raw_record, at_turn) or pending.is_empty():
			return false
		var record: Dictionary = raw_record
		var expected := str(pending.pop_front())
		var actual := str(record["event_id"])
		# Only an authored edge can change the queued source ID on replay.
		# A previously read living version stays valid after the father's death.
		var variant_matches := expected == authored_follow_up \
				and not unique_roots.has(expected) and not unique_roots.has(actual) \
				and EventManager.state_variant_source_event_id(actual) == expected \
				and EventManager.live_event_variant_id(expected) == actual
		if (expected != actual and not variant_matches) \
				or _read_record(state, at_turn, actual) != record:
			return false
		var event: Dictionary = DataRegistry.find_event(record["event_id"])
		var choice: Dictionary = _event_choices(event,record.has("three_paths"),record.has("changwon"),record.has("last_coin"),record.has("late_story"))[int(record["choice_index"])]
		authored_follow_up = _follow_up_id(choice)
		if not authored_follow_up.is_empty():
			pending.push_front(authored_follow_up)
	return pending == chain["pending_event_ids"] \
		and (not bool(chain["closed"]) or pending.is_empty())
