extends Control

const BuildInfoScript := preload("res://systems/BuildInfo.gd")

const NEXT_SCENE := "res://scenes/StartMenu.tscn"
const BRAND_SEQUENCE_SECONDS := 1.43
const LAUNCH_REQUIRED_INPUT_GATES := 0
const JUNPAC_LOGO_PATH := "res://assets/logos/junpac_games_logo_v2.png"
const JUNPAC_LOGO_REGION := Rect2(132.0, 300.0, 760.0, 360.0)
const JUNPAC_LOGO_DISPLAY_SIZE := Vector2(560.0, 265.0)

var _transitioning: bool = false
var _language_gate: Control = null
var _language_gate_active: bool = false
var _language_choice_locked: bool = false
var _language_buttons: Dictionary = {}
var _force_language_gate_for_qa: bool = false
var _qa_disable_auto_transition: bool = false
var _qa_disable_auto_advance: bool = false
var _sequence_generation: int = 0
var _transition_request_count: int = 0

var _publisher_backdrop: ColorRect
var _publisher_logo: Control

var _font: Font
var _font_bold: Font

func _load_fonts():
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()
	FontKit.attach_emoji_fallback(_font)
	FontKit.attach_emoji_fallback(_font_bold)

func _apply_font(lbl: Label, bold: bool = false):
	var f = _font_bold if bold else _font
	if f:
		lbl.add_theme_font_override("font", f)

func _ready():
	_load_fonts()
	var saved_language := str(SaveManager.get_setting("language", ""))
	if saved_language in LocaleManager.get_selectable_languages():
		LocaleManager.set_language(saved_language)
	BuildInfoScript.apply_window_title(get_window(), false, LocaleManager.is_english())
	SceneTransition.fade_in()
	if _force_language_gate_for_qa or saved_language not in LocaleManager.get_selectable_languages() \
			or not bool(SaveManager.get_setting("language_gate_seen", false)):
		_build_language_gate(saved_language)
		return
	_begin_brand_sequence()

func _begin_brand_sequence() -> void:
	_build_ui()
	set_meta("launch_stage", "publisher")
	set_meta("launch_required_input_gates", LAUNCH_REQUIRED_INPUT_GATES)
	set_meta("launch_next_scene", NEXT_SCENE)
	_run_sequence()

func _build_language_gate(saved_language: String = "") -> void:
	_language_gate_active = true
	_language_choice_locked = false
	_language_buttons.clear()

	_language_gate = Control.new()
	_language_gate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_language_gate.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_language_gate)

	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color("#050608")
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_language_gate.add_child(black)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 32
	center.offset_right = -32
	center.offset_top = 32
	center.offset_bottom = -32
	_language_gate.add_child(center)

	var panel := PanelContainer.new()
	var community_languages := LocaleManager.get_selectable_languages().filter(
		func(code: String): return code in ["ja", "zh-CN", "zh-TW"])
	panel.custom_minimum_size = Vector2(670, 420 if not community_languages.is_empty() else 330)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#0a0c11", 0.96)
	panel_style.border_color = Color("#343b46")
	panel_style.set_border_width_all(1)
	panel_style.border_width_top = 3
	panel_style.set_corner_radius_all(6)
	panel_style.content_margin_left = 46
	panel_style.content_margin_right = 46
	panel_style.content_margin_top = 38
	panel_style.content_margin_bottom = 34
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	var eyebrow := Label.new()
	eyebrow.text = "FIRST SETUP"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.add_theme_color_override("font_color", Color("#7c8795"))
	_apply_font(eyebrow, true)
	content.add_child(eyebrow)

	var title := Label.new()
	title.text = "LANGUAGE  /  언어"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#eef2f6"))
	_apply_font(title, true)
	content.add_child(title)

	var instruction := Label.new()
	instruction.text = "게임에서 사용할 언어를 선택하세요.\nChoose the language used in the game."
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 15)
	instruction.add_theme_color_override("font_color", Color("#a6afbb"))
	instruction.add_theme_constant_override("line_spacing", 5)
	_apply_font(instruction)
	content.add_child(instruction)

	content.add_child(UIStyle.make_ai_translation_notice(true))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	content.add_child(spacer)

	var choices := HBoxContainer.new()
	choices.alignment = BoxContainer.ALIGNMENT_CENTER
	choices.add_theme_constant_override("separation", 14)
	content.add_child(choices)

	var korean := _language_choice_button("한국어", "KO")
	var english := _language_choice_button("English", "EN")
	korean.pressed.connect(_select_language.bind("ko"))
	english.pressed.connect(_select_language.bind("en"))
	choices.add_child(korean)
	choices.add_child(english)
	_language_buttons = {"ko": korean, "en": english}

	if not community_languages.is_empty():
		var community_row := HBoxContainer.new()
		community_row.alignment = BoxContainer.ALIGNMENT_CENTER
		community_row.add_theme_constant_override("separation", 10)
		content.add_child(community_row)
		for code: String in community_languages:
			var language_button := _language_choice_button(LocaleManager.get_language_display_name(code), code)
			language_button.custom_minimum_size = Vector2(166, 62)
			match code:
				"ja": language_button.text = "日本語 — AI支援翻訳"
				"zh-CN": language_button.text = "简体中文 — AI 辅助翻译"
				"zh-TW": language_button.text = "繁體中文 — AI 輔助翻譯"
			language_button.add_theme_font_override("font", FontKit.language_name_font(code))
			language_button.pressed.connect(_select_language.bind(code))
			community_row.add_child(language_button)
			_language_buttons[code] = language_button

	var extra_languages := LocaleManager.get_selectable_languages().filter(
		func(code: String): return code not in ["ko", "en", "ja", "zh-CN", "zh-TW"])
	if not extra_languages.is_empty():
		var packs := MenuButton.new()
		packs.text = "＋  언어 팩 / Language packs"
		# Native names let the player find a pack before the UI language is set.
		for code: String in extra_languages:
			packs.get_popup().add_item(LocaleManager.get_language_display_name(code))
			_language_buttons[code] = packs
		packs.get_popup().id_pressed.connect(func(id: int): _select_language(extra_languages[id]))
		packs.focus_mode = Control.FOCUS_ALL
		content.add_child(packs)

	var note := Label.new()
	note.text = "설정에서 언제든 변경할 수 있습니다.  /  You can change this later in Settings."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color("#68727f"))
	_apply_font(note)
	content.add_child(note)

	var preferred := saved_language
	if preferred not in LocaleManager.get_selectable_languages():
		preferred = "ko" if TranslationServer.get_locale().to_lower().begins_with("ko") else "en"
	call_deferred("_focus_language_button", preferred)

func _language_choice_button(label_text: String, code: String) -> Button:
	var button := Button.new()
	button.text = "%s\n%s" % [label_text, code]
	button.custom_minimum_size = Vector2(250, 74)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("#d9dfe7"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	button.add_theme_color_override("font_focus_color", Color("#ffffff"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#11151c")
	normal.border_color = Color("#303744")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	var hover := normal.duplicate()
	hover.bg_color = Color("#191f28")
	hover.border_color = Color("#8d99a8")
	var focus := normal.duplicate()
	focus.bg_color = Color("#171c24")
	focus.border_color = Color("#eef2f6")
	focus.set_border_width_all(2)
	var pressed := focus.duplicate()
	pressed.bg_color = Color("#0d1016")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("pressed", pressed)
	return button

func _focus_language_button(lang: String) -> void:
	var button: Button = _language_buttons.get(lang) as Button
	if button != null and is_instance_valid(button):
		button.grab_focus()

func _select_language(lang: String) -> void:
	if _language_choice_locked or lang not in LocaleManager.get_selectable_languages():
		return
	_language_choice_locked = true
	LocaleManager.set_language(lang)
	BuildInfoScript.apply_window_title(get_window(), false, LocaleManager.is_english())
	SaveManager.set_setting("language_gate_seen", true)
	for raw_button in _language_buttons.values():
		var button := raw_button as Button
		if button != null:
			button.disabled = true
	var tween := create_tween()
	tween.tween_property(_language_gate, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	await tween.finished
	if is_instance_valid(_language_gate):
		_language_gate.queue_free()
	await get_tree().process_frame
	_language_gate = null
	_language_gate_active = false
	if _force_language_gate_for_qa:
		return
	_begin_brand_sequence()

# ── UI 구성 ──────────────────────────────────────────────────────────────
func _build_ui():
	# 1. 검정 베이스
	var bg = ColorRect.new()
	bg.color = Color("#000000")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_publisher_backdrop = ColorRect.new()
	_publisher_backdrop.name = "PublisherBackdrop"
	_publisher_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_publisher_backdrop.color = Color("#ffffff")
	_publisher_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_publisher_backdrop)

	# 5. The publisher pre-roll is an overlay, never a layout spacer that moves
	# the title after it fades.
	var publisher_center := CenterContainer.new()
	publisher_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	publisher_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(publisher_center)
	_publisher_logo = _build_junpac_logo()
	publisher_center.add_child(_publisher_logo)

func _build_junpac_logo() -> Control:
	var mark := TextureRect.new()
	mark.name = "JunpacLogo"
	mark.custom_minimum_size = JUNPAC_LOGO_DISPLAY_SIZE
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var source := load(JUNPAC_LOGO_PATH) as Texture2D
	if source != null:
		var crop := AtlasTexture.new()
		crop.atlas = source
		crop.region = JUNPAC_LOGO_REGION
		mark.texture = crop
	mark.set_meta("publisher_mark_kind", "image_asset")
	mark.set_meta("publisher_mark_transparent", true)
	mark.set_meta("publisher_mark_source", JUNPAC_LOGO_PATH)
	mark.modulate = Color(1, 1, 1, 0.0)
	return mark

# ── 애니메이션 시퀀스 ──────────────────────────────────────────────────
func _run_sequence():
	_sequence_generation += 1
	var generation := _sequence_generation
	# A quiet owned sting and the approved transparent wordmark open the game.
	AudioManager.play("publisher_sting")
	set_meta("publisher_sting_play_count", 1)
	_fade_in(_publisher_logo, 0.42)
	await get_tree().create_timer(1.15).timeout
	if generation != _sequence_generation or _transitioning:
		return
	_fade_out(_publisher_logo, 0.28)
	_fade_out(_publisher_backdrop, 0.28)
	await get_tree().create_timer(0.28).timeout
	if generation != _sequence_generation or _transitioning:
		return

	set_meta("launch_stage", "title_complete")
	if _qa_disable_auto_advance:
		return
	_go_to_start()

func _fade_in(node: Control, duration: float, target_alpha: float = 1.0):
	var tw = create_tween()
	tw.tween_property(node, "modulate", Color(1, 1, 1, target_alpha), duration)

func _fade_out(node: Control, duration: float):
	var tw = create_tween()
	tw.tween_property(node, "modulate", Color(1, 1, 1, 0.0), duration)

# ── 전환 ─────────────────────────────────────────────────────────────────
func _go_to_start():
	if _transitioning:
		return
	if _qa_disable_auto_transition:
		return
	_transitioning = true
	_sequence_generation += 1
	_transition_request_count += 1
	set_meta("launch_stage", "leaving")
	set_meta("launch_transition_requests", _transition_request_count)
	if _qa_disable_auto_advance:
		return
	SceneTransition.go(NEXT_SCENE)

func _input(event):
	if _transitioning:
		return
	if _language_gate_active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_go_to_start()
	elif event is InputEventMouseButton and event.pressed:
		_go_to_start()
	elif event is InputEventJoypadButton and event.pressed:
		_go_to_start()
