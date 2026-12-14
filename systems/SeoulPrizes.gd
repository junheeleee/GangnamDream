extends RefCounted
## The same validated account best drives the catalogue, wardrobe and album.
## Unlocks have no second ledger, claim step, cash or new-game bonuses.
const TEXT := preload("res://locale/seoul_prizes.json")
const STORE := "personal_bests"
const METRICS := ["chain","precision","recall","swaps"]
const TABLES := ["baccarat","blackjack","slot","roulette","bigwheel","daisai"]
const CLOTH := {"indigo":"unemployed","moss":"part_time","claret":"corporate"}
const LENSES := ["jade","copper","smoke"]
const BORDERS := ["linen","brass","rose","night"]
const TITLES := ["rider","artisan","regular","panorama","keeper","courier","inspector","reader"]
const PHOTOS := ["blossom","ginkgo","hotcake","terrace","dawn","closing","trackside","lastChip"]
const TABS := ["looks","borders","titles","prints"]
# Stage suffixes are zero-based. Precision and training use hundredths of a percent.
const GOALS := {
	"indigo":["distance",15], "moss":["crew",1], "claret":["interview",8000],
	"jade":["baccarat",1], "copper":["roulette",1], "smoke":["blackjack",1],
	"linen":["resume",8000], "brass":["slot",1], "rose":["bigwheel",1], "night":["daisai",1],
	"rider":["chain2",12], "artisan":["precision2",9500], "regular":["recall2",5],
	"panorama":["swaps2",6], "keeper":["store",3], "courier":["delivery",3],
	"inspector":["duty",3], "reader":["holdem",1],
	"blossom":["chain0",8], "ginkgo":["precision0",9000], "hotcake":["recall0",3],
	"terrace":["swaps0",2], "dawn":["cover",3], "closing":["trading",1],
	"trackside":["race",1], "lastChip":["casino",1],
}


static func line(key: String) -> String:
	return TEXT.data[key][LocaleManager.language]


static func group(tab: int) -> Array:
	return [CLOTH.keys()+LENSES,BORDERS,TITLES,PHOTOS][tab]


static func positive(n: Variant) -> int:
	if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n <= 0 or n >= 9e15 or int(n) != n: return 0
	return int(n)


static func validated(index: int,tier: int,raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	var value: int = positive(raw.get("value"))
	var ms: int = positive(raw.get("ms"))
	if value < 1 or ms < 1 or value > [8+2*tier,10000,3+tier,1000000][index]: return {}
	if index == 3 and value < 2+tier*2: return {}
	return {"value":value,"ms":ms}


static func value(id: String, state: Dictionary) -> int:
	var book: Variant = state.get(STORE)
	if not book is Dictionary or not GOALS.has(id): return 0
	var key: String = GOALS[id][0]
	if key == "casino":
		var top := 0
		for table in TABLES: top = maxi(top,positive(book.get(table)))
		return top
	var index := METRICS.find(key.left(-1))
	if index >= 0:
		return validated(index,int(key.right(1)),book.get(key)).get("value",0)
	var score: int = positive(book.get(key))
	if key in ["resume","interview"] and score > 10000: return 0
	return score


static func earned(id: String, state: Dictionary) -> bool:
	if not GOALS.has(id): return false
	var n := value(id,state)
	if n == 0: return false
	return n <= GOALS[id][1] if GOALS[id][0].begins_with("swaps") else n >= GOALS[id][1]


static func owned(state: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for id in GOALS:
		if earned(id,state): ids.append(id)
	return ids


static func display_target(id: String) -> int:
	var key: String = GOALS[id][0]
	var target: int = GOALS[id][1]
	return target / 100 if key.begins_with("precision") or key in ["resume","interview"] else target


static func progress(id: String, state: Dictionary) -> String:
	var n := value(id,state)
	var key: String = GOALS[id][0]
	if n == 0: return "—"
	if key.begins_with("precision") or key in ["resume","interview"]: return "%.2f%%" % (n/100.0)
	if GOALS[id][1] == 1: return LocaleManager.format_whole_won(n)
	return str(n)


static func picture(id: String) -> AtlasTexture:
	var index := PHOTOS.find(id)
	if index < 0: return null
	var tex := AtlasTexture.new()
	tex.atlas = load(ImageRegistry.LIFE_PRINTS["record_city" if index < 4 else "record_life"])
	var size := tex.atlas.get_size()/2
	tex.region = Rect2(Vector2(index%2,(index%4)/2)*size,size).grow(-9)
	# Keep the desk in the foreground and let the pencil run out of frame.
	if id == "closing":
		tex.region = Rect2(tex.region.position,tex.region.size*Vector2(.835,.93))
	tex.filter_clip = true
	return tex
