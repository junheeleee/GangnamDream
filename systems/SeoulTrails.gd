extends RefCounted
## Two exposures from one evening. The other route can be taken on a
## later receipt. A practice puzzle never rewrites a shared memory.
const ALBUM := preload("res://systems/SeoulAlbum.gd")
const CITY := ALBUM.CITY
const K := CITY.K
const M := CITY.M
const LOCALS := preload("res://systems/SeoulLocals.gd")
const TEXT := preload("res://locale/seoul_trails.json")
const KEY := "seoul_trails"
# Indices in SeoulLocals.SPOTS. Column zero is the starting point.
const ROUTES := [[2,0,3],[1,3,2],[4,5,2],[6,7,0],[8,9,7],[10,11,6]]
const WAY := ["solo","daeun","jiyeon"]
const LIMIT := 9999

var pid: String
var week: int
var route: int
var side: int
var cols: int
var rows: int
var tiles: Array[int] = []
var held := -1
var moves := 0
var helped := false
var done := false


static func t(key: String) -> String:
	return TEXT.data[key][LocaleManager.language]


static func voice(person: String, i: int, key: String) -> String:
	return t(WAY[ALBUM.PEOPLE.find(person)] + str(i) + key)


static func address(i: int, arm: int) -> String:
	return LOCALS.title(ROUTES[i][arm+1])


static func image(i: int, arm: int, at: int) -> AtlasTexture:
	var spot: int = ROUTES[i][arm+1]
	var id: String = M.local_card(spot,at) if spot<4 else LOCALS.SPOTS[spot]
	return M.picture(id)


static func available(i: int, at: int) -> bool:
	return i>=0 and i<ROUTES.size() and LOCALS.open(ROUTES[i][1],at) \
			and LOCALS.open(ROUTES[i][2],at) and LOCALS.open(ROUTES[i][0],at)


static func allowed(person: String, at: int) -> bool:
	return K.open_receipt(at) and (person=="" or (person in ALBUM.PEOPLE and CITY.companion(at)==person))


static func key(person: String, i: int, arm: int) -> String:
	return "%s/%d/%d"%[WAY[ALBUM.PEOPLE.find(person)],i,arm]


static func _number(n: Variant) -> bool:
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n) and n>=0 and n<=LIMIT and n==int(n)


static func read(person: String, i: int, arm: int, at: int) -> Dictionary:
	if person not in ALBUM.PEOPLE or arm not in [0,1] or not available(i,mini(240,at-at%4)): return {}
	var book: Variant = GameState.flags.get(KEY)
	if not book is Dictionary: return {}
	var raw: Variant = book.get(key(person,i,arm))
	if not raw is Array or raw.size()!=2: return {}
	for n in raw:
		if not _number(n): return {}
	var first := int(raw[0])
	if first>at or not available(i,first): return {}
	if raw[1]>0 and raw[1]<(3 if i<4 else 4)*(2 if i<2 else 3)-1: return {}
	# Retain the actual month of the first photograph, even after practice.
	return {"pid":person,"route":i,"side":arm,"week":first,"best":int(raw[1])}


static func pages(person: String, i: int, at: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for arm in 2:
		var row := read(person,i,arm,at)
		if not row.is_empty(): result.append(row)
	result.sort_custom(func(a,b): return a.week<b.week)
	if result.size()==2 and result[0].week==result[1].week: return []
	return result


static func count(person: String, at: int) -> int:
	var n := 0
	for i in ROUTES.size(): n+=pages(person,i,at).size()
	return n


static func total(at: int) -> int:
	if not GameState.flags.has(KEY): return 0
	var n:=0
	for who in ALBUM.PEOPLE: n+=count(who,at)
	return n


static func can_take(person: String, i: int, arm: int, at: int) -> bool:
	if not allowed(person,at) or not available(i,at) or arm not in [0,1]: return false
	var other := read(person,i,1-arm,at)
	return other.is_empty() or other.week!=at or not read(person,i,arm,at).is_empty()


static func pin(person: String, i: int, at: int) -> bool:
	if pages(person,i,at).size()!=2: return false
	var tag := "trip/"+key(person,i,0)
	return ALBUM._write("display","" if ALBUM.book().get("display")==tag else tag,at)


static func display(at: int) -> Array[Dictionary]:
	var code: Variant=ALBUM.book().get("display")
	if not code is String or not code.begins_with("trip/"): return []
	for person in ALBUM.PEOPLE:
		for i in ROUTES.size():
			if code=="trip/"+key(person,i,0):
				var photos := pages(person,i,at)
				if photos.size()==2: return photos
	return []


static func epilogue(person: String) -> String:
	if person=="" or K.VISITS.partner()!=person: return ""
	# The print deliberately kept on the desk wins over a later outing.
	var shown:=display(GameState.turn)
	if shown.size()==2 and shown[1].pid==person:
		return voice(person,shown[1].route,"end"+str(shown[1].side))
	var latest := {}
	for i in ROUTES.size():
		var photos := pages(person,i,GameState.turn)
		if photos.size()!=2: continue
		var row := photos.back() as Dictionary
		if latest.is_empty() or row.week>latest.week: latest=row
	if latest.is_empty(): return ""
	return voice(person,latest.route,"end"+str(latest.side))


func _init(person: String, at: int, i: int, arm: int) -> void:
	pid=person
	week=at
	route=i
	side=arm
	if not available(i,at) or person not in ALBUM.PEOPLE or arm not in [0,1]: return
	cols=3 if i<4 else 4
	rows=2 if i<2 else 3
	# Stable deal for a comparable record. A single long cycle guarantees
	# that no piece starts solved and the optimum is exactly N-1 swaps.
	for index in cols*rows: tiles.append(index)
	var rng:=RandomNumberGenerator.new()
	rng.seed=8301+i*113+arm*37+ALBUM.PEOPLE.find(person)*7
	for index in range(tiles.size()-1,0,-1):
		_swap(index,rng.randi_range(0,index-1))


func _swap(a: int,b: int) -> void:
	var tmp:=tiles[a]
	tiles[a]=tiles[b]
	tiles[b]=tmp


func select(index: int) -> void:
	if done or index<0 or index>=tiles.size(): return
	if held<0:
		held=index
		return
	if held!=index:
		_swap(held,index)
		moves+=1
		done=tiles_is_complete()
	held=-1


func tiles_is_complete() -> bool:
	if tiles.is_empty(): return false
	for j in tiles.size():
		if tiles[j]!=j: return false
	return true


func assist() -> void:
	if done: return
	for j in tiles.size():
		if tiles[j]!=j:
			helped=true
			held=j
			select(tiles.find(j))
			return


func commit(skip := false) -> bool:
	if not can_take(pid,route,side,week) or tiles.is_empty(): return false
	if not skip and (not done or not tiles_is_complete() or moves<tiles.size()-1): return false
	var old: Variant=GameState.flags.get(KEY,{})
	if not old is Dictionary: return false
	var code:=key(pid,route,side)
	var prior:=read(pid,route,side,week)
	if old.has(code) and prior.is_empty(): return false
	var best:=int(prior.get("best",0))
	if not skip and not helped and moves<=LIMIT and (best==0 or moves<best): best=moves
	if not prior.is_empty() and best==prior.best: return true
	var next: Dictionary=old.duplicate()
	next[code]=[int(prior.get("week",week)),best]
	var existed:=GameState.flags.has(KEY)
	GameState.flags[KEY]=next
	if SaveManager.autosave(): return true
	if existed: GameState.flags[KEY]=old
	else: GameState.flags.erase(KEY)
	return false
