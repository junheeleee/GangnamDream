extends RefCounted
const STAGE := preload("res://systems/FamilyDoorStage.gd")
const FRAME := preload("res://systems/FamilyDoorFrame.gd")


static func cut(event: Dictionary, result: bool, source: int) -> Dictionary:
	var pages: Array = event.get("family_result_pages" if result else "family_pages", [])
	if source < 0 or source >= pages.size():
		return {}
	if event.has("last_coin"):
		if pages[source][0] == "house_owner":
			return preload("res://systems/HouseOwner.gd").cut(pages[source],event.last_coin)
		if pages[source][0] == "eight":
			return preload("res://systems/EightHomes.gd").cut(pages[source],event.last_coin)
		if pages[source][0] == "house_referral":
			return preload("res://systems/HouseReferral.gd").cut(pages[source],event.last_coin)
		if pages[source][0] == "late_birthday":
			return preload("res://systems/LateBirthday.gd").cut(pages[source],event.last_coin)
		if pages[source][0] == "first_guest":
			return preload("res://systems/FirstGuest.gd").cut(pages[source],event.last_coin)
		return preload("res://systems/LastCoinPages.gd").cut(pages[source],event.last_coin)
	if event.has("first_day"):
		return preload("res://systems/FirstDay.gd").cut(pages[source],event.first_day)
	if event.has("changwon"):
		return preload("res://systems/ChangwonStage.gd").cut(pages[source],event.changwon)
	if event.has("door212"):
		return preload("res://systems/Door212Stage.gd").cut(pages[source],event.door212.home,event.door212.partner)
	if event.has("three_paths"):
		return preload("res://systems/ThreePathsStage.gd").cut(pages[source],event.three_paths.home,event.three_paths.broker)
	if event.has("arrival"):
		return preload("res://systems/FirstArrivalStage.gd").cut(
			pages[source],event.arrival.home,event.arrival.job)
	if event.has("guarantor"):
		return preload("res://systems/GuarantorStage.gd").cut(pages[source],event.guarantor.home)
	if event.has("picnic"):
		return preload("res://systems/HanRiverPicnic.gd").cut(pages[source],event.picnic.home)
	if event.has("weekend"):
		return preload("res://systems/DaeunWeekendStage.gd").cut(pages[source],event.weekend.home)
	if event.has("deadline"):
		var next := preload("res://systems/DeadlineStage.gd").cut(pages[source],event.deadline.home)
		if not event.deadline.get("friend",true) and next.participants.has("hyunsu"):
			next.participants.erase("hyunsu")
			next.portrait = ""
			next.portrait_role = "none"
			next.channel = "narration"
		return next
	var shot := STAGE.cut(pages[source],event.family_door.home)
	if not shot.is_empty():
		shot.detail = ""
	return shot


static func present(frame, source: int, force: bool) -> void:
	var event: Dictionary = frame._current
	var result: bool = frame._pending_after_result
	var shot := cut(event,result,source)
	if shot.is_empty():
		push_error("Missing family visit paragraph %s/%s/%s" % [event.id,result,source])
		return
	var pages: Array = event.family_result_pages if result else event.family_pages
	if event.has("weekend") and result and not frame._read_only_replay:
		preload("res://systems/DaeunWeekend.gd").remember(event,frame._pending_result_choice_index,source)
	frame._autumn_playback.prepare(frame,pages[source],shot)
	var art: String = shot.insert if shot.insert != "" else shot.background
	var changed: bool = frame._event_background_id != art
	frame._current_presentation = shot
	frame._event_background_id = art
	frame._current_uses_cg = not shot.insert.is_empty()
	frame._event_cg_id = shot.insert
	if changed or force or frame._bg_img.texture == null:
		var resource := ImageRegistry.get_cg(art) if frame._current_uses_cg else ImageRegistry.get_background(art)
		frame._bg_img.texture = ImageRegistry.load_texture(resource)
		# Family pages bypass StoryMode's generic result CG. Award it on
		# the actual reveal, not on selecting an answer or viewing a replay.
		if event.has("arrival") and result and frame._pending_result_choice_index == 0 \
				and not frame._read_only_replay and shot.insert == "cg_romance_proposal_daeun" \
				and frame._bg_img.texture != null:
			MetaProgression.record_cg_unlocked(shot.insert)
		if event.has("last_coin") and shot.reveal and not frame._read_only_replay and frame._bg_img.texture != null:
			MetaProgression.record_cg_unlocked(shot.insert)
		FRAME.show(frame._bg_img, shot.insert)
		frame._apply_story_surface_palette(frame._current_uses_cg, true)
		frame._configure_living_scene()
	if force or frame._visible_portrait_id != shot.portrait:
		frame._show_portrait(shot.portrait)
	frame._sync_dialogue_band_speaker()


static func caption(frame) -> bool:
	frame._story_handset.hide()
	frame._place_story_name(false)
	var view: Dictionary = frame._current_presentation
	var speaker: String = "" if frame._showing_choices else view.get("speaker", "")
	frame._name_tag.text = STAGE.caption(speaker,frame._story_player_display_name())
	if speaker == "oh" and frame._current.has("last_coin"):
		frame._name_tag.text = preload("res://systems/JeongseonVisit.gd").caption(speaker,frame._story_player_display_name())
	if frame._current.has("three_paths") or frame._current.has("door212") or frame._current.has("changwon") or (frame._current.has("last_coin") and speaker == "jo"):
		frame._name_tag.text = preload("res://systems/ThreePathsStage.gd").caption(speaker,frame._story_player_display_name())
	if frame._current.has("arrival") and speaker in ["daeun","jiyeon","hyunsu"]:
		frame._name_tag.text = ImageRegistry.get_person_info(speaker).get("name","")
	if frame._current.has("weekend"):
		if speaker in ["daeun","eun_mom"]:
			frame._name_tag.text = ImageRegistry.get_person_info(speaker).get("name","")
		elif speaker == "doctor":
			frame._name_tag.text = preload("res://locale/daeun_weekend.json").data.doctor[LocaleManager.language]
	if frame._current.has("guarantor"):
		if speaker in ["jaehyuk","hyunsu"]:
			frame._name_tag.text = ImageRegistry.get_person_info(speaker).get("name","")
		elif speaker == "friend_mother":
			frame._name_tag.text = preload("res://systems/DeadlineScene.gd").word("mother",LocaleManager.language)
	if frame._current.has("picnic") and speaker == "hyunsu":
		frame._name_tag.text = ImageRegistry.get_person_info(speaker).get("name","")
	if frame._current.has("deadline"):
		if speaker in ["jaehyuk","hyunsu"]:
			frame._name_tag.text = ImageRegistry.get_person_info(speaker).get("name","")
		elif speaker in ["mother","shop"]:
			frame._name_tag.text = preload("res://systems/DeadlineScene.gd").word(speaker,LocaleManager.language)
	if frame._current.has("last_coin") and speaker in ["daeun","jaehyuk","jiyeon","hyunsu"]:
		frame._name_tag.text = ImageRegistry.get_person_info(speaker).get("name","")
	if (frame._current.has("first_day") or frame._current.has("last_coin")) and speaker == "hajin":
		frame._name_tag.text = preload("res://systems/FirstDay.gd").line(101,LocaleManager.language)
	frame._name_panel.visible = not frame._name_tag.text.is_empty()
	frame._update_communication_badge("" if frame._showing_choices else view.get("channel",""), view.get("state",""))
	return true
