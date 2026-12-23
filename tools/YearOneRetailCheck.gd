extends "res://tools/FullGameRuntimeTrace.gd"
## A second engine process opens a genuine demo save from a fresh retail title.

const FLAVOR := preload("res://systems/BuildFlavor.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")


func _ready() -> void:
	var passed := await _check_transfer()
	if passed:
		print("YEAR_ONE_RETAIL_CONTINUE_OK")
	else:
		push_error("Year-one retail transfer failed (%s)" % OS.get_environment("YEAR_ONE_CHECK_LOCALE"))
	await _graceful_shutdown(0 if passed else 1)


func _check_transfer() -> bool:
	var own := OS.get_user_data_dir()
	var other := OS.get_environment("YEAR_ONE_SOURCE_QA")
	var pattern := RegEx.create_from_string("^GangnamDream_StoryNameplateQA_[0-9a-f]{32}$")
	if FLAVOR.build_flavor_id() != "full" or pattern.search(other) == null \
			or own.get_file() == other or own.get_file() != OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE") \
			or pattern.search(own.get_file()) == null or SaveManager.has_save(0):
		return false
	var inbox := FLAVOR.year_one_import_directory()
	if inbox.get_base_dir() != own or DirAccess.make_dir_absolute(inbox) != OK:
		return false
	var demo := own.get_base_dir().path_join(other)
	var midgame := OS.get_environment("YEAR_ONE_TEST_MIDGAME") == "1"
	var source_slot := 2 if midgame else 0
	var filename := SaveManager.slot_path(source_slot).get_file()
	var locale := OS.get_environment("YEAR_ONE_CHECK_LOCALE")
	_set_language(locale)
	# English has an existing retail autosave. It collides with a finished
	# demo but not a manual save. Also cover a collision in the manual slot.
	var prior_slot := 0 if locale == "en" else -1
	if midgame and locale == "zh-CN":
		prior_slot = source_slot
	if prior_slot >= 0 and not SaveManager.save_game(prior_slot):
		return false
	var old_hash := FileAccess.get_sha256(SaveManager.slot_path(prior_slot)) if prior_slot >= 0 else ""
	for slot in range(SaveManager.SLOT_COUNT + 1):
		if midgame and slot != source_slot:
			continue
		for suffix: String in ["", ".bak"]:
			var name := SaveManager.slot_path(slot).get_file() + suffix
			var source := demo.path_join(name)
			if FileAccess.file_exists(source) and DirAccess.copy_absolute(source, inbox.path_join(name)) != OK:
				return false
	var demo_file := inbox.path_join(filename)
	var original_hash := FileAccess.get_sha256(demo_file)
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(demo_file))
	# The autosave sidecar is the genuine W48 still awaiting its last input.
	# Import it first, then put the finished checkpoint in that same inbox slot.
	var partial_hash := ""
	if locale == "zh-TW" and not midgame:
		var backup := demo_file + ".bak"
		if not FileAccess.file_exists(backup) or DirAccess.copy_absolute(backup, demo_file) != OK:
			return false
		SaveManager.import_year_one_demo_slots()
		var earlier := SaveManager.get_save_info(0)
		if not earlier.get("from_year_one_demo", false) or earlier.get("demo_import_finished", true):
			return false
		partial_hash = FileAccess.get_sha256(SaveManager.slot_path(0))
		if DirAccess.copy_absolute(demo.path_join(filename), demo_file) != OK:
			return false
	var menu := preload("res://scenes/StartMenu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(menu)
	await get_tree().process_frame
	get_tree().current_scene = menu
	await get_tree().create_timer(0.3).timeout
	await _send_key(KEY_ENTER)
	await get_tree().create_timer(0.38).timeout
	var collision := prior_slot == source_slot or not partial_hash.is_empty()
	var slot: int = SaveManager.SLOT_COUNT if collision else source_slot
	var target := SaveManager.slot_path(slot)
	if not FileAccess.file_exists(target):
		push_error("Expected demo slot %d in retail slot %d (prior slot %d)" % [source_slot, slot, prior_slot])
		return false
	var imported: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(target))
	if original.state != imported.state or original.resume != imported.resume \
			or original.get("metadata") != imported.get("metadata") or imported.build_flavor != "full" \
			or imported.get("year_one_demo_source_slot", -1) != source_slot or imported.slot != slot \
			or not SaveManager.get_save_info(slot).get("from_year_one_demo", false):
		return false
	var before_retry := _save_hashes()
	if not SaveManager.import_year_one_demo_slots().is_empty() or before_retry != _save_hashes():
		return false
	if midgame and before_retry.size() != (2 if prior_slot >= 0 else 1):
		return false
	if not partial_hash.is_empty():
		if FileAccess.get_sha256(SaveManager.slot_path(0)) != partial_hash or menu._latest_save_slot() != slot \
				or not SaveManager.get_save_info(slot).get("demo_import_finished", false) or SaveManager.has_save(slot - 1):
			return false
		print("DEMO_IMPORT_UPGRADE_OK partial_preserved=1 completed=1 duplicates=0")
	if prior_slot >= 0:
		if menu._latest_save_slot() != prior_slot or FileAccess.get_sha256(SaveManager.slot_path(prior_slot)) != old_hash \
				or menu._latest_save_slot(true) != slot or (collision and SaveManager.has_save(slot - 1)):
			return false
		var secondary := menu.find_child("ResumeImportedDemo", true, false) as Button
		if not _button_is_usable(secondary) or secondary.has_focus():
			return false
		await _send_key(KEY_DOWN)
		if not secondary.has_focus():
			return false
		await _send_key(KEY_ENTER)
	else:
		var button: Button = get_viewport().gui_get_focus_owner()
		if not is_instance_valid(button) or button.text != LocaleManager.ui("데모에서 이어하기", "Continue from demo"):
			return false
		await _activate_button(button)
	for frame in range(900):
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if not is_instance_valid(scene) or scene.get_script() == null or scene.get_script().resource_path != "res://scenes/StoryMode.gd":
			continue
		if scene._current.is_empty():
			continue
		if midgame:
			if GameState.turn != int(original.state.turn) or int(original.state.turn) >= 48 \
					or scene._current.get("id") != original.resume.get("event_id") \
					or GameState.money != original.state.money or FileAccess.get_sha256(demo_file) != original_hash:
				return false
			print("YEAR_ONE_RETAIL_MIDGAME locale=", locale, " week=", GameState.turn, " scene=", scene._current.get("id"), " slot=", slot, " prior=", prior_slot)
			return true
		var flow := FLOW.snapshot()
		var old: Dictionary = original.state.flags[FLOW.STATE_KEY]
		if not FLOW.valid_session() or FLOW.last_turn() != 240 or GameState.turn != 49 \
				or flow.last_completed_turn != 48 or flow.completed_turns != old.completed_turns \
				or flow.read_receipts.get("48") != old.read_receipts.get("48") \
				or GameState.flags.get("free_gamble_visits") != original.state.flags.get("free_gamble_visits") \
				or GameState.flags.get("free_activity_cash") != original.state.flags.get("free_activity_cash") \
				or GameState.flags.full_story_month_cash_view.acknowledged_turn != 48 \
				or FileAccess.get_sha256(demo_file) != original_hash:
			return false
		print("YEAR_ONE_RETAIL_OPEN locale=", locale, " W49 scene=", scene._current.get("id"))
		return true
	return false


func _save_hashes() -> Dictionary:
	var hashes := {}
	for slot in range(SaveManager.SLOT_COUNT + 1):
		var path := SaveManager.slot_path(slot)
		if FileAccess.file_exists(path):
			hashes[slot] = FileAccess.get_sha256(path)
	return hashes
