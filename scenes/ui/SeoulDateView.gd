extends Control
const JIYEON_SPEECH := preload("res://systems/JiyeonSpeech.gd")
## The fair owns the return focus. Only the active page handles navigation.
signal closed
const MODEL:=preload("res://systems/SeoulDate.gd")
const DRAW:=preload("res://scenes/ui/DateBoard.gd")
const ALBUM:=preload("res://systems/SeoulAlbum.gd")
const K:=MODEL.K
const CITY:=MODEL.CITY
const DAY:=MODEL.FAIR
const GOLD:="#edbb51"
const PAPER:="#e9dfc6"
const DIM:="#c9c1b2"
const CAPTION_TOP:=668.0
var pid: String
var week: int
var district: int
var stamp: String
var page: String
var column: VBoxContainer
var art: TextureRect
var legend: Label
var note: Label
var tally: Label
var buttons: Dictionary={}
var board: DRAW
var game: MODEL
var axis:=Vector2i.ZERO
var prior:=0
var fresh:=false
var reward_index:=0
var saved:=false
var return_to: String
var gift: String
var first_visit:=false
var lead_line: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	ControllerHints.input_mode_changed.connect(_device)
	_start()


func _label(text: String,px:=19,ink:=PAPER,bold:=false) -> Label:
	var label:=UIStyle.make_wrap_label(text,px,ink,bold)
	column.add_child(label)
	return label


func _button(id: String,text: String,action: Callable) -> Button:
	var b:=UIStyle.make_button(text,"#2a2a2c",18)
	b.custom_minimum_size.y=48
	column.add_child(b)
	buttons[id]=b
	if page=="play": b.focus_mode=FOCUS_NONE
	else:
		b.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseMotion and not ev.relative.is_zero_approx() and b.is_visible_in_tree(): b.grab_focus())
	b.pressed.connect(action)
	return b


func _base(next: String, drawing: Dictionary = {}) -> void:
	page=next
	axis=Vector2i.ZERO
	for child in get_children():
		remove_child(child)
		child.queue_free()
	buttons.clear()
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.anchor_left=.52
	center.anchor_right=.99
	center.mouse_filter=MOUSE_FILTER_IGNORE
	var panel:=PanelContainer.new()
	UIStyle.beat_panel(panel,Color(DRAW.INK,.97),Vector4(26,24,26,24))
	center.add_child(panel)
	column=VBoxContainer.new()
	column.custom_minimum_size.x=480
	UIStyle.override_constant(column,"separation",10)
	panel.add_child(column)
	# The book can be opened in a different district, even on another run.
	# Keep the live destination intact for Back and play again.
	var date:=stamp if drawing.is_empty() else ALBUM.date(drawing.at)
	var place: int=drawing.get("place",district)
	_label(date+"     /     "+CITY.line(CITY.IDS[place])+"    ·    "+CITY.M.line(pid),17,GOLD)
	art=TextureRect.new()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(art)
	art.position=Vector2(40,32)
	art.size=Vector2(610,630)
	var mat:=PanelContainer.new()
	UIStyle.beat_panel(mat,Color(DRAW.INK,.94),Vector4(16,8,16,8))
	mat.position=Vector2(65,CAPTION_TOP)
	mat.custom_minimum_size=Vector2(560,58)
	add_child(mat)
	legend=UIStyle.make_wrap_label("",18,PAPER)
	legend.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	mat.add_child(legend)


func _portrait(id: String) -> void:
	# The waist cut belongs behind the caption, even at fractional scale.
	art.position.y=CAPTION_TOP-art.size.y+2.0
	art.texture=ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(id,week))


func _draw_season(index: int) -> void:
	art.position=Vector2(75,92)
	art.size=Vector2(540,540)
	art.texture=MODEL.sketch(pid,index)
	var mat:=ColorRect.new()
	mat.color=DRAW.PAPER
	mat.position=Vector2(62,79)
	mat.size=Vector2(566,566)
	mat.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(mat)
	move_child(mat,0)


func _offer() -> void:
	if not MODEL.offers(pid,week).is_empty():
		_button("gift",MODEL.t("gift"),_gifts.bind(""))


func _limit() -> int:
	return 6 if MODEL.shared(pid,week) else 4


func _caption(index: int) -> String:
	return DAY.t(DAY.SEASONS[index]) if index<4 else MODEL.t("together"+str(index))


func _count() -> int:
	var n:=0
	for i in _limit(): n+=int(not MODEL.drawing(pid,i).is_empty())
	return n


func _collection() -> void:
	var visits:=MODEL.places(pid)
	var reward:=MODEL.t("reward" if visits<2 else "four") if visits<4 else K.F.name_of(MODEL.COATS[pid])
	_label(MODEL.t("places")%visits+"   ·   "+reward,17,GOLD)
	_offer()
	var total:=_count()
	if total: _button("album",MODEL.t("album")+"      %d / %d"%[total,_limit()],_open_book)


func _start(focus: String="mine") -> void:
	if not MODEL.present(pid,week):
		closed.emit()
		return
	_base("intro")
	var look:=K.outing_look(pid,week)
	_portrait(look)
	legend.text=CITY.M.line(pid)+"   ·   "+K.line(look)
	_label(MODEL.t(pid),29,PAPER,true)
	var past:=MODEL.memory(pid,week-4,district)
	var now:=MODEL.memory(pid,week,district)
	_label(MODEL.t(pid+str(district)) if past.is_empty() else MODEL.phrase(pid,past,"Again"),21)
	_label(MODEL.t(pid+"Rule"),18,DIM)
	if now.get("at",0)==week:
		focus="again" if focus in ["mine","hers"] else focus
		_button("again",CITY.line("again")+"    ·    "+MODEL.t(JIYEON_SPEECH.pick_key(pid,int(now.lead))),_play.bind(now.lead))
	else:
		_button("mine",MODEL.t(JIYEON_SPEECH.pick_key(pid,0)),_play.bind(0))
		_button("hers",MODEL.t(JIYEON_SPEECH.pick_key(pid,1)),_play.bind(1))
	_collection()
	_button("back",K.line("back"),_back)
	buttons.get(focus,buttons.back).grab_focus()


func _play(first: int,practice:=false) -> void:
	if not MODEL.present(pid,week): return
	game=MODEL.new(pid,week,district,first)
	game.helped=practice
	prior=game.best()
	reward_index=DAY.season(week)
	if _limit()==6 and MODEL.drawing(pid,4+first).is_empty(): reward_index=4+first
	fresh=MODEL.drawing(pid,reward_index).is_empty()
	first_visit=MODEL.memory(pid,week).is_empty()
	_base("play")
	board=DRAW.new()
	board.game=game
	board.size=Vector2(560,560)
	board.position=Vector2(65,86)
	board.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	board.gui_input.connect(_point)
	add_child(board)
	_label(MODEL.t(pid),29,PAPER,true)
	_label(MODEL.t(pid+"Rule"),20)
	lead_line=_label(MODEL.t(pid+"Lead"+str(first)),19,GOLD)
	tally=_label("",20,PAPER,true)
	note=_label("",18,DIM)
	note.custom_minimum_size.y=56
	_button("hint","",_hint)
	_button("reset","",_reset)
	_button("back","",_back)
	_device()


func _hint() -> void:
	if page!="play" or game.won: return
	game.cursor=game.optimal()
	game.helped=true
	board.guide=true
	_update()


func _reset() -> void:
	_play(game.lead,game.helped)


func _device(_mode=null,_brand=null) -> void:
	if page!="play": return
	buttons.hint.text=ControllerHints.west()+"    "+DAY.t("hint")
	buttons.reset.text=ControllerHints.north()+"    "+DAY.LOCAL.line("reset")
	buttons.back.text=ControllerHints.east()+"    "+K.line("back")
	legend.text=ControllerHints.confirm_keys()+"     "+MODEL.t(pid+"Move")
	_update()


func _update() -> void:
	tally.text=MODEL.t("moves")%game.moved+"    ·    "+(MODEL.t("best")%prior if prior else MODEL.t("noBest"))
	note.text=MODEL.t("practice" if game.helped else pid+"Help")
	board.queue_redraw()


func _pick(cell: int) -> void:
	if page!="play" or not MODEL.present(pid,week) or not game.choose(cell): return
	AudioManager.play("click",-10)
	board.play(cell)
	_update()
	if game.won:
		# Leave the completed picture on screen until the player turns the page.
		page="finished"
		board.preview=true
		board.mouse_default_cursor_shape=CURSOR_ARROW
		buttons.hint.hide()
		buttons.reset.hide()
		buttons.back.hide()
		legend.text=MODEL.t(pid+"Done")
		lead_line.text=MODEL.t(pid+"Finish"+str(game.lead))
		var show:=_button("show","",_next)
		var back:=_button("return",K.line("back"),_back)
		_commit()
		(show if saved else back).grab_focus()


func _commit() -> void:
	saved=game.commit()
	buttons.show.text=MODEL.t("see") if saved else CITY.line("again")
	if not saved:
		note.text=K.line("error")
		return
	if not game.dawn_reply.is_empty():
		lead_line.text=MODEL.VISITS.line(game.dawn_reply)
	tally.text=MODEL.t("moves")%game.moved
	if game.best(): tally.text+="    ·    "+MODEL.t("best")%game.best()
	note.text=MODEL.t("practiceDone" if game.helped else ("record" if prior==0 or game.moved<prior else "complete"))


func _next() -> void:
	if saved: _result()
	else: _commit()


func _result(focus: String="again") -> void:
	_base("result")
	var index:=reward_index
	_draw_season(index)
	legend.text=MODEL.t("album")+"   /   "+_caption(index)
	_label(MODEL.t("fresh" if fresh else "again"),26,PAPER,true)
	_label(MODEL.t(pid+str(district)+str(game.lead)+"Reply"),21)
	var stage:="Home" if MODEL.shared(pid,week) else ("First" if first_visit else "More")
	_label(MODEL.t(pid+stage),18,DIM)
	_collection()
	_button("again",CITY.line("again"),_play.bind(game.lead))
	_button("back",K.line("back"),_back)
	buttons.get(focus,buttons.back).grab_focus()


func _open_book() -> void:
	return_to=page
	if page=="result" and not MODEL.drawing(pid,reward_index).is_empty():
		_book(reward_index)
		return
	for n in 4:
		var index:=(DAY.season(week)+n)%4
		if not MODEL.drawing(pid,index).is_empty():
			_book(index)
			return


func _book(index: int) -> void:
	var row:=MODEL.drawing(pid,index)
	if row.is_empty(): return
	_base("album",row)
	_draw_season(index)
	# Cover the live district and its weather while leafing through older sketches.
	var map:=TextureRect.new()
	map.name="SketchMap"
	map.texture=ImageRegistry.load_texture(ImageRegistry.get_background("trip_map"))
	map.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map.mouse_filter=MOUSE_FILTER_IGNORE
	map.modulate=Color(.22,.21,.20)
	add_child(map)
	map.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	move_child(map,0)
	legend.text=_caption(index)
	_label(MODEL.t("album"),29,PAPER,true)
	_label(MODEL.t(pid+"Sketch"+str(index)),21)
	for i in _limit():
		var present:=not MODEL.drawing(pid,i).is_empty()
		var prefix:="✓    " if i==index else ("" if present else "◇    ")
		var btn:=_button(str(i),prefix+_caption(i),_book.bind(i))
		btn.disabled=not present
		if not present:
			UIStyle.override_color(btn,"font_disabled_color",Color(DIM))
			UIStyle.override_stylebox(btn,"disabled",UIStyle.beat_surface(Color(DRAW.INK,.8),Vector4(9,6,9,6)))
	_button("back",K.line("back"),_back)
	buttons[str(index)].grab_focus()


func _gifts(id: String) -> void:
	var choices:=MODEL.offers(pid,week)
	if choices.is_empty(): return
	if page!="gift": return_to=page
	gift=id if id in choices else choices[0]
	_base("gift")
	_label(MODEL.t("gift"),27,PAPER,true)
	note=_label(MODEL.t("choose"),19)
	for key in choices:
		_button(key,("✓    " if gift==key else "")+K.line(key),_gifts.bind(key))
	_button("confirm",MODEL.t("confirm")%K.line(gift),_claim)
	_button("back",K.line("back"),_back)
	_portrait(gift)
	legend.text=K.line(gift)
	buttons[gift].grab_focus()


func _claim() -> void:
	if not MODEL.claim(pid,week,gift):
		note.text=K.line("error")
		return
	_base("claimed")
	_portrait(gift)
	legend.text=K.line(gift)
	_label(K.line(gift),26,PAPER,true)
	note=_label(MODEL.t("got"),20)
	_button("wear",K.line("wear"),_wear)
	_button("back",K.line("back"),_back).grab_focus()


func _wear() -> void:
	if MODEL.present(pid,week) and K.choose(pid,gift): _back()
	else: note.text=K.line("error")


func _back() -> void:
	match page:
		"intro": closed.emit()
		"gift","claimed","album":
			var focus:="album" if page=="album" else ("gift" if page=="gift" else "back")
			if return_to=="result": _result(focus)
			else: _start(focus)
		_: _start("mine" if game.lead==0 else "hers")


func _point(event: InputEvent) -> void:
	if page!="play" or not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	var i:=board.pick(event.position)
	if i<0: return
	if event is InputEventMouseMotion and not event.relative.is_zero_approx():
		game.cursor=i
		board.guide=false
		board.queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		board.accept_event()
		_pick(i)


func _move(step: Vector2i) -> void:
	var to:=(Vector2i(game.cursor%3,game.cursor/3)+step).clamp(Vector2i.ZERO,Vector2i(2,2))
	game.cursor=to.x+to.y*3
	board.guide=false
	board.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if page!="play": return
	if event.is_action_pressed("ui_accept"): _pick(game.cursor)
	elif ControllerHints.secondary_pressed(event): _hint()
	elif ControllerHints.details_pressed(event): _reset()
	elif event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]: return
		var d:=0 if event.axis==JOY_AXIS_LEFT_X else 1
		if absf(event.axis_value)<.36: axis[d]=0
		elif absf(event.axis_value)>.65 and axis[d]==0:
			axis[d]=1 if event.axis_value>0 else -1
			_move(Vector2i(axis.x,0) if d==0 else Vector2i(0,axis.y))
	else:
		for i in 4:
			if event.is_action_pressed(["ui_up","ui_right","ui_down","ui_left"][i]):
				_move(DAY.DELTA[i])
				get_viewport().set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()
