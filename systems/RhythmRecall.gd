extends RefCounted
## On a free full-story week, spend the oldest eligible seeded recall once.
## A month without a decision prefers a recall with distinct available outcomes.
## Otherwise only the fourth silent week calls for a recall. The same ledger,
## elapsed windows, rest weeks and saved used IDs apply to both paths.

const LEDGER_PATH := "res://content/meta/rhythm_recall_ledger.json"
const STATE_FLAG := "rhythm_recall_state"
const MAX_GAP_WEEKS := 3
const FIRST_TURN := 5
const MOURNING_FIRST := 189
const MOURNING_LAST := 192
const FINALE_FIRST := 239
const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")
const BODY_TIDE := preload("res://systems/BodyTide.gd")
const OUTCOME_KEYS := [
	"effects", "flags", "cast_effects", "relationship_effects", "investment_effects",
	"tendency", "route", "give_items", "clues", "market_buy", "market_sell",
	"opportunity", "grant_job", "replace_current_job", "first_paycheck_ratio",
	"housing_keepsake", "housing_upgrade", "year_scene",
]

static var _ledger_cache: Array = []


static func ledger() -> Array:
	if not _ledger_cache.is_empty():
		return _ledger_cache
	var text := FileAccess.get_file_as_string(LEDGER_PATH)
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if parsed is Dictionary and (parsed as Dictionary).get("recalls", null) is Array:
		_ledger_cache = (parsed as Dictionary)["recalls"]
	return _ledger_cache


static func gap_due(turn: int, last_story_turn: int) -> bool:
	return turn >= FIRST_TURN and turn - last_story_turn > MAX_GAP_WEEKS


static func is_rest_week(turn: int, flags: Dictionary, event_log: Array = []) -> bool:
	if turn >= FINALE_FIRST:
		return true
	if turn >= MOURNING_FIRST and turn <= MOURNING_LAST and bool(flags.get("father_passed", false)):
		return true
	return BODY_TIDE.follows_rest_choice(flags, turn, event_log)


static func decision_turn(row: Dictionary, history: Array) -> int:
	var latest := -1
	var producers: Array = row.get("decision_events", [])
	var required: Array = row.get("requires_flags", [])
	for receipt in history:
		if not receipt is Dictionary or receipt.get("expression", false) \
				or not producers.has(receipt.get("event_id", "")):
			continue
		var picked := int(receipt.get("choice_index", -1))
		var event: Dictionary = DataRegistry.find_event(str(receipt["event_id"]))
		var choices: Array = event.get("choices", [])
		if picked < 0 or picked >= choices.size():
			continue
		var granted: Array = choices[picked].get("flags", [])
		if required.any(func(flag): return granted.has(flag)):
			latest = maxi(latest, int(receipt.get("turn", -1)))
	return latest


# Opening the track is not a bet. Only completed rounds have a known date.
# Story visits and free evenings use separate receipts, both keyed by week.
static func _first_paid_turn(flags: Dictionary, activity: String) -> int:
	var flow: Dictionary = flags.get(FULL_STORY_FLOW.STATE_KEY, {})
	var scheduled: Dictionary = flow.get("activity_receipts", {})
	var free: Dictionary = flags.get("free_gamble_visits", {}).get("weeks", {})
	var first := 0
	for key in scheduled:
		var visit: Dictionary = scheduled[key]
		if visit.get("activity_id") != activity or visit.get("status") != "closed":
			continue
		var week := int(key)
		if week > 0 and (first == 0 or week < first) and int(visit.get("rounds", 0)) > 0:
			first = week
	for key in free:
		var week := int(key)
		var visit: Dictionary = free[key].get(activity, {})
		if week > 0 and (first == 0 or week < first) and int(visit.get("rounds", 0)) > 0:
			first = week
	return first


const MEETINGS := preload("res://locale/meeting_recalls.json")


# The old and new introductions can set the same flag. Require the actual
# answer and its continuation before opening a memory of the new meeting.
static func meeting_key(row: Dictionary, turn: int, history: Array, flags: Dictionary) -> String:
	var rule: Dictionary = row.get("meeting", {})
	if rule.is_empty() or (rule.has("stop") and flags.get(rule.stop, false)):
		return ""
	var at := -1
	var follow := -1
	for entry in history:
		if not entry is Dictionary:
			continue
		var id: String = entry.get("event_id", "")
		var week := int(entry.get("turn", -1))
		if week <= 0 or week > turn:
			continue
		if rule.has("until") and id == rule.until:
			return ""
		if rule.has("follow") and id == rule.follow:
			follow = maxi(follow, week)
		if rule.choices.has(id) and not entry.get("expression", false):
			# The JSON ledger holds floats, while the live log uses integers.
			for allowed in rule.choices[id]:
				if int(entry.get("choice_index", -1)) == int(allowed):
					at = maxi(at, week)
					break
	if at < 1 or (rule.has("follow") and follow != at):
		return ""
	var elapsed := turn - at
	return rule.key if elapsed >= rule.window[0] and elapsed <= rule.window[1] else ""


static func recorded_meeting(id: String, flags: Dictionary) -> String:
	var state: Variant = flags.get(STATE_FLAG)
	if not state is Dictionary or not state.get("meetings") is Dictionary:
		return ""
	var key: Variant = state.meetings.get(id)
	return key if key is String else ""


static func meeting_text(source: Dictionary, key: String) -> Dictionary:
	if key.is_empty() or not MEETINGS.data.has(key):
		return source
	# A snapshot can name a reading only for its own callback.
	var id := str(source.get("id", ""))
	if not ledger().any(func(row: Dictionary) -> bool:
		return row.event_id == id and row.get("meeting", {}).get("key") == key):
		return source
	var lines: Dictionary = MEETINGS.data[key]
	var event := source.duplicate(true)
	var lang := LocaleManager.language
	event.description = lines["/description"][lang]
	for index in 2:
		for field in ["text", "result_text"]:
			event.choices[index][field] = lines["/choices/%d/%s" % [index, field]][lang]
	return event


static func in_elapsed_window(row: Dictionary, turn: int, event_log: Array, flags: Dictionary = {}) -> bool:
	if row.has("meeting") and decision_turn(row, event_log) < 0:
		return not meeting_key(row, turn, event_log, flags).is_empty()
	if row.has("first_paid_activity"):
		var first := _first_paid_turn(flags, str(row.first_paid_activity))
		var age := turn - first
		var start := int(row.elapsed_months) * 4
		return first > 0 and age >= start and age < start + 4
	if not row.has("elapsed_weeks"):
		return true
	var elapsed := int(row["elapsed_weeks"])
	var decided: int = decision_turn(row, event_log)
	if decided < 0:
		return false
	var since := turn - decided
	if bool(row.get("elapsed_vague", false)):
		# "몇 주/몇 달" names no exact span: a wider window around it.
		return since >= ceili(elapsed * 0.5) and since <= elapsed * 2
	return since >= ceili(elapsed * 0.75) and since <= int(elapsed * 1.5)


static func _state(flags: Dictionary) -> Dictionary:
	var raw: Variant = flags.get(STATE_FLAG, {})
	var state: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	if not state.get("used", null) is Array:
		state["used"] = []
	return state


# Compare what the choices do. Presentation, translated text and flag order
# cannot turn a single outcome into a decision.
static func offers_decision(choices: Array, indices: Array) -> bool:
	var first: Variant = null
	for index in indices:
		var choice: Dictionary = choices[index]
		if choice.get("choice_kind", "") in ["expression", "memory"]:
			continue
		var outcome := {}
		for key: String in OUTCOME_KEYS:
			if not choice.has(key):
				continue
			var value: Variant = choice[key]
			if (value is Dictionary or value is Array) and value.is_empty():
				continue
			if key == "effects":
				var effects: Dictionary = value.duplicate()
				for stat in value:
					if (value[stat] is int or value[stat] is float) and value[stat] == 0:
						effects.erase(stat)
				if effects.is_empty():
					continue
				value = effects
			if key == "flags":
				value = value.duplicate()
				value.sort()
			outcome[key] = value
		if first == null:
			first = outcome
		elif first != outcome:
			return true
	return false


# Older receipts have the selected index but no pre-choice visibility. Count
# the chosen option and unconditional alternatives only. Direct continuations
# retain hidden historical choices in the catalog for saved result pages.
static func _legacy_decision(entry: Dictionary) -> bool:
	var event_id := str(entry.get("event_id", ""))
	if event_id in ["arc_father_passing_platform", "arc_father_passing_deal_room",
			"arc_y4_father_call_missed_on_ktx", "arc_y4_father_final_contact_missed"]:
		return false
	var event: Dictionary = DataRegistry.find_event(event_id)
	var choices: Array = event.get("choices", [])
	var picked := int(entry.get("choice_index", -1))
	if picked < 0 or picked >= choices.size() or GameState.is_expression_choice(choices[picked]):
		return false
	var indices := [picked]
	for i in range(choices.size()):
		if i == picked:
			continue
		var alternative: Dictionary = choices[i]
		if alternative.has("requires_story_fact") or alternative.has("requires_item") \
				or alternative.has("opportunity") or alternative.has("opportunity_unavailable_fallback") \
				or alternative.has("v2_obligation_id"):
			continue
		if i == 0 and preload("res://systems/YearFourChoices.gd").is_hospital_bill(event):
			continue
		indices.append(i)
	return offers_decision(choices, indices)


static func month_has_decision(turn: int, event_log: Array) -> bool:
	var first_week := turn - (turn - 1) % 4
	for raw in event_log:
		if not raw is Dictionary:
			continue
		var at := int(raw.get("turn", -1))
		if at < first_week or at > turn:
			continue
		if raw.has("offered_decision"):
			if raw["offered_decision"] is bool and raw["offered_decision"]:
				return true
		elif _legacy_decision(raw):
			return true
	return false


static func _recall_offers_decision(event_id: String) -> bool:
	var event: Dictionary = DataRegistry.find_event(EventManager.live_event_variant_id(event_id))
	var choices: Array = event.get("choices", [])
	var visible := []
	for i in range(choices.size()):
		if GameState.choice_available(event, choices[i]):
			visible.append(i)
	return offers_decision(choices, visible)


static func _scene_cast(event_id: String, ledger_person: String) -> Dictionary:
	var event: Dictionary = DataRegistry.find_event(event_id)
	var presentation := DataRegistry.get_story_presentation(event_id)
	var cast := {}
	for actor in presentation.get("participants", []):
		cast[actor] = true
	cast[presentation.get("remote_actor", "")] = true
	cast[ledger_person] = true
	var portrait := str(event.get("portrait", ""))
	var tags: Array = event.get("tags", [])
	for actor: String in ImageRegistry.PERSON_INFO:
		if portrait == actor or portrait.begins_with(actor + "_") or tags.has(actor):
			cast[actor] = true
	cast.erase("player")
	cast.erase("")
	return cast


# Expression-only scenes can close the chain without an applied choice row.
static func _previous_week_cast(flags: Dictionary, turn: int, event_log: Array, rows: Array) -> Dictionary:
	var flow: Dictionary = flags.get(FULL_STORY_FLOW.STATE_KEY, {})
	var reads: Dictionary = flow.get("read_receipts", {})
	var ids := {}
	for entry in reads.get(str(turn - 1), []):
		ids[entry.get("event_id", "")] = ""
	for raw in event_log:
		if raw is Dictionary and int(raw.get("turn", -1)) == turn - 1:
			ids[raw.get("event_id", "")] = ""
	if ids.is_empty():
		return {}
	for row in rows:
		if row is Dictionary and ids.has(row.get("event_id", "")):
			ids[row["event_id"]] = row.get("person", "")
	var cast := {}
	for event_id: String in ids:
		cast.merge(_scene_cast(event_id, ids[event_id]))
	return cast


## Returns the recall to play this free week ("" for none) and records it.
static func take_scene(flags: Dictionary, turn: int, last_story_turn: int,
		event_log: Array, eligible: Callable, rows: Array = [], reservations: Array = []) -> String:
	if turn < FIRST_TURN or last_story_turn >= turn or is_rest_week(turn, flags, event_log):
		return ""
	var gap := gap_due(turn, last_story_turn)
	var needs_decision := not month_has_decision(turn, event_log)
	if not gap and not needs_decision:
		return ""
	var state := _state(flags)
	if int(state.get("last_turn", -1)) == turn:
		return ""
	# The short choice log can roll off. Read receipts survive a save and
	# include callbacks shown by a reservation instead of this scheduler.
	var history := event_log.duplicate()
	var flow: Dictionary = flags.get(FULL_STORY_FLOW.STATE_KEY, {})
	var reads: Dictionary = flow.get("read_receipts", {})
	for week_reads in reads.values():
		if week_reads is Array:
			history.append_array(week_reads)
	var unavailable := {}
	for receipt in history + reservations:
		if receipt is Dictionary:
			var source_id: String = EventManager.state_variant_source_event_id(str(receipt.get("event_id", "")))
			unavailable[source_id] = true
	var used: Array = state["used"]
	var candidates := ledger() if rows.is_empty() else rows
	var previous_cast := _previous_week_cast(flags, turn, event_log, candidates)
	var selected := ""
	var reading := ""
	for raw_row in candidates:
		if not raw_row is Dictionary:
			continue
		var row: Dictionary = raw_row
		var event_id := str(row.get("event_id", ""))
		if event_id.is_empty() or used.has(event_id) or unavailable.has(event_id):
			continue
		var ready := true
		for flag_id in row.get("requires_flags", []):
			if not bool(flags.get(str(flag_id), false)):
				ready = false
				break
		if not ready or not in_elapsed_window(row, turn, history, flags):
			continue
		if not bool(eligible.call(event_id)):
			continue
		if not previous_cast.is_empty():
			var cast: Dictionary = _scene_cast(EventManager.live_event_variant_id(event_id), row.get("person", ""))
			if cast.keys().any(func(actor: String) -> bool: return previous_cast.has(actor)):
				continue
		var key := meeting_key(row, turn, history, flags)
		if not key.is_empty() and decision_turn(row, history) > 0:
			key = ""  # A legacy decision owns its original wording.
		if needs_decision and not _recall_offers_decision(event_id):
			# The ordinary gap may still take its oldest expression if no
			# later eligible decision exists. Never spend it while searching.
			if gap and selected.is_empty():
				selected = event_id
				reading = key
			continue
		selected = event_id
		reading = key
		break
	if not selected.is_empty():
		if not reading.is_empty():
			# The next meeting or a language switch cannot change a saved result.
			if not state.has("meetings"):
				state["meetings"] = {}
			state.meetings[selected] = reading
		used.append(selected)
		state["last_turn"] = turn
		flags[STATE_FLAG] = state
	return selected
