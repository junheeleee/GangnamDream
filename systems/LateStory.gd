extends RefCounted
## The remaining fifth-year episodes share one reader. late_story.json lists
## rows, prompts and results. This file freezes the facts on entry, walks the
## replies in order and settles the event once, after the last reply.
const BOOK := preload("res://content/meta/late_story.json")
const CALENDAR := preload("res://content/meta/story_schedule.json")
const WORDS := {
	"first_house": preload("res://locale/late_first_house.json"),
	"seaweed": preload("res://locale/late_seaweed.json"),
}
const FACTS := preload("res://systems/LateStoryFacts.gd")
const PLACE := preload("res://systems/FamilyDoorStage.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const HISTORY := preload("res://systems/FamilyDoorHistory.gd")
const STAFF := preload("res://systems/AutumnStage.gd")
const KEY := "late_story"


static func scenes() -> Dictionary:
	return BOOK.data.scenes


static func due() -> String:
	if GameState.turn < 197 or not FLOW.is_full_run(): return ""
	for id in scenes():
		if open(id,GameState.turn): return id
	return ""


# The story calendar owns the dates, here as for every other episode.
static func span(id: String) -> Array:
	for row in CALENDAR.data.slots.late_story:
		if row.id == id: return [int(row.weeks[0]),int(row.weeks[1])]
	return [999,0]


static func open(id: String, week: int) -> bool:
	var spec: Dictionary = scenes()[id]
	var days := span(id)
	if week < days[0] or week > days[1] or not FILM.choice_receipt(id).is_empty(): return false
	if spec.has("after"):
		var before := FILM.choice_receipt(spec.after[0])
		if not before.has(KEY) or week < int(before.get("turn",999)) + int(spec.after[1]): return false
		if spec.after.size() > 2 and int(before.get("choice_index",-1)) not in spec.after[2].map(func(n): return int(n)): return false
	return FACTS.opens(spec.route)


# The old version of an absorbed scene must not follow the new one. Old
# saves which never enter a new episode keep every scene they already had.
static func retired(id: String) -> bool:
	if GameState.turn < 193 or owns(id) or not BOOK.data.replaces.has(id) or not FLOW.is_full_run(): return false
	for route in BOOK.data.replaces[id]:
		if FACTS.opens(route): return true
	return false


static func prepend(roots: Array, id: String) -> bool:
	if id == "" or roots.has(id): return false
	# A migrated save may already have locked the contract opening.
	if GameState.chapter5_causal_is_owned_event(roots.front()): roots.append(id)
	else: roots.push_front(id)
	return true


static func owns(id: String) -> bool:
	if not scenes().has(id): return false
	var chain: Dictionary = GameState.flags.get(FLOW.STATE_KEY,{}).get("chain",{})
	return chain.get("turn") == GameState.turn and chain.get(KEY) == id


static func line(book: String, n: int, lang: String) -> String:
	return WORDS[book].data["%s%03d" % [BOOK.data.books[book].prefix,n]][lang]


# "a&!b|c" reads (a and not b) or c. Facts were saved on entry. Marks are
# replies already given in the same scene.
static func holds(rule: String, known: Array) -> bool:
	if rule == "": return true
	for part in rule.split("|"):
		var ok := true
		for name in part.split("&"):
			if name.begins_with("!"): ok = ok and name.substr(1) not in known
			else: ok = ok and name in known
		if ok: return true
	return false


# "3-5 window:9 !alive:12-14" -> row numbers for this reading.
static func rows(list: String, known: Array) -> Array:
	var out := []
	for token in list.split(" ",false):
		var cut := token.rfind(":")
		if cut >= 0 and not holds(token.substr(0,cut),known): continue
		var ends := token.substr(cut+1).split("-")
		out.append_array(range(int(ends[0]),int(ends[-1])+1))
	return out


static func _first(list: String, known: Array) -> String:
	for token in list.split(" ",false):
		var cut := token.rfind(":")
		if cut < 0 or holds(token.substr(0,cut),known): return token.substr(cut+1)
	return ""


static func _stamp(id: String, path := "") -> Dictionary:
	var spec: Dictionary = scenes()[id]
	var known := []
	for name in spec.facts:
		if FACTS.read(name): known.append(name)
	return {"id":id,"path":path,"home":ImageRegistry._housing_background_id(GameState.housing),"facts":known}


# The state after every reply in the path. {} means the path never existed.
static func walk(m: Dictionary) -> Dictionary:
	var spec: Dictionary = scenes().get(m.id,{})
	if spec.is_empty(): return {}
	var known: Array = m.facts.duplicate()
	var at := {"node":_first(spec.start,known),"lead":[],"title":-1,"flags":[],"effects":{},"cast":{},"known":known,"end":-1}
	for i in m.path.length() + 1:
		if not spec.nodes.has(at.node): return {}
		var node: Dictionary = spec.nodes[at.node]
		if node.has("title"): at.title = int(_first(str(node.title),known))
		if i == m.path.length(): break
		var n: int = "0123456789".find(m.path[i])
		if n < 0 or n >= node.options.size(): return {}
		var option: Dictionary = node.options[n]
		if not holds(option.get("if",""),known): return {}
		known.append_array(Array(option.get("mark","").split(" ",false)))
		at.flags.append_array(option.get("flags",[]).filter(func(f): return f not in at.flags))
		_add(at.effects,option.get("effects",{}))
		for pay in option.get("pay","").split(" ",false):
			var cut: int = pay.rfind(":")
			if cut < 0 or holds(pay.substr(0,cut),known): _add(at.effects,{"money":int(pay.substr(cut+1))})
		for who in option.get("cast",{}):
			if not at.cast.has(who): at.cast[who] = {}
			_add(at.cast[who],option.cast[who])
		var said := rows(option.get("rows",""),known)
		if option.has("end"):
			if i != m.path.length() - 1: return {}
			at.end = int(option.end)
			at.lead = said
			break
		at.lead = said
		at.node = _first(option.go,known)
	return at


static func _add(total: Dictionary, more: Dictionary) -> void:
	for key in more:
		if more[key] is String: total[key] = more[key]
		else: total[key] = total.get(key,0) + int(more[key])


static func _valid(m: Dictionary) -> bool:
	if m.size() != 4 or not m.get("id") is String or not scenes().has(m.id): return false
	if m.get("home") not in HISTORY.HOMES or not m.get("path") is String or not m.get("facts") is Array: return false
	var order: Array = scenes()[m.id].facts
	var last := -1
	for name in m.facts:
		var n := order.find(name)
		if n <= last: return false
		last = n
	return not walk(m).is_empty()


static func valid_record(id: String, week: int, index: int, m: Variant) -> bool:
	if not scenes().has(id) or not m is Dictionary or m.get("id") != id or not _valid(m): return false
	var days := span(id)
	return week >= days[0] and week <= days[1] and walk(m).end == index


static func catalog(event: Dictionary) -> Array:
	var out := []
	for i in int(scenes()[event.id].answers): out.append({"choice_kind":"decision"})
	return out


static func available(m: Dictionary, index: int) -> bool:
	var at := walk(m)
	if at.is_empty() or at.end >= 0: return true
	var options: Array = scenes()[m.id].nodes[at.node].options
	return index < options.size() and holds(options[index].get("if",""),at.known)


static func passage(book: String, list: Array, lang: String) -> Dictionary:
	var pages := []
	var text := PackedStringArray()
	for n in list:
		pages.append([book,n,_speaker(book,n)])
		text.append(line(book,n,lang))
	return {"text":"\n\n".join(text),"pages":pages}


static func _menu(m: Dictionary, lang: String) -> Dictionary:
	if not _valid(m): return {}
	var spec: Dictionary = scenes()[m.id]
	var done := walk(m)
	var page := m.duplicate()
	if done.end >= 0: page.path = m.path.left(-1)
	var at := walk(page) if done.end >= 0 else done
	var node: Dictionary = spec.nodes[at.node]
	var body := passage(spec.words,at.lead + rows(node.rows,at.known),lang)
	var event := {"id":m.id,"title":line(spec.words,at.title,lang),"description":body.text,
		"family_pages":body.pages,"late_story":m.duplicate(true),"choices":[],
		"background":cut(body.pages.front(),m).background}
	if done.end >= 0:
		event.choices = catalog(event)
		event.choices[done.end] = _option(m,node,at,int(m.path.right(1)),lang)
		event.late_story_choice = done.end
		event.family_result_pages = passage(spec.words,done.lead,lang).pages
		return event
	for i in node.options.size():
		event.choices.append(_option(m,node,at,i,lang))
	return event


static func _option(m: Dictionary, node: Dictionary, at: Dictionary, index: int, lang: String) -> Dictionary:
	var spec: Dictionary = scenes()[m.id]
	var raw: Dictionary = node.options[index]
	var option := {"text":line(spec.words,int(raw.row),lang),"choice_kind":"expression","scene_prompt":true}
	if not raw.has("end") or not holds(raw.get("if",""),at.known): return option
	option.erase("scene_prompt")
	option.choice_kind = "decision"
	var next := m.duplicate()
	next.path = m.path if walk(m).end >= 0 else m.path + str(index)
	var end := walk(next)
	option.result_text = passage(spec.words,end.lead,lang).text
	option.flags = end.flags
	if not end.effects.is_empty(): option.effects = end.effects
	if not end.cast.is_empty(): option.cast_effects = end.cast
	return option


static func resume(source: Dictionary, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var id: String = source.get("id","")
	if not owns(id) or not FLOW.is_full_run() or context.get("event_id",id) != id: return {}
	var saved: Variant = context.get(KEY,{})
	if not saved is Dictionary: return {}
	if result:
		var row := FILM.choice_receipt(id)
		if row.get("turn") != GameState.turn or row.get(KEY) != saved \
				or row.get("choice_index") != context.get("pending_result_choice_index") \
				or not valid_record(id,GameState.turn,int(row.get("choice_index",-1)),saved): return {}
		return _menu(saved,lang)
	if not _next(id): return {}
	var m := _stamp(id,str(saved.get("path","")))
	if context.has(KEY) and saved != m: return {}
	return _menu(m,lang)


static func _next(id: String) -> bool:
	var pending: Array = FLOW.snapshot().chain.pending_event_ids
	return not pending.is_empty() and pending.front() == id


static func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	if event.has("family_result_pages"): return {}
	var live := resume(event,event,false,lang)
	if not live or live.choices != event.choices or index < 0 or index >= live.choices.size(): return {}
	var m: Dictionary = live.late_story
	if not available(m,index): return {}
	m.path += str(index)
	return _menu(m,lang)


# What the bank lends when the cash on hand cannot cover the price.
static func shortfall(effects: Dictionary, cash: float) -> int:
	return maxi(0,-int(effects.get("money",0)) - maxi(0,floori(cash)))


static func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var id: String = event.get("id","")
	if not owns(id) or not FILM.choice_receipt(id).is_empty() or not _next(id): return false
	var index: int = event.choices.find(choice)
	if event.get("late_story_choice") != index or not valid_record(id,GameState.turn,index,event.get(KEY)): return false
	var stamp := _stamp(id,event.late_story.path)
	return stamp == event.late_story and _menu(stamp,lang).choices == event.choices


# Each later week reads the exact replies, not a flag that several scenes set.
static func replies(id: String) -> String:
	return str(FILM.choice_receipt(id).get(KEY,{}).get("path",""))


static func _speaker(book: String, n: int) -> String:
	var who: Dictionary = BOOK.data.books[book].say
	for name in who:
		if n in rows(who[name],[]): return name
	return ""


static func caption(speaker: String, player: String) -> String:
	if speaker == "owner": return STAFF.STAFF.owner[LocaleManager.language]
	var names: Dictionary = BOOK.data.names
	if names.has(speaker): return names[speaker][LocaleManager.language]
	if speaker in ["","player","father","mother","sangchul"]: return PLACE.caption(speaker,player)
	return ImageRegistry.get_person_info(speaker).get("name","")


# Later entries in the stage list win, so a close-up can sit inside a room.
static func cut(p: Array, m: Dictionary) -> Dictionary:
	var n := int(p[1])
	var s := {"channel":"narration","participants":["player"],"portrait_role":"none",
		"background":m.home,"portrait":"","speaker":p[2],"insert":"","reveal":false,"detail":"",
		"ambience":_home_sound(m.home)}
	var faces := {}
	var look := ""
	var remote := ""
	for shot in BOOK.data.books[p[0]].stage:
		if n not in rows(shot.rows,m.facts): continue
		if shot.has("place"):
			s.background = {"home":m.home,"night":ImageRegistry.night_home_background(m.home)}.get(shot.place,shot.place)
			s.ambience = shot.get("sound",_home_sound(m.home))
			s.insert = ""
		if shot.has("with"):
			s.participants = ["player"] + Array(shot.with)
			s.channel = "in_person" if not shot.with.is_empty() else "narration"
			faces = shot.get("faces",{})
			look = shot.get("look","")
			remote = ""
		if shot.has("call"):
			s.participants = ["player"]
			remote = shot.call
			PLACE._remote(s,remote,shot.get("kind","phone"),shot.get("ring",-1) == n)
			faces = {}
			look = ""
		if shot.has("insert"): s.insert = shot.insert
		if shot.has("detail"): s.detail = shot.detail
		s.reveal = shot.has("reveal") and int(shot.reveal) == n
	if remote == "":
		s.portrait = faces.get(p[2],look)
		if s.portrait != "": s.portrait_role = "present"
	return s


static func _home_sound(home: String) -> String:
	return "room" if home == "goshiwon_room" else ("oneroom" if home == "apartment" else "apartment")
