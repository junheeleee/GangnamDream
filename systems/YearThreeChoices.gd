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
	var echo := _last_gambling_action(state)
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


static func _last_gambling_action(state: Dictionary) -> String:
	for week in range(140, 136, -1):
		var key := str(week)
		var visit: Dictionary = state.get("activity_receipts", {}).get(key, {})
		for row in state.get("read_receipts", {}).get(key, []):
			if row.event_id not in preload("res://systems/BranchHabit.gd").GAMBLING_HABITS:
				continue
			var race: bool = row.event_id in ["habit_race_regular", "habit_race_saturday"]
			if visit.get("source_event_id") == row.event_id:
				if visit.get("status") == "closed" and int(visit.get("rounds", 0)) > 0:
					return "ticket" if race else "table"
				if visit.get("status") == "cancelled":
					return "watched" if race else "no_chips"
			elif row.choice_index == 1:
				return "turned" if race else "passed"
	return ""
