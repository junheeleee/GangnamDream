extends Control
var wallet := preload("res://systems/CasinoWallet.gd").new()
const FloorLights := preload("res://scenes/JeongseonCasino.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## RouletteTable — 유럽식 룰렛 테이블.
## Roulette 수학 모델 위에 베팅·스핀·히스토리 UI 구현.
## MainGame이 overlay로 붙이고 open()으로 호출. 닫으면 closed 시그널.

signal closed

const ROULETTE := preload("res://systems/Roulette.gd")

var _leave_button: Button

enum Phase { IDLE, SPINNING, RESULT }
enum PadMode { OUTSIDE, NUMBER, ACTION }

const STAKE_OPTIONS := [10_000, 50_000, 100_000, 500_000, 1_000_000]
const CHIP_TEX_BY_STAKE := {
	10_000: preload("res://assets/ui/chips/chip_10k.svg"),
	50_000: preload("res://assets/ui/chips/chip_50k.svg"),
	100_000: preload("res://assets/ui/chips/chip_100k.svg"),
	500_000: preload("res://assets/ui/chips/chip_500k.svg"),
	1_000_000: preload("res://assets/ui/chips/chip_1m.svg"),
}
const WHEEL_NUMBERS := [
	0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10,
	5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26
]
const WHEEL_CENTER_Y_RATIO := 0.54
const CENTER_NUMBER_BOX := Vector2(96.0, 72.0)
const NUMBER_BUTTON_SIZE := Vector2(70.0, 34.0)
const PAD_OUTSIDE_TYPES := [1, 2, 3, 4, 5, 6, 7, 8, 9]
const PAD_ACTIONS := ["BET", "SPIN"]

# 스핀 감속 단계 정의: [인터벌(초), 반복횟수]
# 단계1: 0.05s × 24회 = 1.2초 (빠른 사이클)
# 단계2: 0.12s × 7회 = 0.84초 (느린 사이클)
# 단계3: 0.25s × 3회 = 0.75초 (마지막 3개 숫자)
const SPIN_PHASES := [
	{"interval": 0.05, "count": 24},
	{"interval": 0.12, "count": 7},
	{"interval": 0.25, "count": 3},
]
# Keep the recorded roll clear even at its slowest playback pitch.
const SFX_TICK_INTERVAL := 0.64

# ── 상태 ──────────────────────────────────────────────────────
var _roulette: Roulette
var _rng := RandomNumberGenerator.new()

var _phase: int         = Phase.IDLE
var _bet_type: int      = -1
var _chosen_number: int = 0
var _stake: int         = 50_000
var _bet_amount: int    = 0
var _pad_mode: int = PadMode.OUTSIDE
var _pad_outside_idx: int = 0
var _pad_number: int = 0
var _pad_action_idx: int = 1
var _pad_navigation_active: bool = false

var _history: Array     = []   # 최근 15개 결과 (int)
var _last_result: int   = -1

var _rounds: int        = 0
var _net: float         = 0.0
var _wins: int          = 0
var _losses: int        = 0

# 스핀 애니메이션 (단계 기반)
var _quiet_wheel := false
var _landing_gap := 0.0
var _spin_phase_idx: int    = 0   # SPIN_PHASES 인덱스
var _spin_phase_count: int  = 0   # 현재 단계 남은 횟수
var _spin_total_count: int  = 0   # 전체 사이클 횟수(감속 판별용)
var _display_number: int    = 0
var _result_number: int     = -1
var _spin_timer: float      = 0.0 # 현재 단계 인터벌 카운터
var _sfx_tick_timer: float  = 0.0 # tick SFX 카운터
var _wheel_angle: float     = 0.0
var _ball_angle: float      = -PI * 0.5

# UI
var _font: Font
var _font_bold: Font

var _content_root: Control
var _msg_lbl: Label
var _hud_lbl: HBoxContainer

var _number_display_lbl: Label       # 중앙 대형 숫자
var _number_panel_style: StyleBoxFlat # 숫자 패널 배경 (색상 변경용)
var _wheel_layer: Control            # 휠 내부 자유 배치 레이어
var _wheel_display: Control          # 룰렛 휠/볼 드로잉
var _phase_badge_lbl: Label
var _number_picker_grid: GridContainer
var _history_box: HBoxContainer
var _bet_info_lbl: Label
var _balance_lbl: Label
var _pad_hint_lbl: RichTextLabel
var _bet_action_btn: Button
var _spin_btn: Button
var _bet_btn_refs: Array = []        # 10개 베팅 타입 버튼
var _stake_btns: Array = []          # Array of {btn, amount}

# ── 초기화 ────────────────────────────────────────────────────
func _ready() -> void:
	ControllerHints.input_mode_changed.connect(_refresh_roulette_legend.unbind(2))
	_rng.randomize()
	_roulette = ROULETTE.new()
	_load_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	_build_ui()
	visible = false
	set_process(false)

func _load_fonts() -> void:
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()

func _f(n: Object, bold: bool = false) -> void:
	var ft: Font = _font_bold if bold else _font
	if ft and n:
		n.add_theme_font_override("font", ft)
		if n is RichTextLabel:
			n.add_theme_font_override("normal_font", ft)
			n.add_theme_font_override("bold_font", _font_bold if _font_bold else ft)

func _tr(ko: String, en: String) -> String:
	return LocaleManager.ui(ko, en)

func _status_caption(english: String) -> String:
	# Keep the legacy display in both demo flavors and in every other locale.
	if LocaleManager.language not in ["ja", "zh-CN", "zh-TW"] or GameState.is_demo_build() \
			or ProjectSettings.get_setting("application/run/main_scene", "") == "res://playtests/order124/StoryChoiceM1M6Playtest.tscn":
		return english
	match english:
		"SPINNING": return _tr("룰렛 회전 중", "SPINNING")
		"LAST NUMBER": return _tr("룰렛 최근 당첨 번호", "LAST NUMBER")
		"RESULT": return _tr("룰렛 결과", "RESULT")
		"NO MORE BETS": return _tr("룰렛 베팅 마감", "NO MORE BETS")
		"PLACE YOUR BETS": return _tr("룰렛에 베팅하세요", "PLACE YOUR BETS")
		"WINNING POCKET": return _tr("룰렛 당첨 번호", "WINNING POCKET")
	return english

func _result_panel_title() -> String:
	if _phase == Phase.SPINNING:
		return _status_caption("SPINNING")
	return _status_caption("LAST NUMBER" if _last_result >= 0 else "RESULT")

func _result_panel_footer() -> String:
	match _phase:
		Phase.SPINNING: return _status_caption("NO MORE BETS")
		Phase.IDLE: return _status_caption("PLACE YOUR BETS")
		_: return _status_caption("WINNING POCKET")

# ── 진입/종료 ──────────────────────────────────────────────────
func open() -> void:
	if not preload("res://systems/BuildFlavor.gd").venue_available_in_build("jeongseon_casino"):
		return
	_phase        = Phase.IDLE
	_bet_type     = -1
	_chosen_number = 0
	_bet_amount   = 0
	_last_result  = -1
	_pad_mode = PadMode.OUTSIDE
	_pad_outside_idx = 0
	_pad_number = 0
	_pad_action_idx = 1
	_pad_navigation_active = false
	_rounds = 0; _net = 0.0; _wins = 0; _losses = 0
	set_process(false)
	visible = true
	if not wallet.practice:
		TutorialOverlay.maybe_show("roulette", self)
	_refresh()

func _on_exit() -> void:
	if wallet.pending:
		return
	if _phase == Phase.SPINNING:
		return
	if _rounds > 0:
		wallet.record_minigame_play("roulette")
	set_process(false)
	visible = false
	closed.emit()

func get_session_summary() -> Dictionary:
	return {
		"game_id": "roulette",
		"rounds": _rounds,
		"net": _net,
	}

# ── 스핀 애니메이션 (단계별 감속) ──────────────────────────────
func _process(delta: float) -> void:
	if _phase != Phase.SPINNING:
		return

	_spin_timer    += delta
	_sfx_tick_timer += delta
	var speed := float(SPIN_PHASES[0]["interval"]) / float(SPIN_PHASES[_spin_phase_idx]["interval"])
	if not _quiet_wheel:
		_wheel_angle = fmod(_wheel_angle + delta * 1.8 * speed, TAU)
		if _spin_phase_idx == SPIN_PHASES.size() - 1:
			# Ease the ball into its actual pocket instead of teleporting on landing.
			var remaining := float(_spin_phase_count) * float(SPIN_PHASES[_spin_phase_idx]["interval"]) - _spin_timer
			var final_phase: Dictionary = SPIN_PHASES.back()
			var fraction := clampf(remaining / (float(final_phase.count) * float(final_phase.interval)), 0.0, 1.0)
			_ball_angle = _angle_for_result(_result_number) + _landing_gap * fraction * fraction
		else:
			_ball_angle = fmod(_ball_angle - delta * 10.0 * speed, TAU)
	if is_instance_valid(_wheel_display):
		_wheel_display.queue_redraw()

	if _sfx_tick_timer >= SFX_TICK_INTERVAL and _spin_phase_idx < SPIN_PHASES.size() - 1:
		_sfx_tick_timer = 0.0
		AudioManager.play_varied("roulette_ball", -9.0 + 3.0 * speed, 0.84 + 0.20 * speed, 0.90 + 0.20 * speed)

	# 현재 단계 인터벌 도달 시 숫자 교체
	var cur_interval: float = SPIN_PHASES[_spin_phase_idx]["interval"]
	if _spin_timer >= cur_interval:
		_spin_timer = 0.0
		_spin_phase_count -= 1
		_display_number = _rng.randi_range(0, 36)
		_update_number_display(_display_number, true)

		# 현재 단계 소진 → 다음 단계로
		if _spin_phase_count <= 0:
			_spin_phase_idx += 1
			if _spin_phase_idx >= SPIN_PHASES.size():
				# 모든 단계 완료 → 스핀 종료
				set_process(false)
				_finish_spin()
				return
			_spin_phase_count = SPIN_PHASES[_spin_phase_idx]["count"]
			if _spin_phase_idx == SPIN_PHASES.size() - 1:
				_landing_gap = fposmod(_ball_angle - _angle_for_result(_result_number), TAU)
				if _landing_gap < PI * 0.5:
					_landing_gap += TAU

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
	var pad_navigation_event := (major_direction != 0 and _phase == Phase.IDLE) \
			or event.is_action_pressed("gd_tab_prev") \
			or event.is_action_pressed("gd_tab_next") \
			or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_up") \
			or event.is_action_pressed("ui_down") \
			or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("ui_cancel") \
			or ControllerHints.secondary_pressed(event) \
			or ControllerHints.details_pressed(event)
	if pad_navigation_event:
		_pad_navigation_active = true

	var handled := false
	if major_direction != 0:
		if _phase == Phase.IDLE:
			handled = _pad_cycle_stake(major_direction)
		else:
			handled = true
	elif event.is_action_pressed("gd_tab_prev"):
		handled = _pad_cycle_mode(-1)
	elif event.is_action_pressed("gd_tab_next"):
		handled = _pad_cycle_mode(1)
	elif event.is_action_pressed("ui_left"):
		handled = _pad_move(-1, 0)
	elif event.is_action_pressed("ui_right"):
		handled = _pad_move(1, 0)
	elif event.is_action_pressed("ui_up"):
		handled = _pad_move(0, -1)
	elif event.is_action_pressed("ui_down"):
		handled = _pad_move(0, 1)
	elif event.is_action_pressed("ui_accept"):
		handled = _pad_accept()
	elif event.is_action_pressed("ui_cancel"):
		handled = _pad_cancel()
	elif ControllerHints.secondary_pressed(event):
		handled = _pad_cycle_stake(1)
	elif ControllerHints.details_pressed(event):
		handled = _pad_show_rules()

	if handled:
		get_viewport().set_input_as_handled()

func _pad_cycle_mode(direction: int) -> bool:
	if _phase == Phase.SPINNING:
		return true
	if _phase == Phase.RESULT:
		return true
	_pad_mode = int(posmod(_pad_mode + direction, 3))
	AudioManager.play_ui_click(-14.0)
	_refresh()
	_flash(_tr("%s 모드", "%s mode") % _pad_mode_label(), "#d8dbe8")
	return true

func _pad_move(dx: int, dy: int) -> bool:
	if _phase != Phase.IDLE:
		return true
	match _pad_mode:
		PadMode.OUTSIDE:
			_pad_move_outside(dx, dy)
		PadMode.NUMBER:
			_pad_move_number(dx, dy)
		PadMode.ACTION:
			if dx != 0:
				_pad_action_idx = int(posmod(_pad_action_idx + dx, PAD_ACTIONS.size()))
			elif dy != 0:
				_pad_mode = PadMode.OUTSIDE if dy < 0 else PadMode.NUMBER
	AudioManager.play_ui_click(-14.0)
	_refresh()
	_flash(_tr("커서: %s", "Cursor: %s") % _pad_target_label(), "#d8dbe8")
	return true

func _pad_move_outside(dx: int, dy: int) -> void:
	# 0 is the shortcut into the number grid. The other nine cells
	# occupy columns 1..4 and 0..4 respectively.
	var cell := int(PAD_OUTSIDE_TYPES[_pad_outside_idx])
	if dx != 0:
		var first := 1 if cell < 5 else 5
		cell = first + posmod(cell - first + dx, 4 if cell < 5 else 5)
	elif dy < 0:
		if cell < 5 or cell == 5:
			_pad_mode = PadMode.NUMBER
			return
		cell -= 5
	elif dy > 0:
		if cell >= 5:
			_pad_mode = PadMode.ACTION
			return
		cell += 5
	_pad_outside_idx = PAD_OUTSIDE_TYPES.find(cell)


func _pad_move_number(dx: int, dy: int) -> void:
	# European layout: 0 | 3 6 ... 36 / 2 5 ... 35 / 1 4 ... 34.
	if dx != 0:
		if _pad_number == 0:
			_pad_number = 3 if dx > 0 else 36
		else:
			var adjacent := _pad_number + 3 * dx
			_pad_number = adjacent if adjacent >= 1 and adjacent <= 36 else 0
	elif dy > 0 and (_pad_number == 0 or _pad_number % 3 == 1):
		_pad_mode = PadMode.OUTSIDE
	elif dy > 0 or (dy < 0 and _pad_number % 3 != 0):
		_pad_number -= dy


func _pad_accept() -> bool:
	match _phase:
		Phase.SPINNING:
			return true
		Phase.RESULT:
			_phase = Phase.IDLE
			_bet_amount = 0
			_reset_number_panel()
			if is_instance_valid(_number_display_lbl):
				_number_display_lbl.add_theme_font_size_override("font_size", 46)
			_refresh()
			return true

	match _pad_mode:
		PadMode.OUTSIDE:
			_bet_type = int(PAD_OUTSIDE_TYPES[_pad_outside_idx])
			_bet_amount = 0
			_do_bet()
		PadMode.NUMBER:
			_bet_type = 0
			_chosen_number = _pad_number
			_bet_amount = 0
			_do_bet()
		PadMode.ACTION:
			if str(PAD_ACTIONS[_pad_action_idx]) == "BET":
				_do_bet()
			else:
				_do_spin()
	return true

func _pad_cancel() -> bool:
	if _phase == Phase.SPINNING:
		return true
	if _phase == Phase.RESULT:
		_phase = Phase.IDLE
		_bet_amount = 0
		_reset_number_panel()
		if is_instance_valid(_number_display_lbl):
			_number_display_lbl.add_theme_font_size_override("font_size", 46)
		_refresh()
		return true
	if _bet_amount > 0 or _bet_type >= 0:
		_clear_pending_bet()
	else:
		_on_exit()
	return true

func _pad_cycle_stake(direction: int) -> bool:
	if _phase != Phase.IDLE:
		return true
	var options := wallet.stakes(STAKE_OPTIONS)
	var idx := options.find(_stake)
	if idx < 0:
		idx = 1
	var next_idx := clampi(idx + direction, 0, options.size() - 1)
	if next_idx == idx:
		return true
	_select_stake(int(options[next_idx]))
	_flash(_tr("베팅 금액: %s", "Stake: %s") % wallet.label(float(_stake)), "#d8dbe8")
	return true

func _pad_show_rules() -> bool:
	if _phase == Phase.SPINNING:
		return true
	AudioManager.play_ui_open()
	TutorialOverlay.force_show("roulette", self)
	return true

func _clear_pending_bet() -> void:
	_bet_type = -1
	_bet_amount = 0
	AudioManager.play_ui_close()
	_refresh()
	_flash(_tr("베팅을 비웠습니다.", "Bet cleared."), "#d8dbe8")

func _pad_mode_label() -> String:
	match _pad_mode:
		PadMode.NUMBER:
			return _tr("숫자판", "Number Board")
		PadMode.ACTION:
			return _tr("액션", "Action")
	return _tr("외부 베팅", "Outside Bets")

func _pad_target_label() -> String:
	match _pad_mode:
		PadMode.NUMBER:
			return _tr("숫자 %d", "Number %d") % _pad_number
		PadMode.ACTION:
			return str(PAD_ACTIONS[_pad_action_idx])
	return _bet_type_label(int(PAD_OUTSIDE_TYPES[_pad_outside_idx]))

func _should_show_pad_cursor() -> bool:
	return _pad_navigation_active or ControllerHints.is_pad_active()

func _sync_pad_cursor_to_bet(t: int) -> void:
	if t == 0:
		_pad_mode = PadMode.NUMBER
		_pad_number = _chosen_number
		return
	var idx := PAD_OUTSIDE_TYPES.find(t)
	if idx >= 0:
		_pad_mode = PadMode.OUTSIDE
		_pad_outside_idx = idx

func _bet_type_label(t: int) -> String:
	match t:
		0:
			return _tr("단일 숫자", "Single Number")
		1:
			return _tr("빨강", "Red")
		2:
			return _tr("검정", "Black")
		3:
			return _tr("홀수", "Odd")
		4:
			return _tr("짝수", "Even")
		5:
			return _tr("낮음 1-18", "Low 1-18")
		6:
			return _tr("높음 19-36", "High 19-36")
		7:
			return _tr("1묶음 1-12", "1st Dozen 1-12")
		8:
			return _tr("2묶음 13-24", "2nd Dozen 13-24")
		9:
			return _tr("3묶음 25-36", "3rd Dozen 25-36")
	return _tr("선택 전", "Not selected")

# ── 베팅 ──────────────────────────────────────────────────────
func _select_bet_type(t: int) -> void:
	if _phase != Phase.IDLE:
		return
	_bet_amount = 0
	_bet_type = t
	_sync_pad_cursor_to_bet(t)
	AudioManager.play_ui_click(-8.0)
	_refresh()

func _select_number(n: int) -> void:
	if _phase != Phase.IDLE:
		return
	_bet_amount = 0
	_bet_type = 0
	_chosen_number = n
	_pad_mode = PadMode.NUMBER
	_pad_number = n
	AudioManager.play_ui_click(-8.0)
	_refresh()

func _select_stake(s: int) -> void:
	if _phase != Phase.IDLE or _stake == s:
		return
	_bet_amount = 0
	_stake = s
	AudioManager.play("casino_coin")
	_refresh()

func _do_bet() -> void:
	if _phase != Phase.IDLE:
		return
	if _bet_type < 0:
		_flash(_tr("베팅 유형을 선택해 주세요", "Choose a bet type"), "#e8c45d"); return
	if _bet_type == 0 and _chosen_number < 0:
		_flash(_tr("숫자를 선택해 주세요", "Choose a number"), "#e8c45d"); return
	if int(wallet.money) < _stake:
		_flash(wallet.Sheet.line("short") if wallet.practice else _tr("현금이 부족합니다", "Insufficient cash"), "#e85d5d"); return
	_bet_amount = _stake
	_pad_action_idx = 1
	AudioManager.play_varied("chip_place")
	_refresh()

func _do_spin() -> void:
	if _phase != Phase.IDLE:
		return
	if _bet_amount <= 0:
		_flash(_tr("먼저 BET 버튼을 눌러주세요", "Press BET first"), "#e8c45d"); return
	if _bet_type < 0:
		_flash(_tr("베팅 유형을 선택해 주세요", "Choose a bet type"), "#e8c45d"); return
	if int(wallet.money) < _bet_amount:
		_flash(wallet.Sheet.line("short") if wallet.practice else _tr("현금이 부족합니다", "Insufficient cash"), "#e85d5d"); return

	if not wallet.authorize(self, _bet_amount, _do_spin):
		return
	_phase = Phase.SPINNING
	if is_instance_valid(_leave_button):
		_leave_button.disabled = true
	wallet.add_money(-float(_bet_amount))
	AudioManager.play_haptic(&"commit_wager")
	_quiet_wheel = bool(SaveManager.get_setting("reduce_motion", false))
	_result_number    = _roulette.spin(_rng)

	# 감속 단계 초기화
	_spin_phase_idx   = 0
	_spin_phase_count = SPIN_PHASES[0]["count"]
	_spin_timer       = 0.0
	_sfx_tick_timer   = 0.0
	_display_number   = _rng.randi_range(0, 36)

	# 스핀 시작 SFX
	AudioManager.play("roulette_wheel", -3.0)

	# 베팅 버튼 반투명 (스핀 중 잠금 시각화)
	_set_bet_btns_alpha(0.4)

	set_process(true)
	_refresh()

func _finish_spin() -> void:
	if _phase != Phase.SPINNING:
		return
	_phase = Phase.RESULT
	if is_instance_valid(_leave_button):
		_leave_button.disabled = false
	AudioManager.stop_sound("roulette_ball")
	AudioManager.play("roulette_land")
	var result: int       = _result_number
	var won: bool         = _roulette.check_win(_bet_type, _chosen_number, result)
	var multiplier: float = _roulette.payout_multiplier(_bet_type)
	var wagered: int      = _bet_amount

	if won:
		var gain: float = float(wagered) + float(wagered) * multiplier
		wallet.add_money(gain)
		_net  += float(wagered) * multiplier
		_wins += 1
		AudioManager.play_delayed("chip_collect", 0.16)
		AudioManager.play_casino_result(float(wagered) * multiplier, float(wagered), multiplier >= 35.0)
	else:
		_net    -= float(wagered)
		_losses += 1
		AudioManager.play_casino_result(-float(wagered), float(wagered))

	_rounds     += 1
	FloorLights.floor_cue(self, 1.0 if won else 0.25)
	_last_result = result
	_history.append(result)
	if _history.size() > 15:
		_history.pop_front()

	wallet.record_minigame_play("roulette")
	wallet.settle("roulette", wagered, float(wagered) * multiplier if won else -float(wagered))

	set_process(false)

	# 베팅 버튼 alpha 복원
	_set_bet_btns_alpha(1.0)

	# 당첨 숫자 색상으로 패널 배경 변경 + 폰트 크기 72px 확대 후 복귀
	_ball_angle = _angle_for_result(result)
	_update_number_display(result, false)
	_apply_result_highlight(result)
	if is_instance_valid(_wheel_display):
		_wheel_display.queue_redraw()

	_refresh()

	# 숫자 펄스 + 복귀 애니메이션
	if is_instance_valid(_number_display_lbl):
		var tw := create_tween()
		tw.tween_property(_number_display_lbl, "scale", Vector2(1.3, 1.3), 0.12).set_trans(Tween.TRANS_BACK)
		tw.tween_property(_number_display_lbl, "scale", Vector2(1.0, 1.0), 0.2).set_trans(Tween.TRANS_BOUNCE)

	# 결과 플래시
	if won:
		_flash(_tr("당첨!  +%s", "Win!  +%s") % wallet.amount(float(wagered) * multiplier), "#3de87a")
	else:
		_flash(_tr("꽝  결과: %d", "Miss  Result: %d") % result, "#e85d5d")

	# 2.2초 후 IDLE 복귀 + 패널 배경 원래 색으로 리셋
	get_tree().create_timer(2.2).timeout.connect(func():
		if is_instance_valid(self) and _phase == Phase.RESULT:
			_phase = Phase.IDLE
			_bet_amount = 0
			_reset_number_panel()
			_number_display_lbl.add_theme_font_size_override("font_size", 46)
			_refresh())

# ── 당첨 강조 헬퍼 ─────────────────────────────────────────────
func _apply_result_highlight(n: int) -> void:
	if not is_instance_valid(_number_display_lbl):
		return
	var col_str: String = _roulette.number_color(n)
	var panel_col: Color
	var font_col: Color
	match col_str:
		"red":
			panel_col = Color("#7a1010")
			font_col  = Color("#ff6b6b")
		"black":
			panel_col = Color("#1a1a1a")
			font_col  = Color("#e0e0e0")
		_:
			panel_col = Color("#0a4a1a")
			font_col  = Color("#27ae60")

	# 패널 배경색 변경
	if _number_panel_style != null:
		_number_panel_style.bg_color = panel_col

	# 폰트 확대 (0.3초 후 복귀는 IDLE 복귀 시 46px로 리셋)
	_number_display_lbl.add_theme_font_size_override("font_size", 58)
	_number_display_lbl.add_theme_color_override("font_color", font_col)

	# 0.3초 후 60px로 복귀 (배경은 IDLE 복귀 때까지 유지)
	get_tree().create_timer(0.3).timeout.connect(func():
		if is_instance_valid(_number_display_lbl):
			_number_display_lbl.add_theme_font_size_override("font_size", 46))

func _reset_number_panel() -> void:
	if _number_panel_style != null:
		_number_panel_style.bg_color = Color("#050907")
	if is_instance_valid(_wheel_display):
		_wheel_display.queue_redraw()

# ── 베팅 버튼 alpha 일괄 설정 ──────────────────────────────────
func _set_bet_btns_alpha(alpha: float) -> void:
	for entry in _bet_btn_refs:
		var btn = entry["btn"]
		if is_instance_valid(btn):
			btn.modulate.a = alpha

# ── 룰렛 휠 드로잉 ─────────────────────────────────────────────
func _angle_for_result(n: int) -> float:
	var idx: int = WHEEL_NUMBERS.find(n)
	if idx < 0:
		idx = 0
	return _wheel_angle + ((float(idx) + 0.5) / float(WHEEL_NUMBERS.size())) * TAU

func _roulette_wheel_center(sz: Vector2) -> Vector2:
	return Vector2(sz.x * 0.5, sz.y * WHEEL_CENTER_Y_RATIO)

func _sync_number_display_layout() -> void:
	if not is_instance_valid(_number_display_lbl) or not is_instance_valid(_wheel_display):
		return
	var center: Vector2 = _roulette_wheel_center(_wheel_display.size)
	var box_size: Vector2 = CENTER_NUMBER_BOX
	_number_display_lbl.position = center - box_size * 0.5
	_number_display_lbl.size = box_size
	_number_display_lbl.pivot_offset = box_size * 0.5

func _draw_roulette_wheel() -> void:
	if not is_instance_valid(_wheel_display):
		return
	var sz: Vector2 = _wheel_display.size
	if sz.x < 80.0 or sz.y < 80.0:
		return
	var font: Font = _font if _font else ThemeDB.fallback_font
	_draw_roulette_top_table(sz, font)
	var center: Vector2 = _roulette_wheel_center(sz)
	var radius: float = minf(sz.x, sz.y) * 0.44
	var inner_radius: float = radius * 0.48
	var label_radius: float = radius * 0.78
	var count: int = WHEEL_NUMBERS.size()

	_wheel_display.draw_circle(center + Vector2(0, 7), radius + 18.0, Color(0, 0, 0, 0.35))
	_wheel_display.draw_circle(center, radius + 18.0, Color("#1d0f06"))
	_wheel_display.draw_arc(center, radius + 18.0, 0.0, TAU, 160, Color("#7a4b19"), 4.0)
	_wheel_display.draw_circle(center, radius + 10.0, Color("#2a1708"))
	_wheel_display.draw_circle(center, radius + 6.0, Color("#c58f36"))
	_wheel_display.draw_circle(center, radius + 1.0, Color("#080d09"))

	for i in range(count):
		var n: int = int(WHEEL_NUMBERS[i])
		var a0: float = _wheel_angle + float(i) / float(count) * TAU
		var a1: float = _wheel_angle + float(i + 1) / float(count) * TAU
		var mid: float = (a0 + a1) * 0.5
		var col_str: String = _roulette.number_color(n)
		var wedge_color: Color
		match col_str:
			"red":
				wedge_color = Color("#8f1515")
			"black":
				wedge_color = Color("#101010")
			_:
				wedge_color = Color("#087033")

		var points := PackedVector2Array()
		points.append(center)
		for step in range(7):
			var t: float = float(step) / 6.0
			var a: float = lerpf(a0, a1, t)
			points.append(center + Vector2(cos(a), sin(a)) * radius)
		_wheel_display.draw_colored_polygon(points, wedge_color)
		if _phase == Phase.RESULT and n == _last_result:
			_wheel_display.draw_colored_polygon(points, Color(1.0, 0.86, 0.18, 0.36))
			_wheel_display.draw_line(
				center + Vector2(cos(mid), sin(mid)) * inner_radius,
				center + Vector2(cos(mid), sin(mid)) * (radius + 10.0),
				Color("#fff0a8"), 3.0)
		_wheel_display.draw_line(
			center + Vector2(cos(a0), sin(a0)) * inner_radius,
			center + Vector2(cos(a0), sin(a0)) * radius,
			Color(1, 1, 1, 0.10), 1.0)

		if _bet_type == 0 and n == _chosen_number:
			_wheel_display.draw_arc(center, radius + 3, a0, a1, 6, Readout.Brand.GOLD, 7, true)
		var label_pos: Vector2 = center + Vector2(cos(mid), sin(mid)) * label_radius + Vector2(-9.0, 4.0)
		_wheel_display.draw_string(font, label_pos, str(n), HORIZONTAL_ALIGNMENT_CENTER, 18.0, 9, Color("#f5f1e8"))

	_wheel_display.draw_circle(center, inner_radius, Color("#050906"))
	_wheel_display.draw_arc(center, inner_radius, 0.0, TAU, 96, Color("#c58f36"), 2.0)
	_wheel_display.draw_circle(center, inner_radius * 0.62, Color("#132314"))
	_wheel_display.draw_arc(center, inner_radius * 0.62, 0.0, TAU, 96, Color("#d5a544"), 2.0)
	_wheel_display.draw_circle(center, inner_radius * 0.42, Color("#101b12"))
	_wheel_display.draw_arc(center, radius * 0.72, 0.0, TAU, 128, Color(1, 1, 1, 0.16), 1.0)
	_wheel_display.draw_arc(center, radius + 1.0, 0.0, TAU, 160, Color(1, 1, 1, 0.18), 1.0)
	_wheel_display.draw_circle(center, 17.0, Color(0, 0, 0, 0.42))

	for i in 32:
		var angle := TAU * i / 32.0
		var lamp := center + Vector2.from_angle(angle) * (radius + 13)
		var glow := 0.45 if _quiet_wheel or _phase != Phase.SPINNING else 0.5 + 0.5 * cos(2.0 * (angle - _ball_angle))
		_wheel_display.draw_circle(lamp, 5.0, Color(Readout.Brand.GOLD, 0.16 * glow), true, -1, true)
		_wheel_display.draw_circle(lamp, 2.2, Color(Readout.Brand.GOLD, 0.35 + 0.65 * glow), true, -1, true)
	var ball_pos: Vector2 = center + Vector2(cos(_ball_angle), sin(_ball_angle)) * (radius * 0.70)
	if _phase == Phase.SPINNING and not _quiet_wheel:
		for i in range(1, 7):
			var trail_a := _ball_angle + float(i) * 0.11
			var trail_pos := center + Vector2(cos(trail_a), sin(trail_a)) * (radius * 0.70)
			_wheel_display.draw_circle(trail_pos, 5.5 - float(i) * 0.45, Color(1, 1, 1, 0.20 - float(i) * 0.025))
	_wheel_display.draw_circle(ball_pos + Vector2(2.0, 2.0), 7.0, Color(0, 0, 0, 0.45))
	_wheel_display.draw_circle(ball_pos, 6.5, Color("#f4f2e8"))
	_wheel_display.draw_circle(ball_pos + Vector2(-2.0, -2.0), 2.0, Color(1, 1, 1, 0.9))
	if _phase == Phase.RESULT and _last_result >= 0:
		_wheel_display.draw_arc(ball_pos, 13.0, 0.0, TAU, 48, Color("#f0b429"), 2.2)
		_wheel_display.draw_arc(ball_pos, 18.0, -0.4, TAU * 0.72, 40, Color(1.0, 0.86, 0.24, 0.35), 2.0)

	var pointer := PackedVector2Array([
		center + Vector2(0.0, -radius - 25.0),
		center + Vector2(-12.0, -radius - 5.0),
		center + Vector2(12.0, -radius - 5.0),
	])
	_wheel_display.draw_colored_polygon(pointer, Color("#f0b429"))

func _draw_roulette_top_table(sz: Vector2, font: Font) -> void:
	_wheel_display.draw_rect(Rect2(Vector2.ZERO, sz), Color("#031109"), true)
	var felt := Rect2(Vector2(18.0, 14.0), sz - Vector2(36.0, 28.0))
	_wheel_display.draw_rect(felt, Color("#062312"), true)
	_wheel_display.draw_rect(felt, Color("#2ecc71"), false, 3.0)
	_wheel_display.draw_line(Vector2(sz.x * 0.31, felt.position.y + 18.0), Vector2(sz.x * 0.31, felt.end.y - 18.0), Color(1, 1, 1, 0.06), 1.0)
	_wheel_display.draw_line(Vector2(sz.x * 0.69, felt.position.y + 18.0), Vector2(sz.x * 0.69, felt.end.y - 18.0), Color(1, 1, 1, 0.06), 1.0)

	var left_panel := Rect2(Vector2(46.0, 38.0), Vector2(250.0, 146.0))
	var right_panel := Rect2(Vector2(sz.x - 296.0, 38.0), Vector2(250.0, 146.0))
	_draw_table_info_panel(left_panel, _tr("베팅", "Bet"), _selected_bet_label(), _stake_label(), Color("#f0b429"), font)
	var result_body := str(_display_number) if _phase == Phase.SPINNING else (str(_last_result) if _last_result >= 0 else "—")
	_draw_table_info_panel(right_panel, _result_panel_title(), result_body, _result_panel_footer(), _number_color_draw(_display_number if _phase == Phase.SPINNING else _last_result), font)
	if _phase == Phase.RESULT and _last_result >= 0:
		_draw_winning_pocket_marker(right_panel, _last_result, font)

func _draw_table_info_panel(rect: Rect2, title: String, body: String, sub: String, accent: Color, font: Font) -> void:
	_wheel_display.draw_rect(Rect2(rect.position + Vector2(0, 5), rect.size), Color(0, 0, 0, 0.26), true)
	_wheel_display.draw_rect(rect, Color(0.015, 0.025, 0.018, 0.82), true)
	_wheel_display.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.65), false, 1.5)
	_wheel_display.draw_string(font, rect.position + Vector2(16.0, 24.0), title,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32.0, 15, Readout.Brand.PAPER)
	_wheel_display.draw_string(font, rect.position + Vector2(16.0, 72.0), body,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32.0, 23 if body.length() > 10 else 28, accent)
	_wheel_display.draw_string(font, rect.position + Vector2(16.0, 118.0), sub,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32.0, 15, Readout.Brand.PAPER)

func _draw_winning_pocket_marker(rect: Rect2, n: int, font: Font) -> void:
	var accent: Color = _number_color_draw(n)
	var center := rect.position + Vector2(rect.size.x - 48.0, 82.0)
	_wheel_display.draw_circle(center + Vector2(0, 3), 24.0, Color(0, 0, 0, 0.34))
	_wheel_display.draw_circle(center, 24.0, Color("#050807"))
	_wheel_display.draw_circle(center, 19.0, accent.darkened(0.35))
	_wheel_display.draw_arc(center, 23.0, 0.0, TAU, 64, Color("#f7e3a1"), 2.2)
	_wheel_display.draw_string(font, center + Vector2(-18.0, 7.0), str(n),
		HORIZONTAL_ALIGNMENT_CENTER, 36.0, 18, Color("#fff7db"))

func _selected_bet_label() -> String:
	if _bet_type < 0:
		return _tr("선택 전", "Not selected")
	match _bet_type:
		0:
			return _tr("숫자 %d", "Number %d") % _chosen_number
		1:
			return _tr("빨강", "Red")
		2:
			return _tr("검정", "Black")
		3:
			return _tr("홀수", "Odd")
		4:
			return _tr("짝수", "Even")
		5:
			return _tr("낮음 1-18", "Low 1-18")
		6:
			return _tr("높음 19-36", "High 19-36")
		7:
			return _tr("1묶음 1-12", "1st Dozen 1-12")
		8:
			return _tr("2묶음 13-24", "2nd Dozen 13-24")
		9:
			return _tr("3묶음 25-36", "3rd Dozen 25-36")
	return _tr("선택 전", "Not selected")

func _stake_label() -> String:
	if _bet_amount > 0:
		return "ON TABLE  %s" % wallet.label(float(_bet_amount))
	return "READY  %s" % wallet.label(float(_stake))

func _number_color_draw(n: int) -> Color:
	if n < 0:
		return Color("#f0b429")
	match _roulette.number_color(n):
		"red":
			return Color("#ff5d5d")
		"black":
			return Color("#d8dbe8")
		_:
			return Color("#2ecc71")

# ── UI 빌드 ──────────────────────────────────────────────────
func _build_ui() -> void:
	# 배경
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#030805")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	const _BG_PATH := "res://assets/backgrounds/casino_interior.png"
	if ResourceLoader.exists(_BG_PATH):
		var bg_img := TextureRect.new()
		bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_img.texture = load(_BG_PATH) as Texture2D
		bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		FloorLights.light_floor(self, bg_img, Color(UIStyle.C_ACCENT_GREEN))
		bg_img.modulate = Color(1, 1, 1, 0.30)
		bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_img)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.0, 0.035, 0.015, 0.62)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	# HUD 상단 바
	var hud_panel := Panel.new()
	hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_panel.offset_bottom = 44
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color("#080d08")
	hs.border_color = Color("#1a2e1a")
	hs.border_width_bottom = 1
	hud_panel.add_theme_stylebox_override("panel", hs)
	add_child(hud_panel)

	_hud_lbl = Readout.strip(hud_panel, true)

	# 스크롤 컨테이너 (HUD 아래 전체)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 50
	scroll.offset_bottom = -10
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var center_wrap := CenterContainer.new()
	center_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center_wrap)

	var table_panel := PanelContainer.new()
	table_panel.custom_minimum_size = Vector2(1120, 0)
	table_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	table_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var table_sty := StyleBoxFlat.new()
	table_sty.bg_color = Color("#03160a")
	table_sty.border_color = Color("#c58f36")
	table_sty.set_border_width_all(3)
	table_sty.set_corner_radius_all(18)
	table_sty.shadow_color = Color(0, 0, 0, 0.55)
	table_sty.shadow_size = 16
	table_sty.shadow_offset = Vector2(0, 8)
	table_panel.add_theme_stylebox_override("panel", table_sty)
	center_wrap.add_child(table_panel)

	_content_root = VBoxContainer.new()
	_content_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_root.add_theme_constant_override("separation", 2)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.add_child(_content_root)
	table_panel.add_child(margin)

	# ── 중앙 룰렛 휠 / 숫자 디스플레이 ──
	var num_panel := PanelContainer.new()
	num_panel.custom_minimum_size = Vector2(0, 218)
	_number_panel_style = StyleBoxFlat.new()
	_number_panel_style.bg_color = Color("#050907")
	_number_panel_style.border_color = Color("#2d7d3f")
	_number_panel_style.set_border_width_all(3)
	_number_panel_style.set_corner_radius_all(16)
	_number_panel_style.shadow_color = Color(0, 0, 0, 0.35)
	_number_panel_style.shadow_size = 8
	_number_panel_style.shadow_offset = Vector2(0, 3)
	num_panel.add_theme_stylebox_override("panel", _number_panel_style)
	_content_root.add_child(num_panel)

	_wheel_layer = Control.new()
	_wheel_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wheel_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_panel.add_child(_wheel_layer)

	_wheel_display = Control.new()
	_wheel_display.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wheel_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel_display.draw.connect(_draw_roulette_wheel)
	_wheel_display.resized.connect(_sync_number_display_layout)
	_wheel_layer.add_child(_wheel_display)

	_number_display_lbl = Label.new()
	_number_display_lbl.text = "—"
	_number_display_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number_display_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number_display_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_number_display_lbl.custom_minimum_size = CENTER_NUMBER_BOX
	_number_display_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number_display_lbl.add_theme_font_size_override("font_size", 46)
	_number_display_lbl.add_theme_color_override("font_color", Color("#27ae60"))
	if _font_bold:
		_number_display_lbl.add_theme_font_override("font", _font_bold)
	_wheel_layer.add_child(_number_display_lbl)
	_sync_number_display_layout.call_deferred()

	_phase_badge_lbl = Label.new()
	_phase_badge_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_phase_badge_lbl.offset_left = 22
	_phase_badge_lbl.offset_right = -22
	_phase_badge_lbl.offset_top = 12
	_phase_badge_lbl.offset_bottom = 42
	_phase_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_phase_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_phase_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_badge_lbl.add_theme_font_size_override("font_size", 18)
	_phase_badge_lbl.add_theme_constant_override("outline_size", 5)
	_phase_badge_lbl.add_theme_color_override("font_outline_color", Color("#030805"))
	if _font_bold:
		_phase_badge_lbl.add_theme_font_override("font", _font_bold)
	_wheel_layer.add_child(_phase_badge_lbl)

	# ── 히스토리 스트립 ──
	var recent := HBoxContainer.new()
	recent.add_theme_constant_override("separation", 12)
	_content_root.add_child(recent)
	var hist_label := Label.new()
	hist_label.text = _tr("최근 결과", "Recent Results")
	hist_label.add_theme_font_size_override("font_size", 15)
	hist_label.add_theme_color_override("font_color", Readout.MUTED)
	_f(hist_label)
	recent.add_child(hist_label)

	_history_box = HBoxContainer.new()
	_history_box.add_theme_constant_override("separation", 4)
	recent.add_child(_history_box)

	_pad_hint_lbl = RichTextLabel.new()
	_pad_hint_lbl.bbcode_enabled = true
	_pad_hint_lbl.fit_content = true
	_pad_hint_lbl.scroll_active = false
	_pad_hint_lbl.visible = false
	_pad_hint_lbl.custom_minimum_size = Vector2(0, 18)
	_pad_hint_lbl.add_theme_font_size_override("normal_font_size", 16)
	_pad_hint_lbl.add_theme_color_override("default_color", Color("#aeb6ca"))
	_f(_pad_hint_lbl, true)
	ControllerHints.table_strip(_pad_hint_lbl)
	_content_root.add_child(_pad_hint_lbl)

	# ── 숫자 베팅 매트 ──
	var number_mat := PanelContainer.new()
	var mat_st := StyleBoxFlat.new()
	mat_st.bg_color = Color("#06200d")
	mat_st.border_color = Color("#2d7d3f")
	mat_st.set_border_width_all(2)
	mat_st.set_corner_radius_all(10)
	mat_st.content_margin_left = 12
	mat_st.content_margin_right = 12
	mat_st.content_margin_top = 6
	mat_st.content_margin_bottom = 8
	number_mat.add_theme_stylebox_override("panel", mat_st)
	_content_root.add_child(number_mat)

	var number_mat_v := VBoxContainer.new()
	number_mat_v.add_theme_constant_override("separation", 4)
	number_mat.add_child(number_mat_v)

	var number_mat_lbl := Label.new()
	number_mat_lbl.text = _tr("숫자 베팅 매트  |  단일 숫자는 바로 선택", "Number Betting Mat  |  Single numbers select immediately")
	number_mat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_mat_lbl.add_theme_font_size_override("font_size", 15)
	number_mat_lbl.add_theme_color_override("font_color", Color("#8aba8a"))
	_f(number_mat_lbl)
	number_mat_v.add_child(number_mat_lbl)

	var number_grid_wrap := CenterContainer.new()
	number_grid_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	number_mat_v.add_child(number_grid_wrap)

	_number_picker_grid = GridContainer.new()
	_number_picker_grid.columns = 13
	_number_picker_grid.add_theme_constant_override("h_separation", 3)
	_number_picker_grid.add_theme_constant_override("v_separation", 3)
	number_grid_wrap.add_child(_number_picker_grid)

	_number_picker_grid.add_child(_make_number_btn(0))
	for n in range(3, 37, 3):
		_number_picker_grid.add_child(_make_number_btn(n))
	for row_start in [2, 1]:
		var spacer := Control.new()
		spacer.custom_minimum_size = NUMBER_BUTTON_SIZE
		_number_picker_grid.add_child(spacer)
		for n in range(row_start, 37, 3):
			_number_picker_grid.add_child(_make_number_btn(n))

	# ── 베팅 타입 버튼 (2행) ──
	var bet_lbl := Label.new()
	bet_lbl.text = _tr("베팅 유형 선택", "Choose Bet Type")
	bet_lbl.add_theme_font_size_override("font_size", 15)
	bet_lbl.add_theme_color_override("font_color", Readout.MUTED)
	_f(bet_lbl)
	_content_root.add_child(bet_lbl)

	_bet_btn_refs.clear()

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 5)
	_content_root.add_child(row1)
	_build_bet_btn(row1, _tr("단일숫자\n(35:1)", "Single\n(35:1)"),  0)
	_build_bet_btn(row1, _tr("빨강\n(1:1)", "Red\n(1:1)"),       1)
	_build_bet_btn(row1, _tr("검정\n(1:1)", "Black\n(1:1)"),       2)
	_build_bet_btn(row1, _tr("홀수\n(1:1)", "Odd\n(1:1)"),       3)
	_build_bet_btn(row1, _tr("짝수\n(1:1)", "Even\n(1:1)"),       4)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 5)
	_content_root.add_child(row2)
	_build_bet_btn(row2, _tr("낮음 1-18\n(1:1)", "Low 1-18\n(1:1)"),   5)
	_build_bet_btn(row2, _tr("높음 19-36\n(1:1)", "High 19-36\n(1:1)"),  6)
	_build_bet_btn(row2, _tr("1묶음 1-12\n(2:1)", "1st Dozen 1-12\n(2:1)"),  7)
	_build_bet_btn(row2, _tr("2묶음 13-24\n(2:1)", "2nd Dozen 13-24\n(2:1)"), 8)
	_build_bet_btn(row2, _tr("3묶음 25-36\n(2:1)", "3rd Dozen 25-36\n(2:1)"), 9)

	# ── 스테이크 버튼 ──
	var stake_lbl := Label.new()
	stake_lbl.text = _tr("베팅 금액", "Stake")
	stake_lbl.add_theme_font_size_override("font_size", 15)
	stake_lbl.add_theme_color_override("font_color", Readout.MUTED)
	_f(stake_lbl)
	_content_root.add_child(stake_lbl)

	var stake_row := HBoxContainer.new()
	stake_row.add_theme_constant_override("separation", 5)
	_content_root.add_child(stake_row)
	_stake_btns.clear()
	for s in STAKE_OPTIONS:
		var captured_s: int = s
		var sb := _make_btn(wallet.compact(s),
			func(): _select_stake(captured_s),
			"#1a2e1a" if s == _stake else "#0e140e",
			"#3de87a" if s == _stake else "#2a3a2a")
		_apply_chip_icon(sb, captured_s, 22)
		sb.custom_minimum_size = Vector2(94, 42)
		_f(sb)
		_stake_btns.append({"btn": sb, "amount": captured_s})
		stake_row.add_child(sb)

	# ── 액션 버튼 ──
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	_content_root.add_child(action_row)

	_bet_action_btn = _make_btn("BET", _do_bet, "#1a2e0a", "#f39c12")
	_bet_action_btn.custom_minimum_size = Vector2(0, 48)
	_bet_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_bold: _bet_action_btn.add_theme_font_override("font", _font_bold)
	_bet_action_btn.add_theme_font_size_override("font_size", 16)
	action_row.add_child(_bet_action_btn)

	_spin_btn = _make_btn("SPIN", _do_spin, "#0a2a0a", "#27ae60")
	_spin_btn.custom_minimum_size = Vector2(0, 48)
	_spin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_bold: _spin_btn.add_theme_font_override("font", _font_bold)
	_spin_btn.add_theme_font_size_override("font_size", 16)
	action_row.add_child(_spin_btn)

	var help_btn := _make_btn(_tr("규칙", "Rules"), func(): TutorialOverlay.force_show("roulette", self), "#0a0a1a", "#5a4510")
	help_btn.custom_minimum_size = Vector2(70, 48)
	_f(help_btn)
	action_row.add_child(help_btn)

	var exit_btn := _make_btn(_tr("나가기", "Exit"), _on_exit, "#1a0e0e", "#5a2a2a")
	_leave_button = exit_btn
	exit_btn.custom_minimum_size = Vector2(96, 48)
	_f(exit_btn)
	action_row.add_child(exit_btn)

	# ── 현재 베팅 정보 ──
	_bet_info_lbl = Label.new()
	_bet_info_lbl.text = ""
	_bet_info_lbl.add_theme_font_size_override("font_size", 17)
	_bet_info_lbl.add_theme_color_override("font_color", Color("#8aba8a"))
	_bet_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(_bet_info_lbl)
	var summary := HBoxContainer.new()
	_content_root.add_child(summary)
	_bet_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(_bet_info_lbl)

	# ── 잔액 표시 ──
	_balance_lbl = Label.new()
	_balance_lbl.text = ""
	_balance_lbl.add_theme_font_size_override("font_size", 18)
	_balance_lbl.add_theme_color_override("font_color", Color("#f0b429"))
	_balance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_bold: _balance_lbl.add_theme_font_override("font", _font_bold)
	summary.add_child(_balance_lbl)

	# ── 플래시 메시지 ──
	_msg_lbl = Label.new()
	_msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_msg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_bold: _msg_lbl.add_theme_font_override("font", _font_bold)
	_msg_lbl.add_theme_font_size_override("font_size", 18)
	_msg_lbl.visible = false
	recent.add_child(_msg_lbl)

func _build_bet_btn(parent: HBoxContainer, label_text: String, t: int) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 46)
	_style_bet_btn(btn, t == _bet_type)
	_f(btn)
	btn.add_theme_font_size_override("font_size", 16)
	btn.pressed.connect(func(): _select_bet_type(t))
	_bet_btn_refs.append({"btn": btn, "type": t, "label": label_text})
	parent.add_child(btn)

func _style_bet_btn(btn: Button, selected: bool) -> void:
	var t := -1
	for entry in _bet_btn_refs:
		if entry.get("btn") == btn:
			t = int(entry.get("type", -1))
			break
	var pad_cursor := _phase == Phase.IDLE and _should_show_pad_cursor() and _pad_mode == PadMode.OUTSIDE \
			and t >= 0 and int(PAD_OUTSIDE_TYPES[_pad_outside_idx]) == t
	var bg_col: String  = "#1a3a1a" if selected else "#0e160e"
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg_col).lightened(0.08) if pad_cursor else Color(bg_col)
	st.border_color = Color.WHITE if pad_cursor else Color("#2a3a2a")
	st.set_border_width_all(3 if pad_cursor else 1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 6; st.content_margin_right = 6
	st.content_margin_top = 3; st.content_margin_bottom = 3
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color(bg_col).lightened(0.12)
	var focus := st.duplicate() as StyleBoxFlat
	focus.bg_color = Color(bg_col).lightened(0.08)
	focus.border_color = Color("#f7e3a1")
	focus.set_border_width_all(3)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_color_override("font_color", Color("#f39c12") if selected else Readout.Brand.PAPER)
	btn.focus_mode = Control.FOCUS_NONE

func _make_number_btn(n: int) -> Button:
	# _refresh_number_picker owns all normal, hover and result states.
	var btn := Button.new()
	btn.text = str(n)
	btn.custom_minimum_size = NUMBER_BUTTON_SIZE
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_meta("roulette_number", n)
	btn.add_theme_font_size_override("font_size", 19)
	_f(btn, true)
	btn.pressed.connect(func(): _select_number(n))
	return btn

# ── 리프레시 ──────────────────────────────────────────────────
func _refresh() -> void:
	_refresh_hud()
	_refresh_history()
	_refresh_pad_hint()
	_refresh_bet_btns()
	_refresh_stake_btns()
	_refresh_number_picker()
	_refresh_bet_info()
	_refresh_balance()
	_refresh_bet_action_btn()
	_refresh_spin_btn()
	_refresh_phase_badge()
	if is_instance_valid(_wheel_display):
		_wheel_display.queue_redraw()

func _refresh_hud() -> void:
	var stats := [["", _tr("유럽식 룰렛", "European Roulette"), Readout.COOL],
		[Readout.word("round"), str(_rounds), Readout.Brand.PAPER],
		["W", str(_wins), Readout.GAIN], ["L", str(_losses), Readout.LOSS]]
	if _phase == Phase.SPINNING: stats.append(["", _tr("스핀 중", "Spinning"), Readout.Brand.GOLD])
	Readout.table(_hud_lbl, _net, stats, wallet)

func _refresh_history() -> void:
	for c in _history_box.get_children():
		c.queue_free()
	for n in _history:
		var circle := Label.new()
		circle.text = str(n)
		circle.custom_minimum_size = Vector2(28, 28)
		circle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		circle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		circle.add_theme_font_size_override("font_size", 15)
		var col_str: String = _roulette.number_color(n)
		var bg_col: Color
		match col_str:
			"red":   bg_col = Color("#c0392b")
			"black": bg_col = Color("#1a1a1a")
			_:       bg_col = Color("#27ae60")
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(28, 28)
		var st := StyleBoxFlat.new()
		st.bg_color = bg_col
		st.set_corner_radius_all(14)
		st.set_border_width_all(1)
		st.border_color = bg_col.lightened(0.3)
		panel.add_theme_stylebox_override("panel", st)
		circle.add_theme_color_override("font_color", Color.WHITE)
		if _font: circle.add_theme_font_override("font", _font)
		panel.add_child(circle)
		_history_box.add_child(panel)

func _refresh_bet_btns() -> void:
	for entry in _bet_btn_refs:
		var btn: Button = entry["btn"]
		var t: int      = entry["type"]
		if is_instance_valid(btn):
			var placed := _bet_amount > 0 and t == _bet_type and t != 0
			btn.text = ("✓ " if placed else "") + str(entry.label)
			_style_bet_btn(btn, t == _bet_type)

func _refresh_stake_btns() -> void:
	for entry in _stake_btns:
		var btn: Button = entry["btn"]
		var amount: int = entry["amount"]
		if not is_instance_valid(btn):
			continue
		btn.visible = not wallet.practice or amount <= wallet.Book.OPENING_LIMIT
		btn.text = wallet.compact(amount)
		var selected := (amount == _stake)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#1a2e1a") if selected else Color("#0e140e")
		st.border_color = Color("#3de87a") if selected else Color("#2a3a2a")
		st.set_border_width_all(2 if selected else 1)
		st.set_corner_radius_all(6)
		st.content_margin_left = 8
		st.content_margin_right = 8
		st.content_margin_top = 6
		st.content_margin_bottom = 6
		var hov := st.duplicate() as StyleBoxFlat
		hov.bg_color = st.bg_color.lightened(0.12)
		var focus := st.duplicate() as StyleBoxFlat
		focus.bg_color = st.bg_color.lightened(0.08)
		focus.border_color = Color("#f7e3a1")
		focus.set_border_width_all(3)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", hov)
		btn.add_theme_stylebox_override("focus", focus)
		btn.add_theme_color_override("font_color", Readout.Brand.GOLD if selected else Readout.Brand.PAPER)

func _refresh_roulette_legend() -> void:
	_refresh_pad_hint()
	if visible and is_instance_valid(_bet_info_lbl):
		_refresh_bet_info()

func _refresh_pad_hint() -> void:
	if not is_instance_valid(_pad_hint_lbl):
		return
	var show_hint := _should_show_pad_cursor()
	_pad_hint_lbl.visible = show_hint
	if not show_hint:
		return
	if _phase != Phase.IDLE:
		_pad_hint_lbl.text = ControllerHints.legend(("[%s] " % ControllerHints.south() + _tr("다음 라운드", "Next Round")) if _phase == Phase.RESULT else _status_caption("NO MORE BETS"))
		return
	_pad_hint_lbl.text = ControllerHints.legend(_tr(
		"[b]%s[/b] · %s  [%s/%s] 모드  [%s] 칩/스핀  [%s/%s] 금액 −/+  [%s] 금액 +  [%s] 규칙  [%s] 취소",
		"[b]%s[/b] · %s  [%s/%s] Mode  [%s] Bet/Spin  [%s/%s] Stake −/+  [%s] Stake +  [%s] Rules  [%s] Cancel"
	) % [
		_pad_mode_label(),
		_pad_target_label(),
		ControllerHints.shoulder_l(),
		ControllerHints.shoulder_r(),
		ControllerHints.south(),
		ControllerHints.trigger_l(),
		ControllerHints.trigger_r(),
		ControllerHints.west(),
		ControllerHints.north(),
		ControllerHints.east(),
	])

func _refresh_number_picker() -> void:
	_number_picker_grid.visible = true
	for child in _number_picker_grid.get_children():
		if child is Button:
			var btn := child as Button
			if not btn.has_meta("roulette_number"):
				continue
			var n: int = int(btn.get_meta("roulette_number"))
			var col_str: String = _roulette.number_color(n)
			var bg: String
			match col_str:
				"red":   bg = "#5a0a0a"
				"black": bg = "#0a0a0a"
				_:       bg = "#0a3a1a"
			var sel: bool = (_bet_type == 0 and _chosen_number == n)
			var is_result: bool = (_phase == Phase.RESULT and n == _last_result and _last_result >= 0)
			var pad_cursor := _phase == Phase.IDLE and _should_show_pad_cursor() and _pad_mode == PadMode.NUMBER and _pad_number == n
			var st := StyleBoxFlat.new()
			btn.text = ("✓ " if sel else "") + str(n)
			var ink := Readout.Brand.INK if is_result or sel else Color.WHITE
			for key in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
				UIStyle.override_color(btn, key, ink)
			st.bg_color = Readout.GAIN if is_result else (Readout.Brand.GOLD if sel else Color(bg))
			st.border_color = Color.WHITE if pad_cursor or is_result else st.bg_color.lightened(0.12)
			st.set_border_width_all(3 if pad_cursor or is_result else 1)
			st.set_corner_radius_all(6)
			st.content_margin_left = 4; st.content_margin_right = 4
			st.content_margin_top = 1; st.content_margin_bottom = 1
			var hov := st.duplicate() as StyleBoxFlat
			hov.bg_color = st.bg_color.lightened(0.14)
			var focus := st.duplicate() as StyleBoxFlat
			focus.border_color = Color("#f7e3a1")
			focus.set_border_width_all(3)
			btn.add_theme_stylebox_override("normal", st)
			btn.add_theme_stylebox_override("hover", hov)
			btn.add_theme_stylebox_override("pressed", hov)
			btn.add_theme_stylebox_override("focus", focus)

func _refresh_bet_info() -> void:
	if _bet_amount > 0:
		var payout: float = _roulette.payout_multiplier(_bet_type)
		var potential: float = float(_bet_amount) * (1.0 + payout)
		_bet_info_lbl.text = _tr("베팅: %s   |   배당: %.0f:1   |   당첨 시 수령: %s", "Bet: %s   |   Payout: %.0f:1   |   Win returns: %s") % [
			wallet.label(float(_bet_amount)),
			payout,
			wallet.amount(potential)
		]
	elif _bet_type >= 0:
		var payout: float = _roulette.payout_multiplier(_bet_type)
		var prompt := _tr("→   BET 버튼 클릭", "→   Press BET")
		if _should_show_pad_cursor():
			prompt = ControllerHints.legend(_tr("→   [%s] 칩 놓기", "→   [%s] place chip") % ControllerHints.south())
		_bet_info_lbl.text = _tr("배당률: %.0f:1   |   베팅 금액: %s   %s", "Payout: %.0f:1   |   Stake: %s   %s") % [
			payout,
			wallet.label(float(_stake)),
			prompt,
		]
	else:
		_bet_info_lbl.text = _tr("베팅 유형을 선택하세요", "Choose a bet type")

func _refresh_balance() -> void:
	_balance_lbl.text = (wallet.Sheet.line("chips") if wallet.practice else _tr("잔액: %s", "Balance: %s")) % wallet.amount(wallet.money)
	UIStyle.override_color(_balance_lbl, "font_color", Readout.cash_color(wallet.money))

func _refresh_spin_btn() -> void:
	if not is_instance_valid(_spin_btn):
		return
	var can_spin: bool = (_phase == Phase.IDLE and _bet_amount > 0)
	_spin_btn.disabled = not can_spin
	var st := StyleBoxFlat.new()
	if can_spin:
		st.bg_color = Color("#0a3a0a")
		st.border_color = Color("#27ae60")
	else:
		st.bg_color = Color("#0e140e")
		st.border_color = Color("#1a2a1a")
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 12; st.content_margin_right = 12
	st.content_margin_top = 8; st.content_margin_bottom = 8
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color("#0a3a0a").lightened(0.15)
	var focus := st.duplicate() as StyleBoxFlat
	focus.border_color = Color("#f7e3a1")
	focus.set_border_width_all(3)
	_spin_btn.add_theme_stylebox_override("normal", st)
	_spin_btn.add_theme_stylebox_override("hover", hov)
	_spin_btn.add_theme_stylebox_override("pressed", hov)
	_spin_btn.add_theme_stylebox_override("focus", focus)
	var dis := StyleBoxFlat.new()
	dis.bg_color = Color("#0e140e"); dis.border_color = Color("#1a2a1a")
	dis.set_border_width_all(1); dis.set_corner_radius_all(6)
	dis.content_margin_left = 12; dis.content_margin_right = 12
	dis.content_margin_top = 8; dis.content_margin_bottom = 8
	_spin_btn.add_theme_stylebox_override("disabled", dis)
	if _phase == Phase.IDLE and _should_show_pad_cursor() and _pad_mode == PadMode.ACTION and str(PAD_ACTIONS[_pad_action_idx]) == "SPIN":
		_mark_pad_button(_spin_btn)

func _refresh_bet_action_btn() -> void:
	if not is_instance_valid(_bet_action_btn):
		return
	_bet_action_btn.disabled = _phase != Phase.IDLE
	_style_plain_button(_bet_action_btn, "#1a2e0a", "#f39c12")
	_bet_action_btn.add_theme_font_size_override("font_size", 16)
	if _phase == Phase.IDLE and _should_show_pad_cursor() and _pad_mode == PadMode.ACTION and str(PAD_ACTIONS[_pad_action_idx]) == "BET":
		_mark_pad_button(_bet_action_btn)

func _refresh_phase_badge() -> void:
	if not is_instance_valid(_phase_badge_lbl):
		return
	match _phase:
		Phase.SPINNING:
			_phase_badge_lbl.text = "%s  /  %s" % [_status_caption("SPINNING"), _status_caption("NO MORE BETS")]
			_phase_badge_lbl.add_theme_color_override("font_color", Color("#f0b429"))
			_phase_badge_lbl.visible = true
		Phase.RESULT:
			_phase_badge_lbl.text = "%s  %d" % [_status_caption("WINNING POCKET"), _last_result] if _last_result >= 0 else _status_caption("RESULT")
			_phase_badge_lbl.add_theme_color_override("font_color", Color("#f7e3a1"))
			_phase_badge_lbl.visible = true
		_:
			_phase_badge_lbl.text = _status_caption("PLACE YOUR BETS")
			_phase_badge_lbl.add_theme_color_override("font_color", Color(0.74, 0.86, 0.70, 0.72))
			_phase_badge_lbl.visible = true

# 스핀 중 숫자 디스플레이 업데이트
func _update_number_display(n: int, cycling: bool) -> void:
	if not is_instance_valid(_number_display_lbl):
		return
	_number_display_lbl.text = str(n)
	var col_str: String = _roulette.number_color(n)
	var col: Color
	match col_str:
		"red":   col = Color("#c0392b")
		"black": col = Color("#e0e0e0")
		_:       col = Color("#27ae60")
	_number_display_lbl.add_theme_color_override("font_color", col)
	if cycling:
		# 순간적으로 밝게 표시
		_number_display_lbl.modulate = Color(1.2, 1.2, 1.2, 1.0)
	else:
		_number_display_lbl.modulate = Color.WHITE

# ── UI 헬퍼 ──────────────────────────────────────────────────
func _apply_chip_icon(btn: Button, stake: int, max_width: int) -> void:
	if not CHIP_TEX_BY_STAKE.has(stake):
		return
	btn.icon = CHIP_TEX_BY_STAKE[stake]
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.expand_icon = false
	btn.add_theme_constant_override("h_separation", 6)
	btn.add_theme_constant_override("icon_max_width", max_width)

func _make_btn(label_text: String, cb: Callable, bg: String, border: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	_style_plain_button(btn, bg, border)
	if _font: btn.add_theme_font_override("font", _font)
	btn.pressed.connect(cb)
	return btn

func _style_plain_button(btn: Button, bg: String, border: String) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg)
	st.border_color = Color(border)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 12; st.content_margin_right = 12
	st.content_margin_top = 8; st.content_margin_bottom = 8
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color(bg).lightened(0.12)
	var dis := StyleBoxFlat.new()
	dis.bg_color = Color("#0e0e14"); dis.border_color = Color("#1a1a22")
	dis.set_border_width_all(1); dis.set_corner_radius_all(6)
	dis.content_margin_left = 12; dis.content_margin_right = 12
	dis.content_margin_top = 8; dis.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("disabled", dis)
	var focus := st.duplicate() as StyleBoxFlat
	focus.bg_color = Color(bg).lightened(0.08)
	focus.border_color = Color("#f7e3a1")
	focus.set_border_width_all(3)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_color_override("font_color", Color("#dce4f0"))
	btn.add_theme_color_override("font_disabled_color", Color("#3a3a48"))
	btn.add_theme_font_size_override("font_size", 16)

func _mark_pad_button(btn: Button) -> void:
	var base := btn.get_theme_stylebox("normal")
	if not base:
		return
	var st := base.duplicate()
	if st is StyleBoxFlat:
		var flat := st as StyleBoxFlat
		flat.bg_color = flat.bg_color.lightened(0.08)
		flat.border_color = Color("#f7e3a1")
		flat.set_border_width_all(3)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_stylebox_override("disabled", st)

func _flash(msg: String, color: String) -> void:
	_msg_lbl.text = msg
	_msg_lbl.add_theme_color_override("font_color", Color(color))
	_msg_lbl.visible = true
	get_tree().create_timer(1.8).timeout.connect(func():
		if is_instance_valid(_msg_lbl) and _msg_lbl.text == msg:
			_msg_lbl.visible = false)
