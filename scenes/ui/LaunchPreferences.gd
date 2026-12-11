extends RefCounted
## Title and demo home write the same preferences that StoryMode reads on entry.

static func add_reading(parent: Control) -> OptionButton:
	var text_size := _reading_option(parent, LocaleManager.ui("이야기 본문 크기", "Story text size"), "story_text_size",
		["small", "standard", "large"], [LocaleManager.ui("작게", "Small"),
		LocaleManager.ui("기본", "Default"), LocaleManager.ui("크게", "Large")])
	_reading_option(parent, LocaleManager.ui("출력 속도", "Text Speed"), "story_text_speed",
		["slow", "standard", "fast"], [LocaleManager.ui("느리게", "Slow"),
		LocaleManager.ui("보통", "Normal"), LocaleManager.ui("빠르게", "Fast")])
	return text_size

static func _reading_option(parent: Control, caption: String, setting: String,
		keys: Array, names: Array) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = caption
	row.add_child(label)
	var selector := OptionButton.new()
	selector.name = setting
	selector.custom_minimum_size = Vector2(190, 38)
	var selected: String = str(SaveManager.get_setting(setting, "standard"))
	for option in names:
		selector.add_item(option)
	selector.select(keys.find(selected) if selected in keys else keys.find("standard"))
	selector.item_selected.connect(func(i: int): SaveManager.set_setting(setting, keys[i]))
	row.add_child(selector)
	return selector

static func add_audio(parent: Control) -> void:
	_volume_row(parent, LocaleManager.ui("음악 / 환경음", "Music / Ambience"),
		AudioManager.bgm_volume, AudioManager.set_bgm_volume)
	_volume_row(parent, LocaleManager.ui("효과음", "Sound Effects"),
		AudioManager.master_volume, AudioManager.set_sfx_volume)

static func _volume_row(parent: Control, caption: String, value: float, change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size.x = 150
	row.add_child(label)
	var slider := HSlider.new()
	UIStyle.apply_slider_accent(slider)
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 32
	row.add_child(slider)
	var percent := Label.new()
	percent.text = "%d%%" % roundi(value * 100)
	percent.custom_minimum_size.x = 48
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(percent)
	slider.value_changed.connect(func(level: float):
		percent.text = "%d%%" % roundi(level * 100)
		change.call(level))
