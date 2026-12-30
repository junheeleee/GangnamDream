extends Node
## Exercise the production chain and result reader, including the versions
## of these IDs still present on old saves.
const F := preload("res://systems/FullStoryFlow.gd")
const A := preload("res://systems/ThreePaths.gd")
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
	for w in [153,157,177,240]:
		fixture._production_prepared_owner(snapshot,w)
		prefixes[w] = GameState.serialize().duplicate(true)
	var ok: bool = fixture._failures.is_empty()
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
		var saved := {"event_id":id,"three_paths":current.three_paths}
		var reloaded := A.resume(raw,JSON.parse_string(JSON.stringify(saved)),false,lang)
		if reloaded != current:
			failure += " reload %s %s" % [current.three_paths,reloaded.get("three_paths","absent")]
			return false
		current = A.advance(current,step,lang)
	failure += " answer"
	if current.get("three_paths_choice") != expected: return false
	var choice: Dictionary = current.choices[expected]
	script.append(choice.result_text)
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
	var ctx := {"event_id":id,"three_paths":current.three_paths,"pending_result_choice_index":expected}
	failure += " restore"
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or A.resume(raw,ctx,true,lang) != current: return false
	ctx.three_paths = ctx.three_paths.duplicate()
	ctx.three_paths.path = "zzz"
	if not A.resume(raw,ctx,true,lang).is_empty(): return false
	settled += 1
	return true


func _partner(person: String) -> void:
	if person == "daeun": GameState.flags.daeun_romance_started = true
	if person == "jiyeon":
		GameState.flags.jiyeon_exam_accepted = true
		_prior("arc_jiyeon_year4_seoul",150,0,{})


func _march(lang: String) -> bool:
	for who in ["daeun","jiyeon",""]:
		for line in 3:
			_at(153,lang)
			_partner(who)
			GameState.mental = 90
			for flag in A.FACT.WEEKEND._settlement("00011").flags:
				GameState.flags[flag] = true
			var first := A.SAT + ("" if who == "daeun" else "_deal_only")
			var before := A.FACT.stamp("sat")
			if not before.held or before.partner != who or not _start(first) or not _answer(first,[line],[0,2,1][line]):
				return false
			if GameState.money != 1000000 + (A.FLOOR_FEE if line == 1 else 0): return false
			var memory := preload("res://systems/AfterChoice.gd").saturday_memory()
			var row: int = [29,54,{"daeun":57,"jiyeon":75,"":82}[who]][line]
			if memory.get("line","") != LocaleManager.saved_story_line(P.line(row,lang)): return false
			if not GameState.flags.get("arc_y4_three_promises_protected_"+["father","deal","person"][line],false): return false
			for i in 2:
				_at(157,lang)
				_prior(first,153,[0,2,1][line],{"three_paths":before})
				GameState.flags.arc_y4_three_promises_seen = true
				for j in 3:
					var status := "protected_" if j == line else "missed_"
					GameState.flags["arc_y4_three_promises_"+status+["father","deal","person"][j]] = true
				var id: String = A.MON + ["_person_deal","","_father_deal"][line]
				if not _start(id) or not _answer(id,[i],1-i if line == 0 else i): return false
				var site: String = [["deal","person"],["father","person"],["father","deal"]][line][i]
				if not GameState.flags.get("arc_y4_missed_cost_repaired_"+site,false): return false
				if GameState.money != 1000000: return false
	return true


func _paper(lang: String) -> bool:
	for who in ["daeun","jiyeon",""]:
		for original in [true,false]:
			var mapping := [1,0,2,3] if original else [0,1,2,3]
			if who == "jiyeon": mapping.append(4)
			if who == "": mapping = [1,2] if original else [1,2,0]
			for i in mapping.size():
				_at(177,lang)
				_partner(who)
				GameState.flags.arc_y4_three_promises_missed_deal = true
				GameState.flags.arc_y4_missed_cost_repaired_deal = original
				var id: String = A.DESK if original else A.PAPER.DOCUMENT_GAP
				if who == "jiyeon": id = A.PAPER.SEOUL if original else A.PAPER.SEOUL_GAP
				if who == "" and original: id = A.PAPER.CONTRACT
				var path := [3,i-3] if who == "jiyeon" and i >= 3 else [i]
				if not _start(id) or not _answer(id,path,mapping[i]): return false
				var signed: bool = who == "daeun" and i == 3
				if GameState.money != 1000000 + (A.NAME_ADVANCE if signed else 0): return false
				for flag in ["arc_daeun_test_seen","used_daeun_as_means","crossed_line",A.DAEUN_SIGNED]:
					if GameState.flags.get(flag,false) != signed: return false
				if GameState.flags.get(A.JIYEON_ASKED,false) != (who == "jiyeon" and i >= 3): return false
				if GameState.flags.get(A.JIYEON_LIED,false) != (who == "jiyeon" and i == 4): return false
				if GameState.event_log.back().has("contract_terms"): return false
				var filed: bool = i == (0 if who == "" else 1)
				if GameState.flags.get("arc_y4_borrowed_name_own_name_counteroffer",false) != (filed and who == ""):
					failure += " solo filing " + id
					return false
				if GameState.flags.get("arc_y4_borrowed_name_reduced_to_self",false) != (filed and who != ""):
					failure += " reduce " + id
					return false
				var paper := preload("res://systems/LateChoices.gd")._paper()
				if paper != ("filed" if filed else "three_paths"):
					failure += " paper " + paper
					return false
	return A.NAME_RELEASE_COST > A.NAME_ADVANCE


func _earlier() -> bool:
	failure = "mother passbook"
	for path in ["0000","00010","000110","00011"]:
		_at(153,"ko")
		_partner("daeun")
		var settled := A.FACT.WEEKEND._settlement(path)
		for flag in settled.flags: GameState.flags[flag] = true
		var m := A.FACT.stamp("sat")
		var hidden: bool = path == "00011"
		if m.held != hidden or P.page(m).endings[2].has(66) != hidden: return false
		if settled.effects.money != -A.FACT.WEEKEND.FARE: return false
	failure = "old records"
	for week in [153,157]:
		_at(week,"ko")
		GameState.flags.father_passed = true
		if A.due() != "": return false
	_at(157,"ko")
	GameState.flags.arc_y4_three_promises_seen = true
	_prior(A.SAT,153,1,{})
	if A.due() != "": return false
	_at(153,"ko")
	GameState.flags.jaehyuk_reported = true
	if A.FACT.stamp("sat").news: return false
	_prior("callback_jaehyuk_reported_witness",152,1,{})
	if not A.FACT.stamp("sat").news: return false
	GameState.event_log.back().turn = 153
	return not A.FACT.stamp("sat").news


func _run() -> void:
	if not preload("res://tools/ThreePathsPagesCheck.gd").check() or not _prepare() or not _earlier():
		push_error("three paths setup "+failure)
		get_tree().quit(1)
		return
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		if not _march(lang) or not _paper(lang):
			push_error(failure)
			get_tree().quit(1)
			return
	print("THREE_PATHS_OK ",settled)
	get_tree().quit(0)
