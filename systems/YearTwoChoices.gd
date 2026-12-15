extends RefCounted

const PORTFOLIO_MATH := preload("res://systems/BranchBeats.gd")

const WORDS := preload("res://locale/year_two_choices.json")
const FILM := preload("res://systems/YearOneFilm.gd")
const OFFER := "arc_jiyeon_03_offer"
const LOSS := "arc_invest_first_loss"
const JANUARY := "arc_year_one_mark"
const DINNER := "arc_sangchul_human"
const TABLE := "arc_y1_jiyeon_last_table"
const BUDGET := 200000

static func line(key: String) -> String:
	return str(WORDS.data[key][LocaleManager.language])

static func losses() -> Array[String]:
	var ids: Array[String] = []
	for id in GameState.portfolio:
		var price := float(GameState.market_prices.get(id, 0))
		var position: Dictionary = GameState.portfolio[id]
		if price > 0 and roundi(PORTFOLIO_MATH.position_equity(position, price)) < PORTFOLIO_MATH.position_cost(position) and float(position.get("quantity", 0)) > 0:
			ids.append(str(id))
	ids.sort()
	return ids

static func instrument() -> String:
	var ids := losses()
	var preferred := str(GameState.flags.get("first_loss_instrument", ""))
	if ids.has(preferred):
		return preferred
	return "" if ids.is_empty() else ids[0]

static func asset_name(id: String) -> String:
	return str(DataRegistry.get_asset(id).get("name", id))

static func contact() -> String:
	var booking := FILM.choice_receipt("callback_accepted_job_grind_echo")
	var friday := FILM.choice_receipt(TABLE)
	if friday.get("turn") not in [39, 71]:
		return ""
	if friday.get("choice_index") == 0:
		return "text" if GameState.flags.get("jiyeon_shared_phone", false) else "counter"
	if friday.get("choice_index") == 1 and booking.get("turn") == int(friday.turn) - 2 and booking.get("choice_index") == 2 and GameState.flags.get("casino_cart_missed_week", 0) != friday.turn:
		return "cart"
	return ""

static func contact_receipt() -> Dictionary:
	for row in GameState.event_log:
		if row.get("event_id") == JANUARY and row.has("contact_action"):
			return row
	return {}

static func opening(id: String, source: String) -> String:
	match id:
		LOSS:
			if losses().is_empty():
				return line("flat")
		JANUARY:
			var action := contact()
			if action != "" and GameState.get_year_scene_selection(1) == TABLE:
				return line("cart_memory" if action == "cart" else "cafe_memory") + "\n\n" + source
		"arc_34_parents_visit":
			var table := source.rfind("\n\n")
			if table >= 0:
				return source.substr(0, table) + "\n\n" + line("mother_ticket") + source.substr(table)
		"arc_34_money_attracts_money":
			var action := str(contact_receipt().get("contact_action", ""))
			if action in ["text", "counter", "cart"]:
				return line(action + "_reply") + "\n\n" + source
		"habit_race_saturday", "habit_race_regular":
			var visit := last_race_visit()
			if not visit.is_empty():
				return line(visit)
	return source

static func last_race_visit() -> String:
	var previous: Dictionary = preload("res://systems/FullStoryFlow.gd").snapshot().get("activity_receipts", {}).get(str(GameState.turn - 1), {})
	if previous.get("activity_id") == "racetrack" and previous.get("status") in ["closed", "cancelled"]:
		return "bet" if int(previous.get("rounds", 0)) > 0 else "watch"
	for row in GameState.event_log:
		if row.get("turn") == GameState.turn - 1 and row.get("event_id") == "habit_race_saturday" and row.get("choice_index") == 1:
			return "watch"
	return ""

static func choice_text(id: String, index: int, original: String) -> String:
	if id == JANUARY and index == 2 and contact() != "":
		return line(contact())
	if id != LOSS:
		return original
	var asset := instrument()
	if asset.is_empty():
		return line("close") if index == 1 else original
	if index == 0:
		var market: Node = load(GameState.INVESTMENT_SYSTEM_SCRIPT).new()
		var quote: Dictionary = market.sale_quote(asset, 1.0)
		var proceeds: int = roundi(quote.get("proceeds", 0)) - int(quote.get("mortgage_repaid", 0))
		market.free()
		return line("sell") % [asset_name(asset), LocaleManager.format_whole_won(proceeds)]
	if index == 2:
		return line("buy") % [asset_name(asset), LocaleManager.format_whole_won(BUDGET)]
	return original

static func fill_text(fill: Dictionary) -> String:
	# A mortgage is a separate cash leg in the book. Show the net deposit here.
	var order := fill.duplicate()
	if order.side == "sell":
		order.cash -= int(order.get("mortgage_repaid", 0))
	var name := asset_name(str(order.asset_id))
	var units := "%.4f" % float(order.quantity)
	if order.side == "sell":
		return line("sold") % [name, units, LocaleManager.format_whole_won(roundi(order.cash))]
	return line("bought") % [name, units, LocaleManager.format_whole_won(roundi(order.old_average)), LocaleManager.format_whole_won(roundi(order.average)), LocaleManager.format_whole_won(roundi(-order.cash))]

static func offer_result(index: int, original: String, had_number: bool) -> String:
	if not had_number or index not in [1, 2]:
		return original
	# The final paragraph stages the first number exchange. Coffee still ends
	# with the message the player actually sends after this meeting.
	var ending := original.rfind("\n\n")
	if ending < 0:
		return original
	var conversation := original.left(ending)
	if index == 1:
		return conversation + "\n\n" + line("offer_coffee_known")
	return conversation

static func result(id: String, index: int, original: String) -> String:
	if id == "habit_race_saturday" and GameState.get_run_year_index() == 2 and not last_race_visit().is_empty():
		return line("line_again" if index == 0 else "home_again")
	if id not in [LOSS, JANUARY, OFFER]:
		return original
	for i in range(GameState.event_log.size() - 1, -1, -1):
		var row: Dictionary = GameState.event_log[i]
		if row.get("turn") != GameState.turn or row.get("event_id") != id or row.get("choice_index") != index:
			continue
		if id == OFFER:
			# Old completed saves showed the full exchange. Preserve that result.
			return offer_result(index, original, bool(row.get("offer_had_number", false)))
		if row.has("loss_fill"):
			return fill_text(row.loss_fill)
		if row.has("contact_action"):
			return line(str(row.contact_action) + "_end")
		if row.get("closed_without_loss", false):
			return line("flat_end")
		break
	if id == OFFER:
		return offer_result(index, original, FILM.shared_number())
	return original
