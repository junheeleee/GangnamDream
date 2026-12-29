extends RefCounted
## Read an April weekend one conversation at a time. The numbers below
## are positions in the five-language manuscript, including 126b and 127b.
const WORDS := preload("res://locale/daeun_weekend.json")
const STAGE := preload("res://systems/DaeunWeekendStage.gd")
const ID := "arc_daeun_hometown_1"
const WEEK := 109
const FARE := 36000
const HELD := "daeun_envelope_held"
const VISITED := "daeun_april_weekend"
const TITLES := [0,18,44,71,90,108,124,148]


static func key(n: int) -> String:
	if n == 127 or n == 129:
		return "y3_d_126b" if n == 127 else "y3_d_127b"
	return "y3_d_%03d" % (n if n < 127 else (127 if n == 128 else n - 2))


static func word(n: int, lang: String) -> String:
	return WORDS.data[key(n)][lang]


static func valid_path(path: String) -> bool:
	if path.length() > 6:
		return false
	for digit in path:
		if digit not in ["0","1"]:
			return false
	return path.length() <= 4 or (path.length() == 5 and path[3] == "1") or path.ends_with("110")


static func at_door(path: String) -> bool:
	return path.length() == 5 and path.ends_with("11")


static func final_choice(path: String, index: int) -> bool:
	if not valid_path(path) or index not in [0,1]:
		return false
	match path.length():
		4: return path.ends_with("0")
		5: return not at_door(path) or index == 1
		6: return true
	return false


static func _rows(stamp: Dictionary) -> Array:
	var p: String = stamp.path
	match p.length():
		0:
			var introduction := [3,4,5] if stamp.together else [6]
			return [range(0,3) + introduction + range(7,12), [12,14]]
		1:
			return [([13] if p[0] == "0" else range(15,18)) + range(18,30), [30,34]]
		2:
			return [(range(31,34) if p[1] == "0" else [35]) + range(36,64), [64,67]]
		3:
			return [([65,66] if p[2] == "0" else range(68,71)) + range(71,82), [82,86]]
		4:
			if p[3] == "1":
				return [range(87,90) + range(108,112), [112,121]]
			return [range(83,86) + range(90,108) + [126,128,124,125] + range(130,136), [136,138]]
		5:
			if at_door(p):
				return [[122,123,148,149,150], [151,160]]
			return [range(113,121) + [127,129,124,125] + range(130,136), [136,138]]
		6:
			# They are already at her door. Do not repeat the bus or invitation.
			return [range(152,160) + [124,125] + range(132,136), [136,138]]
	return []


static func _passage(rows: Array, lang: String, receipt: bool) -> Dictionary:
	var text := PackedStringArray()
	var pages := []
	var i := 0
	while i < rows.size():
		var n: int = rows[i]
		var line := word(n,lang)
		if n == 76 and not receipt:
			line = WORDS.data.entry_only[lang]
		if n in TITLES:
			i += 1
			line += "\n" + word(rows[i],lang)
		var speakers := line.split("\n") if n in [6,63] else PackedStringArray([line])
		for j in speakers.size():
			pages.append(STAGE.page(n,j))
			text.append(speakers[j])
		i += 1
	return {"pages":pages, "text":"\n\n".join(text)}


static func _settlement(path: String) -> Dictionary:
	# Only the bus ticket belongs in Minjun's ledger. The passbook remains
	# Daeun's even if the player carries it home unopened.
	var flags := ["arc_daeun_hometown_1_seen","arc_daeun_hometown_2_seen","daeun_hometown_visited"]
	if at_door(path):
		flags.append(HELD)
	else:
		flags.append_array(["arc_daeun_first_night_seen","daeun_first_night",
			"arc_daeun_year3_together_seen","daeun_year3_stable"])
		flags.append({4:"daeun_envelope_mother",5:"daeun_envelope_bus",6:"daeun_envelope_door"}[path.length()])
	return {"flags":flags,"effects":{"money":-FARE,"mental":6,"tint":3},
		"cast_effects":{"daeun":{"affinity":8}}}


static func _ending(path: String, index: int) -> Array:
	return range(161,165) if at_door(path) else [137 if index == 0 else 139] + range(140,148)


static func menu(stamp: Dictionary, lang: String, answer := -1) -> Dictionary:
	var rows := _rows(stamp)
	var body := _passage(rows[0],lang,stamp.receipt)
	var title: int = [0,18,44,71,108,148,124][stamp.path.length()]
	if rows[1][0] == 136:
		title = 124
	var event := {"id":ID,"title":word(title,lang),"weekend":stamp.duplicate(),
		"description":body.text,"family_pages":body.pages,
		"background":STAGE.cut(body.pages[0],stamp.home).background,"choices":[]}
	for i in 2:
		var option: Dictionary
		if final_choice(stamp.path,i):
			option = _settlement(stamp.path)
			option.flags.append(VISITED)
			var ending := _passage(_ending(stamp.path,i),lang,stamp.receipt)
			option.result_text = ending.text
			if i == answer:
				event.family_result_pages = ending.pages
		else:
			option = {"scene_prompt":true,"choice_kind":"expression"}
		option.text = word(rows[1][i],lang)
		event.choices.append(option)
	return event


static func memory_rows(stamp: Dictionary, answer: int, night: bool) -> Array:
	# Follow the actual replies, including the conversation at the door.
	# Never run the live choices or read another playthrough's facts.
	var saved: String = stamp.path
	var shown := stamp.duplicate()
	var rows := []
	for i in saved.length()+1:
		shown.path = saved.left(i)
		var scene := _rows(shown)
		rows.append_array(scene[0])
		rows.append(scene[1][int(saved[i]) if i < saved.length() else answer])
	rows.append_array(_ending(saved,answer))
	if at_door(saved):
		return [] if night else rows
	var cut := rows.find(124)
	return rows.slice(cut) if night else rows.slice(0,cut)
