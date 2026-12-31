extends RefCounted
## W161. The legacy W164 menu can be a second root if Hyunsu never met
## the player. Previously opened chains never receive this episode marker.
const CLINIC_FLAG := "door212_clinic"
const P := preload("res://systems/Door212Pages.gd")
const STAGE := preload("res://systems/Door212Stage.gd")
const FACT := preload("res://systems/ThreePathsFacts.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const FAMILY := preload("res://systems/FamilyDoorHistory.gd")
const HOME := preload("res://systems/FamilyDoor.gd")
const SATURDAY := preload("res://systems/ThreePaths.gd")
const TRAIN := "arc_36_body_signal"
const NIGHT := "arc_y4_body_witness"
const NIGHTS := {"daeun":NIGHT,"jiyeon":NIGHT+"_jiyeon","":NIGHT+"_hyunsu"}
const BITS := ["friend","spoke","comfort","engaged","entered","hidden","father","march"]


static func _known() -> bool:
	return GameState.flags.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false)


static func _march() -> bool:
	for week in [153,157]:
		for id in SATURDAY.DAY_IDS[week]:
			var entry := FILM.choice_receipt(id)
			var m: Variant = entry.get("three_paths")
			if not m is Dictionary or m.get("partner") != "" or entry.get("turn") != week: continue
			if week == 153 and entry.get("choice_index") == 1: return true
			if week == 157 and ((m.get("protected") == 0 and entry.get("choice_index") == 0)
					or (m.get("protected") == 1 and entry.get("choice_index") == 1)): return true
	return false


static func _reason() -> String:
	# Use actual settlement months, independent of the declared aspiration.
	var months := {"trade":{},"bet":{}}
	for row in GameState.flags.get("life_settlements",{}).values():
		if row is Dictionary and months.has(row.get("kind")) and int(row.get("net",0)) != 0:
			months[row.kind][int((int(row.week)-1)/4)] = true
	for date in GameState.flags.get("free_trade_cash_legs",{}):
		var leg: Dictionary = GameState.flags.free_trade_cash_legs[date]
		if leg.get("sale",0) or leg.get("purchase",0):
			months.trade[int((int(date)-1)/4)] = true
	if months.trade.size() >= 2 and months.trade.size() > months.bet.size(): return "trade"
	if months.bet.size() >= 2 and months.bet.size() > months.trade.size(): return "bet"
	return ""


static func _stamp(id: String) -> Dictionary:
	var ward := FILM.choice_receipt(FAMILY.WARD)
	var visit := FILM.choice_receipt(FAMILY.VISIT)
	return {"part":"train" if id == TRAIN else "night", "path":"", "reply":"",
		"home":ImageRegistry._housing_background_id(GameState.housing), "partner":FACT.partner(),
		"friend":_known(), "father":HOME.father_here(), "march":_march(),
		"reason":_reason(), "comfort":GameState.flags.get("hyunsu_comforted",false),
		"spoke":GameState.flags.get("ep4_spoke",false) or FACT._answer("ep4_bill") == 0,
		"engaged":GameState.flags.get("daeun_married",false),
		"entered":FAMILY._index(ward.get("choice_index"),3),
		"hidden":visit.has("family_door") and visit.get("choice_index") == 1}


static func due() -> Array:
	if GameState.turn != 161 or not FLOW.is_full_run(): return []
	var flags := GameState.flags
	var result := []
	for target in [TRAIN,NIGHTS[FACT.partner()]]:
		var id := SCHEDULE.pick("door212",161,flags,{"door212_id":target})
		if id.is_empty(): return []
		result.append(id)
	return result


static func prepend(roots: Array, pair: Array) -> bool:
	if pair.is_empty(): return false
	var old := roots.duplicate()
	for id in [TRAIN,"health_checkup_00"] + NIGHTS.values(): roots.erase(id)
	roots.push_front(pair[1])
	roots.push_front(pair[0])
	return roots != old


static func marked(pair: Array) -> Array:
	if pair.is_empty(): return []
	return pair if pair[1] == NIGHT or _known() else [TRAIN]


static func owns(id: String) -> bool:
	if GameState.turn != 161 or (id != TRAIN and id not in NIGHTS.values()): return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("turn") == 161 and id in chain.get("door212",[])


static func _current(id: String) -> bool:
	var pending: Array = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{}).get("pending_event_ids",[])
	return owns(id) and not pending.is_empty() and pending.front() == id


static func valid_record(id: String, week: int, answer: int, m: Variant) -> bool:
	if week != 161 or not m is Dictionary or m.size() != BITS.size()+6: return false
	for key in BITS:
		if not m.get(key) is bool: return false
	if m.get("home") not in FAMILY.HOMES or m.get("partner") not in NIGHTS or m.get("reason") not in ["","trade","bet"]: return false
	if m.get("part") != ("train" if id == TRAIN else "night") or m.get("reply") not in ["0","1","2"] or not m.get("path") is String: return false
	if id != TRAIN and (id != NIGHTS[m.partner] or (not m.friend and id != NIGHT)): return false
	return answer >= 0 and P.choose(m,int(m.reply)).get("target") == answer


static func _base(id: String, m: Dictionary, rows: Array, lang: String) -> Dictionary:
	var body := STAGE.passage(rows,lang)
	return {"id":id,"title":P.line(0 if id == TRAIN else 37,lang),"description":body.text,
		"family_pages":body.pages,"door212":m.duplicate(),"choices":[],
		"background":STAGE.cut(body.pages.front(),m.home,m.partner).background}


static func _menu(id: String, m: Dictionary, lang: String) -> Dictionary:
	var view := P.page(m)
	if view.is_empty(): return {}
	var event := _base(id,m,view.rows,lang)
	for index in view.options.size():
		var option := {"choice_kind":"decision","text":P.line(view.options[index],lang)}
		if P.choose(m,index).has("next"):
			option.choice_kind = "expression"
			option.scene_prompt = true
		event.choices.append(option)
	if m.reply == "": return event
	var picked := int(m.reply)
	var outcome := P.choose(m,picked)
	if not outcome.has("target"): return {}
	var target: int = outcome.target
	var result := STAGE.passage(outcome.rows,lang)
	var choice := {"choice_kind":"decision","text":event.choices[picked].text,"result_text":result.text,
		"flags":["arc_36_body_signal_seen"],"effects":{}}
	if id != TRAIN:
		choice.flags = ["arc_y4_body_witness_seen","arc_y4_body_chose_"+["care","deadline","alone"][target]]
		if target != 0: choice.flags.append("ignored_body")
		# The former three outcomes now become known only after the last reply.
		# Resolve one of them, without charging for a meal or a second exam.
		var stop := FILM.choice_receipt(TRAIN)
		var rested: bool = stop.get("turn") == 161 and stop.get("choice_index") == 1
		var effect_index := 0 if outcome.visit else (1 if rested else 2)
		var prior: Dictionary = DataRegistry.find_event(TRAIN).choices[effect_index].effects
		choice.effects = {"health":prior.health,"mental":prior.mental}
		if outcome.visit:
			choice.effects.money = -P.NIGHT_FEE
			choice.flags.append("went_to_hospital")
			choice.flags.append(CLINIC_FLAG)
		if view.options[picked] == 129: choice.flags.append("door212_told_father")
	event.choices = DataRegistry.find_event(id).choices.duplicate(true)
	event.choices[target] = choice
	event.family_result_pages = result.pages
	event.door212_choice = target
	return event


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not owns(id) or not FLOW.is_full_run() or context.get("event_id",id) != id: return {}
	var saved: Variant = context.get("door212",{})
	if not saved is Dictionary: return {}
	if result:
		var r := FILM.choice_receipt(id)
		var a: Variant = r.get("choice_index")
		if r.get("turn") != 161 or not FAMILY._index(a,3) or saved != r.get("door212") or context.get("pending_result_choice_index") != a or not valid_record(id,161,int(a),saved): return {}
		return _menu(id,saved,lang)
	if not _current(id) or not saved.get("path","") is String: return {}
	var m := _stamp(id)
	m.path = saved.get("path","")
	if context.has("door212") and saved != m: return {}
	return _menu(id,m,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if not live or live.choices != event.choices: return {}
	var m: Dictionary = live.door212
	var step := P.choose(m,index)
	if not step: return {}
	if step.has("next"): return _menu(live.id,step.next,lang)
	m.reply = str(index)
	return _menu(live.id,m,lang)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id","")
	if not _current(id) or not FILM.choice_receipt(id).is_empty(): return false
	var index: int = event.choices.find(choice)
	if event.get("door212_choice") != index or not valid_record(id,161,index,event.get("door212")): return false
	var stamp := _stamp(id)
	stamp.path = event.door212.path
	stamp.reply = event.door212.reply
	return stamp == event.door212 and _menu(id,stamp,lang).choices == event.choices
