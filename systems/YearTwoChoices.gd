extends RefCounted

const PORTFOLIO_MATH := preload("res://systems/BranchBeats.gd")

const WORDS := preload("res://locale/year_two_choices.json")
const FILM := preload("res://systems/YearOneFilm.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const HOLD := "arc_daeun_03_fork_hold_receipt"
const RELEASE := "arc_daeun_03_fork_release_receipt"
const DINNER_DATE := "arc_daeun_03b_date"
const OFFER := "arc_jiyeon_03_offer"
const TWENTY_SIGNAL := "arc_y2_twenty_signal"
const LOSS := "arc_invest_first_loss"
const JANUARY := "arc_year_one_mark"
const DINNER := "arc_sangchul_human"
const TABLE := "arc_y1_jiyeon_last_table"
const BUDGET := 200000

const FEE_STEPS := ["arc_y2_fee_invoice", "arc_y2_fee_price", "arc_y2_fee_dinner",
	"arc_y2_fee_taxi", "arc_y2_fee_call"]


# The budget is checked again when an answer is committed, including after a reload.
static func twenty_available(event: Dictionary, option: Dictionary) -> bool:
	var id: String = event.id
	if VISITS.when(id) > 0 or event.choices.find(option) < 0:
		return false
	var conditions: Dictionary = option.get("conditions", {})
	# Prices are whole won. A fractional balance below the refund must still
	# leave the apology available, even after selling an investment.
	if conditions.has("max_money"):
		if floori(GameState.money) > int(conditions.max_money):
			return false
	elif not EventManager._check_conditions(conditions):
		return false
	match id:
		TWENTY_SIGNAL:
			return not GameState.flags.get("arc_jiyeon_crash_seen", false)
		"arc_y2_twenty_bus":
			return (GameState.turn == 74 and VISITS.chose("arc_y2_twenty_receipt") == 1
				and GameState.flags.get("twenty_bicycle_fixed", false)
				and GameState.flags.get("twenty_inflated", false)
				and not VISITS.any_flag(["twenty_closed", "twenty_medical", "arc_jiyeon_store_seen"]))
	# Require the actual path, not just another choice made that week.
	if GameState.event_log.is_empty():
		return false
	var last: Dictionary = GameState.event_log.back()
	if last.get("turn") != GameState.turn or not str(last.get("event_id","")).begins_with("arc_y2_twenty_"):
		return false
	var previous: Dictionary = DataRegistry.find_event(last.event_id)
	var index := int(last.get("choice_index", -1))
	return index >= 0 and index < previous.get("choices", []).size() and previous.choices[index].get("follow_up_event") == id


static func fee_choice_available(event: Dictionary, option: Dictionary) -> bool:
	var step := FEE_STEPS.find(event.id)
	var index: int = event.choices.find(option)
	if step < 0 or index < 0:
		return false
	if event.id == "arc_y2_fee_dinner":
		match index:
			0:
				return VISITS.channel("hyunsu", GameState.turn) == "local"
			1:
				# Before dating, the free-time partner menu is still locked.
				# Only the shared meal (not exchanging names) earns this call.
				return GameState.flags.get("ep4_lunch", false) and not VISITS.daeun_ended() \
					and not VISITS.hometown(GameState.turn) \
					and GameState.cast.get("daeun", {}).get("stage", "") not in ["uncertain", "wary", "distant"]
	if event.id == "arc_y2_fee_call" and index == 0:
		return GameState.money >= 500000 and VISITS.channel("father", GameState.turn) == "phone"
	return true


static func fee_can_commit(id: String) -> bool:
	var step := FEE_STEPS.find(id)
	if step < 0 or VISITS.when(id) > 0:
		return false
	if step == 0:
		return not GameState.flags.get("y2_fee_invoice_seen", false)
	return VISITS.when(FEE_STEPS[step - 1]) == GameState.turn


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

# The two branches share a seen flag. Only an actual choice identifies the promise.
static func _remember(id: String) -> int:
	var choice: Variant = FILM.choice_receipt(id).get("choice_index")
	return int(choice) if choice is int or choice is float else VISITS.chose(id)

static func _daeun_evening(source: String) -> String:
	var parts := source.split("\n\n")
	if parts.size() != 5 or GameState.flags.get("daeun_let_her_go", false) or _remember(RELEASE) >= 0:
		return source
	var saturday := _remember(HOLD)
	if saturday in [0, 1]:
		parts[1] = line("daeun_saturday_room" if saturday == 0 else "daeun_saturday_bus")
	var previous := _remember(FILM.DAEUN_REGULAR)
	if previous in [0, 1]:
		parts[2] = line("daeun_supper" if previous == 0 else "daeun_walk")
	return "\n\n".join(parts)

static func opening(id: String, source: String) -> String:
	match id:
		DINNER_DATE:
			return _daeun_evening(source)
		"arc_daeun_ghost":
			var farewell := _remember(RELEASE)
			if farewell in [0, 1] and not GameState.flags.get("daeun_chose_her", false) and _remember(HOLD) < 0:
				var parts := source.split("\n\n")
				if parts.size() == 4:
					parts.insert(3, line("daeun_left_seoul" if farewell == 0 else "daeun_left_first"))
					return "\n\n".join(parts)
		"arc_daeun_04_morning":
			# An old save can have the text without the preceding dinner.
			if _remember(DINNER_DATE) not in [0, 1]:
				var parts := source.split("\n\n")
				if parts.size() == 4:
					return "\n\n".join(parts.slice(2))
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
