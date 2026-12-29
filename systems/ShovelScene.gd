extends RefCounted
## One source row per translated line. Path digits are saved choice indexes,
## never the position of an option after the ledger choice was hidden.
const WORDS := preload("res://locale/jaehyuk_shovel.json")
const FILM := preload("res://systems/YearOneFilm.gd")
const DEADLINE := preload("res://systems/DeadlineScene.gd")
const TRIP := preload("res://systems/JeongseonVisit.gd")
const HOME := preload("res://systems/FamilyDoorMemory.gd")
const APPROACH := "arc_y3_shovel_search"
const COUNTER := "arc_jaehyuk_04b_counter"
const PHOTO := "arc_jaehyuk_photo_in_dark"
const LETTER := "arc_jaehyuk_mirror_decision"
const REPORT := "arc_y3_shovel_news"
const ORDER := [APPROACH,COUNTER,PHOTO,REPORT,LETTER]


static func memory() -> Dictionary:
	var start := FILM.choice_receipt(DEADLINE.PITCH)
	var call := FILM.choice_receipt(DEADLINE.WARNING)
	var talk: Dictionary = start.get("deadline",{})
	var decision: Dictionary = call.get("deadline",{})
	var mother: Variant = GameState.cast.get("jaehyuk",{}).get("flags",{}).get("answered_mother")
	var train := HOME.received_scarf()
	var cup: Dictionary = GameState.flags.get("after_choice_v1",{}).get("cup",{})
	var arrival := FILM.choice_receipt(TRIP.ARRIVAL)
	var lunch := FILM.choice_receipt(DEADLINE.SUPPER)
	return {
		"answered":(1 if is_same(mother,true) else 0) if train else -1,
		"asked":str(talk.get("path","")).ends_with("1"),
		"train":train,"friend":decision.get("friend",false),
		"roster":int(call.get("choice_index",-1)),
		"sent":start.get("choice_index") == 0 or start.get("choice_index") == 1,
		"map":cup.get("week") == 50 and cup.get("pick") == 1 and cup.has("source_pick"),
		"shoes":lunch.has("deadline") and lunch.get("turn") == 104,
		"casino":TRIP.valid_ticket(str(arrival.get("trip_replies",""))),
	}


static func line(index: int, lang: String) -> String:
	return WORDS.data["y3_2_%03d" % index][lang]


# Every branch has the same shape: lines before the prompt, the choices on
# screen and what each answer reveals. Empty results advance to another prompt.
static func page(rows: Array, options: Array, endings: Array = []) -> Dictionary:
	return {"rows":rows,"options":options,"endings":endings}


static func search(m: Dictionary, reply: String) -> Dictionary:
	if reply.is_empty():
		var call := range(0,6)
		if m.roster == 2: call.append(6)
		if m.roster == 1: call.append(7)
		call.append(8 if m.roster == 2 or m.asked else 9)
		return page(call,[10,13,16])
	if reply not in ["0","1","2"]: return {}
	var room: Array = [[11,12],[14,15],range(17,21)][int(reply)]
	room.append_array([21,22])
	if m.answered >= 0:
		room.append(23 if m.answered == 1 else 24)
	# The memory of burying the shovel again is the clue, before any choice.
	room.append_array([25,26,27 if m.train else 28] + range(29,36))
	var bed := [49]
	if m.train: bed.append(50)
	bed.append_array([51,52] if m.friend else [53,54,55])
	var posts := [39 if m.sent else 40,41,42]
	var meeting := [44 if m.friend else 45,46,47]
	if m.roster != 2:
		return page(room,[36,38,48],[[37],posts,bed])
	return page(room,[36,38,43,48],[[37],posts,meeting,bed])


static func encounter(m: Dictionary, evidence: bool, reply: String) -> Dictionary:
	if evidence:
		if m.roster != 2 or not reply.is_empty(): return {}
		return page(range(120,135),[135,137 if m.sent else 138,140],_ledger(m,true))
	if reply.is_empty():
		var hill := [56,57,58]
		if m.map: hill.append(59)
		return page(hill + range(60,66),[66,71,76])
	if reply not in ["0","1","2"]: return {}
	var start: Array = [range(67,71),range(72,76),range(77,80)][int(reply)]
	return page(start + range(80,91) + [91 if m.sent else 92] + range(93,102),
		[102,106 if m.sent else 107,115],_ledger(m,false))


static func _ledger(m: Dictionary, evidence: bool) -> Array:
	var family := [136] if evidence else [103,104,105]
	family.append_array([143,145 if evidence else 144,146,147,148,150 if evidence else 149,151,152])
	family.append_array([156,157] if evidence else [153,154,155])
	family.append_array([158,159,160])
	var store := [161,162] + ([163,164] if m.shoes else [165]) + range(166,170)
	var payment := ([139] if evidence else []) + range(108,112) + [112 if m.casino else 113,114]
	var partnership := [141,142] if evidence else range(116,120)
	return [family,payment + store,partnership + store]


static func arrest(train: bool, posted: bool) -> Dictionary:
	var news := range(170,174)
	if posted: news.append(174)
	news.append_array([175,176])
	return page(news,[177,179],[[178],[180]]) if train else page(news,[])


static func guarantee(counter: int, reply: String, already_heard: bool) -> Dictionary:
	if reply.is_empty():
		if counter == 2: return page(range(222,228),[228,231])
		var text := [181,182]
		if counter == 1: text.append(183)
		text.append_array(range(184,189))
		if counter == 1: text.append(189)
		return page(text + [190,191,192],[193,196])
	if reply not in ["0","1"]: return {}
	var answer := []
	if reply == "0":
		answer = [229,230] if counter == 2 else [194,195]
	answer.append_array([197,232 if counter == 2 else 198,199,200,201])
	var end := [214] if already_heard else range(215,222)
	return page(answer,[202,208,212],[range(203,208)+end,range(209,212)+end,[213]+end])
