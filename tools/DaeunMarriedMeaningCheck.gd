extends Node
## `daeun_married` means Minjun's own engagement with Daeun. A released Daeun's
## wedding photo (arc_daeun_year3_apart) used to write the same flag, so the
## 2026-11-26 D1 re-measure saw two runs let her go at W85, see her wedding
## photo at W102, then replay Minjun's own engagement/wedding arc with her from
## W155 and end in with_daeun. The photo now has its own receipt, its echo reads
## that receipt, and loading an old polluted save drops the alias.

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_content()
	_check_save_migration()
	_check_invitation_saves()
	_check_wedding_news()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("DAEUN_MARRIED_MEANING_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("DAEUN_MARRIED_MEANING_CHECK_OK content=3 migration=4 timing=departure+photo+memory invitations=13")
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _choice_flags(event_id: String, index: int) -> Array:
	var event: Dictionary = DataRegistry.find_event(event_id)
	var choices: Array = event.get("choices", [])
	if index >= choices.size():
		return []
	return (choices[index] as Dictionary).get("flags", [])


func _check_content() -> void:
	var apart: Dictionary = DataRegistry.find_event("arc_daeun_year3_apart")
	_expect(not apart.is_empty(), "arc_daeun_year3_apart is missing")
	for index in (apart.get("choices", []) as Array).size():
		var flags := _choice_flags("arc_daeun_year3_apart", index)
		_expect("arc_daeun_year3_apart_seen" in flags and not "daeun_married" in flags,
			"Daeun's wedding photo choice %d still claims Minjun married her" % index)
	var echo: Dictionary = DataRegistry.find_event("callback_daeun_married_echo")
	_expect(str((echo.get("conditions", {}) as Dictionary).get("flag", "")) == "arc_daeun_year3_apart_seen",
		"the wedding-photo echo no longer reads the photo receipt")
	var engaged := false
	var proposal: Dictionary = DataRegistry.find_event("arc_daeun_proposal_answer")
	for index in (proposal.get("choices", []) as Array).size():
		if "daeun_married" in _choice_flags("arc_daeun_proposal_answer", index):
			engaged = true
	_expect(engaged, "the proposal no longer records Minjun's engagement")


func _round_trip(flags: Dictionary) -> Dictionary:
	GameState.start_new_game()
	for key in flags.keys():
		GameState.flags[key] = flags[key]
	var save: Dictionary = GameState.serialize().duplicate(true)
	GameState.start_new_game()
	GameState.load_from_dict(save)
	return GameState.flags


func _check_save_migration() -> void:
	var polluted := _round_trip({"daeun_let_her_go": true, "arc_daeun_year3_apart_seen": true,
		"daeun_married": true})
	_expect(not bool(polluted.get("daeun_married", false)) and bool(polluted.get("arc_daeun_year3_apart_seen", false)),
		"a released-Daeun save kept the polluted marriage flag")
	var engaged := _round_trip({"arc_daeun_proposal_seen": true, "daeun_married": true})
	_expect(bool(engaged.get("daeun_married", false)), "a real engagement lost its flag on load")
	var both := _round_trip({"arc_daeun_year3_apart_seen": true, "arc_daeun_proposal_seen": true,
		"daeun_married": true})
	_expect(bool(both.get("daeun_married", false)), "an engagement after the photo lost its flag on load")
	var underway := _round_trip({"arc_daeun_year3_apart_seen": true, "arc_daeun_our_home_seen": true,
		"daeun_married": true})
	_expect(bool(underway.get("daeun_married", false)),
		"a save already inside the married arc was cut mid-chain")

func _check_wedding_news() -> void:
	const VISITS := preload("res://systems/StoryVisits.gd")
	const FACTS := preload("res://systems/StoryFacts.gd")
	const FLOW := preload("res://systems/FullStoryFlow.gd")
	# Only one branch receives the message. The others depend on the last
	# encounter, without a fictional text or an inferred date of departure.
	for row in [
			["daeun_let_her_go", "arc_daeun_ghost", 86],
			["daeun_let_drift", "arc_daeun_05_uncertain", 92],
			["daeun_breakup_begged", "arc_daeun_05_breaking", 92],
			["daeun_breakup_accepted", "arc_daeun_05_breaking", 93]]:
		GameState.start_new_game()
		GameState.flags[row[0]] = true
		FACTS.record(GameState.story_facts, row[1], 0, row[2])
		_expect(not VISITS.daeun_photo_ready(row[2] + 23) and VISITS.daeun_photo_ready(row[2] + 24),
				"photo date after " + row[0])

	GameState.deferred_events = [{"event_id": VISITS.DA_MOVE, "trigger_turn": 102}]
	_expect(not VISITS.daeun_photo_ready(120), "photo overtook a pending text")
	GameState.deferred_events.clear()
	FACTS.record(GameState.story_facts, VISITS.DA_MOVE, 0, 108)
	_expect(not VISITS.daeun_photo_ready(131) and VISITS.daeun_photo_ready(132),
			"photo counted from the reservation, not the delayed text")
	FACTS.record(GameState.story_facts, VISITS.DA_PHOTO, 1, 132)
	GameState.flags["arc_daeun_year3_apart_seen"] = true
	GameState.turn = 143
	_expect(not EventManager.deferred_event_is_eligible(VISITS.DA_PHOTO_ECHO), "early photo memory")
	GameState.turn = 144
	_expect(EventManager.deferred_event_is_eligible(VISITS.DA_PHOTO_ECHO), "lost photo memory")
	FACTS.record(GameState.story_facts, VISITS.DA_PHOTO_ECHO, 1, 144)
	_expect(not EventManager.deferred_event_is_eligible(VISITS.DA_PHOTO_ECHO), "duplicate photo memory")

	for first in [VISITS.DA_STORE_MEMORY, VISITS.DA_CROSSING]:
		var next: String = VISITS.DA_CROSSING if first == VISITS.DA_STORE_MEMORY else VISITS.DA_STORE_MEMORY
		GameState.start_new_game()
		GameState.flags[first + "_seen"] = true
		FACTS.record(GameState.story_facts, first, 1, 194)
		_expect(not VISITS.daeun_recall_ready(next, 201) and VISITS.daeun_recall_ready(next, 202),
				"fifth-year memories collided or one disappeared after " + first)
	GameState.start_new_game()
	GameState.flags["daeun_breakup_accepted"] = true
	_expect(not VISITS.daeun_photo_ready(120) and VISITS.daeun_photo_ready(121), "undated legacy flags")
	GameState.flags[FLOW.STATE_KEY] = {"read_receipts": {"103": [
			{"event_id": VISITS.DA_MOVE, "turn": 103, "choice_index": 0}]}}
	var before := GameState.story_facts.duplicate(true)
	_expect(not VISITS.daeun_photo_ready(126) and VISITS.daeun_photo_ready(127),
			"old message receipt lost")
	_expect(GameState.story_facts == before, "preview invented a date in an older save")


func _check_invitation_saves() -> void:
	GameState.start_new_game()
	GameState.turn = 168
	GameState.apply_cast_effect("daeun", {"met": true, "stage": "close", "affinity": 63})
	GameState.flags["daeun_romance_started"] = true
	var records := preload("res://systems/StoryFacts.gd")
	records.record(GameState.story_facts, "arc_daeun_04b_future", 3, 90)
	records.record(GameState.story_facts, "arc_daeun_year4_together", 0, 162)
	var base: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	for scenario in ["dating", "engaged", "unknown", "friend", "declined", "earlier",
			"bad_index", "future", "blocked", "divorce", "other", "conflict", "absent"]:
		var slot := base.duplicate(true)
		var rows: Dictionary = slot.story_facts.scenes
		match scenario:
			"engaged":
				slot.flags.erase("daeun_romance_started")
				slot.flags.daeun_married = true
				slot.flags.arc_daeun_proposal_seen = true
				records.record(slot.story_facts, "arc_daeun_proposal_answer", 0, 150)
			"unknown": slot.erase("story_facts")
			"friend": rows.arc_daeun_04b_future.choice = 0
			"declined": rows.arc_daeun_year4_together.choice = 1
			"earlier": rows.arc_daeun_year4_together.last_week = 82
			"bad_index": rows.arc_daeun_04b_future.choice = 3.5
			"future": rows.arc_daeun_year4_together.last_week = 170
			"blocked": slot.flags.daeun_romance_blocked = true
			"divorce": slot.flags.daeun_divorced = true
			"other": slot.cast.jiyeon.stage = "lover"
			"conflict": slot.flags.jiyeon_romance_started = true
			"absent": slot.cast.daeun.met = false
		var wanted := "lover" if scenario in ["dating", "engaged"] else "close"
		GameState.load_from_dict(slot)
		_expect(slot.cast.daeun.stage == "close", "changed input slot " + scenario)
		_expect(GameState.get_cast_stage("daeun") == wanted and GameState.get_cast_affinity("daeun") == 63,
			"bad restored invitation " + scenario)
		GameState.load_from_dict(GameState.serialize().duplicate(true))
		_expect(GameState.get_cast_stage("daeun") == wanted, "unstable reload " + scenario)
