extends Node
## 5년차 영화 편성(목표에서 먼 판): 실제로 남은 사람만 M53 국밥집·M55 병실에 앉는지 확인한다.

const SPEECH := preload("res://systems/JiyeonSpeech.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const MONTH := preload("res://systems/MonthVisits.gd")
const SEOUL_DATE := preload("res://systems/SeoulDate.gd")
const MainGameScript = preload("res://scenes/MainGame.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const Y5 := preload("res://systems/YearFiveFilm.gd")
const FATHER_CALL := "arc_pre_ending_father_call"
const CALL_KEYS := ["y5_far_father_told", "y5_far_father_unspoken", "y5_far_father_shown"]
const TRAY_KEYS := ["y5_far_hyunsu_told", "y5_far_hyunsu_front"]

var _failures: Array[String] = []


func _ready() -> void:
	_check_hyunsu()
	_check_father()
	_check_petition()
	_check_near_goal_excluded()
	_check_main_game_route()
	_check_father_call_route()
	_check_readers()
	_check_ending_coda()
	_check_localized()
	_check_sinchon_walk()
	_check_autumn()
	_check_first_nights()
	_check_speech()
	_check_article_call()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("YEAR_FIVE_FILM_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("YEAR_FIVE_FILM_CHECK_OK hyunsu=4 father=4 petition=5 near_goal=1 route=2 readers=5 coda=5 localized=15 walk_endings=20 autumn=13 memories=20x5 speech=gate,cafe,remote,Seoul,replay")
	get_tree().quit(0)


func _fresh() -> void:
	LocaleManager.language = "ko"
	DataRegistry.reload()
	GameState.start_new_game()
	if not FLOW.initialize_fresh_run():
		_fail("full story run could not start")


func _receipt(week: int, event_id: String, choice_index: int = 0) -> void:
	var state: Dictionary = GameState.flags[FLOW.STATE_KEY]
	var reads: Dictionary = state.get("read_receipts", {})
	var rows: Array = reads.get(str(week), [])
	rows.append({"event_id": event_id, "choice_index": choice_index})
	reads[str(week)] = rows
	state["read_receipts"] = reads
	GameState.flags[FLOW.STATE_KEY] = state


func _expect(week: int, expected: String, label: String, father_passed := false) -> void:
	var actual := Y5.scheduled(week, father_passed)
	if actual != expected:
		_fail("%s: W%d expected %s, got %s" % [label, week, expected, actual])


func _check_hyunsu() -> void:
	_fresh()
	GameState.flags["hyunsu_year5_call_seen"] = true
	_expect(209, "", "no reunion and no pass: never sat at the gukbap table")
	GameState.flags["hyunsu_reconnected"] = true
	_expect(208, "", "before M53")
	_expect(209, "", "no booking")
	GameState.flags["later_outings"] = {"soup": {"stage": 2}}
	_expect(209, Y5.GUKBAP, "reunited Hyunsu after the W200 call")
	_receipt(209, Y5.GUKBAP, 0)
	_expect(210, "", "gukbap scene once")
	_fresh()
	GameState.flags["hyunsu_passed"] = true
	_expect(211, "", "passed Hyunsu without the W200 call")
	GameState.flags["hyunsu_year5_call_seen"] = true
	_expect(211, "", "no booking")
	GameState.flags["later_outings"] = {"soup": {"stage": 2}}
	_expect(211, Y5.GUKBAP, "passed Hyunsu after the W200 call")


func _check_father() -> void:
	_fresh()
	_expect(217, "", "father never hospitalized")
	GameState.flags["father_crisis_stabilized"] = true
	_expect(217, "", "no booking")
	GameState.flags["later_outings"] = {"ward": {"stage": 2}}
	_expect(217, Y5.TRAY, "father still in the Changwon ward")
	_expect(217, "", "father passed", true)
	_receipt(217, Y5.TRAY, 1)
	_expect(218, "", "ward scene once")


func _check_petition() -> void:
	_fresh()
	GameState.flags["arc_sangchul_year3_seen"] = true
	GameState.flags["cleared_father_debt_from_sangchul"] = true
	_expect(229, "", "no M34 cost scene read")
	_receipt(133, Y5.Y3.COST_REPAID)
	_expect(228, "", "before M58")
	_expect(229, Y5.PETITION, "repaid branch after the M34 cost scene")
	GameState.flags["arc_jiyeon_verdict_seen"] = true
	_expect(229, "", "Jiyeon's verdict already owns this stretch")
	GameState.flags.erase("arc_jiyeon_verdict_seen")
	GameState.flags["sangchul_reported"] = true
	_expect(229, "", "reported branch never sits with Sangchul again")
	GameState.flags.erase("sangchul_reported")
	_receipt(229, Y5.PETITION, 1)
	_expect(230, "", "petition scene once")


func _check_near_goal_excluded() -> void:
	_fresh()
	GameState.flags["hyunsu_year5_call_seen"] = true
	GameState.flags["hyunsu_reconnected"] = true
	GameState.money = Y5.FAR_FROM_GOAL_WON + 1.0
	_expect(209, "", "near-goal runs keep the existing W211 general finale")


func _check_main_game_route() -> void:
	_fresh()
	GameState.flags["hyunsu_year5_call_seen"] = true
	GameState.flags["hyunsu_reconnected"] = true
	GameState.flags["later_outings"] = {"soup": {"stage": 2}}
	var game: Object = MainGameScript.new()
	GameState.turn = 209
	var routed: String = game._next_arc_id(209, false)
	if routed != Y5.GUKBAP:
		_fail("MainGame did not route W209 to the gukbap scene (got %s)" % routed)
	game.free()


func _check_father_call_route() -> void:
	# 화해 플래그가 없어도 M55 병실 선택을 한 판은 W235 통화가 그 선택을 읽는다.
	for flag in Y5.TRAY_FLAGS:
		if not Y5.tray_choice_made({flag: true}):
			_fail("%s does not count as an M55 ward choice" % flag)
	if Y5.tray_choice_made({}):
		_fail("an empty run counts as an M55 ward choice")
	var source := FileAccess.get_file_as_string("res://scenes/MainGame.gd")
	var gate := source.find("YEAR_FIVE_FILM.tray_choice_made(f)")
	var call := source.find("return \"%s\"" % FATHER_CALL)
	if gate < 0 or call < gate or call - gate > 400:
		_fail("W235 father call is not gated by the M55 ward choice")
	if source.find("_fmt(_ending_description_with_year_five(_ending_data))") < 0:
		_fail("the ending page does not read the M55 ward choice")


func _check_readers() -> void:
	# 결정 선택의 플래그는 다음 장면이 실제로 읽는다: M53 → M55 첫 장, M55 → W235 아버지 통화.
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		var tray: Dictionary = DataRegistry.find_event(Y5.TRAY).get("description_if_known", {})
		var call: Dictionary = DataRegistry.find_event(FATHER_CALL).get("description_if_known", {})
		for key in TRAY_KEYS:
			if str(tray.get(key, "")).is_empty():
				_fail("%s: M55 does not read %s" % [lang, key])
		for key in CALL_KEYS:
			if str(call.get(key, "")).is_empty():
				_fail("%s: W235 call does not read %s" % [lang, key])
	LocaleManager.language = "ko"
	DataRegistry.reload()


func _check_ending_coda() -> void:
	# 결말은 M55 선택을 마지막 문단 바로 앞 한 줄로 읽는다. 병실을 거치지 않은 판은 그대로다.
	var prose := "first\n\nmiddle\n\nlast line"
	if Y5.with_ending_coda(prose, {}) != prose:
		_fail("ending changed without an M55 ward choice")
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		for flag in Y5.TRAY_FLAGS:
			var coda := Y5.ending_coda({flag: true})
			var shown := Y5.with_ending_coda(prose, {flag: true})
			if coda.is_empty() or shown != "first\n\nmiddle\n\n" + coda + "\n\nlast line":
				_fail("%s: ending coda for %s is not placed before the last paragraph" % [lang, flag])
	var both := Y5.with_ending_coda(prose, {"y5_far_father_told": true, "y5_far_refused_petition": true})
	if both.count("\n\n") != 4:
		_fail("ward and petition codas do not both precede the last paragraph")
	LocaleManager.language = "ko"


func _check_localized() -> void:
	LocaleManager.language = "ko"
	DataRegistry.reload()
	var korean := {}
	for id in Y5.ALL:
		var event: Dictionary = DataRegistry.find_event(id)
		korean[id] = str(event.get("title", ""))
		if korean[id].is_empty() or event.get("choices", []).size() != 3:
			_fail("%s missing in Korean" % id)
	for lang in ["en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		for id in Y5.ALL:
			var event: Dictionary = DataRegistry.find_event(id)
			var title := str(event.get("title", ""))
			if title.is_empty() or title == korean[id]:
				_fail("%s not localized in %s" % [id, lang])
			if str(event.get("description_if_known", {}).get(_first_key(id), "")).is_empty():
				_fail("%s variant missing in %s" % [id, lang])
	LocaleManager.language = "ko"
	DataRegistry.reload()


func _check_sinchon_walk() -> void:
	_fresh()
	for language in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = language
		GameState.flags.erase("sinchon_walk")
		if Y5.walk_beat(53).get("options", []).size() != 2 or not Y5.walk_beat(55).is_empty() or not Y5.walk_beat(58).is_empty():
			_fail("late save invented an earlier trip in " + language)
		var endings: Array[String] = []
		for route in 2:
			GameState.flags["sinchon_walk"] = {"route": route}
			var next := Y5.walk_beat(55)
			if not Y5.walk_beat(53).is_empty() or next.get("options", []).size() != 2:
				_fail("return visit did not use the first choice")
			for memory in 2:
				GameState.flags["sinchon_walk"]["memory"] = memory
				var ending := Y5.walk_beat(58)
				var body := str(ending.get("text", ""))
				if body.is_empty() or body in endings:
					_fail("missing distinct walk ending in " + language)
				endings.append(body)
				GameState.flags["sinchon_walk"]["finished"] = true
				if not Y5.walk_beat(58).is_empty():
					_fail("completed trip reopened")
				GameState.flags["sinchon_walk"].erase("finished")
	LocaleManager.language = "ko"


func _check_first_nights() -> void:
	for year in 2:
		var first := [170, 210][year] as int
		var next := [182, 218][year] as int
		var offer := ["arc_y4_first_room", "arc_y5_first_table"][year] as String
		var ids: Array = [["arc_y4_first_window", "arc_y4_first_list"], ["arc_y5_first_call", "arc_y5_first_map"]][year]
		for start in 2:
			for answer in 2:
				_fresh()
				GameState.turn = first
				_receipt(first, "callback_birthday_rest_echo")
				if Y5.first_night(first) != "" or Y5.first_night(first + 1) != offer or Y5.first_night(next) != "":
					_fail("occupied week, missing start or unsolicited reply")
				_receipt(first + 1, offer, start)
				GameState.turn = next
				_receipt(next, "callback_birthday_rest_echo")
				if Y5.first_night(first + 2) != "" or Y5.first_night(next) != "" or Y5.first_night(next + 1) != ids[start]:
					_fail("duplicate invitation or wrong reply")
				_receipt(next + 1, ids[start], answer)
				GameState.turn = next + 2
				var state: Dictionary = GameState.flags[FLOW.STATE_KEY]
				GameState.flags[FLOW.STATE_KEY] = JSON.parse_string(JSON.stringify(state))
				if Y5.first_night(next + 2) != "" or Y5.first_night(next + 3) != "":
					_fail("duplicate reward after restore")
				for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
					LocaleManager.language = lang
					var pages := Y5.first_night_pages()
					var key := str(ids[start]).trim_prefix("arc_y%d_" % (year + 4)) + str(answer)
					if pages.size() != 1 or pages[0].is_empty() or pages[0] != Y5.WORDS.data[key][lang]:
						_fail("wrong first night page " + key + lang)
				state.read_receipts[str(first + 1)][0].choice_index = 1 - start
				GameState.flags[FLOW.STATE_KEY] = state
				if not Y5.first_night_pages().is_empty():
					_fail("inconsistent pair remembered")
	_fresh()
	print("FIRST_NIGHTS_OK offers=2 replies=4 outcomes=8 languages=5")


func _check_autumn() -> void:
	_fresh()
	GameState.turn = 226
	if not Y5.autumn(225).is_empty() or not Y5.autumn(230).is_empty() or not Y5.autumn(233).is_empty():
		_fail("autumn outside its weeks or without an invitation")
	_receipt(226, "callback_birthday_rest_echo")
	if Y5.autumn(226) != "" or Y5.autumn(227) != Y5.SEPTEMBER[""]:
		_fail("occupied week did not yield to the next quiet one")
	_receipt(227, Y5.SEPTEMBER[""], 0)
	if not Y5.autumn(228).is_empty():
		_fail("second invitation")
	var careers := ["counter","delivery","office","client","client","office","office","office",
		"office","client","team","office","office","client","client"]
	for i in careers.size():
		GameState.current_job = {"id": "job_%02d" % (i + 1)}
		if Y5.autumn(230) != Y5.OCTOBER[careers[i]]:
			_fail("wrong work question for job %d" % (i + 1))
	GameState.current_job = {}
	if Y5.autumn(230) != Y5.OCTOBER.shift:
		_fail("assumed employment")
	GameState.flags["startup_founded"] = true
	if Y5.autumn(230) != Y5.OCTOBER.team:
		_fail("lost founder")
	GameState.flags["startup_exit"] = true
	if Y5.autumn(230) != Y5.OCTOBER.shift:
		_fail("sold company")
	GameState.flags["life_path_receipts"] = {"trial":{"road":"delivery"}, "open":{"pick":0}}
	if Y5.autumn(230) != Y5.OCTOBER.delivery:
		_fail("owner without a salaried job")
	for pid in ["daeun","jiyeon"]:
		_fresh()
		GameState.turn = 226
		GameState.flags[pid + "_romance_started"] = true
		if Y5.autumn(226) != Y5.SEPTEMBER[""]:
			_fail("stranger accepted a date")
		GameState.cast[pid] = {"met":true,"stage":"honest_together"}
		if Y5.autumn(226) != Y5.SEPTEMBER[pid]:
			_fail("missing partner " + pid)
		_receipt(226, Y5.SEPTEMBER[pid], 1)
		GameState.turn = 230
		if Y5.autumn(230) != Y5.OCTOBER[pid]:
			_fail("missing second scene for " + pid)
		var away := "arc_y3_jiyeon_departure_seen" if pid == "jiyeon" else "arc_daeun_hometown_1_seen"
		GameState.flags[away] = true
		if Y5.autumn(230) != Y5.OCTOBER.changed:
			_fail("out-of-town partner in Seoul")
		GameState.flags.erase(away)
		GameState.flags["jiyeon_left" if pid == "jiyeon" else "daeun_ended"] = true
		if Y5.autumn(231) != Y5.OCTOBER.changed:
			_fail("date after separation")
		_receipt(231, Y5.OCTOBER[pid], 0)
		if Y5.autumn(232) != "":
			_fail("second answer after reload")
	_fresh()
	GameState.turn = 240
	var reads: Dictionary = GameState.flags[FLOW.STATE_KEY].read_receipts
	# A save through JSON restores numeric receipt fields as floats.
	_receipt(226, Y5.SEPTEMBER[""], 1)
	GameState.flags[FLOW.STATE_KEY].read_receipts = JSON.parse_string(JSON.stringify(reads))
	if Y5.autumn(230) != Y5.OCTOBER.solo:
		_fail("September invitation lost on disk")
	_receipt(230, Y5.OCTOBER.solo, 0)
	GameState.flags[FLOW.STATE_KEY].read_receipts = JSON.parse_string(JSON.stringify(GameState.flags[FLOW.STATE_KEY].read_receipts))
	if Y5.autumn_memory().is_empty() or Y5.autumn(231) != "":
		_fail("October memory lost or repeated on disk")
	reads = GameState.flags[FLOW.STATE_KEY].read_receipts
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		var visible := {}
		for key in Y5.OCTOBER:
			var work: bool = key not in ["solo","daeun","jiyeon","changed"]
			var person: String = key if key in ["daeun","jiyeon"] else ("jiyeon" if key == "changed" else "")
			for idx in [0,1]:
				reads.clear()
				_receipt(228, Y5.SEPTEMBER[person], 0 if work else 1)
				if not Y5.autumn_memory().is_empty():
					_fail("unplayed October in ending")
				_receipt(232, Y5.OCTOBER[key], idx)
				var memory := Y5.autumn_memory()
				if memory.is_empty() or visible.has(memory.line) or memory.after.is_empty():
					_fail("missing/duplicate memory %s %s" % [key,lang])
					continue
				visible[memory.line] = true
				var scene: Dictionary = DataRegistry.find_event(Y5.OCTOBER[key])
				if scene.choices.size() != 2 or scene.choices[idx].get("effects",{}).get("money",0) != (60000 if work and idx == 0 else 0):
					_fail("wrong fee or choices " + key)
				var review := GameState.CAREER_AFTERWORD.read()
				var ending := preload("res://systems/LifeReview.gd").edition({"id":"ordinary_life","title":"test"}, review)
				if ending.id != "ordinary_life" or not review.beats.has(memory.line) or not review.aftermath.has(memory.after):
					_fail("missing ending or aftermath %s %s" % [key, lang])
		reads.clear()
		_receipt(226, Y5.SEPTEMBER.daeun, 1)
		_receipt(230, Y5.OCTOBER.jiyeon)
		if not Y5.autumn_memory().is_empty():
			_fail("another partner inherited the invitation")


func _first_key(id: String) -> String:
	if id == Y5.GUKBAP:
		return "hyunsu_passed"
	if id == Y5.PETITION:
		return Y5.PETITION_SOURCES[0]
	return TRAY_KEYS[0]


func _fail(message: String) -> void:
	_failures.append(message)


func _speak_at(week: int, id: String, option: int) -> void:
	GameState.turn = week
	var event: Dictionary = DataRegistry.find_event(id)
	if not GameState.apply_choice(event, event.choices[option]):
		_fail("speech choice could not be applied " + id)


func _check_speech() -> void:
	var story := preload("res://scenes/StoryMode.gd").new()
	const DATE_LINE := "arc_jiyeon_wedding_night_choice"
	const TALK := "arc_y4_marriage_talk"
	_fresh()
	var base: Dictionary = DataRegistry.find_event(DATE_LINE)
	var original: Dictionary = base.duplicate(true)
	var early: Dictionary = story._localized_story_event("jiyeon_world_gap")
	if not "오늘 좀 멋있었어요." in early.choices[0].result_text:
		_fail("Jiyeon spoke too soon")
	_speak_at(95, "arc_jiyeon_05_epilogue", 0)
	if not GameState.event_log.back().get(SPEECH.POLITE, false):
		_fail("missing early message register")
	GameState.flags.arc_y4_marriage_talk_seen = true
	GameState.turn = 220
	if SPEECH.close_now() or SPEECH.pick_key("jiyeon", 1) != "jiyeonPick1":
		_fail("year or future talk alone changed speech")
	for option in [1, 2]:
		_fresh()
		_speak_at(165, VISITS.SEOUL, option)
		if SPEECH.close_now() or story._spoken_event(base, false) != original:
			_fail("distance or silence opened the intimate reading")
	_fresh()
	_speak_at(193, VISITS.FEELINGS, 1)
	if SPEECH.close_now():
		_fail("ignored invitation")
	_fresh()
	_speak_at(193, VISITS.FEELINGS, 0)
	if not SPEECH.close_now() or VISITS.local_partner(196) != "jiyeon":
		_fail("café late start")
	# The café route has no office relocation. It can still produce a genuine pair of photos.
	if MONTH.offer("jiyeon", 196) != "":
		_fail("late start borrowed the office visit")
	GameState.flags[MONTH.TRAILS.KEY] = {
		MONTH.TRAILS.key("jiyeon", 0, 0): [196, 0],
		MONTH.TRAILS.key("jiyeon", 0, 1): [200, 0],
	}
	if MONTH.offer("jiyeon", 200) != "" or MONTH.offer("jiyeon", 204) != MONTH.TRAILS.prompt("jiyeon", 0):
		_fail("late start missing the following month's photo invitation")
	GameState.flags.jiyeon_left = true
	if MONTH.offer("jiyeon", 204) != "":
		_fail("photo invitation after breakup")
	_fresh()
	_speak_at(110, VISITS.DEPART, 0)
	_speak_at(145, VISITS.CALL, 1)
	if SPEECH.close_now() or MONTH.offer("jiyeon", 148) != "hello":
		_fail("phone call opened speech before reunion")
	var before: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	_speak_at(165, VISITS.SEOUL, 2)
	GameState.load_from_dict(before)
	if SPEECH.close_now():
		_fail("restored pre-reunion")
	_speak_at(165, VISITS.SEOUL, 0)
	var reunion: Dictionary = GameState.event_log.back().duplicate(true)
	if not SPEECH.close_now() or not "기다릴게." in reunion.result:
		_fail("no transition at the gate")
	if MONTH.offer("jiyeon", 168) != "sound" or VISITS.local_partner(168) != "" or not "들려?" in MONTH.line("didcall"):
		_fail("distance and speech must be independent")
	_speak_at(193, VISITS.RETURN, 0)
	if VISITS.local_partner(196) != "" or VISITS.local_partner(200) != "jiyeon":
		_fail("Seoul date opened in announcement month or never opened")
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		for lead in 2:
			var key := SPEECH.pick_key("jiyeon", lead)
			if key != "jiyeonPickClose" + str(lead) or SEOUL_DATE.t(key).is_empty():
				_fail("date lead or replay " + lang)
			if SPEECH.pick_key("daeun", lead) != "daeunPick" + str(lead):
				_fail("Daeun date inherited Jiyeon register")
		var local: Dictionary = story._localized_story_event(DATE_LINE)
		var tease: String = local.choices[1].text
		if (lang == "ko" and "없네." not in tease) or (lang == "ja" and "静かだね" not in tease):
			_fail("switching language during an intimate scene " + lang)
	LocaleManager.set_language("ko")
	var echo: Dictionary = story._localized_story_event(VISITS.VERDICT)
	if "저 좀 이상한 사람이죠?" not in echo.choices[2].result_text:
		_fail("old text rewritten by intimacy")
	if not "기다려 줘" in story._localized_story_event(TALK).choices[1].text:
		_fail("marriage follow-up")
	if not SPEECH.live(VISITS.WEDDING).is_empty() or base != original:
		_fail("father-in-law or shared source changed")
	var verdict: Dictionary = DataRegistry.find_event(VISITS.VERDICT)
	var captured: Array = story._live_gallery_selector_matches(verdict)
	var projected: Dictionary = story._spoken_event(verdict, false)
	GameState.turn = 228
	if not GameState.apply_choice(projected, projected.choices[1]):
		_fail("leave choice")
	var after: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize()))
	GameState.load_from_dict(after)
	var last: Dictionary = GameState.event_log.back()
	if SPEECH.close_now() or not last.get(SPEECH.RECORD, false) or last.get("choice_index") != 1:
		_fail("goodbye lost choice or continued intimacy")
	if story._spoken_event(verdict, true) != projected or story._spoken_event(verdict, false) != verdict:
		_fail("resumed result and subsequent encounters")
	if not GameState.event_log.any(func(row): return row.event_id == VISITS.SEOUL and row.result == reunion.result):
		_fail("history changed")
	story._read_only_replay = true
	story._gallery_replay_snapshot = {"selector_matches":{VISITS.VERDICT:captured}}
	if story._spoken_event(verdict, false) != projected:
		_fail("replay lost intimacy after separation")
	_fresh()
	if SPEECH.close_now():
		_fail("new game inherited speech")
	GameState.flags.jiyeon_romance_started = true
	if not SPEECH.close_now():
		_fail("legacy save without receipts")
	story._gallery_replay_snapshot = {}
	if story._spoken_event(verdict, false) != verdict:
		_fail("old gallery inferred register from current save")
	story._read_only_replay = false
	GameState.flags.daeun_romance_started = true
	if SPEECH.close_now() or story._localized_story_event(TALK) != DataRegistry.find_event(TALK):
		_fail("Daeun marriage scene")
	story.free()


func _check_article_call() -> void:
	_fresh()
	var story := preload("res://scenes/StoryMode.gd").new()
	GameState.turn = 136
	var id := SPEECH.ARTICLE
	var base: Dictionary = DataRegistry.find_event(id)
	var original := base.duplicate(true)
	GameState.flags.arc_y3_jiyeon_departure_seen = true
	GameState.flags.warned_about_jiyeon = true
	GameState.flags.jiyeon_romance_started = true
	var captured: Array = story._live_gallery_selector_matches(base)
	var remote: Dictionary = story._spoken_event(base, false)
	if not SPEECH.CALL_PLAIN in captured or remote.background != "current_housing" \
			or story._initial_story_presentation(remote).get("channel") != "phone":
		_fail("article must reach Jiyeon in Busan by phone")
	if remote.description == base.description or remote.description_if_known == base.description_if_known \
			or remote.choices[0].text != SPEECH.spoken_event(base, SPEECH.RECORD).choices[0].text:
		_fail("article call did not preserve the warning or familiar choice")
	for option in 2:
		var changed: Dictionary = remote.choices[option].duplicate()
		for field in ["text", "result_text"]:
			changed[field] = base.choices[option][field]
		if changed != base.choices[option] or remote.choices[option].result_text == base.choices[option].result_text:
			_fail("article call changed an effect or retained a cafe result")
	if not GameState.apply_choice(remote, remote.choices[0]):
		_fail("article call result")
	GameState.flags.arc_y3_jiyeon_departure_seen = false
	GameState.flags.jiyeon_romance_started = false
	if story._spoken_event(base, true) != remote or story._spoken_event(base, false) != original:
		_fail("saved article or next trip followed the wrong itinerary")
	story._read_only_replay = true
	story._gallery_replay_snapshot = {"selector_matches": {id: captured}}
	if story._spoken_event(base, false) != remote:
		_fail("gallery lost the Busan article call")
	GameState.flags.arc_y3_jiyeon_departure_seen = true
	story._gallery_replay_snapshot = {}
	if story._spoken_event(base, false) != original or base != original:
		_fail("new itinerary rewrote a legacy cafe encounter")
	story.free()
