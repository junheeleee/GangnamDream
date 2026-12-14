extends Control
## A month has one sky across Seoul. This layer never receives pointer input.
const GAME:=preload("res://systems/SeoulFairPlay.gd")
const B:=preload("res://assets/branding/GangnamPalette.gd")
var season: int
var elapsed:=0.0
var motes: Array[Vector4]=[]


static func install(root: Control,at: int) -> void:
	var sky:=new()
	sky.mouse_filter=MOUSE_FILTER_IGNORE
	sky.season=GAME.season(at)
	var rng:=RandomNumberGenerator.new()
	rng.seed=3107+at
	for i in (172 if sky.season==1 else 67):
		sky.motes.append(Vector4(rng.randf(),rng.randf(),rng.randf_range(.42,1.0),rng.randf()*TAU))
	root.add_child(sky)
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sky.set_process(not SaveManager.get_setting("reduce_motion",false))


func _process(delta: float) -> void:
	elapsed+=delta
	queue_redraw()


func _draw() -> void:
	var tint: Color=[B.PAPER.lerp(Color.ROSY_BROWN,.5),Color.LIGHT_STEEL_BLUE,B.GOLD,Color.ALICE_BLUE][season]
	var gravity: float=[53,550,74,46][season]
	for m in motes:
		var t:=elapsed*m.z
		var phase:=t*1.65+m.w
		var offset:=Vector2(-t*gravity*.13,t*gravity)
		if season!=1: offset.x+=sin(phase)*23
		var p:=(Vector2(m.x,m.y)*size+offset).posmodv(size)
		var c:=Color(tint,m.z*(.39 if season==1 else .70))
		if season==1: draw_line(p,p+Vector2(-2,15)*m.z,c,1.2,true)
		elif season==3: draw_circle(p,2.8*m.z,c,true,-1,true)
		else:
			var d:=Vector2.from_angle(phase)*m.z*6
			var n:=d.orthogonal()*(.23+absf(cos(phase))*.52)
			draw_colored_polygon(PackedVector2Array([p-d,p+n,p+d,p-n]),c)
