extends SceneTree
## Select a unique public-demo qa_dir_name before the first autoload, including
## when the driver is supplied alongside a packaged executable.

func _init() -> void:
	var qa_dir_name := OS.get_environment("STORY_DEMO_QA_BOOTSTRAP_NAME")
	var pattern := RegEx.create_from_string("^GangnamDream_StoryDemo_RuntimeQA_[0-9a-f]{32}$")
	if pattern.search(qa_dir_name) == null or OS.get_environment("STORY_DEMO_ALLOW_ISOLATED_QA") != "1":
		push_error("STORY_DEMO_INPUT_FAIL invalid qa_dir_name")
		quit(1)
		return
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", qa_dir_name)
	var path := OS.get_user_data_dir()
	if path.get_file() != qa_dir_name or DirAccess.dir_exists_absolute(path) or DirAccess.make_dir_recursive_absolute(path) != OK:
		push_error("STORY_DEMO_INPUT_FAIL fresh qa_dir_name required")
		quit(1)
		return
	call_deferred("_attach")


func _attach() -> void:
	var driver: Script = load(get_script().resource_path.get_base_dir().path_join("StoryDemoInputDriver.gd"))
	if not driver or not driver.can_instantiate():
		quit(1)
		return
	root.add_child(driver.new())
