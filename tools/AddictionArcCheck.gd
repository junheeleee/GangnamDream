extends Node
## ORDER-834 B2.6 regression: addiction ends in a scene the player answers, not
## a number. The rock bottom comes first at 70, never twice; asking for help
## walks the recovery arc with its authored gaps (one week, a month, a month);
## a relapse or "one more hand" leaves the arc; mourning/finale weeks stay quiet;
## recovery locks the gambling habit calls until a relapse; the father-passed
## run gets the mother's variant and every father-passed variant clears the
## living-father gate (QA 2026-11-27: the variant had copied that gate and the
## rock bottom soft-locked after the father's death); and outside the full story
## addiction 90 still ends the run exactly as before.

const ARC := preload("res://systems/AddictionArc.gd")
const HABIT := preload("res://systems/BranchHabit.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_rock_bottom()
	_check_wager_receipts()
	_check_recovery_steps()
	_check_exits_and_rest()
	_check_habit_lock()
	_check_father_variant()
	_check_legacy_game_over()
	_check_story_fatal_guard()
	var sfx_enabled: bool = AudioManager.sfx_enabled
	AudioManager.sfx_enabled = false
	_check_mirror_partner()
	AudioManager.sfx_enabled = sfx_enabled
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	if not _failures.is_empty():
		for failure in _failures:
			push_error("ADDICTION_ARC_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("ADDICTION_ARC_CHECK_OK bottom=3 recovery=4 exits=3 habit_lock=2 father_variant=%d legacy=1" % (1 + EventManager.FATHER_PASSED_EVENT_VARIANTS.size()))
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _open(_event_id: String) -> bool:
	return true


func _check_wager_receipts() -> void:
	var initial: Dictionary = GameState.serialize().duplicate(true)
	var year_four := preload("res://systems/YearFourChoices.gd")
	for id in year_four.BOTTOM:
		var event: Dictionary = DataRegistry.find_event(id)
		var choice: Dictionary = event.choices[2]
		for cash in [20_058_593, 12_345, 0]:
			GameState.call("_restore_serialized_snapshot_exact", initial)
			GameState.turn = 179
			GameState.money = cash
			var amount := mini(cash, 500_000)
			_expect(GameState.choice_available(event, choice) == (amount > 0), "zero-cash wager gate")
			_expect(GameState.apply_choice(event, choice) == (amount > 0), "wager commit gate")
			_expect(GameState.money == cash - amount, "declared stake and debit differ")
			if amount > 0:
				var entry: Dictionary = GameState.event_log.back()
				_expect(entry.get("wager", {}) == {"stake": amount, "remaining": cash - amount}, "wrong wager receipt")
				_expect(LocaleManager.format_whole_won(amount) in entry.choice, "missing quoted stake")
				_expect(year_four.wager_result(amount, cash - amount) == entry.result, "receipt and story disagree")
	GameState.call("_restore_serialized_snapshot_exact", initial)


func _check_rock_bottom() -> void:
	_expect(ARC.take_scene({}, 40, 69, _open) == "", "the rock bottom came before 70")
	var flags := {}
	_expect(ARC.take_scene(flags, 40, 70, _open) == "gambling_rock_bottom",
		"addiction 70 did not bring the rock bottom")
	_expect(ARC.take_scene(flags, 40, 75, _open) == "", "the same week offered a second addiction scene")
	_expect(ARC.take_scene({"hit_rock_bottom": true}, 60, 95, _open) == "",
		"the rock bottom came twice")


func _check_recovery_steps() -> void:
	var flags := {"hit_rock_bottom": true, "in_recovery_started": true}
	flags[ARC.STATE_FLAG] = {"last_turn": 40}
	_expect(ARC.take_scene(flags, 41, 50, _open) == "recovery_first_week",
		"asking for help did not lead to the first week")
	flags["recovery_week_passed"] = true
	flags["recovery_holding"] = true
	_expect(ARC.take_scene(flags, 44, 38, _open) == "", "the relapse test came before a month")
	_expect(ARC.take_scene(flags, 45, 38, _open) == "recovery_relapse_test",
		"the relapse test did not come a month on")
	flags["relapse_tested"] = true
	flags["recovery_proven"] = true
	_expect(ARC.take_scene(flags, 49, 23, _open) == "recovery_one_month_clean",
		"the month-clean calendar did not follow")


func _check_exits_and_rest() -> void:
	var deeper := {"hit_rock_bottom": true, "chose_deeper": true}
	_expect(ARC.take_scene(deeper, 70, 85, _open) == "", "one more hand still walked the recovery arc")
	var relapsed := {"hit_rock_bottom": true, "in_recovery_started": true, "recovery_week_passed": true,
		"recovery_holding": true, "relapse_tested": true, "relapsed": true}
	_expect(ARC.take_scene(relapsed, 90, 70, _open) == "", "a relapse still reached the month-clean scene")
	_expect(ARC.take_scene({}, 190, 80, _open) == "", "the rock bottom interrupted mourning")


func _check_habit_lock() -> void:
	var recovering := {"racetrack_visited": true, "in_recovery_started": true}
	_expect(HABIT.take_scene(recovering, 60, false, [], _open) == "",
		"the track called during recovery")
	var relapsed := {"racetrack_visited": true, "in_recovery_started": true,
		"recovery_holding": true, "relapsed": true}
	_expect(HABIT.take_scene(relapsed, 60, false, [], _open) == "habit_race_saturday",
		"a relapse did not reopen the track's call")


func _check_father_variant() -> void:
	# The confession test reads the Korean source; the saved language (English
	# by default) would otherwise swap in the EN overlay.
	var saved_language := str(LocaleManager.language)
	LocaleManager.set_language("ko")
	var variant_id := str(EventManager.FATHER_PASSED_EVENT_VARIANTS.get("gambling_rock_bottom", ""))
	var base: Dictionary = DataRegistry.find_event("gambling_rock_bottom")
	var variant: Dictionary = DataRegistry.find_event(variant_id)
	var base_choices: Array = base.get("choices", [])
	var variant_choices: Array = variant.get("choices", [])
	_expect(not variant.is_empty() and variant_choices.size() == base_choices.size()
			and str((variant_choices[1] as Dictionary).get("text", "")).contains("어머니")
			and not str((variant_choices[1] as Dictionary).get("result_text", "")).contains("아버지에게 전화")
			and (variant_choices[1] as Dictionary).get("flags", []) == (base_choices[1] as Dictionary).get("flags", []),
		"the father-passed rock bottom does not confess to the mother with the same consequences")
	LocaleManager.set_language(saved_language)
	var saved_passed: Variant = GameState.flags.get("father_passed", null)
	GameState.flags["father_passed"] = true
	for source_id in EventManager.FATHER_PASSED_EVENT_VARIANTS:
		var passed_id := str(EventManager.FATHER_PASSED_EVENT_VARIANTS[source_id])
		_expect(EventManager.call("_event_passes_hard_state_contracts", DataRegistry.find_event(passed_id)),
			"a father-passed variant still requires a living father: %s" % passed_id)
	if saved_passed == null:
		GameState.flags.erase("father_passed")
	else:
		GameState.flags["father_passed"] = saved_passed


func _check_legacy_game_over() -> void:
	var saved: Dictionary = GameState.serialize().duplicate(true)
	GameState.is_game_over = false
	GameState.addiction_tendency = 92
	GameState.flags.erase("chose_deeper")
	GameState.flags.erase("relapsed")
	GameState.check_game_over()
	_expect(GameState.is_game_over, "outside the full story addiction 90 no longer ended the run")
	GameState.call("_restore_serialized_snapshot_exact", saved)
	GameState.is_game_over = false

func _check_story_fatal_guard() -> void:
	var saved: Dictionary = GameState.serialize().duplicate(true)
	var story: Control = load("res://scenes/StoryMode.gd").new()
	var flow = load("res://systems/FullStoryFlow.gd")
	GameState.flags[flow.STATE_KEY] = {"profile": flow.PROFILE_FULL}
	GameState.is_game_over = false
	GameState.health = 94
	GameState.mental = 95
	GameState.money = 8_880_865.0
	GameState.addiction_tendency = 93
	GameState.flags.erase("chose_deeper")
	GameState.flags.erase("relapsed")
	_expect(not story.call("_story_has_pending_fatal_state"), "W150 story skipped before the actual addiction choice")
	for decision in ["chose_deeper", "relapsed"]:
		GameState.flags[decision] = true
		_expect(story.call("_story_has_pending_fatal_state"), "signed addiction ending did not hold follow-ups")
		GameState.check_game_over()
		_expect(GameState.is_game_over, "canonical addiction ending did not fire for "+decision)
		GameState.is_game_over = false
		GameState.flags.erase(decision)
	story.free()
	GameState.call("_restore_serialized_snapshot_exact", saved)


# A gambling night reaches a partner through a relationship the player made.
# Replaying it later uses the witness saved at the time, including no witness.
func _check_mirror_partner() -> void:
	var saved: Dictionary = GameState.serialize().duplicate(true)
	var lang: String = LocaleManager.language
	var stage: Control = load("res://scenes/StoryMode.gd").new()
	var played := 0
	for locale in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(locale)
		var event: Dictionary = DataRegistry.find_event("drama_addiction_mirror")
		var memories: Dictionary = event.get("description_memory_if_known", {})
		_expect(memories.size() == 2, "missing partner voices in " + locale)
		for scenario in ["alone", "friends", "daeun", "jiyeon", "apart_d", "apart_j", "both", "busan", "no_contact"]:
			GameState.start_new_game()
			GameState.flags.clear()
			GameState.cast.clear()
			if scenario in ["daeun", "apart_d", "both", "friends"]:
				var first: Dictionary = DataRegistry.find_event("arc_daeun_04b_future")
				GameState.apply_choice(first, first.choices[0 if scenario == "friends" else 3])
			if scenario in ["jiyeon", "apart_j", "both", "busan", "no_contact"]:
				GameState.apply_cast_effect("jiyeon", {"met": true})
				var store: Dictionary = DataRegistry.find_event("arc_jiyeon_02_store")
				GameState.apply_choice(store, store.choices[0 if scenario == "no_contact" else 1])
				var truth: Dictionary = DataRegistry.find_event("arc_jiyeon_truth_moment")
				GameState.apply_choice(truth, truth.choices[0])
			if scenario == "busan":
				GameState.flags["arc_y3_jiyeon_departure_seen"] = true
				GameState.turn = 160
			if scenario == "apart_d":
				var goodbye: Dictionary = DataRegistry.find_event("arc_daeun_ghost")
				GameState.apply_choice(goodbye, goodbye.choices[0])
			if scenario == "apart_j":
				var goodbye: Dictionary = DataRegistry.find_event("arc_jiyeon_year4_seoul")
				GameState.apply_choice(goodbye, goodbye.choices[1])
			stage.set("_current", event)
			stage.set("_read_only_replay", false)
			var rendered: String = stage.call("_resolved_story_description", event)
			var selectors: Array = stage.call("_live_gallery_selector_matches", event)
			for id in ["daeun", "jiyeon"]:
				var key: String = "gambling_partner:" + id
				var line: String = memories.get(key, "")
				_expect(not line.is_empty() and rendered.contains(line) == (id == scenario)
					and selectors.has(key) == (id == scenario), "mirror witness " + locale + "/" + scenario)
			GameState.cast.clear()
			GameState.flags.clear()
			stage.set("_read_only_replay", true)
			stage.set("_gallery_replay_snapshot", {"selector_matches": {event.id: selectors}})
			_expect(rendered == stage.call("_resolved_story_description", event), "mirror replay changed " + locale + "/" + scenario)
			played += 1
		_check_daeun_invitations(stage, event, locale)
	stage.free()
	GameState.call("_restore_serialized_snapshot_exact", saved)
	LocaleManager.set_language(lang)
	print("ADDICTION_MIRROR_ROUTE cases=%d locales=5 invitations=105" % played)


func _check_daeun_invitations(stage: Control, mirror: Dictionary, locale: String) -> void:
	var weeks := {"arc_daeun_05_together": 98, "arc_daeun_year3_together": 102, "arc_daeun_year4_together": 162}
	var first: Dictionary = DataRegistry.find_event("arc_daeun_04b_future")
	var goodbye: Dictionary = DataRegistry.find_event("arc_daeun_ghost")
	var key := "gambling_partner:daeun"
	for id in weeks:
		var invitation: Dictionary = DataRegistry.find_event(id)
		for index in invitation.choices.size():
			var choice: Dictionary = invitation.choices[index]
			var original := choice.duplicate(true)
			for path in ["lover", "friend", "apart"]:
				GameState.start_new_game()
				GameState.flags.clear()
				GameState.cast.clear()
				GameState.turn = 90
				GameState.apply_choice(first, first.choices[0 if path == "friend" else 3])
				if path == "apart":
					GameState.apply_choice(goodbye, goodbye.choices[0])
				GameState.turn = weeks[id]
				var label := "%s/%s/%s/%d" % [locale, path, id, index]
				var expected: bool = path == "lover"
				var affinity := GameState.get_cast_affinity("daeun")
				var gain := int(original.cast_effects.daeun.affinity)
				_expect(GameState.apply_choice(invitation, choice), "invitation rejected " + label)
				_expect(choice == original and GameState.get_cast_affinity("daeun") == clampi(
					affinity + gain, -100, 100), "invitation effects changed " + label)
				if path != "apart":
					_expect(GameState.get_cast_stage("daeun") == ("lover" if expected else "close"),
						"wrong stage after invitation " + label)
				stage.set("_read_only_replay", false)
				var text: String = stage.call("_resolved_story_description", mirror)
				var matches: Array = stage.call("_live_gallery_selector_matches", mirror)
				_expect(matches.has(key) == expected and text.contains(
					mirror.description_memory_if_known[key]) == expected, "mirror after invitation " + label)
				GameState.flags.clear()
				GameState.cast.clear()
				stage.set("_read_only_replay", true)
				stage.set("_gallery_replay_snapshot", {"selector_matches": {mirror.id: matches}})
				_expect(text == stage.call("_resolved_story_description", mirror), "invitation replay " + label)
