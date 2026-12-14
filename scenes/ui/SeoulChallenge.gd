extends Control
## Local, replayable activities. This node never changes the calendar, wallet
## or global RNG. Its parent commits only a finished score.
signal scored(value: int)
signal changed
const CITY := preload("res://systems/SeoulOuting.gd")
const INK := Color("15191c")
const CREAM := Color("e9dfc6")
const GOLD := Color("edbb51")
const TEAL := Color("7bb4ad")
const RED := Color("df8166")
const WIDTH := 620.0
const HEIGHT := 395.0
var district: int
var tier: int
var active := false
var started := false
var marathon := false
var step := 0
var chain := 0
var longest := 0
var start_ms := 0
var attempt := {}
var progress := 0.0
var points := 0
var total := 0
var tiles := range(9)
var held := -1
var lane := 1
var cursor := 4
var target := 0.5
var order: Array[int] = []
var picks: Array[int] = []
var hits: Array[float] = []
var rng := RandomNumberGenerator.new()
var peek := false
var aided := false
var previous := 0
var reduced := false
var plate: AtlasTexture


func setup(index: int, level: int) -> void:
	district = index
	marathon = index == 0 and level == 3
	tier = 2 if marathon else level
	rng.randomize()
	plate = AtlasTexture.new()
	plate.atlas = load(ImageRegistry.LIFE_PRINTS["trip_details"])
	var half := plate.atlas.get_size()/2
	plate.region = Rect2(Vector2(index%2,index/2)*half+Vector2(4,4),half-Vector2(8,8))
	plate.filter_clip = true
	reduced = bool(SaveManager.get_setting("reduce_motion",false))
	custom_minimum_size = Vector2(WIDTH,HEIGHT)
	mouse_filter = MOUSE_FILTER_STOP
	match district:
		0:
			total = 4 if marathon else 8 + 2*tier
			var last := 1
			for n in total:
				last = posmod(last + rng.randi_range(1,2),3)
				order.append(last)
		1:
			total = 4 + tier
			target = rng.randf_range(.25,.75)
		2:
			total = 3 + tier
			for n in total: order.append(rng.randi_range(0,2))
		3:
			total = 2+tier*2
			plate = CITY.M.picture("roof")
			# A single cycle of n distinct positions needs exactly n-1 swaps.
			var pool := range(9)
			var first: int = pool.pop_at(rng.randi_range(0,8))
			for n in total:
				_swap(first,pool.pop_at(rng.randi_range(0,pool.size()-1)))
	set_process(false)
	queue_redraw()


func _swap(a: int,b: int) -> void:
	var old: int = tiles[a]
	tiles[a] = tiles[b]
	tiles[b] = old


func cancel_pick() -> bool:
	if not active or district != 3 or (held < 0 and not peek): return false
	if peek: peek = false
	else: held = -1
	changed.emit()
	queue_redraw()
	return true


func start() -> void:
	if started: return
	started = true
	start_ms = Time.get_ticks_msec()
	active = true
	set_process(district < 2)
	changed.emit()
	queue_redraw()


func _process(delta: float) -> void:
	if not active or not is_visible_in_tree(): return
	var elapsed := minf(.06,delta)
	if district == 0:
		var interval := maxf(.64,1.08-.04*floorf(step/5.0)) if marathon else 1.6-.26*tier
		progress += elapsed/interval
		if progress >= 1:
			progress -= 1
			if marathon:
				# Only four upcoming gates are ever needed, even on long rides.
				if lane != order[0]:
					_finish(step)
					return
				AudioManager.play("ink_move",-7)
				step += 1
				order.pop_front()
				order.append(posmod(order.back()+rng.randi_range(1,2),3))
				changed.emit()
			else: _submit(100 if lane == order[step] else 0)
	elif district == 1:
		progress = fmod(progress + elapsed*(.61+.16*tier),2.0)
	queue_redraw()


func _submit(value: int) -> void:
	if district == 1: AudioManager.play_varied("document_stamp",-8)
	elif district == 2: AudioManager.play("ink_move",-8)
	elif value > 0: AudioManager.play("ink_move",-7)
	previous = value
	chain = chain+1 if value > 0 else 0
	longest = maxi(longest,chain)
	points += value
	step += 1
	if step >= total:
		_finish(roundi(float(points)/total))
	else:
		changed.emit()
	queue_redraw()


func _finish(value: int) -> void:
	active = false
	set_process(false)
	var measure := longest
	if district == 1:
		var precision := 0.0
		for offset in hits: precision += maxf(0.0,100.0-absf(offset)*(230+40*tier))
		measure = roundi(precision*100/total)
	elif district == 3: measure = step
	if not aided and measure > 0:
		attempt = {"value":measure,"ms":maxi(1,Time.get_ticks_msec()-start_ms)}
	scored.emit(value)


func move(dir: Vector2i) -> void:
	if not active: return
	match district:
		0,2: lane = clampi(lane+dir.x,0,2)
		3: cursor = clampi(cursor%3+dir.x,0,2) + 3*clampi(cursor/3+dir.y,0,2)
	queue_redraw()


func confirm() -> void:
	if not active: return
	match district:
		1:
			var offset := pingpong(progress,1.0)-target
			var accuracy := clampi(roundi(100-absf(offset)*(230+40*tier)),0,100)
			hits.append(offset)
			target = rng.randf_range(.2,.44) if target >= .5 else rng.randf_range(.56,.8)
			_submit(accuracy)
		2:
			peek = false
			picks.append(lane)
			_submit((75 if aided else 100) if lane == order[step] else 0)
		3:
			AudioManager.play("click",-7)
			if peek: peek = false
			elif held == cursor: held = -1
			elif held < 0: held = cursor
			else:
				_swap(held,cursor)
				held = -1
				step += 1
			if tiles == range(9):
				_finish(maxi(60,100-maxi(0,step-total)*4-int(aided)*20))
			else: changed.emit()
	queue_redraw()


func assist() -> void:
	if not active or district < 2: return
	peek = not peek
	aided = true
	changed.emit()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not active or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed: return
	accept_event()
	var pos: Vector2 = event.position / size * Vector2(WIDTH,HEIGHT)
	if district == 3:
		var col := floori((pos.x-10)/200)
		var row := floori((pos.y-7)/127)
		if col < 0 or col > 2 or row < 0 or row > 2: return
		cursor = 3*row+col
	elif district == 0:
		lane = clampi(floori((pos.x-115)/130),0,2)
	elif district == 2:
		if pos.y < 206 or pos.y > 320 or pos.x < 73 or pos.x >= 547: return
		lane = floori((pos.x-73)/161)
		if pos.x > 225+161*lane: return
	confirm()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,size/Vector2(WIDTH,HEIGHT))
	draw_texture_rect(plate,Rect2(0,0,WIDTH,HEIGHT),false)
	draw_rect(Rect2(0,0,WIDTH,HEIGHT),Color(INK,.12))
	match district:
		0: _river()
		1: _workshop()
		2: _stalls()
		3: _skyline()


func _river() -> void:
	for x in [115,245,375,505]:
		draw_dashed_line(Vector2(x,0),Vector2(x,HEIGHT),Color(CREAM,.44),2,14)
	var bike := Vector2(180+lane*130,307)
	draw_rect(Rect2(bike.x-63,0,126,HEIGHT),Color(TEAL,.13))
	draw_line(Vector2(115,307),Vector2(505,307),TEAL,3)
	for i in 3:
		var y := 307-(1.0-(0.0 if reduced else progress)+i)*99
		var idx := i if marathon else step+i
		if idx >= total or y < 0: continue
		var p := Vector2(180+order[idx]*130,y)
		draw_circle(p,25,Color(INK,.6))
		draw_circle(p,17,GOLD if i == 0 else CREAM,false,4,true)
		draw_circle(p,6,GOLD)
		if i == 0:
			draw_circle(p,25,Color(GOLD,.22))
			draw_line(Vector2(p.x-42,307),Vector2(p.x+42,307),GOLD,5)
			if reduced: draw_arc(p,29,-PI/2,TAU*progress-PI/2,48,GOLD,3,true)
	draw_line(bike+Vector2(0,-39),bike+Vector2(0,37),INK,12)
	draw_line(bike+Vector2(0,-34),bike+Vector2(0,34),CREAM,5)
	draw_line(bike+Vector2(-25,-22),bike+Vector2(25,-22),INK,7)
	for side in [-1,1]:
		draw_line(bike+Vector2(9*side,-6),bike+Vector2(22*side,0),TEAL,10,true)
		draw_line(bike+Vector2(22*side,0),bike+Vector2(21*side,-22),TEAL,8,true)
		draw_circle(bike+Vector2(21*side,-22),5,INK)
	draw_circle(bike+Vector2(0,6),17,TEAL)
	draw_circle(bike+Vector2(0,-9),14,INK)
	draw_circle(bike+Vector2(0,-9),11,GOLD)
	draw_line(bike+Vector2(0,-18),bike+Vector2(0,-3),INK,4)
	draw_circle(bike+Vector2(0,32),5,RED)
	draw_rect(Rect2(112,365,396,7),Color(INK,.86))
	draw_rect(Rect2(112,365,396*progress,7),GOLD)


func _workshop() -> void:
	for i in total:
		var p := Vector2(310+(i-(total-1)*.5)*71,177)
		draw_circle(p,25,Color("4d2d25"),false,3,true)
		if i < hits.size():
			p.x += hits[i]*37
			for j in 6:
				var edge := Vector2(15,0).rotated(j*TAU/6)
				draw_circle(p+edge*.57,7,GOLD,false,2,true)
			draw_circle(p,4,CREAM)
		elif step == i: draw_circle(p,28,CREAM,false,2,true)
	draw_rect(Rect2(68,263,484,44),Color(INK,.86))
	var span := 472.0*40/(230+40*tier)
	var center := 74+472*target
	draw_rect(Rect2(center-span,269,span*2,32),TEAL)
	draw_line(Vector2(center,269),Vector2(center,301),CREAM,3)
	var x := 74+pingpong(progress,1.0)*472
	draw_line(Vector2(x,252),Vector2(x,318),INK,10)
	draw_line(Vector2(x,252),Vector2(x,318),GOLD,5)


func _stalls() -> void:
	draw_rect(Rect2(0,0,WIDTH,125),Color(INK,.79))
	for i in total:
		var p := Vector2(310+(i-(total-1)*.5)*109,62)
		var card := Rect2(p-Vector2(49,37),Vector2(98,74))
		draw_rect(card,Color(INK,.86))
		if i < picks.size():
			var correct := picks[i] == order[i]
			draw_rect(card,TEAL if correct else RED,false,3)
			_snack(picks[i],p,1.0)
			if not correct:
				for slope in [-1,1]:
					var offset := Vector2(14,14*slope)
					draw_line(p-offset,p+offset,INK,8,true)
					draw_line(p-offset,p+offset,CREAM,3,true)
		else:
			draw_rect(card,Color(CREAM,.55),false,2)
			if not started or peek: _snack(order[i],p,1.0)
			else: draw_circle(p,6,CREAM)
		if i == step: draw_line(p+Vector2(-49,45),p+Vector2(49,45),GOLD,4)
	for i in 3:
		var rect := Rect2(73+161*i,206,152,114)
		draw_rect(rect,Color(INK,.9))
		draw_rect(rect.grow(1),GOLD if lane==i else Color(CREAM,.6),false,4 if lane==i else 1)
		_snack(i,rect.get_center(),1.55)


func _snack(id: int, p: Vector2, sc: float) -> void:
	var origin := Vector2([88,337,558][id],534)
	draw_texture_rect_region(plate.atlas,Rect2(p-Vector2(44,30)*sc,Vector2(88,60)*sc),Rect2(origin,Vector2(153,105)))


func _skyline() -> void:
	draw_rect(Rect2(0,0,WIDTH,HEIGHT),INK)
	var frame := Rect2(10,7,600,381)
	if not started or peek:
		draw_texture_rect(plate,frame,false)
		return
	var unit := plate.region.size/3
	for i in 9:
		var idx: int = tiles[i]
		var rect := Rect2(10+i%3*200,7+i/3*127,200,127)
		var src := Rect2(plate.region.position+Vector2(idx%3,idx/3)*unit,unit)
		draw_texture_rect_region(plate.atlas,rect.grow(-1),src)
		if i == cursor or i == held:
			draw_rect(rect.grow(-4),INK,false,7)
			draw_rect(rect.grow(-4),GOLD if i == held else CREAM,false,4)
		if i == held:
			draw_circle(rect.get_center(),13,INK)
			draw_circle(rect.get_center(),7,GOLD)
