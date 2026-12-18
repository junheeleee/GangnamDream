extends RefCounted
const F := preload("res://systems/EveningFashion.gd")
## Single-stroke enamel badges, in order of the job catalogue. The pin is
## drawn separately so dye and lens processing never recolour its metal.
const SYMBOLS := [
	[[-6,-2,6,-2,4,4,-4,4,-6,-2],[-3,-2,0,-6,3,-2]],
	[[-5,1,0,-5,-1,-1,5,-1,-2,6,0,1,-5,1]],
	[[-6,4,-6,-3,6,-3,6,4,-6,4],[-2,-3,-2,-5,2,-5,2,-3],[-6,0,6,0]],
	[[-5,2,-5,-2,-2,-5,2,-5,5,-2,5,3,1,5],[-3,-1,-3,2],[3,-1,3,2]],
	[[0,-3,-5,-5,-5,3,0,5,5,3,5,-5,0,-3,0,5]],
	[[-3,-3,-6,0,-3,3],[3,-3,6,0,3,3],[1,-5,-1,5]],
	[[-5,4,-1,-1,1,1,5,-4],[1,-4,5,-4,5,0]],
	[[-5,5,-5,-1,-1,-1,-1,5],[-1,-1,-1,-5,4,-5,4,5]],
	[[-6,-2,0,-6,6,-2,-6,-2],[-4,0,-4,3],[0,0,0,3],[4,0,4,3],[-5,5,5,5]],
	[[-6,0,0,-5,6,0],[4,-1,4,5,-4,5,-4,-1]],
	[[0,6,0,-1,-5,-5,-5,-2,0,0,5,-3,5,1,0,3]],
	[[-5,0,0,-5,5,0,0,5,-5,0,5,0],[0,-5,0,5]],
	[[-3,-5,5,0,-3,5,-3,-5]],
	[[-5,-4,0,-5,5,-4,4,2,0,6,-4,2,-5,-4],[-2,0,0,2,3,-2]],
	[[-6,0,6,0],[0,-6,-3,-2,-3,2,0,6,3,2,3,-2,0,-6]],
]


static func paint(canvas: CanvasItem, job: String, center: Vector2, ratio: float) -> void:
	if "pin_" + job == F.LAUREL:
		laurel(canvas, center, ratio)
		return
	if "pin_" + job in F.TITLE_PINS:
		city(canvas, center, ratio, "pin_" + job)
		return
	if "pin_" + job in F.SOUVENIRS:
		spade(canvas, center, ratio, "pin_" + job == F.GOLD)
		return
	var idx := int(job.right(2))-1
	var pigment := Color(F.JOBS[job][1])
	var metal := Color("eac787")
	canvas.draw_set_transform(center,-.1,Vector2.ONE*ratio)
	canvas.draw_circle(Vector2(1,2),11.5,Color(0,0,0,.48),true,-1,true)
	canvas.draw_circle(Vector2.ZERO,11,Color("986739"),true,-1,true)
	canvas.draw_circle(Vector2(0,-.7),10.4,metal,true,-1,true)
	canvas.draw_circle(Vector2(0,-.35),8.8,pigment.darkened(.18),true,-1,true)
	for stroke in SYMBOLS[idx]:
		var points := PackedVector2Array()
		for k in range(0,stroke.size(),2): points.append(Vector2(stroke[k],stroke[k+1]))
		canvas.draw_polyline(points,Color("fff0c4"),1.55,true)
	canvas.draw_set_transform(Vector2.ZERO)


# Use portrait units for placement and pixel units for strokes. Scaling an
# antialiased canvas transform also scales the soft edge in the close-up.
static func spade(canvas: CanvasItem, center: Vector2, ratio: float, gold: bool) -> void:
	var alloy := Color("e6af55") if gold else Color("b1c7d8")
	var light := Color("fff2bf") if gold else Color("f4faff")
	var edge := Color("774421") if gold else Color("546579")
	var enamel := Color("291a1d") if gold else Color("111d2b")
	var origin := Vector2.ZERO
	canvas.draw_set_transform(center, -.09)
	canvas.draw_circle(Vector2(.6,1.4)*ratio,11.35*ratio,Color(0,0,0,.42),true,-1,true)
	canvas.draw_circle(origin,11*ratio,edge,true,-1,true)
	canvas.draw_circle(Vector2(0,-.3)*ratio,10.6*ratio,alloy,true,-1,true)
	canvas.draw_arc(origin,10.38*ratio,PI,PI*1.84,48,light,.48*ratio,true)
	canvas.draw_circle(origin,9.65*ratio,enamel,true,-1,true)
	var teeth := 24 if gold else 8
	for i in teeth:
		var angle := TAU * float(i)/teeth
		var tint := alloy.lerp(light, .28 + .24*cos(angle*2.0+1.2))
		canvas.draw_arc(origin,8.68*ratio,angle-.98/teeth,angle+.98/teeth,8,tint,1.85*ratio,true)
	canvas.draw_arc(origin,7.58*ratio,0,TAU,80,alloy,.55*ratio,true)
	canvas.draw_arc(origin,7.25*ratio,PI,PI*1.78,36,light,.22*ratio,true)
	var shape := PackedVector2Array([Vector2(0,-5.95)*ratio])
	var half := [Vector2(4.35,-1.55),Vector2(4.90,-.65),Vector2(5.0,.5),
		Vector2(4.62,1.75),Vector2(3.8,2.55),Vector2(2.72,2.85),Vector2(1.62,2.61),
		Vector2(.63,1.68),Vector2(1.04,3.24),Vector2(2.46,5.08)]
	for side in [1.0,-1.0]:
		if side < 0: half.reverse()
		for v in half: shape.append(Vector2(v.x * side, v.y)*ratio)
	var tones := PackedColorArray()
	for point in shape:
		tones.append(alloy.lerp(light,clampf(.28-(point.y+point.x)/ratio*.06,0,.88)))
	canvas.draw_polygon(shape,tones)
	shape.append(shape[0])
	canvas.draw_polyline(shape,light,.29*ratio,true)
	if gold:
		var jewel := PackedVector2Array([Vector2(0,-2.8)*ratio,Vector2(1.65,-.55)*ratio,Vector2(0,1.7)*ratio,Vector2(-1.65,-.55)*ratio])
		canvas.draw_polygon(jewel,PackedColorArray([Color("ffd8ad"),Color("761724"),Color("b02431"),Color("d53948")]))
		canvas.draw_line(jewel[0],jewel[2],Color("771826"),.22*ratio,true)
	canvas.draw_set_transform(origin)


static func laurel(canvas: CanvasItem, center: Vector2, ratio: float) -> void:
	canvas.draw_set_transform(center, -.09, Vector2.ONE * ratio)
	canvas.draw_circle(Vector2(.5,1), 11.5, Color(0,0,0,.5), true, -1, true)
	canvas.draw_circle(Vector2.ZERO, 11, Color("976136"), true, -1, true)
	canvas.draw_circle(Vector2(0,-.4), 10.6, Color("edcb8a"), true, -1, true)
	canvas.draw_circle(Vector2.ZERO, 9.5, Color("133434"), true, -1, true)
	for side in [-1,1]:
		for i in 5:
			var angle := .25 + i * .55
			var leaf := Vector2(sin(angle)*side,cos(angle))*6.3
			var tip := Vector2(cos(angle-.52)*side,-sin(angle-.52))*1.75
			canvas.draw_line(leaf-tip,leaf+tip,Color("f1d491"),1.8,true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(0,-4),Vector2(2,0),Vector2(0,3),Vector2(-2,0)]),Color("fff1c2"))
	canvas.draw_set_transform(Vector2.ZERO)


# All three pins share the wardrobe's existing lapel anchors. The silhouette
# stays legible at 22 px, and the collection uses the same enamel at 2x.
static func city(c: CanvasItem, center: Vector2, s: float, pin: String) -> void:
	var metal := Color("cef3fa") if pin==F.RIVER else Color("ffd588")
	var enamel := Color("133a51") if pin==F.RIVER else Color("532632" if pin==F.SUNSET else "111826")
	c.draw_set_transform(center)
	if pin==F.SKYLINE:
		var points := PackedVector2Array()
		for i in 24:
			points.append(Vector2.from_angle(i*TAU/24)*(13.0 if i%2==0 else 10.7)*s)
		c.draw_colored_polygon(points,metal)
	c.draw_circle(Vector2(.4,1.1)*s,11.4*s,Color(0,0,0,.52),true,-1,true)
	c.draw_circle(Vector2.ZERO,11*s,metal,true,-1,true)
	c.draw_circle(Vector2.ZERO,9.65*s,enamel,true,-1,true)
	if pin==F.RIVER:
		c.draw_circle(Vector2(-1,-3)*s,4.8*s,metal,true,-1,true)
		c.draw_circle(Vector2(1,-4.5)*s,4.15*s,enamel,true,-1,true)
		for offset in [3,6]:
			var w := 7 if offset==3 else 5
			c.draw_polyline(PackedVector2Array([Vector2(-w,offset)*s,Vector2(-2,offset-.7)*s,
				Vector2(2,offset+.7)*s,Vector2(w,offset)*s]),metal,1.3*s,true)
	elif pin==F.SUNSET:
		c.draw_circle(Vector2(4,-2)*s,3.2*s,Color("f78658"),true,-1,true)
		c.draw_line(Vector2(-2,-8)*s,Vector2(-2,4)*s,metal,1.5*s,true)
		c.draw_rect(Rect2(Vector2(-5,-5)*s,Vector2(6,3)*s),metal)
		c.draw_polyline(PackedVector2Array([Vector2(-8,4)*s,Vector2(-2,2)*s,Vector2(7,5)*s]),metal,1.5*s,true)
		c.draw_line(Vector2(-5,6)*s,Vector2(5,6)*s,metal,1.1*s,true)
	else:
		for i in 5:
			var x := (i-2)*3
			var h: float = [3,7,12,6,4][i]
			c.draw_rect(Rect2(Vector2(x-1,5-h)*s,Vector2(2,h)*s),metal)
		c.draw_line(Vector2(-5,6.5)*s,Vector2(5,6.5)*s,metal,s,true)
		for side in [-1,1]:
			c.draw_circle(Vector2(side*5,-4)*s,s,Color("fff3cb"),true,-1,true)
	c.draw_arc(Vector2.ZERO,10.2*s,PI,PI*1.6,18,Color("fff3d9"),s,true)
	c.draw_set_transform(Vector2.ZERO)


static func plate(c: Control, pin: String) -> void:
	var gold := Color("e4ba78")
	var sky := pin==F.SKYLINE
	for side in [0,1]:
		var towards := 1 if side==0 else -1
		c.draw_set_transform(Vector2(c.size.x*side,c.size.y*.5),0,Vector2(towards,1))
		for offset in [-1,1]:
			var h: float = offset*(c.size.y*.5-3)
			c.draw_line(Vector2(2,h),Vector2(c.size.x*.5,h),Color(gold,.72 if sky else .4),1.2,true)
		if sky:
			for i in 6:
				var y: int = [16,8,-6,4,-12,10][i]
				c.draw_line(Vector2(5+i*5,y),Vector2(5+i*5,24),Color(gold,.72),3.3)
			c.draw_circle(Vector2(11,-14),4,gold,true,-1,true)
		else:
			c.draw_circle(Vector2(18,-4),10,Color("ce744e"),true,-1,true)
			c.draw_polyline(PackedVector2Array([Vector2(3,9),Vector2(17,4),Vector2(31,10)]),gold,2,true)
	c.draw_set_transform(Vector2.ZERO)
