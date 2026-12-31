extends RefCounted
## Each screen refers to a row of y5_ep1_daeun. A second prompt may be
## reached after a proposal or a refusal. Keep the two answers distinct.
const WORDS := preload("res://locale/last_coin.json")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const MAGNET := "arc_y5_daeun_magnet"
const PREP := "arc_daeun_wedding_prep"
const DAY := "arc_daeun_wedding_day"


static func line(n: int, lang: String) -> String:
	return WORDS.data["y5_1d_%03d" % n][lang]


static func _page(body: Array, options: Array, results: Array) -> Dictionary:
	return {"body":body,"options":options,"results":results}


static func _drawing(lead: Array, married: bool, coin: bool) -> Dictionary:
	var rows := lead + [139,140 if married else 141,142]
	if married: rows.append_array([143 if coin else 144,145,146])
	else: rows.append(147)
	return _page(rows,[148,150 if coin else 152],[[149],[151 if coin else (153 if married else 154)]])


static func _night(m: Dictionary) -> Dictionary:
	var lead := []
	var rest: String = m.path
	var wait := false
	if m.drawer:
		var box := [[16 if m.gangnam else 15,17,18],[20,21]]
		if rest.is_empty():
			return _page(range(0,9)+[9 if m.coin else 10,11,12 if m.coin else 13],[14,19],box)
		if rest[0] not in ["0","1"]: return {}
		wait = rest[0] == "1"
		lead = box[int(rest[0])]
		rest = rest.substr(1)
	if m.signed or m.held:
		var tell := [34]
		if m.held: tell.append(35)
		if m.signed: tell.append_array([37 if m.shortfall else 36,38])
		var answers := [tell+[39,40,41],range(43 if m.signed else 45,45 if m.signed else 47)+range(47,52)]
		if rest.is_empty():
			var rows := lead + range(22,27)
			if m.signed: rows.append_array(range(27,31))
			if m.held: rows.append(31)
			return _page(rows+[32],[33,42],answers)
		if not wait or rest not in ["0","1"]: return {}
		lead = answers[int(rest)]
		rest = ""
	if not wait or not rest.is_empty(): return {}
	return _drawing(lead,false,false)


static func _ceremony(m: Dictionary) -> Dictionary:
	if m.path == "":
		var seats := range(70,75)
		if m.alive:
			seats.append(75)
			if m.shoes: seats.append(76)
		else:
			seats.append((77 if m.train else 78) if m.shoes else 79)
		if m.friend: seats.append(80)
		if m.minseo: seats.append(81)
		if m.hajin: seats.append(82)
		return _page(seats+[83],[84,86],[[85],[87]])
	if m.path not in ["0","1"]: return {}
	var rows := [85 if m.path == "0" else 87]
	if m.jaehyuk: rows.append_array([88 if m.friend else 89]+range(90,97))
	if m.coin:
		rows.append_array(range(97,108)+[107+int(m.coin)]+range(111,117))
		if m.jaehyuk and m.friend: rows.append(117)
		rows.append(118)
	else:
		rows.append_array([120,121,99,100]+range(122,130))
	if m.crossed: rows.append(119)
	rows.append_array(range(130,139 if m.alive else 138))
	return _drawing(rows,true,m.coin != 0)


static func page(m: Dictionary) -> Dictionary:
	match m.id:
		MAGNET: return _night(m)
		PREP:
			if m.path != "": return {}
			return _page(range(52,62),[62,64,66],[[63,68,69],[65,68,69],[67,68,69]])
		DAY: return _ceremony(m)
	return {}


static func intermediate(m: Dictionary, n: int) -> bool:
	if n in [84,86,19]: return true
	if n == 14: return m.signed or m.held
	return n in [33,42] and m.drawer and m.path == "1"


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in rows:
		var speaker := ""
		if n in [2,5,7,12,13,21,27,28,30,31,39,41,48,50,56,59,61,104,106,108,109,110,113,115,123,126,128,134,136,146]:
			speaker = "daeun"
		elif n in [6,8,15,16,29,40,43,45,49,55,58,60,92,94,105,114,124,127,135,145]:
			speaker = "player"
		elif n == 95: speaker = "jaehyuk"
		pages.append(["last_coin",n,speaker])
		text.append(line(n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player","daeun"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(m.home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if m.home == "goshiwon_room" else ("oneroom" if m.home == "apartment" else "apartment")}
	if n < 36 or n in range(38,52) or n >= 142:
		s.channel = "in_person"
		s.portrait = "daeun_home_hurt" if n in range(27,36) or n in range(43,52) else "daeun_home_glow"
		s.portrait_role = "present"
	if n in [36,37]:
		PLACE._place(s,"bank_loan_counter_day","room")
		s.participants = ["player"]
	elif n >= 52 and n < 70:
		s.background = m.home
		if n >= 54:
			s.channel = "in_person"
			s.portrait_role = "present"
			s.portrait = "daeun_venue_relief"
	elif n >= 70 and n < 130:
		var base := "cg_romance_wedding_daeun_"
		s.insert = base + ("full" if m.full else "small")
		if n >= 97: s.insert += "_close"
		if n == 73: s.insert = base+"mother_reaction"
		if n in [75,76]: s.insert = base+"father_reaction"
		if n >= 88 and n <= 96: s.participants = ["player","jaehyuk"]
		if n == 107 and m.coin: s.detail = "coin"
		s.ambience = "room"
		s.reveal = n in [70,97,120]
	elif n >= 130 and n <= 138:
		PLACE._place(s,"hanjeongsik_restaurant_day","room")
	return s
