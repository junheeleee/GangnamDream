extends RefCounted
## What actually came of the Saturday the player set aside. Only write
## evidence and choices to the existing book. Text is resolved on display.
const S := preload("res://systems/Sunday.gd")
const P := S.P
const FOUR := S.FOUR
const WORDS := preload("res://locale/return_visit.json")
const OFFER := "kept_offer"
const REPLY := "kept_reply"
const FINAL := "kept_final"
const KEYS := [OFFER, REPLY, FINAL]
const START := {"daeun":170, "jiyeon":173, "mother":170, "solo":173,
	"job":186, "proof":186, "rent":187, "bus":187}


static func line(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


# Rebuild the source from the original choices. Later weeks may recall
# the past without implying that the job or relationship is still live.
static func _source(book: Dictionary) -> Dictionary:
	var saturday := P._choice(book,"saturday",154)
	var plan_pick := P._choice(book,FOUR.PLAN,163)
	if saturday < 0 or plan_pick < 0: return {}
	var plan: Dictionary = book[FOUR.PLAN]
	var road: Variant = plan.get("road")
	if not road is String or not FOUR.WEEKS.has(road): return {}
	var facts := {"road":road, "saturday":saturday, "plan":plan_pick, "route":road}
	if road in ["trade","job"]:
		var invite := S._source(book)
		var answer := S._pick(book,S.INVITE,180,invite)
		if invite == "" or answer < 0: return {}
		facts.invite = invite
		facts.answer = answer
		if road == "job":
			if not FOUR.THREAD.number(plan.get("started")) or plan.started < 1 or plan.started > 151: return {}
			facts.job = plan.job
			facts.started = plan.started
			return facts
		facts.route = "proof" if invite == "clock" else "rent"
	if road in ["trade","bet"]:
		var act := P._choice(book,FOUR.ACT,FOUR.WEEKS[road][0])
		if act < 0 or book[FOUR.ACT].get("road") != road or not plan.get("history") is Array: return {}
		var pair := FOUR._history(plan)
		if pair.is_empty(): return {}
		if road == "bet": facts.route = "bus"
		facts.act = act
		facts.at = pair[act].week
		facts.net = pair[act].net
	return facts


static func _read(book: Dictionary, key: String, week: int, facts: Dictionary) -> int:
	var pick := P._choice(book,key,week)
	if pick < 0: return -1
	# The save loader may read integer fields as floats.
	for part in facts:
		if book[key].get(part) != facts[part]: return -1
	return pick


static func _day(id: String, facts: Dictionary, text: String, a: String, b: String, memory := "") -> Dictionary:
	return {"id":id, "route":facts.route, "source":facts, "text":text, "bg":FOUR.HOME,
		"memory":memory, "choices":[line(a),line(b)]}


static func _goal() -> int:
	var row := P.FILM.choice_receipt(P.FILM.FIRST_PAGE)
	if row.get("turn") != 1: return -1
	return P._index(row.get("choice_index"),3)


static func scene(week: int, book: Dictionary) -> Dictionary:
	if week != GameState.turn or (week not in [197,232] and not START.values().has(week)): return {}
	var facts := _source(book)
	if facts.is_empty(): return {}
	var path: String = facts.route
	var at: int = START[path]
	if week == at:
		if not FOUR._available(facts.road,book[FOUR.PLAN],week): return {}
		var memory := ""
		if facts.has("net"): memory = FOUR._caption({"week":facts.at,"net":facts.net})
		if facts.has("job"): memory = FOUR.THREAD.line(facts.job+("a" if facts.invite == "sheet" else "b"))
		var prompt := path+"Start"
		if path == "bus": prompt += str(facts.act)
		if path == "job": prompt += str(facts.answer)
		return _day(OFFER,facts,line(prompt),path+"A",path+"B",memory)
	if week not in [197,232]: return {}
	facts.first = _read(book,OFFER,at,facts)
	if facts.first < 0: return {}
	if week == 197:
		if not FOUR._available(facts.road,book[FOUR.PLAN],week): return {}
		var next := path+str(facts.first)
		return _day(REPLY,facts,line(next+"Back"),next+"Do",path+"Other")
	facts.second = _read(book,REPLY,197,facts)
	if facts.second < 0: return {}
	facts.goal = _goal()
	if facts.goal < 0: return {}
	var page := "page"+str(facts.goal)
	var item := path+str(facts.first if facts.second == 0 else 2)
	var paragraphs := [line(item+"Later")]
	if facts.goal == 2:
		var knee := P.FILM.choice_receipt("story_knee_choice")
		var action: int = P._index(knee.get("choice_index"),3)
		if knee.get("turn") == 1 and action >= 0: paragraphs.append(line("knee"+str(action)))
	paragraphs.append(line(page))
	return _day(FINAL,facts,"\n\n".join(paragraphs),page+"A",page+"B")


static func result(day: Dictionary, pick: int, record: Dictionary) -> String:
	var facts: Dictionary = day.source
	record.merge(facts)
	match day.id:
		OFFER: return line(facts.route+str(pick)+"Did")
		REPLY: return line(facts.route+str(facts.first if pick == 0 else 2)+"Reply")
		FINAL: return line("page"+str(facts.goal)+str(pick))
	return ""


# These two notes quote the default name directly. Keep the authored
# spelling for a default run. For old saves, let LifeReview expand the
# placeholder once, together with the other lines in this memory.
static func _ending_echo(key: String) -> String:
	var text := line(key)
	if key not in ["daeun2End", "rent2End"] or LocaleManager._is_default_player_name(GameState.player_name):
		return text
	var full := LocaleManager.localize_player_name(LocaleManager.DEFAULT_NAME_KO)
	var given := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
	return text.replace(full if full in text else given, "{name}")


static func ending(id: String, book: Dictionary) -> Dictionary:
	if GameState.turn < 240 or id == "" or GameState.flags.get("full_story_ending_id") != id: return {}
	var facts := _source(book)
	if facts.is_empty(): return {}
	facts.first = _read(book,OFFER,START[facts.route],facts)
	if facts.first < 0: return {}
	facts.second = _read(book,REPLY,197,facts)
	facts.goal = _goal()
	if facts.goal < 0 or facts.second < 0: return {}
	var last := _read(book,FINAL,232,facts)
	if last < 0: return {}
	var path: String = facts.route
	var page := "page"+str(facts.goal)+str(last)
	var echo := _ending_echo(path+str(facts.first if facts.second == 0 else 2)+"End")
	var partner := S.VISITS.partner()
	if not S._couple(book,id).is_empty():
		echo += "\n"+line(partner+"Home")
	elif partner == "" and path in ["solo","bus","proof","rent","job"]:
		echo += "\n"+line("ownHome")
	return {"title":line(page+"Title"), "text":echo+"\n"+line(page+"End")}
