extends RefCounted

const WORDS := preload("res://locale/year_five_choices.json")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const WEDDING := "arc_jiyeon_wedding_gap_decision"
const OFFER := "arc_opp_jiyeon_bunyang"
const TERMS := "arc_y5_three_in_room_decision_other_actor"
const FILE := "arc_y5_room_consent_receipt_jiyeon"
const APPLY := "arc_y5_name_on_line_jiyeon"
const LAST_TABLE := "gamble_y5_last_table"
const FATHER_ECHO := "callback_gangnam_reason_father_echo"
const FATHER_CALL := "arc_pre_ending_father_call"
const APPLY_RETURN_BACKGROUND := "office"
const CONDITIONS := ["cap", "review", "copies"]


static func line(key: String, fields: Dictionary = {}) -> String:
	return str(WORDS.data[key][LocaleManager.language]).format(fields)


static func receipt(id: String, week: int) -> Dictionary:
	for i in range(GameState.event_log.size() - 1, -1, -1):
		var entry: Dictionary = GameState.event_log[i]
		if entry.get("event_id") == id and int(entry.get("turn", -1)) == week:
			return entry
	for entry: Dictionary in FLOW.snapshot().get("read_receipts", {}).get(str(week), []):
		if entry.get("event_id") == id:
			return entry
	return {}


static func condition() -> String:
	var index := int(receipt(TERMS, 219).get("choice_index", -1))
	return CONDITIONS[index] if index >= 0 and index < CONDITIONS.size() else ""


static func filed_condition() -> String:
	var filed := receipt(FILE, 220)
	if filed.has("filed_condition"):
		return str(filed.filed_condition)
	# An older save filed the common packet. Its signed condition still
	# governs what can be done at the counter.
	return condition() if int(filed.get("choice_index", -1)) == 0 else ""


static func earlier_paper() -> String:
	for id in ["arc_y4_borrowed_name_self", "arc_y4_borrowed_name_document_gap"]:
		var paper := receipt(id, 177)
		if int(paper.get("choice_index", -1)) == 1:
			return line("old_counter")
		if paper.get("contract_terms", {}).get("condition") == "direct":
			return line("old_annex")
	return ""


static func wedding_quote(choice: Dictionary) -> Dictionary:
	var cost := -int(choice.effects.money)
	var gap := maxi(0, cost - int(GameState.money))
	var product := ""
	if gap > 0:
		for kind in ["bank", "second"]:
			var ceiling := GameState.get_loan_limit(kind)
			if kind == "bank":
				ceiling = minf(ceiling, GameState._solo_bank_limit(GameState.get_credit_grade()))
			if gap + int(GameState.loans.get(kind, 0)) <= ceiling:
				product = kind
				break
	return {"cost": cost, "gap": gap, "product": product}


static func money(amount: int) -> String:
	return LocaleManager.format_whole_won(amount)


static func quoted_choice(event: Dictionary, idx: int, original: String) -> String:
	var id := str(event.get("id", ""))
	if id == FATHER_ECHO and idx == 0:
		return line("dad_write" if EventManager.father_death_is_monotonic() else "dad_tell")
	if id == WEDDING and idx == 0:
		var quote := wedding_quote(event.choices[idx])
		if quote.gap == 0:
			return line("cash_gift", {"cost": money(quote.cost)})
		return line("fund_gift", {"cost": money(quote.cost), "gap": money(quote.gap), "bank": line("lender_" + str(quote.product))})
	if id == OFFER and idx == 0:
		var opp: Dictionary = event.choices[idx].opportunity
		var stake := GameState.opportunity_stake(opp)
		return line("offer", {"stake": money(int(stake)), "loss": money(int(GameState.settle_cash(stake * float(opp.loss_ratio))))})
	if (id == FILE and idx == 0) or (id == APPLY and idx == 1):
		var term := filed_condition() if id == APPLY else condition()
		if term != "":
			return line(("file_" if id == FILE else "apply_") + term)
	return original


static func description(id: String, original: String) -> String:
	if id == FATHER_ECHO:
		if GameState.get_total_asset_value() >= GameState.GANGNAM_TARGET:
			return line("dad_goal_met")
		return line("dad_goal_past" if GameState.peak_asset >= GameState.GANGNAM_TARGET else "dad_goal_open")
	if id == "gamble_y5_last_table" and preload("res://systems/GambleSettlement.gd").casino_rounds(GameState.flags) >= 2:
		return line("casino_return")
	if id == WEDDING:
		var event: Dictionary = DataRegistry.find_event(id)
		var quote := wedding_quote(event.choices[0])
		if quote.gap > 0 and quote.product == "":
			return original + "\n\n" + line("unfunded", {"cost": money(quote.cost), "gap": money(quote.gap)})
	if id != FILE and id != APPLY:
		return original
	var term := filed_condition() if id == APPLY else condition()
	if term == "":
		return original
	var text := line(("desk_" if id == FILE else "window_") + term)
	if id == APPLY and not receipt(FILE, 220).has("filed_condition"):
		text = line("old_window_" + term)
	var old := earlier_paper() if id == FILE else ""
	return text if old.is_empty() else text + "\n\n" + old


static func result(id: String, idx: int, original: String) -> String:
	if id == FATHER_ECHO and idx == 0:
		return line("dad_notebook" if EventManager.father_death_is_monotonic() else "dad_phone")
	if idx == 0 and id in [WEDDING, OFFER]:
		var paid: Dictionary = receipt(id, GameState.turn).get("year_five_payment", {})
		if not paid.is_empty():
			return payment_text(id, original, paid)
	if (id == FILE and idx == 0) or (id == APPLY and idx == 1):
		var term := filed_condition() if id == APPLY else condition()
		if term != "":
			return line(("filed_" if id == FILE else "applied_") + term)
	return original


static func payment_text(id: String, original: String, paid: Dictionary) -> String:
	if id == WEDDING:
		var fields := {"cost": money(paid.cost), "cash": money(paid.cash)}
		if int(paid.gap) > 0:
			fields["gap"] = money(paid.gap)
			fields["bank"] = line("lender_" + str(paid.product))
			return line("gift_debt", fields) + wedding_aftermath(original)
		return line("gift_paid", fields) + wedding_aftermath(original)
	return line("gain" if paid.delta >= 0 else "loss", {"delta": money(absi(int(paid.delta))), "cash": money(paid.cash)}) + "\n\n" + original


static func wedding_aftermath(original: String) -> String:
	var pages := original.split("\n\n", false)
	return "\n\n" + "\n\n".join(pages.slice(1)) if pages.size() > 1 else ""


static func jiyeon_status() -> String:
	# Resolve changes in the order the player witnessed them, including chains
	# within one week. Saying goodbye at a station need not end a relationship.
	for i in range(GameState.event_log.size() - 1, -1, -1):
		var e: Dictionary = GameState.event_log[i]
		var idx := int(e.get("choice_index", -1))
		match str(e.get("event_id", "")):
			"arc_jiyeon_verdict_decision":
				if idx in [0, 1, 2]:
					return "left" if idx == 1 else "together"
			"arc_jiyeon_wedding_gap_decision", "arc_jiyeon_wedding_night_choice":
				return "together"
			"arc_jiyeon_year5_return", "arc_jiyeon_y5_feelings":
				if idx == 0:
					return "together"
			"arc_jiyeon_year4_seoul":
				if idx in [0, 1]:
					return "apart" if idx == 1 else "together"
			"arc_jiyeon_year4_seoul_daeun":
				if idx == 0:
					return "apart"
	# Legacy saves without structured choice receipts retain the later wedding
	# and verdict flags. A fourth-year separation precedes a fifth-year return.
	if GameState.flags.get("jiyeon_left", false):
		return "left"
	if GameState.flags.get("arc_jiyeon_wedding_gap_seen", false) or GameState.flags.get("jiyeon_romance_started", false):
		return "together"
	if GameState.flags.get("jiyeon_beautifully_apart", false) or GameState.flags.get("jiyeon_respectfully_distanced", false):
		return "apart"
	return ""


static func final_message() -> String:
	var idx := int(receipt("arc_final_week", 240).get("choice_index", -1))
	return line(["meal", "sorry", "eight"][idx]) if idx >= 0 and idx < 3 else ""
