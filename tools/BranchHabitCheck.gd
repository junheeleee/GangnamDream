extends Node
## ORDER-834 B2.5 regression: free-week habit visits. An activity calls only
## after the player entered it, comes back on the next free week after a week
## the player went (at most twice in a row, then a rest; at most six calls a story year) and waits after a refusal, turns habitual after enough visits,
## stays quiet in mourning/finale weeks, honors the quit flags and the holding
## premise, rotates between activities, survives a JSON save, and every habit
## scene's "go" choice really opens its minigame or a real trade.

const HABIT := preload("res://systems/BranchHabit.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_ledger_and_sources()
	_check_entry_and_cadence()
	_check_two_declines()
	_check_habitual_variant()
	_check_description_cycles()
	_check_shuttle_revisit()
	_check_shuttle_window()
	_check_return_openings()
	_check_year_three_journal()
	_check_rest_quit_and_holding()
	_check_rotation()
	_check_streak_cap()
	_check_yearly_cap()
	_check_json_round_trip()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("BRANCH_HABIT_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("BRANCH_HABIT_CHECK_OK activities=%d events=%d cadence=3 streak=1 yearly=1 habitual=1 rest=1 quit=1 holding=1 rotation=1 json=1 cycle_events=8 cycle_bodies=42 cycle_languages=5" % [
		(HABIT.ledger().get("activities", []) as Array).size(), HABIT.HABIT_EVENT_IDS.size()])
	get_tree().quit(0)


func _check_description_cycles() -> void:
	var story := preload("res://scenes/StoryMode.gd").new()
	var old_language := LocaleManager.language
	var old_flags: Dictionary = GameState.flags
	var old_log: Array = GameState.event_log
	var old_facts: Dictionary = GameState.story_facts
	var old_week: int = GameState.turn
	GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL}}
	GameState.event_log = []
	var expected_sizes := {
		"habit_race_saturday": 6, "habit_race_regular": 6,
		"habit_portfolio_check": 4, "habit_portfolio_regular": 6,
		"habit_holdem_night": 4, "habit_holdem_regular": 4,
		"habit_casino_trip": 6, "habit_casino_regular": 6,
	}
	_expect(expected_sizes.size() == HABIT.HABIT_EVENT_IDS.size(), "missing habit cycle case")
	var seen := {}
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		for id: String in HABIT.HABIT_EVENT_IDS:
			var event: Dictionary = DataRegistry.find_event(id)
			var bodies: Array = [event.description]
			bodies.append_array(event.get("description_cycle", []))
			_expect(bodies.size() == expected_sizes.get(id, 0), lang + " missing cycle " + id)
			if bodies.size() != expected_sizes.get(id, 0):
				continue
			for body: String in bodies:
				_expect(not seen.has(body) and not body.strip_edges().is_empty(), lang + " reused body " + id)
				seen[body] = true
			story._current = event
			GameState.story_facts = {}
			for n in range(bodies.size() + 1):
				GameState.turn = 62 + n * 3
				var expected: String = story._fmt(bodies[n % bodies.size()])
				if id == FLOW.TRADING_SESSION.REGULAR:
					expected += "\n\n" + FLOW.TRADING_SESSION.regular_opening()
				var before := GameState.story_facts.duplicate(true)
				for repaint in range(2):
					_expect(story._resolved_story_description(event) == expected,
						"%s %s body %d repaint %d" % [lang, id, n, repaint])
				_expect(GameState.story_facts == before, "render changed visit count")
				if id == "habit_race_regular":
					var opening: String = story._story_paragraph_backgrounds()[0]
					_expect(opening == event.paragraph_backgrounds[0 if n % bodies.size() == 0 else 1],
						"train opening showed the room")
				var matches: Array = story._live_gallery_selector_matches(event)
				# Simulate a committed choice followed by a disk round trip with
				# no recent log left. Redisplaying the result is the same visit.
				GameState.record_scene_fact(id, n % 2)
				GameState.story_facts = GameState.STORY_FACTS.from_save(
					JSON.parse_string(JSON.stringify({"story_facts": GameState.story_facts})))
				_expect(story._resolved_story_description(event) == expected, "resumed result skipped a body")
				story._gallery_replay_snapshot = {"selector_matches": {id: matches}}
				story._read_only_replay = true
				GameState.turn += 1
				_expect(story._resolved_story_description(event) == story._fmt(bodies[n % bodies.size()]),
					"replay borrowed the live count or holding")
				story._read_only_replay = false
			var legacy := [_log(id, 12, 1), _log("elsewhere", 13, 0), _log(id, 16, 0)]
			_expect(HABIT.description_slot(event, {}, legacy, 16) == 1, "counted current result")
			_expect(HABIT.description_slot(event, {}, legacy, 18) == 2, "legacy choices lost")
			_expect(HABIT.description_slot(event, GameState.story_facts, legacy, 100) == 1,
				"double-counted recent history")
			var mixed := DataRegistry._merge_event_overlay(event, {"description": "Translated"})
			_expect(not mixed.has("description_cycle"), "partial translation mixed languages")
			var corrupt := DataRegistry._merge_event_overlay(event, {"description_cycle": ["wrong length"]})
			_expect(not corrupt.has("description_cycle"), "translation changed the cycle length")
		# A known shuttle outcome still wins over a verified third visit.
		GameState.story_facts = {"scenes": {"habit_casino_trip": {"count": 2, "last_week": 60}}}
		GameState.event_log = [_log("habit_casino_trip", 60, 0)]
		var shuttle: Dictionary = DataRegistry.find_event("habit_casino_trip")
		story._current = shuttle
		_expect(story._resolved_story_description(shuttle) == story._fmt(shuttle.description_if_known.shuttle_last_entered),
			"cycle replaced a known shuttle outcome")
		GameState.event_log = []
	GameState.flags = old_flags
	GameState.story_facts = old_facts
	GameState.event_log = old_log
	GameState.turn = old_week
	LocaleManager.set_language(old_language)
	story.free()


func _check_return_openings() -> void:
	var film := preload("res://systems/YearOneFilm.gd")
	var source := "Opening\n\nNext"
	for id: String in ["habit_casino_regular", "habit_casino_trip", "habit_holdem_night", "habit_race_regular"]:
		var entered := [_log(id, 80, 0)]
		var text: String = film.with_last_weeks_visit(id, source, 81, entered)
		_expect(text != source and text.ends_with("\n\nNext"), id + ": change only the repeat opening")
		for history in [[], [_log(id, 80, 1)], [_log(id, 79, 0)], [_log("elsewhere", 80, 0)]]:
			_expect(film.with_last_weeks_visit(id, source, 81, history) == source, id + ": unearned visit")
		_expect(film.with_last_weeks_visit(id, source, 30, [_log(id, 29, 0)]) == source,
			id + ": first-year scene changed")


func _check_year_three_journal() -> void:
	var journal := preload("res://systems/YearThreeChoices.gd")
	var choice := {"event_id": "habit_race_regular", "choice_index": 1, "applied_sequence": 174}
	var state := {"read_receipts": {"139": [choice]}, "activity_receipts": {}}
	var free := {"turn": 139, "after_choice": 173, "after_story_visit": false, "venue": "race", "rounds": 1}
	_expect(journal._last_gambling_action(state, free) == "turned", "a bet before the return train is earlier")
	free.after_choice = 174
	_expect(journal._last_gambling_action(state, JSON.parse_string(JSON.stringify(free))) == "ticket",
		"revisiting after the return train must survive a save")
	free.rounds = 0
	_expect(journal._last_gambling_action(state, free) == "watched", "opening the track does not buy a ticket")
	choice.choice_index = 0
	state.activity_receipts["139"] = {"source_event_id": choice.event_id, "status": "closed", "rounds": 1}
	_expect(journal._last_gambling_action(state, free) == "ticket", "story wager followed the free visit")
	free.after_story_visit = true
	_expect(journal._last_gambling_action(state, free) == "watched", "free visit followed the story wager")
	_expect(journal._last_gambling_action(state, {}) == "ticket", "older story settlement still has a ticket")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _always(_event_id: String) -> bool:
	return true


func _log(event_id: String, turn: int, choice_index: int) -> Dictionary:
	return {"event_id": event_id, "turn": turn, "choice_index": choice_index}


func _check_ledger_and_sources() -> void:
	var ledger_ids: Array = []
	# ORDER-839 T1: the portfolio habit's go choice opens the trading board
	# (FullStoryFlow activity trading_floor) instead of trading in the scene.
	var open_flags := {"racetrack": "open_racetrack_after_story", "holdem": "open_holdem_after_story",
		"jeongseon_casino": "open_casino_after_story", "portfolio": "open_trading_after_story"}
	var flow_activity := {"portfolio": "trading_floor"}
	for raw in HABIT.ledger().get("activities", []):
		var activity: Dictionary = raw
		var activity_id := str(activity.get("id", ""))
		for raw_event in activity.get("events", []):
			var row: Dictionary = raw_event
			var event_id := str(row.get("event_id", ""))
			ledger_ids.append(event_id)
			var event: Dictionary = DataRegistry.find_event(event_id)
			var choices: Array = event.get("choices", [])
			_expect(not event.is_empty() and choices.size() >= 2,
				"habit scene missing or without a refusal: " + event_id)
			_expect(int((event.get("conditions", {}) as Dictionary).get("min_turn", 0)) >= 9999,
				"habit scene leaked into the random pool: " + event_id)
			var go: Array = row.get("go", [])
			_expect(not go.is_empty() and go.size() < choices.size(),
				"habit scene has no way to go or no way to refuse: " + event_id)
			for index in go:
				_expect(int(index) >= 0 and int(index) < choices.size(),
					"habit go index out of range: %s %s" % [event_id, str(index)])
				if choices.is_empty() or int(index) >= choices.size():
					continue
				var choice: Dictionary = choices[int(index)]
				if open_flags.has(activity_id):
					_expect((choice.get("flags", []) as Array).has(open_flags[activity_id]),
						"habit go choice does not open its minigame: " + event_id)
					var listed := false
					for pair in FLOW.ACTIVITY_SOURCES.get(str(flow_activity.get(activity_id, activity_id)), []):
						if str(pair[0]) == event_id and int(pair[1]) == int(index):
							listed = true
					_expect(listed, "habit go choice is not a valid activity source: " + event_id)
				else:
					_expect(false, "habit activity without an opening flag: " + activity_id)
	var sorted_ledger := ledger_ids.duplicate()
	sorted_ledger.sort()
	var sorted_allowed: Array = HABIT.HABIT_EVENT_IDS.duplicate()
	sorted_allowed.sort()
	_expect(sorted_ledger == sorted_allowed, "habit ledger and the engine allow-list differ")
	_expect(HABIT.take_scene({"racetrack_visited": true}, 30, false, [], _always,
		{"activities": [{"id": "racetrack", "requires_any": ["racetrack_visited"],
			"events": [{"event_id": "not_a_habit_scene", "go": [0]}]}]}) == "",
		"the engine played a scene outside its allow-list")


func _check_entry_and_cadence() -> void:
	_expect(HABIT.take_scene({}, 30, false, [], _always) == "",
		"a habit called before the player entered anything")
	var flags := {"racetrack_visited": true}
	_expect(HABIT.take_scene(flags, 30, false, [], _always) == "habit_race_saturday",
		"the track did not call after the first visit")
	_expect(HABIT.take_scene(flags, 30, false, [_log("habit_race_saturday", 30, 0)], _always) == "",
		"the same week offered a second habit scene")
	var went_log := [_log("habit_race_saturday", 30, 0)]
	_expect(HABIT.take_scene(flags, 31, false, went_log, _always) == "",
		"year one repeated the same track invitation in consecutive weeks")
	_expect(HABIT.take_scene(flags, 32, false, went_log, _always) == "habit_race_saturday",
		"the track did not return after a quiet week")
	_expect(HABIT.visits(flags, "racetrack") == 1, "a week the player went was not counted")
	var skipped_log := went_log + [_log("habit_race_saturday", 32, 1)]
	var quiet := true
	for turn in range(33, 36):
		if HABIT.take_scene(flags, turn, false, skipped_log, _always) != "":
			quiet = false
	_expect(quiet, "a refusal did not buy quiet weeks")
	_expect(HABIT.take_scene(flags, 36, false, skipped_log, _always) == "habit_race_saturday",
		"the track did not call again after the quiet weeks")
	_expect(HABIT.visits(flags, "racetrack") == 1, "a refusal was counted as a visit")


func _check_two_declines() -> void:
	var id := "habit_race_saturday"
	var flags := {"racetrack_visited": true}
	flags[FLOW.STATE_KEY] = {"read_receipts": {"54": [_log(id, 54, 1)], "59": [_log(id, 59, 1)]}}
	var restored: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(HABIT.take_scene(restored, 103, false, [], _always) == "", "old receipts lost two refusals")
	var settlement := preload("res://systems/GambleSettlement.gd")
	settlement.close_free_visit(restored, 103, "race", 1, 0, 0)
	restored = JSON.parse_string(JSON.stringify(restored))
	_expect(HABIT.take_scene(restored, 109, false, [], _always) == id, "voluntary spectator visit did not reopen invitations")
	_expect(HABIT.race_history(restored, 109, []).last == "watch", "spectator got a betting memory")
	settlement.close_free_visit(restored, 109, "race", 1, 1, -1000)
	_expect(HABIT.race_history(restored, 110, []).last == "bet", "lost real ticket")
	settlement.close_free_visit(restored, 109, "race", 2, 0, 0)
	_expect(HABIT.race_history(restored, 110, []).last == "watch", "last visit borrowed the earlier bet")
	restored[FLOW.STATE_KEY].read_receipts["109"] = [_log(id, 109, 1)]
	_expect(int(HABIT.race_history(restored, 110, []).declines) == 1, "visit preceding refusal cleared it")
	settlement.close_free_visit(restored, 109, "race", 3, 0, 0)
	_expect(int(HABIT.race_history(restored, 110, []).declines) == 0, "return after refusal did not reset it")

	restored[FLOW.STATE_KEY]["activity_receipts"] = {"109": {"activity_id": "racetrack", "status": "closed", "rounds": 1, "net": -1500}}
	_expect(HABIT.race_history(restored, 110, []).get("net") == -1500, "scheduled race followed the free visit")
	settlement.close_free_visit(restored, 109, "race", 4, 0, 0)
	_expect(HABIT.race_history(restored, 110, []).last == "watch", "free spectator visit followed the scheduled bet")


func _check_habitual_variant() -> void:
	var flags := {"holdem_visited": true}
	var log: Array = []
	var seen: Array = []
	for turn in [60, 61, 64, 65, 68, 69]:
		var scene := HABIT.take_scene(flags, turn, false, log, _always)
		seen.append(scene)
		log.append(_log(scene, turn, 0))
	_expect(seen.slice(0, 4).all(func(id): return id == "habit_holdem_night"),
		"the first hold'em visits did not use the first variant: %s" % str(seen))
	_expect(seen[4] == "habit_holdem_regular" and seen[5] == "habit_holdem_regular",
		"four visits did not turn the call habitual: %s" % str(seen))


func _check_shuttle_window() -> void:
	var story := preload("res://scenes/StoryMode.gd").new()
	story._shuttle_window = Control.new()
	story.add_child(story._shuttle_window)
	for id: String in ["habit_casino_trip", "habit_casino_regular"]:
		story._current = {"id": id}
		story._pending_after_result = false
		story._sync_shuttle_window(0)
		_expect(story._shuttle_window.visible, id + ": lost shuttle window on the road")
		story._sync_shuttle_window(1)
		_expect(not story._shuttle_window.visible, id + ": window still visible at arrival")
		story._pending_after_result = true
		story._sync_shuttle_window(0)
		_expect(not story._shuttle_window.visible, id + ": window returned after choice")
	story.free()


func _check_shuttle_revisit() -> void:
	var story := preload("res://scenes/StoryMode.gd").new()
	var previous_log := GameState.event_log
	var previous_turn: int = GameState.turn
	var previous_language := LocaleManager.language
	var shuttle := "habit_casino_trip"
	var entered := _log(shuttle, 135, 0)
	var waited := _log(shuttle, 79, 1)
	GameState.turn = 149
	for locale in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(locale)
		var event: Dictionary = DataRegistry.find_event(shuttle)
		var variants: Dictionary = event.get("description_if_known", {})
		story._current = event
		for case in [
			[[], ""],
			[[_log("habit_casino_regular", 145, 0)], ""],
			[[waited, _log(shuttle, 149, 0)], "shuttle_last_waited"],
			[[entered, waited], "shuttle_last_entered"],
			[[entered, _log(shuttle, 148, 1)], "shuttle_last_waited"],
			[[entered, {"event_id": shuttle, "turn": 148}], ""],
			[[entered, _log(shuttle, 135, 1)], ""],
		]:
			# Round-trip through the JSON form used by disk saves.
			GameState.event_log = JSON.parse_string(JSON.stringify(case[0]))
			var key: String = case[1]
			var expected: String = event["description"] if key.is_empty() else variants.get(key, "")
			_expect(not expected.is_empty() and story._resolved_story_description(event) == story._fmt(expected),
				"shuttle introduction did not match the prior receipt: %s %s %s" % [locale, case[0], key])
	GameState.event_log = [waited]
	var record: Dictionary = DataRegistry.find_event(shuttle)
	var matches: Array = story._live_gallery_selector_matches(record)
	_expect(matches.has("shuttle_last_waited") and not matches.has("shuttle_last_entered"),
		"snapshot did not capture the previous shuttle choice")
	story._gallery_replay_snapshot = {"selector_matches": {shuttle: matches}}
	story._read_only_replay = true
	GameState.event_log = [entered]
	_expect(story._resolved_story_description(record) == story._fmt(record.description_if_known.shuttle_last_waited),
		"replay changed its shuttle memory with the live run")
	story._read_only_replay = false
	# A disk save may keep 100 newer, unrelated rows. Only a verified
	# applied tuple outside that retained suffix can recover the old choice.
	var previous_flags: Dictionary = GameState.flags
	var previous_count: int = GameState.events_seen
	GameState.event_log = []
	for index in range(FLOW.SAVED_EVENT_LOG_LIMIT):
		GameState.event_log.append(_log("habit_race_saturday", 140, 0))
	GameState.events_seen = GameState.event_log.size() + 1
	var receipt := entered.duplicate()
	receipt.merge({"expression": false, "applied_sequence": 1, "applied_tuple": entered.duplicate()})
	GameState.flags = {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL, "last_completed_turn": 148,
		"read_receipts": {"135": [receipt]}}}
	_expect(story._last_shuttle_selector() == "shuttle_last_entered", "lost the verified pre-save shuttle choice")
	receipt["applied_tuple"]["choice_index"] = 1
	_expect(story._last_shuttle_selector().is_empty(), "accepted a conflicting pre-save shuttle choice")
	GameState.flags = previous_flags
	GameState.events_seen = previous_count
	LocaleManager.set_language(previous_language)
	GameState.event_log = previous_log
	GameState.turn = previous_turn
	story.free()


func _check_rest_quit_and_holding() -> void:
	_expect(HABIT.take_scene({"racetrack_visited": true}, 190, false, [], _always) == ""
			and HABIT.take_scene({"racetrack_visited": true}, 239, false, [], _always) == "",
		"a habit called during mourning or the finale")
	_expect(HABIT.take_scene({"holdem_visited": true, "holdem_quit": true}, 70, false, [], _always) == "",
		"hold'em called after the player quit")
	var invest := {"investment_lesson_1": true}
	var learner := invest.duplicate()
	var offer := HABIT.take_scene(learner, 40, false, [], _always)
	_expect(offer == "habit_portfolio_check", "a learner with only cash missed the first account visit")
	var declined := [_log(offer, 40, 1)]
	_expect(HABIT.take_scene(learner, 41, false, declined, _always).is_empty(),
		"declining the first visit offered the account again immediately")
	_expect(HABIT.take_scene(learner, 44, false, declined, _always) == "habit_portfolio_check",
		"declining once permanently blocked a cash-only learner")
	_expect(HABIT.take_scene(invest, 40, true, [], _always) == "habit_portfolio_check",
		"the account did not call with a holding")

	var book_reader := {"investment_lesson_1": true, "arc_ch1_invest_chart_seen": true}
	_expect(HABIT.take_scene(book_reader.duplicate(), 40, false, [], _always) == "habit_portfolio_check",
		"the first chart did not let a book-first learner open the account without a holding")
	_expect(HABIT.take_scene({"arc_ch1_invest_chart_seen": true}, 40, false, [], _always).is_empty(),
		"the chart opened a portfolio habit without an investment route")
	book_reader[HABIT.TRADING_APP_DELETED_FLAG] = true
	book_reader["trading_board_opened"] = true
	_expect(HABIT.take_scene(book_reader.duplicate(), 40, false, [], _always).is_empty()
			and HABIT.take_scene(book_reader, 40, true, [], _always).is_empty(),
		"reading the chart overrode deleting the trading app")


func _check_rotation() -> void:
	var flags := {"racetrack_visited": true, "holdem_visited": true}
	var first := HABIT.take_scene(flags, 80, false, [], _always)
	var second := HABIT.take_scene(flags, 81, false, [_log(first, 80, 1)], _always)
	_expect(first == "habit_race_saturday" and second == "habit_holdem_night",
		"two open activities did not take turns: %s, %s" % [first, second])


func _check_streak_cap() -> void:
	# The shared two-in-a-row cap. (The portfolio habit waits four weeks after a
	# visit since ORDER-839 T1; TradingFloorFullStoryCheck owns that gap.)
	var flags := {"racetrack_visited": true}
	var log: Array = []
	var seen: Array = []
	for turn in range(122, 130):
		var scene := HABIT.take_scene(flags, turn, true, log, _always)
		seen.append(scene)
		if not scene.is_empty():
			log.append(_log(scene, turn, 0))
	var played: Array = seen.map(func(id): return 0 if str(id).is_empty() else 1)
	_expect(played == [1, 1, 0, 0, 1, 1, 0, 0],
		"the same habit ran more than twice in a row or the rest was wrong: %s" % str(seen))
	var ledger_week := HABIT.take_scene({"racetrack_visited": true}, 140, false,
		[_log("habit_race_saturday", 139, 0)], _always)
	_expect(ledger_week.is_empty(), "a recent race should leave the year-three ledger evening free")
	var skipped := {"racetrack_visited": true}
	HABIT.take_scene(skipped, 30, false, [], _always)
	HABIT.take_scene(skipped, 31, false, [_log("habit_race_saturday", 30, 0)], _always)
	var after_gap := HABIT.take_scene(skipped, 36, false,
		[_log("habit_race_saturday", 30, 0), _log("habit_race_saturday", 31, 0)], _always)
	var state: Dictionary = skipped[HABIT.STATE_FLAG]
	_expect(after_gap == "habit_race_saturday"
			and int(((state["offers"] as Dictionary)["racetrack"] as Dictionary)["streak"]) == 1,
		"a call after a long quiet stretch did not start a new streak")


func _check_yearly_cap() -> void:
	var flags := {"racetrack_visited": true}
	var log: Array = []
	var calls: Array = []
	# Year 2 is turns 49-96. Going every free week with the streak rest gives
	# far more than six chances; only six may call.
	for turn in range(49, 97):
		var scene := HABIT.take_scene(flags, turn, false, log, _always)
		if not scene.is_empty():
			calls.append(turn)
			log.append(_log(scene, turn, 0))
	_expect(calls.size() == 6, "a habit called %d times in one story year: %s" % [calls.size(), str(calls)])
	_expect(HABIT.take_scene(flags, 97, false, log, _always) == "habit_race_regular",
		"the habit did not call again in the next story year")


func _check_json_round_trip() -> void:
	var flags := {"racetrack_visited": true}
	HABIT.take_scene(flags, 50, false, [], _always)
	HABIT.take_scene(flags, 51, false, [_log("habit_race_saturday", 50, 0)], _always)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(HABIT.visits(restored, "racetrack") == 1, "visits did not survive a JSON save")
	_expect(HABIT.take_scene(restored, 51, false, [], _always) == "",
		"a JSON save let the same week offer twice")
	_expect(HABIT.take_scene(restored, 52, false, [_log("habit_race_saturday", 51, 0)], _always) == "",
		"a JSON save lost the streak rest")
	_expect(HABIT.take_scene(restored, 54, false, [_log("habit_race_saturday", 51, 0)], _always)
			== "habit_race_saturday",
		"a JSON save lost the go cadence")
