extends RefCounted
## Actor, prop and location changes follow the source rows, including rows
## used in more than one decision. A screen wrap never moves the person.
const PAGES := preload("res://systems/ThreePathsPages.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const TITLES_WITH_PLACE := [0,23,37,55,71,77,83,103,121,189,212,240]


static func line(index: int, lang: String) -> String:
	return PAGES.line(index,lang)


static func caption(speaker: String, player: String) -> String:
	match speaker:
		"jo":
			return preload("res://systems/JeongseonVisit.gd").caption(speaker,player)
		"doctor":
			return preload("res://locale/daeun_weekend.json").data.doctor[LocaleManager.language]
		"daeun","jiyeon","hyunsu","eun_mom":
			return ImageRegistry.get_person_info(speaker).get("name","")
	return PLACE.caption(speaker,player)


static func _speaker(n: int) -> String:
	# 007 is an unidentified number until the following paragraph.
	# Exchanges with two speakers in one paragraph have no single label.
	if n in [27,36,60,64,80,111,115,129,130,132,141,147,149,150,153,155,159,
			162,168,185,193,201,203,206,218,223,255]:
		return "player"
	if n in [4,26,28,32,35,94]: return "father"
	if n == 31: return "doctor"
	if n == 85: return "nurse"
	if n in [6,42,43,105,109,110,112,113,114,116,146,148,151,158,161,167,
			170,184,242,252]:
		return "sangchul"
	if n in [44,45,47,48,49,50,127,128,131,133,140,154,156,163,171,243,253]:
		return "jo"
	if n in [58,61,63,65,66,68]: return "eun_mom"
	if n in [10,98,142,196,197,202,205,207]: return "daeun"
	if n in [12,74,76,90,178,182,215,216,220,222,224,226,230,231,233,235]:
		return "jiyeon"
	if n == 256: return "hyunsu"
	return ""


static func passage(rows: Array, lang: String, _m: Dictionary = {}) -> Dictionary:
	var text := PackedStringArray()
	var pages := []
	var i := 0
	while i < rows.size():
		var n: int = rows[i]
		var paragraph := line(n,lang)
		if n in TITLES_WITH_PLACE and i + 1 < rows.size() and rows[i+1] == n+1:
			i += 1
			var place := line(n+1,lang)
			# Solo reuses the broker's opening. Both office captions start
			# with the complete time in 241. Show the time just once.
			if n == 240 and i + 1 < rows.size() and rows[i+1] in [104,122]:
				var office := line(rows[i+1],lang)
				if office.begins_with(place):
					i += 1
					place = office
			paragraph += "\n" + place
		pages.append(["three_paths",n,_speaker(n)])
		text.append(paragraph)
		i += 1
	return {"pages":pages,"text":"\n\n".join(text)}


static func _meet(s: Dictionary, actor: String, portrait: String = "") -> void:
	s.channel = "in_person"
	s.participants.append(actor)
	if not portrait.is_empty():
		s.portrait = portrait
		s.portrait_role = "present"


static func _saturday(s: Dictionary, n: int) -> void:
	if n < 23:
		PLACE._place(s,"seoul_subway_transfer_passage","subway")
		if n in [4,6,10,12]:
			PLACE._remote(s,s.speaker,"message")
		elif n in [7,13]:
			PLACE._remote(s,"jo" if n == 7 else "clinic","message")
		elif n == 3:
			s.detail = "phone"
	elif n < 37:
		PLACE._place(s,"hospital","hospital")
		if n == 29:
			s.participants.append("nurse")
			s.detail = "pen"
		elif n in range(30,34):
			PLACE._place(s,"hospital_clinic_day","hospital")
			s.participants.append("doctor")
		elif n >= 34:
			PLACE._place(s,"family_soup_restaurant_w167","hoesik")
			if n == 34: s.detail = "phone"
		if n >= 25:
			# He came from Changwon as an outpatient and leaves in the same clothes.
			_meet(s,"father","father_home" if n in [25,26,27,28,32,33,35,36] else "")
	elif n < 55:
		PLACE._place(s,"meeting","office")
		if n in [42,43]:
			_meet(s,"sangchul","sangchul_normal_y3")
		elif n in range(44,52):
			_meet(s,"jo","director_jo")
		elif n == 53:
			s.detail = "phone"
	elif n < 71:
		PLACE._place(s,"convenience_afternoon_exterior","street")
		if n >= 57:
			# Daeun is away when her mother asks about the passbook.
			if n < 62 or n >= 67: s.participants.append("daeun")
			_meet(s,"eun_mom","" if n in [59,67,69,70] else "eun_mom")
			if n == 70: s.detail = "phone"
	elif n < 77:
		PLACE._place(s,"seoul_station_parents_concourse","subway")
		if n >= 73:
			_meet(s,"jiyeon","" if n == 75 else "jiyeon_autumn_exam")
			if n == 76: s.detail = "phone"
	else:
		PLACE._place(s,"hospital_outpatient_cashier_w161","hospital")
		if n == 82:
			PLACE._place(s,"hospital_clinic_day","hospital")
			_meet(s,"doctor")
		elif n >= 79:
			_meet(s,"clerk")
			if n == 81: s.detail = "pen"


static func _monday(s: Dictionary, n: int, broker: String) -> void:
	match n:
		85:
			PLACE._remote(s,"nurse","phone")
			s.detail = "card"
		86:
			PLACE._remote(s,broker,"message")
		87,88,89:
			PLACE._place(s,"convenience_night_dry","convenience")
			_meet(s,"clerk")
		90,91:
			# The twenty minutes at the station are a recording, not a call.
			PLACE._remote(s,"jiyeon" if n == 90 else "clinic","message")
		94:
			PLACE._place(s,"changwon_home_medication_table","family_home")
			_meet(s,"father")
			s.detail = "pen"
		96:
			PLACE._place(s,"showhome_reception","office")
		98:
			PLACE._place(s,"apartment","oneroom")
			_meet(s,"daeun","daeun_regular_offduty")
		100:
			PLACE._remote(s,"jiyeon","phone")
		102:
			PLACE._place(s,"hospital_outpatient_cashier_w161","hospital")


static func _office(s: Dictionary, n: int, broker: String) -> void:
	# Both offers reuse the summary, the two names and the single-name
	# application. Keep the office in the saved scene throughout.
	PLACE._place(s,"meeting_night" if broker == "jo" else "realestate_office_night","rain_room")
	if n in [103,104,121,122,240,241]: return
	var portrait := "director_jo" if broker == "jo" else "sangchul_normal_y3"
	if n in [106,107,108,117,118,119,120,124,125,126,134,135,136,137,139,
			160,175,244,245,246,247,248,250]:
		portrait = ""
	_meet(s,broker,portrait)
	if n in [105,118,123,136,169]: s.detail = "card"
	if n in [160,250]: s.detail = "pen"


static func _table(s: Dictionary, n: int, home: String) -> void:
	if n == 211:
		PLACE._place(s,"seoul_subway_commuters_w57","seoul_subway_onboard")
		s.detail = "pen"
		return
	# No shared dinner table in Minjun's rented cubicle.
	if home == "goshiwon_room": PLACE._place(s,"apartment","oneroom")
	if n < 191: return
	_meet(s,"daeun","" if n in [198,199,200,204,209,210] else "daeun_regular_offduty")
	if n == 194: s.detail = "card"
	if n == 204: s.detail = "pen"


static func _busan(s: Dictionary, n: int) -> void:
	if n >= 236:
		PLACE._place(s,"ktx_window","ktx_rail")
		if n == 236: s.detail = "card"
		return
	PLACE._place(s,"realestate_office","office")
	if n < 215: return
	var portrait := "jiyeon_normal_y3"
	if n in [215,216]: portrait = "jiyeon_warm_y3"
	elif n in [217,219,227,229,232,234]: portrait = ""
	_meet(s,"jiyeon",portrait)
	if n == 215: s.detail = "approaching_slides"
	if n in [217,224,234]: s.detail = "card"


static func cut(p: Array, home: String, broker: String = "jo") -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment")}
	var actor := "jo" if broker == "jo" else "sangchul"
	if n < 83:
		_saturday(s,n)
	elif n < 103:
		_monday(s,n,actor)
	elif n in [141,142,165]:
		PLACE._place(s,"apartment","oneroom")
		_meet(s,"daeun","daeun_home_glow" if n == 165 else "daeun_regular_offduty")
	elif n in [143,144,152]:
		# The marked copy comes back three days later. The offer without
		# an original expires a week later; the broker is no longer here.
		if n == 143: s.detail = "card"
	elif n == 164:
		PLACE._remote(s,"office","message")
	elif n == 172 or n in range(254,258):
		PLACE._place(s,"street_rainy","rain")
		PLACE._remote(s,"daeun" if n == 172 else ("mother" if n == 257 else "hyunsu"),"phone")
	elif n in [177,178,182,186]:
		PLACE._remote(s,"jiyeon","phone")
	elif n == 179:
		s.detail = "pen"
	elif n in range(189,212):
		_table(s,n,home)
	elif n in range(212,240):
		_busan(s,n)
	else:
		_office(s,n,actor)
	return s
