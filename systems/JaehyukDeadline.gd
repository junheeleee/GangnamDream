extends RefCounted
## A loaded, already open legacy pitch must retain its original choices.
## Only a fresh scheduled chain can start the three dated transactions.
const SCENE := preload("res://systems/DeadlineScene.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const LOCKER := preload("res://systems/FirstLocker.gd")
const HISTORY := preload("res://systems/FamilyDoorHistory.gd")
const WEEKS := {SCENE.PITCH:100, SCENE.SUPPER:104, SCENE.WARNING:108}


static func due() -> String:
	if not FLOW.is_full_run() or GameState.turn not in WEEKS.values():
		return ""
	var id := preload("res://systems/StoryScheduler.gd").pick("jaehyuk_recovery", GameState.turn, GameState.flags)
	return id if WEEKS.get(id) == GameState.turn else ""


static func _row(id: String) -> Dictionary:
	for row in GameState.flags.get(FLOW.STATE_KEY,{}).get("read_receipts",{}).get(str(WEEKS[id]),[]):
		if row.get("event_id") == id:
			return row
	return {}


static func active(id: String) -> bool:
	if not FLOW.is_full_run() or id not in SCENE.EPISODE:
		return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return (chain.get("deadline_id") == id and chain.get("turn") == WEEKS[id]) or _row(id).has("deadline")


static func _current(id: String) -> bool:
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	var pending: Array = chain.get("pending_event_ids",[])
	return active(id) and chain.get("turn") == GameState.turn and not pending.is_empty() and pending[0] == id


static func _stamp(id: String, path: String) -> Dictionary:
	var start := _row(SCENE.PITCH)
	var train := preload("res://systems/FamilyDoorMemory.gd").received_scarf()
	var contact: bool = GameState.flags.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false) or FILM.read("arc_intro_04_hyunsu")
	var stamp := {"path":path,"home":ImageRegistry._housing_background_id(GameState.housing),
		"payment":int(start.get("choice_index",-1))}
	match id:
		SCENE.PITCH:
			var phone := FILM.choice_receipt(HISTORY.PHONE)
			stamp.train = train
			stamp.pears = phone.get("turn") == 96 and phone.has("family_door")
			stamp.answered = GameState.cast.get("jaehyuk",{}).get("flags",{}).get("answered_mother",false)
			stamp.card = FILM.choice_receipt("arc_jaehyuk_02b_favor").get("turn") == 80
		SCENE.SUPPER:
			var locker := FILM.choice_receipt(LOCKER.OFFER)
			stamp.envelope = locker.get("turn") == 4 and locker.get("choice_index") == 1
			stamp.friend = contact
		SCENE.WARNING:
			stamp.train = train
			stamp.friend = contact if stamp.payment == 2 else _row(SCENE.SUPPER).get("deadline",{}).get("friend",false)
			stamp.books = FILM.read("arc_hyunsu_new_path")
	return stamp


static func valid_record(id: String, week: int, index: int, stamp: Variant) -> bool:
	if not stamp is Dictionary or WEEKS.get(id) != week or stamp.get("home") not in HISTORY.HOMES:
		return false
	var path: Variant = stamp.get("path")
	if not path is String or not HISTORY._index(index,2 if id == SCENE.SUPPER else 3):
		return false
	var fields: Array
	match id:
		SCENE.PITCH:
			if stamp.get("payment") != -1 or path not in ["00","01","02","10","11","12"]:
				return false
			fields = ["train","answered","pears","card"]
		SCENE.SUPPER,SCENE.WARNING:
			if path != "" or not HISTORY._index(stamp.get("payment"),2 if id == SCENE.SUPPER else 3):
				return false
			fields = ["envelope","friend"] if id == SCENE.SUPPER else ["train","friend","books"]
	for key in fields:
		if not stamp.get(key) is bool:
			return false
	return stamp.size() == fields.size() + 3


static func _same(saved: Variant, expected: Variant) -> bool:
	if not saved is Dictionary or not expected is Dictionary or not saved.has("payment"):
		return false
	var clean: Dictionary = saved.duplicate()
	if not HISTORY._index(clean.payment,3) and clean.payment != -1:
		return false
	clean.payment = int(clean.payment)
	var copy: Dictionary = expected.duplicate()
	copy.payment = int(copy.get("payment",-2))
	return clean == copy


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.id
	if not active(id):
		return {} if context.has("deadline") else source
	if context.get("event_id",id) != id:
		return {}
	if result:
		var row := _row(id)
		if row.is_empty():
			for entry in GameState.event_log:
				if entry.get("turn") == GameState.turn and entry.get("event_id") == id:
					row = entry
					break
		var answer := int(row.get("choice_index",-1))
		var paid: Variant = row.get("deadline")
		if context.get("pending_result_choice_index") != answer or not _same(context.get("deadline"),paid) \
				or not valid_record(id,GameState.turn,answer,paid):
			return {}
		var stamp: Dictionary = paid.duplicate()
		stamp.payment = int(stamp.payment)
		return SCENE.menu(id,stamp,lang,answer)
	if not _current(id) or not context.get("deadline",{}) is Dictionary:
		return {}
	var path: Variant = context.get("deadline",{}).get("path","")
	if not path is String or (id != SCENE.PITCH and path != "") or path not in ["","0","1","00","01","02","10","11","12"]:
		return {}
	var stamp := _stamp(id,path)
	if context.has("deadline") and not _same(context.deadline,stamp):
		return {}
	return SCENE.menu(id,stamp,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if not event.has("deadline") or event.has("family_result_pages"):
		return {}
	var live := resume(event,event,false,lang)
	if live.is_empty() or not live.has("deadline") or live.choices != event.choices or not HISTORY._index(index,live.choices.size()):
		return {}
	var stamp: Dictionary = live.deadline
	if live.choices[index].get("scene_prompt",false):
		stamp.path += str(index)
		return SCENE.menu(event.id,stamp,lang)
	return SCENE.menu(event.id,stamp,lang,index)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.id
	if not active(id):
		return not event.has("deadline")
	for row in GameState.event_log:
		if row.get("event_id") == id and row.get("turn") == GameState.turn:
			return false
	var index: int = event.get("choices",[]).find(choice)
	if not _current(id) or not valid_record(id,GameState.turn,index,event.get("deadline")):
		return false
	var stamp := _stamp(id,event.deadline.path)
	return stamp == event.deadline and SCENE.menu(id,stamp,lang).choices == event.choices


static func proof(id: String, index: int) -> Dictionary:
	for row in GameState.event_log:
		if row.get("event_id") == id and row.get("turn") == GameState.turn and row.get("choice_index") == index:
			if valid_record(id,GameState.turn,index,row.get("deadline")):
				return row.deadline.duplicate()
	return {}
