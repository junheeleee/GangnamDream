extends Node
## Production chain through W99, then real prompts, spending and result restores.
const F := preload("res://systems/FullStoryFlow.gd")
const D := preload("res://systems/JaehyukDeadline.gd")
const H := preload("res://systems/DeadlineScene.gd")
const LANGUAGES := ["ko", "en", "ja", "zh-CN", "zh-TW"]
var prefix := {}
var path := ""
var receipts := 0
var error := ""


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _prepare() -> bool:
	GameState.start_new_game()
	if not F.initialize_fresh_run():
		return _fail("fresh")
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	fixture._production_prepared_owner(GameState.serialize().duplicate(true), 100)
	var errors := str(fixture._failures)
	var ok := fixture._failures.is_empty()
	fixture.free()
	if not ok:
		return _fail(errors)
	GameState.money = 7000000
	GameState.flags.arc_jaehyuk_reunion_seen = true
	GameState.flags.arc_jaehyuk_bond_seen = true
	GameState.flags.arc_jaehyuk_02b_seen = true
	prefix = GameState.serialize().duplicate(true)
	var raw: Dictionary = DataRegistry.find_event(H.PITCH)
	if D.active(H.PITCH) or not is_same(raw, D.resume(raw, {}, false, "ko")):
		return _fail("retroactive upgrade")
	if not F.begin_chain([H.PITCH]):
		return _fail("open")
	var old: Dictionary = GameState.serialize().duplicate(true)
	old.flags[F.STATE_KEY].chain.erase("deadline_id")
	GameState.load_from_dict(old)
	if not F.valid_session() or D.active(H.PITCH) or not is_same(raw, D.resume(raw, {}, false, "ko")):
		return _fail("legacy pitch")
	return true


func _run() -> void:
	var ok := _prepare()
	var runs := 0
	for lang: String in LANGUAGES:
		if not ok:
			break
		LocaleManager.set_language(lang)
		DataRegistry.reload()
		for way in 6:
			for legacy in [false, true]:
				path = "%s/%d/legacy=%s" % [lang, way, legacy]
				if not _case(way, lang, legacy):
					ok = false
					break
				runs += 1
			if not ok:
				break
		await get_tree().process_frame
	await AudioManager.drain_pending_timers_for_exit()
	BGMPlayer.stop()
	for stream in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		stream.stop()
	# The calendar closes on a month cue. A fixed-fps headless run can exit
	# before the audio thread has consumed the last stop request.
	var mix := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	var until := Time.get_ticks_msec() + clampi(ceili(mix * 2000.0) + 30, 120, 300)
	while Time.get_ticks_msec() < until:
		OS.delay_msec(5)
		await get_tree().process_frame
	if not ok or runs != 60 or receipts != 160:
		push_error("DEADLINE_CHECK_FAIL %s %s W%d receipt=%d" % [path, error, GameState.turn, receipts])
		get_tree().quit(1)
		return
	print("DEADLINE_CHECK_OK runs=60 receipts=160 langs=5")
	get_tree().quit()


func _fail(message: String) -> bool:
	error = message
	return false


func _open(id: String, lang: String) -> Dictionary:
	return D.resume(DataRegistry.find_event(id), {}, false, lang)


func _forward(week: int) -> bool:
	if not F.close_chain():
		return _fail("chain not closed")
	while GameState.turn < week:
		var was: int = GameState.turn
		if not F.valid_session() or not F.apply_background_for_turn(was):
			return _fail("routine")
		GameState.advance_calendar()
		if not F.complete_turn(was):
			return _fail("calendar")
	return F.valid_session() and GameState.turn == week


func _commit(event: Dictionary, id: String, answer: int, expense: int, lang: String) -> bool:
	if event.get("id") != id or not event.has("family_result_pages"):
		return _fail("wrong reply in " + id)
	var raw: Dictionary = DataRegistry.find_event(id)
	var before: float = GameState.money
	var size: int = GameState.events_seen
	var fake := event.duplicate(true)
	fake.choices[answer].effects.money = 999999
	if GameState.apply_choice(fake, fake.choices[answer]) or GameState.apply_choice(raw, raw.choices[answer]):
		return _fail("substituted receipt")
	EventManager.current_event = event
	if not EventManager.resolve_current_event(answer):
		return _fail("commit " + id)
	var choice: Dictionary = event.choices[answer]
	if choice.get("text", "").is_empty() or choice.get("result_text", "").is_empty() \
			or GameState.apply_choice(event, choice) or GameState.events_seen != size + 1 \
			or GameState.money != before - expense:
		return _fail("wrong text, cost or duplicate " + id)
	var resume := {"event_id":id, "deadline":event.deadline, "pending_result_choice_index":answer}
	if not F.valid_session() or D.resume(raw, resume, true, lang) != event:
		return _fail("open result " + id)
	if F.close_result(id, (answer + 1) % 2) or not F.close_result(id, answer) or not F.close_result(id, answer):
		return _fail("result index")
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or D.resume(raw, JSON.parse_string(JSON.stringify(resume)), true, lang) != event \
			or GameState.money != before - expense or GameState.events_seen != size + 1:
		return _fail("restore " + id)
	var state := F.snapshot()
	for row: Dictionary in [GameState.event_log.back(), state.read_receipts[str(GameState.turn)].back(), state.chain.closed_results.back()]:
		if row.event_id != id or row.choice_index != answer or not D._same(row.deadline,event.deadline):
			return _fail("conflicting accounts " + id)
	resume.deadline = {"home":"other"}
	if not D.resume(raw, resume, true, lang).is_empty():
		return _fail("corrupt stamp")
	receipts += 1
	return true


func _load_prefix(train: bool, lang: String, legacy: bool) -> void:
	var start := prefix.duplicate(true)
	if legacy:
		start.flags.erase(F.GUARANTOR.OPT_IN)
	GameState.load_from_dict(start)
	GameState.cast.erase("hyunsu")
	GameState.flags.arc_intro_hyunsu_seen = true
	GameState.housing = ["gosiwon","oneroom","villa","apartment","gangnam"][LANGUAGES.find(lang)]
	if train:
		GameState.apply_cast_effect("jaehyuk",{"flags":["first_train","answered_mother"]})


func _case(way: int, lang: String, legacy: bool) -> bool:
	var train := way < 3
	var route := way % 3
	_load_prefix(train,lang,legacy)
	var roots := ["arc_y3_father_avoidance_document"]
	if D.due() != H.PITCH or not F.begin_chain(roots) or roots != [H.PITCH,"arc_y3_father_avoidance_document"]:
		return _fail("parallel document")
	_load_prefix(train,lang,legacy)
	if not F.begin_chain([H.PITCH]):
		return _fail("no pitch")
	var event := _open(H.PITCH,lang)
	if not event.has("deadline") or not event.description.contains(H.word(7 if train else 8,lang)):
		return _fail("holiday")
	var cost := [3000000,1000000,0]
	for index in [way / 3,route]:
		if GameState.apply_choice(event,event.choices[index]):
			return _fail("prompt paid")
		event = D.advance(event,index,lang)
		if event.is_empty() or D.resume(DataRegistry.find_event(H.PITCH),JSON.parse_string(JSON.stringify({"deadline":event.deadline})),false,lang) != event:
			return _fail("prompt restore " + str([index,event.get("deadline")]))
	if event.choices.size() != 3 or event.description.contains(H.word("scarf",lang)) != train:
		return _fail("scarf")
	# The train ride, the December call and the borrowed business card
	# survive different saves. Their memories must not imply one another.
	for flags in 8:
		var memo := {"train":bool(flags & 1), "pears":bool(flags & 2),
				"card":bool(flags & 4), "path":"10", "payment":-1}
		var pages: Array = H._rows(H.PITCH,memo)[0]
		if pages.has(68) != (memo.train and memo.pears) or pages.has(69) != memo.card \
				or pages.has("scarf") != (memo.train and not memo.pears) \
				or pages.has("pears") != (memo.pears and not memo.train):
			return _fail("unearned memory")
	var cash: float = GameState.money
	for i in 2:
		GameState.money = cost[i]-1
		if GameState.choice_available(event,event.choices[i]):
			return _fail("unfunded")
		GameState.money += 1
		if not GameState.choice_available(event,event.choices[i]):
			return _fail("exact cost")
	GameState.money = cash
	if not _commit(D.advance(event,route,lang),H.PITCH,route,cost[route],lang):
		return false
	if not _forward(104):
		return false
	if route < 2:
		if D.due() != H.SUPPER or not F.begin_chain([H.SUPPER]):
			return _fail("no supper")
		var dinner := _open(H.SUPPER,lang)
		if not dinner.description.contains(H.word(91+route,lang)) or not dinner.description.contains(H.word(96,lang)):
			return _fail("deposit")
		for found in [true,false]:
			var story := dinner.deadline.duplicate() as Dictionary
			story.envelope = found
			if H._rows(H.SUPPER,story)[0].has(93) != found:
				return _fail("unused envelope")
		var reply := way % 2
		if not _commit(D.advance(dinner,reply,lang),H.SUPPER,reply,[-170000,30000][route],lang):
			return false
		if not _forward(108):
			return false
	else:
		if D.due() != "":
			return _fail("refused but served")
		while GameState.turn < 108:
			var was: int = GameState.turn
			if not F.apply_background_for_turn(was):
				return _fail("empty week")
			GameState.advance_calendar()
			if not F.complete_turn(was):
				return _fail("calendar")
	if D.due() != H.WARNING or not F.begin_chain([H.WARNING]):
		return _fail("no warning")
	var warning := _open(H.WARNING,lang)
	if not warning.description.contains(H.word(131,lang)) or warning.description.contains(H.word(121,lang)) != (route < 2):
		return _fail("wrong witness")
	for i in 3:
		var trial := D.advance(warning,i,lang)
		if trial.choices[i].result_text.contains(H.word(154,lang)) != (route < 2 and i == 0):
			return _fail("wrong call")
		var pages: Array = trial.family_result_pages
		if pages.size() != trial.choices[i].result_text.split("\n\n").size():
			return _fail("result placement")
		for n in pages.size():
			var shot := preload("res://systems/FamilyDoorPlayback.gd").cut(trial,true,n)
			if shot.is_empty():
				return _fail("portrait")
	var no_contact: Dictionary = warning.deadline.duplicate()
	no_contact.friend = false
	for i in 3:
		var letter := H.menu(H.WARNING,no_contact,lang,i)
		if letter.description.contains(H.word(131,lang)) or not letter.description.contains(H.word("group",lang)) or letter.choices[i].cast_effects.has("hyunsu"):
			return _fail("missing letter")
		for result in [false,true]:
			var pages: Array = letter.family_result_pages if result else letter.family_pages
			for n in pages.size():
				var shot := preload("res://systems/FamilyDoorPlayback.gd").cut(letter,result,n)
				if "hyunsu" in shot.participants or shot.speaker == "hyunsu":
					return _fail("ghost visit")
	var answer := LANGUAGES.find(lang) % 3
	var paid := answer == 0 and route < 2
	if not _commit(D.advance(warning,answer,lang),H.WARNING,answer,-500000 if paid else 0,lang):
		return false
	# Only the original campaign schedules a fixed confrontation. The
	# roster choice in the new run must leave W114 up to the player.
	if GameState.flags.get("tried_to_withdraw",false) != paid \
			or GameState.has_deferred_event("arc_jaehyuk_04a_ghost") != (legacy and route < 2) \
			or GameState.has_deferred_event("arc_jaehyuk_04b_counter") != (legacy and route == 2):
		return _fail("follow up")
	return F.close_chain()
