extends RefCounted
## Check the script keys and mutually exclusive replies without changing a save.
const P := preload("res://systems/ThreePathsPages.gd")


static func _matches(seen: Dictionary, m: Dictionary, rows: Array, options: Array, endings: Array) -> bool:
	var page := P.page(m)
	if page.get("rows") != rows or page.get("options") != options or page.get("endings") != endings:
		push_error("Three paths page mismatch: %s" % m)
		return false
	for n in rows + options: seen[n] = true
	for ending in endings:
		for n in ending: seen[n] = true
	return true


static func _march(seen: Dictionary, m: Dictionary) -> bool:
	m.part = "sat"
	var i := ["daeun","jiyeon",""].find(m.partner)
	var rows := range(6) + ([7,8 if m.knows_jo else 9] if m.broker == "jo" else [6])
	rows.append_array([[10,11],[12],[13,14] if m.friend else [13]][i])
	rows.append_array([15,16,17] if m.news else [15,17])
	var host := ["leveraged","buried","jo"].find(m.broker) + 42
	var seat := range(37,42) + [host,45,46,m.reason] + range(51,55)
	var visit: Array = [range(55,71) if m.held else range(55,66)+[70],range(71,77),range(77,83)][i]
	if not _matches(seen,m,rows,[18,19,20+i],[range(23,37),seat,visit]): return false
	m.part = "mon"
	for protected_index in 3:
		m.protected = protected_index
		var prompts := [[85],[86],[[87,88,89] if m.held else [87,88],[90],[91]][i]]
		var options := [93,95,97+2*i]
		prompts.remove_at(protected_index)
		options.remove_at(protected_index)
		rows = [83,84] + prompts[0] + prompts[1] + [92]
		if not _matches(seen,m,rows,options,[[options[0]+1],[options[1]+1]]): return false
	return true


static func _september(seen: Dictionary, m: Dictionary) -> bool:
	m.part = "desk"
	var jo: bool = m.broker == "jo"
	var header := range(122,128) if jo else range(104,110)
	header.erase((125 if jo else 107) if m.original else (124 if jo else 106))
	var missing := range(153,157) if jo else range(146,153)
	missing.erase(150 if m.learned else 149)
	if m.partner == "":
		var solo := [240,241] + header + [243 if jo else 242,244] + ([245,246] if m.friend else [247]) + [248]
		var refused := [253 if jo else 252] + ([254,255,256] if m.friend else [257])
		return _matches(seen,m,solo,[249,251] if m.original else [249,251,258],
			[[250],refused] if m.original else [[250],refused,missing])
	var d: bool = m.partner == "daeun"
	var rows := [121 if jo else 103] + header
	if jo:
		rows.append_array(range(128,137))
		rows.erase(130 if m.engaged else 129)
		if not m.knows_sangchul: rows.erase(135)
	else:
		rows.append_array(([110,111,112 if m.engaged else 113] if d else range(114,117)) + [117,118])
	rows.append_array([119 if m.original else 120,137 if d else 175])
	var first := [140 if jo else 139] + (range(141,145) if d else range(177,180))
	if not m.original: first = missing
	var single := ([160,163,164] if jo else range(158,163)+[164]) + [165 if d else 182]
	if d:
		var table := range(189,212)
		table.erase(191 if m.room else 192)
		table.erase(197 if m.told else 196)
		table.erase(200 if m.told else 199)
		var options := [138 if m.original else 145,157,166,174 if jo else 173]
		return _matches(seen,m,rows,options,[first,single,[171,172] if jo else range(167,171)+[172],table])
	var choices := [176 if m.original else 180,181,183,188 if jo else 187]
	return _matches(seen,m,rows,choices,[first,single,[171,186] if jo else [184,185,169,170,186],[]])


static func check() -> bool:
	if P.WORDS.data.size() != 259: return false
	var seen := {}
	for n in 259:
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			if P.line(n,lang).strip_edges().is_empty(): return false
	for partner in ["daeun","jiyeon",""]:
		for broker in ["leveraged","buried","jo"]:
			var m := {"partner":partner,"broker":broker,"path":""}
			for bits in 64:
				m.held = bool(bits & 1)
				m.friend = bool(bits & 2)
				m.news = bool(bits & 4)
				m.knows_jo = bool(bits & 8)
				m.reason = 47 + (bits >> 4)
				if not _march(seen,m): return false
				m.original = bool(bits & 1)
				m.engaged = bool(bits & 2)
				m.learned = bool(bits & 4)
				m.knows_sangchul = bool(bits & 8)
				m.room = bool(bits & 16)
				m.told = bool(bits & 32)
				if not _september(seen,m): return false
			m.path = "ask"
			if partner != "jiyeon" and not P.page(m).is_empty(): return false
	for bits in 4:
		for bike in [0,230,231]:
			var m := {"part":"desk","partner":"jiyeon","path":"ask","bike":bike,
				"slippers":bool(bits & 1),"original":bool(bits & 2)}
			var rows := range(212,225)
			rows.erase(216 if m.slippers else 215)
			if m.original: rows.erase(220)
			var tail := ([] if bike == 0 else [bike]) + range(232,240)
			if not _matches(seen,m,rows,[225,228],[[226,227]+tail,[229]+tail]): return false
	for n in 259:
		if not seen.has(n): return false
	return true
