extends RefCounted

const FLOW := preload("res://systems/FullStoryFlow.gd")
const THREE_YEAR := "story_three_year"
const DAEUN_EVENING := "arc_daeun_05_together"
const FAMILY_TABLE := "arc_daeun_hometown_2"
const FAMILY_TABLE_PASSED := "arc_daeun_hometown_2_father_passed"
const FAMILY_DAUGHTER := "arc_daeun_hometown_table_daughter"
const WEDDING_NIGHT := "arc_daeun_wedding_night"
const FOOD_MEMORIES := [FAMILY_TABLE, FAMILY_TABLE_PASSED, FAMILY_DAUGHTER, WEDDING_NIGHT]
const FREE_VISIT := "year_three_free_visit"
const WORDS := preload("res://locale/year_three_choices.json")
const CAFE_CONVERSATION := [
	"arc_sangchul_card_at_confrontation", "arc_sangchul_confrontation",
	"arc_sangchul_stairwell", "arc_sangchul_buried_silence", "arc_sangchul_reckoning",
]


static func line(key: String) -> String:
	return str(WORDS.data[key][LocaleManager.language])


static func holds_investment(portfolio: Dictionary) -> bool:
	for position in portfolio.values():
		if position is Dictionary:
			var quantity: Variant = position.get("quantity")
			if (quantity is float or quantity is int) and quantity > 0:
				return true
	return false


static func evening_investment_line(description: String) -> String:
	return _with_phrase(description, "daeun_evening_investment")


static func food_visit_home() -> String:
	var visit: Dictionary = GameState.story_facts.get("scenes", {}).get(DAEUN_EVENING, {})
	var home: Variant = visit.get("food_visit_home")
	return str(home) if home == "newlywed" or GameState.HOUSING_DATA.has(home) else ""


static func family_table_memory(id: String, source: String, home: String) -> String:
	var words: Dictionary = WORDS.data.get("daeun_home_memories", {}).get(LocaleManager.language, {})
	if not words.has(id):
		return source
	var edit: Dictionary = words[id]
	var replacement: String = edit.ending
	# At the visit Daeun brought eggs, spinach and tofu. The omelet is on her mother's table.
	if id != WEDDING_NIGHT and not home.is_empty():
		var memory: Dictionary = words.visits if id == FAMILY_DAUGHTER else words.eggs
		replacement += "\n" + str(memory["gosiwon" if home == "gosiwon" else "room"])
	return source.replace(edit.clause, replacement)


static func workday_text(source: String, employed: bool) -> String:
	return _with_phrase(source, "workday_list") if employed else source


static func _with_phrase(description: String, key: String) -> String:
	var variants: Dictionary = WORDS.data[key].get(LocaleManager.language, {})
	for phrase: String in variants:
		if description.contains(phrase):
			return description.replace(phrase, variants[phrase])
	return description


static func left_cafe(id: String, result: bool, choice: int, paragraph: int) -> bool:
	if result and choice == 0:
		return (id == "arc_sangchul_stairwell" and paragraph >= 1) \
			or (id == "arc_sangchul_buried_silence" and paragraph >= 2)
	return false


static func opening(id: String, source: String) -> String:
	# This is the room on the night of the visit. Later memories use food_visit_home.
	if id == DAEUN_EVENING and GameState.housing == "gosiwon":
		return source + "\n" + line("daeun_hall")
	if id != THREE_YEAR or GameState.turn != 141:
		return source
	var state := FLOW.snapshot()
	var reads: Dictionary = state.get("read_receipts", {})
	var echo: String = _last_gambling_action(state, GameState.flags.get(FREE_VISIT, {}))
	if echo.is_empty():
		for row in reads.get("132", []):
			if row.event_id == "arc_y3_imga_cafe":
				echo = ["report","enough","leverage","debt","silence","walk"][int(row.choice_index)]
			elif row.event_id == "arc_sangchul_reckoning":
				echo = ["report", "enough", "leverage", "debt"][int(row.choice_index)]
			elif row.event_id == "arc_sangchul_stairwell" and row.choice_index == 0:
				echo = "walk"
			elif row.event_id == "arc_sangchul_buried_silence" and row.choice_index == 0:
				echo = "silence"
	if echo.is_empty():
		return source
	return line(echo) + "\n\n" + source


# events_seen and the read receipt's applied_sequence count the same choices.
# Closing a free visit on the result page can precede the story activity itself.
static func record_free_visit(venue: String, rounds: int) -> void:
	if GameState.turn not in range(137, 141) or venue not in ["race", "casino", "holdem"]:
		return
	var story_visit: Dictionary = FLOW.snapshot().get("activity_receipts", {}).get(str(GameState.turn), {})
	GameState.flags[FREE_VISIT] = {
		"turn": GameState.turn, "after_choice": GameState.events_seen,
		"after_story_visit": story_visit.get("status") in ["closed", "cancelled"],
		"venue": venue, "rounds": rounds,
	}


static func _visit_echo(race: bool, rounds: int) -> String:
	if rounds > 0:
		return "ticket" if race else "table"
	return "watched" if race else "no_chips"


static func _last_gambling_action(state: Dictionary, free: Dictionary) -> String:
	for week in range(140, 136, -1):
		var key := str(week)
		var free_echo := ""
		if int(free.get("turn", 0)) == week:
			free_echo = _visit_echo(free.venue == "race", int(free.rounds))
		var visit: Dictionary = state.get("activity_receipts", {}).get(key, {})
		var reads: Array = state.get("read_receipts", {}).get(key, [])
		for i in range(reads.size() - 1, -1, -1):
			var row: Dictionary = reads[i]
			if row.event_id not in preload("res://systems/BranchHabit.gd").GAMBLING_HABITS:
				continue
			var race: bool = row.event_id in ["habit_race_regular", "habit_race_saturday"]
			var after_choice: bool = not free_echo.is_empty() and int(free.after_choice) >= int(row.get("applied_sequence", 0))
			if visit.get("source_event_id") == row.event_id and visit.get("status") in ["closed", "cancelled"]:
				if after_choice and free.after_story_visit:
					return free_echo
				return _visit_echo(race, int(visit.rounds))
			if after_choice:
				return free_echo
			if row.choice_index == 1:
				return "turned" if race else "passed"
		if not free_echo.is_empty():
			return free_echo
	return ""
