extends RefCounted
## A prompt advances the conversation, not the week. Only the final menu
## owns a transaction, always at the matching legacy choice index.
const WORDS := preload("res://locale/jaehyuk_deadline.json")
const PITCH := "arc_jaehyuk_03_pitch"
const SUPPER := "arc_jaehyuk_wait"
const WARNING := "arc_jaehyuk_hyunsu_warning"
const EPISODE := [PITCH, SUPPER, WARNING]
const STARTED := "jaehyuk_deadline_started"
const SHOES := 60000
const DINNER := 70000

# Stable manuscript keys in reading order. Numbering skips withdrawn scenes.
const LINES := [
	"y3_1_000", "y3_1_001", "y3_1_002", "y3_1_003", "y3_1_004", "y3_1_005",
	"y3_1_006", "y3_1_007", "y3_1_007b", "y3_1_008", "y3_1_009", "y3_1_010",
	"y3_1_011", "y3_1_012", "y3_1_013", "y3_1_014", "y3_1_015", "y3_1_016",
	"y3_1_017", "y3_1_018", "y3_1_019", "y3_1_020", "y3_1_021", "y3_1_022",
	"y3_1_023", "y3_1_024", "y3_1_025", "y3_1_026", "y3_1_027", "y3_1_028",
	"y3_1_029", "y3_1_030", "y3_1_031", "y3_1_032", "y3_1_033", "y3_1_034",
	"y3_1_035", "y3_1_036", "y3_1_037", "y3_1_038", "y3_1_039", "y3_1_040",
	"y3_1_041", "y3_1_042", "y3_1_043", "y3_1_044", "y3_1_045", "y3_1_046",
	"y3_1_047", "y3_1_048", "y3_1_049", "y3_1_050", "y3_1_051", "y3_1_052",
	"y3_1_053", "y3_1_054", "y3_1_055", "y3_1_056", "y3_1_057", "y3_1_058",
	"y3_1_059", "y3_1_060", "y3_1_061", "y3_1_069", "y3_1_070", "y3_1_071",
	"y3_1_072", "y3_1_073", "y3_1_074", "y3_1_074b", "y3_1_075", "y3_1_076",
	"y3_1_077", "y3_1_078", "y3_1_079", "y3_1_080", "y3_1_081", "y3_1_082",
	"y3_1_083", "y3_1_084", "y3_1_085", "y3_1_086", "y3_1_087", "y3_1_088",
	"y3_1_089", "y3_1_090", "y3_1_091", "y3_1_092", "y3_1_093", "y3_1_094",
	"y3_1_095", "y3_1_096", "y3_1_096b", "y3_1_097", "y3_1_098", "y3_1_099",
	"y3_1_100", "y3_1_101", "y3_1_102", "y3_1_103", "y3_1_104", "y3_1_105",
	"y3_1_106", "y3_1_107", "y3_1_108", "y3_1_109", "y3_1_110", "y3_1_111",
	"y3_1_112", "y3_1_113", "y3_1_114", "y3_1_115", "y3_1_116", "y3_1_117",
	"y3_1_118", "y3_1_119", "y3_1_120", "y3_1_121", "y3_1_122", "y3_1_123",
	"y3_1_124", "y3_1_125", "y3_1_126", "y3_1_127", "y3_1_128", "y3_1_129",
	"y3_1_130", "y3_1_131", "y3_1_132", "y3_1_133", "y3_1_134", "y3_1_135",
	"y3_1_136", "y3_1_137", "y3_1_138", "y3_1_139", "y3_1_140", "y3_1_141",
	"y3_1_142", "y3_1_143", "y3_1_145", "y3_1_147", "y3_1_148", "y3_1_149",
	"y3_1_150", "y3_1_151", "y3_1_152", "y3_1_154", "y3_1_155", "y3_1_156",
	"y3_1_157", "y3_1_158", "y3_1_160", "y3_1_161", "y3_1_162", "y3_1_162b",
	"y3_1_163", "y3_1_164", "y3_1_165", "y3_1_166", "y3_1_167", "y3_1_168",
	"y3_1_169", "y3_1_170", "y3_1_171", "y3_1_171b", "y3_1_172", "y3_1_173",
	"y3_1_174", "y3_1_175", "y3_1_176",
]


static func word(key: Variant, lang: String) -> String:
	return WORDS.data[LINES[key] if key is int else key][lang]


static func _rows(id: String, stamp: Dictionary) -> Array:
	var paid: bool = stamp.payment != 2
	match id:
		PITCH:
			var path: String = stamp.path
			if path == "":
				return [range(0,7) + [7 if stamp.answered else 8,9,10], [11,15]]
			if path.length() == 1:
				var meal := [12,13,14] if path == "0" else [16,17]
				return [meal + range(18,53), [53,55,59]]
			var reply: Array = [[54],[56,57,58],[60,61,62]][int(path[1])]
			var room := reply + range(63,68)
			if stamp.train and stamp.pears:
				room.append(68)
			elif stamp.train or stamp.pears:
				room.append("scarf" if stamp.train else "pears")
			if stamp.card:
				room.append(69)
			return [room + range(70,73), [73,78,83]]
		SUPPER:
			var start := [89 if stamp.payment == 0 else "small",90,91 if stamp.payment == 0 else 92]
			if stamp.envelope:
				start.append(93)
			start.append_array([94,95])
			if stamp.friend:
				start.append(96)
			return [start + range(97,107), [107,110]]
		WARNING:
			var room := [125,126,127]
			if paid:
				room = range(117,122) + [122 if stamp.train else "no_photo",123,124]
			room.append_array([128,129])
			if stamp.friend:
				room.append_array(range(130,135) + [135 if paid else 136] + range(137,141))
				room.append_array(range(141,147) if paid else [147])
			else:
				room.append_array(["notice","group",138,"dates"])
				room.append_array(["same_day",146] if paid else [147])
			var echo: String = ["full_reply","part_reply","refused_reply"][stamp.payment]
			room.append_array([148,149,echo,151])
			return [room, [152,161,166] if stamp.friend else [152,"deny","check"]]
	return []


static func _results(id: String, stamp: Dictionary) -> Array:
	var paid: bool = stamp.payment != 2
	match id:
		PITCH:
			# The remaining balance varies with each run. Never claim it is zero.
			return [["pin",75,76,77], range(79,83), range(84,89)]
		SUPPER:
			var exit := range(113,117)
			return [[108,109] + exit, [111,112] + exit]
		WARNING:
			var call := [153,154 if paid else 155,156,157 if paid else 158,159,160]
			if not stamp.friend:
				return [call, ["print"], ["list","largest",170]]
			return [call, [162,163,164 if paid else 165], [167 if stamp.books else "table_only",168,169,170]]
	return []


static func _options(id: String, stamp: Dictionary) -> Array:
	var choices: Array = DataRegistry.find_event(id).choices.duplicate(true)
	match id:
		PITCH:
			for option in choices:
				option.flags.append(STARTED)
		SUPPER:
			choices.resize(2)
			for option in choices:
				option.flags = ["arc_jaehyuk_wait_seen"]
				option.effects.money = (300000 if stamp.payment == 0 else 100000) - SHOES - DINNER
		WARNING:
			if stamp.payment == 2:
				choices[0].effects.erase("money")
				choices[0].flags.erase("tried_to_withdraw")
				choices[0].cast_effects.erase("jaehyuk")
				for option in choices:
					option.deferred_follow_up = "arc_jaehyuk_04b_counter"
			if not stamp.friend:
				for option in choices:
					option.cast_effects.erase("hyunsu")
					option.flags.erase("hyunsu_warned")
					option.flags.erase("ignored_hyunsu_warning")
	for option in choices:
		option.erase("result_background")
		# Only the consequence beyond this episode is a deferred event.
		if id != WARNING:
			option.erase("deferred_follow_up")
			option.erase("deferred_delay")
	return choices


static func passage(rows: Array, lang: String) -> Dictionary:
	var paragraphs := PackedStringArray()
	var pages := []
	var i := 0
	while i < rows.size():
		var key: Variant = rows[i]
		var line := word(key,lang)
		# A title and its place are a single cut in every language.
		if key in [0,25,37,65,89,"small",117,125,128]:
			i += 1
			line += "\n" + word(rows[i],lang)
		pages.append(preload("res://systems/DeadlineStage.gd").page(key))
		paragraphs.append(line)
		i += 1
	return {"pages":pages, "text":"\n\n".join(paragraphs)}


static func menu(id: String, stamp: Dictionary, lang: String, answer := -1) -> Dictionary:
	var rows := _rows(id,stamp)
	var body := passage(rows[0],lang)
	var event := {"id":id, "title":word({PITCH:0,SUPPER:rows[0][0],WARNING:128}[id],lang),
		"deadline":stamp.duplicate(), "family_pages":body.pages, "description":body.text,
		"background":preload("res://systems/DeadlineStage.gd").cut(body.pages[0],stamp.home).background,
		"choices":[]}
	if id == PITCH and stamp.path.length() < 2:
		for key in rows[1]:
			event.choices.append({"text":word(key,lang),"scene_prompt":true,"choice_kind":"expression"})
		return event
	event.choices = _options(id,stamp)
	var endings := _results(id,stamp)
	for i in event.choices.size():
		var ending := passage(endings[i],lang)
		event.choices[i].text = word(rows[1][i],lang)
		event.choices[i].result_text = ending.text
		if i == answer:
			event.family_result_pages = ending.pages
	return event
