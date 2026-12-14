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
