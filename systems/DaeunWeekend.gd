extends RefCounted
## Never upgrade an in-progress visit or infer a memory from an unlock in
## another game. Store the facts that were used to render this conversation.
const SCENE := preload("res://systems/DaeunWeekendScene.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const HISTORY := preload("res://systems/FamilyDoorHistory.gd")
const AUTUMN := preload("res://systems/AutumnMeetings.gd")


static func due() -> bool:
	if GameState.turn != SCENE.WEEK or not FLOW.is_full_run():
		return false
	return preload("res://systems/StoryScheduler.gd").pick("daeun_future",GameState.turn,GameState.flags) == SCENE.ID


static func active() -> bool:
	if not FLOW.is_full_run() or GameState.turn != SCENE.WEEK:
		return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("turn") == SCENE.WEEK and chain.get("daeun_weekend",false) and SCENE.ID in chain.get("roots",[])


static func _current() -> bool:
	var pending: Array = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{}).get("pending_event_ids",[])
	return active() and not pending.is_empty() and pending.front() == SCENE.ID


# JSON save numbers deserialize as floats. Array membership would lose
# an answer of 0.0 (returned) or 1.0 (kept) when reopening a save.
static func _paper_read(answer: Variant, week: Variant) -> bool:
	return HISTORY._index(answer,2) and HISTORY._index(week,49) and week >= 1


static func _stamp(path: String) -> Dictionary:
	var visit := FILM.choice_receipt(AUTUMN.SCENES.sep)
	var answers: Variant = visit.get("autumn_answers","")
	var together: bool = AUTUMN.valid_receipt(AUTUMN.SCENES.sep,int(visit.get("turn",0)),answers) \
			and answers.length() == 5 and answers.ends_with("1")
	var paper := FILM.choice_receipt("ep4_receipt")
	var saw := _paper_read(paper.get("choice_index"),paper.get("turn"))
	if paper.is_empty():
		var entry: Dictionary = GameState.story_facts.get("scenes",{}).get("ep4_receipt",{})
		saw = _paper_read(entry.get("choice"),entry.get("last_week"))
	return {"path":path,"together":together,"receipt":saw,
		"home":ImageRegistry._housing_background_id(GameState.housing)}


static func valid_record(id: String, week: int, answer: int, stamp: Variant) -> bool:
	return id == SCENE.ID and week == SCENE.WEEK and stamp is Dictionary and stamp.size() == 4 \
			and stamp.get("home") in HISTORY.HOMES and stamp.get("receipt") is bool \
			and stamp.get("together") is bool and stamp.get("path") is String \
			and SCENE.final_choice(stamp.path,answer)


static func _paid() -> Dictionary:
	for row in GameState.event_log:
		if row.get("event_id") == SCENE.ID and row.get("turn") == SCENE.WEEK:
			return row
	return {}


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	if not active():
		return {} if context.has("weekend") else source
	if source.get("id") != SCENE.ID or context.get("event_id",SCENE.ID) != SCENE.ID:
		return {}
	var paid := _paid()
	if result:
		var answer := int(paid.get("choice_index",-1))
		if context.get("pending_result_choice_index") != answer or context.get("weekend") != paid.get("weekend") \
				or not valid_record(SCENE.ID,GameState.turn,answer,paid.get("weekend")):
			return {}
		return SCENE.menu(paid.weekend,lang,answer)
	if not _current() or not paid.is_empty() or not context.get("weekend",{}) is Dictionary:
		return {}
	var path: Variant = context.get("weekend",{}).get("path","")
	if not path is String or not SCENE.valid_path(path):
		return {}
	var stamp := _stamp(path)
	if context.has("weekend") and context.weekend != stamp:
		return {}
	return SCENE.menu(stamp,lang)


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if not event.has("weekend") or event.has("family_result_pages") or index not in [0,1]:
		return {}
	var live := resume(event,event,false,lang)
	if not live.has("weekend") or live.choices != event.get("choices"):
		return {}
	if SCENE.final_choice(live.weekend.path,index):
		return SCENE.menu(live.weekend,lang,index)
	live.weekend.path += str(index)
	return SCENE.menu(live.weekend,lang)


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	if not active():
		return not event.has("weekend")
	if not _current() or not _paid().is_empty():
		return false
	var index: int = event.get("choices",[]).find(choice)
	if not valid_record(event.id,GameState.turn,index,event.get("weekend")):
		return false
	var stamp := _stamp(event.weekend.path)
	return stamp == event.weekend and event == SCENE.menu(stamp,lang,index)


static func proof(index: int) -> Dictionary:
	var row := _paid()
	if row.get("choice_index") == index and valid_record(SCENE.ID,GameState.turn,index,row.get("weekend")):
		return row.weekend.duplicate()
	return {}


# Keep the two gallery entries separate. The old gallery deliberately
# preserves the first valid recording across runs, including the train.
const NIGHT := "arc_daeun_first_night"


static func remember(event: Dictionary, answer: int, source: int) -> void:
	if source != event.family_result_pages.size()-1 or not active() or proof(answer) != event.weekend:
		return
	var roots := [SCENE.ID]
	if not SCENE.at_door(event.weekend.path):
		roots.append(NIGHT)
	for root in roots:
		GameState.record_run_scene_seen(root)
		MetaProgression.record_scene_replay_pair(root,{
			"scene_id":root,"schema":MetaProgression.SCENE_REPLAY_SCHEMA,
			"player_name":GameState.player_name,"housing":GameState.housing,
			"turn":GameState.turn,"moral_tint":GameState.moral_tint,
			"weekend":event.weekend.duplicate(),"weekend_answer":answer})


static func valid_memory(snapshot: Dictionary) -> bool:
	var id: String = snapshot.get("scene_id","")
	var answer: Variant = snapshot.get("weekend_answer")
	if id not in [SCENE.ID,NIGHT] or not HISTORY._index(answer,2) or snapshot.get("turn") != SCENE.WEEK:
		return false
	if not valid_record(SCENE.ID,SCENE.WEEK,int(answer),snapshot.get("weekend")):
		return false
	return id == SCENE.ID or not SCENE.at_door(snapshot.weekend.path)


static func replay(snapshot: Dictionary, lang: String) -> Dictionary:
	if not valid_memory(snapshot):
		return {}
	var stamp: Dictionary = snapshot.weekend.duplicate()
	var answer := int(snapshot.weekend_answer)
	var rows := SCENE.memory_rows(stamp,answer,snapshot.scene_id == NIGHT)
	var body := SCENE._passage(rows,lang,stamp.receipt)
	return {"id":snapshot.scene_id, "weekend":stamp, "family_pages":body.pages,
		"description":body.text, "background":SCENE.STAGE.cut(body.pages.front(),stamp.home).background,
		"choices":[{"text":preload("res://locale/autumn_meetings.json").data.continue_label[lang]}]}
