extends "res://tools/MonthVisitsCheck.gd"
## Run only in a fresh pre-autoload QA namespace. Exercise the real camera,
## album and autosave using a prepared calendar including the closing receipt.
const BOOK := preload("res://systems/SeoulAlbum.gd")
const ROOM := preload("res://scenes/ui/EveningRoom.gd")
const M := CITY.M
const LANGS := ["ko","en","ja","zh-CN","zh-TW"]


func _fresh() -> void:
	GameState.call("_restore_serialized_snapshot_exact",seed_state.duplicate(true))
	GameState.money=1000000
	MetaProgression.data.erase(WALLET.KEY)


func _proof() -> void:
	_fresh()
	for lang in LANGS:
		LocaleManager.set_language(lang)
		for term in BOOK.WORDS.data: _expect(BOOK.line(term)!="","missing "+term)
		for id in M.CARDS:
			for side in BOOK.SIDES:
				var pos := BOOK.spot(id,side)
				var tex := BOOK.crop(id,pos)
				_expect(M.picture(id).region.encloses(tex.region) and BOOK.matches(id,side,pos),"crop "+id)
				_expect(BOOK.line(id+side)!="","subject "+id)
				if id=="noodle": continue
				for pid in BOOK.PEOPLE:
					_expect(BOOK.quote({"id":id,"pid":pid,"pick":side})!="","quote "+id+side+pid)
	_expect(not BOOK.capture("roof","","a",4,BOOK.spot("roof","a")),"outside receipt")
	_close(32)
	_expect(not BOOK.capture("roof","","a",32,BOOK.spot("roof","a")),"no walk")
	_expect(not CITY.remember("palace",32,"","a"),"gate bypass")
	_expect(not BOOK.capture("noodle","","a",32,BOOK.spot("noodle","a")),"no purchase")
	for at in [196,200,204,208,216,220,228,232]:
		_close(at)
		var pick: String="a" if at in [196,204,216,228] else "b"
		for id in M.CARDS:
			if id in M.CARDS.slice(0,4):
				if M.season(at)!=id: continue
			elif at>200: continue
			if id=="noodle":
				_expect(CITY.purchase(0,at,"",pick),"recipe "+pick)
			else:
				_expect(CITY.remember(id,at,"",pick),"walk "+id+pick)
			var pos := BOOK.spot(id,pick)
			var before: float = GameState.money
			_expect(not BOOK.capture(id,"",pick,at,Vector2.ZERO),"invalid shot")
			_expect(not BOOK.capture(id,"",pick,at-4,pos),"old receipt")
			_expect(BOOK.capture(id,"",pick,at,pos),"shot "+id+pick)
			_expect(not BOOK.capture(id,"",pick,at,pos) and GameState.money==before,"duplicate "+id)
	_close(236)
	_expect(BOOK.pages(236).size()==32 and BOOK.paired_count(BOOK.pages(236),236)==16,"missing pairs")
	_expect(BOOK.pin("leather__b",236) and SaveManager.load_game(0),"reload")
	_expect(BOOK.pinned(236).get("week")==200 and BOOK.pages(236).size()==32,"pin lost")
	_expect(BOOK.pages(192).is_empty(),"future prints")
	var book := BOOK.book()
	book["display"]=5
	book["roof__a"]=[196,"x",null]
	book["roof__b"]=[200,1.0,0.0]
	_expect(BOOK.pinned(236).is_empty() and BOOK.pages(236).size()==30,"damaged proof")
	_fresh()
	_close(200)
	GameState.flags.jiyeon_romance_started=true
	GameState.flags.arc_jiyeon_year5_return_seen=true
	_expect(CITY.remember("jamsil",200,"jiyeon","b"),"Jiyeon outing")
	GameState.flags.jiyeon_left=true
	_expect(not BOOK.capture("jamsil","jiyeon","b",200,BOOK.spot("jamsil","b")),"stale partner")
	_expect(not BOOK.capture("jamsil","","b",200,BOOK.spot("jamsil","b")),"wrong partner")
	_expect(BOOK.pages(200).is_empty(),"other run")
	_close(204)
	_expect(CITY.remember("jamsil",204,"","a") and BOOK.capture("jamsil","","a",204,BOOK.spot("jamsil","a")),"solo walk")
	_close(208)
	GameState.flags.daeun_romance_started=true
	_expect(CITY.remember("jamsil",208,"daeun","b") and BOOK.capture("jamsil","daeun","b",208,BOOK.spot("jamsil","b")),"date")
	GameState.flags.daeun_divorced=true
	_expect(BOOK.paired_count(BOOK.pages(208),208)==0 and BOOK.pages(208).size()==2,"crossed dates")


func _room(at: int) -> ROOM:
	_close(at)
	var node := ROOM.new()
	node.week=at
	node.stamp=BOOK.date(at)
	add_child(node)
	return node


func _tap_pad(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index=button
		event.pressed=down
		Input.parse_input_event(event)
		await get_tree().process_frame
	await get_tree().process_frame


func _tour(lang: String) -> void:
	_fresh()
	LocaleManager.set_language(lang)
	GameState.flags.daeun_romance_started=true
	var season := BGMPlayer._current_season_key
	for side in ["a","b"]:
		var room := _room(156 if side=="a" else 160)
		var cash: float = GameState.money
		if side=="b":
			room.items.folio.pressed.emit()
			await _view(room,"revisit")
			_check_card_date(room,BOOK.date(156))
			_expect(room.items.revisit.has_focus(),"revisit focus")
			await _tap_pad(JOY_BUTTON_A)
		else:
			room.items.walk.pressed.emit()
			room.trip.items.more.pressed.emit()
			room.trip.items.palace.pressed.emit()
			room.trip.items.invite.pressed.emit()
		var guide:=room.trip
		_expect(guide.together=="daeun" and guide.outing=="palace","revisit target")
		if side=="b": await _view(room,"return")
		guide.items[side].pressed.emit()
		_expect(BGMPlayer._current_season_key=="cherry","settlement season")
		if side=="a": await _view(room,"date")
		_expect(guide.items.souvenir.has_focus(),"shutter focus")
		await _tap_pad(JOY_BUTTON_A)
		_expect(room.page=="camera" and not guide.visible,"handoff")
		await _tap_pad(JOY_BUTTON_B)
		_expect(room.page=="travel" and guide.items.souvenir.has_focus(),"back")
		await _tap_pad(JOY_BUTTON_A)
		_expect(room.page=="camera","pad reopen shutter")
		room._move(Vector2(.5,.5))
		room._shoot()
		_expect(room.page=="camera","miss")
		await _tap_pad(JOY_BUTTON_X)
		_expect(room.guide,"pad hint")
		var target := BOOK.spot("palace",side)
		for step in 4: await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
		for step in (1 if side=="a" else 8):
			await _tap_pad(JOY_BUTTON_DPAD_UP if side=="a" else JOY_BUTTON_DPAD_DOWN)
		_expect(room._in_focus(),"pad aim")
		if side=="b": await _view(room,"finder")
		await _tap_pad(JOY_BUTTON_A)
		_expect(room.page=="review","pad shutter")
		if side=="a": await _view(room,"review")
		room.items.again.pressed.emit()
		room._move(target)
		room._shoot()
		room.items.keep.pressed.emit()
		await _view(room,"print"+side)
		_expect(room.page=="folio" and room.prints.size()==(1 if side=="a" else 2),"kept")
		if side=="a":
			room.items.pin.pressed.emit()
			room._back()
			guide.items.souvenir.pressed.emit()
			_expect(room.page=="folio","replayed")
		else:
			_expect(BOOK.pinned(160).get("pick")=="a" and BOOK.paired_count(room.prints,160)==1,"pair")
			_expect(room.items.home.has_focus(),"accidental unpin")
			var start := room.print_index
			await _tap_pad(JOY_BUTTON_DPAD_LEFT)
			_expect(room.print_index!=start and room.items.prev.has_focus(),"pad previous")
			_check_card_date(room,BOOK.date(156))
			await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
			_expect(room.print_index==start and room.items.next.has_focus(),"pad next")
			_check_card_date(room,BOOK.date(160))
			_expect(WALLET.pin("palace"),"old framed card")
		room.items.home.pressed.emit()
		_expect(GameState.money==cash and GameState.turn==room.week+1 and BGMPlayer._current_season_key==season,"return")
		if side=="b": await _view(room,"room")
		room.items.folio.pressed.emit()
		room._back()
		_expect(room.items.folio.has_focus(),"room focus")
		room.queue_free()
		await get_tree().process_frame
	GameState.flags.daeun_divorced=true
	var past := _room(164)
	past.items.folio.pressed.emit()
	_expect(not past.items.has("revisit") and past.prints.size()==2,"former companion invited")
	past.queue_free()
	await get_tree().process_frame
	var first := _room(164)
	first.items.walk.pressed.emit()
	first.trip.items.river.pressed.emit()
	first.trip.items.shop.pressed.emit()
	first.trip.items.a.pressed.emit()
	first.trip.items.pay.pressed.emit()
	_expect(first.trip.items.souvenir.has_focus(),"paid shutter focus")
	first.trip.items.souvenir.pressed.emit()
	first._move(BOOK.spot("noodle","a"))
	first._shoot()
	first._keep()
	first._back()
	_expect(first.trip.mode=="shop" and GameState.money==995500,"charged twice")
	first.trip._back()
	first.trip.items.photo.pressed.emit()
	first.items.bridge.pressed.emit()
	first._move(WALLET.SUBJECTS.bridge)
	first._shoot()
	first._keep()
	_expect(first.page=="album" and "bridge" in WALLET.walk_ids(),"old gallery")
	first._back()
	_expect(first.trip.mode=="visit" and first.trip.items.photo.has_focus(),"map return")
	first.queue_free()
	await get_tree().process_frame
	var again := _room(168)
	again.items.folio.pressed.emit()
	again.items.revisit.pressed.emit()
	_expect(again.trip.mode=="kitchen" and GameState.money==995500,"automatic noodle order")
	_expect(again.trip.items.b.has_focus(),"recipe repeat")
	await _view(again,"recipe")
	again.trip.items.b.pressed.emit()
	_expect(again.trip.items.back.has_focus() and GameState.money==995500,"recipe auto pay")
	GameState.money=0
	_expect(not BOOK.available(BOOK.read("noodle__a",168),168),"insufficient funds")
	again.queue_free()
	await get_tree().process_frame


# Width sweep is separate from the paid save flow. Re-use the same sheet
# textures between UI builds. Only this synthetic gallery fixture sets rows.
func _language_sweep() -> void:
	_fresh()
	_close(232)
	var keep := [M.picture("spark"),M.picture("leather"),M.picture("namsan"),M.picture("hannam")]
	var room:=_room(232)
	room.items.walk.pressed.emit()
	var guide:=room.trip
	var seen:=0
	for lang in LANGS:
		LocaleManager.set_language(lang)
		for pid in ["daeun","jiyeon"]:
			GameState.flags.daeun_romance_started=pid=="daeun"
			GameState.flags.jiyeon_romance_started=pid=="jiyeon"
			GameState.flags.arc_jiyeon_year5_return_seen=pid=="jiyeon"
			for id in M.CARDS:
				if id=="noodle": continue
				var idx := M.CARDS.find(id)
				var at := 200 if idx>=3 else 208+idx*12
				guide.week=at
				guide.district=clampi(idx-4,0,3)
				var spot := BOOK.spot(id,"a")
				GameState.flags[CITY.WALKS]={str(at-4):{id+"_"+pid:"a"}}
				GameState.flags[BOOK.STORE]={BOOK.key(id,pid,"a"):[at-4,spot.x,spot.y]}
				guide._out(id,pid)
				await get_tree().process_frame
				await get_tree().process_frame
				_bounds(guide)
				_expect(guide.items.b.has_focus(),"return focus "+id)
				GameState.flags[CITY.WALKS][str(at)]={id+"_"+pid:"b"}
				guide._out(id,pid)
				await get_tree().process_frame
				await get_tree().process_frame
				_bounds(guide)
				seen+=2
	room.queue_free()
	await get_tree().process_frame
	_expect(keep.size()==4 and seen==300,"incomplete localized screen sweep")
	print("SEOUL_ALBUM_LAYOUTS ",seen)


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
	_proof()
	for lang in LANGS: await _tour(lang)
	if DisplayServer.get_name()=="headless": await _language_sweep()
	_failures.append_array(fixture._failures)
	fixture.free()
	await _release_audio_for_exit()
	_expect(shots==45,"incomplete views "+str(shots))
	for failure in _failures: push_error(failure)
	if _failures.is_empty(): print("SEOUL_ALBUM_CHECK_OK views=",shots," targets=32 sets=16")
	else: print("SEOUL_ALBUM_CHECK_FAIL ",_failures.size())
	get_tree().quit(0 if _failures.is_empty() else 1)
