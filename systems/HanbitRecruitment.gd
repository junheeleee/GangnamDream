extends RefCounted

## Opening recruitment calendar shared by the public demo and the full story.
const APPLICATION := "story_pressure"
const INTERVIEW := "v2_hanbit_interview"
const OFFER := "v2_hanbit_offer_message"
const PREFIX := "receipt:application:hanbit_ops_2026q1:"
const RECEIPT := {
	APPLICATION: PREFIX + "submitted",
	INTERVIEW: PREFIX + "interviewed",
	OFFER: PREFIX + "resolved",
}


const TABLE := preload("res://content/meta/story_schedule.json")
const PREP := "hanbit_fieldwork"
const BUDGET := preload("res://systems/LivingBudget.gd")

# Keep the application, practice, interview and reply dates in sync with
# the schedule even when its rows are reordered.
static var WEEK := {APPLICATION: 1}
static var ROUNDS: Array = []


static func _static_init() -> void:
	var replies := {}
	var rows: Array = TABLE.data.slots.hanbit_recruitment
	for row in rows:
		var rule: Dictionary = row.when.hanbit
		if rule.has("legacy"):
			WEEK[row.id] = int(row.weeks[0])
		elif rule.has("interviewed"):
			replies[int(rule.interviewed)] = int(row.weeks[0])
	for row in rows:
		if row.id == INTERVIEW and row.when.hanbit.has("submitted"):
			var rule: Dictionary = row.when.hanbit
			var week := int(row.weeks[0])
			var dates := [int(rule.submitted), int(rule.practiced), week, replies[week]]
			dates.make_read_only()
			ROUNDS.append(dates)
	ROUNDS.sort_custom(func(a, b): return a[0] < b[0])
	WEEK.make_read_only()
	ROUNDS.make_read_only()


static func _on_week(value: Variant, week: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and value == week


static func qualifies(id: String, rule: Dictionary, flags: Dictionary) -> bool:
	# Only new games have a preparation record. An empty one still opts in.
	if rule.has("legacy"):
		var prior := APPLICATION if id == INTERVIEW else INTERVIEW
		return not flags.has(PREP) and flags.get(RECEIPT[prior], false)
	if not flags.get(PREP) is Dictionary or flags.get(RECEIPT[OFFER], false):
		return false
	if GameState.current_job.get("id", "") not in ["", "job_01", "job_02"] or flags.get("startup_founded", false):
		return false
	var work: Dictionary = flags[PREP]
	if id == INTERVIEW:
		return _on_week(work.get("submitted"), rule.submitted) and _on_week(work.get("practiced"), rule.practiced)
	return _on_week(work.get("interviewed"), rule.interviewed)


# The demo and result close need the appointment itself. Only the story
# director suppresses an appointment for a receipt that is already present.
static func scheduled_event(week: int, flags: Dictionary) -> String:
	for row in TABLE.data.slots.hanbit_recruitment:
		if week == row.weeks[0] and qualifies(row.id, row.when.hanbit, flags):
			return row.id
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


static func opportunity(week: int, flags: Dictionary) -> String:
	if not flags.has(PREP) or flags.get(RECEIPT[OFFER], false) or week > ROUNDS.back()[1]:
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
		return BUDGET.line("failed") + (" " + BUDGET.line("later") % 8 if week < ROUNDS.back()[0] else "")
	if action == "apply":
		flags[PREP]["submitted"] = week
		flags[RECEIPT[APPLICATION]] = true
		return BUDGET.line("sent")
	flags[PREP]["practiced"] = week
	return BUDGET.line("invite")


static func completed(id: String, week: int, flags: Dictionary, index: int) -> void:
	if id == APPLICATION and week == WEEK[APPLICATION]:
		flags[PREP] = {}
	elif id in [INTERVIEW, OFFER]:
		# The accept choice has already changed the job by result close.
		var eligible := scheduled_event(week, flags) == id
		if id == OFFER and flags.get(PREP) is Dictionary and index == 0:
			for dates in ROUNDS:
				if week == dates[3] and _on_week(flags[PREP].get("interviewed"), dates[2]) and GameState.current_job.get("id") == "job_03":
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
