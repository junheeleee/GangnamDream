extends "res://tools/R3PropertyFinanceCheck.gd"
## Boundary fixtures only. These are not playthroughs.
const AFTER := preload("res://systems/AfterChoice.gd")
const JOB := preload("res://systems/CareerLife.gd")


func _ready() -> void:
	var qa := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	if not qa.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file() != qa:
		get_tree().quit(1)
		return
	AudioManager.sfx_enabled = false
	for row in AFTER.LINES.data.values():
		for code in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
			_expect(not str(row.get(code, "")).strip_edges().is_empty(), "missing " + code)
	_continuity()
	_routes()
	_work()
	await _release_audio_for_exit()
	for failure in _failures: push_error(failure)
	if _failures.is_empty(): print("AFTER_CHOICE_OK")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _continuity() -> void:
	GameState.start_new_game()
	GameState.turn = 49
	GameState.money = -500000.0
	_expect(AFTER.scene(49).is_empty(), "no rescue without refusal")
	GameState.flags.rejected_rescue_job = true
	_expect(AFTER.commit(49, "short", 0) != "" and GameState.current_job.is_empty(), "no hire on inquiry")
	_expect(AFTER.confirm_job(0) == AFTER.text("short_started") and GameState.current_job.get("id") == "job_01", "hire")
	var salary: float = GameState.monthly_income
	_expect(AFTER.confirm_job(0).is_empty() and GameState.money == -500000.0 and GameState.monthly_income == salary, "hire twice")
	GameState.turn = 126
	_expect(AFTER.scene(126).is_empty(), "absent receipt")
	GameState.event_log.append(_applied("arc_jaehyuk_04b_counter", 116, 1))
	_expect(AFTER.scene(126).get("id") == "other", "counter receipt")
	_expect(AFTER.commit(126, "lost", 0).is_empty() and AFTER.commit(126, "other", 1) == AFTER.text("other_1r"), "counter choice")
	_expect(AFTER.scene(126).is_empty(), "duplicate")
	GameState.turn = 189
	var original := {"choices": [{"text":"one"}, {"text":"two"}], "description":"old"}
	_expect(AFTER.morning(original) == original, "legacy morning")
	for event in ["arc_father_passing", "arc_y4_father_crisis_stabilized"]:
		GameState.event_log.clear()
		GameState.event_log.append(_applied(event, 188, 1))
		var changed := AFTER.morning(original)
		var key := "pass" if event == "arc_father_passing" else "stable"
		_expect(changed.description.begins_with(AFTER.text(key)) and original.description == "old", "morning body")
		_expect(changed.choices[1].result_text == AFTER.text(key + "_1"), "morning result")
		GameState.turn = 193
		GameState.flags[AFTER.BOOK]["lunch"] = {"week": 169, "pick": 0}
		_expect(AFTER.scene(193).get("text", "").contains(AFTER.text("second_pass" if key == "pass" else "second_live")), "new year")
		GameState.turn = 189
	GameState.turn = 233
	GameState.event_log.append(_applied("arc_y5_october_sound", 230, 1))
	_expect(AFTER.commit(233, "tune", 1) == AFTER.text("tune_1"), "song")
	_expect(AFTER.opening("daeunEnd0", "with_daeun").get("line") == AFTER.text("tuneOpen1"), "ending")
	_expect(AFTER.opening("jiyeonEnd0", "jiyeon_man").is_empty(), "other partner")
	GameState.flags.daeun_divorced = true
	_expect(AFTER.opening("daeunEnd0", "with_daeun").is_empty(), "former partner")


func _work() -> void:
	for id in ["job_03", "job_01"]:
		for path in 2:
			GameState.start_new_game()
			GameState.turn = 85
			GameState.flags[AFTER.FILM.FLOW.STATE_KEY] = {"profile": AFTER.FILM.FLOW.PROFILE_FULL}
			JOB.appoint(id, "", 2100000)
			for week in range(97, 227):
				GameState.turn = week
				var day := JOB.scene(week)
				if day.is_empty() or not day.id.begins_with(id): continue
				var pick := path if day.id == id + "_2" else 0
				JOB.commit(week, day.id, pick)
			var follow: String = JOB.YEARS.THREADS[id][path]
			_expect(JOB.YEARS.row(id + "_3_close").get("follow") == follow, "thread " + follow)
			_expect(JOB.YEARS.extra(id + "_end0") == AFTER.text(follow + "_end0"), "ending " + follow)
			GameState.turn = 240
			GameState.current_job = {}
			var past := preload("res://systems/CareerAfterword.gd").read()
			_expect(AFTER.text(follow + "_end0") in past.beats, "retired beat " + follow)
			_expect(past.people.contains(AFTER.text(follow + "_after0")), "retired reply " + follow)
			_expect(AFTER.text(follow + "_a") in past.titles, "retired heading " + follow)
			JOB.appoint(id, "", 2100000)
			GameState.flags.job_started_turn = 225
			_expect(JOB.YEARS._thread(id) == "" and JOB.YEARS.extra(id + "_end0") != AFTER.text(follow + "_end0"), "changed employer")


func _routes() -> void:
	# Replay both answers through the live weekly resolver, including a
	# serialized receipt round trip. Empty slots must remain empty.
	for option in 2:
		GameState.start_new_game()
		var events := {
			50:"arc_jaehyuk_01_reunion", 82:"arc_y2_hyunsu_night_bus", 101:"arc_35_birthday",
			104:"arc_jaehyuk_03_pitch", 112:"arc_father_06_confession", 117:"arc_jaehyuk_aftermath",
			132:"arc_sangchul_reckoning", 137:"arc_y3_truth_heard_by_none", 147:"arc_35_path_cost",
			153:"arc_y4_three_promises_deal_only", 164:"arc_y4_body_witness_hyunsu", 171:"arc_y4_first_room",
			174:"arc_y4_father_call_answered_on_ktx", 177:"arc_y4_borrowed_name_document_gap",
			189:"story_four_year", 210:"arc_y5_first_table", 222:"arc_37_ending_peace", 229:"arc_y5_sangchul_petition"}
		if option == 0:
			events.merge({116:"arc_jaehyuk_04a_ghost", 125:"arc_jaehyuk_04c_stand_up",
				167:"arc_y4_family_partner_collision", 182:"arc_y4_first_window",
				188:"arc_father_passing", 201:"hyunsu_year5_call_father_passed", 218:"arc_y5_first_call",
				230:"arc_y5_october_counter"})
		else:
			events.merge({116:"arc_jaehyuk_04b_counter", 167:"arc_y4_family_table_missed",
				182:"arc_y4_first_list", 188:"arc_y4_father_crisis_stabilized", 200:"hyunsu_year5_call",
				218:"arc_y5_first_map", 231:"arc_y5_october_photo"})
		var count := 0
		for week in range(49, 241):
			GameState.turn = week
			if week == 193:
				GameState.flags[AFTER.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
			if events.has(week):
				GameState.event_log.append(_applied(events[week], week, option))
			var day := AFTER.scene(week)
			if day.is_empty(): continue
			count += 1
			var reply := AFTER.commit(week, day.id, option)
			_expect(not day.text.is_empty() and (day.choices.is_empty() or not reply.is_empty()), day.id)
			_expect(AFTER.scene(week).is_empty(), "repeated " + day.id)
		_expect(count >= 40 and AFTER.answer("closing") == option, "incomplete route")
		_expect(AFTER.answer("meal") == (-1 if option == 0 else 1), "missed dinner on shared evening")
