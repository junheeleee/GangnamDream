extends Node
## UIStyle — 강남드림 전역 UI 스타일 시스템
##
## locale-aware 폰트 + 색상 팔레트 + 스타일박스 헬퍼를 중앙 관리.
## MainGame, StartMenu 등 모든 씬에서 UIStyle.font_regular 등으로 접근.

# ── 색상 팔레트 ──────────────────────────────────────────────────
const Brand := preload("res://assets/branding/GangnamPalette.gd")
const C_BG_BASE       := "#0c0c10"
const C_BG_PANEL      := Brand.INK_HEX
const C_BG_PANEL_ALT  := "#13131f"
const C_BORDER        := "#1e1e2e"
const C_BORDER_SUBTLE := "#252535"
const C_BORDER_ACCENT := "#2e2e4a"

const C_TEXT_PRIMARY   := Brand.PAPER_HEX
const C_TEXT_SECONDARY := "#a0aec0"
const C_TEXT_MUTED     := "#5a6075"
const C_TEXT_DISABLED  := "#3a3a50"

const C_ACCENT_BLUE    := "#c9a227"   # 앤틱 골드 (포커스/하이라이트)
const C_ACCENT_GREEN   := "#00c896"
const C_ACCENT_GOLD    := "#f0b429"
const C_ACCENT_PURPLE  := "#a78bfa"
const C_ACCENT_RED     := "#ff4444"
const C_ACCENT_ORANGE  := "#f97316"

const C_BTN_PRIMARY    := "#2a1e05"   # 다음 달 (어두운 골드)
const C_BTN_ACTION     := "#3a2c0a"   # 선택지 (골드 다크)
const C_BTN_DANGER     := "#dc2626"   # 위험
const C_BTN_DISABLED   := "#1a1a28"

# ── Gangnam Ink 타이포·재질 토큰 ──────────────────────────────
# 본문을 선명하게 두고, 의미 있는 표면에만 최대 2px의 물성을 준다.
const INK_TEXT_DEPTH_PX := 1
const INK_SURFACE_DEPTH_MAX_PX := 2
const INK_SURFACE_OFFSET_MAX_PX := 1
const MATERIAL_PRESS_TRAVEL_PX := 1
const MATERIAL_PRESS_DURATION_SEC := 0.055

# ── 폰트 레퍼런스 (로드 후 할당) ──────────────────────────────────
var font_regular:  Font = null
var font_semibold: Font = null
var font_bold:     Font = null

# ── UI 재질 (DECISIONS 2026-12-01, UI_ART_DIRECTION 재질 원칙) ─────
# 패널·버튼은 배경과 같은 종이 입자를 입는다. 셰이더는 글자·아이콘·그림을
# 건드리지 않고 스타일박스 면과 테두리에만 결을 준다. 모서리는 종이 가장자리처럼
# 거의 각지게 둔다. 원본 질감이 생기면 이 한 곳에서 교체한다.
const UI_MATERIAL_SHADER := preload("res://assets/shaders/ui_material.gdshader")
const UI_MATERIAL_MAX_RADIUS := 2
const UI_INK_FOCUS := "#e9dfc6"
const UI_MATERIAL_STYLE_NAMES: Array[String] = [
	"panel", "normal", "hover", "pressed", "focus", "disabled", "hover_pressed",
	"normal_mirrored", "hover_mirrored", "pressed_mirrored", "disabled_mirrored"]
const UI_ACTIVITY_SCRIPTS: Array[String] = [
	"TradingFloor", "JeongseonCasino", "HoldemClub", "BlackjackTable", "BaccaratTable",
	"RouletteTable", "SlotMachineGame", "BigWheelGame", "DaiSaiTable", "RaceTrack", "ArubaGame"]
const UI_ACTIVITY_GROUP := &"ui_activity_surface"
var _document_material: ShaderMaterial = null
var _paper_material: ShaderMaterial = null
var _activity_material: ShaderMaterial = null

# ── 초기화 ───────────────────────────────────────────────────────
func _ready():
	_load_fonts()
	call_deferred("_bind_locale_font_route")
	_paper_material = ShaderMaterial.new()
	_paper_material.shader = UI_MATERIAL_SHADER
	_document_material = _paper_material.duplicate()
	_document_material.set_shader_parameter("texture_strength", 1.0)
	_activity_material = ShaderMaterial.new()
	_activity_material.shader = UI_MATERIAL_SHADER
	_activity_material.set_shader_parameter("fiber_amount", 0.0)
	_activity_material.set_shader_parameter("blotch_amount", 0.03)
	_activity_material.set_shader_parameter("grain_amount", 0.06)
	get_tree().node_added.connect(_on_ui_node_added)

## 패널·버튼이 트리에 들어오면 재질을 입힌다. 스타일 덮어쓰기는 보통 add_child
## 앞뒤로 섞여 있으므로 지연 호출과 theme_changed에서 모서리를 다시 맞춘다.
func _on_ui_node_added(node: Node) -> void:
	# Tables and the market are embedded under the story or MainGame. Mark the
	# actual venue so its siblings (including the activity menu) keep their paper.
	if node is Control:
		var script := node.get_script() as Script
		if script != null and script.resource_path.get_file().get_basename() in UI_ACTIVITY_SCRIPTS:
			node.add_to_group(UI_ACTIVITY_GROUP)
	if not (node is Button or node is Panel or node is PanelContainer):
		return
	var control := node as Control
	if not control.has_meta("ui_material_watch"):
		control.set_meta("ui_material_watch", true)
		control.theme_changed.connect(_normalize_ui_corners_by_id.bind(control.get_instance_id()))
	# Pass the id: a node freed before the deferred call must not reach a typed
	# Control parameter (Godot reports that as an error on stderr).
	call_deferred("_apply_ui_material_by_id", control.get_instance_id())

func _apply_ui_material_by_id(instance_id: int) -> void:
	var object := instance_from_id(instance_id)
	if object is Control:
		_apply_ui_material(object as Control)

func _apply_ui_material(control: Control) -> void:
	if not is_instance_valid(control) or control.has_meta("ui_material_skip"):
		return
	if control.material == null or control.material == _paper_material or control.material == _activity_material:
		var in_activity := _inside_activity_surface(control)
		control.material = _activity_material if in_activity else _paper_material
		control.set_meta("ui_material_family", "activity" if in_activity else "paper")
	_normalize_ui_corners(control)

func _normalize_ui_corners_by_id(instance_id: int) -> void:
	var object := instance_from_id(instance_id)
	if object is Control:
		_normalize_ui_corners(object as Control)

func _normalize_ui_corners(control: Control) -> void:
	if not is_instance_valid(control) or control.has_meta("ui_material_skip"):
		return
	var is_button := control is Button
	var in_activity := _inside_activity_surface(control)
	for style_name in UI_MATERIAL_STYLE_NAMES:
		if not control.has_theme_stylebox_override(style_name):
			continue
		var box := control.get_theme_stylebox(style_name)
		if box is StyleBoxFlat:
			var flat := box as StyleBoxFlat
			if flat.has_meta("ui_material_shaped"):
				continue
			flat.set_meta("ui_material_shaped", true)
			# One change notification per box: each property setter would
			# otherwise redraw and re-measure every control sharing it.
			var before := _flat_shape_signature(flat)
			flat.set_block_signals(true)
			for corner in 4:
				if flat.get_corner_radius(corner) > UI_MATERIAL_MAX_RADIUS:
					flat.set_corner_radius(corner, UI_MATERIAL_MAX_RADIUS)
			if is_button and not in_activity:
				_shape_paper_button_box(flat, style_name, control)
			flat.set_block_signals(false)
			if _flat_shape_signature(flat) != before:
				flat.emit_changed()

func _flat_shape_signature(flat: StyleBoxFlat) -> Array:
	return [
		flat.corner_radius_top_left, flat.corner_radius_top_right,
		flat.corner_radius_bottom_right, flat.corner_radius_bottom_left,
		flat.border_width_left, flat.border_width_top,
		flat.border_width_right, flat.border_width_bottom,
		flat.border_color, flat.bg_color]

## 평면 웹 버튼의 1px 테두리를 걷고 종이 탭처럼 아랫변 그림자만 남긴다.
## 포커스는 같은 대상에 찍는 잉크 밑줄이다(호버와 포커스는 같은 대상).
func _shape_paper_button_box(flat: StyleBoxFlat, style_name: String, control: Control) -> void:
	if style_name == "focus" or style_name == "hover":
		var bordered := flat.border_width_left > 0 or flat.border_width_top > 0 \
				or flat.border_width_right > 0 or flat.border_width_bottom > 0
		if style_name == "hover" and not bordered:
			return
		var surface := Brand.INK
		var normal := control.get_theme_stylebox("normal") as StyleBoxFlat
		if normal != null:
			surface = surface.blend(normal.bg_color)
		if flat != normal and flat.draw_center:
			surface = surface.blend(flat.bg_color)
		flat.border_color = Brand.focus_on(surface)
		flat.border_width_left = 0
		flat.border_width_top = 0
		flat.border_width_right = 0
		flat.border_width_bottom = 3
		return
	var uniform_thin := flat.border_width_left <= 1 and flat.border_width_top <= 1 \
			and flat.border_width_right <= 1 and flat.border_width_bottom <= 1
	if not uniform_thin:
		return
	flat.border_width_left = 0
	flat.border_width_top = 0
	flat.border_width_right = 0
	flat.border_width_bottom = 1
	# Keep the authored border colour: screens use it as a category signal
	# (e.g. the planner's cafe card must match ordinary recovery). Only the
	# box outline becomes a paper-edge line.
	if flat.bg_color != Brand.INK and flat.bg_color.a > 0.05 and flat.bg_color.get_luminance() < 0.12:
		flat.bg_color = flat.bg_color.lightened(0.05)

func _inside_activity_surface(control: Control) -> bool:
	var owner_node: Node = control
	while owner_node != null:
		if owner_node.is_in_group(UI_ACTIVITY_GROUP):
			return true
		owner_node = owner_node.get_parent()
	return false

func ui_material_for(family: String = "paper") -> ShaderMaterial:
	if family == "document":
		return _document_material
	return _activity_material if family == "activity" else _paper_material

func _load_fonts():
	font_regular  = FontKit.ui_regular()
	font_semibold = FontKit.ui_semibold()
	font_bold     = FontKit.ui_bold()
	# 전역 fallback 설정 → 폰트 오버라이드 없는 라벨도 한국어 표시
	if font_regular:
		ThemeDB.fallback_font      = font_regular
		ThemeDB.fallback_font_size = 15

	# CanvasLayers and Node-based popup hosts start new theme inheritance
	# chains. Set the built-in Control defaults once for every such chain.
	var theme := ThemeDB.get_default_theme()
	theme.default_font = font_regular
	for type_name in [&"Label", &"LineEdit", &"TextEdit", &"Tree", &"ItemList"]:
		theme.set_font(&"font", type_name, font_regular)
	for type_name in [&"Button", &"OptionButton", &"PopupMenu"]:
		theme.set_font(&"font", type_name, font_semibold)
	theme.set_font(&"normal_font", &"RichTextLabel", font_regular)
	theme.set_font(&"bold_font", &"RichTextLabel", font_bold)

func _bind_locale_font_route() -> void:
	var locale_manager := get_node_or_null("/root/LocaleManager")
	if locale_manager == null:
		return
	FontKit.configure_language(str(locale_manager.language))
	var callback := Callable(self, "_on_font_language_changed")
	if not locale_manager.language_changed.is_connected(callback):
		locale_manager.language_changed.connect(callback)

func _on_font_language_changed(language: String) -> void:
	FontKit.configure_language(language)

func make_ai_translation_notice(centered: bool = false) -> Label:
	var notice := Label.new()
	notice.text = LocaleManager.ui(
		"일본어·중국어(간체·번체)는 AI 보조 번역을 사용합니다.",
		"Japanese and Chinese (Simplified/Traditional) use AI-assisted translation.")
	notice.set_meta("ai_translation_notice", true)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notice.focus_mode = Control.FOCUS_NONE
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 14)
	notice.add_theme_color_override("font_color", Color(C_TEXT_SECONDARY))
	apply_font(notice)
	return notice

# ── 스타일박스 헬퍼 ──────────────────────────────────────────────
func panel_style(bg: String, border: String = C_BORDER, radius: int = 8) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.border_color = Color(border)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left   = 14
	s.content_margin_right  = 14
	s.content_margin_top    = 10
	s.content_margin_bottom = 10
	return s

## Text on a hands-on story beat: one size and one ink for a label or button.
func beat_text(control: Control, font_size: int, color: Color) -> void:
	control.add_theme_font_size_override("font_size", font_size)
	control.add_theme_color_override("font_color", color)

## Panel container for a hands-on story beat.
func beat_panel(panel: PanelContainer, bg: Color, margins: Vector4) -> void:
	panel.add_theme_stylebox_override("panel", beat_surface(bg, margins))

## Surface for hands-on story beats (pads, pages, tags): near-square paper or
## steel, no outline. Margins are left, top, right, bottom.
func beat_surface(bg: Color, margins: Vector4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(UI_MATERIAL_MAX_RADIUS)
	s.content_margin_left = margins.x
	s.content_margin_top = margins.y
	s.content_margin_right = margins.z
	s.content_margin_bottom = margins.w
	return s

func btn_style(bg: String, radius: int = 6) -> StyleBoxFlat:
	var s := beat_surface(Color(bg), Vector4(14, 8, 14, 8))
	s.set_corner_radius_all(radius)
	return s

## Settings sliders use the same accent for the active track and keyboard/pad thumb.
func apply_slider_accent(slider: Slider) -> void:
	var rest := slider.self_modulate
	slider.focus_entered.connect(func(): slider.self_modulate = rest * Brand.GOLD)
	slider.focus_exited.connect(func(): slider.self_modulate = rest)

func btn_disabled_style() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(C_BTN_DISABLED)
	s.border_color = Color("#252535")
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.content_margin_left   = 14
	s.content_margin_right  = 14
	s.content_margin_top    = 8
	s.content_margin_bottom = 8
	return s

func btn_focus_style() -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)          # 투명
	s.border_color = Color(C_ACCENT_BLUE)
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	return s

## Third-party notices are a dense legal surface, but they still belong to the
## shared Gangnam Ink material system. Keep their spacing and focus treatment
## here so the screen does not grow a private palette or theme vocabulary.
func apply_notice_margin(container: MarginContainer) -> void:
	container.add_theme_constant_override("margin_left", 24)
	container.add_theme_constant_override("margin_right", 24)
	container.add_theme_constant_override("margin_top", 22)
	container.add_theme_constant_override("margin_bottom", 22)

func apply_notice_content_margin(container: MarginContainer) -> void:
	# ScrollContainer does not inherit the outer panel's content margins. Keep
	# section headings, rules, cards, and long legal copy clear of its focus frame.
	container.add_theme_constant_override("margin_left", 16)
	container.add_theme_constant_override("margin_right", 16)
	container.add_theme_constant_override("margin_top", 10)
	container.add_theme_constant_override("margin_bottom", 14)

func apply_notice_spacing(container: Control, separation: int) -> void:
	container.add_theme_constant_override("separation", separation)

func apply_notice_panel(panel: PanelContainer, compact: bool = false) -> void:
	var style := panel_style(
		C_BG_PANEL_ALT if compact else C_BG_PANEL,
		C_BORDER_ACCENT,
		5 if compact else 6)
	style.border_width_left = 3 if compact else 4
	style.content_margin_left = 14 if compact else 24
	style.content_margin_right = 14 if compact else 24
	style.content_margin_top = 11 if compact else 18
	style.content_margin_bottom = 11 if compact else 18
	panel.add_theme_stylebox_override("panel", style)

func apply_notice_scroll_frame(frame: Panel, focused: bool) -> void:
	var style := btn_focus_style()
	style.border_color = Brand.GOLD if focused else Color(C_BORDER_ACCENT)
	style.set_border_width_all(2 if focused else 1)
	style.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel", style)
	frame.set_meta("third_party_notice_focus_active", focused)

func apply_notice_separator(separator: HSeparator) -> void:
	separator.add_theme_color_override("color", Color(C_BORDER_SUBTLE))

## 제목·선택·핵심 값에만 사용하는 1px 잉크 음영.
## 아웃라인을 늘리지 않아 720p와 4K 스케일에서 이중상을 막는다.
func apply_ink_text_depth(control: Control, role: String = "display") -> void:
	if not is_instance_valid(control):
		return
	var alpha := 0.70
	match role:
		"choice":
			alpha = 0.64
		"money", "state":
			alpha = 0.68
		"nameplate":
			alpha = 0.58
	control.add_theme_color_override("font_shadow_color", Color(0.01, 0.012, 0.015, alpha))
	control.add_theme_constant_override("shadow_offset_x", 0)
	control.add_theme_constant_override("shadow_offset_y", INK_TEXT_DEPTH_PX)
	control.add_theme_constant_override("shadow_outline_size", 0)
	control.set_meta("ink_text_role", role)
	control.set_meta("ink_text_depth_px", INK_TEXT_DEPTH_PX)

## 본문·보조 설명은 상위 테마와 무관하게 무음영으로 잠근다.
func clear_ink_text_depth(control: Control) -> void:
	if not is_instance_valid(control):
		return
	control.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	control.add_theme_constant_override("shadow_offset_x", 0)
	control.add_theme_constant_override("shadow_offset_y", 0)
	control.add_theme_constant_override("shadow_outline_size", 0)
	control.set_meta("ink_text_role", "body")
	control.set_meta("ink_text_depth_px", 0)

## 지면에 붙은 카드를 들어 올리는 번짐 없는 직각 음영.
func apply_ink_surface_depth(style: StyleBoxFlat, depth_px: int = 2,
		alpha: float = 0.32, offset_y: int = 1) -> StyleBoxFlat:
	if style == null:
		return style
	var depth := clampi(depth_px, 0, INK_SURFACE_DEPTH_MAX_PX)
	var y_offset := clampi(offset_y, 0, INK_SURFACE_OFFSET_MAX_PX) if depth > 0 else 0
	style.shadow_color = Color(0.008, 0.010, 0.012,
		clampf(alpha, 0.0, 0.48) if depth > 0 else 0.0)
	style.shadow_size = depth
	style.shadow_offset = Vector2(0, y_offset)
	style.set_meta("ink_surface_depth", depth)
	style.set_meta("ink_surface_offset_y", y_offset)
	return style

## 누른 표면은 음영을 접고 내용만 1px 아래로 이동한다.
func apply_ink_pressed_depth(style: StyleBoxFlat,
		travel_px: int = MATERIAL_PRESS_TRAVEL_PX) -> StyleBoxFlat:
	if style == null:
		return style
	var travel := clampi(travel_px, 0, MATERIAL_PRESS_TRAVEL_PX)
	var previous_travel := int(style.get_meta("material_press_travel", 0))
	var margin_delta := travel - previous_travel
	style.shadow_color = Color(0, 0, 0, 0)
	style.shadow_size = 0
	style.shadow_offset = Vector2.ZERO
	style.content_margin_top += margin_delta
	style.content_margin_bottom = maxf(0.0, style.content_margin_bottom - margin_delta)
	style.set_meta("ink_surface_depth", 0)
	style.set_meta("ink_surface_offset_y", 0)
	style.set_meta("material_press_travel", travel)
	return style

# ── 위젯 헬퍼 ────────────────────────────────────────────────────
## 라벨 생성 — 폰트 자동 적용
func make_label(text: String, size: int, color: String,
		bold: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl = Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.clip_text = true
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", Color(color))
	_apply_font(lbl, bold)
	return lbl

## 줄바꿈 라벨 생성
func make_wrap_label(text: String, size: int, color: String, bold: bool = false) -> Label:
	var lbl = make_label(text, size, color, bold)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.clip_text = false
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl

## 버튼 생성 (표준 사이즈)
func make_button(text: String, bg_color: String, font_size: int = 14) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 44)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var normal_s = btn_style(bg_color)
	var hover_s  = normal_s.duplicate()
	hover_s.bg_color = Color(bg_color).lightened(0.15)
	hover_s.border_color = Color(bg_color).lightened(0.35)
	hover_s.set_border_width_all(1)
	var pressed_s = normal_s.duplicate()
	pressed_s.bg_color = Color(bg_color).darkened(0.12)

	btn.add_theme_stylebox_override("normal",   normal_s)
	btn.add_theme_stylebox_override("hover",    hover_s)
	btn.add_theme_stylebox_override("pressed",  pressed_s)
	btn.add_theme_stylebox_override("disabled", btn_disabled_style())
	btn.add_theme_stylebox_override("focus",    btn_focus_style())
	btn.add_theme_color_override("font_color",          Color(C_TEXT_PRIMARY))
	btn.add_theme_color_override("font_disabled_color", Color(C_TEXT_DISABLED))
	btn.add_theme_font_size_override("font_size", font_size)
	_apply_font(btn, false)
	btn.pressed.connect(AudioManager.play_ui_click)
	return btn

## 소형 버튼 생성
func make_small_button(text: String, bg_color: String) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 34)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var normal_s = StyleBoxFlat.new()
	normal_s.bg_color = Color(bg_color)
	normal_s.set_corner_radius_all(5)
	normal_s.content_margin_left   = 10
	normal_s.content_margin_right  = 10
	normal_s.content_margin_top    = 5
	normal_s.content_margin_bottom = 5
	var hover_s = normal_s.duplicate()
	hover_s.bg_color = Color(bg_color).lightened(0.15)
	hover_s.border_color = Color(bg_color).lightened(0.4)
	hover_s.set_border_width_all(1)
	var pressed_s = normal_s.duplicate()
	pressed_s.bg_color = Color(bg_color).darkened(0.12)
	var disabled_s = StyleBoxFlat.new()
	disabled_s.bg_color = Color(C_BTN_DISABLED)
	disabled_s.set_corner_radius_all(5)

	btn.add_theme_stylebox_override("normal",   normal_s)
	btn.add_theme_stylebox_override("hover",    hover_s)
	btn.add_theme_stylebox_override("pressed",  pressed_s)
	btn.add_theme_stylebox_override("disabled", disabled_s)
	btn.add_theme_stylebox_override("focus",    btn_focus_style())
	btn.add_theme_color_override("font_color",          Color(C_TEXT_PRIMARY))
	btn.add_theme_color_override("font_disabled_color", Color(C_TEXT_DISABLED))
	btn.add_theme_font_size_override("font_size", 13)
	_apply_font(btn, false)
	btn.pressed.connect(AudioManager.play_ui_click)
	return btn

## 패널 컨테이너 생성
func make_panel(bg: String, border: String = C_BORDER) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", panel_style(bg, border))
	return panel

## LineEdit (입력 필드) 생성
func make_lineedit(placeholder: String = "", font_size: int = 15) -> LineEdit:
	var le = LineEdit.new()
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(0, 40)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var s = StyleBoxFlat.new()
	s.bg_color = Color("#1e1e2a")
	s.border_color = Color("#3a3a5a")
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.content_margin_left   = 12
	s.content_margin_right  = 12
	s.content_margin_top    = 8
	s.content_margin_bottom = 8
	var focus_s = s.duplicate()
	focus_s.border_color = Color(C_ACCENT_BLUE)
	le.add_theme_stylebox_override("normal", s)
	le.add_theme_stylebox_override("focus",  focus_s)
	le.add_theme_color_override("font_color",             Color(C_TEXT_PRIMARY))
	le.add_theme_color_override("font_placeholder_color", Color(C_TEXT_MUTED))
	le.add_theme_font_size_override("font_size", font_size)
	if font_regular:
		le.add_theme_font_override("font", font_regular)
	return le

## 구분선 생성
func make_separator(alpha: float = 0.25) -> HSeparator:
	var sep = HSeparator.new()
	var sep_style = StyleBoxLine.new()
	sep_style.color = Color(C_BORDER_SUBTLE, alpha)
	sep_style.thickness = 1
	sep.add_theme_stylebox_override("separator", sep_style)
	return sep

## Keep repeated grid rhythm owned by the shared theme surface instead of
## adding per-screen overrides that widen the surface-coherence ratchet.
func apply_grid_spacing(
		grid: GridContainer, horizontal: int = 8,
		vertical: int = 8) -> void:
	if not is_instance_valid(grid):
		return
	grid.add_theme_constant_override("h_separation", horizontal)
	grid.add_theme_constant_override("v_separation", vertical)

## Route programmatic screen styling through the shared owner. Full-screen
## components still choose their semantic tokens locally, but the mutation
## points stay centralized instead of scattering raw theme overrides across
## every layout call site.
func override_constant(
		control: Control, name: StringName, value: int) -> void:
	if is_instance_valid(control):
		control.add_theme_constant_override(name, value)

func override_color(
		control: Control, name: StringName, value: Color) -> void:
	if is_instance_valid(control):
		control.add_theme_color_override(name, value)

func override_font_size(
		control: Control, name: StringName, value: int) -> void:
	if is_instance_valid(control):
		control.add_theme_font_size_override(name, value)

func override_stylebox(
		control: Control, name: StringName, value: StyleBox) -> void:
	if is_instance_valid(control) and value != null:
		control.add_theme_stylebox_override(name, value)

# ── 폰트 적용 유틸 ───────────────────────────────────────────────
## 범용 폰트 적용 — Label, Button, LineEdit, RichTextLabel 모두 지원
func apply_font(node: Control, bold: bool = false):
	var f: Font = font_bold if bold and font_bold \
		else (font_semibold if bold and font_semibold else font_regular)
	if not f:
		return
	if node is RichTextLabel:
		node.add_theme_font_override("normal_font", f)
		if font_bold:
			node.add_theme_font_override("bold_font", font_bold)
	else:
		node.add_theme_font_override("font", f)

func _apply_font(node: Control, bold: bool = false):
	apply_font(node, bold)
