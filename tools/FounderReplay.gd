extends "res://tools/FullStoryPolicyRun.gd"
## A founder-seeking player uses only visible choices. The title, calendar,
## choice effects and ending detection run through the normal full game.
func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	var id := str(current.get("id", ""))
	var wanted := -1
	match id:
		"arc_intro_02_dad_call": wanted = 2
		"arc_ch1_startup_first_idea": wanted = 0
		"startup_opportunity", "story_startup_bank_offer", "startup_acquisition_offer", GameState.FOUNDER_CONTRACT.SALE: wanted = 0
	if wanted in visible_indices:
		return wanted
	return super(current, visible_indices)


func _drive_ending(main: Node) -> bool:
	if _ending_id == "startup_exit" and int(GameState.turn) < 240:
		var modal := main.get("modal_layer") as Control
		if is_instance_valid(modal) and modal.visible:
			var visible := _collect_control_text(modal)
			_record("founder_ending_text", "", {"visible_text": visible}, MAIN_SCRIPT, GameState.turn)
	return await super(main)


func _founder_snapshot() -> Dictionary:
	return {"turn": GameState.turn, "money": GameState.money, "total_assets": GameState.get_total_asset_value(),
		"health": GameState.health, "mental": GameState.mental, "player_route": GameState.player_route,
		"skill": GameState.investment_skill, "rep": GameState.reputation, "founded": bool(GameState.flags.get("startup_founded", false)),
		"tendency": GameState.tendency.duplicate(), "tendency_realized": GameState.tendency_realized}


# The calendar checker reads the two real transition receipts for the previous
# week. Avoid retaining 240 deep copies of the entire historical save per run.
func _state_snapshot() -> Dictionary:
	var snap := _founder_snapshot()
	var flow: Dictionary = GameState.flags.get("full_story_flow_preview", {})
	var previous := str(GameState.turn - 1)
	var observed := {"profile": flow.get("profile"), "last_completed_turn": flow.get("last_completed_turn")}
	for key in ["routine_receipts", "completed_turns"]:
		var receipts: Dictionary = flow.get(key, {})
		observed[key] = {previous: receipts.get(previous, {}).duplicate(true)}
	snap["flags"] = {"full_story_flow_preview": observed}
	snap["pending_story_queue"] = GameState.pending_story_queue.duplicate()
	return snap


func _record(record_type: String, occurrence_id: String, payload: Dictionary,
		scene_path: String = "", forced_week: int = -1) -> void:
	if _trace_file == null:
		return
	_sequence += 1
	var contract: bool = payload.get("event_id") in GameState.FOUNDER_CONTRACT.WEEKS.values() or payload.get("event_id") in ["startup_opportunity", "startup_acquisition_offer"]
	if record_type == "story_enter" and contract:
		pass
	elif record_type not in ["run_start", "story_choice", "run_end", "ending_page", "week_open", "founder_ending_text"]:
		return
	var row := _founder_snapshot()
	row["kind"] = record_type
	row["event"] = payload.get("event_id", "")
	row["choice"] = payload.get("authored_index", -1)
	row["week"] = forced_week if forced_week > 0 else GameState.turn
	if record_type == "founder_ending_text":
		row["visible_text"] = payload["visible_text"]
	if record_type == "run_start":
		row["fresh_title"] = payload.get("fresh_title", false)
		row["seed"] = _profile.get("seed")
	if record_type == "run_end":
		row["ending"] = _ending_id
		row["errors"] = _errors.duplicate()
		row["ending_flag"] = GameState.flags.get("full_story_ending_id", "")
		row["peak_net_won"] = GameState.peak_asset
	_trace_file.store_line(JSON.stringify(row))
	_trace_file.flush()
