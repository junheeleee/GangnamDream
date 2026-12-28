extends Control
## A freely dismissible page on the existing closing receipt. Nothing here
## acknowledges that receipt, advances the calendar or grants run resources.
signal finished
const K := preload("res://systems/EveningKeepsakes.gd")
const P := K.P
const F := K.F
const PAGE_SIZE := 6
const R := preload("res://systems/SeoulRecords.gd")
const PORTRAIT := preload("res://scenes/ui/EveningPortrait.gd")
const BRAND := preload("res://assets/branding/GangnamPalette.gd")
const TEXT := "#e9dfc6"
const MUTED := "#c9c1b2"
const GOLD := "#edbb51"
var week := 0
var stamp := ""
var partner := ""
var suit := ""
var pose := 0
var page := ""
var section := 1
var room_ambience := ""
var room_season := ""
const ALBUM := preload("res://systems/SeoulAlbum.gd")
var print_music := false
var snapshot: Dictionary = {}
var prints: Array[Dictionary] = []
var print_index := 0
var district := 0
var visiting := false
const GUIDE := preload("res://scenes/ui/SeoulGuide.gd")
var trip: GUIDE
var mirror: PORTRAIT
var look: Array
var pin_choice := "noPin"
var rail := 0
var rack_page := 0
var show_all := false
var hint: Label
var save_button: Button
var items: Dictionary = {}
var current := ""
var place_index := 0
var aim := Vector2(.5,.5)
var view: TextureRect
var corners: Control
var shutter: Button
var sign: Label
var aim_help: Label
var guide := false
var holding := 0.0
var album_index := 0
var track: Array[String] = []
var prize_id := ""
var prize_tab := 0
var prize_preview: Control
var prize_detail: VBoxContainer
var from_records := -1


func _ready() -> void:
	room_ambience = BGMPlayer._current_ambience_key
	room_season = BGMPlayer._current_season_key
	name = "EveningRoom"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	ControllerHints.input_mode_changed.connect(_device)
	_home()


func _end_print_music() -> void:
	if print_music and BGMPlayer._music_mode=="punctuation" and BGMPlayer._current_key=="wonder":
		BGMPlayer.enter_ambient_bed(.55)
	print_music=false


func _exit_tree() -> void:
	_end_print_music()
	if visiting:
		BGMPlayer.set_ambience(room_ambience)
		BGMPlayer.set_season_ambience(room_season)


func _begin(mode: String) -> void:
	if mode!="folio": _end_print_music()
	page = mode
	items.clear()
	for node in get_children():
		if not snapshot.is_empty() and node==trip: continue
		remove_child(node)
		node.queue_free()
	set_process(mode == "camera")
	if mode == "camera": return
	var home := ImageRegistry.load_texture(ImageRegistry.get_background("current_housing"))
	var wall := _picture(self,home)
	wall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	wall.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.color = Color(BRAND.INK, .33 if mode in ["home","dress"] else .74)
	wash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _picture(parent: Control, art: Texture2D) -> TextureRect:
	var photo := TextureRect.new()
	photo.texture = art
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(photo)
	return photo


func _position(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0
	control.offset_right = 0
	control.offset_top = 0
	control.offset_bottom = 0


func _card(title: String, wide := false, date_line := "") -> VBoxContainer:
	var center := CenterContainer.new()
	add_child(center)
	_position(center,.485 if wide else .545,0,.995,1)
	var backdrop := PanelContainer.new()
	UIStyle.beat_panel(backdrop,Color(BRAND.INK,.94),Vector4(30,26,30,26))
	center.add_child(backdrop)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 510 if wide else 452
	stack.add_theme_constant_override("separation",12)
	backdrop.add_child(stack)
	_text(stack,stamp if date_line=="" else date_line,18,GOLD).name="CardStamp"
	_text(stack,title,32,TEXT,true)
	return stack


func _text(parent: Control, text: String, font_size := 20, ink := TEXT, bold := false) -> Label:
	var label := UIStyle.make_wrap_label(text,font_size,ink,bold)
	parent.add_child(label)
	return label


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	parent.add_child(row)
	return row


func _button(parent: Control, key: String, text: String, action: Callable, active := false) -> Button:
	var button := UIStyle.make_button(text,"#55422a" if active else "#2a2a2c",20)
	button.name = key
	button.custom_minimum_size.y = 54
	button.pressed.connect(action)
	button.gui_input.connect(func(event: InputEvent):
		if not event is InputEventMouseMotion or event.relative.is_zero_approx(): return
		if button.is_visible_in_tree() and not button.disabled and button.focus_mode == FOCUS_ALL: button.grab_focus())
	parent.add_child(button)
	items[key] = button
	return button


func _focus(key: String) -> void:
	var active: Button = items[key]
	active.grab_focus()


func _portrait() -> void:
	mirror = PORTRAIT.new()
	add_child(mirror)
	_position(mirror,.025,-.055,.505,1.04)
	mirror.show_look(week,look[0],look[1])


const TITLE_BOOK := preload("res://scenes/ui/TitleBook.gd")

func _titles() -> void:
	TITLE_BOOK.open(self,true,items.titles,_titles_closed)


func _titles_closed() -> void:
	if is_inside_tree() and page=="home" and not is_queued_for_deletion():
		_home()
		_focus("titles")


func _home() -> void:
	snapshot.clear()
	_begin("home")
	look = K.outfit()
	_portrait()
	var badge := K.ornament("badge")
	if badge != "" or TITLE_BOOK.active_name() != "" or K.lapel() in [F.SUNSET,F.SKYLINE]: _nameplate(self,badge)
	_desk()
	preload("res://scenes/ui/RoomMenu.gd").build(self)


const CONTACTS := preload("res://systems/MonthVisits.gd")
var phone_start := 0
var phone_person := ""
var print_focus := ""
var print_ready_ms:=0


func _contact_name(pid: String) -> String:
	if pid=="mentor": return CONTACTS.line("mentor")
	if CONTACTS.WORDS.data.has("name_"+pid): return CONTACTS.line("name_"+pid)
	return ImageRegistry.get_person_info(pid).get("name","")


func _contacts(start := 0) -> void:
	section = 7
	var ids := CONTACTS.roster(week)
	if ids.is_empty():
		_home()
		return
	_begin("contacts")
	_portrait()
	var box := _card(CONTACTS.line("contacts"),true)
	phone_start = clampi(start,0,(ids.size()-1)/5*5)
	var first := ids[phone_start]
	for i in range(phone_start,mini(phone_start+5,ids.size())):
		var pid: String = ids[i]
		var offer:=CONTACTS.offer(pid,week)
		var active:=offer!=""
		var detail:=CONTACTS.line(K.VISITS.channel(pid,week) if active else "past")
		if TRAILS.route_of(pid,offer)>=0: detail=TRAILS.t("letterTitle")
		var caption:=_contact_name(pid)+"    ·    "+detail
		_button(box,pid,caption,_thread.bind(pid),active)
	if ids.size()>5:
		var nav := _row(box)
		var pages := (ids.size()+4)/5
		_button(nav,"prev","‹  "+CONTACTS.line("older"),_contacts.bind(posmod(phone_start/5-1,pages)*5))
		_text(nav,"%d / %d" % [phone_start/5+1,pages],18,GOLD)
		_button(nav,"next",CONTACTS.line("later")+"  ›",_contacts.bind(posmod(phone_start/5+1,pages)*5))
	_button(box,"back",K.line("back"),_back)
	_focus(phone_person if items.has(phone_person) else first)


func _contact_face(look_id: String, label: String, at: int, arrived := false) -> void:
	# A framed contact photo, never a full-body visitor in Minjun's room.
	var frame := PanelContainer.new()
	UIStyle.beat_panel(frame,Color(BRAND.INK,.96),Vector4(16,16,16,16))
	add_child(frame)
	_position(frame,.085,.16,.402,.84)
	var stack := VBoxContainer.new()
	frame.add_child(stack)
	var image: Texture2D
	if arrived or look_id in ["mentor","jaewon"]:
		image = ImageRegistry.load_texture(ImageRegistry.get_background("ktx_window" if arrived else "current_housing"))
	else:
		image = ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(look_id,at))
		# The wedding invitation is a private message. Use a headshot
		# above Seongjun's staff pass, only inside the framed photo.
		if look_id == "seongjun" and image:
			var headshot := AtlasTexture.new()
			headshot.atlas = image
			var width := image.get_width() * .64
			headshot.region = Rect2((image.get_width()-width)*.5, 0, width, image.get_height()*.44)
			image = headshot
	var face := _picture(stack,image)
	face.size_flags_vertical=SIZE_EXPAND_FILL
	if arrived: face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_text(stack,label,19,GOLD,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER


func _show_snapshot(photo: TextureRect, caption: Label, quote: Label, row: Dictionary) -> void:
	photo.texture=TRAILS.image(row.route,row.side,row.week)
	caption.text=TRAILS.address(row.route,row.side)+"     ·     "+ALBUM.date(row.week)
	quote.text=TRAILS.voice(row.pid,row.route,str(row.side))


func _letter_page(box: VBoxContainer, pid: String, look_id: String, route: int, at: int, saved: bool, act: String, index: int) -> String:
	var sheet:=_photo_panel(self,BRAND.PAPER,16)
	_position(sheet,.046,.133,.467,.867)
	var print_stack:=VBoxContainer.new()
	sheet.add_child(print_stack)
	UIStyle.override_constant(print_stack,"separation",10)
	var photo:=_picture(print_stack,null)
	photo.name="SelectedPrint"
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.size_flags_vertical=SIZE_EXPAND_FILL
	var caption:=_text(print_stack,"",19,BRAND.INK_HEX,true)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var quote:=_text(print_stack,"",19,BRAND.INK_HEX)
	quote.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var heading:=_row(box)
	# Framed contact icon, never a second person standing in the bedroom.
	var portrait:=AtlasTexture.new()
	portrait.atlas=ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(look_id,at))
	var size_px:=portrait.atlas.get_size()
	portrait.region=Rect2(size_px.x*.16,0,size_px.x*.68,size_px.y*.58)
	var face:=_picture(heading,portrait)
	face.name="LetterPortrait"
	face.custom_minimum_size=Vector2(114,142)
	var words:=VBoxContainer.new()
	words.size_flags_horizontal=SIZE_EXPAND_FILL
	words.alignment=BoxContainer.ALIGNMENT_CENTER
	heading.add_child(words)
	var prompt:=TRAILS.prompt(pid,route)
	_text(words,TRAILS.address(route,-1)+"    /    "+TRAILS.t(str(route)+"name"),17,GOLD,true)
	_text(words,CONTACTS.lead(prompt,at),21,TEXT)
	if act!="":
		var arm:=TRAILS.PRINTS.find(act)
		_show_snapshot(photo,caption,quote,TRAILS.read(pid,route,arm,at))
		if saved:
			var paper:=_photo_panel(box,BRAND.PAPER,18)
			var stack:=VBoxContainer.new()
			paper.add_child(stack)
			_text(stack,TRAILS.voice(pid,route,"note"+str(arm)),22,BRAND.INK_HEX)
			_text(stack,"—  "+ALBUM.who(pid),17,BRAND.INK_HEX,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			return "back"
		_text(box,TRAILS.t("onePrint"),19,MUTED)
		_button(box,"sendPrint",TRAILS.t("choosePrint")+"    ·    "+TRAILS.address(route,arm),_send.bind(pid,prompt,act),true)
		hint=_text(box,"",18,GOLD)
		hint.hide()
		return "sendPrint"
	var pair:=TRAILS.pages(pid,route,at)
	_show_snapshot(photo,caption,quote,pair[0])
	for row in pair:
		var action: String=TRAILS.PRINTS[row.side]
		var title:=TRAILS.address(route,row.side)+"     ·     "+ALBUM.date(row.week)
		var btn:=_button(box,action,title,_thread.bind(pid,index,action))
		btn.focus_entered.connect(_show_snapshot.bind(photo,caption,quote,row))
	if CONTACTS.offer(pid,week,false)!="":
		_button(box,"otherPlans",TRAILS.t("otherPlans"),_thread.bind(pid,index,"",true))
	return TRAILS.PRINTS[pair[0].side]


func _thread(pid: String, index := -1, confirm := "", other:=false) -> void:
	phone_person=pid
	var rows := CONTACTS.history(pid,week)
	var offer := CONTACTS.offer(pid,week,not other)
	if index<0: index=rows.size() if offer!="" else rows.size()-1
	if index<0 or index>rows.size() or (index==rows.size() and offer==""):
		_contacts(phone_start)
		return
	var saved := index<rows.size()
	var message: Dictionary=rows[index] if saved else {}
	var at: int=message.get("week",week)
	var prompt: String=message.get("page",offer)
	var act: String=message.get("action",confirm)
	_begin("payVisit" if confirm!="" else "thread")
	var label := CONTACTS.line("past" if saved else K.VISITS.channel(pid,week))
	var route:=TRAILS.route_of(pid,prompt)
	var look_id: String=message.look if saved else CONTACTS.portrait(pid,prompt,at)
	if route<0: _contact_face(look_id,label,at,saved and act in ["walk","desk"])
	# A contact can be years older than the receipt that opened the room.
	var date_line:=ALBUM.date(at) if saved else ""
	if route>=0: date_line=ALBUM.date(at)+"    /    "+TRAILS.t("letterTitle")
	var box := _card(_contact_name(pid),true,date_line)
	box.add_theme_constant_override("separation",10)
	var focus_key := "back"
	if route>=0:
		if not saved and confirm!="":
			page="confirmPrint"
			print_focus=confirm
			print_ready_ms=Time.get_ticks_msec()+350
		focus_key=_letter_page(box,pid,look_id,route,at,saved,act,index)
	elif saved:
		if prompt in CONTACTS.REPLIES:
			_text(box,CONTACTS.line(act),19,GOLD,true)
		else:
			_text(box,CONTACTS.lead(prompt,at),19,MUTED)
		_text(box,CONTACTS.line("did"+act),23,TEXT)
		if act in CONTACTS.COST: _text(box,"−"+LocaleManager.format_whole_won(CONTACTS.COST[act]),19,GOLD)
	elif confirm!="":
		_text(box,CONTACTS.line(act),23,TEXT,true)
		_text(box,CONTACTS.line("wallet")+"    "+LocaleManager.format_whole_won(int(GameState.get_available_cash())),19,MUTED)
		var total: int=CONTACTS.COST[act]
		_button(box,"pay",CONTACTS.line("pay")+"    "+LocaleManager.format_whole_won(total),_send.bind(pid,prompt,act),true)
		hint=_text(box,"",18,GOLD)
	else:
		_text(box,CONTACTS.lead(prompt,at),22,TEXT)
		var cash := int(GameState.get_available_cash())
		var short := false
		for key in CONTACTS.replies(prompt):
			var cost: int=CONTACTS.COST.get(key,0)
			var caption := CONTACTS.line(key if prompt in CONTACTS.REPLIES else ("see" if K.VISITS.channel(pid,week)=="local" else "send"))
			if cost>0: caption+="    "+LocaleManager.format_whole_won(cost)
			var action := _thread.bind(pid,index,key) if cost>0 else _send.bind(pid,prompt,key)
			var btn := _button(box,"reply_"+key,caption,action)
			btn.add_theme_font_size_override("font_size",18)
			btn.disabled=cost>cash
			if cost>cash: short=true
			elif focus_key=="back": focus_key="reply_"+key
		hint=_text(box,CONTACTS.line("short")+"    "+LocaleManager.format_whole_won(cash) if short else "",18,GOLD)
		if other: _button(box,"goPrint",TRAILS.t("letterTitle"),_thread.bind(pid))
	if saved and message.has("fifth_dawn"):
		_text(box,CONTACTS.line(message.fifth_dawn),20,GOLD)
	if confirm=="" and (index>0 or saved and (index+1<rows.size() or offer!="")):
		var nav := _row(box)
		if index>0: _button(nav,"prev","‹  "+CONTACTS.line("older"),_thread.bind(pid,index-1))
		if saved and (index+1<rows.size() or offer!=""): _button(nav,"next",CONTACTS.line("later")+"  ›",_thread.bind(pid,index+1))
	_button(box,"back",K.line("back"),_back)
	_focus(focus_key)


func _send(pid: String, prompt: String, action: String) -> void:
	if page not in ["thread","payVisit","confirmPrint"] or phone_person!=pid: return
	if not CONTACTS.commit(pid,prompt,action,week):
		hint.show()
		hint.text=K.line("error")
		return
	AudioManager.play("ink_move",-7)
	_thread(pid)


func _records(tab := 0) -> void:
	section = 5
	_begin("records")
	var box := _card(K.WALKS.line("records"),true)
	box.add_theme_constant_override("separation",9)
	var nav := _row(box)
	for i in 3:
		var key: String = ["city","work","money"][i]
		_button(nav,key,K.WALKS.line(key),_records.bind(i),i==tab)
	var legend := _text(box,K.WALKS.line(["cityNote","workNote","moneyNote"][tab]),17,MUTED)
	if tab == 0:
		for i in 4:
			var title := GUIDE.CITY.line(GUIDE.CITY.IDS[i]+"Game")
			var select := _button(box,"score"+str(i),title,_show_bests.bind(i))
			select.focus_entered.connect(_show_bests.bind(i))
		_text(box,K.WALKS.line("distance")+"    ·    "+(str(R.best("distance")) if R.best("distance") else "—"),19,GOLD)
		_button(box,"locals",GUIDE.LOCALS.line("journal")+"    %d / 12"%GUIDE.LOCALS.total(week),_notebooks)
		_show_bests(0)
	else:
		look = K.outfit()
		_portrait()
		if tab == 1 and not R.merge(R.shifts(week)): legend.text = K.line("error")
		for id in (R.SHIFTS if tab==1 else R.VISITS):
			var row := _row(box)
			var job := _text(row,K.WALKS.line(id),19)
			job.size_flags_horizontal = SIZE_EXPAND_FILL
			var best := R.best(id)
			var result := str(best) if tab==1 else LocaleManager.format_whole_won(best)
			var amount := _text(row,result if best > 0 else "—",19,GOLD,true)
			amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if tab == 1:
			box.add_child(HSeparator.new())
			_text(box,K.WALKS.line("crew"),17,MUTED)
			_text(box,LocaleManager.format_whole_won(R.best("crew")) if R.best("crew") else "—",21,GOLD,true)
			_text(box,K.WALKS.line("recruit"),17,MUTED)
			for id in R.TRAINING:
				var row := _row(box)
				_text(row,K.WALKS.line(id),19).size_flags_horizontal = SIZE_EXPAND_FILL
				var result := "%.2f%%" % (R.best(id)/100.0) if R.book().has(id) else "—"
				_text(row,result,19,GOLD,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var footer := _row(box)
	_reward_button(footer,tab)
	_button(footer,"back",K.line("back"),_back)
	_focus(["city","work","money"][tab])


func _show_bests(i: int) -> void:
	var prior := get_node_or_null("Scores")
	if prior:
		remove_child(prior)
		prior.queue_free()
	var panel := PanelContainer.new()
	panel.name = "Scores"
	UIStyle.beat_panel(panel,Color(BRAND.INK,.93),Vector4(26,24,26,24))
	add_child(panel)
	_position(panel,.034,.12,.50,.88)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",12)
	panel.add_child(box)
	var city := GUIDE.CITY.line(GUIDE.CITY.IDS[i])
	var title := GUIDE.CITY.line(GUIDE.CITY.IDS[i]+"Game")
	_text(box,city+"   /   "+title,24,TEXT,true)
	var art := _picture(box,ImageRegistry.load_texture(ImageRegistry.get_background(GUIDE.CITY.BG[i])))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size.y = 186
	art.size_flags_vertical = SIZE_EXPAND_FILL
	for level in range(-1,3):
		var row := _row(box)
		var cells := [GUIDE.CITY.line("stage"),GUIDE.CITY.line("best"),K.WALKS.line(R.METRICS[i])]
		if i != 0: cells[2] += " · "+K.WALKS.line("time")
		if level >= 0:
			var score := GUIDE.CITY.best(i,level)
			cells = ["%02d" % (level+1),str(score) if score > 0 else "—",R.label(i,R.personal(i,level))]
		for j in 3:
			var cell := _text(row,cells[j],17 if level < 0 else 20,GOLD if level < 0 else TEXT,level >= 0)
			cell.size_flags_horizontal = SIZE_EXPAND_FILL
			cell.size_flags_stretch_ratio = [1.0,1.4,2.5][j]
			if j > 0: cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if level < 2: box.add_child(HSeparator.new())


func _dress() -> void:
	section = 0
	look = K.outfit()
	pin_choice = K.lapel()
	show_all = false
	for i in [0,2,3,5]:
		if look[0] in K.rack(i):
			_open_tab(i,true)
			return


func _visible_rack() -> Array:
	var ids := K.rack(rail)
	# Bonus pins appear beside Remove only after they are earned. Keep the
	# original collection and job-pin counters independent of both goals.
	if rail == 4:
		var index := 1
		for id in F.SOUVENIRS:
			if K.available(id):
				ids.insert(index, id)
				index += 1
	return ids if show_all else ids.filter(K.available)


func _open_tab(tab: int, entering := false) -> void:
	rail = tab
	var selected: String = pin_choice if tab==4 else look[1 if tab==1 else 0]
	var idx := _visible_rack().find(selected)
	rack_page = maxi(0,idx)/PAGE_SIZE
	_show_rack(selected if entering and idx >= 0 else F.TABS[rail])


func _filter() -> void:
	show_all = not show_all
	rack_page = 0
	_show_rack("filter")


func _flip(step: int) -> void:
	rack_page += step
	_show_rack("newer" if step > 0 else "older")


func _show_rack(focus_id: String) -> void:
	_begin("dress")
	_portrait()
	mirror.show_look(week,look[0],look[1],pin_choice)
	var ids := _visible_rack()
	var pages := maxi(1,ceili(float(ids.size())/PAGE_SIZE))
	rack_page = posmod(rack_page,pages)
	var box := _card(K.line("wardrobe"),true)
	box.add_theme_constant_override("separation",7)
	var nav := _row(box)
	nav.add_theme_constant_override("separation",4)
	for i in F.TABS.size():
		var tab: String = F.TABS[i]
		var btn := _button(nav,tab,F.line(tab),_open_tab.bind(i),i==rail)
		btn.custom_minimum_size.y = 43
		btn.add_theme_font_size_override("font_size",16)
	var strip := _row(box)
	var pool := K.rack(rail)
	var tally := "%d / %d" % [pool.filter(K.available).size(),pool.size()]
	if rail == 4:
		# Count wearable pieces here, excluding the button that removes a pin.
		var owned := F.JOBS.keys().filter(K.available).size() + F.SOUVENIRS.filter(K.available).size()
		tally = F.line("pins") + "  " + str(owned)
	var toggle := _button(strip,"filter",F.line("only" if show_all else "all")+"    "+tally,_filter)
	toggle.add_theme_font_size_override("font_size",17)
	toggle.custom_minimum_size = Vector2(206,43)
	toggle.focus_neighbor_top = toggle.get_path_to(items[F.TABS[rail]])
	if pages > 1:
		_button(strip,"older","←",_flip.bind(-1)).custom_minimum_size.y = 43
		var number := _text(strip,"%02d / %02d" % [rack_page+1,pages],17,GOLD)
		number.custom_minimum_size.x = 69
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_button(strip,"newer","→",_flip.bind(1)).custom_minimum_size.y = 43
	var list := VBoxContainer.new()
	list.custom_minimum_size.y = (PAGE_SIZE if pages>1 else maxi(2,ids.size()))*49
	list.add_theme_constant_override("separation",4)
	box.add_child(list)
	var slot := 2 if rail==4 else (1 if rail==1 else 0)
	if ids.is_empty(): _text(list,F.line("empty"),20,MUTED)
	for id in ids.slice(rack_page*PAGE_SIZE,(rack_page+1)*PAGE_SIZE):
		var item := _button(list,id,_item_name(id),_try_on.bind(id,slot))
		item.add_theme_font_size_override("font_size",18)
		item.custom_minimum_size.y = 45
		item.focus_entered.connect(_explain.bind(id))
	hint = _text(box,"",18,MUTED)
	hint.custom_minimum_size.y = 70
	var row := _row(box)
	save_button = _button(row,"wear",K.line("worn"),_wear,true)
	_button(row,"back",K.line("back"),_back)
	_refresh_look()
	if ids.is_empty(): hint.text = _unlock_hint(pool[-1])
	_focus(focus_id if focus_id in items else "filter")


func _name_of(id: String) -> String:
	if id in K.COATS or id in K.FRAMES: return P.line(id) if id in P.GOALS else K.line(id)
	return F.name_of(id)


func _item_name(id: String) -> String:
	if not K.available(id) and F.hidden(id):
		return "◇  "+F.line("secret" if id in F.SECRET else "unknown")+"    %02d" % (K.rack(rail).find(id)+1)
	return ("✓  " if id in look or id == pin_choice else ("◇  " if not K.available(id) else "")) + _name_of(id)


func _unlock_hint(id: String) -> String:
	if id in F.SHOP: return F.line("shop"+str(F.SHOP[id][0]))+"    ·    "+LocaleManager.format_whole_won(K.cost(id))
	if id in F.SECRET: return F.line("find")
	if id in F.JOBS or F.badge(id) in F.JOBS: return F.line("tenure")
	if F.ending(id) in F.ENDINGS: return F.line("finish")
	return _goal(id) if id in P.GOALS else K.line(id+"Hint")


func _explain(id: String) -> void:
	if not K.available(id): hint.text = _unlock_hint(id)
	else: _refresh_look()


func _refresh_look() -> void:
	var same := look == K.outfit() and pin_choice==K.lapel()
	save_button.text = K.line("worn" if same else "wear")
	save_button.disabled = same
	save_button.add_theme_color_override("font_disabled_color",Color(MUTED))
	var desc := _name_of(look[0])+"   /   "+_name_of(look[1])
	if pin_choice != "noPin": desc += "\n"+F.line("pins")+"   ·   "+_name_of(pin_choice)
	hint.text = K.line("worn" if same else "preview")+"   ·   "+desc
	if rail==4 and pin_choice in [F.SUNSET,F.SKYLINE]:
		hint.text += "\n"+TITLE_BOOK.word("plate")
	if rail==0 and look==["auto","none"] and pin_choice=="noPin": hint.text += "\n"+F.line("automatic")
	if rail==4 and not show_all and _visible_rack().size()==1: hint.text = F.line("tenure")


func _try_on(id: String, slot: int) -> void:
	if not K.available(id):
		_explain(id)
		return
	if slot==2: pin_choice = id
	else: look[slot] = id
	for item in _visible_rack():
		if item in items: items[item].text = _item_name(item)
	mirror.show_look(week,look[0],look[1],pin_choice)
	_refresh_look()


func _wear() -> void:
	if not K.dress(look[0],look[1],pin_choice):
		hint.text = K.line("error")
		return
	_home()


func _travel(reopen := false) -> void:
	section = 1
	visiting = false
	_begin("travel")
	trip = GUIDE.new()
	trip.stamp = stamp
	trip.week = week
	trip.district = district
	trip.reopen = reopen
	trip.ambiance = room_ambience
	trip.room_season = room_season
	trip.snapshot.connect(_on_snapshot)
	trip.leave.connect(_return_home)
	trip.photo_requested.connect(_local_photo)
	add_child(trip)


func _return_home() -> void:
	district = trip.district
	_home()


func _local_photo(index: int) -> void:
	district = index
	trip.trip_open = false
	visiting = true
	_choose_subject(K.STOPS.find(GUIDE.CITY.BG[index]))


func _places() -> void:
	section = 4
	visiting = false
	_begin("places")
	var box := _card(K.line("photoWalk"))
	box.add_theme_constant_override("separation",7)
	_text(box,K.line("pick"),19,MUTED)
	var saved := K.walk_ids()
	for i in K.STOPS.size():
		var id: String = K.STOPS[i]
		var count := int(K.SUBJECTS.keys()[2*i] in saved)+int(K.SUBJECTS.keys()[2*i+1] in saved)
		var button := _button(box,id,K.line(id)+"     %d / 2" % count,_choose_subject.bind(i))
		button.focus_entered.connect(_show_stop.bind(i))
	_button(box,"back",K.line("back"),_back)
	view = _picture(self,null)
	_position(view,.04,.12,.53,.83)
	sign = _text(self,"",26,TEXT,true)
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_position(sign,.04,.74,.53,.9)
	_focus(K.STOPS[place_index])


func _show_stop(i: int) -> void:
	place_index = i
	var id: String = K.STOPS[i]
	view.texture = ImageRegistry.load_texture(ImageRegistry.get_background(id))
	sign.text = K.line(id)


func _choose_subject(i: int) -> void:
	place_index = i
	_begin("subjects")
	var place: String = K.STOPS[i]
	var image := _picture(self,ImageRegistry.load_texture(ImageRegistry.get_background(place)))
	_position(image,.04,.08,.53,.92)
	var box := _card(K.line(place))
	_text(box,K.line("pick"),20,MUTED)
	var saved := K.walk_ids()
	var next: String = K.SUBJECTS.keys()[i*2]
	for j in 2:
		var id: String = K.SUBJECTS.keys()[i*2+j]
		if id not in saved and next in saved: next = id
		_button(box,id,("✓  " if id in saved else "")+K.line(id),_camera.bind(id))
	_button(box,"back",K.line("back"),_back)
	_focus(next)


func _camera(id: String) -> void:
	_begin("camera")
	current = id
	guide = false
	aim = Vector2(.5,.5)
	holding = 0
	var bg := ColorRect.new()
	bg.color = BRAND.INK
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shell := AspectRatioContainer.new()
	var image: Texture2D = ImageRegistry.load_texture(ImageRegistry.get_background(K.place(id))) if snapshot.is_empty() else K.WALKS.picture(id)
	shell.ratio = image.get_size().aspect()
	add_child(shell)
	_position(shell,0,.105,1,.875)
	view = _picture(shell,image)
	view.mouse_filter = MOUSE_FILTER_STOP
	view.gui_input.connect(_point)
	corners = Control.new()
	view.add_child(corners)
	corners.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	corners.mouse_filter = MOUSE_FILTER_IGNORE
	corners.draw.connect(_finder)
	var nameplate := _text(self,_subject(),23,TEXT,true)
	_position(nameplate,.045,.027,.43,.105)
	aim_help = _text(self,"",18,MUTED)
	aim_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_position(aim_help,.43,.034,.955,.1)
	var row := _row(self)
	_position(row,.04,.9,.96,.9)
	sign = _text(row,"",19,GOLD)
	sign.custom_minimum_size.x = 205
	sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shutter = _button(row,"shutter","",_shoot,true)
	_button(row,"guide","",_guide)
	_button(row,"back","",_back)
	_device(null,null)
	# Left and right aim the camera. Separate shortcuts keep every action
	# available without moving keyboard or pad focus away from the shutter.
	for btn: Button in items.values(): btn.focus_mode = Control.FOCUS_CLICK
	shutter.focus_mode = Control.FOCUS_ALL
	_focus("shutter")


func _device(_mode, _brand) -> void:
	if page=="home" and items.has("bill"): items.bill.text=ControllerHints.east()+"    "+K.line("bill")
	if page != "camera": return
	aim_help.text = K.line("aimPad" if ControllerHints.is_pad_active() else "aim")
	shutter.text = ControllerHints.confirm_keys()+"   "+K.line("shoot")
	items.guide.text = ControllerHints.west()+"   "+K.line("hint")
	items.back.text = ControllerHints.east()+"   "+K.line("back")


func _point(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_move(event.position/view.size)
		view.accept_event()


func _subject() -> String:
	return K.line(current) if snapshot.is_empty() else ALBUM.line(current+snapshot.pick)


func _in_focus() -> bool:
	return K.matches(current,aim) if snapshot.is_empty() else ALBUM.matches(current,snapshot.pick,aim)


func _move(pos: Vector2) -> void:
	aim = K.constrain(pos)
	sign.text = K.line("found") if _in_focus() else ""
	corners.queue_redraw()


func _finder() -> void:
	var extent := corners.size
	var rect := Rect2((aim-K.FRAME_SIZE/2)*extent,K.FRAME_SIZE*extent)
	var shade := Color(BRAND.INK,.51)
	for strip in [Rect2(0,0,extent.x,rect.position.y),Rect2(0,rect.end.y,extent.x,extent.y-rect.end.y),
			Rect2(0,rect.position.y,rect.position.x,rect.size.y),Rect2(rect.end.x,rect.position.y,extent.x-rect.end.x,rect.size.y)]:
		corners.draw_rect(strip,shade)
	var ink := BRAND.GOLD if _in_focus() else BRAND.PAPER
	corners.draw_rect(rect,ink,false,2)
	var center := rect.get_center()
	corners.draw_circle(center,8,ink,false,2,true)
	if guide:
		var target: Vector2 = (K.SUBJECTS[current] if snapshot.is_empty() else ALBUM.spot(current,snapshot.pick))*extent
		corners.draw_arc(target,extent.y*.082,0,TAU,64,BRAND.GOLD,3,true)


func _guide() -> void:
	guide = not guide
	corners.queue_redraw()


func _shoot() -> void:
	if not _in_focus():
		sign.text = K.line("miss")
		return
	_begin("review")
	var crop: AtlasTexture
	if snapshot.is_empty():
		crop = AtlasTexture.new()
		crop.atlas = ImageRegistry.load_texture(ImageRegistry.get_background(K.place(current)))
		crop.region = Rect2((aim-K.FRAME_SIZE/2)*crop.atlas.get_size(),K.FRAME_SIZE*crop.atlas.get_size())
	else:
		crop = ALBUM.crop(current,aim)
	if snapshot.is_empty():
		_position(_picture(self,crop),.055,.15,.52,.85)
	else:
		# The subject is only part of an illustration. Keep it print sized.
		var frame := _photo_panel(self,BRAND.PAPER,14)
		_position(frame,.135,.275,.44,.66)
		var column := VBoxContainer.new()
		frame.add_child(column)
		var image := _picture(column,crop)
		image.size_flags_vertical=SIZE_EXPAND_FILL
		var caption := _text(column,stamp+"    ·    "+K.WALKS.line(current),18,BRAND.INK_HEX,true)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var box := _card(_subject())
	if not snapshot.is_empty():
		_text(box,ALBUM.place(current)+"    ·    "+ALBUM.who(snapshot.pid),19,GOLD)
		_text(box,ALBUM.quote(snapshot),21,TEXT)
		hint = _text(box,"",18,GOLD)
		_button(box,"keep",ALBUM.line("save"),_keep,true)
		_button(box,"again",K.line("again"),_camera.bind(current))
		_button(box,"back",K.line("back"),_back)
		_focus("keep")
		return
	hint = _text(box,K.line(K.place(current)),20,MUTED)
	_button(box,"keep",K.line("save"),_keep,true)
	_button(box,"again",K.line("again"),_camera.bind(current))
	_button(box,"back",K.line("back"),_back)
	_focus("keep")


func _keep() -> void:
	if not snapshot.is_empty():
		if page!="review" or not ALBUM.capture(current,snapshot.pid,snapshot.pick,week,aim):
			hint.text=K.line("error")
			return
		var completed := not ALBUM.reverse(snapshot,week).is_empty()
		AudioManager.play("document_stamp" if completed else "ink_move",-7)
		if completed and BGMPlayer._music_mode=="ambient" and BGMPlayer._current_key=="" and BGMPlayer.activity_ambience_key()=="" and not BGMPlayer._is_ending:
			print_music=true
			BGMPlayer.play_punctuation("wonder")
		_open_book(snapshot.code)
		return
	if not K.photograph(current,aim):
		hint.text = K.line("error")
		return
	_album(current)


# Leave the guide in the tree, hidden. Returning to the viewfinder must not
# revisit a shop, charge the wallet, change companions or advance the receipt.
func _on_snapshot(id: String, pid: String, pick: String) -> void:
	if page!="travel" or pick not in ALBUM.SIDES or ALBUM.choice(id,pid,week)!=pick: return
	if pid!="" and K.partner(week)!=pid: return
	snapshot={"week":week,"id":id,"pid":pid,"pick":pick,"code":ALBUM.key(id,pid,pick)}
	trip.hide()
	if ALBUM.read(snapshot.code,week).is_empty(): _camera(id)
	else: _open_book(snapshot.code)


func _restore_trip() -> void:
	_end_print_music()
	var old := snapshot
	snapshot={}
	for node in get_children():
		if node!=trip:
			remove_child(node)
			node.queue_free()
	set_process(false)
	page="travel"
	items.clear()
	trip.show()
	if old.id=="noodle": trip._shop()
	else: trip._out(old.id,old.pid)
	if trip.items.has("souvenir"): trip.items.souvenir.grab_focus()


func _scrapbooks(focus := "") -> void:
	var shared:=TRAILS.total(week)
	if shared==0:
		_open_book()
		return
	section=8
	_begin("shelves")
	_portrait()
	_desk()
	var box:=_card(ALBUM.line("title"))
	var n:=ALBUM.pages(week).size()
	_button(box,"street",ALBUM.line("street")+"    %d"%n,_open_book,n>0)
	_button(box,"trails",TRAILS.t("title")+"    %d"%shared,_past_trips,n==0)
	_button(box,"back",K.line("back"),_back)
	_focus(focus if focus!="" else ("trails" if n==0 else "street"))


func _past_trips() -> void:
	_begin("past_trips")
	var view:=preload("res://scenes/ui/SeoulTrailView.gd").new()
	view.week=week
	view.archive_only=true
	view.closed.connect(_scrapbooks.bind("trails"))
	add_child(view)


func _open_book(code := "") -> void:
	if snapshot.is_empty(): section=8
	prints=ALBUM.pages(week)
	print_index=0
	for i in prints.size():
		if prints[i].code==code: print_index=i
	_show_print()


func _turn_page(delta: int) -> void:
	if prints.size()<2: return
	print_index=posmod(print_index+delta,prints.size())
	_show_print("prev" if delta<0 else "next")


func _show_print(active := "") -> void:
	_begin("folio")
	var taken := "" if prints.is_empty() else ALBUM.date(prints[print_index].week)
	var box := _card(ALBUM.line("title"),false,taken)
	if prints.is_empty():
		_portrait()
		_text(box,ALBUM.line("empty"),22,TEXT)
		_button(box,"walk",K.line("walk"),_travel,true)
		_button(box,"back",K.line("back"),_back)
		_focus("walk")
		return
	var row := prints[print_index]
	var other := ALBUM.reverse(row,week)
	var pinned := ALBUM.pinned(week)
	var framed: bool=pinned.get("code","") in [row.code,other.get("code","-")]
	_print_mount(row,other)
	var count := ALBUM.paired_count(prints,week)
	var head := "%02d / %02d" % [print_index+1,prints.size()]
	_text(box,head+"     ·     "+ALBUM.line("duos")+"   %d / %d"%[count,ALBUM.SUBJECTS.size()],18,GOLD)
	_text(box,ALBUM.place(row.id)+"    ·    "+ALBUM.who(row.pid),24,TEXT,true)
	_text(box,K.WALKS.line(row.id+row.pick),19,MUTED)
	_text(box,ALBUM.quote(row),22,TEXT)
	hint=_text(box,ALBUM.advice(row,week,not other.is_empty(),framed),18,GOLD)
	if snapshot.is_empty() and other.is_empty() and ALBUM.available(row,week):
		var go := ALBUM.line("revisit")+"   ·   "+ALBUM.place(row.id)
		_button(box,"revisit",go,_revisit.bind(row),true)
	if prints.size()>1:
		var arrows := _row(box)
		_button(arrows,"prev","‹   "+ALBUM.line("prev"),_turn_page.bind(-1))
		_button(arrows,"next",ALBUM.line("next")+"   ›",_turn_page.bind(1))
	_button(box,"pin",ALBUM.line("remove" if framed else "pin"),_display.bind("" if framed else row.code),not framed and not items.has("revisit"))
	if not snapshot.is_empty():
		_button(box,"home",ALBUM.line("room"),_home,framed)
	_button(box,"back",ALBUM.line("back") if not snapshot.is_empty() else K.line("back"),_back)
	if active.is_empty():
		active="pin"
		if items.has("revisit"): active="revisit"
		elif framed: active="home" if items.has("home") else "back"
	_focus(active)


func _revisit(row: Dictionary) -> void:
	var live := ALBUM.read(row.code,week)
	if not ALBUM.available(live,week): return
	_travel()
	trip.revisit(live)


func _display(code: String) -> void:
	if ALBUM.pin(code,week): _show_print()
	else: hint.text=K.line("error")


func _photo_panel(parent: Control, paper: Color, padding: int) -> PanelContainer:
	var panel := PanelContainer.new()
	var mount := UIStyle.beat_surface(paper,Vector4.ONE*padding)
	mount.shadow_size=9
	mount.shadow_offset=Vector2(2,5)
	mount.shadow_color=Color(0,0,0,.41)
	UIStyle.override_stylebox(panel,"panel",mount)
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _print_mount(row: Dictionary, other: Dictionary) -> void:
	var page_mount := _photo_panel(self,BRAND.PAPER,15)
	_position(page_mount,.044,.12,.492,.862)
	var layout := VBoxContainer.new()
	UIStyle.override_constant(layout,"separation",9)
	page_mount.add_child(layout)
	var heading := _text(layout,K.WALKS.line(row.id),21,BRAND.INK_HEX,true)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var panorama := _picture(layout,K.WALKS.picture(row.id))
	panorama.size_flags_vertical=SIZE_EXPAND_FILL
	panorama.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var row_box := _row(layout)
	row_box.custom_minimum_size.y = 174 if other.is_empty() else 222
	var entries := [row] if other.is_empty() else [row,other]
	if not other.is_empty() and other.week<row.week: entries.reverse()
	for entry in entries:
		var slot := VBoxContainer.new()
		slot.size_flags_horizontal=SIZE_EXPAND_FILL
		row_box.add_child(slot)
		var print_image := _picture(slot,ALBUM.crop(entry.id,entry.pos))
		print_image.size_flags_vertical=SIZE_EXPAND_FILL
		_border(print_image,K.ornament("border"))
		var separator := "   " if other.is_empty() else "\n"
		var label := _text(slot,ALBUM.date(entry.week)+separator+ALBUM.line(entry.id+entry.pick),16,BRAND.INK_HEX,entry.code==row.code)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if not other.is_empty():
		var seal := Control.new()
		page_mount.add_sibling(seal)
		_position(seal,.42,.083,.514,.233)
		seal.mouse_filter=MOUSE_FILTER_IGNORE
		seal.draw.connect(_stamp.bind(seal,row.id))


func _stamp(seal: Control, id: String) -> void:
	var center := seal.size*.5
	var radius := minf(center.x,center.y)-5
	var ink := BRAND.PAPER
	seal.draw_circle(center,radius,Color("893d31"))
	seal.draw_arc(center,radius-4,0,TAU,64,ink,1.8,true)
	for tick in 24:
		var v := Vector2.from_angle(TAU*tick/24)
		seal.draw_line(center+v*(radius-8),center+v*(radius-11),ink,1.4,true)
	var font := seal.get_theme_default_font()
	seal.draw_string(font,center+Vector2(-radius,1),"SEOUL",HORIZONTAL_ALIGNMENT_CENTER,2*radius,14,ink)
	seal.draw_string(font,center+Vector2(-radius,21),"%02d"%(1+K.WALKS.CARDS.find(id)),HORIZONTAL_ALIGNMENT_CENTER,2*radius,19,ink)


const TRAILS := preload("res://systems/SeoulTrails.gd")


func _desk() -> void:
	var original := K.pinned()
	var row := ALBUM.pinned(week)
	var course := TRAILS.display(week)
	var mounted := not row.is_empty() or not course.is_empty()
	if original=="" and not mounted: return
	var both := original!="" and mounted
	if original!="":
		var frame := _photo_panel(self,Color(BRAND.INK,.93),7)
		_position(frame,.052,.762,.207 if both else .231,.952)
		var layout := VBoxContainer.new()
		frame.add_child(layout)
		var photo := _picture(layout,K.picture(original))
		photo.size_flags_vertical=SIZE_EXPAND_FILL
		if original in P.PHOTOS: photo.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_border(photo,K.ornament("border"))
		_text(layout,_caption(original),16,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if not mounted: return
	var other := {} if row.is_empty() else ALBUM.reverse(row,week)
	var stand := _photo_panel(self,Color(BRAND.INK,.93),7)
	_position(stand,.217 if both else .052,.762,.464 if both else .299,.952)
	var mount := VBoxContainer.new()
	stand.add_child(mount)
	var pictures := _row(mount)
	pictures.size_flags_vertical=SIZE_EXPAND_FILL
	if not course.is_empty():
		var first:=course[0]
		var letter:=TRAILS.note(first.pid,first.route,week)
		var cells: Array=[first.side,-1,course[1].side]
		if not letter.is_empty(): cells=[letter.side]
		for cell in cells:
			var art:=_picture(pictures,TRAILS.image(first.route,cell,first.week if cell!=course[1].side else course[1].week))
			art.size_flags_horizontal=SIZE_EXPAND_FILL
			art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			_border(art,K.ornament("border"))
		var heading:=TRAILS.t("title") if letter.is_empty() else TRAILS.address(first.route,letter.side)
		var caption:=heading+"   ·   "+ALBUM.who(first.pid)
		_text(mount,caption,16,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		return
	var entries := [row] if other.is_empty() else [row,other]
	if not other.is_empty() and other.week<row.week: entries.reverse()
	for entry in entries:
		var image := _picture(pictures,ALBUM.crop(entry.id,entry.pos))
		image.size_flags_horizontal=SIZE_EXPAND_FILL
		_border(image,K.ornament("border"))
	var text := ALBUM.place(row.id)+"   ·   "+ALBUM.who(row.pid)
	_text(mount,text,16,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER


func _caption(id: String) -> String:
	if id in P.PHOTOS: return P.line(id)
	if id in K.WALKS.CARDS: return K.WALKS.line(id)
	return K.line(id) if id in K.SUBJECTS or id=="seoulMap" else K.PRINTS.label(id+"Title")


func _album(new_id := "") -> void:
	section = 2 if new_id == "" else 4
	_begin("album")
	track = K.album()
	var box := _card(ALBUM.line("shelf"))
	if track.is_empty():
		_text(box,K.line("empty"),20,MUTED)
		_button(box,"walk",K.line("photoWalk"),_places,true)
		_button(box,"back",K.line("back"),_back)
		_focus("walk")
		return
	if new_id != "": album_index = track.find(new_id)
	view = _picture(self,null)
	_position(view,.04,.13,.53,.87)
	_border(view,K.ornament("border"))
	sign = _text(box,"",23,TEXT,true)
	hint = _text(box,"",19,GOLD)
	hint.custom_minimum_size.y = 42
	var row := _row(box)
	_button(row,"prev","←",_browse.bind(-1))
	_button(row,"next","→",_browse.bind(1))
	save_button = _button(box,"pin","",_frame,true)
	if new_id != "": _button(box,"walk",K.line("photoWalk"),_choose_subject.bind(place_index))
	_button(box,"back",K.line("back"),_back)
	_browse(0)
	if new_id != "": hint.text = K.line("kept")
	_focus("walk" if new_id != "" else "pin")


func _browse(delta: int) -> void:
	album_index = posmod(album_index+delta,track.size())
	var id := track[album_index]
	view.texture = K.picture(id)
	view.queue_redraw()
	sign.text = "%02d / %02d     %s" % [album_index+1,track.size(),_caption(id)]
	var framed := id == K.pinned()
	hint.text = K.line("framed") if framed else ""
	save_button.text = K.line("remove" if framed else "frame")
	items.prev.disabled = track.size() == 1
	items.next.disabled = track.size() == 1


func _frame() -> void:
	var id := track[album_index]
	if K.pin("" if K.pinned() == id else id):
		_browse(0)
	else:
		hint.text = K.line("error")


func _lover() -> void:
	partner = K.partner(week)
	if partner.is_empty():
		_home()
		return
	section = 3
	_begin("lover")
	look = K.outfit()
	var styles := K.styles(partner)
	var have := styles.filter(func(id): return K.owned(partner,id)).size()
	var kept := styles.filter(func(id): return not K.memory(partner,id).is_empty()).size()
	var box := _card(K.line(partner)+"    ·    %d / %d" % [have,styles.size()],true)
	box.add_theme_constant_override("separation",8)
	view = _picture(self,null)
	_position(view,.015,.015,.48,1)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",5)
	box.add_child(grid)
	for id in K.styles(partner):
		var btn := _button(grid,id,"",_preview.bind(id))
		btn.custom_minimum_size = Vector2(250,47)
		btn.add_theme_font_size_override("font_size",18)
	sign = _text(box,"",20,GOLD,true)
	hint = _text(box,"",19,TEXT)
	hint.custom_minimum_size.y = 72
	save_button = _button(box,"apply","",_apply_style,true)
	var row := _row(box)
	row.name = "StudioLinks"
	_button(row,"studio",K.line("pair"),_studio)
	_button(row,"memory",K.line("pairSee")+"   %d/%d" % [kept,styles.size()],_studio.bind(true))
	_button(box,"back",K.line("back"),_back)
	_preview(K.selected(partner))
	_focus(suit)


func _preview(id: String) -> void:
	suit = id
	view.texture = ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(id,week))
	var worn := K.selected(partner)
	var price := K.price(partner,id)
	var owned := K.owned(partner,id)
	var styles := K.styles(partner)
	for key in styles:
		var badge := "✓  " if key == worn else ("◇  " if not K.owned(partner,key) else "")
		items[key].text = badge + K.line(key)
	sign.text = K.line(id)
	hint.text = K.line("tryLook")+"\n"+K.line(suit+"Set")
	save_button.visible = id != worn and (owned or price > 0)
	save_button.disabled = false
	items.studio.visible = owned and id == worn
	items.memory.visible = not K.memory(partner,id).is_empty()
	items.memory.get_parent().visible = items.memory.visible or items.studio.visible
	if owned:
		save_button.text = K.line("wear")
		if id == worn: sign.text += "    ·    "+K.line("worn")
	elif id in F.GIFTS:
		save_button.visible = false
		hint.text = F.line("shop"+str(F.GIFTS[id]))+"    ·    "+LocaleManager.format_whole_won(price)
	elif price > 0:
		sign.text += "    ·    "+LocaleManager.format_whole_won(price)
		save_button.text = K.line("give")
		var cash := roundi(GameState.get_available_cash())
		hint.text = K.line("available")+"    "+LocaleManager.format_whole_won(cash)
		if cash < price:
			hint.text += "\n"+K.line("short")
			save_button.disabled = true
	else:
		hint.text = K.line(["riverSet","trainSet","eightSet"][styles.find(id)-3])


func _apply_style() -> void:
	if K.partner(week) != partner:
		_home()
		return
	var price := K.price(partner,suit)
	if price <= 0:
		_equip()
		return
	_begin("confirm")
	var art := ImageRegistry.load_texture(ImageRegistry.get_portrait_for_turn(suit,week))
	_position(_picture(self,art),.015,.015,.48,1)
	var box := _card(K.line(suit),true)
	var cash := roundi(GameState.get_available_cash())
	_text(box,K.line("giftCost")+"    "+LocaleManager.format_whole_won(price),24,GOLD,true)
	_text(box,K.line("available")+"    "+LocaleManager.format_whole_won(cash),20)
	_text(box,K.line("after")+"    "+LocaleManager.format_whole_won(cash-price),22,TEXT,true)
	hint = _text(box,K.line("giftWarn"),19,MUTED)
	_button(box,"decline",K.line("decline"),_back)
	_button(box,"give",K.line("give"),_buy,true)
	_focus("decline")


func _buy() -> void:
	if not K.buy(partner,suit,week):
		hint.text = K.line("error")
		return
	_equip()


func _equip() -> void:
	if not K.choose(partner,suit):
		hint.text = K.line("error")
		return
	_lover()
	hint.text = K.line(suit+"Set")
	_focus("studio")


func _studio(saved := false) -> void:
	if K.partner(week)!=partner or not K.owned(partner,suit):
		_home()
		return
	var shot := K.memory(partner,suit)
	if saved and shot.is_empty(): return
	_begin("studio")
	var box := _card(K.line("pairSee" if saved else "pair"),true)
	if saved:
		var month := int(shot.week)/4-1
		box.get_child(0).text = F.line("kept") % [month/12+1,month%12+1]
	view = _picture(self,null)
	_position(view,.032,.085,.472,.915)
	_text(box,K.line(suit),22,TEXT,true)
	sign = _text(box,"",21,GOLD)
	pose = int(shot.get("pose",0))
	_cycle(0, int(shot.week) if saved else week)
	if saved:
		var caption := F.line(suit+"Alt") if pose==0 and suit in F.GIFTS else K.line(suit+"Line")
		_text(box,caption,19,TEXT)
		if suit == K.selected(partner): _button(box,"new",K.line("pairNew"),_studio)
	else:
		var row := _row(box)
		_button(row,"prev","←",_cycle.bind(-1))
		_button(row,"next","→",_cycle.bind(1))
		hint = _text(box,K.line("pairGuide"),19,MUTED)
		_button(box,"print",K.line("pairSave" if shot.is_empty() else "pairReplace"),_print_pair,true)
	_button(box,"back",K.line("back"),_back)
	_focus("back" if saved else "next")


func _cycle(step: int, taken_at: int = -1) -> void:
	pose = posmod(pose+step,2)
	sign.text = "%02d / 02    " % (pose+1)+K.line(suit+"Set")
	view.texture = K.print_for(partner,suit,pose, taken_at if taken_at > 0 else week)


func _print_pair() -> void:
	if not K.pair_photo(partner,suit,pose,week):
		hint.text = K.line("error")
		return
	_studio(true)


func _back() -> void:
	if not snapshot.is_empty() and page in ["camera","review","folio"]:
		_restore_trip()
		return
	match page:
		"folio":
			if TRAILS.total(week)>0: _scrapbooks("street")
			else: _home()
		"thread": _contacts(phone_start)
		"payVisit": _thread(phone_person)
		"confirmPrint":
			_thread(phone_person)
			if items.has(print_focus): _focus(print_focus)
		"contacts": _home()
		"notebooks":
			_records()
			_focus("locals")
		"prizes":
			if from_records >= 0:
				_records(from_records)
				_focus("prizes")
			else:
				_home()
		"home":
			hide()
			finished.emit()
			queue_free()
		"camera","review": _choose_subject(place_index)
		"subjects","album":
			if visiting: _travel(true)
			elif page=="subjects": _places()
			else: _home()
		"confirm","studio":
			var prior := suit
			_lover()
			if items.has(prior):
				_preview(prior)
				_focus(prior)
		_: _home()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or page in ["travel","past_trips"]: return
	if page=="confirmPrint":
		var click: bool=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed
		if (click and event.double_click) or ((click or event.is_action_pressed("ui_accept",true)) and Time.get_ticks_msec()<print_ready_ms):
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if page=="folio" and prints.size()>1:
		for direction in ["ui_left","ui_right"]:
			if event.is_action_pressed(direction):
				get_viewport().set_input_as_handled()
				_turn_page(-1 if direction=="ui_left" else 1)
				return
	if page != "camera": return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_shoot()
	elif ControllerHints.secondary_pressed(event):
		get_viewport().set_input_as_handled()
		_guide()
	elif event is InputEventJoypadMotion or event.is_action("ui_left") or event.is_action("ui_right") or event.is_action("ui_up") or event.is_action("ui_down"):
		get_viewport().set_input_as_handled()
		if not event is InputEventJoypadMotion:
			for i in 4:
				if event.is_action_pressed(["ui_left","ui_up","ui_right","ui_down"][i]):
					_move(aim+[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN][i]*.04)


func _process(delta: float) -> void:
	if page != "camera" or not is_visible_in_tree(): return
	var move := Input.get_vector("ui_left","ui_right","ui_up","ui_down",.38)
	if move.length_squared() == 0:
		holding = 0
		return
	holding += delta
	if holding >= .18 or absf(move.x) < .99 and absf(move.y) < .99:
		_move(aim+move*minf(delta,.05)*.42)


func _reward_button(row: Control, source: int) -> void:
	var total := K.unseen().size()
	var label := P.line("prizes")+("   +%d" % total if total > 0 else "")
	_button(row,"prizes",label,_open_prizes.bind(source),total > 0)


func _open_prizes(source: int) -> void:
	from_records = source
	if source < 0: section = 6
	var fresh := K.unseen()
	for i in P.TABS.size():
		for id in P.group(i):
			if id in fresh:
				_prizes(i,id)
				return
	_prizes(prize_tab,prize_id)


func _prizes(tab: int, preferred := "") -> void:
	_begin("prizes")
	prize_tab = tab
	var group := P.group(tab)
	var fresh := K.unseen()
	var box := _card(P.line("prizes")+"     %d / %d" % [P.owned(K.state()).size(),P.GOALS.size()],true)
	box.add_theme_constant_override("separation",7)
	var nav := _row(box)
	for i in P.TABS.size():
		var name_key: String = P.TABS[i]
		var has_new := P.group(i).any(func(id): return id in fresh)
		var btn := _button(nav,name_key,P.line(name_key)+(" +" if has_new else ""),_prizes.bind(i),i==tab)
		btn.add_theme_font_size_override("font_size",17)
		btn.custom_minimum_size.y = 46
	var selected: String = preferred if preferred in group else group[0]
	for id in group:
		if preferred == "" and id in fresh:
			selected = id
			break
	for id in group:
		var unlocked := P.earned(id,K.state())
		var prefix := "◇   "
		if unlocked: prefix = "✓   " if _using(id) else ("+   " if id in fresh else "")
		var option := _button(box,id,prefix+P.line(id),_apply_prize.bind(id),_using(id))
		option.custom_minimum_size.y = 46
		option.add_theme_font_size_override("font_size",19)
		if not unlocked: option.add_theme_color_override("font_color",Color(MUTED))
		option.focus_entered.connect(_inspect.bind(id))
	var row := _row(box)
	save_button = _button(row,"use","",_apply_current,true)
	_button(row,"back",K.line("back"),_back)
	prize_preview = Control.new()
	prize_preview.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(prize_preview)
	_position(prize_preview,.015,.01,.49,.68)
	var panel := PanelContainer.new()
	UIStyle.beat_panel(panel,Color(BRAND.INK,.96),Vector4(22,17,22,17))
	add_child(panel)
	_position(panel,.035,.68,.47,.95)
	prize_detail = VBoxContainer.new()
	prize_detail.add_theme_constant_override("separation",7)
	for i in P.TABS.size():
		var button: Button = items[P.TABS[i]]
		button.focus_neighbor_left = button.get_path_to(items[P.TABS[posmod(i-1,P.TABS.size())]])
		button.focus_neighbor_right = button.get_path_to(items[P.TABS[(i+1)%P.TABS.size()]])
		button.focus_neighbor_bottom = button.get_path_to(items[group[0]])
	var first: Button = items[group[0]]
	first.focus_neighbor_top = first.get_path_to(items[P.TABS[tab]])
	panel.add_child(prize_detail)
	_focus(selected)
	if not K.see_group(tab): hint.text = K.line("error")


func _using(id: String) -> bool:
	if id in P.PHOTOS: return id == K.pinned()
	if id in P.TITLES: return id == K.ornament("badge")
	if id in P.BORDERS: return id == K.ornament("border")
	return id in K.outfit()


func _goal(id: String) -> String:
	var key: String = P.GOALS[id][0]
	var target := P.display_target(id)
	var idx := R.METRICS.find(key.left(-1))
	if idx >= 0:
		var stage := int(key.right(1))+1
		var district := GUIDE.CITY.line(GUIDE.CITY.IDS[idx])
		return district+"   ·   "+P.line("level") % stage+"   ·   "+P.line("noHint")+"\n"+P.line(R.METRICS[idx]) % target
	if key in ["casino","trading","crew"]: return P.line(key)
	var lead := K.WALKS.line(key)+"   ·   "
	if key == "distance": return lead+P.line(key) % target
	if key in R.SHIFTS: return lead+P.line("streak") % target
	if key in R.TRAINING: return lead+P.line("train") % target
	return lead+P.line("profit")


func _apply_current() -> void:
	_apply_prize(prize_id)


func _apply_prize(id: String) -> void:
	if id != prize_id: _inspect(id)
	if not P.earned(id,K.state()) or (prize_tab == 0 and _using(id)): return
	if not K.apply_prize(id):
		hint.text = K.line("error")
		return
	AudioManager.play("success",-8)
	_prizes(prize_tab,id)


func _inspect(id: String) -> void:
	prize_id = id
	for container in [prize_preview,prize_detail]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	var unlocked := P.earned(id,K.state())
	var used := _using(id)
	var status := "used" if used else ("held" if unlocked else "locked")
	save_button.add_theme_color_override("font_disabled_color",Color(MUTED))
	save_button.disabled = not unlocked or (used and prize_tab == 0)
	var verb := "off" if used else "use"
	save_button.text = P.line("used" if used and prize_tab == 0 else verb)
	if prize_tab == 3: save_button.text = K.line("remove" if used else "frame")
	_text(prize_detail,P.line(id)+"   ·   "+P.line(status),22,GOLD,true)
	_text(prize_detail,_goal(id),18,TEXT)
	hint = _text(prize_detail,P.line("view")+"    "+P.progress(id,K.state()),18,MUTED)
	if not unlocked:
		# An absent attempt is never a zero-swap win. A shorter solution is better.
		var goal: int = P.GOALS[id][1]
		var score := P.value(id,K.state())
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 6
		bar.max_value = 1.0
		bar.value = float(goal)/score if P.GOALS[id][0].begins_with("swaps") and score > 0 else float(score)/goal
		for key in ["background","fill"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(GOLD) if key == "fill" else Color("443f38")
			bar.add_theme_stylebox_override(key,style)
		prize_detail.add_child(bar)
	if prize_tab in [0,2]:
		var model := PORTRAIT.new()
		var outfit := K.outfit()
		prize_preview.add_child(model)
		model.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		model.show_look(week,id if id in P.CLOTH else outfit[0],id if id in P.LENSES else outfit[1])
		if prize_tab == 2:
			_nameplate(prize_preview,id)
			_text(prize_detail,P.line("badgeNote"),16,MUTED)
	else:
		var preview := K.picture(id) if prize_tab == 3 else K.picture(K.pinned())
		if prize_tab == 1:
			if preview == null: preview = ImageRegistry.load_texture(ImageRegistry.get_background("current_housing"))
			_text(prize_detail,P.line("borderNote"),16,MUTED)
		if preview:
			var photo := _picture(prize_preview,preview)
			_position(photo,.07,.1,.93,.95)
			_border(photo,id if prize_tab == 1 else K.ornament("border"))
		else:
			var placeholder := PanelContainer.new()
			UIStyle.beat_panel(placeholder,Color(BRAND.INK,.76),Vector4(24,24,24,24))
			prize_preview.add_child(placeholder)
			_position(placeholder,.07,.2,.93,.85)
			var index := P.PHOTOS.find(id)+1
			var number := _text(placeholder,P.line("prints")+"    %02d / %02d" % [index,P.PHOTOS.size()],19,MUTED)
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			placeholder.draw.connect(_empty_photo.bind(placeholder))


func _empty_photo(card: Control) -> void:
	var trim := Color(GOLD,.42)
	card.draw_rect(Rect2(Vector2.ZERO,card.size).grow(-10),trim,false,1)
	var center := card.size/2-Vector2(0,43)
	card.draw_arc(center,10,PI,TAU,18,Color(GOLD),2.5,true)
	card.draw_rect(Rect2(center-Vector2(14,0),Vector2(28,20)),Color(GOLD),false,2.5)
	card.draw_circle(center+Vector2(0,9),2.7,Color(GOLD),true,-1,true)


func _nameplate(parent: Control,id: String) -> void:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	UIStyle.beat_panel(panel,Color(BRAND.INK,.93),Vector4(18,12,18,12))
	if parent == self:
		var top := .662 if K.pinned()!="" or not ALBUM.pinned(week).is_empty() or not TRAILS.display(week).is_empty() else .82
		_position(panel,.052,top,.464,top+.084)
	else: _position(panel,.1,.80,.90,.94)
	var name_text := LocaleManager.localize_player_name(str(GameState.player_name))
	var title := TITLE_BOOK.active_name() if parent==self else ""
	var plate := P.line(id) if id!="" else ""
	if not title.is_empty():
		plate=title if plate.is_empty() else plate+"   ·   "+title
	var decorated:=parent==self and K.lapel() in [F.SUNSET,F.SKYLINE]
	if decorated:
		panel.draw.connect(preload("res://scenes/ui/EveningInsignia.gd").plate.bind(panel,K.lapel()))
	var label := UIStyle.make_label(name_text if plate.is_empty() else plate+"    /    "+name_text,21,GOLD,true)
	label.name="RoomNameplate"
	panel.add_child(label)
	label.size_flags_vertical=Control.SIZE_EXPAND_FILL
	preload("res://scenes/ui/RoomMenu.gd")._fit(label,430 if decorated else 475,21)
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


# Draw against the fitted texture, not its letterbox. Use the same moulding
# in the catalogue, the album and the small print in the room.
func _border(photo: TextureRect,id: String) -> void:
	if id not in P.BORDERS: return
	photo.draw.connect(_draw_frame.bind(photo,id))


func _draw_frame(photo: TextureRect,id: String) -> void:
	if not photo.texture: return
	var source := photo.texture.get_size()
	var extent := source * minf(photo.size.x/source.x,photo.size.y/source.y)
	var rect := Rect2((photo.size-extent)/2,extent)
	var palette := {"linen":["c6b698","fff2d9"],"brass":["815629","efc273"],"rose":["672f26","b66b4f"],"night":["23334c","8ac6c7"]}
	var edge := Color(palette[id][0])
	var trim := Color(palette[id][1])
	var width := maxf(3,minf(extent.x,extent.y)*(.043 if id=="linen" else .026))
	photo.draw_rect(rect.grow(-width*.5),edge,false,width)
	photo.draw_rect(rect.grow(-width*.85),trim,false,maxf(1,width*.16))
	photo.draw_rect(rect.grow(-.65),trim.darkened(.24),false,1.3)
	if id == "night" or id == "brass":
		for x in [-1,1]:
			for y in [-1,1]:
				var corner := rect.get_center()+Vector2(x,y)*(extent-Vector2.ONE*width)/2
				if id == "night":
					var right := Vector2(-x,0)*width
					var down := Vector2(0,-y)*width
					for axis in [right,down]:
						var crossbar: Vector2 = axis.orthogonal()*.30
						for i in 2:
							var stem: Vector2 = corner+axis*i*1.55
							var leaf := PackedVector2Array([stem,stem+axis*.55+crossbar,stem+axis*1.44,stem+axis*.55-crossbar])
							photo.draw_polygon(leaf,PackedColorArray([trim,Color("ede7c8"),Color("65908e"),Color("aaa0bc")]))
						photo.draw_line(corner+axis*3.3,corner+axis*5.5,trim,maxf(1,width*.13),true)
				else:
					photo.draw_line(corner,corner-Vector2(x,0)*width*3,trim,width*.32)
					photo.draw_line(corner,corner-Vector2(0,y)*width*3,trim,width*.32)


func _notebooks(active: int=-1) -> void:
	_begin("notebooks")
	var box:=_card(GUIDE.LOCALS.line("journal"),true)
	UIStyle.override_constant(box,"separation",7)
	var panel:=_photo_panel(self,BRAND.PAPER,19)
	_position(panel,.038,.135,.471,.865)
	var marks:=Control.new()
	marks.mouse_filter=MOUSE_FILTER_IGNORE
	panel.add_child(marks)
	marks.draw.connect(_draw_bookmarks.bind(marks))
	_text(box,GUIDE.LOCALS.line("rules"),18,MUTED)
	var selected:=GUIDE.LOCALS.cover(week)
	var first:="back"
	var row: HBoxContainer
	for i in 12:
		if i%2==0: row=_row(box)
		var id: String=GUIDE.LOCALS.SPOTS[i]
		var data:=GUIDE.LOCALS.history(i,week)
		var best: int=data.get("best",0)
		var name_text:="%02d   "%(i+1)+GUIDE.LOCALS.title(i)
		var score: String=GUIDE.LOCALS.line("best")%best if best else ("1 / 2" if not data.is_empty() and not data.second else "—")
		if not GUIDE.LOCALS.open(i,week): score=K.WALKS.line("year")%(i/2)
		var button:=_button(row,id,("✓ " if i==selected else "")+name_text+"   "+score,_set_cover.bind(i))
		button.disabled=not GUIDE.LOCALS.regular(i,week)
		UIStyle.override_color(button,"font_disabled_color",Color(MUTED))
		UIStyle.override_stylebox(button,"disabled",UIStyle.beat_surface(Color(BRAND.INK,.76),Vector4(6,4,6,4)))
		button.custom_minimum_size.y=49
		UIStyle.override_font_size(button,"font_size",17)
		if not button.disabled and first=="back": first=id
	hint=_text(box,GUIDE.LOCALS.line("change"),17,GOLD)
	_button(box,"back",K.line("back"),_back)
	_focus(GUIDE.LOCALS.SPOTS[active] if active>=0 else first)


func _set_cover(i: int) -> void:
	if GUIDE.LOCALS.display(-1 if i==GUIDE.LOCALS.cover(week) else i,week):
		_notebooks(i)
	else: hint.text=K.line("error")


func _draw_bookmarks(marks: Control) -> void:
	var span:=marks.size/Vector2(3,4)
	for i in 12:
		var at:=span*(Vector2(i%3,i/3)+Vector2(.5,.5))
		GUIDE.ALLEY.seal(marks,i,at,span.y*.43,GUIDE.LOCALS.regular(i,week))
