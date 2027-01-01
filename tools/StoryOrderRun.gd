extends "res://tools/FullStoryPolicyRun.gd"
## Exercise real orders and settled races from the month-end menu.
## Merely receiving an invitation or entering the lobby does not count.
const VENUES := preload("res://scenes/ui/FreeActivities.gd")

# Only the order regression needs the pre-copyedit policy inputs. Each row
# contains the keyword hits in authored order at 86ea04dc5, never a pick or
# weight. E.g. removing "전화를 끊었다" changed the hospital visit at W89.
# Keep the live flags, effects, eligibility and seeded tie breaking.
const ORDER_CHOICE_CUES := {
	"arc_father_03_hospital": ["", "전화", "", ""],
	"arc_jaehyuk_mirror_father": [""],
	"arc_jaehyuk_mirror_reply": ["재혁"],
	"arc_y1_jiyeon_relationship_reentry": ["", "", ""],
	"arc_y2_chosen_door_none": ["연락", "", "연락"],
	"arc_y3_truth_heard_by_none": ["함께", "", ""],
	"arc_y4_body_witness_hyunsu": ["", "", "전화"],
	"arc_y4_borrowed_name": ["", "다은", "다은"],
	"arc_y4_borrowed_name_self": ["", "", "함께"],
	"arc_y4_father_crisis_stabilized": ["", "전화"],
	"arc_y4_father_final_contact_present": ["아버지", "", "아버지 함께"],
	"arc_y4_three_promises": ["아버지 함께", "다은", ""],
	"arc_y5_contract_execution_career": ["", "함께", ""],
	"arc_y5_final_offer_jiyeon_reference": ["", "지연", ""],
	"arc_year2_close": ["", "만나", ""],
	"callback_jiyeon_together_pressure": ["", "지연"],
	"callback_keeps_records_echo": ["", ""],
	"habit_race_regular": ["", ""],
}

var _last_bill := -1
var _next_omitted_question := 0

# Preserve the policy RNG cursor from before the noodle shop revision.
# Original W91 visit preceded the epilogue. A forced answer took no draw.
# No scene, flag, receipt, player choice or game RNG is synthesized here.
const OMITTED_QUESTIONS := [
	[91, "arc_jiyeon_truth_moment", 3],
	[92, "arc_jiyeon_05_epilogue", 3],
	[102, "arc_jiyeon_year3", 2],
]


func _align_noodle_shop_policy() -> void:
	if not GameState.flags.get("autumn_guest_seen", false):
		return
	while _next_omitted_question < OMITTED_QUESTIONS.size():
		var question: Array = OMITTED_QUESTIONS[_next_omitted_question]
		if GameState.turn < question[0]:
			return
		_next_omitted_question += 1
		if question[1] in _declared_choice_ids:
			continue
		_ensure_policy_seed()
		if _policy_rng.randf() < float(_choice_policy().get("explore_rate", 0.0)):
			_policy_rng.randi_range(0, int(question[2]) - 1)
		else:
			for _index in int(question[2]):
				_policy_rng.randf()



func _record_family_prompt(reply: Dictionary) -> void:
	_record("family_prompt", _story_occurrence_id, reply, STORY_SCRIPT)


func _drive_story_choices(story: Node, current: Dictionary) -> void:
	var id := str(current.get("id", ""))
	# A fixed transfer or guarantee belongs to the last question, never
	# to a preliminary reply sharing its event ID. In particular the two
	# texts before the three guarantee decisions have no third button.
	if id in _declared_choice_ids and (current.has("deadline") or current.has("guarantor") or current.has("arrival") or current.has("three_paths") or current.has("door212")) \
			and ((current.has("door212") and current.door212.path != "") or (not current.has("door212") and current.choices[0].has("scene_prompt"))):
		var visible: Array[int] = []
		for button in _visible_choice_buttons(story):
			visible.append(int(button.get_meta("choice_index", -1)))
		if not visible.is_empty():
			var overrides: Dictionary = _profile.choice_overrides
			var commitment: Dictionary = overrides[id]
			overrides[id] = {"index":_policy_index(current,visible), "selection_mode":"policy"}
			await super(story,current)
			overrides[id] = commitment
			return
	await super(story,current)


func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	_align_noodle_shop_policy()
	var event_id := str(current.get("id", ""))
	if current.has("deadline") and current.choices[0].has("scene_prompt") and not visible_indices.is_empty():
		# Chat replies are not additional campaign choices.
		_ensure_policy_seed()
		var seed_key := _policy_rng.seed + str(current.deadline.path).length()
		return visible_indices[posmod(seed_key,visible_indices.size())]
	if (current.has("guarantor") or current.has("arrival") or current.has("three_paths") or current.has("door212") or current.has("changwon") or current.has("first_day") or current.has("last_coin") or current.has("late_story")) and not visible_indices.is_empty():
		# Keep retries stable without consuming rolls for later unrelated events.
		_ensure_policy_seed()
		var base := _policy_rng
		_policy_rng = RandomNumberGenerator.new()
		var script_path := ""
		for k in ["late_story","last_coin","first_day","changwon","door212","three_paths","arrival","guarantor"]:
			if current.has(k):
				script_path = str(current[k].path)
				break
		_policy_rng.seed = base.seed + hash([event_id, script_path])
		var response := super(current, visible_indices)
		_policy_rng = base
		return response
	if current.has("picnic") and not visible_indices.is_empty():
		# The line and the photo location should not reroll a later investment.
		_ensure_policy_seed()
		var shift := 0 if current.picnic.reply == "" else 1
		return visible_indices[posmod(_policy_rng.seed >> shift, visible_indices.size())]
	if current.has("family_ward") and not visible_indices.is_empty():
		# An extra reply to Mother must not reshuffle the next unrelated choice.
		_ensure_policy_seed()
		var campaign := _policy_rng
		_policy_rng = RandomNumberGenerator.new()
		_policy_rng.seed = campaign.seed + 100 * int(GameState.turn) + int(current.family_ward)
		var answer := super(current, visible_indices)
		_policy_rng = campaign
		return answer
	if current.has("family_door") and event_id == "arc_father_03_hospital":
		# Sangchul may be unavailable. His option was last in the old menu.
		if current.choices.size() != (4 if current.family_door.contact else 3):
			_fail("Invalid Wednesday options")
			return -1
	if current.has("trip_replies") and not visible_indices.is_empty():
		const TRIP := preload("res://systems/JeongseonVisit.gd")
		if event_id == TRIP.DECISION:
			# Preserve the order test's draw for the removed two-option question.
			# Its answer has no effects and never enters game history. The actual
			# go/stay decision retains the original policy cues and live buttons.
			if not _policy_pick_by_occurrence.has(_story_occurrence_id + ":trip:"):
				var question: Dictionary = DataRegistry.find_event("arc_sangchul_casino_invite")
				var indices: Array[int] = [0, 1]
				super(question, indices)
				_policy_pick_by_occurrence.erase(_story_occurrence_id)
			var decision := current.duplicate()
			var original: Dictionary = DataRegistry.find_event(event_id)
			decision.choices = current.choices.duplicate(true)
			for i in decision.choices.size():
				decision.choices[i].text = original.choices[i].text
			return super(decision, visible_indices)
		if event_id == TRIP.ARRIVAL:
			# The former arrival had only Continue. Sample the five new answers
			# on a private stream so they cannot reshuffle unrelated decisions.
			_ensure_policy_seed()
			var campaign := _policy_rng
			_policy_rng = RandomNumberGenerator.new()
			_policy_rng.seed = campaign.seed + 101 + str(current.trip_replies).length()
			var answer := super(current, visible_indices)
			_policy_rng = campaign
			return answer
	if current.has("autumn_answers") and not visible_indices.is_empty():
		# Answer a new prompt on its own stream. A longer exchange must not
		# reroll the next unrelated choice.
		_ensure_policy_seed()
		var campaign := _policy_rng
		_policy_rng = RandomNumberGenerator.new()
		_policy_rng.seed = campaign.seed + 100 * int(GameState.turn) + str(current.autumn_answers).length()
		var pick := super(current, visible_indices)
		_policy_rng = campaign
		return pick
	if not ORDER_CHOICE_CUES.has(event_id):
		return super(current, visible_indices)
	var cues: Array = ORDER_CHOICE_CUES[event_id]
	if current.has("family_door") and event_id == "arc_father_03_hospital" and not current.family_door.contact:
		cues = cues.slice(0, 3)
	var choices: Array = current.get("choices", [])
	if choices.size() != cues.size():
		_fail("Order policy needs review after choices changed: %s" % event_id)
		return -1
	# The UI, receipt and replay must still see the original choice text.
	var scoring_event := current.duplicate()
	var scoring_choices := choices.duplicate()
	for index in choices.size():
		var choice: Dictionary = choices[index].duplicate()
		choice["text"] = cues[index]
		scoring_choices[index] = choice
	scoring_event["choices"] = scoring_choices
	return super(scoring_event, visible_indices)


func _drive_main(main: Node) -> bool:
	var venue := str(_profile.get("monthly_venue", ""))
	if venue.is_empty():
		return await super(main)
	if SceneTransition.card_blocks_input():
		return false
	var desk: Node = main.modal_layer.get_node_or_null("JanuaryReceipt")
	if not is_instance_valid(desk) or not desk.is_visible_in_tree() or desk.continue_button.disabled:
		return await super(main)
	var bill := int(desk.continue_button.get_meta("full_story_month_cash_confirm", 0))
	if bill <= _last_bill:
		return await super(main)
	_last_bill = bill
	if not desk.offer_broker or GameState.money < 10000 or not VENUES.venue_available(venue):
		return await super(main)
	await _activate_button(desk.find_child("OpenBrokerage", true, false))
	var hub: VENUES = main._payday_broker
	if not is_instance_valid(hub) or not hub.buttons.has(venue):
		_fail("Missing monthly venue at W%d: %s" % [bill, venue])
		return false
	if hub.menu.visible:
		await _activate_button(hub.buttons[venue])
	# A return after the player banked a win can ask for confirmation.
	# Only answer that reminder. A replay guard or failed save must stop QA.
	var sheet := hub.get_node_or_null("CasinoSheet")
	if is_instance_valid(sheet) and sheet.is_visible_in_tree():
		var proceed := sheet.find_child("Proceed", true, false) as Button
		if venue != "race" or not sheet is VENUES.Sheet \
				or sheet.heading.text != VENUES.Sheet.line("pause") or not _button_is_usable(proceed):
			_fail("Unexpected venue prompt at W%d: %s" % [bill, venue])
			return false
		print("STORY_ORDER_VISIT_CONFIRM ", bill, " ", sheet.heading.text)
		await _activate_button(proceed)
		if not is_instance_valid(hub.session):
			_fail("Return to race not confirmed at W%d" % bill)
			return false
	var settled := 0
	for step in 4500:
		if not is_instance_valid(hub) or not is_instance_valid(hub.session) or _fatal:
			break
		if is_instance_valid(_active_main_tutorial_overlay(main)):
			await _send_key(KEY_ENTER)
			await get_tree().create_timer(0.15).timeout
		elif venue == "trading":
			await _drive_trading(hub.session)
		elif venue == "race":
			settled = maxi(settled, int(hub.session._completed_races))
			await _drive_racetrack(hub.session)
	if settled > 0:
		_record("race_settled", "track:%d" % bill, {"rounds": settled}, MAIN_SCRIPT)
	if is_instance_valid(hub):
		if is_instance_valid(hub.session) or hub.save_warning.visible:
			_fail("Venue did not close or save at W%d: %s" % [bill, venue])
			return false
		await _activate_button(hub.buttons.back)
	return false
