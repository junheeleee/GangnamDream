extends Control
## Board and picking share the same geometry. Neither puzzle uses a timer.
const MODEL:=preload("res://systems/SeoulDate.gd")
const ART:=preload("res://scenes/ui/SeoulFairArt.gd")
const PAPER:=ART.PAPER
const INK:=ART.INK
const GOLD:=ART.GOLD
const PITCH:=166
const FIRST:=Vector2(114,114)
var game: MODEL
var pulse:=0.0
var chosen:=-1
var tween: Tween
var guide:=false
var preview:=false


func pick(pos: Vector2) -> int:
	var cell:=Vector2i(((pos-FIRST)/PITCH).round())
	if cell.x<0 or cell.x>=3 or cell.y<0 or cell.y>=3: return -1
	var gap:=(pos-FIRST-Vector2(cell)*PITCH).abs()
	return cell.x+3*cell.y if maxf(gap.x,gap.y)<80 else -1


func play(cell: int) -> void:
	guide=false
	chosen=cell
	if tween: tween.kill()
	pulse=0.0
	if not SaveManager.get_setting("reduce_motion",false):
		tween=create_tween()
		tween.tween_method(func(n: float):
			pulse=n
			queue_redraw(),1.0,0.0,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	queue_redraw()


func _road(idx: int, p: Vector2, tone: Color) -> void:
	var mask:=game.tiles[idx]
	var paper:=PAPER.lerp(tone,.20)
	draw_rect(Rect2(p-Vector2.ONE*81,Vector2.ONE*162),paper)
	# Quiet town blocks under the pencil line.
	for i in 4:
		var corner:=p+Vector2(38 if i%2 else -38,38 if i/2 else -38)
		var shade:=Color(tone.darkened(.32),.22)
		if (i+idx+game.district)%3==0:
			for shift in [Vector2(-13,-9),Vector2(14,0),Vector2(-4,14)]:
				draw_circle(corner+shift,14,shade,true,-1,true)
		else:
			draw_rect(Rect2(corner-Vector2(24,22),Vector2(48,24)),shade)
			draw_rect(Rect2(corner+Vector2(-24,8),Vector2(30,12)),shade)
	var angle:=-pulse*PI*.5 if chosen==idx else 0.0
	draw_set_transform(p,angle)
	for d in 4:
		if mask & (1<<d):
			var to:=Vector2(MODEL.FAIR.DELTA[d])*83
			draw_line(Vector2.ZERO,to,INK,19,true)
			draw_line(Vector2.ZERO,to,Color(GOLD,.83),4,true)
	draw_circle(Vector2.ZERO,10,INK,true,-1,true)
	draw_circle(Vector2.ZERO,3,GOLD)
	draw_set_transform(Vector2.ZERO)
	if idx in [game.start,game.end]:
		draw_circle(p,25,INK,true,-1,true)
		if idx==game.start:
			draw_circle(p,15,GOLD,true,-1,true)
			draw_circle(p,7,INK,true,-1,true)
		else: ART.enamel(self,game.district*4+MODEL.FAIR.season(game.week),p,22,2)


func _pane(idx: int, p: Vector2, tone: Color) -> void:
	var on:=bool(game.lights & (1<<idx))
	var star:=bool(game.pattern & (1<<idx))
	var ink:=GOLD if on else tone.darkened(.59)
	var light:=PAPER if on else tone.darkened(.38)
	draw_rect(Rect2(p-Vector2.ONE*77,Vector2.ONE*154),ink)
	for i in 10:
		draw_rect(Rect2(p.x-76,p.y-76+i*15,152,17),Color(light,.08*i))
	for dx in [-52,52]:
		draw_line(p+Vector2(dx,-76),p+Vector2(dx,76),Color(INK,.44),3)
	draw_line(p+Vector2(-76,-43),p+Vector2(76,-43),Color(INK,.44),3)
	if star:
		var points:=PackedVector2Array()
		for i in 10:
			points.append(p+Vector2.UP.rotated(i*TAU/10.0)*(31 if i%2==0 else 13))
		draw_colored_polygon(points,INK if on else PAPER)
	if not preview and MODEL.CROSS[game.cursor] & (1<<idx):
		draw_circle(p+Vector2(0,-59),5,INK if on else PAPER,true,-1,true)
	if chosen>=0 and MODEL.CROSS[chosen] & (1<<idx) and pulse>0:
		draw_rect(Rect2(p-Vector2.ONE*76,Vector2.ONE*152),Color(PAPER,pulse*.55))


func _draw() -> void:
	var tone:=ART.tone(MODEL.FAIR.season(game.week))
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.97))
	draw_rect(Rect2(11,11,538,538),Color(tone,.8),false,1.5)
	for i in 9:
		var p:=FIRST+Vector2(i%3,i/3)*PITCH
		if game.pid=="daeun": _road(i,p,tone)
		else: _pane(i,p,tone)
		if game.partner_cell==i and game.moved==0:
			draw_circle(p+Vector2(56,56),12,INK,true,-1,true)
			draw_circle(p+Vector2(56,56),6,PAPER,true,-1,true)
	if preview or game.won: return
	var center:=FIRST+Vector2(game.cursor%3,game.cursor/3)*PITCH
	var focus:=PAPER if guide else GOLD
	draw_rect(Rect2(center-Vector2.ONE*78,Vector2.ONE*156),INK,false,10)
	draw_rect(Rect2(center-Vector2.ONE*78,Vector2.ONE*156),focus,false,5)
	for sign_x in [-1,1]:
		for sign_y in [-1,1]:
			var pt:=center+Vector2(sign_x,sign_y)*77
			draw_line(pt,pt-Vector2(sign_x*17,0),focus,10)
			draw_line(pt,pt-Vector2(0,sign_y*17),focus,10)
