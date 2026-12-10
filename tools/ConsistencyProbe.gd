extends "res://tools/FullStoryPolicyRun.gd"
## Consistency probe for tools/scene_presupposition_audit.py (2026-12-10). On every
## new story scene, print the live state the scene is entered with (STATE), every
## visible page (SURF) and the chosen option (CHOICE). Stops after the W48 year card.
var _fact_checks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
	"res://content/meta/scene_presuppositions.json")).events

func _runtime_verdicts(id: String) -> Array:
	var context := preload("res://systems/StoryFacts.gd").context(GameState.turn)
	var results := []
	for check in _fact_checks.get(id, {}).get("checks", []):
		var clauses := []
		for clause in check.require:
			clauses.append(DataRegistry._story_clause_met(clause, context))
		results.append(clauses)
	return results

var _last_scene_key := ""
var _surf_seen := {}
var _completed_card := false
## CONSISTENCY_END_WEEK (default 48): last week to play before quitting.
var _end_week := maxi(48, int(OS.get_environment("CONSISTENCY_END_WEEK")) if OS.get_environment("CONSISTENCY_END_WEEK") != "" else 48)

func _cast_snapshot() -> Dictionary:
	var out := {}
	for k in GameState.cast.keys():
		var c: Dictionary = GameState.cast[k]
		out[k] = {"stage": c.get("stage", ""), "met": c.get("met", false)}
	return out

func _truthy_flags() -> Array:
	var out: Array = []
	for k in GameState.flags.keys():
		var v = GameState.flags[k]
		if typeof(v) == TYPE_BOOL and v:
			out.append(str(k))
		elif typeof(v) in [TYPE_INT, TYPE_FLOAT] and v != 0:
			out.append("%s=%s" % [k, str(v)])
		elif typeof(v) == TYPE_STRING and v != "":
			out.append("%s=%s" % [k, v])
	out.sort()
	return out

func _drive_story(story: Node) -> void:
	if is_instance_valid(story.get("_time_card")):
		await _send_key(KEY_ENTER)
		return
	var event: Dictionary = story.get("_current")
	if not event.is_empty():
		var key := "%d:%s#%d" % [story.get_instance_id(), str(event.id), int(story._dialogue_log_event_serial)]
		if key != _last_scene_key:
			_last_scene_key = key
			var holdings := {}
			for k in GameState.portfolio.keys():
				holdings[k] = GameState.portfolio[k]
			print("STATE ", JSON.stringify({
				"week": int(GameState.turn), "id": str(event.id),
				"fact_verdicts": _runtime_verdicts(str(event.id)),
				"money": GameState.money, "assets": GameState.get_total_asset_value(),
				"housing": GameState.housing, "job": str(GameState.current_job.get("id", "")),
				"job_title": str(GameState.current_job.get("title", GameState.current_job.get("name", ""))),
				"health": GameState.health, "mental": GameState.mental,
				"loans": GameState.loans, "holdings": holdings, "inventory": GameState.inventory,
				"cast": _cast_snapshot(), "flags": _truthy_flags(),
				"log": GameState.action_log.slice(maxi(0, GameState.action_log.size() - 8)).map(func(x): return "%s|%s" % [str(x.get("turn", "")), str(x.get("message", ""))])}))
		if not story._story_scene_transition_active and not story._transitioning:
			var sample := {"week": int(GameState.turn), "id": str(event.id),
				"result": bool(story._pending_after_result), "page": int(story._para_index),
				"text": str(story._type_full), "name": story._name_tag.text if story._name_tag.is_visible_in_tree() else "",
				"cast": story._current_presentation.get("participants", []),
				"remote": story._current_presentation.get("remote_actor", ""),
				"channel": story._current_presentation.get("channel", ""), "choices": [], "art": []}
			if story._showing_choices:
				for idx in story._visible_choice_indices(event):
					sample.choices.append(str(event.choices[idx].get("text", "")))
			for node: TextureRect in story.find_children("*", "TextureRect", true, false):
				if node.is_visible_in_tree() and node.texture and node.modulate.a > 0.05:
					var path := node.texture.resource_path
					if path.begins_with("res://assets/") and path not in sample.art:
						sample.art.append(path)
			var line := JSON.stringify(sample)
			if not _surf_seen.has(line):
				_surf_seen[line] = true
				print("SURF ", line)
	await super._drive_story(story)

func _drive_main(main: Node) -> bool:
	var reading := main.get_node_or_null("YearOneReading")
	if is_instance_valid(reading) and not reading.advance.disabled:
		var id := "year_one_end" if reading.has_meta("year_close") else "breather_m%02d" % int(reading.get_meta("breather_month", 0))
		var line := JSON.stringify({"week": GameState.turn, "id": id, "page": reading.page_index, "text": reading.passage.text})
		if not _surf_seen.has(line):
			_surf_seen[line] = true
			print("SURF ", line)
		if id == "year_one_end" and reading.page_index == 1:
			_completed_card = true
	var year_one_done := _end_week == 48 and not is_instance_valid(reading) and _completed_card
	if GameState.turn > _end_week or year_one_done:
		print("FACT_BOOK ", JSON.stringify(GameState.story_facts))
		print("Y1_DONE" if _end_week == 48 else "RUN_DONE week=%d" % _end_week)
		get_tree().quit(0)
		return true
	return await super._drive_main(main)

func _record(record_type: String, occurrence_id: String, payload: Dictionary,
		scene_path: String = "", forced_week: int = -1) -> void:
	if record_type == "story_choice":
		print("CHOICE ", JSON.stringify({"week": int(GameState.turn), "id": str(payload.get("event_id", "")),
			"choice": int(payload.get("authored_index", -1))}))
	super._record(record_type, occurrence_id, payload, scene_path, forced_week)
