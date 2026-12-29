extends RefCounted
## A planned Sunday with Hyunsu, independent of the optional dorm drop-in.
## The first reply changes the conversation. Only hanging the photo settles it.
const ID := "arc_y3_hyunsu_picnic"
const WORDS := preload("res://locale/hyunsu_picnic.json")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const HISTORY := preload("res://systems/FamilyDoorHistory.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const PRICE := 300


static func due() -> bool:
	const SCHEDULE := preload("res://systems/StoryScheduler.gd")
	if SCHEDULE.pick("april_sunday", GameState.turn, GameState.flags) != ID:
		return false
	if VISITS.daeun_live() or VISITS.exam_couple() or VISITS.jiyeon_status() == "together":
		return false
	return GameState.cast.get("hyunsu",{}).get("stage","") != "deployed" and not FLOW.read_through(ID,GameState.turn)


static func _current() -> bool:
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	var pending: Array = chain.get("pending_event_ids",[])
	return chain.get("turn") == GameState.turn and not pending.is_empty() and pending.front() == ID


static func _stamp(reply: String) -> Dictionary:
	const PITCH := preload("res://systems/DeadlineScene.gd").PITCH
	var transfer := FILM.choice_receipt(PITCH)
	var sent: bool = transfer.get("turn") == 100 and transfer.has("deadline") and HISTORY._index(transfer.get("choice_index"),2)
	var f := GameState.flags
	return {"reply":reply, "home":ImageRegistry._housing_background_id(GameState.housing),
		"mother":f.get("autumn_store_seen",false) and f.get("daeun_let_her_go",false),
		"slippers":f.get("autumn_package_seen",false) and not f.get("jiyeon_exam_accepted",false),
		"train":preload("res://systems/FamilyDoorMemory.gd").received_scarf(), "sent":sent}


# A save on the result page must have the Sunday promise and exactly the
# location that was chosen. Never accept a half-written photo settlement.
static func settled(index: int) -> bool:
	var flags := GameState.flags
	return flags.get("hyunsu_sunday_call",false) and flags.get("hyunsu_picnic_seen",false) \
		and flags.get("hyunsu_photo_by_goal",false) == (index == 0) \
		and flags.get("hyunsu_photo_by_door",false) == (index == 1)


static func valid_record(week: int, index: int, stamp: Variant) -> bool:
	if not stamp is Dictionary or stamp.size() != 6 or stamp.get("reply") not in ["0","1"] \
			or stamp.get("home") not in HISTORY.HOMES or week < 109 or week > 112 or index not in [0,1]:
		return false
	for key in ["mother","slippers","train","sent"]:
		if not stamp.get(key) is bool:
			return false
	return true


static func line(n: int, lang: String) -> String:
	return WORDS.data["y3_a_036b" if n == -1 else "y3_a_%03d" % n][lang]


static func _passage(rows: Array, lang: String) -> Dictionary:
	var lines := PackedStringArray()
	var pages := []
	for n in rows:
		var speaker := ""
		if n in [2,5,9,11,15,20,22,24,37]:
			speaker = "hyunsu"
		elif n in [4,8,21,38]:
			speaker = "player"
		var text := line(n,lang)
		if n in [0,12,34]:
			text += "\n" + line(n+1,lang)
		lines.append(text)
		pages.append(["picnic",36 if n == -1 else n,speaker])
	return {"pages":pages,"text":"\n\n".join(lines)}


static func cut(page: Array, home: String) -> Dictionary:
	const PLACE := preload("res://systems/FamilyDoorStage.gd")
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":ImageRegistry.night_home_background(home), "portrait":"","speaker":page[2],
		"insert":"","reveal":false,"detail":"",
		"ambience":"room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment")}
	var n: int = page[1]
	if n < 34:
		PLACE._place(s,"cherry_blossom_path" if n < 12 else "hangang_riverside","hangang")
		s.participants.append("hyunsu")
		s.channel = "in_person"
		if n in [2,4,5,8,9,10,11,15,16,20,21,22,24]:
			s.portrait = "hyunsu_normal_y3"
			s.portrait_role = "present"
	elif n in [37,38]:
		PLACE._remote(s,"hyunsu","message")
	return s


static func _menu(stamp: Dictionary, lang: String, result := -1) -> Dictionary:
	var rows := []
	if stamp.reply == "":
		rows = [0] + range(2,13) + range(14,17)
		if stamp.mother: rows.append(17)
		if stamp.slippers: rows.append(18)
	else:
		rows = ([20,21,22] if stamp.reply == "0" else [24]) + range(25,35)
		rows.append_array([36 if stamp.train else -1,37,38,39])
	var body := _passage(rows,lang)
	var event := {"id":ID,"title":line(0,lang),"description":body.text,"family_pages":body.pages,
		"picnic":stamp.duplicate(),"background":cut(body.pages[0],stamp.home).background,"choices":[]}
	if stamp.reply == "":
		for n in [19,23]:
			event.choices.append({"text":line(n,lang),"choice_kind":"expression","scene_prompt":true})
		return event
	event.choices = DataRegistry.find_event(ID).choices.duplicate(true)
	for i in 2:
		var end := _passage([41+2*i,44,45] + ([46] if stamp.sent else []),lang)
		event.choices[i].text = line(40+2*i,lang)
		event.choices[i].result_text = end.text
		if result == i:
			event.family_result_pages = end.pages
	return event


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	if source.get("id") != ID or context.get("event_id",ID) != ID or not FLOW.is_full_run():
		return {}
	var saved: Variant = context.get("picnic",{})
	if not saved is Dictionary:
		return {}
	if result:
		var row := FILM.choice_receipt(ID)
		var answer: Variant = row.get("choice_index")
		if row.get("turn") != GameState.turn or not HISTORY._index(answer,2) or not settled(int(answer)) or row.get("picnic") != saved \
				or context.get("pending_result_choice_index") != answer or not valid_record(GameState.turn,int(answer),saved):
			return {}
		return _menu(saved,lang,int(answer))
	var reply: Variant = saved.get("reply","")
	if not _current() or reply not in ["","0","1"]:
		return {}
	var stamp := _stamp(reply)
	if context.has("picnic") and stamp != saved:
		return {}
	return _menu(stamp,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages") or index not in [0,1]:
		return {}
	var live := resume(event,event,false,lang)
	if live.is_empty() or live.choices != event.choices:
		return {}
	if live.picnic.reply == "":
		live.picnic.reply = str(index)
		return _menu(live.picnic,lang)
	return _menu(live.picnic,lang,index)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	if event.get("id") != ID or not _current() or GameState.money < PRICE or GameState.flags.get("hyunsu_picnic_seen",false):
		return false
	var index: int = event.choices.find(choice)
	if not valid_record(GameState.turn,index,event.get("picnic")):
		return false
	var stamp := _stamp(event.picnic.reply)
	return stamp == event.picnic and _menu(stamp,lang).choices == event.choices and FILM.choice_receipt(ID).is_empty()
