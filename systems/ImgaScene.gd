extends RefCounted
## The number written on the card is a clue. Only the player can decide
## to compare the case numbers. The scene also works without the card.
const WORDS := preload("res://locale/sangchul_imga.json")
const S := preload("res://systems/ShovelScene.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const DOOR := preload("res://systems/FamilyDoorHistory.gd")
const LOCKER := preload("res://systems/FirstLocker.gd")
const CALL := "arc_y3_imga_call"
const SEVEN := "arc_y3_imga_seven"
const CHAIR := "arc_y3_imga_chair"
const CAFE := "arc_y3_imga_cafe"
const ORDER := [CALL,SEVEN,CHAIR,CAFE]


static func line(index: int, lang: String) -> String:
	return WORDS.data["y3_3_%03d" % index][lang]


static func december() -> int:
	# A refusal after turning back at the locker still went to the police.
	for route in FILM.DECEMBER_CALLBACKS:
		var id: String = FILM.DECEMBER_CALLBACKS[route]
		var row := FILM.choice_receipt(id)
		if row.get("turn") != 47 or row.get("choice_index") != 0:
			continue
		if row.get("december_call",false) or S.HOME.told_last_december(GameState.event_log):
			return 25 if route == "refused" and not LOCKER.turned_back() else 24
	return 23


static func memory() -> Dictionary:
	var close := FILM.choice_receipt(DOOR.CLOSE)
	var hospital := FILM.choice_receipt(DOOR.TRAVEL)
	# A save can restore the same week as 14.0, which an integer array
	# will not match. Use the actual bounds of the first year.
	var first: Variant = FILM.choice_receipt("arc_invest_guidance").get("turn")
	var brought_box: bool = (first is int or first is float) and first >= 1 and first <= 48 and first == int(first)
	var earlier := S.memory()
	return {"december":december(), "requested":FILM.choice_receipt(S.LETTER).has("guarantor"),
		"ward":hospital.get("choice_index") == 3 and GameState.flags.get("sangchul_helped_with_father",false),
		"stain":close.get("turn") == 96 and close.has("family_door"),
		"card":GameState.has_item("artifact_sangchul_card"),
		"favor":FILM.read("arc_y2_sangchul_first_favor"),
		"waived":FILM.choice_receipt("arc_y1_room_viewing").get("choice_index") == 0,
		"casino":earlier.casino,"shoes":earlier.shoes,
		"envelope":FILM.choice_receipt(CHAIR).get("choice_index") == 0,
		"coffee":brought_box}


static func phone(m: Dictionary) -> Dictionary:
	var extra := range(32,37) if m.ward else []
	return S.page(range(7 if m.requested else 0,22),[22,26],[[m.december]+extra,range(27,32)+extra])


static func seven(m: Dictionary) -> Dictionary:
	var rows := [37,38,39,40 if m.stain else 41,42,43]
	return S.page(rows + ([44,45] if m.card else [46]) + [47,48],[49,57],[range(50,57),[58,59]])


static func chair(m: Dictionary) -> Dictionary:
	var rows := range(60,66)
	if m.favor: rows.append(66)
	return S.page(rows+[67],[68,72],[range(69,72),range(73,77)])


static func _notebook(m: Dictionary) -> Array:
	var rows := [77,78,79]
	if m.card: rows.append(80)
	rows.append(81)
	if m.waived: rows.append(82)
	if m.casino: rows.append(83)
	if m.ward: rows.append(84)
	if m.envelope: rows.append(85)
	rows.append(86)
	return rows


static func _principal(m: Dictionary) -> Array:
	var rows := range(120,127)
	if m.favor: rows.append(127)
	rows.append_array([128,129,130])
	if m.waived:
		rows.append(131 if m.casino else 132)
	elif m.casino:
		rows.append(133)
	if not m.waived: rows.append(134)
	if m.waived or m.casino or m.ward or m.envelope:
		rows.append_array([135,136 if m.casino else 137,138,139])
	else:
		rows.append_array(range(140,144))
	rows.append_array(range(144,150))
	if m.shoes: rows.append(150)
	return rows


static func _evening(m: Dictionary, reply: Array) -> Array:
	var rows := [194,195,196]
	if m.coffee: rows.append_array([197,198])
	return rows + [199,200,201] + reply


static func cafe(m: Dictionary, path: String) -> Dictionary:
	var lead := _notebook(m)
	if m.card:
		if path == "": return S.page(lead,[87,89])
		if path[0] not in ["0","1"]: return {}
		lead = [88 if path[0] == "0" else 90]
		path = path.substr(1)
	match path:
		"":
			return S.page(lead + range(91,101),[101,103,113])
		"1":
			return S.page([104,105,106 if m.casino else 107,108],[109,111])
		"2":
			return S.page([114,115],[116,118])
		"0","11","21":
			var report := range(155,160)
			if m.coffee: report.append(160)
			var answer := [162,163,164]
			if m.shoes: answer.append(165)
			# The account number changes hands here. The payment and call
			# belong to the next episode, after this evening's conversation.
			var evening := _evening(m,[202,203,204])
			return S.page([{"0":102,"11":112,"21":119}[path]] + _principal(m),
				[151,152,153,154],[report + [161] + evening,answer + [166,167,168] + evening,
				range(169,178) + _evening(m,[205]),range(178,185) + evening])
	return {}


# Drinking or walking out commits immediately. Neither is a new choice in
# the principal conversation. The notebook only comes back the next morning.
static func leave(m: Dictionary, buried: bool) -> Array:
	if buried: return [110] + range(185,190) + _evening(m,[205])
	return [117] + _evening(m,[206]) + range(190,194)
