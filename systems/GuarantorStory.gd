extends RefCounted
## A new save opts in before its first week. A save opened halfway through
## one of the previous chains must still settle that chain and its callbacks.
const PRICE := preload("res://systems/PriceScene.gd")
const S := preload("res://systems/ShovelScene.gd")
const I := preload("res://systems/ImgaScene.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const DOOR := preload("res://systems/FamilyDoor.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const STAGE := preload("res://systems/GuarantorStage.gd")
const OPT_IN := "guarantor_story_v1"
const EARLY := ["arc_father_06_seen","father_confession_heard","arc_sangchul_deduction_seen",
	"arc_sangchul_known_offer_seen","arc_sangchul_known_reflex_seen","arc_y3_sangchul_deeper_room_seen"]
const OLD := ["arc_sangchul_deduction","arc_sangchul_known_offer","arc_sangchul_known_reflex",
	"arc_y3_sangchul_deeper_room","arc_father_06_confession","arc_jaehyuk_sangchul_echo",
	"arc_after_scam","arc_jaehyuk_04a_ghost","arc_jaehyuk_aftermath","arc_jaehyuk_mirror",
	"arc_jaehyuk_04c_stand_up","arc_sangchul_card_at_confrontation",
	"arc_sangchul_confrontation","arc_sangchul_reckoning","callback_father_confession_echo"]


static func enabled(flags: Dictionary) -> bool:
	if not is_same(flags.get(OPT_IN),true):
		return false
	# After our own phone call the same clues are available to later years.
	return is_same(flags.get("imga_heard"),true) or not VISITS.any_flag(EARLY,flags)


static func retired(id: String, flags: Dictionary) -> bool:
	return id in OLD and enabled(flags)


static func owns(id: String) -> bool:
	if PRICE.owns(id):
		return enabled(GameState.flags) and GameState.flags.get(PRICE.Y.PRICE_READY,false) and DOOR.father_here()
	return id in I.ORDER or id in [S.APPROACH,S.REPORT] or (id in S.ORDER and enabled(GameState.flags))


static func prepend(roots: Array) -> bool:
	var week: int = GameState.turn
	var flags := GameState.flags
	if week < 114 or week > 132 or not enabled(flags) or not FLOW.is_full_run():
		return false
	var shovel := SCHEDULE.pick("shovel",week,flags)
	var imga := SCHEDULE.pick("imga",week,flags)
	var ordered := []
	if shovel == S.APPROACH and not FILM.choice_receipt(S.DEADLINE.WARNING).has("deadline"):
		shovel = ""
	if not shovel.is_empty() and (shovel != S.LETTER or DOOR.father_here()):
		ordered.append(shovel)
	if imga == I.CALL and DOOR.father_here():
		ordered.append(imga)
		var dawn := SCHEDULE.pick("imga_dawn",week,flags)
		if dawn == I.SEVEN and (FILM.read("arc_sangchul_01_answer") or FILM.read("arc_sangchul_ng_meet") \
				or flags.get("arc_sangchul_met_seen",false) or flags.get("sangchul_met",false)):
			ordered.append(dawn)
	elif imga in [I.CHAIR,I.CAFE] and GameState.cast.get("sangchul",{}).get("stage","") not in ["cut_off","exposed"]:
		ordered.append(imga)
	# On a quiet week the first due scene is itself the root. Put each
	# unread scene in its original position before any unrelated event.
	var before := roots.duplicate()
	ordered.reverse()
	for id in ordered:
		if FILM.choice_receipt(id).is_empty():
			roots.erase(id)
			roots.push_front(id)
	return roots != before


static func _current(id: String) -> bool:
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	var pending: Array = chain.get("pending_event_ids",[])
	return enabled(GameState.flags) and chain.get("turn") == GameState.turn and not pending.is_empty() and pending.front() == id


static func _stamp(id: String, path: String) -> Dictionary:
	var m := PRICE.memory() if PRICE.owns(id) else (I.memory() if id in I.ORDER else S.memory())
	m.path = path
	m.home = ImageRegistry._housing_background_id(GameState.housing)
	if id in S.ORDER:
		m.evidence = GameState.flags.get("shovel_roster",false)
		m.posted = GameState.flags.get("joined_victims",false)
		m.counter = int(FILM.choice_receipt(S.COUNTER).get("choice_index",-1))
	return m


static func _page(id: String, m: Dictionary) -> Dictionary:
	if PRICE.owns(id): return PRICE.page(id,m)
	var path: String = m.path
	match id:
		S.APPROACH: return S.search(m,path)
		S.COUNTER: return S.encounter(m,m.evidence,path)
		S.PHOTO,S.REPORT:
			if path != "" or (id == S.PHOTO) != m.train: return {}
			var news := S.arrest(m.train,m.posted)
			if not m.train:
				news.rows.pop_back()
				news.options = [-1]
				news.endings = [[176]]
			return news
		S.LETTER: return S.guarantee(m.counter,path,false)
		I.CALL: return I.phone(m) if path == "" else {}
		I.SEVEN: return I.seven(m) if path == "" else {}
		I.CHAIR: return I.chair(m) if path == "" else {}
		I.CAFE:
			var last := path.substr(1) if m.card and not path.is_empty() else path
			var view := I.cafe(m,path)
			if view.is_empty(): return {}
			if last in ["1","2"]:
				view.terminal = 4 if last == "1" else 5
			return view
	return {}


# The fourth answer keeps index 3 when the evidence choice is unavailable.
# Walking away or letting the matter drop can settle before the final prompt.
static func _target(id: String, view: Dictionary, index: int) -> int:
	if not view.has("options") or index < 0 or index >= view.options.size(): return -1
	if view.has("terminal") and index == 0: return view.terminal
	if view.endings.is_empty(): return -1
	if id == S.APPROACH and view.options[index] == 48: return 3
	return index


static func _shown(id: String, view: Dictionary, answer: int) -> int:
	for i in view.get("options",[]).size():
		if _target(id,view,i) == answer: return i
	return -1


# JSON stores each number as a float. Only normalize bounded integer
# fields. Do not turn corrupt answers or booleans into valid paths.
static func _normalized(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	var stamp: Dictionary = raw.duplicate()
	for key in ["december","roster","answered","counter","cafe"]:
		if not stamp.has(key): continue
		var value: Variant = stamp[key]
		if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value) or value < -1 or value > 25 or int(value) != value:
			return {}
		stamp[key] = int(value)
	return stamp


static func valid_record(id: String, week: int, answer: int, m: Variant) -> bool:
	m = _normalized(m)
	if not m.get("path") is String or m.get("home") not in I.DOOR.HOMES:
		return false
	if PRICE.owns(id):
		return answer >= 0 and PRICE.valid(id,week,m) and _shown(id,_page(id,m),answer) >= 0
	var weeks := {S.APPROACH:114,S.COUNTER:114,S.PHOTO:116,S.REPORT:116,S.LETTER:120,
		I.CALL:120,I.SEVEN:120,I.CHAIR:124,I.CAFE:132}
	if weeks.get(id) != week or m.path.length() > 3 or answer < 0: return false
	var keys := ["ward","stain","card","favor","waived","casino","shoes","envelope","coffee","requested"]
	if id in I.ORDER:
		if m.get("december") not in [23,24,25] or m.size() != keys.size()+3: return false
	else:
		keys = ["asked","train","friend","sent","map","shoes","casino","evidence","posted"]
		if m.get("counter") not in [-1,0,1,2] or m.get("roster") not in [0,1,2] \
				or m.get("answered") not in [-1,0,1] or m.size() != keys.size()+5: return false
	for key in keys:
		if not m.get(key) is bool: return false
	return _shown(id,_page(id,m),answer) >= 0


static func _choice(id: String, m: Dictionary, answer: int) -> Dictionary:
	var ch: Dictionary = DataRegistry.find_event(id).choices[answer].duplicate(true)
	for field in ["result_background","result_cg","foreshadow"]:
		ch.erase(field)
	if id in [I.CALL,I.CAFE]:
		ch.flags.append(PRICE.Y.PRICE_READY)
	if PRICE.owns(id): PRICE.settle(id,ch)
	if id == S.APPROACH and answer in [1,3]:
		if m.sent: ch.flags.append("jaehyuk_scammed")
	if id == S.COUNTER:
		ch.erase("deferred_follow_up")
		ch.erase("deferred_delay")
		if answer in [1,2]:
			ch.deferred_follow_up = "callback_jaehyuk_exploited_retaliate" if answer == 1 else "callback_jaehyuk_partnered_reckoning"
			ch.deferred_delay = 12 if answer == 1 else 14
	if id == S.LETTER:
		ch.flags.erase("jaehyuk_exploited")
	if id == I.CAFE and m.card:
		ch.flags.append("confronted_with_card" if m.path.begins_with("0") else "discarded_card_before_confrontation")
	return ch


static func _menu(id: String, m: Dictionary, lang: String, answer := -1) -> Dictionary:
	var view := _page(id,m)
	if view.is_empty(): return {}
	var imga := id in I.ORDER
	var price := PRICE.owns(id)
	var body := PRICE.STAGE.passage(view.rows,lang,m) if price else STAGE.passage(view.rows,lang,imga)
	var event := {"id":id,"title":DataRegistry.find_event(id).title,"description":body.text,
		"family_pages":body.pages,"guarantor":m.duplicate(),"choices":[],
		"background":STAGE.cut(body.pages.front(),m.home).background}
	if price:
		event.title = PRICE.STAGE.line(63 if id == PRICE.BATH else view.rows.front(),lang)
	for i in view.options.size():
		var n: int = view.options[i]
		var target := _target(id,view,i)
		var option := {"choice_kind":"expression","scene_prompt":true} if target < 0 else _choice(id,m,target)
		if price:
			option.text = PRICE.STAGE.line(n,lang) if n >= 0 else DataRegistry.find_event(S.REPORT).choices[0].text
		elif n >= 0:
			option.text = I.line(n,lang) if imga else S.line(n,lang)
		if target >= 0:
			var result_rows: Array = I.leave(m,target == 4) if id == I.CAFE and view.has("terminal") else view.endings[i]
			var end := PRICE.STAGE.passage(result_rows,lang,m) if price else STAGE.passage(result_rows,lang,imga)
			option.result_text = end.text
			if target == answer:
				event.family_result_pages = end.pages
				event.guarantor_choice = target
		event.choices.append(option)
	if answer >= 0:
		var shown := _shown(id,view,answer)
		if shown < 0: return {}
		var selected: Dictionary = event.choices[shown]
		event.choices = DataRegistry.find_event(id).choices.duplicate(true)
		event.choices[answer] = selected
	return event


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not owns(id) or not FLOW.is_full_run() or context.get("event_id",id) != id: return {}
	var saved := _normalized(context.get("guarantor",{}))
	if result:
		var receipt := FILM.choice_receipt(id)
		var answer: Variant = receipt.get("choice_index")
		if not I.DOOR._index(answer,6) or receipt.get("turn") != GameState.turn or _normalized(receipt.get("guarantor")) != saved \
				or context.get("pending_result_choice_index") != answer or not valid_record(id,GameState.turn,int(answer),saved):
			return {}
		return _menu(id,saved,lang,int(answer))
	if not _current(id) or not saved.get("path","") is String: return {}
	if id == S.COUNTER and GameState.flags.get("shovel_hill",false) == GameState.flags.get("shovel_roster",false):
		return {}
	var stamp := _stamp(id,saved.get("path",""))
	if context.has("guarantor") and stamp != saved: return {}
	return _menu(id,stamp,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if live.is_empty() or live.choices != event.choices or index < 0 or index >= live.choices.size(): return {}
	var m: Dictionary = live.guarantor
	var answer := _target(live.id,_page(live.id,m),index)
	if answer < 0: m.path += str(index)
	return _menu(live.id,m,lang,answer)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id","")
	if not owns(id) or not _current(id) or not FILM.choice_receipt(id).is_empty(): return false
	var index: int = event.choices.find(choice)
	if event.get("guarantor_choice") != index or not valid_record(id,GameState.turn,index,event.get("guarantor")):
		return false
	var stamp := _stamp(id,event.guarantor.path)
	return stamp == event.guarantor and _menu(id,stamp,lang,index).choices == event.choices
