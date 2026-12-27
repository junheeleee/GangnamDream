extends RefCounted
## The sketchbook travels with the profile. Who said what stays on this save.
const FAIR := preload("res://systems/SeoulFairPlay.gd")
const CITY := FAIR.CITY
const K := CITY.K
const WORDS := preload("res://locale/seoul_date.json")
const VISITS := preload("res://systems/MonthVisits.gd")
const KEY := "seoul_dates"
const PEOPLE := ["daeun","jiyeon"]
const COATS := {"daeun":"apricot","jiyeon":"blueHour"}
const ROUTES := [
	[0,1,2,5,4,3,6,7,8], [0,3,6,7,4,1,2,5,8],
	[0,1,4,3,6,7,8,5,2], [0,3,6,7,8,5,4,1,2],
	[0,1,2,5,8,7,4,3,6], [0,3,4,1,2,5,8,7,6],
]
# Each switch changes its own pane and the four edge neighbours.
const CROSS := [11,23,38,89,186,308,200,464,416]
const STARS := [0b101010101,0b010111010,0b111010010,0b101111101,
	0b001010100,0b101010010,0b010101010,0b100010001]
var pid: String
var week: int
var district: int
var lead: int
var cursor := 4
var moved := 0
var helped := false
var won := false
var dawn_reply := ""
var partner_cell := -1
var goal: Array[int] = []
var tiles: Array[int] = []
var start := 0
var end := 8
var lights := 0
var pattern := 0
var switches := 0


static func t(key: String) -> String:
	return LocaleManager.saved_story_line(WORDS.data[key][LocaleManager.language])


static func present(person: String, at: int) -> bool:
	return person in PEOPLE and K.open_receipt(at) and K.partner(at)==person


static func wedding_seen(person: String) -> bool:
	if person=="daeun": return GameState.flags.get("arc_daeun_wedding_day_seen",false)==true
	if person=="jiyeon": return GameState.flags.get("arc_jiyeon_wedding_gap_seen",false)==true
	return false


static func _int(v: Variant, lo: int, hi: int) -> bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>=lo and v<=hi and int(v)==v


static func page(person: String) -> Dictionary:
	var book: Variant=K.state().get(KEY)
	if person not in PEOPLE or not book is Dictionary or not book.get(person) is Dictionary: return {}
	return book[person]


static func shared(person: String, at: int) -> bool:
	# An engagement, the earlier Seoul visit and a drawing from another run
	# cannot open a fifth-year spread.
	return at>=193 and wedding_seen(person) and K.partner(at)==person


static func drawing(person: String, season: int) -> Dictionary:
	if season<0 or season>5: return {}
	if season>=4 and not shared(person,K.VISITS.evening()): return {}
	var row: Variant=page(person).get(str(season))
	if not row is Dictionary or not _int(row.get("at"),4,240) or not _int(row.get("place"),0,3): return {}
	var at:=int(row.at)
	if at%4 or not _int(row.get("lead"),0,1): return {}
	if season<4 and FAIR.season(at)!=season: return {}
	if season>=4 and (at<193 or int(row.lead)!=season-4): return {}
	return {"at":at,"place":int(row.place),"lead":int(row.lead)}


static func sketch(person: String, season: int) -> AtlasTexture:
	if drawing(person,season).is_empty(): return null
	var art:=AtlasTexture.new()
	var sheet: String="sketch_pair" if season>=4 else "sketch_"+person.left(1)
	var slot:=season if season<4 else PEOPLE.find(person)*2+season-4
	art.atlas=ImageRegistry.load_texture(ImageRegistry.LIFE_PRINTS[sheet])
	if not art.atlas: return null
	var size:=art.atlas.get_size()/2
	var inset:=Vector2(12,12)
	art.region=Rect2(Vector2(slot%2,slot/2)*size+inset,size-2*inset)
	art.filter_clip=true
	return art


static func places(person: String) -> int:
	var total:=0
	for key in CITY.IDS:
		if page(person).get(key)==true: total+=1
	return total


static func offers(person: String, at: int) -> Array[String]:
	var choices: Array[String]=[]
	if not present(person,at) or places(person)<2 or page(person).has("gift"): return choices
	for id in K.styles(person):
		if id in K.PRICES and not K.owned(person,id): choices.append(id)
	return choices


static func claim(person: String, at: int, id: String) -> bool:
	if id not in offers(person,at): return false
	var next:=K.state().duplicate(true)
	next[KEY][person].gift=id
	return K._store(next)


static func _dates_in_this_run(person: String) -> Dictionary:
	var book: Variant = GameState.flags.get(KEY)
	if person not in PEOPLE or not book is Dictionary or not book.get(person) is Dictionary: return {}
	return book[person]


static func _completed_date(row: Variant, week: int, place: int = -1) -> Dictionary:
	if not row is Dictionary: return {}
	var i: Variant = row.get("last") if place == -1 else place
	if not _int(i, 0, CITY.IDS.size() - 1): return {}
	var pick: Variant = row.get(CITY.IDS[int(i)])
	if not _int(pick, 0, 1): return {}
	return {"at":week, "place":int(i), "lead":int(pick)}


static func memory(person: String, at: int, place: int = -1) -> Dictionary:
	var rows := _dates_in_this_run(person)
	if rows.is_empty(): return {}
	# The last new visit in a month owns that month's echo. Replaying an
	# earlier board must never replace the first choice on that board.
	for w in range(mini(240,at-at%4),0,-4):
		var date := _completed_date(rows.get(str(w)), w, place)
		if not date.is_empty(): return date
	return {}


# Profile sketches can span several lives. Use the dates on the receipts
# of one partner in this save, including the first dates in older saves.
static func seasons_this_run(person: String, through_week: int) -> int:
	var rows := _dates_in_this_run(person)
	if rows.is_empty(): return 0
	var mask := 0
	for at in range(4, mini(through_week, 240) + 1, 4):
		if not _completed_date(rows.get(str(at)), at).is_empty():
			mask |= 1 << FAIR.season(at)
	return mask


static func phrase(person: String, row: Dictionary, suffix: String) -> String:
	return t(person+str(row.place)+str(row.lead)+suffix)


static func epilogue(person: String) -> String:
	if person!=K.VISITS.partner(): return ""
	var row:=memory(person,GameState.turn)
	return "" if row.is_empty() else phrase(person,row,"End")


func _init(person: String, at: int, i: int, first: int) -> void:
	pid=person
	week=at
	district=i
	lead=first
	if i<0 or i>3 or pid not in PEOPLE or first not in [0,1]: return
	var rng:=RandomNumberGenerator.new()
	rng.seed=10007*at+3571*i+97*first
	if pid=="daeun":
		_paths(rng)
	else:
		pattern=STARS[(i*2+first+at/4)%STARS.size()]
		lights=pattern
		var target:=4+(at/4+i)%4
		while _bits(switches)<target:
			var cell:=rng.randi_range(0,8)
			if not (switches & (1<<cell)): _flip(cell)
	if lead==1:
		partner_cell=optimal()
		_touch(partner_cell)


func _paths(rng: RandomNumberGenerator) -> void:
	var route: Array=ROUTES[rng.randi_range(0,ROUTES.size()-1)].duplicate()
	if lead: route.reverse()
	start=route[0]
	end=route[8]
	goal.resize(9)
	for j in 8:
		var a:=int(route[j])
		var b:=int(route[j+1])
		var d: int={-3:0,1:1,3:2,-1:3}[b-a]
		goal[a]|=1<<d
		goal[b]|=1<<((d+2)%4)
	tiles=goal.duplicate()
	# Vary both the route and the number of misoriented pieces each month.
	var target:=4+(week/4+district)%4
	var turned:=0
	while turned<target:
		var cell:=rng.randi_range(0,8)
		if tiles[cell]!=goal[cell]: continue
		for j in rng.randi_range(1,3): _touch(cell)
		if tiles[cell]!=goal[cell]: turned+=1


static func _bits(n: int) -> int:
	var total:=0
	while n:
		total+=1
		n&=n-1
	return total


func _flip(cell: int) -> void:
	lights^=CROSS[cell]
	switches^=1<<cell


func _touch(cell: int) -> void:
	if pid=="daeun":
		var mask:=tiles[cell]
		tiles[cell]=((mask<<1)&15)|(mask>>3)
	else: _flip(cell)


func optimal() -> int:
	for i in 9:
		if pid=="daeun":
			if tiles[i]!=goal[i]: return i
		elif switches & (1<<i): return i
	return -1


func remaining() -> int:
	if pid=="jiyeon": return _bits(lights^pattern)
	var n:=0
	for i in 9: n+=int(tiles[i]!=goal[i])
	return n


func choose(cell: int) -> bool:
	if won or cell<0 or cell>=9: return false
	cursor=cell
	_touch(cell)
	moved+=1
	if lead==0:
		# She takes the last turn only when it will really finish the board.
		var last:=optimal()
		if last>=0:
			_touch(last)
			if optimal()==-1: partner_cell=last
			elif pid=="daeun":
				for j in 3: _touch(last)
			else: _touch(last)
	won=optimal()==-1
	return true


func puzzle_key() -> String:
	return "%d_%d_%d"%[week,district,lead]


func best() -> int:
	var n: Variant=page(pid).get(puzzle_key())
	return int(n) if _int(n,1,999999) else 0


func commit() -> bool:
	if not won or moved<=0 or district<0 or district>=4 or lead not in [0,1] or not present(pid,week): return false
	var flags: Dictionary=GameState.flags
	var previous: Variant=flags.get(KEY,{})
	if not previous is Dictionary or not previous.get(pid,{}) is Dictionary: return false
	var next:=K.state().duplicate(true)
	if not next.get(KEY,{}) is Dictionary or not next.get(KEY,{}).get(pid,{}) is Dictionary: return false
	var saved: Dictionary=previous.duplicate(true)
	if not saved.has(pid): saved[pid]={}
	var key:=str(week)
	var here: String=CITY.IDS[district]
	if not saved[pid].get(key,{}) is Dictionary: return false
	if not saved[pid].has(key): saved[pid][key]={}
	var entry: Dictionary=saved[pid][key]
	if entry.has(here) and entry[here]!=lead: return false
	if not entry.has(here):
		entry[here]=lead
		entry.last=district
		var had:=flags.has(KEY)
		flags[KEY]=saved
		if not VISITS.save_encounter(pid, entry, here):
			if had: flags[KEY]=previous
			else: flags.erase(KEY)
			return false
		dawn_reply = entry.get("fifth_dawn_" + here, "")
	if not next.has(KEY): next[KEY]={}
	if not next[KEY].has(pid): next[KEY][pid]={}
	var book: Dictionary=next[KEY][pid]
	var season:=FAIR.season(week)
	var pages: Array[int]=[season]
	if shared(pid,week): pages.append(4+lead)
	for index in pages:
		if drawing(pid,index).is_empty():
			book[str(index)]={"at":week,"place":district,"lead":lead}
	book[here]=true
	if not helped and (not best() or moved<best()): book[puzzle_key()]=moved
	return K._store(next)
