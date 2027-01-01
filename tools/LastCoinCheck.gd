extends Node
## Test prepared weeks, all endings and restoration, separately from full campaigns.
const F := preload("res://systems/FullStoryFlow.gd")
const A := preload("res://systems/LastCoin.gd")
var seen := {}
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
	if not F.initialize_fresh_run(): return false
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	var snapshot: Dictionary = GameState.serialize().duplicate(true)
	for w in [175,197,199,203]:
		fixture._production_prepared_owner(snapshot,w)
		prefixes[w] = GameState.serialize().duplicate(true)
	var ok: bool = fixture._failures.is_empty()
	failure = str(fixture._failures)
	fixture.free()
	return ok


func _at(w: int, lang: String) -> void:
	GameState.load_from_dict(prefixes[w].duplicate(true))
	LocaleManager.language = lang
	GameState.money = 1000000
	GameState.housing = "gosiwon"


func _answer(id: String, path: Array, expected: int, includes := "", excludes := "") -> bool:
	var lang := LocaleManager.language
	failure = "%s %s %s opening" % [lang,id,path]
	var raw: Dictionary = DataRegistry.find_event(id)
	var current := A.resume(raw,{},false,lang)
	var script := PackedStringArray()
	for step in path:
		failure += " step%d" % step
		if current.is_empty() or step >= current.choices.size(): return false
		script.append(current.description)
		_cover(current.family_pages)
		if id == A.P.DAY:
			var sounds := []
			for row in current.family_pages:
				if A.P.cut(row,current.last_coin).detail == "coin": sounds.append(row[1])
			var handover: bool = current.last_coin.path != "" and current.last_coin.coin > 0
			if sounds != ([107] if handover else []): return false
		var book: GDScript = A.SOUP if id == A.SOUP.ID else (A.GUEST if id in A.GUEST.WEEK else A.P)
		var page: Dictionary = book.page(current.last_coin)
		var number: int = page.options[step]
		if current.choices[step].text != book.line(number,lang): return false
		seen[number] = true
		var saved := {"event_id":id,"last_coin":current.last_coin}
		var reloaded := A.resume(raw,JSON.parse_string(JSON.stringify(saved)),false,lang)
		if reloaded != current:
			failure += " reload %s %s" % [current.last_coin,reloaded.get("last_coin","absent")]
			return false
		current = A.advance(current,step,lang)
	failure += " answer"
	if current.get("last_coin_choice") != expected: return false
	var choice: Dictionary = current.choices[expected]
	if choice.has("follow_up_event"): return false
	script.append(choice.result_text)
	_cover(current.family_result_pages)
	var text := "\n".join(script)
	if includes != "" and not text.contains(includes): return false
	if excludes != "" and text.contains(excludes): return false
	var altered := current.duplicate(true)
	altered.choices[expected].effects = {"money":999}
	if GameState.apply_choice(altered,altered.choices[expected]): return false
	failure += " apply"
	EventManager.current_event = current
	if not EventManager.resolve_current_event(expected): return false
	failure += " close"
	if not F.close_result(id,expected) or not F.close_result(id,expected) or not F.valid_session(): return false
	if not F.snapshot().chain.pending_event_ids.is_empty(): return false
	if GameState.apply_choice(current,choice): return false
	var ctx := {"event_id":id,"last_coin":current.last_coin,"pending_result_choice_index":expected}
	failure += " restore"
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or A.resume(raw,ctx,true,lang) != current: return false
	for other in ["ko","en","ja","zh-CN","zh-TW"]:
		var view := A.resume(raw,ctx,true,other)
		if view.get("family_result_pages") != current.family_result_pages: return false
	ctx.last_coin = ctx.last_coin.duplicate()
	ctx.last_coin.path = "zzz"
	if not A.resume(raw,ctx,true,lang).is_empty(): return false
	settled += 1
	return true



func _cover(rows: Array) -> void:
	for row in rows: seen[int(row[1])] = true


func _prior(id: String, w: int, index: int, extras := {}) -> void:
	var row := {"turn":w,"event_id":id,"choice_index":index}
	row.merge(extras)
	GameState.event_log.append(row)
	GameState.events_seen += 1


func _couple(w: int, lang: String, drawer := false, coin := 0) -> void:
	_at(w,lang)
	GameState.flags.daeun_romance_started = true
	if not drawer: GameState.flags.daeun_married = true
	_prior(A.ARRIVAL.P.PROPOSAL,150,1 if drawer else 0,{"arrival":{"coin":coin>0}})
	if coin:
		GameState.flags.ep4_coin = true
		GameState.flags.ep4_spoke = true
		GameState.flags.ep4_lunch = coin < 3
		_prior("ep4_bill",18,0)
		_prior("ep4_bus",18,coin-1)
		if coin == 3: _prior("ep4_goal",18,0)


func _start(id: String) -> bool:
	failure = "opening " + id
	if A.due() != id:
		print("due ",A.due()," ",A.reserved()," ",F.valid_session()," ",A._stamp(id))
		return false
	var roots := [id]
	if not F.begin_chain(roots) or not A.owns(id):
		print("chain ",F.valid_session()," ",F.snapshot().chain," raw ",DataRegistry.find_event(id).size())
		return false
	return true


func _checks() -> bool:
	if not _prepare(): return false
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		_at(197,lang)
		GameState.flags.daeun_married = true
		if A.reserved(): return false
		_couple(175,lang)
		if preload("res://systems/LifeDecisions.gd").ready("prep",175,true): return false
		for i in range(8):
			var drawer := i < 4
			var signed_name := i in [0,1,4,5,6]
			var book := i in [0,1,3,5,7]
			var delay := i in [1,3,6,7]
			_couple(197,lang,drawer,i%4)
			if i == 0: GameState.housing = "gangnam"
			GameState.flags[A.THREE.DAEUN_SIGNED] = signed_name
			GameState.flags[A.FACT.WEEKEND.HELD] = book
			var cash := 40000000 if i == 4 else 740000
			GameState.money = cash
			var debt := GameState.get_loan_total()
			if not _start(A.P.MAGNET): return false
			var route := [1 if delay else 0] if drawer else []
			if book or signed_name: route.append(1 if delay else 0)
			if drawer and delay: route.append(i % 3)
			if not _answer(A.P.MAGNET,route,route[0]): return false
			var cost := A.THREE.NAME_RELEASE_COST if signed_name and not delay else 0
			if GameState.money != maxi(0,cash-cost) or GameState.get_loan_total() != debt+maxi(0,cost-cash): return false
			if GameState.flags.get(A.RETURNED,false) != (book and not delay): return false
			if GameState.flags.get(A.RELEASED,false) != (cost>0): return false
			if GameState.flags.get(A.CROSSED,false) != delay: return false
			if GameState.flags.get("daeun_married",false) != (not drawer or not delay): return false
		for i in range(3):
			_couple(199,lang)
			var cost: int = [8000000,31000000,0][i]
			GameState.money = cost
			if not _start(A.P.PREP): return false
			var ev := A.resume({"id":A.P.PREP},{},false,lang)
			if i==2 and (not A.advance(ev,0,lang).is_empty() or not A.advance(ev,1,lang).is_empty()): return false
			if not _answer(A.P.PREP,[i],i) or GameState.money != 0: return false
		for i in range(8):
			_couple(203,lang,false,i%4)
			GameState.flags.arc_daeun_wedding_seen = true
			GameState.flags.father_passed = i>=4
			GameState.flags.arc_intro_hyunsu_seen = i%2==1
			if GameState.cast.has("hyunsu"): GameState.cast.hyunsu.met = i%2==1
			GameState.flags.minseo_real_talk = i==1
			GameState.flags[A.CROSSED] = i in [1,4]
			_prior("arc_y5_first_table",194,0,{"first_day":{}})
			if i not in [0,4]: _prior(A.SHOVEL.DEADLINE.SUPPER,104,0,{"deadline":{}})
			if i == 5: _prior(A.CHANGWON.TRAIN,174,0)
			if i in [1,2]: _prior(A.SHOVEL.COUNTER,116,0,{"guarantor":{}})
			if not _start(A.P.DAY): return false
			var yes := 107+i%4 if i%4 else 122
			if not _answer(A.P.DAY,[i%2,1 if i==4 else int(i/2)%2],0,A.P.line(yes,lang),A.P.line(75 if i>=4 else 77,lang)): return false
			if not GameState.flags.get("arc_daeun_wedding_day_seen",false) or A.reserved(): return false
		for n in range(155):
			if not seen.has(n):
				failure = "unread line %d" % n
				return false
		seen.clear()
	return true


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("LAST_COIN_OK ",settled)
	get_tree().quit(0)
