extends RefCounted
## The first reply determines whether Jo pays. On the other two routes,
## preserve the second decision separately for Hajin's visit in August.
const ID := "arc_y5_house_referral"
const WEEK := 209
const FEE := 6_000_000
const WORDS := preload("res://locale/house_referral.json")
const FILM := preload("res://systems/YearOneFilm.gd")
const FACT := preload("res://systems/ThreePathsFacts.gd")
const THREE := preload("res://systems/ThreePaths.gd")
const VISITS := preload("res://systems/StoryVisits.gd")


static func due() -> bool:
	if GameState.turn != WEEK or VISITS.when(ID) > 0 or not FILM.choice_receipt(ID).is_empty(): return false
	return preload("res://systems/StoryScheduler.gd").pick("house_referral",WEEK,GameState.flags) == ID


static func _met_jo() -> bool:
	if FACT._answer("arc_y2_fee_price") in [0,1]: return true
	for week in [153,177]:
		for id in THREE.DAY_IDS[week]:
			var row := FILM.choice_receipt(id)
			if row.get("three_paths",{}).get("broker") == "jo": return true
	var loss := FILM.choice_receipt("arc_father_passing")
	return (loss.has("changwon") and loss.get("choice_index") == 1) or FACT._answer("arc_father_passing_deal_morning") == 0


static func stamp() -> Dictionary:
	# The two early exits at the cafe never reach Sangchul's admission.
	var cafe := FILM.choice_receipt("arc_y3_imga_cafe")
	var heard: bool = cafe.has("guarantor") and FACT.HISTORY._index(cafe.get("choice_index"),4)
	return {"id":ID,"jo":_met_jo(),"heard":heard,"path":"","reply":""}


static func valid(m: Dictionary) -> bool:
	if m.size() != 5 or m.get("id") != ID or not m.get("jo") is bool or not m.get("heard") is bool: return false
	if m.get("path") == "": return m.get("reply") in ["","2"]
	return m.get("path") in ["0","1"] and m.get("reply") in ["","0","1"]


static func intermediate(m: Dictionary, n: int) -> bool:
	return m.path == "" and n in [18,23]


static func page(m: Dictionary) -> Dictionary:
	match m.path:
		"":
			var call := range(11)+[11 if m.jo else 12,13,14,15 if m.heard else 16,17]
			return {"body":call,"options":[18,23,31],"results":[[],[],range(32,39)]}
		"0","1":
			var answer := range(19,23) if m.path == "0" else range(24,31)
			return {"body":answer+[39,40,41],"options":[42,46],"results":[range(43,46),range(47,54)]}
	return {}


static func settle(m: Dictionary, i: int, option: Dictionary) -> void:
	if m.path == "" and i == 2: option.effects = {"money":FEE}


static func line(n: int, lang: String) -> String:
	return WORDS.data["y5_3_%03d" % n][lang]


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in rows:
		var speaker := ""
		if n in [2,4,6,17,21,29,33,36,43,49]: speaker = "hajin"
		elif n in [13,25,27]: speaker = "jo"
		elif n in [5,20,22,26,30,34,44,48,50,52]: speaker = "player"
		pages.append(["house_referral",n,speaker])
		text.append(line(n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func cut(p: Array, _m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player","hajin"],"portrait_role":"none",
		"background":"restaurant","portrait":"","speaker":p[2],"insert":"","reveal":false,"detail":"","ambience":"hoesik"}
	if n in [10,11,12,13,19,24,25,26,27]:
		preload("res://systems/FamilyDoorStage.gd")._remote(s,"jo","phone",n == 10)
	elif p[2] != "":
		s.channel = "in_person"
	return s
