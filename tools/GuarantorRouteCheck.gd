extends Node
## Start each fixture with a real full-game owner, then settle every answer
## through EventManager, including the story's on-disk receipt round trip.
const F := preload("res://systems/FullStoryFlow.gd")
const G := preload("res://systems/GuarantorStory.gd")
const S := G.S
const I := G.I
var prefixes := {}
var failure := ""
var settled := 0


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _prepare() -> bool:
	GameState.start_new_game()
	if not F.initialize_fresh_run() or not G.enabled(GameState.flags): return false
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	var snapshot: Dictionary = GameState.serialize().duplicate(true)
	for w in [114,116,120,124,132,133,137,144]:
		fixture._production_prepared_owner(snapshot,w)
		prefixes[w] = GameState.serialize().duplicate(true)
	var ok: bool = fixture._failures.is_empty()
	fixture.free()
	return ok


func _at(w: int, lang: String) -> void:
	GameState.load_from_dict(prefixes[w].duplicate(true))
	LocaleManager.language = lang
	GameState.money = 1000000
	GameState.flags[G.OPT_IN] = true
	GameState.cast["jaehyuk"] = {"flags":{"first_train":true,"answered_mother":true}}


func _prior(id: String, week: int, decision: int, detail: Dictionary) -> void:
	var row := {"event_id":id,"turn":week,"choice_index":decision}
	row.merge(detail)
	GameState.event_log.append(row)
	GameState.events_seen += 1


func _start(ids: Array) -> bool:
	failure = "calendar " + str(ids)
	var first := G.SCHEDULE.quiet_week_source()
	if first != ("" if ids.is_empty() else ids.front()): return false
	var quiet := not ids.is_empty() and LocaleManager.language in ["ko","zh-TW"]
	var roots := [first if quiet else "arc_35_orthodox_weight"]
	if not F.begin_chain(roots): return false
	failure += " " + str(roots)
	return roots == (ids if quiet else ids+["arc_35_orthodox_weight"]) and F.valid_session()


func _answer(id: String, path: Array, expected: int, includes := "", excludes := "") -> bool:
	var lang := LocaleManager.language
	failure = "%s %s %s opening" % [lang,id,path]
	var raw: Dictionary = DataRegistry.find_event(id)
	var current := G.resume(raw,{},false,lang)
	var script := PackedStringArray()
	for step in path:
		failure += " step%d" % step
		if current.is_empty() or step >= current.choices.size(): return false
		script.append(current.description)
		var saved := {"event_id":id,"guarantor":current.guarantor}
		var reloaded := G.resume(raw,JSON.parse_string(JSON.stringify(saved)),false,lang)
		if reloaded != current:
			failure += " reload %s %s" % [current.guarantor,reloaded.get("guarantor","absent")]
			return false
		current = G.advance(current,step,lang)
	failure += " answer"
	if current.get("guarantor_choice") != expected: return false
	var choice: Dictionary = current.choices[expected]
	script.append(choice.result_text)
	var text := "\n".join(script)
	if includes != "" and not text.contains(includes): return false
	if excludes != "" and text.contains(excludes): return false
	var altered := current.duplicate(true)
	altered.choices[expected].effects.money = 999
	if GameState.apply_choice(altered,altered.choices[expected]): return false
	failure += " apply"
	EventManager.current_event = current
	if not EventManager.resolve_current_event(expected): return false
	failure += " close"
	if not F.close_result(id,expected) or not F.close_result(id,expected) or not F.valid_session(): return false
	if GameState.apply_choice(current,choice): return false
	var ctx := {"event_id":id,"guarantor":current.guarantor,"pending_result_choice_index":expected}
	failure += " restore"
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or G.resume(raw,ctx,true,lang) != current: return false
	ctx.guarantor = ctx.guarantor.duplicate()
	ctx.guarantor.path = "zzz"
	if not G.resume(raw,ctx,true,lang).is_empty(): return false
	settled += 1
	return true


func _legacy() -> bool:
	_at(120,"ko")
	for id in ["arc_father_06_confession","arc_sangchul_deduction","arc_sangchul_known_offer",
			"arc_sangchul_known_reflex","arc_y3_sangchul_deeper_room","arc_after_scam"]:
		if not G.retired(id,GameState.flags): return false
		GameState.add_deferred_event(id,2)
		if GameState.has_deferred_event(id): return false
	for key in G.EARLY:
		GameState.flags[key] = true
		if G.enabled(GameState.flags) or G.prepend([]): return false
		GameState.flags.erase(key)
	GameState.flags.erase(G.OPT_IN)
	GameState.add_deferred_event("arc_father_06_confession",2)
	return GameState.has_deferred_event("arc_father_06_confession") and not G.prepend([])


func _memories() -> bool:
	# Resolve the evidence itself as well as testing the prose with a matrix
	# of booleans. The same refusal can follow a trip to the police.
	failure = "December phone"
	for route in I.FILM.DECEMBER_CALLBACKS:
		for told in [false, true]:
			_at(120, "ko")
			_prior(I.FILM.DECEMBER_CALLBACKS[route], 47, 0 if told else 1, {"december_call": true})
			var heard := 25 if route == "refused" else 24
			if I.december() != (heard if told else 23):
				return false
			if route == "refused" and told:
				var locker := I.LOCKER.receipt(I.LOCKER.OFFER)
				if locker.is_empty():
					_prior(I.LOCKER.OFFER, 4, 0, {"locker_step": "station"})
				else:
					locker.locker_step = "station"
					locker.choice_index = 0
				if I.december() != 24:
					return false
	failure = "office, box and envelope"
	for year in [1, 2]:
		for took in [false, true]:
			_at(132, "ko")
			var book: Dictionary = GameState.flags[F.STATE_KEY].read_receipts
			var week := 14 + (int(year) - 1) * 48
			book[str(week)] = [{"event_id":"arc_invest_guidance","turn":week,"choice_index":0}]
			if year == 2:
				book["74"] = [{"event_id":"arc_y2_sangchul_first_favor","turn":74,"choice_index":0}]
			_prior(I.CHAIR, 124, 0 if took else 1, {})
			var before := I.memory()
			GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
			var memory := I.memory()
			failure = "office visit year=%d envelope=%s" % [year,took]
			if memory != before:
				return false
			if memory.favor != (year == 2) or memory.coffee != (year == 1) or memory.envelope != took:
				return false
	return true


func start_news(train: bool, lang: String) -> bool:
	_at(116,lang)
	_prior(S.DEADLINE.WARNING,108,0,{"deadline":{"friend":false}})
	GameState.flags.shovel_missing = true
	GameState.flags.joined_victims = true
	GameState.flags.shovel_station_photo = train
	GameState.cast.jaehyuk.flags.first_train = train
	return _start([S.PHOTO if train else S.REPORT])


func _routes(lang: String) -> bool:
	for index in 4:
		_at(114,lang)
		var paid := index != 1
		var f := GameState.flags
		f.jaehyuk_deadline_started = true
		f.arc_jaehyuk_hyunsu_warning_seen = true
		_prior(S.DEADLINE.PITCH,100,0 if paid else 2,{"deadline":{"path":"01"}})
		_prior(S.DEADLINE.WARNING,108,2 if index == 2 else 1,{"deadline":{"friend":true}})
		if not _start([S.APPROACH]): return false
		if not _answer(S.APPROACH,[1,mini(index,2)],index,S.line(32,lang)): return false
		if GameState.flags.get("jaehyuk_scammed",false) != (index == 3): return false
		if index in [0,2]:
			var path := [2,2] if index == 0 else [1]
			if not _answer(S.COUNTER,path,path.back(),S.line(98 if index == 0 else 139,lang)): return false
			if GameState.money != (6000000 if index == 0 else 9000000): return false
		elif not GameState.flags.get("shovel_station_photo",false): return false
	for train in [false,true]:
		var id := S.PHOTO if train else S.REPORT
		if not start_news(train,lang) or not _answer(id,[0],0,S.line(174,lang)): return false
	for partner in [false,true]:
		_at(120,lang)
		if partner:
			_prior(S.DEADLINE.WARNING,108,2,{"deadline":{"friend":true}})
			GameState.flags.shovel_search_done = true
			GameState.flags.arc_sangchul_met_seen = true
			_prior(S.COUNTER,114,2,{})
			if not _start([S.LETTER,I.CALL,I.SEVEN]): return false
			if not _answer(S.LETTER,[1,0],0,S.line(232,lang),S.line(198,lang)): return false
			if not _answer(I.CALL,[0],0,I.line(21,lang),I.line(2,lang)): return false
			if not _answer(I.SEVEN,[0],0,I.line(41,lang)): return false
		else:
			if not _start([I.CALL]) or not _answer(I.CALL,[1],1,I.line(2,lang)): return false
		if GameState.has_deferred_event("callback_father_confession_echo"): return false
		if GameState.flags.get("sangchul_truth_known",false) != partner: return false
	for closed in [false,true]:
		_at(124,lang)
		GameState.flags.imga_checked = true
		GameState.flags.sangchul_reported = closed
		if not _start([] if closed else [I.CHAIR]): return false
		if not closed and (not _answer(I.CHAIR,[0],0) or GameState.money != 3500000): return false
	for index in 6:
		_at(132,lang)
		GameState.flags.imga_chair_seen = true
		var path: Array = [[0,0],[1,1,1],[2,1,2],[0,3],[1,0],[2,0]][index]
		if not _start([I.CAFE]) or not _answer(I.CAFE,path,index,I.line([156,167,177,184,189,193][index],lang)): return false
		if GameState.money != 1000000: return false
		const NEXT := preload("res://systems/YearThreeFilm.gd")
		failure += " next month"
		if NEXT.scheduled(133,false) != NEXT.ALL_COSTS[index] or NEXT.scheduled(137,false) != NEXT.TRUTH_FATHER:
			return false
	return true


func _price_history() -> bool:
	const P := G.PRICE
	const FIFTH := preload("res://systems/FifthPromises.gd")
	failure = "Old article and Changwon"
	_at(137,"ko")
	var article: Dictionary = DataRegistry.find_event(P.Y.NEWS)
	_prior(I.CAFE,132,4,{"guarantor":{}})
	if G.owns(P.BATH) or P.Y.scheduled(137,false) != P.Y.TRUTH_NONE: return false
	if not GameState.choice_available(article,article.choices[1]): return false
	GameState.flags[P.Y.PRICE_READY] = true
	GameState.flags.imga_heard = true
	if not G.owns(P.BATH) or GameState.choice_available(article,article.choices[1]): return false
	if not GameState.choice_available(article,article.choices[0]) or not GameState.choice_available(article,article.choices[2]): return false
	GameState.flags.father_passed = true
	if G.owns(P.BATH) or G.owns(P.CLOSE) or P.Y.scheduled(137,true) != "": return false
	for i in [-1,0,1,2]:
		_at(144,"ko")
		GameState.turn = 240
		GameState.flags.full_story_ending_id = "gangnam_dream"
		if i >= 0: _prior(P.BATH,137,i,{"guarantor":{"cafe":4}})
		var ending := {"id":"gangnam_dream","description_if_known":{"sangchul_truth_buried":"old","other":"keep"}}
		FIFTH.close(ending,{})
		var variants: Dictionary = ending.description_if_known
		if variants.has("sangchul_truth_buried") == (i == 0) or not variants.has("other"): return false
	return true


func _price(lang: String) -> bool:
	const P := G.PRICE
	for cafe in range(-1,6):
		for w in [133,137,144]:
			if w == 133 and cafe < 0: continue
			for reply in (1 if w == 133 or (w == 137 and cafe < 0) else 3):
				_at(w,lang)
				GameState.flags.imga_heard = true
				GameState.flags[P.Y.PRICE_READY] = true
				if cafe >= 0: _prior(I.CAFE,132,cafe,{"guarantor":{}})
				var id: String = P.CLOSE if w == 144 else P.Y.scheduled(w,false)
				failure = "price calendar %s %d %s" % [lang,w,id]
				if id == "" or not G.owns(id) or not F.begin_chain([id]): return false
				var steps := [reply]
				var expected := reply
				var balance := 1000000
				var last := ""
				if w == 137:
					steps.push_front(reply % 2)
					if cafe < 0: expected = 2
					balance -= 124000
					last = P.STAGE.line(146,lang)
				elif w == 133 and cafe == 2:
					balance += 2000000
				elif w == 144:
					last = P.STAGE.line(163,lang)
				if not _answer(id,steps,expected,last): return false
				if GameState.money != balance: return false
	return true


func _run() -> void:
	if _prepare() and _legacy() and _memories() and _price_history():
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			if not _routes(lang) or not _price(lang):
				push_error("GUARANTOR_ROUTE_FAIL "+failure)
				get_tree().quit(1)
				return
		print("GUARANTOR_ROUTE_OK ",settled)
		get_tree().quit(0)
		return
	push_error("GUARANTOR_ROUTE_FAIL " + failure)
	get_tree().quit(1)
