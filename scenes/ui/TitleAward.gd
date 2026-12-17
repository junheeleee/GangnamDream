extends Control
## The badge occupies unused space on the heading line. It is never a modal
## and never holds a key, a cutscene, the next month or the credits.
const F := preload("res://systems/EveningFashion.gd")
const PIN := preload("res://scenes/ui/EveningInsignia.gd")
const SEAL := preload("res://scenes/ui/TitleSeal.gd")
const WORDS := preload("res://locale/title_book.json")
var batch: Array
var prize := ""
var chosen: Dictionary
var elapsed := 0.0
var acknowledged := false
var still := false
var body: HBoxContainer
var icon: Control
var copy: Label
var heading: Label


static func line(id: String) -> String:
	return WORDS.data[id][LocaleManager.language]


static func mount(h: Label) -> void:
	var pending := MetaProgression.pending_titles()
	if pending.is_empty(): return
	h.custom_minimum_size.y=maxf(h.custom_minimum_size.y,44)
	h.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var banner = new()
	banner.name="TitleAward"
	banner.batch=pending
	banner.heading=h
	banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	banner.focus_mode=Control.FOCUS_NONE
	h.add_child(banner)


static func milestones(parent: HBoxContainer, count: int) -> void:
	var rail := HBoxContainer.new()
	rail.name="TitleMilestones"
	rail.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(rail)
	for id in F.TITLE_PINS:
		var item := Control.new()
		item.custom_minimum_size=Vector2(40,42)
		item.mouse_filter=Control.MOUSE_FILTER_IGNORE
		item.draw.connect(_medal.bind(item,id,count>=F.TITLE_PINS[id]))
		rail.add_child(item)


static func _medal(item: Control, id: String, earned: bool) -> void:
	var mid := item.size*.5
	if earned:
		PIN.paint(item,F.badge(id),mid,1.42)
	else:
		item.draw_circle(mid,15,Color("777e87"),false,1.3,true)
		item.draw_string(FontKit.ui_bold(),mid+Vector2(-17,5),str(F.TITLE_PINS[id]),HORIZONTAL_ALIGNMENT_CENTER,34,15,Color("c1c4c8"))


func _ready() -> void:
	still=SaveManager.get_setting("reduce_motion",false)
	chosen=batch.front()
	var goal:=0
	for t in batch:
		if SEAL.rank(t)>SEAL.rank(chosen): chosen=t
		var n:=int(MetaProgression.title_origin(t.id).get("ordinal",0))
		for id in F.TITLE_PINS:
			if n==F.TITLE_PINS[id] and n>goal:
				prize=id
				goal=n
	body=HBoxContainer.new()
	body.mouse_filter=MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation",10)
	add_child(body)
	icon=Control.new()
	icon.custom_minimum_size=Vector2(44,44)
	icon.mouse_filter=MOUSE_FILTER_IGNORE
	icon.draw.connect(_paint)
	body.add_child(icon)
	copy=UIStyle.make_label("",19,preload("res://assets/branding/GangnamPalette.gd").PAPER_HEX,true)
	copy.mouse_filter=MOUSE_FILTER_IGNORE
	copy.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	copy.clip_text=true
	copy.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	copy.size_flags_horizontal=SIZE_EXPAND_FILL
	body.add_child(copy)
	heading.resized.connect(_layout)
	_layout()
	_caption(false)


func _layout() -> void:
	var used:=heading.get_theme_font("font").get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,heading.get_theme_font_size("font_size")).x
	var width:=minf(heading.size.x-used-22,640)
	visible=width>=260
	if not visible: return
	size=Vector2(width,44)
	position=Vector2(heading.size.x-size.x,(heading.size.y-44)*.5)
	body.position=Vector2(10,0)
	body.size=size-Vector2(18,0)
	_caption(elapsed>=2.2)


func _caption(reward: bool) -> void:
	var suffix: String="  "+line("moreTitles")%(batch.size()-1) if batch.size()>1 else ""
	copy.text=line("added")+"    "+str(chosen.name)+suffix
	if reward and not prize.is_empty():
		copy.text=line("inRack")+"    "+F.name_of(prize)
	var px:=19
	var font:=copy.get_theme_font("font")
	while px>15 and font.get_string_size(copy.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>size.x-74: px-=1
	if font.get_string_size(copy.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>size.x-74:
		copy.text=F.name_of(prize) if reward and not prize.is_empty() else str(chosen.name)+suffix
	UIStyle.override_font_size(copy,"font_size",px)
	icon.queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("171c23f7"))
	draw_line(Vector2(0,1),Vector2(0,size.y-1),Color("e9bc71"),3)
	draw_line(Vector2(1,size.y),size,Color("ac8b575c"),1)


func _paint() -> void:
	if elapsed>=2.2 and not prize.is_empty():
		PIN.paint(icon,F.badge(prize),icon.size*.5,1.7)
	else: SEAL.paint(icon,chosen)


func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	# A second surface may already have shown the same batch (e.g. opening
	# the book directly from a receipt). Don't replay after returning.
	if not acknowledged and not MetaProgression.title_origin(chosen.id).get("unseen",false):
		queue_free()
		return
	var previous:=elapsed
	elapsed+=minf(delta,.1)
	var unlock:=not prize.is_empty()
	var duration:=4.9 if unlock else 3.0
	if previous<2.2 and elapsed>=2.2 and unlock: _caption(true)
	if not still:
		var phase:=elapsed-2.2 if unlock and elapsed>=2.2 else elapsed
		modulate.a=minf(smoothstep(0,.18,phase),1.0-smoothstep(duration-.3,duration,elapsed))
		icon.pivot_offset=icon.size*.5
		icon.scale=Vector2.ONE*lerpf(.62,1.0,smoothstep(0,.24,phase))
	if not acknowledged and elapsed>=(3.1 if unlock else 1.0):
		MetaProgression.acknowledge_titles(batch)
		acknowledged=true
	if elapsed>=duration: queue_free()
