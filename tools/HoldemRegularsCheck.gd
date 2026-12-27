extends Node
## ORDER-840 G2 regression: four fixed hold'em regulars in the full run.
## Two sit per visit (fixed by the week, never someone who left), each with a
## style and two tells; a tell's behaviour shows mostly when it is true and
## sometimes when it is not; one tell's meaning reaches the notebook every two
## counted visits; Boss Yoon asks for a loan on the stairs and stops coming;
## Ms. Han quits; the state survives a save round trip; the loan stays out of
## the session net; outside a full run the club keeps its two old strangers
## and ai_decide keeps its old odds.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const REG := preload("res://systems/HoldemRegulars.gd")
const TH := preload("res://systems/TexasHoldem.gd")
const CLUB := preload("res://scenes/HoldemClub.gd")

var _failures: Array[String] = []


# Optional paired test. The club still deals, bets, evaluates and pays out.
# Omit rendering and waits. Reset the stack and seat memory for each deal.
class TrialClub extends "res://scenes/HoldemClub.gd":
	func _render_table() -> void: pass
	func _show_showdown_buttons() -> void: pass
	func _play_card_sound_sequence(_count: int, _gap := 0.08) -> void: pass
	func _play_card_flip_sequence(_count: int, _gap := 0.08) -> void: pass
	func _show_table_banner(_text: String, _color: Color, _duration := 0.55) -> void: pass
	func _screen_flash(_color: Color, _alpha := 0.16, _duration := 0.3) -> void: pass
	func _spawn_chip_burst(_color: Color, _center_ratio := Vector2(0.5, 0.5), _count := 5) -> void: pass
	func _finish_action_after(_seconds: float) -> bool:
		_action_busy = false
		return true
	func _show_player_actions() -> void: pass
	func _record_hand_risk(_net: int) -> void: pass

	func play_once(style: String, sample: int, level: int) -> Array:
		const Policies := preload("res://tools/MonthlyMarketRun.gd")
		_rng.seed = sample + 497002
		_tell_rng.seed = sample + 79300
		_seated = REGULARS.seat({}, 59 + sample)
		_apply_seated()
		_blind_scale = level
		_buy_in = {1:100000, 10:2000000, 100:50000000}[level]
		_player_stack = _buy_in
		_hands_played = sample % 3
		for o in _opp:
			o.stack = _buy_in
		_deal_next_hand()
		var cues := 0
		var steps := 0
		while _is_player_action_waiting() and steps < 80:
			var observation := ""
			for seat in 2:
				var o: Dictionary = _opp[seat]
				if o.folded or str(o.tell).is_empty():
					continue
				# Assume the notebook for this pair is complete. Never read hole
				# cards, decision strength, or the truth behind a false signal.
				var rid := str(_seated[seat])
				for k in 2:
					if o.tell == REGULARS.tell_seen(rid, k):
						observation = REGULARS.regular(rid).tells[k].kind
				if not observation.is_empty():
					break
			cues += int(not observation.is_empty())
			var moves := _player_pad_actions()
			var pick := Policies.club_decision(style, moves, _hole, _community, _pot,
				observation if style in ["reader","adaptive"] else "", false, hash([sample,steps]))
			var cmd: Dictionary = moves[pick]
			_player_action(cmd.id, cmd.amount)
			steps += 1
		return [_showdown_net, cues, _phase == Phase.SHOWDOWN, _player_stack + _opp[0].stack + _opp[1].stack == 3 * _buy_in]


func _paired(count: int) -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile":FLOW.PROFILE_FULL}
	AudioManager.sfx_enabled = false
	var table := TrialClub.new()
	add_child(table)
	table._action_panel = HBoxContainer.new()
	table.add_child(table._action_panel)
	table.visible = true
	table._reduced = true
	for scale in [1,10,100]:
		var sums := {}
		var hits := 0
		var beats := 0
		var worse := 0
		for sample in count:
			var base := 0
			for style in ["cards","reader","adaptive","jam","bully","tight","loose","random"]:
				GameState.flags.erase(REG.STATE_FLAG)
				var result := table.play_once(style, sample, scale)
				if not result[2] or not result[3]:
					_expect(false, "Unfinished or nonconserving pot " + str([style, sample, result]))
					table.queue_free()
					return
				sums[style] = int(sums.get(style,0)) + result[0]
				if style == "cards":
					base = result[0]
				if style == "reader":
					hits += result[1]
					beats += int(result[0] > base)
					worse += int(result[0] < base)
			if sample % 48 == 0:
				await get_tree().process_frame
		print("CLUB_PAIRS ", count, " scale=", scale, " totals=", sums, " cues=", hits, " better=", beats, " worse=", worse)
	table.queue_free()


func _ready() -> void:
	await get_tree().process_frame
	var test_hands := int(OS.get_environment("HOLD_EM_PAIRED"))
	if test_hands > 0:
		await _paired(test_hands)
		for message in _failures:
			push_error(message)
		await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
		get_tree().quit(int(not _failures.is_empty()))
		return
	_check_ledger()
	_check_pots()
	_check_seating()
	_check_ai_decide()
	_check_tells()
	_check_counterplay()
	_check_notebook_and_stories()
	await _check_club()
	await _check_full_notebook()
	await _check_all_in_cancel()
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	GameState.flags.erase(FLOW.STATE_KEY)
	if not _failures.is_empty():
		for failure in _failures:
			push_error("HOLDEM_REGULARS_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("HOLDEM_REGULARS_CHECK_OK regulars=%d ledger=1 seating=1 ai=1 tells=1 stories=1 club=1" % REG.ids().size())
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _check_ledger() -> void:
	var styles: Array = []
	for rid in REG.ids():
		var r := REG.regular(rid)
		styles.append(str(r.get("style", "")))
		var tells: Array = r.get("tells", [])
		_expect(tells.size() == 2, "%s does not have two tells" % rid)
		var kinds: Array = []
		for k in range(tells.size()):
			kinds.append(str((tells[k] as Dictionary).get("kind", "")))
			_expect(REG.tell_seen(rid, k) != "" and REG.tell_note(rid, k) != "", "%s tell %d has no text" % [rid, k])
		_expect(kinds.has("bluff") and kinds.has("strong"), "%s does not have one bluff and one strong tell" % rid)
		_expect(REG.display_name(rid) != "?" and REG.description(rid) != "", "%s has no name or description" % rid)
	styles.sort()
	_expect(styles == ["bluffer", "builder", "counter", "stayer"], "styles are %s" % str(styles))
	var agg := func(rid: String) -> float: return float(REG.regular(rid).get("aggression", 0.0))
	_expect(agg.call("yoon_boss") > agg.call("do_manager") and agg.call("do_manager") > agg.call("han_teacher")
		and agg.call("han_teacher") > agg.call("park_driver"), "aggression does not follow the styles")
	var bluff_top := ""
	var best := -1.0
	for rid in REG.ids():
		if float(REG.regular(rid).get("bluff_rate", 0.0)) > best:
			best = float(REG.regular(rid).get("bluff_rate", 0.0))
			bluff_top = rid
	_expect(bluff_top == "do_manager", "the bluffer does not bluff most")
	var ids := REG.ids()
	_expect(ids.has(str(REG.ledger()["debt"]["regular"])) and ids.has(str(REG.ledger()["quit"]["regular"])),
		"the debt or quit story names an unknown regular")


func _check_seating() -> void:
	var flags := {}
	var seen := {}
	for turn in range(1, 41):
		var seats := REG.seat(flags, turn)
		_expect(seats.size() == 2 and seats[0] != seats[1], "W%d does not seat two different regulars" % turn)
		_expect(seats == REG.seat(flags, turn), "W%d seating is not fixed by the week" % turn)
		for rid in seats:
			seen[rid] = true
	_expect(seen.size() == 4, "not every regular sits within forty weeks")
	REG.settle_debt(flags, 100, 0)
	REG.settle_quit(flags, 110)
	for turn in range(111, 131):
		var seats := REG.seat(flags, turn)
		_expect(seats.size() == 2 and not seats.has("yoon_boss") and not seats.has("han_teacher"),
			"W%d seats someone who left: %s" % [turn, str(seats)])


func _check_ai_decide() -> void:
	var weak := [{"value": 2, "suit": 0}, {"value": 7, "suit": 1}]
	var mismatch := 0
	for i in range(200):
		var a := RandomNumberGenerator.new()
		a.seed = 1000 + i
		var b := RandomNumberGenerator.new()
		b.seed = 1000 + i
		var old := TH.ai_decide(weak, [], 30000, 10000, 500000, 0.5, a)
		var same := TH.ai_decide(weak, [], 30000, 10000, 500000, 0.5, b, 0.5 * 0.12)
		if old["action"] != same["action"] or old["amount"] != same["amount"] or a.state != b.state:
			mismatch += 1
	_expect(mismatch == 0, "the default bluff odds or rng draws changed (%d)" % mismatch)
	var bluffs := 0
	for i in range(200):
		var r := RandomNumberGenerator.new()
		r.seed = 5000 + i
		var d := TH.ai_decide(weak, [], 30000, 0, 500000, 0.5, r, 1.0)
		if bool(d.get("bluff", false)):
			bluffs += 1
		_expect(d.has("strength"), "ai_decide does not report strength")
	_expect(bluffs > 150, "a certain bluff with a weak hand is not tagged (%d/200)" % bluffs)


func _check_counterplay() -> void:
	var flags := {}
	var rng := RandomNumberGenerator.new()
	var weak := [{"value":2,"suit":0}, {"value":7,"suit":1}]
	var made := [{"value":9,"suit":0}, {"value":9,"suit":2}]
	var flop := [{"value":9,"suit":1}, {"value":5,"suit":2}, {"value":12,"suit":3}]
	for i in 12:
		REG.record_hand(flags, ["do_manager"], -50, 50, "fold", false, false, "")
		REG.record_hand(flags, ["park_driver","han_teacher"], 50, 50, "push", true, false, "")
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(REG.history(loaded, "do_manager").size() == 8 and REG.history(loaded, "yoon_boss").is_empty(), "memory leaked across seats")
	_expect(not flags.has("club_three_losses"), "forced blind classified as a streak")
	for id in ["do_manager", "park_driver", "han_teacher"]:
		var r := REG.regular(id)
		var counts := []
		for old in [{}, loaded]:
			var read := REG.profile(old, id, 1)
			read.minimum = 50
			read.can_push = true
			var total := 0
			rng.seed = 997
			for n in 1000:
				var d := TH.ai_decide(made if id == "han_teacher" else weak, flop, 200, 60 if id == "park_driver" else 0, 600, r.aggression, rng, r.bluff_rate, read)
				if d.bluff:
					_expect(d.action == "raise" and d.amount >= 50, "phantom bluff")
				total += int(d.bluff if id == "do_manager" else d.action == ("check" if id == "han_teacher" else "call"))
			counts.append(total)
		print("CLUB_COUNTER ", id, " ", counts)
		_expect(counts[1] > counts[0] + 50, id + " did not adapt")
		var blocked := REG.profile(loaded, id, 100)
		blocked.merge({"minimum":50, "can_push":false})
		var capped := TH.ai_decide(weak, flop, 200, 30, 30, r.aggression, rng, 1.0, blocked)
		_expect(not capped.bluff and capped.action in ["call","fold"], "raise after cap")


func _check_tells() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var shown_true := 0
	var shown_false := 0
	for i in range(1000):
		if REG.observed_tell("do_manager", {"action": "raise", "bluff": true, "strength": 0.2}, rng) == REG.tell_seen("do_manager", 0):
			shown_true += 1
		if REG.observed_tell("do_manager", {"action": "raise", "bluff": false, "strength": 0.4}, rng) == REG.tell_seen("do_manager", 0):
			shown_false += 1
	_expect(shown_true > 700 and shown_true < 900, "a true bluff tell shows %d/1000" % shown_true)
	_expect(shown_false > 60 and shown_false < 200, "a false bluff tell shows %d/1000" % shown_false)
	_expect(REG.observed_tell("do_manager", {"action": "fold", "bluff": true}, rng) == "", "a fold shows a tell")
	var strong := 0
	for i in range(1000):
		if REG.observed_tell("park_driver", {"action": "call", "bluff": false, "strength": 0.9}, rng) == REG.tell_seen("park_driver", 0):
			strong += 1
	_expect(strong > 700, "a strong hand's tell shows %d/1000" % strong)


func _check_notebook_and_stories() -> void:
	var flags := {}
	var pair := ["yoon_boss", "han_teacher"]
	_expect(REG.record_visit(flags, pair, 2).is_empty() and REG.visits(flags, "yoon_boss") == 0,
		"a visit of two hands counts")
	_expect(REG.record_visit(flags, pair, 3).is_empty(), "the first visit writes a note")
	var second := REG.record_visit(flags, pair, 5)
	_expect(second.size() == 2 and second.has(REG.tell_note("yoon_boss", 0)), "the second visit writes %s" % str(second))
	REG.record_visit(flags, pair, 5)
	var fourth := REG.record_visit(flags, pair, 5)
	_expect(fourth.has(REG.tell_note("han_teacher", 1)) and REG.tells_known(flags, "han_teacher") == 2,
		"the fourth visit does not write the second note")
	_expect(not REG.debt_due(flags, pair, 96), "the stairs scene comes before year three")
	_expect(REG.debt_due(flags, pair, 97), "the stairs scene does not come after four visits in year three")
	_expect(not REG.debt_due(flags, ["park_driver", "do_manager"], 120), "the stairs scene comes without Boss Yoon at the table")
	_expect(not REG.quit_due(flags, pair, 193), "Ms. Han quits before her fifth visit")
	REG.record_visit(flags, pair, 5)
	_expect(not REG.quit_due(flags, pair, 192), "Ms. Han left before the final year")
	_expect(REG.quit_due(flags, pair, 193), "Ms. Han does not quit after five visits in year five")
	var same_week := flags.duplicate(true)
	REG.settle_debt(same_week, 193, 0)
	_expect(not REG.quit_due(same_week, pair, 193) and REG.quit_due(same_week, pair, 197), "both regulars left together")
	# A save writes flags as JSON; the state must read back the same.
	var round_trip: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(REG.visits(round_trip, "han_teacher") == 5 and REG.tells_known(round_trip, "yoon_boss") == 2,
		"the notebook does not survive a save")
	REG.settle_debt(round_trip, 100, 3_000_000)
	_expect(REG.is_gone(round_trip, "yoon_boss") and int(REG.state(round_trip)["lent"]) == 3_000_000, "the loan is not kept")
	_expect(not REG.debt_due(round_trip, pair, 120), "the stairs scene comes twice")
	_expect(not REG.debt_news_due(round_trip, 107) and REG.debt_news_due(round_trip, 108), "the news does not come eight weeks on")
	REG.mark_news_shown(round_trip)
	_expect(not REG.debt_news_due(round_trip, 140), "the news comes twice")
	REG.settle_quit(round_trip, 110)
	_expect(not REG.quit_due(round_trip, pair, 219) and str(REG.state(round_trip)["gone"]["han_teacher"]) == "quit",
		"Ms. Han's leaving is not kept")


func _check_club() -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.turn = 120
	GameState.flags[REG.STATE_FLAG] = {"visits": {"yoon_boss": 4, "park_driver": 4, "do_manager": 4, "han_teacher": 4}}
	GameState.add_settled_cash(10_000_000.0 - float(GameState.money))
	# Find a week that seats Boss Yoon.
	var turn := 120
	while not REG.seat(GameState.flags, turn).has("yoon_boss"):
		turn += 1
	GameState.turn = turn
	var club: Control = CLUB.new()
	add_child(club)
	await get_tree().process_frame
	_expect(club.get("_faces") == null, "regular portraits loaded before table entry")
	club.open()
	await get_tree().process_frame
	_expect(bool(club.get("_debt_scene_open")), "the stairs scene does not open")
	club.call("_resolve_debt", true)
	_expect(absf(float(GameState.money) - 7_000_000.0) < 1.0, "lending does not take 300만")
	_expect(REG.is_gone(GameState.flags, "yoon_boss"), "Boss Yoon still comes after the stairs")
	var receipt := club.find_child("RegularsNews", true, false) as Label
	var first := receipt.text if receipt else ""
	club.call("_pad_cycle_buyin", 1)
	receipt = club.find_child("RegularsNews", true, false) as Label
	_expect(not first.is_empty() and receipt != null and receipt.text == first,
		"the stairs reply disappears when the player compares stakes")
	var seated: Array = club.get("_seated")
	_expect(seated.size() == 2 and not seated.has("yoon_boss"), "the table still seats Boss Yoon")
	for rid in seated:
		var face := club.find_child("Face_" + str(rid), true, false) as TextureRect
		var sheet := face.texture as AtlasTexture if face != null else null
		_expect(sheet != null and sheet.atlas != null and sheet.atlas == club.get("_faces")
			and sheet.atlas.resource_path == "res://assets/ui/holdem_regulars.png"
			and sheet.region.position == Vector2(REG.ids().find(rid) * 443 + 3, 0),
			"missing or wrong portrait for " + str(rid))
	var preview := club.find_child("SeatedRegularNotes", true, false) as Label
	_expect(preview != null and preview.is_visible_in_tree(), "earned tells are missing before the buy-in")
	if preview != null:
		for rid in seated:
			_expect(preview.text.contains(REG.tell_note(str(rid), 1)), "the returning regular's latest note is missing")
		_expect(not preview.text.contains(REG.display_name("yoon_boss")), "an absent regular appears at the table")
	var names := [str(club.call("_opp_name", 0)), str(club.call("_opp_name", 1))]
	_expect(names.has(REG.display_name(str(seated[0]))), "the seats do not carry the regulars' names: %s" % str(names))
	_expect(absf(float((club.call("get_session_summary") as Dictionary).get("net", 1.0))) < 1.0,
		"the loan counts as a gambling loss")
	club.queue_free()
	await get_tree().process_frame
	GameState.flags.erase(FLOW.STATE_KEY)
	var legacy: Control = CLUB.new()
	add_child(legacy)
	await get_tree().process_frame
	legacy.open()
	await get_tree().process_frame
	_expect((legacy.get("_seated") as Array).is_empty(), "outside a full run regulars sit")
	_expect(legacy.get("_faces") == null, "strangers loaded regular portraits")
	_expect(str(legacy.call("_opp_name", 0)) == LocaleManager.ui("조용한 남자", "Quiet Man"),
		"outside a full run the old strangers are gone")
	legacy.queue_free()
	await get_tree().process_frame
	await _check_uncontested_showdown()


## All stake rows, eight notes, two departures and the later phone news.
## The current visit must keep the news through price changes. A return
## should preserve the notebook without replaying either conversation.
func _check_full_notebook() -> void:
	GameState.start_new_game()
	GameState.turn = 170
	GameState.add_settled_cash(340_000_000.0 - float(GameState.money))
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.flags["gamble_high_stakes_seen"] = true
	GameState.flags["gamble_high_room_accepted"] = true
	GameState.flags["branch_habit_state"] = {"visits": {"holdem": 8}}
	GameState.flags[REG.STATE_FLAG] = {"visits": {"yoon_boss": 6, "park_driver": 6, "do_manager": 6, "han_teacher": 6}}
	REG.settle_debt(GameState.flags, 150, REG.loan_amount())
	REG.settle_quit(GameState.flags, 161)
	var club := CLUB.new()
	add_child(club)
	club.open()
	var notice := club.find_child("RegularsNews", true, false) as Label
	var first := notice.text if notice else ""
	_expect(not first.is_empty() and not REG.debt_news_due(GameState.flags, GameState.turn), "missing phone news")
	club._buy_in = 100_000_000
	club._pad_cycle_buyin(1)
	club._pad_start_buyin()
	_expect(club._armed_buyin == 300_000_000, "the private buy-in needs confirmation")
	notice = club.find_child("RegularsNews", true, false) as Label
	_expect(notice != null and notice.text == first, "confirming a buy-in hides the phone news")
	for frame in 5:
		await get_tree().process_frame
	var scroll := club._content_root.get_parent() as ScrollContainer
	_expect(scroll.get_v_scroll_bar().max_value <= scroll.size.y + 1.0, "the full notebook pushes controls off screen")
	club._leave()
	club.open()
	_expect(club.find_child("RegularsNews", true, false) == null, "phone news repeats on return")
	var notes := club.find_child("OtherRegularNotes", true, false) as Label
	_expect(notes != null and notes.text.contains(REG.tell_note("yoon_boss", 1))
		and notes.text.contains(REG.tell_note("han_teacher", 1)), "previously earned notes were lost")
	club._leave()
	club.queue_free()
	await get_tree().process_frame


## Pre-flop, the player folds and one regular folds: the last seat takes the
## pot without evaluating a two-card hand (G5 policy runs crashed here).
func _check_uncontested_showdown() -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	var club: Control = CLUB.new()
	add_child(club)
	await get_tree().process_frame
	club.open()
	await get_tree().process_frame
	club.set("_hands_played", 1)
	club.set("_buy_in", 100000)
	club.set("_player_stack", 95000)
	club.set("_hand_start_stack", 100000)
	club.set("_pot", 15000)
	club.set("_community", [])
	club.set("_hole", [{"value": 2, "suit": 0}, {"value": 7, "suit": 1}])
	club.set("_player_folded", true)
	var opp: Array = club.get("_opp")
	opp[0]["folded"] = true
	opp[1]["folded"] = false
	# A pocket pair: a two-card _eval5 reads a second group that is not there.
	opp[1]["hole"] = [{"value": 10, "suit": 2}, {"value": 10, "suit": 3}]
	opp[1]["stack"] = 90000
	club.set("_phase", 1)  # PREFLOP
	club.call("_do_showdown")
	_expect(int(club.get("_last_winner_idx")) == 1 and int((club.get("_opp") as Array)[1]["stack"]) == 105000,
		"an uncontested pre-flop pot does not go to the last seat")
	club.queue_free()
	await get_tree().process_frame

func _check_pots() -> void:
	for example in [
		[[10, 40, 40], [[9], [8], [7]], [30, 60, 0]],
		[[10, 40, 80], [[9], [8], [7]], [30, 60, 40]],
		[[10, 40, 40], [[8], [8], [7]], [15, 75, 0]],
		[[5, 5, 5], [[7], [7], []], [7, 8, 0]],
		[[10, 40, 40], [[], [6], [6]], [0, 45, 45]],
		[[40, 40, 40], [[7], [7], [7]], [40, 40, 40]],
	]:
		var got := TH.settle_pots(example[0], example[1], 0)
		_expect(got.payouts == example[2], "side pot / tie %s" % str(example))
	var table := CLUB.new()
	table._opp = [{"folded": false, "stack": 100000}, {"folded": false, "stack": 100000}]
	table._player_stack = 100000
	table._reset_round_actions()
	var full := table._big_blind() * 3
	table._max_bet = full
	table._record_round_action(0, 0)
	table._max_bet += 100
	table._record_round_action(1, full)
	_expect(not table._can_raise(0) and table._can_raise(2), "short all-in reopened betting")
	table.free()

func _check_all_in_cancel() -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.flags["entered_network"] = true
	GameState.money = 1000000
	var club := CLUB.new()
	add_child(club)
	await get_tree().process_frame
	club.open()
	club._rng.seed = 840
	club._buy_in = 100000
	club._start_hand()
	club._player_action("raise", 100000)
	club._pad_leave_mid()
	_expect(club._player_stack == 0 and club._phase == CLUB.Phase.PREFLOP and GameState.money == 1000000,
		"cancel during all-in cashed out before opponents acted")
	var seconds := 0
	while seconds < 100 and club._phase != CLUB.Phase.SHOWDOWN:
		await get_tree().create_timer(0.1).timeout
		seconds += 1
	_expect(club._phase == CLUB.Phase.SHOWDOWN and GameState.money == 1000000
		and club._player_stack + club._opp[0].stack + club._opp[1].stack == 300000,
		"outstanding all-in lost chips")
	club._pad_leave_mid()
	_expect(GameState.money == 900000 + club._player_stack, "all-in cashout after showdown")
	club._leave()
	club.queue_free()
	await get_tree().process_frame
