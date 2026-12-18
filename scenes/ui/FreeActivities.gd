extends CanvasLayer
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## A visit borrows the live run's wallet. The game at the table settles each
## transaction; the menu only records its cash movement for the monthly bill.
signal returned
signal visit_finished

const SETTLEMENT := preload("res://systems/GambleSettlement.gd")
const MARKET := preload("res://systems/InvestmentSystem.gd")
const GAMES := {
	"trading": preload("res://scenes/TradingFloor.gd"),
	"race": preload("res://scenes/RaceTrack.gd"),
	"holdem": preload("res://scenes/HoldemClub.gd"),
	"casino": preload("res://scenes/JeongseonCasino.gd"),
}
const TABLES := {
	"baccarat_table": preload("res://scenes/BaccaratTable.gd"),
	"blackjack_table": preload("res://scenes/BlackjackTable.gd"),
	"slot_machine_game": preload("res://scenes/SlotMachineGame.gd"),
	"roulette_table": preload("res://scenes/RouletteTable.gd"),
	"big_wheel_game": preload("res://scenes/BigWheelGame.gd"),
	"dai_sai_table": preload("res://scenes/DaiSaiTable.gd"),
}

const Sheet := preload("res://scenes/ui/CasinoSheet.gd")
const Risk := preload("res://systems/CasinoRisk.gd")
const PHONE := preload("res://scenes/ui/DecisionPhone.gd")
var shift_source := ""
var departure: PanelContainer
var menu: ColorRect
var session: Control
var buttons := {}
var entry_cash := 0.0
var entry_week := 0
const RECORDS := preload("res://systems/SeoulRecords.gd")
var pending_records := {}
var pending_awards: Array[String] = []
var visit_number := 0
var owns_pause := false
var save_warning: Label
@onready var balance := VBoxContainer.new()

const FILM := preload("res://systems/YearOneFilm.gd")
const LATER := preload("res://systems/LaterOutings.gd")
# In the clinic, Daeun arrives by taxi and adjusts her shoulder bag.
# Jiyeon's private coffee date and her departure are separate occasions.
const OUTING_LOOK := {
	"store": "daeun_normal",
	"clinic": "daeun_hometown_worried",
	"ticket": "jiyeon_normal",
	"coffee": "jiyeon_amusement",
}
var local_only := false
var scene_place := ""
var outing := ""
var outing_panel: TextureRect
var outing_page: VBoxContainer
var clerk: TextureRect
var outing_center: CenterContainer
var offer_first_broker := false
var market_only := false
var direct_entry := false

# A refusal belongs to that invitation. Do not replay it or claim Sangchul
# introduced the player to his club. Older saves may only have the seen flag.
static func solo_trip() -> bool:
	var flags: Dictionary = GameState.flags
	if not preload("res://systems/BuildFlavor.gd").venue_available_in_build("jeongseon_casino") \
			or not flags.get("arc_sangchul_casino_seen", false) or flags.get("casino_club_introduced", false) \
			or flags.get("jeongseon_first_visit", false) or flags.get("casino_arrived", false) \
			or flags.get("month_end_venues", {}).get("jeongseon_casino", false) \
			or flags.has("jeongseon_session_win") or flags.has("jeongseon_session_loss"):
		return false
	var decision := FILM.choice_receipt("arc_sangchul_casino_decision")
	if int(decision.get("choice_index", 1)) != 1:
		return false
	var week := int(flags.get("declined_casino_week", decision.get("turn", 93)))
	return GameState.turn >= week + 4


static func venue_available(key: String) -> bool:
	if key == "back":
		return true
	var activity_id := str(SETTLEMENT.FREE_VENUES.get(key, "trading_floor" if key == "trading" else ""))
	if not preload("res://systems/BuildFlavor.gd").venue_available_in_build(activity_id):
		return false
	if OS.is_debug_build() and OS.get_environment("FREE_ACTIVITY_CHECK") == "1" and OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		return GAMES.has(key)
	var flags: Dictionary = GameState.flags
	if flags.get("month_end_venues", {}).get(activity_id, false) and (key != "trading" or not flags.get("trading_app_deleted", false)):
		return true
	match key:
		"trading":
			return not flags.get("trading_app_deleted", false) and FILM.has_opened_broker()
		"race":
			return flags.get("racetrack_visited", false) or not flags.get("horse_world", {}).is_empty() or FILM.first_track_outing()
		"holdem":
			var regulars: Dictionary = flags.get(preload("res://systems/HoldemRegulars.gd").STATE_FLAG, {})
			return flags.get("holdem_visited", false) or not regulars.get("visits", {}).is_empty() or SETTLEMENT.sessions(flags, ["holdem"]) > 0
		"casino":
			return flags.get("casino_arrived", false) or flags.get("jeongseon_first_visit", false) or solo_trip() or flags.has("jeongseon_session_win") or flags.has("jeongseon_session_loss") or not preload("res://systems/YearOneFilm.gd").choice_receipt("arc_sangchul_casino_arrival").is_empty() or SETTLEMENT.sessions(flags, ["jeongseon_casino"]) > 0
	return false

static func has_available_venue() -> bool:
	for key in GAMES:
		if venue_available(key):
			return true
	return false


func _can_visit(key: String) -> bool:
	if local_only:
		return false
	return key == "trading" if market_only else (venue_available(key) or (key == "trading" and offer_first_broker))


static func _venue_label(key: String) -> String:
	if LATER.STEPS.has(key):
		return LATER.line(key)
	match key:
		"trading": return FILM.line("broker")
		"race": return LocaleManager.ui("경마장", "Racetrack")
		"holdem": return LocaleManager.ui("홀덤", "Hold’em")
		"casino": return Sheet.line("trip") if solo_trip() else LocaleManager.ui("정선 카지노", "Jeongseon Casino")
	return FILM.line(key)


static func destinations(outing_key: String, brokerage_only := false, only_local := false, first_broker := false) -> Array[String]:
	var available: Array[String] = []
	if brokerage_only:
		available.append("trading")
		return available
	if not outing_key.is_empty():
		available.append(outing_key)
	if only_local:
		return available
	for key: String in GAMES:
		if venue_available(key) or (key == "trading" and first_broker):
			available.append(key)
	return available


static func menu_title(outing_key := "", brokerage_only := false, only_local := false) -> String:
	if LATER.STEPS.has(outing_key):
		return LATER.line(outing_key)
	var available := destinations(outing_key, brokerage_only, only_local)
	if available.size() == 1:
		return _venue_label(available[0])
	return FILM.line("nearby") if not outing_key.is_empty() else LocaleManager.ui("투자 · 도박", "Investing & Gambling")


func _cash_balance() -> void:
	Readout.clear(balance)
	var amount := LocaleManager.format_whole_won(roundi(GameState.money))
	Readout.field(balance, Readout.title("bank"), amount, Readout.cash_color(GameState.money), 24)
	var goal: Dictionary = GameState.flags.get("full_story_month_cash_view", {}).get("rent_reserve", {})
	if not goal.is_empty():
		var note := preload("res://systems/RentReserve.gd").line("active") % LocaleManager.format_whole_won(int(goal.amount))
		balance.add_child(UIStyle.make_wrap_label(note, 17, Readout.MUTED.to_html()))


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	owns_pause = not get_tree().paused
	get_tree().paused = true
	menu = ColorRect.new()
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.color = Color(Color(UIStyle.C_BG_BASE), 0.8)
	var center := CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	UIStyle.beat_panel(panel, Color(UIStyle.C_BG_PANEL), Vector4(32, 24, 32, 24))
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 438
	UIStyle.apply_notice_spacing(column, 12)
	panel.add_child(column)
	column.add_child(UIStyle.make_label(menu_title(outing, market_only, local_only) if not outing.is_empty() or market_only else FILM.line("month_visit"), 28, UIStyle.C_TEXT_PRIMARY, true))
	_cash_balance()
	column.add_child(balance)
	column.add_child(HSeparator.new())
	var available := destinations(outing, market_only, local_only, offer_first_broker)
	direct_entry = available.size() == 1
	var rows := available.duplicate()
	rows.append("back")
	for key: String in rows:
		var button := Button.new()
		button.name = key
		button.text = LocaleManager.ui("돌아가기", "Back") if key == "back" else _venue_label(key)
		button.custom_minimum_size.y = 48
		column.add_child(button)
		buttons[key] = button
		if key == outing:
			button.pressed.connect(_open_outing)
		elif key == "back":
			button.pressed.connect(_leave)
		else:
			button.pressed.connect(_visit.bind(key))
	save_warning = UIStyle.make_label(LocaleManager.ui("저장에 실패했습니다.", "Save failed."), 16, UIStyle.C_TEXT_PRIMARY)
	save_warning.hide()
	column.add_child(save_warning)
	(buttons.values()[0] as Button).grab_focus()
	if direct_entry:
		if available[0] == outing:
			_open_outing()
		else:
			_visit(available[0])


func _open_outing() -> void:
	if is_instance_valid(outing_panel) or outing.is_empty():
		return
	menu.hide()
	outing_panel = TextureRect.new()
	add_child(outing_panel)
	outing_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outing_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	outing_panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var location := "convenience_night" if outing == "store" else "current_housing"
	if LATER.STEPS.has(outing):
		location = LATER.location(outing, scene_place)
	outing_panel.texture = ImageRegistry.load_texture(ImageRegistry.get_background(location))
	if OUTING_LOOK.has(outing):
		clerk = TextureRect.new()
		clerk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clerk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		clerk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clerk.texture = ImageRegistry.load_texture(ImageRegistry.get_portrait(OUTING_LOOK[outing]))
		outing_panel.add_child(clerk)
		clerk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		clerk.anchor_left = 0.48
	var center := CenterContainer.new()
	outing_panel.add_child(center)
	outing_center = center
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if outing == "store":
		center.anchor_right = 0.60
	var paper := PanelContainer.new()
	center.add_child(paper)
	UIStyle.beat_panel(paper, Color(UIStyle.C_BG_PANEL), Vector4(24, 18, 24, 18))
	outing_page = VBoxContainer.new()
	outing_page.custom_minimum_size.x = minf(520.0, get_viewport().get_visible_rect().size.x - 84.0)
	UIStyle.apply_notice_spacing(outing_page, 10)
	var stack := VBoxContainer.new()
	paper.add_child(stack)
	stack.add_child(outing_page)
	save_warning.reparent(stack)
	if LATER.STEPS.has(outing):
		_show_outing(outing)
	elif outing == "dock":
		_show_outing("dock_booked" if FILM.shift_booked(GameState.turn) else "dock_details")
	else:
		var visit := FILM.shop_visit()
		if visit.is_empty():
			visit = {"week": GameState.turn, "page": "shelf"}
			GameState.flags["year_one_corner_store"] = visit
		BGMPlayer.enter_activity_ambience("convenience")
		visit_finished.emit()
		_show_outing(str(visit.page))


func _show_outing(page: String) -> void:
	for child in outing_page.get_children():
		outing_page.remove_child(child)
		child.queue_free()
	if is_instance_valid(clerk):
		clerk.visible = page in ["shop_reply", "named_reply", "names_done", "clinic"] or (outing == "ticket" and LATER.stage(outing) == 2) or (outing == "coffee" and LATER.stage(outing) == 3)
		outing_center.anchor_right = 0.60 if clerk.visible or outing == "store" else 1.0
	var text := UIStyle.make_wrap_label(LATER.page(outing) if LATER.STEPS.has(outing) else FILM.outing_line(page), 23, UIStyle.C_TEXT_PRIMARY)
	outing_page.add_child(text)
	var steps: Array = []
	if LATER.STEPS.has(outing):
		var next := LATER.next_step(outing)
		if not next.is_empty():
			steps.append(next)
	match page:
		"dock_details": steps.append("dock_text")
		"shelf":
			if GameState.money >= FILM.EGG_PRICE:
				steps.append("eggs_buy")
			steps.append("hello_named" if FILM.knows_name_at_store() else "hello")
		"shop_reply": steps.append("introduce_self")
	steps.append("leave_store" if page in ["shelf", "named_reply", "shop_reply"] else "back")
	for step: String in steps:
		var button := Button.new()
		button.name = step
		button.text = LocaleManager.ui("돌아가기", "Back") if step == "back" else (LATER.line(step) if LATER.STEPS.has(outing) else FILM.outing_line(step))
		button.custom_minimum_size.y = 48
		outing_page.add_child(button)
		button.pressed.connect(_outing_action.bind(step))
		if step == steps.front():
			button.grab_focus()


func _outing_action(step: String) -> void:
	if is_queued_for_deletion():
		return
	if LATER.STEPS.has(outing) and step != "back":
		if LATER.advance(outing, step):
			outing_panel.texture = ImageRegistry.load_texture(ImageRegistry.get_background(LATER.location(outing, scene_place)))
			visit_finished.emit()
			_show_outing(outing)
		return
	var visit := FILM.shop_visit()
	var page := ""
	match step:
		"dock_text":
			if GameState.turn != FILM.SHIFT_WEEK or FILM.shift_booked(GameState.turn):
				return
			GameState.flags["warehouse_shift_week"] = GameState.turn
			page = "dock_booked"
		"eggs_buy":
			if visit.has("eggs_paid") or GameState.money < FILM.EGG_PRICE:
				return
			visit["eggs_paid"] = FILM.EGG_PRICE
			GameState.add_settled_cash(-FILM.EGG_PRICE)
			page = "eggs_done"
		"hello", "hello_named":
			visit["spoke"] = true
			page = "named_reply" if FILM.knows_name_at_store() else "shop_reply"
		"introduce_self":
			visit["exchanged_names"] = true
			page = "names_done"
		_:
			_leave()
			return
	if outing == "store":
		visit["page"] = page
	visit_finished.emit()
	_show_outing(page)


func _visit(key: String) -> void:
	if is_instance_valid(session) or not menu.visible or not GAMES.has(key) or not _can_visit(key):
		return
	if SETTLEMENT.FREE_VENUES.has(key):
		var barrier := SaveManager.wager_barrier()
		if barrier != 0:
			Sheet.wager_notice(self, barrier, _visit_confirmed.bind(key))
			return
	_visit_confirmed(key)


func _visit_confirmed(key: String) -> void:
	if SETTLEMENT.FREE_VENUES.has(key):
		var memory := SETTLEMENT.visit_memory(GameState.flags)
		var solo := key == "casino" and solo_trip()
		var recovery := Risk.recovering(GameState.flags)
		if solo or recovery or not memory.is_empty():
			_confirm_visit(key, solo, recovery, memory)
			return
	_depart(key)


func _confirm_visit(key: String, solo: bool, recovery: bool, memory: String) -> void:
	menu.hide()
	var sheet := Sheet.new()
	sheet.show_on(self, "bus" if solo else "pause", func():
		if direct_entry:
			_leave()
		else:
			menu.show()
			buttons[key].grab_focus())
	if solo:
		sheet.note("solo")
	if not memory.is_empty():
		sheet.body.add_child(UIStyle.make_wrap_label(memory, 20, UIStyle.C_TEXT_PRIMARY))
	if recovery:
		sheet.note("recover", true)
	sheet.actions("enter", _depart.bind(key))


func _depart(key: String) -> void:
	if key == "casino" and not shift_source.is_empty() and int(GameState.flags.get("casino_shift_travel_week", -1)) != GameState.turn:
		_offer_departure()
		return
	_open_venue(key)

func _offer_departure() -> void:
	if not _can_visit("casino"):
		return
	menu.hide()
	departure = PanelContainer.new()
	add_child(departure)
	departure.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	departure.grow_horizontal = Control.GROW_DIRECTION_BOTH
	departure.grow_vertical = Control.GROW_DIRECTION_BOTH
	UIStyle.beat_panel(departure, Color(UIStyle.C_BG_PANEL), Vector4(24, 20, 24, 20))
	var box := VBoxContainer.new()
	departure.add_child(box)
	box.custom_minimum_size.x = 420
	UIStyle.apply_notice_spacing(box, 12)
	var warning := "cart_bus" if shift_source == PHONE.TABLE else ("first_shift" if shift_source == PHONE.OFFER else "next_shift")
	box.add_child(UIStyle.make_wrap_label(PHONE.line(warning), 22, UIStyle.C_TEXT_PRIMARY))
	for go: bool in [false, true]:
		var button := Button.new()
		button.name = "Depart" if go else "Stay"
		button.text = PHONE.line("depart" if go else "stay")
		button.custom_minimum_size.y = 46
		box.add_child(button)
		button.pressed.connect(_answer_departure.bind(go))
		if not go:
			button.grab_focus()

func _answer_departure(go: bool) -> void:
	if not is_instance_valid(departure) or departure.is_queued_for_deletion():
		return
	departure.hide()
	departure.queue_free()
	departure = null
	if not go:
		if direct_entry:
			_leave()
			return
		menu.show()
		buttons.casino.grab_focus()
		return
	GameState.flags["casino_shift_travel_week"] = GameState.turn
	if shift_source == PHONE.TABLE:
		GameState.flags["casino_cart_missed_week"] = GameState.turn
	else:
		GameState.modify_stat("health", -2)
	_open_venue("casino")

func _open_venue(key: String) -> void:
	if not GAMES.has(key) or not _can_visit(key):
		return
	menu.hide()
	var area := Control.new()
	add_child(area)
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session = GAMES[key].new()
	if key == "trading":
		var market := MARKET.new()
		area.add_child(market)
		market.initialize()
		session.setup(market)
	if key == "casino":
		for property in TABLES:
			var table: Control = TABLES[property].new()
			area.add_child(table)
			session.set(property, table)
	area.add_child(session)
	entry_cash = GameState.money
	entry_week = GameState.turn
	if SETTLEMENT.FREE_VENUES.has(key):
		visit_number = SETTLEMENT.free_visit_number(GameState.flags, entry_week, key)
	session.closed.connect(_end_visit.bind(key, area), CONNECT_ONE_SHOT)
	session.open()


func _end_visit(key: String, area: Control) -> void:
	if not is_instance_valid(session) or session.get_parent() != area:
		return
	var result: Dictionary = session.get_session_summary()
	if not SETTLEMENT.FREE_VENUES.has(key) or SETTLEMENT.close_free_visit(
			GameState.flags, entry_week, key, visit_number, int(result.rounds), roundi(result.net), GameState.event_log):
		_post_visit(key, result)
	session = null
	# First-visit tutorials own focus until their last frame is gone.
	area.process_mode = Node.PROCESS_MODE_DISABLED
	area.tree_exited.connect(_restore_menu_focus.bind(key), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	area.hide()
	area.queue_free()
	_cash_balance()
	menu.show()
	buttons[key].grab_focus()
	visit_finished.emit()
	if direct_entry and not save_warning.visible:
		_leave()


# Keep exact visit results until the wallet has reached a durable checkpoint.
func commit_awards() -> void:
	for id in pending_awards:
		MetaProgression.unlock_achievement(id)
	pending_awards.clear()
	if RECORDS.merge(pending_records):
		pending_records.clear()
	else: save_warning.show()


func _post_visit(key: String, result: Dictionary) -> void:
	RECORDS.visit(pending_records,key,result)
	var venue := str(SETTLEMENT.FREE_VENUES.get(key, "trading_floor"))
	var prize := preload("res://systems/EveningKeepsakes.gd").visit_award(venue, result)
	if not prize.is_empty() and prize not in pending_awards:
		pending_awards.append(prize)
	preload("res://systems/YearThreeChoices.gd").record_free_visit(key, int(result.get("rounds", 0)))
	if key == "casino" and int(result.get("rounds", 0)) > 0:
		GameState.flags["free_casino_rounds"] = int(GameState.flags.get("free_casino_rounds", 0)) + int(result.rounds)
	if int(result.get("rounds", 0)) > 0:
		var action := {"trading": "invest_trading", "race": "gamble_racetrack", "casino": "gamble_casino", "holdem": "gamble_holdem"}
		var place := "racetrack" if key == "race" else key
		GameState.register_action_axis("money", place, action[key])
	preload("res://systems/LifeDecisions.gd").record_visit(key, result, entry_week)
	var net := roundi(GameState.money - entry_cash)
	if key == "trading" and result.has("trade_book"):
		preload("res://systems/TitleEvidence.gd").record_trades(entry_week,result.trade_book.get("orders",[]))
		var by_week: Dictionary = GameState.flags.get("free_trade_cash_legs", {})
		var week := str(entry_week)
		var legs: Dictionary = by_week.get(week, {})
		preload("res://systems/TradingSession.gd").add_cash_legs(legs, result.trade_book)
		by_week[week] = legs
		GameState.flags["free_trade_cash_legs"] = by_week
	if net != 0:
		var history: Dictionary = GameState.flags.get("free_activity_cash", {})
		var week := str(entry_week)
		var totals: Dictionary = history.get(week, {})
		var category := "trading" if key == "trading" else "gambling"
		totals[category] = int(totals.get(category, 0)) + net
		history[week] = totals
		GameState.flags["free_activity_cash"] = history


func _restore_menu_focus(key: String) -> void:
	if is_instance_valid(menu) and menu.visible and session == null and not is_queued_for_deletion():
		buttons[key].grab_focus()


func _leave() -> void:
	if session != null or is_queued_for_deletion():
		return
	if outing == "store" and is_instance_valid(outing_panel):
		FILM.shop_visit().erase("page")
		visit_finished.emit()
	if save_warning.visible:
		visit_finished.emit()
		if save_warning.visible:
			return
	if outing == "store" and is_instance_valid(outing_panel):
		BGMPlayer.leave_activity_ambience("convenience")
	if owns_pause:
		get_tree().paused = false
		owns_pause = false
	queue_free()
	returned.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(departure) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_answer_departure(false)
	elif (menu.visible or is_instance_valid(outing_panel)) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


func _exit_tree() -> void:
	if owns_pause:
		get_tree().paused = false
