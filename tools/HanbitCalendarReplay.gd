extends "res://tools/FullStoryPolicyRun.gd"

const Recruitment = preload("res://systems/HanbitRecruitment.gd")
var first_payable := 0
var first_job := ""
var paid_week := 0
var may_deposit := 0
var june_deposit := 0
var salary_milestones := {}


# Short regression traces are discarded by the runner. Keep their working-tree
# provenance accurate when running audit_select before a commit.
func _requires_clean_candidate() -> bool:
	return false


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
	var closing: Dictionary = flags.get("full_story_month_cash_view", {}).get("pending", {})
	if closing.has("salary_milestone"):
		salary_milestones[int(closing.closing_turn)] = closing.salary_milestone
	match int(closing.get("closing_turn", 0)):
		20: may_deposit = int(closing.get("monthly_income", 0))
		24: june_deposit = int(closing.get("monthly_income", 0))
	if GameState.turn < 25:
		return await super(main)
	var weeks := {}
	var session: Dictionary = preload("res://systems/FullStoryFlow.gd").snapshot()
	var reads: Dictionary = session.read_receipts
	for week in range(1, 25):
		for read in reads.get(str(week), []):
			var id: String = read.event_id
			if id in Recruitment.WEEK or id in ["arc_rescue_job", "arc_job_first_rejection", "arc_invest_guidance"]:
				if weeks.has(id):
					_errors.append("duplicate opening event: " + id)
				weeks[id] = week
	var declined := "--decline-hanbit" in OS.get_cmdline_user_args()
	if Recruitment.allows_rescue(flags, session) != declined:
		_errors.append("losing a later job must not undo the original Hanbit reply")
	for id: String in Recruitment.WEEK:
		if weeks.get(id) != Recruitment.WEEK[id] or not flags.get(Recruitment.RECEIPT[id], false):
			_errors.append("missing recruitment week/receipt: " + id)
	if declined:
		if weeks.get("arc_rescue_job", 0) <= Recruitment.WEEK[Recruitment.OFFER] or first_job != "job_01":
			_errors.append("declined offer did not reopen the rescue job")
	elif weeks.has("arc_rescue_job") or first_job != "job_03" or first_payable != 1680000:
		_errors.append("first Hanbit paycheck or employment is incorrect")
	if not declined and (may_deposit != 1680000 or june_deposit != 2240000):
		_errors.append("May or June payroll deposit differs from the contract")
	var expected := {
		20: {"kind": "partial", "won": 1680000},
		24: {"kind": "full", "won": 2240000},
	}
	if declined:
		expected = {20: {"kind": "first", "won": 1320000}}
	if salary_milestones != expected:
		_errors.append("first salary was restaged, mistimed or attributed to the wrong job")
	if not weeks.has("arc_job_first_rejection"):
		_errors.append("the other employer's rejection disappeared")
	if paid_week == 0 or int(weeks.get("arc_invest_guidance", 0)) < paid_week:
		_errors.append("investment advice must follow the first paycheck")
	print("HANBIT_CALENDAR_REPLAY ", JSON.stringify({"weeks":weeks, "declined":declined,
		"may_deposit":may_deposit, "june_deposit":june_deposit, "salary_milestones":salary_milestones, "first_job":first_job, "first_payable":first_payable, "paycheck_week":paid_week, "errors":_errors}))
	_shutdown_started = true
	call_deferred("_graceful_shutdown", 0 if _errors.is_empty() else 1)
	return true
