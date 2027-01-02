extends RefCounted
const WORDS := preload("res://locale/house_owner.json")
const STAGE := preload("res://systems/FamilyDoorStage.gd")
const FEES := {"120":1_200_000,"220":2_200_000,"floor":1_800_000,"loss":5_000_000,"may":6_000_000}


static func line(n: int, lang: String) -> String:
	if n == -1: return DataRegistry.find_event("arc_y3_shovel_news").choices[0].text
	return WORDS.data["y5_3_%03d" % n][lang]


static func _view(rows: Array, options: Array, results: Array) -> Dictionary:
	return {"body":rows,"options":options,"results":results}


static func page(m: Dictionary) -> Dictionary:
	match m.id:
		"arc_y5_owner_window":
			if m.path != "": return {}
			if m.route == "warned": return _view(range(74,92),[92,94],[[93],[95]])
			var texts := range(54,58)+[59 if m.lent else 58]+range(60,64)+[64 if m.lent else 65]
			return _view(texts,[66,70],[range(67,70),range(71,74)])
		"arc_y5_owner_call":
			if m.path != "": return {}
			var visit := range(123,127)+[127 if m.cash=="6000000" else 128]+range(129,135)
			return _view(range(113,122),[122,135],[visit,range(136,139)])
		"arc_y5_owner_visit": return _visit(m)
		"arc_y5_owner_book": return _book(m)
		"arc_y5_owner_door":
			if m.path == "": return _door(m)
	return {}


static func _visit(m: Dictionary) -> Dictionary:
	var paid: bool = m.route == "paid"
	if m.path == "":
		var rows := [139,141,142] if paid else range(96,113)+[139,140]
		rows.append_array(range(143,149))
		rows.append_array([150] if paid else [149,151])
		return _view(rows+range(152,160),[160,162],[[],[]])
	var answer := [161] if m.path == "0" else [163,165 if paid else 164]
	var room := range(166,171)+[172 if paid else 171,174 if m.lent else 173]
	return _view(answer+room,[175,179],[range(176,179)+range(182,186),range(180,186)])


static func _ledger(m: Dictionary) -> Array:
	var rows := range(186,191)
	if "floor" in m.fees: rows.append(191)
	rows.append_array(range(192,205))
	if not m.fees.is_empty(): rows.append(205)
	rows.append_array(range(206,209))
	if m.cards: rows.append(209)
	if m.fees.is_empty():
		rows.append(217)
	else:
		rows.append(210)
		for fee in m.fees: rows.append({"220":211,"120":212,"floor":213,"loss":214,"may":215}[fee])
		rows.append(216)
	return rows+range(218,225)


static func _book(m: Dictionary) -> Dictionary:
	var notebook := 248 if m.fees.is_empty() else 247
	if m.route == "warned":
		if m.path != "": return {}
		var hall := range(225,230)+[230 if m.station=="account" else 231]+range(232,245)
		var show := [246,notebook]
		if m.recorded: show.append(249)
		return _view(hall,[245,256],[show+range(250,256),[257,258]])
	var funded: bool = m.cash == "30000000"
	if m.path != "":
		if m.path != "1" or not funded: return {}
		var cost := range(309,315)
		if "220" in m.fees: cost.append(315)
		elif "120" in m.fees: cost.append(316)
		return _view(cost+range(317,322),[322,324],[[323],[325]])
	var body := _ledger(m)+range(259,269)+[270 if m.route=="paid" else 269]+range(271,276)
	body.append_array({"daeun":[276],"shared":[277,279],"away":[278,279],"friend":[280],"":[]}[m.partner])
	if m.search != "": body.append(281 if m.search=="hill" else 282)
	body.append(283)
	var police := [288,289,{"account":290,"video":291,"first":292}[m.station],293,notebook]+range(294,309)
	var name := range(326,333)+[333 if m.bath else 334]+range(335,339)
	var leave := range(339,346)+([346] if m.used else [])+[347]
	if funded: return _view(body,[284,285,286,287],[police,[],name,leave])
	return _view(body,[284,286,287],[police,name,leave])


static func outstanding(m: Dictionary) -> int:
	var sum := 0
	for key in m.fees: sum += int(FEES[key])
	return maxi(0,sum-int(m.returned))


static func _door(m: Dictionary) -> Dictionary:
	match m.ending:
		"police":
			var rows := [348,349,351 if m.route=="warned" else 350]
			if not m.fees.is_empty(): rows.append(352 if int(m.cash)>=outstanding(m) else 353)
			# The question about his name has no alternate answer.
			return _view(rows+range(354,362),[-1],[[362,363]])
		"buy": return _view(range(364,373),[373,377],[range(374,377),[378]])
		"name":
			var rows := range(379,385)
			if m.partner != "": rows.append({"daeun":385,"shared":386,"away":387,"friend":388}[m.partner])
			return _view(rows,[389,395],[range(390,395),[396]])
		"gone": return _view(range(397,403),[403,405],[[404],[406]])
	return {}


static func passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in rows:
		var speaker := ""
		if n in [56,57,58,59,63,64,67,68,71,72,77,81,84,86,88,91,93,95,98,100,103,106,108,111,149,150,154,157,161,170,171,172,173,174,176,180,185,233,235,239,251,265,267,269,270,272,275,295,297,300,302,304,307,337,343,345,367,369,372,375]:
			speaker = "hajin"
		elif n in [190,193,195,197,199,201,204,205,219,224,311,314,319,328,330,332,335,356,358,360]:
			speaker = "jo"
		elif n in [61,82,87,89,102,104,124,130,134,148,153,155,168,177,181,192,196,198,200,203,207,218,220,253,263,268,271,312,318,341,344,357,362,368,370,393,406]:
			speaker = "player"
		elif n in [276,279,281,282]:
			speaker = "daeun" if n==276 else ("jiyeon" if n==279 else "jaehyuk")
		pages.append(["house_owner",n,speaker])
		text.append(line(n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"in_person" if p[2]!="" else "narration","participants":["player"],
		"portrait_role":"none","background":m.home,"portrait":"","speaker":p[2],"insert":"",
		"reveal":false,"detail":"","ambience":"room" if m.home=="goshiwon_room" else "apartment"}
	if n<74:
		STAGE._remote(s,"hajin","message")
	elif n<96 or (n>=364 and n<379):
		STAGE._place(s,"restaurant","hoesik")
	elif n>=113 and n<=138:
		if n==125: STAGE._place(s,"ktx_changwon_winter_night_w188","ktx_rail")
		elif n>=126 and n<=134: STAGE._place(s,"apartment","oneroom")
		elif n>=116 and n<=136: s.channel = "phone"
	elif n<186:
		STAGE._place(s,"apartment","oneroom")
		if n>=184: STAGE._remote(s,"hajin","phone",n==184)
	elif n<=224 or (n>=309 and n<=319) or (n>=326 and n<=335):
		STAGE._place(s,"meeting","office")
	elif n<=258 or (n>=288 and n<=308) or (n>=348 and n<=363):
		STAGE._place(s,"police_evidence_reception","office")
	elif n<=275 or (n>=320 and n<=325) or (n>=336 and n<=338):
		STAGE._place(s,"street","street")
	elif n==278 or (n==279 and m.partner=="away"):
		STAGE._remote(s,"jiyeon","phone")
	elif n in [281,282]: STAGE._remote(s,"jaehyuk","phone")
	elif n>=339 and n<=345: STAGE._remote(s,"hajin","phone")
	elif n>=381 and n<=384: s.channel = "phone"
	elif n>=390 and n<=394: STAGE._place(s,"apartment","oneroom")
	elif n>=397: STAGE._place(s,"goshiwon_hallway","room")
	if p[2]!="" and not s.participants.has(p[2]): s.participants.append(p[2])
	return s
