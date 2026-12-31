extends RefCounted
## Rows in y4_ep2. The choices depend only on the memories saved on entry.
## Taking the form to Jiyeon opens a second question before the result.
const WORDS := preload("res://locale/three_paths.json")


static func line(index: int, lang: String) -> String:
	return WORDS.data["y4_2_%03d" % index][lang]


static func _page(rows: Array, options: Array, endings: Array) -> Dictionary:
	return {"rows":rows, "options":options, "endings":endings}


static func _saturday(m: Dictionary) -> Dictionary:
	var rows := range(0,6)
	var blue := range(37,42)
	if m.broker == "jo":
		rows.append_array([7,8 if m.knows_jo else 9])
		blue.append(44)
	else:
		rows.append(6)
		blue.append(42 if m.broker == "leveraged" else 43)
	blue.append_array([45,46,int(m.reason),51,52,53,54])
	var orange: Array
	var option: int
	match m.partner:
		"daeun":
			rows.append_array([10,11])
			option = 20
			orange = range(55,66)
			if m.held: orange.append_array(range(66,70))
			orange.append(70)
		"jiyeon":
			rows.append(12)
			option = 21
			orange = range(71,77)
		_:
			rows.append(13)
			if m.friend: rows.append(14)
			option = 22
			orange = range(77,83)
	rows.append(15)
	if m.news: rows.append(16)
	rows.append(17)
	return _page(rows, [18,19,option], [range(23,37),blue,orange])


static func _monday(m: Dictionary) -> Dictionary:
	# Only the two missed appointments, in the original colour order.
	var rows := [83,84]
	var options := []
	var endings := []
	if m.protected != 0:
		rows.append(85)
		options.append(93)
		endings.append([94])
	if m.protected != 1:
		rows.append(86)
		options.append(95)
		endings.append([96])
	if m.protected != 2:
		match m.partner:
			"daeun":
				rows.append_array([87,88])
				if m.held: rows.append(89)
				options.append(97)
				endings.append([98])
			"jiyeon":
				rows.append(90)
				options.append(99)
				endings.append([100])
			_:
				rows.append(91)
				options.append(101)
				endings.append([102])
	rows.append(92)
	return _page(rows, options, endings)


static func _request_original(m: Dictionary) -> Array:
	if m.broker == "jo": return range(153,157)
	return [146,147,148,149 if m.learned else 150,151,152]


static func _solo(m: Dictionary, opening: Array) -> Dictionary:
	var jo: bool = m.broker == "jo"
	var rows := [240,241] + opening + [243 if jo else 242,244]
	rows.append_array([245,246] if m.friend else [247])
	rows.append(248)
	var decline := [253 if jo else 252]
	decline.append_array([254,255,256] if m.friend else [257])
	var options := [249,251]
	var endings := [[250],decline]
	if not m.original:
		options.append(258)
		endings.append(_request_original(m))
	return _page(rows, options, endings)


static func _table(m: Dictionary) -> Array:
	return [189,190,192 if m.room else 191,193,194,195,196 if m.told else 197,198,199 if m.told else 200] + range(201,212)


static func _glass_door(m: Dictionary) -> Dictionary:
	var rows := [212,213,214,215 if m.slippers else 216,217,218,219]
	if not m.original: rows.append(220)
	rows.append_array([221,222,223,224])
	var reply := []
	if m.bike == 230 or m.bike == 231: reply.append(int(m.bike))
	reply.append_array(range(232,240))
	return _page(rows, [225,228], [[226,227] + reply,[229] + reply])


static func _desk(m: Dictionary) -> Dictionary:
	var jo: bool = m.broker == "jo"
	var opening := [122,123,124 if m.original else 125,126,127] if jo else [104,105,106 if m.original else 107,108,109]
	if m.partner == "": return _solo(m, opening)
	var daeun: bool = m.partner == "daeun"
	var rows := [121 if jo else 103] + opening
	if jo:
		rows.append_array([128,129 if m.engaged else 130,131,132,133,134])
		if m.knows_sangchul: rows.append(135)
		rows.append(136)
	else:
		rows.append_array([110,111,112 if m.engaged else 113] if daeun else [114,115,116])
		rows.append_array([117,118])
	rows.append_array([119 if m.original else 120,137 if daeun else 175])

	# A copy and a request for the original are mutually exclusive.
	var review := [140 if jo else 139] + (range(141,145) if daeun else [177,178,179])
	if not m.original: review = _request_original(m)
	var small := [160,163,164] if jo else [158,159,160,161,162,164]
	small.append(165 if daeun else 182)
	var decline := [171] if jo else ([167,168,169,170] if daeun else [184,185,169,170])
	decline.append(172 if daeun else 186)
	if daeun:
		return _page(rows, [138 if m.original else 145,157,166,174 if jo else 173], [review,small,decline,_table(m)])
	return _page(rows, [176 if m.original else 180,181,183,188 if jo else 187], [review,small,decline,[]])


static func page(m: Dictionary) -> Dictionary:
	if m.path != "":
		if m.part == "desk" and m.partner == "jiyeon" and m.path == "ask":
			return _glass_door(m)
		return {}
	match m.part:
		"sat": return _saturday(m)
		"mon": return _monday(m)
		"desk": return _desk(m)
	return {}
