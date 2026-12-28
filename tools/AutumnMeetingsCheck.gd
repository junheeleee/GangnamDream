extends Node
## Fixture only up to week 80. From the store on, the real payment, calendar,
## read receipt, gallery and relationship owners must agree with each other.
const AUTUMN := preload("res://systems/AutumnMeetings.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const STAGE := preload("res://systems/AutumnStage.gd")
const WEEKS := {"sep":81, "w85":85, "w86":86, "w87":87, "w88":88, "nov":92}
var story := AUTUMN.new()
var prefix: Dictionary
var played := 0
var prompts := 0
var memories := 0
var where := ""


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func prepare_route() -> bool:
	GameState.start_new_game()
	if not FLOW.initialize_fresh_run():
		return _fail("fresh")
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	fixture._production_prepared_owner(GameState.serialize().duplicate(true), 81)
	var errors := str(fixture._failures)
	var ok := fixture._failures.is_empty()
	fixture.free()
	if not ok:
		return _fail(errors)
	GameState.money = 1000000
	GameState.flags.ep4_coin = true
	GameState.flags.ep4_spoke = true
	GameState.flags.ep4_lunch = true
	GameState.flags.jiyeon_kept_cafe_appointment = true
	prefix = GameState.serialize().duplicate(true)
	# Markers alone may not fabricate either invitation on an old save.
	if story.due(81) != "" or story.due(85) != "":
		return _fail("flags without witnesses")
	return true


func _run() -> void:
	if not prepare_route():
		return
	for lang in LocaleManager.SHIPPING_LANGUAGES:
		LocaleManager.set_language(lang)
		DataRegistry.reload()
		for test in [
				["pending", ["1111","111","1",null,"11",""], 0, ""],
				["lunch", ["00001","001","0","10","1",""], 18000, "daeun"],
				["lunch", ["00000","110","1","11","00",null], 0, "jiyeon"],
				["lunch", ["0101","000","0",null,"10",null], 500, "jiyeon"],
				["absent", [null,"110","0",null,"00",null], 0, "jiyeon"]]:
			where = lang + "/" + str(test[1])
			if not _path(test[0], test[1], test[2], test[3]):
				return
		await get_tree().process_frame
	await AudioManager.drain_pending_timers_for_exit()
	print("AUTUMN_MEETINGS_OK routes=25 played=", played, " prompts=", prompts, " memories=", memories)
	get_tree().quit()


func _prior(id: String, week: int, reply: int) -> void:
	GameState.event_log.append({"event_id":id, "turn":week, "choice_index":reply})
	GameState.events_seen += 1


func _path(bus: String, tickets: Array, fare: int, partner: String, starts: Dictionary = {}) -> bool:
	GameState._restore_serialized_snapshot_exact(prefix.duplicate(true))
	_prior(AUTUMN.FRIDAY, 63, 0)
	if bus != "absent":
		_prior("ep4_bill", 17, 0)
		_prior("ep4_bus", 17, 2 if bus == "pending" else 0)
		if bus == "pending":
			GameState.flags.erase("ep4_lunch")
			_prior("ep4_goal", 17, 1)
	if not FLOW.valid_session():
		return _fail("fixture")
	var age: bool = bus != "absent" and tickets[3] != "11"
	if age:
		GameState.deferred_events.append({"event_id":AUTUMN.AGE, "trigger_turn":87})
	var seed := AUTUMN.origin()
	if not seed.friday or (seed.start == "") != (bus == "absent"):
		return _fail("witnesses")
	var before: Dictionary = MetaProgression.data.get("scene_replay_snapshots", {}).duplicate(true)
	for week in range(81, 93):
		var day: Variant = WEEKS.find_key(week)
		if day != null:
			var ticket: Variant = tickets[AUTUMN.DAYS.find(day)]
			var expected: String = "" if ticket == null else AUTUMN.SCENES[day]
			var booked: bool = day == "w87" and age
			if booked and not _birthday(expected, 0 if ticket == null else 1):
				return false
			if story.due(week) != expected:
				return _fail("week %d expected %s got %s" % [week, expected, story.due(week)])
			if ticket != null and not _encounter(day, expected, ticket, fare, booked, starts):
				return false
			if story.due(week) != "":
				return _fail("repeat")
		if week == 92:
			break
		if not FLOW.ready_to_advance() or not FLOW.apply_background_for_turn(week):
			return _fail("routine")
		GameState.turn = week + 1
		GameState.week_of_month = week % 4 + 1
		GameState.month = int(week / 4.0) % 12 + 1
		if not FLOW.complete_turn(week):
			return _fail("next")
	if VISITS.partner() != partner:
		return _fail("partner")
	for key: String in ["daeun", "jiyeon"]:
		if bool(GameState.flags.get(key + "_romance_started", false)) != (key == partner):
			return _fail("romance " + key)
		if bool(GameState.flags.get("arc_" + key + "_first_kiss_seen", false)) != (key == partner):
			return _fail("memory " + key)
	if partner == "jiyeon" and preload("res://systems/JiyeonSpeech.gd").close_now():
		return _fail("speech")
	if partner == "" and MetaProgression.data.get("scene_replay_snapshots", {}) != before:
		return _fail("friendship left a kiss")
	return true


func _birthday(expected: String, pick: int) -> bool:
	if story.due(87) != "" or GameState.claim_deferred_event(AUTUMN.AGE, 87).is_empty():
		return _fail("reservation")
	if not FLOW.begin_chain([AUTUMN.AGE]):
		return _fail("birthday start")
	var card: Dictionary = DataRegistry.find_event(AUTUMN.AGE)
	if not GameState.apply_choice(card, card.choices[pick]) or not FLOW.close_result(AUTUMN.AGE, pick):
		return _fail("birthday answer")
	var queue: Array = FLOW.snapshot().chain.pending_event_ids
	if expected.is_empty():
		return (queue.is_empty() and FLOW.close_chain()) or _fail("uninvited")
	if queue != [expected] or not FLOW.valid_session():
		return _fail("invitation")
	return true


func _encounter(day: String, id: String, ticket: String, fare: int, booked: bool, starts: Dictionary) -> bool:
	if not booked and not FLOW.begin_chain([id]):
		return _fail("begin " + day)
	if starts.has(id):
		starts[id] = GameState.serialize().duplicate(true)
	var cash: float = GameState.money
	var lang := LocaleManager.language
	var scene := story.resume(id, {}, false, lang)
	for i in ticket.length():
		var restored := story.resume(id, {"autumn_answers":ticket.left(i)}, false, lang)
		if scene.is_empty() or restored != scene or scene.choices.size() != 2:
			return _fail("restore " + day)
		if scene.autumn_question == "d_saturday":
			GameState.money = 17999
			var blocked := story.advance(scene, 1, lang).is_empty()
			GameState.money = cash
			if not blocked:
				return _fail("fare")
		scene = story.advance(scene, int(ticket[i]), lang)
		prompts += 1
	if ticket == "":
		scene = story.advance(scene, 0, lang)
	if scene.is_empty() or scene.autumn_answers != ticket or scene.choices.size() != 1 or cash != GameState.money:
		return _fail("question " + day)
	var choice: Dictionary = scene.choices[0]
	var tampered := choice.duplicate(true)
	tampered.effects.money += 1
	if GameState.apply_choice(scene, tampered) or not GameState.apply_choice(scene, choice):
		return _fail("payment " + day)
	var amount := fare if day == "sep" else (12000 if day == "w86" else 0)
	if GameState.apply_choice(scene, choice) or GameState.money != cash - amount:
		return _fail("double payment " + day)
	if day != "nov":
		var result := story.resume(id, {"autumn_answers":ticket}, true, lang)
		if result.is_empty() or result.autumn_result_pages != scene.autumn_result_pages:
			return _fail("reload result " + day)
		if not _gallery(id, scene.autumn_result_pages):
			return false
	if not FLOW.close_result(id, 0) or FLOW.close_result(id, 1) or not FLOW.close_chain() or not FLOW.valid_session():
		return _fail("close " + day)
	played += 1
	return true


func _gallery(id: String, pages: Array) -> bool:
	for line: Array in pages:
		var kiss: bool = (line[0] == "d_first_kiss" and line[1] == 5) or (line[0] == "j_accept" and line[1] == 0)
		var root := AUTUMN.STALL_MEMORY if id == AUTUMN.SCENES.w87 else AUTUMN.GATE_MEMORY
		var previous := MetaProgression.get_scene_replay_snapshot(root) if kiss else {}
		if story.remember(id, line) != kiss:
			return _fail("capture " + str(line))
		if not kiss:
			continue
		var snapshot := MetaProgression.get_scene_replay_snapshot(root)
		if snapshot.is_empty() or (not previous.is_empty() and previous != snapshot):
			return _fail("unlock")
		var wrong := snapshot.duplicate(true)
		wrong.autumn.answer = "11"
		if not MetaProgression.validate_scene_replay_snapshot(root, wrong).is_empty():
			return _fail("refusal")
		var frozen := MetaProgression.data.duplicate(true)
		var chat := AUTUMN.new().replay(snapshot, LocaleManager.language)
		if chat.is_empty() or chat.choices.size() != 1 or MetaProgression.data != frozen:
			return _fail("replay")
		for i in chat.autumn_pages.size():
			if STAGE.cut(chat, -1, i).is_empty():
				return _fail("stage " + str(i))
		memories += 1
	return true


func _fail(message: String) -> bool:
	printerr("AUTUMN_MEETINGS_FAIL ", where, " ", message)
	if is_inside_tree():
		get_tree().quit(1)
	return false
