extends RefCounted
## E5 third-rung credit. A forwarded offer and a signed obligation are separate receipts.

const DATA_PATH := "res://content/meta/capital_credit_providers.json"
static var _data: Dictionary = {}


static func providers() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


static func bridge_offer(spec: Dictionary, reads: Variant, offer: Dictionary) -> int:
	if not reads is Array or offer.get("event_id") != spec.get("offer_event"):
		return 0
	var documents: Array = []
	for receipt in offer.get("receipts", []):
		documents.append_array(receipt.get("document_ids", []))
	if not documents.has(spec.get("offer_document")):
		return 0
	for entry in reads:
		if entry is Dictionary and entry.get("event_id") == spec.get("introduction_event") \
				and entry.get("choice_index") == spec.get("introduction_choice"):
			return int(spec["limit_won"])
	return 0


static func bridge_accepted(spec: Dictionary, offer: Dictionary) -> bool:
	if not spec.get("acceptance_receipt") is String or str(spec["acceptance_receipt"]).is_empty():
		return false
	for receipt in offer.get("receipts", []):
		if receipt.get("receipt_id") == spec["acceptance_receipt"]:
			return true
	return false


static func signed_terms(spec: Dictionary, receipt: Dictionary, week: int) -> Dictionary:
	if spec.get("event") == null or receipt.get("event_id") != spec["event"]:
		return {}
	for field in ["joint_limit_won", "valid_through_week"]:
		var number: Variant = spec.get(field)
		if not (number is int or number is float) or not is_finite(float(number)) \
				or float(number) <= 0 or float(number) != floorf(float(number)):
			return {}
	var income: Variant = spec.get("monthly_income_won")
	if income == null:
		income = 0
	if not (income is int or income is float) or not is_finite(float(income)) \
			or float(income) < 0 or float(income) != floorf(float(income)):
		return {}
	if week < int(receipt.get("turn", 241)) or week > int(spec["valid_through_week"]):
		return {}
	var actors: Dictionary = receipt.get("actor_bindings", receipt.get("actors", {}))
	if actors.get("consenter", actors.get("protected_person")) != spec.get("actor"):
		return {}
	var confirmed: bool = spec.get("receipt") in receipt.get("receipt_ids", []) \
		and spec.get("document") in receipt.get("document_ids", [])
	for proof in receipt.get("receipts", []):
		if proof.get("receipt_id") == spec.get("receipt") and spec.get("document") in proof.get("document_ids", []):
			confirmed = true
	if confirmed:
		return {"actor": spec["actor"], "income": int(income), "limit": int(spec["joint_limit_won"])}
	return {}
