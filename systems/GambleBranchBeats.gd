extends RefCounted
## ORDER-834 B2 — the gambling branch, years 1-2.
##
## C6 (2026-11-24): the full story exposed zero gambling-category events, and the
## W76 Jeongseon invitation ("같이 가겠습니다" -> casino_club_introduced) had no
## reader. A visit to the track or a later encounter at the convenience store
## leads to the mentor. The track itself is available from the activities menu. After that, on
## free weeks, the authored racetrack, Jeongseon and hold'em scenes follow in
## ledger order, each behind the fact that makes it possible (visited the track,
## met the mentor, went to Jeongseon, entered Sangchul's network). Their choices
## carry the authored wagers and addiction tendency that later years read.
## A run that never took the bait never sees any of this. Deterministic.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const SETTLEMENT := preload("res://systems/GambleSettlement.gd")
const ENGINE := preload("res://systems/BranchBeats.gd")
const LEDGER_PATH := "res://content/meta/gamble_branch_ledger.json"
const STATE_FLAG := "gamble_branch_state"

static var _ledger_cache: Dictionary = {}


static func story_available_in_build(id: String) -> bool:
	if id.begins_with("holdem_") or id.begins_with("habit_holdem_"):
		return preload("res://systems/BuildFlavor.gd").venue_available_in_build("holdem")
	if id.begins_with("casino_") or id.begins_with("jeongseon_") or id.begins_with("habit_casino_") \
			or id.begins_with("arc_sangchul_casino_") or id in ["ng_gambling_premonition", "gamble_y5_last_table", "gamble_high_room_invite"]:
		return preload("res://systems/BuildFlavor.gd").venue_available_in_build("jeongseon_casino")
	return true


static func ledger() -> Dictionary:
	if _ledger_cache.is_empty():
		_ledger_cache = ENGINE.load_ledger(LEDGER_PATH)
	return _ledger_cache


## `extra` carries the years 3-4 facts: addiction.
static func take_scene(flags: Dictionary, turn: int, has_job: bool, event_exists: Callable,
		data: Dictionary = {}, extra: Dictionary = {}) -> String:
	var source: Dictionary = data if not data.is_empty() else ledger()
	var ctx := {"turn": turn, "has_job": has_job}
	ctx.merge(extra)
	ctx["casino_opportunity"] = SETTLEMENT.last_table_available(flags)
	return ENGINE.take(source, STATE_FLAG, flags, ctx, func(id: String) -> bool:
		# A club mailing is impersonal. The elevator invitation comes from
		# Sangchul himself, even if the visit took place before the report.
		const VISITS := preload("res://systems/StoryVisits.gd")
		if id == "gamble_high_room_invite" and VISITS.any_flag(VISITS.SANGCHUL_CLOSED, flags):
			return false
		if id in ["casino_chip_exchange", "drama_addiction_mirror", "drama_addiction_warning"]:
			const TRIP := preload("res://systems/JeongseonVisit.gd")
			if not TRIP.completed(flags).is_empty():
				# The cashier replies remember a limit or a question, not a bet.
				if id == "casino_chip_exchange":
					return false
				if not flags.get("racetrack_visited", false) and not flags.get("holdem_visited", false) \
						and SETTLEMENT.casino_rounds(flags) == 0:
					return false
		if id == FLOW.CASINO_CLOCKS:
			# A direct follow-up in older saves bypassed the branch ledger.
			# Its read receipt survives truncation of the visible event log.
			if SETTLEMENT.casino_rounds(flags) <= 0 \
					or FLOW.read_in_session(flags.get(FLOW.STATE_KEY, {}), id, turn):
				return false
		return bool(event_exists.call(id)))
