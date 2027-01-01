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
	"arc_invest_first_loss": [40, 2, "investment_skill", 15],
	"arc_spec_found": [80, 0, "intelligence", 45],
	"arc_spec_career": [80, 1, "reputation", 10],
	"arc_y5_contract_cover_investment": [195, 1, "intelligence", 55],
	"arc_hyunsu_exam_fail": [61, 0, "social_skill", 45],
	"arc_y3_father_deferred_call": [106, 1, "social_skill", 45],
	"callback_freelance_second_client": [86, 0, "social_skill", 50],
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
			await _check_story_gate(id, int(sample[1]), str(sample[2]), int(sample[3]) if sample.size() > 3 else 40)
			if not _failures.is_empty():
				break
		if not _failures.is_empty():
			break
	if _failures.is_empty():
		await _check_immediate_warning(checkpoint)
		await _check_inputs_and_cold_save(checkpoint)
		await _check_skill_trade_save(checkpoint)
		_check_referral(checkpoint)
	await _free_story()
	await AudioManager.drain_pending_timers_for_exit()
	_stop_test_audio()
	await get_tree().create_timer(0.4).timeout
	for error in _failures:
		push_error("BODY_CHOICE_GATE_FAIL " + error)
	if _failures.is_empty():
		print("BODY_CHOICE_GATE_OK chapters=5 body=13 skill=7 immediate=9 locales=5 thresholds=both input=keyboard/pad save=choices/result legacy=unmarked gallery=frozen")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_story_gate(id: String, index: int, stat: String, threshold: int) -> void:
	GameState.health = 65
	GameState.mental = 65
	GameState.set(stat, threshold)
	if id == "arc_y5_contract_cover_investment":
		GameState.player_route = "투자형"
		GameState.money = 2_100_000_000.0
		GameState.flags["route_invest"] = true
		for flag in CHAPTER5_REQUIRED_ENTRY_FLAGS:
			GameState.flags[flag] = true
		for flag in CHAPTER5_EXCLUDED_ENTRY_FLAGS:
			GameState.flags.erase(flag)
		_expect(GameState.prepare_chapter5_causal_route_entry(), "contract entry unavailable")
	if id == "arc_invest_first_loss":
		GameState.money = 500000
		GameState.market_prices["kospi_etf"] = 10000.0
		# 물타기는 실제로 손실 중인 보유 종목이 있을 때만 열린다(YearTwoChoices.losses).
		GameState.portfolio["kospi_etf"] = {"quantity": 30.0, "avg_price": 12000.0}
	if id == "arc_year1_close_father_passed":
		GameState.flags["father_passed"] = true
	var event: Dictionary = DataRegistry.find_event(id)
	var choice: Dictionary = event.choices[index]
	_expect(GameState.choice_available(event, choice), id + " closed at the threshold")
	_expect(FULL_STORY_FLOW.begin_chain([id]), id + " chain failed")
	if id == "arc_invest_first_loss":
		for cash in [0, 199999, 200000]:
			GameState.money = cash
			_expect(GameState.choice_available(event, choice) == (cash == 200000), "partial fixed purchase became available")
			if cash < 200000:
				_expect(not GameState.apply_choice(event, choice) and GameState.money == cash, "unfunded purchase mutated cash")
		GameState.money = 500000
	GameState.set(stat, threshold - 1)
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
	if id == "arc_y5_contract_cover_investment":
		_expect(not GameState.chapter5_causal_choice_available(id, index)
			and not GameState.record_chapter5_causal_choice(id, index).ok, "contract receipt bypassed eligibility")
	var before: Dictionary = GameState.serialize().duplicate(true)
	_story.set("_read_only_replay", true)
	_story.set("_gallery_replay_snapshot", {"visible_choice_indices": {id: [index]}})
	_expect(_story.call("_visible_choice_indices", event) == [index], id + " gallery used current health")
	_story.set("_read_only_replay", false)
	_expect(before == GameState.serialize(), id + " gallery mutated live run")
	await _free_story()
	GameState.set(stat, threshold)
	_expect(GameState.apply_choice(event, choice) and GameState.event_log.back().get("choice_index") == index,
			id + " eligible action did not settle the authored index")
	if id == "arc_y5_contract_cover_investment":
		_expect(GameState.record_chapter5_causal_choice(id, index).ok, "eligible contract failed")
		GameState.set(stat, threshold - 1)
		_expect(GameState.record_chapter5_causal_choice(id, index).idempotent, "past contract used live skill")
	if id == "arc_invest_first_loss":
		_expect(GameState.money == 300000 and GameState.portfolio.has("kospi_etf"), "eligible purchase failed to settle 200,000 won")


# A warning is part of one action, never an extra controller stop. These
# are isolated story scenes with prepared history, not seven campaign runs.
func _check_immediate_warning(checkpoint: Dictionary) -> void:
	const Budget := preload("res://systems/LivingBudget.gd")
	const Readout := preload("res://scenes/ui/StatusReadout.gd")
	LocaleManager.set_language("ko")
	for sample in [
		["amb_hoesik_00", 0, 16], ["amb_hoesik_drink", 0, 19], ["amb_hoesik_dodge", 1, 19],
		["amb_health_00", 1, 14], ["amb_jobswitch_in", 0, 14],
		["amb_mlm_aftermath", 0, 16], ["amb_mlm_aftermath_father_passed", 0, 16],
		["amb_wallet_00", 1, 24], ["amb_health_00", 0, 100],
	]:
		var id: String = sample[0]
		var index: int = sample[1]
		var wallet := id == "amb_wallet_00"
		var capped := id == "amb_health_00" and index == 0
		# The solo W203 queue now starts with the birthday dinner. The warning
		# fixture needs its own root and the same bereaved household.
		_production_prepared_owner(checkpoint, 202 if id.ends_with("father_passed") else 37)
		GameState.current_job = DataRegistry.get_job("job_07").duplicate(true)
		GameState.flags["mlm_trapped"] = true
		if id.ends_with("father_passed"):
			GameState.flags["father_passed"] = true
			GameState.flags["arc_father_passing_seen"] = true
		GameState.health = 98 if capped else 24
		GameState.mental = 22 if wallet else 66
		GameState.money = 1058250
		_expect(FULL_STORY_FLOW.begin_chain([id]), id + " warning chain")
		if not await _spawn_story(id): return
		_show_current_story_choices()
		var box: Control = _story.get("_choice_box")
		var buttons := box.find_children("*", "Button", true, false)
		var target := buttons[index] as Button
		target.grab_focus()
		# At 22 the three wallet options lead to 19, 12, 20 respectively.
		for i in buttons.size():
			var warned: bool = buttons[i].find_child("BodyWarning", true, false) != null
			var expected: bool = i in [0, 1] if wallet else (not capped and i == index)
			_expect(warned == expected, "%s/%d threshold" % [id, i])
		if not capped:
			_expect(target.accessibility_description.contains(Budget.phrase("mind_risk" if wallet else "push_risk")), id + " risk on wrong option")
		if wallet:
			_expect(not target.accessibility_description.contains("300") and not target.accessibility_description.contains(Readout.title("hp")), "wallet gave away rewards")
		if id.begins_with("amb_mlm"):
			_expect(target.accessibility_description.contains(Budget.won(1500000)), id + " risk displaced payment")
		if capped:
			_story.call("_set_story_language", "en")
			_expect(target.accessibility_description.contains(Budget.won(200000)), "cost did not relocalize")
		await get_tree().process_frame
		await get_tree().process_frame
		for button: Button in buttons:
			for label: Label in button.find_children("*", "Label", true, false):
				_expect(label.focus_mode == Control.FOCUS_NONE and label.mouse_filter == Control.MOUSE_FILTER_IGNORE, id + " interactive hint")
				_expect(button.get_global_rect().grow(1).encloses(label.get_global_rect()), id + " detail outside button")
		_expect(target.has_focus() and GameState.money == 1058250, id + " preview stole focus or spent money")
		_story.call("_on_choice", index)
		_expect(GameState.health == sample[2], id + " actual cost")
		var line := _story.find_child("BodyChanges", true, false)
		_expect(line != null, id + " missing first-page result")
		if line != null:
			var pieces := PackedStringArray()
			for label: Label in line.find_children("*", "Label", true, false):
				pieces.append(label.text)
			if wallet:
				_expect(pieces == PackedStringArray([Readout.title("mind"), "-10"]), "unchanged or hidden values on wallet receipt")
			if capped:
				_expect(pieces == PackedStringArray([Readout.title("hp"), "+2", Readout.title("mind"), "+6"]), "quoted gain replaced actual gain")
				_story.call("_set_story_language", "ko")
				var tracked: Control = _story.get("_body_change_line")
				_expect(is_instance_valid(tracked) and tracked.find_children("*", "Label", true, false)[0].text == Readout.title("hp"), "stale receipt language")
				_story.call("_complete_typing")
				for frame in 4: await get_tree().process_frame
				var slip: Control = _story.get("_cash_slip")
				var action: Label = slip.get("action")
				var amount: Label = slip.get("amount")
				_expect(action.is_visible_in_tree() and action.get_visible_line_count() > 0
					and not action.get_global_rect().intersects(amount.get_global_rect()), "payment lost its caption")
		await _free_story()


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
		_expect(_story.find_child("BodyChanges", true, false) == null, "cold result replayed change line")
		await _free_story()
	GameState.start_new_game()
	GameState.mental = 15
	var unmarked: Dictionary = DataRegistry.find_event(ID)
	_expect(not FULL_STORY_FLOW.is_full_run() and GameState.choice_available(unmarked, unmarked.choices[1]), "unmarked legacy run was enrolled")

# Reopening the settled purchase at lower skill must not buy the units again.
func _check_skill_trade_save(checkpoint: Dictionary) -> void:
	const ID := "arc_invest_first_loss"
	_production_prepared_owner(checkpoint, 40)
	GameState.money = 500000.0
	GameState.investment_skill = 15
	GameState.market_prices["kospi_etf"] = 10000.0
	GameState.portfolio["kospi_etf"] = {"quantity": 30.0, "avg_price": 12000.0}
	_expect(FULL_STORY_FLOW.begin_chain([ID]), "skill save entry failed")
	if not await _spawn_story(ID):
		return
	_show_current_story_choices()
	_story.call("_on_choice", 2)
	var context: Dictionary = _story.call("build_save_resume_context")
	var holdings: Dictionary = GameState.portfolio.duplicate(true)
	_expect(context.get("phase") == "result" and GameState.money == 300000 and holdings.has("kospi_etf"), "UI purchase did not settle")
	GameState.investment_skill = 4
	_expect(SaveManager.save_game(TEST_SLOT, context), "skill trade save failed")
	await _free_story()
	_expect(SaveManager.load_game(TEST_SLOT), "skill trade load failed")
	if not await _spawn_loaded_story():
		return
	_expect(_story.get("_pending_result_choice_index") == 2 and GameState.money == 300000 and _same_holdings(GameState.portfolio, holdings), "settled purchase changed on reload")
	var luck_choice := {"effects": {"luck": 5}}
	_expect(_story.call("_choice_effect_preview", luck_choice) == "" and not _story.call("_story_choice_has_visible_result", luck_choice), "luck leaked onto story results")
	await _free_story()

# 평균 단가는 기존 손실 보유분과 합쳐 긴 소수가 되므로, 저장 왕복의 마지막 자리 차이는 같은 보유로 본다.
func _same_holdings(actual: Dictionary, expected: Dictionary) -> bool:
	if actual.keys().size() != expected.keys().size():
		return false
	for asset_id in expected:
		if not actual.has(asset_id):
			return false
		for key in ["quantity", "avg_price"]:
			if not is_equal_approx(float(actual[asset_id].get(key, -1.0)), float(expected[asset_id].get(key, -2.0))):
				return false
	return true

func _check_referral(checkpoint: Dictionary) -> void:
	const TARGET := "callback_freelance_second_client"
	var controller := MAIN_GAME_SCENE.instantiate()
	for index in [0, 1]:
		_production_prepared_owner(checkpoint, 32)
		GameState.deferred_events.clear()
		var first: Dictionary = DataRegistry.find_event("amb_freelance_first")
		GameState.apply_choice(first, first.choices[index])
		GameState.turn = 39
		_expect(controller.call("_deferred_foreground_event_id", false) == "", "referral arrived early")
		GameState.turn = 40
		var expected := TARGET if index == 0 else ""
		_expect(controller.call("_deferred_foreground_event_id", true) == expected, "first invoice did not control referral")
		_expect(controller.call("_deferred_foreground_event_id", true) == "", "second contact repeated")
	controller.free()
