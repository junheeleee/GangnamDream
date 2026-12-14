extends Control
## Optional excursion inside the receipt. Photo requests hand control to the
## existing camera. Each surface has just one set of focusable buttons.
signal leave
signal photo_requested(index: int)
const CITY := preload("res://systems/SeoulOuting.gd")
const PLAY := preload("res://scenes/ui/SeoulChallenge.gd")
const K := preload("res://systems/EveningKeepsakes.gd")
const INK := Color("141619")
const GOLD := "edbb51"
const CREAM := "efe4cc"
const GRAY := "ccc6b9"
var week := 0
var stamp := ""
var district := 0
var origin := -1
var mode := ""
var tier := 0
var dish := ""
var items := {}
var preview: TextureRect
var title: Label
var line: Label
var note: Label
var counter: Label
var stage: PLAY
var chart: Control
var axis := Vector2i.ZERO
var ambiance := ""
var trip_open := false
var reopen := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	if not reopen: ambiance = BGMPlayer._current_ambience_key
	ControllerHints.input_mode_changed.connect(_device)
	if reopen: _visit(district,"photo")
	else: _map()


func _exit_tree() -> void:
	if trip_open: BGMPlayer.set_ambience(ambiance)


func _reset(next: String) -> void:
	mode = next
	items.clear()
	axis = Vector2i.ZERO
	for node in get_children():
		remove_child(node)
		node.queue_free()
	var base := ColorRect.new()
	base.color = INK
	add_child(base)
	base.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if next != "map":
		var art := _art(self,CITY.BG[district])
		art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var shade := ColorRect.new()
		shade.color = Color(INK,.12 if next=="visit" else .59)
		add_child(shade)
		shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		if next=="visit" and not SaveManager.get_setting("reduce_motion",false):
			art.modulate.a = .45
			art.create_tween().tween_property(art,"modulate:a",1.0,.28)


func _art(parent: Control,id: String) -> TextureRect:
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = MOUSE_FILTER_IGNORE
	if id != "": art.texture = ImageRegistry.load_texture(ImageRegistry.get_background(id))
	parent.add_child(art)
	return art


func _anchor(c: Control, a: Vector4) -> void:
	c.anchor_left=a.x
	c.anchor_top=a.y
	c.anchor_right=a.z
	c.anchor_bottom=a.w
	c.offset_left=0
	c.offset_top=0
	c.offset_right=0
	c.offset_bottom=0


func _label(parent: Control, content: String, px := 19, color := CREAM, bold := false) -> Label:
	var label := UIStyle.make_wrap_label(content,px,"#"+color,bold)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	parent.add_child(row)
	return row


func _button(parent: Control,id: String,caption: String,action: Callable,primary := false) -> Button:
	var btn := UIStyle.make_button(caption,"#594428" if primary else "#2b2b2e",19)
	btn.name = id
	btn.custom_minimum_size.y = 51
	btn.pressed.connect(action)
	btn.gui_input.connect(func(event: InputEvent):
		if not event is InputEventMouseMotion or event.relative.is_zero_approx(): return
		if btn.is_visible_in_tree() and not btn.disabled and btn.focus_mode == FOCUS_ALL:
			btn.grab_focus())
	parent.add_child(btn)
	items[id]=btn
	return btn


func _panel() -> VBoxContainer:
	var place := CenterContainer.new()
	add_child(place)
	# The Myeongdong stall and the tower occupy the right-hand side.
	var show_stall := district == 2 and mode in ["visit","menu","shop","levels","result"]
	_anchor(place,Vector4(.005,0,.427,1) if show_stall else Vector4(.573,0,.995,1))
	var panel := PanelContainer.new()
	UIStyle.beat_panel(panel,Color(INK,.96),Vector4(26,24,26,24))
	place.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 432
	box.add_theme_constant_override("separation",12)
	panel.add_child(box)
	_label(box,stamp+"    /    "+CITY.line("free"),17,GOLD)
	return box


func _map() -> void:
	_reset("map")
	if trip_open:
		BGMPlayer.set_ambience(ambiance)
		trip_open = false
	var paper := _art(self,"trip_map")
	paper.modulate = Color(.74,.74,.74)
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	_anchor(paper,Vector4(.021,.168,.573,.847))
	chart = Control.new()
	add_child(chart)
	_anchor(chart,Vector4(.021,.168,.573,.847))
	chart.draw.connect(_draw_marks)
	var headline := _label(self,CITY.line("map"),37,CREAM,true)
	_anchor(headline,Vector4(.033,.055,.33,.145))
	var sub := _label(self,"S  E  O  U  L",17,GOLD)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_anchor(sub,Vector4(.31,.085,.565,.15))
	var foot := _label(self,CITY.line("pause"),18,GRAY)
	_anchor(foot,Vector4(.035,.887,.57,.98))
	var box := _panel()
	preview = _art(box,"")
	preview.custom_minimum_size.y = 190
	title = _label(box,"",32,CREAM,true)
	line = _label(box,"",20)
	line.custom_minimum_size.y = 68
	counter = _label(box,"",18,GOLD)
	note = _label(box,CITY.line("complete" if CITY.stamps()==4 else "collect"),17,GRAY)
	note.custom_minimum_size.y = 53
	_button(box,"travel",CITY.line("go"),_arrive,true)
	_button(box,"home",CITY.line("home"),_back)
	for i in 4:
		var pos: Vector2 = CITY.MARKS[i]
		var key: String = CITY.IDS[i]
		var pin := _button(chart,key,CITY.line(key),_visit.bind(i))
		pin.focus_entered.connect(_select.bind(i))
		_anchor(pin,Vector4(pos.x,pos.y,pos.x,pos.y))
		pin.offset_left = -92
		pin.offset_right = 92
		pin.offset_top = -69
		pin.offset_bottom = -18
	# Routes follow on-screen geography. Every marker confirms directly.
	for i in 4:
		var pin: Button = items[CITY.IDS[i]]
		var destinations: Array = [[2,2,3,3],[2,2,4,3],[0,1,1,0],[0,1,4,5]][i]
		for side in 4:
			var dest: String = (CITY.IDS+["travel","home"])[destinations[side]]
			pin.set_focus_neighbor(side,pin.get_path_to(items[dest]))
	_configure_return()
	_select(district)
	items[CITY.IDS[district]].grab_focus()


func _configure_return() -> void:
	for id in ["travel","home"]:
		var btn: Button = items[id]
		btn.focus_neighbor_left = btn.get_path_to(items[CITY.IDS[district]])


func _draw_marks() -> void:
	if origin >= 0 and origin != district:
		var a: Vector2 = CITY.MARKS[origin]*chart.size
		var b: Vector2 = CITY.MARKS[district]*chart.size
		chart.draw_dashed_line(a,b,Color(GOLD),2,9)
	for i in 4:
		var p: Vector2 = CITY.MARKS[i]*chart.size
		var active := district == i
		var ink := Color(GOLD if active else CREAM)
		chart.draw_line(p-Vector2(0,18),p,ink,2)
		chart.draw_circle(p,14,INK)
		chart.draw_circle(p,12,ink,false,2,true)
		if CITY.rank_count(i)>0:
			chart.draw_polyline(PackedVector2Array([p+Vector2(-6,0),p+Vector2(-2,5),p+Vector2(6,-5)]),ink,3,true)
		else: chart.draw_circle(p,5,ink)


func _select(i: int) -> void:
	district = i
	var key: String = CITY.IDS[i]
	title.text = "%02d   %s" % [i+1,CITY.line(key)]
	line.text = CITY.line(key+"Intro")
	counter.text = CITY.line("stamp")+"    %d / 4       ·       %s   %d / 3" % [CITY.stamps(),CITY.line("stage"),CITY.rank_count(i)]
	preview.texture = ImageRegistry.load_texture(ImageRegistry.get_background(CITY.BG[i]))
	for j in 4:
		var marker: Button = items[CITY.IDS[j]]
		marker.text = ("✓  " if CITY.rank_count(j)>0 else "")+CITY.line(CITY.IDS[j])
		marker.add_theme_color_override("font_color",Color(GOLD if i==j else CREAM))
	_configure_return()
	chart.queue_redraw()


func _arrive() -> void:
	_visit(district)


func _visit(i: int,focus := "play") -> void:
	origin = i
	district = i
	trip_open = true
	BGMPlayer.set_ambience(CITY.SOUNDS[i])
	_reset("visit")
	var key: String = CITY.IDS[i]
	var box := _panel()
	_label(box,CITY.line(key),34,CREAM,true)
	var returned := CITY.visits(i,week-1) > 0
	var detail := key+("Return" if returned else ("Master" if CITY.rank_count(i) == 3 else "First"))
	var paid := CITY.bought(i,week)
	if paid: detail = (CITY.meal(week) if i == CITY.MARKET else key)+"Bought"
	_label(box,CITY.line(detail),20)
	_label(box,CITY.line("cash")+"     "+LocaleManager.format_whole_won(roundi(GameState.get_available_cash())),18,GOLD)
	var passed := CITY.rank_count(i)
	var activity := CITY.line(key+"Game")
	if i == CITY.MARKET: activity += "   ·   "+CITY.line("marketFree")
	_button(box,"play",activity+"     %d / 3" % passed,_levels,true)
	_button(box,"photo",CITY.line("photo"),_photo)
	var price := LocaleManager.format_whole_won(CITY.PRICES[i])
	if i == CITY.MARKET:
		var caption := CITY.line(CITY.meal(week)+"Treat")+"    ✓" if paid else CITY.line("marketOrder")+"    "+price
		_button(box,"shop",caption,_menu)
	else:
		_button(box,"shop",CITY.line(key+"Treat")+"    "+("✓" if paid else price),_shop)
	_button(box,"view",CITY.line("view"),_view)
	_button(box,"back",CITY.line("map"),_map)
	items[focus].grab_focus()


func _photo() -> void:
	photo_requested.emit(district)


func _view() -> void:
	_reset("view")
	var row := _row(self)
	_anchor(row,Vector4(.034,.889,.33,.96))
	_button(row,"return",CITY.line(CITY.IDS[district])+"   ·   "+K.line("back"),_back)
	items["return"].grab_focus()


func _menu(focus := "") -> void:
	dish = CITY.meal(week)
	if not dish.is_empty():
		_shop()
		return
	_reset("menu")
	var box := _panel()
	_label(box,CITY.line("marketOrder"),28,CREAM,true)
	_label(box,CITY.line("marketMenu"),22)
	_label(box,CITY.line("cash")+"    "+LocaleManager.format_whole_won(roundi(GameState.get_available_cash())),18,GOLD)
	for id in CITY.DISHES:
		_button(box,id,CITY.line(id+"Treat")+"    "+LocaleManager.format_whole_won(CITY.PRICES[district]),_select_dish.bind(id))
	_button(box,"back",K.line("back"),_back)
	items[focus if focus in CITY.DISHES else CITY.DISHES[0]].grab_focus()


func _select_dish(id: String) -> void:
	if district != CITY.MARKET or id not in CITY.DISHES: return
	dish = id
	_shop()


func _shop() -> void:
	var key: String = CITY.IDS[district]
	if district == CITY.MARKET:
		if CITY.bought(district,week): dish = CITY.meal(week)
		if dish not in CITY.DISHES:
			_menu()
			return
		key = dish
	_reset("shop")
	var box := _panel()
	var amount: int = CITY.PRICES[district]
	var cash := roundi(GameState.get_available_cash())
	_label(box,CITY.line(key+"Treat"),28,CREAM,true)
	if CITY.bought(district,week):
		_label(box,CITY.line(key+"Bought"),20)
		_label(box,CITY.line("paid")+"    "+LocaleManager.format_whole_won(amount),18,GOLD)
		_label(box,CITY.line("cash")+"    "+LocaleManager.format_whole_won(cash),18)
	else:
		_label(box,CITY.line(key+"Offer"),20)
		_label(box,CITY.line("cash")+"    "+LocaleManager.format_whole_won(cash),18)
		_label(box,CITY.line("cost")+"    −"+LocaleManager.format_whole_won(amount),20)
		var possible := K.can_spend(week) and cash >= amount
		if possible:
			_label(box,K.line("after")+"    "+LocaleManager.format_whole_won(cash-amount),23,GOLD,true)
		note = _label(box,CITY.line("bill") if possible else (K.line("short") if cash < amount else CITY.line("closed")),18,GRAY)
		if possible: _button(box,"pay",CITY.line("marketAsk" if district == CITY.MARKET else "pay"),_pay,true)
	_button(box,"back",K.line("back"),_back)
	items.back.grab_focus()


func _pay() -> void:
	if CITY.purchase(district,week,dish if district == CITY.MARKET else ""):
		AudioManager.play("buy",-6)
		_shop()
	else: note.text = K.line("error")


func _levels() -> void:
	_reset("levels")
	var box := _panel()
	var key: String = CITY.IDS[district]
	_label(box,CITY.line(key+"Game"),29,CREAM,true)
	_label(box,CITY.line(key+"Help"),20)
	_label(box,CITY.line("rules"),18,GOLD)
	var passed := CITY.rank_count(district)
	for i in 3:
		var best := CITY.best(district,i)
		var prefix := "%d%s" % [i+1,CITY.line("stage")] if LocaleManager.language=="ko" else "%s %d" % [CITY.line("stage"),i+1]
		var caption := prefix+"    ·    "+(CITY.line("locked") if i>passed else CITY.line("best")+"  "+str(best))
		var btn := _button(box,"level"+str(i),caption,_challenge.bind(i))
		btn.disabled = i>passed
	_button(box,"back",K.line("back"),_back)
	items["level"+str(mini(passed,2))].grab_focus()


func _challenge(level: int) -> void:
	tier = level
	_reset("challenge")
	var key: String = CITY.IDS[district]
	var box := _panel()
	_label(box,CITY.line(key+"Game")+"    /    "+str(level+1),27,CREAM,true)
	_label(box,CITY.line(key+"Help"),19)
	counter = _label(box,"",21,GOLD,true)
	stage = PLAY.new()
	add_child(stage)
	_anchor(stage,Vector4(.032,.193,.55,.77))
	stage.setup(district,tier)
	stage.changed.connect(_scoreboard)
	stage.scored.connect(_result)
	note = _label(box,"",17,GRAY)
	_button(box,"start",CITY.line("start"),_start,true)
	var keys := _row(box)
	keys.name = "Keys"
	_button(keys,"left","←",_move.bind(Vector2i.LEFT))
	_button(keys,"mark",CITY.line(key+"Act"),_submit,true)
	_button(keys,"right","→",_move.bind(Vector2i.RIGHT))
	_button(box,"help","",_assist)
	_button(box,"back","",_back)
	_scoreboard()
	_device(null,null)
	items.start.grab_focus()


func _start() -> void:
	if stage.started: return
	stage.start()
	for btn: Button in items.values(): btn.focus_mode = FOCUS_CLICK
	# Active board owns directions. Keep focus on one action. B/Esc and X
	# are available without moving the cursor off a timed activity.
	var primary: Button = items["mark" if district != 0 else "right"]
	primary.focus_mode = FOCUS_ALL
	primary.grab_focus()


func _scoreboard() -> void:
	var active := stage.started
	items.start.visible = not active
	items.left.get_parent().visible = active
	items.mark.visible = district != 0
	items.left.visible = district != 1
	items.right.visible = district != 1
	items.help.visible = active and district >= 2
	note.text = CITY.line("hints" if district>=2 else "rules")
	counter.text = CITY.line("moves")+"   "+str(stage.step) if district==3 else "%02d / %02d      ·      %s    %d" % [stage.step,stage.total,CITY.line("score"),roundi(stage.points/float(maxi(1,stage.step)))]
	if district != 3 and stage.step > 0:
		counter.text += "     (+%d)" % stage.previous


func _device(_mode,_brand) -> void:
	if mode != "challenge": return
	items.help.text = ControllerHints.west()+"   "+CITY.line("hint")
	items.back.text = ControllerHints.east()+"   "+K.line("back")
	items.mark.text = ControllerHints.confirm_keys()+"   "+CITY.line(CITY.IDS[district]+"Act")


func _move(direction: Vector2i) -> void:
	stage.move(direction)


func _submit() -> void:
	stage.confirm()


func _assist() -> void:
	stage.assist()


func _result(points: int) -> void:
	var before := CITY.stamps()
	var old := CITY.best(district,tier)
	var ok := CITY.record(district,tier,points)
	_reset("result")
	var box := _panel()
	var win := points >= CITY.STAMP
	_label(box,CITY.line(CITY.IDS[district]+"Game"),29,CREAM,true)
	_label(box,"%d / 100" % points,38,GOLD,true)
	_label(box,CITY.line("best")+"   "+str(CITY.best(district,tier)),20)
	var feedback := "win" if win else "miss"
	if ok and win:
		AudioManager.play("success",-8)
		if tier == 0 and old < CITY.STAMP: feedback = "earned"
		if before < 4 and CITY.stamps() == 4: feedback = "complete"
		if tier == 2: _label(box,CITY.line(CITY.IDS[district]+"Master"),19)
	_label(box,CITY.line(feedback) if ok else K.line("error"),19)
	if win and tier<2 and ok: _button(box,"next",CITY.line("next"),_challenge.bind(tier+1),true)
	_button(box,"again",CITY.line("again"),_challenge.bind(tier))
	_button(box,"visit",CITY.line(CITY.IDS[district]),_back)
	_button(box,"map",CITY.line("map"),_map)
	items.visit.grab_focus()


func _back() -> void:
	match mode:
		"map": leave.emit()
		"visit": _map()
		"menu": _visit(district,"shop")
		"shop":
			if district == CITY.MARKET and not CITY.bought(district,week): _menu(dish)
			else: _visit(district,"shop")
		"view": _visit(district,"view")
		"challenge": _levels()
		_: _visit(district)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if mode!="challenge" or not stage.active: return
	if event is InputEventKey and event.echo:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion:
		if event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]: return
		var dir := Vector2i.ZERO
		var x: bool = event.axis==JOY_AXIS_LEFT_X
		var strength: float = event.axis_value
		if absf(strength) < .35:
			if x: axis.x=0
			else: axis.y=0
		elif absf(strength) > .65:
			if x and axis.x==0: dir.x=signi(roundi(strength))
			if not x and axis.y==0: dir.y=signi(roundi(strength))
			axis += dir
			_move(dir)
	elif event.is_action_pressed("ui_accept"):
		_submit()
	elif ControllerHints.secondary_pressed(event):
		_assist()
	else:
		for n in 4:
			if event.is_action_pressed(["ui_left","ui_up","ui_right","ui_down"][n]):
				_move([Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN][n])
				get_viewport().set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()
