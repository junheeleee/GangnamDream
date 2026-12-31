extends RefCounted

const VISITS := preload("res://systems/StoryVisits.gd")
const WORDS := preload("res://locale/year_four_choices.json")
const BOTTOM := ["gambling_rock_bottom", "gambling_rock_bottom_father_passed"]
const HOSPITAL_BILL := 487_300
const CONTRACT := "arc_y4_borrowed_name_self"
const FATHER_FINAL_PRESENT := "arc_y4_father_final_contact_present"
const SEOUL := "arc_y4_borrowed_name_jiyeon"
const SEOUL_GAP := "arc_y4_borrowed_name_jiyeon_document_gap"
const DOCUMENT_GAP := "arc_y4_borrowed_name_document_gap"
const COUNTER_PRINCIPAL := 90_000_000
const LOSS_CAP := 20_000_000
const STANDALONE := 110_000_000


# The payment rule belongs to the bill, independently of who is on the call.
# Older saved events may only have their original ID, without tags.
static func is_hospital_bill(event: Dictionary) -> bool:
	return "bill_night" in event.get("tags", []) \
		or event.get("id", "") in ["arc_y4_bill_night", "arc_y4_bill_night_unattached", "arc_y4_bill_night_jiyeon"]


# A missed promise still requires a late trip, with or without Jiyeon.
# Read the original dinner condition without mutating either authored choice.
static func dinner_requirement(choice: Dictionary) -> Dictionary:
	var marks: Variant = choice.get("flags", [])
	if marks is Array and "arc_y4_family_partner_jiyeon" in marks \
			and ("arc_y4_family_attended_together" in marks or "arc_y4_family_attended_alone" in marks) \
			and GameState.flags.get("arc_y4_three_promises_missed_father", false):
		return DataRegistry.find_event("arc_y4_family_table_missed").choices[0]
	return choice


static func line(key: String) -> String:
	return str(WORDS.data[key][LocaleManager.language])


static func stake(choice: Dictionary) -> int:
	return mini(maxi(0, int(GameState.money)), absi(int(choice.get("effects", {}).get("money", 0))))


static func opening(event: Dictionary, original: String) -> String:
	if event.get("id") not in BOTTOM:
		return original
	var cash := int(GameState.money)
	var first := line("empty") if cash == 0 else line("account") % LocaleManager.format_whole_won(cash)
	if GameState.get_loan_total() > 0:
		first += " " + line("loan") % LocaleManager.format_whole_won(int(GameState.get_loan_total()))
	# Keep the selected character/route's final contact and its physical reaction.
	var pages := original.split("\n\n")
	return "\n\n".join(PackedStringArray([first]) + pages.slice(2))


static func negotiation() -> String:
	if GameState.flags.get("sangchul_used_fully", false) and GameState.flags.get("used_sangchul_network_after", false) \
			and not VISITS.any_flag(VISITS.SANGCHUL_CLOSED):
		return "network"
	for entry in GameState.event_log:
		if entry.get("event_id") == "arc_y3_cost_of_knowing" and int(entry.get("choice_index", -1)) == 3:
			return "direct"
	var state := preload("res://systems/FullStoryFlow.gd").snapshot()
	for entry in state.get("read_receipts", {}).get("133", []):
		if entry.get("event_id") == "arc_y3_cost_of_knowing" and int(entry.get("choice_index", -1)) == 3:
			return "direct"
	return ""


static func contract_text(key: String, terms_used: Dictionary) -> String:
	var amounts := {}
	if terms_used.stage == "filed":
		amounts["principal"] = LocaleManager.format_whole_won(terms_used.principal)
		amounts["cap"] = LocaleManager.format_whole_won(terms_used.loss_cap)
		if key == "filed_gap":
			# Both the story view and the log resolve names after amounts.
			# User input must never be read as part of the receipt template.
			amounts["applicant"] = "{name}"
	else:
		amounts["solo"] = LocaleManager.format_whole_won(terms_used.principal)
	return line(key).format(amounts)


# The second answer in Seoul gives Jiyeon a review copy, not an application.
# Keep the historical stage indices for the earlier solo receipts.
static func contract_index(id: String, idx: int) -> int:
	if id == CONTRACT and idx in [0, 1]: return idx
	if id == DOCUMENT_GAP and idx == 1: return 1
	if id not in [SEOUL, SEOUL_GAP]: return -1
	var answers: Array = DataRegistry.find_event(id).get("choices", [])
	if idx < 0 or idx >= answers.size(): return -1
	var flags: Array = answers[idx].get("flags", [])
	if "arc_y4_borrowed_name_own_name_counteroffer" in flags: return 1
	if "arc_y4_borrowed_name_reduced_to_self" in flags: return 0
	return -1


static func has_contract_terms(id: String, idx: int) -> bool:
	return contract_index(id, idx) >= 0


static func choice_text(event: Dictionary, idx: int, original: String) -> String:
	if event.has("three_paths"): return original
	if event.get("id") in BOTTOM and idx == 2:
		return line("stake") % LocaleManager.format_whole_won(stake(event.choices[idx]))
	if event.get("id") in [SEOUL, SEOUL_GAP]: return original
	if has_contract_terms(str(event.get("id", "")), idx):
		if idx == 1:
			return contract_text("counter_gap" if event.id == DOCUMENT_GAP else "counter", terms(idx))
		if idx == 0:
			var offer := terms(idx)
			if not str(offer.condition).is_empty():
				return contract_text(offer.condition, offer)
	return original


static func wager_result(amount: int, remaining: int) -> String:
	var receipt := line("lost") % [LocaleManager.format_whole_won(amount), LocaleManager.format_whole_won(remaining)]
	return receipt + "\n\n" + line("spent" if remaining == 0 else "again")


static func terms(idx: int) -> Dictionary:
	if idx == 1:
		return {"principal": COUNTER_PRINCIPAL, "loss_cap": LOSS_CAP, "owner": "self", "stage": "filed"}
	return {"principal": STANDALONE, "owner": "self", "stage": "quote", "condition": negotiation()}


static func result(id: String, idx: int, original: String) -> String:
	var contract := has_contract_terms(id, idx)
	if not contract and id not in BOTTOM:
		return original
	if not GameState.event_log.is_empty():
		var entry: Dictionary = GameState.event_log.back()
		if entry.get("turn") == GameState.turn and entry.get("event_id") == id and entry.get("choice_index") == idx:
			if contract:
				# An already-issued quote in an older save has no negotiated annex.
				if entry.has("contract_terms"):
					return contract_result(id, original, entry.contract_terms)
				if id == DOCUMENT_GAP:
					return contract_result(id, original, terms(idx))
				return original
			var wager: Dictionary = entry.get("wager", {})
			if not wager.is_empty():
				return wager_result(int(wager.stake), int(wager.remaining))
			if id in BOTTOM and idx == 2 and entry.has("choice_cash"):
				return wager_result(int(-entry.choice_cash), int(GameState.money))
	if contract:
		return contract_result(id, original, terms(idx))
	return original


static func contract_result(id: String, original: String, offer: Dictionary) -> String:
	if id in [SEOUL, SEOUL_GAP]: return original
	if id == DOCUMENT_GAP:
		return contract_text("filed_gap", offer)
	if offer.stage == "filed":
		return contract_text("filed", offer)
	var route := str(offer.condition)
	if not route.is_empty():
		return contract_text(route + "_result", offer)
	return original


static func held_at_scene(id: String, result: bool, idx: int, page: int) -> bool:
	if id == CONTRACT:
		# After withdrawing, the second result paragraph is already in the corridor.
		return not (result and idx == 2 and page >= 1)
	if id in ["arc_y4_borrowed_name", SEOUL, SEOUL_GAP]:
		return true
	if id.begins_with("arc_y4_body_witness"):
		# The call/door is dismissed on the first result page; the next is at home alone.
		return not (result and page >= 1 and idx in [1, 2])
	if id.begins_with("arc_y4_bill_night"):
		return true
	if id == "arc_y4_father_crisis_contact":
		return not (result and idx == 2 and page >= 1)
	return id in ["arc_y4_father_final_contact_present", "arc_y4_father_final_contact_called"]
