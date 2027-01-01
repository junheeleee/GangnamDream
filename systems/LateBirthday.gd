extends RefCounted
## One Sunday in March. The first prompt changes the next page only.
## The parcel and the answer at the table share a single receipt.
const ID := "arc_y5_late_birthday"
const WEEK := 203
const WORDS := preload("res://locale/late_birthday.json")
const FILM := preload("res://systems/YearOneFilm.gd")
const V := preload("res://systems/StoryVisits.gd")
const NIGHT := preload("res://systems/Door212.gd")
const SHOVEL := preload("res://systems/ShovelScene.gd")
const BUDGET := preload("res://systems/LivingBudget.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const HOME := preload("res://systems/FamilyDoor.gd")
const BITS := ["clinic","photo","gangnam","alive","hajin"]


static func due() -> bool:
	if GameState.turn != WEEK or not NIGHT._known(): return false
	if V.daeun_live() or V.exam_couple() or V.jiyeon_status() == "together": return false
	if V.any_flag(["hyunsu_passed","hyunsu_pass_news_seen"]) or GameState.cast.get("hyunsu",{}).get("stage") == "deployed": return false
	# Postponing a wedding must not start a second spring episode.
	for prior in [ID,"arc_y5_daeun_magnet","arc_daeun_wedding_prep",V.RETURN,V.WEDDING]:
		if FILM.choice_receipt(prior).has("last_coin"): return false
	if V.when(ID) > 0: return false
	return preload("res://systems/StoryScheduler.gd").pick("late_birthday",WEEK,GameState.flags) == ID


static func _clinic() -> bool:
	# A later visit alone can also leave the clinic flag.
	for route in ["","jiyeon"]:
		var night: Dictionary = FILM.choice_receipt(NIGHT.NIGHTS[route]).get("door212",{})
		if not night.get("friend",false): continue
		var path: String = night.get("path","")
		if path == "0kk" or path in ["10","20"]: return true
		if path in ["1","2"] and night.get("reply") == "0": return true
	return false


static func _visitor() -> String:
	if FILM.choice_receipt(SHOVEL.COUNTER).has("guarantor") and V.chose(SHOVEL.COUNTER) == 0: return "jaehyuk"
	if preload("res://systems/FirstDay.gd")._work() != "": return "warehouse"
	var f := GameState.flags
	var jobs: Array = [GameState.current_job.get("id","")]
	for row in f.get("career_decisions",{}).values(): jobs.append(row.get("job",""))
	var delivery := jobs.has("job_02")
	var shifts: Array = f.get(BUDGET.WORK,{}).values()
	for extras in f.get(BUDGET.COVER,{}).values(): shifts.append_array(extras)
	for shift in shifts:
		if shift.get("sorted",0) <= 0: continue
		var kind: String = shift.get("kind","")
		if kind == "delivery": delivery = true
		elif BUDGET.trade(kind) == "cover": return "warehouse"
	if delivery: return "delivery"
	for job in jobs:
		if job in ["office","job_03","job_04","job_06","job_07","job_08","job_09","job_10","job_14","job_15"]: return "office"
	return "manager"


static func stamp() -> Dictionary:
	var intro := V.chose("arc_intro_04_hyunsu")
	return {"id":ID,"home":ImageRegistry._housing_background_id(GameState.housing),"path":"","reply":"",
		"clinic":_clinic(),"photo":V.any_flag(["hyunsu_photo_by_goal","hyunsu_photo_by_door"]),
		"gangnam":intro == 1 or (intro < 0 and GameState.flags.get("declared_dream",false)),
		"alive":HOME.father_here(),"visitor":_visitor(),
		"hajin":FILM.choice_receipt("arc_y5_first_table").has("first_day")}


static func valid(m: Dictionary) -> bool:
	if m.size() != BITS.size()+5 or m.get("home") not in HOME.H.HOMES: return false
	for key in BITS:
		if not m.get(key) is bool: return false
	if m.get("visitor") not in ["jaehyuk","warehouse","delivery","office","manager"]: return false
	if m.get("path") not in ["","0","1"] or m.get("reply") not in ["","0","1","2"]: return false
	return m.path != "" or m.reply == ""


static func intermediate(m: Dictionary, _n: int) -> bool:
	return m.path == ""


static func page(m: Dictionary) -> Dictionary:
	if m.path == "":
		var opening := range(9)+[9 if m.clinic else 10,11,12]
		if m.photo: opening.append(13)
		return {"body":opening,"options":[14,16],"results":[]}
	var friend: bool = m.visitor == "jaehyuk"
	var rows := [15] if m.path == "0" else [17,18]
	if friend:
		rows.append_array(range(19,40))
	else:
		var guest := {"warehouse":47,"delivery":48,"office":49,"manager":50}
		rows.append_array([40,41,42,43 if m.alive else 44,45,46,guest[m.visitor],51])
	rows.append_array([52,53,54,56 if m.gangnam else 55,57])
	var end := range(72,77 if m.hajin else 75)
	return {"body":rows,"options":[58,64,70 if m.gangnam else 68],
		"results":[[59,60 if friend else 61,62,63]+end,[65,66 if friend else 67]+end,[71 if m.gangnam else 69]+end]}


static func settle(m: Dictionary, option: Dictionary) -> void:
	if m.visitor != "jaehyuk": option.effects = {"money":30000}


static func line(n: int, lang: String) -> String:
	return WORDS.data["y5_1a_%03d" % n][lang]


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in rows:
		var speaker := ""
		if n in [2,5,8,11,15,17,34,37,39,55,56,62,65,69,71,74]: speaker = "hyunsu"
		elif n in [22,25,27,29,31,36,38,60]: speaker = "jaehyuk"
		elif n in [4,6,24,26,28,30,73,76]: speaker = "player"
		elif n == 75: speaker = "hajin"
		pages.append(["late_birthday",n,speaker])
		text.append(line(n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player","hyunsu"],"portrait_role":"none",
		"background":m.home,"portrait":"","speaker":p[2],"insert":"","reveal":false,"detail":"","ambience":"apartment"}
	if n >= 21 and n <= 31:
		PLACE._remote(s,"jaehyuk","phone",n == 21)
	elif n in [75,76]:
		PLACE._remote(s,"hajin","message")
	else:
		if n >= 32 and m.visitor == "jaehyuk": s.participants.append("jaehyuk")
		if p[2] in ["hyunsu","jaehyuk"]:
			s.portrait = "hyunsu_accounting" if p[2] == "hyunsu" else "jaehyuk_normal_y5"
			s.portrait_role = "present"
			s.channel = "in_person"
	return s
