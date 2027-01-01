extends "res://tools/LastCoinCheck.gd"
const H := preload("res://systems/EightHomes.gd")
const PROMISE := preload("res://systems/FifthPromises.gd")


func _history(lang: String, week: int, n: int, prior: Array) -> void:
	_at(week,lang)
	_prior(H.FACT.COST.CAFE,132,n%4,{"guarantor":{}})
	if n%4 != 3:
		_prior(H.TRIP.ARRIVAL,75,0,{"trip_replies":"00%d00" % (n%4)})
		GameState.flags.jeongseon_first_visit = true
	if n == 11: _prior("arc_y5_house_referral",209,2,{"last_coin":{"id":"arc_y5_house_referral","path":"","reply":"2","heard":true,"jo":false}})
	if n%2 == 0: _prior("arc_invest_guidance",12,0)
	if n in [0,1,6,7,9]:
		GameState.flags.father_passed = true
		_prior("arc_father_passing",188,1,{"changwon":{"met":n%2 == 0}})
	else:
		_prior(H.FACT.COST.TRUTH_FATHER,135,n%2)
	for r in prior:
		_prior(r.event_id,int(r.turn),int(r.choice_index),{"last_coin":r.last_coin})


func _checks() -> bool:
	if not _prepare(): return false
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		_at(212,lang)
		failure = "stranger"
		if H.due() != "": return false
		_prior(H.OLD,210,0)
		GameState.flags.sangchul_met = true
		if H.due() != "": return false
		for n in range(13):
			var prior := []
			var pick: int = [0,0,3,1,1,2,2,2,2,3,4,1,2][n]
			for id in [H.MARKET,H.PEN,H.DOOR]:
				_history(lang,H.WEEK[id],n,prior)
				var m := H.stamp(id)
				failure = str([n,m])
				if id == H.MARKET:
					if m.reported != (n%4 == 0) or m.names != (n%4 == 3) or m.used != (n%4 == 2): return false
				elif id == H.PEN:
					if m.box != (n%2 == 0) or m.loss != (n in [0,1,6,7,9]): return false
					if H.page(m).options.has(69) != m.used: return false
				elif m.waited != (n in [9,10]): return false
				if not _start(id):
					failure += str([lang,n])
					return false
				var i := pick if id == H.PEN else n%2
				if not _answer(id,[i],i): return false
				if GameState.money != (1050000 if id == H.MARKET and n%4 == 0 else 1000000): return false
				if H.due() != "": return false
				prior.append(H.FILM.choice_receipt(id).duplicate(true))
				if id != H.PEN: continue
				var answer: int = [0,0,4,1,1,3,3,3,3,2,2,1,3][n]
				if H.answer() != answer or H.memory(true) == "" or H.memory(false) == "": return false
				for j in H.MARKS.size():
					if GameState.flags.get(H.MARKS[j],false) != (j == answer): return false
				var paper := PROMISE._petition()
				if answer < 3:
					if paper != {"source":answer,"at":213,"night":213}: return false
				elif not paper.is_empty(): return false
		for n in 119:
			if not seen.has(n):
				failure = "unread line %d" % n
				return false
		seen.clear()
	return true


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("EIGHT_HOMES_OK ",settled)
	get_tree().quit(0)
