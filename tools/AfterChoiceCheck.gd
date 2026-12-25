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
		_expect("ダエン" not in str(row.get("ja", "")), "Daeun name differs from the Japanese cast")
		for code in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
			_expect(not str(row.get(code, "")).strip_edges().is_empty(), "missing " + code)
	_paper_and_walk()
	_changwon()
	_embroidery_names()
	_third_year()
	_train_and_bench()
	_station()
	_call_and_viewing()
	_first_meal()
	_autumn_answers()
	_autumn_replies()
	_last_evening()
	_last_plan()
	_sleep_again()
	_late()
	_saturday()
	_check_cookie_names()
	_coat()
	_check_threads()
	_night_calls()
	_jiyeon_week()
	_continuity()
	_saturday_and_bell()
	_promises()
	_weekly_names()
	_saved_story_names()
	_routes()
	_work()
	await _release_audio_for_exit()
	for failure in _failures: push_error(failure)
	if _failures.is_empty(): print("AFTER_CHOICE_OK")
	get_tree().quit(0 if _failures.is_empty() else 1)


func _paper_and_walk() -> void:
	const P := preload("res://systems/YearFourChoices.gd")
	const FORMS := {
		P.DOCUMENT_GAP:["borrow_gap", "borrow0", "borrow1", "borrow2"],
		P.CONTRACT:["borrow_alone", "borrow_solo", "borrow_offer", "who_signed"],
		"arc_y4_borrowed_name":["borrow_daeun", "borrow_solo", "borrow_wait", "who_signed"],
		P.SEOUL:["borrow_jiyeon", "borrow_solo", "borrow_wait", "who_signed", "borrow_offer"],
		P.SEOUL_GAP:["borrow_missing", "borrow0", "borrow_offer", "who_signed"]}
	const LATER := {"borrow0":"fine_missing", "borrow1":"fine_offer", "borrow2":"fine_closed",
		"borrow_solo":"fine_solo", "borrow_offer":"fine_offer", "borrow_wait":"fine_copy", "who_signed":"fine_closed"}
	var language := LocaleManager.language
	for lang in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(lang)
		for id in FORMS:
			var form: Array = FORMS[id]
			var event: Dictionary = DataRegistry.find_event(id)
			_expect(event.choices.size() == form.size()-1, "paper count "+id)
			for i in event.choices.size():
				for option in 2:
					GameState.start_new_game()
					GameState.turn = 177
					GameState.money = 10000000
					_expect(GameState.apply_choice(event,event.choices[i]), "paper choice "+id)
					var before := [GameState.money, GameState.health, GameState.mental, GameState.event_log.duplicate(true)]
					GameState.turn = 178
					var reply: String = form[i+1]
					var shop := AFTER._words(["borrow",form[0],reply,"borrow_end"])
					_expect(AFTER.scene(178).get("text") == shop, "stamp shop "+id+str(i)+lang)
					_expect(AFTER.commit(178,"borrow",option) == AFTER.text("borrow_"+str(option)), "sample")
					var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
					GameState.flags[AFTER.BOOK] = book
					GameState.turn = 184
					for pen in [-1,0,1]:
						if pen >= 0: book.pen = {"week":130,"pick":pen}
						var line: String = "" if pen < 0 else ["fine_quote","fine_ask"][pen]
						var memory := AFTER._words(["fine","fine_"+str(option),LATER[reply],line,"fine_end"])
						_expect(AFTER.scene(184).get("text") == memory, "stamp memory "+id+str(i)+lang)
					_expect(AFTER.commit(184,"fine",option) == AFTER.text("fine_"+str(option)+"r"), "new rule")
					_expect(AFTER.scene(184).is_empty() and before == [GameState.money, GameState.health,
						GameState.mental, GameState.event_log], "stamp altered the filing")
		for cost in 3:
			for at in [147,148,149]:
				var option: int = (at + cost) % 2
				GameState.start_new_game()
				GameState.turn = 149
				GameState.event_log.append(_applied("arc_35_path_cost",at,cost))
				_expect(AFTER.scene(149).get("text") == AFTER._words(["walk","walk_"+str(cost),"walk_end"]), "walk origin")
				_expect(AFTER.commit(149,"walk",option) == AFTER.text("walk_"+str(option)+"r"), "walk reply")
				GameState.turn = 159
				var walk := AFTER._words([["walkback_tail","walkback_park"][option],"walkback_end",["walk_pair","walk_seat"][option]])
				_expect(AFTER.scene(159).get("text") == walk, "lost walk "+lang)
				AFTER.commit(159,"walkback",0)
				GameState.event_log.append(_applied("arc_y5_october_photo",231,0))
				GameState.turn = 232
				var library := AFTER._words(["place",["place_park","place_back"][option],"place_end"])
				_expect(AFTER.scene(232).get("text") == library, "library walk "+lang)
				_expect(AFTER.commit(232,"place",1-option) == AFTER.text("place_"+str(1-option)), "premature lecture")
				GameState.turn = 234
				var next := AFTER._words(["place_recall",["place_door","place_front"][option],"place_last"])
				_expect(AFTER.scene(234).get("text") == next, "wrong sisters "+lang)
				AFTER.commit(234,"place_last",0)
				_expect(AFTER.scene(234).is_empty(), "repeated lecture")
	LocaleManager.set_language(language)
	GameState.start_new_game()
	GameState.turn = 149
	GameState.event_log.append(_applied("arc_35_path_cost",150,0))
	_expect(AFTER.scene(149).is_empty(),"future walk")
	GameState.turn = 178
	GameState.event_log.append(_applied(P.SEOUL,177,4))
	_expect(AFTER.scene(178).is_empty(),"invalid contract")
	GameState.turn = 184
	GameState.flags[AFTER.BOOK] = {"borrow":{"week":178,"pick":1},"pen":{"week":131,"pick":0}}
	_expect(AFTER.scene(184).get("text") == AFTER._words(["fine","fine_1","fine_end"]), "invented paper")
	GameState.turn = 232
	GameState.event_log.append(_applied("arc_y5_october_counter",230,1))
	GameState.flags[AFTER.BOOK].walk = {"week":149,"pick":1}
	_expect(AFTER.scene(232).get("text") == AFTER._words(["place","place_end"]),"unseen bench")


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


func _saturday_and_bell() -> void:
	const A := AFTER
	const REPAIRS := ["_person_deal", "_father_deal", ""]
	const CALLERS := {"_hyunsu":"signal_h", "":"signal_d", "_jiyeon":"signal_j"}
	var language := LocaleManager.language
	for lang in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(lang)
		for family in [A.PROMISE, A.PROMISE + "_deal_only"]:
			var missed := "saturday_date" if family == A.PROMISE else "saturday_clinic"
			var memories := [[missed,"saturday_deal"], ["saturday_ward","saturday_deal"], ["saturday_ward",missed]]
			for kept in 3:
				for answer in 2:
					GameState.start_new_game()
					GameState.turn = 154
					GameState.event_log = [_applied(family,153,kept)]
					_expect(A.commit(154,"saturday",answer) == A.text("saturday_"+str(answer)), "Saturday reply")
					GameState.turn = 163
					var plan := A.FOUR.line("hour" if answer == 0 else "day")
					_expect(A.scene(163).get("text") == plan, "invented appointment")
					GameState.event_log.append(_applied(A.REPAIR + REPAIRS[kept],157,answer))
					GameState.flags[A.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[A.BOOK]))
					var expected := A.text(memories[kept][answer]) + "\n\n" + plan
					_expect(A.scene(163).get("text") == expected, "repair " + family + str(kept) + lang)
					GameState.event_log.append(_applied(A.REPAIR + REPAIRS[(kept+1)%3],157,answer))
					_expect(A.scene(163).get("text") == plan, "contradictory appointment")
		for suffix in CALLERS:
			var caller: String = CALLERS[suffix]
			for visit in 3:
				for answer in 2:
					GameState.start_new_game()
					GameState.flags.arc_intro_hyunsu_seen = true
					GameState.turn = 165
					GameState.event_log = [_applied(A.NIGHT + suffix,164,visit)]
					var key := ("signal_" if suffix == "_hyunsu" else caller) + str(visit)
					var day := A.scene(165)
					_expect(day.get("text") == A._words(["signal","signal_step",key,caller,"signal_end"]), "wrong night "+key+lang)
					var exit_page := A.text("signal").split("\n\n",false).size()
					_expect(day.get("places") == {0:"convenience_night_dry",exit_page:"convenience_night_steps"}
						and A.result_place(day,answer) == "convenience_night_steps", "store exit "+lang)
					for place in day.places.values():
						_expect(ImageRegistry.get_background(place) != ImageRegistry.FALLBACK_BG, "missing store "+place)
					var before := [GameState.money, GameState.health, GameState.mental]
					var tail := str(answer) + "r"
					_expect(A.commit(165,"signal",answer) == A._words(["signal_"+tail,caller+tail]), "wrong call "+caller)
					_expect(A.commit(165,"signal",answer).is_empty() and A.scene(165).is_empty(), "double call")
					_expect(before == [GameState.money, GameState.health, GameState.mental], "night replay charged")
					GameState.turn = 240
					GameState.flags[A.BOOK].tune = {"week":233,"pick":answer}
					GameState.flags[A.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[A.BOOK]))
					var opening := A.opening("daeunEnd0", "with_daeun")
					var line := "tuneTogether" if suffix == "" else "tuneOpen"
					_expect(opening.get("line") == A.text(line+str(answer)), "wrong doorbell "+caller)
					GameState.flags[A.BOOK].signal.week = 166
					_expect(A.opening("daeunEnd0","with_daeun").get("line") == A.text("tuneOpen"+str(answer)), "wrong week")
	GameState.start_new_game()
	for week in [154,165]:
		GameState.turn = week
		var source := A.PROMISE if week == 154 else A.NIGHT
		var other := "_deal_only" if week == 154 else "_hyunsu"
		for row in [[], [_applied(source,week-2,1)], [_applied(source,week+1,1)], [_applied(source,week-1,3)],
				[_applied(source,week-1,0), _applied(source+other,week-1,1)]]:
			GameState.event_log.assign(row)
			_expect(A.scene(week).is_empty(), "unearned memory "+str(week))
	LocaleManager.set_language(language)


func _promises() -> void:
	const LIFE := preload("res://systems/LifeDecisions.gd")
	var previous := LocaleManager.language
	GameState.start_new_game()
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		for family in ["arc_y4_three_promises", "arc_y4_three_promises_deal_only"]:
			for option in 3:
				GameState.turn = 154
				GameState.event_log = [_applied(family, 153, option)]
				var day := AFTER.scene(154)
				var start := AFTER.text("saturday").split("\n\n", false).size()
				var middle := "clinic" if family.ends_with("_only") else "date"
				var memory: String = ["ward", middle, "deal"][option]
				var location: String = ["park_bench_day",
					"hospital_night_intake_w164" if middle == "clinic" else "convenience_afternoon_exterior", "meeting"][option]
				var finish := start + AFTER.text(memory).split("\n\n", false).size()
				_expect(day.places.get(start) == location and day.places.get(finish) == day.bg, "Saturday cut " + lang)
				_expect(day.text.split("\n\n", false)[finish] == AFTER.text("saturday_end").split("\n\n")[0], "late cue " + lang)
				_expect(ImageRegistry.get_background(location) != ImageRegistry.FALLBACK_BG, "missing memory place")
		for event in ["arc_y4_family_partner_collision", "arc_y4_family_commitment_none", "arc_y4_family_table_missed"]:
			for option in 3:
				GameState.flags.erase(AFTER.BOOK)
				GameState.event_log = [_applied(event, 167, option)]
				GameState.turn = 168
				var meal := AFTER.scene(168)
				if not meal.is_empty():
					AFTER.commit(168, meal.id, 0)
				GameState.turn = 169
				var next := AFTER.scene(169)
				var soup: bool = option == 0 or (option == 1 and event == "arc_y4_family_partner_collision")
				_expect(next.get("text", "").contains(AFTER.text("reply_next")) == soup, "soup after " + event + str(option))
				_expect((AFTER.answer("reply") >= 0) == (event == "arc_y4_family_partner_collision" and option == 0), "unearned company")
				if not next.is_empty():
					AFTER.commit(169, next.id, -1)
					_expect(AFTER.scene(169).is_empty(), "repeat lunch")
				GameState.turn = 193
				GameState.event_log.append(_applied("arc_father_passing", 188, 0))
				_expect(AFTER.scene(193).is_empty() == next.is_empty(), "spoon without the lesson")
		for route in 3:
			GameState.flags[AFTER.BOOK] = {"lift": {"week": 175, "pick": 0}}
			GameState.event_log = [_applied("arc_y4_father_crisis_contact", 185, route),
				_applied("arc_father_passing", 188, 1), _applied(AFTER.MORNING_EVENT, 189, 1)]
			GameState.turn = 190
			var recall := LIFE.line(["visit", "call", "later"][route])
			_expect(not AFTER.scene(190).text.contains(recall), "intent alone granted a visit")
			var suffix: String = ["present", "called", "missed"][route]
			GameState.event_log.append(_applied("arc_y4_father_final_contact_" + suffix, 185, 0))
			_expect(AFTER.scene(190).text.contains(recall), "lost the contact " + suffix)
			GameState.event_log[1] = _applied("arc_y4_father_crisis_stabilized", 188, 0)
			_expect(not AFTER.scene(190).text.contains(recall), "duplicated later memory")
	LocaleManager.set_language(previous)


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
			var key: String = id + "_3_close"
			var expected := AFTER.text(follow + "_a")
			_expect(JOB.label(key, 0) == expected, "quit changed monthly choice " + follow)
			_expect(JOB.year_memory("arc_year5_scene", "").contains(expected), "quit changed annual choice " + follow)
			_expect(AFTER.text(follow + "_end0") in past.beats, "retired beat " + follow)
			_expect("gangnam_boulevard_final_notebook" not in past.images, "work recap at a crosswalk")
			_expect(past.people.contains(AFTER.text(follow + "_after0")), "retired reply " + follow)
			_expect(AFTER.text(follow + "_a") in past.titles, "retired heading " + follow)
			JOB.appoint(id, "", 2100000)
			GameState.flags.job_started_turn = 225
			_expect(JOB.label(key, 0) == expected, "rehire changed signed choice " + follow)
			_expect(JOB.YEARS._thread(id) == "" and JOB.YEARS.extra(id + "_end0") != AFTER.text(follow + "_end0"), "changed employer")


func _weekly_names() -> void:
	var previous := LocaleManager.language
	for code in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(code)
		var given := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
		var full := LocaleManager.localize_player_name(LocaleManager.DEFAULT_NAME_KO)
		for player in [LocaleManager.DEFAULT_NAME_KO, "봄{name}", "별{signature}"]:
			GameState.start_new_game()
			GameState.player_name = player
			var contact: String = full if player == LocaleManager.DEFAULT_NAME_KO else player
			var subject: String = given if player == LocaleManager.DEFAULT_NAME_KO else player
			GameState.turn = 50
			GameState.event_log.append(_applied(AFTER.REUNION.FIRST, 50, 0))
			var reply := AFTER.commit(50, "cup", 0)
			var start := reply.find(contact)
			_expect(start >= 0 and reply.find(subject, start + contact.length()) >= 0, "Army contact and narration " + code)
			_cold_load()
			GameState.turn = 103
			_expect(contact in AFTER.scene(103).get("text", ""), "saved caller " + code)
	LocaleManager.set_language("ko")
	GameState.start_new_game()
	GameState.player_name = "소라"
	_expect("소라가 가리킨" in AFTER.text("cup") and "소라는" in AFTER.text("rice_end"), "weekly particles")
	_expect("소라에게" in AFTER.text("birthday") and "소라한테" in AFTER.text("name"), "indirect address")
	LocaleManager.set_language(previous)
	GameState.start_new_game()


func _saved_story_names() -> void:
	var old := LocaleManager.language
	var stamp := {"ko":"김민주.", "en":"Kim Minju.", "ja":"キム・ミンジュ。", "zh-CN":"金敏俊", "zh-TW":"金敏俊"}
	for lang in stamp:
		LocaleManager.set_language(lang)
		GameState.start_new_game()
		var given := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
		var full := LocaleManager.localize_player_name(LocaleManager.DEFAULT_NAME_KO)
		var template := full + " / " + given + " / {name}"
		_expect(stamp[lang] in AFTER.text("window_end"), "default seal " + lang)
		const Y4 := preload("res://systems/YearFourChoices.gd")
		for applicant in [LocaleManager.DEFAULT_NAME_KO, given + "별", "별{name}", "별{money}"]:
			GameState.player_name = applicant
			var receipt := Y4.contract_result(Y4.DOCUMENT_GAP, "", Y4.terms(1))
			var rendered := GameState.format_event_text(receipt)
			var expected := LocaleManager.localize_player_name(applicant)
			_expect(rendered == receipt.replace("{name}", expected) and expected in rendered,
				"single full name on filing receipt " + lang)
		var saved := "봄{name}"
		GameState.player_name = saved
		GameState.turn = 105
		GameState.event_log.append(_applied(AFTER.PITCH, 104, 0))
		AFTER.commit(105, "envelope", 1)
		_cold_load()
		GameState.turn = 109
		var window := AFTER.scene(109)
		_expect(window.text.contains(saved) and given not in window.text and stamp[lang] not in window.text,
			"old save seal " + lang)
		_expect(window.places.values().has("bank_statement_kiosk"), "bank transition " + lang)
		_expect(LocaleManager.saved_story_line(template) == " / ".join([saved,saved,saved]), "literal saved name " + lang)
		_expect(LocaleManager.format_story_player_name(template, "가을") == "가을 / 가을 / 가을", "gallery name " + lang)
		_expect(LocaleManager.localize_player_name(LocaleManager.DEFAULT_NAME_KO) == full, "separate profile " + lang)
		_expect(saved in preload("res://systems/SeoulDate.gd").t("album"), "Seoul date " + lang)
		_expect(saved in preload("res://scenes/ui/CasinoSheet.gd").line("pin_room"), "pin " + lang)
	LocaleManager.set_language("ko")
	GameState.start_new_game()
	GameState.player_name = "소라"
	_expect("소라였다." in AFTER.text("other_2"), "counteroffer vowel")
	_expect("‘소라’라고" in AFTER.text("saturday_1"), "calendar quote")
	_expect(LocaleManager.saved_story_line("‘민준아’ 민준이랑 민준이다.") == "‘소라야’ 소라랑 소라다.", "quoted name")
	GameState.player_name = "한별"
	_expect("한별이었다." in AFTER.text("other_2") and "‘한별’이라고" in AFTER.text("saturday_1"), "final consonant")
	LocaleManager.set_language(old)
	GameState.start_new_game()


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


func _saturday() -> void:
	const FOUR := AFTER.FOUR
	GameState.start_new_game()
	GameState.turn = 163
	_expect(AFTER.scene(163).is_empty(), "legacy save invented a Saturday")
	for row in FOUR.COPY.data.values():
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			_expect(not str(row.get(lang,"")).strip_edges().is_empty(), "missing Saturday " + lang)
	for road in FOUR.WEEKS:
		for pick in 2:
			GameState.start_new_game()
			GameState.turn = 163
			var money: float = GameState.money
			GameState.flags[AFTER.BOOK] = {"saturday":{"week":154,"pick":1 if road == "solo" else 0}}
			match road:
				"trade", "bet":
					var history := {"prior":{"week":115,"kind":road,"net":-29000},
						"zero":{"week":123,"kind":road,"net":0}, "future":{"week":163,"kind":road,"net":200},
						"other":{"week":127,"kind":"trade" if road == "bet" else "bet","net":1000}}
					GameState.flags[FOUR.LIFE.MARKET] = history
					_expect(FOUR._pair(road).is_empty(), "mixed or future transaction")
					history.recent = {"week":151,"kind":road,"net":333}
				"job":
					GameState.current_job = DataRegistry.get_job("job_03")
					GameState.flags.job_started_turn = 55
				"daeun": GameState.flags.daeun_romance_started = true
				"jiyeon":
					GameState.event_log.append(_applied(FOUR.VISITS.CALL,146,0))
					GameState.flags.arc_jiyeon_year4_call_seen = true
			var slot := 1 if road == "solo" else 0
			_expect(AFTER.commit(163,FOUR.PLAN,slot) == FOUR.line(road+"_start"), "plan " + road)
			_expect(AFTER.commit(163,FOUR.PLAN,slot) == "", "duplicate plan")
			_returns(road,pick)
			if road == "job":
				# A pre-update Saturday keeps its generic instructions and result.
				GameState.flags[AFTER.BOOK][FOUR.PLAN].erase("case")
			GameState.turn = FOUR.WEEKS[road][0]
			if road == "job":
				GameState.flags.job_started_turn = 165
				_expect(AFTER.scene(GameState.turn).is_empty(), "re-hire")
				GameState.flags.job_started_turn = 55
			if road == "daeun":
				GameState.flags.daeun_divorced = true
				_expect(AFTER.scene(GameState.turn).is_empty(), "ex-partner")
				GameState.flags.erase("daeun_divorced")
			if road == "jiyeon":
				GameState.event_log.append(_applied(FOUR.VISITS.SEOUL,165,1))
				_expect(AFTER.scene(GameState.turn).is_empty(), "declined Seoul visit")
				GameState.event_log.pop_back()
			_calendar()
			var day := AFTER.scene(GameState.turn)
			_expect(day.get("road") == road, "activity " + road)
			if day.get("road") != road: continue
			_expect(AFTER.commit(GameState.turn,FOUR.ACT,pick) == FOUR.line(road+"_mark"+str(pick)), "act " + road)
			GameState.flags[AFTER.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
			if road == "trade": _sunday_trades(pick)
			GameState.turn = FOUR.WEEKS[road][1]
			if road == "jiyeon":
				GameState.event_log.append(_applied(FOUR.VISITS.RETURN,194,0))
				GameState.flags.jiyeon_romance_started = true
			_calendar()
			var revisit := AFTER.scene(GameState.turn)
			_expect(revisit.get("memory") == day.choices[pick], "lost choice " + road)
			_expect(AFTER.commit(GameState.turn,FOUR.RETURN,pick) == FOUR.line(road+"_"+str(pick)), "revisit " + road)
			_expect(FOUR.memory(GameState.flags[AFTER.BOOK]).is_empty(), "early ending")
			if road in ["jiyeon","daeun","mother"]: _sunday_couple(road,pick)
			GameState.turn = 240
			_expect(FOUR.memory(GameState.flags[AFTER.BOOK]).get("line") == FOUR.line(road+"_end"+str(pick)), "ending " + road)
			_expect(GameState.money == money, "Saturday changed balance")


func _check_cookie_names() -> void:
	const S := AFTER.SUNDAY
	const GIVEN := {"ko":"민준", "en":"Minjun", "ja":"ミンジュン", "zh-CN":"敏俊", "zh-TW":"敏俊"}
	var previous := LocaleManager.language
	for code in GIVEN:
		LocaleManager.set_language(code)
		GameState.start_new_game()
		_expect(LocaleManager.localize_player_name("김민준") in S.line("bag1BackEnd0"), "signature " + code)
		_expect(GIVEN[code] in S.line("rainEnd0"), "default name " + code)
		GameState.player_name = "봄{name}"
		_cold_load()
		for key in ["rainEnd0", "sinkEnd0", "bag1BackEnd0", "alarm0"]:
			var caption := S.line(key)
			_expect("봄{name}" in caption and GIVEN[code] not in caption, "saved name " + key + code)
	LocaleManager.set_language("ko")
	GameState.player_name = "준하"
	_expect("준하가 " in S.line("rainEnd0") and "준하는 " in S.line("alarm0"), "cookie particles")
	_expect("준하.’ 끝에 ‘하’" in S.line("bag1BackEnd0"), "wrong last letter")
	GameState.player_name = "Eve👩‍💻"
	_expect("끝에 ‘👩‍💻’" in S.line("bag1BackEnd0"), "split signature")
	LocaleManager.set_language(previous)
	GameState.start_new_game()


func _sunday_trades(act: int) -> void:
	const S := AFTER.SUNDAY
	const FOUR := AFTER.FOUR
	var original: Dictionary = GameState.flags[AFTER.BOOK].duplicate(true)
	var follow := 199 if act == 0 else 202
	for first in 2:
		GameState.turn = 180
		GameState.flags[AFTER.BOOK] = original.duplicate(true)
		var day := AFTER.scene(180)
		_expect(day.get("id") == S.INVITE and S.line("loss" if act == 0 else "gain") in day.get("text",""), "wrong transaction")
		_expect(AFTER.commit(180,S.INVITE,2) == "", "accepted out of range option")
		_expect(not AFTER.commit(180,S.INVITE,first).is_empty() and AFTER.scene(180).is_empty(),"repeat study")
		var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
		GameState.flags[AFTER.BOOK] = book
		GameState.turn = 401 - follow
		_expect(AFTER.scene(GameState.turn).is_empty(), "attended both meetings")
		GameState.turn = follow
		var reply := AFTER.scene(follow)
		_expect(reply.get("id") == S.REPLY and reply.get("bg") == ("library" if first == 0 else FOUR.HOME), "lost appointment")
		book[FOUR.PLAN].history[act].net += 1
		_expect(AFTER.scene(follow).is_empty(), "changed settlement")
		book[FOUR.PLAN].history[act].net -= 1
		_expect(not AFTER.commit(follow,S.REPLY,1-first).is_empty(), "missing trade reply")
		GameState.turn = 215
		AFTER.commit(215,FOUR.RETURN,act)
		GameState.turn = 218 if act == 0 else 223
		_expect(AFTER.scene(GameState.turn).get("route") == ("edition" if act == 0 else "rentDay"),"wrong investment exercise")
		_expect(not AFTER.commit(GameState.turn,S.PRACTICE,first).is_empty(),"missing study result")
		_finish_sunday(book,"late_call",2)
		_expect(S.line(("editionEnd" if act == 0 else "rentDayEnd")+str(first)) in S.cookie("late_call",book).get("text",""),"study not remembered")
		book[S.INVITE].pick = 1-first
		_expect(S.cookie("late_call",book).is_empty(),"rewritten invitation")
		_reset_sunday()
	GameState.flags[AFTER.BOOK] = original


func _finish_sunday(book: Dictionary, ending: String, cell: int) -> void:
	const S := AFTER.SUNDAY
	const FLOW := AFTER.FILM.FLOW
	GameState.turn = 240
	GameState.flags.full_story_ending_id = ending
	GameState.flags[FLOW.STATE_KEY] = {"profile":FLOW.PROFILE_FULL}
	_expect(S.cookie(ending,book).is_empty(),"postscript while still playing")
	GameState.is_game_over = true
	var saved: Dictionary = JSON.parse_string(JSON.stringify(book))
	var shot := S.cookie(ending,saved)
	_expect(shot.get("cell") == cell and not shot.get("text","").is_empty(), "postscript lost on reload "+ending)
	_expect(S.cookie("other",saved).is_empty(),"postscript leaked into gallery")
	GameState.turn = 239
	_expect(S.cookie(ending,saved).is_empty(),"early postscript")
	GameState.turn = 240
	saved.erase(S.REPLY)
	saved.erase(S.HOME)
	_expect(S.cookie(ending,saved).is_empty(),"invented postscript for old save")


func _reset_sunday() -> void:
	GameState.is_game_over = false
	GameState.flags.erase("full_story_ending_id")
	GameState.flags.erase(AFTER.FILM.FLOW.STATE_KEY)


func _sunday_couple(road: String, pick: int) -> void:
	const S := AFTER.SUNDAY
	var flags := GameState.flags
	var who := "jiyeon" if road == "jiyeon" else "daeun"
	flags[who+"_romance_started"] = true
	GameState.turn = 226
	var block := "daeun_divorced" if who == "daeun" else "jiyeon_left"
	flags[block] = true
	_expect(AFTER.scene(226).is_empty(),"invited former partner")
	flags.erase(block)
	var route := "rain" if who == "jiyeon" else ("sink" if road == "daeun" else "eggs")
	_expect(AFTER.scene(226).get("route") == route,"wrong partner "+road)
	_expect(AFTER.commit(226,S.HOME,pick) == S.line(route+"Did"+str(pick)), "wrong reply "+road)
	if who == "daeun":
		flags.daeun_married = true
		flags.arc_daeun_wedding_day_seen = true
		flags.arc_daeun_wedding_night_seen = true
		_finish_sunday(flags[AFTER.BOOK],"with_daeun",1)
		flags[block] = true
		_expect(S.cookie("with_daeun",flags[AFTER.BOOK]).is_empty(),"divorce ignored")
		flags.erase(block)
		flags.erase("arc_daeun_wedding_night_seen")
		_expect(S.cookie("with_daeun",flags[AFTER.BOOK]).is_empty(),"incomplete wedding")
		_reset_sunday()


func _sunday_trainee(first: int, last: int) -> void:
	const S := AFTER.SUNDAY
	const P := AFTER.FIFTH
	GameState.turn = 180
	_expect(not AFTER.commit(180,S.INVITE,first).is_empty(), "trainee invite")
	var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
	GameState.flags[AFTER.BOOK] = book
	GameState.career_contract_receipts = {}
	GameState.turn = 212
	_expect(AFTER.scene(212).is_empty(),"invented offer")
	if last == 0:
		GameState.turn = 207
		GameState.career_contract_receipts = {"207":{"event_id":GameState.CAREER_CONTRACT.STORY.data.offer,"choice_index":0}}
		AFTER.commit(207,P.CONTACT,first)
	GameState.turn = 212 if last == 0 else 216
	GameState.flags.job_started_turn = 181
	_expect(AFTER.scene(GameState.turn).is_empty(),"trainee transferred across jobs")
	GameState.flags.job_started_turn = 55
	if last == 0:
		GameState.event_log.append(_applied("arc_y5_first_table",212,1))
	var day := AFTER.scene(GameState.turn)
	_expect(day.get("bg") == ("office" if last == 0 else "subway"), "wrong trainee meeting")
	_expect(S.line(GameState.current_job.id) in day.get("text",""),"wrong trainee case")
	_expect(not AFTER.commit(GameState.turn,S.REPLY,last).is_empty(), "trainee answer")
	if last == 0: GameState.event_log.pop_back()
	GameState.career_contract_receipts = {}



func _calendar() -> void:
	var week := int(GameState.turn) - 1
	GameState.year = 2026 + floori(week / 48.0)
	GameState.month = floori((week % 48) / 4.0) + 1
	GameState.week_of_month = week % 4 + 1

func _check_threads() -> void:
	const THREAD := AFTER.THREAD
	var old := LocaleManager.language
	GameState.start_new_game()
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		for key in THREAD.COPY.data:
			_expect(not THREAD.line(key).strip_edges().is_empty(), "empty %s %s" % [lang,key])
		for key in AFTER.SUNDAY.WORDS.data:
			_expect(not AFTER.SUNDAY.line(key).strip_edges().is_empty(), "missing postscript "+key+" "+lang)
		_check_handover()
		for topic in ["bet","trade","buy","room","work"]:
			_check_letters(topic)
	LocaleManager.set_language(old)


func _check_handover() -> void:
	const FOUR := AFTER.FOUR
	const THREAD := AFTER.THREAD
	GameState.flags.erase(FOUR.LIFE.MARKET)
	GameState.flags.erase("free_trade_cash_legs")
	for n in range(1,16):
		var job := "job_%02d" % n
		GameState.current_job = DataRegistry.get_job(job)
		for mask in 4:
			var first := mask & 1
			var last := mask >> 1
			var action := job + ("a" if first == 0 else "b")
			var method := "guide" if first == 0 else "try"
			GameState.turn = 163
			GameState.flags.job_started_turn = 55
			GameState.flags[AFTER.BOOK] = {"saturday":{"week":154,"pick":0}}
			_expect(AFTER.commit(163, FOUR.PLAN, 0) == FOUR.line("job_start"), "work plan " + job)
			GameState.turn = 176
			GameState.flags.job_started_turn = 170
			_expect(AFTER.scene(176).is_empty(), "rehire kept a trainee")
			GameState.flags.job_started_turn = 55
			_expect(THREAD.line(job) in AFTER.scene(176).get("text",""), "wrong assignment " + job)
			_expect(AFTER.commit(176, FOUR.ACT, first) == THREAD.line(action+"_done"), action)
			GameState.flags[AFTER.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
			_sunday_trainee(first,last)
			GameState.turn = 215
			_expect(AFTER.scene(215).get("memory") == THREAD.line(action), "method lost " + action)
			_expect(AFTER.commit(215, FOUR.RETURN, last) == THREAD.line(method+"_did"+str(last)), method)
			GameState.turn = 240
			var book: Dictionary = GameState.flags[AFTER.BOOK]
			var ending := FOUR.memory(book)
			_expect(ending.get("title") == THREAD.line(action), "wrong job ending " + job)
			_expect(ending.get("line") == THREAD.line(job+"_end")+" "+THREAD.line(method+"_end"+str(last)), "work ending")
			book[FOUR.PLAN]["case"] = "unknown_job"
			_expect(FOUR.memory(book).is_empty(), "unknown assignment treated as legacy")
			book[FOUR.PLAN]["case"] = job
			book[FOUR.ACT].erase("case")
			_expect(FOUR.memory(book).is_empty(), "lost assignment still recalled")


func _check_letters(topic: String) -> void:
	const T := AFTER.THREAD
	var flags := GameState.flags
	var cash: float = GameState.money
	flags[T.LIFE.MARKET] = {"future":{"kind":"bet","week":117,"net":100}}
	flags["free_trade_cash_legs"] = {"65":{"purchase":-500},"124":{"sale":100}}
	if topic in ["bet","trade"]: flags[T.LIFE.MARKET].early = {"kind":topic,"week":81,"net":-36000}
	if topic == "buy": flags.free_trade_cash_legs["89"] = {"purchase":-650}
	flags.job_started_turn = 55
	for mask in 64:
		var meal := mask & 1
		var wish := mask % 3
		var public_copy := (mask & 2) == 0
		var night := (mask & 8) != 0
		var gone := (mask & 16) != 0
		var answer := mask >> 5
		var subject: String = [["bowl","cup"],["call","post"]][(mask >> 3) & 1][(mask >> 4) & 1]
		flags[AFTER.BOOK] = {}
		GameState.current_job = DataRegistry.get_job("job_03") if topic == "work" else {}
		GameState.event_log.clear()
		GameState.event_log.append(_applied(T.FILM.FIRST_PAGE, 1, wish))
		GameState.event_log.append(_applied("story_prologue_meal", 1, meal))
		var dates := [117,138,156 if public_copy else 161,182,206 if (mask & 4) == 0 else 210,222]
		for i in T.STEPS.size():
			GameState.turn = dates[i]
			if i == 2 and topic == "work": GameState.current_job = {}
			if i == 4:
				flags.father_passed = gone
				GameState.event_log.append(_applied("arc_father_passing" if gone else "arc_y4_father_crisis_stabilized",188,1))
			var day := AFTER.scene(GameState.turn)
			if day.get("id") != T.STEPS[i]:
				_expect(false, "missing %s %d %d" % [topic,mask,i])
				return
			_expect(day.source.topic == topic and day.choices.size() == 2, "wrong letter source " + topic)
			if topic == "buy": _expect(day.source.get("total") == 1150, "purchase treated as a loss")
			if i == 2:
				_expect(day.stem == ("print" if public_copy else "private"), "privacy")
				_expect((T.line("former") in day.text) == (topic == "work"), "former job")
			if i == 4:
				_expect((T.line("fatherGone") in day.text) == (night and gone), "bereavement")
				_expect((T.line("fatherHere") in day.text) == (night and not gone), "hospital")
			if i == 5:
				_expect(T.line("meal"+str(meal)) in day.text, "wrong first meal")
				_expect(day.choices == [T.line(subject+"0"),T.line("post1")], "wrong question")
			var pick := (mask >> i) & 1
			_expect(AFTER.commit(GameState.turn,day.id,pick) == T.line("post_did1" if i == 5 and pick == 1 else day.stem+"_did"+str(pick)), "letter result")
			_expect(AFTER.commit(GameState.turn,day.id,1-pick).is_empty(), "duplicate letter")
			if i == 2: flags[AFTER.BOOK] = JSON.parse_string(JSON.stringify(flags[AFTER.BOOK]))
		var book: Dictionary = flags[AFTER.BOOK]
		_expect(T.ending(book).is_empty(), "early notebook")
		GameState.turn = 240
		var end := T.ending(book)
		_expect(end.size() == 2 and T.line("wish"+str(wish)) in end[1].line and T.line(subject+"_end"+str(answer)) in end[1].line, "notebook")
		book[T.STEPS[1]].pick = 1 - book[T.STEPS[1]].pick
		_expect(T.ending(book).is_empty(), "changed privacy still recalled")
	_expect(GameState.money == cash, "letters changed wallet")

func _night_calls() -> void:
	const P := AFTER.FIFTH
	var old := LocaleManager.language
	GameState.start_new_game()
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		for row in P.WORDS.data.values():
			_expect(not str(row.get(lang,"")).strip_edges().is_empty(), "missing promise "+lang)
		for mask in 36:
			var offer := floori(mask / 4.0) % 3
			var meeting := floori(mask / 12.0)
			var method := mask & 1
			var reply := (mask >> 1) & 1
			var stem := "hand" if method == 0 else "count"
			GameState.turn = 207
			GameState.current_job = DataRegistry.get_job("job_03").duplicate(true)
			GameState.flags.job_started_turn = 25
			GameState.flags[AFTER.BOOK] = {}
			GameState.career_contract_receipts = {"207":{"event_id":GameState.CAREER_CONTRACT.STORY.data.offer,"choice_index":meeting}}
			var first := AFTER.scene(207)
			_expect(first.get("id") == P.CONTACT and P.line("meet"+str(meeting)) in first.get("text",""),"temporary role")
			_expect(not AFTER.commit(207,P.CONTACT,method).is_empty() and AFTER.scene(207).is_empty(),"duplicate contact")
			var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
			GameState.flags[AFTER.BOOK] = book
			GameState.turn = 235
			_expect(AFTER.scene(235).is_empty(),"premature handover")
			GameState.career_contract_receipts["235"] = {"event_id":GameState.CAREER_CONTRACT.STORY.data.execution,"choice_index":offer}
			GameState.flags.job_started_turn = 222
			_expect(AFTER.scene(235).is_empty(),"new employer inherited a call list")
			if offer == 2:
				GameState.current_job = {}
				_expect(AFTER.scene(235).is_empty(), "resignation inherited previous employer's contact list")
			GameState.flags.job_started_turn = 25
			var last := AFTER.scene(235)
			_expect(last.get("choices") == [P.line(stem+"0"),P.line(stem+"1")],"wrong evidence "+stem)
			_expect(P.line("door"+str(offer)) in last.get("text",""), "wrong job result")
			_expect(AFTER.commit(235,P.HANDOVER,reply) == P.line(stem+"Done"+str(reply)), "wrong handover")
			GameState.turn = 240
			var notes := P.notes(book)
			_expect(notes.size() == 1 and notes[0].text == P.line(stem+"End"+str(reply)),"lost handover")
			if not book.has(P.CONTACT): continue
			book[P.CONTACT].pick = 1-method
			_expect(P.notes(book).is_empty(), "history changed underneath the answer")
			book.erase(P.CONTACT)
			_expect(P.notes(book).is_empty(), "old save acquired a handover")
		_petition_call()
	LocaleManager.set_language(old)
	GameState.start_new_game()


func _petition_call() -> void:
	const P := AFTER.FIFTH
	var prose: String = DataRegistry.find_event(P.YEAR.PETITION).description
	for at in P.YEAR.PETITION_WEEKS:
		for choice in 3:
			for answer in 2:
				for flag in P.YEAR.PETITION_FLAGS: GameState.flags.erase(flag)
				GameState.event_log.clear()
				GameState.event_log.append(_applied(P.YEAR.PETITION, at, choice))
				var book := {"outside":{"week":134,"pick":1},"box":{"week":140,"pick":answer}}
				GameState.flags[AFTER.BOOK] = book
				GameState.turn = at
				var extra := "earlier\n\n"+prose+"\n\nlater"
				var changed := P.description(P.YEAR.PETITION,extra,book)
				_expect(changed.begins_with("earlier") and changed.ends_with("later") and P.line("name" if answer == 0 else "question") in changed,"petition with earlier memory")
				_expect(P.scene(at,book).is_empty(),"petition missing its actual decision")
				GameState.flags[P.YEAR.PETITION_FLAGS[choice]] = true
				var night: int = {229:229,230:231,231:231,232:236}[at]
				GameState.turn = night
				var day := AFTER.scene(night)
				_expect(day.get("id") == P.FAMILY and P.line("ink"+str(choice)) in day.get("text",""),"petition day")
				if at == 229:
					_expect(day.get("places",{}).get(0) == "cafe" and AFTER.text("petition") in day.get("text",""),"missing crossing")
				var suffix := "" if choice == 0 else str(choice)
				_expect(day.get("choices") == [P.line("say"+suffix),P.line("keep"+suffix)],"petition action")
				_expect(AFTER.commit(night,P.FAMILY,answer) == P.line(("sayDone" if answer == 0 else "keepDone")+suffix),"wrong phone reply")
				if at == 229:
					GameState.turn = 230
					_expect(AFTER.scene(230).is_empty(),"return to cafe after going home")
				GameState.turn = 240
				var saved: Dictionary = JSON.parse_string(JSON.stringify(book))
				var notes := P.notes(saved)
				_expect(notes.size() == 1 and notes[0].text == P.line("unheard" if answer == 1 else "heard"+str(choice)), "wrong speaker after reload")
				GameState.flags[P.YEAR.PETITION_FLAGS[(choice+1)%3]] = true
				_expect(P.notes(saved).is_empty(),"contradictory petitions")
	GameState.event_log.clear()
	for flag in P.YEAR.PETITION_FLAGS: GameState.flags.erase(flag)

func _jiyeon_week() -> void:
	const FOUR := preload("res://systems/YearFourChoices.gd")
	const FIVE := preload("res://systems/YearFiveChoices.gd")
	const DINNER := "arc_y4_family_partner_collision_jiyeon"
	var old := LocaleManager.language
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.set_language(lang)
		DataRegistry.reload()
		for dinner in 3:
			for reply in 2:
				GameState.start_new_game()
				GameState.turn = 168
				GameState.event_log.append(_applied(DINNER,167,dinner))
				var day := AFTER.scene(168)
				if dinner == 0:
					_expect(day.get("id") == "reply_jiyeon", "Busan call missing")
					_expect(AFTER.commit(168,"reply_jiyeon",reply) == AFTER.text("reply_jiyeon_"+str(reply)), "wrong caller")
					_cold_load()
					_expect(AFTER.scene(168).is_empty(), "repeated call")
				else:
					_expect(day.is_empty(), "no shared table")
				GameState.turn = 169
				var lunch: String = AFTER.scene(169).get("text","")
				_expect((AFTER.text("reply_next") in lunch) == (dinner != 2), "soup without dinner")
				for ix in 2:
					_expect((AFTER.text("reply_next_jiyeon"+str(ix)) in lunch) == (dinner == 0 and ix == reply), "wrong train memory")
		for id in [FOUR.SEOUL, FOUR.SEOUL_GAP]:
			var data: Dictionary = DataRegistry.find_event(id)
			var responses: Array = ["borrow0","borrow_offer","who_signed"] if id == FOUR.SEOUL_GAP else ["borrow_solo","borrow_wait","who_signed","borrow_offer"]
			_expect(data.choices.size() == responses.size(), "name paper count")
			for ix in responses.size():
				GameState.start_new_game()
				GameState.turn = 177
				GameState.money = 10000000
				var choice: Dictionary = data.choices[ix]
				var original: String = choice.result_text
				_expect(GameState.apply_choice(data,choice), "filed response rejected")
				_cold_load()
				var record := FIVE.receipt(id,177)
				_expect(record.get("choice_index") == ix and GameState.money == 10000000, "filing paid cash or lost decision")
				var filed: bool = responses[ix] == "borrow_offer"
				var expected := FOUR.terms(1) if filed else (FOUR.terms(0) if responses[ix] == "borrow_solo" else {})
				_expect(record.get("contract_terms",{}) == JSON.parse_string(JSON.stringify(expected)), "wrong terms "+id+" "+str(ix)+" "+str(record.get("contract_terms")))
				_expect(FOUR.result(id,ix,original) == original, "lost Seoul dialogue")
				GameState.turn = 178
				_expect(AFTER.text(responses[ix]) in AFTER.scene(178).get("text",""), "wrong paper next day")
				GameState.turn = 220
				_expect((FIVE.earlier_paper() == FIVE.line("old_counter")) == filed, "copy became filed proposal")
		GameState.start_new_game()
		GameState.turn = 181
		var bill: Dictionary = DataRegistry.find_event("arc_y4_bill_night_jiyeon")
		GameState.money = 487299
		_expect(not GameState._chapter4_bill_payment_available(bill,bill.choices[0]), "short by one won")
		GameState.money += 1
		_expect(GameState.apply_choice(bill,bill.choices[0]) and GameState.money == 0, "exact payment")
		_cold_load()
		GameState.money = 1000000
		_expect(not GameState._chapter4_bill_payment_available(bill,bill.choices[0]), "already paid")
	LocaleManager.set_language(old)
	DataRegistry.reload()


# Each pass starts with an actual Saturday selection. No later contact or
# notebook entry can be inferred just from a matching job or ending ID.
func _returns(road: String, act: int) -> void:
	const V := AFTER.VISIT
	const FOUR := AFTER.FOUR
	var snapshot := GameState.flags.duplicate(true)
	var log_copy := GameState.event_log.duplicate(true)
	var cash: float = GameState.money
	var path := road
	if road == "trade": path = "proof" if act == 0 else "rent"
	if road == "bet": path = "bus"
	var at: int = V.START[path]
	if road in ["trade","bet","job"]:
		GameState.turn = FOUR.WEEKS[road][0]
		_expect(AFTER.commit(GameState.turn,FOUR.ACT,act) != "","missing paid or job origin "+path)
	if road in ["trade","job"]:
		GameState.turn = 180
		_expect(AFTER.commit(180,AFTER.SUNDAY.INVITE,act) != "", "missing invitation "+path)
	var start: Dictionary = GameState.flags[AFTER.BOOK].duplicate(true)
	var ending := "late_call"
	for first in 2:
		for second in 2:
			GameState.turn = at
			GameState.flags[AFTER.BOOK] = JSON.parse_string(JSON.stringify(start))
			var day := AFTER.scene(at)
			_expect(day.get("route") == path and day.get("id") == V.OFFER,"wrong offer "+path)
			_expect(AFTER.commit(at,V.OFFER,2) == "", "invalid pick")
			_expect(AFTER.commit(at,V.OFFER,first) == V.line(path+str(first)+"Did"), "wrong first reply "+path)
			_expect(AFTER.commit(at,V.OFFER,first) == "", "repeated offer "+path)
			GameState.turn = 197
			var b: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
			GameState.flags[AFTER.BOOK] = b
			if not b.has(V.OFFER): continue
			if road in ["trade","bet"]:
				b[FOUR.PLAN].history[act].net += 1
				_expect(AFTER.scene(197).get("id") != V.REPLY,"wrong settlement "+path)
				b[FOUR.PLAN].history[act].net -= 1
			if road == "job":
				GameState.flags.job_started_turn = 191
				_expect(AFTER.scene(197).get("id") != V.REPLY,"staff from a previous job")
				GameState.flags.job_started_turn = 55
			if road == "jiyeon":
				GameState.event_log.append(_applied(FOUR.VISITS.RETURN,194,0))
				GameState.flags.jiyeon_romance_started = true
			if road in ["jiyeon","daeun"]:
				var end_flag := "jiyeon_left" if road == "jiyeon" else "daeun_divorced"
				GameState.flags[end_flag] = true
				_expect(AFTER.scene(197).get("id") != V.REPLY,"called former partner "+road)
				GameState.flags.erase(end_flag)
			var item := path+str(first if second == 0 else 2)
			_expect(AFTER.scene(197).get("choices",[]) == [V.line(path+str(first)+"Do"),V.line(path+"Other")], "no follow-up "+path)
			_expect(AFTER.commit(197,V.REPLY,second) == V.line(item+"Reply"),"wrong outcome "+path)
			GameState.turn = 198
			_expect(AFTER.scene(198).is_empty(), "invented the old room")
			b.door = {"week":172,"pick":0}
			b.winter = {"week":143,"pick":1}
			_expect((AFTER.scene(198).get("id") == "floor") == (path in ["daeun","rent"]), "wrong room callback "+path)
			GameState.turn = 232
			_expect(AFTER.scene(232).get("id") != V.FINAL, "assumed a first page")
			var goal := (first+second+act)%3
			GameState.event_log.append(_applied(AFTER.FILM.FIRST_PAGE,1,goal))
			var knee := (first+act)%3
			GameState.event_log.append(_applied("story_knee_choice",1,knee))
			for i in 3:
				_expect((V.line("knee"+str(i)) in AFTER.scene(232).get("text","")) == (goal == 2 and knee == i),"false prologue memory")
			_expect(AFTER.scene(232).get("text","").begins_with(V.line(item+"Later")),"missing memory "+item)
			_expect(AFTER.commit(232,V.FINAL,act) == V.line("page"+str(goal)+str(act)), "wrong last action")
			GameState.turn = 234
			_expect(AFTER.scene(234).is_empty(),"invented a lecture")
			GameState.event_log.append(_applied("arc_y5_october_counter",230,0))
			_expect(AFTER.scene(234).is_empty(),"invented a library visit")
			b.counter = {"week":233,"pick":act}
			var end := AFTER._words(["place_"+str(second),["place_front","place_door"][second],"place_last"])
			_expect(AFTER.commit(234,"place",second) == end, "lost late arrival")
			_expect(AFTER.scene(234).is_empty(),"duplicate late arrival")
			GameState.flags.full_story_ending_id = ending
			_expect(V.ending(ending,b).is_empty(), "premature ending")
			GameState.turn = 240
			var saved: Dictionary = JSON.parse_string(JSON.stringify(b))
			var final := V.ending(ending,saved)
			_expect(final.get("text","").begins_with(V.line(item+"End")) and final.get("title") == V.line("page"+str(goal)+str(act)+"Title"), "wrong ending "+path)
			_expect(V.ending("other",saved).is_empty(),"leaked ending "+path)
			if saved.has(V.REPLY):
				saved[V.REPLY].pick = 1-second
				_expect(V.ending(ending,saved).is_empty(),"unearned keepsake "+path)
			GameState.event_log.assign(log_copy)
			GameState.flags.erase("full_story_ending_id")
			if road == "jiyeon": GameState.flags.erase("jiyeon_romance_started")
	_expect(GameState.money == cash, "replayed cash "+path)
	GameState.flags = snapshot
	GameState.turn = 163
	_calendar()


func _coat() -> void:
	const V := AFTER.VISIT
	for row in V.WORDS.data.values():
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			_expect(not str(row.get(lang,"")).strip_edges().is_empty(), "missing reply "+lang)
	GameState.start_new_game()
	GameState.flags[AFTER.BOOK] = {"door":{"week":77,"pick":0},"pocket":{"week":170,"pick":0}}
	GameState.turn = 197
	_expect(AFTER.scene(197).get("id") == "floor", "lost the older laundry visit")
	GameState.turn = 232
	GameState.event_log.append(_applied("arc_y5_october_counter",230,1))
	_expect(AFTER.scene(232).get("id") == "place","lost the older library visit")
	GameState.turn = 237
	GameState.event_log.append(_applied("arc_y4_father_crisis_stabilized",188,0))
	GameState.flags.father_passed = true
	for pick in 2:
		GameState.flags[AFTER.BOOK].change_return = {"week":225,"pick":pick}
		var card := AFTER.scene(237)
		_expect(AFTER.text("closing_quiet") in card.text and not AFTER.text("closing_stable") in card.text, "impossible reply")
		_expect(card.text.ends_with(AFTER.text("closing_inside" if pick == 0 else "closing_outside")), "wrong side of door")


# Product transitions only. No fixture writes the choice it expects to read.
func _late_pick(week: int, branch: String, option: int) -> void:
	const L := AFTER.LATE
	GameState.turn = week
	var candidate := AFTER.scene(week)
	_expect(candidate.get("branch") == branch, "late %s wanted %s, got %s" % [week,branch,candidate.get("branch")])
	if candidate.is_empty(): return
	var before := [GameState.money,GameState.health,GameState.mental,GameState.get_total_asset_value()]
	var key := L._id(week)
	_expect(AFTER.commit(week,key,3).is_empty(), "out of bounds " + key)
	_expect(AFTER.commit(week,key,option)==L.line(branch+str(option)), "answer " + branch)
	_expect(AFTER.commit(week,key,option).is_empty(), "duplicate " + key)
	_expect(before == [GameState.money,GameState.health,GameState.mental,GameState.get_total_asset_value()], "double settlement " + key)


func _embroidery_names() -> void:
	var previous := LocaleManager.language
	var second := {"ko":"옆으로 길게", "en":"The second", "ja":"次の字", "zh-CN":"第二个字", "zh-TW":"第二個字"}
	for code in second:
		LocaleManager.set_language(code)
		var original := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
		for player in [LocaleManager.DEFAULT_NAME_KO, "소라", "한별", "봄", "박소라", "Jo", "별{name}{pair}"]:
			GameState.start_new_game()
			GameState.player_name = player
			var name_on_coat := LocaleManager.localize_story_player_name(player)
			var paired: bool = player in [LocaleManager.DEFAULT_NAME_KO, "소라", "한별"]
			var phone := AFTER.text("coat")
			_expect(name_on_coat in phone, "caller name " + code)
			GameState.turn = 97
			AFTER.commit(97, "coat", 1)
			_cold_load()
			GameState.turn = 99
			var box: String = AFTER.scene(99).get("text", "")
			_expect((second[code] in box) == paired, "embroidery length " + code)
			if player != LocaleManager.DEFAULT_NAME_KO:
				_expect(original not in phone + box, "stale suit name " + code)
			if code != "ko": continue
			_expect(("두 글자" in phone) == paired and "‘" + name_on_coat + "’" in box, "blue thread")
			if player == "소라":
				_expect("소라 맞제?" in phone and "소라가 가져간" in phone and "‘소’ 자는" in box and "‘라’ 자는" in box, "sewn vowels")
			if player == "한별":
				_expect("한별이 맞제?" in phone and "한별은" in phone and "‘한’ 자는" in box and "‘별’ 자는" in box, "sewn consonants")
	LocaleManager.set_language(previous)
	GameState.start_new_game()


func _changwon() -> void:
	var language := LocaleManager.language
	var homes := ["gosiwon", "oneroom", "villa", "apartment"]
	var bills := ["arc_y4_bill_night", "arc_y4_bill_night_unattached", "arc_y4_bill_night_jiyeon"]
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for visit in 4:
			for reply in 2:
				GameState.start_new_game()
				var before := [GameState.money, GameState.health, GameState.mental]
				GameState.turn = 97
				GameState.event_log.append(_applied("arc_father_04_visit", 96, visit))
				var call := AFTER._words(["coat", "coat_visit"+str(visit), "coat_end"])
				_expect(AFTER.scene(97).get("text") == call, "hospital visit "+code)
				_expect(AFTER.commit(97,"coat",reply) == AFTER.text("coat_"+str(reply)), "cleaner "+code)
				GameState.turn = 99
				GameState.housing = homes[visit]
				var box := AFTER._words(["parcel_"+homes[visit],"parcel","parcel_"+str(reply),"parcel_end"])
				_expect(AFTER.scene(99).get("text") == box, "wrong doorstep "+code)
				AFTER.commit(99,"parcel",0)
				_expect(AFTER.scene(99).is_empty(), "second parcel "+code)
				var day := (visit + reply) % 3
				GameState.event_log.append(_applied("arc_35_birthday",101,day))
				GameState.turn = 102
				_expect(AFTER.scene(102).get("text") == AFTER._words(["birthday","birthday_day"+str(day),
					"birthday_end"]), "birthday plan "+code)
				AFTER.commit(102,"birthday",reply)
				GameState.flags[AFTER.BOOK].cup = {"week":50,"pick":reply}
				GameState.turn = 103
				_expect(AFTER.scene(103).get("text") == AFTER._words(["cup_return"+str(reply),"name"]), "caller "+code)
				_expect(AFTER.commit(103,"name",reply) == AFTER.text("name_"+str(reply)), "army story "+code)
				GameState.turn = 181
				GameState.event_log.append(_applied(bills[visit%3],181,day))
				_expect(AFTER.scene(181).is_empty(), "never met at the station "+code)
				var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
				for ride in 2:
					GameState.flags[AFTER.BOOK] = book.duplicate(true)
					GameState.flags[AFTER.BOOK].lift = {"week":175,"pick":ride}
					var seam := AFTER._words(["pocket_night"+str(day), "pocket", "pocket_sew" if reply == 0 else "pocket_name",
						"pocket_lift" if ride == 0 else "pocket_supper", "pocket_end"])
					_expect(AFTER.scene(181).get("text") == seam, "station and bill "+code)
				_expect(AFTER.commit(181,"pocket",reply) == AFTER.text("pocket_"+str(reply)), "repair "+code)
				GameState.turn = 237
				GameState.event_log.append(_applied("arc_father_passing" if visit%2 else "arc_y4_father_crisis_stabilized",188,0))
				GameState.flags[AFTER.BOOK].change_return = {"week":225,"pick":reply}
				var last: String = AFTER.scene(237).get("text","")
				_expect(AFTER.text("closing_lining" if reply == 0 else "closing_button") in last, "repair lost "+code)
				_expect(AFTER.text("closing_pass" if visit%2 else "closing_stable") in last, "wrong father "+code)
				_expect(before == [GameState.money, GameState.health, GameState.mental], "double payment "+code)
	LocaleManager.set_language(language)
	GameState.start_new_game()
	GameState.turn = 97
	GameState.event_log.append(_applied("arc_father_04_visit",98,0))
	_expect(AFTER.scene(97).get("text") == AFTER._words(["coat","coat_address","coat_end"]), "future visit")
	GameState.flags[AFTER.BOOK] = {"coat":{"week":98,"pick":0},"cup":{"week":50,"pick":0.5}}
	GameState.turn = 99
	_expect(AFTER.scene(99).is_empty(), "wrong suit week")
	GameState.turn = 103
	_expect(AFTER.scene(103).is_empty(), "fractional phone memory")
	GameState.turn = 181
	GameState.flags[AFTER.BOOK].coat.week = 97
	GameState.flags[AFTER.BOOK].lift = {"week":176,"pick":0}
	_expect(AFTER.scene(181).is_empty(), "wrong station week")
	GameState.flags[AFTER.BOOK].lift.week = 175
	_expect(AFTER.scene(181).get("text","").begins_with(AFTER.text("pocket")), "invented payment")


func _third_year() -> void:
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for stake in 3:
			for route in 2:
				GameState.start_new_game()
				GameState.turn = 105
				var money: float = GameState.money
				GameState.event_log.append(_applied("arc_35_birthday",101,stake))
				GameState.event_log.append(_applied(AFTER.PITCH,104+route,stake))
				GameState.flags[AFTER.BOOK] = {"name":{"week":103,"pick":route},"birthday":{"week":102,"pick":route}}
				var first := AFTER.scene(105)
				var note := AFTER._words(["envelope_today" if route else "envelope",
					["envelope_full","envelope_paid","envelope_wait"][stake],
					"envelope_plate" if route else "envelope_loan","envelope_end"])
				_expect(first.get("text") == note, "napkin "+code)
				AFTER.commit(105,"envelope",route)
				GameState.turn = 109
				var warning := (stake+route)%3
				GameState.event_log.append(_applied(AFTER.WARNING,108+route,warning))
				var bank := AFTER.scene(109)
				var parts := ["window",["window_full","window_paid","window_wait"][stake]]
				if stake != 2:
					parts.append(["window_refund","window_defend","window_link"][warning])
					parts.append("window_notes" if route else "window_phone")
				parts.append("window_end")
				var from_page := AFTER._words(parts).split("\n\n",false).size()
				parts.append("window_machine")
				_expect(bank.get("text") == AFTER._words(parts) and bank.bg == "bank_service_counter_rainy_day"
					and bank.places == {from_page:"bank_statement_kiosk"}
					and AFTER.result_place(bank,route) == "bank_statement_kiosk", "bank "+code)
				var result := AFTER.commit(109,"window",route)
				_expect(result.ends_with(AFTER.text("window_expenses" if stake == 2 else "window_copy")), "statement "+code)
				var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
				GameState.turn = 121
				GameState.event_log.append(_applied("arc_jaehyuk_aftermath",117,route))
				_expect(AFTER.text("manual_yes" if route else "manual_no") in AFTER.scene(121).get("text",""), "army "+code)
				book["manual"] = {"week":121,"pick":route}
				book["other" if stake == 2 else "lost"] = {"week":126,"pick":route}
				GameState.flags[AFTER.BOOK] = book
				GameState.turn = 128
				_expect(AFTER.text("bill_water" if route else "bill_phone") in AFTER.scene(128).get("text",""), "bill "+code)
				GameState.turn = 130
				_expect(AFTER.text("pen_self" if route else "pen_guide") in AFTER.scene(130).get("text",""), "kiosk recall "+code)
				GameState.turn = 143
				_expect(AFTER.scene(143).get("text") == AFTER._words(["winter","winter_crop" if route else "winter_crown",
					"winter_letters",["winter_plan","winter_rest","winter_dad"][stake],"winter_end"]), "graduation "+code)
				AFTER.commit(143,"winter",route)
				GameState.turn = 172
				GameState.event_log.append(_applied("arc_y4_first_room",171,1-route))
				_expect(AFTER.text("door_tape" if route else "door_key") in AFTER.scene(172).get("text",""), "door "+code)
				AFTER.commit(172,"door",(stake+route)%2)
				GameState.turn = 197
				_expect(AFTER.text("floor_tape" if route else "floor_key") in AFTER.scene(197).get("text",""), "quilt "+code)
				var space := "floor_case" if (stake+route)%2 == 0 else "floor_coats"
				_expect(AFTER.text(space) in AFTER.scene(197).get("text",""), "unpacked or cleared door "+code)
				_expect(GameState.money == money, "memory changed money")
		GameState.start_new_game()
		GameState.turn = 105
		GameState.event_log.append(_applied(AFTER.PITCH,106,1))
		_expect(AFTER.scene(105).is_empty(), "future pitch")
		GameState.turn = 109
		GameState.event_log.append(_applied(AFTER.WARNING,110,0))
		GameState.flags[AFTER.BOOK] = {"envelope":{"week":108,"pick":0},"birthday":{"week":102,"pick":4}}
		_expect(AFTER.scene(109).get("text") == AFTER._words(["window","window_paid","window_end","window_machine"]),
			"invented warning or restaurant call")
		GameState.turn = 143
		GameState.event_log.append(_applied("arc_35_birthday",102,1))
		_expect(AFTER.scene(143).get("text") == AFTER._words(["winter","winter_letters","winter_rest","winter_end"]),
			"invented birthday photo")
		GameState.turn = 172
		GameState.event_log.append(_applied("arc_y4_first_room",171,0))
		_expect(AFTER.scene(172).get("text") == AFTER._words(["door","door_visit","door_end"]), "invented graduation answer")
	LocaleManager.set_language(language)


func _first_meal() -> void:
	const POST := "arc_y5_first_table"
	const CALL := "arc_y5_first_call"
	const MAP := "arc_y5_first_map"
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for post in 2:
			for seat in 2:
				for plan in 2:
					GameState.start_new_game()
					var offered := 210 + seat + plan
					var week := maxi(211, offered)
					GameState.turn = 211
					GameState.event_log.append(_applied(POST, offered, post))
					if offered == 212:
						_expect(AFTER.scene(211).is_empty(), "read a future post")
					GameState.turn = week
					var chat := AFTER.scene(week)
					var first := "table_map" if post else "table_phone"
					_expect(chat.get("text") == AFTER._words([first,"table","table_end"]), "post "+code)
					var start := AFTER.text(first).split("\n\n", false).size()
					var places := {0:"family_soup_restaurant_w167", start:AFTER.HOME} if post else {}
					_expect(chat.get("places", {}) == places, "chair check "+code)
					_expect(AFTER.result_place(chat, seat) == ("family_soup_restaurant_w167" if seat else AFTER.HOME), "table location")
					_expect(AFTER.commit(week,"table",seat) == AFTER.text("table_"+str(seat)), "seat")
					GameState.turn = 212
					_expect(AFTER.scene(212).is_empty(), "repeated the message")
					GameState.turn = 214
					var opening := "firstnight_hot" if seat else "firstnight_cold"
					var worry := "firstnight_map" if post else "firstnight_phone"
					var dinner := AFTER.scene(214)
					_expect(dinner.get("text") == AFTER._words([opening,"firstnight",worry,"firstnight_ask"]), "dinner "+code)
					var restaurant := "gukbap_restaurant_night" if seat else "restaurant"
					var exit_at := AFTER.text(opening).split("\n\n", false).size()
					_expect(dinner.get("places") == {0:restaurant, exit_at:"convenience_night_steps"}, "dinner exit "+code)
					_expect(AFTER.result_place(dinner, plan) == "convenience_night_steps", "planning at store")
					for place in [restaurant, "convenience_night_steps", "family_soup_restaurant_w167"]:
						_expect(ImageRegistry.get_background(place) != ImageRegistry.FALLBACK_BG, "missing restaurant "+place)
					_expect(AFTER.commit(214,"firstnight",plan) == AFTER.text("firstnight_"+str(plan)), "plan")
					var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
					GameState.flags[AFTER.BOOK] = book
					GameState.turn = 221
					_expect(AFTER.scene(221).is_empty(), "unseen arrival sent a photo")
					GameState.turn = 217
					var memory := "firstnight_house" if plan else "firstnight_road"
					var update := "firstnight_map_arrival" if post else "firstnight_call_arrival"
					_expect(AFTER.scene(217).get("text") == AFTER._words(["firstnight_later",memory,update,"firstnight_reply"]), "arrival")
					AFTER.commit(217,"ice",0)
					GameState.turn = 221
					var landmark := "visitor_hot" if seat else "visitor_cold"
					var photo := AFTER._words(["visitor_sibling","visitor",landmark,"visitor_end"])
					_expect(AFTER.scene(221).get("text") == photo, "missing reply assumed a call or an ad")
					var funds: float = GameState.money
					GameState.event_log.append(_applied(MAP if post else CALL, 218 + seat + plan, plan))
					var source := ("visitor_map" if post else "visitor_phone") + str(plan)
					var day := AFTER.scene(221)
					_expect(day.get("text") == AFTER._words([source,"visitor",landmark,"visitor_end"]), "sender "+code)
					_expect(AFTER.result_place(day,seat) == ("subway_station_coin_lockers" if seat else "street_day"), "photo location")
					_expect(AFTER.commit(221,"visitor",seat) == AFTER.text("visitor_"+str(seat)), "photo reply")
					_expect(AFTER.answer("visitor") == seat and GameState.money == funds and AFTER.scene(221).is_empty(), "duplicate")
	LocaleManager.set_language(language)
	GameState.start_new_game()
	GameState.flags[AFTER.BOOK] = {"firstnight":{"week":214,"pick":1}}
	GameState.turn = 217
	_expect(AFTER.scene(217).get("text") == AFTER._words(["firstnight_later","firstnight_house","firstnight_reply"]),
		"arrival invented a missing post")
	GameState.start_new_game()
	GameState.turn = 221
	GameState.event_log.append(_applied(CALL,219,1))
	_expect(AFTER.scene(221).get("text") == AFTER._words(["visitor_phone1","visitor","visitor_end"]), "legacy call")
	GameState.event_log.append(_applied(POST,210,1))
	_expect(AFTER.scene(221).is_empty(), "phone reply to map")
	GameState.event_log.append(_applied(MAP,220,1))
	_expect(AFTER.scene(221).is_empty(), "conflicting replies")
	for week in [217,222]:
		GameState.start_new_game()
		GameState.turn = 221
		GameState.event_log.append(_applied(MAP,week,0))
		_expect(AFTER.scene(221).is_empty(), "reply outside July")


func _autumn_answers() -> void:
	const FOLLOW := {"sound":"tune", "commute":"cross", "photo":"photo", "counter":"counter"}
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for kind in FOLLOW:
			var key: String = FOLLOW[kind]
			var location := "library" if key == "counter" else AFTER.HOME
			for picked in 2:
				for reply in 2:
					GameState.start_new_game()
					GameState.turn = 233
					GameState.event_log.append(_applied("arc_y5_october_"+kind,230+picked+reply,picked))
					var day := AFTER.scene(233)
					_expect(day.get("text") == AFTER._words([key,key+str(picked),key+"_end"]), "autumn source "+key+code)
					_expect(day.get("bg") == location and AFTER.result_place(day,reply) == location, "autumn place "+key)
					var before := [GameState.money,GameState.health,GameState.mental]
					_expect(AFTER.commit(233,key,reply) == AFTER.text(key+"_"+str(reply)), "autumn answer "+key)
					_expect(AFTER.answer(key) == reply and AFTER.scene(233).is_empty(), "autumn repeat "+key)
					_expect(before == [GameState.money,GameState.health,GameState.mental], "autumn payment repeated")
	LocaleManager.set_language(language)


func _autumn_replies() -> void:
	const YEAR := AFTER.FIFTH.YEAR
	const FLOW := YEAR.FILM.FLOW
	const REVIEW := preload("res://systems/LifeReview.gd")
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		var seen := {}
		for kind in AFTER.AUTUMN_REPLIES:
			var key := "autumn_" + str(kind)
			for picked in 2:
				for reply in 2:
					GameState.start_new_game()
					_expect(FLOW.initialize_fresh_run(), "autumn full run")
					GameState.turn = 233
					var reads := {}
					var invitation := 226 + picked + reply
					var october := 230 + picked + reply
					var partner := ["daeun", "jiyeon"][reply] as String
					var plan := int(kind == "changed")
					reads[str(invitation)] = [_applied(YEAR.SEPTEMBER[partner], invitation, plan)]
					reads[str(october)] = [_applied(YEAR.OCTOBER[kind], october, picked)]
					GameState.flags[FLOW.STATE_KEY].read_receipts = JSON.parse_string(JSON.stringify(reads))
					var day := AFTER.scene(233)
					var place: String = {"office":"library","delivery":"cafe","shift":"library"}.get(kind, AFTER.HOME)
					_expect(day.get("bg") == place and AFTER.result_place(day, reply) == place, "autumn location " + key)
					_expect(day.get("text") == AFTER._words([key + str(picked), key]), "autumn question " + key)
					_expect(day.get("choices") == [AFTER.text(key + "_a"), AFTER.text(key + "_b")], "autumn buttons " + key)
					var before := [GameState.money, GameState.health, GameState.mental]
					_expect(AFTER.commit(233, key, 2) == "", "invalid autumn reply")
					_expect(AFTER.commit(233, key, reply) == AFTER.text(key + "_" + str(reply)), "autumn reply " + key)
					_expect(AFTER.commit(233, key, 1 - reply) == "" and AFTER.scene(233).is_empty(), "repeated reply")
					_expect(before == [GameState.money, GameState.health, GameState.mental], "repaid autumn fee")
					GameState.turn = 240
					var book: Dictionary = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
					GameState.flags[AFTER.BOOK] = book
					var memory := YEAR.autumn_memory()
					if memory.is_empty():
						_expect(false, "missing October choice " + key)
						continue
					var after := AFTER.text(key + "_after" + str(reply))
					var work := GameState.CAREER_AFTERWORD.read()
					REVIEW.edition({"id":"ordinary_life","title":"test"}, work)
					_expect(memory.line in work.beats and work.aftermath.count(after) == 1 and memory.after not in work.aftermath, "autumn afterword " + key + code)
					if picked == 0:
						_expect(not seen.has(after), "duplicate autumn afterword " + key)
						seen[after] = true
					for stale in [{"week":233,"pick":reply}, {"week":234,"pick":reply,"source_pick":picked},
							{"week":233,"pick":reply,"source_pick":1-picked}, {"week":233,"pick":0.5,"source_pick":picked}]:
						book[key] = stale
						_expect(AFTER.autumn_after(memory) == memory.after, "stale autumn afterword " + key)
					GameState.flags.erase(AFTER.BOOK)
					_expect(AFTER.autumn_after(memory) == memory.after, "legacy autumn afterword " + key)
					GameState.turn = 233
					var row: Dictionary = reads[str(october)][0]
					GameState.flags[FLOW.STATE_KEY].read_receipts = reads
					row.turn = 234
					_expect(AFTER.scene(233).is_empty(), "future autumn answer")
					row.turn = october
					reads[str(invitation)][0].choice_index = 1 - plan
					_expect(AFTER.scene(233).is_empty(), "different autumn plan")
					reads.erase(str(invitation))
					_expect(AFTER.scene(233).is_empty(), "no invitation")
	LocaleManager.set_language(language)


func _call_and_viewing() -> void:
	const CALLS := ["hyunsu_year5_call", "hyunsu_year5_call_father_passed"]
	const CROSSING := AFTER.LATE.CROSSING
	const MONEY := ["change_no", "change_yes", "change_cash"]
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for variant in 2:
			for reply in 2:
				for invitation in 2:
					GameState.start_new_game()
					GameState.turn = 205
					GameState.event_log.append(_applied(CALLS[variant], 200 + variant, reply))
					_expect(AFTER.scene(205).is_empty(), "invented market meal")
					GameState.flags[AFTER.BOOK] = {"terminal":{"week":84,"pick":invitation}, "rice":{"week":86,"pick":0}}
					var intro := ("home_loss" if variant else "home") + str(reply)
					var remembered := "home_table" if invitation else "home_photo"
					var call := AFTER.scene(205)
					_expect(call.get("text") == AFTER._words([intro,"home",remembered,"home_end"]), "call context "+code)
					_expect(AFTER.commit(205,"home",invitation) == AFTER.text("home_"+str(invitation)), "call result")
					GameState.flags[AFTER.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
					GameState.turn = 208
					var meal := AFTER.scene(208)
					if invitation == 1:
						_expect(meal.get("text") == AFTER.text("eat_mom") and meal.bg == AFTER.HOME, "remote dinner "+code)
					else:
						var echo := "eat_soon" if reply else "eat_thanks"
						_expect(meal.get("text") == AFTER._words(["eat_me","eat_end",echo]) and meal.bg == "gukbap_restaurant_night", "soup "+code)
					AFTER.commit(208,"eat",0)
					_expect(AFTER.scene(208).is_empty(), "dinner twice")
		for crossing in 3:
			for funds in 3:
				GameState.start_new_game()
				GameState.turn = 224
				GameState.event_log.append(_applied(CROSSING,222,crossing))
				GameState.housing = "oneroom"
				GameState.money = GameState.GANGNAM_TARGET
				if funds != 2: GameState.money -= GameState.housing_deposit("oneroom")
				if funds == 0: GameState.money -= 1
				var before: float = GameState.money
				var offer := AFTER.scene(224)
				var final_line := "change_noise" if crossing == 2 else "change_end"
				_expect(offer.get("text") == AFTER._words(["change","change_office","change_past"+str(crossing),MONEY[funds],final_line]), "asset boundary "+code)
				_expect(offer.bg == "realestate_office_night" and offer.places.get(0) == "gangnam_night" and offer.places.get(2) == offer.bg, "agent location")
				var option := (funds + crossing) % 2
				_expect(AFTER.result_place(offer,option) == ("realestate_office_night" if option else "gangnam_apartment"), "visit location")
				_expect(AFTER.commit(224,"change",option) == AFTER.text("change_"+str(option)), "visit result")
				GameState.turn = 225
				var page := AFTER.scene(225)
				_expect(page.get("text") == AFTER._words(["change_return"+str(option),"change_return"]), "visit recall")
				_expect(AFTER.commit(225,"change_return",option) == AFTER.text("change_return_"+str(option)), "window")
				_expect(GameState.money == before, "listed home changed balance")
	LocaleManager.set_language(language)
	GameState.start_new_game()
	GameState.turn = 205
	GameState.flags[AFTER.BOOK] = {"rice":{"week":86,"pick":0}}
	GameState.event_log.append(_applied(CALLS[0],200,0))
	_expect(AFTER.scene(205).get("text") == AFTER._words(["home0","home","home_end"]), "old meal without terminal")
	GameState.event_log.append(_applied(CALLS[1],201,0))
	_expect(AFTER.scene(205).is_empty(), "two calls")
	GameState.turn = 208
	GameState.flags[AFTER.BOOK] = {"home":{"week":205,"pick":0}}
	_expect(AFTER.scene(208).get("text") == AFTER._words(["eat_me","eat_end"]), "old invitation without reply")
	GameState.turn = 224
	GameState.event_log.append(_applied(CROSSING,225,0))
	_expect(AFTER.scene(224).is_empty(), "future crossing")
	GameState.turn = 225
	GameState.flags[AFTER.BOOK] = {"change":{"week":224,"pick":-1}}
	_expect(AFTER.scene(225).is_empty(), "corrupt apartment record")


func _station() -> void:
	const DIAL := "arc_father_call_on_ktx_number"
	const HEARD := "arc_y4_father_call_answered_on_ktx"
	const MISSED := "arc_y4_father_call_missed_on_ktx"
	const PARTS := [["lift_heard","lift_heard1","lift_heard2"],
		["lift_missed","lift_missed1","lift_missed2","lift_missed3"]]
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for dial in 2:
			for reply in PARTS[dial].size():
				GameState.start_new_game()
				GameState.turn = 175
				var path := HEARD if dial == 0 else MISSED
				GameState.event_log.append(_applied(DIAL,174,dial))
				_expect(AFTER.scene(175).is_empty(),"station before reply")
				GameState.event_log.append(_applied(path,174,reply))
				var day := AFTER.scene(175)
				var words := AFTER.text("lift")+"\n\n"+AFTER.text(PARTS[dial][reply])+"\n\n"+AFTER.text("lift_end")
				_expect(day.get("text") == words and day.bg == "seoul_station_parents_concourse"
					and day.places == {2:"seoul_subway_transfer_passage"}, "station replay "+path+str(reply))
				var option: int = reply % 2
				_expect(AFTER.commit(175,"lift",option) == AFTER.text("lift_"+str(option)), "station result")
				GameState.flags[AFTER.BOOK] = JSON.parse_string(JSON.stringify(GameState.flags[AFTER.BOOK]))
				_expect(AFTER.scene(175).is_empty(), "station twice")
				GameState.turn = 190
				GameState.event_log.append(_applied("arc_y4_father_crisis_stabilized",188,0))
				GameState.event_log.append(_applied("story_four_year",189,0))
				var stairs: String = AFTER.scene(190).get("text","")
				_expect(AFTER.text("stairs_elevator" if option == 0 else "stairs_noodle") in stairs, "lost station answer")
				_expect(AFTER.text("stairs_noodle" if option == 0 else "stairs_elevator") not in stairs, "other station answer")
	LocaleManager.set_language(language)
	GameState.start_new_game()
	GameState.turn = 175
	GameState.event_log.append(_applied(HEARD,174,0))
	_expect(AFTER.scene(175).get("id") == "lift" and AFTER.LATE.train_reply().is_empty(), "old log station only")
	GameState.event_log.append(_applied(DIAL,174,1))
	_expect(AFTER.scene(175).is_empty(),"station wrong call")
	GameState.event_log.append(_applied(MISSED,174,1))
	_expect(AFTER.scene(175).is_empty(),"two train replies")


func _last_evening() -> void:
	const L := AFTER.LATE
	const FLAGS := ["final_burn","rested_finally","reflected_on_state"]
	const KEYS := ["lastSleep","lastRest","lastNote"]
	const SIGNED := ["final_signature_owned","final_signature_collateral","final_signature_people"]
	const EVENT := "arc_37_burn_or_light"
	const TAIL := "\n\n[color=#9aa4b2]memory[/color]"
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for index in 3:
			GameState.start_new_game()
			GameState.turn = 240
			GameState.flags[FLAGS[index]] = true
			var event: Dictionary = DataRegistry.find_event(L.LAST)
			var original: String = event.description_if_known[SIGNED[index]]
			GameState.flags[SIGNED[index]] = true
			_expect(L.opening(L.LAST,original,{}) == original,"last evening invented from flags")
			GameState.event_log.append(_applied(EVENT,204+index*5,index))
			for id in L.FINAL_LETTERS:
				var base: String = original if id == L.LAST else DataRegistry.find_event(id).description
				var actual := L.opening(id,base+TAIL,{})
				_expect(actual.count(L.line(KEYS[index])) == 1 and actual.replace("\n"+L.line(KEYS[index]),"") == base+TAIL, "last evening "+id+code)
			GameState.flags.erase(SIGNED[index])
			var career: String = event.description_if_known.drama_accepted
			_expect(L.opening(L.LAST,career,{}) == career,"inactive countdown "+code)
			GameState.flags.drama_accepted = true
			var week := L.opening(L.LAST,career+TAIL,{})
			_expect(week.count(L.line(KEYS[index])) == 1 and week.replace("\n"+L.line(KEYS[index]),"") == career+TAIL, "career countdown "+code)
			GameState.flags.erase("drama_accepted")
			GameState.flags[SIGNED[index]] = true
			var fallback: String = event.description_if_known[FLAGS[index]]
			_expect(L.opening(L.LAST,fallback,{}) == fallback,"double sleep memory")
			GameState.flags[FLAGS[(index+1)%3]] = true
			_expect(L.opening(L.LAST,original,{}) == original, "conflicting sleep memories")
			GameState.flags.erase(FLAGS[(index+1)%3])
			GameState.turn = 239
			_expect(L.opening(L.LAST,original,{}) == original, "early sleep memory")
	LocaleManager.set_language(language)


func _sleep_again() -> void:
	const PHONE := preload("res://scenes/ui/DecisionPhone.gd")
	const ID := "health_sleep_debt"
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		GameState.start_new_game()
		GameState.turn = 172
		var body: String = DataRegistry.find_event(ID).description
		GameState.event_log = [_applied(ID,172,0), _applied(ID,173,1)]
		_expect(PHONE.scene_opening(ID,body)==body,"future morning "+code)
		GameState.event_log = [_applied(ID,126,0)]
		_expect(PHONE.scene_opening(ID,body)==PHONE.line("sleep_again"),"slept "+code)
		GameState.event_log.append(_applied(ID,171,1))
		_expect(PHONE.scene_opening(ID,body)==PHONE.line("coffee_again"),"coffee "+code)
		_expect(PHONE.scene_opening("health_checkup_reminder",body).begins_with(PHONE.line("strained")),"checkup "+code)
		GameState.event_log = [_applied(ID,171,3)]
		_expect(PHONE.scene_opening(ID,body)==body,"invalid morning "+code)
	LocaleManager.set_language(language)


func _last_plan() -> void:
	const L := AFTER.LATE
	const PLAN := "arc_endgame_sixmonths"
	const TAIL := "\n\n[color=gray]memory[/color]"
	const WORDS := ["riskAgain","budgetAgain","windowAgain"]
	const FLAGS := ["final_gamble_taken","realistic_finish","drama_accepted"]
	var language := LocaleManager.language
	for code in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(code)
		for ix in 3:
			GameState.start_new_game()
			GameState.turn = 240
			var week: int = [216,217,237][ix]
			var signed_text: String = DataRegistry.find_event(L.LAST).description_if_known.final_signature_people
			var own: String = DataRegistry.find_event(L.LAST).description_if_known[FLAGS[ix]]
			var line := L.line(WORDS[ix])
			_expect(not line.is_empty(),"missing plan "+code)
			GameState.flags.final_signature_people = true
			GameState.flags[FLAGS[ix]] = true
			GameState.flags.arc_endgame_sixmonths_seen = true
			_expect(L.opening(L.LAST,signed_text,{}) == signed_text,"plan from flag alone")
			GameState.event_log.append(_applied("arc_37_burn_or_light",204,0))
			GameState.event_log.append(_applied(PLAN,week,ix))
			_expect(L.opening(L.LAST,own+TAIL,{}) == own+TAIL,"plan repeated in its own text")
			var variants: Dictionary = DataRegistry.find_event(L.LAST).description_if_known
			var rest_of_plan := own.substr(own.find("\n\n")+2)
			_expect(L._last_evening(L.LAST,own,variants,true)==rest_of_plan,"birthday repeated "+code)
			GameState.flags.final_burn = true
			_expect(L._last_evening(L.LAST,own,variants,true)==L.line("lastSleep")+"\n\n"+rest_of_plan,"lost rest "+code)
			for id in L.FINAL_LETTERS:
				var base: String = signed_text if id == L.LAST else DataRegistry.find_event(id).description
				var shown := L.opening(id,base+TAIL,{})
				_expect(shown.count(line)==1 and shown.count(L.line("lastSleep"))==1 and
					shown.replace("\n\n"+line,"").replace("\n"+L.line("lastSleep"),"")==base+TAIL, "letter "+code+id)
			if ix==0:
				for flag in variants:
					if flag in FLAGS: continue
					var source: String = variants[flag]
					GameState.flags[flag] = true
					var full := L._last_evening(L.LAST,source,variants)
					var dated := L._last_evening(L.LAST,source,variants,true)
					if str(flag).begins_with("final_signature"):
						_expect(dated==full, "removed signature "+code+flag)
					else:
						var after_date := full.substr(full.find("\n")).strip_edges()
						_expect(dated==after_date and dated.count(line)==1,"calendar "+code+flag)
					if flag not in ["final_burn","final_signature_people"]: GameState.flags.erase(flag)
			GameState.flags.erase("final_burn")
			GameState.flags[FLAGS[(ix+1)%3]] = true
			_expect(L.opening(L.LAST,signed_text,{})==signed_text,"contradictory plans")
			GameState.flags.erase(FLAGS[(ix+1)%3])
			GameState.turn = 239
			_expect(L.opening(L.LAST,signed_text,{})==signed_text,"early plan")
			GameState.turn = 240
			GameState.event_log.pop_back()
			for bad in [[215,ix],[238,ix],[week,(ix+1)%3],[week,3]]:
				GameState.event_log.append(_applied(PLAN,bad[0],bad[1]))
				_expect(L.opening(L.LAST,signed_text,{})==signed_text,"unearned plan")
				GameState.event_log.pop_back()
	LocaleManager.set_language(language)


func _train_and_bench() -> void:
	const L := AFTER.LATE
	const LIFE := preload("res://systems/LifePaths.gd")
	const BURN := "arc_37_burn_or_light"
	const PLANS := ["reaffirmed_motive", "deferred_question", "opened_other_door"]
	const RECALLS := ["nightKeep", "nightLater", "nightHome"]
	var language := LocaleManager.language
	for lang in LocaleManager.SUPPORTED_LANGUAGES:
		LocaleManager.set_language(lang)
		for called in [true, false]:
			for answer in (3 if called else 4):
				GameState.start_new_game()
				GameState.turn = 177
				GameState.event_log.append(_applied("arc_father_call_on_ktx_number", 174, 0 if called else 1))
				_expect(L.scene(177, {}).is_empty(), "invented train reply")
				var follow := "arc_y4_father_call_answered_on_ktx" if called else "arc_y4_father_call_missed_on_ktx"
				GameState.event_log.append(_applied(follow, 174, answer))
				var recall := ("heard" if called else "missed") + str(answer)
				var seen := L.scene(177, {})
				_expect(str(seen.get("text", "")).begins_with(L.line(recall) + "\n\n"), "train " + recall)
				GameState.flags.father_passed = true
				_expect(L.scene(177, {}).is_empty(), "train after loss")
		for i in 3:
			GameState.start_new_game()
			GameState.turn = 204
			GameState.flags[PLANS[i]] = true
			GameState.flags.improved_diet = true
			_expect(LIFE.thought(BURN).is_empty(), "invented night from flags")
			GameState.event_log.append(_applied(L.NIGHT, 180, i))
			_expect(LIFE.thought(BURN) == LIFE.line(RECALLS[i]), "lost night at dinner")
			GameState.flags[LIFE.BOOK] = {"lunch":{"pick":0}}
			_expect(LIFE.thought(BURN).begins_with(LIFE.line("lightMeal") + "\n"), "lost lunch")
			GameState.flags.erase(LIFE.BOOK)
			GameState.flags[PLANS[(i + 1) % 3]] = true
			_expect(LIFE.thought(BURN).is_empty(), "contradictory night")
			GameState.flags.erase(PLANS[(i + 1) % 3])
			GameState.flags.erase("improved_diet")
			_expect(LIFE.thought(BURN).is_empty(), "night repeated after main paragraph")
	LocaleManager.set_language(language)
	GameState.start_new_game()
	GameState.turn = 140
	var bench: Dictionary = DataRegistry.find_event("callback_daeun_knows_struggle_echo")
	GameState.flags.daeun_knows_struggle = true
	GameState.flags.daeun_romance_started = true
	_expect(EventManager._event_passes_hard_state_contracts(bench), "blocked local bench")
	GameState.flags.arc_daeun_hometown_1_seen = true
	_expect(not EventManager._event_passes_hard_state_contracts(bench), "bench during hometown visit")
	GameState.flags.arc_daeun_hometown_2_seen = true
	_expect(EventManager._event_passes_hard_state_contracts(bench), "no bench after return")
	GameState.flags.daeun_ended = true
	_expect(not EventManager._event_passes_hard_state_contracts(bench), "bench after breakup")


func _late() -> void:
	const L := AFTER.LATE
	for key in L.WORDS.data:
		for lang in ["ko","en","ja","zh-CN","zh-TW"]:
			_expect(not str(L.WORDS.data[key].get(lang,"")).strip_edges().is_empty(), "missing %s %s" % [lang,key])
		if key.ends_with("_ask"):
			for tail in ["_a","_b","0","1"]:
				_expect(L.WORDS.data.has(key.trim_suffix("_ask")+tail), "missing response " + key + tail)
	GameState.start_new_game()
	for w in L.AT:
		GameState.turn=w
		_expect(L.scene(w,{}).is_empty(), "invented history %s" % w)
	const YEAR := preload("res://systems/YearFiveChoices.gd")
	var crossing: Dictionary = DataRegistry.find_event(L.CROSSING)
	var opening: String = crossing.description
	var signal_paragraph := opening.substr(opening.rfind("\n\n"))
	for i in 3:
		_expect(YEAR.result(L.NIGHT,i,"old")==L.line("nightAnswer"+str(i)),"night answer")
		var reply: String = crossing.choices[i].result_text
		_expect(YEAR.result(L.CROSSING,i,reply)==reply,"crossing answer")
	_expect(YEAR.result(L.CROSSING,-1,"old")=="old","unknown answer")
	var suffix := "\n\n[color=#9aa4b2]memory[/color]"
	_expect(L.opening(L.NIGHT,"original",{})=="original","old save invented a Saturday")
	_expect("27" in signal_paragraph and L.opening(L.CROSSING,opening+suffix,{})==opening+suffix,"lost memory")
	_expect(L.opening(L.CROSSING,"old"+suffix,{})=="old"+suffix,"replaced an unknown opening")
	for prose in crossing.get("description_if_known",{}).values():
		_expect(L.opening(L.CROSSING,prose+suffix,{})==prose+signal_paragraph+suffix,"lost crossing variant")
	for b in L.BRANCHES[171]:
		for a in 2:
			_expect(L.WORDS.data.has(b+"Night"+str(a)),"lost night " + b)
	GameState.flags[AFTER.BOOK] = {
		L.FOUR.PLAN:{"week":163,"road":"solo","pick":1},
		"late_hour":{"week":171,"road":"solo","branch":"solo","pick":1},
		"late_return":{"week":195,"branch":"alone","pick":0}}
	GameState.flags.full_story_ending_id = "late_call"
	GameState.turn = 240
	_cold_load()
	var sat: Dictionary = GameState.flags[AFTER.BOOK]
	_expect(L.saturday("late_call",sat).get("text") == L.line("aloneEnd0"),"Saturday without room")
	_expect(L.saturday("other",sat).is_empty() and L.ending("late_call",sat).is_empty(),"invented visit")
	sat.late_return.branch="listen"
	_expect(L.saturday("late_call",sat).is_empty(),"wrong return for solo path")
	for choice in 2:
		for first in 2:
			GameState.start_new_game()
			GameState.event_log.append(_applied("arc_y4_first_room",172,first))
			GameState.event_log.append(_applied("arc_y4_first_window" if first==0 else "arc_y4_first_list",183,choice))
			_late_pick(200,"lamp" if first==0 else "rent",choice)
			_cold_load()
			_late_pick(239,"bell" if choice==0 else "steps",first)
			GameState.turn=240
			GameState.flags.full_story_ending_id="late_call"
			var book: Dictionary = GameState.flags.get(AFTER.BOOK,{})
			_expect(not L.ending("late_call",book).is_empty() and L.ending("other",book).is_empty(),"keepsake owner")
			if book.has("late_room"):
				book.late_room.pick=1-choice
				_expect(L.ending("late_call",book).is_empty(),"lost first room answer")
			GameState.start_new_game()
			GameState.event_log.append(_applied("arc_father_call_on_ktx_number",174,choice))
			GameState.event_log.append(_applied("arc_y4_father_call_answered_on_ktx" if choice==0 else "arc_y4_father_call_missed_on_ktx",174,first))
			_late_pick(177,"answered" if choice==0 else "silent",first)
			GameState.event_log.append(_applied("arc_y4_bill_night_unattached",181,choice))
			GameState.event_log.append(_applied("arc_y4_father_crisis_stabilized" if first==0 else "arc_father_passing",188,0))
			if first==1: GameState.flags.father_passed=true
			_late_pick(191,"ward" if first==0 else "loss",choice)
			_late_pick(213,"voice" if first==0 else "quiet",choice)
			GameState.turn=222
			var prefix := "crossVoice" if first==0 else "crossQuiet"
			var expected := opening.left(opening.rfind("\n\n"))+"\n\n"+L.line(prefix+str(choice))+signal_paragraph+suffix
			_expect(L.opening(L.CROSSING,opening+suffix,GameState.flags[AFTER.BOOK])==expected,"wrong father memory")
			var bad: Dictionary=GameState.flags[AFTER.BOOK].duplicate(true)
			bad.late_voice.branch="office"
			_expect(L.opening(L.CROSSING,opening+suffix,bad)==opening+suffix,"corrupt branch")
	for index in 2:
		GameState.start_new_game()
		GameState.event_log.append(_applied("arc_jaehyuk_04a_ghost",116,1))
		_late_pick(150,"address",index)
		_late_pick(160,"private" if index==0 else "public",index)
		var filed := _applied(L.PAPER.CONTRACT,177,index)
		filed.contract_terms=L.PAPER.terms(index)
		GameState.event_log.append(filed)
		GameState.flags.sangchul_cut_ties=true
		GameState.flags.blocked_jaehyuk_guarantee=true
		_late_pick(209,"closed",index)
		GameState.turn=220
		if index == 1:
			filed.contract_terms.loss_cap=1
			_expect(AFTER.scene(220).is_empty(),"invalid filed cap")
			filed.contract_terms.loss_cap=L.PAPER.LOSS_CAP
		_late_pick(220,"blocked",index)
		_late_pick(228,"myName",index)
		_late_pick(238,"own" if index==0 else "pending",index)
		GameState.turn=240
		var tail := "ownLast" if index==0 else "pendingLast"
		for recipient in L.FINAL_LETTERS:
			var note := YEAR.description(recipient,"birthday")
			_expect(note.begins_with(L.line(tail+str(index))) and note.ends_with("birthday"),"wrong last ledger "+recipient)
	GameState.start_new_game()
	GameState.flags.arc_jiyeon_year4_call_seen=true
	GameState.event_log.append(_applied(L.V.CALL,146,0))
	GameState.event_log.append(_applied("arc_y4_three_promises_deal_only",153,1))
	_late_pick(155,"south",0)
	GameState.event_log.append(_applied("arc_y4_body_witness_hyunsu",164,1))
	GameState.turn=166
	GameState.flags.jiyeon_left=true
	_expect(AFTER.scene(166).is_empty(),"ex in Busan")
	GameState.flags.erase("jiyeon_left")
	_late_pick(166,"ring",0)
