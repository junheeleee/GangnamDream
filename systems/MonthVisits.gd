extends RefCounted
## Optional, dated conversations from the month-end room. Only the selected
## reply is persisted. The ending reads the trip, never a relationship score.
const V := preload("res://systems/StoryVisits.gd")
const K := preload("res://systems/EveningKeepsakes.gd")
const WORDS := preload("res://locale/month_visits.json")
const TRAILS := preload("res://systems/SeoulTrails.gd")
const BOOK := TRAILS.CONTACT_LOG
const COST := {"parcel":18000,"walk":120000,"desk":120000}
const PEOPLE := ["jiyeon","daeun","father","mother","hyunsu","jaehyuk","sangchul","minseo",
	"goshiwon_owner","boss","cafe_investor","cafe_broker_kim","housing_counselor","seongjun","jaewon","mentor"]
const REPLIES := {
	"sound":["call","letter"],"quiet":["resume","space"],"share":["parcel","audio"],
	"date":["plan","screen"],"platform":["walk","desk","video"],"after":["home","morning"],
	"arrival":["bag"],"opening":["key"],"hello":["cheer"],"post":["answer"]
}


static func line(key: String) -> String:
	return LocaleManager.saved_story_line(WORDS.data[key][LocaleManager.language])


static func book() -> Dictionary:
	var raw: Variant = GameState.flags.get(BOOK,{})
	return raw if raw is Dictionary else {}


static func _belongs_to(pid: String, page: String) -> bool:
	if pid not in PEOPLE: return false
	if page==pid: return true
	if page in REPLIES: return pid=="jiyeon"
	if page=="care": return pid=="father"
	if page=="lunch": return pid=="daeun"
	return pid in ["daeun","hyunsu","jaehyuk","sangchul"] and page==pid+"Phone"


# A phone icon depicts the person at the other end. Reconstruct old pages
# from their subject, never from a later illness, job or relationship.
static func portrait(pid: String, page: String, at: int, saved: Dictionary = {}) -> String:
	match pid:
		"father":
			return "father_hospitalized" if page == "care" else "father_home"
		"hyunsu":
			# Both pages are about instant noodles. The business card and
			# employee badge belong to his career photos, even after he passes.
			return "hyunsu_normal"
		"jiyeon":
			if page in ["hello", "share", "platform", "arrival"]: return "jiyeon_normal"
			if page in ["quiet", "opening", "after", "post", "date"]: return "jiyeon_narrow_room"
			if page == "sound": return "jiyeon_warm"
		"jaehyuk": return "jaehyuk_charisma"
		"sangchul": return "sangchul_serious"
		"minseo": return "minseo_normal"
	if pid in K.STYLES: return K.outing_look(pid,at,saved)
	return pid


static func history(pid: String, week: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for at in range(4,mini(week,240)+1,4):
		var entry: Variant = book().get(str(at))
		if not entry is Dictionary: continue
		var row: Variant = entry.get(pid)
		if not row is Dictionary or not row.get("action") is String or not row.get("page") is String: continue
		var route:=TRAILS.route_of(pid,row.page)
		if route>=0:
			if TRAILS.note(pid,route,at).get("week")!=at: continue
		elif not (WORDS.data.has("did"+row.action) and row.action in replies(row.page) and _belongs_to(pid,row.page)):
			continue
		var entry_view := {"week":at,"action":row.action,"page":row.page}
		entry_view["look"] = portrait(pid,row.page,at,row)
		if pid == "daeun" and row.get("fifth_dawn") in ["reply_before_romance", "reply_together"]:
			entry_view["fifth_dawn"] = row.fifth_dawn
		rows.append(entry_view)
	return rows


static func expenses(first: int, last: int) -> int:
	var amount := 0
	for row in history("jiyeon",last-1):
		if row.week+1 >= first: amount += int(COST.get(row.action,0))
	return amount


static func _distance(week: int, rows: Array[Dictionary]) -> String:
	var f := GameState.flags
	if V.daeun_live() or V.any_flag(["daeun_together_path","daeun_close_bond"]) and not V.daeun_ended(): return ""
	if f.get("arc_jiyeon_year5_return_seen",false):
		return "opening" if V.partner()=="jiyeon" else ""
	if not f.get("arc_jiyeon_year4_call_seen",false):
		var sent := V.when(V.DEPART)
		if sent>0 and week>=sent and week-sent<4 and f.get("jiyeon_sent_off_well",false) and rows.is_empty():
			return "arrival"
		return ""
	var acts: Array = rows.map(func(r): return r.action)
	if not f.get("jiyeon_lovers_acknowledged",false):
		if f.get("arc_jiyeon_year4_seoul_seen",false) or "cheer" in acts: return ""
		return "hello"
	if "space" in acts or "home" in acts or "morning" in acts or "answer" in acts: return ""
	if "walk" in acts or "desk" in acts or "video" in acts or "screen" in acts: return "after"
	if "call" not in acts and "letter" not in acts: return "sound"
	var gap: int = week-rows.back().week
	if gap >= 12 and "resume" not in acts: return "quiet"
	if "parcel" not in acts and "audio" not in acts: return "share"
	# The appointment is for the next month only. Silence never spends money.
	if rows.back().action=="plan" and gap==4: return "platform"
	if week>=192: return "post"
	return "date"


static func offer(pid: String, week: int, include_prints:=true) -> String:
	if week<4 or week%4!=0 or week>=K.FLOW.last_turn() or pid not in PEOPLE: return ""
	var channel := V.channel(pid,week)
	if channel=="": return ""
	var rows := history(pid,week)
	if not rows.is_empty() and rows.back().week==week: return ""
	if pid=="jiyeon":
		if channel=="busan": return _distance(week,rows)
		if V.partner()!="jiyeon": return ""
	if pid=="daeun" and not V.daeun_live(): return ""
	if pid=="father" and not GameState.flags.get("arc_minjun_first_call_seen",false): return ""
	if pid=="mother" and week<=24: return ""
	if pid=="hyunsu" and week<=24: return ""
	if pid=="jaehyuk" and week<=48: return ""
	if pid=="sangchul" and (week<=48 or GameState.flags.get("arc_sangchul_year3_seen",false)): return ""
	# The reunion and calls from elsewhere own their month. An unanswered
	# print can wait, and a deferred local invitation remains available.
	if include_prints and channel=="local" and pid in ["jiyeon","daeun"]:
		var invitation:=TRAILS.invitation(pid,week)
		if invitation!="": return invitation
	# The café route can share prints too, but only the office route has the
	# stationery-shop errand. Its invitation mentions moving the office.
	if pid=="jiyeon" and not GameState.flags.get("arc_jiyeon_year5_return_seen",false): return ""
	var page := pid
	if channel=="phone" and pid in ["daeun","hyunsu","jaehyuk","sangchul"]: page += "Phone"
	if channel=="care": page="care"
	if pid=="daeun" and channel=="local" and GameState.flags.get("arc_daeun_year4_quiet_seen",false): page="lunch"
	for row in rows:
		if row.page==page: return ""
	return page


static func roster(week: int) -> Array[String]:
	var ids: Array[String] = []
	for pid in PEOPLE:
		if offer(pid,week)!="" or not history(pid,week).is_empty(): ids.append(pid)
	return ids


static func replies(page: String) -> Array:
	if TRAILS.route_of("daeun",page)>=0 or TRAILS.route_of("jiyeon",page)>=0: return TRAILS.PRINTS
	return REPLIES.get(page,[page])


static func lead(page: String, week: int) -> String:
	for person in ["daeun","jiyeon"]:
		var route:=TRAILS.route_of(person,page)
		if route>=0: return TRAILS.voice(person,route,"letter")
	if page not in REPLIES: return line("ask"+page)
	var rows := history("jiyeon",week-4)
	var last: String = "" if rows.is_empty() else rows.back().action
	var text := line("ask"+page)
	if page=="date": text += "\n"+line("roundTrip")+"  "+LocaleManager.format_whole_won(COST.walk)
	if (page=="share" and last in ["call","letter"]) or (page=="date" and last in ["audio","parcel","plan"]) or (page=="after" and last in ["walk","desk","screen","video"]):
		text = line("echo"+last)+"\n\n"+text
	return text


static func memory(ending := false) -> String:
	var answer := ""
	for row in history("jiyeon",GameState.turn):
		if row.action in ["walk","desk","video","screen"]:
			answer = "video" if row.action=="screen" else row.action
	if answer=="": return ""
	return line(("end" if ending else "return")+answer)


# Count only a new contact or the first solution of a date. Both write
# their own receipt before calling this, and roll it back on failure.
const DAWN_COUNT := "daeun_dawn_meetings"


static func dawn_count() -> int:
	var n: Variant = GameState.flags.get(DAWN_COUNT)
	if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(n) or n < 0 or int(n) != n:
		return 0
	return int(n)


static func _dawn_hour(hour: int) -> bool:
	return hour >= 0 and hour < 6


# Freeze the address and delivery channel on the new receipt. Older
# contacts have no timestamp, so reading one never infers a dawn meeting.
static func dawn_key(channel: String, together: bool) -> String:
	return channel + ("_together" if together else "_before_romance")


static func save_encounter(pid: String, entry: Dictionary, place := "") -> bool:
	if pid != "daeun" or not _dawn_hour(Time.get_time_dict_from_system().hour):
		return SaveManager.autosave()
	var had := GameState.flags.has(DAWN_COUNT)
	var previous: Variant = GameState.flags.get(DAWN_COUNT)
	var count := dawn_count() + 1
	GameState.flags[DAWN_COUNT] = count
	# One date entry holds several different districts in the same month.
	var field := "fifth_dawn" if place.is_empty() else "fifth_dawn_" + place
	if count == 5:
		entry[field] = dawn_key("reply" if place.is_empty() else "date", V.daeun_live())
	if not SaveManager.autosave():
		if count == 5: entry.erase(field)
		if had: GameState.flags[DAWN_COUNT] = previous
		else: GameState.flags.erase(DAWN_COUNT)
		return false
	MetaProgression.check_dawn_award()
	return true


static func commit(pid: String, page: String, action: String, week: int) -> bool:
	var is_print:=TRAILS.route_of(pid,page)>=0
	if page=="" or not K.can_spend(week) or offer(pid,week,is_print)!=page or action not in replies(page):
		return false
	var amount: int = COST.get(action,0)
	if GameState.get_available_cash()<amount: return false
	var next := book().duplicate(true)
	var key := str(week)
	if not next.has(key): next[key]={}
	if not next[key] is Dictionary or next[key].has(pid): return false
	next[key][pid] = {"page":page,"action":action}
	if pid in K.STYLES: next[key][pid]["look"] = portrait(pid,page,week)
	var counts := GameState.contact_counts.duplicate()
	var last := GameState.last_contact_turn.duplicate()
	GameState.note_contact(pid)
	# Contact belongs to the displayed month, payment to the open wallet.
	GameState.last_contact_turn[pid] = week
	var ok := false
	if amount>0:
		ok = K.pay(BOOK,next,amount)
	else:
		var old: Variant = GameState.flags.get(BOOK)
		GameState.flags[BOOK]=next
		ok = save_encounter(pid, next[key][pid])
		if not ok:
			if old==null: GameState.flags.erase(BOOK)
			else: GameState.flags[BOOK]=old
	if not ok:
		GameState.contact_counts=counts
		GameState.last_contact_turn=last
	return ok
