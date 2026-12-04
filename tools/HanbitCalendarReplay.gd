extends "res://tools/FullStoryPolicyRun.gd"

const Recruitment = preload("res://systems/HanbitRecruitment.gd")
var first_payable := 0
var first_job := ""
var paid_week := 0


func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	if current.id == Recruitment.OFFER:
		return 1 if "--decline-hanbit" in OS.get_cmdline_user_args() else 0
	if current.id == "arc_rescue_job":
		return 0
	return super(current, visible_indices)


func _drive_main(main: Node) -> bool:
	var flags: Dictionary = GameState.flags
	if not GameState.current_job.is_empty() and first_job.is_empty():
		first_job = str(GameState.current_job.get("id", ""))
		first_payable = int(GameState.get_monthly_payable_income())
	if paid_week == 0 and flags.get("has_received_paycheck", false):
		paid_week = GameState.turn
	if GameState.turn < 25:
		return await super(main)
	var weeks := {}
	var reads: Dictionary = preload("res://systems/FullStoryFlow.gd").snapshot().read_receipts
	for week in range(1, 25):
		for read in reads.get(str(week), []):
			var id: String = read.event_id
			if id in Recruitment.WEEK or id in ["arc_rescue_job", "arc_job_first_rejection", "arc_invest_guidance"]:
				if weeks.has(id):
					_errors.append("duplicate opening event: " + id)
				weeks[id] = week
	var declined := "--decline-hanbit" in OS.get_cmdline_user_args()
	for id: String in Recruitment.WEEK:
		if weeks.get(id) != Recruitment.WEEK[id] or not flags.get(Recruitment.RECEIPT[id], false):
			_errors.append("missing recruitment week/receipt: " + id)
	if declined:
		if weeks.get("arc_rescue_job", 0) <= Recruitment.WEEK[Recruitment.OFFER] or first_job != "job_01":
			_errors.append("declined offer did not reopen the rescue job")
	elif weeks.has("arc_rescue_job") or first_job != "job_03" or first_payable != 1680000:
		_errors.append("first Hanbit paycheck or employment is incorrect")
	if paid_week == 0 or int(weeks.get("arc_invest_guidance", 0)) < paid_week:
		_errors.append("investment advice must follow the first paycheck")
	print("HANBIT_CALENDAR_REPLAY ", JSON.stringify({"weeks":weeks, "declined":declined,
		"first_job":first_job, "first_payable":first_payable, "paycheck_week":paid_week, "errors":_errors}))
	_shutdown_started = true
	call_deferred("_graceful_shutdown", 0 if _errors.is_empty() else 1)
	return true
