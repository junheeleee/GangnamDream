extends RefCounted

## Opening recruitment calendar shared by the public demo and the full story.
const APPLICATION := "story_pressure"
const INTERVIEW := "v2_hanbit_interview"
const OFFER := "v2_hanbit_offer_message"
const WEEK := {APPLICATION: 1, INTERVIEW: 5, OFFER: 17}
const PREFIX := "receipt:application:hanbit_ops_2026q1:"
const RECEIPT := {
	APPLICATION: PREFIX + "submitted",
	INTERVIEW: PREFIX + "interviewed",
	OFFER: PREFIX + "resolved",
}


static func scheduled_event(week: int, flags: Dictionary) -> String:
	if flags.has(PREP):
		var work: Dictionary = flags[PREP]
		if not flags.get(RECEIPT[OFFER], false) and GameState.current_job.get("id", "") in ["", "job_01", "job_02"] and not flags.get("startup_founded", false):
			for dates in ROUNDS:
				if week == dates[2] and work.get("submitted") == dates[0] and work.get("practiced") == dates[1]:
					return INTERVIEW
				if week == dates[3] and work.get("interviewed") == dates[2]:
					return OFFER
		return ""
	if week == WEEK[INTERVIEW] and flags.get(RECEIPT[APPLICATION], false):
		return INTERVIEW
	if week == WEEK[OFFER] and flags.get(RECEIPT[INTERVIEW], false):
		return OFFER
	return ""


static func appointment_week(month: int) -> int:
	for id in [INTERVIEW, OFFER]:
		var week: int = WEEK[id]
		if (week - 1) / 4 + 1 == month:
			return week
	return 0


static func allows_rescue(flags: Dictionary, full_session: Dictionary) -> bool:
	if not flags.get(RECEIPT[INTERVIEW], false):
		return true
	if flags.get(RECEIPT[OFFER], false):
		var reads: Dictionary = full_session.get("read_receipts", {})
		var reply_week: int = WEEK[OFFER]
		if flags.has(PREP):
			reply_week = 0
			for dates in ROUNDS:
				if int(flags[PREP].get("interviewed", 0)) == dates[2]:
					reply_week = dates[3]
					break
		for read in reads.get(str(reply_week), []):
			if read.get("event_id") == OFFER and read.get("choice_index") == 1:
				return true
	return false


# Only a fresh W1 opts into this hiring calendar. Keep legacy submitted
# applications on their original dates, even across a demo-to-full handoff.
const PREP := "hanbit_fieldwork"
const ROUNDS := [[13, 17, 18, 25], [29, 33, 38, 41]]
const BUDGET := preload("res://systems/LivingBudget.gd")


static func opportunity(week: int, flags: Dictionary) -> String:
	if not flags.has(PREP) or flags.get(RECEIPT[OFFER], false) or week > 33:
		return ""
	var job: String = GameState.current_job.get("id", "")
	if job not in ["", "job_01", "job_02"] or flags.get("startup_founded", false):
		return ""
	var book: Dictionary = flags.get(BUDGET.BOOK, {})
	for dates in ROUNDS:
		if week == dates[0]:
			if not job.is_empty():
				return "apply"
			for row in book.values():
				if int(row.get("earned", 0)) > 0:
					return "apply"
			for work in flags.get(BUDGET.WORK, {}).values():
				if int(work.get("sorted", 0)) > 0:
					return "apply"
			var weekly: Dictionary = flags.get("full_story_flow_preview", {}).get("routine_receipts", {})
			if weekly.get("8", {}).get("night_shift_worked", false) or weekly.get("3", {}).has("warehouse_pay"):
				return "apply"
			return "need"
		if week == dates[1] and int(flags[PREP].get("submitted", 0)) == dates[0]:
			return "practice"
	return ""


static func take_dispatch(week: int) -> bool:
	if GameState.turn != week or not GameState.current_job.is_empty() or opportunity(week, GameState.flags) != "practice":
		return false
	var prep: Dictionary = GameState.flags[PREP]
	if int(prep.get("study_week", 0)) == week or int(prep.get("last_mail", 0)) == week or BUDGET.extra_due(week):
		return false
	prep["dispatch_week"] = week
	return true


static func record_training(week: int, action: String, quality: int) -> String:
	var flags := GameState.flags
	if action not in ["apply", "practice"] or opportunity(week, flags) != action or BUDGET.extra_due(week):
		return ""
	# The evening was spent even when the application fell through.
	flags[PREP]["study_week"] = week
	if quality < 2:
		return BUDGET.line("failed") + (" " + BUDGET.line("later") % 8 if week < 29 else "")
	if action == "apply":
		flags[PREP]["submitted"] = week
		flags[RECEIPT[APPLICATION]] = true
		return BUDGET.line("sent")
	flags[PREP]["practiced"] = week
	return BUDGET.line("invite")


static func completed(id: String, week: int, flags: Dictionary, index: int) -> void:
	if id == APPLICATION and week == 1:
		flags[PREP] = {}
	elif id in [INTERVIEW, OFFER]:
		# The accept choice has already changed the job by result close.
		var eligible := scheduled_event(week, flags) == id
		if id == OFFER and flags.has(PREP) and index == 0:
			for dates in ROUNDS:
				if week == dates[3] and flags[PREP].get("interviewed") == dates[2] and GameState.current_job.get("id") == "job_03":
					eligible = true
					flags[PREP]["started"] = week
		if not eligible:
			return
		flags[RECEIPT[id]] = true
		if id == INTERVIEW and flags.has(PREP):
			flags[PREP]["interviewed"] = week


static func prose(id: String, original: String, result: bool) -> String:
	if id == APPLICATION and result:
		return BUDGET.line("jobstart")
	if not GameState.flags.has(PREP) or result:
		return original
	if id == INTERVIEW:
		return BUDGET.line("intro") + "\n\n" + original.split("\n\n", true, 1)[1]
	if id == OFFER:
		return original.left(original.rfind("\n\n")) + "\n\n" + BUDGET.line("offer")
	return original
