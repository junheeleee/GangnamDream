extends Node
## Drive both roots in a single week. Reload every prompt, including both knocks.
const F := preload("res://systems/FullStoryFlow.gd")
const A := preload("res://systems/Door212.gd")
const P := A.P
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
	for w in [161]:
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


func _prior(id: String, week: int, decision: int, detail: Dictionary) -> void:
	var row := {"event_id":id,"turn":week,"choice_index":decision}
	row.merge(detail)
	GameState.event_log.append(row)
	GameState.events_seen += 1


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
		var number: int = P.page(current.door212).options[step]
		if current.choices[step].text != P.line(number,lang): return false
		seen[number] = true
		if current.door212.path in ["0","0k"] and current.door212.partner != "daeun":
			if current.choices.size() != 1 or not P.tapping(current.door212): return false
		var saved := {"event_id":id,"door212":current.door212}
		var reloaded := A.resume(raw,JSON.parse_string(JSON.stringify(saved)),false,lang)
		if reloaded != current:
			failure += " reload %s %s" % [current.door212,reloaded.get("door212","absent")]
			return false
		current = A.advance(current,step,lang)
	failure += " answer"
	if current.get("door212_choice") != expected: return false
	var choice: Dictionary = current.choices[expected]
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
	if GameState.apply_choice(current,choice): return false
	var ctx := {"event_id":id,"door212":current.door212,"pending_result_choice_index":expected}
	failure += " restore"
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or A.resume(raw,ctx,true,lang) != current: return false
	ctx.door212 = ctx.door212.duplicate()
	ctx.door212.path = "zzz"
	if not A.resume(raw,ctx,true,lang).is_empty(): return false
	settled += 1
	return true


func _partner(person: String) -> void:
	if person == "daeun": GameState.flags.daeun_romance_started = true
	if person == "jiyeon":
		GameState.flags.jiyeon_exam_accepted = true
		_prior("arc_jiyeon_year4_seoul",150,0,{})


func _cover(rows: Array) -> void:
	for row in rows:
		var n: int = row[1]
		seen[n] = true
		if n in [0,12,37,82,96,119]: seen[n+1] = true


func _run_night(lang: String, who: String, step: int, dawn: int, father: int) -> bool:
	_at(161,lang)
	_partner(who)
	var flags := GameState.flags
	flags.arc_intro_hyunsu_seen = true
	flags.hyunsu_comforted = dawn == 0
	flags.daeun_married = who == "daeun" and dawn == 0
	flags.ep4_spoke = dawn == 0
	flags.father_passed = father < 0
	if step == 0:
		flags.life_settlements = {"a":{"kind":"bet","net":1,"week":88},"b":{"kind":"bet","net":1,"week":100}}
	elif step == 1:
		flags.free_trade_cash_legs = {"1":{"purchase":1},"80":{"sale":1}}
	_prior(A.FAMILY.WARD,92,1 if dawn == 0 else 3,{})
	_prior(A.FAMILY.VISIT,89,1,{"family_door":{}})
	if who == "" and dawn == 0: _prior(A.SATURDAY.SAT+"_deal_only",153,1,{"three_paths":{"partner":""}})
	var id: String = A.NIGHTS[who]
	failure = "roots "+id
	var roots := [A.TRAIN,"health_checkup_00"]
	if not F.begin_chain(roots) or roots != [A.TRAIN,id] or not F.valid_session(): return false
	if not _answer(A.TRAIN,[step%2],step%2) or GameState.money != 1000000: return false
	GameState.health = 50
	GameState.mental = 50
	var path := [step]
	if step != 0: path.append(dawn)
	elif who != "daeun": path.append_array([0,0])
	if father >= 0: path.append(father)
	if not _answer(id,path,step,P.line(92,lang) if step == 0 else P.line(102,lang),P.line(126,lang) if father < 0 else ""): return false
	var treated := step == 0 or dawn == 0 or father == 0
	failure += " payment"
	if GameState.money != 1000000 - (62000 if treated else 0): return false
	var condition := [55,48] if treated else ([53,53] if step%2 == 1 else [45,47])
	if GameState.health != condition[0] or GameState.mental != condition[1]:
		failure += " vitals %s vs %s" % [[GameState.health,GameState.mental],condition]
		return false
	if GameState.flags.get("door212_clinic",false) != treated or GameState.flags.get("door212_told_father",false) != (father == 0): return false
	if not GameState.flags.get("arc_y4_body_chose_"+["care","deadline","alone"][step],false): return false
	if GameState.flags.get("ignored_body",false) != (step != 0): return false
	return true


func _checks() -> bool:
	if not _prepare(): return false
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		seen.clear()
		for who in ["","jiyeon","daeun"]:
			if who != "daeun":
				_at(161,lang)
				_partner(who)
				GameState.flags.erase("arc_intro_hyunsu_seen")
				if GameState.cast.has("hyunsu"): GameState.cast.hyunsu.met = false
				var roots := [A.TRAIN]
				failure = "legacy "+who+" "+str(A.due())
				if not F.begin_chain(roots) or roots != [A.TRAIN,A.NIGHTS[who]] or A.owns(roots[1]): return false
			for step in 3:
				for dawn in 2:
					for father in [-1,0,1]:
						if not _run_night(lang,who,step,dawn,father): return false
		for n in 141:
			if not seen.has(n):
				failure = "missing %d" % n
				return false
	return true


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("DOOR212_OK ",settled)
	get_tree().quit(0)
