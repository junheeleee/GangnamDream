extends CanvasLayer
## One collection, wherever it was opened. Only the active list has focus.
## No photos, CG, title checks, new-run bonuses or story advances on browse.
const AWARD := preload("res://scenes/ui/TitleAward.gd")
const SEAL := preload("res://scenes/ui/TitleSeal.gd")
const WORDS := preload("res://locale/title_book.json")
const CATS := ["","주거","직업","투자","성향","관계","생활","자산","메타","미니게임","이야기"]
const PAPER := preload("res://assets/branding/GangnamPalette.gd").PAPER_HEX
const GOLD := "#edbb51"
const MUTED := "#c1c4c8"
const PAGE := 5
const TABS := ["all","this","have","missing"]
var from_run := false
var origin: Control
var owned: Array
var recent: Array
var catalog: Array[Dictionary] = []
var entries: Array[Dictionary] = []
var tabs: Array[String] = []
var tab := 0
var group := 0
var index := 0
var shown_hint := false
var last_stick := 0
var list: VBoxContainer
var detail: VBoxContainer
var top: HBoxContainer
var category: Label
var counter: Label
var featured: Label
var back: Button
var prev: Button
var next: Button
var notice: Label
var action: Button
var left_hint: Label
var right_hint: Label
var leaving := false


static func word(key: String) -> String:
	match key:
		"직업": return LocaleManager.ui_context("ui.meta.career_category", "직업", "Career")
		"생활": return LocaleManager.ui_context("ui.meta.lifestyle_category", "생활", "Lifestyle")
		"주거": return LocaleManager.ui("주거", "Housing")
		"관계": return LocaleManager.ui("관계", "Relationships")
		"투자": return LocaleManager.ui("투자", "Investment")
		"자산": return LocaleManager.ui("자산", "Assets")
		"미니게임": return LocaleManager.ui("미니게임", "Mini-Games")
		"이야기": return LocaleManager.ui("이야기", "Story")
		"book": return LocaleManager.ui("칭호 도감", "Title Collection")
		"common": return LocaleManager.ui("일반", "COMMON")
		"uncommon": return LocaleManager.ui("희귀", "UNCOMMON")
		"rare": return LocaleManager.ui("레어", "RARE")
		"legendary": return LocaleManager.ui("전설", "LEGENDARY")
	return WORDS.data[key][LocaleManager.language]


static func active_name() -> String:
	var id := MetaProgression.featured_title()
	return "" if id.is_empty() else str(MetaProgression.get_title_info(id).name)


static func open(host: Node, live: bool, source: Control = null, changed := Callable()) -> void:
	if host.has_node("TitleBook"): return
	var book = new()
	book.name = "TitleBook"
	book.from_run = live
	book.origin = source if source else host.get_viewport().gui_get_focus_owner()
	if changed.is_valid():
		book.tree_exited.connect(changed, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	host.add_child(book)


func _ready() -> void:
	layer = 115
	process_mode = Node.PROCESS_MODE_ALWAYS
	owned = MetaProgression.get_unlocked_titles()
	recent = MetaProgression.run_titles().map(func(t): return t.id) if from_run else []
	var counts := {}
	for t in MetaProgression.ALL_TITLES:
		counts[t.cat] = int(counts.get(t.cat,0))+1
		var row := {"order":catalog.size(), "id":t.id, "cat":t.cat, "no":counts[t.cat], "found":t.id in owned}
		if row.found: row.merge(MetaProgression.get_title_info(t.id),true)
		row.cat = t.cat
		catalog.append(row)
	for key in TABS:
		if key!="this" or from_run: tabs.append(key)
	if not recent.is_empty(): tab = tabs.find("this")
	var shade := ColorRect.new()
	shade.color = Color("101216")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := VBoxContainer.new()
	shade.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left=52
	page.offset_right=-52
	page.offset_top=34
	page.offset_bottom=-30
	UIStyle.override_constant(page,"separation",15)
	var header := _row(page)
	var heading:=_text(header,word("book"),34,PAPER,true)
	if from_run: AWARD.mount(heading)
	var progress := _column(header)
	progress.size_flags_horizontal = Control.SIZE_SHRINK_END
	progress.custom_minimum_size.x=248
	_text(progress,word("have")+"     %d / %d"%[owned.size(),catalog.size()],21,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := ProgressBar.new()
	bar.max_value=catalog.size()
	bar.value=owned.size()
	bar.show_percentage=false
	bar.custom_minimum_size.y=5
	UIStyle.override_stylebox(bar,"background",UIStyle.panel_style("#393c41","#393c41",0))
	UIStyle.override_stylebox(bar,"fill",UIStyle.panel_style(GOLD,GOLD,0))
	progress.add_child(bar)
	var main := _row(page,32)
	main.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var col := _column(main,10)
	col.size_flags_stretch_ratio=1.1
	top=_row(col,4)
	left_hint=_text(top,"",18,MUTED)
	left_hint.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	left_hint.clip_text=false
	for i in tabs.size(): _button(top,"",_switch.bind(i))
	right_hint=_text(top,"",18,MUTED)
	right_hint.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	right_hint.clip_text=false
	var selector := _row(col)
	_arrow(selector,"‹",_cycle.bind(-1))
	category=_text(selector,"",19,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	_arrow(selector,"›",_cycle.bind(1))
	list=_column(col,5)
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var pager := _row(col)
	prev=_button(pager,"",_turn.bind(-1))
	counter=_text(pager,"",18,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	next=_button(pager,"",_turn.bind(1))
	var panel:=PanelContainer.new()
	main.add_child(panel)
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	UIStyle.beat_panel(panel, Color("1c1e23"),Vector4(32,22,32,24))
	var inner := _column(panel,12)
	detail=_column(inner,10)
	detail.size_flags_vertical=Control.SIZE_EXPAND_FILL
	notice=_text(inner,"",17,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)
	action=_button(inner,"",_activate)
	action.custom_minimum_size.y=54
	var bonus:=_bonus_label()
	if not bonus.is_empty():
		var line:=_text(page,bonus,17,MUTED)
		_fit(line,1150)
	var foot:=_row(page,25)
	featured=_text(foot,"",18,PAPER,true)
	var reward:=_text(foot,"",18,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	reward.text=word("allPins")
	for id in AWARD.F.TITLE_PINS:
		var n: int=AWARD.F.TITLE_PINS[id]
		if owned.size()<n:
			reward.text=word("nextPin")+"    "+AWARD.F.name_of(id)+"    %d / %d"%[owned.size(),n]
			break
	_fit(reward,410)
	AWARD.milestones(foot,owned.size())
	back=_button(foot,"",_close)
	back.size_flags_horizontal=Control.SIZE_SHRINK_END
	back.custom_minimum_size.x=155
	ControllerHints.input_mode_changed.connect(_device)
	_device()
	_filter()


func _bonus_label() -> String:
	var perks:=MetaProgression.get_run_start_bonus()
	var stats:={
		"investment_skill": LocaleManager.ui("투자감각", "Invest Skill"),
		"intelligence": LocaleManager.ui("지력", "Intelligence"),
		"social_skill": LocaleManager.ui("사교력", "Social"),
		"luck": LocaleManager.ui("운", "Luck"),
		"mental": LocaleManager.ui("정신력", "Mental"),
	}
	var parts:=PackedStringArray()
	for key in perks:
		if key=="money":
			parts.append(LocaleManager.ui("자금 +%s", "Money +%s") % GameState.format_money(float(perks[key])))
		elif stats.has(key):
			parts.append("%s +%d" % [stats[key],perks[key]])
	return "" if parts.is_empty() else LocaleManager.ui("다음 시작 보너스:  ", "Next Start Bonus:  ") + "    ·    ".join(parts)


func _row(parent: Control, gap:=10) -> HBoxContainer:
	var box:=HBoxContainer.new()
	UIStyle.override_constant(box,"separation",gap)
	parent.add_child(box)
	return box


func _column(parent: Control,gap:=4) -> VBoxContainer:
	var box:=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	UIStyle.override_constant(box,"separation",gap)
	parent.add_child(box)
	return box


func _text(parent: Control, copy: String, px:int, color: String, bold:=false, align:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l:=UIStyle.make_label(copy,px,color,bold,align)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _button(parent: Control, caption:String, callback:Callable) -> Button:
	var b:=UIStyle.make_button(caption,"#282b31",19)
	UIStyle.override_color(b,"font_disabled_color",Color(MUTED))
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _arrow(parent:Control,caption:String,callback:Callable) -> void:
	var b:=_button(parent,caption,callback)
	b.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x=70
	UIStyle.override_font_size(b,"font_size",25)


func _device(_mode=null, _brand=null) -> void:
	left_hint.text=ControllerHints.shoulder_l() if ControllerHints.is_pad_active() else ""
	right_hint.text=ControllerHints.shoulder_r() if ControllerHints.is_pad_active() else ""
	back.text=ControllerHints.east()+"   "+word("close")
	prev.text=ControllerHints.trigger_l()+"   "+word("back")
	next.text=word("next")+"   "+ControllerHints.trigger_r()
	if not entries.is_empty(): _action_label()


func _switch(i: int) -> void:
	tab=i
	group=0
	_filter()


func _cycle(delta: int) -> void:
	# Avoid landing on a blank page when only a few categories match.
	for steps in CATS.size():
		group=posmod(group+delta,CATS.size())
		if group==0 or catalog.any(func(t):return t.cat==CATS[group] and _matches(t,tabs[tab])):
			_filter()
			return


func _matches(t: Dictionary, key: String) -> bool:
	match key:
		"this": return t.id in recent
		"have": return t.found
		"missing": return not t.found
	return true


func _filter() -> void:
	index=0
	var total:=0
	var found:=0
	entries.clear()
	for i in tabs.size():
		var b:=top.get_child(i+1) as Button
		var n:=catalog.filter(func(t):return _matches(t,tabs[i])).size()
		b.text=word(tabs[i])+"  "+str(n)
		UIStyle.override_color(b,"font_color",Color("#ffdb95" if i==tab else PAPER))
		UIStyle.override_stylebox(b,"normal",UIStyle.btn_style("#503e29" if i==tab else "#1b1e24"))
	for t in catalog:
		if group!=0 and CATS[group]!=t.cat: continue
		total+=1
		if t.found: found+=1
		if _matches(t,tabs[tab]): entries.append(t)
	if tabs[tab]!="missing":
		entries.sort_custom(func(a,b):
			if a.found!=b.found: return a.found
			if (a.id in recent)!=(b.id in recent): return a.id in recent
			if a.id in recent: return recent.find(a.id)<recent.find(b.id)
			return a.order<b.order)
	category.text=word("groups") if group==0 else word(CATS[group])+"     %d / %d"%[found,total]
	for arrow in [category.get_parent().get_child(0),category.get_parent().get_child(2)]:
		arrow.disabled=entries.is_empty()
	_list_page()


func _turn(delta:int) -> void:
	var page:=index/PAGE+delta
	if page>=0 and page*PAGE<entries.size():
		index=page*PAGE
		_list_page()


func _clear(container:Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _list_page() -> void:
	_clear(list)
	var page:=index/PAGE
	var pages:=ceili(entries.size()/float(PAGE))
	counter.text="%d / %d"%[page+1,pages] if pages else ""
	prev.disabled=page==0
	next.disabled=page+1>=pages
	for i in range(page*PAGE,mini(entries.size(),(page+1)*PAGE)):
		var t:=entries[i]
		var row:=_button(list,"",_select.bind(i))
		row.name="Entry"+str(i)
		row.custom_minimum_size.y=70
		row.focus_mode=Control.FOCUS_ALL
		row.gui_input.connect(_point_at.bind(i))
		var body:=_row(row,14)
		body.mouse_filter=Control.MOUSE_FILTER_IGNORE
		body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		body.offset_left=12
		body.offset_right=-14
		SEAL.stamp(body,t if t.found else {},52)
		var texts:=_column(body,1)
		texts.alignment=BoxContainer.ALIGNMENT_CENTER
		texts.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var title:String=t.name if t.found else word(t.cat)+"  ·  %02d"%t.no
		var label:=_text(texts,title,21,PAPER if t.found else MUTED,true)
		_fit(label,327)
		var sub:=word(t.cat)+"   /   "+word(t.rare) if t.found else word("hint" if WORDS.data.has(t.id) else "secret")
		row.accessibility_name=title+"   "+sub
		_text(texts,sub,17,SEAL.ink(t).to_html(false) if t.found else MUTED)
		var tag:=_text(body,"",16,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
		tag.name="Tag"
		tag.size_flags_horizontal=Control.SIZE_SHRINK_END
		tag.clip_text=false
	_select(index)


func _fit(label:Label, max_width:float) -> void:
	var font:=label.get_theme_font("font")
	var px:=label.get_theme_font_size("font_size")
	while px>16 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>max_width:
		px-=1
	UIStyle.override_font_size(label,"font_size",px)


# A stationary pointer must not undo a keyboard / pad page change.
func _point_at(event: InputEvent, i: int) -> void:
	if event is InputEventMouseMotion and event.relative != Vector2.ZERO and index!=i:
		_select(i)


func _select(i:int) -> void:
	index=i
	shown_hint=false
	_show_detail()


func _show_detail() -> void:
	_clear(detail)
	notice.text=""
	var featured_id:=MetaProgression.featured_title()
	featured.text=word("featured")+"    "+(active_name() if featured_id!="" else "·")
	_fit(featured,385)
	if entries.is_empty():
		_text(detail,word(tabs[tab]),23,MUTED,true)
		var message: String = {"this":"empty","missing":"complete","have":"noneYet"}.get(tabs[tab],"noneYet")
		detail.add_child(UIStyle.make_wrap_label(word(message),20,MUTED))
		action.disabled=true
		action.text=""
		back.focus_mode=Control.FOCUS_ALL
		back.grab_focus()
		return
	back.focus_mode=Control.FOCUS_NONE
	for j in list.get_child_count():
		var row:=list.get_child(j) as Button
		var id:String=entries[index/PAGE*PAGE+j].id
		var tag:=row.find_child("Tag",true,false) as Label
		tag.text=word("featured") if id==featured_id else (word("new") if id in recent else "")
		if j==index%PAGE: row.grab_focus()
	var t:=entries[index]
	var emblem:=SEAL.stamp(detail,t if t.found else {},154)
	emblem.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	if t.found and not SaveManager.get_setting("reduce_motion",false):
		emblem.modulate.a = .5
		emblem.create_tween().tween_property(emblem,"modulate:a",1.0,.16)
	_text(detail,word(t.cat)+"    /    %02d"%t.no,18,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	var heading:=_text(detail,t.name if t.found else word("missing" if WORDS.data.has(t.id) else "secret"),29,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	_fit(heading,455)
	if t.found:
		var week:=MetaProgression.title_week(t.id)
		if week>0:
			var time:=word("earned")+"   "+word("when")%[1+(week-1)/48,1+((week-1)%48)/4]
			_text(detail,time,18,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)
	var copy:String=t.desc if t.found else word(t.id if shown_hint else "hide")
	var body:=UIStyle.make_wrap_label(copy,20,PAPER)
	body.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	detail.add_child(body)
	_action_label()


func _action_label() -> void:
	var t:=entries[index]
	action.disabled=not t.found and not WORDS.data.has(t.id)
	var key: String
	if t.found: key="remove" if t.id==MetaProgression.featured_title() else "use"
	else: key="secret" if action.disabled else ("hideHint" if shown_hint else "hint")
	var cue:=ControllerHints.south() if ControllerHints.is_pad_active() else ControllerHints.confirm_keys()
	action.text=word(key) if action.disabled else cue+"    "+word(key)
	UIStyle.override_stylebox(action,"normal",UIStyle.btn_style("#574329" if not action.disabled else "#25272c"))


func _activate() -> void:
	if action.disabled or entries.is_empty(): return
	var t:=entries[index]
	if t.found:
		if not MetaProgression.feature_title("" if t.id==MetaProgression.featured_title() else t.id):
			notice.text=word("saveFail")
			return
	else: shown_hint=not shown_hint
	_show_detail()


func _input(event:InputEvent) -> void:
	if leaving: return
	if event is InputEventMouseMotion: return
	if event is InputEventMouseButton:
		if event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: return
		if event.pressed: _turn(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion): return
	get_viewport().set_input_as_handled()
	ControllerHints.track_input_source(event)
	var major:=ControllerHints.major_direction(event)
	if major!=0:
		_turn(major)
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
		return
	if event.is_action_pressed("ui_accept"):
		if entries.is_empty(): back.pressed.emit()
		elif not action.disabled: action.pressed.emit()
		return
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			_switch(posmod(tab+(1 if event.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1),tabs.size()))
			return
	if event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		_switch(posmod(tab+(1 if event.is_action_pressed("ui_focus_next") else -1),tabs.size()))
		return
	var x:=int(event.is_action_pressed("ui_right",true))-int(event.is_action_pressed("ui_left",true))
	var y:=int(event.is_action_pressed("ui_down",true))-int(event.is_action_pressed("ui_up",true))
	if x==0 and y==0: return
	if event is InputEventJoypadMotion:
		if Time.get_ticks_msec()<last_stick: return
		last_stick=Time.get_ticks_msec()+175
	if x!=0:
		_cycle(x)
	elif not entries.is_empty():
		var to:=clampi(index+y,0,entries.size()-1)
		if to/PAGE!=index/PAGE:
			index=to
			_list_page()
		elif to!=index: _select(to)


func _close() -> void:
	if leaving: return
	leaving=true
	hide()
	if is_instance_valid(origin) and origin.is_visible_in_tree(): origin.grab_focus()
	queue_free()


static func profile(header:HBoxContainer) -> void:
	var name_text:=active_name()
	if name_text.is_empty(): return
	var label:=UIStyle.make_label(name_text,17,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
	label.name="FeaturedTitle"
	label.custom_minimum_size.x=248
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(label)


static func summary(parent:Control, titles:Array) -> void:
	var caption:=UIStyle.make_label(word("titles")+"   ·   "+word("this")+"   "+str(titles.size()),19,GOLD,true)
	parent.add_child(caption)
	AWARD.mount(caption)
	for t in titles:
		var row:=HBoxContainer.new()
		row.name="EarnedTitle_"+str(t.id)
		UIStyle.override_constant(row,"separation",14)
		parent.add_child(row)
		SEAL.stamp(row,t,48)
		var label:=UIStyle.make_wrap_label(t.name,19,PAPER,true)
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.add_child(label)
		var badge:=UIStyle.make_label(word(t.rare),17,SEAL.ink(t).to_html(false))
		badge.clip_text=false
		badge.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		row.add_child(badge)
