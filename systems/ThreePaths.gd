extends RefCounted
## One train on Saturday, one missed appointment on Monday. Only the actual
## visit or repair earns the complete contract in September.
const P := preload("res://systems/ThreePathsPages.gd")
const STAGE := preload("res://systems/ThreePathsStage.gd")
const FACT := preload("res://systems/ThreePathsFacts.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const HISTORY := preload("res://systems/FamilyDoorHistory.gd")
const DOOR := preload("res://systems/FamilyDoor.gd")
const PAPER := preload("res://systems/YearFourChoices.gd")
const SAT := "arc_y4_three_promises"
const MON := "arc_36_unexpected_hand"
const DESK := "arc_y4_borrowed_name"
const DAY_IDS := {
	153:[SAT,SAT+"_deal_only"],
	157:[MON,MON+"_father_deal",MON+"_person_deal"],
	177:[DESK,PAPER.SEOUL,PAPER.SEOUL_GAP,PAPER.CONTRACT,PAPER.DOCUMENT_GAP],
}
const FLOOR_FEE := 1_800_000
const NAME_ADVANCE := 30_000_000
const NAME_RELEASE_COST := 36_000_000
const DAEUN_SIGNED := "three_paths_daeun_signed"
const JIYEON_ASKED := "three_paths_jiyeon_asked"
const JIYEON_LIED := "three_paths_jiyeon_lied"


static func _saturday() -> Dictionary:
	for id in DAY_IDS[153]:
		var r := FILM.choice_receipt(id)
		if r.has("three_paths"): return r.three_paths
	return {}


static func read_week(week: int) -> bool:
	for id in DAY_IDS[week]:
		if FILM.choice_receipt(id).has("three_paths"): return true
	return false


static func _stamp(part: String, path: String) -> Dictionary:
	var m := FACT.stamp(part)
	if part == "mon":
		var sat := _saturday()
		if sat.is_empty(): return {}
		m.partner = sat.partner
		m.held = sat.held
		m.broker = sat.broker
	m.path = path
	return m


static func _root(m: Dictionary) -> String:
	match m.get("part",""):
		"sat": return SAT if m.partner == "daeun" else SAT+"_deal_only"
		"mon": return MON + ["_person_deal","","_father_deal"][int(m.protected)]
		"desk":
			if m.partner == "jiyeon": return PAPER.SEOUL if m.original else PAPER.SEOUL_GAP
			if not m.original: return PAPER.DOCUMENT_GAP
			return DESK if m.partner == "daeun" else PAPER.CONTRACT
	return ""


static func due() -> String:
	var week: int = GameState.turn
	if not DAY_IDS.has(week) or not FLOW.is_full_run(): return ""
	if week != 177 and not DOOR.father_here(): return ""
	var m := _stamp({153:"sat",157:"mon",177:"desk"}[week],"")
	if m.is_empty() or (week == 157 and not HISTORY._index(m.protected,3)): return ""
	return SCHEDULE.pick("three_paths",week,GameState.flags,{"three_paths_id":_root(m)})


# MainGame may have queued a legacy version, in particular a summary for
# someone who missed Saturday but recovered the original on Monday.
static func replace_root(roots: Array, id: String) -> bool:
	if id == "": return false
	var old := roots.duplicate()
	for other in DAY_IDS[GameState.turn]:
		roots.erase(other)
	roots.push_front(id)
	return roots != old


static func owns(id: String) -> bool:
	if id not in DAY_IDS.get(GameState.turn,[]): return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("three_paths") == id and chain.get("turn") == GameState.turn


static func _current(id: String) -> bool:
	var pending: Array = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{}).get("pending_event_ids",[])
	return owns(id) and not pending.is_empty() and pending.front() == id


# Keep the old choice identities in the diary, irrespective of visible order.
# The last two decisions are new. Neither is a request for a smaller loan.
static func _target(m: Dictionary, row: int) -> int:
	match row:
		18,93: return 0
		19: return 2
		20,21,22: return 1
		95: return 1
		97,99,101: return 0 if m.protected == 0 else 1
		138,176,249: return 1
		145,180,258: return 0
		157,181: return 0 if m.original else 1
		166,183,251: return 2
		173,174,225: return 3
		228: return 4
	return -1


# JSON saves round-trip numbers through floats. Compare integral row numbers
# without accepting fractional or out-of-range prompt data.
static func _normalized(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	var copy: Dictionary = raw.duplicate()
	for key in ["reason","protected","bike"]:
		if copy.has(key):
			if not HISTORY._index(copy[key],232): return {}
			copy[key] = int(copy[key])
	return copy


static func valid_record(id: String, week: int, answer: int, m: Variant) -> bool:
	if id not in DAY_IDS.get(week,[]) or not m is Dictionary: return false
	if m.get("part") != {153:"sat",157:"mon",177:"desk"}[week] or m.get("partner") not in ["","daeun","jiyeon"] \
			or m.get("home") not in HISTORY.HOMES or not m.get("job") is String: return false
	if m.get("path") != "" and (m.get("path") != "ask" or m.part != "desk" or m.partner != "jiyeon"): return false
	var fields: Array
	match m.part:
		"sat":
			fields = ["knows_jo","friend","news","held"]
			if not HISTORY._index(m.get("reason"),51) or m.reason < 47: return false
		"mon":
			fields = ["held"]
			if not HISTORY._index(m.get("protected"),3): return false
		"desk":
			fields = ["original","engaged","knows_sangchul","learned","room","told","slippers","friend"]
			if not HISTORY._index(m.get("bike"),232) or int(m.bike) not in [0,230,231]: return false
	if m.get("broker") not in ["jo","leveraged","buried"]: return false
	if m.size() != fields.size() + 7: return false
	for key in fields:
		if not m.get(key) is bool: return false
	if id != _root(m): return false
	for n in P.page(m).options:
		if answer >= 0 and _target(m,n) == answer: return true
	return false


# Called for receipts, too. Do not enlarge legacy choices for unmarked saves.
static func catalog(event: Dictionary) -> Array:
	var choices: Array = event.choices.duplicate(true)
	if event.id not in DAY_IDS[177]: return choices
	if event.id in [PAPER.SEOUL,PAPER.SEOUL_GAP]:
		choices.resize(3)
		for flag in ["three_paths_jiyeon_admitted",JIYEON_LIED]:
			choices.append({"choice_kind":"decision","flags":["arc_y4_borrowed_name_seen",JIYEON_ASKED,flag]})
	elif event.id in [DESK,PAPER.DOCUMENT_GAP]:
		var sign: Dictionary = DataRegistry.find_event("arc_daeun_the_test").choices[1].duplicate(true)
		sign.flags.append_array(["arc_y4_borrowed_name_seen",DAEUN_SIGNED])
		sign.effects.money = NAME_ADVANCE
		choices.append(sign)
	return choices


static func _choice(catalogue: Array, row: int, index: int) -> Dictionary:
	if index < 0: return {"choice_kind":"expression","scene_prompt":true}
	var choice: Dictionary = catalogue[index].duplicate(true)
	if row in [18,19,20,21,22]:
		choice.flags.append("arc_36_father_visit_seen")
		if row in [18,19]:
			var visit: Dictionary = DataRegistry.find_event("arc_36_father_comes_to_seoul").choices[row-18]
			choice.flags.append("made_time_for_father" if row == 18 else "delayed_father_visit")
			choice.effects = visit.effects.duplicate()
			if row == 19: choice.effects.money = FLOOR_FEE
	# Solo applications get a filing number even with only the summary.
	# Reusing the old incomplete form would record a couple's reduction.
	if row == 249:
		choice.flags = ["arc_y4_borrowed_name_seen","arc_y4_borrowed_name_own_name_counteroffer"]
	elif row in [157,181]:
		choice.flags = ["arc_y4_borrowed_name_seen","arc_y4_borrowed_name_reduced_to_self"]
	choice.erase("result_paragraph_backgrounds")
	return choice


static func _menu(id: String, m: Dictionary, lang: String, answer := -1) -> Dictionary:
	var view := P.page(m)
	if view.is_empty(): return {}
	var body := STAGE.passage(view.rows,lang,m)
	var event := {"id":id,"title":P.line(view.rows.front(),lang),"description":body.text,
		"family_pages":body.pages,"three_paths":m.duplicate(),"choices":[],
		"background":STAGE.cut(body.pages.front(),m.home,m.get("broker","jo")).background}
	var choices := catalog(DataRegistry.find_event(id))
	for i in view.options.size():
		var n: int = view.options[i]
		var target := _target(m,n)
		if answer >= 0 and target != answer: continue
		var option := _choice(choices,n,target)
		option.text = P.line(n,lang)
		if target >= 0:
			var result := STAGE.passage(view.endings[i],lang,m)
			option.result_text = result.text
			if target == answer:
				event.family_result_pages = result.pages
				event.three_paths_choice = target
				choices[target] = option
				event.choices = choices
				return event
		event.choices.append(option)
	return event if answer < 0 else {}


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not owns(id) or not FLOW.is_full_run() or context.get("event_id",id) != id: return {}
	var saved := _normalized(context.get("three_paths",{}))
	if not saved.get("path","") is String: return {}
	if result:
		var receipt := FILM.choice_receipt(id)
		var answer: Variant = receipt.get("choice_index")
		if not HISTORY._index(answer,5) or receipt.get("turn") != GameState.turn or _normalized(receipt.get("three_paths")) != saved \
				or context.get("pending_result_choice_index") != answer or not valid_record(id,GameState.turn,int(answer),saved):
			return {}
		return _menu(id,saved,lang,int(answer))
	if not _current(id): return {}
	var stamp := _stamp({153:"sat",157:"mon",177:"desk"}[GameState.turn],saved.get("path",""))
	if stamp.is_empty() or (context.has("three_paths") and stamp != saved): return {}
	return _menu(id,stamp,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if live.is_empty() or live.choices != event.choices or index < 0 or index >= live.choices.size(): return {}
	var m: Dictionary = live.three_paths
	var target := _target(m,P.page(m).options[index])
	if target < 0: m.path = "ask"
	return _menu(live.id,m,lang,target)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id","")
	if not _current(id) or not FILM.choice_receipt(id).is_empty(): return false
	var index: int = event.choices.find(choice)
	if event.get("three_paths_choice") != index or not valid_record(id,GameState.turn,index,event.get("three_paths")): return false
	var stamp := _stamp(event.three_paths.part,event.three_paths.path)
	return stamp == event.three_paths and _menu(id,stamp,lang,index).choices == event.choices
