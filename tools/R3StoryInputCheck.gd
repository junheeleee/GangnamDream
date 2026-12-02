extends "res://tools/FullGameRuntimeTrace.gd"
## Headless input from an isolated W195 calendar snapshot. Unpublished manuscript
## rows use identifiers only. No choices or receipts are injected after entry.
const FLOW = preload("res://systems/FullStoryFlow.gd")
const PRE_FILING_CHOICES := {221: 2, 224: 1, 227: 3, 230: 2}

var _outcome := ""
var _observed: Array[String] = []
var _ending_events: Array[String] = []
var _seen_pages: Array[int] = []


func _ready() -> void:
	var initial_path := OS.get_environment("R3_UI_BOUNDARY")
	_outcome = OS.get_environment("R3_UI_CASE")
	if initial_path.is_empty() or _outcome not in ["paid", "declined"] or not OS.get_environment("HOME").contains("gd-r3-ui-"):
		push_error("isolated R3 UI fixture required")
		get_tree().quit(1)
		return
	AudioManager.sfx_enabled = false
	_install_fixture_catalog()
	var ids: Dictionary = GameState.R3_STORY.data
	GameState.game_over.connect(func(id): _ending_events.append(id))
	var cold := OS.get_environment("R3_UI_RESTORE") == "1"
	if cold:
		if not SaveManager.load_game(7):
			await _stop("cannot load cold result")
			return
		print("R3_INPUT_COLD turn=%d scene=%s status=%s" % [GameState.turn, SaveManager.loaded_scene_path(), GameState.r3_property_settlement.get("status", "")])
	else:
		if not _load_fixture_boundary(initial_path):
			await _stop("W195 qualifying boundary did not validate")
			return
	var entry := SaveManager.loaded_scene_path() if cold else "res://scenes/MainGame.tscn"
	var first: Node = load(entry).instantiate()
	get_tree().root.add_child.call_deferred(first)
	await get_tree().process_frame
	get_tree().current_scene = first
	var last := ""
	var idle := 0
	for step in 50000:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if not is_instance_valid(scene):
			continue
		var path := _scene_script_path(scene)
		var stamp := "%d %s" % [GameState.turn, path]
		if path == STORY_SCRIPT:
			var id := str((scene.get("_current") as Dictionary).get("id", ""))
			stamp += " %s %s %s" % [id, scene.get("_para_index"), scene.get("_pending_after_result")]
			if not id.is_empty() and (_observed.is_empty() or _observed.back() != id):
				_observed.append(id)
				print("R3_INPUT_SCENE W%d %s" % [GameState.turn, id])
			if id == ids.deposit.self and not cold and scene.get("_pending_after_result") and not scene.get("_typing"):
				var context: Dictionary = scene.build_save_resume_context()
				if not context.is_empty():
					if not SaveManager.save_game(7, context):
						await _stop("cold slot write failed")
						return
					if GameState.r3_property_filing() != "self":
						await _stop("W235 lacks the selected W227 self-filing receipt")
						return
					print("R3_INPUT_SAVED result %s W%d %s" % [id, GameState.turn, GameState.r3_property_settlement])
					await _exit_fixture(0)
					return
			if id.is_empty() or scene.get("_transitioning") or scene.get("_story_scene_transition_active") \
					or scene.get("_direction_hold_active") or scene.get("_direction_beat_waiting"):
				continue
			var beat := scene.get("_interaction_beat") as Control
			var tutorial := scene.get("_tutorial_popup") as Control
			if is_instance_valid(tutorial):
				await _activate_button(_find_first_enabled_button(tutorial))
			elif is_instance_valid(beat):
				await _drive_story_beat(beat)
			elif scene.get("_showing_choices"):
				await _press_visible_story_choice(scene, id, ids.deposit.self)
			else:
				await _send_key(KEY_ENTER)
		elif path == MAIN_SCRIPT:
			var modal := scene.get("modal_layer") as Control
			if modal.visible and modal.has_meta("ending_page_count"):
				var page := int(scene.get("_ending_page_index"))
				if not _seen_pages.has(page):
					_seen_pages.append(page)
				if page == 5:
					var path_ok := _expected_continuation(ids)
					var status: String = GameState.r3_property_settlement.get("status","")
					if _ending_events.size() != 1 or _seen_pages != [0,1,2,3,4,5] or not cold or not path_ok or status != ("registered" if _outcome == "paid" else ""):
						await _stop("wrong terminal status %s endings=%s pages=%s" % [status,_ending_events,_seen_pages])
						return
					print("R3_INPUT_ENDING_OK case=%s status=%s ending=%s pages=%s" % [_outcome,status,_ending_events,_seen_pages])
					await _exit_fixture(0)
					return
				await _activate_button(_find_visible_meta_button(modal,"ending_nav"))
			elif modal.visible:
				await _activate_button(_focused_or_first_button(modal))
			elif scene.get("_minigame_overlay_active"):
				await _send_key(KEY_ESCAPE)
		if stamp == last:
			idle += 1
		else:
			idle = 0
			last = stamp
		if idle > 750:
			await _stop("stalled: " + stamp)
			return
	await _stop("frame budget")


func _press_visible_story_choice(scene: Node, event_id: String, deposit_id: String) -> void:
	var buttons := _visible_choice_buttons(scene)
	if buttons.is_empty():
		return
	var exact := int(buttons[0].get_meta("choice_index"))
	if event_id == deposit_id:
		exact = 0 if _outcome == "paid" else 1
	elif GameState.chapter5_finale_is_owned_event(event_id):
		exact = int(PRE_FILING_CHOICES.get(int(GameState.turn), exact))
	for button in buttons:
		if button.get_meta("choice_index") == exact:
			print("R3_INPUT_CHOICE W%d %s[%d]" % [GameState.turn, event_id, exact])
			await _activate_button(button)
			return
	await _stop("missing authored choice %s[%d]" % [event_id, exact])


func _expected_continuation(ids: Dictionary) -> bool:
	var required: Array = [ids.deposit.self]
	if _outcome == "paid":
		var father_life := str(GameState.flags.get(GameState.R3_READS, {}).get("father_life", ""))
		required.append_array([ids.guarantee, ids.father.get(father_life, ""), ids.signature.self, ids.outbound])
	else:
		required.append_array([ids.notice, "arc_y5_remaining_jaehyuk_or_self",
			"arc_y5_final_father_answer_passed", "arc_final_countdown_property_not_executed",
			"arc_y5_final_week_daeun_outbound"])
	var last_index := -1
	for expected in required:
		var index := _observed.find(expected)
		if index <= last_index or _observed.count(expected) != 1:
			return false
		last_index = index
	return true


func _install_fixture_catalog() -> void:
	var ids: Dictionary = GameState.R3_STORY.data
	for id in [ids.deposit.self, ids.signature.self, ids.forfeited, ids.guarantee, ids.father.alive, ids.father.passed]:
		var row := {"id": id, "title": id, "text": id, "r3_terms_version": 1, "choices": []}
		if id == ids.deposit.self:
			row.r3_filing = "self"
			row.tags = ["property_contract_execution"]
		for i in range(3):
			row.choices.append({"text": "%s[%d]" % [id, i], "result_text": id})
		DataRegistry.events_by_id[id] = row


func _load_fixture_boundary(initial_path: String) -> bool:
	var state: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(initial_path))
	GameState.start_new_game()
	var saved: Dictionary = GameState.serialize()
	for field in ["flags", "event_log", "pending_story_queue", "weekly_commitments", "week_routine", "deferred_events"]:
		saved[field] = state[field]
	saved.merge({
		"turn": 195, "year": 2030, "age": 37, "month": 1, "week_of_month": 3,
		"money": 2_000_000_000, "player_route": "투자형", "health": 95, "mental": 95,
	}, true)
	for key in ["route_invest", "arc_sangchul_met_seen", "arc_minseo_02_seen",
			"arc_daeun_met", "daeun_together_path", "arc_jaehyuk_reunion_seen", "arc_jaehyuk_aftermath_seen"]:
		saved.flags[key] = true
	for key in ["sangchul_reported", "sangchul_cut_ties", "sangchul_quietly_distanced",
			"daeun_let_her_go", "daeun_divorced", "arc_jaehyuk_mirror_seen", "refused_jaehyuk_guarantee",
			"vouched_jaehyuk_guarantee", "blocked_jaehyuk_guarantee", "jaehyuk_final_break"]:
		saved.flags.erase(key)
	saved.events_seen = saved.event_log.size()
	for applied in saved.event_log:
		var year_key := str(1 + floori((float(applied.turn) - 1) / 48.0))
		var scenes: Array = saved.run_seen_scenes_by_year.get(year_key, [])
		if not scenes.has(applied.event_id):
			scenes.append(applied.event_id)
		saved.run_seen_scenes_by_year[year_key] = scenes
	for reads in saved.flags[FLOW.STATE_KEY].read_receipts.values():
		for receipt in reads:
			if receipt.has("year_scene"):
				saved.year_scenes["year_scene_%d" % int(receipt.year_scene.year)] = receipt.year_scene.scene_id
	GameState.load_from_dict(saved)
	return FLOW.valid_session() and GameState.chapter5_causal_product_path_available()


func _stop(message: String) -> void:
	push_error("R3_INPUT_FAIL " + message)
	await _exit_fixture(1)


func _exit_fixture(code: int) -> void:
	await _release_audio_for_exit()
	await _release_active_scene_for_exit()
	await preload("res://tools/AudioMixClock.gd").drain(get_tree())
	get_tree().quit(code)
