extends Control
## Optional photo itinerary. The only live speakers are at the first and
## second stops. Old prints are always in the past, even after a separation.
signal closed
enum PrintSource { ARCHIVE, VIEW, NEW, REPLAY }
const T := preload("res://systems/SeoulTrails.gd")
const A := T.ALBUM
const K := T.K
const B := preload("res://assets/branding/GangnamPalette.gd")
const GOLD := "#edbb51"
const PAPER := B.PAPER_HEX
const DIM := "#c9c1b2"
var week: int
var pid := ""
var route := 0
var page := ""
var items := {}
var column: VBoxContainer
var stage: Control
var info: Label
var tally: Label
var game: T
var archive_only := false
var browse := false
var shown := 0
var current := {}
var tracks: Array[Dictionary] = []
var side := 0
var was_best := false
var skipped := false
var photo: AtlasTexture
var tile_focus := 0
var room_sound: String
var room_season: String


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	room_sound=BGMPlayer._current_ambience_key
	room_season=BGMPlayer._current_season_key
	ControllerHints.input_mode_changed.connect(_device)
	if archive_only:
		_collect()
		if not tracks.is_empty():
			_history(0)
			return
	_index()


func _reset(next: String, at: int = 0) -> void:
	page=next
	items.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var desk := _art(self,ImageRegistry.load_texture(ImageRegistry.get_background("trip_map")))
	desk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	desk.modulate=Color(.36,.34,.32,.53)
	stage=Control.new()
	add_child(stage)
	stage.position=Vector2(40,42)
	stage.size=Vector2(648,716)
	stage.mouse_filter=MOUSE_FILTER_IGNORE
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.anchor_left=.555
	center.anchor_right=.992
	var panel:=PanelContainer.new()
	center.add_child(panel)
	UIStyle.beat_panel(panel,Color(B.INK,.97),Vector4(27,25,27,25))
	column=VBoxContainer.new()
	column.custom_minimum_size.x=452
	panel.add_child(column)
	UIStyle.override_constant(column,"separation",11)
	var date:=A.date(at if at>0 else week)
	_words(column,date+"     /     "+T.t("title"),17,GOLD)


func _words(parent: Control, text: String, size_px:=20, ink:=PAPER, bold:=false) -> Label:
	var label:=UIStyle.make_wrap_label(text,size_px,ink,bold)
	parent.add_child(label)
	label.mouse_filter=MOUSE_FILTER_IGNORE
	return label


func _art(parent: Control, image: Texture2D) -> TextureRect:
	var art:=TextureRect.new()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture=image
	art.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art


func _button(id: String,text: String,act: Callable,active:=false,parent: Control=null) -> Button:
	var btn:=UIStyle.make_button(text,"#594428" if active else "#2b2b2e",18)
	btn.custom_minimum_size.y=50
	btn.name=id
	btn.pressed.connect(act)
	btn.gui_input.connect(_point.bind(btn))
	(parent if parent else column).add_child(btn)
	items[id]=btn
	return btn


func _point(ev: InputEvent,btn: Button) -> void:
	if ev is InputEventMouseMotion and not ev.relative.is_zero_approx() and btn.is_visible_in_tree() and not btn.disabled:
		btn.grab_focus()


func _link(rows: Array) -> void:
	# Connect only active controls. The hidden future years have no cursor.
	for y in rows.size():
		for x in rows[y].size():
			var b: Button=rows[y][x]
			for edge in 4:
				var j:=clampi(y+int(edge==SIDE_BOTTOM)-int(edge==SIDE_TOP),0,rows.size()-1)
				var i:=clampi(x+int(edge==SIDE_RIGHT)-int(edge==SIDE_LEFT),0,rows[j].size()-1)
				b.set_focus_neighbor(edge,b.get_path_to(rows[j][i]))


func _row() -> HBoxContainer:
	var row:=HBoxContainer.new()
	UIStyle.override_constant(row,"separation",9)
	column.add_child(row)
	return row


func _text_at(text: String, top: int, px: int, ink: String, bold:=false) -> Label:
	# Let the container remeasure wrapped text after the font and width
	# are known. A bare Label otherwise retains its first, narrow height.
	var area:=VBoxContainer.new()
	area.position=Vector2(0,top)
	area.size=Vector2(stage.size.x,0)
	area.mouse_filter=MOUSE_FILTER_IGNORE
	stage.add_child(area)
	return _words(area,text,px,ink,bold)


func _card(image: Texture2D, rect: Rect2, label: String) -> void:
	var frame:=PanelContainer.new()
	stage.add_child(frame)
	frame.position=rect.position
	frame.size=rect.size
	var paper:=UIStyle.beat_surface(B.PAPER,Vector4(11,11,11,9))
	paper.shadow_color=Color(0,0,0,.46)
	paper.shadow_size=8
	paper.shadow_offset=Vector2(1,6)
	UIStyle.override_stylebox(frame,"panel",paper)
	var col:=VBoxContainer.new()
	frame.add_child(col)
	UIStyle.override_constant(col,"separation",8)
	var vista:=_art(col,image)
	vista.size_flags_vertical=SIZE_EXPAND_FILL
	_words(col,label,18,B.INK_HEX,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER


func _clear_stage() -> void:
	for child in stage.get_children():
		stage.remove_child(child)
		child.queue_free()


func _sound(spot: int, at: int = 0) -> void:
	if spot<0:
		BGMPlayer.set_ambience(room_sound)
		BGMPlayer.set_season_ambience(room_season)
		return
	var indoor:=spot in [1,7,10,11]
	var bed: String="cafe" if indoor else ("hangang" if spot in [0,8,9] else "street")
	BGMPlayer.set_ambience(bed)
	BGMPlayer.set_season_ambience("" if indoor else A.season_sound(at if at>0 else week))


func _person(person: String) -> void:
	pid=person
	_index()


func _index(focus: String="") -> void:
	_reset("index")
	_sound(-1)
	browse=false
	var person:=T.CITY.companion(week)
	if pid!=person: pid=""
	var rows: Array=[]
	_words(column,T.t("choose"),29,PAPER,true)
	if person!="":
		var tabs:=_row()
		var solo:=_button("solo",T.t("solo"),_person.bind(""),pid=="",tabs)
		var invite:=_button("invite",T.t("inviteD" if person=="daeun" else "inviteJ"),_person.bind(person),pid==person,tabs)
		rows.append([solo,invite])
	_words(column,A.who(pid)+"   ·   "+T.t("prints")+"     %02d / 12"%T.count(pid,week),17,GOLD)
	for i in T.ROUTES.size():
		var unlocked:=T.available(i,week)
		var records:=T.pages(pid,i,week)
		var name_text: String=T.address(i,-1)+"     ·     "+T.t(str(i)+"name") if unlocked else T.M.line("year")%i
		var mark: String=["","    1 / 2","    ✓"][records.size()]
		var btn:=_button("r"+str(i),"%02d    "%(i+1)+name_text+mark,_choose.bind(i))
		btn.disabled=not unlocked
		if unlocked:
			btn.focus_entered.connect(_preview.bind(i))
			rows.append([btn])
		else:
			btn.focus_mode=FOCUS_NONE
	var foot:=_row()
	var controls: Array=[]
	_collect()
	if not tracks.is_empty(): controls.append(_button("history",T.t("archive")+"    %d"%tracks.size(),_history.bind(0),false,foot))
	controls.append(_button("back",T.CITY.line("map"),back,false,foot))
	rows.append(controls)
	_link(rows)
	if not T.available(route,week): route=0
	items[focus if items.has(focus) else "r"+str(route)].grab_focus()
	if stage.get_child_count()==0: _preview(route)


func _preview(i: int) -> void:
	route=i
	_clear_stage()
	var records:=T.pages(pid,i,week)
	_text_at("%02d     /     %s"%[i+1,T.address(i,-1)],4,18,GOLD,true)
	_text_at(T.t(str(i)+"name"),42,33,PAPER,true)
	_card(T.image(i,-1,week),Rect2(0,115,648,435),T.address(i,0)+"      /      "+T.address(i,1))
	var hint:=T.t("intro")
	if records.size()==1:
		hint=T.t("missed") if records[0].week==week else T.t("return")+"     "+T.address(i,1-records[0].side)
		if records[0].week==week and week+4>=K.FLOW.last_turn(): hint=T.t("last")
	if records.size()==2: hint=T.t("made")+"     ·     "+A.date(records[0].week)+"   /   "+A.date(records[1].week)
	_text_at(hint,591,20,PAPER)


func _speech(text: String, live: bool) -> void:
	var parent:=column
	if live and pid!="":
		var row:=_row()
		var look:=K.outing_look(pid,week)
		var face:=_art(row,ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(look,week)))
		face.custom_minimum_size=Vector2(122,175)
		face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var group:=VBoxContainer.new()
		group.size_flags_horizontal=SIZE_EXPAND_FILL
		group.alignment=BoxContainer.ALIGNMENT_CENTER
		row.add_child(group)
		parent=group
	_words(parent,T.t("mine") if pid=="" else A.who(pid),18,GOLD,true)
	_words(parent,text,20)


func _action(i: int,arm: int) -> String:
	var prefix:=pid
	if pid=="" and (i==3 and arm==1 or i==1 and arm==0): prefix="solo"
	return T.t(prefix+str(i)+("a" if arm==0 else "b"))


func _choose(i: int) -> void:
	if not T.available(i,week) or not T.allowed(pid,week):
		_index()
		return
	route=i
	var records:=T.pages(pid,i,week)
	if not records.is_empty() and records.back().week==week:
		_open_print(records.back(),PrintSource.VIEW)
		return
	_reset("choose")
	_sound(T.ROUTES[i][0])
	_words(column,T.t(str(i)+"name"),29,PAPER,true)
	_text_at("01     /     "+T.address(i,-1),6,24,GOLD,true)
	_card(T.image(i,-1,week),Rect2(0,63,648,421),A.date(week)+"     ·     "+A.who(pid))
	for arm in 2:
		var taken: int=T.read(pid,i,arm,week).get("week",week)
		var label:=T.address(i,arm)
		if taken!=week: label+="   ·   "+A.date(taken)
		_card(T.image(i,arm,taken),Rect2(arm*333,504,315,208),label)
	var returning:=records.size()==1
	var lead:=T.voice(pid,i,"ask")
	if returning:
		lead=T.t("soloBack") if pid=="" else T.voice(pid,i,"back"+str(records[0].side))
		_words(column,T.t("again")+"   ·   "+T.address(i,records[0].side)+"    "+A.date(records[0].week),17,DIM)
	_speech(lead,true)
	var rows: Array=[]
	for arm in 2:
		var old:=T.read(pid,i,arm,week)
		var prefix: String="✓   " if not old.is_empty() else ""
		var label:=prefix+T.address(i,arm)+"   ·   "+_action(i,arm)
		rows.append([_button("arm"+str(arm),label,_start.bind(arm))])
	rows.append([_button("back",T.t("list"),back)])
	_link(rows)
	items["arm"+str(1-records[0].side if returning else 0)].grab_focus()


func _collect() -> void:
	tracks.clear()
	for who in A.PEOPLE:
		for i in T.ROUTES.size(): tracks.append_array(T.pages(who,i,week))
	tracks.sort_custom(func(a,b): return a.week>b.week if a.week!=b.week else T.key(a.pid,a.route,a.side)<T.key(b.pid,b.route,b.side))


func _history(at: int) -> void:
	shown=posmod(at,tracks.size())
	_open_print(tracks[shown],PrintSource.ARCHIVE)


func _open_print(row: Dictionary,source: PrintSource) -> void:
	var archive:=source==PrintSource.ARCHIVE
	var played:=source in [PrintSource.NEW,PrintSource.REPLAY]
	browse=archive
	current=row
	side=row.side
	var person: String=row.pid
	var i: int=row.route
	var records:=T.pages(person,i,week)
	var paired:=records.size()==2
	var reply:=T.note(person,i,week)
	_reset("print",row.week)
	_sound(T.ROUTES[i][side+1] if played else -1,row.week)
	_text_at(T.t("made" if paired else "title")+"      /      "+A.who(person),9,25,GOLD,true)
	_card(T.image(i,-1,row.week),Rect2(0,65,648,321 if paired else 309),T.address(i,-1))
	for j in records.size():
		var pic:=records[j]
		var rect:=Rect2(333*j,406,315,261) if paired else Rect2(0,394,648,309)
		var mark: String="✓   " if reply.get("side")==pic.side else ""
		_card(T.image(i,pic.side,pic.week),rect,mark+A.date(pic.week)+"   ·   "+T.address(i,pic.side))
	_words(column,T.t(str(i)+"name"),28,PAPER,true)
	_words(column,T.address(i,-1)+"    →    "+T.address(i,side),18,GOLD)
	var phrase:=T.voice(person,i,str(side))
	# Practice can set a new score, but it is not a new conversation.
	if source==PrintSource.NEW and row.week==week and T.allowed(person,week):
		_speech(phrase,true)
	else:
		_words(column,A.who(person)+"   ·   "+A.date(row.week),17,DIM)
		_words(column,phrase,20)
	if played and not skipped:
		var score:=T.t("moves")%game.moves
		if was_best: score+="   /   "+T.t("new")
		elif game.helped: score+="   /   "+T.t("practice")
		_words(column,score,17,GOLD)
	elif row.best>0: _words(column,T.t("best")%row.best,17,GOLD)
	var rows:Array=[]
	if paired:
		var suffix: String="end" if person=="" else "end"+str(records.back().side)
		if reply.is_empty() or reply.side!=side:
			_words(column,T.voice(person,i,suffix),18,DIM)
		else:
			var label:=A.date(reply.week)+"    /    "+T.t("letterTitle")
			_words(column,label,17,GOLD,true)
			_words(column,T.voice(person,i,"note"+str(reply.side)),18,PAPER)
		var mounted:=T.display(week)==records
		rows.append([_button("pin",A.line("remove" if mounted else "pin"),_pin,not mounted)])
	elif not archive:
		_words(column,T.t("missed" if week+4<K.FLOW.last_turn() else "last"),18,DIM)
	info=_words(column,"",17,GOLD)
	info.hide()
	if archive:
		if tracks.size()>1:
			var nav:=_row()
			rows.append([_button("prev","‹   "+A.line("prev"),_history.bind(shown-1),false,nav),
				_button("next",A.line("next")+"   ›",_history.bind(shown+1),false,nav)])
			_text_at("%02d  /  %02d"%[shown+1,tracks.size()],672 if paired else 8,18,DIM).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	elif T.allowed(person,week):
		rows.append([_button("again",T.t("more"),_start.bind(side))])
	rows.append([_button("list",K.line("back") if archive_only else T.t("list" if archive else "next"),back)])
	_link(rows)
	items["next" if archive and tracks.size()>1 else "list"].grab_focus()


func _pin() -> void:
	if not T.pin(current.pid,current.route,week):
		info.text=K.line("error")
		info.show()
		return
	AudioManager.play("ink_move",-7)
	var mounted:=not T.display(week).is_empty()
	items.pin.text=A.line("remove" if mounted else "pin")
	info.text=T.t("framed")
	info.visible=mounted


func _start(arm: int) -> void:
	if not T.can_take(pid,route,arm,week):
		_index()
		return
	side=arm
	game=T.new(pid,week,route,arm)
	var saved:=T.read(pid,route,side,week)
	var taken: int=saved.get("week",week)
	photo=T.image(route,side,taken)
	_reset("play",taken)
	_sound(T.ROUTES[route][arm+1],taken)
	_text_at("02     /     "+T.address(route,arm),20,26,GOLD,true)
	_text_at(_action(route,side),76,19,PAPER)
	var links: Array=[]
	var span:=Vector2(654.0/game.cols,432.0/game.rows)
	for y in game.rows:
		var row: Array=[]
		for x in game.cols:
			var j:=y*game.cols+x
			var b:=_button("cell"+str(j),"",_pick.bind(j),false,stage)
			b.position=Vector2(0,153)+span*Vector2(x,y)
			b.size=span-Vector2(6,6)
			b.accessibility_name=T.t("tile")%(j+1)
			b.draw.connect(_draw_tile.bind(j,b))
			b.focus_entered.connect(_focused.bind(j))
			b.focus_exited.connect(b.queue_redraw)
			row.append(b)
		links.append(row)
	_link(links)
	_words(column,T.t("finish"),29,PAPER,true)
	var original:=_art(column,photo)
	original.custom_minimum_size.y=215
	original.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_words(column,T.t("rules"),18,DIM)
	tally=_text_at("",607,23,GOLD,true)
	info=_text_at("",657,18,PAPER)
	var controls: Array=[_button("hint","",_hint),_button("skip",T.t("skip"),_finish.bind(true)),_button("back","",back)]
	_link([[controls[0]],[controls[1]],[controls[2]]])
	for row in links:
		var last: Button=row.back()
		last.focus_neighbor_right=last.get_path_to(controls[0])
	for control in controls:
		control.focus_neighbor_left=control.get_path_to(links[0].back())
	_device()
	items.cell0.grab_focus()
	_refresh()


func _focused(j: int) -> void:
	tile_focus=j
	var target: Button=items["cell"+str(j)]
	target.queue_redraw()
	for id in ["hint","skip","back"]:
		items[id].focus_neighbor_left=items[id].get_path_to(target)


func _draw_tile(j: int,b: Button) -> void:
	if page!="play": return
	var piece:=game.tiles[j]
	var unit:=photo.region.size/Vector2(game.cols,game.rows)
	var src:=Rect2(photo.region.position+Vector2(piece%game.cols,piece/game.cols)*unit,unit)
	var rect:=Rect2(Vector2(3,3),b.size-Vector2(6,6))
	b.draw_texture_rect_region(photo.atlas,rect,src)
	if game.held==j:
		b.draw_rect(rect,Color(GOLD,.25))
		b.draw_circle(Vector2(19,19),10,Color(GOLD))
	if b.has_focus() or game.held==j:
		b.draw_rect(rect,Color(PAPER if b.has_focus() else GOLD),false,4,true)


func _device(_mode=null,_brand=null) -> void:
	if page!="play" or not items.has("hint"): return
	items.hint.text=ControllerHints.west()+"    "+T.t("assistDate" if pid!="" else "assist")
	items.back.text=ControllerHints.east()+"    "+K.line("back")
	_refresh()


func _refresh() -> void:
	for j in game.tiles.size(): items["cell"+str(j)].queue_redraw()
	tally.text=T.t("moves")%game.moves
	var record: int=T.read(pid,route,side,week).get("best",0)
	if game.helped: tally.text+="      ·      "+T.t("practice")
	elif record>0: tally.text+="      ·      "+T.t("best")%record
	info.text=ControllerHints.confirm_keys()+"    "+T.t("hold" if game.held>=0 else "puzzle")


func _pick(j: int) -> void:
	game.select(j)
	if game.done: _finish(false)
	else:
		AudioManager.play("ink_move",-11)
		_refresh()


func _hint() -> void:
	game.assist()
	if game.done: _finish(false)
	else:
		items["cell"+str(tile_focus)].grab_focus()
		_refresh()


func _finish(skip: bool) -> void:
	if page!="play": return
	if not T.allowed(pid,week):
		_index()
		return
	skipped=skip and not game.done
	var prior:=T.read(pid,route,side,week)
	if not game.commit(skipped):
		_refresh()
		info.text=K.line("error")
		return
	var row:=T.read(pid,route,side,week)
	was_best=row.best!=prior.get("best",0)
	AudioManager.play("ink_move",-7)
	_open_print(row,PrintSource.NEW if prior.is_empty() else PrintSource.REPLAY)


func back() -> void:
	match page:
		"index": closed.emit()
		"play":
			if game.held>=0:
				game.select(game.held)
				_refresh()
			else: _choose(route)
		"print":
			if archive_only: closed.emit()
			else: _index("history" if browse else "")
		_: _index()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
	elif page=="play" and ControllerHints.secondary_pressed(event):
		get_viewport().set_input_as_handled()
		_hint()
