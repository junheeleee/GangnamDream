extends RefCounted
## Source rows in 65e507327. Keep the displayed order distinct from old
## receipt indices (pay, clinic, ward), which later chapters still read.
const WORDS := preload("res://locale/changwon.json")
const TITLES := [0,29,57,69,91,104,109,133,164,179]


static func line(n: int, lang: String) -> String:
	return WORDS.data["y4_4_%03d" % n][lang]


static func _page(rows: Array, options: Array, endings: Array) -> Dictionary:
	return {"rows":rows,"options":options,"endings":endings}


static func _night(m: Dictionary) -> Dictionary:
	var party := 37 if m.partner == "daeun" else (38 if m.partner == "jiyeon" else 39)
	return _page(range(29,37)+[party],[40,43,52],[
		[41,42],range(44,48)+[48 if m.medicine else 49,50,51],[53,54 if m.clinic else 55,56]])


static func _notice(m: Dictionary) -> Dictionary:
	if m.path == "0":
		return _page([63]+range(69,84),[84,86,89],[[85],[88 if m.entered else 87],[90]])
	return _page(range(57,62),[62,64,66],[[],[65]+range(91,104),[67,68]+range(104,109)])


static func _funeral(m: Dictionary, contract: bool) -> Array:
	var rows := [164,165,166]
	if contract: rows.append(167)
	if m.partner == "daeun": rows.append(168)
	elif m.partner == "jiyeon": rows.append(169)
	elif m.friend: rows.append(170)
	if m.station: rows.append(171)
	if m.met: rows.append_array([172,173,174,175 if m.told else 176])
	return rows+[177,178]


static func _morning(m: Dictionary) -> Dictionary:
	var train := [140]
	if m.called: train.append(141)
	train.append(142)
	train.append_array([143,144] if m.shoes else [145])
	var office := range(147,154)
	if m.wrong_name: office.append(154)
	office.append_array(range(155,164))
	return _page(range(133,139),[139,146],[train+_funeral(m,false),office+_funeral(m,true)])


static func page(m: Dictionary) -> Dictionary:
	if m.path != "" and (m.part != "notice" or m.path != "0"): return {}
	match m.part:
		"train": return _page(range(0,8),[8,25],[range(9,25),range(26,29)])
		"night": return _night(m)
		"notice": return _notice(m)
		"walk":
			var rows := [109,110,111]
			if m.shoes: rows.append(112)
			return _page(rows+range(113,121),[121,126],[range(122,126)+[130,131,132],range(127,133)])
		"loss": return _morning(m)
		"roof":
			var call := range(194,198) if m.passed else [189,190,192 if m.gangnam else 191,193]
			var last := call+range(198,203)
			return _page(range(179,183),[183,185,187],[[184]+last,[186]+last,[188]+last])
	return {}


static func target(m: Dictionary, index: int) -> int:
	var view := page(m)
	if view.is_empty() or index < 0 or index >= view.options.size(): return -1
	if m.part == "night": return [0,2,1][index]
	if m.part == "notice":
		if m.path == "0": return 0
		if index == 0: return -1
	return index
