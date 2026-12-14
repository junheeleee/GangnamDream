extends RefCounted
## Keep the original painting outside the illustrated area. The cell index is
## row-major. Rectangles are in pixels on the *original* full-resolution CG.
## A final-year scene has one layer even when viewed from the title screen.
## Instant legend, the prologue, distant silhouettes and other people's faces stay intact.
const REGIONS := {
	"res://assets/cg/ending_balanced_life_v1.png": ["late_a", 0, Rect2i(376, 44, 304, 304)],
	"res://assets/cg/ending_career_burnout_v1.png": ["late_a", 1, Rect2i(332, 0, 304, 304)],
	"res://assets/cg/ending_career_climber_v1.png": ["late_a", 2, Rect2i(720, 0, 288, 288)],
	"res://assets/cg/ending_creator_success_v1.png": ["late_a", 3, Rect2i(588, 0, 392, 392)],
	"res://assets/cg/ending_early_retirement_v1.png": ["late_a", 4, Rect2i(794, 0, 300, 300)],
	"res://assets/cg/ending_full_circle_v1.png": ["late_a", 5, Rect2i(470, 18, 300, 300)],
	"res://assets/cg/ending_gambling_recovery_v2.png": ["late_a", 6, Rect2i(578, 0, 252, 252)],
	"res://assets/cg/ending_gangnam_dream_white_v2.png": ["late_a", 7, Rect2i(600, 0, 240, 240)],
	"res://assets/cg/ending_guardian_v1.png": ["late_a", 8, Rect2i(706, 34, 252, 252)],
	"res://assets/cg/ending_healthy_retirement_v1.png": ["late_b", 0, Rect2i(668, 88, 240, 240)],
	"res://assets/cg/ending_investment_master_v1.png": ["late_b", 1, Rect2i(320, 0, 360, 360)],
	"res://assets/cg/ending_jaehyuk_way_v1.png": ["late_b", 2, Rect2i(594, 82, 148, 148)],
	"res://assets/cg/ending_jiyeon_man_v2.png": ["late_b", 3, Rect2i(372, 72, 256, 256)],
	"res://assets/cg/ending_late_call_v1.png": ["late_b", 4, Rect2i(400, 44, 304, 304)],
	"res://assets/cg/ending_lonely_rich_v1.png": ["late_b", 5, Rect2i(260, 120, 192, 192)],
	"res://assets/cg/ending_ordinary_life_v1.png": ["late_b", 6, Rect2i(244, 4, 328, 328)],
	"res://assets/cg/ending_orthodox_pinnacle_v1.png": ["late_b", 7, Rect2i(768, 36, 296, 296)],
	"res://assets/cg/ending_political_fix_v1.png": ["late_b", 8, Rect2i(324, 0, 248, 248)],
	"res://assets/cg/ending_reputation_legend_v1.png": ["late_c", 0, Rect2i(454, 0, 316, 316)],
	"res://assets/cg/ending_sangchul_reckoning_v1.png": ["late_c", 1, Rect2i(352, 0, 344, 344)],
	"res://assets/cg/ending_second_love_v1.png": ["late_c", 2, Rect2i(798, 14, 292, 292)],
	"res://assets/cg/ending_stable_success_v1.png": ["late_c", 3, Rect2i(620, 28, 280, 280)],
	"res://assets/cg/ending_startup_exit_v1.png": ["late_c", 4, Rect2i(428, 104, 272, 272)],
	"res://assets/cg/ending_unorthodox_legend_v1.png": ["late_c", 5, Rect2i(586, 14, 236, 236)],
	"res://assets/cg/ending_with_daeun_v1.png": ["late_c", 6, Rect2i(754, 90, 316, 316)],
	"res://assets/cg/ending_writer_v1.png": ["late_c", 7, Rect2i(678, 174, 260, 260)],
	"res://assets/cg/ending_empty_house.png": ["late_c", 8, Rect2i(788, 152, 216, 216)],
	"res://assets/cg/ending_bankruptcy_v2.png": ["flex_a", 0, Rect2i(390, 98, 300, 300)],
	"res://assets/cg/ending_crypto_ghost.png": ["flex_a", 1, Rect2i(400, 176, 296, 296)],
	"res://assets/cg/ending_debt_spiral_v2.png": ["flex_a", 2, Rect2i(444, 256, 176, 176)],
	"res://assets/cg/ending_father.png": ["flex_a", 3, Rect2i(692, 0, 360, 360)],
	"res://assets/cg/ending_mental_break_v1.png": ["flex_a", 4, Rect2i(262, 0, 396, 396)],
	"res://assets/cg/ending_next_hand.png": ["flex_a", 5, Rect2i(512, 0, 496, 496)],
	"res://assets/cg/romance/amusement_lost_child_daeun_v1.png": ["flex_a", 6, Rect2i(784, 0, 272, 272)],
	"res://assets/cg/romance/wedding_gap_jiyeon_v1.png": ["flex_a", 7, Rect2i(780, 92, 152, 152)],
	"res://assets/cg/romance/narrow_room_jiyeon_v1.png": ["flex_a", 8, Rect2i(660, 224, 192, 192)],
	"res://assets/cg/romance/daeun_regular_bunsik_v1.png": ["flex_b", 0, Rect2i(788, 0, 344, 344)],
	"res://assets/cg/romance/daeun_regular_night_wait_v2.png": ["flex_b", 1, Rect2i(196, 132, 200, 200)],
	"res://assets/cg/romance/daeun_regular_walk_v1.png": ["flex_b", 2, Rect2i(590, 0, 284, 284)],
	"res://assets/cg/romance/family_table.png": ["flex_b", 3, Rect2i(694, 0, 308, 308)],
	"res://assets/cg/romance/first_snow_daeun_v1.png": ["flex_b", 4, Rect2i(270, 6, 308, 308)],
	"res://assets/cg/romance/first_snow_jiyeon_v1.png": ["flex_b", 5, Rect2i(786, 46, 340, 340)],
	"res://assets/cg/romance/hometown_night_bus_daeun_v1.png": ["flex_b", 6, Rect2i(738, 0, 372, 372)],
	"res://assets/cg/romance/married_dinner.png": ["flex_b", 7, Rect2i(754, 86, 316, 316)],
	"res://assets/cg/romance/married_window.png": ["flex_b", 8, Rect2i(714, 78, 292, 292)],
	"res://assets/cg/life/career.png": ["prints", 0, Rect2i(346, 0, 182, 182), Rect2i(1190, 542, 144, 144)],
	"res://assets/cg/life/work.png": ["prints", 2, Rect2i(91, 0, 259, 259)],
	"res://assets/cg/life/life.png": ["prints", 3, Rect2i(871, 512, 293, 293)],
	"res://assets/cg/life/founder.png": ["prints", 4, Rect2i(317, 512, 202, 202)],
	"res://assets/cg/life/stakes.png": ["prints", 5, Rect2i(223, 0, 274, 274), Rect2i(1008, 512, 336, 336)],
	"res://assets/cg/life/friday.png": ["prints", 7, Rect2i(192, 0, 250, 250)],
	"res://assets/cg/story/father_belongings_cafe_w190_v1.png": ["prints", 8, Rect2i(302, 0, 212, 212)],
	"res://assets/cg/romance/namsan_lock_daeun_v1.png": ["nights", 0, Rect2i(214, 0, 332, 332)],
	"res://assets/cg/romance/namsan_lock_jiyeon_v1.png": ["nights", 1, Rect2i(716, 0, 304, 304)],
	"res://assets/cg/romance/first_kiss_daeun.png": ["nights", 2, Rect2i(150, 0, 500, 500)],
	"res://assets/cg/romance/first_kiss_jiyeon.png": ["nights", 3, Rect2i(622, 0, 524, 524)],
	"res://assets/cg/romance/amusement_photo_strip_jiyeon_v1.png": ["strip", 0, Rect2i(86, 38, 220, 220), Rect2i(404, 36, 224, 224), Rect2i(736, 36, 224, 224), Rect2i(1056, 36, 224, 224)],
	"res://assets/cg/jaehyuk_reveal.png": ["rear", 0, Rect2i(128, 0, 376, 376)],
	"res://assets/cg/y5_three_in_room_v2.png": ["rear", 1, Rect2i(350, 150, 276, 276)],
	"res://assets/cg/romance/proposal_daeun_v1.png": ["rear", 2, Rect2i(308, 112, 304, 304)],
	"res://assets/cg/romance/wedding_daeun_small_v2.png": ["rear", 3, Rect2i(56, 0, 304, 304)],
	"res://assets/cg/romance/wedding_daeun_full_v1.png": ["rear", 4, Rect2i(102, 0, 196, 196)],
	"res://assets/cg/romance/wedding_daeun_small_close_v1.png": ["rear", 5, Rect2i(100, 0, 432, 432)],
	"res://assets/cg/romance/wedding_daeun_full_close_v1.png": ["rear", 6, Rect2i(136, 0, 432, 432)],
	"res://assets/cg/romance/breakup_jiyeon_v1.png": ["rear", 7, Rect2i(820, 196, 208, 208)],
	"res://assets/cg/romance/breakup_daeun_v1.png": ["rear", 8, Rect2i(710, 54, 332, 332)],
	"res://assets/cg/romance/fireworks_daeun.png": ["edge", 0, Rect2i(0, 0, 408, 408)],
	"res://assets/cg/romance/fireworks_jiyeon.png": ["edge", 1, Rect2i(0, 0, 376, 376)],
	"res://assets/cg/romance/sea_jiyeon_v2.png": ["edge", 2, Rect2i(4, 4, 248, 248)],
	"res://assets/cg/romance/cherry_jiyeon.png": ["edge", 3, Rect2i(0, 0, 348, 348)],
}

# Five endings can occur before W193. Their middle-year paintings share
# a sheet with the four over-the-shoulder seasonal dates.
const MID_SLOTS := {
	"res://assets/cg/ending_guardian_v1.png": 0,
	"res://assets/cg/ending_second_love_v1.png": 1,
	"res://assets/cg/ending_startup_exit_v1.png": 2,
	"res://assets/cg/ending_creator_success_v1.png": 3,
	"res://assets/cg/ending_political_fix_v1.png": 4,
	"res://assets/cg/romance/fireworks_daeun.png": 5,
	"res://assets/cg/romance/fireworks_jiyeon.png": 6,
	"res://assets/cg/romance/sea_jiyeon_v2.png": 7,
	"res://assets/cg/romance/cherry_jiyeon.png": 8,
}

# The gallery card and the fullscreen viewer can share a rendered copy.
# Once both are gone, release it even if the gallery contains every ending.
static var _views: Dictionary = {}


static func resolve(path: String, stage: String, sheets: Dictionary) -> Texture2D:
	if path.begins_with("res://assets/cg/life/duet_"):
		var key := path.get_file().get_basename() + "_" + stage
		return load(sheets[key]) as Texture2D if sheets.has(key) else null
	if not REGIONS.has(path):
		return null
	var cells: Array = REGIONS[path]
	var layer: String = cells[0]
	var first: int = cells[1]
	if path in MID_SLOTS:
		if stage == "y3":
			layer = "early"
			first = MID_SLOTS[path]
	elif layer.begins_with("late_"):
		stage = "y5"
	elif path.ends_with("father_belongings_cafe_w190_v1.png"):
		stage = "y3"
	if stage == "y1":
		return null
	var cache_key := path + "#" + stage
	if _views.has(cache_key):
		var cached: Texture2D = _views[cache_key].get_ref()
		if cached != null:
			return cached
	var sheet: Texture2D = load(sheets[layer + "_" + stage])
	var base := ModLoader.load_texture(path)
	if sheet == null or base == null:
		return null
	var art := sheet.get_image()
	var source := base.get_image()
	if source == null:
		return null
	# Headless imports can share the source Image with other active years.
	var canvas := source.duplicate() as Image
	if not _prepare(canvas) or not _prepare(art):
		return null
	var cols := 2 if layer in ["strip", "nights", "edge"] else 3
	var stride := art.get_width() / cols
	for i in range(2, cells.size()):
		var slot: int = first + i - 2
		var target: Rect2i = cells[i]
		# In the final photo booth strip each chin sits a few pixels higher
		# within its panel. Register each drawing against its original neck.
		if layer == "strip" and stage == "y5":
			target.position.y += [4, 6, 8, 6][slot]
		if not Rect2i(Vector2i.ZERO, canvas.get_size()).encloses(target):
			return null
		var start := Vector2i(slot % cols, slot / cols) * stride
		var tile := art.get_region(Rect2i(start, Vector2i.ONE * stride))
		_place(canvas, tile, target, slot if layer == "strip" else -1)
	var result := ImageTexture.create_from_image(canvas)
	# YearOneMemory stores canonical paths. Do not take over ResourceLoader's
	# original cache since two years can be visible at once.
	result.set_path_cache(path)
	result.set_meta("visual_time_stage", stage)
	_views[cache_key] = weakref(result)
	return result


static func _prepare(img: Image) -> bool:
	if img == null or img.is_empty():
		return false
	if img.is_compressed() and img.decompress() != OK:
		return false
	if img.has_mipmaps():
		img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	return true


static func _place(canvas: Image, tile: Image, target: Rect2i, strip_slot: int) -> void:
	var side := target.size.x
	tile.resize(side, side, Image.INTERPOLATE_CUBIC)
	var pixels := tile.get_data()
	# Fade the margin into the original light. Where the painting itself
	# ends at the top of the frame the new hair continues to the edge.
	var margin := maxi(4, roundi(side * (0.09 if strip_slot >= 0 else 0.145)))
	var opacity := PackedByteArray()
	for d in margin:
		opacity.append(roundi(255.0 * smoothstep(0.03 * side, float(margin), d)))
	for y in side:
		var dy := mini(side - 1 - y, y if target.position.y > 0 else side)
		var row := y * side
		if dy < margin:
			for x in side:
				pixels[4 * (row + x) + 3] = opacity[mini(dy, mini(x, side - 1 - x))]
		else:
			for x in margin:
				pixels[4 * (row + x) + 3] = opacity[x]
				pixels[4 * (row + side - 1 - x) + 3] = opacity[x]
	# Jiyeon's face overlaps the four booth crops. Preserve her original
	# pixels to the hairline. The last panel follows the cheek kiss.
	var inset := 0
	if strip_slot >= 0:
		inset = [64, 66, 72, 86][strip_slot]
		for y in side:
			var edge := inset
			if strip_slot == 3:
				edge += roundi(clampi(target.position.y + y - 118, 0, 90) * 0.30)
			for x in range(inset, edge + 10):
				var at := 4 * (y * side + x) + 3
				pixels[at] = mini(pixels[at], roundi(255.0 * smoothstep(edge, edge + 10, x)))
	tile.set_data(side, side, false, Image.FORMAT_RGBA8, pixels)
	var clip := Rect2i(inset, 0, side - inset, side)
	canvas.blend_rect(tile, clip, target.position + clip.position)
