extends Node
## 24개 업적의 카탈로그·번역·실제 해금 경로를 실행한다.

const MainGameScript = preload("res://scenes/MainGame.gd")
const EXPECTED_IDS: Array[String] = [
	"first_pay",
	"month_clear",
	"hand_over",
	"second_place",
	"paid_profit",
	"cash_out",
	"first_look",
	"seoul_album",
	"seoul_tailor",
	"work_pins",
	"our_two_prints",
	"wear_memory",
	"beat_addiction",
	"dawn_people",
	"fifth_slot",
	"drawer_truth",
	"first_billion",
	"five_lives",
	"four_seasons",
	"gangnam_dream",
	"investment_master",
	"kept_evidence",
	"political_fix",
	"reputation_legend",
	"stable_life",
	"startup_exit",
	"survived_burnout",
	"ten_lives",
]
const HIDDEN_IDS: Array[String] = [
	"four_seasons",
	"kept_evidence",
	"drawer_truth",
	"dawn_people",
	"fifth_slot",
]

var _failures: Array[String] = []
var _original_language := "en"
var _had_meta_file := false
var _original_meta_text := ""

func _ready() -> void:
	_had_meta_file = FileAccess.file_exists(MetaProgression.META_SAVE_PATH)
	if _had_meta_file:
		_original_meta_text = FileAccess.get_file_as_string(MetaProgression.META_SAVE_PATH)
	_original_language = LocaleManager.language
	_check_catalog_contract()
	_check_unknown_and_legacy_ids()
	_check_summary_paths()
	_check_replayed_finish()
	_check_story_titles()
	_check_margin_title()
	_check_flag_paths()
	_check_direct_hidden_paths()
	_check_collection_commit()
	_check_finish_commit()
	_check_title_receipt()
	_check_evening()
	_check_story_dates()
	_restore_meta_file()
	LocaleManager.language = _original_language
	DataRegistry.reload()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("ACHIEVEMENT_PATH_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("ACHIEVEMENT_PATH_CHECK_OK catalog=28 paths=28 hidden=5 outfit_commit=1")
	get_tree().quit(0)

func _restore_meta_file() -> void:
	if _had_meta_file:
		var file := FileAccess.open(MetaProgression.META_SAVE_PATH, FileAccess.WRITE)
		if file == null:
			_fail("could not restore the pre-check meta file")
			return
		file.store_string(_original_meta_text)
		file.close()
		var restored = JSON.parse_string(_original_meta_text)
		if restored is Dictionary:
			MetaProgression.data = restored
		return
	var absolute_path := ProjectSettings.globalize_path(MetaProgression.META_SAVE_PATH)
	if FileAccess.file_exists(MetaProgression.META_SAVE_PATH):
		DirAccess.remove_absolute(absolute_path)
	MetaProgression.data = DataRegistry.default_meta.duplicate(true)

func _check_catalog_contract() -> void:
	var catalog_ids: Array[String] = []
	for achievement in DataRegistry.achievements:
		var achievement_id := str(achievement.get("id", ""))
		if achievement_id.is_empty():
			_fail("catalog contains an empty id")
			continue
		if catalog_ids.has(achievement_id):
			_fail("catalog contains duplicate id %s" % achievement_id)
		catalog_ids.append(achievement_id)
		for field in ["name", "description", "hint"]:
			if str(achievement.get(field, "")).strip_edges().is_empty():
				_fail("catalog %s has empty %s" % [achievement_id, field])
	_assert_id_set("catalog", catalog_ids, EXPECTED_IDS)

	var indexed_ids: Array[String] = []
	for raw_id in DataRegistry.achievements_by_id.keys():
		indexed_ids.append(str(raw_id))
	_assert_id_set("catalog index", indexed_ids, EXPECTED_IDS)

	var english_ids: Array[String] = []
	for raw_id in DataRegistry.ACHIEVEMENT_TEXT_EN.keys():
		var achievement_id := str(raw_id)
		english_ids.append(achievement_id)
		var text: Dictionary = DataRegistry.ACHIEVEMENT_TEXT_EN[raw_id]
		for field in ["name", "description", "hint"]:
			if str(text.get(field, "")).strip_edges().is_empty():
				_fail("English dictionary %s has empty %s" % [achievement_id, field])
	_assert_id_set("English dictionary", english_ids, EXPECTED_IDS)
	_assert_id_set("hidden achievement contract", HIDDEN_IDS, ["four_seasons", "kept_evidence", "drawer_truth", "dawn_people", "fifth_slot"])

	var game = MainGameScript.new()
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.language = lang
		DataRegistry.reload()
		for achievement_id in EXPECTED_IDS:
			var catalog: Dictionary = DataRegistry.get_achievement(achievement_id)
			var displayed := game._achievement_display_name(achievement_id)
			if displayed != str(catalog.get("name", "")) or displayed == achievement_id:
				_fail("%s ending nameplate diverges for %s" % [lang, achievement_id])
			if lang == "en":
				var expected_en := str(DataRegistry.ACHIEVEMENT_TEXT_EN[achievement_id].get("name", ""))
				if displayed != expected_en:
					_fail("English nameplate is not sourced from dictionary for %s" % achievement_id)
	game.free()
	LocaleManager.language = _original_language
	DataRegistry.reload()

func _check_unknown_and_legacy_ids() -> void:
	_reset_progression()
	if MetaProgression.unlock_achievement("white_gangnam"):
		_fail("unknown legacy id white_gangnam was accepted")
	if not MetaProgression.get_unlocked_achievements().is_empty():
		_fail("unknown achievement polluted the collection")

	var stale := DataRegistry.default_meta.duplicate(true)
	stale["achievements"] = ["white_gangnam", "five_lives", "clean_gangnam", "five_lives", "future_unknown"]
	var file := FileAccess.open(MetaProgression.META_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		_fail("could not create legacy meta fixture")
		return
	file.store_string(JSON.stringify(stale))
	file.close()
	MetaProgression.load_meta()
	_assert_id_set("migrated meta", _string_array(MetaProgression.get_unlocked_achievements()), ["five_lives"])

func _check_summary_paths() -> void:
	_assert_record_run("first_billion", {"total_assets": 100_000_000.0}, ["first_billion"])
	_assert_record_run("stable_life/stable_success", {"ending_id": "stable_success"}, ["stable_life"])
	_assert_record_run("stable_life/ordinary_life", {"ending_id": "ordinary_life"}, ["stable_life"])
	_assert_record_run("gangnam_dream", {"ending_id": "gangnam_dream"}, ["gangnam_dream"])
	_assert_record_run("gangnam_dream_white", {"ending_id": "gangnam_dream_white"}, ["gangnam_dream"])
	_assert_record_run("survived_burnout/burnout", {"ending_id": "burnout"}, ["survived_burnout"])
	_assert_record_run("survived_burnout/mental_break", {"ending_id": "mental_break"}, ["survived_burnout"])
	_assert_record_run("startup_exit", {"ending_id": "startup_exit"}, ["startup_exit"])
	_assert_record_run("political_fix", {"ending_id": "political_fix"}, ["political_fix"])
	_assert_record_run("investment_master", {"ending_id": "investment_master"}, ["investment_master"])
	_assert_record_run("reputation_legend", {"ending_id": "reputation_legend"}, ["reputation_legend"])
	_assert_record_run("five_lives", {}, ["five_lives"], 4)
	_assert_record_run("ten_lives", {}, ["five_lives", "ten_lives"], 9)

func _check_replayed_finish() -> void:
	# The same slot may be finished again, even after restarting the app.
	# It can open another ending without granting another completed life.
	for threshold in [5, 10]:
		_reset_progression(threshold - 2)
		var award := "five_lives" if threshold == 5 else "ten_lives"
		var title := "five_runs_title" if threshold == 5 else "ten_runs_title"
		var key := SaveManager.title_run_key()
		var first := {"ending_id":"ordinary_life", "total_assets":9000000}
		MetaProgression.record_run(first)
		MetaProgression.load_meta()
		MetaProgression.record_run(first)
		MetaProgression.record_run({"ending_id":"burnout", "total_assets":9500000})
		var meta := MetaProgression.data
		if int(meta.total_runs) != threshold - 1 or meta.run_history.size() != 1 \
				or meta.run_history[0].ending_id != "ordinary_life":
			_fail("replaying one slot inflated run count or replaced its first finish")
		if title in meta.unlocked_titles or award in meta.achievements:
			_fail("replay granted milestone %s" % title)
		if not MetaProgression.has_discovered_ending("burnout") or int(meta.best_asset) != 9500000 \
				or not "burnout_survivor" in meta.unlocked_titles:
			_fail("replay lost a different ending, title or best assets")
		# The recent-history window is not the identity of a completed life.
		meta.run_history.clear()
		MetaProgression.record_run(first)
		if int(meta.total_runs) != threshold - 1:
			_fail("replayed finish counted again outside history window")
		GameState.start_new_game()
		if key == SaveManager.title_run_key():
			_fail("new run kept old identity")
		MetaProgression.record_run(first)
		if int(meta.total_runs) != threshold or title not in meta.unlocked_titles or award not in meta.achievements:
			_fail("genuine new run lost milestone %s" % title)

func _check_story_titles() -> void:
	const SEAL := preload("res://scenes/ui/TitleSeal.gd")
	for title in MetaProgression.ALL_TITLES:
		if not SEAL.MARKS.has(title.id):
			_fail("missing language-independent seal for %s" % title.id)
	_reset_progression()
	MetaProgression.record_run({"ending_id": "mental_break"})
	if MetaProgression.get_unlocked_titles().has("burnout_survivor"):
		_fail("mental break awarded a different ending's title")
	MetaProgression.record_run({"ending_id": "burnout"})
	if not MetaProgression.get_unlocked_titles().has("burnout_survivor"):
		_fail("missing burnout title")
	MetaProgression.data["run_history"] = []
	if not MetaProgression._check_title_condition("burnout_survivor"):
		_fail("permanent ending book lost to history cap")
	_reset_progression()
	GameState.flags["was_broke_once"] = true
	GameState.money = -1
	if MetaProgression._check_title_condition("survived_broke"):
		_fail("still below zero")
	GameState.money = 0
	if not MetaProgression._check_title_condition("survived_broke"):
		_fail("missing recovery at zero")
	GameState.flags["reached_max_stress"] = true
	GameState.mental = 0
	if MetaProgression._check_title_condition("stress_survivor"):
		_fail("no next morning after a terminal loss")
	GameState.mental = 1
	if not MetaProgression._check_title_condition("stress_survivor"):
		_fail("surviving with one point should count")
	const Flow := preload("res://systems/FullStoryFlow.gd")
	GameState.flags[Flow.STATE_KEY] = {"profile": Flow.PROFILE_FULL}
	GameState.age = 35
	GameState.month = 6
	GameState.cast.clear()
	if not MetaProgression._check_title_condition("loner_title"):
		_fail("isolated month 30")
	# At the end of month 29 the calendar has already advanced to month 30.
	# Revisiting the closing bill must not pay out or backdate the next month.
	GameState.turn = 117
	for receipt in [116, 116, 117, 118]:
		MetaProgression.check_and_unlock_titles(receipt)
		var earned := MetaProgression.get_unlocked_titles().has("loner_title")
		if earned != (receipt >= 117):
			_fail("isolated month 30 used next week's calendar at week " + str(receipt))
		if receipt >= 117 and MetaProgression.title_week("loner_title", true) != 117:
			_fail("isolated title lost first eligible week")
	GameState.cast["daeun"] = {"met":true, "affinity":60}
	if MetaProgression._check_title_condition("loner_title"):
		_fail("close story relationship ignored")


func _check_margin_title() -> void:
	var notice: Dictionary = DataRegistry.find_event("debt_invest_margin_call")
	if notice.get("choices", []).size() != 2:
		_fail("missing margin decision")
		return
	for idx in [0, 1]:
		_reset_progression()
		GameState.turn = 64
		GameState.money = 10000000
		GameState.investment_skill = 20
		if not GameState.apply_choice(notice, notice.choices[idx]):
			_fail("margin choice refused")
			continue
		if MetaProgression._check_title_condition("margin_called") != (idx == 1):
			_fail("only actual liquidation should count, decision " + str(idx))
	_reset_progression()
	GameState.flags["accepted_margin_call"] = true
	if MetaProgression._check_title_condition("margin_called"):
		_fail("missing liquidation decision")
	GameState.flags.erase("accepted_margin_call")
	GameState.flags["margin_called_happened"] = true
	if not MetaProgression._check_title_condition("margin_called"):
		_fail("market liquidation lost")


func _check_flag_paths() -> void:
	_reset_progression()
	GameState.flags["beat_addiction"] = true
	MetaProgression.record_run({})
	_assert_id_set("beat_addiction flags", _unlocked_ids(), ["beat_addiction"])

	_reset_progression()
	var game = MainGameScript.new()
	var season_cases := [
		{"month": 4, "event": "arc_season_cherry_daeun"},
		{"month": 7, "event": "arc_season_sea_daeun"},
		{"month": 9, "event": "arc_season_fireworks_daeun"},
		{"month": 12, "event": "arc_season_snow_daeun"},
	]
	for season in season_cases:
		GameState.month = int(season["month"])
		var event_id: String = game._season_date_id("daeun")
		if event_id != str(season["event"]):
			_fail("season producer returned %s instead of %s" % [event_id, season["event"]])
	var serialized_flags: Dictionary = GameState.serialize().get("flags", {})
	for flag in ["last_cherry_date_year", "last_sea_date_year", "last_fireworks_date_year", "last_snow_date_year"]:
		if int(serialized_flags.get(flag, 0)) <= 0:
			_fail("season flag %s did not survive serialization" % flag)
	MetaProgression.record_run({})
	_assert_id_set("four_seasons flags", _unlocked_ids(), ["four_seasons"])
	game.free()

	var evidence_sources := _events_with_choice_flag("presented_artifact_correct")
	if evidence_sources.size() < 3:
		_fail("presented_artifact_correct has only %d event choice sources" % evidence_sources.size())
	_reset_progression()
	GameState.flags["presented_artifact_correct"] = true
	if not bool(GameState.serialize().get("flags", {}).get("presented_artifact_correct", false)):
		_fail("presented_artifact_correct did not survive serialization")
	MetaProgression.record_run({})
	_assert_id_set("kept_evidence flags", _unlocked_ids(), ["kept_evidence"])

func _check_direct_hidden_paths() -> void:
	_reset_progression()
	var game = MainGameScript.new()
	for _i in range(4):
		game._daeun_dawn_line()
	if MetaProgression.is_achievement_unlocked("dawn_people"):
		_fail("dawn_people unlocked before the fifth meeting")
	game._daeun_dawn_line()
	_assert_id_set("dawn_people direct path", _unlocked_ids(), ["dawn_people"])
	if int(GameState.flags.get("daeun_dawn_meetings", 0)) != 5 or not GameState.flags.get("daeun_dawn_deep_seen", false):
		_fail("dawn_people flags did not reach their terminal state")

	_reset_progression()
	game._unlock_drawer_truth_achievement()
	_assert_id_set("drawer_truth direct path", _unlocked_ids(), ["drawer_truth"])

	_reset_progression()
	var paths := preload("res://systems/LifePaths.gd")
	GameState.flags.full_story_flow_preview = {"profile":"full_story_flow"}
	GameState.turn = 240
	var ledger := {}
	for i in 95:
		ledger[str(i+1)] = {"worked":5, "settled":true}
	GameState.flags.living_weeks = ledger
	var work := GameState.CAREER_AFTERWORD.read()
	preload("res://systems/LifeReview.gd").edition({"id":"ordinary_life"}, work)
	paths.record_special(work)
	_assert_id_set("95 weeks", _unlocked_ids(), [])
	ledger["240"] = {"worked":5, "settled":true}
	work = GameState.CAREER_AFTERWORD.read()
	preload("res://systems/LifeReview.gd").edition({"id":"ordinary_life"}, work)
	paths.record_special(work)
	paths.record_special(work)
	_assert_id_set("96 five-shift weeks", _unlocked_ids(), ["fifth_slot"])
	if paths.PRINTS.earned() != ["fifth"]:
		_fail("special ending print missing or duplicated")
	# A legacy save may have either half. Restoring the other must not
	# create a second copy of the photo or change its original week.
	MetaProgression.data["achievements"] = []
	var first_week := MetaProgression.art_turn("life_prints/fifth", 0)
	GameState.turn = 241
	paths.record_special(work)
	_assert_id_set("recover fifth award", _unlocked_ids(), ["fifth_slot"])
	if first_week != 240 or MetaProgression.art_turn("life_prints/fifth", 0) != first_week:
		_fail("restoring the fifth award changed the photo date")
	GameState.turn = 240
	MetaProgression.data.erase(paths.PRINTS.ALBUM)
	paths.record_special(work)
	_assert_id_set("recover fifth print", _unlocked_ids(), ["fifth_slot"])
	if paths.PRINTS.earned() != ["fifth"]:
		_fail("fifth award without photo not repaired")
	game.free()

func _assert_record_run(label: String, summary: Dictionary, expected: Array, initial_runs: int = 0) -> void:
	_reset_progression(initial_runs)
	MetaProgression.record_run(summary)
	_assert_id_set(label, _unlocked_ids(), expected)

func _reset_progression(total_runs: int = 0) -> void:
	GameState.start_new_game()
	MetaProgression.data = DataRegistry.default_meta.duplicate(true)
	MetaProgression.data["total_runs"] = total_runs
	MetaProgression._new_this_run = {"achievements": []}

func _events_with_choice_flag(flag: String) -> Array[String]:
	var event_ids: Array[String] = []
	for event in DataRegistry.events:
		for choice in event.get("choices", []):
			var flags: Array = choice.get("flags", [])
			if flags.has(flag):
				var event_id := str(event.get("id", ""))
				if not event_ids.has(event_id):
					event_ids.append(event_id)
	return event_ids

func _unlocked_ids() -> Array[String]:
	return _string_array(MetaProgression.get_unlocked_achievements())

func _string_array(values: Array) -> Array[String]:
	var out: Array[String] = []
	for value in values:
		out.append(str(value))
	return out

func _assert_id_set(label: String, actual_values: Array, expected_values: Array) -> void:
	var actual := _string_array(actual_values)
	var expected := _string_array(expected_values)
	actual.sort()
	expected.sort()
	if actual != expected:
		_fail("%s expected=%s actual=%s" % [label, expected, actual])

func _fail(message: String) -> void:
	_failures.append(message)

const KEEPSAKES := preload("res://systems/EveningKeepsakes.gd")


func _check_story_dates() -> void:
	const DATES := preload("res://systems/SeoulDate.gd")
	const CONTACTS := preload("res://systems/MonthVisits.gd")
	_reset_progression()
	GameState.turn = 189
	var book := {"160":{"last":0,"river":1}, "172":{"last":1,"atelier":0},
			"184":{"last":2,"market":1}, "192":{"last":3,"tower":0}}
	GameState.flags[DATES.KEY] = {"daeun":book}
	GameState.flags.season_dates_by_partner = {"jiyeon":8}
	MetaProgression.record_run({})
	_assert_id_set("future winter or two partners", _unlocked_ids(), [])
	GameState.turn = 193
	GameState.flags.season_dates_by_partner = []
	for bad in [null, false, {}, {"last":false,"river":1}, {"last":3,"tower":2},
			{"last":3,"tower":0.5}, {"last":1,"tower":1}]:
		book["192"] = bad
		if DATES.seasons_this_run("daeun", 192) != 7:
			_fail("invalid date completed a season")
	MetaProgression.record_run({})
	_assert_id_set("invalid date", _unlocked_ids(), [])
	GameState.event_log.append({"event_id":"arc_season_snow_daeun"})
	MetaProgression.record_run({})
	_assert_id_set("current receipts and old winter", _unlocked_ids(), ["four_seasons"])
	_reset_progression()
	GameState.turn = 233
	book["192"] = {"last":3.0,"tower":0.0}
	GameState.flags[DATES.KEY] = {"jiyeon":book}
	MetaProgression.record_run({})
	_assert_id_set("Seoul only", _unlocked_ids(), ["four_seasons"])
	_reset_progression()
	for h in range(-1, 25):
		if CONTACTS._dawn_hour(h) != (h in [0, 1, 2, 3, 4, 5]):
			_fail("dawn boundary %d" % h)
	for bad in [null, true, -1, 4.5, "5", {}, 4]:
		GameState.flags[CONTACTS.DAWN_COUNT] = bad
		MetaProgression.restore_play_awards(null)
	_assert_id_set("four dawn meetings or corrupt count", _unlocked_ids(), [])
	GameState.flags[CONTACTS.DAWN_COUNT] = 5.0
	MetaProgression.restore_play_awards(null)
	MetaProgression.restore_play_awards([])
	_assert_id_set("recover after fifth contact", _unlocked_ids(), ["dawn_people"])
	_assert_id_set("recover display once", MetaProgression.play_awards(), ["dawn_people"])
	_reset_progression()
	MetaProgression.restore_play_awards(null)
	_assert_id_set("new run after dawn", MetaProgression.play_awards(), [])


# A single action can earn first_look and wear_memory at the same time.
# Observe the write boundary without changing the user's save path.
class AwardProbe:
	extends "res://autoloads/MetaProgression.gd"
	var writes := 0
	var allow_write := false
	var staged := {}

	func save_meta() -> bool:
		writes += 1
		staged = data.duplicate(true)
		return allow_write


func _check_collection_commit() -> void:
	_reset_progression()
	GameState.turn = 48
	var probe := AwardProbe.new()
	probe.data = DataRegistry.default_meta.duplicate(true)
	probe.data[KEEPSAKES.KEY] = {"coat":"end_writer", "rim":"ink"}
	var before := probe.data.duplicate(true)
	var awards: Array[String] = ["first_look", "wear_memory"]
	if probe.save_meta_with_awards(awards) or probe.writes != 1 or probe.data != before \
			or not probe.play_awards().is_empty():
		_fail("failed outfit commit leaked an award")
	probe.allow_write = true
	if not probe.save_meta_with_awards(awards) or probe.writes != 2 or probe.staged != probe.data:
		_fail("outfit and two awards did not commit together")
	_assert_id_set("both outfit awards", probe.play_awards(), awards)
	var origins: Dictionary = probe.data.get("achievement_origins", {}).duplicate(true)
	GameState.turn = 52
	probe.data[KEEPSAKES.KEY]["rim"] = "amber"
	if not probe.save_meta_with_awards(awards) or probe.writes != 3 \
			or probe.staged.get(KEEPSAKES.KEY, {}).get("rim") != "amber" \
			or probe.staged.get("achievement_origins") != origins:
		_fail("repeated outfit lost the new style or reassigned the origin")
	_assert_id_set("repeat display", probe.play_awards(), awards)
	probe.free()


func _check_finish_commit() -> void:
	_reset_progression()
	GameState.turn = 240
	GameState.is_game_over = true
	GameState.flags["presented_artifact_correct"] = true
	var probe := AwardProbe.new()
	probe.data = DataRegistry.default_meta.duplicate(true)
	probe.data.merge({
		"total_runs": 9, "completed_run_keys": {"older": true},
		"achievements": ["first_pay", "five_lives"], "discovered_endings": ["writer"],
		"unlocked_titles": ["five_runs_title"], "run_history": [{"ending_id":"writer"}],
	}, true)
	var summary := {"ending_id":"gangnam_dream_white", "total_assets":3_000_000_000}
	var old := probe.data.duplicate(true)
	var view := probe.data
	var receipt := probe._new_this_run
	var key := SaveManager.title_run_key()
	if probe.record_run(summary) or probe.writes != 1 or probe.data != old \
			or not is_same(view, probe.data) or probe.get_new_unlocks().has("new_ending") \
			or not probe.get_new_unlocks().achievements.is_empty():
		_fail("failed finish leaked a run, ending, title or award")
	var staged := probe.staged.duplicate(true)
	probe.allow_write = true
	probe._retry_run(summary, "other", receipt)
	GameState.flags["full_story_ending_id"] = "writer"
	probe._retry_run(summary, key, receipt)
	if probe.writes != 1 or probe.data != old:
		_fail("retried a different life or ending")
	GameState.flags["full_story_ending_id"] = summary.ending_id
	probe._retry_run(summary, key, receipt)
	probe._retry_run(summary, key, receipt)
	if probe.writes != 2 or staged != probe.data or not is_same(view, probe.data) \
			or view.total_runs != 10 or view.run_history.size() != 2 \
			or not view.completed_run_keys.has(key) or not view.completed_run_keys.has("older") \
			or "gangnam_dream_title" not in view.unlocked_titles or "ten_runs_title" not in view.unlocked_titles \
			or probe.get_new_unlocks().get("new_ending") != summary.ending_id:
		_fail("retry did not commit the exact finish once")
	_assert_id_set("ending awards", probe.get_new_unlocks().achievements,
		["kept_evidence", "first_billion", "gangnam_dream", "ten_lives"])
	if not probe.record_run(summary) or probe.writes != 3 or view != staged \
			or not probe.get_new_unlocks().achievements.is_empty() or probe.get_new_unlocks().has("new_ending"):
		_fail("replaying a saved ending duplicated the run or its awards")
	probe.free()
	_reset_progression()
	print("FINISH_COMMIT_OK guarded_retry=1 single_write=1 replay=1")


func _check_evening() -> void:
	_reset_progression()
	var game := MainGameScript.new()
	game._record_season("daeun",3)
	game._record_season("jiyeon",12)
	MetaProgression.record_run({})
	_assert_id_set("seasons with two people",_unlocked_ids(),[])
	for season in ["fireworks","snow"]:
		GameState.event_log.append({"event_id":"arc_season_"+season+"_daeun"})
	MetaProgression.record_run({})
	_assert_id_set("seasons from legacy events",_unlocked_ids(),["four_seasons"])
	game.free()
	_reset_progression()
	var weeks := {}
	for i in range(1,5):
		weeks[str(i)] = {"settled":true,"short":false,"worked":1,"earned":1}
	GameState.flags.living_weeks = weeks
	KEEPSAKES.collect(3)
	_assert_id_set("before closing",_unlocked_ids(),[])
	KEEPSAKES.collect(4)
	_assert_id_set("first month",_unlocked_ids(),["first_pay","month_clear"])
	KEEPSAKES.PRINTS.keep("storeJoin")
	KEEPSAKES.PRINTS.keep("storeSecond")
	KEEPSAKES.collect(4)
	var old := ["first_pay","month_clear","hand_over","second_place"]
	_assert_id_set("business prints",_unlocked_ids(),old)
	if KEEPSAKES.visit_award("jeongseon_casino",{"net":0,"rounds":1}) != "" or KEEPSAKES.visit_award("jeongseon_casino",{"net":8,"rounds":0}) != "":
		_fail("non-winning or empty visit")
	var fill := {"side":"sell","profit":2,"cost_estimated":true}
	var sale := {"trade_book":{"orders":[fill]}}
	if KEEPSAKES.visit_award("trading_floor",sale) != "": _fail("estimated gain")
	fill.cost_estimated = false
	var broker := preload("res://scenes/ui/FreeActivities.gd").new()
	broker.pending_awards.append(KEEPSAKES.visit_award("trading_floor",sale))
	broker.pending_awards.append(KEEPSAKES.visit_award("jeongseon_casino",{"net":1,"rounds":1}))
	_assert_id_set("unsaved visit",_unlocked_ids(),old)
	broker.commit_awards()
	broker.commit_awards()
	if is_instance_valid(broker.balance): _fail("collecting awards created an unopened cash panel")
	broker.free()
	if not KEEPSAKES.dress("part_time","ink"): _fail("earned outfit")
	for id in KEEPSAKES.SUBJECTS:
		if not KEEPSAKES.photograph(id,KEEPSAKES.SUBJECTS[id]): _fail("photo "+id)
		if KEEPSAKES.walk_ids().size() == 11:
			KEEPSAKES.photograph(id,KEEPSAKES.SUBJECTS[id])
			if "seoul_album" in _unlocked_ids(): _fail("duplicate photo")
		if KEEPSAKES.walk_ids().size() == 12 and "seoul_album" not in _unlocked_ids(): _fail("twelfth photo")
	_assert_id_set("evening",_unlocked_ids(),old+["paid_profit","cash_out","first_look","seoul_album"])
	var prior := _unlocked_ids()
	GameState.flags.daeun_romance_started = true
	var looks := KEEPSAKES.styles("daeun")
	var album := KEEPSAKES.state().duplicate(true)
	album.bought = ["linenBlue","kiln","mint","daeun_sea"]
	album.careers = ["job_01","job_02"]
	KEEPSAKES._store(album)
	for pose in 2: KEEPSAKES.pair_photo("daeun",looks[0],pose,120)
	_assert_id_set("two shops, two jobs, one dress",_unlocked_ids(),prior)
	album = KEEPSAKES.state().duplicate(true)
	album.bought.append("pearl")
	album.careers.append("job_03")
	KEEPSAKES._store(album)
	KEEPSAKES.collection_awards()
	_assert_id_set("shop and job thresholds",_unlocked_ids(),prior+["work_pins","seoul_tailor"])
	if not KEEPSAKES.choose("daeun",looks[7]) or not KEEPSAKES.pair_photo("daeun",looks[7],1,124): _fail("second costume")
	MetaProgression.data.discovered_endings = ["writer"]
	KEEPSAKES.collection_awards()
	_assert_id_set("unworn ending",_unlocked_ids(),prior+["work_pins","seoul_tailor","our_two_prints"])
	if not KEEPSAKES.dress("end_writer","none"): _fail("ending garment")
	_assert_id_set("wardrobe",_unlocked_ids(),prior+["work_pins","seoul_tailor","our_two_prints","wear_memory"])


func _check_title_receipt() -> void:
	_reset_progression()
	GameState.turn = 97
	GameState.flags["had_first_investment"] = true
	GameState.investment_skill = 70
	var probe := AwardProbe.new()
	probe.data = DataRegistry.default_meta.duplicate(true)
	probe.data["unlocked_titles"] = ["gosiwon_survivor"]
	probe.data["title_origins"] = {"gosiwon_survivor": {"run":"earlier", "week":48, "ordinal":1}}
	var prior := probe.data.duplicate(true)
	var original := probe.data
	var failed := probe.check_and_unlock_titles(96)
	if not failed.is_empty() or probe.writes != 1 or not is_same(probe.data, original) \
			or probe.data != prior or not probe.pending_titles().is_empty():
		_fail("failed monthly write exposed part of the title receipt")
	probe.allow_write = true
	var granted := probe.check_and_unlock_titles(96)
	var actual := granted.map(func(t): return t.id)
	if actual != ["first_investment", "invest_master_title"] or probe.writes != 2 or probe.staged != probe.data:
		_fail("monthly titles require one write and catalog order")
	if probe.get_run_start_bonus() != {"mental":1, "investment_skill":2} or probe.run_titles().size() != 2:
		_fail("monthly title perks or first-run filter")
	for id in actual:
		if probe.title_week(id, true) != 96 or probe.title_origin(id).ordinal != 2 + actual.find(id):
			_fail("incorrect closing week or order for %s" % id)
	GameState.turn = 101
	if not probe.check_and_unlock_titles(100).is_empty() or probe.writes != 2 \
			or probe.staged != probe.data or probe.title_week("gosiwon_survivor") != 48:
		_fail("the next month rewrote a previous award")
	# A stale receipt or another save of the same life cannot issue a
	# title. A later cash threshold also cannot join this old receipt.
	var pending := {"first_investment":false, "invest_master_title":false}
	var key := SaveManager.title_run_key()
	probe.data = prior.duplicate(true)
	probe._retry_week_titles(96, pending, 97, key, GameState.flags)
	GameState.turn = 97
	probe._retry_week_titles(96, pending, 97, key, GameState.flags.duplicate())
	probe._retry_week_titles(96, pending, 97, "other", GameState.flags)
	if probe.data != prior or probe.writes != 2:
		_fail("stale receipt granted a title")
	GameState.money = 10_000_000
	probe._retry_week_titles(96, pending, 97, key, GameState.flags)
	probe._retry_week_titles(96, pending, 97, key, GameState.flags)
	if probe.writes != 3 or probe.run_titles().size() != 2 or probe.title_week("first_10m_title") != 0:
		_fail("title recovery credited an action from the next month")
	probe.free()
	print("TITLE_RECEIPT_CHECKED closing=96 next=100 stale=3")
