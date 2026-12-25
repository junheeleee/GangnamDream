extends RefCounted
## One negative per viewpoint, place and companion in this playthrough.
## The old cross-run collection remains a catalogue of scenery, never an alibi.
const CITY := preload("res://systems/SeoulOuting.gd")
const K := CITY.K
const M := CITY.M
const WORDS := preload("res://locale/seoul_album.json")
const STORE := "seoul_album_prints"
const PEOPLE := ["","daeun","jiyeon"]
const SIDES := ["a","b"]
# Centres on the trimmed postcards, in the original a/b choice order.
const SUBJECTS := {
	"picnic":[Vector2(.68,.18),Vector2(.30,.82)],
	"cycle":[Vector2(.33,.59),Vector2(.815,.65)],
	"spark":[Vector2(.44,.20),Vector2(.82,.82)],
	"steam":[Vector2(.62,.52),Vector2(.69,.81)],
	"noodle":[Vector2(.46,.36),Vector2(.23,.82)],
	"leather":[Vector2(.41,.78),Vector2(.71,.52)],
	"mail":[Vector2(.78,.225),Vector2(.245,.815)],
	"roof":[Vector2(.73,.61),Vector2(.17,.82)],
	"ikseon":[Vector2(.27,.813),Vector2(.52,.34)],
	"palace":[Vector2(.67,.47),Vector2(.68,.82)],
	"hongdae":[Vector2(.28,.596),Vector2(.52,.807)],
	"namsan":[Vector2(.825,.45),Vector2(.25,.62)],
	"yeouido":[Vector2(.68,.818),Vector2(.165,.72)],
	"jamsil":[Vector2(.736,.334),Vector2(.68,.817)],
	"hannam":[Vector2(.433,.746),Vector2(.759,.817)],
	"cheongdam":[Vector2(.706,.476),Vector2(.34,.811)],
}

static func line(key: String) -> String:
	return LocaleManager.saved_story_line(WORDS.data[key][LocaleManager.language])


static func spot(id: String, pick: String) -> Vector2:
	return SUBJECTS[id][SIDES.find(pick)]


static func matches(id: String, pick: String, pos: Vector2) -> bool:
	if id not in SUBJECTS or pick not in SIDES or not pos.is_finite() or not pos.is_equal_approx(K.constrain(pos)):
		return false
	var distance := (pos-spot(id,pick)).abs()
	return distance.x <= .053 and distance.y <= .067


static func crop(id: String, pos: Vector2) -> AtlasTexture:
	var image := M.picture(id)
	var r := image.region
	image.region = Rect2(r.position+(pos-K.FRAME_SIZE/2)*r.size,K.FRAME_SIZE*r.size)
	return image


static func choice(id: String, pid: String, week: int) -> String:
	if id not in SUBJECTS or pid not in PEOPLE or week<4 or week%4!=0 or week>240: return ""
	var idx := M.CARDS.find(id)
	if idx>=8+M.unlocked(week) or (idx<4 and M.season(week)!=id): return ""
	if id=="noodle":
		var recipe: Variant=CITY.receipt(week).get("recipe")
		return recipe if pid=="" and CITY.bought(0,week) and recipe in SIDES else ""
	return CITY.choice(id,week,pid)


static func book() -> Dictionary:
	var value: Variant=GameState.flags.get(STORE,{})
	return value if value is Dictionary else {}


static func key(id: String, pid: String, side: String) -> String:
	return id+"_"+pid+"_"+side


static func read(code: String, week: int) -> Dictionary:
	var fields := code.split("_")
	if fields.size()!=3 or fields[0] not in SUBJECTS or fields[1] not in PEOPLE or fields[2] not in SIDES: return {}
	var raw: Variant=book().get(code)
	if not raw is Array or raw.size()!=3: return {}
	for n in raw:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n): return {}
	var at := int(raw[0])
	if at!=raw[0] or at>week or choice(fields[0],fields[1],at)!=fields[2]: return {}
	var pos := Vector2(raw[1],raw[2])
	if not matches(fields[0],fields[2],pos): return {}
	return {"id":fields[0],"pid":fields[1],"pick":fields[2],"week":at,"pos":pos,"code":code}


static func reverse(row: Dictionary, week: int) -> Dictionary:
	var other := "b" if row.pick=="a" else "a"
	var pair := read(key(row.id,row.pid,other),week)
	return pair if not pair.is_empty() and pair.week!=row.week else {}


static func pages(week: int) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	for k in book():
		if k is String:
			var entry := read(k,week)
			if not entry.is_empty(): result.append(entry)
	result.sort_custom(func(a,b): return a.week>b.week if a.week!=b.week else a.code<b.code)
	return result


static func paired_count(rows: Array[Dictionary], week: int) -> int:
	var done: Dictionary={}
	for entry in rows:
		if not reverse(entry,week).is_empty(): done[entry.id]=true
	return done.size()


static func pinned(week: int) -> Dictionary:
	var code: Variant=book().get("display")
	return read(code,week) if code is String else {}


static func _write(code: String, value: Variant, week: int) -> bool:
	if not K.open_receipt(week): return false
	var old: Variant=GameState.flags.get(STORE,{})
	if not old is Dictionary: return false
	var existed := GameState.flags.has(STORE)
	var next: Dictionary=old.duplicate()
	next[code]=value
	GameState.flags[STORE]=next
	if SaveManager.autosave(): return true
	if existed: GameState.flags[STORE]=old
	else: GameState.flags.erase(STORE)
	return false


static func pin(code: String, week: int) -> bool:
	if code!="" and read(code,week).is_empty(): return false
	return _write("display",code,week)


static func capture(id: String, pid: String, pick: String, week: int, pos: Vector2) -> bool:
	if not matches(id,pick,pos) or choice(id,pid,week)!=pick: return false
	if pid!="" and CITY.companion(week)!=pid: return false
	var code := key(id,pid,pick)
	if not read(code,week).is_empty(): return false
	return _write(code,[week,pos.x,pos.y],week)


static func date(at: int) -> String:
	return "%d.%02d" % [2026+(at-1)/48,1+(at-1)%48/4]


static func who(pid: String) -> String:
	return line("solo") if pid=="" else M.line(pid)


static func quote(row: Dictionary) -> String:
	if row.pid=="": return M.line(row.id+row.pick+"End")
	var voice: String=row.id+row.pid+row.pick
	return M.line(voice) if M.TEXT.data.has(voice) else line(voice)


static func place(id: String) -> String:
	var index := M.CARDS.find(id)
	return CITY.line(CITY.IDS[maxi(0,index-4)]) if index<8 else M.line(id)


static func season_sound(week: int) -> String:
	return {"picnic":"cherry","cycle":"summer","spark":"","steam":"winter"}[M.season(week)]


static func available(row: Dictionary, week: int) -> bool:
	if row.is_empty() or not K.open_receipt(week) or row.week>=week: return false
	if row.pid!="" and CITY.companion(week)!=row.pid: return false
	var idx := M.CARDS.find(row.id)
	if idx<0 or idx>=8+M.unlocked(week) or (idx<4 and M.season(week)!=row.id): return false
	if row.id=="noodle" and not CITY.bought(0,week):
		if not K.can_spend(week) or GameState.get_available_cash()<CITY.PRICES[0]: return false
	return choice(row.id,row.pid,week)!=row.pick


static func advice(row: Dictionary, week: int, paired: bool, framed: bool) -> String:
	if paired: return line("framed" if framed else "paired")
	if row.pid!="" and CITY.companion(week)!=row.pid: return line("old")
	if M.CARDS.find(row.id)<4 and M.season(week)!=row.id: return line("season")
	if available(row,week):
		return line("found") if choice(row.id,row.pid,week)=="" else line("take")
	return line("again" if row.pid=="" else "date")
