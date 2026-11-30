extends "res://tools/ScreenshotQA.gd"
## ORDER-841 M4. Run at 1280x800 through StoryNameplateBootstrap in a fresh namespace.
## GANGNAM_QA_OUT receives the KO/EN entrances and the exact authored reveal pages.

const ENTRANCES := {
	"arc_daeun_first_night": 119, "arc_daeun_wedding_night": 180,
	"arc_jiyeon_wedding_night": 211, "arc_daeun_first_kiss": 108,
	"arc_jiyeon_first_kiss": 202, "arc_daeun_hometown_2": 123,
	"arc_jiyeon_narrow_room_2": 198, "arc_date_namsan_daeun": 111,
	"arc_date_namsan_jiyeon": 202, "arc_season_sea_daeun": 122,
	"arc_season_sea_jiyeon": 218, "arc_season_fireworks_daeun": 136,
	"arc_season_fireworks_jiyeon": 232, "arc_daeun_proposal": 151,
	"arc_daeun_wedding_day": 179, "arc_jiyeon_wedding_gap": 209,
	"arc_jiyeon_verdict": 228, "arc_daeun_final_choice": 225,
}
const PEAKS := {
	"arc_season_sea_daeun_decision": 122, "arc_season_sea_jiyeon_decision": 218,
	"arc_season_fireworks_daeun_decision": 136, "arc_season_fireworks_jiyeon_decision": 232,
	"arc_season_cherry_daeun": 109, "arc_season_cherry_jiyeon": 205,
	"arc_season_snow_daeun": 144, "arc_season_snow_jiyeon": 240,
	"arc_daeun_first_kiss_choice": 108, "arc_jiyeon_first_kiss_choice": 202,
	"arc_jiyeon_narrow_room_decision": 198, "arc_date_namsan_lock_daeun": 111,
	"arc_date_namsan_lock_jiyeon": 202, "arc_date_park_daeun": 115,
	"arc_date_park_jiyeon": 207, "arc_daeun_hometown_table_decision": 123,
	"arc_daeun_wedding_night_choice": 180, "arc_jiyeon_wedding_night_choice": 211,
	"arc_daeun_proposal_answer": 151,
}

var _wedding_reveal := false

func _ready() -> void:
	OS.low_processor_usage_mode = false
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var manifest: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://assets/romance_visual_manifest.json"))
	var units: Array = manifest["t0"] + manifest["t1"]
	if units.size() != PEAKS.size():
		_fail("Romance peak manifest and capture dates differ in count.")
		return
	for lang in ["ko", "en"]:
		_set_qa_language(lang)
		for id: String in ENTRANCES:
			_prepare_date(id, int(ENTRANCES[id]))
			await _shot_story_event(id, "%s-entry-%s" % [lang, id], "", 0.5, true)
			if _qa_failed:
				return
		for unit: Dictionary in units:
			var id: String = unit["event_id"]
			if not PEAKS.has(id):
				_fail("Missing visual date for " + id)
				return
			_prepare_date(id, int(PEAKS[id]))
			await _shot_story_event(id, "%s-peak-%s" % [lang, id], "", 0.5, true)
			if _qa_failed:
				return
			var event: Dictionary = DataRegistry.find_event(id)
			var result := unit.has("choice_index") or str(unit.get("cg_placement", "")) == "event_result"
			var reveal := int(event.get("cg_reveal_paragraph", 0))
			if not result and reveal == 0:
				continue
			_prepare_date(id, int(PEAKS[id]))
			_wedding_reveal = id in ["arc_daeun_wedding_night_choice", "arc_jiyeon_wedding_night_choice"]
			var choice := int(unit.get("choice_index", 0)) if result else -1
			var result_page := int(event.get("result_cg_reveal_paragraph", 0))
			if result:
				result_page = int(event["choices"][choice].get("result_cg_reveal_paragraph", result_page))
			await _shot_story_event(id, "%s-reveal-%s" % [lang, id], "", 0.6, true,
				result, choice, 0, false, result_page, -1 if result else reveal)
			_wedding_reveal = false
			if _qa_failed:
				return
	print("ROMANCE_PEAK_SCREENSHOT_OK")
	get_tree().quit()

func _prepare_date(id: String, week: int) -> void:
	_prepare_main_game_state()
	GameState.turn = week
	GameState.age = 33 + int((week - 1) / 48)
	GameState.month = int((week - 1) / 4) % 12 + 1
	GameState.week_of_month = (week - 1) % 4 + 1
	var heroine := "daeun" if "daeun" in id else "jiyeon"
	GameState.flags[heroine + "_romance_started"] = true
	if "wedding" in id or "verdict" in id or "final_choice" in id:
		GameState.flags[heroine + "_married"] = true

func _qa_scope() -> String:
	return QA_SCOPE_WEDDING_MORNING if _wedding_reveal else ""

func _save(shot_name: String, settle_time: float = 0.3) -> void:
	if shot_name.ends_with("-reveal-arc_daeun_proposal_answer"):
		await _settle(2.0)
	await super(shot_name, settle_time)
