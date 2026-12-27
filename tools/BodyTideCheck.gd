extends Node
## ORDER-836 B2 regression: the player's choices tilt the body. Every ledger
## choice exists in the shipped event with a real index; a rest choice adds
## health for the chosen week and the five after it, a strain choice takes it,
## the latest listed choice replaces the earlier tide, a week never pays twice,
## an unlisted index leaves the tide alone, a health crisis queues exactly one
## crisis scene that fits the body's health (first unused, then the oldest) while its damage and toast
## stay immediate, and the state survives a JSON
## save. MainGame applies the tide and the crisis scene only in a full run.

const TIDE := preload("res://systems/BodyTide.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_ledger()
	_check_rest_and_strain()
	_check_replace_and_idempotent()
	_check_crisis()
	_check_json_round_trip()
	_check_main_game_gate()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("BODY_TIDE_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("BODY_TIDE_CHECK_OK choices=%d crisis_scenes=%d rest=1 strain=1 replace=1 idempotent=1 crisis=5 json=1 gate=1" % [
		(TIDE.ledger().get("choices", []) as Array).size(),
		(TIDE.ledger().get("crisis_scenes", []) as Array).size()])
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _log(event_id: String, turn: int, choice_index: int) -> Dictionary:
	return {"event_id": event_id, "turn": turn, "choice_index": choice_index}


func _always(_event_id: String) -> bool:
	return true


func _check_ledger() -> void:
	var source := TIDE.ledger()
	_expect(not source.is_empty(), "the body tide ledger did not load")
	for raw in source.get("choices", []):
		var row: Dictionary = raw
		var event: Dictionary = DataRegistry.find_event(str(row.get("event_id", "")))
		var count := (event.get("choices", []) as Array).size()
		_expect(not event.is_empty(), "ledger event missing: %s" % row.get("event_id", ""))
		for key in ["rest", "strain"]:
			for index in row.get(key, []):
				_expect(int(index) >= 0 and int(index) < count,
					"%s %s index %s is not a real choice" % [row.get("event_id", ""), key, index])
	for row in source.get("crisis_scenes", []):
		var event_id := str((row as Dictionary).get("event_id", "")) if row is Dictionary else ""
		_expect(not DataRegistry.find_event(event_id).is_empty(), "crisis scene missing: %s" % str(row))


func _run(flags: Dictionary, event_log: Array, turns: Array) -> Array:
	var deltas: Array = []
	for turn in turns:
		deltas.append(TIDE.take_week(flags, int(turn), event_log))
	return deltas


func _check_rest_and_strain() -> void:
	# A choice is checked for collapse before the first weekly rest tick.
	var monday: Array = DataRegistry.find_event("work_burnout_monday").choices
	_expect(int(monday[0].effects.get("health", 0)) == 0 and monday[0].effects.mental == 2,
		"declining extra work must not spend health or pay the weekly recovery twice")
	_expect(monday[1].effects.health == -4 and monday[1].effects.mental == -5,
		"the cost of continuing the extra work changed")
	_expect(_run({}, [_log("work_burnout_monday", 174, 0)], range(174, 181)) == [2, 2, 2, 2, 2, 2, 0],
		"extra work refusal no longer earns six weeks of recovery")
	var rest_log := [_log("health_sleep_debt", 40, 0)]
	var rest := _run({}, rest_log, range(39, 48))
	_expect(rest == [0, 2, 2, 2, 2, 2, 2, 0, 0],
		"a rest choice did not add health for six weeks from the chosen week: %s" % str(rest))
	var strain := _run({}, [_log("drama_burnout_warning", 60, 1)], range(60, 67))
	_expect(strain == [-1, -1, -1, -1, -1, -1, 0],
		"a strain choice did not take health for six weeks: %s" % str(strain))
	var unlisted := _run({}, [_log("health_checkup_00", 70, 1)], range(70, 73))
	_expect(unlisted == [0, 0, 0], "putting off a checkup moved the tide: %s" % str(unlisted))


func _check_replace_and_idempotent() -> void:
	var flags := {}
	var event_log: Array = [_log("health_burnout_signal", 80, 0)]
	var first := _run(flags, event_log, [80, 81])
	event_log.append(_log("arc_36_body_signal", 82, 2))
	var after := _run(flags, event_log, [82, 87, 88])
	_expect(first == [2, 2] and after == [-1, -1, 0],
		"the latest choice did not replace the earlier tide: %s %s" % [str(first), str(after)])
	_expect(TIDE.take_week(flags, 87, event_log) == 0, "the same week paid twice")


func _check_crisis() -> void:
	var flags := {}
	_expect(TIDE.take_crisis_scene(flags, 50, 30, _always) == "", "a crisis scene played with no crisis")
	TIDE.queue_crisis(flags, 50)
	_expect(TIDE.take_crisis_scene(flags, 49, 30, _always) == "", "a crisis scene played before its week")
	for previous_choice in [0, 1]:
		var october := {}
		TIDE.queue_crisis(october, 37)
		var read := [{"turn": 37, "event_id": "health_sleep_debt", "choice_index": previous_choice}]
		var expected := "health_exercise_choice" if previous_choice == 0 else "health_checkup_reminder"
		_expect(TIDE.take_crisis_scene(october, 38, 60, _always, {}, read) == expected,
				"the crisis must read last week's sleep decision")
		_expect(TIDE.take_crisis_scene(october, 38, 60, _always, {}, read).is_empty(),
				"the same crisis cannot open its response twice")
	var first := TIDE.take_crisis_scene(flags, 50, 30, _always)
	_expect(first == "health_burnout_signal" and TIDE.take_crisis_scene(flags, 51, 30, _always) == "",
		"one crisis did not bring exactly one scene: %s" % first)
	TIDE.queue_crisis(flags, 55)
	TIDE.queue_crisis(flags, 59)
	var held := TIDE.take_crisis_scene(flags, 60, 30, _always)
	_expect(held == "health_sleep_debt" and TIDE.take_crisis_scene(flags, 61, 30, _always) == "",
		"two crises before a free week did not share one pending scene: %s" % held)
	var seen: Array = []
	for turn in [70, 80, 90]:
		TIDE.queue_crisis(flags, turn)
		seen.append(TIDE.take_crisis_scene(flags, turn, 30, _always))
	_expect(seen == ["health_checkup_00", "health_checkup_reminder", "health_burnout_signal"],
		"crisis scenes did not rotate to the oldest: %s" % str(seen))
	var healthy := {}
	var healthy_seen: Array = []
	for turn in [100, 110, 120, 130]:
		TIDE.queue_crisis(healthy, turn)
		healthy_seen.append(TIDE.take_crisis_scene(healthy, turn, 88, _always))
	_expect(not healthy_seen.has("health_burnout_signal") and healthy_seen[0] == "health_sleep_debt",
		"a near-full body met the burnout scene as its crisis: %s" % str(healthy_seen))


func _check_json_round_trip() -> void:
	var flags := {}
	var event_log := [_log("health_insomnia", 100, 0)]
	TIDE.take_week(flags, 100, event_log)
	TIDE.queue_crisis(flags, 101)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(TIDE.take_week(restored, 100, event_log) == 0, "a JSON save let a week pay twice")
	_expect(TIDE.take_week(restored, 101, event_log) == 2, "a JSON save lost the tide")
	_expect(TIDE.take_crisis_scene(restored, 101, 30, _always) != "", "a JSON save lost the crisis")


func _check_main_game_gate() -> void:
	var source := FileAccess.get_file_as_string("res://scenes/MainGame.gd")
	var tide_at := source.find("func _full_story_apply_body_tide(")
	var crisis_at := source.find("func _full_story_body_crisis_scene_id(")
	_expect(tide_at >= 0 and crisis_at >= 0
			and source.find("if not FULL_STORY_FLOW.is_full_run():", tide_at) < tide_at + 200
			and source.find("if not FULL_STORY_FLOW.is_full_run():", crisis_at) < crisis_at + 120
			and source.contains("BODY_TIDE.queue_crisis(GameState.flags"),
		"MainGame does not gate the body tide and crisis scene to the full run")
