extends RefCounted
# Never infer the speaker from quotation marks or a translated name.
const APPOINTMENT_BACKGROUNDS := ["y3_six_bowls","intercity_coach_window","hotel_lounge_night","company_dinner_restaurant"]
const OTHER := {"small":89,"pin":74,"scarf":68,"pears":68,"no_photo":122,
	"full_reply":150,"part_reply":150,"refused_reply":150,"table_only":167,
	"notice":130,"group":137,"dates":139,"same_day":145,"print":164,"list":168,"largest":169}

static func page(key: Variant) -> Array:
	var n := int(OTHER.get(key,key))
	var speaker := ""
	if key is String and key not in ["scarf","pears","small","pin","no_photo","table_only"]:
		return [str(key),n,speaker]
	if n in [2,7,8,12,16,20,28,30,35,41,45,49,57,75,79,82,86,96,98,100,105,115,121,133,142,148,154,155,158,159]:
		speaker = "player"
	elif n in [9,13,17,21,29,31,34,39,42,44,46,48,50,54,56,58,61,63,72,76,81,87,101,103,106,109,111,114,157]:
		speaker = "jaehyuk"
	elif n in [3,6,19,22]:
		speaker = "mother"
	elif n in [131,135,136,137,139,141,143,145,163,169]:
		speaker = "hyunsu"
	elif n == 95:
		speaker = "shop"
	return ["deadline",n,speaker]


static func cut(p: Array, home: String) -> Dictionary:
	var n: int = p[1]
	var shot := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":home,"portrait":"","speaker":p[2],"insert":"","reveal":false,
		"ambience":"room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment"),
		"detail":"pen" if n in [70,93,96,167] else ""}
	const PLACE := preload("res://systems/FamilyDoorStage.gd")
	if n < 25:
		shot.insert = "y3_six_bowls"
		shot.reveal = n == 0
		shot.ambience = "oneroom"
	elif n < 37:
		PLACE._place(shot,"intercity_coach_window","street")
	elif n < 65:
		PLACE._place(shot,"hotel_lounge_night","cafe")
		if n >= 39:
			shot.portrait = "jaehyuk_normal_y3"
	elif n < 89 or n in [117,118,119,120,121,122,123,124,125,126,127,164,165,168,169,170]:
		shot.background = ImageRegistry.night_home_background(home)
		if n in [72,75,76,79,81,82,86,87,121]:
			PLACE._remote(shot,"jaehyuk","message")
	elif n < 94:
		pass
	elif n < 99:
		PLACE._place(shot,"street_day","street")
		if n >= 97:
			PLACE._remote(shot,"jaehyuk","phone")
	elif n < 117:
		if n < 113:
			PLACE._place(shot,"company_dinner_restaurant","cafe")
		else:
			PLACE._place(shot,"year2_winter_street_night","street")
		if n < 116:
			shot.portrait = "jaehyuk_reunion_smile"
	elif n >= 153 and n <= 160:
		PLACE._remote(shot,"jaehyuk","phone")
	if n < 65 or (n >= 99 and n <= 115):
		shot.channel = "in_person"
		shot.participants.append("jaehyuk")
		if n == 32:
			PLACE._remote(shot,"father","phone")
	if n in [130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,162,163,167,168,169,170]:
		# The victims' message never places Hyunsu in the room.
		if p[0] == "deadline" or p[0] == "table_only":
			shot.channel = "in_person"
			shot.participants.append("hyunsu")
			shot.portrait = "hyunsu_accounting"
	if shot.portrait != "":
		shot.portrait_role = "present"
	return shot
