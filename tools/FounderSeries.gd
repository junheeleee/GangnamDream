extends "res://tools/FounderReplay.gd"

## Founder-frequency replay. Each process handles one new game. The visible
## title-to-ending witness lives in FounderReplay. This adapter omits presentation,
## uses each live scene's visible choice indices and checks the complete ledger.
const Flow = preload("res://systems/FullStoryFlow.gd")
const Rhythm = preload("res://systems/RhythmRecall.gd")
const Causal = preload("res://systems/Chapter5CausalRoute.gd")
const Story = preload("res://scenes/StoryMode.gd")
class Main extends "res://scenes/MainGame.gd":
	func _ready() -> void:
		set_process(false)
		_init_systems()
		set_meta("_screenshot_qa_static_surface", true)
	func _full_story_route_week() -> bool:
		return true
	func _refresh_all():
		pass
	func _show_toast(_message: String, _color: Color = Color("#8892a4")):
		pass
	func _full_story_resume_ending() -> bool:
		return GameState.is_game_over
	func _full_story_save_calendar(_expected_turn: int) -> bool:
		return true

var main := Main.new()
var story := Story.new()
var failure: String = ""
var ending: String = ""
var result := {}

func _ready() -> void:
	add_child(main)
	GameState.game_over.connect(func(value): ending = str(value))
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var run_seed := int(args[0])
	var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1])).profiles[0]
	var started := Time.get_ticks_msec()
	seed(run_seed)
	GameState.start_new_game()
	_profile = template.duplicate(true)
	_profile.seed = run_seed
	result = {"seed": run_seed, "founded": false, "offered": false,
		"peak": GameState.get_total_asset_value(), "events": 0}
	if not Flow.initialize_fresh_run():
		failure = "fresh full-story owner"
	else:
		_play_calendar()
	if not Flow._valid_state(Flow.snapshot()):
		failure += " full calendar audit"
	if not failure.is_empty() or ending.is_empty():
		printerr("FOUNDER_SERIES_FAIL ", run_seed, " W", GameState.turn, " ", failure, " ", Flow.snapshot().get("chain"))
		get_tree().quit(1)
		return
	result.ending = ending
	result.terminal_week = GameState.turn
	result.peak = maxf(result.peak, GameState.peak_asset)
	print("FOUNDER_SERIES ", JSON.stringify(result))
	story.free()
	print("FOUNDER_SERIES_MS ", Time.get_ticks_msec() - started)
	await _release_audio_for_exit()
	await preload("res://tools/AudioMixClock.gd").drain(get_tree())
	get_tree().quit(0)

func _play_calendar() -> void:
	# A story chain can return more than once before the calendar advances.
	for cycle in 1200:
		if GameState.is_game_over or not failure.is_empty():
			return
		var week: int = GameState.turn
		main._run_week_start_economy()
		main._full_story_record_month_cash_opening()
		if GameState.chapter5_finale_ending_ready():
			GameState.consume_chapter5_finale_ending_check()
			main._check_game_over_with_monotonic_story_state()
			continue
		var activity := Flow.pending_activity_id()
		if not activity.is_empty():
			# This policy makes no direct trade/bet in optional activities.
			if not Flow.begin_activity(activity) or not Flow.close_activity(activity, 0, 0.0):
				failure = "activity " + activity
				return
		if main._full_story_cash_has_pending() and not main._full_story_ack_month_cash(week - 1):
			failure = "month cash acknowledgement"
			return
		main._begin_month_story_and_render()
		if not GameState.pending_story_queue.is_empty():
			if not _chain():
				return
			continue
		if not main._full_story_advance_week(week) and not GameState.is_game_over:
			failure = "advance"
			return
		result.peak = maxf(result.peak, GameState.get_total_asset_value())
	failure = "calendar did not terminate"


func _chain() -> bool:
	story._queue = GameState.pending_story_queue.duplicate()
	GameState.pending_story_queue.clear()
	for k in 32:
		if story._queue.is_empty():
			if Flow.close_chain():
				return true
			failure = "close chain"
			return false
		var id := EventManager.live_event_variant_id(str(story._queue.pop_front()))
		var event: Dictionary = story._localized_story_event(id).duplicate()
		if event.is_empty() or not Flow.bind_current_live_root(id):
			failure = "bind " + id
			return false
		story._current = event
		var visible := story._visible_choice_indices(event)
		_story_occurrence_id = "%s:%s" % [GameState.turn, id]
		var idx := _policy_index(event, visible)
		if idx < 0:
			failure = "no choice " + id
			return false
		var choice: Dictionary = event.choices[idx]
		var expr := GameState.is_expression_choice(choice)
		var follow := story._choice_follow_up_id(choice, id, idx)
		var baseline := EventManager.narrative_commitment_contract(id, GameState.turn)
		var owns := not baseline.is_empty() and not GameState.has_weekly_commitment_for_turn(GameState.turn)
		var before := GameState.weekly_commitment_snapshot(str(baseline.get("person_id",""))) if owns else {}
		var money: float = GameState.money
		var eligible_decision := Rhythm.offers_decision(event.choices, visible)
		if not GameState.apply_choice(event, choice):
			failure = "apply " + id
			return false
		if not expr:
			GameState.event_log.back()["offered_decision"] = eligible_decision
		story._pending_result_choice_index = idx
		if not expr and Causal.is_owned_event(id):
			if not GameState.record_chapter5_causal_choice(id, idx).get("ok"):
				failure = "causal " + id
				return false
			follow = ""
			story._queue_chapter5_same_turn_ingress()
		if not expr and GameState.chapter5_finale_is_owned_event(id):
			if not GameState.record_chapter5_finale_choice(id, idx).get("ok"):
				failure = "finale " + id
				return false
			follow = ""
			story._queue_chapter5_finale_same_turn_ingress()
		if not expr:
			main.DEMO_CORE_LOOP_V2.note_post_demo_application_result(id, idx)
			if owns:
				var forgone: Array[int] = visible.duplicate()
				forgone.erase(idx)
				GameState.record_story_weekly_commitment(id, idx, before, forgone, baseline)
		if not Flow.close_result(id, idx, expr):
			failure = "result " + id
			return false
		if not follow.is_empty():
			story._queue.push_front(follow)
		result.events += 1
		if id == "startup_opportunity" and idx == 0:
			result.founded = true
			result.found_week = GameState.turn
			if not GameState.flags.get("startup_founded") or GameState.money != money - 3_000_000:
				failure = "founder capital transaction"
				return false
		if id == "startup_acquisition_offer":
			result.offered = true
			result.offer_week = GameState.turn
			if idx != 0 or GameState.money != money + 3_200_000_000:
				failure = "acquisition transaction"
				return false
		result.peak = maxf(result.peak, GameState.get_total_asset_value())
	failure = "cycle"
	return false
