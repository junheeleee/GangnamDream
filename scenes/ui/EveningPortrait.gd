extends Control
## The wardrobe, room and reward preview share this portrait. Story art
## stays untouched. Pairs of pupil anchors use 512 × 768 coordinates.
const K := preload("res://systems/EveningKeepsakes.gd")
const F := K.F
const PIN := preload("res://scenes/ui/EveningInsignia.gd")
const FINISH := preload("res://assets/shaders/evening_eyewear.gdshader")
const EYES := [
	[Vector4(190,272,236,257),Vector4(190,272,235,257),Vector4(190,272,235,257),Vector4(190,272,235,257)],
	[Vector4(193,248,244,230),Vector4(189,269,234,253),Vector4(193,263,238,248),Vector4(193,242,242,226)],
	[Vector4(189,273,235,257),Vector4(189,273,235,257),Vector4(193,261,240,245),Vector4(193,254,241,238)],
]
# Only the neutral, dark fabric below the jaw is dyed. Keep the white
# shirt, skin and original ink shading across all three portrait ages.
const DYES := {"indigo":Vector3(.15,.29,.54),"moss":Vector3(.32,.35,.19),"claret":Vector3(.47,.15,.19)}
# Offset in portrait coordinates, rim pigment, lens tint, profile and metal finish.
# Profile stores lens half-height, corner exponent and upper rim thickness.
const STYLES := {
	"ink":    [Vector2(-2.2,3.2),Color("322b2e"),Color("8685990c"),Vector3(14.4,3.10,2.28),false],
	"amber":  [Vector2(-3.4,4.3),Color("55311e"),Color("6c3615a8"),Vector3(16.7,2.68,2.08),false],
	"silver": [Vector2(-2.4,3.1),Color("aba8a2"),Color("9cb6c50a"),Vector3(14.2,2.62,1.00),true],
	"gold":   [Vector2(-3.4,4.3),Color("c69659"),Color("2b2021ea"),Vector3(17.1,2.26,1.18),true],
	"jade":   [Vector2(-2,4),Color("31574f"),Color("84a89113"),Vector3(14.6,2.76,1.98),false],
	"copper": [Vector2(-2.5,3.4),Color("a56747"),Color("bc80570a"),Vector3(15.2,2.30,1.06),true],
	"smoke":  [Vector2(.6,4.3),Color("363441"),Color("172536e6"),Vector3(17.1,2.95,2.05),false],
}
var face: Texture2D
var glasses := ""
var badge := ""
var cut := 0
var finish: ShaderMaterial


func show_look(week: int, coat: String, rim: String, pin_id := "") -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var recipe := F.recipe(coat)
	var base: String = K.P.CLOTH.get(coat,coat) if recipe.is_empty() else F.CUTS[recipe[0]]
	badge = F.badge(K.lapel() if pin_id.is_empty() else pin_id)
	var id := ImageRegistry.get_player_context_portrait_id(week) if base == "auto" else "player_"+base
	face = ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(id, week))
	var stage := ["y1","y3","y5"].find(ImageRegistry.get_visual_time_stage(week))
	var slot := K.COATS.find(id.trim_prefix("player_")) - 1
	cut = clampi(slot,0,3)
	glasses = rim if stage >= 0 and slot >= 0 and slot < EYES[stage].size() and STYLES.has(rim) else ""
	if glasses.is_empty() and coat not in DYES and recipe.is_empty():
		material = null
	else:
		if not finish:
			finish = ShaderMaterial.new()
			finish.shader = FINISH
		material = finish
		var pigment: Vector3 = DYES.get(coat,Vector3.ZERO)
		if not recipe.is_empty():
			var tint := Color(str(recipe[1]))
			pigment = Vector3(tint.r,tint.g,tint.b)
		finish.set_shader_parameter("dye",pigment)
		finish.set_shader_parameter("outerwear",cut)
		finish.set_shader_parameter("weave",0 if recipe.is_empty() else recipe[2])
		finish.set_shader_parameter("wearing",not glasses.is_empty())
		if not glasses.is_empty():
			var style: Array = STYLES[glasses]
			finish.set_shader_parameter("eyes",EYES[stage][slot])
			finish.set_shader_parameter("offset_px",style[0])
			finish.set_shader_parameter("rim",style[1])
			finish.set_shader_parameter("lens",style[2])
			finish.set_shader_parameter("profile",style[3])
			finish.set_shader_parameter("metal",style[4])
	queue_redraw()


func _draw() -> void:
	if not face: return
	var scale_factor := minf(size.y/768.0,size.x/512.0)
	var pos := Vector2(size.x/2.0 - 256 * scale_factor,size.y - 768 * scale_factor)
	draw_texture_rect(face,Rect2(pos,Vector2(512,768)*scale_factor),false)
	if badge in F.JOBS or "pin_" + badge in F.SOUVENIRS:
		var anchor: Vector2 = [Vector2(312,458),Vector2(324,449),Vector2(335,442),Vector2(325,416)][cut]
		PIN.paint(self,badge,pos+anchor*scale_factor,scale_factor)
