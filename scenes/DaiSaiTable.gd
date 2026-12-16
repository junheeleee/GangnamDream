extends Control
var wallet := preload("res://systems/CasinoWallet.gd").new()
const FloorLights := preload("res://scenes/JeongseonCasino.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## DaiSaiTable — 정선 카지노 다이사이 테이블.
## 세 개의 주사위, 빅/스몰·홀짝·싱글·페어·트리플·합계 베팅을 제공한다.

signal closed

const DAI_SAI := preload("res://systems/DaiSai.gd")
const CASINO_BG_TEX := preload("res://assets/backgrounds/casino_interior.png")
const CHIP_TEX_BY_STAKE := {
	10_000: preload("res://assets/ui/chips/chip_10k.svg"),
	50_000: preload("res://assets/ui/chips/chip_50k.svg"),
	100_000: preload("res://assets/ui/chips/chip_100k.svg"),
	500_000: preload("res://assets/ui/chips/chip_500k.svg"),
	1_000_000: preload("res://assets/ui/chips/chip_1m.svg"),
}

var _leave_button: Button

enum Phase { IDLE, ROLLING, RESULT }
enum PadBetMode { SIMPLE, FACE, TOTAL }

const STAKE_OPTIONS := [10_000, 50_000, 100_000, 500_000, 1_000_000]
const ROLL_DURATION := 1.35
const ROLL_TICK := 0.075
const HISTORY_MAX := 8
const PAD_SIMPLE_BETS := [
	[DAI_SAI.BET_BIG, -1],
	[DAI_SAI.BET_SMALL, -1],
	[DAI_SAI.BET_ODD, -1],
	[DAI_SAI.BET_EVEN, -1],
	[DAI_SAI.BET_ANY_TRIPLE, -1],
]
const PAD_FACE_TYPES := [
	DAI_SAI.BET_SINGLE,
	DAI_SAI.BET_PAIR,
	DAI_SAI.BET_SPECIFIC_TRIPLE,
]

var _rng := RandomNumberGenerator.new()

var _phase: int = Phase.IDLE
var _bet_type: int = DAI_SAI.BET_BIG
var _selected: int = -1
var _stake: int = 50_000
var _dice: Array = [1, 2, 3]
var _pending_dice: Array = [1, 2, 3]
var _roll_elapsed: float = 0.0
var _roll_tick_elapsed: float = 0.0

var _rounds: int = 0
var _net: int = 0
var _wins: int = 0
var _losses: int = 0
var _history: Array = []

var _font: Font
var _font_bold: Font

var _hud_lbl: HBoxContainer
var _dice_ctrl: Control
var _call_ctrl: Control
var _call_bet: Label
var _call_payout: Label
var _call_amount: Label
var _call_chip: Control
var _msg_lbl: Label
var _balance_lbl: Label
var _roll_btn: Button
var _history_box: HBoxContainer
var _bet_info_lbl: HBoxContainer
var _pad_hint_lbl: RichTextLabel
var _stake_btns: Array = []
var _bet_btns: Array = []
var _pad_mode: int = PadBetMode.SIMPLE
var _pad_simple_idx: int = 0
var _pad_face: int = 1
var _pad_face_kind_idx: int = 0
var _pad_total: int = 10
var _pad_navigation_active: bool = false

func _ready() -> void:
	_rng.randomize()
	_load_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 100
	visible = false
	_build_ui()
	ControllerHints.input_mode_changed.connect(_refresh_pad_hint.unbind(2))
	set_process(false)

func _load_fonts() -> void:
	_font = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()

func _f(node: Object, bold: bool = false) -> void:
	var ft := _font_bold if bold else _font
	if ft and node:
		node.add_theme_font_override("font", ft)
		if node is RichTextLabel:
			node.add_theme_font_override("normal_font", ft)
			node.add_theme_font_override("bold_font", _font_bold if _font_bold else ft)

func _tr(ko: String, en: String) -> String:
	return LocaleManager.ui(ko, en)

func open() -> void:
	if not preload("res://systems/BuildFlavor.gd").venue_available_in_build("jeongseon_casino"):
		return
	_phase = Phase.IDLE
	_bet_type = DAI_SAI.BET_BIG
	_selected = -1
	_stake = 50_000
	_dice = [1, 2, 3]
	_pending_dice = [1, 2, 3]
	_roll_elapsed = 0.0
	_roll_tick_elapsed = 0.0
	_rounds = 0
	_net = 0
	_wins = 0
	_losses = 0
	_history = []
	_pad_mode = PadBetMode.SIMPLE
	_pad_simple_idx = 0
	_pad_face = 1
	_pad_face_kind_idx = 0
	_pad_total = 10
	_pad_navigation_active = false
	visible = true
	set_process(false)
	if not wallet.practice:
		TutorialOverlay.maybe_show("daisai", self)
	_refresh()

func _on_exit() -> void:
	if wallet.pending:
		return
	if _phase == Phase.ROLLING:
		return
	if _rounds > 0:
		wallet.record_minigame_play("daisai")
	set_process(false)
	visible = false
	closed.emit()

func get_session_summary() -> Dictionary:
	return {
		"game_id": "daisai",
		"rounds": _rounds,
		"net": _net,
	}

func _process(delta: float) -> void:
	if _phase != Phase.ROLLING:
		set_process(false)
		return
	_roll_elapsed += delta
	_roll_tick_elapsed += delta
	if _roll_tick_elapsed >= ROLL_TICK:
		_roll_tick_elapsed = 0.0
		var tick_dice := DAI_SAI.roll(_rng)
		if not bool(SaveManager.get_setting("reduce_motion", false)):
			_dice = tick_dice
		AudioManager.play_varied("dice_roll", -3.0, 0.86, 1.14)
		if is_instance_valid(_dice_ctrl):
			_dice_ctrl.queue_redraw()
	if _roll_elapsed >= ROLL_DURATION:
		_dice = _pending_dice.duplicate()
		set_process(false)
		_finish_roll()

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
	if _phase != Phase.IDLE:
		return true
	_pad_mode = int(posmod(_pad_mode + direction, 3))
	AudioManager.play_ui_click(-14.0)
	_refresh()
	_flash_msg(_tr("%s 베팅 모드", "%s betting mode") % _pad_mode_label(), "#f2c45f")
	return true

func _pad_move(dx: int, dy: int) -> bool:
	if _phase != Phase.IDLE:
		return true
	# The felt has six rows of 5, 6, 6, 6, 7, 7 cells. Keep a
	# vertical move in the nearest column, including across groups.
	var row := 0
	var col := _pad_simple_idx
	if _pad_mode == PadBetMode.FACE:
		row = _pad_face_kind_idx + 1
		col = _pad_face - 1
	elif _pad_mode == PadBetMode.TOTAL:
		row = 4 + int((_pad_total - 4) / 7)
		col = (_pad_total - 4) % 7
	var widths := [5, 6, 6, 6, 7, 7]
	var next := clampi(row + dy, 0, widths.size() - 1)
	var count := int(widths[next])
	col = posmod(col + dx, count) if dx != 0 else floori((col + 0.5) * count / float(widths[row]))
	if next == 0:
		_pad_mode = PadBetMode.SIMPLE
		_pad_simple_idx = col
	elif next <= 3:
		_pad_mode = PadBetMode.FACE
		_pad_face_kind_idx = next - 1
		_pad_face = col + 1
	else:
		_pad_mode = PadBetMode.TOTAL
		_pad_total = 4 + (next - 4) * 7 + col
	AudioManager.play_ui_click(-14.0)
	_refresh()
	_flash_msg(_tr("커서: %s", "Cursor: %s") % _pad_current_bet_label(), "#cfd5e5")
	return true

func _pad_accept() -> bool:
	if _phase == Phase.ROLLING:
		return true
	if _phase == Phase.RESULT:
		_phase = Phase.IDLE
		_refresh()
		_flash_msg(_tr("다음 베팅을 선택하세요.", "Choose the next bet."), "#d8dbe8")
		return true

	var bet := _pad_current_bet()
	var t := int(bet.get("type", DAI_SAI.BET_BIG))
	var selected := int(bet.get("selected", -1))
	if _bet_type == t and _selected == selected:
		_do_roll()
	else:
		_select_bet(t, selected)
		_flash_msg(
			_tr("%s 선택. %s를 한 번 더 누르면 굴립니다.", "%s selected. Press %s again to roll.") \
					% [DAI_SAI.label_for_bet(t, selected), ControllerHints.south()],
			"#f2c45f"
		)
	return true

func _pad_cancel() -> bool:
	if _phase == Phase.ROLLING:
		return true
	if _phase == Phase.RESULT:
		_phase = Phase.IDLE
		_refresh()
		return true
	if _bet_type == DAI_SAI.BET_BIG and _selected == -1 and _stake == 50_000:
		_on_exit()
	else:
		_reset_default_bet()
		_flash_msg(_tr("기본 베팅으로 되돌렸습니다.", "Default bet restored."), "#d8dbe8")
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
	_flash_msg(_tr("베팅 단위: %s", "Stake: %s") % wallet.amount(_stake), "#d8dbe8")
	return true

func _pad_show_rules() -> bool:
	if _phase == Phase.ROLLING:
		return true
	AudioManager.play_ui_open()
	TutorialOverlay.force_show("daisai", self)
	return true

func _pad_current_bet() -> Dictionary:
	match _pad_mode:
		PadBetMode.FACE:
			return {
				"type": int(PAD_FACE_TYPES[_pad_face_kind_idx]),
				"selected": _pad_face,
			}
		PadBetMode.TOTAL:
			return {
				"type": DAI_SAI.BET_TOTAL,
				"selected": _pad_total,
			}
	var item: Array = PAD_SIMPLE_BETS[_pad_simple_idx]
	return {
		"type": int(item[0]),
		"selected": int(item[1]),
	}

func _pad_current_bet_label() -> String:
	var bet := _pad_current_bet()
	return DAI_SAI.label_for_bet(int(bet.get("type", DAI_SAI.BET_BIG)), int(bet.get("selected", -1)))

func _pad_mode_label() -> String:
	match _pad_mode:
		PadBetMode.FACE:
			return _tr("숫자/페어", "Face")
		PadBetMode.TOTAL:
			return _tr("합계", "Total")
	return _tr("간편", "Simple")

func _sync_pad_cursor_to_bet(t: int, selected: int) -> void:
	for i in range(PAD_SIMPLE_BETS.size()):
		var item: Array = PAD_SIMPLE_BETS[i]
		if int(item[0]) == t and int(item[1]) == selected:
			_pad_mode = PadBetMode.SIMPLE
			_pad_simple_idx = i
			return
	var face_idx := PAD_FACE_TYPES.find(t)
	if face_idx >= 0:
		_pad_mode = PadBetMode.FACE
		_pad_face_kind_idx = face_idx
		_pad_face = int(clamp(selected, 1, 6))
		return
	if t == DAI_SAI.BET_TOTAL:
		_pad_mode = PadBetMode.TOTAL
		_pad_total = int(clamp(selected, 4, 17))

func _reset_default_bet(play_sound: bool = true) -> void:
	if _phase != Phase.IDLE:
		return
	_bet_type = DAI_SAI.BET_BIG
	_selected = -1
	_stake = 50_000
	_sync_pad_cursor_to_bet(_bet_type, _selected)
	if play_sound:
		AudioManager.play_ui_click(-8.0)
	_refresh()

func _should_show_pad_cursor() -> bool:
	return _pad_navigation_active or ControllerHints.is_pad_active()

func _select_bet(t: int, selected: int = -1) -> void:
	if _phase != Phase.IDLE:
		return
	_bet_type = t
	_selected = selected
	_sync_pad_cursor_to_bet(t, selected)
	AudioManager.play_ui_click(-8.0)
	_refresh()

func _select_stake(amount: int) -> void:
	if _phase != Phase.IDLE:
		return
	_stake = amount
	AudioManager.play("casino_coin")
	_refresh()

func _do_roll() -> void:
	if _phase != Phase.IDLE:
		return
	if int(wallet.money) < _stake:
		_flash_msg(wallet.Sheet.line("short") if wallet.practice else _tr("현금이 부족합니다", "Not enough cash"), "#e85d5d")
		return

	if not wallet.authorize(self, _stake, _do_roll):
		return
	_phase = Phase.ROLLING
	if is_instance_valid(_leave_button):
		_leave_button.disabled = true
	wallet.add_money(-float(_stake))
	_pending_dice = DAI_SAI.roll(_rng)
	_roll_elapsed = 0.0
	_roll_tick_elapsed = 0.0
	_msg_lbl.text = _tr("주사위가 굴러갑니다...", "Dice rolling...")
	_msg_lbl.add_theme_color_override("font_color", Color("#e8c45d"))
	AudioManager.play_varied("chip_place")
	AudioManager.play_delayed("dice_cup_shake", 0.08)
	AudioManager.play_delayed_varied("dice_roll", 0.46, -3.0, 0.90, 1.10)
	AudioManager.play_haptic(&"physical_dice_roll")
	set_process(true)
	_refresh()

func _finish_roll() -> void:
	if _phase != Phase.ROLLING:
		return
	_phase = Phase.RESULT
	if is_instance_valid(_leave_button):
		_leave_button.disabled = false
	var multiplier := DAI_SAI.payout_multiplier(_bet_type, _selected, _dice)
	var won := multiplier > 0.0
	var gross := 0
	var net_round := -_stake

	if won:
		gross = int(float(_stake) * (multiplier + 1.0))
		wallet.add_money(float(gross))
		net_round = gross - _stake
		_wins += 1
		AudioManager.play("chip_collect")
		AudioManager.play_casino_result(float(net_round), float(_stake), multiplier >= 24.0)
		_flash_msg(_tr("당첨! %s  +%s", "Win! %s  +%s") % [_dice_label(), wallet.amount(net_round)], "#3de87a")
		_pulse_dice()
	else:
		_losses += 1
		AudioManager.play_casino_result(float(net_round), float(_stake))
		_flash_msg(_tr("패배  %s", "Loss  %s") % _dice_label(), "#e85d5d")
		_shake_dice()

	_rounds += 1
	FloorLights.floor_cue(self, 1.0 if won else 0.25)
	_net += net_round
	_history.push_front({
		"dice": _dice.duplicate(),
		"bet": DAI_SAI.label_for_bet(_bet_type, _selected),
		"win": won,
		"net": net_round,
	})
	if _history.size() > HISTORY_MAX:
		_history.pop_back()

	wallet.add_log(_tr("다이사이 %s %s (%s)", "Dai Sai %s %s (%s)") % [
		DAI_SAI.label_for_bet(_bet_type, _selected),
		"+" + wallet.amount(net_round) if net_round > 0 else "-" + wallet.amount(float(abs(net_round))),
		_dice_label()
	], "money")
	wallet.record_minigame_play("daisai")
	wallet.settle("daisai", _stake, net_round)

	_refresh()
	get_tree().create_timer(2.2).timeout.connect(func():
		if is_instance_valid(self) and visible and _phase == Phase.RESULT:
			_phase = Phase.IDLE
			_refresh()
	)

func _build_ui() -> void:
	var bg_img := TextureRect.new()
	bg_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_img.texture = CASINO_BG_TEX
	FloorLights.light_floor(self, bg_img, Color(UIStyle.C_ACCENT_PURPLE))
	bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_img.modulate = Color(0.95, 0.90, 0.85, 1.0)
	bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_img)

	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.02, 0.015, 0.035, 0.60)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.set_anchor_and_offset(SIDE_LEFT, 0.025, 0.0)
	root.set_anchor_and_offset(SIDE_TOP, 0.025, 0.0)
	root.set_anchor_and_offset(SIDE_RIGHT, 0.975, 0.0)
	root.set_anchor_and_offset(SIDE_BOTTOM, 0.975, 0.0)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 58)
	top.add_theme_stylebox_override("panel", _panel_style(Color("#090d16"), Color("#182236"), 0, 0))
	root.add_child(top)

	var top_row := HBoxContainer.new()
	top_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_row.add_theme_constant_override("separation", 14)
	top.add_child(top_row)

	_hud_lbl = Readout.strip(top_row)

	var rules_btn := _make_button(_tr("규칙", "Rules"), "#171a25", "#8a6cff", 82, 38)
	rules_btn.pressed.connect(func(): TutorialOverlay.force_show("daisai", self))
	top_row.add_child(rules_btn)

	var exit_btn := _make_button(_tr("나가기", "Exit"), "#2a151a", "#e85d5d", 98, 38)
	_leave_button = exit_btn
	exit_btn.pressed.connect(_on_exit)
	top_row.add_child(exit_btn)

	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right"]:
		body_margin.add_theme_constant_override(side, 28)
	body_margin.add_theme_constant_override("margin_top", 6)
	body_margin.add_theme_constant_override("margin_bottom", 6)
	root.add_child(body_margin)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_child(center)

	var table_panel := PanelContainer.new()
	table_panel.custom_minimum_size = Vector2(1120, 650)
	table_panel.add_theme_stylebox_override("panel", _panel_style(Color("#0c261d"), Color("#c49a38"), 2, 14))
	center.add_child(table_panel)

	var table_margin := MarginContainer.new()
	for side in ["margin_left", "margin_right"]:
		table_margin.add_theme_constant_override(side, 18)
	for side in ["margin_top", "margin_bottom"]:
		table_margin.add_theme_constant_override(side, 4)
	table_panel.add_child(table_margin)

	var table := VBoxContainer.new()
	table.add_theme_constant_override("separation", 2)
	table_margin.add_child(table)

	var title := Label.new()
	title.text = _tr("다이사이", "Dai Sai")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("#f2c45f"))
	_f(title, true)
	table.add_child(title)

	var stage_row := HBoxContainer.new()
	stage_row.add_theme_constant_override("separation", 16)
	table.add_child(stage_row)

	var dice_panel := PanelContainer.new()
	dice_panel.custom_minimum_size = Vector2(520, 164)
	dice_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_panel.add_theme_stylebox_override("panel", _panel_style(Color("#101722"), Color("#3d4d64"), 1, 10))
	stage_row.add_child(dice_panel)

	var dice_v := VBoxContainer.new()
	dice_v.add_theme_constant_override("separation", 6)
	var dice_margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		dice_margin.add_theme_constant_override(side, 6)
	dice_margin.add_child(dice_v)
	dice_panel.add_child(dice_margin)

	_dice_ctrl = Control.new()
	_dice_ctrl.custom_minimum_size = Vector2(480, 120)
	_dice_ctrl.draw.connect(_draw_dice)
	dice_v.add_child(_dice_ctrl)

	_bet_info_lbl = Readout.strip(dice_v)
	UIStyle.override_constant(_bet_info_lbl, "separation", 8)

	var info_panel := PanelContainer.new()
	info_panel.custom_minimum_size = Vector2(520, 164)
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.add_theme_stylebox_override("panel", _panel_style(Color("#17121f"), Color("#5c3f83"), 1, 10))
	stage_row.add_child(info_panel)

	var info_v := VBoxContainer.new()
	info_v.add_theme_constant_override("separation", 4)
	var info_margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		info_margin.add_theme_constant_override(side, 6)
	info_margin.add_child(info_v)
	info_panel.add_child(info_margin)

	_call_ctrl = Control.new()
	_call_ctrl.custom_minimum_size = Vector2(0, 58)
	_call_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_call_ctrl.draw.connect(_draw_call_panel)
	info_v.add_child(_call_ctrl)
	var summary := HBoxContainer.new()
	summary.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	summary.offset_left = 20
	summary.offset_right = -20
	summary.add_theme_constant_override("separation", 12)
	_call_ctrl.add_child(summary)
	var selection := VBoxContainer.new()
	selection.alignment = BoxContainer.ALIGNMENT_CENTER
	selection.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection.add_theme_constant_override("separation", 0)
	summary.add_child(selection)
	selection.add_child(_summary_label(Readout.word("pick"), 16, Readout.MUTED))
	_call_bet = _summary_label("", 19, Color("#f2c45f"), true)
	selection.add_child(_call_bet)
	_call_payout = _summary_label("", 15, Readout.Brand.PAPER)
	summary.add_child(_call_payout)
	_call_chip = Control.new()
	_call_chip.custom_minimum_size.x = 40
	_call_chip.draw.connect(func(): _draw_daisai_chip(_call_chip, _call_chip.size * 0.5, _stake, 34.0))
	summary.add_child(_call_chip)
	_call_amount = _summary_label("", 16, Color("#d8f7dc"), true)
	_call_amount.name = "SelectedStake"
	summary.add_child(_call_amount)

	_msg_lbl = Label.new()
	_msg_lbl.text = _tr("BIG, SMALL 또는 원하는 조합에 베팅하세요.", "Choose BIG, SMALL, or any dice combination.")
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_lbl.add_theme_font_size_override("font_size", 18)
	_msg_lbl.add_theme_color_override("font_color", Color("#d8dbe8"))
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_f(_msg_lbl, true)
	info_v.add_child(_msg_lbl)

	_balance_lbl = Label.new()
	_balance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_balance_lbl.add_theme_font_size_override("font_size", 18)
	_balance_lbl.add_theme_color_override("font_color", Color("#8fe3a2"))
	_f(_balance_lbl)
	info_v.add_child(_balance_lbl)

	_pad_hint_lbl = RichTextLabel.new()
	_pad_hint_lbl.bbcode_enabled = true
	_pad_hint_lbl.scroll_active = false
	_pad_hint_lbl.fit_content = true
	_pad_hint_lbl.visible = false
	_pad_hint_lbl.custom_minimum_size = Vector2(0, 18)
	_pad_hint_lbl.add_theme_font_size_override("normal_font_size", 16)
	_pad_hint_lbl.add_theme_color_override("default_color", Color("#aeb6ca"))
	_f(_pad_hint_lbl, true)
	ControllerHints.table_strip(_pad_hint_lbl)
	table.add_child(_pad_hint_lbl)

	_history_box = HBoxContainer.new()
	_history_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_history_box.add_theme_constant_override("separation", 6)
	_history_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_child(_history_box)

	_add_bet_rows(table)
	_add_stake_and_action_rows(table)

func _add_bet_rows(table: VBoxContainer) -> void:
	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", 8)
	table.add_child(quick)
	quick.add_child(_bet_btn("BIG 11-17\n1:1", DAI_SAI.BET_BIG, -1, "#17313d", "#48b4ff", 154, 48))
	quick.add_child(_bet_btn("SMALL 4-10\n1:1", DAI_SAI.BET_SMALL, -1, "#173d2a", "#57d987", 154, 48))
	quick.add_child(_bet_btn(_tr("홀수\n1:1", "ODD\n1:1"), DAI_SAI.BET_ODD, -1, "#2b213a", "#b78cff", 130, 48))
	quick.add_child(_bet_btn(_tr("짝수\n1:1", "EVEN\n1:1"), DAI_SAI.BET_EVEN, -1, "#2b213a", "#b78cff", 130, 48))
	quick.add_child(_bet_btn("ANY TRIPLE\n24:1", DAI_SAI.BET_ANY_TRIPLE, -1, "#3a1f1f", "#f07f55", 184, 48))

	var single := HBoxContainer.new()
	single.add_theme_constant_override("separation", 6)
	table.add_child(single)
	for face in range(1, 7):
		var f := int(face)
		single.add_child(_bet_btn(_tr("%d 싱글\n1~3:1", "%d Single\n1-3:1") % f, DAI_SAI.BET_SINGLE, f, "#142026", "#75d6ff", 118, 44))

	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 6)
	table.add_child(pair)
	for face in range(1, 7):
		var f := int(face)
		pair.add_child(_bet_btn(_tr("%d%d 페어\n8:1", "%d%d Pair\n8:1") % [f, f], DAI_SAI.BET_PAIR, f, "#171a25", "#d8dbe8", 118, 44))

	var triple := HBoxContainer.new()
	triple.add_theme_constant_override("separation", 6)
	table.add_child(triple)
	for face in range(1, 7):
		var f := int(face)
		triple.add_child(_bet_btn("%d%d%d\n150:1" % [f, f, f], DAI_SAI.BET_SPECIFIC_TRIPLE, f, "#2e1726", "#ff7ac8", 118, 44))

	var totals := GridContainer.new()
	totals.columns = 7
	totals.add_theme_constant_override("h_separation", 6)
	totals.add_theme_constant_override("v_separation", 6)
	table.add_child(totals)
	for total in range(4, 18):
		var t := int(total)
		var pay := int(DAI_SAI.TOTAL_PAYOUTS.get(t, 0.0))
		totals.add_child(_bet_btn(_tr("합계 %d\n%d:1", "Total %d\n%d:1") % [t, pay], DAI_SAI.BET_TOTAL, t, "#1a1825", "#e8c45d", 118, 42))

func _add_stake_and_action_rows(table: VBoxContainer) -> void:
	var stake_row := HBoxContainer.new()
	stake_row.add_theme_constant_override("separation", 8)
	table.add_child(stake_row)

	var stake_label := Label.new()
	stake_label.text = _tr("베팅 단위", "Stake")
	stake_label.custom_minimum_size = Vector2(96, 42)
	stake_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stake_label.add_theme_font_size_override("font_size", 15)
	stake_label.add_theme_color_override("font_color", Color("#aeb6ca"))
	_f(stake_label, true)
	stake_row.add_child(stake_label)

	for amount in STAKE_OPTIONS:
		var a := int(amount)
		var btn := _make_chip_button(a)
		btn.pressed.connect(func(): _select_stake(a))
		_stake_btns.append({"btn": btn, "amount": a})
		stake_row.add_child(btn)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	table.add_child(action_row)
	_roll_btn = _make_button("ROLL", "#142a1c", "#4be37d", 220, 54)
	_roll_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll_btn.add_theme_font_size_override("font_size", 17)
	_roll_btn.pressed.connect(_do_roll)
	action_row.add_child(_roll_btn)

	var reset_btn := _make_button(_tr("기본 베팅", "Default Bet"), "#161a25", "#8a93a8", 160, 54)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.pressed.connect(func(): _reset_default_bet())
	action_row.add_child(reset_btn)

	var close_btn := _make_button(_tr("카지노 허브로", "Casino Hub"), "#2a151a", "#e85d5d", 180, 54)
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.pressed.connect(_on_exit)
	action_row.add_child(close_btn)

func _bet_btn(text: String, t: int, selected: int, bg_hex: String, accent_hex: String, w: int, h: int) -> Button:
	# Set the play on the left and align odds on the right across the felt.
	var caption := text.get_slice("\n", 0)
	var btn := _make_button(caption, bg_hex, accent_hex, w, h)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var odds := UIStyle.make_label(text.get_slice("\n", 1), 16, Readout.MUTED.to_html(), false, HORIZONTAL_ALIGNMENT_RIGHT)
	odds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	odds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	odds.offset_right = -10
	odds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.add_child(odds)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 18)
	btn.pressed.connect(func(): _select_bet(t, selected))
	_bet_btns.append({
		"btn": btn, "label": caption, "odds": odds,
		"type": t,
		"selected": selected,
		"bg": bg_hex,
		"accent": accent_hex,
	})
	return btn

func _make_chip_button(amount: int) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(150, 42)
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.text = wallet.compact(amount)
	btn.icon = CHIP_TEX_BY_STAKE.get(amount, null)
	btn.expand_icon = true
	btn.add_theme_font_size_override("font_size", 16)
	_f(btn, true)
	return btn

func _make_button(text: String, bg_hex: String, accent_hex: String, w: int, h: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(w, h)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 16)
	_apply_button_style(btn, bg_hex, accent_hex, false)
	btn.add_theme_color_override("font_color", Color("#eef2ff"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_f(btn, true)
	return btn

func _apply_button_style(btn: Button, bg_hex: String, accent_hex: String, selected: bool, pad_cursor: bool = false) -> void:
	var base := Color.html(bg_hex)
	var accent := Color.html(accent_hex)
	var sb := StyleBoxFlat.new()
	sb.bg_color = base.lerp(accent, 0.22) if selected else base.lerp(Color("#202029"), 0.32)
	if pad_cursor:
		sb.bg_color = sb.bg_color.lightened(0.08)
		sb.border_color = Readout.Brand.PAPER
		sb.set_border_width_all(3)
	else:
		sb.border_color = Readout.Brand.GOLD if selected else accent.lerp(Color("#45444a"), 0.78)
		sb.set_border_width_all(2 if selected else 1)
	if btn.alignment == HORIZONTAL_ALIGNMENT_LEFT:
		sb.content_margin_left = 10
		if selected:
			sb.bg_color = Readout.Brand.GOLD
		if pad_cursor:
			sb.border_color = Color.WHITE
	sb.set_corner_radius_all(7)
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	var hover := sb.duplicate()
	hover.bg_color = sb.bg_color.lightened(0.12)
	var pressed := sb.duplicate()
	pressed.bg_color = sb.bg_color.darkened(0.10)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", sb)

func _panel_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _alpha(hex: String, a: float) -> Color:
	var c := Color(hex)
	c.a = a
	return c

func _refresh() -> void:
	if _hud_lbl:
		Readout.table(_hud_lbl, _net, [[Readout.word("round"), str(_rounds), Readout.Brand.PAPER],
			["W", str(_wins), Readout.GAIN], ["L", str(_losses), Readout.LOSS]], wallet)
	if _balance_lbl:
		_balance_lbl.text = (wallet.Sheet.line("chips") if wallet.practice else _tr("현재 현금 %s", "Current cash %s")) % wallet.amount(float(wallet.money))
		UIStyle.override_color(_balance_lbl, "font_color", Readout.cash_color(wallet.money))
	if _bet_info_lbl:
		Readout.metrics(_bet_info_lbl, [[Readout.word("pick"), DAI_SAI.label_for_bet(_bet_type, _selected), Readout.Brand.PAPER],
			[Readout.word("stake"), wallet.amount(_stake), Readout.Brand.GOLD],
			[Readout.word("result"), _dice_label() if _phase != Phase.ROLLING and _rounds > 0 else "—", Readout.COOL]])
	if _roll_btn:
		_roll_btn.disabled = _phase != Phase.IDLE
		_roll_btn.text = "ROLLING..." if _phase == Phase.ROLLING else _tr("[%s] %s 걸고 굴림", "[%s] Wager %s and roll") % [
			DAI_SAI.label_for_bet(_bet_type, _selected), wallet.amount(_stake)]
	_update_bet_buttons()
	_update_stake_buttons()
	_refresh_pad_hint()
	_refresh_history()
	if is_instance_valid(_dice_ctrl):
		_dice_ctrl.queue_redraw()
	if is_instance_valid(_call_ctrl):
		_call_bet.text = DAI_SAI.label_for_bet(_bet_type, _selected)
		_call_payout.text = _payout_text()
		_call_amount.text = wallet.amount(_stake)
		_call_chip.queue_redraw()

func _draw_call_panel() -> void:
	if not is_instance_valid(_call_ctrl):
		return
	var sz := _call_ctrl.size
	if sz.x <= 8.0 or sz.y <= 8.0:
		return
	var rect := Rect2(Vector2(6, 4), sz - Vector2(12, 8))
	_call_ctrl.draw_rect(Rect2(rect.position + Vector2(0, 4), rect.size), Color(0, 0, 0, 0.28), true)
	_call_ctrl.draw_rect(rect, Color("#07120f"), true)
	_call_ctrl.draw_rect(rect, Color("#2fc776"), false, 1.2)

func _summary_label(value: String, font_size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_f(label, bold)
	return label

func _payout_text() -> String:
	match _bet_type:
		DAI_SAI.BET_BIG, DAI_SAI.BET_SMALL, DAI_SAI.BET_ODD, DAI_SAI.BET_EVEN:
			return "PAYS 1:1"
		DAI_SAI.BET_SINGLE:
			return "PAYS 1~3:1"
		DAI_SAI.BET_PAIR:
			return "PAYS 8:1"
		DAI_SAI.BET_ANY_TRIPLE:
			return "PAYS 24:1"
		DAI_SAI.BET_SPECIFIC_TRIPLE:
			return "PAYS 150:1"
		DAI_SAI.BET_TOTAL:
			return "PAYS %d:1" % int(DAI_SAI.TOTAL_PAYOUTS.get(_selected, 0.0))
	return "SELECT BET"

func _chip_color(stake: int) -> Color:
	match stake:
		10_000:
			return Color("#d33a35")
		50_000:
			return Color("#2f65d9")
		100_000:
			return Color("#23a66f")
		500_000:
			return Color("#7a4fd9")
		1_000_000:
			return Color("#d9a12f")
		_:
			return Color("#d33a35")

func _draw_daisai_chip(ctrl: Control, center: Vector2, stake: int, size: float) -> void:
	var raw_tex = CHIP_TEX_BY_STAKE.get(stake, null)
	if raw_tex is Texture2D:
		var tex := raw_tex as Texture2D
		for i in range(3):
			var pos := center + Vector2(float(i) * 2.0, -float(i) * 3.0) - Vector2(size * 0.5, size * 0.5)
			ctrl.draw_texture_rect(tex, Rect2(pos + Vector2(0, 2), Vector2(size, size)), false, Color(0, 0, 0, 0.20))
			ctrl.draw_texture_rect(tex, Rect2(pos, Vector2(size, size)), false)
		return
	var col := _chip_color(stake)
	for i in range(3):
		var p := center + Vector2(float(i) * 2.0, -float(i) * 3.0)
		ctrl.draw_circle(p + Vector2(0, 2), size * 0.34, Color(0, 0, 0, 0.30))
		ctrl.draw_circle(p, size * 0.34, col)
		ctrl.draw_arc(p, size * 0.24, 0.0, TAU, 24, Color("#f7f2df"), 2.0)
		ctrl.draw_circle(p, size * 0.13, col.darkened(0.20))

func _update_bet_buttons() -> void:
	var cursor := _pad_current_bet()
	var show_cursor := _phase == Phase.IDLE and _should_show_pad_cursor()
	for entry in _bet_btns:
		var btn := entry["btn"] as Button
		var selected := int(entry["type"]) == _bet_type and int(entry["selected"]) == _selected
		btn.text = ("✓ " if selected else "") + str(entry["label"])
		var pad_cursor := show_cursor \
				and int(entry["type"]) == int(cursor.get("type", -999)) \
				and int(entry["selected"]) == int(cursor.get("selected", -999))
		_apply_button_style(btn, str(entry["bg"]), str(entry["accent"]), selected, pad_cursor)
		var ink := Readout.Brand.INK if selected else Color.WHITE
		UIStyle.override_color(btn, "font_color", ink)
		UIStyle.override_color(btn, "font_hover_color", ink)
		UIStyle.override_color(btn, "font_pressed_color", ink)
		UIStyle.override_color(entry["odds"], "font_color", ink if selected else Readout.MUTED)

func _update_stake_buttons() -> void:
	for entry in _stake_btns:
		var btn := entry["btn"] as Button
		btn.visible = not wallet.practice or entry.amount <= wallet.Book.OPENING_LIMIT
		btn.text = wallet.compact(entry.amount)
		var selected := int(entry["amount"]) == _stake
		_apply_button_style(btn, "#111827", "#4be37d" if selected else "#4a5568", selected)

func _refresh_pad_hint() -> void:
	if not is_instance_valid(_pad_hint_lbl):
		return
	var show_hint := _should_show_pad_cursor()
	_pad_hint_lbl.visible = show_hint
	if not show_hint:
		return
	if _phase != Phase.IDLE:
		_pad_hint_lbl.text = ControllerHints.legend(("[%s] " % ControllerHints.south() + _tr("다음 라운드", "Next Round")) if _phase == Phase.RESULT else _tr("주사위가 굴러갑니다...", "Dice rolling..."))
		return
	_pad_hint_lbl.text = ControllerHints.legend(_tr(
		"[b]%s[/b] · %s  [%s/%s] 모드  [%s] 선택/굴림  [%s/%s] 칩 −/+  [%s] 칩 +  [%s] 규칙  [%s] 뒤로",
		"[b]%s[/b] · %s  [%s/%s] Mode  [%s] Select/Roll  [%s/%s] Stake −/+  [%s] Stake +  [%s] Rules  [%s] Back"
	) % [
		_pad_mode_label(),
		_pad_current_bet_label(),
		ControllerHints.shoulder_l(),
		ControllerHints.shoulder_r(),
		ControllerHints.south(),
		ControllerHints.trigger_l(),
		ControllerHints.trigger_r(),
		ControllerHints.west(),
		ControllerHints.north(),
		ControllerHints.east(),
	])
	if _phase == Phase.IDLE:
		var bet := _pad_current_bet()
		if _bet_type == int(bet.type) and _selected == int(bet.selected):
			_pad_hint_lbl.text = ControllerHints.legend(_tr("[%s] %s 걸고 굴림", "[%s] Wager %s and roll") % [
				ControllerHints.south(), wallet.amount(_stake)] + "  ·  " + _pad_hint_lbl.text)


func _refresh_history() -> void:
	if not is_instance_valid(_history_box):
		return
	for child in _history_box.get_children():
		child.queue_free()
	if _history.is_empty():
		var empty := Label.new()
		empty.text = _tr("최근 결과 없음", "No recent results")
		empty.add_theme_font_size_override("font_size", 15)
		empty.add_theme_color_override("font_color", Color("#6f7788"))
		_f(empty)
		_history_box.add_child(empty)
		return
	for item in _history:
		var lbl := Label.new()
		var dice_arr: Array = item.get("dice", [])
		lbl.text = "%d-%d-%d" % [int(dice_arr[0]), int(dice_arr[1]), int(dice_arr[2])] if dice_arr.size() >= 3 else "---"
		lbl.custom_minimum_size = Vector2(70, 28)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color("#3de87a") if bool(item.get("win", false)) else Color("#e85d5d"))
		lbl.add_theme_stylebox_override("normal", _panel_style(Color("#0d1118"), Color("#2b3448"), 1, 5))
		_f(lbl, true)
		_history_box.add_child(lbl)

func _draw_dice() -> void:
	if not is_instance_valid(_dice_ctrl):
		return
	var dice_size := 70.0
	var gap := 18.0
	var total_w := dice_size * 3.0 + gap * 2.0
	var layout_w := 112.0 + total_w
	var start_x := (_dice_ctrl.size.x - layout_w) * 0.5
	var cup_center := Vector2(start_x + 50.0, _dice_ctrl.size.y * 0.5 + 4.0)
	var x := start_x + 112.0
	var y := (_dice_ctrl.size.y - dice_size) * 0.5 - 2
	var tray_rect := Rect2(Vector2(start_x - 20.0, y - 20.0), Vector2(layout_w + 44.0, dice_size + 40.0))
	_dice_ctrl.draw_rect(Rect2(tray_rect.position + Vector2(0.0, 7.0), tray_rect.size), Color(0, 0, 0, 0.35), true)
	_dice_ctrl.draw_rect(tray_rect, Color("#07110f"), true)
	_dice_ctrl.draw_rect(tray_rect, Color("#c49a38"), false, 2.0)
	_dice_ctrl.draw_string(_font if _font else ThemeDB.fallback_font,
		tray_rect.position + Vector2(16, tray_rect.size.y - 10), "SHAKER",
		HORIZONTAL_ALIGNMENT_LEFT, 80, 9, Color(1, 1, 1, 0.28))

	var dome_center := tray_rect.get_center()
	_dice_ctrl.draw_set_transform(dome_center, 0.0, Vector2(1.75, 0.72))
	_dice_ctrl.draw_circle(Vector2.ZERO, 74.0, Color(0.78, 0.92, 1.0, 0.10))
	_dice_ctrl.draw_arc(Vector2.ZERO, 74.0, PI * 1.06, PI * 1.94, 48, Color(0.95, 1.0, 1.0, 0.32), 2.0)
	_dice_ctrl.draw_arc(Vector2.ZERO, 53.0, PI * 1.12, PI * 1.70, 32, Color(1.0, 1.0, 1.0, 0.20), 2.0)
	_dice_ctrl.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var animate_roll := _phase == Phase.ROLLING and not bool(SaveManager.get_setting("reduce_motion", false))
	_draw_dice_cup(cup_center, animate_roll)
	if animate_roll:
		_draw_roll_motion(Vector2(x + total_w * 0.5, y + dice_size * 0.5), total_w)

	for i in range(3):
		var pivot := Vector2(x + i * (dice_size + gap), y) + Vector2.ONE * dice_size * 0.5
		var phase := _roll_elapsed * (15.0 + i) + i * 2.0
		var roll := (1.0 - clampf(_roll_elapsed / ROLL_DURATION, 0, 1)) if animate_roll else 0.0
		pivot.y -= 10.0 * absf(sin(phase)) * roll
		_dice_ctrl.draw_set_transform(pivot, 0.24 * sin(phase) * roll)
		_draw_single_die(-Vector2.ONE * dice_size * 0.5, dice_size, int(_dice[i]))
	_dice_ctrl.draw_set_transform(Vector2.ZERO)

func _draw_dice_cup(center: Vector2, rolling: bool) -> void:
	var wobble := sin(_roll_elapsed * 46.0) if rolling else 0.0
	var lift := cos(_roll_elapsed * 38.0) if rolling else 0.0
	var rot := (-0.18 + wobble * 0.075) if rolling else -0.06
	var draw_center := center + Vector2(wobble * 4.5, lift * 2.0)
	_dice_ctrl.draw_set_transform(draw_center, rot, Vector2.ONE)
	var body := PackedVector2Array([
		Vector2(-30, -28),
		Vector2(30, -28),
		Vector2(23, 32),
		Vector2(-23, 32),
	])
	_dice_ctrl.draw_polygon(body, PackedColorArray([Color("#40101b")]))
	_dice_ctrl.draw_polygon(PackedVector2Array([
		Vector2(-24, -20),
		Vector2(24, -20),
		Vector2(19, 24),
		Vector2(-19, 24),
	]), PackedColorArray([Color("#8b2035")]))
	_dice_ctrl.draw_rect(Rect2(Vector2(-28, 22), Vector2(56, 10)), Color("#221014"), true)
	_dice_ctrl.draw_line(Vector2(-25, -10), Vector2(20, -18), Color(1, 1, 1, 0.20), 2.0)
	_dice_ctrl.draw_line(Vector2(-18, 4), Vector2(16, -2), Color(0, 0, 0, 0.20), 2.0)
	_dice_ctrl.draw_set_transform(draw_center + Vector2(0, -29), rot, Vector2(1.0, 0.32))
	_dice_ctrl.draw_circle(Vector2.ZERO, 31.0, Color("#160910"))
	_dice_ctrl.draw_arc(Vector2.ZERO, 31.0, 0.0, TAU, 40, Color("#c49a38"), 2.0)
	_dice_ctrl.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_roll_motion(center: Vector2, width: float) -> void:
	for i in range(6):
		var off := float(i) * 18.0 - 54.0
		var alpha := 0.18 - float(i % 3) * 0.03
		_dice_ctrl.draw_line(center + Vector2(-width * 0.35 + off, -22.0),
			center + Vector2(width * 0.12 + off, -32.0), Color(1, 1, 1, alpha), 2.0)
		_dice_ctrl.draw_line(center + Vector2(-width * 0.20 + off, 28.0),
			center + Vector2(width * 0.20 + off, 17.0), _alpha("#f2c45f", alpha), 2.0)

func _draw_single_die(pos: Vector2, size: float, value: int) -> void:
	var rect := Rect2(pos, Vector2(size, size))
	var bevel := UIStyle.panel_style(Readout.Brand.PAPER_HEX, UIStyle.C_TEXT_SECONDARY, 11)
	bevel.shadow_color = Color(0, 0, 0, 0.46)
	bevel.shadow_size = 6
	bevel.shadow_offset = Vector2(2, 5)
	_dice_ctrl.draw_style_box(bevel, Rect2(pos + Vector2(0, 5), rect.size))
	bevel.bg_color = Color("#f2f4f8")
	bevel.border_color = Color.WHITE
	bevel.shadow_size = 0
	_dice_ctrl.draw_style_box(bevel, rect)
	var pip_color := Color(UIStyle.C_ACCENT_RED).darkened(0.20) if value == 1 else Color("#101722")
	var r := size * (0.115 if value == 1 else 0.073)
	var p := {
		"tl": pos + Vector2(size * 0.28, size * 0.28),
		"tr": pos + Vector2(size * 0.72, size * 0.28),
		"ml": pos + Vector2(size * 0.28, size * 0.50),
		"mr": pos + Vector2(size * 0.72, size * 0.50),
		"bl": pos + Vector2(size * 0.28, size * 0.72),
		"br": pos + Vector2(size * 0.72, size * 0.72),
		"c": pos + Vector2(size * 0.50, size * 0.50),
	}
	var keys: Array = []
	match value:
		1:
			keys = ["c"]
		2:
			keys = ["tl", "br"]
		3:
			keys = ["tl", "c", "br"]
		4:
			keys = ["tl", "tr", "bl", "br"]
		5:
			keys = ["tl", "tr", "c", "bl", "br"]
		6:
			keys = ["tl", "tr", "ml", "mr", "bl", "br"]
	for k in keys:
		_dice_ctrl.draw_circle(p[k] + Vector2(0, 1.5), r + 0.8, Color.WHITE, true, -1, true)
		_dice_ctrl.draw_circle(p[k], r, pip_color, true, -1, true)
		_dice_ctrl.draw_arc(p[k], r - 1.0, PI, TAU, 14, Color(0, 0, 0, 0.44), 2.0, true)

func _dice_label() -> String:
	return _tr("%d-%d-%d / 합계 %d", "%d-%d-%d / Total %d") % [int(_dice[0]), int(_dice[1]), int(_dice[2]), DAI_SAI.total(_dice)]

func _flash_msg(text: String, color_hex: String) -> void:
	if not _msg_lbl:
		return
	_msg_lbl.text = text
	_msg_lbl.add_theme_color_override("font_color", Color.html(color_hex))

func _pulse_dice() -> void:
	if not is_instance_valid(_dice_ctrl) or bool(SaveManager.get_setting("reduce_motion", false)):
		return
	var tw := create_tween()
	tw.tween_property(_dice_ctrl, "scale", Vector2(1.06, 1.06), 0.12)
	tw.tween_property(_dice_ctrl, "scale", Vector2.ONE, 0.16)

func _shake_dice() -> void:
	if not is_instance_valid(_dice_ctrl) or bool(SaveManager.get_setting("reduce_motion", false)):
		return
	var base := _dice_ctrl.position
	var tw := create_tween()
	for i in range(5):
		var offset := Vector2(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-3.0, 3.0))
		tw.tween_property(_dice_ctrl, "position", base + offset, 0.035)
	tw.tween_property(_dice_ctrl, "position", base, 0.05)
