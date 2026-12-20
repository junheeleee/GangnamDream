extends Node
## Isolated QA process. No saves. Check spare cash, retries, contact routes,
## chapter flags, translations and simulated controller and mouse inputs on the live shift.
const Service := preload("res://scenes/ui/ServiceShift.gd")
const B := preload("res://systems/LivingBudget.gd")
const C := preload("res://systems/ChapterStory.gd")
const H := preload("res://systems/HanbitRecruitment.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
var failures := 0
var committed := []


func check(ok: bool, where: String) -> void:
	if not ok:
		push_error(where)
		failures += 1


func _ready() -> void:
	var book := {}
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		for month in range(1, 61):
			var row: Dictionary = C.PAGES.data[str(month)]
			for key in row:
				if key not in ["week", "previous"]:
					check(not row[key].get(lang, "").strip_edges().is_empty(), "%d %s %s" % [month, key, lang])
			if row.has("week"):
				check(ceili(float(row.week) / 4) == month, "date %d" % month)
			if row.has("previous"):
				check(C._page(month, row, {}).is_empty(), "invented prior scene")
		for key in B.WORDS.data:
			check(not str(B.WORDS.data[key].get(lang, "")).is_empty(), key)
		for key in B.COPY.data:
			check(not B.COPY.data[key].get(lang, "").is_empty(), key + "/" + lang)
	var combinations := {}
	for a in 2:
		for b in 2:
			book = {}
			for month in range(1, 61):
				var entry: Dictionary = C.PAGES.data[str(month)]
				var beat := C._page(month, entry, book)
				check(not beat.is_empty(), "unreachable month %d" % month)
				if beat.is_empty():
					continue
				if entry.has("week"):
					check(beat.options.size() in [0, 2], "missing choice")
					book[str(month)] = a if month in [4, 13, 25, 39, 49] else b
				if month in [12, 36, 48, 60]:
					combinations[beat.text] = true
	check(combinations.size() == 16, "chapter endings collapsed")
	var before_pay := {"cash": 85000, "left": 1000000, "reserve": 70000}
	check(B.weekly_limit(before_pay, 3) == 5000, "food before payday")
	check(B.balance(before_pay).ends_with(B.won(930000)), "reserve missing in surplus")
	check(B.figures(498800, 650000, 0, 0, 4).left == -151200, "first bill")
	check(B.figures(-34000, 650000, 20000, 1680000, 4).week == 0, "unpaid wage spent")
	check(B.figures(5000000, 650000, 20000, 1680000, 4).left == 6010000, "first wage")
	GameState.flags = {}
	GameState.current_job = {}
	GameState.turn = 1
	GameState.money = 498800
	var opening := B.position()
	check(B.balance(opening, -opening.grant).ends_with(B.won(301200)), "month one gap")
	check(B.balance(opening).ends_with(B.won(1200)) and opening.shortfall == 1200 and opening.week == 0, "grant after rent")
	check(GameState.money == 498800 and GameState.claim_initial_settlement_subsidy(), "preview paid early")
	check(B.position().grant == 0 and B.position().week == 0 and B.position().shortfall == 1200 and not GameState.claim_initial_settlement_subsidy(), "double grant")
	GameState.money = 498800
	check(B.position().reserve == 150000 and B.position().week == 0, "first groceries")
	check(H.scheduled_event(5, {H.RECEIPT[H.APPLICATION]: true}) == H.INTERVIEW, "legacy interview")
	check(H.scheduled_event(17, {H.RECEIPT[H.INTERVIEW]: true}) == H.OFFER, "legacy offer")
	var old_flags := {H.RECEIPT[H.INTERVIEW]: true, H.RECEIPT[H.OFFER]: true}
	var declined := {"event_id": H.OFFER, "choice_index": 1}
	var replies := {"read_receipts": {"17": [declined]}}
	check(H.allows_rescue(old_flags, replies), "legacy refusal")
	for dates in H.ROUNDS:
		var current := old_flags.duplicate(true)
		current[H.PREP] = {"interviewed": dates[2]}
		check(not H.allows_rescue(current, replies), "old date must not reopen current rescue")
		var dated := {"read_receipts": {str(dates[3]): [declined]}}
		check(H.allows_rescue(current, dated), "current dated refusal")
	H.completed(H.APPLICATION, 1, GameState.flags, 0)
	check(H.scheduled_event(5, GameState.flags).is_empty() and H.scheduled_event(17, GameState.flags).is_empty(), "auto hire")
	GameState.turn = 2
	B.apply(2, 0, "delivery", [103000, 0, -3])
	B.apply(2, 0, "delivery", [103000, 0, -3])
	check(GameState.money == 496800, "double shift")
	check(B.position().reserve == 0, "double meal")
	check(H.opportunity(13, GameState.flags) == "apply", "no application")
	H.record_training(13, "apply", 0)
	check(H.opportunity(17, GameState.flags) == "", "failed résumé")
	check(H.scheduled_event(25, GameState.flags).is_empty(), "unearned first offer")
	H.record_training(29, "apply", 2)
	H.record_training(33, "practice", 3)
	check(H.scheduled_event(38, GameState.flags) == H.INTERVIEW, "second interview")
	H.completed(H.INTERVIEW, 38, GameState.flags, 1)
	check(H.scheduled_event(41, GameState.flags) == H.OFFER, "second offer")
	var schedule := preload("res://systems/StoryScheduler.gd")
	for week in [25, 38]:
		check(schedule.pick("spring_meetings", week, GameState.flags).is_empty(), "early cast")
	for rank in 4:
		var list := B.work_sheet(27, rank)
		check(list.size() == 3 + rank and list == B.work_sheet(27, rank), "unstable work")
	GameState.turn = 49
	GameState.flags.erase("settlement_subsidy_received")
	check(B.position().grant == 0, "second January")
	GameState.turn = 5
	GameState.money = 1500000
	GameState.flags = {}
	GameState.current_job = {}
	B.toggle_request(5)
	B.toggle_request(6)
	B.toggle_request(6)
	check(B.requested(5) and not B.requested(6), "reversible reservation")
	check(not B.add_cover(5, 1, B.PIECES.cover - 1, 0), "partial load")
	check(B.record_shift(5, "regular", B.PIECES.regular, 0), "first warehouse")
	check(not B.record_shift(5, "regular", B.PIECES.regular, 0), "double warehouse")
	for i in 4:
		var size := B.load_size("cover", 0)
		check(size == (9 if i < 2 else 5), "warehouse batches after three clean shifts")
		check(not B.add_cover(5, 1, size - 1, 0), "partial batch")
		check(B.add_cover(5, 1, size, 0), "missing cover")
	check(not B.add_cover(5, 1, B.load_size("cover", 0), 0), "sixth shift")
	check(not B.add_cover(5, 0, B.load_size("cover", 0), 0), "understated scheduled shifts")
	check(GameState.money == 1500000, "money before close")
	var closed := B.settle_week(5, 1)
	check(closed.cost == 50000 and closed.earned == 280000 and B.cover_count(5) == 4, "close ledger")
	check(B.settle_week(5, 1).is_empty() and GameState.money == 1730000 and not B.requested(5), "replay")
	GameState.turn = 6
	check(B.cover_count(6) == 0 and B.position().reserve == 150000, "new week")
	for i in 5:
		check(B.add_cover(6, 0, B.load_size("cover", 0), 0), "missing unscheduled shift")
	check(not B.add_cover(6, 0, B.load_size("cover", 0), 0), "six covers")
	check(B.settle_week(6).earned == 350000, "five manual shifts")
	GameState.turn = 7
	GameState.money = 500
	var gap := B.settle_week(7)
	check(gap.short and gap.cost == 500 and GameState.money == 0, "emergency food")
	await _live_shift()
	await _service_shifts()
	await _check_shift_rhythm()
	await _check_evenings()
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	print("CHAPTER_STORY_TEST failures=", failures, " chapter_ends=", combinations.size(), " pad=", committed)
	get_tree().quit(1 if failures else 0)


func _press(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame

func _idle(panel: Node) -> bool:
	for frame in 150:
		if panel.active and panel.phase in ["idle", "done"]:
			return true
		await get_tree().process_frame
	check(false, "conveyor stalled")
	return false


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	get_viewport().push_input(event, true)
	await get_tree().process_frame


func _live_shift() -> void:
	var panel := preload("res://scenes/ui/WorkShift.gd").new()
	panel.shift_number = 5
	panel.setup("cover", B.COVER_PAY, 7)
	panel.completed.connect(func(count, returns, again): committed.append([count, returns, again]))
	add_child(panel)
	if not await _idle(panel):
		return
	await _press(JOY_BUTTON_A)
	check(panel.held and panel.index == 0, "pick")
	await _press(JOY_BUTTON_B)
	if not await _idle(panel):
		return
	check(not panel.held and panel.index == 0, "put back")
	var start := panel.size / 2.0 + (panel.TRAY - panel.PAGE / 2.0) * panel._zoom()
	var dest := func(i: int) -> Vector2:
		return panel.size / 2.0 + (panel._cart(i).get_center() - panel.PAGE / 2.0) * panel._zoom()
	await _mouse(start, true)
	await _mouse(dest.call((int(panel.boxes[0].target) + 1) % panel.lanes), false)
	if not await _idle(panel):
		return
	check(panel.wrong and panel.returns == 1 and panel.index == 0, "mis-sort not returned")
	for i in panel.boxes.size():
		await _mouse(start, true)
		await _mouse(dest.call(int(panel.boxes[i].target)), false)
		if not await _idle(panel):
			return
		check(panel.index == i + 1, "mouse did not land")
	check(panel.phase == "done" and not panel._can_add(), "no sixth shift")
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_A)
	check(committed == [[B.BATCH.cover, 1, false]], "one completion after one mis-sort")


func _tap(panel: Control, at: Vector2) -> void:
	var point: Vector2 = panel.size * 0.5 + (at - panel.PAGE * 0.5) * panel._zoom()
	await _mouse(point, true)
	await _mouse(point, false)


func _service_shifts() -> void:
	GameState.turn = 26
	GameState.money = -842700
	GameState.flags = {B.REQUESTS: {"26": true}}
	check(B.position().gap == 992700, "missed debt before payday")
	check(B.request_kind(26) == "cover", "old reservation")
	B.toggle_request(26, "store")
	check(B.request_kind(26) == "store", "replace without pay")
	B.toggle_request(26, "store")
	B.toggle_request(26, "duty")
	check(not B.requested(26) and B.jobs() == ["cover", "store", "delivery", "day"], "duty before hiring")
	GameState.flags[H.PREP] = {"started": 25}
	GameState.current_job = {"id": "job_03"}
	GameState.flags["job_started_turn"] = 25
	B.toggle_request(26, "duty")
	check(B.request_kind(26) == "duty", "duty must open on staff")
	GameState.flags["job_started_turn"] = 26
	check(not B.add_cover(26, 0, 3, 0, "duty", 3), "expired staff pass")
	GameState.flags["job_started_turn"] = 25
	check(not B.add_cover(26, 0, 3, 0, "duty", 4), "inflated bonus")
	check(not B.add_cover(26, 0, 3, 0, "delivery"), "partial route")
	check(not B.add_cover(26, 0, 7, 0, "store"), "unscanned item")
	check(not B.add_cover(26, 0, 9, 0, "unknown"), "unknown job")
	for job in ["store", "duty", "delivery"]:
		var panel := Service.new()
		panel.shift_number = 1 + B.cover_count(26)
		var rate := B.wage(job, B.passes())
		panel.week_total = B.cover_pay(26) + rate
		panel.setup(job, rate, 26)
		add_child(panel)
		if not await _idle(panel):
			return
		if job == "delivery":
			await _tap(panel, panel.HANDOVER.get_center())
			if not await _idle(panel):
				return
			check(panel.wrong and panel.index == 0, "delivery to wrong address")
			await _tap(panel, panel._map_point(panel.boxes[0].stop))
			check(panel.blocked and panel.rider == Vector2i(0, 1), "mouse teleport")
			await _tap(panel, panel._map_point(Vector2i.ZERO))
			check(panel.rider == Vector2i.ZERO, "mouse walk")
			await _press(JOY_BUTTON_DPAD_UP)
			check(panel.blocked and panel.rider == Vector2i.ZERO, "left the map")
			await _press(JOY_BUTTON_DPAD_RIGHT)
			check(panel.rider == Vector2i(1, 0), "pad walk")
			var first: Vector2i = panel.boxes[0].stop
			var second: Vector2i = panel.boxes[1].stop
			panel.rider = second
			await _tap(panel, panel._map_point(second))
			if not await _idle(panel):
				return
			check(panel.index == 1 and panel.boxes[1].stop == first and panel.returns == 1, "out of order handover")
			panel.queue_free()
			await get_tree().process_frame
			continue
		for i in panel.boxes.size():
			var target := int(panel.boxes[i].target)
			if job == "store":
				await _tap(panel, panel.SCANNER.get_center())
				check(panel.held, "no barcode scan")
			if i == 0:
				await _tap(panel, panel._action(1 - target).get_center())
				if not await _idle(panel):
					return
				check(panel.wrong and panel.index == 0 and panel.returns == 1, "mistake advanced")
			await _tap(panel, panel._action(target).get_center())
			if not await _idle(panel):
				return
		check(panel.phase == "done" and panel.returns == 1, "service completion")
		check(panel.pay == (60000 if job == "duty" else 70000), "bonus paid for correction")
		check(B.add_cover(26, 0, panel.index, panel.returns, job, panel.correct), "service receipt")
		await _tap(panel, panel.NEXT_JOB.get_center())
		check(panel.next_kind == ("delivery" if job == "store" else "day"), "mouse job picker")
		await _press(JOY_BUTTON_B)
		check(not is_instance_valid(panel), "service closure")
	check(B.cover_pay(26) == 130000 and GameState.money == -842700, "receipt before settlement")
	check(B.passes() == 1 and B.settle_week(26).earned == 130000, "paid work or first promotion")
	check(GameState.money == -712700 and B.settle_week(26).is_empty(), "single closing")
	check(not B.add_cover(26, 0, 8, 0, "store"), "work after closing")
	print("SERVICE_SHIFTS_OK pay=130000 corrections=2")


func _trigger() -> void:
	for value in [1.0, 0.0]:
		var motion := InputEventJoypadMotion.new()
		motion.axis = JOY_AXIS_TRIGGER_RIGHT
		motion.axis_value = value
		Input.parse_input_event(motion)
		await get_tree().process_frame
		await get_tree().process_frame


func _check_shift_rhythm() -> void:
	GameState.flags = {}
	GameState.current_job = {}
	GameState.turn = 9
	GameState.health = 50
	GameState.mental = 60
	GameState.money = 450000
	var before := GameState.flags.duplicate(true)
	var now := B.forecast(1, 70000)
	var later := B.forecast(2, 140000)
	check(now.health == 52 and later.health == 51 and later.left - now.left == 70000, "rest and projected cash")
	check(before == GameState.flags and GameState.money == 450000, "preview wrote live state")
	check(B.record_shift(9, "base", 5, 0) and not B.record_shift(9, "base", 5, 0), "base receipt retry")
	for i in 3:
		check(B.add_cover(9, 1, 8, 0, "store"), "clean checkout")
	check(B.load_size("store", 0) == 5 and B.load_size("delivery", 0) == 4, "independent mastery")
	var scanner := Service.new()
	scanner.setup("store", 70000, 9)
	check(scanner.auto_scan and scanner.held and scanner.boxes.size() == 5, "auto scan")
	scanner.free()
	check(B.add_cover(9, 1, 5, 1, "store"), "checkout correction")
	check(B.load_size("store", 0) == 6, "one spot check after correction")
	var row := B.settle_week(9, 1)
	check(row.worked == 5 and GameState.health == 50 and GameState.mental == 55, "health and real stress")
	check(B.settle_week(9).is_empty() and GameState.health == 50 and GameState.mental == 55, "double fatigue")
	GameState.turn = 10
	check(B.add_cover(10, 0, 6, 0, "store") and B.load_size("store", 0) == 5, "clear spot check")
	GameState.flags = {B.BOOK: {"9": {"short": true, "streak": 4}}, "short_week_plan": "meal"}
	var meal := B.workload(10, 1, true)
	GameState.flags.short_week_plan = "walk"
	var walk := B.workload(10, 1, true)
	check(meal.health == -4 and walk.health == -5 and walk.stress + 2 == meal.stress, "hunger choice")
	check(B.workload(10, 1, false).streak == 0, "paid week clears streak")
	GameState.flags = {}
	GameState.current_job = {"id": "job_03"}
	GameState.health = 7
	for confirm in [false, true]:
		var panel := Service.new()
		panel.shift_number = 4
		panel.week_total = 280000
		panel.setup("store", 70000, 10)
		var closed := []
		panel.completed.connect(func(_count, _returns, again): closed.append(again))
		add_child(panel)
		if not await _idle(panel):
			return
		panel.index = panel.boxes.size()
		panel.phase = "done"
		check(not panel.projection(false).risk and panel.projection(true).risk, "fatal preview")
		await _trigger()
		check(panel.risk_armed and not panel.more_focus and closed.is_empty(), "safe default")
		await _trigger()
		check(closed.is_empty(), "repeat trigger bypassed warning")
		if confirm:
			await _press(JOY_BUTTON_DPAD_RIGHT)
		await _press(JOY_BUTTON_A)
		check(closed == [confirm], "warning confirmation")
	print("SHIFT_RHYTHM_CHECKED weekly=5 forecast=1 risk=2")


func _check_evenings() -> void:
	GameState.current_job = {}
	GameState.flags = {H.PREP: {}, B.WORK: {"1": {"kind": "intro", "sorted": 7, "returns": 0}}}
	GameState.turn = 13
	GameState.money = 2400000
	GameState.health = 60
	GameState.mental = 60
	check(B.available(13, 5).has("delivery") and not B.jobs().has("early"), "unspent evening")
	H.record_training(13, "apply", 3)
	check(B.available(13, 4) == B.jobs() and B.available(13, 5) == ["early"], "study only trades the fifth shift")
	check(B.available(14, 5) == B.jobs(), "last week's study")
	check(B.record_shift(13, "base", 5, 0), "normal morning")
	check(not B.add_cover(13, 1, 4, 0, "early"), "no early shift on demand")
	for i in 3:
		check(B.add_cover(13, 1, B.load_size("store", 0), 0, "store"), "night till")
	check(B.load_size("day", 0) == 7 and B.load_size("store", 0) == 5, "shared till training")
	check(not B.add_cover(13, 1, B.load_size("day", 0), 0, "day"), "booked evening full shift")
	var size := B.load_size("early", 0)
	var quote := B.forecast(5, 320000, {}, [{"kind": "early", "sorted": size}])
	check(B.add_cover(13, 1, size, 0, "early"), "midnight handover")
	check(not B.add_cover(13, 1, size, 0, "early"), "no sixth handover")
	GameState.add_settled_cash(B.COVER_PAY)
	var closed := B.settle_week(13, 1)
	check(closed.earned == 250000 and closed.cost == 50000 and GameState.money == 2670000, "partial pay once")
	check(quote.health == GameState.health and quote.stress == closed.stress and quote.left == B.position().left - B.position().reserve, "quote equal at close")
	var receipt := {"event_id": FILM.DAEUN_REGULAR, "choice_index": 0}
	GameState.flags["full_story_flow_preview"] = {"read_receipts": {"14": [receipt]}}
	GameState.turn = 14
	for i in 4:
		receipt.choice_index = i
		check((B.available(14, 5) == ["early"]) == (i in [0, 2]), "only the two evening visits")
	var panel := Service.new()
	panel.setup("day", 70000, 14)
	check(panel.auto_scan and panel.boxes.size() == 7 and panel.boxes[0].now < 900, "afternoon till")
	panel.free()
	receipt.choice_index = 2
	var counter := Service.new()
	counter.shift_number = 4
	counter.setup("store", 70000, 14)
	add_child(counter)
	await get_tree().process_frame
	check(counter.options == ["early"] and counter.next_kind == "early", "no ghost full shift after dinner")
	counter._select_next(1)
	check(counter.next_kind == "early" and not counter.more_focus, "no hidden job selection")
	counter.queue_free()
	await get_tree().process_frame
	GameState.flags = {}
	var mixed := [{"kind": "base", "sorted": 3}, {"kind": "store", "sorted": 5}, {"kind": "delivery", "sorted": 2}, {"kind": "cover", "sorted": 5}, {"kind": "day", "sorted": 7}]
	var normal := B.workload(14, 5, false, mixed)
	var heavy: Array = []
	for i in 5:
		heavy.append({"kind": "cover", "sorted": 5})
	check(B.workload(14, 5, false, heavy).health < normal.health, "heavy work")
	check(B.effort("cover", 9).x > B.effort("cover", 5).x and B.effort("store", 8).y > B.effort("store", 5).y, "mastery relieves real burden")
	check(normal.health >= 0 and normal.stress <= 2, "ordinary week")
	GameState.current_job = {"id": "job_03"}
	check(B.workload(14, 5, false, mixed).health < normal.health, "full-time job with five shifts")
	GameState.current_job = {}
	GameState.turn = 17
	GameState.flags = {H.PREP: {"submitted": 13}}
	var opening := int(GameState.money)
	check(H.take_dispatch(17) and not H.take_dispatch(17), "single foreman booking")
	check(H.record_training(17, "practice", 3).is_empty() and H.scheduled_event(18, GameState.flags).is_empty(), "interview and dispatch overlap")
	check(B.extra_due(17) and not B.extra_due(18) and GameState.money == opening, "no wage for booking")
	check(B.record_shift(17, "base", 5, 0) and B.record_shift(17, "extra", 14, 0), "dawn then late shift")
	var pay := B.settle_week(17, 2)
	check(pay.worked == 2 and pay.earned == 120000 and GameState.money == opening + 70000, "dispatch wage less groceries")
	check(B.settle_week(17, 2).is_empty() and H.opportunity(29, GameState.flags) == "apply", "no duplicate pay or permanent lockout")
	print("SHIFT_EVENINGS_OK nights=2 short=40000 day=7")
