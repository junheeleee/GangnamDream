extends Control
## Coordinates for rendering and mouse selection share a square logical board.
const B:=preload("res://assets/branding/GangnamPalette.gd")
const GAME:=preload("res://systems/SeoulFairPlay.gd")
const INK:=B.INK
const GOLD:=B.GOLD
const PAPER:=B.PAPER
const SIDE:=560.0
var game: GAME
var pin:=-1
var display_all:=false
var sample:=false
var pulse:=-1
var old_fill: Array=[]
var drift_vec:=Vector2.ZERO
var launch:=Vector2.ZERO
var motion:=1.0
var transition: Tween


func animate_move(step: int,fill: Array) -> void:
	if SaveManager.get_setting("reduce_motion",false): return
	match game.district:
		0:
			var wind:=game.wind[step]
			drift_vec=Vector2(wind,0) if absi(wind)<9 else Vector2(0,wind/9)
			launch=Vector2(64+game.cursor%9*54,76+game.cursor/9*54)
		1:
			if game.jars==fill: return
			old_fill=fill
		_: return
	if transition: transition.kill()
	motion=0.0
	transition=create_tween()
	transition.tween_method(_progress,0.0,1.0,.40).set_trans(Tween.TRANS_SINE)


func _progress(value: float) -> void:
	motion=value
	queue_redraw()


static func tone(i: int) -> Color:
	return [Color.ROSY_BROWN,Color.CADET_BLUE,Color.PERU,Color.LIGHT_STEEL_BLUE][i]


static func _line(c: Control,points: Array,color: Color,w:=2.4) -> void:
	var v:=PackedVector2Array()
	for i in range(0,points.size(),2): v.append(Vector2(points[i],points[i+1]))
	c.draw_polyline(v,color,w,true)


static func enamel(c: Control,id: int,p: Vector2,r: float,grade: int) -> void:
	var rim:=GOLD if grade==2 else PAPER
	var fill:=tone(id%4).darkened(.45)
	if grade==0:
		fill=INK.lightened(.1)
		rim=INK.lightened(.39)
	c.draw_set_transform(p,0,Vector2.ONE*r/50.0)
	c.draw_circle(Vector2(1,4),51,Color(INK,.5),true,-1,true)
	c.draw_circle(Vector2.ZERO,50,rim,true,-1,true)
	c.draw_circle(Vector2.ZERO,46,fill,true,-1,true)
	c.draw_arc(Vector2.ZERO,42,0,TAU,72,Color(rim,.55),1.5,true)
	if grade>0: c.draw_arc(Vector2.ZERO,48,3.55,5.4,32,Color.WHITE,2,true)
	match id/4:
		0:
			_line(c,[-18,-10,0,-26,18,-10,0,16,-18,-10],rim,3)
			_line(c,[-18,-10,18,-10],rim)
			_line(c,[0,-26,0,16,-8,21,0,24,-10,29],rim)
			c.draw_circle(Vector2(0,-10),5,rim)
		1:
			_line(c,[-5,-13,-5,-8,-16,-3,-16,19,-12,23,12,23,16,19,16,-3,5,-8,5,-13],rim,3)
			c.draw_rect(Rect2(-9,-23,18,8),rim)
			c.draw_rect(Rect2(-12,6,24,11),rim)
			c.draw_circle(Vector2(0,11),4,fill)
		2:
			_line(c,[-26,19,-26,-16,-9,-23,9,-16,26,-23,26,12,9,20,-9,13,-26,19],rim)
			_line(c,[-9,-23,-9,13],rim)
			_line(c,[9,-16,9,20],rim)
			c.draw_circle(Vector2(8,-4),10,fill)
			c.draw_circle(Vector2(8,-4),6,rim,false,3,true)
		3:
			_line(c,[-24,18,-24,-6,-11,-6,-11,18,0,18,0,-21,13,-21,13,18,24,18,24,0,13,0],rim,3)
			_line(c,[-26,19,27,19],rim)
			for j in 4: c.draw_rect(Rect2(4,-16+j*8,5,4),rim)
			c.draw_line(Vector2(6,-22),Vector2(6,-28),rim,2)
	# The hanging ornament identifies the season even in monochrome.
	c.draw_circle(Vector2(28,-28),13,rim,true,-1,true)
	match id%4:
		0:
			for j in 5: c.draw_circle(Vector2(28,-28)+Vector2.from_angle(TAU*j/5)*5.2,3.5,fill)
		1:
			for row in 2: _line(c,[20,-27-row*4,24,-25-row*4,31,-28-row*4,36,-26-row*4],fill,2)
		2:
			_line(c,[21,-21,34,-35,32,-26,23,-23,24,-32,34,-35],fill,2)
		3:
			for j in 3:
				var d:=Vector2.from_angle(PI*j/3)*8
				c.draw_line(Vector2(28,-28)-d,Vector2(28,-28)+d,fill,2,true)
	c.draw_set_transform(Vector2.ZERO)


func hit(pos: Vector2) -> int:
	var p:=pos*SIDE/size
	if display_all:
		return int(p.x/140)+int(p.y/140)*4 if Rect2(0,0,SIDE,SIDE).has_point(p) else -1
	match game.district:
		0:
			p-=Vector2(37,49)
			return int(p.x/54)+9*int(p.y/54) if Rect2(0,0,486,486).has_point(p) else -1
		1: return int((p.x-28)/168) if Rect2(28,76,504,422).has_point(p) else -1
		2:
			p-=Vector2(16,16)
			return int(p.x/132)+4*int(p.y/132) if Rect2(0,0,528,528).has_point(p) else -1
		_: return int((p.x-24)/128) if Rect2(24,102,512,411).has_point(p) else -1


func _text(point: Vector2,content: String,px:=20,ink:=PAPER) -> void:
	var font: Font=UIStyle.font_semibold if UIStyle.font_semibold else ThemeDB.fallback_font
	var w:=font.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,point-Vector2(w*.5,0),content,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,size/SIDE)
	var rect:=Rect2(0,0,SIDE,SIDE)
	draw_rect(rect,Color(INK,.97 if display_all else .55))
	draw_rect(rect.grow(-6),Color(PAPER,.43),false,1.5)
	if display_all:
		for i in 16:
			var at:=Vector2(70+i%4*140,70+i/4*140)
			if i==pin: draw_rect(Rect2(at-Vector2(61,61),Vector2(122,122)),GOLD,false,3)
			enamel(self,i,at,45,GAME.rank(i))
			if GAME.selected()==i: draw_circle(at+Vector2(0,53),4,GOLD)
		return
	match game.district:
		0: _river()
		1: _scent()
		2: _market()
		3: _tower()


func _arrow(a: Vector2,b: Vector2) -> void:
	var d:=(b-a).normalized()
	draw_line(a,b,GOLD,3,true)
	for signum in [-1,1]:
		draw_line(b,b-d*9+d.orthogonal()*signum*7,GOLD,3,true)


func _river() -> void:
	var drift:=game.wind[game.progress]
	var vec:=Vector2(drift,0) if absi(drift)<9 else Vector2(0,drift/9)
	var center:=Vector2(244,27)
	_arrow(center-vec.normalized()*15,center+vec.normalized()*15)
	_text(Vector2(298,35),"× %d"%int(vec.length()),21,GOLD)
	for j in 10:
		draw_line(Vector2(37,49+j*54),Vector2(523,49+j*54),Color(PAPER,.29))
		draw_line(Vector2(37+j*54,49),Vector2(37+j*54,535),Color(PAPER,.29))
	var n:=game.cursor
	var aim: int=game.targets[game.progress]
	var mark:=Vector2(64+aim%9*54,76+aim/9*54)
	draw_circle(mark,21,GOLD,false,3,true)
	draw_circle(mark,12,GOLD,false,1.5,true)
	draw_circle(mark,4,GOLD)
	var p:=Vector2(64+n%9*54,76+n/9*54)
	if motion<1.0:
		var pos:=(launch+drift_vec*54*motion+drift_vec.orthogonal().normalized()*sin(motion*PI)*11).clamp(Vector2(28,27),Vector2(532,533))
		draw_dashed_line(launch,pos,GOLD,2.6,6)
		draw_arc(pos,18+motion*5,0,TAU,36,Color(GOLD,1.0-motion*.5),3,true)
	draw_rect(Rect2(p-Vector2.ONE*26,Vector2.ONE*52),PAPER,false,2)
	draw_dashed_line(p+Vector2(0,20),Vector2(280,555),Color(PAPER,.6),1.6,7)
	var d:=PackedVector2Array([p+Vector2(-18,-5),p+Vector2(0,-19),p+Vector2(18,-5),p+Vector2(0,21)])
	draw_colored_polygon(d,PAPER)
	draw_colored_polygon(PackedVector2Array([d[0],d[1],d[3]]),tone(GAME.season(game.week)))
	draw_line(d[0],d[2],INK,2)
	if game.hint_cell==n or game.status=="miss": _arrow(p,p+vec*54)


func _scent() -> void:
	_text(Vector2(280,54),"mL",22)
	for i in 3:
		var x:=112.0+168*i
		var h: int=GAME.CAPACITY[i]
		var y:=408-h*33
		var v: int=game.jars[i]
		var goal: int=game.targets[i]
		if i==game.cursor:
			draw_rect(Rect2(x-76,78,152,408),Color(GOLD,.1))
			draw_rect(Rect2(x-76,78,152,408),GOLD,false,3)
		_text(Vector2(x,115),str(goal),27,GOLD)
		var liquid:=float(v) if motion>=1 else lerpf(old_fill[i],v,motion)
		var level:=408-liquid*33
		draw_rect(Rect2(x-51,y,102,408-y),Color(PAPER,.10))
		draw_rect(Rect2(x-51,level,102,liquid*33),Color(tone(GAME.season(game.week)),.88))
		if liquid>0: draw_line(Vector2(x-50,level),Vector2(x+50,level),Color(PAPER,.8),2,true)
		draw_line(Vector2(x+39,y+6),Vector2(x+39,401),Color(PAPER,.35),4,true)
		draw_polyline(PackedVector2Array([Vector2(x-65,y-7),Vector2(x-52,y),Vector2(x-52,408),Vector2(x+52,408),Vector2(x+52,y),Vector2(x+65,y-7)]),GOLD if game.source==i else PAPER,3,true)
		for j in h: draw_line(Vector2(x-51,y+j*33),Vector2(x-39,y+j*33),PAPER,2)
		draw_dashed_line(Vector2(x-61,408-goal*33),Vector2(x+61,408-goal*33),GOLD,2.6,7)
		_text(Vector2(x,454),"%d / %d"%[v,h],23)
		if game.source==i: _arrow(Vector2(x,523),Vector2(x,486))


func _market() -> void:
	for i in 16:
		var p:=Vector2(82+i%4*132,82+i/4*132)
		for j in [1,2]:
			if game.streets[i] & (1<<j):
				var end:=p+Vector2(GAME.DELTA[j])*132
				draw_line(p,end,Color(PAPER,.8),12)
				draw_dashed_line(p,end,INK,1.5,8)
		draw_circle(p,23,INK)
		draw_circle(p,22,PAPER,false,2,true)
	for j in range(1,game.route.size()):
		var a: int=game.route[j-1]
		var b: int=game.route[j]
		draw_line(Vector2(82+a%4*132,82+a/4*132),Vector2(82+b%4*132,82+b/4*132),GOLD,4)
	for j in range(game.progress,game.targets.size()):
		var n:=game.targets[j]
		var spot:=Vector2(82+n%4*132,82+n/4*132)
		draw_circle(spot,28,GOLD if j==game.progress else PAPER,true,-1,true)
		_text(spot+Vector2(0,8),str(j+1),24,INK)
	var last: int=game.route.back()
	var current:=Vector2(82+last%4*132,82+last/4*132)
	draw_circle(current,19,INK)
	draw_circle(current,13,PAPER,true,-1,true)
	draw_circle(current,6,INK)
	var p:=Vector2(82+game.cursor%4*132,82+game.cursor/4*132)
	draw_rect(Rect2(p-Vector2.ONE*36,Vector2.ONE*72),GOLD,false,3)


func _tower() -> void:
	for i in 4:
		var x:=88+i*128
		var y: int=[234,161,253,194][i]
		var lit:=i==pulse
		var color:=GOLD if lit else tone(i)
		draw_rect(Rect2(x-49,y,98,379-y+62),INK)
		draw_rect(Rect2(x-49,y,98,441-y),color,false,3)
		draw_line(Vector2(x,y),Vector2(x,y-34),color,3)
		draw_circle(Vector2(x,y-35),4,color)
		for row in (417-y)/26:
			for col in 4:
				draw_rect(Rect2(x-39+col*21,y+16+row*26,14,16),color if lit or (row*3+col+i)%4==1 else Color(color,.2))
		_text(Vector2(x,485),str(i+1),24,color)
		if not sample and i==game.cursor: draw_rect(Rect2(x-59,104,118,400),PAPER,false,3)
	for j in game.targets.size():
		var p:=Vector2(280+(j-(game.targets.size()-1)*.5)*60,61)
		if (sample and pulse==-1) or j<game.progress: _text(p+Vector2(0,8),str(game.targets[j]+1),24,GOLD)
		else: draw_circle(p,6,PAPER,false,2,true)
