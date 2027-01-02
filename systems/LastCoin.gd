extends RefCounted
## The drawer and the magnet share an evening, not a decision. Freeze each
## prompt on entry and settle only after the last reply on that date.
const OWNER := preload("res://systems/HouseOwner.gd")
const EIGHT := preload("res://systems/EightHomes.gd")
const REFERRAL := preload("res://systems/HouseReferral.gd")
const SOUP := preload("res://systems/LateBirthday.gd")
const GUEST := preload("res://systems/FirstGuest.gd")
const P := preload("res://systems/LastCoinPages.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const ARRIVAL := preload("res://systems/FirstArrival.gd")
const FACT := preload("res://systems/ThreePathsFacts.gd")
const THREE := preload("res://systems/ThreePaths.gd")
const SHOVEL := preload("res://systems/ShovelScene.gd")
const CHANGWON := preload("res://systems/Changwon.gd")
const WEEK := {P.MAGNET:197,P.PREP:199,P.DAY:203}
const RELEASED := "daeun_name_released"
const CROSSED := "daeun_third_promise_crossed"
const RETURNED := "daeun_passbook_returned"
const BITS := {P.MAGNET:["drawer","gangnam","signed","held"],P.PREP:[],
	P.DAY:["alive","shoes","train","friend","minseo","jaehyuk","hajin","crossed","full"]}


static func reserved() -> bool:
	if not FLOW.is_full_run() or not VISITS.daeun_live() or GameState.flags.get("arc_daeun_wedding_day_seen",false): return false
	var answer := FILM.choice_receipt(ARRIVAL.P.PROPOSAL)
	return answer.has("arrival") and answer.get("turn") == 150 and answer.get("choice_index") in [0,1]


static func due() -> String:
	var owner := OWNER.due()
	if owner != "": return owner
	var homes := EIGHT.due()
	if homes != "": return homes
	if REFERRAL.due(): return REFERRAL.ID
	if SOUP.due(): return SOUP.ID
	var guest := GUEST.due()
	if guest != "": return guest
	if GameState.turn not in WEEK.values() or not reserved(): return ""
	var id := SCHEDULE.pick("last_coin",GameState.turn,GameState.flags)
	if id == "" or not FILM.choice_receipt(id).is_empty(): return ""
	var f := GameState.flags
	if id == P.MAGNET:
		var m := _stamp(id)
		return id if m.drawer or m.held or m.signed else ""
	if not f.get("daeun_married",false): return ""
	return id if (id == P.DAY) == bool(f.get("arc_daeun_wedding_seen",false)) else ""


static func owns(id: String) -> bool:
	if id not in WEEK and id not in GUEST.WEEK and id not in OWNER.WEEK and id not in EIGHT.WEEK and id not in [SOUP.ID,REFERRAL.ID]: return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("turn") == GameState.turn and chain.get("last_coin") == id


static func _coin() -> int:
	var reply := FILM.choice_receipt(ARRIVAL.P.PROPOSAL)
	if not reply.get("arrival",{}).get("coin",false) or ARRIVAL.AUTUMN.origin().fee != "agreed": return 0
	var bus := FACT._answer("ep4_bus")
	return bus+1 if bus in [0,1,2] else 0


static func _stamp(id: String) -> Dictionary:
	if id in OWNER.WEEK: return OWNER.stamp(id)
	if id in EIGHT.WEEK: return EIGHT.stamp(id)
	if id == REFERRAL.ID: return REFERRAL.stamp()
	if id == SOUP.ID: return SOUP.stamp()
	if id in GUEST.WEEK: return GUEST.stamp(id)
	var f := GameState.flags
	var m := {"id":id,"home":ImageRegistry._housing_background_id(GameState.housing),"path":"","reply":""}
	match id:
		P.MAGNET:
			m.drawer = not f.get("daeun_married",false) and FACT._answer(ARRIVAL.P.PROPOSAL) == 1
			m.gangnam = GameState.housing == "gangnam"
			m.coin = _coin()
			m.signed = f.get(THREE.DAEUN_SIGNED,false) and not f.get(RELEASED,false)
			m.held = FACT.stamp("sat").held and not f.get(RETURNED,false)
			m.shortfall = THREE.NAME_RELEASE_COST - clampi(floori(GameState.money),0,THREE.NAME_RELEASE_COST) if m.signed else 0
		P.PREP:
			m.tier = 2 if GameState.money >= 31000000 else (1 if GameState.money >= 8000000 else 0)
		P.DAY:
			m.coin = _coin()
			m.crossed = f.get(CROSSED,false)
			m.full = f.get("daeun_wedding_full",false)
			m.alive = CHANGWON.HOME.father_here()
			m.shoes = SHOVEL.memory().shoes
			m.train = FACT._answer(CHANGWON.TRAIN) == 0 and FACT._week(CHANGWON.TRAIN) == 174
			m.friend = f.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false)
			m.minseo = f.get("minseo_real_talk",false)
			m.hajin = FILM.choice_receipt("arc_y5_first_table").has("first_day")
			m.jaehyuk = FILM.choice_receipt(SHOVEL.COUNTER).has("guarantor") and FACT._answer(SHOVEL.COUNTER) == 0
	return m


static func _valid(m: Dictionary) -> bool:
	var id: String = str(m.get("id",""))
	if id in OWNER.WEEK: return OWNER.valid(m)
	if id in EIGHT.WEEK: return EIGHT.valid(m)
	if id == REFERRAL.ID: return REFERRAL.valid(m)
	if id == SOUP.ID: return SOUP.valid(m)
	if id in GUEST.WEEK: return GUEST.valid(m)
	if id not in WEEK or m.get("home") not in CHANGWON.HOME.H.HOMES: return false
	for k in BITS[id]:
		if not m.get(k) is bool: return false
	if m.size() != BITS[id].size() + (6 if id == P.MAGNET else 5): return false
	if not m.get("path") is String or m.path.length() > 2 or m.get("reply") not in ["","0","1","2"]: return false
	if id == P.MAGNET:
		if not (m.drawer or m.signed or m.held) or not FACT.HISTORY._index(m.get("shortfall"),THREE.NAME_RELEASE_COST+1): return false
		if not m.signed and m.shortfall != 0: return false
	if id == P.PREP:
		if not FACT.HISTORY._index(m.get("tier"),3): return false
	elif not FACT.HISTORY._index(m.get("coin"),4): return false
	var page := P.page(m)
	if page.is_empty(): return false
	if m.reply == "": return true
	var i := int(m.reply)
	return i < page.options.size() and not P.intermediate(m,page.options[i]) and available(m,i)


static func available(m: Dictionary, index: int) -> bool:
	return m.id != P.PREP or index == 2 or index < m.tier


static func _index(m: Dictionary) -> int:
	if m.id in OWNER.WEEK: return OWNER.index(m)
	if m.id in GUEST.WEEK or m.id == SOUP.ID: return int(m.reply)
	if m.id == P.DAY: return 0
	return int(m.path[0] if m.path != "" else m.reply)


static func valid_record(id: String, week: int, index: int, m: Variant) -> bool:
	var expected: Variant = WEEK.get(id,GUEST.WEEK.get(id))
	if id == SOUP.ID: expected = SOUP.WEEK
	if id in OWNER.WEEK: expected = OWNER.WEEK[id]
	if id in EIGHT.WEEK: expected = EIGHT.WEEK[id]
	if id == REFERRAL.ID: expected = REFERRAL.WEEK
	return expected == week and m is Dictionary and m.get("id") == id and _valid(m) and m.reply != "" and _index(m) == index


static func catalog(event: Dictionary) -> Array:
	# The older ceremony followed up with an aisle event. New ceremonies
	# play that walk between prompts and must not enqueue it a second time.
	if event.id == P.DAY: return [{"choice_kind":"decision"}]
	return event.choices.duplicate(true)


static func _settle(m: Dictionary, option: Dictionary) -> void:
	if m.id == P.DAY:
		option.flags = ["arc_daeun_families_seen","arc_daeun_wedding_day_seen","arc_daeun_wedding_night_seen"]
		option.flags.append("daeun_coin_renewed" if m.coin else "daeun_pinky_ring")
		return
	if m.id != P.MAGNET: return
	var answers: String = m.path + m.reply
	option.flags = []
	if m.drawer and answers[0] == "0": option.flags.append("daeun_married")
	if not (m.signed or m.held): return
	if answers[1 if m.drawer else 0] == "1":
		option.flags.append(CROSSED)
		return
	if m.held: option.flags.append(RETURNED)
	if m.signed:
		option.flags.append(RELEASED)
		option.effects = {"unflag":"used_daeun_as_means","money":int(m.shortfall)-THREE.NAME_RELEASE_COST}


static func book_for(id: String) -> GDScript:
	if id in OWNER.WEEK: return OWNER
	if id in EIGHT.WEEK: return EIGHT
	if id == REFERRAL.ID: return REFERRAL
	if id == SOUP.ID: return SOUP
	return GUEST if id in GUEST.WEEK else P


static func _menu(m: Dictionary, lang: String) -> Dictionary:
	if not _valid(m): return {}
	var guest: bool = m.id in GUEST.WEEK
	var book := book_for(m.id)
	var view: Dictionary = book.page(m)
	var body: Dictionary = book.passage(view.body,lang)
	var title: int = view.body[0] if view.body[0] in [0,22,52,70] else 139
	if guest:
		title = 0 if m.id == GUEST.HOUSE else (66 if view.body[0] in [76,78] else view.body[0])
	if m.id == SOUP.ID: title = 0 if m.path == "" else 52
	if m.id in OWNER.WEEK: title = view.body[0]
	if m.id in EIGHT.WEEK: title = view.body[0]
	if m.id == REFERRAL.ID: title = 0 if m.path == "" else 39
	var event := {"id":m.id,"title":book.line(title,lang),
		"description":body.text,"family_pages":body.pages,"last_coin":m.duplicate(),
		"choices":[],"background":book.cut(body.pages.front(),m).background}
	var base := catalog(DataRegistry.find_event(m.id))
	for i in view.options.size():
		var n: int = view.options[i]
		var prompt: bool = book.intermediate(m,n)
		var option: Dictionary = {"choice_kind":"decision"}
		if not prompt and (m.id == P.PREP or guest):
			option = base[i].duplicate(true)
			option.erase("result_portrait")
			if guest: GUEST.settle(m,i,option)
		option.text = book.line(n,lang)
		if prompt:
			option.choice_kind = "expression"
			option.scene_prompt = true
		else:
			var result: Dictionary = book.passage(view.results[i],lang)
			if m.id == SOUP.ID: SOUP.settle(m,option)
			if m.id == REFERRAL.ID: REFERRAL.settle(m,i,option)
			if m.id in OWNER.WEEK: OWNER.settle(m,i,option)
			if m.id in EIGHT.WEEK: EIGHT.settle(m,i,option)
			option.result_text = result.text
			if m.reply == str(i):
				if not guest: _settle(m,option)
				event.last_coin_choice = _index(m)
				event.family_result_pages = result.pages
				base[event.last_coin_choice] = option
				event.choices = base
				return event
		event.choices.append(option)
	return event


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not owns(id) or not FLOW.is_full_run() or context.get("event_id",id) != id: return {}
	var saved: Variant = context.get("last_coin",{})
	if not saved is Dictionary: return {}
	# JSON loads numbers as floats. Keep exact integral fields canonical
	# before comparing receipts and recomputing rows.
	saved = saved.duplicate()
	for k in ["coin","shortfall","tier"]:
		if saved.has(k):
			if not FACT.HISTORY._index(saved[k],THREE.NAME_RELEASE_COST+1): return {}
			saved[k] = int(saved[k])
	if result:
		var row := FILM.choice_receipt(id)
		var receipt: Dictionary = row.get("last_coin",{}).duplicate()
		for k in ["coin","shortfall","tier"]:
			if receipt.has(k) and FACT.HISTORY._index(receipt[k],THREE.NAME_RELEASE_COST+1):
				receipt[k] = int(receipt[k])
		if row.get("turn") != GameState.turn or receipt != saved \
				or row.get("choice_index") != context.get("pending_result_choice_index") \
				or not valid_record(id,GameState.turn,int(row.get("choice_index",-1)),saved): return {}
		return _menu(saved,lang)
	var pending: Array = FLOW.snapshot().chain.pending_event_ids
	if pending.is_empty() or pending.front() != id: return {}
	var m := _stamp(id)
	m.path = saved.get("path","")
	if context.has("last_coin") and saved != m: return {}
	return _menu(m,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if not live or live.choices != event.choices or index < 0 or index >= live.choices.size(): return {}
	var m: Dictionary = live.last_coin
	if not available(m,index): return {}
	if live.choices[index].has("scene_prompt"): m.path += str(index)
	else: m.reply = str(index)
	return _menu(m,lang)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id","")
	if not owns(id) or not FILM.choice_receipt(id).is_empty(): return false
	var pending: Array = FLOW.snapshot().chain.pending_event_ids
	if pending.is_empty() or pending.front() != id: return false
	var index: int = event.choices.find(choice)
	if event.get("last_coin_choice") != index or not valid_record(id,GameState.turn,index,event.get("last_coin")): return false
	var stamp := _stamp(id)
	stamp.path = event.last_coin.path
	stamp.reply = event.last_coin.reply
	return stamp == event.last_coin and _menu(stamp,lang).choices == event.choices
