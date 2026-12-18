extends "res://tools/SeoulAlbumCheck.gd"
## Only via StoryNameplateBootstrap in its isolated QA account.
const TRAIL:=preload("res://systems/SeoulTrails.gd")
const SCREEN:=preload("res://scenes/ui/SeoulTrailView.gd")


func _solve_trail(g: TRAIL) -> void:
	for i in g.tiles.size():
		if g.tiles[i]==i: continue
		g.select(i)
		g.select(g.tiles.find(i))
	_expect(g.done and g.tiles_is_complete(),"unsolved")


func _boards() -> void:
	var n:=0
	for at in range(4,241,4):
		for i in 6:
			_expect(TRAIL.available(i,at)==(i<2+(at-1)/48),"year W%d/%d"%[at,i])
			if not TRAIL.available(i,at): continue
			for person in BOOK.PEOPLE:
				for arm in 2:
					var g:=TRAIL.new(person,at,i,arm)
					var twin:=TRAIL.new(person,at,i,arm)
					_expect(g.tiles==twin.tiles and g.tiles.size() in [6,9,12],"deal")
					for j in g.tiles.size(): _expect(g.tiles[j]!=j,"solved piece")
					g.select(0)
					g.select(0)
					_expect(g.moves==0 and g.held==-1,"cancel")
					_solve_trail(g)
					_expect(g.moves==g.tiles.size()-1,"optimum")
					for x in [3,0,2,1,1,3]: twin.select(x)
					for x in twin.tiles.size(): twin.assist()
					_expect(twin.done and twin.helped,"hint failed")
					n+=1
	_expect(n==1440,"board count")
	print("TRAIL_BOARDS_OK ",n)


func _traces() -> void:
	_fresh()
	_close(32)
	_expect(not TRAIL.new("",32,2,0).commit(true),"locked")
	_expect(not TRAIL.new("daeun",32,0,1).commit(true),"stranger")
	var s:=TRAIL.new("",32,0,0)
	_expect(not s.commit() and s.commit(true),"skip")
	_expect(not TRAIL.new("",32,0,1).commit(true),"double")
	_expect(not TRAIL.pin("",0,32),"incomplete")
	var h:=TRAIL.new("",32,0,0)
	for i in 6: h.assist()
	_expect(h.commit() and TRAIL.read("",0,0,32).best==0,"assisted")
	_close(36)
	_expect(not s.commit(true),"stale")
	var retry:=TRAIL.new("",36,0,0)
	_solve_trail(retry)
	_expect(retry.commit() and TRAIL.read("",0,0,36).best==5 and TRAIL.read("",0,0,36).week==32,"new best")
	_expect(TRAIL.new("",36,0,1).commit(true) and TRAIL.pin("",0,36),"pair")
	_expect(SaveManager.load_game(0) and TRAIL.display(36).size()==2 and TRAIL.count("",32)==1,"restore")
	_expect(TRAIL.pin("",0,36) and TRAIL.display(36).is_empty() and TRAIL.count("",36)==2,"unpin")
	_expect(TRAIL.epilogue("")=="" and TRAIL.count("daeun",36)==0,"solo only")
	GameState.flags[TRAIL.KEY]={"solo/0/0":[32,-1],"solo/0/1":[0,"wrong"]}
	_expect(TRAIL.count("",36)==0,"malformed")
	_start()
	_close(168)
	_expect(not TRAIL.new("jiyeon",168,3,0).commit(true),"busan")
	_pick(193,SV.RETURN,0)
	_close(196)
	_expect(not TRAIL.allowed("jiyeon",196),"not home yet")
	_fresh()
	GameState.flags.daeun_romance_started=true
	GameState.flags.arc_daeun_hometown_1_seen=true
	_close(148)
	_expect(not TRAIL.allowed("daeun",148) and TRAIL.allowed("",148),"hometown")
	print("TRAIL_SAVE_OK")


func _show(v: Node,tag: String) -> void:
	if (LocaleManager.language=="ko" and tag in ["map","index","daeun0","jiyeon3","solo5","play","revisit","frame","room","archive"]) or (LocaleManager.language=="en" and tag=="result"):
		await _view(v,tag)
	else:
		for t in 3: await get_tree().process_frame
		_bounds(v)
		shots+=1


# Prepare only the earlier photo. Render both orders of every scene with
# the real controls, as well as their completed prints and ending lines.
func _all_scenes(v: SCREEN, person: String) -> void:
	for i in 6:
		for arm in 2:
			var book: Dictionary={}
			book[TRAIL.key(person,i,arm)]=[196,0]
			GameState.flags[TRAIL.KEY]=book
			v._choose(i)
			_expect(v.items["arm"+str(1-arm)].has_focus(),"return route")
			await _show(v,"secondVisit")
			book[TRAIL.key(person,i,1-arm)]=[200,11]
			v.skipped=false
			v.game=TRAIL.new(person,200,i,1-arm)
			_solve_trail(v.game)
			v._open_print(TRAIL.read(person,i,1-arm,200),SCREEN.PrintSource.NEW)
			v.info.text=TRAIL.t("framed")
			v.info.show()
			await _show(v,"both")
			if person!="":
				_expect(TRAIL.epilogue(person)==TRAIL.voice(person,i,"end"+str(1-arm)),"ending order")
	GameState.flags.erase(TRAIL.KEY)
	v._index()


func _browse_trails(person: String) -> void:
	_fresh()
	if person=="jiyeon":
		_start()
		_pick(193,SV.RETURN,0)
	elif person!="": GameState.flags.daeun_romance_started=true
	var room:=_room(200)
	if person=="daeun":
		await get_tree().process_frame
		room.items.titles.grab_focus()
		await _tap_pad(JOY_BUTTON_A)
		var book:=room.get_node_or_null("TitleBook") as ROOM.TITLE_BOOK
		_expect(is_instance_valid(book) and book.visible,"room to title book")
		if is_instance_valid(book):
			# Start on All even if the fixture has earned titles this run.
			if book.tab!=0: await _tap_pad(JOY_BUTTON_LEFT_SHOULDER)
			await _tap_pad(JOY_BUTTON_DPAD_DOWN)
			_expect(book.tab==0 and book.index==1,"one title per press")
			await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
			_expect(book.group==1 and book.index==0,"title category")
			await _tap_pad(JOY_BUTTON_RIGHT_SHOULDER)
			_expect(book.tab==1 and book.group==0,"title tab")
			await _tap_pad(JOY_BUTTON_B)
			await get_tree().process_frame
			_expect(not room.has_node("TitleBook") and room.items.titles.has_focus(),"title return focus")
	room.items.walk.pressed.emit()
	var guide:=room.trip
	if person=="daeun":
		await _show(room,"map")
		guide.items.market.grab_focus()
		await _tap_pad(JOY_BUTTON_DPAD_UP)
		if guide.items.pins.has_focus(): await _tap_pad(JOY_BUTTON_DPAD_LEFT)
		_expect(guide.items.trails.has_focus(),"map to trails")
		await _tap_pad(JOY_BUTTON_A)
	else: guide.items.trails.pressed.emit()
	if guide.mode!="trails":
		_expect(false,"entry")
		room.queue_free()
		return
	var v:=guide.trails
	if person!="": v.items.invite.pressed.emit()
	_expect(v.pid==person,"companion")
	if person=="daeun": await _show(room,"index")
	for i in 6:
		v.items["r"+str(i)].pressed.emit()
		await _show(room,("solo" if person=="" else person)+str(i))
		for arm in 2:
			v.items["arm"+str(arm)].pressed.emit()
			if person=="jiyeon" and i==5 and arm==0:
				await _show(room,"play")
				await _tap_pad(JOY_BUTTON_A)
				_expect(v.game.held==0,"hold")
				await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
				_expect(v.items.cell1.has_focus(),"dpad")
				await _tap_pad(JOY_BUTTON_B)
				_expect(v.game.held==-1 and v.game.moves==0,"cancel held")
				await _tap_pad(JOY_BUTTON_X)
				_expect(v.game.helped and v.game.moves==1,"pad help")
			v.back()
		v.back()
	await _all_scenes(v,person)
	if person!="":
		var cash: float=GameState.money
		v.items.r3.pressed.emit()
		v.items.arm1.pressed.emit()
		v.items.skip.pressed.emit()
		await _show(room,"first")
		v.back()
		v.items.r3.pressed.emit()
		_expect(v.page=="print" and not v.items.has("pin"),"same month")
		v.items.again.pressed.emit()
		v.items.skip.pressed.emit()
		_expect(v.column.find_children("*","TextureRect",true,false).is_empty(),"live companion on a same-month replay")
		_expect(TRAIL.epilogue(person)=="" and GameState.money==cash and GameState.turn==201,"no farming")
		room.queue_free()
		await get_tree().process_frame
		room=_room(204)
		room.items.walk.pressed.emit()
		guide=room.trip
		guide.items.trails.pressed.emit()
		v=guide.trails
		v.items.invite.pressed.emit()
		v.items.r3.pressed.emit()
		_expect(v.items.arm0.has_focus(),"default alternative")
		# W200 is February. Replaying that Han River puzzle in March
		# still shows winter, without a second performance by today's visitor.
		v.items.arm1.pressed.emit()
		_expect(v.column.get_child(0).text.begins_with(BOOK.date(200)) and BGMPlayer._current_season_key=="winter","new season on old puzzle")
		v.items.skip.pressed.emit()
		_expect(v.current.week==200 and v.column.find_children("*","TextureRect",true,false).is_empty(),"live companion on old print")
		v.back()
		v.items.r3.pressed.emit()
		_expect(v.items.arm0.has_focus() and v.column.get_child(0).text.begins_with(BOOK.date(204)),"live month after practice")
		await _show(room,"revisit" if person=="daeun" else "other")
		v.items.arm0.pressed.emit()
		for j in v.game.tiles.size():
			if v.game.tiles[j]!=j:
				v.items["cell"+str(j)].pressed.emit()
				v.items["cell"+str(v.game.tiles.find(j))].pressed.emit()
		_expect(v.page=="print" and v.was_best and v.items.has("pin"),"two complete")
		_expect(v.current.week==204 and not v.column.find_children("*","TextureRect",true,false).is_empty(),"lost live companion")
		v.items.pin.pressed.emit()
		await _show(room,"frame" if person=="daeun" else "result")
		var parent:=VBoxContainer.new()
		mg._ending_cast_epilogue(parent,"ordinary_life",true)
		var echo:=TRAIL.t(person+"3end0")
		var found:=false
		for label in parent.find_children("*","Label",true,false):
			if label.text==echo: found=true
		parent.free()
		_expect(found and TRAIL.epilogue(person)==echo,"ending "+person)
		v.back()
		var earlier: Dictionary=GameState.flags[TRAIL.KEY].duplicate()
		GameState.flags[TRAIL.KEY][TRAIL.key(person,0,0)]=[200,0]
		GameState.flags[TRAIL.KEY][TRAIL.key(person,0,1)]=[204,0]
		_expect(TRAIL.epilogue(person)==echo,"chosen frame takes priority")
		GameState.flags[TRAIL.KEY]=earlier
		GameState.flags["jiyeon_left" if person=="jiyeon" else "daeun_divorced"]=true
		_expect(TRAIL.epilogue(person)=="" and not TRAIL.allowed(person,204),"past")
		v._index()
		_expect(not v.items.has("invite"),"old partner")
		v.items.history.pressed.emit()
		v.items.next.pressed.emit()
		_expect(not v.items.has("again") and v.current.side==1,"archive")
		await _show(room,"archive" if person=="jiyeon" else "old")
		v.back()
	await _tap_pad(JOY_BUTTON_B)
	_expect(guide.mode=="map" and guide.items.trails.has_focus(),"map return")
	guide._back()
	if person=="daeun":
		await _show(room,"room")
		room.items.folio.pressed.emit()
		_expect(room.items.trails.has_focus(),"room shelf")
		room.items.trails.pressed.emit()
		await _show(room,"scrapbook")
		await _tap_pad(JOY_BUTTON_B)
		_expect(room.page=="shelves" and room.items.trails.has_focus(),"shelf return")
	room.queue_free()
	await get_tree().process_frame


func _letter_setup(person: String) -> void:
	_fresh()
	if person=="jiyeon":
		_start()
		_pick(193,SV.RETURN,0)
	else:
		GameState.flags.daeun_romance_started=true


func _letter_checks() -> void:
	_letter_setup("daeun")
	_close(200)
	_expect(WALLET.outing_look("daeun",200)=="daeun_first_snow","winter default")
	_expect(not WALLET.owned("daeun","daeun_first_snow"),"loaned coat")
	_expect(WALLET.choose("daeun","daeun_hometown_warm") and WALLET.outing_look("daeun",200)=="daeun_hometown_warm","explicit outfit in winter")
	_expect(TRAIL.new("daeun",200,0,1).commit(true),"first negative")
	_close(204)
	_expect(TRAIL.invitation("daeun",204)=="","single print")
	_expect(TRAIL.new("daeun",204,0,0).commit(true),"complete")
	_expect(TRAIL.invitation("daeun",204)=="","same month")
	_close(208)
	var offer:=TRAIL.prompt("daeun",0)
	_expect(MV.offer("daeun",208)==offer,"new contact")
	_expect(MV.offer("daeun",208,false)=="daeun","local contact remains available")
	GameState.flags.arc_daeun_hometown_1_seen=true
	_expect(not MV.commit("daeun",offer,"print0",208),"away")
	GameState.flags.erase("arc_daeun_hometown_1_seen")
	_expect(not MV.commit("daeun",offer,"print7",208),"unknown action")
	_expect(not MV.commit("jiyeon",offer,"print0",208),"cross partner")
	MetaProgression.data[WALLET.KEY]["bought"]=["daeun_office"]
	_expect(WALLET.choose("daeun","daeun_office") and WALLET.outing_look("daeun",208)=="daeun_office","picked blouse")
	_expect(MV.commit("daeun",offer,"print1",208),"reply")
	_expect(WALLET.choose("daeun","daeun_hometown_warm"),"change afterwards")
	_expect(not MV.commit("daeun",offer,"print0",208),"replace")
	_expect(SaveManager.load_game(0),"load reply")
	_expect(TRAIL.note("daeun",0,204).is_empty(),"future")
	_close(232)
	_expect(SaveManager.autosave() and SaveManager.load_game(0),"later reload")
	_expect(MV.history("daeun",232)[0].look=="daeun_office" and WALLET.outing_look("daeun",232)=="daeun_hometown_warm","dated outfit")
	var result:=TRAIL.note("daeun",0,232)
	_expect(result=={"side":1,"week":208,"taken":200},"restored after 24 weeks")
	_expect(MV.offer("daeun",232)=="daeun","other conversation")
	_expect(TRAIL.epilogue("daeun")==TRAIL.voice("daeun",0,"later1"),"remember choice")
	var contact: Dictionary=GameState.flags[MV.BOOK]["208"].duplicate(true)
	for bad in ["daeun_smile","jiyeon_warm","res://image.png",45,null]:
		var old:=contact.duplicate(true)
		if bad==null: old.daeun.erase("look")
		else: old.daeun.look=bad
		GameState.flags[MV.BOOK]={"208":old}
		_expect(MV.history("daeun",232)[0].look=="daeun_hometown_warm","legacy or invalid outfit")
	GameState.flags[MV.BOOK]={"204":contact,"212":{"daeun":{"page":offer,"action":"print9"}}}
	_expect(MV.history("daeun",232).is_empty() and TRAIL.note("daeun",0,232).is_empty(),"invalid chronology")
	GameState.flags[MV.BOOK]={"208":contact,"212":contact}
	_expect(MV.history("daeun",232).size()==1,"duplicate reply")
	GameState.flags[TRAIL.KEY][TRAIL.key("daeun",1,0)]=[224,0]
	GameState.flags[TRAIL.KEY][TRAIL.key("daeun",1,1)]=[232,0]
	_expect(TRAIL.epilogue("daeun")==TRAIL.voice("daeun",0,"later1"),"later unanswered trip")
	_expect(TRAIL.pin("daeun",1,232) and TRAIL.epilogue("daeun")==TRAIL.voice("daeun",1,"end1"),"pinned priority")
	GameState.flags.daeun_divorced=true
	_expect(MV.history("daeun",232)[0].look=="daeun_office","past keeps original clothes")
	_expect(MV.offer("daeun",232)=="" and TRAIL.epilogue("daeun")=="" and not TRAIL.note("daeun",0,232).is_empty(),"private record")
	_letter_setup("daeun")
	_close(208)
	GameState.flags[TRAIL.KEY]={"daeun/0/0":[200,0],"daeun/0/1":[204,0]}
	_expect(MV.commit("daeun","daeun","daeun",208),"regular instead")
	_expect(not MV.commit("daeun",offer,"print0",208),"no second reply")
	_close(212)
	_expect(MV.offer("daeun",212)==offer,"deferred print")
	_start()
	_close(168)
	_expect(MV.offer("jiyeon",168)=="sound","Busan invitation")
	print("TRAIL_LETTERS_SAVE_OK 24w")


func _letter_view(node: Node, tag: String, capture: bool, look: String = "") -> void:
	if tag.ends_with("_choose") or tag.ends_with("_preview") or tag.ends_with("_note"):
		var icon:=node.find_child("LetterPortrait",true,false) as TextureRect
		var image:=ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(look,208))
		_expect(icon!=null and icon.texture is AtlasTexture and icon.texture.atlas==image and image!=null,"outing portrait "+tag)
	if capture:
		await _view(node,tag)
		return
	for tick in 3: await get_tree().process_frame
	_bounds(node)
	shots+=1


func _letters(person: String) -> void:
	_letter_setup(person)
	var room:=_room(208)
	for i in 6:
		for arm in 2:
			var entries: Dictionary={}
			entries[TRAIL.key(person,i,1)]=[200,0]
			entries[TRAIL.key(person,i,0)]=[204,0]
			GameState.flags[TRAIL.KEY]=entries
			GameState.flags.erase(MV.BOOK)
			var page:=TRAIL.prompt(person,i)
			_expect(MV.offer(person,208)==page,"letter "+page)
			var selected: String=TRAIL.PRINTS[arm]
			var cash:=float(GameState.money)
			var calls:=int(GameState.contact_counts.get(person,0))
			var pad:=i==0 and arm==0
			var bespoke:=i==5 and arm==1
			var look:="daeun_hometown_warm" if person=="daeun" else "jiyeon_warm"
			if bespoke:
				look="daeun_office" if person=="daeun" else "jiyeon_narrow_room"
				MetaProgression.data[WALLET.KEY]={"bought":[look]}
				_expect(WALLET.choose(person,look),"change for letter")
			var take:=i==2 and arm==1 or i==3 and arm==0 or bespoke and LocaleManager.language=="ko"
			var tag:=person+str(i)+str(arm)
			if pad:
				room._home()
				room.items.contacts.pressed.emit()
				room.items[person].pressed.emit()
			else: room._thread(person)
			await _letter_view(room,tag+"_choose",take,look)
			_expect(room.items.has(selected) and room.items.print1.has_focus(),"first photo in time")
			if not room.items.has(selected): continue
			if pad:
				room.items.otherPlans.pressed.emit()
				_expect(room.items.has("goPrint"),"regular route")
				room.items.goPrint.pressed.emit()
				await _tap_pad(JOY_BUTTON_DPAD_DOWN)
				_expect(room.items.print0.has_focus(),"navigate")
				await _tap_pad(JOY_BUTTON_A)
				_expect(room.page=="confirmPrint","preview")
				room.print_ready_ms=Time.get_ticks_msec()+5000
				await _tap_pad(JOY_BUTTON_A)
				_expect(room.page=="confirmPrint" and MV.history(person,208).is_empty(),"fast confirm")
				await _tap_pad(JOY_BUTTON_B)
				_expect(room.page=="thread" and room.items.print0.has_focus() and MV.history(person,208).is_empty(),"cancel")
			room.items[selected].pressed.emit()
			await _letter_view(room,tag+"_preview",take,look)
			if pad:
				room.print_ready_ms=0
				await _tap_pad(JOY_BUTTON_A)
			else: room.items.sendPrint.pressed.emit()
			if bespoke:
				_expect(WALLET.choose(person,WALLET.styles(person)[0]),"switch after reply")
				room._thread(person,0)
			await _letter_view(room,tag+"_note",take,look)
			var reply:=TRAIL.note(person,i,208)
			_expect(reply.get("side")==arm and reply.get("taken")== (204 if arm==0 else 200),"selected photo")
			_expect(MV.offer(person,208)=="" and GameState.money==cash and GameState.turn==209,"no expense")
			_expect(int(GameState.contact_counts.get(person,0))==calls+1,"one message")
			var parent:=VBoxContainer.new()
			mg._ending_cast_epilogue(parent,"ordinary_life",true)
			var found:=false
			for label in parent.find_children("*","Label",true,false):
				if label.text==TRAIL.voice(person,i,"later"+str(arm)): found=true
			parent.free()
			_expect(found,"chosen ending "+tag)
			if pad:
				_expect(TRAIL.pin(person,i,208),"keep")
				room._home()
				await _letter_view(room,person+"_desk",true)
				_expect(TRAIL.pin(person,i,208),"remove")
			room._past_trips()
			var album:=room.get_child(-1) as SCREEN
			if arm==1: album.items.next.pressed.emit()
			await _letter_view(room,tag+"_album",take)
			var line:=TRAIL.voice(person,i,"note"+str(arm))
			_expect(album.current.side==arm and album.column.find_children("*","Label",true,false).any(func(l): return l.text==line),"chosen note")
			album.items.next.pressed.emit()
			_expect(not album.column.find_children("*","Label",true,false).any(func(l): return l.text==line),"note on other photo")
			room._home()
	room.queue_free()
	await get_tree().process_frame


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
	_traces()
	for lang in LANGS:
		LocaleManager.set_language(lang)
		for key in TRAIL.TEXT.data: _expect(TRAIL.t(key)!="","empty "+key)
		for person in BOOK.PEOPLE: await _browse_trails(person)
		print("TRAIL_UI ",lang," ",shots)
	_expect(shots==515,"coverage")
	_letter_checks()
	for lang in LANGS:
		LocaleManager.set_language(lang)
		for pid in ["daeun","jiyeon"]: await _letters(pid)
		print("TRAIL_LETTERS_UI ",lang," ",shots)
	_expect(shots==1005,"letters coverage")
	_failures.append_array(fixture._failures)
	fixture.free()
	mg.free()
	await _release_audio_for_exit()
	for failure in _failures.slice(0,40): push_error(failure)
	if _failures.is_empty(): print("TRAIL_CHECK_OK ",shots)
	else: print("TRAIL_CHECK_FAIL ",_failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)
