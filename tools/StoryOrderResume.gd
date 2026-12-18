extends "res://tools/RomanceChoiceReplay.gd"
## Use the ordinary restore and input path. Stop after the first accepted input,
## including cases where the next destination is a menu or a result paragraph.

var _restored_week := -1


func _drive_story(story: Node) -> void:
	var event: Dictionary = story.get("_current")
	if root_picked >= 0:
		if bool(story.get("_pending_after_result")) or str(event.get("id", "")) != fork_id:
			_done("continued")
		return
	await super(story)


func _drive_story_choices(story: Node, current: Dictionary) -> void:
	_restored_week = GameState.turn
	await super(story, current)


func _drive_main(_main: Node) -> bool:
	_done("continued" if root_picked >= 0 else "missed story")
	return false


func _done(status: String) -> void:
	if finished:
		return
	finished = true
	var ok := status == "continued" and root_picked >= 0 and decisions.size() == 1
	print("STORY_ORDER_RESUME ", JSON.stringify({
		"week": _restored_week, "id": fork_id, "choices": root_offer,
		"picked": root_picked, "status": status
	}))
	_graceful_shutdown(0 if ok else 1)
