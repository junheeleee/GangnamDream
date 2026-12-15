extends "res://tools/FullStoryPolicyRun.gd"
## ORDER-840. Drive the venues the player actually has on the closing bill.
## Only for the gamble_* policies. No injected wallet, access flags or save.
const VENUES := preload("res://scenes/ui/FreeActivities.gd")
const ROTATION := ["race", "holdem", "casino"]
var _last_bill := -1
var _next_place := 0
var _venue_filter := OS.get_environment("MARKET_VENUE")
# Optional counterfactual. It can choose only a presented answer, and never
# restores a save, grants a job, unlocks a room or injects a balance.
var _support := OS.get_environment("MARKET_SUPPORT")
var _horse_target := -1
var _exchange_path := OS.get_environment("EXCHANGE_PATH")
var _holdem_path := OS.get_environment("HOLDEM_PATH")
var _cash_out := ""
var _prior_loss := false
var _hand_decisions := 0
var _started_club := 0
var _last_hand := ""
var _fold_count := 0
var _read_count := 0
# Use one starting profile and life policy. Finances may change later events
# and cards. The control skips monthly racing.
var _race_path := OS.get_environment("RACE_PATH")
var _lines := {}
var _seen_ticket := ""
var _paid_ticket := ""
var _late_care := OS.get_environment("MARKET_STRETCH") == "late"
var _stretch := _late_care or OS.get_environment("MARKET_STRETCH") == "1"
var _challenge := OS.get_environment("MARKET_CHALLENGE") == "1"

# Give every strategy the same fallback if the rescue job is actually offered.
func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	var pick := super(current, visible_indices)
	if not _exchange_path.is_empty():
		# The same account-opening and lesson choices for all ten styles.
		# Without the lesson a self-directed account may never see the
		# leverage and crypto events. Never label a fallback ETF as a coin.
		var admission := {"arc_paycheck_reality":1, "arc_invest_guidance":0}
		var choice := int(admission.get(current.get("id", ""), -1))
		if choice in visible_indices:
			print("DESK_ENTER ", GameState.turn, " ", current.id, " ", choice)
			_policy_pick_by_occurrence[_story_occurrence_id] = choice
			return choice
	var invitations := ["arc_sangchul_casino_decision", "gamble_high_room_invite"]
	if _venue_filter == "holdem":
		invitations.append_array(["arc_sangchul_03_network", "holdem_first_visit"])
		if not _holdem_path.is_empty():
			invitations.append_array(["arc_sangchul_02_coffee", "holdem_regular"])
	if _stretch and current.get("id") in invitations and 0 in visible_indices:
		_policy_pick_by_occurrence[_story_occurrence_id] = 0
		print("INVITE_ACCEPT ", GameState.turn, " ", current.id)
		return 0
	if _support in ["group", "family"]:
		var branch := int(_support == "family")
		var preferred := -1
		match str(current.get("id", "")):
			"gambling_rock_bottom", "gambling_rock_bottom_father_passed", "recovery_first_week":
				preferred = branch
			"recovery_relapse_test":
				preferred = 0
		if preferred in visible_indices:
			print("SUPPORT_CHOICE ", GameState.turn, " ", current.id, " ", preferred)
			_policy_pick_by_occurrence[_story_occurrence_id] = preferred
			return preferred
	if current.get("id") == "arc_rescue_job" and not GameState.flags.get("has_job", false):
		for i in visible_indices:
			if not str(current.choices[i].get("grant_job", "")).is_empty():
				_policy_pick_by_occurrence[_story_occurrence_id] = i
				return i
	return pick


func _drive_main(main: Node) -> bool:
	if SceneTransition.card_blocks_input():
		return false
	if not _profile_id.begins_with("gamble_") and _exchange_path.is_empty():
		return await super(main)
	var desk: Node = main.modal_layer.get_node_or_null("JanuaryReceipt")
	if not is_instance_valid(desk) or not desk.is_visible_in_tree() or desk.continue_button.disabled:
		return await super(main)
	var bill := int(desk.continue_button.get_meta("full_story_month_cash_confirm", 0))
	if bill <= _last_bill:
		return await super(main)
	_last_bill = bill
	if _support in ["group", "family"] and GameState.flags.get("in_recovery_started", false):
		return await super(main)
	var occasional := int(_profile.get("gamble_visit_gap_weeks", 0)) > 0
	if _race_path == "control" or not desk.offer_broker or GameState.money < 10000 or (occasional and bill % 8 != 0):
		return await super(main)
	if not _exchange_path.is_empty():
		if VENUES.venue_available("trading"):
			await _visit_bill(main, desk, "trading", bill)
			return false
		return await super(main)
	for offset in ROTATION.size():
		var index := (_next_place + offset) % ROTATION.size()
		var key: String = ROTATION[index]
		if not _venue_filter.is_empty() and _venue_filter != key:
			continue
		if not VENUES.venue_available(key):
			continue
		_next_place = (index + 1) % ROTATION.size()
		await _visit_bill(main, desk, key, bill)
		return false
	return await super(main)


# Reuse the table driver with the three live controls created by FreeActivities.
class CasinoControls extends Node:
	var jeongseon_casino: Node
	var slot_machine_game: Node
	var blackjack_table: Node


func _visit_bill(main: Node, desk: Node, key: String, bill: int) -> void:
	var before := roundi(GameState.money)
	var start_pressure := int(GameState.addiction_tendency)
	print("BILL_START ", bill, " ", key, " ", before)
	await _activate_button(desk.find_child("OpenBrokerage", true, false))
	var hub: VENUES = main._payday_broker
	if not is_instance_valid(hub) or not hub.buttons.has(key):
		_fail("missing venue: %s at %d" % [key, bill])
		return
	if hub.menu.visible:
		await _activate_button(hub.buttons[key])
	var sheet := hub.get_node_or_null("CasinoSheet")
	if is_instance_valid(sheet):
		print("RETURN_PAUSE ", bill, " ", key, " ", VENUES.Risk.recovering(GameState.flags))
		if VENUES.Risk.recovering(GameState.flags) and _gamble_strategy() != "chase":
			await _send_key(KEY_ESCAPE)
		else:
			await _activate_button(sheet.controls.back())
	var proxy := CasinoControls.new()
	if is_instance_valid(hub) and is_instance_valid(hub.session) and key == "casino":
		proxy.jeongseon_casino = hub.session
		proxy.slot_machine_game = hub.session.slot_machine_game
		proxy.blackjack_table = hub.session.blackjack_table
	var seat_tried := false
	var tickets := []
	var buy_ins := []
	for step in 4500:
		if not is_instance_valid(hub) or not is_instance_valid(hub.session) or _fatal:
			break
		if is_instance_valid(_active_main_tutorial_overlay(main)):
			await _send_key(KEY_ENTER)
			await get_tree().create_timer(0.15).timeout
		elif key == "trading":
			await _drive_trading(hub.session)
		elif key == "casino":
			if not await _drive_casino(proxy):
				await get_tree().process_frame
		elif key == "race":
			if (_challenge or _race_path in ["stakes", "private"]) and not seat_tried:
				seat_tried = true
				await _choose_stand(hub.session)
			if hub.session._phase == TRACK.Phase.RACE and tickets.size() == hub.session._completed_races:
				tickets.append(hub.session._bet_stake)
			if _challenge and hub.session._seat == "private":
				await _challenge_ticket(hub.session)
			elif not _race_path.is_empty():
				await _study_ticket(hub.session)
			else:
				await _drive_racetrack(hub.session)
		else:
			var entering: bool = hub.session._phase == HOLDEM_PHASE_SETUP
			await _drive_holdem(hub.session)
			if entering and is_instance_valid(hub) and is_instance_valid(hub.session) and hub.session._phase != HOLDEM_PHASE_SETUP:
				buy_ins.append(hub.session._buy_in)
	proxy.free()
	if is_instance_valid(hub):
		if is_instance_valid(hub.session) or hub.save_warning.visible:
			_fail("venue did not close or save: %s at %d" % [key, bill])
			return
		await _activate_button(hub.buttons.back)
	print("VENUE_PRESSURE ", bill, " ", key, " ", start_pressure, " ", GameState.addiction_tendency, " ", GameState.get_total_asset_value(), " ", GameState.money)
	print("BILL_END ", bill, " ", key, " ", roundi(GameState.money) - before, " tickets=", tickets, " buyins=", buy_ins)

# No effective strength, true form or result is visible to this policy.
static func form_pick(horses: Array) -> int:
	var best := -1.0
	var pick := 0
	for i in horses.size():
		var h: Dictionary = horses[i]
		var score: float = (0.55 + 0.27 * h.star_class) * (0.75 + 0.10 * h.star_dist) \
			* (0.75 + 0.10 * h.star_cond) * (0.85 + 0.05 * h.star_jockey) * float(h.odds)
		if h.has("pace_pressure"):
			score = TRACK.HW.public_read(h, h.pace_pressure) * float(h.odds)
		if score > best:
			pick = i
			best = score
	return pick


func _drive_racetrack(track: TRACK) -> void:
	if track._phase == RACE_PHASE_BETTING and track._picks.is_empty() and GameState.money >= int(track._session_stakes[0]):
		if _horse_target < 0:
			var horses: Array = track._race.horses
			_horse_target = 0
			if _profile_id.begins_with("gamble_skilled"):
				_horse_target = track._value_pick()
				if _horse_target < 0:
					_horse_target = form_pick(horses)
			elif _gamble_strategy() == "random":
				_horse_target = hash([_profile.seed, GameState.turn, track._completed_races]) % horses.size()
			print("HORSE ", GameState.turn, " ", track._completed_races, " ", _horse_target)
		if track._pad_horse_idx != _horse_target:
			await _send_key(KEY_DOWN)
			return
	else:
		_horse_target = -1
	await super(track)

# The challenge must earn its invitation, qualifying balance and high seat.
# One private ticket per visit, bibs 1/2/3. No outcome or hidden state lookup.
func _choose_stand(track: TRACK) -> void:
	print("STAND_AVAILABLE ", GameState.turn, " ", GameState.money, " ", track._seats.keys(), " pressure=", GameState.addiction_tendency)
	if not track._seat_button.visible:
		return
	for key in [KEY_X, KEY_ENTER]:
		await _send_key(key)
	var sheet := track.get_node_or_null("CasinoSheet")
	if not is_instance_valid(sheet):
		_fail("Seat picker missing")
		return
	await _activate_button(sheet.controls[-2])
	print("STAND_CHOSEN ", GameState.turn, " ", track._seat)


func _challenge_ticket(track: TRACK) -> void:
	if track._phase == TRACK.Phase.RACE:
		await get_tree().process_frame
		return
	if track._phase == TRACK.Phase.RESULT:
		print("CHALLENGE_RESULT ", GameState.turn, " cash=", GameState.money, " pressure=", GameState.addiction_tendency, " assets=", GameState.get_total_asset_value())
		await _send_key(KEY_ESCAPE)
		return
	var sheet := track.get_node_or_null("CasinoSheet")
	if is_instance_valid(sheet):
		await _activate_button(sheet.controls.back())
	elif track._bet_type != TRACK.BetType.TRIFECTA:
		await _send_key(KEY_RIGHT)
	elif track._picks.size() < 3:
		await _send_key(KEY_DOWN if track._picks.has(track._pad_horse_idx) else KEY_ENTER)
	elif track._pad_stake_idx == 0 and GameState.money >= 30000000:
		await _send_key(KEY_PAGEDOWN)
	else:
		print("CHALLENGE_ODDS ", GameState.turn, " ", track._current_odds())
		await _send_key(KEY_ENTER)


# Optional single-game path. Use the actual lobby card and table controls each
# month. The policy never inspects the shoe, dice, wheel or future payments.
const WHEEL := preload("res://scenes/RouletteTable.gd")
var _game_filter := OS.get_environment("MARKET_GAME")


func _drive_casino(main: Node) -> bool:
	if _game_filter.is_empty() or _venue_filter != "casino":
		return await super(main)
	var lobby: Node = main.jeongseon_casino
	var table: Node = lobby._active_game
	var limit := int(_profile.get("casino_spins_per_visit", 5))
	if await _drive_casino_sheet(lobby) or await _drive_casino_sheet(table):
		return true
	if lobby.visible:
		if _leave_casino or lobby._session_rounds >= limit or GameState.money < 10000:
			print("TABLE_END ", GameState.turn, " ", _game_filter, " ", lobby._session_rounds, " ", lobby.wallet.row)
			_leave_casino = false
			await _send_key(KEY_ESCAPE)
		elif lobby._game_entries[lobby._pad_game_idx].tutorial_id == _game_filter:
			await _send_key(KEY_ENTER)
		else:
			await _send_key(KEY_RIGHT)
		return true
	if not is_instance_valid(table) or not table.visible:
		return false
	if lobby._active_game_id != _game_filter:
		_fail("Unexpected table: " + str(lobby._active_game_id))
		return true
	if _game_filter == "blackjack":
		if _larger_tables() and not table._lesson_open and table._phase == BLACKJACK_TABLE.Phase.BETTING and not _leave_casino and table._rounds < limit and GameState.money >= 10000:
			await _choose_chip(table._stake, _table_target(table))
		else:
			await _drive_blackjack(table, limit)
		return true
	# The five remaining tables share idle / animating / result phases.
	var phase := int(table._phase)
	if phase == 1:
		await get_tree().create_timer(0.1).timeout
	elif _leave_casino or int(table._rounds) >= limit or GameState.money < 10000:
		await _send_key(KEY_ESCAPE)
	elif phase == 2:
		await _send_key(KEY_ENTER)
	else:
		await _place_table_chip(table)
	return true


func _place_table_chip(table: Node) -> void:
	var stake := int(table._active_stake if _game_filter in ["baccarat", "slot"] else table._stake)
	var target_chip := _table_target(table)
	if stake != target_chip:
		await _choose_chip(stake, target_chip)
		return
	match _game_filter:
		"baccarat":
			var target: String = table._pad_target()
			if table._total_bet() > 0:
				await _send_key(KEY_ENTER if target == "DEAL" else KEY_DOWN)
			elif target == "DEAL":
				await _send_key(KEY_UP)
			else:
				await _send_key(KEY_ENTER if target == "B" else KEY_RIGHT)
		"roulette":
			if table._bet_amount > 0:
				await _send_key(KEY_ENTER if table._pad_mode == WHEEL.PadMode.ACTION else KEY_DOWN)
			elif table._pad_mode == WHEEL.PadMode.ACTION or table._pad_outside_idx != 0:
				await _send_key(KEY_UP)
			else:
				await _send_key(KEY_ENTER)
		"slot", "daisai", "bigwheel":
			await _send_key(KEY_ENTER)
		_:
			_fail("Unknown table: " + _game_filter)


# The stretch run accepts both actual invitations and prioritizes health
# choices outside the tables. The normal matched comparison never enables it.
func _choice_policy() -> Dictionary:
	var policy := super()
	if not _stretch or (_late_care and GameState.turn < 120):
		return policy
	var careful := policy.duplicate(true)
	careful.effect_weights.merge({"health": 3.0, "mental": 2.0}, true)
	return careful


func _larger_tables() -> bool:
	return _stretch and GameState.turn >= 97


# Same life profile. No private coefficients or next quote are passed to the policy.
func _trading_plan(board: Node) -> Array:
	if _exchange_path.is_empty():
		return super(board)
	if _exchange_path == "observe":
		return []
	if _exchange_path not in ["value","reports","momentum"]:
		var old: String = _profile.trading_strategy
		_profile.trading_strategy = _exchange_path
		var plan := super(board)
		_profile.trading_strategy = old
		return plan
	const Market := preload("res://systems/InvestmentSystem.gd")
	var listed: Array = board._asset_ids()
	var best := -INF
	var pick := ""
	var orders := []
	for id in listed:
		if id not in Market.ISSUERS:
			continue
		var row := Market.public_note(id, GameState.market_context)
		var history: Array = GameState.price_history.get(id, [])
		if row.is_empty() or history.size() < 2:
			continue
		var change := float(history.back()) / maxf(1.0, float(history[-2])) - 1.0
		var score := change * 100.0
		if _exchange_path == "value":
			score = float(row.estimate) - 100.0 * change
		elif _exchange_path == "reports":
			score = float(row.pulse) * 3.0 + (float(row.actual) - row.consensus if row.has("actual") else 0.0)
		if score > best:
			best = score
			pick = str(id)
	if best <= 0:
		pick = ""
	for id in GameState.portfolio:
		if id != pick and id in Market.ISSUERS and orders.size() < 2:
			orders.append(["sell", str(id), 0.5 if _exchange_path == "value" else 1.0])
	if not pick.is_empty() and GameState.money >= 400000:
		orders.append(["buy", pick, 0.25])
	return orders


func _drive_holdem(club: Node) -> void:
	if not _holdem_path.is_empty():
		await _play_club(club)
		return
	if _larger_tables() and club._phase == HOLDEM_PHASE_SETUP and not club._debt_scene_open:
		var target := 0
		for amount: int in club._affordable_buyins():
			if amount <= GameState.money - GameState.get_monthly_required_cash():
				target = maxi(target, amount)
		if target == 0:
			await _send_key(KEY_ESCAPE)
		else:
			await _send_key(KEY_ENTER if club._buy_in == target else (KEY_LEFT if club._buy_in > target else KEY_RIGHT))
		return
	await super(club)


# These policies operate the same ticket and action cursors as a player.
# Decisions use our own cards, public bets, shown tells and learned notes.
func _play_club(club: Node) -> void:
	var visit := str(club.get_instance_id())
	if club._debt_scene_open:
		await _send_key(KEY_ENTER) # default: decline the loan
		return
	if club._phase == HOLDEM_PHASE_SETUP:
		if _started_club != club.get_instance_id():
			_started_club = club.get_instance_id()
			# Reproducible initial shuffle and tell stream, independent of policy.
			club._rng.seed = 810012 + int(GameState.turn)
			club._tell_rng.seed = 415075 + int(GameState.turn)
		var budget := int(GameState.money - GameState.get_monthly_required_cash())
		var cap := 100000
		if _holdem_path == "chase" and _prior_loss:
			cap = 500000
		if _holdem_path == "vip":
			cap = budget / 3
		var target := 0
		for amount in club._affordable_buyins():
			if amount <= mini(cap, budget):
				target = int(amount)
		await _send_key(KEY_ESCAPE if target == 0 else (KEY_ENTER if club._buy_in == target else (KEY_LEFT if club._buy_in > target else KEY_RIGHT)))
		return
	if club._phase == HOLDEM_PHASE_RESULT:
		if _cash_out != visit:
			_cash_out = visit
			var net := int(club._player_stack - club._buy_in)
			_prior_loss = net < 0
			print("CLUB_END ", GameState.turn, " ", club._buy_in, " ", club._hands_played, " ", net,
				" ", _hand_decisions, " ", _read_count, " ", _fold_count, " ", club._blind_scale)
		await _send_key(KEY_ENTER)
		return
	if club._phase == HOLDEM_PHASE_SHOWDOWN:
		var code := visit + "/" + str(club._hands_played)
		if _last_hand != code:
			_last_hand = code
			print("CLUB_HAND ", GameState.turn, " ", club._hands_played, " ", club._showdown_net, " ", club._pot, " ", club._seated)
		await _send_key(KEY_ESCAPE if club._hands_played >= 3 else KEY_ENTER)
		return
	if not club._is_player_action_waiting():
		await get_tree().process_frame
		return
	var moves: Array = club._player_pad_actions()
	var shown := _gamble_read_tell(club._turn_read)
	var known := shown if _holdem_path in ["reader", "adaptive", "vip"] else ""
	var idx := club_decision(_holdem_path, moves, club._hole, club._community, club._pot, known, _prior_loss,
		hash([GameState.turn, _hand_decisions]))
	_hand_decisions += 1
	_read_count += int(not known.is_empty())
	_fold_count += int(idx == 0)
	for step in moves.size():
		if club._pad_action_idx == idx:
			break
		await _send_key(KEY_RIGHT)
	if club._pad_action_idx != idx:
		_fail("unreachable club action")
		return
	await _send_key(KEY_ENTER)


static func club_decision(style: String, moves: Array, cards: Array, board: Array,
		pot: int, tell: String, last_loss: bool, roll: int) -> int:
	var due := int(moves[1].amount)
	var cost := float(due) / maxi(pot + due, 1)
	var value := TH_POLICY.table_strength(cards, board)
	var pass_action := 0 if due else 1
	var push := 2 if moves.size() > 2 else 1
	match style:
		"loose": return 1
		"random": return posmod(roll, moves.size())
		"tight": return pass_action if value < 0.62 else (push if value >= 0.83 else 1)
		"bully": return push if value > 0.23 else pass_action
		"jam": return moves.size() - 1
		"chase": return push if last_loss else 1
	if tell == "strong":
		value -= 0.18
	elif tell == "bluff":
		value += 0.17
	if style == "adaptive" and not due and board.size() >= 3 and posmod(roll, 5) == 0:
		return push
	if value >= 0.69:
		return push
	return 1 if value >= cost + 0.14 else pass_action


func _drive_casino_sheet(host: Node) -> bool:
	if _larger_tables() and is_instance_valid(host):
		var sheet := host.get_node_or_null("CasinoSheet")
		if is_instance_valid(sheet) and sheet.is_visible_in_tree() and sheet.controls.front() is HSlider:
			var slider: HSlider = sheet.controls.front()
			slider.value = maxf(0, slider.max_value - 1)
	return await super(host)


func _table_target(table: Node) -> int:
	if not _larger_tables():
		return 10000
	var chips: Array = table._session_stakes if _game_filter in ["blackjack", "baccarat"] else table.STAKE_OPTIONS
	var cap := mini(int(table.wallet.row.limit) / 5, roundi(GameState.money - GameState.get_monthly_required_cash()))
	var target := 10000
	for chip: int in chips:
		if chip <= cap:
			target = maxi(chip, target)
	return target


func _choose_chip(stake: int, target: int) -> void:
	await _send_key(KEY_ENTER if stake == target else (KEY_PAGEUP if stake > target else KEY_PAGEDOWN))

# Study one runner from the live view. Never inspect a future split, incident,
# underlying strength, winner or random state to choose a horse.
func _study_ticket(track: TRACK) -> void:
	var bill := _last_bill
	if track._phase == TRACK.Phase.RACE:
		if track._speed == 1.0:
			await _send_key(KEY_F)
			return
		var key := "%s-%s" % [bill, track._completed_races]
		if _seen_ticket != key:
			var horse: Dictionary = track._race.horses[track._watch]
			var remaining := float(track._race.distance) * (1.0 - track._display_progress(horse, track._watch))
			if 535.0 <= remaining and remaining <= 640.0:
				_lines[horse.name] = signf(TRACK.HR.bend_line(horse, remaining))
				_seen_ticket = key
		await get_tree().process_frame
		return
	if track._phase == TRACK.Phase.RESULT:
		var key := "%s-%s" % [bill, track._completed_races]
		if key != _paid_ticket:
			var runner: Dictionary = track._race.horses[track._picks.front()]
			print("STUDY ", bill, " ", track._completed_races, " ", track._seat, " ", track._picks.front(),
				" ", runner.odds, " ", int(track._bet_stake), " ", int(track._payout_amt), " ", int(GameState.money),
				" ", _lines.size(), " ", _seen_ticket, " ", runner.name)
			_paid_ticket = key
		_horse_target = -1
		await _send_key(KEY_ESCAPE if track._completed_races >= 3 or _study_budget(track) < 0 else KEY_ENTER)
		return
	var sheet := track.get_node_or_null("CasinoSheet")
	if is_instance_valid(sheet):
		await _activate_button(sheet.controls.back())
		return
	var slot := _study_budget(track)
	if slot < 0 and not (_race_path == "private" and track._seat == "private"):
		await _send_key(KEY_ESCAPE)
	elif track._bet_type != TRACK.BetType.WIN:
		await _send_key(KEY_RIGHT)
	elif track._picks.is_empty():
		if _horse_target < 0:
			_horse_target = study_pick(track._race, _lines, "price_one" if _race_path == "private" else _race_path,
				hash([_profile.seed, bill, track._completed_races]))
			if _race_path == "private" and track._seats.has("private"):
				await _compare_archive(track)
		await _send_key(KEY_DOWN if track._pad_horse_idx != _horse_target else KEY_ENTER)
	elif track._pad_stake_idx != slot:
		await _send_key(KEY_PAGEDOWN if track._pad_stake_idx < slot else KEY_PAGEUP)
	else:
		await _send_key(KEY_ENTER)


# A cautious regular can compare the two actual archive columns, then
# take a smaller seat. Do not use the form of an unplayed race.
func _compare_archive(track: TRACK) -> void:
	if track._seat != "private":
		await _choose_stand(track)
	if track._seat != "private":
		_fail("Private seat missing")
		return
	for step in track._race.horses.size():
		if track._pad_horse_idx == _horse_target:
			break
		await _send_key(KEY_DOWN)
	await _send_key(KEY_N)
	var room := track.get_node_or_null("RaceLounge")
	if not is_instance_valid(room):
		_fail("Archive did not open")
		return
	for frame in 180:
		if room._cols.all(func(c): return c.film.is_empty() or c.bend_seen):
			break
		await get_tree().process_frame
	var best := -1.0
	var first := _horse_target
	for col in room._cols:
		var horse: Dictionary = track._race.horses[col.gate]
		var line := float(_lines.get(horse.name, 0))
		if not col.film.is_empty() and col.bend_seen:
			line = signf(TRACK.HR.bend_line(col.film, 600.0))
		var score := archive_score(track._race, col.gate, line, true)
		if score > best:
			best = score
			_horse_target = col.gate
	await _send_key(KEY_ESCAPE)
	await _send_key(KEY_X)
	await _send_key(KEY_ENTER)
	var seats := track.get_node_or_null("CasinoSheet")
	if not is_instance_valid(seats):
		_fail("Return to small tickets unavailable")
		return
	await _activate_button(seats.controls.front())
	print("STUDIED ", GameState.turn, " ", first, " ", _horse_target, " ", track._seat)


static func archive_score(card: Dictionary, gate: int, line: float, band: bool) -> float:
	var horse: Dictionary = card.horses[gate]
	var factor := 1.0
	if gate == card.scout_gate:
		factor = {"loose": 1.04, "stiff": 0.96, "even": 1.0}[card.scout_note]
	if band:
		factor *= {"shortened": 1.12, "steady": 1.0, "drifted": 0.88}[horse.price_band]
	return (1.0 - 0.21 * TRACK.HW.Study.bend_bias(card.track_i, card.front) * line) * factor / float(horse.odds)


func _study_budget(track: TRACK) -> int:
	var liquid := int(GameState.money - GameState.get_monthly_required_cash())
	var cap := mini(100000, liquid)
	if _race_path == "stakes":
		cap = int(liquid * 0.35)
	for i in range(track._session_stakes.size() - 1, -1, -1):
		if track._session_stakes[i] <= cap:
			return i
	return -1


static func study_pick(card: Dictionary, memory: Dictionary, path: String, draw: int) -> int:
	if path == "random":
		return posmod(draw, card.horses.size())
	var scores := []
	var pressure := TRACK.HW.pace_pressure(card.distance, card.front, card.weather in ["wind", "squall"], card.track_i == 2)
	for h in card.horses:
		var score := TRACK.HW.public_read(h, 0.0 if path == "form" else pressure)
		if path == "favorite":
			score = -float(h.odds)
		if path == "price_one":
			score = 1.0 / float(h.odds)
		if path in ["watch", "value", "stakes", "price_one"]:
			score *= 1.0 - 0.21 * TRACK.HW.Study.bend_bias(card.track_i, card.front) * float(memory.get(h.name, 0))
		if path in ["value", "stakes"]:
			score *= float(h.odds)
		scores.append(score)
	return scores.find(scores.max())
