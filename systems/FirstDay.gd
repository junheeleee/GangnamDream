extends RefCounted
## One weekend, four replies. Only the last reply settles the meal and the
## optional loan. The receipt index always means loan (0) or contact (1).
const FLOW := preload("res://systems/FullStoryFlow.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const WORDS := preload("res://locale/first_day.json")
const LOCKER := preload("res://systems/FirstLocker.gd")
const ID := "arc_y5_first_table"
const MEAL := 1700
const LOAN := 5000000
const HOMES := preload("res://systems/FamilyDoor.gd").H.HOMES


static func due() -> String:
	var id := SCHEDULE.pick("first_day",GameState.turn,GameState.flags)
	if id != ID or not FILM.choice_receipt(ID).is_empty(): return ""
	return id


static func owns(id: String) -> bool:
	if id != ID: return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("turn") == GameState.turn and chain.get("first_day") == ID


static func lent_to_hajin() -> bool:
	var row := FILM.choice_receipt(ID)
	return row.has("first_day") and row.get("choice_index") == 0


static func _locker() -> int:
	var offer := FILM.choice_receipt(LOCKER.OFFER)
	var bank := FILM.choice_receipt(LOCKER.BANK)
	if offer.get("choice_index") == 0:
		return 44 if LOCKER.turned_back() else 43
	if offer.get("choice_index") == 1:
		if bank.get("choice_index") == 0: return 45
		if bank.get("choice_index") == 1: return 46
	return 100


static func _work() -> String:
	var routines: Dictionary = FLOW.snapshot().get("routine_receipts",{})
	if routines.get(str(FILM.SHIFT_WEEK),{}).get("warehouse_pay",0) > 0: return "first"
	var work: Dictionary = GameState.flags.get(preload("res://systems/LivingBudget.gd").BASE_WORK, {})
	var history := ""
	for key in work:
		if work[key].get("sorted",0) > 0:
			if int(key) <= 48: return "first"
			history = "later"
	return history


static func _stamp() -> Dictionary:
	return {"path":"","reply":"","home":ImageRegistry._housing_background_id(GameState.housing),
		"post":FILM.read("arc_y4_first_room") or FILM.read("arc_y4_first_window") or FILM.read("arc_y4_first_list"),
		"store":FILM.read("ep4_tuna") or FILM.read(FILM.DAEUN_FIRST),
		"work":_work(),"locker":str(_locker()),"funds":GameState.money >= MEAL + LOAN}


static func _valid(m: Dictionary) -> bool:
	if m.size() != 8 or m.get("home") not in HOMES or m.get("work") not in ["","first","later"]: return false
	if m.get("locker") not in ["43","44","45","46","100"] or m.get("reply") not in ["","0","1"]: return false
	for k in ["post","store","funds"]:
		if not m.get(k) is bool: return false
	if not m.get("path") is String or m.path.length() > 3: return false
	for ch in m.path:
		if ch not in ["0","1"]: return false
	if m.path.length() == 3: return m.funds or m.path[2] == "1"
	return m.reply == ""


static func valid_record(id: String, week: int, index: int, m: Variant) -> bool:
	return id == ID and week >= 194 and week <= 196 and m is Dictionary and _valid(m) \
			and m.reply != "" and str(index) == m.path[2]


static func line(n: int, lang: String) -> String:
	return WORDS.data["y5_0_%03d" % n][lang]


static func _passage(rows: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in rows:
		var speaker := ""
		if n in [14,18,32,34,38,61,66,81,89,100,103]: speaker = "player"
		elif n in [19,33,36,42,48,62,65,67,69,74,80,82,88,92]: speaker = "hajin"
		pages.append(["first_day",n,speaker])
		text.append(line(n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func _rows(m: Dictionary) -> Array:
	match m.path.length():
		0:
			if m.post: return range(0,21)
			return [0,95,96,3,4,5,6,97,98]+range(9,21)
		1:
			var rows := range(22,25) if m.path[0] == "0" else [26]
			rows.append(27)
			if m.store: rows.append(28)
			return rows+range(29,43)+[int(m.locker),47,48,49]
		2: return [51 if m.path[1] == "0" else 53]+range(54,63)
		3:
			if m.path[2] == "0": return range(64,72)+[78,83,84]
			var rows := [73]
			if m.work != "": rows.append(99 if m.work == "first" else 103)
			return rows+range(74,85)
	return []


static func _menu(m: Dictionary, lang: String) -> Dictionary:
	if not _valid(m): return {}
	var body := _passage(_rows(m),lang)
	var event := {"id":ID,"title":line(94,lang),"description":body.text,"family_pages":body.pages,
		"first_day":m.duplicate(),"choices":[],"background":cut(body.pages.front(),m).background}
	var step: int = m.path.length()
	if step < 3:
		var options: Array = [[21,25],[50,52],[63,72]][step]
		if step == 2 and not m.funds: options = [72]
		for row in options:
			event.choices.append({"choice_kind":"expression","scene_prompt":true,"text":line(row,lang)})
		return event
	for i in range(2):
		var result := _passage(([86] if i == 0 else [88,89,90])+[91,92,93],lang)
		var option := {"choice_kind":"decision","text":line(85 if i == 0 else 87,lang),
			"result_text":result.text,"effects":{"money":-MEAL-(LOAN if m.path[2]=="0" else 0)}}
		if m.reply == str(i):
			event.first_day_choice = int(m.path[2])
			event.family_result_pages = result.pages
			event.choices = DataRegistry.find_event(ID).choices.duplicate(true)
			event.choices[event.first_day_choice] = option
			return event
		event.choices.append(option)
	return event


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	if not owns(source.get("id","")) or not FLOW.is_full_run() or context.get("event_id",ID) != ID: return {}
	var saved: Variant = context.get("first_day",{})
	if not saved is Dictionary: return {}
	if result:
		var row := FILM.choice_receipt(ID)
		if row.get("turn") != GameState.turn or row.get("first_day") != saved \
				or row.get("choice_index") != context.get("pending_result_choice_index") \
				or not valid_record(ID,GameState.turn,int(row.get("choice_index",-1)),saved): return {}
		return _menu(saved,lang)
	var pending: Array = FLOW.snapshot().chain.pending_event_ids
	if pending.is_empty() or pending.front() != ID: return {}
	var m := _stamp()
	m.path = saved.get("path","")
	if context.has("first_day") and saved != m: return {}
	return _menu(m,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if not live or live.choices != event.choices or index < 0 or index >= live.choices.size(): return {}
	var m: Dictionary = live.first_day
	if m.path.length() == 3: m.reply = str(index)
	elif m.path.length() == 2 and not m.funds: m.path += "1"
	else: m.path += str(index)
	return _menu(m,lang)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	if not owns(event.get("id","")) or not FILM.choice_receipt(ID).is_empty(): return false
	var pending: Array = FLOW.snapshot().chain.pending_event_ids
	if pending.is_empty() or pending.front() != ID: return false
	var index: int = event.choices.find(choice)
	if event.get("first_day_choice") != index or not valid_record(ID,GameState.turn,index,event.get("first_day")): return false
	var stamp := _stamp()
	stamp.path = event.first_day.path
	stamp.reply = event.first_day.reply
	return stamp == event.first_day and _menu(stamp,lang).choices == event.choices


static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n: int = p[1]
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(m.home),"portrait":"","speaker":p[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if m.home == "goshiwon_room" else ("oneroom" if m.home == "apartment" else "apartment")}
	if n < 10 or n in [95,96,97,98]:
		if n in [1,95]: s.detail = "phone"
		return s
	s.participants.append("hajin")
	if n < 27: PLACE._place(s,"subway_station_stairs","subway")
	elif n < 54 or n == 100:
		PLACE._place(s,"convenience_night","convenience")
		if n == 40: s.detail = "phone"
		if n in [39,40,51,53]:
			s.insert = "y5_tuna"
			s.reveal = n == 39
	elif n in [91,92,93]: PLACE._place(s,"goshiwon_hallway" if m.path[2]=="1" else "changwon_family_stairwell","city")
	elif n in range(78,91) and m.path[2] == "1": PLACE._place(s,"goshiwon_room","room")
	else: PLACE._place(s,"apartment","oneroom")
	return s
