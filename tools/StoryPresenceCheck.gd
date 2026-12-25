extends Node
## StoryPresenceCheck - remote dialogue must not read as physical co-presence.

var _story: Node = null
var _original_language := "en"

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_original_language = LocaleManager.language
	GameState.start_new_game()
	GameState.flags["prologue_done"] = true

	LocaleManager.language = "ko"
	DataRegistry.reload()
	if not await _check_narrated_father_memory_ko():
		return
	if not await _check_remote_phone_ko():
		return
	if not await _check_local_message_ko():
		return
	if not await _check_sangchul_casino_message_ko():
		return
	if not await _check_sangchul_casino_internal_ko():
		return
	if not await _check_sangchul_casino_arrival_ko():
		return
	if not await _check_next_door():
		return
	if not await _check_hyunsu_reunion_message_ko():
		return
	if not await _check_hyunsu_reunion_meet_ko():
		return
	if not await _check_hyunsu_dinner_ko():
		return
	if not await _check_memory_inset_ko():
		return
	if not await _check_father_ktx_memory_ko():
		return
	if not await _check_cut_continuity():
		return
	if not await _check_visited_locations():
		return
	if not await _check_journeys():
		return
	if not await _check_mixed_exchange():
		return
	if not await _check_family_table():
		return
	if not await _check_ensemble():
		return
	if not await _check_presale_call():
		return
	if not await _check_in_person_reset():
		return

	LocaleManager.language = "en"
	DataRegistry.reload()
	if not await _check_remote_phone_en():
		return
	if not await _check_night_homes():
		return
	if not await _check_network_bill():
		return

	LocaleManager.language = _original_language
	DataRegistry.reload()
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	print("STORY_PRESENCE_CHECK_OK father_memory=narrated phone=remote message=local casino_invite=remote casino_reply=internal casino_arrival=full hyunsu_message=remote hyunsu_meet=full memory=inset ktx=memory in_person=full en=clean locations=restore journeys=restore ensemble=turns+visits+call_end family_table=reverse+choices+exit mixed=5_locales+log+resume")
	get_tree().quit(0)

func _check_narrated_father_memory_ko() -> bool:
	for event_id in ["story_knee_witness", "story_knee_choice"]:
		_story = await _boot_story(event_id)
		if _story == null:
			return false
		var presentation: Dictionary = _story.get("_current_presentation")
		var frame := _story.get("_portrait_frame") as Control
		var name_panel := _story.get("_name_panel") as Control
		var background := _story.get("_bg_img") as TextureRect
		var cg_id: String = "cg_story_knee_witness" if event_id == "story_knee_witness" \
			else "cg_story_knee_palm"
		if str(presentation.get("nameplate_role", "")) != "hidden":
			return _fail("%s lost its narrated-nameplate contract" % event_id)
		if not is_instance_valid(frame) or frame.visible:
			return _fail("%s drew a standing portrait over the kneeling illustration" % event_id)
		if not bool(_story.get("_current_uses_cg")) or background == null \
				or background.texture == null or background.texture.resource_path != ImageRegistry.get_cg(cg_id):
			return _fail("%s did not render the exact kneeling illustration" % event_id)
		if not is_instance_valid(name_panel) or name_panel.visible:
			return _fail("%s still labels narration as Father's speech" % event_id)
		_story.call("_refresh_story_speaker_language")
		if name_panel.visible:
			return _fail("%s restored Father's nameplate during language refresh" % event_id)
		await _remove_story()
	return true

func _check_remote_phone_ko() -> bool:
	_story = await _boot_story("story_prologue_dad")
	if _story == null:
		return false
	var presentation: Dictionary = _story.get("_current_presentation")
	var frame := _story.get("_portrait_frame") as Control
	var badge := _story.get("_communication_badge") as Control
	var badge_label := _story.get("_communication_label") as Label
	var name_label := _story.get("_name_tag") as Label
	var background := _story.get("_bg_img") as TextureRect
	if str(presentation.get("channel", "")) != "phone":
		return _fail("prologue father channel is not phone")
	if str(presentation.get("scene_location", "")) != "street_rainy_bus_stop_wallet":
		return _fail("prologue father call left the rainy bus stop in its presentation contract")
	var expected_background := ImageRegistry.get_background("street_rainy_bus_stop_wallet")
	if not is_instance_valid(background) or background.texture == null \
			or background.texture.resource_path != expected_background:
		return _fail("prologue father call rendered outside the rainy bus stop")
	if BGMPlayer._current_ambience_key != "rain":
		return _fail("prologue father call lost its rain ambience")
	var tv := load("res://assets/audio/sfx_handset_tv.wav") as AudioStream
	var tv_playing := func(player: AudioStreamPlayer) -> bool: return player.playing and player.stream == tv
	if not AudioManager._pool.any(tv_playing):
		return _fail("first connected call lacks its handset TV")
	if not bool(_story.get("_portrait_remote_inset")):
		return _fail("father portrait still uses in-person full-body placement")
	if not is_instance_valid(frame) or not frame.visible or frame.size.x > 330.0 or frame.size.y > 410.0:
		return _fail("remote father inset geometry is not compact")
	if not is_instance_valid(badge) or not badge.visible or badge_label.text != "통화 중":
		return _fail("Korean voice-call badge is missing")
	var name_panel := _story.get("_name_panel") as Control
	if name_panel.visible or not name_label.text.is_empty():
		return _fail("the mixed opening lines of the call were attributed to one speaker")
	_story.call("_set_auto_mode", false, false, false)
	_story.call("_complete_typing")
	_story.call("_on_advance")
	await get_tree().process_frame
	if int(_story.get("_para_index")) != 1 or not name_panel.visible or name_label.text != "아버지" \
			or not frame.visible or not badge.visible or badge_label.text != "통화 중":
		return _fail("Father's question lost its speaker, remote inset, or connected-call badge")
	if AudioManager._pool.any(tv_playing):
		return _fail("rapid advance left the TV playing over Father's question")
	await _remove_story()
	return true

func _check_local_message_ko() -> bool:
	_story = await _boot_story("arc_father_02_signal")
	if _story == null:
		return false
	var badge := _story.get("_communication_badge") as Control
	var badge_label := _story.get("_communication_label") as Label
	if bool(_story.get("_portrait_remote_inset")):
		return _fail("local player portrait was incorrectly framed as the remote sender")
	if not is_instance_valid(badge) or not badge.visible or badge_label.text != "메시지":
		return _fail("message channel badge is missing")
	await _remove_story()
	return true

func _check_sangchul_casino_message_ko() -> bool:
	GameState.housing = "oneroom"
	_story = await _boot_story("arc_sangchul_casino_invite")
	if _story == null:
		return false
	var presentation: Dictionary = _story.get("_current_presentation")
	var badge_label := _story.get("_communication_label") as Label
	var name_label := _story.get("_name_tag") as Label
	var background := _story.get("_bg_img") as TextureRect
	if str(presentation.get("channel", "")) != "message" \
			or str(presentation.get("scene_location", "")) != "current_housing" \
			or str(presentation.get("remote_location", "")) != "realestate_office" \
			or str(presentation.get("remote_actor", "")) != "sangchul" \
			or str(presentation.get("portrait_role", "")) != "remote":
		return _fail("Sangchul casino invitation lost its remote-message contract")
	if not bool(_story.get("_portrait_remote_inset")) \
			or not is_instance_valid(badge_label) or badge_label.text != "메시지" \
			or not is_instance_valid(name_label) or "메시지" not in name_label.text:
		return _fail("Sangchul casino invitation reads as physical co-presence")
	var expected_background_id := ImageRegistry.infer_background_id({}, GameState.housing)
	var expected_background := ImageRegistry.get_background(expected_background_id)
	if not is_instance_valid(background) or background.texture == null \
			or background.texture.resource_path != expected_background:
		return _fail("Sangchul casino invitation left the player's current home")
	if BGMPlayer._current_ambience_key != "oneroom" or BGMPlayer._music_mode != "ambient":
		return _fail("Sangchul casino invitation exposed the wrong ambience or directive music")
	# The preceding phone scene may still be completing its 0.4 s fade.
	await get_tree().create_timer(0.45).timeout
	if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		return _fail("the preceding cue continued over Sangchul's silent invitation")
	await _remove_story()
	return true

func _check_sangchul_casino_arrival_ko() -> bool:
	_story = await _boot_story("arc_sangchul_casino_arrival")
	if _story == null:
		return false
	var presentation: Dictionary = _story.get("_current_presentation")
	var frame := _story.get("_portrait_frame") as Control
	var badge := _story.get("_communication_badge") as Control
	var background := _story.get("_bg_img") as TextureRect
	var portrait := _story.get("_portrait") as TextureRect
	if str(presentation.get("channel", "")) != "in_person" \
			or str(presentation.get("scene_location", "")) != "jeongseon_casino_exterior" \
			or str(presentation.get("portrait_role", "")) != "present":
		return _fail("Sangchul casino arrival lost its in-person exterior contract")
	if bool(_story.get("_portrait_remote_inset")):
		return _fail("Sangchul casino arrival still reads as a remote message")
	if not is_instance_valid(frame) or not frame.visible:
		return _fail("Sangchul casino arrival did not restore the full portrait")
	if is_instance_valid(badge) and badge.visible:
		return _fail("Sangchul casino arrival still shows a communication badge")
	var expected_background := ImageRegistry.get_background("jeongseon_casino_exterior")
	var expected_portrait := ImageRegistry.get_portrait("sangchul_normal")
	if not is_instance_valid(background) or background.texture == null \
			or background.texture.resource_path != expected_background:
		return _fail("Sangchul casino arrival rendered outside Jeongseon")
	if not is_instance_valid(portrait) or portrait.texture == null \
			or portrait.texture.resource_path != expected_portrait:
		return _fail("Sangchul casino arrival lost Sangchul's physical portrait")
	if BGMPlayer._current_ambience_key != "street" \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		return _fail("Sangchul casino arrival exposed the wrong exterior audio bed")
	await _remove_story()
	return true

func _check_sangchul_casino_internal_ko() -> bool:
	_story = await _boot_story("arc_sangchul_casino_decision")
	if _story == null:
		return false
	var presentation: Dictionary = _story.get("_current_presentation")
	var badge := _story.get("_communication_badge") as Control
	if str(presentation.get("channel", "")) != "internal" \
			or str(presentation.get("scene_location", "")) != "current_housing" \
			or str(presentation.get("portrait_role", "")) != "local":
		return _fail("Sangchul casino reply lost its local internal contract")
	if bool(_story.get("_portrait_remote_inset")):
		return _fail("Sangchul casino reply incorrectly kept the remote inset")
	if is_instance_valid(badge) and badge.visible:
		return _fail("Sangchul casino reply still shows a communication badge")
	if BGMPlayer._current_ambience_key != "oneroom" \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		return _fail("Sangchul casino reply changed the room tone or started directive music")
	await _remove_story()
	return true

func _check_next_door() -> bool:
	# Check a reply on either side of the two men's first conversation.
	# The page number is in the authored text, before font-dependent wrapping.
	var prior_turn: int = GameState.turn
	for sample in [["arc_intro_04_hyunsu", 9, 1, 1, "hyunsu"],
			["arc_intro_04_hyunsu", 9, 1, 2, "player"],
			["arc_hyunsu_night_talk", 12, 1, 1, "player"],
			["arc_hyunsu_night_talk", 12, 1, 2, "hyunsu"]]:
		GameState.turn = sample[1]
		_story = await _boot_story(sample[0])
		if not _story:
			return false
		_story._set_auto_mode(false, false)
		_story._restore_story_result({"pending_result_choice_index": sample[2],
			"source_paragraph_index": sample[3], "source_text_progress": 0.0})
		for lang in ["ko", "en", "ja", "zh-CN", "zh-TW", "ko"]:
			_story._finish_story_scene_transition()
			_story._set_story_language(lang)
			var who := str(ImageRegistry.get_person_info("hyunsu").name)
			if not LocaleManager.ui("강현수 (친구)", "Kang Hyunsu (Friend)").begins_with(who) or who.is_empty():
				return _fail("Hyunsu nameplate differs from the friend list in " + lang)
			if lang in ["ja", "zh-CN", "zh-TW"] and sample[1] == 9 and sample[3] == 1:
				for id in ImageRegistry.PERSON_INFO:
					if id == "player": continue
					var label := str(ImageRegistry.get_person_info(id).name)
					if label.is_empty() or label == ImageRegistry.PERSON_NAMES_EN[id]:
						return _fail("Untranslated nameplate in %s: %s" % [lang, id])
			if sample[4] == "player":
				who = LocaleManager.localize_player_name(_story._story_player_display_name())
			if _story._event_background_id != "goshiwon_shared_kitchen" or _story._dialogue_log_screen_name() != who:
				return _fail("Next door %s/%s: %s, %s instead of %s" % [sample, lang,
					_story._event_background_id, _story._dialogue_log_screen_name(), who])
		await _remove_story()
	# The first meeting starts its own theme. Do not leak it into the next fixture.
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	GameState.turn = prior_turn
	return true


func _check_hyunsu_reunion_message_ko() -> bool:
	GameState.housing = "oneroom"
	_story = await _boot_story("hyunsu_reunion_later")
	if _story == null:
		return false
	var presentation: Dictionary = _story.get("_current_presentation")
	var badge_label := _story.get("_communication_label") as Label
	var name_label := _story.get("_name_tag") as Label
	var background := _story.get("_bg_img") as TextureRect
	var portrait := _story.get("_portrait") as TextureRect
	if str(presentation.get("channel", "")) != "message" \
			or str(presentation.get("scene_location", "")) != "current_housing" \
			or str(presentation.get("remote_location", "")) != "accounting_office" \
			or str(presentation.get("remote_actor", "")) != "hyunsu" \
			or str(presentation.get("portrait_role", "")) != "remote":
		return _fail("Hyunsu employment message lost its remote current-housing contract")
	if not bool(_story.get("_portrait_remote_inset")) \
			or not is_instance_valid(badge_label) or badge_label.text != "메시지" \
			or not is_instance_valid(name_label) or "메시지" not in name_label.text:
		return _fail("Hyunsu employment message reads as physical co-presence")
	var housing_background_id := ImageRegistry.infer_background_id({}, GameState.housing)
	var expected_background := ImageRegistry.get_background(housing_background_id)
	var expected_portrait := ImageRegistry.get_portrait("hyunsu_accounting")
	if not is_instance_valid(background) or background.texture == null \
			or background.texture.resource_path != expected_background:
		return _fail("Hyunsu employment message left the player's current home")
	if not is_instance_valid(portrait) or portrait.texture == null \
			or portrait.texture.resource_path != expected_portrait:
		return _fail("Hyunsu employment message lost his accounting-route identity")
	if BGMPlayer._current_ambience_key != "oneroom" \
			or BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
		return _fail("Hyunsu employment message exposed the wrong home audio")
	await _remove_story()
	return true

func _check_hyunsu_reunion_meet_ko() -> bool:
	_story = await _boot_story("hyunsu_reunion_meet")
	if _story == null:
		return false
	var presentation: Dictionary = _story.get("_current_presentation")
	var frame := _story.get("_portrait_frame") as Control
	var badge := _story.get("_communication_badge") as Control
	var background := _story.get("_bg_img") as TextureRect
	var portrait := _story.get("_portrait") as TextureRect
	if str(presentation.get("channel", "")) != "in_person" \
			or str(presentation.get("scene_location", "")) != "gukbap_restaurant_night" \
			or str(presentation.get("portrait_role", "")) != "present":
		return _fail("Hyunsu restaurant reunion lost its in-person contract")
	if bool(_story.get("_portrait_remote_inset")):
		return _fail("Hyunsu restaurant reunion still reads as a remote message")
	if not is_instance_valid(frame) or not frame.visible:
		return _fail("Hyunsu restaurant reunion did not restore the full portrait")
	if is_instance_valid(badge) and badge.visible:
		return _fail("Hyunsu restaurant reunion retained the message badge")
	var expected_background := ImageRegistry.get_background("gukbap_restaurant_night")
	var expected_portrait := ImageRegistry.get_portrait("hyunsu_accounting")
	if not is_instance_valid(background) or background.texture == null \
			or background.texture.resource_path != expected_background:
		return _fail("Hyunsu physical reunion rendered outside the restaurant")
	if not is_instance_valid(portrait) or portrait.texture == null \
			or portrait.texture.resource_path != expected_portrait:
		return _fail("Hyunsu physical reunion lost his accounting-route portrait")
	if BGMPlayer._current_ambience_key != "cafe" or BGMPlayer._current_key != "intimate":
		return _fail("Hyunsu physical reunion did not open its human audio bed")
	# Whether the player asked for the photo or remembered the door, Hyunsu
	# explains the five blank answers once, on the night or at the restaurant.
	var had_flag := GameState.flags.has("hyunsu_comforted")
	var prior = GameState.flags.get("hyunsu_comforted")
	var blanks := {"ko": "다섯 칸", "en": "five blanks", "ja": "五つ", "zh-CN": "五格", "zh-TW": "五格"}
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW", "ko"]:
		_story._finish_story_scene_transition()
		_story._set_story_language(lang)
		var choices: Array = DataRegistry.find_event("hyunsu_result_fail").choices
		for answer in choices:
			var knocked: bool = "hyunsu_comforted" in answer.flags
			if knocked:
				GameState.flags["hyunsu_comforted"] = true
			else:
				GameState.flags.erase("hyunsu_comforted")
			var dinner: String = _story._resolved_story_description(_story._current)
			if str(answer.result_text).contains(blanks[lang]) != knocked or dinner.contains(blanks[lang]) == knocked:
				return _fail("Hyunsu's exam disclosure missing or repeated in %s, knocked=%s" % [lang, knocked])
	if had_flag:
		GameState.flags["hyunsu_comforted"] = prior
	else:
		GameState.flags.erase("hyunsu_comforted")
	await _remove_story()
	return true

func _check_hyunsu_dinner_ko() -> bool:
	var previous := int(GameState.turn)
	GameState.turn = 209
	var first_eyes := 0.0
	for civil in [false, true]:
		if civil:
			GameState.flags["hyunsu_passed"] = true
		_story = await _boot_story("arc_y5_gukbap_hyunsu")
		if _story == null:
			return false
		var shot := (_story.get("_portrait") as TextureRect).texture as AtlasTexture
		var expected := "hyunsu_civil_service" if civil else "hyunsu_accounting"
		if not shot or _story.get("_visible_portrait_id") != expected or _story.get("_portrait_remote_inset"):
			return _fail("Hyunsu dinner lost the seated portrait for " + expected)
		var frame := (_story.get("_portrait_frame") as Control).get_global_rect()
		var band := (_story.get("_text_panel") as Control).get_global_rect()
		# Eye centres are near 23% of each original, before cropping.
		var scale_y := frame.size.y / shot.region.size.y
		var eyes := frame.position.y + shot.atlas.get_height() * 0.23 * scale_y
		if eyes > band.position.y * 0.62 or frame.end.y < band.position.y:
			return _fail("Dinner portrait sank behind the dialogue or floated above it")
		if civil:
			if absf(eyes - first_eyes) > 30 or frame.position.y + 463 * scale_y > band.position.y:
				return _fail("Civil service dinner moved the eye line or hid the badge")
		else:
			first_eyes = eyes
			if shot.region.end.y >= 454:
				return _fail("Hyunsu offered a second business card over dinner")
		_story._set_choice_dock_active(true)
		var shade := _story.get("_bust_shade") as Control
		if not shade or not shade.visible or shade.get_global_rect().end.y < frame.end.y:
			return _fail("Choice dock exposed the lower edge of a seated portrait")
		_story._set_choice_dock_active(false)
		if shade.visible:
			return _fail("Dinner shade carried into dialogue")
		await _remove_story()
	GameState.flags.erase("hyunsu_passed")
	GameState.turn = previous
	return true

func _check_memory_inset_ko() -> bool:
	_story = await _boot_story("callback_sangchul_personal_echo")
	if _story == null:
		return false
	var badge_label := _story.get("_communication_label") as Label
	if not bool(_story.get("_portrait_remote_inset")) or badge_label.text != "기억":
		return _fail("remembered Sangchul is not separated from physical presence")
	if not is_equal_approx(float(_story.get("_portrait_target_alpha")), 0.80):
		return _fail("memory portrait does not use the quieter opacity")
	await _remove_story()
	return true

func _check_father_ktx_memory_ko() -> bool:
	_story = await _boot_story("arc_father_call_on_ktx_memory")
	if _story == null:
		return false
	var presentation: Dictionary = _story.get("_current_presentation")
	var badge_label := _story.get("_communication_label") as Label
	var name_label := _story.get("_name_tag") as Label
	var background := _story.get("_bg_img") as TextureRect
	var portrait := _story.get("_portrait") as TextureRect
	if str(presentation.get("channel", "")) != "memory" \
			or str(presentation.get("scene_location", "")) != "seoulbound_ktx_after_changwon" \
			or str(presentation.get("remote_location", "")) != "changwon_home_at_first_call" \
			or str(presentation.get("remote_actor", "")) != "father":
		return _fail("Father KTX memory lost its local-train/remote-home contract")
	if not bool(_story.get("_portrait_remote_inset")) \
			or not is_instance_valid(badge_label) or badge_label.text != "기억" \
			or not is_instance_valid(name_label) or "기억" not in name_label.text:
		return _fail("Father KTX memory reads as physical co-presence")
	var expected_background := ImageRegistry.get_background("ktx_window")
	var expected_portrait := ImageRegistry.get_portrait("father_home")
	if not is_instance_valid(background) or background.texture == null \
			or background.texture.resource_path != expected_background:
		return _fail("Father KTX memory left the train interior")
	if not is_instance_valid(portrait) or portrait.texture == null \
			or portrait.texture.resource_path != expected_portrait:
		return _fail("Father KTX memory lost the canonical home-clothes portrait")
	await _remove_story()
	return true

func _check_in_person_reset() -> bool:
	_story = await _boot_story("arc_sangchul_confrontation")
	if _story == null:
		return false
	var frame := _story.get("_portrait_frame") as Control
	var badge := _story.get("_communication_badge") as Control
	if bool(_story.get("_portrait_remote_inset")):
		return _fail("in-person Sangchul inherited the remote inset")
	if not is_instance_valid(frame) or frame.offset_left != _story.PORTRAIT_OFFSET_LEFT \
			or frame.offset_right != _story.PORTRAIT_OFFSET_RIGHT:
		return _fail("in-person portrait did not restore its full placement")
	if not frame.visible:
		return _fail("in-person portrait baseline is not visible")
	if is_instance_valid(badge) and badge.visible:
		return _fail("in-person scene still shows a communication badge")
	await _remove_story()
	return true

func _check_remote_phone_en() -> bool:
	_story = await _boot_story("arc_father_quiet_call")
	if _story == null:
		return false
	var badge_label := _story.get("_communication_label") as Label
	var name_label := _story.get("_name_tag") as Label
	if badge_label.text != "VOICE CALL" or "Voice call" not in name_label.text:
		return _fail("English remote-call labels are incomplete")
	if _contains_hangul(badge_label.text + name_label.text):
		return _fail("Hangul leaked into the English communication surface")
	await _remove_story()
	return true

func _check_cut_continuity() -> bool:
	for index in [0, 1]:
		_story = await _boot_story("arc_jiyeon_y5_feelings")
		if _story == null:
			return false
		_story._refresh_story_speaker_language()
		if _story._portrait_frame.visible or _story._name_panel.visible or _story._communication_badge.visible:
			return _fail("The sender appeared before the message arrived")
		_story._finish_story_scene_transition()
		_story._complete_typing()
		_story._on_advance()
		await get_tree().process_frame
		if not _story._portrait_remote_inset or not _story._communication_badge.visible or not _story._portrait_frame.visible:
			return _fail("The message from Busan reads as a meeting")
		await _remove_story()
		_story = await _boot_story("arc_jiyeon_y5_feelings")
		if _story == null:
			return false
		_story._restore_story_result({"pending_result_choice_index": index})
		_story._finish_story_scene_transition()
		for language in ["ko", "en", "ko"]:
			_story._set_story_language(language)
			if _story._portrait_remote_inset or _story._communication_badge.visible:
				return _fail("The Busan message survived the reply in %s" % language)
			if _story._portrait_frame.visible != (index == 0) or _story._name_panel.visible != (index == 0):
				return _fail("Wrong speaker after the Busan reply in %s" % language)
			if index == 0 and (_story._event_background_id != "cafe" or \
					_story._portrait.texture.resource_path != ImageRegistry.get_portrait("jiyeon_warm")):
				return _fail("The invitation did not lead to the cafe")
		await _remove_story()
	_story = await _boot_story("callback_sangchul_cut_ties_echo")
	if _story == null:
		return false
	var frame := _story._portrait_frame as Control
	if not _story._portrait_remote_inset or str(_story._current_presentation.channel) != "memory":
		return _fail("Remembering the severed tie became a physical meeting")
	_story._finish_story_scene_transition()
	frame.modulate.a = 0.80
	_story._show_portrait("sangchul_normal")
	if not is_equal_approx(frame.modulate.a, 0.80):
		return _fail("Expression change blanked the same speaker")
	_story._begin_story_scene_transition("memory_cut")
	_story._set_story_ink_transition_progress(0.50)
	if not _story._story_transition_inset.visible or not is_equal_approx(
			_story._story_transition_portrait_snapshot.modulate.a, 0.40):
		return _fail("The memory lost its inset or brightened during the cut")
	_story._finish_story_scene_transition()
	if _story._story_transition_inset.visible:
		return _fail("A phone border survived the cut")
	await _remove_story()
	return true

# The place, speaker and room tone must agree even when loading straight into
# a result. The same invite has two branches that never leave the office.
func _check_visited_locations() -> bool:
	var market := "seoul_neighborhood_market"
	_story = await _boot_story("callback_amusement_child_reunion")
	if _story == null:
		return false
	if _story._bg_img.texture.resource_path != ImageRegistry.get_background(market) \
			or BGMPlayer._current_ambience_key != "convenience" or _story._portrait_frame.visible:
		return _fail("The child reunion needs the supermarket without a companion")
	await _remove_story()
	for sample in [
		["kx_coin_noraebang", 1, 0, "coin_karaoke_booth", ""],
		["kx_claw_machine", 0, 0, "station_claw_arcade", ""],
		["omakase_peer_invite", 0, 0, "seoul_omakase_counter", "cafe"],
		["omakase_peer_invite", 1, 0, "office", "office"],
		["omakase_peer_invite", 2, 0, "office", "office"],
		["jeongseon_big_loss_bus", 1, 0, "intercity_coach_window", "car"],
		["anxiety_parents_aging", 0, 0, "dad_house", "family_home"],
		["anxiety_parents_aging", 0, 1, "intercity_coach_window", "car"],
		["anxiety_parents_aging", 2, 1, "dad_house", "family_home"],
		["callback_guarantee_refused_news", 0, 1, "gukbap_restaurant_night", "hoesik"],
		["race_mentor_truth", 0, 2, "subway", "subway"],
		["butterfly_mystery_info_result_scam", 1, 0, "police_evidence_reception", ""],
	]:
		_story = await _boot_story(sample[0])
		if _story == null:
			return false
		_story._restore_story_result({
			"pending_result_choice_index": sample[1],
			"source_paragraph_index": sample[2],
			"source_text_progress": 0.0,
		})
		for language in ["ko", "en", "ko"]:
			_story._finish_story_scene_transition()
			_story._set_story_language(language)
			var original_shadows: bool = sample[3] in [
				"dad_house", "intercity_coach_window", "coin_karaoke_booth", "seoul_omakase_counter", "gukbap_restaurant_night"
			]
			if _story._story_bg_material.get_shader_parameter("use_authored_exposure") != original_shadows:
				return _fail("Wrong shadow treatment in %s" % sample[3])
			if _story._event_background_id != sample[3] \
					or _story._bg_img.texture.resource_path != ImageRegistry.get_background(sample[3]) \
					or BGMPlayer._current_ambience_key != sample[4] or not BGMPlayer._current_season_key.is_empty():
				return _fail("Location on restore %s/%s: %s, %s" % [sample, language, _story._event_background_id, BGMPlayer._current_ambience_key])
			if _story._communication_badge.visible or _story._portrait_remote_inset \
					or (_story._current_presentation.get("channel") == "narration" and (
						_story._portrait_frame.visible or _story._current_presentation.get("scene_location") != sample[3])):
				return _fail("Previous speaker or location on restore %s/%s" % [sample, language])
		await _remove_story()
	return true

# Resume both sides of a departure. The same texture can have a different
# room tone, companion or nameplate after a save or a language change.
func _check_journeys() -> bool:
	var housing := GameState.housing
	var flags := GameState.flags.duplicate(true)
	for sample in [
		["story_hometown_nostalgia", 0, 1, "changwon_holiday_table_three", "family_home"],
		["story_hometown_nostalgia_father_passed", 0, 1, "changwon_holiday_table_two", "family_home"],
		["story_hometown_nostalgia", 0, 2, "intercity_coach_window", "car"],
		["story_hometown_nostalgia", 1, 2, "gangnam_apartment", "apartment"],
		["amb_holiday_00", 0, 0, "seoul_express_terminal_holiday", "public_office"],
		["amb_holiday_00", 0, 1, "dad_house", "family_home"],
		["amb_holiday_home", 1, 1, "ktx_changwon_winter_night_w188", ""],
		["rel_family_visit_seoul", 0, 0, "seoul_bus_terminal_night", "highway"],
		["rel_family_visit_seoul", 0, 1, "goshiwon_hallway", "goshiwon_hallway"],
		["rel_family_visit_seoul", 1, 0, "seoul_bus_terminal_night", "highway"],
		["rel_family_visit_seoul", 1, 1, "restaurant", ""],
		["rel_family_visit_seoul", 1, 2, "seoul_bus_terminal_departure", ""],
		["rel_family_visit_seoul", 2, 0, "goshiwon_room", "room"],
		["rel_family_visit_seoul_father_passed", 0, 0, "seoul_bus_terminal_night", "highway"],
		["rel_family_visit_seoul_father_passed", 0, 1, "goshiwon_hallway", "goshiwon_hallway"],
		["rel_family_visit_seoul_father_passed", 1, 0, "seoul_bus_terminal_night", "highway"],
		["rel_family_visit_seoul_father_passed", 1, 1, "restaurant", ""],
		["rel_family_visit_seoul_father_passed", 1, 2, "seoul_bus_terminal_departure", ""],
		["father_missed_chance", 0, 2, "ktx_window", "train"],
		["arc_36_father_comes_to_seoul", 0, 2, "apartment", "oneroom"],
		["callback_declined_sangchul_deal_echo", 0, 1, "seoul_subway_platform_bench_w161", ""],
		["race_last_train_home", 1, 0, "subway", "subway"],
		["arc_jiyeon_year4_seoul", 0, 2, "subway_station_stairs", "subway"],
		["arc_jiyeon_year4_seoul", 2, 1, "cafe", "cafe"],
		["arc_jiyeon_year4_seoul", 2, 2, "jiyeon_seoul_cafe_two_coffees", "cafe"],
	]:
		GameState.housing = {"apartment": "oneroom", "gangnam_apartment": "gangnam"}.get(sample[3], "gosiwon")
		var bereaved := str(sample[0]).ends_with("_father_passed")
		if bereaved:
			GameState.flags["father_passed"] = true
		_story = await _boot_story(sample[0])
		if _story == null:
			return false
		_story._restore_story_result({
			"pending_result_choice_index": sample[1],
			"source_paragraph_index": sample[2],
			"source_text_progress": 0.0,
		})
		for language in ["ko", "en", "ko"]:
			_story._finish_story_scene_transition()
			_story._set_story_language(language)
			var season := BGMPlayer._calendar_season_key() if sample[3] == "seoul_bus_terminal_night" else ""
			if _story._current.get("id") != sample[0] or _story._event_background_id != sample[3] \
					or _story._bg_img.texture.resource_path != ImageRegistry.get_background(sample[3]) \
					or BGMPlayer._current_ambience_key != sample[4] or BGMPlayer._current_season_key != season:
				return _fail("Journey %s/%s: %s, %s" % [sample, language, _story._event_background_id, BGMPlayer._current_ambience_key])
			var together: bool = sample[0] == "arc_jiyeon_year4_seoul" and (sample[1] == 0 or sample[2] == 1)
			var meeting: bool = str(sample[0]).begins_with("rel_family_visit_seoul") and sample[1] != 2
			if meeting and (_story._visible_portrait_id != "mother" or _story._name_panel.visible):
				return _fail("Family visit: mother is present, not the narrator")
			if meeting:
				var visits := [["alone", "door"], ["alone", "meal", "window"]] if bereaved else [
					["bus", "threshold"], ["bus", "distant", "depart"]]
				if not _shared_shot(visits[sample[1]][sample[2]]):
					return _fail("Wrong family shot %s/%s" % [sample, language])
			elif _story._conversation.visible:
				return _fail("Uninvited visit on %s" % sample[0])
			var guests: Array = ["father_normal"] if meeting and not bereaved else []
			if _story._ensemble.occupants != guests:
				return _fail("Wrong family members %s/%s" % [sample, language])
			if _story._portrait_frame.visible != (together or meeting) or _story._communication_badge.visible \
					or _story._portrait_remote_inset or (sample[0] == "arc_jiyeon_year4_seoul" and _story._name_panel.visible != together):
				return _fail("Stale companion or nameplate %s/%s" % [sample, language])
		await _remove_story()
		if bereaved:
			GameState.flags = flags.duplicate(true)
	GameState.housing = housing
	return true

func _check_family_table() -> bool:
	var old_turn := int(GameState.turn)
	GameState.turn = 198
	var event := "arc_daeun_families_meet"
	var seated := "cg_family_parents_table"
	var answer := "cg_family_parents_answer"
	var couple := "cg_romance_family_table"
	for id in [seated, answer]:
		if id in ImageRegistry.get_gallery_cg_ids():
			return _fail("Family insert counted as a gallery card: " + id)
	for sample in [[-1, 3, seated], [-1, 4, couple], [0, 0, answer], [1, 0, seated], [0, 2, ""], [1, 2, ""]]:
		_story = await _boot_story(event)
		if not _story:
			return false
		_story._set_auto_mode(false, false)
		var saved := {"source_paragraph_index": sample[1], "source_text_progress": 0.0,
			"pending_result_choice_index": sample[0]}
		if sample[0] < 0:
			_story._restore_story_paragraph(saved, false)
		else:
			_story._restore_story_result(saved)
		var outside: bool = sample[2] == ""
		var expected := ImageRegistry.get_background("street_day") if outside else ImageRegistry.get_cg(sample[2])
		for lang in ["ko", "en", "ja", "zh-CN", "zh-TW", "ko"]:
			_story._finish_story_scene_transition()
			_story._set_story_language(lang)
			if not _story._ensemble.occupants.is_empty() or _story._portrait_frame.visible \
					or _story._current_uses_cg == outside or _story._bg_img.texture.resource_path != expected \
					or _story._event_cg_id != sample[2] or BGMPlayer._current_ambience_key != ("street" if outside else "cafe"):
				return _fail("Family table %s/%s got %s / %s" % [sample, lang,
					_story._bg_img.texture.resource_path, BGMPlayer._current_ambience_key])
		await _remove_story()
	GameState.turn = old_turn
	return true


func _check_mixed_exchange() -> bool:
	GameState.turn = 123
	_story = await _boot_story("arc_daeun_hometown_table_daughter")
	if not _story:
		return false
	_story._set_auto_mode(false, false)
	for part in range(-2, 4):
		_story._finish_story_scene_transition()
		if _story._direction_beat_waiting:
			_story._finish_direction_beat()
		_story._complete_typing()
		if part >= 0:
			var entries: Array = _story._dialogue_log_display_entries()
			var who: String = ["daeun", "", "daeun", "eun_mom"][part]
			var speaker := str(ImageRegistry.get_person_info(who).get("name", ""))
			if _story._exchange_index(_story._para_index) != part or entries.size() != part + 3 \
					or entries.back().speaker != speaker or entries.back().text != _story._type_full:
				return _fail("Mixed speech leaked or lost its speaker at %d" % part)
			if part == 2:
				var saved: Dictionary = _story.build_save_resume_context()
				if saved.get("exchange_index") != 2:
					return _fail("Missing exchange cursor")
				for lang in ["en", "ja", "zh-CN", "zh-TW", "ko"]:
					_story._set_story_language(lang)
					if _story._exchange_index(_story._para_index) != part:
						return _fail("Language reflow crossed a speaker in %s" % lang)
					_story._restore_dialogue_log_state(saved)
					_story._restore_story_paragraph(saved, false)
					var log_entries: Array = _story._dialogue_log_display_entries()
					if _story._exchange_index(_story._para_index) != part or log_entries.size() != part + 3 \
							or log_entries.back().speaker != ImageRegistry.get_person_info("daeun").name:
						return _fail("Saved exchange crossed a speaker in %s" % lang)
				# Re-enter at the first character of this reply. The previous
				# completed exchange is visible, the new answer is not.
				saved.exchange_progress = 0.0
				saved.paragraph_was_typing = true
				_story._restore_story_paragraph(saved, false)
				if _story._exchange_index(_story._para_index) != part or _story._type_pos != 0 \
						or _story._dialogue_log_display_entries().size() != part + 2:
					return _fail("First character restored the wrong side of an exchange")
				_story._complete_typing()
		_story._on_advance()
		await get_tree().process_frame
	await _remove_story()
	GameState.turn = 1
	return true


func _shared_shot(id: String) -> bool:
	var node: TextureRect = _story._conversation
	return node.is_visible_in_tree() and node.texture != null \
		and node.texture.resource_path == ImageRegistry.get_cg("cg_cast_" + id) \
		and node.mouse_filter == Control.MOUSE_FILTER_IGNORE \
		and not _story._ensemble.is_visible_in_tree() and not _story._portrait.is_visible_in_tree()


func _check_ensemble() -> bool:
	GameState.turn = 152
	_story = await _boot_story("jiyeon_mother")
	if not _story:
		return false
	_story._set_auto_mode(false, false)
	var page := 0
	for name_id in ["", "", "yeon_mom", "player", "yeon_mom", ""]:
		_story._finish_story_scene_transition()
		if _story._direction_beat_waiting:
			_story._finish_direction_beat()
		_story._complete_typing()
		var expected := str(ImageRegistry.get_person_info(name_id).get("name", ""))
		var face := "jiyeon_warm" if page == 5 else ("jiyeon_cold" if page >= 3 else "jiyeon_normal")
		if not _shared_shot("grip" if page == 5 else "teacup"):
			return _fail("Cafe did not hold a single frame on page %d" % page)
		if page == 1 and _story._conversation.scale.x < 1.5:
			return _fail("The saucer was lost behind the caption")
		if page == 2:
			# An interrupted camera move must settle on the same sentence.
			var prior := bool(SaveManager.get_setting("reduce_motion", false))
			SaveManager.set_setting("reduce_motion", true)
			_story._sync_dialogue_band_speaker()
			var still: bool = _story._conversation._move == null and _shared_shot("teacup")
			SaveManager.set_setting("reduce_motion", prior)
			if not still:
				return _fail("Reduced motion left a camera move running")
			_story._advance_hold_active = true
			_story._sync_dialogue_band_speaker()
			_story._advance_hold_active = false
			if _story._conversation._move != null:
				return _fail("Held advance restarted the camera move")
		if page == 5:
			_story._set_auto_mode(true, false)
			_story._arm_auto_advance(_story._type_full)
			if not _story._living_reduced_motion() and _story._auto_wait <= _story._auto_reading_delay(_story._type_full):
				return _fail("Cafe cut skipped the pause before answering")
			_story._set_auto_mode(false, false)
		page += 1
		if _story._ensemble.occupants != ["yeon_mom"] or _story._visible_portrait_id != face \
				or _story._dialogue_log_screen_name() != expected:
			return _fail("Cafe voice or seats changed on %s" % name_id)
		_story._on_advance()
		await get_tree().process_frame
	if not _shared_shot("grip") or not _story._showing_choices or _story._name_panel.visible or _story._ensemble.occupants != ["yeon_mom"]:
		return _fail("Choice dock assigned a voice or emptied the cafe")
	await _remove_story()
	for sample in [
		["jiyeon_mother", 0, 0, "jiyeon_normal", ["yeon_mom"], ""],
		["jiyeon_mother", 0, 2, "jiyeon_normal", [], "jiyeon"],
		["jiyeon_mother", 0, 3, "jiyeon_warm", [], ""],
		["jiyeon_mother", 1, 2, "jiyeon_cold", [], "jiyeon"],
		["arc_daeun_hometown_table_decision", 1, 0, "daeun_hometown_warm", ["eun_mom"], "daeun"],
		["arc_daeun_hometown_table_decision", 1, 1, "", [], ""],
		["arc_y3_hyunsu_verdict", 0, 1, "hyunsu", [], ""],
		["arc_y3_hyunsu_verdict", 0, 2, "", [], ""],
		["arc_y3_hyunsu_verdict", 1, 1, "", [], ""],
	]:
		_story = await _boot_story(sample[0])
		if not _story:
			return false
		_story._restore_story_result({"pending_result_choice_index": sample[1],
			"source_paragraph_index": sample[2], "source_text_progress": 0.0})
		for lang in ["ko", "en", "ko"]:
			_story._finish_story_scene_transition()
			_story._set_story_language(lang)
			if sample[4].is_empty():
				if _story._conversation.visible:
					return _fail("Old table shot overlaid a phone, street or bus")
			elif not _shared_shot("teacup" if sample[0] == "jiyeon_mother" else "blush"):
				return _fail("Could not restore exact shared shot on %s" % sample[0])
			var remote: bool = sample[3] == "hyunsu"
			var expected := str(ImageRegistry.get_person_info(sample[5]).get("name", ""))
			if _story._ensemble.occupants != sample[4] or _story._visible_portrait_id != sample[3] \
					or _story._communication_badge.visible != remote or _story._portrait_remote_inset != remote \
					or _story._dialogue_log_screen_name() != expected:
				return _fail("Resume %s/%s got %s, %s, %s" % [sample, lang,
					_story._ensemble.occupants, _story._visible_portrait_id, _story._dialogue_log_screen_name()])
		await _remove_story()
	GameState.turn = 1
	return true


func _check_presale_call() -> bool:
	var id := "arc_opp_jiyeon_lose"
	for sample in [["choices", -1, 0, ""], ["result", 0, 0, "player"], ["result", 0, 1, "jiyeon"],
			["result", 0, 3, "player"], ["result", 1, 0, "player"], ["result", 1, 1, ""]]:
		_story = await _boot_story(id)
		if not _story:
			return false
		if _story._portrait_frame.visible or _story._communication_badge.visible or _story._name_panel.visible:
			return _fail("Presale notice showed the caller before she rang")
		_story._apply_story_resume_context({"event_id": id, "phase": sample[0],
			"pending_result_choice_index": sample[1], "source_paragraph_index": sample[2],
			"source_text_progress": 0.0})
		var connected: bool = sample[1] != 1 or sample[2] == 0
		var expected := ""
		if sample[3] == "player":
			expected = LocaleManager.localize_player_name(_story._story_player_display_name())
		elif sample[3] == "jiyeon":
			expected = str(ImageRegistry.get_person_info("jiyeon").name) + "  ·  " + _story._remote_name_suffix()
		if _story._dialogue_log_screen_name() != expected or _story._portrait_frame.visible != connected \
				or _story._communication_badge.visible != connected or _story._showing_choices != (sample[0] == "choices"):
			return _fail("Presale call restored the wrong speaker or phone state for %s" % [sample])
		await _remove_story()
	return true


func _check_night_homes() -> bool:
	const CALL := "arc_pre_ending_father_call"
	# Distinguish the save's lease, the room being shown and its sound.
	for row in [
		["gosiwon", {}, "late_night", "room"],
		["oneroom", {}, "apartment", "oneroom"],
		["villa", {"daeun_married": true}, "apartment", "oneroom"],
		["apartment", {}, "gangnam_apartment", "apartment"],
		["villa", {"arc_daeun_wedding_day_seen": true}, "daeun_newlywed_home", "oneroom"],
		["oneroom", {"arc_jiyeon_wedding_night_seen": true, "jiyeon_romance_started": true}, "jiyeon_newlywed_home", "apartment"],
		["apartment", {"arc_daeun_wedding_day_seen": true, "daeun_divorced": true}, "gangnam_apartment", "apartment"],
	]:
		GameState.start_new_game()
		GameState.turn = 235
		GameState.housing = row[0]
		GameState.flags["father_reconciled"] = true
		GameState.flags.merge(row[1], true)
		_story = await _boot_story(CALL)
		if _story == null:
			return false
		if not _night_surface(row[2], row[3]) or not _story.get("_portrait_remote_inset") \
				or _story.get("_visible_portrait_id") != "father_home_weak":
			return _fail("Father call lost room, sound or remote portrait for " + str(row))
		if GameState.housing != row[0]:
			return _fail("Night scene changed the lease")
		await _remove_story()
	GameState.start_new_game()
	GameState.turn = 116
	GameState.housing = "oneroom"
	_story = await _boot_story("arc_ch1_career_first_spec")
	if _story == null or not _night_surface("apartment", "oneroom"):
		return _fail("Delayed application still uses the first room")
	# A frozen replay takes precedence over the active lease.
	_story.set("_read_only_replay", true)
	_story.set("_gallery_replay_snapshot", {"housing": "apartment"})
	if _story.call("_opening_background_id") != "gangnam_apartment":
		return _fail("Replay followed the current home")
	await _remove_story()
	_story = await _boot_story("arc_night_routine")
	if _story == null or _story.get("_event_background_id") != "late_night":
		return _fail("Hyunsu's original study scene moved to a later room")
	await _remove_story()
	return true


func _night_surface(place: String, sound: String) -> bool:
	var image := (_story.get("_bg_img") as TextureRect).texture
	return _story.get("_event_background_id") == place and image != null \
			and image.resource_path == ImageRegistry.get_background(place) \
			and BGMPlayer._current_ambience_key == sound


func _check_network_bill() -> bool:
	const ID := "arc_y4_network_bill"
	const USED := "used_sangchul_knowingly"
	const CUT := "sangchul_network_fully_cut"
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		GameState.start_new_game()
		GameState.turn = 171
		_story = await _boot_story(ID)
		if not _story:
			return false
		var event: Dictionary = _story._current
		for sample in [
			[[], USED], [["sangchul_leverage_stopped"], ""],
			[["sangchul_used_fully", "sangchul_network_finally_cut"], ""],
			[["cut_sangchul_network"], ""], [["sangchul_network_final_use"], ""],
			[["cut_sangchul_network", "sangchul_used_fully"], USED],
			[["sangchul_network_final_use", "sangchul_used_fully"], USED],
			[["sangchul_reported"], ""], [["sangchul_cut_ties"], ""],
			[["sangchul_quietly_distanced"], ""], [[CUT], CUT],
		]:
			GameState.flags[USED] = true
			for flag in sample[0]:
				GameState.flags[flag] = true
			var expected: String = event.description_if_known.get(sample[1], event.description)
			var selectors: Array = _story._live_gallery_selector_matches(event)
			var text: String = _story._resolved_story_description(event)
			if text != _story._fmt(expected) or selectors.has(USED) != (sample[1] == USED):
				return _fail("Network bill reading %s %s %s" % [lang, sample, selectors])
			for flag in sample[0]:
				GameState.flags.erase(flag)
			# A later change in the live relationship must not rewrite this page.
			GameState.flags[USED] = sample[1] != USED
			_story._gallery_replay_snapshot = {"player_name": GameState.player_name, "selector_matches": {ID: selectors}}
			_story._read_only_replay = true
			if _story._resolved_story_description(event) != text:
				return _fail("Network bill replay %s %s" % [lang, sample])
			_story._read_only_replay = false
			_story._gallery_replay_snapshot = {}
		await _remove_story()
	return true


func _boot_story(event_id: String) -> Node:
	GameState.pending_story_queue = [event_id]
	var packed := load("res://scenes/StoryMode.tscn") as PackedScene
	var story := packed.instantiate()
	get_tree().root.add_child(story)
	# _ready renders synchronously. Let deferred layout settle without
	# spending 0.30 s per fixture against the shared 3,600-frame budget.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(story) or story.get("_current").get("id", "") != event_id:
		_fail("StoryMode failed to boot for %s" % event_id)
		return null
	return story

func _remove_story() -> void:
	if is_instance_valid(_story):
		_story.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_story = null
	GameState.pending_story_queue.clear()

func _contains_hangul(text: String) -> bool:
	for index in range(text.length()):
		var codepoint := text.unicode_at(index)
		if (codepoint >= 0xAC00 and codepoint <= 0xD7A3) \
				or (codepoint >= 0x3130 and codepoint <= 0x318F) \
				or (codepoint >= 0x1100 and codepoint <= 0x11FF):
			return true
	return false

func _fail(message: String) -> bool:
	push_error("STORY_PRESENCE_CHECK_FAIL " + message)
	LocaleManager.language = _original_language
	DataRegistry.reload()
	get_tree().quit(1)
	return false
