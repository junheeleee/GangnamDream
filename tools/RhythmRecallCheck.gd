extends Node
## ORDER-837 B1 regression: the recall ledger is sound, a free week only speaks
## once three silent weeks have passed, rest weeks stay quiet, recalls go oldest
## decision first and never repeat, time-anchored prose respects its window,
## state survives a JSON save, and every recall exists in all five languages.

const RECALL := preload("res://systems/RhythmRecall.gd")
const OVERLAY_DIRS: Array[String] = [
	"res://content/events_en", "res://content/events_ja",
	"res://content/events_zh-CN", "res://content/events_zh-TW",
]

var _failures: Array[String] = []
var _rows: Array = []


func _ready() -> void:
	await get_tree().process_frame
	_rows = RECALL.ledger()
	_check_ledger()
	_check_gap_and_rest()
	_check_order_and_reuse()
	_check_prior_receipts()
	_check_elapsed_window()
	_check_meeting_recalls()
	_check_first_ticket()
	_check_app_deletion_recall()
	_check_monthly_decision()
	_check_json_round_trip()
	_check_overlays()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("RHYTHM_RECALL_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("RHYTHM_RECALL_CHECK_OK recalls=%d anchored=%d ticket=story/free/reload monthly=offer/rest/cast gap=4 order=3 window=6 json=1 locales=5" % [
		_rows.size(), _rows.filter(func(r: Dictionary) -> bool: return r.has("elapsed_weeks") or r.has("elapsed_months")).size()])
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _always(_event_id: String) -> bool:
	return true


func _check_ledger() -> void:
	_expect(_rows.size() >= 100, "recall ledger lost its rows (%d)" % _rows.size())
	var seen_ids := {}
	var seen_decisions := {}
	for raw in _rows:
		var row: Dictionary = raw
		var event_id := str(row.get("event_id", ""))
		var flags: Array = row.get("requires_flags", [])
		_expect(event_id.begins_with("callback_") or event_id.begins_with("cb_"),
			"non-callback recall in ledger: " + event_id)
		_expect(not seen_ids.has(event_id), "recall listed twice: " + event_id)
		seen_ids[event_id] = true
		var key := ",".join(PackedStringArray(flags))
		_expect(not flags.is_empty() and not seen_decisions.has(key),
			"decision recalled twice or without seed: " + event_id)
		seen_decisions[key] = true
		var event: Dictionary = DataRegistry.find_event(event_id)
		_expect(not event.is_empty() and not (event.get("choices", []) as Array).is_empty(),
			"recall event missing or has no choice: " + event_id)
		if row.has("first_paid_activity") or row.has("elapsed_months"):
			_expect(row.get("first_paid_activity") == "racetrack" and row.get("elapsed_months") == 3
					and not row.has("elapsed_weeks"), "invalid first-ticket clock: " + event_id)
		_expect(not row.has("elapsed_weeks") or not (row.get("decision_events", []) as Array).is_empty(),
			"time-anchored recall cannot find its decision: " + event_id)


func _first_row_flags() -> Dictionary:
	var flags := {}
	for flag_id in (_rows[0] as Dictionary)["requires_flags"]:
		flags[str(flag_id)] = true
	return flags


func _check_gap_and_rest() -> void:
	var rows := [{"event_id": "callback_fixture_a", "requires_flags": ["seed_a"]}]
	var flags := {"seed_a": true}
	_expect(RECALL.take_scene(flags.duplicate(), 10, 7, [], _always, rows) == "",
		"recall spoke after only two silent weeks")
	_expect(RECALL.take_scene(flags.duplicate(), 10, 6, [], _always, rows) == "callback_fixture_a",
		"fourth silent week stayed silent")
	_expect(RECALL.take_scene(flags.duplicate(), 4, -1, [], _always, rows) == "",
		"recall spoke inside the opening month")
	var mourning := flags.duplicate()
	mourning["father_passed"] = true
	_expect(RECALL.take_scene(mourning, 190, 180, [], _always, rows) == "",
		"recall broke the mourning rest")
	_expect(RECALL.take_scene(flags.duplicate(), 190, 180, [], _always, rows) == "callback_fixture_a",
		"living-father W190 treated as mourning")
	_expect(RECALL.take_scene(flags.duplicate(), 239, 230, [], _always, rows) == "",
		"recall broke the finale rest")


func _check_order_and_reuse() -> void:
	var rows := [
		{"event_id": "callback_old", "requires_flags": ["old"]},
		{"event_id": "callback_new", "requires_flags": ["new"]},
		{"event_id": "callback_unseeded", "requires_flags": ["never"]},
	]
	var flags := {"old": true, "new": true}
	_expect(RECALL.take_scene(flags, 20, 10, [], _always, rows) == "callback_old",
		"recall did not start with the oldest decision")
	_expect(RECALL.take_scene(flags, 30, 20, [], _always, rows) == "callback_new",
		"recall repeated or skipped the next decision")
	_expect(RECALL.take_scene(flags, 40, 30, [], _always, rows) == "",
		"recall used an unseeded or spent scene")


func _check_elapsed_window() -> void:
	var rows := [{"event_id": "callback_two_months", "requires_flags": ["jaehyuk_exploited"],
		"decision_events": ["arc_jaehyuk_04b_counter"], "elapsed_weeks": 8}]
	var log := [{"turn": 20, "event_id": "arc_jaehyuk_04b_counter", "choice_index": 1}]
	_expect(RECALL.take_scene({"jaehyuk_exploited": true}, 25, 10, log, _always, rows) == "",
		"'two months ago' spoke five weeks after the decision")
	_expect(RECALL.take_scene({"jaehyuk_exploited": true}, 28, 10, log, _always, rows) == "callback_two_months",
		"'two months ago' missed its window")
	_expect(RECALL.take_scene({"jaehyuk_exploited": true}, 33, 10, log, _always, rows) == "",
		"'two months ago' spoke thirteen weeks after the decision")
	_expect(RECALL.take_scene({"jaehyuk_exploited": true}, 28, 10, [], _always, rows) == "",
		"time-anchored recall spoke without its decision in the log")
	var vague := [{"event_id": "callback_some_months", "requires_flags": ["jaehyuk_exploited"],
		"decision_events": ["arc_jaehyuk_04b_counter"], "elapsed_weeks": 16, "elapsed_vague": true}]
	_expect(RECALL.take_scene({"jaehyuk_exploited": true}, 29, 10, log, _always, vague) == "callback_some_months"
			and RECALL.take_scene({"jaehyuk_exploited": true}, 27, 10, log, _always, vague) == ""
			and RECALL.take_scene({"jaehyuk_exploited": true}, 53, 10, log, _always, vague) == "",
		"'some months ago' ignored its wide window")
	# Every recall whose prose says "...지 두 달" or "석 달 전" carries a window.
	for raw in _rows:
		var row: Dictionary = raw
		var event: Dictionary = DataRegistry.find_event(str(row["event_id"]))
		var text := str(event.get("description", ""))
		for phrase in ["지 두 달", "게 두 달 전", "석 달 전", "게 한 달 전", "마권을 산 지 석 달"]:
			if text.contains(phrase):
				_expect(row.has("elapsed_weeks") or row.has("elapsed_months"),
						"time-anchored prose lacks a window: " + str(row["event_id"]))


func _check_meeting_recalls() -> void:
	# Test against the JSON rows. Numeric indices from JSON and from live play
	# are different Variant types, even for the same reply.
	var cases := {
		"callback_daeun_kept_distance_echo": ["ep4_bill", [2], 0, "ep4_silence", 6, 12],
		"callback_daeun_supportive_echo": ["ep4_bus", [0], 1, "", 8, 11],
		"callback_jiyeon_acknowledged_echo": ["arc_y2_twenty_bus", [0, 2], 1, "arc_y2_twenty_goodbye", 4, 7],
	}
	var checked := 0
	for row in _rows:
		var id: String = row.event_id
		if not cases.has(id):
			continue
		checked += 1
		var sample: Array = cases[id]
		var flags := {row.requires_flags[0]: true}
		var at: int = 60 + sample[4]
		var log := [{"event_id": sample[0], "turn": 60, "choice_index": sample[2]}]
		if sample[3] != "":
			log.append({"event_id": sample[3], "turn": 60, "choice_index": 0})
		_expect(RECALL.take_scene(flags, at, 50, log, _always, [row]) == "", "wrong reply " + id)
		for answer in sample[1]:
			log[0].choice_index = answer
			_expect(RECALL.in_elapsed_window(row, at, log, flags), "missed reply " + id)
		_expect(not RECALL.in_elapsed_window(row, at - 1, log, flags)
			and RECALL.in_elapsed_window(row, 60 + sample[5], log, flags)
			and not RECALL.in_elapsed_window(row, 61 + sample[5], log, flags), "window " + id)
		if log.size() == 2:
			_expect(not RECALL.in_elapsed_window(row, at, [log[0]], flags), "no follow-up " + id)
		if sample[0] == "ep4_bill":
			_expect(not RECALL.in_elapsed_window(row, at, log + [{"event_id": "ep4_envelope", "turn": 62}], flags)
				and not RECALL.in_elapsed_window(row, at, log, {"ep4_returned": true}), "already back")
		if sample[0] == "arc_y2_twenty_bus":
			log[0].event_id = "arc_y2_twenty_message"
			for reply in 2:
				log[0].choice_index = reply
				_expect(RECALL.in_elapsed_window(row, at, log, flags), "Friday by message")
		var legacy: Dictionary = DataRegistry.find_event(row.decision_events[0])
		var idx: int = legacy.choices.find_custom(func(c): return row.requires_flags[0] in c.get("flags", []))
		var old := [{"event_id": legacy.id, "choice_index": idx, "turn": 60}]
		var prior := flags.duplicate()
		_expect(RECALL.take_scene(prior, at, 50, old, _always, [row]) == id
			and RECALL.recorded_meeting(id, prior).is_empty(), "old meeting " + id)
		_expect(RECALL.take_scene(flags, at, 50, log, _always, [row]) == id, "missing " + id)
		var loaded: Dictionary = JSON.parse_string(JSON.stringify(flags))
		var key := RECALL.recorded_meeting(id, loaded)
		_expect(key == row.meeting.key and RECALL.take_scene(loaded, at + 1, 50, log, _always, [row]) == "",
			"forgot or replayed " + id)
		var original: Dictionary = DataRegistry.find_event(id)
		var variant := RECALL.meeting_text(original, key)
		_expect(variant.description != original.description and RECALL.meeting_text(original, "") == original,
			"wrong introduction " + id)
		for choice in 2:
			_expect(variant.choices[choice].effects == original.choices[choice].effects, "effect " + id)
		for line in RECALL.MEETINGS.data[key].values():
			for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
				_expect(not str(line.get(lang, "")).strip_edges().is_empty(), "missing " + lang + id)
	_expect(checked == 3, "meeting recall missing")
	for id in ["callback_jiyeon_got_angry_aftermath", "callback_jiyeon_took_money_weight"]:
		_expect(DataRegistry.find_event(id).conditions.max_turn == 30, "second accident after Twenty")


func _check_first_ticket() -> void:
	const ID := "callback_racetrack_bet_first_reflection"
	const FLOW := preload("res://systems/FullStoryFlow.gd")
	const VISITS := preload("res://systems/GambleSettlement.gd")
	var rows := _rows.filter(func(row: Dictionary) -> bool: return row.event_id == ID)
	_expect(rows.size() == 1, "first ticket recall missing")
	if rows.size() != 1:
		return
	var old_turn: int = GameState.turn
	var old_flags: Dictionary = GameState.flags
	var log := [{"turn": 20, "event_id": "race_first_visit", "choice_index": 1}]
	var history := {"20": {"turn": 20, "activity_id": "racetrack", "status": "cancelled", "rounds": 0},
			"21": {"turn": 21, "activity_id": "holdem", "status": "closed", "rounds": 1},
			"22": {"turn": 22, "activity_id": "racetrack", "status": "pending", "rounds": 0}}
	var flags := {"racetrack_bet_first": true, "racetrack_bet_settled": true}
	flags[FLOW.STATE_KEY] = {"activity_receipts": history}
	_expect(RECALL.take_scene(flags.duplicate(true), 32, 26, log, _always, rows) == "",
			"opening a machine, a cancelled or an undated race dated the first ticket")
	var free := flags.duplicate(true)
	_expect(VISITS.close_free_visit(free, 24, "race", 1, 0, 0), "spectator fixture failed")
	_expect(VISITS.close_free_visit(free, 29, "race", 1, 1, 0), "first free visit fixture failed")
	_expect(VISITS.close_free_visit(free, 37, "race", 1, 2, -5000), "repeat visit fixture failed")
	history["29"] = {"turn": 29, "activity_id": "racetrack", "status": "closed", "rounds": 1}
	var mixed := free.duplicate(true)
	var saved: Dictionary = mixed[FLOW.STATE_KEY].activity_receipts
	saved["35"] = {"turn": 35, "activity_id": "racetrack", "status": "closed", "rounds": 1}
	var early := mixed.duplicate(true)
	early[FLOW.STATE_KEY].activity_receipts["23"] = {
			"turn": 23, "activity_id": "racetrack", "status": "closed", "rounds": 1}
	_expect(RECALL.take_scene(early, 35, 29, [], _always, rows) == ID,
			"an earlier story bet was lost behind a later free visit")
	for visits: Dictionary in [free, flags, mixed]:
		for week in [40, 41, 44, 45, 49]:
			GameState.flags = JSON.parse_string(JSON.stringify(visits))
			GameState.turn = week
			var picked := RECALL.take_scene(GameState.flags, week, week - 5, log,
					EventManager.deferred_event_is_eligible, rows)
			var wanted := ID if week in [41, 44] else ""
			_expect(picked == wanted, "first paid race W29, recall at W%d: %s" % [week, picked])
			if picked == ID:
				var restored: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags))
				_expect(RECALL.take_scene(restored, week + 1, week - 5, [], _always, rows) == "",
						"first ticket recalled twice after loading")
	GameState.flags = old_flags
	GameState.turn = old_turn


func _check_app_deletion_recall() -> void:
	var previous_turn: int = GameState.turn
	var previous_flags: Dictionary = GameState.flags
	GameState.flags = {"cut_sns": true}
	var log := [{"turn": 106, "event_id": "arc_year_two_pressure", "choice_index": 2}]
	var eligible := EventManager.deferred_event_is_eligible
	GameState.turn = 129
	_expect(RECALL.take_scene(GameState.flags, 129, 125, log, eligible) == "",
		"app-deletion recall opened before its W130 minimum")
	GameState.turn = 130
	_expect(RECALL.take_scene(GameState.flags, 130, 126, log, eligible) == "callback_cut_sns_echo",
		"app-deletion recall missed W130: the invitation does not date the deletion two years ago")
	GameState.flags = previous_flags
	GameState.turn = previous_turn


func _check_monthly_decision() -> void:
	var same := [{"flags": ["a", "b"], "effects": {"mental": 0}},
		{"flags": ["b", "a"], "text": "other", "follow_up_event": "other"}]
	_expect(not RECALL.offers_decision(same, [0, 1]), "same effects counted as a decision")
	var different := [{"effects": {"money": 1}}, {"flags": ["left"]}]
	_expect(RECALL.offers_decision(different, [0, 1]) and not RECALL.offers_decision(different, [1]),
		"availability or distinct outcomes lost")
	var same_month := [{"event_id": "arc_year_two_pressure", "choice_index": 2, "turn": 57}]
	_expect(RECALL.month_has_decision(60, same_month) and not RECALL.month_has_decision(61, same_month),
		"old decision receipt did not expire on the calendar boundary")
	var recovery := [{"event_id": "health_burnout_signal", "choice_index": 0, "turn": 59}]
	_expect(RECALL.is_rest_week(60, {}, recovery) and not RECALL.is_rest_week(61, {}, recovery),
		"the week after a recovery choice must be the only recovery pause")
	var recall := "callback_hyunsu_drift_talked_echo"
	var rows := [{"event_id": "callback_child_cost_grind"}, {"event_id": recall, "person": "hyunsu"}]
	var flags := {}
	_expect(RECALL.take_scene(flags, 60, 59, [], _always, rows) == recall,
		"the month's first free week spent a one-choice recall")
	_expect(RECALL.take_scene(flags, 60, 59, [], _always, rows) == ""
			and flags[RECALL.STATE_FLAG]["used"] == [recall], "same week spent another recall")
	var last_week := [{"turn": 59, "event_id": "arc_hyunsu_drift", "offered_decision": false}]
	flags = {}
	_expect(RECALL.take_scene(flags, 60, 59, last_week, _always, rows) == "" and flags.is_empty(),
		"the monthly recall repeated last week's person or spent an ineligible receipt")
	var remote := [{"turn": 59, "event_id": "hyunsu_reunion_photo", "offered_decision": false}]
	_expect(RECALL.take_scene(flags, 60, 59, remote, _always, rows) == "",
		"a previous week's remote speaker was counted as a different character")
	_expect(RECALL.take_scene(flags, 60, 56, [], _always, [rows[0]]) == "callback_child_cost_grind",
		"an ordinary fourth silent week dropped its one-choice recall")


func _check_prior_receipts() -> void:
	var postcard := "callback_jiyeon_busan_postcard"
	var next := "callback_hyunsu_comforted_echo"
	var rows := [{"event_id": postcard}, {"event_id": next}]
	var seen := {"event_id": postcard, "turn": 148, "choice_index": 1}
	var other_owner := {RECALL.FULL_STORY_FLOW.STATE_KEY: {"read_receipts": {"148": [seen]}}}
	_expect(RECALL.take_scene({}, 153, 148, [seen], _always, rows) == next
			and RECALL.take_scene(other_owner, 153, 148, [], _always, rows) == next,
		"a prior choice or durable read receipt replayed the Busan postcard")
	var reservation := [{"event_id": postcard, "trigger_turn": 156}]
	var pending := {}
	_expect(RECALL.take_scene(pending, 153, 148, [], _always, rows, reservation) == next
			and pending[RECALL.STATE_FLAG]["used"] == [next],
		"a reserved postcard was spent by the monthly scheduler")
	var parent := "callback_borrowed_parents_repay_moment"
	var alternate := {"event_id": parent + "_father_passed", "turn": 140, "choice_index": 0}
	_expect(RECALL.take_scene({}, 153, 148, [alternate], _always, [{"event_id": parent}]) == "",
		"a read father-state variant was spent again under its source ID")
	var timed: Dictionary = {}
	for row in _rows:
		if row["event_id"] == "callback_jaehyuk_exploited_echo":
			timed = row
			break
	var grant := {"event_id": "arc_jaehyuk_04b_counter", "turn": 117, "choice_index": 1}
	var refusal := {"event_id": "arc_jaehyuk_mirror_decision", "turn": 119, "choice_index": 0}
	_expect(not timed.is_empty() and RECALL.in_elapsed_window(timed, 123, [grant, refusal])
			and RECALL.in_elapsed_window(timed, 129, [grant, refusal])
			and not RECALL.in_elapsed_window(timed, 130, [grant, refusal])
			and not RECALL.in_elapsed_window(timed, 125, [refusal]),
		"refusing Jaehyuk reset or invented the week of his earlier deal")
	var old_save := {"jaehyuk_exploited": true}
	old_save[RECALL.FULL_STORY_FLOW.STATE_KEY] = {"read_receipts": {"117": [grant]}}
	_expect(RECALL.take_scene(old_save, 123, 116, [refusal], _always, [timed]) == timed["event_id"],
		"a retained read receipt lost the window after the short choice log rolled off")



func _check_json_round_trip() -> void:
	var rows := [
		{"event_id": "callback_old", "requires_flags": ["old"]},
		{"event_id": "callback_new", "requires_flags": ["new"]},
	]
	var flags := {"old": true, "new": true}
	RECALL.take_scene(flags, 20, 10, [], _always, rows)
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(RECALL.take_scene(loaded, 30, 20, [], _always, rows) == "callback_new",
		"recall state lost its meaning after a JSON save/load")


func _check_overlays() -> void:
	var ids := {}
	for raw in _rows:
		ids[str((raw as Dictionary)["event_id"])] = true
	for dir_path in OVERLAY_DIRS:
		var found := {}
		var dir := DirAccess.open(dir_path)
		if dir == null:
			_failures.append("overlay directory missing: " + dir_path)
			continue
		for file_name in dir.get_files():
			if not file_name.ends_with(".json"):
				continue
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir_path + "/" + file_name))
			var events: Variant = parsed.get("events", []) if parsed is Dictionary else parsed
			if not events is Array:
				continue
			for event in events:
				if event is Dictionary and ids.has(str(event.get("id", ""))):
					found[str(event["id"])] = true
		_expect(found.size() == ids.size(),
			"%s lacks %d recall scenes" % [dir_path.get_file(), ids.size() - found.size()])
