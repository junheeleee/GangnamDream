extends RefCounted

const OFFER := "arc_y5_startup_offer_c0"
const TEAM := "arc_y5_startup_boundary_cofounder"
const SALE := "arc_y5_startup_contract_execution_c3"
const DINNER := "arc_final_countdown_startup_executed"
const WEEKS := {207: OFFER, 219: TEAM, 235: SALE, 240: DINNER}
const RESERVED := "founder_acquisition_draw_week"
const PROCEEDS := 3_200_000_000


static func reserved() -> bool:
	var week := int(GameState.flags.get(RESERVED, 0))
	return week >= 195 and week < 207


static func can_reserve() -> bool:
	# W195 locks any competing investment route before a quiet-week draw.
	return GameState.turn >= 195 and GameState.turn < 207 \
			and GameState.flags.get("startup_growing", false) and not GameState.flags.get("startup_exit", false) \
			and GameState.chapter5_causal_entry_snapshot().is_empty() and GameState.r3_property_settlement.is_empty()


# Event history is already saved with the choice and the resulting cash balance.
static func choice(week: int) -> int:
	if not reserved() or not WEEKS.has(week):
		return -1
	for row: Dictionary in GameState.event_log:
		if row.get("turn") == week and row.get("event_id") == WEEKS[week]:
			return int(row.get("choice_index", -1))
	return -1


static func next_event(week: int) -> String:
	if not WEEKS.has(week) or not reserved() or choice(week) >= 0:
		return ""
	if week == 240:
		return DINNER if choice(235) == 0 else ""
	if GameState.flags.get("startup_exit", false) or not GameState.flags.get("startup_founded", false):
		return ""
	if week == 207 or (week == 219 and choice(207) >= 0) or (week == 235 and choice(219) >= 0):
		return WEEKS[week]
	return ""


static func awaiting_last_evening() -> bool:
	return reserved() and GameState.turn <= 240 and choice(235) == 0 and (choice(240) < 0 or not GameState.flags.get("arc_final_week_seen", false))
