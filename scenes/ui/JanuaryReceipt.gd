extends Control
const Film := preload("res://systems/YearOneFilm.gd")
const Flavor := preload("res://systems/BuildFlavor.gd")
const ROOM := preload("res://scenes/ui/EveningRoom.gd")
const K := preload("res://systems/EveningKeepsakes.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")

signal note_chosen(index: int)
signal broker_requested
signal continued
signal details_requested

## 월말 표면(UI 재질 원칙): 회계표 대신 책상 위 영수증 한 컷과 '자세히'.
## 1월은 작성된 캡션을 쓰고, 다른 달은 캡션 없이 달 이름만 둔다(캡션 원고는 Codex).

var continue_button: Button
var journal_button: Button
var details_button: Button
var offer_broker := false
var budget_row: HBoxContainer
var rent_row: HBoxContainer
var planner: Button
var passbook: Control
var offer_race := false
var offer_trading := false
var salary_milestone: Dictionary = {}
var net_worth_text := ""
var cash_change := ""
var closing_title := ""
var closing_cash := ""
var arrears := ""
var change_title := ""
var change_sign := 0
var upcoming: Array = []
var next_cash := ""
var reserve_rent := 0
var reserve_selected := false
var reserve_result := ""
var reserve_button: CheckBox
var cash_causes: Dictionary = {}
var afterword := ""
var notebook_return := ""
var note_choices: Array[String] = []
var note_index := -1
var note_buttons: Array[Button] = []
var journal_opening: Label
var note_error: Label
var memories: Array[String] = []
var live_cash := ""
var now: Label
var room_button: Button
var room: ROOM
var starting_cash := 0.0
var holdings: Array[Dictionary] = []
var holdings_button: Button
var month_number: int = 1
var closing_turn := 0
var calendar_year := 0
var home_surface := ""
const DESK := preload("res://scenes/fx/StudioDesk.gd")
const HOMES := preload("res://content/meta/hands_on_locations.json")

func _desk_art() -> String:
	if closing_turn > 48:
		var notebooks: Dictionary = HOMES.data.home_surfaces.notebook
		if notebooks.has(home_surface):
			return ImageRegistry.notebook_art_for_year(notebooks[home_surface], ceili(float(closing_turn) / 48.0))
	return ImageRegistry.get_background("v2_first_bill_desk_closeup")

func _ready() -> void:
	name = "JanuaryReceipt"
	if closing_turn > 0 and closing_turn % 4 == 0:
		var records := preload("res://systems/SeoulRecords.gd")
		if not records.merge(records.shifts(closing_turn)): push_warning("Shift records will retry when reopened")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var art := ImageRegistry.load_texture(_desk_art())
	var notebook := str(HOMES.data.home_surfaces.notebook.get(home_surface, "")).get_file().get_basename()
	if closing_turn > 48 and notebook in DESK.ROOMS:
		add_child(DESK.for_room(notebook, art, ceili(float(closing_turn) / 48.0), false))
	else:
		var desk := TextureRect.new()
		desk.texture = art
		desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		desk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		desk.mouse_filter = MOUSE_FILTER_IGNORE
		desk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(desk)
	var gradient := Gradient.new()
	# Interpolate the ink's opacity, not white into black. The lower desk
	# remains visible through the shade behind the cash figures.
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var ink := Color("#06080beb")
	gradient.colors = PackedColorArray([Color(ink, 0.0), Color(ink, 0.6), ink])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill_from = Vector2(0.5, 0.4)
	fade.fill_to = Vector2(0.5, 1)
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	column.grow_vertical = GROW_DIRECTION_BEGIN
	column.offset_left = 56
	column.offset_right = -56
	column.offset_top = -48
	column.offset_bottom = -48
	column.add_theme_constant_override("separation", 11)
	add_child(column)
	var title := Label.new()
	title.text = _month_title(clampi(month_number, 1, 12))
	if closing_turn > 48:
		title.text = "%d  ·  %s" % [calendar_year, title.text]
	title.add_theme_font_override("font", FontKit.ui_bold())
	title.add_theme_font_size_override("font_size", 32)
	var demo := Flavor.is_year_one_demo() and closing_turn in range(4, 49, 4)
	if demo:
		var header := Readout.row(column)
		title.size_flags_horizontal = SIZE_EXPAND_FILL
		header.add_child(title)
		var progress := UIStyle.make_label(Film.line("demo_month") % (closing_turn / 4), 19, Readout.Brand.GOLD.to_html())
		progress.clip_text = false
		progress.name = "DemoMonth"
		header.add_child(progress)
	else:
		column.add_child(title)
	if closing_turn>0: preload("res://scenes/ui/TitleAward.gd").mount(title)
	var caption := Label.new()
	caption.text = LocaleManager.ui("월세 메모가 영수증 밑으로 밀려 나와 있었다.", "The rent note poked out from under the receipts.")
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 20)
	caption.visible = month_number == 1 and closing_turn <= 48
	if not salary_milestone.is_empty():
		caption.name = "ReceiptSalary"
		caption.visible = true
		var wage := LocaleManager.format_whole_won(int(salary_milestone.won))
		match salary_milestone.kind:
			"partial":
				caption.text = LocaleManager.ui("첫 급여 · 입사 후 근무분 %s", "First pay · days worked since joining: %s") % wage
			"first":
				caption.text = LocaleManager.ui("첫 급여 · 한 달치 %s", "First pay · a full month: %s") % wage
			"full":
				caption.text = LocaleManager.ui("처음으로 한 달치가 다 찍혔다. %s.", "For the first time, a whole month’s pay. %s.") % wage
		if salary_milestone.kind != "full":
			caption.text += "\n" + LocaleManager.ui("보낸 사람 칸에 회사 이름이 있었다. 화면을 끄고도 엄지가 그 자리에 남았다.", "The sender was his employer. His thumb stayed on the name even after the screen went dark.")
	var excerpt := afterword if not afterword.is_empty() else notebook_return
	if not excerpt.is_empty() and salary_milestone.is_empty():
		caption.text = excerpt.get_slice(". ", 0)
		if caption.text.length() < excerpt.length():
			caption.text += "."
		else:
			for stop in ["。", "！", "？"]:
				if stop in excerpt:
					caption.text = excerpt.get_slice(stop, 0) + stop
					break
		caption.visible = true
	column.add_child(caption)
	var sheet := Readout.panel(column)
	var totals := Readout.row(sheet, 18)
	if not net_worth_text.is_empty():
		Readout.field(totals, LocaleManager.ui("순자산", "Net worth"), net_worth_text, Readout.Brand.PAPER, 26, true).name = "ReceiptNetWorth"
	if not closing_cash.is_empty():
		Readout.field(totals, closing_title, closing_cash, Readout.Brand.GOLD, 26, true).name = "ReceiptClosingCash"
	if not arrears.is_empty():
		Readout.field(totals, Readout.Budget.line("owed"), arrears, Readout.LOSS, 24, true).name = "ReceiptArrears"
	if not cash_change.is_empty():
		Readout.field(totals, change_title, cash_change, Readout.sign_color(change_sign), 24, true).name = "ReceiptCashChange"
	if not cash_causes.is_empty():
		var sources := GridContainer.new()
		sources.name = "ReceiptCashSources"
		sources.columns = 2
		UIStyle.apply_grid_spacing(sources, 28, 2)
		sheet.add_child(sources)
		for source in cash_causes:
			var heading := str(source)
			if heading == LocaleManager.ui("월세", "Rent"):
				heading = Readout.Budget.phrase("rent_closed")
			var label := UIStyle.make_label(heading, 19, UIStyle.C_TEXT_PRIMARY)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.clip_text = false
			var width := label.get_theme_font("font").get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			label.custom_minimum_size.x = minf(ceilf(width) + 2, get_viewport_rect().size.x * 0.52)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sources.add_child(label)
			var value := UIStyle.make_label(cash_causes[source], 19, UIStyle.C_TEXT_PRIMARY, false, HORIZONTAL_ALIGNMENT_RIGHT)
			value.clip_text = false
			sources.add_child(value)
	starting_cash = GameState.money
	now = UIStyle.make_wrap_label(live_cash, 19, Readout.Brand.GOLD.to_html())
	now.visible = not live_cash.is_empty()
	sheet.add_child(now)
	# This is a live projection, separate from the closed month's ledger.
	var last := preload("res://systems/FullStoryFlow.gd").last_turn()
	if closing_turn > 0 and closing_turn < last and GameState.turn == closing_turn + 1 and GameState.get_housing_expense() > 0:
		Readout._line(sheet, Vector2(0, 1))
		rent_row = Readout.row(sheet, 22)
		rent_row.name = "NextRent"
		_refresh_rent()
	if demo and closing_turn < Flavor.YEAR_ONE_WEEKS and GameState.turn == closing_turn + 1:
		Readout._line(sheet, Vector2(0, 1))
		budget_row = Readout.row(sheet, 12)
		budget_row.name = "DemoBudget"
		_refresh_budget()
	if not next_cash.is_empty():
		Readout._line(sheet, Vector2(0, 1))
		var forecast := Readout.row(sheet, 14)
		var heading := UIStyle.make_wrap_label(next_cash, 17, Readout.MUTED.to_html())
		heading.name = "NextMonthTerms"
		forecast.add_child(heading)
		for term in upcoming:
			# The original statement may quote a different lease. Keep it if
			# it differs from the live rent, but don't print the same bill twice.
			if is_instance_valid(rent_row) and term[0] == LocaleManager.ui("월세", "Rent") \
					and term[1] == Readout.won(-GameState.get_housing_expense()):
				continue
			Readout.field(forecast, term[0], term[1], Readout.sign_color(term[2]), 18, true)
	if not reserve_result.is_empty():
		var result := UIStyle.make_wrap_label(reserve_result, 19, UIStyle.C_TEXT_PRIMARY)
		result.name = "RentReserveResult"
		column.add_child(result)
	if reserve_rent > 0:
		reserve_button = CheckBox.new()
		reserve_button.name = "RentReserve"
		reserve_button.text = preload("res://systems/RentReserve.gd").line("choose") % LocaleManager.format_whole_won(reserve_rent)
		if is_instance_valid(rent_row) and reserve_rent == roundi(GameState.get_housing_expense()):
			reserve_button.accessibility_description = reserve_button.text
			reserve_button.text = Readout.Budget.phrase("rent_target")
		UIStyle.apply_font(reserve_button)
		UIStyle.override_font_size(reserve_button, "font_size", 19)
		UIStyle.override_color(reserve_button, "font_color", Readout.Brand.PAPER)
		UIStyle.override_color(reserve_button, "font_pressed_color", Readout.Brand.GOLD)
		reserve_button.button_pressed = reserve_selected
		reserve_button.custom_minimum_size.y = 44
		column.add_child(reserve_button)
		var error := UIStyle.make_wrap_label(LocaleManager.ui("저장에 실패했습니다.", "Save failed."), 17, UIStyle.C_TEXT_PRIMARY)
		error.name = "ReserveSaveError"
		error.hide()
		column.add_child(error)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	continue_button = Button.new()
	continue_button.text = preload("res://systems/YearOneFilm.gd").line("month_close_year" if closing_turn % 48 == 0 else "month_start")
	continue_button.custom_minimum_size = Vector2(176, 48)
	continue_button.pressed.connect(func(): continued.emit())
	row.add_child(continue_button)
	details_button = Button.new()
	details_button.name = "ReceiptDetails"
	details_button.text = LocaleManager.ui("자세히", "Details")
	details_button.custom_minimum_size = Vector2(140, 48)
	details_button.pressed.connect(func(): details_requested.emit())
	row.add_child(details_button)
	holdings_button = Button.new()
	holdings_button.text = LocaleManager.ui("투자 잔고", "Portfolio")
	holdings_button.custom_minimum_size = Vector2(140, 48)
	row.add_child(holdings_button)
	if reserve_button != null:
		for button in [continue_button, details_button, holdings_button]:
			button.focus_neighbor_top = button.get_path_to(reserve_button)
		reserve_button.focus_neighbor_bottom = reserve_button.get_path_to(continue_button)
	if demo and closing_turn == 4:
		column.add_child(UIStyle.make_wrap_label(Film.line("evening_hint"), 18, Readout.Brand.PAPER_HEX))
	var evening := HBoxContainer.new()
	evening.add_theme_constant_override("separation",16)
	column.add_child(evening)
	var broker: Button
	if offer_broker:
		broker = Button.new()
		broker.name = "OpenBrokerage"
		broker.text = Film.line("month_visit")
		if offer_trading and offer_race:
			broker.text = Film.line("market_track")
		elif offer_trading:
			broker.text = Film.line("broker")
		elif offer_race:
			broker.text = LocaleManager.ui("경마장", "Racetrack")
		broker.custom_minimum_size.y = 48
		broker.size_flags_horizontal = SIZE_EXPAND_FILL
		evening.add_child(broker)
		broker.pressed.connect(func(): broker_requested.emit())
		broker.focus_neighbor_top = broker.get_path_to(continue_button)
	room_button = Button.new()
	room_button.name = "OpenRoom"
	room_button.text = Film.line("evening_room") if demo else K.line("room")+"   ·   "+K.line("walk")
	room_button.size_flags_horizontal = SIZE_EXPAND_FILL
	room_button.custom_minimum_size.y = 48
	evening.add_child(room_button)
	room_button.pressed.connect(_open_room.bind(column))
	journal_button = Button.new()
	journal_button.text = preload("res://systems/YearOneFilm.gd").line("month_journal")
	journal_button.custom_minimum_size.y = 48
	journal_button.visible = not memories.is_empty() or not afterword.is_empty() or not notebook_return.is_empty()
	row.add_child(journal_button)
	for control in [continue_button, details_button, holdings_button, journal_button]:
		var dest := broker if offer_broker and control in [continue_button,details_button] else room_button
		control.focus_neighbor_bottom = control.get_path_to(dest)
	room_button.focus_neighbor_top = room_button.get_path_to(holdings_button if offer_broker else continue_button)
	if offer_broker:
		broker.focus_neighbor_right = broker.get_path_to(room_button)
		room_button.focus_neighbor_left = room_button.get_path_to(broker)
	if is_instance_valid(budget_row):
		planner = Button.new()
		planner.name = "PlanNextShifts"
		planner.text = Film.line("plan_shifts")
		planner.custom_minimum_size.y = 48
		planner.size_flags_horizontal = SIZE_EXPAND_FILL
		evening.add_child(planner)
		planner.pressed.connect(_open_planner.bind(column))
		planner.focus_neighbor_left = planner.get_path_to(room_button)
		room_button.focus_neighbor_right = room_button.get_path_to(planner)
		var above := journal_button if journal_button.visible else holdings_button
		planner.focus_neighbor_top = planner.get_path_to(above)
		above.focus_neighbor_bottom = above.get_path_to(planner)
	var journal := _build_record_page(true)
	add_child(journal)
	var journal_back := journal.find_child("AccountBack", true, false) as Button
	journal_button.pressed.connect(func():
		column.hide()
		journal.show()
		if is_instance_valid(journal_opening):
			journal_opening.grab_focus()
		else:
			journal_back.grab_focus())
	journal_back.pressed.connect(func():
		journal.hide()
		column.show()
		journal_button.grab_focus())
	if journal_button.visible:
		holdings_button.focus_neighbor_right = holdings_button.get_path_to(journal_button)
		journal_button.focus_neighbor_left = journal_button.get_path_to(holdings_button)
		journal_button.focus_neighbor_right = journal_button.get_path_to(continue_button)
		continue_button.focus_neighbor_left = continue_button.get_path_to(journal_button)
	var account := _build_record_page(false)
	add_child(account)
	var back := account.find_child("AccountBack", true, false) as Button
	holdings_button.pressed.connect(func():
		column.hide()
		account.show()
		back.grab_focus())
	back.pressed.connect(func():
		account.hide()
		column.show()
		holdings_button.grab_focus())
	details_button.focus_neighbor_right = details_button.get_path_to(holdings_button)
	holdings_button.focus_neighbor_left = holdings_button.get_path_to(details_button)
	continue_button.focus_neighbor_right = continue_button.get_path_to(details_button)
	details_button.focus_neighbor_left = details_button.get_path_to(continue_button)


# Use the same four-week roster as the story passbook. Booking pays
# nothing up front. The active receipt is still pending on disk.
func _open_planner(column: Control) -> void:
	if is_instance_valid(passbook) or not column.is_visible_in_tree() or GameState.turn != closing_turn + 1:
		return
	var original: Dictionary = GameState.flags.get(Readout.Budget.REQUESTS, {}).duplicate()
	var sheet := preload("res://scenes/ui/Passbook.gd").new()
	var warning := UIStyle.make_wrap_label(LocaleManager.ui("저장에 실패했습니다.", "Save failed."), 17, Readout.LOSS.to_html())
	warning.hide()
	column.hide()
	passbook = sheet
	add_child(sheet)
	sheet.page.add_child(warning)
	sheet.dismissed.connect(func():
		if original != GameState.flags.get(Readout.Budget.REQUESTS, {}) and not SaveManager.autosave():
			warning.show()
			return
		sheet.queue_free()
		column.show()
		planner.grab_focus())


func _refresh_rent() -> void:
	if not is_instance_valid(rent_row): return
	Readout.clear(rent_row)
	var view := Readout.Budget.rent_now(roundi(GameState.money), roundi(GameState.get_housing_expense()))
	rent_row.visible = not view.is_empty()
	if view.is_empty(): return
	Readout.inline_value(rent_row, Readout.Budget.phrase("rent_due"), Readout.Budget.won(view.rent), Readout.Brand.PAPER, 20)
	var basis := UIStyle.make_wrap_label(Readout.Budget.phrase(view.basis), 17, Readout.MUTED.to_html())
	basis.size_flags_horizontal = SIZE_EXPAND_FILL
	basis.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	basis.mouse_filter = MOUSE_FILTER_IGNORE
	rent_row.add_child(basis)
	var caption := UIStyle.make_label(Readout.Budget.phrase(view.label), 18, Readout.Brand.PAPER_HEX)
	caption.clip_text = false
	rent_row.add_child(caption)
	if view.left != 0:
		var color := Readout.LOSS if view.left < 0 else Readout.Brand.GOLD
		var amount := UIStyle.make_label(Readout.Budget.won(absi(view.left)), 23, color.to_html(), true)
		amount.name = "RentDifference"
		amount.clip_text = false
		rent_row.add_child(amount)


func _refresh_budget() -> void:
	if not is_instance_valid(budget_row):
		return
	Readout.clear(budget_row)
	var view := Readout.Budget.position()
	# A salary due at month-end cannot cover a shortfall before payday.
	var gap: int = maxi(view.gap, view.shortfall)
	var key := "demo_gap" if view.gap > view.shortfall else "demo_short"
	var nameplate := UIStyle.make_label(Film.line(key if gap > 0 else "demo_weekly"), 18, Readout.Brand.PAPER_HEX)
	nameplate.clip_text = false
	budget_row.add_child(nameplate)
	var amount := Readout.Budget.won(gap if gap > 0 else view.week)
	var value := UIStyle.make_label(amount, 21, (Readout.LOSS if gap > 0 else Readout.Brand.GOLD).to_html(), true)
	value.clip_text = false
	value.name = "BudgetValue"
	budget_row.add_child(value)
	var terms := UIStyle.make_wrap_label(Film.line("demo_terms"), 16, Readout.MUTED.to_html())
	terms.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	terms.size_flags_horizontal = SIZE_EXPAND_FILL
	budget_row.add_child(terms)


func _open_room(column: Control) -> void:
	if is_instance_valid(room) or not column.is_visible_in_tree(): return
	column.hide()
	room = ROOM.new()
	room.week = closing_turn
	room.stamp = "%d  ·  %s" % [calendar_year,_month_title(clampi(month_number,1,12))]
	room.finished.connect(func():
		if not live_cash.is_empty() or starting_cash != GameState.money:
			now.text = preload("res://systems/YearOneFilm.gd").line("month_now")+"  "+LocaleManager.format_whole_won(roundi(GameState.money))
			now.show()
		else:
			now.hide()
		_refresh_rent()
		_refresh_budget()
		column.show()
		room_button.grab_focus())
	add_child(room)


func _build_record_page(journal: bool) -> PanelContainer:
	var page := PanelContainer.new()
	UIStyle.beat_panel(page, Color(UIStyle.C_BG_PANEL), Vector4(24, 20, 24, 20))
	page.name = "MonthJournal" if journal else "MonthPortfolio"
	page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	page.offset_left = 56
	page.offset_right = -56
	page.offset_top = 48
	page.offset_bottom = -48
	var body := VBoxContainer.new()
	UIStyle.apply_notice_spacing(body, 12)
	page.add_child(body)
	page.hide()
	var title := UIStyle.make_label(preload("res://systems/YearOneFilm.gd").line("month_journal") if journal else LocaleManager.ui("투자 잔고", "Portfolio"), 32, UIStyle.C_TEXT_PRIMARY, true)
	body.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	UIStyle.apply_notice_spacing(list, 12)
	if journal and not notebook_return.is_empty():
		var returned := UIStyle.make_wrap_label(notebook_return, 23, UIStyle.C_TEXT_PRIMARY)
		journal_opening = returned
		returned.focus_mode = Control.FOCUS_ALL
		list.add_child(returned)
		list.add_child(HSeparator.new())
	if journal and not afterword.is_empty():
		var note := UIStyle.make_wrap_label(afterword, 23, UIStyle.C_TEXT_PRIMARY)
		if not is_instance_valid(journal_opening):
			journal_opening = note
		note.focus_mode = Control.FOCUS_ALL
		list.add_child(note)
		for i in note_choices.size():
			var choice := Button.new()
			choice.text = note_choices[i]
			UIStyle.override_font_size(choice, "font_size", 19)
			choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			choice.custom_minimum_size.y = 44
			choice.toggle_mode = true
			choice.set_pressed_no_signal(i == note_index)
			choice.pressed.connect(func():
				show_note_choice(note_index)
				note_chosen.emit(i))
			list.add_child(choice)
			note_buttons.append(choice)
		note_error = UIStyle.make_wrap_label(LocaleManager.ui("저장에 실패했습니다.", "Save failed."), 16, UIStyle.C_TEXT_PRIMARY)
		note_error.hide()
		list.add_child(note_error)
		list.add_child(HSeparator.new())
	if not journal and holdings.is_empty():
		list.add_child(UIStyle.make_label(LocaleManager.ui("보유 종목 없음", "No holdings"), 22, UIStyle.C_TEXT_PRIMARY))
	else:
		for line in (memories if journal else holdings):
			var asset := UIStyle.make_wrap_label(line if journal else line.asset, 22, UIStyle.C_TEXT_PRIMARY)
			asset.focus_mode = Control.FOCUS_ALL
			list.add_child(asset)
			if not journal:
				Readout.position_rows(Readout.grid(list), line.values)
	var back := Button.new()
	back.name = "AccountBack"
	back.text = LocaleManager.ui("돌아가기", "Back")
	back.custom_minimum_size = Vector2(176, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(back)
	return page


func show_note_choice(index: int) -> void:
	note_index = index
	for i in note_buttons.size():
		note_buttons[i].set_pressed_no_signal(i == index)
	note_error.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(passbook) and not passbook.is_queued_for_deletion():
			get_viewport().set_input_as_handled()
			passbook.emit_signal("dismissed")
			return
		for path in ["MonthPortfolio", "MonthJournal"]:
			var page := get_node_or_null(NodePath(path)) as Control
			if page and page.is_visible_in_tree():
				get_viewport().set_input_as_handled()
				(page.find_child("AccountBack", true, false) as Button).pressed.emit()
				return


## Literal calls keep each month visible to the translation inventory.
func _month_title(month: int) -> String:
	match month:
		2: return LocaleManager.ui("2월 말", "End of February")
		3: return LocaleManager.ui("3월 말", "End of March")
		4: return LocaleManager.ui("4월 말", "End of April")
		5: return LocaleManager.ui("5월 말", "End of May")
		6: return LocaleManager.ui("6월 말", "End of June")
		7: return LocaleManager.ui("7월 말", "End of July")
		8: return LocaleManager.ui("8월 말", "End of August")
		9: return LocaleManager.ui("9월 말", "End of September")
		10: return LocaleManager.ui("10월 말", "End of October")
		11: return LocaleManager.ui("11월 말", "End of November")
		12: return LocaleManager.ui("12월 말", "End of December")
	return LocaleManager.ui("1월 말", "End of January")
