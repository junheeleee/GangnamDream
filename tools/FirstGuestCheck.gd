extends "res://tools/LastCoinCheck.gd"
const J := preload("res://systems/FirstGuest.gd")


func _waiting(w: int, lang: String) -> void:
	_at(w,lang)
	GameState.money = 30000000
	GameState.flags.jiyeon_exam_accepted = true
	GameState.flags.arc_jiyeon_year4_call_seen = true
	_prior(J.V.SEOUL,150,0)
	if w > 197:
		_prior(J.HOUSE,197,0,{"last_coin":{}})
		GameState.flags.arc_jiyeon_year5_return_seen = true


func _checks() -> bool:
	if not _prepare(): return false
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		_waiting(197,lang)
		GameState.flags.jiyeon_exam_accepted = false
		if J.reserved() or A.due() != "": return false
		_waiting(199,lang)
		GameState.event_log.back().erase("last_coin")
		if A.due() != "": return false
		_waiting(199,lang)
		GameState.money = 0
		GameState.loans.bank = 200000000
		GameState.loans.second = 200000000
		if not _start(J.MEAL): return false
		var terms := A.resume(DataRegistry.find_event(J.MEAL),{},false,lang)
		if not GameState.choice_available(terms,terms.choices[1]): return false
		if not _answer(J.MEAL,[1],1) or GameState.money != -168000: return false
		for i in range(4):
			_waiting(197,lang)
			if i%2: _prior("arc_y2_autumn_hill",85,1,{"autumn_answers":"10"})
			GameState.flags.three_paths_jiyeon_asked = i > 1
			if not _start(J.HOUSE) or not _answer(J.HOUSE,[i%2,i/2],i/2,J.line(4+i%2,lang)): return false
			if not GameState.flags.get("arc_jiyeon_year5_return_seen",false): return false
		for i in range(6):
			_waiting(199,lang)
			var answer := i%2
			var path := [answer]
			var n := [56,50,46,72,73,73][i] as int
			GameState.flags.father_passed = i >= 3
			GameState.flags.arc_intro_hyunsu_seen = i == 3
			GameState.cast.hyunsu.met = i == 3
			GameState.flags.arc_jiyeon_father_records_seen = i in [1,2]
			GameState.flags.told_jiyeon_about_records = i == 2
			if i >= 3: path.push_front(i%2)
			if i == 2: _prior(J.SHOVEL.DEADLINE.SUPPER,104,0,{"deadline":{}})
			if i == 1: _prior(J.COST.RECKONING,130,2)
			if not _start(J.MEAL) or not _answer(J.MEAL,path,answer,J.line(n,lang)): return false
			if GameState.money != 30000000-(20000000 if answer == 0 else 168000): return false
			if GameState.flags.get("arc_jiyeon_wedding_gap_seen",false): return false
		for i in range(6):
			_waiting(203,lang)
			_prior(J.MEAL,199,0 if i<2 else 1,{"last_coin":{}})
			GameState.flags.father_passed = i%2 == 1
			if i == 2:
				_prior(J.COST.RECKONING,130,2)
				_prior(J.SHOVEL.COUNTER,116,0,{"guarantor":{}})
				_prior("arc_y5_first_table",194,0,{"first_day":{}})
				GameState.flags.arc_intro_hyunsu_seen = true
			var yes := 154 if i < 2 else (146 if i == 2 else 105)
			var no := 99 if i < 2 else (105 if i == 2 else 146)
			if not _start(J.NIGHT) or not _answer(J.NIGHT,[i%2],i%2,J.line(yes,lang),J.line(no,lang)): return false
			if not GameState.flags.get("arc_jiyeon_wedding_gap_seen",false) or not GameState.flags.get("arc_jiyeon_wedding_night_seen",false): return false
		for n in range(155):
			if n != 87 and not seen.has(n):
				failure = "unread line %d" % n
				return false
		seen.clear()
	return true


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("FIRST_GUEST_OK ",settled)
	get_tree().quit(0)
