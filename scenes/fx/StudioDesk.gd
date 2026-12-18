extends TextureRect
## Minjun keeps the same ruled book and pen when he moves. The room is
## selected by the lease, the pages by date, the ink by those same pages.
const HOMES := preload("res://content/meta/hands_on_locations.json")
const ROOMS := ["studio_notebook", "villa_notebook", "apartment_notebook", "gangnam_notebook", "newlywed_notebook"]


static func paper_for_year(year: int) -> String:
	return ImageRegistry.notebook_art_for_year(HOMES.data.home_surfaces.notebook.oneroom, year)


static func for_room(id: String, plate: Texture2D, year: int, close_up: bool, grade: Material = null) -> Control:
	var room: Texture2D = null if id == "studio_notebook" else plate
	var pages: Texture2D = plate if room == null else ImageRegistry.load_texture(paper_for_year(year))
	return new(pages, close_up, grade, room)


const DESK := preload("res://assets/interaction/studio_desk_clear_v1.png")
const CANVAS := Vector2(1280, 800)
const BOOK_CENTER := Vector2(640, 494)
const REST := Vector2(622, 394)
const BOOK_SCALE := 0.39
# Silhouette on the existing 1280 x 800 inserts, including the worn cover.
const EDGE := [
	Vector2(112, 693), Vector2(225, 353), Vector2(235, 337), Vector2(246, 330),
	Vector2(346, 324), Vector2(476, 313), Vector2(578, 307), Vector2(618, 306),
	Vector2(657, 310), Vector2(682, 317),
	Vector2(698, 326), Vector2(715, 316), Vector2(752, 306), Vector2(780, 302),
	Vector2(1004, 284), Vector2(1036, 285), Vector2(1052, 294), Vector2(1268, 605),
	Vector2(1270, 621), Vector2(1264, 628), Vector2(1247, 631), Vector2(869, 667),
	Vector2(800, 676), Vector2(780, 677), Vector2(747, 668), Vector2(683, 665),
	Vector2(644, 669), Vector2(141, 715), Vector2(122, 712), Vector2(113, 705)
]

# Project the two sides of the oblique source onto a desk seen straight on.
# At each depth the spine is the origin. Top and bottom corners in the source
# are at different distances from it on the two sides.
const HINGE_TOP := Vector2(698, 326)
const HINGE_FOOT := Vector2(780, 677)

static func on_desk(point: Vector2) -> Vector2:
	var depth := (point.y - HINGE_TOP.y) / (HINGE_FOOT.y - HINGE_TOP.y)
	var across := point.x - lerpf(HINGE_TOP.x, HINGE_FOOT.x, depth)
	var left := across <= 0.0
	var lean := lerpf(0.056, 0.06, depth) if left else lerpf(0.055, 0.091, depth)
	var y := point.y + across * lean
	var t := clampf((y - 306.0) / 366.0, 0.0, 1.0)
	var source_half := lerpf(459.0, 668.0, t) if left else lerpf(354.0, 504.0, t)
	return Vector2(BOOK_CENTER.x + across * lerpf(394.0, 572.0, t) / source_half, y)


static func outline() -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in EDGE:
		result.append(on_desk(point))
	return result


static func writing_page(source: Dictionary) -> Dictionary:
	var page := source.duplicate(true)
	for rule: Array in page.baselines:
		for point: Array in rule:
			var target := on_desk(Vector2(point[0], point[1]) * CANVAS) / CANVAS
			point[0] = target.x
			point[1] = target.y
	page.pen_size = 36
	return page


var spread := Control.new()
var book := Polygon2D.new()
var writing := false
var center := REST


func _room(plate: Texture2D) -> void:
	texture = null
	center = Vector2(640, 355)
	# Draw only the room above the desktop. An opaque cover alone lets
	# the old, cropped book show through during the handwriting fade.
	const BACK := 247.0
	var room := Polygon2D.new()
	room.name = "Room"
	room.texture = plate
	room.material = material
	room.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1280, 0), Vector2(1280, BACK), Vector2(0, BACK)])
	room.uv = room.polygon
	add_child(room)
	var wood := Polygon2D.new()
	wood.name = "Desktop"
	wood.texture = DESK
	wood.material = material
	wood.polygon = PackedVector2Array([Vector2(0, BACK), Vector2(1280, BACK), CANVAS, Vector2(0, 800)])
	var source := DESK.get_size()
	wood.uv = PackedVector2Array([Vector2(0.058, 0.404) * source, Vector2(1, 0.404) * source,
			Vector2(1, 0.876) * source, Vector2(0.058, 0.876) * source])
	var dark := plate.resource_path.get_file().begins_with("apartment") or plate.resource_path.get_file().begins_with("gangnam")
	wood.color = Color(0.53, 0.61, 0.72) if dark else Color(0.82, 0.81, 0.79)
	add_child(wood)
	var lip := ColorRect.new()
	lip.color = Color(0.84, 0.65, 0.47, 0.32)
	lip.position.y = BACK
	lip.size = Vector2(CANVAS.x, 2)
	lip.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(lip)


func _init(art: Texture2D, close_up: bool, grade: Material = null, plate: Texture2D = null) -> void:
	name = "StudioDesk"
	texture = DESK
	material = grade
	writing = close_up
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = CANVAS
	if plate: _room(plate)
	spread.name = "Spread"
	spread.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spread.size = CANVAS
	spread.scale = Vector2.ONE * BOOK_SCALE
	spread.position = center - BOOK_CENTER * BOOK_SCALE
	add_child(spread)
	var cover := outline()
	# The task lamp is on the left. A narrow contact shadow follows the cover.
	for offset in [Vector2(12, 12), Vector2(5, 6), Vector2(2, 2)]:
		var shade := Polygon2D.new()
		shade.polygon = cover
		shade.position = offset
		shade.color = Color(0.07, 0.035, 0.01, 0.26)
		shade.antialiased = true
		spread.add_child(shade)
	book.name = "HandsOnArtwork"
	book.polygon = cover
	book.uv = EDGE
	# No triangle may cross the stitch, or one page will borrow the other's UVs.
	var top := EDGE.find(HINGE_TOP)
	var foot := EDGE.find(HINGE_FOOT)
	book.polygons = [PackedInt32Array(range(top, foot + 1)),
		PackedInt32Array(range(foot, EDGE.size()) + range(top + 1))]
	book.texture = art
	book.material = grade
	book.antialiased = true
	spread.add_child(book)
	# Light falls from the left edge of this desk, including on older paper.
	var falloff := Polygon2D.new()
	falloff.polygon = cover
	var tones := PackedColorArray()
	for point: Vector2 in cover:
		var distance := smoothstep(280.0, 1190.0, point.x)
		tones.append(Color(0.16, 0.08, 0.03, 0.035 + 0.28 * distance))
	falloff.vertex_colors = tones
	spread.add_child(falloff)


func _ready() -> void:
	get_parent().resized.connect(_frame)
	_frame()


func _frame() -> void:
	var area: Vector2 = get_parent().size
	var cover := maxf(area.x / CANVAS.x, area.y / CANVAS.y)
	if not writing:
		scale = Vector2.ONE * cover
		position = (area - CANVAS * cover) * 0.5
		return
	# Center the fold, keeping both leaves in view even at the writing distance.
	var zoom := maxf(cover, minf(area.x / 1510.0, area.y / 720.0) / BOOK_SCALE)
	scale = Vector2.ONE * zoom
	position = (area * Vector2(0.5, 0.475) - center * zoom).clamp(area - CANVAS * zoom, Vector2.ZERO)
