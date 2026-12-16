extends TextureRect
## The studio has one desk. The three illustrations share the same sewn binding
## and page coordinates. Keep those coordinates for both the ink and the paper.
const DESK := preload("res://assets/interaction/studio_desk_clear_v1.png")
const CANVAS := Vector2(1280, 800)
const BOOK_CENTER := Vector2(692, 500)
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

var spread := Control.new()
var book := Polygon2D.new()
var writing := false


func _init(art: Texture2D, close_up: bool, grade: Material = null) -> void:
	name = "StudioDesk"
	texture = DESK
	material = grade
	writing = close_up
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = CANVAS
	spread.name = "Spread"
	spread.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spread.size = CANVAS
	spread.scale = Vector2.ONE * BOOK_SCALE
	spread.position = REST - BOOK_CENTER * BOOK_SCALE
	add_child(spread)
	# The task lamp is on the left. A narrow contact shadow follows the cover.
	for offset in [Vector2(12, 12), Vector2(5, 6), Vector2(2, 2)]:
		var shade := Polygon2D.new()
		shade.polygon = EDGE
		shade.position = offset
		shade.color = Color(0.07, 0.035, 0.01, 0.26)
		shade.antialiased = true
		spread.add_child(shade)
	book.name = "HandsOnArtwork"
	book.polygon = EDGE
	book.uv = EDGE
	book.texture = art
	book.material = grade
	book.antialiased = true
	spread.add_child(book)
	# Light falls from the left edge of this desk, including on older paper.
	var falloff := Polygon2D.new()
	falloff.polygon = EDGE
	var tones := PackedColorArray()
	for point: Vector2 in EDGE:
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
	# Cut to the left page. Never shrink handwriting to the settlement preview.
	var zoom := maxf(cover, minf(area.x / 940.0, area.y / 640.0) / BOOK_SCALE)
	scale = Vector2.ONE * zoom
	var focus := spread.position + Vector2(435, 504) * BOOK_SCALE
	position = (area * Vector2(0.5, 0.475) - focus * zoom).clamp(area - CANVAS * zoom, Vector2.ZERO)
