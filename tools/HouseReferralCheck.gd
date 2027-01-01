extends "res://tools/LastCoinCheck.gd"
const R := preload("res://systems/HouseReferral.gd")


func _meal(lang: String, scenario: int) -> void:
	_at(209,lang)
	match scenario:
		1: _prior("arc_y2_fee_price",62,0)
		2: _prior("arc_y4_three_promises",153,0,{"three_paths":{"broker":"jo"}})
		3: _prior("arc_y4_borrowed_name",177,1,{"three_paths":{"broker":"jo"}})
		4: _prior("arc_father_passing",188,1,{"changwon":{}})
		5:
			_prior("arc_y4_three_promises",153,0,{"three_paths":{"broker":"buried"}})
			_prior("arc_father_passing",188,0,{"changwon":{}})
	_prior("arc_y3_imga_cafe",132,scenario,{"guarantor":{}})


func _checks() -> bool:
	if not _prepare(): return false
	var routes := [[0,0],[0,1],[1,0],[1,1],[2],[2]]
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		for i in routes.size():
			_meal(lang,i)
			var m := R.stamp()
			GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
			if R.stamp() != m: return false
			failure = str(m)
			if m.jo != (i in [1,2,3,4]) or m.heard != (i < 4): return false
			if R.valid(dict_with(m,"0","2")) or R.valid(dict_with(m,"","1")): return false
			if not _start(R.ID): return false
			var path: Array = routes[i]
			if not _answer(R.ID,path,path[0],R.line(11 if m.jo else 12,lang),R.line(16 if m.heard else 15,lang)): return false
			var saved: Dictionary = R.FILM.choice_receipt(R.ID).last_coin
			if saved.path + saved.reply != ["00","01","10","11","2","2"][i]: return false
			if GameState.money != (7000000 if i >= 4 else 1000000) or R.due(): return false
		for n in range(54):
			if not seen.has(n):
				failure = "unread line %d" % n
				return false
		seen.clear()
	return true


func dict_with(m: Dictionary, path: String, reply: String) -> Dictionary:
	var wrong := m.duplicate()
	wrong.path = path
	wrong.reply = reply
	return wrong


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("HOUSE_REFERRAL_OK ",settled)
	get_tree().quit(0)
