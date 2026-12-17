extends RefCounted
## One button per destination. The map, glyphs and captions never own focus.
const K := preload("res://systems/EveningKeepsakes.gd")
const C := preload("res://systems/SeoulOuting.gd")
const A := preload("res://systems/SeoulAlbum.gd")
const PHONE := preload("res://systems/MonthVisits.gd")
const BRAND := preload("res://assets/branding/GangnamPalette.gd")
const TRAILS := preload("res://systems/SeoulTrails.gd")
const LOCALS := preload("res://systems/SeoulLocals.gd")
const WORDS := preload("res://locale/seoul_locals.json")
const ORDER := ["dress","walk","album","lover","camera","records","prizes","contacts","folio"]


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


static func build(room) -> void:
	var panel := PanelContainer.new()
	room.add_child(panel)
	UIStyle.beat_panel(panel,Color(BRAND.INK,.953),Vector4(30,25,30,22))
	room._position(panel,.496,.052,.967,.948)
	var column := VBoxContainer.new()
	UIStyle.override_constant(column,"separation",10)
	panel.add_child(column)
	var header: HBoxContainer=room._row(column)
	var heading := UIStyle.make_label(K.line("room"),34,room.TEXT,true)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var date := UIStyle.make_label(room.stamp+"    /    "+C.line("free"),18,room.GOLD)
	date.clip_text=false
	header.add_child(date)
	var rows := [["walk"]]
	var map := _tile(room,column,"walk",K.line("walk"),LOCALS.line("secret")+"   %d / 12"%LOCALS.total(room.week),room._travel)
	map.custom_minimum_size.y=122
	var pid := K.partner(room.week)
	var contacts := PHONE.roster(room.week)
	var tally := K.collection()
	var wear: HBoxContainer=room._row(column)
	_tile(room,wear,"dress",K.line("wardrobe"),"%d / %d"%[tally.x,tally.y],room._dress)
	rows.append(["dress"])
	if pid!="":
		_tile(room,wear,"lover",K.line(pid),K.line(K.selected(pid)),room._lover)
		rows.back().append("lover")
	var browse: HBoxContainer=room._row(column)
	rows.append([])
	if not contacts.is_empty():
		var fresh := contacts.filter(func(id): return PHONE.offer(id,room.week)!="").size()
		var status := PHONE.line("new")+"  "+str(fresh) if fresh else (line("person") if contacts.size()==1 else line("people")%contacts.size())
		_tile(room,browse,"contacts",PHONE.line("contacts"),status,room._contacts,fresh>0)
		rows.back().append("contacts")
	_tile(room,browse,"camera",K.line("photoWalk"),A.line("street")+"   %d / %d"%[K.walk_ids().size(),K.SUBJECTS.size()],room._places)
	rows.back().append("camera")
	var photos: HBoxContainer=room._row(column)
	_tile(room,photos,"album",A.line("shelf"),line("all")+"  ·  "+_count(K.album().size()),room._album)
	_tile(room,photos,"folio",A.line("title"),line("now")+"  ·  "+_count(A.pages(room.week).size()+TRAILS.total(room.week)),room._scrapbooks)
	rows.append(["album","folio"])
	var records: HBoxContainer=room._row(column)
	var unseen := K.unseen().size()
	var progress := line("fresh")%unseen if unseen else "%d / %d"%[K.P.owned(K.state()).size(),K.P.GOALS.size()]
	_tile(room,records,"records",K.WALKS.line("records"),line("stats"),room._records)
	_tile(room,records,"prizes",K.P.line("prizes"),progress,room._open_prizes.bind(-1),unseen>0)
	rows.append(["records","prizes"])
	var footer: HBoxContainer=room._row(column)
	UIStyle.override_constant(footer,"separation",12)
	var book:=preload("res://scenes/ui/TitleBook.gd")
	var titles: Button=room._button(footer,"titles",book.word("titles")+"   %d / %d"%[MetaProgression.get_unlocked_titles().size(),MetaProgression.ALL_TITLES.size()],room._titles)
	UIStyle.override_font_size(titles,"font_size",18)
	var back: Button=room._button(footer,"bill",ControllerHints.east()+"    "+K.line("bill"),room._back)
	back.size_flags_horizontal=Control.SIZE_SHRINK_END
	back.custom_minimum_size.x=235
	UIStyle.override_font_size(back,"font_size",18)
	rows.append(["titles","bill"])
	_neighbors(room.items,rows)
	var active: String=ORDER[room.section]
	room._focus(active if room.items.has(active) else "walk")


static func _count(total: int) -> String:
	return line("one") if total==1 else line("photos")%total


static func _neighbors(items: Dictionary, rows: Array) -> void:
	for i in rows.size():
		for j in rows[i].size():
			var b: Button=items[rows[i][j]]
			for axis in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
				var y:=clampi(i+int(axis==SIDE_BOTTOM)-int(axis==SIDE_TOP),0,rows.size()-1)
				var x:=clampi(j+int(axis==SIDE_RIGHT)-int(axis==SIDE_LEFT),0,rows[y].size()-1)
				b.set_focus_neighbor(axis,b.get_path_to(items[rows[y][x]]))


static func _tile(room,parent: Container,key: String,title: String,detail: String,action: Callable,notify:=false) -> Button:
	var b: Button=room._button(parent,key,"",action)
	b.custom_minimum_size=Vector2(0,82)
	b.size_flags_vertical=Control.SIZE_EXPAND_FILL
	b.accessibility_name=title+"  "+detail
	b.accessibility_description=detail
	if key=="walk":
		var spot:=LOCALS.cover(room.week)
		var image:=LOCALS.scenery(spot) if spot>=0 else ImageRegistry.load_texture(ImageRegistry.get_background("trip_map"))
		var art: TextureRect=room._picture(b,image)
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.offset_bottom=-4
		var ink:=Control.new()
		art.add_child(ink)
		ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ink.draw.connect(_map_ink.bind(ink,spot))
	var labels := VBoxContainer.new()
	b.add_child(labels)
	labels.mouse_filter=Control.MOUSE_FILTER_IGNORE
	labels.alignment=BoxContainer.ALIGNMENT_CENTER
	labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	labels.offset_left=26 if key=="walk" else 57
	labels.offset_right=-9
	labels.offset_bottom=-3
	UIStyle.override_constant(labels,"separation",1)
	for primary in [true,false]:
		var size := (28 if key=="walk" else 20) if primary else 17
		var color: String=room.TEXT if primary else (room.GOLD if notify or key=="walk" else room.MUTED)
		var label := UIStyle.make_label(title if primary else detail,size,color,primary)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		labels.add_child(label)
		_fit(label,195 if key!="walk" else 300,size)
	if key!="walk":
		b.draw.connect(_glyph.bind(b,key))
	return b


static func _fit(label: Label,space: int,size: int) -> void:
	var font := label.get_theme_font("font")
	while size>16 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>space: size-=1
	UIStyle.override_font_size(label,"font_size",size)


static func _map_ink(c: Control,spot: int) -> void:
	var w:=c.size.x
	var h:=c.size.y
	var a:=Color(BRAND.INK,.94)
	var z:=Color(BRAND.INK,.12)
	c.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(0,h)]),PackedColorArray([a,z,z,a]))
	var souvenir:=preload("res://systems/SeoulFairPlay.gd").selected()
	if souvenir>=0:
		var grade:=preload("res://systems/SeoulFairPlay.gd").rank(souvenir)
		preload("res://scenes/ui/SeoulFairArt.gd").enamel(c,souvenir,Vector2(w*(.62 if spot>=0 else .8),h*.49),36,grade)
		if spot<0: return
	if spot>=0:
		preload("res://scenes/ui/SeoulAlley.gd").seal(c,spot,Vector2(w*.82,h*.5),51,true)
		return
	var pin:=Vector2(w*.78,h*.44)
	var gold:=BRAND.GOLD
	c.draw_circle(pin,24,Color(BRAND.INK,.61))
	c.draw_circle(pin,17,gold)
	c.draw_colored_polygon(PackedVector2Array([pin+Vector2(-15,8),pin+Vector2(0,32),pin+Vector2(15,8)]),gold)
	c.draw_circle(pin,7,BRAND.INK)


# 24 px monoline marks in the same ink as the map pin.
static func _glyph(b: Button,key: String) -> void:
	var ink:=BRAND.GOLD if b.has_focus() else BRAND.PAPER
	b.draw_set_transform(Vector2(16,(b.size.y-29)/2),0,Vector2.ONE*1.15)
	var strokes: Array=[]
	match key:
		"dress","lover":
			strokes=[[9,6,9,4,11,2,14,2,16,4,16,6,12,9,12,11],[12,11,2,17,2,20,22,20,22,17,12,11]]
			if key=="lover": b.draw_circle(Vector2(20,5),2.4,BRAND.GOLD)
		"camera":
			strokes=[[2,8,7,8,9,4,15,4,17,8,22,8,22,21,2,21,2,8]]
			b.draw_arc(Vector2(12,14),4,0,TAU,28,ink,1.7,true)
		"album": strokes=[[3,5,21,5,21,20,3,20,3,5],[3,17,9,11,13,15,16,12,21,17]]
		"folio": strokes=[[12,6,7,4,2,4,2,19,7,19,12,21,17,19,22,19,22,4,17,4,12,6,12,21]]
		"contacts":
			strokes=[[5,3,21,3,21,22,5,22,5,3],[2,8,7,8],[2,16,7,16],[10,17,10,15,13,14,16,15,16,17]]
			b.draw_arc(Vector2(13,9),2.4,0,TAU,16,ink,1.7,true)
		"records": strokes=[[3,20,21,20],[5,17,5,13],[12,17,12,5],[19,17,19,9]]
		"prizes":
			strokes=[[6,12,5,22,12,18,19,22,18,12]]
			b.draw_arc(Vector2(12,8),6.4,0,TAU,28,ink,1.7,true)
	for stroke in strokes:
		var path:=PackedVector2Array()
		for i in range(0,stroke.size(),2): path.append(Vector2(stroke[i],stroke[i+1]))
		b.draw_polyline(path,ink,1.4,true)
	b.draw_set_transform(Vector2.ZERO)
