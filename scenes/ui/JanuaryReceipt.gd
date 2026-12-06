extends Control

signal continued
signal details_requested

## 월말 표면(UI 재질 원칙): 회계표 대신 책상 위 영수증 한 컷과 '자세히'.
## 1월은 작성된 캡션을 쓰고, 다른 달은 캡션 없이 달 이름만 둔다(캡션 원고는 Codex).

var continue_button: Button
var details_button: Button
var net_worth_text := ""
var month_number: int = 1

func _ready() -> void:
	name = "JanuaryReceipt"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var desk := TextureRect.new()
	desk.texture = ImageRegistry.load_texture(ImageRegistry.get_background("v2_first_bill_desk_closeup"))
	desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	desk.mouse_filter = MOUSE_FILTER_IGNORE
	desk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(desk)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.TRANSPARENT, Color("#06080beb")])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill_from = Vector2(0.5, 0.4)
	fade.fill_to = Vector2(0.5, 1)
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	column.grow_vertical = GROW_DIRECTION_BEGIN
	column.offset_left = 56
	column.offset_right = -56
	column.offset_top = -48
	column.offset_bottom = -48
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var title := Label.new()
	title.text = _month_title(clampi(month_number, 1, 12))
	title.add_theme_font_override("font", FontKit.ui_bold())
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	var caption := Label.new()
	caption.text = LocaleManager.ui("월세 메모가 영수증 밑으로 밀려 나와 있었다.", "The rent note poked out from under the receipts.")
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 20)
	caption.visible = month_number == 1
	column.add_child(caption)
	if not net_worth_text.is_empty():
		var balance := HBoxContainer.new()
		balance.add_theme_constant_override("separation", 16)
		column.add_child(balance)
		var metric := Label.new()
		metric.text = LocaleManager.ui("순자산", "Net worth")
		metric.add_theme_font_size_override("font_size", 20)
		balance.add_child(metric)
		var amount := Label.new()
		amount.name = "ReceiptNetWorth"
		amount.text = net_worth_text
		amount.add_theme_font_override("font", FontKit.ui_bold())
		amount.add_theme_font_size_override("font_size", 40)
		balance.add_child(amount)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	continue_button = Button.new()
	continue_button.text = LocaleManager.ui("계속", "Continue")
	continue_button.custom_minimum_size = Vector2(176, 48)
	continue_button.pressed.connect(func(): continued.emit())
	row.add_child(continue_button)
	details_button = Button.new()
	details_button.name = "ReceiptDetails"
	details_button.text = LocaleManager.ui("자세히", "Details")
	details_button.custom_minimum_size = Vector2(140, 48)
	details_button.pressed.connect(func(): details_requested.emit())
	row.add_child(details_button)
	continue_button.focus_neighbor_right = continue_button.get_path_to(details_button)
	details_button.focus_neighbor_left = details_button.get_path_to(continue_button)


## Literal calls keep each month visible to the translation inventory.
func _month_title(month: int) -> String:
	match month:
		2: return LocaleManager.ui("2월 말", "End of February")
		3: return LocaleManager.ui("3월 말", "End of March")
		4: return LocaleManager.ui("4월 말", "End of April")
		5: return LocaleManager.ui("5월 말", "End of May")
		6: return LocaleManager.ui("6월 말", "End of June")
		7: return LocaleManager.ui("7월 말", "End of July")
		8: return LocaleManager.ui("8월 말", "End of August")
		9: return LocaleManager.ui("9월 말", "End of September")
		10: return LocaleManager.ui("10월 말", "End of October")
		11: return LocaleManager.ui("11월 말", "End of November")
		12: return LocaleManager.ui("12월 말", "End of December")
	return LocaleManager.ui("1월 말", "End of January")
