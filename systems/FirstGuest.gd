extends RefCounted
## The exam invitation and the promise on the platform are both required.
## The return receipt owns the next two evenings, even after a save/load.
const V := preload("res://systems/StoryVisits.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const COST := preload("res://systems/YearThreeFilm.gd")
const SHOVEL := preload("res://systems/ShovelScene.gd")
const WORDS := preload("res://locale/first_guest.json")
const HOME := preload("res://systems/FamilyDoor.gd")
const HOUSE := V.RETURN
const MEAL := V.WEDDING
const NIGHT := "arc_jiyeon_wedding_night_choice"
const WEEK := {HOUSE:197, MEAL:199, NIGHT:203}
const HOTEL := "jiyeon_hotel_chosen"
const NOODLES := "jiyeon_noodles_chosen"
const BITS := {HOUSE:["wall","asked"],MEAL:["alive","friend","shoes","read","told","notice"],
	NIGHT:["alive","friend","noodles","notice","hajin","police"]}


static func reserved() -> bool:
	if not preload("res://systems/FullStoryFlow.gd").is_full_run() or not V.exam_couple(): return false
	if V.any_flag(["arc_jiyeon_year5_return_seen","arc_jiyeon_wedding_gap_seen","arc_jiyeon_wedding_night_seen"]): return false
	return V.chose(V.SEOUL) == 0 and V.when(HOUSE) == 0 and V.when(MEAL) == 0


static func due() -> String:
	if GameState.turn not in WEEK.values(): return ""
	var id := preload("res://systems/StoryScheduler.gd").pick("first_guest",GameState.turn,GameState.flags)
	if id == "" or V.when(id) > 0: return ""
	if id == HOUSE: return id if reserved() else ""
	if not V.exam_couple() or V.chose(HOUSE) != 0 or not FILM.choice_receipt(HOUSE).has("last_coin"): return ""
	if V.any_flag(["arc_jiyeon_wedding_gap_seen","arc_jiyeon_wedding_night_seen"]): return ""
	if id == NIGHT and not FILM.choice_receipt(MEAL).has("last_coin"): return ""
	return id


static func stamp(id: String) -> Dictionary:
	var f := GameState.flags
	var m := {"id":id,"path":"","reply":""}
	if id == HOUSE:
		m.wall = str(FILM.choice_receipt("arc_y2_autumn_hill").get("autumn_answers","")).begins_with("1")
		m.asked = f.get(preload("res://systems/ThreePaths.gd").JIYEON_ASKED,false)
		return m
	m.alive = HOME.father_here()
	m.friend = f.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false)
	m.notice = COST.cost_scene() == COST.COST_LEVERAGED
	if id == MEAL:
		m.shoes = SHOVEL.memory().shoes
		m.told = f.get("told_jiyeon_about_records",false)
		m.read = m.told or f.get("arc_jiyeon_father_records_seen",false) or V.when("arc_jiyeon_father_records") > 0
	else:
		m.noodles = V.chose(MEAL) == 1
		m.hajin = FILM.choice_receipt("arc_y5_first_table").has("first_day")
		m.police = FILM.choice_receipt(SHOVEL.COUNTER).has("guarantor") and V.chose(SHOVEL.COUNTER) == 0
	return m


static func intermediate(m: Dictionary, _n: int) -> bool:
	return m.path == "" and (m.id == HOUSE or (m.id == MEAL and not m.alive))


static func valid(m: Dictionary) -> bool:
	var keys: Array = BITS[m.id]
	if m.size() != keys.size()+3 or m.get("reply") not in ["","0","1"]: return false
	for key in keys:
		if not m.get(key) is bool: return false
	if m.id == MEAL and m.told and not m.read: return false
	if m.get("path") not in ["","0","1"]: return false
	if m.id == NIGHT or (m.id == MEAL and m.alive): return m.path == ""
	return m.path != "" or m.reply == ""


static func _page(body: Array, options: Array, results: Array) -> Dictionary:
	return {"body":body,"options":options,"results":results}


static func page(m: Dictionary) -> Dictionary:
	if m.id == HOUSE:
		if m.path == "": return _page(range(4)+[5 if m.wall else 4,6,7,8],[9,12],[])
		var visit := [10,11] if m.path == "0" else [13,14]
		visit.append_array(range(15,21))
		if m.asked: visit.append(21)
		return _page(visit+[22,23,24],[25,30],[range(26,30),range(31,34)])
	if m.id == MEAL:
		var lead := []
		if m.alive:
			lead = range(34,38)
			if m.shoes: lead.append(38)
			lead.append_array([39,40,41,42 if m.read else 43,44,45])
			lead.append_array(range(46,50) if m.told else (range(50,56) if m.read else range(56,61)))
			lead.append_array([61,62,63,64 if m.shoes else 65,81,82,83])
		elif m.path == "":
			return _page(range(66,72)+[72 if m.friend else 73,74],[75,77],[])
		else:
			lead = ([76] if m.path == "0" else [78,79,80])+[84,85,86]
		# 087 repeats the heading already shown in 081 or 084.
		return _page(lead+[88,89],[90,92],[[91],range(93,99 if m.notice else 98)])
	var day := []
	if m.noodles:
		day = [99,100,101]
		if m.notice: day.append(102)
		day.append_array([103,104])
		if not m.notice: day.append(105)
		day.append_array(range(106,110))
		if m.notice: day.append_array([110,111])
		day.append_array(range(112,117)+[117 if m.alive else 118])
		if m.friend: day.append(119)
		if m.hajin: day.append(120)
		if m.police: day.append(121)
		day.append_array(range(122,134))
	else:
		day = range(134,143)
	day.append_array([143,144,145])
	if m.noodles and m.notice: day.append(146)
	var heel := [] if m.noodles else [154]
	return _page(day+[147,148,149],[150,152],[[151]+heel,[153]+heel])


static func line(n: int, lang: String) -> String:
	return WORDS.data["y5_1j_%03d" % n][lang]


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in rows:
		var speaker := ""
		if n in [2,6,8,11,14,16,18,20,21,24,27,29,32,46,52,71,74,78,95,97,108,125,138,141,148]:
			speaker = "jiyeon"
		elif n in [15,23,28,51,79,107,131,140]: speaker = "player"
		pages.append(["first_guest",n,speaker])
		text.append(line(n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func settle(m: Dictionary, i: int, option: Dictionary) -> void:
	match m.id:
		HOUSE:
			option.flags.erase("jiyeon_gangnam_together")
			if i == 0: option.flags.append("arc_y4_marriage_talk_seen")
		MEAL:
			# The old gap flag immediately opens a wedding night. Set it
			# with the night receipt, not on booking the venue a month ahead.
			option.flags = [HOTEL if i == 0 else NOODLES]
			option.effects.money = -20000000 if i == 0 else -168000
		NIGHT:
			option.flags.append("arc_jiyeon_wedding_gap_seen")


static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player","jiyeon"],"portrait_role":"none",
		"background":"jiyeon_newlywed_home","portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"","ambience":"apartment"}
	if n < 34:
		s.background = "villa_renovation_day"
		s.portrait = "jiyeon_home_window" if n < 19 else "jiyeon_home_boundary"
	elif n < 66:
		s.background = "hanjeongsik_restaurant_day"
		s.ambience = "room"
	elif n < 99:
		if m.alive:
			s.background = "street_day"
			s.ambience = "room"
		else:
			if n >= 84: s.background = "villa_renovation_day"
			s.portrait = "jiyeon_home_hesitate"
	elif n < 134:
		s.background = "seoul_neighborhood_market"
		s.ambience = "room"
	elif n < 143:
		s.insert = "cg_romance_wedding_gap_jiyeon"
		s.reveal = n == 134
	else:
		s.portrait = "jiyeon_wedding_night"
	if s.portrait != "":
		s.portrait_role = "present"
		s.channel = "in_person"
	return s
