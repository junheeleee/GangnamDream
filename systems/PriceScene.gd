extends RefCounted
## The cafe, the reply at the bath and the end of the year are three
## separate memories. Never reconstruct a conversation from an ending flag.
const Y := preload("res://systems/YearThreeFilm.gd")
const I := preload("res://systems/ImgaScene.gd")
const S := preload("res://systems/ShovelScene.gd")
const STAGE := preload("res://systems/PriceStage.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const BATH := Y.TRUTH_FATHER
const CLOSE := "arc_year3_close"
const BITS := ["knock","ward","shoes","envelope","pepper","friday"]
# Cafe answer first, then how much was told in Changwon.
const BENCH := [[133,134,134],[135,136,136],[137,138,138],[139,139,139],[140,141,141],[142,142,142]]


static func owns(id: String) -> bool:
	return id in Y.ALL_COSTS or id in [BATH,CLOSE]


static func memory() -> Dictionary:
	var cafe := Y.ALL_COSTS.find(Y._cafe_cost())
	var meeting: Dictionary = FILM.choice_receipt(I.CAFE).get("guarantor",{}) if cafe >= 0 else {}
	var ward := FILM.choice_receipt(I.DOOR.WARD)
	var phone := FILM.choice_receipt(I.DOOR.PHONE)
	return {"cafe":cafe,"ward":meeting.get("ward",false),"shoes":meeting.get("shoes",false),
		"envelope":meeting.get("envelope",false),"pepper":FILM.read("arc_y2_twenty_menu"),
		"friday":GameState.flags.get("autumn_guest_seen",false),
		"knock":ward.has("family_door") and ward.get("choice_index") == 3 \
			and phone.has("family_door") and phone.get("choice_index") == 0}


static func valid(id: String, week: int, m: Dictionary) -> bool:
	if m.size() != BITS.size()+3 or m.get("cafe") not in [-1,0,1,2,3,4,5]: return false
	for bit in BITS:
		if not m.get(bit) is bool: return false
	if id == BATH: return week in Y.TRUTH_WEEKS and m.path in ["0","1"]
	if m.path != "": return false
	if id == CLOSE: return week == 144
	return week in Y.COST_WEEKS and m.cafe >= 0 and id == Y.ALL_COSTS[m.cafe]


static func _cost(m: Dictionary) -> Array:
	match m.cafe:
		0: return range(0,11)
		1: return range(11,22)
		2:
			var shop := 31 if m.friday else (32 if m.shoes else 33)
			return range(22,29) + ([29] if m.pepper else []) + [30,shop,34,35,36]
		3: return range(37,48)
		4: return [48,49,50] + ([51] if m.ward else [52,53]) + range(54,58)
		5: return range(58,63)
	return []


static func _bath_result(m: Dictionary, answer: int) -> Array:
	var rows := []
	match answer:
		0:
			rows = [86,87,88]
			if m.envelope: rows.append(89)
			if m.ward: rows.append(90)
			rows.append_array(range(91,96))
		1:
			match m.cafe:
				3: rows = [100,101,102]
				4,5: rows = [97,98,103,104,105]
				_: rows = [97,98,99,101,102]
			rows.append_array(range(106,112))
		2: rows = [113,114]
	rows.append_array(range(115,122))
	if m.cafe == 3: rows.append(122)
	rows.append_array([[123,124,125],[126],[127]][answer])
	rows.append_array(range(128,133))
	if m.cafe >= 0: rows.append(BENCH[m.cafe][answer])
	return rows + range(143,147)


static func page(id: String, m: Dictionary) -> Dictionary:
	if id == BATH:
		if m.path == "":
			return S.page(range(63,69) + [69 if m.knock else 70,71,72],[73,75])
		if m.path not in ["0","1"]: return {}
		var rows := [74 if m.path == "0" else 76] + range(77,85)
		if m.cafe < 0:
			var quiet := S.page(rows,[-1],[_bath_result(m,2)])
			quiet.terminal = 2
			return quiet
		return S.page(rows,[85,96,112],[_bath_result(m,0),_bath_result(m,1),_bath_result(m,2)])
	if m.path != "": return {}
	if id == CLOSE:
		var common := range(157,164)
		return S.page(range(147,151),[151,153,155],[[152]+common,[154]+common,[156]+common])
	if m.cafe < 0 or id != Y.ALL_COSTS[m.cafe]: return {}
	var cost := _cost(m)
	var last: int = cost.pop_back()
	return S.page(cost,[-1],[[last]])


static func settle(id: String, ch: Dictionary) -> void:
	# Only a confirmed answer is charged. Prompts and replay have no effects.
	ch.erase("choice_kind")
	if not ch.has("effects"): ch.effects = {}
	ch.erase("result_paragraph_backgrounds")
	if id == BATH:
		ch.effects = {"money":-106000-18000}
	elif id == Y.COST_LEVERAGED:
		var referral: Dictionary = DataRegistry.find_event("arc_y3_cost_of_knowing").choices[0]
		ch.effects = referral.effects.duplicate()
		ch.flags = referral.flags.duplicate()
		ch.deferred_follow_up = referral.deferred_follow_up
		ch.deferred_delay = referral.deferred_delay
