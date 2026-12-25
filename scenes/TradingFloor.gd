extends Control
const Readout := preload("res://scenes/ui/StatusReadout.gd")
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
var _trade_rows: GridContainer
var _balance_rows: GridContainer
var _position: GridContainer
var _order_position: GridContainer
var _bank_grid: GridContainer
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

const DetailChart := preload("res://scenes/ui/MarketChart.gd")
var _detail: DetailChart
var _chart_button: Button
var _floor_page: Control
var _chart_return := ""
const MonthlyChart := preload("res://scenes/ui/MonthlyCloseChart.gd")
const APP_COPY := preload("res://locale/brokerage.json")

var _hud: GridContainer
var _wallet_note: Label
var _list_head: Label
var _chart: MonthlyChart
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
var _title_label: Label
var _week_label: Label
var _asset_title: Label
var _asset_scope: Label
var _order_title: Label
var _basis: Label
var _tabs: HBoxContainer
var _body: HBoxContainer
var _middle: VBoxContainer
var _quotes_panel: PanelContainer
var _chart_panel: PanelContainer
var _news_panel: PanelContainer
var _order_panel: PanelContainer
var _side_tabs: HBoxContainer
var _quote_grid: GridContainer
var _news_heading: Label
var _news_box: VBoxContainer
var _account_button: Button
var _account: ColorRect
var _account_title: Label
var _account_close: Button
var _macro: Label
var _review_order_button: Button
var _mortgage_button: Button
var _credit_button: Button
var _side := "buy"
var _tab := "quotes"
var _ratio_index := 0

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
		if visible: _layout())
	visible = false

func _word(key: String, values: Dictionary = {}) -> String:
	return str(APP_COPY.data[key][LocaleManager.language]).format(values)

func _button(caption: String, key: String, callback: Callable) -> Button:
	var b := Button.new()
	_style_btn(b, "#202629", "#41484a")
	b.text = caption
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 38
	_make_focusable(b, key)
	b.pressed.connect(callback)
	return b

func _label(text: String, points: int, bold: bool = false) -> Label:
	var label := UIStyle.make_label(text, points, UIStyle.C_TEXT_PRIMARY, bold)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = false
	return label

func _panel(parent: Container) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var style := UIStyle.beat_surface(Color("#1b2022"), Vector4(16, 14, 16, 14))
	style.border_color = Color("#394042")
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	return box

func _scroll(parent: Container) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	parent.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 5)
	scroll.add_child(box)
	return box

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UIStyle.Brand.INK
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_floor_page = margin
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	page.add_child(top)
	_title_label = _label("", 26, true)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(_title_label)
	_week_label = _label("", 16)
	_week_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_week_label)
	_account_button = _button("", "account", _open_account)
	_account_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(_account_button)
	_close_button = _button("", "close", _on_close)
	_close_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(_close_button)
	page.add_child(HSeparator.new())
	_tabs = HBoxContainer.new()
	page.add_child(_tabs)
	for id: String in ["quotes", "orders", "news"]:
		var button := _button("", "tab:" + id, _choose_tab.bind(id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs.add_child(button)
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	page.add_child(_body)
	var quotes := _panel(_body)
	_quotes_panel = quotes.get_parent()
	_quotes_panel.size_flags_stretch_ratio = 0.94
	_list_head = _label("", 20, true)
	quotes.add_child(_list_head)
	_list_box = _scroll(quotes)
	_middle = VBoxContainer.new()
	_middle.size_flags_stretch_ratio = 1.58
	_middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle.add_theme_constant_override("separation", 12)
	_body.add_child(_middle)
	var chart_box := _panel(_middle)
	_chart_panel = chart_box.get_parent()
	_chart_panel.size_flags_stretch_ratio = 1.5
	_asset_title = _label("", 22, true)
	chart_box.add_child(_asset_title)
	_asset_scope = _label("", 15)
	_asset_scope.modulate = Color("#b7bfbb")
	chart_box.add_child(_asset_scope)
	_chart_head = RichTextLabel.new()
	_chart_head.bbcode_enabled = true
	_chart_head.fit_content = true
	_chart_head.scroll_active = false
	_font_for(_chart_head)
	chart_box.add_child(_chart_head)
	_position = Readout.grid(chart_box, 2)
	_chart = MonthlyChart.new()
	_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_box.add_child(_chart)
	_chart_button = _button("", "chart", _open_chart)
	_chart_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	_chart._head.add_child(_chart_button)
	var news := _panel(_middle)
	_news_panel = news.get_parent()
	_news_heading = _label("", 19, true)
	news.add_child(_news_heading)
	_news_box = _scroll(news)
	var order_shell := _panel(_body)
	_order_panel = order_shell.get_parent()
	_order_panel.size_flags_stretch_ratio = 1.05
	var order := _scroll(order_shell)
	_order_title = _label("", 21, true)
	order.add_child(_order_title)
	_side_tabs = HBoxContainer.new()
	order.add_child(_side_tabs)
	for id: String in ["buy", "sell"]:
		var button := _button("", "side:" + id, _choose_side.bind(id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side_tabs.add_child(button)
	_basis = _label("", 16)
	order.add_child(_basis)
	_order_position = Readout.grid(order, 2)
	_buy_row = HBoxContainer.new()
	order.add_child(_buy_row)
	_sell_row = HBoxContainer.new()
	order.add_child(_sell_row)
	_trade_label = _label("", 16)
	order.add_child(_trade_label)
	order.add_child(HSeparator.new())
	_quote_grid = GridContainer.new()
	_quote_grid.columns = 2
	_quote_grid.add_theme_constant_override("h_separation", 8)
	_quote_grid.add_theme_constant_override("v_separation", 9)
	order.add_child(_quote_grid)
	for key: String in ["amount", "fee", "left", "rent", "after_rent"]:
		var label := _label("", 15)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_quote_grid.add_child(label)
		var value := _label("", 16, key == "left")
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_quote_grid.add_child(value)
	_review_order_button = _button("", "review_order", _review_current)
	order.add_child(_review_order_button)
	_mortgage_button = _button("", "buy:mortgage", _open_order.bind("mortgage", 0.5))
	order.add_child(_mortgage_button)
	_credit_button = _button("", "buy:credit", _review_credit)
	order.add_child(_credit_button)
	_previous_button = _button("", "last_decision", _read_price_review)
	order.add_child(_previous_button)
	_macro = _label("", 15)
	page.add_child(_macro)
	_build_account()
	_toast = _label("", 18, true)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_toast.offset_top = -62
	_toast.offset_bottom = -12
	_toast.z_index = 10
	_toast.add_theme_stylebox_override("normal", UIStyle.beat_surface(UIStyle.Brand.INK, Vector4(8, 6, 8, 6)))
	_toast.hide()
	_notice_timer = Timer.new()
	_notice_timer.one_shot = true
	_notice_timer.wait_time = 2.7
	_notice_timer.timeout.connect(_toast.hide)
	add_child(_notice_timer)
	_build_order_review()
	get_viewport().size_changed.connect(_layout)

func _build_account() -> void:
	_account = ColorRect.new()
	_account.color = Color(0.035, 0.04, 0.05, 0.94)
	add_child(_account)
	_account.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_account.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := _panel(center)
	box.custom_minimum_size.x = 550
	_account_title = _label("", 23, true)
	box.add_child(_account_title)
	_hud = Readout.grid(box)
	_wallet_note = _label("", 16)
	box.add_child(_wallet_note)
	box.add_child(HSeparator.new())
	_bank_grid = Readout.grid(box)
	_bank_row = HBoxContainer.new()
	box.add_child(_bank_row)
	_bank_borrow = _bank_step_button(true)
	_bank_repay = _bank_step_button(false)
	_account_close = _button("", "account_close", _close_account)
	box.add_child(_account_close)
	_account.hide()

func _open_account() -> void:
	_account.show()
	_account_close.grab_focus()
	_sync_account_focus()


func _sync_account_focus() -> void:
	var available: Array[Control] = []
	for b in [_bank_borrow, _bank_repay, _account_close]:
		if b.is_visible_in_tree() and not b.disabled:
			available.append(b)
	for i in available.size():
		var control := available[i]
		var next := control.get_path_to(available[(i + 1) % available.size()])
		var prev := control.get_path_to(available[posmod(i - 1, available.size())])
		control.focus_next = next
		control.focus_previous = prev
		control.focus_neighbor_bottom = next
		control.focus_neighbor_right = next
		control.focus_neighbor_top = prev
		control.focus_neighbor_left = prev
	if not available.has(get_viewport().gui_get_focus_owner()):
		_account_close.grab_focus()

func _close_account() -> void:
	_account.hide()
	_account_button.grab_focus()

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
	_trade_rows = Readout.grid(column)
	_trade_rows.hide()
	column.add_child(_review_amounts)
	_balance_rows = Readout.grid(column)
	_balance_rows.hide()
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


func _has_credit() -> bool:
	return float(GameState.portfolio.get(_selected, {}).get("leveraged_amount", 0)) > 0


func _credit_open() -> bool:
	if not FULL_STORY_FLOW.is_full_run() or GameState.investment_skill < 30 \
			or _selected not in MARKET.ISSUERS or GameState.portfolio.has(_selected):
		return false
	var listed := _asset_ids()
	return _selected in listed and "kospi_3x" in listed


func _review_credit() -> void:
	if _side == "buy" and _credit_open():
		_open_order("credit", BUY_RATIOS[_ratio_index])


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
		fee = roundi(gross) - roundi(inv.sale_proceeds(gross))
		var mortgage := int(sale.get("mortgage_repaid", 0))
		repaid = mortgage + mini(int(sale.get("principal", 0)), roundi(inv.sale_proceeds(gross)))
		cash_change -= mortgage
	else:
		if side == "credit":
			loan = spend
			gross += loan
			fee = spend * MARKET.TRADING_SESSION.CREDIT_FEE
		else:
			if side == "mortgage":
				loan = mortgage_loan_for(spend)
				gross += loan
			fee = inv.buy_fee(gross)
	return {"asset": _selected, "side": side, "ratio": ratio, "gross": gross,
		"fee": fee, "cash_change": cash_change, "loan": loan, "repaid": repaid, "balance": GameState.money, "sale": sale}


func _open_order(side: String, ratio: float) -> void:
	if _review.visible or _account.visible:
		return
	if side == "credit" and (not _credit_open() or _credit_button.disabled or not _credit_button.is_visible_in_tree()):
		return
	_pending_order = _order_quote(side, ratio)
	var order := _pending_order
	var selling := side == "sell"
	var values := {"asset": _name_of(_selected), "amount": _quote_price(order.gross),
		"fee": _quote_price(order.fee), "cash": LocaleManager.format_whole_won(order.cash_change, true),
		"next": _quote_price(GameState.money + order.cash_change)}
	_review_amounts.clip_text = false
	_review_amounts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_review_amounts.custom_minimum_size.x = minf(470.0, size.x - 96.0)
	_review_title.text = _bank_copy("trading.order.sell" if selling else "trading.order.buy", "", values)
	for sheet in [_trade_rows, _balance_rows]:
		Readout.clear(sheet)
		sheet.show()
	Readout.entry(_trade_rows, Readout.word("gross" if selling else "amount"), values.amount, Readout.Brand.PAPER)
	Readout.entry(_trade_rows, Readout.word("deducted" if selling else "included"), values.fee, Readout.LOSS)
	Readout.entry(_balance_rows, Readout.word("movement"), values.cash, Readout.sign_color(order.cash_change))
	Readout.entry(_balance_rows, Readout.word("after"), values.next, Readout.cash_color(GameState.money + order.cash_change), 22)
	_review_amounts.text = ""
	_review_amounts.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_review_amounts.add_theme_color_override("font_color", UIStyle.C_TEXT_PRIMARY)
	if selling and order.sale.get("success", false):
		var cost_key := "trading.order.estimated_cost" if order.sale.cost_estimated else "trading.order.cost"
		Readout.entry(_trade_rows, _bank_copy(cost_key, "", {"amount": ""}).strip_edges(), _quote_price(order.sale.cost_won), Readout.Brand.PAPER)
		_review_amounts.text = FULL_STORY_FLOW.TRADING_SESSION.sale_line(order.sale)
		_review_amounts.add_theme_color_override("font_color", Readout.sign_color(order.sale.profit))
		_review_amounts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if side == "credit":
		var limit := ceili(order.gross * MARKET.TRADING_SESSION.LIQUIDATION_FRACTION)
		var basis := _word("credit_fee", {"rate":"%.1f%%" % (MARKET.TRADING_SESSION.CREDIT_FEE * 100)})
		_review_amounts.text = _word("credit_loan", {"amount":_quote_price(order.loan)}) + "\n" \
			+ _word("fee") + "  " + basis + "\n" \
			+ _word("credit_warning", {"amount":_quote_price(limit)})
		_review_amounts.add_theme_color_override("font_color", Readout.LOSS)
	elif selling and order.sale.get("principal",0) > 0:
		_review_amounts.text += "\n" + _word("credit_repay", {"amount":_quote_price(order.repaid)})
	elif order.loan > 0 or order.repaid > 0:
		_review_amounts.text += "\n" + _bank_copy("trading.order.loan" if order.loan > 0 else "trading.order.repay", "",
			{"amount": _quote_price(maxi(order.loan, order.repaid))})
	if side == "mortgage":
		_review_amounts.text += "\n" + _word("monthly_interest") + " %.2f%% · " % (100 * GameState.get_loan_rate("mortgage")) + _word("repayment")
	_review_amounts.text = _review_amounts.text.strip_edges()
	_review_amounts.visible = not _review_amounts.text.is_empty()
	_confirm.text = _bank_copy("trading.order.confirm_sell" if selling else "trading.order.confirm_buy", "", {})
	_cancel.text = _tr("취소", "Cancel")
	_review.show()
	if side == "credit":
		_confirm.text = _word("credit_confirm")
		_cancel.grab_focus()
	else:
		_confirm.grab_focus()


func _dismiss_order() -> void:
	_reading_previous = false
	_trade_rows.hide()
	_balance_rows.hide()
	_review_amounts.show()
	_review_amounts.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_review_amounts.add_theme_color_override("font_color", UIStyle.C_TEXT_PRIMARY)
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
	if order.asset != _selected:
		return
	if _order_quote(order.side, order.ratio) != order:
		_open_order(order.side, order.ratio)
		return
	match order.side:
		"buy": _do_buy(roundi(order.gross))
		"credit":
			if _credit_open() and _side == "buy" and order.ratio == BUY_RATIOS[_ratio_index]:
				_do_buy(order.loan, 0, true)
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
	_tab = "quotes"
	if FULL_STORY_FLOW.is_full_run():
		# Read by BranchHabit: the board stays reachable while all in cash.
		GameState.flags["trading_board_opened"] = true
	BGMPlayer.enter_activity_ambience("office", "trading")
	visible = true
	for child in get_children():
		if child is Control and bool((child as Control).get_meta("full_story_hidden", false)):
			(child as Control).visible = not FULL_STORY_FLOW.is_full_run()
	var product := FULL_STORY_FLOW.is_full_run()
	for control in [_side_tabs, _basis, _quote_grid, _review_order_button]:
		control.visible = product
	_mortgage_button.hide()
	_credit_button.hide()
	if not product:
		TutorialOverlay.maybe_show("trading", self)
	_refresh()

func _pick_default() -> String:
	var ids := _asset_ids()
	for aid in GameState.portfolio:
		if ids.has(str(aid)):
			return str(aid)
	return str(ids[0]) if not ids.is_empty() else FEATURED[0]

func _on_close() -> void:
	if _detail != null:
		_close_chart()
		return
	if not visible:
		return
	if _review.visible:
		_dismiss_order()
		return
	if _account.visible:
		_close_account()
		return
	if FULL_STORY_FLOW.is_full_run():
		var watched_asset: String = _selected if _session_orders.is_empty() else str(_session_orders.back().asset_id)
		FULL_STORY_FLOW.TRADING_SESSION.remember_decision(watched_asset, _session_orders, {})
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

func _can_chart() -> bool:
	return visible and _chart_panel.is_visible_in_tree() and _chart_button.visible and not _review.visible and not _account.visible


func _open_chart() -> void:
	if not _can_chart() or _detail != null:
		return
	_chart_return = _focus_key
	ControllerHints.suspend_table_stick(self)
	_floor_page.hide()
	_detail = DetailChart.new()
	add_child(_detail)
	_detail.dismissed.connect(_close_chart)
	_detail.open(_selected, _name_of(_selected), _chart.last_month(), _chart._avg_price)


func _close_chart() -> void:
	ControllerHints.suspend_table_stick(_detail)
	_detail.hide()
	_detail.queue_free()
	_detail = null
	_floor_page.show()
	_focus_key = _chart_return
	_layout()
	_restore_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _detail != null:
		_detail.route(event)
		return
	if _can_chart() and ControllerHints.details_pressed(event):
		get_viewport().set_input_as_handled()
		ControllerHints.track_input_source(event)
		_open_chart()
		return
	ControllerHints.route_table_stick(event, self)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _detail != null:
		return
	if not _review.visible and not _account.visible and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		if not _tabs.visible:
			# On the wide layout the panels coexist. Jump to an actual control
			# without buying, changing the symbol or opening a second focus.
			if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
				var owner := get_viewport().gui_get_focus_owner()
				if is_instance_valid(owner) and _news_box.is_ancestor_of(owner):
					_focus_key = "asset:" + _selected
					_restore_focus()
				else:
					for child in _news_box.get_children():
						if child is Button and not child.disabled:
							child.grab_focus()
							break
			else:
				_focus_key = "asset:" + _selected if _focus_key.begins_with("side:") else "side:" + _side
				_restore_focus()
			get_viewport().set_input_as_handled()
			return
		var pages := ["quotes", "orders", "news"]
		var offset := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
		_choose_tab(pages[posmod(pages.find(_tab) + offset, pages.size())])
		_focus_key = "tab:" + _tab
		_restore_focus()
		get_viewport().set_input_as_handled()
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
	if control is Button:
		control.add_theme_stylebox_override("focus", UIStyle.btn_focus_style())
	# Hover and pad focus point at the same control.
	control.mouse_entered.connect(func():
		if is_instance_valid(control) and control.is_visible_in_tree() and not _review.visible \
				and (not _account.visible or _account.is_ancestor_of(control)) \
				and control.focus_mode != Control.FOCUS_NONE:
			control.grab_focus())
	control.focus_entered.connect(func(): _focus_key = key)

func _bank_step_button(borrowing: bool) -> Button:
	var button := Button.new()
	_style_btn(button, "#202629", "#41484a")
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
	Readout.clear(_bank_grid)
	Readout.entry(_bank_grid, product_name, "%s %.1f%%" % [Readout.word("annual"), rate * 1200.0], Readout.Brand.PAPER)
	Readout.entry(_bank_grid, Readout.word("principal"), owed, Readout.Brand.PAPER)
	Readout.entry(_bank_grid, Readout.word("limit"), limit, Readout.Brand.PAPER)
	_bank_terms = Readout.entry(_bank_grid, Readout.word("interest"), interest, Readout.sign_color(-principal * rate))
	_bank_borrow.text = _bank_copy("trading.bank.borrow", "+" + amount, {"amount": amount})
	_bank_repay.text = _bank_copy("trading.bank.repay", "−" + amount, {"amount": amount})
	_bank_borrow.disabled = not _can_transact_bank_step(true)
	_bank_repay.disabled = not _can_transact_bank_step(false)
	for button in [_bank_borrow, _bank_repay]:
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	if _account.visible:
		_sync_account_focus()


func _restore_focus() -> void:
	if _detail != null or not visible or _review.visible or _account.visible:
		return
	# A full sale or a purchase below the next minimum disables Review.
	# The quotes list can be hidden on Deck, so stay on the ticket side.
	var preferred := _focus_key
	if preferred == "buy:credit" and (not _credit_button.visible or _credit_button.disabled):
		preferred = "side:sell" if _has_credit() else "side:buy"
	if preferred in ["review_order", "buy:mortgage"] and _review_order_button.disabled:
		preferred = "side:" + _side
	var fallback: Control = null
	for node in find_children("*", "Control", true, false):
		var control := node as Control
		if not control.has_meta("trading_focus_key") or not control.is_visible_in_tree() \
				or control.is_queued_for_deletion():
			continue
		if control is Button and (control as Button).disabled:
			continue
		if str(control.get_meta("trading_focus_key")) == preferred:
			control.grab_focus()
			call_deferred("_reveal_focused_asset")
			return
		var id := str(control.get_meta("trading_focus_key"))
		if (fallback == null and id.begins_with("asset:")) or id == "tab:" + _tab:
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

func _layout() -> void:
	if not visible or _tabs == null:
		return
	var compact := minf(size.x, get_window().size.x) < 1100 or OS.get_environment("SteamDeck") == "1"
	_chart_button.text = ControllerHints.legend("%s  [%s]" % [DetailChart.word("open"), ControllerHints.north()])
	_tabs.visible = compact
	_order_position.visible = compact and _basis.visible and _position.visible
	_quotes_panel.visible = not compact or _tab == "quotes"
	_order_panel.visible = not compact or _tab == "orders"
	_middle.visible = not compact or _tab != "orders"
	_chart_panel.visible = not compact or _tab == "quotes"
	_news_panel.visible = not compact or _tab == "news"
	_news_heading.text = _word("news") + ("   ·   " + _name_of(_selected) if compact else "")
	if not compact and ControllerHints.is_pad_active():
		_news_heading.text += ControllerHints.legend("   [" + ControllerHints.shoulder_l() + "]")
	for button: Button in _tabs.get_children():
		var key := str(button.get_meta("trading_focus_key")).trim_prefix("tab:")
		button.text = _word(key)
		_mark(button, key == _tab)

func _choose_tab(id: String) -> void:
	_tab = id
	_layout()

func _mark(button: Button, selected: bool) -> void:
	var normal: StyleBoxFlat = button.get_theme_stylebox("normal").duplicate()
	normal.bg_color = Color("#303e3a") if selected else Color("#202629")
	button.add_theme_stylebox_override("normal", normal)

func _choose_side(id: String) -> void:
	_side = id
	_ratio_index = 0
	_refresh_ticket()

func _review_current() -> void:
	var ratios := BUY_RATIOS if _side == "buy" else SELL_RATIOS
	_open_order(_side, ratios[_ratio_index])

func _refresh() -> void:
	if not visible:
		return
	var cash: float = GameState.money
	var price := float(GameState.market_prices.get(_selected, 0))
	var owned: Dictionary = GameState.portfolio.get(_selected, {})
	var qty := float(owned.get("quantity", 0))
	_title_label.text = LocaleManager.saved_story_line(_word("title"))
	_week_label.text = _word("week", {"n": GameState.turn})
	_account_button.text = _word("account")
	_account_title.text = _word("account")
	_close_button.text = _tr("닫기", "Close")
	_account_close.text = _close_button.text
	Readout.clear(_hud)
	Readout.entry(_hud, _word("net"), _quote_price(GameState.get_total_asset_value()), Readout.Brand.PAPER, 22)
	Readout.entry(_hud, _word("cash"), _quote_price(cash), Readout.cash_color(cash), 22)
	Readout.entry(_hud, _word("debt"), _quote_price(GameState.get_loan_total()), Readout.sign_color(-GameState.get_loan_total()), 22)
	# Share credit is netted against that position and is not a bank loan.
	var broker_debt := 0
	for holding in GameState.portfolio.values():
		broker_debt += roundi(holding.get("leveraged_amount", 0))
	if broker_debt > 0:
		Readout.entry(_hud, _word("credit_balance"), _quote_price(broker_debt), Readout.LOSS, 22)
	_list_head.text = "%s    %d" % [_word("watch"), _asset_ids().size()]
	_asset_title.text = _name_of(_selected)
	var asset_tags: Array = DataRegistry.get_asset(_selected).get("tags", [])
	_asset_scope.text = str(asset_tags.back()) if not asset_tags.is_empty() else ""
	if _has_credit():
		_asset_scope.text = _word("credit_tag")
	_asset_scope.visible = not _asset_scope.text.is_empty()
	var hist: Array = GameState.price_history.get(_selected, [])
	var change := _quote_change(_selected) + "  " + _word("month_change") if hist.size() >= 2 else _word("no_history")
	_chart_head.text = "[font_size=29][b]%s[/b][/font_size]   %s" % [_quote_price(price), change]
	_position.visible = qty > 0
	if _position.visible:
		Readout.position_rows(_position, MARKET.position_values(MARKET.position_summary(owned, price)))
	_chart.refresh(_selected)
	_chart_button.visible = FULL_STORY_FLOW.is_full_run() and MARKET.TAPE.available(_selected)
	if FULL_STORY_FLOW.is_full_run() and not _chart_button.visible and MARKET.TAPE.STYLES.has(_selected):
		_chart._title.text += "   ·   " + DetailChart.word("empty")
		_chart._title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_trade_controls(cash, qty, price, GameState.action_points)
	_refresh_bank_row()
	_bank_grid.visible = _bank_row.visible
	_wallet_note.visible = GameState.turn >= 37 and GameState.turn <= 40
	if _wallet_note.visible:
		_wallet_note.text = october_wallet()
	_refresh_headlines()
	var scroll := _list_box.get_parent() as ScrollContainer
	var scroll_position := scroll.scroll_vertical
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	for aid in _asset_ids():
		_list_box.add_child(_make_asset_row(str(aid)))
	scroll.set_deferred("scroll_vertical", scroll_position)
	_layout()
	if not _account.visible:
		call_deferred("_restore_focus")

func _refresh_ticket() -> void:
	var buying := _side == "buy"
	var ratios := BUY_RATIOS if buying else SELL_RATIOS
	var ratio := float(ratios[_ratio_index])
	var order := _order_quote(_side, ratio)
	var cash := float(GameState.money)
	var price := float(GameState.market_prices.get(_selected, 0))
	var qty := float(GameState.portfolio.get(_selected, {}).get("quantity", 0))
	var minimum := _min_invest(_selected, price)
	var reason := ""
	if price <= 0:
		reason = _word("noquote")
	elif buying and _has_credit():
		reason = _word("credit_exit")
	elif buying and floori(cash * ratio) < minimum:
		reason = _word("minimum", {"amount": _quote_price(minimum)})
	elif not buying and qty <= 0:
		reason = _word("empty")
	_order_title.text = _word("orders") + "   ·   " + _name_of(_selected)
	for button: Button in _side_tabs.get_children():
		var side := str(button.get_meta("trading_focus_key")).trim_prefix("side:")
		button.text = _word(side)
		_mark(button, side == _side)
	_buy_row.visible = buying
	_sell_row.visible = not buying
	var ratio_row := _buy_row if buying else _sell_row
	for i in ratio_row.get_child_count():
		_mark(ratio_row.get_child(i), i == _ratio_index)
	_basis.text = "%s   %s" % [_word("cash_share") if buying else _word("holding_share"), _quote_price(cash) if buying else String.num(qty, 6)]
	_basis.add_theme_color_override("font_color", Readout.cash_color(cash) if buying else Readout.Brand.PAPER)
	_order_position.visible = qty > 0.0 and _tabs.visible
	if qty > 0.0:
		Readout.position_rows(_order_position, MARKET.position_values(MARKET.position_summary(GameState.portfolio[_selected], price)))
	var after := cash + float(order.cash_change)
	var rent := float(GameState.get_housing_expense())
	var amounts := [order.gross, order.fee, after, rent, after - rent]
	var keys := ["amount", "fee", "left", "rent", "after_rent"]
	for i in keys.size():
		var caption: Label = _quote_grid.get_child(i * 2)
		var value: Label = _quote_grid.get_child(i * 2 + 1)
		caption.text = _word(keys[i])
		value.text = _quote_price(float(amounts[i])) if reason.is_empty() or i == 3 else "—"
		value.modulate = Color("#f3a69d") if reason.is_empty() and float(amounts[i]) < 0 else Color.WHITE
	var rates := _bank_copy("trading.review.rates", "", {"buy": "%.1f%%" % inv.buy_fee(100)})
	_trade_label.text = rates if reason.is_empty() else reason + "\n" + rates
	_review_order_button.text = _word("review_buy" if buying else "review_sell")
	_review_order_button.disabled = not reason.is_empty()
	_review_order_button.focus_mode = Control.FOCUS_NONE if _review_order_button.disabled else Control.FOCUS_ALL
	if _has_credit():
		_trade_label.text = _word("credit_due", {"amount":_quote_price(GameState.portfolio[_selected].leveraged_amount)})
		if buying:
			_trade_label.text += "\n" + reason
	_credit_button.visible = buying and _credit_open()
	if _credit_button.visible:
		_credit_button.text = _word("credit_review")
		_credit_button.disabled = not reason.is_empty()
		_credit_button.focus_mode = Control.FOCUS_NONE if _credit_button.disabled else Control.FOCUS_ALL
	_mortgage_button.visible = buying and _selected == "gangnam_share"
	if _mortgage_button.visible:
		var own := floori(cash * 0.5)
		var loan := mortgage_loan_for(own)
		_mortgage_button.text = _word("mortgage") + "\n" + _word("leverage") + " " + _quote_price(loan)
		_mortgage_button.disabled = not can_fund_mortgage(own, loan)
		_mortgage_button.focus_mode = Control.FOCUS_NONE if _mortgage_button.disabled else Control.FOCUS_ALL
	var review: Dictionary = GameState.market_context.get("desk_review", {})
	_previous_button.visible = not review.is_empty()
	if _previous_button.visible:
		_previous_button.text = _bank_copy("trading.review.button", "", {"week": int(review.updated)})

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
	_trade_label.text = (_tr("매수/매도 시 시간(⚡) 1 소비", "Buy/Sell consumes 1 time (⚡)") if can_trade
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
	if _list_head == null or not visible:
		return
	for child in _news_box.get_children():
		_news_box.remove_child(child)
		child.queue_free()
	var articles: Array = NewsManager.current_articles(_selected)
	var macro: String = MARKET.gangnam_bulletin(GameState.market_context.get("gangnam_boom", {}))
	if macro.is_empty():
		macro = MARKET.crypto_bulletin(GameState.market_context.get("crypto_bubble", {}))
	if macro.is_empty():
		for row in NewsManager.current_articles():
			if row.get("source_id") == "policy" or row.get("impact_note") in ["mortgage", "rent", "indices", "housing"]:
				macro = NewsManager.headline(row)
				break
	if macro.is_empty():
		var broad: Array = GameState.price_history.get("kospi_etf", [])
		if broad.size() >= 2 and float(broad[-2]) > 0:
			macro = "%s   %s %+.1f%%" % [_name_of("kospi_etf"), _word("month_change"), 100.0 * (float(broad[-1]) / float(broad[-2]) - 1)]
	_macro.text = _word("market") + "   " + macro if not macro.is_empty() else ""
	_macro.visible = not macro.is_empty()
	var next_week: int = GameState.turn + 5 - GameState.week_of_month
	_week_label.text = _word("week", {"n": GameState.turn}) + "    ·    " + (_word("week_next", {"n": next_week}) if next_week <= GameState.RUN_TURN_LIMIT else _word("closed"))
	var brief := MARKET.public_note(_selected, GameState.market_context)
	if not brief.is_empty() and FULL_STORY_FLOW.is_full_run():
		var note := _button(_desk_summary(brief), "desk_note", _open_issue.bind(brief))
		note.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UIStyle.override_color(note, "font_color", Readout.Brand.GOLD)
		_news_box.add_child(note)
	for row: Dictionary in articles:
		var related := NewsManager.is_related(row, _selected)
		var context := _word("related" if related else "general")
		var caption := "%s   ·   %s\n%s" % [context, NewsManager.source_label(row), NewsManager.headline(row)]
		var button := _button(caption, "article:" + str(row.id), _open_article.bind(row))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_news_box.add_child(button)
	var talk := overheard_line()
	if not talk.is_empty():
		_news_box.add_child(_label(_word("talk") + "   ·   " + talk, 15))
	if articles.is_empty() and talk.is_empty() and brief.is_empty():
		_news_box.add_child(_label(_word("no_news"), 15))

static func _desk_word(key: String) -> String:
	return BANK_COPY.data["desk." + key][LocaleManager.language]


static func _trend(direction: int) -> String:
	return ["↓", "→", "↑"][1 + signi(direction)]


static func _growth(value: int) -> String:
	return "0%" if value == 0 else "%+d%%" % value


static func _desk_summary(row: Dictionary) -> String:
	if row.has("pulse"):
		return _desk_word(row.asset) % _trend(row.pulse) + "    ·    " + _desk_word("estimate") % [row.until, _growth(row.estimate)]
	return _desk_word("indicators") % [_trend(row.rates), _trend(row.fx), _trend(row.spending)]


func _open_issue(row: Dictionary) -> void:
	if _review.visible or row.asset != _selected:
		return
	var lines := [_desk_word("indicators") % [_trend(row.rates), _trend(row.fx), _trend(row.spending)]]
	var job := str(GameState.current_job.get("id", ""))
	var field := ""
	var sector := "us"
	if _selected in ["gangnam_share", "officetel", "reits"]:
		sector = "homes"
		if job == "job_10":
			field = "agent"
		elif GameState.flags.get("entered_network", false):
			field = "network"
	elif _selected in ["kospi_etf","kospi_3x","samsung","kakao","hyundai"]:
		sector = "korea"
	if row.has("pulse"):
		if row.has("actual"):
			lines.append(_desk_word("actual") % [_growth(row.consensus), _growth(row.actual)])
		lines.append(_desk_summary(row))
		lines.append(_desk_word("caution"))
		if job == "job_07":
			field = "finance"
		elif job in ["job_06","job_12"] and _selected in ["nvidia","samsung"]:
			field = "tech"
	lines.append(_desk_word(sector))
	if not field.is_empty():
		lines.append(_desk_word(field))
	FULL_STORY_FLOW.TRADING_SESSION.note_article_read(_selected, row)
	_show_reading(_name_of(_selected) + "    /    " + _desk_word("title"), "\n\n".join(lines))


func _open_article(row: Dictionary) -> void:
	if _review.visible:
		return
	FULL_STORY_FLOW.TRADING_SESSION.note_article_read(_selected, row)
	_show_reading(NewsManager.source_label(row), NewsManager.headline(row) + "\n\n" + NewsManager.details(row))


func _show_reading(title: String, copy: String) -> void:
	_review_title.text = title
	_review_amounts.clip_text = false
	_review_amounts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_review_amounts.custom_minimum_size.x = minf(520, size.x - 110)
	_review_amounts.text = copy
	_reading_previous = true
	_cancel.hide()
	_confirm.text = _tr("닫기", "Close")
	_review.show()
	_confirm.grab_focus()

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


## Old printed desk receipts contain only an id and calendar month. Fresh editions
## carry the persisted topic and source which the price engine actually consumed.
static func latest_headlines(limit: int) -> Array:
	var result := []
	if limit <= 0:
		return result
	for bulletin in [MARKET.gangnam_bulletin(GameState.market_context.get("gangnam_boom")), MARKET.crypto_bulletin(GameState.market_context.get("crypto_bubble"))]:
		if not bulletin.is_empty():
			result.append(bulletin)
			if result.size() == limit:
				return result
	for article in NewsManager.current_articles():
		result.append(NewsManager.headline(article))
		if result.size() == limit:
			break
	return result


static func _headline_text(row: Dictionary, month_key: String) -> String:
	var current: Dictionary = _current_template(str(row.get("id", "")))
	if not current.is_empty():
		row = current
	var topics: Array = row.get("topics", [])
	var topic := ""
	if not topics.is_empty():
		topic = str(topics[absi(hash(str(row.get("id", "")) + month_key)) % topics.size()])
	return str(row.get("headline", "")).format({"topic": topic})


static func _review_evidence(fact: Dictionary) -> String:
	if fact.has("source_id") or fact.has("topic_index"):
		return NewsManager.source_label(fact) + " · " + NewsManager.headline(fact)
	match fact.get("kind", ""):
		"issue": return _desk_summary(fact)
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
		var evidence_key: String = "trading.review.read" if row.get("article_opened", false) else "trading.review.evidence"
		if row.get("article_opened", false) and row.evidence.has("asset_effects") and not row.evidence.asset_effects.has(row.asset):
			evidence_key = "trading.review.read_market"
		lines.append(_bank_copy(evidence_key, "", {"text": evidence}))
	if row.has("results"):
		lines.append(_desk_word("actual") % [_growth(row.results.consensus), _growth(row.results.actual)])
	lines.append(_bank_copy("trading.review.quote", "", values))
	if row.holding:
		lines.append(_bank_copy("trading.review.position", "", values))
	else:
		lines.append(_bank_copy("trading.review.no_position", "", {}))
	lines.append(_bank_copy("trading.review.costs", "", values))
	if row.has("cash_at_decision") and row.has("housing_at_decision"):
		lines.append(_bank_copy("trading.review.bills", "", {
			"cash": _quote_price(row.cash_at_decision), "housing": _quote_price(row.housing_at_decision),
			"now": _quote_price(row.cash_at_update)}))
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
func _build_full_story_trade_controls(_cash: float, _qty: float, _price: float) -> void:
	for side: String in ["buy", "sell"]:
		var ratios := BUY_RATIOS if side == "buy" else SELL_RATIOS
		var row := _buy_row if side == "buy" else _sell_row
		for i in ratios.size():
			var button := _button("%d%%" % roundi(100 * float(ratios[i])), "%s:%d" % [side, i], _choose_ratio.bind(i))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(button)
	_refresh_ticket()

func _choose_ratio(index: int) -> void:
	_ratio_index = index
	_refresh_ticket()

func _min_invest(aid: String, price: float) -> float:
	for a in DataRegistry.assets:
		if str(a.get("id", "")) == aid:
			return float(a.get("min_invest", price))
	return price

func _make_asset_row(aid: String) -> Button:
	var price := float(GameState.market_prices.get(aid, 0))
	var button := _button("", "asset:" + aid, _select.bind(aid, true))
	button.custom_minimum_size.y = 64
	_mark(button, aid == _selected)
	var row := HBoxContainer.new()
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 9
	row.offset_right = -9
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := _label(_name_of(aid), 16, true)
	if float(GameState.portfolio.get(aid, {}).get("leveraged_amount", 0)) > 0:
		name_label.text += "\n" + _word("credit_tag")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var numbers := VBoxContainer.new()
	numbers.add_theme_constant_override("separation", 0)
	numbers.alignment = BoxContainer.ALIGNMENT_CENTER
	numbers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(numbers)
	var price_label := _label(_quote_price(price), 15, true)
	price_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	numbers.add_child(price_label)
	var hist: Array = GameState.price_history.get(aid, [])
	var pct := 0.0
	var delta := "—"
	if hist.size() >= 2 and float(hist[-2]) > 0:
		pct = (float(hist[-1]) / float(hist[-2]) - 1.0) * 100
		delta = "%+.1f%%" % pct if roundi(pct * 10) != 0 else "0.0%"
	var change := _label(delta, 14)
	change.autowrap_mode = TextServer.AUTOWRAP_OFF
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	change.modulate = Color("#86d8ba") if pct > 0 else Color("#eea696") if pct < 0 else Color.WHITE
	numbers.add_child(change)
	return button

func _select(aid: String, enter_orders: bool = false) -> void:
	_selected = aid
	_ratio_index = 0
	_focus_key = "asset:" + aid
	AudioManager.play("click", -6.0)
	_refresh()
	if enter_orders and FULL_STORY_FLOW.is_full_run() and not _tabs.visible:
		_focus_key = _side + ":0"
		_restore_focus()

## The mortgage that buying with `own` cash may carry: twice `own` at most,
## within the loan-to-value limit after the purchase.
static func mortgage_loan_for(own: int) -> int:
	if own <= 0:
		return 0
	var owed := float(GameState.loans.get("mortgage", 0.0))
	var ltv := float(GameState.MORTGAGE_LTV)
	var joint := float(GameState.joint_mortgage_allowance())
	var after_fee := 1.0 - MARKET.purchase_rate()
	var room := (ltv * (GameState.get_home_value() + float(own) * after_fee) - owed) / maxf(0.01, 1.0 - ltv * after_fee)
	return maxi(0, int(floor(minf(float(own) * 2.0, room) + joint)))


func can_fund_mortgage(own: int, loan: int) -> bool:
	var price := float(GameState.market_prices.get("gangnam_share", 0.0))
	return price > 0.0 and own >= _min_invest("gangnam_share", price) and loan >= 1_000_000


func _do_mortgage_buy(own: int, loan: int) -> void:
	if not FULL_STORY_FLOW.is_full_run() or _selected != "gangnam_share":
		return
	if not can_fund_mortgage(own, loan) or own != floori(GameState.money * 0.5) \
			or loan != mortgage_loan_for(own) or _selected not in _asset_ids():
		return
	if not GameState.borrow_mortgage(float(loan), float(own + loan) - inv.buy_fee(own + loan)):
		_flash(_tr("대출이 나오지 않았다", "The loan was refused"), "#ff5252"); return
	_do_buy(own + loan, loan)


func _do_buy(krw: int, mortgage: int = 0, credit := false) -> void:
	if credit and (not _credit_open() or mortgage != 0
			or krw < _min_invest(_selected, GameState.market_prices.get(_selected, 0.0))):
		return
	if _has_credit() and FULL_STORY_FLOW.is_full_run():
		return
	var full_run := FULL_STORY_FLOW.is_full_run()
	if not full_run and GameState.action_points <= 0:
		_flash(_tr("⚡ 시간이 없다", "⚡ No time left"), "#ff5252"); return
	if GameState.money < float(krw) or krw <= 0:
		_flash(_tr("현금이 부족하다", "Not enough cash"), "#ff5252"); return
	var price: float = float(GameState.market_prices.get(_selected, 0.0))
	if price <= 0:
		_flash(_tr("가격 데이터 없음", "No price data"), "#ff5252"); return
	if full_run:
		var bought: Dictionary = inv.buy_asset_leveraged(_selected, krw) if credit else inv.buy_asset(_selected, float(krw))
		if not bool(bought.get("success", false)):
			_flash(str(bought.get("message", "")), "#ff5252"); return
		if mortgage > 0:
			bought["mortgage_borrowed"] = mortgage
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
	var sold: Dictionary = inv.sell_asset(_selected, ratio)
	if not bool(sold.get("success", false)):
		_flash(str(sold.get("message", "")), "#ff5252")
		return
	if full_run:
		_session_orders.append(FULL_STORY_FLOW.TRADING_SESSION.fill(_selected, "sell", sold))
	var filled := FULL_STORY_FLOW.TRADING_SESSION.sale_heading(_name_of(_selected), sold.proceeds - sold.mortgage_repaid)
	AudioManager.play("sell")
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
	b.add_theme_color_override("font_color", UIStyle.Brand.PAPER)
	b.add_theme_color_override("font_disabled_color", Color("#4a4a58"))
	b.add_theme_font_size_override("font_size", 16)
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
