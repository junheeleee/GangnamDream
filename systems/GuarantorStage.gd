extends RefCounted
## Speech and locations belong to source rows, not line-wrap positions.
const S := preload("res://systems/ShovelScene.gd")
const I := preload("res://systems/ImgaScene.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const LABELS := [[0,25,56,84,120,143,161,170,181,222],[0,7,37,60,77,92,120,194]]


static func _speaker(n: int, imga: bool) -> String:
	if imga:
		if n in [10,13,15,17,19,21,23,24,25,27,29,31,33,35,200,203]: return "father"
		if n in [64,67,73,95,105,115,122,124,126,135,141,145,148,156,158,167,171,173,182,183,187]: return "sangchul"
		if n in [11,20,28,30,36,74,96,99,112,123,125,129,136,137,139,142,164,165,172,174,188,202,204,205,206]: return "player"
	else:
		if n in [3,5,8,9,11,15,18,20,22,23,24,152,154,157,159]: return "friend_mother"
		if n in [4,19,46,55,69,74,78,87,90,94,96,104,109,111,117,125,128,130,149,150,153,156,168,220]: return "player"
		if n in [65,68,73,75,77,83,89,91,92,95,98,101,110,124,127,129,132,134,147,185,187,188,190,200,201,204,206,210,225]: return "jaehyuk"
		if n == 52: return "hyunsu"
		if n in [54,219]: return "father" if n == 219 else "mother"
	return ""


static func passage(rows: Array, lang: String, imga: bool) -> Dictionary:
	var text := PackedStringArray()
	var pages := []
	var script := I if imga else S
	var i := 0
	while i < rows.size():
		var n: int = rows[i]
		var line: String = script.line(n,lang)
		if n in LABELS[int(imga)] and i + 1 < rows.size() and rows[i+1] == n+1:
			i += 1
			line += "\n" + script.line(n+1,lang)
		pages.append(["imga" if imga else "shovel",n,_speaker(n,imga)])
		text.append(line)
		i += 1
	return {"pages":pages,"text":"\n\n".join(text)}


static func cut(p: Array, home: String) -> Dictionary:
	if p[0] == "price":
		return preload("res://systems/PriceStage.gd").cut(p,home)
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment")}
	if p[0] == "imga":
		if n >= 5 and n < 37 or n >= 199:
			PLACE._remote(s,"father","phone",n == 199)
		# The envelope acceptance ends at home. The refusal ends in the office.
		if n == 71:
			return s
		if n >= 60 and n <= 76:
			PLACE._place(s,"realestate_office","office")
			_in_person(s,"sangchul",n >= 64 and n <= 75)
		elif n == 117 or n in [159,160,161]:
			PLACE._place(s,"street_day","street")
		elif n in range(190,194):
			PLACE._place(s,home,s.ambience)
		elif n >= 77 and n < 185:
			PLACE._place(s,"cafe","cafe")
			if n >= 91:
				_in_person(s,"sangchul",n != 130 and n != 138)
		elif n in range(185,190):
			PLACE._place(s,"street_day","street")
			_in_person(s,"sangchul",true)
		elif n >= 194:
			PLACE._place(s,"sangchul_old_office_landing_w216","street")
	elif n < 25:
		PLACE._remote(s,"friend_mother","phone",n == 0)
	elif n == 37:
		PLACE._place(s,"intercity_coach_window","street")
	elif n == 42:
		PLACE._place(s,"police_evidence_reception","office")
	elif n in [51,52]:
		PLACE._place(s,home,s.ambience)
		s.channel = "in_person"
		s.participants.append("hyunsu")
		s.portrait = "hyunsu_normal_y3"
		s.portrait_role = "present"
	elif n in [53,54,55]:
		PLACE._remote(s,"mother","phone",n == 53)
	elif n >= 56 and n < 143:
		if n >= 120:
			PLACE._place(s,"pojangmacha","cafe")
		else:
			PLACE._place(s,"military_base_gate","street")
		if n >= 65: _in_person(s,"jaehyuk",n not in [84,120,121,122])
	elif n in [146,147]:
		# Jaehyuk's last request at the station is recalled before dinner.
		PLACE._place(s,"police_evidence_reception","office")
		s.participants.append("jaehyuk")
	elif n >= 143 and n < 161:
		PLACE._place(s,"changwon_holiday_table_two","oneroom")
	elif n >= 161 and n < 170:
		PLACE._place(s,"seoul_neighborhood_market","street")
	elif n >= 218 and n <= 221:
		PLACE._remote(s,"father","phone")
	elif n in [185,187,188,190,194,200,201,204,206,210,225,229]:
		PLACE._remote(s,"jaehyuk","message")
	return s


static func _in_person(s: Dictionary, actor: String, visible: bool) -> void:
	s.channel = "in_person"
	s.participants.append(actor)
	if visible:
		s.portrait = "sangchul_normal_y3" if actor == "sangchul" else "jaehyuk_shadow_y3"
		s.portrait_role = "present"
