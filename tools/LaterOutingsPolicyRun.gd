extends "res://tools/FullStoryPolicyRun.gd"
## Voluntary route policy. Capture the actual pre-action state for reproducible opposite choices.
const LATER := preload("res://systems/LaterOutings.gd")
var examined := {}

func _policy_index(current: Dictionary, visible: Array[int]) -> int:
	var id := str(current.get("id", ""))
	var picks := {"arc_jiyeon_03_offer": 1, "arc_y2_sangchul_source_review": 0,
		"arc_y2_sangchul_chosen_door": 0, "arc_jaehyuk_03_pitch": 2,
		"arc_y3_jiyeon_departure": 0, "arc_y4_body_witness": 0}
	if OS.get_environment("LATER_OUTINGS_EVERYDAY") == "1":
		var everyday := {"racetrack_mentor_meet": 1, "holdem_first_visit": 1, "casino_comp_offer": 0,
			"arc_daeun_01_meet": 1, "arc_daeun_03_fork": 1, "arc_jiyeon_01_crash": 0,
			"arc_jiyeon_03_offer": 0, "arc_invest_guidance": 1, "arc_jaehyuk_03_pitch": 2,
			"arc_y2_hospital_door": 0, "arc_y4_three_promises_deal_only": 1,
			"arc_jiyeon_02_store": 0, "arc_jiyeon_year4_seoul": 1, "arc_jaehyuk_04b_counter": 0,
			"arc_jaehyuk_mirror_decision": 0, "callback_used_sangchul_after_echo": 1,
			"arc_36_unexpected_hand_father_deal": 0, "arc_y4_borrowed_name_document_gap": 2,
			"arc_sangchul_02_coffee": 1, "arc_sangchul_01_meet": 1, "arc_minseo_01_meet": 1}
		if everyday.has(id) and int(everyday[id]) in visible:
			return int(everyday[id])
	if id in LATER.REVIEW:
		picks[id] = 2
	if picks.has(id) and int(picks[id]) in visible:
		return int(picks[id])
	return super(current, visible)

func _drive_story(story: Node) -> void:
	if is_instance_valid(story._activities):
		var menu: Node = story._activities
		var key := str(menu.outing)
		if not is_instance_valid(menu.outing_panel):
			await _activate_button(menu.buttons[key])
			return
		var step := LATER.next_step(key)
		if step.is_empty():
			print("VOLUNTARY_RESULT W", GameState.turn, " ", key, " ", LATER.page(key))
			await _send_key(KEY_ESCAPE)
		else:
			var button: Button = menu.outing_page.get_node(step)
			await _activate_button(button)
			print("VOLUNTARY_INPUT W", GameState.turn, " ", key, " ", step, " ", LATER.stage(key))
		return
	var key := str(story._available_outing())
	if LATER.STEPS.has(key) and not LATER.next_step(key).is_empty() and story.can_manual_save_story() and not story._typing and not is_instance_valid(story._interaction_beat):
		var mark := "%s/%s" % [GameState.turn, key]
		if not examined.has(mark):
			var dest := OS.get_environment("LATER_OUTINGS_EVIDENCE")
			var context: Dictionary = story.build_save_resume_context()
			if not dest.is_empty() and not context.is_empty() and SaveManager.save_game(1, context):
				DirAccess.make_dir_recursive_absolute(dest)
				DirAccess.copy_absolute(SaveManager.slot_path(1), dest.path_join("%s-%s.json" % [GameState.turn, key]))
			await _send_key(KEY_E)
			if is_instance_valid(story._activities):
				examined[mark] = true
				return
	await super(story)
