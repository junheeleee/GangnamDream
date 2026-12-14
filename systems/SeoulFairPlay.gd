extends RefCounted
## One board per place, month and difficulty. The pin case travels between runs.
## Invitations are personal to the resident and the current playthrough.
const CITY := preload("res://systems/SeoulOuting.gd")
const K := CITY.K
const LOCAL := preload("res://systems/SeoulLocals.gd")
const WORDS := preload("res://locale/seoul_fair.json")
const STORE := "seoul_fair"
const SEASONS := ["spring","summer","autumn","winter"]
const GAMES := ["kite","scent","alley","neon"]
const DELTA := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const CAPACITY := [8,5,3]

var district: int
var week: int
var hard: bool
var count:=0
var helped:=false
var won:=false
var progress:=0
var cursor:=0
var source:=-1
var wind: Array[int]=[]
var targets: Array[int]=[]
var jars: Array[int]=[8,0,0]
var route: Array[int]=[]
var streets: Array[int]=[]
var hint_cell:=-1
var status:=""


static func t(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func season(at: int) -> int:
	return CITY.M.CARDS.find(CITY.M.season(at))


static func guest(i: int,at: int) -> bool:
	# A travelling visitor appears in one of the four neighbourhoods each month.
	return (at/4-1+at/48)%4==i


static func first(i: int,at: int) -> int:
	var data: Variant=GameState.flags.get(STORE,{})
	if not data is Dictionary or i<0 or i>=4: return 0
	var v: Variant=data.get(CITY.IDS[i],0)
	if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(v) or int(v)!=v: return 0
	return int(v) if v>=4 and v<=at and int(v)%4==0 else 0


static func invited(i: int,at: int) -> bool:
	var prior:=first(i,at)
	return (prior>0 and prior<at) or LOCAL.regular(i,at) or guest(i,at)


static func case_data() -> Dictionary:
	var data: Variant=K.state().get(STORE,{})
	return data if data is Dictionary else {}


static func rank(pin: int) -> int:
	if pin<0 or pin>=16: return 0
	var v: Variant=case_data().get(str(pin),0)
	# JSON.parse_string loads numbers as floats. Array.has uses strict types.
	if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v): return 0
	return int(v) if v==1 or v==2 else 0


static func selected() -> int:
	var v: Variant=case_data().get("wear",-1)
	if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or int(v)!=v: return -1
	return int(v) if rank(int(v))>0 else -1


static func total() -> int:
	var n:=0
	for i in 16: n+=int(rank(i)>0)
	return n


static func wear(pin: int,at: int) -> bool:
	if not K.open_receipt(at) or (pin!=-1 and rank(pin)==0): return false
	if not K.state().get(STORE,{}) is Dictionary: return false
	var updated:=K.state().duplicate(true)
	var data:=case_data().duplicate()
	data.wear=pin
	updated[STORE]=data
	return K._store(updated)


func pin_id() -> int:
	return 4*district+season(week)


static func record_key(i: int,at: int,expert: bool) -> String:
	return "%s_%d_%d"%[GAMES[i],at,int(expert)]


func board_key() -> String:
	return record_key(district,week,hard)


func best() -> int:
	return record(board_key())


static func record(key: String) -> int:
	var v: Variant=case_data().get(key,0)
	if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or int(v)!=v: return 0
	return int(v) if v>0 else 0


func commit() -> bool:
	if not won or count<1 or not K.open_receipt(week) or (hard and not invited(district,week)): return false
	var flags: Dictionary=GameState.flags
	var previous: Variant=flags.get(STORE,{})
	if not previous is Dictionary or not K.state().get(STORE,{}) is Dictionary: return false
	# Persist the meeting first. On a failed profile write the win can be retried.
	if not first(district,week):
		var next: Dictionary=previous.duplicate()
		var had:=flags.has(STORE)
		next[CITY.IDS[district]]=week
		flags[STORE]=next
		if not SaveManager.autosave():
			if had: flags[STORE]=previous
			else: flags.erase(STORE)
			return false
	var data:=case_data().duplicate()
	data[str(pin_id())]=maxi(rank(pin_id()),2 if hard and not helped else 1)
	if not helped and (not best() or count<best()): data[board_key()]=count
	if data==case_data(): return true
	var updated:=K.state().duplicate()
	updated[STORE]=data
	return K._store(updated)


func _init(i: int,at: int,expert: bool=false) -> void:
	district=i
	week=at
	hard=expert
	var rng:=RandomNumberGenerator.new()
	rng.seed=0x737072+at*1237+i*83+int(expert)
	match i:
		0:
			cursor=40
			for j in (5 if hard else 3):
				var drift:=rng.randi_range(0,3)
				var distance:=rng.randi_range(1,3 if hard else 2)
				var offset: Vector2i=DELTA[drift]*distance
				wind.append(offset.x+offset.y*9)
				var aim:=Vector2i(rng.randi_range(1,7),rng.randi_range(1,7))
				aim.x=clampi(aim.x,1-offset.x,7-offset.x)
				aim.y=clampi(aim.y,1-offset.y,7-offset.y)
				if aim==Vector2i(4,4): aim.x-=1 if offset.x>=0 else -1
				targets.append(aim.x+aim.y*9+wind.back())
		1:
			var options:=_mixtures()
			targets.assign(options[rng.randi_range(0,options.size()-1)])
		2:
			_streets(rng)
		3:
			for j in (7 if hard else 4):
				var n:=rng.randi_range(0,3)
				if j>0 and n==targets.back(): n=(n+1+rng.randi_range(0,2))%4
				targets.append(n)


static func _pour(fill: Array,from: int,to: int) -> Array:
	var next:=fill.duplicate()
	var amount:=mini(fill[from],CAPACITY[to]-fill[to])
	next[from]-=amount
	next[to]+=amount
	return next


# Enumerate the small reachable state space, keeping a shortest first action.
static func _paths(start: Array) -> Dictionary:
	var pending: Array=[start]
	var found: Dictionary={start:[]}
	for current in pending:
		for a in 3:
			for b in 3:
				if a==b: continue
				var next:=_pour(current,a,b)
				if not found.has(next):
					found[next]=found[current]+[a,b]
					pending.append(next)
	return found


func _mixtures() -> Array:
	var options: Array=[]
	var paths:=_paths(jars)
	for state in paths:
		var depth: int=paths[state].size()/2
		if (depth>=5 if hard else depth in [2,3,4]): options.append(state)
	return options


func _next(n: int,d: int) -> int:
	var p: Vector2i=Vector2i(n%4,n/4)+DELTA[d]
	return p.x+p.y*4 if Rect2i(0,0,4,4).has_point(p) else -1


func _streets(rng: RandomNumberGenerator) -> void:
	# Grow a connected street plan, then add shortcuts in the daytime route.
	streets.resize(16)
	streets.fill(0)
	var seen: Array[int]=[0]
	while seen.size()<16:
		var choices: Array[int]=[]
		for n in seen:
			for d in 4:
				var v:=_next(n,d)
				if v>=0 and v not in seen: choices.append(4*n+d)
		var edge:=choices[rng.randi_range(0,choices.size()-1)]
		var n:=edge/4
		var d:=edge%4
		var v:=_next(n,d)
		streets[n]|=1<<d
		streets[v]|=1<<((d+2)%4)
		seen.append(v)
	if not hard:
		for n in range(0,15,3):
			var d:=1 if n%4!=3 else 2
			var v:=_next(n,d)
			streets[n]|=1<<d
			streets[v]|=1<<((d+2)%4)
	var first_stop:=rng.randi_range(1,6)
	targets=[first_stop,15]
	if hard: targets.insert(1,rng.randi_range(8,14))
	route=[0]


func _step_to(goal: int) -> int:
	var pending: Array[int]=[route.back()]
	var paths: Dictionary={route.back():[]}
	for n in pending:
		if n==goal: return paths[n][0]
		for d in 4:
			if not (streets[n] & (1<<d)): continue
			var v:=_next(n,d)
			if not paths.has(v):
				paths[v]=paths[n]+[v]
				pending.append(v)
	return -1


func optimal() -> int:
	match district:
		0: return targets[progress]-wind[progress]
		1:
			var path: Array=_paths(jars)[targets]
			if source==-1: return path[0]
			return path[1] if source==path[0] else source
		2: return _step_to(targets[progress])
		_: return targets[progress]


func hint() -> void:
	if won: return
	helped=true
	hint_cell=optimal()
	cursor=hint_cell
	status="undo" if district==1 and cursor==source else "hinted"


func move(delta: Vector2i) -> void:
	var cols: int=[9,3,4,4][district]
	var rows: int=[9,1,4,1][district]
	cursor=clampi(cursor%cols+delta.x,0,cols-1)+cols*clampi(cursor/cols+delta.y,0,rows-1)


func choose(n: int) -> bool:
	if won or n<0 or n>=[81,3,16,4][district]: return false
	cursor=n
	status=""
	hint_cell=-1
	match district:
		0:
			count+=1
			if n+wind[progress]!=targets[progress]:
				status="miss"
				return true
			progress+=1
		1:
			if source==-1:
				if not jars[n]: status="empty"
				else: source=n
				return true
			if source==n:
				source=-1
				return true
			if jars[n]==CAPACITY[n]:
				status="full"
				return false
			jars.assign(_pour(jars,source,n))
			source=-1
			count+=1
			won=jars==targets
			return true
		2:
			var from: int=route.back()
			var d: int=[-4,1,4,-1].find(n-from)
			if d<0 or not (streets[from] & (1<<d)):
				status="closed"
				return false
			route.append(n)
			count+=1
			if n==targets[progress]: progress+=1
		3:
			count+=1
			if n!=targets[progress]:
				status="again"
				progress=0
				return true
			progress+=1
	won=progress==targets.size()
	return true
