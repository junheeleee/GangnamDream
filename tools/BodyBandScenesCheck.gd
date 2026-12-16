extends Node
## ORDER-836 M1 regression: body/mind band scenes fire on a drop, once per band
## per chapter, never reuse a scene, respect the job premise, survive a JSON
## save round trip, and a steady slide to 0 always shows a danger scene first.

const BODY := preload("res://systems/BodyBandScenes.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_bands()
	_check_immediate_costs()
	_check_transitions()
	_check_job_premise()
	_check_json_round_trip()
	_check_slide_warns_before_collapse()
	_check_collapse_and_sustained()
	_check_overdue_story_weeks()
	_check_events_resolve()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("BODY_BAND_SCENES_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("BODY_BAND_SCENES_CHECK_OK bands=4 transitions=8 job=7 json=1 slides=2 collapse=4 overdue=6 events=9")
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _exists(_event_id: String) -> bool:
	return true


func _take(flags: Dictionary, health: float, mental: float, turn: int,
		has_job: bool = false) -> String:
	return BODY.take_scene(flags, {"health": health, "mental": mental}, turn,
		has_job, _exists)


func _check_immediate_costs() -> void:
	const Budget := preload("res://systems/LivingBudget.gd")
	var hp_before: int = GameState.health
	var mind_before: int = GameState.mental
	var money_before: float = GameState.money
	for plan in [
		["drama_burnout_warning", 8, 66, [[23, 87, "", 0], [2, 58, "push_risk", 300000], [16, 84, "", 0]]],
		["arc_36_body_signal", 10, 45, [[15, 43, "", 0], [13, 48, "", 0], [5, 42, "push_risk", 0]]],
		["health_mental_burnout_signal", 99, 3, [[100, 11, "", 0], [99, 0, "mind_risk", 0]]],
	]:
		var event: Dictionary = DataRegistry.find_event(plan[0])
		_expect(event.get("choices", []).size() == plan[3].size(), "missing preview choices for " + plan[0])
		for i in mini(event.get("choices", []).size(), plan[3].size()):
			var state := Budget.immediate_body(event.choices[i].effects, plan[1], plan[2])
			_expect([state.health, state.mental, state.risk, state.pay] == plan[3][i], "wrong immediate cost %s/%s" % [plan[0], i])
	_expect(Budget.immediate_body({"health": -1}, 21, 30).risk == "", "20 is not collapse")
	_expect(Budget.immediate_body({"health": -1}, 20, 30).risk == "push_risk", "drop to 19 must warn")
	_expect(Budget.immediate_body({"health": -2, "stress": 3}, 19, 21).risks == {"hp": "push_risk", "mind": "mind_risk"}, "one risk hid the other")
	_expect(Budget.immediate_body({"health": 1, "mental": -1, "stress": -1}, 10, 12).risks.is_empty(), "stable or improving deserves no warning")
	_expect(Budget.immediate_body({"health": -10, "mental": 1, "stress": 4}, 0, 20).risks == {"mind": "mind_risk"}, "bounded effect and stress order")
	_expect(Budget.immediate_body({"mental": 5, "stress": 6}, 10, 98).mental == 94, "stat bounds apply in order")
	_expect(GameState.health == hp_before and GameState.mental == mind_before and GameState.money == money_before, "preview spent a resource")


func _check_bands() -> void:
	_expect(BODY.band_of(60) == BODY.BAND_STABLE and BODY.band_of(59) == BODY.BAND_CAUTION
		and BODY.band_of(40) == BODY.BAND_CAUTION and BODY.band_of(39) == BODY.BAND_DANGER
		and BODY.band_of(20) == BODY.BAND_DANGER and BODY.band_of(19) == BODY.BAND_COLLAPSE
		and BODY.band_of(0) == BODY.BAND_COLLAPSE, "band thresholds drifted")


func _check_transitions() -> void:
	var flags := {}
	_expect(_take(flags, 65, 60, 2) == "", "stable start played a scene")
	_expect(_take(flags, 55, 60, 3) == "health_sleep_debt", "health caution did not speak")
	_expect(_take(flags, 55, 60, 4) == "", "same band spoke twice")
	_expect(_take(flags, 35, 60, 5) == "health_checkup_00", "unemployed health danger did not speak")
	# Recover and fall again inside the same chapter: no second danger scene.
	_expect(_take(flags, 70, 60, 6) == "" and _take(flags, 35, 60, 7) == "",
		"danger repeated within one chapter")
	# Next chapter: the band speaks again with an unused scene.
	_expect(_take(flags, 70, 60, 50) == "" and _take(flags, 35, 60, 51) == "health_burnout_signal",
		"next chapter did not use a fresh danger scene")
	# Danger scenes exhausted: the warning still speaks, oldest first, then rotates.
	_expect(_take(flags, 70, 60, 98) == "" and _take(flags, 35, 60, 99) == "health_checkup_00",
		"exhausted danger band went silent or reused the newest scene")
	_expect(_take(flags, 70, 60, 146) == "" and _take(flags, 35, 60, 147) == "health_burnout_signal",
		"reused danger scene did not rotate")


func _check_job_premise() -> void:
	var with_job := {}
	_take(with_job, 65, 60, 2, true)
	_expect(_take(with_job, 35, 60, 3, true) == "work_burnout_monday",
		"employed danger skipped the workplace scene")
	_expect(_take(with_job, 70, 60, 50, true) == "" and _take(with_job, 35, 60, 51, true) == "drama_burnout_warning",
		"employed second danger skipped the overtime scene")
	var no_job := {}
	for week in range(2, 240, 47):
		_take(no_job, 70, 60, week, false)
		var scene := _take(no_job, 35, 60, week + 1, false)
		_expect(not scene in BODY.NEEDS_JOB, "unemployed run got a workplace scene: " + scene)


func _check_json_round_trip() -> void:
	var flags := {}
	_take(flags, 65, 60, 2)
	_take(flags, 55, 60, 3)
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(_take(loaded, 55, 60, 4) == "" and _take(loaded, 35, 60, 5) == "health_checkup_00",
		"state lost its meaning after a JSON save/load")


func _check_slide_warns_before_collapse() -> void:
	# D1 burnout shapes: 48->1 over 91 weeks and 52->1 over 67 weeks, with
	# arcs owning two of every three weeks. A danger scene must come first.
	for slide: Array in [[65.0, 1.0, 91], [65.0, 1.0, 67]]:
		var flags := {}
		var danger_seen := false
		var start := float(slide[0])
		var weeks := int(slide[2])
		for week in range(2, weeks + 2):
			var health := start - (start - float(slide[1])) * float(week - 2) / float(weeks - 1)
			if week % 3 != 0:
				continue  # an arc owns this week
			var scene := _take(flags, health, 60, week)
			if scene in (BODY.SCENES["health"] as Dictionary)[BODY.BAND_DANGER]:
				danger_seen = true
			if health < 1.5:
				break
		_expect(danger_seen, "a %d-week slide reached collapse without a danger scene" % weeks)


func _check_collapse_and_sustained() -> void:
	# Falling from danger into collapse is a new band and speaks again.
	var flags := {}
	_take(flags, 65, 60, 2)
	_expect(_take(flags, 35, 60, 3) == "health_checkup_00", "danger did not speak before collapse")
	_expect(_take(flags, 35, 60, 4) == "", "sustained danger repeated inside one chapter")
	_expect(_take(flags, 15, 60, 5) == "health_burnout_signal", "danger -> collapse stayed silent")
	_expect(_take(flags, 12, 60, 6) == "", "collapse repeated inside one chapter")
	# Still in collapse when the next chapter opens: one reminder, then quiet.
	_expect(_take(flags, 10, 60, 49) != "" and _take(flags, 9, 60, 50) == "",
		"sustained collapse got no chapter reminder or repeated it")
	# D1 2026-11-26 gamble_s02: health 29 -> 2 from W24 to W75, one danger scene
	# at W31, then 44 silent weeks. Every chapter with health under 20 speaks.
	var slide := {}
	var spoke_in_collapse := {}
	for week in range(24, 76):
		var health := 29.0 - 27.0 * float(week - 24) / 51.0
		if week % 3 != 0:
			continue  # an arc owns this week
		var scene := _take(slide, health, 100, week)
		if not scene.is_empty() and BODY.band_of(health) == BODY.BAND_COLLAPSE:
			spoke_in_collapse[BODY.chapter_of(week)] = true
	_expect(spoke_in_collapse.has(1) and spoke_in_collapse.has(2),
		"a slide through collapse across two chapters was silent in one of them: %s" % str(spoke_in_collapse))


func _overdue(flags: Dictionary, health: float, mental: float, turn: int,
		has_job: bool = false) -> String:
	return BODY.overdue_scene(flags, {"health": health, "mental": mental}, turn,
		has_job, _exists)


## ORDER-836 B3. Story weeks (no free week) still warn a stat left in danger.
func _check_overdue_story_weeks() -> void:
	# Stable or caution never adds a scene to a story week.
	var calm := {}
	for week in range(2, 40):
		_expect(_overdue(calm, 70, 45, week) == "", "a caution stat added a body scene to a story week")
	# Entering danger in a story-only stretch: quiet for OVERDUE_WEEKS, then one.
	var dense := {}
	_expect(_overdue(dense, 35, 80, 10) == "", "overdue fired on the week danger began")
	_expect(_overdue(dense, 34, 80, 10 + BODY.OVERDUE_WEEKS - 1) == "", "overdue fired early")
	_expect(_overdue(dense, 33, 80, 10 + BODY.OVERDUE_WEEKS) != "", "a danger stat went OVERDUE_WEEKS without a body scene")
	# A free-week scene resets the clock.
	var mixed := {}
	_take(mixed, 65, 80, 2)
	_expect(_take(mixed, 35, 80, 20) != "", "free-week danger scene missing")
	_expect(_overdue(mixed, 34, 80, 20 + BODY.OVERDUE_WEEKS - 1) == "", "overdue ignored a recent free-week scene")
	# G5 2026-11-29 gamble_random_s03: health 12 -> 0 over W109-W140, every week
	# owned by a story. The longest stretch without a body scene stays bounded.
	var slide := {}
	var last := 109
	var longest := 0
	_take(slide, 25, 90, 100)
	_take(slide, 15, 90, 109)
	for week in range(110, 141):
		var health := 15.0 - 15.0 * float(week - 110) / 30.0
		if not _overdue(slide, health, 90, week).is_empty():
			longest = maxi(longest, week - last)
			last = week
	longest = maxi(longest, 140 - last)
	_expect(longest <= BODY.OVERDUE_WEEKS, "story weeks left a collapse stat silent for %d weeks" % longest)


func _check_events_resolve() -> void:
	var count := 0
	for stat: String in BODY.STATS:
		for band in (BODY.SCENES[stat] as Dictionary).keys():
			for event_id: String in (BODY.SCENES[stat] as Dictionary)[band]:
				count += 1
				var event: Dictionary = DataRegistry.find_event(event_id)
				_expect(not event.is_empty() and (event.get("choices", []) as Array).size() >= 2,
					"body scene %s is missing or has no decision" % event_id)
	_expect(count == 9, "body scene table changed size (%d)" % count)
