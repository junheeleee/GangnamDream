extends PanelContainer
## A single line from the cash ledger, beside the action that settled it.

const READING_BEAT := 1.15
var remaining := 0.0
var action := Label.new()
var amount := Label.new()
var _inset := -1.0
var _beside_speaker := false


func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_top = -92
	offset_bottom = -8
	UIStyle.beat_panel(self, Color("#20201ff5"), Vector4(18, 8, 18, 8))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	for label in [action, amount]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)
	action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action.max_lines_visible = 2
	action.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	action.add_theme_color_override("font_color", Color("#d4ccbf"))
	amount.add_theme_color_override("font_color", Color("#fff6e6"))
	grow_vertical = Control.GROW_DIRECTION_BEGIN


# Narration and cash share a reading edge. Keep the speaker name unobstructed.
func align_to_dialogue(inset: float, beside_speaker: bool) -> void:
	if _inset == inset and _beside_speaker == beside_speaker:
		return
	_inset = inset
	_beside_speaker = beside_speaker
	anchor_left = 0.68 if beside_speaker else 0.0
	anchor_right = 1.0 if beside_speaker else 0.32
	offset_left = -inset + 18.0 if beside_speaker else inset - 18.0
	offset_right = offset_left
	var alignment := HORIZONTAL_ALIGNMENT_RIGHT if beside_speaker else HORIZONTAL_ALIGNMENT_LEFT
	action.horizontal_alignment = alignment
	amount.horizontal_alignment = alignment


func present(event_id: String, choice_index: int, choice_text: String, settled: int) -> void:
	match event_id:
		"arc_temptation_01":
			action.text = LocaleManager.ui("보관함 · 통장과 카드 대금", "Locker · Cash for the bankbook and card")
		"arc_temptation_fallout":
			if choice_index == 0:
				action.text = LocaleManager.ui("은행 창구 · 피해금 반환", "Bank counter · Money returned")
			else:
				action.text = LocaleManager.ui("보관함 · 두 번째 현금 봉투", "Locker · Second cash envelope")
		"cafe_00":
			action.text = LocaleManager.ui("커피 한 잔", "Cup of coffee")
		_:
			action.text = choice_text
	amount.text = LocaleManager.format_whole_won(settled, true)
	if not visible:
		remaining = READING_BEAT
	show()


func advance_reading_time(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)


func clear() -> void:
	hide()
	remaining = 0.0
