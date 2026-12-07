extends RefCounted

const WORDS := preload("res://locale/year_three_choices.json")
const CAFE_CONVERSATION := [
	"arc_sangchul_card_at_confrontation", "arc_sangchul_confrontation",
	"arc_sangchul_stairwell", "arc_sangchul_buried_silence", "arc_sangchul_reckoning",
]


static func line(key: String) -> String:
	return str(WORDS.data[key][LocaleManager.language])


static func left_cafe(id: String, result: bool, choice: int, paragraph: int) -> bool:
	if result and choice == 0:
		return (id == "arc_sangchul_stairwell" and paragraph >= 1) \
			or (id == "arc_sangchul_buried_silence" and paragraph >= 2)
	return false


static func opening(id: String, source: String) -> String:
	if id != "story_three_year" or GameState.turn != 141:
		return source
	var state := preload("res://systems/FullStoryFlow.gd").snapshot()
	var reads: Dictionary = state.get("read_receipts", {})
	var echo := ""
	for row in reads.get("139", []):
		if row.event_id not in ["habit_race_regular", "habit_race_saturday"]:
			continue
		var visit: Dictionary = state.get("activity_receipts", {}).get("139", {})
		if visit.get("source_event_id") == row.event_id and visit.get("activity_id") == "racetrack":
			if visit.get("status") == "closed" and int(visit.get("rounds", 0)) > 0:
				echo = "ticket"
			elif visit.get("status") == "cancelled":
				echo = "watched"
		elif row.choice_index == 1:
			echo = "turned"
	if echo.is_empty():
		for row in reads.get("132", []):
			if row.event_id == "arc_sangchul_reckoning":
				echo = ["report", "enough", "leverage", "debt"][int(row.choice_index)]
			elif row.event_id == "arc_sangchul_stairwell" and row.choice_index == 0:
				echo = "walk"
			elif row.event_id == "arc_sangchul_buried_silence" and row.choice_index == 0:
				echo = "silence"
	if echo.is_empty():
		return source
	return line(echo) + "\n\n" + source
