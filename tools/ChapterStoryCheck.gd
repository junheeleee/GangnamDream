extends Node
## Isolated QA process. No saves. Check spare cash, retries, contact routes,
## chapter flags, translations and a real controller handoff on the live menu.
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
	check(B.balance(opening, -opening.grant).ends_with(B.won(256200)), "month one gap")
	check(B.balance(opening).ends_with(B.won(43800)) and opening.week == 10950, "grant after rent")
	check(GameState.money == 498800 and GameState.claim_initial_settlement_subsidy(), "preview paid early")
	check(B.position().grant == 0 and B.position().week == 10950 and not GameState.claim_initial_settlement_subsidy(), "double grant")
	GameState.money = 498800
	check(B.position().reserve == 105000 and B.position().week == 0, "first groceries")
	check(H.scheduled_event(5, {H.RECEIPT[H.APPLICATION]: true}) == H.INTERVIEW, "legacy interview")
	check(H.scheduled_event(17, {H.RECEIPT[H.INTERVIEW]: true}) == H.OFFER, "legacy offer")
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
	check(FILM.reunion_evening(38, {}).is_empty() and FILM.spring_meeting(25, {}).is_empty(), "early cast")
	for rank in 4:
		var list := B.work_sheet(27, rank)
		check(list.size() == 3 + rank and list == B.work_sheet(27, rank), "unstable work")
	GameState.turn = 49
	GameState.flags.erase("settlement_subsidy_received")
	check(B.position().grant == 0, "second January")
	GameState.turn = 5
	GameState.money = 1500000
	var panel := preload("res://scenes/ui/LivingPlan.gd").new()
	add_child(panel)
	panel.committed.connect(func(food, action): committed.append([food, action]))
	for frame in 6:
		await get_tree().process_frame
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_A)
	check(panel.selected_food == 1, "D-pad did not change meal")
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_A)
	check(not panel.selected_action.is_empty(), "A did not choose action")
	check(panel.shift_estimate.text.contains(B.won(90000)) and GameState.money == 1500000, "shift preview booked money")
	var chosen := panel.selected_action
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_TRIGGER_RIGHT
	motion.axis_value = 1.0
	Input.parse_input_event(motion)
	for frame in 4:
		await get_tree().process_frame
	check(committed == [[1, chosen]], "R2 failed to confirm once")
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
