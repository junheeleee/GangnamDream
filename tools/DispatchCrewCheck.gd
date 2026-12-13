extends "res://tools/ChapterStoryCheck.gd"
## Isolated rules + live InputEvent coverage. No real saves and no time skip
## counted as a playthrough. Full runs are a separate evidence lane.
const D := preload("res://systems/DispatchCrew.gd")
const W := preload("res://scenes/ui/WorkShift.gd")
const BOARD := preload("res://scenes/ui/DispatchBoard.gd")


func _ready() -> void:
	var qa := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file() != qa:
		push_error("DispatchCrewCheck requires an isolated QA namespace.")
		get_tree().quit(1)
		return
	GameState.start_new_game()
	AudioManager.sfx_enabled = false
	_verify_grades()
	_verify_book()
	_verify_board()
	await _live()
	BGMPlayer.stop()
	await AudioManager.drain_pending_timers_for_exit()
	for player in AudioManager._pool:
		player.stop()
		player.stream = null
	AudioManager._sounds.clear()
	await preload("res://tools/AudioMixClock.gd").drain(get_tree())
	if not failures:
		print("DISPATCH_CREW_OK years=5 trades=4 locales=5 weeks=239 reload=1 input=Space/Enter/pad")
	get_tree().quit(int(failures > 0))


func _seed() -> void:
	var rows := {}
	for i in 48:
		var list := []
		for kind in ["cover", "store", "delivery", "duty"]:
			list.append({"returns": 0, "kind": kind})
		rows[str(i + 1)] = list
	GameState.flags = {B.COVER: rows}


func _verify_grades() -> void:
	_seed()
	for tier in range(1, 5):
		GameState.turn = tier * 48
		check(B.grade("day") == tier - 1, "early grade")
		GameState.turn += 1
		for trade in ["base", "cover", "store", "day", "delivery", "duty"]:
			check(B.grade(trade) == tier, "wrong year or trade")
			var bonus := B.premium(trade, tier, 0)
			check(bonus > B.premium(trade, tier - 1, 0) and bonus == 2 * B.premium(trade, tier, 1), "premium")
			check(B.premium(trade, tier, 2) == 0, "base protection")
			var panel: W = W.new() if trade in ["base", "cover"] else Service.new()
			panel.setup(trade, B.wage(trade, 12), GameState.turn)
			check(panel.level == tier and panel.boxes.size() >= 2, "spot check shortcut")
			if trade == "duty":
				check(panel.boxes[1].audit == tier, "Hanbit annual sheet")
			elif trade == "delivery":
				check(panel.budget < 100 and panel.budget > 0, "unreachable route")
				check(panel.boxes.size() == B.load_size("delivery", 0, "delivery", 1), "compounding detour")
				check((panel._alternate().x < 0) == (tier >= 3), "express")
			elif trade in ["day", "store"]:
				for r in panel.boxes:
					var reject: bool = r.expiry < r.handoff or (tier >= 2 and r.lot == r.recall) or (tier >= 3 and r.temp > r.limit)
					check(reject == bool(r.target), "handover, recall or cold chain")
			else:
				for r in panel.boxes:
					check(not r.rule.is_empty() and r.target < panel.lanes, "unreadable label")
			panel.free()
	GameState.flags = {}
	check(B.grade("cover") == 0, "late starter skipped training")
	for i in 5:
		GameState.flags.get_or_add(B.COVER, {})[str(i+1)] = [{"returns": 0, "kind": "day"}]
	check(B.grade("store", "day", 0) == 1 and B.grade("store", "day", 1) == 0, "pending preview")
	check(B.grade("delivery", "day", 0) == 0, "cross-trade unlock")


func _verify_book() -> void:
	_seed()
	GameState.turn = 193
	GameState.money = 800000
	var before: float = GameState.money
	var p := D.blank()
	p.mask = 1
	check(not D.commit(193, "base", p), "unworked shift")
	check(B.record_shift(193, "base", B.load_size("base", 0), 0), "base record")
	check(not D.commit(193, "base", {"cash": 1000000}), "client supplied cash")
	var expected := D.quote(D.offer(193, "base"), p)
	check(D.commit(193, "base", p) and not D.commit(193, "base", p), "duplicate dispatch")
	check(before == GameState.money, "preview paid")
	var disk: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.start_new_game()
	GameState.load_from_dict(disk)
	check(not D.available(193, "store") and D.paid(193) == expected.cash, "reload")
	check(B.add_cover(193, 1, B.load_size("store", 0), 1, "store"), "paid store")
	var receipt := B.settle_week(193, 1)
	check(receipt.worked == 2 and receipt.premium == 36000 and receipt.dispatch == expected.cash, "ledger")
	check(receipt.earned == 106000 + expected.cash and GameState.money == before + receipt.earned - receipt.cost, "wage reconciliation")
	check(B.settle_week(193, 1).is_empty(), "double settlement")


func _verify_board() -> void:
	GameState.flags = {}
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		for key in D.COPY.data:
			check(not str(D.COPY.data[key].get(lang, "")).is_empty(), "missing: " + key + " " + lang)
	for w in range(2, 241):
		GameState.turn = w
		var offer := D.offer(w, "base")
		check(offer == D.offer(w, "base") and offer.year == (w - 1) / 48 + 1, "reroll")
		var board := BOARD.new()
		board.setup(offer)
		check(board._toggle("send") == 0, "empty truck")
		check(board.hit.has("stock") == (w >= 49 and w < 240), "prepack")
		check(board.hit.has("help") == (w >= 97), "courier")
		check(board.hit.has("book") == (w >= 145 and w < 240), "deposit")
		check(board.hit.has("shop3") == (w >= 193), "return trip")
		var best := D.blank()
		var high := -1
		for m in range(1, 1 << offer.need.size()):
			var choice := D.blank()
			choice.mask = m
			var result := D.quote(offer, choice)
			if result.reason == "" and result.cash > high:
				best = choice
				high = result.cash
			if m & 8 and m & (1 << offer.partner):
				check(result.link > 0 and result.load < result.crates, "missing backhaul")
		check(high > 0, "no viable delivery")
		if offer.goal: best.build = 1 if w < 49 else 2
		if w == 49: best.stock = true
		if w == 145: best.book = 2
		if w == 50: check(offer.stock == 2, "lost prepack")
		if w == 146: check(offer.due == 2, "lost booking")
		if w == 48: check(offer.cart == 1, "investment")
		check(B.record_shift(w, "base", B.load_size("base", 0), 0), "weekly proof")
		check(D.commit(w, "base", best), "weekly close %d" % w)
	check(D.state().runs == 239 and D.state().signboard == 4, "upgrade limit")


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _live() -> void:
	_seed()
	GameState.turn = 193
	var shift := W.new()
	shift.setup("base", B.COVER_PAY, GameState.turn)
	shift.week_total = B.COVER_PAY
	add_child(shift)
	if not await _idle(shift): return
	check(shift.coaching and shift.level == 4, "missing new rule")
	await _press(JOY_BUTTON_Y)
	check(shift.reading and ControllerHints.is_pad_active(), "pad guide")
	await _key(KEY_SPACE)
	check(not shift.reading and not shift.held and not ControllerHints.is_pad_active(), "Space leaked past guide")
	for n in shift.boxes.size():
		await _key(KEY_SPACE)
		check(shift.held, "Space pick")
		for i in 4:
			if shift.selected == shift.boxes[n].target: break
			await _key(KEY_RIGHT)
		await _key(KEY_ENTER)
		if not await _idle(shift): return
	check(shift.phase == "done" and shift.pay == 94000, "paid grade")
	await _press(JOY_BUTTON_X)
	if not shift.board:
		check(false, "west did not open crew")
		shift.queue_free()
		return
	await _key(KEY_SPACE)
	check(shift.board.plan.mask == 1, "Space load")
	await _press(JOY_BUTTON_B)
	check(shift.board == null and shift.dispatch_plan.is_empty() and shift.pay == 94000, "cancel mutated")
	await _tap(shift, W.CREW_AREA.get_center())
	if not shift.board:
		check(false, "click did not open crew")
		shift.queue_free()
		return
	await _press(JOY_BUTTON_A)
	var amount: int = shift.board.result.cash
	await _trigger()
	check(shift.board == null and shift.pay == 94000 + amount and shift.phase == "done", "R2 leaked")
	check(not D.has_run(193), "crew paid before clock out")
	await _key(KEY_SPACE)
	check(not is_instance_valid(shift), "Space clock-out")
