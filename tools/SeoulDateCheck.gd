extends "res://tools/SeoulAlbumCheck.gd"
## Run via StoryNameplateBootstrap. The calendar is prepared, while input,
## shop ownership, autosaves, rendering and cast epilogues are production code.
const DATE:=preload("res://systems/SeoulDate.gd")
const VIEW:=preload("res://scenes/ui/SeoulDateView.gd")


func _solve_date(g: DATE) -> void:
	for step in 30:
		if g.won: break
		if not g.choose(g.optimal()): break
	_expect(g.won and g.partner_cell>=0 and g.remaining()==0 and g.moved>0,"unsolved "+g.puzzle_key())


func _boards() -> void:
	var n:=0
	var largest:=[0,0]
	for pid in DATE.PEOPLE:
		for week in range(4,241,4):
			for i in 4:
				for lead in 2:
					var g:=DATE.new(pid,week,i,lead)
					var clone:=DATE.new(pid,week,i,lead)
					_expect(not g.commit() and not g.choose(-1) and not g.choose(9),"invalid")
					_expect(g.tiles==clone.tiles and g.lights==clone.lights and g.remaining()>0,"reroll")
					_solve_date(g)
					if pid=="daeun":
						var at:=g.start
						var visited:=[at]
						for j in 8:
							var pos:=Vector2i(at%3,at/3)
							for d in 4:
								if not (g.tiles[at] & (1<<d)): continue
								var p: Vector2i=pos+DATE.FAIR.DELTA[d]
								var next:=p.x+p.y*3
								if next in visited: continue
								_expect(p.x in [0,1,2] and p.y in [0,1,2] and g.tiles[next] & (1<<((d+2)%4)),"broken path")
								visited.append(next)
								at=next
								break
						_expect(visited.size()==9 and at==g.end,"disconnected")
					else: _expect(g.lights==g.pattern,"wrong lights")
					var ix:=DATE.PEOPLE.find(pid)
					largest[ix]=maxi(largest[ix],g.moved)
					# Mistakes, including turns past the solution, must be recoverable.
					for j in [6,1,0,8,5,4,2,6,7,3,3,3]:
						if not clone.won: clone.choose(j)
					_solve_date(clone)
					n+=1
	print("DATE_BOARDS ",n," max=",largest)


func _save_tests() -> void:
	_fresh()
	_close(148)
	var d:=DATE.new("daeun",148,2,1)
	_solve_date(d)
	_expect(not d.commit(),"no girlfriend")
	GameState.flags.daeun_romance_started=true
	GameState.flags.arc_daeun_hometown_1_seen=true
	_expect(not d.commit(),"hometown")
	GameState.flags.arc_daeun_hometown_2_seen=true
	d.helped=true
	_expect(d.commit() and d.best()==0 and DATE.places("daeun")==1,"practice")
	var locked:=DATE.new("daeun",148,2,0)
	_solve_date(locked)
	_expect(not locked.commit() and DATE.offers("daeun",148).is_empty(),"overwrite")
	_close(152)
	_expect(not d.commit(),"stale")
	var next:=DATE.new("daeun",152,1,0)
	_solve_date(next)
	_expect(next.commit() and next.commit() and next.best()==next.moved,"retry")
	var lost:=DATE.new("daeun",152,1,0)
	for j in 4: lost.choose(7)
	_solve_date(lost)
	_expect(lost.commit() and lost.best()<=next.moved,"record regression")
	var gifts:=DATE.offers("daeun",152)
	_expect(gifts.size()==4 and not DATE.claim("daeun",152,"jiyeon_amusement"),"gift list")
	_expect(WALLET.buy("daeun","daeun_office",152),"valid purchase")
	_expect(not DATE.claim("daeun",152,"daeun_office") and DATE.offers("daeun",152).size()==3,"already owned")
	var cash: float=GameState.money
	_expect(DATE.claim("daeun",152,"daeun_fireworks") and WALLET.choose("daeun","daeun_fireworks"),"gift")
	_expect(not DATE.claim("daeun",152,"daeun_sea") and not WALLET.shop(2,"daeun_fireworks",152),"double claim")
	_expect(WALLET.recover_gifts() and GameState.money==cash and WALLET.expenses(149,153)==59000,"charged gift")
	MetaProgression.load_meta()
	_expect(SaveManager.load_game(0),"autosave")
	_expect(WALLET.selected("daeun")=="daeun_fireworks" and next.best()==next.moved and DATE.places("daeun")==2,"json restore")
	_expect(DATE.memory("daeun",152,2).lead==1 and DATE.memory("daeun",148).place==2,"memory")
	_epilogue("daeun","daeun10End")
	GameState.flags.daeun_divorced=true
	_expect(DATE.epilogue("daeun")=="" and not next.commit(),"divorce")
	GameState.call("_restore_serialized_snapshot_exact",seed_state.duplicate(true))
	_expect(DATE.memory("daeun",240).is_empty() and DATE.places("daeun")==2 and not WALLET.owned("daeun","daeun_fireworks"),"run isolation")
	_start()
	_close(168)
	var j:=DATE.new("jiyeon",168,0,1)
	_solve_date(j)
	_expect(not j.commit(),"busan")
	_pick(193,SV.RETURN,0)
	_close(196)
	_expect(not DATE.present("jiyeon",196),"announcement")
	_close(200)
	var open:=DATE.new("jiyeon",200,0,1)
	_solve_date(open)
	_expect(open.commit() and DATE.places("jiyeon")==1 and DATE.memory("daeun",240).is_empty(),"return")
	_epilogue("jiyeon","jiyeon01End")
	GameState.flags.jiyeon_left=true
	_expect(DATE.epilogue("jiyeon")=="" and not open.commit(),"breakup")
	GameState.flags[DATE.KEY]={"jiyeon":{"200":{"last":false}}}
	MetaProgression.data[WALLET.KEY]={DATE.KEY:{"daeun":{"0":{"at":"bad"}}}}
	_expect(DATE.memory("jiyeon",200).is_empty() and DATE.sketch("daeun",0)==null,"bad values")
	print("DATE_SAVE_OK")


func _four_seasons() -> void:
	_fresh()
	GameState.flags.daeun_romance_started = true
	for at in [160, 172, 184, 192]:
		_close(at)
		var game := DATE.new("daeun", at, 0, 1)
		_solve_date(game)
		var before := MV.dawn_count()
		if at == 160:
			_expect(SaveManager.autosave(), "before first date")
			SaveManager.set_meta("_qa_fail_next_primary_replacement", true)
			_expect(not game.commit() and MV.dawn_count() == before and
					DATE.seasons_this_run("daeun", at) == 0, "unsaved date counted")
		var dawn: bool = mg._is_real_dawn()
		_expect(game.commit(), "date commit %d" % at)
		var after := MV.dawn_count()
		if dawn == mg._is_real_dawn():
			_expect(after == before + int(dawn), "wrong date hour")
		_expect(game.commit() and MV.dawn_count() == after, "replay counted")
	_expect(SaveManager.load_game(0), "season reload")
	_expect(DATE.seasons_this_run("daeun", 188) == 7 and DATE.seasons_this_run("daeun", 192) == 15,
			"date credited before closing month or missing")
	_expect(DATE.seasons_this_run("jiyeon", 192) == 0, "seasons borrowed")
	GameState.call("_restore_serialized_snapshot_exact", seed_state.duplicate(true))
	for i in 4:
		_expect(not DATE.drawing("daeun", i).is_empty(), "missing profile sketch %d" % i)
	_expect(DATE.seasons_this_run("daeun", 240) == 0, "sketch from another life counted")
	print("SEASON_DATES_OK 4")


func _epilogue(pid: String, key: String) -> void:
	var parent:=VBoxContainer.new()
	mg._ending_cast_epilogue(parent,"ordinary_life",true)
	var has_echo:=false
	for label in parent.find_children("*","Label",true,false):
		if label.text==DATE.t(key): has_echo=true
	parent.free()
	_expect(DATE.epilogue(pid)==DATE.t(key) and has_echo,"missing epilogue "+key)


func _check_portrait(ui: VIEW, tag: String) -> void:
	var image:=ui.art.texture
	if image==null:
		_expect(false,"missing portrait "+tag)
		return
	var height:=minf(ui.art.size.y,ui.art.size.x*image.get_height()/image.get_width())
	var bottom:=ui.art.position.y+(ui.art.size.y+height)/2.0
	var caption:=ui.legend.get_parent() as PanelContainer
	_expect(bottom>=caption.position.y and bottom<caption.get_rect().end.y,"floating portrait "+tag)


func _show(node: Node, tag: String) -> void:
	if LocaleManager.language=="ko" or (LocaleManager.language=="en" and tag.ends_with("play")):
		await _view(node,tag)
	else:
		for tick in 3: await get_tree().process_frame
		_bounds(node)
		shots+=1


func _run_date(lang: String, pid: String) -> void:
	_fresh()
	LocaleManager.set_language(lang)
	if pid=="jiyeon":
		_start()
		_pick(193,SV.RETURN,0)
	else: GameState.flags.daeun_romance_started=true
	for i in 4:
		var at: int=[200,204,216,228][i]
		var tag:=pid+str(i)
		if i==1:
			GameState.flags["daeun_married" if pid=="daeun" else "arc_y4_marriage_talk_seen"]=true
			_expect(not DATE.wedding_seen(pid),"proposal is not wedding")
		if i==2: GameState.flags["arc_daeun_wedding_day_seen" if pid=="daeun" else "arc_jiyeon_wedding_gap_seen"]=true
		var room:=_room(at)
		var cash: float=GameState.money
		room.items.walk.pressed.emit()
		var guide:=room.trip
		guide.items[CITY.IDS[i]].pressed.emit()
		if i==0:
			await _show(room,pid+"entrance")
			await _tap_pad(JOY_BUTTON_DPAD_LEFT)
			await _tap_pad(JOY_BUTTON_DPAD_DOWN)
			_expect(guide.items.date.has_focus(),"date shortcut")
			await _tap_pad(JOY_BUTTON_A)
			await _tap_pad(JOY_BUTTON_B)
			_expect(guide.mode=="visit" and guide.items.date.has_focus(),"direct focus")
		guide.items.fair.pressed.emit()
		var fair:=guide.festival
		await _show(room,tag+"fair")
		var steps:=2 if fair.buttons.has("expert") else 1
		for j in steps: await _tap_pad(JOY_BUTTON_DPAD_DOWN)
		_expect(fair.buttons.has("date") and fair.buttons.date.has_focus(),"date focus "+tag)
		if not fair.buttons.has("date"):
			room.free()
			return
		await _tap_pad(JOY_BUTTON_A)
		if fair.page!="date":
			_expect(false,"pad invitation")
			room.free()
			return
		var ui: VIEW=fair.get_child(0)
		await _show(room,tag+"intro")
		_check_portrait(ui,tag+"intro")
		if i%2: await _tap_pad(JOY_BUTTON_DPAD_DOWN)
		await _tap_pad(JOY_BUTTON_A)
		if ui.page!="play":
			_expect(false,"pad choice")
			room.free()
			return
		_expect(ui.game.lead==i%2,"lead")
		await _show(room,tag+"play")
		if i==0:
			await _tap_pad(JOY_BUTTON_X)
			await _tap_pad(JOY_BUTTON_Y)
			_expect(ui.game.helped and ui.game.moved==0,"reset")
		for j in 35:
			if ui.page!="play": break
			var cell:=ui.game.optimal()
			if i==0:
				await _tap_pad(JOY_BUTTON_X)
				await _tap_pad(JOY_BUTTON_A)
			elif i==1:
				var event:=InputEventMouseButton.new()
				event.button_index=MOUSE_BUTTON_LEFT
				event.pressed=true
				event.position=ui.board.FIRST+Vector2(cell%3,cell/3)*ui.board.PITCH
				ui._point(event)
			elif i==2:
				for x in absi(cell%3-ui.game.cursor%3): await _tap_pad(JOY_BUTTON_DPAD_LEFT if cell%3<ui.game.cursor%3 else JOY_BUTTON_DPAD_RIGHT)
				for y in absi(cell/3-ui.game.cursor/3): await _tap_pad(JOY_BUTTON_DPAD_UP if cell/3<ui.game.cursor/3 else JOY_BUTTON_DPAD_DOWN)
				await _tap_pad(JOY_BUTTON_A)
			else: ui._pick(cell)
		_expect(ui.page=="finished" and ui.saved,"completion "+tag)
		await _show(room,tag+"done")
		await _tap_pad(JOY_BUTTON_A)
		_expect(ui.page=="result" and ui.art.texture!=null,"sketch "+tag)
		await _show(room,tag+"result")
		if i==1:
			ui.buttons.gift.pressed.emit()
			await _show(room,tag+"gift")
			_check_portrait(ui,tag+"gift")
			var item:=WALLET.styles(pid)[7]
			ui.buttons[item].pressed.emit()
			_expect(ui.gift==item and not WALLET.owned(pid,item),"preview")
			ui.buttons.confirm.pressed.emit()
			await _show(room,tag+"claimed")
			_check_portrait(ui,tag+"claimed")
			ui.buttons.wear.pressed.emit()
			_expect(WALLET.selected(pid)==item and not ui.buttons.has("gift"),"wear")
		if i==3:
			_expect(WALLET.available(DATE.COATS[pid]) and not WALLET.available(DATE.COATS["daeun" if pid=="jiyeon" else "jiyeon"]),"wrong coat")
			ui.buttons.album.pressed.emit()
			for month in 6:
				ui.buttons[str(month)].pressed.emit()
				_expect(ui.art.texture!=null and not ui.buttons[str(month)].disabled,"album")
				var row:=DATE.drawing(pid,month)
				var header: String=ui.column.get_child(0).text
				_expect(ui.has_node("SketchMap") and header.begins_with(BOOK.date(row.at)) and header.contains(CITY.line(CITY.IDS[row.place])),"sketch date/place")
				await _show(room,tag+"album"+str(month))
			await _tap_pad(JOY_BUTTON_B)
			_expect(ui.page=="result" and ui.buttons.album.has_focus(),"album focus")
			var restored: String=ui.column.get_child(0).text
			_expect(not ui.has_node("SketchMap") and restored.begins_with(room.stamp) and restored.contains(CITY.line(CITY.IDS[i])),"lost live date/place")
		await _tap_pad(JOY_BUTTON_B)
		_expect(ui.page=="intro" and ui.buttons.has("again"),"monthly replay")
		await _show(room,tag+"repeat")
		await _tap_pad(JOY_BUTTON_B)
		_expect(fair.page=="lobby" and fair.buttons.date.has_focus(),"lobby restore")
		await _tap_pad(JOY_BUTTON_B)
		_expect(guide.mode=="visit" and guide.items.fair.has_focus(),"district restore")
		_expect(GameState.turn==at+1 and GameState.money==cash,"cost")
		room.queue_free()
		await get_tree().process_frame
	MetaProgression.load_meta()
	_expect(DATE.places(pid)==4 and WALLET.available(DATE.COATS[pid]),"profile reload")
	for season in 6: _expect(not DATE.drawing(pid,season).is_empty(),"lost art")
	GameState.flags.erase("arc_daeun_wedding_day_seen" if pid=="daeun" else "arc_jiyeon_wedding_gap_seen")
	_expect(DATE.sketch(pid,4)==null and DATE.sketch(pid,5)==null,"early pair access")


func _ready() -> void:
	var qa:=OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file()!=qa:
		get_tree().quit(1)
		return
	await get_tree().process_frame
	GameState.start_new_game()
	AudioManager.sfx_enabled=false
	_expect(CAL.initialize_fresh_run(),"fresh")
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	seed_state=GameState.serialize().duplicate(true)
	mg=load("res://scenes/MainGame.gd").new()
	_boards()
	_save_tests()
	_four_seasons()
	for lang in LANGS:
		LocaleManager.set_language(lang)
		for key in DATE.WORDS.data: _expect(DATE.t(key)!="","empty "+key)
		for pid in DATE.PEOPLE: await _run_date(lang,pid)
		print("DATE_UI ",lang," ",shots)
	_expect(shots==330,"coverage")
	_failures.append_array(fixture._failures)
	fixture.free()
	mg.free()
	await _release_audio_for_exit()
	# The fixed-FPS scene timer can finish before the two ambience streams
	# have crossed a real mix boundary. Give the mixer time to release both.
	var period := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	OS.delay_msec(clampi(ceili(period * 2000.0) + 30, 80, 300))
	await get_tree().process_frame
	await get_tree().process_frame
	for failure in _failures.slice(0,15): push_error(failure)
	if _failures.is_empty(): print("DATE_CHECK_OK ",shots)
	else: print("DATE_CHECK_FAIL ",_failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)
