extends RefCounted
## Original control illustrations. Pack the artwork once as a bitmap fallback
## so buttons, rich text, labels and draw_string all measure the same image.
## The private slots are for display only, never bindings or saved data.
const BASE := 0xE900
const EM := 44
const CELL := 64
const LABELS := [
	["A","B","X","Y","RB","Menu","LB","LT","RT","RS"],
	["Cross","Circle","Square","Triangle","R1","Options","L1","L2","R2","R3"],
	["B","A","Y","X","R","+","L","ZL","ZR","RS"],
]
const COMMON := ["D-pad","horizontal","vertical","LS"]
const INK := "#171A21"
const PAPER := "#FFF8E9"
const MARKS := {
	"A":"M-12 13 L0 -13 L12 13 M-7 4 H7",
	"B":"M-9 0 H1 C13 0 13 -13 1 -13 H-9 V13 H2 C15 13 15 0 1 0",
	"X":"M-10 -13 L10 13 M10 -13 L-10 13",
	"Y":"M-11 -13 L0 1 L11 -13 M0 1 V13",
	"Cross":"M-12 -12 L12 12 M12 -12 L-12 12",
	"Circle":"M0 -15 A15 15 0 1 1 -0.1 -15",
	"Square":"M-13 -13 H13 V13 H-13 Z",
	"Triangle":"M0 -16 L16 12 H-16 Z",
	"L":"M-8 -13 V13 H8", "T":"M-10 -13 H10 M0 -13 V13",
	"R":"M-9 13 V-13 H0 C13 -13 13 1 0 1 H-9 M0 1 L10 13",
	"1":"M-6 -8 L1 -13 V13 M-6 13 H8",
	"2":"M-9 -7 C-7 -17 10 -16 9 -6 C9 0 -6 5 -9 13 H10",
	"Z":"M-9 -13 H9 L-9 13 H9",
	"3":"M-9 -13 H9 L-3 -2 C14 -5 12 19 -9 11",
	"S":"M9 -10 C-5 -20 -18 -3 0 0 C18 3 5 20 -9 10",
	"Menu":"M-13 -10 H13 M-13 0 H13 M-13 10 H13",
	"Options":"M-11 -22 L-8 -15 M0 -25 V-17 M11 -22 L8 -15 M-5 2 A5 5 0 1 1 5 2 V12 A5 5 0 1 1 -5 12 Z",
}
static var _sheet: FontFile
static var _keys: Array = []


static func picture(name: String) -> String:
	return String.chr(BASE + _ordered().find(name))


static func _ordered() -> Array:
	if not _keys.is_empty(): return _keys
	var names := COMMON.duplicate()
	for family in LABELS:
		for key in family:
			if not names.has(key): names.append(key)
	_keys = names
	return names


static func _mark(key: String, ink: String) -> String:
	return '<path fill="none" stroke="%s" stroke-width="5.3" stroke-linecap="round" stroke-linejoin="round" d="%s"/>' % [ink, MARKS[key]]


static func _art(key: String) -> String:
	var light := 'fill="%s" stroke="%s" stroke-width="2.5"' % [PAPER, INK]
	var dark := 'fill="%s" stroke="%s" stroke-width="3.5"' % [INK, PAPER]
	if key == "+":
		return '<path %s d="M-7 -25 H7 V-7 H25 V7 H7 V25 H-7 V7 H-25 V-7 H-7 Z"/>' % light
	if key in ["D-pad","horizontal","vertical"]:
		var cross := '<path %s stroke-linejoin="round" d="M-10 -27 H10 V-10 H27 V10 H10 V27 H-10 V10 H-27 V-10 H-10 Z"/>' % dark
		var arrows := '<path fill="%s" d="M-23 0 L-7 -8 V8 Z M23 0 L7 -8 V8 Z"/>' % PAPER
		return cross + (arrows if key != "vertical" else "") + ('<g transform="rotate(90)">' + arrows + '</g>' if key != "horizontal" else "")
	if key in ["R3","LS","RS"]:
		var stick := '<ellipse cx="0" cy="7" rx="27" ry="21" %s/><ellipse rx="25" ry="20" %s/>' % [dark, light]
		if key != "LS":
			stick += '<path d="M-12 -30 H12 L0 -21 Z" fill="%s"/>' % PAPER
		return stick + _pair(key, 0.70)
	if key in ["L1","R1","LB","RB","L","R","L2","R2","LT","RT","ZL","ZR"]:
		var trigger := key[-1] in ["2","T"] or key.begins_with("Z")
		var path := "M-36 16 V-3 Q-36 -20 -9 -20 H30 Q36 -20 36 -14 V16 Q36 20 30 20 H-30 Q-36 20 -36 16Z"
		if trigger: path = "M-30 20 V-5 Q-30 -27 -5 -27 H23 Q30 -27 30 -20 V20 Q30 26 23 26 H-23 Q-30 26 -30 20Z"
		var mirror := -1 if "R" in key else 1
		var cap := '<path transform="scale(%d 1)" %s d="%s"/>' % [mirror, light, path]
		return cap + (_pair(key, 0.92 if trigger else 1.0) if key.length() == 2 else _mark(key, INK))
	if key == "Options":
		return '<rect x="-19" y="-28" width="38" height="56" rx="18" %s/>' % dark + _mark(key, PAPER)
	var rim := '<circle r="28" %s/><circle r="24" fill="none" stroke="#C4BCAA" stroke-width="1.7"/>' % light
	return rim + _mark(key, INK)


static func _pair(key: String, scale: float) -> String:
	return '<g transform="scale(%s)"><g transform="translate(-14 0)">%s</g><g transform="translate(14 0)">%s</g></g>' % [
		scale, _mark(key[0], INK), _mark(key[1], INK)]


static func sheet() -> FontFile:
	if _sheet != null: return _sheet
	var atlas := Image.create(8 * 80, 4 * CELL, false, Image.FORMAT_RGBA8)
	var names := _ordered()
	var size := Vector2i(EM, 0)
	var font := FontFile.new()
	font.fixed_size = EM
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	font.set_cache_ascent(0, EM, 45)
	font.set_cache_descent(0, EM, 15)
	for i in names.size():
		var icon := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="80" height="64" viewBox="-40 -32 80 64">%s</svg>' % _art(names[i])
		if icon.load_svg_from_string(svg) != OK:
			push_error("Invalid pad artwork " + names[i])
			continue
		var at := Vector2i(i % 8 * 80, floori(i / 8.0) * CELL)
		atlas.blit_rect(icon, Rect2i(0, 0, 80, CELL), at)
		var span := 80 if names[i] in ["L","R","L1","R1","LB","RB"] else 66
		font.set_glyph_advance(0, EM, BASE + i, Vector2(span, 0))
		font.set_glyph_offset(0, size, BASE + i, Vector2((span - 80) * 0.5, -46))
		font.set_glyph_size(0, size, BASE + i, Vector2(80, CELL))
		font.set_glyph_uv_rect(0, size, BASE + i, Rect2(at, Vector2(80, CELL)))
		font.set_glyph_texture_idx(0, size, BASE + i, 0)
	font.set_texture_image(0, size, 0, atlas)
	_sheet = font
	return font
