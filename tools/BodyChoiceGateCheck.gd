extends "res://tools/ManualSaveCheck.gd"

# Actual authored options, with one physical and one concentration check in each year.
const SAMPLES := {
	"arc_year1_close": [48, 0, "health"], "arc_year1_close_father_passed": [48, 0, "health"],
	"goshiwon_invest_night": [40, 1, "mental"],
	"arc_y2_hyunsu_night_bus": [82, 0, "health"], "casino_no_clocks": [89, 1, "mental"],
	"arc_sangchul_deduction_decision": [104, 0, "health"], "market_crash_panic": [125, 0, "mental"],
	"arc_y4_family_table_missed": [152, 0, "health"], "arc_y4_three_promises": [172, 2, "mental"],
	"arc_y4_three_promises_jiyeon_and_deal": [172, 2, "mental"],
	"arc_y4_three_promises_deal_only": [172, 2, "mental"],
	"arc_37_burn_or_light": [204, 0, "health"], "arc_37_reckoning": [193, 1, "mental"],
}

var _rendered_lines: Dictionary = {}


func _ready() -> void:
	var ns := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if ns.length() != "GangnamDream_StoryNameplateQA_".length() + 32 \
			or not ns.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file() != ns:
		push_error("Body choice check requires pre-autoload save isolation")
		get_tree().quit(1)
		return
	print("STORY_NAMEPLATE_QA_USER_DIR=", OS.get_user_data_dir())
	await get_tree().process_frame
	AudioManager.sfx_enabled = false
	GameState.start_new_game()
	_expect(FULL_STORY_FLOW.initialize_fresh_run(), "cannot prepare full run")
	_purchase_prepared_reader(GameState.serialize().duplicate(true))
	var checkpoint: Dictionary = GameState.serialize().duplicate(true)
	for language in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(language)
		for id: String in SAMPLES:
			var sample: Array = SAMPLES[id]
			_production_prepared_owner(checkpoint, int(sample[0]))
			await _check_story_gate(id, int(sample[1]), str(sample[2]))
			if not _failures.is_empty():
				break
		if not _failures.is_empty():
			break
	if _failures.is_empty():
		await _check_inputs_and_cold_save(checkpoint)
	await _free_story()
	await AudioManager.drain_pending_timers_for_exit()
	_stop_test_audio()
	await get_tree().create_timer(0.4).timeout
	for error in _failures:
		push_error("BODY_CHOICE_GATE_FAIL " + error)
	if _failures.is_empty():
		print("BODY_CHOICE_GATE_OK chapters=5 scenes=13 locales=5 thresholds=39/40 input=keyboard/pad save=choices/result legacy=unmarked gallery=frozen")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_story_gate(id: String, index: int, stat: String) -> void:
	GameState.health = 65
	GameState.mental = 65
	GameState.set(stat, 40)
	if id == "arc_year1_close_father_passed":
		GameState.flags["father_passed"] = true
	var event: Dictionary = DataRegistry.find_event(id)
	var choice: Dictionary = event.choices[index]
	_expect(GameState.choice_available(event, choice), id + " closed at the threshold")
	_expect(FULL_STORY_FLOW.begin_chain([id]), id + " chain failed")
	GameState.set(stat, 39)
	if not await _spawn_story(id):
		return
	_show_current_story_choices()
	var offered: Array = _story.call("_visible_choice_indices", event)
	var note := _story.find_child("BodyBlockedChoice", true, false) as Label
	var buttons: Array = _story.get("_choice_box").find_children("*", "Button", true, false)
	_expect(not offered.has(index) and not offered.is_empty() and offered.size() == buttons.size(), id + " blocked button reachable")
	_expect(note != null and note.text.begins_with(str(choice.text)) and note.text.split("  ·  ")[-1].length() > 3, id + " blocked copy missing")
	if note != null:
		var sentence: String = note.text.get_slice("  ·  ", 1)
		var previous: Array = _rendered_lines.get(id, [])
		_expect(not previous.has(sentence), id + " reused the previous language's reason")
		previous.append(sentence)
		_rendered_lines[id] = previous
		await get_tree().process_frame
		await get_tree().process_frame
		var rect := note.get_global_rect()
		_expect(rect.has_area() and get_viewport().get_visible_rect().encloses(rect), id + " reason outside 1280×800")
	_expect(not GameState.apply_choice(event, choice), id + " direct commit bypassed the gate")
	_story.call("_on_choice", index)
	_expect(_story.get("_showing_choices") and FULL_STORY_FLOW.snapshot().chain.get("closed", false) == false, id + " rejected click committed")
	var before: Dictionary = GameState.serialize().duplicate(true)
	_story.set("_read_only_replay", true)
	_story.set("_gallery_replay_snapshot", {"visible_choice_indices": {id: [index]}})
	_expect(_story.call("_visible_choice_indices", event) == [index], id + " gallery used current health")
	_story.set("_read_only_replay", false)
	_expect(before == GameState.serialize(), id + " gallery mutated live run")
	await _free_story()
	GameState.set(stat, 40)
	_expect(GameState.apply_choice(event, choice) and GameState.event_log.back().get("choice_index") == index,
			id + " eligible action did not settle the authored index")


func _check_inputs_and_cold_save(checkpoint: Dictionary) -> void:
	const ID := "goshiwon_invest_night"
	LocaleManager.set_language("ko")
	for controller in [false, true]:
		_production_prepared_owner(checkpoint, 40)
		GameState.mental = 39 if controller else 40
		_expect(FULL_STORY_FLOW.begin_chain([ID]), "input chain failed")
		if not await _spawn_story(ID):
			return
		_show_current_story_choices()
		var context: Dictionary = _story.call("build_save_resume_context")
		_expect(context.get("phase") == "choices" and SaveManager.save_game(TEST_SLOT, context), "could not write choices")
		await _free_story()
		GameState.mental = 90
		_expect(SaveManager.load_game(TEST_SLOT), "could not reload choices")
		if not await _spawn_loaded_story():
			return
		var target := 0 if controller else 1
		var wanted: Button
		for node in _story.get("_choice_box").find_children("*", "Button", true, false):
			if node.get_meta("choice_index", -1) == target:
				wanted = node
		_expect(wanted != null and (_story.find_child("BodyBlockedChoice", true, false) != null) == controller, "cold choices used changed body")
		if wanted == null:
			return
		if controller:
			_story.call("_set_story_language", "en")
			var note := _story.find_child("BodyBlockedChoice", true, false) as Label
			_expect(note != null and note.text.ends_with("He kept losing his place in the bids."), "open choices failed to relocalize")
			_story.call("_set_story_language", "ko")
		wanted.grab_focus()
		var event: InputEvent
		if controller:
			var joy := InputEventJoypadButton.new()
			joy.button_index = JOY_BUTTON_A
			event = joy
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			event = key
		for down in [true, false]:
			event.set("pressed", down)
			get_viewport().push_input(event, true)
			await get_tree().process_frame
		_expect(_story.get("_pending_result_choice_index") == target, "confirm did not commit original index " + str(target))
		var results: Dictionary = _story.call("build_save_resume_context")
		_expect(results.get("phase") == "result", "confirmed choice missing result")
		if not _failures.is_empty():
			return
		# An old result has no gate-specific field. It still belongs to the
		# selected index even when today's body can no longer take that action.
		GameState.mental = 25
		var seen: int = GameState.events_seen
		_expect(SaveManager.save_game(TEST_SLOT, results), "could not write settled result")
		await _free_story()
		_expect(SaveManager.load_game(TEST_SLOT), "could not load settled result")
		if not await _spawn_loaded_story():
			return
		_expect(_story.get("_pending_result_choice_index") == target and GameState.events_seen == seen, "cold result replayed effects")
		await _free_story()
	GameState.start_new_game()
	GameState.mental = 15
	var unmarked: Dictionary = DataRegistry.find_event(ID)
	_expect(not FULL_STORY_FLOW.is_full_run() and GameState.choice_available(unmarked, unmarked.choices[1]), "unmarked legacy run was enrolled")
