extends "res://tools/SeoulAlbumCheck.gd"
const L := preload("res://systems/SeoulLocals.gd")


func _boards() -> void:
	var count:=0
	for at in range(4,241,4):
		for i in L.SPOTS.size():
			if not L.open(i,at): continue
			var game:=L.new(i,at)
			_expect(not game._complete(),"pre-solved")
			for step in 60:
				if game.finished: break
				var target:=game.hint()
				if not game.tap(target): break
			_expect(game.finished and game.helped and not game.commit(),"board %d W%d"%[i,at])
			count+=1
	print("LOCAL_BOARDS ",count)


func _ready() -> void:
	var qa:=OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file()!=qa:
		get_tree().quit(1)
		return
	GameState.start_new_game()
	AudioManager.sfx_enabled=false
	_expect(CAL.initialize_fresh_run(),"fresh")
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	seed_state=GameState.serialize().duplicate(true)
	_boards()
	_saved()
	for lang in LANGS: await _run_pages(lang)
	if DisplayServer.get_name()=="headless": await _sweep()
	_expect(shots==60,"view count")
	_failures.append_array(fixture._failures)
	fixture.free()
	await _release_audio_for_exit()
	for failure in _failures: push_error(failure)
	if _failures.is_empty(): print("LOCALS_CHECK_OK ",shots)
	else: print("LOCALS_CHECK_FAIL ",_failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)

func _solve(puzzle: L) -> void:
	var guide:=L.new(puzzle.site,puzzle.week)
	for step in 64:
		if guide.finished: break
		var target:=guide.hint()
		guide.tap(target)
		if not puzzle.tap(target): break
	_expect(puzzle.finished,"could not solve %d"%puzzle.site)


func _saved() -> void:
	_fresh()
	_close(32)
	_expect(not L.display(1,32) and not L.open(4,32),"early access")
	for at in [196,200]:
		_close(at)
		for i in 12:
			_expect(L.scenery(i)!=null,"missing background")
			var puzzle:=L.new(i,at)
			_expect(not puzzle.commit(),"unfinished accepted")
			_solve(puzzle)
			_expect(puzzle.commit() and puzzle.commit(),"save and replay")
			_expect(L.regular(i,at)==(at==200),"same month")
			_expect(L.history(i,at).best>0,"missing record")
			_expect(L.display(i,at)==(at==200),"ownership")
	_expect(SaveManager.load_game(0) and L.cover(200)==11,"cover reload")
	_expect(L.cover(196)==-1 and not L.display(9,196),"old receipt")
	for i in 12:
		var row:=L.history(i,200)
		_expect(row.first==196 and row.second==200 and row.last==200,"dates")
		var seen:=false
		for w in range(204,224,4): seen=seen or L.guest(i,w)
		_expect(seen,"missing chance meeting")
	_expect(L.display(-1,200) and L.cover(200)==-1,"remove")
	_expect(GameState.money==1000000 and GameState.turn==201,"spend or advance")
	GameState.flags[L.STORE]={"cover":"river","river":{"first":4,"second":"x","last":8,"best":0}}
	_expect(L.cover(200)==-1,"bad receipt")
	_fresh()
	_expect(L.entries().is_empty(),"crossed saves")


func _labels(node: Node) -> void:
	if node is Label and node.is_visible_in_tree() and node.clip_text:
		var font: Font=node.get_theme_font("font")
		var w:=font.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
		_expect(w<=node.size.x+1,"label overflow "+node.text+" "+str(w)+"/"+str(node.size.x))
	for child in node.get_children(): _labels(child)


func _focus_paths(room: ROOM) -> void:
	var todo: Array=[room.items.walk]
	var visited: Array=[]
	while not todo.is_empty():
		var button: Button=todo.pop_front()
		if button in visited: continue
		visited.append(button)
		for side in 4:
			var next:=button.get_node_or_null(button.get_focus_neighbor(side))
			_expect(next is Button and next.is_visible_in_tree() and not next.disabled,"missing focus neighbor")
			if next: todo.append(next)
	_expect(visited.size()==room.items.size(),"unreachable control")


func _run_pages(lang: String) -> void:
	_fresh()
	LocaleManager.set_language(lang)
	var intro:=_room(32)
	await _view(intro,"start")
	_labels(intro)
	_focus_paths(intro)
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_expect(intro.items.dress.has_focus(),"map to wardrobe")
	await _tap_pad(JOY_BUTTON_DPAD_UP)
	_expect(intro.items.walk.has_focus(),"wardrobe to map")
	intro.queue_free()
	await get_tree().process_frame
	GameState.flags.daeun_romance_started=true
	for at in [196,200]:
		var room:=_room(at)
		room.items.walk.pressed.emit()
		var g:=room.trip
		g.items.river.pressed.emit()
		if at==196: await _view(room,"district")
		g.items.locals.pressed.emit()
		var book:=g.notebook
		if at==196: await _view(room,"invitation")
		await _tap_pad(JOY_BUTTON_A)
		_expect(book.page=="play","pad start")
		await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
		await _tap_pad(JOY_BUTTON_A)
		_expect(book.cursor==1 and book.game.moves==1,"pad cursor")
		await _tap_pad(JOY_BUTTON_Y)
		_expect(book.game.moves==0,"pad reset")
		if at==196:
			await _tap_pad(JOY_BUTTON_X)
			_expect(book.game.helped,"pad hint")
			await _view(room,"lantern")
		var solution:=L.new(0,at)
		for n in 16:
			if solution.finished: break
			var move:=solution.hint()
			solution.tap(move)
			book.cursor=move
			book._select()
		_expect(book.page=="finish","finish")
		if at==196:
			_expect(L.history(0,at).get("best",-1)==0,"hint counted")
			await _view(room,"first")
			book._back()
			await _tap_pad(JOY_BUTTON_B)
			_expect(g.mode=="visit" and g.items.locals.has_focus(),"lost first return")
		else:
			_expect(book.items.secret.has_focus(),"secret focus")
			await _tap_pad(JOY_BUTTON_A)
			await _view(room,"place")
			book.items.cover.pressed.emit()
			_expect(L.cover(at)==0 and book.items.view.has_focus(),"cover")
			book.items.view.pressed.emit()
			await _view(room,"landscape")
			for tick in 3: await _tap_pad(JOY_BUTTON_B)
			_expect(g.mode=="visit" and g.items.locals.has_focus(),"local return")
			g._map()
			g.items.more.pressed.emit()
			g.items.hongdae.pressed.emit()
			g.items.invite.pressed.emit()
			g.items.locals.pressed.emit()
			g.notebook.items.play.pressed.emit()
			await _view(room,"wire")
			g.notebook._back()
			g.notebook._back()
			_expect(g.together=="daeun" and g.items.locals.has_focus(),"lost date")
			g._back()
			g._back()
			g.items.atelier.pressed.emit()
			g.items.locals.pressed.emit()
			g.notebook.items.play.pressed.emit()
			await _view(room,"thread")
			g.notebook._back()
			g.notebook._back()
			g._back()
			g._back()
			_expect(room.page=="home" and room.items.walk.has_focus(),"return home")
			await _view(room,"cover")
			_focus_paths(room)
			_labels(room)
			room.items.records.pressed.emit()
			await _view(room,"records")
			room.items.locals.pressed.emit()
			await _view(room,"notebooks")
			room.items.river.pressed.emit()
			_expect(L.cover(at)==-1,"toggle stamp")
			room._back()
			_expect(room.items.locals.has_focus(),"records focus")
		room.queue_free()
		await get_tree().process_frame


func _sweep() -> void:
	var count:=0
	_fresh()
	_close(228)
	var month:=preload("res://scenes/ui/JanuaryReceipt.gd").new()
	for lang in LANGS:
		LocaleManager.set_language(lang)
		for key in L.WORDS.data: _expect(not L.line(key).is_empty(),"locale "+key)
		for pid in ["","jiyeon","daeun"]:
			GameState.flags.jiyeon_romance_started=pid=="jiyeon"
			GameState.flags.arc_jiyeon_year5_return_seen=pid=="jiyeon"
			GameState.flags.daeun_romance_started=pid=="daeun"
			var room:=ROOM.new()
			room.week=228
			room.stamp="2030  ·  "+month._month_title(9)
			add_child(room)
			for frame in 3: await get_tree().process_frame
			_labels(room)
			_bounds(room)
			_focus_paths(room)
			_expect(room.items.has("lover")==(pid!=""),"partner "+pid)
			if pid!="daeun":
				room.queue_free()
				await get_tree().process_frame
				continue
			GameState.flags[L.STORE]={}
			for id in L.SPOTS:
				GameState.flags[L.STORE][id]={"first":204,"second":208,"last":208,"best":16}
			room._notebooks()
			for frame in 3: await get_tree().process_frame
			_bounds(room)
			GameState.flags.erase(L.STORE)
			room._home()
			room.items.walk.pressed.emit()
			var g:=room.trip
			for i in 12:
				var id: String=L.SPOTS[i]
				if i<4: g._visit(i)
				else: g._out(id,"daeun")
				for frame in 3: await get_tree().process_frame
				_bounds(g)
				g.items.locals.pressed.emit()
				var book:=g.notebook
				for mode in 5:
					match mode:
						0: book._welcome()
						1: book._start()
						2:
							GameState.flags[L.STORE]={id:{"first":204,"second":0,"last":204,"best":15}}
							book._welcome()
						3:
							GameState.flags[L.STORE]={id:{"first":204,"second":208,"last":208,"best":15}}
							book._welcome()
						4: book._secret()
					for frame in 3: await get_tree().process_frame
					_bounds(g)
					count+=1
				GameState.flags.erase(L.STORE)
			room.queue_free()
			await get_tree().process_frame
	month.free()
	print("LOCAL_LAYOUTS ",count)
