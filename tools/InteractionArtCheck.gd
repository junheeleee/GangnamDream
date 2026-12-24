extends Node
## Compare the colour of each insert with crops of its actual establishing shot.
## Sample the neutral indoor Gangnam Ink transfer before spatial grain and edge burn.
const ROOT := "res://assets/interaction/"
const LOCATIONS: JSON = preload("res://content/meta/hands_on_locations.json")
const PHONE_MEDIA := ["feed_car", "feed_home", "feed_honeymoon", "feed_jaehyuk_watch", "feed_jaehyuk_profile", "feed_jaehyuk_uniform"]
const PROPS := preload("res://scenes/ui/FirstYearObjectInsert.gd")
const PHONE := preload("res://scenes/ui/DecisionPhone.gd")
# Objects photographed for a story scene use the light of that specific place.
const STORY_STILLS := {
	PROPS.CUPS: "realestate_office", PROPS.TAG: "convenience_night", PROPS.SCAN: "convenience_night",
	PHONE.RENT_DESK: "goshiwon_room", PHONE.CHAIR: "cafe", PHONE.OFFICE_KEY: "office",
}
const SIZE := Vector2i(160, 100)
# Reframing changes the share of neutral paper or black plastic in a shot.
# Fixed tolerances for every pair: 3 saturation points and 8 reciprocal megakelvin.
const TOLERANCE := Vector2(0.03, 8.0)

func _sample(path: String) -> Image:
	var image := Image.new()
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	var error := image.load_jpg_from_buffer(bytes) if path.ends_with(".jpg") else image.load_png_from_buffer(bytes)
	if error != OK or image.is_empty():
		return null
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	for y in SIZE.y:
		for x in SIZE.x:
			var c := image.get_pixel(x, y)
			var luma := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			c = c.lerp(Color(luma, luma, luma), 0.68)
			image.set_pixel(x, y, Color(pow(c.r, 0.86), pow(c.g, 0.86), pow(c.b, 0.86)) * 1.06)
	return image

func _measure(image: Image, area: Rect2i) -> Vector2:
	var saturation := 0.0
	var rgb := Vector3.ZERO
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var c := image.get_pixel(x, y)
			saturation += c.s
			var linear := c.srgb_to_linear()
			rgb += Vector3(linear.r, linear.g, linear.b)
	# sRGB/D65 -> CIE xy, McCamy apparent CCT for the mean colour.
	var xyz := Vector3(rgb.dot(Vector3(0.4124564, 0.3575761, 0.1804375)),
		rgb.dot(Vector3(0.2126729, 0.7151522, 0.0721750)),
		rgb.dot(Vector3(0.0193339, 0.1191920, 0.9503041)))
	var total := xyz.x + xyz.y + xyz.z
	if total < 0.00001:
		return Vector2(INF, INF)
	var n := (xyz.x / total - 0.3320) / (0.1858 - xyz.y / total)
	var kelvin := ((449.0 * n + 3525.0) * n + 6823.3) * n + 5520.33
	return Vector2(saturation / area.get_area(), 1e6 / kelvin if kelvin > 0 else INF)

func _range(image: Image) -> Rect2:
	var sats: Array[float] = []
	var temps: Array[float] = []
	for y in range(0, SIZE.y, 10):
		for x in range(0, SIZE.x, 10):
			var sample := _measure(image, Rect2i(x, y, 10, 10))
			sats.append(sample.x)
			temps.append(sample.y)
	sats.sort()
	temps.sort()
	# Trim the two extreme patches at either end (e.g. a bare lamp).
	var lo := Vector2(sats[2], temps[2]) - TOLERANCE
	var hi := Vector2(sats[-3], temps[-3]) + TOLERANCE
	return Rect2(lo, hi - lo)

# Projected midlines from the outer page corners of the six 1280x800
# illustrations. Check the actual stitches, not just the desk transform.
const BINDINGS := {
	"notebook": [Vector2(644, 116), Vector2(628, 683)],
	"studio_notebook": [Vector2(646, 304), Vector2(702, 655)],
	"villa_notebook": [Vector2(538, 391), Vector2(633, 665)],
	"apartment_notebook": [Vector2(667, 306), Vector2(760, 705)],
	"gangnam_notebook": [Vector2(619, 357), Vector2(737, 683)],
	"newlywed_notebook": [Vector2(641, 347), Vector2(711, 684)],
}

func _check_binding(id: String, path: String, page: Dictionary, errors: Array[String]) -> void:
	var paper := Image.new()
	if paper.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) != OK or paper.get_size() != Vector2i(1280, 800):
		errors.append("invalid notebook source " + path)
		return
	var top: Vector2 = BINDINGS[id][0]
	var bottom: Vector2 = BINDINGS[id][1]
	if page.baselines.size() < 5:
		errors.append("not enough lines for long journal entries " + path)
	for rule: Array in page.baselines:
		var end := Vector2(rule[1][0], rule[1][1]) * Vector2(paper.get_size())
		if end.y <= top.y or end.y >= bottom.y:
			errors.append("writing off the page " + path)
			continue
		var center := top.lerp(bottom, inverse_lerp(top.y, bottom.y, end.y))
		if end.x + float(page.pen_size) > center.x:
			errors.append("writing reaches the binding " + path)
		# Average over several rows so a horizontal rule or a single speck
		# on a well-worn page cannot stand in for the binding.
		var contrast := 0.0
		for dy in range(-6, 7):
			var y := roundi(end.y) + dy
			var x := roundi(top.lerp(bottom, inverse_lerp(top.y, bottom.y, y)).x)
			var seam := 1.0
			for dx in range(-4, 5):
				seam = minf(seam, paper.get_pixel(x + dx, y).get_luminance())
			var left := paper.get_pixel(x - 20, y).get_luminance()
			var right := paper.get_pixel(x + 20, y).get_luminance()
			contrast += (left + right) * 0.5 - seam
		# In the 18 plates the paper alone reached 0.042 on worn pages.
		# The faintest binding measured 0.097 at the same writing rows.
		if contrast / 13.0 < 0.065:
			errors.append("missing centered binding at row %d in %s" % [roundi(end.y), path])


func _ready() -> void:
	var errors: Array[String] = []
	var used := {}
	var original_plates := {}
	var places: Dictionary = LOCATIONS.data.surface_locations.duplicate()
	var studio := preload("res://scenes/fx/StudioDesk.gd")
	used["studio_desk_clear_v1"] = studio.DESK.resource_path
	places["studio_desk_clear_v1"] = places.studio_notebook
	var home_places: Array = LOCATIONS.data.home_locations.values()
	var books: Array = LOCATIONS.data.home_surfaces.notebook.values()
	books.append("res://assets/interaction/rooftop_ledger.jpg")
	books.append(str(ImageRegistry.BACKGROUNDS["gangnam_boulevard_final_notebook"]))
	var pages: Dictionary = LOCATIONS.data.notebook_pages
	for book: String in books:
		if not pages.has(book.get_file().get_basename()):
			errors.append("missing writing surface " + book)
		for year in range(1, 6):
			var path := ImageRegistry.notebook_art_for_year(book, year)
			var stage := 1 if year < 3 else (3 if year < 5 else 5)
			var id := book.get_file().get_basename()
			var expected := book if stage == 1 else ROOT + "notebook_wear/%s_y%d.jpg" % [id, stage]
			if path != expected or not ResourceLoader.exists(path):
				errors.append("missing painted year %d for %s" % [year, id])
			if id in BINDINGS and year == stage and pages.has(id):
				_check_binding(id, path, pages[id], errors)
			if id in studio.ROOMS and year in [1, 3, 5]:
				var paper_path: String = expected.replace(id, "studio_notebook")
				var room_path: String = studio.DESK.resource_path if id == "studio_notebook" else expected
				for close_up in [false, true]:
					var desk := studio.for_room(id, load(path), year, close_up) as TextureRect
					var paper := desk.get_node("Spread/HandsOnArtwork") as Polygon2D
					var plate := desk.texture
					if id != "studio_notebook":
						var backdrop := desk.get_node("Room") as Polygon2D
						plate = backdrop.texture
						if desk.texture != null or backdrop.uv[2].y > 280 or backdrop.polygon[2] != desk.get_node("Desktop").polygon[1]:
							errors.append("second notebook visible during fade " + path)
					if plate.resource_path != room_path or paper.texture.resource_path != paper_path \
							or paper.polygon != studio.outline() or paper.uv != PackedVector2Array(studio.EDGE):
						errors.append("desk, paper or binding differs for " + path)
					var spread := paper.get_parent() as Control
					var fold := spread.get_transform() * studio.on_desk(studio.HINGE_TOP)
					if id != "studio_notebook" and (absf(fold.x - 640) > 1 or not desk.has_node("Desktop")):
						errors.append("wrong page center for " + path)
					desk.free()
			if year == 3 or year == 5:
				var key := path.get_file().get_basename()
				used[key] = path
				places[key] = places[id]
				original_plates[key] = book
	# An open A5 book is roughly twice the length of the 14 cm pen in this view.
	var shape := studio.outline()
	var limits := Rect2(shape[0], Vector2.ZERO)
	for vertex in shape:
		limits = limits.expand(vertex)
	# Measure across the actual cover along three horizontal scan lines.
	for y in [345.0, 496.0, 640.0]:
		var depth := inverse_lerp(studio.HINGE_TOP.y, studio.HINGE_FOOT.y, y)
		var seam := studio.on_desk(studio.HINGE_TOP.lerp(studio.HINGE_FOOT, depth)).x
		var widths := Vector2.ZERO
		for i in shape.size():
			var a := shape[i]
			var b := shape[(i + 1) % shape.size()]
			if y < minf(a.y, b.y) or y >= maxf(a.y, b.y): continue
			var edge := lerpf(a.x, b.x, inverse_lerp(a.y, b.y, y))
			widths = widths.max(Vector2(seam - edge, edge - seam))
		widths *= studio.BOOK_SCALE
		print("STUDIO_LEAVES ", y, " ", widths)
		if widths.x < 145 or absf(widths.x - widths.y) > 2:
			errors.append("studio page widths disagree at " + str(y))
	var pen := Vector2(1049, 410).distance_to(Vector2(1211, 524))
	var ratio := limits.size.x * studio.BOOK_SCALE / pen
	if ratio < 1.85 or ratio > 2.45:
		errors.append("studio notebook/pen scale drifted")
	var writing: Dictionary = studio.writing_page(pages.studio_notebook)
	for row in writing.baselines:
		for point in row:
			var pos := Vector2(point[0], point[1]) * studio.CANVAS
			if pos.x + float(writing.pen_size) > studio.BOOK_CENTER.x or not Geometry2D.is_point_in_polygon(pos, shape):
				errors.append("studio writing off paper")
	for family: Dictionary in LOCATIONS.data.home_surfaces.values():
		for home: String in LOCATIONS.data.home_locations:
			if not family.has(home) or places.get(str(family[home]).get_file().get_basename()) != LOCATIONS.data.home_locations[home]:
				errors.append("missing or mismatched home variant " + str(home))
	for row: Dictionary in preload("res://content/meta/hands_on_beats.json").data:
		for key in ["backdrop_path", "result_art"]:
			if row.params.has(key):
				used[str(row.params[key]).get_file().get_basename()] = str(row.params[key])
		var extra: Array = row.get("event_backdrops", {}).values()
		extra.append_array(row.get("choice_backdrops", {}).values())
		if row.params.has("home_surface"):
			extra.append_array(LOCATIONS.data.home_surfaces[row.params.home_surface].values())
		for path: String in extra:
			used[path.get_file().get_basename()] = path
	var story_stills := {}
	for texture: Texture2D in STORY_STILLS:
		var id := texture.resource_path.get_file().get_basename()
		story_stills[id] = true
		places[id] = STORY_STILLS[texture]
		used[id] = texture.resource_path
	for file in DirAccess.get_files_at(ROOT):
		if file.ends_with(".jpg") and not (file.get_basename() in places or file.get_basename() in PHONE_MEDIA):
			errors.append("unclassified insert " + file)
	for id in used:
		if not places.has(id):
			errors.append("missing location pair " + str(id))
	for id: String in places:
		var artwork := str(used.get(id, ROOT + id + ".jpg"))
		var reference := str(ImageRegistry.BACKGROUNDS[places[id]])
		var art := _sample(artwork)
		var place := _sample(reference)
		if art == null or place == null or not used.has(id):
			errors.append("missing image or runtime use " + id)
			continue
		var reading := _measure(art, Rect2i(Vector2i.ZERO, SIZE))
		var bounds := _range(place)
		# Homes inherit their own lamps. Counter and street inserts keep the neutral safety range.
		var low := bounds.position
		var high := bounds.end
		if not story_stills.has(id) and original_plates.get(id, artwork) != reference and places[id] not in home_places:
			low = low.max(Vector2(0.0, 110.0))
			high = high.min(Vector2(0.14, 170.0))
		if places[id] in home_places:
			var source_span := bounds.size.y - 2.0 * TOLERANCE.y
			var insert_span := _range(art).size.y - 2.0 * TOLERANCE.y
			if insert_span < 0.20 * source_span:
				errors.append("missing local light and shadow colour difference " + id)
		print("INTERACTION_ART_PAIR %s %s sat=%.2f%% range=%.2f..%.2f CCT=%.0fK range=%.0f..%.0fK" % [
			id, places[id], 100 * reading.x, 100 * low.x, 100 * high.x, 1e6 / reading.y, 1e6 / high.y, 1e6 / low.y])
		if not reading.is_finite() or reading.x < low.x or reading.x > high.x or reading.y < low.y or reading.y > high.y:
			errors.append("outside location colour range " + id)
	for error in errors:
		push_error("INTERACTION_ART_FAIL " + error)
	if errors.is_empty():
		print("INTERACTION_ART_CHECK_OK pairs=%d" % places.size())
	get_tree().quit(0 if errors.is_empty() else 1)
