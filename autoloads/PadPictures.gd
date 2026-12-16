extends RefCounted
## Original control illustrations. Pack the artwork once as a bitmap fallback
## so buttons, rich text, labels and draw_string all measure the same image.
## The private slots are for display only, never bindings or saved data.
const BASE := 0xE900
const EM := 44
const CELL := 64
const TILE := 144
const LIMIT := 128
const LABELS := [
	["A","B","X","Y","RB","Menu","LB","LT","RT","RS"],
	["Cross","Circle","Square","Triangle","R1","Options","L1","L2","R2","R3"],
	["MonoB","MonoA","MonoY","MonoX","R","+","L","ZL","ZR","RS"],
	["SenseCross","SenseCircle","SenseSquare","SenseTriangle","R1","Options","L1","L2","R2","R3"],
	["MonoA","MonoB","MonoX","MonoY","R1","Menu","L1","L2","R2","RS"],
	["South","East","West","North","RB","Menu","LB","LT","RT","RS"],
]
const DUALSENSE := 3
const DECK := 4
const NEUTRAL := 5
const COLORS := {
	"A":"#87ED64", "B":"#FF635C", "X":"#63BFFF", "Y":"#FFDD44",
	"Cross":"#73BBFF", "Circle":"#FF6A71", "Square":"#FF9BD7", "Triangle":"#62E5C0",
}
const COMMON := ["D-pad","horizontal","vertical","LS"]
const INK := "#171A21"
const PAPER := "#FFF8E9"
const MARKS := {
	"Return":"M12 -11 V3 H-12 M-4 -5 L-12 3 L-4 11",
	"E":"M8 -13 H-8 V13 H8 M-8 0 H6", "F":"M8 -13 H-8 V13 M-8 0 H6",
	"N":"M-9 13 V-13 L9 13 V-13", "P":"M-8 13 V-13 H0 C13 -13 13 1 0 1 H-8",
	"C":"M8 -9 C-15 -27 -15 27 8 9", "U":"M-9 -13 V5 C-9 16 9 16 9 5 V-13",
	"D":"M-8 -13 V13 H-3 C14 13 14 -13 -3 -13 Z", "0":"M0 -13 C-12 -13 -12 13 0 13 C12 13 12 -13 0 -13 Z",
	"Q":"M0 -13 C-14 -13 -14 13 0 13 C14 13 14 -13 0 -13 Z M3 6 L12 15",
	"G":"M8 -9 C-15 -27 -15 27 8 10 V1 H2",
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
# One cap per action, including the wide keys. Use paths for the legends so
# the key artwork never changes shape when the locale or UI font changes.
const DESKTOP := ["Enter", "Esc", "X", "Y", "E", "F10", "Q", "PageUp", "PageDown", "N",
	"A", "F", "P", "Return", "Space", "horizontal", "vertical", "D-pad"]
const KEY_WORDS := {"Enter":"ENTER", "Esc":"ESC", "PageUp":"PGUP", "PageDown":"PGDN", "Space":"SPACE"}
const MOUSE := ["MouseLeft","MouseWheel"]


static func _key_span(key: String) -> int:
	if key == "Return": return 62
	if key == "D-pad": return 128
	if key == "horizontal": return 116
	if key == "vertical": return 52
	var word: String = KEY_WORDS.get(key,key)
	return maxi(62, word.length() * 22 + 24)


static func _cap(w: int, h: int) -> String:
	var shell := '<rect x="-%d" y="-%d" width="%d" height="%d" rx="8"' % [w/2,h/2,w,h]
	return shell + ' fill="#ACADB1" stroke="#151820" stroke-width="3"/>' + \
		shell + ' transform="scale(.94 .89) translate(0 -2)" fill="#FFF8E9"/>'


static func _arrows(axis: String) -> String:
	var pair := axis == "horizontal"
	var cap := _cap(50 if pair else 36,52 if pair else 26)
	var arrow := '<path transform="scale(%s)" stroke="#171A21" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round" fill="none" d="M0 11 V-13 M-10 -3 L0 -13 L10 -3"/>' % ("1" if pair else "0.66")
	var art := ""
	for pos in [[0,-15,0],[0,15,180],[-40,15,-90],[40,15,90]]:
		if (pair and pos[0] == 0) or (axis == "vertical" and pos[0] != 0): continue
		var x: int = signi(pos[0])*28 if pair else pos[0]
		art += '<g transform="translate(%d %d)">%s<g transform="rotate(%d)">%s</g></g>' % [x,0 if pair else pos[1],cap,pos[2],arrow]
	return art


static func _keycap(key: String) -> String:
	if key == "Return": return _cap(54,54) + _mark(key,INK)
	if key in ["D-pad","horizontal","vertical"]: return _arrows(key)
	var word: String = KEY_WORDS.get(key,key)
	var art := _cap(_key_span(key)-8,54)
	var scale := "1.04" if word.length() == 1 else ".82 .97"
	for i in word.length():
		art += '<g transform="translate(%d -2) scale(%s)">%s</g>' % [
			(2*i+1-word.length())*11,scale,_mark(word[i],INK)]
	return art


static func _mouse(key: String) -> String:
	var shell := '<rect x="-21" y="-28" width="42" height="56" rx="19" fill="#1A1D24" stroke="#FFF8E9" stroke-width="3.6"/>'
	if key == "MouseLeft":
		shell += '<path d="M-2 -26 Q-19 -26 -19 -8 V-2 H-2 Z" fill="#FFD465"/>'
	shell += '<path d="M0 -27 V0 M-20 0 H20" fill="none" stroke="#FFF8E9" stroke-width="2.6"/>'
	if key == "MouseWheel":
		return shell + '<rect x="-6" y="-19" width="12" height="19" rx="5" fill="#FFD465" stroke="#171A21" stroke-width="2"/><path d="M26 -5 L33 -17 L40 -5 Z M26 5 L33 17 L40 5 Z" fill="#FFD465"/>'
	return shell + '<rect x="-3" y="-20" width="6" height="14" rx="3" fill="#FFF8E9" stroke="#171A21" stroke-width="2"/>'


static var _sheet: FontFile
static var _keys: Array = []


static func picture(name: String) -> String:
	var i := _ordered().find(name)
	assert(i >= 0 and i < LIMIT, "Unknown controller icon " + name)
	return String.chr(BASE + i)


static func _ordered() -> Array:
	if not _keys.is_empty(): return _keys
	var names := COMMON.duplicate()
	for family in LABELS:
		for key in family:
			if not names.has(key): names.append(key)
	for key in DESKTOP: names.append("Key"+key)
	names.append_array(MOUSE)
	_keys = names
	return names


static func _mark(key: String, ink: String) -> String:
	return '<path fill="none" stroke="%s" stroke-width="5.3" stroke-linecap="round" stroke-linejoin="round" d="%s"/>' % [ink, MARKS[key]]


static func _art(key: String) -> String:
	if key.begins_with("Key"): return _keycap(key.substr(3))
	if key in MOUSE: return _mouse(key)
	var light := 'fill="%s" stroke="%s" stroke-width="2.5"' % [PAPER, INK]
	var dark := 'fill="%s" stroke="%s" stroke-width="3.5"' % [INK, PAPER]
	var cluster := {"South":[0,17], "East":[17,0], "West":[-17,0], "North":[0,-17]}
	if cluster.has(key):
		var drawing := ""
		for side in cluster:
			var at: Array = cluster[side]
			if side == key:
				drawing += '<circle cx="%d" cy="%d" r="13" fill="#FFD465" stroke="#171A21" stroke-width="2.5"/>' % at
			else:
				drawing += '<circle cx="%d" cy="%d" r="8" fill="#171A21" stroke="#E5E7EB" stroke-width="3"/>' % at
		return drawing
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
	if key.begins_with("Sense"):
		return '<circle r="29" fill="#E9EDF2" stroke="#616876" stroke-width="2.6"/><circle r="25" fill="none" stroke="#FFFFFF" stroke-width="2"/>' + _mark(key.substr(5), "#313745")
	if key.begins_with("Mono") or COLORS.has(key):
		var color: String = COLORS.get(key, "#FFFFFF")
		var face := '<circle r="28" fill="#151820" stroke="#E3E4E7" stroke-width="2.8"/>'
		face += '<path d="M-18 -17 Q0 -30 18 -17" fill="none" stroke="#535862" stroke-width="2.5"/>'
		return face + '<g transform="scale(1.09)">' + _mark(key.trim_prefix("Mono"), color) + '</g>'
	var rim := '<circle r="28" %s/><circle r="24" fill="none" stroke="#C4BCAA" stroke-width="1.7"/>' % light
	return rim + _mark(key, INK)


static func _pair(key: String, scale: float) -> String:
	return '<g transform="scale(%s)"><g transform="translate(-14 0)">%s</g><g transform="translate(14 0)">%s</g></g>' % [
		scale, _mark(key[0], INK), _mark(key[1], INK)]


static func sheet() -> FontFile:
	if _sheet != null: return _sheet
	var names := _ordered()
	var atlas := Image.create(8 * TILE, ceili(names.size()/8.0) * CELL, false, Image.FORMAT_RGBA8)
	var size := Vector2i(EM, 0)
	var font := FontFile.new()
	font.fixed_size = EM
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	font.set_cache_ascent(0, EM, 45)
	font.set_cache_descent(0, EM, 15)
	for i in names.size():
		var icon := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="64" viewBox="-72 -32 144 64">%s</svg>' % _art(names[i])
		if icon.load_svg_from_string(svg) != OK:
			push_error("Invalid pad artwork " + names[i])
			continue
		var at := Vector2i(i % 8 * TILE, floori(i / 8.0) * CELL)
		atlas.blit_rect(icon, Rect2i(0, 0, TILE, CELL), at)
		var span := 80 if names[i] in ["L","R","L1","R1","LB","RB"] else 66
		if names[i].begins_with("Key"): span = _key_span(names[i].substr(3))
		elif names[i] in MOUSE: span = 76 if names[i] == "MouseWheel" else 56
		font.set_glyph_advance(0, EM, BASE + i, Vector2(span, 0))
		font.set_glyph_offset(0, size, BASE + i, Vector2((span - TILE) * 0.5, -46))
		font.set_glyph_size(0, size, BASE + i, Vector2(TILE, CELL))
		font.set_glyph_uv_rect(0, size, BASE + i, Rect2(at, Vector2(TILE, CELL)))
		font.set_glyph_texture_idx(0, size, BASE + i, 0)
	font.set_texture_image(0, size, 0, atlas)
	_sheet = font
	return font
