extends RefCounted
## Optional actions on a specific live clue. A preview has no receipt.
const VISITS := preload("res://systems/StoryVisits.gd")
const JIYEON_DEPARTURE := "arc_y3_jiyeon_departure"
const FILM := preload("res://systems/YearOneFilm.gd")
const Y5 := preload("res://systems/YearFiveFilm.gd")
const WORDS := preload("res://locale/later_outings.json")
const STATE := Y5.OUTING_STATE
const REVIEW := ["arc_y4_three_promises", "arc_y4_three_promises_deal_only"]
const STEPS := {
	"coffee": ["ask_coffee", "read_coffee", "visit_coffee"],
	"fees": ["ask_fees", "read_fees"],
	"pitch": ["note_pitch", "ask_pitch"],
	"ticket": ["ask_station", "go_station"],
	"copy": ["ask_copy", "receive_copy", "open_copy"],
	"clinic": ["ask_clinic"],
	"soup": ["ask_soup", "book_soup"],
	"ward": ["ask_ward", "book_ward"],
}

static func line(key: String) -> String:
	return str(WORDS.data[key][LocaleManager.language])

static func stage(key: String) -> int:
	return int(GameState.flags.get(STATE, {}).get(key, {}).get("stage", 0))

static func recorded_week(key: String) -> int:
	var entry: Dictionary = GameState.flags.get(STATE, {}).get(key, {})
	return int(entry.get("first_week", entry.get("week", 0)))

static func available(id: String, choices: bool, finished: bool, idx: int, free_evening: bool) -> String:
	var week := int(GameState.turn)
	if week <= 48:
		return ""
	if week <= 96:
		if id == "arc_y2_sangchul_source_review" and finished and idx in [0, 1]:
			return "fees"
		if FILM.shared_number() and not VISITS.busan(week) and VISITS.jiyeon_status() not in ["apart","left"]:
			if id == "arc_jiyeon_03_offer" and finished and idx == 1:
				return "coffee"
			if finished and free_evening and FILM.choice_receipt("arc_jiyeon_03_offer").get("choice_index") == 1 and stage("coffee") > 0 and stage("coffee") < 3:
				return "coffee"
	elif week <= 144 and choices:
		if id == "arc_jaehyuk_03_pitch" and not VISITS.any_flag(VISITS.BLOCKED.jaehyuk):
			return "pitch"
		if id == JIYEON_DEPARTURE and not FILM.read(id):
			return "ticket"
	elif id == "arc_y4_body_witness" and week > 144 and week <= 192 and finished and idx == 0:
		return "clinic"
	elif week == 153 and finished and idx == 2 and id in REVIEW:
		# The new 27th-floor visit hands him a nameplate, not a marked loan form.
		if FILM.choice_receipt(id).has("three_paths"): return ""
		return "copy"
	elif week >= 200 and week <= 216 and finished and Y5.far_from_goal():
		if week <= 208 and not preload("res://systems/LateStory.gd").retired(Y5.GUKBAP) and (id == "hyunsu_year5_call" or free_evening) and Y5.hyunsu_ready(GameState.flags) and stage("soup") < 2:
			return "soup"
		if week >= 209 and free_evening and GameState.flags.get("father_crisis_stabilized", false) and VISITS.channel("father",week)!="" and stage("ward") < 2:
			return "ward"
	return ""

static func next_step(key: String) -> String:
	if key=="ward" and VISITS.channel("father",GameState.turn)=="": return ""
	if key=="coffee" and (VISITS.busan(GameState.turn) or VISITS.jiyeon_status() in ["apart","left"]): return ""
	if key=="pitch" and VISITS.any_flag(VISITS.BLOCKED.jaehyuk): return ""
	if key=="clinic" and VISITS.daeun_ended(): return ""
	var n := stage(key)
	if n >= STEPS[key].size():
		return ""
	if key == "coffee" and n == 2 and GameState.turn <= recorded_week(key):
		return ""
	return str(STEPS[key][n])

static func advance(key: String, step: String) -> bool:
	if step.is_empty() or step != next_step(key):
		return false
	var state: Dictionary = GameState.flags.get(STATE, {})
	var first := recorded_week(key) if stage(key) > 0 else int(GameState.turn)
	state[key] = {"stage": stage(key) + 1, "week": GameState.turn, "first_week": first}
	GameState.flags[STATE] = state
	return true

static func page(key: String) -> String:
	if key == "ticket" and stage(key) == 1 and VISITS.exam_couple():
		return line("couple_ticket_1")
	return line(key + "_" + str(stage(key)))

static func location(key: String, source: String) -> String:
	if key == "ticket" and stage(key) == 2:
		return "seoul_station_parents_concourse"
	if key == "coffee" and stage(key) == 3:
		return "cafe"
	if key == "clinic":
		return "hospital"
	return source

static func choice(id: String, idx: int, original: String) -> String:
	if id == "race_mentor_truth" and idx == 1:
		return preload("res://systems/YearOneFilm.gd").line("race_mentor_wager")
	if id == "arc_y2_sangchul_chosen_door" and idx == 0 and stage("fees") == 2:
		return line("fee_question")
	return original

static func result(id: String, idx: int, original: String, exam_ticket: bool = false) -> String:
	if id == JIYEON_DEPARTURE and stage("ticket") == 2:
		var prefix := "couple_" if exam_ticket else ""
		return line(prefix + "gate_text_" + str(idx))
	if id == "arc_y2_sangchul_chosen_door" and idx == 0 and stage("fees") == 2:
		return line("fee_answer") + "\n\n" + original
	if id == "arc_jaehyuk_03_pitch" and idx == 2 and stage("pitch") == 2:
		return original + "\n\n" + line("pitch_home")
	return original
