extends "res://tools/Chapter5FinaleRouteCheck.gd"
## Prepared calendar, real choices, wallet, save and live room controls.
## Only run under the pre-autoload QA bootstrap.
const MV := preload("res://systems/MonthVisits.gd")
const SV := MV.V
const WALLET := MV.K
const CAL := WALLET.FLOW
const CITY := preload("res://systems/SeoulOuting.gd")
const PATHS := preload("res://systems/LifePaths.gd")
const YEAR5 := preload("res://systems/YearFiveChoices.gd")
var fixture := preload("res://tools/ManualSaveCheck.gd").new()
var seed_state: Dictionary
var mg
var shots := 0


func _on_week(at: int) -> void:
	GameState.flags.erase("full_story_month_cash_view")
	fixture._production_prepared_owner(GameState.serialize().duplicate(true),at)


func _close(at: int) -> void:
	_on_week(at+1)
	GameState.flags.full_story_month_cash_view={"pending":{"closing_turn":at}}
	_expect(WALLET.open_receipt(at),"invalid receipt W%d"%at)


func _pick(at: int, id: String, index: int) -> void:
	_on_week(at)
	var event: Dictionary = DataRegistry.find_event(id)
	_expect(GameState.apply_choice(event,event.choices[index]),"choice "+id)


func _start() -> void:
	GameState.call("_restore_serialized_snapshot_exact",seed_state.duplicate(true))
	GameState.money=1000000
	_pick(110,SV.DEPART,0)
	_pick(145,SV.CALL,1)
	_pick(165,SV.SEOUL,0)


func _reply(at: int, action: String) -> void:
	_close(at)
	var page := MV.offer("jiyeon",at)
	var charge: int=MV.COST.get(action,0)
	var cash: float=GameState.money
	_expect(page!="" and MV.commit("jiyeon",page,action,at),"could not send "+action+" at "+str(at))
	_expect(not MV.commit("jiyeon",page,action,at) and GameState.money==cash-charge,"duplicate "+action)
	_expect(MV.offer("jiyeon",at)=="","twice in one month "+action)


func _scenarios() -> void:
	_start()
	_expect(SV.jiyeon_status()!="together","visit implies a couple")
	for w in range(168,193,4):
		_expect(CITY.companion(w)=="" and not PATHS._active("jiyeon"),"together pre-return")
	_reply(168,"call")
	_close(172)
	GameState.money=17999
	_expect(not MV.commit("jiyeon","share","parcel",172) and GameState.money==17999,"unfunded gift")
	GameState.money=1000000
	_reply(172,"parcel")
	_reply(176,"plan")
	_close(180)
	_expect(not MV.commit("jiyeon","date","plan",176) and not MV.commit("jiyeon","platform","letter",180),"stale page or action")
	_reply(180,"walk")
	_expect(MV.expenses(173,184)==138000 and MV.expenses(181,184)==120000 and MV.expenses(185,188)==0,"expense period")
	_expect(SaveManager.load_game(0),"reload")
	_expect(MV.history("jiyeon",180).size()==4 and GameState.money==862000 and MV.offer("jiyeon",180)=="","reload lost money or receipt")
	_expect(MV.memory()==MV.line("returnwalk") and YEAR5.description(SV.RETURN,"").contains(MV.memory()),"return echo")
	_reply(184,"morning")
	_pick(193,SV.RETURN,0)
	_close(196)
	_expect(SV.partner()=="jiyeon" and CITY.companion()=="" and WALLET.partner()=="" and MV.offer("jiyeon",196)=="opening","premature opening")
	_expect(not WALLET.pair_photo("jiyeon",WALLET.styles("jiyeon")[0],0,196),"premature photo")
	_expect(not CITY.remember(CITY.M.season(196),196,"jiyeon","a"),"premature walk")
	_close(200)
	_expect(CITY.companion()=="jiyeon" and WALLET.partner()=="jiyeon" and PATHS._active("jiyeon"),"did not open")
	_expect(CITY.remember(CITY.M.season(200),200,"jiyeon","a"),"valid invitation")
	_expect(WALLET.pair_photo("jiyeon",WALLET.styles("jiyeon")[0],0,200),"valid photo")
	_expect(MV.memory(true)==MV.line("endwalk"),"missed epilogue")
	_start()
	_pick(199,SV.RETURN,1)
	_expect(SV.jiyeon_status()=="apart" and SV.partner()=="" and MV.offer("jiyeon",200)=="","declined")
	_expect(mg._resolved_ending_description({"id":"ordinary_life","description":"original"})=="original","false couple ending")
	GameState.event_log.clear()
	_expect(SV.jiyeon_status()=="apart","history trimmed")
	_start()
	_reply(168,"letter")
	_reply(172,"audio")
	_reply(176,"screen")
	_expect(GameState.money==1000000 and MV.memory(true)==MV.line("endvideo"),"free path")
	_start()
	_reply(168,"call")
	_reply(172,"audio")
	_reply(176,"plan")
	_close(184)
	_expect(MV.offer("jiyeon",184)=="date" and not MV.commit("jiyeon","platform","desk",184),"missed train")
	_reply(188,"resume")
	_reply(192,"answer")
	_start()
	_reply(168,"letter")
	_reply(180,"space")
	_expect(MV.offer("jiyeon",184)=="","asked for space")
	_start()
	GameState.flags.jiyeon_romance_started=true
	_close(168)
	_expect(WALLET.partner()=="" and not PATHS._active("jiyeon") and not WALLET.pair_photo("jiyeon",WALLET.styles("jiyeon")[0],0,168),"inconsistent legacy save")
	_expect(mg._date_milestone_id("jiyeon",3)=="" and not mg._gift_eligible("jiyeon"),"legacy leak")
	_start()
	_pick(199,SV.RETURN,0)
	_expect(SV.busan(200) and not SV.busan(201),"delayed opening")
	_start()
	_pick(193,SV.NEWS,0)
	_expect(SV.jiyeon_status()=="apart" and CITY.companion(220)=="","news route")
	_start()
	GameState.flags.daeun_romance_started=true
	_expect(MV.offer("jiyeon",168)=="" and CITY.companion(168)=="daeun","other partner")
	GameState.flags.arc_daeun_hometown_1_seen=true
	_expect(CITY.companion(168)=="" and MV.offer("daeun",168)=="daeunPhone","away Daeun")
	GameState.flags.arc_daeun_hometown_2_seen=true
	_expect(CITY.companion(172)=="daeun","home Daeun")
	GameState.call("_restore_serialized_snapshot_exact", seed_state.duplicate(true))
	GameState.flags.daeun_romance_started = true
	_pick(122, "arc_daeun_hometown_1", 0)
	_expect(not SV.hometown(121) and SV.hometown(122), "train week")
	_pick(123, "arc_daeun_hometown_2", 0)
	_expect(SV.hometown(123) and CITY.companion(123) == "", "still at the table")
	_pick(123, "arc_daeun_hometown_table_hands", 0)
	_pick(123, "arc_daeun_hometown_table_decision", 1)
	_expect(SV.hometown(122) and not SV.hometown(123), "night bus timing")
	_expect(CITY.companion(124) == "daeun", "after night bus")
	for key in GameState.DAEUN_CHOICE_SEPARATION_FLAGS+SV.DA_END:
		GameState.flags[key]=true
		_expect(CITY.companion()=="" and MV.offer("daeun",172)=="" and not PATHS._active("daeun"),"separation "+key)
		GameState.flags.erase(key)
	for pid in SV.BLOCKED:
		GameState.apply_cast_effect(pid,{"met":true})
		for key in SV.BLOCKED[pid]:
			GameState.flags[key]=true
			_expect(SV.channel(pid,160)=="" and MV.offer(pid,160)=="","exit "+key)
			GameState.flags.erase(key)
	GameState.flags.father_passed=true
	GameState.flags.hyunsu_pass_news_seen=true
	GameState.apply_cast_effect("hyunsu",{"stage":"passed","met":true})
	_expect(SV.channel("father",172)=="" and SV.channel("hyunsu",172)=="phone","death vs exam")
	_expect(SV.channel("unknown",172)=="" and not GameState.cast.has("unknown"),"unmet")
	for key in MV.WORDS.data:
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			_expect(not str(MV.WORDS.data[key].get(lang,"")).is_empty(),"copy "+key+"/"+lang)


func _dawn_receipt() -> void:
	GameState.call("_restore_serialized_snapshot_exact", seed_state.duplicate(true))
	_close(168)
	GameState.flags.daeun_romance_started = true
	GameState.flags[MV.DAWN_COUNT] = 4
	var prior := MetaProgression.data.duplicate(true)
	var contacts := GameState.contact_counts.duplicate()
	_expect(SaveManager.autosave(), "before dawn attempt")
	SaveManager.set_meta("_qa_fail_next_primary_replacement", true)
	_expect(not MV.commit("daeun","daeun","daeun",168), "accepted unsaved contact")
	_expect(MV.dawn_count() == 4 and GameState.contact_counts == contacts and
			MV.offer("daeun",168) == "daeun" and MetaProgression.data == prior, "contact rollback")
	var dawn: bool = mg._is_real_dawn()
	_expect(MV.commit("daeun","daeun","daeun",168), "contact retry")
	var n := MV.dawn_count()
	if dawn == mg._is_real_dawn():
		_expect(n == (5 if dawn else 4), "wrong contact hour")
	_expect(not MV.commit("daeun","daeun","daeun",168), "duplicate nighttime reply")
	_expect(MV.history("daeun",168).size() == 1 and MV.dawn_count() == n, "reading reply counted")
	_expect(MetaProgression.is_achievement_unlocked("dawn_people") == (n == 5), "early or missing award")
	MetaProgression.load_meta()
	_expect(SaveManager.load_game(0) and MV.dawn_count() == n, "contact reload")
	_expect(MetaProgression.play_awards().count("dawn_people") == int(n == 5), "missing display on reload")
	print("DAWN_REPLY_OK ", n)


func _other_people() -> void:
	GameState.call("_restore_serialized_snapshot_exact",seed_state.duplicate(true))
	_pick(110,SV.DEPART,0)
	_reply(112,"bag")
	_expect(MV.offer("jiyeon",116)=="","no repeated arrival")
	_pick(145,SV.CALL,1)
	_reply(148,"cheer")
	_pick(165,SV.SEOUL,0)
	_reply(168,"call")
	_expect(not MV.commit("jiyeon","sound","letter",168),"reentry spent twice")
	_start()
	_close(168)
	GameState.flags.arc_minjun_first_call_seen=true
	GameState.flags.got_minseo_card=true
	GameState.flags.daeun_romance_started=true
	GameState.housing="gosiwon"
	GameState.current_job={"id":"job_03"}
	for pid in MV.PEOPLE:
		if pid=="jiyeon": continue
		GameState.apply_cast_effect(pid,{"met":true})
		var page := MV.offer(pid,168)
		_expect(page!="" and MV.WORDS.data.has("ask"+page) and MV.WORDS.data.has("did"+page),"unpresentable "+pid)
	_expect(MV.commit("father","father","father",168),"call home")
	_expect(MV.commit("daeun","daeun","daeun",168),"meet Daeun")
	_close(172)
	GameState.flags.father_passed=true
	GameState.flags.daeun_divorced=true
	GameState.flags.job_started_turn=170
	GameState.housing="oneroom"
	_expect(MV.offer("father",172)=="" and MV.history("father",172).size()==1,"father memory")
	_expect(MV.offer("daeun",172)=="" and MV.history("daeun",172).size()==1,"separation memory")
	_expect(MV.offer("boss",172)=="" and MV.offer("goshiwon_owner",172)=="","former address or manager")
	_expect(MV.offer("hyunsu",172)=="hyunsuPhone","former neighbor")
	_expect(not MV.commit("father","father","father",172) and not MV.commit("daeun","daeun","daeun",172),"stale contacts")
	_expect(MV.offer("mother",172)=="mother","mother after bereavement")
	_start()
	_close(168)
	GameState.flags.arc_minjun_first_call_seen=true
	GameState.flags.father_crisis_stabilized=true
	_expect(MV.offer("father",168)=="care","hospital phone")
	GameState.flags.daeun_romance_started=true
	GameState.flags.arc_daeun_year4_quiet_seen=true
	_expect(MV.commit("daeun","lunch","lunch",168),"window seat")
	_close(172)
	_expect(MV.history("daeun",172).size()==1 and MV.offer("daeun",172)=="","repeated lunch")
	GameState.flags.month_visits["168"]["jiyeon"]={"page":"lunch","action":"lunch"}
	_expect(MV.history("jiyeon",172).is_empty(),"crossed threads")
	LocaleManager.set_language("ko")
	GameState.flags={"daeun_romance_started":true, "daeun_together_path":true}
	GameState.current_job={"id":"job_03"}
	GameState.money=1000000
	GameState.mental=95
	var present: String=mg._month_narration()
	_expect(present.contains("다은"),"missing local partner line")
	GameState.flags.arc_daeun_hometown_1_seen=true
	_expect(mg._month_narration()!=present,"presence while away")
	GameState.flags.daeun_divorced=true
	_expect(not mg._month_narration().contains("다은"),"former partner in room")
	var copy:=GameState.flags.duplicate(true)
	for customer in MV.PEOPLE: SV.channel(customer,168)
	_expect(copy==GameState.flags,"read modified facts")


func _bounds(node: Node) -> void:
	if node is Control and node.is_visible_in_tree() and (node is Label or node is Button):
		var rect: Rect2=node.get_global_rect()
		var size:=get_viewport().get_visible_rect().size
		_expect(rect.end.x<=size.x+1 and rect.end.y<=size.y+1 and rect.position.y>=-1,"offscreen "+node.text)
		if node is Button:
			var extent: float=node.get_theme_font("font").get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
			_expect(extent<=rect.size.x-4,"button overflow "+node.text)
	for child in node.get_children(): _bounds(child)


func _check_card_date(room: Node, expected: String) -> void:
	var header:=room.find_child("CardStamp",true,false) as Label
	_expect(header!=null and header.text==expected,"wrong date on "+expected+" card")


func _view(node: Node, tag: String) -> void:
	for tick in 3: await get_tree().process_frame
	_bounds(node)
	var directory := OS.get_environment("VISIT_SHOTS")
	if directory!="" and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(directory.path_join(LocaleManager.language+"_"+tag+".png"))
	shots+=1


func _ui() -> void:
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		_start()
		_reply(168,"call")
		_reply(172,"parcel")
		_close(176)
		var date:=preload("res://scenes/ui/EveningRoom.gd").new()
		date.week=176
		date.stamp="2029   ·   08"
		add_child(date)
		date._thread("jiyeon")
		await _view(date,"plan")
		date.items.reply_plan.pressed.emit()
		_expect(GameState.money==982000,"planning charged fare")
		date.queue_free()
		await get_tree().process_frame
		_close(180)
		var room:=preload("res://scenes/ui/EveningRoom.gd").new()
		room.week=180
		room.stamp="2029   ·   09"
		add_child(room)
		await _view(room,"home")
		_expect(not room.items.has("lover"),"studio while away")
		room.items.contacts.pressed.emit()
		await _view(room,"contacts")
		room.items.jiyeon.pressed.emit()
		await _view(room,"trip")
		room.items.reply_desk.pressed.emit()
		await _view(room,"fare")
		_expect(room.items.back.has_focus(),"paid confirmation defaults to pay")
		room._back()
		_expect(GameState.money==982000,"cancel paid")
		room.items.reply_desk.pressed.emit()
		room.items.pay.pressed.emit()
		await _view(room,"busan")
		_expect(MV.memory(true)==MV.line("enddesk") and GameState.money==862000,"live fare")
		room.items.prev.pressed.emit()
		await _view(room,"past")
		_check_card_date(room,"2029.08")
		room.items.next.pressed.emit()
		_check_card_date(room,"2029.09")
		room._back()
		room._back()
		_expect(room.items.contacts.has_focus(),"lost return focus")
		room.queue_free()
		await get_tree().process_frame
		_close(184)
		var next:=preload("res://scenes/ui/EveningRoom.gd").new()
		next.week=184
		next.stamp="2029   ·   10"
		add_child(next)
		next._thread("jiyeon")
		await _view(next,"after")
		next.queue_free()
		await get_tree().process_frame
		_pick(193,SV.RETURN,0)
		_close(200)
		var both:=preload("res://scenes/ui/EveningRoom.gd").new()
		both.week=200
		both.stamp="2030   ·   02"
		add_child(both)
		_expect(both.items.has("lover"),"returning companion")
		await _view(both,"couple")
		both.queue_free()
		await get_tree().process_frame


func _ready() -> void:
	var qa := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file()!=qa:
		get_tree().quit(1)
		return
	GameState.start_new_game()
	AudioManager.sfx_enabled=false
	_expect(CAL.initialize_fresh_run(),"fresh")
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	seed_state=GameState.serialize().duplicate(true)
	mg=load("res://scenes/MainGame.gd").new()
	_scenarios()
	_dawn_receipt()
	_other_people()
	await _ui()
	_failures.append_array(fixture._failures)
	fixture.free()
	mg.free()
	await _release_audio_for_exit()
	_expect(shots==45,"incomplete UI coverage, saw "+str(shots))
	for item in _failures: push_error(item)
	if _failures.is_empty(): print("MONTH_VISITS_CHECK_OK views=",shots)
	else: print("MONTH_VISITS_CHECK_FAIL ",_failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)
