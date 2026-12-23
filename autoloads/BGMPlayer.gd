extends Node
## BGMPlayer — 게임 상태에 따라 BGM과 낮은 ambience 레이어 자동 전환
## assets/audio의 녹음·실악기 샘플 기반 트랙만 재생한다.

# ── 트랙 정의 ─────────────────────────────────────────────────
const TRACKS = {
	"trading": "res://assets/audio/bgm_trading.ogg",
	"scalp": "res://assets/audio/bgm_scalp.ogg",
	"holdem": "res://assets/audio/bgm_holdem.ogg",
	"race": "res://assets/audio/bgm_race.ogg",
	"warehouse": "res://assets/audio/bgm_warehouse.ogg",
	"delivery": "res://assets/audio/bgm_delivery.ogg",
	"store": "res://assets/audio/bgm_store.ogg",
	"epilogue": "res://assets/audio/bgm_epilogue.ogg",
	"fifth": "res://assets/audio/bgm_fifth.ogg",
	"first_kiss": "res://assets/audio/bgm_first_kiss.ogg",
	"notebook": "res://assets/audio/bgm_notebook.ogg",
	"notebook_memory": "res://assets/audio/bgm_notebook_memory.ogg",
	"menu":        "res://assets/audio/bgm_menu.ogg",
	"early":       "res://assets/audio/bgm_gosiwon.ogg",
	"hustle":      "res://assets/audio/bgm_main.ogg",
	"late_tense":  "res://assets/audio/bgm_apartment.ogg",
	"crisis":      "res://assets/audio/bgm_crisis.ogg",
	"ending_good": "res://assets/audio/bgm_victory.ogg",
	"ending_bad":  "res://assets/audio/bgm_ending.ogg",
	"wedding_processional": "res://assets/audio/bgm_wedding_processional.ogg",
	"intimate":    "res://assets/audio/bgm_intimate.ogg",
	"reckoning":   "res://assets/audio/bgm_reckoning.ogg",
	"grief":       "res://assets/audio/bgm_grief.ogg",
	"wonder":      "res://assets/audio/bgm_wonder.ogg",
	"family":      "res://assets/audio/bgm_family.ogg",
	"survival":    "res://assets/audio/bgm_survival.ogg",
	"hyunsu":      "res://assets/audio/bgm_hyunsu.ogg",
	"ambition":    "res://assets/audio/bgm_ambition.ogg",
	"daeun":       "res://assets/audio/bgm_daeun.ogg",
	"jiyeon":      "res://assets/audio/bgm_jiyeon.ogg",
	"casino_floor": "res://assets/audio/bgm_casino_floor.ogg",
	"casino_table": "res://assets/audio/bgm_casino_table.ogg",
}

const CASINO_TRACK_KEYS = ["casino_floor", "casino_table"]
const ONE_SHOTS = ["notebook", "notebook_memory", "family", "survival", "ambition",
	"hyunsu", "jiyeon", "daeun", "ending_good", "epilogue", "fifth"]
const ACTIVITY_ROOMS = {
	"trading": "office", "scalp": "office", "holdem": "holdem", "race": "racetrack",
	"warehouse": "warehouse", "delivery": "street", "store": "convenience",
}

# These legacy lo-fi/routine masters may only be entered by the title/menu
# surface. StoryMode never requests them implicitly from an event category.
const LOBBY_ONLY_TRACK_KEYS = ["menu", "early", "hustle", "late_tense"]

# 선택적 출시용 테마 팩. 세 파일이 모두 있을 때만 컨텍스트 BGM 대신 밴드 변주를 쓴다.
# 일부 파일만 섞여 곡의 정체성이 흔들리는 상태는 AudioAssetCheck가 차단한다.
const MORAL_THEME_TRACKS = {
	"theme_neutral": "res://assets/audio/bgm_theme_neutral.ogg",
	"theme_dark":    "res://assets/audio/bgm_theme_dark.ogg",
	"theme_white":   "res://assets/audio/bgm_theme_white.ogg",
}

const AMBIENCE_TRACKS = {
	"room":        "res://assets/audio/amb_goshiwon_room.wav",
	"goshiwon_hallway": "res://assets/audio/amb_goshiwon_hallway.wav",
	"family_home": "res://assets/audio/amb_family_home.wav",
	"rain":        "res://assets/audio/amb_seoul_rain.wav",
	"rain_room":   "res://assets/audio/amb_rain_room.wav",
	"hangang":     "res://assets/audio/amb_hangang_riverside.wav",
	"office":      "res://assets/audio/amb_office_room.wav",
	"casino":      "res://assets/audio/amb_casino_floor.wav",
	"holdem":      "res://assets/audio/amb_casino_floor.wav",
	"warehouse":   "res://assets/audio/amb_public_office.wav",
	"street":      "res://assets/audio/amb_seoul_street.wav",
	"subway":      "res://assets/audio/amb_subway_platform.wav",
	"racetrack":   "res://assets/audio/amb_racetrack_crowd.wav",
	"cafe":        "res://assets/audio/amb_cafe_room.wav",
	"pc_bang":     "res://assets/audio/amb_pc_bang.wav",
	"gym":         "res://assets/audio/amb_gym_room.wav",
	"convenience": "res://assets/audio/amb_convenience_store.wav",
	"hagwon":      "res://assets/audio/amb_hagwon_street.wav",
	"school":      "res://assets/audio/amb_school_hall.wav",
	"public_office": "res://assets/audio/amb_public_office.wav",
	"jjimjilbang": "res://assets/audio/amb_jjimjilbang.wav",
	"cherry":      "res://assets/audio/amb_cherry_blossom.wav",
	"saju":        "res://assets/audio/amb_saju_cafe.wav",
	"military_gate": "res://assets/audio/amb_military_gate.wav",
	"hoesik":      "res://assets/audio/amb_company_dinner.wav",
	"heatwave":    "res://assets/audio/amb_heatwave_city.wav",
	"fine_dust":   "res://assets/audio/amb_fine_dust_city.wav",
	"highway":     "res://assets/audio/amb_highway_traffic.wav",
	"open_chat":   "res://assets/audio/amb_open_chat_room.wav",
	"library":     "res://assets/audio/amb_library_room.wav",
	"oneroom":     "res://assets/audio/amb_oneroom_room.wav",
	"apartment":   "res://assets/audio/amb_apartment_room.wav",
	"summer":      "res://assets/audio/amb_summer_night.wav",
	"winter":      "res://assets/audio/amb_winter_wind.wav",
	"wedding_hall": "res://assets/audio/amb_wedding_hall.wav",
	"hospital":    "res://assets/audio/amb_hospital_room.wav",
	"seaside":     "res://assets/audio/amb_seaside.wav",
	"amusement":   "res://assets/audio/amb_amusement_park.wav",
	"car":         "res://assets/audio/amb_car_interior.wav",
	"night_bus":   "res://assets/audio/amb_night_bus.wav",
	"train":       "res://assets/audio/amb_train_interior.wav",
	"ktx_rail": "res://assets/audio/amb_ktx_rail.wav",
	"seoul_subway_onboard": "res://assets/audio/amb_seoul_subway_onboard.wav",
}

# Mechanical/environmental room tone stays in AMBIENCE_TRACKS. These separate,
# wordless human layers are the only part that recedes strongly on dark routes.
const HUMAN_AMBIENCE_TRACKS = {
	"thin_wall":      "res://assets/audio/amb_human_thin_wall.wav",
	"street":         "res://assets/audio/amb_human_street.wav",
	"public_interior": "res://assets/audio/amb_human_public_interior.wav",
	"cafe":           "res://assets/audio/amb_human_cafe.wav",
	"casino":         "res://assets/audio/amb_human_casino.wav",
	"racetrack":      "res://assets/audio/amb_human_racetrack.wav",
	"wedding":        "res://assets/audio/amb_human_wedding.wav",
	"transit":        "res://assets/audio/amb_human_transit.wav",
	"leisure":        "res://assets/audio/amb_human_leisure.wav",
	"convenience":    "res://assets/audio/amb_human_convenience.wav",
}

const HUMAN_AMBIENCE_BY_WORLD = {
	"room": "thin_wall",
	"goshiwon_hallway": "thin_wall",
	"rain": "street",
	"rain_room": "thin_wall",
	"hangang": "street",
	"office": "public_interior",
	"casino": "casino",
	"street": "street",
	"subway": "transit",
	"racetrack": "racetrack",
	"cafe": "cafe",
	"pc_bang": "public_interior",
	"convenience": "convenience",
	"hagwon": "street",
	"school": "public_interior",
	"public_office": "public_interior",
	"jjimjilbang": "public_interior",
	"cherry": "street",
	"saju": "cafe",
	"military_gate": "street",
	"hoesik": "cafe",
	"heatwave": "street",
	"fine_dust": "street",
	"highway": "transit",
	"library": "public_interior",
	"wedding_hall": "wedding",
	"hospital": "public_interior",
	"amusement": "leisure",
	"night_bus": "transit",
	"train": "transit",
}

const SCENE_AUDIO_MANIFEST_PATH = "res://assets/scene_audio_manifest.json"

# ── 상태 ──────────────────────────────────────────────────────
var volume: float       = 0.25
var _current_key: String = ""
var _active_key: String = ""
var _fade_target_key: String = ""
var _is_ending: bool    = false

var _player_a: AudioStreamPlayer  # 현재 재생
var _player_b: AudioStreamPlayer  # 크로스페이드 대상
var _ambience_player: AudioStreamPlayer
var _season_player: AudioStreamPlayer
var _human_ambience_player: AudioStreamPlayer
var _fade_tween: Tween
var _ambience_tween: Tween
var _season_tween: Tween
var _human_ambience_tween: Tween
var _moral_human_tween: Tween
var _moral_filter_tween: Tween
var _notebook_coda := false
var _notebook_trim_db := 0.0
var _notebook_memory_played := false
var _current_ambience_key: String = ""
var _current_season_key: String = ""
var _current_human_ambience_key: String = ""
var _activity_ambience_key: String = ""
var _awaiting_activity_return: bool = false
var _activity_return_event: String = ""
var _ambience_duck_db: float = 0.0
var _moral_filter: AudioEffectLowPassFilter
var _human_filter: AudioEffectLowPassFilter
var _bgm_bus_index: int = -1
var _human_bus_index: int = -1
var _last_moral_stage: int = 0
var _moral_target_cutoff_hz: float = 20500.0
var _moral_target_bus_db: float = 0.0
var _moral_ambience_gain_db: float = 0.0
var _moral_human_gain_db: float = -2.0
var _moral_human_cutoff_hz: float = 20500.0
var _moral_transition_count: int = 0
var _story_score_year: int = 0
var _music_mode: String = "ambient"  # ambient | punctuation | activity | menu | ending
var _punctuation_token: int = 0
var _scene_audio_cg: Dictionary = {}
var _scene_audio_events: Dictionary = {}
var _scene_audio_intents: Dictionary = {}
var _scene_audio_background_profiles: Dictionary = {}
var _warned_background_profiles: Dictionary = {}
var _gallery_replay_context: Dictionary = {}

const _FADE_TIME = 2.5  # 크로스페이드 초
const _AMBIENCE_VOLUME = 1.0
const _SEASON_VOLUME = 0.85
const _HUMAN_AMBIENCE_VOLUME = 1.0
const _AMBIENCE_TRIM_DB = 2.0
const _SEASON_TRIM_DB = 2.0
const _HUMAN_AMBIENCE_TRIM_DB = 6.0
const _BGM_BUS_NAME = "GangnamDreamBGM"
const _HUMAN_BUS_NAME = "GangnamDreamHumanAmbience"
const _MORAL_FILTER_TIME = 2.4
const _MORAL_HUMAN_TIME = 3.8
const _MORAL_CUTOFFS = {
	-2: 1450.0,
	-1: 4800.0,
	0: 20500.0,
	1: 20500.0,
	2: 20500.0,
}
const _MORAL_BUS_DB = {
	-2: -1.8,
	-1: -0.7,
	0: 0.0,
	1: 0.0,
	2: 0.0,
}
const _MORAL_AMBIENCE_DB = {
	-2: -5.0,
	-1: -2.2,
	0: 0.0,
	1: 1.0,
	2: 2.0,
}
const _MORAL_HUMAN_DB = {
	-2: -48.0,
	-1: -16.0,
	0: -2.0,
	1: 1.5,
	2: 3.5,
}
const _MORAL_HUMAN_CUTOFFS = {
	-2: 780.0,
	-1: 2600.0,
	0: 20500.0,
	1: 20500.0,
	2: 20500.0,
}

# ── 초기화 ────────────────────────────────────────────────────
func _ready():
	_load_scene_audio_manifest()
	GameState.run_started.connect(_reset_story_score)
	SaveManager.load_completed.connect(_on_story_save_loaded)
	_ensure_bgm_bus()
	_ensure_human_ambience_bus()
	_player_a = _make_player(_BGM_BUS_NAME)
	_player_b = _make_player(_BGM_BUS_NAME)
	_ambience_player = _make_player()
	_season_player = _make_player()
	_human_ambience_player = _make_player(_HUMAN_BUS_NAME)
	_last_moral_stage = GameState.moral_stage()
	_apply_moral_stage(_last_moral_stage, true)
	if not GameState.moral_tint_changed.is_connected(_on_moral_tint_changed):
		GameState.moral_tint_changed.connect(_on_moral_tint_changed)

func _make_player(bus_name: String = "Master") -> AudioStreamPlayer:
	var p = AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p

func _ensure_bgm_bus() -> void:
	_bgm_bus_index = AudioServer.get_bus_index(_BGM_BUS_NAME)
	if _bgm_bus_index < 0:
		AudioServer.add_bus()
		_bgm_bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bgm_bus_index, _BGM_BUS_NAME)
		AudioServer.set_bus_send(_bgm_bus_index, "Master")
	for effect_idx in range(AudioServer.get_bus_effect_count(_bgm_bus_index)):
		var existing: AudioEffect = AudioServer.get_bus_effect(_bgm_bus_index, effect_idx)
		if existing is AudioEffectLowPassFilter:
			_moral_filter = existing as AudioEffectLowPassFilter
			break
	if _moral_filter == null:
		_moral_filter = AudioEffectLowPassFilter.new()
		_moral_filter.cutoff_hz = 20500.0
		_moral_filter.resonance = 0.18
		AudioServer.add_bus_effect(_bgm_bus_index, _moral_filter)

func _ensure_human_ambience_bus() -> void:
	_human_bus_index = AudioServer.get_bus_index(_HUMAN_BUS_NAME)
	if _human_bus_index < 0:
		AudioServer.add_bus()
		_human_bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_human_bus_index, _HUMAN_BUS_NAME)
		AudioServer.set_bus_send(_human_bus_index, "Master")
	for effect_idx in range(AudioServer.get_bus_effect_count(_human_bus_index)):
		var existing: AudioEffect = AudioServer.get_bus_effect(_human_bus_index, effect_idx)
		if existing is AudioEffectLowPassFilter:
			_human_filter = existing as AudioEffectLowPassFilter
			break
	if _human_filter == null:
		_human_filter = AudioEffectLowPassFilter.new()
		_human_filter.cutoff_hz = 20500.0
		_human_filter.resonance = 0.12
		AudioServer.add_bus_effect(_human_bus_index, _human_filter)

func _on_moral_tint_changed(_norm: float, stage: int) -> void:
	if not _gallery_replay_context.is_empty():
		return
	if stage == _last_moral_stage:
		return
	_last_moral_stage = stage
	_moral_transition_count += 1
	_apply_moral_stage(stage, false)

func _apply_moral_stage(stage: int, immediate: bool) -> void:
	_moral_target_cutoff_hz = float(_MORAL_CUTOFFS.get(stage, 20500.0))
	_moral_target_bus_db = float(_MORAL_BUS_DB.get(stage, 0.0))
	_moral_ambience_gain_db = float(_MORAL_AMBIENCE_DB.get(stage, 0.0))
	_moral_human_gain_db = float(_MORAL_HUMAN_DB.get(stage, -2.0))
	_moral_human_cutoff_hz = float(_MORAL_HUMAN_CUTOFFS.get(stage, 20500.0))
	if _moral_filter != null and _bgm_bus_index >= 0:
		if _moral_filter_tween and _moral_filter_tween.is_running():
			_moral_filter_tween.kill()
		if immediate:
			_moral_filter.cutoff_hz = _moral_target_cutoff_hz
			AudioServer.set_bus_volume_db(_bgm_bus_index, _moral_target_bus_db)
		else:
			var current_bus_db: float = AudioServer.get_bus_volume_db(_bgm_bus_index)
			_moral_filter_tween = create_tween()
			_moral_filter_tween.set_parallel(true)
			_moral_filter_tween.set_trans(Tween.TRANS_SINE)
			_moral_filter_tween.set_ease(Tween.EASE_IN_OUT)
			_moral_filter_tween.tween_property(_moral_filter, "cutoff_hz", _moral_target_cutoff_hz, _MORAL_FILTER_TIME)
			_moral_filter_tween.tween_method(_set_moral_bus_db, current_bus_db, _moral_target_bus_db, _MORAL_FILTER_TIME)
	_apply_moral_ambience_mix(immediate)
	_apply_moral_human_mix(immediate)

func _apply_moral_ambience_mix(immediate: bool) -> void:
	if _ambience_tween and _ambience_tween.is_running():
		_ambience_tween.kill()
	if _season_tween and _season_tween.is_running():
		_season_tween.kill()
	if _ambience_player and _ambience_player.playing:
		if immediate:
			_ambience_player.volume_db = _ambience_target_db()
		else:
			_ambience_tween = create_tween()
			_ambience_tween.set_trans(Tween.TRANS_SINE)
			_ambience_tween.set_ease(Tween.EASE_IN_OUT)
			_ambience_tween.tween_property(_ambience_player, "volume_db", _ambience_target_db(), _MORAL_FILTER_TIME)
	if _season_player and _season_player.playing:
		if immediate:
			_season_player.volume_db = _season_target_db()
		else:
			_season_tween = create_tween()
			_season_tween.set_trans(Tween.TRANS_SINE)
			_season_tween.set_ease(Tween.EASE_IN_OUT)
			_season_tween.tween_property(_season_player, "volume_db", _season_target_db(), _MORAL_FILTER_TIME)

func _apply_moral_human_mix(immediate: bool) -> void:
	if _moral_human_tween and _moral_human_tween.is_running():
		_moral_human_tween.kill()
	# An empty key means this stream is fading out to a scheduled stop.
	# Gain-only changes must not replace that tween or bring the old room back.
	if _current_human_ambience_key.is_empty():
		if _human_filter != null:
			_human_filter.cutoff_hz = _moral_human_cutoff_hz
		return
	if _human_ambience_tween and _human_ambience_tween.is_running():
		_human_ambience_tween.kill()
	if immediate or not _human_ambience_player or not _human_ambience_player.playing:
		if _human_filter != null:
			_human_filter.cutoff_hz = _moral_human_cutoff_hz
		if _human_ambience_player and _human_ambience_player.playing:
			_human_ambience_player.volume_db = _human_ambience_target_db()
		return
	_moral_human_tween = create_tween()
	_moral_human_tween.set_parallel(true)
	_moral_human_tween.set_trans(Tween.TRANS_SINE)
	_moral_human_tween.set_ease(Tween.EASE_IN_OUT)
	_moral_human_tween.tween_property(
		_human_ambience_player, "volume_db", _human_ambience_target_db(), _MORAL_HUMAN_TIME)
	if _human_filter != null:
		_moral_human_tween.tween_property(
			_human_filter, "cutoff_hz", _moral_human_cutoff_hz, _MORAL_HUMAN_TIME)

func _set_moral_bus_db(value: float) -> void:
	if _bgm_bus_index >= 0:
		AudioServer.set_bus_volume_db(_bgm_bus_index, value)

func begin_gallery_replay(snapshot: Dictionary) -> bool:
	var raw_turn: Variant = snapshot.get("turn", null)
	var raw_moral_tint: Variant = snapshot.get("moral_tint", null)
	var housing := str(snapshot.get("housing", "")).strip_edges()
	if typeof(raw_turn) not in [TYPE_INT, TYPE_FLOAT] \
			or typeof(raw_moral_tint) not in [TYPE_INT, TYPE_FLOAT] \
			or housing not in [
				"gosiwon", "oneroom", "villa", "apartment", "gangnam",
			]:
		return false
	var frozen_turn := int(raw_turn)
	var moral_tint := float(raw_moral_tint)
	if frozen_turn < 1 or frozen_turn > 240 \
			or not is_finite(moral_tint) \
			or moral_tint < -100.0 or moral_tint > 100.0:
		return false
	_reset_story_score()
	_gallery_replay_context = {
		"turn": frozen_turn,
		"housing": housing,
		"moral_tint": moral_tint,
	}
	# An archive scene must never inherit a live action's workplace/crowd bed.
	# The frozen event will select its own ambience immediately after this.
	_is_ending = false
	_activity_ambience_key = ""
	_last_moral_stage = _moral_stage_for_tint(moral_tint)
	_apply_moral_stage(_last_moral_stage, true)
	return true

func end_gallery_replay() -> void:
	if _gallery_replay_context.is_empty():
		return
	_reset_story_score()
	_gallery_replay_context.clear()
	_last_moral_stage = GameState.moral_stage()
	_apply_moral_stage(_last_moral_stage, true)

func _moral_stage_for_tint(moral_tint: float) -> int:
	if moral_tint >= 60.0:
		return 2
	if moral_tint >= 20.0:
		return 1
	if moral_tint <= -60.0:
		return -2
	if moral_tint <= -20.0:
		return -1
	return 0

func _active_housing_id() -> String:
	if not _gallery_replay_context.is_empty():
		return str(_gallery_replay_context.get("housing", GameState.housing))
	return GameState.get_presentation_home_ambience_housing_id()

func _active_calendar_month() -> int:
	if _gallery_replay_context.is_empty():
		return int(GameState.month)
	var frozen_turn := int(_gallery_replay_context.get("turn", 1))
	return posmod(floori(float(frozen_turn - 1) / 4.0), 12) + 1

func _reset_story_score() -> void:
	_awaiting_activity_return = false
	_activity_return_event = ""
	if _music_mode == "punctuation":
		enter_ambient_bed(0.0)

func _on_story_save_loaded(success: bool, _slot: int) -> void:
	if success:
		_reset_story_score()
		_resume_mood_cue = true

func continue_story_score(fade_seconds: float) -> void:
	if _music_mode == "punctuation" and _story_score_year == GameState.get_run_year_index():
		return
	enter_ambient_bed(fade_seconds)

func start():
	volume = AudioManager.bgm_volume
	_is_ending = false
	_activity_ambience_key = ""
	_gallery_replay_context.clear()
	_last_moral_stage = GameState.moral_stage()
	_apply_moral_stage(_last_moral_stage, true)
	continue_story_score(0.65)
	update_idle_ambience()

func start_menu():
	_resume_mood_cue = false
	_awaiting_activity_return = false
	_activity_return_event = ""
	volume = AudioManager.bgm_volume
	_is_ending = false
	_activity_ambience_key = ""
	_gallery_replay_context.clear()
	_music_mode = "menu"
	_punctuation_token += 1
	_last_moral_stage = 0
	_apply_moral_stage(0, true)
	enter_ambient_bed(0.0)
	_stop_season_ambience_immediate()
	set_ambience("rain", false)

func stop():
	_awaiting_activity_return = false
	_activity_return_event = ""
	_story_score_year = 0
	_gallery_replay_context.clear()
	if _fade_tween and _fade_tween.is_running():
		_fade_tween.kill()
	if _moral_filter_tween and _moral_filter_tween.is_running():
		_moral_filter_tween.kill()
	if _season_tween and _season_tween.is_running():
		_season_tween.kill()
	if _human_ambience_tween and _human_ambience_tween.is_running():
		_human_ambience_tween.kill()
	if _moral_human_tween and _moral_human_tween.is_running():
		_moral_human_tween.kill()
	_player_a.stop()
	_player_b.stop()
	if _ambience_player:
		_ambience_player.stop()
	if _season_player:
		_season_player.stop()
	if _human_ambience_player:
		_human_ambience_player.stop()
	_current_key = ""
	_active_key = ""
	_fade_target_key = ""
	_current_ambience_key = ""
	_current_season_key = ""
	_current_human_ambience_key = ""
	_activity_ambience_key = ""
	_ambience_duck_db = 0.0
	_music_mode = "ambient"
	_punctuation_token += 1

func apply_volume(v: float):
	volume = clampf(v, 0.0, 1.0)
	if _fade_target_key.is_empty():
		_player_a.volume_db = _db(volume)
		_player_b.volume_db = _db(0.0 if not _player_b.playing else volume)
	elif is_zero_approx(volume):
		_player_a.volume_db = -80.0
		_player_b.volume_db = -80.0
	if _ambience_player and _ambience_player.playing and not _current_ambience_key.is_empty():
		if _ambience_tween and _ambience_tween.is_running():
			_ambience_tween.kill()
		_ambience_player.volume_db = _ambience_target_db()
	if _season_player and _season_player.playing and not _current_season_key.is_empty():
		if _season_tween and _season_tween.is_running():
			_season_tween.kill()
		_season_player.volume_db = _season_target_db()
	if _current_human_ambience_key.is_empty():
		if is_zero_approx(volume) and _human_ambience_player and _human_ambience_player.playing:
			_stop_human_ambience_immediate()
	elif _human_ambience_player and _human_ambience_player.playing:
		if _human_ambience_tween and _human_ambience_tween.is_running():
			_human_ambience_tween.kill()
		_human_ambience_player.volume_db = _human_ambience_target_db()
	_apply_notebook_gain()

# ── 매월 상태 체크 ─────────────────────────────────────────────
func update_context():
	if _is_ending:
		return
	# Monthly state changes update the lived room, not the soundtrack. Generic
	# routine music belongs to the menu and must not bleed into story playback.
	continue_story_score(0.65)
	update_idle_ambience()

func enter_ambient_bed(fade_seconds: float = 0.8) -> void:
	_story_score_year = 0
	_notebook_coda = false
	_notebook_trim_db = 0.0
	_is_ending = false
	_music_mode = "ambient"
	_punctuation_token += 1
	if _fade_tween and _fade_tween.is_running():
		_fade_tween.kill()
		_fade_tween = null
	if not _fade_target_key.is_empty() and _player_b.playing:
		_swap_players()
		_current_key = _active_key
	if not _player_a.playing and not _player_b.playing:
		_finish_music_bed()
		return
	if fade_seconds <= 0.0:
		_finish_music_bed()
		return
	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	if _player_a.playing:
		_fade_tween.tween_property(_player_a, "volume_db", -80.0, fade_seconds)
	if _player_b.playing:
		_fade_tween.tween_property(_player_b, "volume_db", -80.0, fade_seconds)
	_fade_tween.chain().tween_callback(_finish_music_bed)

func _finish_music_bed() -> void:
	_player_a.stop()
	_player_b.stop()
	_current_key = ""
	_active_key = ""
	_fade_target_key = ""
	_fade_tween = null

func play_punctuation(key: String = "") -> void:
	_story_score_year = 0
	if _is_ending:
		return
	var target := key if not key.is_empty() else _pick_track()
	if target in LOBBY_ONLY_TRACK_KEYS:
		enter_ambient_bed(0.35)
		return
	if _music_mode == "ambient" and _fade_tween and _fade_tween.is_running() \
			and _current_key == target and _active_key == target and _player_a.playing:
		_fade_tween.kill()
		_fade_tween = null
	_music_mode = "punctuation"
	_punctuation_token += 1
	_play_or_keep(target)

func begin_story_event(ev: Dictionary, cg_id: String = "") -> void:
	var event_id := str(ev.get("id", ""))
	var contract: Dictionary = scene_audio_contract(event_id, cg_id)
	_notebook_memory_played = false
	if _awaiting_activity_return:
		_awaiting_activity_return = false
		_activity_return_event = event_id
		enter_ambient_bed(0.0)
	elif _activity_return_event != event_id:
		_activity_return_event = ""
	if bool(contract.get("suppress_music", false)):
		enter_ambient_bed(0.4)
		return
	# The paragraph owns the next cue. Until then the current chapter score
	# keeps its playhead, including across an unscored room or a hub handoff.
	var music: Variant = contract.get("music")
	if music is Dictionary and music.get("key") == _current_key and _music_mode == "punctuation" \
			and (_story_score_year == GameState.get_run_year_index() or _current_key == "notebook"):
		return
	continue_story_score(0.4)

func on_ending(ending_id: String, cg_id: String = ""):
	_is_ending = true
	_activity_ambience_key = ""
	_music_mode = "ending"
	_punctuation_token += 1
	clear_ambience()
	_crossfade_to(AudioManager.ending_bgm_key(ending_id))
	if not cg_id.is_empty():
		apply_ending_cg_ambience(cg_id)

func ending_interlude(active: bool, ending_id: String) -> void:
	if not _is_ending: return
	if active and _current_key != "fifth":
		_crossfade_to("fifth")
	elif not active and _current_key == "fifth":
		_crossfade_to(AudioManager.ending_bgm_key(ending_id))


func update_idle_ambience() -> void:
	if _is_ending:
		clear_ambience()
		return
	if not _activity_ambience_key.is_empty():
		set_ambience(_activity_ambience_key)
		set_season_ambience("")
		return
	match _active_housing_id():
		"gangnam", "apartment":
			set_ambience("apartment")
		"villa", "oneroom":
			set_ambience("oneroom")
		_:
			set_ambience("room")
	_stop_season_ambience_immediate()

func enter_activity_ambience(key: String, score: String = "") -> void:
	if key.is_empty() or not AMBIENCE_TRACKS.has(key) or _is_ending:
		return
	var same_room := key == _current_ambience_key and _activity_ambience_key != key
	_activity_ambience_key = key
	var keep_casino := key == "casino" and _music_mode == "activity" and _current_key in CASINO_TRACK_KEYS
	if ACTIVITY_ROOMS.get(score, "") == key:
		play_activity_score(score)
	elif not keep_casino:
		enter_ambient_bed(0.45)
	set_ambience(key)
	set_season_ambience("")
	if same_room:
		_refresh_room_trim()

func _refresh_room_trim() -> void:
	if _ambience_player.playing:
		if _ambience_tween:
			_ambience_tween.kill()
		_ambience_tween = create_tween()
		_ambience_tween.tween_property(_ambience_player, "volume_db", _ambience_target_db(), 0.4)
	_set_human_ambience_for_world(_current_ambience_key, true)

func play_activity_score(key: String) -> void:
	if _is_ending or ACTIVITY_ROOMS.get(key, null) != _activity_ambience_key:
		return
	if _music_mode == "ambient" and _fade_tween and _fade_tween.is_running():
		# A fading story cue must not jump back to full level at the first order.
		enter_ambient_bed(0.0)
	_music_mode = "activity"
	_punctuation_token += 1
	_play_or_keep(key)

func play_credits(ending_id: String) -> void:
	if _is_ending and _current_key == "ending_good" and ending_id in [
			"ordinary_life", "with_daeun", "jiyeon_man", "second_love", "guardian",
			"healthy_retirement", "late_call", "balanced_life", "gambling_recovery"]:
		_play_or_keep("epilogue")

func leave_activity_ambience(key: String = "", quiet_return: bool = false) -> void:
	if not key.is_empty() and _activity_ambience_key != key:
		return
	if quiet_return:
		_awaiting_activity_return = true
		_activity_return_event = ""
		enter_ambient_bed(0.0)
	elif _music_mode == "activity" and ACTIVITY_ROOMS.has(_current_key):
		enter_ambient_bed(0.45)
	var old_room := _activity_ambience_key
	_activity_ambience_key = ""
	update_idle_ambience()
	if not old_room.is_empty() and old_room == _current_ambience_key:
		_refresh_room_trim()

func activity_ambience_key() -> String:
	return _activity_ambience_key

func enter_casino_music(layer: String = "floor") -> void:
	if _is_ending:
		return
	var target_key := "casino_table" if layer == "table" else "casino_floor"
	_music_mode = "activity"
	_punctuation_token += 1
	if _current_key in CASINO_TRACK_KEYS and _player_a.playing:
		_crossfade_to(target_key, true)
	else:
		_play_or_keep(target_key)

func leave_casino_music() -> void:
	if _music_mode != "activity" and _current_key not in CASINO_TRACK_KEYS:
		return
	enter_ambient_bed(0.8)

func update_event_ambience(
		ev: Dictionary, cg_id: String = "", resolved_background_id: String = "") -> void:
	if _is_ending:
		clear_ambience()
		return
	var event_id := str(ev.get("id", ""))
	if event_id in ["arc_father_medication", "arc_36_body_signal"]:
		# These exact scenes share the recorded Seoul train only when moving
		# inside the occupied car. A platform, open doors or a clinic don't.
		var onboard := resolved_background_id == "seoul_subway_commuters_w57"
		var key := str(_scene_audio_background_profiles.get(resolved_background_id, ""))
		if onboard and key == "seoul_subway_onboard":
			_stop_season_ambience_immediate()
			set_ambience(key, false)
		else:
			clear_ambience_immediate()
		return
	if scene_audio_intent_mode(event_id) == "intentional_silence":
		clear_ambience()
		return
	# This version moves from home to the stall, river and train. Keep
	# the fixed street mix only for the original four-paragraph reunion.
	var contract: Dictionary = {} if ev.has("reunion_replies") else scene_audio_contract(event_id, cg_id)
	if ev.has("reunion_replies") and resolved_background_id == "jaehyuk_first_train":
		resolved_background_id = "subway_station_stairs"
	var ambience_key := _resolve_dynamic_ambience_key(
		str(contract.get("ambience", "")), str(contract.get("gosiwon_ambience", "room")))
	if ambience_key.is_empty():
		ambience_key = _pick_ambience(ev, resolved_background_id)
	if ambience_key == "intentional_silence":
		# A silent rendered place must not inherit the street during the cut
		# or on a cold result restore. This leaves the score untouched.
		clear_ambience_immediate()
		return
	set_ambience(ambience_key, not bool(contract.get("suppress_human_ambience", false)))
	if bool(contract.get("suppress_season_ambience", false)):
		# This room explicitly excludes the previous outdoor seasonal bed;
		# an entry duck must not keep a fading outdoor loop alive here.
		_stop_season_ambience_immediate()
	else:
		set_season_ambience(_event_season_key(ambience_key))

func restore_sequence_music(ev: Dictionary, cg_id: String) -> void:
	var contract: Dictionary = scene_audio_contract(str(ev.get("id", "")), cg_id)
	if contract.has("music"):
		play_scene_paragraph_music(ev, cg_id, int(contract["music"].get("start_paragraph", 0)))
	else:
		enter_ambient_bed(0.0)


func play_scene_paragraph_music(ev: Dictionary, cg_id: String, paragraph_index: int) -> void:
	var event_id := str(ev.get("id", ""))
	var contract: Dictionary = scene_audio_contract(event_id, cg_id)
	var authored_music: Variant = contract.get("music", null)
	if not (authored_music is Dictionary):
		return
	var first_scored_paragraph: int = maxi(0, int(authored_music.get("start_paragraph", 0)))
	if not _activity_return_event.is_empty() and _activity_return_event == event_id:
		first_scored_paragraph = maxi(1, first_scored_paragraph)
	if first_scored_paragraph != paragraph_index:
		return
	var key: String = str(authored_music.get("key", ""))
	if key.is_empty() or not TRACKS.has(key):
		return
	if _gallery_replay_context.is_empty() and key not in MOOD_CUE_KEYS:
		_resume_mood_cue = false
	if event_id == "arc_daeun_wedding_night" and key == "intimate":
		# The hall score is not part of the honeymoon mix. A rapid month
		# handoff can leave a fading player that crossfade would revive.
		var processional := _load_track("wedding_processional")
		if processional != null and ((_player_a.playing and _player_a.stream == processional) \
				or (_player_b.playing and _player_b.stream == processional)):
			if _current_key != key:
				enter_ambient_bed(0.0)
	if key != "notebook":
		if key in MOOD_CUE_KEYS and not _is_ending:
			key = _resolve_mood_cue(event_id, key)
			if key.is_empty():
				return
		play_punctuation(key)
		if _current_key == key:
			_story_score_year = GameState.get_run_year_index()
		return
	# The coda and its four-bar bedside reprise end in silence even if the
	# reader stays on their page. A UI rebind must not restart either.
	if event_id == "story_prologue_goal" and _notebook_coda:
		return
	match event_id:
		"story_knee_door", "story_knee_witness", "story_knee_choice":
			_notebook_trim_db = -11.0
		"story_last_payment_wait", "story_last_payment_word", "story_last_payment_exit":
			_notebook_trim_db = -7.0
		"story_prologue_dad":
			_notebook_trim_db = -80.0
		_:
			_notebook_trim_db = 0.0
	play_punctuation(key)
	if event_id == "story_prologue_goal":
		_notebook_coda = true
		var lead := _player_b if _fade_target_key == key else _player_a
		lead.seek(126.0)
	_apply_notebook_gain()


## 842 리뷰(곡 교체 줄이기): 일상 장면의 분위기 큐는 장면마다 새 곡으로 갈아타지
## 않는다. 이미 곡이 흐르면 그 곡을 잇고, 곡이 없으면 한 달에 두 번까지만
## 들어온다. 가족 전화는 남은 횟수가 있으면 앞선 분위기 곡을 이어받지 않는다. 인물·연애·상실·결혼·수첩과 결정의 reckoning·경이의 wonder 큐는 항상 들어온다.
const MOOD_CUE_KEYS: Array[String] = ["survival", "ambition", "crisis", "family"]
const MOOD_CUE_STARTS_PER_MONTH := 2
var _resume_mood_cue := false

func _resolve_mood_cue(event_id: String, requested: String) -> String:
	var gallery := not _gallery_replay_context.is_empty()
	var owner: Dictionary = _gallery_replay_context if gallery else GameState.flags
	var turn := int(_gallery_replay_context.get("turn", GameState.turn))
	var month_index := floori(float(maxi(1, turn) - 1) / 4.0)
	var occurrence := "%d/%s/%s" % [turn, event_id, requested]
	var raw: Variant = owner.get("story_mood_score", null)
	var budget: Dictionary = raw if raw is Dictionary else {}
	if int(budget.get("month", -1)) != month_index:
		budget = {"month": month_index, "starts": 0}
		owner["story_mood_score"] = budget
	if not gallery and _resume_mood_cue:
		_resume_mood_cue = false
		if budget.get("occurrence", "") == occurrence:
			# A cold load rebuilds the saved paragraph's mix without a new entry.
			var restored := str(budget.get("track", ""))
			return restored if restored in MOOD_CUE_KEYS else ""
	var effective := requested
	if _music_mode == "punctuation" and _current_key in MOOD_CUE_KEYS \
			and (requested != "family" or _current_key == requested) \
			and (_player_a.playing or _player_b.playing):
		effective = _current_key
	elif int(budget.get("starts", 0)) < MOOD_CUE_STARTS_PER_MONTH:
		budget["starts"] = int(budget.get("starts", 0)) + 1
	else:
		effective = ""
		if _music_mode == "punctuation" and not _current_key.is_empty():
			enter_ambient_bed(0.8)
	budget["occurrence"] = occurrence
	budget["track"] = effective
	return effective


func _apply_notebook_gain() -> void:
	if _current_key == "notebook":
		var lead := _player_b if _fade_target_key == _current_key else _player_a
		lead.volume_db = maxf(-80.0, _db(volume) + _notebook_trim_db)


func _process(_delta: float) -> void:
	if _current_key == "notebook" and not _notebook_coda and _player_a.playing \
			and _active_key == "notebook" and _player_a.get_playback_position() >= 126.0:
		_player_a.seek(72.0)


func play_bedside_memory() -> void:
	if _notebook_memory_played:
		return
	_notebook_memory_played = true
	clear_ambience_immediate()
	play_punctuation("notebook_memory")


func apply_ending_cg_ambience(cg_id: String) -> void:
	var contract: Dictionary = scene_audio_contract("", cg_id)
	var ambience_key := _resolve_dynamic_ambience_key(
		str(contract.get("ambience", "")), str(contract.get("gosiwon_ambience", "room")))
	if ambience_key.is_empty():
		return
	set_ambience(ambience_key, not bool(contract.get("suppress_human_ambience", false)))
	if bool(contract.get("suppress_season_ambience", false)):
		_stop_season_ambience_immediate()
	else:
		set_season_ambience("")

func _resolve_dynamic_ambience_key(key: String, gosiwon_ambience: String = "room") -> String:
	match key:
		"rendered_place":
			# A single event can change location when the player answers.
			return ""
		"current_housing":
			match _active_housing_id():
				"gosiwon":
					# Only the original thin-walled room can hear its hallway.
					return gosiwon_ambience
				"gangnam", "apartment":
					return "apartment"
				"villa", "oneroom":
					return "oneroom"
				_:
					return "room"
		"current_workplace":
			if not _gallery_replay_context.is_empty():
				# Gallery schema 1 freezes housing, not a job. A future replay scene
				# that needs workplace ambience must first gain an authored snapshot
				# producer instead of borrowing the loaded run's occupation.
				return ""
			var job_id := str(GameState.current_job.get("id", ""))
			match job_id:
				"job_01":
					return "convenience"
				"job_02":
					return "street"
				"job_05":
					return "hagwon"
				"job_09":
					return "public_office"
				_:
					return "office"
		_:
			return key

func scene_audio_contract(event_id: String = "", cg_id: String = "") -> Dictionary:
	var merged: Dictionary = {}
	if not cg_id.is_empty() and _scene_audio_cg.has(cg_id):
		var cg_contract: Variant = _scene_audio_cg.get(cg_id, {})
		if cg_contract is Dictionary:
			merged = cg_contract.duplicate(true)
	if not event_id.is_empty() and _scene_audio_events.has(event_id):
		var event_contract: Variant = _scene_audio_events.get(event_id, {})
		if event_contract is Dictionary:
			# Only the exact authored result image can take over the bed.
			var keep_result_cg_ambience := not cg_id.is_empty() \
					and cg_id == str(event_contract.get("ambience_from_result_cg", "")) \
					and not str(merged.get("ambience", "")).is_empty()
			for key in event_contract.keys():
				if key == "ambience" and keep_result_cg_ambience:
					continue
				merged[key] = event_contract[key]
	return merged

func scene_audio_intent_mode(event_id: String) -> String:
	if event_id.is_empty():
		return "rendered_profile"
	return str(_scene_audio_intents.get(event_id, "rendered_profile"))

func _load_scene_audio_manifest() -> void:
	_scene_audio_cg = {}
	_scene_audio_events = {}
	_scene_audio_intents = {}
	_scene_audio_background_profiles = {}
	_warned_background_profiles = {}
	if not FileAccess.file_exists(SCENE_AUDIO_MANIFEST_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SCENE_AUDIO_MANIFEST_PATH))
	if not (parsed is Dictionary):
		return
	var cg_contracts: Variant = parsed.get("cg", {})
	var event_contracts: Variant = parsed.get("events", {})
	var background_profiles: Variant = parsed.get("background_profiles", {})
	var event_intents: Variant = parsed.get("event_intents", {})
	if cg_contracts is Dictionary:
		_scene_audio_cg = cg_contracts.duplicate(true)
	if event_contracts is Dictionary:
		_scene_audio_events = event_contracts.duplicate(true)
	if background_profiles is Dictionary:
		_scene_audio_background_profiles = background_profiles.duplicate(true)
	if event_intents is Dictionary:
		for event_id in event_intents.get("event_contract", []):
			_scene_audio_intents[str(event_id)] = "authored_scene"
		for event_id in event_intents.get("cg_contract", []):
			_scene_audio_intents[str(event_id)] = "authored_scene"
		for event_id in event_intents.get("rendered_profile", []):
			_scene_audio_intents[str(event_id)] = "rendered_profile"
		for event_id in event_intents.get("intentional_silence", []):
			_scene_audio_intents[str(event_id)] = "intentional_silence"

func set_ambience(key: String, include_human_ambience: bool = true) -> void:
	var same_world := key == _current_ambience_key
	var previous_trim := _crowd_distance_trim()
	_current_ambience_key = key
	if include_human_ambience:
		_set_human_ambience_for_world(key, previous_trim != _crowd_distance_trim())
	else:
		_stop_human_ambience_immediate()
	if same_world and _ambience_player and _ambience_player.playing:
		return
	if _ambience_tween and _ambience_tween.is_running():
		_ambience_tween.kill()
	if key == "" or not AMBIENCE_TRACKS.has(key):
		if _ambience_player and _ambience_player.playing:
			_ambience_tween = create_tween()
			_ambience_tween.tween_property(_ambience_player, "volume_db", -80.0, 0.45)
			_ambience_tween.tween_callback(_ambience_player.stop)
		return
	var stream := _load_ambience(key)
	if stream == null:
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = -80.0
	_ambience_player.play()
	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience_player, "volume_db", _ambience_target_db(), 0.65)

func _set_human_ambience_for_world(world_key: String, distance_changed: bool = false) -> void:
	var human_key := str(HUMAN_AMBIENCE_BY_WORLD.get(world_key, ""))
	if human_key == _current_human_ambience_key \
			and _human_ambience_player and _human_ambience_player.playing:
		if distance_changed:
			if _human_ambience_tween and _human_ambience_tween.is_running():
				_human_ambience_tween.kill()
			_human_ambience_tween = create_tween()
			_human_ambience_tween.tween_property(_human_ambience_player, "volume_db", _human_ambience_target_db(), 0.4)
		return
	_current_human_ambience_key = human_key
	if _human_ambience_tween and _human_ambience_tween.is_running():
		_human_ambience_tween.kill()
	if _moral_human_tween and _moral_human_tween.is_running():
		_moral_human_tween.kill()
	if human_key.is_empty() or not HUMAN_AMBIENCE_TRACKS.has(human_key):
		if _human_ambience_player and _human_ambience_player.playing:
			_human_ambience_tween = create_tween()
			_human_ambience_tween.tween_property(
				_human_ambience_player, "volume_db", -80.0, 0.55)
			_human_ambience_tween.tween_callback(_human_ambience_player.stop)
		return
	var stream := _load_human_ambience(human_key)
	if stream == null:
		return
	_human_ambience_player.stream = stream
	_human_ambience_player.volume_db = -80.0
	_human_ambience_player.play()
	if _human_filter != null:
		_human_filter.cutoff_hz = _moral_human_cutoff_hz
	_human_ambience_tween = create_tween()
	_human_ambience_tween.set_trans(Tween.TRANS_SINE)
	_human_ambience_tween.set_ease(Tween.EASE_IN_OUT)
	_human_ambience_tween.tween_property(
		_human_ambience_player, "volume_db", _human_ambience_target_db(), 1.1)

func _stop_human_ambience_immediate() -> void:
	_current_human_ambience_key = ""
	if _human_ambience_tween and _human_ambience_tween.is_running():
		_human_ambience_tween.kill()
	if _moral_human_tween and _moral_human_tween.is_running():
		_moral_human_tween.kill()
	if _human_ambience_player:
		_human_ambience_player.stop()

func _stop_season_ambience_immediate() -> void:
	_current_season_key = ""
	if _season_tween and _season_tween.is_running():
		_season_tween.kill()
	if _season_player:
		_season_player.stop()

func set_season_ambience(key: String) -> void:
	if key == _current_season_key and _season_player and _season_player.playing:
		return
	_current_season_key = key
	if _season_tween and _season_tween.is_running():
		_season_tween.kill()
	if key == "" or not AMBIENCE_TRACKS.has(key):
		_stop_season_ambience_immediate()
		return
	var stream := _load_ambience(key)
	if stream == null:
		return
	_season_player.stream = stream
	_season_player.volume_db = -80.0
	_season_player.play()
	_season_tween = create_tween()
	_season_tween.tween_property(_season_player, "volume_db", _season_target_db(), 0.85)

func clear_ambience() -> void:
	set_ambience("")
	set_season_ambience("")

func clear_ambience_immediate() -> void:
	_current_ambience_key = ""
	if _ambience_tween and _ambience_tween.is_running():
		_ambience_tween.kill()
	if _ambience_player:
		_ambience_player.stop()
	_stop_human_ambience_immediate()
	_stop_season_ambience_immediate()

func duck_ambience(amount_db: float = -8.0, duration: float = 0.45) -> void:
	_ambience_duck_db = minf(0.0, amount_db)
	if not _ambience_player or not _ambience_player.playing:
		return
	if _ambience_tween and _ambience_tween.is_running():
		_ambience_tween.kill()
	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience_player, "volume_db", _ambience_target_db(), maxf(0.05, duration))
	if _season_player and _season_player.playing:
		if _season_tween and _season_tween.is_running():
			_season_tween.kill()
		_season_tween = create_tween()
		_season_tween.tween_property(_season_player, "volume_db", _season_target_db(), maxf(0.05, duration))
	if not _current_human_ambience_key.is_empty() \
			and _human_ambience_player and _human_ambience_player.playing:
		if _human_ambience_tween and _human_ambience_tween.is_running():
			_human_ambience_tween.kill()
		if _moral_human_tween and _moral_human_tween.is_running():
			_moral_human_tween.kill()
		_human_ambience_tween = create_tween()
		_human_ambience_tween.tween_property(
			_human_ambience_player, "volume_db", _human_ambience_target_db(), maxf(0.05, duration))

func restore_ambience(duration: float = 0.35) -> void:
	if is_zero_approx(_ambience_duck_db):
		return
	_ambience_duck_db = 0.0
	if not _ambience_player or not _ambience_player.playing:
		return
	if _ambience_tween and _ambience_tween.is_running():
		_ambience_tween.kill()
	_ambience_tween = create_tween()
	_ambience_tween.tween_property(_ambience_player, "volume_db", _ambience_target_db(), maxf(0.05, duration))
	if _season_player and _season_player.playing:
		if _season_tween and _season_tween.is_running():
			_season_tween.kill()
		_season_tween = create_tween()
		_season_tween.tween_property(_season_player, "volume_db", _season_target_db(), maxf(0.05, duration))
	if not _current_human_ambience_key.is_empty() \
			and _human_ambience_player and _human_ambience_player.playing:
		if _human_ambience_tween and _human_ambience_tween.is_running():
			_human_ambience_tween.kill()
		if _moral_human_tween and _moral_human_tween.is_running():
			_moral_human_tween.kill()
		_human_ambience_tween = create_tween()
		_human_ambience_tween.tween_property(
			_human_ambience_player, "volume_db", _human_ambience_target_db(), maxf(0.05, duration))

func _room_mix_trim() -> float:
	match _activity_ambience_key:
		"holdem": return -15.0
		"office", "convenience", "street": return -10.0
		"warehouse", "racetrack": return -7.0
	# Traffic and refrigeration mask the first notes of both character themes.
	match _current_ambience_key:
		"rain": return -5.5
		"convenience": return -4.0
	return 0.0

func _ambience_target_db() -> float:
	return _db(volume * _AMBIENCE_VOLUME) + _AMBIENCE_TRIM_DB + _room_mix_trim() \
			+ _ambience_duck_db + _moral_ambience_gain_db

func _season_target_db() -> float:
	return _db(volume * _SEASON_VOLUME) + _SEASON_TRIM_DB \
			+ _ambience_duck_db + _moral_ambience_gain_db

func _crowd_distance_trim() -> float:
	return -7.0 if _current_ambience_key in ["cafe", "saju"] else 0.0

func _human_ambience_target_db() -> float:
	return _db(volume * _HUMAN_AMBIENCE_VOLUME) + _HUMAN_AMBIENCE_TRIM_DB \
			+ _ambience_duck_db + _moral_human_gain_db + _crowd_distance_trim() + _room_mix_trim()

func _calendar_season_key() -> String:
	var calendar_month := _active_calendar_month()
	if calendar_month in [6, 7, 8]:
		return "summer"
	if calendar_month in [12, 1, 2]:
		return "winter"
	return ""

func _event_season_key(ambience_key: String) -> String:
	# Only exposed outdoor locations share the calendar bed. Weather-specific
	# places already carry their own recording.
	if ambience_key in ["street", "hangang", "hagwon", "cherry", "military_gate", "highway"]:
		return _calendar_season_key()
	return ""

func _pick_ambience(ev: Dictionary, resolved_background_id: String = "") -> String:
	var bg_id := resolved_background_id.strip_edges().to_lower()
	if bg_id.is_empty():
		bg_id = _event_background_id(ev)
	var profile_key := str(_scene_audio_background_profiles.get(bg_id, ""))
	if not profile_key.is_empty():
		return _resolve_dynamic_ambience_key(profile_key)
	if not bg_id.is_empty() and not _warned_background_profiles.has(bg_id):
		_warned_background_profiles[bg_id] = true
		push_warning("No reviewed audio profile for rendered background '%s'" % bg_id)
	return ""

func _event_background_id(ev: Dictionary) -> String:
	var explicit_bg := str(ev.get("background", "")).strip_edges()
	if explicit_bg != "":
		return explicit_bg.to_lower()
	if ImageRegistry and ImageRegistry.has_method("infer_background_id"):
		return str(ImageRegistry.infer_background_id(
			ev, _active_housing_id())).to_lower()
	return ""

# ── 트랙 선택 로직 ─────────────────────────────────────────────
func _pick_track() -> String:
	# 위기 우선 — 건강 ≤35 OR 정신력 ≤25
	if GameState.health <= 35 or GameState.mental <= 25:
		return "crisis"
	# 출시용 3변주 팩이 완성되면 평상시 컨텍스트 대신 moral 밴드 테마를 사용한다.
	if _moral_theme_pack_ready():
		return _moral_theme_key(_last_moral_stage)
	# 후반 긴장 — 마감 2년 이내(36세부터)
	if GameState.age >= 36:
		return "late_tense"
	# 초중반 — 취직 후 1년(12개월) 이상 경과
	var _me: int = (GameState.age - 33) * 12 + GameState.month
	if _me >= 12 and not GameState.current_job.is_empty():
		return "hustle"
	return "early"

func _moral_theme_pack_ready() -> bool:
	for path_value in MORAL_THEME_TRACKS.values():
		if not ModLoader.audio_exists(str(path_value)):
			return false
	return true

func _moral_theme_key(stage: int) -> String:
	if stage <= -1:
		return "theme_dark"
	if stage >= 1:
		return "theme_white"
	return "theme_neutral"

# ── 크로스페이드 ──────────────────────────────────────────────
func _switch_to(key: String, immediate: bool = false):
	if key == _active_key and _player_a.playing:
		_current_key = key
		_player_a.volume_db = _db(volume)
		return
	_current_key = key
	_active_key = key
	_fade_target_key = ""
	var stream = _load_track(key)
	if stream == null:
		_current_key = ""
		_active_key = ""
		return
	_player_a.stream    = stream
	_player_a.volume_db = _db(volume)
	_player_a.play()

func _play_or_keep(key: String) -> void:
	if key == _current_key and (_player_a.playing or _player_b.playing):
		if _fade_tween and _fade_tween.is_running():
			return
		if key == _active_key and _player_a.playing:
			_player_a.volume_db = _db(volume)
		return
	if _current_key != "" and _player_a.playing:
		_crossfade_to(key)
	else:
		_switch_to(key, true)

func _crossfade_to(key: String, preserve_phase: bool = false):
	if key == _current_key and (_player_a.playing or _player_b.playing):
		return

	if _fade_tween and _fade_tween.is_running():
		_fade_tween.kill()
		_fade_tween = null
		_player_b.stop()
		_player_a.volume_db = _db(volume)
		if key == _active_key:
			_current_key = key
			_fade_target_key = ""
			return

	# B에 새 트랙 준비 (0 볼륨)
	var stream = _load_track(key)
	if stream == null:
		_current_key = _active_key
		_fade_target_key = ""
		return
	_current_key = key
	_fade_target_key = key
	_player_b.stream    = stream
	_player_b.volume_db = _db(0.0)
	var start_position := 0.0
	if preserve_phase and _player_a.playing and stream != null:
		var stream_length: float = stream.get_length()
		if stream_length > 0.0:
			start_position = fmod(_player_a.get_playback_position(), stream_length)
	_player_b.play(start_position)

	# A 페이드아웃, B 페이드인
	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	_fade_tween.tween_method(_set_vol_a, 1.0, 0.0, _FADE_TIME)
	_fade_tween.tween_method(_set_vol_b, 0.0, 1.0, _FADE_TIME)
	_fade_tween.chain().tween_callback(_swap_players)

func _set_vol_a(v: float): _player_a.volume_db = _db(v * volume)
func _set_vol_b(v: float): _player_b.volume_db = _db(v * volume)

func _swap_players():
	_player_a.stop()
	# A ↔ B 교체
	var tmp = _player_a
	_player_a = _player_b
	_player_b = tmp
	_active_key = _fade_target_key
	_fade_target_key = ""
	_fade_tween = null

# ── 스트림 로딩 ───────────────────────────────────────────────
func _load_track(key: String) -> AudioStream:
	var path: String = str(MORAL_THEME_TRACKS.get(key, TRACKS.get(key, "")))
	if path != "" and ModLoader.audio_exists(path):
		var stream := ModLoader.load_audio(path, key not in ONE_SHOTS)
		if stream != null:
			return stream
	push_error("Missing recorded/sample-based BGM for key '%s': %s" % [key, path])
	return null

func _load_ambience(key: String) -> AudioStream:
	var path = AMBIENCE_TRACKS.get(key, "")
	return _load_looping_wav(str(path))

func _load_human_ambience(key: String) -> AudioStream:
	var path = HUMAN_AMBIENCE_TRACKS.get(key, "")
	return _load_looping_wav(str(path))

func _load_looping_wav(path: String) -> AudioStream:
	if path == "" or not ModLoader.audio_exists(path):
		return null
	return ModLoader.load_audio(path, true)

func _db(v: float) -> float:
	return -80.0 if v < 0.001 else 20.0 * log(v) / log(10.0)
