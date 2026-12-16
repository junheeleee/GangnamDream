extends Control
var wallet := preload("res://systems/CasinoWallet.gd").new()
const FloorLights := preload("res://scenes/JeongseonCasino.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## BigWheelGame — 빅식스 휠 카지노 게임.
## BigWheel 수학 모델(54칸, 7 세그먼트) 위에 회전 애니메이션·베팅 UI 구현.
## MainGame이 overlay로 붙이고 open()으로 호출. 닫으면 closed 시그널.

signal closed

const BIG_WHEEL := preload("res://systems/BigWheel.gd")

var _leave_button: Button

enum Phase { IDLE, SPINNING, RESULT }

const STAKE_OPTIONS: Array  = [10_000, 50_000, 100_000, 500_000, 1_000_000]
const CHIP_TEX_BY_STAKE := {
	10_000: preload("res://assets/ui/chips/chip_10k.svg"),
	50_000: preload("res://assets/ui/chips/chip_50k.svg"),
	100_000: preload("res://assets/ui/chips/chip_100k.svg"),
	500_000: preload("res://assets/ui/chips/chip_500k.svg"),
	1_000_000: preload("res://assets/ui/chips/chip_1m.svg"),
}
const TOTAL_SLOTS: int      = 54
const SPIN_DURATION: float  = 3.0          # 총 스핀 시간(초)
const SPIN_SPEED_INIT: float = TAU * 4.0   # 초기 각속도 (라디안/초)
const HISTORY_MAX: int      = 8
const WHEEL_RADIUS: float   = 165.0

# 세그먼트 슬롯/레이블/배당/색상 (BigWheel 미러)
const SEG_SLOTS: Array = BIG_WHEEL.SEGMENT_SLOTS
const SEG_LABELS: Array = BIG_WHEEL.SEGMENT_LABELS
const SEG_PAYOUTS: Array = BIG_WHEEL.SEGMENT_PAYOUT
const SEG_COLORS: Array = BIG_WHEEL.SEGMENT_COLORS
const BIG_WHEEL_SLOT_LAYOUT: Array = [
	0, 1, 0, 2, 0, 1, 0, 3, 0, 1, 0, 2, 0, 1, 5, 0, 1, 0,
	2, 0, 3, 1, 0, 4, 0, 1, 2, 0, 1, 0, 6, 1, 0, 2, 0, 3,
	1, 0, 1, 0, 2, 0, 4, 1, 0, 3, 1, 0, 2, 0, 1, 0, 1, 0
]

# ── 상태 ──────────────────────────────────────────────────────
var _rng := RandomNumberGenerator.new()

var _phase: int         = Phase.IDLE
var _bet_segment: int   = -1
var _stake: int         = 50_000
var _pad_seg_idx: int = 0
var _quiet_wheel := false
var _pad_focus_spin: bool = false
var _pad_navigation_active: bool = false
var _result_seg: int    = -1
var _result_slot: int   = -1
var _history: Array     = []   # Array of int (segment index)

var _rounds: int = 0
var _net: float  = 0.0
var _wins: int   = 0
var _losses: int = 0

# 애니메이션
var _wheel_angle: float  = 0.0
var _spin_elapsed: float = 0.0
var _target_angle: float = 0.0
var _flash_timer: float  = 0.0

# 세그먼트 tick SFX
var _prev_sector: int = -1

# 당첨 세그먼트 깜빡임 (0.0 = 어둡, 1.0 = 밝음)
var _flash_winner_bright: float = 0.0
var _flash_winner_active: bool  = false

# 포인터 pulse 스케일 (1.0 = 기본)
var _pointer_scale: float = 1.0

# 카운트업 대상 Label (animate_winnings 내부 참조)
var _count_label_ref: Label = null

# UI 참조
var _font: Font
var _font_bold: Font
var _hud_lbl: HBoxContainer
var _wheel_ctrl: Control
var _msg_lbl: Label
var _balance_lbl: HBoxContainer
var _pad_hint_lbl: RichTextLabel
var _spin_btn: Button
var _stake_btns: Array = []   # Array of {btn, amount}
var _seg_btns: Array   = []   # Array of Button (7개)
var _history_box: HBoxContainer

# ── 초기화 ────────────────────────────────────────────────────
func _ready() -> void:
	ControllerHints.input_mode_changed.connect(_refresh_pad_hint.unbind(2))
	_rng.randomize()
	_load_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	visible = false
	_build_ui()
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

# ── 진입/종료 ──────────────────────────────────────────────────
func open() -> void:
	if not preload("res://systems/BuildFlavor.gd").venue_available_in_build("jeongseon_casino"):
		return
	_phase               = Phase.IDLE
	_bet_segment         = -1
	_pad_seg_idx         = 0
	_pad_focus_spin      = false
	_pad_navigation_active = false
	_result_seg          = -1
	_result_slot         = -1
	_wheel_angle         = 0.0
	_spin_elapsed        = 0.0
	_flash_timer         = 0.0
	_prev_sector         = -1
	_flash_winner_bright = 0.0
	_flash_winner_active = false
	_pointer_scale       = 1.0
	_count_label_ref     = null
	_rounds = 0; _net = 0.0; _wins = 0; _losses = 0
	_history = []
	set_process(false)
	visible = true
	if not wallet.practice:
		TutorialOverlay.maybe_show("bigwheel", self)
	_refresh()

func _on_exit() -> void:
	if wallet.pending:
		return
	if _phase == Phase.SPINNING:
		return
	if _rounds > 0:
		wallet.record_minigame_play("bigwheel")
	set_process(false)
	visible = false
	closed.emit()

func get_session_summary() -> Dictionary:
	return {
		"game_id": "bigwheel",
		"rounds": _rounds,
		"net": _net,
	}

# ── 프로세스 (회전 애니메이션) ────────────────────────────────
func _process(delta: float) -> void:
	if _phase != Phase.SPINNING:
		set_process(false)
		return

	_spin_elapsed += delta
	if _flash_timer > 0.0:
		_flash_timer -= delta

	var t: float = clampf(_spin_elapsed / SPIN_DURATION, 0.0, 1.0)
	# ease-out cubic 감속
	var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
	_wheel_angle = fmod(lerp(0.0, _target_angle, ease_t), TAU)
	if _wheel_angle < 0.0:
		_wheel_angle += TAU

	# 세그먼트 경계 통과 tick SFX
	var slot_angle: float = TAU / float(TOTAL_SLOTS)
	# 포인터(-PI/2)가 가리키는 슬롯 = (-PI/2 - _wheel_angle) / slot_angle (정규화)
	var pointer_offset: float = (-PI / 2.0) - _wheel_angle
	var raw_slot: float = pointer_offset / slot_angle
	var current_sector: int = int(floor(raw_slot)) % TOTAL_SLOTS
	if current_sector < 0:
		current_sector += TOTAL_SLOTS
	if _prev_sector >= 0 and current_sector != _prev_sector:
		AudioManager.play_varied("big_wheel_tick", -2.0, 0.91, 1.08)
	_prev_sector = current_sector

	if not _quiet_wheel and is_instance_valid(_wheel_ctrl):
		_wheel_ctrl.queue_redraw()

	if _spin_elapsed >= SPIN_DURATION:
		_wheel_angle = fmod(_target_angle, TAU)
		if _wheel_angle < 0.0:
			_wheel_angle += TAU
		set_process(false)
		_finish_spin()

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
	elif event.is_action_pressed("gd_tab_prev") or event.is_action_pressed("ui_left"):
		handled = _pad_move_segment(-1)
	elif event.is_action_pressed("gd_tab_next") or event.is_action_pressed("ui_right"):
		handled = _pad_move_segment(1)
	elif event.is_action_pressed("ui_up"):
		handled = _pad_focus_segments()
	elif event.is_action_pressed("ui_down"):
		handled = _pad_focus_spin_target()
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

func _pad_move_segment(direction: int) -> bool:
	if _phase != Phase.IDLE:
		return true
	_pad_focus_spin = false
	_pad_seg_idx = int(posmod(_pad_seg_idx + direction, SEG_LABELS.size()))
	AudioManager.play_ui_click(-14.0)
	_refresh()
	_flash_msg(_tr("커서: %s", "Cursor: %s") % _segment_display_label(_pad_seg_idx), "#d8dbe8")
	return true

func _pad_focus_segments() -> bool:
	if _phase != Phase.IDLE:
		return true
	_pad_focus_spin = false
	AudioManager.play_ui_click(-14.0)
	_refresh()
	return true

func _pad_focus_spin_target() -> bool:
	if _phase != Phase.IDLE:
		return true
	_pad_focus_spin = true
	AudioManager.play_ui_click(-14.0)
	_refresh()
	return true

func _pad_accept() -> bool:
	if _phase == Phase.SPINNING:
		return true
	if _phase == Phase.RESULT:
		_phase = Phase.IDLE
		_flash_timer = 0.0
		_flash_winner_active = false
		_flash_winner_bright = 0.0
		_pointer_scale = 1.0
		_refresh()
		return true
	if _pad_focus_spin:
		_do_spin()
	else:
		_select_segment(_pad_seg_idx)
		_pad_focus_spin = true
		_refresh()
	return true

func _pad_cancel() -> bool:
	if _phase == Phase.SPINNING:
		return true
	if _phase == Phase.RESULT:
		_phase = Phase.IDLE
		_flash_timer = 0.0
		_flash_winner_active = false
		_flash_winner_bright = 0.0
		_pointer_scale = 1.0
		_refresh()
		return true
	if _bet_segment >= 0:
		_bet_segment = -1
		_pad_focus_spin = false
		AudioManager.play_ui_close()
		_refresh()
		_flash_msg(_tr("베팅 구역을 비웠습니다.", "Segment cleared."), "#d8dbe8")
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
	_flash_msg(_tr("베팅 금액: %s", "Stake: %s") % wallet.label(float(_stake)), "#d8dbe8")
	return true

func _pad_show_rules() -> bool:
	if _phase == Phase.SPINNING:
		return true
	AudioManager.play_ui_open()
	TutorialOverlay.force_show("bigwheel", self)
	return true

func _should_show_pad_cursor() -> bool:
	return _pad_navigation_active or ControllerHints.is_pad_active()

# ── 베팅 & 스핀 ───────────────────────────────────────────────
func _select_segment(seg: int) -> void:
	if _phase != Phase.IDLE:
		return
	_bet_segment = seg
	_pad_seg_idx = seg
	AudioManager.play_ui_click(-8.0)
	_refresh()

func _select_stake(s: int) -> void:
	if _phase != Phase.IDLE:
		return
	_stake = s
	AudioManager.play("casino_coin")
	_refresh()

func _do_spin() -> void:
	if _phase != Phase.IDLE:
		return
	if _bet_segment < 0:
		_flash_msg(_tr("세그먼트를 먼저 선택해 주세요", "Choose a segment first"), "#e8c45d"); return
	if int(wallet.money) < _stake:
		_flash_msg(wallet.Sheet.line("short") if wallet.practice else _tr("현금이 부족합니다", "Not enough cash"), "#e85d5d"); return

	if not wallet.authorize(self, _stake, _do_spin):
		return
	_phase = Phase.SPINNING
	if is_instance_valid(_leave_button):
		_leave_button.disabled = true
	wallet.add_money(-float(_stake))
	AudioManager.play_haptic(&"commit_wager")
	_quiet_wheel = bool(SaveManager.get_setting("reduce_motion", false))

	_result_seg          = BigWheel.spin(_rng)
	_target_angle        = _compute_target(_result_seg)
	_spin_elapsed        = 0.0
	_wheel_angle         = 0.0
	_flash_timer         = 0.0
	_prev_sector         = -1
	_flash_winner_active = false
	_flash_winner_bright = 0.0
	_pointer_scale       = 1.0

	AudioManager.play_varied("chip_place")
	AudioManager.play_delayed("roulette_wheel", 0.08, -2.0)
	set_process(true)
	_refresh()

func _compute_target(seg: int) -> float:
	# 포인터는 위쪽(-PI/2). 섞어 배치한 실제 슬롯 중 하나의 중앙이 포인터 아래 오도록.
	var slot_angle: float = TAU / float(TOTAL_SLOTS)
	var matching_slots: Array = []
	for slot_idx in range(BIG_WHEEL_SLOT_LAYOUT.size()):
		if int(BIG_WHEEL_SLOT_LAYOUT[slot_idx]) == seg:
			matching_slots.append(slot_idx)
	if matching_slots.is_empty():
		_result_slot = 0
	else:
		_result_slot = int(matching_slots[_rng.randi_range(0, matching_slots.size() - 1)])
	# 슬롯 중앙: wheel_angle + (slot + 0.5) * slot_angle = -PI/2.
	var final_pos: float = -PI / 2.0 - (float(_result_slot) + 0.5) * slot_angle
	return final_pos - TAU * 5.0   # 음수 = 시계방향

func _finish_spin() -> void:
	if _phase != Phase.SPINNING:
		return
	_phase = Phase.RESULT
	if is_instance_valid(_leave_button):
		_leave_button.disabled = false
	var seg: int      = _result_seg
	var won: bool     = (seg == _bet_segment)
	FloorLights.floor_cue(self, 1.0 if won else 0.25)
	var payout: float = float(SEG_PAYOUTS[seg])
	var wagered: int  = _stake

	if won:
		var gain: int = int(float(wagered) * payout)
		wallet.add_money(float(wagered + gain))
		_net  += float(gain)
		_wins += 1
		AudioManager.play("chip_collect")
		AudioManager.play_casino_result(float(gain), float(wagered), payout >= 45.0)
	else:
		_net    -= float(wagered)
		_losses += 1
		AudioManager.play_casino_result(-float(wagered), float(wagered))

	_rounds += 1
	_flash_timer = 1.5
	_history.append(seg)
	if _history.size() > HISTORY_MAX:
		_history.pop_front()

	wallet.record_minigame_play("bigwheel")
	wallet.settle("bigwheel", wagered, float(wagered) * payout if won else -float(wagered))

	_refresh()

	# 포인터 pulse: 1.0 → 1.4 → 1.0 (0.3초)
	if not _quiet_wheel:
		_pulse_pointer()

	# 당첨 세그먼트 깜빡임 연출 (스핀 완료 직후)
	if not _quiet_wheel:
		_flash_winner_segment()

	if won:
		var win_amount: int = int(float(wagered) * payout)
		# 카운트업 애니메이션 (0.6초)
		_count_label_ref = _msg_lbl
		_msg_lbl.add_theme_color_override("font_color", Color("#3de87a"))
		_msg_lbl.text = _tr("당첨!  %s배   +%s", "Win!  %s x   +%s") % [_segment_display_label(seg), wallet.amount(0) if wallet.practice else _tr("0원", "₩0")]
		_msg_lbl.visible = true
		_animate_winnings(win_amount, _msg_lbl)
	else:
		_flash_msg(_tr("꽝   결과: %s", "Loss   Result: %s") % _segment_display_label(seg), "#e85d5d")

	get_tree().create_timer(2.4).timeout.connect(func():
		if is_instance_valid(self) and _phase == Phase.RESULT:
			_phase               = Phase.IDLE
			_flash_timer         = 0.0
			_flash_winner_active = false
			_flash_winner_bright = 0.0
			_pointer_scale       = 1.0
			_count_label_ref     = null
			_refresh()
			if is_instance_valid(_wheel_ctrl):
				_wheel_ctrl.queue_redraw())

# ── 연출 함수 ─────────────────────────────────────────────────

## 당첨 세그먼트 0.2초 깜빡임 × 3회 (modulate 1.0 → 0.3 → 1.0)
func _flash_winner_segment() -> void:
	_flash_winner_active = true
	var tw := create_tween()
	tw.set_loops(3)
	tw.tween_method(_set_flash_bright, 1.0, 0.3, 0.1)
	tw.tween_method(_set_flash_bright, 0.3, 1.0, 0.1)
	tw.finished.connect(func():
		_flash_winner_active = false
		_flash_winner_bright = 1.0
		if is_instance_valid(_wheel_ctrl):
			_wheel_ctrl.queue_redraw())

func _set_flash_bright(val: float) -> void:
	_flash_winner_bright = val
	if is_instance_valid(_wheel_ctrl):
		_wheel_ctrl.queue_redraw()

## 포인터 pulse: scale 1.0 → 1.4 → 1.0 (0.3초)
func _pulse_pointer() -> void:
	var tw := create_tween()
	tw.tween_method(_set_pointer_scale, 1.0, 1.4, 0.15)
	tw.tween_method(_set_pointer_scale, 1.4, 1.0, 0.15)

func _set_pointer_scale(val: float) -> void:
	_pointer_scale = val
	if is_instance_valid(_wheel_ctrl):
		_wheel_ctrl.queue_redraw()

## 카운트업: 0 → final (0.6초), 완료 후 최종 텍스트 고정
func _animate_winnings(final: int, label: Label) -> void:
	var tw := create_tween()
	tw.tween_method(_update_count_label, 0, final, 0.6)

func _update_count_label(val: int) -> void:
	if is_instance_valid(_count_label_ref):
		var seg: int = _result_seg
		var lbl_str: String = _segment_display_label(seg)
		_count_label_ref.text = _tr("당첨!  %s배   +%s", "Win!  %s x   +%s") % [
			lbl_str, wallet.amount(float(val))]

# ── UI 빌드 ──────────────────────────────────────────────────
func _build_ui() -> void:
	# 배경
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#090502")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	const _BG_PATH := "res://assets/backgrounds/casino_interior.png"
	if ResourceLoader.exists(_BG_PATH):
		var bg_img := TextureRect.new()
		bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_img.texture = load(_BG_PATH) as Texture2D
		bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		FloorLights.light_floor(self, bg_img, Color(UIStyle.C_ACCENT_PURPLE))
		bg_img.modulate = Color(1, 1, 1, 0.28)
		bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_img)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.035, 0.016, 0.0, 0.66)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	# HUD 상단 바
	var hud_panel := Panel.new()
	hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_panel.offset_bottom = 44
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color("#100a04")
	hs.border_color = Color("#2e1a0a")
	hs.border_width_bottom = 1
	hud_panel.add_theme_stylebox_override("panel", hs)
	add_child(hud_panel)

	_hud_lbl = Readout.strip(hud_panel, true)

	# 스크롤 컨테이너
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

	var machine_panel := PanelContainer.new()
	machine_panel.custom_minimum_size = Vector2(1120, 0)
	machine_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	machine_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var machine_sty := StyleBoxFlat.new()
	machine_sty.bg_color = Color("#130903")
	machine_sty.border_color = Color("#f39c12")
	machine_sty.set_border_width_all(3)
	machine_sty.set_corner_radius_all(20)
	machine_sty.shadow_color = Color(0, 0, 0, 0.55)
	machine_sty.shadow_size = 16
	machine_sty.shadow_offset = Vector2(0, 8)
	machine_panel.add_theme_stylebox_override("panel", machine_sty)
	center_wrap.add_child(machine_panel)

	var outer := MarginContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("margin_left", 20)
	outer.add_theme_constant_override("margin_right", 20)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 10)
	machine_panel.add_child(outer)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 4)
	outer.add_child(root_vbox)

	var lamp_row := HBoxContainer.new()
	lamp_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lamp_row.add_theme_constant_override("separation", 7)
	root_vbox.add_child(lamp_row)
	for i in range(23):
		var lamp := Panel.new()
		lamp.custom_minimum_size = Vector2(15, 6)
		var lamp_st := StyleBoxFlat.new()
		var lit := i % 4 != 1
		lamp_st.bg_color = Color("#ffd84d") if lit else Color("#4a2a08")
		lamp_st.border_color = Color("#fff0a8") if lit else Color("#7a4a12")
		lamp_st.set_border_width_all(1)
		lamp_st.set_corner_radius_all(4)
		lamp.add_theme_stylebox_override("panel", lamp_st)
		lamp_row.add_child(lamp)

	var marquee := PanelContainer.new()
	var marquee_st := StyleBoxFlat.new()
	marquee_st.bg_color = Color("#2a0a05")
	marquee_st.border_color = Color("#f39c12")
	marquee_st.set_border_width_all(3)
	marquee_st.set_corner_radius_all(16)
	marquee_st.content_margin_top = 5
	marquee_st.content_margin_bottom = 5
	marquee.add_theme_stylebox_override("panel", marquee_st)
	root_vbox.add_child(marquee)

	var marquee_lbl := Label.new()
	marquee_lbl.text = "BIG WHEEL"
	marquee_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marquee_lbl.add_theme_font_size_override("font_size", 25)
	marquee_lbl.add_theme_color_override("font_color", Color("#ffd84d"))
	_f(marquee_lbl, true)
	marquee.add_child(marquee_lbl)

	# ── 휠 그리기 영역 ──
	_wheel_ctrl = Control.new()
	_wheel_ctrl.custom_minimum_size = Vector2(0, 330)
	_wheel_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wheel_ctrl.draw.connect(_on_wheel_draw)
	root_vbox.add_child(_wheel_ctrl)

	# ── 세그먼트 베팅 버튼 (7개) ──
	var bet_title := Label.new()
	bet_title.text = _tr("베팅 구역 선택", "Choose Segment")
	bet_title.add_theme_font_size_override("font_size", 15)
	bet_title.add_theme_color_override("font_color", Readout.MUTED)
	_f(bet_title)
	root_vbox.add_child(bet_title)

	_seg_btns.clear()
	var seg_row := HBoxContainer.new()
	seg_row.add_theme_constant_override("separation", 5)
	root_vbox.add_child(seg_row)
	for i in range(SEG_LABELS.size()):
		var lbl_str: String  = str(SEG_LABELS[i])
		var pay_val: float   = float(SEG_PAYOUTS[i])
		var slots_n: int     = int(SEG_SLOTS[i])
		var btn_text: String
		if i >= BIG_WHEEL.SEGMENT_JOKER:
			btn_text = _tr("JOKER\n(%.0f:1)\n%d칸", "JOKER\n(%.0f:1)\n%d slots") % [pay_val, slots_n]
			btn_text = btn_text.replace("\n(", " " + lbl_str + "\n(")
		else:
			btn_text = _tr("%s배당\n(%.0f:1)\n%d칸", "%s bet\n(%.0f:1)\n%d slots") % [lbl_str, pay_val, slots_n]
		var btn := _make_seg_btn(btn_text, i)
		_seg_btns.append(btn)
		seg_row.add_child(btn)

	# ── 스테이크 버튼 ──
	var stake_title := Label.new()
	stake_title.text = _tr("베팅 금액", "Stake")
	stake_title.add_theme_font_size_override("font_size", 15)
	stake_title.add_theme_color_override("font_color", Readout.MUTED)
	_f(stake_title)
	root_vbox.add_child(stake_title)

	_stake_btns.clear()
	var stake_row := HBoxContainer.new()
	stake_row.add_theme_constant_override("separation", 5)
	root_vbox.add_child(stake_row)
	for s in STAKE_OPTIONS:
		var captured_s: int    = s
		var selected_now: bool = (s == _stake)
		var sb := _make_btn(
			wallet.compact(s),
			func(): _select_stake(captured_s),
			"#2a1a0a" if selected_now else "#100a04",
			"#f39c12" if selected_now else "#2a1a08"
		)
		_apply_chip_icon(sb, captured_s, 20)
		sb.custom_minimum_size = Vector2(94, 34)
		_f(sb)
		_stake_btns.append({"btn": sb, "amount": s})
		stake_row.add_child(sb)

	# ── 스핀 + 나가기 버튼 ──
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	root_vbox.add_child(action_row)

	_spin_btn = _make_btn("SPIN", _do_spin, "#0a2a0a", "#27ae60")
	_spin_btn.custom_minimum_size = Vector2(0, 50)
	_spin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_bold: _spin_btn.add_theme_font_override("font", _font_bold)
	_spin_btn.add_theme_font_size_override("font_size", 18)
	action_row.add_child(_spin_btn)

	var help_btn := _make_btn(_tr("규칙", "Rules"), func(): TutorialOverlay.force_show("bigwheel", self), "#0a0a1a", "#5a4510")
	help_btn.custom_minimum_size = Vector2(64, 50)
	_f(help_btn)
	action_row.add_child(help_btn)

	var exit_btn := _make_btn(_tr("나가기", "Exit"), _on_exit, "#1a0e0e", "#5a2a2a")
	_leave_button = exit_btn
	exit_btn.custom_minimum_size = Vector2(90, 50)
	_f(exit_btn)
	action_row.add_child(exit_btn)

	# ── 최근 결과 ──
	var recent := HBoxContainer.new()
	recent.add_theme_constant_override("separation", 14)
	root_vbox.add_child(recent)
	var hist_title := Label.new()
	hist_title.text = _tr("최근 결과", "Recent Results")
	hist_title.add_theme_font_size_override("font_size", 15)
	hist_title.add_theme_color_override("font_color", Readout.MUTED)
	_f(hist_title)
	recent.add_child(hist_title)

	_history_box = HBoxContainer.new()
	_history_box.add_theme_constant_override("separation", 5)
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
	root_vbox.add_child(_pad_hint_lbl)

	# ── 잔액 ──
	_balance_lbl = Readout.strip(recent)
	_balance_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_balance_lbl.alignment = BoxContainer.ALIGNMENT_END

	# ── 플래시 메시지 ──
	_msg_lbl = Label.new()
	_msg_lbl.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_msg_lbl.offset_left = -372
	_msg_lbl.offset_right = -16
	_msg_lbl.offset_top = 75
	_msg_lbl.offset_bottom = 114
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_bold: _msg_lbl.add_theme_font_override("font", _font_bold)
	_msg_lbl.add_theme_font_size_override("font_size", 17)
	_msg_lbl.visible = false
	_wheel_ctrl.add_child(_msg_lbl)

# ── 휠 드로우 콜백 ────────────────────────────────────────────
func _on_wheel_draw() -> void:
	if not is_instance_valid(_wheel_ctrl):
		return
	var sz: Vector2 = _wheel_ctrl.size
	var cx: float   = sz.x * 0.5
	var cy: float   = sz.y * 0.5
	var r: float    = minf(WHEEL_RADIUS, minf(cx, cy) - 34.0)
	if r < 20.0:
		return

	var slot_angle: float = TAU / float(TOTAL_SLOTS)
	var f: Font = _font if _font else ThemeDB.fallback_font

	_wheel_ctrl.draw_circle(Vector2(cx, cy + 8.0), r + 26.0, Color(0, 0, 0, 0.42))
	_wheel_ctrl.draw_circle(Vector2(cx, cy), r + 25.0, Color("#241006"))
	_wheel_ctrl.draw_arc(Vector2(cx, cy), r + 25.0, 0.0, TAU, 128, Color("#f39c12"), 4.5)
	_wheel_ctrl.draw_arc(Vector2(cx, cy), r + 17.0, 0.0, TAU, 128, Color("#7a4f1a"), 5.0)
	for pin in range(36):
		var a_pin: float = float(pin) / 36.0 * TAU
		var p_pin := Vector2(cx + cos(a_pin) * (r + 20.0), cy + sin(a_pin) * (r + 20.0))
		var level := 0.72
		if _phase == Phase.SPINNING and not _quiet_wheel:
			level = 0.60 + 0.40 * cos(3.0 * a_pin - _spin_elapsed * 6.0)
		_wheel_ctrl.draw_circle(p_pin, 7.5, Color(Readout.Brand.GOLD, 0.22 * level), true, -1, true)
		_wheel_ctrl.draw_circle(p_pin, 3.4, Color("#ffe08a", level), true, -1, true)
		_wheel_ctrl.draw_circle(p_pin, 1.3, Color(Color.WHITE, level), true, -1, true)

	for slot_idx in range(BIG_WHEEL_SLOT_LAYOUT.size()):
		var seg: int = int(BIG_WHEEL_SLOT_LAYOUT[slot_idx])
		var col_hex: String  = str(SEG_COLORS[seg])
		var seg_col: Color   = Color(col_hex)
		var lbl_str: String  = str(SEG_LABELS[seg])

		var is_result: bool = (_phase == Phase.RESULT and slot_idx == _result_slot and _result_slot >= 0)
		if is_result and _flash_winner_active:
			seg_col = seg_col.lightened(0.45 * _flash_winner_bright)
		elif is_result and _flash_timer > 0.0:
			seg_col = seg_col.lightened(0.45)
		elif slot_idx % 2 == 1:
			seg_col = seg_col.darkened(0.08)

		var a0: float = _wheel_angle + float(slot_idx) * slot_angle
		var a1: float = a0 + slot_angle
		var mid_a: float = (a0 + a1) * 0.5
		var points := PackedVector2Array()
		points.append(Vector2(cx, cy))
		for step in range(5):
			var a: float = lerp(a0, a1, float(step) / 4.0)
			points.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
		_wheel_ctrl.draw_colored_polygon(points, seg_col.darkened(0.21))
		_wheel_ctrl.draw_arc(Vector2(cx, cy), r * 0.92, a0, a1, 5, seg_col, r * 0.10, true)
		if seg == _bet_segment:
			_wheel_ctrl.draw_circle(Vector2(cx, cy) + Vector2.from_angle(mid_a) * r * 0.91, 3.6, Color.WHITE, true, -1, true)

		if is_result:
			_wheel_ctrl.draw_arc(Vector2(cx, cy), r * 0.97, a0, a1, 6, Color(1.0, 1.0, 1.0, 0.90), 4.0)

		var lx: float = cx + cos(a0) * r
		var ly: float = cy + sin(a0) * r
		_wheel_ctrl.draw_line(Vector2(cx, cy), Vector2(lx, ly), Color(0.05, 0.05, 0.05, 0.70), 1.4)

		var turn := mid_a + (PI if cos(mid_a) < 0 else 0.0)
		_wheel_ctrl.draw_set_transform(Vector2(cx, cy) + Vector2.from_angle(mid_a) * r * 0.755, turn)
		_wheel_ctrl.draw_string(_font_bold if _font_bold else f, Vector2(-11, 4), lbl_str,
			HORIZONTAL_ALIGNMENT_CENTER, 22, 12, Color.WHITE)
		_wheel_ctrl.draw_set_transform(Vector2.ZERO)

	# 외곽 테두리
	_wheel_ctrl.draw_arc(Vector2(cx, cy), r, 0.0, TAU, 96, Color("#2a1207"), 5.0)
	_wheel_ctrl.draw_arc(Vector2(cx, cy), r + 2.0, 0.0, TAU, 96, Color("#d19a3f"), 3.0)
	_wheel_ctrl.draw_arc(Vector2(cx, cy), r * 0.63, 0.0, TAU, 96, Color(1, 1, 1, 0.16), 1.0)

	# 허브 (중심)
	for layer in range(8):
		_wheel_ctrl.draw_circle(Vector2(cx, cy), 38.0 - layer * 2, Color("#0a0804", 0.12))
	_wheel_ctrl.draw_circle(Vector2(cx, cy), 22.0, Color("#0a0804"))
	_wheel_ctrl.draw_arc(Vector2(cx, cy), 22.0, 0.0, TAU, 48, Color("#f39c12"), 3.0)
	_wheel_ctrl.draw_circle(Vector2(cx, cy), 8.0, Color("#f0b429"))

	# 포인터 (위쪽 삼각형) — _pointer_scale로 pulse 크기 적용
	var ps: float  = _pointer_scale
	var mount_y := cy - r - 36.0
	_wheel_ctrl.draw_rect(Rect2(Vector2(cx - 24.0, mount_y), Vector2(48.0, 22.0)), Color("#1a0c05"), true)
	_wheel_ctrl.draw_rect(Rect2(Vector2(cx - 24.0, mount_y), Vector2(48.0, 22.0)), Color("#f39c12"), false, 2.0)
	var base_w: float = 13.0 * ps
	var base_h: float = 24.0 * ps
	var pt_tip := Vector2(cx, cy - r - 5.0 * ps)
	var pt_l   := Vector2(cx - base_w, cy - r - base_h - 1.0 * ps)
	var pt_r   := Vector2(cx + base_w, cy - r - base_h - 1.0 * ps)
	_wheel_ctrl.draw_colored_polygon(PackedVector2Array([pt_tip, pt_l, pt_r]), Color("#e74c3c"))
	_wheel_ctrl.draw_polyline(PackedVector2Array([pt_tip, pt_l, pt_r, pt_tip]), Color(1, 1, 1, 0.7), 1.5 * ps)

	var stand_top := cy + r + 20.0
	_wheel_ctrl.draw_rect(Rect2(Vector2(cx - 16.0, stand_top), Vector2(32.0, 9.0)), Color("#170b05"), true)
	_wheel_ctrl.draw_rect(Rect2(Vector2(cx - 16.0, stand_top), Vector2(32.0, 9.0)), Color("#7a4f1a"), false, 2.0)
	_wheel_ctrl.draw_rect(Rect2(Vector2(cx - 92.0, stand_top + 9.0), Vector2(184.0, 5.0)), Color("#2a1407"), true)

	_draw_result_plate(Vector2(cx + 202.0, cy - 66.0), f)
	_draw_result_plate(Vector2(cx - 462.0, cy - 66.0), f, true)

func _draw_result_plate(pos: Vector2, font: Font, ticket := false) -> void:
	if not is_instance_valid(_wheel_ctrl):
		return
	var rect := Rect2(pos, Vector2(260.0, 112.0))
	var accent := Color("#f39c12")
	var title := "BIG WHEEL"
	var body := "SPIN" if _bet_segment >= 0 else "—"
	var sub: String = _tr("베팅 구역 선택", "Choose Segment") if _bet_segment < 0 else _tr("베팅 금액", "Stake") + "  " + wallet.label(_stake)
	if ticket:
		title = _tr("베팅", "Bet")
		body = _segment_display_label(_bet_segment) if _bet_segment >= 0 else "—"
		sub = wallet.label(_stake)
		if _bet_segment >= 0:
			accent = Color(SEG_COLORS[_bet_segment]).lightened(0.32)
	elif _phase == Phase.SPINNING:
		title = "BIG WHEEL"
		body = "SPIN"
		sub = "NO MORE BETS"
	elif _phase == Phase.RESULT and _result_seg >= 0:
		accent = Color(str(SEG_COLORS[_result_seg])).lightened(0.32)
		title = Readout.word("result")
		body = _segment_display_label(_result_seg)
		sub = _tr("%.0f:1  /  %d칸", "%.0f:1  /  %d slots") % [float(SEG_PAYOUTS[_result_seg]), int(SEG_SLOTS[_result_seg])]
	_wheel_ctrl.draw_rect(Rect2(rect.position + Vector2(0, 5), rect.size), Color(0, 0, 0, 0.30), true)
	_wheel_ctrl.draw_rect(rect, Color(0.045, 0.020, 0.010, 0.86), true)
	_wheel_ctrl.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.78), false, 2.0)
	_wheel_ctrl.draw_string(font, rect.position + Vector2(15.0, 25.0), title,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 30.0, 16, Readout.Brand.PAPER)
	_wheel_ctrl.draw_string(font, rect.position + Vector2(15.0, 67.0), body,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 30.0, 31, accent)
	_wheel_ctrl.draw_string(font, rect.position + Vector2(15.0, 97.0), sub,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 30.0, 19, Readout.Brand.PAPER)

# ── 리프레시 ──────────────────────────────────────────────────
func _refresh() -> void:
	_wheel_ctrl.queue_redraw()
	_refresh_hud()
	_refresh_seg_btns()
	_refresh_stake_btns()
	_refresh_history()
	_refresh_pad_hint()
	_refresh_spin_btn()
	_refresh_balance()

func _refresh_hud() -> void:
	var stats := [["", _tr("빅휠", "Big Wheel"), Readout.COOL],
		[Readout.word("round"), str(_rounds), Readout.Brand.PAPER],
		["W", str(_wins), Readout.GAIN], ["L", str(_losses), Readout.LOSS]]
	if _phase == Phase.SPINNING: stats.append(["", _tr("스핀 중", "Spinning"), Readout.Brand.GOLD])
	Readout.table(_hud_lbl, _net, stats, wallet)

func _refresh_seg_btns() -> void:
	for i in range(_seg_btns.size()):
		var btn: Button = _seg_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool   = (i == _bet_segment)
		btn.text = ("✓ " if selected else "") + str(btn.get_meta("segment_label"))
		var is_result_seg: bool = (_phase == Phase.RESULT and i == _result_seg and _result_seg >= 0)
		var pad_cursor := _phase == Phase.IDLE and _should_show_pad_cursor() and not _pad_focus_spin and i == _pad_seg_idx
		var col_hex: String  = str(SEG_COLORS[i])
		var seg_col: Color   = Color(col_hex)
		var st := StyleBoxFlat.new()
		if pad_cursor:
			st.bg_color = seg_col.darkened(0.52)
			st.border_color = Color("#f7e3a1")
			st.set_border_width_all(4)
		elif is_result_seg:
			st.bg_color = seg_col.darkened(0.56)
			st.border_color = Color("#ffffff")
			st.set_border_width_all(4)
		elif selected:
			st.bg_color = seg_col.darkened(0.61)
			st.border_color = Color("#f39c12")
			st.set_border_width_all(3)
		else:
			st.bg_color = seg_col.darkened(0.60)
			st.border_color = seg_col.lerp(Color("#45444a"), 0.78)
			st.set_border_width_all(1)
		if is_result_seg or selected:
			st.bg_color = Readout.GAIN if is_result_seg else Readout.Brand.GOLD
		if pad_cursor:
			st.border_color = Color.WHITE
		st.set_corner_radius_all(8)
		st.content_margin_left = 8; st.content_margin_right = 8
		st.content_margin_top = 4; st.content_margin_bottom = 4
		var hov := st.duplicate() as StyleBoxFlat
		hov.bg_color = st.bg_color.lightened(0.10)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", hov)
		var ink := Readout.Brand.INK if selected or is_result_seg else Color.WHITE
		for key in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
			UIStyle.override_color(btn, key, ink)

func _refresh_stake_btns() -> void:
	for entry in _stake_btns:
		var btn: Button = entry["btn"]
		var amount: int = entry["amount"]
		if not is_instance_valid(btn):
			continue
		btn.visible = not wallet.practice or amount <= wallet.Book.OPENING_LIMIT
		btn.text = wallet.compact(amount)
		var sel: bool = (amount == _stake)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#2a1a0a") if sel else Color("#100a04")
		st.border_color = Color("#f39c12") if sel else Color("#2a1a08")
		st.set_border_width_all(2 if sel else 1)
		st.set_corner_radius_all(6)
		st.content_margin_left = 8; st.content_margin_right = 8
		st.content_margin_top = 6; st.content_margin_bottom = 6
		var hov := st.duplicate() as StyleBoxFlat
		hov.bg_color = (Color("#2a1a0a") if sel else Color("#100a04")).lightened(0.1)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", hov)
		btn.add_theme_color_override("font_color", Color("#f0b429") if sel else Readout.Brand.PAPER)

func _refresh_spin_btn() -> void:
	if not is_instance_valid(_spin_btn):
		return
	var can_spin: bool = (_phase == Phase.IDLE and _bet_segment >= 0 and int(wallet.money) >= _stake)
	_spin_btn.disabled = not can_spin
	var st := StyleBoxFlat.new()
	if can_spin:
		st.bg_color = Color("#0a2a0a")
		st.border_color = Color("#27ae60")
		st.set_border_width_all(2)
	else:
		st.bg_color = Color("#0e140e")
		st.border_color = Color("#1a2a1a")
		st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 14; st.content_margin_right = 14
	st.content_margin_top = 10; st.content_margin_bottom = 10
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color("#0a2a0a").lightened(0.15)
	var dis := StyleBoxFlat.new()
	dis.bg_color = Color("#0e140e"); dis.border_color = Color("#1a2a1a")
	dis.set_border_width_all(1); dis.set_corner_radius_all(8)
	dis.content_margin_left = 14; dis.content_margin_right = 14
	dis.content_margin_top = 10; dis.content_margin_bottom = 10
	_spin_btn.add_theme_stylebox_override("normal", st)
	_spin_btn.add_theme_stylebox_override("hover", hov)
	_spin_btn.add_theme_stylebox_override("pressed", hov)
	_spin_btn.add_theme_stylebox_override("disabled", dis)
	if can_spin and _should_show_pad_cursor() and _pad_focus_spin:
		_mark_pad_button(_spin_btn)

func _refresh_pad_hint() -> void:
	if not is_instance_valid(_pad_hint_lbl):
		return
	var show_hint := _should_show_pad_cursor()
	_pad_hint_lbl.visible = show_hint
	if not show_hint:
		return
	if _phase != Phase.IDLE:
		_pad_hint_lbl.text = ControllerHints.legend(("[%s] " % ControllerHints.south() + _tr("다음 라운드", "Next Round")) if _phase == Phase.RESULT else "SPIN")
		return
	var target := "SPIN" if _pad_focus_spin else _segment_display_label(_pad_seg_idx)
	_pad_hint_lbl.text = ControllerHints.legend(_tr(
		"[b]%s[/b]  [%s/%s] 구역  [%s] 선택/스핀  [%s/%s] 금액 −/+  [%s] 금액 +  [%s] 규칙  [%s] 취소",
		"[b]%s[/b]  [%s/%s] Segment  [%s] Select/Spin  [%s/%s] Stake −/+  [%s] Stake +  [%s] Rules  [%s] Cancel"
	) % [
		target,
		ControllerHints.shoulder_l(),
		ControllerHints.shoulder_r(),
		ControllerHints.south(),
		ControllerHints.trigger_l(),
		ControllerHints.trigger_r(),
		ControllerHints.west(),
		ControllerHints.north(),
		ControllerHints.east(),
	])

func _refresh_history() -> void:
	for c in _history_box.get_children():
		c.queue_free()
	for seg_idx in _history:
		var col_hex: String  = str(SEG_COLORS[seg_idx])
		var lbl_str: String  = str(SEG_LABELS[seg_idx])
		var chip_panel := PanelContainer.new()
		chip_panel.custom_minimum_size = Vector2(36, 36)
		var cst := StyleBoxFlat.new()
		cst.bg_color = Color(col_hex).darkened(0.48)
		cst.border_color = Color(col_hex).lightened(0.3)
		cst.set_border_width_all(1)
		cst.set_corner_radius_all(18)
		chip_panel.add_theme_stylebox_override("panel", cst)
		var lbl := Label.new()
		lbl.text = lbl_str
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		if _font: lbl.add_theme_font_override("font", _font)
		chip_panel.add_child(lbl)
		_history_box.add_child(chip_panel)

func _refresh_balance() -> void:
	if is_instance_valid(_balance_lbl):
		Readout.metrics(_balance_lbl, [[wallet.caption() if wallet.practice else Readout.title("bank"), wallet.amount(wallet.money), Readout.cash_color(wallet.money)],
			[Readout.word("stake"), wallet.label(_stake), Readout.Brand.PAPER]])

# ── UI 헬퍼 ──────────────────────────────────────────────────
func _segment_display_label(seg: int) -> String:
	if seg >= BIG_WHEEL.SEGMENT_JOKER and seg < SEG_LABELS.size():
		return "JOKER " + str(SEG_LABELS[seg])
	if seg >= 0 and seg < SEG_LABELS.size():
		return str(SEG_LABELS[seg])
	return "?"

func _apply_chip_icon(btn: Button, stake: int, max_width: int) -> void:
	if not CHIP_TEX_BY_STAKE.has(stake):
		return
	btn.icon = CHIP_TEX_BY_STAKE[stake]
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.expand_icon = false
	btn.add_theme_constant_override("h_separation", 6)
	btn.add_theme_constant_override("icon_max_width", max_width)

func _make_seg_btn(label_text: String, seg: int) -> Button:
	var col_hex: String  = str(SEG_COLORS[seg])
	var seg_col: Color   = Color(col_hex)
	var btn := Button.new()
	btn.text = label_text
	btn.set_meta("segment_label", label_text)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 68)
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = seg_col.darkened(0.60)
	st.border_color = seg_col.lerp(Color("#45444a"), 0.78)
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 8; st.content_margin_right = 8
	st.content_margin_top = 4; st.content_margin_bottom = 4
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = st.bg_color.lightened(0.10)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	btn.add_theme_font_size_override("font_size", 17)
	if _font: btn.add_theme_font_override("font", _font)
	btn.pressed.connect(func(): _select_segment(seg))
	return btn

func _make_btn(label_text: String, cb: Callable, bg: String, border: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg)
	st.border_color = Color(border)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 12; st.content_margin_right = 12
	st.content_margin_top = 4; st.content_margin_bottom = 4
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color(bg).lightened(0.12)
	var dis := StyleBoxFlat.new()
	dis.bg_color = Color("#100a04"); dis.border_color = Color("#1a1008")
	dis.set_border_width_all(1); dis.set_corner_radius_all(6)
	dis.content_margin_left = 12; dis.content_margin_right = 12
	dis.content_margin_top = 8; dis.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", Color("#dce4f0"))
	btn.add_theme_color_override("font_disabled_color", Color("#3a3a2a"))
	btn.add_theme_font_size_override("font_size", 17)
	if _font: btn.add_theme_font_override("font", _font)
	btn.pressed.connect(cb)
	return btn

func _mark_pad_button(btn: Button) -> void:
	var base := btn.get_theme_stylebox("normal")
	if not base:
		return
	var st := base.duplicate()
	if st is StyleBoxFlat:
		var flat := st as StyleBoxFlat
		flat.bg_color = flat.bg_color.lightened(0.08)
		flat.border_color = Color("#f7e3a1")
		flat.set_border_width_all(4)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_stylebox_override("disabled", st)

func _flash_msg(msg: String, color: String) -> void:
	if not is_instance_valid(_msg_lbl):
		return
	_msg_lbl.text = msg
	_msg_lbl.add_theme_color_override("font_color", Color(color))
	_msg_lbl.visible = true
	get_tree().create_timer(2.2).timeout.connect(func():
		if is_instance_valid(_msg_lbl): _msg_lbl.visible = false)
