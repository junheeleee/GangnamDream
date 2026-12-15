extends Node
## Runtime contract for the launch sting, single title gate, and new-story
## motion-comic. Visual judgment stays in ScreenshotQA; this gate prevents the
## old three-gate boot chain and presentation-card opening from returning.

const SPLASH_SCENE := preload("res://scenes/SplashScreen.tscn")
const MENU_SCENE := preload("res://scenes/StartMenu.tscn")
const OPENING_SCENE := preload("res://scenes/OpeningCinematic.tscn")
const BuildInfoScript := preload("res://systems/BuildInfo.gd")
const BuildFlavorScript := preload("res://systems/BuildFlavor.gd")

var _failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	SaveManager.set_setting("language", "en")
	SaveManager.set_setting("language_gate_seen", true)
	SaveManager.set_setting("reduce_motion", false)
	LocaleManager.set_language("en")
	await _check_splash()
	await _check_title_menu()
	await _check_pad_title_menu()
	await _check_opening(false, "en")
	await _check_opening(true, "ko")
	_check_static_budget()
	LocaleManager.set_language("en")
	_stop_test_audio()
	await get_tree().create_timer(0.25, true, false, true).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	if not _failures.is_empty():
		for failure in _failures:
			push_error("FIRST_30_SECONDS_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("FIRST_30_SECONDS_CHECK_OK gates=1 beats=3 budget=15.43s logo=image audio=1 reduced_motion=1 pad=1 notices=ledger")
	get_tree().quit(0)


func _check_splash() -> void:
	var splash := SPLASH_SCENE.instantiate()
	splash.set("_qa_disable_auto_advance", true)
	add_child(splash)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(int(splash.get_meta("launch_required_input_gates", -1)) == 0,
		"Publisher pre-roll introduced an input gate.")
	_expect(str(splash.get_meta("launch_next_scene", "")) == "res://scenes/StartMenu.tscn",
		"Publisher pre-roll does not hand off to StartMenu.")
	_expect(AudioManager.has_sound("publisher_sting"), "Publisher sting was not loaded.")
	var publisher_backdrop := splash.find_child("PublisherBackdrop", true, false) as ColorRect
	_expect(is_instance_valid(publisher_backdrop),
		"Publisher pre-roll is missing its dedicated white backdrop.")
	if is_instance_valid(publisher_backdrop):
		_expect(publisher_backdrop.color.is_equal_approx(Color.WHITE),
			"Publisher pre-roll backdrop is not pure white.")
	var mark := splash.find_child("JunpacLogo", true, false)
	_expect(mark != null, "Approved JUNPAC logo image is missing.")
	if mark != null:
		_expect(str(mark.get_meta("publisher_mark_kind", "")) == "image_asset",
			"Publisher mark is not tagged as an approved image asset.")
		_expect(bool(mark.get_meta("publisher_mark_transparent", false)),
			"Publisher mark lost its transparent surface contract.")
		_expect(str(mark.get_meta("publisher_mark_source", ""))
				== "res://assets/logos/junpac_games_logo_v2.png",
			"Publisher mark source drifted from the approved PNG.")
	_expect(_tree_uses_texture(splash, "junpac_games_logo_v2.png"),
		"Runtime launch tree does not use the approved JUNPAC PNG.")
	_expect(not _tree_uses_texture(splash, "junpac_games_logo.jpg"),
		"Runtime launch tree still references the JPEG publisher board.")
	await get_tree().create_timer(3.25).timeout
	_expect(str(splash.get_meta("launch_stage", "")) == "title_complete",
		"Launch title did not become interactive within the brand budget.")
	_expect(int(splash.get_meta("publisher_sting_play_count", 0)) == 1,
		"Publisher sting must play exactly once.")
	_expect(not _tree_uses_texture(splash, "gangnam_dream_keyart_cast_v1.png"),
		"Publisher sequence repeats the live menu painting.")
	splash.call("_go_to_start")
	_expect(int(splash.get_meta("launch_transition_requests", 0)) == 1,
		"Launch skip requested more than one scene transition.")
	_dispose(splash)
	await get_tree().process_frame


func _check_title_menu() -> void:
	# A connected controller selects pad hints at launch. Establish the
	# keyboard input source before the menu appears without skipping its gate.
	var keyboard_event := InputEventKey.new()
	keyboard_event.keycode = KEY_SHIFT
	keyboard_event.pressed = true
	ControllerHints.track_input_source(keyboard_event)
	LocaleManager.set_language("en")
	var menu := MENU_SCENE.instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(int(menu.get_meta("launch_required_input_gates", -1)) == 1,
		"Title must own the launch flow's only required input gate.")
	_expect(str(menu.get_meta("new_story_scene", "")) == "res://scenes/MainGame.tscn",
		"New Story did not enter the playable prologue directly.")
	var visible_text := _collect_text(menu)
	_expect("PRESS ANY KEY" in visible_text, "English title gate is missing its start prompt.")
	_expect(BuildInfoScript.identity_label(false) in visible_text,
		"Title menu does not expose the current game version and build ID.")
	if BuildFlavorScript.build_flavor_id() == "demo":
		_expect("24-WEEK DEMO" in visible_text,
			"Legacy demo title is indistinguishable from the full artifact.")
	elif BuildFlavorScript.build_flavor_id() == "full":
		_expect("24-WEEK DEMO" not in visible_text and "PLAYTEST" not in visible_text,
			"Full title inherited a demo/playtest artifact marker.")
	_expect(str(menu.get_meta("game_version", "")) == BuildInfoScript.GAME_VERSION,
		"Title menu game-version metadata drifted from BuildInfo.")
	_expect(str(menu.get_meta("build_id", "")) == BuildInfoScript.BUILD_ID,
		"Title menu build metadata drifted from BuildInfo.")
	for key in BuildInfoScript.artifact_identity():
		_expect(str(menu.get_meta(str(key), ""))
				== str(BuildInfoScript.artifact_identity()[key]),
			"Title artifact metadata drifted at %s." % key)
	_expect(not _contains_hangul(visible_text), "English title gate contains Hangul.")
	menu.call("_dismiss_splash")
	await get_tree().create_timer(0.30).timeout
	_expect(int(menu.get_meta("launch_required_input_gates", -1)) == 0,
		"Title gate did not clear after one input.")
	_expect(bool(menu.get_meta("launch_gate_dismissed", false)),
		"Title did not record its single dismissal.")
	var focused := get_viewport().gui_get_focus_owner()
	_expect(focused is Button, "Title commands did not restore controller focus.")
	await _check_third_party_notices(menu)
	_dispose(menu)
	await get_tree().process_frame


func _check_third_party_notices(menu: Control) -> void:
	menu.call("_open_settings_popup")
	await get_tree().process_frame
	var notices_button: Button = null
	for node in menu.find_children("*", "Button", true, false):
		if bool(node.get_meta("third_party_notices_control", false)):
			notices_button = node as Button
			break
	_expect(is_instance_valid(notices_button),
		"Title settings have no Third-Party Notices entry.")
	if not is_instance_valid(notices_button):
		menu.call("_close_settings_popup")
		return
	notices_button.grab_focus()
	notices_button.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var overlay := menu.find_child("ThirdPartyNoticesOverlay", true, false)
	_expect(is_instance_valid(overlay),
		"Third-Party Notices entry did not open its overlay.")
	if not is_instance_valid(overlay):
		menu.call("_close_settings_popup")
		return
	_expect(int(overlay.get_meta("component_entries", 0)) == 1,
		"Notice overlay engine count drifted from the generated ledger.")
	_expect(int(overlay.get_meta("font_families", 0)) == 6
			and int(overlay.get_meta("font_files", 0)) == 9,
		"Notice overlay font counts drifted from the generated ledger.")
	var audio_manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://assets/audio/AUDIO_SOURCE_MANIFEST.json"))
	var audio_sources: Dictionary = audio_manifest["libraries"]
	var audio_assets: Dictionary = audio_manifest["assets"]
	_expect(not audio_sources.is_empty() and not audio_assets.is_empty()
			and int(overlay.get_meta("audio_sources", 0)) == audio_sources.size()
			and int(overlay.get_meta("audio_assets", 0)) == audio_assets.size()
			and int(overlay.get_meta(
				"attribution_required_audio_sources", 0)) == 1,
		"Notice overlay audio counts drifted from the generated ledger.")
	var initial_text := _collect_text(overlay)
	_expect("Godot Engine" in initial_text and "MIT License" in initial_text
			and "Permission is hereby granted" in initial_text
			and "GODOT_ENGINE_COPYRIGHT.txt" in initial_text
			and "thirdparty/freetype" in initial_text,
		"Engine MIT or bundled-component notices are not reachable in-game.")
	menu.call("_set_third_party_notice_section", 1)
	await get_tree().process_frame
	var font_text := _collect_text(overlay)
	_expect("Pretendard" in font_text and "Noto Sans JP" in font_text
			and "Noto Color Emoji" in font_text and "Nanum Pen" in font_text
			and "SIL Open Font License 1.1" in font_text
			and "https://github.com/orioncactus/pretendard" in font_text,
		"Generated font notices or OFL text are not reachable in-game.")
	menu.call("_set_third_party_notice_section", 2)
	await get_tree().process_frame
	var audio_text := _collect_text(overlay)
	_expect("Alexander Holm" in audio_text and "CC BY 3.0" in audio_text
			and "D4XX" in audio_text and "CC0 1.0" in audio_text
			and "https://creativecommons.org/publicdomain/zero/1.0/" in audio_text,
		"Required audio attribution is not reachable in-game.")
	_expect("dmsb11" in audio_text and "https://freesound.org/s/727111/" in audio_text,
		"The new Seoul subway field recording credit is not reachable in-game.")
	_expect("16F_Panska_TisonD" in audio_text and "https://freesound.org/s/499182/" in audio_text,
		"The document scanner recording credit is not reachable in-game.")
	_expect("15GPanskaZacekSamuel" in audio_text and "https://freesound.org/s/461806/" in audio_text,
		"The ballpoint-writing recording credit is not reachable in-game.")
	_expect(not _contains_hangul(audio_text),
		"English third-party audio notices contain Hangul.")
	# Font notices contain the bundled full OFL bodies; return to that section
	# before enforcing the tagged long-form readability floor.
	menu.call("_set_third_party_notice_section", 1)
	await get_tree().process_frame
	var scroll := overlay.find_child("ThirdPartyNoticesScroll", true, false) as ScrollContainer
	_expect(is_instance_valid(scroll) and scroll.size.x > 400.0
			and scroll.size.y > 160.0,
		"Notice reference area does not fit the current viewport.")
	var content_margin := overlay.find_child(
		"ThirdPartyNoticesContentMargin", true, false) as MarginContainer
	var content := overlay.find_child(
		"ThirdPartyNoticesContent", true, false) as VBoxContainer
	_expect(is_instance_valid(content_margin) and is_instance_valid(content),
		"Notice reference area has no padded content host.")
	if is_instance_valid(scroll) and is_instance_valid(content):
		var scroll_rect := scroll.get_global_rect()
		var content_rect := content.get_global_rect()
		_expect(content_rect.position.x >= scroll_rect.position.x + 12.0
				and content_rect.end.x <= scroll_rect.end.x - 12.0
				and content_rect.position.y >= scroll_rect.position.y + 8.0,
			"Notice copy is flush with its scroll focus frame.")
	var legal_bodies := overlay.find_children("*", "Label", true, false).filter(
		func(node: Node) -> bool:
			return bool(node.get_meta("third_party_notice_legal_body", false)))
	_expect(not legal_bodies.is_empty(),
		"Notice surface exposes no tagged full-license body.")
	for raw_body in legal_bodies:
		var legal_body := raw_body as Label
		_expect(legal_body.get_theme_font_size("font_size") >= 14,
			"Notice full-license copy fell below the 14px readability floor.")
	var focus_frame := overlay.find_child(
		"ThirdPartyNoticesScrollFrame", true, false) as Panel
	_expect(is_instance_valid(scroll)
			and bool(scroll.get_meta("third_party_notice_scroll_focus", false))
			and scroll.focus_mode == Control.FOCUS_ALL
			and is_instance_valid(focus_frame)
			and focus_frame.has_theme_stylebox_override("panel")
			and focus_frame.has_meta("third_party_notice_focus_active"),
		"Notice scroll area has no visible controller-focus contract.")
	menu.call("_close_third_party_notices")
	await get_tree().process_frame
	_expect(get_viewport().gui_get_focus_owner() == notices_button,
		"Closing notices did not restore focus to the settings entry.")
	menu.call("_close_settings_popup")
	await get_tree().process_frame


func _check_pad_title_menu() -> void:
	get_tree().remove_meta("title_entered")
	ControllerHints.force_brand_for_qa(ControllerHints.Brand.PLAYSTATION)
	LocaleManager.set_language("en")
	var menu := MENU_SCENE.instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	var visible_text := _collect_text(menu)
	_expect("[%s]  START" % ControllerHints.south() in visible_text,
		"PlayStation title gate does not expose the South-button start prompt.")
	_expect("PRESS ANY KEY" not in visible_text,
		"Pad title gate still asks for a keyboard key.")
	menu.call("_dismiss_splash")
	await get_tree().create_timer(0.30).timeout
	var focused := get_viewport().gui_get_focus_owner()
	_expect(focused is Button, "Pad title dismissal did not restore command focus.")
	_dispose(menu)
	ControllerHints.clear_qa_override()
	await get_tree().process_frame


func _check_opening(reduced_motion: bool, language: String) -> void:
	LocaleManager.set_language(language)
	var opening := OPENING_SCENE.instantiate()
	opening.set("_qa_disable_autoplay", true)
	opening.set("_qa_force_reduced_motion", reduced_motion)
	opening.set("_qa_suppress_transition", true)
	add_child(opening)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(int(opening.get_meta("opening_beat_count", 0)) == 3,
		"Opening must stay at three beats or fewer.")
	_expect(int(opening.get_meta("opening_required_input_gates", -1)) == 0,
		"Opening added a second mandatory input gate.")
	_expect(str(opening.get_meta("opening_skip_target", "")) == "res://scenes/MainGame.tscn",
		"Opening skip does not enter the playable game.")
	_expect(bool(opening.get_meta("opening_reduced_motion", false)) == reduced_motion,
		"Opening did not honor Reduce Motion.")
	_expect(bool(opening.get_meta("opening_camera_motion", true)) != reduced_motion,
		"Opening camera-depth fallback does not match Reduce Motion.")
	var image := opening.get("_current_image") as TextureRect
	_expect(is_instance_valid(image) and image.texture != null,
		"Opening beat is not a full-bleed illustrated frame.")
	if is_instance_valid(image):
		_expect(image.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED,
			"Opening image is not aspect-covered full bleed.")
		if reduced_motion:
			_expect(image.scale.is_equal_approx(Vector2.ONE),
				"Reduce Motion opening still applies camera scaling.")
	var atmosphere := opening.find_child("OpeningAtmosphere", true, false)
	var profile: Dictionary = atmosphere.get("current_profile") if atmosphere != null else {}
	_expect(str(profile.get("effect", "")) == "city_light",
		"Opening first beat lost its authored city-light layer.")
	if reduced_motion:
		_expect(str(profile.get("camera", "")) == "none",
			"Reduce Motion did not disable the Living Scene camera.")
	else:
		_expect(str(profile.get("camera", "")).begins_with("living_"),
			"Opening lacks a cinematic camera profile.")
		_expect(float(profile.get("motion_scale", 0.0)) > 0.5,
			"Opening atmosphere is configured as static.")
	var text := _collect_text(opening)
	if language == "en":
		_expect("2026. Seoul." in text, "English opening lost its first beat.")
		_expect(not _contains_hangul(text), "English opening contains Hangul.")
	else:
		_expect("2026년, 서울." in text, "Korean opening lost its first beat.")
	opening.call("_finish_opening")
	_expect(int(opening.get_meta("opening_transition_requests", 0)) == 1,
		"Opening skip did not request exactly one transition.")
	_dispose(opening)
	await get_tree().process_frame


func _check_static_budget() -> void:
	var splash_constants: Dictionary = (load("res://scenes/SplashScreen.gd") as Script).get_script_constant_map()
	var opening_constants: Dictionary = (load("res://scenes/OpeningCinematic.gd") as Script).get_script_constant_map()
	var brand_seconds := float(splash_constants.get("BRAND_SEQUENCE_SECONDS", 999.0))
	var opening_seconds := float(opening_constants.get("OPENING_MAX_SECONDS", 999.0))
	_expect(brand_seconds <= 5.0, "Publisher/title pre-roll exceeds five seconds.")
	_expect(opening_seconds <= 14.0, "New-story opening exceeds fourteen seconds.")
	_expect(brand_seconds + opening_seconds <= 20.0,
		"Authored launch motion exceeds the first-30-second interaction budget.")
	_expect(int(splash_constants.get("LAUNCH_REQUIRED_INPUT_GATES", -1))
			+ int((load("res://scenes/StartMenu.gd") as Script).get_script_constant_map().get(
				"LAUNCH_REQUIRED_INPUT_GATES", -1))
			+ int(opening_constants.get("OPENING_REQUIRED_INPUT_GATES", -1)) == 1,
		"Launch flow must contain exactly one required input gate.")


func _tree_uses_texture(node: Node, file_name: String) -> bool:
	if node is TextureRect:
		var texture := (node as TextureRect).texture
		if _texture_uses_file(texture, file_name):
			return true
	for child in node.get_children():
		if _tree_uses_texture(child, file_name):
			return true
	return false


func _texture_uses_file(texture: Texture2D, file_name: String) -> bool:
	if texture == null:
		return false
	if texture.resource_path.ends_with(file_name):
		return true
	if texture is AtlasTexture:
		var atlas := (texture as AtlasTexture).atlas
		return atlas != null and atlas.resource_path.ends_with(file_name)
	return false


func _collect_text(node: Node) -> String:
	var parts: Array[String] = []
	_collect_text_into(node, parts)
	return "\n".join(parts)


func _collect_text_into(node: Node, parts: Array[String]) -> void:
	if node is Label:
		parts.append((node as Label).text)
	elif node is Button:
		parts.append((node as Button).text)
	elif node is RichTextLabel:
		parts.append((node as RichTextLabel).text)
	for child in node.get_children():
		_collect_text_into(child, parts)


func _contains_hangul(text: String) -> bool:
	for index in range(text.length()):
		var codepoint := text.unicode_at(index)
		if (codepoint >= 0xAC00 and codepoint <= 0xD7A3) \
				or (codepoint >= 0x1100 and codepoint <= 0x11FF) \
				or (codepoint >= 0x3130 and codepoint <= 0x318F):
			return true
	return false


func _dispose(node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _stop_test_audio() -> void:
	BGMPlayer.stop()
	for owner in [AudioManager, BGMPlayer]:
		for child in owner.get_children():
			if child is AudioStreamPlayer:
				(child as AudioStreamPlayer).stop()
				(child as AudioStreamPlayer).stream = null


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
