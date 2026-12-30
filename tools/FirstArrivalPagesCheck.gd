extends RefCounted
## All paths through y4_ep1, including continuations read from a save.
const P := preload("res://systems/FirstArrivalPages.gd")


static func _expect(failures: PackedStringArray, id: String, m: Dictionary,
		rows: Array, options: Array, endings: Array) -> void:
	var actual := P.page(id,m)
	if actual.get("rows") != rows or actual.get("options") != options or actual.get("endings") != endings:
		failures.append("Wrong dialogue, choices or results for %s %s" % [id,m])


static func _proposal(failures: PackedStringArray, m: Dictionary) -> void:
	# Remove the inapplicable lines from each continuous part of the script.
	var talk := range(71,88)
	var ring := range(89,106)
	var empty := range(107,115)
	for n in ([78,81,85] if m.coin else [76,77,80,84,87]):
		talk.erase(n)
	for n in ([94,105] if m.coin else [93,103,104]):
		ring.erase(n)
	for n in ([97,98] if m.gangnam else [99,100]):
		ring.erase(n)
	for n in ([108,112,113] if m.coin else [107,110,111]):
		empty.erase(n)
	_expect(failures,P.PROPOSAL,m,talk,[88,106],[ring,empty])


static func run() -> PackedStringArray:
	var failures := PackedStringArray()
	if P.WORDS.data.size() != 181:
		failures.append("Expected exactly 181 first arrival rows")
	for n in 181:
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			if not P.WORDS.data.get("y4_1_%03d" % n,{}).has(lang) or P.line(n,lang).strip_edges().is_empty():
				failures.append("Missing first arrival row %d in %s" % [n,lang])
	for bits in 16:
		var m := {"path":"","gangnam":bool(bits & 1),"coin":bool(bits & 2),
			"leveraged":bool(bits & 4),"friend":bool(bits & 8)}
		if m.gangnam:
			_expect(failures,P.DAEUN,m,range(16),[16,20],[range(17,20),[21]])
		else:
			_expect(failures,P.DAEUN,m,range(22,44),[44,49],[])
		_proposal(failures,m)
		_expect(failures,P.CALL,m,range(115,131),[-1],[[131]])
		var meal := range(132,145)
		if not m.leveraged: meal.erase(136)
		_expect(failures,P.SEOUL,m,meal,[145,153,157],[range(146,153),range(154,157),range(158,160)])
		var text := [180] if m.friend else []
		_expect(failures,P.ALONE,m,range(160,172),[172,177],[range(173,177)+text,[178,179]+text])
		for path in ["0","1","2","01"]:
			m.path = path
			for id in [P.DAEUN,P.PROPOSAL,P.CALL,P.SEOUL,P.ALONE]:
				if id == P.DAEUN and not m.gangnam and path in ["0","1"]:
					var reply := range(45,49) if path == "0" else range(50,52)
					_expect(failures,id,m,reply+range(52,62),[62,68],[range(63,68),[69,70]])
				elif not P.page(id,m).is_empty():
					failures.append("Accepted a stale intermediate answer for %s %s" % [id,m])
	return failures
