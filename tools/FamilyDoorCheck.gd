extends Node
## Prepare only the elapsed calendar through W88. Exercise the real family
## chain, wallet, unanswered prompt, result restoration and the legacy-only W112 reservation.
const F := preload("res://systems/FullStoryFlow.gd")
const D := preload("res://systems/FamilyDoor.gd")
const H := preload("res://systems/FamilyDoorHistory.gd")
const LANGUAGES := ["ko", "en", "ja", "zh-CN", "zh-TW"]
var prefix := {}
var path := ""
var receipts := 0
var error := ""


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _prepare() -> bool:
	GameState.start_new_game()
	if not F.initialize_fresh_run():
		return _fail("fresh")
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	fixture._production_prepared_owner(GameState.serialize().duplicate(true), 89)
	var errors := str(fixture._failures)
	var ok := fixture._failures.is_empty()
	fixture.free()
	if not ok:
		return _fail(errors)
	GameState.money = 2000000
	GameState.flags.arc_sangchul_met_seen = true
	prefix = GameState.serialize().duplicate(true)
	var raw: Dictionary = DataRegistry.find_event(H.VISIT)
	if D.active(H.VISIT) or not is_same(raw, D.resume(raw, {}, false, "ko")):
		return _fail("retroactive upgrade")
	if not F.begin_chain([H.VISIT]):
		return _fail("open")
	var old: Dictionary = GameState.serialize().duplicate(true)
	old.flags[F.STATE_KEY].chain.erase("family_visit")
	GameState.load_from_dict(old)
	if not F.valid_session() or D.active(H.VISIT) or not is_same(raw, D.resume(raw, {}, false, "ko")):
		return _fail("legacy visit")
	return true


func _run() -> void:
	var ok := _prepare() and _catalog() and _frames()
	var runs := 0
	for lang: String in LANGUAGES:
		if not ok:
			break
		LocaleManager.set_language(lang)
		DataRegistry.reload()
		for way in 4:
			for legacy in [false, true]:
				path = "%s/%d/legacy=%s" % [lang, way, legacy]
				if not _case(way, lang, legacy):
					ok = false
					break
				runs += 1
			if not ok:
				break
		await get_tree().process_frame
	await AudioManager.drain_pending_timers_for_exit()
	BGMPlayer.stop()
	for stream in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		stream.stop()
	# The calendar closes on a month cue. A fixed-fps headless run can exit
	# before the audio thread has consumed the last stop request.
	var mix := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	var until := Time.get_ticks_msec() + clampi(ceili(mix * 2000.0) + 30, 120, 300)
	while Time.get_ticks_msec() < until:
		OS.delay_msec(5)
		await get_tree().process_frame
	if not ok or runs != 40 or receipts != 200:
		push_error("FAMILY_DOOR_CHECK_FAIL %s %s W%d receipt=%d" % [path, error, GameState.turn, receipts])
		get_tree().quit(1)
		return
	print("FAMILY_DOOR_CHECK_OK runs=%d receipts=%d" % [runs, receipts])
	get_tree().quit(0)


func _fail(message: String) -> bool:
	error = message
	return false


func _open(id: String, lang: String) -> Dictionary:
	return D.resume(DataRegistry.find_event(id), {}, false, lang)


func _forward(week: int) -> bool:
	if not F.close_chain():
		return _fail("chain not closed")
	while GameState.turn < week:
		var was: int = GameState.turn
		if not F.valid_session() or not F.apply_background_for_turn(was):
			return _fail("routine")
		GameState.advance_calendar()
		if not F.complete_turn(was):
			return _fail("calendar")
	return F.valid_session() and GameState.turn == week


func _commit(event: Dictionary, id: String, answer: int, expense: int, lang: String) -> bool:
	if event.get("id") != id or event.get("family_choice") != answer:
		return _fail("wrong reply in " + id)
	var raw: Dictionary = DataRegistry.find_event(id)
	var before: float = GameState.money
	var size: int = GameState.events_seen
	var fake := event.duplicate(true)
	fake.choices[answer].effects.money = 999999
	if GameState.apply_choice(fake, fake.choices[answer]) or GameState.apply_choice(raw, raw.choices[answer]):
		return _fail("substituted receipt")
	EventManager.current_event = event
	if not EventManager.resolve_current_event(answer):
		return _fail("commit " + id)
	var choice: Dictionary = event.choices[answer]
	if choice.get("text", "").is_empty() or choice.get("result_text", "").is_empty() \
			or GameState.apply_choice(event, choice) or GameState.events_seen != size + 1 \
			or GameState.money != before - expense:
		return _fail("wrong text, cost or duplicate " + id)
	var resume := {"event_id":id, "family_door":event.family_door, "pending_result_choice_index":answer}
	if not F.valid_session() or D.resume(raw, resume, true, lang) != event:
		return _fail("open result " + id)
	if F.close_result(id, (answer + 1) % 2) or not F.close_result(id, answer) or not F.close_result(id, answer):
		return _fail("result index")
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or D.resume(raw, JSON.parse_string(JSON.stringify(resume)), true, lang) != event \
			or GameState.money != before - expense or GameState.events_seen != size + 1:
		return _fail("restore " + id)
	var state := F.snapshot()
	for row: Dictionary in [GameState.event_log.back(), state.read_receipts[str(GameState.turn)].back(), state.chain.closed_results.back()]:
		if row.event_id != id or row.choice_index != answer or H.saved(row.family_door) != event.family_door:
			return _fail("conflicting accounts " + id)
	resume.family_door = {"home":"other"}
	if not D.resume(raw, resume, true, lang).is_empty():
		return _fail("corrupt stamp")
	receipts += 1
	return true


func _case(way: int, lang: String, legacy: bool) -> bool:
	# Play the very same visit on both sides of the save boundary.
	var checkpoint_before := prefix.duplicate(true)
	if legacy:
		checkpoint_before.flags.erase(F.GUARANTOR.OPT_IN)
	GameState.load_from_dict(checkpoint_before)
	if GameState.flags.has(F.GUARANTOR.OPT_IN) == legacy:
		return _fail("wrong story generation")
	var blocked := way == 1
	GameState.flags.sangchul_reported = blocked
	# The reunion stores first_train on Jaehyuk, never on the run itself.
	# Reading a legacy visit must not create a missing cast member.
	const REUNION := preload("res://systems/BarracksReunion.gd")
	GameState.cast.erase("jaehyuk")
	if D.MEMORY.received_scarf() or GameState.cast.has("jaehyuk"):
		return _fail("invented reunion")
	var scarf := (way + LANGUAGES.find(lang)) % 2 == 0
	if scarf:
		var prior := REUNION.resolve(DataRegistry.find_event(REUNION.FIRST),
				{"event_id":REUNION.FIRST, "reunion_replies":"0000"}, false)
		GameState.apply_cast_effect("jaehyuk", prior.choices[way % 2].cast_effects.jaehyuk)

	GameState.housing = ["gosiwon", "oneroom", "villa", "apartment", "gangnam"][LANGUAGES.find(lang)]
	if not F.begin_chain([H.VISIT]) or not D.active(H.VISIT):
		return _fail("no visit")
	var room := way % 2
	var menu := _open(H.VISIT, lang)
	if not _commit(D.advance(menu, room, lang), H.VISIT, 1 - room, [48000,60000][room], lang):
		return false
	if GameState.flags.get("hid_room_from_parents", false) != (room == 1):
		return _fail("room order")
	var offer := _open(H.TRAVEL, lang)
	if offer.choices.size() != (3 if blocked else 4) or (blocked and not D.advance(offer, 3, lang).is_empty()):
		return _fail("Sangchul")
	var balance: float = GameState.money
	for i in [0, 2]:
		var fare: int = 53000 if i == 0 else 300000
		GameState.money = fare - 1
		if GameState.choice_available(offer, offer.choices[i]) or not D.advance(offer, i, lang).is_empty():
			return _fail("unfunded")
		GameState.money = fare
		if not GameState.choice_available(offer, offer.choices[i]) or D.advance(offer, i, lang).is_empty():
			return _fail("exact fare")
	GameState.money = balance
	if not _commit(D.advance(offer, way, lang), H.TRAVEL, way, [53000,0,300000,0][way], lang):
		return false
	var week := 92 if way == 2 else 91
	if not _forward(week) or D.due(week) != H.WARD:
		return _fail("Saturday")
	GameState.flags.father_passed = true
	if D.due(week) != "":
		return _fail("absent father")
	GameState.flags.erase("father_passed")
	var checkpoint: Dictionary = GameState.serialize().duplicate(true)
	var sibling := "arc_y2_autumn_package" if week == 92 else "arc_jiyeon_05_epilogue"
	var roots := [sibling]
	if not F.begin_chain(roots) or not F.begin_chain(roots) or roots != [H.WARD, sibling]:
		return _fail("lost concurrent story")
	GameState.load_from_dict(checkpoint)
	if not F.begin_chain([H.WARD]) or not _visit(way, week, lang):
		return false
	if not _forward(96) or D.due(96) != H.PHONE:
		return _fail("December phone")
	const AFTER := preload("res://systems/AfterChoice.gd")
	var index := (way + LANGUAGES.find(lang)) % 4
	if AFTER._suit().get("text") != AFTER._words(["coat", "coat_visit" + str(index), "coat_end"]):
		return _fail("lost laundry memory")
	var last := [H.CLOSE, "arc_year2_scene"]
	if not F.begin_chain(last) or last != [H.PHONE, H.CLOSE, "arc_year2_scene"]:
		return _fail("year-end order")
	var phone := 1 - room
	if not _commit(D.advance(_open(H.PHONE, lang), phone, lang), H.PHONE, phone, 0, lang):
		return false
	var entered: bool = GameState.flags.get("visited_father", false)
	if (entered and legacy) != GameState.has_deferred_event("arc_father_06_confession") \
			or entered != GameState.flags.get("father_reconciled", false):
		return _fail("future confession")
	for item in GameState.deferred_events:
		if item.event_id == "arc_father_06_confession" and item.trigger_turn != 112:
			return _fail("confession date")
	var diary := way % 3
	var notebook := _open(H.CLOSE, lang)
	var first_line := "thanks" if way == 3 else "thanks_no_ward"
	if not scarf:
		first_line = "thanks_no_scarf" if way == 3 else "thanks_pears"
	if menu.family_door.scarf != scarf or notebook.family_pages[0][0] != first_line \
			or not str(notebook.description).begins_with(D.SCENE.WORDS.data[first_line][lang]):
		return _fail("scarf and room in the year-end notebook")
	const NICKNAME := {"ko":"다섯 그릇", "en":"Five Bowls", "ja":"ご飯五杯", "zh-CN":"五碗饭", "zh-TW":"五碗飯"}
	var contact: String = preload("res://locale/barracks_reunion.json").data.saved1[lang]
	var message: String = D.SCENE.WORDS.data.friend[lang]
	if not contact.contains(NICKNAME[lang]) or not message.contains(NICKNAME[lang]) \
			or str(notebook.get("description", "")).count(message) != 1:
		return _fail("year-end text and Jaehyuk's saved nickname")
	if not _commit(D.advance(notebook, diary, lang), H.CLOSE, diary, 0, lang):
		return false
	return _closed(week)


# Event log pages may expire long before the ending. The closed receipts
# must suffice on their own, but any surviving copy must agree.
func _closed(week: int) -> bool:
	var flow := F.snapshot()
	var saved: Variant = D.history(flow)
	if not saved is Dictionary or saved.size() != H.ORDER.size() \
			or flow.chain.pending_event_ids != ["arc_year2_scene"]:
		return _fail("notebook and last scene")
	var rows := {}
	for key in ["89", str(week), "96"]:
		rows[key] = flow.read_receipts[key].duplicate(true)
	if H.read(rows, []) != saved:
		return _fail("aged log")
	var arrival: Dictionary = rows[str(week)].front()
	if arrival.event_id != H.WARD:
		return _fail("hospital slot")
	var conflict := arrival.duplicate(true)
	conflict.family_door.home = H.HOMES[1] if arrival.family_door.home == H.HOMES[0] else H.HOMES[0]
	if H.read(rows, [conflict]) != null:
		return _fail("contradictory copy")
	var changed := rows.duplicate(true)
	changed[str(week)][0].family_door.mother = 0 if arrival.choice_index == 3 else 0.5
	if H.read(changed, []) != null:
		return _fail("impossible answer")
	changed = rows.duplicate(true)
	changed[str(week)][0].erase("family_door")
	if H.read(changed, []) != null:
		return _fail("mixed visits")
	var other := 91 if week == 92 else 92
	arrival.turn = other
	if H.read({"89":rows["89"], str(other):[arrival]}, []) != null:
		return _fail("ticket and arrival disagree")
	return true


func _visit(way: int, week: int, lang: String) -> bool:
	var ward := (way + LANGUAGES.find(lang)) % 4
	var before: float = GameState.money
	var count: int = GameState.events_seen
	var next := D.advance(_open(H.WARD, lang), ward, lang)
	if ward < 3:
		if next.get("family_ward") != ward or next.choices.size() != 2 or next.has("family_choice") \
				or GameState.apply_choice(next, next.choices[0]) or GameState.money != before or GameState.events_seen != count:
			return _fail("intermediate reply")
		var raw: Dictionary = DataRegistry.find_event(H.WARD)
		var saved := {"event_id":H.WARD, "family_ward":ward, "family_door":next.family_door}
		GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
		saved = JSON.parse_string(JSON.stringify(saved))
		var other: String = LANGUAGES[(LANGUAGES.find(lang) + 1) % LANGUAGES.size()]
		var restored := D.resume(raw, saved, false, other)
		if restored.get("family_ward") != ward or restored.description == next.description or D.resume(raw, saved, false, lang) != next:
			return _fail("restoring mother")
		saved.family_ward = 3
		if not D.resume(raw, saved, false, lang).is_empty():
			return _fail("question outside")
		next = D.advance(next, way % 2, lang)
		if next.family_door.get("mother") != way % 2:
			return _fail("mother reply")
	elif next.has("family_ward") or next.family_door.has("mother"):
		return _fail("asked without entering")
	if not _commit(next, H.WARD, ward, 61000 if week == 92 else 8000, lang):
		return false
	const AFTER := preload("res://systems/AfterChoice.gd")
	if AFTER._suit().get("text") != AFTER._words(["coat", "coat_address", "coat_end"]):
		return _fail("same-day recall")
	return GameState.flags.get("visited_father", false) == (ward < 3)


# These lines are selected at runtime from a separate five-language script.
# Keep both old registry events and the new text covered, including paths
# skipped by the four playthroughs in each language.
func _catalog() -> bool:
	var actor_map: Dictionary = D.SCENE.ACTING.data
	var script: Dictionary = D.SCENE.WORDS.data
	if script.size() != actor_map.size():
		return _fail("unmapped passage")
	var pages := 0
	for key: String in actor_map:
		var source: Dictionary = actor_map[key]
		var local: Dictionary = script.get(key, {})
		if local.size() != LANGUAGES.size() or source.voice.size() != source.lines.size():
			return _fail("incomplete " + key)
		for language: String in LANGUAGES:
			var body: String = local.get(language, "")
			var parts := body.split("\n\n", true)
			if parts.size() != source.voice.size() or body.count("{name}") != local.ko.count("{name}"):
				return _fail("paragraph or name in %s/%s" % [key, language])
			for part: String in parts:
				if part.strip_edges().is_empty():
					return _fail("blank in %s/%s" % [key, language])
		if source.has("answer"):
			continue
		for home: String in H.HOMES:
			for i in source.voice.size():
				var who: String = source.voice[i]
				var scene := D.SCENE.STAGE.cut([key, i, who], home)
				if not _valid_cut(key, scene, who, home):
					return _fail("stage %s/%s/%d" % [key, home, i])
				pages += 1
	print("FAMILY_DOOR_CATALOG rows=%d staged=%d" % [script.size(), pages])
	return true


func _valid_cut(key: String, scene: Dictionary, who: String, home: String) -> bool:
	if scene.is_empty() or not ImageRegistry.BACKGROUNDS.has(scene.background) \
			or not BGMPlayer.AMBIENCE_TRACKS.has(scene.ambience):
		return false
	if who != "_" and (who not in scene.participants or D.SCENE.STAGE.caption(who, "민준").is_empty()):
		return false
	if not scene.portrait.is_empty() and (scene.channel != "in_person" or not ImageRegistry.PORTRAITS.has(scene.portrait)):
		return false
	var expected := ""
	if key in ["bundle", "late"]:
		expected = "y2_door_room" if home == "goshiwon_room" else "y2_door_home"
	elif key in ["lever", "back", "back_later", "quiet"]:
		expected = "y2_door_ward"
	if scene.insert != expected:
		return false
	if expected.is_empty():
		return true
	var sound: String = BGMPlayer.scene_audio_contract("", expected).get("ambience", "")
	if expected == "y2_door_home":
		if sound != "current_housing":
			return false
		sound = "oneroom" if home == "apartment" else "apartment"
	return scene.portrait.is_empty() and sound == scene.ambience \
		and expected not in ImageRegistry.get_gallery_cg_ids() and not ImageRegistry.get_cg(expected).is_empty()


# Use the same texture on both sides of a transition. A resize must not
# change the crop of the outgoing image to that of the incoming location.
func _frames() -> bool:
	const FRAME := preload("res://systems/FamilyDoorFrame.gd")
	var source := TextureRect.new()
	var leaving := TextureRect.new()
	var ok := true
	for rect: TextureRect in [source, leaving]:
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.resized.connect(FRAME.reframe.bind(rect))
		add_child(rect)
	for key: String in FRAME.INSERTS:
		source.texture = ImageRegistry.load_texture(ImageRegistry.get_cg(key))
		leaving.texture = source.texture
		source.size = Vector2(1280, 800)
		FRAME.show(source, key)
		leaving.size = Vector2(3440, 1440)
		FRAME.snapshot(leaving, source)
		ok = ok and source.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED \
			and leaving.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		source.size = leaving.size
		ok = ok and source.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		FRAME.show(source, "")
		ok = ok and source.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED \
			and leaving.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		leaving.size = Vector2(1920, 1080)
		ok = ok and leaving.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED
		FRAME.snapshot(leaving, source)
		ok = ok and not leaving.has_meta(FRAME.META)
	source.free()
	leaving.free()
	return ok or _fail("insert or transition crop")
