extends RefCounted
## Keepsakes are earned on a committed reply. The album stores only known IDs,
## never localized copy, balances, or the player’s next outcome.
const ALBUM := "life_prints"
const TEXT := preload("res://locale/life_paths.json")
const SHEETS := {
	"letters": ["daeunEnd0", "daeunEnd1", "jiyeonEnd0", "jiyeonEnd1"],
	"work": ["storeSecond", "deliverySecond", "coverSecond", "crewEnd0"],
	"life": ["familyEnd0", "familyEnd1", "freeEnd0", "freeEnd1"],
	"career": ["officeEnd0", "officeEnd1", "proEnd0", "proEnd1"],
	"stakes": ["tradeEnd0", "tradeEnd1", "betEnd0", "betEnd1"],
	"founder": ["foundEnd0", "foundEnd1", "equity0", "transfer0"],
	"handover": ["storeHand", "deliveryHand", "coverHand", "closed"],
	"choices": ["transfer1", "crewEnd1", "storeKeep", "coverKeep"],
	"join": ["storeJoin", "deliveryJoin", "coverJoin", "deliveryKeep"],
	"friday": ["fifth", "roster", "lunch", "firstBus"],
	"return": ["hotRice", "chair", "errata", "crate"],
}


static func label(key: String) -> String:
	return LocaleManager.saved_story_line(TEXT.data[key][LocaleManager.language])


static func sheet(key: String) -> String:
	for name in SHEETS:
		if key in SHEETS[name]: return name
	return ""


static func earned() -> Array[String]:
	var result: Array[String] = []
	var ids: Variant = MetaProgression.data.get(ALBUM, [])
	if ids is Array:
		for key in ids:
			if key is String and not sheet(key).is_empty() and key not in result:
				result.append(key)
	return result


const STOP_PHOTO := "daeunEnd0"
const WALK_HOME := "daeun_walk_home"


static func has_replay(key: String) -> bool:
	return key == STOP_PHOTO and is_same(MetaProgression.data.get(WALK_HOME), true) and key in earned()


# Also restore the photo for a completed save opened on a fresh profile.
# Store both in the same write. Do not claim a durable replay upon failure.
static func keep_walk_home() -> bool:
	if has_replay(STOP_PHOTO): return true
	return _store_print(STOP_PHOTO, true)


static func keep(key: String) -> bool:
	if sheet(key).is_empty(): return false
	return _store_print(key, false)


# A previous version could save the print just before losing the award.
# Repair only the missing half and keep the original date of the print.
static func keep_fifth() -> bool:
	if "fifth" in earned():
		return MetaProgression.unlock_achievement("fifth_slot")
	return _store_print("fifth", false, ["fifth_slot"])


static func _store_print(key: String, include_walk: bool, awards: Array[String] = []) -> bool:
	var known := earned()
	if key in known and not include_walk: return false
	var previous := MetaProgression.data
	MetaProgression.data = previous.duplicate(true)
	if key not in known:
		known.push_front(key)
		MetaProgression.data[ALBUM] = known
		MetaProgression.remember_art_turn(ALBUM + "/" + key)
	if include_walk:
		MetaProgression.data[WALK_HOME] = true
	if MetaProgression.save_meta_with_awards(awards): return true
	MetaProgression.data = previous
	return false


# The first page of the finale remembers the action. Colleagues still
# appear in the event and the album, without posing as a new love interest.
const OBJECTS := ["storeSecond", "proEnd0", "freeEnd0", "foundEnd1"]


static func picture(key: String, finale := false, at: int = -1) -> Texture2D:
	var name := "objects" if finale and key in OBJECTS else sheet(key)
	if name.is_empty(): return null
	if at < 0:
		at = GameState.turn if finale else MetaProgression.art_turn(ALBUM + "/" + key, 240 if "End" in key else 1)
	var index: int = OBJECTS.find(key) if name == "objects" else SHEETS[name].find(key)
	return panel(name, index, at)


# A single frame from an atlas. Post-credit frames carry no album unlock.
static func panel(name: String, index: int, at: int) -> Texture2D:
	if not ImageRegistry.LIFE_PRINTS.has(name) or index < 0 or index > 3: return null
	var atlas := AtlasTexture.new()
	atlas.atlas = ImageRegistry.load_texture(ImageRegistry.LIFE_PRINTS[name], at)
	if not atlas.atlas: return null
	var cell := atlas.atlas.get_size() / 2.0
	atlas.region = Rect2(Vector2(index % 2, floori(index / 2.0)) * cell, cell).grow(-5)
	atlas.filter_clip = true
	return atlas
