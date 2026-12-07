extends RefCounted

const FLOW := preload("res://systems/FullStoryFlow.gd")
const DAEUN := "arc_y1_daeun_second_crossing"
const JIYEON := "arc_y1_jiyeon_second_crossing"
const REENTRY := "arc_y1_relationship_reentry_none"
const DOOR := "arc_y1_open_door_none"
const CALL := "arc_y1_close_hyunsu_call"
const LABELS := {
	"contacts": ["연락처", "Contacts"],
	"calendar": ["일정", "Calendar"],
	"daeun": ["김다은", "Kim Daeun"],
	"jiyeon": ["한지연", "Han Jiyeon"],
	"hyunsu": ["현수", "Hyunsu"],
	"sangchul": ["임상철", "Im Sangchul"],
	"jaehyuk": ["최재혁", "Choi Jaehyuk"],
	"work": ["직장", "Work"],
	"close": ["닫기", "Close"],
}

static func label(key: String) -> String:
	if key == "skip_all":
		return LocaleManager.ui("이번에는 어디에도 가지 않는다", "Skip all appointments this time")
	var entry: Array = LABELS[key]
	return LocaleManager.ui(entry[0], entry[1])

static func read(id: String) -> bool:
	var weeks: Dictionary = FLOW.snapshot().get("read_receipts", {})
	for records in weeks.values():
		for record in records:
			if record.get("event_id") == id:
				return true
	return false

static func week_has_choice(week: int) -> bool:
	var records: Array = FLOW.snapshot().get("read_receipts", {}).get(str(week), [])
	return not records.is_empty()

# Only fill a free October evening after the actual September outing.
static func october_return() -> String:
	if GameState.turn not in [39, 40] or not FLOW.is_full_run():
		return ""
	var september: Array = FLOW.snapshot().get("read_receipts", {}).get("35", [])
	for record in september:
		if record.get("choice_index") != 0:
			continue
		var destination := ""
		match str(record.get("event_id")):
			"arc_daeun_02_regular":
				destination = "callback_daeun_supportive_warmth"
			"arc_y1_jiyeon_relationship_reentry":
				destination = "arc_y1_jiyeon_last_table"
		if not destination.is_empty() and not read(destination):
			return destination
	return ""

static func options(root: String) -> Dictionary:
	var choices := {}
	match root:
		DAEUN:
			choices[DAEUN] = "daeun"
			choices["arc_daeun_02_regular"] = "close"
		JIYEON:
			choices[JIYEON] = "jiyeon"
			choices["arc_jiyeon_02_store"] = "close"
		REENTRY:
			if read("arc_daeun_01_meet") and GameState.get_cast_affinity("daeun") >= 8 and not read("arc_daeun_02_regular"):
				choices["arc_daeun_02_regular"] = "daeun"
			if read(JIYEON):
				choices["arc_y1_jiyeon_relationship_reentry"] = "jiyeon"
			if GameState.housing != "gosiwon" and read("arc_housing_new_life") and read("arc_hyunsu_night_talk"):
				choices["arc_y1_hyunsu_relationship_reentry"] = "hyunsu"
			choices[REENTRY] = "close"
		DOOR:
			if read("arc_sangchul_01_meet") or read("sangchul_meet"):
				choices["arc_y1_sangchul_open_door"] = "sangchul"
			if read("arc_jaehyuk_01_reunion"):
				choices["arc_y1_jaehyuk_open_door"] = "jaehyuk"
			if not GameState.current_job.is_empty():
				choices["arc_y1_current_route_open_door"] = "work"
			choices[DOOR] = "skip_all"
	return choices

static func closing_call() -> bool:
	return GameState.housing != "gosiwon" and read("arc_y1_hyunsu_relationship_reentry") and not read(CALL)
