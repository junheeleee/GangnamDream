extends "res://tools/LastCoinCheck.gd"
const H := preload("res://systems/HouseOwner.gd")


func _history(lang: String, week: int, n: int, prior: Array) -> void:
	_at(week,lang)
	var f := GameState.flags
	if n%5==0: f.daeun_married = true
	if n%5==1: f.arc_jiyeon_wedding_gap_seen = true
	if n%5==2: f.jiyeon_romance_started = true
	if n%5==3: f.arc_intro_hyunsu_seen = true
	# The prepared reader starts with the clean W4/W8 pair. Keep both
	# application witnesses aligned when preparing the other police history.
	if n%3==0:
		var owner := F.snapshot()
		for w in [4,8]:
			var receipt: Dictionary = owner.read_receipts[str(w)][0]
			var logged: Dictionary = GameState.event_log[receipt.applied_sequence-1]
			var key := "choice_index" if w==4 else "event_id"
			for entry in [logged,receipt,receipt.applied_tuple]:
				entry[key] = 1 if w==4 else "arc_temptation_fallout"
		f.lent_account = true
		f.erase("kept_clean_hands")
		F._store(owner)
	elif n%3==1:
		H.FILM.LOCKER.receipt(H.FILM.LOCKER.OFFER).locker_step = "station"
		_prior(H.FILM.DECEMBER_CALLBACKS.refused,47,0,{"december_call":true})
	if n%2: _prior("arc_y5_first_table",194,0,{"first_day":{}})
	if n%3!=2: _prior("arc_y2_fee_price",58,n%3)
	if n%4==0:
		_prior("arc_y4_three_promises",153,2,{"three_paths":{}})
		_prior("arc_father_passing",188,1,{"changwon":{}})
		f.holdem_regulars = {"hands":4}
	if n%2:
		_prior(H.FACT.COST.CAFE,132,2,{"guarantor":{}})
		_prior(H.FACT.COST.TRUTH_FATHER,135,0,{"guarantor":{}})
	if n%3!=2: _prior(H.SHOVEL.COUNTER,114,0,{"guarantor":{"evidence":n%3==1}})
	for r in prior:
		_prior(r.event_id,int(r.turn),int(r.choice_index),{"last_coin":r.last_coin})


func _play(lang: String, n: int, route: String, end: int) -> bool:
	var intro := route=="paid"
	var warned := route=="warned"
	var may := {"id":H.MAY.ID,"path":"" if intro else str(n%2),"reply":"2" if intro else ("1" if warned else "0"),
		"heard":false,"jo":false}
	var prior := [{"event_id":H.MAY.ID,"turn":209,"choice_index":2 if intro else n%2,"last_coin":may}]
	var denied := intro and end==4
	for id in H.WEEK:
		_history(lang,H.WEEK[id],n,prior)
		var cash := 40000000 if n%2 or (id==H.BOOK and end==1 and not warned) else 1000000
		GameState.money = cash
		var skip: bool = (id==H.AUG and intro) or (id==H.CALL and not intro) or (id==H.VISIT and (warned or denied)) \
			or (id==H.BOOK and denied) or (id==H.DOOR and warned and end==1)
		failure = str([n,id,route,end," eligibility"])
		if skip:
			if H.due()!="": return false
			continue
		if not _start(id): return false
		var steps := [n%2]
		var expected := n%2
		var delta := 0
		var m := H.stamp(id)
		if id==H.CALL:
			expected = int(denied)
			steps = [expected]
			if not denied: delta = -mini(cash,6000000)
		if id==H.VISIT: steps = [expected,1-expected]
		if id==H.BOOK:
			expected = end
			if warned:
				steps = [end]
			elif end==1:
				steps = [1,n%2]
				delta = -30000000
			else:
				if H.page(m).options.has(285) != (cash>=30000000): return false
				steps = [end-1 if end>=2 and cash<30000000 else end]
				if end==3 and n%2: delta = 2000000
		if id==H.DOOR:
			var ending: String = ["police","buy","name","gone","gone"][end]
			if m.ending != ending: return false
			if ending=="police":
				expected = 0
				steps = [0]
				var total := 0 if n%3==2 else (1200000 if n%3==0 else 2200000)
				if n%4==0: total += 6800000
				if intro and n%2==0: total += 5000000
				delta = -mini(cash,total)
			if ending=="name" and expected==1: delta = -40000
		if not _answer(id,steps,expected):
			failure += str([n,route,end,m])
			return false
		if GameState.money != cash+delta or H.due()!="":
			failure += str([n,route,end,GameState.money,cash+delta])
			return false
		prior.append(H.FILM.choice_receipt(id).duplicate(true))
	return true


func _checks() -> bool:
	if not _prepare(): return false
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		for id in H.WEEK:
			_at(H.WEEK[id],lang)
			failure = "save before the May episode"
			if H.due()!="": return false
		for n in 10:
			if not _play(lang,n,"unpaid",2 if n==8 else n%4): return false
			if not _play(lang,n,"paid",(n+2)%5): return false
			if n<5 and not _play(lang,n,"warned",int(n==3)): return false
		var missing := []
		for n in range(54,407):
			if not seen.has(n): missing.append(n)
		if missing:
			failure = "unread " + str(missing)
			return false
		seen.clear()
	return true


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("HOUSE_OWNER_OK ",settled)
	get_tree().quit(0)
