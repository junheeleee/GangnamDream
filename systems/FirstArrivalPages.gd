extends RefCounted
## Row numbers refer to y4_ep1. Only the street prompt has an intermediate
## answer. Everything else is determined by the memories saved at entry.
const WORDS := preload("res://locale/first_arrival.json")
const DAEUN := "arc_daeun_year4_together"
const PROPOSAL := "arc_daeun_proposal_answer"
const CALL := "arc_jiyeon_year4_call"
const SEOUL := "arc_jiyeon_year4_seoul"
const ALONE := "hyunsu_year4_echo"


static func line(index: int, lang: String) -> String:
	return WORDS.data["y4_1_%03d" % index][lang]


static func _page(rows: Array, options: Array, endings: Array = []) -> Dictionary:
	return {"rows":rows, "options":options, "endings":endings}


static func _daeun(m: Dictionary) -> Dictionary:
	if m.gangnam:
		if m.path != "": return {}
		return _page(range(0,16), [16,20], [[17,18,19],[21]])
	if m.path == "":
		return _page(range(22,44), [44,49])
	if m.path not in ["0","1"]: return {}
	var street := [45,46,47,48] if m.path == "0" else [50,51]
	return _page(street + range(52,62), [62,68], [range(63,68),[69,70]])


static func _proposal(m: Dictionary) -> Dictionary:
	# Without the first year's coin, the misunderstanding starts with rule 3.
	var talk := range(71,76)
	talk.append_array([76,77] if m.coin else [78])
	talk.append_array([79,80 if m.coin else 81,82,83,84 if m.coin else 85,86])
	if m.coin: talk.append(87)
	var ring := [89,90,91,92,93 if m.coin else 94,95,96]
	ring.append_array([99,100] if m.gangnam else [97,98])
	ring.append_array([101,102,103,104] if m.coin else [101,102,105])
	var empty := [107,109,110,111,114] if m.coin else [108,109,112,113,114]
	return _page(talk, [88,106], [ring,empty])


static func page(id: String, m: Dictionary) -> Dictionary:
	if id == DAEUN: return _daeun(m)
	if m.path != "": return {}
	match id:
		PROPOSAL:
			return _proposal(m)
		CALL:
			return _page(range(115,131), [-1], [[131]])
		SEOUL:
			var meal := range(132,136)
			if m.leveraged: meal.append(136)
			return _page(meal + range(137,145), [145,153,157], [range(146,153),[154,155,156],[158,159]])
		ALONE:
			var honest := range(173,177)
			var polite := [178,179]
			if m.friend:
				honest.append(180)
				polite.append(180)
			return _page(range(160,172), [172,177], [honest,polite])
	return {}
