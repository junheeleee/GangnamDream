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
	func _enter_minigame_overlay(_overlay: Node = null) -> void:
		_minigame_overlay_active = true
	func _exit_minigame_overlay() -> void:
		_minigame_overlay_active = false
	# This calendar driver has no HUD or next-week button to hide.
	func _full_story_seal_surface() -> void:
		pass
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
var seeded_first_scene := false
var trace_choices := false

func _ready() -> void:
	add_child(main)
	GameState.game_over.connect(func(value): ending = str(value))
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var run_seed := int(args[0])
	trace_choices = "--trace-choices" in args
	var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1])).profiles[0]
	var started := Time.get_ticks_msec()
	_profile_id = str(template.id)
	_set_language(str(template.locale))
	seed(run_seed)
	GameState.start_new_game()
	main.investment_system.initialize()
	_profile = template.duplicate(true)
	_profile.seed = run_seed
	result = {"seed": run_seed, "founded": false, "offered": false,
		"peak": GameState.get_total_asset_value(), "events": 0, "activities": {}}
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
	result.terminal_assets = GameState.get_total_asset_value()
	result.peak = maxf(result.terminal_assets, maxf(result.peak, GameState.peak_asset))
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
		if GameState.chapter5_finale_ending_ready():
			GameState.consume_chapter5_finale_ending_check()
			main._check_game_over_with_monotonic_story_state()
			continue
		if main._full_story_cash_has_pending() and not main._full_story_ack_month_cash(week - 1):
			failure = "month cash acknowledgement"
			return
		main._begin_month()
		# The UI replay presses Continue. The bulk run acknowledges the reading
		# here so its normal completion handler resumes this same calendar week.
		var reading := main.get_node_or_null("YearOneReading")
		if reading:
			reading.finished.emit()
			reading.free()
		var invitation := main.get_node_or_null("YearOneInvitation")
		if invitation:
			var button := _invitation_button(invitation)
			if not button or button.disabled:
				failure = "no available invitation choice at W%d" % week
				return
			button.pressed.emit()
			if not invitation.is_queued_for_deletion():
				failure = "invitation did not close at W%d" % week
				return
			# The calendar runs without idle frames. Retire the closed prompt
			# before the next invitation checks whether one is already open.
			invitation.free()
		# StoryMode returns through a different product router from week opening.
		# Its first operation settles immediate endings (including the sale).
		while not GameState.pending_story_queue.is_empty():
			if not seeded_first_scene:
				seed(int(result.seed))
				seeded_first_scene = true
			if not _chain():
				return
			main.investment_system.initialize()
			main._continue_after_story()
			if GameState.is_game_over:
				return
		var activity := Flow.pending_activity_id()
		if not activity.is_empty():
			if not _play_activity(activity):
				failure = "activity " + activity
				return
			main._continue_after_story()
			if GameState.is_game_over:
				return
		# The bulk policy completes scheduled loads only. No optional overtime.
		var kind := Flow.fieldwork_due(week)
		if not kind.is_empty():
			var labor := preload("res://systems/LivingBudget.gd")
			if not labor.record_shift(week, kind, labor.load_size(kind, labor.passes()), 0):
				failure = "incomplete booked work"
				return
		if not main._full_story_advance_week(week) and not GameState.is_game_over:
			failure = "advance"
			return
		result.peak = maxf(result.peak, GameState.get_total_asset_value())
	failure = "calendar did not terminate"


# Use the same product session, signed trade book and exit signal as the
# keyboard witness. At zero bets the three gambling activities still open and
# close normally, so travel/regulars/visit state belongs to the real scene.
func _play_activity(name: String) -> bool:
	var before: float = GameState.money
	match name:
		"racetrack":
			if not is_instance_valid(main.racetrack):
				main.racetrack = preload("res://scenes/RaceTrack.gd").new()
				main.add_child(main.racetrack)
				main.racetrack.closed.connect(main._on_racetrack_closed)
			main._open_racetrack()
			main.racetrack._on_exit()
		"holdem":
			if not is_instance_valid(main.holdem_club):
				main.holdem_club = preload("res://scenes/HoldemClub.gd").new()
				main.add_child(main.holdem_club)
				main.holdem_club.closed.connect(main._on_holdem_closed)
			main._open_holdem()
			main.holdem_club._pad_leave()
		"jeongseon_casino":
			if not is_instance_valid(main.jeongseon_casino):
				main.jeongseon_casino = preload("res://scenes/JeongseonCasino.gd").new()
				main.add_child(main.jeongseon_casino)
				main.jeongseon_casino.closed.connect(main._on_jeongseon_casino_closed)
			main._open_jeongseon_casino()
			main.jeongseon_casino._close()
		"trading_floor":
			if not is_instance_valid(main.trading_floor):
				main.trading_floor = preload("res://scenes/TradingFloor.gd").new()
				main.trading_floor.setup(main.investment_system)
				main.add_child(main.trading_floor)
				main.trading_floor.closed.connect(main._on_trading_floor_closed)
			main._open_trading_floor()
			var board: Node = main.trading_floor
			for order in _trading_plan(board):
				var asset := str(order[1])
				board._select(asset)
				if order[0] == "buy":
					var amount := int(floor(float(GameState.money) * float(order[2])))
					var price := float(GameState.market_prices.get(asset, 0.0))
					if amount >= int(ceil(float(board._min_invest(asset, price)))):
						board._do_buy(amount)
				elif order[0] == "sell":
					board._do_sell(float(order[2]))
				else:
					return false
			board._on_close()
		_:
			return false
	var receipt: Dictionary = Flow.snapshot().activity_receipts.get(str(GameState.turn), {})
	result.activities[name] = int(result.activities.get(name, 0)) + 1
	if trace_choices:
		print("COHORT_ACTIVITY ", GameState.turn, " ", name, " ", before, " ", GameState.money, " ", JSON.stringify(receipt))
	return Flow.pending_activity_id().is_empty() and receipt.get("status") in ["closed", "cancelled"]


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
		var records_scene: bool = "continuous_scene_fragment" not in event.get("tags", [])
		var first_bill: bool = id == story.DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID
		if records_scene and not first_bill:
			GameState.record_run_scene_seen(id)
		var visible := story._visible_choice_indices(event)
		_story_occurrence_id = "%s:%s" % [GameState.turn, id]
		var idx := story._direct_continue_choice_index()
		if idx < 0:
			idx = _policy_index(event, visible)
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
			var lesson_chart := Flow.append_lesson_chart(id, idx)
			if not lesson_chart.is_empty():
				story._queue.push_front(lesson_chart)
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
		if records_scene and first_bill:
			GameState.record_run_scene_seen(id)
		if not follow.is_empty():
			story._queue.push_front(follow)
		if trace_choices:
			print("COHORT_TRACE ", JSON.stringify({"week": GameState.turn, "id": id, "choice": idx, "cash": GameState.money, "total": GameState.get_total_asset_value(), "health":GameState.health,"mental":GameState.mental,"flags":GameState.flags.get("monthly_economy_turn"), "skill": GameState.investment_skill, "rep": GameState.reputation}))
		result.events += 1
		if id == "startup_opportunity" and idx == 0:
			result.founded = true
			result.found_week = GameState.turn
			if not GameState.flags.get("startup_founded") or GameState.money != money - 3_000_000:
				failure = "founder capital transaction"
				return false
		if id == GameState.FOUNDER_CONTRACT.OFFER:
			result.offer_event = id
			result.offered = true
			result.offer_week = GameState.turn
		if id in ["startup_acquisition_offer", GameState.FOUNDER_CONTRACT.SALE]:
			result.offered = true
			result.sale_week = GameState.turn
			if id == "startup_acquisition_offer":
				result.offer_event = id
				result.offer_week = GameState.turn
			if idx != 0 or GameState.money != money + 3_200_000_000:
				failure = "acquisition transaction"
				return false
		result.peak = maxf(result.peak, GameState.get_total_asset_value())
	failure = "cycle"
	return false
