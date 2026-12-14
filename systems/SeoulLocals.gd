extends RefCounted
## Optional puzzles on the current month's receipt. No wall clock, money,
## companion flags or global album. A replay can't stand in for a new visit.
const CITY := preload("res://systems/SeoulOuting.gd")
const M := CITY.M
const WORDS := preload("res://locale/seoul_locals.json")
const STORE := "seoul_notebooks"
const SPOTS := ["river","atelier","market","tower","ikseon","palace","hongdae","namsan","yeouido","jamsil","hannam","cheongdam"]
const GAMES := ["light","thread","wire","light","thread","light","wire","wire","thread","light","wire","thread"]
const VIEWS := ["hangang_riverside","leather","mail","rooftop_night","ikseon","palace","hongdae","namsan_cable_car","yeouido","jamsil","hannam","cheongdam"]
const DIR := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
# Open trails, not closed loops. Unused squares on the thread sheets have no dot.
const STITCHES := [
	[0,1,2,3,7,6,5,9,8,12,13,14,10,11],
	[1,0,4,8,12,13,9,5,6,7,11,15,14,10],
	[0,4,5,1,2,3,7,11,10,9,13,14,15],
	[3,7,6,2,1,5,4,8,12,13,9,10,11,15],
	[5,1,0,4,8,9,13,14,15,11,7,3,2,6],
	[7,3,2,1,0,4,5,9,8,12,13,14,10,11,15],
]
const LINES := [
	[0,1,2,3,7,6,5,4,8,9,10,11,15,14,13,12],
	[0,4,8,12,13,9,5,1,2,6,10,14,15,11,7,3],
	[0,1,2,3,7,11,15,14,10,6,5,9,13,12,8,4],
	[1,0,4,8,12,13,9,5,6,10,14,15,11,7,3,2],
	[4,0,1,5,9,8,12,13,14,15,11,10,6,2,3,7],
]

var site: int
var week: int
var kind: String
var size: int
var cells: Array[int]=[]
var solution: Array[int]=[]
var trail: Array[int]=[]
var moves:=0
var helped:=false
var finished:=false
var suggestion:=-1


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func title(i: int) -> String:
	return CITY.line(SPOTS[i]) if i<4 else M.line(SPOTS[i])


static func open(i: int, at: int) -> bool:
	return at>=4 and at<=240 and at%4==0 and i>=0 and i<4+M.unlocked(at)


static func entries() -> Dictionary:
	var d: Variant=GameState.flags.get(STORE,{})
	return d if d is Dictionary else {}


static func history(i: int, at: int) -> Dictionary:
	if not open(i,at): return {}
	var row: Variant=entries().get(SPOTS[i])
	if not row is Dictionary: return {}
	for key in ["first","second","last","best"]:
		var v: Variant=row.get(key)
		if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(v) or v!=int(v) or v<0: return {}
	var first:=int(row.first)
	var second:=int(row.second)
	var last:=int(row.last)
	if not open(i,first) or not open(i,last) or first>last or last>at: return {}
	if second!=0 and (not open(i,second) or second<=first or second>last): return {}
	if second==0 and last!=first: return {}
	return {"first":first,"second":second,"last":last,"best":int(row.best)}


static func regular(i: int, at: int) -> bool:
	return history(i,at).get("second",0)>0


static func guest(i: int, at: int) -> bool:
	# Local event dates are stable on reload. A missed guest can return.
	var h:=history(i,at)
	return not h.is_empty() and h.first<at and (at/4+i*3+h.first/4)%4==0


static func cover(at: int) -> int:
	var key: Variant=entries().get("cover")
	var i:=SPOTS.find(key) if key is String else -1
	return i if regular(i,at) else -1


static func scenery(i: int) -> Texture2D:
	var key: String=VIEWS[i]
	return M.picture(key) if key in M.CARDS else ImageRegistry.load_texture(ImageRegistry.get_background(key))


static func _save(key: String,value: Variant, at: int) -> bool:
	if not CITY.K.open_receipt(at): return false
	var had:=GameState.flags.has(STORE)
	var old: Variant=GameState.flags.get(STORE,{})
	if not old is Dictionary: return false
	var next: Dictionary=old.duplicate()
	next[key]=value
	GameState.flags[STORE]=next
	if SaveManager.autosave(): return true
	if had: GameState.flags[STORE]=old
	else: GameState.flags.erase(STORE)
	return false


static func display(i: int, at: int) -> bool:
	if i!=-1 and not regular(i,at): return false
	return _save("cover","" if i==-1 else SPOTS[i],at)


func commit() -> bool:
	if not finished or not open(site,week) or moves<1 or not _complete(): return false
	var row:=history(site,week)
	if row.is_empty():
		if entries().has(SPOTS[site]): return false
		row={"first":week,"last":week,"second":0,"best":0}
	var next:=row.duplicate()
	if week>row.first and row.second==0: next.second=week
	next.last=week
	if not helped and (next.best==0 or moves<next.best): next.best=moves
	if row==next and entries().has(SPOTS[site]): return CITY.K.open_receipt(week)
	return _save(SPOTS[site],next,week)


func _init(i: int, at: int) -> void:
	site=i
	week=at
	kind=GAMES[i]
	size=3 if kind=="light" else 4
	reset()


func _adjacent(n: int,dir: int) -> int:
	var p: Vector2i=Vector2i(n%size,n/size)+DIR[dir]
	if p.x<0 or p.y<0 or p.x>=size or p.y>=size: return -1
	return p.y*size+p.x


func _toggle(n: int) -> void:
	cells[n]^=1
	for d in 4:
		var near:=_adjacent(n,d)
		if near>=0: cells[near]^=1
	# For a three-by-three cross puzzle the inverse is unique.
	solution[n]^=1


func _rotate(mask: int) -> int:
	return ((mask<<1)&15)|(mask>>3)


func reset() -> void:
	moves=0
	suggestion=-1
	finished=false
	trail.clear()
	cells.resize(size*size)
	solution.resize(size*size)
	cells.fill(0)
	solution.fill(0)
	var rng:=RandomNumberGenerator.new()
	rng.seed=0x53454f55+week*173+site*17
	if kind=="light":
		cells.fill(1)
		while solution.count(1)<4+site%3:
			var lamp:=rng.randi_range(0,8)
			if not solution[lamp]: _toggle(lamp)
		return
	var shapes:=STITCHES if kind=="thread" else LINES
	var path: Array[int]=[]
	var spin: int=(site+week/4)%4
	for pos in shapes[rng.randi_range(0,shapes.size()-1)]:
		var p:=Vector2i(pos%4,pos/4)
		for step in spin: p=Vector2i(3-p.y,p.x)
		path.append(p.x+p.y*4)
	if rng.randi()%2: path.reverse()
	if kind=="thread":
		for pos in path: cells[pos]=1
		trail.append(path[0])
		return
	for j in path.size():
		var n:=path[j]
		for d in 4:
			var neighbor:=_adjacent(n,d)
			if (j>0 and neighbor==path[j-1]) or (j+1<path.size() and neighbor==path[j+1]):
				solution[n]|=1<<d
	cells=solution.duplicate()
	# Scramble six distinct pieces by one inverse turn each.
	while moves<6:
		var n:=rng.randi_range(0,15)
		if cells[n]==solution[n]:
			cells[n]=_rotate(_rotate(_rotate(cells[n])))
			moves+=1
	moves=0


func _complete() -> bool:
	if kind=="light": return not cells.has(0)
	if kind=="thread": return trail.size()==cells.count(1)
	# Accept alternate solutions, but reject closed islands.
	var seen: Array[int]=[0]
	var cursor:=0
	while cursor<seen.size():
		var n:=seen[cursor]
		cursor+=1
		for d in 4:
			if cells[n]&(1<<d):
				var near:=_adjacent(n,d)
				if near<0 or not (cells[near]&(1<<((d+2)%4))): return false
				if not seen.has(near): seen.append(near)
	return seen.size()==16


func tap(n: int) -> bool:
	if finished or n<0 or n>=cells.size(): return false
	if kind=="light": _toggle(n)
	elif kind=="wire": cells[n]=_rotate(cells[n])
	else:
		if not cells[n]: return false
		if trail.size()>1 and n==trail[-2]: trail.pop_back()
		else:
			if trail.has(n) or not _near(trail.back(),n): return false
			trail.append(n)
	moves+=1
	suggestion=-1
	finished=_complete()
	return true


func _near(a: int,b: int) -> bool:
	for d in 4:
		if _adjacent(a,d)==b: return true
	return false


func _trace(path: Array[int]) -> bool:
	if path.size()==cells.count(1): return true
	for d in 4:
		var n:=_adjacent(path.back(),d)
		if n<0 or cells[n]!=1 or path.has(n): continue
		path.append(n)
		if _trace(path): return true
		path.pop_back()
	return false


func hint() -> int:
	if finished: return -1
	helped=true
	if kind=="light": suggestion=solution.find(1)
	elif kind=="wire":
		for i in cells.size():
			if cells[i]!=solution[i]:
				suggestion=i
				break
	else:
		var path:=trail.duplicate()
		suggestion=path[trail.size()] if _trace(path) else trail[-2]
	return suggestion


static func total(at: int) -> int:
	var count:=0
	for i in SPOTS.size():
		if regular(i,at): count+=1
	return count
