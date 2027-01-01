extends RefCounted
## Weekly selection. The caller still owns bridges and receipt writes.
## Earlier meetings win within a receipt slot, then lower priority numbers.
## A null end keeps late saves eligible.

const NIGHT_DOOR := preload("res://systems/Door212.gd")
const THREE := preload("res://systems/ThreePaths.gd")
const ARRIVAL := preload("res://systems/FirstArrival.gd")
const TABLE := preload("res://content/meta/story_schedule.json")
const V2 := preload("res://systems/DemoCoreLoopV2.gd")
const HANBIT := preload("res://systems/HanbitRecruitment.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const SECOND_YEAR := preload("res://systems/YearTwoFilm.gd")
const GAMBLE := preload("res://systems/GambleBranchBeats.gd")


# A reserved call must also open in a week with no other story root.
# FullStoryFlow expands this first ID into the same ordered chain at entry.
static func quiet_week_source() -> String:
	var roots := []
	var late := preload("res://systems/LateStory.gd").due()
	if late != "": return late
	var last_coin := preload("res://systems/LastCoin.gd").due()
	if last_coin != "": return last_coin
	var first_day := preload("res://systems/FirstDay.gd").due()
	if first_day != "": return first_day
	var pair := NIGHT_DOOR.due()
	if not pair.is_empty(): return pair.front()
	var paths := THREE.due()
	if paths != "": return paths
	var arrival := ARRIVAL.due()
	if arrival != "": return arrival
	if preload("res://systems/GuarantorStory.gd").prepend(roots):
		return roots.front()
	return GameState.CAREER_CONTRACT.quiet_week_source()


static func uses_guarantor_story(flags: Dictionary) -> bool:
	return preload("res://systems/GuarantorStory.gd").enabled(flags)


static func pick(slot: String, week: int, flags: Dictionary, context: Dictionary = {}) -> String:
	return select(TABLE.data.slots[slot], week, flags, context)


# Keep an earned callback out of the ordinary recall pool before it is
# due. Its live conditions (including min_turn) only apply on delivery.
static func reserved(slot: String, week: int, flags: Dictionary) -> String:
	return select(TABLE.data.slots[slot], week, flags, {"reserve_only": true})


static func select(rows: Array, week: int, flags: Dictionary, context: Dictionary = {}) -> String:
	var selected := ""
	var best := 0
	var best_order := Vector2i.ZERO
	var reserving := bool(context.get("reserve_only", false))
	# Adjacent bands share one valuation. A resolved bridge can change the
	# balance, so never retain it between picks, even within the same week.
	var facts := {"week": week, "context": context}
	for row: Dictionary in rows:
		# Older saves lazily acquired a cast record even before the presale
		# opened, but only when no earlier milestone took the week.
		if row.get("read_affinity_first", false) and not reserving and selected.is_empty():
			GameState.get_cast_affinity(row.when.relationship.person)
		var window: Array = row.weeks
		if reserving:
			if not row.has("reserve_from") or week < row.reserve_from or week >= window[0]:
				continue
		elif week < window[0] or (window[1] != null and week > window[1]):
			continue
		var order := Vector2i.ZERO
		if row.when.has("meeting_receipt"):
			order = _meeting_order(row.when.meeting_receipt, facts)
			if order.x < 0:
				continue
		if not selected.is_empty() and (order > best_order or (order == best_order and row.priority >= best)):
			continue
		if preload("res://systems/LateStory.gd").retired(row.id) or preload("res://systems/GuarantorStory.gd").retired(row.id,flags):
			continue
		if row.id == VISITS.CALL and not row.when.has("first_arrival") and ARRIVAL.reserved(row.id,week):
			continue
		facts.event_id = row.id
		if not _matches(row.when, flags, facts):
			continue
		if row.has("reserve_from"):
			# Previewing a later week cannot consume a future receipt.
			if FLOW.read_through(row.id, mini(GameState.turn, int(window[0]))):
				continue
			if not reserving and not EventManager.deferred_event_is_eligible(row.id):
				continue
		# A missing reconciliation is not evidence for either family variant.
		if row.get("prefer", {}).has("father_passed") and typeof(context.get("father_passed")) != TYPE_BOOL:
			continue
		selected = row.id
		if row.has("prefer") and not _matches(row.prefer, flags, facts):
			selected = row.fallback
		best_order = order
		best = int(row.priority)
	return selected


# Read receipts are ordered by the saved week and position within it.
# An event log entry alone must not move an old save onto this route.
static func _meeting_order(rule: Dictionary, facts: Dictionary) -> Vector2i:
	if not facts.has("receipts"):
		facts.receipts = FLOW.snapshot().get("read_receipts", {})
	var delay: Array = rule.weeks_ago
	var week: int = facts.week
	for first in range(maxi(1, week - int(delay[1])), week - int(delay[0]) + 1):
		var records: Array = facts.receipts.get(str(first), [])
		for i in records.size():
			if str(records[i].get("event_id", "")) == rule.event:
				return Vector2i(first, i)
	return Vector2i(-1, -1)


# Earlier visits retain their table conversation and first night. In a new
# playthrough all four old appointments belong to one trip, even on the
# route where Minjun keeps the envelope and goes home alone.
static func _april_trip(flags: Dictionary, week: int) -> bool:
	if flags.get("daeun_april_weekend",false):
		return true
	if week > 109 or not FLOW.is_full_run() or not flags.get("autumn_store_stayed",false) or not flags.get("daeun_romance_started",false):
		return false
	for key in ["arc_daeun_05_together_seen","arc_daeun_year3_together_seen","arc_daeun_first_night_seen","arc_daeun_hometown_1_seen","arc_daeun_hometown_2_seen"]:
		if flags.get(key,false):
			return false
	return true


static func _matches(conditions: Dictionary, flags: Dictionary, facts: Dictionary) -> bool:
	# Replay introductions historically consult the film before the profile.
	# Ordinary introductions check seen flags first. The cast read can create
	# a missing record, so the order matters for old saves.
	if conditions.has("meta"):
		if not _meeting_due(conditions, facts.week) or not MetaProgression.meta.get(conditions.meta, false):
			return false
	if conditions.get("available_in_build", false) and not GAMBLE.story_available_in_build(facts.event_id):
		return false
	# Only the director reconciles old death receipts. Missing context never means alive.
	if conditions.has("father_passed") and facts.context.get("father_passed") != conditions.father_passed:
		return false
	# A preview can cross a birthday. Live play respects the saved age even
	# when the caller is resolving an overdue week.
	if conditions.has("age"):
		if not facts.has("age"):
			facts.age = 33 + floori(float(facts.week - 1) / 48.0) \
					if facts.context.get("preview_only", false) else GameState.age
		if facts.age != conditions.age:
			return false
	# The raw contract can change while a couple still lives together.
	# A missing first night in an old save needs only the earlier move receipt.
	if conditions.has("housing") and GameState.housing != conditions.housing:
		return false
	if conditions.get("can_upgrade_housing", false) and not GameState.can_upgrade_housing():
		return false
	if conditions.has("exclude_housing") and GameState.housing == conditions.exclude_housing:
		return false
	if conditions.get("unless_shared_home", false) and GameState.uses_shared_home_presentation():
		return false
	# The director snapshots ownership before resolving any bridges.
	if conditions.get("unless_finale_locked", false) and facts.context.get("finale_locked") != false:
		return false
	# An empty fieldwork dictionary still means that the player opted in.
	for key in conditions.get("present", []):
		if not flags.has(key):
			return false
	for key in conditions.get("all", []):
		if not flags.get(key, false):
			return false
	# W195 can lock the property story even if net assets later fall.
	if conditions.get("unless_chapter5_product", false) and GameState.chapter5_causal_product_path_available():
		return false
	if conditions.has("relationship") and not _relationship_matches(conditions.relationship):
		return false
	for key in conditions.get("none", []):
		if flags.get(key, false):
			return false
	# Only a still-eligible six-month scene needs the exact W220 receipts.
	if conditions.get("unless_w220_reserved", false):
		var reserved_week: Callable = facts.context.get("w220_reserved", Callable())
		if not reserved_week.is_valid() or reserved_week.call(facts.week) != false:
			return false
	if conditions.has("first_meeting") and not conditions.has("meta") and not _meeting_due(conditions, facts.week):
		return false
	if conditions.has("after_meeting") and FLOW.is_full_run():
		var delay: Dictionary = conditions.after_meeting
		if facts.week < FILM.meeting_week(delay.person) + delay.weeks:
			return false
	if conditions.has("hanbit_requires") and FLOW.is_full_run():
		if flags.get(HANBIT.RECEIPT[HANBIT.APPLICATION], false) and not flags.get(conditions.hanbit_requires, false):
			return false
	# A tenure cap always requires a real job, including the generic fallback.
	if conditions.has("max_job_tenure"):
		if GameState.current_job.is_empty() or GameState.job_tenure > conditions.max_job_tenure:
			return false
	if conditions.has("after_flag_week") and facts.week <= int(flags.get(conditions.after_flag_week, -1)):
		return false
	if conditions.has("from_week") and facts.week < conditions.from_week:
		return false
	if conditions.has("through_week") and facts.week > conditions.through_week:
		return false
	# Spent V2 consequences survive temporary suppression. A pending or
	# unrelated receipt must not close a legacy save's follow-up.
	if conditions.has("unless_consumed") and _consumed(conditions.unless_consumed):
		return false
	if conditions.has("unless_completed") and V2.has_completed_bundle(conditions.unless_completed):
		return false
	if conditions.has("changwon") and facts.context.get("changwon_id") != facts.event_id:
		return false
	if conditions.has("door212") and facts.context.get("door212_id") != facts.event_id:
		return false
	if conditions.has("three_paths") and facts.context.get("three_paths_id") != facts.event_id:
		return false
	if conditions.has("first_arrival") and not ARRIVAL.eligible(facts.event_id):
		return false
	if conditions.has("full_run") and FLOW.is_full_run() != conditions.full_run:
		return false
	if conditions.has("hanbit"):
		if flags.get(HANBIT.RECEIPT[facts.event_id], false) or not HANBIT.qualifies(facts.event_id, conditions.hanbit, flags):
			return false
	if conditions.has("first_line"):
		if not facts.has("first_line"):
			facts.first_line = FLOW.year_one_first_line_outcome()
		if facts.first_line != conditions.first_line:
			return false
	# A promised meeting precedes the free-week menu. The choice of dinner
	# changes its dialogue, not whether the next week is due.
	if conditions.get("jiyeon_shared_number", false) and not FILM.shared_number():
		return false
	if conditions.has("week_after_choice") and facts.week != FILM.appointment_week(conditions.week_after_choice):
		return false
	if conditions.has("unless_read"):
		var blocked: Variant = conditions.unless_read
		for prior in (blocked if blocked is Array else [blocked]):
			if FILM.read(prior):
				return false
	if conditions.get("pending_invitation", false) and (FILM.read(facts.event_id) or FILM.passed(facts.event_id)):
		return false
	# A preview checks the requested week. Looking up the invitations can
	# initialize a missing cast record, so never do it on an occupied week.
	if conditions.get("free_week", false) and FILM.week_has_choice(facts.week):
		return false
	if conditions.get("first_year_office", false) and not SECOND_YEAR.can_help_at_office(facts.week):
		return false
	# photo_due also guards the free-evening fallback in earlier saves.
	if conditions.get("reunion_photo", false) and not FILM.photo_due(facts.week):
		return false
	if conditions.has("choice_receipt"):
		var required: Dictionary = conditions.choice_receipt
		var reply := FILM.choice_receipt(required.event)
		if int(reply.get("turn", 0)) < required.min_week or reply.get("choice_index") != required.index:
			return false
	if conditions.has("closed_visit") and not FILM.has_closed_visit(facts.week, conditions.closed_visit):
		return false
	if conditions.get("has_invitations", false) and FILM.options(facts.event_id).is_empty():
		return false
	# The cast getter initializes missing people. Check prior readings and
	# the free evening first, even when previewing a later week.
	var introduction: bool = conditions.get("unread_introduction", false)
	if introduction and FILM.read(facts.event_id):
		return false
	if conditions.has("unmet") and GameState.cast_has_met(conditions.unmet):
		return false
	if (introduction or conditions.get("room_for_introduction", false)) and not FILM.room_for_introduction(facts.week):
		return false
	if conditions.get("track_visited", false) and flags.get("horse_world", {}).get("roster", []).is_empty():
		return false
	if conditions.get("second_shop_visit", false) and not FILM.read(FILM.DAEUN):
		return false
	# Delayed follow-ups own their turn even if the recovery window is open.
	if conditions.get("unless_deferred", false) and GameState.has_deferred_event(facts.event_id):
		return false
	# An older save may use a different scene to recover the same transition.
	if conditions.has("unless_deferred_event") and GameState.has_deferred_event(conditions.unless_deferred_event):
		return false
	# Use the same relationship and investment history as the deferred queue.
	if conditions.has("guarantee_reserved") \
			and GameState.chapter5_causal_guarantee_relocation_reserved() != conditions.guarantee_reserved:
		return false
	if conditions.has("hyunsu_receipt"):
		var known: Variant = facts.context.get("hyunsu_receipt")
		if known is Callable:
			known = known.call()
		# Missing context cannot authorize a legacy result.
		if typeof(known) != TYPE_BOOL or known != conditions.hyunsu_receipt:
			return false
	# The two route counters are independent of the player's career specialization.
	if conditions.has("min_route_total") \
			and GameState.route_orthodox + GameState.route_unorthodox < conditions.min_route_total:
		return false
	if conditions.get("orthodox_at_least_tied", false) and GameState.route_orthodox < GameState.route_unorthodox:
		return false
	# Old saves may carry a route flag even after the player changed paths.
	if conditions.has("player_route") and GameState.player_route != conditions.player_route:
		return false
	if conditions.has("tendency") and GameState.tendency_realized != conditions.tendency:
		return false
	if conditions.has("max_mental") and GameState.mental > conditions.max_mental:
		return false
	if conditions.has("has_item") and not GameState.has_item(conditions.has_item):
		return false
	# Use the requested week, including when previewing the next month.
	if conditions.get("daeun_recall_ready", false) and not VISITS.daeun_recall_ready(facts.event_id, facts.week):
		return false
	if conditions.get("daeun_photo_ready", false) and not VISITS.daeun_photo_ready(facts.week):
		return false
	# A preview may fall in the month after a return from Busan.
	if conditions.get("has_local_partner", false) and VISITS.local_partner(facts.week).is_empty():
		return false
	if conditions.has("daeun_weekend") and _april_trip(flags,facts.week) != conditions.daeun_weekend:
		return false
	if conditions.get("unless_daeun_ended", false) and VISITS.daeun_ended():
		return false
	if conditions.get("unless_sangchul_closed", false) and VISITS.any_flag(VISITS.SANGCHUL_CLOSED, flags):
		return false
	if conditions.has("any_of"):
		var matched := false
		for branch: Dictionary in conditions.any_of:
			if _matches(branch, flags, facts):
				matched = true
				break
		if not matched:
			return false
	if conditions.has("job"):
		var job: Dictionary = GameState.current_job
		if conditions.job == "":
			if not job.is_empty():
				return false
		elif job.get("id", "") != conditions.job:
			return false
	# A legacy V2 save keeps the demo deadline even beyond its prototype.
	if conditions.get("standard_pay_window", false):
		if GameState.is_demo_build() or GameState.core_loop_v2_state.get("enabled", false):
			return false
	if conditions.get("paid_job", false):
		var paid: Callable = facts.context.get("paid_job", Callable())
		if GameState.current_job.is_empty() or not paid.is_valid() or not paid.call(flags):
			return false
	if conditions.has("min_job_tenure") or conditions.has("exclude_job_category"):
		if GameState.current_job.is_empty() or GameState.job_tenure < conditions.get("min_job_tenure", 0):
			return false
		if conditions.has("exclude_job_category") and str(GameState.current_job.get("category", "")) == conditions.exclude_job_category:
			return false
	if conditions.has("min_grind_streak_weeks") and GameState.grind_streak_weeks < conditions.min_grind_streak_weeks:
		return false
	# 한 주에 두 활동을 다 했다면 양쪽 누계에 각각 한 주가 들어간다.
	if conditions.has("min_money_weeks") and GameState.money_weeks_total < conditions.min_money_weeks:
		return false
	if conditions.has("min_human_weeks") and GameState.human_weeks_total < conditions.min_human_weeks:
		return false
	if conditions.has("max_human_weeks") and GameState.human_weeks_total > conditions.max_human_weeks:
		return false
	if conditions.has("min_money_week_lead") and GameState.money_weeks_total - GameState.human_weeks_total < conditions.min_money_week_lead:
		return false
	if conditions.has("min_investment_skill") and GameState.investment_skill < conditions.min_investment_skill:
		return false
	if conditions.get("unrealized_loss", false):
		var loss: Callable = facts.context.get("unrealized_loss", Callable())
		if not loss.is_valid() or not loss.call():
			return false
	if conditions.get("story_rule", false):
		var eligible: Callable = facts.context.get("story_rule", Callable())
		if not eligible.is_valid() or not eligible.call(facts.event_id, facts.week, flags):
			return false
	if conditions.has("min_money") and GameState.money < conditions.min_money:
		return false
	if conditions.has("max_money") and GameState.money > conditions.max_money:
		return false
	if conditions.has("min_assets") or conditions.has("assets_below"):
		if not facts.has("assets"):
			facts.assets = float(GameState.get_total_asset_value())
		if conditions.has("min_assets") and facts.assets < conditions.min_assets:
			return false
		if conditions.has("assets_below") and facts.assets >= conditions.assets_below:
			return false
	if conditions.get("hanbit_rescue", false) and FLOW.is_full_run():
		return HANBIT.allows_rescue(flags, flags.get(FLOW.STATE_KEY, {}))
	return true


static func _consumed(key: String) -> bool:
	var receipts: Variant = GameState.core_loop_v2_state.get("consequence_receipts", {})
	if not receipts is Dictionary:
		return false
	var receipt: Variant = receipts.get(key)
	return receipt is Dictionary and receipt.get("consequence_id") == key \
			and receipt.get("status") == "consumed"


static func _meeting_due(conditions: Dictionary, week: int) -> bool:
	return not conditions.has("first_meeting") or not FLOW.is_full_run() \
			or FILM.first_meeting_due(conditions.first_meeting, week)


static func _relationship_matches(relation: Dictionary) -> bool:
	# Only explicit legacy reads initialize a missing person. They run as the
	# last alternative, after flags that used to short-circuit the getter.
	if relation.get("read_stage", false):
		return GameState.get_cast_stage(relation.person) in relation.stages
	# The shop and the newspaper article initialize missing cast data after
	# their prerequisites but before the seen flag. The presale reads earlier.
	var shop: bool = relation.get("shop_invitation", false)
	var person: Dictionary = GameState.cast.get(relation.person, {})
	if relation.has("min_affinity"):
		var read_affinity: bool = shop or relation.get("read_affinity", false)
		var affinity: int = GameState.get_cast_affinity(relation.person) if read_affinity else int(person.get("affinity", 0))
		if affinity < relation.min_affinity:
			return false
	if relation.has("stages") and person.get("stage", "unknown") not in relation.stages:
		return false
	return not shop or not FLOW.is_full_run() or (FILM.ready_for_daeun_invitation() \
			and not FILM.passed(FILM.DAEUN_REGULAR) and not FILM.passed(FILM.DAEUN))
