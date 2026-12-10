extends Node

const FACTS = preload("res://systems/StoryFacts.gd")

func _ready() -> void:
	await get_tree().process_frame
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
