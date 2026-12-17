extends RefCounted
## Draw at native UI scale. The same engraving is used on the final page and
## in the collection. Locked entries share a blank die, including their rim.
const INKS := ["c8c3b4","9bcfc4","a5bdec","f5c56f"]
const RANKS := ["common","uncommon","rare","legendary"]
const MARKS := {
	"apartment_life":[[-11,-2,0,-11,11,-2],[ -8,-4,-8,9,8,9,8,-4],[-2,9,-2,2,2,2,2,9]],
	"one_year_worker":[[-11,-6,11,-6,11,9,-11,9,-11,-6],[-4,-6,-4,-10,4,-10,4,-6],[-11,-1,0,2,11,-1],[0,0,0,4]],
	"first_investment":[[-11,-10,-11,9,11,9],[-7,4,-2,-3,3,0,10,-9],[4,-9,10,-9,10,-3]],
	"my_own_way":[[0,-12,10,0,0,12,-10,0,0,-12],[-4,5,-1,-1,5,-5,1,1,-4,5]],
	"seoul_love":[[-10,-2,-10,-6,-7,-9,-3,-9,0,-6,3,-9,7,-9,10,-6,10,-2,0,9,-10,-2]],
	"stress_survivor":[[-12,1,-6,1,-3,-8,1,8,5,-3,7,1,12,1]],
	"first_10m_title":[[-10,-6,6,-10,7,-6],[-10,-6,10,-6,10,9,-10,9,-10,-6],[10,-1,3,-1,3,4,10,4],[6,1,7,1]],
	"five_runs_title":[[-8,-10,8,-10,8,-6,-7,6,-7,10,7,10,7,6,-8,-6,-8,-10],[-5,-4,5,-4],[-3,7,0,5,3,7]],
	"baccarat_master_title":[[0,-12,9,0,0,12,-9,0,0,-12],[-4,0,0,-5,4,0,0,5,-4,0]],
	"white_gangnam_title":[[-11,-8,-6,-8,0,-5,6,-8,11,-8,11,7,6,7,0,10,-6,7,-11,7,-11,-8],[0,-5,0,10]],
	"first_paycheck":[[-11,-6,11,-6,11,9,-11,9,-11,-6],[-11,-6,0,3,11,-6],[-7,-10,7,-10]],
	"first_move":[[0,-1,-10,9,-7,12,-5,10,-7,8,-4,5,-2,7,3,2]],
	"loner_title":[[4,-10,4,-4],[1,-7,7,-7],[8,-1,10,-1]],
	"gosiwon_survivor":[[-9,-9,9,-9,9,9,-9,9,-9,-9],[0,-9,0,9],[-9,0,9,0],[-12,10,12,10]],
	"long_gosiwon":[[-11,-9,-11,9],[11,9,11,-2,-11,-2],[-11,5,11,5],[-7,-2,-7,-6,-2,-6,-2,-2]],
	"gangnam_resident":[[-11,9,11,9],[-10,9,-10,-4,-4,-4,-4,9],[-4,-4,-4,-10,4,-10,4,9],[4,0,10,0,10,9],[0,-6,0,-3],[0,0,0,3]],
	"three_year_worker":[[-5,-10,5,-10,3,-5,-3,-5,-5,-10],[-2,-5,-5,6,0,11,5,6,2,-5],[-4,2,3,-1]],
	"long_unemployed":[[-10,-3,6,-3,6,4,3,7,-7,7,-10,4,-10,-3],[6,-2,11,-2,11,2,6,4],[-10,10,8,10],[-5,-6,-6,-8,-5,-11],[0,-6,-1,-8,0,-11]],
	"margin_called":[[-11,-9,-11,9,11,9],[-7,-6,-2,0,2,-4,10,5],[4,5,10,5,10,-1]],
	"invest_master_title":[[-9,4,-9,-8,9,-8,9,4,-9,4,-12,8,12,8,9,4],[-5,0,5,0]],
	"survived_broke":[[0,-10,6,-7,8,-2,8,2,6,7,0,10,-6,7,-8,2,-8,-2,-6,-7,0,-10],[-6,7,6,-7]],
	"steady_youth":[[-10,9,-10,4,-4,4,-4,-2,2,-2,2,-8,9,-8,9,9,-10,9]],
	"elite_course":[[-12,8,-5,8,-5,2,1,2,1,-4,10,-4],[2,-4,2,-12,9,-10,2,-8]],
	"outsider_title":[[1,9,-9,9,-9,-9,1,-9,1,-5],[-4,0,11,0],[6,-5,11,0,6,5]],
	"dangerous_dreamer":[[-12,0,10,-9,4,11,-3,4,-12,0],[-3,4,10,-9],[-3,4,-4,10,0,7]],
	"free_spirit":[[-9,-5,1,-11,9,-5,0,6,-9,-5,9,-5],[1,-11,0,6,-4,10,-8,8]],
	"social_king_title":[[-5,0,-8,-2,-8,-7,-5,-9,-2,-7,-2,-2,-5,0],[-12,8,-10,4,-5,3,0,4,2,8],[4,-1,3,-6,6,-8,9,-6,8,-1,6,1,4,-1],[5,4,9,4,12,8]],
	"first_100m_title":[[-10,-5,-6,-8,6,-8,10,-5,6,-2,-6,-2,-10,-5,-10,6,-6,9,6,9,10,6,10,-5],[-10,0,-6,3,6,3,10,0]],
	"ten_runs_title":[[-9,-9,-4,-9,9,9,4,9,-9,-9],[2,-1,9,-9,4,-9,0,-4],[-2,1,-9,9,-4,9,0,4]],
	"gangnam_dream_title":[[-7,10,-2,0,-2,-5,-6,-7,-6,-9,6,-9,6,-7,2,-5,2,0,7,10],[-4,5,4,5],[0,-9,0,-13],[-10,10,10,10]],
	"burnout_survivor":[[-10,11,4,-4],[-6,7,-8,1,-6,-5,1,-8,9,-10,8,-1,4,6,-1,8,-6,7]],
	"ordinary_end_title":[[-6,-9,6,-9,10,1,-10,1,-6,-9],[0,1,0,10],[-6,10,6,10],[6,1,6,5]],
	"holdem_master_title":[[0,-7,10,-5,7,10,-3,8,0,-7],[-3,-6,-5,-10,-12,-6,-7,7,-5,6],[3,-3,5,-3]],
	"racetrack_master_title":[[-10,-9,-10,2,-7,8,0,11,7,8,10,2,10,-9,5,-9,5,2,3,5,0,6,-3,5,-5,2,-5,-9,-10,-9],[-10,-5,-5,-5],[5,-5,10,-5]],
	"scalping_master_title":[[-9,-1,-3,-1,-3,6,-9,6,-9,-1],[-6,-6,-6,-1],[-6,6,-6,11],[3,-7,9,-7,9,1,3,1,3,-7],[6,-11,6,-7],[6,1,6,6]],
	"blackjack_master_title":[[-10,-5,-8,-8,-4,-8,-2,-5,-2,-2,-10,8,-2,8],[3,-4,7,-8,7,8],[3,8,11,8]],
	"slot_master_title":[[-9,-9,9,-9,-1,10,-5,10,3,-5,-9,-5,-9,-9],[-4,1,7,1]],
	"roulette_master_title":[[-10,0,10,0],[0,-10,0,10],[-7,-7,7,7],[-7,7,7,-7]],
	"bigwheel_master_title":[[-5,-12,5,-12,0,-5,-5,-12],[0,0,7,-5],[0,0,-7,-5],[0,0,0,9]],
	"daisai_master_title":[[-9,-9,9,-9,9,9,-9,9,-9,-9]],
	"spec_elite_title":[[-8,8,-10,8,-10,-8,10,-8,10,8,6,8],[-6,-4,6,-4],[-6,0,1,0],[-3,4,2,4,2,11,0,9,-3,11,-3,4]],
	"spec_quant_title":[[-11,9,11,9],[-9,8,-9,1,-5,1,-5,8],[-2,8,-2,-4,2,-4,2,8],[5,8,5,-9,9,-9,9,8]],
	"spec_founder_title":[[-5,4,-5,-3,0,-12,5,-3,5,4,-5,4],[-5,-1,-10,2,-10,7,-5,4],[5,-1,10,2,10,7,5,4],[-2,7,0,12,2,7],[-2,-2,2,-2]],
	"clean_run_title":[[0,-11,9,-7,8,3,5,8,0,11,-5,8,-8,3,-9,-7,0,-11],[-4,0,-1,3,5,-3]],
	"network_run_title":[[-6,2,-2,-5],[6,2,2,-5],[-4,6,4,6]],
	"temptation_resist_title":[[-6,0,-6,-7,-3,-7,-3,-1],[-3,-7,-3,-11,1,-11,1,-1],[1,-8,5,-8,5,0],[5,-5,9,-5,9,5,5,10,-3,10,-12,1,-10,-2,-6,2,-6,0]],
	"high_road_title":[[-10,-6,10,-6],[0,-10,0,10],[-6,10,6,10],[-7,-6,-11,3,-3,3,-7,-6],[7,-6,3,3,11,3,7,-6]],
	"father_peace_title":[[-7,10,7,10],[0,10,0,1,4,-6,11,-7,9,-1,4,1,0,1,-3,-6,-10,-8,-8,-1,0,1]],
	"love_chosen_title":[[-11,-3,-11,9,11,9,11,-3],[0,3,-7,-4,-7,-8,-3,-10,0,-7,3,-10,7,-8,7,-4,0,3],[-11,-3,0,3,11,-3]],
	"investigator_title":[[3,3,10,10]],
	"lock":[[-7,-1,7,-1,7,10,-7,10,-7,-1],[0,3,0,6]],
}


static func rank(t: Dictionary) -> int:
	return RANKS.find(t.get("rare","common"))


static func ink(t: Dictionary) -> Color:
	return Color(INKS[rank(t)]) if not t.is_empty() else Color("898f97")


static func paint(c: Control, t: Dictionary) -> void:
	var mid := c.size*.5
	var s := minf(mid.x,mid.y)/25.0
	var large := s>1.5
	var col := ink(t)
	# Summary and award rows carry a localized category. Only the ID is stable.
	var glyph := str(t.get("id", "lock"))
	if not MARKS.has(glyph): glyph = "lock"
	c.draw_set_transform(mid)
	var dark := Color("131619")
	if large:
		for step in 48:
			var spoke := Vector2.from_angle(step*TAU/48.0)
			c.draw_line(spoke*23*s,spoke*(25 if step%6==0 else 23.7)*s,Color(col,.56),.34*s,true)
	c.draw_circle(Vector2.ZERO,21.6*s,dark,true,-1,true)
	c.draw_circle(Vector2.ZERO,21.4*s,col,false,(.72 if large else 1.25)*s,true)
	c.draw_circle(Vector2.ZERO,19*s,Color(col,.09),true,-1,true)
	if large:
		c.draw_circle(Vector2.ZERO,18.8*s,Color(col,.62),false,.26*s,true)
	if not t.is_empty():
		var n := rank(t)+1
		for i in n:
			var d := Vector2.from_angle(-PI/2+(i-(n-1)*.5)*.26)
			c.draw_circle(d*16*s,1.05*s,col,true,-1,true)
	var w := (1.14 if large else 1.8)*s
	if glyph=="first_move":
		c.draw_circle(Vector2(5,-5)*s,6.3*s,col,false,w,true)
		c.draw_circle(Vector2(6.6,-6.6)*s,1.25*s,col,true,-1,true)
	elif glyph=="loner_title":
		c.draw_arc(Vector2.ZERO,10*s,-1.84,0.2-TAU,36,col,w,true)
		c.draw_arc(Vector2(6,-7)*s,9.8*s,-2.9,-5.1,32,col,w,true)
	elif glyph=="investigator_title":
		c.draw_circle(Vector2(-2.7,-2.7)*s,7.6*s,col,false,w,true)
	elif glyph=="network_run_title":
		for center in [Vector2(0,-8), Vector2(-8,6), Vector2(8,6)]:
			c.draw_circle(center*s,3.6*s,col,false,w,true)
	elif glyph=="daisai_master_title":
		for p in [Vector2.ZERO,Vector2(-5,-5),Vector2(5,5),Vector2(-5,5),Vector2(5,-5)]:
			c.draw_circle(p*s,1.45*s,col,true,-1,true)
	elif glyph=="roulette_master_title":
		c.draw_circle(Vector2.ZERO,10*s,col,false,w,true)
	elif glyph=="bigwheel_master_title":
		c.draw_arc(Vector2.ZERO,10*s,-.98,PI+.98,40,col,w,true)
	elif glyph=="lock":
		c.draw_arc(Vector2(0,-2)*s,5*s,PI,TAU,22,col,w,true)
	for line in MARKS[glyph]:
		var points := PackedVector2Array()
		for i in range(0,line.size(),2): points.append(Vector2(line[i],line[i+1])*s)
		c.draw_polyline(points,col,w,true)
	c.draw_set_transform(Vector2.ZERO)


static func stamp(parent: Control, title: Dictionary, diameter: float) -> Control:
	var seal := Control.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.custom_minimum_size = Vector2.ONE*diameter
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.draw.connect(paint.bind(seal,title))
	parent.add_child(seal)
	return seal
