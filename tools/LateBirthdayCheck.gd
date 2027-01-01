extends "res://tools/LastCoinCheck.gd"
const D := preload("res://systems/LateBirthday.gd")


func _alone(lang: String, scenario: int) -> void:
	_at(203,lang)
	var f := GameState.flags
	f.arc_intro_hyunsu_seen = true
	GameState.cast.hyunsu.met = true
	f.father_passed = scenario in [1,3]
	f.hyunsu_photo_by_door = scenario == 0
	GameState.story_facts.scenes.arc_intro_04_hyunsu.choice = scenario%2
	if scenario != 5: _prior("arc_y5_first_table",194,0,{"first_day":{}})
	var visit := {"friend":true,"path":["0kk","10","1","11","2","21"][scenario],"reply":"0"}
	_prior(D.NIGHT.NIGHTS[""],161,0,{"door212":visit})
	f.door212_clinic = true
	match scenario:
		0,1: _prior(D.SHOVEL.COUNTER,116,0,{"guarantor":{}})
		2:
			f.field_shifts = {"55":{"kind":"delivery","sorted":4},"66":{"kind":"dock","sorted":1}}
		3:
			f.dispatch_cover = {"47":[{"kind":"delivery","sorted":4}]}
			f.career_decisions = {"old":{"job":"job_03"}}
		4: f.career_decisions = {"old":{"job":"job_03"}}


func _checks() -> bool:
	if not _prepare(): return false
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		_alone(lang,0)
		GameState.flags.arc_intro_hyunsu_seen = false
		GameState.cast.hyunsu.met = false
		if D.due(): return false
		for flag in ["daeun_romance_started","jiyeon_romance_started","jiyeon_exam_accepted","hyunsu_passed"]:
			_alone(lang,1)
			GameState.flags[flag] = true
			if D.due(): return false
		for i in range(6):
			_alone(lang,i)
			var m := D.stamp()
			failure = str(m)
			if m.clinic != (i in [0,1,2,4]) or m.gangnam != (i%2 == 1): return false
			if m.visitor != ["jaehyuk","jaehyuk","warehouse","delivery","office","manager"][i]: return false
			if not _start(D.ID): return false
			var pick := i%3
			if not _answer(D.ID,[i%2,pick],pick,D.line(55+i%2,lang),D.line(56-i%2,lang)): return false
			if GameState.money != (1000000 if i < 2 else 1030000) or D.due(): return false
		for n in range(77):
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
	print("LATE_BIRTHDAY_OK ",settled)
	get_tree().quit(0)
