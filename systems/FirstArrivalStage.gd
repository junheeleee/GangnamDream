extends RefCounted
## Keep one shot per source paragraph. A message, a phone call and a visit
## can belong to the same event without putting the caller in the room.
const PAGES := preload("res://systems/FirstArrivalPages.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const TITLES := [0,22,36,52,71,115,132,160,169]


static func line(index: int, lang: String) -> String:
	return PAGES.line(index,lang)


static func _speaker(n: int) -> String:
	# The stranger at the next table (90) and the exchange of messages
	# at the end (180) must not carry a partner's dialogue label.
	if n in [3,4,9,11,13,15,17,19,26,27,31,34,47,55,57,59,61,64,66,69,
			75,82,84,85,95,97,99,104,105,110,112]:
		return "daeun"
	if n in [123,125,127,130,135,138,140,144,147,149,152,155,159]:
		return "jiyeon"
	if n in [162,165,168,173,175,176,178]:
		return "hyunsu"
	if n in [6,7,10,18,35,45,58,65,77,78,83,86,92,96,98,100,107,108,
			124,126,129,139,142,148,151,167,174]:
		return "player"
	return ""


static func passage(rows: Array, lang: String, _m: Dictionary = {}) -> Dictionary:
	var text := PackedStringArray()
	var pages := []
	var i := 0
	while i < rows.size():
		var n: int = rows[i]
		var paragraph := line(n,lang)
		if n in TITLES and i + 1 < rows.size() and rows[i+1] == n+1:
			i += 1
			paragraph += "\n" + line(n+1,lang)
		pages.append(["arrival",n,_speaker(n)])
		text.append(paragraph)
		i += 1
	return {"pages":pages,"text":"\n\n".join(text)}


static func _meet(s: Dictionary, actor: String, portrait: String = "") -> void:
	s.channel = "in_person"
	s.participants.append(actor)
	if not portrait.is_empty():
		s.portrait = portrait
		s.portrait_role = "present"


static func _lunch(s: Dictionary, n: int, home: String, job_id: String) -> void:
	# These are Thursday's texts, before the trip to the plaza. Use the
	# saved job and room, even if the player has since moved or quit.
	match job_id:
		"job_02":
			PLACE._place(s,"street_day","street")
		"job_09":
			PLACE._place(s,"office","public_office")
		"job_10":
			PLACE._place(s,"realestate_office","office")
		"job_03","job_04","job_06","job_07","job_08","job_11","job_12","job_14","job_15":
			PLACE._place(s,"office","office")
		_:
			s.background = home
	if n in [0,1,22,23,32]:
		return
	PLACE._remote(s,"daeun","message")
	if n in [2,24]:
		s.detail = "phone"


static func _cafe(s: Dictionary, n: int) -> void:
	PLACE._place(s,"cafe","cafe")
	if n < 74:
		return
	var portrait := ""
	if n in [74,75]:
		portrait = "daeun_proposal"
	elif (n >= 95 and n <= 100) or n in [104,105]:
		portrait = "daeun_venue_relief"
	_meet(s,"daeun",portrait)
	if n == 76:
		s.detail = "coin"
	elif n == 89:
		s.detail = "ring_box"
	elif n in [91,92]:
		# Only the branch where the recovered box is on the table.
		# Cut away before she bends over and later puts on the ring.
		s.insert = "cg_romance_proposal_daeun"
		s.reveal = n == 91


static func cut(p: Array, home: String, job_id: String = "") -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment")}
	if n < 8 or (n >= 22 and n < 36):
		_lunch(s,n,home,job_id)
	elif n < 22:
		PLACE._place(s,"autumn_plaza","street")
		_meet(s,"daeun","" if n in [14,21] else "daeun_amusement")
	elif n < 52:
		# She is across the street, not sitting next to him on the bench.
		PLACE._place(s,"autumn_plaza","street")
		if n >= 41 and n < 51:
			_meet(s,"daeun")
	elif n < 71:
		PLACE._place(s,"convenience_night_dry","convenience")
		if n >= 54:
			_meet(s,"daeun","" if n in [60,70] else "daeun_autumn_button")
	elif n < 114:
		_cafe(s,n)
	elif n < 132:
		# Back home after the missed proposal, or opening the Busan letter.
		if n == 117:
			s.detail = "card"
		elif n >= 122 and n <= 130:
			PLACE._remote(s,"jiyeon","phone")
			if n == 128:
				s.detail = "slides"
	elif n < 141:
		PLACE._place(s,"gukbap_restaurant_night","hoesik")
		if n >= 134:
			_meet(s,"jiyeon","" if n in [136,137] else "jiyeon_warm_y3")
	elif n < 160:
		if n == 156:
			PLACE._place(s,"seoul_station_ktx_platform_winter","subway")
		elif n >= 146 and n <= 152:
			PLACE._place(s,"seoul_station_parents_ticket_gate","subway")
			_meet(s,"jiyeon","" if n == 152 else "jiyeon_first_snow")
		else:
			PLACE._place(s,"trip_myeongdong","street")
			_meet(s,"jiyeon","" if n == 143 else "jiyeon_first_snow")
	elif n < 164:
		PLACE._place(s,"year2_winter_street_night","street")
		if n >= 162:
			_meet(s,"hyunsu")
	elif n < 180:
		# A recently occupied two-room rental with moving boxes. No
		# resident is painted into this background.
		PLACE._place(s,"daeun_newlywed_home","apartment")
		_meet(s,"hyunsu","hyunsu_accounting" if not str(s.speaker).is_empty() else "")
	else:
		PLACE._place(s,"year2_winter_street_night","street")
		PLACE._remote(s,"daeun","message")
		s.detail = "phone"
	return s
