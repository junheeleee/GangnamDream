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
					_check(end.has(160) == (m.coffee and j == 0) and end.has(197) == m.coffee, "Coffee box")
					_check(end.back() == (202 if j == 2 else 201), "Evening")
		var bury := I.leave(m,true)
		var walk := I.leave(m,false)
		_visit(S.page(bury,[]))
		_visit(S.page(walk,[]))
		_check(bury[1] == 184 and bury.back() == 202 and walk.slice(-5)==[203,189,190,191,192], "Next day")
	_check(touched.size() == 204, "Imga coverage")
	for i in 204:
		for language in ["ko","en","ja","zh-CN","zh-TW"]:
			_check(touched.has(i) and not I.line(i,language).is_empty(), "Imga %s" % i)


func _blocking() -> void:
	const T := preload("res://systems/GuarantorStage.gd")
	for pair in [[147,"jaehyuk"],[152,"friend_mother"],[109,"player"],[117,"player"]]:
		_check(T.passage([pair[0]],"ko",false).pages[0][2] == pair[1], "Shovel speaker %d" % pair[0])
	_check(T.passage([129],"ko",true).pages[0][2] == "player", "Who turned the notebook")
	for home in preload("res://systems/FamilyDoorHistory.gd").HOMES:
		for n in [71,117,183,190]:
			var shot := T.cut(["imga",n,""],home)
			var place: String = "street_day" if n == 117 else (ImageRegistry.night_home_background(home) if n == 71 else home)
			_check(shot.background == place and shot.portrait == "" and not shot.participants.has("sangchul"),
				"Carried the meeting into a different place at %d" % n)
		_check(T.cut(["imga",70,""],home).portrait != "" and T.cut(["imga",73,"sangchul"],home).portrait != "",
			"Lost office before leaving")
		_check(T.cut(["shovel",52,"hyunsu"],home).portrait == "hyunsu_normal_y3", "Hyunsu at the door")
		_check(T.cut(["shovel",232,""],home).channel == "narration", "A thought cannot be a received text")


func _run() -> void:
	_blocking()
	_shovel()
	_imga()
	if passed:
		print("GUARANTOR_GRAPH_OK shovel=233 imga=204 combinations=1024 languages=5")
	get_tree().quit(0 if passed else 1)
