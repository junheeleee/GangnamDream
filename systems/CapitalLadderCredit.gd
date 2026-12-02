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
	var signed := applied_read(reads, str(spec["introduction_event"]), int(spec["introduction_week"]), int(spec["introduction_choice"]))
	return int(spec["limit_won"]) if not signed.is_empty() else 0


static func is_execution_choice(spec: Dictionary, event_id: String, choice: int, week: int) -> bool:
	return week == int(spec["execution_week"]) and choice == int(spec["execution_choice"]) \
		and event_id in spec["execution_events"]


static func bridge_accepted(spec: Dictionary, event_id: String, proof: Dictionary, week: int) -> bool:
	return proof.get("event_id") == event_id and proof.get("turn") == week \
		and proof.get("choice_index") == spec["execution_choice"] \
		and proof.get("document_id") == spec["execution_document"] \
		and proof.get("receipt_id") == spec["acceptance_receipt"] \
		and is_execution_choice(spec, event_id, int(spec["execution_choice"]), week)


static func applied_read(entries: Array, event_id: String, week: int, choice: int) -> Dictionary:
	for entry in entries:
		if not entry is Dictionary or entry.get("event_id") != event_id \
				or entry.get("turn") != week or entry.get("choice_index") != choice \
				or entry.get("expression", true) != false:
			continue
		var actual: Variant = entry.get("applied_tuple")
		var sequence: Variant = entry.get("applied_sequence")
		if not actual is Dictionary or not (sequence is int or sequence is float) \
				or not is_finite(float(sequence)) or sequence != floorf(float(sequence)) or sequence <= 0:
			continue
		if actual.get("turn") == week and actual.get("event_id") == event_id \
				and actual.get("choice_index") == choice:
			return entry
	return {}


static func signed_terms(spec: Dictionary, receipt: Dictionary, week: int, flags: Dictionary = {}) -> Dictionary:
	if spec.get("event") == null or receipt.get("event_id") != spec["event"]:
		return {}
	for closure in spec.get("separation_flags", []):
		if flags.get(closure, false):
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
	if spec.get("ledger") == "full_story_read":
		if applied_read([receipt], str(spec["event"]), int(spec["week"]), int(spec["choice"])).is_empty():
			return {}
		return {"actor": spec["actor"], "income": int(income), "limit": int(spec["joint_limit_won"])}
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
