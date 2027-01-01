extends Node
## Every late fifth-year episode: all fact combinations on paper, then real
## settlements, saves and reloads in five languages.
const F := preload("res://systems/FullStoryFlow.gd")
const A := preload("res://systems/LateStory.gd")
const LANGS := ["ko","en","ja","zh-CN","zh-TW"]
var prefixes := {}
var failure := ""
var settled := 0


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _prepare(weeks: Array) -> bool:
	GameState.start_new_game()
	if not F.initialize_fresh_run(): return false
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	var snapshot: Dictionary = GameState.serialize().duplicate(true)
	for w in weeks:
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
	GameState.flags.arc_intro_hyunsu_seen = true


func _prior(id: String, w: int, index: int, extras := {}) -> void:
	var row := {"turn":w,"event_id":id,"choice_index":index}
	row.merge(extras)
	GameState.event_log.append(row)
	GameState.events_seen += 1


# Visit every reply under every combination of facts. A row nobody can read,
# a reply with no result and a picture that does not exist all stop here.
func _paper() -> bool:
	var seen := {}
	for id in A.scenes():
		var spec: Dictionary = A.scenes()[id]
		var n: int = spec.facts.size()
		if A.span(id)[1] == 0:
			failure = "no date " + id
			return false
		var ends := {}
		var views := {}
		for bits in 1 << n:
			var known := []
			for i in n:
				if bits & (1 << i): known.append(spec.facts[i])
			var queue := [""]
			while not queue.is_empty():
				var path: String = queue.pop_back()
				var m := {"id":id,"path":path,"home":"apartment","facts":known}
				var at := A.walk(m)
				if at.is_empty():
					failure = "lost reply %s %s" % [id,m]
					return false
				if at.end >= 0:
					ends[at.end] = true
					if at.lead.is_empty(): failure = "empty result %s %s" % [id,path]; return false
					_mark(seen,views,spec.words,at.lead,m)
					continue
				var node: Dictionary = spec.nodes[at.node]
				var body := A.rows(node.rows,at.known)
				var whole: Array = at.lead + body
				if at.title < 0 or body.is_empty() or _unique(whole) != whole.size():
					failure = "bad page %s %s %s" % [id,m,whole]
					return false
				_mark(seen,views,spec.words,whole,m)
				var open := 0
				for i in node.options.size():
					if not A.available(m,i): continue
					open += 1
					_mark(seen,{},spec.words,[int(node.options[i].row)],m)
					queue.append(path+str(i))
				if open < 2:
					failure = "no choice %s %s" % [id,m]
					return false
		if ends.size() != int(spec.answers):
			failure = "answers %s %s" % [id,ends.keys()]
			return false
	for book in A.WORDS:
		var unread := []
		for n in A.WORDS[book].data.size():
			if not seen.has([book,n]) and n not in A.BOOK.data.books[book].get("unused",[]).map(func(x): return int(x)): unread.append(n)
		if not unread.is_empty():
			failure = "unread %s %s" % [book,unread]
			return false
	return true


func _unique(list: Array) -> int:
	var d := {}
	for x in list: d[x] = true
	return d.size()


func _mark(seen: Dictionary, views: Dictionary, book: String, list: Array, m: Dictionary) -> void:
	for n in list:
		seen[[book,n]] = true
		if views.has([n,m.facts]) or views.size() > 4000: continue
		views[[n,m.facts]] = true
		var s := A.cut([book,n,A._speaker(book,n)],m)
		var art: String = ImageRegistry.get_cg(s.insert) if s.insert != "" else ImageRegistry.get_background(s.background)
		if not ResourceLoader.exists(art): push_error("missing art %s %d %s" % [book,n,s.background]); failure = "art"
		if s.portrait != "" and not ResourceLoader.exists(ImageRegistry.get_portrait(s.portrait)): push_error("missing portrait %s %d %s" % [book,n,s.portrait]); failure = "art"
		if s.speaker != "" and A.caption(s.speaker,"민준") == "": push_error("missing name %s %d %s" % [book,n,s.speaker]); failure = "art"


func _start(id: String) -> bool:
	failure = "opening " + id
	if A.due() != id:
		print("due ",A.due()," ",id," facts ",F.valid_session())
		return false
	var roots := [id]
	return F.begin_chain(roots) and A.owns(id) and roots == [id]


func _answer(id: String, path: Array, expected: int, includes := [], excludes := []) -> bool:
	var lang := LocaleManager.language
	failure = "%s %s %s opening" % [lang,id,path]
	var raw: Dictionary = DataRegistry.find_event(id)
	var current := A.resume(raw,{},false,lang)
	var script := ""
	for step in path:
		if current.is_empty() or step >= current.choices.size(): return false
		script += current.description
		var saved: Dictionary = JSON.parse_string(JSON.stringify({"event_id":id,"late_story":current.late_story}))
		if A.resume(raw,saved,false,lang) != current: return false
		current = A.advance(current,step,lang)
	failure += " answer"
	if current.get("late_story_choice") != expected: return false
	var choice: Dictionary = current.choices[expected]
	script += choice.result_text
	for n in includes:
		if not script.contains(A.line(A.scenes()[id].words,n,lang)): failure += " lacks %d" % n; return false
	for n in excludes:
		if script.contains(A.line(A.scenes()[id].words,n,lang)): failure += " has %d" % n; return false
	failure += " apply"
	var altered := current.duplicate(true)
	altered.choices[expected].effects = {"money":999}
	if GameState.apply_choice(altered,altered.choices[expected]): return false
	EventManager.current_event = current
	if not EventManager.resolve_current_event(expected): return false
	failure += " close"
	if not F.close_result(id,expected) or not F.close_result(id,expected) or not F.valid_session(): return false
	if GameState.apply_choice(current,choice) or not F.snapshot().chain.pending_event_ids.is_empty(): return false
	failure += " restore"
	var context := {"event_id":id,"late_story":current.late_story,"pending_result_choice_index":expected}
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or A.resume(raw,context,true,lang) != current: return false
	context.late_story = context.late_story.duplicate(true)
	context.late_story.path = "zz"
	if not A.resume(raw,context,true,lang).is_empty(): return false
	settled += 1
	return true


func _couple(w: int, lang: String) -> void:
	_at(w,lang)
	GameState.flags.jiyeon_lovers_acknowledged = true
	GameState.flags.jiyeon_romance_started = true
	_prior(A.FACTS.ARRIVAL.P.SEOUL,158,0,{"arrival":{}})


func _first_house(lang: String) -> bool:
	const V := preload("res://systems/StoryVisits.gd")
	# Another couple, an older announcement and a later week stay as they were.
	_at(198,lang)
	GameState.flags.jiyeon_romance_started = true
	if A.due() != "" or A.retired("arc_jiyeon_wedding_gap"): failure = "older couple"; return false
	_couple(198,lang)
	if not A.retired("arc_y4_marriage_talk") or not A.retired("arc_jiyeon_wedding_gap"): failure = "old wedding returned"; return false
	GameState.flags[A.FACTS.THREE.JIYEON_ASKED] = true
	_prior(A.FACTS.AUTUMN.SCENES.w85,85,0,{"autumn_answers":"100"})
	if not _start(V.RETURN) or not _answer(V.RETURN,[1,1],1,[5,13,21],[4,10]): return false
	if V.jiyeon_status() != "together" or V.busan(199) or A.due() != "": failure = "door stays open"; return false
	for i in 4:
		_couple(198,lang)
		if not _start(V.RETURN) or not _answer(V.RETURN,[i%2,0],0,[],[4,5,21]): return false
		if V.partner() != "jiyeon" or V.local_partner(198) != "jiyeon": failure = "home together"; return false
		_couple(200,lang)
		_prior(V.RETURN,198,0,{"late_story":{}})
		GameState.flags.jiyeon_hill_home = true
		GameState.flags.father_passed = i > 1
		GameState.flags.told_jiyeon_about_records = i == 1
		GameState.money = 30000000 if i == 1 else 5000000
		var debt := GameState.get_loan_total()
		var cash: int = int(GameState.money)
		var hotel := i in [0,2]
		if not _start(V.WEDDING): return false
		if not _answer(V.WEDDING,([i%2] if i > 1 else []) + [0 if hotel else 1],0 if hotel else 1,[91 if hotel else 97],[69 if i < 2 else 36]): return false
		var cost := 20000000 if hotel else 0
		if GameState.money != maxi(0,cash-cost) or GameState.get_loan_total() != debt+maxi(0,cost-cash): failure = "hotel price"; return false
		_couple(204,lang)
		_prior(V.RETURN,198,0,{"late_story":{}})
		_prior(V.WEDDING,200,0 if hotel else 1,{"late_story":{}})
		GameState.flags.jiyeon_hill_home = true
		GameState.flags.arc_jiyeon_wedding_gap_seen = true
		GameState.flags.father_passed = i > 1
		cash = int(GameState.money)
		if A.retired("arc_jiyeon_wedding_night") == false: failure = "old night"; return false
		if not _start("arc_jiyeon_wedding_night_choice"): return false
		if not _answer("arc_jiyeon_wedding_night_choice",[i%2],i%2,[136,154] if hotel else [115,118 if i > 1 else 117],[115] if hotel else [136,154]): return false
		if GameState.money != cash - (0 if hotel else 168000): failure = "noodle price"; return false
	return true


func _seaweed(lang: String) -> bool:
	const ID := "arc_y5_gukbap_hyunsu"
	for i in 5:
		_at(201+i%4,lang)
		if i == 4: GameState.flags.declared_dream = true
		if i == 1: _prior(A.FACTS.SHOVEL.COUNTER,116,0,{"guarantor":{}})
		if i == 2: GameState.flags.father_passed = true
		if not _start(ID): return false
		if i == 4 and A.available({"id":ID,"path":"0","home":"apartment","facts":["declared"]},2): return false
		if not _answer(ID,[i%2,[0,1,2,0,3][i]],[0,1,2,0,2][i],[22,66] if i == 1 else [43 if i != 2 else 44],[43] if i == 1 else [22]): return false
		if GameState.flags.get("y5_far_hyunsu_told",false) != (i in [0,3]): return false
		if preload("res://systems/YearFiveFilm.gd").scheduled(209,false) == ID: return false
	_at(201,lang)
	GameState.flags.daeun_married = true
	return A.due() == ""


func _run() -> void:
	var ok := _paper() and failure == "" and _prepare([198,200,201,202,203,204])
	if ok:
		for lang in LANGS:
			ok = ok and _first_house(lang) and _seaweed(lang)
	if not ok:
		push_error(failure)
		get_tree().quit(1)
		return
	print("LATE_STORY_OK ",settled)
	get_tree().quit(0)
