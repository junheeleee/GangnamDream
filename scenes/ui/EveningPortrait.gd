extends Control
## Dressing mirror only. Never replace an authored portrait or a remembered
## face in ImageRegistry. Pairs of pupil anchors in a 512 × 768 image.
const K := preload("res://systems/EveningKeepsakes.gd")
const EYES := [
	[Vector4(190,272,236,257),Vector4(190,272,235,257),Vector4(190,272,235,257),Vector4(190,272,235,257)],
	[Vector4(193,248,244,230),Vector4(189,269,234,253),Vector4(193,263,238,248),Vector4(193,242,242,226)],
	[Vector4(189,273,235,257),Vector4(189,273,235,257),Vector4(193,261,240,245),Vector4(193,254,241,238)],
]
# Only the neutral, dark fabric below the jaw is dyed. Keep the white
# shirt, skin and original ink shading across all three portrait ages.
const DYES := {"indigo":Vector3(.15,.29,.54),"moss":Vector3(.32,.35,.19),"claret":Vector3(.47,.15,.19)}
const FABRIC := """
shader_type canvas_item;
uniform vec3 dye;
void fragment() {
	if (TEXTURE_PIXEL_SIZE.x < 0.01 && UV.y > 0.37) {
		vec3 c = COLOR.rgb;
		float l = dot(c, vec3(0.299,0.587,0.114));
		float mask = (1.0-smoothstep(0.0,0.048,c.r-c.b))
			* (1.0-smoothstep(0.25,0.5,l)) * smoothstep(0.37,0.41,UV.y);
		COLOR.rgb = mix(c, dye * l * 3.4 + c * 0.24, mask);
	}
}
"""
# Per-frame bridge corrections in the original 512 × 768 coordinates.
const BRIDGE_NUDGE := {"jade":Vector2(-4,4),"smoke":Vector2(4,0)}
const STYLES := {
	"jade": [Color("466c61"),Color("7fb59424")],
	"copper": [Color("bd7853"),Color("e6ae8722")],
	"smoke": [Color("474856"),Color("172433e6")],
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
	var base: String = K.P.CLOTH.get(coat,coat)
	var id := ImageRegistry.get_player_context_portrait_id(week) if base == "auto" else "player_"+base
	if coat in DYES:
		if not material:
			var cloth := ShaderMaterial.new()
			cloth.shader = Shader.new()
			cloth.shader.code = FABRIC
			material = cloth
		material.set_shader_parameter("dye",DYES[coat])
	else:
		material = null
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
	var shades := glasses in ["gold","amber","smoke"]
	# Offset in portrait coordinates before applying the head tilt. Leave the
	# temple tips fixed on the ears when the bridge sits lower on the nose.
	var shift := Vector2(-3.4,4.3) if shades else Vector2.ZERO
	var nudge: Vector2 = BRIDGE_NUDGE.get(glasses,Vector2.ZERO)
	shift += nudge
	var temple := Vector2(94,-6)-shift.rotated(-gap.angle())*48.0/gap.length()
	draw_set_transform(pos+(left+shift)*scale_factor,gap.angle(),Vector2.ONE*scale_factor*gap.length()/48.0)
	var color: Color = STYLES[glasses][0]
	var thin := glasses in ["silver","gold","copper"]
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
		var lens: Color = STYLES[glasses][1]
		if glasses in K.P.LENSES:
			# A warm key from the left catches the upper rims more strongly
			# than the far lens. Preserve the coat shader's neutral eye area.
			var rim_light := PackedColorArray()
			var tint := PackedColorArray()
			for point in curve:
				var normal := (point-center).normalized()
				var light := maxf(0,normal.dot(Vector2(-.6,-.8))) * (1.0 if mid == 0 else .68)
				rim_light.append(color.darkened(.22).lerp(Color("efdab0"),.45*light))
				tint.append(lens.lightened(.13*light))
			draw_polygon(curve,tint)
			draw_polyline(curve,dark,2.7 if thin else 3.7,true)
			draw_polyline_colors(curve,rim_light,1.2 if thin else 2.2,true)
			var end := 4.6 if mid == 0 else 4.3
			draw_arc(center+Vector2(0,1),16.0 if shades else 14.0,3.7,end,9,Color("fff3dd55"),1,true)
		else:
			draw_colored_polygon(curve,lens)
			draw_polyline(curve,dark,2.6 if thin else 3.6,true)
			draw_polyline(curve,color,1.3 if thin else 2.45,true)
			draw_arc(center+Vector2(0,1),16.0 if shades else 14.0,3.85,4.78,9,Color("fff3dd77"),1.1,true)
	draw_arc(Vector2(23,1),6.9,3.6,5.72,10,dark,3,true)
	draw_arc(Vector2(23,1),6.9,3.6,5.72,10,color,1.5,true)
