extends Control

signal resume_requested

const MOMENTS := {
	"ep4_bus": "일요일 · 편의점 앞",
	"ep4_envelope": "가을 · 봉투를 들고 간 날",
	"ep4_bill": "토요일 · 만 원짜리 한 장",
	"ep4_tuna": "처음부터 다시 읽기",
}
var _leaving := false


func _ready() -> void:
	var reading := has_meta("reading")
	var view := TextureRect.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.texture = ImageRegistry.load_texture(ImageRegistry.get_background("convenience_night_dry"))
	view.modulate = Color(0.28, 0.28, 0.32)
	add_child(view)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 420
	list.add_theme_constant_override("separation", 12)
	center.add_child(list)
	list.add_child(UIStyle.make_label("다시 볼 장면" if reading else "다은  ·  첫 만남", 18,
		UIStyle.C_ACCENT_GOLD, false, HORIZONTAL_ALIGNMENT_CENTER))
	list.add_child(UIStyle.make_label("새벽 두 시의 손님", 34, UIStyle.C_TEXT_PRIMARY, true,
		HORIZONTAL_ALIGNMENT_CENTER))
	list.add_spacer(false).custom_minimum_size.y = 14
	var buttons: Array[Button] = []
	if reading:
		_add_option(list, buttons, "계속 읽기", resume_requested.emit)
	for key: String in MOMENTS:
		if key == "ep4_tuna" or get_tree().has_meta(key):
			_add_option(list, buttons, MOMENTS[key], _restart.bind(key))
	if not reading:
		_add_option(list, buttons, "게임 종료", _quit)
		BGMPlayer.enter_ambient_bed()
		BGMPlayer.set_ambience("convenience")
		SceneTransition.fade_in(true)
	for i in buttons.size():
		var button := buttons[i]
		button.focus_neighbor_top = buttons[maxi(0, i - 1)].get_path()
		button.focus_neighbor_bottom = buttons[mini(buttons.size() - 1, i + 1)].get_path()
	buttons[0].call_deferred("grab_focus")


func _add_option(list: VBoxContainer, buttons: Array[Button], label: String, action: Callable) -> void:
	var button := UIStyle.make_button(label, UIStyle.C_BG_PANEL, 20)
	button.custom_minimum_size.y = 56
	button.pressed.connect(action)
	list.add_child(button)
	buttons.append(button)


func _restart(point: String) -> void:
	if _leaving:
		return
	_leaving = true
	get_tree().set_meta("ep4_start", point)
	SceneTransition.go("res://ep4/Episode.tscn", true)


func _quit() -> void:
	if _leaving:
		return
	_leaving = true
	process_mode = Node.PROCESS_MODE_DISABLED
	BGMPlayer.stop()
	AudioManager.stop_gamepad_vibration()
	for cue in ["ink_move", "ink_confirm", "ink_close", "ink_decision"]:
		AudioManager.stop_sound(cue)
	# Like the title menu, let the audio mixer process the stop before quitting.
	var tree := get_tree()
	var buffer := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	var end := Time.get_ticks_msec() + clampi(ceili(2000.0 * buffer) + 25, 60, 200)
	while Time.get_ticks_msec() < end:
		await tree.process_frame
	tree.quit()
