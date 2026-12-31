extends RefCounted

const P := preload("res://systems/Door212Pages.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const SET := preload("res://systems/ThreePathsStage.gd")


static func _speaker(n: int) -> String:
	if n in [6,20,23,27,61,63,66,68,85,93,132,134,136]: return "player"
	if n in [19,22,24,44,45,46,60,110]: return "daeun"
	if n in [28,30]: return "jiyeon"
	if n in [31,34,47,48,49,50,51,58,62,112]: return "hyunsu"
	if n in [127,131,137,138]: return "father"
	return ""


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	var i := 0
	while i < rows.size():
		var n: int = rows[i]
		var line := P.line(n,lang)
		if n in [0,12,37,82,96,119]:
			i += 1
			line += "\n" + P.line(n+1,lang)
		text.append(line)
		pages.append(["door212",n,_speaker(n)])
		i += 1
	return {"pages":pages,"text":"\n\n".join(text)}


static func cut(p: Array, home: String, partner: String) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment")}
	var actor := "daeun" if partner == "daeun" else "hyunsu"
	if n < 0: return s
	if n < 12:
		PLACE._place(s,"seoul_subway_platform_bench_w161" if n == 11 else "seoul_subway_stopped_w161","subway")
	elif n >= 18 and n <= 34:
		PLACE._remote(s,partner if partner != "" else "hyunsu","phone",n == 18)
		if n == 18: s.detail = "phone"
	elif n in [53,54]:
		s.insert = "y2_door_ward"
	elif n in [39,41,78]:
		s.detail = "door_pair"
	elif n in [59,99]:
		s.detail = "door_latch"
	elif n in range(60,71) or n in range(100,118):
		if n >= 100: PLACE._hall(s,home == "goshiwon_room")
		SET._meet(s,actor,"daeun_regular_offduty" if actor == "daeun" else "hyunsu_accounting")
	elif n in range(82,96):
		PLACE._place(s,"hospital_night_intake_w164" if n <= 90 else "hospital_clinic_day","hospital")
		if n == 95:
			PLACE._remote(s,"jiyeon","message")
		else:
			SET._meet(s,actor)
			s.participants.append("doctor" if n >= 91 else "nurse")
			if n in [88,89,90]: s.detail = "pen"
	elif n >= 119:
		s.background = home
		if n >= 126 and n <= 138:
			PLACE._remote(s,"father","message" if n <= 128 else "phone")
			if n == 126 or n == 130: s.detail = "phone"
	return s
