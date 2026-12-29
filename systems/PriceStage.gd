extends RefCounted
## One source page per paragraph, including lines shown after a choice.
const WORDS := preload("res://locale/sangchul_price.json")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const TITLES := [0,11,22,37,48,58,63,77,115,129,147]
const OMIT_NAME := {"ko":" 상철.", "en":" Sangchul.", "ja":"サンチョル。", "zh-CN":"相哲。", "zh-TW":"相哲。"}


static func line(index: int, lang: String) -> String:
	return WORDS.data["y3_4_%03d" % index][lang]


static func _speaker(n: int) -> String:
	# The exchanges on the bench can have two or three voices in the
	# same paragraph. Only label lines spoken by one person.
	if n in [4,17,35,43,45,57,69,70,81,86,90,94,97,99,100,102,103,105,109,118,124,145,160]:
		return "player"
	if n in [13,16,18,21,133,134,136]:
		return "mother"
	if n in [40,42,44,47,56,68,72,74,84,93,95,98,101,104,107,110,117,119,123,125,126,144,146]:
		return "father"
	return ""


static func passage(rows: Array, lang: String, m: Dictionary) -> Dictionary:
	var text := PackedStringArray()
	var pages := []
	var i := 0
	while i < rows.size():
		var n: int = rows[i]
		var paragraph := line(n,lang)
		if n in TITLES and i + 1 < rows.size() and rows[i+1] == n+1:
			i += 1
			paragraph += "\n" + line(n+1,lang)
		if n == 150 and m.cafe < 0:
			paragraph = paragraph.replace(OMIT_NAME[lang],"")
		pages.append(["price",n,_speaker(n)])
		text.append(paragraph)
		i += 1
	return {"pages":pages,"text":"\n\n".join(text)}


static func cut(p: Array, home: String) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment")}
	if n < 11:
		PLACE._place(s,"police_evidence_reception","office")
		if n >= 2:
			s.channel = "in_person"
			s.participants.append_array(["woman","man"])
	elif n < 22:
		# The mother has already hung up when the text arrives.
		if n < 19:
			PLACE._remote(s,"mother","phone")
		elif n >= 20:
			PLACE._remote(s,"mother","message")
	elif n < 37:
		if n >= 30:
			PLACE._remote(s,"shop","phone",n == 30)
	elif n < 48:
		s.background = home
		if n >= 39:
			PLACE._remote(s,"father","phone",n == 39)
	elif n < 58:
		# The note is inside a package. The phone rings ten days later.
		if n >= 56:
			PLACE._remote(s,"father","phone",n == 56)
	elif n < 63:
		if n < 62:
			PLACE._place(s,"residence_mailboxes","room")
	elif n < 77 or n in [143,144,145,146]:
		PLACE._place(s,"changwon_family_stairwell","room")
		if n >= 67:
			s.channel = "in_person"
			s.participants.append("father")
			if n == 71:
				s.participants.append("mother")
			if s.speaker == "father":
				s.portrait = "father_home"
				s.portrait_role = "present"
	elif n < 129:
		# Both are in the bathhouse. Use the tiled wall and their voices only.
		PLACE._place(s,"changwon_bath_tiles","jjimjilbang")
		s.channel = "in_person"
		s.participants.append("father")
	elif n < 143:
		PLACE._place(s,"changwon_bath_bench","street")
		PLACE._parents(s)
		if not s.portrait.is_empty():
			s.portrait_role = "present"
	# On December 31 he is alone at home. The phone goes unanswered.
	elif n in [152,156]:
		s.detail = "pen"
	elif n >= 161 and n <= 163:
		s.insert = "y3_slipping_hand"
		s.reveal = n == 161
	return s
