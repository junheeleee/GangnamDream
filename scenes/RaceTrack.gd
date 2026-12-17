extends Control
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## RaceTrack — 경마 미니게임 시각 레이어. HorseRace 모델(증명된 스킬 뼈대)을
## 폼 읽기 → 베팅 → 레이스 애니메이션 → 정산으로 플레이 가능하게 한다.
## MainGame이 인스턴스해 overlay로 붙이고 open()으로 표시. 닫으면 closed 시그널.

const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")
const Visits := preload("res://systems/StoryVisits.gd")
const Risk := preload("res://systems/CasinoRisk.gd")
const WagerText := preload("res://locale/casino_visit.json")
const STAKE_LADDER := preload("res://systems/GambleStakeLadder.gd")
signal closed

var _leave_button: Button
var _rules_button: Button

enum Phase { BETTING, RACE, RESULT }
enum BetType { PLACE, WIN, QUINELLA, TRIFECTA, EXACTA }

const BET_PICKS := [1, 1, 2, 3, 2]           # 필요한 말 수
const BET_ORDERED := [false, false, false, true, true]   # 쌍승·삼쌍승은 착순 순서 중요
# Every ticket slot owns a colour. The number always identifies the saddle,
# even when the predicted finish order and the live standings disagree.
static var _ticket_colors := [Readout.Brand.GOLD, Color("#69dfd0"), Color(UIStyle.C_ACCENT_PURPLE).lightened(0.34)]
const INK := Readout.Brand.INK
const HR := preload("res://systems/HorseRace.gd")   # class_name 글로벌 캐시 의존 제거(콜드런 크래시 방지)
const HW := preload("res://systems/HorseWorld.gd")  # 영속 명마 세계 + 정보상 팁
const HORSE_TEX := preload("res://assets/ui/horse_silhouette.png")  # 질주 실루엣 8프레임(128px) 아틀라스
const BG_BETTING_PATH := "res://assets/backgrounds/racetrack_betting_hall.png"
const BG_TRACK_PATH := "res://assets/backgrounds/racetrack_track_view.png"
const STAKE_OPTIONS := [10000, 30000, 100000, 500000]
const Sheet := preload("res://scenes/ui/CasinoSheet.gd")
var _seat := "entry"
var _seat_button: Button
var _study_button: Button
const Lounge := preload("res://scenes/ui/RaceLounge.gd")
const Oval := preload("res://scenes/ui/RaceOval.gd")
var _oval := Oval.new()
var _speed := 1.0
var _watch := 0
var _replaying := false
var _review_button: Button
var _watch_rows: Array[Rect2] = []
var _run_speed := 1.0
var _speed_button: Button
var _start_serial := 0
var _call_id := ""
var _seats := {}
var _session_stakes: Array = STAKE_OPTIONS.duplicate()

var _phase: int = Phase.BETTING
var _race: Dictionary = {}
var _finish: Array = []          # 증명된 모델 simulate() 착순
var _bet_type: int = BetType.WIN
var _picks: Array = []           # 선택한 말 인덱스 (순서 보존 — 삼쌍승은 착순 예측)
var _bet_stake: float = 0.0
var _rng := RandomNumberGenerator.new()
var _race_t: float = 0.0
var _race_dur: float = 0.0
var _runner_names := PackedStringArray()
var _board_caption := ""
var _ticket_caption := ""

var _race_call_t: float = 0.0
var _hooves: AudioStreamPlayer
var _final_stretch_sfx_played: bool = false
var _last_lost: bool = false     # Legacy rules use only the outcome of this visit.
var _races_today: int = 0
var _arrival_memory := ""
var _completed_races: int = 0
var _entry_balance: float = 0.0
var _world: Dictionary = {}      # 영속 로스터(GameState.flags["horse_world"] 참조)
var _tip: Dictionary = {}        # 이번 경주 정보상 팁
var _reply := ""
var _tip_seen: bool = false      # 이번 경주 팁을 샀는가
var skip_countdown_for_smoke: bool = false
var _pad_navigation_active: bool = false
var _race_tools := -1 # -1 horses, 0 tipster, 1 skip, 2 seat, 3 private archive
var _pad_horse_idx: int = 0
var _pad_stake_idx: int = 0
var _pad_result_idx: int = 0

var _font: Font
var _font_bold: Font

# 노드
var _header: RichTextLabel
var _hud: RichTextLabel
var _content: Control
var _track: Control
var _msg: Label
var _bg_img: TextureRect
var _bg_scrim: ColorRect
var _flash_layer: ColorRect

# Stable silks for the roster. Only the ticket markers, row accents and
# trails use gold, mint and lilac in the player's chosen order.
static var _silks := [
	Color(UIStyle.C_ACCENT_RED).lerp(Readout.Brand.PAPER, 0.29), Color("#65a3fa"), Readout.Brand.PAPER, Color("#f188b8"),
	Color(UIStyle.C_TEXT_SECONDARY), Color(UIStyle.C_ACCENT_ORANGE).lerp(Readout.Brand.PAPER, 0.36), Color("#add679"), Color8(122, 213, 250),
	Color8(254, 126, 149), Color(UIStyle.C_ACCENT_PURPLE), Color(UIStyle.C_ACCENT_GREEN).lerp(Readout.Brand.PAPER, 0.28),
	Color8(250, 226, 99), Color8(234, 145, 248), Color8(168, 196, 251),
]

func _ready() -> void:
	_rng.randomize()
	_load_fonts()
	ControllerHints.input_mode_changed.connect(_study_caption.unbind(2))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # 오프셋까지 0으로 — 루트가 부모를 꽉 채움(0x0 collapse 방지)
	_build_skeleton()
	visible = false
	set_process(false)

func _load_fonts() -> void:
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()
	FontKit.attach_emoji_fallback(_font)
	FontKit.attach_emoji_fallback(_font_bold)

func _f(lbl, bold := false) -> void:
	var ft = _font_bold if bold else _font
	if ft:
		lbl.add_theme_font_override("font", ft)
		if lbl is RichTextLabel:
			lbl.add_theme_font_override("normal_font", ft)
			lbl.add_theme_font_override("bold_font", _font_bold if _font_bold else ft)

func _tr(ko: String, en: String) -> String:
	return LocaleManager.ui(ko, en)

func _canvas_caption(english: String) -> String:
	match english:
		"FINISH": return _tr("결승선", "FINISH")
		"LIVE ORDER": return _tr("실시간 순위", "LIVE ORDER")
		"PHOTO FINISH": return _tr("사진 판정", "PHOTO FINISH")
	return english

func _bet_name(t: int) -> String:
	match t:
		BetType.PLACE: return _tr("연승", "Place")
		BetType.WIN: return _tr("단승", "Win")
		BetType.QUINELLA: return _tr("복승", "Quinella")
		BetType.TRIFECTA: return _tr("삼쌍승", "Trifecta")
		BetType.EXACTA: return Sheet.line("exacta")
	return "?"

func _bet_desc(t: int) -> String:
	match t:
		BetType.PLACE: return _tr("고른 말이 1·2착 안에 들면 적중 — 안전, 낮은 배당", "Win if your horse finishes 1st or 2nd — safer, lower payout")
		BetType.WIN: return _tr("고른 말이 1착이면 배당만큼 — 기본", "Win if your horse finishes 1st — standard bet")
		BetType.QUINELLA: return _tr("고른 2마리가 1·2착 (순서 무관) — 중간 배당", "Two selected horses must finish 1st/2nd in any order — medium payout")
		BetType.EXACTA: return Sheet.line("exacta_rule")
		BetType.TRIFECTA: return _tr("1·2·3착을 순서까지 정확히 — 대박, 초고배당", "Pick the exact 1st/2nd/3rd order — jackpot payout")
	return ""

func day_text(key: String) -> String:
	return Sheet.line("oval_" + key)


func _toggle_speed() -> void:
	if _phase == Phase.RACE:
		_speed = 3.0 if _speed == 1.0 else (0.5 if _speed == 3.0 else 1.0)
		_speed_caption()


func _speed_caption() -> void:
	var key := ControllerHints.shoulder_r() if ControllerHints.is_pad_active() else ControllerHints.keycap("F")
	_speed_button.text = ControllerHints.legend("[%s]   %s  ×%s" % [key, day_text("pace"), str(_speed).trim_suffix(".0")])


func _silk(index: int) -> Color:
	var horses: Array = _race.get("horses", [])
	var rid := index
	if index >= 0 and index < horses.size():
		rid = int(horses[index].get("rid", index))
	return _silks[posmod(rid, _silks.size())]


func _review_caption() -> void:
	_review_button.text = ControllerHints.legend("[%s]  %s" % [ControllerHints.west(), day_text("return" if _replaying else "replay")])


func _review() -> void:
	if _replaying:
		_end_review()
		return
	if _phase != Phase.RESULT or _finish.is_empty() or _picks.is_empty():
		return
	_replaying = true
	_run_speed = _speed
	_speed = 1.0
	_phase = Phase.RACE
	_leave_button.disabled = true
	_race_t = 0.0
	_race_call_t = 0.0
	_call_id = ""
	_final_stretch_sfx_played = false
	_msg.visible = false
	_render()
	set_process(true)


func _end_review() -> void:
	if not _replaying:
		return
	_replaying = false
	set_process(false)
	_stop_hooves()
	_speed = _run_speed
	_phase = Phase.RESULT
	_leave_button.disabled = false
	_msg.visible = false
	_render()


func _watch_click(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	for idx in _watch_rows.size():
		if _watch_rows[idx].has_point(event.position):
			_watch = idx
			_track.accept_event()
			return


func _horse_name(h: Dictionary) -> String:
	return HW.display_name(h)

# ── 골격 ──────────────────────────────────────────────────────
func _build_skeleton() -> void:
	# 풀스크린 미니게임은 뒤의 월간 대시보드가 비치지 않도록 불투명 베이스를 먼저 깐다.
	var base_bg := ColorRect.new()
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.color = Color("#07090d")
	base_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_bg)

	# 배경 이미지 (이미지 있으면 표시, 없으면 단색)
	_bg_img = TextureRect.new()
	_bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_img.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_img)
	_bg_scrim = ColorRect.new()
	_bg_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var _bg_color := Color("#0a0d12")
	_bg_color.a = 0.75
	_bg_scrim.color = _bg_color
	add_child(_bg_scrim)
	_set_background(BG_BETTING_PATH, 0.35, 0.75)

	_header = RichTextLabel.new()
	_header.bbcode_enabled = true; _header.fit_content = true; _header.scroll_active = false
	_header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_header.offset_left = 26; _header.offset_top = 16; _header.offset_right = -26; _header.offset_bottom = 50
	_f(_header); _header.add_theme_font_size_override("normal_font_size", 19)
	add_child(_header)

	_hud = RichTextLabel.new()
	_hud.bbcode_enabled = true; _hud.fit_content = true; _hud.scroll_active = false
	_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud.offset_left = 26; _hud.offset_top = 52; _hud.offset_right = -26; _hud.offset_bottom = 78
	_f(_hud); _hud.add_theme_font_size_override("normal_font_size", 16)
	add_child(_hud)

	_seat_button = Button.new()
	_seat_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_seat_button.offset_left = -393
	_seat_button.offset_top = 14
	_seat_button.offset_right = -196
	_seat_button.offset_bottom = 46
	_seat_button.pressed.connect(_choose_seat)
	add_child(_seat_button)

	_speed_button = Button.new()
	_speed_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_speed_button.offset_left = -385
	_speed_button.offset_top = 14
	_speed_button.offset_right = -196
	_speed_button.offset_bottom = 48
	_speed_button.focus_mode = Control.FOCUS_NONE
	_speed_button.pressed.connect(_toggle_speed)
	_speed_button.hide()
	_style(_speed_button, "#162032", "#5a4510")
	add_child(_speed_button)

	_review_button = Button.new()
	_review_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_review_button.offset_top = 14
	_review_button.offset_bottom = 48
	_review_button.focus_mode = Control.FOCUS_NONE
	_review_button.pressed.connect(_review)
	_review_button.hide()
	_style(_review_button, "#162032", "#5a4510")
	add_child(_review_button)

	var help := Button.new()
	_rules_button = help
	help.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help.offset_left = -188; help.offset_top = 14; help.offset_right = -128; help.offset_bottom = 46
	_style(help, "#0a0a1a", "#5a4510")
	help.pressed.connect(func(): TutorialOverlay.force_show("racetrack", self))
	add_child(help)

	var exit := Button.new()
	exit.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	exit.offset_left = -120; exit.offset_top = 14; exit.offset_right = -22; exit.offset_bottom = 46
	_style(exit, "#201217", "#7a3030")
	_leave_button = exit
	exit.pressed.connect(_on_exit)
	add_child(exit)

	_content = Control.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.offset_top = 92; _content.offset_bottom = -16
	add_child(_content)

	_msg = Label.new()
	_msg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_msg.offset_top = -46; _msg.offset_bottom = -8
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(_msg, true); _msg.add_theme_font_size_override("font_size", 20)
	_msg.visible = false
	add_child(_msg)

	_flash_layer = ColorRect.new()
	_flash_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_layer.color = Color(1, 1, 1, 1)
	_flash_layer.modulate = Color(1, 1, 1, 0.0)
	_flash_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_layer.z_index = 80
	add_child(_flash_layer)

# ── 진입 ──────────────────────────────────────────────────────
func open() -> void:
	visible = true
	BGMPlayer.enter_activity_ambience("racetrack")
	TutorialOverlay.maybe_show("racetrack", self)
	_speed = 1.0
	_replaying = false
	_races_today = 0
	_completed_races = 0
	_arrival_memory = preload("res://systems/YearOneFilm.gd").race_return_text() if GameState.turn <= 48 else ""
	_entry_balance = GameState.money
	_last_lost = false
	_pad_navigation_active = false
	_pad_horse_idx = 0
	_pad_stake_idx = 0
	_pad_result_idx = 0
	_seat = "entry"
	_seats = STAKE_LADDER.race_seats(GameState.flags, GameState.turn, GameState.money) if FULL_STORY_FLOW.is_full_run() else {}
	_session_stakes = _seats.get("entry", STAKE_OPTIONS.duplicate())
	# 영속 명마 세계 — GameState.flags에 저장돼 씬 리로드·세이브를 견딘다
	if not (GameState.flags.get("horse_world") is Dictionary):
		GameState.flags["horse_world"] = {}
	_world = GameState.flags["horse_world"]
	HW.ensure(_world, _rng)
	_new_race()

func seat_view(id: String) -> Texture2D:
	var bg: String = {"entry": "racetrack_betting", "high_stakes": "racetrack_track", "private": "racetrack_private"}[id]
	return ImageRegistry.load_texture(ImageRegistry.get_background(bg))


func _lounge_ink() -> Color:
	return INK.lerp(Color(UIStyle.C_ACCENT_RED), 0.085)


func _seat_color() -> Color:
	return Readout.GAIN.lerp(Readout.COOL, 0.35) if _seat == "high_stakes" else Readout.Brand.GOLD


# The mirror uses only the form already printed in the public programme.
# A tie stays in bib order. The briefing cannot see the hidden live horse.
func _form_score(h: Dictionary) -> int:
	return int(h.star_dist) + int(h.star_cond)


func _stand_report(parent: Container, horses: Array) -> void:
	var private_box := _seat == "private"
	var edge := _seat_color()
	var panel := PanelContainer.new()
	panel.name = "StandReport"
	panel.custom_minimum_size.x = minf(410, get_viewport_rect().size.x * 0.32)
	parent.add_child(panel)
	var material := _result_style("#27181a" if private_box else "#0e2327", edge.to_html(false), 0.97, 1, 5)
	UIStyle.override_stylebox(panel, "panel", material)
	var info := VBoxContainer.new()
	UIStyle.override_constant(info, "separation", 6)
	panel.add_child(info)
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture = seat_view(_seat)
	image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(image)
	var details := MarginContainer.new()
	UIStyle.apply_padding(details, Vector4i(15, 1, 15, 9))
	info.add_child(details)
	var column := VBoxContainer.new()
	details.add_child(column)
	if private_box:
		var study := Button.new()
		study.name = "RaceAnalysis"
		_style(study, _lounge_ink().lerp(edge, 0.18).to_html(false), edge.to_html(false))
		study.custom_minimum_size.y = 44
		study.pressed.connect(_open_study)
		column.add_child(study)
		_study_button = study
		_study_caption()
		if _race_tools == 3:
			_mark_pad_button(study)
	else:
		column.add_child(UIStyle.make_label(Sheet.line("seat_view"), 20, edge.to_html(), true))
	var strip := Readout.strip(column)
	Readout.field(strip, Sheet.line("course_fit"), Sheet.line("last_three"), Readout.MUTED, 17)
	for index in _study_pair():
		var horse: Dictionary = horses[index]
		var ranks := PackedStringArray()
		for rank in horse.history.slice(0, 3):
			ranks.append(str(int(rank.pos)))
		var form := " · ".join(ranks) if ranks.size() else Sheet.line("box_debut")
		var caption := "%s %s   %d/10" % [_bib(index), _horse_name(horse), _form_score(horse)]
		Readout.field(column, caption, form, _silk(index), 18)


func _study_caption() -> void:
	if is_instance_valid(_study_button):
		_study_button.text = ControllerHints.legend("[%s]  %s" % [ControllerHints.r3(), Sheet.line("study_title")])


func _study_pair() -> Array:
	var horses: Array = _race.horses
	var order := range(horses.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var gap := _form_score(horses[a]) - _form_score(horses[b])
		return a < b if gap == 0 else gap > 0)
	# Preserve the club's two course favourites. In the private room
	# follow the cursor, or the first two horses in an existing ticket.
	var first: int = _pad_horse_idx if _seat == "private" else order[0]
	if not _picks.is_empty():
		first = int(_picks[0])
	if _seat == "private" and _picks.size() > 1:
		return [first, int(_picks[1])]
	var second: int = order[1]
	for gate in order:
		if gate != first and gate not in _picks:
			second = gate
			break
	if _seat == "private":
		second = HW.Study.challenger(horses, first, second)
	return [first, second]


func _open_study() -> void:
	if _phase != Phase.BETTING or _seat != "private" or not _seats.has("private") \
			or not FULL_STORY_FLOW.is_full_run() or has_node("CasinoSheet") or has_node("RaceLounge"):
		return
	var pair := _study_pair()
	ControllerHints.suspend_table_stick(self)
	Lounge.new().open_on(self, pair[0], pair[1])
	AudioManager.play_ui_open()


func _choose_seat() -> void:
	if _phase != Phase.BETTING or _seats.size() < 2 or has_node("CasinoSheet"):
		return
	_race_tools = -1
	Sheet.new().race_seats(self, _seats, _seat, _take_seat, _back_to_race)


func _take_seat(id: String) -> void:
	if not _seats.has(id):
		return
	if _seat != id:
		AudioManager.play("open_modal")
	_seat = id
	_session_stakes = _seats[id]
	_pad_stake_idx = 0
	if id in STAKE_LADDER.HIGH_TIERS:
		STAKE_LADDER.note_open("racetrack", GameState.flags, GameState.turn, _entry_balance)
	_back_to_race()


func _back_to_race() -> void:
	ControllerHints.suspend_table_stick(self)
	_race_tools = -1
	_render()


func _input(event: InputEvent) -> void:
	ControllerHints.route_table_stick(event, self)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.echo:
			return

	var major_direction := ControllerHints.major_direction(event)
	var pad_navigation_event := (major_direction != 0 and _phase == Phase.BETTING) \
			or event.is_action_pressed("gd_tab_prev") \
			or event.is_action_pressed("gd_tab_next") \
			or event.is_action_pressed("ui_up") \
			or event.is_action_pressed("ui_down") \
			or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("ui_cancel") \
			or ControllerHints.secondary_pressed(event) \
			or ControllerHints.details_pressed(event)
	if pad_navigation_event:
		_pad_navigation_active = true

	var handled := false
	match _phase:
		Phase.BETTING:
			if _seat == "private" and ((event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK) \
					or (event is InputEventKey and event.pressed and (event.keycode == KEY_N or event.physical_keycode == KEY_N))):
				_pad_navigation_active = true
				_open_study()
				get_viewport().set_input_as_handled()
				return
			if _race_tools >= 0:
				if event.is_action_pressed("ui_cancel") or ControllerHints.secondary_pressed(event):
					_race_tools = -1
				elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_right"):
					if _race_tools == 2 and _seat == "private":
						_race_tools = 3
					else:
						_race_tools = 0 if _race_tools in [2, 3] and not _tip_seen else 1
				elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left"):
					if _race_tools == 1 and not _tip_seen:
						_race_tools = 0
					elif _seat == "private" and _race_tools in [0, 1]:
						_race_tools = 3
					elif _seat_button.visible:
						_race_tools = 2
				elif event.is_action_pressed("ui_accept"):
					if _race_tools == 3:
						_open_study()
					elif _race_tools == 2:
						_choose_seat()
					elif _race_tools == 1:
						_new_race()
					else:
						_consult_dealer()
					get_viewport().set_input_as_handled()
					return
				elif ControllerHints.details_pressed(event):
					_pad_show_rules()
				else:
					return
				_render()
				get_viewport().set_input_as_handled()
				return
			if major_direction != 0:
				handled = _pad_cycle_stake(major_direction)
			elif event.is_action_pressed("ui_up"):
				handled = _pad_move_horse(-1)
			elif event.is_action_pressed("ui_down"):
				handled = _pad_move_horse(1)
			elif event.is_action_pressed("gd_tab_prev") or event.is_action_pressed("ui_left"):
				handled = _pad_cycle_bet_type(-1)
			elif event.is_action_pressed("gd_tab_next") or event.is_action_pressed("ui_right"):
				handled = _pad_cycle_bet_type(1)
			elif ControllerHints.secondary_pressed(event):
				_race_tools = 2 if _seat_button.visible else (1 if _tip_seen else 0)
				_render()
				handled = true
			elif event.is_action_pressed("ui_accept"):
				handled = _pad_accept_betting()
			elif event.is_action_pressed("ui_cancel"):
				handled = _pad_cancel_or_exit()
			elif ControllerHints.details_pressed(event):
				handled = _pad_show_rules()
		Phase.RESULT:
			if ControllerHints.secondary_pressed(event):
				_review()
				handled = true
			elif major_direction != 0:
				handled = true
			elif event.is_action_pressed("gd_tab_prev") \
					or event.is_action_pressed("ui_left"):
				handled = _pad_move_result(-1)
			elif event.is_action_pressed("gd_tab_next") \
					or event.is_action_pressed("ui_right"):
				handled = _pad_move_result(1)
			elif event.is_action_pressed("ui_accept"):
				match _pad_result_idx:
					0: _new_race()
					1: _on_exit()
					2: _share_result()
				handled = true
			elif event.is_action_pressed("ui_cancel"):
				_on_exit()
				handled = true
			elif ControllerHints.details_pressed(event):
				handled = _pad_show_rules()
		Phase.RACE:
			if _replaying and (event.is_action_pressed("ui_cancel") or ControllerHints.secondary_pressed(event)):
				_end_review()
				handled = true
			elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
				var current := _live_order(_race.horses)
				var step := 1 if event.is_action_pressed("ui_down") else -1
				_watch = current[posmod(current.find(_watch) + step, current.size())]
				handled = true
			elif event.is_action_pressed("gd_tab_next") or (event is InputEventKey and event.pressed and event.keycode == KEY_F):
				_toggle_speed()
				handled = true
			elif major_direction != 0:
				handled = true
			elif event.is_action_pressed("ui_cancel"):
				handled = true

	if handled:
		get_viewport().set_input_as_handled()

func _should_show_pad_cursor() -> bool:
	return _pad_navigation_active or ControllerHints.is_pad_active()

func _pad_move_horse(delta: int) -> bool:
	var hs: Array = _race.get("horses", [])
	if hs.is_empty() or _picks.size() >= int(BET_PICKS[_bet_type]):
		return true
	_pad_horse_idx = int(posmod(_pad_horse_idx + delta, hs.size()))
	AudioManager.play("click")
	_render()
	return true

func _pad_cycle_bet_type(delta: int) -> bool:
	_set_bet_type(int(posmod(_bet_type + delta, BET_PICKS.size())))
	return true

func _pad_cycle_stake(delta: int) -> bool:
	if _phase != Phase.BETTING:
		return true
	var next_idx := clampi(_pad_stake_idx + delta, 0, _session_stakes.size() - 1)
	if next_idx == _pad_stake_idx:
		return true
	_pad_stake_idx = next_idx
	AudioManager.play("casino_coin")
	_render()
	return true

func _pad_move_result(delta: int) -> bool:
	_pad_result_idx = int(posmod(_pad_result_idx + delta, 2 if _recipient().is_empty() else 3))
	AudioManager.play("click")
	_render()
	return true

func _pad_accept_betting() -> bool:
	var hs: Array = _race.get("horses", [])
	if hs.is_empty():
		return true
	var need: int = BET_PICKS[_bet_type]
	if _picks.size() < need:
		_toggle_pick(_pad_horse_idx)
		return true
	var stake := float(_session_stakes[mini(_pad_stake_idx, _session_stakes.size() - 1)])
	_place_bet(stake)
	return true

func _pad_cancel_or_exit() -> bool:
	if not _picks.is_empty():
		_picks.pop_back()
		_render()
	else:
		_on_exit()
	return true

func _pad_show_rules() -> bool:
	AudioManager.play_ui_open()
	TutorialOverlay.force_show("racetrack", self)
	return true

func _new_race() -> void:
	BGMPlayer.play_activity_score("race")
	_race_tools = -1
	var info: float = float(GameState.intelligence)
	_race = HW.make_card(_world, _rng, info, GameState.turn)
	_finish = []
	_picks = []
	_bet_stake = 0.0
	_pad_horse_idx = 0
	_pad_result_idx = 0
	_tip = {}
	_tip_seen = false
	_reply = ""
	_phase = Phase.BETTING
	_races_today += 1
	_render()

func _on_exit() -> void:
	if not visible:
		return
	if _phase == Phase.RACE:
		return
	_stop_hooves()
	if _completed_races > 0:
		MetaProgression.record_minigame_play("racetrack", _completed_races)
	set_process(false)
	BGMPlayer.leave_activity_ambience("racetrack", true)
	visible = false
	SaveManager.close_wager_visit()
	closed.emit()

func get_session_summary() -> Dictionary:
	return {
		"game_id": "racetrack",
		"rounds": _completed_races,
		"net": GameState.money - _entry_balance,
	}

# ── 렌더 ──────────────────────────────────────────────────────
func _clear() -> void:
	# A draw already queued for the old field must never read the next card.
	for c in _content.get_children():
		if c is CanvasItem:
			c.hide()
		c.queue_free()
	_track = null

func _refresh_top() -> void:
	_rules_button.text = _tr("규칙", "Rules")
	_leave_button.text = _tr("나가기", "Exit")
	_review_button.visible = _phase == Phase.RESULT or _replaying
	if _review_button.visible:
		_review_button.offset_left = -576 if _replaying else -385
		_review_button.offset_right = -393 if _replaying else -196
		_review_caption()
	_speed_button.visible = _phase == Phase.RACE
	if _speed_button.visible:
		_speed_caption()
	_seat_button.visible = _seats.size() > 1 and _phase == Phase.BETTING
	if _seat_button.visible:
		_seat_button.text = ControllerHints.legend("[%s]  %s  ▾" % [ControllerHints.west(), Sheet.line(_seat)])
		_style(_seat_button, "#162032" if _seat != "private" else "#41232b", _seat_color().to_html(false))
		if _race_tools == 2:
			_mark_pad_button(_seat_button)
	_header.text = _tr("[b]경마장[/b]   ·   제%d경주   ·   %dm   ·   마장 %s", "[b]Race Track[/b]   ·   Race %d   ·   %dm   ·   Track %s") % [
		_races_today, int(_race.get("distance", 0)), str(_race.get("track", ""))]
	if _race.has("weather"):
		_header.text += "   ·   " + day_text(str(_race.weather))
	if _seat != "entry" and _phase != Phase.BETTING:
		_header.text += "   ·   [color=#%s]%s[/color]" % [_seat_color().to_html(false), Sheet.line(_seat)]
	var addic: int = GameState.addiction_tendency
	if FULL_STORY_FLOW.is_full_run():
		# Addiction is a hidden stat: the full story shows the body, not a gauge
		# (ORDER-840 G1). The approved demo keeps its gauge.
		_hud.text = Readout.rich(Readout.Budget.line("cash"), Readout.won(GameState.money), Readout.cash_color(GameState.money), 22)
		_hud.text += "      │      " + Readout.rich(Readout.word("intel"), str(GameState.intelligence), Readout.COOL)
		_hud.text += _full_story_hand_line(addic)
		return
	var bars: int = clampi(addic / 10, 0, 10)
	var ac: String = "#5de89c" if addic < 40 else ("#e8c45d" if addic < 70 else "#e85d5d")
	_hud.text = _tr("현금 [b]%s[/b]      중독도 [color=%s]%s[/color] %d/100      안목(지력) %d", "Cash [b]%s[/b]      Addiction [color=%s]%s[/color] %d/100      Read (INT) %d") % [
		Readout.won(GameState.money),
		ac, ("▰".repeat(bars) + "▱".repeat(10 - bars)), addic, GameState.intelligence]

## How the habit shows in a full story: in the hands, never as a number.
func _full_story_hand_line(addic: int) -> String:
	if addic >= 70:
		return _tr("      [color=#e8a05d]출발 시각보다 다음 경주 시각을 먼저 본다.[/color]",
			"      [color=#e8a05d]He checks when the next race starts before this one has.[/color]")
	if addic >= 40:
		return _tr("      [color=#c8b070]마권을 쥔 손가락이 조금 빨라졌다.[/color]",
			"      [color=#c8b070]The fingers holding the ticket have got a little quicker.[/color]")
	return ""

func _render() -> void:
	_refresh_top()
	_clear()
	match _phase:
		Phase.BETTING: _render_betting()
		Phase.RACE: _render_race()
		Phase.RESULT: _render_result()

func _stars(n: int) -> String:
	return "★".repeat(clampi(n, 0, 5)) + "☆".repeat(5 - clampi(n, 0, 5))

# 고지력이면 배당 대비 저평가 말을 짚어준다 (전문가 분석)
func _value_pick() -> int:
	if GameState.intelligence < 65:
		return -1
	var hs: Array = _race["horses"]
	var est: Array = []
	var s: float = 0.0
	for h in hs:
		var e: float = HW.public_read(h, h.pace_pressure) if h.has("pace_pressure") else float(h["sig_class"]) * float(h["jockey"]) * float(h["sig_dist"]) * float(h["sig_cond"])
		est.append(e); s += e
	var best: float = -1.0
	var bi: int = -1
	for i in range(hs.size()):
		var ratio: float = (est[i] / s) / max((1.0 - HR.TAKE) / float(hs[i]["odds"]), 0.001)
		if ratio > best:
			best = ratio; bi = i
	return bi if best > 1.15 else -1

func _render_betting() -> void:
	if _seat == "entry":
		_set_background(BG_BETTING_PATH, 0.35, 0.75)
	else:
		_bg_img.texture = seat_view(_seat)
		_bg_img.modulate = Color.WHITE
		_bg_scrim.color = Color("#170f13dc" if _seat == "private" else "#071419df")
	var hs: Array = _race["horses"]
	if not hs.is_empty():
		_pad_horse_idx = clampi(_pad_horse_idx, 0, hs.size() - 1)
	var vpick: int = _value_pick()
	var ordered: bool = BET_ORDERED[_bet_type]
	var show_pad := _should_show_pad_cursor()
	var ready := _picks.size() >= int(BET_PICKS[_bet_type])
	# Confirm moves from horse selection to payment. Only its active target
	# gets a cursor. Keep the ticket colours and type selection as context.
	var picking := show_pad and _race_tools < 0 and not ready

	var head := RichTextLabel.new()
	head.bbcode_enabled = true; head.fit_content = true; head.scroll_active = false
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_left = 8; head.offset_top = 0; head.offset_right = -8; head.offset_bottom = 24
	_f(head); head.add_theme_font_size_override("normal_font_size", 16)
	head.add_theme_color_override("default_color", Readout.Brand.PAPER)
	var outlook := day_text("field") % [int(_race.front), hs.size() - int(_race.front)]
	if GameState.flags.get("race_studied_form", false):
		outlook = day_text(str(_race.pace)) % int(_race.front)
	head.text = "   [b]%s[/b]    /    %s" % [day_text("head"), outlook]
	if _race.get("testing_bend", false):
		head.text += "     [color=#%s]%s[/color]" % [Readout.Brand.GOLD.to_html(false), day_text("wet_warning")]
	elif _race.track_i == 1:
		head.text += "     [color=#%s]%s[/color]" % [Readout.Brand.GOLD.to_html(false), Sheet.line("bend_crowd" if _race.front >= 3 else "bend_room")]
	_content.add_child(head)

	var tip_target: int = int(_tip.get("target", -1)) if _tip_seen else -1

	# Reserve the actual height of the localized controls (including a live
	# input legend). Only the horse list should lose space when they grow.
	var board := VBoxContainer.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.offset_top = 30
	UIStyle.apply_notice_spacing(board, 6)
	_content.add_child(board)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if _seat == "entry":
		board.add_child(scroll)
	else:
		var top := HBoxContainer.new()
		top.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UIStyle.override_constant(top, "separation", 12)
		board.add_child(top)
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(scroll)
		_stand_report(top, hs)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 5)
	scroll.add_child(vb)

	for clue in ["race_studied_form", "racetrack_self_analysis"]:
		if GameState.flags.get(clue, false):
			var note := day_text("mentor" if clue == "race_studied_form" else "study")
			vb.add_child(UIStyle.make_wrap_label(note, 16, Readout.Brand.GOLD.to_html()))
	if _seat == "high_stakes" and not _seats.has("private"):
		var months := int(_world.get("notebook", {}).get("months", 0))
		vb.add_child(UIStyle.make_wrap_label(Sheet.line("pass_progress") % mini(months, 12), 16, UIStyle.C_TEXT_SECONDARY))
	var ticket: Dictionary = _world.get("last_finished_ticket", {})
	if not ticket.is_empty():
		var form := str(ticket["form"])
		if form.is_empty():
			form = _tr("신마", "Debut")
		var line := _tr("직전 마권 · %s, %dm에서 %d착 · 출발 전 전적 %s",
			"Last ticket · %s, %dm, finish #%d · pre-race form: %s")
		line = line % [_horse_name(ticket), int(ticket["distance"]), int(ticket["rank"]), form]
		var memory := UIStyle.make_wrap_label(line, 16, UIStyle.C_TEXT_PRIMARY)
		memory.name = "LastFinishedTicket"
		vb.add_child(memory)
	elif not _arrival_memory.is_empty() and _completed_races == 0:
		vb.add_child(UIStyle.make_wrap_label(_arrival_memory, 16, UIStyle.C_TEXT_SECONDARY))

	var purchases: Dictionary = _world.get("notebook", {}).get("counts", {})
	for i in range(hs.size()):
		var h: Dictionary = hs[i]
		var pos: int = _picks.find(i)
		var sel: bool = pos >= 0
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true; rt.fit_content = true; rt.scroll_active = false
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rt.custom_minimum_size = Vector2(0, 52)
		_f(rt); rt.add_theme_font_size_override("normal_font_size", 16)
		var tag: String = ""
		if i == tip_target: tag += _tr("  [color=#6cc5ff]정보상 지목[/color]", "  [color=#6cc5ff]Tipster pick[/color]")
		if i == vpick: tag += _tr("  [color=#f0c45d]저평가[/color]", "  [color=#f0c45d]Value[/color]")
		# 선택 배지: 쌍승·삼쌍승은 착순, 그 외는 텍스트 태그
		var badge: String = "[color=#%s]%s[/color]  " % [_silk(i).to_html(false), _bib(i)]
		if sel:
			var marker := (_tr("%d순위 ", "%d. ") % (pos + 1)) if ordered else _tr("[color=#ffe14d]선택[/color] ", "[color=#ffe14d]PICK[/color] ")
			badge = marker + "[b][color=#%s]%s[/color][/b]  " % [_ticket_color(i).to_html(false), _bib(i)]
		if picking and i == _pad_horse_idx:
			badge = "[color=#f0b429]▶[/color] " + badge
		var gait := day_text("front" if h.style == 0 else "close") if h.burst else HW.style_name(int(h.style))
		var form := day_text("meal" if h.poor_appetite else ("fit" if h.condition > 0 else ("off" if h.condition < 0 else "normal")))
		var tone := Readout.GAIN if h.condition > 0 else (Readout.LOSS if h.condition < 0 else Readout.Brand.PAPER)
		var notes := "%s   ·   %s   ·   %s   ·   %s   ·   %dm / %s   ·   %s" % [
			day_text("age") % int(h.age), day_text("family%d" % h.family), gait,
			day_text("focus%d" % h.specialty), int(h.dist_pref), HW.track_name(int(h.cond_pref)), str(h.recent)]
		var times := int(purchases.get(str(int(h.name_id)), 0))
		if times >= 3:
			notes += "   ·   " + Sheet.line("book_backed") % times
		var narrow := _seat != "entry" or size.x < 1100
		var stars := PackedStringArray()
		for key in ["star_class", "star_dist", "star_cond", "star_jockey"]:
			stars.append("★%d" % int(h[key]) if narrow else _stars(int(h[key])))
		rt.text = "%s[color=%s]●[/color] [b]%s[/b]   [color=#c8a050]%s[/color]   [b]×%.1f[/b]   [color=#%s]%s[/color]%s\n[color=#%s]%s[/color]" % [
			badge, "#" + _silk(i).to_html(false), _horse_name(h),
			"  ".join(stars), float(h.odds), tone.to_html(false), form, tag, Readout.MUTED.to_html(false), notes]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 56)
		rt.resized.connect(func(): btn.custom_minimum_size.y = maxf(56, rt.get_content_height() + 12))
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#141c28") if sel else Color("#0d1119")
		st.border_color = _ticket_color(i) if sel else (Color("#2d5a7a") if i == tip_target else Color("#1a2230"))
		st.border_width_left = 4
		st.set_corner_radius_all(5)
		st.content_margin_left = 12
		if picking and i == _pad_horse_idx:
			st.bg_color = st.bg_color.lightened(0.08)
			st.border_color = Readout.Brand.PAPER
			st.set_border_width_all(2)
			st.border_width_left = 5
		var foc_pick := st.duplicate()
		foc_pick.border_color = Color("#f0b429")
		foc_pick.set_border_width_all(2)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_stylebox_override("normal", st)
		var hov := st.duplicate(); hov.bg_color = Color("#1a2433")
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", st)
		btn.add_theme_stylebox_override("focus", foc_pick)
		var idx: int = i
		btn.pressed.connect(func(): _toggle_pick(idx))
		btn.add_child(rt)
		rt.set_anchors_preset(Control.PRESET_FULL_RECT)
		rt.offset_left = 12; rt.offset_top = 5
		vb.add_child(btn)
		if picking and i == _pad_horse_idx:
			vb.sort_children.connect(scroll.ensure_control_visible.bind(btn), CONNECT_DEFERRED)

	# ── 베팅 컨트롤 ──
	var controls := MarginContainer.new()
	UIStyle.apply_padding(controls, Vector4i(8, 0, 8, 0))
	board.add_child(controls)
	var bet_panel := VBoxContainer.new()
	bet_panel.name = "BetControls"
	bet_panel.add_theme_constant_override("separation", 7)
	controls.add_child(bet_panel)

	# 정보상 (오늘의 한 마리 — 진짜일까 함정일까)
	_build_dealer_row(bet_panel)
	_add_pad_hint(bet_panel, _race_legend)

	# 베팅종류 선택 (연승/단승/복승/삼쌍승/쌍승)
	var type_row := HBoxContainer.new()
	type_row.add_theme_constant_override("separation", 6)
	bet_panel.add_child(type_row)
	for t in range(BET_PICKS.size()):
		var tb := Button.new()
		tb.text = _bet_name(t)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if t == _bet_type:
			_style(tb, "#2a1e0e", "#d0a040")
			tb.add_theme_color_override("font_color", Color("#ffe7a0"))
		else:
			_style(tb, "#12161e", "#2a3242")
		var tt: int = t
		tb.pressed.connect(func(): _set_bet_type(tt))
		type_row.add_child(tb)

	var info := RichTextLabel.new()
	info.bbcode_enabled = true; info.fit_content = true; info.scroll_active = false
	info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_f(info); info.add_theme_font_size_override("normal_font_size", 16)
	info.custom_minimum_size = Vector2(0, 24)
	info.text = _bet_info_text()
	bet_panel.add_child(info)

	var previous := last_lost_stake()
	var preview: HBoxContainer
	if previous > 0:
		preview = Readout.strip(bet_panel)
		preview.name = "TicketComparison"
		preview.custom_minimum_size.y = 26
		var current := int(_session_stakes[_pad_stake_idx]) if ready and _race_tools < 0 else 0
		_preview_stake(preview, previous, current)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bet_panel.add_child(row)
	for stake_i in range(_session_stakes.size()):
		var amt: int = int(_session_stakes[stake_i])
		var b := Button.new()
		b.text = Readout.won(amt)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style(b, "#10231a", "#2a7a52")
		b.disabled = (not ready) or (GameState.money < float(amt))
		var a: int = amt
		b.pressed.connect(func(): _place_bet(float(a)))
		if not b.disabled:
			b.gui_input.connect(_point_at_stake.bind(stake_i, row, preview))
		if _race_tools < 0 and stake_i == _pad_stake_idx:
			if not b.disabled:
				_mark_pad_button(b)
			elif show_pad and not ready:
				UIStyle.override_color(b, "font_disabled_color", Readout.Brand.GOLD)
		row.add_child(b)
	var skip := Button.new()
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip.text = _tr("이 경주 패스 ▷", "Skip Race ▷")
	_style(skip, "#1a1a22", "#3a3a4a")
	skip.pressed.connect(_new_race)
	if _race_tools == 1:
		_mark_pad_button(skip)
	row.add_child(skip)


# Use the same device switch as the hints. While the pad owns input, an
# incidental pointer motion over a rebuilt button cannot take the selection.
func _point_at_stake(event: InputEvent, index: int, row: HBoxContainer, bar: HBoxContainer) -> void:
	if not event is InputEventMouseMotion or event.button_mask != 0 or ControllerHints.is_pad_active():
		return
	if _phase != Phase.BETTING or row.is_queued_for_deletion() or (_pad_stake_idx == index and _race_tools < 0):
		return
	var previous := _pad_stake_idx
	_pad_stake_idx = index
	if _race_tools >= 0:
		_race_tools = -1
		_render()
		return
	_style(row.get_child(previous), "#10231a", "#2a7a52")
	_mark_pad_button(row.get_child(index))
	if bar:
		_preview_stake(bar, last_lost_stake(), int(_session_stakes[index]))


# Keep the last paid ticket across a return to the track in the same week.
# Unfinished cards, tips and skipped races never replace it. Older saves do
# not identify the stake, and a first-place horse can still lose a trifecta.
func last_lost_stake() -> int:
	if not FULL_STORY_FLOW.is_full_run():
		return 0
	var ticket: Dictionary = _world.get("last_finished_ticket", {})
	if int(ticket.get("week", -1)) != GameState.turn:
		return 0
	return maxi(0, int(ticket.get("lost_stake", 0)))


func _preview_stake(bar: HBoxContainer, loss: int, stake: int) -> void:
	var lang := LocaleManager.language
	var words: Dictionary = WagerText.data.ticket_loss
	var left: Dictionary = WagerText.data.left
	var cells: Array = [[words.get(lang, words.en), Readout.won(-loss), Readout.LOSS]]
	if stake > 0 and GameState.money >= stake:
		var after := float(GameState.money) - stake
		var ink := Readout.LOSS if Risk.is_chase(loss, stake) else Readout.Brand.GOLD
		cells.append([Readout.word("stake"), Readout.won(stake), ink])
		cells.append([left.get(lang, left.en), Readout.won(after), Readout.cash_color(after)])
	Readout.metrics(bar, cells)


func _set_bet_type(t: int) -> void:
	if t < 0 or t >= BET_PICKS.size() or t == _bet_type: return
	_bet_type = t
	_picks = []
	_render()

# ── 정보상 (오늘의 한 마리 — 진짜 정보 vs 작전 함정) ──────────────
func _build_dealer_row(parent) -> void:
	if not _tip_seen:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if GameState.money < 3000:
			b.text = _tr("정보상에게 듣기  (현금 부족)", "Ask Tipster  (not enough cash)")
			_style(b, "#1a1620", "#3a2a3a"); b.disabled = true
		else:
			b.text = _tr("정보상에게 듣기   -3,000   (오늘의 한 마리...)", "Ask Tipster   -3,000   (today's one horse...)")
			_style(b, "#1c1726", "#5a4a7a")
			b.pressed.connect(_consult_dealer)
		if _race_tools == 0:
			_mark_pad_button(b)
		parent.add_child(b)
		if FULL_STORY_FLOW.is_full_run():
			var history := Label.new()
			history.text = _tip_record_line()
			_f(history)
			history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			parent.add_child(history)
		return
	# 팁 표시 — claim + 신뢰도(안목 낮으면 노이즈). 진짜/가짜는 숨긴다.
	var cred: float = float(_tip.get("cred", 0.5))
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true; rt.fit_content = true; rt.scroll_active = false
	rt.custom_minimum_size = Vector2(0, 30)
	_f(rt); rt.add_theme_font_size_override("normal_font_size", 16)
	var hint: String = ""
	if GameState.intelligence < 40:
		hint = _tr("  [color=#6a7080](안목이 낮아 진위를 가늠하기 어렵다)[/color]", "  [color=#6a7080](your read is too low to judge the tip)[/color]")
	rt.text = _tr("[color=#6cc5ff]\"%s\"[/color]   신뢰도 %s [color=#9aa4b8]%d%%[/color]%s", "[color=#6cc5ff]\"%s\"[/color]   Trust %s [color=#9aa4b8]%d%%[/color]%s") % [
		str(_tip.get("claim", "")), _cred_bar(cred), roundi(cred * 100.0), hint]
	if FULL_STORY_FLOW.is_full_run():
		# ORDER-840 G3: no hidden odds as a number; the tipster's record instead.
		rt.text = _tr("[color=#6cc5ff]\"%s\"[/color]   느낌 %s%s", "[color=#6cc5ff]\"%s\"[/color]   Feel %s%s") % [
			str(_tip.get("claim", "")), _cred_bar(cred), hint]
		var record_line := _tip_record_line()
		if record_line != "":
			rt.text += "\n[color=#9aa4b8]%s[/color]" % record_line
	parent.add_child(rt)

func _consult_dealer() -> void:
	if _phase != Phase.BETTING or _tip_seen: return
	if GameState.money < 3000:
		_flash(_tr("현금이 부족하다", "Not enough cash"), "#e85d5d"); return
	GameState.add_money(-3000)
	if FULL_STORY_FLOW.is_full_run():
		var book: Dictionary = _world.get("notebook", {})
		book.net = int(book.get("net", 0)) - 3000
		_world.notebook = book
	if not FULL_STORY_FLOW.is_full_run():
		GameState.addiction_tendency = clampi(GameState.addiction_tendency + 1, 0, 100)
	GameState.stats_changed.emit()
	# A paid read must not reroll the race or the next card.
	var read_rng := RandomNumberGenerator.new()
	read_rng.seed = hash([_rng.state, "tip"])
	_tip = HW.gen_tip(_race, read_rng, float(GameState.intelligence), MetaProgression.get_mastery("racetrack") >= 2)
	_tip_seen = true
	_race_tools = -1
	AudioManager.play("open_modal")
	_render()

func _cred_bar(cred: float) -> String:
	var n: int = clampi(roundi(cred * 5.0), 0, 5)
	var col: String = "#5de89c" if cred >= 0.6 else ("#e8c45d" if cred >= 0.4 else "#e85d5d")
	return "[color=%s]%s[/color][color=#39414f]%s[/color]" % [col, "●".repeat(n), "○".repeat(5 - n)]

func _toggle_pick(i: int) -> void:
	AudioManager.play("click")
	var need: int = BET_PICKS[_bet_type]
	var pos: int = _picks.find(i)
	if pos >= 0:
		_picks.remove_at(pos)
	elif need == 1:
		_picks = [i]                       # 단일 선택은 교체
	elif _picks.size() >= need:
		_flash(_tr("%s은 %d마리까지", "%s allows up to %d horses") % [_bet_name(_bet_type), need], "#e8c45d")
		return
	else:
		_picks.append(i)
	_render()

# 현재 선택 조합의 배당 (선택 완료 시)
func _current_odds() -> float:
	var need: int = BET_PICKS[_bet_type]
	if _picks.size() < need: return 0.0
	match _bet_type:
		BetType.PLACE: return HR.place_odds(_race, _picks[0])
		BetType.WIN: return float(_race["horses"][_picks[0]]["odds"])
		BetType.QUINELLA: return HR.quinella_odds(_race, _picks[0], _picks[1])
		BetType.EXACTA: return HR.exacta_odds(_race, _picks[0], _picks[1])
		BetType.TRIFECTA: return HR.trifecta_odds(_race, _picks[0], _picks[1], _picks[2])
	return 0.0

func _bet_info_text() -> String:
	var need: int = BET_PICKS[_bet_type]
	var hs: Array = _race["horses"]
	if _picks.size() < need:
		var left: int = need - _picks.size()
		var how: String = _tr("착순대로 ", "in order ") if BET_ORDERED[_bet_type] else ""
		return _tr("[color=#9aa4b8][b]%s[/b] · %s  →  %s%d마리 더 고르세요[/color]", "[color=#9aa4b8][b]%s[/b] · %s  →  choose %s%d more[/color]") % [
			_bet_name(_bet_type), _bet_desc(_bet_type), how, left]
	var names: Array = []
	for p in _picks:
		names.append("[color=#%s]%s\u00a0%s[/color]" % [_ticket_color(p).to_html(false), _bib(p), _horse_name(hs[p])])
	var joiner: String = " → " if BET_ORDERED[_bet_type] else " + "
	return _tr("[color=#cfe0ff][b]%s[/b]  %s   →   배당 [color=#ffe14d][b]×%.1f[/b][/color]  (베팅액을 고르세요)[/color]", "[color=#cfe0ff][b]%s[/b]  %s   →   Odds [color=#ffe14d][b]×%.1f[/b][/color]  (choose stake)[/color]") % [
		_bet_name(_bet_type), joiner.join(names), _current_odds()]

func _place_bet(stake: float) -> void:
	if _phase != Phase.BETTING or has_node("CasinoSheet") or not _valid_ticket(stake):
		return
	if _seat != "entry" and (_seat == "private" or GameState.money - stake < GameState.get_monthly_required_cash()):
		Sheet.new().ticket(self, int(stake), _commit_ticket.bind(stake), _back_to_race)
		return
	_commit_ticket(stake)


func _valid_ticket(stake: float) -> bool:
	if stake != int(stake) or int(stake) not in _session_stakes or _picks.size() != BET_PICKS[_bet_type]:
		return false
	for pick in _picks:
		if pick < 0 or pick >= _race.horses.size() or _picks.count(pick) != 1:
			return false
	if GameState.money < stake:
		_flash(_tr("현금이 부족하다", "Not enough cash"), "#e85d5d")
		return false
	return true


func _commit_ticket(stake: float) -> void:
	if _phase != Phase.BETTING or not _valid_ticket(stake):
		return
	if not Sheet.accept_wager(self):
		return
	_bet_stake = stake
	_phase = Phase.RACE
	if is_instance_valid(_leave_button):
		_leave_button.disabled = true
	if FULL_STORY_FLOW.is_full_run():
		Risk.evening(Risk.TRACK)
	GameState.add_money(-stake)
	AudioManager.play_haptic(&"commit_wager")
	AudioManager.play_varied("chip_place")
	if not FULL_STORY_FLOW.is_full_run():
		var add := 3 + (4 if _last_lost else 0) + (2 if _bet_type == BetType.TRIFECTA else 0)
		GameState.addiction_tendency = clampi(GameState.addiction_tendency + add, 0, 100)
	GameState.gambling_tendency = clampi(GameState.gambling_tendency + 2, 0, 100)
	GameState.stats_changed.emit()
	_start_race()

# ── 레이스 ────────────────────────────────────────────────────
func _start_race() -> void:
	BGMPlayer.enter_ambient_bed(0.55)
	# 증명된 모델로 공정한 착순 결정
	_finish = HR.simulate(_race, _rng)
	# 영속 세계에 결과 기록 (재등장 시 전적으로 쌓임)
	HW.record(_world, _race, _finish, GameState.turn)
	_prepare_runners()
	_watch = _picks[0]
	_race_t = 0.0
	_race_call_t = 0.0
	_final_stretch_sfx_played = false
	_call_id = ""
	_start_serial += 1
	_refresh_top()
	_set_background(BG_TRACK_PATH, 0.50, 0.62)
	if _seat == "private":
		_bg_img.texture = seat_view(_seat)
		_bg_img.modulate = Color.WHITE
		_bg_scrim.color = Color(_lounge_ink(), 0.74)
	_clear()
	_render_race()
	if skip_countdown_for_smoke:
		AudioManager.play("race_gate")
		set_process(true)
	else:
		_run_countdown()

func _prepare_runners() -> void:
	# The model owns split times. Synthetic legacy fixtures may only
	# supply an order. Never change an actual result to suit a camera.
	_race_dur = 0.0
	for rank in _finish.size():
		var h: Dictionary = _finish[rank]
		if not h.has("splits"):
			h._ftime = 12.0 + rank * 0.25
		_race_dur = maxf(_race_dur, float(h._ftime))
	_runner_names.clear()
	for horse in _race.horses:
		_runner_names.append(_horse_name(horse))
	_board_caption = _canvas_caption("LIVE ORDER")
	_ticket_caption = _tr("마권", "Race ticket") + "  ·  " + _bet_name(_bet_type)


func _run_countdown() -> void:
	var overlay := Label.new()
	overlay.set_anchors_preset(Control.PRESET_CENTER)
	overlay.offset_left = -100; overlay.offset_right = 100
	overlay.offset_top  = -60;  overlay.offset_bottom = 60
	overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	overlay.add_theme_font_size_override("font_size", 72)
	overlay.add_theme_color_override("font_color", Color("#f0c45d"))
	_f(overlay, true)
	add_child(overlay)
	var steps := ["3", "2", "1", _tr("출발!", "GO!")]
	var colors := [Color("#e85d5d"), Color("#e8a05d"), Color("#e8e05d"), Color("#5de8a0")]
	_play_countdown_step(overlay, steps, colors, 0)

func _play_countdown_step(overlay: Label, steps: Array, colors: Array, idx: int) -> void:
	if not is_instance_valid(overlay):
		return
	if idx >= steps.size():
		overlay.queue_free()
		_flash(_tr("출발!", "GO!"), "#f0c45d")
		_screen_flash(Color("#f0c45d"), 0.14, 0.28)
		_shake_node(_content, 4.0, 0.18)
		AudioManager.play("race_gate")
		set_process(true)
		return
	overlay.text = str(steps[idx])
	overlay.add_theme_color_override("font_color", colors[idx])
	var tw := create_tween()
	tw.tween_property(overlay, "scale", Vector2(1.3, 1.3), 0.0)
	tw.tween_property(overlay, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK)
	var next_idx: int = idx + 1
	var delay: float = 0.42 if next_idx < steps.size() else 0.25
	var serial := _start_serial
	get_tree().create_timer(delay).timeout.connect(
		func():
			if _phase == Phase.RACE and _start_serial == serial and visible:
				_play_countdown_step(overlay, steps, colors, next_idx)
			elif is_instance_valid(overlay):
				overlay.queue_free(),
		CONNECT_ONE_SHOT)

func _render_race() -> void:
	_oval.reduce_motion = bool(SaveManager.get_setting("reduce_motion", SaveManager.get_setting("reduced_motion", false)))
	if _track == null or not is_instance_valid(_track):
		_track = Control.new()
		_track.set_anchors_preset(Control.PRESET_FULL_RECT)
		_track.offset_top = 10; _track.offset_bottom = -10
		_track.draw.connect(_draw_track)
		_track.gui_input.connect(_watch_click)
		_content.add_child(_track)
	_track.queue_redraw()

func _process(delta: float) -> void:
	if _phase != Phase.RACE:
		return
	_race_t += delta * _speed
	_update_race_sfx(delta)
	if is_instance_valid(_track):
		_track.queue_redraw()
	_update_race_call(delta)
	if _race_t >= _race_dur + 0.45 * _speed:
		set_process(false)
		if _replaying:
			_end_review()
		else:
			_finish_race()

func _update_race_call(delta: float) -> void:
	_race_call_t += delta
	if _race_call_t < 0.10:
		return
	_race_call_t = 0.0
	var hs: Array = _race.horses
	var leader := _current_display_leader()
	if leader < 0:
		return
	var front := _display_progress(hs[leader], leader)
	var subject := leader
	var key := "leading"
	var event := str(_race.get("incident", ""))
	if front >= 1.0:
		key = "passed"
	elif (1.0 - front) * float(_race.distance) <= Oval.RUN_IN:
		key = "runin"
		if not _final_stretch_sfx_played:
			_final_stretch_sfx_played = true
			AudioManager.play("race_crowd_rise", -11.0)
			AudioManager.play_haptic(&"danger_impact")
			if not _oval.reduce_motion:
				_shake_node(_content, 3.0, 0.16)
	elif not event.is_empty() and front >= 0.50 and front < 0.71:
		key = event
		subject = int(_race.affected)
	var call_id := key + str(subject)
	if call_id != _call_id:
		_call_id = call_id
		var color := _silk(subject)
		_set_race_msg(day_text(key) % _runner_names[subject], color.to_html(false))


func _update_race_sfx(_delta: float) -> void:
	# The take contains a whole stride sequence. Keep a single voice free of the UI pool.
	if not _hooves:
		_hooves = AudioStreamPlayer.new()
		add_child(_hooves)
	if not AudioManager.sfx_enabled:
		_hooves.stop()
		return
	if not _hooves.playing:
		AudioManager.play_on(_hooves, "horse_gallop", -12.0)
	var progress := clampf(_race_t / maxf(_race_dur, 0.1), 0.0, 1.0)
	_hooves.pitch_scale = lerpf(0.91, 1.10, progress)

func _stop_hooves() -> void:
	if _hooves:
		_hooves.stop()

func _live_order(horses: Array) -> Array:
	# No forecast at the gate. Break ties only after the runners cross.
	var order := range(horses.size())
	var progress := PackedFloat64Array()
	for i in order:
		progress.append(_display_progress(horses[i], i))
	order.sort_custom(func(a: int, b: int) -> bool:
		if progress[a] != progress[b]:
			return progress[a] > progress[b]
		if progress[a] >= 1.0:
			return horses[a]._ftime < horses[b]._ftime
		return a < b)
	return order


func _current_display_leader() -> int:
	var order := _live_order(_race.get("horses", []))
	return -1 if order.is_empty() else int(order[0])


func _set_race_msg(text: String, color: String) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", Color(color))
	_msg.visible = true

func _draw_track() -> void:
	if _phase != Phase.RACE or not is_instance_valid(_track):
		return
	var sz: Vector2 = _track.size
	if sz.x < 40 or sz.y < 40: return
	var hs: Array = _race.horses
	var width := clampf(sz.x * 0.26, 292, 382)
	var left := sz.x - width - 20.0
	var order := _live_order(hs)
	_oval.draw(self, Rect2(20, 16, left - 36.0, sz.y - 76.0), order)
	_draw_live_board(order, _font_bold, sz, left)


func _bib(index: int) -> String:
	return "#%d" % (index + 1)


func _ticket_color(index: int) -> Color:
	var slot := _picks.find(index)
	return _ticket_colors[slot] if slot >= 0 else Readout.Brand.PAPER


func _draw_bib(center: Vector2, index: int, pointer := false) -> void:
	var color := _ticket_color(index)
	var box := Rect2(center.round() - Vector2(22, 13), Vector2(44, 26))
	_track.draw_rect(box.grow(2.0), INK)
	_track.draw_rect(box, color)
	if pointer:
		var tip := Vector2(box.get_center().x, box.end.y)
		_track.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(0, 9), tip + Vector2(9, -1)]), INK)
		_track.draw_colored_polygon(PackedVector2Array([tip + Vector2(-7, -1), tip + Vector2(0, 6), tip + Vector2(7, -1)]), color)
	_track.draw_string(_font_bold, box.position + Vector2(0, 20), _bib(index),
		HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 19, INK)


func _draw_runner_name(text: String, pos: Vector2, width: float, color: Color, selected: bool) -> void:
	var font := _font_bold if selected else _font
	var size := 19 if selected else 17
	while size > 13 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	_track.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, color)


func _draw_live_board(order: Array, f: Font, sz: Vector2, left: float) -> void:
	var width := sz.x - left - 20.0
	var room := sz.y - 76.0
	var ticket_h := 122.0 if _seat == "private" else 96.0
	# Keep the live readout below the ticket without covering the last
	# runner or changing which row is hit when the camera follows a rival.
	var row_h := minf(56, (room - 56.0 - ticket_h - 132.0) / order.size())
	var board := Rect2(left, 16.0, width, 56.0 + row_h * order.size())
	_track.draw_rect(board, Color(_lounge_ink(), 0.96) if _seat == "private" else Color(INK, 0.94))
	_track.draw_rect(Rect2(left, board.position.y, width, 3), _seat_color())
	_track.draw_string(f, Vector2(left + 16, 49), _board_caption,
		HORIZONTAL_ALIGNMENT_LEFT, width - 32, 19, Readout.Brand.GOLD)
	_track.draw_string(f, Vector2(board.end.x - 158, 48), ControllerHints.legend("↑↓  " + day_text("switch")),
		HORIZONTAL_ALIGNMENT_RIGHT, 142, 16, Readout.Brand.PAPER)
	_watch_rows.resize(order.size())
	for rank in order.size():
		var idx: int = order[rank]
		var selected := idx in _picks
		var accent := _silk(idx)
		var y := 64.0 + row_h * (rank + 0.5)
		var row := Rect2(left + 8, y - row_h / 2, width - 16, row_h - 2)
		_watch_rows[idx] = row
		if selected:
			var marker := _ticket_color(idx)
			_track.draw_rect(row, Color(marker, 0.14))
			_track.draw_rect(Rect2(row.position, Vector2(4, row.size.y)), marker)
			_draw_bib(Vector2(row.end.x - 34, y - 1), idx)
		elif rank % 2 == 0:
			_track.draw_rect(row, Color(Readout.Brand.PAPER, 0.04))
		if not selected:
			_track.draw_string(f, Vector2(row.end.x - 56, y + 6), _bib(idx), HORIZONTAL_ALIGNMENT_CENTER, 44, 17, accent)
		if _watch == idx:
			_track.draw_rect(row, Readout.Brand.PAPER, false, 1.5)
		_track.draw_string(f, Vector2(left + 14, y + 6), str(rank + 1), HORIZONTAL_ALIGNMENT_CENTER, 32, 20, Readout.Brand.PAPER)
		_draw_runner_name(_runner_names[idx], Vector2(left + 56, y + 6), width - 130, accent, selected)

	var ticket := Rect2(left, board.end.y + 12, width, ticket_h)
	_track.draw_rect(ticket, Color(_lounge_ink().lerp(Readout.LOSS, 0.055), 0.98) if _seat == "private" else Color(INK, 0.94))
	if _seat == "private":
		_track.draw_rect(ticket, _seat_color(), false, 1.5)
	_track.draw_string(f, ticket.position + Vector2(14, 30), Sheet.line("my_order") if _seat == "private" else _ticket_caption, HORIZONTAL_ALIGNMENT_LEFT,
		width - 28, 17, Readout.Brand.PAPER)
	var x := ticket.get_center().x - 45.0 * (_picks.size() - 1)
	var y := ticket.position.y + 62
	for slot in _picks.size():
		if slot > 0:
			_track.draw_string(f, Vector2(x - 65, y + 6), "→" if BET_ORDERED[_bet_type] else "+",
				HORIZONTAL_ALIGNMENT_CENTER, 40, 21, Readout.Brand.PAPER)
		_draw_bib(Vector2(x, y), _picks[slot])
		if _seat == "private" and _race_t > 0.0:
			var place := Sheet.line("track_rank") % (order.find(_picks[slot]) + 1)
			_track.draw_string(f, Vector2(x - 41, y + 46), place,
				HORIZONTAL_ALIGNMENT_CENTER, 82, 19, _ticket_color(_picks[slot]))
		x += 90.0
	_oval.draw_watch(self, Rect2(left, ticket.end.y + 12, width, 108))


func _display_progress(h: Dictionary, _index: int) -> float:
	if h.has("splits"):
		return HR.progress(h, _race_t)
	return clampf(_race_t / maxf(float(h.get("_ftime", _race_dur)), 0.01), 0, 1)


func _finish_race() -> void:
	if _replaying:
		_end_review()
		return
	set_process(false)
	_stop_hooves()
	if _phase != Phase.RACE or not visible:
		return
	_phase = Phase.RESULT
	if is_instance_valid(_leave_button):
		_leave_button.disabled = false
	_pad_result_idx = 0
	_completed_races += 1
	GameState.flags["racetrack_bet_settled"] = true
	GameState.flags["racetrack_bet_first"] = true
	_record_tip_outcome()
	AudioManager.play("race_finish", -10.0)
	if is_instance_valid(_msg):
		_msg.visible = false
	var payout: float = 0.0
	match _bet_type:
		BetType.PLACE: payout = HR.payout_place(_race, _picks[0], _bet_stake, _finish)
		BetType.WIN: payout = HR.payout_win(_race, _picks[0], _bet_stake, _finish)
		BetType.QUINELLA: payout = HR.payout_quinella(_race, _picks[0], _picks[1], _bet_stake, _finish)
		BetType.EXACTA: payout = HR.payout_exacta(_race, _picks[0], _picks[1], _bet_stake, _finish)
		BetType.TRIFECTA: payout = HR.payout_trifecta(_race, _picks[0], _picks[1], _picks[2], _bet_stake, _finish)
	if FULL_STORY_FLOW.is_full_run():
		var row := Risk.evening(Risk.TRACK)
		# Preserve the previous ticket on saves made before the weekly ledger.
		row.last_loss = last_lost_stake()
		Risk.settle_outside(row, roundi(_bet_stake), roundi(payout - _bet_stake), _completed_races == 1, roundi(GameState.money))
		HW.Study.settle(_world, Visits.evening(), _race.horses, _picks, _finish[0],
			roundi(payout - _bet_stake), _bet_type == BetType.WIN, GameState.flags.get("racetrack_guide_met", false))
	# The first horse on the player's ticket is also defined for multi-horse bets.
	# The stake is a whole-ticket result, independent of this horse’s placing.
	var horse: Dictionary = _race.horses[_picks[0]]
	for rank in _finish.size():
		if int(_finish[rank].rid) == int(horse.rid):
			_world["last_finished_ticket"] = {
				"rid": int(horse.rid), "name_id": int(horse.name_id), "name": str(horse.name),
				"rank": rank + 1, "distance": int(_race.distance),
				"form": "" if horse.history.is_empty() else str(horse.recent),
			}
			if FULL_STORY_FLOW.is_full_run():
				_world.last_finished_ticket["week"] = int(GameState.turn)
				_world.last_finished_ticket["lost_stake"] = roundi(_bet_stake) if payout <= 0 else 0
			break
	if payout > 0:
		GameState.add_money(payout)
		if FULL_STORY_FLOW.is_full_run():
			Risk.remember_peak(GameState.get_total_asset_value())
		var profit := payout - _bet_stake
		AudioManager.play_delayed("chip_collect", 0.16)
		AudioManager.play_casino_result(profit, float(_bet_stake), profit >= float(_bet_stake) * 10.0)
		_screen_flash(Color("#f0b429"), 0.22, 0.44)
		_shake_node(_content, 5.0, 0.22)
		_last_lost = false
	else:
		AudioManager.play_casino_result(-float(_bet_stake), float(_bet_stake))
		_screen_flash(Color("#d73a49"), 0.22, 0.38)
		_shake_node(_content, 10.0, 0.30)
		_last_lost = true
	GameState.stats_changed.emit()
	_payout_amt = payout
	_render()

var _payout_amt: float = 0.0

func _render_result() -> void:
	var won := _payout_amt > 0.0
	var net: float = _payout_amt - _bet_stake if won else -_bet_stake
	var result_col := Color("#5de89c") if net >= 0.0 else Color("#e85d5d")

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 72; panel.offset_top = 8; panel.offset_right = -72; panel.offset_bottom = 542
	panel.add_theme_stylebox_override("panel", _result_style("#251419" if _seat == "private" else "#070b10", _seat_color().to_html(false), 0.94, 2, 8))
	_content.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	UIStyle.apply_notice_spacing(box, 7)
	margin.add_child(box)

	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(header)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)

	var title := Label.new()
	_f(title, true); title.add_theme_font_size_override("font_size", 24)
	title.text = _tr("경주 결과", "Race Result")
	if _seat != "entry":
		title.text += "    /    " + Sheet.line("box_report" if _seat == "private" else "seat_view")
	title.add_theme_color_override("font_color", Color("#f7e6b2"))
	title_box.add_child(title)

	var subtitle := Label.new()
	_f(subtitle); subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.text = _tr("PHOTO FINISH VERIFIED  ·  %s  ·  베팅 %s", "PHOTO FINISH VERIFIED  ·  %s  ·  Bet %s") % [_bet_name(_bet_type), Readout.won(_bet_stake)]
	if int(_race.get("affected", -1)) >= 0:
		var event_name := _horse_name(_race.horses[_race.affected])
		subtitle.text = day_text(_race.incident) % event_name
	subtitle.add_theme_color_override("font_color", Readout.COOL)
	title_box.add_child(subtitle)

	var stamp := Label.new()
	_f(stamp, true); stamp.add_theme_font_size_override("font_size", 24)
	stamp.text = _tr("적중", "HIT") if won else _tr("미적중", "MISS")
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stamp.add_theme_color_override("font_color", result_col)
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_END
	header.add_child(stamp)
	# Let the header finish layout before scaling the text, not a half-screen cell.
	stamp.resized.connect(func(): stamp.pivot_offset = stamp.size * 0.5)
	_pulse_node(stamp, 1.08, 0.32)

	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	box.add_child(body)

	var order_panel := PanelContainer.new()
	order_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_panel.add_theme_stylebox_override("panel", _result_style("#101722", "#2e3a52", 0.92, 1, 6))
	body.add_child(order_panel)

	var order_margin := MarginContainer.new()
	order_margin.add_theme_constant_override("margin_left", 14)
	order_margin.add_theme_constant_override("margin_top", 12)
	order_margin.add_theme_constant_override("margin_right", 14)
	order_margin.add_theme_constant_override("margin_bottom", 12)
	order_panel.add_child(order_margin)

	var order_box := VBoxContainer.new()
	order_box.add_theme_constant_override("separation", 3)
	order_margin.add_child(order_box)

	var order_title := Label.new()
	_f(order_title, true); order_title.add_theme_font_size_override("font_size", 15)
	order_title.text = _tr("착순 보드", "Finish Board") + "      /      " + day_text("review")
	order_title.add_theme_color_override("font_color", Color("#e8eaf0"))
	order_box.add_child(order_title)

	for rank in _finish.size():
		order_box.add_child(_make_result_row(rank))

	var ticket_panel := PanelContainer.new()
	ticket_panel.custom_minimum_size = Vector2(420, 0)
	ticket_panel.add_theme_stylebox_override("panel", _result_style("#e3d8bd", "#9a8d70", 1.0, 1, 2))
	body.add_child(ticket_panel)

	var ticket_margin := MarginContainer.new()
	ticket_margin.add_theme_constant_override("margin_left", 18)
	ticket_margin.add_theme_constant_override("margin_top", 14)
	ticket_margin.add_theme_constant_override("margin_right", 18)
	ticket_margin.add_theme_constant_override("margin_bottom", 14)
	ticket_panel.add_child(ticket_margin)

	var ticket := VBoxContainer.new()
	ticket.add_theme_constant_override("separation", 8)
	ticket_margin.add_child(ticket)

	var ticket_title := Label.new()
	_f(ticket_title, true); ticket_title.add_theme_font_size_override("font_size", 16)
	ticket_title.text = _tr("마권", "Race ticket") + "  ·  " + _bet_name(_bet_type)
	ticket_title.add_theme_color_override("font_color", Color("#3a3a2a"))
	ticket.add_child(ticket_title)

	var pick_lbl := Label.new()
	_f(pick_lbl); pick_lbl.add_theme_font_size_override("font_size", 18)
	pick_lbl.text = _pick_summary_text()
	pick_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pick_lbl.add_theme_color_override("font_color", Color("#343a40"))
	ticket.add_child(pick_lbl)
	if _seat == "private":
		var positions := PackedStringArray()
		for index in _picks:
			var rank := _finish.find(_race.horses[index]) + 1
			positions.append("%s  %s" % [_bib(index), Sheet.line("track_rank") % rank])
		var analysis := UIStyle.make_wrap_label("    ·    ".join(positions), 17, "#653e29", true)
		analysis.name = "TicketFinishRanks"
		ticket.add_child(analysis)

	var stake_lbl := Label.new()
	_f(stake_lbl); stake_lbl.add_theme_font_size_override("font_size", 16)
	stake_lbl.text = Readout.word("stake") + "   " + Readout.won(_bet_stake) + "   │   " + Readout.word("payout") + "   " + Readout.won(_payout_amt)
	stake_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stake_lbl.add_theme_color_override("font_color", Color("#444b53"))
	ticket.add_child(stake_lbl)

	var net_lbl := Label.new()
	_f(net_lbl, true); net_lbl.add_theme_font_size_override("font_size", 26)
	net_lbl.text = _tr("손익  %s", "P/L  %s") % _signed_money(net)
	net_lbl.add_theme_color_override("font_color", Color("#2a3a2a") if net >= 0 else Color("#6f3a3a"))
	ticket.add_child(net_lbl)
	_pulse_node(net_lbl, 1.10, 0.34)

	var photo := Control.new()
	photo.custom_minimum_size = Vector2(0, 150 if _tip_seen and GameState.addiction_tendency >= 70 else 164)
	photo.draw.connect(func(): _draw_finish_photo(photo))
	box.add_child(photo)
	if FULL_STORY_FLOW.is_full_run() and _world.get("notebook", {}).has("counts"):
		_add_race_notes(photo)

	# 정보상 팁을 샀다면 진위 공개 — 다음엔 안목을 믿을지 학습
	if _tip_seen:
		var hit := _tip_finished_first()
		var verdict := Label.new()
		_f(verdict); verdict.add_theme_font_size_override("font_size", 16)
		if bool(_tip.get("is_true", false)):
			verdict.text = _tr("정보상은 진짜였다 — '%s' (지목마 %s)", "The tipster was real — '%s' (%s)") % [
				str(_tip.get("name", "")), _tr("1착 적중", "finished 1st") if hit else _tr("이번엔 안 풀림", "didn't land this time")]
			verdict.add_theme_color_override("font_color", Color("#6cc5ff"))
		else:
			verdict.text = _tr("정보상은 함정이었다 — '%s'는 작전이었다", "The tipster was a trap — '%s' was a pump") % str(_tip.get("name", ""))
			verdict.add_theme_color_override("font_color", Color("#c47a7a"))
		box.add_child(verdict)

	if GameState.addiction_tendency >= 70:
		var warn := Label.new()
		_f(warn); warn.add_theme_font_size_override("font_size", 16)
		if FULL_STORY_FLOW.is_full_run():
			warn.text = _tr("지갑을 다시 열었다. 다음 경주까지 남은 시간을 손가락으로 셌다.",
				"He opened his wallet again and counted the minutes to the next race on his fingers.")
		else:
			warn.text = _tr("위험 신호: '딱 한 번만 더'가 가장 위험하다. (중독도 %d)", "Danger signal: 'just one more' is the trap. (Addiction %d)") % GameState.addiction_tendency
		warn.add_theme_color_override("font_color", Color("#e8a05d"))
		box.add_child(warn)

	_add_pad_hint(box, _result_legend)

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = -56; row.offset_left = 24; row.offset_right = -24
	row.add_theme_constant_override("separation", 10)
	_content.add_child(row)
	var again := Button.new()
	again.text = _tr("다음 경주", "Next Race")
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style(again, "#231016", "#a03a4a")
	again.pressed.connect(_new_race)
	if _should_show_pad_cursor() and _pad_result_idx == 0:
		_mark_pad_button(again)
	row.add_child(again)
	var leave := Button.new()
	leave.text = _tr("오늘은 그만, 나간다", "I'm done for today")
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style(leave, "#10231a", "#2a7a52")
	leave.pressed.connect(_on_exit)
	if _should_show_pad_cursor() and _pad_result_idx == 1:
		_mark_pad_button(leave)
	row.add_child(leave)
	var pid := _recipient()
	if not pid.is_empty():
		var share := Button.new()
		share.name = "ShareRace"
		share.text = Sheet.line("book_share_" + pid)
		share.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style(share, "#172133", "#829ab3")
		share.pressed.connect(_share_result)
		if _should_show_pad_cursor() and _pad_result_idx == 2:
			_mark_pad_button(share)
		row.add_child(share)


func _subject() -> String:
	var net := roundi(_payout_amt - _bet_stake)
	if absi(net) >= 500000:
		return "win" if net > 0 else "loss"
	var id := str(int(_race.horses[_picks[0]].name_id))
	return "horse" if int(_world.notebook.counts.get(id, 0)) >= 3 else ""


func _recipient() -> String:
	if _phase != Phase.RESULT or not FULL_STORY_FLOW.is_full_run() or not _reply.is_empty() or _picks.is_empty():
		return ""
	var book: Dictionary = _world.get("notebook", {})
	if not book.has("counts") or int(book.get("sent_month", -1)) == Visits.month(Visits.evening()):
		return ""
	var pid := Visits.partner()
	if pid.is_empty() or Visits.channel(pid, Visits.evening()).is_empty():
		return ""
	var subject := _subject()
	if subject.is_empty() or book.get("shared", {}).has(pid + "_" + subject):
		return ""
	return pid


func _share_result() -> void:
	var pid := _recipient()
	if pid.is_empty():
		return
	var subject := _subject()
	var key := pid + "_" + subject
	var book: Dictionary = _world.notebook
	var shared: Dictionary = book.get("shared", {})
	shared[key] = int(_race.horses[_picks[0]].name_id)
	book.shared = shared
	book.last_text = pid
	book.sent_month = Visits.month(Visits.evening())
	_reply = Sheet.line("book_" + key)
	if subject == "horse":
		if pid == "jiyeon" and Visits.channel(pid, Visits.evening()) == "busan":
			_reply = Sheet.line("book_busan")
		else:
			_reply = _reply % _horse_name(_race.horses[_picks[0]])
	_pad_result_idx = 1
	_render()


func _make_result_row(rank: int) -> Control:
	var h: Dictionary = _finish[rank]
	var hidx: int = _race["horses"].find(h)
	var row_panel := PanelContainer.new()
	var is_winner := rank == 0
	var is_pick := hidx in _picks
	var border := _ticket_color(hidx).to_html(false) if is_pick else ("#d8ad4d" if is_winner else "#273246")
	row_panel.add_theme_stylebox_override("panel", _result_style("#0b111a", border, 0.78, 1, 5))
	# Keep all five to seven results visible in the same space as the ticket.
	row_panel.custom_minimum_size = Vector2(0, floorf(186.0 / _finish.size()) - 3.0)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 1)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 1)
	row_panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	margin.add_child(row)

	var badge := Label.new()
	_f(badge, true); badge.add_theme_font_size_override("font_size", 16)
	badge.text = "%d" % (rank + 1)
	badge.custom_minimum_size = Vector2(28, 0)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_color_override("font_color", Color("#f7e6b2") if is_winner else Color("#b9c3d6"))
	row.add_child(badge)

	var name := Label.new()
	_f(name, true); name.add_theme_font_size_override("font_size", 17)
	name.text = _bib(hidx) + "  " + _horse_name(h)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.add_theme_color_override("font_color", _silk(hidx))
	row.add_child(name)

	if h.has("splits"):
		var ranks := PackedStringArray()
		for k in [1, 2, 4]:
			var position := 1
			for runner in _finish:
				position += int(runner.splits[k] < h.splits[k])
			ranks.append(str(position))
		var times := UIStyle.make_label(" → ".join(ranks), 16, Readout.Brand.PAPER.to_html(), true, HORIZONTAL_ALIGNMENT_CENTER)
		times.name = "SplitRanks"
		times.clip_text = false
		times.custom_minimum_size.x = 104
		row.add_child(times)
	var odds := Label.new()
	_f(odds); odds.add_theme_font_size_override("font_size", 17)
	var pick_suffix := ""
	if is_pick:
		pick_suffix = "  " + _tr("내 선택", "My Choice")
	odds.text = "×%.1f%s" % [float(h["odds"]), pick_suffix]
	odds.custom_minimum_size.x = 172
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	odds.add_theme_color_override("font_color", _ticket_color(hidx) if is_pick else Readout.MUTED)
	row.add_child(odds)
	return row_panel

func _pick_summary_text() -> String:
	if not _race.has("horses"):
		return _tr("선택 없음", "No selection")
	var hs: Array = _race["horses"]
	var parts := PackedStringArray()
	for i in range(_picks.size()):
		var idx := int(_picks[i])
		if idx < 0 or idx >= hs.size():
			continue
		parts.append("%s\u00a0%s" % [_bib(idx), _horse_name(hs[idx])])
	var joiner := "  →  " if BET_ORDERED[_bet_type] else "  +  "
	return joiner.join(parts)

func _signed_money(amount: float) -> String:
	return Readout.won(amount, true)

func _add_race_notes(photo: Control) -> void:
	var horse: Dictionary = _race.horses[_picks.front()]
	var book: Dictionary = _world.notebook
	var backed := int(book.counts.get(str(int(horse.name_id)), 0))
	var mid := 1
	for runner in _race.horses:
		if runner.splits[2] < horse.splits[2]:
			mid += 1
	var notes := VBoxContainer.new()
	notes.name = "RaceNotebook"
	notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.add_child(notes)
	notes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notes.offset_left = 255
	notes.offset_right = -322
	notes.offset_top = 18
	UIStyle.apply_notice_spacing(notes, 4)
	var nameplate := Sheet.line("book_middle") % [_horse_name(horse), mid, _finish.find(horse) + 1]
	notes.add_child(UIStyle.make_wrap_label(nameplate, 19, _silk(_picks[0]).to_html(), true))
	var line := HR.bend_line(horse, 600.0)
	var side := Sheet.line("book_inside" if line < 0 else "book_wide")
	var fit := Sheet.line("book_fit" if line * HW.Study.bend_bias(_race.track_i, _race.front) < 0 else "book_fight")
	notes.add_child(UIStyle.make_wrap_label(Sheet.line("book_line") % [side, fit, backed], 17, Readout.Brand.PAPER.to_html()))
	var comment := _reply
	if comment.is_empty() and _bet_type == BetType.WIN:
		var guide: Array = book.get("guide", [0, 0, 0])
		var duel: Array = book.get("public", [0, 0, 0])
		if int(guide[2]) == 5 and _picks.front() != 2 and int(guide[0]) > int(guide[1]):
			comment = Sheet.line("book_veteran")
		elif int(guide[2]) > 0 and (int(guide[2]) % 3 == 0 or int(duel[2]) == 0):
			comment = Sheet.line("book_guide") % [int(guide[0]), int(guide[1])]
		elif int(duel[2]) > 0:
			comment = Sheet.line("book_duel") % [int(duel[0]), int(duel[1])]
	if not comment.is_empty():
		notes.add_child(UIStyle.make_wrap_label(comment, 17, Readout.Brand.GOLD.to_html()))


func _draw_finish_photo(ctrl: Control) -> void:
	var sz := ctrl.size
	if sz.x < 60.0 or sz.y < 60.0:
		return
	var f := _font_bold
	var rect := Rect2(Vector2(0.0, 8.0), Vector2(sz.x, sz.y - 16.0))
	ctrl.draw_rect(Rect2(rect.position + Vector2(0.0, 5.0), rect.size), Color(0, 0, 0, 0.28), true)
	ctrl.draw_rect(rect, Color(0.025, 0.030, 0.040, 0.72), true)
	ctrl.draw_rect(rect, Color("#f0c45d"), false, 1.0)
	ctrl.draw_string(f, rect.position + Vector2(16.0, 24.0), _canvas_caption("PHOTO FINISH"),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Readout.Brand.GOLD)
	var finish_x := rect.end.x - 110.0
	var camera := Oval.new()
	camera.canvas = ctrl
	camera.font = _font_bold
	var sand := Oval.track_sand(int(_race.track_i)).lerp(Readout.Brand.PAPER, 0.15)
	ctrl.draw_rect(Rect2(finish_x - 200, rect.position.y + 30.0, 224, rect.size.y - 38), sand)
	ctrl.draw_line(Vector2(finish_x, rect.position.y + 28.0), Vector2(finish_x, rect.end.y - 12.0), Color("#ffffff"), 2.0)
	for k in range(0, int(rect.size.y - 40.0), 10):
		var tile := Color(1, 1, 1, 0.68) if (k / 10) % 2 == 0 else Color(0, 0, 0, 0.62)
		ctrl.draw_rect(Rect2(Vector2(finish_x - 4.0, rect.position.y + 30.0 + float(k)), Vector2(8.0, 5.0)), tile, true)
	for rank in range(min(3, _finish.size())):
		var h: Dictionary = _finish[rank]
		var hidx: int = _race["horses"].find(h)
		var col := _silk(hidx)
		var y := rect.position.y + 48.0 + float(rank) * 29.0
		# Freeze the field at the instant the winner crosses. Keep each
		# runner on a separate line so photo finishes remain legible.
		var elapsed := float(_finish.front()._ftime)
		var gap_m := (1.0 - HR.progress(h, elapsed)) * float(_race.distance) if h.has("splits") else 0.0
		var x := finish_x - 22.0 - clampf(gap_m * 2.0, 0.0, 148.0)
		ctrl.draw_line(Vector2(rect.position.x + 28.0, y + 14.0), Vector2(rect.end.x - 28.0, y + 14.0), Color(1, 1, 1, 0.08), 1.0)
		camera.draw_side(HORSE_TEX, h, hidx, col, Vector2(x, y), 49.0, float(_race.distance) - gap_m)
		var bib := Rect2(Vector2(finish_x + 35, y - 10.0), Vector2(28.0, 20.0))
		ctrl.draw_rect(bib.grow(1.5), INK)
		ctrl.draw_rect(bib, col)
		ctrl.draw_string(f, bib.position + Vector2(0, 16), str(hidx + 1),
			HORIZONTAL_ALIGNMENT_CENTER, 24, 16, INK)
		var runner := _bib(hidx) + "  " + _horse_name(h)
		ctrl.draw_string(_font_bold if hidx in _picks else _font, Vector2(rect.position.x + 42.0, y + 6.0),
			_tr("%d위  %s", "%d.  %s") % [rank + 1, runner], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, _silk(hidx))

func _result_style(bg: String, border: String, alpha: float, border_width: int, radius: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg)
	st.bg_color.a = alpha
	st.border_color = Color(border)
	st.set_border_width_all(border_width)
	st.set_corner_radius_all(radius)
	return st

# ── 유틸 ──────────────────────────────────────────────────────
func _flash(msg: String, color: String) -> void:
	_msg.text = msg
	_msg.add_theme_color_override("font_color", Color(color))
	_msg.visible = true
	var t := get_tree().create_timer(1.4)
	t.timeout.connect(func():
		if is_instance_valid(_msg): _msg.visible = false)

func _set_background(path: String, image_alpha: float, scrim_alpha: float) -> void:
	if is_instance_valid(_bg_img) and ResourceLoader.exists(path):
		_bg_img.texture = load(path) as Texture2D
		_bg_img.modulate = Color(1, 1, 1, image_alpha)
	elif is_instance_valid(_bg_img):
		_bg_img.texture = null
	if is_instance_valid(_bg_scrim):
		var bg_color := Color("#0a0d12")
		bg_color.a = scrim_alpha if is_instance_valid(_bg_img) and _bg_img.texture else 1.0
		_bg_scrim.color = bg_color

func _screen_flash(color: Color, alpha: float = 0.16, duration: float = 0.3) -> void:
	if not is_instance_valid(_flash_layer):
		return
	_flash_layer.color = Color(color.r, color.g, color.b, 1.0)
	_flash_layer.modulate = Color(1, 1, 1, 0.0)
	_flash_layer.visible = true
	var tw := create_tween()
	tw.tween_property(_flash_layer, "modulate:a", alpha, duration * 0.22)
	tw.tween_property(_flash_layer, "modulate:a", 0.0, duration * 0.78)
	tw.tween_callback(func():
		if is_instance_valid(_flash_layer):
			_flash_layer.visible = false
	)

func _shake_node(node: Node, amount: float = 6.0, duration: float = 0.25) -> void:
	if not is_instance_valid(node) or not (node is Control):
		return
	var ctrl := node as Control
	var base := ctrl.position
	var tw := create_tween()
	for _i in range(6):
		var offset := Vector2(randf_range(-amount, amount), randf_range(-amount * 0.45, amount * 0.45))
		tw.tween_property(ctrl, "position", base + offset, duration / 6.0)
	tw.tween_property(ctrl, "position", base, 0.04)

func _pulse_node(node: Node, scale_to: float = 1.08, duration: float = 0.28) -> void:
	if not is_instance_valid(node) or not (node is Control):
		return
	if SaveManager.get_setting("reduce_motion", SaveManager.get_setting("reduced_motion", false)):
		return
	var ctrl := node as Control
	var base := ctrl.scale
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", base * scale_to, duration * 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", base, duration * 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _style(b: Button, bg: String, border: String) -> void:
	b.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg); st.border_color = Color(border)
	st.set_border_width_all(1); st.set_corner_radius_all(5)
	st.content_margin_left = 14; st.content_margin_right = 14
	st.content_margin_top = 8; st.content_margin_bottom = 8
	var hov := st.duplicate(); hov.bg_color = Color(bg).lightened(0.1)
	var dis := st.duplicate(); dis.bg_color = Color("#141419"); dis.border_color = Color("#222")
	var foc := st.duplicate()
	foc.border_color = Color("#f0b429")
	foc.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", foc)
	b.add_theme_color_override("font_color", Color("#dce4f0"))
	b.add_theme_color_override("font_disabled_color", Color("#4a4a58"))
	b.add_theme_font_size_override("font_size", 17)
	_f(b)

func _race_legend() -> String:
	var base := Sheet.line("stand_legend") if _seat_button.visible else _tr(
		"↑↓ 말 · ←→/%s/%s 종류 · %s/%s 금액 −/+ · %s 제보/패스 · %s 선택/베팅 · %s 취소 · %s 규칙",
		"↑↓ Horse · ←→/%s/%s Type · %s/%s Stake −/+ · %s Tip/Skip · %s Pick/Bet · %s Undo · %s Rules"
	)
	return ControllerHints.legend(base % [
		ControllerHints.shoulder_l(), ControllerHints.shoulder_r(),
		ControllerHints.trigger_l(), ControllerHints.trigger_r(),
		ControllerHints.west(), "[%s]" % ControllerHints.south(),
		ControllerHints.east(), ControllerHints.north(),
	])

func _result_legend() -> String:
	return ControllerHints.legend(_tr(
		"←→ 이동 · %s 선택 · %s 나가기 · %s 규칙",
		"←→ Move · %s Confirm · %s Leave · %s Rules"
	) % ["[%s]" % ControllerHints.south(), ControllerHints.east(), ControllerHints.north()])

func _add_pad_hint(parent: Container, caption: Callable) -> void:
	var hint := RichTextLabel.new()
	hint.bbcode_enabled = true
	hint.fit_content = true
	hint.scroll_active = false
	hint.add_theme_font_size_override("normal_font_size", 16)
	hint.add_theme_color_override("default_color", Color("#aeb6ca"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_f(hint, true)
	parent.add_child(hint)
	ControllerHints.bind_table_hint(hint, caption, _should_show_pad_cursor)

func _mark_pad_button(btn: Button) -> void:
	var base := btn.get_theme_stylebox("normal")
	if not base:
		return
	var st := base.duplicate()
	if st is StyleBoxFlat:
		var flat := st as StyleBoxFlat
		flat.bg_color = flat.bg_color.lightened(0.08)
		flat.border_color = Color("#f0b429")
		flat.set_border_width_all(3)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_stylebox_override("disabled", st)


# ── ORDER-840 G3: the tipster's record ───────────────────────────
## Full run only. Each race where Minjun bought the tip counts whether the
## tipped horse won; the tip panel says how often he was right before.
const TIP_RECORD_FLAG := "racetrack_tipster_record"

func _tip_finished_first() -> bool:
	var pick: Dictionary = _race["horses"][int(_tip["target"])]
	var winner: Dictionary = _finish[0]
	return int(pick["rid"]) == int(winner["rid"])

func _record_tip_outcome() -> void:
	if not FULL_STORY_FLOW.is_full_run() or not _tip_seen or _finish.is_empty():
		return
	var raw: Variant = GameState.flags.get(TIP_RECORD_FLAG, {})
	var record: Dictionary = raw if raw is Dictionary else {}
	record["asked"] = int(record.get("asked", 0)) + 1
	if _tip_finished_first():
		record["right"] = int(record.get("right", 0)) + 1
	var recent: Array = record.get("recent", [])
	recent.push_front(int(_tip_finished_first()))
	record.recent = recent.slice(0, 3)
	GameState.flags[TIP_RECORD_FLAG] = record

func _tip_record_line() -> String:
	var raw: Variant = GameState.flags.get(TIP_RECORD_FLAG, {})
	var record: Dictionary = raw if raw is Dictionary else {}
	var asked := int(record.get("asked", 0))
	if asked <= 0:
		return _tr("아직 결승선에서 확인한 제보가 없다.", "No tips checked at the finish yet.")
	if record.get("recent", []).size() == 3:
		var marks := PackedStringArray()
		for hit in record.recent:
			marks.append("○" if hit else "×")
		return Sheet.line("book_tip") % [asked, int(record.get("right", 0)), "  ".join(marks)]
	return _tr("결승까지 본 제보 %d회 · 지목마 1착 %d회",
		"Tips checked at the finish: %d · First-place picks: %d") % [asked, int(record.get("right", 0))]
