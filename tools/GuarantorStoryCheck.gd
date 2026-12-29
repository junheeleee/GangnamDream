extends Node
## Walk the authored lines, including all forks unavailable in a single campaign.
const S := preload("res://systems/ShovelScene.gd")
var touched := {}
var passed := true


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _check(value: bool, label: String) -> void:
	if not value and passed:
		push_error(label)
	passed = passed and value


func _visit(p: Dictionary) -> void:
	_check(not p.rows.is_empty(), "Empty page")
	_check(p.endings.is_empty() or p.endings.size() == p.options.size(), "Choice/result mismatch")
	for block in [p.rows,p.options] + p.endings:
		for n in block:
			touched[n] = true


func _shovel() -> void:
	for roster in [0,1,2]:
		for bits in 128:
			var m := {"roster":roster,"sent":bool(bits & 1),"friend":bool(bits & 2),"train":bool(bits & 4),
				"map":bool(bits & 8),"shoes":bool(bits & 16),"casino":bool(bits & 32),
				"asked":bool(bits & 64),"answered":(1 if bits & 32 else 0) if bits & 4 else -1}
			var call := S.search(m,"")
			_visit(call)
			_check(call.rows.has(6) == (roster == 2) and call.rows.has(7) == (roster == 1), "Roster")
			_check(call.rows.has(8) == (roster == 2 or m.asked), "Lounge")
			for answer in ["0","1","2"]:
				var room := S.search(m,answer)
				_visit(room)
				_check(room.rows.slice(-4) == [32,33,34,35], "Spring memory before decision")
				_check(room.options.has(43) == (roster == 2), "Evidence")
				_check(room.endings[1][0] == (39 if m.sent else 40), "Paid")
				_check(room.endings.back().has(50) == m.train and room.endings.back().has(51) == m.friend, "Scarf or Hyunsu")
				var mountain := S.encounter(m,false,answer)
				_visit(mountain)
				_check(mountain.endings[0][4] == 144 and mountain.endings[1].has(163) == m.shoes, "Friday or shop")
			_visit(S.encounter(m,false,""))
			var evidence := S.encounter(m,true,"")
			_check(evidence.is_empty() == (roster != 2), "Meeting without evidence")
			if roster == 2:
				_visit(evidence)
				_check(evidence.endings[0][2] == 145, "Saturday")
				_check(evidence.endings[1].slice(0,7) == [139,108,109,110,111,112 if m.casino else 113,114], "Payment")
			var news := S.arrest(m.train,m.friend)
			_visit(news)
			_check(news.rows.has(174) == m.friend and news.options.is_empty() != m.train, "Arrest")
	for counter in [0,1,2]:
		for heard in [false,true]:
			_visit(S.guarantee(counter,"",heard))
			for reply in ["0","1"]:
				var last := S.guarantee(counter,reply,heard)
				_visit(last)
				_check(last.rows.slice(-5) == [197,232 if counter == 2 else 198,199,200,201], "Office")
				for result in last.endings:
					_check(result.back() == (214 if heard else 221), "Already heard")
	_check(touched.size() == 233, "Shovel coverage")
	for i in 233:
		for language in ["ko","en","ja","zh-CN","zh-TW"]:
			_check(touched.has(i) and not S.line(i,language).is_empty(), "Missing shovel line %s" % i)


const I := preload("res://systems/ImgaScene.gd")


func _imga() -> void:
	touched.clear()
	for bits in 1024:
		var m := {"december":23 + bits % 3}
		var keys := ["ward","stain","card","favor","waived","casino","shoes","envelope","coffee","requested"]
		for j in keys.size():
			m[keys[j]] = bool(bits & (1 << j))
		var call := I.phone(m)
		_visit(call)
		_check(call.rows.front() == (7 if m.requested else 0) and call.endings[0][0] == m.december, "Phone")
		_check(call.endings[1].has(32) == m.ward, "Ward")
		var proof := I.seven(m)
		_visit(proof)
		_check(proof.rows.has(40) == m.stain and proof.rows.has(44) == m.card, "Seven")
		var room := I.chair(m)
		_visit(room)
		_check(room.rows.has(66) == m.favor, "Favor")
		var cafe := I.cafe(m,"")
		_visit(cafe)
		_check(cafe.options.has(87) == m.card and cafe.rows.has(80) == m.card, "Card")
		for j in 4:
			_check(cafe.rows.has(82+j) == [m.waived,m.casino,m.ward,m.envelope][j], "Back page")
		for first in (["0","1"] if m.card else [""]):
			for route in ["","1","2","0","11","21"]:
				var view := I.cafe(m,first+route)
				_visit(view)
				if route not in ["0","11","21"]: continue
				var rows: Array = view.rows
				_check(rows.has(127) == m.favor and rows.has(150) == m.shoes, "Office or shoes")
				var pauses := rows.filter(func(n):return n in [131,132,133])
				_check(pauses == ([[ ],[132],[133],[131]][int(m.waived) + int(m.casino)*2]), "Pause")
				_check(rows.has(140) == not (m.waived or m.casino or m.ward or m.envelope), "Coffee only")
				for j in 4:
					var end: Array = view.endings[j]
					_check(end.has(160) == (m.coffee and j == 0) and end.has(197) == m.coffee
						and end.has(198) == m.coffee, "Coffee box")
					_check(end.slice(end.find(201)) == ([201,205] if j == 2 else [201,202,203,204]),
						"Phone call before the bath")
					_check(end.has(183) == (j == 3) and end.has(184) == (j == 3), "Account number")
					if j == 3:
						_check(end.slice(5,8) == [183,184,194], "Account number before evening")
		var bury := I.leave(m,true)
		var walk := I.leave(m,false)
		_visit(S.page(bury,[]))
		_visit(S.page(walk,[]))
		_check(bury.slice(1,7) == [185,186,187,188,189,194] and bury.slice(-2) == [201,205], "Buried")
		_check(walk.slice(-6) == [201,206,190,191,192,193], "Next day")
	_check(touched.size() == 207, "Imga coverage")
	for i in 207:
		for language in ["ko","en","ja","zh-CN","zh-TW"]:
			_check(touched.has(i) and not I.line(i,language).is_empty(), "Imga %s" % i)


func _blocking() -> void:
	const T := preload("res://systems/GuarantorStage.gd")
	for pair in [[147,"jaehyuk"],[152,"friend_mother"],[109,"player"],[117,"player"]]:
		_check(T.passage([pair[0]],"ko",false).pages[0][2] == pair[1], "Shovel speaker %d" % pair[0])
	_check(T.passage([129],"ko",true).pages[0][2] == "player", "Who turned the notebook")
	for pair in [[183,"sangchul"],[187,"sangchul"],[188,"player"],[200,"father"],
			[202,"player"],[203,"father"],[204,"player"],[205,"player"],[206,"player"]]:
		_check(T.passage([pair[0]],"ko",true).pages[0][2] == pair[1], "Imga speaker %d" % pair[0])
	_check(T.passage([194,195,196],"ko",true).pages.size() == 2, "Evening title and location")
	for home in preload("res://systems/FamilyDoorHistory.gd").HOMES:
		for n in [71,117,190,193]:
			var shot := T.cut(["imga",n,""],home)
			var place: String = "street_day" if n == 117 else (ImageRegistry.night_home_background(home) if n == 71 else home)
			_check(shot.background == place and shot.portrait == "" and not shot.participants.has("sangchul"),
				"Carried the meeting into a different place at %d" % n)
		for n in [183,184]:
			var cafe := T.cut(["imga",n,""],home)
			_check(cafe.background == "cafe" and cafe.participants.has("sangchul"), "Account at cafe")
		_check(T.cut(["imga",198,""],home).channel == "narration", "Box before call")
		_check(T.cut(["imga",199,""],home).state == "incoming", "Incoming father call")
		_check(T.cut(["imga",203,"father"],home).state == "connected", "Father on the line")
		_check(T.cut(["imga",70,""],home).portrait != "" and T.cut(["imga",73,"sangchul"],home).portrait != "",
			"Lost office before leaving")
		_check(T.cut(["shovel",52,"hyunsu"],home).portrait == "hyunsu_normal_y3", "Hyunsu at the door")
		_check(T.cut(["shovel",232,""],home).channel == "narration", "A thought cannot be a received text")


const P := preload("res://systems/PriceScene.gd")


func _price() -> void:
	touched.clear()
	for cafe in range(-1,6):
		for bits in 64:
			var m := {"cafe":cafe,"path":"","home":"goshiwon_room"}
			var keys := ["ward","knock","shoes","friday","envelope","pepper"]
			for j in keys.size():
				m[keys[j]] = bool(bits & (1 << j))
			if cafe >= 0:
				var cost := P.page(P.Y.ALL_COSTS[cafe],m)
				_visit(cost)
				_check(cost.rows.front() == [0,11,22,37,48,58][cafe] and cost.options == [-1]
					and cost.endings == [[[10,21,36,47,57,62][cafe]]], "Cost ending %d" % cafe)
				if cafe == 2:
					var caller: Array = cost.rows.filter(func(n):return n in [31,32,33])
					_check(cost.rows.has(29) == m.pepper and caller == [31 if m.friday else (32 if m.shoes else 33)],
						"Which shop knows the name")
				if cafe == 4:
					_check(cost.rows.has(51) == m.ward and cost.rows.has(52) != m.ward and cost.rows.has(53) != m.ward,
						"Note in the box")
			else:
				for id in P.Y.ALL_COSTS:
					_check(P.page(id,m).is_empty(), "No cafe, no cost")
			var close := P.page(P.CLOSE,m)
			_visit(close)
			_check(close.rows == [147,148,149,150] and close.options == [151,153,155], "Notebook")
			for j in 3:
				_check(close.endings[j] == [152+2*j]+range(157,164), "Slipping hand")
			var door := P.page(P.BATH,m)
			_visit(door)
			_check(door.rows.has(69) == m.knock and door.rows.has(70) != m.knock and door.options == [73,75], "Knock")
			for path in ["0","1"]:
				m.path = path
				var bath := P.page(P.BATH,m)
				_visit(bath)
				_check(bath.rows == [74 if path == "0" else 76]+range(77,85), "Bath entrance")
				if cafe < 0:
					_check(bath.options == [-1] and bath.get("terminal") == 2
						and bath.endings == [[113,114]+range(115,122)+[127]+range(128,133)+range(143,147)],
						"No cafe, no confession or bench variant")
					continue
				_check(bath.options == [85,96,112], "Bath choices")
				_check(bath.endings[0].has(89) == m.envelope and bath.endings[0].has(90) == m.ward,
					"How he helped")
				var half: Array = bath.endings[1]
				_check(half.has(99) == (cafe < 3) and half.has(100) == (cafe == 3) and half.has(103) == (cafe > 3),
					"Half the truth")
				for answer in 3:
					var end: Array = bath.endings[answer]
					var pair: Array = end.filter(func(n):return n >= 133 and n <= 142)
					var expected: int = [[133,135,137,139,140,142],[134,136,138,139,141,142]][int(answer != 0)][cafe]
					_check(end.has(122) == (cafe == 3) and end.has([123,126,127][answer]), "Father's reply")
					_check(pair == [expected] and end.slice(-6) == [132,expected,143,144,145,146],
						"Bench cafe=%d answer=%d" % [cafe,answer])
	touched.erase(-1) # Automatic advance, no text.
	_check(touched.size() == 164, "Price coverage")
	_price_stage()


func _price_stage() -> void:
	var omit := {"ko":" 상철.", "en":" Sangchul.", "ja":"サンチョル。", "zh-CN":"相哲。", "zh-TW":"相哲。"}
	for lang in omit:
		var book := P.STAGE.passage(range(164),lang,{"cafe":0})
		var paragraphs: PackedStringArray = book.text.split("\n\n")
		_check(paragraphs.size() == 153 and book.pages.size() == paragraphs.size(), "Title and location %s" % lang)
		for i in 164:
			var line := P.STAGE.line(i,lang)
			_check(touched.has(i) and not line.is_empty() and book.text.contains(line), "Price %s %d" % [lang,i])
			_check(line.contains("{full_name}") == (i in [26,33]), "Market name %s %d" % [lang,i])
		var absent := P.STAGE.passage([150],lang,{"cafe":-1})
		var names := P.STAGE.line(150,lang)
		_check(names.contains(omit[lang]) and absent.text == names.replace(omit[lang],""), "Year-end names %s" % lang)
	for pair in [[13,"mother"],[17,"player"],[40,"father"],[69,"player"],[93,"father"],[100,"player"],
			[104,"father"],[109,"player"],[124,"player"],[126,"father"],[133,"mother"],[135,""],[139,""],[145,"player"]]:
		var one := P.STAGE.passage([pair[0]],"ko",{"cafe":0})
		_check(one.pages == [["price",pair[0],pair[1]]], "Price speaker %d" % pair[0])
	for home in preload("res://systems/FamilyDoorHistory.gd").HOMES:
		for n in range(77,129):
			var bath := P.STAGE.cut(["price",n,"father"],home)
			_check(bath.background == "changwon_bath_tiles" and bath.ambience == "jjimjilbang"
				and bath.portrait == "" and bath.insert == "" and not bath.participants.has("mother"), "Bath %d" % n)
		for n in range(129,143):
			var bench := P.STAGE.cut(["price",n,""],home)
			_check(bench.background == "changwon_bath_bench" and bench.participants.has("mother"), "Bench %d" % n)
		_check(P.STAGE.cut(["price",143,""],home).background == "changwon_family_stairwell", "Goodbye")
		_check(P.STAGE.cut(["price",19,""],home).channel == "narration"
			and P.STAGE.cut(["price",21,"mother"],home).channel == "message"
			and P.STAGE.cut(["price",30,""],home).state == "incoming"
			and P.STAGE.cut(["price",40,"father"],home).background == home, "Calls at home")
		for n in range(147,164):
			var night := P.STAGE.cut(["price",n,""],home)
			_check(night.background == ImageRegistry.night_home_background(home) and night.participants == ["player"]
				and night.insert == ("y3_slipping_hand" if n >= 161 else "") and night.reveal == (n == 161),
				"Year-end cut %s %d" % [home,n])


func _run() -> void:
	_blocking()
	_shovel()
	_imga()
	_price()
	if passed:
		print("GUARANTOR_GRAPH_OK shovel=233 imga=207 combinations=1024 languages=5 price=164")
	get_tree().quit(0 if passed else 1)
