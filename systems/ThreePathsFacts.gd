extends RefCounted
## Snapshot the facts used by each reading. Choices use the same positions
## after a language change, a save, or a later review of this week.
const VISITS := preload("res://systems/StoryVisits.gd")
const SPEECH := preload("res://systems/JiyeonSpeech.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const AUTUMN := preload("res://systems/AutumnMeetings.gd")
const WEEKEND := preload("res://systems/DaeunWeekendScene.gd")
const COST := preload("res://systems/YearThreeFilm.gd")
const HISTORY := preload("res://systems/FamilyDoorHistory.gd")
const INVITATION := preload("res://systems/CasinoInvitation.gd")


static func _answer(id: String) -> int:
	var row := FILM.choice_receipt(id)
	if row.is_empty(): return VISITS.chose(id)
	var value: Variant = row.get("choice_index")
	return int(value) if HISTORY._index(value, 16) else -1


static func _week(id: String) -> int:
	var value: Variant = FILM.choice_receipt(id).get("turn", VISITS.when(id))
	return int(value) if HISTORY._index(value, 241) else 0


static func partner() -> String:
	if VISITS.daeun_live(): return "daeun"
	# The exam invitation is not the answer at Seoul Station. An older
	# acceptance can predate the separate romance flag.
	if not SPEECH.close_now(): return ""
	var choice := _answer(VISITS.SEOUL)
	if choice == 0 or (choice < 0 and GameState.flags.get("jiyeon_lovers_acknowledged", false)):
		return "jiyeon"
	return ""


static func _broker(cost: String) -> String:
	# W146 may reverse an earlier decision about the network, just as it
	# does in the network bill. A report or a later break is final.
	if not VISITS.sangchul_recall_allowed("arc_y4_network_bill", "used_sangchul_knowingly") or VISITS.any_flag([
			"sangchul_forgiven", "cleared_father_debt_from_sangchul"]):
		return "jo"
	if cost == COST.COST_LEVERAGED: return "leveraged"
	if cost == COST.COST_BURIED: return "buried"
	# Older games can lack the record of the cafe confrontation.
	if cost.is_empty():
		if GameState.flags.get("sangchul_leveraged", false): return "leveraged"
		if GameState.flags.get("sangchul_truth_buried", false): return "buried"
	return "jo"


static func _reason(known: bool) -> int:
	var invite := INVITATION.record()
	if int(invite.get("played", 0)) > 0 or not invite.get("marks", []).is_empty():
		return 47
	for holding in GameState.portfolio.values():
		if holding is Dictionary and float(holding.get("quantity", 0)) > 0:
			return 48
	if known or GameState.flags.get("y2_fee_invoice_seen", false) or _answer("arc_y2_fee_invoice") in [0, 1]:
		return 49
	return 50


static func _news() -> bool:
	# The witness call may still be due after week 153. Its two answers
	# both establish that the trial started, unlike a report by itself.
	const PHONE := "callback_jaehyuk_reported_witness"
	var week := _week(PHONE)
	if week < 1 or week >= 153 or _answer(PHONE) not in [0, 1]: return false
	var reported := "arc_jaehyuk_04b_counter"
	var arrest := "arc_y3_shovel_news"
	return ((_answer(reported) == 0 or GameState.flags.get("jaehyuk_reported", false)) and _week(reported) <= week) \
		or ((_answer(arrest) == 0 or GameState.flags.get("shovel_news_seen", false)) and _week(arrest) <= week)


static func _autumn(id: String, length: int) -> bool:
	var row := FILM.choice_receipt(id)
	var ticket: Variant = row.get("autumn_answers")
	return ticket is String and ticket.length() == length and AUTUMN.valid_receipt(id, _week(id), ticket)


static func _bike() -> int:
	match _answer("arc_y2_twenty_receipt"):
		0: return 230
		1:
			if _answer("arc_y2_twenty_bus") in [0, 2]: return 231
	return 0


static func stamp(part: String) -> Dictionary:
	if part not in ["sat", "mon", "desk"]: return {}
	var f := GameState.flags
	var m := {"part":part, "path":"", "partner":partner(),
		"home":ImageRegistry._housing_background_id(GameState.housing), "job":str(GameState.current_job.get("id",""))}
	if part != "desk":
		m.held = f.get(WEEKEND.HELD, false) and not VISITS.any_flag([
			"daeun_envelope_mother", "daeun_envelope_bus", "daeun_envelope_door"])
	if part == "mon":
		# The original menu listed the last two options in reverse order.
		m["protected"] = 1 if f.get("arc_y4_three_promises_protected_deal", false) else \
			(2 if f.get("arc_y4_three_promises_protected_person", false) else 0)
		return m
	var cost := COST.cost_scene()
	m.broker = _broker(cost)
	m.friend = f.get("arc_intro_hyunsu_seen", false) or GameState.cast.get("hyunsu", {}).get("met", false)
	if part == "sat":
		m.knows_jo = _answer("arc_y2_fee_price") in [0, 1]
		m.reason = _reason(m.knows_jo)
		m.news = _news()
		return m
	m.original = VISITS.any_flag(["arc_y4_three_promises_protected_deal", "arc_y4_missed_cost_repaired_deal"])
	m.engaged = m.partner == "daeun" and f.get("daeun_married", false)
	m.knows_sangchul = not cost.is_empty() or VISITS.any_flag([
		"sangchul_truth_known", "imga_cafe_seen", "sangchul_truth_buried", "sangchul_leveraged"])
	var week := _week(FILM.BROKER_CONVERSATION)
	m.learned = week >= 1 and week <= 48 and _answer(FILM.BROKER_CONVERSATION) == 0
	m.room = GameState.housing == "gosiwon"
	m.told = _autumn(AUTUMN.SCENES.sep, 5) and AUTUMN.origin().story
	m.slippers = _autumn(AUTUMN.SCENES.w85, 3) and not f.get("autumn_package_seen", false)
	m.bike = _bike()
	return m
