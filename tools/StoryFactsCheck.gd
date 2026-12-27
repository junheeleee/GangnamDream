extends Node

const FACTS = preload("res://systems/StoryFacts.gd")

func _ready() -> void:
	await get_tree().process_frame
	if not _first_year_requirements() or not _check_story_paths():
		_fail("first-year story requirements")
		return
	GameState.new_game()
	var id := "arc_intro_02_dad_call"
	var old: Dictionary = GameState.serialize().duplicate(true)
	old.erase("story_facts")
	old.flags[id + "_seen"] = true
	for week in [12, 30, 47]:
		old.turn = week
		GameState.load_from_dict(old)
		var row: Dictionary = GameState.story_facts.scenes[id]
		if GameState.turn != week or row.first_week != null or row.choice != null or row.count != 1:
			_fail("legacy W%d inferred a date or choice" % week)
			return
	GameState.action_log.clear()
	GameState.add_log("수입이 없다", "finance")
	var clause := {"path": "log", "op": "not_contains", "value": "수입이 없다"}
	if DataRegistry._story_clause_met(clause, FACTS.context(GameState.turn)):
		_fail("unemployed run lost recent income message")
		return
	for i in range(8):
		GameState.add_log("other %d" % i, "finance")
	if not DataRegistry._story_clause_met(clause, FACTS.context(GameState.turn)):
		_fail("income message persisted beyond last eight records")
		return
	var event := {"id": "fact_check", "title": "QA", "choices": [{"text": "A"}, {"text": "B"}]}
	DataRegistry.story_rules_by_event[event.id] = {"choices": {"1": {
		"facts": {"establish": [{"who": "daeun", "fact": "name"}]}}}}
	GameState.turn = 5
	EventManager.current_event = event
	if EventManager.resolve_current_event(3) or not EventManager.resolve_current_event(1):
		_fail("invalid and valid event resolution")
		return
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.new_game()
	if not GameState.story_facts.is_empty():
		_fail("fresh run inherited a slot")
		return
	GameState.load_from_dict(saved)
	GameState.load_from_dict(saved)
	if GameState.story_facts.scenes[event.id].count != 1:
		_fail("duplicate on restore")
		return
	GameState.turn = 17
	GameState.apply_choice(event, event.choices[0])
	var ctx := FACTS.context(17)
	if ctx.month != 5 or ctx.since[event.id] != 12 or ctx.since[id] != null:
		_fail("elapsed weeks")
		return
	if not ctx.chose.has("fact_check:0") or not ctx.chose.has("fact_check:1") or ctx.knows.daeun.name != 5:
		_fail("multiple choices and first knowledge week")
		return
	if ctx.seen[event.id].count != 2 or ctx.seen[event.id].last_week != 17:
		_fail("repeat after restore")
		return
	print("STORY_FACTS_CHECK_OK legacy=unknown slots=isolated restores=2 commits=2 known_since=5")
	get_tree().quit()

func _fail(reason: String) -> void:
	push_error("STORY_FACTS_CHECK_FAIL " + reason)
	get_tree().quit(1)

# The old store and the rewritten episode both establish the same facts.
# Seeing the clerk or sharing a bus stop alone does not establish either.
func _first_year_requirements() -> bool:
	var ledger: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://content/meta/scene_presuppositions.json")).events
	var cases := {
		"arc_father_quiet_call": ["knows", ["arc_daeun_01_meet", "ep4_witness"], ["ep4_tuna", "ep4_silence"]],
		"callback_daeun_supportive_warmth": ["choice_ref", ["arc_daeun_02_regular:0", "ep4_bus:0"],
			["arc_daeun_02_regular:1", "ep4_bus:1", "ep4_bus:2", "ep4_bus:3"]],
		"v2_hanbit_offer_message": ["job", ["", "job_01", "job_02"], ["job_03", "job_04"]],
	}
	for id in cases:
		var spec: Array = cases[id]
		var matches: Array = ledger[id].checks.filter(func(row): return row.kind == spec[0])
		if matches.size() != 1 or matches[0].require.size() != 1:
			return false
		for slot in [1, 2]:
			for key in spec[slot]:
				var context := {"seen": {}, "chose": {}, "job": "unknown"}
				if spec[0] == "job":
					context.job = key
				elif spec[0] == "knows":
					context.seen[key] = {"count": 1}
				else:
					context.chose[key] = true
				if DataRegistry._story_clause_met(matches[0].require[0], context) != (slot == 1):
					return false
	print("FIRST_YEAR_FACTS_OK cases=15")
	return true


func _check_story_paths() -> bool:
	var ledger: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://content/meta/scene_presuppositions.json")).events
	# Each row pairs the expected result with the relevant fields of StoryFacts.context.
	var cases := [
		["arc_ch1_theme_invest_deep", true, {"week": 8, "flags": {"theme_invest_run": true}}],
		["arc_ch1_theme_invest_deep", true, {"week": 32, "seen": {"arc_ch1_invest_first_chart": {"count": 1}}}],
		["arc_ch1_theme_invest_deep", false, {"week": 32}],
		["arc_night_routine", true, {"week": 19, "flags": {"arc_intro_hyunsu_seen": true}}],
		["arc_night_routine", false, {"week": 19, "flags": {"arc_intro_hyunsu_seen": true}, "housing": "studio"}],
		["cafe_caught_honest", true, {"week": 3, "chose": {"cafe_peek_01:0": true}}],
		["cafe_caught_honest", false, {"week": 3, "chose": {"cafe_peek_01:1": true}}],
		["cafe_humble", true, {"week": 3, "chose": {"cafe_talk_01:0": true}}],
		["cafe_humble", false, {"week": 3, "chose": {"cafe_talk_01:0": true}, "job": "job_03"}],
		["cafe_cb_honest_00", true, {"week": 13, "flags": {"cafe_got_card_honest": true}, "seen": {"cafe_caught_honest": {"count": 1}}}],
		["cafe_cb_honest_00", false, {"week": 13, "flags": {"cafe_got_card_honest": true}}],
		["callback_cafe_overheard_encounter", true, {"week": 15, "flags": {"cafe_overheard_only": true}}],
		["callback_cafe_overheard_encounter", false, {"week": 15}],
		["ep4_tuna", false, {"week": 14}],
		["ep4_tuna", true, {"week": 15}],
		["ep4_tuna", true, {"week": 28}],
		["ep4_tuna", false, {"week": 29}],
		["ep4_tuna", false, {"week": 15, "flags": {"arc_daeun_met": true}}],
		["ep4_clock", true, {"week": 15, "seen": {"ep4_tuna": {"count": 1}}, "flags": {"ep4_customer": true}}],
		["ep4_clock", false, {"week": 15, "seen": {"ep4_tuna": {"count": 1}}}],
		["ep4_receipt", true, {"week": 15, "seen": {"ep4_clock": {"count": 1}}}],
		["ep4_receipt", false, {"week": 15, "seen": {"ep4_tuna": {"count": 1}}}],
		["ep4_bill", true, {"week": 15, "seen": {"ep4_receipt": {"count": 1}}}],
		["ep4_bill", false, {"week": 15, "seen": {"ep4_clock": {"count": 1}}}],
		["ep4_witness", true, {"week": 15, "chose": {"ep4_bill:0": true}}],
		["ep4_witness", true, {"week": 15, "chose": {"ep4_bill:1": true}}],
		["ep4_witness", false, {"week": 15, "chose": {"ep4_bill:2": true}}],
		["ep4_silence", true, {"week": 15, "chose": {"ep4_bill:2": true}}],
		["ep4_silence", false, {"week": 15, "chose": {"ep4_bill:1": true}}],
		["ep4_envelope", false, {"week": 35, "seen": {"ep4_silence": {"count": 1}}, "flags": {"ep4_wait": true}}],
		["ep4_envelope", true, {"week": 36, "seen": {"ep4_silence": {"count": 1}}, "flags": {"ep4_wait": true}}],
		["ep4_envelope", true, {"week": 40, "seen": {"ep4_silence": {"count": 1}}, "flags": {"ep4_wait": true}}],
		["ep4_envelope", false, {"week": 41, "seen": {"ep4_silence": {"count": 1}}, "flags": {"ep4_wait": true}}],
		["ep4_envelope", false, {"week": 36, "flags": {"ep4_wait": true}}],
		["ep4_bus", true, {"week": 16, "seen": {"ep4_witness": {"count": 1}}}],
		["ep4_bus", true, {"week": 36, "chose": {"ep4_envelope:0": true}}],
		["ep4_bus", false, {"week": 36, "chose": {"ep4_envelope:1": true}}],
		["ep4_goal", true, {"week": 36, "chose": {"ep4_bus:2": true}}],
		["ep4_goal", false, {"week": 36, "chose": {"ep4_bus:0": true}}],
		["story_six_months", false, {"week": 20}],
		["story_six_months", true, {"week": 21, "housing": "studio"}],
		["story_six_months", true, {"week": 24}],
		["story_six_months", false, {"week": 25}],
	]
	for row in cases:
		var context := {"flags": {}, "seen": {}, "chose": {}, "housing": "gosiwon", "job": ""}
		context.merge(row[2], true)
		var requirements: Array = ledger[row[0]].checks[0].require
		var passed := requirements.all(func(q): return DataRegistry._story_clause_met(q, context))
		if passed != row[1]:
			print("FIRST_YEAR_PATH_MISMATCH ", row)
			return false
	print("FIRST_YEAR_PATHS_OK cases=", cases.size())
	return true
