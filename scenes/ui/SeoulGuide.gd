extends Control
## Optional excursion inside the receipt. Photo requests hand control to the
## existing camera. Each surface has just one set of focusable buttons.
signal leave
signal snapshot(id: String, pid: String, pick: String)
signal photo_requested(index: int)
const LOCALS := preload("res://systems/SeoulLocals.gd")
const ALLEY := preload("res://scenes/ui/SeoulAlley.gd")
var notebook: ALLEY
const TRAIL_VIEW := preload("res://scenes/ui/SeoulTrailView.gd")
var trails: TRAIL_VIEW
const FAIR := preload("res://scenes/ui/SeoulFair.gd")
const WEATHER := preload("res://scenes/ui/SeoulWeather.gd")
var festival: FAIR
var date_view: FAIR.DATE_VIEW
const DAY := FAIR.PLAY
const ALBUM := preload("res://systems/SeoulAlbum.gd")
var room_season := ""
const CITY := preload("res://systems/SeoulOuting.gd")
const M := CITY.M
const R := CITY.R
const PLAY := preload("res://scenes/ui/SeoulChallenge.gd")
const K := preload("res://systems/EveningKeepsakes.gd")
const F := K.F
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
var garment := ""
var mannequin: Control
var outing := ""
var together := ""
var invitation := 0
var recipe := ""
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
	if not reopen:
		ambiance = BGMPlayer._current_ambience_key
		room_season = BGMPlayer._current_season_key
	ControllerHints.input_mode_changed.connect(_device)
	if reopen: _visit(district,"photo")
	else: _map()


func _exit_tree() -> void:
	_end_trip()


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
	if next not in ["map","list","outing","locals","trails"]:
		var art := _art(self,CITY.BG[district])
		art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var shade := ColorRect.new()
		shade.color = Color(INK,.12 if next=="visit" else .59)
		add_child(shade)
		shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		if next in ["visit","view","fair","date"]: WEATHER.install(self,week)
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
	UIStyle.override_constant(row,"separation",10)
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
	UIStyle.override_constant(box,"separation",12)
	panel.add_child(box)
	_label(box,stamp+"    /    "+CITY.line("free"),17,GOLD)
	return box


func _end_trip() -> void:
	if trip_open:
		BGMPlayer.set_ambience(ambiance)
		BGMPlayer.set_season_ambience(room_season)
		trip_open = false


func _map() -> void:
	_reset("map")
	_end_trip()
	var paper := _art(self,"trip_map")
	paper.modulate = Color(.74,.74,.74)
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	_anchor(paper,Vector4(.021,.168,.573,.847))
	chart = Control.new()
	add_child(chart)
	_anchor(chart,Vector4(.021,.168,.573,.847))
	chart.draw.connect(_draw_marks)
	var headline := _label(self,CITY.line("map"),37,CREAM,true)
	_anchor(headline,Vector4(.033,.055,.232,.145))
	var pins:=_button(self,"pins",DAY.t("case")+"    %d / 16"%DAY.total(),_pin_case)
	UIStyle.override_font_size(pins,"font_size",17)
	_anchor(pins,Vector4(.398,.058,.573,.122))
	var trails_key:=_button(self,"trails",TRAIL_VIEW.T.t("title"),_on_trails,true)
	UIStyle.override_font_size(trails_key,"font_size",18)
	_anchor(trails_key,Vector4(.235,.058,.39,.122))
	trails_key.focus_neighbor_right=trails_key.get_path_to(pins)
	var foot := _label(self,DAY.t("find"),17,GRAY)
	_anchor(foot,Vector4(.035,.887,.57,.98))
	var box := _panel()
	preview = _art(box,"")
	UIStyle.override_constant(box,"separation",9)
	preview.custom_minimum_size.y = 153
	title = _label(box,"",32,CREAM,true)
	line = _label(box,"",20)
	line.custom_minimum_size.y = 68
	counter = _label(box,"",18,GOLD)
	note = _label(box,CITY.line("complete" if CITY.stamps()==4 else "collect"),17,GRAY)
	note.custom_minimum_size.y = 53
	_button(box,"travel",CITY.line("go"),_arrive)
	_button(box,"more",M.line("more")+"    %d / 8" % M.unlocked(week),_list)
	_button(box,"home",CITY.line("home"),_back)
	for id in ["travel","more","home"]:
		var idx := ["travel","more","home"].find(id)
		var btn: Button = items[id]
		btn.focus_neighbor_top = btn.get_path_to(items[["travel","travel","more"][idx]])
		btn.focus_neighbor_bottom = btn.get_path_to(items[["more","home","home"][idx]])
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
			if side==SIDE_TOP and i in [1,2]: dest="pins"
			pin.set_focus_neighbor(side,pin.get_path_to(items[dest]))
	pins.focus_neighbor_left=pins.get_path_to(trails_key)
	trails_key.focus_neighbor_bottom=trails_key.get_path_to(items.market)
	trails_key.focus_neighbor_left=trails_key.get_path_to(items.market)
	pins.focus_neighbor_right=pins.get_path_to(items.travel)
	_configure_return()
	_select(district)
	items[CITY.IDS[district]].grab_focus()


func _configure_return() -> void:
	items.pins.focus_neighbor_bottom=items.pins.get_path_to(items[CITY.IDS[district]])
	for id in ["travel","more","home"]:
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
	var fair_title:=DAY.t(DAY.GAMES[i])
	var lead:=DAY.t("guest" if DAY.guest(i,week) else DAY.SEASONS[DAY.season(week)])
	note.text=lead+"    ·    "+fair_title+"\n"+CITY.line("complete" if CITY.stamps()==4 else "collect")
	counter.text = CITY.line("stamp")+"    %d / 4       ·       %s   %d / 3" % [CITY.stamps(),CITY.line("stage"),CITY.rank_count(i)]
	preview.texture = ImageRegistry.load_texture(ImageRegistry.get_background(CITY.BG[i]))
	for j in 4:
		var marker: Button = items[CITY.IDS[j]]
		marker.text = ("✓  " if CITY.rank_count(j)>0 else "")+CITY.line(CITY.IDS[j])
		UIStyle.override_color(marker,"font_color",Color(GOLD if i==j else CREAM))
	_configure_return()
	chart.queue_redraw()


func _arrive() -> void:
	_visit(district)


func _visit(i: int,focus := "play") -> void:
	origin = i
	district = i
	trip_open = true
	BGMPlayer.set_ambience(CITY.SOUNDS[i])
	BGMPlayer.set_season_ambience("rain" if DAY.season(week)==1 else ALBUM.season_sound(week))
	_reset("visit")
	var key: String = CITY.IDS[i]
	var box := _panel()
	_label(box,CITY.line(key),34,CREAM,true)
	UIStyle.override_constant(box,"separation",9)
	var saved := CITY.walked(key,week) or CITY.remember(key,week)
	var paid := CITY.bought(i,week)
	_label(box,CITY.arrival(i,week),20)
	if not saved and K.open_receipt(week): _label(box,K.line("error"),17,GOLD)
	_label(box,CITY.line("cash")+"     "+LocaleManager.format_whole_won(roundi(GameState.get_available_cash())),18,GOLD)
	var passed := CITY.rank_count(i)
	var activity := CITY.line(key+"Game")
	if i == CITY.MARKET: activity += "   ·   "+CITY.line("marketFree")
	_button(box,"play",activity+"     %d / 3" % passed,_levels)
	_button(box,"photo",CITY.line("photo"),_photo)
	var price := LocaleManager.format_whole_won(CITY.PRICES[i])
	if i == CITY.MARKET:
		var caption := CITY.line(CITY.meal(week)+"Treat")+"    ✓" if paid else CITY.line("marketOrder")+"    "+price
		_button(box,"shop",caption,_menu)
	else:
		_button(box,"shop",CITY.line(key+"Treat")+"    "+("✓" if paid else price),_shop)
	var id := M.local_card(i,week)
	_button(box,"walk",("✓  " if id in K.album() else "")+M.line(id)+"   ·   "+CITY.line("marketFree"),_out.bind(id))
	if i in [1,2,3]: _button(box,"boutique",F.line("shop"+str(i)),_boutique)
	_people(box,i)
	var footer:=_row(box)
	_button(footer,"view",CITY.line("view"),_view)
	_button(footer,"back",CITY.line("map"),_map)
	if K.open_receipt(week): _invite_fair(i)
	items[focus if items.has(focus) else "play"].grab_focus()


func _boutique(focus := "") -> void:
	if district not in [1,2,3]: return
	_reset("boutique")
	var box := _panel()
	_label(box,F.line("shop"+str(district)),30,CREAM,true)
	_label(box,CITY.line("cash")+"    "+LocaleManager.format_whole_won(roundi(GameState.get_available_cash())),19,GOLD)
	var pid := CITY.companion(week)
	var stock := F.for_sale(district,pid)
	for id in stock:
		var nameplate := _garment(id)
		if id in F.GIFTS:
			_label(box,K.line(pid)+"    ·    "+F.line("gift"),17,GOLD)
		var cost := F.line("owned") if K.purchased(id) else LocaleManager.format_whole_won(K.cost(id))
		var button := _button(box,id,nameplate+"    "+cost,_fit.bind(id))
		button.add_theme_font_size_override("font_size",17)
		button.focus_entered.connect(_model.bind(id))
	_label(box,F.line("ward"),17,GRAY)
	_button(box,"returnShop",K.line("back"),_back)
	items[focus if focus in stock else stock[0]].grab_focus()


func _garment(id: String) -> String:
	return K.line(id) if id in F.GIFTS else F.name_of(id)


func _model(id: String) -> void:
	if is_instance_valid(mannequin) and mannequin.get_parent()==self:
		remove_child(mannequin)
		mannequin.queue_free()
	if id in F.GIFTS:
		var partner := _art(self,"")
		partner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		partner.texture = ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(id,week))
		mannequin = partner
	else:
		var player := preload("res://scenes/ui/EveningPortrait.gd").new()
		add_child(player)
		player.show_look(week,id,K.outfit()[1])
		mannequin = player
	_anchor(mannequin,Vector4(.02,0,.53,1))


func _fit(id: String, bought_now := false) -> void:
	if id not in F.for_sale(district,CITY.companion(week)):
		_boutique()
		return
	garment = id
	_reset("fitting")
	_model(id)
	var box := _panel()
	_label(box,F.line("shop"+str(district)),19,GOLD)
	_label(box,_garment(id),27,CREAM,true)
	var cash := roundi(GameState.get_available_cash())
	var price := K.cost(id)
	var owned := K.purchased(id)
	var can_buy := K.can_spend(week)
	if not owned: _label(box,F.line("cost")+"    "+LocaleManager.format_whole_won(price),22,GOLD,true)
	_label(box,K.line("available")+"    "+LocaleManager.format_whole_won(cash),19)
	if owned:
		note = _label(box,F.line("saved" if bought_now else "owned"),20,GOLD)
	else:
		if can_buy and cash >= price:
			_label(box,K.line("after")+"    "+LocaleManager.format_whole_won(cash-price),22,CREAM,true)
		note = _label(box,F.line("info") if can_buy else F.line("closed"),18,GRAY)
		if can_buy and cash < price: _label(box,K.line("short"),18,GOLD)
	_button(box,"decline",K.line("back"),_back)
	if owned:
		var worn: bool = K.selected(CITY.companion(week))==id if id in F.GIFTS else K.outfit()[0]==id
		_button(box,"equip",K.line("worn") if worn else F.line("wear"),_put_on,true).disabled = worn
	else:
		_button(box,"purchase",F.line("buy"),_purchase,true).disabled = not can_buy or cash < price
	items.decline.grab_focus()


func _purchase() -> void:
	if mode != "fitting" or not K.shop(district,garment,week):
		note.text = K.line("error")
		return
	_fit(garment,true)


func _put_on() -> void:
	if mode != "fitting" or garment not in F.for_sale(district,CITY.companion(week)): return
	var ok := K.choose(CITY.companion(week),garment) if garment in F.GIFTS else K.dress(garment,K.outfit()[1])
	if ok: _fit(garment)
	else: note.text = K.line("error")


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
	recipe = ""
	if district == 0 and not CITY.bought(0,week):
		_reset("kitchen")
		_postcard("noodle")
		var box := _panel()
		_label(box,CITY.line("riverTreat"),30,CREAM,true)
		_label(box,M.line("noodleAsk"),20)
		_label(box,CITY.line("cash")+"    "+LocaleManager.format_whole_won(roundi(GameState.get_available_cash())),18,GOLD)
		var first := "a"
		var saved := []
		for texture in ALBUM.SIDES:
			if not ALBUM.read(ALBUM.key("noodle","",texture),week).is_empty(): saved.append(texture)
		if saved.size()==1:
			first="b" if saved[0]=="a" else "a"
			_label(box,ALBUM.line("found"),18,GOLD)
		for texture in ALBUM.SIDES:
			var caption := ("✓  " if texture in saved else "") + M.line("noodle"+texture)
			_button(box,texture,caption,_cook.bind(texture))
		_button(box,"back",K.line("back"),_back)
		items[first].grab_focus()
		return
	_checkout()


func _cook(texture: String) -> void:
	recipe = texture
	_checkout()


func _checkout() -> void:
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
		if district == 0:
			_postcard("noodle")
			if CITY.receipt(week).get("recipe") in ["a","b"]:
				_label(box,ALBUM.line("postcard") if K.keep_card("noodle") else K.line("error"),17,GOLD)
				_photo_option(box,"noodle","",CITY.receipt(week).recipe)
		_label(box,CITY.arrival(district,week),20)
		_label(box,CITY.line("paid")+"    "+LocaleManager.format_whole_won(amount),18,GOLD)
		_label(box,CITY.line("cash")+"    "+LocaleManager.format_whole_won(cash),18)
	else:
		if district == 0:
			_postcard("noodle")
			_label(box,M.line("noodle"+recipe),21,GOLD)
		_label(box,CITY.line(key+"Offer"),20)
		_label(box,CITY.line("cash")+"    "+LocaleManager.format_whole_won(cash),18)
		_label(box,CITY.line("cost")+"    −"+LocaleManager.format_whole_won(amount),20)
		var possible := K.can_spend(week) and cash >= amount
		if possible:
			_label(box,K.line("after")+"    "+LocaleManager.format_whole_won(cash-amount),23,GOLD,true)
		note = _label(box,CITY.line("bill") if possible else (K.line("short") if cash < amount else CITY.line("closed")),18,GRAY)
		if possible: _button(box,"pay",CITY.line("marketAsk" if district == CITY.MARKET else "pay"),_pay,true)
	_button(box,"back",K.line("back"),_back)
	items.get("souvenir",items.back).grab_focus()


func _pay() -> void:
	if CITY.purchase(district,week,dish if district == CITY.MARKET else "",recipe):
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
	UIStyle.override_constant(box,"separation",8)
	_label(box,M.line(R.METRICS[district]),17,GOLD)
	for i in 3:
		var best := CITY.best(district,i)
		var prefix := "%d%s" % [i+1,CITY.line("stage")] if LocaleManager.language=="ko" else "%s %d" % [CITY.line("stage"),i+1]
		if district == 0: prefix = M.line("course"+str(i))
		var caption := prefix+"    ·    "+(CITY.line("locked") if i>passed else CITY.line("best")+"  "+str(best))
		var btn := _button(box,"level"+str(i),caption,_challenge.bind(i))
		btn.disabled = i>passed
		var attempt := R.personal(district,i)
		if not attempt.is_empty(): _label(box,M.line("personal")+"    "+R.label(district,attempt),17,GRAY)
	if district == 0 and passed == 3:
		_button(box,"marathon",M.line("distance")+"    ·    "+str(R.best("distance")),_challenge.bind(3),true)
	_button(box,"back",K.line("back"),_back)
	items["level"+str(mini(passed,2))].grab_focus()


func _challenge(level: int) -> void:
	if level == 3 and (district != 0 or CITY.rank_count(0) < 3): return
	tier = level
	_reset("challenge")
	var key: String = CITY.IDS[district]
	var box := _panel()
	_label(box,M.line("distance") if level == 3 else CITY.line(key+"Game")+"    /    "+str(level+1),27,CREAM,true)
	_label(box,CITY.line(key+"Help"),19)
	counter = _label(box,"",21,GOLD,true)
	stage = PLAY.new()
	add_child(stage)
	_anchor(stage,Vector4(.032,.193,.55,.77))
	stage.setup(district,tier)
	stage.changed.connect(_scoreboard)
	stage.scored.connect(_marathon_result if stage.marathon else _result)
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
	if stage.marathon:
		counter.text = M.line("chain")+"   "+str(stage.step)
		note.text = M.line("longRide")+"\n"+M.line("personal")+"   "+str(R.best("distance"))
		return
	note.text = CITY.line("hints" if district>=2 else "rules")
	counter.text = CITY.line("moves")+"   "+str(stage.step) if district==3 else "%02d / %02d      ·      %s    %d" % [stage.step,stage.total,CITY.line("score"),roundi(stage.points/float(maxi(1,stage.step)))]
	if district == 3:
		counter.text += " / %d" % stage.total
		if stage.peek: note.text = M.line("peek")
		elif stage.held >= 0: note.text = M.line("swap")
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


func _marathon_result(gates: int) -> void:
	var owned := K.P.owned(K.state())
	var old := R.best("distance")
	var ok := R.merge({"distance":gates})
	_reset("result")
	var box := _panel()
	_label(box,M.line("distance"),30,CREAM,true)
	_label(box,M.line("new" if gates > old and ok else "this")+"   "+str(gates),32,GOLD,true)
	_label(box,M.line("personal")+"   "+str(R.best("distance")) if ok else K.line("error"),19)
	if ok and gates > old: AudioManager.play("success",-8)
	_show_prize(box,owned)
	_button(box,"again",CITY.line("again"),_challenge.bind(3),true)
	_button(box,"visit",CITY.line("river"),_back)
	items.again.grab_focus()


func _result(points: int) -> void:
	var owned := K.P.owned(K.state())
	var before := CITY.stamps()
	var old := CITY.best(district,tier)
	var attempt := stage.attempt
	var improved := R.beats(district,tier,attempt)
	var assisted := stage.aided
	var ok := CITY.record(district,tier,points,attempt)
	_reset("result")
	var box := _panel()
	var win := points >= CITY.STAMP
	_label(box,CITY.line(CITY.IDS[district]+"Game"),29,CREAM,true)
	_label(box,"%d / 100" % points,38,GOLD,true)
	_label(box,CITY.line("best")+"   "+str(CITY.best(district,tier)),20)
	UIStyle.override_constant(box,"separation",9)
	if assisted: _label(box,M.line("practice"),18,GRAY)
	elif not attempt.is_empty():
		_label(box,M.line(R.METRICS[district]),17,GRAY)
		_label(box,M.line("new" if improved and ok else "this")+"    "+R.label(district,attempt),20,GOLD,true)
		if not improved: _label(box,M.line("personal")+"    "+R.label(district,R.personal(district,tier)),17)
	var feedback := "win" if win else "miss"
	if ok and win:
		AudioManager.play("success",-8)
		if tier == 0 and old < CITY.STAMP: feedback = "earned"
		if before < 4 and CITY.stamps() == 4: feedback = "complete"
		if tier == 2: _label(box,CITY.line(CITY.IDS[district]+"Master"),19)
	_label(box,CITY.line(feedback) if ok else K.line("error"),19)
	_show_prize(box,owned)
	if district == 0 and tier == 2 and win and ok:
		_button(box,"marathon",M.line("distance"),_challenge.bind(3),true)
	if win and tier<2 and ok: _button(box,"next",CITY.line("next"),_challenge.bind(tier+1),true)
	_button(box,"again",CITY.line("again"),_challenge.bind(tier))
	_button(box,"visit",CITY.line(CITY.IDS[district]),_back)
	_button(box,"map",CITY.line("map"),_map)
	items.visit.grab_focus()


func _back() -> void:
	match mode:
		"trails": trails.back()
		"fair": festival._back()
		"date": date_view._back()
		"locals": notebook._back()
		"map": leave.emit()
		"visit": _map()
		"list": _map()
		"outing":
			if M.CARDS.find(outing) >= 8: _list()
			else: _visit(district,"walk")
		"fitting": _boutique(garment)
		"boutique": _visit(district,"boutique")
		"kitchen": _visit(district,"shop")
		"menu": _visit(district,"shop")
		"shop":
			if district == 0 and not CITY.bought(0,week): _shop()
			elif district == CITY.MARKET and not CITY.bought(district,week): _menu(dish)
			else: _visit(district,"shop")
		"view": _visit(district,"view")
		"challenge":
			if not stage.cancel_pick(): _levels()
		_: _visit(district)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or mode in ["locals","fair","date","trails"]: return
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


func _postcard(id: String) -> void:
	preview = _art(self,"")
	preview.texture = M.picture(id)
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_anchor(preview,Vector4(.034,.19,.556,.81))


func _list() -> void:
	_reset("list")
	_end_trip()
	var count := M.unlocked(week)
	invitation = clampi(invitation,0,maxi(0,count-1))
	var box := _panel()
	UIStyle.override_constant(box,"separation",7)
	_label(box,M.line("more"),30,CREAM,true)
	_label(box,M.line("years"),18,GRAY)
	_postcard(M.CARDS[8+invitation])
	title = _label(self,"",31,CREAM,true)
	_anchor(title,Vector4(.034,.08,.57,.175))
	line = _label(self,"",19,GRAY)
	_anchor(line,Vector4(.034,.82,.556,.97))
	var album := K.album()
	for year in 4:
		_label(box,M.line("year") % (year+2),17,GOLD)
		var row := _row(box)
		for side in 2:
			var idx := year*2 + side
			var key: String = M.CARDS[8+idx]
			var title_text := ("✓  " if key in album else "")+M.line(key)
			var btn := _button(row,key,title_text,_out.bind(key))
			btn.disabled = idx >= count
			btn.focus_entered.connect(_preface.bind(idx))
	_button(box,"back",CITY.line("map"),_back)
	if count == 0:
		title.text = M.line("year") % 2
		line.text = M.line("coming")
		items.back.grab_focus()
	else:
		items[M.CARDS[8+invitation]].grab_focus()


func _preface(idx: int) -> void:
	invitation = idx
	var id: String = M.CARDS[8+idx]
	preview.texture = M.picture(id)
	title.text = M.line(id)
	line.text = M.line(id+"Ask")


func _out(id: String, pid := "") -> void:
	var idx := M.CARDS.find(id)
	if idx < 0 or idx == 4 or idx >= 8+M.unlocked(week): return
	if idx < 8 and id != M.local_card(district,week): return
	if pid != "" and pid != CITY.companion(week): pid = ""
	outing = id
	together = pid
	_reset("outing")
	if idx >= 8:
		trip_open = true
		var indoors := id in ["namsan","hannam","cheongdam"]
		BGMPlayer.set_ambience("cafe" if indoors else ("hangang" if id in ["yeouido","jamsil"] else "street"))
		BGMPlayer.set_season_ambience("" if indoors else ALBUM.season_sound(week))
	elif id=="leather":
		BGMPlayer.set_ambience("cafe")
		BGMPlayer.set_season_ambience("")
	_postcard(id)
	var box := _panel()
	var key: String = CITY.IDS[district] if idx < 8 else ""
	_label(box,(CITY.line(key)+"   /   " if key != "" else "")+M.line(id),27,CREAM,true)
	var answer := CITY.choice(id,week,pid)
	var prior := CITY.earlier(id,week,pid)
	var focus := "back"
	UIStyle.override_constant(box,"separation",8)
	if pid != "":
		var row := _row(box)
		var face := _art(row,"")
		face.custom_minimum_size = Vector2(114,161)
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# Use the story coat for a winter outing until the player picks a look.
		# This never grants the matching item in the couple's wardrobe.
		var look := K.selected(pid)
		if M.season(week) == "steam" and not K.state().has(pid):
			look = pid+"_first_snow"
		face.texture = ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(look,week))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(words)
		_label(words,M.line(pid),18,GOLD,true)
		var speech := M.line(id+pid) if answer=="" else ALBUM.quote({"id":id,"pid":pid,"pick":answer})
		_label(words,speech,19)
	if answer.is_empty():
		var a := ALBUM.read(ALBUM.key(id,pid,"a"),week)
		var b := ALBUM.read(ALBUM.key(id,pid,"b"),week)
		var returning := a.is_empty()!=b.is_empty()
		focus="b" if returning and b.is_empty() else "a"
		if returning:
			var last := b if a.is_empty() else a
			_label(box,ALBUM.date(last.week)+"    ·    "+ALBUM.line(id+last.pick)+"\n"+ALBUM.line("found"),18,GOLD)
		elif prior != "":
			_label(box,M.line(id+prior+"Again") if idx < 8 else M.line("last")+"   ·   "+M.line(id+prior),18,GOLD)
		_label(box,M.line(id+"Ask"),20)
		for pick in ["a","b"]:
			var taken := not (a if pick=="a" else b).is_empty()
			_button(box,pick,("✓  " if taken else "")+M.line(id+pick),_decide.bind(pick))
		note = _label(box,"" if returning else M.line("remember"),17,GRAY)
		note.visible=not returning
	else:
		_label(box,M.line(id+answer),18,GOLD)
		_label(box,M.line(id+answer+"End"),21)

		var kept := K.keep_card(id)
		note = _label(box,ALBUM.line("postcard") if kept else K.line("error"),17,GOLD)
		if not kept: _button(box,"retry",CITY.line("again"),_out.bind(id,pid))
		_photo_option(box,id,pid,answer)
		focus="souvenir" if kept else "retry"
	if idx>=8: _people(box,idx-4)
	var partner := CITY.companion(week)
	if partner != "":
		_button(box,"invite",M.line("solo" if pid != "" else partner+"Invite"),_out.bind(id,"" if pid != "" else partner))
	_button(box,"back",K.line("back"),_back)
	items[focus].grab_focus()


# Returning from the travel album opens a place, never a purchase.
func revisit(row: Dictionary) -> void:
	if not ALBUM.available(row,week): return
	var idx := M.CARDS.find(row.id)
	if idx>=8:
		invitation=idx-8
		_out(row.id,row.pid)
	else:
		_visit(maxi(0,idx-4))
		if row.id=="noodle": _shop()
		else: _out(row.id,row.pid)


func _photo_option(box: VBoxContainer, id: String, pid: String, pick: String) -> void:
	var print_code := ALBUM.key(id,pid,pick)
	var fresh := ALBUM.read(print_code,week).is_empty()
	var caption := ALBUM.line("take")+"  ·  "+ALBUM.line(id+pick) if fresh else ALBUM.line("view")
	var photo_button := _button(box,"souvenir",caption,snapshot.emit.bind(id,pid,pick),true)
	if not fresh and is_instance_valid(note) and mode=="outing" and not items.has("retry"):
		note.text=ALBUM.line("pairHere") if not ALBUM.reverse(ALBUM.read(print_code,week),week).is_empty() else ALBUM.line("saved")
	UIStyle.override_font_size(photo_button,"font_size",17)
	if mode=="shop": UIStyle.override_constant(box,"separation",8)


func _decide(pick: String) -> void:
	if not CITY.remember(outing,week,together,pick):
		note.show()
		note.text = K.line("error")
		return
	AudioManager.play("ink_move",-7)
	_out(outing,together)


func _show_prize(box: VBoxContainer,prior: Array[String]) -> void:
	for id in K.P.owned(K.state()):
		if id not in prior:
			_label(box,K.P.line("new")+"    ·    "+K.P.line(id),19,GOLD,true)
			return

func _people(box: VBoxContainer,i: int) -> void:
	if not LOCALS.open(i,week) or not K.open_receipt(week): return
	var subtitle:=LOCALS.line(LOCALS.SPOTS[i]+"Who")
	if LOCALS.guest(i,week): subtitle=LOCALS.line("surprise")
	elif LOCALS.regular(i,week): subtitle=LOCALS.line(LOCALS.SPOTS[i]+"Place")
	var b:=_button(box,"locals",LOCALS.line("locals")+"   ·   "+subtitle,_locals.bind(i))
	UIStyle.override_font_size(b,"font_size",17)


func _locals(i: int) -> void:
	if not LOCALS.open(i,week) or not K.open_receipt(week): return
	_reset("locals")
	notebook=ALLEY.new()
	notebook.index=i
	notebook.week=week
	notebook.stamp=stamp
	notebook.closed.connect(_after_locals.bind(i))
	add_child(notebook)


func _after_locals(i: int) -> void:
	if i<4:
		_visit(i,"locals")
	else:
		_out(LOCALS.SPOTS[i],together)
		if items.has("locals"): items.locals.grab_focus()


func _invite_fair(i: int) -> void:
	var season:=DAY.season(week)
	var on_right:=i==CITY.MARKET
	var host:=PanelContainer.new()
	add_child(host)
	var left:=.571 if on_right else .040
	var partner:=CITY.companion(week)
	_anchor(host,Vector4(left,.666 if partner!="" else .743,left+.39,.933))
	UIStyle.beat_panel(host,Color(INK,.94),Vector4(22,15,22,15))
	var column:=VBoxContainer.new()
	host.add_child(column)
	UIStyle.override_constant(column,"separation",6)
	var lead:=DAY.t("guest" if DAY.guest(i,week) else DAY.SEASONS[season])
	var desc:=DAY.t("rematch" if DAY.invited(i,week) else "offer")
	_label(column,lead+"    /    "+desc,17,GOLD)
	var button:=_button(column,"fair",DAY.t(DAY.GAMES[i]),_fair)
	UIStyle.override_font_size(button,"font_size",18)
	var pin:=i*4+season
	button.draw.connect(func():
		FAIR.ART.enamel(button,pin,Vector2(31,button.size.y/2.0),19,maxi(1,DAY.rank(pin))))
	var date: Button
	if partner!="":
		date=_button(column,"date",M.line(partner+"Invite")+"    ·    "+FAIR.DATE_VIEW.MODEL.t(partner),_together.bind(partner))
		UIStyle.override_font_size(date,"font_size",18)
	_label(column,DAY.t("localHint" if not LOCALS.regular(i,week) else "knownHint"),16,GRAY)
	var side:=SIDE_RIGHT if on_right else SIDE_LEFT
	for key in items:
		if key in ["fair","date"] or key==("view" if on_right else "back"): continue
		var control: Button=items[key]
		control.set_focus_neighbor(side,control.get_path_to(button))
	button.set_focus_neighbor(SIDE_LEFT if on_right else SIDE_RIGHT,button.get_path_to(items.play))
	button.focus_neighbor_top=button.get_path_to(items.locals)
	button.focus_neighbor_bottom=button.get_path_to(items.view if not date else date)
	if date:
		date.focus_neighbor_top=date.get_path_to(button)
		date.focus_neighbor_bottom=date.get_path_to(items.view)
		date.set_focus_neighbor(SIDE_LEFT if on_right else SIDE_RIGHT,date.get_path_to(items.walk))


func _together(partner: String) -> void:
	if mode!="visit" or not FAIR.DATE_VIEW.MODEL.present(partner,week): return
	_reset("date")
	date_view=FAIR.DATE_VIEW.new()
	date_view.pid=partner
	date_view.district=district
	date_view.week=week
	date_view.stamp=stamp
	date_view.closed.connect(_visit.bind(district,"date"))
	add_child(date_view)


func _fair() -> void:
	if mode!="visit" or not K.open_receipt(week): return
	_reset("fair")
	festival=FAIR.new()
	festival.district=district
	festival.week=week
	festival.stamp=stamp
	festival.closed.connect(_visit.bind(district,"fair"))
	add_child(festival)


func _on_trails() -> void:
	if mode!="map" or not K.open_receipt(week): return
	_reset("trails")
	trip_open=true
	trails=TRAIL_VIEW.new()
	trails.week=week
	trails.closed.connect(_after_trails)
	add_child(trails)


func _after_trails() -> void:
	_map()
	items.trails.grab_focus()


func _pin_case() -> void:
	if mode!="map" or not K.open_receipt(week): return
	_reset("fair")
	festival=FAIR.new()
	festival.district=district
	festival.week=week
	festival.stamp=stamp
	festival.case_only=true
	festival.closed.connect(_case_back)
	add_child(festival)


func _case_back() -> void:
	_map()
	items.pins.grab_focus()
