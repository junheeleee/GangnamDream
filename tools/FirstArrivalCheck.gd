extends Node
## Exercise the production chain and result reader, including the versions
## of these IDs still present on old saves.
const F := preload("res://systems/FullStoryFlow.gd")
const A := preload("res://systems/FirstArrival.gd")
const P := A.P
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
	for w in [145,148,150,240]:
		fixture._production_prepared_owner(snapshot,w)
		prefixes[w] = GameState.serialize().duplicate(true)
	var ok: bool = fixture._failures.is_empty()
	fixture.free()
	return ok


func _at(w: int, lang: String) -> void:
	GameState.load_from_dict(prefixes[w].duplicate(true))
	LocaleManager.language = lang
	GameState.money = 1000000
	GameState.housing = "goshiwon"


func _prior(id: String, week: int, decision: int, detail: Dictionary) -> void:
	var row := {"event_id":id,"turn":week,"choice_index":decision}
	row.merge(detail)
	GameState.event_log.append(row)
	GameState.events_seen += 1


func _start(id: String) -> bool:
	failure = "calendar " + id
	var first := A.SCHEDULE.quiet_week_source()
	if first != id: return false
	var quiet := LocaleManager.language in ["ko","zh-TW"]
	var roots := [first if quiet else "arc_35_orthodox_weight"]
	if not F.begin_chain(roots): return false
	failure += " " + str(roots)
	return roots == ([id] if quiet else [id]+["arc_35_orthodox_weight"]) and F.valid_session()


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
		var saved := {"event_id":id,"arrival":current.arrival}
		var reloaded := A.resume(raw,JSON.parse_string(JSON.stringify(saved)),false,lang)
		if reloaded != current:
			failure += " reload %s %s" % [current.arrival,reloaded.get("arrival","absent")]
			return false
		current = A.advance(current,step,lang)
	failure += " answer"
	if current.get("arrival_choice") != expected: return false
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
	var ctx := {"event_id":id,"arrival":current.arrival,"pending_result_choice_index":expected}
	failure += " restore"
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or A.resume(raw,ctx,true,lang) != current: return false
	ctx.arrival = ctx.arrival.duplicate()
	ctx.arrival.path = "zzz"
	if not A.resume(raw,ctx,true,lang).is_empty(): return false
	settled += 1
	return true


func _legacy() -> bool:
	failure = "existing invitation, missing invitation and ongoing older reading"
	_at(145,"ko")
	GameState.flags.arc_y3_jiyeon_departure_seen = true
	if A.SCHEDULE.pick("third_year_returns",145,GameState.flags) != P.CALL: return false
	GameState.flags.jiyeon_exam_accepted = true
	if A.SCHEDULE.pick("third_year_returns",145,GameState.flags) == P.CALL: return false
	_at(148,"ko")
	GameState.flags.erase("arc_intro_hyunsu_seen")
	GameState.cast.erase("hyunsu")
	if A.due() != "": return false
	GameState.flags.jiyeon_exam_accepted = true
	GameState.flags.jiyeon_beautifully_apart = true
	if A.due() != "": return false
	GameState.flags.arc_intro_hyunsu_seen = true
	if A.due() != P.ALONE: return false
	GameState.flags.hyunsu_passed = true
	if A.due() != "": return false
	# An ongoing unmarked call must still use the prior text and three answers.
	_at(148,"ko")
	if not F.begin_chain([P.CALL]): return false
	GameState.flags.jiyeon_exam_accepted = true
	if A.owns(P.CALL) or DataRegistry.find_event(P.CALL).choices.size() != 3: return false
	_at(150,"ko")
	GameState.flags.daeun_married = true
	GameState.flags.arc_daeun_year4_together_seen = true
	_prior(P.DAEUN,148,0,{"arrival":{"gangnam":false}})
	return A.due() == ""


func _couples(lang: String) -> bool:
	for path in [[0,1],[1,0],[0],[1]]:
		_at(148,lang)
		GameState.flags.daeun_romance_started = true
		GameState.flags.arc_intro_hyunsu_seen = true
		if path.size() == 1: GameState.housing = "gangnam"
		if not _start(P.DAEUN) or not _answer(P.DAEUN,path,path.back()): return false
		if GameState.flags.get("daeun_gangnam_first",false) != (path.size() == 2 and path.front() == 0): return false
		if GameState.has_deferred_event("callback_daeun_gangnam_first_echo"): return false
	for i in 4:
		_at(150,lang)
		var coin := i % 2 == 0
		var ring := 0 if i < 2 else 1
		var flags := GameState.flags
		flags.daeun_romance_started = true
		flags.arc_daeun_year4_together_seen = true
		flags.ep4_coin = true
		flags.ep4_spoke = true
		flags.ep4_lunch = coin
		_prior("ep4_bill",20,0,{})
		_prior("ep4_bus",20,0 if coin else 2,{})
		if not coin: _prior("ep4_goal",20,1,{})
		_prior(P.DAEUN,148,1,{"arrival":{"gangnam":i in [1,2]}})
		if not _start(P.PROPOSAL) or not _answer(P.PROPOSAL,[ring],ring,
				P.line(76 if coin else 78,lang),P.line(78 if coin else 76,lang)): return false
		if GameState.flags.get("daeun_married",false) != (ring == 0) or GameState.money != 1000000: return false
	_at(148,lang)
	GameState.flags.jiyeon_exam_accepted = true
	GameState.flags.arc_intro_hyunsu_seen = true
	if not _start(P.CALL) or not _answer(P.CALL,[0],0,P.line(131,lang)): return false
	for i in 3:
		_at(150,lang)
		GameState.flags.jiyeon_exam_accepted = true
		GameState.flags.jiyeon_romance_started = true
		GameState.flags.arc_jiyeon_year4_call_seen = true
		GameState.flags.used_sangchul_network_after = true
		_prior(P.CALL,148,0,{"arrival":{}})
		_prior(A.COST.CAFE,132,2+i,{"guarantor":{}})
		var notice := P.line(136,lang)
		if not _start(P.SEOUL) or not _answer(P.SEOUL,[i],i,notice if i == 0 else "","" if i == 0 else notice): return false
		if A.VISITS.exam_couple() != (i == 0): return false
	return true


func _memories(lang: String) -> bool:
	const REVIEW := preload("res://systems/LifeReview.gd")
	failure = "arrival memories " + lang
	_at(240,lang)
	_prior(P.DAEUN,148,1,{"arrival":{"gangnam":false,"path":"1"}})
	_prior("arc_daeun_wedding_night",216,0,{})
	if REVIEW._opening("daeunEnd0","with_daeun").get("place") != "daeun_newlywed_home": return false
	_at(240,lang)
	_prior(P.CALL,148,0,{"arrival":{}})
	_prior(P.SEOUL,150,0,{"arrival":{"leveraged":false}})
	_prior("arc_jiyeon_wedding_gap_decision",204,0,{})
	var first := REVIEW._opening("jiyeonEnd0","jiyeon_man")
	if first.get("line") != P.line(152,lang) or first.get("place") != "seoul_station_parents_ticket_gate": return false
	_at(240,lang)
	_prior(P.CALL,145,0,{})
	_prior(P.SEOUL,165,0,{})
	_prior("arc_jiyeon_wedding_gap_decision",204,0,{})
	return REVIEW._opening("jiyeonEnd0","jiyeon_man").get("place") == "office"


func _run() -> void:
	var faults := preload("res://tools/FirstArrivalPagesCheck.gd").run()
	if not faults.is_empty() or not _prepare() or not _legacy():
		push_error(failure + str(faults))
		get_tree().quit(1)
		return
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		if not _couples(lang) or not _memories(lang):
			push_error(failure)
			get_tree().quit(1)
			return
		for i in 2:
			_at(148,lang)
			GameState.flags.arc_intro_hyunsu_seen = true
			if i == 1: _prior("arc_y2_autumn_stall",87,1,{"autumn_answers":"01"})
			var message := P.line(180,lang)
			if not _start(P.ALONE) or not _answer(P.ALONE,[i],i,message if i else "","" if i else message):
				push_error(failure)
				get_tree().quit(1)
				return
	print("FIRST_ARRIVAL_OK ",settled)
	get_tree().quit(0)
