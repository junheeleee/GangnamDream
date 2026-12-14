extends Control
## The notebook is a single directional surface. Only its outside pages
## use ordinary focus. Changing devices never recreates a puzzle.
signal closed
const L := preload("res://systems/SeoulLocals.gd")
const K := L.CITY.K
const BRAND := preload("res://assets/branding/GangnamPalette.gd")
const TEXT := "#e9dfc6"
const DIM := "#c9c1b2"
const GOLD := "#edbb51"
var index: int
var week: int
var stamp: String
var game: L
var page := ""
var items: Dictionary={}
var desk: VBoxContainer
var field: Control
var cursor:=0
var axis:=Vector2i.ZERO
var counter: Label
var note: Label
var before:=0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	ControllerHints.input_mode_changed.connect(_device)
	_welcome()


func _label(text: String,px:=20,color:=TEXT,bold:=false) -> Label:
	var label:=UIStyle.make_wrap_label(text,px,color,bold)
	desk.add_child(label)
	return label


func _button(id: String,caption: String,callback: Callable,primary:=false) -> Button:
	var b:=UIStyle.make_button(caption,"#55422a" if primary else "#2a2a2c",18)
	b.custom_minimum_size.y=52
	desk.add_child(b)
	b.pressed.connect(callback)
	if page=="play": b.focus_mode=FOCUS_NONE
	else:
		b.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseMotion and not event.relative.is_zero_approx() and b.is_visible_in_tree(): b.grab_focus())
	items[id]=b
	return b


func _full(node: Control) -> void:
	add_child(node)
	node.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	node.mouse_filter=MOUSE_FILTER_IGNORE


func _build(next: String) -> void:
	page=next
	items.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var backdrop:=TextureRect.new()
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if next in ["secret","scenery"]: backdrop.texture=L.scenery(index)
	elif index<4: backdrop.texture=ImageRegistry.load_texture(ImageRegistry.get_background(L.CITY.BG[index]))
	else: backdrop.texture=L.M.picture(L.SPOTS[index])
	_full(backdrop)
	var shade:=ColorRect.new()
	shade.color=Color(BRAND.INK,.56 if page=="play" else (.03 if next=="scenery" else .21))
	_full(shade)
	var center:=CenterContainer.new()
	_full(center)
	center.anchor_left=.548
	center.anchor_right=.99
	var panel:=PanelContainer.new()
	UIStyle.beat_panel(panel,Color(BRAND.INK,.96),Vector4(26,22,26,24))
	center.add_child(panel)
	desk=VBoxContainer.new()
	UIStyle.override_constant(desk,"separation",11)
	desk.custom_minimum_size.x=432
	panel.add_child(desk)
	_label(stamp+"    /    "+L.title(index),18,GOLD)


func _welcome() -> void:
	_build("welcome")
	var row:=L.history(index,week)
	var known:=not row.is_empty()
	var familiar:=L.regular(index,week)
	var key: String=L.SPOTS[index]
	var variant: String="guest" if L.guest(index,week) else ("again" if known and row.first<week else "intro")
	_label(L.line(key+"Who"),28,TEXT,true)
	var status:=L.line("regular" if familiar else ("familiar" if known else "visitor"))
	if known: status+="    ·    "+L.line("meet")+"  "+preload("res://systems/SeoulAlbum.gd").date(row.first)
	_label(status,17,GOLD)
	_label(L.line(key+variant),21)
	desk.add_child(HSeparator.new())
	_label(L.line(L.GAMES[index]),22,TEXT,true)
	if known and row.best: _label(L.line("best")%row.best,18,GOLD)
	if known and not familiar: _label(L.line("return"),17,DIM)
	if familiar: _button("secret",L.line(key+"Place"),_secret,true)
	_button("play",L.line("play"),_start,not familiar)
	_button("back",K.line("back"),closed.emit)
	items["secret" if familiar else "play"].grab_focus()


func _start() -> void:
	if not L.open(index,week) or not K.open_receipt(week): return
	game=L.new(index,week)
	before=L.history(index,week).get("best",0)
	_build("play")
	_label(L.line(game.kind),30,TEXT,true)
	_label(L.line(game.kind+"How"),20)
	counter=_label("",20,GOLD,true)
	note=_label("",17,DIM)
	note.custom_minimum_size.y=54
	_button("hint","",_hint)
	_button("reset","",_reset)
	_button("back","",_back)
	_device(null,null)
	field=Control.new()
	add_child(field)
	field.size=Vector2(500,500)
	field.position=Vector2(105,150)
	field.draw.connect(_draw_board)
	field.gui_input.connect(_point)
	field.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	_reset()


func _device(_mode,_brand) -> void:
	if page!="play": return
	items.hint.text=ControllerHints.west()+"    "+L.line("hint")
	items.reset.text=ControllerHints.north()+"    "+L.line("reset")
	items.back.text=ControllerHints.east()+"    "+K.line("back")
	if is_instance_valid(field) and field.is_inside_tree(): field.queue_redraw()


func _reset() -> void:
	game.reset()
	axis=Vector2i.ZERO
	cursor=game.trail[0] if game.kind=="thread" else 0
	_refresh()


func _refresh() -> void:
	counter.text=L.line("moves")%game.moves+("     ·     "+L.line("best")%before if before else "")
	note.text=L.line("assisted" if game.helped else "clean")
	field.queue_redraw()


func _hint() -> void:
	cursor=game.hint()
	_refresh()
	if game.kind=="thread" and game.trail.size()>1 and cursor==game.trail[-2]: note.text=L.line("stepback")


func _select() -> void:
	if not game.tap(cursor):
		if game.kind=="thread": note.text=L.line("near")
		return
	AudioManager.play("pen_write" if game.kind=="thread" else "click",-7)
	if game.finished: _finish()
	else: _refresh()


func _finish() -> void:
	var ok:=game.commit()
	_build("finish")
	if not ok:
		_label(K.line("error"),20)
		_button("save",K.line("save"),_finish,true)
		_button("back",K.line("back"),_back)
		items.save.grab_focus()
		return
	AudioManager.play("document_stamp",-7)
	var key: String=L.SPOTS[index]
	var known:=L.regular(index,week)
	var record:=not game.helped and (before==0 or game.moves<before)
	_label(L.M.line("new") if record else L.line("solved"),29,GOLD,true)
	_label(L.line("moves")%game.moves+"   ·   "+L.line(game.kind),20)
	if game.helped: _label(L.line("assisted"),17,DIM)
	if known:
		_label(L.line(key+"Who")+"    /    "+L.line("regular"),18,GOLD)
		_label(L.line("secret"),18,DIM)
		_button("secret",L.line(key+"Place"),_secret,true)
	else:
		_label(L.line("return"),20)
	_button("retry",L.line("retry"),_start)
	_button("back",K.line("back"),_back)
	items["secret" if known else "back"].grab_focus()


func _secret() -> void:
	if not L.regular(index,week): return
	_build("secret")
	var key: String=L.SPOTS[index]
	var seal_layer:=Control.new()
	_full(seal_layer)
	seal_layer.draw.connect(seal.bind(seal_layer,index,Vector2(149,642),91,true))
	_label(L.line("secret")+"    ·    %d / 12"%L.total(week),17,GOLD)
	_label(L.line(key+"Place"),27,TEXT,true)
	_label(L.line(key+"End"),21)
	var on:=L.cover(week)==index
	note=_label(L.line("saved") if on else "",17,DIM)
	_button("cover",L.line("unset" if on else "use"),_cover.bind(on),not on)
	_button("view",L.CITY.line("view"),_view)
	_button("back",K.line("back"),_back)
	items["view" if on else "cover"].grab_focus()


func _cover(remove: bool) -> void:
	if L.display(-1 if remove else index,week): _secret()
	else: note.text=K.line("error")


func _view() -> void:
	_build("scenery")
	var center:=desk.get_parent().get_parent() as Control
	center.anchor_left=.025
	center.anchor_right=.376
	center.anchor_top=.82
	center.anchor_bottom=.99
	desk.custom_minimum_size.x=333
	desk.get_child(0).hide()
	_button("back",K.line("back"),_back)
	items.back.grab_focus()


func _back() -> void:
	match page:
		"welcome": closed.emit()
		"scenery": _secret()
		_: _welcome()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	elif page!="play": return
	elif event.is_action_pressed("ui_accept"): _select()
	elif ControllerHints.secondary_pressed(event): _hint()
	elif ControllerHints.details_pressed(event): _reset()
	elif event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]: return
		var i:=0 if event.axis==JOY_AXIS_LEFT_X else 1
		if absf(event.axis_value)<.36: axis[i]=0
		elif absf(event.axis_value)>.65 and axis[i]==0:
			axis[i]=1 if event.axis_value>0 else -1
			_move(Vector2i(axis.x,0) if i==0 else Vector2i(0,axis.y))
	else:
		for i in 4:
			if event.is_action_pressed(["ui_up","ui_right","ui_down","ui_left"][i]):
				_move(L.DIR[i])
				get_viewport().set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()


func _move(d: Vector2i) -> void:
	var n:=game.size
	cursor=clampi(cursor%n+d.x,0,n-1)+n*clampi(cursor/n+d.y,0,n-1)
	field.queue_redraw()


func _point(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	var p: Vector2=event.position-Vector2(26,26)
	if not Rect2(0,0,448,448).has_point(p): return
	var edge:=448.0/game.size
	cursor=int(p.x/edge)+game.size*int(p.y/edge)
	field.queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		field.accept_event()
		_select()


func _center(n: int) -> Vector2:
	return Vector2(26,26)+(Vector2(n%game.size,n/game.size)+Vector2(.5,.5))*(448.0/game.size)


func _draw_board() -> void:
	var ink:=BRAND.INK
	var gold:=BRAND.GOLD_ON_PAPER
	var edge:=448.0/game.size
	field.draw_rect(Rect2(6,8,500,500),Color(ink,.5))
	field.draw_rect(Rect2(0,0,500,500),BRAND.PAPER)
	field.draw_rect(Rect2(12,12,476,476),Color(gold,.65),false,2)
	for n in game.cells.size():
		var p:=_center(n)
		var square:=Rect2(p-Vector2.ONE*(edge/2-3),Vector2.ONE*(edge-6))
		field.draw_rect(square,Color(ink,.072))
		if n==cursor:
			field.draw_rect(square,Color(BRAND.GOLD,.33))
			field.draw_rect(square,gold,false,4)
		if n==game.suggestion: field.draw_circle(p,edge*.38,gold,false,3,true)
		if game.kind=="light":
			var on:=game.cells[n]==1
			field.draw_circle(p,30,BRAND.GOLD if on else Color(ink,.11))
			field.draw_circle(p,30,gold if on else Color(ink,.6),false,2.5,true)
			if on:
				for i in 8:
					var ray:=Vector2.from_angle(i*TAU/8)
					field.draw_line(p+ray*36,p+ray*44,gold,3,true)
		elif game.kind=="thread":
			if game.cells[n]:
				field.draw_circle(p,9,gold if game.trail.has(n) else ink,false,3,true)
				if game.trail.has(n): field.draw_circle(p,8,BRAND.GOLD)
			else:
				field.draw_line(p-Vector2(9,9),p+Vector2(9,9),Color(ink,.33),2,true)
				field.draw_line(p-Vector2(9,-9),p+Vector2(9,-9),Color(ink,.33),2,true)
		else:
			var degree:=0
			for d in 4:
				if game.cells[n]&(1<<d):
					degree+=1
					var next:=game._adjacent(n,d)
					var linked: bool=next>=0 and (game.cells[next]&(1<<((d+2)%4)))!=0
					field.draw_line(p,p+Vector2(L.DIR[d])*edge/2,gold if linked else ink,8,true)
			field.draw_circle(p,13 if degree==1 else 4,ink)
			if degree==1: field.draw_circle(p,8,BRAND.GOLD)
	if game.kind=="thread":
		for i in range(1,game.trail.size()):
			field.draw_line(_center(game.trail[i-1]),_center(game.trail[i]),gold,4,true)
		field.draw_circle(_center(game.trail.back()),18,gold,false,3,true)
	var font:=field.get_theme_default_font()
	field.draw_rect(Rect2(0,507,500,52),Color(BRAND.INK,.94))
	var caption:=ControllerHints.confirm_keys()+"    "+L.line("act"+game.kind)
	field.draw_string(font,Vector2(0,540),caption,HORIZONTAL_ALIGNMENT_CENTER,500,19,BRAND.PAPER)


# Travel stamps share the journal's paper. All twelve marks are drawn in
# local coordinates so the cover, souvenir and index use the same artwork.
static func seal(c: Control,i: int,point: Vector2,radius: float,earned: bool) -> void:
	c.draw_set_transform(point,0,Vector2.ONE*radius/50.0)
	var ink:=Color("893d31") if earned else Color(BRAND.INK,.31)
	c.draw_circle(Vector2.ZERO,50,BRAND.PAPER)
	for r in [47,42]: c.draw_arc(Vector2.ZERO,r,0,TAU,64,ink,2,true)
	var font:=c.get_theme_default_font()
	c.draw_string(font,Vector2(-40,30),"S  %02d"%(i+1),HORIZONTAL_ALIGNMENT_CENTER,80,12,ink)
	if not earned:
		c.draw_circle(Vector2(0,-6),8,ink,false,2,true)
		c.draw_set_transform(Vector2.ZERO)
		return
	var strokes: Array=[]
	match i:
		0:
			for x in [-18,18]: c.draw_circle(Vector2(x,5),10,ink,false,2.5,true)
			strokes=[[-18,5,-7,-11,0,5,-18,5],[0,5,13,-11,-7,-11,-10,-16],[-16,-16,-6,-16],[18,5,10,-20,18,-20]]
		1:
			strokes=[[-22,13,9,-22,16,-24,14,-16,-22,13],[-21,-14,-16,-21,13,-21,25,-14,21,-6,2,7,10,14]]
		2: strokes=[[-23,-18,23,-18,23,13,-23,13,-23,-18,0,1,23,-18],[-23,13,-8,-5],[23,13,8,-5]]
		3: strokes=[[-28,14,-28,-3,-18,-3,-18,13,-18,-17,-5,-17,-5,14,1,14,1,-24,14,-24,14,14,18,14,18,-8,26,-8,26,14,-28,14],[7,-24,7,-30]]
		4: strokes=[[-21,-5,14,-5,12,8,7,14,-10,14,-18,8,-21,-5],[14,-4,24,-4,24,3,20,7,12,7],[-11,-11,-15,-18,-9,-25],[2,-10,6,-17,2,-22]]
		5: strokes=[[-28,-6,-11,-13,0,-24,11,-13,28,-6,-28,-6],[-22,-6,-22,12,22,12,22,-6],[-10,-6,-10,12],[10,-6,10,12]]
		6:
			c.draw_circle(Vector2(-9,1),13,ink,false,3,true)
			c.draw_circle(Vector2(-9,1),4,ink)
			strokes=[[0,-10,14,-25,20,-19,6,-4]]
		7: strokes=[[-29,-11,24,-26],[-3,-18,-3,-10],[-21,-10,15,-10,18,6,14,13,-18,13,-22,6,-21,-10],[-21,4,17,4],[-3,-9,-3,4]]
		8: strokes=[[-27,-5,22,-23,7,14,-3,2,-27,-5],[-3,2,22,-23,-9,0,-9,13,-1,6]]
		9:
			c.draw_circle(Vector2(10,-14),7,ink,false,2.6,true)
			strokes=[[-24,-5,3,0,6,-7],[15,-9,24,-12,17,-16],[15,-9,18,1,12,10,-14,10,-24,-5],[-21,15,20,15]]
		10:
			for r in [19,13,5]: c.draw_circle(Vector2(0,-5),r,ink,false,2.4,true)
		11: strokes=[[-19,-21,0,-9,19,-21,19,5,0,-4,-19,5,-19,-21],[0,2,0,15]]
	for stroke in strokes:
		var path:=PackedVector2Array()
		for n in range(0,stroke.size(),2): path.append(Vector2(stroke[n],stroke[n+1]))
		c.draw_polyline(path,ink,2.6,true)
	c.draw_set_transform(Vector2.ZERO)
