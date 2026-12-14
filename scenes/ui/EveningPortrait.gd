extends Control
## Dressing mirror only. Never replace an authored portrait or a remembered
## face in ImageRegistry. Pairs of pupil anchors in a 512 × 768 image.
const K := preload("res://systems/EveningKeepsakes.gd")
const EYES := [
	[Vector4(190,272,236,257),Vector4(190,272,235,257),Vector4(190,272,235,257),Vector4(190,272,235,257)],
	[Vector4(193,248,244,230),Vector4(189,269,234,253),Vector4(193,263,238,248),Vector4(193,242,242,226)],
	[Vector4(189,273,235,257),Vector4(189,273,235,257),Vector4(193,261,240,245),Vector4(193,254,241,238)],
]
const STYLES := {
	"ink": [Color("272128"),Color("8696aa20")],
	"amber": [Color("4c2c1a"),Color("743807b5")],
	"silver": [Color("b1b6b9"),Color("afc7e31a")],
	"gold": [Color("e1b470"),Color("241f24ea")],
}
var face: Texture2D
var fit: Vector4
var glasses: String


func show_look(week: int, coat: String, rim: String) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var id := ImageRegistry.get_player_context_portrait_id(week) if coat == "auto" else "player_"+coat
	face = ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(id, week))
	var stage := ["y1","y3","y5"].find(ImageRegistry.get_visual_time_stage(week))
	var slot := K.COATS.find(id.trim_prefix("player_")) - 1
	glasses = rim if stage >= 0 and slot >= 0 and STYLES.has(rim) else ""
	if glasses != "": fit = EYES[stage][slot]
	queue_redraw()


func _draw() -> void:
	if not face: return
	var scale_factor := minf(size.y/768.0,size.x/512.0)
	var pos := Vector2(size.x/2.0 - 256 * scale_factor,size.y - 768 * scale_factor)
	draw_texture_rect(face,Rect2(pos,Vector2(512,768)*scale_factor),false)
	if glasses.is_empty(): return
	var left := Vector2(fit.x,fit.y)
	var gap := Vector2(fit.z,fit.w) - left
	var shades := glasses in ["gold","amber"]
	# Offset in portrait coordinates before applying the head tilt. Leave the
	# temple tips fixed on the ears when the bridge sits lower on the nose.
	var shift := Vector2(-3.4,4.3) if shades else Vector2.ZERO
	var temple := Vector2(94,-6)-shift.rotated(-gap.angle())*48.0/gap.length()
	draw_set_transform(pos+(left+shift)*scale_factor,gap.angle(),Vector2.ONE*scale_factor*gap.length()/48.0)
	var color: Color = STYLES[glasses][0]
	var thin := glasses == "silver" or glasses == "gold"
	var dark := Color("190f0ecd")
	var hinge := 71.0 if shades else 69.0
	draw_line(Vector2(hinge,-6),temple,dark,3,true)
	draw_line(Vector2(hinge,-6.8),temple-Vector2(0,.8),color,1.25,true)
	draw_line(Vector2(-21 if shades else -18,-6),Vector2(-24 if shades else -23,-6),dark,3,true)
	for mid in [0.0,48.0]:
		var curve := PackedVector2Array()
		var radius := Vector2(18.0 if mid == 0 else 20.4, 14.6)
		var center := Vector2(mid,0)
		if shades:
			radius = Vector2(20 if mid == 0 else 22.4,17.1)
			center += Vector2(-2 if mid == 0 else 2,1.0)
		for i in 49:
			var a := TAU*i/48.0
			var q := Vector2(cos(a),sin(a))
			var power := .91 if thin else .69
			var v := Vector2(pow(absf(q.x),power),pow(absf(q.y),power)) * q.sign()
			curve.append(center + v*radius*Vector2(1.0-.065*v.y,1.0))
		draw_colored_polygon(curve, STYLES[glasses][1])
		draw_polyline(curve,dark,2.6 if thin else 3.6,true)
		draw_polyline(curve,color,1.3 if thin else 2.45,true)
		draw_arc(center+Vector2(0,1),16.0 if shades else 14.0,3.85,4.78,9,Color("fff3dd77"),1.1,true)
	draw_arc(Vector2(23,1),6.9,3.6,5.72,10,dark,3,true)
	draw_arc(Vector2(23,1),6.9,3.6,5.72,10,color,1.5,true)
