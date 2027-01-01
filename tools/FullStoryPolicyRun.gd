extends "res://tools/FullGameRuntimeTrace.gd"
## ORDER-838 D1 — new-story policy runner.
##
## Reuses the product-flow driver in FullGameRuntimeTrace.gd unchanged: fresh
## title, real StoryMode/MainGame controls, keyboard input, no save/flag/money
## injection. The only difference is how a story choice is picked: instead of a
## fixed index per event, a policy scores the *visible* choices from their
## authored effects and wording, with a seeded exploration rate so seeds spread.
##
## Output is the same JSONL trace; `tools/full_story_policy_summary.py` turns a
## set of traces into the ending distribution, M24/M48/M60 assets, gaps and
## decision-free months. This is a measurement tool, not a product gate.

const POLICY_MONEY_UNIT := 100000.0

const MEASURED_ACTIVITIES := [
	"res://scenes/ArubaGame.gd",
	"res://scenes/RaceTrack.gd",
	"res://scenes/HoldemClub.gd",
	"res://scenes/DaiSaiTable.gd",
	"res://scenes/BaccaratTable.gd",
	"res://scenes/RouletteTable.gd",
	"res://scenes/BlackjackTable.gd",
	"res://scenes/SlotMachineGame.gd",
	"res://scenes/BigWheelGame.gd",
	"res://scenes/ScalpingGame.gd",
]

var _policy_rng := RandomNumberGenerator.new()
var _policy_seeded := false
var _policy_pick_by_occurrence: Dictionary = {}
var _declared_choice_ids: Array = []


var _measured_activity_instances := {}

func _ready() -> void:
	get_tree().node_added.connect(_on_activity_added)
	await super._ready()

func _on_activity_added(node: Node) -> void:
	var script: Script = node.get_script()
	if script == null or script.resource_path not in MEASURED_ACTIVITIES:
		return
	# Activities normally randomize in _ready(). Set their private generator after
	# initialization and before the first visit, without changing the product.
	node.ready.connect(_seed_ready_activity.bind(node), CONNECT_ONE_SHOT)

func _seed_ready_activity(node: Node) -> void:
	var path: String = node.get_script().resource_path
	var occurrence := int(_measured_activity_instances.get(path, 0)) + 1
	_measured_activity_instances[path] = occurrence
	var rng: RandomNumberGenerator = node.get("_rng")
	rng.seed = ("%d:%s:%d" % [int(_profile.seed), path, occurrence]).hash()


func _market_snapshot() -> Dictionary:
	var positions := {}
	for asset_id in GameState.portfolio:
		var position: Dictionary = GameState.portfolio[asset_id].duplicate(true)
		position["unit_price"] = GameState.market_prices.get(asset_id, position.get("avg_price", 0.0))
		positions[asset_id] = position
	return {
		"cash": GameState.money,
		"market_context": GameState.market_context.duplicate(true),
		"portfolio": positions,
		"loans": GameState.loans.duplicate(true),
		"net_assets": GameState.get_total_asset_value(),
		"private_bank": {"orthodox": GameState.route_orthodox, "unorthodox": GameState.route_unorthodox,
			"reputation": GameState.reputation, "lesson": bool(GameState.flags.get("investment_lesson_1", false)),
			"access": bool(GameState.flags.get("pb_access", false))},
	}


func _state_snapshot() -> Dictionary:
	var state := super()
	state["market"] = _market_snapshot()
	state["lifetime_peak_net_won"] = float(GameState.peak_asset)
	return state


func _ensure_policy_seed() -> void:
	if _policy_seeded:
		return
	_policy_seeded = true
	_policy_rng.seed = int(_profile.get("seed", 1)) * 7919 + 17


func _choice_policy() -> Dictionary:
	var raw: Variant = _profile.get("choice_policy", {})
	return raw if raw is Dictionary else {}


func _salary_only() -> bool:
	return _profile_id.begins_with("diligent_s")


func _index_only() -> bool:
	return _profile_id.begins_with("trade_index_s")


func _prepare_contract() -> bool:
	if not super():
		return false
	_declared_choice_ids = _profile.get("choice_overrides", {}).keys()
	if _salary_only() or _index_only():
		for key in ["race_bets_per_visit", "casino_spins_per_visit", "holdem_hands_per_visit"]:
			_profile[key] = 0
	return true


func _select_visible_main_action(cards: Array[Button]) -> Button:
	if _salary_only():
		var allowed: Array[Button] = []
		for card in cards:
			if str(card.get_meta("demo_action_id", "")) in ["side_shift", "invest"] or \
					str(card.get_meta("ap_action_fn", "")) in ["_ap_side_job", "_ap_invest"]:
				continue
			allowed.append(card)
		if not allowed.is_empty():
			return super(allowed)
	return super(cards)


# Authored actions that buy a tip, place or continue a wager, or accept a
# table. Spectating, learning, and collecting an already awarded purse stay
# available regardless of their money effects. Indices refer to source choices.
const VOLUNTARY_STORY_BETS := {
	"race_tip_seller_02": 0, "race_number_three": 0, "race_early_lesson": 1,
	"race_big_win": 1, "race_addiction_warning": 1, "race_mentor_truth": 1,
	"race_last_bettor": 1, "holdem_first_visit": 0,
	"jeongseon_big_win_urge": 0, "casino_no_clocks": 1, "casino_comp_offer": 1,
	"gamble_high_room_invite": 0, "gamble_y5_last_table": 0, "gamble_y5_stop_ahead": 1,
}


func _policy_exposure_filter(current: Dictionary, choices: Array, visible: Array[int]) -> Array[int]:
	var market_policy := str(_profile.get("trading_strategy", "")) in ["cycle", "meme_allin", "mania_reader"]
	if not (_salary_only() or _index_only() or market_policy):
		return visible
	var allowed: Array[int] = []
	for index in visible:
		var choice: Dictionary = choices[index]
		var buy: Dictionary = choice.get("market_buy", {})
		if not buy.is_empty() and (_salary_only() or (_index_only() and str(buy.get("asset_id", "")) not in ["sp500", "kospi_etf"])):
			continue
		if _opens_gamble(choices, index) or index == int(VOLUNTARY_STORY_BETS.get(current.get("id", ""), -1)):
			continue
		if _salary_only():
			var flags: Array = choice.get("flags", [])
			if flags.has("freelance_started") or flags.has("freelance_growing") or flags.has("freelance_installments"):
				continue
			if str(current.get("id", "")) == "drama_startup_offer" and index == 0:
				continue
		allowed.append(index)
	if allowed.is_empty():
		_record("policy_forced_exposure", _story_occurrence_id + ":exposure", {
			"event_id": current.get("id", ""), "visible_indices": visible.duplicate(),
		}, TRACE_SCRIPT)
		return visible
	return allowed


func _score_choice(choice: Dictionary, policy: Dictionary) -> float:
	var score := 0.0
	var weights: Dictionary = policy.get("effect_weights", {})
	var effects: Variant = choice.get("effects", {})
	if effects is Dictionary:
		for key in (effects as Dictionary).keys():
			var value := float((effects as Dictionary)[key]) if \
					((effects as Dictionary)[key] is float \
					or (effects as Dictionary)[key] is int) else 0.0
			if str(key) == "money":
				value /= POLICY_MONEY_UNIT
			score += float(weights.get(str(key), 0.0)) * value
	# 834: real trades and identity points are part of what a choice does.
	var mechanics := ""
	if choice.has("market_buy"):
		mechanics += " market_buy"
	if choice.has("market_sell"):
		mechanics += " market_sell"
	var tendency: Variant = choice.get("tendency", {})
	if tendency is Dictionary:
		for kind in (tendency as Dictionary).keys():
			if float((tendency as Dictionary)[kind]) > 0.0:
				mechanics += " tendency_" + str(kind)
	var haystack := "%s %s %s%s" % [
		str(choice.get("text", "")),
		str(choice.get("follow_up_event", "")),
		JSON.stringify(choice.get("flags", [])),
		mechanics,
	]
	var keywords: Dictionary = policy.get("keyword_weights", {})
	for word in keywords.keys():
		if haystack.contains(str(word)):
			score += float(keywords[word])
	# 841 M1: a heroine policy follows hidden affinity a choice gives a person.
	var cast_weights: Dictionary = policy.get("cast_weights", {})
	if choice.has("relationship_intent"):
		score += float(cast_weights.get(choice.relationship_intent, 0.0))
	var cast_effects: Variant = choice.get("cast_effects", {})
	if not cast_weights.is_empty() and cast_effects is Dictionary:
		for person in (cast_effects as Dictionary).keys():
			var effect: Variant = (cast_effects as Dictionary)[person]
			if effect is Dictionary and cast_weights.has(str(person)):
				score += float(cast_weights[str(person)]) \
						* float((effect as Dictionary).get("affinity", 0)) / 10.0
	return score


func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	_ensure_policy_seed()
	if visible_indices.is_empty():
		return -1
	# The trip's four conversations and its final text share a story entry.
	# Cache a choice for retries of the same prompt, never for the next one.
	var reply_id := _story_occurrence_id
	if current.has("trip_replies"):
		reply_id += ":trip:" + str(current.trip_replies)
	if current.has("autumn_answers"):
		reply_id += ":autumn:" + str(current.autumn_answers)
	if current.has("weekend"):
		reply_id += ":weekend:" + str(current.weekend.path)
	if current.has("late_story"):
		reply_id += ":late_story:" + str(current.late_story.path)
	if current.has("last_coin"):
		reply_id += ":last_coin:" + str(current.last_coin.path)
	if current.has("first_day"):
		reply_id += ":first_day:" + str(current.first_day.path)
	if current.has("changwon"):
		reply_id += ":changwon:" + str(current.changwon.path)
	if current.has("door212"):
		reply_id += ":door212:" + str(current.door212.path)
	if current.has("three_paths"):
		reply_id += ":three_paths:" + str(current.three_paths.path)
	if current.has("arrival"):
		reply_id += ":arrival:" + str(current.arrival.path)
	if current.has("guarantor"):
		reply_id += ":guarantor:" + str(current.guarantor.path)
	if current.has("family_ward"):
		reply_id += ":mother:" + str(current.family_ward)
	if _policy_pick_by_occurrence.has(reply_id):
		var cached := int(_policy_pick_by_occurrence[reply_id])
		if cached in visible_indices:
			return cached
	# Score the same two commitments through the new intermediate screens.
	# Do not consume another random choice just to text the recruiter.
	if current.has("locker_step"):
		current = DataRegistry.find_event(current.id)
	var policy := _choice_policy()
	var choices: Array = current.get("choices", [])
	if current.has("family_door") and not current.has("family_ward"):
		const DOOR := preload("res://systems/FamilyDoor.gd")
		choices = choices.duplicate(true)
		for index in visible_indices:
			var decision := DOOR.advance(current, index, LocaleManager.language)
			if decision.is_empty():
				_fail("family reply unavailable: %s[%d]" % [current.id,index])
				return -1
			# Both replies to mother retain the same ward decision.
			if decision.has("family_ward"):
				decision = DOOR.advance(decision, 0, LocaleManager.language)
			if not decision.has("family_choice"):
				_fail("no family choice: %s[%d]" % [current.id,index])
				return -1
			var record: Dictionary = decision.choices[int(decision.family_choice)].duplicate(true)
			record.text = choices[index].text
			choices[index] = record
	if current.has("autumn_answers"):
		# Score the decision actually on screen. Only one of the two exam
		# versions asks Minjun about a relationship. Never score the other as one.
		choices = choices.duplicate(true)
		var target: String = {"d_answer":"daeun", "d_future":"daeun", "j_answer":"jiyeon"}.get(current.autumn_question, "")
		for index in visible_indices:
			var next: Dictionary = preload("res://systems/AutumnMeetings.gd").new().advance(
					current, index, LocaleManager.language)
			if next.is_empty():
				_fail("unavailable autumn policy option: %s[%d]" % [current.id, index])
				return -1
			if next.choices.size() == 1:
				choices[index] = next.choices[0].duplicate(true)
			if not target.is_empty() and index == 0:
				choices[index].relationship_intent = target
	# A profile may rule out choices that set given flags (839 T4: a trading
	# measurement never deletes its app). Keep the rest when any remain.
	var never: Array = _profile.get("never_choose_flags", [])
	if not never.is_empty():
		var allowed: Array[int] = []
		for index in visible_indices:
			var flags: Array = (choices[index] as Dictionary).get("flags", []) \
				if index >= 0 and index < choices.size() and choices[index] is Dictionary else []
			var ruled_out := false
			for flag_id in never:
				if flags.has(flag_id):
					ruled_out = true
			if not ruled_out:
				allowed.append(index)
		if not allowed.is_empty():
			visible_indices = allowed
	visible_indices = _policy_exposure_filter(current, choices, visible_indices)
	visible_indices = _gamble_visit_gap_filter(choices, visible_indices)
	var offered := visible_indices
	# The skilled ladder profile can take Sangchul's real W53 introduction.
	# It earns the offer only. Market funding and the final contract use their own controls.
	if bool(_profile.get("bank_access_probe", false)) and _profile.get("trading_strategy") == "mania_reader":
		var bridge: Dictionary = GameState.CAPITAL_CREDIT.providers()["sangchul_bridge"]
		var accept := int(bridge["introduction_choice"])
		if current.get("id") == bridge["introduction_event"] and int(GameState.turn) == int(bridge["introduction_week"]) and accept in visible_indices:
			visible_indices = [accept]
	if bool(_profile.get("bank_access_probe", false)) and int(GameState.turn) <= 190 \
			and not bool(GameState.flags.get("pb_access", false)):
		for flag_id in ["pb_access", "investment_lesson_1"]:
			if bool(GameState.flags.get(flag_id, false)):
				continue
			for index in visible_indices:
				if flag_id in (choices[index] as Dictionary).get("flags", []):
					visible_indices = [index]
					break
		var orthodox: Array[int] = []
		for index in visible_indices:
			if str((choices[index] as Dictionary).get("route", "")) == "orthodox":
				orthodox.append(index)
		if not orthodox.is_empty():
			visible_indices = orthodox
	var pick := visible_indices[0]
	if _policy_rng.randf() < float(policy.get("explore_rate", 0.0)):
		pick = visible_indices[_policy_rng.randi_range(0, visible_indices.size() - 1)]
	else:
		var best := -INF
		for index in visible_indices:
			if index < 0 or index >= choices.size() \
					or not choices[index] is Dictionary:
				continue
			# Tiny seeded jitter breaks exact ties without favouring index 0.
			var value := _score_choice(choices[index], policy) \
					+ _policy_rng.randf() * 0.01
			if value > best:
				best = value
				pick = index
	# Decide after sampling the usual policy so an already-matching choice
	# consumes exactly the same random draws as its paired control.
	if bool(_profile.get("bank_access_probe", false)) and _profile.get("trading_strategy") == "mania_reader":
		pick = _reader_entry_choice(current, choices, offered, pick)
	_policy_pick_by_occurrence[reply_id] = pick
	if _opens_gamble(choices, pick):
		_gamble_last_open_week = int(GameState.turn)
	return pick


func _reader_entry_choice(current: Dictionary, choices: Array, offered: Array[int], fallback: int) -> int:
	if current.get("id") == "arc_rescue_job" and not GameState.flags.get("has_job", false):
		for index in offered:
			if not str(choices[index].get("grant_job", "")).is_empty():
				return index
	if current.get("id") != "inv_crypto_mania" or not GameState.portfolio.is_empty():
		return fallback
	var mania: Dictionary = GameState.market_context.get("crypto_bubble", {})
	if not mania.get("active", false) or int(GameState.market_context.get("fear_greed", 50)) >= 80:
		return fallback
	for index in offered:
		var buy: Dictionary = choices[index].get("market_buy", {})
		var price := int(buy.get("amount", 0))
		if buy.get("asset_id") == "bitcoin" and price > 0 and GameState.money >= price:
			return index
	return fallback


# ORDER-840 G5: an occasional gambler (`gamble_visit_gap_weeks`) passes the
# free-week table invitation until that many weeks have gone by since the last
# visit. Choices are only ruled out while another remains.
const GAMBLE_OPEN_FLAGS := ["open_racetrack_after_story", "open_holdem_after_story", "open_casino_after_story"]
var _gamble_last_open_week := -1000
var _reader_home_booms: Dictionary = {}


func _opens_gamble(choices: Array, index: int) -> bool:
	if index < 0 or index >= choices.size() or not choices[index] is Dictionary:
		return false
	var flags: Variant = (choices[index] as Dictionary).get("flags", [])
	if not flags is Array:
		return false
	for flag_id in GAMBLE_OPEN_FLAGS:
		if (flags as Array).has(flag_id):
			return true
	return false


func _gamble_visit_gap_filter(choices: Array, visible_indices: Array[int]) -> Array[int]:
	var gap := int(_profile.get("gamble_visit_gap_weeks", 0))
	if gap <= 0 or int(GameState.turn) - _gamble_last_open_week >= gap:
		return visible_indices
	var allowed: Array[int] = []
	for index in visible_indices:
		if not _opens_gamble(choices, index):
			allowed.append(index)
	return allowed if not allowed.is_empty() else visible_indices


func _activate_button(button_raw: Variant) -> void:
	if not _button_is_usable(button_raw) or not button_raw.has_meta("hold_choice_seconds"):
		await super(button_raw)
		return
	var button := button_raw as Button
	var seconds := float(button.get_meta("hold_choice_seconds"))
	var index := int(button.get_meta("choice_index"))
	var story := get_tree().current_scene
	var current: Dictionary = story.get("_current")
	var event_id := str(current.get("id", ""))
	var committed := 0 if current.get("locker_step") == "amount" else index
	var previous_count := GameState.event_log.size()
	button.grab_focus()
	if get_viewport().gui_get_focus_owner() != button:
		_fail("held choice could not obtain focus: %s[%d]" % [event_id, index])
		return
	var down := InputEventKey.new()
	down.keycode = KEY_ENTER
	down.physical_keycode = KEY_ENTER
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	await get_tree().create_timer(seconds + 0.10).timeout
	var up := down.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame
	var new_receipts := GameState.event_log.slice(previous_count)
	if not new_receipts.any(func(receipt):
		return receipt.get("event_id") == event_id and int(receipt.get("choice_index", -1)) == committed):
		_fail("held choice missing product receipt: %s[%d]" % [event_id, index])


func _drive_story_choices(story: Node, current: Dictionary) -> void:
	if not _story_occurrence_id.is_empty() and current.get("id") not in _declared_choice_ids \
			and not _story_choice_recorded.has(_story_occurrence_id):
		var visible_indices: Array[int] = []
		for button in _visible_choice_buttons(story):
			visible_indices.append(int(button.get_meta("choice_index", -1)))
		var pick := _policy_index(current, visible_indices)
		if pick >= 0:
			var overrides: Dictionary = _profile.get("choice_overrides", {})
			overrides[str(current.get("id", ""))] = {
				"index": pick, "selection_mode": "policy",
			}
			_profile["choice_overrides"] = overrides
	await super(story, current)


func _drive_story_direct_choice(
		story: Node, current: Dictionary, direct_choice_index: int) -> void:
	if direct_choice_index >= 0 and current.get("id") not in _declared_choice_ids:
		var overrides: Dictionary = _profile.get("choice_overrides", {})
		overrides[str(current.get("id", ""))] = {
			"index": direct_choice_index, "selection_mode": "direct",
		}
		_profile["choice_overrides"] = overrides
	await super(story, current, direct_choice_index)


# ── Racetrack activity (keyboard only, like a pad player) ─────────────────
# The base driver presses the first focusable button inside an activity; the
# racetrack betting board is pad/keyboard driven and exposes no focused button,
# so the base stalls there. Drive it with the same ui_accept/ui_cancel keys a
# player uses: accept picks the cursor horse, accept again places the smallest
# stake, accept on the result screen runs another race, cancel leaves.
const RACE_PHASE_BETTING := 0
const RACE_PHASE_RESULT := 2


var _unsettled_final_ending: Dictionary = {}


func _on_product_save_completed(success: bool, slot: int) -> void:
	super(success, slot)
	if not success or slot != SaveManager.AUTOSAVE_SLOT or _fatal or _shutdown_started:
		return
	if _last_open_week != 240 or GameState.turn != 240 or not GameState.is_game_over or _ending_id.is_empty():
		return
	if not _pending_calendar_boundary.is_empty() or not _typed_finale_save.is_empty() or _week_closed.has(240):
		return
	var path := SaveManager.slot_path(slot)
	var payload: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not payload is Dictionary or payload.get("slot") != slot or not payload.get("state") is Dictionary:
		return
	var receipt := _final_week_before_settlement(payload["state"], _ending_id)
	if not receipt.is_empty():
		receipt["autosave_sha256"] = FileAccess.get_sha256(path)
		_unsettled_final_ending = receipt


func _final_week_before_settlement(state: Dictionary, ending_id: String) -> Dictionary:
	if ending_id.is_empty() or state.get("turn") != 240 or state.get("is_game_over") != true:
		return {}
	var flags: Dictionary = state.get("flags", {})
	if flags.get("full_story_ending_id") != ending_id or state.get("peak_asset", 0) < GameState.GANGNAM_TARGET:
		return {}
	var flow = load("res://systems/FullStoryFlow.gd")
	var ledger: Dictionary = flags.get(flow.STATE_KEY, {})
	if ledger.get("profile") != flow.PROFILE_FULL or not flow.is_full_run() \
			or typeof(state.get("money")) not in [TYPE_INT, TYPE_FLOAT] \
			or absf(float(state["money"]) - float(GameState.money)) >= 0.01 \
			or absf(float(state["peak_asset"]) - float(GameState.peak_asset)) >= 0.01:
		return {}
	var chain: Dictionary = ledger.get("chain", {})
	var reads: Array = ledger.get("read_receipts", {}).get("240", [])
	if ledger.get("last_completed_turn") != 239 or ledger.get("completed_turns", {}).has("240") \
			or ledger.get("routine_receipts", {}).has("240") or chain.get("turn") != 240 \
			or chain.get("closed") != true or chain.get("roots") != ["arc_final_countdown"] \
			or chain.get("pending_event_ids") != [] or chain.get("closed_results") != reads or reads.size() != 2:
		return {}
	var ids := ["arc_final_countdown", "arc_final_week"]
	for index in ids.size():
		if not reads[index] is Dictionary or reads[index].get("event_id") != ids[index] \
				or reads[index].get("expression") != false or not flow._read_application_valid(reads[index], 240):
			return {}
	var cash_view: Dictionary = flags.get("full_story_month_cash_view", {})
	if cash_view.get("acknowledged_turn") != 236 or not cash_view.get("pending", {}).is_empty():
		return {}
	return {"ending_id": ending_id, "last_settled_week": 239, "decision_receipts": reads,
		"ending_net_won": float(GameState.get_total_asset_value()), "lifetime_peak_net_won": state["peak_asset"]}


## An early game over (burnout, mental break, ruin) is a policy outcome, not a
## driver error: the parent contract expects the six-page W240 ending, so an
## overreach run that burns out at W79 used to end as RUN_FAIL with "visible
## ending lacks a fresh game-over signal at exact W240". Record the early ending
## once and close the run cleanly; W240 endings keep the parent's full contract.
func _drive_ending(main: Node) -> bool:
	if _ending_id.is_empty() or int(GameState.turn) > 240:
		return await super(main)
	if int(GameState.turn) == 240 and _unsettled_final_ending.is_empty():
		return await super(main)
	var modal := main.get("modal_layer") as Control
	if not is_instance_valid(modal) or not modal.visible:
		return false
	if int(GameState.turn) != 240 or not _ending_open_recorded:
		_record("early_ending", "ending:%s:early" % _profile_id, {
			"ending_id": _ending_id,
			"week": int(GameState.turn),
			"terminal_receipt": _unsettled_final_ending,
			"state": _state_snapshot(),
		}, MAIN_SCRIPT, int(GameState.turn))
	if int(GameState.turn) == 240:
		return await _drive_ending_pages(main, modal, 239)
	_finish_run(true)
	return true


const HOLDEM_PHASE_SETUP := 0
const HOLDEM_PHASE_SHOWDOWN := 5
const HOLDEM_PHASE_RESULT := 6
const BLACKJACK_TABLE := preload("res://scenes/BlackjackTable.gd")
const CASINO_BLACKJACK_INDEX := 1
const CASINO_SLOT_INDEX := 2   # baccarat, blackjack, slot, roulette, dai sai, big wheel


func _drive_main(main: Node) -> bool:
	if bool(main.get("_minigame_overlay_active")) \
			and _active_main_tutorial_overlay(main) == null:
		match str(main.get("_active_activity_id")):
			"racetrack":
				var track := main.get("racetrack") as Node
				if is_instance_valid(track) and bool(track.get("visible")):
					await _drive_racetrack(track)
					return false
			"holdem":
				var club := main.get("holdem_club") as Node
				if is_instance_valid(club) and bool(club.get("visible")):
					await _drive_holdem(club)
					return false
			"casino":
				if await _drive_casino(main):
					return false
			"trading":
				var board := main.get("trading_floor") as Node
				if is_instance_valid(board) and bool(board.get("visible")):
					await _drive_trading(board)
					return false
	return await super(main)


## ORDER-839 T1/T4: the trading board. Each call places at most one order of
## this session's plan, then leaves with Escape like a pad player. The plan
## uses the listed assets, cash, holdings and market signals. Strategies (profile `trading_strategy`):
##   default/index  a quarter of the cash into an index fund
##   cycle          when both listed benchmark ETFs rose across the last two
##                  months, buy growth; when both fell, sell; otherwise buy index
##   leverage       half the cash into the first 3x product listed, else tech
##   coin           half the cash into the meme coin or core coin, else index
##   meme_allin     835 E5: every order half the remaining cash into the meme
##                  coin (else bitcoin, else index), never sells
##   mania_reader   835 E5: after the mania headline and below fear/greed 80,
##                  half the cash into the meme coin; at 80 or after the
##                  delisting notice, sell it all; once per Gangnam boom, at
##                  the first board that lists the share,
##                  half the cash plus a mortgage into the Gangnam share, sold
##                  when the regulation headline ends the boom; otherwise
##                  the cycle plan
func _drive_trading(board: Node) -> void:
	if bool(_profile.get("bank_access_probe", false)) and _profile.get("trading_strategy") == "mania_reader":
		if await _drive_reader_bank(board):
			return
	var plan_key := "policy_plan_%d" % int(GameState.turn)
	if not board.has_meta(plan_key):
		var opening_plan := _trading_plan(board)
		board.set_meta(plan_key, opening_plan)
		_record("trading_board_open", plan_key, {
			"market": _market_snapshot(), "listed": board.call("_asset_ids"),
			"planned_orders": opening_plan.duplicate(true), "filled_orders": board.call("filled_orders"),
		}, MAIN_SCRIPT)
	var plan: Array = board.get_meta(plan_key)
	if not plan.is_empty():
		var order: Array = plan.pop_front()
		board.set_meta(plan_key, plan)
		await _board_press(board, "tab:quotes")
		await _board_press(board, "asset:" + str(order[1]))
		if OS.get_environment("EXCHANGE_PATH") in ["reports","value"]:
			await _board_press(board, "tab:news")
			if await _board_press(board, "desk_note"):
				print("DESK_READ ", GameState.turn, " ", order[1])
				await _activate_button(board._confirm)
		await _board_press(board, "tab:orders")
		var before := _market_snapshot()
		var fills_before := int(board.call("filled_orders"))
		var side := str(order[0])
		if side == "mortgage":
			await _board_press(board, "side:buy")
			if await _board_press(board, "buy:mortgage"):
				await _activate_button(board._confirm)
			if int(board.call("filled_orders")) > fills_before:
				var boom: Dictionary = GameState.market_context.get("gangnam_boom", {})
				_reader_home_booms[int(boom.get("count", 0))] = int(GameState.turn)
		else:
			await _board_press(board, "side:" + side)
			var ratios := [0.1, 0.25, 0.5] if side == "buy" else [0.25, 0.5, 1.0]
			var ratio_index := ratios.find(order[2])
			if ratio_index >= 0 and await _board_press(board, "%s:%d" % [side, ratio_index]):
				if await _board_press(board, "review_order"):
					await _activate_button(board._confirm)
		_record("trading_order", "%s:%d" % [plan_key, _sequence + 1], {
			"asset": order[1], "side": order[0],
			"filled": int(board.call("filled_orders")) > fills_before,
			"before": before, "after": _market_snapshot(),
		}, MAIN_SCRIPT)
		await get_tree().create_timer(0.05).timeout
		return
	await _send_key(KEY_ESCAPE)
	await get_tree().create_timer(0.05).timeout


func _board_press(board: Node, focus_key: String) -> bool:
	var button := _find_visible_meta_value_button(board, "trading_focus_key", focus_key)
	if button == null:
		return false
	await _activate_button(button)
	return true


## Finance an eligible Gangnam purchase through the same visible control a
## player would use. Repay after exiting the housing boom. The product
## recomputes affordability and the credit grade after each accepted step.
func _drive_reader_bank(board: Node) -> bool:
	var boom: Dictionary = GameState.market_context.get("gangnam_boom", {})
	var has_home := GameState.portfolio.has("gangnam_share")
	var borrowing := bool(boom.get("active", false))
	var debt := float(GameState.loans.get("bank", 0.0))
	if borrowing:
		if has_home or _reader_home_booms.has(int(boom.get("count", 0))) \
				or "gangnam_share" not in board.call("_asset_ids"):
			return false
		var room := maxf(0.0, GameState.get_loan_limit("bank") - debt)
		if not _reader_can_fund_signal(board, ["mortgage", "gangnam_share", 0.5], GameState.money + room):
			return false
	elif has_home or debt <= 0.0:
		return false
	var key := "bank:borrow" if borrowing else "bank:repay"
	await _board_press(board, "account")
	var button := _find_visible_meta_value_button(board, "trading_focus_key", key)
	if button == null:
		await _board_press(board, "account_close")
		return false
	var cash := float(GameState.money)
	var limit := float(GameState.get_loan_limit("bank"))
	var interest := float(GameState.get_monthly_loan_interest())
	var previous_fills := int(board.call("filled_orders"))
	await _activate_button(button)
	await _board_press(board, "account_close")
	var new_debt := float(GameState.loans.get("bank", 0.0))
	var change := new_debt - debt
	if is_zero_approx(change) or GameState.money - cash != change or int(board.call("filled_orders")) != previous_fills:
		_fail("bank control did not post its debt/cash transaction: %s" % key)
		return true
	_record("trading_bank_input", "bank:%d:%d" % [GameState.turn, _sequence+1], {
		"control":key, "debt_before":debt, "debt_after":new_debt, "cash_before":cash,
		"cash_after":GameState.money, "limit_before":limit, "interest_before":interest,
		"interest_after":GameState.get_monthly_loan_interest(), "filled_orders":previous_fills,
	}, MAIN_SCRIPT)
	return true


func _trading_plan(board: Node) -> Array:
	if _salary_only():
		return []
	var listed: Array = board.call("_asset_ids")
	var cash := float(GameState.money)
	var pick := func(ids: Array) -> String:
		for aid in ids:
			if listed.has(aid):
				return str(aid)
		return ""
	var index_id: String = pick.call(["sp500", "kospi_etf"]) if cash >= 2_400_000.0 \
		else pick.call(["kospi_etf"])
	var plan: Array = []
	if cash < 300_000.0 and str(_profile.get("trading_strategy", "index")) not in ["cycle", "mania_reader"]:
		return plan
	match str(_profile.get("trading_strategy", "index")):
		"cycle":
			match _visible_market_direction(listed):
				"bull":
					var growth: String = pick.call(["nasdaq", "nvidia", "kospi_etf"])
					if not growth.is_empty() and cash >= 300_000.0:
						plan.append(["buy", growth, 0.5])
				"bear":
					for aid in GameState.portfolio.keys():
						if plan.size() < 3:
							plan.append(["sell", str(aid), 1.0])
				_:
					if not index_id.is_empty() and cash >= 300_000.0:
						plan.append(["buy", index_id, 0.25])
		"leverage":
			var lever: String = pick.call(["nasdaq_3x", "kospi_3x", "nasdaq", "kospi_etf"])
			if not lever.is_empty():
				plan.append(["buy", lever, 0.5])
		"coin":
			var coin: String = pick.call(["meme_coin", "bitcoin"]) if cash >= 4_000_000.0 \
				else pick.call(["meme_coin", "kospi_etf"])
			if not coin.is_empty():
				plan.append(["buy", coin, 0.5])
		"meme_allin":
			var target: String = pick.call(["meme_coin", "bitcoin", "kospi_etf"])
			if not target.is_empty():
				for _i in range(3):
					plan.append(["buy", target, 0.5])
		"mania_reader":
			var mania: Dictionary = GameState.market_context.get("crypto_bubble", {})
			var boom: Dictionary = GameState.market_context.get("gangnam_boom", {})
			var greed := int(GameState.market_context.get("fear_greed", 50))
			var holds_meme := GameState.portfolio.has("meme_coin")
			var holds_home := GameState.portfolio.has("gangnam_share")
			var signal_buys: Array = []
			if holds_home and not bool(boom.get("active", false)):
				plan.append(["sell", "gangnam_share", 1.0])
			elif not holds_home and bool(boom.get("active", false)) and listed.has("gangnam_share") \
					and not _reader_home_booms.has(int(boom.get("count", 0))):
				# The share is listed only after arc_gangnam_real_estate, often
				# months into the boom. Enter once per boom at the first board
				# that lists it, instead of only in boom months 0-3.
				signal_buys.append(["mortgage", "gangnam_share", 0.5])
			var sell_meme := holds_meme and (greed >= 80 or not bool(mania.get("active", false)))
			if sell_meme:
				plan.append(["sell", "meme_coin", 1.0])
			elif bool(mania.get("active", false)) and greed < 80 and listed.has("meme_coin"):
				signal_buys.append(["buy", "meme_coin", 0.5])
			if not signal_buys.is_empty():
				# The cash floor limits purchases. A sale can fund a listed signal
				# with a second real order in the same session.
				var affordable := _reader_can_fund_signal(board, signal_buys[0], cash)
				if not affordable and plan.is_empty():
					var funding := _reader_funding_asset(board, signal_buys[0], cash)
					if not funding.is_empty():
						plan.append(["sell", funding, 1.0])
				if affordable or not plan.is_empty():
					plan.append_array(signal_buys)
			elif not sell_meme:
				if _visible_market_direction(listed) == "bull":
					var growth: String = pick.call(["nasdaq", "nvidia", "kospi_etf"])
					if not growth.is_empty() and cash >= 300_000.0:
						plan.append(["buy", growth, 0.5])
				elif not index_id.is_empty() and cash >= 300_000.0:
					plan.append(["buy", index_id, 0.25])
		_:
			if not index_id.is_empty():
				plan.append(["buy", index_id, 0.25])
	return plan


## Both endpoints of each observation are on a listed instrument's month chart.
## The full board never shows the engine's cycle label.
func _visible_market_direction(listed: Array) -> String:
	var moves: Array[int] = []
	for asset_id in ["kospi_etf", "sp500"]:
		var history: Array = GameState.price_history.get(asset_id, [])
		if not listed.has(asset_id) or history.size() < 3:
			return "neutral"
		moves.append(signi(roundi(float(history[-1])) - roundi(float(history[-3]))))
	if moves[0] == moves[1] and moves[0] != 0:
		return "bull" if moves[0] > 0 else "bear"
	return "neutral"


## Choose a liquid holding from the reader's fallback purchases. Its quoted
## sale value must cover the cash deficit and the strategy's entry budget.
func _reader_funding_asset(board: Node, order: Array, cash: float) -> String:
	var best_asset := ""
	var best_proceeds := 0.0
	for asset: String in ["kospi_etf", "sp500", "nasdaq", "nvidia"]:
		var holding: Dictionary = GameState.portfolio.get(asset, {})
		var price := float(GameState.market_prices.get(asset, 0.0))
		var gross := float(holding.get("quantity", 0.0)) * price
		var proceeds := GameState.settle_cash(gross * 0.995)
		if proceeds > best_proceeds and _reader_can_fund_signal(board, order, cash + proceeds):
			best_asset = asset
			best_proceeds = proceeds
	return best_asset


func _reader_can_fund_signal(board: Node, order: Array, cash: float) -> bool:
	if cash < 300_000.0:
		return false
	var asset := str(order[1])
	var budget := int(floor(cash * float(order[2])))
	if order[0] == "mortgage":
		var loan := int(board.call("mortgage_loan_for", budget))
		return bool(board.call("can_fund_mortgage", budget, loan))
	var price := float(GameState.market_prices.get(asset, 0.0))
	return price > 0.0 and budget >= float(board.call("_min_invest", asset, price))


## ORDER-834 B2: play a fixed number of hands at the default buy-in and the
## default action, then leave. The table settles every chip itself.
func _drive_holdem(club: Node) -> void:
	var limit := int(_profile.get("holdem_hands_per_visit", 3))
	var played := int(club.get("_hands_played"))
	var phase := int(club.get("_phase"))
	if phase == HOLDEM_PHASE_SETUP:
		var affordable: Array = club.call("_affordable_buyins")
		if played < limit and not affordable.is_empty():
			_gamble_pick_buyin(club, affordable)
			await _send_key(KEY_ENTER)
		else:
			if affordable.is_empty():
				_record("holdem_no_affordable_buyin", "holdem:%s:%d:leave" % [_profile_id, GameState.turn], {
					"offered": club.get("_session_buyins").duplicate(), "cash": GameState.money,
					"hands": played, "input": "ui_cancel",
				}, MAIN_SCRIPT)
			await _send_key(KEY_ESCAPE)
	elif phase == HOLDEM_PHASE_RESULT:
		await _send_key(KEY_ENTER)
	elif phase == HOLDEM_PHASE_SHOWDOWN:
		_gamble_lost_last = int(club.get("_player_stack")) < int(club.get("_hand_start_stack"))
		await _send_key(KEY_ESCAPE if played >= limit else KEY_ENTER)
	elif bool(club.call("_is_player_action_waiting")):
		_gamble_pick_holdem_action(club)
		await _send_key(KEY_ENTER)
	await get_tree().create_timer(0.05).timeout


const SLOT_TABLE := preload("res://scenes/SlotMachineGame.gd")
const TRACK := preload("res://scenes/RaceTrack.gd")
var _leave_casino := false


## Use the controls on the visible sheet before sending any table input.
## Accept the suggested budget. At a warning only the chase profile proceeds.
## A declined extra stake still has a live blackjack hand to settle.
func _drive_casino_sheet(host: Node) -> bool:
	if not is_instance_valid(host):
		return false
	var sheet := host.get_node_or_null("CasinoSheet")
	if not sheet or not sheet.is_visible_in_tree():
		return false
	var controls: Array = sheet.get("controls")
	if controls.size() == 1:
		await _send_key(KEY_ESCAPE)
	elif controls[0] is HSlider or _gamble_strategy() == "chase":
		await _activate_button(controls.back())
	else:
		_leave_casino = true
		await _send_key(KEY_ESCAPE)
	return true


## Skilled and moderate profiles play the smallest blackjack stake. Other
## profiles keep their slot visits. All limits count settled rounds.
func _drive_casino(main: Node) -> bool:
	var hub := main.get("jeongseon_casino") as Node
	var slot := main.get("slot_machine_game") as Node
	var table := main.get("blackjack_table") as BLACKJACK_TABLE
	var skilled := _gamble_strategy() == "skilled"
	var limit := int(_profile.get("casino_spins_per_visit", 5))
	for host in [hub, slot, table]:
		if await _drive_casino_sheet(host):
			return true
	if skilled and is_instance_valid(table) and table.is_visible_in_tree():
		await _drive_blackjack(table, limit)
		return true
	if is_instance_valid(slot) and slot.is_visible_in_tree():
		if int(slot.get("_phase")) == SLOT_TABLE.Phase.SPINNING:
			await get_tree().create_timer(0.1).timeout
			return true
		var spun := int(slot.get("_rounds"))
		var stake := int(slot.get("_active_stake"))
		if _leave_casino or spun >= limit or GameState.money < 10000:
			await _send_key(KEY_ESCAPE)
		elif _gamble_strategy() == "chase":
			# One step per settled miss. Cycling the chip must not be a new loss.
			var history: Array = slot.get("_last_results")
			var loss := -int(history.back().amount) if not history.is_empty() else 0
			var steps := SLOT_TABLE.STAKE_OPTIONS
			var target := int(steps[_next_stake_index(steps, loss)]) if loss > 0 else 10000
			await _send_key(KEY_RIGHT if stake < target else (KEY_LEFT if stake > target else KEY_ENTER))
		else:
			await _send_key(KEY_ENTER)
		await get_tree().create_timer(0.05).timeout
		return true
	if is_instance_valid(hub) and bool(hub.get("visible")):
		var target := CASINO_BLACKJACK_INDEX if skilled else CASINO_SLOT_INDEX
		var stakes: Array = BLACKJACK_TABLE.STAKE_LADDER.casino_stakes(GameState.flags, GameState.turn, GameState.money) if skilled else []
		var minimum := float(stakes[0]) if not stakes.is_empty() else 10000.0
		if _leave_casino or int(hub.get("_session_rounds")) >= limit or GameState.money < minimum:
			_leave_casino = false
			await _send_key(KEY_ESCAPE)
		elif int(hub.get("_pad_game_idx")) != target:
			await _send_key(KEY_RIGHT)
		else:
			await _send_key(KEY_ENTER)
		await get_tree().create_timer(0.05).timeout
		return true
	return false


func _drive_blackjack(table: BLACKJACK_TABLE, limit: int) -> void:
	if table._lesson_open:
		await _send_key(KEY_ENTER)
		return
	match table._phase:
		BLACKJACK_TABLE.Phase.BETTING:
			var stake := int(table._session_stakes[0])
			if _leave_casino or table._rounds >= limit or GameState.money < stake:
				await _send_key(KEY_ESCAPE)
				return
			# The visible chip deals immediately. This also works when the
			# initial selection is unaffordable and just one chip is enabled.
			for node in table._content_root.find_children("*", "Button", true, false):
				var chip := node as Button
				if chip.is_visible_in_tree() and not chip.disabled and chip.text == GameState.format_money(stake):
					var click := InputEventMouseButton.new()
					click.button_index = MOUSE_BUTTON_LEFT
					click.position = chip.get_global_transform_with_canvas() * (chip.size / 2.0)
					click.pressed = true
					get_viewport().push_input(click, true)
					click = click.duplicate()
					click.pressed = false
					get_viewport().push_input(click, true)
					await get_tree().process_frame
					return
			_fail("Blackjack has no visible chip for its lowest affordable stake")
		BLACKJACK_TABLE.Phase.PLAYER_TURN:
			var hand := table._split_hand()
			var actions := table._available_pad_actions()
			var action := "hit" if BLACKJACK_TABLE.BJ.hand_value(hand) < 17 else "stand"
			var learned := bool(GameState.flags.get(BLACKJACK_TABLE.STRATEGY_LEARNED_FLAG, false))
			if learned and not _leave_casino:
				var hint := BLACKJACK_TABLE.BJ.basic_strategy(hand, table._dealer[0], actions.has("double"), actions.has("split"))
				action = {"H": "hit", "S": "stand", "D": "double", "P": "split"}[hint]
			if not actions.has(action):
				_fail("Blackjack policy selected an unavailable action: " + action)
				return
			if actions[table._pad_action_idx] == action:
				_record("blackjack_decision", "blackjack:%d" % (_sequence + 1), {
					"sheet": learned, "hand": hand.duplicate(), "dealer_up": table._dealer[0],
					"available": actions, "action": action, "stake": table._stake, "cash": GameState.money})
				await _send_key(KEY_ENTER)
			else:
				await _send_key(KEY_RIGHT)
		BLACKJACK_TABLE.Phase.RESULT:
			await _send_key(KEY_ESCAPE if _leave_casino or table._rounds >= limit else KEY_ENTER)
		_:
			await get_tree().process_frame


var _ticket_target := -1


func _drive_racetrack(track: TRACK) -> void:
	var limit := int(_profile.get("race_bets_per_visit", 1))
	var completed := track._completed_races
	if track._phase == RACE_PHASE_BETTING:
		if completed >= limit or GameState.money < int(track._session_stakes[0]):
			_ticket_target = -1
			await _send_key(KEY_ESCAPE)
		elif track._picks.size() < TRACK.BET_PICKS[track._bet_type]:
			_ticket_target = -1
			await _send_key(KEY_DOWN if track._picks.has(track._pad_horse_idx) else KEY_ENTER)
		else:
			# Select once per ticket and move with the actual stake keys.
			if _ticket_target < 0:
				_ticket_target = _gamble_pick_race_stake(track)
			if track._pad_stake_idx == _ticket_target:
				await _send_key(KEY_ENTER)
				_ticket_target = -1
			else:
				await _send_key(KEY_PAGEDOWN if track._pad_stake_idx < _ticket_target else KEY_PAGEUP)
	elif track._phase == RACE_PHASE_RESULT:
		await _send_key(KEY_ESCAPE if completed >= limit else KEY_ENTER)
	# RACE phase: the product animates the race; wait.
	await get_tree().create_timer(0.05).timeout


# ── Watchdog (diagnosis only) ─────────────────────────────────────────────
# The base stall check counts driver steps, so a coroutine that never returns
# (or a surface that keeps changing without progress) can hang a run until the
# outer timeout with no clue. This timer is independent of the driver loop:
# if no trace record lands for WATCHDOG_SECONDS, it writes what the player
# would see (scene, story/main flags, focus, visible buttons) and ends the run.
const WATCHDOG_SECONDS := 300.0
var _watchdog_last_sequence := -1
var _watchdog_quiet := 0.0


func _record_run_start() -> void:
	super()
	var timer := Timer.new()
	timer.wait_time = 30.0
	timer.process_callback = Timer.TIMER_PROCESS_IDLE
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.timeout.connect(_on_policy_watchdog.bind(timer))
	add_child(timer)
	timer.start()


func _on_policy_watchdog(timer: Timer) -> void:
	if _fatal or _shutdown_started:
		timer.stop()
		return
	if _sequence != _watchdog_last_sequence:
		_watchdog_last_sequence = _sequence
		_watchdog_quiet = 0.0
		return
	_watchdog_quiet += timer.wait_time
	if _watchdog_quiet < WATCHDOG_SECONDS:
		return
	timer.stop()
	var diag := _watchdog_snapshot()
	print("FULL_STORY_POLICY_WATCHDOG ", JSON.stringify(diag))
	_record("policy_watchdog", "watchdog:%s" % _profile_id, diag,
		_scene_script_path(get_tree().current_scene))
	_fail("policy watchdog: no trace progress for %ds" % int(WATCHDOG_SECONDS))
	_finish_run(false)


func _watchdog_snapshot() -> Dictionary:
	var scene := get_tree().current_scene
	var out := {
		"scene": _scene_script_path(scene),
		"turn": int(GameState.turn),
		"paused": get_tree().paused,
	}
	if not is_instance_valid(scene):
		return out
	var focus := get_viewport().gui_get_focus_owner()
	out["focus"] = str(scene.get_path_to(focus)) if is_instance_valid(focus) \
			and scene.is_ancestor_of(focus) else ("<outside>" if is_instance_valid(focus) else "")
	var flags := {}
	for key in ["_transitioning", "_story_scene_transition_active",
			"_direction_hold_active", "_direction_beat_waiting", "_showing_choices",
			"_pending_after_result", "_typing", "_para_index", "_read_only_replay",
			"_dialogue_log_event_serial", "_modal_kind", "_minigame_overlay_active",
			"_active_activity_id", "pending_result_text"]:
		var value: Variant = scene.get(key)
		if value != null:
			flags[key] = str(value).left(120)
	var current: Variant = scene.get("_current")
	if current is Dictionary:
		flags["_current.id"] = str((current as Dictionary).get("id", ""))
	var paragraphs: Variant = scene.get("_paragraphs")
	if paragraphs is Array:
		flags["_paragraphs.size"] = (paragraphs as Array).size()
	out["flags"] = flags
	var buttons: Array = []
	_watchdog_buttons(scene, scene, buttons)
	out["visible_buttons"] = buttons
	return out


func _watchdog_buttons(scene: Node, node: Node, out: Array) -> void:
	if out.size() >= 24:
		return
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is BaseButton:
		var button := node as BaseButton
		out.append({
			"path": str(scene.get_path_to(button)).right(90),
			"text": str(button.get("text")).left(40),
			"disabled": button.disabled,
			"usable": _button_is_usable(button) if button is Button else false,
		})
	for child in node.get_children():
		_watchdog_buttons(scene, child, out)



# ── ORDER-840 G5: gambling strategies (profile `gamble_strategy`) ──────────
# skilled: hold'em by hand strength and the regulars' visible tells, smallest
#   stakes and buy-ins; random: uniform picks; chase: after a loss, bigger
#   stakes and buy-ins, and calls down. Measurement only: the driver reads what
#   the table shows (cards, the message line) and acts through pad input.
const TH_POLICY := preload("res://systems/TexasHoldem.gd")
const REGULARS_POLICY := preload("res://systems/HoldemRegulars.gd")
var _gamble_lost_last := false


func _gamble_strategy() -> String:
	return str(_profile.get("gamble_strategy", ""))


func _gamble_pick_buyin(club: Node, affordable: Array) -> void:
	match _gamble_strategy():
		"skilled":
			club.set("_buy_in", int(affordable[0]))
		"random":
			club.set("_buy_in", int(affordable[_policy_rng.randi_range(0, affordable.size() - 1)]))
		"chase":
			var net := float(GameState.money) - float(club.get("_entry_balance"))
			club.set("_buy_in", int(affordable[affordable.size() - 1] if _gamble_lost_last or net < 0.0 else affordable[0]))


func _gamble_pick_holdem_action(club: Node) -> void:
	var strategy := _gamble_strategy()
	if strategy.is_empty():
		return
	var actions: Array = club.call("_player_pad_actions")
	if actions.is_empty():
		return
	var pick := 0
	match strategy:
		"random":
			pick = _policy_rng.randi_range(0, actions.size() - 1)
		"chase":
			# Never folds; raises half pot after a losing hand.
			pick = mini(1, actions.size() - 1)
			if _gamble_lost_last and actions.size() > 3:
				pick = 3
		"skilled":
			var strength := TH_POLICY.hand_strength(club.get("_hole"), club.get("_community"))
			var msg := ""
			var lbl: Variant = club.get("_msg_lbl")
			if lbl is RichTextLabel and is_instance_valid(lbl):
				msg = (lbl as RichTextLabel).text
			var read := _gamble_read_tell(msg)
			var to_call := int(club.get("_max_bet")) - int(club.get("_player_bet"))
			var pot := maxi(1, int(club.get("_pot")))
			var odds := float(to_call) / float(pot + to_call) if to_call > 0 else 0.0
			if read == "strong":
				strength -= 0.15
			elif read == "bluff":
				strength += 0.15
			if strength >= 0.72 and actions.size() > 2:
				pick = 2
			elif to_call == 0 or strength >= odds + 0.25:
				pick = 1
			else:
				pick = 0
	club.set("_pad_action_idx", clampi(pick, 0, actions.size() - 1))


## "bluff", "strong" or "" from the regulars' behaviour line on the table.
## A skilled player reads only what the notebook already holds.
func _gamble_read_tell(msg: String) -> String:
	for rid in REGULARS_POLICY.ids():
		var tells: Array = REGULARS_POLICY.regular(rid).get("tells", [])
		for k in range(mini(tells.size(), REGULARS_POLICY.tells_known(GameState.flags, rid))):
			if msg.contains(REGULARS_POLICY.tell_seen(rid, k)):
				return str((tells[k] as Dictionary).get("kind", ""))
	return ""


func _gamble_pick_race_stake(track: TRACK) -> int:
	var stakes := track._session_stakes
	var top := maxi(0, stakes.bsearch(int(GameState.money), false) - 1)
	match _gamble_strategy():
		"skilled":
			return 0
		"random":
			return _policy_rng.randi_range(0, top)
		"chase":
			return _next_stake_index(stakes, track.last_lost_stake())
	return mini(top, track._pad_stake_idx)

# Pick only from the visible, ordered stake buttons. Both callers check
# affordability of the entry stake before considering a raise.
func _next_stake_index(stakes: Array, loss: int) -> int:
	var top := maxi(0, stakes.bsearch(int(GameState.money), false) - 1)
	return mini(top, stakes.bsearch(loss, false))
