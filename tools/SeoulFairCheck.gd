extends "res://tools/SeoulAlbumCheck.gd"
const GAME:=preload("res://systems/SeoulFairPlay.gd")


func _solve(game: GAME, assist: bool=false) -> void:
	for step in 120:
		if game.won: break
		if assist: game.hint()
		if not game.choose(game.cursor if assist else game.optimal()): break
	_expect(game.won and game.count>0 and game.helped==assist,"play "+game.board_key())


func _all_boards() -> void:
	var count:=0
	var max_score: Array=[0,0,0,0]
	for at in range(4,241,4):
		var guests:=0
		for i in 4:
			guests+=int(GAME.guest(i,at))
			for expert in [false,true]:
				var game:=GAME.new(i,at,expert)
				var twin:=GAME.new(i,at,expert)
				_expect(game.targets==twin.targets and game.streets==twin.streets and game.wind==twin.wind,"reroll")
				_expect(not game.commit() and not game.choose(-1),"invalid play")
				_solve(game,true)
				_solve(twin)
				_expect(twin.count==game.count and not game.commit(),"stale or altered")
				max_score[i]=maxi(max_score[i],game.count)
				count+=1
		_expect(guests==1,"guest rotation")
	print("FAIR_BOARDS ",count," max optimal ",max_score)


func _save_cases() -> void:
	_fresh()
	var clock:int=GameState.turn
	for at in [52,60,72,84]:
		_close(at)
		_expect(SaveManager.autosave(),"closed receipt")
		for i in 4:
			var g:=GAME.new(i,at)
			var x:=GAME.new(i,at,true)
			if at==52 and not GAME.guest(i,at):
				_solve(x)
				_expect(not x.commit(),"guest bypass")
			_expect(not GAME.wear(g.pin_id(),at),"unearned")
			_solve(g,true)
			_expect(g.commit() and not g.best() and g.commit(),"assisted")
			g=GAME.new(i,at)
			_solve(g)
			_expect(g.commit() and g.best()==g.count and GAME.rank(g.pin_id())==1,"record")
			if at>52:
				var guided:=GAME.new(i,at,true)
				_solve(guided,true)
				_expect(guided.commit() and GAME.rank(g.pin_id())==1 and not guided.best(),"guided gold")
				_solve(x)
				_expect(x.commit() and GAME.rank(g.pin_id())==2 and g.commit() and GAME.rank(g.pin_id())==2,"gold")
			_expect(GAME.wear(g.pin_id(),at) and GAME.selected()==g.pin_id(),"wear")
		_expect(GameState.turn==at+1 and GameState.money==1000000,"time or charge")
	_expect(GAME.total()==16 and not GAME.wear(0,72),"case / stale")
	MetaProgression.load_meta()
	print("FAIR_DISK pins=",GAME.total()," equipped=",GAME.selected()," type=",typeof(GAME.case_data().get("14")))
	_expect(GAME.total()==16 and GAME.selected()==14 and GAME.rank(14)==2 and GAME.new(3,84,true).best()>0,"case reload")
	_expect(SaveManager.load_game(0) and GAME.first(1,84)==52,"restore visit")
	_expect(GAME.wear(-1,84) and GAME.selected()==-1,"remove")
	GameState.call("_restore_serialized_snapshot_exact",seed_state.duplicate(true))
	_expect(GameState.turn==clock and GAME.total()==16 and GAME.first(1,84)==0,"separate runs")
	MetaProgression.data[WALLET.KEY]={GAME.STORE:{"wear":16,"16":1,"0":true,"1":-1}}
	_expect(GAME.total()==0 and GAME.selected()==-1,"bad case")
	_fresh()
	print("FAIR_SAVE_CASES 16")


func _ready() -> void:
	var qa:=OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file()!=qa:
		get_tree().quit(1)
		return
	await get_tree().process_frame
	if DisplayServer.get_name()=="headless": await _first_month()
	GameState.start_new_game()
	AudioManager.sfx_enabled=false
	_expect(CAL.initialize_fresh_run(),"fresh")
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	seed_state=GameState.serialize().duplicate(true)
	_all_boards()
	_save_cases()
	for lang in LANGS: await _pages(lang)
	_expect(shots==116,"views "+str(shots))
	_failures.append_array(fixture._failures)
	fixture.free()
	await _release_audio_for_exit()
	for failure in _failures: push_error(failure)
	if _failures.is_empty(): print("FAIR_CHECK_OK ",shots)
	else: print("FAIR_CHECK_FAIL ",_failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)


func _shot(node: Node,tag: String) -> void:
	if LocaleManager.language in ["ko","en"]: await _view(node,tag)
	else:
		for tick in 3: await get_tree().process_frame
		_bounds(node)
		shots+=1


func _pages(lang: String) -> void:
	_fresh()
	LocaleManager.set_language(lang)
	for key in GAME.WORDS.data: _expect(not GAME.t(key).is_empty(),"empty "+key)
	for i in 4:
		var at: int=[60,76,88,96][i]
		var room:=_room(at)
		room.items.walk.pressed.emit()
		var guide:=room.trip
		if i==0:
			await _shot(room,"map")
			await _tap_pad(JOY_BUTTON_DPAD_UP)
			await _tap_pad(JOY_BUTTON_DPAD_UP)
			_expect(guide.items.pins.has_focus(),"pin case path")
			if guide.items.pins.has_focus():
				await _tap_pad(JOY_BUTTON_A)
				_expect(guide.mode=="fair" and guide.festival.page=="case","open from map")
				await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
				await _tap_pad(JOY_BUTTON_A)
				_expect(GAME.selected()==-1,"locked pin")
				await _tap_pad(JOY_BUTTON_B)
				_expect(guide.mode=="map" and guide.items.pins.has_focus(),"restore pin focus")
		guide.items[CITY.IDS[i]].pressed.emit()
		var name: String=GAME.GAMES[i]
		_expect(guide.items.play.has_focus(),"arrival")
		await _tap_pad(JOY_BUTTON_DPAD_RIGHT if i==2 else JOY_BUTTON_DPAD_LEFT)
		_expect(guide.items.fair.has_focus(),"side focus "+name)
		await _shot(room,name+"_visit")
		await _tap_pad(JOY_BUTTON_A)
		if guide.mode!="fair":
			_expect(false,"entry "+name)
			room.queue_free()
			await get_tree().process_frame
			continue
		var fair:=guide.festival
		_expect(fair.page=="lobby" and fair.buttons.start.has_focus(),"lobby "+name)
		await _shot(room,name+"_lobby")
		_expect(fair.buttons.has("expert")==GAME.guest(i,at),"early challenge")
		SaveManager.set_setting("reduce_motion",true)
		await _tap_pad(JOY_BUTTON_A)
		_expect(fair.page=="play" and not fair.game.hard,"play")
		await _shot(room,name+"_play")
		if i==3:
			_expect(fair.paper.sample and not fair.is_processing(),"static light order")
			await _tap_pad(JOY_BUTTON_A)
			_expect(not fair.paper.sample and fair.game.count==0,"hide order")
		if i==0:
			await _tap_pad(JOY_BUTTON_X)
			_expect(fair.game.helped and fair.game.cursor==fair.game.optimal(),"hint")
			await _tap_pad(JOY_BUTTON_Y)
			_expect(fair.game.helped and fair.game.count==0,"reset")
		if i==2:
			await _tap_pad(JOY_BUTTON_A)
			_expect(fair.game.status=="closed" and fair.game.count==0,"off road")
		if i==1:
			await _tap_pad(JOY_BUTTON_A)
			_expect(fair.game.source==0,"pour start")
			await _tap_pad(JOY_BUTTON_A)
			_expect(fair.game.source==-1 and not fair.game.count,"cancel")
		for step in 100:
			if fair.page!="play": break
			var cell:=fair.game.optimal()
			if i==0:
				await _tap_pad(JOY_BUTTON_X)
				await _tap_pad(JOY_BUTTON_A)
			elif i==1:
				var point:=InputEventMouseButton.new()
				point.button_index=MOUSE_BUTTON_LEFT
				point.pressed=true
				point.position=Vector2(112+168*cell,300)
				fair._point(point)
			elif i==3:
				for step_dir in absi(fair.game.cursor-cell):
					await _tap_pad(JOY_BUTTON_DPAD_RIGHT if cell>fair.game.cursor else JOY_BUTTON_DPAD_LEFT)
				await _tap_pad(JOY_BUTTON_A)
			else:
				fair._confirm(cell)
		_expect(fair.page=="end" and fair.game.won,"finish "+name)
		await _shot(room,name+"_finish")
		await _tap_pad(JOY_BUTTON_A)
		_expect(fair.page=="case" and GAME.rank(fair.pin)==1,"earned")
		await _tap_pad(JOY_BUTTON_A)
		_expect(GAME.selected()==fair.pin,"equipped")
		if i==3: await _shot(room,"case")
		await _tap_pad(JOY_BUTTON_B)
		_expect(fair.page=="lobby" and fair.buttons.pins.has_focus(),"case exit")
		await _tap_pad(JOY_BUTTON_B)
		_expect(guide.mode=="visit" and guide.items.fair.has_focus(),"no cancel bleed")
		await _tap_pad(JOY_BUTTON_B)
		await _tap_pad(JOY_BUTTON_B)
		_expect(room.page=="home" and room.items.walk.has_focus(),"home")
		if i==3: await _shot(room,"home")
		room.queue_free()
		await get_tree().process_frame
		SaveManager.set_setting("reduce_motion",false)
		room=_room(at+4)
		room.items.walk.pressed.emit()
		guide=room.trip
		guide._visit(i)
		guide._fair()
		fair=guide.festival
		_expect(fair.buttons.has("expert"),"recognition")
		fair.buttons.expert.pressed.emit()
		if i==3:
			_expect(fair.paper.sample and fair.is_processing(),"show")
			if lang=="ko": await _shot(room,"neon_lit")
			fair._process(8.0)
			_expect(not fair.paper.sample,"pattern stuck")
		_expect(fair.game.hard,"expert")
		await _shot(room,name+"_expert")
		room.queue_free()
		await get_tree().process_frame


# Borrow the production calendar driver only. Do not run the save suite.
class January extends "res://tools/ManualSaveCheck.gd":
	func _ready() -> void:
		pass


func _first_month() -> void:
	var fresh:=January.new()
	add_child(fresh)
	LocaleManager.set_language("ko")
	await fresh._production_fresh_start()
	var main:=await fresh._spawn_monthly_economy_main()
	var reads: Array[String]=[]
	for w in range(1,5):
		main.call("_begin_month")
		await fresh._ack_year_one_prompts(main)
		var steps:=0
		while not GameState.pending_story_queue.is_empty() and steps<12:
			if not await fresh._spawn_full_story_fixture(): break
			await fresh._read_production_story(main,{},reads)
			await fresh._free_story()
			GameState.returning_from_story=false
			main.call("_continue_after_story")
			steps+=1
		_expect(CAL.ready_to_advance(),"unread W%d"%w)
		if not CAL.ready_to_advance(): break
		fresh._complete_scheduled_shifts(w)
		_expect(main.call("_full_story_advance_week",w),"advance W%d"%w)
	_expect(main.call("_full_story_show_pending_month_cash") and WALLET.open_receipt(4),"January")
	# Allow the receipt to release the previous confirm and choose its focus.
	for frame in 3: await get_tree().process_frame
	var receipt=main.get("modal_layer").get_node_or_null("JanuaryReceipt")
	_expect(is_instance_valid(receipt),"January receipt missing")
	if is_instance_valid(receipt):
		var cash: float=GameState.money
		receipt.room_button.pressed.emit()
		var home: ROOM=receipt.room
		home.items.walk.pressed.emit()
		var travel:=home.trip
		_expect(travel.week==4 and travel.items.river.has_focus(),"January map")
		travel.items.trails.pressed.emit()
		var outing:=travel.trails
		_expect(not outing.items.has("invite") and outing.items.r2.disabled and not outing.items.r1.disabled,"first two solo routes")
		outing.items.r0.pressed.emit()
		outing.items.arm0.pressed.emit()
		outing.items.skip.pressed.emit()
		_expect(outing.page=="print" and outing.current.week==4,"first January photos")
		outing.back()
		outing.back()
		_expect(travel.items.trails.has_focus(),"January trails focus")
		travel.items.river.pressed.emit()
		_expect(travel.items.has("fair"),"first month entry missing")
		travel.items.fair.pressed.emit()
		var night:=travel.festival
		_expect(night.buttons.has("expert") and GAME.guest(0,4),"January guest")
		night.buttons.expert.pressed.emit()
		for j in 5: night._confirm(night.game.optimal())
		_expect(night.page=="end" and GAME.rank(3)==2 and GAME.first(0,4)==4,"first month reward")
		night._back()
		night._back()
		travel._back()
		travel.items.pins.pressed.emit()
		_expect(travel.festival.page=="case","map case")
		travel.festival._wear()
		travel.festival._back()
		_expect(GAME.selected()==3 and travel.items.pins.has_focus(),"January pin")
		travel._back()
		home._back()
		for frame in 3: await get_tree().process_frame
		_expect(receipt.room_button.has_focus() and GameState.money==cash and WALLET.open_receipt(4),"receipt focus")
		print("FAIR_JANUARY W1-4 roots=",reads.size()," cash=",cash," turn=",GameState.turn," gold=",GAME.rank(3))
	await fresh._free_monthly_economy_main(main)
	_failures.append_array(fresh._failures)
	fresh.queue_free()
	await get_tree().process_frame
