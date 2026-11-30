extends "res://tools/FullStoryPolicyRun.gd"

## Keep ordinary manual-save payloads while playing a fresh seeded heroine policy.
## Use StoryNameplateBootstrap with a private diagnostic output directory.

var _romance_saved: Dictionary = {}

func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_") \
			or not DirAccess.dir_exists_absolute(OS.get_environment("GANGNAM_ROMANCE_SAVES")):
		push_error("Romance capture requires isolated storage and a fixture output directory.")
		get_tree().quit(1)
		return
	await super()

func _drive_story_choices(story: Node, current: Dictionary) -> void:
	var id := str(current.get("id", ""))
	var buttons := _visible_choice_buttons(story)
	if buttons.size() > 1 and not _romance_saved.has(id) and ("daeun" in id or "jiyeon" in id):
		var context: Dictionary = story.call("build_save_resume_context")
		if context.get("phase") == "choices" and SaveManager.save_game(8, context):
			var target := OS.get_environment("GANGNAM_ROMANCE_SAVES").path_join("%03d-%s.save" % [GameState.turn, id])
			if DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveManager.slot_path(8)), target) == OK:
				_romance_saved[id] = true
	await super(story, current)
