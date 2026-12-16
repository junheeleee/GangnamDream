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
			GameState.flags.job_started_turn = 225
			_expect(JOB.YEARS._thread(id) == "" and JOB.YEARS.extra(id + "_end0") != AFTER.text(follow + "_end0"), "changed employer")
