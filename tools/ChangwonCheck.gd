extends Node
## Test prepared weeks, all endings and restoration, separately from full campaigns.
const F := preload("res://systems/FullStoryFlow.gd")
const A := preload("res://systems/Changwon.gd")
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
	for w in [174,181,185,188,192]:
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
		var number: int = P.page(current.changwon).options[step]
		if current.choices[step].text != P.line(number,lang): return false
		seen[number] = true
		var saved := {"event_id":id,"changwon":current.changwon}
		var reloaded := A.resume(raw,JSON.parse_string(JSON.stringify(saved)),false,lang)
		if reloaded != current:
			failure += " reload %s %s" % [current.changwon,reloaded.get("changwon","absent")]
			return false
		current = A.advance(current,step,lang)
	failure += " answer"
	if current.get("changwon_choice") != expected: return false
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
	var ctx := {"event_id":id,"changwon":current.changwon,"pending_result_choice_index":expected}
	failure += " restore"
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or A.resume(raw,ctx,true,lang) != current: return false
	for other in ["ko","en","ja","zh-CN","zh-TW"]:
		var view := A.resume(raw,ctx,true,other)
		if view.get("family_result_pages") != current.family_result_pages: return false
	ctx.changwon = ctx.changwon.duplicate()
	ctx.changwon.path = "zzz"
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
		if n in P.TITLES: seen[n+1] = true


func _start(id: String, old := "") -> bool:
	var roots := [id if old == "" else old]
	failure = "start %s W%d" % [id,GameState.turn]
	return F.begin_chain(roots) and roots == [id] and F.valid_session() and A.owns(id)


func _checks() -> bool:
	if not _prepare(): return false
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		seen.clear()
		for i in 2:
			_at(174,lang)
			GameState.flags.arc_father_03_seen = true
			GameState.flags.arc_father_medication_seen = true
			if not _start(A.TRAIN,"arc_father_call_on_ktx"): return false
			if not _answer(A.TRAIN,[i],i,P.line(23 if i == 0 else 28,lang)): return false
			if not GameState.flags.get(["called_father_on_ktx","did_not_call_father_on_ktx"][i],false): return false
			const LATE := preload("res://systems/LateChoices.gd")
			var reply := "heardRiver" if i == 0 else "missedRiver"
			if LATE.train_reply() != reply or LATE.line(reply).is_empty(): return false
			if preload("res://systems/AfterChoice.gd").text("lift_"+reply).is_empty(): return false
		for who in ["","jiyeon","daeun"]:
			for first in [true,false]:
				for pick in 3:
					_at(181,lang)
					_partner(who)
					GameState.flags.door212_clinic = first
					GameState.flags.arc_y4_three_promises_protected_father = first
					var id: String = A.BILLS[who]
					if not _start(id): return false
					var required: int = [41,48 if first else 49,54 if first else 55][pick]
					if not _answer(id,[pick],[0,2,1][pick],P.line(required,lang)): return false
					if GameState.money != 1000000 - (487300 if pick == 0 else 0): return false
					if GameState.flags.get("father_care_coordinated",false) != (pick == 1): return false
					if GameState.flags.get("father_care_left_open",false) != (pick != 1): return false
		for pick in [[0,0],[0,1],[0,2],[1],[2]]:
			for attended in [true,false]:
				_at(185,lang)
				if attended: _prior(A.HOME.H.WARD,91,0,{})
				GameState.flags.arc_y4_bill_night_seen = true
				if not _start(A.NOTICE): return false
				var n: int = [81,103,108][pick[0]]
				if pick == [0,1]: n = 88 if attended else 87
				if not _answer(A.NOTICE,pick,pick[0],P.line(n,lang)): return false
				if GameState.money != 1000000 - (58000 if pick[0] == 0 else 0): return false
		for i in 2:
			for bought in [true,false]:
				_at(188,lang)
				if bought: _prior(A.SHOVEL.DEADLINE.SUPPER,104,0,{"deadline":{}})
				if not _start(A.WALK) or not _answer(A.WALK,[i],i,P.line(132,lang)): return false
				if not GameState.flags.get("father_crisis_stabilized",false) or not A.HOME.father_here(): return false
				for who in ["","jiyeon","daeun"]:
					_at(188,lang)
					_partner(who)
					GameState.flags.arc_intro_hyunsu_seen = true
					GameState.flags.arc_sangchul_met_seen = true
					if bought:
						_prior(A.SHOVEL.DEADLINE.SUPPER,104,0,{"deadline":{}})
						_prior(A.TRAIN,174,0,{})
						_prior("arc_y2_fee_price",56,1,{})
						_prior(A.SHOVEL.COUNTER,114,0,{"guarantor":{}})
						_prior("arc_y3_truth_heard_by_father",135,0,{})
					if not _start(A.LOSS) or not _answer(A.LOSS,[i],i,P.line(175 if bought else 176,lang)): return false
					failure += " verdict"
					if A.HOME.father_here() or GameState.money != 1000000 + 5000000*i: return false
					if not GameState.flags.get(["tried_to_go_to_father","chose_money_over_father"][i],false): return false
		for passed in [false,true]:
			for i in 3:
				_at(192,lang)
				GameState.flags.father_passed = passed
				if i == 1: GameState.housing = "gangnam"
				var id := A.ROOF + ("_father_passed" if passed else "")
				if not _start(id,A.ROOF) or not _answer(id,[i],i,P.line(199,lang),P.line(189 if passed else 194,lang)): return false
		for n in 203:
			if not seen.has(n):
				failure = "missing %d" % n
				return false
	return true


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("CHANGWON_OK ",settled)
	get_tree().quit(0)
