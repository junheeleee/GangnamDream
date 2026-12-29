extends RefCounted
## These table and family pictures require letterboxing on ultra-wide displays.
## Keep the mode on the departing snapshot independent of the incoming cut.
const INSERTS := ["y3_six_bowls", "y2_door_room", "y2_door_home", "y2_door_ward"]
const META := &"_family_door_insert"

static func show(layer: TextureRect, key: String) -> void:
	if key in INSERTS and layer.texture != null:
		layer.set_meta(META, key)
		reframe(layer)
	elif layer.has_meta(META):
		layer.remove_meta(META)
		layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

static func snapshot(target: TextureRect, source: TextureRect) -> void:
	show(target, source.get_meta(META, "") if target.texture == source.texture else "")

static func reframe(layer: TextureRect) -> void:
	if not layer.has_meta(META):
		return
	var wide := layer.size.x > layer.size.y * 1.81
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if wide \
			else TextureRect.STRETCH_KEEP_ASPECT_COVERED
