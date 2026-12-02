extends RefCounted
## GD-P25-R3, a single non-tradable home registered entirely to Minjun.
## Funding receipts use whole won. The seller's deposit is held against
## the balance and cannot be spent again.

const DOCUMENT := "GD-P25-R3"
const PRICE := 2_580_000_000
const DEPOSIT := 258_000_000
const BALANCE := PRICE - DEPOSIT
const APPRAISAL := 3_300_000_000

static func deposit_plan(cash: int, bridge_room: int, bank_room: int) -> Dictionary:
	if cash < 0:
		return {}
	var cash_used := mini(cash, DEPOSIT)
	var bridge_used := mini(maxi(bridge_room, 0), DEPOSIT - cash_used)
	var bank_used := DEPOSIT - cash_used - bridge_used
	if bank_used > maxi(bank_room, 0):
		return {}
	return {"cash": cash_used, "bridge": bridge_used, "bank": bank_used}


static func closing_plan(cash: int, mortgage_room: int) -> Dictionary:
	var cash_used := mini(maxi(cash, 0), BALANCE)
	var mortgage_used := BALANCE - cash_used
	if cash < 0 or mortgage_used > maxi(mortgage_room, 0):
		return {"status": "forfeited", "cash": 0, "mortgage": 0}
	return {"status": "registered", "cash": cash_used, "mortgage": mortgage_used}


static func signature_id(filing: String, outcome: String) -> String:
	var story: Dictionary = preload("res://content/meta/r3_story.json").data
	if not story.signature.has(filing):
		return ""
	if outcome == "forfeited":
		return str(story.forfeited)
	return str(story.signature[filing]) if outcome == "registered" else ""


static func asset_value(receipt: Dictionary) -> int:
	match receipt.get("status", ""):
		"deposit_paid": return DEPOSIT
		"registered": return APPRAISAL
	return 0


static func _whole_won(value: Variant, cap: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var won := float(value)
	return is_finite(won) and won >= 0.0 and won <= float(cap) and won == floor(won)


static func _valid_tender(raw: Variant, required: Array, total: int) -> bool:
	if not raw is Dictionary or raw.size() != required.size():
		return false
	var paid := 0
	for key in required:
		if not _whole_won(raw.get(key), total):
			return false
		paid += int(raw[key])
	return paid == total


static func _has_applied(history: Variant, event_id: String, week: int, choice: int) -> bool:
	if not history is Array:
		return false
	for receipt in history:
		if receipt is Dictionary and receipt.get("event_id") == event_id and receipt.get("turn") == week and receipt.get("choice_index") == choice:
			return true
	return false


## A corrupt ledger cannot grant a home, re-open a debit, or inherit the
## previous in-memory run. Unknown legacy saves have no R3 transaction.
static func from_save(raw: Variant, week: Variant, history: Variant) -> Dictionary:
	if raw is Dictionary and raw.is_empty():
		return {}
	var invalid := {"status": "invalid"}
	if not raw is Dictionary or raw.size() != 6 or raw.get("document_id") != DOCUMENT:
		return invalid
	if raw.get("filing") not in ["self", "jiyeon"] or not raw.get("event_id") is String or raw["event_id"].is_empty():
		return invalid
	var original: Dictionary = DataRegistry.find_event(raw.event_id)
	if original.get("r3_filing") != raw.filing or not _has_applied(history, raw.event_id, 235, 0):
		return invalid
	if not (week is int or week is float) or not is_finite(float(week)) or week < 235:
		return invalid
	if not _valid_tender(raw.get("deposit"), ["cash", "bridge", "bank"], DEPOSIT):
		return invalid
	match raw.get("status"):
		"deposit_paid":
			if raw.get("closing") != {}:
				return invalid
		"registered", "forfeited":
			if not raw.get("closing") is Dictionary:
				return invalid
			var closing: Dictionary = raw.closing.duplicate()
			if not closing.get("event_id") is String or closing.event_id.is_empty() or not _whole_won(closing.get("choice_index"), 2):
				return invalid
			if week < 240 or closing.event_id != signature_id(raw.filing, raw.status) \
					or not _has_applied(history, closing.event_id, 240, int(closing.choice_index)):
				return invalid
			closing.erase("event_id")
			closing.erase("choice_index")
			var owed := BALANCE if raw.status == "registered" else 0
			if not _valid_tender(closing, ["cash", "mortgage"], owed):
				return invalid
		_:
			return invalid
	return raw.duplicate(true)
