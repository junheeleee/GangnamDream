extends "res://tools/FullStoryPolicyRun.gd"

const Recruitment = preload("res://systems/HanbitRecruitment.gd")
var first_payable := 0
var first_job := ""
var paid_week := 0
var july_deposit := 0
var august_deposit := 0
var salary_milestones := {}
var shift_promotions := {}
var retry := "--retry-hanbit" in OS.get_cmdline_user_args()
var move_out := "--move-out" in OS.get_cmdline_user_args()
var offer_places := {}


# Short regression traces are discarded by the runner. Keep their working-tree
# provenance accurate when running audit_select before a commit.
func _requires_clean_candidate() -> bool:
	return false


func _policy_index(current: Dictionary, visible_indices: Array[int]) -> int:
	if retry and current.id == "arc_y1_room_viewing":
		return 0 if move_out else 1
	if retry and current.id == "arc_rescue_job":
		return 0 # Earn the deposit on the night shift.
	# Decline overtime at the quarterly review to isolate base pay.
	if current.id == "job_promotion_chance" and 1 in visible_indices:
		return 1
	if current.id == Recruitment.OFFER:
		return 1 if "--decline-hanbit" in OS.get_cmdline_user_args() else 0
	if current.id == "arc_rescue_job":
		# One route lives on day wages until the first office paycheck.
		# The other keeps the first night job and turns Hanbit down.
		return 0 if "--decline-hanbit" in OS.get_cmdline_user_args() else 1
	return super(current, visible_indices)


func _drive_story(story: Node) -> void:
	if story.get("_current").get("id") == Recruitment.OFFER:
		var beat: Control = story.get("_interaction_beat")
		if story.get("_showing_choices"):
			_check_place(story, "choices")
		elif is_instance_valid(beat):
			_check_place(story, "phone")
			var art := "studio_phone.jpg" if move_out else "phone.jpg"
			if beat.get_meta("hands_on_art_path", "") != "res://assets/interaction/" + art:
				_fail("Hanbit reply switched desks")
				return
		elif story.get("_pending_after_result"):
			_check_place(story, "result")
	await super(story)


func _check_place(story: Node, phase: String) -> void:
	if offer_places.has(phase):
		return
	var room: TextureRect = story.get("_bg_img")
	var player: AudioStreamPlayer = BGMPlayer.get("_ambience_player")
	var place := [GameState.turn, GameState.housing, story.get("_event_background_id"),
		BGMPlayer.get("_current_ambience_key")]
	var expected := [41 if retry else 25, "oneroom" if move_out else "gosiwon",
		"apartment" if move_out else "goshiwon_room", "oneroom" if move_out else "goshiwon_hallway"]
	if place != expected or room.texture == null or not player.playing:
		_errors.append("Hanbit %s opened in the wrong home: %s" % [phase, place])
	offer_places[phase] = place


func _drive_main(main: Node) -> bool:
	if retry and GameState.turn == 13:
		# Pass the first opening from its own prompt, then apply in week 29.
		var reading := main.get_node_or_null("YearOneReading")
		if is_instance_valid(reading) and not reading.is_queued_for_deletion() \
				and reading.choice_buttons.size() == 2 and reading.choices[0] == Recruitment.BUDGET.phrase("submit"):
			if not reading.choice_buttons[1].disabled:
				await _activate_button(reading.choice_buttons[1])
			return false
	var flags: Dictionary = GameState.flags
	if not GameState.current_job.is_empty() and first_job.is_empty():
		first_job = str(GameState.current_job.get("id", ""))
		first_payable = int(GameState.get_monthly_payable_income())
	if paid_week == 0 and flags.get("has_received_paycheck", false):
		paid_week = GameState.turn
	var closing: Dictionary = flags.get("full_story_month_cash_view", {}).get("pending", {})
	if closing.has("salary_milestone"):
		salary_milestones[int(closing.closing_turn)] = closing.salary_milestone
	var month := int(closing.get("closing_turn", 0))
	if month in [28, 32]:
		shift_promotions[month] = int(GameState.current_job.get("promotion_count", 0))
		var salary := int(closing.get("salary_paid", 0))
		if month == 28:
			july_deposit = salary
		else:
			august_deposit = salary
	var end_week := 41 if retry else 32
	if GameState.turn <= end_week:
		return await super(main)
	if not offer_places.has_all(["choices", "phone", "result"]):
		_errors.append("missing Hanbit choices, phone or result")
	var weeks := {}
	var session: Dictionary = preload("res://systems/FullStoryFlow.gd").snapshot()
	var reads: Dictionary = session.read_receipts
	for week in range(1, end_week + 1):
		for read in reads.get(str(week), []):
			var id: String = read.event_id
			if id in Recruitment.WEEK or id in ["arc_rescue_job", "arc_job_first_rejection", "arc_invest_guidance"]:
				if weeks.has(id):
					_errors.append("duplicate opening event: " + id)
				weeks[id] = week
	var declined := "--decline-hanbit" in OS.get_cmdline_user_args()
	if Recruitment.allows_rescue(flags, session) != declined:
		_errors.append("losing a later job must not undo the original Hanbit reply")
	var open_dates := {
		Recruitment.APPLICATION: 1,
		Recruitment.INTERVIEW: 38 if retry else 18,
		Recruitment.OFFER: 41 if retry else 25,
	}
	for id: String in open_dates:
		if weeks.get(id) != open_dates[id] or not flags.get(Recruitment.RECEIPT[id], false):
			_errors.append("missing recruitment week/receipt: " + id)
	var prep: Dictionary = flags.get(Recruitment.PREP, {})
	var dates := [prep.get("submitted"), prep.get("practiced"), prep.get("interviewed")]
	if dates != ([29, 33, 38] if retry else [13, 17, 18]):
		_errors.append("missing application, practice or interview")
	if weeks.get("arc_rescue_job") != 10:
		_errors.append("night offer no longer precedes recruitment")
	if retry:
		if first_job != "job_01" or prep.get("started") != 41 or GameState.current_job.get("id") != "job_03":
			_errors.append("late Hanbit offer did not replace the night job")
		_finish_replay({"weeks": weeks, "application": dates})
		return true
	if declined:
		if first_job != "job_01" or first_payable != 1320000 or prep.has("started") or GameState.current_job.get("id") != "job_01":
			_errors.append("declining Hanbit lost the existing night job")
		# W32 is the night job's sixth payday. A real promotion adds
		# the contractual 150,000 even if the player refused Hanbit.
		var promotions := int(shift_promotions.get(32, -1))
		if shift_promotions.get(28) != 0 or promotions not in [0, 1] or july_deposit != 1320000 or august_deposit != 1320000 + promotions * 150000:
			_errors.append("night job pay must follow its own promotion record")
	elif first_job != "job_03" or first_payable != 1680000 or prep.get("started") != 25:
		_errors.append("first Hanbit paycheck or employment is incorrect")
	elif july_deposit != 1680000 or august_deposit != 2240000:
		_errors.append("July or August payroll deposit differs from the contract")
	var expected := {
		28: {"kind": "partial", "won": 1680000},
		32: {"kind": "full", "won": 2240000},
	}
	if declined:
		expected = {12: {"kind": "first", "won": 1320000}}
	if salary_milestones != expected:
		_errors.append("first salary was restaged, mistimed or attributed to the wrong job")
	if not weeks.has("arc_job_first_rejection"):
		_errors.append("the other employer's rejection disappeared")
	if paid_week == 0 or int(weeks.get("arc_invest_guidance", 0)) < paid_week:
		_errors.append("investment advice must follow the first paycheck")
	_finish_replay({"weeks":weeks, "declined":declined,
		"promotions":shift_promotions, "july_deposit":july_deposit, "august_deposit":august_deposit, "salary_milestones":salary_milestones, "first_job":first_job, "first_payable":first_payable, "paycheck_week":paid_week})
	return true


func _finish_replay(report: Dictionary) -> void:
	report["offer_places"] = offer_places
	report["errors"] = _errors
	print("HANBIT_CALENDAR_REPLAY ", JSON.stringify(report))
	_shutdown_started = true
	call_deferred("_graceful_shutdown", 0 if _errors.is_empty() else 1)
