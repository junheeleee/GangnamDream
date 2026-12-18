extends Control
var wallet := preload("res://systems/CasinoWallet.gd").new()
const FloorLights := preload("res://scenes/JeongseonCasino.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## BlackjackTable — 정선 카지노 블랙잭 테이블.
## Blackjack 모델(순수 수학) 위에 히트/스탠드/더블/스플릿 UI.
## 기본전략 힌트 표시 → "공부하면 EV 올라간다"를 실감하게.

signal closed

const BJ := preload("res://systems/Blackjack.gd")
const CARD_BACK_TEX := preload("res://assets/ui/card_back.png")
const CARD_FRONT_TEX := preload("res://assets/ui/card_front_base.svg")
const CHIP_TEX_BY_STAKE := {
	10_000: preload("res://assets/ui/chips/chip_10k.svg"),
	50_000: preload("res://assets/ui/chips/chip_50k.svg"),
	100_000: preload("res://assets/ui/chips/chip_100k.svg"),
	500_000: preload("res://assets/ui/chips/chip_500k.svg"),
	1_000_000: preload("res://assets/ui/chips/chip_1m.svg"),
}

enum Phase { BETTING, PLAYER_TURN, DEALER_TURN, RESULT }

const BJ_PAYOUT    := 1.5   # 블랙잭 3:2
const WIN_PAYOUT   := 1.0   # 일반 승 1:1
const PUSH_RETURN  := 1.0   # 타이: 베팅 반환
const SHOE_CUT     := 0.25

const STAKE_OPTIONS := [10_000, 50_000, 100_000, 500_000, 1_000_000]
const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")
const STAKE_LADDER := preload("res://systems/GambleStakeLadder.gd")
## ORDER-840 G3: Old Kwak's basic-strategy sheet. Learned once in a full run
## after three Jeongseon visits; it turns on the table's judgement aid.
const STRATEGY_LEARNED_FLAG := "blackjack_strategy_learned"
const STRATEGY_DECLINED_FLAG := "blackjack_strategy_declined"
const STRATEGY_LESSON_VISITS := 3
const PAD_ACTION_HIT := "hit"
const PAD_ACTION_STAND := "stand"
const PAD_ACTION_DOUBLE := "double"
const PAD_ACTION_SPLIT := "split"

# ── 상태 ──────────────────────────────────────────────────────
var _phase: int     = Phase.BETTING
var _shoe: Array    = []
var _dealer: Array  = []   # 딜러 핸드
var _player: Array  = []   # 플레이어 메인 핸드
var _split: Array   = []   # 스플릿 핸드 (비어있으면 스플릿 없음)
var _split_active: bool = false  # 현재 스플릿 핸드를 플레이 중
var _stake: int     = 100_000
var _session_stakes: Array = STAKE_OPTIONS.duplicate()
var _vip := false
var _lesson_open := false
var _lesson_choice_idx := 0
var _lesson_after := ""
var _dbl_down: bool = false
var _split_stake: int = 0  # 분할 패에 실제로 낸 총 원금 (더블 추가분 포함)

var _rounds: int    = 0
var _net: float     = 0.0
var _wins: int      = 0
var _losses: int    = 0
var _pushes: int    = 0
var _hand_history: Array = []  # 최근 10핸드

var _rng := RandomNumberGenerator.new()
var _pad_navigation_active: bool = false
var _pad_action_idx: int = 0

# UI
var _font: Font
var _font_bold: Font
var _content_root: Control
var _msg_lbl: RichTextLabel
var _hud_lbl: HBoxContainer
var _flash_layer: ColorRect

# ── 초기화 ────────────────────────────────────────────────────
func _ready() -> void:
	_rng.randomize()
	_load_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_skeleton()
	visible = false

func _load_fonts() -> void:
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()

func _f(n, bold := false) -> void:
	var ft = _font_bold if bold else _font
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
	_shoe = BJ.new_shoe(_rng)
	_rounds = 0; _net = 0.0; _wins = 0; _losses = 0; _pushes = 0
	_hand_history = []
	_phase = Phase.BETTING
	_pad_navigation_active = false
	_pad_action_idx = 0
	_apply_casino_ladder()
	visible = true
	if not wallet.practice:
		TutorialOverlay.maybe_show("blackjack", self)
	if _lesson_due():
		_show_lesson()
	else:
		_render()
	AudioManager.play("card_shuffle")

func _on_exit() -> void:
	if not visible:
		return
	if wallet.pending:
		return
	if _phase in [Phase.PLAYER_TURN, Phase.DEALER_TURN]:
		return
	if _rounds > 0:
		wallet.record_minigame_play("blackjack", _rounds)
	visible = false
	closed.emit()

func get_session_summary() -> Dictionary:
	return {
		"game_id": "blackjack",
		"rounds": _rounds,
		"net": _net,
	}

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
			or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("ui_cancel") \
			or ControllerHints.secondary_pressed(event) \
			or ControllerHints.details_pressed(event)
	if pad_navigation_event:
		_pad_navigation_active = true

	if _lesson_open:
		if _lesson_input(event, major_direction):
			get_viewport().set_input_as_handled()
		return
	var handled := false
	if major_direction != 0:
		if _phase == Phase.BETTING:
			handled = _pad_cycle_stake(major_direction)
		else:
			handled = true
	else:
		match _phase:
			Phase.BETTING:
				if event.is_action_pressed("ui_left"):
					handled = _pad_cycle_stake(-1)
				elif event.is_action_pressed("ui_right") or ControllerHints.secondary_pressed(event):
					handled = _pad_cycle_stake(1)
				elif event.is_action_pressed("ui_accept"):
					handled = _pad_deal()
				elif event.is_action_pressed("ui_cancel"):
					handled = _pad_exit()
				elif ControllerHints.details_pressed(event):
					handled = _pad_show_rules()
			Phase.PLAYER_TURN:
				if event.is_action_pressed("gd_tab_prev") or event.is_action_pressed("ui_left"):
					handled = _pad_move_action(-1)
				elif event.is_action_pressed("gd_tab_next") or event.is_action_pressed("ui_right") or ControllerHints.secondary_pressed(event):
					handled = _pad_move_action(1)
				elif event.is_action_pressed("ui_accept"):
					handled = _pad_accept_action()
				elif event.is_action_pressed("ui_cancel"):
					handled = _pad_exit()
				elif ControllerHints.details_pressed(event):
					handled = _pad_show_rules()
			Phase.RESULT:
				if event.is_action_pressed("ui_accept"):
					handled = _pad_next_hand()
				elif event.is_action_pressed("ui_cancel"):
					handled = _pad_exit()
				elif ControllerHints.details_pressed(event):
					handled = _pad_show_rules()
			_:
				if event.is_action_pressed("ui_cancel"):
					handled = _pad_exit()

	if handled:
		get_viewport().set_input_as_handled()

func _pad_cycle_stake(direction: int) -> bool:
	var affordable: Array[int] = []
	for s in _session_stakes:
		if wallet.money >= float(s):
			affordable.append(int(s))
	if affordable.is_empty():
		_flash(wallet.Sheet.line("short") if wallet.practice else _tr("현금 부족", "Insufficient cash"), "#e85d5d")
		return true
	var idx := affordable.find(_stake)
	if idx < 0:
		idx = 0
	var next_idx := clampi(idx + direction, 0, affordable.size() - 1)
	if next_idx == idx:
		return true
	_stake = int(affordable[next_idx])
	AudioManager.play("casino_coin")
	_flash(_tr("베팅 금액: %s", "Stake: %s") % wallet.label(float(_stake)), "#d8dbe8")
	_render()
	return true

func _pad_deal() -> bool:
	_deal()
	return true

func _pad_move_action(direction: int) -> bool:
	var actions := _available_pad_actions()
	if actions.is_empty():
		return true
	_pad_action_idx = int(posmod(_pad_action_idx + direction, actions.size()))
	_render()
	return true

func _pad_accept_action() -> bool:
	var actions := _available_pad_actions()
	if actions.is_empty():
		return true
	_sync_pad_action_idx(actions)
	var action := str(actions[_pad_action_idx])
	match action:
		PAD_ACTION_HIT:
			_hit()
		PAD_ACTION_STAND:
			_stand()
		PAD_ACTION_DOUBLE:
			_double_down()
		PAD_ACTION_SPLIT:
			_do_split()
	return true

func _pad_next_hand() -> bool:
	if wallet.stamped:
		return _pad_exit()
	_phase = Phase.BETTING
	_pad_action_idx = 0
	_render()
	return true

func _pad_exit() -> bool:
	_on_exit()
	return true

func _pad_show_rules() -> bool:
	AudioManager.play_ui_open()
	TutorialOverlay.force_show("blackjack", self)
	return true

func _should_show_pad_cursor() -> bool:
	return _pad_navigation_active or ControllerHints.is_pad_active()

# ── 딜 ──────────────────────────────────────────────────────
func _deal() -> void:
	if _phase != Phase.BETTING:
		return
	if wallet.money < float(_stake):
		_flash(wallet.Sheet.line("short") if wallet.practice else _tr("현금 부족", "Insufficient cash"), "#e85d5d"); return
	if not wallet.authorize(self, _stake, _deal):
		return
	if BJ.shoe_remaining_ratio(_shoe) < SHOE_CUT:
		_shoe = BJ.new_shoe(_rng)
		AudioManager.play("card_shuffle")
		_flash(_tr("🔀 슈 리셔플", "🔀 Shoe reshuffled"), "#c9a227")

	_phase = Phase.PLAYER_TURN
	wallet.add_money(-float(_stake))
	AudioManager.play_varied("chip_place")
	_spawn_bet_chip(_stake, Vector2(0.50, 0.66))
	_player = [_shoe.pop_front()]
	_dealer = [_shoe.pop_front()]
	_player.append(_shoe.pop_front())
	_dealer.append(_shoe.pop_front())
	_split  = []
	_split_active = false
	_dbl_down = false
	_split_stake = 0
	_rounds += 1
	_play_card_sound_sequence(4, 0.075)

	# 즉시 블랙잭 체크
	if BJ.is_blackjack(_player) or BJ.is_blackjack(_dealer):
		_resolve_hand()
		return

	AudioManager.play_haptic(&"commit_wager")
	_render()
	_show_table_banner("DEAL", Color("#c9a227"), 0.48)
	if is_instance_valid(_content_root):
		_content_root.scale = Vector2(0.94, 0.94)
		var tw := create_tween()
		tw.tween_property(_content_root, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK)
	_screen_flash(Color("#c9a227"), 0.10, 0.22)

# ── 플레이어 액션 ──────────────────────────────────────────────
func _hit() -> void:
	if _phase != Phase.PLAYER_TURN:
		return
	var hand := _split_hand()
	hand.append(_shoe.pop_front())
	AudioManager.play_varied("card_deal")
	_show_table_banner("HIT", Color("#c9a227"), 0.38)
	_screen_flash(Color("#c9a227"), 0.08, 0.16)
	var terminal_value := BJ.hand_value(hand) >= 21
	var resolves_now := terminal_value \
			and not (_split_active and not _split.is_empty())
	if not resolves_now:
		AudioManager.play_haptic(&"physical_card")
	if terminal_value:
		_next_or_dealer()
	else:
		_render()
		_pulse_node(_content_root, 1.01, 0.14)

func _stand() -> void:
	if _phase != Phase.PLAYER_TURN:
		return
	AudioManager.play("click")
	_show_table_banner("STAND", Color("#5de89c"), 0.38)
	if _split_active and not _split.is_empty():
		# 스플릿 첫 핸드 스탠드 → 두 번째 핸드로
		_split_active = false
		_render()
	else:
		_phase = Phase.DEALER_TURN
		_dealer_play_and_resolve()

func _double_down() -> void:
	var hand := _split_hand()
	if _phase != Phase.PLAYER_TURN or not _can_double_down(hand): return
	if not wallet.authorize(self, _stake, _double_down):
		return
	wallet.add_money(-float(_stake))
	AudioManager.play_varied("chip_place")
	_spawn_bet_chip(_stake, Vector2(0.50, 0.66))
	_show_table_banner("DOUBLE DOWN", Color("#f0b429"), 0.55)
	_screen_flash(Color("#f0b429"), 0.13, 0.24)
	_shake_node(_content_root, 4.0, 3)
	if _split_active:
		_split_stake += _stake
	else:
		_dbl_down = true
	hand.append(_shoe.pop_front())
	if _split_active and not _split.is_empty():
		AudioManager.play_haptic(&"commit_wager")
	_next_or_dealer()

func _do_split() -> void:
	if _phase != Phase.PLAYER_TURN or not _can_split(): return
	if not wallet.authorize(self, _stake, _do_split):
		return
	wallet.add_money(-float(_stake))
	AudioManager.play_varied("chip_place")
	AudioManager.play_haptic(&"commit_wager")
	_spawn_bet_chip(_stake, Vector2(0.58, 0.66))
	_show_table_banner("SPLIT", Color("#d4a0ff"), 0.52)
	_screen_flash(Color("#d4a0ff"), 0.11, 0.22)
	_split_stake = _stake
	_split = [_player.pop_back(), _shoe.pop_front()]
	_player.append(_shoe.pop_front())
	_split_active = true
	# AA 스플릿: 각 핸드에 카드 1장 → 자동 스탠드
	if (_player[0] % 13) == 0:
		_split_active = false
		_phase = Phase.DEALER_TURN
		_dealer_play_and_resolve()
		return
	_render()

func _split_hand() -> Array:
	return _split if _split_active else _player

func _available_pad_actions() -> Array:
	if _phase != Phase.PLAYER_TURN:
		return []
	var hand := _split_hand()
	var actions: Array = [PAD_ACTION_HIT, PAD_ACTION_STAND]
	if _can_double_down(hand):
		actions.append(PAD_ACTION_DOUBLE)
	if _can_split():
		actions.append(PAD_ACTION_SPLIT)
	_sync_pad_action_idx(actions)
	return actions

func _sync_pad_action_idx(actions: Array) -> void:
	if actions.is_empty():
		_pad_action_idx = 0
	else:
		_pad_action_idx = clampi(_pad_action_idx, 0, actions.size() - 1)

func _can_double_down(hand: Array) -> bool:
	return hand.size() == 2 and wallet.money >= float(_stake) and not _dbl_down

func _can_split() -> bool:
	if not (_split.is_empty() and not _split_active and _player.size() == 2 and wallet.money >= float(_stake)):
		return false
	var v0: int = int(_player[0]) % 13
	var v1: int = int(_player[1]) % 13
	return (mini(v0 + 1, 10) == mini(v1 + 1, 10)) or (v0 >= 9 and v1 >= 9)

func _is_pad_action_active(action: String, actions: Array) -> bool:
	if not _should_show_pad_cursor() or actions.is_empty():
		return false
	_sync_pad_action_idx(actions)
	return str(actions[_pad_action_idx]) == action

func _next_or_dealer() -> void:
	if _split_active and not _split.is_empty():
		# 첫 핸드 완료 → 두 번째로
		_split_active = false
		_render()
	else:
		_phase = Phase.DEALER_TURN
		_dealer_play_and_resolve()

# ── 딜러 플레이 → 결과 ──────────────────────────────────────
func _dealer_play_and_resolve() -> void:
	# 딜러 두 번째 카드 공개 후 플레이
	AudioManager.play_varied("card_flip")
	_show_table_banner("DEALER", Color("#e85d5d"), 0.40)
	var cards_before := _dealer.size()
	BJ.dealer_play(_dealer, _shoe)
	for i in range(_dealer.size() - cards_before):
		AudioManager.play_delayed_varied("card_deal", 0.16 + float(i) * 0.11, -1.5)
	_resolve_hand()

func _resolve_hand() -> void:
	if _phase not in [Phase.PLAYER_TURN, Phase.DEALER_TURN]:
		return
	_phase = Phase.RESULT
	var dv := BJ.hand_value(_dealer)
	var dealer_bj := BJ.is_blackjack(_dealer)

	var total_gain: float = 0.0
	var hand_results: Array = []
	var got_blackjack: bool = false
	var got_bust: bool = false

	for hi in range(2):
		var hand: Array = _player if hi == 0 else _split
		if hand.is_empty(): continue
		var actual_stake: int = _split_stake if hi == 1 else _stake * (2 if _dbl_down else 1)

		var pv := BJ.hand_value(hand)
		var pj  := BJ.is_blackjack(hand) and _split.is_empty()

		var gain: float = 0.0
		var label: String = ""

		if pv > 21:
			label = _tr("버스트 -%s", "Bust -%s") % wallet.label(float(actual_stake))
			_losses += 1
			got_bust = true
		elif pj and dealer_bj:
			gain = float(actual_stake)
			label = _tr("블랙잭 타이 (반환)", "Blackjack Push (returned)")
			_pushes += 1
		elif pj:
			gain = float(actual_stake) * (1.0 + BJ_PAYOUT)
			label = "BLACKJACK  +%s" % wallet.amount(gain - float(actual_stake))
			_wins += 1
			got_blackjack = true
		elif dealer_bj:
			label = _tr("딜러 블랙잭 -%s", "Dealer Blackjack -%s") % wallet.label(float(actual_stake))
			_losses += 1
		elif dv > 21:
			gain = float(actual_stake) * 2.0
			label = _tr("딜러 버스트 +%s", "Dealer Bust +%s") % wallet.label(float(actual_stake))
			_wins += 1
		elif pv > dv:
			gain = float(actual_stake) * 2.0
			label = "+%s" % wallet.label(float(actual_stake))
			_wins += 1
		elif pv == dv:
			gain = float(actual_stake)
			label = _tr("타이 — 베팅 환불", "Push — bet returned")
			_pushes += 1
		else:
			label = "-%s" % wallet.label(float(actual_stake))
			_losses += 1

		total_gain += gain
		hand_results.append({"label": label, "win": gain > 0})

	if total_gain > 0:
		wallet.add_money(total_gain)
	var net_round := total_gain - float(_stake + _split_stake + (_stake if _dbl_down else 0))
	_net += net_round
	FloorLights.floor_cue(self, 1.0 if net_round > 0 else 0.25)

	# 핸드 히스토리
	var desc: String = str(hand_results[0]["label"]) if not hand_results.is_empty() else "?"
	_hand_history.append({"won": net_round > 0, "net": net_round, "desc": desc})
	if _hand_history.size() > 10:
		_hand_history.pop_front()

	if got_blackjack:
		AudioManager.play_casino_result(net_round, float(_stake), true)
	elif net_round > 0:
		AudioManager.play_casino_result(net_round, float(_stake))
	elif got_bust or net_round < 0:
		AudioManager.play_casino_result(net_round, float(_stake))
	else:
		AudioManager.play_casino_result(0.0, float(_stake))

	wallet.add_log(_tr("블랙잭 %s", "Blackjack %s") % desc, "money")
	wallet.settle("blackjack", _stake + _split_stake + (_stake if _dbl_down else 0), net_round)
	_render()
	if got_blackjack:
		_show_table_banner_bj("BLACKJACK", Color("#f0b429"))
		_screen_flash(Color("#f0b429"), 0.22, 0.44)
		_pulse_node(_content_root, 1.04, 0.32)
	elif got_bust:
		_show_table_banner(_tr("버스트  %s", "BUST  %s") % wallet.amount(net_round), Color("#e85d5d"), 0.72)
		_screen_flash(Color("#e85d5d"), 0.22, 0.40)
		_shake_node(_content_root, 6.0, 5)
	elif net_round > 0:
		_show_table_banner("WIN  +%s" % wallet.amount(net_round), Color("#5de89c"), 0.72)
		_screen_flash(Color("#5de89c"), 0.18, 0.36)
		_pulse_node(_content_root, 1.025, 0.26)
	elif net_round == 0.0:
		_show_table_banner(_tr("타이 — 베팅 환불", "PUSH — bet returned"), Color("#9a9aaa"), 0.64)
		_screen_flash(Color("#9a9aaa"), 0.10, 0.22)
	else:
		_show_table_banner("LOSE  %s" % wallet.amount(net_round), Color("#e85d5d"), 0.72)
		_screen_flash(Color("#e85d5d"), 0.18, 0.34)
		_shake_node(_content_root, 6.0, 5)

# ── 렌더 ──────────────────────────────────────────────────────
func _render() -> void:
	_refresh_hud()
	_clear_content()
	match _phase:
		Phase.BETTING:    _render_betting()
		Phase.PLAYER_TURN:_render_game()
		Phase.DEALER_TURN:_render_game()
		Phase.RESULT:     _render_result()

func _refresh_hud() -> void:
	var total_h := _wins + _losses + _pushes
	var wr: String = ""
	if total_h > 0:
		wr = _tr("  승률 %d%% (%dW/%dL/%dP)", "  Win Rate %d%% (%dW/%dL/%dP)") % [roundi(float(_wins)/float(total_h)*100), _wins, _losses, _pushes]
	Readout.table(_hud_lbl, _net, [["", _tr("블랙잭", "Blackjack") + wr, Readout.COOL]], wallet)

func _render_betting() -> void:
	var vb := _make_vbox(12)

	var title := Label.new()
	title.text = _tr("블랙잭", "Blackjack")
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#f0b429"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(title, true); vb.add_child(title)

	var rules := RichTextLabel.new()
	rules.bbcode_enabled = true; rules.fit_content = true; rules.scroll_active = false
	_f(rules); rules.add_theme_font_size_override("normal_font_size", 15)
	rules.add_theme_color_override("default_color", Readout.MUTED)
	rules.text = _tr("블랙잭 3:2  ·  딜러 소프트17 히트  ·  더블·스플릿 가능  ·  6덱  ·  기본전략 힌트 제공", "Blackjack pays 3:2  ·  Dealer hits soft 17  ·  Double/Split allowed  ·  6 decks  ·  Basic strategy hint")
	if FULL_STORY_FLOW.is_full_run():
		rules.text = _tr("블랙잭 3:2  ·  딜러 소프트17 히트  ·  더블·스플릿 가능  ·  6덱", "Blackjack pays 3:2  ·  Dealer hits soft 17  ·  Double/Split allowed  ·  6 decks")
		if not wallet.invitation.is_empty():
			rules.text += "  ·  " + wallet.Sheet.line("invite")
		elif _vip:
			rules.text += _tr("  ·  VIP 테이블", "  ·  VIP table")
		if _lesson_after != "":
			rules.text = "[color=#c9a227]%s[/color]\n%s" % [_lesson_after, rules.text]
			_lesson_after = ""
	vb.add_child(rules)

	_add_blackjack_betting_mat(vb)

	# 핸드 히스토리
	if not _hand_history.is_empty():
		var hist := RichTextLabel.new()
		hist.bbcode_enabled = true; hist.fit_content = true; hist.scroll_active = false
		_f(hist); hist.add_theme_font_size_override("normal_font_size", 15)
		var parts: Array = []
		for h in _hand_history:
			var col := "#5de89c" if h["won"] else "#e85d5d"
			parts.append("[color=%s]%s[/color]" % [col, "▲" if h["won"] else "▼"])
		hist.text = _tr("히스토리: ", "History: ") + " ".join(parts)
		vb.add_child(hist)

	vb.add_child(_sep())

	var stake_lbl := Label.new()
	stake_lbl.text = _tr("베팅 금액 선택", "Choose Stake")
	stake_lbl.add_theme_font_size_override("font_size", 16)
	stake_lbl.add_theme_color_override("font_color", Readout.MUTED)
	_f(stake_lbl); vb.add_child(stake_lbl)

	var stake_row := HBoxContainer.new()
	stake_row.add_theme_constant_override("separation", 8)
	stake_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(stake_row)
	for s in _session_stakes:
		var can: bool = wallet.money >= float(s)
		var sb := _make_btn(wallet.compact(s), func(): _set_stake_and_deal(s),
			"#1a2a1a" if s == _stake else "#0e141a",
			"#5de89c" if s == _stake else "#2a3a4a")
		if CHIP_TEX_BY_STAKE.has(s):
			sb.icon = CHIP_TEX_BY_STAKE[s]
			sb.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			sb.expand_icon = false
			sb.add_theme_constant_override("h_separation", 6)
			sb.add_theme_constant_override("icon_max_width", 22)
		sb.disabled = not can
		sb.custom_minimum_size = Vector2(102, 38)
		stake_row.add_child(sb)

	vb.add_child(_sep())

	var deal_btn := _make_btn(_tr("딜 시작  |  베팅 %s", "Deal  |  Bet %s") % wallet.label(float(_stake)),
		func(): _set_stake_and_deal(_stake), "#1a3a1a", "#3de87a")
	deal_btn.custom_minimum_size = Vector2(0, 48)
	deal_btn.disabled = wallet.money < float(_stake)
	if _should_show_pad_cursor():
		_mark_pad_button(deal_btn)
	_f(deal_btn, true); vb.add_child(deal_btn)

	var help_btn := _make_btn(_tr("규칙", "Rules"), func(): TutorialOverlay.force_show("blackjack", self), "#0a0a1a", "#5a4510")
	help_btn.custom_minimum_size = Vector2(0, 44)
	vb.add_child(help_btn)

	var exit_btn := _make_btn(_tr("나가기", "Exit"), _on_exit, "#1a0e0e", "#5a2a2a")
	exit_btn.custom_minimum_size = Vector2(0, 44)
	vb.add_child(exit_btn)

	_add_pad_hint(vb, _stake_legend)

func _set_stake_and_deal(s: int) -> void:
	if _phase != Phase.BETTING or s <= 0:
		return
	_stake = s
	_deal()

func _render_game() -> void:
	_msg_lbl.visible = false
	var vb := _make_vbox(14)
	var cur_hand := _split_hand()
	var cv := BJ.hand_value(cur_hand)

	_add_blackjack_table_display(vb, _phase != Phase.PLAYER_TURN)

	# 기본전략 힌트 (정식판: 곽 영감의 표를 받은 뒤에만, 숫자 없이)
	if _phase == Phase.PLAYER_TURN and _dealer.size() >= 1 and _strategy_aid_on():
		var hint_action := BJ.basic_strategy(cur_hand, _dealer[0], _can_double_down(cur_hand), _can_split())
		var hint_ko := {
			"H": _tr("히트", "Hit"),
			"S": _tr("스탠드", "Stand"),
			"D": _tr("더블다운", "Double Down"),
			"P": _tr("스플릿", "Split")
		}
		var hint_col := {"H": "#5b9cf6", "S": "#5de89c", "D": "#f0b429", "P": "#d4a0ff"}
		var hs: String = hint_ko.get(hint_action, "?")
		var hc: String = hint_col.get(hint_action, "#aaa")
		var hint_rt := RichTextLabel.new()
		hint_rt.bbcode_enabled = true; hint_rt.fit_content = true; hint_rt.scroll_active = false
		_f(hint_rt); hint_rt.add_theme_font_size_override("normal_font_size", 16)
		hint_rt.text = _tr("기본전략: [color=%s][b]%s[/b][/color]  [color=#3a4a5a](이 힌트를 매번 따르면 기댓값 손실 ~0.5%%)[/color]", "Basic strategy: [color=%s][b]%s[/b][/color]  [color=#3a4a5a](Following this keeps expected loss near ~0.5%%)[/color]") % [hc, hs]
		hint_rt.text = hint_rt.text.replace("#3a4a5a", UIStyle.C_TEXT_SECONDARY)
		if FULL_STORY_FLOW.is_full_run():
			hint_rt.text = _tr("곽 영감의 표: [color=%s][b]%s[/b][/color]", "Old Kwak's sheet: [color=%s][b]%s[/b][/color]") % [hc, hs]
		hint_rt.text = hint_rt.text.replace("#3a4a5a", UIStyle.C_TEXT_SECONDARY)
		vb.add_child(hint_rt)

	vb.add_child(_sep())

	# 액션 버튼
	if _phase == Phase.PLAYER_TURN:
		var pad_actions := _available_pad_actions()
		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(btn_row)

		var hit_btn := _make_btn(_tr("히트", "Hit"), _hit, "#1a2a3a", "#3a7abf")
		hit_btn.custom_minimum_size = Vector2(80, 40)
		if _is_pad_action_active(PAD_ACTION_HIT, pad_actions):
			_mark_pad_button(hit_btn)
		btn_row.add_child(hit_btn)

		var stand_btn := _make_btn(_tr("스탠드", "Stand"), _stand, "#1a3a1a", "#3a9a3a")
		stand_btn.custom_minimum_size = Vector2(80, 40)
		if _is_pad_action_active(PAD_ACTION_STAND, pad_actions):
			_mark_pad_button(stand_btn)
		btn_row.add_child(stand_btn)

		# 더블다운: 첫 두 장이고 현금 있을 때
		var can_dbl: bool = _can_double_down(cur_hand)
		var dbl_btn := _make_btn(_tr("더블 x2", "Double x2"), _double_down, "#2a2a0a", "#9a9a2a")
		dbl_btn.custom_minimum_size = Vector2(80, 40)
		dbl_btn.disabled = not can_dbl
		if _is_pad_action_active(PAD_ACTION_DOUBLE, pad_actions):
			_mark_pad_button(dbl_btn)
		btn_row.add_child(dbl_btn)

		# 스플릿: 첫 두 장 같은 값
		var can_split: bool = _can_split()
		var split_btn := _make_btn(_tr("스플릿", "Split"), _do_split, "#2a0a2a", "#8a3a8a")
		split_btn.custom_minimum_size = Vector2(80, 40)
		split_btn.disabled = not can_split
		if _is_pad_action_active(PAD_ACTION_SPLIT, pad_actions):
			_mark_pad_button(split_btn)
		btn_row.add_child(split_btn)

		_add_pad_hint(vb, _hand_legend)

func _render_result() -> void:
	var vb := _make_vbox(14)

	_add_blackjack_table_display(vb, true)
	vb.add_child(_sep())

	# 손익
	if not _hand_history.is_empty():
		var last: Dictionary = _hand_history.back()
		var res_lbl := RichTextLabel.new()
		res_lbl.bbcode_enabled = true; res_lbl.fit_content = true; res_lbl.scroll_active = false
		_f(res_lbl, true); res_lbl.add_theme_font_size_override("normal_font_size", 22)
		var col: String = "#5de89c" if bool(last["won"]) else "#e85d5d"
		res_lbl.text = "[color=%s]%s[/color]" % [col, str(last["desc"])]
		vb.add_child(res_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(btn_row)
	var again := wallet.Sheet.line("invite") if wallet.stamped else _tr("다음 핸드", "Next Hand")
	var again_btn := _make_btn(again, _pad_next_hand, "#1a3a1a", "#3de87a")
	again_btn.custom_minimum_size = Vector2(0, 48)
	again_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _should_show_pad_cursor():
		_mark_pad_button(again_btn)
	_f(again_btn, true); btn_row.add_child(again_btn)
	var exit_btn := _make_btn(_tr("나가기", "Exit"), _on_exit, "#1a0e0e", "#5a2a2a")
	exit_btn.custom_minimum_size = Vector2(90, 48)
	btn_row.add_child(exit_btn)
	_add_pad_hint(vb, _result_legend)

func _add_blackjack_betting_mat(parent: VBoxContainer) -> void:
	var mat := Control.new()
	mat.custom_minimum_size = Vector2(1000, 174)
	mat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.draw.connect(func(): _draw_blackjack_betting_mat(mat))
	parent.add_child(mat)

func _draw_blackjack_betting_mat(ctrl: Control) -> void:
	var sz: Vector2 = ctrl.size
	var font: Font = _font if _font else ThemeDB.fallback_font
	var bold: Font = _font_bold if _font_bold else font
	var felt := Rect2(Vector2(10, 8), sz - Vector2(20, 16))
	ctrl.draw_rect(Rect2(felt.position + Vector2(0, 6), felt.size), Color(0, 0, 0, 0.35), true)
	if _vip:
		wallet.Sheet.vip_mat(ctrl, felt)
	else:
		ctrl.draw_rect(felt, Color("#052512"), true)
		ctrl.draw_rect(felt, Color("#c58f36"), false, 2.0)
	ctrl.draw_string(bold, Vector2(sz.x * 0.5 - 110, 38), "BLACKJACK PAYS 3 TO 2",
		HORIZONTAL_ALIGNMENT_CENTER, 220, 15, Color("#f0d28a"))
	ctrl.draw_string(font, Vector2(sz.x * 0.5 - 210, 62), "Dealer hits soft 17 · Double · Split",
		HORIZONTAL_ALIGNMENT_CENTER, 420, 16, Readout.MUTED)
	var bet_center := Vector2(sz.x * 0.5, 118)
	var bet_box := Rect2(bet_center - Vector2(150.0, 38.0), Vector2(300.0, 76.0))
	ctrl.draw_rect(Rect2(bet_box.position + Vector2(0, 4), bet_box.size), Color(0, 0, 0, 0.32), true)
	ctrl.draw_rect(bet_box, Color("#092f18"), true)
	ctrl.draw_rect(bet_box, Color("#f0b429"), false, 1.6)
	ctrl.draw_string(font, bet_box.position + Vector2(0, 18), "BETTING SPOT",
		HORIZONTAL_ALIGNMENT_CENTER, bet_box.size.x, 15, Readout.MUTED)
	_draw_bj_chip_stack(ctrl, bet_box.position + Vector2(62, 45), _bj_chip_color(_stake), _stake, 30.0)
	ctrl.draw_string(bold, bet_box.position + Vector2(94, 55), wallet.amount(_stake),
		HORIZONTAL_ALIGNMENT_LEFT, bet_box.size.x - 104.0, 22, Readout.Brand.GOLD)
	_draw_shoe_box(ctrl, Rect2(Vector2(sz.x - 152, 35), Vector2(92, 76)), font)
	var discard_box := Rect2(Vector2(54.0, 44.0), Vector2(170.0, 72.0))
	ctrl.draw_rect(discard_box, Color(0, 0, 0, 0.12), true)
	ctrl.draw_rect(discard_box, Color(1, 1, 1, 0.10), false, 1.0)
	ctrl.draw_string(font, discard_box.position + Vector2(0, 27), "DEALER AREA",
		HORIZONTAL_ALIGNMENT_CENTER, discard_box.size.x, 15, Readout.MUTED)

func _add_blackjack_table_display(parent: VBoxContainer, show_dealer_all: bool) -> void:
	var table := Control.new()
	table.custom_minimum_size = Vector2(1000, 340)
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.draw.connect(func(): _draw_blackjack_table(table, show_dealer_all))
	parent.add_child(table)

	var dealer_cards: Array = _dealer
	var table_w: float = 1000.0
	var dealer_rect := Rect2(Vector2(74, 32), Vector2(table_w - 148.0, 126))
	var player_rect := Rect2(Vector2(74, 188), Vector2(table_w - 148.0, 126))
	var dealer_start := _bj_card_start(dealer_rect, dealer_cards.size())
	if dealer_cards.size() > 0:
		_place_bj_cards(table, dealer_cards, dealer_start, show_dealer_all, false, true)
		var dealer_value: int = BJ.hand_value(dealer_cards) if show_dealer_all else BJ.hand_value([dealer_cards[0]])
		var dealer_text := str(dealer_value) if show_dealer_all else (str(dealer_value) + " + ?")
		_add_bj_score_badge(table, _bj_score_pos(dealer_rect), dealer_text, Color("#e85d5d"))

	if _split.is_empty():
		_place_bj_cards(table, _player, _bj_card_start(player_rect, _player.size()), true, _phase == Phase.PLAYER_TURN, false)
		_add_bj_score_badge(table, _bj_score_pos(player_rect), _bj_score_text(_player), _score_color(_player))
	else:
		var left_rect := Rect2(player_rect.position, Vector2(player_rect.size.x * 0.5, player_rect.size.y))
		var right_rect := Rect2(player_rect.position + Vector2(player_rect.size.x * 0.5, 0), Vector2(player_rect.size.x * 0.5, player_rect.size.y))
		_place_bj_cards(table, _player, _bj_card_start(left_rect, _player.size()), true, _phase == Phase.PLAYER_TURN and not _split_active, false)
		_add_bj_score_badge(table, _bj_score_pos(left_rect), _bj_score_text(_player), _score_color(_player))
		_place_bj_cards(table, _split, _bj_card_start(right_rect, _split.size()), true, _phase == Phase.PLAYER_TURN and _split_active, false)
		_add_bj_score_badge(table, _bj_score_pos(right_rect), _bj_score_text(_split), _score_color(_split))

func _draw_blackjack_table(ctrl: Control, show_dealer_all: bool) -> void:
	var sz: Vector2 = ctrl.size
	var font: Font = _font if _font else ThemeDB.fallback_font
	var bold: Font = _font_bold if _font_bold else font
	var felt := Rect2(Vector2(10, 8), sz - Vector2(20, 16))
	ctrl.draw_rect(Rect2(felt.position + Vector2(0, 7), felt.size), Color(0, 0, 0, 0.38), true)
	if _vip:
		wallet.Sheet.vip_mat(ctrl, felt)
	else:
		ctrl.draw_rect(felt, Color("#041d0d"), true)
		ctrl.draw_rect(felt, Color("#c58f36"), false, 2.2)
	var dealer_rect := Rect2(Vector2(74, 32), Vector2(sz.x - 148, 126))
	var player_rect := Rect2(Vector2(74, 188), Vector2(sz.x - 148, 126))
	ctrl.draw_rect(dealer_rect, Color(0, 0, 0, 0.16), true)
	ctrl.draw_rect(dealer_rect, Color("#e85d5d"), false, 1.4)
	ctrl.draw_rect(player_rect, Color(0, 0, 0, 0.16), true)
	ctrl.draw_rect(player_rect, Color("#f0b429"), false, 1.8)
	ctrl.draw_string(bold, dealer_rect.position + Vector2(20, 24), "DEALER",
		HORIZONTAL_ALIGNMENT_LEFT, 160, 15, Color("#ff9c9c"))
	ctrl.draw_string(bold, player_rect.position + Vector2(20, 24), "PLAYER",
		HORIZONTAL_ALIGNMENT_LEFT, 160, 15, Color("#ffe48a"))
	var phase_text := "DEALER REVEAL" if show_dealer_all else "PLAYER ACTION"
	ctrl.draw_string(bold, Vector2(sz.x * 0.5 - 96, 180), phase_text,
		HORIZONTAL_ALIGNMENT_CENTER, 192, 15, Readout.Brand.PAPER)
	var chip_center := player_rect.position + Vector2(120, 56)
	_draw_bj_chip_stack(ctrl, chip_center, _bj_chip_color(_stake), _stake, 28.0)
	ctrl.draw_string(font, chip_center + Vector2(-108, 54), wallet.label(float(_stake + _split_stake + (_stake if _dbl_down else 0))),
		HORIZONTAL_ALIGNMENT_CENTER, 216, 17, Readout.Brand.GOLD)
	_draw_shoe_box(ctrl, Rect2(Vector2(sz.x - 150, 52), Vector2(80, 64)), font)

func _bj_card_start(rect: Rect2, card_count: int) -> Vector2:
	var count: int = clampi(card_count, 1, 6)
	var card_size := Vector2(72, 100)
	var gap: float = 6.0
	var block_w: float = card_size.x * float(count) + gap * float(maxi(count - 1, 0))
	return Vector2(
		rect.position.x + (rect.size.x - block_w) * 0.5,
		rect.position.y + (rect.size.y - card_size.y) * 0.5
	)

func _bj_score_pos(rect: Rect2) -> Vector2:
	return rect.position + Vector2(rect.size.x - 238.0, rect.size.y * 0.5 - 22.0)

func _place_bj_cards(parent: Control, cards: Array, start: Vector2, show_all: bool, highlight: bool, from_dealer := false) -> void:
	for i in range(cards.size()):
		var card_ctrl: Control
		if i == 1 and not show_all:
			card_ctrl = _card_back()
		else:
			card_ctrl = _card_widget(int(cards[i]), highlight)
		_place_bj_child(parent, card_ctrl, start + Vector2(float(i) * 78.0, 0), float(i) * 0.045, from_dealer)

func _place_bj_child(parent: Control, child: Control, pos: Vector2, delay := 0.0, from_dealer := false) -> void:
	child.position = pos
	child.size = child.custom_minimum_size
	parent.add_child(child)
	_animate_table_card(child, pos, delay, from_dealer)

func _animate_table_card(child: Control, final_pos: Vector2, delay: float, from_dealer: bool) -> void:
	if not is_instance_valid(child):
		return
	var drift := Vector2(44.0 if from_dealer else -44.0, -36.0 if from_dealer else 28.0)
	child.position = final_pos + drift
	child.scale = Vector2(0.88, 0.88)
	child.pivot_offset = child.custom_minimum_size * 0.5
	child.rotation_degrees = 4.0 if from_dealer else -4.0
	child.modulate.a = 0.0
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(child, "position", final_pos, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(child, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(child, "rotation_degrees", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(child, "modulate:a", 1.0, 0.12)
	tw.set_parallel(false)

func _add_bj_score_badge(parent: Control, pos: Vector2, text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.size = Vector2(92, 44)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", col.lightened(0.24))
	_f(lbl, true)
	parent.add_child(lbl)

func _bj_score_text(hand: Array) -> String:
	if hand.is_empty():
		return "-"
	var value: int = BJ.hand_value(hand)
	var text := str(value)
	if BJ.is_soft(hand):
		text += " soft"
	if value > 21:
		text += " BUST"
	return text

func _score_color(hand: Array) -> Color:
	var value: int = BJ.hand_value(hand)
	if value > 21:
		return Color("#e85d5d")
	if value == 21:
		return Color("#f0b429")
	return Color("#5de89c")

func _bj_chip_color(stake: int) -> Color:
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

func _draw_bj_chip_stack(ctrl: Control, center: Vector2, col: Color, stake: int = 0, chip_size: float = 30.0) -> void:
	var raw_tex = CHIP_TEX_BY_STAKE.get(stake, null)
	if raw_tex is Texture2D:
		var tex := raw_tex as Texture2D
		for i in range(3):
			var pos := center + Vector2(float(i) * 2.0, -float(i) * 4.0) - Vector2(chip_size * 0.5, chip_size * 0.5)
			ctrl.draw_texture_rect(tex, Rect2(pos + Vector2(0, 2), Vector2(chip_size, chip_size)), false, Color(0, 0, 0, 0.20))
			ctrl.draw_texture_rect(tex, Rect2(pos, Vector2(chip_size, chip_size)), false)
		return
	for i in range(3):
		var p := center + Vector2(float(i) * 2.0, -float(i) * 4.0)
		ctrl.draw_circle(p + Vector2(0, 2), chip_size * 0.32, Color(0, 0, 0, 0.30))
		ctrl.draw_circle(p, chip_size * 0.32, col)
		ctrl.draw_arc(p, chip_size * 0.23, 0.0, TAU, 24, Color("#f7f2df"), 2.0)
		ctrl.draw_circle(p, chip_size * 0.13, col.darkened(0.20))

func _draw_shoe_box(ctrl: Control, rect: Rect2, font: Font) -> void:
	ctrl.draw_rect(Rect2(rect.position + Vector2(0, 4), rect.size), Color(0, 0, 0, 0.28), true)
	ctrl.draw_rect(rect, Color("#171b25"), true)
	ctrl.draw_rect(rect, Color("#566070"), false, 1.2)
	for i in range(4):
		ctrl.draw_line(rect.position + Vector2(12 + i * 14, 12), rect.position + Vector2(22 + i * 14, rect.size.y - 10), Color(1, 1, 1, 0.20), 1.0)
	ctrl.draw_string(font, rect.position + Vector2(0, rect.size.y - 8), "SHOE",
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9, Color(1, 1, 1, 0.38))

# ── UI 헬퍼 ───────────────────────────────────────────────────
func _build_skeleton() -> void:
	const _BG = "res://assets/backgrounds/casino_interior.png"
	var base_bg := ColorRect.new()
	base_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg.color = Color("#06090e")
	base_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_bg)
	if ResourceLoader.exists(_BG):
		var bg_img := TextureRect.new()
		bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		FloorLights.light_floor(self, bg_img, Color(UIStyle.C_ACCENT_GREEN))
		bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_img.texture = load(_BG) as Texture2D
		bg_img.modulate = Color(1, 1, 1, 0.48)
		add_child(bg_img)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#06090e")
	bg.color.a = 0.62 if ResourceLoader.exists(_BG) else 1.0
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var hud_p := Panel.new()
	hud_p.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_p.offset_bottom = 42
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color("#0a0e18"); hs.border_color = Color("#1a2438"); hs.border_width_bottom = 1
	hud_p.add_theme_stylebox_override("panel", hs)
	add_child(hud_p)
	_hud_lbl = Readout.strip(hud_p, true)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 50; scroll.offset_bottom = -10
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_content_root = CenterContainer.new()
	_content_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content_root)

	_msg_lbl = RichTextLabel.new()
	_msg_lbl.bbcode_enabled = true
	_msg_lbl.fit_content = true
	_msg_lbl.scroll_active = false
	_msg_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_msg_lbl.offset_top = -40
	_msg_lbl.offset_bottom = -10
	_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_f(_msg_lbl, true)
	_msg_lbl.add_theme_font_size_override("normal_font_size", 16)
	_msg_lbl.visible = false
	add_child(_msg_lbl)

	_flash_layer = ColorRect.new()
	_flash_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_layer.color = Color(1, 1, 1, 1)
	_flash_layer.modulate = Color(1, 1, 1, 0.0)
	_flash_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_layer.z_index = 80
	add_child(_flash_layer)

func _clear_content() -> void:
	if not is_instance_valid(_content_root): return
	for c in _content_root.get_children():
		c.queue_free()

func _make_vbox(sep: int) -> VBoxContainer:
	var table := PanelContainer.new()
	table.custom_minimum_size = Vector2(1080, 0)
	table.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	table.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var table_sty := StyleBoxFlat.new()
	table_sty.bg_color = Color("#041609")
	table_sty.border_color = Color("#c58f36")
	table_sty.set_border_width_all(3)
	table_sty.set_corner_radius_all(18)
	table_sty.shadow_color = Color(0, 0, 0, 0.55)
	table_sty.shadow_size = 16
	table_sty.shadow_offset = Vector2(0, 8)
	table.add_theme_stylebox_override("panel", table_sty)
	_content_root.add_child(table)

	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	table.add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", sep)
	m.add_child(vb)
	return vb

func _card_widget(card: int, highlight := false) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(72, 100)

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
		st.border_color = Color("#f0b429") if highlight else Color("#b8aa8a")
		st.set_border_width_all(2 if highlight else 1)
		st.set_corner_radius_all(7)
		st.shadow_color = Color(0, 0, 0, 0.35)
		st.shadow_size = 5
		st.shadow_offset = Vector2(0, 2)
		panel.add_theme_stylebox_override("panel", st)
		root.add_child(panel)

	if highlight:
		var ring := Panel.new()
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		var ring_st := StyleBoxFlat.new()
		ring_st.bg_color = Color(1.0, 0.92, 0.45, 0.12)
		ring_st.border_color = Color("#f0b429")
		ring_st.set_border_width_all(2)
		ring_st.set_corner_radius_all(7)
		ring.add_theme_stylebox_override("panel", ring_st)
		root.add_child(ring)

	var col := Color("#d73939") if BJ.is_red(card) else Color("#141827")
	var rank := _card_rank_text(card)
	var suit := _card_suit_text(card)

	var corner := Label.new()
	corner.text = rank + "\n" + suit
	corner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	corner.offset_left = 7; corner.offset_top = 5
	corner.offset_right = 32; corner.offset_bottom = 42
	corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corner.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	corner.add_theme_font_size_override("font_size", 16)
	corner.add_theme_color_override("font_color", col)
	if _font_bold: corner.add_theme_font_override("font", _font_bold)
	root.add_child(corner)

	var center := Label.new()
	center.text = suit
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center.add_theme_font_size_override("font_size", 38)
	center.add_theme_color_override("font_color", col)
	if _font_bold: center.add_theme_font_override("font", _font_bold)
	root.add_child(center)

	var bottom := Label.new()
	bottom.text = rank
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bottom.offset_left = -32; bottom.offset_top = -26
	bottom.offset_right = -7; bottom.offset_bottom = -4
	bottom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_theme_font_size_override("font_size", 16)
	bottom.add_theme_color_override("font_color", col.darkened(0.08))
	if _font_bold: bottom.add_theme_font_override("font", _font_bold)
	root.add_child(bottom)

	_animate_card_appear(root)
	return root

func _card_back() -> Control:
	if CARD_BACK_TEX != null:
		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(72, 100)
		tex.texture = CARD_BACK_TEX
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return tex
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(72, 100)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#12244a"); st.border_color = Color("#2a4a8a")
	st.set_border_width_all(1); st.set_corner_radius_all(5)
	panel.add_theme_stylebox_override("panel", st)
	var lbl := Label.new()
	lbl.text = "🂠"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.add_theme_font_size_override("font_size", 20)
	panel.add_child(lbl)
	return panel

func _card_rank_text(card: int) -> String:
	const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
	return RANKS[card % 13]

func _card_suit_text(card: int) -> String:
	const SUITS := ["♠", "♥", "♦", "♣"]
	return SUITS[int(card / 13)]

func _make_btn(label: String, cb: Callable, bg: String, border: String) -> Button:
	var btn := Button.new()
	btn.text = label
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg); st.border_color = Color(border)
	st.set_border_width_all(1); st.set_corner_radius_all(6)
	st.content_margin_left = 10; st.content_margin_right = 10
	st.content_margin_top = 6; st.content_margin_bottom = 6
	var hov := st.duplicate(); hov.bg_color = Color(bg).lightened(0.12)
	var dis := st.duplicate(); dis.bg_color = Color("#0e0e14"); dis.border_color = Color("#1a1a22")
	var foc := st.duplicate(); foc.border_color = Color("#f0b429"); foc.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", foc)
	btn.add_theme_color_override("font_color", Color("#dce4f0"))
	btn.add_theme_color_override("font_disabled_color", Color("#3a3a48"))
	btn.add_theme_font_size_override("font_size", 18)
	if _font: btn.add_theme_font_override("font", _font)
	btn.pressed.connect(cb)
	return btn

func _stake_legend() -> String:
	return ControllerHints.legend(_tr(
		"[%s] 딜  [%s/%s] 금액 −/+  [%s] 금액 +  [%s] 규칙  [%s] 나가기",
		"[%s] Deal  [%s/%s] Stake −/+  [%s] Stake +  [%s] Rules  [%s] Exit"
	) % [
		ControllerHints.south(),
		ControllerHints.trigger_l(),
		ControllerHints.trigger_r(),
		ControllerHints.west(),
		ControllerHints.north(),
		ControllerHints.east(),
	])

func _hand_legend() -> String:
	return ControllerHints.legend(_tr(
		"[%s/%s/%s/%s] 액션  [%s] 확정  [%s] 규칙  [%s] 나가기",
		"[%s/%s/%s/%s] Action  [%s] Confirm  [%s] Rules  [%s] Exit"
	) % [
		"D-pad",
		ControllerHints.shoulder_l(),
		ControllerHints.shoulder_r(),
		ControllerHints.west(),
		ControllerHints.south(),
		ControllerHints.north(),
		ControllerHints.east(),
	])

func _result_legend() -> String:
	if wallet.stamped:
		return ControllerHints.legend("[%s] %s" % [ControllerHints.south(), wallet.Sheet.line("invite")])
	return ControllerHints.legend(_tr(
		"[%s] 다음 핸드  [%s] 규칙  [%s] 나가기",
		"[%s] Next Hand  [%s] Rules  [%s] Exit"
	) % [ControllerHints.south(), ControllerHints.north(), ControllerHints.east()])

func _add_pad_hint(parent: VBoxContainer, caption: Callable) -> void:
	var hint := RichTextLabel.new()
	hint.bbcode_enabled = true
	hint.fit_content = true
	hint.scroll_active = false
	hint.add_theme_font_size_override("normal_font_size", 16)
	hint.add_theme_color_override("default_color", Color("#aeb6ca"))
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

func _sep() -> HSeparator:
	var s := HSeparator.new()
	s.add_theme_color_override("color", Color("#151825"))
	return s

func _flash(msg: String, color: String) -> void:
	if not is_instance_valid(_msg_lbl): return
	_msg_lbl.text = msg
	_msg_lbl.add_theme_color_override("default_color", Color(color))
	_msg_lbl.visible = true
	get_tree().create_timer(2.0).timeout.connect(func():
		if is_instance_valid(_msg_lbl): _msg_lbl.visible = false)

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

func _show_table_banner(text: String, color: Color, duration: float = 0.5) -> void:
	var root_size := size
	if root_size.x <= 1.0 or root_size.y <= 1.0:
		root_size = get_viewport_rect().size
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 75
	panel.size = Vector2(minf(390.0, root_size.x - 48.0), 54.0)
	panel.position = Vector2((root_size.x - panel.size.x) * 0.5, maxf(520.0, root_size.y - 190.0))
	panel.modulate = Color(1, 1, 1, 0.0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.02, 0.03, 0.04, 0.86)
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
	tw.tween_property(panel, "modulate:a", 0.0, 0.16)
	tw.tween_callback(panel.queue_free)

func _shake_node(node: Node, amount: float = 6.0, count: int = 5) -> void:
	if not is_instance_valid(node) or not (node is Control):
		return
	var ctrl := node as Control
	var base := ctrl.position
	var step_dur: float = 0.06
	var tw := create_tween()
	for _i in range(count):
		var offset := Vector2(randf_range(-amount, amount), randf_range(-amount * 0.45, amount * 0.45))
		tw.tween_property(ctrl, "position", base + offset, step_dur)
	tw.tween_property(ctrl, "position", base, 0.04)

func _animate_card_appear(ctrl: Control) -> void:
	ctrl.modulate = Color(1, 1, 1, 1)

func _show_table_banner_bj(text: String, color: Color) -> void:
	var root_size := size
	if root_size.x <= 1.0 or root_size.y <= 1.0:
		root_size = get_viewport_rect().size
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 76
	panel.size = Vector2(minf(420.0, root_size.x - 48.0), 72.0)
	panel.position = Vector2((root_size.x - panel.size.x) * 0.5, maxf(510.0, root_size.y - 210.0))
	panel.modulate = Color(1, 1, 1, 0.0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.36, 0.28, 0.02, 0.92)
	st.border_color = color
	st.set_border_width_all(3)
	st.set_corner_radius_all(10)
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 32)
	lbl.add_theme_color_override("font_color", color)
	_f(lbl, true)
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(lbl)
	panel.scale = Vector2(0.8, 0.8)
	panel.pivot_offset = panel.size * 0.5
	var tw := create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.06)
	tw.tween_property(panel, "scale", Vector2(1.2, 1.2), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.72)
	tw.tween_property(panel, "modulate:a", 0.0, 0.18)
	tw.tween_callback(panel.queue_free)

func _pulse_node(node: Node, scale_to: float = 1.08, duration: float = 0.28) -> void:
	if not is_instance_valid(node) or not (node is Control):
		return
	var ctrl := node as Control
	var base := ctrl.scale
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", base * scale_to, duration * 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", base, duration * 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _play_card_sound_sequence(count: int, gap: float = 0.08) -> void:
	for i in range(count):
		AudioManager.play_delayed_varied("card_deal", float(i) * gap, -1.5, 0.94, 1.07)

func _spawn_bet_chip(stake: int, target_ratio: Vector2) -> void:
	var root_size := size
	if root_size.x <= 1.0 or root_size.y <= 1.0:
		root_size = get_viewport_rect().size
	var start := Vector2(root_size.x * 0.50, root_size.y * 0.82)
	var target := Vector2(root_size.x * target_ratio.x, root_size.y * target_ratio.y)
	var chip := _floating_chip(stake, 34.0)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.z_index = 74
	chip.position = start - chip.size * 0.5
	chip.scale = Vector2(0.70, 0.70)
	chip.modulate.a = 0.95
	add_child(chip)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(chip, "position", target - chip.size * 0.5, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(chip, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(chip, "modulate:a", 0.0, 0.18).set_delay(0.26)
	tw.set_parallel(false)
	tw.tween_callback(chip.queue_free)

func _floating_chip(stake: int, chip_size: float) -> Control:
	var raw_tex = CHIP_TEX_BY_STAKE.get(stake, null)
	if raw_tex is Texture2D:
		var tex := TextureRect.new()
		# Ignore the SVG's native minimum before assigning the flight size.
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.texture = raw_tex as Texture2D
		tex.size = Vector2(chip_size, chip_size)
		tex.pivot_offset = tex.size * 0.5
		tex.stretch_mode = TextureRect.STRETCH_SCALE
		return tex
	var panel := PanelContainer.new()
	panel.size = Vector2(chip_size, chip_size)
	var st := StyleBoxFlat.new()
	st.bg_color = _bj_chip_color(stake)
	st.border_color = Color("#fff3b0")
	st.set_border_width_all(2)
	st.set_corner_radius_all(99)
	panel.add_theme_stylebox_override("panel", st)
	return panel


# ── ORDER-840 G3: stakes ladder and Old Kwak's sheet ─────────────
func _apply_casino_ladder() -> void:
	_session_stakes = wallet.stakes(STAKE_OPTIONS).duplicate()
	_vip = false
	_lesson_open = false
	_lesson_after = ""
	if not wallet.practice and FULL_STORY_FLOW.is_full_run():
		var ladder := STAKE_LADDER.casino_stakes(GameState.flags, int(GameState.turn), float(wallet.money))
		if not ladder.is_empty():
			_session_stakes = ladder
		_vip = STAKE_LADDER.casino_vip(GameState.flags, int(GameState.turn), float(wallet.money))
		STAKE_LADDER.note_open("jeongseon_casino", GameState.flags, int(GameState.turn), float(wallet.money))
		if not wallet.row.is_empty() and _stake > int(wallet.row.limit) + int(wallet.row.net):
			_stake = int(_session_stakes[0])
	if not _session_stakes.has(_stake):
		_stake = int(_session_stakes[0])

## Outside a full run the hint is always on, as before.
func _strategy_aid_on() -> bool:
	return not wallet.practice and (not FULL_STORY_FLOW.is_full_run() or bool(GameState.flags.get(STRATEGY_LEARNED_FLAG, false)))

func _lesson_due() -> bool:
	if wallet.practice or not FULL_STORY_FLOW.is_full_run():
		return false
	if bool(GameState.flags.get(STRATEGY_LEARNED_FLAG, false)) or bool(GameState.flags.get(STRATEGY_DECLINED_FLAG, false)):
		return false
	return STAKE_LADDER._visits(GameState.flags, "jeongseon_casino") >= STRATEGY_LESSON_VISITS

func _show_lesson() -> void:
	_lesson_open = true
	_clear_content()
	var vb := _make_vbox(12)
	var prose := RichTextLabel.new()
	prose.bbcode_enabled = true; prose.fit_content = true; prose.scroll_active = false
	_f(prose); prose.add_theme_font_size_override("normal_font_size", 16)
	prose.text = "[color=#c0c8d0]%s[/color]" % _tr(
		"블랙잭 테이블 끝자리에 늘 앉아 있던 곽 영감이 칩 대신 접은 종이를 내밀었다.\n\"사북에서 탄 캐던 손으로 이것만 외웠어. 이대로 치면 덜 잃어. 따는 게 아니라, 덜 잃는 거야.\"\n칸마다 숫자와 글자가 빽빽했다. 모서리가 손때로 까맸다.",
		"Old Kwak, who always takes the end seat at the blackjack table, holds out a folded sheet instead of chips.\n\"Hands that dug coal in Sabuk learned only this. Play it and you lose less. Not win. Lose less.\"\nEvery box is crowded with numbers and letters. The corners are black with handling.")
	vb.add_child(prose)
	vb.add_child(_sep())
	var learn := _make_btn(_tr("받아서 외운다", "Take it and learn it"), func(): _resolve_lesson(true), "#1a2a1a", "#5de89c")
	var decline := _make_btn(_tr("됐다고 돌려준다", "Hand it back"), func(): _resolve_lesson(false), "#1a0e0e", "#5a2a2a")
	learn.custom_minimum_size = Vector2(0, 40)
	decline.custom_minimum_size = Vector2(0, 40)
	if _should_show_pad_cursor():
		_mark_pad_button(learn if _lesson_choice_idx == 0 else decline)
	vb.add_child(learn)
	vb.add_child(decline)

func _lesson_input(event: InputEvent, major_direction: int) -> bool:
	if event.is_action_pressed("ui_cancel"):
		_resolve_lesson(false)
		return true
	if event.is_action_pressed("ui_accept"):
		_resolve_lesson(_lesson_choice_idx == 0)
		return true
	if major_direction != 0 or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") \
			or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		_lesson_choice_idx = 1 - _lesson_choice_idx
		_show_lesson()
		return true
	return false

func _resolve_lesson(learn: bool) -> void:
	if not _lesson_open:
		return
	_lesson_open = false
	if learn:
		GameState.flags[STRATEGY_LEARNED_FLAG] = true
		_lesson_after = _tr("곽 영감은 고개를 끄덕이고 자기 칩을 셌다. 오늘도 덜 잃는 중이었다.",
			"Old Kwak nods and counts his own chips. Tonight, too, he is losing less.")
	else:
		GameState.flags[STRATEGY_DECLINED_FLAG] = true
		_lesson_after = _tr("\"그래, 그것도 방법이지.\" 곽 영감은 종이를 다시 접어 주머니에 넣었다.",
			"\"Sure. That's a way too.\" Old Kwak folds the sheet and puts it back in his pocket.")
	AudioManager.play("click")
	_render()
