extends Node
## ORDER-840 G1 regression: the stakes grow with the run. In a full run the
## racetrack seat options and hold'em buy-ins/blinds come from the highest open tier
## of gamble_stake_ledger (turn, story flags, habit visits, cash) and are fixed
## when the table opens; outside a full run the tables keep their fixed lists.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const LADDER := preload("res://systems/GambleStakeLadder.gd")
const TRACK := preload("res://scenes/RaceTrack.gd")
const CLUB := preload("res://scenes/HoldemClub.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_tiers()
	await _check_tables()
	await _check_chasing()
	await _check_hand_pressure()
	if OS.get_environment("MARKET_COMPARE") == "1":
		_matched_trials()
	GameState.flags.erase(FLOW.STATE_KEY)
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	if not _failures.is_empty():
		for failure in _failures:
			push_error("GAMBLE_STAKE_LADDER_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("GAMBLE_STAKE_LADDER_CHECK_OK tiers=%d gates=11 tables=1 legacy=1 chase=1 forced=1 rebuy=1 peak=1" % (LADDER.ledger().get("tiers", []) as Array).size())
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _visits(n: int) -> Dictionary:
	return {"branch_habit_state": {"visits": {"holdem": n, "racetrack": n}}}


func _check_tiers() -> void:
	_expect(LADDER.tier("holdem", {}, 1, 500000.0).get("id", "") == "entry", "W1 is not the entry tier")
	_expect(LADDER.tier("holdem", _visits(3), 60, 5_000_000.0).get("id", "") == "entry",
		"the regular tier opens before four visits")
	_expect(LADDER.tier("holdem", _visits(4), 60, 5_000_000.0).get("id", "") == "regular",
		"four visits in year 2 do not open the regular tier")
	var invited := _visits(4)
	invited["casino_club_introduced"] = true
	# ORDER-840 G4: the introduction alone no longer opens the room; the
	# year-3 elevator scene's acceptance does.
	_expect(LADDER.tier("holdem", invited, 100, 30_000_000.0).get("id", "") == "regular",
		"the high-stakes room opens without the year-3 decision")
	invited["gamble_high_room_accepted"] = true
	_expect(LADDER.tier("holdem", invited, 100, 10_000_000.0).get("id", "") == "regular",
		"the high-stakes room opens without the cash")
	_expect(LADDER.tier("holdem", invited, 100, 30_000_000.0).get("id", "") == "high_stakes",
		"Sangchul's introduction, year 3 and the cash do not open the high-stakes room")
	_expect(LADDER.holdem_blind_scale(invited, 100, 30_000_000.0) == 10, "the high-stakes blinds are not ten times")
	# The private tier keeps a rare 30억 tail open (user decision 2026-11-28);
	# 835 E5 lowered its cash gate to 3천만 (no measured gambler held 1억).
	var seen := invited.duplicate(true)
	seen["gamble_high_stakes_seen"] = true
	_expect(LADDER.tier("holdem", seen, 150, 20_000_000.0).get("id", "") == "high_stakes",
		"the private game opens without 3천만 in cash")
	_expect(LADDER.tier("holdem", seen, 150, 30_000_000.0).get("id", "") == "private",
		"year 4, a high-stakes visit and 3천만 do not open the private game")
	_expect(LADDER.tier("holdem", invited, 150, 200_000_000.0).get("id", "") == "high_stakes",
		"the private game opens before any high-stakes visit")
	_expect(LADDER.tier("holdem", seen, 150, 200_000_000.0).get("id", "") == "private",
		"year 4, a high-stakes visit and 1억 do not open the private game")
	_expect((LADDER.race_stakes(seen, 150, 200_000_000.0) as Array).has(100000000),
		"the private racetrack does not take a 1억 stake")
	var regular := seen.duplicate(true)
	regular.horse_world = {"notebook": {"months": 11}}
	_expect(not LADDER.race_seats(regular, 145, 20000000).has("private"), "premature pass")
	regular.horse_world.notebook.months = 12
	_expect(LADDER.race_seats(regular, 145, 20000000).has("private")
		and LADDER.race_stakes(regular, 145, 20000000).front() == 10000000
		and not LADDER.race_seats(regular, 144, 20000000).has("private")
		and not LADDER.race_seats(regular, 145, 19999999).has("private")
		and LADDER.tier("holdem", regular, 145, 20000000).id == "high_stakes", "regular pass crossed a gate")
	regular.erase(LADDER.HIGH_STAKES_SEEN_FLAG)
	_expect(not LADDER.race_seats(regular, 145, 30000000).has("private"), "missing high visit")
	regular[LADDER.HIGH_STAKES_SEEN_FLAG] = true
	regular.gamble_high_room_declined = true
	_expect(LADDER.race_seats(regular, 145, 30000000).keys() == ["entry"], "regular pass undid refusal")
	var marks := invited.duplicate(true)
	LADDER.note_open("holdem", marks, 100, 30_000_000.0)
	_expect(bool(marks.get("gamble_high_stakes_seen", false)), "opening the high-stakes room is not recorded")
	var plain := _visits(4)
	LADDER.note_open("holdem", plain, 60, 5_000_000.0)
	_expect(not plain.has("gamble_high_stakes_seen"), "a regular table counts as high stakes")


func _check_tables() -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.flags["casino_club_introduced"] = true
	GameState.flags["gamble_high_room_accepted"] = true
	GameState.flags["branch_habit_state"] = {"visits": {"holdem": 5, "racetrack": 5}}
	GameState.turn = 110
	GameState.add_settled_cash(40_000_000.0 - float(GameState.money))
	var track: Control = TRACK.new()
	add_child(track)
	await get_tree().process_frame
	track.open()
	_expect(track._session_stakes[0] == 10000 and not GameState.flags.has(LADDER.HIGH_STAKES_SEEN_FLAG), "entry was promoted automatically")
	track._take_seat("private")
	_expect(track._session_stakes[0] == 10000, "unavailable seat")
	track._take_seat("high_stakes")
	_expect(GameState.flags.get(LADDER.HIGH_STAKES_SEEN_FLAG, false), "no high room receipt")
	_expect((track.get("_session_stakes") as Array).has(3000000), "explicit high seat did not use the ladder")
	GameState.add_settled_cash(1_000_000.0 - float(GameState.money))
	_expect((track.get("_session_stakes") as Array).has(3000000), "the track's stakes changed mid-visit")
	track.queue_free()
	GameState.add_settled_cash(40_000_000.0 - float(GameState.money))
	var club: Control = CLUB.new()
	add_child(club)
	await get_tree().process_frame
	club.call("_apply_stake_ladder")
	_expect((club.get("_session_buyins") as Array).has(10000000) and int(club.call("_big_blind")) == 100000,
		"the full-run club does not open the high-stakes room")
	club.queue_free()
	GameState.flags.erase(FLOW.STATE_KEY)
	var legacy: Control = CLUB.new()
	add_child(legacy)
	await get_tree().process_frame
	legacy.call("_apply_stake_ladder")
	_expect((legacy.get("_session_buyins") as Array) == CLUB.VALID_BUYINS and int(legacy.call("_big_blind")) == 10000,
		"outside a full run the club no longer uses its fixed buy-ins")
	legacy.queue_free()
	await get_tree().process_frame

# Exercise the normal keyboard driver without starting its title-to-ending run.
class TicketDriver extends "res://tools/FullStoryPolicyRun.gd":
	func _ready() -> void:
		pass


func _check_chasing() -> void:
	const RISK := preload("res://systems/CasinoRisk.gd")
	_expect(not RISK.is_chase(0, 100000) and not RISK.is_chase(30000, 59999)
		and RISK.is_chase(30000, 60000), "double-stake boundary")
	GameState.start_new_game()
	GameState.turn = 80
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.add_settled_cash(5000000.0 - GameState.money)
	var track := TRACK.new()
	var driver := TicketDriver.new()
	driver._profile = {"gamble_strategy": "chase", "race_bets_per_visit": 3}
	add_child(driver)
	add_child(track)
	track.skip_countdown_for_smoke = true
	track._rng.seed = 840
	track.open()
	track._set_bet_type(TRACK.BetType.TRIFECTA)
	track._picks = [0, 1, 2]
	track._place_bet(10000)
	# The first pick won, but the ticket did not.
	track._finish = [track._race.horses[0], track._race.horses[2], track._race.horses[1]]
	track._finish_race()
	_expect(track.last_lost_stake() == 10000, "a wrong-order ticket was treated as a win")
	track._on_exit()
	var restored: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.flags["horse_world"] = restored.flags.horse_world
	GameState.flags[RISK.TRACK] = restored.flags[RISK.TRACK]
	_expect(GameState.addiction_tendency == 0, "small trifecta penalized on its own")
	track.open()
	track._set_bet_type(TRACK.BetType.WIN)
	track._new_race()
	_expect(track.last_lost_stake() == 10000, "a reload, re-entry or skipped race erased the loss")
	var before := int(GameState.addiction_tendency)
	var cash := float(GameState.money)
	await driver._drive_racetrack(track)
	_expect(track._picks.size() == 1 and track._pad_stake_idx == 0 and GameState.money == cash,
		"selecting a horse changed the stake or bought a ticket")
	var bar := track.find_child("TicketComparison", true, false) as HBoxContainer
	_expect(bar != null, "missing comparison after a lost ticket")
	if bar:
		var motion := InputEventMouseMotion.new()
		var button := bar.get_parent().get_child(-1).get_child(2) as Button
		motion.position = button.get_global_rect().get_center()
		motion.relative = Vector2(24, 16)
		get_viewport().push_input(motion, true)
		await get_tree().process_frame
		var fields: Array = bar.get_meta("fields", [])
		_expect(track._pad_stake_idx == 2 and fields.size() == 3
			and fields[1][1] == TRACK.Readout.won(100000) and fields[2][1] == TRACK.Readout.won(cash - 100000),
			"hover and confirmation would charge different stakes")
	for i in 4:
		if track._phase != TRACK.Phase.BETTING: break
		await driver._drive_racetrack(track)
	_expect(track._phase == TRACK.Phase.RACE and track._bet_stake == 30000, "the driver skipped a stake")
	track._place_bet(30000)
	_expect(GameState.money == cash - 30000 and GameState.addiction_tendency == before,
		"a second accept counted another payment or pressure")
	track._finish = track._race.horses.duplicate()
	track._finish_race()
	_expect(GameState.addiction_tendency == before + 4, "one real chase, charged once even on a win")
	_expect(track.last_lost_stake() == 0, "a winning ticket did not clear the loss")
	track._world.last_finished_ticket.lost_stake = 30000
	GameState.turn += 1
	_expect(track.last_lost_stake() == 0, "a previous week leaked into a fresh visit")
	track._world.last_finished_ticket.erase("week")
	track._world.last_finished_ticket.erase("lost_stake")
	_expect(track.last_lost_stake() == 0, "legacy ticket invented a loss")
	track._on_exit()
	track.queue_free()
	driver.queue_free()
	await get_tree().process_frame

func _check_hand_pressure() -> void:
	const RISK := preload("res://systems/CasinoRisk.gd")
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.turn = 149
	GameState.add_settled_cash(5000000.0 - GameState.money)
	var club := CLUB.new()
	add_child(club)
	club._open_session()
	club._buy_in = 50000
	club._hand_start_stack = 50000
	club._forced_chips = 10000
	club._committed[0] = 10000
	club._player_stack = 40000
	club._record_hand_risk(-10000)
	_expect(not GameState.flags.has(RISK.CLUB) and GameState.addiction_tendency == 0, "blind-only fold was a voluntary wager")
	club._committed[0] = 20000
	club._player_stack = 30000
	club._record_hand_risk(-20000)
	club._phase = CLUB.Phase.SHOWDOWN
	club._show_result_screen()
	_expect(GameState.money == 4980000 and GameState.addiction_tendency == 0, "small loss at checkout")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.flags[RISK.CLUB] = restored.flags[RISK.CLUB]
	club._open_session()
	club._buy_in = 100000
	club._hand_start_stack = 100000
	club._committed[0] = 30000
	club._player_stack = 130000
	club._record_hand_risk(30000)
	_expect(GameState.addiction_tendency == 4, "doubled losing buy-in did not survive reload")
	club._hand_start_stack = 130000
	club._committed[0] = 80000
	club._player_stack = 150000
	club._record_hand_risk(20000)
	var peak := float(GameState.peak_asset)
	_expect(peak == GameState.get_total_asset_value() + 50000, "poker high included original buy-in")
	club._phase = CLUB.Phase.SHOWDOWN
	club._show_result_screen()
	_expect(GameState.addiction_tendency == 4 and GameState.flags[RISK.CLUB].chases == 1, "larger pot or winning checkout was charged")
	_expect(GameState.get_total_asset_value() == peak, "chip and checkout values disagree")
	GameState.turn += 1
	_expect(RISK.evening(RISK.CLUB).charged == 0 and RISK.evening(RISK.CLUB).last_loss == 0, "old rebuy penalty rolled over")
	for gap in [4,5,4]:
		var level := 10 if GameState.turn == 152 else 1
		var week := int(GameState.turn)
		GameState.flags.holdem_regulars.checkout = {"week":week - gap, "level":1, "loss":50000}
		club._open_session()
		club._blind_scale = level
		club._buy_in = 100000
		club._hand_start_stack = 100000
		club._committed[0] = 30000
		club._player_stack = 100000
		club._record_hand_risk(0)
		_expect(RISK.evening(RISK.CLUB).chases == int(gap == 4 and level == 1), "loss crossed months or tiers")
		GameState.turn += 1
	club.queue_free()
	await get_tree().process_frame


# Optional matched comparison on a frozen field. The same shuffled shoe/race
# is scored for every policy. None of these calls changes a player's state.
const POLICY := preload("res://tools/MonthlyMarketRun.gd")
const BJ := preload("res://systems/Blackjack.gd")


func _matched_trials() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 840145
	var world := {}
	var control := RandomNumberGenerator.new()
	control.seed = 8401450
	const N := 12000
	for info in [55, 85]:
		rng.seed = 840145
		control.seed = 8401450
		world.clear()
		var totals := [0, 0, 0, 0]
		var hits := [0, 0, 0, 0]
		var jackpots := [0, 0, 0]
		var chances := [0, 0, 0]
		var tri_hits := 0
		var tip_count := 0
		for n in N:
			if n % 60 == 0:
				world.clear()
			var card := TRACK.HW.make_card(world, rng, info)
			var advisor := RandomNumberGenerator.new()
			advisor.seed = hash([rng.state, "tip"])
			var tip := TRACK.HW.gen_tip(card, advisor, info)
			var horses: Array = card.horses
			var form := POLICY.form_pick(horses)
			var dot := roundi(float(tip.cred) * 5)
			var picks := [control.randi_range(0, horses.size() - 1), form, tip.target, tip.target if dot >= 4 else form]
			var finish := TRACK.HR.simulate(card, rng)
			for i in picks.size():
				var paid := int(TRACK.HR.payout_win(card, picks[i], 10000, finish))
				hits[i] += int(paid > 0)
				totals[i] += paid - 10000 - (3000 if i >= 2 else 0)
			tip_count += int(dot >= 4)
			var odds := TRACK.HR.trifecta_odds(card, 0, 1, 2)
			var payout := TRACK.HR.payout_trifecta(card, 0, 1, 2, 10000000, finish)
			tri_hits += int(payout > 0)
			for i in 3:
				var stake: int = [10000000, 30000000, 100000000][i]
				chances[i] += int(roundi(odds * stake) - stake >= GameState.GANGNAM_TARGET)
				jackpots[i] += int(roundi(payout * (float(stake)/10000000)) - stake >= GameState.GANGNAM_TARGET)
		print("MATCHED_RACES ", info, " N=", N, " hits=", hits, " net=", totals, " four_dots=", tip_count, " tri_hits=", tri_hits, " quotes=", chances, " net3b=", jackpots)
		_expect(tri_hits > 0 and jackpots[1] > 0, "30억 payout path missing")
	var bj_net := [0, 0, 0]
	for trial in N:
		var shoe := BJ.new_shoe(rng)
		for mode in 3:
			bj_net[mode] += _flat_hand(shoe.duplicate(), mode, control)
	print("MATCHED_HANDS N=", N, " net=", bj_net)


# Compare legal hit/stand decisions on a fixed 10,000 stake. Exclude split and
# double on both sides. Dealer draws the next available card in that branch.
func _flat_hand(shoe: Array, mode: int, control: RandomNumberGenerator) -> int:
	var player := [shoe.pop_front()]
	var dealer := [shoe.pop_front()]
	player.append(shoe.pop_front())
	dealer.append(shoe.pop_front())
	if BJ.is_blackjack(dealer):
		return 0 if BJ.is_blackjack(player) else -10000
	if BJ.is_blackjack(player):
		return 15000
	while BJ.hand_value(player) < 21:
		var draw := BJ.hand_value(player) < 17
		if mode == 0:
			draw = control.randi_range(0, 1) == 1
		if mode == 2:
			draw = BJ.basic_strategy(player, dealer[0], false, false) == "H"
		if not draw:
			break
		player.append(shoe.pop_front())
	if BJ.hand_value(player) > 21:
		return -10000
	BJ.dealer_play(dealer, shoe)
	return 10000 if BJ.hand_value(dealer) > 21 else 10000 * signi(BJ.hand_value(player) - BJ.hand_value(dealer))
