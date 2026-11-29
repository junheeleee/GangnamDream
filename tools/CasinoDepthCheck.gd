extends Node
## ORDER-840 G3 regression (full run only):
## - Jeongseon blackjack and baccarat bet units follow the stake ladder; the
##   high-stakes tier opens the VIP table (capped at 1,000만); outside a full
##   run both keep their fixed lists.
## - Blackjack's basic-strategy aid is off until Old Kwak's sheet is taken
##   (offered once after three Jeongseon visits, declining closes it), and it
##   never shows an expected-loss number; outside a full run the old hint stays.
## - The racetrack tip panel shows no trust percentage; it says how many tips
##   Minjun bought and how many came in first, counted once per race.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const LADDER := preload("res://systems/GambleStakeLadder.gd")
const BJT := preload("res://scenes/BlackjackTable.gd")
const BACT := preload("res://scenes/BaccaratTable.gd")
const TRACK := preload("res://scenes/RaceTrack.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_ledger()
	await _check_blackjack()
	await _check_baccarat()
	await _check_tipster()
	GameState.flags.erase(FLOW.STATE_KEY)
	if not _failures.is_empty():
		for failure in _failures:
			push_error("CASINO_DEPTH_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("CASINO_DEPTH_CHECK_OK ledger=1 blackjack=1 baccarat=1 tipster=1")
	get_tree().quit(0)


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
	var track: Control = TRACK.new()
	add_child(track)
	await get_tree().process_frame
	_expect(str(track.call("_tip_record_line")).length() > 0, "no record line before any tip")
	track.set("_tip_seen", true)
	track.set("_tip", {"target": 2, "cred": 0.6})
	track.set("_finish", [2, 0, 1])
	track.call("_record_tip_outcome")
	track.set("_finish", [0, 2, 1])
	track.call("_record_tip_outcome")
	var record: Dictionary = GameState.flags.get(TRACK.TIP_RECORD_FLAG, {})
	_expect(int(record.get("asked", 0)) == 2 and int(record.get("right", 0)) == 1, "the tipster record is %s" % str(record))
	track.set("_tip_seen", false)
	track.call("_record_tip_outcome")
	_expect(int((GameState.flags.get(TRACK.TIP_RECORD_FLAG, {}) as Dictionary).get("asked", 0)) == 2,
		"a race without a tip is counted")
	var round_trip: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[TRACK.TIP_RECORD_FLAG]))
	GameState.flags[TRACK.TIP_RECORD_FLAG] = round_trip
	_expect(str(track.call("_tip_record_line")).contains("2") and str(track.call("_tip_record_line")).contains("1"),
		"the record line does not read the saved record")
	var source := FileAccess.get_file_as_string("res://scenes/RaceTrack.gd")
	var full_line := source.find("\"[color=#6cc5ff]\\\"%s\\\"[/color]   느낌 %s%s\"")
	_expect(full_line >= 0, "the full-run tip line is missing or shows a number")
	track.queue_free()
	_fresh(false, {}, 60, 5_000_000.0)
	var legacy: Control = TRACK.new()
	add_child(legacy)
	await get_tree().process_frame
	legacy.set("_tip_seen", true)
	legacy.set("_tip", {"target": 2})
	legacy.set("_finish", [2, 0, 1])
	legacy.call("_record_tip_outcome")
	_expect(not GameState.flags.has(TRACK.TIP_RECORD_FLAG), "outside a full run the record is kept")
	legacy.queue_free()
	await get_tree().process_frame
