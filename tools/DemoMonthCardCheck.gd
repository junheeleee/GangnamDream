extends Node
## Exercise the shipped month card in each locale, including February's detail view.
const DEMO := preload("res://playtests/order124/StoryChoiceM1M6Playtest.tscn")

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	var demo = DEMO.instantiate()
	add_child(demo)
	await get_tree().process_frame
	if not demo._public_demo:
		push_error("Month card check needs public demo isolation")
		get_tree().quit(1)
		return
	var directory := OS.get_environment("MONTH_CARD_CAPTURE")
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		demo._start_new_run()
		for month in range(1, 7):
			demo._session.current_month = month
			demo._session.settlements = [] if month == 1 else [{"month": month - 1}]
			demo._show_transition()
			for node in demo._body.get_children():
				if node.has_signal("details_requested"):
					node.emit_signal("details_requested")
			await get_tree().process_frame
			var heading := demo.find_child("MonthHeading", true, false) as Label
			var expected := LocaleManager.ui_format("%d월", "Month %d", month, month)
			if not heading or not heading.is_visible_in_tree() or heading.text != expected:
				push_error("Missing month heading: %s %d" % [lang, month])
				get_tree().quit(1)
				return
			if month > 1:
				var metrics := []
				for label: Label in demo._body.find_children("*", "Label", true, false):
					if label.is_visible_in_tree():
						metrics.append(label.text)
				for pair in [["순자산","Net worth"], ["현금","Cash"], ["건강","Health"], ["정신력","Mental"]]:
					if LocaleManager.ui(pair[0], pair[1]) not in metrics:
						push_error("Missing month-card metric: %s %s/%d" % [pair[0], lang, month])
						get_tree().quit(1)
						return
			var roots: Array = demo._event_ids_for_month(month).duplicate()
			if month == 1:
				roots.append("story_flashforward")
			elif month == 2:
				roots.append(demo.HANBIT.INTERVIEW)
			elif month == 5:
				roots.append(demo.HANBIT.OFFER)
			elif month == 6:
				roots.append(demo.M6_SOURCE_EVENT_ID)
			for id in roots:
				var title := str(DataRegistry.find_event(id).get("title", "")).strip_edges()
				for label: Label in demo._body.find_children("*", "Label", true, false):
					if label.is_visible_in_tree() and not title.is_empty() and title in label.text:
						push_error("Month card leaked %s in %s/%d" % [title, lang, month])
						get_tree().quit(1)
						return
			if not directory.is_empty():
				await RenderingServer.frame_post_draw
				var frame := get_viewport().get_texture().get_image()
				if frame.save_png(directory.path_join("%s-%02d.png" % [lang, month])) != OK:
					get_tree().quit(1)
					return
	await preload("res://tools/AudioMixClock.gd").stop_and_drain(get_tree())
	print("DEMO_MONTH_CARD_CHECK_OK cards=30 locales=5")
	get_tree().quit()
