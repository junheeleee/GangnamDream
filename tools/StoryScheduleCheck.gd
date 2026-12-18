extends Node
## A save may have an empty preparation record, both account actions or a
## pending interview. Never manufacture a choice, job or relationship on read.

const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const HANBIT := preload("res://systems/HanbitRecruitment.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
var errors: Array[String] = []


func _expect(actual: String, expected: String, test: String) -> void:
	if actual != expected:
		errors.append("%s expected %s, got %s" % [test, expected, actual])


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	GameState.current_job = {}
	_check_first_year()
	_check_row_selection()
	if errors.is_empty():
		print("STORY_SCHEDULE_CHECK_OK")
	else:
		push_error("STORY_SCHEDULE_CHECK_FAIL " + str(errors))
	get_tree().quit(0 if errors.is_empty() else 1)


func _check_first_year() -> void:
	var flags := {HANBIT.PREP: {}}
	for week in range(1, 12):
		var expected: String = {7: "arc_job_first_rejection", 10: "arc_rescue_job"}.get(week, "")
		_expect(SCHEDULE.pick("before_recruitment", week, flags), expected, "week %d" % week)
		_expect(SCHEDULE.pick("before_recruitment", week, {}), "", "no preparation")
	for key in ["startup_intent", "creator_started", "arc_rescue_job_seen"]:
		flags[key] = true
		_expect(SCHEDULE.pick("before_recruitment", 10, flags), "", key)
		_expect(SCHEDULE.pick("after_wall", 28, flags), "", key)
		flags.erase(key)
	var both := {"lent_account": true, "kept_clean_hands": true}
	_expect(SCHEDULE.pick("after_cafe", 7, both), "", "early")
	_expect(SCHEDULE.pick("after_cafe", 8, both), "arc_temptation_fallout", "conflicting history")
	both.arc_temptation_fallout_seen = true
	_expect(SCHEDULE.pick("after_cafe", 8, both), "arc_job_first_rejection", "no false refusal")
	both.lent_account = false
	_expect(SCHEDULE.pick("after_cafe", 8, both), "arc_temptation_clean", "refused")
	flags[HANBIT.RECEIPT[HANBIT.INTERVIEW]] = true
	_expect(SCHEDULE.pick("after_wall", 12, flags), "arc_rescue_job", "legacy")
	flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.flags = flags
	_expect(SCHEDULE.pick("after_wall", 12, flags), "", "pending offer")
	_expect(SCHEDULE.pick("before_recruitment", 10, flags), "arc_rescue_job", "dated takes precedence")
	GameState.current_job = {"id": "job_01"}
	_expect(SCHEDULE.pick("before_recruitment", 7, flags), "", "employed")
	_expect(SCHEDULE.pick("after_cafe", 12, {}), "", "employed legacy")
	_expect(SCHEDULE.pick("after_wall", 12, {}), "", "employed rescue")


func _check_row_selection() -> void:
	var rows := [
		{"id": "later", "weeks": [1, null], "priority": 20, "when": {}},
		{"id": "first", "weeks": [2, 4], "priority": 10,
		"when": {"job": "job_01", "min_money": 10, "max_money": 15, "all": ["asked"]},
		"prefer": {"relationship": {"person": "friend", "stages": ["close"], "min_affinity": 8}},
		"fallback": "alone"},
	]
	var flags := {"asked": true}
	GameState.cast = {}
	GameState.money = 10
	_expect(SCHEDULE.select(rows, 2, flags), "alone", "eligible fallback")
	_expect(str(GameState.cast.size()), "0", "no preview write")
	GameState.cast = {"friend": {"stage": "close", "affinity": 8}}
	_expect(SCHEDULE.select(rows, 4, flags), "first", "priority and inclusive end")
	_expect(SCHEDULE.select(rows, 5, flags), "later", "outside window")
	_expect(SCHEDULE.select(rows, 3, {}), "later", "no fallback outside eligibility")
	GameState.cast.friend.affinity = 7
	_expect(SCHEDULE.select(rows, 3, flags), "alone", "low affinity")
	for amount in [9, 16]:
		GameState.money = amount
		_expect(SCHEDULE.select(rows, 3, flags), "later", "money outside range")
