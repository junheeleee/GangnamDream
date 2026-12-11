extends CanvasLayer

# 전역 씬 전환 페이드인/아웃.
# Gangnam Ink: 검정/회색/흰색 moral surface를 씬 이동에서도 유지한다.
# 사용: SceneTransition.go("res://scenes/MainGame.tscn")
# 새 씬에서 페이드인: SceneTransition.fade_in()

const BuildFlavorScript := preload("res://systems/BuildFlavor.gd")

const DIALOGUE_BAND_EVENTS := [
	"story_flashforward", "story_arrival", "story_knee_door", "story_knee_witness",
	"story_knee_choice", "story_last_payment_wait", "story_last_payment_word",
	"story_last_payment_exit", "story_prologue_dad", "story_prologue_goal",
	"story_prologue_meal", "story_pressure", "chapter_card_33", "arc_temptation_01",
	"arc_father_passing", "arc_father_passing_platform", "arc_father_passing_deal_room",
	"arc_father_passing_hospital_room", "arc_father_passing_deal_morning",
]

var _overlay: ColorRect
var _texture_layer: Control
var _playtest_marker: PanelContainer
var _playtest_marker_text: Label
var _playtest_marker_context := "default"
var _tween: Tween
var _transition_alpha: float = 0.0
var _black_cut := false
var _card_handoff := false
var _pending_destination := ""
var _menu_handoff := false
var _confirm_quiet := 0.0

func _process(delta: float) -> void:
	_confirm_quiet = maxf(0.0, _confirm_quiet - delta)

func blocks_transition_event(event: InputEvent) -> bool:
	var transitioning := not _pending_destination.is_empty()
	if event.is_action("ui_accept") and ((_menu_handoff and transitioning) or _confirm_quiet > 0.0):
		_confirm_quiet = 0.22
		return true
	return transitioning or card_blocks_input()

func _destination_ready() -> void:
	var scene := get_tree().current_scene
	if scene and scene.scene_file_path == _pending_destination:
		_pending_destination = ""
		_menu_handoff = false

func _change_scene(path: String) -> void:
	if path == _pending_destination and get_tree().change_scene_to_file(path) != OK:
		_pending_destination = ""
		_menu_handoff = false
		fade_in()

## A full-screen reading has finished. Keep its black boundary across deferred
## week routing and scene replacement until the actual destination is ready.
func cover_card_exit() -> void:
	if _tween:
		_tween.kill()
	_card_handoff = true
	_black_cut = true
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_transition_alpha(1.0)


func card_blocks_input() -> bool:
	return _card_handoff and _transition_alpha > 0.0


func _input(event: InputEvent) -> void:
	if blocks_transition_event(event):
		get_viewport().set_input_as_handled()

const FADE_TIME := 0.35
const PLAYTEST_MARKER_CONTEXT_DEFAULT := "default"
const PLAYTEST_MARKER_CONTEXT_STORY := "story"
const PLAYTEST_MARKER_CONTEXT_NOTICE := "notice"
const PLAYTEST_MARKER_CONTEXT_PLANNER := "planner"

## These opening and ward scenes keep the same visual treatment in the demo,
## full story, and a resumed or replayed scene.
func uses_dialogue_band(event_id: String) -> bool:
	return event_id in DIALOGUE_BAND_EVENTS

func is_ward_home_return(event: Dictionary) -> bool:
	if GameState.story_replay_mode or GameState.event_log.is_empty():
		return false
	var receipt: Variant = GameState.event_log.back()
	if not receipt is Dictionary or receipt.get("event_id") != "arc_father_passing_hospital_room" \
			or receipt.get("choice_index") != 0 or receipt.get("turn") != GameState.turn - 1:
		return false
	var background: String = str(event.get("background", ""))
	return ImageRegistry.resolve_contextual_background_id(background) == "goshiwon_room"

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().scene_changed.connect(_destination_ready)
	layer = 128  # 최상단 (모달 등 위)
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	_texture_layer = Control.new()
	_texture_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texture_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_texture_layer.visible = false
	_texture_layer.draw.connect(_draw_transition_texture)
	add_child(_texture_layer)
	_build_playtest_marker()

func _build_playtest_marker() -> void:
	if not BuildFlavorScript.is_core_loop_v2_playtest_build():
		return
	_playtest_marker = UIStyle.make_panel(
		UIStyle.C_BG_PANEL, UIStyle.C_ACCENT_GOLD)
	_playtest_marker.name = "CoreLoopV2PlaytestMarker"
	_playtest_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_playtest_marker.z_index = 1000
	_playtest_marker.set_meta(
		"build_flavor", BuildFlavorScript.PLAYTEST_FLAVOR_ID)
	_playtest_marker.set_meta(
		"save_namespace", BuildFlavorScript.PLAYTEST_SAVE_NAMESPACE)
	add_child(_playtest_marker)

	_playtest_marker_text = UIStyle.make_label(
		"", 12, UIStyle.C_ACCENT_GOLD, true,
		HORIZONTAL_ALIGNMENT_CENTER)
	_playtest_marker_text.name = "PlaytestMarkerText"
	_playtest_marker_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_playtest_marker_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_playtest_marker.add_child(_playtest_marker_text)
	_apply_playtest_marker_context()
	_refresh_playtest_marker()

	var language_callback := Callable(self, "_on_playtest_marker_language_changed")
	if not LocaleManager.language_changed.is_connected(language_callback):
		LocaleManager.language_changed.connect(language_callback)

func _on_playtest_marker_language_changed(_lang: String) -> void:
	_refresh_playtest_marker()

func set_playtest_marker_context(context: String) -> void:
	if context not in [
		PLAYTEST_MARKER_CONTEXT_DEFAULT,
		PLAYTEST_MARKER_CONTEXT_STORY,
		PLAYTEST_MARKER_CONTEXT_NOTICE,
		PLAYTEST_MARKER_CONTEXT_PLANNER,
	]:
		context = PLAYTEST_MARKER_CONTEXT_DEFAULT
	_playtest_marker_context = context
	_apply_playtest_marker_context()
	_refresh_playtest_marker()

func _apply_playtest_marker_context() -> void:
	if not is_instance_valid(_playtest_marker):
		return
	_playtest_marker.set_meta("marker_context", _playtest_marker_context)
	# The legal notice already prints the canonical build identity in its header.
	# The planner fills its header and footer with navigation controls. Hiding the
	# floating badge on those two self-contained surfaces prevents it from
	# covering player input without weakening the title-screen build disclosure.
	_playtest_marker.visible = _playtest_marker_context not in [
		PLAYTEST_MARKER_CONTEXT_NOTICE,
		PLAYTEST_MARKER_CONTEXT_PLANNER,
	]
	match _playtest_marker_context:
		PLAYTEST_MARKER_CONTEXT_STORY:
			# StoryMode already owns the right side of its 48px HUD with two
			# commands. Dock a compact badge in a reserved left slot instead.
			_playtest_marker.set_anchors_preset(Control.PRESET_TOP_LEFT)
			_playtest_marker.offset_left = 18.0
			_playtest_marker.offset_top = 10.0
			_playtest_marker.offset_right = 118.0
			_playtest_marker.offset_bottom = 38.0
		PLAYTEST_MARKER_CONTEXT_NOTICE:
			# The notice header's top-right corner contains its Close command.
			# Its footer keeps a dedicated empty right edge for this compact badge.
			_playtest_marker.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			_playtest_marker.offset_left = -132.0
			_playtest_marker.offset_top = -42.0
			_playtest_marker.offset_right = -18.0
			_playtest_marker.offset_bottom = -12.0
		PLAYTEST_MARKER_CONTEXT_PLANNER:
			# Hidden above; keep deterministic geometry for metadata/QA inspection.
			_playtest_marker.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			_playtest_marker.offset_left = -132.0
			_playtest_marker.offset_top = 12.0
			_playtest_marker.offset_right = -18.0
			_playtest_marker.offset_bottom = 40.0
		_:
			_playtest_marker.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			_playtest_marker.offset_left = -316.0
			_playtest_marker.offset_top = 18.0
			_playtest_marker.offset_right = -18.0
			_playtest_marker.offset_bottom = 52.0

func _refresh_playtest_marker() -> void:
	if not is_instance_valid(_playtest_marker_text):
		return
	var compact := _playtest_marker_context in [
		PLAYTEST_MARKER_CONTEXT_STORY,
		PLAYTEST_MARKER_CONTEXT_NOTICE,
		PLAYTEST_MARKER_CONTEXT_PLANNER,
	]
	if compact:
		_playtest_marker_text.text = (
			"V2 TEST" if LocaleManager.is_english() else "V2 테스트")
	else:
		_playtest_marker_text.text = (
			"V2 TEST BUILD · SEPARATE SAVE"
			if LocaleManager.is_english()
			else "V2 테스트 빌드 · 별도 저장"
		)

# 씬 전환: 페이드아웃 → 씬 변경
func go(scene_path: String, black_cut: bool = false, fade_seconds: float = -1.0, title_continue := false):
	if scene_path == _pending_destination:
		return
	if _card_handoff:
		go_covered(scene_path)
		return
	_menu_handoff = title_continue or scene_path.ends_with("/StartMenu.tscn")
	_pending_destination = scene_path
	_black_cut = black_cut or scene_path == "res://scenes/StoryMode.tscn"
	if _tween:
		_tween.kill()
	AudioManager.play_ui_close(-12.0)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_tween = create_tween()
	_tween.tween_method(_set_transition_alpha, _transition_alpha, 1.0,
		fade_seconds if fade_seconds >= 0.0 else _fade_time_for_state())
	_tween.tween_callback(func():
		_change_scene(scene_path)
	)

## 이미 화면이 완전히 덮인 상태에서 중간 씬을 노출하지 않고 다음 씬으로 넘긴다.
## 연속 StoryMode 큐가 MainGame/AP 화면을 한 프레임 비추는 것을 막는 용도다.
func go_covered(scene_path: String) -> void:
	if scene_path == _pending_destination:
		return
	_pending_destination = scene_path
	_black_cut = _black_cut or scene_path == "res://scenes/StoryMode.tscn"
	if _tween:
		_tween.kill()
		_tween = null
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_set_transition_alpha(1.0)
	_change_scene.call_deferred(scene_path)

# 새 씬 로드 후 페이드인 — 각 씬의 _ready() 마지막에 호출
func fade_in(black_cut: bool = false):
	_black_cut = _black_cut or black_cut
	if _tween:
		_tween.kill()
	_set_transition_alpha(1.0)
	var duration := _fade_time_for_state()
	if _card_handoff:
		if bool(SaveManager.get_setting("reduce_motion", false)):
			_set_transition_alpha(0.0)
			_card_handoff = false
			_black_cut = false
			_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return
		duration = 0.45
	else:
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tween = create_tween()
	# A destination such as the brokerage pauses the story as soon as it opens.
	# Its reveal must still finish and release the input cover.
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(_set_transition_alpha, 1.0, 0.0, duration)
	_tween.tween_callback(func():
		_texture_layer.visible = false
		_card_handoff = false
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_black_cut = false
	)

func _set_transition_alpha(alpha: float) -> void:
	_transition_alpha = clampf(alpha, 0.0, 1.0)
	_overlay.color = _transition_color(_transition_alpha)
	if _texture_layer:
		_texture_layer.visible = not _black_cut and _transition_alpha > 0.01
		_texture_layer.modulate.a = _transition_alpha
		_texture_layer.queue_redraw()

func _transition_color(alpha: float) -> Color:
	if _black_cut:
		return Color(0, 0, 0, clampf(alpha, 0.0, 1.0))
	var stage: int = GameState.moral_stage()
	var base := Color("#050609")
	if stage <= -2:
		base = Color("#020303")
	elif stage == -1:
		base = Color("#050807")
	elif stage >= 2:
		base = Color("#eef6ff")
	elif stage == 1:
		base = Color("#cfd8df")
	else:
		base = Color("#0a0b0f")
	# Tint changes the ink, never the coverage: a covered handoff must be opaque.
	base.a = clampf(alpha, 0.0, 1.0)
	return base

func _fade_time_for_state() -> float:
	var stage: int = GameState.moral_stage()
	if stage <= -2:
		return 0.44
	if stage >= 2:
		return 0.42
	return FADE_TIME

func _draw_transition_texture() -> void:
	if _transition_alpha <= 0.01:
		return
	var size: Vector2 = _texture_layer.size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var stage: int = GameState.moral_stage()
	var norm: float = GameState.moral_tint_norm()
	var black: float = clampf(-norm, 0.0, 1.0)
	var white: float = clampf(norm, 0.0, 1.0)
	var neutral: float = 1.0 - maxf(black, white)
	# Keep transitions matte. Visible scan/page lines looked like a rendering glitch during play.
	if neutral > 0.15:
		_texture_layer.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.010 * neutral * _transition_alpha), true)
	if black > 0.01:
		var edge_alpha: float = (0.10 + black * 0.18) * _transition_alpha
		var edge := Color("#000000", edge_alpha)
		_texture_layer.draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 18.0 + black * 18.0)), edge, true)
		_texture_layer.draw_rect(Rect2(Vector2(0.0, size.y - 18.0 - black * 18.0), Vector2(size.x, 18.0 + black * 18.0)), edge, true)
		_texture_layer.draw_rect(Rect2(Vector2.ZERO, Vector2(16.0 + black * 18.0, size.y)), edge, true)
		_texture_layer.draw_rect(Rect2(Vector2(size.x - 16.0 - black * 18.0, 0.0), Vector2(16.0 + black * 18.0, size.y)), edge, true)
	if white > 0.01:
		var glow_alpha: float = (0.055 + white * 0.10) * _transition_alpha
		_texture_layer.draw_rect(Rect2(Vector2.ZERO, size), Color("#ffffff", glow_alpha), true)
