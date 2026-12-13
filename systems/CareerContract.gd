extends RefCounted

const STORY = preload("res://content/meta/career_contract_story.json")
const ALLOWANCE := 450_000
const EARLY_EXIT_FEE := 6_000_000
const TERM_WEEKS := 12 * 4
const STAGES := ["offer", "execution", "countdown"]
const ENDING_KEYS := ["career_evening_company", "career_evening_soup", "career_evening_home"]


static func owns(id: String) -> bool:
	var spec: Dictionary = STORY.data
	return id in [spec.offer, spec.execution, spec.countdown]


# Retail full-story weeks close before the ambient draw. Give its existing
# appointment sources one quiet slot before the offer, under their own gates.
static func corporate() -> bool:
	return GameState.current_job.get("id", "") in ["office", "job_03", "job_06", "job_07", "job_08", "job_15"]


static func quiet_week_source() -> String:
	var week := int(GameState.turn)
	if week < 195 or week >= STORY.data.offer_week or not GameState._full_story_run() or not corporate():
		return ""
	if not GameState.chapter5_causal_entry_snapshot().is_empty() or not GameState.r3_property_settlement.is_empty():
		return ""
	if founder_has_priority(GameState.flags):
		return ""
	var sources := ["orthodox_promotion_mirror", "amb_headhunter_00"]
	for row in GameState.event_log:
		if row.get("event_id") in sources:
			return ""
	for id: String in sources:
		var event: Dictionary = DataRegistry.find_event(id)
		if not event.is_empty() and EventManager._check_conditions(event.get("conditions", {})):
			return id
	return ""


static func founder_has_priority(flags: Dictionary) -> bool:
	return flags.get("startup_founded", false) and flags.get("startup_growing", false) and not flags.get("startup_exit", false)


static func qualified(history: Array, flags: Dictionary) -> bool:
	if founder_has_priority(flags):
		return false
	for row in history:
		if not row is Dictionary or row.get("turn", INF) > STORY.data.offer_week:
			continue
		match row.get("event_id"):
			"orthodox_promotion_mirror":
				if row.get("choice_index") == 0 or row.get("choice_index") == 1:
					return true
			"amb_headhunter_00":
				if row.get("choice_index") == 0:
					return true
	return false


static func next_event(week: int, receipts: Dictionary, flags: Dictionary, history: Array, employed: bool) -> String:
	var spec: Dictionary = STORY.data
	if not employed or receipts.has(str(week)):
		return ""
	if week == spec.offer_week and corporate() and qualified(history, flags):
		return spec.offer
	if not receipts.has(str(int(spec.offer_week))) or int(flags.get("job_started_turn", 0)) > spec.offer_week:
		return ""
	if week == spec.execution_week:
		return spec.execution
	if week == spec.countdown_week and accepted(receipts):
		return spec.countdown
	return ""


static func accepted(receipts: Dictionary) -> bool:
	return receipts.get(str(int(STORY.data.execution_week)), {}).get("choice_index") == 0


static func exit_fee(week: int, job: Dictionary) -> int:
	var start := int(job.get("career_contract_start", -1))
	return EARLY_EXIT_FEE if start >= 0 and week >= start and week < start + TERM_WEEKS else 0


static func ending_key(ending_id: String, receipts: Dictionary) -> String:
	if ending_id not in ["stable_success", "ordinary_life"]:
		return ""
	var result: Dictionary = receipts.get(str(int(STORY.data.countdown_week)), {})
	return ENDING_KEYS[int(result.choice_index)] if not result.is_empty() else ""


# Read only the committed prefix, in the order actually applied. A legacy log
# without a contract receipt never creates a retroactive appointment or salary.
static func from_save(raw: Variant, history: Array, week: int) -> Dictionary:
	var restored := {}
	if not raw is Dictionary:
		return restored
	var cursor := 0
	for stage in STAGES:
		var due := int(STORY.data[stage + "_week"])
		var receipt: Variant = raw.get(str(due))
		if week < due or not receipt is Dictionary or receipt.get("event_id") != STORY.data[stage]:
			break
		var index: Variant = receipt.get("choice_index")
		if typeof(index) not in [TYPE_INT, TYPE_FLOAT] or (index != 0 and index != 1 and index != 2):
			break
		if stage == "countdown" and not accepted(restored):
			break
		while cursor < history.size():
			var row: Variant = history[cursor]
			cursor += 1
			if row is Dictionary and row.get("turn") == due and row.get("event_id") == receipt.event_id and row.get("choice_index") == index:
				restored[str(due)] = {"event_id": receipt.event_id, "choice_index": int(index)}
				break
		if not restored.has(str(due)):
			break
	return restored
