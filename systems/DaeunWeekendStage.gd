extends RefCounted
## Cast is explicit. In particular Minjun's mother does not speak in this
## episode, and Daeun is in the bathroom while her mother hands him the book.
static func page(n: int, line := 0) -> Array:
	var speaker := ""
	if n in [6,63]:
		speaker = "player" if line % 2 == 1 else ("daeun" if n == 6 else "eun_mom")
	elif n in [4,9,14,16,30,32,50,61,65,67,69,82,84,87,113,117,119,134,136,141,143,152,155,158,162]:
		speaker = "player"
	elif n in [3,5,8,10,15,29,36,55,93,95,97,99,102,104,106,111,116,118,120,131,135,137,140,142,144,147,150,154,157,163]:
		speaker = "daeun"
	elif n in [22,24,26,37,40,42,46,49,51,54,56,58,60,62,68,70,74,77,79,83,88,96,98,100,103,105]:
		speaker = "eun_mom"
	elif n in [21,23,25,28]:
		speaker = "doctor"
	return ["weekend",n,speaker]


static func cut(p: Array, home: String) -> Dictionary:
	var n: int = p[1]
	var actor: String = p[2]
	var shot := {"channel":"in_person","participants":["player"],"portrait_role":"none",
		"background":home,"portrait":"","speaker":actor,"insert":"","reveal":false,
		"ambience":"oneroom","detail":""}
	const PLACE := preload("res://systems/FamilyDoorStage.gd")
	if n == 164:
		shot.channel = "narration"
		shot.background = ImageRegistry.night_home_background(home)
		shot.ambience = "room" if home == "goshiwon_room" else "oneroom"
		return shot
	if n < 71 or n >= 90:
		shot.participants.append("daeun")
	if n >= 18 and n <= 107:
		shot.participants.append("eun_mom")
	if n < 18 or (n >= 108 and n < 124) or n in [126,127,128,129]:
		PLACE._place(shot,"intercity_coach_window","street")
		# Only on the direct handover does she sleep against the window.
		if n in [126,128]:
			shot.insert = "cg_romance_hometown_night_bus_daeun"
			shot.reveal = n == 126
	elif n < 44:
		PLACE._place(shot,"hospital_clinic_day" if n < 39 else "hospital","hospital")
		if n < 39:
			shot.participants.append("doctor")
	elif n < 108:
		PLACE._place(shot,"daeun_mother_home_dining","oneroom")
	elif n in [130,131] or n >= 148:
		PLACE._place(shot,"autumn_jamb","oneroom")
	else:
		PLACE._place(shot,"apartment","oneroom")
	if actor == "eun_mom":
		shot.portrait = actor
	elif actor == "daeun" and n not in [111,147]:
		shot.portrait = "daeun_hometown_worried" if n in [8,10,29,36,95,97,99,102,104,116,154,157,163] else "daeun_hometown_warm"
	if shot.portrait != "":
		shot.portrait_role = "present"
	return shot
