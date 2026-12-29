extends Node
## Exercise the production resolver and settlement, starting from a prepared
## W109. These fixtures do not replace the full, unmodified campaign traces.
const F := preload("res://systems/FullStoryFlow.gd")
const P := preload("res://systems/HanRiverPicnic.gd")
var prefix: Dictionary
var failure := "prepare"


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _prepare() -> bool:
	GameState.start_new_game()
	if not F.initialize_fresh_run(): return false
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	fixture._production_prepared_owner(GameState.serialize().duplicate(true),109)
	var ok: bool = fixture._failures.is_empty()
	fixture.free()
	if not ok: return false
	GameState.money = 300
	var flags := GameState.flags
	flags.arc_intro_hyunsu_seen = true
	flags.arc_hyunsu_new_path_seen = true
	if not P.due(): return false
	for key in ["daeun_romance_started","jiyeon_exam_accepted","jiyeon_romance_started",
			"hyunsu_passed","hyunsu_departure_meal","hyunsu_picnic_seen"]:
		flags[key] = true
		if P.due(): return false
		flags.erase(key)
	GameState.money = 299
	if P.due(): return false
	GameState.money = 300
	prefix = GameState.serialize().duplicate(true)
	return true


func _play(lang: String, reply: int, location: int, bits: int) -> bool:
	GameState.load_from_dict(prefix.duplicate(true))
	LocaleManager.language = lang
	var f := GameState.flags
	f.autumn_store_seen = true
	f.daeun_let_her_go = bool(bits & 1)
	f.autumn_package_seen = bool(bits & 2)
	GameState.cast["jaehyuk"] = {"flags":{"first_train":bool(bits & 4)}}
	GameState.event_log.append({"turn":100,"event_id":"arc_jaehyuk_03_pitch","deadline":{},
		"choice_index":location if bits & 8 else 2})
	GameState.events_seen += 1
	var roots := ["arc_35_orthodox_weight"]
	failure = "calendar"
	if not F.begin_chain(roots) or roots.front() != P.ID or not F.valid_session(): return false
	var raw: Dictionary = DataRegistry.find_event(P.ID)
	var event := P.resume(raw,{},false,lang)
	failure = "offer"
	if event.is_empty() or event.choices.size() != 2 or event.description.contains(P.line(17,lang)) != bool(bits & 1) \
			or event.description.contains(P.line(18,lang)) != bool(bits & 2): return false
	if GameState.apply_choice(event,event.choices[reply]) or GameState.apply_choice(raw,raw.choices[0]): return false
	failure = "reply"
	event = P.advance(event,reply,lang)
	if event.is_empty() or not event.description.contains(P.line(20 if reply == 0 else 24,lang)) \
			or not event.description.contains(P.line(36 if bits & 4 else -1,lang)) or GameState.money != 300: return false
	var ctx := {"event_id":P.ID,"picnic":event.picnic}
	if P.resume(raw,JSON.parse_string(JSON.stringify(ctx)),false,lang) != event: return false
	var changed := ctx.duplicate(true)
	changed.picnic.train = not changed.picnic.train
	if not P.resume(raw,changed,false,lang).is_empty(): return false
	failure = "settlement"
	event = P.advance(event,location,lang)
	if not event.has("family_result_pages"): return false
	var choice: Dictionary = event.choices[location]
	if choice.result_text.contains(P.line(46,lang)) != bool(bits & 8): return false
	var altered := event.duplicate(true)
	altered.choices[location].effects.money = 999
	if GameState.apply_choice(altered,altered.choices[location]): return false
	EventManager.current_event = event
	if not EventManager.resolve_current_event(location) or GameState.apply_choice(event,choice): return false
	failure = "close"
	if GameState.money != 0 or not f.get("hyunsu_sunday_call",false) or not f.get(["hyunsu_photo_by_goal","hyunsu_photo_by_door"][location],false): return false
	if not F.close_result(P.ID,location) or not F.close_result(P.ID,location): return false
	failure = "save"
	ctx.pending_result_choice_index = location
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or P.due() or GameState.money != 0 or P.resume(raw,ctx,true,lang) != event: return false
	ctx.picnic.reply = str(1-reply)
	return P.resume(raw,ctx,true,lang).is_empty()


func _run() -> void:
	if _prepare():
		var count := 0
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			for bits in 64:
				if not _play(lang,(bits >> 4) % 2,(bits >> 5) % 2,bits % 16):
					push_error("PICNIC_CHECK_FAIL %s %d %s" % [lang,bits,failure])
					get_tree().quit(1)
					return
				count += 1
		print("PICNIC_CHECK_OK ",count)
		get_tree().quit(0)
		return
	push_error("PICNIC_CHECK_FAIL "+failure)
	get_tree().quit(1)
