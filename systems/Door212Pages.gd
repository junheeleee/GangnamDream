extends RefCounted
## Source positions in y4_ep3. The first decision is the one the later
## chapters remember. Subsequent replies say when care actually happened.
const LINES := preload("res://locale/door212.json")
const TAP := preload("res://locale/door212_input.json")
const NIGHT_FEE := 62_000


static func line(n: int, lang: String) -> String:
	if n < 0: return TAP.data.knock[lang] + "   %d / 2" % -n
	return LINES.data["y4_3_%03d" % n][lang]


static func _page(rows: Array, options: Array) -> Dictionary:
	return {"rows":rows, "options":options}


static func _phone(m: Dictionary) -> Array:
	var rows := [12,13,14,{"trade":15,"bet":16,"":17}[m.reason],18]
	match m.partner:
		"daeun": rows.append_array(range(19,25))
		"jiyeon": rows.append_array(range(25,31))
		_: rows.append_array([31,32 if m.march else 33,34])
	rows.append_array(range(35,44))
	if m.partner == "daeun":
		rows.append_array([44,45 if m.spoke else 46])
	else:
		rows.append_array([47,48 if m.partner == "jiyeon" else 49,50 if m.comfort else 51])
	return rows + [52,53 if m.entered else 54]


static func _opened(m: Dictionary) -> Array:
	var daeun: bool = m.partner == "daeun"
	var rows := [59,60,61] if daeun else [57,58,59,62,63]
	rows.append_array(range(64,71))
	rows.append_array(range(82,88))
	rows.append(88 if daeun and m.engaged else (89 if daeun else 90))
	rows.append_array(range(91,95))
	if m.partner == "jiyeon": rows.append(95)
	return rows


static func _outside(m: Dictionary) -> Array:
	var sent: bool = m.path == "1"
	var rows := [73,74,75] if sent else [77,78,79]
	if not sent:
		if m.hidden: rows.append(80)
		rows.append(81)
	var daeun: bool = m.partner == "daeun"
	return rows + [96,97,98,99,100 if daeun else 101,102,103 if sent else 104,105,106,107 if daeun else 108]


static func _morning(m: Dictionary) -> Array:
	var rows := []
	var opened: bool = m.path.begins_with("0")
	if opened:
		rows = _opened(m)
	elif m.path.ends_with("0"):
		rows = [110 if m.partner == "daeun" else 112,113]
	else:
		rows = [115 if m.partner == "daeun" else 117,118]
	rows.append_array([119,120,121,123 if m.path.begins_with("1") else 122,124 if opened else 125])
	if m.father: rows.append_array([126,127,128])
	return rows


static func tapping(m: Dictionary) -> bool:
	return m.part == "night" and m.partner != "daeun" and m.path in ["0","0k"]


static func page(m: Dictionary) -> Dictionary:
	var d: bool = m.partner == "daeun"
	if m.part == "train":
		return _page(range(8),[8,10]) if m.path.is_empty() else {}
	if m.path == "": return _page(_phone(m),[55,71,76] if d else [56,72,76])
	if m.path in ["1","2"]: return _page(_outside(m),[109,114] if d else [111,116])
	if tapping(m):
		var tap := -1 if m.path == "0" else -2
		return _page([tap],[tap])
	if m.father and (m.path == ("0" if d else "0kk") or m.path in ["10","11","20","21"]):
		return _page(_morning(m),[129,139])
	return {}


# A prompt never settles a bill. Only a terminal answer has an index.
static func choose(m: Dictionary, index: int) -> Dictionary:
	var menu := page(m)
	if not menu or index < 0 or index >= menu.options.size(): return {}
	if m.part == "train":
		return {"target":index,"rows":[9 if index == 0 else 11],"visit":false}
	var path: String = m.path
	if menu.options[0] == 129:
		var prior := path.begins_with("0") or path.ends_with("0")
		var rows := [140] if index == 1 else [130,131,132,133,134,135,138] if prior else [130,131,132,133,136,137,138]
		return {"target":int(path[0]),"rows":rows,"visit":prior or index == 0}
	var next := m.duplicate()
	next.path = path + ("k" if tapping(m) else str(index))
	if not m.father and (next.path == ("0" if m.partner == "daeun" else "0kk") or next.path in ["10","11","20","21"]):
		return {"target":int(next.path[0]),"rows":_morning(next),"visit":next.path.begins_with("0") or next.path.ends_with("0")}
	return {"next":next}
