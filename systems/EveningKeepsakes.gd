extends RefCounted
## Optional time on a closed month's receipt. Photos store a crop, never a
## screenshot, a resource path from disk or a copy of the live game state.
const VISITS := preload("res://systems/StoryVisits.gd")
const TEXT := preload("res://locale/evening.json")
const WALKS := preload("res://systems/SeoulMemories.gd")
const PRINTS := preload("res://systems/LifePrints.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const F := preload("res://systems/EveningFashion.gd")
const P := preload("res://systems/SeoulPrizes.gd")
const KEY := "evening_album"
const COATS := ["auto", "unemployed", "part_time", "office", "corporate", "indigo", "moss", "claret"]
const FRAMES := ["none", "ink", "amber", "silver", "gold", "jade", "copper", "smoke"]
const REQUIRES := {"part_time":"first_pay", "ink":"month_clear", "silver":"paid_profit", "gold":"cash_out"}
const STOPS := ["street_day", "subway", "hangang_riverside", "cafe", "street_rainy", "gangnam_night", "trip_seongsu", "trip_myeongdong"]
# Normalized composition centers on the actual, uncropped 16:10 plates.
const SUBJECTS := {
	"scooter": Vector2(.237,.70), "van": Vector2(.36,.585),
	"seat": Vector2(.14,.77), "door": Vector2(.567,.368),
	"bridge": Vector2(.237,.52), "bench": Vector2(.846,.756),
	"lamp": Vector2(.507,.168), "cup": Vector2(.55,.812),
	"porch": Vector2(.223,.327), "reflection": Vector2(.677,.783),
	"red": Vector2(.374,.433), "cars": Vector2(.839,.54),
	"bag": Vector2(.142,.565), "bike": Vector2(.89,.775),
	"beacon": Vector2(.588,.212), "skewer": Vector2(.777,.727),
}
const FRAME_SIZE := Vector2(.325,.36)


static func line(id: String) -> String:
	return LocaleManager.saved_story_line(TEXT.data[id][LocaleManager.language])


static func state() -> Dictionary:
	var value: Variant = MetaProgression.data.get(KEY, {})
	return value if value is Dictionary else {}


static func _store(next: Dictionary, awards: Array[String] = []) -> bool:
	var existed := MetaProgression.data.has(KEY)
	var previous: Variant = MetaProgression.data.get(KEY)
	MetaProgression.data[KEY] = next
	if MetaProgression.save_meta_with_awards(awards):
		return true
	if existed: MetaProgression.data[KEY] = previous
	else: MetaProgression.data.erase(KEY)
	return false


static func walk_ids() -> Array[String]:
	var saved: Array[String] = []
	var shots: Variant = state().get("walk", {})
	if shots is Dictionary:
		for key in SUBJECTS:
			var mark: Variant = shots.get(key)
			if mark is Array and mark.size() == 2 and typeof(mark[0]) in [TYPE_INT, TYPE_FLOAT] and typeof(mark[1]) in [TYPE_INT, TYPE_FLOAT]:
				var pos := Vector2(mark[0], mark[1])
				if pos.is_finite() and pos.is_equal_approx(constrain(pos)) and matches(key, pos):
					saved.append(key)
	return saved


static func album() -> Array[String]:
	var collection := walk_ids()
	collection.append_array(PRINTS.earned())
	if state().get("seoul_postcard",false) == true: collection.append("seoulMap")
	var cards: Variant = state().get(WALKS.COLLECTION)
	if cards is Array:
		for id in WALKS.CARDS:
			if id in cards: collection.append(id)
	for id in P.PHOTOS:
		if P.earned(id,state()): collection.append(id)
	return collection


static func keep_card(id: String) -> bool:
	if id not in WALKS.CARDS: return false
	if id in album(): return true
	var next := state().duplicate(true)
	var cards: Array = next.get(WALKS.COLLECTION,[]) if next.get(WALKS.COLLECTION) is Array else []
	cards.append(id)
	next[WALKS.COLLECTION] = cards
	return _store(next)


static func picture(id: String) -> Texture2D:
	if id in P.PHOTOS: return P.picture(id) if P.earned(id,state()) else null
	if id in WALKS.CARDS: return WALKS.picture(id) if id in album() else null
	if id == "seoulMap" and id in album(): return ImageRegistry.load_texture(ImageRegistry.get_background("trip_map"))
	if id in PRINTS.earned(): return PRINTS.picture(id)
	if id not in walk_ids(): return null
	var shot: Array = state().walk[id]
	var tex := AtlasTexture.new()
	tex.atlas = ImageRegistry.load_texture(ImageRegistry.get_background(place(id)))
	tex.region = Rect2((Vector2(shot[0],shot[1]) - FRAME_SIZE/2) * tex.atlas.get_size(), FRAME_SIZE * tex.atlas.get_size())
	tex.filter_clip = true
	return tex


static func place(id: String) -> String:
	return STOPS[SUBJECTS.keys().find(id) / 2]


static func constrain(pos: Vector2) -> Vector2:
	return pos.clamp(FRAME_SIZE/2, Vector2.ONE - FRAME_SIZE/2)


static func matches(id: String, pos: Vector2) -> bool:
	if not SUBJECTS.has(id): return false
	var distance := (pos - Vector2(SUBJECTS[id])).abs()
	return distance.x <= .067 and distance.y <= .082


static func photograph(id: String, pos: Vector2) -> bool:
	if not pos.is_finite() or not matches(id, constrain(pos)): return false
	var next := state().duplicate(true)
	var shots := {}
	for key in walk_ids():
		shots[key] = next.walk[key]
	var focus := constrain(pos)
	shots[id] = [focus.x,focus.y]
	next["walk"] = shots
	var awards: Array[String] = []
	if shots.size() >= 12: awards.append("seoul_album")
	return _store(next, awards)


static func pin(id: String) -> bool:
	if id != "" and id not in album(): return false
	var next := state().duplicate(true)
	next["pin"] = id
	return _store(next)


static func pinned() -> String:
	var id: Variant = state().get("pin", "")
	return id if id is String and id in album() else ""


static func is_coat(id: String) -> bool:
	return id in COATS or not F.recipe(id).is_empty()


const GOLD_TABLE_NET := 100_000_000


static func keep_gold_pin(table: String, rounds: int, net: int) -> bool:
	# Scheduled story tables can close outside the free-time record broker.
	if table not in P.TABLES or rounds < 1 or net < GOLD_TABLE_NET or available(F.GOLD):
		return false
	var next := state().duplicate(true)
	next[F.GOLD] = true
	return _store(next)


static func _owned_pin(id: String) -> bool:
	return (id in F.SOUVENIRS or F.badge(id) in F.JOBS) and available(id)


static func lapel() -> String:
	var id: Variant = state().get("lapel","noPin")
	return id if id is String and _owned_pin(id) else "noPin"


static func available(id: String) -> bool:
	if id == "noPin": return true
	if id in F.TITLE_PINS: return MetaProgression.get_unlocked_titles().size() >= F.TITLE_PINS[id]
	if id == F.SILVER: return preload("res://systems/CasinoPractice.gd").owns_silver_pin()
	if id == F.GOLD:
		# lastChip reads the highest single-table profit already on the personal record.
		return state().get(F.GOLD, false) == true or P.value("lastChip", state()) >= GOLD_TABLE_NET
	if id in F.SHOP: return purchased(id)
	if id in F.JOBS or F.badge(id) in F.JOBS:
		var history: Variant = state().get("careers")
		return history is Array and (id if id in F.JOBS else F.badge(id)) in history
	if F.ending(id) in F.ENDINGS:
		return MetaProgression.has_discovered_ending(F.ending(id))
	if id in ["apricot","blueHour"]:
		var person := "daeun" if id=="apricot" else "jiyeon"
		var dates: Variant = state().get("seoul_dates")
		if not dates is Dictionary or not dates.get(person) is Dictionary: return false
		for place in ["river","atelier","market","tower"]:
			if dates[person].get(place)!=true: return false
		return true
	if id == "nightRide": return P.earned("indigo",state()) and "cycle" in album()
	if id == "stampBook": return state().get("seoul_postcard")==true and walk_ids().size() >= 8
	if id == "afterRain": return "porch" in walk_ids() and "reflection" in walk_ids() and "mail" in album()
	if id in P.CLOTH or id in P.LENSES: return P.earned(id,state())
	if id in REQUIRES: return MetaProgression.is_achievement_unlocked(REQUIRES[id])
	if id == "amber": return walk_ids().size() >= 4
	if id == "office": return state().get("staff", false) == true
	if id == "corporate":
		return MetaProgression.is_achievement_unlocked("first_billion") or MetaProgression.is_achievement_unlocked("second_place") or MetaProgression.is_achievement_unlocked("hand_over")
	return id in ["auto","unemployed","none"]


static func outfit() -> Array:
	var coat: Variant = state().get("coat")
	var rim: Variant = state().get("rim")
	return [coat if coat is String and is_coat(coat) and available(coat) else "auto", rim if rim in FRAMES and available(rim) else "none"]


static func dress(coat: String, rim: String, pin_id := "") -> bool:
	if pin_id.is_empty(): pin_id = lapel()
	if pin_id != "noPin" and not _owned_pin(pin_id): return false
	if not is_coat(coat) or rim not in FRAMES or not available(coat) or not available(rim): return false
	var next := state().duplicate(true)
	next["coat"] = coat
	next["rim"] = rim
	next["lapel"] = pin_id
	var awards: Array[String] = []
	if coat not in ["auto","unemployed"] and rim != "none":
		awards.append("first_look")
	if F.ending(coat) in F.ENDINGS: awards.append("wear_memory")
	return _store(next, awards)


# Only read settled activity summaries. A bank deposit is not a trading gain.
static func visit_award(venue: String, result: Dictionary) -> String:
	if venue == "jeongseon_casino" and int(result.get("rounds",0)) > 0 and int(result.get("net",0)) > 0:
		return "cash_out"
	if venue == "trading_floor":
		for fill in result.get("trade_book",{}).get("orders",[]):
			if fill.get("side") == "sell" and int(fill.get("profit",0)) > 0 and not fill.get("cost_estimated", false):
				return "paid_profit"
	return ""


static func collect(closed: int) -> void:
	if closed < 4 or closed > 240 or closed % 4 != 0: return
	var f: Dictionary = GameState.flags
	recover_gifts()
	collect_jobs(closed)
	collection_awards()
	var ledger: Dictionary = f.get("living_weeks",{})
	var streak := 0
	for w in range(1,closed+1):
		var row: Dictionary = ledger.get(str(w),{})
		if w % 4 == 1: streak = 0
		if not row.get("settled",false): continue
		if not row.get("short",true): streak += 1
		if streak == 4: MetaProgression.unlock_achievement("month_clear")
		if int(row.get("worked",0)) > 0 and int(row.get("earned",0)) > 0:
			MetaProgression.unlock_achievement("first_pay")
		if row.get("appearance","") in ["player_office","player_corporate"] and not state().get("staff",false):
			var next := state().duplicate(true)
			next["staff"] = true
			_store(next)
	for id in PRINTS.earned():
		if id in ["storeJoin","deliveryJoin","coverJoin"]: MetaProgression.unlock_achievement("hand_over")
		if id in ["storeSecond","deliverySecond","coverSecond"]: MetaProgression.unlock_achievement("second_place")
	for raw in f.get(FLOW.STATE_KEY,{}).get("activity_receipts",{}).values():
		if raw is Dictionary and raw.get("status") == "closed":
			var prize: String = visit_award(raw.get("activity_id",""), raw)
			if not prize.is_empty(): MetaProgression.unlock_achievement(prize)


# Only the current couple can open a shared lookbook. Costumes are portraits
# from this game's existing wardrobe, not evidence of a story event or a date.
const STYLES := {
	"daeun": ["hometown_warm","office","first_snow","namsan","amusement","home_glow","fireworks","sea"],
	"jiyeon": ["warm","narrow_room","amusement","fireworks","namsan","first_snow","home_window","sea"],
}
const PRICES := {"daeun_office":59000,"daeun_first_snow":129000,"jiyeon_narrow_room":89000,"jiyeon_amusement":149000,
	"daeun_fireworks":69000,"daeun_sea":89000,"jiyeon_home_window":119000,"jiyeon_sea":159000}
const PURCHASES := "evening_gifts"


static func partner(week := -1) -> String:
	return VISITS.local_partner(week if week>0 else VISITS.evening())


static func styles(pid: String) -> Array[String]:
	var result: Array[String] = []
	for suffix in STYLES.get(pid,[]):
		result.append(pid+"_"+suffix)
	return result


static func owned(pid: String, id: String) -> bool:
	if pid.is_empty() or partner() != pid: return false
	match styles(pid).find(id):
		0: return true
		1,2,6,7: return purchased(id)
		3: return "bridge" in walk_ids() and "bench" in walk_ids()
		4: return "seat" in walk_ids() and "door" in walk_ids()
		5: return walk_ids().size() >= 8
	return false


static func selected(pid: String) -> String:
	if pid == "" or pid != partner(): return ""
	var id: Variant = state().get(pid)
	return id if id is String and owned(pid,id) else styles(pid)[0]


# Current outings use the partner's explicit choice. A dated conversation
# keeps its own portrait even after changing clothes or ending the relationship.
static func outing_look(pid: String, week: int, message: Dictionary = {}) -> String:
	if pid not in STYLES: return ""
	var options := styles(pid)
	var suit: Variant = message.get("look")
	if message.is_empty() and week == VISITS.evening() and partner(week) == pid:
		suit = state().get(pid)
		if suit is String and owned(pid,suit): return suit
	elif suit is String and suit in options:
		return suit
	# Old records and malformed ids get the seasonal default for that month.
	return pid+"_first_snow" if WALKS.season(week) == "steam" else options[0]


static func choose(pid: String, id: String) -> bool:
	if not owned(pid,id): return false
	var next := state().duplicate(true)
	next[pid] = id
	return _store(next)


static func recover_gifts() -> bool:
	var next := state().duplicate(true)
	var kept: Array[String] = []
	for id in PRICES.keys()+F.SHOP.keys():
		if (next.get("bought") is Array and id in next.bought) or _has_receipt(id): kept.append(id)
	if kept == next.get("bought",[]): return true
	next["bought"] = kept
	return _store(next)


static func purchased(id: String) -> bool:
	if id not in F.SHOP and id not in PRICES: return false
	# An earned outfit is never a purchase receipt or an expense.
	if id in PRICES:
		var dates: Variant = state().get("seoul_dates")
		var person := id.get_slice("_",0)
		if dates is Dictionary and dates.get(person) is Dictionary and dates[person].get("gift")==id: return true
	var kept: Variant = state().get("bought",[])
	if kept is Array and id in kept: return true
	return _has_receipt(id)


static func _has_receipt(id: String) -> bool:
	var ledger: Variant = GameState.flags.get(PURCHASES)
	if not ledger is Dictionary: return false
	var at: int = _purchase_turn(id,ledger.get(id))
	return at > 0 and at <= GameState.turn


static func _purchase_turn(id: Variant, row: Variant) -> int:
	if not id is String or (id not in PRICES and id not in F.SHOP): return 0
	if not row is Dictionary or typeof(row.get("turn")) not in [TYPE_INT,TYPE_FLOAT]: return 0
	if typeof(row.get("amount")) not in [TYPE_INT,TYPE_FLOAT] or row.amount != cost(id): return 0
	var turn := int(row.turn)
	return turn if turn == row.turn and turn >= 5 and turn <= 241 and turn%4 == 1 else 0


static func cost(id: String) -> int:
	return F.SHOP[id][1] if id in F.SHOP else PRICES.get(id,0)


static func price(pid: String, id: String) -> int:
	if pid != partner() or id not in styles(pid) or owned(pid,id): return 0
	return PRICES.get(id,0)


# The wallet and the receipt must reach the same autosave before the account
# owns the look. Reloading after an interrupted meta write recovers from it.
static func buy(pid: String, id: String, week: int) -> bool:
	if pid != partner(week) or id in F.GIFTS: return false
	return _checkout(id,price(pid,id),week)


static func shop(index: int, id: String, week: int) -> bool:
	var pid := partner(week)
	if id not in F.for_sale(index,pid) or purchased(id): return false
	return _checkout(id,cost(id),week)


static func _checkout(id: String, charge: int, week: int) -> bool:
	if charge <= 0 or GameState.get_available_cash() < charge: return false
	if not can_spend(week): return false
	var book: Variant = GameState.flags.get(PURCHASES,{})
	if not book is Dictionary or book.has(id): return false
	var updated: Dictionary = book.duplicate(true)
	updated[id] = {"turn":GameState.turn,"amount":charge}
	if not pay(PURCHASES,updated,charge): return false
	if recover_gifts(): collection_awards()
	return true


static func can_spend(week: int) -> bool:
	return week < FLOW.last_turn() and open_receipt(week)


static func open_receipt(week: int) -> bool:
	var f: Dictionary = GameState.flags
	return GameState.turn == week + 1 and week % 4 == 0 and week >= 4 and week <= FLOW.last_turn() \
			and not f.has("full_story_calendar_save_pending") and FLOW.valid_session() \
			and int(f.get("full_story_month_cash_view",{}).get("pending",{}).get("closing_turn",0)) == week


static func pay(key: String, updated: Dictionary, amount: int) -> bool:
	if amount <= 0 or GameState.get_available_cash() < amount: return false
	var f: Dictionary = GameState.flags
	var had := f.has(key)
	var old: Variant = f.get(key)
	f[key] = updated
	var applied: float = GameState.add_settled_cash(-amount)
	if applied == -amount and SaveManager.autosave(): return true
	if had: f[key] = old
	else: f.erase(key)
	GameState.add_settled_cash(-applied)
	return false


static func expenses(first: int, last: int) -> int:
	var amount := 0
	var book: Variant = GameState.flags.get(PURCHASES)
	if not book is Dictionary: return 0
	for id in book:
		var turn := _purchase_turn(id,book[id])
		if turn > 0 and turn >= first and turn <= last: amount += cost(id)
	return amount


# The suit chooses the entire sitting, including both characters, their
# shared light and the location. Only one quadrant may be exposed.
const SESSIONS := {
	"daeun": ["duet_d1","duet_d2","duet_d3","duet_d4"],
	"jiyeon": ["duet_j1","duet_j2","duet_j3","duet_j4"],
}


static func print_for(pid: String, id: String, pose: int, week: int = -1) -> AtlasTexture:
	var idx := styles(pid).find(id)
	if idx < 0 or pose not in [0,1] or not owned(pid,id): return null
	var key: String = SESSIONS[pid][idx/2]
	var atlas := AtlasTexture.new()
	atlas.atlas = ImageRegistry.load_texture(ImageRegistry.LIFE_PRINTS[key], week)
	if not atlas.atlas: return null
	var size := atlas.atlas.get_size()/2
	var inset := Vector2(7,7)
	atlas.region = Rect2(Vector2(pose,idx%2)*size+inset,size-2*inset)
	atlas.filter_clip = true
	return atlas


static func pair_photo(pid: String, id: String, pose: int, week: int) -> bool:
	if week < 4 or week > 240 or week % 4 != 0 or partner(week) != pid or id != selected(pid) or print_for(pid,id,pose,week) == null: return false
	var next := state().duplicate(true)
	if not next.get("pairs") is Dictionary: next["pairs"] = {}
	next.pairs[id] = {"week":week,"pose":pose}
	if not _store(next): return false
	collection_awards()
	return true


static func memory(pid: String,id: String) -> Dictionary:
	if not owned(pid,id): return {}
	var pairs: Variant = state().get("pairs",{})
	if not pairs is Dictionary: return {}
	var shot: Variant = pairs.get(id)
	# JSON loads both integer fields as floats. Array membership treats
	# 1.0 and 1 as distinct, even though they name the same sitting.
	if not shot is Dictionary or typeof(shot.get("pose")) not in [TYPE_INT,TYPE_FLOAT]: return {}
	if typeof(shot.get("week")) not in [TYPE_INT,TYPE_FLOAT]: return {}
	var pose := int(shot.pose)
	var week := int(shot.week)
	if pose != shot.pose or pose not in [0,1] or week != shot.week or week < 4 or week > 240 or week%4 != 0: return {}
	return {"week":week,"pose":pose}


static func ornament(slot: String) -> String:
	var id: Variant = state().get(slot)
	if slot == "badge" and id not in P.TITLES: return ""
	if slot == "border" and id not in P.BORDERS: return ""
	if slot not in ["badge","border"]: return ""
	return id if P.earned(id,state()) else ""


static func apply_prize(id: String) -> bool:
	if not P.earned(id,state()): return false
	if id in P.CLOTH: return dress(id,outfit()[1])
	if id in P.LENSES: return dress(outfit()[0],id)
	if id in P.PHOTOS: return pin("" if pinned() == id else id)
	var slot := "badge" if id in P.TITLES else "border"
	var next := state().duplicate(true)
	next[slot] = "" if ornament(slot) == id else id
	return _store(next)


static func unseen() -> Array[String]:
	var ids := P.owned(state())
	var seen: Variant = state().get("prize_seen")
	if seen is Array:
		for id in seen: ids.erase(id)
	return ids


static func see_group(tab: int) -> bool:
	var fresh := unseen()
	var seen := P.owned(state())
	var changed := false
	for id in fresh:
		if id in P.group(tab): changed = true
		else: seen.erase(id)
	if not changed: return true
	var next := state().duplicate(true)
	next["prize_seen"] = seen
	return _store(next)


static func collect_jobs(week: int) -> bool:
	var kept: Variant = state().get("careers",[])
	var jobs: Array = []
	for id in F.JOBS:
		if kept is Array and id in kept: jobs.append(id)
	for id in F.job_unlocks(week):
		if id not in jobs: jobs.append(id)
	if kept is Array and kept.size() == jobs.size() and jobs.all(func(id): return id in kept): return true
	var next := state().duplicate(true)
	next["careers"] = jobs
	return _store(next)


static func collection_awards() -> void:
	var seen := {}
	for id in F.SHOP:
		if purchased(id): seen[F.SHOP[id][0]] = true
	if seen.size()==3: MetaProgression.unlock_achievement("seoul_tailor")
	if F.JOBS.keys().filter(available).size() >= 3: MetaProgression.unlock_achievement("work_pins")
	var pid := partner()
	if not pid.is_empty():
		var kept := 0
		for id in styles(pid):
			if not memory(pid,id).is_empty(): kept += 1
		if kept >= 2: MetaProgression.unlock_achievement("our_two_prints")
	if F.ending(outfit()[0]) in F.ENDINGS: MetaProgression.unlock_achievement("wear_memory")


static func rack(tab: int) -> Array:
	if tab==0: return COATS
	if tab==1: return FRAMES
	return F.styles(tab)


static func collection() -> Vector2i:
	var count := Vector2i.ZERO
	for tab in F.TABS.size():
		for id in rack(tab):
			if id in ["auto","none","noPin"]: continue
			count.y += 1
			if available(id): count.x += 1
	return count
