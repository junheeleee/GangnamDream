extends RefCounted
## The phone and the walk are reversible. Only the final answer commits the
## original event, at the original choice index, even when the amount varies.

const LINES := preload("res://locale/first_locker.json")
const OFFER := "arc_temptation_01"
const BANK := "arc_temptation_fallout"
const SHIFT := "arc_temptation_clean"
const TRACE := "callback_escaped_dirty_trace"
const LOCKERS := "subway_station_coin_lockers"
const COUNTER := "bank_service_counter_rainy_day"
const DOCK := "warehouse_inventory_night"
const ORIGINAL := 1500000
const LIMIT := 2000000


static func line(key: String) -> String:
	return LINES.data[key][LocaleManager.language]


static func won(amount: int) -> String:
	return preload("res://systems/LifeDecisions.gd").won(amount)


static func receipt(id: String) -> Dictionary:
	var week := 4 if id == OFFER else 8
	for row in GameState.event_log:
		if row.get("event_id") == id and row.get("turn") == week:
			return row
	return {}


# The choice is shown before settlement. A restored page must use the
# receipt, even if the fee itself took the balance below two million.
static func lawyer_short(cash: float) -> bool:
	return cash < LIMIT


static func lawyer_result(original: String) -> String:
	for i in range(GameState.event_log.size() - 1, -1, -1):
		var row: Dictionary = GameState.event_log[i]
		if row.get("event_id") == TRACE and row.get("turn") == GameState.turn:
			return line("lawyer_short") if row.get("lawyer_short", false) else original
	return line("lawyer_short") if lawyer_short(GameState.money) else original


static func turned_back() -> bool:
	var row := receipt(OFFER)
	return row.get("locker_step") == "station" and row.get("choice_index") == 0


static func returned() -> int:
	var row := receipt(BANK)
	if row.get("locker_step") == "signed" and row.get("choice_index") == 0:
		return clampi(-int(row.get("choice_cash", 0)), 0, LIMIT)
	return ORIGINAL


static func amounts(balance: int, rent: int) -> Array[Dictionary]:
	var available := clampi(balance, 0, LIMIT)
	var options: Array[Dictionary] = []
	if available == 0:
		return [{"amount": 0, "label": "empty"}]
	var reserved := clampi(balance - maxi(0, rent), 0, available)
	# A payment equal to the old default belongs in the first slot only once.
	if available > ORIGINAL:
		options.append({"amount": ORIGINAL, "label": "rent" if reserved == ORIGINAL else "part"})
	options.append({"amount": available, "label": "all" if available == LIMIT else "rest"})
	if reserved > 0 and reserved < available and reserved != ORIGINAL:
		options.append({"amount": reserved, "label": "rent"})
	return options


static func _question(key: String) -> Dictionary:
	return {"text": line(key), "choice_kind": "expression", "locker_prompt": true}


static func _refund(base: Dictionary, option: Dictionary) -> Dictionary:
	var choice := base.duplicate(true)
	var amount: int = option.amount
	var vars := {"paid": won(amount)}
	choice.text = line(option.label).format(vars)
	choice.result_text = line("zero" if amount == 0 else "paid").format(vars)
	if option.label in ["all", "rest", "rent"]:
		var lines: PackedStringArray = choice.result_text.split("\n\n", true, 1)
		lines[0] += "\n" + line("pay_" + str(option.label))
		choice.result_text = "\n\n".join(lines)
	choice.effects.money = -amount
	choice.locker_amount = amount
	return choice


static func _stage(source: Dictionary, step: String, reply: int, payment := -1, label := "") -> Dictionary:
	var event := source.duplicate(true)
	event.locker_step = step
	event.locker_reply = reply
	var options: Array = event.choices
	if event.id == OFFER:
		event.title = line("title")
		event.timed = step == "message"
		match step:
			"message":
				event.description = line("offer")
				event.choices = [_question("ask"), _question("wait")]
			"room", "station":
				var left := step == "station"
				event.description = line("station") if left else line("answer" if reply == 0 else "glow") + "\n\n" + line("envelope")
				options[0].text = line("take" if left else "block")
				options[0].result_text = line("late" if left else "early") + "\n\n" + line("gloves")
				if left:
					event.background = LOCKERS
					options[1].text = line("give")
					options[1].result_text = line("forty")
				else:
					options[1] = _question("go")
		return event

	event.description = line("bank")
	event.paragraph_backgrounds = ["street_rainy", "street_rainy", "street_rainy", "street_rainy", COUNTER]
	options[1].text = line("three")
	options[1].result_text = line("more")
	if step == "bank":
		options[0] = _question("sign")
		return event
	event.erase("paragraph_backgrounds")
	event.background = COUNTER
	var cash := maxi(0, floori(GameState.money))
	var rent := maxi(0, int(GameState.get_housing_expense()))
	event.description = line("amount").format({"cash": won(cash), "rent": won(rent)})
	if step == "signed":
		options[0] = _refund(options[0], {"amount": payment, "label": label})
		event.locker_label = label
	else:
		var offers: Array = []
		for option in amounts(cash, rent):
			var choice := _refund(options[0], option)
			choice.locker_label = option.label
			offers.append(choice)
		offers.append(_question("back"))
		event.choices = offers
	return event


static func resolve(source: Dictionary, context: Dictionary, result: bool) -> Dictionary:
	var id: String = source.get("id", "")
	if id == SHIFT and receipt(OFFER).has("locker_step"):
		var shift := source.duplicate(true)
		shift.description = line("again")
		return shift
	if id == TRACE and receipt(BANK).get("locker_step") == "signed":
		var trace := source.duplicate(true)
		var original: String = trace.choices[0].result_text
		var first := line("june_empty") if returned() == 0 else line("june").format({"paid": won(returned())})
		trace.choices[0].result_text = first + (original.substr(original.find("\n")) if "\n" in original else "")
		return trace
	if not ((id == OFFER and GameState.turn == 4) or (id == BANK and GameState.turn == 8)):
		return source
	var step := "message" if id == OFFER else "bank"
	var reply := -1
	if result:
		# Never infer a payment from today's wallet on resume or language switch.
		var row := receipt(id)
		if not row.has("locker_step"):
			return source
		return _stage(source, str(row.locker_step), int(row.get("locker_reply", -1)),
				returned(), str(row.get("locker_label", "")))
	if context.get("event_id", context.get("id")) == id:
		step = str(context.get("locker_step", ""))
		reply = int(context.get("locker_reply", -1))
		if (id == OFFER and step not in ["message", "room", "station"]) or (id == BANK and step not in ["bank", "amount"]):
			return source # A player already reading the old question keeps it.
	return _stage(source, step, reply)


static func next_step(event: Dictionary, index: int) -> Dictionary:
	var step: String = event.locker_step
	var reply: int = event.locker_reply
	match step:
		"message":
			step = "room"
			reply = index
		"room":
			if index == 0: return {}
			step = "station"
		"bank":
			if index == 1: return {}
			step = "amount"
		"amount":
			var choice: Dictionary = event.choices[index]
			if choice.has("locker_amount"):
				var amount: int = choice.locker_amount
				if amount <= maxi(0, floori(GameState.money)):
					return _stage(DataRegistry.find_event(BANK), "signed", -1, amount, choice.locker_label)
			else:
				step = "bank"
		_:
			return {}
	return _stage(DataRegistry.find_event(event.id), step, reply)


static func cash_text(text: String, amount: int) -> String:
	# The old fixed-amount prose is still correct for pre-update saves.
	var marker: String = {"ko":"150만원", "en":"1.5 million won", "ja":"１５０万ウォン",
		"zh-CN":"150万韩元", "zh-TW":"150萬韓元"}[LocaleManager.language]
	return text.replace(marker, won(amount))


static func payment_note() -> String:
	var amount := returned()
	if amount == 0:
		return line("date")
	if amount == LIMIT:
		return line("cleared")
	return line("settled").format({"paid": won(amount), "left": won(LIMIT - amount)})


static func reconcile(event: Dictionary) -> void:
	var amount := returned()
	if amount == ORIGINAL:
		return
	if amount == 0:
		var parts: PackedStringArray = event.description.split("\n\n")
		parts[2] = line("form")
		event.description = "\n\n".join(parts)
		event.choices[0].result_text = line("no_cash") + "\n\n" + event.choices[0].result_text.split("\n\n", true, 1)[1]
	else:
		event.description = cash_text(event.description, amount)
	var response: String = event.choices[0].result_text
	event.choices[0].result_text = response.left(response.rfind("\n\n") + 2) + payment_note()
