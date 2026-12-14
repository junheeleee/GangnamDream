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
	return TEXT.data[key][LocaleManager.language]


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


static func keep(key: String) -> bool:
	if sheet(key).is_empty(): return false
	var known := earned()
	if key in known: return false
	known.push_front(key)
	MetaProgression.data[ALBUM] = known
	MetaProgression.save_meta()
	return true


# The first page of the finale remembers the action. Colleagues still
# appear in the event and the album, without posing as a new love interest.
const OBJECTS := ["storeSecond", "proEnd0", "freeEnd0", "foundEnd1"]


static func picture(key: String, finale := false) -> Texture2D:
	var name := "objects" if finale and key in OBJECTS else sheet(key)
	if name.is_empty(): return null
	var atlas := AtlasTexture.new()
	atlas.atlas = load(ImageRegistry.LIFE_PRINTS[name])
	if not atlas.atlas: return null
	var index: int = OBJECTS.find(key) if name == "objects" else SHEETS[name].find(key)
	var cell := atlas.atlas.get_size() / 2.0
	atlas.region = Rect2(Vector2(index % 2, floori(index / 2.0)) * cell, cell).grow(-5)
	atlas.filter_clip = true
	return atlas
