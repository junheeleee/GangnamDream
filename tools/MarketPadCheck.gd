extends "res://tools/FullGameRuntimeTrace.gd"
## Synthetic pad events in real controls. Separate from the policy campaigns.
## Use StoryNameplateBootstrap with a fresh namespace. No physical hardware required.
const FLOW_PAD := preload("res://systems/FullStoryFlow.gd")
const GUIDE := preload("res://scenes/TutorialOverlay.gd")
const TRACK_PAD := preload("res://scenes/RaceTrack.gd")
const DOWN := JOY_BUTTON_DPAD_DOWN
const UP := JOY_BUTTON_DPAD_UP
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const LEFT := JOY_BUTTON_DPAD_LEFT
const OK_PAD := JOY_BUTTON_A
const BACK := JOY_BUTTON_B
const TABLES := {
	"RaceTrack": ["_pad_horse_idx", "_pad_stake_idx", "_bet_type", "_picks", "_race_tools"],
	"HoldemClub": ["_buy_in", "_pad_action_idx"],
	"BaccaratTable": ["_pad_cursor_idx", "_active_stake", "_choosing_chip", "_bet_p", "_bet_b", "_bet_pp"],
	"BigWheelGame": ["_pad_seg_idx", "_stake", "_pad_focus_spin", "_bet_segment"],
	"DaiSaiTable": ["_pad_simple_idx", "_stake", "_pad_mode", "_bet_type", "_selected"],
	"RouletteTable": ["_pad_outside_idx", "_stake", "_pad_mode", "_pad_number", "_bet_amount"],
	"SlotMachineGame": ["_active_stake"],
	"BlackjackTable": ["_stake", "_pad_action_idx"],
	"JeongseonCasino": ["_pad_game_idx"],
}
var checks := 0
var failures := 0
var surface: Control
var shots := OS.get_environment("MARKET_PAD_SHOTS")


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(2)
		return
	await frames(4)
	LocaleManager.set_language(OS.get_environment("TARGET_LANG") if OS.has_environment("TARGET_LANG") else "ko")
	GameState.start_new_game()
	GameState.flags[FLOW_PAD.STATE_KEY] = {"profile": FLOW_PAD.PROFILE_FULL}
	GameState.flags["investment_lesson_1"] = true
	GameState.monthly_income = 3000000
	if not shots.is_empty() and OS.has_environment("PAD_SIZE"):
		var dims := OS.get_environment("PAD_SIZE").split("x")
		get_window().size = Vector2i(int(dims[0]), int(dims[1]))
		await frames(4)
		expect(get_window().size == Vector2i(int(dims[0]), int(dims[1])), "capture size")
	for id in ["scalping", "holdem", "slot", "racetrack", "bigwheel", "roulette", "baccarat", "blackjack", "daisai"]:
		GUIDE._seen[id] = true
	print("MARKET_PAD_BEGIN ", LocaleManager.language, " ", get_window().size, " ", Input.get_connected_joypads())
	await trading()
	await public_report()
	await scalping()
	for id: String in TABLES:
		await open_surface(id)
		await table_focus(id)
		await close_surface()
	await stands()
	await rooms()
	await lobby()
	await vip_match()
	await chart_analysis()
	await frames(35)
	await _release_audio_for_exit()
	await preload("res://tools/AudioMixClock.gd").drain(get_tree())
	print("MARKET_PAD_END checks=", checks, " failures=", failures)
	get_tree().quit(int(failures > 0))


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("MARKET_PAD_FAIL ", label, " owner=", key())


func frames(count := 3) -> void:
	for i in count:
		await get_tree().process_frame


func press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)


func axis(id: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = id
	event.axis_value = value
	Input.parse_input_event(event)
	await frames(2)


func wobble(id: JoyAxis) -> void:
	for value in [0.56, 0.44, 0.58, 0.46, 0.56, 0.0]:
		await axis(id, value)


# Real pads can deliver shoulders and a face button in the same frame.
func chord(buttons: Array) -> void:
	for down: bool in [true, false]:
		for code: int in buttons:
			var event := InputEventJoypadButton.new()
			event.button_index = code
			event.pressed = down
			Input.parse_input_event(event)
		await frames(2)


func key() -> String:
	var focus := get_viewport().gui_get_focus_owner()
	return str(focus.get_meta("trading_focus_key", focus.name)) if focus else "-"


func capture(id: String) -> void:
	if shots.is_empty() or DisplayServer.get_name() == "headless":
		return
	await frames(12)
	await RenderingServer.frame_post_draw
	expect(get_viewport().get_texture().get_image().save_png(shots.path_join(id + ".png")) == OK, id)


func open_surface(id: String, cash := 6193163) -> void:
	GameState.money = cash
	surface = load("res://scenes/" + id + ".gd").new()
	if id == "TradingFloor":
		var market := preload("res://systems/InvestmentSystem.gd").new()
		add_child(market)
		market.initialize()
		surface.setup(market)
	add_child(surface)
	await frames()
	surface.open()
	await frames(16)
	expect(surface.is_visible_in_tree(), id + " did not open")


func close_surface() -> void:
	if surface.has_method("_on_exit"):
		surface._on_exit()
	elif surface.has_method("_close_session"):
		surface._close_session()
	elif surface.has_method("_close"):
		surface._close()
	surface.queue_free()
	await frames(5)


# Walk every enabled action with user input, including an empty archive.
# The rear table uses a semantic cursor; the room owns the sole GUI focus.
func _walk_replay(box: Control) -> void:
	var viewport := get_viewport()
	var entry: Button = box._rows[0][1]
	expect(viewport.gui_get_focus_owner() == entry and box._hint.text.contains(box.word("next_horse")), "archive entry focus/hint")
	expect(not surface.is_processing_input() and not surface.is_processing_unhandled_input(), "table input still active")
	for row in box._rows:
		var seen := []
		var start := viewport.gui_get_focus_owner()
		for step in row.size():
			var button := viewport.gui_get_focus_owner()
			expect(button in row and button not in seen and not button.disabled, "unreachable or repeated study control")
			if not is_instance_valid(button):
				return
			seen.append(button)
			var ring := button.get_theme_stylebox("focus") as StyleBoxFlat
			expect(ring != null and ring.border_width_top >= 3, "archive focus too thin")
			await press(RIGHT)
		expect(viewport.gui_get_focus_owner() == start, "study row failed to wrap")
		await press(DOWN)
	# The bottom actions are wider than the arrows. Return by reversing
	# to the nearest column, then use actual pad movements to get home.
	for step in 4:
		if viewport.gui_get_focus_owner() == entry:
			break
		await press(RIGHT)
	expect(viewport.gui_get_focus_owner() == entry, "study lost focus after full loop")


func _empty_replay() -> void:
	var saved: Dictionary = surface._race
	surface._race = saved.duplicate(true)
	for h in surface._race.horses:
		h.history = []
	# Enter while the stick still points at the analysis tool.
	await press(JOY_BUTTON_X)
	await axis(JOY_AXIS_LEFT_Y, 0.83)
	expect(surface._race_tools == 3, "analysis shortcut unreachable")
	await press(OK_PAD)
	var box := surface.get_node_or_null("RaceLounge")
	expect(is_instance_valid(box), "archive missing on debut")
	if not is_instance_valid(box):
		surface._race = saved
		await axis(JOY_AXIS_LEFT_Y, 0.0)
		return
	await axis(JOY_AXIS_LEFT_Y, 0.89)
	await frames(32)
	expect(get_viewport().gui_get_focus_owner() == box._rows[0][1], "held stick leaked into study")
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	expect(box._duration == 0 and box._actions[2].disabled, "fabricated first replay")
	await press(DOWN)
	expect(get_viewport().gui_get_focus_owner() == box._actions[4], "empty replay trapped down")
	await press(UP)
	expect(get_viewport().gui_get_focus_owner() in box._rows[0], "empty replay trapped up")
	await axis(JOY_AXIS_LEFT_Y, 0.80)
	await press(OK_PAD)
	await axis(JOY_AXIS_LEFT_Y, 0.88)
	await frames(32)
	expect(not surface.has_node("RaceLounge") and surface._race_tools == 3, "held exit changed tool")
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	# Only the right runner has history. Down from the left goes to
	# playback, not the other runner. The right archive remains reachable.
	surface._race.horses[1].history = saved.horses[1].history
	await press(OK_PAD)
	box = surface.get_node_or_null("RaceLounge")
	expect(is_instance_valid(box), "missing mixed history")
	if is_instance_valid(box):
		await press(DOWN)
		expect(get_viewport().gui_get_focus_owner() in box._actions, "crossed to other runner's history")
		await press(DOWN)
		await press(RIGHT)
		await press(DOWN)
		expect(get_viewport().gui_get_focus_owner() in box._cols[1].arrows, "missed playable side")
		await press(BACK)
	surface._race = saved
	await press(BACK)
	expect(surface._race_tools == -1 and surface.is_processing_input(), "failed to leave analysis tool")



func _study_controls() -> void:
	var snapshot := [surface._race.duplicate(true), surface._world.duplicate(true), surface._rng.state,
		surface._picks.duplicate(), surface._pad_stake_idx, surface._tip.duplicate(true),
		GameState.money, GameState.addiction_tendency, surface._current_odds()]
	await press(JOY_BUTTON_RIGHT_STICK)
	var box := surface.get_node_or_null("RaceLounge")
	expect(is_instance_valid(box), "R3 archive")
	if not is_instance_valid(box):
		return
	expect(box._cols[0].gate == 0 and box._cols[1].gate == 1, "archive did not follow ticket")
	expect(box._duration > 0 and box._playing, "archive missing prior races")
	for brand in [ControllerHints.Brand.PLAYSTATION, ControllerHints.Brand.NINTENDO, ControllerHints.Brand.XBOX]:
		ControllerHints.force_brand_for_qa(brand)
		expect(box._actions[2].text.begins_with("[%s]" % ControllerHints.west())
			and box._actions[4].text.begins_with("[%s]" % ControllerHints.east())
			and box._hint.text.contains("[%s]" % ControllerHints.north()), "wrong archive button hints")
	ControllerHints.clear_qa_override()
	await capture("private_archive")
	await _walk_replay(box)
	await press(JOY_BUTTON_X)
	var mark: float = box._at
	await frames(4)
	expect(not box._playing and box._at == mark, "archive pause")
	await press(JOY_BUTTON_Y)
	expect(box._at < mark and box._playing, "bend shortcut")
	expect(box._cols[0].heading.text == box.word("scout"), "bend shown before replay")
	box._process(5.0)
	expect(box._cols[0].heading.text != box.word("scout"), "observed line was not explained")
	await press(JOY_BUTTON_Y)
	expect(box._cols[0].heading.text == box.word("scout"), "rewind retained a stale line")
	await press(OK_PAD)
	expect(box._cols[0].gate == 2 and box._cols[1].gate == 1, "duplicate runner in review")
	var at: int = box._cols[0].index
	await axis(JOY_AXIS_LEFT_Y, 0.81)
	await axis(JOY_AXIS_LEFT_Y, 0.0)
	expect(get_viewport().gui_get_focus_owner() == box._rows[1][1], "stick did not move once")
	await press(OK_PAD)
	expect(box._cols[0].index == (at + 1) % 6, "race selector")
	await press(RIGHT)
	await press(OK_PAD)
	await press(DOWN)
	expect(get_viewport().gui_get_focus_owner() in box._actions, "playback row unreachable")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.95)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await press(BACK)
	expect(not surface.has_node("RaceLounge") and surface.is_processing_unhandled_input(), "archive stole table")
	expect(surface._race_tools == -1 and get_viewport().gui_get_focus_owner() == null, "R3 left a stale cursor")
	for button in [JOY_BUTTON_X, DOWN, OK_PAD]:
		await press(button)
	expect(surface.has_node("RaceLounge"), "archive not available in tools")
	await press(BACK)
	expect(surface._race_tools == 3 and surface._study_button.is_visible_in_tree(), "tool cursor not restored")
	await press(BACK)
	await _empty_replay()
	expect(surface._race_tools == -1 and snapshot == [surface._race, surface._world, surface._rng.state,
		surface._picks, surface._pad_stake_idx, surface._tip, GameState.money,
		GameState.addiction_tendency, surface._current_odds()], "review changed table, price, selection or funds")


func stands() -> void:
	var week := int(GameState.turn)
	GameState.turn = 160
	GameState.flags["gamble_high_room_accepted"] = true
	GameState.flags["gamble_high_stakes_seen"] = true
	GameState.money = 31000000
	surface = TRACK_PAD.new()
	add_child(surface)
	await frames()
	# Build real prior starts in an isolated roster with no player charges.
	var earlier := {}
	var generator := RandomNumberGenerator.new()
	generator.seed = 812738
	for past_week in 48:
		var card := TRACK_PAD.HW.make_card(earlier, generator, 55, past_week + 1)
		TRACK_PAD.HW.record(earlier, card, TRACK_PAD.HR.simulate(card, generator), past_week + 1)
	GameState.flags["horse_world"] = JSON.parse_string(JSON.stringify(earlier))
	surface.open()
	await frames()
	await press(OK_PAD)
	surface._open_study()
	expect(not surface.has_node("RaceLounge"), "archive visible in entry seats")
	var picked: Array = surface._picks.duplicate()
	var old_state: int = surface._rng.state
	surface._consult_dealer()
	expect(surface._rng.state == old_state, "tip rerolled a race")
	var cash := int(GameState.money)
	for button in [JOY_BUTTON_X, OK_PAD]:
		await press(button)
	var seats := surface.get_node_or_null("CasinoSheet")
	expect(is_instance_valid(seats) and seats.controls.size() == 4, "three available seats")
	if not is_instance_valid(seats):
		await close_surface()
		return
	await press(DOWN)
	await capture("club_view")
	await press(DOWN)
	await capture("stands")
	await press(BACK)
	expect(surface._seat == "entry" and surface._picks == picked and surface._session_stakes[0] == 10000, "cancel changed ticket")
	for button in [JOY_BUTTON_X, OK_PAD, DOWN, DOWN, OK_PAD]:
		await press(button)
	expect(surface._seat == "private" and surface._session_stakes[0] == 10000000 and GameState.money == cash, "choosing private cost cash")
	await capture("lounge")
	await press(OK_PAD)
	expect(surface.has_node("CasinoSheet") and GameState.money == cash, "missing price confirmation")
	await capture("price")
	await press(OK_PAD)
	expect(surface._phase == TRACK_PAD.Phase.BETTING and surface._picks == picked and GameState.money == cash, "private ticket auto-bought")
	for button in [JOY_BUTTON_X, OK_PAD, OK_PAD]:
		await press(button)
	expect(surface._seat == "entry" and surface._pad_stake_idx == 0 and surface._tip_seen and surface._picks == picked, "return to standard lost form")
	var start_rng: int = surface._rng.state
	for button in [JOY_BUTTON_X, OK_PAD, DOWN, OK_PAD]:
		await press(button)
	expect(surface._seat == "high_stakes" and surface._session_stakes[0] == 100000 and surface._seat_button.visible, "high room missing")
	surface._open_study()
	expect(not surface.has_node("RaceLounge"), "archive visible in high seats")
	await capture("club")
	for button in [JOY_BUTTON_X, OK_PAD, DOWN, DOWN, OK_PAD, BACK, RIGHT, RIGHT, OK_PAD, DOWN, OK_PAD, DOWN, OK_PAD]:
		await press(button)
	expect(surface._picks.size() == 3 and surface._seat == "private" and surface._rng.state == start_rng, "seat change rerolled race")
	await _study_controls()
	surface.skip_countdown_for_smoke = true
	for button in [OK_PAD, RIGHT, OK_PAD]:
		await press(button)
	expect(surface._phase == TRACK_PAD.Phase.RACE and int(GameState.money) == cash - 10000000, "private payment not exactly once")
	await frames(70)
	await capture("private_live")
	var finish: Array = surface._finish.duplicate()
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	expect(surface._speed == 3 and surface._finish == finish, "speed changed the result")
	# Headless runs can process thousands of frames per second. Bound the
	# wait in simulation seconds, using the same clock as the animation.
	var finish_timeout := get_tree().create_timer(10.0)
	while surface._phase == TRACK_PAD.Phase.RACE and finish_timeout.time_left > 0.0:
		await frames(1)
	expect(surface._phase == TRACK_PAD.Phase.RESULT and surface._completed_races == 1, "finish missing")
	var expected := int(TRACK_PAD.HR.payout_trifecta(surface._race, 0, 1, 2, 10000000, finish))
	expect(int(GameState.money) == cash - 10000000 + expected, "private payout changed")
	var ranks := surface.find_child("TicketFinishRanks", true, false) as Label
	expect(is_instance_valid(ranks) and ranks.is_visible_in_tree() and ranks.size.y >= ranks.get_line_height()
		and ranks.text.count("·") == 2 and not ranks.text.contains("#0"), "private finish ranks missing or clipped")
	var splits := surface.find_child("SplitRanks", true, false) as Label
	expect(is_instance_valid(splits) and splits.is_visible_in_tree() and splits.size.x >= 104.0
		and splits.text.count("→") == 2, "missing live-to-finish ranks")
	await capture("private_result")
	var book: Dictionary = surface._world.notebook
	expect(book.months == 1 and book.counts.size() == 3 and book.net == expected - 10003000,
		"three horses or the tip changed the number of paid months or cash")
	const Words := preload("res://scenes/ui/CasinoSheet.gd")
	var rules := str(GUIDE._get_slides("racetrack").front().body)
	expect(rules.contains(Words.line("exacta_rule")) and rules.contains(Words.line("exacta")), "exacta missing from rules")
	expect(surface._recipient().is_empty(), "stranger received a ticket")
	GameState.flags["daeun_romance_started"] = true
	surface._render()
	await frames()
	expect(surface._recipient() == "daeun", "missing optional partner message")
	GameState.flags["daeun_ended"] = true
	expect(surface._recipient().is_empty(), "ex received a ticket")
	GameState.flags.erase("daeun_romance_started")
	GameState.flags.erase("daeun_ended")
	GameState.flags["jiyeon_romance_started"] = true
	GameState.flags["arc_jiyeon_year4_call_seen"] = true
	surface._render()
	await frames()
	expect(surface._recipient() == "jiyeon" and surface.Visits.channel("jiyeon", GameState.turn) == "busan", "long distance partner missing")
	await press(LEFT)
	expect(surface._pad_result_idx == 2 and not surface.has_node("RaceLounge"), "sharing control not reachable")
	await press(OK_PAD)
	expect(not surface._reply.is_empty() and book.last_text == "jiyeon" and surface._recipient().is_empty()
		and int(GameState.money) == cash - 10000000 + expected, "sharing paid, repeated or lost the reply")
	await capture("race_reply")
	var notes := surface.find_child("RaceNotebook", true, false) as Control
	expect(notes != null and notes.get_child_count() == 3, "missing horse/line/reply")
	if is_instance_valid(notes):
		var end := notes.get_global_rect().end.y
		expect(end <= notes.get_parent().get_global_rect().end.y + 0.1, "notebook overflow")
		expect(end < surface._content.get_child(-1).get_global_rect().position.y, "notes overlapped actions")
	GameState.flags.erase("jiyeon_romance_started")
	GameState.flags.erase("arc_jiyeon_year4_call_seen")
	await press(LEFT)
	var settled := [GameState.money, GameState.addiction_tendency, surface._rng.state, surface._world.duplicate(true)]
	for cancel in [true, false]:
		await press(JOY_BUTTON_X)
		expect(surface._replaying and surface._phase == TRACK_PAD.Phase.RACE, "replay failed to start")
		var watching: int = surface._watch
		await press(DOWN)
		expect(surface._watch != watching, "camera locked")
		await press(JOY_BUTTON_RIGHT_SHOULDER)
		await press(JOY_BUTTON_RIGHT_SHOULDER)
		expect(surface._speed == 0.5, "slow motion missing")
		if cancel:
			await press(BACK)
		else:
			surface._race_t = surface._race_dur + 1.0
			await frames(3)
		expect(not surface._replaying and surface._phase == TRACK_PAD.Phase.RESULT and surface._speed == 3.0, "replay didn't return")
		expect(surface._completed_races == 1 and surface._finish == finish and
			settled == [GameState.money, GameState.addiction_tendency, surface._rng.state, surface._world], "replay settled twice")
	await press(OK_PAD)
	await capture("lounge_return")
	expect(surface._seat == "private" and surface._picks.is_empty(), "next race lost seat")
	var available := int(GameState.money)
	var state: int = surface._rng.state
	var card: Dictionary = surface._race.duplicate(true)
	for button in [JOY_BUTTON_RIGHT_STICK, BACK, JOY_BUTTON_X, OK_PAD, OK_PAD]:
		await press(button)
	expect(surface._seat == "entry" and int(GameState.money) == available and surface._race == card
		and surface._rng.state == state and surface._session_stakes.front() == 10000, "archive return rerolled or charged")
	for button in [RIGHT, OK_PAD, DOWN, OK_PAD]:
		await press(button)
	expect(surface._bet_type == TRACK_PAD.BetType.EXACTA and surface._picks == [0, 1]
		and surface._current_odds() == TRACK_PAD.HR.exacta_odds(card, 0, 1), "exacta order/price")
	await capture("exacta")
	await press(BACK)
	expect(surface._picks == [0], "exacta undo removed both")
	await press(OK_PAD)
	await press(OK_PAD)
	expect(surface._phase == TRACK_PAD.Phase.RACE and GameState.money == available - 10000, "exacta payment")
	var timeout := get_tree().create_timer(10.0)
	while surface._phase == TRACK_PAD.Phase.RACE and timeout.time_left > 0:
		await frames(1)
	var paid := TRACK_PAD.HR.payout_exacta(surface._race, 0, 1, 10000, surface._finish)
	expect(surface._phase == TRACK_PAD.Phase.RESULT and GameState.money == available - 10000 + paid
		and book.months == 1 and book.net == GameState.money - 31000000, "exacta settlement/month")
	await close_surface()
	GameState.turn = week
	GameState.flags.erase("gamble_high_room_accepted")
	GameState.flags.erase("gamble_high_stakes_seen")


func rooms() -> void:
	var week := int(GameState.turn)
	var saved := GameState.flags.duplicate(true)
	GameState.turn = 160
	GameState.flags["gamble_high_room_accepted"] = true
	GameState.flags.erase("gamble_high_stakes_seen")
	for level in [10, 100]:
		await open_surface("HoldemClub", 110000000)
		for step in surface._session_buyins.size():
			if surface._blind_scale == level:
				break
			await press(RIGHT)
		expect(surface._blind_scale == level, "table not reachable")
		if level == 10:
			expect(not GameState.flags.has("gamble_high_stakes_seen"), "preview unlocked a private room")
		await capture("buyin_" + str(level))
		await press(OK_PAD)
		await frames(12)
		expect(surface._hands_played == 1 and GameState.flags.get("gamble_high_stakes_seen", false), "high seat was not recorded")
		await capture("felt_" + str(level))
		# Separate fixtures for all eight portraits, independent of the live draw.
		var regulars := preload("res://systems/HoldemRegulars.gd")
		surface._seated = ["park_driver", "yoon_boss"] if level == 10 else ["do_manager", "han_teacher"]
		surface._apply_seated()
		for reaction in [0, 1]:
			for i in 2:
				var rid := str(surface._seated[i])
				surface._opp[i].tell = regulars.tell_seen(rid, reaction if level == 100 else 1 - reaction)
			surface._render_table()
			surface._show_player_actions()
			await frames(6)
			for i in 2:
				var face := surface.find_child("Face_" + str(surface._seated[i]), true, false) as TextureRect
				expect(is_instance_valid(face) and face.texture.region.position.y == 445 * reaction, "wrong reaction")
				expect(surface._turn_read.contains(surface._opp[i].tell), "second cue missing")
			expect(surface._action_panel.get_global_rect().end.y <= surface.get_global_rect().end.y, "cue displaced actions")
			await capture("regulars_%d_%d" % [level, reaction])
		await close_surface()
	for id in ["BaccaratTable", "BlackjackTable"]:
		await open_surface(id, 25000000)
		expect(surface._vip and not surface.wallet.practice, id + " wrong VIP table")
		expect(surface._session_stakes == [10000, 50000, 100000, 500000, 1000000, 5000000, 10000000], id + " VIP lost ordinary chips")
		surface.wallet.set_limit(50000)
		surface._apply_casino_ladder()
		var chip := int(surface._active_stake if id == "BaccaratTable" else surface._stake)
		expect(chip <= 50000 and surface.wallet.row.limit == 50000, id + " selected chip exceeds budget")
		surface._render()
		await frames()
		await capture("vip_" + id)
		await close_surface()
	GameState.turn = week
	GameState.flags = saved


func trading() -> void:
	await open_surface("TradingFloor")
	var ids: Array = surface._asset_ids()
	var initial: float = GameState.money
	await wobble(JOY_AXIS_LEFT_Y)
	expect(key() == "asset:" + str(ids[1]) and surface._selected == ids[0], "stock wobble")
	await press(OK_PAD)
	expect(surface._selected == ids[1], "stock confirmation")
	if surface._tabs.visible:
		await press(JOY_BUTTON_RIGHT_SHOULDER)
		expect(key() == "tab:orders", "order tab")
		await press(DOWN)
		if key() == "side:sell":
			await press(LEFT)
		await press(DOWN)
	expect(key() == "buy:0", "first ratio")
	await wobble(JOY_AXIS_LEFT_X)
	expect(key() == "buy:1" and surface._ratio_index == 0, "ratio preview")
	await press(OK_PAD)
	expect(surface._ratio_index == 1 and surface.filled_orders() == 0, "one ratio")
	await press(DOWN)
	expect(key() == "review_order", "review button")
	await capture("order")
	await press(OK_PAD)
	expect(surface._review.visible and surface._confirm.has_focus(), "review focus")
	await chord([JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER])
	await wobble(JOY_AXIS_TRIGGER_RIGHT)
	expect(surface._review.visible and surface.filled_orders() == 0 and GameState.money == initial, "shoulders committed an order")
	for d in [UP, DOWN, LEFT, RIGHT, JOY_BUTTON_LEFT_SHOULDER]:
		await press(d)
		expect(surface._review.is_ancestor_of(get_viewport().gui_get_focus_owner()), "review escaped")
	await press(BACK)
	expect(key() == "review_order" and GameState.money == initial and not surface._review.visible, "cancel")
	await press(OK_PAD)
	await press(OK_PAD)
	expect(surface.filled_orders() == 1 and GameState.money == initial - floori(initial / 4), "one 25% fill")
	# Follow the rendered directions back to the sell ticket and bank. No
	# programmatic focus jumps across rows or opening a popup by callback.
	for i in 5:
		if key().begins_with("side:"):
			break
		await press(UP)
	if key() == "side:buy":
		await press(RIGHT)
	expect(key() == "side:sell", "sell tab unreachable")
	await press(OK_PAD)
	await press(DOWN)
	for i in 2:
		if key() == "sell:2":
			break
		await press(RIGHT)
	expect(key() == "sell:2", "full sale unreachable")
	await press(OK_PAD)
	await press(DOWN)
	await press(OK_PAD)
	expect(surface._review.visible and surface._confirm.has_focus(), "sell review")
	await press(OK_PAD)
	expect(surface.filled_orders() == 2 and GameState.money > initial - floori(initial / 4), "one sale")
	expect(key() == "side:sell" and GameState.portfolio.is_empty(), "focus lost on full sale")
	for i in 7:
		if key() == "account":
			break
		await press(LEFT if key() == "close" else UP)
	expect(key() == "account", "account unreachable")
	await press(OK_PAD)
	await press(UP)
	expect(key() == "bank:borrow", "borrow")
	var previous: float = GameState.money
	await press(OK_PAD)
	await press(RIGHT)
	expect(key() == "bank:repay" and GameState.money == previous + surface.BANK_STEP, "repay unreachable")
	await press(OK_PAD)
	expect(key() == "account_close" and GameState.money == previous, "disabled repayment retained focus")
	await press(BACK)
	expect(key() == "account" and not surface._account.visible, "account return")
	surface._on_close()
	await close_surface()


func public_report() -> void:
	const Market := preload("res://systems/InvestmentSystem.gd")
	var saved: Dictionary = GameState.market_context.duplicate(true)
	var previous: Dictionary = GameState.current_job.duplicate(true)
	GameState.current_job = {"id":"job_07"}
	GameState.market_context.erase("desk_issue")
	for n in 4:
		Market.publish_desk(GameState.market_context, GameState.market_prices)
		if Market.public_note("samsung", GameState.market_context).has("actual"):
			break
	await open_surface("TradingFloor")
	surface._select("samsung")
	await frames()
	await press(JOY_BUTTON_LEFT_SHOULDER)
	if surface._tabs.visible:
		expect(key() == "tab:news", "wrong compact tab")
		await press(DOWN)
	await frames()
	expect(key() == "desk_note", "note unavailable")
	await press(OK_PAD)
	expect(surface._reading_previous and surface._review.visible and surface._confirm.has_focus(), "note focus")
	expect(surface._review_amounts.text.contains(surface._desk_word("finance")), "job reading missing")
	expect(surface._confirm.get_global_rect().end.y <= surface.get_global_rect().end.y, "report clipped")
	await capture("earnings")
	await press(BACK)
	expect(key() == "desk_note" and not surface._review.visible and surface.filled_orders() == 0, "note return")
	if not surface._tabs.visible:
		await press(JOY_BUTTON_LEFT_SHOULDER)
		expect(key() == "asset:samsung", "report failed to return to quote")
		await press(JOY_BUTTON_RIGHT_SHOULDER)
		expect(key().begins_with("side:"), "order side unavailable")
	surface._on_close()
	await close_surface()
	GameState.current_job = previous
	GameState.market_context = saved


func scalping() -> void:
	await open_surface("ScalpingGame")
	var first := key()
	await press(DOWN)
	var next := key()
	await press(UP)
	await wobble(JOY_AXIS_LEFT_Y)
	expect(key() == next and next != first, "scalping setup wobble")
	await press(OK_PAD)
	expect(surface._buy_btn.has_focus(), "scalping playing phase")
	await press(OK_PAD)
	expect(surface._sell_btn.has_focus() and surface._trade_history.size() == 1, "buy twice")
	await press(OK_PAD)
	expect(surface._buy_btn.has_focus() and surface._trade_history.size() == 2, "sell twice")
	surface._end_game()
	await frames()
	expect(surface._phase_overlay.is_ancestor_of(get_viewport().gui_get_focus_owner()), "scalping result")
	await close_surface()


func snapshot(id: String) -> Array:
	var row := [GameState.money]
	for property in TABLES[id]:
		row.append(surface.get(property))
	return row.duplicate(true)


func baccarat_cursor() -> bool:
	var active := 0
	for b in surface.find_children("*", "Button", true, false):
		var style := b.get_theme_stylebox("normal") as StyleBoxFlat
		if b.is_visible_in_tree() and style != null and style.border_width_top == 3 and style.border_color == Color("#f0b429"):
			active += 1
	return active == 1


func table_focus(id: String) -> void:
	var vertical := id == "RaceTrack"
	var direction := DOWN if vertical else RIGHT
	var stick := JOY_AXIS_LEFT_Y if vertical else JOY_AXIS_LEFT_X
	var before := snapshot(id)
	await press(direction)
	var single := snapshot(id)
	expect(single != before, id + " no step")
	await press(UP if vertical else LEFT)
	await wobble(stick)
	expect(snapshot(id) == single, id + " stick repeats")
	await press(JOY_BUTTON_Y)
	await frames(8)
	var guide := _active_main_tutorial_overlay(surface)
	expect(is_instance_valid(guide), id + " missing tutorial")
	if not is_instance_valid(guide):
		return
	for d in [direction, DOWN, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]:
		await press(d)
		expect(snapshot(id) == single and guide.is_ancestor_of(get_viewport().gui_get_focus_owner()), id + " help leak " + str(d))
	await chord([JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER])
	expect(snapshot(id) == single and _active_main_tutorial_overlay(surface) == guide, id + " chord escaped help")
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.92)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await axis(stick, 0.88)
	await frames(34)
	expect(snapshot(id) == single and _active_main_tutorial_overlay(surface) == guide, id + " held in help")
	await press(BACK)
	await frames(14)
	await axis(stick, 0.89)
	await axis(stick, 0.0)
	expect(snapshot(id) == single and _active_main_tutorial_overlay(surface) == null, id + " after help")
	expect(get_viewport().gui_get_focus_owner() == null, id + " dual cursor")
	match id:
		"RaceTrack":
			for i in 4:
				if surface._bet_type == TRACK_PAD.BetType.TRIFECTA:
					break
				await press(RIGHT)
			var picks := []
			for i in 3:
				picks.append(surface._pad_horse_idx)
				await press(OK_PAD)
				expect(surface._picks == picks and surface._phase == TRACK_PAD.Phase.BETTING, "ticket order")
				await press(DOWN)
			await capture("ticket")
			await press(BACK)
			picks.pop_back()
			expect(surface._picks == picks and GameState.money == single[0], "undo last pick")
		"BaccaratTable":
			var chip: int = surface._active_stake
			for d in [OK_PAD, LEFT, OK_PAD, DOWN, OK_PAD]:
				await press(d)
			expect(surface._total_bet() == chip * 3 and GameState.money == single[0], "chip inputs")
			expect(baccarat_cursor(), "only one bet cursor")
			await capture("chips")
			await press(JOY_BUTTON_X)
			await press(LEFT)
			expect(baccarat_cursor() and surface._choosing_chip, "only one chip cursor")
			await capture("selector")
			await press(OK_PAD)
			expect(surface._total_bet() == chip * 3 and not surface._choosing_chip, "chip chooser")
			for value in [0.57, 0.44, 0.59, 0.82, 0.95, 0.9, 0.0]:
				await axis(JOY_AXIS_TRIGGER_RIGHT, value)
			expect(GameState.money == single[0] - chip * 3, "one trigger, one deal")
			await frames(220)
		"DaiSaiTable":
			await press(OK_PAD)
			var chosen: int = surface._bet_type
			await press(DOWN)
			expect(surface._bet_type == chosen and surface._pad_current_bet().type != chosen, "dice cursor changed wager")
			await capture("dice")
		"RouletteTable":
			await press(OK_PAD)
			var amount: int = surface._bet_amount
			await press(RIGHT)
			expect(amount > 0 and surface._bet_amount == amount, "roulette moved wager")
			var marked := 0
			for entry in surface._bet_btn_refs:
				if entry.btn.text.begins_with("✓"):
					marked += 1
			expect(marked == 1, "roulette must mark the wager once")
			await capture("roulette")
		"BigWheelGame":
			await press(OK_PAD)
			expect(surface._pad_focus_spin and surface._bet_segment == single[1] and GameState.money == single[0], "wheel auto spin")


# The casino starts with its own budget sheet. Exercise the real siblings
# (lobby, table, warning) to catch input reaching an inactive layer.
func lobby() -> void:
	var area := Control.new()
	add_child(area)
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var table := preload("res://scenes/BaccaratTable.gd").new()
	var hub := preload("res://scenes/JeongseonCasino.gd").new()
	area.add_child(table)
	hub.baccarat_table = table
	area.add_child(hub)
	await frames()
	var initial: float = GameState.money
	hub.open()
	await frames(12)
	var sheet := hub.get_node_or_null("CasinoSheet")
	expect(is_instance_valid(sheet), "budget absent")
	if not is_instance_valid(sheet):
		area.queue_free()
		return
	var slider: HSlider = sheet.controls[0]
	var start := slider.value
	await wobble(JOY_AXIS_LEFT_X)
	expect(slider.has_focus() and slider.value == start + 1 and hub._pad_game_idx == 0, "budget changed lobby")
	await press(LEFT)
	await press(OK_PAD)
	expect(sheet.controls.back().has_focus() and table._total_bet() == 0, "budget auto-accepted")
	await press(OK_PAD)
	expect(hub.visible and not table.visible and not hub.has_node("CasinoSheet"), "budget opened table")
	for i in hub._game_entries.size():
		if hub._game_entries[hub._pad_game_idx].tutorial_id == "baccarat":
			break
		await press(RIGHT)
	var index := hub._pad_game_idx
	await press(OK_PAD)
	expect(table.visible and not hub.visible and table._total_bet() == 0, "table auto bet")
	expect(table._active_stake <= table.wallet.row.limit, "first chip above budget")
	for d in [JOY_BUTTON_X, RIGHT, RIGHT, OK_PAD]:
		await press(d)
	expect(table._active_stake > table.wallet.row.limit and table._total_bet() == 0, "explicit over-limit chip selection")
	await press(OK_PAD)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	var warning := table.get_node_or_null("CasinoSheet")
	expect(is_instance_valid(warning), "over-budget warning absent")
	if is_instance_valid(warning):
		await press(RIGHT)
		await press(DOWN)
		expect(warning.is_ancestor_of(get_viewport().gui_get_focus_owner()) and table._pad_cursor_idx == 0, "warning leak")
		await press(BACK)
		expect(table.visible and table._total_bet() == table._active_stake and GameState.money == initial, "warning lost chips")
	await press(BACK)
	expect(table.visible and table._total_bet() == 0, "clear also left")
	await press(BACK)
	expect(hub.visible and not table.visible and hub._pad_game_idx == index and GameState.money == initial, "lobby return")
	await press(BACK)
	area.queue_free()
	await frames()


func vip_match() -> void:
	const Card := preload("res://systems/CasinoInvitation.gd")
	const BJ := preload("res://scenes/BlackjackTable.gd")
	const BC := preload("res://scenes/BaccaratTable.gd")
	var saved := GameState.flags.duplicate(true)
	var turn := int(GameState.turn)
	GameState.flags["gamble_high_room_accepted"] = true
	GameState.flags.erase(Card.KEY)
	GameState.flags.erase("casino_evening")
	var date := [GameState.year, GameState.month]
	GameState.year = 2029
	GameState.month = 2
	GameState.turn = 152
	GameState.money = 25000000
	var area := Control.new()
	add_child(area)
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hub := preload("res://scenes/JeongseonCasino.gd").new()
	var bj := BJ.new()
	var bc := BC.new()
	area.add_child(bj)
	area.add_child(bc)
	hub.blackjack_table = bj
	hub.baccarat_table = bc
	area.add_child(hub)
	await frames()
	hub.open()
	await frames(10)
	await press(OK_PAD)
	await press(OK_PAD)
	await frames(8)
	# The budget is a slider. Its accept button needs a separate confirmation.
	if hub.has_node("CasinoSheet"):
		await press(OK_PAD)
	expect(hub._record_button.visible and not hub.wallet.row.is_empty(), "VIP unavailable")
	await capture("casino_floor")
	var initial := int(GameState.money)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.95)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(6)
	var paper := hub.get_node_or_null("CasinoSheet")
	expect(is_instance_valid(paper) and paper.controls.size() == 3, "invitation not reachable with RT")
	if not is_instance_valid(paper) or paper.controls.size() != 3:
		area.queue_free()
		return
	await capture("vip_invite")
	var selected := hub._pad_game_idx
	await press(RIGHT)
	await press(RIGHT)
	expect(paper.controls.back().has_focus() and hub._pad_game_idx == selected, "invitation double focus")
	await press(OK_PAD)
	await frames()
	expect(bc.visible and int(GameState.money) == initial and Card.record().is_empty(), "invitation charged on entry")
	await press(BACK)
	await frames()
	expect(hub.has_node("CasinoSheet") and Card.record().is_empty(), "empty table stamped")
	for n in 3:
		if n == 0:
			await press(RIGHT)
			await press(RIGHT)
		await press(OK_PAD)
		await frames(6)
		var start := int(GameState.money)
		var id := "blackjack" if n == 1 else "baccarat"
		expect(hub.wallet.invitation == id and not hub.wallet.stamped, "wrong invited table " + id)
		if id == "baccarat":
			await press(OK_PAD)
			await axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)
			await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		else:
			if bj._lesson_open:
				await press(OK_PAD)
			await press(OK_PAD)
		var stamp_timeout := get_tree().create_timer(320.0 / 60.0)
		while not hub.wallet.stamped and stamp_timeout.time_left > 0.0:
			if bj.visible and bj._phase == BJ.Phase.PLAYER_TURN:
				if bj._available_pad_actions()[bj._pad_action_idx] != "stand":
					await press(RIGHT)
				else:
					await press(OK_PAD)
			await frames(1)
		if not hub.wallet.stamped:
			print("NO STAMP ", hub.wallet.row, " ", bj._phase, " ", bj._stake, " ", bc._phase, " ", bc._active_stake)
			expect(false, "no stamp at " + id)
			area.queue_free()
			return
		await frames(10)
		await press(OK_PAD)
		await frames(8)
		var card := Card.record()
		expect(card.marks.size() == n + 1 and card.marks.back() == signi(int(GameState.money) - start), "bad VIP settlement")
		expect(hub.has_node("CasinoSheet") and hub._session_rounds == n + 1, "no invitation after result")
		if n == 0:
			await capture("vip_next")
			await press(BACK)
			var log: Dictionary = JSON.parse_string(JSON.stringify(card))
			GameState.flags[Card.KEY] = log
			await axis(JOY_AXIS_TRIGGER_RIGHT, 0.9)
			await axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
			expect(Card.next_table(log) == "blackjack" and hub.has_node("CasinoSheet"), "lost resume")
	await capture("vip_finish")
	expect(Card.record().played == 1 and not Card.can_start(Card.record()), "repeat match")
	expect(int(hub.wallet.row.net) == int(GameState.money) - initial, "match added a second settlement")
	await press(BACK)
	await press(BACK)
	area.queue_free()
	await frames()
	GameState.flags = saved
	GameState.turn = turn
	GameState.year = date[0]
	GameState.month = date[1]


func chart_analysis() -> void:
	seed(7004)
	GameState.start_new_game()
	GameState.flags[FLOW_PAD.STATE_KEY] = {"profile": FLOW_PAD.PROFILE_FULL}
	GameState.flags["investment_lesson_1"] = true
	await open_surface("TradingFloor", 31_000_000)
	var market: Node = surface.inv
	for i in 60:
		GameState.turn = i*4 + 4
		GameState.week_of_month = 4
		GameState.year = 2026 + floori(i/12.0)
		GameState.month = i%12+1
		market.process_month(NewsManager.generate_monthly_news())
		if i == 42: market.buy_asset("samsung", 5_000_000)
	GameState.current_job = {"id":"job_07"}
	GameState.flags["pb_access"] = true
	surface._select("samsung")
	await frames(8)
	var original := key()
	var money: float = GameState.money
	expect(surface._chart_button.is_visible_in_tree(), "chart access")
	await capture("broker")
	await press(JOY_BUTTON_Y)
	var detail: Control = surface._detail
	if detail == null:
		expect(false, "chart did not open")
		return
	expect(detail.has_focus() and detail._cursor == 1199, "end of chart")
	await capture("daily")
	await wobble(JOY_AXIS_LEFT_X)
	await press(LEFT)
	expect(detail._cursor == 1198, "chart step")
	await wobble(JOY_AXIS_TRIGGER_LEFT)
	expect(detail._cursor == 1126, "chart page")
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	expect(detail._cursor == 225, "week containing day")
	await capture("weekly")
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	expect(detail._cursor == 56 and detail.has_focus(), "month containing week")
	await press(OK_PAD)
	expect(detail._cursor == 59, "jump to latest")
	await capture("monthly")
	await press(BACK)
	expect(surface._detail == null and key() == original and surface.visible, "chart focus return")
	expect(surface.filled_orders() == 0 and GameState.money == money, "chart placed order")
	surface._on_close()
	await close_surface()
