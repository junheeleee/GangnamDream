extends RefCounted
## The May receipt is the entry ticket. Never infer an introduction from
## a later bank balance or turn a missing old choice into a refusal.
const MAY := preload("res://systems/HouseReferral.gd")
const FILM := MAY.FILM
const FACT := MAY.FACT
const SHOVEL := preload("res://systems/ShovelScene.gd")
const PAGES := preload("res://systems/HouseOwnerPages.gd")
const AUG := "arc_y5_owner_window"
const CALL := "arc_y5_owner_call"
const VISIT := "arc_y5_owner_visit"
const BOOK := "arc_y5_owner_book"
const DOOR := "arc_y5_owner_door"
const WEEK := {AUG:221,CALL:226,VISIT:227,BOOK:231,DOOR:235}
const PRICE := 30_000_000

const BITS := {AUG:["lent"],CALL:[],VISIT:["lent"],BOOK:["cards","used","bath"],DOOR:[]}


static func _receipt(id: String) -> Dictionary:
	var r := FILM.choice_receipt(id)
	var m: Variant = r.get("last_coin")
	if not m is Dictionary or m.get("id") != id or m.get("reply","") == "": return {}
	if id == MAY.ID:
		if r.get("turn") != MAY.WEEK or not MAY.valid(m): return {}
		if int(m.reply if m.path == "" else m.path) != r.get("choice_index"): return {}
	elif r.get("turn") != WEEK[id] or not valid(m) or index(m) != r.get("choice_index"):
		return {}
	return m


static func _route() -> String:
	var may := _receipt(MAY.ID)
	if may.is_empty(): return ""
	if may.path == "": return "paid"
	return "warned" if may.reply == "1" else "unpaid"


static func due() -> String:
	if GameState.turn not in WEEK.values(): return ""
	var id := preload("res://systems/StoryScheduler.gd").pick("house_owner",GameState.turn,GameState.flags)
	if id == "" or not FILM.choice_receipt(id).is_empty() or MAY.VISITS.when(id) > 0: return ""
	var route := _route()
	if route == "": return ""
	match id:
		AUG: return id if route != "paid" else ""
		CALL: return id if route == "paid" else ""
		VISIT:
			if route == "paid": return id if _receipt(CALL).get("reply") == "0" else ""
			return id if route == "unpaid" and _receipt(AUG).get("route") == route else ""
		BOOK:
			if _receipt(AUG if route == "warned" else VISIT).get("route") != route: return ""
		DOOR:
			if _ending(route) == "": return ""
	return id


static func _ending(route: String) -> String:
	if route == "paid" and _receipt(CALL).get("reply") == "1": return "gone"
	var m := _receipt(BOOK)
	if m.get("route") != route: return ""
	if route == "warned": return "police" if m.reply == "0" else ""
	return ["police","buy","name","gone"][index(m)]


static func _partner() -> String:
	if FACT.VISITS.daeun_live(): return "daeun"
	if FACT.VISITS.exam_couple() or FACT.VISITS.jiyeon_status() == "together":
		return "shared" if GameState.uses_jiyeon_shared_home_presentation() else "away"
	if GameState.flags.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false): return "friend"
	return ""


static func _fees(route: String) -> Array:
	var fees := []
	match FACT._answer("arc_y2_fee_price"):
		0: fees.append("120")
		1: fees.append("220")
	for id in MAY.THREE.DAY_IDS[153]:
		var sat := FILM.choice_receipt(id)
		if sat.has("three_paths") and sat.get("choice_index") == 2:
			fees.append("floor")
			break
	var loss := FILM.choice_receipt("arc_father_passing")
	if (loss.has("changwon") and loss.get("choice_index") == 1) or FACT._answer("arc_father_passing_deal_morning") == 0:
		fees.append("loss")
	if route == "paid": fees.append("may")
	return fees


static func _station() -> String:
	if FACT._answer(FILM.LOCKER.OFFER) == 1 or GameState.flags.get("lent_account",false): return "account"
	if FILM.LOCKER.turned_back() and FILM._december_record(47,FILM.DECEMBER_CALLBACKS.refused) >= 0: return "video"
	return "first"


static func _search() -> String:
	var counter := FILM.choice_receipt(SHOVEL.COUNTER)
	if not counter.has("guarantor") or counter.get("choice_index") != 0: return ""
	return "stall" if counter.guarantor.get("evidence",false) else "hill"


static func _cash(limit: int) -> int:
	return clampi(floori(GameState.money),0,limit)


static func stamp(id: String) -> Dictionary:
	var route := _route()
	var m := {"id":id,"route":route,"home":ImageRegistry._housing_background_id(GameState.housing),"path":"","reply":""}
	match id:
		AUG,VISIT: m.lent = preload("res://systems/FirstDay.gd").lent_to_hajin()
		CALL: m.cash = str(_cash(MAY.FEE))
		BOOK:
			m.cash = str(_cash(PRICE))
			m.recorded = _receipt(MAY.ID).get("path") == "1"
			m.partner = _partner()
			m.search = _search()
			m.station = _station()
			m.fees = _fees(route)
			m.used = FACT._answer(FACT.COST.CAFE) == 2 or GameState.flags.get("sangchul_leveraged",false)
			m.bath = FILM.choice_receipt(FACT.COST.TRUTH_FATHER).has("guarantor")
			m.cards = int(GameState.flags.get("holdem_regulars",{}).get("hands",0)) >= 3
		DOOR:
			m.ending = _ending(route)
			m.partner = _partner()
			# The envelope paid to Hajin's father in September is not
			# withdrawn again at the police station in November.
			var returned := _receipt(CALL)
			m.returned = returned.cash if returned.get("reply") == "0" else "0"
			m.fees = _receipt(BOOK).get("fees",[]).duplicate()
			m.cash = str(_cash(PRICE))
	return m


static func _amount(value: Variant, limit: int) -> bool:
	return value is String and value.length() <= 8 and str(int(value)) == value and int(value) >= 0 and int(value) <= limit


static func valid(m: Dictionary) -> bool:
	var id: Variant = m.get("id")
	if not id is String or id not in WEEK or m.get("home") not in FACT.HISTORY.HOMES: return false
	if m.get("route") not in ["unpaid","paid","warned"] or m.get("path") not in ["","0","1"]: return false
	if m.get("reply") not in ["","0","1","2","3"]: return false
	for k in BITS[id]:
		if not m.get(k) is bool: return false
	match id:
		AUG:
			if m.size()!=6 or m.route=="paid": return false
		CALL:
			if m.size()!=6 or m.route!="paid" or not _amount(m.get("cash"),MAY.FEE): return false
		VISIT:
			if m.size()!=6 or m.route=="warned": return false
		BOOK,DOOR:
			if m.get("partner") not in ["","daeun","shared","away","friend"] or not _amount(m.get("cash"),PRICE): return false
			if not m.get("fees") is Array or m.fees.size()>4: return false
			var ordered := []
			for fee in PAGES.FEES:
				if fee in m.fees: ordered.append(fee)
			if ordered != m.fees or ("120" in ordered and "220" in ordered): return false
			if id == BOOK:
				if m.size()!=14 or not m.get("recorded") is bool or (m.route=="paid" and m.recorded): return false
				if m.get("search") not in ["","hill","stall"] or m.get("station") not in ["first","video","account"]: return false
			else:
				if m.size()!=10 or m.get("ending") not in ["police","buy","name","gone"]: return false
				if m.route=="warned" and m.ending!="police": return false
				if not _amount(m.get("returned"),MAY.FEE) or (m.route!="paid" and m.returned!="0"): return false
			if ("may" in ordered) != (m.route=="paid") and not (id==DOOR and m.ending=="gone" and ordered.is_empty()): return false
	var v := page(m)
	if v.is_empty(): return false
	return m.reply=="" or (int(m.reply)<v.options.size() and not intermediate(m,v.options[int(m.reply)]))


static func index(m: Dictionary) -> int:
	# Keep signing and leaving the choice to Hajin at slots 2 and 3
	# even when the 30 million won choice is absent.
	if m.id == BOOK and m.route != "warned":
		if m.path != "": return 1
		return int(page(m).options[int(m.reply)]) - 284
	return int(m.path if m.path != "" else m.reply)


static func intermediate(_m: Dictionary, n: int) -> bool:
	return n in [160,162,285]


static func line(n: int, lang: String) -> String:
	return PAGES.line(n,lang)


static func page(m: Dictionary) -> Dictionary:
	return PAGES.page(m)


static func passage(rows: Array, lang: String) -> Dictionary:
	return PAGES.passage(rows,lang)


static func cut(p: Array, m: Dictionary) -> Dictionary:
	return PAGES.cut(p,m)


static func settle(m: Dictionary, i: int, option: Dictionary) -> void:
	var n: int = page(m).options[i]
	match n:
		122: option.effects = {"money":-int(m.cash)}
		245,284: option.flags = ["owner_notebook_given"]
		322,324:
			option.effects = {"money":-PRICE}
			option.flags = ["owner_paid_for_release"]
			if n == 322: option.flags.append("owner_warned_next")
		286: option.flags = ["owner_signed_instead"]
		287:
			if m.used: option.effects = {"money":2_000_000}
		-1:
			var owed := PAGES.outstanding(m)
			option.effects = {"money":-mini(owed,int(m.cash))}
			if owed > int(m.cash): option.flags = ["owner_repayment_in_parts"]
		373,389: option.flags = ["owner_reported_late"]
		395: option.effects = {"money":-40_000}
