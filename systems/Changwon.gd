extends RefCounted
## The scheduler owns dates. At W188 only adopt the verdict already picked
## by MainGame. Never infer survival from the last train or the last call.
const P := preload("res://systems/ChangwonPages.gd")
const STAGE := preload("res://systems/ChangwonStage.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const HOME := preload("res://systems/FamilyDoor.gd")
const FACT := preload("res://systems/ThreePathsFacts.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const THREE := preload("res://systems/ThreePaths.gd")
const SHOVEL := preload("res://systems/ShovelScene.gd")
const TRAIN := "arc_father_call_on_ktx_number"
const BILL := "arc_y4_bill_night"
const NOTICE := "arc_y4_father_crisis_contact"
const WALK := "arc_y4_father_crisis_stabilized"
const LOSS := "arc_father_passing"
const ROOF := "arc_year4_close"
const BILLS := {"daeun":BILL,"jiyeon":BILL+"_jiyeon","":BILL+"_unattached"}
const PARTS := {TRAIN:"train",BILL:"night",BILL+"_jiyeon":"night",BILL+"_unattached":"night",
	NOTICE:"notice",WALK:"walk",LOSS:"loss",ROOF:"roof",ROOF+"_father_passed":"roof"}
const WEEKS := {"train":174,"night":181,"notice":185,"walk":188,"loss":188,"roof":192}
const BITS := {"train":[],"night":["medicine","clinic"],"notice":["entered"],
	"walk":["shoes"],"loss":["called","shoes","wrong_name","friend","station","met","told"],
	"roof":["passed","gangnam"]}


static func due(roots: Array) -> String:
	var w: int = GameState.turn
	if w not in [174,181,185,188,192] or not FLOW.is_full_run(): return ""
	var target := ""
	var alive := HOME.father_here()
	if not alive and w != 192: return ""
	match w:
		174: target = TRAIN
		181: target = BILLS[FACT.partner()]
		185: target = NOTICE
		188:
			if roots.has(WALK) == roots.has(LOSS): return ""
			target = WALK if roots.has(WALK) else LOSS
		192: target = ROOF if alive else ROOF+"_father_passed"
	return SCHEDULE.pick("changwon",w,GameState.flags,{"changwon_id":target})


static func replace_root(roots: Array, id: String) -> bool:
	if id == "": return false
	var old := roots.duplicate()
	var at := roots.size()
	for key in old:
		if (PARTS.get(key,"") == PARTS[id]) or (id == TRAIN and key == "arc_father_call_on_ktx"):
			at = mini(at,roots.find(key))
			roots.erase(key)
	roots.insert(mini(at,roots.size()),id)
	return old != roots


static func owns(id: String) -> bool:
	if not PARTS.has(id) or WEEKS[PARTS[id]] != GameState.turn: return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("turn") == GameState.turn and chain.get("changwon") == id


static func _current(id: String) -> bool:
	var pending: Array = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{}).get("pending_event_ids",[])
	return owns(id) and not pending.is_empty() and pending.front() == id


static func _medicine() -> bool:
	# Saturday yellow or the actual Monday trip. The other Monday answer
	# depends on the appointment kept on Saturday.
	var f := GameState.flags
	return f.get("arc_y4_three_promises_protected_father",false) or f.get("arc_y4_missed_cost_repaired_father",false)


static func _stamp(id: String) -> Dictionary:
	var f := GameState.flags
	var m := {"part":PARTS[id],"partner":FACT.partner(),"path":"","reply":"",
		"home":ImageRegistry._housing_background_id(GameState.housing)}
	match m.part:
		"night":
			m.medicine = _medicine()
			m.clinic = bool(f.get("door212_clinic",false))
		"notice":
			m.entered = HOME.H._index(FILM.choice_receipt(HOME.H.WARD).get("choice_index"),3)
		"walk","loss":
			m.shoes = SHOVEL.memory().shoes
			if m.part == "loss":
				m.called = FACT._answer(TRAIN) == 0 and FACT._week(TRAIN) == 174
				m.wrong_name = FACT._answer("arc_y2_fee_price") in [0,1] or \
					(THREE.read_week(153) and f.get("arc_y4_three_promises_protected_deal",false))
				m.friend = f.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false)
				m.station = FACT._answer(SHOVEL.COUNTER) == 0 and FILM.choice_receipt(SHOVEL.COUNTER).has("guarantor")
				m.met = FILM.read("arc_sangchul_01_answer") or FILM.read("arc_sangchul_ng_meet") \
					or f.get("arc_sangchul_met_seen",false) or f.get("sangchul_met",false)
				m.told = FACT._answer("arc_y3_truth_heard_by_father") == 0
		"roof":
			m.passed = not HOME.father_here()
			m.gangnam = GameState.housing == "gangnam"
	return m


static func valid_record(id: String, week: int, index: int, m: Variant) -> bool:
	if not PARTS.has(id) or week != WEEKS[PARTS[id]] or not m is Dictionary: return false
	if m.get("part") != PARTS[id] or m.size() != 5+BITS[m.part].size(): return false
	if m.get("partner") not in BILLS or m.get("home") not in HOME.H.HOMES: return false
	for bit in BITS[m.part]:
		if not m.get(bit) is bool: return false
	if m.part == "night" and id != BILLS[m.partner]: return false
	if m.part == "roof" and m.passed != (id != ROOF): return false
	return index >= 0 and m.get("path") is String and m.get("reply") in ["0","1","2"] and P.target(m,int(m.reply)) == index


# The old platforms and missed-call prompts are only for old saves. Reuse
# each terminal consequence, including the delayed callback and cast change.
static func catalog(event: Dictionary) -> Array:
	var id: String = event.get("id","")
	if not PARTS.has(id): return []
	var options: Array = event.choices.duplicate(true)
	if id == LOSS:
		options = []
		for end in ["arc_father_passing_hospital_room","arc_father_passing_deal_morning"]:
			options.append(DataRegistry.find_event(end).choices[0].duplicate(true))
	for option in options:
		option.choice_kind = "decision"
		for key in ["follow_up_event","text_if_moral","result_if_moral","result_paragraph_backgrounds","result_text_if_known"]:
			option.erase(key)
	return options


static func _menu(id: String, m: Dictionary, lang: String) -> Dictionary:
	var view := P.page(m)
	if not view: return {}
	var body := STAGE.passage(view.rows,lang)
	var event := {"id":id,"title":P.line(69 if m.path != "" else view.rows.front(),lang),
		"description":body.text,"choices":[],"family_pages":body.pages,"changwon":m.duplicate(),
		"background":STAGE.cut(body.pages.front(),m).background}
	var choices := catalog(DataRegistry.find_event(id))
	for i in view.options.size():
		var target := P.target(m,i)
		var option: Dictionary = choices[target].duplicate(true) if target >= 0 else {"choice_kind":"expression","scene_prompt":true}
		option.text = P.line(view.options[i],lang)
		if target >= 0:
			var result := STAGE.passage(view.endings[i],lang)
			option.result_text = result.text
			if m.reply == str(i):
				event.family_result_pages = result.pages
				event.changwon_choice = target
				choices[target] = option
				event.choices = choices
				return event
		event.choices.append(option)
	return event if m.reply == "" else {}


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not owns(id) or not FLOW.is_full_run() or context.get("event_id",id) != id: return {}
	var saved: Variant = context.get("changwon",{})
	if not saved is Dictionary: return {}
	if result:
		var r := FILM.choice_receipt(id)
		var a: Variant = r.get("choice_index")
		if not HOME.H._index(a,3) or r.get("turn") != GameState.turn or saved != r.get("changwon") \
				or context.get("pending_result_choice_index") != a or not valid_record(id,GameState.turn,int(a),saved): return {}
		return _menu(id,saved,lang)
	if not _current(id): return {}
	var m := _stamp(id)
	m.path = saved.get("path","")
	if context.has("changwon") and saved != m: return {}
	return _menu(id,m,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if not live or live.choices != event.choices or index < 0 or index >= live.choices.size(): return {}
	var m: Dictionary = live.changwon
	if live.choices[index].get("scene_prompt",false): m.path = "0"
	else: m.reply = str(index)
	return _menu(live.id,m,lang)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id","")
	if not _current(id) or not FILM.choice_receipt(id).is_empty(): return false
	var index: int = event.choices.find(choice)
	if event.get("changwon_choice") != index or not valid_record(id,GameState.turn,index,event.get("changwon")): return false
	var stamp := _stamp(id)
	stamp.path = event.changwon.path
	stamp.reply = event.changwon.reply
	return stamp == event.changwon and _menu(id,stamp,lang).choices == event.choices
