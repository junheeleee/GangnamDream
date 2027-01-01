extends RefCounted
## Keep the old petition and its three answers readable. The new paper has
## two more answers, and the option to restore a name is conditional.
const MARKET := "arc_y5_eight_market"
const PEN := "arc_y5_eight_pen"
const DOOR := "arc_y5_eight_door"
const WEEK := {MARKET:212,PEN:213,DOOR:216}
const OLD := "arc_y5_sangchul_petition"
const TRAVEL := "eight_changwon_together"
const RESTORE := "eight_name_restored"
const MARKS := ["y5_far_signed_petition","y5_far_refused_petition","y5_far_petition_unanswered",TRAVEL,RESTORE]
const FILM := preload("res://systems/YearOneFilm.gd")
const FACT := preload("res://systems/ThreePathsFacts.gd")
const TRIP := preload("res://systems/JeongseonVisit.gd")
const WORDS := preload("res://locale/eight_homes.json")
const BITS := {MARKET:["reported","jo","names","loss","used","again"],PEN:["loss","funeral","told","used","box","clean"],DOOR:["box","waited"]}


static func _seen(id: String) -> bool:
	return not FILM.choice_receipt(id).is_empty()


static func knows() -> bool:
	return _seen("arc_sangchul_01_answer") or _seen("arc_sangchul_ng_meet") or _seen(FACT.COST.CAFE) \
		or FACT.VISITS.any_flag(["arc_sangchul_met_seen","sangchul_met","sangchul_reported","arc_sangchul_year3_seen"])


static func _record(id: String) -> Dictionary:
	var r := FILM.choice_receipt(id)
	var m: Variant = r.get("last_coin")
	if r.get("turn") != WEEK[id] or GameState.turn < WEEK[id] or not m is Dictionary: return {}
	if m.get("id") != id or not valid(m) or m.reply == "" or int(m.reply) != r.get("choice_index"): return {}
	return m


static func started() -> bool:
	return _seen(MARKET) or _seen(PEN) or _seen(DOOR)


static func due() -> String:
	if GameState.turn not in WEEK.values() or _seen(OLD): return ""
	var id := preload("res://systems/StoryScheduler.gd").pick("eight_homes",GameState.turn,GameState.flags)
	if id == "" or _seen(id): return ""
	match id:
		MARKET:
			if not knows() or started() or FACT.VISITS.any_flag(MARKS): return ""
		PEN:
			if _record(MARKET).is_empty(): return ""
		DOOR:
			if _record(PEN).is_empty(): return ""
	return id


static func stamp(id: String) -> Dictionary:
	var m := {"id":id,"path":"","reply":""}
	var f := GameState.flags
	var cafe := FILM.choice_receipt(FACT.COST.CAFE)
	var price := FACT._answer(FACT.COST.CAFE)
	if id == MARKET:
		m.reported = f.get("sangchul_reported",false) or price == 0
		m.jo = preload("res://systems/HouseReferral.gd")._met_jo() or _seen(TRIP.ARRIVAL) or _seen("arc_y5_house_referral")
		m.names = cafe.has("guarantor") and price == 3
		m.loss = EventManager.father_death_is_monotonic()
		m.used = f.get("sangchul_leveraged",false) or price == 2
		var ticket: String = str(FILM.choice_receipt(TRIP.ARRIVAL).get("trip_replies",""))
		m.loan = ticket[2] if TRIP.valid_ticket(ticket) else ""
		m.again = m.loan != "" and (f.get("jeongseon_first_visit",false) or f.get("month_end_venues",{}).get("jeongseon_casino",false))
	elif id == PEN:
		var market := _record(MARKET)
		m.used = market.get("used",false)
		m.loss = EventManager.father_death_is_monotonic()
		m.funeral = m.loss and FILM.choice_receipt("arc_father_passing").get("changwon",{}).get("met",false)
		m.told = not m.loss and FACT._answer(FACT.COST.TRUTH_FATHER) == 0
		m.box = FACT._week("arc_invest_guidance") in range(1,49)
		var owner := FILM.choice_receipt("arc_y5_house_referral")
		m.clean = not (m.used or FACT.VISITS.any_flag(["lent_account","was_compromised","fell_to_darkness",
			"used_sangchul_network_after","sangchul_used_fully","three_paths_daeun_signed"]) \
			or (owner.has("last_coin") and owner.get("choice_index") == 2))
	elif id == DOOR:
		m.box = _record(PEN).get("box",false)
		m.waited = answer() == 2
		m.home = ImageRegistry._housing_background_id(GameState.housing)
	return m


static func valid(m: Dictionary) -> bool:
	var id: Variant = m.get("id")
	if id not in WEEK or m.get("path") != "" or not m.get("reply") is String: return false
	if m.size() != BITS[id].size() + (3 if id == PEN else 4): return false
	for k in BITS[id]:
		if not m.get(k) is bool: return false
	if id == MARKET and (m.get("loan") not in ["","0","1","2"] or (m.again and m.loan == "")): return false
	if id == PEN and ((m.funeral and not m.loss) or (m.told and m.loss) or (m.used and m.clean)): return false
	if id == DOOR and m.get("home") not in FACT.HISTORY.HOMES: return false
	if m.reply == "": return true
	return m.reply in (["0","1","2","3","4"] if m.used else ["0","1","2","3"]) if id == PEN else m.reply in ["0","1"]


static func _code(m: Dictionary, i: int) -> int:
	# The unanswered choice is always last, even when the fourth line is hidden.
	if i == 2: return 3
	if i == 3 and m.used: return 4
	return i if i < 2 else 2


static func answer() -> int:
	var m := _record(PEN)
	return -1 if m.is_empty() else _code(m,int(m.reply))


static func settle(m: Dictionary, i: int, option: Dictionary) -> void:
	if m.id == MARKET and m.loan == "0": option.effects = {"money":50000}
	if m.id == PEN: option.flags = [MARKS[_code(m,i)]]


static func intermediate(_m: Dictionary, _n: int) -> bool:
	return false


static func page(m: Dictionary) -> Dictionary:
	if m.id == MARKET:
		var visit := range(5)+[5 if m.reported else 6]
		if m.jo: visit.append_array([7,8])
		visit.append(9)
		if m.names: visit.append(10)
		visit.append_array(range(11,18))
		if m.loss: visit.append(18)
		if m.used: visit.append(19)
		visit.append_array(range(20,24))
		visit.append_array(range(28,32) if m.loan == "" else [24,25+int(m.loan)])
		if m.again: visit.append(32)
		visit.append_array([33,34,36 if m.reported else 35,37,38,39,40])
		if m.loan != "": visit.append(41)
		return {"body":visit,"options":[42,44],"results":[[43],[45]]}
	if m.id == PEN:
		var pen := [46,47,48,51 if m.loss else (49 if m.told else 50)]
		if m.funeral: pen.append(52)
		var travel := range(99,107) if m.loss else range(80,83)+([83] if not m.told else [])+range(84,99)
		var options := [53,59,65]
		var replies := [[54,55,56,57 if m.box else 58],[60,61,62,63 if m.clean else 64],range(66,69)+travel]
		if m.used:
			options.append(69)
			replies.append(range(70,76))
		options.append(76)
		replies.append([77,78])
		return {"body":pen,"options":options,"results":replies}
	var door := [107,108,109]
	if m.waited: door.append(79)
	return {"body":door+[110,111,112 if m.box else 113,114],"options":[115,117],"results":[[116],[118]]}


static func line(n: int, lang: String) -> String:
	return WORDS.data["y5_2_%03d" % n][lang]


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in rows:
		var speaker := ""
		if n in [2,5,6,8,12,15,17,18,19,56,61,67,72,75,77,91,104]: speaker = "sangchul"
		elif n in [7,13,29,31,37,57,58,63,68,71,73]: speaker = "player"
		elif n in [25,26,27,28,30,32,33,35,36,38,40,41,43,45]: speaker = "oh"
		elif n in [49,86,88,90,92,95,98]: speaker = "father"
		elif n in [51,52,103,105]: speaker = "mother"
		pages.append(["eight",n,speaker])
		text.append(line(n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":"cafe","portrait":"","speaker":p[2],"insert":"","reveal":false,"detail":"","ambience":"cafe"}
	const PLACE := preload("res://systems/FamilyDoorStage.gd")
	if n == 2 or n in [49,50,51,52]:
		PLACE._remote(s,"sangchul" if n == 2 else ("mother" if n in [51,52] else "father"),"message" if n == 2 else "phone")
	elif n in range(21,46):
		PLACE._place(s,"seoul_neighborhood_market","convenience")
		s.participants.append("oh")
	elif n in [82,101]:
		PLACE._place(s,"ktx_window","ktx_rail")
	elif n in range(80,107):
		PLACE._place(s,"park_bench_day" if n >= 99 else "changwon_bath_bench","street")
		s.participants.append_array(["sangchul","mother" if n >= 99 else "father"])
		if s.speaker == "mother": s.portrait = "mother"
		if s.speaker == "father": s.portrait = "father_home"
		if s.speaker == "sangchul": s.portrait = "sangchul_normal_y3"
	elif n >= 107 or n == 79:
		if n in [114,116]: PLACE._place(s,m.home,"intentional_silence")
		else: PLACE._place(s,"street_day" if n == 118 else "street","street")
	elif n > 3:
		s.participants.append("sangchul")
		if n not in [20,46,47,78]: s.portrait = "sangchul_normal_y3"
	if s.portrait != "": s.portrait_role = "present"
	if s.speaker != "" and s.channel == "narration": s.channel = "in_person"
	return s


static func memory(note: bool) -> String:
	var code := answer()
	if code < 0: return ""
	var m := _record(PEN)
	var lang := LocaleManager.language
	if note and code < 3: return str(preload("res://locale/year_five_choices.json").data["far_coda_" + MARKS[code]][lang])
	var rows := []
	match code:
		0: rows = [54,55]
		1: rows = [61,63 if m.clean else 64]
		2: rows = [79] if _seen(DOOR) else [78]
		3: rows = [106 if m.loss else 98] if note else [68]
		4: rows = [74,75] if note else [69,71]
	return passage(rows,lang).text
