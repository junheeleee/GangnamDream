extends Control
## One physical play surface and one input owner, including while a pattern plays.
signal closed
const DATE_VIEW:=preload("res://scenes/ui/SeoulDateView.gd")
const PLAY:=preload("res://systems/SeoulFairPlay.gd")
const ART:=preload("res://scenes/ui/SeoulFairArt.gd")
const CITY:=PLAY.CITY
const K:=CITY.K
const B:=ART.B
const GOLD:="#edbb51"
const TEXT:="#e9dfc6"
const DIM:="#c9c1b2"
var district: int
var week: int
var stamp: String
var page:=""
var game: PLAY
var paper: ART
var buttons: Dictionary={}
var column: VBoxContainer
var tip: Label
var state: Label
var legend: Label
var extra: Label
var axis:=Vector2i.ZERO
var pin:=-1
var case_only:=false
var before:=0
var old_rank:=0
var elapsed:=0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	ControllerHints.input_mode_changed.connect(_device)
	if case_only: _case()
	else: _lobby()


func _label(text: String,px:=19,color:=TEXT,bold:=false) -> Label:
	var label:=UIStyle.make_wrap_label(text,px,color,bold)
	column.add_child(label)
	return label


func _button(id: String,text: String,action: Callable,primary:=false) -> Button:
	var b:=UIStyle.make_button(text,"#55422a" if primary else "#2a2a2c",18)
	column.add_child(b)
	b.custom_minimum_size.y=49
	b.pressed.connect(action)
	if page in ["play","case"]: b.focus_mode=FOCUS_NONE
	else:
		b.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseMotion and not event.relative.is_zero_approx() and b.is_visible_in_tree(): b.grab_focus())
	if primary:
		var standard:=UIStyle.btn_style("#2a2a2c")
		var active:=b.get_theme_stylebox("normal")
		b.focus_entered.connect(func(): UIStyle.override_stylebox(b,"normal",active))
		b.focus_exited.connect(func(): UIStyle.override_stylebox(b,"normal",standard))
	buttons[id]=b
	return b


func _build(next: String) -> void:
	page=next
	set_process(false)
	axis=Vector2i.ZERO
	for child in get_children():
		remove_child(child)
		child.queue_free()
	buttons.clear()
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	center.anchor_left=.527
	center.anchor_right=.992
	center.mouse_filter=MOUSE_FILTER_IGNORE
	var panel:=PanelContainer.new()
	UIStyle.beat_panel(panel,Color(B.INK,.965),Vector4(28,24,28,24))
	center.add_child(panel)
	column=VBoxContainer.new()
	column.custom_minimum_size.x=464
	UIStyle.override_constant(column,"separation",12)
	panel.add_child(column)
	var heading:=CITY.line(CITY.IDS[district])+"   /   "+PLAY.t(PLAY.SEASONS[PLAY.season(week)])
	_label(stamp+"     ·     "+heading if page!="case" else PLAY.t("collection"),17,GOLD)
	paper=ART.new()
	paper.game=game
	paper.display_all=page in ["case","end"]
	paper.size=Vector2(560,560)
	paper.position=Vector2(69,91)
	add_child(paper)
	if page in ["play","case"]:
		paper.gui_input.connect(_point)
		paper.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	var strip:=PanelContainer.new()
	UIStyle.beat_panel(strip,Color(B.INK,.92),Vector4(12,9,12,9))
	strip.position=Vector2(69,662)
	strip.custom_minimum_size=Vector2(560,59)
	add_child(strip)
	legend=UIStyle.make_wrap_label("",18,TEXT)
	legend.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	strip.add_child(legend)


func _name(id: int) -> String:
	return PLAY.t(PLAY.SEASONS[id%4])+"   ·   "+CITY.line(CITY.IDS[id/4])


func _lobby(focus: String="start") -> void:
	game=PLAY.new(district,week)
	_build("lobby")
	var key: String=PLAY.GAMES[district]
	var first:=PLAY.first(district,week)
	var guest:=PLAY.guest(district,week)
	var open:=PLAY.invited(district,week)
	_label(PLAY.t(key),31,TEXT,true)
	var message: String="Guest" if guest else ("Return" if first and first<week else "Intro")
	_label(PLAY.t(key+message),21)
	_label(PLAY.t(key+"Rule"),18,DIM)
	_label(PLAY.t("gold" if open else "later"),17,GOLD)
	_button("start",PLAY.t("start"),_play.bind(false),true)
	if open: _button("expert",PLAY.t("expert"),_play.bind(true))
	var pid:=K.partner(week)
	if pid!="": _button("date",CITY.M.line(pid+"Invite")+"    ·    "+DATE_VIEW.MODEL.t(pid),_date.bind(pid))
	_button("pins",PLAY.t("case")+"     %d / 16"%PLAY.total(),_case)
	_button("back",K.line("back"),_back)
	legend.text=PLAY.t("visiting" if guest else "offer")
	buttons[focus if buttons.has(focus) else "start"].grab_focus()


func _date(pid: String) -> void:
	if page!="lobby" or not DATE_VIEW.MODEL.present(pid,week): return
	page="date"
	for child in get_children():
		remove_child(child)
		child.queue_free()
	buttons.clear()
	var date:=DATE_VIEW.new()
	date.pid=pid
	date.district=district
	date.week=week
	date.stamp=stamp
	date.closed.connect(_lobby.bind("date"))
	add_child(date)


func _play(expert: bool,used: bool=false) -> void:
	if not K.open_receipt(week) or (expert and not PLAY.invited(district,week)): return
	game=PLAY.new(district,week,expert)
	game.helped=used
	before=game.best()
	old_rank=PLAY.rank(game.pin_id())
	_build("play")
	_label(PLAY.t(PLAY.GAMES[district])+("   ·   "+PLAY.t("hard") if expert else ""),28,TEXT,true)
	_label(PLAY.t(PLAY.GAMES[district]+"Rule"),20)
	state=_label("",20,GOLD,true)
	tip=_label("",18,TEXT)
	tip.custom_minimum_size.y=58
	extra=_label("",17,DIM)
	_button("hint","",_hint)
	_button("reset","",_restart)
	_button("back","",_back)
	if district==3: _sample()
	_device(null,null)


func _restart() -> void:
	_play(game.hard,game.helped)


func _device(_mode,_brand) -> void:
	if page=="play":
		buttons.hint.text=ControllerHints.west()+"    "+PLAY.t("replay" if district==3 else "hint")
		buttons.reset.text=ControllerHints.north()+"    "+PLAY.LOCAL.line("reset")
		buttons.back.text=ControllerHints.east()+"    "+K.line("back")
		_refresh()
	if page=="case": _show_pin()


func _sample() -> void:
	elapsed=0
	paper.sample=true
	if SaveManager.get_setting("reduce_motion",false):
		paper.pulse=-1
	else:
		paper.pulse=game.targets[0]
		set_process(true)


func _process(delta: float) -> void:
	elapsed+=delta
	var step:=int(elapsed/.82)
	if step>=game.targets.size():
		paper.sample=false
		paper.pulse=-1
		set_process(false)
		_refresh()
	else:
		paper.pulse=game.targets[step] if fmod(elapsed,.82)<.64 else -2
		paper.queue_redraw()


func _hint() -> void:
	if page!="play": return
	if district==3:
		if paper.sample: return
		game.helped=true
		game.progress=0
		game.status=""
		_sample()
	else: game.hint()
	_refresh()


func _refresh() -> void:
	var metric:=PLAY.t("moves")%game.count
	if district!=1: metric+="     ·     %d / %d"%[game.progress,game.targets.size()]
	if before: metric+="     ·     "+PLAY.t("best")%before
	state.text=metric
	extra.text=PLAY.t("practice" if game.helped else "score")
	var key: String=PLAY.GAMES[district]
	var text:=PLAY.t(key+"Tip")
	if district==1 and game.source>=0: text=PLAY.t("pour")%(game.source+1)
	if district==2:
		var stop: String=["stall","cards","station"][game.progress if game.hard or not game.progress else 2]
		text=PLAY.t("next")%[game.progress+1,PLAY.t(stop)]
	if paper.sample: text=PLAY.t("watch")
	tip.text=PLAY.t(game.status) if game.status!="" else text
	legend.text=ControllerHints.confirm_keys()+"    "+PLAY.t(key+"Act")
	if paper.sample:
		legend.text=PLAY.t("watch") if is_processing() else ControllerHints.confirm_keys()+"    "+PLAY.t("ready")
	paper.queue_redraw()


func _finish() -> void:
	var ok:=game.commit()
	_build("end")
	pin=game.pin_id()
	paper.pin=pin
	legend.text=PLAY.t("case")+"     %d / 16"%PLAY.total()
	if not ok:
		_label(K.line("error"),20)
		_button("save",K.line("save"),_finish,true)
		_button("back",K.line("back"),_back)
		buttons.save.grab_focus()
		return
	AudioManager.play("document_stamp",-7)
	_label(PLAY.t("earned" if PLAY.rank(pin)>old_rank else "done"),29,TEXT,true)
	_label(PLAY.t(PLAY.GAMES[district]+"End"),21)
	var rank:=PLAY.t("hard") if game.hard else PLAY.t("normal")
	_label(rank+"    ·    "+PLAY.t("moves")%game.count,19,GOLD)
	if game.helped: _label(PLAY.t("practice"),17,DIM)
	elif before==0 or before>game.count: _label(PLAY.t("new"),18,GOLD)
	else: _label(PLAY.t("best")%before,18,DIM)
	_button("pins",PLAY.t("case"),_case,true)
	_button("retry",PLAY.LOCAL.line("retry"),_play.bind(game.hard))
	_button("back",K.line("back"),_back)
	buttons.pins.grab_focus()


func _case() -> void:
	pin=game.pin_id() if not case_only else PLAY.selected()
	if pin<0: pin=district*4+PLAY.season(week)
	_build("case")
	_label(PLAY.t("case")+"    %d / 16"%PLAY.total(),29,TEXT,true)
	state=_label("",22,GOLD)
	tip=_label("",19)
	tip.custom_minimum_size.y=80
	extra=_label("",17,GOLD)
	_label(PLAY.t("keep"),17,DIM)
	var pin_action:=_button("wear","",_wear)
	UIStyle.override_color(pin_action,"font_disabled_color",Color(DIM))
	UIStyle.override_stylebox(pin_action,"disabled",UIStyle.beat_surface(Color(B.INK,.8),Vector4(9,6,9,6)))
	_button("back",ControllerHints.east()+"    "+K.line("back"),_back)
	_show_pin()


func _show_pin() -> void:
	paper.pin=pin
	var unlocked:=PLAY.rank(pin)>0
	state.text=_name(pin)
	extra.visible=pin%4==PLAY.season(week)
	if extra.visible:
		var scores: Array[String]=[]
		for expert in [false,true]:
			var key:=PLAY.record_key(pin/4,week,expert)
			var best:=PLAY.record(key)
			scores.append(PLAY.t("hard" if expert else "normal")+"  "+(PLAY.t("best")%best if best>0 else "—"))
		extra.text=stamp+"     /     "+"     ·     ".join(scores)
	tip.text=PLAY.t(PLAY.GAMES[pin/4])+"\n"+PLAY.t(["lock","silver","gilt"][PLAY.rank(pin)])
	buttons.wear.disabled=not unlocked
	buttons.wear.text=ControllerHints.confirm_keys()+"    "+PLAY.t("remove" if PLAY.selected()==pin else "wear")
	buttons.back.text=ControllerHints.east()+"    "+K.line("back")
	legend.text=PLAY.t("browse")
	paper.queue_redraw()


func _wear() -> void:
	if not PLAY.rank(pin): return
	if PLAY.wear(-1 if PLAY.selected()==pin else pin,week):
		_show_pin()
		legend.text=PLAY.t("pinned" if PLAY.selected()==pin else "removed")
	else: tip.text=K.line("error")


func _back() -> void:
	match page:
		"lobby": closed.emit()
		"case":
			if case_only: closed.emit()
			else: _lobby("pins")
		_: _lobby("expert" if game.hard else "start")


func _confirm(n: int) -> void:
	if page=="case":
		if n==pin: _wear()
		else:
			pin=n
			_show_pin()
		return
	if page!="play": return
	if paper.sample:
		if not is_processing():
			paper.sample=false
			_refresh()
		return
	var prior:=game.progress
	var from:=game.jars.duplicate()
	var accepted:=game.choose(n)
	if accepted:
		AudioManager.play("click",-10)
		if not game.won: paper.animate_move(prior,from)
	if game.won: _finish()
	else: _refresh()


func _point(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	var cell:=paper.hit(event.position)
	if cell<0: return
	if event is InputEventMouseMotion:
		if event.relative.is_zero_approx(): return
		if page=="case" and pin!=cell:
			pin=cell
			_show_pin()
		elif page=="play" and game.cursor!=cell:
			game.cursor=cell
			paper.queue_redraw()
	elif event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		paper.accept_event()
		_confirm(cell)


func _move(delta: Vector2i) -> void:
	if page=="case":
		pin=clampi(pin%4+delta.x,0,3)+4*clampi(pin/4+delta.y,0,3)
		_show_pin()
	else:
		game.move(delta)
		paper.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or page=="date": return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if page not in ["play","case"]: return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_confirm(pin if page=="case" else game.cursor)
		return
	if page=="play" and ControllerHints.secondary_pressed(event): _hint()
	elif page=="play" and ControllerHints.details_pressed(event): _restart()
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
				_move(PLAY.DELTA[i])
				get_viewport().set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()
