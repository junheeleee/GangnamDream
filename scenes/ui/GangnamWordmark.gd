class_name GangnamWordmark
extends VBoxContainer

const KOREAN := preload("res://assets/branding/gangnam_dream_ko.svg")
const LATIN := preload("res://assets/branding/gangnam_dream_en.svg")

var _mark := TextureRect.new()


func _init(font_size: int = 66, subtitle: String = "", language: String = "") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var korean := (LocaleManager.language if language.is_empty() else language) == "ko"
	_mark.texture = KOREAN if korean else LATIN
	_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_mark)
	var width := font_size * (3.8 if korean else 4.65)
	var natural := _mark.texture.get_size()
	_mark.custom_minimum_size = Vector2(width, width * natural.y / natural.x)
	if not subtitle.is_empty():
		var caption := Label.new()
		caption.text = subtitle
		caption.add_theme_font_override("font", FontKit.ui_regular())
		caption.add_theme_font_size_override("font_size", clampi(font_size / 5, 7, 11))
		caption.add_theme_color_override("font_color", Color("#8e98a4"))
		add_child(caption)


## Store art uses the same tightly cropped outlines at the size of its safe area.
func fit_inside(bounds: Vector2) -> void:
	var natural := _mark.texture.get_size()
	_mark.custom_minimum_size = (natural * minf(bounds.x / natural.x, bounds.y / natural.y)).floor()
