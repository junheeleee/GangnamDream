extends RefCounted
## Rebuild the personal edition from this run, including old saves.
## Never mutate ending definitions, unlock IDs, decisions or cast state.
const CONSEQUENCES := preload("res://systems/AfterChoice.gd")
const LIFE := preload("res://systems/LifeDecisions.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const BUS := "sinchon_bus_stop_distant_bus_night"


static func pick(id: String) -> int:
	return CONSEQUENCES.pick(id)


static func contract() -> int:
	var contract_story: Dictionary = GameState.CAREER_CONTRACT.STORY.data
	var row: Dictionary = GameState.career_contract_receipts.get(str(int(contract_story.execution_week)), {})
	if row.get("event_id") != contract_story.execution: return -1
	return int(row.get("choice_index", -1))


static func _father() -> String:
	if EventManager.father_death_is_monotonic():
		# Older saves allowed a change of mind at the platform or in the meeting.
		# Today's continuation (index 2) keeps the original destination.
		match pick("arc_father_passing"):
			0: return "leftPlatform" if pick("arc_father_passing_platform") == 1 else "train"
			1: return "train" if pick("arc_father_passing_deal_room") == 0 else "deal"
	elif pick("arc_y4_father_crisis_stabilized") >= 0:
		match pick("arc_y4_father_crisis_contact"):
			0: return "visit"
			1: return "call"
			2: return "later"
	return ""


# Only this run can earn the walk home. A photograph in the shared album
# may have come from a different life, and daeun_married begins at engagement.
static func walk_home(ending_id: String) -> bool:
	const PATHS := preload("res://systems/LifePaths.gd")
	if ending_id != "with_daeun" or not FILM.FLOW.is_full_run() \
			or not GameState.is_game_over or GameState.turn < GameState.RUN_TURN_LIMIT:
		return false
	var flags := GameState.flags
	if flags.get("full_story_ending_id", "") != ending_id or not GameState.uses_daeun_shared_home_presentation() \
			or PATHS.VISITS.local_partner(GameState.RUN_TURN_LIMIT) != "daeun":
		return false
	for key in ["daeun_married", "arc_daeun_our_home_seen", "arc_daeun_wedding_day_seen", "arc_daeun_wedding_night_seen"]:
		if not is_same(flags.get(key), true): return false
	var book: Variant = flags.get(PATHS.BOOK)
	if not book is Dictionary: return false
	var receipt: Variant = book.get("daeun2")
	return receipt is Dictionary and receipt.get("page") == "daeunEnd" and receipt.get("road") == "daeun" \
			and typeof(receipt.get("pick")) in [TYPE_INT, TYPE_FLOAT] and receipt.pick == 0 \
			and typeof(receipt.get("week")) in [TYPE_INT, TYPE_FLOAT] and receipt.week >= PATHS.RETURN["daeun"] \
			and receipt.week < GameState.RUN_TURN_LIMIT and receipt.week == int(receipt.week)


# Only the choice at the café distinguishes keeping the box in his
# pocket from never bringing it. Old slots can have just the reading log.
static func _kept_ring() -> bool:
	const ANSWER := "arc_daeun_proposal_answer"
	var scenes: Variant = GameState.story_facts.get("scenes", {})
	if not scenes is Dictionary: return false
	var receipt := FILM.choice_receipt(ANSWER)
	var week := 0
	if scenes.has(ANSWER):
		if not scenes[ANSWER] is Dictionary: return false
		week = GameState._daeun_choice_week(ANSWER, [1])
		if week == 0: return false
	if receipt.is_empty(): return week > 0
	var at: Variant = receipt.get("turn")
	var pick_index: Variant = receipt.get("choice_index")
	return (_binary_pick(pick_index) and pick_index == 1
		and typeof(at) in [TYPE_INT, TYPE_FLOAT] and at > 0 and at <= GameState.turn
		and at == int(at) and (week == 0 or week == at))


# Both the last conversation and the later character card use this run.
static func daeun_evening() -> String:
	if not CONSEQUENCES.FOUR.VISITS.daeun_live(): return ""
	if GameState.uses_daeun_shared_home_presentation(): return "wed"
	if GameState.flags.get("daeun_married", false): return "vow"
	return "held" if _kept_ring() else ""


static func _couple() -> String:
	if CONSEQUENCES.FOUR.VISITS.daeun_ended(): return ""
	if not GameState.uses_daeun_shared_home_presentation():
		return "promise" if GameState.flags.get("daeun_married", false) else ""
	if pick("arc_daeun_y5_feelings") == 0:
		return "fear" if pick("arc_daeun_proposal") == 1 else "tomorrow"
	return "long"


static func _work() -> String:
	match contract():
		0: return "new"
		1: return "same"
		2: return "out"
	match GameState.FOUNDER_CONTRACT.choice(235):
		0: return "sold"
		1: return "kept"
	match pick("drama_startup_offer"):
		0: return "option"
		1: return "safe"
		2: return "part"
	return ""


# JSON reloads numeric choices as floats. Array membership is type-sensitive.
static func _binary_pick(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and (value == 0 or value == 1)


static func _response(row: Dictionary) -> String:
	var week := int(row.week)
	var id := str(week) + str(row.kind)
	var decision: Dictionary = LIFE.notes().get(id, {})
	if decision.get("id") != id or decision.get("kind") != row.kind or decision.get("net") != row.net:
		return ""
	var when := int(decision.get("week", 0))
	var answer: Variant = decision.get("pick")
	if when <= week or when > mini(week + 3, GameState.turn) or not _binary_pick(answer):
		return ""
	return LIFE.line(("repay" if row.net < 0 else "windfall") + str(int(answer)))


static func _market_memory(row: Dictionary) -> String:
	var key: String = row.kind + ("Loss" if row.net < 0 else "Win")
	var line := LIFE.line(key) % LIFE.won(absi(row.net))
	var response := _response(row)
	return line if response.is_empty() else line + " " + response


# Prefer a realized result followed by an actual choice that evening.
# Gross proceeds, estimates and the casino wallet cannot establish a profit.
static func _trade_opening() -> Dictionary:
	var chosen := {}
	var sold := false
	for row in LIFE.market().values():
		if row.kind != "trade" or row.week <= 0 or row.week > GameState.turn or row.net == 0: continue
		sold = true
		if _response(row).is_empty(): continue
		var best: int = absi(chosen.get("net", 0))
		if absi(row.net) > best or (absi(row.net) == best and row.week < chosen.week):
			chosen = row
	if not chosen.is_empty():
		return {"title": LIFE.line("downTitle" if chosen.net < 0 else "upTitle"),
			"line": _market_memory(chosen), "place": CONSEQUENCES.HOME, "trade_week": int(chosen.week)}
	# A purchase-only run has no sale to remember. Recall the notebook the
	# player actually started. Do not infer an unfilled order from a purchase.
	const PATHS := preload("res://systems/LifePaths.gd")
	var start: Dictionary = PATHS.book().get("trade1", {})
	var week := int(start.get("week", 0))
	if sold or start.get("road") != "trade" or start.get("page") != "tradeStart" \
			or not _binary_pick(start.get("pick")) or week < 1 or week > GameState.turn:
		return {}
	var purchases := 0
	var legs: Dictionary = GameState.flags.get("free_trade_cash_legs", {})
	for date in legs:
		if int(date) <= 0 or int(date) > GameState.turn: continue
		if legs[date].get("sale", 0) != 0: return {}
		if legs[date].get("purchase", 0) < 0: purchases += 1
	if purchases < 2: return {}
	var line := PATHS.line("tradeStart")
	if start.pick == 0: line += " " + PATHS.line("tradeStart0")
	return {"title": PATHS.line("tradeGoal"), "line": line, "place": "investment_phone"}


static func _swing() -> Dictionary:
	var most: Dictionary = {}
	for row in LIFE.market().values():
		if row.week > 0 and row.week <= GameState.turn and absi(row.net) > absi(most.get("net", 0)):
			most = row
	return most


static func _push(work: Dictionary, words: String, picture: String, title: String) -> void:
	work.beats.push_front(words)
	work.images.push_front(picture)
	work.titles.push_front(title)


const WEEKEND := "arc_36_father_comes_to_seoul"
const WEEKEND_FLAGS := ["made_time_for_father", "delayed_father_visit", "brief_father_meeting"]


static func _weekend_place(choice: Dictionary, index: int) -> String:
	if index != 1:
		var places: Array = choice.get("result_paragraph_backgrounds", [])
		return "" if places.is_empty() else places[0]
	# The trade took place at home. Resolving current_housing now can show a later move.
	const MEMORY := preload("res://systems/YearOneMemory.gd")
	if not GameState.flags.get("later_year_memory_cuts") is Dictionary: return ""
	var still: Variant = MEMORY._cuts(4).get(WEEKEND)
	if still is Dictionary:
		for home in ["goshiwon_room", "apartment", "gangnam_apartment"]:
			if still.get("path") == ImageRegistry.BACKGROUNDS[home]: return home
	return ""


# Late Call uses the first active variant. Leave the call and its final promise
# intact, and recall the weekend once only if another story took its place.
static func _push_weekend(ending: Dictionary, work: Dictionary) -> void:
	var flags := GameState.flags
	if not FILM.FLOW.is_full_run() or not GameState.is_game_over or GameState.turn < GameState.RUN_TURN_LIMIT \
			or flags.get("full_story_ending_id") != "late_call" or not is_same(flags.get("father_reconciled"), true) \
			or EventManager.father_death_is_monotonic(): return
	var variants: Dictionary = ending.get("description_if_known", {})
	var first := ""
	for key in variants:
		if is_same(flags.get(key), true):
			first = key
			break
	if first.is_empty() or first in WEEKEND_FLAGS: return
	var receipt := FILM.choice_receipt(WEEKEND)
	var week: Variant = receipt.get("turn")
	var index: Variant = receipt.get("choice_index")
	if typeof(week) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(week) or week < 155 or week > 178 or week != int(week): return
	if typeof(index) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(index) or index < 0 or index >= WEEKEND_FLAGS.size() or index != int(index): return
	if not variants.has(WEEKEND_FLAGS[int(index)]): return
	for i in WEEKEND_FLAGS.size():
		if not is_same(flags.get(WEEKEND_FLAGS[i], false), i == index): return
	# Old saves may have only the event log. If both records exist they must agree.
	var scenes: Variant = GameState.story_facts.get("scenes", {})
	if not scenes is Dictionary: return
	if scenes.has(WEEKEND):
		var fact: Variant = scenes[WEEKEND]
		if not fact is Dictionary or fact.get("choice") != index or fact.get("count") != 1 \
				or fact.get("first_week") != week or fact.get("last_week") != week: return
	var choices: Array = DataRegistry.find_event(WEEKEND).get("choices", [])
	if index >= choices.size(): return
	var choice: Dictionary = choices[int(index)]
	var place := _weekend_place(choice, int(index))
	if place.is_empty() or not ImageRegistry.has_texture(ImageRegistry.BACKGROUNDS.get(place, "")): return
	var text: String = GameState.format_event_text(choice.get("result_text", ""))
	if not text.is_empty(): _push(work, text, place, ALBUM.date(int(week)))


static func _house_choice() -> int:
	var home := pick("arc_daeun_our_home")
	if home < 0: home = pick("arc_daeun_our_home_father_passed")
	return home


static func _home() -> String:
	var home := _house_choice()
	var prep := pick("arc_daeun_wedding_prep")
	var parts := PackedStringArray()
	if home in [0, 1]: parts.append(LIFE.line("room" + str(home)))
	if prep in [0, 1, 2]: parts.append(LIFE.line("guest" + str(prep)))
	return " ".join(parts)


# The calendar may already be on the first week of the next year.
static func date_at(week: int) -> String:
	var now := int(GameState.year) * 48 + (int(GameState.month) - 1) * 4 + int(GameState.week_of_month) - 1
	var slot := now - maxi(0, int(GameState.turn) - week)
	return LocaleManager.ui("%d년 %d월 %d주차", "%04d-%02d W%d") % [
		floori(slot / 48.0), floori((slot % 48) / 4.0) + 1, slot % 4 + 1]


# These are dated moments, not a complete count of conversations. The text
# to Jiyeon precedes the player's choice. Other calls require a specific reply.
const CONTACT_SCENES := {
	"arc_y1_jiyeon_second_crossing": [[0, 1, 2], "wroteJiyeon"],
	"arc_year1_close": [[1], "newYearCall"],
	"arc_father_medication": [[0], "rangDad"],
	"arc_father_call_on_ktx_number": [[0], "rangDad"],
	"arc_why_gangnam_real": [[1], "gangnamCall"],
	"arc_first_real_win": [[1], "winCall"],
	"arc_money_loneliness": [[0], "rangDad"],
	"arc_y2_hospital_door": [[0, 1], "trainText"],
	"arc_y4_father_crisis_contact": [[1], "wardCall", [0], "replyWard"],
	"arc_daeun_04_morning": [[0], "morningText"],
	"arc_daeun_year4_quiet": [[0], "savedChair"],
	"hyunsu_year5_call": [[0], "friendCall"],
	"hyunsu_year5_call_father_passed": [[0], "friendCall"],
}


static func _remember_contact(found: Dictionary, row: Dictionary, through: int) -> void:
	var id: String = row.get("event_id", "")
	if not CONTACT_SCENES.has(id) or found.has(id): return
	var week := int(row.get("turn", 0))
	var answer := int(row.get("choice_index", -1))
	if week <= 0 or week > through or answer < 0: return
	# An explicit negative choice also shadows an older log or fallback.
	var cases: Array = CONTACT_SCENES[id]
	var key := ""
	for i in range(0, cases.size(), 2):
		if answer in cases[i]: key = cases[i + 1]
	found[id] = {"week": week, "key": key}


static func time_record(through: int) -> Dictionary:
	var flow: Dictionary = GameState.flags.get(FILM.FLOW.STATE_KEY, {})
	var jobs := {}
	for row in flow.get("routine_receipts", {}).values():
		var week := int(row.get("turn", 0))
		if week > 0 and week <= through and row.get("status") == "applied" and not str(row.get("job_id", "")).is_empty():
			jobs[week] = true
	var shifts := 0
	var missed := 0
	var weeks: Dictionary = GameState.flags.get("living_weeks", {})
	for key in weeks:
		if int(key) <= 0 or int(key) > through: continue
		var row: Dictionary = weeks[key]
		shifts += maxi(0, int(row.get("worked", 0)))
		missed += int(row.get("short", false))
	var kept := 0
	for row in LIFE.notes().values():
		var week := int(row.get("week", 0))
		if week > 0 and week <= through and LIFE.MEALS.get(week, "") == row.get("id") and row.get("pick") == 0:
			kept += 1
	var direct := 0
	for count in GameState.contact_counts.values(): direct += maxi(0, int(count))
	var found := {}
	for rows in flow.get("read_receipts", {}).values():
		for row in rows: _remember_contact(found, row, through)
	for row in GameState.event_log: _remember_contact(found, row, through)
	var scenes: Dictionary = GameState.story_facts.get("scenes", {})
	for id in CONTACT_SCENES:
		var scene: Dictionary = scenes.get(id, {})
		if int(scene.get("count", 0)) == 1:
			_remember_contact(found, {"event_id": id, "turn": scene.get("first_week", 0),
				"choice_index": scene.get("choice", -1)}, through)
	var moments := []
	for row in found.values():
		if row.key != "": moments.append(row)
	moments.sort_custom(func(a, b): return a.week < b.week)
	return {"jobs": jobs.size(), "shifts": shifts, "missed": missed, "kept": kept,
		"direct": direct, "moments": moments, "has_jobs": not flow.get("routine_receipts", {}).is_empty(),
		"has_shifts": not weeks.is_empty(), "has_plans": not LIFE.notes().is_empty()}


# Pair the keepsake with one concrete decision from the same thread.
static func _memory(key: String, place: String) -> Dictionary:
	return {"line": LIFE.line(key), "place": place, "title": LIFE.line(key + "Title")}


# The same photograph can open on a different moment. Use the scene actually
# played, never a seed, an affection score or the player's job at graduation.
static func _opening(page: String, ending_id: String) -> Dictionary:
	match page:
		"tradeEnd0", "tradeEnd1":
			# Quote the rule actually chosen. It says nothing about whether money
			# changed hands or whether someone eventually answered.
			var record: Dictionary = GameState.flags.get(CONSEQUENCES.BOOK, {}).get("fine", {})
			if record.get("week") == 184 and GameState.turn >= 184 and _binary_pick(record.get("pick")):
				return {"title": date_at(int(record.week)), "place": CONSEQUENCES.HOME,
					"line": CONSEQUENCES.text("fine_a" if record.pick == 0 else "fine_b")}
		"daeunEnd0":
			if ending_id != "with_daeun" or GameState.flags.get("daeun_divorced", false):
				return {}
			# In the new visit both versions send the text. The choice is
			# whether to tell Daeun how he feels once they meet.
			if pick("arc_daeun_year4_together") == 1 and not FILM.choice_receipt("arc_daeun_year4_together").has("arrival"):
				return _memory("unsent", "subway")
			match pick("arc_daeun_wedding_night"):
				0: return _memory("teaRing", "daeun_newlywed_home")
				1:
					if pick("callback_daeun_gangnam_first_echo") == 0:
						return _memory("firstCafe", "cafe")
					return _memory("newToMe", "daeun_newlywed_home")
		"jiyeonEnd0":
			if ending_id != "jiyeon_man":
				return {}
			if FILM.choice_receipt("arc_jiyeon_year4_call").has("arrival"):
				var supper := FILM.choice_receipt("arc_jiyeon_year4_seoul")
				if supper.has("arrival") and pick("arc_jiyeon_year4_seoul") == 0:
					# Replay the card she actually tried at the gate.
					return {"title":LIFE.line("waitingGateTitle"),"place":"seoul_station_parents_ticket_gate",
						"line":preload("res://systems/FirstArrivalPages.gd").line(152, LocaleManager.language)}
				return {}
			if pick("arc_jiyeon_wedding_gap_decision") == 0 and pick("arc_jiyeon_year4_call") == 0:
				return _memory("stamped", "office")
			if pick("arc_jiyeon_year4_seoul") == 0:
				return _memory("waitingGate", "jiyeon_seoul_cafe_two_coffees")
		"familyEnd0":
			if FILM.choice_receipt("arc_y4_three_promises_deal_only").has("three_paths"):
				return CONSEQUENCES.saturday_memory()
			match pick("arc_y4_three_promises_deal_only"):
				0: return _memory("pillTime", "changwon_hospital_room_empty")
				1: return _memory("clinicTime", "hospital_night_intake_w164")
				2: return _memory("contractTime", "meeting")
		"freeEnd0":
			match pick("story_prologue_meal"):
				0: return _memory("firstBite", "convenience_night")
				1: return _memory("noBite", "convenience_night")
	return {}


static func _margin(road: String, page: String, ending_id: String, father: String) -> String:
	if road == "jiyeon" and ending_id == "jiyeon_man":
		match pick("arc_jiyeon_wedding_gap_decision"):
			0: return LIFE.line("giftPaid")
			1: return LIFE.line("giftRefused")
	if road == "daeun" and ending_id == "with_daeun" and not GameState.flags.get("daeun_divorced", false):
		# Only the bread-bag photograph shows her brushing sugar off his arm.
		if page == "daeunEnd0":
			match pick("arc_daeun_wedding_night_choice"):
				0: return LIFE.line("shyHands")
				1: return LIFE.line("sleeveJoke")
			if pick("arc_daeun_proposal_answer") == 1: return LIFE.line("boxPocket")
		if pick("arc_daeun_wedding_prep") == 2: return LIFE.line("twoAccounts")
	if road == "family":
		if father == "train": return LIFE.line("dadTrain")
		if father in ["deal", "leftPlatform"] and page == "familyEnd0":
			return LIFE.line("dadMeeting")
	if road in ["trade", "bet"]:
		var biggest := 0
		for row in LIFE.market().values():
			if row.kind == road and row.week > 0 and row.week <= GameState.turn and absi(row.net) > absi(biggest):
				biggest = int(row.net)
		if biggest != 0:
			return LIFE.line("lossMargin" if biggest < 0 else "gainMargin") % LIFE.won(absi(biggest))
	return ""


const ALBUM := preload("res://systems/SeoulAlbum.gd")


static func _photograph() -> Dictionary:
	# The player’s framed photo first, otherwise the earliest eligible shot.
	# Use only per-save prints. Never pair an ex with a new partner.
	var partner := CONSEQUENCES.FOUR.VISITS.partner()
	var best := {}
	var pin: Variant = ALBUM.book().get("display", "")
	for photo in ALBUM.pages(240):
		if photo.pid != "" and photo.pid != partner: continue
		if photo.code == pin: return photo
		best = photo
	return best


# Keep the hospital, petition and job contract in the notebook. Inserting
# them at the last paragraph break can separate a question from its reply.
static func contract_notes(ending: Dictionary) -> PackedStringArray:
	const CAREER := preload("res://systems/CareerLife.gd")
	var notes := PackedStringArray()
	var key: String = GameState.CAREER_CONTRACT.ending_key(str(ending.get("id","")), GameState.career_contract_receipts)
	if not key.is_empty():
		var coda: String = ending.get("description_if_known",{}).get(key,"")
		if not coda.is_empty(): notes.append(coda)
	if GameState.current_job.has("career_contract_start"):
		var remaining := int(GameState.current_job.career_contract_start) + GameState.CAREER_CONTRACT.TERM_WEEKS - int(GameState.turn)
		if remaining > 0: notes.append(CAREER.line("term") % remaining)
	return notes


# Notebook pages are already complete when drawn. The final conversation
# (including FIFTH.close) still goes through the scene formatter afterwards.
static func _notebook_text(template: String) -> String:
	return LocaleManager.format_story_player_name(template, GameState.player_name)


static func _last_notes(ending: Dictionary, work: Dictionary) -> void:
	const Y5 := preload("res://systems/YearFiveFilm.gd")
	const EIGHT := preload("res://systems/EightHomes.gd")
	for event in [Y5.TRAY, Y5.PETITION]:
		var flags := {}
		if event == Y5.PETITION and EIGHT.started():
			var memory := EIGHT.memory(true)
			if memory != "":
				work.beats.append(GameState.format_event_text(memory))
				work.titles.append(EIGHT.line(46,LocaleManager.language))
				work.images.append(CONSEQUENCES.HOME)
			continue
		for key in (Y5.TRAY_FLAGS if event == Y5.TRAY else Y5.PETITION_FLAGS):
			if GameState.flags.get(key, false): flags[key] = true
		if flags.is_empty(): continue
		var scene: Dictionary = DataRegistry.find_event(event)
		work.beats.append(GameState.format_event_text(Y5.ending_coda(flags)))
		work.titles.append(str(scene.get("title", ending.get("title",""))))
		work.images.append(CONSEQUENCES.HOME)
	for paragraph in contract_notes(ending):
		work.beats.append(GameState.format_event_text(paragraph))
		work.titles.append(LIFE.line("timeTitle"))
		work.images.append(CONSEQUENCES.HOME)


# Count commitments, not shifts. A free alternative can be an afternoon
# errand or declining the shift. Neither is a payment for a replacement.
static func _diner_memory(missed: int) -> PackedStringArray:
	var notes := LIFE.notes()
	var kept := 0
	var paid := 0
	var last := -1
	for start in LIFE.MEALS:
		var id: String = LIFE.MEALS[start]
		var row: Variant = notes.get(id)
		if not row is Dictionary or row.get("id") != id or not _binary_pick(row.get("pick")):
			continue
		var week: Variant = row.get("week")
		if typeof(week) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(week) or week != int(week) \
				or week < start or week > mini(start + 3, GameState.turn):
			continue
		if id == "last": last = int(row.pick)
		if row.pick == 0:
			kept += 1
		elif LIFE.COST.has(id):
			var cost: Variant = row.get("cost", 0)
			if typeof(cost) in [TYPE_INT, TYPE_FLOAT] and is_finite(cost) and cost > 0 and cost == int(cost):
				paid += int(cost)
	var result := PackedStringArray()
	if last < 0: return result
	var memory := LIFE.line("chair" + str(last))
	if kept > 0:
		memory += " " + (LIFE.line("firstHelp") if kept == 1 else LIFE.line("tally") % kept)
	if paid > 0:
		memory += " " + LIFE.line("paidHelp") % LIFE.won(paid)
	result.append(memory)
	if missed > 0 and last == 0:
		result.append(LIFE.line("fedAgain"))
	return result


static func edition(ending: Dictionary, work: Dictionary) -> Dictionary:
	const PATHS := preload("res://systems/LifePaths.gd")
	var chosen := PATHS._chosen()
	var first := _trade_opening() if chosen == "trade" else {}
	var shown := ending.duplicate(true)
	var id: String = shown.get("id", "")
	var father := _father()
	var couple := _couple()
	var career := _work()
	var money := _swing()
	var opening_is_swing: bool = first.has("trade_week") and money.get("kind") == "trade" and money.get("week") == first.trade_week
	var focus := career
	var record := time_record(mini(GameState.turn, GameState.RUN_TURN_LIMIT))
	var shifts := int(record.shifts)
	var missed := int(record.missed)
	var gigs := GameState.current_job.is_empty() and shifts >= 240
	if id == "with_daeun" and couple != "":
		focus = couple
		if couple != "promise" and _house_choice() == 1 and pick("arc_daeun_wedding_prep") == 2:
			focus = "shared"
		elif career == "new" and couple in ["fear", "tomorrow"]:
			focus = "two"
	elif id == "ordinary_life" and career == "" and father != "":
		focus = father
	elif absi(money.get("net", 0)) >= 5000000 and (career == "" or id == "sangchul_reckoning"):
		focus = "down" if money.net < 0 else "up"
	elif focus == "":
		focus = "shift" if gigs else father
	if focus == "" and id == "healthy_retirement": focus = "pace"
	if id in ["ordinary_life", "healthy_retirement", "with_daeun"] and focus != "":
		shown.title = LIFE.line(focus + "Title")
	var title: String = shown.get("title", "")
	var after := PackedStringArray()
	const LAST_YEAR := preload("res://systems/YearFiveFilm.gd")
	after.append_array(LAST_YEAR.first_night_pages())
	var saturday: Dictionary = CONSEQUENCES.FOUR.memory(GameState.flags.get(CONSEQUENCES.BOOK, {}))
	if not saturday.is_empty():
		_push(work, _notebook_text(saturday.line), saturday.place, saturday.title)
	var autumn := LAST_YEAR.autumn_memory()
	if not autumn.is_empty():
		_push(work, autumn.line, autumn.place, autumn.title)
		after.append(CONSEQUENCES.autumn_after(autumn))
	work["father_reviewed"] = father != ""
	# Identify this paragraph at its source, before more memories are appended.
	work["father_after_index"] = -1
	var dinner := GameState.FOUNDER_CONTRACT.choice(240)
	if career == "sold" and dinner in [0, 1, 2]: after.append(LIFE.line("dinner" + str(dinner)))
	var verses: Array[String] = []
	var images: Array[String] = []
	for key in [focus, father, couple if focus == "two" else career]:
		if key.is_empty() or key in verses: continue
		verses.append(key)
		var place := BUS if key == father else ("office_night" if key == career else CONSEQUENCES.HOME)
		if key == "visit": place = "changwon_hospital_room_empty"
		if key in ["call", "later"]: place = CONSEQUENCES.HOME
		images.append(place)
		if LIFE.COPY.data.has(key + "After"):
			if key == father:
				work["father_after_index"] = after.size()
			after.append(LIFE.line(key + "After"))
	if couple != "" and couple != "promise":
		var home := _home()
		if home != "": after.append(home)
	if not money.is_empty() and not opening_is_swing:
		after.append(_market_memory(money))
	after.append_array(_diner_memory(missed))
	const CREW := preload("res://systems/DispatchCrew.gd")
	var dispatch := CREW.state()
	if int(dispatch.get("links", 0)) > 0:
		after.append(CREW.word("relay") % dispatch.links)
	elif int(dispatch.get("runs", 0)) >= 4:
		after.append(CREW.word("memory") % dispatch.runs)
	var newcomer := CONSEQUENCES.answer("visitor")
	if newcomer in [0, 1]:
		after.append(CONSEQUENCES.text("photoGate" if newcomer == 0 else "photoTail"))
	var light := CONSEQUENCES.answer("closing")
	if light in [0, 1]: after.append(CONSEQUENCES.text("closeDoor" if light == 0 else "closeLight"))
	work["aftermath"] = after
	for i in range(verses.size() - 1, -1, -1):
		var key := verses[i]
		var prose := LIFE.line(key)
		if key in ["up", "down"]:
			if opening_is_swing: continue
			prose = prose % LIFE.won(absi(money.net))
		if key == "shift": prose = prose % shifts
		_push(work, prose, images[i], title)
		if id == "late_call" and key == father: _push_weekend(shown, work)
	if id == "late_call" and father.is_empty(): _push_weekend(shown, work)
	# Keep authored conditionals and the signature / hospital coda. Replace
	# only generic prose that guesses the rent, employer or wedding status.
	if id == "ordinary_life":
		shown.description = LIFE.line("room") + "\n\n" + LIFE.line("gig" if gigs else "evening") + "\n\n" + LIFE.line("rainEnd")
	if id == "healthy_retirement" and contract() >= 0:
		shown.description = LIFE.line("bank") + "\n\n" + LIFE.line("jog")
	if chosen != "":
		var page := PATHS._page(chosen)
		var returned := CONSEQUENCES.opening(page, id)
		if returned.is_empty(): returned = _opening(page, id)
		if not first.is_empty():
			work["opening"] = first
			if not returned.is_empty(): work.aftermath.append(returned.title + "\n" + returned.line)
		else:
			work["opening"] = returned
		if PATHS.book().get("pin", {}).get("road") == chosen and not first.has("trade_week"):
			work["margin"] = _margin(chosen, page, id, father)
	PATHS.present(shown, work)
	if GameState.turn >= 240 and GameState._full_story_run():
		_last_notes(shown, work)
		var decisions: Dictionary = GameState.flags.get(CONSEQUENCES.BOOK, {})
		for note in CONSEQUENCES.FIFTH.notes(decisions):
			work.beats.append(_notebook_text(note.text))
			work.titles.append(note.title)
			work.images.append(CONSEQUENCES.HOME)
		CONSEQUENCES.FIFTH.close(shown, decisions)
		for extra in [CONSEQUENCES.LATE.saturday(id,decisions),
				CONSEQUENCES.LATE.ending(id,decisions),
				CONSEQUENCES.VISIT.ending(id,decisions)]:
			if extra.is_empty(): continue
			work.beats.append(_notebook_text(extra.text))
			work.titles.append(extra.title)
			work.images.append(CONSEQUENCES.HOME)
		shown["notes_in_book"] = true
	# These are the last two notebook beats, before the uninterrupted finale.
	# Add them after the optional fifth-shift prints to preserve image indices.
	var thread: Array = CONSEQUENCES.THREAD.ending(GameState.flags.get(CONSEQUENCES.BOOK, {}))
	if not thread.is_empty():
		var photo := _photograph()
		if not photo.is_empty():
			work["thread_photo"] = photo.code
			work["thread_at"] = work.beats.size()
		for beat in thread:
			work.beats.append(_notebook_text(beat.line))
			work.images.append(CONSEQUENCES.HOME)
			work.titles.append(beat.title)
	return shown


static func hints() -> Array:
	var paths := []
	if contract() >= 0: paths.append(LIFE.line("otherOffice" if contract() == 0 else "otherTeam"))
	var father := _father()
	if father in ["deal", "train", "leftPlatform"]:
		# Even if he left the meeting for Changwon, he could have gone straight there.
		var direct_train := father == "train" and pick("arc_father_passing") == 0
		paths.append(LIFE.line("toDeal" if direct_train else "toTrain"))
	if pick("drama_startup_offer") >= 0: paths.append(LIFE.line("stay" if pick("drama_startup_offer") == 0 else "move"))
	if _couple() in ["fear", "tomorrow"]: paths.append(LIFE.line("earlier"))
	if LIFE.notes().has("audit"): paths.append(LIFE.line("otherSale"))
	return paths
