extends Node
## Exercise the production resolver and settlement, starting from a prepared
## W109. These fixtures do not replace the full, unmodified campaign traces.
const F := preload("res://systems/FullStoryFlow.gd")
const D := preload("res://systems/DaeunWeekend.gd")
const H := D.SCENE
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const LANGUAGES := ["ko","en","ja","zh-CN","zh-TW"]
const ROUTES := ["00000","111100","0011101","110111"]
var coverage := {}
var prefix := {}
var failure := ""


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _prepare() -> bool:
	GameState.start_new_game()
	if not F.initialize_fresh_run():
		failure += " new game"
		return false
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	fixture._production_prepared_owner(GameState.serialize().duplicate(true),H.WEEK)
	var ok: bool = fixture._failures.is_empty()
	fixture.free()
	GameState.money = 600000
	var flags: Dictionary = GameState.flags
	flags.merge({"autumn_store_stayed":true,"autumn_store_seen":true,"daeun_close_bond":true,"daeun_romance_started":true})
	if not ok or not D.due() or not SCHEDULE.pick("daeun_future",98,flags).is_empty():
		failure += " calendar"
		return false
	for key in ["daeun_ended","arc_daeun_05_together_seen","arc_daeun_year3_together_seen","arc_daeun_hometown_1_seen"]:
		flags[key] = true
		if D.due():
			failure += " unavailable partner or prior trip"
			return false
		flags.erase(key)
	flags.erase("autumn_store_stayed")
	var raw: Dictionary = DataRegistry.find_event(H.ID)
	if D.due() or SCHEDULE.pick("daeun_future",98,flags) != "arc_daeun_05_together":
		failure += " missing old evening"
		return false
	if not F.begin_chain([H.ID]) or D.active() or D.resume(raw,{},false,"ko") != raw:
		failure += " legacy train"
		return false
	# Preserve the already opened legacy train, even if flags alone look modern.
	flags.autumn_store_stayed = true
	if D.active() or D.resume(raw,{},false,"ko") != raw:
		failure += " already open train"
		return false
	var initial: Dictionary = GameState.serialize().duplicate(true)
	initial.flags[F.STATE_KEY].chain = {}
	initial.flags.autumn_store_stayed = true
	prefix = initial
	return true


func _test(route: String, lang: String, receipt: int, together: bool) -> bool:
	GameState.load_from_dict(prefix.duplicate(true))
	if receipt >= 0:
		GameState.event_log.append({"event_id":"ep4_receipt","turn":15.0,"choice_index":float(receipt)})
	else:
		# Owning the collectible is not evidence that this player saw the receipt.
		GameState.flags.ep4_receipt = true
	GameState.event_log.append({"event_id":"arc_y2_autumn_store","turn":83,"choice_index":0,
		"autumn_answers":"00001" if together else "00000"})
	GameState.events_seen += 2 if receipt >= 0 else 1
	var roots := ["arc_35_orthodox_weight"]
	if not F.begin_chain(roots) or roots != [H.ID,"arc_35_orthodox_weight"] or not F.valid_session():
		failure += " weekly roots"
		return false
	var raw: Dictionary = DataRegistry.find_event(H.ID)
	var event := D.resume(raw,{},false,lang)
	var start: float = GameState.money
	var size: int = GameState.events_seen
	var pages := []
	var last := -1
	for step in route.length():
		failure = str([lang,route,receipt,together,step])
		var answer := int(route[step])
		if not event.has("weekend") or event.weekend.receipt != (receipt != -1) or event.weekend.together != together:
			failure += " receipt"
			return false
		if event.weekend.path != route.left(step) or event.family_pages.size() != event.description.split("\n\n").size():
			failure += " paragraphs"
			return false
		if D.resume(raw,JSON.parse_string(JSON.stringify({"weekend":event.weekend})),false,lang) != event:
			failure += " reload prompt"
			return false
		for page in event.family_pages:
			pages.append(page[1])
			coverage[page[1]] = true
		if step == 3:
			if event.description.contains(H.word(76,lang)) != (receipt >= 0):
				failure += " amounts"
				return false
			if not event.description.contains(H.WORDS.data.entry_only[lang]):
				failure += " seven man won"
				return false
		if GameState.money != start or GameState.events_seen != size:
			failure += " premature charge"
			return false
		if event.choices[answer].get("scene_prompt",false) and GameState.apply_choice(event,event.choices[answer]):
			failure += " prompt charged"
			return false
		event = D.advance(event,answer,lang)
		last = answer
	if not event.has("family_result_pages"):
		failure += " no result"
		return false
	for page in event.family_result_pages:
		pages.append(page[1])
		coverage[page[1]] = true
	var hidden := route.ends_with("111")
	var door := route.length() == 7
	var bus := route == "111100"
	if (3 in pages) != together or (6 in pages) == together or (126 in pages) != (route == "00000") \
			or (127 in pages) != bus or (130 in pages) != (not door and not hidden) \
			or (159 in pages) != door or (147 in pages) == hidden or (164 in pages) != hidden:
		failure += " wrong route"
		return false
	failure += " commit"
	var forgery := event.duplicate(true)
	forgery.choices[last].effects.money = 12000000
	if GameState.apply_choice(forgery,forgery.choices[last]) or GameState.apply_choice(raw,raw.choices[0]):
		failure += " forged receipt"
		return false
	EventManager.current_event = event
	if not EventManager.resolve_current_event(last) or GameState.apply_choice(event,event.choices[last]):
		failure += " duplicate settlement"
		return false
	var flags: Dictionary = GameState.flags
	if not flags.get("daeun_hometown_visited",false) or flags.get(H.HELD,false) != hidden \
			or flags.get("daeun_year3_stable",false) == hidden or flags.get("daeun_first_night",false) == hidden:
		failure += " flags"
		return false
	failure += " restore"
	var ctx := {"event_id":H.ID,"pending_result_choice_index":last,"weekend":event.weekend}
	if not F.close_result(H.ID,last) or not F.close_result(H.ID,last):
		failure += " close"
		return false
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or GameState.money != start-H.FARE or GameState.events_seen != size+1 \
			or D.resume(raw,ctx,true,lang) != event or D.due():
		failure += " paid result"
		return false
	var read: Dictionary = F.snapshot().read_receipts[str(H.WEEK)].back()
	if read.get("weekend") != ctx.weekend:
		failure += " saved weekend"
		return false
	if not _gallery(event,last,lang,hidden):
		failure += " gallery"
		return false
	ctx.weekend.path = "111111"
	return D.resume(raw,ctx,true,lang).is_empty()


func _gallery(event: Dictionary, answer: int, lang: String, hidden: bool) -> bool:
	var before: Dictionary = GameState.serialize().duplicate(true)
	var roots := [H.ID,D.NIGHT]
	for root in roots:
		var snapshot := {"scene_id":root,"turn":H.WEEK,"player_name":"김민준","schema":MetaProgression.SCENE_REPLAY_SCHEMA,
			"moral_tint":0.0,"housing":"gosiwon","weekend":event.weekend,"weekend_answer":answer}
		var frozen := MetaProgression.validate_scene_replay_snapshot(root,snapshot)
		if root == D.NIGHT and hidden:
			if not frozen.is_empty(): return false
			continue
		var clip := D.replay(frozen,lang)
		if clip.is_empty() or clip.choices.size() != 1 or clip.choices[0].has("effects"):
			return false
		if clip.description.contains(H.word(147,lang)) != (root == D.NIGHT):
			return false
		if clip.description.contains(H.word(164,lang)) != hidden:
			return false
		if root == H.ID and clip.description.contains(H.word(76,lang)) != event.weekend.receipt:
			return false
		if clip.family_pages.size() != clip.description.split("\n\n").size():
			return false
		snapshot.weekend_answer = 2
		if not MetaProgression.validate_scene_replay_snapshot(root,snapshot).is_empty():
			return false
	return before == GameState.serialize()


func _run() -> void:
	var ok := _prepare()
	if not D._paper_read(0.0,15.0) or not D._paper_read(1.0,15.0) or D._paper_read(null,15) or D._paper_read(0.5,15):
		ok = false
		failure = "old receipt"
	var cases := 0
	for lang in LANGUAGES:
		if not ok: break
		LocaleManager.set_language(lang)
		DataRegistry.reload()
		coverage.clear()
		for route in ROUTES:
			if not ok: break
			for receipt in [-1,0,1]:
				if not ok: break
				for together in [false,true]:
					ok = _test(route,lang,receipt,together)
					if not ok: break
					cases += 1
		if ok:
			for n in 165:
				if n-1 in H.TITLES or n in [12,14,30,34,64,67,82,86,112,121,136,138,151,160]:
					continue
				if n not in coverage:
					ok = false
					failure = "unread " + H.key(n)
					break
		await get_tree().process_frame
	await AudioManager.drain_pending_timers_for_exit()
	BGMPlayer.stop()
	for stream in get_tree().root.find_children("*","AudioStreamPlayer",true,false):
		stream.stop()
	for tick in 30:
		OS.delay_msec(5)
		await get_tree().process_frame
	if not ok or cases != 120:
		push_error("DAEUN_WEEKEND_FAIL %s %d" % [failure,cases])
		get_tree().quit(1)
		return
	print("DAEUN_WEEKEND_OK cases=120 outcomes=4 langs=5")
	get_tree().quit()
