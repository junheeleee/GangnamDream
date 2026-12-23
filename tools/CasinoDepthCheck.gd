extends Node
## ORDER-840 G3 regression (full run only):
## - Jeongseon blackjack and baccarat bet units follow the stake ladder; the
##   high-stakes tier opens the VIP table (capped at 1,000만); outside a full
##   run both keep their fixed lists.
## - Blackjack's basic-strategy aid is off until Old Kwak's sheet is taken
##   (offered once after three Jeongseon visits, declining closes it), and it
##   never shows an expected-loss number; legacy sessions keep the old hint, practice has no hints.
## - The racetrack tip panel shows no trust percentage; it says how many tips
##   Minjun bought and how many came in first, counted once per race.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const LADDER := preload("res://systems/GambleStakeLadder.gd")
const BJT := preload("res://scenes/BlackjackTable.gd")
const BACT := preload("res://scenes/BaccaratTable.gd")
const CASINO := preload("res://scenes/JeongseonCasino.gd")
const HORSES := preload("res://systems/HorseWorld.gd")
const TRACK := preload("res://scenes/RaceTrack.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	AudioManager.sfx_enabled = false
	_check_first_track_window()
	_check_floor_memory()
	_check_table_navigation()
	_check_distributions()
	_check_opening_and_peak()
	await _check_limits()
	await _check_pending_tables()
	await _check_title_rounds()
	_check_ledger()
	await _check_blackjack()
	await _check_baccarat()
	await _check_tipster()
	await _check_table_reads()
	await _check_slot_result()
	GameState.flags.erase(FLOW.STATE_KEY)
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	if not _failures.is_empty():
		for failure in _failures:
			push_error("CASINO_DEPTH_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("CASINO_DEPTH_CHECK_OK title_rounds=4 ledger=1 blackjack=1 baccarat=1 tipster=1 slot_motion=2 roulette=3 showdown=96")
	get_tree().quit(0)


func _check_floor_memory() -> void:
	const Wallet := preload("res://systems/CasinoWallet.gd")
	const Card := preload("res://systems/CasinoInvitation.gd")
	_fresh(true, {}, 152, 40000000)
	var wallet := Wallet.new()
	wallet.set_limit(500000)
	for id in ["baccarat", "baccarat", "baccarat"]:
		wallet.settle(id, 10000, 9500)
	var book: Dictionary = GameState.flags[Wallet.FLOOR]
	_expect(book.baccarat.run == 3 and book.baccarat.visits == 1, "visit or streak counted wrong")
	wallet.settle("roulette", 10000, 350000)
	wallet.settle("baccarat", 10000, 0)
	_expect(book.roulette.big and book.baccarat.run == 0 and book.swing == 350000, "push or big win")
	wallet.settle("baccarat", 10000, -10000)
	wallet.settle("slot", 10000, -10000)
	wallet.settle("baccarat", 10000, -10000)
	_expect(book.baccarat.run == -1 and book.slot.run == -1, "streak crossed tables")
	for opening in ["blackjack", "baccarat", "blackjack"]:
		GameState.month += 1
		Card.stamp(opening, 10000)
		Card.stamp(Card.other(opening), 10000)
		Card.stamp(opening, -50000 if Card.record().get("played",0) == 0 else -10000)
		var r := Card.record()
		_expect(r.seals.size() == r.played - 1 if r.has("seals") else r.played == 1, "wrong net for VIP seal")
		Card.stamp(opening, 1000000)
		_expect(Card.record() == r and r.marks.size() == 3, "same month stamp")
	GameState.flags[Card.KEY] = {"first":"baccarat","marks":[1,1]}
	Card.stamp("baccarat", 800000)
	_expect(not Card.record().has("seals"), "retroactive cash on old scorecard")
	_fresh(true, {"daeun_romance_started":true}, 140, 8000000)
	wallet = Wallet.new()
	wallet.set_limit(2000000)
	wallet.settle("roulette", 1000000, -1000000)
	_expect(GameState.flags[Wallet.FLOOR].get("thought") == "daeun", "partner forgotten")
	_fresh(true, {"daeun_romance_started":true, "daeun_ended":true}, 140, 8000000)
	wallet = Wallet.new()
	wallet.set_limit(2000000)
	wallet.settle("roulette", 1000000, -1000000)
	_expect(not GameState.flags[Wallet.FLOOR].has("thought"), "absent partner remembered as current")


func _check_table_navigation() -> void:
	const READOUT := preload("res://scenes/ui/StatusReadout.gd")
	_expect(READOUT.won(15000, true).begins_with("+15,000"), "blackjack 3:2 exact winnings")
	_expect(READOUT.won(-12500, true).begins_with("-12,500"), "odd-amount losses")
	_expect(READOUT.won(0, true).begins_with("0"), "push must be neutral")
	for table in [BJT.new(), BACT.new()]:
		for amount in [10_000, 50_000, 100_000]:
			var chip: Control = table._floating_chip(amount, 34.0)
			_expect(chip.size == Vector2(34, 34), "chip texture must not enlarge the animation")
			chip.free()
		table.free()

	var wheel := preload("res://scenes/RouletteTable.gd").new()
	wheel._pad_number = 17
	wheel._pad_move_number(1, 0)
	_expect(wheel._pad_number == 20, "roulette right must follow the felt")
	wheel._pad_move_number(0, -1)
	_expect(wheel._pad_number == 21, "roulette up must stay in the same column")
	wheel._pad_outside_idx = 0
	wheel._pad_move_outside(0, 1)
	_expect(wheel.PAD_OUTSIDE_TYPES[wheel._pad_outside_idx] == 6, "outside row alignment")
	wheel.free()

	const CLUB := preload("res://scenes/HoldemClub.gd")
	const POKER := preload("res://systems/TexasHoldem.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 840
	var deck := POKER.new_deck()
	_expect(CLUB._winning_cards(deck.slice(5, 7), deck.slice(0, 5), []).is_empty(), "no highlight before showdown")
	for i in 96:
		POKER.shuffle(deck, rng)
		var board := deck.slice(0, 5)
		var hole := deck.slice(5, 7)
		var score := POKER.best_hand(hole + board)
		var marked := CLUB._winning_cards(hole, board, score)
		_expect(marked.size() == 5 and POKER.best_hand(marked) == score, "showdown score %d" % i)
		for card in marked:
			_expect(marked.count(card) == 1 and (card in hole or card in board), "invalid winning card %d" % i)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _visits(n: int) -> Dictionary:
	return {"branch_habit_state": {"visits": {"jeongseon_casino": n}}}


func _high_flags() -> Dictionary:
	var flags := _visits(5)
	flags["casino_club_introduced"] = true
	flags["gamble_high_room_accepted"] = true
	return flags


func _check_ledger() -> void:
	for raw in LADDER.ledger().get("tiers", []):
		var row: Dictionary = raw
		var stakes: Array = row.get("casino_stakes", [])
		_expect(not stakes.is_empty(), "tier %s has no casino stakes" % row.get("id"))
		var top := 0
		for v in stakes:
			top = maxi(top, int(v))
		_expect(top <= 10_000_000, "tier %s casino cap is over 1,000만" % row.get("id"))
	_expect(LADDER.casino_stakes({}, 1, 500_000.0) == BJT.STAKE_OPTIONS, "the entry casino stakes are not the old list")
	_expect(not LADDER.casino_vip({}, 1, 500_000.0), "VIP opens on day one")
	_expect(LADDER.casino_vip(_high_flags(), 110, 30_000_000.0), "VIP does not open at the high-stakes tier")
	_expect(not LADDER.casino_vip(_high_flags(), 110, 5_000_000.0), "VIP opens without the cash")


func _fresh(full: bool, flags: Dictionary, turn: int, cash: float) -> void:
	GameState.start_new_game()
	GameState.flags.erase(FLOW.STATE_KEY)
	for k in flags:
		GameState.flags[k] = flags[k]
	if full:
		GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.turn = turn
	GameState.add_settled_cash(cash - float(GameState.money))


# Passing the shop on a repeat life still permits a solo track visit.
# Entering it must record the actual counter choice before a return invitation.
func _check_first_track_window() -> void:
	const FILM := preload("res://systems/YearOneFilm.gd")
	_fresh(true, {}, 29, 500000)
	GameState.flags["full_story_month_cash_view"] = {"pending":{"closing_turn":28}}
	var reads := {"20":[{"event_id":"arc_daeun_01_meet"}]}
	GameState.flags[FLOW.STATE_KEY]["read_receipts"] = reads
	_expect(not FILM.first_track_outing(), "ordinary first meeting bypassed the return visit")
	reads["24"] = [{"event_id":FILM.DAEUN}]
	_expect(FILM.first_track_outing(), "first life lost the track")
	reads.erase("24")
	reads["20"] = [{"event_id":"arc_daeun_ng_meet"}]
	for week in [24, 28, 32, 36, 40, 44, 48]:
		GameState.turn = week + 1
		GameState.flags.full_story_month_cash_view.pending.closing_turn = week
		_expect(FILM.first_track_outing() == (week >= 28 and week <= 44), "repeat track window %d" % week)
	GameState.turn = 33
	GameState.flags.full_story_month_cash_view.pending.closing_turn = 32
	_expect(not FILM.read(FILM.DAEUN), "repeat visit forged a relationship scene")
	GameState.flags["racetrack_mentor_done"] = true
	_expect(not FILM.first_track_outing(), "declined invitation reopened")
	GameState.flags.erase("racetrack_mentor_done")
	reads["30"] = [{"event_id":"racetrack_mentor_meet"}]
	_expect(not FILM.first_track_outing(), "mentor receipt ignored")

	_fresh(true, {}, 20, 500000)
	var doorway: Dictionary = DataRegistry.find_event(FILM.DAEUN_RETURN)
	if doorway.get("choices", []).size() != 2:
		_expect(false, "missing repeat shop decision")
		return
	var counter: Dictionary = DataRegistry.find_event(FILM.DAEUN_FIRST)
	var original := str(counter.description)
	_expect(FILM.opening_page(FILM.DAEUN_FIRST, original) == original, "first visit lost its opening")
	var enter: Dictionary = doorway.choices[0]
	_expect(GameState.apply_choice(doorway, enter), "enter shop")
	_expect(FLOW._follow_up_id(enter) == "ep4_tuna", "shop skipped the current counter")
	_expect(not GameState.cast_has_met("daeun") and GameState.get_cast_affinity("daeun") == 0,
		"opening the door alone granted a relationship")
	var store: Dictionary = DataRegistry.find_event("ep4_tuna")
	if store.get("choices", []).is_empty():
		_expect(false, "missing counter offer")
		return
	var offer: Dictionary = store.choices[0]
	_expect(GameState.apply_choice(store, offer), "current counter introduction")
	_expect(GameState.cast_has_met("daeun") and GameState.get_cast_affinity("daeun") == 2
		and FLOW._follow_up_id(offer) == "ep4_clock", "counter reward or return visit lost")

	# A save already waiting at the original counter must finish that version.
	_fresh(true, {}, 20, 500000)
	_expect(GameState.apply_choice(doorway, enter), "enter pre-update shop")
	GameState.flags[FLOW.STATE_KEY]["chain"] = {"pending_event_ids":[FILM.DAEUN_FIRST]}
	_expect(FLOW._follow_up_id(enter) == FILM.DAEUN_FIRST, "queued counter was replaced")
	GameState.flags[FLOW.STATE_KEY].erase("chain")
	var inside: String = FILM.opening_page(FILM.DAEUN_FIRST, original)
	# The offer occupies the third paragraph. Its wording varies by locale.
	var paragraphs := original.split("\n\n")
	_expect(paragraphs.size() == 4 and inside == "\n\n".join(paragraphs.slice(1))
			and not paragraphs[2].is_empty(),
		"repeat introduction entered twice or skipped the offer")
	_expect(GameState.apply_choice(counter, counter.choices[0]), "counter introduction")
	_expect(GameState.cast_has_met("daeun") and GameState.get_cast_affinity("daeun") == 8,
		"counter reward was missing or doubled")
	GameState.flags[FLOW.STATE_KEY]["read_receipts"] = {"20": [
		{"turn":20, "event_id":FILM.DAEUN_RETURN, "choice_index":0},
		{"turn":20, "event_id":FILM.DAEUN_FIRST, "choice_index":0}]}
	GameState.turn = 35
	_expect(FILM.options(FILM.REENTRY).has(FILM.DAEUN), "no opportunity to return")
	FILM.pass_invitation(FILM.DAEUN)
	_expect(not FILM.options(FILM.REENTRY).values().has("daeun"), "declined shop reopened")

	# Older saves have a closed doorway receipt and already received affinity.
	_fresh(true, {"ng_committed_to_daeun":true, "arc_daeun_met":true, "arc_daeun_ng_seen":true}, 35, 500000)
	GameState.apply_cast_effect("daeun", {"stage":"warm", "affinity":10})
	var legacy := {"20":[{"turn":20, "event_id":FILM.DAEUN_RETURN, "choice_index":0}]}
	GameState.flags[FLOW.STATE_KEY]["read_receipts"] = legacy
	_expect(FLOW._follow_up_id(enter).is_empty(), "old closed chain gained a pending event")
	_expect(FILM.options(FILM.REENTRY).has(FILM.DAEUN_FIRST), "old shop visit stranded")
	_expect(GameState.apply_choice(counter, counter.choices[0]), "old counter introduction")
	_expect(GameState.cast_has_met("daeun") and GameState.get_cast_affinity("daeun") == 10,
		"old shop introduction double counted")
	legacy["35"] = [{"turn":35, "event_id":FILM.DAEUN_FIRST, "choice_index":0}]
	GameState.turn = 38
	_expect(not FILM.ready_for_daeun_invitation(), "old shop reunion rushed")
	GameState.turn = 39
	_expect(FILM.ready_for_daeun_invitation(), "old shop reunion lost")


func _check_slot_result() -> void:
	_fresh(true, {}, 60, 500_000.0)
	var slot := preload("res://scenes/SlotMachineGame.gd").new()
	add_child(slot)
	await get_tree().process_frame
	# Exercise the same outcome twice; keep the test preference in memory.
	SaveManager.get_setting("reduce_motion", false)
	var saved_settings: Dictionary = SaveManager._settings.duplicate()
	for reduced in [false, true]:
		SaveManager._settings["reduce_motion"] = reduced
		slot.show()
		var balance := float(GameState.money)
		var stake := int(slot._active_stake)
		var count := int(slot._rounds)
		slot._start_spin()
		slot._on_stake_select(stake * 2)
		slot._start_spin()
		slot._on_exit()
		_expect(slot.visible and slot._active_stake == stake and GameState.money == balance - stake,
			"A pending slot spin changed its stake, left early or charged twice.")
		slot._pending_result = {"reels": [0, 0, 0], "is_win": true, "multiplier": 200, "win_type": "777"}
		slot._process(slot.SPIN_DURATION + 0.01)
		slot._finish_spin()
		_expect(slot._rounds == count + 1 and GameState.money == balance + 199 * stake,
			"The 777 result did not settle the debited stake exactly once.")
		_expect(slot._win_flash.visible == (not reduced), "777 ignored the motion preference.")
		slot._on_exit()
		_expect(not slot.visible and not slot._win_flash.visible, "777 highlight survived leaving the table.")
	SaveManager._settings = saved_settings
	slot.queue_free()
	await get_tree().process_frame


func _check_blackjack() -> void:
	# Two visits: no lesson yet, no aid.
	_fresh(true, _visits(2), 60, 5_000_000.0)
	var t: Control = BJT.new()
	add_child(t)
	await get_tree().process_frame
	t.open()
	await get_tree().process_frame
	_expect(not bool(t.get("_lesson_open")), "Old Kwak offers the sheet before three visits")
	_expect(not bool(t.call("_strategy_aid_on")), "the full-run aid is on before the sheet")
	t.call("_on_exit")
	# Three visits: the lesson; declining closes it for good.
	GameState.flags["branch_habit_state"] = _visits(3)["branch_habit_state"]
	t.open()
	await get_tree().process_frame
	_expect(bool(t.get("_lesson_open")), "Old Kwak does not offer the sheet after three visits")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	t.call("_unhandled_input", cancel)
	_expect(not bool(t.get("_lesson_open")) and bool(GameState.flags.get(BJT.STRATEGY_DECLINED_FLAG, false)),
		"Escape does not hand the sheet back")
	_expect(not bool(t.call("_strategy_aid_on")), "declining turns the aid on")
	t.call("_on_exit")
	t.open()
	await get_tree().process_frame
	_expect(not bool(t.get("_lesson_open")), "the sheet is offered again after declining")
	t.call("_on_exit")
	# Learning turns the aid on.
	GameState.flags.erase(BJT.STRATEGY_DECLINED_FLAG)
	t.open()
	await get_tree().process_frame
	t.call("_resolve_lesson", true)
	_expect(bool(t.call("_strategy_aid_on")), "taking the sheet does not turn the aid on")
	t.call("_on_exit")
	t.queue_free()
	# The hint text has no expected-loss number in a full run.
	var source := FileAccess.get_file_as_string("res://scenes/BlackjackTable.gd")
	var full_hint := source.find("\"곽 영감의 표: [color=%s][b]%s[/b][/color]\"")
	_expect(full_hint >= 0, "the full-run hint line is missing")
	# VIP stakes.
	_fresh(true, _high_flags(), 110, 30_000_000.0)
	var vip: Control = BJT.new()
	add_child(vip)
	await get_tree().process_frame
	vip.open()
	await get_tree().process_frame
	_expect((vip.get("_session_stakes") as Array).has(10_000_000) and bool(vip.get("_vip")), "the VIP blackjack table does not open")
	_expect(bool(GameState.flags.get(LADDER.HIGH_STAKES_SEEN_FLAG, false)), "a VIP visit is not recorded")
	vip.call("_on_exit")
	vip.queue_free()
	# Outside a full run: fixed stakes, old hint on, no lesson.
	_fresh(false, _visits(9), 110, 30_000_000.0)
	var legacy: Control = BJT.new()
	add_child(legacy)
	await get_tree().process_frame
	legacy.open()
	await get_tree().process_frame
	_expect((legacy.get("_session_stakes") as Array) == BJT.STAKE_OPTIONS and not bool(legacy.get("_lesson_open")),
		"outside a full run blackjack changed")
	_expect(bool(legacy.call("_strategy_aid_on")), "outside a full run the hint is gone")
	legacy.call("_on_exit")
	legacy.queue_free()
	await get_tree().process_frame


func _check_baccarat() -> void:
	_fresh(true, _high_flags(), 110, 30_000_000.0)
	var b: Control = BACT.new()
	add_child(b)
	await get_tree().process_frame
	b.open()
	await get_tree().process_frame
	_expect((b.get("_session_stakes") as Array).has(10_000_000) and bool(b.get("_vip")), "the VIP baccarat table does not open")
	b.queue_free()
	_fresh(false, _high_flags(), 110, 30_000_000.0)
	var legacy: Control = BACT.new()
	add_child(legacy)
	await get_tree().process_frame
	legacy.open()
	await get_tree().process_frame
	_expect((legacy.get("_session_stakes") as Array) == BACT.STAKE_OPTIONS and not bool(legacy.get("_vip")),
		"outside a full run baccarat changed")
	legacy.queue_free()
	await get_tree().process_frame


func _check_tipster() -> void:
	_fresh(true, {}, 60, 5_000_000.0)
	var before := MetaProgression.title_rounds("racetrack")
	var visits := int(MetaProgression.data.get("mg_plays_racetrack", 0))
	var track: Control = TRACK.new()
	add_child(track)
	await get_tree().process_frame
	_expect(str(track.call("_tip_record_line")).length() > 0, "no record line before any tip")
	track._rng.seed = 840
	track.open()
	track.skip_countdown_for_smoke = true
	var cash := float(GameState.money)
	track._consult_dealer()
	track._consult_dealer()
	track._on_exit()
	_expect(GameState.money == cash - 3000 and not GameState.flags.has(TRACK.TIP_RECORD_FLAG),
		"leaving after buying a tip charges once and records no finish")
	track.open()
	track._rng.seed = 840
	_expect(not track._world.has("last_finished_ticket"), "an abandoned card must not invent a ticket")
	var asked := 0
	var right := 0
	for attempt in 24:
		track._new_race()
		var paid := attempt > 0
		if paid:
			track._consult_dealer()
		var pick: int = int(track._tip.target) if paid else 0
		var picked: Dictionary = track._race.horses[pick]
		track._toggle_pick(pick)
		cash = GameState.money
		var stake := float(track._session_stakes[0])
		track._place_bet(stake)
		track._place_bet(stake)
		track._on_exit()
		_expect(track.visible and track._leave_button.disabled and GameState.money == cash - stake, "race left before settlement")
		var winner: Dictionary = track._finish[0]
		track._finish_race()
		track._finish_race()
		if paid:
			asked += 1
			if int(picked.rid) == int(winner.rid):
				right += 1
		var ticket: Dictionary = track._world.get("last_finished_ticket", {})
		var ranked: Dictionary = track._finish[int(ticket.rank) - 1]
		_expect(int(ticket.rid) == int(picked.rid) and int(ranked.rid) == int(picked.rid)
			and int(ticket.distance) == int(track._race.distance)
			and str(ticket.form) == ("" if picked.history.is_empty() else str(picked.recent)),
			"the ticket must recall the chosen horse, observed form and actual finish")
		var record: Dictionary = GameState.flags.get(TRACK.TIP_RECORD_FLAG, {})
		_expect(int(record.get("asked", 0)) == asked and int(record.get("right", 0)) == right,
			"wrong tip ledger after finishing the race: %s" % record)
		_expect(GameState.money == cash - stake + GameState.settle_cash(float(track._payout_amt)) and track._completed_races == attempt + 1,
			"one race must charge and pay exactly once")
		if right > 0 and asked > right: break
	_expect(right > 0 and asked > right, "the test must see an actual hit and miss")
	track._on_exit()
	track._on_exit()
	_expect(MetaProgression.title_rounds("racetrack") == before + track._completed_races
			and int(MetaProgression.data.mg_plays_racetrack) == visits + 1,
			"race titles count finished races, mastery only one paid visit")
	track.open()
	var persisted: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[TRACK.TIP_RECORD_FLAG]))
	GameState.flags[TRACK.TIP_RECORD_FLAG] = persisted
	_expect(track._tip_record_line().contains(str(asked)) and track._tip_record_line().contains(str(right)),
		"the next visit did not read the saved tips")
	var source := FileAccess.get_file_as_string("res://scenes/RaceTrack.gd")
	var full_line := source.find("\"[color=#6cc5ff]\\\"%s\\\"[/color]   느낌 %s%s\"")
	_expect(full_line >= 0, "the full-run tip line is missing or shows a number")
	track.queue_free()
	_fresh(false, {}, 60, 5_000_000.0)
	var legacy: Control = TRACK.new()
	add_child(legacy)
	await get_tree().process_frame
	legacy.set("_tip_seen", true)
	legacy.set("_race", {"horses": [{"rid": 41}]})
	legacy.set("_tip", {"target": 0})
	legacy.set("_finish", [{"rid": 41}])
	legacy.call("_record_tip_outcome")
	_expect(not GameState.flags.has(TRACK.TIP_RECORD_FLAG), "outside a full run the record is kept")
	legacy.queue_free()
	await get_tree().process_frame

func _check_table_reads() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 840
	var world := {}
	HORSES.ensure(world, rng)
	var race := HORSES.make_card(world, rng, 80.0)
	for live in [-1, 0, 2]:
		race["live"] = live
		var target: int = live if live >= 0 else HORSES._most_underpriced(race.horses)
		for i in 10:
			var tip := HORSES.gen_tip(race, rng, 80.0, true)
			_expect(tip.is_true and tip.target == target and str(tip.claim).contains(str(tip.name)), "trusted source selected a different horse")

	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		_fresh(true, {}, 100, 1_000_000.0)
		GameState.flags[TRACK.TIP_RECORD_FLAG] = {"asked": 3, "right": 1}
		var track: Control = TRACK.new()
		add_child(track)
		var row := VBoxContainer.new()
		track.add_child(row)
		track.call("_build_dealer_row", row)
		var history := row.find_children("*", "Label", true, false)
		_expect(history.size() == 1 and history[0].text == track.call("_tip_record_line"), lang + " tip history unavailable before payment")
		_expect(GameState.money == 1_000_000.0, lang + " history charged the player")
		track.queue_free()

		var lobby: Control = CASINO.new()
		add_child(lobby)
		lobby.open()
		var card_texts: PackedStringArray = []
		for label in lobby.find_children("*", "Label", true, false):
			card_texts.append(label.text)
		_expect("\n".join(card_texts).contains("3:2") and not "\n".join(card_texts).contains("0.5%"), lang + " lobby advertises unearned blackjack aid")
		lobby.call("_close")
		lobby.queue_free()

		var table: Control = BJT.new()
		add_child(table)
		table.open()
		GameState.flags[BJT.STRATEGY_LEARNED_FLAG] = true
		table.set("_phase", BJT.Phase.PLAYER_TURN)
		table.set("_stake", 10_000)
		table.set("_dealer", [5, 9])
		GameState.money = 0.0
		_check_sheet(table, [4, 5], LocaleManager.ui("히트", "Hit"), lang)
		_check_sheet(table, [0, 6], LocaleManager.ui("스탠드", "Stand"), lang)
		_check_sheet(table, [7, 7], LocaleManager.ui("스탠드", "Stand"), lang)
		GameState.money = 10_000.0
		_check_sheet(table, [7, 7], LocaleManager.ui("스플릿", "Split"), lang)
		table.set("_player", [0, 13])
		table.set("_dealer", [9, 6])
		table.set("_shoe", [9, 10, 2, 3])
		table.call("_do_split")
		_expect(table.get("_player").size() == 2 and table.get("_split").size() == 2 and table.get("_phase") == BJT.Phase.RESULT, lang + " split aces must get one card each and both stand")
		_expect(GameState.money == 40_000.0 and table.get("_shoe").size() == 2, lang + " split ace 21 must pay two ordinary wins")
		table.queue_free()
		await get_tree().process_frame
	print("CASINO_TABLE_READS locales=5 sheet_cases=20 trusted_picks=30 prebuy=5 split_aces=5")


func _check_sheet(table: Control, hand: Array, expected: String, lang: String) -> void:
	table.set("_player", hand)
	table.call("_render")
	var line := LocaleManager.ui("곽 영감의 표: [color=%s][b]%s[/b][/color]", "Old Kwak's sheet: [color=%s][b]%s[/b][/color]") % ["#", expected]
	var found := false
	var content: Control = table.get("_content_root")
	for label in content.get_child(-1).find_children("*", "RichTextLabel", true, false):
		if not label.is_queued_for_deletion() and label.text.contains("[b]" + expected + "[/b]") and label.text.begins_with(line.get_slice("[color=", 0)):
			found = true
	_expect(found, lang + " sheet advised an unavailable action for " + str(hand))

func _check_distributions() -> void:
	const WHEEL := preload("res://scenes/BigWheelGame.gd")
	const SIX := preload("res://systems/BigWheel.gd")
	const DICE := preload("res://systems/DaiSai.gd")
	const SLOTS := preload("res://systems/SlotMachine.gd")
	const BAC := preload("res://systems/Baccarat.gd")
	var wheel := WHEEL.new()
	_expect(SIX.total_slots() == 54 and SIX.SEGMENT_SLOTS == [24, 15, 7, 4, 2, 1, 1], "wheel frequencies")
	for i in SIX.SEGMENT_SLOTS.size():
		_expect(WHEEL.BIG_WHEEL_SLOT_LAYOUT.count(i) == SIX.SEGMENT_SLOTS[i] and SIX.house_edge(i) > 0, "wheel segment %d" % i)
		var angle := wheel._compute_target(i)
		var slot := floori(fposmod(-PI / 2.0 - angle, TAU) * 54.0 / TAU)
		_expect(WHEEL.BIG_WHEEL_SLOT_LAYOUT[slot] == i, "pointer lands on the wrong segment")
	wheel.free()
	var roulette := preload("res://systems/Roulette.gd").new()
	for ticket in 46:
		var bet := maxi(0, ticket - 36)
		var hits := 0
		for n in 37:
			if roulette.check_win(bet, ticket, n):
				hits += 1
				_expect(n != 0 or ticket == 0, "zero paid on an outside bet")
		_expect(hits * (1.0 + roulette.payout_multiplier(bet)) == 36, "roulette ticket %d" % ticket)
	var counts := [0, 0, 0, 0, 0, 0, 0, 0]
	var sums := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	for id in 216:
		var dice := [1 + id % 6, 1 + floori(id / 6.0) % 6, 1 + floori(id / 36.0)]
		for bet in 8:
			counts[bet] += int(DICE.payout_multiplier(bet, 1, dice))
		for i in 14:
			sums[i] += int(DICE.payout_multiplier(DICE.BET_TOTAL, i + 4, dice) > 0)
	_expect(counts == [105, 105, 105, 105, 108, 128, 144, 150], "triple exceptions / face payouts")
	_expect(sums == [3, 6, 10, 15, 21, 25, 27, 27, 25, 21, 15, 10, 6, 3], "dice totals")
	var machine := SLOTS.new()
	var paid := 0.0
	for a in SLOTS._REEL_STRIP:
		for b in SLOTS._REEL_STRIP:
			for c in SLOTS._REEL_STRIP:
				paid += float(machine.evaluate([a, b, c]).multiplier)
	_expect(SLOTS._REEL_STRIP.size() == 36 and paid == 42180, "slot return differs from the lobby")
	# Encode each initial total with a 10 and one other card. Expected banker
	# draws are indexed by the player's third card, independently of the shoe.
	var draw_limits := [3, 3, 4, 4, 5, 5, 6, 6, 2, 3]
	for pv in 10:
		for bv in 10:
			for third in 10:
				var result := BAC.play([9, 9, (pv + 9) % 10, (bv + 9) % 10, (third + 9) % 10, 9])
				var natural := maxi(pv, bv) >= 8
				var draw_player := not natural and pv < 6
				var draw_bank := not natural and bv <= (int(draw_limits[third]) if draw_player else 5)
				_expect(result.player.size() == 2 + int(draw_player) and result.banker.size() == 2 + int(draw_bank),
					"baccarat draw %d/%d/%d" % [pv, bv, third])
	print("CASINO_RULE_WITNESS roulette=1702 wheel=54 sicbo=216 baccarat=1000 slots=46656 paid=", paid)

# Legacy profiles only know visits. Preserve them, then count actual rounds
# without increasing mastery, including when settlement or exit is repeated.
func _check_title_rounds() -> void:
	var original := MetaProgression.data.duplicate(true)
	for game in ["blackjack", "baccarat", "holdem", "racetrack"]:
		var key := "mg_plays_" + str(game)
		var title := str(game) + "_master_title"
		MetaProgression.data.erase("title_rounds_" + str(game))
		MetaProgression.data[key] = 12
		MetaProgression.record_minigame_play(game, 0)
		_expect(MetaProgression.title_rounds(game) == 12, game + " empty visit")
		if game in ["blackjack", "baccarat"]:
			_fresh(true, {}, 60, 1000000)
			var table = (preload("res://scenes/BlackjackTable.gd") if game == "blackjack" else BACT).new()
			add_child(table)
			await get_tree().process_frame
			table.open()
			for n in range(2):
				if game == "blackjack":
					if n: table._pad_next_hand()
					table._shoe = [9, 9, 8, 6] + table._shoe
					table._set_stake_and_deal(10000)
					table._stand()
					table._resolve_hand()
				else:
					if n: table._next_round()
					table._shoe = [1, 3, 1, 4] + table._shoe
					table._set_stake(10000)
					table._add_bet("B")
					table._deal()
					table._finish_result()
					table._finish_result()
			table._on_exit()
			table._on_exit()
			table.queue_free()
			await get_tree().process_frame
		else:
			MetaProgression.record_minigame_play(game, 2)
		_expect(MetaProgression.title_rounds(game) == 14 and not MetaProgression._check_title_condition(title)
				and int(MetaProgression.data[key]) == 13, game + " round 14 or mastery")
		MetaProgression.record_minigame_play(game, 1)
		_expect(MetaProgression.title_rounds(game) == 15 and MetaProgression._check_title_condition(title)
				and int(MetaProgression.data[key]) == 14, game + " round 15 or mastery")
	MetaProgression.data = original
	MetaProgression.save_meta()


func _check_pending_tables() -> void:
	for path in ["BigWheelGame", "RouletteTable", "DaiSaiTable", "BlackjackTable", "BaccaratTable"]:
		_fresh(true, {}, 60, 1000000)
		var table = load("res://scenes/" + path + ".gd").new()
		add_child(table)
		await get_tree().process_frame
		table.open()
		var mastery := {"RouletteTable": "roulette", "BigWheelGame": "bigwheel", "DaiSaiTable": "daisai"}
		var key := "mg_plays_" + str(mastery.get(path, ""))
		var plays := int(MetaProgression.data.get(key, 0))
		var expected := 0
		match path:
			"BigWheelGame":
				table._select_segment(6)
				table._do_spin()
				table._result_seg = 6
				expected = table._stake * 45
			"RouletteTable":
				table._bet_type = 0
				table._chosen_number = 0
				table._do_bet()
				table._do_spin()
				table._result_number = 0
				expected = table._stake * 35
			"DaiSaiTable":
				table._do_roll()
				table._dice = [6, 6, 6]
				expected = -table._stake
			"BlackjackTable":
				table._shoe = [9, 9, 8, 6] + table._shoe
				table._set_stake_and_deal(10000)
				table._set_stake_and_deal(100000)
				expected = 10000
			"BaccaratTable":
				table._shoe = [1, 3, 1, 4] + table._shoe
				table._set_stake(10000)
				table._add_bet("B")
				table._deal()
				table._clear_bets()
				expected = 9500
		table._on_exit()
		_expect(table.visible and GameState.money < 1000000, path + " left with an unsettled wager")
		match path:
			"BigWheelGame", "RouletteTable":
				table._finish_spin()
				table._finish_spin()
			"DaiSaiTable":
				table._finish_roll()
				table._finish_roll()
			"BlackjackTable":
				table._stand()
				table._resolve_hand()
			"BaccaratTable":
				table._finish_result()
				table._finish_result()
				table._next_round()
				table._set_stake(1010000)
				table._add_bet("B")
				_expect(table._total_bet() == 0, "unpaid commission was available to bet")
		table._on_exit()
		if mastery.has(path):
			_expect(int(MetaProgression.data.get(key, 0)) == plays + 1, path + " exit double-counted mastery")
		_expect(not table.visible and GameState.money == 1000000 + expected and table.get_session_summary().net == expected,
			path + " wager was changed, lost or credited twice")
		table.queue_free()
		await get_tree().process_frame


# Two 10k blackjack openings with a double on the second hand must not
# look like chasing. A later 20k opening does count, even on a win.
func _check_opening_and_peak() -> void:
	const Wallet := preload("res://systems/CasinoWallet.gd")
	_fresh(true, {}, 149, 5000000)
	var wallet := Wallet.new()
	wallet.set_limit(200000)
	for n in 3:
		var chip := 10000 if n < 2 else 20000
		_expect(wallet.authorize(null, chip, Callable()), "ordinary opening refused")
		wallet.add_money(-chip)
		if n == 1:
			_expect(wallet.authorize(null, chip, Callable()), "ordinary double refused")
			wallet.add_money(-chip)
		if n == 2:
			wallet.add_money(40000)
		var total := chip * 2 if n == 1 else chip
		wallet.settle("blackjack", total, chip if n == 2 else -total)
		_expect(wallet.row.chases == int(n == 2), "bet escalation included split/double")
	_expect(wallet.row.net == -10000 and GameState.addiction_tendency == 4, "wrong exposure or chase delta")

	# Commission from previous hands is still in cash until the player leaves.
	# Cross the goal by exactly one settled chip, then fall below it in the
	# same session. Neither gross cash nor the next hand should rewrite it.
	_fresh(true, {}, 149, 5000000)
	var goal := int(GameState.GANGNAM_TARGET)
	GameState.add_settled_cash(goal - 19000 - GameState.get_total_asset_value())
	wallet = Wallet.new()
	wallet.set_limit(200000)
	for i in 3:
		_expect(wallet.authorize(null, 10000, Callable(), i * 500), "baccarat refused")
		wallet.add_money(-10000)
		if i < 2:
			wallet.add_money(20000)
		wallet.settle("baccarat", 10000, 9500 if i < 2 else -10000)
		_expect(GameState.peak_asset == (goal - 9500 if i == 0 else goal), "fees in peak or lost intra-visit goal")
	wallet.add_money(-1000)
	_expect(GameState.get_total_asset_value() == goal - 10000 and not GameState.is_game_over, "goal changed actual settlement or ended the game mid-session")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	_expect(restored.peak_asset == goal, "transient peak did not serialize")


func _check_limits() -> void:
	const Risk := preload("res://systems/CasinoRisk.gd")
	const Wallet := preload("res://systems/CasinoWallet.gd")
	const Venues := preload("res://scenes/ui/FreeActivities.gd")
	const Arc := preload("res://systems/AddictionArc.gd")
	const Ledger := preload("res://systems/GambleSettlement.gd")
	_fresh(true, {"arc_sangchul_casino_seen":true, "declined_casino_week":76}, 79, 5000000)
	_expect(not Venues.solo_trip(), "a declined invitation was immediately repeated")
	GameState.turn = 81
	_expect(Venues.solo_trip() and Venues.venue_available("casino"), "independent return never opened")
	var row := Risk.fresh(81, 5000000, 100000, 5000000)
	for j in 10:
		var gain := 10000 if j % 2 else -10000
		_expect(Risk.settle(row, 10000, gain, j == 0, false, false, false) == 0, "small stakes")
	_expect(Risk.settle(row, 10000, 0, false, false, false, false) == 0, "push penalty")
	var before: int = row.charged
	Risk.settle(row, 10000, -10000, false, false, false, false)
	Risk.settle(row, 50000, -50000, false, true, true, true)
	_expect(row.charged > before and row.chases == 1 and row.over == 1 and row.credit and row.bills, "harm not recorded")
	var richer := Risk.fresh(1, 5000000, 100000, 3000000000)
	var poorer := Risk.fresh(1, 5000000, 100000, 5000000)
	_expect(Risk.settle(poorer, 100000, -100000, true, false, false, false) > Risk.settle(richer, 100000, -100000, true, false, false, false), "net worth ignored")
	for venue in ["casino", "race", "holdem"]:
		var flags := {"in_recovery_started":true, "recovery_proven":true, "recovery_holding":true, "relapse_tested":true}
		_expect(Ledger.close_free_visit(flags, 81, venue, 1, 0, 0) and Risk.recovering(flags), "browsing interrupted recovery")
		_expect(Ledger.close_free_visit(flags, 81, venue, 2, 1, 0) and flags.get("relapsed", false), "a push is still a real bet")
		_expect(Arc.take_scene(flags, 86, 60, func(_id): return true).is_empty(), "a month clean after betting")
	var table = BJT.new()
	add_child(table)
	table.wallet.set_limit(10000)
	table.open()
	table._shoe = [9, 9, 12, 11] + table._shoe
	table._set_stake_and_deal(10000)
	table._double_down()
	_expect(table.wallet.pending and GameState.money == 4990000, "double charged before consent")
	table.get_node("CasinoSheet").controls[0].pressed.emit()
	_expect(not table.wallet.pending and table._can_double_down(table._split_hand()), "declining the limit prompt locked the next decision")
	table._stand()
	_expect(GameState.money == 5000000 and GameState.addiction_tendency == 0, "push or held double changed balance")
	table.queue_free()
	await get_tree().process_frame
	# Under the isolated bootstrap exercise the real on-disk ledger across two
	# opens. A developer running the component scene manually keeps their file.
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		return
	var flags := _high_flags()
	flags[BJT.STRATEGY_LEARNED_FLAG] = true
	_fresh(true, flags, 110, 30000000)
	var snapshot: Dictionary = GameState.serialize().duplicate(true)
	var meta := MetaProgression.data.duplicate(true)
	var wallet := Wallet.new()
	wallet.begin(true)
	wallet.book.reset()
	wallet.chips = wallet.book.current.balance
	_expect(wallet.money == 10000000 and not wallet.book.reached_goal(), "practice starting bank")
	for script in [BJT, BACT]:
		var trial = script.new()
		trial.wallet = wallet
		trial._apply_casino_ladder()
		_expect(not trial._vip and trial._session_stakes.max() == 500000, "practice opened VIP")
		if script == BJT:
			_expect(not trial._strategy_aid_on() and not trial._lesson_due(), "practice inherited Old Kwak's hints")
		trial.free()
	_expect(wallet.amount(-12500, true) == "-12,500 P" and wallet.amount(9500, true) == "+9,500 P", "practice money units")
	_expect(not wallet.authorize(null, 1000000, Callable()), "first bet exceeded the practice limit")
	var attempts: int = wallet.book.life.attempts
	wallet.book.reset()
	_expect(wallet.book.life.attempts == attempts, "an empty reset counted as an attempt")
	var baccarat := BACT.new()
	baccarat.wallet = wallet
	add_child(baccarat)
	baccarat.open()
	baccarat._set_stake(500000)
	baccarat._add_bet("P")
	baccarat._set_stake(10000)
	baccarat._add_bet("BP")
	_expect(baccarat._total_bet() == 500000 and wallet.money == 10000000, "stacked bets exceeded the round limit")
	baccarat.queue_free()
	await get_tree().process_frame
	var count: int = wallet.book.life.rounds
	var marker := SaveManager._wager_path()
	_expect(wallet.authorize(null, 10000, Callable()) and wallet.authorize(null, 10000, Callable()),
		"practice opening or double refused")
	wallet.add_money(-20000)
	var interrupted := Wallet.Book.new()
	_expect(interrupted.current.balance == 9980000 and interrupted.life.rounds == count
		and not FileAccess.file_exists(marker), "practice restart refunded live stakes or touched a story run")
	wallet = Wallet.new()
	wallet.begin(true)
	wallet.book.reset()
	wallet.chips = wallet.book.current.balance
	_expect(wallet.authorize(null, 10000, Callable()), "practice refused a new hand after reset")
	wallet.add_money(-10000)
	wallet.add_money(20000)
	wallet.settle("baccarat", 10000, 9500)
	wallet.add_money(-500)
	wallet.record_minigame_play("baccarat")
	wallet.add_log("practice", "money")
	var reopened := Wallet.new()
	reopened.begin(true)
	_expect(reopened.money == 10009500 and reopened.book.current.peak == 10009500, "trial fee or balance on reload")
	const Keepsakes := preload("res://systems/EveningKeepsakes.gd")
	const Fashion := Keepsakes.F
	var collection := Keepsakes.collection()
	var was_gold := Keepsakes.available(Fashion.GOLD)
	var prior_pin := Keepsakes.lapel()
	# Exercise the exact boundary after fees, then drop below it again.
	if not reopened.book.has_silver_pin():
		reopened.book.record("roulette", 89990499)
		_expect(not Keepsakes.available(Fashion.SILVER), "99,999,999 P gave a silver pin")
		reopened.chips = reopened.book.current.balance
		count += 1
	for net in [100000000 - reopened.chips, -1000000]:
		reopened.add_money(net)
		reopened.settle("roulette", 1000000, net)
	var goal := Wallet.Book.new()
	_expect(goal.reached_goal() and goal.current.balance == 99000000, "goal lost after a later loss")
	goal.reset()
	var reset := Wallet.Book.new()
	_expect(not reset.reached_goal() and reset.current.balance == 10000000 and reset.current.rounds == 0 and reset.current.games.is_empty(), "trial reset")
	_expect(reset.life.peak >= 100000000 and reset.life.rounds == count + 3, "lost lifetime record")
	_expect(reset.life.attempts == attempts + 1, "reopening or restarting counted a second attempt")
	_expect(Keepsakes.available(Fashion.SILVER) and Keepsakes.available(Fashion.GOLD) == was_gold, "silver reset or gold leaked")
	_expect(Keepsakes.lapel() == prior_pin and Keepsakes.collection() == collection, "bonus pin auto-equipped or counted")
	_expect(snapshot == GameState.serialize() and meta == MetaProgression.data, "trial touched story or meta")
	var original := Keepsakes.state().duplicate(true)
	var records := {"roulette": 99999999, "slot": 80000000, "race": 100000000, "trading": 100000000}
	var sample := {Keepsakes.P.STORE: records}
	_expect(Keepsakes._store(sample), "could not stage existing records")
	_expect(not Keepsakes.available(Fashion.GOLD), "combined unrelated table or investment records")
	_expect(not Keepsakes.dress("auto","none",Fashion.GOLD), "equipped an unearned pin")
	records.roulette = 100000000
	_expect(Keepsakes.available(Fashion.GOLD), "ignored an existing 100M net table record")
	_expect(Keepsakes._store({}), "could not stage a new wardrobe")
	var before_pins := Keepsakes.collection()
	_expect(not Keepsakes.keep_gold_pin("slot", 0, 100000000) and not Keepsakes.keep_gold_pin("holdem",1,100000000), "unplayed or foreign table awarded gold")
	_expect(not Keepsakes.keep_gold_pin("roulette", 1, 99999999), "gold awarded below threshold")
	_expect(Keepsakes.keep_gold_pin("roulette", 1, 100000000) and not Keepsakes.keep_gold_pin("roulette", 2, 110000000), "gold missing or awarded twice")
	for id in [Fashion.SILVER, Fashion.GOLD, "noPin"]:
		_expect(Keepsakes.dress("auto","none",id) and Keepsakes.lapel()==id, "pin selection failed: "+id)
	_expect(Keepsakes.collection() == before_pins and not Keepsakes.available("pin_job_01"), "pins entered job progression")
	_expect(Keepsakes._store(original), "failed to restore wardrobe")
	print("CASINO_LIMIT_CHECK_OK cash=1 recovery=3 consent=1 reset=1")
