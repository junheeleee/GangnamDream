extends RefCounted

const P := preload("res://systems/ChangwonPages.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const SET := preload("res://systems/ThreePathsStage.gd")


static func _speaker(n: int) -> String:
	if n in [11,16,20,22,45,48,49,77,96,98,101,114,124,129,149,158,202]: return "player"
	if n in [10,12,14,21,23,76,80,83,95,97,100,113,115,117,123,128,131,189,191,192,193]: return "father"
	if n in [44,47,50,119,137]: return "nurse"
	if n == 37: return "daeun"
	if n == 38: return "jiyeon"
	if n in [178,195]: return "mother"
	return ""


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	var i := 0
	while i < rows.size():
		var n: int = rows[i]
		var line := P.line(n,lang)
		if n in P.TITLES:
			i += 1
			line += "\n" + P.line(n+1,lang)
		text.append(line)
		pages.append(["changwon",n,_speaker(n)])
		i += 1
	return {"pages":pages,"text":"\n\n".join(text)}


static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(m.home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if m.home == "goshiwon_room" else ("oneroom" if m.home == "apartment" else "apartment")}
	if n < 29:
		if n < 5: PLACE._place(s,"changwon_station_arrival_gate","subway")
		else: PLACE._place(s,"ktx_window","ktx_rail")
		if n >= 9 and n <= 24: PLACE._remote(s,"father","phone")
	elif n == 37: SET._meet(s,"daeun","daeun_regular_offduty")
	elif n == 38: PLACE._remote(s,"jiyeon","phone")
	elif n >= 44 and n <= 51: PLACE._remote(s,"nurse","phone")
	elif n >= 53 and n <= 56: PLACE._place(s,"hospital_night_intake_w164","hospital")
	elif n >= 69 and n <= 90:
		PLACE._place(s,"hospital" if n < 74 else "changwon_hospital_room_empty","hospital")
		if n in [72,73]: s.detail = "door_pair"
		if n in [81,82,83]:
			s.insert = "y4_shoelace"
			s.participants.append("father")
			s.reveal = n == 81
		elif n >= 75: SET._meet(s,"father","father_hospitalized")
	elif n == 65 or (n >= 91 and n <= 103): PLACE._remote(s,"father","phone")
	elif n >= 109 and n <= 132:
		PLACE._place(s,"hospital" if n < 122 else "changwon_hospital_room_empty","hospital")
		s.participants.append("mother")
		if n in [118,119,120,122]: s.participants.append("nurse")
		if n < 118 or n >= 123: SET._meet(s,"father","father_hospitalized")
	elif n >= 135 and n <= 137: PLACE._remote(s,"nurse","phone",n == 135)
	elif n in [140,141]: PLACE._place(s,"ktx_changwon_first_train_predawn","ktx_rail")
	elif n in range(142,146): PLACE._place(s,"changwon_hospital_room_empty","hospital")
	elif n in range(147,163): PLACE._place(s,"meeting","office")
	elif n == 163: PLACE._place(s,"changwon_station_arrival_gate","subway")
	elif n in range(164,179):
		PLACE._place(s,"hospital","hospital")
		if n in [167,172,177,178]: s.participants.append("mother")
		if n in [168,169,170]: s.participants.append(["daeun","jiyeon","hyunsu"][n-168])
	elif n >= 179:
		PLACE._place(s,"year4_winter_rooftop","city")
		if n >= 189: PLACE._remote(s,"mother" if m.passed else "father","phone",n in [189,194])
	if n in [6,31,59,135,189,194]: s.detail = "phone"
	return s
