extends Control
## TradingFloor — 강남드림 속 '또 하나의 게임': 시각적 자산 운용 미니게임.
## 매월 [투자]를 열면 전체화면 트레이딩 보드가 뜬다. 차트를 보고 사고팔며
## 30억을 직접 굴려 만든다. 백엔드(InvestmentSystem/시장)는 기존 것을 재사용.
##
## MainGame이 인스턴스해서 child로 붙이고, setup(inv) 주입 후 open()으로 표시.
##
## ORDER-839 T1 (full run): a portfolio habit scene opens this board as the
## week's activity or opens from the player's activity menu. No limit on
## orders, buys are 10/25/50% of cash and sells 25/50/100% of the holding, and
## only assets the run's story has opened are listed (trading_floor_ledger).
## The tutorial popup stays off; the opening scene carries the first guidance.

signal closed

const MARKET := preload("res://systems/InvestmentSystem.gd")
const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")
const LEDGER_PATH := "res://content/meta/trading_floor_ledger.json"
const BANK_COPY := preload("res://locale/trading_bank.json")
const BANK_STEP := FULL_STORY_FLOW.TRADING_SESSION.BANK_STEP
const BUY_RATIOS := [0.10, 0.25, 0.50]
const SELL_RATIOS := [0.25, 0.50, 1.0]
static var _ledger_cache: Dictionary = {}

var _session_orders: Array[Dictionary] = []
var _bank_borrowed := 0
var _bank_repaid := 0
var _entry_balance: float = 0.0
var _focus_key: String = ""
var _review: ColorRect
var _review_title: Label
var _review_amounts: Label
var _confirm: Button
var _cancel: Button
var _pending_order: Dictionary = {}
var _previous_button: Button
var _reading_previous := false

var inv                              # InvestmentSystem (MainGame 주입)
var _selected: String = ""
var _font: Font
var _font_bold: Font

# 보드에 노출할 대표 자산 (+ 보유 중인 자산은 동적으로 추가)
const FEATURED := ["samsung", "kospi_etf", "sp500", "nvidia", "ai_chip",
	"bitcoin", "ethereum", "meme_coin", "gangnam_share", "reits", "officetel", "kospi_3x"]

const MA_FAST := 5
const MA_SLOW := 20

# 노드
var _hud: RichTextLabel
var _list_head: Label
var _chart: Control
var _chart_head: RichTextLabel
var _list_box: VBoxContainer
var _close_button: Button
var _trade_label: Label
var _buy_row: HBoxContainer
var _sell_row: HBoxContainer
var _bank_row: HBoxContainer
var _bank_terms: Label
var _bank_borrow: Button
var _bank_repay: Button
var _toast: Label
var _notice_timer: Timer

# 차트 내부 상태 (드로우 시 사용)
var _chart_candles: Array = []   # [{o,h,l,c}]
var _chart_ma_fast: Array = []
var _chart_ma_slow: Array = []

# _draw_chart() 중 헬퍼에 넘기는 레이아웃 파라미터
var _dc_lo: float = 0.0
var _dc_hi: float = 1.0
var _dc_pad_t: float = 0.0
var _dc_chart_h: float = 0.0
var _dc_pad_l: float = 0.0
var _dc_chart_w: float = 0.0
var _dc_n: int = 1

func setup(investment_system) -> void:
	inv = investment_system

func _tr(ko_text: String, en_text: String) -> String:
	return LocaleManager.ui(ko_text, en_text)

# ── 폰트 ──────────────────────────────────────────────────────
func _load_fonts() -> void:
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()
	FontKit.attach_emoji_fallback(_font)
	FontKit.attach_emoji_fallback(_font_bold)

func _font_for(lbl: Object, bold: bool = false) -> void:
	var f: Font = _font_bold if bold else _font
	if f and lbl:
		lbl.add_theme_font_override("font", f)
		if lbl is RichTextLabel:
			lbl.add_theme_font_override("normal_font", f)
			lbl.add_theme_font_override("bold_font", _font_bold if _font_bold else f)

# ── 구성 ──────────────────────────────────────────────────────
func _ready() -> void:
	_load_fonts()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	ControllerHints.input_mode_changed.connect(func(_mode, _brand):
		if visible: _refresh_headlines())
	visible = false

func _build_ui() -> void:
	# 배경
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#070a10")
	add_child(bg)

	# 상단 HUD
	var hud_panel := Panel.new()
	hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_panel.offset_bottom = 46
	var hs := StyleBoxFlat.new()
	hs.bg_color = Color("#0e1420")
	hs.border_color = Color("#1e2840")
	hs.border_width_bottom = 1
	hud_panel.add_theme_stylebox_override("panel", hs)
	add_child(hud_panel)
	_hud = RichTextLabel.new()
	_hud.bbcode_enabled = true
	_hud.fit_content = true
	_hud.scroll_active = false
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.offset_left = 22
	_hud.offset_top = 12
	_hud.offset_right = -180
	_font_for(_hud)
	_hud.add_theme_font_size_override("normal_font_size", 15)
	hud_panel.add_child(_hud)
	# 규칙/닫기
	var help_btn := Button.new()
	help_btn.text = "❓"
	help_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	help_btn.offset_left = -196
	help_btn.offset_top = 8
	help_btn.offset_right = -158
	help_btn.offset_bottom = 38
	_style_btn(help_btn, "#0a0a1a", "#5a4510")
	help_btn.pressed.connect(func(): TutorialOverlay.force_show("trading", self))
	help_btn.visible = not FULL_STORY_FLOW.is_full_run()
	help_btn.set_meta("full_story_hidden", true)
	add_child(help_btn)

	var close_btn := Button.new()
	_close_button = close_btn
	close_btn.text = _tr("닫기", "Close")
	close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = -150
	close_btn.offset_top = 8
	close_btn.offset_right = -16
	close_btn.offset_bottom = 38
	_style_btn(close_btn, "#2a1518", "#a04040")
	close_btn.pressed.connect(_on_close)
	_make_focusable(close_btn, "close")
	add_child(close_btn)

	# ── 차트 영역 (상단) ──
	var chart_title := RichTextLabel.new()
	chart_title.bbcode_enabled = true
	chart_title.fit_content = true
	chart_title.scroll_active = false
	chart_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	chart_title.offset_left = 24
	chart_title.offset_top = 58
	chart_title.offset_right = -24
	chart_title.offset_bottom = 92
	_font_for(chart_title)
	chart_title.add_theme_font_size_override("normal_font_size", 18)
	add_child(chart_title)
	_chart_head = chart_title

	_chart = Control.new()
	_chart.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_chart.offset_left = 24
	_chart.offset_top = 98
	_chart.offset_right = -24
	_chart.offset_bottom = 310
	_chart.draw.connect(_draw_chart)
	add_child(_chart)

	# ── 거래 컨트롤 ──
	var orders := VBoxContainer.new()
	orders.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orders.offset_left = 24
	orders.offset_top = 322
	orders.offset_right = -24
	orders.offset_bottom = -48
	add_child(orders)

	var market_note := HBoxContainer.new()
	orders.add_child(market_note)
	_trade_label = Label.new()
	_trade_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_font_for(_trade_label)
	_trade_label.add_theme_font_size_override("font_size", 12)
	_trade_label.add_theme_color_override("font_color", Color("#9aa4b8"))
	market_note.add_child(_trade_label)
	_previous_button = Button.new()
	_style_btn(_previous_button, "#162436", "#4d6887")
	_make_focusable(_previous_button, "last_decision")
	_previous_button.pressed.connect(_read_price_review)
	market_note.add_child(_previous_button)
	_previous_button.hide()

	_buy_row = HBoxContainer.new()
	_buy_row.add_theme_constant_override("separation", 6)
	orders.add_child(_buy_row)

	_sell_row = HBoxContainer.new()
	_sell_row.add_theme_constant_override("separation", 6)
	orders.add_child(_sell_row)

	_bank_row = HBoxContainer.new()
	orders.add_child(_bank_row)
	_bank_terms = Label.new()
	_bank_terms.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bank_terms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_font_for(_bank_terms)
	UIStyle.override_font_size(_bank_terms, "font_size", 12)
	_bank_row.add_child(_bank_terms)
	_bank_borrow = _bank_step_button(true)
	_bank_repay = _bank_step_button(false)

	# ── 자산 목록 (스크롤) ──
	var list_head := Label.new()
	list_head.text = _tr("──  종목  ──  (눌러서 선택)", "──  Assets  ──  (click to select)")
	_font_for(list_head)
	list_head.add_theme_font_size_override("font_size", 14)
	list_head.add_theme_color_override("font_color", Color("#9aa4b8"))
	list_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	orders.add_child(list_head)
	_list_head = list_head

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	orders.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_list_box)
	# Keep the selected row in view when the warning or headlines grow.
	scroll.get_v_scroll_bar().changed.connect(_reveal_focused_asset, CONNECT_DEFERRED)

	# 토스트
	_toast = Label.new()
	_toast.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast.offset_top = -60
	_toast.offset_bottom = -10
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_font_for(_toast)
	_toast.add_theme_font_size_override("font_size", 16)
	_toast.visible = false
	_toast.z_index = 60
	add_child(_toast)
	var notice := StyleBoxFlat.new()
	notice.bg_color = Color("#111a22")
	notice.border_color = Color("#5a7080")
	notice.border_width_top = 1
	_toast.add_theme_stylebox_override("normal", notice)
	_notice_timer = Timer.new()
	_notice_timer.one_shot = true
	_notice_timer.wait_time = 3.4
	_notice_timer.timeout.connect(_toast.hide)
	add_child(_notice_timer)
	_build_order_review()

func _build_order_review() -> void:
	_review = ColorRect.new()
	_review.name = "OrderReview"
	_review.color = Color(0.025, 0.035, 0.05, 0.84)
	add_child(_review)
	_review.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_review.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	UIStyle.beat_panel(panel, Color(UIStyle.C_BG_PANEL), Vector4(26, 24, 26, 24))
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 360
	UIStyle.apply_notice_spacing(column, 12)
	panel.add_child(column)
	_review_title = UIStyle.make_label("", 22, UIStyle.C_TEXT_PRIMARY, true)
	column.add_child(_review_title)
	column.add_child(HSeparator.new())
	_review_amounts = UIStyle.make_label("", 18, UIStyle.C_TEXT_PRIMARY)
	column.add_child(_review_amounts)
	var actions := HBoxContainer.new()
	UIStyle.apply_notice_spacing(actions, 10)
	column.add_child(actions)
	_cancel = Button.new()
	_confirm = Button.new()
	for button in [_cancel, _confirm]:
		actions.add_child(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 46
		_font_for(button)
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_entered.connect(button.grab_focus)
	_cancel.pressed.connect(_dismiss_order)
	_confirm.pressed.connect(_confirm_order)
	for button in [_cancel, _confirm]:
		var other := _cancel if button == _confirm else _confirm
		button.focus_neighbor_left = button.get_path_to(other)
		button.focus_neighbor_right = button.get_path_to(other)
		button.focus_next = button.get_path_to(other)
		button.focus_previous = button.get_path_to(other)
		button.focus_neighbor_top = NodePath(".")
		button.focus_neighbor_bottom = NodePath(".")
	_review.hide()


func _order_quote(side: String, ratio: float) -> Dictionary:
	var loan := 0
	var spend := floori(GameState.money * ratio)
	var cash_change := -spend
	var gross := float(spend)
	var fee := 0.0
	var repaid := 0
	var sale: Dictionary = {}
	if side == "sell":
		sale = inv.sale_quote(_selected, ratio)
		gross = float(sale.get("gross", 0))
		cash_change = roundi(sale.get("proceeds", 0))
		fee = roundi(gross) - cash_change
		if _selected == "gangnam_share":
			repaid = mini(ceili(float(GameState.loans.get("mortgage", 0.0)) * ratio), maxi(0, roundi(GameState.money) + cash_change))
			cash_change -= repaid
	else:
		if side == "mortgage":
			loan = mortgage_loan_for(spend)
			gross += loan
		fee = inv.buy_fee(gross)
	return {"asset": _selected, "side": side, "ratio": ratio, "gross": gross,
		"fee": fee, "cash_change": cash_change, "loan": loan, "repaid": repaid, "balance": GameState.money, "sale": sale}


func _open_order(side: String, ratio: float) -> void:
	if _review.visible:
		return
	_pending_order = _order_quote(side, ratio)
	var order := _pending_order
	var selling := side == "sell"
	var values := {"asset": _name_of(_selected), "amount": _quote_price(order.gross),
		"fee": _quote_price(order.fee), "cash": LocaleManager.format_whole_won(order.cash_change, true),
		"next": _quote_price(GameState.money + order.cash_change)}
	_review_title.text = _bank_copy("trading.order.sell" if selling else "trading.order.buy", "", values)
	_review_amounts.text = _bank_copy("trading.order.sale" if selling else "trading.order.purchase", "", values)
	if selling and order.sale.get("success", false):
		var cost_key := "trading.order.estimated_cost" if order.sale.cost_estimated else "trading.order.cost"
		_review_amounts.text += "\n" + _bank_copy(cost_key, "", {"amount": _quote_price(order.sale.cost_won)})
		_review_amounts.text += "\n" + FULL_STORY_FLOW.TRADING_SESSION.sale_line(order.sale)
	if order.loan > 0 or order.repaid > 0:
		_review_amounts.text += "\n" + _bank_copy("trading.order.loan" if order.loan > 0 else "trading.order.repay", "",
			{"amount": _quote_price(maxi(order.loan, order.repaid))})
	_review_amounts.text += "\n" + _bank_copy("trading.order.balance", "", values)
	_confirm.text = _bank_copy("trading.order.confirm_sell" if selling else "trading.order.confirm_buy", "", {})
	_cancel.text = _tr("취소", "Cancel")
	_review.show()
	_confirm.grab_focus()


func _dismiss_order() -> void:
	_reading_previous = false
	_review_amounts.clip_text = true
	_review_amounts.custom_minimum_size.x = 0
	_review_amounts.autowrap_mode = TextServer.AUTOWRAP_OFF
	_cancel.show()
	_confirm.show()
	_pending_order.clear()
	_review.hide()
	_restore_focus()


func _confirm_order() -> void:
	if _reading_previous:
		_dismiss_order()
		return
	if not _review.visible or _pending_order.is_empty():
		return
	var order := _pending_order.duplicate()
	_dismiss_order()
	if _order_quote(order.side, order.ratio) != order:
		_open_order(order.side, order.ratio)
		return
	match order.side:
		"buy": _do_buy(roundi(order.gross))
		"mortgage": _do_mortgage_buy(-int(order.cash_change), order.loan)
		"sell": _do_sell(order.ratio)


# ── 진입/종료 ─────────────────────────────────────────────────
func open() -> void:
	if visible:
		return
	_notice_timer.stop()
	_toast.hide()
	_entry_balance = float(GameState.money)
	_session_orders.clear()
	_bank_borrowed = 0
	_bank_repaid = 0
	var ids := _asset_ids()
	if _selected == "" or not ids.has(_selected):
		_selected = _pick_default()
	_focus_key = "asset:" + _selected
	if FULL_STORY_FLOW.is_full_run():
		# Read by BranchHabit: the board stays reachable while all in cash.
		GameState.flags["trading_board_opened"] = true
	BGMPlayer.enter_activity_ambience("office")
	visible = true
	for child in get_children():
		if child is Control and bool((child as Control).get_meta("full_story_hidden", false)):
			(child as Control).visible = not FULL_STORY_FLOW.is_full_run()
	if not FULL_STORY_FLOW.is_full_run():
		TutorialOverlay.maybe_show("trading", self)
	_refresh()

func _pick_default() -> String:
	var ids := _asset_ids()
	for aid in GameState.portfolio:
		if ids.has(str(aid)):
			return str(aid)
	return str(ids[0]) if not ids.is_empty() else FEATURED[0]

func _on_close() -> void:
	if not visible:
		return
	if _review.visible:
		_dismiss_order()
		return
	if FULL_STORY_FLOW.is_full_run():
		var watched_asset: String = _selected if _session_orders.is_empty() else str(_session_orders.back().asset_id)
		FULL_STORY_FLOW.TRADING_SESSION.remember_decision(watched_asset, _session_orders, _shown_evidence(watched_asset))
	BGMPlayer.leave_activity_ambience("office", true)
	visible = false
	closed.emit()

## What MainGame receipts for the full-story activity: orders filled this
## session and the change in cash (sells in, buys out), in whole won.
func get_session_summary() -> Dictionary:
	var summary := {
		"game_id": "trading",
		"rounds": _session_orders.size(),
		"trades": _session_orders.size(),
		"net": float(round(float(GameState.money) - _entry_balance)),
	}
	if not _session_orders.is_empty() or _bank_borrowed + _bank_repaid > 0:
		summary["trade_book"] = FULL_STORY_FLOW.TRADING_SESSION.closing(
			_session_orders, GameState.portfolio, GameState.market_prices)
		if _bank_borrowed + _bank_repaid > 0:
			summary["trade_book"]["bank"] = {"borrowed_won": _bank_borrowed, "repaid_won": _bank_repaid}
	return summary

func filled_orders() -> int:
	return _session_orders.size()

static func ledger() -> Dictionary:
	if _ledger_cache.is_empty():
		var text := FileAccess.get_file_as_string(LEDGER_PATH)
		var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
		_ledger_cache = parsed if parsed is Dictionary else {}
	return _ledger_cache

## Assets the run's story has opened, in ledger order. A tier opens when any
## of its flags is set or any of its scenes has been played; a holding always
## stays listed so it can be sold.
static func unlocked_asset_ids(flags: Dictionary, portfolio: Dictionary,
		event_log: Array = []) -> Array:
	var seen := {}
	for logged in event_log:
		if logged is Dictionary:
			seen[str((logged as Dictionary).get("event_id", ""))] = true
	var ids: Array = []
	for raw in ledger().get("tiers", []):
		if not raw is Dictionary:
			continue
		var tier: Dictionary = raw
		var open := bool(tier.get("available_from_start", false))
		for flag_id in tier.get("requires_any", []):
			if bool(flags.get(str(flag_id), false)):
				open = true
				break
		for event_id in tier.get("requires_any_event", []):
			if seen.has(str(event_id)):
				open = true
				break
		if not open:
			continue
		for aid in tier.get("assets", []):
			if not ids.has(str(aid)):
				ids.append(str(aid))
	for aid in portfolio:
		if not ids.has(str(aid)):
			ids.append(str(aid))
	return ids

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_close()

func _make_focusable(control: Control, key: String) -> void:
	control.set_meta("trading_focus_key", key)
	if control is BaseButton and control.disabled:
		control.focus_mode = Control.FOCUS_NONE
		return
	control.focus_mode = Control.FOCUS_ALL
	# Hover and pad focus point at the same control.
	control.mouse_entered.connect(func():
		if is_instance_valid(control) and control.is_visible_in_tree() \
				and control.focus_mode != Control.FOCUS_NONE:
			control.grab_focus())
	control.focus_entered.connect(func(): _focus_key = key)

func _bank_step_button(borrowing: bool) -> Button:
	var button := Button.new()
	_style_btn(button, "#162436", "#4d6887")
	_make_focusable(button, "bank:borrow" if borrowing else "bank:repay")
	button.pressed.connect(transact_bank_step.bind(borrowing))
	_bank_row.add_child(button)
	return button


func _bank_copy(key: String, fallback: String, values: Dictionary) -> String:
	var authored := str(BANK_COPY.data[key].get(LocaleManager.language, ""))
	return fallback if authored.is_empty() else authored.format(values)


func _can_transact_bank_step(borrowing: bool) -> bool:
	var owed := float(GameState.loans.get("bank", 0))
	if borrowing:
		return owed + BANK_STEP <= GameState.get_loan_limit("bank")
	return owed >= BANK_STEP and GameState.money >= BANK_STEP


func transact_bank_step(borrowing: bool) -> bool:
	if not visible or not FULL_STORY_FLOW.is_full_run() or not _can_transact_bank_step(borrowing):
		return false
	if borrowing:
		if not GameState.borrow("bank", BANK_STEP):
			return false
		_bank_borrowed += BANK_STEP
	else:
		if not GameState.repay("bank", BANK_STEP):
			return false
		_bank_repaid += BANK_STEP
	_refresh()
	return true


func _refresh_bank_row() -> void:
	_bank_row.visible = FULL_STORY_FLOW.is_full_run()
	if not _bank_row.visible:
		return
	var principal := float(GameState.loans.get("bank", 0))
	var rate := GameState.get_loan_rate("bank")
	var amount: String = GameState.format_money(BANK_STEP)
	var product_name := GameState.get_loan_name("bank")
	var owed := LocaleManager.format_whole_won(roundi(principal))
	var limit := LocaleManager.format_whole_won(roundi(GameState.get_loan_limit("bank")))
	var interest := LocaleManager.format_whole_won(roundi(GameState.settle_cash(principal * rate)))
	var terms := _tr("%s — 월 이자 %.2f%% (연 %.1f%%)", "%s — Monthly %.2f%% (Annual %.1f%%)") % [product_name, rate * 100.0, rate * 1200.0]
	terms += _tr("  잔액 %s / 한도 %s", "  Balance %s / Limit %s") % [owed, limit]
	terms += _tr("  (월 이자 %s)", "  (Monthly interest %s)") % interest
	_bank_terms.text = _bank_copy("trading.bank.terms", terms, {
		"name": product_name, "principal": owed, "limit": limit, "annual_rate": "%.1f%%" % (rate * 1200.0), "interest": interest})
	_bank_borrow.text = _bank_copy("trading.bank.borrow", "+" + amount, {"amount": amount})
	_bank_repay.text = _bank_copy("trading.bank.repay", "−" + amount, {"amount": amount})
	_bank_borrow.disabled = not _can_transact_bank_step(true)
	_bank_repay.disabled = not _can_transact_bank_step(false)
	for button in [_bank_borrow, _bank_repay]:
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL


func _enabled_order_buttons(row: HBoxContainer) -> Array[Button]:
	var buttons: Array[Button] = []
	for child in row.get_children():
		if child is Button and not child.disabled:
			buttons.append(child)
	return buttons

func _wire_order_focus(first_asset: Button) -> void:
	var rows: Array = [[_close_button]]
	if _previous_button.visible:
		rows.append([_previous_button])
	for row in [_buy_row, _sell_row, _bank_row]:
		if not row.visible:
			continue
		var buttons := _enabled_order_buttons(row)
		if not buttons.is_empty():
			rows.append(buttons)
	rows.append([first_asset])
	for r in range(rows.size()):
		var buttons: Array = rows[r]
		for i in buttons.size():
			var button: Button = buttons[i]
			if r > 0:
				var above: Array = rows[r - 1]
				button.focus_neighbor_top = button.get_path_to(above[mini(i, above.size() - 1)])
			if r < rows.size() - 1:
				var below: Array = rows[r + 1]
				button.focus_neighbor_bottom = button.get_path_to(below[mini(i, below.size() - 1)])
			if r > 0 and r < rows.size() - 1:
				button.focus_neighbor_left = button.get_path_to(buttons[maxi(0, i - 1)])
				button.focus_neighbor_right = button.get_path_to(buttons[mini(buttons.size() - 1, i + 1)])

func _restore_focus() -> void:
	if not visible or _review.visible:
		return
	var fallback: Control = null
	for node in find_children("*", "Control", true, false):
		var control := node as Control
		if not control.has_meta("trading_focus_key") or not control.is_visible_in_tree() \
				or control.is_queued_for_deletion():
			continue
		if control is Button and (control as Button).disabled:
			continue
		if str(control.get_meta("trading_focus_key")) == _focus_key:
			control.grab_focus()
			call_deferred("_reveal_focused_asset")
			return
		if fallback == null and str(control.get_meta("trading_focus_key")).begins_with("asset:"):
			fallback = control
	if fallback != null:
		fallback.grab_focus()
		call_deferred("_reveal_focused_asset")

func _reveal_focused_asset() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and focused.get_parent() == _list_box:
		var scroll := _list_box.get_parent() as ScrollContainer
		scroll.ensure_control_visible(focused)

# ── 갱신 ──────────────────────────────────────────────────────
func _asset_ids() -> Array:
	if FULL_STORY_FLOW.is_full_run():
		return unlocked_asset_ids(GameState.flags, GameState.portfolio, GameState.event_log)
	var ids: Array = FEATURED.duplicate()
	for aid in GameState.portfolio:
		if not ids.has(str(aid)):
			ids.append(str(aid))
	return ids

func _name_of(aid: String) -> String:
	for a in DataRegistry.assets:
		if str(a.get("id", "")) == aid:
			return str(a.get("name", aid))
	return aid

func _quote_change(aid: String) -> String:
	var hist: Array = GameState.price_history.get(aid, [])
	if hist.size() < 2:
		return "[color=#94a0b4]—[/color]"
	var change := (float(hist[-1]) - float(hist[-2])) / maxf(float(hist[-2]), 0.01) * 100.0
	if roundi(change * 10.0) == 0:
		return "[color=#94a0b4]0.0%[/color]"
	var color := "#00c896" if change > 0 else "#ff5252"
	var arrow := "▲" if change > 0 else "▼"
	return "[color=%s]%s %+.1f%%[/color]" % [color, arrow, change]

static func _quote_price(amount: float) -> String:
	return LocaleManager.format_whole_won(roundi(amount))

func _refresh() -> void:
	if not visible:
		return

	# HUD
	var cash: float = GameState.money
	var assets: float = GameState.get_total_asset_value()
	var fg: int = int(GameState.market_context.get("fear_greed", 50))
	var cyc: String = str(GameState.market_context.get("cycle", "neutral"))
	var cyc_label: String = {
		"bull": _tr("🟢 상승장", "🟢 Bull"),
		"bear": _tr("🔴 하락장", "🔴 Bear"),
		"neutral": _tr("⚪ 횡보", "⚪ Sideways"),
	}.get(cyc, _tr("⚪ 횡보", "⚪ Sideways"))
	var full_run := FULL_STORY_FLOW.is_full_run()
	if full_run:
		# ORDER-835 E5: the full run does not name the phase. The chart's
		# moving averages, the headlines and people's talk are what a reader reads.
		cyc_label = ""
		_refresh_headlines()
	var ap: int = GameState.action_points
	var target_text := _tr("30억", GameState.format_money(GameState.GANGNAM_TARGET))
	var ap_col: String = "#4adfaa" if ap > 0 else "#ff6060"
	if full_run:
		_hud.offset_top = 7
		_hud.text = _tr(
			"순자산  [font_size=22][b]%s[/b][/font_size] [color=#94a0b4]/ %s[/color]    현금  [b]%s[/b]    [color=#b1bed0]공포·탐욕 %d[/color]",
			"Net worth  [font_size=22][b]%s[/b][/font_size] [color=#94a0b4]/ %s[/color]    Cash  [b]%s[/b]    [color=#b1bed0]Fear/Greed %d[/color]"
		) % [_quote_price(assets), target_text, _quote_price(cash),
			fg]
	else:
		_hud.offset_top = 12
		var pct := clampi(int(assets / GameState.GANGNAM_TARGET * 100.0), 0, 100)
		_hud.text = _tr(
			"[b]💰 현금 %s[/b]    📊 총자산 [b]%s[/b] / %s [color=#aaa](%d%%)[/color]    %s  공포·탐욕 %d    [color=%s]⚡%d[/color]",
			"[b]💰 Cash %s[/b]    📊 Net Worth [b]%s[/b] / %s [color=#aaa](%d%%)[/color]    %s  Fear/Greed %d    [color=%s]⚡%d[/color]"
		) % [GameState.format_money(cash), GameState.format_money(assets), target_text, pct, cyc_label, fg, ap_col, ap]

	# 차트 헤더 — 현재가 + 변동 + 포지션 P&L
	var price: float = float(GameState.market_prices.get(_selected, 0.0))
	var owned: Dictionary = GameState.portfolio.get(_selected, {})
	var qty: float = float(owned.get("quantity", 0.0))
	var hold_val: float = qty * price
	var avg: float = float(owned.get("avg_price", 0.0))
	var pl_str: String = ""
	if qty > 0 and avg > 0:
		var pl: float = (price - avg) / avg * 100.0
		var rate := "%+.1f%%" % pl if roundi(pl * 10) != 0 else "0.0%"
		var price_label := _bank_copy("trading.position.price", "", {"rate": rate})
		pl_str = "   [color=#c8a050]%s %s[/color]   %s" % [
			_tr("보유", "Holdings"), GameState.format_money(hold_val), price_label]

	_chart_head.text = "[b]%s[/b]   [b]%s[/b]   %s%s" % [
		_name_of(_selected), _quote_price(price), _quote_change(_selected), pl_str]

	# 캔들 & MA 데이터 계산
	_prepare_chart_data()
	_chart.queue_redraw()

	# 거래 컨트롤
	if not full_run:
		_previous_button.hide()
	_build_trade_controls(cash, qty, price, ap)
	_refresh_bank_row()

	# 자산 목록
	for c in _list_box.get_children():
		_list_box.remove_child(c)
		c.queue_free()
	var previous_row: Button = null
	for aid in _asset_ids():
		var row := _make_asset_row(str(aid))
		_list_box.add_child(row)
		if previous_row != null:
			previous_row.focus_neighbor_bottom = previous_row.get_path_to(row)
			row.focus_neighbor_top = row.get_path_to(previous_row)
		previous_row = row
	if full_run and _list_box.get_child_count() > 0:
		_wire_order_focus(_list_box.get_child(0) as Button)
		for asset_button: Button in _list_box.get_children():
			if asset_button.get_meta("trading_focus_key") == "asset:" + _selected:
				for order_row in [_buy_row, _sell_row]:
					var available := _enabled_order_buttons(order_row)
					if not available.is_empty():
						available[0].focus_neighbor_left = available[0].get_path_to(asset_button)
				break
	call_deferred("_restore_focus")

func _prepare_chart_data() -> void:
	var hist: Array = GameState.price_history.get(_selected, [])
	_chart_candles = []
	_chart_ma_fast = []
	_chart_ma_slow = []
	if hist.size() < 2:
		return

	# Only monthly closes are recorded. Show each change from the preceding
	# close without inventing intramonth extremes or a trading volume.
	for i in range(hist.size()):
		var closing := float(hist[i])
		var opening := float(hist[maxi(0, i - 1)])
		_chart_candles.append({"o": opening, "h": maxf(opening, closing),
			"l": minf(opening, closing), "c": closing})
	_chart_ma_fast = _calc_ma(hist, MA_FAST)
	_chart_ma_slow = _calc_ma(hist, MA_SLOW)

func _calc_ma(prices: Array, period: int) -> Array:
	var result: Array = []
	for i in range(prices.size()):
		if i < period - 1:
			result.append(NAN)
			continue
		var sum := 0.0
		for j in range(period):
			sum += float(prices[i - j])
		result.append(sum / float(period))
	return result

func _build_trade_controls(cash: float, qty: float, price: float, ap: int) -> void:
	for c in _buy_row.get_children():
		_buy_row.remove_child(c)
		c.queue_free()
	for c in _sell_row.get_children():
		_sell_row.remove_child(c)
		c.queue_free()
	if FULL_STORY_FLOW.is_full_run():
		_build_full_story_trade_controls(cash, qty, price)
		return
	var can_trade: bool = ap > 0
	_trade_label.text = (_tr("매수/매도 시 시간(⚡) 1 소비  |  캔들 MA5=5개월 MA20=20개월 평균", "Buy/Sell consumes 1 time (⚡)  |  Candles use MA5=5-month, MA20=20-month averages") if can_trade
		else _tr("⚡ 시간이 없다 — 이번 달은 관망만. (닫고 다음 달)", "⚡ No time left — observe this month. Close and advance."))

	# ── 매수 ──
	var buy_lbl := Label.new()
	buy_lbl.text = _tr("  매수 ", "  Buy ")
	_font_for(buy_lbl, true)
	buy_lbl.add_theme_color_override("font_color", Color("#00c896"))
	_buy_row.add_child(buy_lbl)

	# 현금 비율 기반 버튼
	for pair in [["10%", 0.10], ["25%", 0.25], ["50%", 0.50], [_tr("전량", "All"), 1.0]]:
		var b := Button.new()
		b.text = str(pair[0])
		_style_btn(b, "#0e2018", "#1e7a52")
		var ratio: float = float(pair[1])
		var amt: int = int(cash * ratio)
		b.disabled = not can_trade or cash < price or amt < int(price)
		b.pressed.connect(func(): _do_buy(int(cash * ratio)))
		_buy_row.add_child(b)

	# 고정 금액 추가 (단, 잔고 충분한 것만)
	for fixed_amt in [100_000, 1_000_000, 10_000_000]:
		if float(fixed_amt) <= cash:
			var b := Button.new()
			b.text = GameState.format_money(float(fixed_amt))
			_style_btn(b, "#0a1c14", "#166642")
			b.disabled = not can_trade
			var a: int = fixed_amt
			b.pressed.connect(func(): _do_buy(a))
			_buy_row.add_child(b)

	# ── 매도 ──
	var sell_lbl := Label.new()
	sell_lbl.text = _tr("  매도 ", "  Sell ")
	_font_for(sell_lbl, true)
	sell_lbl.add_theme_color_override("font_color", Color("#ff6b6b"))
	_sell_row.add_child(sell_lbl)
	var has_hold: bool = qty > 0
	for pair in [["25%", 0.25], ["50%", 0.50], ["75%", 0.75], [_tr("전량", "All"), 1.0]]:
		var b := Button.new()
		b.text = str(pair[0])
		_style_btn(b, "#201012", "#7a2e2e")
		b.disabled = not can_trade or not has_hold
		var r: float = float(pair[1])
		b.pressed.connect(func(): _do_sell(r))
		_sell_row.add_child(b)

	# 보유 P&L 요약
	if has_hold and float(GameState.portfolio.get(_selected, {}).get("avg_price", 0.0)) > 0:
		var avg: float = float(GameState.portfolio.get(_selected, {}).get("avg_price", 0.0))
		var cur: float = float(GameState.market_prices.get(_selected, 0.0))
		var pl_pct: float = (cur - avg) / avg * 100.0
		var pl_color: String = "#00c896" if pl_pct >= 0 else "#ff5252"
		var pl_lbl := Label.new()
		pl_lbl.text = "  (%+.1f%%)" % pl_pct
		if roundi(pl_pct * 10) == 0:
			pl_color = "#94a0b4"
			pl_lbl.text = "  (0.0%)"
		pl_lbl.add_theme_font_size_override("font_size", 14)
		pl_lbl.add_theme_color_override("font_color", Color(pl_color))
		_font_for(pl_lbl, true)
		_sell_row.add_child(pl_lbl)

## ORDER-835 E5: this month's headlines on the asset list header. They move
## next month's prices; some are wrong and move them the other way. No impact
## number or rumour tag: reading them is the skill.
func _refresh_headlines() -> void:
	if _list_head == null:
		return
	var head := _tr("──  종목  ──", "──  Assets  ──")
	if FULL_STORY_FLOW.is_full_run():
		head = _tr("투자 계좌   ·   [%s] 종목 선택", "Investment account   ·   [%s] Select asset") % ControllerHints.south()
	var talk := overheard_line()
	var headlines := latest_headlines(1 if not talk.is_empty() else 2)
	if headlines.is_empty() and talk.is_empty():
		_list_head.text = head
		return
	if not headlines.is_empty():
		head += _tr("    뉴스: ", "    News: ") + "  /  ".join(headlines)
	if not talk.is_empty():
		head += "\n" + _tr("들은 말: ", "Overheard: ") + talk
	_list_head.text = head


## ORDER-835 E5: what people around Minjun say while a crypto mania runs. It
## turns as greed climbs; the last stage is the top a reader sells into.
## After the break the room goes quiet. No number, no advice.
static func overheard_line(context: Dictionary = GameState.market_context) -> String:
	var mania: Variant = context.get("crypto_bubble")
	if not mania is Dictionary:
		return ""
	if bool(mania.get("burst_now", false)):
		return LocaleManager.ui("밤에 단톡방을 열었다. 어제 올라온 코인 얘기가 아직 맨 아래다.",
			"I open the group chat that night. Yesterday’s message about the coin is still the last one.")
	if not bool(mania.get("active", false)):
		return ""
	var greed := int(context.get("fear_greed", 50))
	if greed >= 85:
		return LocaleManager.ui("택시 기사와 백미러로 눈이 마주친다. “손님도 그 코인 하시죠?”",
			"The cabby catches my eye in the mirror. “You’re in on that coin too, right?”")
	if greed >= 70:
		return LocaleManager.ui("편의점 알바생이 바코드를 찍고는 다시 밈코인 시세를 본다.",
			"The convenience store clerk scans a barcode, then looks back at the meme coin price.")
	return LocaleManager.ui("점심 메뉴를 고르던 회사 단톡방에 코인 수익 캡처가 올라왔다.",
		"The work chat was picking a lunch spot when someone posted a screenshot of their crypto gains.")


# JSON slot loads can turn 2026 and 6 into 2026.0 and 6.0. The month also
# seeds the headline topic, so it must have the same spelling after a load.
static func _headline_month_key(row: Dictionary) -> String:
	var year: Variant = row.get("year", "")
	var month: Variant = row.get("month", "")
	return "%s-%s" % [int(year) if year is float else year, int(month) if month is float else month]


## Show this month's real market bulletins first, then fill the remaining room
## with regular news. Both resolve in the current language after a load.
static func latest_headlines(limit: int) -> Array:
	var labels: Array = []
	for fact in _headline_sources(limit):
		labels.append(_review_evidence(fact))
	return labels


static func _headline_sources(limit: int) -> Array[Dictionary]:
	var stories: Array[Dictionary] = []
	if limit <= 0:
		return stories
	var boom: Variant = GameState.market_context.get("gangnam_boom")
	if not MARKET.gangnam_bulletin(boom).is_empty():
		stories.append({"kind": "gangnam", "category": "real_estate",
			"started_now": boom.get("started_now", false), "ended_now": boom.get("ended_now", false)})
	var mania: Variant = GameState.market_context.get("crypto_bubble")
	if stories.size() < limit and not MARKET.crypto_bulletin(mania).is_empty():
		stories.append({"kind": "crypto", "category": "crypto",
			"started_now": mania.get("started_now", false), "burst_now": mania.get("burst_now", false)})
	var news: Array = GameState.news_log
	if stories.size() >= limit or news.is_empty() or not news.back() is Dictionary:
		return stories
	var month_key := _headline_month_key(news.back())
	for i in range(news.size() - 1, -1, -1):
		if not news[i] is Dictionary:
			continue
		var row: Dictionary = news[i]
		if _headline_month_key(row) != month_key:
			break
		var effect: Dictionary = row.get("market_effect", row.get("market_effects", {}))
		var fact: Dictionary = {"kind": "news", "category": str(effect.get("category", "")), "id": row.get("id", ""), "month": month_key}
		if _current_template(str(fact.id)).is_empty():
			fact["fallback"] = {"headline": row.get("headline", ""), "topics": row.get("topics", [])}
			fact["locale"] = LocaleManager.language
		stories.append(fact)
		if stories.size() == limit:
			break
	return stories


static func _headline_text(row: Dictionary, month_key: String) -> String:
	var current: Dictionary = _current_template(str(row.get("id", "")))
	if not current.is_empty():
		row = current
	var topics: Array = row.get("topics", [])
	var topic := ""
	if not topics.is_empty():
		topic = str(topics[absi(hash(str(row.get("id", "")) + month_key)) % topics.size()])
	return str(row.get("headline", "")).format({"topic": topic})


static func _shown_evidence(asset: String) -> Dictionary:
	var context: Dictionary = GameState.market_context
	var mania: Variant = context.get("crypto_bubble")
	if asset in ["bitcoin", "ethereum", "meme_coin"] and not overheard_line().is_empty():
		return {"kind": "talk", "crypto_bubble": {"active": mania.get("active", false), "burst_now": mania.get("burst_now", false)},
			"fear_greed": context.get("fear_greed", 50)}
	var shown := _headline_sources(2 if overheard_line().is_empty() else 1)
	var category: String = str(DataRegistry.get_asset(asset).get("category", ""))
	for fact in shown:
		if fact.get("category", "") == category:
			return fact
	return {} if shown.is_empty() else shown[0]


static func _review_evidence(fact: Dictionary) -> String:
	match fact.get("kind", ""):
		"talk": return overheard_line(fact)
		"gangnam": return MARKET.gangnam_bulletin(fact)
		"crypto": return MARKET.crypto_bulletin(fact)
		"news":
			var row: Dictionary = fact.get("fallback", {}).duplicate() if fact.get("locale") == LocaleManager.language else {}
			row["id"] = fact.id
			return _headline_text(row, str(fact.month))
	return ""


func _read_price_review() -> void:
	var row: Dictionary = GameState.market_context.get("desk_review", {})
	if row.is_empty() or _review.visible:
		return
	var values := {
		"asset": _name_of(str(row.asset)), "week": int(row.turn), "updated": int(row.updated),
		"from": _quote_price(row.entry), "to": _quote_price(row.price),
		"change": "%+.2f%%" % (100.0 * (float(row.price) / float(row.entry) - 1.0)),
		"action": _bank_copy("trading.review." + str(row.action), "", {}),
		"value": _quote_price(row.value), "pnl": LocaleManager.format_whole_won(int(row.value) - int(row.cost), true),
		"fees": _quote_price(row.fees), "realized": LocaleManager.format_whole_won(int(row.realized), true)}
	_review_title.text = _bank_copy("trading.review.title", "", values)
	var lines := PackedStringArray([_bank_copy("trading.review.decision", "", values)])
	var evidence := _review_evidence(row.evidence)
	if not evidence.is_empty():
		lines.append(_bank_copy("trading.review.evidence", "", {"text": evidence}))
	lines.append(_bank_copy("trading.review.quote", "", values))
	if row.holding:
		lines.append(_bank_copy("trading.review.position", "", values))
	else:
		lines.append(_bank_copy("trading.review.no_position", "", {}))
	lines.append(_bank_copy("trading.review.costs", "", values))
	if row.estimated:
		lines.append(_bank_copy("trading.review.estimate", "", {}))
	_review_amounts.clip_text = false
	_review_amounts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_review_amounts.custom_minimum_size.x = minf(520.0, get_viewport_rect().size.x - 96)
	_review_amounts.text = "\n".join(lines)
	_reading_previous = true
	_cancel.hide()
	_confirm.text = _tr("닫기", "Close")
	_review.show()
	_confirm.grab_focus()


static func _current_template(news_id: String) -> Dictionary:
	if news_id.is_empty():
		return {}
	for template in DataRegistry.news_templates:
		if template is Dictionary and str((template as Dictionary).get("id", "")) == news_id:
			return template
	return {}


static func october_wallet() -> String:
	return preload("res://scenes/ui/DecisionPhone.gd").line("portfolio") % [
		_quote_price(GameState._weekly_commitment_portfolio_value()),
		_quote_price(GameState.get_housing_expense())]

## Full story: ratio buttons only, spent against this session's orders.
func _build_full_story_trade_controls(cash: float, qty: float, price: float) -> void:
	var next_week: int = GameState.turn + 5 - GameState.week_of_month
	var update_key: String = "trading.review.next" if next_week <= GameState.RUN_TURN_LIMIT else "trading.review.final"
	var update_text := _bank_copy(update_key, "", {"week": next_week})
	var review: Dictionary = GameState.market_context.get("desk_review", {})
	_previous_button.visible = not review.is_empty()
	if _previous_button.visible:
		_previous_button.text = _bank_copy("trading.review.button", "", {"week": int(review.updated)})
	var note := update_text + "  ·  " + _bank_copy("trading.review.rates", "", {"buy": "%.1f%%" % inv.buy_fee(100)})
	if GameState.turn >= 37 and GameState.turn <= 40:
		note = october_wallet() + "\n" + note
	if int(GameState.mental) < 70:
		note += _tr("\n손끝이 자꾸 엇나간다. 주문을 넣을 때마다 조금 비싸게 산 기분이 든다.",
			"\nHis fingers keep slipping. Every order feels like it filled a little too high.")
	_trade_label.text = note
	var buy_lbl := Label.new()
	buy_lbl.text = _tr("  매수 ", "  Buy ")
	_font_for(buy_lbl, true)
	buy_lbl.add_theme_color_override("font_color", Color("#00c896"))
	_buy_row.add_child(buy_lbl)
	var min_invest := _min_invest(_selected, price)
	for i in range(BUY_RATIOS.size()):
		var ratio: float = float(BUY_RATIOS[i])
		var b := Button.new()
		b.text = _tr("현금 %d%%", "%d%% of cash") % int(round(ratio * 100.0))
		_style_btn(b, "#0e2018", "#1e7a52")
		b.disabled = price <= 0.0 or cash * ratio < min_invest
		b.pressed.connect(_open_order.bind("buy", ratio))
		_make_focusable(b, "buy:%d" % i)
		var order_amount := int(floor(cash * ratio))
		var quote := _tr("%s 매수 · 주문 금액 %s", "Buy %s · Order amount %s") % [_name_of(_selected), _quote_price(order_amount)]
		b.focus_entered.connect(func(): _trade_label.text = quote + "\n" + note)
		b.focus_exited.connect(func(): _trade_label.text = note)
		_buy_row.add_child(b)
	if _selected == "gangnam_share":
		# ORDER-835 E5 3: half the cash plus up to twice that as a mortgage.
		var own: int = int(floor(cash * 0.5))
		var loan: int = mortgage_loan_for(own)
		var mb := Button.new()
		mb.text = _tr("현금 50%% + 대출 %s", "50%% of cash + loan %s") % GameState.format_money(float(loan))
		_style_btn(mb, "#1a1630", "#5b4bb0")
		mb.disabled = not can_fund_mortgage(own, loan)
		mb.pressed.connect(_open_order.bind("mortgage", 0.5))
		_make_focusable(mb, "buy:mortgage")
		_buy_row.add_child(mb)
	var sell_lbl := Label.new()
	sell_lbl.text = _tr("  매도 ", "  Sell ")
	_font_for(sell_lbl, true)
	sell_lbl.add_theme_color_override("font_color", Color("#ff6b6b"))
	_sell_row.add_child(sell_lbl)
	for i in range(SELL_RATIOS.size()):
		var r: float = float(SELL_RATIOS[i])
		var b := Button.new()
		b.text = _tr("보유 %d%%", "%d%% of holding") % int(round(r * 100.0))
		_style_btn(b, "#201012", "#7a2e2e")
		b.disabled = qty <= 0.0
		b.pressed.connect(_open_order.bind("sell", r))
		_make_focusable(b, "sell:%d" % i)
		_sell_row.add_child(b)

func _min_invest(aid: String, price: float) -> float:
	for a in DataRegistry.assets:
		if str(a.get("id", "")) == aid:
			return float(a.get("min_invest", price))
	return price

func _make_asset_row(aid: String) -> Button:
	var price: float = float(GameState.market_prices.get(aid, 0.0))
	var owned: Dictionary = GameState.portfolio.get(aid, {})
	var qty: float = float(owned.get("quantity", 0.0))
	var avg: float = float(owned.get("avg_price", 0.0))
	var hold_str: String = ""
	if qty > 0 and avg > 0:
		var pl_pct: float = (price - avg) / avg * 100.0
		var pl_col: String = "#00c896" if pl_pct >= 0 else "#ff5252"
		hold_str = "  [color=#c8a050]● %s[/color]  [color=%s]%+.1f%%[/color]" % [
			GameState.format_money(qty * price), pl_col, pl_pct]
		if roundi(pl_pct * 10) == 0:
			hold_str = "  [color=#c8a050]● %s[/color]  [color=#94a0b4]0.0%%[/color]" % GameState.format_money(qty * price)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.custom_minimum_size = Vector2(0, 34)
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_for(rt)
	rt.add_theme_font_size_override("normal_font_size", 13)
	var mark: String = "▸ " if aid == _selected else "   "
	rt.text = "%s[b]%s[/b]   %s   %s%s" % [
		mark, _name_of(aid), _quote_price(price), _quote_change(aid), hold_str]
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 36)
	btn.flat = true
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#11161f") if aid == _selected else Color("#0b0f16")
	st.border_color = Color("#3a4a6a") if aid == _selected else Color("#161c28")
	st.border_width_left = 3
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	btn.add_theme_stylebox_override("normal", st)
	var hov := st.duplicate()
	hov.bg_color = Color("#161d2a")
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", st)
	var cap: String = aid
	btn.pressed.connect(func(): _select(cap, true))
	if FULL_STORY_FLOW.is_full_run():
		_make_focusable(btn, "asset:" + aid)
		var focus_st := st.duplicate()
		focus_st.border_color = Color("#8fb4ff")
		btn.add_theme_stylebox_override("focus", focus_st)
	btn.add_child(rt)
	rt.set_anchors_preset(Control.PRESET_FULL_RECT)
	rt.offset_left = 12
	rt.offset_top = 7
	return btn

func _select(aid: String, enter_orders: bool = false) -> void:
	_selected = aid
	AudioManager.play("click", -6.0)
	_pulse_node(_chart, 1.01, 0.16)
	_refresh()
	if enter_orders and FULL_STORY_FLOW.is_full_run():
		for row in [_buy_row, _sell_row]:
			var buttons := _enabled_order_buttons(row)
			if not buttons.is_empty():
				buttons[0].grab_focus()
				break

# ── 거래 ──────────────────────────────────────────────────────
## The mortgage that buying with `own` cash may carry: twice `own` at most,
## within the loan-to-value limit after the purchase.
static func mortgage_loan_for(own: int) -> int:
	if own <= 0:
		return 0
	var owed := float(GameState.loans.get("mortgage", 0.0))
	var ltv := float(GameState.MORTGAGE_LTV)
	var joint := float(GameState.joint_mortgage_allowance())
	var room := (ltv * (GameState.get_home_value() + float(own)) + joint - owed) / maxf(0.01, 1.0 - ltv)
	return maxi(0, int(floor(minf(float(own) * 2.0 + joint, room))))


func can_fund_mortgage(own: int, loan: int) -> bool:
	var price := float(GameState.market_prices.get("gangnam_share", 0.0))
	return price > 0.0 and own >= _min_invest("gangnam_share", price) and loan >= 1_000_000


func _do_mortgage_buy(own: int, loan: int) -> void:
	if not FULL_STORY_FLOW.is_full_run() or _selected != "gangnam_share":
		return
	if not can_fund_mortgage(own, loan) or own != floori(GameState.money * 0.5) \
			or loan != mortgage_loan_for(own) or _selected not in _asset_ids():
		return
	if not GameState.borrow_mortgage(float(loan), float(own + loan)):
		_flash(_tr("대출이 나오지 않았다", "The loan was refused"), "#ff5252"); return
	_do_buy(own + loan)


func _do_buy(krw: int) -> void:
	var full_run := FULL_STORY_FLOW.is_full_run()
	if not full_run and GameState.action_points <= 0:
		_flash(_tr("⚡ 시간이 없다", "⚡ No time left"), "#ff5252"); return
	if GameState.money < float(krw) or krw <= 0:
		_flash(_tr("현금이 부족하다", "Not enough cash"), "#ff5252"); return
	var price: float = float(GameState.market_prices.get(_selected, 0.0))
	if price <= 0:
		_flash(_tr("가격 데이터 없음", "No price data"), "#ff5252"); return
	if full_run:
		var bought: Dictionary = inv.buy_asset(_selected, float(krw))
		if not bool(bought.get("success", false)):
			_flash(str(bought.get("message", "")), "#ff5252"); return
		_session_orders.append(FULL_STORY_FLOW.TRADING_SESSION.fill(_selected, "buy", bought))
	elif not GameState.spend_ap():
		return
	AudioManager.play("buy")
	if not full_run:
		inv.buy_asset(_selected, float(krw))
	_flash(_tr("매수 체결 · %s  %s", "Buy filled · %s  %s") % [
		_name_of(_selected), _quote_price(krw)], "#97ddcb")
	GameState.stats_changed.emit()
	_refresh()

func _do_sell(ratio: float) -> void:
	if not FULL_STORY_FLOW.is_full_run() and GameState.action_points <= 0:
		_flash(_tr("⚡ 시간이 없다", "⚡ No time left"), "#ff5252"); return
	var owned: Dictionary = GameState.portfolio.get(_selected, {})
	if float(owned.get("quantity", 0.0)) <= 0:
		_flash(_tr("보유 수량이 없다", "No holdings to sell"), "#ff5252"); return
	var full_run := FULL_STORY_FLOW.is_full_run()
	if not full_run and not GameState.spend_ap():
		return
	var owed_home := float(GameState.loans.get("mortgage", 0.0))
	var sold: Dictionary = inv.sell_asset(_selected, ratio)
	if not bool(sold.get("success", false)):
		_flash(str(sold.get("message", "")), "#ff5252")
		return
	if full_run:
		# ORDER-835 E5 3: selling the Gangnam share pays its mortgage down by
		# the same share, from the proceeds.
		if _selected == "gangnam_share" and owed_home > 0.0:
			GameState.repay("mortgage", ceilf(owed_home * clampf(ratio, 0.0, 1.0)))
		_session_orders.append(FULL_STORY_FLOW.TRADING_SESSION.fill(_selected, "sell", sold))
	var filled := FULL_STORY_FLOW.TRADING_SESSION.sale_heading(_name_of(_selected), sold.proceeds)
	_flash(filled + "\n" + FULL_STORY_FLOW.TRADING_SESSION.sale_line(sold), "#97ddcb" if sold.profit >= 0 else "#efada6")

	GameState.stats_changed.emit()
	_refresh()

func _flash(msg: String, color: String) -> void:
	if not is_instance_valid(_toast):
		return
	_toast.text = msg
	_toast.add_theme_color_override("font_color", Color(color))
	_toast.visible = true
	_notice_timer.start()

func _draw_chart() -> void:
	var sz: Vector2 = _chart.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	_chart.draw_rect(Rect2(Vector2.ZERO, sz), Color("#0a0e16"))

	var pad_l: float = 64.0   # Y축 레이블 공간
	var pad_r: float = 12.0
	var pad_t: float = 12.0
	var pad_b: float = 12.0

	if _chart_candles.is_empty():
		_chart.draw_string(_font if _font else ThemeDB.fallback_font,
			Vector2(pad_l + 8.0, sz.y * 0.5),
			_tr("가격 기록 축적 중", "Price history building"),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#5a6478"))
		return

	# 가격 범위
	var lo: float = INF
	var hi: float = -INF
	for candle in _chart_candles:
		lo = min(lo, float(candle["l"]))
		hi = max(hi, float(candle["h"]))
	if hi <= lo:
		hi = lo + lo * 0.01
	# MA 포함 범위
	for v in _chart_ma_fast:
		if not is_nan(float(v)):
			lo = min(lo, float(v))
			hi = max(hi, float(v))
	for v in _chart_ma_slow:
		if not is_nan(float(v)):
			lo = min(lo, float(v))
			hi = max(hi, float(v))
	var margin: float = (hi - lo) * 0.08
	lo -= margin
	hi += margin

	var axis_font: Font = _font if _font else ThemeDB.fallback_font
	var axis_labels := PackedStringArray()
	for tick in range(5):
		var tick_label := _quote_price(lerpf(lo, hi, tick / 4.0))
		axis_labels.append(tick_label)
		pad_l = maxf(pad_l, ceilf(axis_font.get_string_size(tick_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) + 10.0)
	var chart_w: float = sz.x - pad_l - pad_r
	var chart_h: float = sz.y - pad_t - pad_b

	var n: int = _chart_candles.size()

	# 드로우 레이아웃 상태 저장 (헬퍼 메서드에서 참조)
	_dc_lo = lo; _dc_hi = hi
	_dc_pad_t = pad_t; _dc_chart_h = chart_h
	_dc_pad_l = pad_l; _dc_chart_w = chart_w
	_dc_n = n

	# ── 그리드 & Y축 ──
	for gi in range(5):
		var price_at: float = lo + (hi - lo) * float(gi) / 4.0
		var gy: float = _dc_px(price_at)
		_chart.draw_line(Vector2(pad_l, gy), Vector2(sz.x - pad_r, gy),
			Color(1, 1, 1, 0.04), 1.0)
		_chart.draw_string(axis_font, Vector2(2.0, gy + 4.0), axis_labels[gi],
			HORIZONTAL_ALIGNMENT_RIGHT, pad_l - 8.0, 12, Color("#98a8bc"))

	var candle_w: float = maxf(chart_w / float(n) * 0.7, 2.0)

	for i in range(n):
		var candle: Dictionary = _chart_candles[i]
		var o: float = float(candle["o"])
		var c: float = float(candle["c"])
		var body_col := Color("#94a0b4")
		if c > o:
			body_col = Color("#00c896")
		elif c < o:
			body_col = Color("#ff5252")
		var cx: float = _dc_cx(i)
		var oy: float = _dc_px(o)
		var cy: float = _dc_px(c)
		# 몸통
		var body_top: float = min(oy, cy)
		var body_bot: float = max(oy, cy)
		var body_height: float = max(body_bot - body_top, 1.5)
		_chart.draw_rect(
			Rect2(cx - candle_w * 0.5, body_top, candle_w, body_height),
			body_col
		)

	# ── MA 선 ──
	_draw_ma_line(_chart_ma_fast, Color("#f0c040", 0.85), 1.5)
	_draw_ma_line(_chart_ma_slow, Color("#4a90e8", 0.75), 1.5)

	# ── MA 범례 ──
	_chart.draw_string(_font if _font else ThemeDB.fallback_font,
		Vector2(pad_l + 4.0, pad_t + 14.0), "MA%d" % MA_FAST,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#f0c040", 0.85))
	_chart.draw_string(_font if _font else ThemeDB.fallback_font,
		Vector2(pad_l + 46.0, pad_t + 14.0), "MA%d" % MA_SLOW,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#4a90e8", 0.75))

	# ── 현재가 수평선 ──
	if n > 0:
		var last_c: float = float(_chart_candles[-1]["c"])
		var ly_line: float = _dc_px(last_c)
		_chart.draw_dashed_line(
			Vector2(pad_l, ly_line), Vector2(sz.x - pad_r, ly_line),
			Color("#00c896" if float(_chart_candles[-1]["c"]) >= float(_chart_candles[0]["c"]) else "#ff5252", 0.5),
			1.0, 4.0
		)

	# ── 내 평균단가 ──
	var owned: Dictionary = GameState.portfolio.get(_selected, {})
	var qty: float = float(owned.get("quantity", 0.0))
	var avg: float = float(owned.get("avg_price", 0.0))
	if qty > 0.0 and avg > 0.0 and avg >= lo and avg <= hi:
		var avg_y: float = _dc_px(avg)
		_chart.draw_dashed_line(Vector2(pad_l, avg_y), Vector2(sz.x - pad_r, avg_y),
			Color("#f0b429", 0.7), 1.0, 6.0)
		_chart.draw_string(_font if _font else ThemeDB.fallback_font,
			Vector2(pad_l + 4.0, avg_y - 4.0),
			_tr("평단 ", "Avg ") + _quote_price(avg),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f0b429"))

func _dc_px(v: float) -> float:
	return _dc_pad_t + _dc_chart_h * (1.0 - (v - _dc_lo) / max(_dc_hi - _dc_lo, 0.001))

func _dc_cx(i: int) -> float:
	return _dc_pad_l + _dc_chart_w * (float(i) + 0.5) / float(max(_dc_n, 1))

func _draw_ma_line(ma: Array, col: Color, width: float) -> void:
	if ma.is_empty():
		return
	var prev_valid: Vector2 = Vector2(-1.0, -1.0)
	for i in range(ma.size()):
		var v = ma[i]
		if v == null or is_nan(float(v)):
			prev_valid = Vector2(-1.0, -1.0)
			continue
		var cx: float = _dc_cx(i)
		var cy: float = _dc_px(float(v))
		if prev_valid.x >= 0.0:
			_chart.draw_line(prev_valid, Vector2(cx, cy), col, width)
		prev_valid = Vector2(cx, cy)

# ── 버튼 스타일 ───────────────────────────────────────────────
func _style_btn(b: Button, bg: String, border: String) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(bg)
	st.border_color = Color(border)
	st.set_border_width_all(1)
	st.set_corner_radius_all(5)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	var hov := st.duplicate()
	hov.bg_color = Color(bg).lightened(0.10)
	var dis := st.duplicate()
	dis.bg_color = Color("#14141c")
	dis.border_color = Color("#23232e")
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_color_override("font_color", Color("#dce4f0"))
	b.add_theme_color_override("font_disabled_color", Color("#4a4a58"))
	b.add_theme_font_size_override("font_size", 14)
	_font_for(b)
	b.focus_mode = Control.FOCUS_NONE

func _signed_money(amount: float) -> String:
	if amount > 0.0:
		return "+%s" % GameState.format_money(amount)
	return GameState.format_money(amount)

func _pulse_node(node: Node, scale_to: float = 1.08, duration: float = 0.28) -> void:
	if not is_instance_valid(node) or not (node is Control):
		return
	var ctrl := node as Control
	var base := ctrl.scale
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", base * scale_to, duration * 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", base, duration * 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
