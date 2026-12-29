extends RefCounted
## The chain marks new readings. An older save can be halfway through a
## different version of the same event, even during the very same week.
const P := preload("res://systems/FirstArrivalPages.gd")
const STAGE := preload("res://systems/FirstArrivalStage.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const COST := preload("res://systems/YearThreeFilm.gd")
const HISTORY := preload("res://systems/FamilyDoorHistory.gd")
const AUTUMN := preload("res://systems/AutumnMeetings.gd")
const WEEKS := {P.DAEUN:148,P.CALL:148,P.ALONE:148,P.PROPOSAL:150,P.SEOUL:150}


static func due() -> String:
	if GameState.turn not in [148,150] or not FLOW.is_full_run(): return ""
	return SCHEDULE.pick("first_arrival",GameState.turn,GameState.flags)


static func eligible(id: String) -> bool:
	if not FILM.choice_receipt(id).is_empty(): return false
	match id:
		P.PROPOSAL:
			return VISITS.daeun_live() and FILM.choice_receipt(P.DAEUN).has("arrival")
		P.SEOUL:
			return VISITS.exam_couple() and FILM.choice_receipt(P.CALL).has("arrival")
		P.DAEUN:
			return VISITS.daeun_live()
		P.CALL:
			return VISITS.exam_couple()
		P.ALONE:
			return not VISITS.exam_couple() and VISITS.partner().is_empty() \
				and (GameState.flags.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false))
	return false


# A legacy proposal must not be queued behind the new answer on the same
# evening. Older calls and ongoing proposal chains keep their own follow-ups.
static func reserved(id: String, week: int) -> bool:
	if week < 145 or week > 150 or not FLOW.is_full_run(): return false
	match id:
		P.CALL: return week <= 148 and VISITS.exam_couple()
		P.DAEUN: return week <= 148 and VISITS.daeun_live()
		P.PROPOSAL: return week == 150 and FILM.choice_receipt(P.DAEUN).has("arrival")
	return false


static func owns(id: String) -> bool:
	if WEEKS.get(id) != GameState.turn: return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("arrival") == id and chain.get("turn") == GameState.turn


static func _current(id: String) -> bool:
	var pending: Array = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{}).get("pending_event_ids",[])
	return owns(id) and not pending.is_empty() and pending.front() == id


static func _stamp(id: String, path: String) -> Dictionary:
	var m := {"path":path,"home":ImageRegistry._housing_background_id(GameState.housing),
		"job":str(GameState.current_job.get("id",""))}
	match id:
		P.DAEUN:
			m.gangnam = GameState.housing == "gangnam"
		P.PROPOSAL:
			# The order in which they arrived cannot change on moving day.
			m.gangnam = FILM.choice_receipt(P.DAEUN).get("arrival",{}).get("gangnam",false)
			m.coin = AUTUMN.origin().fee == "agreed" and not GameState.flags.get("daeun_let_her_go",false)
		P.SEOUL:
			m.leveraged = COST.cost_scene() == COST.COST_LEVERAGED
		P.ALONE:
			var stall := FILM.choice_receipt(AUTUMN.SCENES.w87)
			m.friend = stall.get("autumn_answers","").ends_with("1") if stall.has("autumn_answers") else GameState.flags.get("daeun_uncertain",false)
	return m


static func valid_record(id: String, week: int, answer: int, m: Variant) -> bool:
	if WEEKS.get(id) != week or not m is Dictionary or not m.get("path") is String \
			or m.get("home") not in HISTORY.HOMES or not m.get("job") is String: return false
	var fields: Array = {P.DAEUN:["gangnam"],P.PROPOSAL:["gangnam","coin"],P.CALL:[],P.SEOUL:["leveraged"],P.ALONE:["friend"]}[id]
	if m.size() != fields.size()+3: return false
	for field in fields:
		if not m.get(field) is bool: return false
	return answer >= 0 and answer < P.page(id,m).get("endings",[]).size()


static func _choice(id: String, m: Dictionary, index: int) -> Dictionary:
	var choice: Dictionary = DataRegistry.find_event(id).choices[index].duplicate(true)
	choice.erase("result_paragraph_backgrounds")
	if id == P.DAEUN:
		# The plaza answer determines the memory. The honest answer at the
		# table still settles the relationship once, after both prompts.
		choice.erase("deferred_follow_up")
		choice.erase("deferred_delay")
		choice.flags.erase("daeun_gangnam_first")
		if m.path == "0": choice.flags.append("daeun_gangnam_first")
	if id == P.PROPOSAL and index == 0:
		choice.result_cg_reveal_paragraph = 2
	if id == P.SEOUL and index == 2:
		choice.flags.append("jiyeon_respectfully_distanced")
	return choice


static func _menu(id: String, m: Dictionary, lang: String, answer: int = -1) -> Dictionary:
	var view := P.page(id,m)
	if view.is_empty(): return {}
	var body := STAGE.passage(view.rows,lang,m)
	var event := {"id":id,"title":P.line(52 if m.path != "" else view.rows.front(),lang),
		"description":body.text,"family_pages":body.pages,"arrival":m.duplicate(),"choices":[],
		"background":STAGE.cut(body.pages.front(),m.home,m.job).background}
	for i in view.options.size():
		var n: int = view.options[i]
		var option := {"choice_kind":"expression","scene_prompt":true} if view.endings.is_empty() else _choice(id,m,i)
		option.text = P.line(n,lang) if n >= 0 else DataRegistry.find_event(preload("res://systems/ShovelScene.gd").REPORT).choices[0].text
		if not view.endings.is_empty():
			var result := STAGE.passage(view.endings[i],lang,m)
			option.result_text = result.text
			if i == answer:
				event.family_result_pages = result.pages
				event.arrival_choice = i
		event.choices.append(option)
	return event


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not owns(id) or not FLOW.is_full_run() or context.get("event_id",id) != id: return {}
	var saved: Variant = context.get("arrival",{})
	if not saved is Dictionary or not saved.get("path","") is String: return {}
	if result:
		var receipt := FILM.choice_receipt(id)
		var answer: Variant = receipt.get("choice_index")
		if not HISTORY._index(answer,3) or receipt.get("turn") != GameState.turn or receipt.get("arrival") != saved \
				or context.get("pending_result_choice_index") != answer or not valid_record(id,GameState.turn,int(answer),saved):
			return {}
		return _menu(id,saved,lang,int(answer))
	if not _current(id): return {}
	var stamp := _stamp(id,saved.get("path",""))
	if context.has("arrival") and stamp != saved: return {}
	return _menu(id,stamp,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if live.is_empty() or live.choices != event.choices or index < 0 or index >= live.choices.size(): return {}
	if live.choices[index].has("scene_prompt"):
		live.arrival.path = str(index)
		return _menu(live.id,live.arrival,lang)
	return _menu(live.id,live.arrival,lang,index)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id","")
	if not _current(id) or not FILM.choice_receipt(id).is_empty(): return false
	var index: int = event.choices.find(choice)
	if event.get("arrival_choice") != index or not valid_record(id,GameState.turn,index,event.get("arrival")): return false
	var stamp := _stamp(id,event.arrival.path)
	return stamp == event.arrival and _menu(id,stamp,lang,index).choices == event.choices
