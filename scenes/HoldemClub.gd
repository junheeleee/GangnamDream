extends Control
const Risk := preload("res://systems/CasinoRisk.gd")
const Room := preload("res://scenes/ui/CasinoSheet.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## HoldemClub — 지하 홀덤 클럽 시각 레이어.
## TexasHoldem 모델(순수 수학) 위에 UI+게임 흐름 구현.
## MainGame이 entered_network 플래그 확인 후 overlay로 붙이고 open()으로 표시.

signal closed

const TH := preload("res://systems/TexasHoldem.gd")
const CARD_BACK_TEX := preload("res://assets/ui/card_back.png")
const CARD_FRONT_TEX := preload("res://assets/ui/card_front_base.svg")

const SMALL_BLIND := 5_000
const BIG_BLIND   := 10_000

func _small_blind() -> int:
	return SMALL_BLIND * _blind_scale

func _big_blind() -> int:
	return BIG_BLIND * _blind_scale

const VALID_BUYINS := [50_000, 100_000, 200_000, 500_000]
const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")
const STAKE_LADDER := preload("res://systems/GambleStakeLadder.gd")
const REGULARS := preload("res://systems/HoldemRegulars.gd")
## This session's buy-ins and blind scale: fixed, or in a full run the stake
## ladder's tier fixed at open (ORDER-840 G1).
var _session_buyins: Array = VALID_BUYINS.duplicate()
var _blind_scale: int = 1
var _tables := {}
var _armed_buyin := 0
const LIFE := preload("res://systems/CareerLife.gd")
## ORDER-840 G2: the two regulars at this visit's table (full run only).
var _seated: Array = []
var _tell_rng := RandomNumberGenerator.new()
var _debt_scene_open := false
var _debt_choice_idx := 1
var _visit_recorded := false
var _debt_after := ""
var _faces: Texture2D
var _pushed := false
var _river_push := false
var _player_all_in := false
var _turn_read := ""
var _reduced := false

enum Phase { SETUP, PREFLOP, FLOP, TURN, RIVER, SHOWDOWN, RESULT }

var _phase: int = Phase.SETUP
var _deck: Array = []
var _community: Array = []        # 공개된 커뮤니티 카드 0~5
var _hole: Array = []             # 플레이어 홀 카드 2장
var _opp: Array = [               # AI 상대 2명
	{"name_id": 0, "hole": [], "folded": false, "stack": 0, "aggression": 0.25},
	{"name_id": 1, "hole": [], "folded": false, "stack": 0, "aggression": 0.72},
]
var _pot: int = 0
var _player_stack: int = 0
var _player_bet: int = 0          # 이번 베팅 라운드에 낸 금액
var _opp_bets: Array = [0, 0]
var _max_bet: int = 0             # 이번 라운드 최고 베팅
var _player_folded: bool = false
var _buy_in: int = 100_000
var _net_session: int = 0         # 이번 방문 누적 수익
var _hands_played: int = 0
var _entry_balance: float = 0.0
var _button := 0
var _committed: Array[int] = [0, 0, 0]
var _last_full_raise := 0
var _acted_at := {}
var _winning_seats: Array[int] = []
var _turn_order: Array = [0, 1, 2]  # 0=플레이어, 1,2=AI
var _action_idx: int = 0          # turn_order 내 현재 차례
var _rng := RandomNumberGenerator.new()
var _pad_navigation_active: bool = false
var _pad_action_idx: int = 0
var _pad_action_signature: String = ""
var _round_pending: Array[int] = []  # 블라인드는 행동이 아니며 매 라운드 응답을 기다린다.
# 핸드 히스토리 (최근 8핸드)
var _hand_history: Array = []     # [{won, net, hand_rank, desc}]
var _session_won: int = 0
var _session_lost: int = 0
var _custom_raise_amount: int = 0  # 커스텀 레이즈 입력값 (0이면 미입력)
var _forced_chips := 0
var _risk_started := false
var _hand_start_stack: int = 0    # 이번 손 블라인드 차감 전 보유 칩
# UI 노드
var _header_lbl: RichTextLabel
var _community_row: HBoxContainer
var _hole_row: HBoxContainer
var _opp_rows: Array = []
var _opp_card_rows: Array = []
var _table_surface: Control
var _msg_lbl: RichTextLabel
var _action_panel: Control
var _stack_lbl: Label
var _flash_layer: ColorRect
var _winning_five: Array = []
var _last_winner_idx: int = -99   # -99=미정, -1=플레이어, 0/1=AI
var _last_phase_banner := ""
var _showdown_title := ""
var _showdown_detail := ""
var _showdown_net: int = 0
var _font: Font
var _font_bold: Font

func _ready() -> void:
	_rng.randomize()
	_load_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # 오프셋까지 0 — 루트 0x0 collapse 방지
	_build_ui()
	visible = false

func _load_fonts() -> void:
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()

func _f(n: Control, bold := false) -> void:
	var ft = _font_bold if bold else _font
	if ft and n:
		n.add_theme_font_override("font", ft)
		if n is RichTextLabel:
			n.add_theme_font_override("normal_font", ft)
			n.add_theme_font_override("bold_font", _font_bold if _font_bold else ft)

func _tr(ko: String, en: String) -> String:
	return LocaleManager.ui(ko, en)

func _opp_name(idx: int) -> String:
	if idx < 0 or idx >= _opp.size():
		return "?"
	var o: Dictionary = _opp[idx]
	if str(o.get("regular_id", "")) != "":
		return REGULARS.display_name(str(o["regular_id"]))
	match int(o.get("name_id", idx)):
		0:
			return _tr("조용한 남자", "Quiet Man")
		1:
			return _tr("소란스러운 여자", "Loud Woman")
	return "?"

func _player_display_name() -> String:
	return LocaleManager.localize_player_name(GameState.player_name)

# ── 진입 ──────────────────────────────────────────────────────────
## ORDER-840 G1: fix this visit's buy-ins and blinds before the session opens.
func _apply_stake_ladder() -> void:
	_session_buyins = VALID_BUYINS.duplicate()
	_blind_scale = 1
	_tables.clear()
	_armed_buyin = 0
	if FULL_STORY_FLOW.is_full_run():
		_tables = STAKE_LADDER.holdem_tables(GameState.flags, int(GameState.turn), float(GameState.money))
		if not _tables.is_empty():
			_session_buyins = _tables.keys()
			_session_buyins.sort()
			_blind_scale = STAKE_LADDER.holdem_blind_scale(GameState.flags, int(GameState.turn), float(GameState.money))
	if not _session_buyins.has(_buy_in):
		_buy_in = int(_session_buyins[0])

func _open_session() -> void:
	_risk_started = false
	_reduced = bool(SaveManager.get_setting("reduce_motion", SaveManager.get_setting("reduced_motion", false)))
	_session_won = 0
	_session_lost = 0
	_hand_history.clear()
	_winning_seats.clear()
	_net_session = 0
	_hands_played = 0
	_entry_balance = GameState.money
	_pad_navigation_active = false
	_pad_action_idx = 0
	_pad_action_signature = ""
	# 마스터리에 따라 AI 공격성 강화 (베테랑 플레이어 = 더 어려운 상대)
	var mastery: int = MetaProgression.get_mastery("holdem")
	if mastery >= 1:
		_opp[0]["aggression"] = 0.40  # 숙련: 조용한 남자가 더 과감해짐
	if mastery >= 2:
		_opp[1]["aggression"] = 0.85  # 고급: 소란스러운 여자 최대 공격성
	if mastery >= 3:
		_opp[0]["aggression"] = 0.55  # 마스터: 둘 다 강해짐
	visible = true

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
	var pad_navigation_event := (major_direction != 0 and _phase == Phase.SETUP) \
			or event.is_action_pressed("gd_tab_prev") \
			or event.is_action_pressed("gd_tab_next") \
			or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("ui_cancel") \
			or ControllerHints.secondary_pressed(event) \
			or ControllerHints.details_pressed(event)
	if pad_navigation_event:
		_pad_navigation_active = true

	if _debt_scene_open:
		if _debt_scene_input(event, major_direction):
			get_viewport().set_input_as_handled()
		return
	var handled := false
	if major_direction != 0:
		if _phase == Phase.SETUP:
			handled = _pad_cycle_buyin(major_direction)
		else:
			handled = true
	else:
		match _phase:
			Phase.SETUP:
				if event.is_action_pressed("ui_left"):
					handled = _pad_cycle_buyin(-1)
				elif event.is_action_pressed("ui_right") or ControllerHints.secondary_pressed(event):
					handled = _pad_cycle_buyin(1)
				elif event.is_action_pressed("ui_accept"):
					handled = _pad_start_buyin()
				elif event.is_action_pressed("ui_cancel"):
					handled = _pad_leave()
				elif ControllerHints.details_pressed(event):
					handled = _pad_show_rules()
			Phase.PREFLOP, Phase.FLOP, Phase.TURN, Phase.RIVER:
				if _is_player_action_waiting():
					if event.is_action_pressed("gd_tab_prev") or event.is_action_pressed("ui_left"):
						handled = _pad_move_action(-1)
					elif event.is_action_pressed("gd_tab_next") or event.is_action_pressed("ui_right") or ControllerHints.secondary_pressed(event):
						handled = _pad_move_action(1)
					elif event.is_action_pressed("ui_accept"):
						handled = _pad_accept_action()
					elif event.is_action_pressed("ui_cancel"):
						handled = _pad_leave_mid()
					elif ControllerHints.details_pressed(event):
						handled = _pad_show_rules()
				elif event.is_action_pressed("ui_cancel"):
					handled = _pad_leave_mid()
			Phase.SHOWDOWN:
				if event.is_action_pressed("ui_accept"):
					handled = _pad_next_hand()
				elif event.is_action_pressed("ui_cancel"):
					handled = _pad_leave_mid()
				elif ControllerHints.details_pressed(event):
					handled = _pad_show_rules()
			Phase.RESULT:
				if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
					handled = _pad_leave()
				elif ControllerHints.details_pressed(event):
					handled = _pad_show_rules()

	if handled:
		get_viewport().set_input_as_handled()

func _should_show_pad_cursor() -> bool:
	return _pad_navigation_active or ControllerHints.is_pad_active()

func _pad_cycle_buyin(direction: int) -> bool:
	var affordable := _affordable_buyins()
	if affordable.is_empty():
		_flash_message(_tr("바이인할 현금이 부족합니다.", "Not enough cash for a buy-in."))
		return true
	var idx := affordable.find(_buy_in)
	if idx < 0:
		idx = 0
	var next_idx := clampi(idx + direction, 0, affordable.size() - 1)
	if next_idx == idx:
		return true
	_armed_buyin = 0
	_buy_in = int(affordable[next_idx])
	AudioManager.play("casino_coin")
	_show_buyin_screen()
	return true

func _pad_start_buyin() -> bool:
	_sync_buyin_to_affordable()
	if GameState.money < float(_buy_in):
		_flash_message(_tr("바이인할 현금이 부족합니다.", "Not enough cash for a buy-in."))
		return true
	_start_hand()
	return true

func _pad_move_action(direction: int) -> bool:
	var actions := _player_pad_actions()
	if actions.is_empty():
		return true
	_pad_action_idx = int(posmod(_pad_action_idx + direction, actions.size()))
	_render_table()
	_show_player_actions()
	return true

func _pad_accept_action() -> bool:
	var actions := _player_pad_actions()
	if actions.is_empty():
		return true
	_sync_pad_action_idx(actions)
	var action: Dictionary = actions[_pad_action_idx]
	_player_action(str(action.get("id", "")), int(action.get("amount", 0)))
	return true

func _pad_next_hand() -> bool:
	_start_hand()
	return true

func _pad_leave_mid() -> bool:
	_leave_mid()
	return true

func _pad_leave() -> bool:
	_leave()
	return true

func _pad_show_rules() -> bool:
	AudioManager.play_ui_open()
	TutorialOverlay.force_show("holdem", self)
	return true

func _show_buyin_screen() -> void:
	_phase = Phase.SETUP
	_sync_buyin_to_affordable()
	_clear_content()
	var vb := _content_vbox()

	var title := Label.new()
	title.text = _tr("지하 홀덤 클럽", "Underground Hold'em Club")
	if not _seated.is_empty():
		title.text = REGULARS.word("station") + "    /    " + title.text
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#f0b429"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(title, true)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = _tr("No-Limit Texas Hold'em  ·  5,000 / 10,000 블라인드", "No-Limit Texas Hold'em  ·  5,000 / 10,000 blinds")
	if _blind_scale >= 100:
		sub.text = _tr("No-Limit Texas Hold'em  ·  %s / %s 블라인드  ·  초대받은 사람만 앉는 프라이빗 게임",
			"No-Limit Texas Hold'em  ·  %s / %s blinds  ·  A private game, by invitation only") % [
			_fmt(_small_blind()), _fmt(_big_blind())]
	elif _blind_scale != 1:
		sub.text = _tr("No-Limit Texas Hold'em  ·  %s / %s 블라인드  ·  강남 하이스테이크 룸",
			"No-Limit Texas Hold'em  ·  %s / %s blinds  ·  Gangnam high-stakes room") % [
			_fmt(_small_blind()), _fmt(_big_blind())]
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color("#abbcc8"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(sub)
	var limits_bar := HBoxContainer.new()
	limits_bar.add_theme_constant_override("separation", 16)
	vb.add_child(limits_bar)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	limits_bar.add_child(sub)

	var money_lbl := Label.new()
	money_lbl.text = _tr("보유 현금: %s", "Cash: %s") % _fmt(GameState.money)
	money_lbl.add_theme_font_size_override("font_size", 17)
	money_lbl.add_theme_color_override("font_color", Color("#a0c8a0"))
	money_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(money_lbl)
	limits_bar.add_child(money_lbl)

	vb.add_child(_sep())

	if not _seated.is_empty():
		_add_lineup(vb)
	var seated_notes: Array[String] = []
	for rid in _seated:
		for k in REGULARS.tells_known(GameState.flags, str(rid)):
			seated_notes.append(REGULARS.tell_note(str(rid), k))
	if not _seated.is_empty():
		_add_regulars_notebook(vb, seated_notes)

	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.text = _tr("[color=#7a8a9a]• 상대방 2명과 1:1:1 대결\n• 상금은 모두 테이블 위로\n• 언제든 자리를 뜰 수 있습니다[/color]", "[color=#7a8a9a]• Play 1:1:1 against two opponents\n• The prize pool stays on the table\n• You can leave the seat anytime[/color]")
	info.fit_content = true
	info.scroll_active = false
	_f(info)
	vb.add_child(info)
	info.visible = _seated.is_empty()

	var buy_lbl := Label.new()
	if GameState.money >= _buy_in:
		var heading := "" if _armed_buyin == _buy_in else _tr("바이인 금액 선택", "Choose Buy-In") + "   ·   "
		buy_lbl.text = heading + LIFE.line("risk" if _armed_buyin == _buy_in else "seat") % [_fmt(_buy_in), _fmt(floori(GameState.money) - _buy_in)]
	else:
		buy_lbl.text = LIFE.line("minimum") % _fmt(int(_session_buyins[0]))
	buy_lbl.add_theme_font_size_override("font_size", 19)
	buy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buy_lbl.add_theme_color_override("font_color", Color("#ffae84" if _armed_buyin else "#e6dfce"))
	_f(buy_lbl, true)
	vb.add_child(buy_lbl)

	# Keep chip values and limits on the same row, in horizontal pad order.
	var rows := {}
	for bi in _session_buyins:
		var level := int(_tables.get(bi, 1))
		var stakes := LIFE.line("blind") % [_fmt(SMALL_BLIND * level), _fmt(BIG_BLIND * level)]
		if not rows.has(level):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			vb.add_child(row)
			var accent := Readout.Brand.GOLD if level >= 100 else Readout.GAIN
			var limits := UIStyle.make_wrap_label(stakes, 16, accent.to_html() if level > 1 else UIStyle.C_TEXT_SECONDARY, level > 1)
			limits.custom_minimum_size.x = 302
			limits.size_flags_horizontal = Control.SIZE_FILL
			limits.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(limits)
			rows[level] = row
		var btn_row: HBoxContainer = rows[level]
		var can_afford: bool = GameState.money >= float(bi)
		var cloth := Room.cloth(level >= 100).to_html() if level > 1 else "#1a3a2a"
		var b := _make_btn(_fmt(bi), func():
			_buy_in = bi
			_start_hand()
		, cloth if can_afford else "#1a1a1a")
		b.tooltip_text = stakes
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_disabled_color", Color("#898e96"))
		b.disabled = not can_afford
		b.custom_minimum_size = Vector2(100, 48)
		if can_afford and bi == _buy_in and (_should_show_pad_cursor() or _armed_buyin == bi):
			_mark_pad_button(b)
		btn_row.add_child(b)

	vb.add_child(_sep())

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vb.add_child(footer)
	var rules_btn := _make_btn(_tr("게임 규칙 보기", "View Rules"), func(): TutorialOverlay.force_show("holdem", self), "#0a0a1a")
	rules_btn.custom_minimum_size = Vector2(0, 38)
	footer.add_child(rules_btn)

	var leave := _make_btn(_tr("자리를 뜬다", "Leave Seat"), _leave, "#2a1818")
	leave.custom_minimum_size.y = 40
	footer.add_child(leave)
	_add_pad_hint(vb, _buyin_legend)

# ── 핸드 시작 ─────────────────────────────────────────────────────
func _deal_next_hand() -> void:
	_player_stack = _buy_in if _hands_played == 0 else _player_stack
	if _player_stack < _big_blind():
		_show_result_screen()
		return
	_button = _hands_played % 3
	_hands_played += 1
	_committed.fill(0)
	_winning_seats.clear()
	_hand_start_stack = _player_stack
	_pushed = false
	_river_push = false
	_player_all_in = false
	_turn_read = ""
	for o in _opp:
		o.tell = ""
		o.move = ""
		# Computer seats can buy back in between hands, never during a hand.
		if _hands_played == 1 or int(o["stack"]) == 0:
			o["stack"] = _buy_in
		o["folded"] = false
		o["hole"] = []

	_deck = TH.new_deck()
	TH.shuffle(_deck, _rng)
	_community = []
	_hole = []
	var sb := (_button + 1) % 3
	var bb := (_button + 2) % 3
	_turn_order = [_button, sb, bb]
	for pass_index in 2:
		for seat in [sb, bb, _button]:
			if seat == 0:
				_hole.append(_deck.pop_back())
			else:
				_opp[seat - 1]["hole"].append(_deck.pop_back())

	_player_folded = false
	_pot = 0
	_player_bet = 0
	_opp_bets = [0, 0]
	_max_bet = 0
	_winning_five.clear()
	_last_winner_idx = -99
	_showdown_title = ""
	_showdown_detail = ""
	_showdown_net = 0
	_pad_action_idx = 0
	_pad_action_signature = ""
	_reset_round_actions()
	# 포스트 블라인드 (플레이어=SB, opp1=BB)
	_post_blind(sb - 1, _small_blind(), sb == 0)
	_post_blind(bb - 1, _big_blind(), bb == 0)
	_forced_chips = _committed[0]
	_max_bet = _big_blind()
	_phase = Phase.PREFLOP
	_action_idx = 0
	_render_table()
	AudioManager.play_varied("chip_place")
	_play_card_sound_sequence(2, 0.12)
	AudioManager.play_haptic(&"commit_wager")
	_show_table_banner(_phase_banner_label("NEW HAND"), Readout.Brand.GOLD, 0.65)
	_spawn_chip_burst(Color("#f0b429"), Vector2(0.50, 0.47), 6)
	_screen_flash(Readout.Brand.GOLD, 0.10, 0.22)
	# 홀 카드 딜 애니메이션 — 카드 2장 순서대로 scale 팝
	if is_instance_valid(_hole_row):
		var delay := 0.0
		for card in _hole_row.get_children():
			card.scale = Vector2(0.0, 0.0)
			var tw := create_tween()
			tw.tween_interval(delay)
			tw.tween_property(card, "scale", Vector2(1.0, 1.0), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			delay += 0.18
	_process_action_turn()

func _post_blind(who: int, amount: int, is_player: bool) -> void:
	var actual := mini(amount, _player_stack if is_player else _opp[who if not is_player else 0]["stack"])
	if is_player:
		_player_stack -= actual
		_player_bet = actual
	else:
		_opp[who]["stack"] -= actual
		_opp_bets[who] = actual
	_pot += actual
	_committed[0 if is_player else who + 1] += actual
	_max_bet = maxi(_max_bet, actual)

func _affordable_buyins() -> Array:
	var options: Array = []
	for bi in _session_buyins:
		if GameState.money >= float(bi):
			options.append(int(bi))
	return options

func _sync_buyin_to_affordable() -> void:
	var options := _affordable_buyins()
	if options.is_empty():
		return
	if not options.has(_buy_in):
		_buy_in = int(options[0])
	_blind_scale = int(_tables.get(_buy_in, 1))

func _is_player_action_waiting() -> bool:
	if not visible or _action_busy or _phase not in [Phase.PREFLOP, Phase.FLOP, Phase.TURN, Phase.RIVER]:
		return false
	if _player_folded or _player_stack <= 0:
		return false
	if _turn_order.is_empty():
		return false
	var who: int = int(_turn_order[_action_idx % _turn_order.size()])
	return who == 0

func _can_raise(seat: int) -> bool:
	# A short all-in only reopens betting after a full raise in aggregate.
	if _acted_at.has(seat) and _max_bet - int(_acted_at[seat]) < _last_full_raise:
		return false
	for other in 3:
		if other == seat or not _seat_can_bet(other):
			continue
		var ceiling := _player_stack + _player_bet if other == 0 else int(_opp[other - 1]["stack"]) + int(_opp_bets[other - 1])
		if ceiling > _max_bet:
			return true
	return false

func _player_pad_actions() -> Array:
	if not _is_player_action_waiting():
		return []
	var to_call: int = _max_bet - _player_bet
	var actions: Array = []
	actions.append({"id": "fold", "amount": 0, "label": _tr("Fold", "Fold")})
	if to_call == 0:
		actions.append({"id": "check", "amount": 0, "label": _tr("Check", "Check")})
	else:
		actions.append({"id": "call", "amount": mini(to_call, _player_stack), "label": _tr("Call", "Call")})
	if _player_stack > to_call and _can_raise(0):
		var labels := ["1/3 Pot", "Half Pot", "Pot"]
		var last := to_call
		for i in 3:
			var increment := floori(float(_pot + to_call) / float(3 - i))
			var cost := to_call + increment
			if increment >= _last_full_raise and last < cost and cost < _player_stack:
				actions.append({"id": "raise", "amount": cost, "label": labels[i]})
				last = cost
		actions.append({"id": "raise", "amount": _player_stack, "label": "All-In"})
	_sync_pad_action_idx(actions)
	return actions

func _sync_pad_action_idx(actions: Array) -> void:
	if actions.is_empty():
		_pad_action_idx = 0
	else:
		_pad_action_idx = clampi(_pad_action_idx, 0, actions.size() - 1)

func _sync_new_pad_action_turn(actions: Array) -> void:
	var signature := _pad_actions_signature(actions)
	if signature == _pad_action_signature:
		return
	_pad_action_signature = signature
	_pad_action_idx = mini(1, maxi(actions.size() - 1, 0))

func _pad_actions_signature(actions: Array) -> String:
	var parts: Array[String] = []
	for action in actions:
		var d := action as Dictionary
		parts.append("%s:%d" % [str(d.get("id", "")), int(d.get("amount", 0))])
	return "|".join(parts)

func _is_pad_action_active(action: String, amount: int, actions: Array) -> bool:
	if not _should_show_pad_cursor() or actions.is_empty():
		return false
	_sync_pad_action_idx(actions)
	var current: Dictionary = actions[_pad_action_idx]
	return str(current.get("id", "")) == action and int(current.get("amount", 0)) == amount

# ── 테이블 렌더 ───────────────────────────────────────────────────
func _render_table() -> void:
	_clear_content()
	_opp_rows = []
	_opp_card_rows = []
	var root := _content_vbox()

	# 헤더 + 세션 통계
	var hdr := RichTextLabel.new()
	hdr.bbcode_enabled = true
	UIStyle.override_color(hdr, "default_color", Readout.Brand.PAPER)
	var phase_names := [
		LocaleManager.ui_context("ui.holdem.setup_action", "설정", "Setup"),
		_tr("프리플랍", "Preflop"),
		_tr("플랍", "Flop"),
		_tr("턴", "Turn"),
		_tr("리버", "River"),
		_tr("쇼다운", "Showdown"),
		_tr("결과", "Result")
	]
	var winrate_str: String = ""
	var total_hands := _session_won + _session_lost
	if total_hands > 0:
		winrate_str = _tr("   [color=#5a6a7a]승률 %d%% (%dW/%dL)[/color]", "   [color=#5a6a7a]Win Rate %d%% (%dW/%dL)[/color]") % [
			roundi(float(_session_won) / float(total_hands) * 100.0), _session_won, _session_lost]
	hdr.text = _tr("[b][color=#f0b429]지하 홀덤 클럽[/color][/b]   [color=#3a4a5a]%s[/color]%s", "[b][color=#f0b429]Underground Hold'em Club[/color][/b]   [color=#3a4a5a]%s[/color]%s") % [
		phase_names[_phase], winrate_str]
	hdr.text = hdr.text.replace("#3a4a5a", UIStyle.C_TEXT_SECONDARY).replace("#5a6a7a", UIStyle.C_TEXT_SECONDARY)
	if _blind_scale > 1:
		var seat := Room.line("private" if _blind_scale >= 100 else "high_stakes")
		hdr.text += "   [b]%s[/b]   %s / %s" % [seat, _fmt(_small_blind()), _fmt(_big_blind())]
	hdr.fit_content = true
	hdr.scroll_active = false
	_f(hdr, true)
	root.add_child(hdr)

	# 핸드 히스토리 (최근 8핸드 컴팩트 표시)
	if not _hand_history.is_empty():
		var hist_rt := RichTextLabel.new()
		hist_rt.bbcode_enabled = true; hist_rt.fit_content = true; hist_rt.scroll_active = false
		_f(hist_rt); hist_rt.add_theme_font_size_override("normal_font_size", 16)
		var parts: Array = []
		for h in _hand_history:
			var col := "#5de89c" if h["won"] else "#e85d5d"
			var icon := "▲" if h["won"] else "▼"
			if int(h["net"]) == 0:
				icon = "="
				col = "#aaaaaa"
			parts.append("[color=%s]%s%s[/color]" % [col, icon, str(h["hand"]).substr(0, 3)])
		hist_rt.text = _tr("히스토리: ", "History: ") + "  ".join(parts)
		root.add_child(hist_rt)

	root.add_child(_sep())
	_build_table_surface(root)

	# 핸드 힌트 (현재 베스트 핸드)
	if not _community.is_empty() and not _player_folded:
		var hand := TH.best_hand(_hole + _community)
		var hint := Label.new()
		hint.text = _tr("현재: %s", "Current: %s") % TH.rank_name(hand[0])
		hint.add_theme_font_size_override("font_size", 16)
		hint.add_theme_color_override("font_color", Readout.Brand.GOLD)
		_f(hint)
		root.add_child(hint)

	# 메시지 (BBCode 지원 RichTextLabel)
	_msg_lbl = RichTextLabel.new()
	_msg_lbl.bbcode_enabled = true
	_msg_lbl.text = ""
	_msg_lbl.add_theme_font_size_override("normal_font_size", 18)
	_msg_lbl.fit_content = true
	_msg_lbl.scroll_active = false
	_msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_f(_msg_lbl)
	root.add_child(_msg_lbl)

	# 액션 버튼 영역
	_action_panel = HBoxContainer.new()
	_action_panel.add_theme_constant_override("separation", 8)
	root.add_child(_action_panel)

func _build_table_surface(parent: VBoxContainer) -> void:
	var table := Control.new()
	table.custom_minimum_size = Vector2(0, 456)
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.draw.connect(func(): _draw_holdem_surface(table))
	parent.add_child(table)
	_table_surface = table

	_build_holdem_seat(table, 0, _opp_name(0), _opp[0]["hole"], int(_opp[0]["stack"]),
			int(_opp_bets[0]), bool(_opp[0]["folded"]), _phase == Phase.SHOWDOWN and _count_active() > 1 and not bool(_opp[0]["folded"]),
			0.025, 0.03, 0.327, 0.365)
	_build_holdem_seat(table, 1, _opp_name(1), _opp[1]["hole"], int(_opp[1]["stack"]),
			int(_opp_bets[1]), bool(_opp[1]["folded"]), _phase == Phase.SHOWDOWN and _count_active() > 1 and not bool(_opp[1]["folded"]),
			0.673, 0.03, 0.975, 0.365)

	var pot_center := VBoxContainer.new()
	pot_center.alignment = BoxContainer.ALIGNMENT_CENTER
	pot_center.anchor_left = 0.42
	pot_center.anchor_top = 0.235
	pot_center.anchor_right = 0.58
	pot_center.anchor_bottom = 0.375
	pot_center.offset_left = 0
	pot_center.offset_top = 0
	pot_center.offset_right = 0
	pot_center.offset_bottom = 0
	pot_center.visible = _phase != Phase.SHOWDOWN
	table.add_child(pot_center)

	var pot_title := Label.new()
	pot_title.text = _tr("팟", "POT")
	pot_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pot_title.add_theme_font_size_override("font_size", 16)
	pot_title.add_theme_color_override("font_color", Readout.Brand.PAPER)
	_f(pot_title, true)
	pot_center.add_child(pot_title)

	var pot_amount := Label.new()
	pot_amount.text = _fmt(_pot)
	pot_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pot_amount.add_theme_font_size_override("font_size", 26)
	pot_amount.add_theme_color_override("font_color", Color("#f0b429"))
	_f(pot_amount, true)
	pot_center.add_child(pot_amount)

	var comm_box := VBoxContainer.new()
	comm_box.add_theme_constant_override("separation", 5)
	comm_box.anchor_left = 0.29
	comm_box.anchor_top = 0.385
	comm_box.anchor_right = 0.71
	comm_box.anchor_bottom = 0.65
	comm_box.offset_left = 0
	comm_box.offset_top = 0
	comm_box.offset_right = 0
	comm_box.offset_bottom = 0
	table.add_child(comm_box)

	var comm_lbl := Label.new()
	comm_lbl.text = _tr("공개 카드", "BOARD")
	comm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	comm_lbl.add_theme_font_size_override("font_size", 16)
	comm_lbl.add_theme_color_override("font_color", Readout.Brand.PAPER)
	_f(comm_lbl, true)
	comm_box.add_child(comm_lbl)

	var comm_row := HBoxContainer.new()
	comm_row.add_theme_constant_override("separation", 7)
	comm_row.alignment = BoxContainer.ALIGNMENT_CENTER
	comm_box.add_child(comm_row)
	_community_row = comm_row
	for c in _community:
		comm_row.add_child(_card_label(c, c in _winning_five))
	for _j in range(5 - _community.size()):
		comm_row.add_child(_card_placeholder())

	_build_holdem_seat(table, -1, _player_display_name(), _hole, _player_stack, _player_bet, _player_folded,
			true, 0.34, 0.67, 0.66, 0.995)
	_add_showdown_panel(table)
	table.queue_redraw()

func _add_showdown_panel(parent: Control) -> void:
	if _phase != Phase.SHOWDOWN or _showdown_title.is_empty():
		return
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.anchor_left = 0.31
	panel.anchor_top = 0.02
	panel.anchor_right = 0.69
	panel.anchor_bottom = 0.22
	panel.offset_left = 0
	panel.offset_top = 0
	panel.offset_right = 0
	panel.offset_bottom = 0
	panel.z_index = 5
	panel.add_theme_stylebox_override("panel", _holdem_panel_style(
			"#07090d",
			"#f0b429" if _showdown_net >= 0 else "#d73a49",
			0.88,
			2,
			8))
	parent.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	var text_box := VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 1)
	row.add_child(text_box)

	var kicker := Label.new()
	kicker.text = _phase_banner_label("SHOWDOWN")
	kicker.add_theme_font_size_override("font_size", 15)
	kicker.add_theme_color_override("font_color", Color("#8e98ad"))
	_f(kicker, true)
	text_box.add_child(kicker)

	var title := Label.new()
	title.text = _showdown_title
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#f7e6b2") if _showdown_net >= 0 else Color("#ff8b8b"))
	_f(title, true)
	text_box.add_child(title)

	var detail := Label.new()
	detail.text = _showdown_detail
	detail.add_theme_font_size_override("font_size", 16)
	detail.add_theme_color_override("font_color", Color("#c7d0dd"))
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_f(detail)
	text_box.add_child(detail)

	var net := Label.new()
	net.text = _signed_fmt(_showdown_net)
	net.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	net.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	net.custom_minimum_size = Vector2(90, 0)
	net.add_theme_font_size_override("font_size", 24)
	net.add_theme_color_override("font_color", Color("#5de89c") if _showdown_net >= 0 else Color("#e85d5d"))
	_f(net, true)
	row.add_child(net)
	_pulse_node(panel, 1.04, 0.32)

func _build_holdem_seat(parent: Control, seat_idx: int, title: String, cards: Array, stack: int, bet: int,
		folded: bool, reveal_cards: bool, left: float, top: float, right: float, bottom: float) -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = left
	panel.anchor_top = top
	panel.anchor_right = right
	panel.anchor_bottom = bottom
	panel.offset_left = 0
	panel.offset_top = 0
	panel.offset_right = 0
	panel.offset_bottom = 0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.01, 0.015, 0.02, 0.88)
	st.border_color = Color("#f0b429") if seat_idx in _winning_seats else (Color(Readout.Brand.GOLD, 0.72) if seat_idx == -1 and _phase != Phase.SHOWDOWN else Color(0.38, 0.48, 0.58, 0.46))
	st.set_border_width_all(2 if seat_idx in _winning_seats else 1)
	st.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", st)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	var title_lbl := Label.new()
	title_lbl.text = ((_action_label("fold") if LocaleManager.language in ["ko", "ja", "zh-CN", "zh-TW"] else "FOLDED") + "  " if folded else "") + title
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color("#5a5a5a") if folded else Color("#d7dde8"))
	_f(title_lbl, true)
	box.add_child(title_lbl)

	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 5)
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(card_row)
	if seat_idx == -1:
		_hole_row = card_row
	else:
		_opp_rows.append(panel)
		_opp_card_rows.append(card_row)

	if cards.is_empty():
		for _j in range(2):
			card_row.add_child(_card_placeholder())
	else:
		for c in cards:
			card_row.add_child(_card_label(c, c in _winning_five and seat_idx == _last_winner_idx) if reveal_cards else _card_back())

	var stack_lbl := Label.new()
	stack_lbl.text = "%s %s" % [_tr("보유 칩", "STACK"), _fmt(stack)]
	if bet > 0:
		stack_lbl.text += "   %s %s" % [_tr("베팅", "BET"), _fmt(bet)]
	stack_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack_lbl.add_theme_font_size_override("font_size", 18 if seat_idx < 0 else 16)
	stack_lbl.add_theme_color_override("font_color", Readout.Brand.PAPER if not folded else Color("#4c5a4c"))
	_f(stack_lbl)
	box.add_child(stack_lbl)
	if seat_idx == -1:
		_stack_lbl = stack_lbl
	elif seat_idx < _seated.size():
		_add_face(card_row, seat_idx, folded)
		var move := str(_opp[seat_idx].get("move", ""))
		if not move.is_empty() and not folded and _phase != Phase.SHOWDOWN:
			title_lbl.text += "   ·   " + (REGULARS.word("all") if stack == 0 else _action_label(move))


func _reacts(rid: String, look: String) -> bool:
	return not look.is_empty() and look == REGULARS.tell_seen(rid, 1 if rid in ["do_manager", "han_teacher"] else 0)


func _add_lineup(parent: VBoxContainer) -> void:
	var pair := HBoxContainer.new()
	UIStyle.override_constant(pair, "separation", 16)
	parent.add_child(pair)
	for i in _seated.size():
		var rid := str(_seated[i])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIStyle.override_stylebox(card, "panel", _holdem_panel_style("#171c22", "#433b32", 0.95, 1, 4))
		pair.add_child(card)
		var row := HBoxContainer.new()
		UIStyle.override_constant(row, "separation", 14)
		card.add_child(row)
		_add_face(row, i, false, true)
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(copy)
		var heading := UIStyle.make_wrap_label(REGULARS.display_name(rid), 20, Readout.Brand.GOLD.to_html(), true)
		copy.add_child(heading)
		copy.add_child(UIStyle.make_wrap_label(REGULARS.greeting(GameState.flags, rid), 17, UIStyle.C_TEXT_PRIMARY))


func _add_face(row: HBoxContainer, seat: int, folded: bool, preview := false) -> void:
	var rid := str(_seated[seat])
	var look := str(_opp[seat].get("tell", ""))
	var reacts := not preview and _reacts(rid, look)
	var col := REGULARS.ids().find(rid)
	if col < 0:
		return
	# FreeActivities also loads this script in the year-one demo, which omits the portrait sheet.
	if _faces == null:
		_faces = load("res://assets/ui/holdem_regulars.png") as Texture2D
	var page := AtlasTexture.new()
	page.atlas = _faces
	page.region = Rect2(col * 443 + 3, 445 if reacts else 0, 438, 428)
	page.filter_clip = true
	var face := TextureRect.new()
	face.name = "Face_" + rid
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture = page
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.custom_minimum_size = Vector2(114, 108) if preview else Vector2(100, 94)
	if folded:
		face.modulate = Color(0.53, 0.53, 0.53)
	row.add_child(face)
	if seat == 0:
		row.move_child(face, 0)


func _draw_holdem_surface(ctrl: Control) -> void:
	var sz := ctrl.size
	if sz.x <= 8.0 or sz.y <= 8.0:
		return

	var center := Vector2(sz.x * 0.5, sz.y * 0.53)
	var radius := minf((sz.x - 80.0) / 2.15, (sz.y - 48.0) / 1.35)
	radius = maxf(radius, 120.0)

	# 테이블 그림자/레일/펠트. 배경 사진을 가리지 않으면서도 실제 앉은 공간처럼 보이게 한다.
	ctrl.draw_set_transform(center + Vector2(0, 12), 0.0, Vector2(1.72, 0.70))
	ctrl.draw_circle(Vector2.ZERO, radius + 14.0, Color(0, 0, 0, 0.42))
	ctrl.draw_set_transform(center, 0.0, Vector2(1.74, 0.72))
	ctrl.draw_circle(Vector2.ZERO, radius + 12.0, Color("#1b0e07"))
	ctrl.draw_circle(Vector2.ZERO, radius + 4.0, Color("#6b3b16"))
	var cloth := Room.cloth(_blind_scale >= 100)
	ctrl.draw_circle(Vector2.ZERO, radius - 8.0, cloth.darkened(0.24) if _blind_scale > 1 else Color("#062719"))
	ctrl.draw_circle(Vector2.ZERO, radius - 34.0, cloth if _blind_scale > 1 else Color("#083521"))
	if _blind_scale > 1:
		var rim := Readout.Brand.GOLD if _blind_scale >= 100 else Readout.GAIN
		ctrl.draw_arc(Vector2.ZERO, radius - 15, 0, TAU, 160, rim, 2.0, true)
		for i in 24:
			var radial := Vector2.from_angle(TAU * i / 24.0)
			var pos := radial * (radius - 23.0)
			var side := radial.orthogonal() * 3.5
			var tip := radial * 5.0
			ctrl.draw_colored_polygon(PackedVector2Array([pos - tip, pos + side, pos + tip, pos - side]), rim)
			if _blind_scale >= 100:
				ctrl.draw_circle(pos, 1.7, cloth, true, -1, true)
	for inset in [-2, 6, 33, 38]:
		ctrl.draw_arc(Vector2.ZERO, radius - inset, 0, TAU, 160, Color(Readout.Brand.GOLD, 0.52 if inset < 10 else 0.28), 1.6, true)
	for pin in 28:
		var point := Vector2.from_angle(float(pin) * TAU / 28.0) * (radius + 2.0)
		ctrl.draw_circle(point, 2.3, Readout.Brand.GOLD, true, -1, true)
	ctrl.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var pot_pos := Vector2(sz.x * 0.50, sz.y * (0.32 if _phase == Phase.SHOWDOWN else 0.16))
	_draw_chip_stack(ctrl, pot_pos, max(_pot, _big_blind()), 0.95)
	if _phase == Phase.SHOWDOWN:
		ctrl.draw_circle(pot_pos, 44.0, Color(1.0, 0.80, 0.25, 0.08))
		ctrl.draw_circle(pot_pos, 62.0, Color(1.0, 0.80, 0.25, 0.04))

	var opp0_pos := Vector2(sz.x * 0.20, sz.y * 0.23)
	var opp1_pos := Vector2(sz.x * 0.80, sz.y * 0.23)
	var player_pos := Vector2(sz.x * 0.50, sz.y * 0.86)
	if _phase == Phase.SHOWDOWN and _last_winner_idx != -99:
		var target := player_pos
		var win_col := Color("#f0b429")
		if _last_winner_idx == 0:
			target = opp0_pos
			win_col = Color("#5d9ce8")
		elif _last_winner_idx == 1:
			target = opp1_pos
			win_col = Color("#e85d8c")
		ctrl.draw_line(pot_pos, target, Color(win_col.r, win_col.g, win_col.b, 0.32), 5.0)
		ctrl.draw_line(pot_pos, target, Color(1.0, 0.86, 0.42, 0.18), 2.0)
		for i in range(4):
			var p := pot_pos.lerp(target, (float(i) + 1.0) / 5.0)
			ctrl.draw_circle(p, 4.0, Color(win_col.r, win_col.g, win_col.b, 0.50))
	_draw_bet_stack(ctrl, Vector2(sz.x * 0.28, sz.y * 0.47), int(_opp_bets[0]), Color("#5d9ce8"))
	_draw_bet_stack(ctrl, Vector2(sz.x * 0.72, sz.y * 0.47), int(_opp_bets[1]), Color("#e85d8c"))
	_draw_bet_stack(ctrl, Vector2(sz.x * 0.305, sz.y * 0.755), _player_bet, Color("#f0b429"))

	_draw_seat_silhouette(ctrl, opp0_pos, not bool(_opp[0]["folded"]), _last_winner_idx == 0, Color("#5d9ce8"))
	_draw_seat_silhouette(ctrl, opp1_pos, not bool(_opp[1]["folded"]), _last_winner_idx == 1, Color("#e85d8c"))
	_draw_seat_silhouette(ctrl, player_pos, not _player_folded, _last_winner_idx == -1, Color("#f0b429"))

func _draw_seat_silhouette(ctrl: Control, pos: Vector2, active: bool, winner: bool, accent: Color) -> void:
	var alpha := 0.34 if active else 0.13
	if winner:
		ctrl.draw_circle(pos, 48.0, Color(accent.r, accent.g, accent.b, 0.16))
		ctrl.draw_circle(pos, 66.0, Color(accent.r, accent.g, accent.b, 0.06))
	var body_col := Color(0.0, 0.0, 0.0, alpha)
	ctrl.draw_circle(pos + Vector2(0, -20), 13.0, body_col)
	ctrl.draw_rect(Rect2(pos + Vector2(-24, -6), Vector2(48, 34)), body_col, true)
	ctrl.draw_line(pos + Vector2(-34, 8), pos + Vector2(-56, 22), body_col, 5.0)
	ctrl.draw_line(pos + Vector2(34, 8), pos + Vector2(56, 22), body_col, 5.0)
	if active:
		ctrl.draw_circle(pos + Vector2(0, -20), 14.5, Color(accent.r, accent.g, accent.b, 0.15))

func _draw_chip_stack(ctrl: Control, center: Vector2, amount: int, alpha: float = 1.0) -> void:
	var count := clampi(int(ceil(float(amount) / float(_big_blind()))), 3, 12)
	var colors := [Color("#d73a49"), Color("#2f6fe4"), Color("#28a36a"), Color("#f0b429"), Color("#e8eaf0")]
	for i in range(count):
		var col: Color = colors[i % colors.size()]
		col.a = alpha
		var x := center.x + float((i % 4) - 1.5) * 15.0
		var y := center.y + float(i / 4) * -6.0
		var p := Vector2(x, y)
		ctrl.draw_circle(p + Vector2(0, 2), 10.0, Color(0, 0, 0, 0.30 * alpha))
		ctrl.draw_circle(p, 10.0, col)
		ctrl.draw_circle(p, 5.8, Color(0.02, 0.025, 0.03, 0.45 * alpha))
		ctrl.draw_arc(p, 6.5, 0, TAU, 24, Color(1, 1, 1, 0.8 * alpha), 1.0, true)
		for edge in 6:
			var radial := Vector2.from_angle(edge * TAU / 6.0)
			ctrl.draw_line(p + radial * 7.5, p + radial * 10.0, Color(1, 1, 1, alpha), 2.5, true)

func _draw_bet_stack(ctrl: Control, pos: Vector2, amount: int, color: Color) -> void:
	if amount <= 0:
		return
	var chips := clampi(int(ceil(float(amount) / float(_big_blind()))), 1, 5)
	for i in range(chips):
		var p := pos + Vector2(float(i % 3) * 10.0 - 10.0, -float(i / 3) * 5.0)
		var chip_col := color
		chip_col.a = 0.80
		ctrl.draw_circle(p + Vector2(0, 1.5), 7.0, Color(0, 0, 0, 0.25))
		ctrl.draw_circle(p, 7.0, chip_col)
		ctrl.draw_circle(p, 3.6, Color(0.02, 0.025, 0.03, 0.45))
	var f := _font_bold if _font_bold else ThemeDB.fallback_font
	var text_width := maxf(48.0, f.get_string_size(_fmt(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	ctrl.draw_string(f, pos + Vector2(-text_width * 0.5, 24.0), _fmt(amount), HORIZONTAL_ALIGNMENT_CENTER, text_width, 15, Readout.Brand.PAPER)

# ── 행동 순서 처리 ─────────────────────────────────────────────────
func _process_action_turn() -> void:
	if not _can_process_betting(): return
	var active := _count_active()
	if active <= 1:
		_do_showdown()
		return

	# 이번 라운드 베팅이 모두 맞아있으면 다음 단계
	if _betting_complete():
		_advance_phase()
		return

	# 차례 찾기 (folded·all-in 건너뜀)
	while true:
		_action_idx = _action_idx % 3
		var who: int = _turn_order[_action_idx]
		if not _seat_can_bet(who):
			_action_idx += 1
			continue
		break

	var who: int = _turn_order[_action_idx]
	if who == 0:
		_show_player_actions()
	else:
		_do_ai_action(who - 1)

func _betting_complete() -> bool:
	if _player_folded and _opp[0]["folded"] and _opp[1]["folded"]:
		return true
	if not _round_actions_complete(): return false
	if not _player_folded:
		if _player_bet < _max_bet and _player_stack > 0:
			return false
	for i in range(2):
		if not _opp[i]["folded"]:
			if _opp_bets[i] < _max_bet and _opp[i]["stack"] > 0:
				return false
	return true

func _count_active() -> int:
	var n := 0
	if not _player_folded: n += 1
	for o in _opp:
		if not o["folded"]: n += 1
	return n

# ── 플레이어 액션 UI ───────────────────────────────────────────────
func _show_player_actions() -> void:
	var to_call: int = _max_bet - _player_bet
	var call := mini(to_call, _player_stack)
	var msg := Readout.rich(_tr("당신의 차례", "Your turn"), _tr("콜  %s", "Call  %s") % _fmt(call) if call > 0 else _tr("체크", "Check"), Readout.Brand.GOLD, 22)
	if call > 0:
		# Exclude side pots the player cannot win. Hand strength is a heuristic,
		# never a win probability or an expected-value calculation.
		var eligible := call
		for paid in _committed:
			eligible += mini(paid, _committed[0] + call)
		var pot_odds_pct := roundi(100.0 * call / eligible)
		var strength := roundi(TH.hand_strength(_hole, _community) * 100.0)
		msg += _tr(" — [color=#e8c45d]팟 오즈 %d%% · 내 패 점수 %d/100[/color]", " — [color=#e8c45d]Pot odds %d%% · Hand score %d/100[/color]") % [pot_odds_pct, strength]
	# Keep both observations while choosing. Never reuse a previous street.
	var cues := PackedStringArray()
	for i in _seated.size():
		var tell := str(_opp[i].get("tell", ""))
		if not tell.is_empty() and not _opp[i].folded:
			cues.append(tell)
	_turn_read = "    ·    ".join(cues)
	if not _turn_read.is_empty():
		msg += "\n[color=#e8d7b5]" + _turn_read + "[/color]"
	_set_msg(msg)

	for ch in _action_panel.get_children():
		_action_panel.remove_child(ch)
		ch.queue_free()

	# 액션 버튼을 VBox로 래핑
	var pad_actions := _player_pad_actions()
	_sync_new_pad_action_turn(pad_actions)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_panel.add_child(vbox)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	vbox.add_child(btn_row)

	# Fold
	var fold_btn := _make_btn(_tr("폴드", "Fold"), func(): _player_action("fold", 0), "#3a1818")
	fold_btn.custom_minimum_size = Vector2(70, 36)
	if _is_pad_action_active("fold", 0, pad_actions):
		_mark_pad_button(fold_btn)
	btn_row.add_child(fold_btn)

	# Check or Call
	if to_call == 0:
		var check_btn := _make_btn(_tr("체크", "Check"), func(): _player_action("check", 0), "#1a2a3a")
		check_btn.custom_minimum_size = Vector2(70, 36)
		if _is_pad_action_active("check", 0, pad_actions):
			_mark_pad_button(check_btn)
		btn_row.add_child(check_btn)
	else:
		var can_call := _player_stack > 0
		var call_lbl := _tr("콜  %s", "Call  %s") % _fmt(mini(to_call, _player_stack))
		var call_btn := _make_btn(call_lbl, func(): _player_action("call", to_call), "#1a3a2a")
		call_btn.disabled = not can_call
		_price_action(call_btn, mini(to_call, _player_stack))
		if _is_pad_action_active("call", mini(to_call, _player_stack), pad_actions):
			_mark_pad_button(call_btn)
		btn_row.add_child(call_btn)

	# Raise / All-in 프리셋
	for opt in pad_actions:
		if opt.id != "raise":
			continue
		var amt := int(opt.amount)
		var caption := _tr("올인\n%s", "All-In\n%s")
		match opt.label:
			"1/3 Pot": caption = _tr("1/3팟\n%s", "1/3 Pot\n%s")
			"Half Pot": caption = _tr("하프팟\n%s", "Half Pot\n%s")
			"Pot": caption = _tr("팟\n%s", "Pot\n%s")
		var raise_btn := _make_btn(caption % _fmt(amt), _player_action.bind("raise", amt), "#3a2a18")
		_price_action(raise_btn, amt)
		if _is_pad_action_active("raise", amt, pad_actions):
			_mark_pad_button(raise_btn)
		btn_row.add_child(raise_btn)

	var leave_btn := _make_btn(_tr("자리를\n뜬다", "Leave\nSeat"), _leave_mid, "#2a1a1a")
	leave_btn.custom_minimum_size = Vector2(70, 40)
	btn_row.add_child(leave_btn)
	_add_pad_hint(vbox, _action_legend)

# The first line names the action. The second always shows what leaves
# the stack, including a short call and the call portion of a raise.
func _price_action(btn: Button, amount: int) -> void:
	var price := _fmt(amount)
	btn.accessibility_name = btn.text
	btn.text = btn.text.trim_suffix(price).strip_edges()
	btn.custom_minimum_size = Vector2(80, 62)
	for state in [&"normal", &"hover", &"pressed", &"focus"]:
		var style := btn.get_theme_stylebox(state)
		style.content_margin_bottom = 30
	var value := UIStyle.make_label(price, 20, Readout.Brand.PAPER.to_html(), true, HORIZONTAL_ALIGNMENT_CENTER)
	value.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	value.offset_top = -34
	value.offset_bottom = -5
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(value)
	btn.custom_minimum_size.x = maxf(80, value.get_minimum_size().x + 16)


func _player_action(action: String, amount: int) -> void:
	if not _is_player_action_waiting():
		return
	var due := _max_bet - _player_bet
	match action:
		"check":
			if due > 0: return
		"call":
			if due <= 0: return
		"raise":
			if amount <= due or amount > _player_stack or not _can_raise(0): return
			if amount < due + _last_full_raise and amount != _player_stack: return
		"fold": pass
		_: return
	if not _begin_player_action(): return
	for ch in _action_panel.get_children():
		ch.queue_free()
	var previous_max := _max_bet
	if action == "raise":
		_pushed = true
		_river_push = _phase == Phase.RIVER
	var to_call: int = _max_bet - _player_bet
	match action:
		"fold":
			_player_folded = true
			_set_msg(_tr("폴드했습니다.", "You folded."))
			_show_table_banner(_action_label(action).to_upper(), Color("#d73a49"), 0.48)
			_screen_flash(Color("#d73a49"), 0.08, 0.18)
		"check":
			_set_msg(_tr("체크.", "Check."))
			_show_table_banner(_action_label(action).to_upper(), Color("#7a8a9a"), 0.42)
		"call":
			var actual := mini(to_call, _player_stack)
			_player_stack -= actual
			_player_bet += actual
			_committed[0] += actual
			_pot += actual
			_set_msg(_tr("콜 (%s).", "Call (%s).") % _fmt(actual))
			AudioManager.play_varied("chip_place")
			AudioManager.play_haptic(&"commit_wager")
			_show_table_banner(_action_label(action).to_upper(), Color("#5de89c"), 0.45)
			_spawn_chip_burst(Color("#5de89c"), Vector2(0.50, 0.56), 4)
			# Keep full-width action text inside the clipping viewport.
		"raise":
			var actual := mini(amount, _player_stack)
			_player_stack -= actual
			_player_bet += actual
			_committed[0] += actual
			_pot += actual
			_max_bet = maxi(_max_bet, _player_bet)
			_set_msg(_tr("레이즈 → %s", "Raise to %s") % _fmt(_player_bet))
			AudioManager.play_varied("chip_place", 1.5 if actual >= 200_000 else 0.0, 0.91, 1.03)
			AudioManager.play_haptic(&"commit_wager")
			_show_table_banner(_action_label(action).to_upper(), Color("#f0b429"), 0.58)
			_spawn_chip_burst(Color("#f0b429"), Vector2(0.50, 0.56), 8)
			_screen_flash(Color("#f0b429"), 0.13, 0.22)
			_shake_node(_content_root, 4.0, 0.16)
	if _player_stack == 0 and not _player_folded:
		_player_all_in = true
		_show_table_banner(REGULARS.word("all"), Readout.Brand.GOLD, 0.65)
	_record_round_action(0, previous_max)
	_action_idx += 1
	if not (await _finish_action_after(0.3)): return
	_render_table()
	_process_action_turn()

# ── AI 행동 ───────────────────────────────────────────────────────
func _commit_ai_action(opp_idx: int) -> void:
	var o = _opp[opp_idx]
	var to_call: int = _max_bet - int(_opp_bets[opp_idx])
	var rid := str(o.get("regular_id", ""))
	var read := {}
	if not rid.is_empty():
		read = REGULARS.profile(GameState.flags, rid, _blind_scale)
		read.minimum = _last_full_raise
		read.multi = _count_active() == 3
		read.reraised = _acted_at.has(opp_idx + 1)
		read.can_push = _can_raise(opp_idx + 1)
	var decision := TH.ai_decide(o["hole"], _community, _pot, to_call, o["stack"],
			float(o["aggression"]), _rng, float(o.get("bluff_rate", -1.0)), read)
	if decision.action == "raise":
		if int(o.stack) <= to_call or not _can_raise(opp_idx + 1):
			decision.action = "call" if to_call > 0 else "check"
		else:
			decision.amount = mini(int(o.stack), maxi(int(decision.amount), to_call + _last_full_raise))
	var previous_max := _max_bet
	var tell := ""
	if str(o.get("regular_id", "")) != "":
		tell = REGULARS.observed_tell(str(o["regular_id"]), decision, _tell_rng)
	o.tell = tell
	# Show the reaction during the actual pause, even on the last action
	# of a street. The next street clears both the gesture and its text.
	if not rid.is_empty():
		var face := find_child("Face_" + rid, true, false) as TextureRect
		if is_instance_valid(face):
			var page := face.texture as AtlasTexture
			page.region.position.y = 445.0 if _reacts(rid, tell) else 0.0
	o.move = decision.action
	if tell != "":
		_set_msg("%s: %s\n[color=#9aa8b8]%s[/color]" % [_opp_name(opp_idx), _action_label(decision["action"]), tell])
	else:
		_set_msg("%s: %s" % [_opp_name(opp_idx), _action_label(decision["action"])])

	match decision["action"]:
		"fold":
			o["folded"] = true
			_show_table_banner("%s  %s" % [_opp_name(opp_idx), _action_label(decision["action"]).to_upper()], Color("#8a5a5a"), 0.46)
		"check":
			_show_table_banner("%s  %s" % [_opp_name(opp_idx), _action_label(decision["action"]).to_upper()], Color("#7a8a9a"), 0.42)
		"call":
			var actual := mini(to_call, o["stack"])
			o["stack"] -= actual
			_opp_bets[opp_idx] += actual
			_committed[opp_idx + 1] += actual
			_pot += actual
			AudioManager.play_varied("chip_place", -4.0)
			_show_table_banner("%s  %s" % [_opp_name(opp_idx), _action_label(decision["action"]).to_upper()], Color("#5de89c"), 0.45)
			_spawn_chip_burst(Color("#5de89c"), Vector2(0.50, 0.40), 3)
		"raise":
			var actual := mini(int(decision["amount"]), o["stack"])
			o["stack"] -= actual
			_opp_bets[opp_idx] += actual
			_committed[opp_idx + 1] += actual
			_pot += actual
			_max_bet = maxi(_max_bet, _opp_bets[opp_idx])
			AudioManager.play_varied("chip_place", -2.0, 0.91, 1.03)
			_show_table_banner("%s  %s" % [_opp_name(opp_idx), _action_label(decision["action"]).to_upper()], Color("#f0b429"), 0.55)
			_spawn_chip_burst(Color("#f0b429"), Vector2(0.50, 0.40), 6)
			_screen_flash(Color("#f0b429"), 0.08, 0.16)
	_record_round_action(opp_idx + 1, previous_max)
	_action_idx += 1
	var pause := 0.45
	if not rid.is_empty():
		pause = {"park_driver":0.62, "yoon_boss":0.36, "do_manager":0.48, "han_teacher":0.72}[rid]
		pause += _tell_rng.randf_range(-0.08, 0.11)
		if not tell.is_empty():
			pause += 0.24
			if rid == "do_manager" and tell == REGULARS.tell_seen(rid, 0):
				AudioManager.play_varied("chip_place", -7.0)
		if not o.folded and o.stack == 0:
			_show_table_banner(_opp_name(opp_idx) + "  " + REGULARS.word("all"), Readout.Brand.GOLD, 0.62)
	if not (await _finish_action_after(pause)): return
	_render_table()
	_process_action_turn()

func _action_label(action: String) -> String:
	match action:
		"fold": return _tr("폴드", "Fold")
		"check": return _tr("체크", "Check")
		"call": return _tr("콜", "Call")
		"raise": return _tr("레이즈", "Raise")
	return action

# ── 페이즈 전환 ────────────────────────────────────────────────────
func _advance_phase() -> void:
	_turn_order = [(_button + 1) % 3, (_button + 2) % 3, _button]
	if _phase != Phase.RIVER:
		for o in _opp:
			o.tell = ""
			o.move = ""
		_turn_read = ""
		_deck.pop_back() # Burn one card before the next board.
	# 라운드 베팅 초기화
	_player_bet = 0
	_opp_bets = [0, 0]
	_max_bet = 0
	_action_idx = 0
	_pad_action_signature = ""
	var banner := ""
	_reset_round_actions()
	match _phase:
		Phase.PREFLOP:
			_community.append(_deck.pop_back())
			_community.append(_deck.pop_back())
			_community.append(_deck.pop_back())
			_phase = Phase.FLOP
			banner = "FLOP"
		Phase.FLOP:
			_community.append(_deck.pop_back())
			_phase = Phase.TURN
			banner = "TURN"
		Phase.TURN:
			_community.append(_deck.pop_back())
			_phase = Phase.RIVER
			banner = "RIVER"
		Phase.RIVER:
			_do_showdown()
			return

	var new_cards := 1 if banner in ["TURN", "RIVER"] else 3
	_render_table()
	_play_card_flip_sequence(new_cards, 0.10)
	_show_table_banner(_phase_banner_label(banner), Readout.Brand.GOLD, 0.62)
	_screen_flash(Readout.Brand.GOLD, 0.09, 0.20)
	# 새로 공개된 카드들 scale 0→1 순차 팝인
	if is_instance_valid(_community_row):
		var total: int = _community_row.get_child_count()
		var start_idx: int = total - new_cards - (5 - _community.size())
		var delay := 0.0
		for ci in range(new_cards):
			var idx := start_idx + ci
			if idx >= 0 and idx < total:
				var card = _community_row.get_child(idx)
				card.scale = Vector2(0.0, 0.0)
				var tw := create_tween()
				tw.tween_interval(delay)
				tw.tween_property(card, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				delay += 0.14
	# Each public card must be visible even when no one can still act.
	if _round_actions_complete() and (_player_all_in or _count_active() > 1):
		_action_busy = true
		if not (await _finish_action_after(0.85 if _phase == Phase.RIVER else 0.53)): return
	_process_action_turn()

# Reuse the evaluator's complete rank and kickers. Prefer the board if it
# plays by itself. An uncontested pot must never imply a five-card hand.
static func _winning_cards(hole: Array, board: Array, score: Array) -> Array:
	if score.is_empty() or board.size() < 3:
		return []
	var cards := board + hole
	for a in range(cards.size() - 4):
		for b in range(a + 1, cards.size() - 3):
			for c in range(b + 1, cards.size() - 2):
				for d in range(c + 1, cards.size() - 1):
					for e in range(d + 1, cards.size()):
						var five := [cards[a], cards[b], cards[c], cards[d], cards[e]]
						if TH.best_hand(five) == score:
							return five
	return []


# Only compare hands that were actually tabled. A muck, a split or
# a side pot that Minjun won cannot turn into a fictional bad beat.
func _river_change(scores: Array, net: int) -> String:
	if _community.size() != 5 or scores[0].is_empty() or _winning_seats.size() != 1:
		return ""
	var before := _community.slice(0, 4)
	var mine := TH.best_hand(_hole + before)
	var ahead := true
	var behind := false
	for i in 2:
		if scores[i + 1].is_empty():
			continue
		var their := TH.best_hand(_opp[i].hole + before)
		ahead = ahead and mine > their
		behind = behind or mine < their
	if ahead and net < 0 and not _winning_seats.has(-1):
		return "river"
	if behind and net > 0 and _winning_seats.has(-1):
		return "comeback"
	return ""


func _remember_table(net: int, scores: Array) -> String:
	if _seated.is_empty():
		return ""
	var change := _river_change(scores, net)
	var observed := "quiet"
	if _player_folded:
		observed = "fold"
	elif _pushed:
		observed = "air" if _river_push and not scores[0].is_empty() and scores[0][0] == 0 else "push"
	var rival := ""
	var matched := 0
	for i in _seated.size():
		if _committed[i + 1] > matched:
			matched = _committed[i + 1]
			rival = _seated[i]
	REGULARS.record_hand(GameState.flags, _seated, net, _big_blind(), observed,
		_committed[0] > _forced_chips, change == "river", rival)
	return change


func _do_showdown() -> void:
	if not _enter_showdown_phase(): return

	# 승자 결정
	var uncontested := _count_active() == 1
	var scores: Array = [[], [], []]
	var payouts: Array = [0, 0, 0]
	for seat in 3:
		if (_player_folded if seat == 0 else bool(_opp[seat - 1]["folded"])):
			continue
		if uncontested:
			_winning_seats.append(seat - 1)
			payouts[seat] = _pot
			break
		var cards: Array = _hole if seat == 0 else _opp[seat - 1]["hole"]
		scores[seat] = TH.best_hand(cards + _community)
	if not uncontested:
		var result := TH.settle_pots(_committed, scores, _button)
		payouts = result.payouts
		for seat in result.winners:
			_winning_seats.append(int(seat) - 1)
	_player_stack += int(payouts[0])
	for i in 2:
		_opp[i]["stack"] += int(payouts[i + 1])
	var winner_idx := _winning_seats[0]
	var best_hand: Array = scores[winner_idx + 1]
	_last_winner_idx = winner_idx if _winning_seats.size() == 1 else -99
	_winning_five = _winning_cards(_hole if winner_idx == -1 else _opp[winner_idx]["hole"], _community, best_hand)
	var msg_parts: Array = []
	var hand_net := _player_stack - _hand_start_stack
	_net_session = _player_stack - _buy_in
	_record_hand_risk(hand_net)
	var change := _remember_table(hand_net, scores)
	var winner_name := _player_display_name() if winner_idx == -1 else _opp_name(winner_idx)
	if _winning_seats.size() > 1:
		var names := PackedStringArray()
		for i in _winning_seats:
			var who := _player_display_name() if i == -1 else _opp_name(i)
			names.append(who)
			msg_parts.append("%s %s" % [who, _fmt(int(payouts[i + 1]))])
		winner_name = " · ".join(names)
	elif winner_idx == -1:
		if uncontested:
			msg_parts.append(_tr("모두 폴드했다. 팟을 가져간다. +%s", "Everyone folded. The pot is yours. +%s") % _fmt(hand_net))
		else:
			msg_parts.append(_victory_template(_tr("%s으로 승리! +%s", "Won with %s! +%s")) % [TH.rank_name(best_hand[0]), _fmt(hand_net)])
	elif uncontested:
		msg_parts.append(_tr("%s가 팟을 가져갑니다 (모두 폴드)", "%s takes the pot (everyone folded)") % winner_name)
	else:
		msg_parts.append(_tr("%s가 이겼습니다 (%s)", "%s wins (%s)") % [winner_name, TH.rank_name(best_hand[0])])
	if hand_net > 0:
		_session_won += 1
		GameState.modify_hidden_stat("gambling_tendency", 3)
		AudioManager.play("chip_collect")
		AudioManager.play_casino_result(float(hand_net), maxf(float(_buy_in), 1.0), hand_net >= 1_000_000)
		_screen_flash(Color("#f0b429"), 0.22, 0.42)
	elif hand_net < 0:
		_session_lost += 1
		if not FULL_STORY_FLOW.is_full_run():
			GameState.modify_hidden_stat("addiction_tendency", 2)
		AudioManager.play_casino_result(float(hand_net), maxf(float(_buy_in), 1.0))
		_screen_flash(Color("#d73a49"), 0.22, 0.38)
		_shake_node(_content_root, 8.0, 0.28)

	var hand_rank_name: String = TH.rank_name(best_hand[0]) if not best_hand.is_empty() else _action_label("fold")
	_showdown_title = _tr("%s 승리", "%s Wins") % winner_name
	_showdown_detail = _tr("%s · POT %s 정산", "%s · POT %s settled") % [hand_rank_name, _fmt(_pot)]
	if _winning_seats.size() > 1:
		_showdown_title = REGULARS.word("split")
	_showdown_net = hand_net
	_hand_history.append({
		"won": hand_net > 0,
		"net": hand_net,
		"hand": hand_rank_name,
	})
	if _hand_history.size() > 8:
		_hand_history.pop_front()

	_render_table()
	if not uncontested:
		_play_card_flip_sequence(2 * (_count_active() - int(not _player_folded)), 0.08)
	var highlight := _phase_banner_label("SHOWDOWN")
	if not change.is_empty():
		highlight = REGULARS.word(change)
		msg_parts.push_front(highlight + "  ")
	elif absi(hand_net) >= 8 * _big_blind():
		highlight = REGULARS.word("large")
	_show_table_banner(highlight, Readout.Brand.GOLD, 0.90)
	_set_msg(" ".join(msg_parts))
	# Keep full-width showdown text inside the clipping viewport.
	_pulse_node(_community_row, 1.05, 0.28)
	_pulse_node(_hole_row, 1.07, 0.30)
	_pulse_node(_table_surface, 1.015, 0.34)
	var reveal_delay := 0.0
	if uncontested or _reduced:
		_show_showdown_buttons()
		return
	for row in _opp_card_rows:
		if not is_instance_valid(row):
			continue
		for card in row.get_children():
			card.scale = Vector2(0.08, 1.0)
			var tw := create_tween()
			tw.tween_interval(reveal_delay)
			tw.tween_property(card, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "scale", Vector2(1.0, 1.0), 0.10)
			reveal_delay += 0.08
	_show_showdown_buttons()

func _show_showdown_buttons() -> void:
	for ch in _action_panel.get_children():
		_action_panel.remove_child(ch)
		ch.queue_free()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_panel.add_child(vbox)
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)
	var next_btn := _make_btn(_tr("다음 핸드", "Next Hand"), func(): _start_hand(), "#1a3a1a")
	next_btn.custom_minimum_size = Vector2(100, 36)
	if _should_show_pad_cursor():
		_mark_pad_button(next_btn)
	btn_row.add_child(next_btn)
	var leave_btn := _make_btn(_tr("자리를 뜬다", "Leave Seat"), _leave_mid, "#2a1a1a")
	leave_btn.custom_minimum_size = Vector2(100, 36)
	btn_row.add_child(leave_btn)
	_add_pad_hint(vbox, _showdown_legend)

# ── 결과 화면 ─────────────────────────────────────────────────────
func _record_hand_risk(net: int) -> void:
	if not FULL_STORY_FLOW.is_full_run():
		return
	# Cash does not move until checkout. Only the stack less the original
	# buy-in is cashable profit. A fold with just forced blinds is neutral.
	Risk.remember_peak(GameState.get_total_asset_value() + (_player_stack - _buy_in))
	if _committed[0] <= _forced_chips:
		return
	var row := Risk.evening(Risk.CLUB)
	var exposed := roundi(GameState.money) + (_hand_start_stack - _buy_in) - _committed[0]
	# An immediate return on the same blind level can carry across one
	# monthly bill. Moving to a different stake tier is a separate choice.
	if not _risk_started:
		var prev: Dictionary = GameState.flags.get(REGULARS.STATE_FLAG, {}).get("checkout", {})
		var gap := int(GameState.turn) - int(prev.get("week", -100))
		if not prev.is_empty():
			row.last_loss = int(prev.loss) if gap >= 0 and gap <= 4 and int(prev.level) == _blind_scale else 0
	Risk.settle_outside(row, _buy_in if not _risk_started else 0, net, not _risk_started, exposed)
	_risk_started = true


func _show_result_screen() -> void:
	var live_fold := _is_player_action_waiting()
	if not _enter_result_phase(): return
	if live_fold:
		_player_folded = true
		_record_hand_risk(_player_stack - _hand_start_stack)
		_remember_table(_player_stack - _hand_start_stack, [[], [], []])
	_clear_content()
	var vb := _content_vbox()

	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	var receipt := PanelContainer.new()
	receipt.material = UIStyle.ui_material_for("document")
	receipt.custom_minimum_size.x = 360
	receipt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var paper := _holdem_panel_style("#ded3bc", "#a9997c", 1.0, 1, 2)
	paper.content_margin_left = 24
	paper.content_margin_right = 24
	paper.content_margin_top = 14
	paper.content_margin_bottom = 14
	receipt.add_theme_stylebox_override("panel", paper)
	vb.add_child(receipt)
	var slip := VBoxContainer.new()
	slip.add_theme_constant_override("separation", 8)
	receipt.add_child(slip)
	var title := Label.new()
	title.text = _tr("칩 교환 영수증", "Cash-out receipt")
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#3a3a2a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(title, true)
	slip.add_child(title)

	var played_lbl := Label.new()
	played_lbl.text = _tr("%d핸드 플레이", "%d hands played") % _hands_played
	played_lbl.add_theme_font_size_override("font_size", 16)
	played_lbl.add_theme_color_override("font_color", Color("#444b53"))
	played_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(played_lbl)
	slip.add_child(played_lbl)

	var exchange := Readout.grid(slip)
	for pair in [[Readout.word("buyin"), _buy_in], [Readout.word("cashout"), _player_stack]]:
		Readout.entry(exchange, pair[0], _fmt(pair[1]), Readout.Brand.INK, 17)
	for cell in exchange.get_children(): UIStyle.override_color(cell, "font_color", Readout.Brand.INK)

	var net := _player_stack - _buy_in
	var net_lbl := Label.new()
	net_lbl.text = _signed_fmt(net)
	net_lbl.add_theme_font_size_override("font_size", 22)
	net_lbl.add_theme_color_override("font_color", Color("#2a3a2a") if net >= 0 else Color("#6f3a3a"))
	net_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(net_lbl, true)
	slip.add_child(net_lbl)
	_pulse_node(net_lbl, 1.12, 0.34)


	# GameState 반영
	if _risk_started:
		var row := Risk.evening(Risk.CLUB)
		row.last_loss = _buy_in if net < 0 else 0
		REGULARS.state(GameState.flags).checkout = {"week":int(GameState.turn), "level":_blind_scale, "loss":row.last_loss}
	GameState.add_money(float(_player_stack - _buy_in))
	if net > 0:
		GameState.add_log(_tr("홀덤 클럽에서 %s 땄다.", "Won %s at the hold'em club.") % _fmt(net), "money")
		GameState.modify_hidden_stat("gambling_tendency", 5)
		if not FULL_STORY_FLOW.is_full_run() and GameState.addiction_tendency < 50:
			GameState.modify_hidden_stat("addiction_tendency", 3)
	elif net < 0:
		GameState.add_log(_tr("홀덤 클럽에서 %s 잃었다.", "Lost %s at the hold'em club.") % _fmt(-net), "money")
		GameState.modify_hidden_stat("stress", 5)
		if not FULL_STORY_FLOW.is_full_run() and net < -200_000:
			GameState.modify_hidden_stat("addiction_tendency", 4)
	# 마스터리 기록
	MetaProgression.record_minigame_play("holdem", _hands_played)
	_record_regulars_visit(vb)

	var close_btn := _make_btn(_tr("돌아가기", "Return"), _leave, "#1a2a3a")
	close_btn.custom_minimum_size = Vector2(240, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if _should_show_pad_cursor():
		_mark_pad_button(close_btn)
	vb.add_child(close_btn)
	_add_pad_hint(vb, _result_legend)

func _leave_mid() -> void:
	# Leaving on a live turn folds. Once all-in or waiting for an opponent,
	# the seat must receive its share before it can cash out.
	if _phase != Phase.SHOWDOWN and not _is_player_action_waiting():
		return
	_show_result_screen()

func _close_session() -> void:
	if _debt_scene_open:
		_debt_scene_open = false
		_clear_landing()
		BGMPlayer.update_idle_ambience()
	BGMPlayer.leave_activity_ambience("holdem", true)
	visible = false
	AudioManager.play_ui_close()
	SaveManager.close_wager_visit()
	closed.emit()

func get_session_summary() -> Dictionary:
	return {
		"game_id": "holdem",
		"rounds": _hands_played,
		"net": GameState.money - _entry_balance,
	}

# ── UI 헬퍼 ───────────────────────────────────────────────────────
var _debt_view: ColorRect
var _landing_art: TextureRect
var _landing_panel: PanelContainer
var _landing_buttons: Array[Button] = []
var _content_root: Control

func _build_ui() -> void:
	# 배경 이미지 (이미지 있으면 위에, 없으면 단색만)
	const _BG_HOLDEM = "res://assets/backgrounds/holdem_club_interior.png"
	var base_bg := ColorRect.new()
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.color = Color("#070a0e")
	base_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_bg)
	if ResourceLoader.exists(_BG_HOLDEM):
		var bg_img := TextureRect.new()
		bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_img.stretch_mode = TextureRect.STRETCH_SCALE
		bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_img.texture = load(_BG_HOLDEM) as Texture2D
		bg_img.modulate = Color(1, 1, 1, 0.3)
		add_child(bg_img)
	var bg := ColorRect.new()
	var _bg_color := Color("#070a0e")
	_bg_color.a = 0.8 if ResourceLoader.exists(_BG_HOLDEM) else 1.0
	bg.color = _bg_color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_content_root = Control.new()
	_content_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.add_child(_content_root)

	_flash_layer = ColorRect.new()
	_flash_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_layer.color = Color(1, 1, 1, 1)
	_flash_layer.modulate = Color(1, 1, 1, 0.0)
	_flash_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_layer.z_index = 80
	add_child(_flash_layer)

func _clear_content() -> void:
	if not is_instance_valid(_content_root): return
	_content_root.custom_minimum_size.y = 0
	for ch in _content_root.get_children():
		_content_root.remove_child(ch)
		ch.queue_free()

func _content_vbox() -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_content_root.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	margin.add_child(vb)
	margin.minimum_size_changed.connect(func():
		if margin.is_inside_tree():
			_content_root.custom_minimum_size.y = margin.get_combined_minimum_size().y)
	return vb

func _set_msg(text: String) -> void:
	if is_instance_valid(_msg_lbl):
		_msg_lbl.text = text

func _card_label(card: Dictionary, highlight := false) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(60, 80)

	if CARD_FRONT_TEX != null:
		var tex := TextureRect.new()
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.texture = CARD_FRONT_TEX
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_SCALE
		root.add_child(tex)
	else:
		var panel := Panel.new()
		panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#f8f4e8") if not highlight else Color("#fff8e0")
		st.border_color = Color("#f0b429") if highlight else Color("#c0b090")
		st.set_border_width_all(1 if not highlight else 2)
		st.set_corner_radius_all(5)
		panel.add_theme_stylebox_override("panel", st)
		root.add_child(panel)

	if highlight:
		var ring := Panel.new()
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		var ring_st := StyleBoxFlat.new()
		ring_st.bg_color = Color(1.0, 0.92, 0.45, 0.10)
		ring_st.border_color = Color("#f0b429")
		ring_st.set_border_width_all(4)
		ring_st.shadow_color = Color(Readout.Brand.GOLD, 0.54)
		ring_st.shadow_size = 6
		ring_st.set_corner_radius_all(5)
		ring.add_theme_stylebox_override("panel", ring_st)
		root.add_child(ring)

	var lbl := Label.new()
	lbl.text = TH.VAL_NAMES[int(card["value"])] + "\n" + TH.SUITS[int(card["suit"])]
	UIStyle.override_color(lbl, "font_color", Color("#b4232c") if int(card["suit"]) in [1, 2] else Color("#141827"))
	if not _winning_five.is_empty() and not highlight:
		root.modulate = Color(0.66, 0.69, 0.71)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 24)
	if _font_bold: lbl.add_theme_font_override("font", _font_bold)
	root.add_child(lbl)
	return root

func _card_back() -> Control:
	# 이미지 카드 뒷면 (로드 실패 시 절차적 패널로 폴백)
	if CARD_BACK_TEX != null:
		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(60, 80)
		tex.texture = CARD_BACK_TEX
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return tex
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(38, 52)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#1a3a5a")
	st.border_color = Color("#2a5a8a")
	st.set_border_width_all(1)
	st.set_corner_radius_all(5)
	panel.add_theme_stylebox_override("panel", st)
	var lbl := Label.new()
	lbl.text = "🂠"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 18)
	panel.add_child(lbl)
	return panel

func _card_placeholder() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(60, 80)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#0a1520")
	st.border_color = Color("#1a2530")
	st.set_border_width_all(1)
	st.set_corner_radius_all(5)
	panel.add_theme_stylebox_override("panel", st)
	return panel

func _make_btn(text: String, callback: Callable, bg_color: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg_color)
	st.set_corner_radius_all(6)
	st.content_margin_top = 5
	st.content_margin_bottom = 5
	var hover_st := st.duplicate()
	hover_st.bg_color = Color(bg_color).lightened(0.15)
	var focus_st := st.duplicate()
	focus_st.border_color = Color("#f0b429")
	focus_st.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hover_st)
	btn.add_theme_stylebox_override("pressed", hover_st)
	btn.add_theme_stylebox_override("focus", focus_st)
	btn.add_theme_color_override("font_color", Color("#e8eaf0"))
	btn.add_theme_font_size_override("font_size", 18)
	if _font: btn.add_theme_font_override("font", _font)
	btn.pressed.connect(callback)
	return btn

func _buyin_legend() -> String:
	return ControllerHints.legend(_tr(
		"[%s] 시작  [%s/%s] 바이인 −/+  [%s] 바이인 +  [%s] 규칙  [%s] 나가기",
		"[%s] Start  [%s/%s] Buy-In −/+  [%s] Buy-In +  [%s] Rules  [%s] Leave"
	) % [
		ControllerHints.south(),
		ControllerHints.trigger_l(),
		ControllerHints.trigger_r(),
		ControllerHints.west(),
		ControllerHints.north(),
		ControllerHints.east(),
	])

func _action_legend() -> String:
	return ControllerHints.legend(_tr(
		"[%s/%s/%s/%s] 액션  [%s] 확정  [%s] 규칙  [%s] 나가기",
		"[%s/%s/%s/%s] Action  [%s] Confirm  [%s] Rules  [%s] Leave"
	) % [
		"D-pad",
		ControllerHints.shoulder_l(),
		ControllerHints.shoulder_r(),
		ControllerHints.west(),
		ControllerHints.south(),
		ControllerHints.north(),
		ControllerHints.east(),
	])

func _showdown_legend() -> String:
	return ControllerHints.legend(_tr(
		"[%s] 다음 핸드  [%s] 규칙  [%s] 나가기",
		"[%s] Next Hand  [%s] Rules  [%s] Leave"
	) % [ControllerHints.south(), ControllerHints.north(), ControllerHints.east()])

func _result_legend() -> String:
	return ControllerHints.legend(_tr(
		"[%s] 돌아가기  [%s] 나가기",
		"[%s] Return  [%s] Exit"
	) % [ControllerHints.south(), ControllerHints.east()])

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
		flat.bg_color = Readout.Brand.GOLD
		flat.border_color = Color.WHITE
		flat.set_border_width_all(3)
		for key in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
			UIStyle.override_color(btn, key, Readout.Brand.INK)
		for child in btn.get_children():
			if child is Label:
				UIStyle.override_color(child, "font_color", Readout.Brand.INK)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_stylebox_override("disabled", st)

func _flash_message(text: String) -> void:
	AudioManager.play("click")
	_show_table_banner(text, Color("#e85d5d"), 0.70)

func _sep() -> HSeparator:
	var s := HSeparator.new()
	s.add_theme_color_override("color", Color("#1a2030"))
	return s

func _fmt(amount) -> String:
	return LocaleManager.format_whole_won(int(amount))

func _signed_fmt(amount: int) -> String:
	if amount >= 0:
		return "+%s" % _fmt(amount)
	return "-%s" % _fmt(abs(amount))

func _holdem_panel_style(bg: String, border: String, alpha: float, border_width: int, radius: int) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg)
	st.bg_color.a = alpha
	st.border_color = Color(border)
	st.set_border_width_all(border_width)
	st.set_corner_radius_all(radius)
	return st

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
	var ctrl := node as Control
	var base := ctrl.scale
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", base * scale_to, duration * 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", base, duration * 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _show_table_banner(text: String, color: Color, duration: float = 0.55) -> void:
	if text.is_empty():
		return
	for child in get_children():
		if child is Control and child.get_meta(&"holdem_table_banner", false) == true:
			child.hide()
	var root_size := size
	if root_size.x <= 1.0 or root_size.y <= 1.0:
		root_size = get_viewport_rect().size
	var panel := PanelContainer.new()
	panel.set_meta(&"holdem_table_banner", true)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 75
	panel.size = Vector2(minf(360.0, root_size.x - 48.0), 54.0)
	panel.position = Vector2((root_size.x - panel.size.x) * 0.5, root_size.y - panel.size.y - 24.0)
	panel.modulate = Color(1, 1, 1, 0.0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.02, 0.03, 0.04, 0.82)
	st.border_color = color
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", color)
	_f(lbl, true)
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(lbl)
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.08)
	tw.tween_interval(duration)
	tw.tween_property(panel, "modulate:a", 0.0, 0.18)
	tw.tween_callback(panel.queue_free)

func _spawn_chip_burst(color: Color, center_ratio: Vector2 = Vector2(0.5, 0.5), count: int = 5) -> void:
	var root_size := size
	if root_size.x <= 1.0 or root_size.y <= 1.0:
		root_size = get_viewport_rect().size
	var center := Vector2(root_size.x * center_ratio.x, root_size.y * center_ratio.y)
	for i in range(count):
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.z_index = 74
		var chip_size := randf_range(10.0, 16.0)
		chip.size = Vector2(chip_size, chip_size)
		chip.position = center + Vector2(randf_range(-42.0, 42.0), randf_range(-18.0, 18.0))
		var st := StyleBoxFlat.new()
		st.bg_color = color.darkened(randf_range(0.0, 0.18))
		st.border_color = Color("#fff3b0")
		st.set_border_width_all(1)
		st.set_corner_radius_all(99)
		chip.add_theme_stylebox_override("panel", st)
		add_child(chip)
		var end := center + Vector2(randf_range(-70.0, 70.0), randf_range(-72.0, -26.0))
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(chip, "position", end, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(chip, "modulate:a", 0.0, 0.34).set_delay(0.08)
		tw.tween_property(chip, "scale", Vector2(0.55, 0.55), 0.34)
		tw.set_parallel(false)
		tw.tween_callback(chip.queue_free)

func _play_card_sound_sequence(count: int, gap: float = 0.08) -> void:
	for i in range(count):
		AudioManager.play_delayed_varied("card_deal", float(i) * gap, -8.0, 0.94, 1.07)

func _play_card_flip_sequence(count: int, gap: float = 0.08) -> void:
	for i in range(count):
		AudioManager.play_delayed_varied("card_flip", float(i) * gap, -11.0, 0.95, 1.06)

func _seat_can_bet(who: int) -> bool:
	if who == 0:
		return not _player_folded and _player_stack > 0
	return not _opp[who - 1]["folded"] and int(_opp[who - 1]["stack"]) > 0

func _reset_round_actions() -> void:
	_acted_at.clear()
	_last_full_raise = _big_blind()
	_round_pending.assign([0, 1, 2])

func _record_round_action(who: int, previous_max: int) -> void:
	if _max_bet > previous_max:
		_last_full_raise = maxi(_last_full_raise, _max_bet - previous_max)
		_round_pending.assign([0, 1, 2])
	_acted_at[who] = _max_bet
	_round_pending.erase(who)

func _round_actions_complete() -> bool:
	var actionable: Array[int] = []
	for who in range(3):
		if _seat_can_bet(who):
			actionable.append(who)
	# 응답할 상대 잔액이 없으면 추가 베팅하지 않는다. 미납 콜은 기존 금액 검사에서 기다린다.
	if actionable.size() <= 1:
		return true
	for who in actionable:
		if _round_pending.has(who):
			return false
	return true

# 각 비동기 행동은 자기 세대만 이어간다. 저장 상태가 아닌 overlay 수명 상태다.
var _action_generation: int = 0
var _action_busy: bool = false

func _invalidate_action_flow() -> void:
	_action_generation += 1
	_action_busy = false

func _can_process_betting() -> bool:
	return visible and not _action_busy and _phase in [Phase.PREFLOP, Phase.FLOP, Phase.TURN, Phase.RIVER]

func open() -> void:
	if not preload("res://systems/BuildFlavor.gd").venue_available_in_build("holdem"):
		return
	if visible: return
	_invalidate_action_flow()
	_apply_stake_ladder()
	_open_session()
	_seat_regulars()
	if _debt_scene_open:
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.clear_ambience_immediate()
	else:
		_enter_table_setup()
		AudioManager.play("tab_open", -4.0)

func _enter_table_setup() -> void:
	BGMPlayer.enter_activity_ambience("holdem", "holdem")
	_show_buyin_screen()
	TutorialOverlay.maybe_show("holdem", self)

func _start_hand() -> void:
	if not visible or _action_busy or _phase not in [Phase.SETUP, Phase.SHOWDOWN]: return
	if _phase == Phase.SETUP:
		if _buy_in not in _affordable_buyins(): return
		_blind_scale = int(_tables.get(_buy_in, 1))
		if _buy_in * 2 > GameState.money and _armed_buyin != _buy_in:
			_armed_buyin = _buy_in
			_show_buyin_screen()
			return
	if (_phase == Phase.SETUP or _player_stack >= _big_blind()) and not Room.accept_wager(self):
		return
	if _phase == Phase.SETUP:
		_armed_buyin = 0
		# Scrolling past the high table or leaving the buy-in screen is not a visit.
		if _blind_scale > 1 and FULL_STORY_FLOW.is_full_run():
			STAKE_LADDER.note_open("holdem", GameState.flags, int(GameState.turn), float(GameState.money))
	_invalidate_action_flow()
	_deal_next_hand()

func _begin_player_action() -> bool:
	if not _is_player_action_waiting(): return false
	_action_busy = true
	AudioManager.play("click")
	return true

func _do_ai_action(opp_idx: int) -> void:
	if not _can_process_betting() or opp_idx < 0 or opp_idx >= _opp.size(): return
	if _turn_order.is_empty() or _turn_order[_action_idx % _turn_order.size()] != opp_idx + 1: return
	if not _seat_can_bet(opp_idx + 1): return
	_action_busy = true
	_commit_ai_action(opp_idx)

func _finish_action_after(seconds: float) -> bool:
	var generation := _action_generation
	await get_tree().create_timer(seconds).timeout
	if generation != _action_generation or not visible or _phase not in [Phase.PREFLOP, Phase.FLOP, Phase.TURN, Phase.RIVER]: return false
	_action_busy = false
	return true

func _enter_showdown_phase() -> bool:
	if not _can_process_betting(): return false
	_invalidate_action_flow()
	_phase = Phase.SHOWDOWN
	return true

func _enter_result_phase() -> bool:
	if not visible or _phase == Phase.RESULT: return false
	_invalidate_action_flow()
	_phase = Phase.RESULT
	return true

func _leave() -> void:
	if not visible or _phase not in [Phase.SETUP, Phase.RESULT]: return
	_invalidate_action_flow()
	_close_session()

func _phase_banner_label(token: String) -> String:
	match token:
		"NEW HAND": return _tr("새 핸드", "New Hand").to_upper()
		"FLOP": return _tr("플랍", "Flop").to_upper()
		"TURN": return _tr("턴", "Turn").to_upper()
		"RIVER": return _tr("리버", "River").to_upper()
		"SHOWDOWN": return _tr("쇼다운", "Showdown").to_upper()
	return token

func _victory_template(template: String) -> String:
	# Preserve the translation lookup key; all built-in KO ranks take 로, including 트리플.
	return template.replace("%s으로", "%s로") if LocaleManager.is_korean() else template


# ── ORDER-840 G2: regulars ────────────────────────────────────────
func _seat_regulars() -> void:
	_seated = []
	_debt_scene_open = false
	_visit_recorded = false
	_debt_after = ""
	for o in _opp:
		o["regular_id"] = ""
		o.erase("bluff_rate")
	if not FULL_STORY_FLOW.is_full_run():
		return
	_tell_rng.randomize()
	_seated = REGULARS.seat(GameState.flags, int(GameState.turn))
	_apply_seated()
	if REGULARS.debt_due(GameState.flags, _seated, int(GameState.turn)):
		_show_debt_scene()

func _apply_seated() -> void:
	for i in range(_opp.size()):
		if i >= _seated.size():
			continue
		var r: Dictionary = REGULARS.regular(str(_seated[i]))
		_opp[i]["regular_id"] = str(_seated[i])
		_opp[i]["aggression"] = float(r.get("aggression", 0.4))
		_opp[i]["bluff_rate"] = float(r.get("bluff_rate", -1.0))

func _add_regulars_notebook(vb: VBoxContainer, shown: Array[String]) -> void:
	# Changing the stake rebuilds the screen. Keep the message until this visit ends.
	if REGULARS.debt_news_due(GameState.flags, int(GameState.turn)):
		var st := REGULARS.state(GameState.flags)
		var news := _tr("클럽 사람에게 들었다. 윤 사장 번호가 바뀌었다고. 그날 계단참이 가끔 생각난다.",
			"Someone at the club says Boss Yoon changed his number. Minjun still thinks about that night on the stairs.")
		if int(st.get("lent", 0)) > 0:
			news = _tr("클럽 사람에게 들었다. 윤 사장 번호가 바뀌었다고. 수첩 맨 뒤에 적어 둔 %s은 아직 거기 있다.",
				"Someone at the club says Boss Yoon changed his number. The %s written on the last page of the notebook is still there.") % _fmt(int(st["lent"]))
		_debt_after = news
		REGULARS.mark_news_shown(GameState.flags)
	if not _debt_after.is_empty():
		var notice := UIStyle.make_wrap_label(_debt_after, 17, Readout.Brand.GOLD.to_html())
		notice.name = "RegularsNews"
		vb.add_child(notice)
	var notes: Array[String] = []
	for rid in REGULARS.ids():
		var reason := str((REGULARS.state(GameState.flags)["gone"] as Dictionary).get(rid, ""))
		if reason != "":
			notes.append(REGULARS.gone_line(rid, reason))
		for k in range(REGULARS.tells_known(GameState.flags, rid)):
			var note := REGULARS.tell_note(rid, k)
			if not shown.has(note):
				notes.append(note)
	if notes.is_empty() and shown.is_empty():
		return
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	vb.add_child(columns)
	if not shown.is_empty():
		_add_notes_column(columns, _tr("맞은편 단골 · 지난번 수첩", "Across the table · from your notebook"), shown, "SeatedRegularNotes")
	if not notes.is_empty():
		_add_notes_column(columns, _tr("수첩", "Notebook"), notes, "OtherRegularNotes")


func _add_notes_column(row: HBoxContainer, heading: String, entries: Array[String], key: String) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	column.add_child(UIStyle.make_wrap_label(heading, 16, UIStyle.C_TEXT_PRIMARY, true))
	var notes := UIStyle.make_wrap_label("\n".join(entries), 16, UIStyle.C_TEXT_SECONDARY)
	notes.name = key
	column.add_child(notes)


func _record_regulars_visit(vb: VBoxContainer) -> void:
	if _seated.is_empty() or _visit_recorded:
		return
	_visit_recorded = true
	var learned := REGULARS.record_visit(GameState.flags, _seated, _hands_played)
	var lines: Array = []
	for note in learned:
		lines.append(_tr("수첩에 한 줄 적었다: %s", "A line goes into the notebook: %s") % str(note))
	var book := REGULARS.state(GameState.flags)
	var counted := _hands_played >= int(REGULARS.ledger().min_hands_for_visit)
	if counted and REGULARS.quit_due(GameState.flags, _seated, int(GameState.turn)):
		REGULARS.settle_quit(GameState.flags, int(GameState.turn))
		lines.append(_tr("한 선생이 칩을 정리하며 말했다. \"저 오늘로 그만해요. 계산은 맞는데, 집에 가는 길이 안 맞더라고요.\" 그녀는 자기 수첩에서 한 장을 찢어 민준 앞에 두고 갔다. 숫자는 없고 날짜만 적혀 있었다.",
			"Ms. Han squares her chips. \"This is my last night. The math works. The way home doesn't.\" She tears a page from her own notebook and leaves it in front of Minjun. No numbers, only dates."))
	elif counted and _seated.has("han_teacher") and GameState.turn >= 145 and not book.get("last_page", false) \
			and REGULARS.visits(GameState.flags, "han_teacher") >= 4 and int(book.gone_turn.get("yoon_boss", -1)) != GameState.turn:
		book.last_page = true
		lines.append(REGULARS.word("last_page"))
	if lines.is_empty():
		return
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content = true
	lbl.scroll_active = false
	lbl.text = "[color=#9aa8b8]%s[/color]" % "\n\n".join(lines)
	lbl.add_theme_font_size_override("normal_font_size", 16)
	_f(lbl)
	vb.add_child(lbl)

func _show_debt_scene() -> void:
	_phase = Phase.SETUP
	_debt_scene_open = true
	_clear_content()
	_debt_view = ColorRect.new()
	_debt_view.color = Color("#08090d")
	_debt_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_debt_view)
	_landing_art = TextureRect.new()
	_landing_art.texture = ModLoader.load_texture(ImageRegistry.get_cg("yoon_landing"))
	_landing_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_landing_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_landing_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debt_view.add_child(_landing_art)
	_landing_panel = PanelContainer.new()
	_landing_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_landing_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var paper := _holdem_panel_style("#101216", "#49505a", 0.96, 1, 2)
	paper.content_margin_left = 32
	paper.content_margin_right = 32
	paper.content_margin_top = 16
	paper.content_margin_bottom = 16
	_landing_panel.add_theme_stylebox_override("panel", paper)
	_debt_view.add_child(_landing_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_landing_panel.add_child(vb)
	var prose := RichTextLabel.new()
	prose.bbcode_enabled = true
	prose.fit_content = true
	prose.scroll_active = false
	prose.text = "[color=#c0c8d0]%s[/color]" % _tr(
		"윤 사장은 오늘 테이블에 앉지 않았다. 계단참에서 불 꺼진 담배를 물고 기다리고 있었다.\n\"민준 씨, 딱 한 번만. 다음 주에 메꿔. 내가 언제 안 갚은 적 있어?\"\n늘 풀어 놓던 시계가 그의 손목에 없다.",
		"Boss Yoon isn't at the table tonight. He is waiting on the stairs with an unlit cigarette.\n\"Minjun, just this once. I'll cover it next week. When have I ever not paid?\"\nThe watch he always takes off at the table is not on his wrist.")
	prose.add_theme_font_size_override("normal_font_size", 17)
	_f(prose)
	vb.add_child(prose)
	vb.add_child(_sep())
	var loan := REGULARS.loan_amount()
	var lend := _make_btn(_tr("%s 빌려준다", "Lend him %s") % _fmt(loan), func(): _resolve_debt(true), "#242930")
	lend.disabled = GameState.money < float(loan)
	var refuse := _make_btn(_tr("못 빌려준다고 말한다", "Tell him no"), func(): _resolve_debt(false), "#242930")
	_landing_buttons.assign([lend, refuse])
	for i in _landing_buttons.size():
		var button := _landing_buttons[i]
		button.custom_minimum_size.y = 40
		button.add_theme_font_size_override("font_size", 16)
		button.mouse_entered.connect(_select_landing_choice.bind(i))
		vb.add_child(button)
	_select_landing_choice(_debt_choice_idx if not lend.disabled else 1)
	get_window().size_changed.connect(_layout_landing)
	_debt_view.resized.connect(_layout_landing)
	_landing_panel.resized.connect(_layout_landing)
	_layout_landing()

func _layout_landing() -> void:
	if not is_instance_valid(_debt_view):
		return
	var extent := _debt_view.size
	if minf(extent.x, get_window().size.x) < 1100:
		var width := extent.x * 0.69
		var height := width * 992.0 / 1586.0
		_landing_art.size = Vector2(width, height)
		_landing_art.position = Vector2((extent.x - width) / 2, extent.y - _landing_panel.size.y - height)
	else:
		_landing_art.position = Vector2.ZERO
		_landing_art.size = extent

func _select_landing_choice(index: int) -> void:
	if _landing_buttons[index].disabled:
		return
	_debt_choice_idx = index
	for i in _landing_buttons.size():
		var button := _landing_buttons[i]
		var style := button.get_theme_stylebox("hover" if i == index else "pressed").duplicate() as StyleBoxFlat
		style.bg_color = Color("#343b45") if i == index else Color("#1c2026")
		style.border_color = Color("#dbe1e8")
		style.border_width_left = 4 if i == index else 0
		button.add_theme_stylebox_override("normal", style)

func _clear_landing() -> void:
	_landing_buttons.clear()
	if is_instance_valid(_debt_view):
		get_window().size_changed.disconnect(_layout_landing)
		remove_child(_debt_view)
		_debt_view.queue_free()
		_debt_view = null

func _debt_scene_input(event: InputEvent, major_direction: int) -> bool:
	if event.is_action_pressed("ui_cancel"):
		_resolve_debt(false)
		return true
	if event.is_action_pressed("ui_accept"):
		_resolve_debt(_debt_choice_idx == 0 and GameState.money >= float(REGULARS.loan_amount()))
		return true
	if major_direction != 0 or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_select_landing_choice(1 - _debt_choice_idx)
		return true
	return false

func _resolve_debt(lend: bool) -> void:
	if not _debt_scene_open:
		return
	_debt_scene_open = false
	_clear_landing()
	var lent := 0
	if lend and GameState.money >= float(REGULARS.loan_amount()):
		lent = REGULARS.loan_amount()
		GameState.add_money(-float(lent))
		# The loan is not a hand at the table: keep it out of the session net.
		_entry_balance -= float(lent)
		GameState.add_log(_tr("윤 사장에게 %s을 빌려줬다.", "Lent Boss Yoon %s.") % _fmt(lent), "money")
	REGULARS.settle_debt(GameState.flags, int(GameState.turn), lent)
	AudioManager.play("click")
	var after := _tr("\"그래, 그렇지.\" 윤 사장은 웃었다. 웃는 얼굴로 계단을 내려갔다.",
		"\"Sure. Of course.\" Boss Yoon smiles, and goes down the stairs still smiling.")
	if lent > 0:
		after = _tr("윤 사장은 봉투를 두 번 접어 안주머니에 넣었다. \"다음 주.\" 그 말을 하고 계단을 내려갔다.",
			"Boss Yoon folds the envelope twice and puts it in his inside pocket. \"Next week.\" Then he goes down the stairs.")
	_debt_after = after
	_seated = REGULARS.seat(GameState.flags, int(GameState.turn))
	_apply_seated()
	_enter_table_setup()
