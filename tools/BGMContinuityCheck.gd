extends Node
## BGMContinuityCheck — 기본 베드=장소/계절, 음악=정점 구두점이라는 규칙을 잠근다.

func _ready() -> void:
	if OS.has_environment("GANGNAM_MOTHER_CALL_AUDIO_CHECK"):
		var quiet_home := await _check_mother_call_home_audio()
		if quiet_home:
			BGMPlayer.clear_ambience_immediate()
			await get_tree().process_frame
			print("MOTHER_CALL_AUDIO_OK housing=3 immediate_human_and_season_stop=true")
		get_tree().quit(0 if quiet_home else 1)
		return
	if OS.has_environment("GANGNAM_WEDDING_AUDIO_OUT"):
		await _capture_wedding_audio()
		return
	AudioManager.bgm_volume = 0.25
	GameState.start_new_game()
	GameState.age = 33
	GameState.month = 1
	GameState.housing = "gosiwon"
	GameState.health = 80
	GameState.mental = 80
	GameState.current_job = {}
	if not _check_presentation_home_contract():
		return

	BGMPlayer.start()
	await get_tree().create_timer(0.35).timeout
	if BGMPlayer._player_a.bus != "GangnamDreamBGM" or BGMPlayer._player_b.bus != "GangnamDreamBGM":
		_fail("BGM players are not isolated on the moral audio bus")
		return
	if BGMPlayer._ambience_player.bus != "Master" or BGMPlayer._season_player.bus != "Master":
		_fail("moral BGM bus should not filter lived ambience")
		return
	if BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty():
		_fail("weekly hub started with continuous music instead of ambience")
		return
	if BGMPlayer._current_ambience_key != "room" or not BGMPlayer._current_season_key.is_empty():
		_fail("January goshiwon retained outdoor winter wind")
		return
	if not BGMPlayer._ambience_player.playing or BGMPlayer._season_player.playing:
		_fail("weekly indoor room tone or season-player state is incorrect")
		return
	var neutral_room_db := BGMPlayer._ambience_target_db()
	var neutral_human_db := BGMPlayer._human_ambience_target_db()
	if neutral_room_db < -12.0 or neutral_room_db > -8.0:
		_fail("default room-tone gain is outside the audible mix window: %.2f dB" % neutral_room_db)
		return
	if neutral_human_db < -10.0 or neutral_human_db > -6.0:
		_fail("default human-presence gain is outside the audible mix window: %.2f dB" % neutral_human_db)
		return
	var ambience_pos := BGMPlayer._ambience_player.get_playback_position()
	BGMPlayer.start()
	await get_tree().process_frame
	var repeated_ambience_pos := BGMPlayer._ambience_player.get_playback_position()
	if repeated_ambience_pos + 0.05 < ambience_pos:
		_fail("same weekly ambience restarted: %.3f -> %.3f" % [ambience_pos, repeated_ambience_pos])
		return

	# MORAL_TINT는 음악을 강제로 시작하지 않고, 살아 있는 세계의 비중만 바꾼다.
	var moral_transitions_before: int = BGMPlayer._moral_transition_count
	GameState.shift_moral_tint(-25.0)
	await get_tree().process_frame
	if BGMPlayer._last_moral_stage != -1 or not is_equal_approx(BGMPlayer._moral_target_cutoff_hz, 4800.0):
		_fail("dark moral band did not target low-pass stage -1")
		return
	if not is_equal_approx(BGMPlayer._moral_ambience_gain_db, -2.2):
		_fail("dark moral band did not let the lived world recede")
		return
	if BGMPlayer._moral_transition_count != moral_transitions_before + 1:
		_fail("moral band transition was not counted exactly once")
		return
	if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("moral shift started music during ambient mode")
		return
	if BGMPlayer._human_ambience_target_db() > neutral_human_db - 12.0:
		_fail("dark moral band did not remove enough human presence")
		return
	var same_band_count: int = BGMPlayer._moral_transition_count
	GameState.shift_moral_tint(-5.0)
	await get_tree().process_frame
	if BGMPlayer._moral_transition_count != same_band_count:
		_fail("same moral band retriggered audio transition")
		return
	GameState.shift_moral_tint(-35.0)
	await get_tree().process_frame
	if BGMPlayer._last_moral_stage != -2 or not is_equal_approx(BGMPlayer._moral_target_cutoff_hz, 1450.0):
		_fail("deep dark moral band did not target low-pass stage -2")
		return
	if not is_equal_approx(BGMPlayer._moral_ambience_gain_db, -5.0):
		_fail("deep dark moral band did not suppress lived ambience")
		return
	GameState.shift_moral_tint(90.0)
	await get_tree().process_frame
	if BGMPlayer._last_moral_stage != 1 or not is_equal_approx(BGMPlayer._moral_ambience_gain_db, 1.0):
		_fail("bright moral band did not restore lived ambience")
		return

	# 연차별 로파이 마스터는 메뉴 전용이다. 월말과 일반 허브 호출도
	# 음악을 시작하지 않고 현재 장소 베드로 돌아간다.
	BGMPlayer.play_punctuation("early")
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty() \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("lobby-only early lo-fi entered a story punctuation state")
		return
	GameState.age = 36
	BGMPlayer.update_context()
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty() \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("monthly context started generic lo-fi outside the menu")
		return

	# 정선 카지노만은 장소 전용 모티프를 소유한다. 플로어와 테이블은
	# 같은 위상에서 교차하고, 같은 레이어 재호출은 재생을 되감지 않는다.
	BGMPlayer.enter_activity_ambience("casino")
	BGMPlayer.enter_casino_music("floor")
	await get_tree().create_timer(0.12).timeout
	if BGMPlayer._music_mode != "activity" or BGMPlayer._current_key != "casino_floor":
		_fail("casino floor did not enter its authored activity motif")
		return
	var floor_pos := BGMPlayer._player_a.get_playback_position()
	BGMPlayer.enter_activity_ambience("casino")
	BGMPlayer.enter_casino_music("floor")
	await get_tree().process_frame
	if BGMPlayer._player_a.get_playback_position() + 0.02 < floor_pos \
			or BGMPlayer._fade_tween != null:
		_fail("same casino floor state restarted its motif")
		return
	var phase_before_table := BGMPlayer._player_a.get_playback_position()
	BGMPlayer.enter_casino_music("table")
	await get_tree().process_frame
	if BGMPlayer._current_key != "casino_table" or not BGMPlayer._player_b.playing \
			or BGMPlayer._player_b.get_playback_position() + 0.08 < phase_before_table:
		_fail("casino table variation did not phase-lock its crossfade")
		return
	BGMPlayer.leave_casino_music()
	BGMPlayer.leave_activity_ambience("casino")
	await get_tree().create_timer(0.9).timeout
	if BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty():
		_fail("casino exit did not restore ambience-only context")
		return

	# 주거 사다리와 계절은 서로 독립된 장소 레이어다.
	GameState.housing = "oneroom"
	GameState.month = 4
	BGMPlayer.update_idle_ambience()
	if BGMPlayer._current_ambience_key != "oneroom" or not BGMPlayer._current_season_key.is_empty():
		_fail("spring one-room ambience mapping failed")
		return
	GameState.housing = "apartment"
	GameState.month = 7
	BGMPlayer.update_idle_ambience()
	if BGMPlayer._current_ambience_key != "apartment" or not BGMPlayer._current_season_key.is_empty():
		_fail("summer apartment ambience mapping failed")
		return
	GameState.housing = "villa"
	GameState.month = 10
	BGMPlayer.update_idle_ambience()
	if BGMPlayer._current_ambience_key != "oneroom" or not BGMPlayer._current_season_key.is_empty():
		_fail("autumn villa ambience mapping failed")
		return

	# 랜덤 사건과 미배정 아크는 모두 앰비언스만 유지한다. 중요도나 ID는
	# 음악 큐가 아니며, scene_audio_manifest의 명시 계약만 스코어를 연다.
	var random_ev := {"id": "qa_random_audio", "category": "daily_life", "rarity": "common", "tags": []}
	BGMPlayer.begin_story_event(random_ev)
	await get_tree().process_frame
	if BGMPlayer._music_mode != "ambient" or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("ordinary event started directive music")
		return
	var arc_ev := {"id": "arc_qa_audio", "category": "story", "rarity": "story", "tags": ["arc"]}
	BGMPlayer.begin_story_event(arc_ev)
	await get_tree().create_timer(3.45).timeout
	if BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty() \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("unscored arc inferred generic lo-fi from its story category")
		return

	if not _check_sting_calendar():
		return
	if not await _check_shared_story_score():
		return

	# 프롤로그의 감정 원점은 창원 집 룸톤 위에서 가족 모티프가 문 뒤의
	# 목소리와 함께 늦게 들어온다. 세 링크 사이에서는 재생 위치를 보존한다.
	var knee_door: Dictionary = DataRegistry.find_event("story_knee_door")
	var knee_witness: Dictionary = DataRegistry.find_event("story_knee_witness")
	var knee_choice: Dictionary = DataRegistry.find_event("story_knee_choice")
	if knee_door.is_empty() or knee_witness.is_empty() or knee_choice.is_empty():
		_fail("prologue knee scene audio fixtures are missing")
		return
	BGMPlayer.update_event_ambience(knee_door)
	BGMPlayer.begin_story_event(knee_door)
	BGMPlayer.play_scene_paragraph_music(knee_door, "", 0)
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "family_home" or BGMPlayer._current_key != "notebook":
		_fail("doorway lost its family room or opening score")
		return
	await get_tree().create_timer(0.18).timeout
	var family_pos := BGMPlayer._player_a.get_playback_position()
	for knee_link in [knee_witness, knee_choice]:
		BGMPlayer.update_event_ambience(knee_link)
		BGMPlayer.begin_story_event(knee_link)
		BGMPlayer.play_scene_paragraph_music(knee_link, "", 1)
		await get_tree().process_frame
		if BGMPlayer._current_key != "notebook" \
				or BGMPlayer._player_a.get_playback_position() + 0.05 < family_pos:
			_fail("family motif restarted across the prologue memory chain")
			return
		family_pos = BGMPlayer._player_a.get_playback_position()

	# 24주 마지막 청구서는 세 개의 구현 링크지만 한 장면이다. 첫 문단의
	# 종이 소리 뒤에 reckoning이 들어오고, 결정과 수첩 링크는 같은 주거
	# 룸톤과 곡의 재생 위치를 이어받는다. 언어 재바인딩은 이미 지난 물리음을
	# 다시 큐에 넣지 않는다.
	BGMPlayer.enter_ambient_bed(0.0)
	GameState.housing = "gosiwon"
	GameState.month = 6
	var first_bill_opening: Dictionary = DataRegistry.find_event(
		"v2_demo_first_bill_opening")
	var first_bill_decision: Dictionary = DataRegistry.find_event(
		"v2_demo_first_bill")
	var first_bill_ledger: Dictionary = DataRegistry.find_event(
		"v2_demo_first_bill_ledger")
	if first_bill_opening.is_empty() or first_bill_decision.is_empty() \
			or first_bill_ledger.is_empty():
		_fail("first-bill continuous-scene audio fixtures are missing")
		return

	BGMPlayer.update_event_ambience(first_bill_opening)
	BGMPlayer.begin_story_event(first_bill_opening)
	AudioManager.begin_story_audio_event("v2_demo_first_bill_opening")
	BGMPlayer.play_scene_paragraph_music(first_bill_opening, "", 0)
	AudioManager.play_scene_paragraph_cues(
		"v2_demo_first_bill_opening", "", 0)
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "room" \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("first-bill opening did not establish the live room before music")
		return
	if _sfx_stream_count("paper_handle") != 1 \
			or AudioManager._story_audio_seen.size() != 1:
		_fail("first-bill opening did not queue exactly one paper handle")
		return
	var paper_cue_token := (
		"v2_demo_first_bill_opening::description:0:0:paper_handle")
	if not AudioManager._story_audio_seen.has(paper_cue_token):
		_fail("first-bill paper cue was not owned by opening paragraph 0")
		return
	var paper_play_ms := int(AudioManager._last_sfx_ms.get(
		"paper_handle", -1))
	var opening_audio_generation := AudioManager._story_audio_generation
	await get_tree().create_timer(0.40).timeout
	var original_audio_language := LocaleManager.language
	var alternate_audio_language := (
		"en" if original_audio_language == "ko" else "ko")
	LocaleManager.set_language(alternate_audio_language)
	var localized_first_bill_opening: Dictionary = DataRegistry.find_event(
		"v2_demo_first_bill_opening")
	AudioManager.play_scene_paragraph_cues(
		"v2_demo_first_bill_opening", "", 0)
	LocaleManager.set_language(original_audio_language)
	if localized_first_bill_opening.is_empty() \
			or str(localized_first_bill_opening.get("id", "")) \
			!= "v2_demo_first_bill_opening":
		_fail("first-bill opening could not rebind across text locales")
		return
	if AudioManager._story_audio_generation != opening_audio_generation \
			or AudioManager._story_audio_seen.size() != 1 \
			or int(AudioManager._last_sfx_ms.get("paper_handle", -1)) \
			!= paper_play_ms \
			or _sfx_stream_count("paper_handle") > 1:
		_fail("locale re-render duplicated the first-bill paper handle")
		return

	BGMPlayer.play_scene_paragraph_music(first_bill_opening, "", 1)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_key != "reckoning" or not BGMPlayer._player_a.playing:
		_fail("reckoning did not enter on the first-bill opening hook")
		return
	var first_bill_music_pos := BGMPlayer._player_a.get_playback_position()
	var first_bill_room_pos := BGMPlayer._ambience_player.get_playback_position()

	BGMPlayer.update_event_ambience(first_bill_decision)
	BGMPlayer.begin_story_event(first_bill_decision)
	AudioManager.begin_story_audio_event("v2_demo_first_bill")
	BGMPlayer.play_scene_paragraph_music(first_bill_decision, "", 0)
	await get_tree().process_frame
	var decision_music_pos := BGMPlayer._player_a.get_playback_position()
	if BGMPlayer._current_key != "reckoning" \
			or decision_music_pos + 0.05 < first_bill_music_pos:
		_fail("reckoning restarted between the first-bill opening and decision")
		return
	if BGMPlayer._current_ambience_key != "room" \
			or BGMPlayer._ambience_player.get_playback_position() + 0.05 \
			< first_bill_room_pos:
		_fail("live room tone restarted between first-bill opening and decision")
		return

	BGMPlayer.update_event_ambience(first_bill_ledger)
	BGMPlayer.begin_story_event(first_bill_ledger)
	AudioManager.begin_story_audio_event("v2_demo_first_bill_ledger")
	BGMPlayer.play_scene_paragraph_music(first_bill_ledger, "", 0)
	await get_tree().process_frame
	var ledger_music_pos := BGMPlayer._player_a.get_playback_position()
	if BGMPlayer._current_key != "reckoning" \
			or ledger_music_pos + 0.05 < decision_music_pos:
		_fail("reckoning restarted between the first-bill decision and ledger")
		return
	if BGMPlayer._current_ambience_key != "room" \
			or BGMPlayer._ambience_player.get_playback_position() + 0.05 \
			< first_bill_room_pos:
		_fail("live room tone restarted before the first-bill ledger")
		return

	AudioManager.play_scene_result_paragraph_cues(
		"v2_demo_first_bill_ledger", "", 0, 0)
	await get_tree().process_frame
	if _sfx_stream_count("pen_write") != 1 \
			or AudioManager._story_audio_seen.size() != 1:
		_fail("first-bill ledger did not queue exactly one pen write")
		return
	var pen_cue_token := (
		"v2_demo_first_bill_ledger::result:0:0:0:pen_write")
	if not AudioManager._story_audio_seen.has(pen_cue_token):
		_fail("first-bill pen cue was not owned by ledger result paragraph 0")
		return
	var pen_play_ms := int(AudioManager._last_sfx_ms.get("pen_write", -1))
	var ledger_audio_generation := AudioManager._story_audio_generation
	await get_tree().create_timer(0.68).timeout
	original_audio_language = LocaleManager.language
	alternate_audio_language = (
		"en" if original_audio_language == "ko" else "ko")
	LocaleManager.set_language(alternate_audio_language)
	var localized_first_bill_ledger: Dictionary = DataRegistry.find_event(
		"v2_demo_first_bill_ledger")
	AudioManager.play_scene_result_paragraph_cues(
		"v2_demo_first_bill_ledger", "", 0, 0)
	LocaleManager.set_language(original_audio_language)
	if localized_first_bill_ledger.is_empty() \
			or str(localized_first_bill_ledger.get("id", "")) \
			!= "v2_demo_first_bill_ledger":
		_fail("first-bill ledger could not rebind across text locales")
		return
	if AudioManager._story_audio_generation != ledger_audio_generation \
			or AudioManager._story_audio_seen.size() != 1 \
			or int(AudioManager._last_sfx_ms.get("pen_write", -1)) != pen_play_ms \
			or _sfx_stream_count("pen_write") > 1:
		_fail("locale re-render duplicated the first-bill pen write")
		return
	if BGMPlayer._current_key != "reckoning" \
			or BGMPlayer._player_a.get_playback_position() + 0.05 \
			< ledger_music_pos:
		_fail("locale re-render restarted the first-bill reckoning cue")
		return

	# 데모의 마지막 현수 시험 장면은 무음으로 버려두지 않는다. 문과 발소리
	# 뒤에 현수 모티프가 들어오며 다음 결과를 기다리게 해야 한다.
	BGMPlayer.enter_ambient_bed(0.0)
	var exam_day: Dictionary = DataRegistry.find_event("hyunsu_exam_day")
	if exam_day.is_empty():
		_fail("Hyunsu exam-day audio fixture is missing")
		return
	BGMPlayer.update_event_ambience(exam_day)
	BGMPlayer.begin_story_event(exam_day)
	BGMPlayer.play_scene_paragraph_music(exam_day, "", 0)
	await get_tree().process_frame
	if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Hyunsu motif started before the corridor established")
		return
	BGMPlayer.play_scene_paragraph_music(exam_day, "", 1)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_key != "hyunsu" or not BGMPlayer._player_a.playing:
		_fail("Hyunsu exam-day hook remained unscored")
		return

	# 저작된 정점 음악은 지정 문단까지 기다리고, 체인 경계에서 재시작하지 않는다.
	BGMPlayer.enter_ambient_bed(0.0)
	var wedding_ev: Dictionary = DataRegistry.find_event("arc_daeun_wedding_day")
	var wedding_walk_ev: Dictionary = DataRegistry.find_event("arc_daeun_wedding_walk")
	var wedding_aisle_ev: Dictionary = DataRegistry.find_event("arc_daeun_wedding_aisle")
	if wedding_ev.is_empty() or wedding_walk_ev.is_empty() or wedding_aisle_ev.is_empty():
		_fail("wedding scene audio fixtures are missing")
		return
	BGMPlayer.update_event_ambience(wedding_ev, "cg_romance_wedding_daeun_mother_reaction")
	BGMPlayer.begin_story_event(wedding_ev, "cg_romance_wedding_daeun_mother_reaction")
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "wedding_hall" or not BGMPlayer._current_season_key.is_empty():
		_fail("wedding CG did not select the authored hall ambience")
		return
	if BGMPlayer._music_mode != "ambient" or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("wedding reaction shot did not preserve ambience-only silence")
		return
	BGMPlayer.play_scene_paragraph_music(wedding_ev, "cg_romance_wedding_daeun_mother_reaction", 0)
	await get_tree().process_frame
	if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("wedding processional started during the parent reaction shot")
		return
	BGMPlayer.begin_story_event(wedding_walk_ev, "cg_romance_wedding_daeun_small")
	BGMPlayer.play_scene_paragraph_music(wedding_walk_ev, "cg_romance_wedding_daeun_small", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_key != "wedding_processional" or not BGMPlayer._player_a.playing:
		_fail("wedding processional did not start on the bride entrance paragraph")
		return
	var processional_pos: float = BGMPlayer._player_a.get_playback_position()
	BGMPlayer.begin_story_event(wedding_aisle_ev, "cg_romance_wedding_daeun_small_close")
	BGMPlayer.play_scene_paragraph_music(wedding_aisle_ev, "cg_romance_wedding_daeun_small_close", 0)
	await get_tree().process_frame
	var continued_processional_pos: float = BGMPlayer._player_a.get_playback_position()
	if continued_processional_pos + 0.05 < processional_pos:
		_fail("wedding processional restarted across the scene chain: %.3f -> %.3f" % [
			processional_pos, continued_processional_pos])
		return
	if not await _check_retiring_human_ambience():
		return
	if not await _check_daeun_newlywed_room_tone():
		return
	if not await _check_mother_call_home_audio():
		return
	if not await _check_mother_table_audio():
		return
	if not await _check_jiyeon_crash_audio():
		return

	# 실제 주거를 배경으로 쓰는 장면도 매니페스트가 명시한 창밖 비를
	# 우선한다. 네 링크 사이에서 같은 룸톤과 친밀한 곡을 되감지 않는다.
	BGMPlayer.enter_ambient_bed(0.0)
	var first_night_ev: Dictionary = DataRegistry.find_event("arc_daeun_first_night")
	var first_night_branch: Dictionary = DataRegistry.find_event("arc_daeun_first_night_silence")
	if first_night_ev.is_empty() or first_night_branch.is_empty():
		_fail("Daeun first-night scene audio fixtures are missing")
		return
	BGMPlayer.update_event_ambience(first_night_ev)
	BGMPlayer.begin_story_event(first_night_ev)
	BGMPlayer.play_scene_paragraph_music(first_night_ev, "", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_ambience_key != "rain_room" \
			or BGMPlayer._current_key != "intimate" or not BGMPlayer._player_a.playing:
		_fail("Daeun first night did not start the authored rain-room intimate bed")
		return
	var rain_room_pos := BGMPlayer._ambience_player.get_playback_position()
	var intimate_pos := BGMPlayer._player_a.get_playback_position()
	BGMPlayer.update_event_ambience(first_night_branch)
	BGMPlayer.begin_story_event(first_night_branch)
	BGMPlayer.play_scene_paragraph_music(first_night_branch, "", 0)
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "rain_room" \
			or BGMPlayer._ambience_player.get_playback_position() + 0.05 < rain_room_pos:
		_fail("Daeun first-night rain room restarted across the scene chain")
		return
	if BGMPlayer._current_key != "intimate" \
			or BGMPlayer._player_a.get_playback_position() + 0.05 < intimate_pos:
		_fail("Daeun first-night music restarted across the scene chain")
		return

	# 상철의 첫 호의는 정체를 미리 규정하지 않는다. 같은 사무실 룸톤만
	# 세 링크에 이어지고, 훗날 대면 장면의 reckoning 곡은 아직 나오지 않는다.
	BGMPlayer.enter_ambient_bed(0.0)
	var sangchul_meet: Dictionary = DataRegistry.find_event("arc_sangchul_01_meet")
	var sangchul_measure: Dictionary = DataRegistry.find_event("arc_sangchul_01_measure")
	if sangchul_meet.is_empty() or sangchul_measure.is_empty():
		_fail("Sangchul first-meeting scene audio fixtures are missing")
		return
	BGMPlayer.update_event_ambience(sangchul_meet)
	BGMPlayer.begin_story_event(sangchul_meet)
	BGMPlayer.play_scene_paragraph_music(sangchul_meet, "", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_ambience_key != "office" \
			or not BGMPlayer._current_human_ambience_key.is_empty() \
			or BGMPlayer._human_ambience_player.playing \
			or BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty() \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Sangchul first meeting added people or score to the private office room tone")
		return
	var sangchul_office_pos := BGMPlayer._ambience_player.get_playback_position()
	BGMPlayer.update_event_ambience(sangchul_measure)
	BGMPlayer.begin_story_event(sangchul_measure)
	BGMPlayer.play_scene_paragraph_music(sangchul_measure, "", 0)
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "office" \
			or not BGMPlayer._current_human_ambience_key.is_empty() \
			or BGMPlayer._human_ambience_player.playing \
			or BGMPlayer._ambience_player.get_playback_position() + 0.05 < sangchul_office_pos:
		_fail("Sangchul first-meeting private office ambience restarted or gained a human layer")
		return
	if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Sangchul first-meeting branch started directive music")
		return

	# 상철의 정체는 조사 도중 음악으로 먼저 폭로하지 않는다. 실제 현재
	# 주거의 룸톤이 이어지다가, 두 기록이 합쳐지는 마지막 판단에서만
	# reckoning이 시작된다.
	BGMPlayer.enter_ambient_bed(0.0)
	var sangchul_deduction: Dictionary = DataRegistry.find_event("arc_sangchul_deduction")
	var sangchul_case: Dictionary = DataRegistry.find_event("arc_sangchul_deduction_case")
	var sangchul_decision: Dictionary = DataRegistry.find_event("arc_sangchul_deduction_decision")
	var whole_picture: Dictionary = DataRegistry.find_event("hidden_whole_picture")
	if sangchul_deduction.is_empty() or sangchul_case.is_empty() \
			or sangchul_decision.is_empty() or whole_picture.is_empty():
		_fail("Sangchul deduction scene audio fixtures are missing")
		return
	GameState.housing = "gosiwon"
	BGMPlayer.update_event_ambience(sangchul_deduction)
	if BGMPlayer._current_ambience_key != "room":
		_fail("Sangchul deduction did not resolve goshiwon room tone")
		return
	GameState.housing = "oneroom"
	BGMPlayer.update_event_ambience(sangchul_deduction)
	BGMPlayer.begin_story_event(sangchul_deduction)
	BGMPlayer.play_scene_paragraph_music(sangchul_deduction, "", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_ambience_key != "oneroom" \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Sangchul deduction prelude exposed music or the wrong home ambience")
		return
	var deduction_room_pos := BGMPlayer._ambience_player.get_playback_position()
	BGMPlayer.update_event_ambience(sangchul_case)
	BGMPlayer.begin_story_event(sangchul_case)
	BGMPlayer.play_scene_paragraph_music(sangchul_case, "", 0)
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "oneroom" \
			or BGMPlayer._ambience_player.get_playback_position() + 0.05 < deduction_room_pos:
		_fail("Sangchul deduction home ambience restarted across the evidence chain")
		return
	if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Sangchul evidence branch started reckoning before the final decision")
		return
	var evidence_room_pos := BGMPlayer._ambience_player.get_playback_position()
	BGMPlayer.update_event_ambience(sangchul_decision)
	BGMPlayer.begin_story_event(sangchul_decision)
	BGMPlayer.play_scene_paragraph_music(sangchul_decision, "", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_key != "reckoning" or not BGMPlayer._player_a.playing:
		_fail("Sangchul final deduction did not punctuate the joined evidence")
		return
	if BGMPlayer._current_ambience_key != "oneroom" \
			or BGMPlayer._ambience_player.get_playback_position() + 0.05 < evidence_room_pos:
		_fail("Sangchul final deduction restarted or replaced the home ambience")
		return
	GameState.housing = "apartment"
	BGMPlayer.update_event_ambience(whole_picture)
	if BGMPlayer._current_ambience_key != "apartment":
		_fail("whole-picture epilogue did not resolve the current apartment ambience")
		return

	# 카지노 초대는 상철이 방 안에 들어온 대면 장면이 아니라 문자다.
	# 실제 주거 룸톤만 이어지고, 수락 뒤 버스가 도착한 다음에야 거리로 바뀐다.
	BGMPlayer.enter_ambient_bed(0.0)
	var casino_invite: Dictionary = DataRegistry.find_event("arc_sangchul_casino_invite")
	var casino_people: Dictionary = DataRegistry.find_event("arc_sangchul_casino_people")
	var casino_cost: Dictionary = DataRegistry.find_event("arc_sangchul_casino_cost")
	var casino_reply: Dictionary = DataRegistry.find_event("arc_sangchul_casino_decision")
	var casino_arrival: Dictionary = DataRegistry.find_event("arc_sangchul_casino_arrival")
	if casino_invite.is_empty() or casino_people.is_empty() or casino_cost.is_empty() \
			or casino_reply.is_empty() or casino_arrival.is_empty():
		_fail("Sangchul casino invitation audio fixtures are missing")
		return
	GameState.housing = "gosiwon"
	BGMPlayer.update_event_ambience(casino_invite)
	if BGMPlayer._current_ambience_key != "room":
		_fail("Sangchul casino invitation did not resolve goshiwon room tone")
		return
	GameState.housing = "oneroom"
	BGMPlayer.update_event_ambience(casino_invite)
	BGMPlayer.begin_story_event(casino_invite)
	BGMPlayer.play_scene_paragraph_music(casino_invite, "", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_ambience_key != "oneroom" \
			or BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty() \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Sangchul casino text exposed directive music or the wrong home ambience")
		return
	var invite_room_pos := BGMPlayer._ambience_player.get_playback_position()
	for invitation_link in [casino_people, casino_cost, casino_reply]:
		BGMPlayer.update_event_ambience(invitation_link)
		BGMPlayer.begin_story_event(invitation_link)
		BGMPlayer.play_scene_paragraph_music(invitation_link, "", 0)
		await get_tree().process_frame
		if BGMPlayer._current_ambience_key != "oneroom" \
				or BGMPlayer._ambience_player.get_playback_position() + 0.05 < invite_room_pos:
			_fail("Sangchul casino home ambience restarted across the invitation chain")
			return
		if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
			_fail("Sangchul casino invitation started reckoning before arrival")
			return
		invite_room_pos = BGMPlayer._ambience_player.get_playback_position()
	BGMPlayer.update_event_ambience(casino_arrival)
	BGMPlayer.begin_story_event(casino_arrival)
	BGMPlayer.play_scene_paragraph_music(casino_arrival, "", 0)
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "street" \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Sangchul casino bus arrival did not switch cleanly to exterior ambience")
		return

	# 현수의 취업 문자는 현재 집에서 조용히 이어지고, 실제 재회에서만 사람 소리와 음악이 열린다.
	BGMPlayer.enter_ambient_bed(0.0)
	var hyunsu_message: Dictionary = DataRegistry.find_event("hyunsu_reunion_later")
	var hyunsu_photo: Dictionary = DataRegistry.find_event("hyunsu_reunion_photo")
	var hyunsu_memory: Dictionary = DataRegistry.find_event("hyunsu_reunion_memory")
	var hyunsu_meet: Dictionary = DataRegistry.find_event("hyunsu_reunion_meet")
	if hyunsu_message.is_empty() or hyunsu_photo.is_empty() or hyunsu_memory.is_empty() \
			or hyunsu_meet.is_empty():
		_fail("Hyunsu reunion audio fixtures are missing")
		return
	GameState.housing = "oneroom"
	BGMPlayer.update_event_ambience(hyunsu_message)
	BGMPlayer.begin_story_event(hyunsu_message)
	BGMPlayer.play_scene_paragraph_music(hyunsu_message, "", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_ambience_key != "oneroom" \
			or BGMPlayer._music_mode != "ambient" or not BGMPlayer._current_key.is_empty() \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Hyunsu employment message exposed music or the wrong home ambience")
		return
	var hyunsu_room_pos := BGMPlayer._ambience_player.get_playback_position()
	for message_link in [hyunsu_photo, hyunsu_memory]:
		BGMPlayer.update_event_ambience(message_link)
		BGMPlayer.begin_story_event(message_link)
		BGMPlayer.play_scene_paragraph_music(message_link, "", 0)
		await get_tree().process_frame
		if BGMPlayer._current_ambience_key != "oneroom" \
				or BGMPlayer._ambience_player.get_playback_position() + 0.05 < hyunsu_room_pos:
			_fail("Hyunsu message chain restarted or replaced the home ambience")
			return
		if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
			_fail("Hyunsu message chain started intimate music before the meeting")
			return
		hyunsu_room_pos = BGMPlayer._ambience_player.get_playback_position()
	BGMPlayer.update_event_ambience(hyunsu_meet)
	BGMPlayer.begin_story_event(hyunsu_meet)
	BGMPlayer.play_scene_paragraph_music(hyunsu_meet, "", 0)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_ambience_key != "cafe" \
			or BGMPlayer._current_key != "intimate" \
			or not (BGMPlayer._player_a.playing or BGMPlayer._player_b.playing):
		_fail("Hyunsu physical reunion did not open with human ambience and intimate music")
		return

	# 마지막 상환은 고시원 베드를 끌고 오지 않고 공공 창구로 바뀐다.
	# 호출음은 대기 설명이 아니라 147번이 실제로 불리는 결과 문단에서 한 번만 난다.
	var last_payment_wait: Dictionary = DataRegistry.find_event("story_last_payment_wait")
	if last_payment_wait.is_empty():
		_fail("last-payment queue audio fixture is missing")
		return
	BGMPlayer.set_ambience("room")
	await get_tree().create_timer(0.08).timeout
	var goshiwon_stream: AudioStream = BGMPlayer._ambience_player.stream
	BGMPlayer.update_event_ambience(last_payment_wait)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_ambience_key != "public_office" \
			or not BGMPlayer._ambience_player.playing \
			or BGMPlayer._ambience_player.stream == goshiwon_stream:
		_fail("last-payment queue retained the goshiwon ambience")
		return
	AudioManager.begin_story_audio_event("story_last_payment_wait")
	AudioManager.play_scene_paragraph_cues("story_last_payment_wait", "", 1)
	await get_tree().process_frame
	if _sfx_stream_count("queue_chime") != 0:
		_fail("queue chime played before number 147 was called")
		return
	AudioManager.play_scene_result_paragraph_cues(
		"story_last_payment_wait", "", 0, 0)
	await get_tree().create_timer(0.30).timeout
	if _sfx_stream_count("queue_chime") != 1:
		_fail("number 147 result did not play exactly one queue chime")
		return
	AudioManager.play_scene_result_paragraph_cues(
		"story_last_payment_wait", "", 0, 0)
	await get_tree().process_frame
	if _sfx_stream_count("queue_chime") != 1:
		_fail("number 147 result replayed its queue chime")
		return

	# 신부 입장 반응은 장면 진입음이 아니라 해당 문단에서 한 번만 겹친다.
	AudioManager.begin_story_audio_event("arc_daeun_wedding_walk")
	AudioManager.play_scene_paragraph_cues(
		"arc_daeun_wedding_walk", "cg_romance_wedding_daeun_small", 1)
	await get_tree().process_frame
	if not _sfx_stream_playing("wedding_applause"):
		_fail("wedding applause did not start on its authored paragraph")
		return
	await get_tree().create_timer(0.42).timeout
	if not _sfx_stream_playing("wedding_cheer"):
		_fail("wedding cheer did not layer after the applause")
		return

	# 엔딩 CG도 엔딩 음악 아래에 그림의 실제 장소음을 유지한다.
	BGMPlayer.set_ambience("oneroom")
	BGMPlayer._set_human_ambience_for_world("hoesik")
	BGMPlayer.set_season_ambience("winter")
	if BGMPlayer._current_ambience_key != "oneroom" or not BGMPlayer._ambience_player.playing \
			or not BGMPlayer._human_ambience_player.playing or not BGMPlayer._season_player.playing:
		_fail("Daeun ending fixture is missing the previous room, crowd or winter layers")
		return
	BGMPlayer.on_ending("with_daeun", "cg_ending_with_daeun")
	await get_tree().process_frame
	var ending_room := BGMPlayer._ambience_player.stream as AudioStreamWAV
	var desired_room := load("res://assets/audio/amb_apartment_room.wav") as AudioStreamWAV
	if BGMPlayer._current_ambience_key != "apartment" or not BGMPlayer._ambience_player.playing \
			or ending_room == null or desired_room == null or ending_room.data != desired_room.data \
			or BGMPlayer._current_key != AudioManager.ending_bgm_key("with_daeun") \
			or BGMPlayer._music_mode != "ending":
		_fail("Daeun ending CG did not replace the prior room with its quiet recording under the ending score")
		return
	if BGMPlayer._current_human_ambience_key != "" or BGMPlayer._human_ambience_player.playing \
			or BGMPlayer._current_season_key != "" or BGMPlayer._season_player.playing:
		_fail("Daeun ending meal retained a nearby crowd or winter wind")
		return

	BGMPlayer.start_menu()
	await get_tree().create_timer(0.15).timeout
	BGMPlayer.start_menu()
	if BGMPlayer._current_key != "" or BGMPlayer._current_ambience_key != "rain" \
			or not BGMPlayer._ambience_player.playing:
		_fail("title must keep the street rain without a menu score")
		return
	if BGMPlayer._last_moral_stage != 0 or not is_equal_approx(BGMPlayer._moral_target_cutoff_hz, 20500.0):
		_fail("menu did not restore neutral BGM texture")
		return
	if not is_zero_approx(BGMPlayer._moral_ambience_gain_db):
		_fail("menu did not restore neutral ambience attention")
		return

	var interview_ev := {
		"id": "qa_interview_audio",
		"title": "Interview",
		"description": "The interviewer points at the chair.",
		"category": "life",
		"tags": [],
	}
	if BGMPlayer._pick_ambience(interview_ev) != "office":
		_fail("inferred interview background should use office ambience")
		return

	var hangang_ev := {
		"id": "qa_hangang_audio",
		"title": "Evening walk",
		"description": "He keeps walking along the riverside promenade.",
		"category": "health",
		"tags": [],
	}
	if BGMPlayer._pick_ambience(hangang_ev) != "hangang":
		_fail("inferred Hangang background should use riverside ambience")
		return

	var ambience_cases := [
		[{
			"id": "qa_racetrack_audio",
			"title": "Betting Hall",
			"description": "The horses break into the final straight.",
			"category": "gambling",
			"tags": [],
		}, "racetrack"],
		[{
			"id": "qa_subway_audio",
			"title": "Commute",
			"description": "The subway doors close before he can breathe.",
			"category": "life",
			"tags": [],
		}, "subway"],
		[{
			"id": "qa_street_audio",
			"title": "Civil Defense Siren",
			"description": "A civil defense siren pauses Seoul for five minutes.",
			"category": "life",
			"background": "street",
			"tags": [],
		}, "street"],
		[{
			"id": "arc_year2_close",
			"title": "34세의 마지막 밤",
			"description": "1년 전과 비교하면 많은 게 달라졌다.",
			"category": "story",
			"background": "year2_winter_street_night",
			"tags": ["story", "arc", "year_close"],
		}, "street"],
		[{
			"id": "arc_year3_close",
			"title": "35세의 마지막 밤",
			"description": "한강이 어두웠다.",
			"category": "story",
			"background": "year3_hangang_winter_night",
			"tags": ["story", "arc", "year_close"],
		}, "hangang"],
		[{
			"id": "arc_year4_close",
			"title": "36세의 마지막 밤",
			"description": "마지막 한 해를 앞둔 밤이었다.",
			"category": "story",
			"background": "year4_winter_rooftop",
			"tags": ["story", "arc", "year_close"],
		}, "street"],
		[{
			"id": "qa_cafe_audio",
			"title": "Coffee",
			"description": "He waits at a cafe table by the window.",
			"category": "social",
			"tags": [],
		}, "cafe"],
		[{
			"id": "arc_sangchul_03_network",
			"title": "강남이 돌아가는 방식",
			"description": "강남 한복판 레스토랑 개인실에서 명함이 오갔다.",
			"category": "story",
			"background": "sangchul_private_dining",
			"tags": ["story", "arc", "sangchul"],
		}, "apartment"],
		[{
			"id": "qa_gym_audio",
			"title": "Workout",
			"description": "At the gym, every machine sounds more certain than he feels.",
			"category": "health",
			"tags": [],
		}, "gym"],
		[{
			"id": "qa_pc_bang_audio",
			"title": "Late Match",
			"description": "The PC bang glows blue at 2 AM.",
			"category": "life",
			"tags": [],
		}, "pc_bang"],
		[{
			"id": "qa_convenience_audio",
			"title": "Night Shift",
			"description": "The convenience store refrigerator keeps humming.",
			"category": "life",
			"tags": [],
		}, "convenience"],
		[{
			"id": "qa_hagwon_audio",
			"title": "Hagwon Street",
			"description": "At 10 PM the Daechi hagwon street empties into the rain.",
			"category": "life",
			"tags": [],
		}, "hagwon"],
		[{
			"id": "qa_cherry_audio",
			"title": "Cherry Blossoms",
			"description": "The cherry blossom petals fall along Seokchon Lake.",
			"category": "life",
			"tags": [],
		}, "cherry"],
		[{
			"id": "qa_saju_audio",
			"title": "Saju Cafe",
			"description": "The fortune-reading cafe feels quieter than the street outside.",
			"category": "life",
			"tags": [],
		}, "saju"],
		[{
			"id": "qa_hoesik_audio",
			"title": "Company Dinner",
			"description": "The hoesik starts at a samgyeopsal restaurant with soju glasses on the table.",
			"category": "social",
			"tags": [],
		}, "hoesik"],
		[{
			"id": "qa_heatwave_audio",
			"title": "Heat Wave",
			"description": "The asphalt heat rises in waves during a Seoul heatwave.",
			"category": "life",
			"tags": [],
		}, "heatwave"],
		[{
			"id": "qa_fine_dust_audio",
			"title": "Fine Dust Warning",
			"description": "The fine dust warning turns the Seoul street into yellow-gray air.",
			"category": "life",
			"tags": [],
		}, "fine_dust"],
		[{
			"id": "qa_chuseok_audio",
			"title": "Chuseok Traffic",
			"description": "The holiday traffic keeps the intercity bus on the highway for hours.",
			"category": "life",
			"tags": [],
		}, "highway"],
		[{
			"id": "qa_bus_terminal_audio",
			"title": "Last Coach",
			"description": "He waits on the platform until the coach departs.",
			"category": "story",
			"background": "seoul_bus_terminal_night",
			"tags": [],
		}, "highway"],
		[{
			"id": "kx_open_chat",
			"title": "Open Chat",
			"description": "An anonymous online investing chat room keeps scrolling on the phone.",
			"category": "social",
			"tags": [],
		}, "open_chat"],
		[{
			"id": "qa_library_audio",
			"title": "Library Seat",
			"description": "The public library reading room is quiet except for books and keyboards.",
			"category": "social",
			"background": "library",
			"tags": [],
		}, "library"],
		[{
			"id": "qa_suneung_audio",
			"title": "CSAT Morning",
			"description": "The exam hall corridor goes quiet before the test begins.",
			"category": "life",
			"tags": [],
		}, "school"],
		[{
			"id": "qa_community_center_audio",
			"title": "Community Center",
			"description": "He pulls a queue ticket at the district office counter.",
			"category": "life",
			"tags": [],
		}, "public_office"],
		[{
			"id": "qa_jjimjilbang_audio",
			"title": "Jjimjilbang",
			"description": "The Korean sauna room hums under warm light.",
			"category": "life",
			"tags": [],
		}, "jjimjilbang"],
		[{
			"id": "qa_military_gate_audio",
			"title": "Reserve Duty",
			"description": "The reserve forces training notice points him toward the gate.",
			"category": "military",
			"tags": [],
		}, "military_gate"],
	]
	for case in ambience_cases:
		var actual := BGMPlayer._pick_ambience(case[0])
		if actual != str(case[1]):
			_fail("inferred ambience mismatch: expected %s got %s" % [case[1], actual])
			return

	# 번역 본문은 장소 계약이 아니다. 화면 렌더러가 고른 동일 배경 ID가
	# 주어지면 한국어/영어 문구가 달라도 같은 공간음이어야 한다.
	var localized_background_cases := [
		[{
			"id": "qa_localized_meal_ko",
			"title": "첫 끼니",
			"description": "비 오는 밤, 편의점에 들어갔다.",
			"tags": ["night"],
		}, "convenience_night", "convenience"],
		[{
			"id": "qa_localized_meal_en",
			"title": "First Meal",
			"description": "He steps into the store after midnight.",
			"tags": ["night"],
		}, "convenience_night", "convenience"],
		[{
			"id": "qa_localized_call_ko",
			"title": "카페에서 걸려온 전화",
			"description": "그날의 카페를 떠올리며 전화를 받았다.",
			"tags": [],
		}, "goshiwon_room", "room"],
		[{
			"id": "qa_localized_call_en",
			"title": "An Incoming Call",
			"description": "The unknown number lights the phone.",
			"tags": [],
		}, "goshiwon_room", "room"],
		[{
			"id": "qa_localized_gangnam_ko",
			"title": "처음 혼자 간 강남",
			"description": "지하철에서 내려 건물 사이를 걸었다.",
			"tags": [],
		}, "gangnam_day", "street"],
		[{
			"id": "qa_localized_gangnam_en",
			"title": "First Time in Gangnam Alone",
			"description": "He walks between the towers.",
			"tags": [],
		}, "gangnam_day", "street"],
	]
	for case in localized_background_cases:
		var actual := BGMPlayer._pick_ambience(case[0], str(case[1]))
		if actual != str(case[2]):
			_fail("rendered-background ambience mismatch: %s expected %s got %s" % [
				case[0].get("id", ""), case[2], actual])
			return

	if not _check_mood_save_scope():
		return
	print("BGM_CONTINUITY_OK mode=%s key=%s ambience=%s" % [
		BGMPlayer._music_mode, BGMPlayer._current_key, BGMPlayer._current_ambience_key])
	BGMPlayer.stop()
	await AudioManager.drain_pending_timers_for_exit()
	# The full fixture also plays wedding and queue SFX through the one-shot pool.
	for raw_player in AudioManager._pool:
		if raw_player is AudioStreamPlayer:
			(raw_player as AudioStreamPlayer).stop()
			(raw_player as AudioStreamPlayer).stream = null
	# Cross both audio mix boundaries that observe and release stopped playback.
	var since_mix := maxf(0.0, AudioServer.get_time_since_last_mix())
	var next_mix := maxf(0.0, AudioServer.get_time_to_next_mix())
	await get_tree().create_timer(clampf(since_mix + 2.0 * next_mix + 0.025, 0.025, 0.25)).timeout
	await get_tree().process_frame
	get_tree().quit(0)

func _capture_wedding_audio() -> void:
	var output := OS.get_environment("GANGNAM_WEDDING_AUDIO_OUT")
	var qa := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
	var boot := get_tree().get_script() as Script
	var directory := DirAccess.open(output) if output.is_absolute_path() else null
	if boot == null or boot.resource_path != "res://tools/StoryNameplateBootstrap.gd" \
			or qa.is_empty() or OS.get_user_data_dir().get_file() != qa \
			or directory == null or not directory.get_files().is_empty() \
			or not directory.get_directories().is_empty() \
			or AudioServer.get_speaker_mode() != AudioServer.SPEAKER_MODE_STEREO:
		_fail("wedding audio requires isolated QA, fresh output and stereo Master")
		return
	AudioManager.bgm_volume = 0.25
	OS.low_processor_usage_mode = false
	var master := AudioServer.get_bus_index("Master")
	if master < 0:
		_fail("wedding audio Master bus is unavailable")
		return
	var failures: Array[String] = []
	for boundary in [["fast_stress", 0.50], ["settled_month", 1.35]]:
		GameState.start_new_game("WeddingAudioFixture")
		GameState.turn = 200
		GameState.year = 2030
		GameState.age = 37
		GameState.month = 2
		GameState.week_of_month = 4
		GameState.housing = "oneroom"
		GameState.flags["prologue_done"] = true
		GameState.flags["daeun_married"] = true
		GameState.story_return_scene = "res://scenes/MainGame.tscn"
		BGMPlayer.stop()
		var record := AudioEffectRecord.new()
		var effect_index := AudioServer.get_bus_effect_count(master)
		AudioServer.add_bus_effect(master, record)
		record.set_recording_active(true)
		var result := await _capture_wedding_boundary(str(boundary[0]), float(boundary[1]))
		record.set_recording_active(false)
		var wav := record.get_recording()
		AudioServer.remove_bus_effect(master, effect_index)
		var nonzero := false
		if wav != null:
			for sample_byte in wav.get_data():
				if sample_byte != 0:
					nonzero = true
					break
		if not nonzero or wav.get_length() < 4.0 \
				or wav.save_to_wav(output.path_join(str(boundary[0]) + "_master.wav")) != OK:
			failures.append("Master capture failed: " + str(boundary[0]))
		if not result:
			failures.append("wedding audio boundary did not settle: " + str(boundary[0]))
	BGMPlayer.stop()
	await AudioManager.drain_pending_timers_for_exit()
	for owner in [BGMPlayer, AudioManager]:
		for child in owner.get_children():
			if child is AudioStreamPlayer:
				(child as AudioStreamPlayer).stop()
				(child as AudioStreamPlayer).stream = null
	await get_tree().create_timer(0.12).timeout
	if not failures.is_empty():
		_fail("; ".join(failures))
		return
	print("WEDDING_AUDIO_CAPTURE_OK cases=2 real_story=1 month_audio_calls=1 " \
		+ "actual_summary_ui=0 driver=" + AudioServer.get_driver_name())
	get_tree().quit(0)

func _capture_wedding_boundary(label: String, month_pause: float) -> bool:
	var packed: PackedScene = load("res://scenes/StoryMode.tscn")
	GameState.pending_story_queue = ["arc_daeun_wedding_aisle"]
	var story := packed.instantiate() as Control
	# Keep the real StoryMode closure and audio calls without replacing this
	# recorder node with MainGame. The intervening UI is not reproduced here.
	story.set_meta("_screenshot_qa_static_surface", true)
	add_child(story)
	if str((story.get("_current") as Dictionary).get("id", "")) != "arc_daeun_wedding_aisle":
		return false
	await get_tree().create_timer(1.5).timeout
	if BGMPlayer._current_key != "wedding_processional" \
			or BGMPlayer._current_ambience_key != "wedding_hall" \
			or BGMPlayer._current_human_ambience_key != "wedding":
		return false
	_wedding_audio_snapshot(label, "hall")
	for _step in range(60):
		if bool(story.get("_transitioning")):
			break
		if bool(story.get("_showing_choices")):
			story.call("_on_choice", 0)
		else:
			story.call("_on_advance")
		await get_tree().create_timer(0.095).timeout
	if not bool(story.get("_transitioning")) \
			or not GameState.flags.get("arc_daeun_wedding_day_seen", false):
		return false
	_wedding_audio_snapshot(label, "hall_closed")
	story.queue_free()
	await get_tree().create_timer(month_pause).timeout
	GameState.advance_calendar()
	if GameState.turn != 201 or GameState.week_of_month != 1:
		return false
	# The monthly confirmation calls MainGame._begin_month(), whose two
	# audio calls are exercised in order here before the separate story root.
	BGMPlayer.enter_ambient_bed(0.9)
	BGMPlayer.update_idle_ambience()
	GameState.pending_story_queue = ["arc_daeun_wedding_night"]
	GameState.story_return_scene = "res://scenes/MainGame.tscn"
	story = packed.instantiate() as Control
	add_child(story)
	if str((story.get("_current") as Dictionary).get("id", "")) != "arc_daeun_wedding_night":
		return false
	_wedding_audio_snapshot(label, "home_entry")
	var all_home_samples_clean := _wedding_home_audio_clean()
	var home_seconds := 0.0
	for interval in [0.30, 0.25, 0.20, 1.80]:
		await get_tree().create_timer(interval).timeout
		home_seconds += interval
		_wedding_audio_snapshot(label, "home_after_%.2f" % home_seconds)
		all_home_samples_clean = _wedding_home_audio_clean() and all_home_samples_clean
	var settled := BGMPlayer._ambience_player.playing and BGMPlayer._player_a.playing \
		and not BGMPlayer._player_b.playing
	story.queue_free()
	await get_tree().process_frame
	return all_home_samples_clean and settled

func _wedding_home_audio_clean() -> bool:
	return BGMPlayer._current_ambience_key == "apartment" and BGMPlayer._current_key == "intimate" \
		and not _wedding_track_playing("wedding_processional") \
		and not BGMPlayer._human_ambience_player.playing and not BGMPlayer._season_player.playing

func _wedding_track_playing(key: String) -> bool:
	var stream := BGMPlayer._load_track(key)
	return (BGMPlayer._player_a.playing and BGMPlayer._player_a.stream == stream) \
		or (BGMPlayer._player_b.playing and BGMPlayer._player_b.stream == stream)

func _wedding_audio_snapshot(label: String, stage: String) -> void:
	var players: Dictionary = {}
	for field in ["_player_a", "_player_b", "_ambience_player", "_human_ambience_player", "_season_player"]:
		var player := BGMPlayer.get(field) as AudioStreamPlayer
		players[field] = {"playing": player.playing, "db": player.volume_db,
			"position": player.get_playback_position() if player.playing else 0.0}
	var sfx: Array[String] = []
	for raw in AudioManager._pool:
		if raw.playing and raw.stream != null:
			sfx.append(raw.stream.resource_path)
	print("WEDDING_AUDIO_BOUNDARY " + JSON.stringify({"fixture": label, "stage": stage,
		"msec": Time.get_ticks_msec(), "players": players, "sfx": sfx,
		"score": BGMPlayer._current_key, "processional_playing": _wedding_track_playing("wedding_processional"),
		"room": BGMPlayer._current_ambience_key, "human": BGMPlayer._current_human_ambience_key,
		"season": BGMPlayer._current_season_key,
		"winter_playing": BGMPlayer._season_player.playing \
			and BGMPlayer._season_player.stream == BGMPlayer._load_ambience("winter")}))

func _check_retiring_human_ambience() -> bool:
	var wedding: Dictionary = DataRegistry.find_event("arc_daeun_wedding_aisle")
	var home: Dictionary = DataRegistry.find_event("arc_daeun_wedding_night")
	if wedding.is_empty() or home.is_empty() or home.get("direction", {}).get("amb") != "duck":
		_fail("wedding-to-home ambience fixtures are missing")
		return false
	var failures: Array[String] = []
	var original_volume: float = BGMPlayer.volume
	for operation in ["duck", "restore", "moral", "immediate_moral", "volume", "mute", "replacement"]:
		BGMPlayer.restore_ambience()
		BGMPlayer.update_event_ambience(wedding)
		await get_tree().create_timer(0.12).timeout
		if BGMPlayer._current_human_ambience_key != "wedding" or not BGMPlayer._human_ambience_player.playing:
			_fail("wedding human layer did not start before %s" % operation)
			return false
		var wedding_stream: AudioStream = BGMPlayer._human_ambience_player.stream
		if operation == "restore":
			BGMPlayer.duck_ambience()
		# Exercise the generic retirement path independently from the newlywed
		# contract, which now cuts the inherited crowd at this location.
		BGMPlayer.set_ambience("apartment")
		if BGMPlayer._current_ambience_key != "apartment" or not BGMPlayer._current_human_ambience_key.is_empty():
			_fail("newlywed home resolved to the wrong room or human cue")
			return false
		match operation:
			"duck": BGMPlayer.duck_ambience()
			"restore": BGMPlayer.restore_ambience()
			"moral": BGMPlayer._apply_moral_human_mix(false)
			"immediate_moral": BGMPlayer._apply_moral_human_mix(true)
			"volume":
				await get_tree().create_timer(0.30).timeout
				var fade_db: float = BGMPlayer._human_ambience_player.volume_db
				BGMPlayer.apply_volume(0.8)
				if BGMPlayer._human_ambience_player.volume_db > fade_db:
					failures.append("volume revived retiring human layer")
			"mute":
				BGMPlayer.apply_volume(0.0)
				if BGMPlayer._human_ambience_player.playing:
					failures.append("mute did not stop the retiring human layer immediately")
				BGMPlayer.apply_volume(original_volume)
			"replacement": BGMPlayer.set_ambience("cafe")
		await get_tree().create_timer(0.65).timeout
		if operation == "replacement":
			if BGMPlayer._current_human_ambience_key != "cafe" \
					or BGMPlayer._human_ambience_player.stream == wedding_stream \
					or not BGMPlayer._human_ambience_player.playing:
				failures.append("retirement interrupted a new valid human layer")
		elif BGMPlayer._human_ambience_player.playing:
			failures.append("%s left the wedding human layer playing at home" % operation)
	BGMPlayer.apply_volume(original_volume)
	if not failures.is_empty():
		_fail("; ".join(failures))
		return false
	return true


func _check_daeun_newlywed_room_tone() -> bool:
	BGMPlayer.enter_ambient_bed(0.0)
	var room_stream: AudioStream = BGMPlayer._load_ambience("apartment")
	var fridge_stream: AudioStream = BGMPlayer._load_ambience("oneroom")
	if room_stream == null or room_stream == fridge_stream:
		_fail("newlywed dry room and refrigerator bed are not distinct")
		return false
	var ambience_pos := 0.0
	var music_pos := 0.0
	for event_id in ["arc_daeun_wedding_night", "arc_daeun_wedding_night_tea",
			"arc_daeun_wedding_night_honest", "arc_daeun_wedding_night_choice"]:
		var ev: Dictionary = DataRegistry.find_event(event_id)
		if ev.is_empty() or ev.get("direction", {}).get("amb") != "duck":
			_fail("newlywed room fixture lost its authored direction: %s" % event_id)
			return false
		BGMPlayer.restore_ambience()
		BGMPlayer.update_event_ambience(ev)
		BGMPlayer.begin_story_event(ev)
		BGMPlayer.duck_ambience()
		BGMPlayer.play_scene_paragraph_music(ev, "", 0)
		# The prior fixture ends on an active cafe layer; give its normal
		# 0.55-second retirement time at entry, then check all chain links.
		await get_tree().create_timer(0.65 if ambience_pos == 0.0 else 0.18).timeout
		if BGMPlayer._current_ambience_key != "apartment" \
				or BGMPlayer._ambience_player.stream != room_stream \
				or not BGMPlayer._ambience_player.playing \
				or BGMPlayer._season_player.playing \
				or BGMPlayer._human_ambience_player.playing \
				or BGMPlayer._current_key != "intimate" \
				or not BGMPlayer._player_a.playing:
			_fail("newlywed scene audio %s: ambience=%s matching_stream=%s room=%s season=%s human=%s music=%s playing=%s" % [
				event_id, BGMPlayer._current_ambience_key, BGMPlayer._ambience_player.stream == room_stream,
				BGMPlayer._ambience_player.playing, BGMPlayer._season_player.playing,
				BGMPlayer._human_ambience_player.playing, BGMPlayer._current_key, BGMPlayer._player_a.playing])
			return false
		if BGMPlayer._ambience_player.get_playback_position() + 0.05 < ambience_pos \
				or BGMPlayer._player_a.get_playback_position() + 0.05 < music_pos:
			_fail("newlywed room tone or score restarted: %s" % event_id)
			return false
		ambience_pos = BGMPlayer._ambience_player.get_playback_position()
		music_pos = BGMPlayer._player_a.get_playback_position()
		var result_cg := str(ev.get("result_cg", ""))
		if not result_cg.is_empty():
			BGMPlayer.update_event_ambience(ev, result_cg)
			if BGMPlayer._ambience_player.stream != room_stream \
					or BGMPlayer._ambience_player.get_playback_position() + 0.05 < ambience_pos:
				_fail("newlywed morning CG replaced or restarted the dry room tone")
				return false
	BGMPlayer.restore_ambience()
	return true


func _check_mother_call_home_audio() -> bool:
	var saved_housing: String = GameState.housing
	var saved_month: int = GameState.month
	var event: Dictionary = DataRegistry.find_event("arc_father_03_hospital")
	var stream: AudioStream = BGMPlayer._load_ambience("apartment")
	if event.is_empty() or stream == null or stream == BGMPlayer._load_ambience("room") \
			or stream == BGMPlayer._load_ambience("oneroom"):
		_fail("mother call must own a distinct neutral room recording")
		return false
	GameState.month = 11
	for housing in ["gosiwon", "oneroom", "apartment"]:
		GameState.housing = housing
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.set_ambience("room")
		BGMPlayer.set_season_ambience("winter")
		if not BGMPlayer._human_ambience_player.playing or not BGMPlayer._season_player.playing:
			_fail("mother call fixture failed to seed old neighboring and winter sounds")
			return false
		BGMPlayer.update_event_ambience(event)
		BGMPlayer.begin_story_event(event)
		BGMPlayer.play_scene_paragraph_music(event, "", 0)
		if BGMPlayer._current_ambience_key != "apartment" \
				or BGMPlayer._ambience_player.stream != stream \
				or not BGMPlayer._ambience_player.playing \
				or not BGMPlayer._current_human_ambience_key.is_empty() \
				or BGMPlayer._human_ambience_player.playing \
				or not BGMPlayer._current_season_key.is_empty() \
				or BGMPlayer._season_player.playing \
				or not BGMPlayer._current_key.is_empty():
			_fail("mother call carried a wrong room, voice, weather or score: " + housing)
			return false
	await get_tree().create_timer(0.65).timeout
	if BGMPlayer._ambience_player.stream != stream or not BGMPlayer._ambience_player.playing \
			or BGMPlayer._human_ambience_player.playing or BGMPlayer._season_player.playing:
		_fail("mother call room tone did not survive the previous fade")
		return false
	GameState.housing = saved_housing
	GameState.month = saved_month
	return true


func _check_mother_table_audio() -> bool:
	var saved_month: int = GameState.month
	GameState.month = 7
	BGMPlayer.enter_ambient_bed(0.0)
	var table: Dictionary = DataRegistry.find_event("arc_daeun_hometown_table_decision")
	var bus_cg := "cg_romance_hometown_night_bus_daeun"
	var home_stream := BGMPlayer._load_ambience("family_home")
	var bus_stream := BGMPlayer._load_ambience("night_bus")
	BGMPlayer.set_ambience("room")
	BGMPlayer.set_season_ambience("summer")
	BGMPlayer.update_event_ambience(table)
	BGMPlayer.duck_ambience()
	BGMPlayer.begin_story_event(table)
	BGMPlayer.play_scene_paragraph_music(table, "", 0)
	await get_tree().create_timer(0.65).timeout
	if table.is_empty() or home_stream == null or home_stream == bus_stream \
			or BGMPlayer._ambience_player.stream != home_stream \
			or BGMPlayer._season_player.playing or BGMPlayer._human_ambience_player.playing \
			or BGMPlayer._current_key != "intimate" or not BGMPlayer._player_a.playing:
		_fail("mother's table did not retain only its own room tone and score")
		return false
	var score_pos: float = BGMPlayer._player_a.get_playback_position()
	BGMPlayer.update_event_ambience(table, bus_cg)
	await get_tree().process_frame
	if bus_stream == null or BGMPlayer._ambience_player.stream != bus_stream \
			or not BGMPlayer._ambience_player.playing or BGMPlayer._season_player.playing \
			or BGMPlayer._current_key != "intimate" \
			or BGMPlayer._player_a.get_playback_position() + 0.05 < score_pos:
		_fail("mother's table bus CG did not take over ambience without restarting music")
		return false
	BGMPlayer.restore_ambience()
	GameState.month = saved_month
	return true


func _play_test_mood(event_id: String, paragraph: int = 1) -> void:
	var event: Dictionary = DataRegistry.find_event(event_id)
	BGMPlayer.begin_story_event(event)
	BGMPlayer.play_scene_paragraph_music(event, "", paragraph)


func _check_mood_save_scope() -> bool:
	BGMPlayer.start_menu()
	GameState.start_new_game()
	GameState.turn = 6
	_play_test_mood("arc_intro_03_sns")
	BGMPlayer.enter_ambient_bed(0.0)
	_play_test_mood("arc_intro_01_meal")
	var saved: Dictionary = GameState.serialize().duplicate(true)
	BGMPlayer.start_menu()
	GameState.start_new_game()
	GameState.turn = 6
	_play_test_mood("arc_intro_03_sns")
	if BGMPlayer._current_key != "ambition":
		_fail("a new game inherited another game's exhausted mood score budget")
		return false
	BGMPlayer.start_menu()
	GameState.load_from_dict(saved)
	SaveManager.load_completed.emit(true, 1)
	_play_test_mood("arc_intro_01_meal")
	if BGMPlayer._current_key != "survival":
		_fail("restoring the last admitted scene at the limit lost its score")
		return false
	BGMPlayer.enter_ambient_bed(0.0)
	_play_test_mood("arc_father_quiet_call")
	if not BGMPlayer._current_key.is_empty():
		_fail("loading the same month admitted a third mood score")
		return false
	var flags_before: Dictionary = GameState.flags.duplicate(true)
	if not BGMPlayer.begin_gallery_replay({"turn": 6, "housing": "gosiwon", "moral_tint": 0}):
		_fail("gallery fixture could not start")
		return false
	_play_test_mood("arc_intro_03_sns")
	if BGMPlayer._current_key != "ambition" or GameState.flags != flags_before:
		_fail("gallery mood music borrowed or changed the live game's budget")
		return false
	BGMPlayer.end_gallery_replay()
	_play_test_mood("arc_father_quiet_call")
	if not BGMPlayer._current_key.is_empty():
		_fail("the last gallery track crossed back into the capped live month")
		return false
	_play_test_mood("arc_intro_04_hyunsu", 2)
	if BGMPlayer._current_key != "hyunsu":
		_fail("monthly mood limit silenced a character theme")
		return false
	GameState.turn = 9
	BGMPlayer.enter_ambient_bed(0.0)
	_play_test_mood("arc_father_quiet_call")
	if BGMPlayer._current_key != "family":
		_fail("next month failed to admit its first mood score")
		return false
	return true


func _check_sting_calendar() -> bool:
	var old_turn: int = int(GameState.turn)
	GameState.turn = 4
	AudioManager.play_direction_sting("cold", "qa_first")
	AudioManager.play_direction_sting("reveal", "qa_second")
	var suppressed := AudioManager._last_direction_sting_token == "qa_first:cold"
	GameState.turn = 5
	var bedside := "arc_father_passing_hospital_room"
	AudioManager.begin_story_audio_event(bedside, false)
	AudioManager.play_scene_paragraph_cues(bedside, "", 1)
	var gallery_isolated := int(GameState.flags.get("last_story_sting_month", -1)) == 0
	AudioManager.begin_story_audio_event(bedside)
	AudioManager.play_scene_paragraph_cues(bedside, "", 1)
	AudioManager.play_direction_sting("cold", "qa_after_bedside")
	var next_month := (AudioManager._last_direction_sting_token == bedside + ":loss"
			and int(GameState.flags.get("last_story_sting_month", -1)) == 1)
	GameState.turn = old_turn
	GameState.flags.erase("last_story_sting_month")
	if not (suppressed and gallery_isolated and next_month):
		_fail("direction sting replay or calendar budget drifted")
		return false
	for actor in ["daeun", "jiyeon"]:
		var event: Dictionary = DataRegistry.find_event("arc_%s_first_kiss" % actor)
		var music: Dictionary = BGMPlayer.scene_audio_contract(str(event.get("id", ""))).get("music", {})
		if music.get("key") != "first_kiss":
			_fail("first-kiss motif missing for " + actor)
			return false
	return true


func _check_shared_story_score() -> bool:
	var sns: Dictionary = DataRegistry.find_event("arc_intro_03_sns")
	var cafe: Dictionary = DataRegistry.find_event("cafe_00")
	var quiet: Dictionary = DataRegistry.find_event("arc_temptation_01")
	var uncued := {"id": "qa_unscored_bridge"}
	BGMPlayer.begin_story_event(sns)
	BGMPlayer.play_scene_paragraph_music(sns, "", 1)
	await get_tree().create_timer(0.25).timeout
	if BGMPlayer._current_key != "ambition" or not BGMPlayer._player_a.playing:
		_fail("February SNS did not start its authored ambition cue")
		return false
	var playback_id := BGMPlayer._player_a.get_stream_playback().get_instance_id()
	var position := BGMPlayer._player_a.get_playback_position()
	BGMPlayer.start()
	BGMPlayer.update_context()
	BGMPlayer.begin_story_event(uncued)
	BGMPlayer.begin_story_event(cafe)
	await get_tree().create_timer(0.85).timeout
	BGMPlayer.play_scene_paragraph_music(cafe, "", 1)
	if BGMPlayer._current_key != "ambition" or not BGMPlayer._player_a.playing \
			or BGMPlayer._player_a.get_stream_playback().get_instance_id() != playback_id \
			or BGMPlayer._player_a.get_playback_position() <= position:
		_fail("SNS score lost its live playback across the hub, an uncued scene, or the cafe cue")
		return false

	# A fast reader reaches the next music cue while the explicit silence is still fading.
	BGMPlayer.begin_story_event(quiet)
	await get_tree().create_timer(0.08).timeout
	BGMPlayer.begin_story_event(cafe)
	BGMPlayer.play_scene_paragraph_music(cafe, "", 1)
	await get_tree().create_timer(0.65).timeout
	if BGMPlayer._current_key != "ambition" or not BGMPlayer._player_a.playing:
		_fail("a stale silence fade stopped the next explicitly cued track")
		return false
	BGMPlayer.begin_story_event(quiet)
	await get_tree().create_timer(0.65).timeout
	if not BGMPlayer._current_key.is_empty() or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("Easy Money inherited the previous score over its explicit silence")
		return false

	var original_turn: int = GameState.turn
	GameState.turn = 48
	BGMPlayer.begin_story_event(cafe)
	BGMPlayer.play_scene_paragraph_music(cafe, "", 1)
	GameState.turn = 49
	BGMPlayer.begin_story_event(uncued)
	await get_tree().create_timer(0.65).timeout
	GameState.turn = original_turn
	if not BGMPlayer._current_key.is_empty() or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		_fail("the next chapter inherited music without its own cue")
		return false

	var return_scene: Dictionary = DataRegistry.find_event("arc_daeun_wedding_night")
	BGMPlayer.enter_activity_ambience("office")
	BGMPlayer.leave_activity_ambience("office", true)
	BGMPlayer.begin_story_event(return_scene)
	BGMPlayer.update_event_ambience(return_scene, "", "apartment")
	BGMPlayer.play_scene_paragraph_music(return_scene, "", 0)
	if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing or BGMPlayer._current_ambience_key.is_empty():
		_fail("first story paragraph after an activity lost its room tone or started the score early")
		return false
	BGMPlayer.play_scene_paragraph_music(return_scene, "", 1)
	if BGMPlayer._current_key != "intimate" or not BGMPlayer._player_a.playing:
		_fail("the return from an activity lost the delayed authored cue")
		return false
	BGMPlayer.enter_ambient_bed(0.0)
	BGMPlayer.begin_story_event(uncued)
	BGMPlayer.begin_story_event(return_scene)
	BGMPlayer.play_scene_paragraph_music(return_scene, "", 0)
	if BGMPlayer._current_key != "intimate":
		_fail("a later independent visit inherited the activity-return delay")
		return false
	BGMPlayer.enter_ambient_bed(0.0)
	return true


func _fail(msg: String) -> void:
	push_error("BGM_CONTINUITY_FAIL " + msg)
	get_tree().quit(1)

func _check_jiyeon_crash_audio() -> bool:
	var event: Dictionary = DataRegistry.find_event("arc_jiyeon_01_crash")
	if event.is_empty():
		_fail("M03 crash audio fixture is missing")
		return false
	var cg_id := str(event.get("cg", ""))
	BGMPlayer.enter_ambient_bed(0.0)
	BGMPlayer.set_ambience("rain")
	if BGMPlayer._current_human_ambience_key != "street" \
			or not BGMPlayer._human_ambience_player.playing:
		_fail("M03 crash test did not start with the shared rain street-crowd layer")
		return false
	BGMPlayer.update_event_ambience(event, cg_id)
	BGMPlayer.begin_story_event(event, cg_id)
	BGMPlayer.play_scene_paragraph_music(event, cg_id, 0)
	await get_tree().process_frame
	if BGMPlayer._current_ambience_key != "rain" or not BGMPlayer._ambience_player.playing \
			or not BGMPlayer._current_human_ambience_key.is_empty() \
			or BGMPlayer._human_ambience_player.playing \
			or not BGMPlayer._current_key.is_empty():
		_fail("M03 approach must have rain, without the street crowd or score")
		return false
	var cues: Dictionary = BGMPlayer.scene_audio_contract(str(event.id), cg_id).get("paragraph_cues", {})
	if cues.get("0") != [{"sfx": "traffic_pass", "volume_db": -6.0}] \
			or cues.get("1") != [{"sfx": "bicycle_impact", "volume_db": -3.0}]:
		_fail("M03 traffic and impact cues no longer match their authored paragraphs")
		return false
	BGMPlayer.play_scene_paragraph_music(event, cg_id, 1)
	await get_tree().create_timer(0.18).timeout
	if BGMPlayer._current_key != "jiyeon" or not (BGMPlayer._player_a.playing or BGMPlayer._player_b.playing):
		_fail("M03 Jiyeon theme did not start on the impact paragraph")
		return false
	var rain_pos := BGMPlayer._ambience_player.get_playback_position()
	BGMPlayer.update_event_ambience(event, cg_id)
	if BGMPlayer._ambience_player.get_playback_position() + 0.05 < rain_pos \
			or BGMPlayer._human_ambience_player.playing:
		_fail("M03 surface update restarted rain or restored the crowd")
		return false
	return true

func _check_presentation_home_contract() -> bool:
	var original_housing := GameState.housing
	var original_flags := GameState.flags.duplicate(true)
	var original_state := JSON.stringify(GameState.serialize())

	# 제안/약혼만으로는 실제 신혼집을 앞당기지 않는다.
	GameState.flags = {
		"daeun_married": true,
		"arc_daeun_proposal_seen": true,
	}
	if GameState.uses_daeun_shared_home_presentation() \
			or not GameState.get_presentation_home_background_id().is_empty() \
			or ImageRegistry.resolve_contextual_background_id("current_housing") \
			!= "goshiwon_room" \
			or GameState.get_presentation_home_ambience_housing_id() != "gosiwon" \
			or BGMPlayer._resolve_dynamic_ambience_key("current_housing") != "room":
		_fail("proposal-only state entered Daeun's shared-home presentation")
		return false

	# 실제 결혼 뒤에만 같은 파생 사실을 배경과 생활음이 함께 읽는다.
	GameState.flags = {"arc_daeun_wedding_day_seen": true}
	var economic_before := _presentation_home_economic_bytes()
	if not GameState.uses_daeun_shared_home_presentation() \
			or GameState.get_presentation_home_background_id() \
			!= "daeun_newlywed_home" \
			or ImageRegistry.resolve_contextual_background_id("current_housing") \
			!= "daeun_newlywed_home" \
			or GameState.get_presentation_home_ambience_housing_id() != "oneroom" \
			or BGMPlayer._active_housing_id() != "oneroom" \
			or BGMPlayer._resolve_dynamic_ambience_key("current_housing") != "oneroom":
		_fail("completed Daeun wedding did not resolve one shared presentation home")
		return false
	if _presentation_home_economic_bytes() != economic_before:
		_fail("presentation-home resolution mutated economic state")
		return false

	# raw apartment를 가진 경로도 표현 전환 때문에 월세·자산·소유 상태를 바꾸지 않는다.
	GameState.housing = "apartment"
	economic_before = _presentation_home_economic_bytes()
	ImageRegistry.resolve_contextual_background_id("current_housing")
	BGMPlayer._resolve_dynamic_ambience_key("current_housing")
	if _presentation_home_economic_bytes() != economic_before \
			or GameState.housing != "apartment" \
			or ImageRegistry.resolve_contextual_background_id("current_housing") \
			!= "daeun_newlywed_home":
		_fail("Daeun presentation home rewrote apartment economics")
		return false

	# 이혼하면 기존 경제 계약에 맞는 배경과 생활음으로 돌아간다.
	GameState.housing = "gosiwon"
	GameState.flags = {
		"arc_daeun_wedding_day_seen": true,
		"daeun_divorced": true,
	}
	if GameState.uses_daeun_shared_home_presentation() \
			or ImageRegistry.resolve_contextual_background_id("current_housing") \
			!= "goshiwon_room" \
			or BGMPlayer._resolve_dynamic_ambience_key("current_housing") != "room":
		_fail("Daeun divorce kept the shared-home presentation active")
		return false
	# 지연과도 결혼식 전에는 따로 산다. 신혼집은 지연 명의로 얻은 서울 집이다.
	GameState.flags = {"jiyeon_romance_started": true, "arc_jiyeon_wedding_guest_list_seen": true}
	if GameState.uses_shared_home_presentation() \
			or ImageRegistry.resolve_contextual_background_id("current_housing") != "goshiwon_room" \
			or BGMPlayer._resolve_dynamic_ambience_key("current_housing") != "room":
		_fail("Jiyeon moved in before the wedding")
		return false
	GameState.flags["arc_jiyeon_wedding_gap_seen"] = true
	GameState.flags["arc_jiyeon_wedding_night_seen"] = true
	economic_before = _presentation_home_economic_bytes()
	if GameState.uses_daeun_shared_home_presentation() \
			or not GameState.uses_jiyeon_shared_home_presentation() \
			or ImageRegistry.resolve_contextual_background_id("current_housing") != "jiyeon_newlywed_home" \
			or BGMPlayer._active_housing_id() != "apartment" \
			or BGMPlayer._resolve_dynamic_ambience_key("current_housing") != "apartment" \
			or _presentation_home_economic_bytes() != economic_before:
		_fail("Jiyeon's apartment was missing or changed Minjun's lease")
		return false
	if not BGMPlayer.begin_gallery_replay({"turn": 36, "housing": "gosiwon", "moral_tint": 0.0}):
		_fail("Jiyeon route could not replay the old room")
		return false
	var old_room := BGMPlayer._resolve_dynamic_ambience_key("current_housing")
	BGMPlayer.end_gallery_replay()
	if old_room != "room" or BGMPlayer._resolve_dynamic_ambience_key("current_housing") != "apartment":
		_fail("gallery and current housing did not keep separate room tones")
		return false
	GameState.flags["jiyeon_left"] = true
	if GameState.uses_shared_home_presentation() \
			or ImageRegistry.resolve_contextual_background_id("current_housing") != "goshiwon_room" \
			or BGMPlayer._resolve_dynamic_ambience_key("current_housing") != "room":
		_fail("Jiyeon's apartment persisted after separation")
		return false

	# 갤러리는 저장 당시 raw housing을 계속 고정한다.
	GameState.flags = {"arc_daeun_wedding_day_seen": true}
	if not BGMPlayer.begin_gallery_replay({
		"turn": 240,
		"housing": "gangnam",
		"moral_tint": 0.0,
	}):
		_fail("valid gallery housing snapshot was rejected")
		return false
	if BGMPlayer._active_housing_id() != "gangnam":
		_fail("gallery snapshot borrowed the live Daeun presentation home")
		return false
	BGMPlayer.end_gallery_replay()
	if BGMPlayer._active_housing_id() != "oneroom":
		_fail("live Daeun presentation home did not resume after gallery replay")
		return false

	GameState.housing = original_housing
	GameState.flags = original_flags
	if JSON.stringify(GameState.serialize()) != original_state:
		_fail("presentation-home contract did not restore its test fixture")
		return false
	return true

func _presentation_home_economic_bytes() -> String:
	return JSON.stringify({
		"housing": GameState.housing,
		"housing_expense": GameState.get_housing_expense(),
		"fixed_expense": GameState.fixed_expense,
		"money": GameState.money,
		"monthly_income": GameState.monthly_income,
		"loans": GameState.loans,
		"portfolio": GameState.portfolio,
		"inventory": GameState.inventory,
		"market_prices": GameState.market_prices,
		"price_history": GameState.price_history,
		"total_assets": GameState.get_total_asset_value(),
	})

func _sfx_stream_playing(sound_id: String) -> bool:
	var expected: AudioStream = AudioManager._sounds.get(sound_id)
	if expected == null:
		return false
	for player: AudioStreamPlayer in AudioManager._pool:
		if player.playing and player.stream == expected:
			return true
	return false

func _sfx_stream_count(sound_id: String) -> int:
	var expected: AudioStream = AudioManager._sounds.get(sound_id)
	if expected == null:
		return 0
	var count := 0
	for player: AudioStreamPlayer in AudioManager._pool:
		if player.playing and player.stream == expected:
			count += 1
	return count
