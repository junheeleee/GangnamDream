extends "res://tools/FullStoryPolicyRun.gd"
## Fresh-title playback of the published year, including the recalled cut and single-confirm exit.

const FLAVOR = preload("res://systems/BuildFlavor.gd")
const FLOW = preload("res://systems/FullStoryFlow.gd")
var checked_warehouse_contact := false
var checked_initial_venues := false
var driving_knee_pad := false
var checked_knee_pad := false
var free_visits_checked := false
var cash_beats_checked := {}
var check_cash := OS.get_environment("STORY_CASH_CHECK") == "1"
var check_first_half := OS.get_environment("FIRST_HALF_CHOICES") == "1"
var shift_saved := false
var checked_greeting := false
var pending_father_message := ""
var checked_shift_receipt := false
var pages_read: Array[String] = []
var reloaded_closing := false
var checked_calendar_dismiss := false
var closing_memory: String
var closing_cut: String
var closing_events: int
var closing_money: float
var receipts_checked: Array[int] = []
var budgets_checked: Array[int] = []

func _prepare_contract() -> bool:
	if not super():
		return false
	var locale := OS.get_environment("YEAR_ONE_CHECK_LOCALE")
	if not FLAVOR.is_year_one_demo() or locale not in LocaleManager.get_selectable_languages():
		_errors.append("year-one release configuration or locale missing")
		return false
	_profile["locale"] = locale
	return _check_rent_reserve_replay()


func _check_rent_reserve_replay() -> bool:
	const Budget := preload("res://systems/LivingBudget.gd")
	for entry in [[398800, -251200, "rent_need"], [650000, 0, "rent_exact"],
			[700000, 50000, "rent_left"], [-50000, -700000, "rent_need"]]:
		var review := Budget.rent_now(entry[0], 650000)
		if review.left != entry[1] or review.label != entry[2] or (review.basis == "rent_arrears") != (entry[0] < 0):
			_errors.append("cash versus rent included expected income or counted arrears twice")
			return false
	if not Budget.rent_now(300000, 0).is_empty():
		_errors.append("rent shown without a bill")
		return false
	var reserve := preload("res://systems/RentReserve.gd")
	var view := {"rent_reserve": {"due": 8, "amount": 650000}}
	var pending := {"closing_turn": 8, "closing_money": 52300}
	reserve.close_month(view, pending)
	var expected := {"closing_turn": 8, "cash": 52300, "amount": 650000}
	var retry := {"closing_turn": 8, "closing_money": 900000}
	reserve.close_month(view, retry)
	var next := {"closing_turn": 12, "closing_money": 900000}
	reserve.close_month(view, next)
	if pending.get("rent_reserve") != expected or retry.get("rent_reserve") != expected \
			or next.has("rent_reserve") or reserve.offer(view, 12, 48, 650000) or reserve.offer({}, 48, 48, 650000):
		_errors.append("rent reserve was lost, recomputed or offered beyond the demo")
		return false
	return true

# Keep the normal release replay deterministic. The cash check exercises both
# alternatives using real choice buttons with a fresh game in each language.
var review_clock_cases := {}
var check_review := OS.get_environment("YEAR_ONE_REVIEW") != ""

func _drive_story_choices(story: Node, current: Dictionary) -> void:
	var id := str(current.get("id", ""))
	if check_review and id in ["arc_temptation_01", "arc_rescue_job"] and not review_clock_cases.has(id):
		review_clock_cases[id] = true
		var start := Time.get_ticks_msec()
		while story._choice_countdown_deadline_msec > 0 and Time.get_ticks_msec() - start < 17000:
			OS.delay_msec(18)
			await get_tree().process_frame
		for frame in 4:
			await get_tree().process_frame
		print("REVIEW_IDLE ", id, " elapsed_ms=", Time.get_ticks_msec()-start, " awaiting_choice=", story._showing_choices)
		if OS.get_environment("YEAR_ONE_REVIEW") == "before" or not story._showing_choices:
			if OS.get_environment("YEAR_ONE_REVIEW") != "before":
				_fail("timeout made a player decision: " + id)
			return
	await super(story, current)


func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	if check_review and current.get("id") == "v2_hanbit_offer_message" and 1 in visible_indices:
		return 1
	if check_first_half:
		match current.get("id"):
			"arc_money_check_low", "arc_money_check_mid", "arc_money_check_high":
				# Keep the same supper and shift, change only the housing errand.
				if LocaleManager.language in ["ja", "zh-TW"]:
					return 3
			"arc_temptation_01": return 0
			"arc_temptation_clean": return 1 if LocaleManager.language in ["en", "zh-CN"] else 0
			"arc_daeun_01_meet", "ep4_tuna": return 1 if LocaleManager.language in ["ko", "en"] else 0
	if check_cash and 0 in visible_indices:
		if current.get("id") == "arc_temptation_01" and LocaleManager.language == "zh-TW":
			return 0
		if current.get("id") == "arc_temptation_fallout" and LocaleManager.language in ["en", "ja"]:
			return 0
	return super(current, visible_indices)


func _check_story_cash(story: Node) -> void:
	if not story._pending_after_result:
		return
	var id := str(story._current.get("id", ""))
	var choice := int(story._pending_result_choice_index)
	var expected: int
	match id:
		"story_prologue_meal": expected = -1200 if choice == 0 else 0
		"arc_temptation_01": expected = 2000000 if choice == 1 else 0
		"arc_temptation_fallout": expected = -1500000 if choice == 0 else 3000000
		_: return
	var slip: Control = story._cash_slip
	var page := int(story._para_index)
	var source := int(story._story_source_paragraph_index(page))
	if expected == 0 or (id != "story_prologue_meal" and source == 0):
		if slip.visible:
			_fail("cash revealed on an unpaid action or before the money arrived: " + id)
		if expected == 0:
			cash_beats_checked[id] = 0
		return
	if not slip.visible or cash_beats_checked.has(id):
		return
	var balance: float = GameState.money
	var history := GameState.event_log.size()
	if not slip.is_visible_in_tree() or slip.amount.text != LocaleManager.format_whole_won(expected, true) \
			or slip.action.text.is_empty() or slip.remaining <= 0.0:
		_fail("missing or unreadable settled cash: " + id)
		return
	for i in range(3):
		match OS.get_environment("YEAR_ONE_CHECK_CONFIRM"):
			"pad": await _press_pad(JOY_BUTTON_A)
			"mouse":
				for pressed in [true, false]:
					var click := InputEventMouseButton.new()
					click.position = story._body_lbl.get_global_rect().get_center()
					click.global_position = click.position
					click.button_index = MOUSE_BUTTON_LEFT
					click.pressed = pressed
					get_viewport().push_input(click, true)
					await get_tree().process_frame
			_: await _send_key(KEY_ENTER)
	if not slip.is_visible_in_tree() or page != story._para_index or GameState.money != balance \
			or history != GameState.event_log.size():
		_fail("repeated confirmation skipped or reapplied a cash result: " + id)
		return
	cash_beats_checked[id] = expected


func _drive_story(story: Node) -> void:
	if _mixed_shifts() and not has_meta("job_roster") and story.can_manual_save_story() \
			and not is_instance_valid(story._interaction_beat) and not story._typing and is_instance_valid(story._bank_button) \
			and story._bank_button.is_visible_in_tree() and (GameState.turn == 1 or story.LIVING.on_staff()):
		var staff: bool = story.LIVING.on_staff()
		if staff or not has_meta("job_open"):
			if staff:
				set_meta("job_roster", GameState.turn)
			else:
				set_meta("job_open", true)
			await _book_shifts(story, staff)
			return
	if not checked_warehouse_contact and story._current.get("id") == "arc_intro_02_dad_call" and story.can_manual_save_story():
		checked_warehouse_contact = true
		var balance: float = GameState.money
		await _send_key(KEY_E)
		var hub: Node = story._activities
		if not is_instance_valid(hub) or not hub.buttons.has("dock"):
			_fail("warehouse contact is missing")
			return
		if hub.buttons.size() == 2 and (not is_instance_valid(hub.outing_page) or not hub.outing_page.get_node("dock_text").has_focus()):
			_fail("the saved warehouse contact is missing on the third week")
			return
		if OS.get_environment("YEAR_ONE_BOOK_WAREHOUSE") == "1":
			if not hub.outing_page or not hub.outing_page.is_visible_in_tree():
				await _activate_button(hub.buttons["dock"])
			await _activate_button(hub.outing_page.get_node("dock_text"))
			if not GameState.flags.has("warehouse_shift_week") or GameState.money != balance:
				_fail("early warehouse payment or missed booking")
			await _send_key(KEY_ESCAPE)
			return
		await _send_key(KEY_ESCAPE)
		if GameState.flags.has("warehouse_shift_week") or GameState.money != balance:
			_fail("closing contacts booked or paid an unrequested shift")
			return
		return
	if not checked_initial_venues and GameState.turn == 1 and OS.get_environment("FREE_ACTIVITY_CHECK") != "1":
		var activities := preload("res://scenes/ui/FreeActivities.gd")
		if activities.venue_available("trading") or activities.venue_available("race") or activities.venue_available("holdem") or activities.venue_available("casino"):
			_fail("fresh game must wait for the brokerage introduction and each first venue visit")
			return
		checked_initial_venues = true
	if check_first_half and not shift_saved and story._current.get("id") == "arc_temptation_clean" and story._pending_after_result and story.can_manual_save_story():
		var before: float = GameState.money
		var resume: Dictionary = story.build_save_resume_context()
		if not SaveManager.save_game(2, resume) or not SaveManager.load_game(2):
			_fail("could not restore the loading-shift decision")
			return
		var loaded := SaveManager.consume_loaded_resume_context()
		if loaded.get("event_id") != "arc_temptation_clean" or GameState.money != before or FLOW.snapshot()["routine_receipts"].has("8"):
			_fail("shift settled before its result closed")
			return
		shift_saved = true
	if check_first_half and not checked_greeting and story._current.get("id") == "ep4_clock" and not story._pending_after_result and not story._typing and not story._first_paragraph_waiting_for_cover and story._para_index == 0 and not story._body_lbl.get_parsed_text().is_empty():
		var offered := LocaleManager.language not in ["ko", "en"]
		var template: Dictionary = DataRegistry.find_event("ep4_clock")
		var greeting: String = template.store_lines["hello:ep4_offered" if offered else "hello:default"]
		var expected := str(template.description).replace("[[hello]]", greeting)
		if story._current.description != expected or not story._body_lbl.get_parsed_text().begins_with(story._fmt(expected.get_slice("\n", 0))) or story._event_background_id != "convenience_night_dry":
			_fail("Tuesday's greeting lost Monday's choice or the shop background")
			return
		checked_greeting = true
		print("DAEUN_REUNION_OK offered=", offered, " place=", story._event_background_id)
	if check_first_half and not checked_greeting and story._current.get("id") == "arc_y1_daeun_second_crossing" and not story._pending_after_result and not story._typing and not story._first_paragraph_waiting_for_cover and story._para_index == 0 and not story._body_lbl.get_parsed_text().is_empty():
		var named := LocaleManager.language not in ["ko", "en"]
		var desc := str(story._current.description_if_known.daeun_first_kind if named else story._current.description)
		var first := str(desc.split("\n")[0])
		if not story._body_lbl.get_parsed_text().begins_with(story._fmt(first)) or story._event_background_id != "convenience_night":
			_fail("reunion at %s: expected %s, displayed %s" % [story._event_background_id, story._fmt(first), story._body_lbl.get_parsed_text()])
			return
		checked_greeting = true
		print("DAEUN_REUNION_OK named=", named, " place=", story._event_background_id)
	if check_cash:
		await _check_story_cash(story)
		if _fatal:
			return
	if story.can_manual_save_story() and story._available_outing().is_empty() and is_instance_valid(story._activities_button) and story._activities_button.visible:
		_fail("free venues interrupted a story")
		return
	driving_knee_pad = story._current.get("id") == "story_knee_choice" and OS.get_environment("YEAR_ONE_CHECK_CONFIRM") == "pad"
	await super(story)
	driving_knee_pad = false


# Use South both to reveal the answers and to confirm. Let the normal story
# driver pause after prose, select the policy and check the product receipt.
func _send_key(keycode: Key, hold_seconds: float = 0.0) -> void:
	if driving_knee_pad and keycode == KEY_ENTER and hold_seconds == 0.0:
		await _press_pad(JOY_BUTTON_A)
	else:
		await super(keycode, hold_seconds)


func _activate_button(button_raw: Variant) -> void:
	if not driving_knee_pad or not _button_is_usable(button_raw) or not button_raw.has_meta("choice_index"):
		await super(button_raw)
		return
	# Never repair a missing focus with grab_focus in this regression.
	var buttons := _visible_choice_buttons(get_tree().current_scene)
	if buttons.size() != 3 or not buttons[0].has_focus() or button_raw not in buttons:
		_fail("knee choice must open on the first of three answers")
		return
	for step in range(buttons.find(button_raw)):
		await _press_pad(JOY_BUTTON_DPAD_DOWN)
	if not button_raw.has_focus():
		_fail("D-pad did not reach the requested knee choice")
		return
	await _press_pad(JOY_BUTTON_A)
	checked_knee_pad = true


func _check_free_visits(main: Node, desk: Node) -> bool:
	var week: int = GameState.turn
	var before: float = GameState.money
	var ap: int = GameState.action_points
	desk.find_child("OpenBrokerage", true, false).grab_focus()
	await _press_pad(JOY_BUTTON_A)
	var hub: Node = main._payday_broker
	if not is_instance_valid(hub) or not hub.buttons.trading.has_focus():
		_fail("free activities: menu focus")
		return false
	await _press_pad(JOY_BUTTON_A)
	var board: Node = hub.session
	if not is_instance_valid(board) or not board._asset_ids().has("kospi_etf"):
		_fail("free activities: open board")
		return false
	await _press_pad(JOY_BUTTON_A)
	var tab := _find_visible_meta_value_button(board, "trading_focus_key", "tab:orders")
	if tab != null:
		tab.grab_focus()
		await _press_pad(JOY_BUTTON_A)
	for i in range(4):
		var ratio := _find_visible_meta_value_button(board, "trading_focus_key", "buy:1")
		if ratio == null:
			_fail("free activities: buy ratio unavailable")
			return false
		ratio.grab_focus()
		await _press_pad(JOY_BUTTON_A)
		var review := _find_visible_meta_value_button(board, "trading_focus_key", "review_order")
		if review == null:
			_fail("free activities: purchase below minimum or review unavailable")
			return false
		review.grab_focus()
		await _press_pad(JOY_BUTTON_A)
		await _press_pad(JOY_BUTTON_A)
	if board.filled_orders() != 4 or GameState.money >= before:
		_fail("free activities: four consecutive fills")
		return false
	var market := preload("res://systems/InvestmentSystem.gd")
	var position: Dictionary = GameState.portfolio.get("kospi_etf", {})
	var quoted := market.position_summary(position, GameState.market_prices.kospi_etf)
	var position_values := market.position_values(quoted)
	if quoted.cost != roundi(before - GameState.money) or not board._position.visible or board._position.get_child_count() != 6 \
			or board._position.get_child(1).text != position_values.cost or board._position.get_child(3).text != position_values.value \
			or board._position.get_child(5).text != position_values.gain:
		_fail("brokerage basis differs from actual settled cash")
		return false
	var sell := _find_visible_meta_value_button(board, "trading_focus_key", "side:sell")
	sell.grab_focus()
	await _press_pad(JOY_BUTTON_A)
	var sale: Dictionary = board.inv.sale_quote("kospi_etf", board.SELL_RATIOS[0])
	var sale_review := _find_visible_meta_value_button(board, "trading_focus_key", "review_order")
	sale_review.grab_focus()
	await _press_pad(JOY_BUTTON_A)
	if not board._review_amounts.text.contains(FLOW.TRADING_SESSION.sale_line(sale)):
		_fail("sell review differs from the fee-adjusted realized gain")
		return false
	await _press_pad(JOY_BUTTON_A)
	if int(GameState.portfolio.kospi_etf.cost_won) != int(quoted.cost) - int(sale.cost_won):
		_fail("partial sale left the wrong cost basis")
		return false
	var trading_net: float = GameState.money - before
	await _press_pad(JOY_BUTTON_B)
	if not hub.buttons.trading.has_focus():
		_fail("free activities: trading return")
		return false
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	await _press_pad(JOY_BUTTON_A)
	if not is_instance_valid(hub.session) or not hub.session.has_method("_new_race"):
		_fail("free activities: racetrack entry")
		return false
	# The gamepad legend uses an extra line. Let both containers finish sorting.
	for _frame in 8:
		await get_tree().process_frame
	var controls := hub.session.find_child("BetControls", true, false) as VBoxContainer
	if not controls or not controls.is_visible_in_tree() or controls.get_child(-1).get_global_rect().end.y > get_viewport().get_visible_rect().end.y:
		_fail("racetrack gamepad controls extend beyond the board")
		return false
	hub.session._on_exit()
	await get_tree().process_frame
	await get_tree().process_frame
	if hub.buttons.keys() != ["trading", "race", "back"] or not hub.buttons.race.has_focus():
		_fail("demo venue list or returned racetrack focus differs")
		return false
	# Exercise stale/direct callbacks as well as the visible controller path.
	for excluded: String in ["holdem", "casino"]:
		hub._visit(excluded)
		hub._open_venue(excluded)
		if is_instance_valid(hub.session) or not hub.menu.visible:
			_fail("demo admitted an excluded venue: " + excluded)
			return false
	await _press_pad(JOY_BUTTON_B)
	if get_tree().paused or main._full_story_pending_month_cash().is_empty() or GameState.turn != week or GameState.action_points != ap:
		_fail("free activities: story position")
		return false
	var reopened := main.modal_layer.get_node_or_null("JanuaryReceipt") as Control
	reopened.find_child("OpenBrokerage", true, false).grab_focus()
	await _press_pad(JOY_BUTTON_A)
	await _press_pad(JOY_BUTTON_A)
	if not is_instance_valid(main._payday_broker.session) or not GameState.portfolio.has("kospi_etf"):
		_fail("free activities: second visit")
		return false
	await _press_pad(JOY_BUTTON_B)
	await _press_pad(JOY_BUTTON_B)
	var totals: Dictionary = GameState.flags["free_activity_cash"][str(week)]
	var save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.slot_path(0)))
	if not SaveManager.get_save_info(0).get("compatible", false) or totals.trading != trading_net or totals.get("gambling", 0) != 0 \
			or save.state.money != GameState.money or save.state.flags.free_activity_cash[str(week)].trading != trading_net \
			or save.state.flags.free_activity_cash[str(week)].get("gambling", 0) != totals.get("gambling", 0):
		_fail("free activities: disk cash ledger wallet=%s saved=%s observed=%s / %s totals=%s" % [GameState.money, save.state.money, trading_net, GameState.money - before - trading_net, totals])
		return false
	print("FREE_ACTIVITIES_CHECK_OK week=%d orders=5 watched=1 venues=2 blocked=2 reopen=1 save=1" % week)
	return true


func _check_first_meeting_pace() -> bool:
	var meetings := {}
	var bought_supper := false
	var worked_nights := false
	var worked_counter := false
	var saved_address := false
	var mentor_week := 0
	var guided_visit_week := 0
	var kitchen_talk := false
	var exam := 0
	var exam_result := 0
	for row in GameState.event_log:
		var id: String = row.get("event_id", "")
		var choice := int(row.get("choice_index", -1))
		match id:
			"story_prologue_meal": bought_supper = choice == 0
			"arc_intro_02_dad_call": worked_counter = choice == 2
			"arc_temptation_clean": worked_nights = true
			"racetrack_mentor_meet":
				if mentor_week > 0 or int(row.turn) < 24:
					_fail("unexpected racetrack introduction at W%d" % int(row.turn))
					return false
				mentor_week = int(row.turn)
			"race_first_visit": guided_visit_week = int(row.turn)
			"arc_hyunsu_night_talk": kitchen_talk = true
			"hyunsu_exam_day": exam = int(row.turn)
			"hyunsu_result_pass", "hyunsu_result_fail": exam_result = int(row.turn)
			"arc_money_check_low", "arc_money_check_mid", "arc_money_check_high": saved_address = choice == 3
			"arc_sangchul_01_meet", "arc_daeun_01_meet", "ep4_tuna":
				if id == "ep4_tuna":
					id = "arc_daeun_01_meet"
				if meetings.has(id):
					_fail("repeat introduction: " + id)
					return false
				meetings[id] = int(row.turn)
	if free_visits_checked and mentor_week == 0:
		_fail("the first-week racetrack visit never led to the mentor")
		return false
	if guided_visit_week > 0 and (mentor_week == 0 or guided_visit_week <= mentor_week):
		_fail("the agreed racecourse meeting did not take place on a later week")
		return false
	var shop_first := not saved_address and (worked_counter or (bought_supper and worked_nights))
	var shop := int(meetings.get("arc_daeun_01_meet", 0))
	var agency := int(meetings.get("arc_sangchul_01_meet", 0))
	if mini(shop, agency) < 15 or absi(shop - agency) < 4 or (shop < agency) != shop_first:
		_fail("first meetings W%d/W%d after shop=%s, housing errand=%s" % [shop, agency, shop_first, saved_address])
		return false
	if kitchen_talk and (exam != 26 or exam_result != 27):
		_fail("Hyunsu exam/result moved to W%d/W%d" % [exam, exam_result])
		return false
	print("YEAR_ONE_CONTACTS_OK agency=", agency, " shop=", shop, " address=", saved_address, " exam=", exam, " result=", exam_result)
	return true


func _mixed_shifts() -> bool:
	return OS.get_environment("YEAR_ONE_MIXED_SHIFTS") == "1"


func _book_shifts(story: Node, staff: bool) -> void:
	var balance: float = GameState.money
	var para: int = story._para_index
	var old := get_viewport().gui_get_focus_owner()
	await _send_key(KEY_Q)
	var sheet := story.get_node_or_null("Passbook")
	if not sheet or not sheet.close_button.has_focus() or sheet.roster.trades.size() != (5 if staff else 4) \
			or sheet.roster.jobs.back() != "day" or sheet.roster.jobs.has("duty") != staff:
		_fail("passbook opening or staff eligibility")
		return
	for i in 2:
		await _press_pad(JOY_BUTTON_DPAD_UP)
	for i in (3 if staff else 1):
		await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	await _press_pad(JOY_BUTTON_A)
	await _press_pad(JOY_BUTTON_DPAD_DOWN)
	for i in 3:
		await _press_pad(JOY_BUTTON_DPAD_LEFT)
	for i in (1 if staff else 4):
		if not sheet.roster.plans[i].has_focus():
			_fail("week focus")
			return
		await _press_pad(JOY_BUTTON_A)
		if story.LIVING.request_kind(GameState.turn + i) != ("duty" if staff else "store"):
			_fail("job booking")
			return
		if i < 3 and not staff:
			await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	await _press_pad(JOY_BUTTON_B)
	if story._story_popup_open() or para != story._para_index or balance != GameState.money or (old and old != get_viewport().gui_get_focus_owner()):
		_fail("job booking changed the story or paid early")
	print("ROSTER_OK ", GameState.turn, " staff=", staff)


func _trigger_work() -> void:
	for value in [1.0, 0.0]:
		var axis := InputEventJoypadMotion.new()
		axis.axis = JOY_AXIS_TRIGGER_RIGHT
		axis.axis_value = value
		Input.parse_input_event(axis)
		await get_tree().process_frame
		await get_tree().process_frame


func _drive_main(main: Node) -> bool:
	var shift := main.get_node_or_null("WorkShift")
	if is_instance_valid(shift) and OS.get_environment("YEAR_ONE_CHECK_CONFIRM") == "pad":
		if not shift.active:
			return false
		if shift.phase == "done":
			print("FIELD_PAD_OK ", GameState.turn, " ", shift.index)
			if _mixed_shifts() and (GameState.turn <= 4 or shift.kind == "duty"):
				print("DIRECT ", GameState.turn, " ", shift.shift_number, " ", shift.kind, " ", shift.pay, " ", shift.week_total)
				if shift.shift_number == 5:
					await _trigger_work()
					if not is_instance_valid(shift) or shift._can_add():
						_fail("sixth shift started")
						return false
				elif not shift.reserved_next:
					if shift.kind != "duty":
						await _press_pad(JOY_BUTTON_DPAD_DOWN)
					await _trigger_work()
					return false
			await _press_pad(JOY_BUTTON_A)
		elif shift.phase == "idle":
			var keys := {KEY_ENTER: JOY_BUTTON_A, KEY_RIGHT: JOY_BUTTON_DPAD_RIGHT, KEY_LEFT: JOY_BUTTON_DPAD_LEFT,
				KEY_UP: JOY_BUTTON_DPAD_UP, KEY_DOWN: JOY_BUTTON_DPAD_DOWN}
			await _press_pad(keys[_work_key(shift)])
		return false
	if SceneTransition.card_blocks_input():
		return false
	var desk = main.modal_layer.get_node_or_null("JanuaryReceipt")
	if is_instance_valid(desk) and desk.is_visible_in_tree() and not desk.continue_button.disabled:
		var closed := int(desk.continue_button.get_meta("full_story_month_cash_confirm"))
		if closed not in budgets_checked:
			if not _check_budget(desk, closed):
				_fail("month progress, live allowance or roster availability at W%d" % closed)
				return false
			budgets_checked.append(closed)
	if OS.get_environment("FREE_ACTIVITY_CHECK") == "1" and not free_visits_checked and is_instance_valid(desk) and desk.is_visible_in_tree() and desk.offer_broker and not desk.continue_button.disabled:
		free_visits_checked = true
		if not await _check_free_visits(main, desk):
			_fail("month-end visit, settlement, save or return differs")
		return false
	if GameState.turn == 45 and not checked_calendar_dismiss:
		var calendar := main.get_node_or_null("YearOneInvitation")
		if is_instance_valid(calendar):
			var film := preload("res://systems/YearOneFilm.gd")
			if film.photo_due(44):
				_fail("a warm reunion reached W45 without the chance to send the photo")
				return false
			var photo_choice := -1
			for week: Array in FLOW.snapshot().read_receipts.values():
				for entry: Dictionary in week:
					if entry.get("event_id") == film.PHOTO:
						photo_choice = int(entry.choice_index)
			if calendar.buttons.has("jaehyuk") != (photo_choice == 0):
				_fail("W45 office invitation does not follow the player's photo reply")
				return false
			var before: Array = FLOW.snapshot().read_receipts.get("45", []).duplicate(true)
			await _send_key(KEY_ESCAPE)
			if not is_instance_valid(calendar) or not calendar.reopen_button.is_visible_in_tree() \
					or get_viewport().gui_get_focus_owner() != calendar.reopen_button:
				_fail("closing the appointment calendar did not leave it available")
				return false
			await _send_key(KEY_ENTER)
			if not calendar.buttons["skip_all"].is_visible_in_tree() or GameState.turn != 45 \
					or FLOW.snapshot().read_receipts.get("45", []) != before:
				_fail("reopening the appointment calendar committed a destination")
				return false
			checked_calendar_dismiss = true
	if check_first_half and not checked_shift_receipt:
		var february := main.modal_layer.get_node_or_null("JanuaryReceipt") as Control
		if is_instance_valid(february) and february.is_visible_in_tree() and february.continue_button.get_meta("full_story_month_cash_confirm") == 8:
			if not _check_shift_receipt(february):
				_fail("February rent, balance or night shift differs after loading")
				return false
			checked_shift_receipt = true
	if OS.get_environment("YEAR_ONE_CHECK_CONFIRM") == "pad":
		var receipt: Node = main.modal_layer.get_node_or_null("JanuaryReceipt")
		if is_instance_valid(receipt) and receipt.is_visible_in_tree():
			var closing_week := int(receipt.continue_button.get_meta("full_story_month_cash_confirm"))
			if closing_week in [4, 8, 12] and closing_week not in receipts_checked:
				if receipt.continue_button.disabled:
					return false
				if receipt.journal_button.visible and receipt.journal_button.has_focus():
					await _press_pad(JOY_BUTTON_A)
					if not receipt.get_node("MonthJournal").is_visible_in_tree():
						_fail("month journal is not accessible from initial focus")
						return false
					await _press_pad(JOY_BUTTON_B)
					await _press_pad(JOY_BUTTON_DPAD_RIGHT)
				if not receipt.continue_button.has_focus():
					return false
				if not await _check_receipt_details(main, receipt):
					_fail("receipt value or pad return differs at W%d" % closing_week)
				receipts_checked.append(closing_week)
				return false
	var card := main.get_node_or_null("YearOneReading")
	var film := preload("res://systems/YearOneFilm.gd")
	if is_instance_valid(card) and not card.has_meta("chapter_month") and not card.has_meta("breather_month") and not card.get_meta("year_close", false):
		var message := film.father_message()
		if not message.is_empty():
			# The very first missed meal can precede the call on the same week.
			# Require both texts in order, including the resolved name on the call.
			var previous: Dictionary = GameState.flags.get(main.LIVING.BOOK, {}).get(str(GameState.turn - 1), {})
			if previous.get("short", false) and not GameState.flags.has("first_meal_shortage") \
					and card.passage.text == main.LIVING.phrase("hunger") + "\n" + main.LIVING.phrase("short_plan"):
				if card.choices != [main.LIVING.phrase("meal_plan"), main.LIVING.phrase("walk_plan")] \
						or (not card.choice_buttons.is_empty() and card.choice_buttons.size() != 2):
					_fail("missing food and transit fallback")
					return false
				pending_father_message = message
			elif card.passage.text == GameState.format_event_text(film.line(message)) and pending_father_message in ["", message]:
				if not pending_father_message.is_empty():
					print("SHORTAGE_THEN_CALL_OK W", GameState.turn)
				pending_father_message = ""
			else:
				_fail("Father's phone call showed an unresolved name at W%d" % GameState.turn)
				return false
	if not is_instance_valid(card) or not card.get_meta("year_close", false) or card.advance.disabled:
		return await super(main)
	var kept := card.find_child("KeptMemory", true, false) as Label
	var goal := card.find_child("FirstGoal", true, false) as Label
	var preview := card.find_child("YearTwoPreview", true, false) as Label
	if budgets_checked.size() != 12 or not kept or not kept.is_visible_in_tree() or not goal or not goal.is_visible_in_tree() or not preview or not preview.is_visible_in_tree() or preview.text.is_empty() or card.advance.text != film.line("demo_return"):
		_fail("missing demo closing memory, goal or preview")
		return false
	var info := SaveManager.get_save_info(0)
	if not info.get("compatible", false) or info.get("year_one_finished", true) or FLOW.snapshot().get("last_completed_turn") != FLAVOR.YEAR_ONE_WEEKS:
		_fail("missing recoverable W48 autosave: %s" % info.get("reason", "missing"))
		return false
	if not reloaded_closing:
		if not _check_first_meeting_pace():
			return false
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.slot_path(0)))
		var invalid: Dictionary = raw.state.duplicate(true)
		invalid["turn"] = 50
		var foreign: Dictionary = raw.duplicate()
		foreign["build_flavor"] = "full"
		foreign["save_namespace"] = "legacy"
		if SaveManager.inspect_payload_compatibility(raw, invalid).compatible or SaveManager.inspect_payload_compatibility(foreign, raw.state).compatible:
			_fail("demo admitted a post-year or foreign checkpoint")
			return false
		reloaded_closing = true
		closing_memory = GameState.get_year_scene_selection(1)
		closing_cut = preload("res://systems/YearOneMemory.gd").selected_path()
		for candidate: Dictionary in GameState.get_year_scene_candidates(1):
			if not GameState.flags.get(preload("res://systems/YearOneMemory.gd").KEY, {}).has(candidate.id):
				_fail("Fresh game has no witnessed still for %s" % candidate.id)
				return false
		closing_events = GameState.event_log.size()
		closing_money = GameState.money
		if not SaveManager.load_game(0):
			_fail("could not reload the frozen month closing from disk")
			return false
		SceneTransition.go(SaveManager.loaded_scene_path())
		# Do not send a second input to the outgoing scene during its fade.
		while is_instance_valid(main) and get_tree().current_scene == main:
			await get_tree().process_frame
		return false
	if GameState.get_year_scene_selection(1) != closing_memory or preload("res://systems/YearOneMemory.gd").selected_path() != closing_cut or GameState.event_log.size() != closing_events:
		_fail("W48 selected picture or choice history changed on resume")
		return false
	if GameState.money != closing_money:
		_fail("W48 settlement changed on resume")
		return false
	var button: Button = card.advance
	var device := OS.get_environment("YEAR_ONE_CHECK_CONFIRM")
	if device == "mouse":
		var move := InputEventMouseMotion.new()
		move.position = button.get_global_rect().get_center()
		move.global_position = move.position
		get_viewport().push_input(move, true)
		await get_tree().process_frame
		if get_viewport().gui_get_hovered_control() != button:
			return false
	pages_read.append(card.passage.text)
	if device == "mouse":
		var point := button.get_global_rect().get_center()
		for pressed in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = point
			click.global_position = point
			click.pressed = pressed
			get_viewport().push_input(click, true)
			await get_tree().process_frame
	elif device == "pad":
		await _press_pad(JOY_BUTTON_A)
	else:
		await _send_key(KEY_ENTER)
	for frame in range(240):
		await get_tree().process_frame
		var menu := get_tree().current_scene
		if not is_instance_valid(menu) or _scene_script_path(menu) != START_MENU_SCRIPT:
			continue
		var finished := SaveManager.get_save_info(0)
		var state := FLOW.snapshot()
		if OS.get_environment("FREE_ACTIVITY_CHECK") == "1" and not free_visits_checked:
			_fail("the free activity probe did not reach its story passage")
			return false
		if check_cash:
			var expected := {"story_prologue_meal": -1200,
				"arc_temptation_01": 0 if LocaleManager.language == "zh-TW" else 2000000}
			if LocaleManager.language != "zh-TW":
				expected["arc_temptation_fallout"] = -1500000 if LocaleManager.language in ["en", "ja"] else 3000000
			if cash_beats_checked != expected:
				_fail("cash beats differ: %s expected %s" % [cash_beats_checked, expected])
				return false
			print("STORY_CASH_BEATS_OK device=%s amounts=%s" % [device, cash_beats_checked])
		if device == "pad" and not checked_knee_pad:
			_fail("missing first decision via gamepad")
			return false
		if device == "pad" and receipts_checked != [4, 8, 12]:
			_fail("missing monthly pad checks")
			return false
		if not checked_warehouse_contact or pages_read != [LocaleManager.ui("알 수 없는 번호 · 부재중 전화 1통", "Unknown number · 1 missed call")] or not finished.get("compatible", false) or not finished.get("year_one_finished", false) or state.completed_turns.size() != 48 or state.routine_receipts.has("49"):
			_fail("ending pages %s, finished %s, compatible %s, completed %d, week49 %s" % [pages_read, finished.get("year_one_finished"), finished.get("compatible"), state.completed_turns.size(), state.routine_receipts.has("49")])
			return false
		if not pending_father_message.is_empty():
			_fail("missed the family call after a food shortage")
			return false
		if check_first_half and (not checked_greeting or not checked_shift_receipt):
			_fail("the first-year reunion never presented its greeting")
			return false
		await get_tree().process_frame
		var handoff := menu.find_child("YearTwoHandoff", true, false) as Button
		if not is_instance_valid(handoff) or menu.get_viewport().gui_get_focus_owner() != handoff:
			_fail("completed title did not focus the year-two handoff")
			return false
		if FLAVOR.full_game_store_url().is_empty():
			for wait_frame in 360:
				if not SceneTransition.card_blocks_input():
					break
				await get_tree().process_frame
			if menu._splash_active:
				await _send_key(KEY_ENTER)
			for frame_after_splash in 60:
				await get_tree().process_frame
			if device == "pad":
				await _press_pad(JOY_BUTTON_A)
			else:
				await _activate_button(handoff)
			var found_instructions := false
			for label in menu.find_children("*", "Label", true, false):
				if label.is_visible_in_tree() and label.text == preload("res://systems/YearOneFilm.gd").line("transfer_steps"):
					found_instructions = true
			if not found_instructions:
				_fail("missing save handoff instructions, splash=%s transition=%s screen=%s" % [menu._splash_active, SceneTransition.card_blocks_input(), _collect_control_text(menu)])
				return false
		if _mixed_shifts():
			var book := preload("res://systems/LivingBudget.gd")
			if not has_meta("job_roster") or book.passes() != 5:
				_fail("missing qualified Hanbit closing work")
				return false
			var field: Dictionary = GameState.flags.get(book.WORK, {})
			var history: Dictionary = GameState.flags.get(book.BOOK, {})
			var duty_week := int(get_meta("job_roster", 0))
			if book.cover_pay(duty_week) != 384000 or history.get(str(duty_week), {}).get("earned") != 384000:
				_fail("incorrect duty pay or same-week promotion")
				return false
			for week in range(1, 5):
				var scheduled := 2 if field.get(str(week), {}).get("kind") in ["extra", "dock"] else 1
				if book.cover_count(week) != 5 - scheduled or book.cover_pay(week) != (5 - scheduled) * 70000:
					_fail("mixed wages at week %d" % week)
					return false
			print("MIXED_SHIFTS_OK weeks=4 shifts=20 duty=5")
		print("YEAR_ONE_RECAP_OK months=", budgets_checked.size(), " memory=", closing_memory)
		print("YEAR_ONE_HANDOFF_OK locale=", LocaleManager.language)
		print("YEAR_ONE_DEMO_CHECK_OK locale=%s confirm=%s settled=48 opening49=0 resumed=1 pages=%s" % [LocaleManager.language, device, JSON.stringify(pages_read)])
		await _graceful_shutdown(0)
		return true
	_fail("did not return to the title after the player's last confirmation")
	return false

func _press_pad(key: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame

func _check_shift_receipt(receipt: Node) -> bool:
	var snap: Dictionary = GameState.flags["full_story_month_cash_view"]["pending"]
	var cash := receipt.find_child("ReceiptCashChange", true, false) as Label
	var causes := receipt.find_child("ReceiptCashSources", true, false) as GridContainer
	var closing_label := receipt.find_child("ReceiptClosingCash", true, false) as Label
	var arrears := receipt.find_child("ReceiptArrears", true, false) as Label
	if not cash or not causes or not closing_label or not closing_label.is_visible_in_tree() or closing_label.text != LocaleManager.format_whole_won(maxi(0, roundi(snap.closing_money))):
		return false
	if (arrears != null) != (snap.closing_money < 0) or (arrears and (not arrears.is_visible_in_tree() or arrears.text != LocaleManager.format_whole_won(-roundi(snap.closing_money)))):
		return false
	var main := get_tree().current_scene
	var details := _rendered_cash_rows(main)
	if details.get(LocaleManager.ui("월세", "Rent")) != main._full_story_cash_signed(-float(snap.housing_expense)):
		return false
	var expected := 0 if LocaleManager.language in ["en", "zh-CN"] else 70000
	var actual_shift: Dictionary = FLOW.snapshot()["routine_receipts"]["8"]
	var label := LocaleManager.ui("상하차 야간 근무", "Night loading shift")
	var balance: float = GameState.money
	if not shift_saved or snap.get("night_shift_cash", -1) != expected or actual_shift["units"][0]["effects"].get("money", 0) != expected or details.get(label) != main._full_story_cash_signed(expected):
		return false
	if not SaveManager.save_game(3) or not SaveManager.load_game(3) or GameState.money != balance or not FLOW.valid_session():
		return false
	print("FEBRUARY_SHIFT_OK pay=", expected, " closing_cash=", balance)
	return true

func _rendered_cash_rows(main: Node) -> Dictionary:
	var result := {}
	for amount in main.modal_body.find_children("FullStoryCashAmount", "Label", true, false):
		result[amount.get_parent().get_child(0).text] = amount.text
	return result


func _check_budget(desk: Node, week: int) -> bool:
	# A test-only venue unlock must not mask a circular first-visit gate.
	if week == 28 and OS.get_environment("FREE_ACTIVITY_CHECK") != "1":
		var film := preload("res://systems/YearOneFilm.gd")
		if film.read(film.DAEUN) and not film.read("racetrack_mentor_meet") and not GameState.flags.get("racetrack_mentor_done", false) and not desk.offer_race:
			return false
	var progress := desk.find_child("DemoMonth", true, false) as Label
	if not progress or progress.text != preload("res://systems/YearOneFilm.gd").line("demo_month") % (week / 4):
		return false
	var value := desk.find_child("BudgetValue", true, false) as Label
	var rent := desk.find_child("NextRent", true, false) as Control
	if week == 48:
		return value == null and desk.planner == null and rent == null
	var due := roundi(GameState.get_housing_expense())
	var diff := absi(roundi(GameState.money) - due)
	var amount := desk.find_child("RentDifference", true, false) as Label
	if due > 0 and (not is_instance_valid(rent) or not rent.visible or (diff == 0) != (amount == null) \
			or (diff > 0 and amount.text != LocaleManager.format_whole_won(diff))):
		return false
	var budget := preload("res://systems/LivingBudget.gd")
	var view := budget.position()
	var gap := maxi(view.gap, view.shortfall)
	return is_instance_valid(desk.planner) and value != null and value.text == budget.won(gap if gap > 0 else view.week)


func _check_receipt_details(main: Node, receipt: Node) -> bool:
	var amount := receipt.find_child("ReceiptNetWorth", true, false) as Label
	var snap: Dictionary = GameState.flags["full_story_month_cash_view"]["pending"]
	if amount == null or not amount.is_visible_in_tree() or amount.text != LocaleManager.format_whole_won(roundi(snap.closing_net_worth)):
		return false
	var cash := receipt.find_child("ReceiptCashChange", true, false) as Label
	var causes := receipt.find_child("ReceiptCashSources", true, false) as GridContainer
	if not cash or not cash.is_visible_in_tree() or cash.text != main._full_story_cash_signed(snap.cash_change) or not causes:
		return false
	var details := _rendered_cash_rows(main)
	if causes.get_child_count() != 2:
		return false
	var headline := str(causes.get_child(0).text)
	if headline == preload("res://systems/LivingBudget.gd").phrase("rent_closed"):
		headline = LocaleManager.ui("월세", "Rent")
	if causes.get_child(1).text != details.get(headline):
		return false
	if snap.closing_turn == 8 and free_visits_checked:
		var played: Dictionary = GameState.flags["free_activity_cash"]["5"]
		for kind in played:
			if int(snap.activity_cash.get(kind, 0)) != int(played[kind]):
				return false
	if snap.closing_turn == 4:
		if details.get(LocaleManager.ui("정착 지원금", "Settlement grant")) != main._full_story_cash_signed(GameState.INITIAL_SETTLEMENT_SUBSIDY):
			return false
		var dock_wage := int(snap.get("warehouse_pay", 0))
		var film := preload("res://systems/YearOneFilm.gd")
		if dock_wage != (film.SHIFT_PAY if int(GameState.flags.get("warehouse_shift_week", 0)) == film.SHIFT_WEEK else 0):
			return false
		if dock_wage and details.get(film.line("dock_item")) != main._full_story_cash_signed(dock_wage):
			return false
		if details.get(LocaleManager.ui("단기 일당", "Short-shift pay")) != main._full_story_cash_signed(snap.routine_cash - dock_wage):
			return false
		for entry in GameState.event_log:
			if entry.get("event_id") != "arc_temptation_01" or not entry.has("choice_cash"):
				continue
			if details.get(LocaleManager.ui("통장 대여 입금", "Payment for lending the account")) != main._full_story_cash_signed(entry.choice_cash):
				return false
		var sum := 0.0
		for value in main._month_cash_causes(snap).values():
			sum += float(value)
		if sum != float(snap.cash_change):
			return false
	var turn: int = GameState.turn
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	await _press_pad(JOY_BUTTON_DPAD_RIGHT)
	if not receipt.holdings_button.has_focus():
		return false
	await _press_pad(JOY_BUTTON_A)
	if not receipt.get_node("MonthPortfolio").is_visible_in_tree():
		return false
	await _press_pad(JOY_BUTTON_B)
	if not receipt.holdings_button.has_focus() or GameState.turn != turn:
		return false
	await _press_pad(JOY_BUTTON_DPAD_LEFT)
	if not receipt.details_button.has_focus():
		return false
	await _press_pad(JOY_BUTTON_A)
	if not main.modal_panel.is_visible_in_tree():
		return false
	await _press_pad(JOY_BUTTON_B)
	if not receipt.is_visible_in_tree() or not receipt.details_button.has_focus() or GameState.turn != turn:
		return false
	await _press_pad(JOY_BUTTON_DPAD_LEFT)
	return receipt.continue_button.has_focus()
