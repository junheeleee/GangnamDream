extends Control
const CONSEQUENCES := preload("res://systems/AfterChoice.gd")
const JIYEON_SPEECH := preload("res://systems/JiyeonSpeech.gd")
const Readout := preload("res://scenes/ui/StatusReadout.gd")
## StoryMode — 전체화면 비주얼노벨 화면
##
## 스토리/아크 이벤트를 소설처럼 보여준다. 타이핑 효과, 배경, 인물 초상화,
## 선택지, 스탯/관계 변화 노출. 시뮬레이션 UI(스탯바/AP/버튼)는 전부 숨김.
##
## 사용법:
##   StoryMode.play_sequence([event_id1, event_id2, ...], return_scene)
##   또는 StoryMode.play_event(event_dict, on_done_callable)
##
## 전역 진입점: GameState.pending_story_queue 에 이벤트 ID 배열을 넣고
##   SceneTransition.go("res://scenes/StoryMode.tscn") 로 진입.

# ── 노출 색상 ─────────────────────────────────────────────────
const DEMO_CORE_LOOP_V2 := preload("res://systems/DemoCoreLoopV2.gd")
const RHYTHM_RECALL := preload("res://systems/RhythmRecall.gd")
const STORY_CASH_SLIP := preload("res://scenes/ui/StoryCashSlip.gd")
const DECISION_PHONE := preload("res://scenes/ui/DecisionPhone.gd")
var _object_insert := preload("res://scenes/ui/FirstYearObjectInsert.gd").new()
const YEAR_MEMORY := preload("res://systems/YearOneMemory.gd")
var _decision_phone: Control

const FREE_ACTIVITIES := preload("res://scenes/ui/FreeActivities.gd")
const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")
const CHAPTER5_CAUSAL_ROUTE := preload("res://systems/Chapter5CausalRoute.gd")
const CHAPTER5_FINALE_ROUTE := preload("res://systems/Chapter5FinaleRoute.gd")
const BUILD_FLAVOR := preload("res://systems/BuildFlavor.gd")
const STORY_DEMO_CONTROLLER := preload(
	"res://playtests/order124/StoryChoiceM1M6Playtest.gd")
const STORY_DEMO_PROFILE := "story_demo_rc"
const STORY_DEMO_SESSION_PATH := "user://story_demo_save.json"
const STORY_DEMO_RETURN_SCENE := \
	"res://playtests/order124/StoryChoiceM1M6Playtest.tscn"
const STORY_DEMO_SESSION_SCHEMA := 1
const STORY_DEMO_MANUAL_SLOT := 10
const TRIP := preload("res://systems/JeongseonVisit.gd")
const REUNION := preload("res://systems/BarracksReunion.gd")
const LOCKER := preload("res://systems/FirstLocker.gd")
const W4_TEMPTATION := "arc_temptation_01"
const W4_TEMPTATION_CUTS := preload("res://assets/w4_temptation_result_cuts.tres")
const M03_JIYEON_CRASH := "arc_jiyeon_01_crash"
const M03_JIYEON_CRASH_CUTS := preload("res://assets/m03_jiyeon_crash_result_cuts.tres")
const M03_CRASH_IMPACT := "sinchon_crash_impact_rain_dusk"
const M03_CRASH_EXIT := "sinchon_crash_exit_rain_dusk"
const SINCHON_REUNION := "arc_jiyeon_02_store"
const SINCHON_REUNION_SEDAN := "sinchon_bus_stop_sedan_night"
const SINCHON_REUNION_HEADLIGHTS := "sinchon_bus_stop_distant_bus_night"
const SINCHON_OFFER := "arc_jiyeon_03_offer"
const SINCHON_OFFER_SEDAN := "sinchon_offer_sedan_rain"
const SINCHON_OFFER_STATION := "sinchon_offer_station_approach_rain"
const SINCHON_OFFER_UMBRELLA := "jiyeon_offer_umbrella"
const M23_PARENTS := "arc_34_parents_visit"
const M23_PARENTS_CUTS := preload("res://assets/m23_parents_visit_cuts.tres")
const M23_STATION := "seoul_station_parents_concourse"
const M23_STATION_GATE := "seoul_station_parents_ticket_gate"
const M23_FOOD_BAG := "parents_visit_food_bag_in_transit"
const M23_MOTHER_CALL := "arc_father_03_hospital"
const M23_FIRST_KTX_CUTS := preload("res://assets/m23_first_ktx_result_cuts.tres")
const M23_FIRST_KTX_STATION := "seoul_station_first_ktx_predawn"
const M23_FIRST_KTX_CABIN := "ktx_changwon_first_train_predawn"
const W96_FATHER_VISIT := "arc_father_04_visit"
const W96_RETURN_CUT := preload("res://assets/w96_father_visit_return_cut.tres")
const W96_STATION_ARRIVAL := "seoul_station_visitor_sticker"
const W100_FATHER_DOCUMENT := "arc_y3_father_avoidance_document"
const W108_HYUNSU_WARNING := "arc_jaehyuk_hyunsu_warning"
const W112_FATHER_CALL := "arc_y3_father_deferred_call"
const W53_SANGCHUL_NETWORK := "arc_sangchul_03_network"
const W53_PRIVATE_DINING := "sangchul_private_dining"
const W57_FATHER_MEDICATION := "arc_father_medication"
const W57_TRANSFER_PASSAGE := "seoul_subway_transfer_passage"
const W57_COMMUTER_CAR := "seoul_subway_commuters_w57"
const W57_CHANGWON_GATE := "changwon_station_arrival_gate"
const W57_MEDICATION_TABLE := "changwon_home_medication_table"
const W57_MEDICATION_CUTS := preload("res://assets/w57_medication_result_cuts.tres")
const W117_JAEHYUK_COUNTER := "arc_jaehyuk_04b_counter"
const W125_CAFE_ECHO := "arc_jaehyuk_sangchul_echo"
const W117_POLICE_RECEPTION := "police_evidence_reception"
const W117_COUNTER_CUTS := preload("res://assets/w117_jaehyuk_counter_cuts.tres")
const YEAR_THREE := preload("res://systems/YearThreeChoices.gd")
const M27_JAEHYUK_PITCH := "arc_jaehyuk_03_pitch"
const M27_JAEHYUK_CUTS := preload("res://assets/m27_jaehyuk_pitch_cuts.tres")
const W8_FALLOUT := "arc_temptation_fallout"
const M14_BANK_REVIEW := "arc_y2_bank_limit_review"
const W19_JAEHYUK_REUNION := "arc_jaehyuk_01_reunion"
const W19_JAEHYUK_CUTS := preload("res://assets/w19_jaehyuk_reunion_cuts.tres")
const W234_SUMMIT := "arc_y5_general_pre_ending_summit_exact"
const W234_SUMMIT_CUTS := preload("res://assets/w234_summit_result_cuts.tres")
const W220_DEBT_MEMORY := "arc_y5_general_debt_memory_reconnect"
const W220_CAFE_CUT := preload("res://assets/w220_debt_memory_cafe_cut.tres")
const W224_CUSTODY := "arc_y5_father_trace_custody"
const W224_COMPARISON := "convenience_rear_comparison"
const W224_CLEARED_TABLE := "convenience_rear_table_clear"
# A page boundary, not substitute dialogue. The original text remains the source.
const W224_CUSTODY_RESULT_CUT := preload("res://assets/w224_custody_result_cut.tres")
const W235_NOTICE := "arc_y5_property_not_executed_notice"
const W235_NOTICE_DESK := "finale_notice_desk"
const W235_NOTICE_RETURN := preload("res://assets/w235_notice_return.tres")
const W237_RECORD := "arc_y5_general_final_record_seal"
const W237_RECORD_PAGE_TURN := preload("res://assets/w237_record_page_turn.tres")
const W238_REMAINING := "arc_y5_remaining_jaehyuk_or_self"
const W239_FATHER_ALIVE := "arc_y5_final_father_answer_alive"
const W239_ALIVE_NAME_WRITE := preload("res://assets/w239_alive_name_write.tres")
const W239_FATHER_PASSED := "arc_y5_final_father_answer_passed"
const W239_PASSED_PAPER_ACTIONS := preload("res://assets/w239_passed_paper_actions.tres")
const W239_PASSED_EMPTY_CHAIR := preload("res://assets/w239_passed_empty_chair.tres")
const W239_EMPTY_CHAIR_PROP_BOTTOM_RATIO := 542.0 / 800.0
const W239_EMPTY_CHAIR_TEXT_GAP := 12.0
const W240_GENERAL_SACRIFICE := "arc_final_countdown_general_near_goal_passed"
const W240_GENERAL_SACRIFICE_WRITE := preload("res://assets/w240_general_sacrifice_write.tres")
const W240_GENERAL_OUTBOUND := "arc_y5_final_week_general_people_outbound"
const W240_GENERAL_OUTBOUND_WRITE := preload("res://assets/w240_general_outbound_write.tres")
const HYUNSU_EXAM_FAILURE := "hyunsu_result_fail"
const M07_HYUNSU_WASHBASIN_CUT := preload("res://assets/m07_hyunsu_washbasin_cut.tres")
const HYUNSU_CONNECTED_CALL := "arc_hyunsu_new_path"
const W82_HYUNSU_BUS := "arc_y2_hyunsu_night_bus"
const W205_MINSEO_CALL := "arc_minseo_03b_not_arrived"
const W161_BODY_SIGNAL := "arc_36_body_signal"
const W161_STOPPED_CAR := "seoul_subway_stopped_w161"
const W161_PLATFORM_BENCH := "seoul_subway_platform_bench_w161"
const W161_EXAM_ROOM := "hospital_clinic_day"
const W161_OUTPATIENT_CASHIER := "hospital_outpatient_cashier_w161"
const W161_BAEKBAN_MEAL := "baekban_closing_meal_w161"
const W161_BAEKBAN_EMPTY := "baekban_closing_empty_w161"
const W161_STATION_SHOP := "seoul_station_convenience_w161"
const W164_DAEUN_WITNESS := "arc_y4_body_witness"
const W164_NIGHT_INTAKE := "hospital_night_intake_w164"
const W164_INTAKE_CUT := preload("res://assets/w164_daeun_intake_cut.tres")
const W174_FATHER_NUMBER := "arc_father_call_on_ktx_number"
const W174_CARRIAGE_PATH := "res://assets/backgrounds/regional_train_window_summer.png"
const W174_PANE_OVERLAY_PATH := "res://assets/backgrounds/ktx_tunnel_window_overlay_w174.svg"
const W177_SELF_REVIEW := "arc_y4_borrowed_name_self"
const W177_WITHDRAWAL_CORRIDOR := "withdrawal_corridor_w177"
const W181_BILL_CUTS := preload("res://assets/w181_bill_night_cuts.tres")
const W185_FATHER_CRISIS := "arc_y4_father_crisis_contact"
const W185_DEPARTURE_CUT := preload("res://assets/w185_father_departure_cut.tres")
const W188_PLATFORM := "arc_father_passing_platform"
const W188_DEAL_ROOM := "arc_father_passing_deal_room"
const MISSED_CONTACT_AFTERMATHS := [
	"arc_y4_father_call_missed_on_ktx", "arc_y4_father_final_contact_missed",
]
const MISSED_CONTACT_CONTINUE := 3  # 0–2 belong to historical results and frozen replays.
const W188_NIGHT_KTX := "ktx_changwon_winter_night_w188"
const W190_BELONGINGS_IDS := ["arc_y4_year_close_daeun", "arc_y4_year_close_unattached"]
const W190_BELONGINGS_PAPER := preload("res://assets/w190_belongings_paper.tres")
const W192_YEAR_CLOSE_IDS := ["arc_year4_close", "arc_year4_close_father_passed"]
const W192_WIND_CUT := preload("res://assets/w192_year4_close_wind_cut.tres")
const W192_ROOFTOP := "year4_winter_rooftop"
const W192_DOOR_INSIDE := "year4_rooftop_door_inside_w192"
const W196_REVIEWER_DELIVERY := "arc_y5_contract_reviewer_delivery_sangchul"
const W196_VIBRATE_CUT := preload("res://assets/w196_friday_notice_cut.tres")
const W197_DEADLINE := "arc_y5_final_push_deadline_investment"
const W197_FOLDER_CUT := preload("res://assets/w197_folder_cut.tres")
const W200_DAEUN_PROTECTION := "arc_y5_protection_boundary_daeun"
const W200_PENCIL_CUT := preload("res://assets/w200_daeun_pencil_cut.tres")
const W207_FINAL_OFFER := "arc_y5_final_offer"
const W207_DAEUN_PAGE_TURN := preload("res://assets/w207_daeun_page_turn.tres")
const W208_REFERENCE_DELIVERY := "arc_y5_final_offer_reference_delivery"
const W208_DOCUMENT_SCAN := preload("res://assets/w208_document_scan.tres")
const W240_FINAL_WEEK := "arc_final_week"
const W240_FINAL_WEEK_LIGHTS := preload("res://assets/w240_final_week_lights.tres")
const W216_REVIEW := "arc_y5_sangchul_review_receipt"
const W220_CONSENT_RECEIPT := "arc_y5_room_consent_receipt"
const W227_FILING := "arc_y5_name_on_line_daeun_routed"
const W227_BALLPOINT_WRITE := preload("res://assets/w227_ballpoint_write.tres")
const W230_CAFE := "arc_y5_people_verdict_daeun_exact"
const W230_CAFE_WRITE := preload("res://assets/w230_cafe_write.tres")
const W167_DAEUN_TABLE := "arc_y4_family_partner_collision"
const W167_UNATTACHED_TABLE := "arc_y4_family_commitment_none"
const W167_LATE_TABLE := "arc_y4_family_table_missed"
const W167_RESTAURANT := "family_soup_restaurant_w167"
const W167_TABLE_CUTS := preload("res://assets/w167_family_table_cuts.tres")
const W132_RECKONING := "arc_sangchul_reckoning"
const W133_LISTING := "arc_y3_cost_of_knowing"
const W132_CAFE_STAIRS := "sangchul_cafe_stairs"
const W132_RECKONING_CUT := preload("res://assets/w132_reckoning_result_cut.tres")
const W82_TERMINAL := "seoul_bus_terminal_night"
const W82_COACH_DEPARTS := "seoul_bus_terminal_departure"
const W82_BUS_CUTS := preload("res://assets/w82_night_bus_result_cuts.tres")
const FIRST_YEAR_CLOSE_LIGHTS_OUT_EVENTS := ["arc_year1_close", "arc_year1_close_father_passed"]
const GOSHIWON_MOVEOUT := "arc_goshiwon_goodbye"
const GOSHIWON_MOVEOUT_STREET := "goshiwon_moveout_wet_street"
const FIRST_SAVINGS_MILESTONE := "story_first_savings_milestone"
const FIRST_SAVINGS_BANK_OVERVIEW := "first_savings_bank_overview"
const W8_FALLOUT_CUTS := preload("res://assets/w8_fallout_result_cuts.tres")
const C_NARRATION := "#d8dce8"
const C_DIM       := "#8892a4"
const C_CHOICE    := "#c8d0e0"
const STORY_TEXT_SIZE_DEFAULT := "standard"
const STORY_TEXT_SIZE_LEVELS: Array[String] = ["small", "standard", "large"]
const STORY_TEXT_SCALES := {
	"small": 0.90,
	"standard": 1.00,
	"large": 1.15,
}
const STORY_TEXT_SPEED_DEFAULT := "standard"
const STORY_TEXT_SPEED_LEVELS: Array[String] = ["slow", "standard", "fast"]
const STORY_TEXT_SPEED_INTERVAL_SCALES := {
	"slow": 1.65,
	"standard": 1.00,
	"fast": 0.50,
}
const DIALOGUE_LOG_SCHEMA := 1
const DIALOGUE_LOG_MAX_ENTRIES := 256
const DIALOGUE_LOG_MAX_TEXT_LENGTH := 12000
const STORY_BBCODE_TAGS: Array[String] = [
	"b", "i", "u", "s",
	"left", "center", "right", "fill", "indent", "code",
	"font", "font_size", "color", "bgcolor", "fgcolor",
	"outline_size", "outline_color", "url", "hint",
	"wave", "tornado", "shake", "fade", "rainbow", "pulse",
	"img", "table", "cell", "ul", "ol", "p", "br", "lb", "rb",
]

# ── 상태 ──────────────────────────────────────────────────────
var _queue: Array = []          # 재생할 이벤트 ID 목록
var _current: Dictionary = {}   # 현재 이벤트
var _visit_score: Dictionary = {}
var _exchanges: Dictionary = {}
var _paragraphs: Array = []     # 화면 높이에 맞춰 나눈 현재 이벤트 본문 페이지
var _paragraph_source_indices: Array = []  # 각 페이지가 속한 원문 문단 번호
var _result_location_cut_page := -1
var _first_ktx_cut_pages: Array = []
var _thought_source := -1
var _para_index: int = 0
var _typing: bool = false
var _type_full: String = ""     # 현재 문단 전체 텍스트
var _w208_scan_reveal_at := -1 # Transient character count; never a saved cue.
var _w208_scan_consumed := false
var _w190_paper_reveal_at := -1 # Transient clause boundary, never a saved cue.
var _w190_paper_consumed := false
var _w227_pen_reveal_at := -1 # Transient reveal position, not a saved action.
var _w227_pen_consumed := false
var _w230_pen_reveal_at := -1
var _w230_pen_consumed: Dictionary = {} # Per-result source; never a saved action.
var _w235_paper_reveal_at := -1
var _w235_paper_consumed := false
var _w237_page_reveal_at := -1
var _w237_page_consumed := false
var _w239_pen_reveal_at := -1
var _w239_pen_consumed := false
var _w239_paper_reveal_at := -1
var _w239_paper_consumed := false
var _w239_empty_chair_framed := false
var _w240_general_pen_reveal_at := -1
var _w240_general_pen_consumed := false
var _w240_outbound_pen_reveal_at := -1
var _w240_outbound_pen_consumed := false
var _type_pos: int = 0
var _showing_choices: bool = false
var _choice_click_guard := preload("res://scenes/ui/ChoiceClickGuard.gd").new()
var _transitioning: bool = false
var _pending_after_result: bool = false
var _pending_result_choice_index: int = -1
var _pending_follow_up: String = ""
var _next_transition_mode: String = ""
var _current_transition_mode: String = ""
var _next_transition_contract: Dictionary = {}
var _current_transition_contract: Dictionary = {}
var _direction: Dictionary = {}
var _direction_camera_tween: Tween = null
var _portrait_idle_tween: Tween = null
const TIME_CARDS: JSON = preload("res://locale/prologue_time_cards.json")
const SCENE_END_HOLDS: JSON = preload("res://content/meta/scene_end_holds.json")
var _time_card: ColorRect
var _first_paragraph_waiting_for_cover := false
var _scene_end_remaining := 0.0
var _cash_slip: STORY_CASH_SLIP

var _direction_hold_active: bool = false
var _direction_hold_consumed: bool = false
var _direction_hold_remaining: float = 0.0
var _direction_beat_waiting: bool = false
var _direction_beat_remaining: float = 0.0
var _direction_pending_text: String = ""
var _story_visual_override_active: bool = false
var _story_visual_override_norm: float = 0.0
var _read_only_replay: bool = false
var _gallery_replay_root_id: String = ""
var _gallery_replay_snapshot: Dictionary = {}
var _first_bill_replay_snapshot: Dictionary = {}
var _first_bill_replay_fatal_choice: bool = false
var _first_bill_live_prechoice_snapshot: Dictionary = {}
var _first_bill_post_ledger_resume_context: Dictionary = {}

# ── 노드 ──────────────────────────────────────────────────────
var _shuttle_window: Control
var _bg_img: TextureRect
var _w239_empty_chair_backing: ColorRect
var _bg_dim: ColorRect
var _story_surface_overlay: ColorRect = null
var _story_surface_material: ShaderMaterial = null
var _story_bg_material: ShaderMaterial = null
var _story_portrait_material: ShaderMaterial = null
var _living_scene: LivingSceneLayer = null
var _living_profile: Dictionary = {}
var _portrait: TextureRect
const StoryEnsemble := preload("res://scenes/fx/StoryEnsemble.gd")
var _ensemble: StoryEnsemble
const StoryConversationShot := preload("res://scenes/fx/StoryConversationShot.gd")
var _conversation: StoryConversationShot
var _portrait_frame: PanelContainer
var _name_panel: PanelContainer
var _name_tag: Label
var _communication_badge: PanelContainer
var _ward_home_return := false
var _ward_home_first_page := false
var _story_handset: Control
var _story_handset_text: Label
var _communication_label: Label
var _current_presentation: Dictionary = {}
var _portrait_remote_inset: bool = false
# The umbrella is painted into the portrait. Give the canopy its own headroom
# and keep the lower edge behind the dialogue band, as for a seated actor.
const UMBRELLA_WIDTH := 414
const UMBRELLA_BOTTOM := -162
var _wide_prop := false
var _bust_width := 0
var _bust_shade: TextureRect
var _portrait_target_alpha: float = 1.0
var _portrait_motion: Tween
var _visible_portrait_id := ""
var _title_lbl: Label
var _body_lbl: RichTextLabel
var _continue_hint: Label
var _text_rule: ColorRect
var _choice_box: VBoxContainer
var _toast_layer: VBoxContainer
const LIVING := preload("res://systems/LivingBudget.gd")
const RECRUIT := preload("res://systems/HanbitRecruitment.gd")
var _bank_button: Button
const BANK := preload("res://scenes/ui/Passbook.gd")
var _hud_panel: Panel      # 챕터 카드 시 전체 HUD 바를 숨기기 위한 상단 패널 참조
var _hud_metrics: HBoxContainer
var _hud_asset_caption: Label
var _hud_assets: Label
var _hud_cash_caption: Label
var _hud_cash: Label
var _hud_condition: Label
var _hud_label: Label  # 남은 시간

var _text_panel: Panel           # 하단 텍스트 박스 (챕터 카드 시 숨김)
var _result_record_card: Control = null
var _body_change_line: HBoxContainer
var _chapter_overlay: Control = null  # 챕터 카드 전용 오버레이
var _is_chapter_card: bool = false    # 챕터 카드 모드 플래그
var _current_uses_cg: bool = false
var _event_cg_id: String = ""
var _event_cg_path: String = ""
var _event_cg_reveal_paragraph: int = 0
var _event_paragraph_backgrounds: Array = []
var _event_background_id: String = ""
var _full_w19_reunion := false
var _event_portrait_reveal_paragraph: int = 0
var _event_portrait_revealed: bool = true
var _story_moral_norm: float = 0.0
var _story_moral_stage: int = 0
var _story_ink_transition_layer: Control = null
var _story_ink_transition_tween: Tween = null
var _story_ink_transition_progress: float = 0.0
var _story_ink_transition_kind: String = "scene"
var _story_transition_snapshot: TextureRect = null
var _story_transition_portrait_snapshot: TextureRect = null
var _story_transition_inset: Panel
var _story_transition_snapshot_base_scale := Vector2.ONE
var _story_transition_portrait_base_scale := Vector2.ONE
var _story_transition_snapshot_base_modulate := Color.WHITE
var _story_transition_portrait_base_modulate := Color.WHITE
var _story_scene_transition_active: bool = false
var _restoring_story_frame := false
var _story_scene_transition_duration: float = 0.0
var _story_text_panel_tween: Tween = null
var _wedding_lights_out: ColorRect
var _wedding_lights_out_tween: Tween
var _wedding_lights_out_handoff := false
var _auto_button: Button = null
var _activities_button: Button
var _activities: CanvasLayer
var _activity_previous_focus: Control
var _auto_mode: bool = false
var _auto_wait: float = -1.0
var _auto_button_signature: String = ""
var _advance_hold_active: bool = false
var _advance_hold_wait: float = 0.0
var _advance_hold_event_id: String = ""
var _audio_settings_button: Button = null
var _audio_settings_popup: Control = null
var _audio_settings_previous_focus: Control = null
var _dialogue_log_button: Button = null
var _dialogue_log_button_signature: String = ""
var _dialogue_log_popup: Control = null
var _dialogue_log_scroll: ScrollContainer = null
var _dialogue_log_close_button: Button = null
var _dialogue_log_previous_focus: Control = null
var _dialogue_log_entries: Array = []
var _dialogue_log_truncated: bool = false
var _dialogue_log_resume_history_unavailable: bool = false
var _dialogue_log_event_serial: int = 0
var _dialogue_log_next_serial: int = 0
var _audio_bgm_slider: HSlider = null
var _audio_sfx_slider: HSlider = null
var _audio_vibration_toggle: CheckButton = null
var _audio_vibration_slider: HSlider = null
var _simplify_toggle: CheckButton = null
var _consume_confirm_release := false
var _audio_reduce_motion_toggle: CheckButton = null
var _story_text_size: String = STORY_TEXT_SIZE_DEFAULT
var _story_text_size_buttons: Dictionary = {}
var _story_text_speed: String = STORY_TEXT_SPEED_DEFAULT
var _story_text_speed_buttons: Dictionary = {}
var _story_language_buttons: Dictionary = {}
var _settings_countdown_remaining_msec: int = -1
var _settings_countdown_total_msec: int = -1
var _settings_focus_key: String = ""
var _story_save_page: int = 0
var _story_save_notice: String = ""
var _pending_restore_context: Dictionary = {}
var _daeun_evening_investment := false
var _name_panel_visible_before_choices: bool = false
var _choice_countdown_timer: Timer = null
var _choice_countdown_row: HBoxContainer = null
var _choice_countdown_bar: ProgressBar = null
## Living-scene layer and held decisions (Claude prototype 2026-12-01).
const STORY_PRESENCE := preload("res://scenes/fx/StoryPresence.gd")
const HANDS_ON_STRINGS: JSON = preload("res://locale/hands_on.json")
const CURRENT_HOUSING_ID := "current_housing"
const HANDS_ON_LOCATIONS: JSON = preload("res://content/meta/hands_on_locations.json")
const HANDS_ON_BEATS: JSON = preload("res://content/meta/hands_on_beats.json")
var _story_presence: Control = null
## Hands-on beats that open after a result's last page (ORDER-843).
const PIN_PAD_BEAT := preload("res://scenes/fx/PinPadBeat.gd")
const PROLOGUE_DAD := "story_prologue_dad"
const PROLOGUE_FLASHFORWARD := "story_flashforward"
const HOLD_TO_ACT := preload("res://scenes/fx/HoldToAct.gd")
const TRACE_WRITE_BEAT := preload("res://scenes/fx/TraceWriteBeat.gd")
const FEED_BEAT := preload("res://scenes/fx/FeedBeat.gd")
const SCAN_BEAT := preload("res://scenes/fx/ScanBeat.gd")
const TYPE_REPLY_BEAT := preload("res://scenes/fx/TypeReplyBeat.gd")
var _interaction_before_choices_done := ""
var _interaction_beat: Control = null
var _hold_tween: Tween = null
var _hold_button: Button = null
var _hold_bg_scale := Vector2.ONE
var _choice_countdown_label: Label = null
var _choice_countdown_deadline_msec: int = 0
var _choice_countdown_total_msec: int = 0
var _choice_countdown_default_index: int = 0
var _reminder_event := ""

var _font: Font
var _font_bold: Font

const TYPE_SPEED := 0.018   # 글자당 초
const AUTO_CJK_CHARS_PER_MINUTE := 390.0
const AUTO_EN_WORDS_PER_MINUTE := 190.0
const AUTO_BREATH_SECONDS := 0.75
const AUTO_MIN_WAIT_SECONDS := 1.20
const AUTO_MAX_WAIT_SECONDS := 22.0
const ADVANCE_HOLD_INITIAL_DELAY := 0.34
const ADVANCE_HOLD_REPEAT_DELAY := 0.14
const JOY_BUTTON_NORTH := 3
const PORTRAIT_OFFSET_LEFT := -430
const PORTRAIT_OFFSET_RIGHT := -28
const PORTRAIT_OFFSET_TOP := -690
const PORTRAIT_OFFSET_BOTTOM := -40
const PORTRAIT_CHOICE_SHIFT_X := 72
const PORTRAIT_BLACK_PERIPHERY_SHIFT_X := 30
const PORTRAIT_WHITE_CLOSENESS_SHIFT_X := -10
const REMOTE_PORTRAIT_OFFSET_LEFT := -360
const REMOTE_PORTRAIT_OFFSET_RIGHT := -52
const REMOTE_PORTRAIT_OFFSET_TOP := -670
const REMOTE_PORTRAIT_OFFSET_BOTTOM := -286
const REMOTE_PORTRAIT_CHOICE_SHIFT_X := 34

static var _auto_enabled_session: bool = false

const LATE_STORY := preload("res://systems/LateStory.gd")
const LAST_COIN := preload("res://systems/LastCoin.gd")
const FIRST_DAY := preload("res://systems/FirstDay.gd")
const CHANGWON := preload("res://systems/Changwon.gd")
const NIGHT_DOOR := preload("res://systems/Door212.gd")
const THREE := preload("res://systems/ThreePaths.gd")
const ARRIVAL := preload("res://systems/FirstArrival.gd")
const GUARANTOR := preload("res://systems/GuarantorStory.gd")
const PICNIC := preload("res://systems/HanRiverPicnic.gd")
const WEEKEND := preload("res://systems/DaeunWeekend.gd")
const DEADLINE := preload("res://systems/JaehyukDeadline.gd")
const DOOR := preload("res://systems/FamilyDoor.gd")
const DOOR_VIEW := preload("res://systems/FamilyDoorPlayback.gd")
const AUTUMN := preload("res://systems/AutumnMeetings.gd")
const AUTUMN_STAGE := preload("res://systems/AutumnStage.gd")
var _autumn_playback := preload("res://systems/AutumnPlayback.gd").new()

func _ready():
	ControllerHints.input_mode_changed.connect(_refresh_story_input_hints.unbind(2))
	SceneTransition.set_playtest_marker_context(
		SceneTransition.PLAYTEST_MARKER_CONTEXT_STORY)
	_read_only_replay = GameState.story_replay_mode
	_story_text_size = _normalized_story_text_size(str(
		SaveManager.get_setting("story_text_size", STORY_TEXT_SIZE_DEFAULT)))
	_story_text_speed = _normalized_story_text_speed(str(
		SaveManager.get_setting("story_text_speed", STORY_TEXT_SPEED_DEFAULT)))
	_load_fonts()
	_build_ui()
	_apply_story_text_size()
	# 본편은 소설처럼 흐르되, 회상은 감상자의 속도를 존중한다.
	# 회상의 일시 OFF가 본편 세션 취향을 덮어쓰지 않도록 영속하지 않는다.
	_set_auto_mode(_auto_enabled_session and not _read_only_replay, false, false)
	_refresh_hud()
	GameState.stats_changed.connect(_refresh_hud)
	if not GameState.moral_tint_changed.is_connected(_on_story_moral_tint_changed):
		GameState.moral_tint_changed.connect(_on_story_moral_tint_changed)
	var resume_context := SaveManager.consume_loaded_resume_context()
	if str(resume_context.get("kind", "")) == "story":
		resume_context = DEMO_CORE_LOOP_V2 \
			.migrate_legacy_first_bill_resume_context(resume_context)
		var raw_saved_first_bill: Variant = resume_context.get(
			"first_bill_replay_snapshot", {})
		if raw_saved_first_bill is Dictionary:
			_first_bill_replay_snapshot = DEMO_CORE_LOOP_V2 \
				.validated_first_bill_replay_snapshot(
					raw_saved_first_bill as Dictionary)
		var raw_post_ledger_resume: Variant = resume_context.get(
			"first_bill_post_ledger_resume", {})
		_first_bill_post_ledger_resume_context = \
			_validated_first_bill_post_ledger_resume_context(
				raw_post_ledger_resume)
		_pending_restore_context = resume_context.duplicate(true)
		_restore_dialogue_log_state(resume_context)
		_queue = resume_context.get("queue", []).duplicate(true)
		var resume_event_id := str(resume_context.get("event_id", ""))
		if not resume_event_id.is_empty():
			_queue.push_front(resume_event_id)
		GameState.story_return_scene = str(resume_context.get(
			"return_scene", "res://scenes/MainGame.tscn"))
		GameState.story_replay_mode = false
		_read_only_replay = false
	else:
		# 일반 진입은 GameState에 예약된 사건 큐를 가져온다.
		_queue = GameState.pending_story_queue.duplicate()
	GameState.pending_story_queue.clear()
	if _read_only_replay:
		if not _prepare_gallery_replay():
			_fail_closed_gallery_replay()
			return
	SceneTransition.fade_in(true)
	if _queue.is_empty():
		_finish_all()
		return
	_load_next_event()
	if _is_public_story_demo() \
			and OS.get_cmdline_user_args().has("--story-demo-real-flow-smoke"):
		call_deferred("_run_story_demo_real_flow_smoke")

func _autumn_present(source: int, force: bool) -> void:
	var answer := _pending_result_choice_index if _pending_after_result else -1
	var shot: Dictionary = AUTUMN_STAGE.cut(_current, answer, source)
	var view: Dictionary = AUTUMN_STAGE.resolve(shot, _resolve_story_background_id("current_housing"))
	if view.is_empty():
		push_error("Autumn authored paragraph missing")
		return
	var pages: Array = _current.autumn_result_pages if answer >= 0 else _current.autumn_pages
	if answer >= 0 and not _read_only_replay:
		AUTUMN.new().remember(_current.id, pages[source])
	_autumn_playback.prepare(self, pages[source], view)
	var opaque: bool = view.blackout
	var art: String = view.insert if view.insert != "" else view.background
	var changed: bool = _event_background_id != art or _current_presentation.get("blackout",false) != opaque
	_current_presentation = view
	_event_background_id = art
	_current_uses_cg = view.insert != ""
	_event_cg_id = view.insert
	if changed or force or opaque != (_bg_img.texture == null):
		if opaque:
			_bg_img.texture = null
		elif _current_uses_cg:
			_bg_img.texture = ImageRegistry.load_texture(ImageRegistry.get_cg(art))
		else:
			_bg_img.texture = ImageRegistry.load_texture(ImageRegistry.get_background(art))
		_apply_story_surface_palette(_current_uses_cg, true)
		_configure_living_scene()
	if force or _visible_portrait_id != view.autumn_portrait:
		_show_portrait(view.autumn_portrait)
	if opaque:
		_bg_dim.color = Color.BLACK
	_sync_dialogue_band_speaker()

func _autumn_caption() -> bool:
	_story_handset.hide()
	_place_story_name(false)
	var speaker: String = "" if _showing_choices else str(_current_presentation.get("autumn_speaker",""))
	_name_tag.text = AUTUMN_STAGE.caption(speaker, _story_player_display_name())
	_name_panel.visible = not _name_tag.text.is_empty()
	_update_communication_badge("" if _showing_choices else str(_current_presentation.get("channel","")),
		str(_current_presentation.get("state","")))
	return true


func _prepare_gallery_replay() -> bool:
	# Archive launch authority is exactly one catalog root. Extra queued events
	# have no frozen closure owner and must not be rendered opportunistically.
	if _queue.size() != 1:
		return false
	var root_id := str(_queue.front()).strip_edges()
	if root_id.is_empty() \
			or not MetaProgression.is_gallery_replay_root(root_id) \
			or not MetaProgression.has_valid_scene_replay_pair(root_id):
		return false
	var stored_snapshot: Dictionary = \
		MetaProgression.get_scene_replay_snapshot(root_id)
	var snapshot: Dictionary = MetaProgression.validate_scene_replay_snapshot(
		root_id, stored_snapshot)
	if snapshot.is_empty():
		return false
	if root_id == DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID:
		snapshot = DEMO_CORE_LOOP_V2 \
			.validated_complete_first_bill_replay_snapshot(snapshot)
		if snapshot.is_empty():
			return false
		_first_bill_replay_snapshot = snapshot.duplicate(true)
		for follow_up_root in \
				DEMO_CORE_LOOP_V2.first_bill_replay_follow_up_roots(snapshot):
			if not _queue.has(follow_up_root):
				_queue.append(follow_up_root)
	_gallery_replay_root_id = root_id
	_gallery_replay_snapshot = snapshot.duplicate(true)
	if not BGMPlayer.begin_gallery_replay(_gallery_replay_snapshot):
		_gallery_replay_root_id = ""
		_gallery_replay_snapshot.clear()
		_first_bill_replay_snapshot.clear()
		return false
	return true

func _fail_closed_gallery_replay() -> void:
	# A direct, stale, or damaged replay request is never repaired from the live
	# run. Drop the untrusted queue and return to the archive without rendering.
	_queue.clear()
	_current = {}
	_pending_follow_up = ""
	_pending_restore_context.clear()
	GameState.pending_story_queue.clear()
	GameState.story_return_scene = ""
	GameState.returning_from_story = false
	GameState.story_replay_mode = false
	BGMPlayer.end_gallery_replay()
	BGMPlayer.enter_ambient_bed(0.25)
	BGMPlayer.clear_ambience()
	_transitioning = true
	SceneTransition.go("res://scenes/StartMenu.tscn")

func _gallery_replay_event_allowed(event_id: String) -> bool:
	if DataRegistry.is_archived_property_execution(event_id):
		return false
	if not _read_only_replay or event_id.is_empty() \
			or _gallery_replay_snapshot.is_empty():
		return false
	if _gallery_replay_snapshot.has("autumn") or _gallery_replay_snapshot.has("weekend"):
		return event_id == _gallery_replay_root_id
	if _gallery_replay_root_id == DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID:
		var allowed: Array[String] = [
			DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID,
			DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID,
			DEMO_CORE_LOOP_V2.FIRST_BILL_LEDGER_ID,
		]
		for follow_up_id in DEMO_CORE_LOOP_V2.first_bill_replay_follow_up_roots(
				_first_bill_replay_snapshot):
			if not allowed.has(follow_up_id):
				allowed.append(follow_up_id)
		return event_id in allowed
	var raw_selectors: Variant = _gallery_replay_snapshot.get(
		"selector_matches", {})
	var raw_choices: Variant = _gallery_replay_snapshot.get(
		"visible_choice_indices", {})
	return raw_selectors is Dictionary and raw_choices is Dictionary \
		and (raw_selectors as Dictionary).has(event_id) \
		and (raw_choices as Dictionary).has(event_id)

func _load_fonts():
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()
	FontKit.attach_emoji_fallback(_font)
	FontKit.attach_emoji_fallback(_font_bold)

# ── Gangnam Ink 표면 팔레트 ───────────────────────────────────
func _on_story_moral_tint_changed(norm: float, stage: int) -> void:
	if _read_only_replay:
		return
	_story_moral_norm = clampf(norm, -1.0, 1.0)
	_story_moral_stage = stage
	_apply_story_surface_palette(_current_uses_cg)
	if is_instance_valid(_living_scene) and not _living_profile.is_empty():
		_living_scene.update_moral(_story_moral_norm)
		_living_profile = _living_scene.current_profile.duplicate(true)
		_set_living_background_blur(_showing_choices)
		_start_portrait_idle_motion()
	_pulse_story_moral_echo(norm, stage)

func _story_palette() -> Dictionary:
	var black := clampf(-_story_moral_norm, 0.0, 1.0)
	var white := clampf(_story_moral_norm, 0.0, 1.0)
	var ui_black := black * 0.24
	var ui_white := white * 0.18
	var palette := ModLoader.moral_palette("story", black, white)
	palette["black"] = ui_black
	palette["white"] = ui_white
	palette["moral_black"] = black
	palette["moral_white"] = white
	return palette

## 같은 사건도 민준이 무엇을 먼저 보는지에 따라 다르게 읽힌다.
## 장면 강제 필터(black_future)가 아니라 실제 플레이 상태만 사용한다.
func _moral_perception_keys() -> Array[String]:
	var perception_stage := _story_moral_stage if _read_only_replay \
		else GameState.moral_stage()
	match perception_stage:
		-2:
			return ["deep_black", "black"]
		-1:
			return ["black"]
		1:
			return ["white"]
		2:
			return ["deep_white", "white"]
		_:
			return ["gray"]

func _moral_perception_text(raw_map: Variant, fallback: String) -> String:
	if not raw_map is Dictionary:
		return fallback
	var variants := raw_map as Dictionary
	for key in _moral_perception_keys():
		var candidate := str(variants.get(key, "")).strip_edges()
		if not candidate.is_empty():
			return candidate
	return fallback

func _story_panel_style(bg: Color, border: Color, radius: int, h_margin: int = 0, v_margin: int = 0, left_border: int = 0) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	if left_border > 0:
		st.border_width_left = left_border
	st.set_corner_radius_all(radius)
	st.content_margin_left = h_margin
	st.content_margin_right = h_margin
	st.content_margin_top = v_margin
	st.content_margin_bottom = v_margin
	return st

func _story_dim_color(has_cg: bool) -> Color:
	var black := clampf(-_story_moral_norm, 0.0, 1.0)
	var white := clampf(_story_moral_norm, 0.0, 1.0)
	# Text and choices already own local opaque surfaces. Keep the world readable;
	# moral collapse comes from damaged tone and focus, not a global black curtain.
	var alpha := (0.12 if not has_cg else 0.015)
	alpha += black * (0.13 if not has_cg else 0.055)
	alpha -= white * (0.10 if not has_cg else 0.01)
	var tone := Color("#050609").lerp(Color("#010202"), black)
	tone.a = clampf(alpha, 0.0, 0.40)
	return tone

func _story_visual_turn() -> int:
	return int(_gallery_replay_snapshot.get("turn", 1)) \
		if _read_only_replay else int(GameState.turn)

func _apply_story_surface_palette(has_cg: bool = false, immediate: bool = false) -> void:
	if _story_visual_override_active:
		_story_moral_norm = clampf(_story_visual_override_norm, -1.0, 1.0)
		_story_moral_stage = -2 if _story_moral_norm <= -0.6 else (-1 if _story_moral_norm < -0.2 else 0)
	elif _read_only_replay:
		_story_moral_norm = clampf(
			float(_gallery_replay_snapshot.get("moral_tint", 0.0)) / 100.0,
			-1.0, 1.0)
		_story_moral_stage = (
			2 if _story_moral_norm >= 0.6 else
			1 if _story_moral_norm >= 0.2 else
			-2 if _story_moral_norm <= -0.6 else
			-1 if _story_moral_norm <= -0.2 else 0)
	else:
		_story_moral_norm = clampf(GameState.moral_tint_norm(), -1.0, 1.0)
		_story_moral_stage = GameState.moral_stage()
	var palette := _story_palette()
	var black: float = float(palette["moral_black"])
	var white: float = float(palette["moral_white"])
	var panel_border: Color = palette["panel_border"]
	var hud_bg: Color = palette["hud_bg"]
	var text_col: Color = palette["text"]
	var dim_col: Color = palette["dim"]
	var focus_col: Color = palette["focus"]
	var line_col: Color = palette["line"]

	# The station photo is a paragraph background for save compatibility.
	# Grade the two faces and the scarf as a story illustration on this page.
	var illustration := has_cg or _event_background_id == REUNION.PRINT
	if is_instance_valid(_bg_dim):
		_bg_dim.color = Color("#111216") if (_full_w19_reunion \
			or _is_w53_network_scene() \
			or _is_w57_medication_scene() \
			or str(_current.get("id", "")) == W161_BODY_SIGNAL \
			or str(_current.get("id", "")) == W82_HYUNSU_BUS \
			or str(_current.get("id", "")) == W205_MINSEO_CALL \
			or str(_current.get("id", "")) == W117_JAEHYUK_COUNTER) \
			and _event_background_id.is_empty() else _story_dim_color(illustration)
	if _story_bg_material:
		# Reusable locations stay documentary. One-off CGs are the emotional
		# reward surface, so they keep color until Black-route damage earns its removal.
		# These illustrations already include the cast and their painted shadows.
		# Sampling twice deepens the shadows and changes the actors’ skin tones.
		var preset: Dictionary = STORY_PRESENCE.SCENES.data.get(_event_background_id, {})
		var authored_exposure: bool = (_event_cg_id.begins_with("cg_romance_wedding_daeun_") \
			or _event_cg_id in ["cg_romance_hometown_night_bus_daeun", "cg_jaehyuk_reveal", "cg_y5_three_in_room"] \
			or ImageRegistry.FAMILY_TABLE_CUTS.has(_current.get("cg", ""))) \
			if has_cg else bool(preset.get("authored_exposure", false))
		_story_bg_material.set_shader_parameter("use_authored_exposure", authored_exposure)
		var base_desaturation := 0.12 if illustration else 0.68
		var black_desaturation := 0.76 if illustration else 0.32
		var white_clearance := 0.08 if illustration else 0.38
		_story_bg_material.set_shader_parameter("desaturation", clampf(base_desaturation + black * black_desaturation - white * white_clearance, 0.04, 1.0))
		_story_bg_material.set_shader_parameter("brightness", clampf((1.04 if illustration else 1.06) - black * (0.04 if illustration else 0.10) + white * 0.06, 0.90, 1.16))
		_story_bg_material.set_shader_parameter("contrast", clampf((0.98 if illustration else 1.00) - black * 0.04 + white * 0.04, 0.90, 1.08))
		_story_bg_material.set_shader_parameter("mid_gamma", clampf((0.96 if illustration else 0.86) + black * (0.02 if illustration else -0.08) - white * 0.05, 0.72, 1.04))
		_story_bg_material.set_shader_parameter("tint_amount", clampf(black * 0.07 + white * 0.035, 0.0, 0.12))
		_story_bg_material.set_shader_parameter("tint_color", Color("#020303").lerp(Color("#f7fbff"), white))
		_story_bg_material.set_shader_parameter("grain_amount", clampf(0.012 + black * 0.038 - white * 0.009, 0.0, 0.075))
		_story_bg_material.set_shader_parameter("ink_bleed", clampf(0.035 + black * 0.165 - white * 0.025, 0.0, 0.24))
		_story_bg_material.set_shader_parameter("paper_fade", clampf(0.012 + white * 0.038, 0.0, 0.07))
		_story_bg_material.set_shader_parameter("edge_burn", clampf(0.045 + black * 0.180 - white * 0.035, 0.0, 0.25))
		_story_bg_material.set_shader_parameter("print_screen", clampf(0.006 + black * 0.034 - white * 0.004, 0.002, 0.052))
		_story_bg_material.set_shader_parameter("tone_quantize", clampf(0.008 + black * 0.112 - white * 0.006, 0.0, 0.14))
		_story_bg_material.set_shader_parameter("screen_scale", 620.0 + black * 80.0 - white * 40.0)
		_story_bg_material.set_shader_parameter("seed", float(_story_visual_turn() % 131) + absf(_story_moral_norm) * 19.0)
		if is_instance_valid(_conversation):
			_conversation.grade(_story_bg_material, black, white)
	if _story_surface_material and is_instance_valid(_story_surface_overlay):
		_story_surface_overlay.visible = black > 0.01 or white > 0.01
		_story_surface_material.set_shader_parameter("black_intensity", black)
		_story_surface_material.set_shader_parameter("white_intensity", white)
		_story_surface_material.set_shader_parameter("print_screen", clampf(black * 0.045 - white * 0.010, 0.0, 0.055))
		_story_surface_material.set_shader_parameter("seed", float(_story_visual_turn() % 97) + absf(_story_moral_norm) * 10.0)
	_apply_story_portrait_surface()
	if is_instance_valid(_text_panel):
		var band := StyleBoxFlat.new()
		band.bg_color = Color("#101319e8")
		_text_panel.add_theme_stylebox_override("panel", band)
	if is_instance_valid(_name_panel):
		_name_panel.add_theme_stylebox_override("panel", _story_panel_style(palette["choice_bg"], panel_border, 6, 18, 5, 3))
	if is_instance_valid(_hud_panel):
		var hud_style := _story_panel_style(hud_bg, line_col, 0)
		hud_style.border_width_top = 0
		hud_style.border_width_left = 0
		hud_style.border_width_right = 0
		hud_style.border_width_bottom = 1
		_hud_panel.add_theme_stylebox_override("panel", hud_style)
	if is_instance_valid(_text_rule):
		_text_rule.color = line_col
	if is_instance_valid(_title_lbl):
		_title_lbl.add_theme_color_override("font_color", dim_col)
		UIStyle.apply_ink_text_depth(_title_lbl, "display")
	if is_instance_valid(_body_lbl):
		_body_lbl.add_theme_color_override("default_color", text_col)
		UIStyle.clear_ink_text_depth(_body_lbl)
	if is_instance_valid(_continue_hint):
		_continue_hint.add_theme_color_override("font_color", dim_col.lerp(text_col, 0.60))
		UIStyle.clear_ink_text_depth(_continue_hint)
	if is_instance_valid(_name_tag):
		_name_tag.add_theme_color_override("font_color", focus_col)
		UIStyle.apply_ink_text_depth(_name_tag, "nameplate")
	if is_instance_valid(_hud_label):
		for line in [_hud_asset_caption, _hud_cash_caption]:
			line.add_theme_color_override("font_color", dim_col)
		_hud_assets.add_theme_color_override("font_color", focus_col)
		_hud_cash.add_theme_color_override("font_color", text_col)
		_hud_condition.add_theme_color_override("font_color", text_col)
		_hud_label.add_theme_color_override("font_color", dim_col)
		UIStyle.clear_ink_text_depth(_hud_label)

# The art has tight busts and full-length poses. Matte only the straight
# sleeve runs of tight busts, including embedded transparent gutters.
# Each pair is (inset from that side, first contact), in texture UV.
const SLEEVE_EDGES := {
	"main_character_cold_snap": Vector4(0.000, 0.854, 0.000, 0.815),
	"npc_boss": Vector4(0.040, 0.568, 0.042, 0.591),
	"npc_father_home": Vector4(0.0, 0.0, 0.000, 0.603),
	"npc_father_home_weak": Vector4(0.0, 0.0, 0.000, 0.687),
	"npc_father_home_y3": Vector4(0.0, 0.0, 0.000, 0.574),
	"npc_father_home_y5": Vector4(0.0, 0.0, 0.000, 0.624),
	"npc_father_past": Vector4(0.000, 0.801, 0.000, 0.596),
	"npc_father_weak": Vector4(0.042, 0.617, 0.042, 0.588),
	"npc_sangchul_normal_y3": Vector4(0.000, 0.683, 0.000, 0.579),
	"npc_sangchul_normal_y5": Vector4(0.000, 0.762, 0.000, 0.577),
	"npc_sangchul_serious": Vector4(0.042, 0.741, 0.042, 0.551),
	"npc_sangchul_serious_y3": Vector4(0.0, 0.0, 0.000, 0.559),
	"npc_sangchul_serious_y5": Vector4(0.000, 0.865, 0.000, 0.558),
}


func _apply_story_portrait_surface() -> void:
	if not is_instance_valid(_portrait):
		return
	var black := clampf(-_story_moral_norm, 0.0, 1.0)
	var white := clampf(_story_moral_norm, 0.0, 1.0)
	if _story_portrait_material:
		var edges := Vector4.ZERO
		if not _portrait_remote_inset and _portrait.texture:
			edges = SLEEVE_EDGES.get(_portrait.texture.resource_path.get_file().get_basename(), Vector4.ZERO)
		_story_portrait_material.set_shader_parameter("sleeve_edges", edges)
		_story_portrait_material.set_shader_parameter("use_authored_exposure", true)
		_story_portrait_material.set_shader_parameter("desaturation", clampf(0.22 + black * 0.62 - white * 0.18, 0.08, 0.96))
		_story_portrait_material.set_shader_parameter("brightness", clampf(0.90 - black * 0.08 + white * 0.06, 0.82, 1.0))
		_story_portrait_material.set_shader_parameter("contrast", clampf(0.98 + black * 0.06 + white * 0.06, 0.90, 1.16))
		_story_portrait_material.set_shader_parameter("mid_gamma", clampf(0.96 + black * 0.06 - white * 0.03, 0.88, 1.06))
		_story_portrait_material.set_shader_parameter("tint_amount", clampf(black * 0.14 + white * 0.025, 0.0, 0.16))
		_story_portrait_material.set_shader_parameter("tint_color", Color("#020303").lerp(Color("#f6fbff"), white))
		_story_portrait_material.set_shader_parameter("grain_amount", clampf(0.003 + black * 0.027 - white * 0.003, 0.0, 0.055))
		_story_portrait_material.set_shader_parameter("ink_bleed", clampf(0.008 + black * 0.132 - white * 0.006, 0.0, 0.18))
		_story_portrait_material.set_shader_parameter("paper_fade", clampf(white * 0.022, 0.0, 0.05))
		_story_portrait_material.set_shader_parameter("edge_burn", clampf(0.012 + black * 0.123 - white * 0.010, 0.0, 0.16))
		_story_portrait_material.set_shader_parameter("print_screen", clampf(0.003 + black * 0.017 - white * 0.002, 0.0, 0.025))
		_story_portrait_material.set_shader_parameter("tone_quantize", clampf(black * 0.045 - white * 0.010, 0.0, 0.075))
		_story_portrait_material.set_shader_parameter("screen_scale", 700.0 + black * 90.0)
		_story_portrait_material.set_shader_parameter("seed", float(_story_visual_turn() % 149) + absf(_story_moral_norm) * 23.0)
	# Black에서는 사람이 사라지는 게 아니라 시야의 주변부로 물러난다.
	# White에서는 얼굴이 조금 가까워진다. 텍스트/입력 영역은 움직이지 않는다.
	_portrait.modulate = Color(
		1.0 + white * 0.035 - black * 0.045,
		1.0 + white * 0.030 - black * 0.055,
		1.0 + white * 0.020 - black * 0.060,
		1.0 - black * 0.06
	)
	if is_instance_valid(_portrait_frame):
		var moral_shift := int(roundf(
			black * float(PORTRAIT_BLACK_PERIPHERY_SHIFT_X) +
			white * float(PORTRAIT_WHITE_CLOSENESS_SHIFT_X)
		))
		var choice_shift := _portrait_choice_shift() if _showing_choices else 0
		_portrait_frame.offset_left = _portrait_base_left() + moral_shift + choice_shift
		_portrait_frame.offset_right = _portrait_base_right() + moral_shift + choice_shift
		_portrait_frame.pivot_offset = _portrait_frame.size * 0.5
		var focus_scale := 1.0 - black * 0.030 + white * 0.010
		_portrait_frame.scale = Vector2.ONE * focus_scale

func _portrait_base_left() -> int:
	if _bust_width > 0:
		return _portrait_base_right() - _bust_width
	if _wide_prop:
		return _portrait_base_right() - UMBRELLA_WIDTH
	return REMOTE_PORTRAIT_OFFSET_LEFT if _portrait_remote_inset else PORTRAIT_OFFSET_LEFT

func _portrait_base_right() -> int:
	if _wide_prop or _bust_width > 0:
		return PORTRAIT_OFFSET_RIGHT - 18
	return REMOTE_PORTRAIT_OFFSET_RIGHT if _portrait_remote_inset else PORTRAIT_OFFSET_RIGHT

func _portrait_choice_shift() -> int:
	if _wide_prop or _bust_width > 0:
		return 12
	return REMOTE_PORTRAIT_CHOICE_SHIFT_X if _portrait_remote_inset else PORTRAIT_CHOICE_SHIFT_X

func _animate_story_text_panel() -> void:
	if not is_instance_valid(_text_panel):
		return
	if not is_inside_tree():
		return
	if _story_text_panel_tween and _story_text_panel_tween.is_running():
		_story_text_panel_tween.kill()
	_text_panel.modulate = Color(1, 1, 1, 0.0)
	_story_text_panel_tween = create_tween()
	if _story_scene_transition_active:
		_story_text_panel_tween.tween_interval(_story_scene_transition_duration * 0.72)
	_story_text_panel_tween.tween_property(
		_text_panel, "modulate:a", 1.0,
		0.28 if _story_scene_transition_active else 0.22
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_story_text_panel_tween.tween_callback(func(): _story_text_panel_tween = null)

func _pulse_story_moral_echo(_norm: float, _stage: int) -> void:
	if not is_inside_tree() or not is_instance_valid(_text_panel):
		return
	var black := clampf(-_story_moral_norm, 0.0, 1.0)
	var white := clampf(_story_moral_norm, 0.0, 1.0)
	var target := Color("#080909").lerp(Color("#f6fbff"), white)
	target.a = 1.0
	var base := _text_panel.modulate
	var strength := clampf(maxf(black, white), 0.10, 0.32)
	var tw := create_tween()
	tw.tween_property(_text_panel, "modulate", base.lerp(target, strength), 0.12)
	tw.tween_property(_text_panel, "modulate", Color(1, 1, 1, 1), 0.38)

func _pulse_story_choice_commit() -> void:
	if not is_inside_tree() or not is_instance_valid(_text_panel):
		return
	var tw := create_tween()
	tw.tween_property(_text_panel, "modulate", Color(1.07, 1.07, 1.07, 1.0), 0.08)
	tw.tween_property(_text_panel, "modulate", Color(1, 1, 1, 1), 0.20)

func _bind_story_tactile_button(button: Button, strength: float = 1.0) -> void:
	if not is_instance_valid(button) or button.has_meta("_story_tactile_bound"):
		return
	button.set_meta("_story_tactile_bound", true)
	var hover_scale := Vector2.ONE * (1.0 + 0.002 * strength)
	var press_scale := Vector2(1.0 - 0.002 * strength, 1.0 - 0.014 * strength)
	button.mouse_entered.connect(func():
		if not button.disabled:
			_story_tactile_button_to(button, hover_scale, 0.10, Tween.TRANS_QUAD)
	)
	button.focus_entered.connect(func():
		if not button.disabled:
			_story_tactile_button_to(button, hover_scale, 0.10, Tween.TRANS_QUAD)
	)
	button.button_down.connect(func():
		if not button.disabled:
			_story_tactile_button_to(button, press_scale, UIStyle.MATERIAL_PRESS_DURATION_SEC, Tween.TRANS_QUAD)
	)
	button.button_up.connect(func():
		if not button.disabled:
			_story_tactile_button_to(button, hover_scale if button.has_focus() else Vector2.ONE, 0.12, Tween.TRANS_BACK)
	)
	button.mouse_exited.connect(func():
		_story_tactile_button_to(button, Vector2.ONE, 0.12, Tween.TRANS_QUAD)
	)
	button.focus_exited.connect(func():
		_story_tactile_button_to(button, Vector2.ONE, 0.12, Tween.TRANS_QUAD)
	)

func _story_tactile_button_to(button: Button, target_scale: Vector2, duration: float, trans: int) -> void:
	if not is_instance_valid(button) or not is_inside_tree():
		return
	if _living_reduced_motion():
		button.scale = Vector2.ONE
		return
	button.pivot_offset = button.size * 0.5
	var old: Variant = button.get_meta("_story_tactile_tween") if button.has_meta("_story_tactile_tween") else null
	if old is Tween and (old as Tween).is_running():
		(old as Tween).kill()
	var tw := create_tween()
	tw.bind_node(button)
	tw.tween_property(button, "scale", target_scale, duration).set_trans(trans).set_ease(Tween.EASE_OUT)
	button.set_meta("_story_tactile_tween", tw)

# ── UI 구성 ───────────────────────────────────────────────────
func _build_ui():
	# 1. 배경 이미지 (이벤트별 전환)
	_w239_empty_chair_backing = ColorRect.new()
	_w239_empty_chair_backing.set_anchors_preset(Control.PRESET_FULL_RECT)
	_w239_empty_chair_backing.color = Color("#08090d")
	_w239_empty_chair_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_w239_empty_chair_backing.visible = false
	add_child(_w239_empty_chair_backing)

	_bg_img = TextureRect.new()
	_bg_img.resized.connect(DOOR_VIEW.FRAME.reframe.bind(_bg_img))
	_bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_story_presence = STORY_PRESENCE.new()
	_story_presence.name = "StoryPresence"
	_bg_img.add_child(_story_presence)
	var bg_grade_shader = load("res://assets/shaders/background_grade.gdshader")
	if bg_grade_shader:
		_story_bg_material = ShaderMaterial.new()
		_story_bg_material.shader = bg_grade_shader
		_story_bg_material.set_shader_parameter("desaturation", 0.68)
		_story_bg_material.set_shader_parameter("brightness", 1.06)
		_story_bg_material.set_shader_parameter("contrast", 1.00)
		_story_bg_material.set_shader_parameter("mid_gamma", 0.86)
		_story_bg_material.set_shader_parameter("tint_color", Color("#020303"))
		_story_bg_material.set_shader_parameter("tint_amount", 0.0)
		_story_bg_material.set_shader_parameter("grain_amount", 0.012)
		_story_bg_material.set_shader_parameter("ink_bleed", 0.035)
		_story_bg_material.set_shader_parameter("paper_fade", 0.012)
		_story_bg_material.set_shader_parameter("edge_burn", 0.045)
		_story_bg_material.set_shader_parameter("print_screen", 0.006)
		_story_bg_material.set_shader_parameter("tone_quantize", 0.008)
		_story_bg_material.set_shader_parameter("screen_scale", 620.0)
		_story_bg_material.set_shader_parameter("blur_px", 0.0)
		_story_bg_material.set_shader_parameter("seed", 0.0)
		_bg_img.material = _story_bg_material
	_bg_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_img)


	# 2. 어두운 오버레이 (텍스트 가독성)
	_bg_dim = ColorRect.new()
	_bg_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_dim.color = Color(0.04, 0.04, 0.07, 0.16)
	_bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_dim)

	# 3. MORAL_TINT 표면 필름 — 배경만 먼저 통과시켜 UI 가독성을 보존한다.
	_story_surface_overlay = ColorRect.new()
	_story_surface_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_surface_overlay.color = Color(1, 1, 1, 1)
	_story_surface_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_surface_overlay.visible = false
	var surface_shader = load("res://assets/shaders/moral_surface.gdshader")
	if surface_shader:
		_story_surface_material = ShaderMaterial.new()
		_story_surface_material.shader = surface_shader
		_story_surface_material.set_shader_parameter("black_intensity", 0.0)
		_story_surface_material.set_shader_parameter("white_intensity", 0.0)
		_story_surface_material.set_shader_parameter("print_screen", 0.0)
		_story_surface_material.set_shader_parameter("seed", 0.0)
		_story_surface_overlay.material = _story_surface_material
	add_child(_story_surface_overlay)

	# 4. 장면 공기 — 배경 필름 위, 입력·초상·텍스트 아래에서만 움직인다.
	_living_scene = LivingSceneLayer.new()
	_living_scene.name = "LivingScene"
	_living_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_living_scene)
	_shuttle_window = Control.new()
	_shuttle_window.name = "ShuttleWindow"
	_shuttle_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shuttle_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shuttle_window.hide()
	_shuttle_window.draw.connect(_draw_shuttle_window)
	add_child(_shuttle_window)
	_build_story_scene_transition_snapshots()

	# 5. 클릭 받는 전체 버튼 (타이핑 스킵/다음)
	var click_catcher = Button.new()
	click_catcher.flat = true
	click_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	click_catcher.focus_mode = Control.FOCUS_NONE
	click_catcher.pressed.connect(_on_advance)
	add_child(click_catcher)

	# 6. 인물 초상화 — 우측 하단, 배경 위에 직접 표시.
	_portrait_frame = PanelContainer.new()
	_portrait_frame.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_portrait_frame.offset_left = PORTRAIT_OFFSET_LEFT
	_portrait_frame.offset_right = PORTRAIT_OFFSET_RIGHT
	_portrait_frame.offset_top = PORTRAIT_OFFSET_TOP
	_portrait_frame.offset_bottom = PORTRAIT_OFFSET_BOTTOM
	_portrait_frame.clip_contents = true
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.modulate = Color(1, 1, 1, 0)
	_portrait_frame.visible = false
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0, 0, 0, 0)      # 배경 없음
	frame_style.set_border_width_all(0)             # 테두리 없음
	frame_style.shadow_size = 0                     # 그림자 없음
	frame_style.set_corner_radius_all(0)
	frame_style.set_content_margin_all(0)
	_portrait_frame.add_theme_stylebox_override("panel", frame_style)
	_ensemble = StoryEnsemble.new()
	add_child(_ensemble)
	add_child(_portrait_frame)
	_conversation = StoryConversationShot.new()
	add_child(_conversation)
	add_child(_object_insert)

	_portrait = TextureRect.new()
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bg_grade_shader:
		_story_portrait_material = ShaderMaterial.new()
		_story_portrait_material.shader = bg_grade_shader
		_story_portrait_material.set_shader_parameter("desaturation", 0.30)
		_story_portrait_material.set_shader_parameter("brightness", 1.02)
		_story_portrait_material.set_shader_parameter("contrast", 0.98)
		_story_portrait_material.set_shader_parameter("mid_gamma", 0.96)
		_story_portrait_material.set_shader_parameter("tint_color", Color("#020303"))
		_story_portrait_material.set_shader_parameter("tint_amount", 0.0)
		_story_portrait_material.set_shader_parameter("grain_amount", 0.003)
		_story_portrait_material.set_shader_parameter("ink_bleed", 0.008)
		_story_portrait_material.set_shader_parameter("paper_fade", 0.0)
		_story_portrait_material.set_shader_parameter("edge_burn", 0.012)
		_story_portrait_material.set_shader_parameter("print_screen", 0.003)
		_story_portrait_material.set_shader_parameter("tone_quantize", 0.0)
		_story_portrait_material.set_shader_parameter("screen_scale", 700.0)
		_story_portrait_material.set_shader_parameter("blur_px", 0.0)
		_story_portrait_material.set_shader_parameter("seed", 0.0)
		_portrait.material = _story_portrait_material
	_portrait_frame.add_child(_portrait)

	# Covers only the scene art, not the narration, focus, or settings.
	_wedding_lights_out = ColorRect.new()
	_wedding_lights_out.name = "WeddingLightsOut"
	_wedding_lights_out.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wedding_lights_out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wedding_lights_out.color = Color("#08090d")
	_wedding_lights_out.hide()
	add_child(_wedding_lights_out)

	# 원격 대화는 배경 속 실제 동석자로 오독되지 않도록 별도 통신 표면을 쓴다.
	_communication_badge = PanelContainer.new()
	_communication_badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_communication_badge.offset_left = -360
	_communication_badge.offset_right = -52
	_communication_badge.offset_top = -716
	_communication_badge.offset_bottom = -676
	_communication_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_communication_badge.visible = false
	var communication_style := StyleBoxFlat.new()
	communication_style.bg_color = Color("#090c11", 0.94)
	communication_style.border_color = Color("#718198", 0.86)
	communication_style.set_border_width_all(1)
	communication_style.border_width_left = 3
	communication_style.set_corner_radius_all(6)
	communication_style.content_margin_left = 14
	communication_style.content_margin_right = 14
	communication_style.content_margin_top = 7
	communication_style.content_margin_bottom = 7
	_communication_badge.add_theme_stylebox_override("panel", communication_style)
	add_child(_communication_badge)

	_communication_label = Label.new()
	_communication_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_communication_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_register_story_font(_communication_label, "font_size", 12)
	_communication_label.add_theme_color_override("font_color", Color("#c4cfde"))
	_apply_font(_communication_label, true)
	_communication_badge.add_child(_communication_label)
	_build_story_handset()

	# 6. 이름표 — 텍스트 박스(상단 -250) 위에 완전히 올림
	var name_panel = PanelContainer.new()
	name_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	name_panel.offset_left = 64
	name_panel.offset_top = -294
	name_panel.offset_bottom = -256
	name_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_style = StyleBoxFlat.new()
	name_style.bg_color = Color("#121318", 0.96)
	name_style.border_color = Color("#343841")
	name_style.set_border_width_all(1)
	name_style.border_width_left = 3
	name_style.set_corner_radius_all(6)
	name_style.content_margin_left = 18
	name_style.content_margin_right = 18
	name_style.content_margin_top = 5
	name_style.content_margin_bottom = 5
	name_panel.add_theme_stylebox_override("panel", name_style)
	add_child(name_panel)
	_name_tag = UIStyle.make_label("", 18, "#e6e8ec", true)
	_name_tag.clip_text = false
	_register_story_font(_name_tag, "font_size", 18)
	_apply_font(_name_tag, true)
	name_panel.add_child(_name_tag)
	_name_panel = name_panel
	name_panel.visible = false

	# 7. 하단 텍스트 박스 — 고정 높이 (타이핑해도 흔들리지 않음)
	# PanelContainer(자식 크기 추종) 대신 고정 Panel + 절대 배치 사용.
	var text_panel = Panel.new()
	text_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	text_panel.offset_left = 50
	text_panel.offset_right = -50
	text_panel.offset_top = -250
	text_panel.offset_bottom = -40
	text_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color("#0d0d10", 0.92)
	panel_style.border_color = Color("#30343a")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	text_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(text_panel)
	_text_panel = text_panel  # 챕터 카드 시 숨기기 위해 참조 보관

	_text_rule = ColorRect.new()
	_text_rule.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_text_rule.offset_left = 36
	_text_rule.offset_right = -36
	_text_rule.offset_top = 39
	_text_rule.offset_bottom = 40
	_text_rule.color = Color("#30343a", 0.75)
	_text_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_panel.add_child(_text_rule)

	# 제목 (이벤트 타이틀, 작게) — 박스 좌상단 고정
	_title_lbl = Label.new()
	_title_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_lbl.offset_left = 36
	_title_lbl.offset_top = 18
	_title_lbl.offset_right = -36
	_register_story_font(_title_lbl, "font_size", 13)
	_title_lbl.add_theme_color_override("font_color", Color(C_DIM))
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_title_lbl)
	text_panel.add_child(_title_lbl)

	_cash_slip = STORY_CASH_SLIP.new()
	text_panel.add_child(_cash_slip)
	# A clipped, wrapping Label reports a one-pixel minimum in a VBox.
	# Let the translated receipt caption reserve its own one or two lines.
	_cash_slip.action.clip_text = false
	_register_story_font(_cash_slip.action, "font_size", 16)
	_register_story_font(_cash_slip.amount, "font_size", 27)
	_apply_font(_cash_slip.action)
	_apply_font(_cash_slip.amount, true)

	# 본문 (타이핑) — 박스 안 고정 영역. fit_content 끔 → 높이 불변.
	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = true
	_body_lbl.fit_content = false
	_body_lbl.scroll_active = false
	_body_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body_lbl.offset_left = 36
	_body_lbl.offset_top = 44
	_body_lbl.offset_right = -36
	_body_lbl.offset_bottom = -34
	_register_story_font(_body_lbl, "normal_font_size", 20)
	_body_lbl.add_theme_color_override("default_color", Color(C_NARRATION))
	if _font:
		_body_lbl.add_theme_font_override("normal_font", _font)
	_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_panel.add_child(_body_lbl)

	# 계속 힌트 — 박스 우하단 고정
	_continue_hint = Label.new()
	_continue_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_continue_hint.offset_left = -620
	_continue_hint.offset_top = -33
	_continue_hint.offset_right = -16
	_continue_hint.offset_bottom = -8
	_continue_hint.text = _advance_legend()
	_register_story_font(_continue_hint, "font_size", 16)
	_continue_hint.add_theme_color_override("font_color", Color("#dce3eb"))
	_continue_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_continue_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(_continue_hint)
	_continue_hint.visible = false
	text_panel.add_child(_continue_hint)

	# VN 본문 자동 재생. 선택지와 챕터 카드는 자동으로 확정하지 않는다.
	_auto_button = Button.new()
	_auto_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_auto_button.offset_left = 34
	_auto_button.offset_top = -34
	_auto_button.offset_right = 174
	_auto_button.offset_bottom = -7
	_auto_button.focus_mode = Control.FOCUS_NONE
	_register_story_font(_auto_button, "font_size", 14)
	_auto_button.add_theme_color_override("font_color", Color("#6f7886"))
	_auto_button.add_theme_color_override("font_hover_color", Color("#dce3eb"))
	var auto_normal := StyleBoxFlat.new()
	auto_normal.bg_color = Color("#0a0c10", 0.72)
	auto_normal.border_color = Color("#343a43", 0.78)
	auto_normal.set_border_width_all(1)
	auto_normal.set_corner_radius_all(2)
	var auto_hover := auto_normal.duplicate()
	auto_hover.bg_color = Color("#171b21", 0.92)
	auto_hover.border_color = Color("#788390")
	_auto_button.add_theme_stylebox_override("normal", auto_normal)
	_auto_button.add_theme_stylebox_override("hover", auto_hover)
	_auto_button.add_theme_stylebox_override("pressed", auto_hover)
	if _font_bold:
		_auto_button.add_theme_font_override("font", _font_bold)
	_auto_button.pressed.connect(func(): _set_auto_mode(not _auto_mode))
	text_panel.add_child(_auto_button)
	_refresh_auto_button()

	# 8. 선택지 도크 — 읽던 대화창을 접고 같은 하단 안전영역을 사용한다.
	# 배경과 인물을 동시에 가리는 두 겹 UI를 만들지 않는다.
	_choice_box = VBoxContainer.new()
	_choice_box.anchor_left = 0.08
	_choice_box.anchor_right = 0.74
	_choice_box.anchor_top = 1.0
	_choice_box.anchor_bottom = 1.0
	_choice_box.offset_left = 0
	_choice_box.offset_right = 0
	_choice_box.offset_top = -388
	_choice_box.offset_bottom = -48
	_choice_box.add_theme_constant_override("separation", 10)
	_choice_box.alignment = BoxContainer.ALIGNMENT_END
	_choice_box.visible = false
	add_child(_choice_box)

	# 9. 토스트 레이어 (스탯/관계 변화 노출) — 우측 상단 (HUD 아래로)
	_toast_layer = VBoxContainer.new()
	_toast_layer.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_layer.offset_left = -340
	_toast_layer.offset_top = 58
	_toast_layer.offset_right = -24
	_toast_layer.add_theme_constant_override("separation", 6)
	_toast_layer.alignment = BoxContainer.ALIGNMENT_END
	_toast_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_layer)

	# Numeric values stay available for compatibility. Story pages never open the ledger.
	var hud_panel = Panel.new()
	_hud_panel = hud_panel
	hud_panel.hide()
	hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_panel.offset_top = 0
	hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hud_style = StyleBoxFlat.new()
	hud_style.bg_color = Color("#0b0c10", 0.86)
	hud_style.border_color = Color("#2e3239")
	hud_style.border_width_bottom = 1
	hud_panel.add_theme_stylebox_override("panel", hud_style)
	add_child(hud_panel)
	_hud_metrics = HBoxContainer.new()
	_hud_metrics.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_metrics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_panel.add_child(_hud_metrics)
	var wealth := _hud_column()
	_hud_asset_caption = _hud_line(wealth, 13)
	_hud_assets = _hud_line(wealth, 24, true)
	var wallet := _hud_column()
	_hud_cash_caption = _hud_line(wallet, 13)
	_hud_cash = _hud_line(wallet, 18, true)
	var condition := _hud_column()
	_hud_condition = _hud_line(condition, 15)
	_hud_label = _hud_line(condition, 14)
	_hud_label.clip_text = true
	_hud_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_build_dialogue_log_button()
	_build_story_audio_settings_button()
	if FULL_STORY_FLOW.is_full_run() and not _read_only_replay:
		_bank_button = _audio_settings_button.duplicate(0) as Button
		_bank_button.name = "PassbookButton"
		_bank_button.tooltip_text = ""
		_bank_button.hide()
		_bank_button.pressed.connect(_open_bank)
		add_child(_bank_button)
		_activities_button = _audio_settings_button.duplicate(0) as Button
		_activities_button.name = "ActivitiesButton"
		_activities_button.tooltip_text = ""
		_refresh_activities_label()
		_activities_button.pressed.connect(_open_free_activities)
		add_child(_activities_button)
	resized.connect(_on_story_header_resized)
	_dialogue_log_button.minimum_size_changed.connect(_layout_story_header)
	_audio_settings_button.minimum_size_changed.connect(_layout_story_header)
	_layout_story_header()
	_apply_story_surface_palette(false, true)
	_build_story_ink_transition_layer()

func _hud_column() -> VBoxContainer:
	if _hud_metrics.get_child_count() > 0:
		var rule := VSeparator.new()
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud_metrics.add_child(rule)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_metrics.add_child(column)
	return column

func _hud_line(column: VBoxContainer, font_size: int, bold: bool = false) -> Label:
	var line := Label.new()
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_register_story_font(line, "font_size", font_size)
	_apply_font(line, bold)
	column.add_child(line)
	return line

func _on_story_header_resized() -> void:
	_layout_story_header()
	_refresh_hud()
	_apply_w239_empty_chair_framing(_w239_empty_chair_stage())

func _layout_story_header() -> void:
	if not is_inside_tree() or not is_instance_valid(_audio_settings_button):
		return
	# Use the logical canvas, not window pixels: canvas_items stretch can scale
	# the 800px-high composition and expand its width independently of output.
	var viewport_size := get_viewport_rect().size
	var safe_x := ceilf(viewport_size.x * 0.025)
	var safe_y := ceilf(viewport_size.y * 0.025)
	var settings_width := maxf(94.0, _audio_settings_button.get_combined_minimum_size().x)
	var log_width := maxf(162.0, _dialogue_log_button.get_combined_minimum_size().x)
	var header_height := maxf(_hud_metrics.get_combined_minimum_size().y, maxf(
		_audio_settings_button.get_combined_minimum_size().y,
		_dialogue_log_button.get_combined_minimum_size().y))
	_audio_settings_button.offset_left = -safe_x - settings_width
	_audio_settings_button.offset_right = -safe_x
	_dialogue_log_button.offset_right = -safe_x - settings_width - 8.0
	_dialogue_log_button.offset_left = _dialogue_log_button.offset_right - log_width
	for button in [_dialogue_log_button, _audio_settings_button]:
		button.offset_top = safe_y
		button.offset_bottom = safe_y + header_height
	var left_edge := _dialogue_log_button.offset_left
	if is_instance_valid(_activities_button) and _activities_button.visible:
		_activities_button.offset_right = left_edge - 8
		_activities_button.offset_left = _activities_button.offset_right - _activities_button.get_combined_minimum_size().x
		_activities_button.offset_top = safe_y
		_activities_button.offset_bottom = safe_y + header_height
		left_edge = _activities_button.offset_left
	if is_instance_valid(_bank_button) and _bank_button.visible:
		_bank_button.offset_right = left_edge - 8.0
		_bank_button.offset_left = _bank_button.offset_right - _bank_button.get_combined_minimum_size().x
		_bank_button.offset_top = safe_y
		_bank_button.offset_bottom = safe_y + header_height
		left_edge = _bank_button.offset_left
	# The legacy-only badge still docks at x18..118; keep its HUD reservation.
	_hud_metrics.offset_left = maxf(safe_x, 128.0) \
		if BUILD_FLAVOR.is_core_loop_v2_playtest_build() else safe_x
	_hud_metrics.offset_right = left_edge - 14.0
	_hud_metrics.offset_top = safe_y
	_hud_metrics.offset_bottom = -4.0
	_hud_metrics.add_theme_constant_override("separation", 10 if viewport_size.x < 1100 else 18)
	_hud_panel.offset_bottom = safe_y + header_height + 4.0
	_toast_layer.offset_top = _hud_panel.offset_bottom + 10.0

func _build_dialogue_log_button() -> void:
	_dialogue_log_button = Button.new()
	_dialogue_log_button.name = "DialogueLogButton"
	_dialogue_log_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dialogue_log_button.focus_mode = Control.FOCUS_NONE
	_dialogue_log_button.z_index = 74
	_register_story_font(_dialogue_log_button, "font_size", 14)
	_dialogue_log_button.add_theme_color_override("font_color", Color("#b8c0cc"))
	_dialogue_log_button.add_theme_color_override("font_hover_color", Color("#f1f4f8"))
	if _font_bold:
		_dialogue_log_button.add_theme_font_override("font", _font_bold)
	var normal := _story_panel_style(
		Color("#0a0c10", 0.82), Color("#343a43", 0.88), 4, 12, 4)
	var hover := normal.duplicate()
	hover.bg_color = Color("#171b21", 0.96)
	hover.border_color = Color("#8a949f")
	_dialogue_log_button.add_theme_stylebox_override("normal", normal)
	_dialogue_log_button.add_theme_stylebox_override("hover", hover)
	_dialogue_log_button.add_theme_stylebox_override("pressed", hover)
	_dialogue_log_button.pressed.connect(_open_dialogue_log)
	add_child(_dialogue_log_button)
	_refresh_dialogue_log_button(true)

func _appointment_in_progress() -> bool:
	var id := str(_current.get("id", ""))
	if id == YEAR_ONE_CONTINUITY.DAEUN_REGULAR:
		return true
	if _at_departure_gate() or id in [LATER_OUTINGS.Y5.GUKBAP, LATER_OUTINGS.Y5.TRAY]:
		return true
	if id == YEAR_FIVE.APPLY:
		return not _left_filing_counter()
	if YEAR_FOUR.held_at_scene(id, _pending_after_result, _pending_result_choice_index, _story_source_paragraph_index(_para_index)):
		return true
	if _current.has("deadline"):
		return _event_background_id in preload("res://systems/DeadlineStage.gd").APPOINTMENT_BACKGROUNDS
	if id == M27_JAEHYUK_PITCH:
		return not _is_m27_pitch_home_result()
	if id in YEAR_THREE.CAFE_CONVERSATION:
		return not _is_w132_stair_result() and not YEAR_THREE.left_cafe(id, _pending_after_result, _pending_result_choice_index, _story_source_paragraph_index(_para_index))
	return _current.get("id") in [W96_FATHER_VISIT, YEAR_TWO.DINNER] or (_current.get("id") == DECISION_PHONE.TABLE and not DECISION_PHONE.overlapping_evening().is_empty())


func _left_filing_counter() -> bool:
	return _current.get("id") == YEAR_FIVE.APPLY and _pending_after_result and not _paragraphs.is_empty() \
		and _story_source_paragraph_index(_para_index) == _story_source_paragraph_index(_paragraphs.size() - 1)


const LATER_OUTINGS := preload("res://systems/LaterOutings.gd")

func _available_outing() -> String:
	if _read_only_replay or not FULL_STORY_FLOW.is_full_run():
		return ""
	var free_evening: bool = str(_current.get("background", "")) in YEAR_ONE_CONTINUITY.FREE_EVENING_BACKGROUNDS or _current.get("id") in YEAR_ONE_CONTINUITY.FREE_EVENING_EVENTS
	var finished := _pending_after_result and not _paragraphs.is_empty() and _para_index >= _paragraphs.size() - 1
	var local: String = LATER_OUTINGS.available(str(_current.get("id", "")), _showing_choices and not _pending_after_result, finished, _pending_result_choice_index, free_evening)
	if not local.is_empty():
		return local
	if _appointment_in_progress():
		return ""
	return YEAR_ONE_CONTINUITY.outing_for(str(_current.get("id", "")), free_evening, finished and _pending_follow_up.is_empty())


func _refresh_activities_label() -> void:
	if is_instance_valid(_activities_button):
		var outing := _available_outing()
		_activities_button.visible = not outing.is_empty()
		var title := FREE_ACTIVITIES.menu_title(outing, false, true) if not outing.is_empty() else ""
		_activities_button.text = ControllerHints.legend("%s  [%s]" % [title, ControllerHints.shoulder_r()])
		_layout_story_header()


func _open_free_activities() -> void:
	var outing := _available_outing()
	if _appointment_in_progress() and not LATER_OUTINGS.STEPS.has(outing):
		return
	if outing.is_empty():
		return
	if not FULL_STORY_FLOW.is_full_run() or not FULL_STORY_FLOW.valid_session() or _read_only_replay or GameState.is_game_over \
			or is_instance_valid(_activities) or is_instance_valid(_interaction_beat) \
			or is_instance_valid(_audio_settings_popup) or is_instance_valid(_dialogue_log_popup) \
			or not can_manual_save_story() or get_tree().paused:
		return
	_activity_previous_focus = get_viewport().gui_get_focus_owner()
	_pause_story_countdown_for_settings()
	_reset_advance_hold()
	_activities = FREE_ACTIVITIES.new()
	_activities.outing = outing
	_activities.scene_place = _event_background_id if not _event_background_id.is_empty() else _opening_background_id()
	_activities.local_only = true
	var scene_id := str(_current.get("id", ""))
	if not _current.has("locker_step") and DECISION_PHONE.shift_at_dawn(scene_id, _pending_result_choice_index, _pending_after_result) and _story_source_paragraph_index(_para_index) == 0:
		_activities.shift_source = scene_id
	_activities.visit_finished.connect(_save_free_visit)
	_activities.returned.connect(_return_from_free_activities)
	add_child(_activities)


func _save_free_visit() -> void:
	var context := build_save_resume_context()
	_activities.save_warning.visible = context.is_empty() or not SaveManager.autosave(context)


func _return_from_free_activities() -> void:
	_activities = null
	if _at_departure_gate():
		_current_presentation = _initial_story_presentation(_current)
		_show_portrait("jiyeon_normal")
		_event_background_id = _opening_background_id()
		_bg_img.texture = ImageRegistry.load_texture(ImageRegistry.get_background(_event_background_id))
		if _showing_choices:
			_body_lbl.text = LATER_OUTINGS.page("ticket")
	_resume_story_countdown_after_settings()
	_refresh_hud()
	if _showing_choices and _current.get("id") in PORTFOLIO_HABITS and is_instance_valid(_decision_phone):
		_present_decision_phone()
	if _showing_choices and (_current.get("id") in [YEAR_TWO.LOSS, YEAR_FIVE.WEDDING, YEAR_FIVE.OFFER] or _current.get("id") in YEAR_FOUR.BOTTOM or (_current.get("id") == DECISION_PHONE.TABLE and DECISION_PHONE.missed_table())):
		for old in _choice_box.get_children():
			_choice_box.remove_child(old)
			old.queue_free()
		_show_choices()
		_activity_previous_focus = null
	if is_instance_valid(_activity_previous_focus) and _activity_previous_focus.is_visible_in_tree():
		_activity_previous_focus.call_deferred("grab_focus")
	_activity_previous_focus = null


func _advance_legend() -> String:
	if ControllerHints.is_pad_active():
		return ControllerHints.legend(_tr("[%s] 진행", "[%s] Advance") % ControllerHints.south())
	return ControllerHints.desktop_caption(_tr("▼  Enter 또는 클릭", "▼  Enter or click"))


func _refresh_story_input_hints() -> void:
	if is_instance_valid(_chapter_overlay):
		var hint := _chapter_overlay.find_child("ChapterHint", true, false) as Label
		if is_instance_valid(hint):
			hint.text = _advance_legend()
	_refresh_bank_label()
	_refresh_activities_label()
	_refresh_continue_hint_text()
	_refresh_auto_button()
	_refresh_dialogue_log_button()
	if is_instance_valid(_audio_settings_button):
		_refresh_settings_shortcut()

func _refresh_settings_shortcut() -> void:
	_audio_settings_button.text = _tr("설정", "Settings")
	_audio_settings_button.text += "  " + ControllerHints.start_btn()
	_audio_settings_button.tooltip_text = LocaleManager.ui_format(
		"장면 설정 (%s)", "Scene settings (%s)",
		ControllerHints.start_btn(), ControllerHints.start_btn())

func _play_story_control(action: String, gain: float) -> void:
	AudioManager.play("ink_close" if action == "close" else "ink_confirm", gain)



func _build_story_audio_settings_button() -> void:
	_audio_settings_button = Button.new()
	_audio_settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_refresh_settings_shortcut()
	_audio_settings_button.focus_mode = Control.FOCUS_NONE
	_audio_settings_button.z_index = 74
	_register_story_font(_audio_settings_button, "font_size", 14)
	_audio_settings_button.add_theme_color_override("font_color", Color("#b8c0cc"))
	_audio_settings_button.add_theme_color_override("font_hover_color", Color("#f1f4f8"))
	if _font_bold:
		_audio_settings_button.add_theme_font_override("font", _font_bold)
	var normal := _story_panel_style(Color("#0a0c10", 0.82), Color("#343a43", 0.88), 4, 12, 4)
	var hover := normal.duplicate()
	hover.bg_color = Color("#171b21", 0.96)
	hover.border_color = Color("#8a949f")
	_audio_settings_button.add_theme_stylebox_override("normal", normal)
	_audio_settings_button.add_theme_stylebox_override("hover", hover)
	_audio_settings_button.add_theme_stylebox_override("pressed", hover)
	_audio_settings_button.pressed.connect(_open_audio_settings)
	add_child(_audio_settings_button)

# A modal owns both GUI navigation and story callbacks. Setting this on the
# scene root also covers controls the story rebuilds while a modal is open.
func _contain_story_popup(overlay: Control) -> void:
	overlay.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_ENABLED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED

func _story_popup_open() -> bool:
	return is_instance_valid(_audio_settings_popup) or is_instance_valid(_dialogue_log_popup)

func _open_audio_settings() -> void:
	if is_instance_valid(_audio_settings_popup) \
			or is_instance_valid(_dialogue_log_popup):
		return
	_audio_settings_previous_focus = get_viewport().gui_get_focus_owner()
	_pause_story_countdown_for_settings()
	_create_story_settings_popup("text:%s" % _story_text_size, true)

func _create_story_settings_popup(focus_key: String, play_open_sound: bool) -> void:
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.66)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 120
	add_child(overlay)
	_audio_settings_popup = overlay
	_contain_story_popup(overlay)
	overlay.tree_exited.connect(func():
		if _audio_settings_popup == overlay:
			_audio_settings_popup = null)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -285
	panel.offset_bottom = 285
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var palette := _story_palette()
	panel.add_theme_stylebox_override("panel", _story_panel_style(
		palette["panel_bg"], palette["panel_border"], 7, 30, 16, 3))
	overlay.add_child(panel)
	overlay.set_meta("story_settings_surface", "settings")

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	var title := Label.new()
	title.text = _tr("장면 설정", "Scene Settings")
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", palette["focus"])
	if _font_bold:
		title.add_theme_font_override("font", _font_bold)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var guide := Button.new()
	guide.text = _tr("도움말", "How to Play")
	guide.custom_minimum_size = Vector2(100, 36)
	guide.name = "PlayerGuide"
	guide.pressed.connect(func(): TutorialOverlay.force_show("story_guide", overlay))
	heading.add_child(guide)

	var separator := HSeparator.new()
	separator.modulate = palette["line"]
	column.add_child(separator)
	_story_text_size_buttons = _add_story_segmented_row(
		column,
		_tr("글자 크기", "Text Size"),
		[
			{"key": "small", "label": _tr("작게", "Small")},
			{"key": "standard", "label": _tr("기본", "Default")},
			{"key": "large", "label": _tr("크게", "Large")},
		],
		_story_text_size,
		func(level: String): _set_story_text_size(level))
	_story_text_speed_buttons = _add_story_segmented_row(
		column,
		_tr("출력 속도", "Text Speed"),
		[
			{"key": "slow", "label": _tr("느리게", "Slow")},
			{"key": "standard", "label": _tr("보통", "Normal")},
			{"key": "fast", "label": _tr("빠르게", "Fast")},
		],
		_story_text_speed,
		func(level: String): _set_story_text_speed(level))
	_story_language_buttons = _add_story_segmented_row(
		column,
		_tr("언어", "Language"),
		_story_language_options(),
		LocaleManager.language,
		func(lang: String): _set_story_language(lang))
	_audio_bgm_slider = _add_story_volume_row(
		column, _tr("음악 / 환경음", "Music / Ambience"), AudioManager.bgm_volume,
		func(value: float): AudioManager.set_bgm_volume(value))
	_audio_sfx_slider = _add_story_volume_row(
		column, _tr("효과음", "Sound Effects"), AudioManager.master_volume,
		func(value: float): AudioManager.set_sfx_volume(value))
	_audio_vibration_toggle = _add_story_toggle_row(
		column,
		_tr("컨트롤러 진동", "Controller Vibration"),
		_tr("의미 있는 선택·위기·결과의 촉각만 사용", "Only meaningful choices, danger, and results use haptics"),
		AudioManager.vibration_enabled(),
		func(on: bool):
			AudioManager.set_vibration_enabled(on)
			_sync_story_vibration_controls(),
		"vibration_control")
	_audio_vibration_slider = _add_story_volume_row(
		column, _tr("진동 강도", "Vibration Strength"), AudioManager.vibration_intensity(),
		func(value: float): AudioManager.set_vibration_intensity(value),
		"vibration_intensity_control")
	_audio_vibration_slider.step = 0.10
	_audio_reduce_motion_toggle = _add_story_toggle_row(
		column,
		_tr("동작 감소", "Reduce Motion"),
		_tr("카메라·초상·날씨 움직임 최소화", "Minimize camera, portrait, and weather motion"),
		bool(SaveManager.get_setting("reduce_motion", false)),
		func(on: bool):
			SaveManager.set_setting("reduce_motion", on)
			_configure_living_scene(),
		"reduce_motion_control")

	_simplify_toggle = _add_story_toggle_row(
		column,
		_hands_on_text("hands_on.simplify.label"),
		_hands_on_text("hands_on.simplify.hint"),
		bool(SaveManager.get_setting("simplify_hands_on", false)),
		func(on: bool): SaveManager.set_setting("simplify_hands_on", on),
		"simplify_hands_on_control")

	var save_load_button := Button.new()
	save_load_button.text = _tr("저장 / 불러오기  ›", "Save / Load  ›")
	save_load_button.custom_minimum_size = Vector2(0, 36)
	save_load_button.focus_mode = Control.FOCUS_ALL
	save_load_button.add_theme_font_size_override("font_size", 16)
	if _font_bold:
		save_load_button.add_theme_font_override("font", _font_bold)
	var save_normal := _story_panel_style(
		palette["choice_bg"], palette["panel_border"], 5, 16, 8)
	var save_focus := save_normal.duplicate()
	save_focus.bg_color = palette["choice_hover"]
	save_focus.border_color = palette["focus"]
	save_focus.set_border_width_all(2)
	save_load_button.add_theme_stylebox_override("normal", save_normal)
	save_load_button.add_theme_stylebox_override("hover", save_focus)
	save_load_button.add_theme_stylebox_override("focus", save_focus)
	save_load_button.add_theme_stylebox_override("pressed", save_focus)
	save_load_button.pressed.connect(_open_story_save_load)
	column.add_child(save_load_button)

	var close_button := Button.new()
	close_button.text = _tr("닫기", "Close")
	close_button.custom_minimum_size = Vector2(0, 36)
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.add_theme_font_size_override("font_size", 16)
	if _font_bold:
		close_button.add_theme_font_override("font", _font_bold)
	var close_normal := _story_panel_style(UIStyle.Brand.INK, palette["panel_border"], 5, 16, 8)
	var close_focus := close_normal.duplicate()
	close_focus.bg_color = palette["choice_hover"]
	close_focus.border_color = palette["focus"]
	close_focus.set_border_width_all(2)
	close_button.add_theme_stylebox_override("normal", close_normal)
	close_button.add_theme_stylebox_override("hover", close_focus)
	close_button.add_theme_stylebox_override("focus", close_focus)
	close_button.add_theme_stylebox_override("pressed", close_focus)
	close_button.pressed.connect(_close_audio_settings)
	column.add_child(close_button)

	_wire_story_settings_focus(save_load_button, close_button, focus_key)
	guide.focus_neighbor_top = close_button.get_path()
	guide.focus_neighbor_bottom = (_story_text_size_buttons.values()[0] as Button).get_path()
	close_button.focus_neighbor_bottom = guide.get_path()
	for size_button: Button in _story_text_size_buttons.values():
		size_button.focus_neighbor_top = guide.get_path()
	if play_open_sound:
		_play_story_control("open_modal", -12.0)

	var close_from_backdrop := func(event: InputEvent):
		if event is InputEventMouseButton:
			var mouse := event as InputEventMouseButton
			if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
				_close_audio_settings()
	overlay.gui_input.connect(close_from_backdrop)

func _add_story_segmented_row(
		parent: Control,
		label_text: String,
		options: Array,
		selected_key: String,
		on_select: Callable) -> Dictionary:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 42)
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(160, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", _story_palette()["text"])
	if _font:
		label.add_theme_font_override("font", _font)
	row.add_child(label)

	var segments := HBoxContainer.new()
	segments.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	segments.add_theme_constant_override("separation", 8)
	row.add_child(segments)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	var buttons: Dictionary = {}
	var palette := _story_palette()
	for raw_option in options:
		var option: Dictionary = raw_option
		var key := str(option.get("key", ""))
		var button := Button.new()
		button.text = str(option.get("label", key))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = key == selected_key
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size = Vector2(0, 34)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 16)
		if _font_bold:
			button.add_theme_font_override("font", _font_bold)
		var normal := _story_panel_style(
			palette["choice_bg"], palette["panel_border"], 4, 12, 7)
		var hover := normal.duplicate()
		hover.bg_color = palette["choice_hover"]
		hover.border_color = palette["focus"]
		var active := hover.duplicate()
		active.border_width_bottom = 3
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("focus", hover)
		button.add_theme_stylebox_override("pressed", active)
		button.add_theme_color_override("font_color", palette["dim"])
		button.add_theme_color_override("font_hover_color", palette["focus"])
		button.add_theme_color_override("font_focus_color", palette["focus"])
		button.add_theme_color_override("font_pressed_color", palette["focus"])
		button.set_meta("segment_key", key)
		button.pressed.connect(on_select.bind(key))
		segments.add_child(button)
		buttons[key] = button
	return buttons

func _wire_story_settings_focus(
		save_load_button: Button, close_button: Button, focus_key: String) -> void:
	var text_buttons: Array[Button] = []
	for level in STORY_TEXT_SIZE_LEVELS:
		var text_button: Button = _story_text_size_buttons.get(level) as Button
		if is_instance_valid(text_button):
			text_buttons.append(text_button)
	var speed_buttons: Array[Button] = []
	for level in STORY_TEXT_SPEED_LEVELS:
		var speed_button: Button = _story_text_speed_buttons.get(level) as Button
		if is_instance_valid(speed_button):
			speed_buttons.append(speed_button)
	var language_buttons: Array[Button] = []
	for lang in _story_selectable_languages():
		var language_button: Button = _story_language_buttons.get(lang) as Button
		if is_instance_valid(language_button):
			language_buttons.append(language_button)
	for index in range(text_buttons.size()):
		var button := text_buttons[index]
		button.focus_neighbor_left = text_buttons[maxi(0, index - 1)].get_path()
		button.focus_neighbor_right = text_buttons[mini(text_buttons.size() - 1, index + 1)].get_path()
		button.focus_neighbor_top = close_button.get_path()
		button.focus_neighbor_bottom = speed_buttons[mini(speed_buttons.size() - 1, index)].get_path()
	for index in range(speed_buttons.size()):
		var button := speed_buttons[index]
		button.focus_neighbor_left = speed_buttons[maxi(0, index - 1)].get_path()
		button.focus_neighbor_right = speed_buttons[mini(speed_buttons.size() - 1, index + 1)].get_path()
		button.focus_neighbor_top = text_buttons[mini(text_buttons.size() - 1, index)].get_path()
		button.focus_neighbor_bottom = language_buttons[mini(language_buttons.size() - 1, index)].get_path()
	for index in range(language_buttons.size()):
		var button := language_buttons[index]
		button.focus_neighbor_left = language_buttons[maxi(0, index - 1)].get_path()
		button.focus_neighbor_right = language_buttons[mini(language_buttons.size() - 1, index + 1)].get_path()
		button.focus_neighbor_top = speed_buttons[mini(speed_buttons.size() - 1, index)].get_path()
		button.focus_neighbor_bottom = _audio_bgm_slider.get_path()
	_audio_bgm_slider.focus_neighbor_top = language_buttons[0].get_path()
	_audio_bgm_slider.focus_neighbor_bottom = _audio_sfx_slider.get_path()
	_audio_sfx_slider.focus_neighbor_top = _audio_bgm_slider.get_path()
	_audio_sfx_slider.focus_neighbor_bottom = _audio_vibration_toggle.get_path()
	_audio_vibration_toggle.focus_neighbor_top = _audio_sfx_slider.get_path()
	_audio_vibration_slider.focus_neighbor_top = _audio_vibration_toggle.get_path()
	_audio_vibration_slider.focus_neighbor_bottom = _audio_reduce_motion_toggle.get_path()
	_audio_reduce_motion_toggle.focus_neighbor_bottom = _simplify_toggle.get_path()
	_simplify_toggle.focus_neighbor_top = _audio_reduce_motion_toggle.get_path()
	_simplify_toggle.focus_neighbor_bottom = save_load_button.get_path()
	save_load_button.focus_neighbor_top = _simplify_toggle.get_path()
	save_load_button.focus_neighbor_bottom = close_button.get_path()
	close_button.focus_neighbor_top = save_load_button.get_path()
	close_button.focus_neighbor_bottom = text_buttons[0].get_path()
	_sync_story_vibration_controls()
	var focus_control := _story_settings_focus_control(
		focus_key, save_load_button, close_button)
	if is_instance_valid(focus_control):
		focus_control.call_deferred("grab_focus")

func _story_settings_focus_control(
		focus_key: String, save_load_button: Button, close_button: Button) -> Control:
	if focus_key.begins_with("text:"):
		return _story_text_size_buttons.get(focus_key.trim_prefix("text:")) as Control
	if focus_key.begins_with("speed:"):
		return _story_text_speed_buttons.get(focus_key.trim_prefix("speed:")) as Control
	if focus_key.begins_with("language:"):
		return _story_language_buttons.get(focus_key.trim_prefix("language:")) as Control
	match focus_key:
		"bgm": return _audio_bgm_slider
		"sfx": return _audio_sfx_slider
		"vibration": return _audio_vibration_toggle
		"vibration_strength":
			return _audio_vibration_slider \
					if AudioManager.vibration_enabled() else _audio_vibration_toggle
		"motion": return _audio_reduce_motion_toggle
		"simplify": return _simplify_toggle
		"save": return save_load_button
		"close": return close_button
	return _story_text_size_buttons.get(_story_text_size) as Control

func _add_story_volume_row(
		parent: Control, label_text: String, initial_value: float, on_change: Callable,
		meta_key: String = "") -> HSlider:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 42)
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(142, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", _story_palette()["text"])
	if _font:
		label.add_theme_font_override("font", _font)
	row.add_child(label)
	var slider := HSlider.new()
	UIStyle.apply_slider_accent(slider)
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial_value
	slider.custom_minimum_size = Vector2(260, 34)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_ALL
	if not meta_key.is_empty():
		slider.set_meta(meta_key, true)
	var slider_focus := StyleBoxFlat.new()
	slider_focus.bg_color = Color(0, 0, 0, 0)
	slider_focus.border_color = _story_palette()["focus"]
	slider_focus.set_border_width_all(2)
	slider_focus.set_corner_radius_all(4)
	slider_focus.content_margin_left = 8
	slider_focus.content_margin_right = 8
	slider.add_theme_stylebox_override("focus", slider_focus)
	row.add_child(slider)
	var value_label := Label.new()
	value_label.text = "%d%%" % int(roundf(initial_value * 100.0))
	value_label.custom_minimum_size = Vector2(48, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.add_theme_font_size_override("font_size", 15)
	value_label.add_theme_color_override("font_color", _story_palette()["dim"])
	if _font:
		value_label.add_theme_font_override("font", _font)
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float):
		value_label.text = "%d%%" % int(roundf(value * 100.0))
		on_change.call(value))
	return slider

func _add_story_toggle_row(
		parent: Control,
		label_text: String,
	hint_text: String,
	initial_value: bool,
	on_change: Callable,
	meta_key: String = "") -> CheckButton:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 44)
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var copy := VBoxContainer.new()
	copy.custom_minimum_size = Vector2(400, 0)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 2)
	row.add_child(copy)
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", _story_palette()["text"])
	if _font:
		label.add_theme_font_override("font", _font)
	copy.add_child(label)
	var hint := Label.new()
	hint.text = hint_text
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", _story_palette()["dim"])
	if _font:
		hint.add_theme_font_override("font", _font)
	copy.add_child(hint)
	var toggle := CheckButton.new()
	toggle.custom_minimum_size = Vector2(58, 40)
	toggle.button_pressed = initial_value
	toggle.focus_mode = Control.FOCUS_ALL
	if not meta_key.is_empty():
		toggle.set_meta(meta_key, true)
	toggle.toggled.connect(func(on: bool): on_change.call(on))
	row.add_child(toggle)
	return toggle

func _sync_story_vibration_controls() -> void:
	if not is_instance_valid(_audio_vibration_toggle) \
			or not is_instance_valid(_audio_vibration_slider) \
			or not is_instance_valid(_audio_reduce_motion_toggle):
		return
	var enabled := AudioManager.vibration_enabled()
	_audio_vibration_slider.editable = enabled
	_audio_vibration_slider.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	_audio_vibration_toggle.focus_neighbor_bottom = (
		_audio_vibration_slider.get_path() if enabled \
		else _audio_reduce_motion_toggle.get_path())
	_audio_reduce_motion_toggle.focus_neighbor_top = (
		_audio_vibration_slider.get_path() if enabled \
		else _audio_vibration_toggle.get_path())
	if not enabled and get_viewport().gui_get_focus_owner() == _audio_vibration_slider:
		_audio_vibration_toggle.call_deferred("grab_focus")

func _close_audio_settings() -> void:
	if not is_instance_valid(_audio_settings_popup):
		_audio_settings_popup = null
		return
	var popup := _audio_settings_popup
	_audio_settings_popup = null
	_audio_bgm_slider = null
	_audio_sfx_slider = null
	_audio_vibration_toggle = null
	_audio_vibration_slider = null
	_simplify_toggle = null
	_audio_reduce_motion_toggle = null
	_story_text_size_buttons.clear()
	_story_text_speed_buttons.clear()
	_story_language_buttons.clear()
	popup.hide()
	popup.queue_free()
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	_resume_story_countdown_after_settings()
	_play_story_control("close", -14.0)
	if is_instance_valid(_audio_settings_previous_focus):
		_audio_settings_previous_focus.call_deferred("grab_focus")
	_audio_settings_previous_focus = null
	_settings_focus_key = ""

func _refresh_dialogue_log_button(force: bool = false) -> void:
	if not is_instance_valid(_dialogue_log_button):
		return
	var shortcut := ControllerHints.west()
	var signature := "%s:%s" % [LocaleManager.language, shortcut]
	if not force and signature == _dialogue_log_button_signature:
		return
	_dialogue_log_button_signature = signature
	_dialogue_log_button.text = ControllerHints.legend("%s  [%s]" % [
		_tr("대화 기록", "Dialogue History"), shortcut])
	_dialogue_log_button.tooltip_text = _tr(
		"지난 대사와 장면 묘사 다시 보기 (%s)",
		"Review earlier dialogue and scene narration (%s)") % shortcut

func _refresh_bank_label() -> void:
	if is_instance_valid(_bank_button):
		_bank_button.text = ControllerHints.legend("%s  [%s]" % [LIVING.phrase("bank"), ControllerHints.shoulder_l()])


# The statement shares the history modal's existing clock and focus lifecycle.
func _open_bank() -> void:
	if not is_instance_valid(_bank_button) or not _bank_button.is_visible_in_tree() \
			or _story_popup_open() or is_instance_valid(_activities) or is_instance_valid(_interaction_beat) \
			or get_tree().paused or not can_manual_save_story():
		return
	_reset_advance_hold()
	_dialogue_log_previous_focus = get_viewport().gui_get_focus_owner()
	_pause_story_countdown_for_settings()
	var sheet := BANK.new()
	_dialogue_log_popup = sheet
	_contain_story_popup(sheet)
	sheet.dismissed.connect(_close_dialogue_log)
	add_child(sheet)
	AudioManager.play("paper_handle", -9.0)


func _open_dialogue_log() -> void:
	if is_instance_valid(_interaction_beat) or is_instance_valid(_time_card) \
			or SceneTransition.card_blocks_input() or _first_paragraph_waiting_for_cover \
			or is_instance_valid(_dialogue_log_popup) \
			or is_instance_valid(_audio_settings_popup) \
			or _transitioning or _story_scene_transition_active \
			or (_is_chapter_card and not _uses_dialogue_band()) or _current.is_empty():
		return
	_reset_advance_hold()
	_dialogue_log_previous_focus = get_viewport().gui_get_focus_owner()
	_pause_story_countdown_for_settings()
	_create_dialogue_log_popup()

func _create_dialogue_log_popup() -> void:
	var overlay := ColorRect.new()
	overlay.name = "DialogueLogOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.76)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 120
	add_child(overlay)
	_dialogue_log_popup = overlay
	_contain_story_popup(overlay)
	overlay.tree_exited.connect(func():
		if _dialogue_log_popup == overlay:
			_dialogue_log_popup = null)

	var panel := PanelContainer.new()
	panel.name = "DialogueLogPanel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -450
	panel.offset_right = 450
	panel.offset_top = -310
	panel.offset_bottom = 310
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var palette := _story_palette()
	panel.add_theme_stylebox_override("panel", _story_panel_style(
		UIStyle.Brand.INK, palette["panel_border"], 8, 28, 22, 3))
	overlay.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 52)
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)
	var title := Label.new()
	title.text = _tr("대화 기록", "Dialogue History")
	_register_story_font(title, "font_size", 23)
	title.add_theme_color_override("font_color", UIStyle.Brand.PAPER)
	if _font_bold:
		title.add_theme_font_override("font", _font_bold)
	titles.add_child(title)
	var note := Label.new()
	note.text = _tr(
		"지금까지 나온 대사와 장면 묘사, 내가 고른 선택만 볼 수 있습니다.",
		"Only dialogue and scene narration already shown, plus choices already made, are available.")
	_register_story_font(note, "font_size", 13)
	note.add_theme_color_override("font_color", palette["dim"])
	if _font:
		note.add_theme_font_override("font", _font)
	titles.add_child(note)
	var display_entries := _dialogue_log_display_entries()
	var count_label := Label.new()
	count_label.text = _tr("%d개", "%d entries") % display_entries.size()
	count_label.custom_minimum_size = Vector2(110, 0)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_register_story_font(count_label, "font_size", 14)
	count_label.add_theme_color_override("font_color", palette["dim"])
	if _font_bold:
		count_label.add_theme_font_override("font", _font_bold)
	header.add_child(count_label)

	var separator := HSeparator.new()
	separator.modulate = palette["line"]
	column.add_child(separator)

	_dialogue_log_scroll = ScrollContainer.new()
	_dialogue_log_scroll.name = "DialogueLogScroll"
	_dialogue_log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_log_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialogue_log_scroll.focus_mode = Control.FOCUS_ALL
	_dialogue_log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_dialogue_log_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_dialogue_log_scroll.gui_input.connect(_on_dialogue_log_scroll_input)
	var scroll_focus := StyleBoxFlat.new()
	scroll_focus.bg_color = Color(0, 0, 0, 0)
	scroll_focus.border_color = UIStyle.Brand.focus_on(UIStyle.Brand.INK)
	scroll_focus.set_border_width_all(2)
	scroll_focus.set_corner_radius_all(5)
	scroll_focus.content_margin_left = 4
	scroll_focus.content_margin_right = 4
	scroll_focus.content_margin_top = 4
	scroll_focus.content_margin_bottom = 4
	_dialogue_log_scroll.add_theme_stylebox_override("focus", scroll_focus)
	column.add_child(_dialogue_log_scroll)

	var list := VBoxContainer.new()
	list.name = "DialogueLogEntries"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 9)
	_dialogue_log_scroll.add_child(list)
	if _dialogue_log_truncated:
		_add_dialogue_log_notice(list, _tr(
			"이 대화가 길어 가장 오래된 일부 내용은 표시하지 않습니다.",
			"This conversation is long, so its oldest entries are no longer shown."),
			palette)
	if _dialogue_log_resume_history_unavailable:
		_add_dialogue_log_notice(list, _tr(
			"이 저장은 대화 기록 기능이 생기기 전에 만들어져, 불러온 시점 이전의 내용은 표시할 수 없습니다.",
			"This save predates Dialogue History, so anything before the loaded point is unavailable."),
			palette)
	if display_entries.is_empty():
		_add_dialogue_log_notice(
			list, _tr("아직 다시 볼 내용이 없습니다.", "Nothing to review yet."),
			palette)
	else:
		for index in range(display_entries.size()):
			_add_dialogue_log_entry_card(
				list, display_entries[index] as Dictionary, index + 1, palette)

	var footer := HBoxContainer.new()
	footer.custom_minimum_size = Vector2(0, 42)
	footer.add_theme_constant_override("separation", 14)
	column.add_child(footer)
	var hint := Label.new()
	hint.text = ControllerHints.legend(_tr(
		"↑↓ 스크롤 · [%s] 닫기",
		"↑↓ Scroll · [%s] Close") % ControllerHints.east())
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_register_story_font(hint, "font_size", 17)
	hint.add_theme_color_override("font_color", palette["dim"])
	if _font:
		hint.add_theme_font_override("font", _font)
	footer.add_child(hint)
	var close_button := Button.new()
	_dialogue_log_close_button = close_button
	close_button.name = "DialogueLogClose"
	close_button.text = _tr("닫기", "Close")
	close_button.custom_minimum_size = Vector2(150, 40)
	close_button.focus_mode = Control.FOCUS_ALL
	_register_story_font(close_button, "font_size", 15)
	if _font_bold:
		close_button.add_theme_font_override("font", _font_bold)
	var close_normal := _story_panel_style(
		UIStyle.Brand.INK, palette["panel_border"], 5, 16, 7)
	var close_focus := close_normal.duplicate()
	close_focus.bg_color = palette["choice_hover"]
	close_focus.border_color = palette["focus"]
	close_focus.set_border_width_all(2)
	close_button.add_theme_stylebox_override("normal", close_normal)
	close_button.add_theme_stylebox_override("hover", close_focus)
	close_button.add_theme_stylebox_override("focus", close_focus)
	close_button.add_theme_stylebox_override("pressed", close_focus)
	close_button.pressed.connect(_close_dialogue_log)
	footer.add_child(close_button)
	_dialogue_log_scroll.focus_neighbor_bottom = close_button.get_path()
	close_button.focus_neighbor_top = _dialogue_log_scroll.get_path()

	overlay.gui_input.connect(_on_dialogue_log_overlay_input.bind(panel))
	call_deferred("_focus_dialogue_log")
	call_deferred("_scroll_dialogue_log_to_latest")

func _on_dialogue_log_overlay_input(
		event: InputEvent, panel: Control) -> void:
	if not event is InputEventMouseButton:
		return
	var mouse := event as InputEventMouseButton
	# Wheel buttons are scroll input, not backdrop clicks. They may bubble out of
	# nested labels and the ScrollContainer when the log is already at an edge.
	if not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if is_instance_valid(panel) \
			and panel.get_global_rect().has_point(mouse.global_position):
		return
	_close_dialogue_log()
	get_viewport().set_input_as_handled()

func _add_dialogue_log_notice(
		parent: Control, message: String, palette: Dictionary) -> void:
	var notice := Label.new()
	notice.text = message
	notice.custom_minimum_size = Vector2(0, 48)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_register_story_font(notice, "font_size", 14)
	notice.add_theme_color_override("font_color", palette["dim"])
	if _font:
		notice.add_theme_font_override("font", _font)
	parent.add_child(notice)

func _add_dialogue_log_entry_card(
		parent: Control, entry: Dictionary, display_index: int,
		palette: Dictionary) -> void:
	var kind := str(entry.get("kind", "prose"))
	var card := PanelContainer.new()
	card.name = "DialogueLogEntry%03d" % display_index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_color: Color = (
		palette["focus"] if kind == "choice" else palette["panel_border"])
	var style := _story_panel_style(
		UIStyle.Brand.INK.lightened(0.025), border_color, 6, 16, 11,
		4 if kind == "choice" else 2)
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	card.add_child(content)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	content.add_child(row)
	var number := Label.new()
	number.text = "%02d" % display_index
	number.custom_minimum_size = Vector2(34, 0)
	_register_story_font(number, "font_size", 12)
	number.add_theme_color_override("font_color", Color(UIStyle.C_TEXT_SECONDARY))
	if _font_bold:
		number.add_theme_font_override("font", _font_bold)
	row.add_child(number)
	var heading := Label.new()
	heading.text = _dialogue_log_entry_heading(entry)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_register_story_font(heading, "font_size", 14)
	heading.add_theme_color_override(
		"font_color", palette["focus"] if kind == "choice" else palette["dim"])
	if _font_bold:
		heading.add_theme_font_override("font", _font_bold)
	row.add_child(heading)
	var context := str(entry.get("screen_context", "")).strip_edges()
	if not context.is_empty() and kind != "choice":
		var context_label := Label.new()
		context_label.text = _tr(
			"장면 정보 · %s", "Scene context · %s") % context
		context_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_register_story_font(context_label, "font_size", 12)
		context_label.add_theme_color_override("font_color", Color(UIStyle.C_TEXT_SECONDARY))
		if _font:
			context_label.add_theme_font_override("font", _font)
		row.add_child(context_label)

	var body := RichTextLabel.new()
	body.name = "DialogueLogBody"
	body.bbcode_enabled = false
	body.fit_content = true
	body.scroll_active = false
	body.selection_enabled = true
	body.custom_minimum_size = Vector2(0, 28)
	body.text = str(entry.get("text", ""))
	_register_story_font(body, "normal_font_size", 17)
	body.add_theme_color_override("default_color", UIStyle.Brand.PAPER)
	if _font:
		body.add_theme_font_override("normal_font", _font)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	content.add_child(body)

func _dialogue_log_entry_heading(entry: Dictionary) -> String:
	var kind := str(entry.get("kind", "prose"))
	# The authored title is hidden on the story surface. Even old saves can
	# contain a year, an identity or a consequence the player has not seen.
	if kind == "choice":
		var player := str(entry.get(
			"speaker", _story_player_display_name())).strip_edges()
		return "%s · %s" % [_tr("내 선택", "My Choice"), player]
	if kind == "result":
		return _tr("선택 결과", "Choice Result")
	return _tr("장면", "Scene")

func _focus_dialogue_log() -> void:
	if is_instance_valid(_dialogue_log_scroll):
		_dialogue_log_scroll.grab_focus()

func _scroll_dialogue_log_to_latest() -> void:
	if not is_instance_valid(_dialogue_log_scroll):
		return
	var bar := _dialogue_log_scroll.get_v_scroll_bar()
	if is_instance_valid(bar):
		_dialogue_log_scroll.scroll_vertical = int(bar.max_value)

func _on_dialogue_log_scroll_input(event: InputEvent) -> void:
	if not is_instance_valid(_dialogue_log_scroll):
		return
	if event.is_action_pressed("ui_up"):
		_scroll_dialogue_log_by(-54)
		_dialogue_log_scroll.accept_event()
	elif event.is_action_pressed("ui_down"):
		_scroll_dialogue_log_by(54)
		_dialogue_log_scroll.accept_event()
	elif event.is_action_pressed("ui_page_up"):
		_scroll_dialogue_log_by(-360)
		_dialogue_log_scroll.accept_event()
	elif event.is_action_pressed("ui_page_down"):
		_scroll_dialogue_log_by(360)
		_dialogue_log_scroll.accept_event()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_HOME:
			_dialogue_log_scroll.scroll_vertical = 0
			_dialogue_log_scroll.accept_event()
		elif key.keycode == KEY_END:
			_scroll_dialogue_log_to_latest()
			_dialogue_log_scroll.accept_event()

func _scroll_dialogue_log_by(amount: int) -> void:
	if not is_instance_valid(_dialogue_log_scroll):
		return
	var bar := _dialogue_log_scroll.get_v_scroll_bar()
	var maximum := int(maxf(0.0, bar.max_value - bar.page)) \
			if is_instance_valid(bar) else 0
	_dialogue_log_scroll.scroll_vertical = clampi(
		_dialogue_log_scroll.scroll_vertical + amount, 0, maximum)

func _close_dialogue_log() -> void:
	if not is_instance_valid(_dialogue_log_popup):
		_dialogue_log_popup = null
		_dialogue_log_scroll = null
		_dialogue_log_close_button = null
		return
	var popup := _dialogue_log_popup
	_dialogue_log_popup = null
	_dialogue_log_scroll = null
	_dialogue_log_close_button = null
	popup.hide()
	popup.queue_free()
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	_resume_story_countdown_after_settings()
	_play_story_control("close", -14.0)
	if is_instance_valid(_dialogue_log_previous_focus):
		_dialogue_log_previous_focus.call_deferred("grab_focus")
	_dialogue_log_previous_focus = null

func _rebuild_story_settings_popup(focus_key: String) -> void:
	if not is_instance_valid(_audio_settings_popup):
		return
	var old_popup := _audio_settings_popup
	_audio_settings_popup = null
	_audio_bgm_slider = null
	_audio_sfx_slider = null
	_audio_vibration_toggle = null
	_audio_vibration_slider = null
	_simplify_toggle = null
	_audio_reduce_motion_toggle = null
	_story_text_size_buttons.clear()
	_story_text_speed_buttons.clear()
	_story_language_buttons.clear()
	old_popup.hide()
	old_popup.queue_free()
	_create_story_settings_popup(focus_key, false)

func _open_story_save_load() -> void:
	if not is_instance_valid(_audio_settings_popup):
		return
	_story_save_page = 0
	_story_save_notice = ""
	_replace_story_popup_with_save_page()

func _replace_story_popup_with_save_page() -> void:
	if is_instance_valid(_audio_settings_popup):
		var old_popup := _audio_settings_popup
		_audio_settings_popup = null
		_audio_bgm_slider = null
		_audio_sfx_slider = null
		_audio_vibration_toggle = null
		_audio_vibration_slider = null
		_simplify_toggle = null
		_audio_reduce_motion_toggle = null
		_story_text_size_buttons.clear()
		_story_text_speed_buttons.clear()
		_story_language_buttons.clear()
		old_popup.hide()
		old_popup.queue_free()
	_create_story_save_popup()

func _create_story_save_popup() -> void:
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 120
	add_child(overlay)
	_audio_settings_popup = overlay
	_contain_story_popup(overlay)
	overlay.set_meta("story_settings_surface", "save")
	overlay.tree_exited.connect(func():
		if _audio_settings_popup == overlay:
			_audio_settings_popup = null)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -445
	panel.offset_right = 445
	panel.offset_top = -280
	panel.offset_bottom = 280
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var palette := _story_palette()
	panel.add_theme_stylebox_override("panel", _story_panel_style(
		palette["panel_bg"], palette["panel_border"], 7, 26, 20, 3))
	overlay.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	panel.add_child(column)
	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 42)
	header.add_theme_constant_override("separation", 12)
	column.add_child(header)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(titles)
	var title := Label.new()
	title.text = _tr("이야기 기록", "Story Records")
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", palette["focus"])
	if _font_bold:
		title.add_theme_font_override("font", _font_bold)
	titles.add_child(title)
	var note := Label.new()
	note.text = _tr(
		"현재 문단과 선택 대기 상태까지 기록됩니다.",
		"Saves the current paragraph and pending choice.")
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", palette["dim"])
	if _font:
		note.add_theme_font_override("font", _font)
	titles.add_child(note)
	preload("res://scenes/ui/TitleBook.gd").profile(header)
	var page_label := Label.new()
	page_label.text = "%d–%d / %d" % [
		_story_save_page * 5 + 1,
		mini(SaveManager.SLOT_COUNT, _story_save_page * 5 + 5),
		SaveManager.SLOT_COUNT,
	]
	page_label.custom_minimum_size = Vector2(116, 0)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_label.add_theme_font_size_override("font_size", 14)
	page_label.add_theme_color_override("font_color", palette["dim"])
	if _font_bold:
		page_label.add_theme_font_override("font", _font_bold)
	header.add_child(page_label)

	var pager := HBoxContainer.new()
	pager.add_theme_constant_override("separation", 8)
	column.add_child(pager)
	for page in range(2):
		var page_button := Button.new()
		var range_text := LocaleManager.ui_format(
			"슬롯 %d–%d", "Slots %d–%d",
			[page * 5 + 1, page * 5 + 5],
			[page * 5 + 1, page * 5 + 5])
		page_button.text = ControllerHints.legend("%s  [%s]" % [
			range_text,
			ControllerHints.trigger_l() if page == 0 else ControllerHints.trigger_r(),
		])
		page_button.toggle_mode = true
		page_button.button_pressed = page == _story_save_page
		page_button.disabled = page == _story_save_page
		page_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page_button.custom_minimum_size = Vector2(0, 34)
		page_button.focus_mode = Control.FOCUS_ALL
		page_button.add_theme_font_size_override("font_size", 14)
		var page_normal := _story_panel_style(
			palette["choice_bg"], palette["panel_border"], 4, 10, 5)
		var page_focus := page_normal.duplicate()
		page_focus.bg_color = palette["choice_hover"]
		page_focus.border_color = palette["focus"]
		page_button.add_theme_stylebox_override("normal", page_normal)
		page_button.add_theme_stylebox_override("hover", page_focus)
		page_button.add_theme_stylebox_override("focus", page_focus)
		page_button.add_theme_stylebox_override("pressed", page_focus)
		page_button.pressed.connect(_set_story_save_page.bind(page))
		pager.add_child(page_button)

	var list := VBoxContainer.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	column.add_child(list)
	var first_slot := _story_save_page * 5 + 1
	for slot in range(first_slot, mini(SaveManager.SLOT_COUNT + 1, first_slot + 5)):
		_add_story_save_slot_row(list, slot, palette)

	var notice := Label.new()
	notice.text = _story_save_notice
	notice.custom_minimum_size = Vector2(0, 20)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 13)
	notice.add_theme_color_override("font_color", palette["focus"])
	if _font:
		notice.add_theme_font_override("font", _font)
	column.add_child(notice)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	column.add_child(bottom)
	var settings_button := Button.new()
	settings_button.text = _tr("‹ 장면 설정", "‹ Scene Settings")
	settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_button.custom_minimum_size = Vector2(0, 40)
	settings_button.focus_mode = Control.FOCUS_ALL
	settings_button.pressed.connect(_return_to_story_settings)
	bottom.add_child(settings_button)
	var close_button := Button.new()
	close_button.text = _tr("닫기", "Close")
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.custom_minimum_size = Vector2(0, 40)
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.pressed.connect(_close_audio_settings)
	bottom.add_child(close_button)
	for button in [settings_button, close_button]:
		button.add_theme_font_size_override("font_size", 15)
		if _font_bold:
			button.add_theme_font_override("font", _font_bold)
		var normal := _story_panel_style(
			palette["choice_bg"], palette["panel_border"], 5, 14, 7)
		var focus := normal.duplicate()
		focus.bg_color = palette["choice_hover"]
		focus.border_color = palette["focus"]
		focus.set_border_width_all(2)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", focus)
		button.add_theme_stylebox_override("focus", focus)
		button.add_theme_stylebox_override("pressed", focus)

	overlay.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton:
			var mouse := event as InputEventMouseButton
			if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
				_close_audio_settings())
	call_deferred("_focus_first_story_save_control")

func _add_story_save_slot_row(
		parent: Control, slot: int, palette: Dictionary) -> void:
	var info := SaveManager.get_save_info(slot)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 58)
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var record := PanelContainer.new()
	record.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	record.add_theme_stylebox_override("panel", _story_panel_style(
		palette["choice_bg"], palette["panel_border"], 4, 14, 7, 3))
	row.add_child(record)
	var record_row := HBoxContainer.new()
	record_row.add_theme_constant_override("separation", 12)
	record.add_child(record_row)
	var slot_label := Label.new()
	slot_label.text = "%02d" % slot
	slot_label.custom_minimum_size = Vector2(38, 0)
	slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot_label.add_theme_font_size_override("font_size", 17)
	slot_label.add_theme_color_override("font_color", palette["focus"])
	if _font_bold:
		slot_label.add_theme_font_override("font", _font_bold)
	record_row.add_child(slot_label)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 2)
	record_row.add_child(copy)
	var primary := Label.new()
	var secondary := Label.new()
	if bool(info.get("empty", true)):
		primary.text = _tr("빈 기록", "Empty record")
		secondary.text = _tr("현재 장면을 저장할 수 있습니다.", "Save the current scene here.")
	else:
		primary.text = _story_save_primary_text(info)
		secondary.text = LocaleManager.ui_format(
			"%d년 %d월 · 자산 %s",
			"%d / %02d · Assets %s",
			[
				int(info.get("year", 2026)), int(info.get("month", 1)),
				_story_money(float(info.get("total_assets", 0.0)))],
			[
				int(info.get("year", 2026)), int(info.get("month", 1)),
				_story_money_english(float(info.get("total_assets", 0.0)))])
		if bool(info.get("qa_fixture", false)):
			secondary.text += _tr(" · 테스트 기록", " · QA record")
	primary.add_theme_font_size_override("font_size", 14)
	primary.add_theme_color_override("font_color", palette["text"])
	primary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	secondary.add_theme_font_size_override("font_size", 12)
	secondary.add_theme_color_override("font_color", palette["dim"])
	secondary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if _font:
		primary.add_theme_font_override("font", _font)
		secondary.add_theme_font_override("font", _font)
	copy.add_child(primary)
	copy.add_child(secondary)

	var save_button := Button.new()
	save_button.text = _tr("저장", "Save")
	save_button.custom_minimum_size = Vector2(78, 58)
	save_button.focus_mode = Control.FOCUS_ALL
	save_button.disabled = not can_manual_save_story()
	save_button.set_meta("story_save_control", true)
	save_button.pressed.connect(_save_story_to_slot.bind(slot))
	row.add_child(save_button)
	var load_button := Button.new()
	load_button.text = _tr("불러오기", "Load")
	load_button.custom_minimum_size = Vector2(92, 58)
	load_button.focus_mode = Control.FOCUS_ALL
	load_button.disabled = bool(info.get("empty", true))
	load_button.set_meta("story_load_control", true)
	load_button.pressed.connect(_load_story_from_slot.bind(slot))
	row.add_child(load_button)
	for button in [save_button, load_button]:
		button.add_theme_font_size_override("font_size", 14)
		if _font_bold:
			button.add_theme_font_override("font", _font_bold)
		var normal := _story_panel_style(
			palette["choice_bg"], palette["panel_border"], 4, 10, 7)
		var focus := normal.duplicate()
		focus.bg_color = palette["choice_hover"]
		focus.border_color = palette["focus"]
		focus.set_border_width_all(2)
		var disabled := normal.duplicate()
		disabled.bg_color = palette["choice_bg"].darkened(0.18)
		disabled.border_color = palette["panel_border"].darkened(0.20)
		button.add_theme_stylebox_override("normal", normal)
		button.add_theme_stylebox_override("hover", focus)
		button.add_theme_stylebox_override("focus", focus)
		button.add_theme_stylebox_override("pressed", focus)
		button.add_theme_stylebox_override("disabled", disabled)


func _story_save_primary_text(info: Dictionary) -> String:
	if _is_public_story_demo():
		var event_id := str(info.get("event_id", ""))
		var event: Dictionary = DataRegistry.find_event(event_id)
		var event_title: String = _fmt(str(event.get("title", ""))).strip_edges()
		if not event_title.is_empty():
			return LocaleManager.ui_format(
				"챕터 %d · %s", "Chapter %d · %s",
				[int(info.get("chapter", 1)), event_title],
				[int(info.get("chapter", 1)), event_title])
	var label := str(info.get("label", "")).strip_edges()
	if not _is_public_story_demo():
		label = LocaleManager.full_story_slot_display_label(info)
	if not label.is_empty():
		return label
	return LocaleManager.ui_format(
		"챕터 %d · %d주차", "Chapter %d · Week %d",
		[int(info.get("chapter", 1)), int(info.get("turn", 1))],
		[int(info.get("chapter", 1)), int(info.get("turn", 1))])


func _set_story_save_page(page: int) -> void:
	var clamped := clampi(page, 0, maxi(0, ceili(float(SaveManager.SLOT_COUNT) / 5.0) - 1))
	if clamped == _story_save_page:
		return
	_story_save_page = clamped
	_story_save_notice = ""
	_play_story_control("click", -8.0)
	_replace_story_popup_with_save_page()

func _save_story_to_slot(slot: int) -> void:
	var context := build_save_resume_context()
	if context.is_empty():
		_story_save_notice = _tr(
			"장면 전환 중이거나 회상 중에는 저장할 수 없습니다.",
			"Saving is unavailable during transitions or replay.")
		_replace_story_popup_with_save_page()
		return
	var event_title: String = _fmt(str(_current.get("title", ""))).strip_edges()
	var event_title_english: String = _fmt(str(_current.get(
		"title_en",
		DataRegistry.english_event_title(
			str(_current.get("id", "")), event_title)))).strip_edges()
	var chapter := mini(5, floori(float(maxi(1, GameState.turn) - 1) / 48.0) + 1)
	var label := LocaleManager.ui_format(
		"챕터 %d · %s", "Chapter %d · %s",
		[chapter, event_title], [chapter, event_title_english])
	var metadata := {"qa_fixture": false}
	var public_controller_session := {}
	if _is_public_story_demo():
		public_controller_session = (
			context.get("story_demo_controller_session", {}) as Dictionary) \
				.duplicate(true)
		if public_controller_session.is_empty():
			_story_save_notice = _tr("저장에 실패했습니다.", "Save failed.")
			_replace_story_popup_with_save_page()
			return
		public_controller_session["story_resume_slot"] = slot
		context["story_demo_controller_session"] = public_controller_session
	else:
		metadata["label"] = label
	var saved := SaveManager.save_game(slot, context, metadata)
	if saved and _is_public_story_demo():
		# Publish the exact slot pointer only after the slot itself is durable.
		# Continue can then re-load SaveManager's resume context after an app exit.
		saved = _write_story_demo_controller_session(public_controller_session)
	if saved:
		_story_save_notice = LocaleManager.ui_format(
			"슬롯 %d에 현재 장면을 저장했습니다.",
			"Current scene saved to slot %d.", slot, slot)
		AudioManager.play("ink_confirm")
	else:
		_story_save_notice = _tr("저장에 실패했습니다.", "Save failed.")
	_replace_story_popup_with_save_page()

func _load_story_from_slot(slot: int) -> void:
	var live_state_before_load: Dictionary = GameState.serialize().duplicate(true)
	var pending_story_queue_before_load := GameState.pending_story_queue.duplicate(true)
	var story_return_scene_before_load := GameState.story_return_scene
	var returning_from_story_before_load := GameState.returning_from_story
	var story_replay_mode_before_load := GameState.story_replay_mode
	if not SaveManager.load_game(slot):
		_restore_live_story_state_after_failed_load(
			live_state_before_load, pending_story_queue_before_load,
			story_return_scene_before_load, returning_from_story_before_load,
			story_replay_mode_before_load)
		_story_save_notice = _tr("불러오기에 실패했습니다.", "Load failed.")
		_replace_story_popup_with_save_page()
		return
	if _is_public_story_demo() and not _restore_story_demo_controller_session(
			SaveManager.peek_loaded_resume_context(), slot):
		# SaveManager restores GameState before StoryMode can validate the paired
		# controller checkpoint. A foreign or damaged slot must therefore roll
		# the live scene back instead of leaving two different months in memory.
		_restore_live_story_state_after_failed_load(
			live_state_before_load, pending_story_queue_before_load,
			story_return_scene_before_load, returning_from_story_before_load,
			story_replay_mode_before_load)
		SaveManager.clear_loaded_resume_context()
		_story_save_notice = _tr("불러오기에 실패했습니다.", "Load failed.")
		_replace_story_popup_with_save_page()
		return
	_transitioning = true
	_stop_story_choice_countdown()
	GameState.story_replay_mode = false
	SceneTransition.go(SaveManager.loaded_scene_path())


func _restore_live_story_state_after_failed_load(
		serialized_state: Dictionary, pending_queue: Array,
		return_scene: String, returning_from_story: bool,
		replay_mode: bool) -> void:
	GameState.load_from_dict(serialized_state)
	GameState.pending_story_queue = pending_queue.duplicate(true)
	GameState.story_return_scene = return_scene
	GameState.returning_from_story = returning_from_story
	GameState.story_replay_mode = replay_mode

func _return_to_story_settings() -> void:
	if is_instance_valid(_audio_settings_popup):
		var old_popup := _audio_settings_popup
		_audio_settings_popup = null
		old_popup.hide()
		old_popup.queue_free()
	_create_story_settings_popup("save", false)

func _focus_first_story_save_control() -> void:
	if not is_instance_valid(_audio_settings_popup):
		return
	for node in _audio_settings_popup.find_children("*", "Button", true, false):
		if node is Button and bool((node as Button).get_meta("story_save_control", false)) \
				and not (node as Button).disabled:
			(node as Button).grab_focus()
			return

func _pause_story_countdown_for_settings() -> void:
	_settings_countdown_remaining_msec = -1
	_settings_countdown_total_msec = -1
	if _choice_countdown_deadline_msec <= 0:
		return
	_settings_countdown_remaining_msec = maxi(
		1, _choice_countdown_deadline_msec - Time.get_ticks_msec())
	_settings_countdown_total_msec = maxi(
		_settings_countdown_remaining_msec, _choice_countdown_total_msec)
	_stop_story_choice_countdown()

func _resume_story_countdown_after_settings() -> void:
	var remaining := _settings_countdown_remaining_msec
	var total := _settings_countdown_total_msec
	_settings_countdown_remaining_msec = -1
	_settings_countdown_total_msec = -1
	if remaining <= 0 or not _showing_choices or not bool(_current.get("timed", false)):
		return
	_start_story_choice_countdown_msec(remaining, _choice_countdown_default_index, total)

func can_manual_save_story() -> bool:
	var state_allows_save := not _read_only_replay and not is_instance_valid(_time_card) and not SceneTransition.card_blocks_input() and not _first_paragraph_waiting_for_cover and _scene_end_remaining <= 0.0 \
			and not _transitioning \
			and not _story_scene_transition_active \
			and not _current.is_empty()
	return state_allows_save and (not _is_public_story_demo() \
		or not _story_demo_controller_session_snapshot().is_empty())

func build_save_resume_context() -> Dictionary:
	if not can_manual_save_story():
		return {}
	var story_demo_session := {}
	if _is_public_story_demo():
		story_demo_session = _story_demo_controller_session_snapshot()
		if story_demo_session.is_empty():
			return {}
	var timer_remaining := -1
	var timer_total := -1
	if _settings_countdown_remaining_msec > 0:
		timer_remaining = _settings_countdown_remaining_msec
		timer_total = _settings_countdown_total_msec
	elif _choice_countdown_deadline_msec > 0:
		timer_remaining = maxi(1, _choice_countdown_deadline_msec - Time.get_ticks_msec())
		timer_total = maxi(timer_remaining, _choice_countdown_total_msec)
	var saved_paragraph_index := clampi(
		_para_index, 0, maxi(0, _paragraphs.size() - 1))
	var saved_paragraph_length := maxi(1, _type_full.length())
	var waiting_for_text := _direction_beat_waiting or (is_instance_valid(_interaction_beat) \
			and _pending_after_result and _para_index == 0)
	var paragraph_type_ratio := (
		clampf(float(_type_pos) / float(saved_paragraph_length), 0.0, 1.0)
		if _typing else 1.0)
	if waiting_for_text:
		paragraph_type_ratio = 0.0
	var source_paragraph_index := _story_source_paragraph_index(
		saved_paragraph_index)
	var source_text_progress := _story_source_page_progress(
		saved_paragraph_index, paragraph_type_ratio)
	var source_paragraph_count := _story_source_paragraph_count()
	var resume_context := {
		"kind": "story",
		"scene": "res://scenes/StoryMode.tscn",
		"return_scene": GameState.story_return_scene if not GameState.story_return_scene.is_empty() \
				else "res://scenes/MainGame.tscn",
		"event_id": str(_current.get("id", "")),
		"queue": _queue.duplicate(true),
		"phase": _story_resume_phase(),
		"paragraph_index": saved_paragraph_index,
		"paragraph_was_typing": _typing or waiting_for_text,
		"type_pos": _type_pos,
		"paragraph_type_ratio": paragraph_type_ratio,
		"source_paragraph_index": source_paragraph_index,
		"source_text_progress": source_text_progress,
		"source_paragraph_count": source_paragraph_count,
		"story_locale": LocaleManager.language,
		"pending_result_choice_index": _pending_result_choice_index,
		"pending_follow_up": _pending_follow_up,
		"next_transition_mode": _next_transition_mode,
		"current_transition_mode": _current_transition_mode,
		"next_transition_contract": _next_transition_contract.duplicate(true),
		"current_transition_contract": _current_transition_contract.duplicate(true),
		"timer_remaining_msec": 0 if _reminder_event == _current.get("id") else timer_remaining,
		"timer_total_msec": timer_total,
		"timer_default_choice": _choice_countdown_default_index,
		"dialogue_log": {
			"schema": DIALOGUE_LOG_SCHEMA,
			"entries": _dialogue_log_entries.duplicate(true),
			"truncated": _dialogue_log_truncated,
			"resume_history_unavailable": _dialogue_log_resume_history_unavailable,
			"event_serial": _dialogue_log_event_serial,
			"next_serial": _dialogue_log_next_serial,
		},
	}
	if _current.get(JIYEON_SPEECH.TICKET, false):
		resume_context[JIYEON_SPEECH.TICKET] = true
	if _current.has("weekend"):
		resume_context.weekend = _current.weekend.duplicate()
	if _current.has("picnic"):
		resume_context.picnic = _current.picnic.duplicate()
	if _current.has("late_story"):
		resume_context.late_story = _current.late_story.duplicate(true)
	if _current.has("last_coin"):
		resume_context.last_coin = _current.last_coin.duplicate()
	if _current.has("first_day"):
		resume_context.first_day = _current.first_day.duplicate()
	if _current.has("changwon"):
		resume_context.changwon = _current.changwon.duplicate()
	if _current.has("door212"):
		resume_context.door212 = _current.door212.duplicate()
	if _current.has("three_paths"):
		resume_context.three_paths = _current.three_paths.duplicate()
	if _current.has("arrival"):
		resume_context.arrival = _current.arrival.duplicate()
	if _current.has("guarantor"):
		resume_context.guarantor = _current.guarantor.duplicate()
	if _current.has("deadline"):
		resume_context.deadline = _current.deadline.duplicate()
	if _current.has("family_door"):
		resume_context["family_door"] = _current.family_door.duplicate()
		if _current.has("family_ward") and not _pending_after_result:
			resume_context["family_ward"] = _current.family_ward
	if _current.has("autumn_answers"):
		resume_context["autumn_answers"] = _current.autumn_answers
	if _current.has("trip_replies"):
		resume_context["trip_replies"] = _current.trip_replies
	if _current.has("reunion_replies"):
		resume_context["reunion_replies"] = _current.reunion_replies
	if _current.has("locker_step"):
		resume_context["locker_step"] = _current.locker_step
		resume_context["locker_reply"] = _current.locker_reply
	if _current.get("december_call", false):
		resume_context["december_call"] = true
	var exchange := _exchange_index(saved_paragraph_index)
	if exchange >= 0 and not _showing_choices:
		var span := _exchange_progress(_exchange_pages(source_paragraph_index, exchange))
		resume_context["exchange_index"] = exchange
		resume_context["exchange_progress"] = clampf(inverse_lerp(span.x, span.y, source_text_progress), 0.0, 1.0)
	if not story_demo_session.is_empty():
		story_demo_session = STORY_DEMO_CONTROLLER \
			.reconcile_story_demo_session_with_live_receipts(
				story_demo_session, resume_context)
		if story_demo_session.is_empty():
			return {}
		resume_context["story_demo_controller_session"] = story_demo_session
	var current_event_id := str(_current.get("id", ""))
	if current_event_id == YEAR_THREE.DAEUN_EVENING:
		resume_context["daeun_evening_investment"] = _daeun_evening_investment
	if current_event_id in [
		DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID,
		DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID,
		DEMO_CORE_LOOP_V2.FIRST_BILL_LEDGER_ID,
	]:
		var first_bill_snapshot := \
			DEMO_CORE_LOOP_V2.validated_first_bill_replay_snapshot(
				_first_bill_replay_snapshot)
		if first_bill_snapshot.is_empty():
			first_bill_snapshot = \
				DEMO_CORE_LOOP_V2.build_first_bill_replay_snapshot()
		if not first_bill_snapshot.is_empty():
			resume_context["first_bill_replay_snapshot"] = first_bill_snapshot
	var post_ledger_resume := \
		_validated_first_bill_post_ledger_resume_context(
			_first_bill_post_ledger_resume_context)
	if not post_ledger_resume.is_empty():
		resume_context["first_bill_post_ledger_resume"] = post_ledger_resume
	return resume_context


func _story_demo_controller_session_snapshot() -> Dictionary:
	if not _is_public_story_demo():
		return {}
	for candidate_path in [
		STORY_DEMO_SESSION_PATH,
		"%s.tmp" % STORY_DEMO_SESSION_PATH,
		"%s.bak" % STORY_DEMO_SESSION_PATH,
	]:
		if not FileAccess.file_exists(candidate_path):
			continue
		var file := FileAccess.open(candidate_path, FileAccess.READ)
		if file == null:
			continue
		var parser := JSON.new()
		var parse_error := parser.parse(file.get_as_text())
		file.close()
		if parse_error != OK:
			continue
		var parsed: Variant = parser.data
		var session := _validated_story_demo_controller_session(parsed)
		if session.is_empty():
			continue
		# The live GameState owns any choice already made inside this scene. A
		# structurally plausible primary can still violate the exact route prefix,
		# so accept a candidate only after semantic reconciliation succeeds. This
		# preserves the chance to recover from a valid .tmp or .bak checkpoint.
		session = STORY_DEMO_CONTROLLER \
			.reconcile_story_demo_session_with_live_receipts(session)
		if not session.is_empty():
			return session
	return {}


func _validated_story_demo_controller_session(raw_session: Variant) -> Dictionary:
	if not raw_session is Dictionary:
		return {}
	var session: Dictionary = (raw_session as Dictionary).duplicate(true)
	if int(session.get("schema_version", 0)) != STORY_DEMO_SESSION_SCHEMA \
			or str(session.get("profile", "")) != STORY_DEMO_PROFILE \
			or str(session.get("phase", "")) != "story":
		return {}
	var month := int(session.get("current_month", 0))
	var elapsed_weeks := int(session.get("elapsed_weeks", -1))
	var settlement_count := int(session.get("monthly_pressure_count", -1))
	if month < 1 or month > 6 \
			or elapsed_weeks != (month - 1) * 4 \
			or settlement_count != month - 1:
		return {}
	for key in ["choices", "settlements", "completed_event_ids", "closed_months"]:
		if not session.get(key, null) is Array:
			return {}
	if (session.get("settlements", []) as Array).size() != settlement_count \
			or (session.get("closed_months", []) as Array).size() != settlement_count \
			or not session.get("game_state", null) is Dictionary:
		return {}
	return session


func _restore_story_demo_controller_session(
		resume_context: Variant, resume_slot: int = -1) -> bool:
	if not _is_public_story_demo() or not resume_context is Dictionary:
		return false
	var context: Dictionary = resume_context
	if str(context.get("kind", "")) != "story" \
			or str(context.get("scene", "")) != "res://scenes/StoryMode.tscn" \
			or str(context.get("return_scene", "")) != STORY_DEMO_RETURN_SCENE:
		return false
	var session := _validated_story_demo_controller_session(
		context.get("story_demo_controller_session", {}))
	if session.is_empty():
		return false
	STORY_DEMO_CONTROLLER.install_story_demo_runtime_events()
	session = STORY_DEMO_CONTROLLER \
		.reconcile_story_demo_session_with_live_receipts(session, context)
	if session.is_empty():
		return false
	if resume_slot >= 1 and resume_slot <= SaveManager.SLOT_COUNT:
		session["story_resume_slot"] = resume_slot
	return _write_story_demo_controller_session(session)


func _write_story_demo_controller_session(session: Dictionary) -> bool:
	return STORY_DEMO_CONTROLLER.write_verified_story_demo_session(session)

func _validated_first_bill_post_ledger_resume_context(
		raw_context: Variant) -> Dictionary:
	if not raw_context is Dictionary:
		return {}
	var context: Dictionary = (raw_context as Dictionary).duplicate(true)
	if str(context.get("kind", "")) != "story" \
			or str(context.get("event_id", "")) \
				!= "v2_hyunsu_exam_morning_echo" \
			or str(context.get("phase", "")) != "result" \
			or str(context.get("story_locale", "")) not in ["ko", "en"]:
		return {}
	var event: Dictionary = DataRegistry.find_event(
		"v2_hyunsu_exam_morning_echo")
	var raw_choices: Variant = event.get("choices", [])
	var choice_index := int(context.get("pending_result_choice_index", -1))
	if event.is_empty() or not raw_choices is Array \
			or choice_index < 0 \
			or choice_index >= (raw_choices as Array).size():
		return {}
	var raw_queue: Variant = context.get("queue", [])
	if not raw_queue is Array or (raw_queue as Array).size() > 16:
		return {}
	var queue: Array = []
	for raw_event_id in raw_queue as Array:
		if not raw_event_id is String:
			return {}
		var queued_id := str(raw_event_id).strip_edges()
		if queued_id.is_empty() or queued_id in [
			DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID,
			DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID,
			DEMO_CORE_LOOP_V2.FIRST_BILL_LEDGER_ID,
		] or DataRegistry.find_event(queued_id).is_empty() \
				or queue.has(queued_id):
			return {}
		queue.append(queued_id)
	context["queue"] = queue
	context.erase("first_bill_post_ledger_resume")
	var encoded := JSON.stringify(context)
	if encoded.to_utf8_buffer().size() > 65_536:
		return {}
	var decoded: Variant = JSON.parse_string(encoded)
	return decoded if decoded is Dictionary else {}

func _story_resume_phase() -> String:
	if _is_chapter_card:
		return "chapter"
	if _pending_after_result:
		return "result"
	if _showing_choices:
		return "choices"
	return "prose"

func _apply_story_resume_context(context: Dictionary) -> void:
	if str(context.get("event_id", "")) != str(_current.get("id", "")):
		push_warning("StoryMode: resume event no longer matches the loaded event.")
		return
	_next_transition_mode = str(context.get("next_transition_mode", ""))
	_current_transition_mode = str(context.get("current_transition_mode", ""))
	var next_transition_variant: Variant = context.get("next_transition_contract", {})
	_next_transition_contract = (
		(next_transition_variant as Dictionary).duplicate(true)
		if next_transition_variant is Dictionary else {})
	var current_transition_variant: Variant = context.get("current_transition_contract", {})
	_current_transition_contract = (
		(current_transition_variant as Dictionary).duplicate(true)
		if current_transition_variant is Dictionary else {})
	var phase := str(context.get("phase", "prose"))
	if phase == "chapter" or _is_chapter_card:
		return
	# The saved page is already on the far side of any cut. Build its
	# location, cast and sound synchronously without covering it with the
	# opening frame or swallowing the first confirm. Live reveals still play.
	if _story_scene_transition_active:
		_finish_story_scene_transition()
	_restoring_story_frame = true
	# A saved choice or reply is past the caller's introduction. Its own
	# paragraph numbers start over at zero. Restore the call before applying
	# any result cut, including a disconnect on the first narrated line.
	if phase in ["choices", "result"] and _current_presentation.get("channel") == "phone":
		_maybe_reveal_event_portrait(_event_portrait_reveal_paragraph)
	match phase:
		"choices":
			# Reaching the rail proves its pre-choice interaction already ended.
			_interaction_before_choices_done = str(_current.id)
			_restore_story_paragraph(context, false)
			if str(_current.get("id", "")) in [M03_JIYEON_CRASH, YEAR_TWO.TWENTY_SIGNAL, M27_JAEHYUK_PITCH]:
				_maybe_reveal_event_cg(_event_cg_reveal_paragraph)
			elif str(_current.get("id", "")) in [SINCHON_REUNION, SINCHON_OFFER]:
				_maybe_change_event_background(1)
				_maybe_reveal_event_portrait(1)
			if _patient_phone() and int(context.get("timer_remaining_msec", -1)) == 0:
				_reminder_event = str(_current.id)
			_show_choices()
			if bool(_current.get("timed", false)) and not _read_only_replay:
				var remaining := int(context.get("timer_remaining_msec", -1))
				if remaining > 0:
					var total: int = maxi(remaining, int(context.get(
						"timer_total_msec", remaining)))
					_stop_story_choice_countdown()
					_start_story_choice_countdown_msec(
						remaining,
						int(context.get("timer_default_choice", 0)),
						total)
		"result":
			_restore_story_result(context)
		_:
			_restore_story_paragraph(context, false)
	_restoring_story_frame = false

func _restore_story_result(context: Dictionary) -> void:
	var choices: Array = _current.get("choices", [])
	var choice_index := int(context.get("pending_result_choice_index", -1))
	if choice_index < 0 or choice_index >= choices.size():
		push_warning("StoryMode: result resume choice is no longer valid.")
		_pending_follow_up = ""
		_load_next_event()
		return
	var choice: Dictionary = choices[choice_index]
	_pending_result_choice_index = choice_index
	_pending_follow_up = str(context.get(
		"pending_follow_up", _choice_follow_up_id(
			choice, str(_current.get("id", "")), choice_index)))
	# An old result-page save can still name the late-night scene before
	# close_result has handed anything to the story queue.
	if not _read_only_replay and _pending_follow_up == FULL_STORY_FLOW.CASINO_CLOCKS:
		_pending_follow_up = FULL_STORY_FLOW.live_follow_up_id(_pending_follow_up)
	if GameState.chapter5_causal_is_owned_event(str(_current.get("id", ""))):
		# The W217 source still carries an old immediate follow-up to the W219
		# decision. Exact-week routing owns every Chapter 5 edge, including resume.
		_pending_follow_up = ""
		_queue_chapter5_same_turn_ingress()
	if GameState.chapter5_finale_is_owned_event(str(_current.get("id", ""))):
		# Finale edges, including signature -> outbound on W240, are recovered
		# from the durable stage ledger rather than an authored follow-up string.
		_pending_follow_up = ""
		_queue_chapter5_finale_same_turn_ingress()
	# A delayed result CG keeps the last prose location until its reveal.
	# Cold loading initially renders prose page 0, unlike a live choice.
	var result_cg_id := str(choice.get("result_cg", _current.get("result_cg", "")))
	var result_cg_reveal := int(choice.get(
		"result_cg_reveal_paragraph", _current.get("result_cg_reveal_paragraph", 0)))
	if not _event_paragraph_backgrounds.is_empty() and result_cg_reveal > 0 \
			and not result_cg_id.is_empty() \
			and ImageRegistry.has_texture(ImageRegistry.get_cg(result_cg_id)):
		_maybe_change_event_background(_story_source_paragraph_count() - 1)
	_pending_after_result = true
	_showing_choices = false
	_choice_box.visible = false
	# Cold result loading has no preceding choice dock to capture this state.
	_name_panel_visible_before_choices = is_instance_valid(_name_panel) and _name_panel.visible
	_set_choice_dock_active(false)
	_set_portrait_choice_focus(false)
	_apply_choice_result_visual(choice)
	if _story_choice_has_visible_result(choice):
		_show_story_result_record(choice, false)
	_apply_story_page_data(_localized_result_page_data(choice_index))
	_restore_story_paragraph(context, true)

func _restore_story_paragraph(context: Dictionary, result_phase: bool) -> void:
	_w208_scan_reveal_at = -1
	_w208_scan_consumed = false
	_w190_paper_reveal_at = -1
	_w190_paper_consumed = false
	_w227_pen_reveal_at = -1
	_w227_pen_consumed = false
	_w230_pen_reveal_at = -1
	_w230_pen_consumed.clear()
	_w235_paper_reveal_at = -1
	_w235_paper_consumed = false
	_w237_page_reveal_at = -1
	_w237_page_consumed = false
	_w239_pen_reveal_at = -1
	_w239_pen_consumed = false
	_w239_paper_reveal_at = -1
	_w239_paper_consumed = false
	_w240_general_pen_reveal_at = -1
	_w240_general_pen_consumed = false
	_w240_outbound_pen_reveal_at = -1
	_w240_outbound_pen_consumed = false
	if _paragraphs.is_empty():
		return
	var was_typing := bool(context.get("paragraph_was_typing", false))
	var restored_type_ratio := clampf(
		float(context.get("paragraph_type_ratio", 1.0)), 0.0, 1.0)
	var has_source_position := context.has("source_paragraph_index") \
			and context.has("source_text_progress")
	var phase := str(context.get("phase", "result" if result_phase else "prose"))
	var saved_locale := str(context.get("story_locale", "")).strip_edges()
	if _is_w190_belongings_scene():
		var raw_source: Variant = context.get("source_paragraph_index", null)
		var raw_progress: Variant = context.get("source_text_progress", null)
		var located := has_source_position \
			and typeof(raw_source) in [TYPE_INT, TYPE_FLOAT] \
			and typeof(raw_progress) in [TYPE_INT, TYPE_FLOAT]
		if located:
			located = is_finite(float(raw_source)) and floorf(float(raw_source)) == float(raw_source) \
				and float(raw_source) >= 0.0 and is_finite(float(raw_progress)) \
				and float(raw_progress) >= 0.0 and float(raw_progress) <= 1.0
		var paper_source := _w190_paper_source_index()
		# Only a located prose position can retain a future paper action.
		# Another translation cannot prove a current short clause is unread;
		# an earlier source still leaves the later cafe fold definitely future.
		_w190_paper_consumed = result_phase or phase != "prose" \
			or not located or saved_locale not in LocaleManager.SUPPORTED_LANGUAGES
		if located and not _w190_paper_consumed:
			_w190_paper_consumed = int(raw_source) > paper_source \
				or (int(raw_source) == paper_source and saved_locale != LocaleManager.language)
	if _w227_pen_result_active() and (not has_source_position \
			or saved_locale.is_empty() or saved_locale != LocaleManager.language):
		# Proportional progress in another translation cannot prove this short
		# writing action is still ahead. Restore the page, never invent a replay.
		_w227_pen_consumed = true
	if _w239_pen_result_active() and (not has_source_position \
			or saved_locale.is_empty() or saved_locale != LocaleManager.language \
			or int(context.get("source_paragraph_index", -1)) != 0):
		# Only the same translation's current source0 can prove an unread name.
		_w239_pen_consumed = true
	if _w239_paper_result_active() and (not has_source_position \
			or saved_locale.is_empty() or saved_locale != LocaleManager.language \
			or int(context.get("source_paragraph_index", -1)) != 0):
		# Neither another translation nor a later/legacy page proves an unread fold.
		_w239_paper_consumed = true
	if _w240_general_pen_result_active() and (not has_source_position \
			or saved_locale.is_empty() or saved_locale != LocaleManager.language \
			or int(context.get("source_paragraph_index", -1)) != 0):
		# A different/currently unlocated source cannot prove this pen beat unread.
		_w240_general_pen_consumed = true
	if _w240_outbound_pen_result_active() and (not has_source_position \
			or saved_locale.is_empty() or saved_locale != LocaleManager.language \
			or int(context.get("source_paragraph_index", -1)) != 0):
		# Later pages and uncertain translated/legacy positions cannot replay ink.
		_w240_outbound_pen_consumed = true
	if _w230_pen_result_active():
		var saved_pen_source := int(context.get("source_paragraph_index", -1))
		for source_index in range(2):
			if not has_source_position or saved_locale.is_empty() \
					or source_index < saved_pen_source \
					or (source_index == saved_pen_source and saved_locale != LocaleManager.language):
				# A different translation cannot locate the current stroke exactly.
				# The next authored source is still future, not a completed action.
				_w230_pen_consumed[str(source_index)] = true
	if _w235_paper_result_active():
		var saved_paper_source := int(context.get("source_paragraph_index", -1))
		if not has_source_position or saved_locale.is_empty() or saved_paper_source not in [0, 1] \
				or (saved_paper_source == 1 and saved_locale != LocaleManager.language):
			# A named translation's source0 is before the return. Cross-language
			# source1 and legacy pages without position/locale proof are ambiguous.
			_w235_paper_consumed = true
	if _w237_page_result_active():
		var saved_page_source := int(context.get("source_paragraph_index", -1))
		if not has_source_position or saved_locale.is_empty() or saved_page_source not in [0, 1] \
				or (saved_page_source == 1 and saved_locale != LocaleManager.language):
			# The page turn is still future in a named source0 save. Source1 in
			# another translation, or missing legacy proof, cannot locate it safely.
			_w237_page_consumed = true
	var current_source_count := _story_source_paragraph_count()
	var saved_source_count := int(context.get("source_paragraph_count", -1))
	var locale_structure_changed := not saved_locale.is_empty() \
			and saved_locale != LocaleManager.language \
			and (saved_source_count < 0 \
				or saved_source_count != current_source_count)
	var legacy_position_is_unsafe := not has_source_position \
			and phase in ["prose", "result"]
	# Early copies put a deleted monologue before the sent message. Resume the
	# committed result at its start so the old cursor cannot skip the sent message.
	var old_final_message := _w240_final_week_lights_active() and saved_source_count == 3 and current_source_count == 2
	if locale_structure_changed or legacy_position_is_unsafe or old_final_message:
		# Localized overlays do not all share the same blank-line boundaries.
		# Rewinding the current phase is conservative but cannot reveal a line
		# that was still in the future in the language used for the save.
		_para_index = _first_story_page_for_source(0)
		restored_type_ratio = 0.0
		was_typing = true
	elif has_source_position:
		var saved_source := int(context.get("source_paragraph_index", 0))
		var saved_progress := float(context.get("source_text_progress", 0.0))
		# W132's fourth reply replaced one transfer paragraph with two
		# account-number lines. Resume the replacement from the start or
		# stay on the same evening line, with or without the coffee memory.
		if result_phase and _current.get("id") == GUARANTOR.I.CAFE and _pending_result_choice_index == 3 \
				and saved_source_count in [12, 14] and current_source_count == saved_source_count + 3:
			# Align completed lines with the cursor so a page read before
			# saving cannot appear twice. Do not synthesize unread lines.
			for i in range(_dialogue_log_entries.size() - 1, -1, -1):
				var entry: Dictionary = _dialogue_log_entries[i]
				if entry.event_serial != _dialogue_log_event_serial or entry.kind != "result" or entry.choice_index != 3:
					continue
				if entry.source_paragraph_index > 5:
					entry.source_paragraph_index += 1
				elif entry.source_paragraph_index == 5 and saved_source == 5:
					_dialogue_log_entries.remove_at(i)
			if saved_source == 5:
				saved_progress = 0.0
				was_typing = true
			elif saved_source > 5:
				saved_source += 1
		var bounds := _exchange_pages(saved_source, int(context.get("exchange_index", -1)))
		if bounds.x >= 0:
			var span := _exchange_progress(bounds)
			saved_progress = lerpf(span.x, span.y, clampf(float(context.get("exchange_progress", 0.0)), 0.0, 1.0))
		var restored_position := _story_restore_position_for_source_progress(
			saved_source, saved_progress)
		_para_index = int(restored_position.get("page_index", 0))
		restored_type_ratio = clampf(
			float(restored_position.get("type_ratio", restored_type_ratio)), 0.0, 1.0)
		if bounds.x >= 0:
			if _para_index < bounds.x:
				_para_index = bounds.x
				restored_type_ratio = 0.0
			elif _para_index > bounds.y:
				_para_index = bounds.y
				restored_type_ratio = 1.0
		var first_ktx_result := result_phase and not _first_ktx_cut_pages.is_empty()
		if first_ktx_result or (_result_location_cut_page >= 0 \
				and (result_phase or _full_w19_reunion \
					or str(_current.get("id", "")) in [M23_PARENTS, W197_DEADLINE])):
			var saved_page := int(context.get("paragraph_index", -1))
			var saved_ratio: float = clampf(float(context.get("paragraph_type_ratio", 1.0)), 0.0, 1.0)
			# A v4 save at either side of the return to Seoul has an exact
			# physical page and cursor. Rewording the corridor changes the
			# paragraph ratio, but must not move an unread arrival backwards.
			var at_return_cut := result_phase and _is_w96_return_choice() and saved_source == 1 \
					and saved_progress > 0.0 and saved_progress < 1.0 \
					and ((saved_page == _result_location_cut_page and was_typing and is_zero_approx(saved_ratio)) \
						or (saved_page + 1 == _result_location_cut_page and not was_typing and is_equal_approx(saved_ratio, 1.0)))
			if saved_locale == LocaleManager.language and saved_page >= 0 \
					and saved_page < _paragraphs.size() \
					and _story_source_paragraph_index(saved_page) == saved_source \
					and (at_return_cut or is_equal_approx(_story_source_page_progress(saved_page, saved_ratio), saved_progress)):
				# Adjacent physical pages share an offset at the exact cut.
				_para_index = saved_page
				restored_type_ratio = saved_ratio
			elif saved_locale != LocaleManager.language \
					and (first_ktx_result \
						or saved_source == _story_source_paragraph_index(_result_location_cut_page)):
				# A different translation can put the cut at a different ratio.
				_para_index = _first_story_page_for_source(saved_source)
				restored_type_ratio = 0.0
				was_typing = true
	else:
		_para_index = clampi(
			int(context.get("paragraph_index", 0)), 0, _paragraphs.size() - 1)
	var source_paragraph_index := _story_source_paragraph_index(_para_index)
	if str(_current.get("id", "")) == W208_REFERENCE_DELIVERY and source_paragraph_index == 1 \
			and not saved_locale.is_empty() and saved_locale != LocaleManager.language:
		# A cross-language cold restore only knows proportional text progress.
		# It can't prove this one-shot was still ahead in the saved translation.
		_w208_scan_consumed = true
	_refresh_story_paragraph_presentation(source_paragraph_index)
	if (_current.get("id") == DECISION_PHONE.TABLE or _current.get("id") in DECISION_PHONE.REMOTE_OBJECTS) and not _pending_after_result and not _showing_choices:
		_present_decision_phone("", "", true)
	_sync_ward_home_page()
	_apply_authored_result_location()
	_maybe_change_event_background(source_paragraph_index)
	_maybe_reveal_event_portrait(source_paragraph_index)
	_maybe_reveal_event_cg(source_paragraph_index)
	_sync_dialogue_band_speaker()
	if bool(BGMPlayer.scene_audio_contract(str(_current.get("id", "")), _event_cg_id).get("sequence_mix", false)):
		BGMPlayer.restore_sequence_music(_current, _event_cg_id)
		if result_phase and str(_current.get("id", "")) == "arc_father_passing_hospital_room":
			BGMPlayer.clear_ambience_immediate()
		if str(_current.get("id", "")) == "arc_father_passing" and (result_phase or phase == "choices" or source_paragraph_index >= 2):
			BGMPlayer.clear_ambience_immediate()
	elif str(_current.get("id", "")) == SINCHON_REUNION:
		# Restore the sustained theme, not the already-occurred car one-shot.
		if result_phase or source_paragraph_index >= 2 or phase == "choices":
			BGMPlayer.play_scene_paragraph_music(_current, "", 2)
	elif str(_current.get("id", "")) == SINCHON_OFFER:
		# The car has already arrived on a restored prose/result page.
		pass
	elif str(_current.get("id", "")) == HYUNSU_CONNECTED_CALL:
		# The room is restored, but the momentary sound over the line has passed.
		pass
	elif str(_current.get("id", "")) == W57_FATHER_MEDICATION:
		# The received text is already present on every resumed page.
		pass
	elif _full_w19_reunion:
		# Restore the sustained score after its authored entrance, never the
		# message one-shot. Result prose has its own source indices.
		if result_phase or source_paragraph_index >= 1 or phase == "choices":
			BGMPlayer.play_scene_paragraph_music(_current, "", 1)
	elif result_phase and _is_w220_cafe_choice():
		BGMPlayer.play_scene_paragraph_music(_current, "", 1)
	elif result_phase and _is_w192_door_result():
		# A saved result has already passed the score's prose entrance.
		BGMPlayer.play_scene_paragraph_music(_current, "", 2)
	elif str(_current.get("id", "")) == W197_DEADLINE:
		# The folder belongs to live reading. Reload directly into the unscored room.
		BGMPlayer.enter_ambient_bed(0.0)
	elif str(_current.get("id", "")) == W216_REVIEW:
		# The papers were opened before this save. Restore the score, not the
		# live source0 handling cue, even when resuming another prose page.
		# Retire the prior screen's idle fade before reconstructing playback.
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.play_scene_paragraph_music(_current, "", 0)
	elif str(_current.get("id", "")) == W220_CONSENT_RECEIPT:
		# Loading a page is not a new paper action. A later live arrival at
		# source2 still owns its cue when the saved page was before it.
		# Finish the old screen's idle fade before restoring the held score.
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.play_scene_paragraph_music(_current, "", 0)
	elif str(_current.get("id", "")) == W240_GENERAL_OUTBOUND:
		# A resumed outbound page restores the held score, not the earlier ink.
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.play_scene_paragraph_music(_current, "", 0)
	elif str(_current.get("id", "")) == W239_FATHER_PASSED:
		# The paper was handled on the original visit. Reconstruct only grief;
		# an unread same-language result clause can still own its later action.
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.play_scene_paragraph_music(_current, "", 0)
	elif str(_current.get("id", "")) in [W227_FILING, W230_CAFE, W237_RECORD, W238_REMAINING, W239_FATHER_ALIVE, W240_GENERAL_SACRIFICE]:
		# Restore only the admitted score, not the visit's momentary actions.
		# An unread physical clause may still own its later live one-shot.
		BGMPlayer.enter_ambient_bed(0.0)
		if result_phase or phase == "choices" or source_paragraph_index >= 1:
			BGMPlayer.play_scene_paragraph_music(_current, "", 1)
	elif str(_current.get("id", "")) == W235_NOTICE:
		# This notice has no score. Loading its text isn't a fresh paper action;
		# a still-unread return clause can own the later live one-shot instead.
		BGMPlayer.enter_ambient_bed(0.0)
	elif not _current.has("family_pages") and str(_current.get("id", "")) == W117_JAEHYUK_COUNTER:
		# Restore the sustained score only if the authored entrance was passed.
		# No contact, police, or navigation one-shot belongs to resume.
		if result_phase or source_paragraph_index >= 2 or phase == "choices":
			BGMPlayer.play_scene_paragraph_music(_current, "", 2)
	elif _resume_first_year_room_only():
		# Resume the room and score without performing an already-seen action again.
		var music: Dictionary = BGMPlayer.scene_audio_contract(str(_current.id), _event_cg_id).get("music", {})
		var entrance := int(music.get("start_paragraph", -1))
		if entrance >= 0 and (result_phase or phase == "choices" or source_paragraph_index >= entrance):
			BGMPlayer.play_scene_paragraph_music(_current, _event_cg_id, entrance)
		if _current.id == DECISION_PHONE.TABLE and phase != "choices" and not result_phase:
			_present_decision_phone("", "", true)
	elif result_phase and str(_current.get("id", "")) == GOSHIWON_MOVEOUT:
		# The street and its quiet bed are restored above. The passing car
		# belongs only to the first live crossing, not opening a saved result.
		pass
	elif result_phase:
		AudioManager.play_scene_result_paragraph_cues(
			str(_current.get("id", "")), _event_cg_id,
			_pending_result_choice_index, source_paragraph_index)
	else:
		_play_current_paragraph_audio(source_paragraph_index)
	var paragraph := str(_paragraphs[_para_index])
	var saved_type_pos: int
	if has_source_position:
		saved_type_pos = clampi(
			int(roundf(float(paragraph.length()) * restored_type_ratio)),
			0, paragraph.length())
	else:
		saved_type_pos = clampi(
			int(context.get("type_pos", paragraph.length())), 0, paragraph.length())
	saved_type_pos = _wedding_night_type_position(saved_type_pos, paragraph.length(),
		float(context.get("source_text_progress", 1.0)))
	_type_full = paragraph
	_auto_wait = -1.0
	# Repagination can merge the next unread page into a finished page.
	if (was_typing or restored_type_ratio < 1.0 or (_is_wedding_night_result() and source_paragraph_index == 0)) \
			and saved_type_pos < paragraph.length():
		_start_typing(paragraph)
		_type_pos = saved_type_pos
		_body_lbl.text = paragraph.substr(0, saved_type_pos)
		_rebind_w208_scan_reveal()
		_rebind_w190_paper_reveal()
		_rebind_w227_pen_reveal()
		_rebind_w230_pen_reveal()
		_rebind_w235_paper_reveal()
		_rebind_w237_page_reveal()
		_rebind_w239_pen_reveal()
		_rebind_w239_paper_reveal()
		_rebind_w240_general_pen_reveal()
		_rebind_w240_outbound_pen_reveal()
		_sync_w240_final_week_lights()
		_sync_w239_empty_chair()
		return
	_type_pos = paragraph.length()
	_typing = false
	_body_lbl.text = paragraph
	_rebind_w208_scan_reveal()
	_rebind_w190_paper_reveal()
	_rebind_w227_pen_reveal()
	_rebind_w230_pen_reveal()
	_rebind_w235_paper_reveal()
	_rebind_w237_page_reveal()
	_rebind_w239_pen_reveal()
	_rebind_w239_paper_reveal()
	_rebind_w240_general_pen_reveal()
	_rebind_w240_outbound_pen_reveal()
	_sync_w240_final_week_lights()
	_sync_w239_empty_chair()
	_sync_wedding_lights_out(true)
	_record_current_dialogue_source()
	_refresh_continue_hint_text()
	_continue_hint.visible = true
	_arm_auto_advance(paragraph)

func _build_story_ink_transition_layer() -> void:
	_story_ink_transition_layer = Control.new()
	_story_ink_transition_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_ink_transition_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_ink_transition_layer.visible = false
	_story_ink_transition_layer.z_index = 86
	_story_ink_transition_layer.draw.connect(_draw_story_ink_transition)
	add_child(_story_ink_transition_layer)

func _build_story_scene_transition_snapshots() -> void:
	_story_transition_snapshot = TextureRect.new()
	_story_transition_snapshot.resized.connect(DOOR_VIEW.FRAME.reframe.bind(_story_transition_snapshot))
	_story_transition_snapshot.name = "StoryTransitionBackground"
	_story_transition_snapshot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_story_transition_snapshot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_story_transition_snapshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_story_transition_snapshot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_transition_snapshot.visible = false
	add_child(_story_transition_snapshot)

	_story_transition_inset = Panel.new()
	_story_transition_inset.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_story_transition_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_transition_inset.hide()
	add_child(_story_transition_inset)

	_story_transition_portrait_snapshot = TextureRect.new()
	_story_transition_portrait_snapshot.name = "StoryTransitionPortrait"
	_story_transition_portrait_snapshot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_story_transition_portrait_snapshot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_story_transition_portrait_snapshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_story_transition_portrait_snapshot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_transition_portrait_snapshot.visible = false
	add_child(_story_transition_portrait_snapshot)

func _normalized_story_scene_transition(mode: String) -> String:
	if mode in [
		"none", "same_location", "remote", "memory_cut", "time_cut",
		"explicit_move", "activity_enter_return", "finale",
	]:
		return mode
	return "none"

func _story_scene_transition_seconds(mode: String) -> float:
	if _living_reduced_motion():
		return 0.24
	match mode:
		"memory_cut":
			return 0.78
		"time_cut":
			return 0.86
		"finale":
			return 1.02
		"activity_enter_return":
			return 0.42
		"explicit_move":
			return 0.54
		_:
			return 0.0

func _capture_story_transition_snapshot() -> bool:
	if not is_instance_valid(_story_transition_snapshot) \
			or not is_instance_valid(_bg_img) or _bg_img.texture == null:
		return false
	var outgoing: TextureRect = _conversation if _conversation.visible else _bg_img
	_story_transition_snapshot.texture = outgoing.texture
	DOOR_VIEW.FRAME.snapshot(_story_transition_snapshot,outgoing)
	_story_transition_snapshot.material = (
		outgoing.material.duplicate(true) if outgoing.material != null else null)
	_story_transition_snapshot.position = outgoing.position
	_story_transition_snapshot.pivot_offset = outgoing.pivot_offset
	_story_transition_snapshot.scale = outgoing.scale
	_story_transition_snapshot_base_scale = outgoing.scale
	# The snapshot leaves the source hierarchy, so carry the source's effective
	# local treatment with it instead of briefly restoring an ungraded frame.
	_story_transition_snapshot_base_modulate = (
		outgoing.modulate * outgoing.self_modulate)
	_story_transition_snapshot.modulate = _story_transition_snapshot_base_modulate
	_story_transition_snapshot.visible = true

	_story_transition_inset.hide()
	_story_transition_portrait_snapshot.visible = false
	_story_transition_portrait_snapshot.texture = null
	_story_transition_portrait_snapshot.material = null
	_story_transition_portrait_base_modulate = Color.WHITE
	if is_instance_valid(_portrait_frame) and _portrait_frame.visible \
			and is_instance_valid(_portrait) and _portrait.visible and _portrait.texture != null:
		_story_transition_portrait_snapshot.texture = _portrait.texture
		_story_transition_portrait_snapshot.stretch_mode = _portrait.stretch_mode
		_story_transition_portrait_snapshot.material = (
			_portrait.material.duplicate(true) if _portrait.material != null else null)
		_story_transition_portrait_snapshot.offset_left = _portrait_frame.offset_left
		_story_transition_portrait_snapshot.offset_right = _portrait_frame.offset_right
		_story_transition_portrait_snapshot.offset_top = _portrait_frame.offset_top
		_story_transition_portrait_snapshot.offset_bottom = _portrait_frame.offset_bottom
		var inset := Vector2.ZERO
		if _portrait_remote_inset:
			# Keep the inset border and the inner crop through the outgoing cut.
			_story_transition_inset.add_theme_stylebox_override("panel", _portrait_frame.get_theme_stylebox("panel"))
			_story_transition_inset.offset_left = _portrait_frame.offset_left
			_story_transition_inset.offset_top = _portrait_frame.offset_top
			_story_transition_inset.offset_right = _portrait_frame.offset_right
			_story_transition_inset.offset_bottom = _portrait_frame.offset_bottom
			_story_transition_inset.pivot_offset = _portrait_frame.pivot_offset
			_story_transition_inset.scale = _portrait_frame.scale
			_story_transition_inset.modulate = _portrait_frame.modulate
			_story_transition_inset.show()
			inset = _portrait.position
			_story_transition_portrait_snapshot.offset_left += inset.x
			_story_transition_portrait_snapshot.offset_top += inset.y
			_story_transition_portrait_snapshot.offset_right -= inset.x
			_story_transition_portrait_snapshot.offset_bottom -= inset.y
		_story_transition_portrait_snapshot.pivot_offset = _portrait_frame.pivot_offset - inset
		_story_transition_portrait_snapshot.scale = _portrait_frame.scale
		_story_transition_portrait_base_scale = _portrait_frame.scale
		# The live portrait is a child of the frame. Reproduce that composite
		# modulate on the detached snapshot, including the Black-future
		# silhouette RGB and alpha, instead of copying only the frame alpha.
		_story_transition_portrait_base_modulate = (
			_portrait_frame.modulate * _portrait.modulate
			* _portrait.self_modulate)
		_story_transition_portrait_snapshot.modulate = (
			_story_transition_portrait_base_modulate)
		_story_transition_portrait_snapshot.visible = true
	return true

func _begin_story_scene_transition(mode: String) -> void:
	if _restoring_story_frame or is_instance_valid(_time_card):
		return
	var normalized := _normalized_story_scene_transition(mode)
	if normalized in ["none", "same_location", "remote"]:
		_story_scene_transition_active = false
		return
	if not is_inside_tree() or not _capture_story_transition_snapshot():
		_story_scene_transition_active = false
		return
	if _story_ink_transition_tween and _story_ink_transition_tween.is_running():
		_story_ink_transition_tween.kill()
	_story_scene_transition_active = true
	_story_scene_transition_duration = _story_scene_transition_seconds(normalized)
	_story_ink_transition_kind = normalized
	_story_ink_transition_progress = 0.0
	_story_ink_transition_layer.visible = true
	_story_ink_transition_layer.queue_redraw()
	set_meta("story_transition_mode", normalized)
	set_meta("story_transition_duration", _story_scene_transition_duration)
	set_meta("story_transition_reduced_motion", _living_reduced_motion())
	_story_ink_transition_tween = create_tween()
	_story_ink_transition_tween.tween_method(
		_set_story_ink_transition_progress, 0.0, 1.0,
		_story_scene_transition_duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story_ink_transition_tween.tween_callback(_finish_story_scene_transition.bind(false))

func _finish_story_scene_transition(kill_tween: bool = true) -> void:
	if kill_tween and _story_ink_transition_tween and _story_ink_transition_tween.is_running():
		_story_ink_transition_tween.kill()
	_story_ink_transition_tween = null
	_story_scene_transition_active = false
	_story_scene_transition_duration = 0.0
	_story_ink_transition_progress = 0.0
	if _wedding_lights_out_handoff:
		_wedding_lights_out_handoff = false
		_set_wedding_lights_out(false, true)
	if is_instance_valid(_story_transition_snapshot):
		_story_transition_snapshot.visible = false
		_story_transition_snapshot.texture = null
		DOOR_VIEW.FRAME.show(_story_transition_snapshot,"")
		_story_transition_snapshot.material = null
		_story_transition_snapshot.scale = Vector2.ONE
		_story_transition_snapshot.modulate = Color.WHITE
		_story_transition_snapshot_base_modulate = Color.WHITE
	if is_instance_valid(_story_transition_portrait_snapshot):
		_story_transition_inset.hide()
		_story_transition_portrait_snapshot.visible = false
		_story_transition_portrait_snapshot.texture = null
		_story_transition_portrait_snapshot.material = null
		_story_transition_portrait_snapshot.scale = Vector2.ONE
		_story_transition_portrait_snapshot.modulate = Color.WHITE
		_story_transition_portrait_base_modulate = Color.WHITE
	if is_instance_valid(_story_ink_transition_layer):
		_story_ink_transition_layer.visible = false
		_story_ink_transition_layer.queue_redraw()

func _play_story_ink_transition(kind: String = "scene", strength: float = 1.0) -> void:
	if not is_instance_valid(_story_ink_transition_layer) or not is_inside_tree():
		return
	if _story_scene_transition_active:
		_finish_story_scene_transition()
	if _story_ink_transition_tween and _story_ink_transition_tween.is_running():
		_story_ink_transition_tween.kill()
	_story_ink_transition_kind = kind
	_story_ink_transition_progress = 0.0
	_story_ink_transition_layer.visible = true
	_story_ink_transition_layer.queue_redraw()
	var duration := clampf(0.30 + strength * 0.10, 0.24, 0.48)
	_story_ink_transition_tween = create_tween()
	_story_ink_transition_tween.tween_method(_set_story_ink_transition_progress, 0.0, 1.0, duration) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_story_ink_transition_tween.tween_callback(func():
		_story_ink_transition_progress = 0.0
		if is_instance_valid(_story_ink_transition_layer):
			_story_ink_transition_layer.visible = false
			_story_ink_transition_layer.queue_redraw()
		_story_ink_transition_tween = null
	)

func _set_story_ink_transition_progress(value: float) -> void:
	_story_ink_transition_progress = clampf(value, 0.0, 1.0)
	if _wedding_lights_out_handoff:
		# Keep the already-dark room over the outgoing night snapshot. Only
		# reveal the morning after that snapshot has fully cleared.
		_wedding_lights_out.modulate.a = 1.0 - _story_transition_smooth(
			0.67, 1.0, _story_ink_transition_progress)
	if _story_scene_transition_active and is_instance_valid(_story_transition_snapshot):
		var old_alpha := 1.0 - _story_transition_smooth(0.46, 0.54, _story_ink_transition_progress)
		_story_transition_snapshot.modulate.a = (
			_story_transition_snapshot_base_modulate.a * old_alpha)
		if is_instance_valid(_story_transition_portrait_snapshot):
			# Preserve the alpha we actually captured, including a remote memory,
			# an unfinished entrance or the Black-future silhouette.
			_story_transition_portrait_snapshot.modulate.a = (
				_story_transition_portrait_base_modulate.a * old_alpha)
			if _story_transition_inset.visible:
				_story_transition_inset.modulate.a = _story_transition_portrait_snapshot.modulate.a
		if _living_reduced_motion():
			_story_transition_snapshot.scale = _story_transition_snapshot_base_scale
			_story_transition_portrait_snapshot.scale = _story_transition_portrait_base_scale
		elif _story_ink_transition_kind == "memory_cut":
			var memory_breath := 1.0 + 0.012 * _story_transition_smooth(
				0.0, 1.0, _story_ink_transition_progress)
			_story_transition_snapshot.scale = _story_transition_snapshot_base_scale * memory_breath
			_story_transition_portrait_snapshot.scale = (
				_story_transition_portrait_base_scale * memory_breath)
		if _story_transition_inset.visible:
			_story_transition_inset.scale = _story_transition_portrait_snapshot.scale
	if is_instance_valid(_story_ink_transition_layer):
		_story_ink_transition_layer.queue_redraw()

func _story_transition_smooth(from_value: float, to_value: float, value: float) -> float:
	if is_equal_approx(from_value, to_value):
		return 1.0 if value >= to_value else 0.0
	var t := clampf((value - from_value) / (to_value - from_value), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _draw_story_ink_transition() -> void:
	if not is_instance_valid(_story_ink_transition_layer) or _story_ink_transition_progress <= 0.01:
		return
	var size := _story_ink_transition_layer.size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var pulse := sin(_story_ink_transition_progress * PI)
	if _story_scene_transition_active:
		# Hold full black across the frame where the outgoing image is replaced.
		var alpha := minf(pulse / 0.97, 1.0)
		_story_ink_transition_layer.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, alpha))
		return
	_story_ink_transition_layer.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, pulse * 0.08))

func _uses_dialogue_band() -> bool:
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		return true
	return _ward_home_first_page or SceneTransition.uses_dialogue_band(str(_current.get("id", "")))

func _sync_ward_home_page() -> void:
	if not _ward_home_return:
		return
	var first_page := _para_index == 0 and not _pending_after_result and not _showing_choices
	if _ward_home_first_page == first_page:
		return
	_ward_home_first_page = first_page
	_layout_story_text_panel()
	_apply_story_surface_palette(_current_uses_cg, true)
	_refresh_hud()
	_show_portrait(_resolved_story_surface_portrait_id(), bool(_current.get("bg_focus", false)) or _current_uses_cg)

func _refresh_hud():
	_refresh_activities_label()
	if is_instance_valid(_bank_button):
		var id := str(_current.get("id", ""))
		_bank_button.visible = not _read_only_replay and not id.is_empty() and not id.begins_with("chapter_card_") and not id.begins_with("story_flashforward") and (GameState.turn > 1 or id == RECRUIT.APPLICATION)
		_refresh_bank_label()
		_layout_story_header()
	if _hud_label == null:
		return
	if _read_only_replay or _uses_dialogue_band():
		_hud_label.text = ""
		if is_instance_valid(_hud_panel):
			_hud_panel.visible = false
		return
	var core_loop_v2_active := DEMO_CORE_LOOP_V2.is_active()
	var assets: float = GameState.get_total_asset_value()
	const Paths := preload("res://systems/LifePaths.gd")
	var months_left := maxi(0, (38 - GameState.age) * 12 - GameState.month + 1)
	_hud_asset_caption.text = Paths.target()
	_hud_assets.text = GameState.format_money(assets)
	_hud_assets.mouse_filter = Control.MOUSE_FILTER_PASS
	_hud_assets.tooltip_text = LocaleManager.format_whole_won(roundi(assets)) + "\n" + Paths.tooltip()
	var cash := float(GameState.money)
	var arrears := core_loop_v2_active and GameState.get_arrears() > 0.0
	if core_loop_v2_active:
		cash = GameState.get_arrears() if arrears else GameState.get_available_cash()
	_hud_cash_caption.text = _tr("체납", "Arrears") if arrears else _tr("현금", "Cash")
	_hud_cash.text = GameState.format_money(cash)
	_hud_cash.mouse_filter = Control.MOUSE_FILTER_PASS
	_hud_cash.tooltip_text = LocaleManager.format_whole_won(roundi(cash))
	_hud_condition.text = _tr("건강 %d  ·  정신력 %d", "Health %d  ·  Mental %d") % [
		GameState.health, GameState.mental]
	_hud_label.text = _tr("남은 %d개월", "%d mo left") % months_left
	if is_inside_tree():
		_layout_story_header()

func _story_money(amount: float) -> String:
	if not LocaleManager.is_exact_english():
		return GameState.format_money(amount)
	return _story_money_english(amount)

func _story_money_english(amount: float) -> String:
	var sign := "-" if amount < 0.0 else ""
	var value := absf(amount)
	if value >= 1_000_000_000.0:
		return "%s%s billion won" % [sign, _story_money_number(value / 1_000_000_000.0)]
	if value >= 1_000_000.0:
		return "%s%s million won" % [sign, _story_money_number(value / 1_000_000.0)]
	if value >= 1_000.0:
		return "%s%s thousand won" % [sign, _story_money_number(value / 1_000.0)]
	return "%s%d won" % [sign, int(roundf(value))]

func _story_money_number(value: float) -> String:
	var rounded := int(roundf(value))
	return str(rounded) if is_equal_approx(value, float(rounded)) else "%.1f" % value

func _apply_font(lbl: Label, bold: bool = false):
	var f = _font_bold if bold else _font
	if f:
		lbl.add_theme_font_override("font", f)

func _normalized_story_text_size(raw_level: String) -> String:
	return raw_level if raw_level in STORY_TEXT_SIZE_LEVELS else STORY_TEXT_SIZE_DEFAULT

func _story_font_size(base_size: int) -> int:
	var scale: float = float(STORY_TEXT_SCALES.get(_story_text_size, 1.0))
	return maxi(1, int(roundf(float(base_size) * scale)))

func _register_story_font(control: Control, theme_key: String, base_size: int) -> void:
	control.set_meta("story_font_theme_key", theme_key)
	control.set_meta("story_font_base_size", base_size)
	control.add_theme_font_size_override(theme_key, _story_font_size(base_size))

func _apply_story_text_size_to_tree(node: Node) -> void:
	if node is Control and node.has_meta("story_font_base_size"):
		var control := node as Control
		control.add_theme_font_size_override(
			str(control.get_meta("story_font_theme_key", "font_size")),
			_story_font_size(int(control.get_meta("story_font_base_size", 14))))
	for child in node.get_children():
		_apply_story_text_size_to_tree(child)

func _apply_story_text_size() -> void:
	if not is_inside_tree():
		return
	_apply_story_text_size_to_tree(self)
	_layout_story_text_panel()
	for level in _story_text_size_buttons:
		var button := _story_text_size_buttons[level] as Button
		if is_instance_valid(button):
			button.button_pressed = str(level) == _story_text_size

func _shared_table_layout() -> bool:
	var id := str(_current.get("id", ""))
	var score: Dictionary = DataRegistry.story_rules.get("dialogue_staging", {}).get(id, {})
	for section: Dictionary in score.values():
		if section.has("shots"):
			return true
	return ImageRegistry.FAMILY_TABLE_CUTS.has(_current.get("cg", ""))


func _layout_story_text_panel() -> void:
	if not is_instance_valid(_text_panel):
		return
	var band := _uses_dialogue_band()
	var extra_height := 22.0 if _story_text_size == "large" else 0.0
	# Leave the water glass, fingers and shared table edge in view.
	var height := 168.0 if band else 210.0
	if _shared_table_layout():
		height = 150.0
	_text_panel.offset_top = -height - extra_height
	_text_panel.offset_bottom = 0.0
	_text_panel.offset_left = 0.0
	_text_panel.offset_right = -_text_panel.offset_left
	_body_lbl.offset_top = 18.0
	_body_lbl.offset_left = 52.0 if band else 86.0
	_body_lbl.offset_right = -_body_lbl.offset_left
	_body_lbl.offset_bottom = -41.0 if band else -34.0
	_name_panel.offset_top = _text_panel.offset_top - 44.0
	_name_panel.offset_bottom = _text_panel.offset_top - 6.0
	_title_lbl.hide()
	_text_rule.hide()

func _set_story_text_size(level: String) -> void:
	var normalized := _normalized_story_text_size(level)
	if normalized == _story_text_size:
		return
	var source_paragraph_index := _story_source_paragraph_index(_para_index)
	var was_typing := _typing
	var old_type_length := maxi(1, _type_full.length())
	var type_ratio := clampf(float(_type_pos) / float(old_type_length), 0.0, 1.0)
	var source_page_progress := _story_source_page_progress(
		_para_index, 0.0 if _direction_beat_waiting else type_ratio)
	var hint_was_visible := is_instance_valid(_continue_hint) and _continue_hint.visible
	var beat_was_waiting := _direction_beat_waiting
	_story_text_size = normalized
	SaveManager.set_setting("story_text_size", normalized)
	_apply_story_text_size()
	if not _current.is_empty() and not _is_chapter_card and not _showing_choices:
		var raw_text := _current_story_phase_text()
		if not raw_text.is_empty():
			var page_data := _localized_result_page_data(_pending_result_choice_index) \
					if _pending_after_result else _resolved_story_prose_pages()
			_restore_localized_story_text(
				page_data, source_paragraph_index,
				source_page_progress, was_typing, type_ratio,
				hint_was_visible, beat_was_waiting)

func _normalized_story_text_speed(raw_level: String) -> String:
	return raw_level if raw_level in STORY_TEXT_SPEED_LEVELS else STORY_TEXT_SPEED_DEFAULT

func _set_story_text_speed(level: String) -> void:
	var normalized := _normalized_story_text_speed(level)
	if normalized == _story_text_speed:
		return
	_story_text_speed = normalized
	SaveManager.set_setting("story_text_speed", normalized)
	for speed_level in _story_text_speed_buttons:
		var button := _story_text_speed_buttons[speed_level] as Button
		if is_instance_valid(button):
			button.button_pressed = str(speed_level) == _story_text_speed

func _story_language_options() -> Array:
	var options: Array = []
	for code in _story_selectable_languages():
		var display_name := LocaleManager.get_language_display_name(code)
		if code == "ko":
			display_name = _tr("한국어", "Korean")
		options.append({
			"key": code,
			"label": display_name,
		})
	return options


func _story_selectable_languages() -> Array[String]:
	# The public six-month story demo ships all prepared built-in locales while
	# the retail release allowlist remains KO/EN. Tie the exception to the demo's
	# isolated namespace so this cannot expand retail language claims.
	return LocaleManager.SUPPORTED_LANGUAGES.duplicate() if _is_public_story_demo() \
		else LocaleManager.get_selectable_languages()


func _is_public_story_demo() -> bool:
	var configured_name := str(ProjectSettings.get_setting(
		"application/config/custom_user_dir_name", ""))
	return bool(ProjectSettings.get_setting(
		"application/config/use_custom_user_dir", false)) \
		and (configured_name == STORY_DEMO_CONTROLLER.PUBLIC_CUSTOM_USER_DIR \
		or ((OS.get_environment("STORY_DEMO_ALLOW_ISOLATED_QA") == "1" \
			or OS.get_cmdline_user_args().has("--story-demo-runtime-qa")) \
		and configured_name.begins_with("GangnamDream_StoryDemo_RuntimeQA_")))


func _set_story_language(raw_language: String) -> void:
	var language := LocaleManager.normalize_language(raw_language)
	if language not in _story_selectable_languages() or language == LocaleManager.language:
		return
	var previous_language := LocaleManager.language
	var event_id := str(_current.get("id", ""))
	var source_paragraph_index := _story_source_paragraph_index(_para_index)
	var was_typing := _typing
	var old_type_length := maxi(1, _type_full.length())
	var type_ratio := clampf(float(_type_pos) / float(old_type_length), 0.0, 1.0)
	var source_page_progress := _story_source_page_progress(
		_para_index, 0.0 if _direction_beat_waiting else type_ratio)
	var source_paragraph_count := _story_source_paragraph_count()
	var hint_was_visible := is_instance_valid(_continue_hint) and _continue_hint.visible
	var beat_was_waiting := _direction_beat_waiting

	LocaleManager.set_language(language)
	if GameState.story_return_scene == STORY_DEMO_RETURN_SCENE:
		STORY_DEMO_CONTROLLER.install_story_demo_runtime_events()
	var localized := _localized_story_event(event_id)
	if localized.is_empty():
		if _fail_closed_chapter5_language_refresh(event_id):
			return
		# An unrelated missing localization must not leave old prose under a new
		# locale. Restore the prior registry and keep the current page unchanged.
		LocaleManager.set_language(previous_language)
		if GameState.story_return_scene == STORY_DEMO_RETURN_SCENE:
			STORY_DEMO_CONTROLLER.install_story_demo_runtime_events()
		return
	if not localized.is_empty():
		_current = localized
		EventManager.current_event = _current
		_current_presentation = _initial_story_presentation(_current)
		_title_lbl.text = "— %s —" % _fmt(str(_current.get("title", "")))
		var localized_page_data: Dictionary
		if _pending_after_result and _pending_result_choice_index >= 0:
			localized_page_data = _localized_result_page_data(_pending_result_choice_index)
			var localized_choices: Array = _current.get("choices", [])
			if _pending_result_choice_index < localized_choices.size():
				var choice: Dictionary = localized_choices[_pending_result_choice_index]
				_apply_result_channel(choice)
				if is_instance_valid(_result_record_card):
					_show_story_result_record(choice, false)
		else:
			localized_page_data = _resolved_story_prose_pages()
		var localized_source_count := _story_page_data_source_paragraph_count(
			localized_page_data)
		if not _showing_choices \
				and localized_source_count != source_paragraph_count:
			# Source block numbers are not stable across every localization.
			# Restart this prose/result phase instead of mapping into text the
			# player may not yet have seen in the previous language.
			source_paragraph_index = 0
			source_page_progress = 0.0
			was_typing = true
			type_ratio = 0.0
			hint_was_visible = false
			beat_was_waiting = false
		_restore_localized_story_text(
			localized_page_data, source_paragraph_index, source_page_progress,
			was_typing, type_ratio, hint_was_visible, beat_was_waiting)
		_refresh_story_choice_language()
		if is_instance_valid(_body_change_line):
			_show_body_changes(_body_change_line.get_meta("delta"))
		_refresh_story_speaker_language()
		# Rebinding a portrait must not put a speaker over the choice dock.
		if _showing_choices and not _text_panel.visible:
			_name_panel.hide()
		if _is_chapter_card:
			_refresh_chapter_card_language()

	_refresh_hud()
	_refresh_story_input_hints()
	_refresh_auto_button(true)
	_settings_focus_key = "language:%s" % language
	call_deferred("_rebuild_story_settings_popup", _settings_focus_key)


func _fail_closed_chapter5_language_refresh(event_id: String) -> bool:
	var owned := CHAPTER5_CAUSAL_ROUTE.is_owned_event(event_id) \
		or CHAPTER5_FINALE_ROUTE.is_owned_event(event_id)
	if not owned or _read_only_replay:
		return false
	_close_chapter5_causal_invalid_read_surface(event_id)
	_close_chapter5_finale_invalid_read_surface(event_id)
	_current = {}
	EventManager.current_event = {}
	_pending_follow_up = ""
	_queue.clear()
	_pending_restore_context.clear()
	_next_transition_mode = ""
	_next_transition_contract = {}
	_showing_choices = false
	_pending_after_result = false
	if is_inside_tree():
		call_deferred("_finish_all")
	return true

func _spoken_event(source: Dictionary, result_page: bool) -> Dictionary:
	var id := str(source.get("id", ""))
	const SHOP := preload("res://systems/DaeunStore.gd")
	if _read_only_replay and _gallery_replay_snapshot.has("weekend") and id == _gallery_replay_root_id:
		return WEEKEND.replay(_gallery_replay_snapshot,LocaleManager.language)
	if _read_only_replay and _gallery_replay_snapshot.has("autumn") and id == _gallery_replay_root_id:
		return AUTUMN.new().replay(_gallery_replay_snapshot, LocaleManager.language)
	if id.begins_with("callback_"):
		var memory := ""
		if _read_only_replay:
			for key in RHYTHM_RECALL.MEETINGS.data:
				if _gallery_selector_matches(id, key):
					memory = key
					break
		else:
			memory = RHYTHM_RECALL.recorded_meeting(id, GameState.flags)
		if not memory.is_empty():
			return RHYTHM_RECALL.meeting_text(source, memory)
	if id == SHOP.MEMORY and not _read_only_replay:
		return SHOP.remember(source, GameState.flags)
	if id.begins_with("ep4_") and source.has("store_lines"):
		return SHOP.resolve(source, {} if _read_only_replay else GameState.flags)
	if id == CONSEQUENCES.MORNING_EVENT and not _read_only_replay and FULL_STORY_FLOW.is_full_run():
		return CONSEQUENCES.morning(source)
	if not _read_only_replay and LATE_STORY.owns(id):
		return LATE_STORY.resume(source,_pending_restore_context,result_page,LocaleManager.language)
	if not _read_only_replay and LAST_COIN.owns(id):
		return LAST_COIN.resume(source,_pending_restore_context,result_page,LocaleManager.language)
	if not _read_only_replay and FIRST_DAY.owns(id):
		return FIRST_DAY.resume(source,_pending_restore_context,result_page,LocaleManager.language)
	if not _read_only_replay and CHANGWON.owns(id):
		return CHANGWON.resume(source,_pending_restore_context,result_page,LocaleManager.language)
	if not _read_only_replay and NIGHT_DOOR.owns(id):
		return NIGHT_DOOR.resume(source,_pending_restore_context,result_page,LocaleManager.language)
	if not _read_only_replay and THREE.owns(id):
		return THREE.resume(source,_pending_restore_context,result_page,LocaleManager.language)
	if not _read_only_replay and ARRIVAL.owns(id):
		return ARRIVAL.resume(source,_pending_restore_context,result_page,LocaleManager.language)
	if not JIYEON_SPEECH.owns(id):
		if _read_only_replay:
			return source
		if FULL_STORY_FLOW.is_full_run() and id in [LOCKER.OFFER, LOCKER.BANK, LOCKER.SHIFT, LOCKER.TRACE]:
			return LOCKER.resolve(source, _pending_restore_context, result_page)
		if FULL_STORY_FLOW.is_full_run():
			if GUARANTOR.owns(id):
				return GUARANTOR.resume(source,_pending_restore_context,result_page,LocaleManager.language)
			if id == PICNIC.ID:
				return PICNIC.resume(source,_pending_restore_context,result_page,LocaleManager.language)
			if id == WEEKEND.SCENE.ID:
				return WEEKEND.resume(source,_pending_restore_context,result_page,LocaleManager.language)
			if id in DEADLINE.SCENE.EPISODE:
				return DEADLINE.resume(source,_pending_restore_context,result_page,LocaleManager.language)
			if id in DOOR.H.ORDER:
				return DOOR.resume(source, _pending_restore_context, result_page, LocaleManager.language)
			if id.begins_with("arc_y2_autumn_"):
				return AUTUMN.new().resume(id, _pending_restore_context, result_page, LocaleManager.language)
			if id in [TRIP.DECISION, TRIP.ARRIVAL]:
				return TRIP.resolve(source, _pending_restore_context, result_page)
			if id in REUNION.FOLLOW:
				return REUNION.resolve(source, _pending_restore_context, result_page)
			if id == REUNION.FIRST:
				var night := REUNION.resolve(source, _pending_restore_context, result_page)
				if night.has("reunion_replies"):
					return night
		# Do not replace a police interview already on screen in an older save.
		if _pending_restore_context.get("event_id") == id and not _pending_restore_context.get("december_call", false):
			return YEAR_ONE_CONTINUITY.locker_record(source)
		return YEAR_ONE_CONTINUITY.locker_record(YEAR_ONE_CONTINUITY.december_scene(source, result_page))
	var reading := ""
	if _read_only_replay:
		for key in JIYEON_SPEECH.READINGS:
			if _gallery_selector_matches(id, key):
				reading = key
				break
	elif result_page:
		reading = JIYEON_SPEECH.at_result(id)
	elif id == LATER_OUTINGS.JIYEON_DEPARTURE and _pending_restore_context.get("event_id") == id:
		if not _pending_restore_context.get(JIYEON_SPEECH.TICKET, false):
			var original := source.duplicate()
			original.legacy_ticket = true
			return original
		reading = JIYEON_SPEECH.live(id)
	else:
		reading = JIYEON_SPEECH.live(id)
	return JIYEON_SPEECH.spoken_event(source, reading)


func _localized_story_event(event_id: String) -> Dictionary:
	if event_id.is_empty():
		return {}
	var localized: Dictionary = DataRegistry.find_event(event_id)
	if localized.is_empty():
		return {}
	if _current.has("late_story") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return LATE_STORY.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("last_coin") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return LAST_COIN.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("first_day") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return FIRST_DAY.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("changwon") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return CHANGWON.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("door212") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return NIGHT_DOOR.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("three_paths") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return THREE.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("arrival") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return ARRIVAL.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("guarantor") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return GUARANTOR.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("picnic") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return PICNIC.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("weekend") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return WEEKEND.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("deadline") and not _read_only_replay:
		var saved := _current.duplicate()
		saved.pending_result_choice_index = _pending_result_choice_index
		return DEADLINE.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("family_door") and not _read_only_replay:
		var saved := _current.duplicate()
		saved["pending_result_choice_index"] = _pending_result_choice_index
		return DOOR.resume(localized,saved,_pending_after_result,LocaleManager.language)
	if _current.has("autumn_answers") and not _read_only_replay:
		return AUTUMN.new().resume(event_id, _current, _pending_after_result, LocaleManager.language)
	if event_id in [TRIP.DECISION, TRIP.ARRIVAL] and _current.has("trip_replies") and not _read_only_replay:
		return TRIP.resolve(localized, _current, _pending_after_result)
	if event_id == REUNION.FIRST and _current.has("reunion_replies") and not _read_only_replay:
		return REUNION.resolve(localized, _current, _pending_after_result)
	if event_id in [LOCKER.OFFER, LOCKER.BANK] and not _read_only_replay and FULL_STORY_FLOW.is_full_run():
		return LOCKER.resolve(localized, _current, _pending_after_result)
	var curation_year := int(localized.get("year_scene_year", 0))
	if curation_year > 0:
		localized = localized.duplicate(true)
		localized["choices"] = GameState.build_year_scene_choices(curation_year)
	return _spoken_event(_chapter5_finale_event_with_reads(
		_chapter5_causal_event_with_reads(localized)), _pending_after_result)

func _has_result_location_cut(event_id: String, choice_index: int) -> bool:
	if _current.has("family_pages"):
		return false
	return (event_id == W8_FALLOUT and choice_index in [0, 1]) \
		or (event_id == M03_JIYEON_CRASH and choice_index in [0, 2]) \
		or (event_id == W4_TEMPTATION and choice_index == 1) \
		or (event_id == W234_SUMMIT and choice_index == 0) \
		or (event_id == W220_DEBT_MEMORY and choice_index == 1) \
		or (event_id == W224_CUSTODY and choice_index in [0, 1]) \
		or (event_id == M23_MOTHER_CALL and choice_index == 0) \
		or (event_id == W96_FATHER_VISIT and choice_index == 3) \
		or (event_id == M27_JAEHYUK_PITCH and choice_index == 2) \
		or (event_id == W57_FATHER_MEDICATION and choice_index in [1, 2] and not _is_public_story_demo()) \
		or (event_id == W82_HYUNSU_BUS and choice_index in [0, 1] and not _is_public_story_demo()) \
		or (event_id == W132_RECKONING and choice_index == 0) \
		or (event_id == W164_DAEUN_WITNESS and choice_index == 0) \
		or (choice_index == 1 and YEAR_FOUR.is_hospital_bill(_current)) \
		or (event_id == W185_FATHER_CRISIS and choice_index == 0) \
		or (event_id in W192_YEAR_CLOSE_IDS and choice_index == 2) \
		or (event_id == W196_REVIEWER_DELIVERY and choice_index == 2 and not _read_only_replay) \
		or (event_id == W200_DAEUN_PROTECTION and choice_index in [0, 2] and not _read_only_replay) \
		or (event_id in [W167_DAEUN_TABLE, W167_LATE_TABLE] and choice_index == 0) \
		or (event_id == W167_UNATTACHED_TABLE and choice_index in [1, 2]) \
		or (event_id == W117_JAEHYUK_COUNTER and choice_index == 0) \
		or (event_id == HYUNSU_EXAM_FAILURE and choice_index == 1) \
		or (event_id == M23_PARENTS and choice_index == 1)

const MINJUN_THOUGHTS := preload("res://locale/minjun_thoughts.json")

# A thought is a final, separately paginated source within the same scene.
# Keep every existing cue index and the choice transaction on its original side.
func _with_minjun_thought(data: Dictionary, choice := -1) -> Dictionary:
	if _current.has("family_pages"):
		return data
	var id := str(_current.get("id", ""))
	if _read_only_replay or not FULL_STORY_FLOW.is_full_run():
		return data
	# The rent calculation belongs only to the first text, not every stop.
	if id == LOCKER.OFFER and _current.get("locker_step", "message") != "message":
		return data
	var scene: Dictionary = MINJUN_THOUGHTS.data.get(id,{})
	var key := "before" if choice < 0 else str(choice)
	if choice < 0 and scene.has("recall"):
		var prior := YEAR_ONE_CONTINUITY.choice_receipt(str(scene.recall))
		var memory: String = "recall_" + str(int(prior.get("choice_index", -1)))
		if scene.has(memory) and int(prior.get("turn", 0)) < GameState.turn:
			key = memory
	var words: String = scene.get(key, {}).get(LocaleManager.language, "")
	if scene.is_empty() and choice < 0:
		words = preload("res://systems/LifePaths.gd").thought(id)
	if words.is_empty():
		return data
	var source := int(data.source_indices.back()) + 1
	data["thought_source"] = source
	for page in _paginate_story_paragraph(words):
		data.pages.append(page)
		data.source_indices.append(source)
	return data


func _resolved_story_prose_pages() -> Dictionary:
	return _with_minjun_thought(_story_prose_page_data())


func _story_prose_page_data() -> Dictionary:
	if _current.has("family_pages"):
		return _story_page_data(_fmt(_current.description))
	var prose := _resolved_story_description(_current)
	if not _read_only_replay and FULL_STORY_FLOW.is_full_run():
		if _current.get("id") == DECISION_PHONE.JOB_APP and _current.choices.size() == 1:
			var sole_result: String = _fmt(str(_current.choices[0].get("result_text", "")))
			sole_result = RECRUIT.prose(RECRUIT.APPLICATION, sole_result, true)
			if not sole_result.is_empty():
				return _story_page_data(prose + "\n" + sole_result)
		if _current.get("id") == _object_insert.CALCULATOR:
			var turns := prose.split("\n\n")
			if turns.size() == 7:
				# Keep both voices together in each exchange at the calculator.
				var pairs := [turns[0], turns[1] + "\n" + turns[2], turns[3],
					turns[4] + "\n" + turns[5], turns[6]]
				var data := _story_page_data("\n\n".join(pairs))
				var original_indices := [0, 1, 3, 4, 6]
				for i in range(data.source_indices.size()):
					data.source_indices[i] = original_indices[data.source_indices[i]]
				return data
	if _full_w19_reunion:
		return _w19_reunion_prose_pages(prose)
	if str(_current.get("id", "")) == W197_DEADLINE and not _read_only_replay:
		var anchors: Dictionary = W197_FOLDER_CUT.get_meta("folder_anchors", {})
		var anchor: String = _fmt(str(anchors.get(LocaleManager.language, "")))
		if not anchor.is_empty() and prose.split("\n\n").size() == 3 \
				and prose.count(anchor) == 1:
			return _split_formatted_story_page(prose, 2, anchor)
	# The later ticket memory adds a paragraph without moving the laundry
	# sentence. Split only at its localized anchor in the opening paragraph.
	if str(_current.get("id", "")) == M23_PARENTS:
		var anchors: Dictionary = M23_PARENTS_CUTS.get_meta("laundry_anchors", {})
		return _visit_pages(prose, _fmt(str(anchors.get(LocaleManager.language, ""))))
	return _story_page_data(prose, _dialogue_section().get("acting", {}))

# Both versions of the visit can have four paragraphs. Identify the extra
# ticket from YearTwoChoices before choosing the normal or exhausted reading.
func _visit_pages(prose: String, laundry: String) -> Dictionary:
	var blocks := prose.split("\n\n")
	var ticket := blocks.size() >= 2 and blocks[-2] == _fmt(YEAR_TWO.line("mother_ticket"))
	var count := blocks.size() - int(ticket)
	var body: Dictionary = DataRegistry.story_rules.dialogue_staging[M23_PARENTS].body
	var score: Dictionary = body if count == body.lines.size() else body.variants.get(str(count), {})
	if ticket and not score.is_empty():
		score = score.duplicate(true)
		var at := count - 1
		score.lines.insert(at, "")
		score.guests.insert(at, ["father_normal", "mother"])
		score.acting[str(count)] = score.acting[str(at)]
		score.acting[str(at)] = {"turns": ["", "mother"]}
	var data := _story_page_data(prose, score.get("acting", {}), laundry)
	data["visit_score"] = score
	return data


func _w19_reunion_prose_pages(prose: String) -> Dictionary:
	var sources := prose.split("\n\n")
	var anchors_by_locale: Dictionary = W19_JAEHYUK_CUTS.get_meta("arrival_anchors", {})
	var anchors: Array = anchors_by_locale.get(LocaleManager.language, [])
	# Unrecognized text keeps the location unspecified, not a premature meeting.
	var arrival_source := -1
	var arrival_anchor := ""
	for source_index in range(sources.size()):
		for raw_anchor in anchors:
			var anchor := str(raw_anchor)
			if not sources[source_index].contains(anchor):
				continue
			if arrival_source >= 0 or sources[source_index].count(anchor) != 1:
				return _story_page_data(prose)
			arrival_source = source_index
			arrival_anchor = anchor
	if arrival_source < 0:
		return _story_page_data(prose)
	if sources[arrival_source].find(arrival_anchor) > 0:
		return _split_formatted_story_page(prose, arrival_source, arrival_anchor)
	var data := _story_page_data(prose)
	data["result_location_cut_page"] = (data["source_indices"] as Array).find(arrival_source)
	return data

const HABITS := preload("res://systems/BranchHabit.gd")
const YEAR_FIVE := preload("res://systems/YearFiveChoices.gd")
const YEAR_FOUR := preload("res://systems/YearFourChoices.gd")
const YEAR_TWO := preload("res://systems/YearTwoChoices.gd")
const YEAR_ONE_CONTINUITY := preload("res://systems/YearOneFilm.gd")

func _introduce_at_bus_stop(id: String, idx: int) -> bool:
	return not _read_only_replay and id == YEAR_ONE_CONTINUITY.DAEUN_REGULAR \
		and idx in [0, 1, 2] and not YEAR_ONE_CONTINUITY.has_first_name()

func _decision_result(id: String, idx: int, source: String) -> String:
	if _current.has("family_pages"):
		return source
	if id == YEAR_ONE_CONTINUITY.ROOM_VIEWING:
		var offered := _gallery_selector_matches(id, "arc_sangchul_met_seen") if _read_only_replay else YEAR_ONE_CONTINUITY.room_offer()
		return YEAR_ONE_CONTINUITY.room_result(idx, source, offered)
	if not _read_only_replay:
		source = YEAR_ONE_CONTINUITY.opening_result(id, idx, source)
		if id == YEAR_ONE_CONTINUITY.TEMPTATION_CLEAN and idx == 0 and GameState.turn == 8:
			return source.get_slice("\n\n", 0)
		if id == RECRUIT.OFFER and idx == 0 and GameState.flags.has(RECRUIT.PREP):
			return source.get_slice("\n\n", 0) + "\n\n" + LIVING.line("hired")
		if id == YEAR_THREE.THREE_YEAR and idx == 2:
			var employed: bool = not str(GameState.current_job.get("id", "")).is_empty()
			if _pending_after_result:
				var receipt := YEAR_FIVE.receipt(id, GameState.turn)
				employed = is_same(receipt.get("workday_employed"), true)
			return YEAR_THREE.workday_text(source, employed)
		if id == YEAR_FIVE.LAST_TABLE:
			var old := YEAR_FIVE.receipt(id, GameState.turn)
			if not old.is_empty() and not old.has("casino_door") and not str(old.get("result", "")).is_empty():
				return YEAR_FIVE.line("old_casino_result_" + str(idx))
		if id == YEAR_ONE_CONTINUITY.WORK_DOOR and idx in [0, 1, 2]:
			source = YEAR_ONE_CONTINUITY.line("work_paper_" + str(idx))
		source = YEAR_FIVE.result(id, idx, source)
		if id == YEAR_FIVE.APPLY:
			source += "\n\n" + YEAR_FIVE.line("filing_exit")
		if not _current.has("three_paths") and not _current.has("door212") and not _current.has("changwon"):
			source = YEAR_FOUR.result(id, idx, YEAR_TWO.result(id, idx, source))
		source = LATER_OUTINGS.result(id, idx, source, _current.get(JIYEON_SPEECH.TICKET, false))
		if id == YEAR_ONE_CONTINUITY.RACE_WARNING and idx == 1:
			source = YEAR_ONE_CONTINUITY.line("race_slip_loss")
		source = YEAR_ONE_CONTINUITY.with_investment_advice(id, idx, source)
		if id == YEAR_ONE_CONTINUITY.DAEUN_FIRST:
			source += "\n\n" + YEAR_ONE_CONTINUITY.line("store_hint")
		if id == YEAR_ONE_CONTINUITY.DAEUN_REGULAR and idx == 0:
			var meal := source.find("\n\n")
			if meal >= 0:
				source = YEAR_ONE_CONTINUITY.line("daeun_now") + source.substr(meal)
		if _introduce_at_bus_stop(id, idx):
			source = YEAR_ONE_CONTINUITY.line("introduce") + "\n\n" + source
	if id == DECISION_PHONE.TABLE and not _read_only_replay:
		var booked := not DECISION_PHONE.overlapping_evening().is_empty()
		if idx == 1:
			var answer := _quoted_reply(_current.choices[idx])
			if not answer.is_empty():
				if booked:
					return DECISION_PHONE.line("cart_bus_missed" if DECISION_PHONE.missed_table() else "cart_kept") + "\n\n" + answer
				var after_reply := source.find(answer)
				if after_reply >= 0:
					var supper := source.substr(after_reply + answer.length() + 1).strip_edges()
					return answer + "\n\n" + supper
		elif booked:
			return source + "\n\n" + DECISION_PHONE.line("cart_missed")
	return source

func _localized_result_page_data(choice_index: int) -> Dictionary:
	return _with_minjun_thought(_result_page_data(choice_index), choice_index)


func _result_page_data(choice_index: int) -> Dictionary:
	var choices: Array = _current.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return {
			"pages": _paragraphs.duplicate(),
			"source_indices": _paragraph_source_indices.duplicate(),
		}
	var raw: String = _decision_result(str(_current.get("id", "")), choice_index, str((choices[choice_index] as Dictionary).get("result_text", "")))
	var event_id := str(_current.get("id", ""))
	if not _has_result_location_cut(event_id, choice_index):
		return _story_page_data(_fmt(raw))
	if event_id == M23_MOTHER_CALL:
		return _first_ktx_result_pages(_fmt(raw))
	if event_id == W57_FATHER_MEDICATION:
		var anchors: Dictionary = W57_MEDICATION_CUTS.get_meta(
			"train_anchors" if choice_index == 1 else "arrival_anchors")
		var anchor := str(anchors.get(LocaleManager.language, ""))
		if raw.split("\n\n").size() == 3 and not anchor.is_empty():
			# The reply now ends on the platform. The next paragraph
			# opens two stops later, so no empty pre-boarding page.
			if choice_index == 1 and raw.get_slice("\n\n", 1).begins_with(anchor):
				var onboard := _story_page_data(_fmt(raw))
				onboard.result_location_cut_page = onboard.source_indices.find(1)
				return onboard
			return _split_formatted_story_page(_fmt(raw), 1, _fmt(anchor))
		return _story_page_data(_fmt(raw))
	if event_id == W82_HYUNSU_BUS:
		var anchors: Dictionary = W82_BUS_CUTS.get_meta(
			"arrival_anchors" if choice_index == 0 else "hangup_anchors")
		return _split_formatted_story_page(_fmt(raw), 0, str(anchors.get(LocaleManager.language, "")))
	if event_id == W132_RECKONING and raw.split("\n\n").size() == 2:
		var anchors: Dictionary = W132_RECKONING_CUT.get_meta("stairs_anchors")
		return _split_formatted_story_page(_fmt(raw), 1,
			str(anchors.get(LocaleManager.language, "")))
	if event_id == W164_DAEUN_WITNESS:
		var anchors: Dictionary = W164_INTAKE_CUT.get_meta("arrival_anchors", {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 0, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if YEAR_FOUR.is_hospital_bill(_current):
		# Cut only on the authored arrival. Never put the hospital behind the taxi.
		var first := raw.get_slice("\n\n", 0)
		if raw.split("\n\n").size() == 2:
			for beat in W181_BILL_CUTS.get_meta_list():
				var anchors: Dictionary = W181_BILL_CUTS.get_meta(beat, {})
				var anchor := str(anchors.get(LocaleManager.language, ""))
				if not anchor.is_empty() and first.contains(anchor):
					return _split_formatted_story_page(_fmt(raw), 0, anchor)
		return _story_page_data(_fmt(raw))
	if event_id == W185_FATHER_CRISIS:
		var anchors: Dictionary = W185_DEPARTURE_CUT.get_meta("taxi_anchors", {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 1, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if event_id in W192_YEAR_CLOSE_IDS:
		var anchors: Dictionary = W192_WIND_CUT.get_meta(event_id, {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 1, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if event_id == W196_REVIEWER_DELIVERY:
		var anchors: Dictionary = W196_VIBRATE_CUT.get_meta("vibration_anchors", {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 1, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if event_id == W200_DAEUN_PROTECTION:
		return _w200_daeun_pencil_pages(_fmt(raw), choice_index)
	if _is_w167_family_table(event_id):
		var beat := "daeun_entry" if event_id == W167_DAEUN_TABLE else "late_entry"
		if event_id == W167_UNATTACHED_TABLE:
			beat = "rebook_site" if choice_index == 1 else "cancel_site"
		var anchors: Dictionary = W167_TABLE_CUTS.get_meta(beat, {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 0, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if event_id == HYUNSU_EXAM_FAILURE:
		var anchors: Dictionary = M07_HYUNSU_WASHBASIN_CUT.get_meta("return_anchors", {})
		var prose := _fmt(raw)
		if prose.split("\n\n").size() == 3:
			return _split_formatted_story_page(prose, 1, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(prose)
	if event_id == W96_FATHER_VISIT:
		var anchors: Dictionary = W96_RETURN_CUT.get_meta("arrival_anchors", {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 1, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if event_id == W117_JAEHYUK_COUNTER:
		var anchors: Dictionary = W117_COUNTER_CUTS.get_meta("arrest_anchors", {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 0, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if event_id == W220_DEBT_MEMORY:
		var anchors: Dictionary = W220_CAFE_CUT.get_meta("arrival_anchors", {})
		if raw.split("\n\n").size() == 2:
			return _split_formatted_story_page(_fmt(raw), 0, str(anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	if event_id == W224_CUSTODY:
		var prose := _fmt(raw)
		var pages := _story_page_data(prose)
		var source_count := raw.split("\n\n").size()
		if choice_index == 0 and source_count == 2:
			pages["result_location_cut_page"] = (pages["source_indices"] as Array).find(1)
		elif choice_index == 1 and source_count == 1:
			var anchors: Dictionary = W224_CUSTODY_RESULT_CUT.get_meta("filed_anchors", {})
			return _split_formatted_story_page(prose, 0,
				str(anchors.get(LocaleManager.language, "")))
		return pages
	if event_id == M27_JAEHYUK_PITCH:
		var anchors: Dictionary = M27_JAEHYUK_CUTS.get_meta("home_anchors", {})
		# Asking for the calculation adds a notebook paragraph at home.
		# The same unique cut still belongs to the first source in both routes.
		return _split_formatted_story_page(_fmt(raw), 0, str(anchors.get(LocaleManager.language, "")))
	if event_id == M23_PARENTS:
		var ride_anchors: Dictionary = M23_PARENTS_CUTS.get_meta("ride_anchors", {})
		if raw.split("\n\n").size() == 3:
			return _split_formatted_story_page(_fmt(raw), 0, str(ride_anchors.get(LocaleManager.language, "")))
		return _story_page_data(_fmt(raw))
	# These anchors select a page boundary; the displayed text comes from the event.
	var cut_source := 1
	var source_count := 2
	var anchor := ""
	if event_id == W4_TEMPTATION:
		var return_anchors: Dictionary = W4_TEMPTATION_CUTS.get_meta("return_anchors", {})
		anchor = str(return_anchors.get(LocaleManager.language, ""))
	elif event_id == W234_SUMMIT:
		var exit_anchors: Dictionary = W234_SUMMIT_CUTS.get_meta("exit_anchors", {})
		anchor = str(exit_anchors.get(LocaleManager.language, ""))
		cut_source = 2
		source_count = 3
	elif event_id == M03_JIYEON_CRASH:
		var anchors_by_locale: Dictionary = M03_JIYEON_CRASH_CUTS.get_meta("exit_anchors", {})
		var anchors: Array = anchors_by_locale.get(LocaleManager.language, [])
		cut_source = 0 if choice_index == 0 else 1
		source_count = cut_source + 1
		if anchors.size() == 2:
			anchor = str(anchors[cut_source])
	else:
		var anchors_by_locale: Dictionary = W8_FALLOUT_CUTS.get_meta("anchors", {})
		var anchors: Array = anchors_by_locale.get(LocaleManager.language, [])
		if anchors.size() == 2:
			anchor = str(anchors[choice_index])
		cut_source = 1 - choice_index
	var sources := raw.split("\n\n")
	if anchor.is_empty() or sources.size() != source_count:
		return _story_page_data(_fmt(raw))
	var cut := sources[cut_source].find(anchor)
	if cut <= 0 or sources[cut_source].count(anchor) != 1:
		return _story_page_data(_fmt(raw))
	# Keep the original source indices for save, history and cues. This is
	# only a physical page boundary, measured on either side of the move.
	var pages: Array = []
	var source_indices: Array = []
	var cut_page := -1
	for source_index in range(sources.size()):
		var source := sources[source_index]
		var segments := [source] if source_index != cut_source \
			else [source.substr(0, cut), source.substr(cut)]
		for segment_index in range(segments.size()):
			if segment_index == 1:
				cut_page = pages.size()
			for page in _paginate_story_paragraph(_fmt(str(segments[segment_index])).strip_edges()):
				pages.append(page)
				source_indices.append(source_index)
	return {"pages": pages, "source_indices": source_indices, "result_location_cut_page": cut_page}

func _w200_daeun_pencil_pages(prose: String, choice_index: int) -> Dictionary:
	var anchors: Dictionary = W200_PENCIL_CUT.get_meta(
		"underline_anchors" if choice_index == 0 else "circle_anchors", {})
	var anchor: String = str(anchors.get(LocaleManager.language, ""))
	var sources := prose.split("\n\n")
	if sources.size() != 3 or anchor.is_empty():
		return _story_page_data(prose)
	# Both pencil actions now open a paragraph. Keep original source indices.
	var data := _story_page_data(prose)
	var source := 1 if choice_index == 0 else 2
	if sources[source].begins_with(anchor) and sources[source].count(anchor) == 1:
		data["result_location_cut_page"] = (data["source_indices"] as Array).find(source)
	return data

func _split_formatted_story_page(prose: String, source_index: int, anchor: String) -> Dictionary:
	var sources := prose.split("\n\n")
	var source := sources[source_index]
	var cut := source.find(anchor) if not anchor.is_empty() else -1
	if cut <= 0 or source.count(anchor) != 1:
		return _story_page_data(prose)
	var pages: Array = []
	var indices: Array = []
	var cut_page := -1
	for i in range(sources.size()):
		var parts := [sources[i]] if i != source_index else [source.substr(0, cut), source.substr(cut)]
		for part in range(parts.size()):
			if part == 1:
				cut_page = pages.size()
			for page in _paginate_story_paragraph(str(parts[part]).strip_edges()):
				pages.append(page)
				indices.append(i)
	return {"pages": pages, "source_indices": indices, "result_location_cut_page": cut_page}

func _first_ktx_result_pages(prose: String) -> Dictionary:
	var anchors_by_locale: Dictionary = M23_FIRST_KTX_CUTS.get_meta("anchors", {})
	var anchors: Array = anchors_by_locale.get(LocaleManager.language, [])
	if anchors.size() != 2 or prose.split("\n\n").size() != 1:
		return _story_page_data(prose)
	var station := str(anchors[0])
	var cabin := str(anchors[1])
	# The revised booking sentence includes the departure time. Keep the
	# established station caption as its own shot, never split a name or clause.
	var lines := prose.split("\n")
	if lines.size() == 3 and lines[1].begins_with(cabin):
		prose = lines[0] + "\n" + station + "\n" + lines[1] + "\n" + lines[2]
	var station_at := prose.find(station)
	var cabin_at := prose.find(cabin)
	if station_at <= 0 or cabin_at < station_at + station.length() \
			or prose.count(station) != 1 or prose.count(cabin) != 1:
		return _story_page_data(prose)
	# These are three presentation beats of the same authored source paragraph.
	var parts := [prose.substr(0, station_at), prose.substr(station_at, cabin_at - station_at),
		prose.substr(cabin_at)]
	var pages: Array = []
	var cuts: Array = []
	var source_indices: Array = []
	for part in parts:
		if not pages.is_empty():
			cuts.append(pages.size())
		for page in _paginate_story_paragraph(str(part).strip_edges()):
			pages.append(page)
			source_indices.append(0)
	return {"pages": pages, "source_indices": source_indices, "first_ktx_cut_pages": cuts}

func _first_ktx_stage(page_index: int) -> int:
	var stage := 0
	for cut in _first_ktx_cut_pages:
		if page_index >= int(cut):
			stage += 1
	return stage

func _first_ktx_stage_limits(stage: int) -> Vector2i:
	var first := 0 if stage == 0 else int(_first_ktx_cut_pages[stage - 1])
	var last := _paragraphs.size() - 1 if stage == _first_ktx_cut_pages.size() \
		else int(_first_ktx_cut_pages[stage]) - 1
	return Vector2i(first, last)

func _first_ktx_phase_progress(stage: int) -> Vector2:
	var limits := _first_ktx_stage_limits(stage)
	return Vector2(_story_source_page_progress(limits.x, 0.0),
		_story_source_page_progress(limits.y, 1.0))

func _restore_localized_story_text(
		page_data: Dictionary,
		source_paragraph_index: int,
		source_page_progress: float,
		was_typing: bool,
		type_ratio: float,
		hint_was_visible: bool,
		beat_was_waiting: bool) -> void:
	_w208_scan_reveal_at = -1
	_w190_paper_reveal_at = -1
	_w227_pen_reveal_at = -1
	_w230_pen_reveal_at = -1
	_w235_paper_reveal_at = -1
	_w237_page_reveal_at = -1
	_w239_pen_reveal_at = -1
	_w239_paper_reveal_at = -1
	_w240_general_pen_reveal_at = -1
	_w240_outbound_pen_reveal_at = -1
	var old_cut := _result_location_cut_page
	var old_after_cut := old_cut >= 0 and _para_index >= old_cut
	var old_source := _story_source_paragraph_index(_para_index)
	var old_cut_progress := _story_source_page_progress(old_cut, 0.0) if old_cut >= 0 else 0.0
	var old_final_lights_stage := -1
	if _w240_final_week_lights_active() and source_paragraph_index == _story_source_paragraph_index(_paragraphs.size() - 1):
		# Language has already changed, so the existing picture owns the old side.
		var dark_cg: String = str(W240_FINAL_WEEK_LIGHTS.get_meta("dark_cg", ""))
		var green_cg: String = str(W240_FINAL_WEEK_LIGHTS.get_meta("green_cg", ""))
		old_final_lights_stage = 2 if _event_cg_id == green_cg else (1 if _event_cg_id == dark_cg else 0)
	var old_empty_chair_after := -1
	if _w239_empty_chair_active() and source_paragraph_index == 2 \
			and (not _pending_after_result or _pending_result_choice_index == 1):
		# The old picture remains authoritative after LocaleManager switches text.
		var boundary_cg := _w239_empty_chair_cg_id(2 if _pending_after_result else 1)
		old_empty_chair_after = 1 if _event_cg_id == boundary_cg else 0
	var ktx_stage := -1 if _first_ktx_cut_pages.is_empty() else _first_ktx_stage(_para_index)
	var old_ktx_range := _first_ktx_phase_progress(ktx_stage) if ktx_stage >= 0 else Vector2.ZERO
	var turn := _exchange_index(_para_index)
	var old_exchange := _exchange_progress(_exchange_pages(old_source, turn))
	_apply_story_page_data(page_data)
	var exchange_bounds := _exchange_pages(source_paragraph_index, turn)
	if old_exchange.y > old_exchange.x and exchange_bounds.x >= 0:
		var phase := clampf(inverse_lerp(old_exchange.x, old_exchange.y, source_page_progress), 0.0, 1.0)
		var reached := _exchange_progress(exchange_bounds)
		source_page_progress = lerpf(reached.x, reached.y, phase)
	if _w190_paper_prose_active() and source_paragraph_index == _w190_paper_source_index():
		var paper_range := _w190_paper_progress_range()
		if paper_range.y >= 0.0:
			# The ordinary source cursor persists which side was actually read.
			# A new font or locale must neither expose nor replay the paper clause.
			source_page_progress = maxf(source_page_progress, paper_range.y) if _w190_paper_consumed \
				else minf(source_page_progress, paper_range.x)
	if old_final_lights_stage >= 0:
		var off_range := _w240_final_week_lights_progress_range(1)
		var green_range := _w240_final_week_lights_progress_range(2)
		if off_range.y >= 0.0 and green_range.y >= 0.0:
			# Retain all three visual sides when a translation or font moves them.
			if old_final_lights_stage == 0:
				source_page_progress = minf(source_page_progress, off_range.x)
			elif old_final_lights_stage == 1:
				source_page_progress = clampf(source_page_progress, off_range.y, green_range.x)
			else:
				source_page_progress = maxf(source_page_progress, green_range.y)
			if old_final_lights_stage < 2:
				# A merged page must not expose an unread light sentence in full.
				was_typing = true
	if old_empty_chair_after >= 0:
		var chair_range := _w239_empty_chair_progress_range()
		if chair_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, chair_range.y) if old_empty_chair_after == 1 \
				else minf(source_page_progress, chair_range.x)
			if old_empty_chair_after == 0:
				was_typing = true
	if source_paragraph_index == 1:
		var scan_range := _w208_scan_progress_range()
		if scan_range.y >= 0.0:
			# Keep the visible progress on the same side of the scan when a
			# translation or font moves the clause. A later save can restore it
			# from the normal prose position alone.
			source_page_progress = maxf(source_page_progress, scan_range.y) if _w208_scan_consumed \
				else minf(source_page_progress, scan_range.x)
	if _w227_pen_result_active() and source_paragraph_index == _w227_write_source():
		var pen_range := _w227_pen_progress_range()
		if pen_range.y >= 0.0:
			# Preserve which side of the writing clause was read when a language or
			# font changes its page. Ordinary source progress remains the save owner.
			source_page_progress = maxf(source_page_progress, pen_range.y) if _w227_pen_consumed \
				else minf(source_page_progress, pen_range.x)
	if source_paragraph_index == 0:
		var father_pen_range := _w239_pen_progress_range()
		if father_pen_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, father_pen_range.y) if _w239_pen_consumed \
				else minf(source_page_progress, father_pen_range.x)
		var father_paper_range := _w239_paper_progress_range()
		if father_paper_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, father_paper_range.y) if _w239_paper_consumed \
				else minf(source_page_progress, father_paper_range.x)
		var sacrifice_pen_range := _w240_general_pen_progress_range()
		if sacrifice_pen_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, sacrifice_pen_range.y) if _w240_general_pen_consumed \
				else minf(source_page_progress, sacrifice_pen_range.x)
		var outbound_pen_range := _w240_outbound_pen_progress_range()
		if outbound_pen_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, outbound_pen_range.y) if _w240_outbound_pen_consumed \
				else minf(source_page_progress, outbound_pen_range.x)
	if _w230_pen_result_active():
		var pen_range := _w230_pen_progress_range(source_paragraph_index)
		if pen_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, pen_range.y) \
				if bool(_w230_pen_consumed.get(str(source_paragraph_index), false)) \
				else minf(source_page_progress, pen_range.x)
	if source_paragraph_index == 1:
		var paper_range := _w235_paper_progress_range()
		if paper_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, paper_range.y) if _w235_paper_consumed \
				else minf(source_page_progress, paper_range.x)
		var page_range := _w237_page_progress_range()
		if page_range.y >= 0.0:
			source_page_progress = maxf(source_page_progress, page_range.y) if _w237_page_consumed \
				else minf(source_page_progress, page_range.x)
	var preserve_ktx_stage := ktx_stage >= 0 and not _first_ktx_cut_pages.is_empty()
	if preserve_ktx_stage:
		var new_ktx_range := _first_ktx_phase_progress(ktx_stage)
		var local_progress := clampf(inverse_lerp(old_ktx_range.x, old_ktx_range.y,
			source_page_progress), 0.0, 1.0)
		source_page_progress = lerpf(new_ktx_range.x, new_ktx_range.y, local_progress)
	var preserve_cut_side := old_cut >= 0 and _result_location_cut_page >= 0 \
		and old_source == source_paragraph_index \
		and source_paragraph_index == _story_source_paragraph_index(_result_location_cut_page)
	if preserve_cut_side:
		# Locales can place the same sentence at quite different ratios.
		# Remap progress within the known side, not across the move.
		var new_cut_progress := _story_source_page_progress(_result_location_cut_page, 0.0)
		if old_after_cut:
			var progress := inverse_lerp(old_cut_progress, 1.0, source_page_progress)
			source_page_progress = lerpf(new_cut_progress, 1.0, clampf(progress, 0.0, 1.0))
		else:
			var progress := inverse_lerp(0.0, old_cut_progress, source_page_progress)
			source_page_progress = lerpf(0.0, new_cut_progress, clampf(progress, 0.0, 1.0))
	var restored_position := _story_restore_position_for_source_progress(
		source_paragraph_index, source_page_progress)
	_para_index = int(restored_position.get("page_index", 0))
	var localized_type_ratio := clampf(
		float(restored_position.get("type_ratio", type_ratio)), 0.0, 1.0)
	if exchange_bounds.x >= 0:
		if _para_index < exchange_bounds.x:
			_para_index = exchange_bounds.x
			localized_type_ratio = 0.0
		elif _para_index > exchange_bounds.y:
			_para_index = exchange_bounds.y
			localized_type_ratio = 1.0
		if not was_typing and localized_type_ratio < 0.9999:
			was_typing = true
	if preserve_ktx_stage:
		# At an exact cut the generic progress lookup can return the prior page.
		var limits := _first_ktx_stage_limits(ktx_stage)
		if _para_index < limits.x:
			_para_index = limits.x
			localized_type_ratio = 0.0
		elif _para_index > limits.y:
			_para_index = limits.y
			localized_type_ratio = 1.0
	if preserve_cut_side and old_after_cut != (_para_index >= _result_location_cut_page):
		_para_index = _result_location_cut_page if old_after_cut else _result_location_cut_page - 1
		localized_type_ratio = 0.0 if old_after_cut else 1.0
	if not was_typing and not _w208_scan_consumed and source_paragraph_index == 1 \
			and _w208_scan_reveal_position(str(_paragraphs[_para_index])) > 0:
		# A larger page can merge unread text into a fully revealed prior page.
		# Keep the newly visible part unrevealed until normal typing resumes.
		was_typing = true
	if not was_typing and not _w190_paper_consumed \
			and _w190_paper_prose_active() and source_paragraph_index == _w190_paper_source_index() \
			and _w190_paper_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	if not was_typing and not _w227_pen_consumed and source_paragraph_index == _w227_write_source() \
			and _w227_pen_reveal_position(str(_paragraphs[_para_index])) > 0:
		# A reflow can merge the unread writing clause into a finished prior page.
		was_typing = true
	if not was_typing and not _w239_pen_consumed and source_paragraph_index == 0 \
			and _w239_pen_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	if not was_typing and not _w239_paper_consumed and source_paragraph_index == 0 \
			and _w239_paper_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	if not was_typing and not _w240_general_pen_consumed and source_paragraph_index == 0 \
			and _w240_general_pen_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	if not was_typing and not _w240_outbound_pen_consumed and source_paragraph_index == 0 \
			and _w240_outbound_pen_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	if not was_typing and not bool(_w230_pen_consumed.get(str(source_paragraph_index), false)) \
			and _w230_pen_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	if not was_typing and not _w235_paper_consumed and source_paragraph_index == 1 \
			and _w235_paper_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	if not was_typing and not _w237_page_consumed and source_paragraph_index == 1 \
			and _w237_page_reveal_position(str(_paragraphs[_para_index])) > 0:
		was_typing = true
	_refresh_story_paragraph_presentation(
		_story_source_paragraph_index(_para_index), true)
	_apply_authored_result_location()
	_sync_ward_home_page()
	_sync_dialogue_band_speaker()
	if beat_was_waiting:
		_direction_pending_text = str(_paragraphs[_para_index])
		var previous_index := maxi(0, _para_index - 1)
		_type_full = str(_paragraphs[previous_index])
		_type_pos = _type_full.length()
		_typing = false
		_body_lbl.text = _type_full
		_continue_hint.visible = false
		return
	_type_full = str(_paragraphs[_para_index])
	if was_typing or (not _showing_choices and localized_type_ratio < 1.0) \
			or (_is_wedding_night_result() and source_paragraph_index == 0 and source_page_progress < 1.0):
		_type_pos = clampi(
			int(roundf(float(_type_full.length()) * localized_type_ratio)),
			0, _type_full.length())
		_type_pos = _wedding_night_type_position(
			_type_pos, _type_full.length(), source_page_progress)
		_typing = _type_pos < _type_full.length()
		_body_lbl.text = _type_full.substr(0, _type_pos)
		_continue_hint.visible = false
		if not _typing:
			_body_lbl.text = _type_full
			_continue_hint.visible = hint_was_visible and not _showing_choices
	else:
		_type_pos = _type_full.length()
		_typing = false
		_body_lbl.text = _type_full
		_continue_hint.visible = hint_was_visible \
				and not _showing_choices and not _direction_hold_active
	_rebind_w208_scan_reveal()
	_rebind_w190_paper_reveal()
	_rebind_w227_pen_reveal()
	_rebind_w230_pen_reveal()
	_rebind_w235_paper_reveal()
	_rebind_w237_page_reveal()
	_rebind_w239_pen_reveal()
	_rebind_w239_paper_reveal()
	_rebind_w240_general_pen_reveal()
	_rebind_w240_outbound_pen_reveal()
	_sync_w240_final_week_lights()
	_sync_w239_empty_chair()
	_sync_wedding_lights_out(true)

func _refresh_story_choice_language() -> void:
	if _showing_choices and is_instance_valid(_decision_phone):
		_present_decision_phone()
	if not is_instance_valid(_choice_box):
		return
	var choices: Array = _current.get("choices", [])
	for group in _choice_box.get_children():
		if group is Label and group.has_meta("blocked_choice_index"):
			var index := int(group.get_meta("blocked_choice_index"))
			if index >= 0 and index < choices.size():
				group.text = _blocked_choice_text(choices[index])
			continue
		for child in group.get_children():
			if not child is Button or not child.has_meta("choice_index"):
				continue
			var button := child as Button
			var choice_index := int(button.get_meta("choice_index", -1))
			if choice_index < 0 or choice_index >= choices.size():
				continue
			var choice: Dictionary = choices[choice_index]
			button.text = _choice_caption(choice, choice_index)
			if _showing_choices and not _read_only_replay and FULL_STORY_FLOW.is_full_run():
				for part in ["BodyPreview", "ChoiceAmounts"]:
					var strip := button.get_node_or_null(part)
					if strip != null:
						button.remove_child(strip)
						strip.queue_free()
				button.accessibility_description = ""
				_add_choice_budget(button, choice, choice_index)
	if is_instance_valid(_choice_countdown_label) and _choice_countdown_deadline_msec > 0:
		var remaining := maxf(
			0.0, float(_choice_countdown_deadline_msec - Time.get_ticks_msec()) / 1000.0)
		_choice_countdown_label.text = _countdown_caption(ceili(remaining))

func _refresh_story_speaker_language() -> void:
	if _is_chapter_card:
		return
	_update_communication_badge(
		str(_current_presentation.get("channel", "in_person")),
		str(_current_presentation.get("state", "")))
	if _sync_dialogue_band_speaker() or _sync_w125_cafe_nameplate():
		return
	if _story_nameplate_hidden() or (_showing_choices and str(_current.get("id", "")) in \
			[W112_FATHER_CALL, W117_JAEHYUK_COUNTER]):
		if is_instance_valid(_name_panel):
			_name_panel.visible = false
		return
	var portrait_id := _resolved_story_surface_portrait_id()
	var info := ImageRegistry.get_person_info(portrait_id)
	if _read_only_replay and portrait_id.begins_with("player"):
		info = info.duplicate(true)
		info["name"] = _story_player_display_name()
	if info.is_empty() or str(info.get("name", "")).is_empty():
		if is_instance_valid(_name_panel):
			_name_panel.visible = false
		return
	var display_name := str(info.get("name", ""))
	var suffix := _remote_name_suffix()
	_name_tag.text = display_name if suffix.is_empty() else "%s  ·  %s" % [display_name, suffix]
	if is_instance_valid(_name_panel):
		_name_panel.visible = true

func _refresh_continue_hint_text() -> void:
	if not is_instance_valid(_continue_hint):
		return
	var has_more_prose := _para_index >= 0 and _para_index < _paragraphs.size() - 1
	var direct_action := "" if has_more_prose else _direct_continue_action_text()
	if ControllerHints.is_pad_active():
		if has_more_prose:
			_continue_hint.text = ControllerHints.legend(_tr("[%s] 진행 · 길게 읽기", "[%s] Advance · Hold to read") \
					% ControllerHints.south())
		elif not direct_action.is_empty():
			_continue_hint.text = ControllerHints.legend("[%s] %s" % [ControllerHints.south(), direct_action])
		else:
			_continue_hint.text = ControllerHints.legend(_tr("[%s] 진행", "[%s] Advance") % ControllerHints.south())
	elif not direct_action.is_empty():
		_continue_hint.text = ControllerHints.desktop_caption(_tr(
				"Enter/클릭 · {action}", "Enter/click · {action}")).format({"action": direct_action})
	else:
		_continue_hint.text = _advance_legend()

func _direct_continue_choice_index() -> int:
	# Even when lending is unavailable, the number has not been offered
	# in the prose. Show that line and let the player say it explicitly.
	if _current.has("first_day") or _current.has("last_coin") or _current.has("late_story"):
		return -1
	if _current.has("door212") and NIGHT_DOOR.P.tapping(_current.door212):
		return -1
	if _pending_after_result or _is_chapter_card \
			or bool(_current.get("timed", false)):
		return -1
	var choices: Array = _current.get("choices", [])
	var event_id := str(_current.get("id", ""))
	if event_id in MISSED_CONTACT_AFTERMATHS:
		return MISSED_CONTACT_CONTINUE if _missed_contact_has_direct_surface(_current) else -1
	if event_id == W188_PLATFORM or event_id == W188_DEAL_ROOM:
		# New play continues the root decision at its real authored index.
		# Frozen galleries keep their historical visible 0/1 snapshot instead.
		var visible := _visible_choice_indices(_current)
		return 2 if visible == [2] else -1
	if choices.size() != 1 or not _choice_visible(
			choices[0] as Dictionary, 0):
		return -1
	return 0

func _missed_contact_can_continue(event: Dictionary) -> bool:
	if str(event.get("id", "")) not in MISSED_CONTACT_AFTERMATHS:
		return false
	var choices: Array = event.get("choices", [])
	if choices.size() != MISSED_CONTACT_CONTINUE + 1 or not choices[MISSED_CONTACT_CONTINUE] is Dictionary:
		return false
	var choice: Dictionary = choices[MISSED_CONTACT_CONTINUE]
	var keys := choice.keys()
	keys.sort()
	return keys == ["choice_kind", "result_text", "text"] and choice.get("choice_kind") == "expression" \
			and choice.get("text") is String and not str(choice.text).strip_edges().is_empty() \
			and choice.get("result_text") is String and not str(choice.result_text).strip_edges().is_empty()

func _missed_contact_has_direct_surface(event: Dictionary) -> bool:
	return _missed_contact_can_continue(event) and _visible_choice_indices(event) == [MISSED_CONTACT_CONTINUE]

func _w188_direct_choice_is_valid(event: Dictionary = {}) -> bool:
	var source := _current if event.is_empty() else event
	var event_id := str(source.get("id", ""))
	if event_id != W188_PLATFORM and event_id != W188_DEAL_ROOM:
		return false
	var choices: Array = source.get("choices", [])
	if choices.size() != 3 or not choices[2] is Dictionary:
		return false
	var choice: Dictionary = choices[2]
	var keys := choice.keys()
	keys.sort()
	if keys != ["choice_kind", "follow_up_event", "result_text", "text"]:
		return false
	var expected_follow_up := "arc_father_passing_hospital_room" \
			if event_id == W188_PLATFORM else "arc_father_passing_deal_morning"
	return choice.get("choice_kind") == "decision" \
		and choice.get("follow_up_event") == expected_follow_up \
		and typeof(choice.get("text")) == TYPE_STRING \
		and not str(choice.get("text")).strip_edges().is_empty() \
		and typeof(choice.get("result_text")) == TYPE_STRING \
		and not str(choice.get("result_text")).strip_edges().is_empty()

func _uses_plain_continue(event_id: String) -> bool:
	if event_id == AUTUMN.SCENES.nov or (_read_only_replay and (_gallery_replay_snapshot.has("autumn") or _gallery_replay_snapshot.has("weekend"))):
		return true
	return event_id in [
		PROLOGUE_FLASHFORWARD, "story_arrival", "story_knee_door", "story_knee_witness",
		"story_last_payment_wait", "story_last_payment_exit", "story_pressure",
		"arc_father_passing_hospital_room", "arc_father_passing_deal_morning"]

func _direct_continue_action_text() -> String:
	var choice_index := _direct_continue_choice_index()
	if choice_index < 0:
		return ""
	if _uses_plain_continue(str(_current.get("id", ""))):
		return _tr("계속", "Continue")
	var choices: Array = _current.get("choices", [])
	var choice: Dictionary = choices[choice_index]
	var base_text := str(choice.get("text", _tr("계속", "Continue")))
	if not _read_only_replay:
		base_text = LATER_OUTINGS.choice(str(_current.get("id")), choice_index, YEAR_FIVE.quoted_choice(_current, choice_index, base_text))
		base_text = preload("res://systems/CareerLife.gd").wedding_label(_current, choice_index, base_text)
	return _fmt(_moral_perception_text(choice.get("text_if_moral", {}), base_text))


func _story_has_pending_fatal_state() -> bool:
	# StoryMode does not own the ending screen. It must stop authored follow-ups
	# as soon as a choice crosses a fatal threshold, then let the newly loaded
	# MainGame run the canonical check while its game_over listener is connected.
	return GameState.is_game_over \
		or int(GameState.health) <= 0 \
		or int(GameState.mental) <= 0 \
		or GameState.get_total_asset_value() < -100_000_000.0 \
		or GameState.addiction_ends_run()


func _restoring_saved_result_phase() -> bool:
	if _pending_restore_context.is_empty() \
			or str(_pending_restore_context.get("phase", "")) != "result" \
			or _queue.is_empty():
		return false
	return str(_pending_restore_context.get("event_id", "")) \
		== str(_queue.front())


func _resume_dialogue_choice_receipt_matches(
		context: Dictionary, event_id: String, choice_index: int) -> bool:
	# Legacy event receipts did not persist choice_index. Accept those saves only
	# when the saved Dialogue History contains one exact choice on the active
	# event serial. A matching entry from an older occurrence is not authority.
	var raw_log: Variant = context.get("dialogue_log", {})
	if not raw_log is Dictionary:
		return false
	var dialogue_log := raw_log as Dictionary
	var event_serial := int(dialogue_log.get("event_serial", 0))
	var raw_entries: Variant = dialogue_log.get("entries", [])
	if event_serial <= 0 or not raw_entries is Array:
		return false
	var current_serial_choices := 0
	var matching_choices := 0
	for raw_entry in raw_entries as Array:
		if not raw_entry is Dictionary:
			continue
		var entry := raw_entry as Dictionary
		if int(entry.get("event_serial", 0)) != event_serial \
				or str(entry.get("kind", "")) != "choice":
			continue
		current_serial_choices += 1
		if str(entry.get("event_id", "")) == event_id \
				and int(entry.get("choice_index", -1)) == choice_index:
			matching_choices += 1
	return current_serial_choices == 1 and matching_choices == 1


func _applied_result_choice_receipt_matches(
		event_id: String, choice_index: int, choice: Dictionary,
		context: Dictionary) -> bool:
	var dialogue_matches := _resume_dialogue_choice_receipt_matches(
		context, event_id, choice_index)
	# Expression-only choices intentionally create no GameState receipt because
	# they mutate no run state. Their exact current-serial dialogue entry is the
	# complete authority needed to restore their result page.
	if GameState.is_expression_choice(choice):
		return dialogue_matches
	if GameState.event_log.is_empty():
		return false
	var raw_receipt: Variant = GameState.event_log.back()
	if not raw_receipt is Dictionary:
		return false
	var receipt := raw_receipt as Dictionary
	if str(receipt.get("event_id", "")) != event_id:
		return false
	if receipt.has("choice_index"):
		var raw_index: Variant = receipt.get("choice_index")
		if typeof(raw_index) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		return int(raw_index) == choice_index
	# Compatibility path for saves created before indexed event receipts. It is
	# deliberately fail-closed when history is absent, duplicated, or truncated.
	return dialogue_matches


func _restored_result_receipt_matches_event(event: Dictionary) -> bool:
	if _pending_restore_context.is_empty() \
			or str(_pending_restore_context.get("phase", "")) != "result" \
			or str(_pending_restore_context.get("event_id", "")) \
				!= str(event.get("id", "")):
		return false
	var choices: Array = event.get("choices", [])
	var choice_index := int(_pending_restore_context.get(
		"pending_result_choice_index", -1))
	if choice_index < 0 or choice_index >= choices.size() \
			or not choices[choice_index] is Dictionary:
		return false
	return _applied_result_choice_receipt_matches(
		str(event.get("id", "")), choice_index,
		choices[choice_index] as Dictionary, _pending_restore_context)


func _restoring_applied_father_passing_terminal_result(
		event: Dictionary) -> bool:
	# The terminal choice is the point that writes father_passed. A save taken on
	# its result page must remain observable after reload, but the same event must
	# never be startable again from a stale queue or direct trigger.
	if _pending_restore_context.is_empty() \
			or str(_pending_restore_context.get("phase", "")) != "result" \
			or str(_pending_restore_context.get("event_id", "")) \
				!= str(event.get("id", "")) \
			or not EventManager.father_death_is_monotonic():
		return false
	var tags: Array = event.get("tags", [])
	if not tags.has("father_passing_terminal"):
		return false
	var choices: Array = event.get("choices", [])
	var choice_index := int(_pending_restore_context.get(
		"pending_result_choice_index", -1))
	if choice_index < 0 or choice_index >= choices.size():
		return false
	var choice: Dictionary = choices[choice_index]
	var flags: Array = choice.get("flags", [])
	var father_effect: Variant = choice.get("cast_effects", {}).get(
		"father", {})
	if not flags.has("father_passed") \
			or not father_effect is Dictionary \
			or str((father_effect as Dictionary).get("stage", "")) != "passed":
		return false
	# Do not let a damaged save splice the hospital result onto the deal branch,
	# or vice versa. Every flag authored by the terminal choice and the latest
	# event receipt must identify this exact already-applied result.
	for raw_flag in flags:
		if not bool(GameState.flags.get(str(raw_flag), false)):
			return false
	return _applied_result_choice_receipt_matches(
		str(event.get("id", "")), choice_index, choice,
		_pending_restore_context)

func _migrate_live_event_variant_result_resume(
		previous_event_id: String, replacement_event_id: String) -> bool:
	if _pending_restore_context.is_empty() \
			or str(_pending_restore_context.get("event_id", "")) \
				!= previous_event_id \
			or str(_pending_restore_context.get("phase", "")) != "result":
		return false
	var choices: Array = _current.get("choices", [])
	var choice_index := int(_pending_restore_context.get(
		"pending_result_choice_index", -1))
	if choice_index < 0 or choice_index >= choices.size():
		return false
	var choice: Dictionary = choices[choice_index]
	# A result page is an observation of an already-applied choice, not authority
	# to invent one. Bind both the source event and its exact authored option
	# before rewriting any history to the monotonic-state replacement.
	var source_event: Dictionary = DataRegistry.find_event(previous_event_id)
	var source_choices: Array = source_event.get("choices", [])
	if choice_index >= source_choices.size() \
			or not source_choices[choice_index] is Dictionary \
			or not _applied_result_choice_receipt_matches(
				previous_event_id, choice_index,
				source_choices[choice_index] as Dictionary,
				_pending_restore_context):
		return false
	var result_text: String = _fmt(
		str(choice.get("result_text", ""))).strip_edges()
	if result_text.is_empty():
		return false

	var migrated_context := _pending_restore_context.duplicate(true)
	migrated_context["event_id"] = replacement_event_id
	migrated_context["pending_result_choice_index"] = choice_index
	# The old variant's follow-up and transition contracts may describe a living
	# participant. Re-resolve the authored edge against the replacement choice,
	# and discard any target that is no longer legal in the monotonic state.
	var safe_follow_up := _choice_follow_up_id(
		choice, replacement_event_id, choice_index)
	if not safe_follow_up.is_empty():
		var live_follow_up := EventManager.live_event_variant_id(safe_follow_up)
		var follow_up_event: Dictionary = DataRegistry.find_event(live_follow_up)
		if live_follow_up.is_empty() or follow_up_event.is_empty() \
				or not EventManager._event_passes_hard_state_contracts(
					follow_up_event):
			safe_follow_up = ""
		else:
			safe_follow_up = live_follow_up
	migrated_context["pending_follow_up"] = safe_follow_up
	for transition_key in [
		"next_transition_mode", "current_transition_mode",
	]:
		migrated_context[transition_key] = ""
	for transition_contract_key in [
		"next_transition_contract", "current_transition_contract",
	]:
		migrated_context[transition_contract_key] = {}
	for timer_key in [
		"timer_remaining_msec", "timer_total_msec",
	]:
		migrated_context[timer_key] = -1

	# Result prose can have a different paragraph topology in the safe variant.
	# Resume at the beginning of that result rather than mapping an old source
	# offset onto a sentence the player had never seen.
	var result_page_data := _story_page_data(result_text)
	migrated_context["paragraph_index"] = 0
	migrated_context["paragraph_was_typing"] = true
	migrated_context["type_pos"] = 0
	migrated_context["paragraph_type_ratio"] = 0.0
	migrated_context["source_paragraph_index"] = 0
	migrated_context["source_text_progress"] = 0.0
	migrated_context["source_paragraph_count"] = \
		_story_page_data_source_paragraph_count(result_page_data)
	migrated_context["story_locale"] = LocaleManager.language

	_migrate_dialogue_log_current_event_variant(
		migrated_context, previous_event_id, replacement_event_id,
		choice_index, choice)
	_migrate_game_state_current_event_variant_logs(
		previous_event_id, replacement_event_id, choice)
	_pending_follow_up = safe_follow_up
	_next_transition_mode = ""
	_current_transition_mode = ""
	_next_transition_contract = {}
	_current_transition_contract = {}
	_pending_restore_context = migrated_context
	return true

func _capture_gallery_replay_pair(root_id: String) -> bool:
	if root_id.is_empty() \
			or root_id == DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID \
			or not MetaProgression.is_gallery_replay_root(root_id):
		return false
	var closure: Array[String] = \
		MetaProgression.gallery_replay_closure_ids(root_id)
	if closure.is_empty():
		return false
	var selector_matches: Dictionary = {}
	var visible_choice_indices: Dictionary = {}
	for event_id in closure:
		var event: Dictionary = DataRegistry.find_event(event_id)
		if event.is_empty():
			return false
		selector_matches[event_id] = _live_gallery_selector_matches(event)
		visible_choice_indices[event_id] = \
			_live_gallery_visible_choice_indices(event)
	var snapshot: Dictionary = MetaProgression.build_scene_replay_snapshot(
		root_id, selector_matches, visible_choice_indices)
	return not snapshot.is_empty() \
		and MetaProgression.record_scene_replay_pair(root_id, snapshot)

func _append_gallery_selector(matches: Array[String], selector_id: String) -> void:
	var normalized := selector_id.strip_edges()
	if not normalized.is_empty() and not matches.has(normalized):
		matches.append(normalized)

# W157 remembers the appointment on the Saturday in W153, not today's partner.
const W157_REVIEW := "arc_36_unexpected_hand"
const W157_WARD := "arc_36_unexpected_hand_person_deal"
const W157_REVIEW_STORE := "arc_y4_three_promises_protected_deal&daeun_romance_started"
const W157_REVIEW_CLINIC := "arc_y4_three_promises_protected_deal"

func _w157_recorded_selector(id: String) -> String:
	if id != W157_REVIEW and id != W157_WARD:
		return ""
	var expected_choice := 2 if id == W157_REVIEW else 0
	var selected := ""
	for item in GameState.event_log:
		if not item is Dictionary:
			continue
		var producer := str(item.get("event_id", ""))
		if producer not in ["arc_y4_three_promises", "arc_y4_three_promises_deal_only"]:
			continue
		if not selected.is_empty() or item.get("turn") != 153 or item.get("choice_index") != expected_choice:
			return ""
		var store := producer == "arc_y4_three_promises"
		if id == W157_REVIEW:
			selected = W157_REVIEW_STORE if store else W157_REVIEW_CLINIC
		else:
			selected = "daeun_romance_started" if store else "description"  # No relationship flag for the clinic.
	return selected

func _live_description_selector_allowed(id: String, selector: String) -> bool:
	# The invitation and the meal on the next visit have separate receipts.
	if id == YEAR_THREE.WEDDING_NIGHT and selector == "daeun_hometown_visited":
		return bool(GameState.flags.get("arc_daeun_hometown_2_seen", false))
	return preload("res://systems/StoryVisits.gd").sangchul_recall_allowed(id, selector)

func _live_gallery_selector_matches(event: Dictionary) -> Array[String]:
	var matches: Array[String] = []
	var id := str(event.get("id", ""))
	var recorded := _w157_recorded_selector(id)
	var slot := _description_slot(event)
	if slot > 0:
		_append_gallery_selector(matches, "description_cycle_%d" % slot)
	var memory := RHYTHM_RECALL.recorded_meeting(id, GameState.flags)
	if not memory.is_empty():
		_append_gallery_selector(matches, memory)
	var reading := JIYEON_SPEECH.live(id)
	if not reading.is_empty():
		_append_gallery_selector(matches, reading)
	for map_key in ["portrait_if_known", "cg_if_known", "description_if_known"]:
		var raw_map: Variant = event.get(map_key, {})
		if not raw_map is Dictionary:
			continue
		for raw_selector in (raw_map as Dictionary).keys():
			var selector_id := str(raw_selector)
			if map_key == "description_if_known" and not _live_description_selector_allowed(id, selector_id):
				continue
			if map_key == "description_if_known" and (id == W157_WARD or id == W157_REVIEW):
				if not recorded.is_empty():
					if selector_id == recorded:
						_append_gallery_selector(matches, selector_id)
					continue
				if id == W157_REVIEW and selector_id in [W157_REVIEW_STORE, W157_REVIEW_CLINIC]:
					continue  # An older log proves only the missed pair.
			if id in PORTFOLIO_HABITS and selector_id in FULL_STORY_FLOW.TRADING_SESSION.SELECTORS:
				if selector_id == _previous_portfolio_selector():
					_append_gallery_selector(matches, selector_id)
				continue
			if id == "habit_casino_trip" and selector_id in SHUTTLE_SELECTORS:
				if selector_id == _last_shuttle_selector():
					_append_gallery_selector(matches, selector_id)
				continue
			if _live_known_flag_condition_matches(selector_id):
				_append_gallery_selector(matches, selector_id)
	var held_map: Variant = event.get("description_if_held", {})
	if held_map is Dictionary:
		for raw_item_id in (held_map as Dictionary).keys():
			var item_id := str(raw_item_id).strip_edges()
			if not item_id.is_empty() and GameState.has_item(item_id):
				_append_gallery_selector(matches, item_id)
	var memory_map: Variant = event.get("description_memory_if_known", {})
	if memory_map is Dictionary:
		for raw_condition in (memory_map as Dictionary).keys():
			var condition_key := str(raw_condition)
			if _live_story_memory_condition_matches(condition_key):
				_append_gallery_selector(matches, condition_key)
	if event.has("description_low_mental") and int(GameState.mental) <= 20:
		_append_gallery_selector(matches, "description_low_mental")
	var housing := str(GameState.housing)
	if event.has("description_long_gosiwon") and housing == "gosiwon" \
			and int(GameState.housing_months.get(housing, 0)) >= 6:
		_append_gallery_selector(matches, "description_long_gosiwon")
	if event.has("description_orthodox") \
			and int(GameState.route_orthodox) > int(GameState.route_unorthodox) + 15:
		_append_gallery_selector(matches, "description_orthodox")
	if event.has("description_unorthodox") \
			and int(GameState.route_unorthodox) > int(GameState.route_orthodox) + 15:
		_append_gallery_selector(matches, "description_unorthodox")
	for raw_choice in event.get("choices", []):
		if not raw_choice is Dictionary:
			continue
		var required_flags: Variant = (raw_choice as Dictionary).get(
			"follow_up_requires_flags", [])
		if not required_flags is Array:
			continue
		for raw_flag in required_flags as Array:
			var flag_id := str(raw_flag).strip_edges()
			if not flag_id.is_empty() \
					and bool(GameState.flags.get(flag_id, false)):
				_append_gallery_selector(matches, flag_id)
	matches.sort()
	return matches

func _live_gallery_visible_choice_indices(event: Dictionary) -> Array[int]:
	var visible: Array[int] = []
	var choices: Array = event.get("choices", [])
	var event_id := str(event.get("id", ""))
	for choice_index in range(choices.size()):
		if event_id in MISSED_CONTACT_AFTERMATHS \
				and (choice_index != MISSED_CONTACT_CONTINUE or not _missed_contact_can_continue(event)):
			continue
		if (event_id == W188_PLATFORM or event_id == W188_DEAL_ROOM) \
				and (choice_index != 2 or not _w188_direct_choice_is_valid(event)):
			continue
		var raw_choice: Variant = choices[choice_index]
		if raw_choice is Dictionary and _live_gallery_choice_visible(
				event, raw_choice as Dictionary):
			visible.append(choice_index)
	return visible

func _live_gallery_choice_visible(
		event: Dictionary, choice: Dictionary) -> bool:
	var need_item := str(choice.get("requires_item", ""))
	if not need_item.is_empty() and not GameState.has_item(need_item):
		return false
	if not GameState.choice_available(event, choice):
		return false
	var obligation_id := str(choice.get(
		"v2_obligation_id", "")).strip_edges()
	return obligation_id.is_empty() or not DEMO_CORE_LOOP_V2.is_active() \
		or DEMO_CORE_LOOP_V2.story_choice_available(
			str(event.get("id", "")), obligation_id)

func _capture_first_bill_replay_snapshot(choice_index: int = -1) -> bool:
	var snapshot: Dictionary = {}
	if choice_index >= 0 and not _first_bill_live_prechoice_snapshot.is_empty():
		snapshot = DEMO_CORE_LOOP_V2.first_bill_replay_snapshot_with_choice(
			_first_bill_live_prechoice_snapshot, choice_index)
	elif not _first_bill_replay_snapshot.is_empty():
		snapshot = DEMO_CORE_LOOP_V2.validated_first_bill_replay_snapshot(
			_first_bill_replay_snapshot)
	else:
		# Result-phase saves created before this feature have no pre-choice
		# snapshot. DemoCore provides a best-effort inverse for that compatibility
		# path; every new playthrough takes the exact branch above.
		snapshot = DEMO_CORE_LOOP_V2.build_first_bill_replay_snapshot()
	var raw_receipt: Variant = snapshot.get("obligation_receipt", {})
	if snapshot.is_empty() or not raw_receipt is Dictionary \
			or (raw_receipt as Dictionary).is_empty():
		return false
	if not MetaProgression.record_scene_replay_pair(
			DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID, snapshot):
		return false
	GameState.record_run_scene_seen(DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID)
	_first_bill_replay_snapshot = snapshot.duplicate(true)
	_first_bill_live_prechoice_snapshot.clear()
	return true

# ── 이벤트 로딩 ───────────────────────────────────────────────
func _chapter5_causal_exact_keys(
		data: Dictionary, expected: Array[String]) -> bool:
	if data.size() != expected.size():
		return false
	for key in expected:
		if not data.has(key):
			return false
	return true

func _chapter5_causal_event_with_reads(event: Dictionary) -> Dictionary:
	if event.is_empty() or _read_only_replay:
		return event
	var event_id := str(event.get("id", ""))
	if not CHAPTER5_CAUSAL_ROUTE.is_owned_event(event_id):
		return event
	var expected := CHAPTER5_CAUSAL_ROUTE.expected_read_contract(event_id)
	var has_authored_reads := event.has("chapter5_causal_reads")
	# A target with required causal echoes cannot silently lose the authored
	# surface, while roots without a declared read contract cannot invent one.
	if expected.is_empty():
		return {} if has_authored_reads else event
	if not has_authored_reads \
			or not event.get("chapter5_causal_reads") is Dictionary:
		return {}
	var reads: Dictionary = event["chapter5_causal_reads"]
	if not _chapter5_causal_exact_keys(reads, [
			"source_event_ids", "optional_source_event_ids", "texts", "mode",
		]) \
			or str(reads.get("mode", "")) != "prepend" \
			or not reads.get("source_event_ids") is Array \
			or not reads.get("optional_source_event_ids") is Array \
			or not reads.get("texts") is Array:
		return {}
	var source_ids: Array = reads["source_event_ids"]
	var optional_ids: Array = reads["optional_source_event_ids"]
	var text_rows: Array = reads["texts"]
	if source_ids != expected.get("source_event_ids", []) \
			or optional_ids != expected.get("optional_source_event_ids", []) \
			or text_rows.size() != source_ids.size():
		return {}
	var target_sequence := GameState.chapter5_causal_event_sequence(event_id)
	var prefixes: Array[String] = []
	var seen_sources: Dictionary = {}
	for source_index in range(source_ids.size()):
		var raw_source_id: Variant = source_ids[source_index]
		if not raw_source_id is String:
			return {}
		var source_id := str(raw_source_id)
		var source_sequence := GameState.chapter5_causal_event_sequence(source_id)
		if source_id.is_empty() or seen_sources.has(source_id) \
				or source_sequence < 1 or source_sequence >= target_sequence:
			return {}
		seen_sources[source_id] = true
		var raw_text_row: Variant = text_rows[source_index]
		var choice_count := GameState.chapter5_causal_choice_count(source_id)
		if choice_count < 1 or not raw_text_row is Array \
				or (raw_text_row as Array).size() != choice_count:
			return {}
		var text_row: Array = raw_text_row
		var distinct_texts: Dictionary = {}
		for raw_text in text_row:
			if not raw_text is String or str(raw_text).strip_edges().is_empty() \
					or distinct_texts.has(str(raw_text)):
				return {}
			distinct_texts[str(raw_text)] = true
		var receipt := GameState.chapter5_causal_receipt_snapshot(source_id)
		if receipt.is_empty():
			if optional_ids.has(source_id):
				continue
			return {}
		var selected_choice := GameState.chapter5_causal_selected_choice(source_id)
		if selected_choice < 0 or selected_choice >= text_row.size() \
				or int(receipt.get("choice_index", -1)) != selected_choice:
			return {}
		prefixes.append(str(text_row[selected_choice]).strip_edges())
	for raw_optional_id in optional_ids:
		if not raw_optional_id is String \
				or not seen_sources.has(str(raw_optional_id)):
			return {}
	if prefixes.is_empty() or not event.get("description", "") is String:
		return {}
	var resolved := event.duplicate(true)
	var body := str(event.get("description", "")).strip_edges()
	resolved["description"] = "\n\n".join(prefixes) \
		+ ("\n\n" + body if not body.is_empty() else "")
	return resolved

func _chapter5_finale_event_with_reads(event: Dictionary) -> Dictionary:
	if event.is_empty() or _read_only_replay:
		return event
	var event_id := str(event.get("id", ""))
	if not CHAPTER5_FINALE_ROUTE.is_owned_event(event_id):
		return event
	var expected := CHAPTER5_FINALE_ROUTE.expected_read_contract(event_id)
	var has_authored_reads := event.has("chapter5_finale_reads")
	if expected.is_empty():
		return {} if has_authored_reads else event
	if not has_authored_reads \
			or not event.get("chapter5_finale_reads") is Dictionary:
		return {}
	var reads: Dictionary = event["chapter5_finale_reads"]
	if not _chapter5_causal_exact_keys(
			reads, ["sources", "texts", "mode"]) \
			or not reads.get("sources") is Array \
			or not reads.get("texts") is Array:
		return {}
	if not expected.get("sources") is Array:
		return {}
	var read_mode := str(reads.get("mode", ""))
	if read_mode not in ["prepend", "inline_slots"] \
			or read_mode != str(expected.get("mode", "")):
		return {}
	var sources: Array = reads["sources"]
	var text_rows: Array = reads["texts"]
	if sources != expected["sources"] \
			or text_rows.size() != sources.size():
		return {}
	var prefixes: Array[String] = []
	for source_index in range(sources.size()):
		var raw_source: Variant = sources[source_index]
		var raw_text_row: Variant = text_rows[source_index]
		if not raw_source is Dictionary or not raw_text_row is Array:
			return {}
		var resolved_source := GameState.chapter5_finale_read_source_snapshot(
			raw_source as Dictionary)
		if not bool(resolved_source.get("ok", false)):
			return {}
		var domain_size := int(resolved_source.get("count", 0))
		var selected_index := int(resolved_source.get("index", -1))
		var text_row: Array = raw_text_row
		if domain_size < 1 or text_row.size() != domain_size \
				or selected_index < 0 or selected_index >= domain_size:
			return {}
		var distinct_texts: Dictionary = {}
		for raw_text in text_row:
			if not raw_text is String \
					or str(raw_text).strip_edges().is_empty() \
					or "[[c5read:" in str(raw_text) \
					or distinct_texts.has(str(raw_text)):
				return {}
			distinct_texts[str(raw_text)] = true
		prefixes.append(str(text_row[selected_index]).strip_edges())
	if prefixes.is_empty() or not event.get("description", "") is String:
		return {}
	var resolved := event.duplicate(true)
	var body := str(event.get("description", "")).strip_edges()
	if read_mode == "prepend":
		resolved["description"] = "\n\n".join(prefixes) \
			+ ("\n\n" + body if not body.is_empty() else "")
		return resolved
	if body.is_empty():
		return {}
	var previous_slot_position := -1
	for source_index in range(prefixes.size()):
		var slot := "[[c5read:%d]]" % source_index
		if body.count(slot) != 1:
			return {}
		var slot_position := body.find(slot)
		if slot_position <= previous_slot_position:
			return {}
		previous_slot_position = slot_position
		body = body.replace(slot, prefixes[source_index])
	if "[[c5read:" in body:
		return {}
	resolved["description"] = body
	return resolved

func _chapter5_causal_live_ingress_allowed(event_id: String) -> bool:
	if not GameState.chapter5_causal_is_owned_event(event_id):
		return true
	if GameState.chapter5_causal_ingress_available(event_id):
		return true
	# A result-phase save observes a choice that is already committed. It may
	# render that exact immutable result once, but a prose/choice save cannot use
	# an old receipt to reopen the root.
	if str(_pending_restore_context.get("phase", "")) != "result" \
			or str(_pending_restore_context.get("event_id", "")) != event_id:
		return false
	return GameState.chapter5_causal_receipt_matches(
		event_id,
		int(_pending_restore_context.get("pending_result_choice_index", -1)))

func _chapter5_finale_live_ingress_allowed(event_id: String) -> bool:
	if DataRegistry.is_archived_property_execution(event_id):
		return false
	if not GameState.chapter5_finale_is_owned_event(event_id):
		return true
	if GameState.chapter5_finale_ingress_available(event_id):
		return true
	# A saved result page may observe its already-committed immutable receipt,
	# but no prose/choice save can reopen a completed finale stage.
	if str(_pending_restore_context.get("phase", "")) != "result" \
			or str(_pending_restore_context.get("event_id", "")) != event_id:
		return false
	return GameState.chapter5_finale_receipt_matches(
		event_id,
		int(_pending_restore_context.get("pending_result_choice_index", -1)))

func _close_chapter5_causal_invalid_read_surface(event_id: String) -> void:
	if _read_only_replay \
			or not CHAPTER5_CAUSAL_ROUTE.is_owned_event(event_id):
		return
	var close_result := GameState.close_chapter5_causal_route(
		CHAPTER5_CAUSAL_ROUTE.CLOSE_REASON_READ_SURFACE_INVALID)
	if not bool(close_result.get("ok", false)):
		push_error(
			"Chapter 5 causal route could not fail closed after an invalid read surface: %s"
			% str(close_result.get("error", "unknown")))

func _close_chapter5_finale_invalid_read_surface(event_id: String) -> void:
	if _read_only_replay \
			or not CHAPTER5_FINALE_ROUTE.is_owned_event(event_id):
		return
	var close_result := GameState.close_chapter5_finale_route(
		CHAPTER5_FINALE_ROUTE.CLOSE_REASON_READ_SURFACE_INVALID)
	if not bool(close_result.get("ok", false)):
		push_error(
			"Chapter 5 finale could not fail closed after an invalid read surface: %s"
			% str(close_result.get("error", "unknown")))

func _queue_chapter5_same_turn_ingress() -> void:
	var next_event_id := GameState.chapter5_causal_next_event_for_turn()
	if next_event_id.is_empty() or _queue.has(next_event_id):
		return
	if not _read_only_replay and FULL_STORY_FLOW.is_full_run() \
			and not FULL_STORY_FLOW.append_causal_ingress(
				str(_current.get("id", "")), _pending_result_choice_index, next_event_id):
		push_error("Full story rejected the causal same-turn handoff")
		return
	_queue.push_front(next_event_id)

func _queue_chapter5_finale_same_turn_ingress() -> void:
	var next_event_id := GameState.chapter5_finale_next_event_for_turn()
	if next_event_id.is_empty() or _queue.has(next_event_id):
		return
	if not _read_only_replay and FULL_STORY_FLOW.is_full_run() \
			and not FULL_STORY_FLOW.append_finale_ingress(
				str(_current.get("id", "")), _pending_result_choice_index, next_event_id):
		push_error("Full story rejected the finale same-turn handoff")
		return
	_queue.push_front(next_event_id)

func _load_next_event():
	_ensemble.clear(_portrait)
	_scene_end_remaining = 0.0
	_reset_advance_hold()
	_stop_story_choice_countdown()
	if is_instance_valid(_wedding_lights_out) and _wedding_lights_out.visible:
		_wedding_lights_out_handoff = false
		_set_wedding_lights_out(false, true)
	# A decisive choice may end the run immediately (notably the Week-24
	# urgent shift at critical health). Do not let an authored follow-up or a
	# remaining bundle root play over the ending that MainGame now owns.
	if not _read_only_replay \
			and _story_has_pending_fatal_state() \
			and not _restoring_saved_result_phase():
		_pending_follow_up = ""
		_queue.clear()
		_finish_all()
		return
	# Old or damaged saves can contain a long run of stale IDs. Skip them in one
	# bounded stack frame; recursive self-calls made queue length a stack-overflow
	# input even though every individual rejection was otherwise safe.
	var event_id := ""
	var dropped_casino_root := false
	while true:
		# A saved result is allowed to render over its own fatal choice once. If
		# that exact restore root is missing, rejected, or consumed, re-evaluate
		# before the same iterative scan can expose any sentinel/follow-up behind
		# it. The former recursive loader naturally revisited the top guard here.
		if not _read_only_replay \
				and _story_has_pending_fatal_state() \
				and not _restoring_saved_result_phase():
			_pending_follow_up = ""
			_queue.clear()
			_finish_all()
			return
		if _queue.is_empty():
			_finish_all(dropped_casino_root)
			return
		var previous_event_id := str(_current.get("id", "")).strip_edges()
		event_id = str(_queue.pop_front())
		if not preload("res://systems/GambleBranchBeats.gd").story_available_in_build(event_id):
			if _read_only_replay:
				_fail_closed_gallery_replay()
				return
			dropped_casino_root = FULL_STORY_FLOW.finish_unavailable_venue_root(event_id) or dropped_casino_root
			_pending_restore_context.clear()
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		if event_id == YEAR_FIVE.LAST_TABLE and not _read_only_replay and str(_pending_restore_context.get("phase", "")) != "result" \
				and not preload("res://systems/GambleSettlement.gd").last_table_available(GameState.flags) and FULL_STORY_FLOW.drop_unearned_last_table():
			dropped_casino_root = true
			_pending_restore_context.clear()
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		if _read_only_replay and not _gallery_replay_event_allowed(event_id):
			_fail_closed_gallery_replay()
			return
		if not _read_only_replay \
				and not _chapter5_causal_live_ingress_allowed(event_id):
			_pending_restore_context.clear()
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		if not _read_only_replay \
				and not _chapter5_finale_live_ingress_allowed(event_id):
			_pending_restore_context.clear()
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		# Follow-ups already prepare their edge in _after_result. Roots that were
		# queued together also need their authored transition contract; otherwise
		# an internal cut silently falls back to whatever the prior scene left on
		# screen.
		if _next_transition_contract.is_empty() \
				and not previous_event_id.is_empty() \
				and previous_event_id != event_id:
			var queued_transition := DataRegistry.get_story_transition(
				previous_event_id, event_id)
			_next_transition_contract = queued_transition.duplicate(true)
			_next_transition_mode = str(queued_transition.get("mode", ""))
		_current = DataRegistry.find_event(event_id)
		if _current.is_empty():
			_close_chapter5_causal_invalid_read_surface(event_id)
			_close_chapter5_finale_invalid_read_surface(event_id)
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		if not _read_only_replay:
			var live_event_id := EventManager.live_event_variant_id(event_id)
			if live_event_id.is_empty():
				_close_chapter5_causal_invalid_read_surface(event_id)
				_close_chapter5_finale_invalid_read_surface(event_id)
				_current = {}
				_pending_restore_context.clear()
				_next_transition_mode = ""
				_next_transition_contract = {}
				continue
			if live_event_id != event_id:
				# The receipt ledger binds this route to exact authored IDs. A
				# state variant without its own ledger root cannot inherit that
				# choice/actor/document identity or leave the source reopening.
				if CHAPTER5_CAUSAL_ROUTE.is_owned_event(event_id) \
						or CHAPTER5_FINALE_ROUTE.is_owned_event(event_id):
					_close_chapter5_causal_invalid_read_surface(event_id)
					_close_chapter5_finale_invalid_read_surface(event_id)
					_current = {}
					EventManager.current_event = {}
					_pending_restore_context.clear()
					_next_transition_mode = ""
					_next_transition_contract = {}
					continue
				var previous_variant_id: String = event_id
				var was_result_resume := not _pending_restore_context.is_empty() \
					and str(_pending_restore_context.get("phase", "")) \
						== "result" \
					and str(_pending_restore_context.get("event_id", "")) \
						== previous_variant_id
				event_id = live_event_id
				_current = DataRegistry.find_event(event_id)
				# A result-phase save already owns an applied choice. Preserve that
				# result receipt while replacing only the now-contradictory live prose;
				# other phases conservatively restart the replacement scene.
				if not _migrate_live_event_variant_result_resume(
						previous_variant_id, event_id):
					# The replacement restarts from its first page, so current-
					# serial history will be authored again. Remove the stale live
					# prose now instead of leaving a ghost entry in the log.
					_remove_dialogue_log_current_event_entries(
						_pending_restore_context, previous_variant_id)
					_pending_restore_context.clear()
					if was_result_resume:
						# The source choice may already have changed state. Never
						# turn an untrusted result save into a second playable copy
						# of the replacement event.
						_current = {}
						EventManager.current_event = {}
						_next_transition_mode = ""
						_next_transition_contract = {}
						if _story_has_pending_fatal_state():
							_pending_follow_up = ""
							_queue.clear()
							_finish_all()
							return
						continue
		if not _read_only_replay and FULL_STORY_FLOW.owns_session() \
				and not FULL_STORY_FLOW.bind_current_live_root(event_id):
			push_error("Full story could not bind its exact live root")
			return
		# Materialize the run-specific year candidates before validating a saved
		# result choice. The catalog root owns only a placeholder option, while a
		# live result receipt may legally point at dynamic index 1, 2, or 3.
		# Invalid curation roots remain part of this same bounded queue scan.
		var curation_year := int(_current.get("year_scene_year", 0))
		if curation_year > 0:
			var curation_choices := GameState.build_year_scene_choices(
				curation_year)
			if curation_choices.size() < 3:
				var rejected_curation_result := \
					not _pending_restore_context.is_empty() \
					and str(_pending_restore_context.get("phase", "")) \
						== "result" \
					and str(_pending_restore_context.get("event_id", "")) \
						== event_id
				_current = {}
				EventManager.current_event = {}
				_pending_restore_context.clear()
				_next_transition_mode = ""
				_next_transition_contract = {}
				if rejected_curation_result \
						and _story_has_pending_fatal_state():
					_pending_follow_up = ""
					_queue.clear()
					_finish_all()
					return
				continue
			_current = _current.duplicate(true)
			_current["choices"] = curation_choices
		var causal_event := _chapter5_causal_event_with_reads(_current)
		if causal_event.is_empty():
			_close_chapter5_causal_invalid_read_surface(event_id)
			_current = {}
			EventManager.current_event = {}
			_pending_restore_context.clear()
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		var finale_event := _chapter5_finale_event_with_reads(causal_event)
		if finale_event.is_empty():
			_close_chapter5_finale_invalid_read_surface(event_id)
			_current = {}
			EventManager.current_event = {}
			_pending_restore_context.clear()
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		var resuming_result: bool = _pending_restore_context.get("phase") == "result" \
			and _pending_restore_context.get("event_id") == event_id
		_current = _spoken_event(finale_event, resuming_result)
		# Every stateful result resume, not only a state-variant migration,
		# must be bound to the exact applied option before any result prose is
		# rendered. A mismatched save is skipped rather than reopened for choice.
		if not _pending_restore_context.is_empty() \
				and str(_pending_restore_context.get("phase", "")) == "result" \
				and str(_pending_restore_context.get("event_id", "")) == event_id \
				and not _restored_result_receipt_matches_event(_current):
			_remove_dialogue_log_current_event_entries(
				_pending_restore_context, event_id)
			_pending_restore_context.clear()
			_current = {}
			EventManager.current_event = {}
			_next_transition_mode = ""
			_next_transition_contract = {}
			if _story_has_pending_fatal_state():
				_pending_follow_up = ""
				_queue.clear()
				_finish_all()
				return
			continue
		# Immediate follow-ups and restored StoryMode queues can outlive the state
		# that made their scene possible. Keep historical read-only replays intact,
		# but never render a live scene that contradicts a monotonic world fact. The
		# sole exception is an already-applied passing terminal result page: it is a
		# read-only receipt of the choice that wrote the monotonic fact.
		if not _read_only_replay \
				and not EventManager._event_passes_hard_state_contracts(_current) \
				and not _restoring_applied_father_passing_terminal_result(
					_current):
			_current = {}
			EventManager.current_event = {}
			_pending_restore_context.clear()
			_next_transition_mode = ""
			_next_transition_contract = {}
			continue
		break
	var restoring_current_event := not _pending_restore_context.is_empty() \
			and str(_pending_restore_context.get("event_id", "")) == event_id
	if event_id == YEAR_THREE.DAEUN_EVENING and not _read_only_replay:
		# Freeze the detail at entry. Saves from before this variant showed the laptop.
		if restoring_current_event:
			_daeun_evening_investment = is_same(_pending_restore_context.get("daeun_evening_investment"), true)
		else:
			_daeun_evening_investment = YEAR_THREE.holds_investment(GameState.portfolio)
	if restoring_current_event and _dialogue_log_event_serial > 0:
		_dialogue_log_next_serial = maxi(
			_dialogue_log_next_serial, _dialogue_log_event_serial)
	else:
		_dialogue_log_next_serial += 1
		_dialogue_log_event_serial = _dialogue_log_next_serial
	_current_transition_mode = _next_transition_mode
	_next_transition_mode = ""
	_current_transition_contract = _next_transition_contract.duplicate(true)
	if not restoring_current_event and _current_transition_contract.get("unclassified", false) \
			and not _event_background_id.is_empty():
		var destination := _opening_background_id()
		if not destination.is_empty() and destination != _event_background_id:
			_current_transition_mode = "explicit_move"
	_next_transition_contract = {}
	var raw_tags: Variant = _current.get("tags", [])
	var is_continuous_fragment := raw_tags is Array \
			and (raw_tags as Array).has("continuous_scene_fragment")
	var delays_first_bill_unlock: bool = event_id \
		== DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID
	if not _read_only_replay and not is_continuous_fragment:
		if MetaProgression.is_gallery_replay_root(event_id):
			if not delays_first_bill_unlock and not _current.has("weekend"):
				# Pair creation owns the only meta write. A valid earlier pair is a
				# write-once no-op; damaged legacy data is repaired only here, at a
				# trusted live encounter before the first rendered paragraph.
				_capture_gallery_replay_pair(event_id)
				GameState.record_run_scene_seen(event_id)
		elif not delays_first_bill_unlock:
			MetaProgression.record_scene_seen(event_id)
			GameState.record_run_scene_seen(event_id)
	EventManager.current_event = _current
	if not _read_only_replay and event_id in [
		DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID,
		DEMO_CORE_LOOP_V2.FIRST_BILL_LEDGER_ID,
	]:
		_capture_first_bill_replay_snapshot()
	# Resuming a saved paragraph/result must not repeat its time jump.
	if not restoring_current_event and not _read_only_replay:
		var titles: Dictionary = TIME_CARDS.data.get(event_id, {})
		var caption := str(titles.get(LocaleManager.language, ""))
		if _is_chapter_card or not caption.is_empty():
			if event_id == PROLOGUE_FLASHFORWARD:
				# The future opens in silence. The hub may already be playing
				# the present-day home and winter street underneath this cover.
				BGMPlayer.clear_ambience_immediate()
				BGMPlayer.enter_ambient_bed(0.0)
			var card := preload("res://scenes/fx/PrologueTimeCard.gd").new()
			_time_card = card
			var line := Label.new()
			line.text = caption
			_register_story_font(line, "font_size", 32)
			_apply_font(line)
			add_child(card)
			card.revealing.connect(_prepare_card_destination, CONNECT_ONE_SHOT)
			card.finished.connect(_finish_card_reveal, CONNECT_ONE_SHOT)
			card.present(line, _living_reduced_motion())
			if caption.is_empty():
				card.finish()
			return
	_render_story_entry()


func _prepare_card_destination() -> void:
	_finish_story_scene_transition()
	_typing = false
	_continue_hint.hide()
	_body_lbl.text = ""
	_render_story_entry()


func _finish_card_reveal() -> void:
	_time_card = null
	if not _is_chapter_card and not _paragraphs.is_empty():
		_start_first_paragraph()


func _render_story_entry() -> void:
	var event_id := str(_current.get("id", ""))
	_render_current()
	if not _pending_restore_context.is_empty():
		var restore_context := _pending_restore_context.duplicate(true)
		_pending_restore_context.clear()
		_apply_story_resume_context(restore_context)
	elif not _first_bill_post_ledger_resume_context.is_empty() \
			and str(_first_bill_post_ledger_resume_context.get(
				"event_id", "")) == event_id:
		var post_ledger_resume := \
			_first_bill_post_ledger_resume_context.duplicate(true)
		_first_bill_post_ledger_resume_context.clear()
		_apply_story_resume_context(post_ledger_resume)

func _resolved_event_portrait_id() -> String:
	var cut: Dictionary = _current.get("portrait_cut", {})
	if not cut.is_empty() and (_showing_choices or _story_source_paragraph_index(_para_index) >= int(cut["source_paragraph"])):
		return str(cut["portrait"])
	var portrait_id := str(_current.get("portrait", ""))
	var known_map: Variant = _current.get("portrait_if_known", null)
	if known_map is Dictionary:
		# First match wins. Compound facts use the same ampersand syntax as CGs.
		for condition_key in known_map.keys():
			if _known_flag_condition_matches(str(condition_key)):
				return str(known_map[condition_key])
	if not _pending_after_result:
		var scene := _dialogue_section()
		var index := _story_source_paragraph_index(_para_index)
		if _showing_choices:
			index = scene.get("lines", []).size() - 1
		return str(scene.get("acting", {}).get(str(index), {}).get("expression", portrait_id))
	return portrait_id

# Count authored paragraphs, never the wrapped pages produced by one locale.
func _result_portrait_has_left(choice: Dictionary) -> bool:
	var exit_source := int(choice.get("result_portrait_exit_paragraph", -1))
	return _pending_after_result and exit_source >= 0 and _story_source_paragraph_index(_para_index) >= exit_source

func _resolved_choice_result_portrait_id(choice: Dictionary) -> String:
	if _result_portrait_has_left(choice):
		return ""
	if str(_current.get("id", "")) == SINCHON_OFFER \
			and str(choice.get("result_background", "")) == SINCHON_OFFER_STATION:
		# Minjun is already walking alone when Jiyeon calls from behind him.
		return ""
	if _story_source_paragraph_index(_para_index) < int(_dialogue_section().get("react_at", 0)):
		return _resolved_event_portrait_id()
	var result_portrait_id := str(choice.get("result_portrait", "")).strip_edges()
	return result_portrait_id if not result_portrait_id.is_empty() \
		else _resolved_event_portrait_id()

func _resolved_story_surface_portrait_id() -> String:
	if _current.has("family_pages"):
		return _current_presentation.get("portrait", "")
	if _current.has("autumn_pages"):
		return str(_current_presentation.get("autumn_portrait",""))
	if _current.has("trip_replies"):
		return str(_current_presentation.get("trip_portrait", ""))
	if _current.get("id") == YEAR_FOUR.FATHER_FINAL_PRESENT and _pending_after_result and _pending_result_choice_index == 0:
		return ""
	if _full_w19_reunion and _event_background_id.is_empty():
		return ""
	if _is_w53_network_scene() and _is_w53_invitation(_story_source_paragraph_index(_para_index)):
		return ""
	if _is_w57_medication_scene() and _pending_after_result and _pending_result_choice_index == 2:
		if _event_background_id == W57_CHANGWON_GATE:
			return "father_normal"
		if _event_background_id == W57_MEDICATION_TABLE:
			return ""
	if _pending_after_result and str(_current.get("id", "")) == W82_HYUNSU_BUS:
		return "hyunsu" if _event_background_id == W82_TERMINAL or _w82_bus_phone_replies() else ""
	if _w205_minseo_hung_up(_story_source_paragraph_index(_para_index)) or _is_w132_stair_result():
		return ""
	if str(_current.get("id", "")) == W177_SELF_REVIEW and _event_background_id == W177_WITHDRAWAL_CORRIDOR:
		return ""
	if _is_w181_intake_result() and _event_background_id == W164_NIGHT_INTAKE:
		return ""
	if _event_background_id == W188_NIGHT_KTX:
		return ""
	if _event_background_id == W192_DOOR_INSIDE:
		return ""
	if _is_w96_station_result() or _is_m27_pitch_home_result():
		return ""
	if str(_current.get("id", "")) == W117_JAEHYUK_COUNTER and _event_background_id != "meeting":
		return ""
	if _pending_after_result and str(_current.get("id", "")) == W108_HYUNSU_WARNING:
		match str(_current_presentation.get("remote_actor", "")):
			"jaehyuk": return "jaehyuk_charisma"
			"hyunsu": return _resolved_event_portrait_id()
			_: return ""
	if _is_first_ktx_choice() and _pending_after_result and _first_ktx_stage(_para_index) > 0:
		return ""
	if str(_current.get("id", "")) == M23_PARENTS and _event_background_id == M23_FOOD_BAG:
		return ""
	if _pending_after_result and _pending_result_choice_index >= 0:
		var choices: Array = _current.get("choices", [])
		if _pending_result_choice_index < choices.size() \
				and choices[_pending_result_choice_index] is Dictionary:
			return _resolved_choice_result_portrait_id(
				choices[_pending_result_choice_index] as Dictionary)
	if not _event_portrait_revealed and (_event_portrait_reveal_paragraph > 0 \
			or str(_current.get("id", "")) == SINCHON_OFFER):
		return ""
	return _resolved_event_portrait_id()

func _uses_goshiwon_art() -> bool:
	return _resolve_story_background_id(CURRENT_HOUSING_ID) == "goshiwon_room"

func _resolved_event_cg_id() -> String:
	if _current.get("id") == preload("res://systems/DaeunStore.gd").OPENING and int(_current.get("cg_reveal_paragraph", 0)) > 0:
		return ""
	var cg_id := str(_current.get("cg", ""))
	# The two-shot includes the gosiwon bed, desk and high window. At a
	# later address use Jiyeon's indoor portrait over the actual room.
	# Resolve through the same frozen address as the door scene on replay.
	if cg_id == "cg_romance_narrow_room_jiyeon" \
			and not _uses_goshiwon_art():
		return ""
	var known_map: Variant = _current.get("cg_if_known", null)
	if known_map is Dictionary:
		# Use the same first-known ordering as description and portrait variants.
		# Ampersand joins route facts that must all be true. Compound entries must
		# remain before their simpler fallbacks in authored JSON order.
		for condition_key in known_map.keys():
			if _known_flag_condition_matches(str(condition_key)):
				return str(known_map[condition_key])
	return cg_id

func _known_flag_condition_matches(condition_key: String) -> bool:
	if _read_only_replay:
		return _gallery_selector_matches(
			str(_current.get("id", "")), condition_key)
	if _current.get("id") in PORTFOLIO_HABITS and condition_key in FULL_STORY_FLOW.TRADING_SESSION.SELECTORS:
		return condition_key == _previous_portfolio_selector()
	if _current.get("id") == "habit_casino_trip" and condition_key in SHUTTLE_SELECTORS:
		return condition_key == _last_shuttle_selector()
	return _live_known_flag_condition_matches(condition_key)

const PORTFOLIO_HABITS := ["habit_portfolio_check", FULL_STORY_FLOW.TRADING_SESSION.REGULAR]

func _previous_portfolio_selector() -> String:
	if not FULL_STORY_FLOW.is_full_run():
		return ""
	return FULL_STORY_FLOW.TRADING_SESSION.previous_selector(
		FULL_STORY_FLOW.snapshot().get("activity_receipts", {}), GameState.turn)

const SHUTTLE_SELECTORS := ["shuttle_last_entered", "shuttle_last_waited"]

# Both shuttle introductions read the previous completed choice. A visit count
# includes no information about waiting outside, and this week's choice may
# already be in the log when a player reloads the result page.
func _last_shuttle_selector() -> String:
	var last_turn := 0
	var selector := ""
	for entry in GameState.event_log:
		if not entry is Dictionary or entry.get("event_id") != "habit_casino_trip":
			continue
		var week: Variant = entry.get("turn")
		if not (week is int or week is float) or week <= 0 or week != int(week):
			return ""
		if week >= GameState.turn or week < last_turn:
			continue
		if week == last_turn:
			selector = ""
			continue
		last_turn = int(week)
		match entry.get("choice_index"):
			0, 0.0: selector = "shuttle_last_entered"
			1, 1.0: selector = "shuttle_last_waited"
			_: selector = ""
	# Normal saves retain only the last 100 log rows. An older shuttle choice
	# can still be proved by the full run's permanent applied-choice receipt.
	if last_turn == 0 and GameState.event_log.size() >= FULL_STORY_FLOW.SAVED_EVENT_LOG_LIMIT:
		var flow: Variant = GameState.flags.get(FULL_STORY_FLOW.STATE_KEY)
		if not flow is Dictionary or not flow.get("read_receipts") is Dictionary:
			return ""
		for week in range(GameState.turn - 1, 0, -1):
			if not flow.read_receipts.has(str(week)):
				continue
			if not flow.read_receipts[str(week)] is Array:
				return ""
			var read := FULL_STORY_FLOW._read_record(flow, week, "habit_casino_trip")
			if not read.is_empty():
				for choice in [0, 1]:
					if FULL_STORY_FLOW._source_read_valid(flow, week, "habit_casino_trip", choice):
						return SHUTTLE_SELECTORS[choice]
				return ""
	return selector

func _live_known_flag_condition_matches(condition_key: String) -> bool:
	# A gallery snapshot records the selector before any later bets.
	if condition_key == "gamble_race_only":
		return preload("res://systems/GambleSettlement.gd").race_only(GameState.flags)
	for raw_flag_id in condition_key.split("&", false):
		var flag_id := str(raw_flag_id).strip_edges()
		if flag_id.is_empty() or not GameState.flags.get(flag_id, false):
			return false
	return true

func _story_memory_condition_matches(condition_key: String) -> bool:
	if _read_only_replay:
		if _first_bill_replay_event_active():
			return _first_bill_replay_memory_condition_matches(condition_key)
		return _gallery_selector_matches(
			str(_current.get("id", "")), condition_key)
	return _live_story_memory_condition_matches(condition_key)

func _first_bill_replay_memory_condition_matches(
		condition_key: String) -> bool:
	for raw_condition in condition_key.split("&", false):
		var condition := str(raw_condition).strip_edges()
		if condition.begins_with("relationship_memory:"):
			var receipt_id := condition.trim_prefix("relationship_memory:")
			var separator := receipt_id.find(":")
			if separator <= 0 or separator >= receipt_id.length() - 1:
				return false
			var character_id := receipt_id.substr(0, separator).strip_edges()
			var memory_id := receipt_id.substr(separator + 1).strip_edges()
			if character_id.is_empty() or memory_id.is_empty() \
					or not DEMO_CORE_LOOP_V2 \
						.first_bill_replay_has_relationship_memory(
							_first_bill_replay_snapshot,
							character_id, memory_id):
				return false
		elif condition in [
			"m3_ledger_reasons_named", "m3_ledger_totals_only",
		]:
			if not DEMO_CORE_LOOP_V2.first_bill_replay_has_m3_ledger_memory(
					_first_bill_replay_snapshot, condition):
				return false
		else:
			# Specialized schema 1 intentionally has no generic live-flag escape
			# hatch. A newly authored selector needs an explicit frozen producer.
			return false
	return true

func _gallery_selector_matches(event_id: String, selector_id: String) -> bool:
	if _gallery_replay_snapshot.is_empty() \
			or event_id.is_empty() or selector_id.strip_edges().is_empty():
		return false
	var raw_by_event: Variant = _gallery_replay_snapshot.get(
		"selector_matches", {})
	if not raw_by_event is Dictionary:
		return false
	var raw_matches: Variant = (raw_by_event as Dictionary).get(event_id, [])
	return raw_matches is Array \
		and (raw_matches as Array).has(selector_id.strip_edges())

# A stale romance-start flag survives a breakup. The current cast stages come
# from actual relationship choices. Old conflicting saves keep the solo scene.
func _gambling_mirror_partner() -> String:
	var partner := ""
	for id: String in ["daeun", "jiyeon"]:
		var person: Variant = GameState.cast.get(id, {})
		if not person is Dictionary:
			return ""
		var stages := ["lover", "together"] if id == "daeun" else ["lover", "honest_together"]
		if person.get("stage", "unknown") not in stages:
			continue
		var exits: Array = GameState.DAEUN_CHOICE_SEPARATION_FLAGS if id == "daeun" else [
			"jiyeon_left", "jiyeon_beautifully_apart", "jiyeon_respectfully_distanced"]
		var separated := false
		for flag_id: String in exits:
			var value: Variant = GameState.flags.get(flag_id, false)
			if not value is bool:
				return ""
			if value:
				separated = true
		if separated or preload("res://systems/StoryVisits.gd").channel(id,GameState.turn)!="local":
			continue
		if not partner.is_empty():
			return ""
		partner = id
	return partner

func _live_story_memory_condition_matches(condition_key: String) -> bool:
	for raw_condition in condition_key.split("&", false):
		var condition := str(raw_condition).strip_edges()
		if condition.begins_with("relationship_memory:"):
			var receipt_id := condition.trim_prefix(
				"relationship_memory:")
			var separator := receipt_id.find(":")
			if separator <= 0 or separator >= receipt_id.length() - 1:
				return false
			var character_id := receipt_id.substr(0, separator).strip_edges()
			var memory_id := receipt_id.substr(separator + 1).strip_edges()
			if character_id.is_empty() or memory_id.is_empty() \
					or not DEMO_CORE_LOOP_V2.has_relationship_memory(
						character_id, memory_id):
				return false
		elif condition.begins_with("gambling_partner:"):
			var id := condition.trim_prefix("gambling_partner:")
			if id not in ["daeun", "jiyeon"] or id != _gambling_mirror_partner():
				return false
		elif condition.begins_with("future_story_source:"):
			var source_key := condition.trim_prefix(
				"future_story_source:")
			var separator := source_key.find(":")
			if separator <= 0 \
					or separator >= source_key.length() - 1:
				return false
			var receipt_id := source_key.substr(
				0, separator).strip_edges()
			var source_id := source_key.substr(
				separator + 1).strip_edges()
			if receipt_id.is_empty() or source_id.is_empty() \
					or not DEMO_CORE_LOOP_V2.future_story_source_matches(
						receipt_id, source_id):
				return false
		elif condition.begins_with("obligation_receipt:"):
			var receipt_key := condition.trim_prefix(
				"obligation_receipt:")
			var parts := receipt_key.split(":", false)
			if parts.size() != 3:
				return false
			var bundle_id := str(parts[0]).strip_edges()
			var disposition := str(parts[1]).strip_edges()
			var obligation_id := str(parts[2]).strip_edges()
			if bundle_id.is_empty() or obligation_id.is_empty() \
					or not DEMO_CORE_LOOP_V2.obligation_receipt_matches(
						bundle_id, obligation_id, disposition):
				return false
		elif condition.begins_with("activity_task_outcome:"):
			var outcome_key := condition.trim_prefix(
				"activity_task_outcome:")
			var parts := outcome_key.split(":", false)
			if parts.size() != 2:
				return false
			var bundle_id := str(parts[0]).strip_edges()
			var outcome_id := str(parts[1]).strip_edges()
			if bundle_id.is_empty() or outcome_id.is_empty() \
					or DEMO_CORE_LOOP_V2.activity_task_receipt_outcome_id(
						bundle_id) != outcome_id:
				return false
		elif condition.is_empty() \
				or not GameState.flags.get(condition, false):
			return false
	return true

func _obligation_condition_disposition(condition_key: String) -> String:
	for raw_condition in condition_key.split("&", false):
		var condition := str(raw_condition).strip_edges()
		if not condition.begins_with("obligation_receipt:"):
			continue
		var parts := condition.trim_prefix(
			"obligation_receipt:").split(":", false)
		if parts.size() == 3:
			var disposition := str(parts[1]).strip_edges().to_lower()
			if disposition in ["selected", "deferred"]:
				return disposition
	return ""

func _route_reading(event: Dictionary) -> String:
	var id := str(event.get("id", ""))
	if event.has("description_orthodox") and (
			_gallery_selector_matches(id, "description_orthodox")
			if _read_only_replay else int(GameState.route_orthodox) > int(GameState.route_unorthodox) + 15):
		return "orthodox"
	if event.has("description_unorthodox") and (
			_gallery_selector_matches(id, "description_unorthodox")
			if _read_only_replay else int(GameState.route_unorthodox) > int(GameState.route_orthodox) + 15):
		return "unorthodox"
	return ""


func _description_slot(event: Dictionary) -> int:
	var cycle: Variant = event.get("description_cycle")
	if not cycle is Array or cycle.is_empty():
		return 0
	if _read_only_replay:
		for index in cycle.size():
			if _gallery_selector_matches(str(event.get("id", "")), "description_cycle_%d" % (index + 1)):
				return index + 1
		return 0
	return HABITS.description_slot(event, GameState.story_facts, GameState.event_log, GameState.turn)


func _resolved_story_description(event: Dictionary) -> String:
	if event.has("family_pages"):
		return _fmt(event.description)
	var desc_raw: String = str(event.get("description", ""))
	var event_id := str(event.get("id", ""))
	if not _read_only_replay:
		desc_raw = YEAR_ONE_CONTINUITY.opening_page(event_id, desc_raw)
		if event_id == YEAR_ONE_CONTINUITY.DAEUN_REGULAR and not YEAR_ONE_CONTINUITY.has_first_name():
			var paragraphs := desc_raw.split("\n\n")
			paragraphs[1] = YEAR_ONE_CONTINUITY.line("errand_intro")
			desc_raw = "\n\n".join(paragraphs)
		if event_id == YEAR_ONE_CONTINUITY.FRIDAY:
			if YEAR_ONE_CONTINUITY.passed(YEAR_ONE_CONTINUITY.FRIDAY):
				return _fmt(YEAR_ONE_CONTINUITY.line("rescheduled"))
			if YEAR_ONE_CONTINUITY.dinner_booked():
				return _fmt(YEAR_ONE_CONTINUITY.line("dinner"))
	var know_variant := ""
	var know_map = event.get("description_if_known", null)
	if know_map is Dictionary:
		for condition_key in know_map.keys():
			if not _read_only_replay and not _live_description_selector_allowed(event_id, str(condition_key)):
				continue
			if _known_flag_condition_matches(str(condition_key)):
				know_variant = str(know_map[condition_key])
				break
		if event_id == YEAR_ONE_CONTINUITY.DAEUN and not _read_only_replay and YEAR_ONE_CONTINUITY.shop_visit().get("exchanged_names", false):
			know_variant = str(know_map.get("daeun_first_kind", know_variant))
		if event_id in [W157_REVIEW, W157_WARD]:
			var recorded := ""
			if _read_only_replay:
				var candidates := [W157_REVIEW_STORE, W157_REVIEW_CLINIC] if event_id == W157_REVIEW else ["daeun_divorced", "daeun_romance_started"]
				for key in candidates:
					if _gallery_selector_matches(event_id, key):
						recorded = key
						break
			else:
				recorded = _w157_recorded_selector(event_id)
			if not recorded.is_empty():
				know_variant = str(know_map.get(recorded, ""))
			elif event_id == W157_REVIEW:
				var pair := "arc_y4_three_promises_missed_father&arc_y4_three_promises_missed_person"
				know_variant = str(know_map.get(pair, "")) if _known_flag_condition_matches(pair) else ""
		# A legacy interrupted queue may carry the report without the café
		# receipt. Show the public listing, not a conversation we cannot attest.
		if know_variant.is_empty() and event_id == W133_LISTING and _w133_listing_is_public(event):
			know_variant = str(know_map.get("sangchul_cut_ties", ""))
	if know_variant.is_empty():
		var held_map = event.get("description_if_held", null)
		if held_map is Dictionary:
			for item_id in held_map.keys():
				var held := _gallery_selector_matches(
					event_id, str(item_id)) if _read_only_replay \
					else GameState.has_item(str(item_id))
				if held:
					know_variant = str(held_map[item_id])
					break
	var reading := _route_reading(event)
	if not know_variant.is_empty():
		desc_raw = know_variant
	elif event.get("description_cycle") is Array:
		var slot := _description_slot(event)
		if slot > 0:
			var variant: Variant = event.description_cycle[slot - 1]
			if variant is String and not variant.strip_edges().is_empty():
				desc_raw = variant
	elif event.has("description_if_moral"):
		desc_raw = _moral_perception_text(event.get("description_if_moral", {}), desc_raw)
	elif event.has("description_low_mental") and (
			_gallery_selector_matches(event_id, "description_low_mental")
			if _read_only_replay else int(GameState.mental) <= 20):
		desc_raw = str(event["description_low_mental"])
	elif event.has("description_long_gosiwon") and (
			_gallery_selector_matches(event_id, "description_long_gosiwon")
			if _read_only_replay else str(GameState.housing) == "gosiwon" \
				and int(GameState.housing_months.get("gosiwon", 0)) >= 6):
		desc_raw = str(event["description_long_gosiwon"])
	elif not reading.is_empty():
		desc_raw = str(event["description_" + reading])
	# Personalize the selected reading, including a player who has already traded.
	if not _read_only_replay:
		desc_raw = YEAR_ONE_CONTINUITY.first_broker_conversation(event_id, desc_raw)
	if event_id == YEAR_THREE.DAEUN_EVENING and _daeun_evening_investment and not _read_only_replay:
		desc_raw = YEAR_THREE.evening_investment_line(desc_raw)
	if event_id in YEAR_THREE.FOOD_MEMORIES:
		var home := "" if _read_only_replay else YEAR_THREE.food_visit_home()
		desc_raw = YEAR_THREE.family_table_memory(event_id, desc_raw, home)
	var memory_map = event.get("description_memory_if_known", null)
	if memory_map is Dictionary:
		var ordinary_memory_added := false
		var obligation_dispositions_added: Dictionary = {}
		for condition_key in memory_map.keys():
			if _story_memory_condition_matches(str(condition_key)):
				var memory_text := str(memory_map[condition_key]).strip_edges()
				if memory_text.is_empty():
					continue
				var disposition := _obligation_condition_disposition(
					str(condition_key))
				if disposition.is_empty():
					if ordinary_memory_added:
						continue
					ordinary_memory_added = true
				elif obligation_dispositions_added.has(disposition):
					continue
				else:
					obligation_dispositions_added[disposition] = true
				desc_raw += "\n\n[color=#9aa4b2][i]%s[/i][/color]\n%s" % [
					_tr("지난 선택", "An earlier choice"), memory_text]
	if not _read_only_replay:
		desc_raw = preload("res://systems/YearOneReadings.gd").with_departure(event_id, desc_raw)
	if not _read_only_replay and FULL_STORY_FLOW.is_full_run():
		if event_id == YEAR_ONE_CONTINUITY.CASH_CHECK_LOW and GameState.get_arrears() > 0:
			var blocks := desc_raw.split("\n\n")
			for index in blocks.size():
				if blocks[index].contains("{money}"):
					blocks[index] = YEAR_ONE_CONTINUITY.line("spend_arrears") % [LocaleManager.format_whole_won(0), LocaleManager.format_whole_won(roundi(GameState.get_arrears()))]
					break
			desc_raw = "\n\n".join(blocks)
		if event_id in FIRST_YEAR_CLOSE_LIGHTS_OUT_EVENTS:
			desc_raw = desc_raw.replace("{assets}", YEAR_ONE_CONTINUITY.line("before_closing") % "{assets}")
		desc_raw = DECISION_PHONE.scene_opening(event_id, desc_raw)
		desc_raw = YEAR_FIVE.description(event_id, desc_raw)
		if event_id == YEAR_ONE_CONTINUITY.WORK_DOOR:
			desc_raw = YEAR_ONE_CONTINUITY.work_opening()
		if event_id == FULL_STORY_FLOW.TRADING_SESSION.REGULAR:
			# A live quote supplements the prose, including a prior sale memory.
			desc_raw += "\n\n" + FULL_STORY_FLOW.TRADING_SESSION.regular_opening()
		if event_id == LATER_OUTINGS.Y5.GUKBAP and LATER_OUTINGS.Y5.booked("soup"):
			var second := desc_raw.find("\n\n")
			if second >= 0:
				desc_raw = LATER_OUTINGS.line("soup_table") + desc_raw.substr(second)
		if event_id == YEAR_FOUR.CONTRACT and LATER_OUTINGS.stage("copy") == 3:
			desc_raw += "\n\n" + LATER_OUTINGS.line("copy_compare")
		if event_id == YEAR_ONE_CONTINUITY.DOCK_CLUE_EVENT:
			desc_raw += "\n\n" + YEAR_ONE_CONTINUITY.outing_line("dock_clue")
		if event_id == YEAR_FIVE.FATHER_CALL and not EventManager.father_death_is_monotonic():
			if GameState.flags.get("father_crisis_contact_present", false):
				desc_raw += "\n\n" + YEAR_FIVE.line("visited")
			elif GameState.flags.get("father_crisis_contact_missed", false):
				desc_raw += "\n\n" + YEAR_FIVE.line("deferred")
		desc_raw = YEAR_FOUR.opening(event, desc_raw)
		desc_raw = YEAR_ONE_CONTINUITY.with_busan_memory(event_id, desc_raw)
		# Repeated visits already have an authored opening. Generic return
		# lines used to replace the first paragraph, sometimes the whole card.
		var rotating: bool = event.get("description_cycle") is Array
		if not rotating:
			desc_raw = YEAR_ONE_CONTINUITY.with_last_weeks_visit(event_id, desc_raw, GameState.turn, GameState.event_log)
		desc_raw = YEAR_ONE_CONTINUITY.with_store_greeting(event_id, desc_raw)
		if GameState.get_run_year_index() == 2 and not (rotating and event_id in HABITS.RACE_EVENTS):
			desc_raw = YEAR_TWO.opening(event_id, desc_raw)
		elif GameState.get_run_year_index() == 3:
			desc_raw = YEAR_THREE.opening(event_id, desc_raw)
		desc_raw = preload("res://systems/CareerLife.gd").year_memory(event_id, desc_raw)
		if event_id in HABITS.RACE_EVENTS:
			var history := HABITS.race_history(GameState.flags, GameState.turn, GameState.event_log)
			if history.last == "bet" and history.has("net"):
				var ticket := YEAR_ONE_CONTINUITY.line("race_ticket").format({"net": LocaleManager.format_whole_won(int(history.net), true)})
				desc_raw = desc_raw + "\n\n" + ticket if rotating else ticket
			elif history.last != "" and not rotating:
				desc_raw = YEAR_ONE_CONTINUITY.line("race_return_" + str(history.last))
	if not _read_only_replay and FULL_STORY_FLOW.is_full_run():
		desc_raw = RECRUIT.prose(event_id, desc_raw, false)
	if event_id == M23_MOTHER_CALL:
		desc_raw = _mother_call_greeting(desc_raw)
	var desc := _fmt(_full_story_meeting_description(event_id, desc_raw))
	# The schema does not store a current-run action echo. Gallery roots are
	# authored without one, so a later run must not invent a new preface.
	var causal_frame := "" if _read_only_replay \
		else EventManager.causal_frame_for(event)
	if not causal_frame.is_empty():
		desc = "[color=#9aa4b2][i]%s[/i][/color]\n%s" % [_fmt(causal_frame), desc]
	return desc

# Only Mom's standalone greeting in the hospital call uses a literal given
# name. Work on the template so a replay uses its own name and custom input
# is substituted exactly once, even when it contains braces.
func _mother_call_greeting(prose: String) -> String:
	var blocks := prose.split("\n\n")
	if blocks.size() < 2:
		return prose
	var reference := LocaleManager.localize_story_player_name(LocaleManager.DEFAULT_NAME_KO)
	var name := LocaleManager.localize_story_player_name(_story_player_display_name())
	if name.is_empty() or name == reference:
		return prose
	reference += LocaleManager.story_vocative_suffix(reference)
	var suffix := LocaleManager.story_vocative_suffix(name)
	if blocks[1].strip_edges() in ['"%s."' % reference, "「%s」" % reference,
			"“%s。”" % reference, "「%s。」" % reference]:
		blocks[1] = blocks[1].replace(reference, "{name}" + suffix)
	return "\n\n".join(blocks)


func _full_story_meeting_description(event_id: String, description: String) -> String:
	# The 24-week prototype keeps its dated source. The year-one demo shares
	# the full director, so neither flexible meeting can promise a month or season.
	if event_id not in ["arc_sangchul_01_meet", M03_JIYEON_CRASH] or _read_only_replay \
			or _is_public_story_demo() or GameState.story_return_scene == STORY_DEMO_RETURN_SCENE \
			or not FULL_STORY_FLOW.is_full_run() or not FULL_STORY_FLOW.valid_session():
		return description
	if event_id == M03_JIYEON_CRASH:
		var phrases := {
			"ko": [["봄비가 내리는", "비가 내리는"]],
			"en": [["in spring rain", "in the rain"], ["rainy spring evening", "rainy evening"]],
			"ja": [["春の雨が降る", "雨が降る"]],
			"zh-CN": [["春雨中的", "雨中的"]],
			"zh-TW": [["春雨落下的", "下著雨的"]],
		}
		for phrase: Array in phrases.get(LocaleManager.language, []):
			description = description.replace(phrase[0], phrase[1])
		return description
	# Keep both openings for a saved April introduction shown in another month.
	if LocaleManager.language == "en" and description.begins_with("April, an "):
		return "An " + description.trim_prefix("April, an ")
	if LocaleManager.language == "zh-CN" and description.begins_with("4月，"):
		return description.trim_prefix("4月，")
	var prefixes := {
		"ko": ["4월, ", ""],
		"en": ["In April, just", "Just"],
		"ja": ["4月、", ""],
		"zh-CN": ["四月，", ""],
		"zh-TW": ["4月，", ""],
	}
	var repair: Array = prefixes.get(LocaleManager.language, [])
	if repair.size() != 2 or not description.begins_with(str(repair[0])):
		return description
	return str(repair[1]) + description.substr(str(repair[0]).length())

func _current_story_phase_text() -> String:
	if _pending_after_result and _pending_result_choice_index >= 0:
		var choices: Array = _current.get("choices", [])
		if _pending_result_choice_index < choices.size():
			return _fmt(str((choices[_pending_result_choice_index] as Dictionary).get(
				"result_text", "")))
	return _resolved_story_description(_current)

func _story_page_data(text: String, acting := {}, first_cut := "") -> Dictionary:
	var cut_page := -1
	var pages: Array = []
	var source_indices: Array = []
	var exchanges := {}
	var source_index := 0
	for para in text.split("\n\n"):
		var paragraph := str(para).strip_edges()
		var turns: Array = acting.get(str(source_index), {}).get("turns", [])
		var parts := StoryEnsemble.parts(paragraph, turns)
		var cut := paragraph.find(first_cut) if source_index == 0 and not first_cut.is_empty() else -1
		if cut > 0 and paragraph.count(first_cut) == 1:
			parts = [paragraph.left(cut).strip_edges(), paragraph.substr(cut)]
		for i in parts.size():
			if i == 1 and cut > 0:
				cut_page = pages.size()
			for page in _paginate_story_paragraph(parts[i]):
				if parts.size() > 1 and not turns.is_empty():
					exchanges[pages.size()] = {"turn": i, "voice": turns[i]}
				pages.append(str(page))
				source_indices.append(source_index)
		source_index += 1
	if pages.is_empty():
		pages = [""]
		source_indices = [0]
	return {"pages": pages, "source_indices": source_indices, "exchanges": exchanges,
		"result_location_cut_page": cut_page}


func _exchange_index(page: int) -> int:
	return int(_exchanges.get(page, {}).get("turn", -1))


# Text length changes dramatically between locales. Stay on the same reply
# and preserve its revealed fraction even if the text wraps differently.
func _exchange_pages(source: int, turn: int) -> Vector2i:
	var bounds := Vector2i(-1, -1)
	if turn < 0:
		return bounds
	for i in _paragraphs.size():
		if _exchange_index(i) == turn and _story_source_paragraph_index(i) == source:
			if bounds.x < 0:
				bounds.x = i
			bounds.y = i
	return bounds


func _exchange_progress(bounds: Vector2i) -> Vector2:
	if bounds.x < 0:
		return Vector2.ZERO
	return Vector2(_story_source_page_progress(bounds.x, 0.0), _story_source_page_progress(bounds.y, 1.0))


func _apply_story_page_data(page_data: Dictionary) -> void:
	_visit_score = page_data.get("visit_score", {})
	_exchanges = page_data.get("exchanges", {})
	_thought_source = int(page_data.get("thought_source", -1))
	_result_location_cut_page = int(page_data.get("result_location_cut_page", -1))
	_first_ktx_cut_pages = (page_data.get("first_ktx_cut_pages", []) as Array).duplicate()
	_paragraphs = (page_data.get("pages", [""]) as Array).duplicate()
	_paragraph_source_indices = (
		page_data.get("source_indices", [0]) as Array).duplicate()
	if _paragraphs.is_empty():
		_paragraphs = [""]
	if _paragraph_source_indices.size() != _paragraphs.size():
		_paragraph_source_indices.clear()
		for index in range(_paragraphs.size()):
			_paragraph_source_indices.append(index)

func _paginate_story_paragraph(paragraph: String) -> Array:
	var pages: Array = []
	var remaining := paragraph.strip_edges()
	while not remaining.is_empty():
		if _story_page_fits(remaining):
			pages.append(remaining)
			break
		var low := 1
		var high := remaining.length()
		var best := 1
		while low <= high:
			var midpoint := int((low + high) / 2)
			if _story_page_fits(remaining.substr(0, midpoint)):
				best = midpoint
				low = midpoint + 1
			else:
				high = midpoint - 1
		var split_at := _story_safe_page_break(remaining, best)
		var page := remaining.substr(0, split_at).strip_edges()
		if page.is_empty():
			split_at = maxi(1, best)
			page = remaining.substr(0, split_at).strip_edges()
		pages.append(page)
		remaining = remaining.substr(split_at).strip_edges()
	return pages if not pages.is_empty() else [paragraph]

func _story_page_fits(text: String) -> bool:
	if _font == null:
		return text.count("\n") < 5
	var viewport_width := get_viewport_rect().size.x
	var body_width := maxf(420.0, viewport_width - 172.0)
	var body_height := 132.0 + (22.0 if _story_text_size == "large" else 0.0)
	if _uses_dialogue_band() or _shared_table_layout():
		body_width = maxf(1.0, viewport_width + _body_lbl.offset_right - _body_lbl.offset_left)
		body_height = -_text_panel.offset_top + _body_lbl.offset_bottom - _body_lbl.offset_top
	var measured := _font.get_multiline_string_size(
		_story_visible_text(text), HORIZONTAL_ALIGNMENT_LEFT, body_width,
		_story_font_size(20))
	return measured.y <= body_height - 8.0

func _story_visible_text(text: String) -> String:
	return _dialogue_log_plain_text(text)

func _story_bbcode_tag_name(raw_tag: String) -> String:
	var tag_name := raw_tag.strip_edges()
	if tag_name.begins_with("/"):
		tag_name = tag_name.substr(1).strip_edges()
	var equals_index := tag_name.find("=")
	var space_index := tag_name.find(" ")
	var separator_index := equals_index
	if separator_index < 0 or (
			space_index >= 0 and space_index < separator_index):
		separator_index = space_index
	if separator_index >= 0:
		tag_name = tag_name.substr(0, separator_index)
	tag_name = tag_name.to_lower()
	return tag_name if tag_name in STORY_BBCODE_TAGS else ""

func _dialogue_log_plain_text(text: String) -> String:
	# Story prose intentionally uses square brackets for notices, headlines and
	# app copy. Strip only BBCode tags that RichTextLabel actually interprets;
	# treating every [...] token as markup erases authored lines such as
	# "[입금] 급여" from both pagination measurements and Dialogue History.
	var visible := ""
	var index := 0
	while index < text.length():
		if text.substr(index, 1) == "[":
			var close_index := text.find("]", index + 1)
			if close_index >= 0:
				var raw_tag := text.substr(
					index + 1, close_index - index - 1).strip_edges()
				var tag_name := _story_bbcode_tag_name(raw_tag)
				if not tag_name.is_empty():
					if tag_name == "lb":
						visible += "["
					elif tag_name == "rb":
						visible += "]"
					elif tag_name == "br" and not raw_tag.begins_with("/"):
						visible += "\n"
					index = close_index + 1
					continue
		visible += text.substr(index, 1)
		index += 1
	return visible

func _restore_dialogue_log_state(context: Dictionary) -> void:
	_dialogue_log_entries.clear()
	_dialogue_log_truncated = false
	_dialogue_log_resume_history_unavailable = false
	_dialogue_log_event_serial = 0
	_dialogue_log_next_serial = 0
	var raw_log: Variant = context.get("dialogue_log", {})
	if not raw_log is Dictionary:
		_dialogue_log_resume_history_unavailable = true
		return
	var saved_log := raw_log as Dictionary
	if int(saved_log.get("schema", 0)) != DIALOGUE_LOG_SCHEMA:
		_dialogue_log_resume_history_unavailable = true
		return
	var raw_entries: Variant = saved_log.get("entries", [])
	if raw_entries is Array:
		for raw_entry in raw_entries:
			if not raw_entry is Dictionary:
				continue
			var normalized := _normalized_dialogue_log_entry(raw_entry as Dictionary)
			if normalized.is_empty():
				continue
			_dialogue_log_entries.append(normalized)
			if _dialogue_log_entries.size() > DIALOGUE_LOG_MAX_ENTRIES:
				_dialogue_log_entries.pop_front()
				_dialogue_log_truncated = true
	_dialogue_log_truncated = _dialogue_log_truncated \
			or bool(saved_log.get("truncated", false))
	_dialogue_log_resume_history_unavailable = bool(
		saved_log.get("resume_history_unavailable", false))
	_dialogue_log_event_serial = maxi(0, int(saved_log.get("event_serial", 0)))
	_dialogue_log_next_serial = maxi(
		_dialogue_log_event_serial, int(saved_log.get("next_serial", 0)))
	for entry in _dialogue_log_entries:
		_dialogue_log_next_serial = maxi(
			_dialogue_log_next_serial, int((entry as Dictionary).get("event_serial", 0)))

func _remove_dialogue_log_current_event_entries(
		context: Dictionary, previous_event_id: String) -> int:
	var raw_saved_log: Variant = context.get("dialogue_log", {})
	if not raw_saved_log is Dictionary:
		return 0
	var saved_log := raw_saved_log as Dictionary
	var current_serial := int(saved_log.get(
		"event_serial", _dialogue_log_event_serial))
	var retained_entries: Array = []
	for raw_entry in _dialogue_log_entries:
		if not raw_entry is Dictionary:
			continue
		var entry := raw_entry as Dictionary
		var belongs_to_current_serial := (
			int(entry.get("event_serial", 0)) == current_serial
			if current_serial > 0 else
			str(entry.get("event_id", "")) == previous_event_id)
		if not belongs_to_current_serial:
			retained_entries.append(entry.duplicate(true))
	_dialogue_log_entries = retained_entries
	var migrated_log := saved_log.duplicate(true)
	migrated_log["entries"] = _dialogue_log_entries.duplicate(true)
	context["dialogue_log"] = migrated_log
	return current_serial

func _migrate_dialogue_log_current_event_variant(
		context: Dictionary, previous_event_id: String,
		replacement_event_id: String, selected_choice_index: int,
		replacement_choice: Dictionary) -> void:
	var current_serial := _remove_dialogue_log_current_event_entries(
		context, previous_event_id)
	if current_serial <= 0:
		return
	var replacement_title := _dialogue_log_plain_text(
		_fmt(str(_current.get("title", ""))))
	var description_page_data := _story_page_data(
		_resolved_story_description(_current))
	var description_pages: Array = description_page_data.get("pages", [])
	var description_source_indices: Array = description_page_data.get(
		"source_indices", [])
	var source_texts: Dictionary = {}
	var source_last_pages: Dictionary = {}
	var source_order: Array[int] = []
	for page_index in range(mini(
			description_pages.size(), description_source_indices.size())):
		var source_index := int(description_source_indices[page_index])
		if not source_texts.has(source_index):
			source_order.append(source_index)
		var visible_text := _dialogue_log_plain_text(
			str(description_pages[page_index])).strip_edges()
		if not visible_text.is_empty():
			var accumulated_text := str(source_texts.get(source_index, ""))
			source_texts[source_index] = (
				visible_text if accumulated_text.is_empty() else
				"%s %s" % [accumulated_text, visible_text])
		source_last_pages[source_index] = page_index
	for source_index in source_order:
		var source_text := str(source_texts.get(source_index, ""))
		if source_text.is_empty():
			continue
		_append_dialogue_log_entry({
			"event_serial": current_serial,
			"event_id": replacement_event_id,
			"kind": "prose",
			"choice_index": -1,
			"source_paragraph_index": source_index,
			"page_index": int(source_last_pages.get(source_index, -1)),
			"title": replacement_title,
			"speaker": "",
			"screen_context": "",
			"channel": "",
			"locale": LocaleManager.language,
			"text": source_text,
		})
	var choice_text := _dialogue_log_plain_text(_fmt(
		_moral_perception_text(
			replacement_choice.get("text_if_moral", {}),
			str(replacement_choice.get("text", "")))
	)).strip_edges()
	_append_dialogue_log_entry({
		"event_serial": current_serial,
		"event_id": replacement_event_id,
		"kind": "choice",
		"choice_index": selected_choice_index,
		"source_paragraph_index": -1,
		"page_index": -1,
		"title": replacement_title,
		"speaker": _story_player_display_name(),
		"screen_context": "",
		"channel": "",
		"locale": LocaleManager.language,
		"text": choice_text,
	})
	var migrated_log: Dictionary = \
		(context.get("dialogue_log", {}) as Dictionary) \
		.duplicate(true)
	migrated_log["entries"] = _dialogue_log_entries.duplicate(true)
	context["dialogue_log"] = migrated_log

func _migrate_game_state_current_event_variant_logs(
		previous_event_id: String, replacement_event_id: String,
		replacement_choice: Dictionary) -> void:
	for index in range(GameState.event_log.size() - 1, -1, -1):
		var raw_entry: Variant = GameState.event_log[index]
		if not raw_entry is Dictionary:
			continue
		var entry := raw_entry as Dictionary
		if str(entry.get("event_id", "")) != previous_event_id:
			continue
		entry["event_id"] = replacement_event_id
		entry["choice"] = GameState.format_event_text(str(
			replacement_choice.get("text", "")))
		entry["result"] = GameState.format_event_text(str(
			replacement_choice.get("result_text", "")))
		break
	var replacement_message := "%s: %s" % [
		GameState.format_event_text(str(_current.get(
			"title", _tr("이벤트", "Event")))),
		GameState.format_event_text(str(replacement_choice.get(
			"result_text", replacement_choice.get("text", "")))),
	]
	for index in range(GameState.action_log.size() - 1, -1, -1):
		var raw_entry: Variant = GameState.action_log[index]
		if not raw_entry is Dictionary:
			continue
		var entry := raw_entry as Dictionary
		if str(entry.get("type", "")) != "event" \
				or int(entry.get("turn", -1)) != GameState.turn:
			continue
		entry["message"] = replacement_message
		break

func _normalized_dialogue_log_entry(raw_entry: Dictionary) -> Dictionary:
	var kind := str(raw_entry.get("kind", ""))
	if kind not in ["prose", "choice", "result"]:
		return {}
	var text := str(raw_entry.get("text", "")).strip_edges()
	if text.is_empty():
		return {}
	if text.length() > DIALOGUE_LOG_MAX_TEXT_LENGTH:
		text = text.substr(0, DIALOGUE_LOG_MAX_TEXT_LENGTH)
	return {
		"seq": maxi(1, int(raw_entry.get("seq", 1))),
		"event_serial": maxi(0, int(raw_entry.get("event_serial", 0))),
		"event_id": str(raw_entry.get("event_id", "")).substr(0, 160),
		"kind": kind,
		"choice_index": int(raw_entry.get("choice_index", -1)),
		"source_paragraph_index": maxi(
			-1, int(raw_entry.get("source_paragraph_index", -1))),
		"page_index": maxi(-1, int(raw_entry.get("page_index", -1))),
		"exchange_index": maxi(-1, int(raw_entry.get("exchange_index", -1))),
		"title": str(raw_entry.get("title", "")).substr(0, 320),
		"speaker": str(raw_entry.get("speaker", "")).substr(0, 240),
		"screen_context": str(raw_entry.get("screen_context", "")).substr(0, 240),
		"channel": str(raw_entry.get("channel", "")).substr(0, 80),
		"locale": str(raw_entry.get("locale", "")).substr(0, 32),
		"text": text,
	}

func _record_current_dialogue_source() -> void:
	if _current.is_empty() or _is_chapter_card or _paragraphs.is_empty() \
			or _para_index < 0 or _para_index >= _paragraphs.size():
		return
	var source_index := _story_source_paragraph_index(_para_index)
	if _para_index + 1 < _paragraphs.size() \
			and _story_source_paragraph_index(_para_index + 1) == source_index \
			and _exchange_index(_para_index + 1) == _exchange_index(_para_index):
		return
	var kind := "result" if _pending_after_result else "prose"
	var text := _dialogue_log_source_text(source_index, _para_index, false)
	if text.is_empty():
		return
	_append_dialogue_log_entry({
		"event_serial": _dialogue_log_event_serial,
		"event_id": str(_current.get("id", "")),
		"kind": kind,
		"choice_index": _pending_result_choice_index if kind == "result" else -1,
		"source_paragraph_index": source_index,
		"exchange_index": _exchange_index(_para_index),
		"page_index": _para_index,
		"title": _dialogue_log_plain_text(_fmt(str(_current.get("title", "")))),
		"speaker": _dialogue_log_screen_name(),
		"screen_context": _dialogue_log_screen_context(),
		"channel": str(_current_presentation.get("channel", "in_person")),
		"locale": LocaleManager.language,
		"text": text,
	})

func _record_dialogue_choice(choice: Dictionary, choice_index: int) -> void:
	var base_text := str(choice.get("text", _tr("선택", "Choose")))
	if not _read_only_replay:
		base_text = YEAR_FOUR.choice_text(_current, choice_index, YEAR_TWO.choice_text(str(_current.get("id")), choice_index, base_text))
		base_text = LATER_OUTINGS.choice(str(_current.get("id")), choice_index, YEAR_FIVE.quoted_choice(_current, choice_index, base_text))
		base_text = preload("res://systems/CareerLife.gd").wedding_label(_current, choice_index, base_text)
	var visible_text := _fmt(_moral_perception_text(
		choice.get("text_if_moral", {}), base_text))
	_append_dialogue_log_entry({
		"event_serial": _dialogue_log_event_serial,
		"event_id": str(_current.get("id", "")),
		"kind": "choice",
		"choice_index": choice_index,
		"source_paragraph_index": -1,
		"page_index": -1,
		"title": _dialogue_log_plain_text(_fmt(str(_current.get("title", "")))),
		"speaker": _story_player_display_name(),
		"screen_context": "",
		"channel": str(_current_presentation.get("channel", "in_person")),
		"locale": LocaleManager.language,
		"text": _dialogue_log_plain_text(visible_text).strip_edges(),
	})

func _append_dialogue_log_entry(raw_entry: Dictionary) -> void:
	var entry := _normalized_dialogue_log_entry(raw_entry)
	if entry.is_empty():
		return
	entry["seq"] = (
		int((_dialogue_log_entries[-1] as Dictionary).get("seq", 0)) + 1
		if not _dialogue_log_entries.is_empty() else 1)
	if not _dialogue_log_entries.is_empty():
		var previous := _dialogue_log_entries[-1] as Dictionary
		if _dialogue_log_entry_key(previous) == _dialogue_log_entry_key(entry):
			# A restored fully-read page and a language/text-size refresh may
			# revisit the same completion hook. Preserve one exact receipt.
			return
	_dialogue_log_entries.append(entry)
	if _dialogue_log_entries.size() > DIALOGUE_LOG_MAX_ENTRIES:
		_dialogue_log_entries.pop_front()
		_dialogue_log_truncated = true

func _dialogue_log_entry_key(entry: Dictionary) -> String:
	return "%d:%s:%d:%d:%d" % [
		int(entry.get("event_serial", 0)),
		str(entry.get("kind", "")),
		int(entry.get("choice_index", -1)),
		int(entry.get("source_paragraph_index", -1)),
		int(entry.get("exchange_index", -1)),
	]

func _dialogue_log_source_text(
		source_index: int, through_page_index: int, use_visible_current: bool) -> String:
	var pieces: Array[String] = []
	for page_index in range(_paragraphs.size()):
		if page_index > through_page_index:
			break
		if _story_source_paragraph_index(page_index) != source_index \
				or _exchange_index(page_index) != _exchange_index(through_page_index):
			continue
		var page_text := str(_paragraphs[page_index])
		if use_visible_current and page_index == through_page_index:
			# The next page is prepared before the typewriter starts. Never
			# substitute the script when a cover or a hands-on beat owns input.
			if not is_instance_valid(_body_lbl) or not _body_lbl.is_visible_in_tree():
				break
			var shown := _body_lbl.text
			if not page_text.begins_with(shown):
				break
			page_text = shown
		var visible := _dialogue_log_plain_text(page_text).strip_edges()
		if not visible.is_empty():
			pieces.append(visible)
	return " ".join(pieces).strip_edges()

func _dialogue_log_screen_name() -> String:
	if is_instance_valid(_name_panel) and _name_panel.visible \
			and is_instance_valid(_name_tag):
		return _name_tag.text.strip_edges()
	return ""

func _dialogue_log_screen_context() -> String:
	var name := _dialogue_log_screen_name()
	if not name.is_empty():
		# 원격 이름표에는 이미 "전화 너머/영상통화/메시지/기억"이 붙는다.
		# 통신 배지를 한 번 더 이어 같은 맥락을 중복 표기하지 않는다.
		return name
	if is_instance_valid(_communication_badge) and _communication_badge.visible \
			and is_instance_valid(_communication_label):
		var channel_label := _communication_label.text.strip_edges()
		if not channel_label.is_empty():
			return channel_label
	return ""

func _dialogue_log_display_entries() -> Array:
	var entries: Array = []
	var active_page := not _showing_choices and not _is_chapter_card \
			and _para_index >= 0 and _para_index < _paragraphs.size()
	var current_source := _story_source_paragraph_index(_para_index) if active_page else -1
	# Replies in a multi-step offer keep the same weekly event ID. Earlier
	# prompts were read in full before their choices and are safe to show.
	var last_reply := 0
	if (_current.has("locker_step") or _current.has("reunion_replies") or _current.has("trip_replies") \
			or _current.has("family_pages") or _current.has("autumn_answers")) and not _pending_after_result:
		for i in range(_dialogue_log_entries.size() - 1, -1, -1):
			var row: Dictionary = _dialogue_log_entries[i]
			if row.event_serial != _dialogue_log_event_serial:
				break
			if row.kind == "choice":
				last_reply = int(row.seq)
				break
	for entry: Dictionary in _dialogue_log_entries:
		var kind := str(entry.kind)
		# Keep the internal choice receipt for save migration, but never show
		# the unpublished action behind a plain Continue prompt.
		if kind == "choice" and _uses_plain_continue(str(entry.event_id)):
			continue
		if int(entry.event_serial) > _dialogue_log_event_serial:
			continue
		if int(entry.event_serial) == _dialogue_log_event_serial:
			if last_reply > 0 and int(entry.seq) <= last_reply and kind in ["choice", "prose"]:
				entries.append(entry.duplicate(true))
				continue
			if not _pending_after_result and (active_page or _showing_choices) and kind != "prose":
				continue
			if kind == "result" and _pending_after_result and int(entry.choice_index) != _pending_result_choice_index:
				continue
			# A locale change or an older save can rewind a source. Rebuild
			# that source only from the actual pages up to the live cursor.
			if active_page and kind == ("result" if _pending_after_result else "prose") \
					and int(entry.source_paragraph_index) >= current_source:
				var prior := int(entry.get("exchange_index", -1))
				if int(entry.source_paragraph_index) != current_source or prior < 0 or prior >= _exchange_index(_para_index):
					continue
		entries.append(entry.duplicate(true))
	var transient := _dialogue_log_transient_entry()
	if not transient.is_empty():
		if entries.is_empty() \
				or _dialogue_log_entry_key(entries[-1] as Dictionary) \
				!= _dialogue_log_entry_key(transient):
			entries.append(transient)
	return entries

func _dialogue_log_transient_entry() -> Dictionary:
	if _current.is_empty() or _is_chapter_card or _direction_beat_waiting or _showing_choices \
			or is_instance_valid(_time_card) or is_instance_valid(_interaction_beat) \
			or _first_paragraph_waiting_for_cover or SceneTransition.card_blocks_input() \
			or _transitioning or _story_scene_transition_active \
			or _paragraphs.is_empty() or _para_index < 0 \
			or _para_index >= _paragraphs.size():
		return {}
	var source_index := _story_source_paragraph_index(_para_index)
	var text := _dialogue_log_source_text(
		source_index, _para_index, true)
	if text.is_empty():
		return {}
	var kind := "result" if _pending_after_result else "prose"
	return _normalized_dialogue_log_entry({
		"seq": _dialogue_log_entries.size() + 1,
		"event_serial": _dialogue_log_event_serial,
		"event_id": str(_current.get("id", "")),
		"kind": kind,
		"choice_index": _pending_result_choice_index if kind == "result" else -1,
		"source_paragraph_index": source_index,
		"exchange_index": _exchange_index(_para_index),
		"page_index": _para_index,
		"title": _dialogue_log_plain_text(_fmt(str(_current.get("title", "")))),
		"speaker": _dialogue_log_screen_name(),
		"screen_context": _dialogue_log_screen_context(),
		"channel": str(_current_presentation.get("channel", "in_person")),
		"locale": LocaleManager.language,
		"text": text,
	})

func _story_safe_page_break(text: String, best: int) -> int:
	var tag_depth := 0
	var safe_breaks: Array[int] = []
	var index := 0
	while index < mini(best, text.length()):
		if text.substr(index, 1) == "[":
			var close := text.find("]", index)
			if close >= 0:
				var raw_tag := text.substr(
					index + 1, close - index - 1).strip_edges()
				var tag_name := _story_bbcode_tag_name(raw_tag)
				if not tag_name.is_empty():
					if close >= best:
						break
					if raw_tag.begins_with("/"):
						tag_depth = maxi(0, tag_depth - 1)
					elif tag_name not in ["br", "lb", "rb", "img"] \
							and not raw_tag.ends_with("/"):
						tag_depth += 1
					index = close + 1
					continue
		var character := text.substr(index, 1)
		if tag_depth == 0 and (character in [" ", "\n", ".", ",", "!", "?", "。", "！", "？"]):
			safe_breaks.append(index + 1)
		index += 1
	var minimum_break := maxi(1, int(float(best) * 0.55))
	for safe_index in range(safe_breaks.size() - 1, -1, -1):
		var candidate := int(safe_breaks[safe_index])
		if candidate >= minimum_break:
			return candidate
	return maxi(1, best)

func _story_source_paragraph_index(page_index: int) -> int:
	if page_index >= 0 and page_index < _paragraph_source_indices.size():
		return int(_paragraph_source_indices[page_index])
	return maxi(0, page_index)

func _story_source_paragraph_count() -> int:
	var source_ids: Dictionary = {}
	for source_index in _paragraph_source_indices:
		source_ids[int(source_index)] = true
	return source_ids.size()

func _story_page_data_source_paragraph_count(page_data: Dictionary) -> int:
	var source_ids: Dictionary = {}
	var raw_indices: Variant = page_data.get("source_indices", [])
	if raw_indices is Array:
		for source_index in raw_indices:
			source_ids[int(source_index)] = true
	return source_ids.size()

func _first_story_page_for_source(source_index: int) -> int:
	for page_index in range(_paragraph_source_indices.size()):
		if int(_paragraph_source_indices[page_index]) == source_index:
			return page_index
	return clampi(source_index, 0, _paragraphs.size() - 1)

func _story_source_page_progress(page_index: int, within_page: float) -> float:
	var source_index := _story_source_paragraph_index(page_index)
	var source_pages: Array[int] = []
	for candidate in range(_paragraph_source_indices.size()):
		if int(_paragraph_source_indices[candidate]) == source_index:
			source_pages.append(candidate)
	if source_pages.is_empty():
		return 0.0
	var total_characters := 0
	var consumed_characters := 0.0
	var page_ordinal := source_pages.find(page_index)
	if page_ordinal < 0:
		page_ordinal = 0
	for ordinal in range(source_pages.size()):
		var candidate := int(source_pages[ordinal])
		var page_length := str(_paragraphs[candidate]).length()
		total_characters += page_length
		if ordinal == page_ordinal:
			consumed_characters += (
				float(page_length) * clampf(within_page, 0.0, 1.0))
		elif ordinal < page_ordinal:
			consumed_characters += float(page_length)
	if total_characters <= 0:
		return 0.0
	return clampf(consumed_characters / float(total_characters), 0.0, 1.0)

func _story_restore_position_for_source_progress(
		source_index: int, progress: float) -> Dictionary:
	if _current.get("id") == _object_insert.CALCULATOR and not _pending_after_result and source_index in [2, 5] and source_index not in _paragraph_source_indices:
		# Before the exchanges were paired, a reply had its own page.
		source_index -= 1
	var source_pages: Array[int] = []
	for page_index in range(_paragraph_source_indices.size()):
		if int(_paragraph_source_indices[page_index]) == source_index:
			source_pages.append(page_index)
	if source_pages.is_empty():
		return {
			"page_index": _first_story_page_for_source(source_index),
			"type_ratio": clampf(progress, 0.0, 1.0),
		}
	var total_characters := 0
	for page_index in source_pages:
		total_characters += str(_paragraphs[page_index]).length()
	if total_characters <= 0:
		return {"page_index": int(source_pages[0]), "type_ratio": 0.0}
	var target_characters := (
		clampf(progress, 0.0, 1.0) * float(total_characters))
	var consumed_characters := 0.0
	for ordinal in range(source_pages.size()):
		var page_index := int(source_pages[ordinal])
		var page_length := str(_paragraphs[page_index]).length()
		var is_last := ordinal == source_pages.size() - 1
		if target_characters <= consumed_characters + float(page_length) or is_last:
			var local_progress := (
				(target_characters - consumed_characters) / float(page_length)
				if page_length > 0 else 0.0)
			return {
				"page_index": page_index,
				"type_ratio": clampf(local_progress, 0.0, 1.0),
			}
		consumed_characters += float(page_length)
	return {"page_index": int(source_pages[-1]), "type_ratio": 1.0}

func _render_current():
	_thought_source = -1
	_sync_shuttle_window(0)
	_ward_home_return = not _read_only_replay and SceneTransition.is_ward_home_return(_current)
	_ward_home_first_page = _ward_home_return
	_layout_story_text_panel()
	_reset_advance_hold()
	var w53_network := _is_w53_network_scene()
	var w205_minseo_call := str(_current.get("id", "")) == W205_MINSEO_CALL
	var w167_family_table: bool = _is_w167_family_table(str(_current.get("id", "")))
	var cold_w167_result: bool = w167_family_table \
		and str(_pending_restore_context.get("event_id", "")) == str(_current.get("id", "")) \
		and str(_pending_restore_context.get("phase", "")) == "result"
	var cold_w161_result := str(_current.get("id", "")) == W161_BODY_SIGNAL \
		and str(_pending_restore_context.get("event_id", "")) == W161_BODY_SIGNAL \
		and str(_pending_restore_context.get("phase", "")) == "result"
	var cold_w57_result := _is_w57_medication_scene() \
		and str(_pending_restore_context.get("event_id", "")) == W57_FATHER_MEDICATION \
		and str(_pending_restore_context.get("phase", "")) == "result"
	_full_w19_reunion = str(_current.get("id", "")) == W19_JAEHYUK_REUNION and not _current.has("reunion_replies") \
		and not _read_only_replay and not _is_public_story_demo() \
		and GameState.story_return_scene != STORY_DEMO_RETURN_SCENE \
		and FULL_STORY_FLOW.is_full_run() and FULL_STORY_FLOW.valid_session()
	var continues_same_location := is_instance_valid(_time_card) or _current_transition_mode in [
		"", "none", "same_location", "remote"]
	if not continues_same_location:
		# 이전 배경을 실제로 붙잡아 둔 뒤에 새 장면을 아래에서 교체한다.
		# 장면을 먼저 갈고 펄스를 덮는 방식은 하드컷을 숨기지 못한다.
		_begin_story_scene_transition(_current_transition_mode)
	DOOR_VIEW.FRAME.show(_bg_img,"")
	_clear_conversation()
	if _story_bg_material:
		_story_bg_material.set_shader_parameter("pane_overlay_enabled", false)
	set_meta("story_transition_contract", _current_transition_contract.duplicate(true))
	set_meta("story_transition_mode", _normalized_story_scene_transition(
		_current_transition_mode))
	_reset_scene_direction()
	_prepare_scene_direction()
	_clear_decision_phone()
	_current_presentation = {}
	_visible_portrait_id = ""
	_portrait_remote_inset = false
	if is_instance_valid(_communication_badge):
		_communication_badge.visible = false
	_showing_choices = false
	_clear_result_record_card()
	_current_uses_cg = false
	_event_cg_id = ""
	_event_cg_path = ""
	_event_cg_reveal_paragraph = 0
	_event_paragraph_backgrounds = []
	_event_background_id = ""
	_event_portrait_reveal_paragraph = 0
	_event_portrait_revealed = true
	_choice_box.visible = false
	for c in _choice_box.get_children():
		c.queue_free()

	# 챕터 카드 오버레이 정리 + 일반 UI 복원
	_is_chapter_card = false
	if is_instance_valid(_dialogue_log_button):
		_dialogue_log_button.visible = true
	if _chapter_overlay != null and is_instance_valid(_chapter_overlay):
		_chapter_overlay.queue_free()
		_chapter_overlay = null
	if _text_panel != null:
		_text_panel.visible = true
	if _hud_panel != null and is_instance_valid(_hud_panel):
		_refresh_hud()

	_story_handset.hide()
	# 챕터 카드 전용 시네마틱 연출
	if str(_current.get("id", "")).begins_with("chapter_card_"):
		_is_chapter_card = true
		if is_instance_valid(_dialogue_log_button):
			_dialogue_log_button.visible = _uses_dialogue_band()
		_render_chapter_card_cinematic()
		return
	if _story_visual_override_active and _hud_panel != null:
		_hud_panel.visible = false

	var cg_path := ""
	var cg_id := _resolved_event_cg_id()
	if cg_id != "":
		cg_path = ImageRegistry.get_cg(cg_id)
	_event_cg_id = cg_id
	_event_cg_path = cg_path
	_event_cg_reveal_paragraph = maxi(0, int(_current.get("cg_reveal_paragraph", 0)))
	var raw_paragraph_backgrounds: Variant = _story_paragraph_backgrounds()
	if raw_paragraph_backgrounds is Array:
		for raw_background_id in raw_paragraph_backgrounds:
			_event_paragraph_backgrounds.append(str(raw_background_id))
	_event_portrait_reveal_paragraph = maxi(0, int(_current.get("portrait_reveal_paragraph", 0)))
	_event_portrait_revealed = _event_portrait_reveal_paragraph == 0
	var cg_active_at_start := cg_path != "" and _event_cg_reveal_paragraph == 0

	# CG가 있는 장면은 CG를 최우선 전체화면 배경으로 사용한다.
	# 문단 reveal이 있으면 지정 문단 전까지 명시 background와 초상화를 유지한다.
	if _full_w19_reunion or w53_network:
		# Contact alone doesn't establish a place. A restored W53 page will
		# choose its exact surface before any dining sound or portrait starts.
		_bg_img.texture = null
		_event_portrait_revealed = false
	elif cold_w57_result:
		# A restored result resolves its own location, not the received text's passage.
		_bg_img.texture = null
	elif w205_minseo_call or cold_w161_result or cold_w167_result \
			or str(_current.get("id", "")) == W167_DAEUN_TABLE:
		# A queue can reuse this node after another location has been on screen.
		_bg_img.texture = null
	elif cg_active_at_start and ImageRegistry.has_texture(cg_path):
		_bg_img.texture = ImageRegistry.load_texture(cg_path, _story_visual_turn())
		_current_uses_cg = true
		if not _read_only_replay:
			MetaProgression.record_cg_unlocked(cg_id)
	else:
		var bg_id := _opening_background_id()
		if bg_id != "":
			var bp = ImageRegistry.get_background(bg_id)
			if bp != "" and ImageRegistry.has_texture(bp):
				_bg_img.texture = ImageRegistry.load_texture(bp)
				_event_background_id = bg_id
	_current_presentation = _initial_story_presentation(_current)
	if str(_current.get("id", "")) == W112_FATHER_CALL:
		_current_presentation = _w112_call_presentation(0, false)
	_apply_story_surface_palette(_current_uses_cg)
	var audio_contract: Dictionary = BGMPlayer.scene_audio_contract(
		str(_current.get("id", "")), _event_cg_id)
	var has_authored_ambience: bool = not str(audio_contract.get("ambience", "")).is_empty()
	var cold_offer_cafe := str(_current.get("id", "")) == SINCHON_OFFER \
		and str(_pending_restore_context.get("event_id", "")) == SINCHON_OFFER \
		and str(_pending_restore_context.get("phase", "")) == "result" \
		and int(_pending_restore_context.get("pending_result_choice_index", -1)) == 1
	var cold_first_ktx: bool = not _current.has("family_pages") and str(_current.get("id", "")) == M23_MOTHER_CALL \
		and str(_pending_restore_context.get("event_id", "")) == M23_MOTHER_CALL \
		and str(_pending_restore_context.get("phase", "")) == "result" \
		and int(_pending_restore_context.get("pending_result_choice_index", -1)) == 0
	var cold_w96_return: bool = not _current.has("family_pages") and str(_current.get("id", "")) == W96_FATHER_VISIT \
		and str(_pending_restore_context.get("event_id", "")) == W96_FATHER_VISIT \
		and str(_pending_restore_context.get("phase", "")) == "result" \
		and int(_pending_restore_context.get("pending_result_choice_index", -1)) == 3
	var cold_w220_cafe := str(_current.get("id", "")) == W220_DEBT_MEMORY \
		and str(_pending_restore_context.get("event_id", "")) == W220_DEBT_MEMORY \
		and str(_pending_restore_context.get("phase", "")) == "result" \
		and int(_pending_restore_context.get("pending_result_choice_index", -1)) == 1
	var cold_w240_general_outbound := not _read_only_replay \
		and str(_current.get("id", "")) == W240_GENERAL_OUTBOUND \
		and str(_pending_restore_context.get("event_id", "")) == W240_GENERAL_OUTBOUND
	var cold_pitch_result: bool = not _current.has("deadline") and str(_current.get("id", "")) == M27_JAEHYUK_PITCH \
		and str(_pending_restore_context.get("event_id", "")) == M27_JAEHYUK_PITCH \
		and str(_pending_restore_context.get("phase", "")) == "result"
	var cold_daeun_outside := str(_current.get("id", "")) == "arc_daeun_02_regular" \
		and str(_pending_restore_context.get("event_id", "")) == "arc_daeun_02_regular" \
		and str(_pending_restore_context.get("phase", "")) in ["choices", "result"]
	if _current.get("locker_step") == "station":
		# The first offer's room tone belongs to the phone at home.
		BGMPlayer.clear_ambience_immediate()
	elif cold_w167_result:
		BGMPlayer.clear_ambience_immediate()
	elif w167_family_table:
		# An old ambience layer cannot ring through into the quiet booking.
		_apply_w167_family_table_surface()
	elif _full_w19_reunion or w53_network or cold_offer_cafe or cold_first_ktx or cold_w96_return \
			or cold_w220_cafe or cold_w240_general_outbound or cold_pitch_result or cold_daeun_outside \
			or w205_minseo_call or cold_w161_result or str(_current.get("id", "")) == W117_JAEHYUK_COUNTER:
		BGMPlayer.clear_ambience_immediate()
	elif str(_current.get("id", "")) in [W235_NOTICE, W237_RECORD, W238_REMAINING, W239_FATHER_ALIVE, W239_FATHER_PASSED, W240_GENERAL_SACRIFICE]:
		# An old same-key idle/duck fade must not later stop this fresh quiet bed.
		BGMPlayer.clear_ambience_immediate()
	elif ImageRegistry.is_current_home_night(_current) and not _current_uses_cg and _event_paragraph_backgrounds.is_empty():
		# The apartment art covers a studio and a villa. The audio
		# profile of the original night scene already follows the actual home.
		BGMPlayer.update_event_ambience(_current, _event_cg_id, CURRENT_HOUSING_ID)
	elif str(_current.get("background", "")) == "current_housing" \
			and not _current_uses_cg and not has_authored_ambience:
		BGMPlayer.update_idle_ambience()
	else:
		BGMPlayer.update_event_ambience(_current, _event_cg_id, _event_background_id)
	if _first_bill_replay_event_active() \
			and str(_current.get("background", "")) == "current_housing":
		BGMPlayer.set_ambience(_first_bill_replay_housing_ambience())
		BGMPlayer.set_season_ambience("")
	if not _current.has("family_pages") and str(_current.get("id", "")) == W117_JAEHYUK_COUNTER:
		# A preceding event's score must not make the reported investigation
		# sound like the later face-to-face encounter has already begun.
		BGMPlayer.enter_ambient_bed(0.0)
	BGMPlayer.begin_story_event(_current, _event_cg_id)
	if str(_current.get("id", "")) in [W235_NOTICE, W237_RECORD, W238_REMAINING, W239_FATHER_ALIVE, W239_FATHER_PASSED, W240_GENERAL_SACRIFICE] \
			or _is_w190_belongings_scene():
		# These new visits don't inherit the prior moment's score, even if its key
		# matches. W237 admits its own score later at source1. Bind the bed once;
		# paragraph transitions and language/font refreshes do not restart it.
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.update_event_ambience(_current, _event_cg_id, _event_background_id)
	elif cold_w240_general_outbound:
		# Only a matched cold restore retires a stale room/score fade. Live entry
		# continues the signature's same-location players and playback positions.
		BGMPlayer.enter_ambient_bed(0.0)
		BGMPlayer.update_event_ambience(_current, _event_cg_id, _event_background_id)
	AudioManager.begin_story_audio_event(str(_current.get("id", "")), not _read_only_replay)
	AudioManager.play_event_cue(_current)
	_configure_living_scene()
	_apply_scene_direction_entry()

	# 초상화 + 이름표 — bg_focus:true 장면은 배경만(초상화 생략)
	var pid := _resolved_event_portrait_id()
	var bg_only := bool(_current.get("bg_focus", false)) or _current_uses_cg \
		or str(_current.get("id", "")) in [M03_JIYEON_CRASH, YEAR_TWO.TWENTY_SIGNAL]
	if _event_portrait_revealed:
		_show_portrait(pid, bg_only)
	else:
		# 인물이 실제로 등장하기 전에는 이름표도 함께 감춘다.
		_show_portrait("", true)
	if _current_uses_cg and _hud_panel != null and is_instance_valid(_hud_panel):
		_hud_panel.visible = false
	if _read_only_replay \
			and _hud_panel != null and is_instance_valid(_hud_panel):
		_hud_panel.visible = false

	# 제목
	_title_lbl.text = "— %s —" % _fmt(str(_current.get("title", "")))
	if continues_same_location:
		if _story_text_panel_tween and _story_text_panel_tween.is_running():
			_story_text_panel_tween.kill()
		_story_text_panel_tween = null
		_text_panel.modulate = Color.WHITE
	else:
		_animate_story_text_panel()

	# 본문 문단 분할. 언어 즉시 전환도 같은 해석 함수를 사용해 현재 장면만 다시 바인딩한다.
	_w208_scan_consumed = false
	_w190_paper_reveal_at = -1
	_w190_paper_consumed = false
	_w227_pen_consumed = false
	_w230_pen_consumed.clear()
	_w235_paper_consumed = false
	_w237_page_consumed = false
	_w239_pen_consumed = false
	_w239_paper_consumed = false
	_w240_general_pen_consumed = false
	_w240_outbound_pen_consumed = false
	_apply_story_page_data(_resolved_story_prose_pages())
	_para_index = 0
	# The beginning of a reply may already be dark, indoors, or a close-up.
	# Resolve its first cut even when we never left the same background.
	if _current.has("family_pages") and _pending_restore_context.is_empty():
		DOOR_VIEW.present(self, 0, true)
	if _current.has("autumn_pages") and _pending_restore_context.is_empty():
		_autumn_present(0, true)
	if w53_network and str(_pending_restore_context.get("event_id", "")) != W53_SANGCHUL_NETWORK:
		_apply_w53_network_surface()
	if not _current.has("family_pages") and str(_current.get("id", "")) == W117_JAEHYUK_COUNTER:
		_apply_w117_counter_surface(false, true)
	if _pending_restore_context.is_empty() \
			or (not bool(audio_contract.get("sequence_mix", false)) and not _full_w19_reunion and not _resume_first_year_room_only() \
				and str(_current.get("id", "")) not in [W57_FATHER_MEDICATION, W216_REVIEW, W220_CONSENT_RECEIPT, W227_FILING, W230_CAFE, W235_NOTICE, W237_RECORD, W238_REMAINING, W239_FATHER_ALIVE, W239_FATHER_PASSED, W240_GENERAL_SACRIFICE, W240_GENERAL_OUTBOUND]):
		_play_current_paragraph_audio(_story_source_paragraph_index(_para_index))
	if not is_instance_valid(_time_card):
		_start_first_paragraph()


func _start_first_paragraph() -> void:
	_refresh_activities_label()
	if SceneTransition.card_blocks_input() and _pending_restore_context.is_empty():
		_first_paragraph_waiting_for_cover = true
		_typing = false
		_body_lbl.text = ""
		_continue_hint.hide()
		return
	_start_typing(_paragraphs[_para_index])

func _resume_first_year_room_only() -> bool:
	return _current.get("id") in [DECISION_PHONE.TABLE, _object_insert.BROKER, _object_insert.CLERK, _object_insert.HALLWAY_MEETING, M03_JIYEON_CRASH, YEAR_TWO.TWENTY_SIGNAL]

func _play_current_paragraph_audio(paragraph_index: int) -> void:
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		return
	var event_id := str(_current.get("id", ""))
	if event_id == PROLOGUE_DAD and paragraph_index > 0:
		AudioManager.stop_sound("handset_tv")
	if event_id == "arc_father_passing" and paragraph_index >= 2:
		BGMPlayer.clear_ambience_immediate()
	if _current.has("trip_replies"):
		if _current.id == TRIP.DECISION and not _pending_after_result and paragraph_index == 0:
			AudioManager.play("phone_vibrate", -7.0)
		return
	if _current.has("reunion_replies"):
		if not _pending_after_result and paragraph_index == _current.get("vibration_at", -1):
			AudioManager.play("phone_vibrate", -7.0)
		return
	BGMPlayer.play_scene_paragraph_music(_current, _event_cg_id, paragraph_index)
	if event_id == LOCKER.OFFER and _current.has("locker_step"):
		# The same phone cue follows the incoming text, not the old paragraph
		# number each time the setting changes. The result has its own cues.
		var incoming := int({"message": 2, "room": 0, "station": 5}.get(_current.locker_step, -1))
		if paragraph_index != incoming:
			return
		paragraph_index = 1
	AudioManager.play_scene_paragraph_cues(event_id, _event_cg_id, paragraph_index)
	_pulse_presence_for_paragraph(event_id, paragraph_index)

# The original bedside composition places both hands under the dialogue band.
# Cut in on the father's response; keep the wider shot while Minjun asks.
func _frame_father_hands(close_up: bool) -> void:
	var source := ImageRegistry.load_texture(ImageRegistry.get_cg("cg_ending_father"), _story_visual_turn())
	if source == null:
		return
	if not close_up:
		_bg_img.texture = source
	elif not _bg_img.texture is AtlasTexture:
		var insert := AtlasTexture.new()
		insert.atlas = source
		var size_px := source.get_size()
		insert.region = Rect2(size_px * Vector2(0.23, 0.51), size_px * Vector2(0.55, 0.49))
		_bg_img.texture = insert
	_apply_story_surface_palette(true)
	_show_portrait("", true)


func _at_departure_gate() -> bool:
	return not _read_only_replay and _current.get("id") == LATER_OUTINGS.JIYEON_DEPARTURE and LATER_OUTINGS.stage("ticket") == 2


func _story_paragraph_backgrounds() -> Variant:
	var places: Variant = _current.get("paragraph_backgrounds", [])
	# Shorter variants keep the final locations. The two train paragraphs
	# omit Friday at home, which only opens the original three-part scene.
	if places is Array and places.size() > 1:
		var slot := _description_slot(_current)
		if slot > 0:
			var body: Variant = _current.description_cycle[slot - 1]
			if body is String and not body.strip_edges().is_empty():
				var paragraphs: int = body.split("\n\n", false).size()
				return places.slice(maxi(0, places.size() - paragraphs))
	return places


func _opening_background_id() -> String:
	if _at_departure_gate():
		return M23_STATION
	if _uses_first_savings_bank_overview():
		return FIRST_SAVINGS_BANK_OVERVIEW
	var backgrounds: Variant = _story_paragraph_backgrounds()
	var place := str(backgrounds[0]) if backgrounds is Array and not backgrounds.is_empty() else ""
	if place.is_empty() and (_current.get(JIYEON_SPEECH.CALL, false) or ImageRegistry.is_current_home_night(_current)):
		var home := _resolve_story_background_id(CURRENT_HOUSING_ID)
		return ImageRegistry.night_home_background(home)
	if place.is_empty():
		place = str(_current.get("background", ""))
	if place.is_empty():
		place = ImageRegistry.infer_background_id(_current,
			_gallery_replay_housing_id() if _read_only_replay else GameState.housing)
	return _resolve_story_background_id(place)

func _event_background_id_for_paragraph(paragraph_index: int) -> String:
	if _uses_first_savings_bank_overview():
		return FIRST_SAVINGS_BANK_OVERVIEW
	# All three routes share the impact, but have different prose lengths.
	# Keep the map exact instead of adding placeholder paragraphs to the source.
	if paragraph_index == 1 and str(_current.get("id", "")) in [M03_JIYEON_CRASH, YEAR_TWO.TWENTY_SIGNAL]:
		return M03_CRASH_IMPACT
	if _event_paragraph_backgrounds.is_empty():
		return ""
	# A remembered exchange is prepended inside the shop. Keep this
	# independent of the optional memories appended after the bus stop.
	if _current.get("id") == YEAR_ONE_CONTINUITY.DAEUN_REGULAR and not _read_only_replay \
			and FULL_STORY_FLOW.is_full_run():
		var greeting := YEAR_ONE_CONTINUITY.with_store_greeting(YEAR_ONE_CONTINUITY.DAEUN_REGULAR, "")
		paragraph_index -= greeting.count("\n\n")
	var index := clampi(paragraph_index, 0, _event_paragraph_backgrounds.size() - 1)
	return _resolve_story_background_id(str(_event_paragraph_backgrounds[index]))

func _uses_first_savings_bank_overview() -> bool:
	return str(_current.get("id", "")) == FIRST_SAVINGS_MILESTONE \
		and not _read_only_replay and not _is_public_story_demo() \
		and FULL_STORY_FLOW.is_full_run() and FULL_STORY_FLOW.valid_session()

func _resolve_story_background_id(background_id: String) -> String:
	var contextual_id := background_id.strip_edges()
	if contextual_id == CURRENT_HOUSING_ID \
			and _read_only_replay:
		match _gallery_replay_housing_id():
			"gangnam", "apartment":
				return "gangnam_apartment"
			"villa", "oneroom":
				return "apartment"
			_:
				return "goshiwon_room"
	if contextual_id == "current_workplace" and _read_only_replay:
		# Schema 1 has no occupation field. Future gallery authors must add a frozen
		# producer before a workplace-relative root can be admitted by the audit.
		return ""
	return ImageRegistry.resolve_contextual_background_id(contextual_id)

func _first_bill_replay_event_active() -> bool:
	if not _read_only_replay or _first_bill_replay_snapshot.is_empty():
		return false
	return str(_current.get("id", "")) in [
		DEMO_CORE_LOOP_V2.FIRST_BILL_OPENING_ID,
		DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID,
		DEMO_CORE_LOOP_V2.FIRST_BILL_LEDGER_ID,
		"v2_hyunsu_exam_morning_echo",
	]

func _story_player_display_name() -> String:
	if _first_bill_replay_event_active():
		return DEMO_CORE_LOOP_V2.first_bill_replay_player_name(
			_first_bill_replay_snapshot)
	if _read_only_replay:
		return LocaleManager.localize_player_name(str(
			_gallery_replay_snapshot.get("player_name", "")))
	return GameState.player_name

func _gallery_replay_housing_id() -> String:
	return str(_gallery_replay_snapshot.get("housing", ""))

func _first_bill_replay_housing_ambience() -> String:
	match _gallery_replay_housing_id():
		"gangnam", "apartment":
			return "apartment"
		"villa", "oneroom":
			return "oneroom"
		_:
			return "room"

func _maybe_change_event_background(paragraph_index: int) -> void:
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		return
	if _current_uses_cg or _pending_after_result:
		return
	var bg_id := _event_background_id_for_paragraph(paragraph_index)
	if bg_id.is_empty() or bg_id == _event_background_id:
		return
	var path := ImageRegistry.get_background(bg_id)
	if path.is_empty() or not ImageRegistry.has_texture(path):
		return
	_event_background_id = bg_id
	# This insert shares the first impact cue, not a walk to a new location.
	if bg_id in [M03_CRASH_IMPACT, SINCHON_REUNION_SEDAN, SINCHON_OFFER_SEDAN]:
		_finish_story_scene_transition()
	else:
		_begin_story_scene_transition("explicit_move")
	_bg_img.texture = ImageRegistry.load_texture(path)
	_apply_story_surface_palette(false)
	_configure_living_scene()
	# Location-driven ambience follows the rendered place on every prose
	# cut. Authored sound sequences retain their own paragraph cues.
	if _current.has("trip_replies") or _current.has("reunion_replies") or BGMPlayer.scene_audio_intent_mode(str(_current.get("id", ""))) == "rendered_profile":
		BGMPlayer.update_event_ambience(_current, "", bg_id)

func _w8_result_background_for_page(page_index: int) -> String:
	if not _pending_after_result or _result_location_cut_page < 0 \
			or str(_current.get("id", "")) != W8_FALLOUT:
		return ""
	if _pending_result_choice_index == 0:
		return "bank_service_counter_rainy_day" if page_index < _result_location_cut_page \
			else "bank_exterior_wet_day"
	if _pending_result_choice_index == 1:
		return "street_rainy" if page_index < _result_location_cut_page else "subway_station_coin_lockers"
	return ""

func _is_w234_boulevard_result() -> bool:
	return _pending_after_result and str(_current.get("id", "")) == W234_SUMMIT and (
		_pending_result_choice_index == 1 or (_pending_result_choice_index == 0
			and _result_location_cut_page >= 0 and _para_index >= _result_location_cut_page))

func _is_w132_stair_result() -> bool:
	return _pending_after_result and str(_current.get("id", "")) == W132_RECKONING \
		and _pending_result_choice_index == 0 and _result_location_cut_page >= 0 \
		and _para_index >= _result_location_cut_page

func _is_w192_door_result() -> bool:
	return _pending_after_result and _pending_result_choice_index == 2 \
		and str(_current.get("id", "")) in W192_YEAR_CLOSE_IDS

# The gallery owns the couple's reaction. The parents' reverse shots are
# performance inserts and must never unlock another card, even on resume.
func _frame_family_table(cuts: Dictionary, live: bool) -> void:
	var source := _story_source_paragraph_index(_para_index)
	var room := str(_current.background)
	var insert := ""
	var outside := _pending_after_result and source >= int(cuts.exit_source)
	if outside:
		room = cuts.exit_background
	elif _pending_after_result:
		insert = cuts.answer if _pending_result_choice_index == 0 else cuts.parents
	elif _showing_choices or source >= _event_cg_reveal_paragraph:
		# The regular reveal records this shot only once, after the confession.
		if _event_cg_id != _current.cg:
			_current_uses_cg = false
			_event_cg_id = str(_current.cg)
			_event_cg_path = ImageRegistry.get_cg(_event_cg_id)
		_maybe_reveal_event_cg(_event_cg_reveal_paragraph, live)
		return
	elif source > 0:
		insert = cuts.parents
	var seated := not insert.is_empty()
	var path := ImageRegistry.get_cg(insert) if seated else ImageRegistry.get_background(room)
	if path.is_empty():
		return
	var texture := ImageRegistry.load_texture(path, _story_visual_turn())
	if texture == null or _bg_img.texture == texture:
		return
	if live:
		_begin_story_scene_transition("time_cut")
	else:
		_finish_story_scene_transition()
	_bg_img.texture = texture
	_event_background_id = room
	_current_uses_cg = seated
	_event_cg_id = insert if _pending_after_result or seated else str(_current.cg)
	_event_cg_path = ImageRegistry.get_cg(_event_cg_id)
	_apply_story_surface_palette(seated)
	_configure_living_scene()
	_show_portrait("", true)
	if _hud_panel != null:
		_hud_panel.hide()
	if outside:
		BGMPlayer.update_event_ambience({"background": room}, "", room)


func _apply_authored_result_location(play_cut_cue: bool = false) -> void:
	if _current.has("family_pages"):
		return
	if _current.get("id") == M27_JAEHYUK_PITCH or _current.get("id") in YEAR_THREE.CAFE_CONVERSATION or str(_current.get("id")).begins_with("arc_y4_"):
		_refresh_activities_label()
	_sync_story_cash_slip(_story_source_paragraph_index(_para_index))
	var background_id := _w8_result_background_for_page(_para_index)
	var event_id := str(_current.get("id", ""))
	var family_cuts: Dictionary = ImageRegistry.FAMILY_TABLE_CUTS.get(_current.get("cg", ""), {})
	if not family_cuts.is_empty():
		_frame_family_table(family_cuts, play_cut_cue)
		return
	if not _read_only_replay and _pending_after_result:
		if event_id == YEAR_TWO.JANUARY and _pending_result_choice_index == 2:
			var action := str(YEAR_TWO.contact_receipt().get("contact_action", ""))
			var locations: Dictionary = _current.choices[2].get("contact_backgrounds", {})
			background_id = str(locations.get(action, background_id))
		if event_id == YEAR_TWO.DINNER and _pending_result_choice_index == 3 and _story_source_paragraph_index(_para_index) >= 1:
			background_id = str(_current.choices[3].get("shift_background", background_id))
			_portrait_frame.hide()
	if not _read_only_replay and _pending_after_result and event_id == DECISION_PHONE.TABLE and _pending_result_choice_index == 1:
		var source := _story_source_paragraph_index(_para_index)
		var had_booking := not DECISION_PHONE.overlapping_evening().is_empty()
		var at_cart := had_booking and source == 0
		background_id = DECISION_PHONE.cart_location() if at_cart else _resolve_story_background_id(CURRENT_HOUSING_ID)
		if at_cart:
			_clear_decision_phone()
			_text_panel.show()
		else:
			_text_panel.visible = not had_booking and source > 0
			var declined: Dictionary = _current.choices[1]
			_present_decision_phone(str(declined.text), _quoted_reply(declined))
	if event_id == YEAR_FOUR.FATHER_FINAL_PRESENT and _pending_after_result and _pending_result_choice_index == 0:
		_frame_father_hands(_story_source_paragraph_index(_para_index) >= 1)
	var page_locations: Array = []
	var returns_home := false
	if _pending_after_result:
		var choices: Array = _current.get("choices", [])
		if _pending_result_choice_index >= 0 and _pending_result_choice_index < choices.size():
			var choice: Dictionary = choices[_pending_result_choice_index]
			# A companion can leave while the player stays in the same room.
			if _result_portrait_has_left(choice) and (_portrait_frame.visible or _name_panel.visible):
				_show_portrait("", true)
			page_locations = choice.get("result_paragraph_backgrounds", [])
			if not page_locations.is_empty():
				var source := _story_source_paragraph_index(_para_index)
				if _current_uses_cg and choice.has("result_exit_at") and source >= int(choice.result_exit_at):
					_current_uses_cg = false
					_event_cg_id = ""
					_event_cg_path = ""
					_event_background_id = ""
				var location := str(page_locations[clampi(source, 0, page_locations.size() - 1)])
				returns_home = location == CURRENT_HOUSING_ID
				background_id = _resolve_story_background_id(location)
				# Language switches rebuild the presentation even when the
				# texture stays put. Do not mutate the registry's initial rule.
				if _current_presentation.get("channel") in ["narration", "in_person"] \
						and _current_presentation.get("scene_location") != location:
					_current_presentation = _current_presentation.duplicate()
					_current_presentation["scene_location"] = location
		var held := _hands_on_rule(event_id, "before_choices", _pending_result_choice_index, true)
		var insert := str(held.get("params", {}).get("result_art", ""))
		if not insert.is_empty():
			_bg_img.texture = load(insert)
			if is_instance_valid(_story_presence):
				_story_presence.configure("")
			return
	if event_id == W174_FATHER_NUMBER:
		_update_communication_badge("phone", "dialing")
		_sync_w174_tunnel_panes()
		return
	if event_id == W161_BODY_SIGNAL:
		_apply_w161_transport_surface()
		return
	if _pending_after_result and event_id == W164_DAEUN_WITNESS and _pending_result_choice_index == 0:
		_apply_w164_intake_surface(play_cut_cue)
		return
	if _is_w181_intake_result():
		_apply_w181_intake_surface(play_cut_cue)
		return
	if event_id == W185_FATHER_CRISIS:
		var in_taxi := _is_w185_departure_result() and _result_location_cut_page >= 0 \
			and _para_index >= _result_location_cut_page
		if _is_w185_departure_result():
			_apply_w185_departure_surface(in_taxi)
		_apply_w185_contact_presentation(in_taxi)
		return
	if event_id == W188_PLATFORM or event_id == W188_DEAL_ROOM:
		_apply_w188_ktx_result(event_id, play_cut_cue)
		return
	if _is_w192_door_result() and _result_location_cut_page >= 0:
		_apply_w192_rooftop_door(_para_index >= _result_location_cut_page, play_cut_cue)
		return
	if _is_w167_family_table(event_id):
		_apply_w167_family_table_surface()
		return
	if _is_first_year_close_lights_out():
		# No generic room or people bed stands in for the outside countdown.
		if BGMPlayer._ambience_player.playing or BGMPlayer._human_ambience_player.playing \
				or BGMPlayer._season_player.playing:
			BGMPlayer.clear_ambience_immediate()
		if BGMPlayer._player_a.playing or BGMPlayer._player_b.playing:
			BGMPlayer.enter_ambient_bed(0.0)
		return
	if _pending_after_result and event_id == HYUNSU_EXAM_FAILURE:
		var source := _story_source_paragraph_index(_para_index)
		background_id = "goshiwon_hallway"
		if _pending_result_choice_index == 0 and source > 0:
			# Only the first choice sees the open workbook inside his room.
			background_id = "hyunsu_exam_room"
		elif _pending_result_choice_index == 1 and source == 0:
			# He takes both cans back to his own room before the later encounter.
			background_id = _resolve_story_background_id(CURRENT_HOUSING_ID)
		elif _pending_result_choice_index == 1 and source == 1 \
				and _result_location_cut_page > 0 and _para_index < _result_location_cut_page:
			# The eye contact after the sound stops belongs in the hall.
			background_id = "goshiwon_shared_washbasin"
	if event_id == W235_NOTICE:
		# Two resolved receipts precede the desk detail. The message/result pages
		# are already back in the same room; no transport or audio fade is needed.
		var at_desk := not _pending_after_result and _story_source_paragraph_index(_para_index) == 2
		var surface := W235_NOTICE_DESK if at_desk else _resolve_story_background_id("current_housing")
		if surface != _event_background_id:
			var texture := ImageRegistry.load_texture(ImageRegistry.get_background(surface))
			if texture != null:
				_bg_img.texture = texture
				_event_background_id = surface
				_apply_story_surface_palette(false)
				_configure_living_scene()
		return
	if _pending_after_result and event_id == W224_CUSTODY:
		# The copy has been filed. Only the props change; we haven't traveled.
		var filed := _result_location_cut_page > 0 and _para_index >= _result_location_cut_page
		var surface := W224_CLEARED_TABLE if filed else W224_COMPARISON
		if surface != _event_background_id:
			var texture := ImageRegistry.load_texture(ImageRegistry.get_background(surface))
			if texture != null:
				_bg_img.texture = texture
				_event_background_id = surface
		return
	if _full_w19_reunion:
		_apply_w19_reunion_surface(play_cut_cue)
		return
	if _is_w53_network_scene():
		_apply_w53_network_surface()
		return
	if _pending_after_result and _is_w57_medication_scene():
		_apply_w57_medication_result_surface()
		return
	if _pending_after_result and event_id == W82_HYUNSU_BUS and not _is_public_story_demo():
		_apply_w82_bus_result_surface()
		return
	if _pending_after_result and event_id == W132_RECKONING:
		_apply_w132_reckoning_result(play_cut_cue)
		return
	if event_id == W117_JAEHYUK_COUNTER:
		_apply_w117_counter_surface(play_cut_cue)
		return
	if _pending_after_result and event_id == M27_JAEHYUK_PITCH:
		_apply_m27_pitch_result_surface(play_cut_cue)
		return
	if _pending_after_result and _is_first_ktx_choice():
		_apply_first_ktx_result_surface(play_cut_cue)
		return
	if _pending_after_result and _is_w96_return_choice():
		_apply_w96_return_surface(play_cut_cue)
		return
	if _pending_after_result and _is_w220_cafe_choice():
		_apply_w220_cafe_surface(play_cut_cue)
		return
	if event_id == M23_PARENTS:
		_apply_m23_parents_surface()
		return
	var at_w4_locker := false
	var at_w234_boulevard := _is_w234_boulevard_result()
	var at_moveout_street := _pending_after_result and event_id == GOSHIWON_MOVEOUT \
		and _pending_result_choice_index == 0 and _story_source_paragraph_index(_para_index) >= 2
	if _pending_after_result and _current.has("locker_step") and event_id == W4_TEMPTATION and _pending_result_choice_index == 0:
		var at_station: bool = _current.locker_step == "station"
		if _story_source_paragraph_index(_para_index) >= (3 if at_station else 2):
			background_id = LOCKER.DOCK
		else:
			background_id = str(_current.background)
	elif _pending_after_result and event_id == W4_TEMPTATION \
			and _pending_result_choice_index == 1 and _result_location_cut_page >= 0:
		at_w4_locker = (_current.has("locker_step") or _story_source_paragraph_index(_para_index) == 1) \
			and _para_index < _result_location_cut_page
		background_id = "subway_station_coin_lockers" if at_w4_locker else "goshiwon_room"
	elif _pending_after_result and event_id == W234_SUMMIT:
		background_id = "gangnam_boulevard_winter_dusk" if at_w234_boulevard else str(_current.background)
	elif _pending_after_result and event_id == GOSHIWON_MOVEOUT:
		# Only the first reply crosses the entrance on the page. The other
		# branches remain in the hall until the separate new-home scene.
		background_id = GOSHIWON_MOVEOUT_STREET if at_moveout_street else "goshiwon_hallway"
	elif _pending_after_result and _uses_first_savings_bank_overview():
		# The choices can close, capture, or change the app. Return to the live
		# room rather than claiming the bank overview is still on the screen.
		background_id = _resolve_story_background_id("current_housing")
	elif _pending_after_result and event_id == M14_BANK_REVIEW:
		# The first two choices stay at the counter. Only the last result's
		# second authored paragraph leaves the bank (in every locale).
		var at_exit := _pending_result_choice_index == 2 \
			and _story_source_paragraph_index(_para_index) == 1
		background_id = "bank_loan_exit_day" if at_exit else "bank_loan_counter_day"
	elif _pending_after_result and event_id == YEAR_FIVE.APPLY:
		background_id = W177_WITHDRAWAL_CORRIDOR if _left_filing_counter() else YEAR_FIVE.APPLY_RETURN_BACKGROUND
		_refresh_activities_label()
	elif _pending_after_result and event_id == W177_SELF_REVIEW and _pending_result_choice_index == 2:
		# The confirmation stays in the room. Only the receipt is read outside.
		background_id = W177_WITHDRAWAL_CORRIDOR if _story_source_paragraph_index(_para_index) == 1 else "meeting"
	elif _pending_after_result and event_id == M03_JIYEON_CRASH:
		if _result_location_cut_page < 0 or _para_index < _result_location_cut_page:
			# On a cold result load the introduction has already happened, even
			# though the result has its own paragraph indices starting at zero.
			_maybe_reveal_event_cg(_event_cg_reveal_paragraph)
			return
		background_id = M03_CRASH_EXIT
	elif _pending_after_result and event_id == SINCHON_REUNION:
		var look_down_road := _pending_result_choice_index == 0 \
			and _story_source_paragraph_index(_para_index) == 3
		background_id = SINCHON_REUNION_HEADLIGHTS if look_down_road else SINCHON_REUNION_SEDAN
		# Result P0 follows the driver's exit even when restored from disk.
		# The distant-light insert is a POV shot, so it cannot show her portrait.
		_event_portrait_revealed = true
		if _portrait_frame.visible == look_down_road:
			_show_portrait(_resolved_story_surface_portrait_id(), look_down_road)
	if background_id.is_empty() or background_id == _event_background_id:
		return
	var path := ImageRegistry.get_background(background_id)
	if path.is_empty() or not ImageRegistry.has_texture(path):
		return
	if event_id == FIRST_SAVINGS_MILESTONE or (event_id == GOSHIWON_MOVEOUT and not play_cut_cue) \
			or (event_id == HYUNSU_EXAM_FAILURE and _pending_result_choice_index == 1 and not play_cut_cue):
		_finish_story_scene_transition()
	else:
		_begin_story_scene_transition("explicit_move")
	_bg_img.texture = ImageRegistry.load_texture(path)
	_event_background_id = background_id
	if event_id == M03_JIYEON_CRASH:
		# The exit shows the empty stretch ahead, not Jiyeon at the car.
		_current_uses_cg = false
		_event_cg_reveal_paragraph = 0
		_show_portrait("", true)
	elif event_id == W177_SELF_REVIEW:
		_show_portrait(_resolved_story_surface_portrait_id(), bool(_current.get("bg_focus", false)))
	_apply_story_surface_palette(false)
	_configure_living_scene()
	if event_id == LOCKER.OFFER and _current.has("locker_step") and background_id == LOCKER.DOCK:
		BGMPlayer.update_event_ambience({"background": background_id}, "", background_id)
	elif not page_locations.is_empty():
		# Let BGMPlayer keep a matching room tone through a closer shot.
		# A flat and a villa share a texture. Use the saved dwelling
		# to restore the correct sound on arrival.
		if returns_home:
			BGMPlayer.update_idle_ambience()
		else:
			# The dinner with his parents uses a quiet table in a restaurant
			# whose default track is a loud after-work gathering.
			var shot := StoryConversationShot.shot_id(_dialogue_section(),
				_story_source_paragraph_index(_para_index), background_id)
			BGMPlayer.update_event_ambience({"background": background_id}, shot, background_id)
	elif at_w4_locker or at_w234_boulevard or at_moveout_street:
		# These moving results leave a room whose explicit contract would
		# otherwise win over the destination profile. Keep the original score.
		BGMPlayer.clear_ambience_immediate()
		# The no-call branch exits mid-paragraph. A source-paragraph cue would
		# play in the office, and a restore or language switch must not replay it.
		if play_cut_cue and at_w234_boulevard:
			AudioManager.play("traffic_pass", -10.0)
	else:
		BGMPlayer.update_event_ambience(_current, "", background_id)

func _apply_w188_ktx_result(event_id: String, live_advance: bool) -> void:
	# The platform result starts on the train. The meeting result first
	# leaves the signature blank; only the second authored paragraph boards.
	var onboard := _pending_after_result and ( \
		(_pending_result_choice_index == 0 \
			and (event_id == W188_PLATFORM or _story_source_paragraph_index(_para_index) == 1)) \
		or (event_id == W188_PLATFORM and _pending_result_choice_index == 2))
	if not onboard and _event_background_id != W188_NIGHT_KTX:
		return
	var destination: String = W188_NIGHT_KTX if onboard else str(_current.get("background", ""))
	var surface_changed := destination != _event_background_id
	if surface_changed:
		var texture := ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		if texture == null:
			return
		if live_advance:
			_begin_story_scene_transition("explicit_move")
		else:
			_finish_story_scene_transition()
		_bg_img.texture = texture
		_event_background_id = destination
	# A locale switch can restore the event's base presentation while keeping
	# the same background. The authored source must still own this context.
	var presentation_changed := str(_current_presentation.get("scene_location", "")) != destination
	if surface_changed or presentation_changed:
		_current_presentation = DataRegistry.get_story_presentation(event_id).duplicate(true)
		if onboard:
			_current_presentation["channel"] = "narration"
			_current_presentation["scene_location"] = destination
			_current_presentation["portrait_role"] = "none"
			_current_presentation["participants"] = ["player"]
			_current_presentation.erase("expected_portrait")
		_show_portrait(_resolved_story_surface_portrait_id(), bool(_current.get("bg_focus", false)))
	if surface_changed:
		_apply_story_surface_palette(false)
		_configure_living_scene()
		if not onboard and str(_direction.get("amb", "")) != "cut":
			BGMPlayer.update_event_ambience(_current, "", destination)
	if onboard:
		BGMPlayer.set_ambience("ktx_rail", false)
		BGMPlayer.set_season_ambience("")

func _apply_w192_rooftop_door(is_inside: bool, live_advance: bool) -> void:
	# Writing the date is still outdoors. The closing sentence is seen and
	# heard from the other side of the same door, without ending the score.
	var destination := W192_DOOR_INSIDE if is_inside else W192_ROOFTOP
	var changed := destination != _event_background_id
	if changed:
		var texture := ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		if texture == null:
			return
		if live_advance:
			_begin_story_scene_transition("explicit_move")
		else:
			_finish_story_scene_transition()
		_bg_img.texture = texture
		_event_background_id = destination
	if changed or (is_inside and _current_presentation.get("scene_location", "") != destination):
		_current_presentation = DataRegistry.get_story_presentation(str(_current.get("id", ""))).duplicate(true)
		if is_inside:
			_current_presentation["channel"] = "narration"
			_current_presentation["scene_location"] = destination
			_current_presentation["portrait_role"] = "none"
			_current_presentation["participants"] = ["player"]
		_show_portrait(_resolved_story_surface_portrait_id(), bool(_current.get("bg_focus", false)))
	if changed:
		_apply_story_surface_palette(false)
		_configure_living_scene()
	if is_inside:
		BGMPlayer.clear_ambience_immediate()
		if changed and live_advance:
			AudioManager.play("door_latch", -10.0)
	elif BGMPlayer._current_ambience_key != "winter":
		BGMPlayer.update_event_ambience(_current, "", destination)

func _apply_w19_reunion_surface(live_advance: bool) -> void:
	var arrived := _pending_after_result or _showing_choices \
		or (_result_location_cut_page >= 0 and _para_index >= _result_location_cut_page)
	var destination := "pojangmacha" if arrived else ""
	if destination == _event_background_id:
		return
	var texture: Texture2D = null
	if arrived:
		texture = ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		if texture == null:
			return
	if live_advance:
		_begin_story_scene_transition("time_cut")
	else:
		_finish_story_scene_transition()
	_event_background_id = destination
	_event_portrait_revealed = arrived
	_bg_img.texture = texture
	_show_portrait(_resolved_event_portrait_id() if arrived else "", not arrived)
	_apply_story_surface_palette(false)
	_configure_living_scene()

func _is_w53_network_scene() -> bool:
	return str(_current.get("id", "")) == W53_SANGCHUL_NETWORK and not _is_public_story_demo()

func _is_w53_invitation(source: int) -> bool:
	return not _pending_after_result and not _showing_choices and source == 0 \
		and not _known_flag_condition_matches("sangchul_truth_known")

func _apply_w53_network_surface() -> void:
	var source := _story_source_paragraph_index(_para_index)
	var invitation := _is_w53_invitation(source)
	var departure := _pending_after_result and _pending_result_choice_index == 1 and source >= 1
	var destination := "" if invitation or departure else W53_PRIVATE_DINING
	var portrait_revealed := not invitation
	if destination == _event_background_id and portrait_revealed == _event_portrait_revealed:
		return
	var texture: Texture2D = null
	if not destination.is_empty():
		var path := str(ImageRegistry.BACKGROUNDS.get(destination, ""))
		if not path.is_empty() and ImageRegistry.has_texture(path):
			texture = ImageRegistry.load_texture(path)
		if texture == null:
			destination = ""
	_finish_story_scene_transition()
	_event_background_id = destination
	_bg_img.texture = texture
	if portrait_revealed != _event_portrait_revealed:
		_event_portrait_revealed = portrait_revealed
		_show_portrait(_resolved_story_surface_portrait_id(), not portrait_revealed)
	_apply_story_surface_palette(false)
	_configure_living_scene()
	if destination.is_empty():
		BGMPlayer.clear_ambience_immediate()
	else:
		BGMPlayer.update_event_ambience(_current, "", destination)

func _is_w57_medication_scene() -> bool:
	return str(_current.get("id", "")) == W57_FATHER_MEDICATION and not _is_public_story_demo()

func _apply_w57_medication_result_surface() -> void:
	var source := _story_source_paragraph_index(_para_index)
	var destination := W57_TRANSFER_PASSAGE
	if source > 0:
		if _pending_result_choice_index == 1:
			if source == 1:
				# The arrival and boarding sentence is still between places.
				# Show the occupied interior only once the journey is underway.
				destination = W57_COMMUTER_CAR if _result_location_cut_page >= 0 \
					and _para_index >= _result_location_cut_page else ""
			elif source == 2:
				destination = _resolve_story_background_id("current_housing")
		elif _pending_result_choice_index == 2:
			if source == 1:
				destination = W57_CHANGWON_GATE if _result_location_cut_page >= 0 \
					and _para_index >= _result_location_cut_page else ""
			elif source == 2:
				destination = W57_MEDICATION_TABLE
	if destination != _event_background_id:
		var texture: Texture2D = null
		if not destination.is_empty():
			var path := str(ImageRegistry.BACKGROUNDS.get(destination, ""))
			if not path.is_empty() and ImageRegistry.has_texture(path):
				texture = ImageRegistry.load_texture(path)
			if texture == null:
				destination = ""
		_finish_story_scene_transition()
		_event_background_id = destination
		_bg_img.texture = texture
		if _pending_result_choice_index == 2:
			# Rebind the reply and arrival even within one source paragraph.
			_refresh_story_paragraph_presentation(source)
			_show_portrait(_resolved_story_surface_portrait_id())
		_apply_story_surface_palette(false)
		_configure_living_scene()
	if _pending_result_choice_index == 1:
		BGMPlayer.update_event_ambience(_current, "", _event_background_id)


func _w82_bus_phone_replies() -> bool:
	return _pending_result_choice_index == 1 and _result_location_cut_page >= 0 \
		and _para_index < _result_location_cut_page

func _apply_w161_transport_surface() -> void:
	var source := _story_source_paragraph_index(_para_index)
	var destination := W57_COMMUTER_CAR
	if _pending_after_result:
		# Leaving the train, the consultation and later payment are distinct.
		destination = ""
		if _pending_result_choice_index == 0:
			if source == 0:
				destination = W161_PLATFORM_BENCH
			elif source in [1, 2]:
				destination = W161_EXAM_ROOM
			elif source == 3:
				destination = W161_OUTPATIENT_CASHIER
		elif _pending_result_choice_index == 1:
			# Settling the bill is from the same table, after the soup is gone.
			if source in [0, 1, 2]:
				destination = W161_BAEKBAN_MEAL
			elif source == 3:
				destination = W161_BAEKBAN_EMPTY
		elif _pending_result_choice_index == 2:
			if source == 0:
				destination = W161_STOPPED_CAR
			elif source == 1:
				# The coffee paragraph establishes the station shop; the later
				# schedule and reflection do not establish a physical location.
				destination = W161_STATION_SHOP
	elif source == 5 and _story_source_paragraph_count() == 6:
		# Only the default intro reaches the explicit opening of the doors.
		# The five-paragraph remembered variants finish in the moving car.
		destination = W161_STOPPED_CAR
	if destination != _event_background_id:
		var texture: Texture2D = null if destination.is_empty() \
			else ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		_finish_story_scene_transition()
		_bg_img.texture = texture
		_event_background_id = destination if texture != null else ""
		_apply_story_surface_palette(false)
		_configure_living_scene()
	BGMPlayer.update_event_ambience(_current, "", _event_background_id)

func _apply_w164_intake_surface(play_cut_cue: bool) -> void:
	var at_intake := _story_source_paragraph_index(_para_index) == 1 \
		or (_result_location_cut_page >= 0 and _para_index >= _result_location_cut_page)
	var destination := W164_NIGHT_INTAKE if at_intake else _resolve_story_background_id("current_housing")
	if destination != _event_background_id:
		var texture := ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		if texture == null:
			return
		if play_cut_cue:
			_begin_story_scene_transition("explicit_move")
		else:
			_finish_story_scene_transition()
		_event_background_id = destination
		_bg_img.texture = texture
		_apply_story_surface_palette(false)
		_configure_living_scene()
	if at_intake:
		# The quiet outpatient room tone must not inherit home or generic crowds.
		if BGMPlayer._current_ambience_key != "hospital":
			BGMPlayer.clear_ambience_immediate()
		BGMPlayer._stop_season_ambience_immediate()
		BGMPlayer.set_ambience("hospital", false)
	elif BGMPlayer._current_ambience_key == "hospital":
		BGMPlayer.clear_ambience_immediate()
		BGMPlayer.update_event_ambience(_current, "", destination)

func _is_w181_intake_result() -> bool:
	return _pending_after_result and _pending_result_choice_index == 1 \
		and YEAR_FOUR.is_hospital_bill(_current)

func _apply_w181_intake_surface(live_advance: bool) -> void:
	# The taxi/arrival summary does not own a taxi interior or an audible ward.
	# An unknown translated/modded boundary also stays unlocated.
	var at_intake := _result_location_cut_page >= 0 and _para_index >= _result_location_cut_page
	var destination := W164_NIGHT_INTAKE if at_intake else ""
	if destination != _event_background_id:
		var texture: Texture2D = null if destination.is_empty() \
			else ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		if texture != null and live_advance:
			_begin_story_scene_transition("explicit_move")
		else:
			_finish_story_scene_transition()
		_event_background_id = destination if texture != null else ""
		_bg_img.texture = texture
		_apply_story_surface_palette(false)
		_configure_living_scene()
		# The player portrait would cover the actual waiting chairs on the right.
		_show_portrait(_resolved_story_surface_portrait_id())
	if _event_background_id.is_empty():
		BGMPlayer.clear_ambience_immediate()
	else:
		if BGMPlayer._current_ambience_key != "hospital":
			BGMPlayer.clear_ambience_immediate()
		BGMPlayer._stop_season_ambience_immediate()
		BGMPlayer.set_ambience("hospital", false)

func _is_w185_departure_result() -> bool:
	return _pending_after_result and _pending_result_choice_index == 0 \
		and str(_current.get("id", "")) == W185_FATHER_CRISIS

func _apply_w185_departure_surface(in_taxi: bool) -> void:
	# Only the last taxi sentence leaves home. No sourced taxi picture or
	# recording is established here, and the train/ward has not been reached.
	var destination := "" if in_taxi else _resolve_story_background_id("current_housing")
	if destination != _event_background_id:
		var texture: Texture2D = null if in_taxi \
			else ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		_finish_story_scene_transition()
		_event_background_id = destination if texture != null else ""
		_bg_img.texture = texture
		_apply_story_surface_palette(false)
		_configure_living_scene()
		if not in_taxi and texture != null and str(_direction.get("amb", "")) != "cut":
			BGMPlayer.update_event_ambience(_current, "", destination)
	if in_taxi:
		BGMPlayer.clear_ambience_immediate()

func _apply_w185_contact_presentation(in_taxi: bool) -> void:
	# The ward's opening alert is a text. Only choice 1 dials the ward; the
	# taxi cut shares a source paragraph with a reply but not its channel.
	_current_presentation = DataRegistry.get_story_presentation(W185_FATHER_CRISIS).duplicate(true)
	if in_taxi:
		_current_presentation["channel"] = "narration"
		_current_presentation["participants"] = ["player"]
		_current_presentation.erase("state")
		_current_presentation.erase("remote_actor")
		_current_presentation.erase("remote_location")
		_current_presentation.erase("scene_location")
		_current_presentation.erase("expected_background")
	elif _pending_after_result:
		var source := _story_source_paragraph_index(_para_index)
		if _pending_result_choice_index == 1:
			_current_presentation["channel"] = "phone"
			_current_presentation["state"] = "connected"
			if source >= 1:
				_current_presentation["remote_actor"] = "father"
		elif source == 0:
			_current_presentation["state"] = "sent"
			if _pending_result_choice_index == 0:
				# The cancellation goes to the day's contact, not the ward.
				_current_presentation.erase("remote_actor")
				_current_presentation.erase("remote_location")
	_update_communication_badge(str(_current_presentation.get("channel", "")),
		str(_current_presentation.get("state", "")))

func _sync_w174_tunnel_panes() -> void:
	if _story_bg_material == null:
		return
	# A substitute carriage can have a different window layout. The matte is
	# registered against the built-in image, not against the generic train ID.
	var tunnel: bool = _bg_img.texture != null and _bg_img.texture.resource_path == W174_CARRIAGE_PATH \
		and (_pending_after_result or _showing_choices or _story_source_paragraph_index(_para_index) == 2)
	if tunnel and _story_bg_material.get_shader_parameter("pane_overlay") == null:
		var panes := load(W174_PANE_OVERLAY_PATH) as Texture2D
		if panes == null:
			return
		_story_bg_material.set_shader_parameter("pane_overlay", panes)
	_story_bg_material.set_shader_parameter("pane_overlay_enabled", tunnel)

func _is_w167_family_table(event_id: String) -> bool:
	return event_id in [W167_DAEUN_TABLE, W167_UNATTACHED_TABLE, W167_LATE_TABLE] \
		or (event_id == _current.get("id") and "family_partner" in _current.get("tags", []))

func _apply_w167_family_table_surface() -> void:
	var event_id := str(_current.get("id", ""))
	var home := _resolve_story_background_id("current_housing")
	var destination := "" if event_id == W167_DAEUN_TABLE else home
	if _pending_after_result:
		var source := _story_source_paragraph_index(_para_index)
		var past_cut := _result_location_cut_page >= 0 and _para_index >= _result_location_cut_page
		match event_id:
			W167_DAEUN_TABLE:
				if (_pending_result_choice_index == 0 and past_cut) \
						or (_pending_result_choice_index == 1 and source == 1):
					destination = W167_RESTAURANT
			W167_UNATTACHED_TABLE:
				if _pending_result_choice_index == 0:
					destination = W167_RESTAURANT
				elif past_cut or _result_location_cut_page < 0:
					# The worksite and journey are never identified by the prose.
					destination = ""
			W167_LATE_TABLE:
				if _pending_result_choice_index == 0:
					# The first sentence includes the taxi ride; the venue starts at arrival.
					destination = W167_RESTAURANT if past_cut else ""
			_:
				# The booking and text exchange happen at home. Only the next
				# paragraph places Minjun at dinner or at the unnamed job site.
				if source > 0:
					destination = W167_RESTAURANT if _pending_result_choice_index in [0, 1] else ""
	if destination != _event_background_id:
		var texture: Texture2D = null if destination.is_empty() \
			else ImageRegistry.load_texture(ImageRegistry.get_background(destination))
		_finish_story_scene_transition()
		_bg_img.texture = texture
		_event_background_id = destination if texture != null else ""
		_apply_story_surface_palette(false)
		_configure_living_scene()
	if _event_background_id.is_empty() or _event_background_id == W167_RESTAURANT:
		BGMPlayer.clear_ambience_immediate()
	else:
		if BGMPlayer._current_ambience_key != "apartment":
			BGMPlayer.clear_ambience_immediate()
		BGMPlayer._stop_season_ambience_immediate()
		BGMPlayer.set_ambience("apartment", false)

func _apply_w132_reckoning_result(play_cut_cue: bool) -> void:
	var at_stairs := _is_w132_stair_result()
	var destination := W132_CAFE_STAIRS if at_stairs else "cafe"
	_refresh_story_paragraph_presentation(_story_source_paragraph_index(_para_index))
	if destination == _event_background_id:
		return
	var texture := ImageRegistry.load_texture(ImageRegistry.get_background(destination))
	if texture == null:
		return
	if play_cut_cue:
		_begin_story_scene_transition("explicit_move")
	_bg_img.texture = texture
	_event_background_id = destination
	_apply_story_surface_palette(false)
	_configure_living_scene()
	_show_portrait(_resolved_story_surface_portrait_id())
	if at_stairs and play_cut_cue:
		AudioManager.play("footsteps_hall", -7.0)

func _w82_bus_result_background(source: int) -> String:
	if _pending_result_choice_index != 0:
		return _resolve_story_background_id("current_housing")
	if source == 0 and _result_location_cut_page >= 0 and _para_index >= _result_location_cut_page:
		return W82_TERMINAL
	if source == 1:
		return W82_COACH_DEPARTS
	# The taxi and the way back don't identify a lasting location or vehicle interior.
	return ""

func _apply_w82_bus_result_surface() -> void:
	var source := _story_source_paragraph_index(_para_index)
	var destination := _w82_bus_result_background(source)
	var changed := destination != _event_background_id
	if changed:
		var texture: Texture2D = null
		var path := str(ImageRegistry.BACKGROUNDS.get(destination, ""))
		if not path.is_empty() and ImageRegistry.has_texture(path):
			texture = ImageRegistry.load_texture(path)
		_finish_story_scene_transition()
		_event_background_id = destination if texture != null else ""
		_bg_img.texture = texture
		_apply_story_surface_palette(false)
		_configure_living_scene()
	_refresh_story_paragraph_presentation(source)
	var new_portrait := _resolved_story_surface_portrait_id()
	if changed or _portrait_remote_inset != _w82_bus_phone_replies() \
			or _portrait_frame.visible != (not new_portrait.is_empty()):
		_show_portrait(new_portrait)
	BGMPlayer.clear_ambience_immediate()

func _w117_counter_background() -> String:
	var source := _story_source_paragraph_index(_para_index)
	if not _pending_after_result:
		return "meeting" if source >= 2 else ""
	match _pending_result_choice_index:
		0:
			# A missing localized anchor must not depict the arrest as witnessed.
			return W117_POLICE_RECEPTION if source == 0 and _result_location_cut_page >= 0 \
				and _para_index < _result_location_cut_page else ""
		1:
			return "meeting" if source == 0 else ""
		2:
			return "meeting"
	return ""

func _apply_w117_counter_surface(live_advance: bool, force_refresh: bool = false) -> void:
	var destination := _w117_counter_background()
	if not force_refresh and destination == _event_background_id:
		return
	var texture: Texture2D = null
	if not destination.is_empty():
		# A protected choice cut must never turn a missing exact asset into
		# ImageRegistry's generic goshiwon fallback.
		var path := str(ImageRegistry.BACKGROUNDS.get(destination, ""))
		if not path.is_empty() and ImageRegistry.has_texture(path):
			texture = ImageRegistry.load_texture(path)
		if texture == null:
			destination = ""
	if live_advance:
		_begin_story_scene_transition("explicit_move" if destination == W117_POLICE_RECEPTION else "time_cut")
	else:
		_finish_story_scene_transition()
	_event_background_id = destination
	_bg_img.texture = texture
	var at_meeting := destination == "meeting"
	_show_portrait(_resolved_event_portrait_id() if at_meeting else "", not at_meeting)
	_apply_story_surface_palette(false)
	_configure_living_scene()
	if at_meeting:
		BGMPlayer.update_event_ambience(_current, "", destination)
	else:
		# Retain the authored score, but no music cue or place mix is inferred.
		BGMPlayer.clear_ambience_immediate()

func _is_first_ktx_choice() -> bool:
	return not _current.has("family_pages") and str(_current.get("id", "")) == M23_MOTHER_CALL and _pending_result_choice_index == 0

func _is_m27_pitch_home_result() -> bool:
	if _current.has("deadline"):
		return false
	if not _pending_after_result or str(_current.get("id", "")) != M27_JAEHYUK_PITCH:
		return false
	var source_index := _story_source_paragraph_index(_para_index)
	return (_pending_result_choice_index == 0 and source_index >= 1) \
		or (_pending_result_choice_index == 2 and (source_index >= 1 \
			or (_result_location_cut_page >= 0 and _para_index >= _result_location_cut_page)))

func _apply_m27_pitch_result_surface(live_advance: bool) -> void:
	if not _is_m27_pitch_home_result():
		# A restored hotel result follows the reveal even on its own page zero.
		_maybe_reveal_event_cg(_event_cg_reveal_paragraph, live_advance)
		# A cold load starts no place audio until the saved page resolves.
		BGMPlayer.update_event_ambience(_current, _event_cg_id, _event_background_id)
		return
	var destination := _resolve_story_background_id("current_housing")
	if destination == _event_background_id:
		return
	var texture := ImageRegistry.load_texture(ImageRegistry.get_background(destination))
	if texture == null:
		return
	if live_advance:
		_begin_story_scene_transition("time_cut")
	else:
		_finish_story_scene_transition()
	_bg_img.texture = texture
	_event_background_id = destination
	_current_uses_cg = false
	_event_cg_id = ""
	_event_cg_path = ""
	_event_cg_reveal_paragraph = 0
	_show_portrait("", true)
	_apply_story_surface_palette(false)
	_configure_living_scene()
	# The hotel event's base and crowd must not follow Minjun. Its score may.
	BGMPlayer.clear_ambience_immediate()
	BGMPlayer.set_ambience("apartment", false)

func _is_w96_return_choice() -> bool:
	return not _current.has("family_pages") and str(_current.get("id", "")) == W96_FATHER_VISIT and _pending_result_choice_index == 3

func _is_w96_station_result() -> bool:
	return _pending_after_result and _is_w96_return_choice() \
		and _result_location_cut_page >= 0 and _para_index >= _result_location_cut_page

func _apply_w96_return_surface(live_advance: bool) -> void:
	var at_station := _is_w96_station_result()
	var destination := W96_STATION_ARRIVAL if at_station else "hospital"
	if not at_station:
		# On a cold corridor result no ambience was started before the page resolved.
		BGMPlayer.update_event_ambience(_current, "", destination)
	if destination == _event_background_id:
		return
	var texture := ImageRegistry.load_texture(ImageRegistry.get_background(destination))
	if texture == null:
		return
	if live_advance:
		_begin_story_scene_transition("time_cut")
	else:
		_finish_story_scene_transition()
	_bg_img.texture = texture
	_event_background_id = destination
	_apply_story_surface_palette(false)
	_refresh_story_paragraph_presentation(_story_source_paragraph_index(_para_index))
	_configure_living_scene()
	if at_station:
		# End the hospital's location sounds, not the continuous authored score.
		BGMPlayer.clear_ambience_immediate()

func _is_w220_cafe_choice() -> bool:
	return str(_current.get("id", "")) == W220_DEBT_MEMORY and _pending_result_choice_index == 1

func _apply_w220_cafe_surface(live_advance: bool) -> void:
	var arrived := _result_location_cut_page >= 0 and _para_index >= _result_location_cut_page
	var destination := "cafe" if arrived else _resolve_story_background_id("current_housing")
	if destination != _event_background_id:
		var path := str(ImageRegistry.BACKGROUNDS.get(destination, ""))
		if path.is_empty() or not ImageRegistry.has_texture(path):
			return
		var texture := ImageRegistry.load_texture(path)
		if texture == null:
			return
		if live_advance:
			_begin_story_scene_transition("time_cut")
		else:
			_finish_story_scene_transition()
		_bg_img.texture = texture
		_event_background_id = destination
		_apply_story_surface_palette(false)
		_configure_living_scene()
	if arrived:
		# The generic cafe mix is a bar and pub crowd. Keep only the existing score.
		BGMPlayer.clear_ambience_immediate()
	else:
		BGMPlayer.update_event_ambience(_current, "", destination)

func _apply_first_ktx_result_surface(live_advance: bool) -> void:
	var stage := _first_ktx_stage(_para_index)
	var destination := _resolve_story_background_id("current_housing")
	if stage == 1:
		destination = M23_FIRST_KTX_STATION
	elif stage == 2:
		destination = M23_FIRST_KTX_CABIN
	if stage == 0:
		# Also starts the room tone when a cold result resumes at the booking.
		BGMPlayer.update_event_ambience(_current, "", destination)
	if destination == _event_background_id:
		return
	var texture := ImageRegistry.load_texture(ImageRegistry.get_background(destination))
	if texture == null:
		return
	if live_advance:
		_begin_story_scene_transition("explicit_move")
	else:
		_finish_story_scene_transition()
	_bg_img.texture = texture
	_event_background_id = destination
	_apply_story_surface_palette(false)
	_refresh_story_paragraph_presentation(0)
	_configure_living_scene()
	if stage > 0:
		# Do not carry room tone (or fading music) outside. No substitute rail audio.
		BGMPlayer.clear_ambience_immediate()
		BGMPlayer.enter_ambient_bed(0.0)

func _apply_m23_parents_surface() -> void:
	var source_index := _story_source_paragraph_index(_para_index)
	var after_sentence_cut := _result_location_cut_page >= 0 \
		and _para_index >= _result_location_cut_page
	var destination := M23_STATION
	var have_entered_home := false
	if _pending_after_result:
		if _pending_result_choice_index == 0:
			destination = "restaurant" if source_index == 0 else M23_STATION_GATE
		elif source_index > 0:
			destination = _resolve_story_background_id("current_housing")
			have_entered_home = true
		else:
			destination = M23_FOOD_BAG if after_sentence_cut else "restaurant"
	elif _showing_choices or source_index == _story_source_paragraph_count() - 1:
		destination = "restaurant"
	elif source_index == 0 and after_sentence_cut:
		destination = _resolve_story_background_id("current_housing")
	if destination == _event_background_id:
		return
	var path := ImageRegistry.get_background(destination)
	if path.is_empty() or not ImageRegistry.has_texture(path):
		return
	var was_food_bag := _event_background_id == M23_FOOD_BAG
	if str(_pending_restore_context.get("event_id", "")) == M23_PARENTS:
		# Resume directly at the saved place; don't dissolve from the opening station.
		_finish_story_scene_transition()
	else:
		_begin_story_scene_transition("explicit_move")
	_bg_img.texture = ImageRegistry.load_texture(path)
	_event_background_id = destination
	_apply_story_surface_palette(false)
	# This is a close-up from his viewpoint, not a shot of Minjun in the vehicle.
	if destination == M23_FOOD_BAG or was_food_bag:
		_show_portrait(_resolved_story_surface_portrait_id())
	_configure_living_scene()
	BGMPlayer.clear_ambience_immediate()
	if have_entered_home:
		# A neutral room recording, not the fridge/human/weather of idle housing.
		BGMPlayer.set_ambience("apartment", false)

func _maybe_reveal_event_cg(paragraph_index: int, animate := true) -> void:
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		return
	# Don't start the store's soundscape in the player's room.
	if _current.get("id") == preload("res://systems/DaeunStore.gd").OPENING and not _pending_after_result and _event_cg_id.is_empty() \
			and paragraph_index >= _event_cg_reveal_paragraph:
		_event_cg_id = _current.cg
		_event_cg_path = ImageRegistry.get_cg(_event_cg_id)
	if _current_uses_cg or _event_cg_path.is_empty():
		return
	if _event_cg_reveal_paragraph <= 0 or paragraph_index < _event_cg_reveal_paragraph:
		return
	if not ImageRegistry.has_texture(_event_cg_path):
		return
	_current_uses_cg = true
	if not _read_only_replay:
		MetaProgression.record_cg_unlocked(_event_cg_id)
	# The ledger has already landed on the prior result paragraph. Once the
	# authored CG opens, release the middle of the frame to its acting/object.
	_clear_result_record_card()
	var reveal_mode := (
		"finale"
		if DataRegistry.get_scene_direction_event_intent(
			str(_current.get("id", ""))) == "finale"
		else "time_cut")
	if animate:
		_begin_story_scene_transition(reveal_mode)
	if is_instance_valid(_wedding_lights_out) and _wedding_lights_out.visible:
		if _story_scene_transition_active:
			_set_wedding_lights_out(true, true)
			_wedding_lights_out_handoff = true
		else:
			_set_wedding_lights_out(false, true)
	_bg_img.texture = ImageRegistry.load_texture(_event_cg_path, _story_visual_turn())
	_apply_story_surface_palette(true)
	_configure_living_scene()
	BGMPlayer.update_event_ambience(_current, _event_cg_id)
	_show_portrait(_resolved_story_surface_portrait_id(), true)
	if _hud_panel != null and is_instance_valid(_hud_panel):
		_hud_panel.visible = false

func _maybe_reveal_event_portrait(paragraph_index: int) -> void:
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		return
	if _event_portrait_revealed or _current_uses_cg:
		return
	if _event_portrait_reveal_paragraph <= 0 or paragraph_index < _event_portrait_reveal_paragraph:
		return
	_event_portrait_revealed = true
	_show_portrait(_resolved_event_portrait_id(), bool(_current.get("bg_focus", false)))

func _configure_portrait_presentation() -> void:
	_bust_width = 0
	var channel := str(_current_presentation.get("channel", "in_person"))
	var portrait_role := str(_current_presentation.get("portrait_role", "present"))
	_portrait_remote_inset = portrait_role == "remote" and channel in [
		"phone", "video_call", "message", "memory"
	]
	_portrait_target_alpha = 0.80 if channel == "memory" else 1.0

	_portrait_frame.offset_left = _portrait_base_left()
	_portrait_frame.offset_right = _portrait_base_right()
	_portrait_frame.offset_top = REMOTE_PORTRAIT_OFFSET_TOP if _portrait_remote_inset else PORTRAIT_OFFSET_TOP
	_portrait_frame.offset_bottom = REMOTE_PORTRAIT_OFFSET_BOTTOM if _portrait_remote_inset else PORTRAIT_OFFSET_BOTTOM
	if not _portrait_remote_inset and _wide_prop:
		_portrait_frame.offset_bottom = UMBRELLA_BOTTOM
		_portrait_frame.offset_top = UMBRELLA_BOTTOM - UMBRELLA_WIDTH * 4.0 / 3.0
	_portrait_frame.scale = Vector2.ONE

	var frame_style := StyleBoxFlat.new()
	if _portrait_remote_inset:
		frame_style.bg_color = Color("#080b10", 0.90)
		frame_style.border_color = Color("#718198", 0.78)
		frame_style.set_border_width_all(1)
		frame_style.border_width_left = 3
		frame_style.set_corner_radius_all(6)
		frame_style.set_content_margin_all(5)
	else:
		frame_style.bg_color = Color(0, 0, 0, 0)
		frame_style.set_border_width_all(0)
		frame_style.shadow_size = 0
		frame_style.set_corner_radius_all(0)
		frame_style.set_content_margin_all(0)
	_portrait_frame.add_theme_stylebox_override("panel", frame_style)
	_update_communication_badge(channel, str(_current_presentation.get("state", "")))

func _w133_listing_is_public(event: Dictionary) -> bool:
	# Interrupted results and gallery visits belong to the route originally
	# shown, even if an old build paid for a referral on a now-closed route.
	if _pending_after_result and _pending_result_choice_index >= 0:
		return _pending_result_choice_index in [3, 4]
	if not _read_only_replay and _pending_restore_context.get("event_id") == W133_LISTING \
			and _pending_restore_context.get("phase") == "result":
		# JSON numbers come back as floats; compare values, not Array[int]
		# membership. Don't truncate a malformed fractional index to a real one.
		var saved: Variant = _pending_restore_context.get("pending_result_choice_index", -1)
		return typeof(saved) in [TYPE_INT, TYPE_FLOAT] and (saved == 3 or saved == 4)
	if _read_only_replay:
		return _gallery_choice_was_visible(W133_LISTING, 3)
	var choices: Array = event.get("choices", [])
	return choices.size() == 5 and GameState.choice_available(event, choices[3])

func _initial_story_presentation(event: Dictionary) -> Dictionary:
	if event.get(JIYEON_SPEECH.CALL, false):
		return JIYEON_SPEECH.article_presentation()
	if event.has("family_pages"):
		return DOOR_VIEW.cut(event,false,0)
	if event.has("autumn_pages"):
		return AUTUMN_STAGE.cut(event, -1, 0)
	if event.has("trip_replies"):
		return TRIP.cut(event, -1, 0)
	if event.has("reunion_replies"):
		if event.reunion_replies.length() in [0, REUNION.LAST]:
			return {"channel": "narration", "participants": ["player"], "portrait_role": "none"}
		return {"channel": "in_person", "participants": ["player", "jaehyuk"], "portrait_role": "present"}
	var tags: Array = event.get("tags", [])
	if "year_close" in tags and "year4" in tags and "jiyeon" in tags:
		return {"channel": "video_call", "participants": ["player", "jiyeon"],
			"portrait_role": "remote", "remote_actor": "jiyeon", "remote_location": "busan"}
	if event.get("id") == LATER_OUTINGS.JIYEON_DEPARTURE and _at_departure_gate():
		return {"channel": "in_person", "participants": ["player", "jiyeon"], "portrait_role": "present", "scene_location": M23_STATION}
	var event_id := str(event.get("id", ""))
	var presentation := DataRegistry.get_story_presentation(event_id)
	if event_id != W133_LISTING or not _w133_listing_is_public(event):
		return presentation
	var local := presentation.duplicate(true)
	local["channel"] = "narration"
	for key in ["remote_actor", "remote_location", "state"]:
		local.erase(key)
	return local

func _w112_call_presentation(source_paragraph_index: int, result_phase: bool) -> Dictionary:
	var presentation := DataRegistry.get_story_presentation(W112_FATHER_CALL).duplicate(true)
	# The first prose paragraph includes preparation (and only ends with the dial
	# on receipt variants). The connected call starts with Father's answer in P1.
	# The apology and the appointment both return to Minjun after the call.
	if (not result_phase and source_paragraph_index == 0) \
			or (result_phase and _pending_result_choice_index in [1, 2] and source_paragraph_index >= 2):
		presentation["channel"] = "internal"
		presentation.erase("state")
		presentation.erase("remote_actor")
		presentation.erase("remote_location")
	return presentation

func _w205_minseo_hung_up(source: int) -> bool:
	return str(_current.get("id", "")) == W205_MINSEO_CALL and _pending_after_result \
		and _pending_result_choice_index == 0 and source >= 1

func _draw_shuttle_window() -> void:
	var window_size := _shuttle_window.size
	var pillar := PackedVector2Array([
		Vector2(window_size.x * 0.77, 0), Vector2(window_size.x * 0.80, 0),
		Vector2(window_size.x * 0.91, window_size.y), Vector2(window_size.x * 0.87, window_size.y)])
	_shuttle_window.draw_rect(Rect2(Vector2.ZERO, window_size), Color(0.06, 0.14, 0.17, 0.20))
	_shuttle_window.draw_colored_polygon(pillar, Color("#15181e"))
	_shuttle_window.draw_line(pillar[1], pillar[2], Color("#68717a"), 2.0, true)
	_shuttle_window.draw_rect(Rect2(0, 0, window_size.x, window_size.y * 0.055), Color("#1a1a1a"))


func _sync_shuttle_window(source_paragraph_index: int) -> void:
	var event_id := str(_current.get("id", ""))
	if is_instance_valid(_shuttle_window):
		_shuttle_window.visible = event_id in ["habit_casino_trip", "habit_casino_regular"] \
				and not _pending_after_result and source_paragraph_index == 0


func _cash_slip_blocks_advance() -> bool:
	return is_instance_valid(_cash_slip) and _cash_slip.remaining > 0.0


func _sync_story_cash_slip(source_index: int) -> void:
	if not is_instance_valid(_cash_slip):
		return
	# Read the settled choice, including contingent payments. Reopening a
	# result or returning from trading must never recalculate it from the wallet.
	if _read_only_replay or not _pending_after_result or GameState.event_log.is_empty() \
			or _paragraph_source_indices.is_empty() or source_index != _paragraph_source_indices.back():
		_cash_slip.clear()
		return
	var entry: Dictionary = GameState.event_log.back()
	var event_id := str(_current.get("id", ""))
	var left_counter := event_id == W8_FALLOUT and _pending_result_choice_index == 0
	if entry.get("event_id") != event_id or entry.get("turn") != GameState.turn \
			or entry.get("choice_index") != _pending_result_choice_index \
			or ((event_id == W4_TEMPTATION or left_counter) and _result_location_cut_page >= 0 \
				and _para_index >= _result_location_cut_page):
		_cash_slip.clear()
		return
	var cash: int = roundi(float(entry.get("choice_cash", 0)) + float(entry.get("side_payment", 0))
		+ float(entry.get("family_medical_cash", 0)))
	if cash == 0:
		_cash_slip.clear()
		return
	var choice: Dictionary = _current.choices[_pending_result_choice_index]
	if not _cash_slip.visible:
		_reset_advance_hold()
	_cash_slip.align_to_dialogue(_body_lbl.offset_left, _name_panel.visible)
	_cash_slip.present(event_id, _pending_result_choice_index, _fmt(str(choice.get("text", ""))), cash)


func _refresh_story_paragraph_presentation(
		source_paragraph_index: int, force_refresh: bool = false) -> void:
	var event_id := str(_current.get("id", ""))
	if _para_index > 0 or not _pending_after_result:
		_clear_body_changes()
	_refresh_activities_label()
	_object_insert.present(event_id, source_paragraph_index, _pending_after_result)
	_sync_shuttle_window(source_paragraph_index)
	if _current.has("family_pages"):
		DOOR_VIEW.present(self,source_paragraph_index,force_refresh)
		return
	if _current.has("autumn_pages"):
		_autumn_present(source_paragraph_index, force_refresh)
		return
	if _current.has("trip_replies"):
		var answer := _pending_result_choice_index if _pending_after_result else -1
		var shot := TRIP.cut(_current, answer, source_paragraph_index)
		_current_presentation = shot
		if force_refresh or _visible_portrait_id != shot.trip_portrait:
			_show_portrait(shot.trip_portrait)
		return
	if _current.get(JIYEON_SPEECH.CALL, false):
		var choice := _pending_result_choice_index if _pending_after_result else -1
		var call := JIYEON_SPEECH.article_presentation(choice, source_paragraph_index)
		if force_refresh or call != _current_presentation:
			_current_presentation = call
			_show_portrait(_resolved_story_surface_portrait_id())
		return
	var call_end_source_index := -1
	if _pending_after_result:
		var section := _dialogue_section()
		call_end_source_index = int(section.get("hang_up", -1))
		if section.has("react_at") and not _current_uses_cg:
			var reaction := _resolved_story_surface_portrait_id()
			if reaction != _visible_portrait_id:
				_show_portrait(reaction)
	var portrait_cut: Dictionary = _current.get("portrait_cut", {})
	if not _pending_after_result and not _current_uses_cg and _event_portrait_revealed \
			and (not portrait_cut.is_empty() or _dialogue_section().has("acting")):
		# A restored or reflowed page can land on either side of the expression cut.
		var id := _resolved_event_portrait_id()
		if id != _visible_portrait_id:
			_show_portrait(id, bool(_current.get("bg_focus", false)))
	match event_id:
		W132_RECKONING:
			_current_presentation = DataRegistry.get_story_presentation(event_id).duplicate(true)
			if _is_w132_stair_result():
				_current_presentation["channel"] = "narration"
				_current_presentation["scene_location"] = W132_CAFE_STAIRS
				_current_presentation["participants"] = ["player"]
				_current_presentation["portrait_role"] = "none"
			return
		W205_MINSEO_CALL:
			var was_remote := _portrait_remote_inset
			var ended := _w205_minseo_hung_up(source_paragraph_index)
			_current_presentation = DataRegistry.get_story_presentation(event_id).duplicate(true)
			if ended:
				_current_presentation["channel"] = "narration"
				_current_presentation["portrait_role"] = "none"
				_current_presentation.erase("state")
				_current_presentation.erase("remote_actor")
				_current_presentation.erase("remote_location")
			_update_communication_badge(str(_current_presentation.get("channel", "")),
				str(_current_presentation.get("state", "")))
			if was_remote == ended:
				_show_portrait("" if ended else _resolved_event_portrait_id())
			return
		W82_HYUNSU_BUS:
			_current_presentation = DataRegistry.get_story_presentation(event_id).duplicate(true)
			if _pending_after_result and not _w82_bus_phone_replies():
				var at_terminal := _w82_bus_result_background(source_paragraph_index) == W82_TERMINAL
				_current_presentation["channel"] = "in_person" if at_terminal else "narration"
				_current_presentation["portrait_role"] = "present" if at_terminal else "none"
				_current_presentation["scene_location"] = _w82_bus_result_background(source_paragraph_index)
				_current_presentation.erase("state")
				_current_presentation.erase("remote_actor")
				_current_presentation.erase("remote_location")
			_update_communication_badge(str(_current_presentation.get("channel", "")),
				str(_current_presentation.get("state", "")))
			return
		W57_FATHER_MEDICATION:
			if not _is_w57_medication_scene():
				return
			_current_presentation = DataRegistry.get_story_presentation(event_id).duplicate(true)
			if _pending_after_result:
				_current_presentation["channel"] = "narration"
				_current_presentation.erase("state")
				_current_presentation.erase("remote_actor")
				_current_presentation.erase("remote_location")
				if _pending_result_choice_index == 0 and source_paragraph_index < 2:
					_current_presentation["channel"] = "phone"
					_current_presentation["state"] = "connected"
					_current_presentation["remote_actor"] = "father"
					_current_presentation["remote_location"] = "changwon_home"
				elif _pending_result_choice_index != 0 and source_paragraph_index == 0:
					_current_presentation["channel"] = "message"
					_current_presentation["state"] = "sent"
				elif _pending_result_choice_index == 2 and source_paragraph_index == 1 \
						and _result_location_cut_page >= 0 and _para_index < _result_location_cut_page:
					_current_presentation["channel"] = "message"
					_current_presentation["state"] = "received"
					_current_presentation["remote_actor"] = "father"
				if _pending_result_choice_index == 2 and source_paragraph_index > 0:
					_current_presentation.erase("scene_location")
					_current_presentation.erase("expected_background")
					_current_presentation.erase("expected_portrait")
					if _event_background_id == W57_CHANGWON_GATE:
						_current_presentation["channel"] = "in_person"
						_current_presentation["portrait_role"] = "present"
						_current_presentation["scene_location"] = W57_CHANGWON_GATE
						_current_presentation["expected_portrait"] = "father_normal"
					elif _event_background_id == W57_MEDICATION_TABLE:
						_current_presentation["portrait_role"] = "none"
						_current_presentation["scene_location"] = "changwon_home"
			_update_communication_badge(str(_current_presentation.get("channel", "in_person")),
				str(_current_presentation.get("state", "")))
			return
		W112_FATHER_CALL:
			_current_presentation = _w112_call_presentation(source_paragraph_index, _pending_after_result)
			# Same local portrait and room in each state. Don't fade the actor or
			# re-open the nameplate when refreshing the badge on the choice dock.
			_update_communication_badge(str(_current_presentation.get("channel", "internal")),
				str(_current_presentation.get("state", "")))
			return
		W100_FATHER_DOCUMENT:
			if not _pending_after_result:
				return
		W108_HYUNSU_WARNING:
			if not _pending_after_result:
				return
		W96_FATHER_VISIT:
			if not _pending_after_result or not _is_w96_return_choice():
				return
		M23_MOTHER_CALL:
			if not _pending_after_result or not _is_first_ktx_choice():
				return
			call_end_source_index = 0
		HYUNSU_CONNECTED_CALL:
			if _pending_result_choice_index == 0:
				call_end_source_index = 2
		PROLOGUE_DAD:
			match _pending_result_choice_index:
				0: call_end_source_index = 2
				1: call_end_source_index = 1
		_:
			if call_end_source_index < 0:
				return
	# Authored result blocks own the hang-up, not screen pagination or translated
	# words. A cold result or locale refresh must restore that same call boundary.
	var presentation := DataRegistry.get_story_presentation(event_id).duplicate(true)
	if event_id == W100_FATHER_DOCUMENT and (_pending_result_choice_index == 2 \
			or (_pending_result_choice_index == 1 and source_paragraph_index == 1)):
		# The local player writes or sends; no recipient reply is shown.
		# The c0 recording/outgoing mailbox is never a connected voice call.
		presentation["channel"] = "message"
	if event_id == W108_HYUNSU_WARNING:
		# Only the first withdrawal paragraph explicitly connects to Jaehyuk.
		# The later apology does not establish how Hyunsu speaks to Minjun.
		if source_paragraph_index > 0:
			presentation["channel"] = "narration"
			presentation["portrait_role"] = "none"
			presentation["nameplate_role"] = "hidden"
			presentation.erase("state")
			presentation.erase("remote_actor")
			presentation.erase("remote_location")
		elif _pending_result_choice_index == 0:
			presentation["channel"] = "phone"
			presentation["state"] = "connected"
			presentation["remote_actor"] = "jaehyuk"
	if _is_w96_station_result():
		presentation["channel"] = "narration"
		presentation["scene_location"] = "seoul_station"
		presentation["portrait_role"] = "none"
		presentation["nameplate_role"] = "hidden"
		presentation.erase("expected_portrait")
		presentation.erase("participants")
	if _pending_after_result and call_end_source_index >= 0 \
			and source_paragraph_index >= call_end_source_index:
		presentation["channel"] = "narration"
		presentation["state"] = ""
		presentation["portrait_role"] = "none"
		presentation["nameplate_role"] = "hidden"
		presentation.erase("remote_actor")
		presentation.erase("remote_location")
		if event_id == M23_MOTHER_CALL:
			if _first_ktx_stage(_para_index) == 0:
				presentation["portrait_role"] = "local"
	if not force_refresh and presentation == _current_presentation:
		return
	_current_presentation = presentation
	_show_portrait(_resolved_story_surface_portrait_id(),
		bool(_current.get("bg_focus", false)) or _current_uses_cg)

## The same physical phone shell as the contact drawer, with no interactive controls.
func _build_story_handset() -> void:
	_story_handset = Control.new()
	_story_handset.name = "StoryPhone"
	add_child(_story_handset)
	_story_handset.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_story_handset.offset_left = -82
	_story_handset.offset_right = 82
	_story_handset.offset_top = -228
	_story_handset.offset_bottom = 116
	_story_handset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story_handset.hide()

	var glass := Panel.new()
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#111a22")
	fill.set_corner_radius_all(21)
	glass.add_theme_stylebox_override("panel", fill)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.position = Vector2(6, 4)
	glass.size = Vector2(152, 335)
	_story_handset.add_child(glass)
	_story_handset_text = Label.new()
	_story_handset_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_handset_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_story_handset_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_register_story_font(_story_handset_text, "font_size", 16)
	_story_handset_text.add_theme_color_override("font_color", Color("#e0e4e9"))
	_apply_font(_story_handset_text)
	glass.add_child(_story_handset_text)
	_story_handset_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_story_handset_text.offset_left = 9
	_story_handset_text.offset_right = -9

	var rim := TextureRect.new()
	rim.texture = preload("res://assets/ui/phone/phone_frame_flagship.png")
	rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.size = Vector2(344, 164)
	rim.position = Vector2(164, 0)
	rim.rotation = PI * 0.5
	_story_handset.add_child(rim)
	preload("res://scenes/CommunicationPhone.gd").add_handset_trim(_story_handset)
	_story_handset_text.offset_top = 18
	_story_handset_text.offset_bottom = -18

func _ward_call_is_connected(source: int) -> bool:
	if _pending_after_result or source > 1:
		return false
	if source == 0:
		return true
	# Both KTX memories and the black-route calculation leave the present
	# call after source 0. Other histories carry the nurse's report into 1.
	var known: Dictionary = _current.get("description_if_known", {})
	for condition in known:
		if _known_flag_condition_matches(str(condition)):
			return str(condition) not in ["called_father_on_ktx", "did_not_call_father_on_ktx"]
	return "black" not in _moral_perception_keys()

## Left edge = an authored voice. A portrait with no line attribution
## carries its identity on the right, next to the person rather than the prose.
func _place_story_name(by_portrait: bool) -> void:
	var edge := 1.0 if by_portrait else 0.0
	if _name_panel.anchor_left == edge and _name_panel.anchor_right == edge:
		return
	_name_panel.anchor_left = edge
	_name_panel.anchor_right = edge
	_name_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN if by_portrait else Control.GROW_DIRECTION_END
	_name_panel.offset_left = -64 if by_portrait else 64
	_name_panel.offset_right = _name_panel.offset_left


func _dialogue_section() -> Dictionary:
	if _current.has("trip_replies") or _current.has("reunion_replies"):
		return {}
	if not _pending_after_result and _current.get("id") == M23_PARENTS and not _visit_score.is_empty():
		return _visit_score
	var score: Dictionary = DataRegistry.story_rules.get("dialogue_staging", {}).get(str(_current.get("id", "")), {})
	var section: Dictionary = score.get(str(_pending_result_choice_index) if _pending_after_result else "body", {})
	if section.has("readings"):
		return section.readings.get(_route_reading(_current), section)
	return section


func _clear_conversation() -> void:
	_conversation.clear()
	_ensemble.show()
	_portrait.show()


func _sync_ensemble(thought: bool) -> bool:
	var id := str(_current.get("id", ""))
	_portrait.visible = true
	var local: bool = not _portrait_remote_inset and not _current_uses_cg and _portrait_frame.visible \
		and not _story_visual_override_active and not _is_chapter_card \
		and _current_presentation.get("channel", "in_person") == "in_person"
	if not DataRegistry.story_rules.get("dialogue_staging", {}).has(id) or _story_visual_override_active or _is_chapter_card:
		_clear_conversation()
		_ensemble.clear(_portrait)
		_place_story_name((local or _current_uses_cg) and not thought and not _uses_dialogue_band() and id != W125_CAFE_ECHO)
		return false
	_place_story_name(false)
	var source := _story_source_paragraph_index(_para_index)
	var count := _story_source_paragraph_count() - int(_thought_source >= 0)
	if _showing_choices or thought:
		source = count - 1
	# A shorter variant can omit the remembered conversation. Only use its
	# own score. Never shift the next line's speaker to fill a missing slot.
	var section := _dialogue_section()
	# The fifth-year ledger prepends a variable number of receipts. Only
	# marked chapters with an unchanged final block can count from the end.
	if section.get("preface", false) and count > section.lines.size():
		source -= count - section.lines.size()
		count = section.lines.size()
	if section.get("lines", []).size() != count:
		section = section.get("variants", {}).get(str(count), {})
	var lines: Array = section.get("lines", [])
	var lineup: Array = section.get("guests", [])
	var guests: Array = []
	var speaker := ""
	if source >= 0 and source < lines.size() and count == lines.size():
		if not _showing_choices and not thought and not _story_nameplate_hidden():
			speaker = str(_exchanges.get(_para_index, {}).get("voice", lines[source]))
		if local and source in section.get("offstage", []) and not _full_w19_reunion:
			_portrait.hide()
			local = false
		if local and source < lineup.size() and _event_background_id not in section.get("inserts", []):
			guests = lineup[source]
	var framing := ""
	if local and not thought and not _showing_choices and not _living_reduced_motion() and not _advance_hold_active:
		framing = str(section.get("acting", {}).get(str(source), {}).get("frame", ""))
	_ensemble.present(_portrait, _visible_portrait_id if local else "", guests, speaker if local else "",
		_story_visual_turn(), _living_reduced_motion() or _story_scene_transition_active
			or _showing_choices or _advance_hold_active or not local, framing)
	# Keep the physical seats and voice ledger for replay, but never draw
	# portrait layers on top of a continuous illustration.
	var shared := _conversation.present(section if local and lines.size() == count else {},
		source, _event_background_id, speaker, _story_visual_turn(), _living_reduced_motion()
			or _story_scene_transition_active or _advance_hold_active or _showing_choices)
	_ensemble.visible = not shared
	if shared:
		_portrait.hide()
	if thought:
		return false
	var display := ""
	if speaker == "player":
		display = LocaleManager.localize_player_name(_story_player_display_name())
	elif not speaker.is_empty():
		display = str(ImageRegistry.get_person_info(speaker).get("name", ""))
		if not _remote_name_suffix().is_empty():
			display += "  ·  " + _remote_name_suffix()
	_name_tag.text = display
	_name_panel.visible = not display.is_empty()
	return true


# The contact in the inset is not necessarily the author of this line.
# Before the choice only the second source is a direct message from Jiyeon.
# At the station each result combines a reply and narration in the same source.
func _sync_departure_speaker() -> void:
	var source := _story_source_paragraph_index(_para_index)
	var message: bool = _current_presentation.get("channel", "") == "message"
	var speaker := ""
	if message and not _showing_choices and not _story_nameplate_hidden():
		if _pending_after_result and source == 0:
			speaker = LocaleManager.localize_player_name(_story_player_display_name())
		elif not _pending_after_result and source == (2 if _current.get(JIYEON_SPEECH.TICKET, false) else 1):
			speaker = str(ImageRegistry.get_person_info("jiyeon_normal").get("name", ""))
	_place_story_name(false)
	_name_tag.text = speaker
	_name_panel.visible = not speaker.is_empty()
	_update_communication_badge("message" if message else "", "")


func _sync_dialogue_band_speaker() -> bool:
	if _current.has("family_pages"):
		return DOOR_VIEW.caption(self)
	if _current.has("autumn_pages"):
		return _autumn_caption()
	if not is_instance_valid(_story_handset):
		return false
	if _current.has("trip_replies"):
		_story_handset.hide()
		_place_story_name(false)
		var voice: String = "" if _showing_choices else str(_current_presentation.get("trip_speaker", ""))
		_name_tag.text = TRIP.caption(voice, _story_player_display_name())
		_name_panel.visible = not voice.is_empty()
		var message: bool = _current_presentation.get("channel", "") == "message" and not voice.is_empty()
		_update_communication_badge("message" if message else "", str(_current_presentation.get("state", "")))
		return true
	if _current.has("store_lines") and str(_current.get("id", "")).begins_with("ep4_"):
		_story_handset.hide()
		_name_tag.text = preload("res://systems/DaeunStore.gd").caption(_current,
			_pending_result_choice_index if _pending_after_result else -1, _story_source_paragraph_index(_para_index), GameState.turn)
		_name_panel.visible = not _showing_choices
		_communication_badge.hide()
		return true
	_story_handset.hide()
	# During the portrait cut the choice is committed, but the prose pages
	# still belong to the prompt. A restored choice can point at its last thought.
	var in_choice_cut := _pending_result_choice_index >= 0 and not _pending_after_result
	var thought := _thought_source >= 0 and not _showing_choices and not in_choice_cut \
			and _para_index < _paragraphs.size() and _story_source_paragraph_index(_para_index) == _thought_source
	if _sync_ensemble(thought):
		return true
	if thought:
		_name_tag.text = "%s  ·  %s" % [LocaleManager.localize_player_name(_story_player_display_name()),
			MINJUN_THOUGHTS.data.label[LocaleManager.language]]
		_name_panel.show()
		_communication_badge.hide()
		return true
	if _current.get("id") == LATER_OUTINGS.JIYEON_DEPARTURE:
		_sync_departure_speaker()
		return true
	if not _uses_dialogue_band():
		var portrait_id := _resolved_story_surface_portrait_id()
		if not _current.is_empty() and portrait_id.begins_with("player"):
			# A staged reaction can show Minjun without attributing the narration to him.
			var event_id := str(_current.get("id", ""))
			var staged: bool = _current_presentation.get("expected_portrait", "") == portrait_id \
				or _current_presentation.get("portrait_role", "") == "local" \
				or _event_portrait_reveal_paragraph > 0 or event_id in W192_YEAR_CLOSE_IDS \
				or event_id in [W177_SELF_REVIEW, "arc_y4_borrowed_name", "arc_y4_borrowed_name_document_gap",
					W240_FINAL_WEEK] or YEAR_FOUR.is_hospital_bill(_current)
			if not staged:
				_portrait_frame.hide()
			_name_tag.text = ""
			_name_panel.hide()
			return true
		return false
	var event_id := str(_current.get("id", ""))
	var source := _story_source_paragraph_index(_para_index)
	var name_text := ""
	var handset_text := ""
	var father_on_line := false
	if not _showing_choices:
		match event_id:
			PROLOGUE_FLASHFORWARD:
				if not _pending_after_result and source == 1:
					handset_text = _tr("부재중 전화", "MISSED CALL")
			"story_last_payment_word":
				if _pending_after_result and _pending_result_choice_index in [0, 2] and source == 0:
					name_text = LocaleManager.localize_player_name(_story_player_display_name())
			PROLOGUE_DAD:
				father_on_line = not _pending_after_result and source in [0, 1]
				if father_on_line and source == 1:
					name_text = _tr("아버지", "Father")
			"arc_father_passing":
				if _ward_call_is_connected(source):
					handset_text = _tr("통화 중", "VOICE CALL")
			"arc_father_passing_hospital_room":
				if _pending_after_result and _pending_result_choice_index == 0 and source == 0:
					handset_text = _tr("아버지", "Father")
			"arc_father_passing_platform", "arc_father_passing_deal_room":
				if _pending_after_result and _pending_result_choice_index == 1 and source == 0:
					name_text = LocaleManager.localize_player_name(_story_player_display_name())
	# The scene portrait often denotes the viewpoint. A silent viewpoint does
	# not speak the narration, and a mixed two-person paragraph has no sole name.
	_portrait_frame.visible = father_on_line and _portrait.texture != null
	_name_tag.text = "" if _story_nameplate_hidden() else name_text
	_name_panel.visible = not _name_tag.text.is_empty()
	_communication_badge.visible = father_on_line
	_story_handset_text.text = handset_text
	_story_handset.visible = not handset_text.is_empty()
	return true

func _update_communication_badge(channel: String, state: String) -> void:
	if not is_instance_valid(_communication_badge) or not is_instance_valid(_communication_label):
		return
	# The contact screen precedes the choice. Only the call result rings,
	# and the father answers in its third authored paragraph.
	if _current.get("id") == W174_FATHER_NUMBER and channel == "phone":
		if not _pending_after_result or _pending_result_choice_index != 0:
			channel = ""
		elif _story_source_paragraph_index(_para_index) >= 2:
			state = "connected"
	var label := ""
	match channel:
		"phone":
			match state:
				"missed": label = _tr("부재중 전화", "MISSED CALL")
				"incoming": label = _tr("수신 전화", "INCOMING CALL")
				"dialing": label = _tr("연결 중", "CALLING")
				_: label = _tr("통화 중", "VOICE CALL")
		"video_call":
			label = _tr("영상통화", "VIDEO CALL")
		"message":
			label = _tr("메시지", "MESSAGE")
		"memory":
			label = _tr("기억", "MEMORY")
	_communication_label.text = label
	var awaiting_sender := _event_portrait_reveal_paragraph > 0 and not _event_portrait_revealed \
		and str(_current_presentation.get("portrait_role", "")) == "remote"
	_communication_badge.visible = not label.is_empty() and not _story_visual_override_active and not awaiting_sender

func _remote_name_suffix() -> String:
	if not _portrait_remote_inset:
		return ""
	match str(_current_presentation.get("channel", "")):
		"phone": return _tr("전화 너머", "Voice call")
		"video_call": return _tr("영상통화", "Video call")
		"message": return _tr("메시지", "Message")
		"memory": return _tr("기억", "Memory")
	return ""

func _story_nameplate_hidden() -> bool:
	return str(_current_presentation.get("nameplate_role", "auto")) == "hidden"

## Sangchul stays across the table even while the player speaks. Use the
## authored paragraph, not translated words or the number of wrapped pages.
func _sync_w125_cafe_nameplate() -> bool:
	if str(_current.get("id", "")) != W125_CAFE_ECHO \
			or not is_instance_valid(_name_panel) or not is_instance_valid(_name_tag):
		return false
	var source := _story_source_paragraph_index(_para_index)
	var speaker := ""
	if not _showing_choices:
		if not _pending_after_result and source == 0:
			speaker = LocaleManager.localize_player_name(_story_player_display_name())
		elif (not _pending_after_result and source in [2, 4]) \
				or (_pending_after_result and ((_pending_result_choice_index == 0 and source == 1) \
				or (_pending_result_choice_index == 1 and source == 0))):
			speaker = str(ImageRegistry.get_person_info("sangchul_normal").get("name", ""))
	_name_tag.text = speaker
	_name_panel.visible = not speaker.is_empty()
	return true

# On their first reunion Hyunsu hands Minjun a business card. Years
# later the same jacket is worn to work and to dinner without a new card.
func _frame_hyunsu_portrait(image: Texture2D, portrait_id: String) -> Texture2D:
	if not image or ImageRegistry.show_business_card(portrait_id, _current):
		return image
	if portrait_id == "hyunsu_civil_service" and _portrait_remote_inset and _current_presentation.get("channel") != "video_call":
		# The civil-service photo and dinner explicitly mention his badge.
		return image
	var shot := AtlasTexture.new()
	shot.atlas = image
	var size := image.get_size()
	if _portrait_remote_inset:
		# The upper chest is the bottom of the phone frame.
		shot.region = Rect2(size.x * .19, 0, size.x * .62, size.y * .50)
	else:
		# The accounting portrait ends just above the card. The longer civil
		# service portrait keeps its badge. Match their eye lines instead of
		# fitting both crops into the width of a standing figure.
		var civil := portrait_id == "hyunsu_civil_service"
		shot.region = Rect2(0, 0, size.x, size.y * (.67 if civil else .58))
		_bust_width = 444 if civil else 532
		_portrait_frame.offset_left = _portrait_base_left()
		_portrait_frame.offset_right = _portrait_base_right()
		_portrait_frame.offset_bottom = -184
		_portrait_frame.offset_top = _portrait_frame.offset_bottom - _bust_width / shot.region.size.aspect()
	return shot


func _show_portrait(portrait_id: String, bg_only: bool = false):
	var previous_id := _visible_portrait_id
	var was_remote := _portrait_remote_inset
	_visible_portrait_id = ""
	if _portrait_motion and _portrait_motion.is_valid():
		_portrait_motion.kill()
	# Fill only a bordered call inset. A standing figure needs both sleeve
	# contours even during a close reaction, with no hard crop at the frame.
	_wide_prop = portrait_id == SINCHON_OFFER_UMBRELLA and not bg_only
	_configure_portrait_presentation()
	_portrait_frame.clip_contents = _portrait_remote_inset
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if _portrait_remote_inset \
		else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var info := {}
	var path := ""
	# bg_only 장면(배경이 주연)에선 초상화 id가 있어도 인물 정보만 쓰고 그림은 띄우지 않는다.
	if portrait_id != "":
		info = ImageRegistry.get_person_info(portrait_id)
		if _read_only_replay \
				and portrait_id.begins_with("player"):
			info = info.duplicate(true)
			info["name"] = _story_player_display_name()
		if not bg_only and not _current_uses_cg and str(_current_presentation.get("portrait_role", "present")) != "none":
			path = ImageRegistry.get_scene_portrait(portrait_id, _current, _story_visual_turn())

	# 초상화 이미지가 실제로 있을 때만 액자 표시. 없으면(배경전용/플레이스홀더) 프레임 통째로 숨김.
	if path != "" and ImageRegistry.has_texture(path):
		_portrait.texture = ImageRegistry.load_texture(path)
		if (_current.has("autumn_pages") or portrait_id.begins_with("jaehyuk_reunion_") or portrait_id == "director_jo" or (portrait_id.begins_with("jiyeon_") and str(_current.get("id", "")).begins_with("arc_y2_twenty_"))) and not _portrait_remote_inset and _portrait.texture:
			# Keep the hem below the screen and both sleeves clear of the choice rail.
			# The existing cream suit is a close bust. Match its face to the later shots.
			var close_bust := _current.has("autumn_pages") and portrait_id == "jiyeon_normal"
			_bust_width = 344 if close_bust else 464
			_portrait_frame.offset_left = _portrait_base_left()
			_portrait_frame.offset_right = _portrait_base_right()
			_portrait_frame.offset_bottom = -124 if close_bust else 22
			_portrait_frame.offset_top = _portrait_frame.offset_bottom - _bust_width / _portrait.texture.get_size().aspect()
		elif portrait_id in ["hyunsu_accounting", "hyunsu_civil_service"]:
			_portrait.texture = _frame_hyunsu_portrait(_portrait.texture, portrait_id)
		_portrait.modulate = Color.WHITE
		_apply_story_portrait_surface()
		# A change of expression is not another entrance. Never carry focus
		# offsets or opacity from a different speaker or across a phone cut.
		var continuing := _portrait_frame.visible and not _story_scene_transition_active \
			and was_remote == _portrait_remote_inset and not previous_id.is_empty() \
			and (previous_id == portrait_id or (not info.is_empty() \
				and ImageRegistry.get_person_info(previous_id) == info))
		_visible_portrait_id = portrait_id
		_portrait_frame.visible = true
		var target := _portrait_target_alpha * (0.94 if _showing_choices else 1.0)
		if continuing or _living_reduced_motion() or _advance_hold_active:
			_portrait_frame.modulate = Color(1, 1, 1, target)
		else:
			_portrait_frame.modulate = Color(1, 1, 1, 0)
			_portrait_motion = create_tween()
			if _story_scene_transition_active:
				_portrait_motion.tween_interval(_story_scene_transition_duration * 0.50)
			_portrait_motion.tween_property(_portrait_frame, "modulate:a", target, 0.4)
		_start_portrait_idle_motion()
	else:
		_stop_portrait_idle_motion()
		_portrait.texture = null
		_portrait_frame.visible = false

	_shade_seated_choice(_showing_choices)
	# 이름표 — 인물 정보가 있으면 표시 (이미지 없어도 누구 대사인지 알려줌)
	if not _story_nameplate_hidden() \
			and not info.is_empty() and str(info.get("name", "")) != "":
		var display_name := str(info.get("name", ""))
		var remote_suffix := _remote_name_suffix()
		_name_tag.text = display_name if remote_suffix.is_empty() else "%s  ·  %s" % [display_name, remote_suffix]
		if _name_panel:
			_name_panel.visible = true
	else:
		if _name_panel:
			_name_panel.visible = false
	_sync_dialogue_band_speaker()
	_sync_w125_cafe_nameplate()
	if is_instance_valid(_name_panel):
		if _story_scene_transition_active and _name_panel.visible:
			_name_panel.modulate = Color(1, 1, 1, 0)
			var name_tw := create_tween()
			name_tw.tween_interval(_story_scene_transition_duration * 0.62)
			name_tw.tween_property(_name_panel, "modulate:a", 1.0, 0.22) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			_name_panel.modulate = Color.WHITE
	if is_instance_valid(_communication_badge):
		if _story_scene_transition_active and _communication_badge.visible:
			_communication_badge.modulate = Color(1, 1, 1, 0)
			var badge_tw := create_tween()
			badge_tw.tween_interval(_story_scene_transition_duration * 0.62)
			badge_tw.tween_property(_communication_badge, "modulate:a", 1.0, 0.22) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		else:
			_communication_badge.modulate = Color.WHITE
	if _story_visual_override_active:
		_portrait.modulate = Color(0.08, 0.085, 0.09, 0.70)
		if _name_panel:
			_name_panel.visible = false

func _set_portrait_choice_focus(choices_visible: bool) -> void:
	if not is_inside_tree() or not is_instance_valid(_portrait_frame) or not _portrait_frame.visible:
		return
	# 선택지에서 살짝 물러나는 동작은 유지하되 인물이 유령처럼 비치지 않게 한다.
	var target_alpha := _portrait_target_alpha * (0.94 if choices_visible else 1.0)
	var black := clampf(-_story_moral_norm, 0.0, 1.0)
	var white := clampf(_story_moral_norm, 0.0, 1.0)
	var moral_shift := int(roundf(
		black * float(PORTRAIT_BLACK_PERIPHERY_SHIFT_X) +
		white * float(PORTRAIT_WHITE_CLOSENESS_SHIFT_X)
	))
	var target_shift := moral_shift + (_portrait_choice_shift() if choices_visible else 0)
	if _portrait_motion and _portrait_motion.is_valid():
		_portrait_motion.kill()
	var tw := create_tween()
	_portrait_motion = tw
	tw.set_parallel(true)
	tw.tween_property(_portrait_frame, "modulate:a", target_alpha, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_portrait_frame, "offset_left", _portrait_base_left() + target_shift, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_portrait_frame, "offset_right", _portrait_base_right() + target_shift, 0.22).set_trans(Tween.TRANS_SINE)

func _clear_decision_phone() -> void:
	if is_instance_valid(_decision_phone):
		_decision_phone.hide()
		_decision_phone.queue_free()
		_decision_phone = null
	_choice_box.anchor_left = 0.08
	_choice_box.anchor_right = 0.74
	_choice_box.anchor_bottom = 1.0
	_choice_box.offset_bottom = -48

func _present_decision_phone(reply := "", answer := "", reading := false) -> void:
	if _current.get("locker_step") == "station":
		return
	var id := str(_current.get("id", ""))
	# The envelope comes before the call. Older readings are calls throughout.
	if id == DECISION_PHONE.CALL and _current.has("arrival") and _current_presentation.get("channel") != "phone":
		_clear_decision_phone()
		return
	var wallet := ""
	if id in PORTFOLIO_HABITS and not _read_only_replay and GameState.turn in range(37, 41):
		wallet = preload("res://scenes/TradingFloor.gd").october_wallet()
	if wallet.is_empty() and id not in [DECISION_PHONE.TABLE, W4_TEMPTATION, _object_insert.QUESTION] and id not in DECISION_PHONE.REMOTE_OBJECTS:
		return
	_clear_decision_phone()
	_decision_phone = DECISION_PHONE.new()
	_decision_phone.name = "DecisionPhone"
	add_child(_decision_phone)
	move_child(_decision_phone, _text_panel.get_index() if reading else _choice_box.get_index())
	if id in DECISION_PHONE.REMOTE_OBJECTS:
		_decision_phone.display_remote(id)
		return
	if id == _object_insert.QUESTION:
		var lines := str(_paragraphs.back()).strip_edges().split("\n", false)
		_decision_phone.display_question(lines[-1])
		return
	if id == DECISION_PHONE.TABLE and reading and _story_source_paragraph_index(_para_index) == 0:
		_decision_phone.display_sender()
		return
	if not wallet.is_empty():
		_decision_phone.display_wallet(wallet)
		return
	_decision_phone.display(id, DECISION_PHONE.overlapping_evening() if not _read_only_replay else "", reply, answer, reading)
	if id == DECISION_PHONE.TABLE and reply.is_empty() and not reading:
		_choice_box.anchor_left = 0.285
		_choice_box.anchor_right = 0.715
		_choice_box.anchor_bottom = 0.905
		_choice_box.offset_bottom = -8

# The dialogue band normally covers the lower edge of a seated portrait.
# Choices remove that band, so carry the table into shadow under the buttons.
func _shade_seated_choice(active: bool) -> void:
	if not active or (_bust_width == 0 and not _wide_prop) or not _portrait_frame.visible:
		if _bust_shade:
			_bust_shade.hide()
		return
	if not _bust_shade:
		var fade := GradientTexture2D.new()
		fade.width = 1
		fade.height = 256
		fade.fill_to = Vector2(0, 0.46)
		fade.gradient = Gradient.new()
		fade.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		fade.gradient.colors = PackedColorArray([Color(UIStyle.Brand.INK, 0.0), UIStyle.Brand.INK])
		_bust_shade = TextureRect.new()
		_bust_shade.texture = fade
		_bust_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bust_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bust_shade)
		move_child(_bust_shade, _portrait_frame.get_index() + 1)
		_bust_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_bust_shade.offset_top = -360
	_bust_shade.show()

func _set_choice_dock_active(active: bool) -> void:
	_shade_seated_choice(active)
	_clear_decision_phone()
	if active:
		_present_decision_phone()
	_set_living_background_blur(active)
	if active:
		_name_panel_visible_before_choices = is_instance_valid(_name_panel) and _name_panel.visible
		if is_instance_valid(_text_panel):
			_text_panel.visible = false
		if is_instance_valid(_name_panel):
			_name_panel.visible = false
		return
	if is_instance_valid(_text_panel):
		_text_panel.visible = not _is_chapter_card
	if is_instance_valid(_name_panel):
		_name_panel.visible = _name_panel_visible_before_choices and not _story_visual_override_active

# ── 장면 연출 디렉션 ─────────────────────────────────────────
func _prepare_scene_direction() -> void:
	var raw: Variant = _current.get("direction", {})
	_direction = raw.duplicate(true) if raw is Dictionary else {}
	if _is_w190_belongings_scene():
		var belongings_direction: Variant = W190_BELONGINGS_PAPER.get_meta("direction", {})
		_direction = belongings_direction.duplicate(true) if belongings_direction is Dictionary else {}
	_direction_hold_consumed = false
	if str(_direction.get("visual", "")) == "black_future":
		_story_visual_override_active = true
		_story_visual_override_norm = -0.80

func _reset_scene_direction() -> void:
	if _direction_camera_tween and _direction_camera_tween.is_running():
		_direction_camera_tween.kill()
	_direction_camera_tween = null
	_stop_portrait_idle_motion()
	_living_profile = {}
	if is_instance_valid(_living_scene):
		_living_scene.clear_profile()
	if _story_bg_material:
		_story_bg_material.set_shader_parameter("blur_px", 0.0)
	if is_instance_valid(_bg_img):
		_bg_img.scale = Vector2.ONE
		_bg_img.position = Vector2.ZERO
		_bg_img.pivot_offset = _bg_img.size * 0.5
	_direction_hold_active = false
	_direction_hold_consumed = false
	_direction_hold_remaining = 0.0
	_direction_beat_waiting = false
	_direction_beat_remaining = 0.0
	_direction_pending_text = ""
	_direction = {}
	_story_visual_override_active = false
	_story_visual_override_norm = 0.0
	BGMPlayer.restore_ambience()

func _apply_scene_direction_entry() -> void:
	if _direction.is_empty():
		return
	var ambience_mode: String = str(_direction.get("amb", ""))
	if ambience_mode == "cut":
		BGMPlayer.clear_ambience()
	elif ambience_mode == "duck":
		BGMPlayer.duck_ambience(-8.0, 0.45)
	var sting: String = str(_direction.get("sting", ""))
	if not sting.is_empty() and _pending_restore_context.is_empty() \
			and str(_current.get("id", "")) != "arc_father_passing_hospital_room":
		AudioManager.play_direction_sting(sting, str(_current.get("id", "")), not _read_only_replay)
	var camera: String = str(_direction.get("camera", ""))
	if not camera.is_empty() and not _living_reduced_motion():
		_start_scene_direction_camera(camera)

func _living_reduced_motion() -> bool:
	return bool(SaveManager.get_setting(
		"reduce_motion", SaveManager.get_setting("reduced_motion", false)))

func _configure_living_scene(event_override: Dictionary = {}) -> void:
	if is_instance_valid(_story_presence):
		# Light and air belong to a room photograph, never to a CG or an insert.
		_story_presence.configure(
			"" if _current_uses_cg or _current_presentation.get("blackout",false) else _event_background_id,
			event_override.get("tags", _current.get("tags", [])))
	if not is_instance_valid(_living_scene):
		return
	if _current_presentation.get("blackout",false) or (_full_w19_reunion or _is_w53_network_scene() or _is_w57_medication_scene() \
			or str(_current.get("id", "")) == W161_BODY_SIGNAL \
			or _is_w167_family_table(str(_current.get("id", ""))) \
			or _is_w181_intake_result() \
			or _is_w185_departure_result() \
			or str(_current.get("id", "")) == W82_HYUNSU_BUS \
			or str(_current.get("id", "")) == W205_MINSEO_CALL \
			or str(_current.get("id", "")) == W117_JAEHYUK_COUNTER) \
			and _event_background_id.is_empty():
		# A settings or viewport refresh must not infer the meeting in a recap.
		_living_scene.clear_profile()
		_living_profile.clear()
		set_meta("living_scene_profile", {})
		set_meta("living_scene_effect", "none")
		return
	var profile_event := event_override if not event_override.is_empty() else _current
	var background_id := _event_background_id
	if background_id.is_empty():
		background_id = str(profile_event.get("background", ""))
	_living_profile = _living_scene.configure(
		profile_event,
		background_id,
		_event_cg_id,
		_current_presentation,
		_story_moral_norm,
		_current_uses_cg,
		_living_reduced_motion())
	_set_living_background_blur(_showing_choices)
	set_meta("living_scene_profile", _living_profile.duplicate(true))
	set_meta("living_scene_effect", str(_living_profile.get("effect", "none")))
	if str(_direction.get("camera", "")).is_empty():
		_start_scene_direction_camera(str(_living_profile.get("camera", "none")))
	_start_portrait_idle_motion()

func _set_living_background_blur(choices_visible: bool) -> void:
	if not _story_bg_material:
		return
	var blur_px := float(_living_profile.get("blur_px", 0.0))
	if choices_visible:
		blur_px += 0.16 if _current_uses_cg else 0.30
	_story_bg_material.set_shader_parameter("blur_px", clampf(blur_px, 0.0, 2.0))

func _stop_portrait_idle_motion() -> void:
	if _portrait_idle_tween and _portrait_idle_tween.is_running():
		_portrait_idle_tween.kill()
	_portrait_idle_tween = null

func _start_portrait_idle_motion() -> void:
	_stop_portrait_idle_motion()
	if not is_inside_tree() or not is_instance_valid(_portrait_frame) or not _portrait_frame.visible:
		return
	var breath := float(_living_profile.get("portrait_breath", 0.0))
	if breath <= 0.0001:
		return
	var black := clampf(-_story_moral_norm, 0.0, 1.0)
	var white := clampf(_story_moral_norm, 0.0, 1.0)
	var base_scale := Vector2.ONE * (1.0 - black * 0.030 + white * 0.010)
	_portrait_frame.pivot_offset = _portrait_frame.size * 0.5
	_portrait_frame.scale = base_scale
	_portrait_idle_tween = create_tween()
	_portrait_idle_tween.bind_node(_portrait_frame)
	_portrait_idle_tween.set_loops()
	_portrait_idle_tween.tween_property(
		_portrait_frame, "scale", base_scale * (1.0 + breath), 3.8
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_portrait_idle_tween.tween_property(
		_portrait_frame, "scale", base_scale, 4.2
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _start_scene_direction_camera(mode: String) -> void:
	if str(_current.get("id", "")) == "arc_father_passing_hospital_room":
		return
	if not is_instance_valid(_bg_img) or _bg_img.texture == null:
		return
	if _living_reduced_motion():
		return
	if mode.is_empty() or mode == "none":
		return
	if _direction_camera_tween and _direction_camera_tween.is_running():
		_direction_camera_tween.kill()
	_bg_img.pivot_offset = _bg_img.size * 0.5
	_bg_img.position = Vector2.ZERO
	var text_length: int = str(_current.get("description", "")).length()
	var living_camera := mode in ["living_push", "living_drift"]
	var duration: float = clampf(7.0 + float(text_length) * 0.012, 7.0, 16.0)
	if living_camera:
		duration = clampf(12.0 + float(text_length) * 0.008, 12.0, 20.0)
	_direction_camera_tween = create_tween()
	_direction_camera_tween.set_trans(Tween.TRANS_SINE)
	_direction_camera_tween.set_ease(Tween.EASE_IN_OUT)
	if mode == "slow_zoom":
		_bg_img.scale = Vector2.ONE
		_direction_camera_tween.tween_property(_bg_img, "scale", Vector2(1.045, 1.045), duration)
	elif mode == "drift":
		_bg_img.scale = Vector2(1.04, 1.04)
		_bg_img.position = Vector2(-12.0, 0.0)
		_direction_camera_tween.tween_property(_bg_img, "position", Vector2(12.0, 0.0), duration)
	elif mode == "living_push":
		var amount: float = clampf(float(_living_profile.get("camera_amount", 0.012)), 0.004, 0.020)
		_bg_img.scale = Vector2.ONE
		_direction_camera_tween.tween_property(
			_bg_img, "scale", Vector2.ONE * (1.0 + amount), duration)
	elif mode == "living_drift":
		var amount: float = clampf(float(_living_profile.get("camera_amount", 0.012)), 0.004, 0.020)
		var travel := clampf(get_viewport_rect().size.x * amount * 0.34, 4.0, 12.0)
		_bg_img.scale = Vector2.ONE * (1.0 + amount)
		_bg_img.position = Vector2(-travel, 0.0)
		_direction_camera_tween.set_loops()
		_direction_camera_tween.tween_property(
			_bg_img, "position", Vector2(travel, 0.0), duration
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_direction_camera_tween.tween_property(
			_bg_img, "position", Vector2(-travel, 0.0), duration
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _direction_type_interval() -> float:
	var user_scale: float = float(STORY_TEXT_SPEED_INTERVAL_SCALES.get(
		_story_text_speed, STORY_TEXT_SPEED_INTERVAL_SCALES[STORY_TEXT_SPEED_DEFAULT]))
	var authored_scale: float = (
		1.0 / 0.60 if str(_direction.get("pace", "")) == "slow" else 1.0)
	return TYPE_SPEED * user_scale * authored_scale

func _begin_direction_beat(text: String) -> void:
	_direction_beat_waiting = true
	_direction_beat_remaining = 0.65
	_direction_pending_text = text
	_continue_hint.visible = false

func _finish_direction_beat() -> void:
	if not _direction_beat_waiting:
		return
	var text: String = _direction_pending_text
	_direction_beat_waiting = false
	_direction_beat_remaining = 0.0
	_direction_pending_text = ""
	_start_typing(text)

func _should_begin_direction_hold() -> bool:
	if _direction_hold_consumed or _pending_after_result:
		return false
	if _para_index != _paragraphs.size() - 1:
		return false
	var choices: Array = _current.get("choices", [])
	return not choices.is_empty() and float(_direction.get("hold", 0.0)) >= 0.5

func _begin_direction_hold() -> void:
	_direction_hold_consumed = true
	_direction_hold_active = true
	_direction_hold_remaining = clampf(float(_direction.get("hold", 0.0)), 0.5, 2.0)
	_continue_hint.visible = false

func _w239_empty_chair_active() -> bool:
	return not _read_only_replay and str(_current.get("id", "")) == W239_FATHER_PASSED

func _w239_empty_chair_cg_id(stage: int) -> String:
	if stage not in [1, 2]:
		return ""
	var family := "goshiwon" if _uses_goshiwon_art() else "general"
	return str(W239_PASSED_EMPTY_CHAIR.get_meta(
		"%s_%s_cg" % [family, "closed" if stage == 2 else "open"], ""))

func _w239_empty_chair_boundary() -> Vector2i:
	if not _w239_empty_chair_active():
		return Vector2i(-1, -1)
	var choices: Array = _current.get("choices", [])
	if choices.size() != 3 or (_pending_after_result and _pending_result_choice_index != 1):
		return Vector2i(-1, -1)
	var prose: String = _fmt(str((choices[1] as Dictionary).get("result_text", ""))) \
		if _pending_after_result else _resolved_story_description(_current)
	var sources := prose.split("\n\n")
	if sources.size() != (3 if _pending_after_result else 4):
		return Vector2i(-1, -1)
	var anchors: Dictionary = W239_PASSED_EMPTY_CHAIR.get_meta(
		"close_anchors" if _pending_after_result else "open_anchors", {})
	var anchor: String = _fmt(str(anchors.get(LocaleManager.language, "")))
	var source: String = sources[2]
	if anchor.is_empty() or prose.count(anchor) != 1 or source.count(anchor) != 1:
		return Vector2i(-1, -1)
	var anchor_end := source.find(anchor) + anchor.length()
	var cursor := 0
	# Match only the existing phase's source2 pages; never insert a prose cut.
	for page_index in range(_paragraphs.size()):
		if _story_source_paragraph_index(page_index) != 2:
			continue
		var page := str(_paragraphs[page_index])
		var page_start := source.find(page, cursor)
		if page_start < 0:
			return Vector2i(-1, -1)
		if anchor_end > page_start and anchor_end <= page_start + page.length():
			return Vector2i(page_index, anchor_end - page_start)
		cursor = page_start + page.length()
	return Vector2i(-1, -1)

func _w239_empty_chair_stage() -> int:
	if not _w239_empty_chair_active():
		return -1
	if _pending_after_result and _pending_result_choice_index != 1:
		return 0
	var boundary := _w239_empty_chair_boundary()
	if boundary.x < 0:
		return 0
	if _showing_choices:
		return 1
	var after := _para_index > boundary.x or (_para_index == boundary.x and _type_pos >= boundary.y)
	return (2 if after else 1) if _pending_after_result else (1 if after else 0)

func _w239_empty_chair_progress_range() -> Vector2:
	var boundary := _w239_empty_chair_boundary()
	if boundary.x < 0:
		return Vector2(-1.0, -1.0)
	var length := maxi(1, str(_paragraphs[boundary.x]).length())
	return Vector2(
		_story_source_page_progress(boundary.x, float(boundary.y - 1) / length),
		_story_source_page_progress(boundary.x, float(boundary.y) / length))

func _apply_w239_empty_chair_framing(stage: int) -> void:
	if not is_instance_valid(_bg_img):
		return
	if is_instance_valid(_w239_empty_chair_backing):
		_w239_empty_chair_backing.visible = stage in [1, 2]
	if stage not in [1, 2]:
		if _w239_empty_chair_framed:
			_bg_img.position = Vector2.ZERO
			_bg_img.scale = Vector2.ONE
			_w239_empty_chair_framed = false
		return
	if not is_instance_valid(_text_panel):
		return
	var panel_top := _text_panel.global_position.y - global_position.y
	var prop_bottom := _bg_img.size.y * W239_EMPTY_CHAIR_PROP_BOTTOM_RATIO
	_bg_img.position = Vector2(
		0.0, minf(0.0, panel_top - W239_EMPTY_CHAIR_TEXT_GAP - prop_bottom))
	_bg_img.scale = Vector2.ONE
	_w239_empty_chair_framed = true

func _sync_w239_empty_chair() -> void:
	var stage := _w239_empty_chair_stage()
	_apply_w239_empty_chair_framing(stage)
	if stage < 0:
		return
	var own_ids: Array[String] = []
	for key: String in ["goshiwon_open_cg", "goshiwon_closed_cg", "general_open_cg", "general_closed_cg"]:
		var own_id: String = str(W239_PASSED_EMPTY_CHAIR.get_meta(key, ""))
		if own_id.is_empty():
			return
		own_ids.append(own_id)
	if stage == 0:
		# Other results return from this insert, not from an unrelated CG.
		if _event_cg_id not in own_ids:
			return
		var home := _resolve_story_background_id("current_housing")
		var home_texture: Texture2D = ImageRegistry.load_texture(ImageRegistry.get_background(home))
		if home_texture == null:
			return
		_bg_img.texture = home_texture
		_event_background_id = home
		_event_cg_id = ""
		_event_cg_path = ""
		_event_cg_reveal_paragraph = 0
		_current_uses_cg = false
		_apply_story_surface_palette(false, true)
		_configure_living_scene()
		_show_portrait(_resolved_story_surface_portrait_id(), bool(_current.get("bg_focus", false)))
		return
	var cg_id := _w239_empty_chair_cg_id(stage)
	if _current_uses_cg and _event_cg_id == cg_id:
		_apply_w239_empty_chair_framing(stage)
		return
	var path: String = ImageRegistry.get_cg(cg_id)
	var cg_texture: Texture2D = ImageRegistry.load_texture(path, _story_visual_turn()) if not path.is_empty() else null
	if cg_texture == null:
		return
	_clear_result_record_card()
	_set_wedding_lights_out(false, true)
	_bg_img.texture = cg_texture
	_event_cg_id = cg_id
	_event_cg_path = path
	_event_cg_reveal_paragraph = 0
	_current_uses_cg = true
	_apply_story_surface_palette(true, true)
	if is_instance_valid(_direction_camera_tween):
		_direction_camera_tween.kill()
		_direction_camera_tween = null
	_bg_img.scale = Vector2.ONE
	_bg_img.position = Vector2.ZERO
	var insert_event := _current.duplicate(true)
	insert_event["direction"] = {"camera": "none"}
	_configure_living_scene(insert_event)
	_show_portrait("", true)
	if is_instance_valid(_hud_panel):
		_hud_panel.visible = false
	_apply_w239_empty_chair_framing(stage)

func _w240_final_week_lights_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W240_FINAL_WEEK \
		and _pending_result_choice_index == 2

func _w240_final_week_lights_boundaries() -> Array[Vector2i]:
	var boundaries: Array[Vector2i] = []
	if not _w240_final_week_lights_active():
		return boundaries
	var choices: Array = _current.get("choices", [])
	if choices.size() != 3:
		return boundaries
	var prose: String = _fmt(str((choices[2] as Dictionary).get("result_text", "")))
	var sources := prose.split("\n\n")
	if sources.is_empty():
		return boundaries
	var source_index := sources.size() - 1
	var source: String = sources[source_index]
	var prior_end := -1
	for key: String in ["lights_out_anchors", "charging_green_anchors"]:
		var anchors: Dictionary = W240_FINAL_WEEK_LIGHTS.get_meta(key, {})
		var anchor: String = _fmt(str(anchors.get(LocaleManager.language, "")))
		if anchor.is_empty() or prose.count(anchor) != 1 or source.count(anchor) != 1:
			return []
		var anchor_end := source.find(anchor) + anchor.length()
		if anchor_end <= prior_end:
			return []
		prior_end = anchor_end
		# Locate the sentence end in existing viewport pages, never a new cut.
		var cursor := 0
		var boundary := Vector2i(-1, -1)
		for page_index in range(_paragraphs.size()):
			if _story_source_paragraph_index(page_index) != source_index:
				continue
			var page := str(_paragraphs[page_index])
			var page_start := source.find(page, cursor)
			if page_start < 0:
				return []
			if anchor_end > page_start and anchor_end <= page_start + page.length():
				boundary = Vector2i(page_index, anchor_end - page_start)
				break
			cursor = page_start + page.length()
		if boundary.x < 0:
			return []
		boundaries.append(boundary)
	return boundaries

func _w240_final_week_lights_stage() -> int:
	if not _w240_final_week_lights_active():
		return -1
	var boundaries := _w240_final_week_lights_boundaries()
	if boundaries.size() != 2:
		return 0
	var stage := 0
	for boundary: Vector2i in boundaries:
		if _para_index > boundary.x or (_para_index == boundary.x and _type_pos >= boundary.y):
			stage += 1
	return stage

func _w240_final_week_lights_progress_range(stage: int) -> Vector2:
	var boundaries := _w240_final_week_lights_boundaries()
	if stage not in [1, 2] or boundaries.size() != 2:
		return Vector2(-1.0, -1.0)
	var boundary: Vector2i = boundaries[stage - 1]
	var length := maxi(1, str(_paragraphs[boundary.x]).length())
	return Vector2(
		_story_source_page_progress(boundary.x, float(boundary.y - 1) / length),
		_story_source_page_progress(boundary.x, float(boundary.y) / length))

func _sync_w240_final_week_lights() -> void:
	var stage := _w240_final_week_lights_stage()
	if stage < 0:
		return
	var dark_cg: String = str(W240_FINAL_WEEK_LIGHTS.get_meta("dark_cg", ""))
	var green_cg: String = str(W240_FINAL_WEEK_LIGHTS.get_meta("green_cg", ""))
	if dark_cg.is_empty() or green_cg.is_empty() or dark_cg == green_cg:
		return
	if stage == 0:
		# Reflow may return from this insert, never from another scene's CG.
		if _event_cg_id not in [dark_cg, green_cg]:
			return
		var home := _resolve_story_background_id("current_housing")
		var home_texture: Texture2D = ImageRegistry.load_texture(ImageRegistry.get_background(home))
		if home_texture == null:
			return
		_bg_img.texture = home_texture
		_event_background_id = home
		_event_cg_id = ""
		_event_cg_path = ""
		_event_cg_reveal_paragraph = 0
		_current_uses_cg = false
		_apply_story_surface_palette(false, true)
		_configure_living_scene()
		_show_portrait(_resolved_story_surface_portrait_id(), bool(_current.get("bg_focus", false)))
		return
	var cg_id := green_cg if stage == 2 else dark_cg
	if _current_uses_cg and _event_cg_id == cg_id:
		return
	var path: String = ImageRegistry.get_cg(cg_id)
	var cg_texture: Texture2D = ImageRegistry.load_texture(path, _story_visual_turn()) if not path.is_empty() else null
	if cg_texture == null:
		return
	# These are stationary details in the same room; do not restart its audio,
	# create gallery history, or put an opaque blackout over the phone.
	_set_wedding_lights_out(false, true)
	_bg_img.texture = cg_texture
	_event_cg_id = cg_id
	_event_cg_path = path
	_event_cg_reveal_paragraph = 0
	_current_uses_cg = true
	_apply_story_surface_palette(true, true)
	if is_instance_valid(_direction_camera_tween):
		_direction_camera_tween.kill()
		_direction_camera_tween = null
	_bg_img.scale = Vector2.ONE
	_bg_img.position = Vector2.ZERO
	var insert_event := _current.duplicate(true)
	insert_event["direction"] = {"camera": "none"}
	_configure_living_scene(insert_event)
	_show_portrait("", true)
	if is_instance_valid(_hud_panel):
		_hud_panel.visible = false

func _is_wedding_night_result() -> bool:
	return _pending_after_result and _pending_result_choice_index in [0, 1] \
		and str(_current.get("id", "")) in [
			"arc_daeun_wedding_night_choice", "arc_jiyeon_wedding_night_choice"]

func _is_first_year_close_lights_out() -> bool:
	return _pending_after_result and _pending_result_choice_index == 2 \
		and str(_current.get("id", "")) in FIRST_YEAR_CLOSE_LIGHTS_OUT_EVENTS \
		and _story_source_paragraph_index(_para_index) == 1

func _is_last_wedding_night_page() -> bool:
	return _is_wedding_night_result() and _para_index >= 0 \
		and _para_index + 1 < _paragraphs.size() \
		and _story_source_paragraph_index(_para_index) == 0 \
		and _story_source_paragraph_index(_para_index + 1) == 1

func _wedding_night_type_position(position: int, length: int, source_progress: float) -> int:
	# A shorter locale can round an unread last character up to a full page.
	if source_progress < 1.0 and _is_last_wedding_night_page():
		return mini(position, maxi(0, length - 1))
	return position

func _sync_wedding_lights_out(immediate: bool) -> void:
	if _wedding_lights_out_handoff:
		return
	var lights_out := _is_first_year_close_lights_out() or (
		not _typing and not _current_uses_cg and _is_last_wedding_night_page())
	if lights_out or (is_instance_valid(_wedding_lights_out) and _wedding_lights_out.visible):
		_set_wedding_lights_out(lights_out, immediate)

func _set_wedding_lights_out(enabled: bool, immediate: bool) -> void:
	if is_instance_valid(_wedding_lights_out_tween):
		_wedding_lights_out_tween.kill()
		_wedding_lights_out_tween = null
	if not is_instance_valid(_wedding_lights_out):
		return
	var was_visible := _wedding_lights_out.visible
	_wedding_lights_out.visible = enabled
	if not enabled or immediate or _living_reduced_motion():
		_wedding_lights_out.modulate.a = 1.0
	elif not was_visible:
		_wedding_lights_out.modulate.a = 0.0
		_wedding_lights_out_tween = create_tween()
		_wedding_lights_out_tween.tween_property(
			_wedding_lights_out, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)

func _complete_typing() -> void:
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		_autumn_playback._finish_preview(self)
	_type_pos = _type_full.length()
	_typing = false
	_body_lbl.text = _type_full
	_maybe_play_w208_scan()
	_maybe_play_w190_paper()
	_maybe_play_w227_pen()
	_maybe_play_w230_pen()
	_maybe_play_w235_paper()
	_maybe_play_w237_page()
	_maybe_play_w239_pen()
	_maybe_play_w239_paper()
	_maybe_play_w240_general_pen()
	_maybe_play_w240_outbound_pen()
	_sync_w240_final_week_lights()
	_sync_w239_empty_chair()
	_sync_wedding_lights_out(false)
	_record_current_dialogue_source()
	if not _ensemble.occupants.is_empty() and not _name_panel.visible and not _advance_hold_active and not _living_reduced_motion() \
			and _para_index + 1 < _paragraphs.size():
		var next := _story_source_paragraph_index(_para_index + 1)
		var guests: Array = _dialogue_section().get("guests", [])
		if next > _story_source_paragraph_index(_para_index) and next < guests.size() and guests[next].is_empty():
			_ensemble.farewell()
	if _pending_after_result and not _read_only_replay and _para_index == _paragraphs.size() - 1:
		_scene_end_remaining = float(SCENE_END_HOLDS.data.get(str(_current.get("id", "")), 0.0))
		if _scene_end_remaining > 0.0:
			_reset_advance_hold()
			_continue_hint.hide()
			return
	if _should_begin_direction_hold():
		_begin_direction_hold()
		return
	_refresh_continue_hint_text()
	_continue_hint.visible = true
	_arm_auto_advance(_type_full)
	# 길게 읽기는 현재 사건의 마지막 문장에서 멈춘다. 같은 물리 입력이
	# 선택지를 열거나 결과 뒤의 다음 사건까지 넘기지 않게 하는 경계다.
	if _advance_hold_active and _para_index >= _paragraphs.size() - 1:
		_reset_advance_hold()

# ── 타이핑 효과 ───────────────────────────────────────────────
var _type_accum: float = 0.0

func _w208_scan_reveal_position(full_text: String, page_index: int = -1) -> int:
	if page_index < 0:
		page_index = _para_index
	if _read_only_replay or _pending_after_result or _story_source_paragraph_index(page_index) != 1 \
			or str(_current.get("id", "")) != W208_REFERENCE_DELIVERY:
		return -1
	var anchors: Dictionary = W208_DOCUMENT_SCAN.get_meta("reveal_anchors", {})
	var anchor: String = str(anchors.get(LocaleManager.language, ""))
	var sources := _resolved_story_description(_current).split("\n\n")
	if anchor.is_empty() or sources.size() != 4 or sources[1].count(anchor) != 1:
		return -1
	# Finish revealing the scan clause, not the paper preparation that precedes it.
	var source: String = sources[1]
	var anchor_end := source.find(anchor) + anchor.length()
	# Viewport pagination may break inside the clause; preserve the existing pages.
	var cursor := 0
	for previous_page in range(_first_story_page_for_source(1), page_index):
		var page := str(_paragraphs[previous_page])
		var previous_start := source.find(page, cursor)
		if previous_start < 0:
			return -1
		cursor = previous_start + page.length()
	var page_start := source.find(full_text, cursor)
	if page_start < 0 or anchor_end > page_start + full_text.length():
		return -1
	return maxi(0, anchor_end - page_start)

func _w208_scan_progress_range() -> Vector2:
	if str(_current.get("id", "")) != W208_REFERENCE_DELIVERY or _pending_after_result or _read_only_replay:
		return Vector2(-1.0, -1.0)
	for page_index in range(_paragraphs.size()):
		if _story_source_paragraph_index(page_index) != 1:
			continue
		var page := str(_paragraphs[page_index])
		var reveal_at := _w208_scan_reveal_position(page, page_index)
		if reveal_at > 0:
			return Vector2(
				_story_source_page_progress(page_index, float(reveal_at - 1) / page.length()),
				_story_source_page_progress(page_index, float(reveal_at) / page.length()))
	return Vector2(-1.0, -1.0)

func _rebind_w208_scan_reveal() -> void:
	_w208_scan_reveal_at = -1
	if _w208_scan_consumed or _read_only_replay \
			or str(_current.get("id", "")) != W208_REFERENCE_DELIVERY or _pending_after_result:
		return
	if _story_source_paragraph_index(_para_index) > 1:
		_w208_scan_consumed = true
		return
	var reveal_at := _w208_scan_reveal_position(_type_full)
	if reveal_at < 0:
		return
	if _type_pos >= reveal_at:
		_w208_scan_consumed = true
	elif _typing:
		_w208_scan_reveal_at = reveal_at

func _maybe_play_w208_scan() -> void:
	if _w208_scan_reveal_at < 0 or _type_pos < _w208_scan_reveal_at:
		return
	_w208_scan_reveal_at = -1
	_w208_scan_consumed = true
	AudioManager.play("document_scan", -5.0)

func _is_w190_belongings_scene() -> bool:
	# Use the very same selector as the passed-only prose and CG. A frozen
	# gallery reads its encounter, never the current run's father's state.
	return str(_current.get("id", "")) in W190_BELONGINGS_IDS \
		and _known_flag_condition_matches("father_passed")

func _w190_paper_prose_active() -> bool:
	return _is_w190_belongings_scene() and not _read_only_replay \
		and not _pending_after_result and not _showing_choices

func _w190_paper_source_index() -> int:
	match str(_current.get("id", "")):
		"arc_y4_year_close_daeun": return 1
		"arc_y4_year_close_unattached": return 0
	return -1

func _w190_paper_contract(page_index: int = -1) -> Dictionary:
	if not _w190_paper_prose_active():
		return {}
	if page_index < 0:
		page_index = _para_index
	var source_index := _w190_paper_source_index()
	if _story_source_paragraph_index(page_index) != source_index:
		return {}
	var rows: Dictionary = W190_BELONGINGS_PAPER.get_meta("paper_anchors", {})
	var anchors: Dictionary = rows.get(str(_current.get("id", "")), {})
	var anchor: String = _fmt(str(anchors.get(LocaleManager.language, "")))
	var passed_map: Dictionary = _current.get("description_if_known", {})
	var body: String = _fmt(str(passed_map.get("father_passed", "")))
	var body_sources := body.split("\n\n")
	var resolved := _resolved_story_description(_current)
	var sources := resolved.split("\n\n")
	# The two authored body paragraphs may have a preserved medical-memory
	# suffix. That suffix is not a new handling action or a reason to move it.
	if anchor.is_empty() or body_sources.size() != 2 \
			or sources.size() < 2 or source_index < 0 \
			or body_sources[source_index].count(anchor) != 1 \
			or sources[source_index].count(anchor) != 1 or resolved.count(anchor) != 1:
		return {}
	return {"source_index": source_index, "source": sources[source_index], "anchor": anchor}

func _w190_paper_reveal_position(full_text: String, page_index: int = -1) -> int:
	if page_index < 0:
		page_index = _para_index
	var contract := _w190_paper_contract(page_index)
	if contract.is_empty():
		return -1
	var source := str(contract["source"])
	var anchor := str(contract["anchor"])
	var source_index := int(contract["source_index"])
	var anchor_end := source.find(anchor) + anchor.length()
	var cursor := 0
	for previous_page in range(_first_story_page_for_source(source_index), page_index):
		var previous_text := str(_paragraphs[previous_page])
		var previous_start := source.find(previous_text, cursor)
		if previous_start < 0:
			return -1
		cursor = previous_start + previous_text.length()
	var page_start := source.find(full_text, cursor)
	if page_start < 0 or anchor_end > page_start + full_text.length():
		return -1
	return maxi(0, anchor_end - page_start)

func _w190_paper_progress_range() -> Vector2:
	if not _w190_paper_prose_active():
		return Vector2(-1.0, -1.0)
	var source_index := _w190_paper_source_index()
	for page_index in range(_paragraphs.size()):
		if _story_source_paragraph_index(page_index) != source_index:
			continue
		var page := str(_paragraphs[page_index])
		var reveal_at := _w190_paper_reveal_position(page, page_index)
		if reveal_at > 0:
			return Vector2(
				_story_source_page_progress(page_index, float(reveal_at - 1) / page.length()),
				_story_source_page_progress(page_index, float(reveal_at) / page.length()))
	return Vector2(-1.0, -1.0)

func _rebind_w190_paper_reveal() -> void:
	_w190_paper_reveal_at = -1
	if not _w190_paper_prose_active():
		return
	if _story_source_paragraph_index(_para_index) > _w190_paper_source_index():
		_w190_paper_consumed = true
		return
	if _w190_paper_consumed:
		return
	var reveal_at := _w190_paper_reveal_position(_type_full)
	if reveal_at < 0:
		return
	if _type_pos >= reveal_at:
		_w190_paper_consumed = true
	elif _typing:
		_w190_paper_reveal_at = reveal_at

func _maybe_play_w190_paper() -> void:
	if not _w190_paper_prose_active() or _w190_paper_consumed \
			or _w190_paper_reveal_at < 0 or _type_pos < _w190_paper_reveal_at:
		return
	_w190_paper_reveal_at = -1
	_w190_paper_consumed = true
	AudioManager.play("paper_handle", -8.0)

func _w227_write_source() -> int:
	# Limited filing starts with the clerk removing fields. Only then does Minjun sign.
	return 1 if _pending_result_choice_index == 1 else 0

func _w227_pen_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W227_FILING \
		and _pending_result_choice_index in [1, 3]

func _w230_pen_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W230_CAFE \
		and _pending_result_choice_index in [0, 1, 2]

func _w235_paper_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W235_NOTICE \
		and _pending_result_choice_index == 0

func _w237_page_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W237_RECORD \
		and _pending_result_choice_index == 0

func _w239_pen_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W239_FATHER_ALIVE \
		and _pending_result_choice_index == 2

func _w239_paper_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W239_FATHER_PASSED \
		and _pending_result_choice_index in [0, 2]

func _w240_general_pen_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W240_GENERAL_SACRIFICE \
		and _pending_result_choice_index in [0, 1]

func _w240_outbound_pen_result_active() -> bool:
	return not _read_only_replay and _pending_after_result \
		and str(_current.get("id", "")) == W240_GENERAL_OUTBOUND \
		and _pending_result_choice_index == 1

func _physical_cue_result_active() -> bool:
	return _w227_pen_result_active() or _w230_pen_result_active() \
		or _w235_paper_result_active() or _w237_page_result_active() \
		or _w239_pen_result_active() or _w239_paper_result_active() \
		or _w240_general_pen_result_active() or _w240_outbound_pen_result_active()

func _w227_pen_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _ballpoint_write_reveal_position(full_text, page_index) if _w227_pen_result_active() else -1

func _w230_pen_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _ballpoint_write_reveal_position(full_text, page_index) if _w230_pen_result_active() else -1

func _w235_paper_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _physical_cue_reveal_position(full_text, page_index) if _w235_paper_result_active() else -1

func _w237_page_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _physical_cue_reveal_position(full_text, page_index) if _w237_page_result_active() else -1

func _w239_pen_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _physical_cue_reveal_position(full_text, page_index) if _w239_pen_result_active() else -1

func _w239_paper_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _physical_cue_reveal_position(full_text, page_index) if _w239_paper_result_active() else -1

func _w240_general_pen_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _physical_cue_reveal_position(full_text, page_index) if _w240_general_pen_result_active() else -1

func _w240_outbound_pen_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _physical_cue_reveal_position(full_text, page_index) if _w240_outbound_pen_result_active() else -1

func _ballpoint_write_contract(page_index: int = -1) -> Dictionary:
	# Keep the pen-only API and its dictionary shape; paper is not a ballpoint.
	if not (_w227_pen_result_active() or _w230_pen_result_active()):
		return {}
	var contract: Dictionary = _physical_cue_contract(page_index)
	contract.erase("sfx")
	return contract

func _physical_cue_contract(page_index: int = -1) -> Dictionary:
	if page_index < 0:
		page_index = _para_index
	var source_index := _story_source_paragraph_index(page_index)
	var choices: Array = _current.get("choices", [])
	var anchors: Dictionary = {}
	var expected_sources := 2
	var volume_db := -5.0
	var sound_id: String = "pen_ballpoint"
	# Closed to these eight reviewed events; no inferred action/tag fallback.
	if _w227_pen_result_active() and source_index == _w227_write_source() and choices.size() == 4:
		var rows: Dictionary = W227_BALLPOINT_WRITE.get_meta("write_anchors", {})
		anchors = rows.get(str(_pending_result_choice_index), {})
	elif _w230_pen_result_active() and source_index in [0, 1] and choices.size() == 3:
		var rows: Dictionary = W230_CAFE_WRITE.get_meta("write_anchors", {})
		var by_source: Dictionary = rows.get(str(_pending_result_choice_index), {})
		anchors = by_source.get(str(source_index), {})
		volume_db = -6.0 if _pending_result_choice_index == 1 else -7.0
	elif _w235_paper_result_active() and source_index == 1 and choices.size() == 1:
		anchors = W235_NOTICE_RETURN.get_meta("return_anchors", {})
		volume_db = -8.0
		sound_id = "paper_handle"
	elif _w237_page_result_active() and source_index == 1 and choices.size() == 2:
		anchors = W237_RECORD_PAGE_TURN.get_meta("page_turn_anchors", {})
		volume_db = -7.0
		sound_id = "page_turn"
	elif _w239_pen_result_active() and source_index == 0 and choices.size() == 3:
		anchors = W239_ALIVE_NAME_WRITE.get_meta("write_anchors", {})
		volume_db = -7.0
	elif _w239_paper_result_active() and source_index == 0 and choices.size() == 3:
		var rows: Dictionary = W239_PASSED_PAPER_ACTIONS.get_meta("paper_anchors", {})
		anchors = rows.get(str(_pending_result_choice_index), {})
		expected_sources = 2 if _pending_result_choice_index == 0 else 1
		volume_db = -8.0
		sound_id = "paper_handle"
	elif _w240_general_pen_result_active() and source_index == 0 and choices.size() == 2:
		var rows: Dictionary = W240_GENERAL_SACRIFICE_WRITE.get_meta("write_anchors", {})
		anchors = rows.get(str(_pending_result_choice_index), {})
		volume_db = -5.0 if _pending_result_choice_index == 0 else -6.0
	elif _w240_outbound_pen_result_active() and source_index == 0 and choices.size() == 3:
		anchors = W240_GENERAL_OUTBOUND_WRITE.get_meta("write_anchors", {})
		expected_sources = 3
		volume_db = -6.0
	else:
		return {}
	var anchor: String = _fmt(str(anchors.get(LocaleManager.language, "")))
	var prose: String = _fmt(str((choices[_pending_result_choice_index] as Dictionary).get("result_text", "")))
	var sources := prose.split("\n\n")
	if anchor.is_empty() or sources.size() != expected_sources \
			or prose.count(anchor) != 1 or sources[source_index].count(anchor) != 1:
		return {}
	return {"source_index": source_index, "source": sources[source_index],
		"anchor": anchor, "volume_db": volume_db, "sfx": sound_id}

func _ballpoint_write_reveal_position(full_text: String, page_index: int = -1) -> int:
	return _physical_cue_reveal_position(full_text, page_index) \
		if _w227_pen_result_active() or _w230_pen_result_active() else -1

func _physical_cue_reveal_position(full_text: String, page_index: int = -1) -> int:
	if page_index < 0:
		page_index = _para_index
	var contract: Dictionary = _physical_cue_contract(page_index)
	if contract.is_empty():
		return -1
	var source: String = str(contract.get("source", ""))
	var anchor: String = str(contract.get("anchor", ""))
	var source_index := int(contract.get("source_index", -1))
	var anchor_end := source.find(anchor) + anchor.length()
	# Locate the clause inside existing viewport pages; do not insert a new cut.
	var cursor := 0
	for previous_page in range(_first_story_page_for_source(source_index), page_index):
		var page := str(_paragraphs[previous_page])
		var previous_start := source.find(page, cursor)
		if previous_start < 0:
			return -1
		cursor = previous_start + page.length()
	var page_start := source.find(full_text, cursor)
	if page_start < 0 or anchor_end > page_start + full_text.length():
		return -1
	return maxi(0, anchor_end - page_start)

func _w227_pen_progress_range() -> Vector2:
	if not _w227_pen_result_active():
		return Vector2(-1.0, -1.0)
	return _ballpoint_write_progress_range(_w227_write_source())

func _w230_pen_progress_range(source_index: int = -1) -> Vector2:
	if not _w230_pen_result_active():
		return Vector2(-1.0, -1.0)
	return _ballpoint_write_progress_range(_story_source_paragraph_index(_para_index) if source_index < 0 else source_index)

func _w235_paper_progress_range() -> Vector2:
	return _physical_cue_progress_range(1) if _w235_paper_result_active() else Vector2(-1.0, -1.0)

func _w237_page_progress_range() -> Vector2:
	return _physical_cue_progress_range(1) if _w237_page_result_active() else Vector2(-1.0, -1.0)

func _w239_pen_progress_range() -> Vector2:
	return _physical_cue_progress_range(0) if _w239_pen_result_active() else Vector2(-1.0, -1.0)

func _w239_paper_progress_range() -> Vector2:
	return _physical_cue_progress_range(0) if _w239_paper_result_active() else Vector2(-1.0, -1.0)

func _w240_general_pen_progress_range() -> Vector2:
	return _physical_cue_progress_range(0) if _w240_general_pen_result_active() else Vector2(-1.0, -1.0)

func _w240_outbound_pen_progress_range() -> Vector2:
	return _physical_cue_progress_range(0) if _w240_outbound_pen_result_active() else Vector2(-1.0, -1.0)

func _ballpoint_write_progress_range(source_index: int) -> Vector2:
	return _physical_cue_progress_range(source_index) \
		if _w227_pen_result_active() or _w230_pen_result_active() else Vector2(-1.0, -1.0)

func _physical_cue_progress_range(source_index: int) -> Vector2:
	for page_index in range(_paragraphs.size()):
		if _story_source_paragraph_index(page_index) != source_index:
			continue
		var page := str(_paragraphs[page_index])
		var reveal_at := _physical_cue_reveal_position(page, page_index)
		if reveal_at > 0:
			return Vector2(
				_story_source_page_progress(page_index, float(reveal_at - 1) / page.length()),
				_story_source_page_progress(page_index, float(reveal_at) / page.length()))
	return Vector2(-1.0, -1.0)

func _rebind_w227_pen_reveal() -> void:
	_rebind_ballpoint_write(W227_FILING)

func _rebind_w230_pen_reveal() -> void:
	_rebind_ballpoint_write(W230_CAFE)

func _rebind_w235_paper_reveal() -> void:
	_rebind_physical_cue(W235_NOTICE)

func _rebind_w237_page_reveal() -> void:
	_rebind_physical_cue(W237_RECORD)

func _rebind_w239_pen_reveal() -> void:
	_rebind_physical_cue(W239_FATHER_ALIVE)

func _rebind_w239_paper_reveal() -> void:
	_rebind_physical_cue(W239_FATHER_PASSED)

func _rebind_w240_general_pen_reveal() -> void:
	_rebind_physical_cue(W240_GENERAL_SACRIFICE)

func _rebind_w240_outbound_pen_reveal() -> void:
	_rebind_physical_cue(W240_GENERAL_OUTBOUND)

func _ballpoint_write_consumed(source_index: int) -> bool:
	return _w227_pen_consumed if _w227_pen_result_active() \
		else bool(_w230_pen_consumed.get(str(source_index), false))

func _consume_ballpoint_write(source_index: int) -> void:
	if _w227_pen_result_active():
		_w227_pen_consumed = true
	elif _w230_pen_result_active():
		_w230_pen_consumed[str(source_index)] = true

func _physical_cue_consumed(source_index: int) -> bool:
	if _w240_outbound_pen_result_active():
		return _w240_outbound_pen_consumed
	if _w240_general_pen_result_active():
		return _w240_general_pen_consumed
	if _w239_paper_result_active():
		return _w239_paper_consumed
	if _w239_pen_result_active():
		return _w239_pen_consumed
	if _w237_page_result_active():
		return _w237_page_consumed
	return _w235_paper_consumed if _w235_paper_result_active() else _ballpoint_write_consumed(source_index)

func _consume_physical_cue(source_index: int) -> void:
	if _w240_outbound_pen_result_active():
		_w240_outbound_pen_consumed = true
	elif _w240_general_pen_result_active():
		_w240_general_pen_consumed = true
	elif _w239_paper_result_active():
		_w239_paper_consumed = true
	elif _w239_pen_result_active():
		_w239_pen_consumed = true
	elif _w237_page_result_active():
		_w237_page_consumed = true
	elif _w235_paper_result_active():
		_w235_paper_consumed = true
	else:
		_consume_ballpoint_write(source_index)

func _set_ballpoint_reveal_at(event_id: String, reveal_at: int) -> void:
	if event_id == W227_FILING:
		_w227_pen_reveal_at = reveal_at
	elif event_id == W230_CAFE:
		_w230_pen_reveal_at = reveal_at

func _set_physical_reveal_at(event_id: String, reveal_at: int) -> void:
	if event_id == W240_GENERAL_OUTBOUND:
		_w240_outbound_pen_reveal_at = reveal_at
	elif event_id == W240_GENERAL_SACRIFICE:
		_w240_general_pen_reveal_at = reveal_at
	elif event_id == W239_FATHER_PASSED:
		_w239_paper_reveal_at = reveal_at
	elif event_id == W239_FATHER_ALIVE:
		_w239_pen_reveal_at = reveal_at
	elif event_id == W237_RECORD:
		_w237_page_reveal_at = reveal_at
	elif event_id == W235_NOTICE:
		_w235_paper_reveal_at = reveal_at
	else:
		_set_ballpoint_reveal_at(event_id, reveal_at)

func _rebind_ballpoint_write(event_id: String) -> void:
	if event_id in [W227_FILING, W230_CAFE]:
		_rebind_physical_cue(event_id)

func _rebind_physical_cue(event_id: String) -> void:
	_set_physical_reveal_at(event_id, -1)
	if str(_current.get("id", "")) != event_id \
			or not _physical_cue_result_active():
		return
	var source_index := _story_source_paragraph_index(_para_index)
	if event_id == W227_FILING and source_index > _w227_write_source():
		_w227_pen_consumed = true
		return
	if event_id == W239_FATHER_ALIVE and source_index > 0:
		_w239_pen_consumed = true
		return
	if event_id == W239_FATHER_PASSED and source_index > 0:
		_w239_paper_consumed = true
		return
	if event_id == W240_GENERAL_SACRIFICE and source_index > 0:
		_w240_general_pen_consumed = true
		return
	if event_id == W240_GENERAL_OUTBOUND and source_index > 0:
		_w240_outbound_pen_consumed = true
		return
	if event_id == W230_CAFE:
		for earlier_source in range(source_index):
			_w230_pen_consumed[str(earlier_source)] = true
	if event_id == W235_NOTICE and source_index > 1:
		_w235_paper_consumed = true
		return
	if event_id == W237_RECORD and source_index > 1:
		_w237_page_consumed = true
		return
	if _physical_cue_consumed(source_index):
		return
	var reveal_at := _physical_cue_reveal_position(_type_full)
	if reveal_at < 0:
		return
	if _type_pos >= reveal_at:
		_consume_physical_cue(source_index)
	elif _typing:
		_set_physical_reveal_at(event_id, reveal_at)

func _maybe_play_w227_pen() -> void:
	_maybe_play_ballpoint_write(W227_FILING)

func _maybe_play_w230_pen() -> void:
	_maybe_play_ballpoint_write(W230_CAFE)

func _maybe_play_w235_paper() -> void:
	_maybe_play_physical_cue(W235_NOTICE)

func _maybe_play_w237_page() -> void:
	_maybe_play_physical_cue(W237_RECORD)

func _maybe_play_w239_pen() -> void:
	_maybe_play_physical_cue(W239_FATHER_ALIVE)

func _maybe_play_w239_paper() -> void:
	_maybe_play_physical_cue(W239_FATHER_PASSED)

func _maybe_play_w240_general_pen() -> void:
	_maybe_play_physical_cue(W240_GENERAL_SACRIFICE)

func _maybe_play_w240_outbound_pen() -> void:
	_maybe_play_physical_cue(W240_GENERAL_OUTBOUND)

func _maybe_play_ballpoint_write(event_id: String) -> void:
	if event_id in [W227_FILING, W230_CAFE]:
		_maybe_play_physical_cue(event_id)

func _maybe_play_physical_cue(event_id: String) -> void:
	if str(_current.get("id", "")) != event_id \
			or not _physical_cue_result_active():
		return
	var source_index := _story_source_paragraph_index(_para_index)
	var reveal_at := _w227_pen_reveal_at if event_id == W227_FILING else _w230_pen_reveal_at
	if event_id == W235_NOTICE:
		reveal_at = _w235_paper_reveal_at
	elif event_id == W237_RECORD:
		reveal_at = _w237_page_reveal_at
	elif event_id == W239_FATHER_ALIVE:
		reveal_at = _w239_pen_reveal_at
	elif event_id == W239_FATHER_PASSED:
		reveal_at = _w239_paper_reveal_at
	elif event_id == W240_GENERAL_SACRIFICE:
		reveal_at = _w240_general_pen_reveal_at
	elif event_id == W240_GENERAL_OUTBOUND:
		reveal_at = _w240_outbound_pen_reveal_at
	if _physical_cue_consumed(source_index) or reveal_at < 0 or _type_pos < reveal_at:
		return
	var contract: Dictionary = _physical_cue_contract()
	if contract.is_empty():
		return
	_set_physical_reveal_at(event_id, -1)
	_consume_physical_cue(source_index)
	# Existing recording cooldowns retain an ongoing sound on rapid skips. Never
	# bypass them or schedule an effect after its page has been left.
	var sound_id: String = str(contract.get("sfx", ""))
	AudioManager.play(sound_id, float(contract.get("volume_db", -5.0)))

func _remember_run_view() -> void:
	if _read_only_replay or not FULL_STORY_FLOW.is_full_run() or _is_chapter_card or not _pending_restore_context.is_empty():
		return
	var id := str(_current.get("id", ""))
	if _conversation.visible:
		# Preserve the final bus CG (priority 2) over dinner coverage.
		YEAR_MEMORY.remember(id, _conversation.texture, int(_pending_after_result))
		return
	if id == DECISION_PHONE.TABLE and _pending_after_result and not DECISION_PHONE.overlapping_evening().is_empty():
		var destination := str(_current.choices[0].get("result_background", "")) if _pending_result_choice_index == 0 else DECISION_PHONE.cart_location()
		if _bg_img.texture != null and _bg_img.texture.resource_path == ImageRegistry.get_background(destination):
			YEAR_MEMORY.remember(id, _bg_img.texture, 5)
			return
	if id == DECISION_PHONE.TABLE and is_instance_valid(_decision_phone) and not _pending_after_result and _story_source_paragraph_index(_para_index) > 0:
		YEAR_MEMORY.remember(id, DECISION_PHONE.CHAIR, 4)
	elif id == DECISION_PHONE.KEY_PHOTO and is_instance_valid(_decision_phone):
		YEAR_MEMORY.remember(id, DECISION_PHONE.OFFICE_KEY, 4)
	elif _object_insert.texture in [_object_insert.CUPS, _object_insert.TAG]:
		YEAR_MEMORY.remember(id, _object_insert.texture, 4)
	elif id == M03_JIYEON_CRASH and _event_background_id == M03_CRASH_IMPACT:
		YEAR_MEMORY.remember(id, _bg_img.texture, 4)
	else:
		var priority := 2 if _current_uses_cg else int(_pending_after_result)
		YEAR_MEMORY.remember(id, _bg_img.texture, priority)

func _start_typing(full_text: String, live_advance: bool = false):
	if (_current.get("id") == DECISION_PHONE.TABLE or _current.get("id") in DECISION_PHONE.REMOTE_OBJECTS) and not _pending_after_result and not _showing_choices:
		_present_decision_phone("", "", true)
	_sync_ward_home_page()
	_sync_dialogue_band_speaker()
	_remember_run_view()
	_sync_w125_cafe_nameplate()
	_type_full = full_text
	_w208_scan_reveal_at = -1
	_w190_paper_reveal_at = -1
	_w227_pen_reveal_at = -1
	_w230_pen_reveal_at = -1
	_w235_paper_reveal_at = -1
	_w237_page_reveal_at = -1
	_w239_pen_reveal_at = -1
	_w239_paper_reveal_at = -1
	_w240_general_pen_reveal_at = -1
	_w240_outbound_pen_reveal_at = -1
	_type_pos = 0
	_type_accum = 0.0
	# Nothing blocks input. One confirmation still reveals the entire page.
	if live_advance and not _advance_hold_active and not _living_reduced_motion():
		var source := _story_source_paragraph_index(_para_index)
		if _para_index == _first_story_page_for_source(source) \
				and _dialogue_section().get("acting", {}).get(str(source), {}).get("pause", false):
			_type_accum = -0.18
	_typing = true
	_auto_wait = -1.0
	_body_lbl.text = ""
	_continue_hint.visible = false
	if live_advance:
		_rebind_w208_scan_reveal()
	# The solitary W190 action is on its initial source0. Arming is silent;
	# cold/hot restore rebinds again after setting the actual saved type cursor.
	_rebind_w190_paper_reveal()
	_rebind_w227_pen_reveal()
	_rebind_w230_pen_reveal()
	_rebind_w235_paper_reveal()
	_rebind_w237_page_reveal()
	_rebind_w239_pen_reveal()
	_rebind_w239_paper_reveal()
	_rebind_w240_general_pen_reveal()
	_rebind_w240_outbound_pen_reveal()
	_sync_w240_final_week_lights()
	_sync_w239_empty_chair()
	_sync_wedding_lights_out(true)
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		_autumn_playback.enter(self,live_advance)

func _process(delta):
	if is_instance_valid(_time_card) or SceneTransition.card_blocks_input():
		return
	if _first_paragraph_waiting_for_cover:
		_first_paragraph_waiting_for_cover = false
		_start_first_paragraph()
	_refresh_auto_button()
	_refresh_dialogue_log_button()
	# 설정을 읽는 동안 장면도 함께 멈춘다. 타이핑·AUTO·연출 홀드가
	# 모달 뒤에서 진행되면 언어/글자 크기를 확인할 시간이 사라진다.
	if is_instance_valid(_audio_settings_popup) \
			or is_instance_valid(_dialogue_log_popup):
		return
	# 새 장소가 완전히 드러나기 전에는 첫 문장과 AUTO를 진행하지 않는다.
	if _scene_end_remaining > 0.0:
		_scene_end_remaining = maxf(0.0, _scene_end_remaining - delta)
		if _scene_end_remaining == 0.0:
			_refresh_continue_hint_text()
			_continue_hint.show()
			_arm_auto_advance(_type_full)
		return
	if _story_scene_transition_active:
		return
	if is_instance_valid(_cash_slip) and _cash_slip.visible:
		_cash_slip.align_to_dialogue(_body_lbl.offset_left, _name_panel.visible)
		if not is_instance_valid(_interaction_beat):
			_cash_slip.advance_reading_time(delta)
	if _direction_hold_active:
		_direction_hold_remaining -= delta
		if _direction_hold_remaining <= 0.0:
			_direction_hold_active = false
			_direction_hold_remaining = 0.0
			# An authored hold is a minimum dramatic beat, not permission to hide
			# unread final prose. Manual reading still needs a fresh advance;
			# opted-in AUTO returns to its normal reading delay before choices.
			_refresh_continue_hint_text()
			_continue_hint.visible = true
			_arm_auto_advance(_type_full)
		return
	if _direction_beat_waiting:
		_direction_beat_remaining -= delta
		if _direction_beat_remaining <= 0.0:
			_finish_direction_beat()
		return
	if (_current.has("autumn_pages") or _current.has("family_pages")) and _autumn_playback.tick(self, delta):
		return
	_process_advance_hold(delta)
	if not _typing:
		if _can_auto_advance():
			_auto_wait -= delta
			if _auto_wait <= 0.0:
				_auto_wait = -1.0
				_on_advance()
		return
	_type_accum += delta
	var interval: float = _direction_type_interval()
	while _type_accum >= interval and _type_pos < _type_full.length():
		_type_accum -= interval
		_type_pos += 1
	if _type_pos >= _type_full.length():
		_complete_typing()
	else:
		_body_lbl.text = _type_full.substr(0, _type_pos)
		_maybe_play_w208_scan()
		_maybe_play_w190_paper()
		_maybe_play_w227_pen()
		_maybe_play_w230_pen()
		_maybe_play_w235_paper()
		_maybe_play_w237_page()
		_maybe_play_w239_pen()
		_maybe_play_w239_paper()
		_maybe_play_w240_general_pen()
		_maybe_play_w240_outbound_pen()
		_sync_w240_final_week_lights()
		_sync_w239_empty_chair()

func _begin_advance_hold() -> void:
	if _cash_slip_blocks_advance() or _showing_choices or _is_chapter_card or _auto_mode \
			or _story_scene_transition_active \
			or _direction_hold_active or _direction_beat_waiting \
			or is_instance_valid(_audio_settings_popup) \
			or is_instance_valid(_dialogue_log_popup):
		return
	_advance_hold_active = true
	_advance_hold_wait = ADVANCE_HOLD_INITIAL_DELAY
	_advance_hold_event_id = str(_current.get("id", ""))

func _reset_advance_hold() -> void:
	_advance_hold_active = false
	_advance_hold_wait = 0.0
	_advance_hold_event_id = ""

func _process_advance_hold(delta: float) -> void:
	if not _advance_hold_active:
		return
	if _transitioning or _showing_choices or _is_chapter_card \
			or _story_scene_transition_active \
			or _direction_hold_active or _direction_beat_waiting \
			or is_instance_valid(_interaction_beat) \
			or is_instance_valid(_audio_settings_popup) \
			or is_instance_valid(_dialogue_log_popup) \
			or str(_current.get("id", "")) != _advance_hold_event_id:
		_reset_advance_hold()
		return
	_advance_hold_wait -= delta
	if _advance_hold_wait > 0.0:
		return
	# 마지막 문단은 타이핑만 완성하고 정지한다. 선택 확정과 장면 이동은
	# 언제나 새로 누른 한 번의 입력을 요구한다.
	if _para_index >= _paragraphs.size() - 1:
		if _typing:
			_complete_typing()
		else:
			_reset_advance_hold()
		return
	_on_advance()
	_advance_hold_wait = ADVANCE_HOLD_REPEAT_DELAY

# ── 입력: 클릭하여 진행 ───────────────────────────────────────
func _on_advance():
	if is_instance_valid(_time_card) or SceneTransition.card_blocks_input() or _first_paragraph_waiting_for_cover:
		return
	# A fresh confirmation may skip the ending pause. Its timer never leaves the scene.
	_scene_end_remaining = 0.0
	if is_instance_valid(_interaction_beat):
		# Automation and story advance never wait on a hands-on beat.
		_interaction_beat.call("auto_complete")
		return
	if _transitioning or _story_scene_transition_active \
			or _showing_choices or is_instance_valid(_audio_settings_popup) \
			or is_instance_valid(_dialogue_log_popup):
		return
	if _direction_hold_active:
		return
	if _direction_beat_waiting:
		_finish_direction_beat()
		return
	# 챕터 카드 모드 — 클릭하면 첫 번째 선택지 자동 적용 후 진행
	if _is_chapter_card:
		_chapter_card_advance()
		return
	# 타이핑 중이면 즉시 완성
	if _typing:
		_complete_typing()
		return
	if _cash_slip_blocks_advance():
		return
	# 다음 문단
	var previous_source_index := _story_source_paragraph_index(_para_index)
	_para_index += 1
	if _thought_source == previous_source_index and _para_index == _paragraphs.size():
		_refresh_story_speaker_language()
	if _para_index < _paragraphs.size():
		var source_index := _story_source_paragraph_index(_para_index)
		_apply_authored_result_location(true)
		if not _read_only_replay and not _pending_after_result \
				and _para_index == _result_location_cut_page \
				and str(_current.get("id", "")) == W197_DEADLINE:
			# Hear the sheets shifting inside the placed folder, not the screen.
			AudioManager.play("paper_handle", -8.0)
		elif not _read_only_replay and _pending_after_result and _pending_result_choice_index == 2 \
				and _para_index == _result_location_cut_page \
				and str(_current.get("id", "")) == W196_REVIEWER_DELIVERY:
			# The calendar alert comes after sending the file, not with the upload.
			AudioManager.play("phone_vibrate", -8.0)
		elif not _read_only_replay and _pending_after_result and _pending_result_choice_index in [0, 2] \
				and _para_index == _result_location_cut_page \
				and str(_current.get("id", "")) == W200_DAEUN_PROTECTION:
			AudioManager.play("pen_write", -9.0)
		var entered_new_authored_paragraph := source_index != previous_source_index
		if entered_new_authored_paragraph:
			if previous_source_index == 1 and str(_current.get("id", "")) == W208_REFERENCE_DELIVERY:
				AudioManager.stop_sound("document_scan")
			if str(_current.get("id", "")) == HYUNSU_CONNECTED_CALL:
				AudioManager.stop_sound("keyboard_phone")
			_refresh_story_paragraph_presentation(source_index)
			_maybe_change_event_background(source_index)
			_maybe_reveal_event_portrait(source_index)
			_maybe_reveal_event_cg(source_index)
			if _pending_after_result:
				if not _read_only_replay and _pending_result_choice_index == 2 \
						and source_index == 1 and str(_current.get("id", "")) == W207_FINAL_OFFER:
					var anchors: Dictionary = W207_DAEUN_PAGE_TURN.get_meta("page_anchors", {})
					var anchor := str(anchors.get(LocaleManager.language, ""))
					# The papers were already set down. Daeun opens her page here.
					if not anchor.is_empty() and str(_paragraphs[_para_index]).begins_with(anchor):
						AudioManager.play("page_turn", -9.0)
				AudioManager.play_scene_result_paragraph_cues(
					str(_current.get("id", "")), _event_cg_id,
					_pending_result_choice_index, source_index)
			else:
				_play_current_paragraph_audio(source_index)
		if entered_new_authored_paragraph and str(_direction.get("pace", "")) == "beat":
			_begin_direction_beat(str(_paragraphs[_para_index]))
		else:
			_start_typing(str(_paragraphs[_para_index]), true)
		return
	# 문단 끝에 도달
	if str(_current.get("id", "")) == HYUNSU_CONNECTED_CALL:
		AudioManager.stop_sound("keyboard_phone")
	if _pending_after_result:
		_after_result_or_beat()
	else:
		# 선택지가 하나뿐인 사건은 별도 선택 레일을 열지 않는다. 마지막 문단에
		# 이미 보인 행동을 새 입력으로 바로 확정해 가짜 결정과 확인 한 번을 없앤다.
		var direct_choice_index := _direct_continue_choice_index()
		if direct_choice_index >= 0:
			_on_choice(direct_choice_index)
		else:
			_show_choices()

# ── 컨트롤러 입력 ─────────────────────────────────────────────
func _hands_on_text(key: String) -> String:
	return str(HANDS_ON_STRINGS.data.get(key, {}).get(LocaleManager.language, ""))


func _input(event: InputEvent) -> void:
	ControllerHints.track_input_source(event)
	if SceneTransition.blocks_transition_event(event):
		get_viewport().set_input_as_handled()
		return
	if _story_popup_open() or is_instance_valid(_activities):
		return
	if _showing_choices and _choice_click_guard.consumes(event, _choice_box.get_global_rect()):
		get_viewport().set_input_as_handled()
		return
	# Intercept confirmation before the focused keypad button or writing surface
	# owns it. Consume its release too, even if completing reveals choices.
	var primary := event.is_action("ui_accept")
	if event is InputEventMouseButton:
		primary = event.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		primary = true
	if is_instance_valid(_time_card):
		get_viewport().set_input_as_handled()
		if primary and event.is_pressed() and not event.is_echo():
			_consume_confirm_release = true
			_time_card.call("finish")
		elif primary and not event.is_pressed():
			_consume_confirm_release = false
		return
	if not primary:
		return
	if _interaction_beat is HOLD_TO_ACT and event.is_action_released("ui_accept"):
		_interaction_beat.set_confirm_held(false)
	if _consume_confirm_release and event.is_echo():
		get_viewport().set_input_as_handled()
		return
	if _consume_confirm_release and not event.is_pressed():
		_consume_confirm_release = false
		get_viewport().set_input_as_handled()
	elif is_instance_valid(_interaction_beat) and event.is_pressed() and not event.is_echo() \
			and bool(SaveManager.get_setting("simplify_hands_on", false)):
		_consume_confirm_release = true
		get_viewport().set_input_as_handled()
		_interaction_beat.call("auto_complete")
	elif _interaction_beat is HOLD_TO_ACT and event.is_action("ui_accept"):
		# Route the fresh press before the focused GUI can consume it. The same
		# release belongs to the prop even after its story controls have reappeared.
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_accept"):
			ControllerHints.track_input_source(event)
			_consume_confirm_release = true
			_interaction_beat.set_confirm_held(true)


func _unhandled_input(event: InputEvent):
	if event.is_action_released("ui_accept"):
		_reset_advance_hold()
	if is_instance_valid(_interaction_beat):
		# A hands-on beat owns every input while it is open.
		return
	var major_direction := ControllerHints.major_direction(event)
	if _transitioning or _story_scene_transition_active:
		return
	if is_instance_valid(_dialogue_log_popup):
		if major_direction != 0:
			get_viewport().set_input_as_handled()
			return
		if ControllerHints.secondary_pressed(event) or (_dialogue_log_popup is BANK and event.is_action_pressed("gd_tab_prev")) \
				or event.is_action_pressed("gd_menu") \
				or event.is_action_pressed("ui_cancel"):
			_close_dialogue_log()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_audio_settings_popup):
		if major_direction != 0:
			if str(_audio_settings_popup.get_meta("story_settings_surface", "")) == "save":
				_set_story_save_page(_story_save_page + major_direction)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("gd_menu") or event.is_action_pressed("ui_cancel"):
			if _audio_settings_popup.get_meta("story_settings_surface", "") == "save":
				_return_to_story_settings()
			else:
				_close_audio_settings()
		get_viewport().set_input_as_handled()
		return
	if major_direction != 0:
		# Story prose has no page skip. Triggers act only inside the visible save surface.
		get_viewport().set_input_as_handled()
		return
	if ControllerHints.secondary_pressed(event):
		_open_dialogue_log()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("gd_menu"):
		_open_audio_settings()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("gd_tab_prev") and is_instance_valid(_bank_button):
		_open_bank()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("gd_tab_next") and is_instance_valid(_activities_button):
		_open_free_activities()
		get_viewport().set_input_as_handled()
		return
	if _is_auto_toggle_event(event):
		_set_auto_mode(not _auto_mode)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		if _showing_choices:
			return  # 포커스된 선택지 버튼이 직접 처리
		if event is InputEventKey and (event as InputEventKey).echo:
			get_viewport().set_input_as_handled()
			return
		_begin_advance_hold()
		_on_advance()
		if _showing_choices:
			_choice_click_guard.arm_confirm(get_viewport().gui_get_focus_owner())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		# B/○/East: 이야기 도중엔 뒤로 가지 않음 (실수 방지)
		get_viewport().set_input_as_handled()

func _is_auto_toggle_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		return key.pressed and not key.echo and key.keycode == KEY_A \
				and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed
	if event is InputEventJoypadButton:
		var joy := event as InputEventJoypadButton
		return joy.pressed and int(joy.button_index) == JOY_BUTTON_NORTH
	return false

func _set_auto_mode(
		enabled: bool, announce: bool = true, persist_session: bool = true) -> void:
	_auto_mode = enabled
	if persist_session:
		_auto_enabled_session = enabled
	if enabled and not _typing and not _showing_choices:
		_arm_auto_advance(_type_full)
	else:
		_auto_wait = -1.0
	_refresh_auto_button(true)
	if announce and is_instance_valid(_text_panel):
		_pulse_story_choice_commit()

func _arm_auto_advance(text: String) -> void:
	if not _auto_mode:
		_auto_wait = -1.0
		return
	_auto_wait = _auto_reading_delay(text)
	# Leave the listener a beat before a real decision. A normal confirm
	# still advances immediately. Wrapped pages and linear links are exempt.
	if not _advance_hold_active and not _living_reduced_motion() and not _pending_after_result \
			and not _showing_choices and _para_index == _paragraphs.size() - 1 \
			and _current.get("choices", []).size() > 1 and not _dialogue_section().is_empty():
		_auto_wait += 0.32

func _auto_reading_delay(text: String) -> float:
	var normalized := text.strip_edges()
	if normalized.is_empty():
		return AUTO_MIN_WAIT_SECONDS
	var reading_seconds: float
	if LocaleManager.language in ["ko", "ja", "zh-CN", "zh-TW"]:
		reading_seconds = float(normalized.length()) / AUTO_CJK_CHARS_PER_MINUTE * 60.0
	else:
		var words := normalized.replace("\n", " ").split(" ", false).size()
		reading_seconds = float(maxi(words, 1)) / AUTO_EN_WORDS_PER_MINUTE * 60.0
	# 자동 타이핑 중 읽은 시간을 빼고 호흡을 더해, 짧은 문장과 긴 문단이
	# 같은 속도로 휠럭이지 않게 한다. 수동 입력은 언제든 이 대기를 넘길 수 있다.
	var typing_seconds := float(normalized.length()) * _direction_type_interval()
	return clampf(
			reading_seconds - typing_seconds + AUTO_BREATH_SECONDS,
			AUTO_MIN_WAIT_SECONDS,
			AUTO_MAX_WAIT_SECONDS)

func _can_auto_advance() -> bool:
	return _auto_mode and not _cash_slip_blocks_advance() \
			and not is_instance_valid(_interaction_beat) \
			and _auto_wait >= 0.0 \
			and not _typing \
			and not _showing_choices \
			and not _is_chapter_card \
			and not _transitioning \
			and not _direction_hold_active \
			and not _direction_beat_waiting \
			and not is_instance_valid(_audio_settings_popup) \
			and not is_instance_valid(_dialogue_log_popup) \
			and is_instance_valid(_continue_hint) \
			and _continue_hint.visible

func _refresh_auto_button(force: bool = false) -> void:
	if not is_instance_valid(_auto_button):
		return
	var key_name := ControllerHints.north() if ControllerHints.is_pad_active() else ControllerHints.keycap("A")
	var signature := "%s:%s" % ["on" if _auto_mode else "off", key_name]
	if not force and signature == _auto_button_signature:
		return
	_auto_button_signature = signature
	_auto_button.text = ControllerHints.legend("%s  [%s]" % [
		_tr("자동 켬", "AUTO ON") if _auto_mode else _tr("자동", "AUTO"),
		key_name,
	])
	_auto_button.add_theme_color_override("font_color", Color.WHITE if _auto_mode else Color("#c7ced8"))

# ── 선택지 ────────────────────────────────────────────────────
func _clear_result_record_card() -> void:
	_clear_body_changes()
	if _result_record_card != null and is_instance_valid(_result_record_card):
		_result_record_card.queue_free()
	_result_record_card = null

func _show_story_result_record(
		_choice: Dictionary, _play_feedback: bool = true) -> void:
	# Keep the prose free of scorecards and relationship values.
	_clear_result_record_card()

func _story_choice_has_visible_result(_choice: Dictionary) -> bool:
	# A receipt or a change in condition never opens a result card.
	return false

func _choice_effect_preview(choice: Dictionary) -> String:
	var eff: Dictionary = choice.get("effects", {})
	if eff.is_empty():
		return ""
	var merged: Dictionary = {}
	for k in eff:
		if k == "stress":
			merged["mental"] = int(merged.get("mental", 0)) - int(eff[k])
		elif k == "mental":
			merged["mental"] = int(merged.get("mental", 0)) + int(eff[k])
		else:
			merged[k] = eff[k]
	# 즉각적으로 느껴지는 것만 표시 — 관계/스킬/평판은 숨김
	var priority := ["money", "health", "mental"]
	var parts: Array = []
	for key in priority:
		if not merged.has(key):
			continue
		var val: int = int(merged[key])
		if val == 0:
			continue
		var stat_name: String = _stat_display_name(key, str(STAT_INFO.get(key, {}).get("name", key)))
		var sign: String = "+" if val > 0 else ""
		if key == "money":
			parts.append("%s %s%s" % [stat_name, sign, _story_money(float(val))])
		else:
			parts.append("%s %s%d" % [stat_name, sign, val])
		if parts.size() >= 4:
			break
	return "  ".join(parts)

func _blocked_choice_text(choice: Dictionary) -> String:
	var caption := _fmt(str(choice.get("text", "")))
	if choice.has("autumn_fare") or choice.has("family_fare"):
		var fare := int(choice.get("autumn_fare",choice.get("family_fare",0)))
		var missing := maxi(0, fare - floori(GameState.money))
		return "%s    ·    %s    ·    %s  %s" % [caption, LIVING.won(fare), Readout.word("short"), LIVING.won(missing)]
	if "arc_y4_bill_chose_payment" in choice.get("flags", []):
		var gap := GameState.chapter4_bill_shortfall(_current)
		return "%s    ·    %s  %s" % [caption, Readout.word("short"), LIVING.won(gap)]
	var requirement: Dictionary = YEAR_FOUR.dinner_requirement(choice)
	var line := preload("res://systems/StoryChoiceConditions.gd").blocked_line(requirement)
	if not is_same(requirement, choice):
		var alone: Dictionary = _current.choices[1]
		return "%s   /   %s\n%s" % [caption, _fmt(str(alone.text)), line]
	return "%s  ·  %s" % [caption, line]


# Only the dedicated body scenes compare all options and quote earnings.
# Elsewhere flag immediate danger without giving away other effects.
func _is_body_decision(id: String) -> bool:
	if id == W161_BODY_SIGNAL: return true
	const Bands := preload("res://systems/BodyBandScenes.gd")
	for bands in Bands.SCENES.values():
		for ids in bands.values():
			if id in ids: return true
	return false


# Both columns belong to the actual button. A click on a figure, a hold,
# and a controller confirmation all pass through the same input guards.
func _choice_condition_line(button: Button, view: Dictionary, compare: bool, extra: String) -> PanelContainer:
	var backing := PanelContainer.new()
	backing.name = "BodyPreview"
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.beat_panel(backing, Color.TRANSPARENT, Vector4.ZERO)
	button.add_child(backing)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.apply_notice_spacing(column, 2)
	backing.add_child(column)
	if compare or not view.risks.is_empty():
		var band := HFlowContainer.new()
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIStyle.override_constant(band, "h_separation", 20)
		UIStyle.override_constant(band, "v_separation", 2)
		column.add_child(band)
		for stat in [["hp", GameState.health, view.health], ["mind", GameState.mental, view.mental]]:
			if not compare and not view.risks.has(stat[0]): continue
			var pair := Readout.row(band)
			pair.custom_minimum_size.x = 124
			Readout.inline_value(pair, "%s  %d →" % [Readout.title(stat[0]), stat[1]], str(stat[2]),
					Readout.sign_color(stat[2] - stat[1]), 18)
		if not view.risks.is_empty():
			var messages := PackedStringArray()
			for risk in view.risks.values():
				messages.append(LIVING.phrase(risk))
			var warning := UIStyle.make_label("  ·  ".join(messages), 16, Readout.LOSS.to_html(), true)
			warning.name = "BodyWarning"
			warning.clip_text = false
			warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
			band.add_child(warning)
	if not extra.is_empty():
		var time := UIStyle.make_wrap_label(extra, 16, Readout.MUTED.to_html())
		time.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(time)
	return backing


func _choice_amounts(button: Button, quote: Dictionary, pay: int) -> VBoxContainer:
	var cash := VBoxContainer.new()
	cash.name = "ChoiceAmounts"
	cash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.apply_notice_spacing(cash, 0)
	cash.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(cash)
	if pay > 0:
		Readout.field(Readout.row(cash), LIVING.phrase("pay_now"), "+" + LIVING.won(pay), Readout.GAIN, 19)
	if quote.get("room", false):
		for key in ["cost", "left"]:
			var delta: int = quote[key]
			Readout.field(Readout.row(cash), Readout.word("deposit" if key == "cost" else "more_rent"),
					("+" if delta > 0 else "") + LIVING.won(delta), Readout.sign_color(-delta), 18)
		if quote.has("fee"):
			var fee := int(quote.fee)
			Readout.field(Readout.row(cash), YEAR_ONE_CONTINUITY.line("room_fee"),
					("−" if fee > 0 else "") + LIVING.won(fee), Readout.sign_color(-fee), 18)
	elif not quote.is_empty():
		Readout.field(Readout.row(cash), Readout.word("paid"), "−" + LIVING.won(quote.cost), Readout.Brand.PAPER, 19)
		var caption := str(quote.get("caption", Readout.word("short" if quote.left < 0 else "paid_left")))
		Readout.field(Readout.row(cash), caption, LIVING.won(absi(quote.left)),
				Readout.LOSS if quote.left < 0 else UIStyle.Brand.GOLD, 18)
	return cash


func _layout_choice_details(button: Button) -> void:
	var cash := button.get_node_or_null("ChoiceAmounts") as VBoxContainer
	var line := button.get_node_or_null("BodyPreview") as PanelContainer
	var cash_size := cash.get_combined_minimum_size() if cash else Vector2.ZERO
	var reserve := maxf(248, cash_size.x) + 48 if cash else 18.0
	if cash:
		cash.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		cash.offset_left = -reserve + 24
		cash.offset_right = -24
		cash.offset_top = 0
		cash.offset_bottom = 0
	var below := 0.0
	if line:
		line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_left = 27
		line.offset_right = -reserve
		below = line.get_combined_minimum_size().y + 4
		line.offset_top = -below - 7
		line.offset_bottom = -11
	for state in ["normal", "focus", "pressed"]:
		var style := button.get_theme_stylebox(state) as StyleBoxFlat
		style.content_margin_right = reserve
		style.content_margin_bottom = below + (8 if state == "pressed" else 9)
	button.custom_minimum_size.y = maxf(52 + below, cash_size.y + 20)


func _add_choice_budget(button: Button, choice: Dictionary, index: int) -> void:
	const Career := preload("res://systems/CareerLife.gd")
	var quote: Dictionary = Career.wedding_terms(_current, index) if _current.get("id") == Career.WEDDING else LIVING.choice_note(choice)
	if choice.has("family_cost") or choice.has("family_fare"):
		quote = LIVING.choice_note({"effects":{"money":-int(choice.get("family_cost",choice.get("family_fare",0)))}})
	if choice.has("autumn_fare"):
		# The preview must never add actual effects. The validated final answer owns the fare.
		quote = LIVING.choice_note({"effects":{"money":-int(choice.autumn_fare)}})
	if index == 0 and YEAR_FOUR.is_hospital_bill(_current) and quote.get("left", 0) < 0:
		# A funded transfer can still leave next week's living costs uncovered.
		var budget := LIVING.position(quote.cost)
		quote.caption = LIVING.line("short") if budget.shortfall >= budget.gap else LIVING.phrase("gap")
	var extra := ""
	if _current.get("id") == YEAR_ONE_CONTINUITY.DAEUN_REGULAR and index in [0, 2] and LIVING.evening(GameState.turn).is_empty():
		extra = LIVING.phrase("dinner_time") % LIVING.won(LIVING.SHORT_PAY)
	if _current.get("id") == YEAR_ONE_CONTINUITY.ROOM_VIEWING and choice.get("housing_upgrade", false):
		var home: Dictionary = GameState.get_housing_info()
		var next: Dictionary = GameState.HOUSING_DATA.get(home.get("next", ""), {})
		if not next.is_empty():
			var deposit := int(next.deposit) - int(home.deposit)
			var rent := int(next.expense) - int(home.expense)
			quote = {"room": true, "cost": deposit, "left": rent}
			if YEAR_ONE_CONTINUITY.room_offer():
				quote["fee"] = -int(choice.get("effects", {}).get("money", 0))
	var compare := _is_body_decision(str(_current.get("id", "")))
	# Without a losing holding, this choice just closes the quote in apply_choice.
	var observe_only: bool = GameState.is_expression_choice(choice) or (
			_current.get("id") == YEAR_TWO.LOSS and index == 1 and YEAR_TWO.instrument().is_empty())
	var view: Dictionary = LIVING.immediate_body({} if observe_only else choice.get("effects", {}), GameState.health, GameState.mental)
	var body: bool = compare or not view.risks.is_empty()
	if not body and quote.is_empty() and extra.is_empty(): return
	_choice_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var words := PackedStringArray()
	if body or not extra.is_empty():
		var line := _choice_condition_line(button, view, compare, extra)
		# A second language or a narrow phone can require a second row.
		line.minimum_size_changed.connect(_layout_choice_details.bind(button))
		if body: words.append(LIVING.phrase("immediate"))
	if not quote.is_empty() or (compare and view.pay > 0):
		_choice_amounts(button, quote, view.pay if compare else 0)
	_layout_choice_details(button)
	for label in button.find_children("*", "Label", true, false): words.append(label.text)
	button.accessibility_description = " ".join(words)


func _choice_caption(ch: Dictionary, i: int) -> String:
	var base_text := str(ch.get("text", _tr("선택", "Choose")))
	if not _read_only_replay:
		base_text = YEAR_FOUR.choice_text(_current, i, YEAR_TWO.choice_text(str(_current.get("id")), i, base_text))
		base_text = LATER_OUTINGS.choice(str(_current.get("id")), i, YEAR_FIVE.quoted_choice(_current, i, base_text))
		if not FULL_STORY_FLOW.is_full_run():
			base_text = preload("res://systems/CareerLife.gd").wedding_label(_current, i, base_text)
	var perceived_text: String = _moral_perception_text(ch.get("text_if_moral", {}), base_text)
	return _fmt(perceived_text)


func _show_choices():
	if (_current.has("autumn_pages") or _current.has("family_pages")):
		_autumn_playback.reset(self)
	if _open_interaction_before_choices():
		return
	_reset_advance_hold()
	_stop_story_choice_countdown()
	_clear_result_record_card()
	if _direct_continue_choice_index() >= 0:
		# Old saves can resume on the former choice rail. Wait for the same
		# confirmation a fresh play would receive on its final page.
		if _showing_choices:
			_set_choice_dock_active(false)
		_showing_choices = false
		_choice_box.visible = false
		_continue_hint.visible = true
		_refresh_continue_hint_text()
		return
	var choices: Array = _current.get("choices", [])
	if choices.is_empty():
		if not _read_only_replay:
			GameState.record_scene_fact(str(_current.id), -1)
		# 선택지 없는 이벤트 → 바로 다음
		_load_next_event()
		return
	_apply_story_surface_palette(_current_uses_cg)
	_showing_choices = true
	if _at_departure_gate():
		_body_lbl.text = LATER_OUTINGS.page("ticket")
	_refresh_activities_label()
	_sync_ward_home_page()
	# A choice save restores the last readable page, bypassing the advance
	# that normally restores the portrait identity and the call/message badge.
	if _thought_source >= 0 and _story_source_paragraph_index(_para_index) == _thought_source:
		_refresh_story_speaker_language()
	else:
		_sync_dialogue_band_speaker()
		_sync_w125_cafe_nameplate()
	_sync_w239_empty_chair()
	if str(_current.get("id", "")) == M23_PARENTS:
		_apply_m23_parents_surface()
	if _full_w19_reunion:
		_apply_w19_reunion_surface(false)
	if _is_w53_network_scene():
		_apply_w53_network_surface()
	_set_choice_dock_active(true)
	_continue_hint.visible = false
	_choice_box.visible = true
	_choice_box.modulate = Color(1, 1, 1, 0)
	_choice_click_guard.open(get_viewport().get_mouse_position())
	# A warning can grow upwards. Reset the dock for each new decision.
	_choice_box.grow_vertical = Control.GROW_DIRECTION_END
	_set_portrait_choice_focus(true)
	# 유물 제시(역전재판식): requires_item 게이팅 — 보유한 유물만 선택지로 노출.
	# 표시 번호는 순차, 바인딩은 원래 인덱스 유지(_on_choice가 choices[idx]를 씀).
	var first_choice: Button
	var previous_choice: Button
	var display_n := 0
	for i in _visible_choice_indices(_current):
		var ch: Dictionary = choices[i]
		display_n += 1
		# 버튼+미리보기를 묶어 그룹 컨테이너에 넣기
		var group := VBoxContainer.new()
		group.add_theme_constant_override("separation", 3)
		group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group.modulate = Color(1, 1, 1, 0)
		group.scale = Vector2(0.986, 0.986)
		_choice_box.add_child(group)
		var hold_seconds := 0.0 if _read_only_replay or ch.has("locker_prompt") or ch.has("scene_prompt") or ch.has("trip_commit") \
			else _hold_choice_seconds(str(_current.get("id", "")), i)
		var btn = _make_choice_button(_choice_caption(ch, i), i, display_n, hold_seconds)
		group.add_child(btn)
		if not _read_only_replay and FULL_STORY_FLOW.is_full_run():
			_add_choice_budget(btn, ch, i)
		if first_choice == null:
			first_choice = btn
		# Buttons overlap until the first container sort. A D-pad step in
		# the reveal frame must follow display order even before layout.
		if previous_choice != null:
			previous_choice.focus_neighbor_bottom = btn.get_path()
			btn.focus_neighbor_top = previous_choice.get_path()
		previous_choice = btn
	if not _read_only_replay:
		for i in choices.size():
			var ch: Dictionary = choices[i]
			var gap := GameState.chapter4_bill_shortfall(_current) if i == 0 else 0
			if gap == 0 and not GameState.story_choice_condition_blocked(ch):
				continue
			# Both attendance choices share the late dinner requirement and one explanation.
			if i == 1 and not is_same(YEAR_FOUR.dinner_requirement(ch), ch):
				continue
			var reason := Label.new()
			reason.name = "BillShortfall" if gap > 0 else "BodyBlockedChoice"
			reason.set_meta("blocked_choice_index", i)
			reason.mouse_filter = Control.MOUSE_FILTER_IGNORE
			reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_register_story_font(reason, "font_size", 18 if gap > 0 else 16)
			reason.add_theme_color_override("font_color", Readout.LOSS if gap > 0 else Color("#c9bdad"))
			reason.text = _blocked_choice_text(ch)
			_choice_box.add_child(reason)
	if not _read_only_replay and _current.get("id") == YEAR_TWO.DINNER:
		var clock := UIStyle.make_label(YEAR_TWO.line("deadline"), 18, UIStyle.C_TEXT_PRIMARY)
		_choice_box.add_child(clock)
		_choice_box.move_child(clock, 0)
	if not _read_only_replay and _current.get("id") == YEAR_TWO.LOSS and YEAR_TWO.losses().size() > 1:
		var assets := YEAR_TWO.losses()
		var picker := OptionButton.new()
		picker.name = "LossPosition"
		for asset in assets:
			picker.add_item(YEAR_TWO.asset_name(asset))
		picker.select(assets.find(YEAR_TWO.instrument()))
		picker.item_selected.connect(func(index: int):
			GameState.flags["first_loss_instrument"] = assets[index]
			for button in _choice_box.find_children("*", "Button", true, false):
				if button.has_meta("choice_index"):
					var idx := int(button.get_meta("choice_index"))
					button.text = _choice_caption(_current.choices[idx], idx))
		_choice_box.add_child(picker)
	var tw := create_tween()
	tw.tween_property(_choice_box, "modulate:a", 1.0, 0.12)
	for i in range(_choice_box.get_child_count()):
		var group_node := _choice_box.get_child(i)
		tw.parallel().tween_property(group_node, "modulate:a", 1.0, 0.20).set_delay(0.04 * float(i))
		tw.parallel().tween_property(group_node, "scale", Vector2.ONE, 0.24).set_delay(0.04 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 첫 답에 포커스를 주고 방향 이동은 즉시 허용한다.
	if first_choice != null:
		first_choice.grab_focus()
	if _patient_phone() and _reminder_event == _current.id and not _read_only_replay:
		_show_phone_reminder()
	elif bool(_current.get("timed", false)) and not _read_only_replay:
		_start_story_choice_countdown(
			maxi(1, int(_current.get("timer_seconds", 12))),
			int(_current.get("timer_default_choice", 0)))

func _start_story_choice_countdown(seconds: int, default_index: int) -> void:
	_start_story_choice_countdown_msec(seconds * 1000, default_index, seconds * 1000)

func _start_story_choice_countdown_msec(
		duration_msec: int, default_index: int, total_msec: int = -1) -> void:
	var visible := _visible_choice_indices(_current)
	if visible.is_empty() or duration_msec <= 0:
		return
	_choice_countdown_default_index = default_index if visible.has(default_index) else int(visible[0])
	_choice_countdown_total_msec = maxi(duration_msec, total_msec if total_msec > 0 else duration_msec)
	_choice_countdown_deadline_msec = Time.get_ticks_msec() + duration_msec
	var duration_seconds := float(duration_msec) / 1000.0
	var total_seconds := float(_choice_countdown_total_msec) / 1000.0

	var timer_row := HBoxContainer.new()
	timer_row.name = "StoryChoiceCountdown"
	timer_row.add_theme_constant_override("separation", 14)
	timer_row.custom_minimum_size = Vector2(0, 24)
	_choice_box.add_child(timer_row)
	# The clock sits above the choices, dimmer than the hold ink beneath a choice.
	_choice_box.move_child(timer_row, 0)
	_choice_countdown_row = timer_row

	_choice_countdown_bar = ProgressBar.new()
	_choice_countdown_bar.name = "CountdownBar"
	_choice_countdown_bar.max_value = maxf(0.05, total_seconds)
	_choice_countdown_bar.value = duration_seconds
	_choice_countdown_bar.show_percentage = false
	_choice_countdown_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A thin ink line, not a game HUD bar.
	_choice_countdown_bar.custom_minimum_size = Vector2(0, 3)
	_choice_countdown_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var timer_track := StyleBoxFlat.new()
	timer_track.bg_color = Color(Color(UIStyle.UI_INK_FOCUS), 0.12)
	_choice_countdown_bar.add_theme_stylebox_override("background", timer_track)
	var timer_fill := StyleBoxFlat.new()
	timer_fill.bg_color = Color(Color(UIStyle.UI_INK_FOCUS), 0.5)
	_choice_countdown_bar.add_theme_stylebox_override("fill", timer_fill)
	timer_row.add_child(_choice_countdown_bar)

	_choice_countdown_label = Label.new()
	_choice_countdown_label.name = "CountdownLabel"
	_choice_countdown_label.text = _countdown_caption(ceili(duration_seconds))
	_choice_countdown_label.custom_minimum_size = Vector2(168, 0)
	_choice_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_choice_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_register_story_font(_choice_countdown_label, "font_size", 14)
	_choice_countdown_label.add_theme_color_override("font_color", Color("#b8b4aa"))
	timer_row.add_child(_choice_countdown_label)

	_choice_countdown_timer = Timer.new()
	_choice_countdown_timer.wait_time = 0.05
	_choice_countdown_timer.autostart = true
	add_child(_choice_countdown_timer)
	_choice_countdown_timer.timeout.connect(_tick_story_choice_countdown)

func _patient_phone() -> bool:
	return _current.get("id") in [W4_TEMPTATION, YEAR_ONE_CONTINUITY.SHIFT_OFFER]

func _countdown_caption(seconds: int) -> String:
	if _patient_phone():
		return YEAR_ONE_CONTINUITY.line("next_phone_notification") % seconds
	return _tr("남은 시간  %d", "TIME LEFT  %d") % seconds

func _show_phone_reminder() -> void:
	var reminder := Label.new()
	reminder.text = YEAR_ONE_CONTINUITY.line("offer_reminder" if _current.id == W4_TEMPTATION else "shift_reminder")
	reminder.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_register_story_font(reminder, "font_size", 16)
	_choice_box.add_child(reminder)
	_choice_box.move_child(reminder, 0)

func _tick_story_choice_countdown() -> void:
	if not _showing_choices or _transitioning:
		_stop_story_choice_countdown()
		return
	var remaining := maxf(0.0, float(_choice_countdown_deadline_msec - Time.get_ticks_msec()) / 1000.0)
	if is_instance_valid(_choice_countdown_bar):
		_choice_countdown_bar.value = remaining
	if is_instance_valid(_choice_countdown_label):
		var seconds_left := maxi(0, ceili(remaining))
		_choice_countdown_label.text = _countdown_caption(seconds_left)
		if seconds_left <= 3:
			_choice_countdown_label.add_theme_color_override("font_color", Color("#ff7070"))
			if is_instance_valid(_choice_countdown_bar):
				var urgent_fill := StyleBoxFlat.new()
				urgent_fill.bg_color = Color("#d83f3f", 0.9)
				_choice_countdown_bar.add_theme_stylebox_override("fill", urgent_fill)
	if remaining <= 0.0:
		var default_index := _choice_countdown_default_index
		_stop_story_choice_countdown()
		if _patient_phone():
			_reminder_event = str(_current.id)
			AudioManager.play("phone_vibrate", -8.0)
			AudioManager.play_haptic(&"commit_choice")
			_show_phone_reminder()
		else:
			_on_choice(default_index)

func _stop_story_choice_countdown() -> void:
	if is_instance_valid(_choice_countdown_timer):
		_choice_countdown_timer.stop()
		_choice_countdown_timer.queue_free()
	if is_instance_valid(_choice_countdown_row):
		_choice_countdown_row.queue_free()
	_choice_countdown_timer = null
	_choice_countdown_row = null
	_choice_countdown_bar = null
	_choice_countdown_label = null
	_choice_countdown_deadline_msec = 0
	_choice_countdown_total_msec = 0

## 선택지 노출 게이트 — requires_item 보유 시에만 표시(유물 제시 메커니즘).
## 향후 requires_flag/requires_not_flag 확장 여지. 없으면 항상 표시.
func _choice_visible(ch: Dictionary, choice_index: int = -1) -> bool:
	if not _read_only_replay and _current.has("late_story") and choice_index >= 0:
		return LATE_STORY.available(_current.late_story,choice_index)
	if not _read_only_replay and _current.has("last_coin") and choice_index >= 0:
		return LAST_COIN.available(_current.last_coin,choice_index)
	if not _read_only_replay and _current.get("id") == DECISION_PHONE.TABLE and choice_index == 0 and DECISION_PHONE.missed_table():
		return false
	if ch.get("october_cart_appointment", false) and not _read_only_replay:
		return DECISION_PHONE.can_book_cart()
	if _read_only_replay:
		if _first_bill_replay_event_active():
			if bool(ch.get("opportunity_unavailable_fallback", false)):
				return false
			var replay_obligation_id := str(ch.get(
				"v2_obligation_id", "")).strip_edges()
			return replay_obligation_id.is_empty() \
				or DEMO_CORE_LOOP_V2.first_bill_replay_choice_available(
					_first_bill_replay_snapshot, replay_obligation_id)
		return _gallery_choice_was_visible(
			str(_current.get("id", "")), choice_index)
	var event_id := str(_current.get("id", ""))
	if event_id in MISSED_CONTACT_AFTERMATHS \
			and (choice_index != MISSED_CONTACT_CONTINUE or not _missed_contact_can_continue(_current)):
		return false
	if (event_id == W188_PLATFORM or event_id == W188_DEAL_ROOM) \
			and (choice_index != 2 or not _w188_direct_choice_is_valid()):
		# Legacy choices remain data for old results/receipts, never a new
		# opportunity to reverse the decision already made at the ward call.
		return false
	var need_item := str(ch.get("requires_item", ""))
	if need_item != "" and not GameState.has_item(need_item):
		return false
	if not GameState.choice_available(_current, ch):
		return false
	var obligation_id := str(
		ch.get("v2_obligation_id", "")).strip_edges()
	if not obligation_id.is_empty():
		if DEMO_CORE_LOOP_V2.is_active() \
				and not DEMO_CORE_LOOP_V2.story_choice_available(
					str(_current.get("id", "")), obligation_id):
			return false
	return true

func _gallery_choice_was_visible(event_id: String, choice_index: int) -> bool:
	if _gallery_replay_snapshot.is_empty() \
			or event_id.is_empty() or choice_index < 0:
		return false
	if _gallery_replay_snapshot.has("autumn") or _gallery_replay_snapshot.has("weekend"):
		return event_id == _gallery_replay_root_id and choice_index == 0
	var raw_by_event: Variant = _gallery_replay_snapshot.get(
		"visible_choice_indices", {})
	if not raw_by_event is Dictionary:
		return false
	var raw_indices: Variant = (raw_by_event as Dictionary).get(event_id, [])
	return raw_indices is Array and (raw_indices as Array).has(choice_index)

## 원본 선택지 인덱스를 유지한 채 현재 플레이어에게 보이는 선택지만 반환한다.
## UI와 히든 경로 QA가 이 함수를 공유해, 표시 번호와 실제 선택 배선이 갈라지지 않게 한다.
func _visible_choice_indices(event: Dictionary) -> Array[int]:
	var visible: Array[int] = []
	var choices: Array = event.get("choices", [])
	for i in range(choices.size()):
		var choice: Dictionary = choices[i]
		if _choice_visible(choice, i):
			visible.append(i)
	return visible

func _choice_follow_up_id(
		choice: Dictionary, event_id: String = "",
		choice_index: int = -1) -> String:
	var follow_up_id := str(choice.get("follow_up_event", ""))
	var raw_required_flags: Variant = choice.get(
		"follow_up_requires_flags", [])
	if not raw_required_flags is Array:
		return ""
	for raw_flag in raw_required_flags as Array:
		var flag_id := str(raw_flag).strip_edges()
		var flag_matched := _gallery_selector_matches(
			event_id, flag_id) if _read_only_replay \
			else bool(GameState.flags.get(flag_id, false))
		if flag_id.is_empty() or not flag_matched:
			return ""
	if _read_only_replay:
		# Demo suppression and opening replacement are live-run schedulers. The
		# gallery follows the authored edge that existed in the frozen closure.
		return follow_up_id
	follow_up_id = FULL_STORY_FLOW.live_follow_up_id(follow_up_id)
	follow_up_id = DEMO_CORE_LOOP_V2.opening_follow_up_event(
		event_id, follow_up_id, _queue)
	if DEMO_CORE_LOOP_V2.is_active() \
			and DEMO_CORE_LOOP_V2.story_follow_up_is_suppressed(
				event_id, choice_index, follow_up_id):
		return ""
	return follow_up_id

func _suppress_choice_sound() -> bool:
	var contract: Dictionary = BGMPlayer.scene_audio_contract(str(_current.get("id", "")), _event_cg_id)
	return bool(contract.get("suppress_choice_sound", false))

## Use the displayed plate, since a bright insert can replace a dark location.
func _choice_backing_alpha() -> float:
	if is_instance_valid(_bg_img) and _bg_img.texture != null:
		var plate := _bg_img.texture.resource_path.get_file().get_basename()
		if plate in ImageRegistry.DARK_CHOICE_PLATES:
			return 0.52
	return 0.78

func _make_choice_button(text: String, idx: int, display_num: int = -1,
		hold_seconds: float = 0.0) -> Button:
	var btn = Button.new()
	if not _suppress_choice_sound():
		btn.focus_entered.connect(AudioManager.play_paper_focus)
	var shown := display_num if display_num > 0 else idx + 1
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 52)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var palette := _story_palette()
	var choice_bg: Color = palette["choice_bg"]
	var choice_hover: Color = palette["choice_hover"]
	var panel_border: Color = palette["panel_border"]
	var focus_col: Color = palette["focus"]
	var text_col := UIStyle.Brand.PAPER
	# Choices sit on the scene like a subtitle band, not an opaque web card:
	# a dark translucent veil that keeps the moral palette's hue.
	var veil := choice_bg.darkened(0.55)
	veil.a = _choice_backing_alpha()
	var veil_focus := choice_hover.darkened(0.35).lerp(UIStyle.Brand.GOLD, 0.10)
	veil_focus.a = 0.91
	var normal = _story_panel_style(veil, panel_border, 6, 18, 9, 3)
	normal.content_margin_left = 27
	var focus = normal.duplicate()
	focus.bg_color = veil_focus
	normal.set_border_width_all(0)
	focus.set_border_width_all(0)
	focus.border_width_bottom = 2
	focus.border_color = UIStyle.Brand.focus_on(UIStyle.Brand.INK.blend(veil_focus))
	var pressed = normal.duplicate()
	pressed.bg_color = veil_focus.darkened(0.2)
	pressed.border_color = focus_col.darkened(0.12)
	UIStyle.apply_ink_surface_depth(normal, 1, 0.32, 1)
	UIStyle.apply_ink_surface_depth(focus, 2, 0.46, 1)
	UIStyle.apply_ink_pressed_depth(pressed, 1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", normal)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	_register_story_font(btn, "font_size", 19)
	btn.set_meta("choice_index", idx)
	btn.set_meta("choice_display_num", shown)
	if _font:
		btn.add_theme_font_override("font", _font)
	UIStyle.apply_ink_text_depth(btn, "choice")
	btn.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseMotion and event.relative != Vector2.ZERO \
				and not _story_popup_open() and not btn.disabled and not btn.has_focus():
			btn.grab_focus()
	)
	if hold_seconds > 0.0:
		_arm_hold_choice(btn, idx, hold_seconds)
	else:
		btn.pressed.connect(_on_choice.bind(idx))
	_bind_story_tactile_button(btn, 1.0)
	return btn


func _hands_on_rule(event_id: String, hook: String, choice_index := -1, hold := false) -> Dictionary:
	for row: Dictionary in HANDS_ON_BEATS.data:
		if row.event_id != event_id and not event_id in row.get("variants", []):
			continue
		if row.hook != hook or (row.kind == "hold") != hold:
			continue
		if _current.has("deadline"):
			# The friend is sitting across the grill. The old watch feed
			# and the in-person hotel reminder belong only to legacy saves.
			if event_id == DEADLINE.SCENE.SUPPER and row.kind == "feed":
				return {}
			if event_id == DEADLINE.SCENE.PITCH and row.kind == "pin" and choice_index in [0,1]:
				var bank := row.duplicate(true)
				bank.params.backdrop_path = ""
				bank.params.wrong_reply_key = "hands_on.pin.bank.error"
				return bank
		if not row.choices.is_empty() and not row.choices.any(func(index): return int(index) == choice_index):
			continue
		var choice_art: Dictionary = row.get("choice_backdrops", {})
		if choice_art.has(str(choice_index)):
			var selected := row.duplicate(true)
			selected.params.backdrop_path = choice_art[str(choice_index)]
			return selected
		# The new reunion starts with a call at home. The older save starts
		# at the stall, where the second picture is the watch on his wrist.
		var reunion_call := event_id == REUNION.FIRST and _current.has("reunion_replies")
		if reunion_call and not str(_current.reunion_replies).is_empty():
			return {} # A resumed reply has already passed the phone.
		if not reunion_call and not row.params.has("home_surface"):
			return row
		var resolved := row.duplicate(true)
		if reunion_call:
			resolved.params.home_surface = "phone"
			resolved.params.images = [
				"res://assets/interaction/feed_jaehyuk_uniform.jpg", row.params.images.front(),
			]
		var overrides: Dictionary = row.get("event_backdrops", {})
		var homes: Dictionary = HANDS_ON_LOCATIONS.data.home_surfaces[resolved.params.home_surface]
		var housing_key := GameState.get_presentation_home_background_id()
		if housing_key.is_empty():
			housing_key = GameState.housing
		resolved.params.backdrop_path = overrides.get(event_id, homes.get(housing_key, homes.gosiwon))
		return resolved
	return {}


func _hold_choice_seconds(event_id: String, index: int) -> float:
	var row := _hands_on_rule(event_id, "before_choices", index, true)
	return float(row.get("params", {}).get("seconds", 0.0))


## Held decision: the ink underline crosses the choice while the camera leans
## in. Letting go returns both; finishing commits. Tests and auto-flows that
## call _on_choice directly are unaffected.
func _arm_hold_choice(btn: Button, idx: int, seconds: float) -> void:
	btn.set_meta("hold_choice_seconds", seconds)
	var ink := ColorRect.new()
	ink.name = "HoldInk"
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.color = UIStyle.Brand.GOLD
	ink.anchor_left = 0.0
	ink.anchor_right = 0.0
	ink.anchor_top = 1.0
	ink.anchor_bottom = 1.0
	ink.offset_top = -3.0
	ink.offset_bottom = 0.0
	ink.offset_left = 0.0
	ink.offset_right = 0.0
	btn.add_child(ink)
	btn.button_down.connect(_on_hold_choice_down.bind(btn, idx, seconds))
	btn.button_up.connect(_on_hold_choice_up.bind(btn))


func _on_hold_choice_down(btn: Button, idx: int, seconds: float) -> void:
	if _transitioning or _story_scene_transition_active or _pending_after_result \
			or not _showing_choices:
		return
	if bool(SaveManager.get_setting("simplify_hands_on", false)):
		_on_choice(idx)
		return
	_cancel_hold_choice_tween()
	var ink := btn.get_node_or_null("HoldInk") as ColorRect
	if ink == null:
		return
	_hold_button = btn
	_hold_bg_scale = _bg_img.scale
	_bg_img.pivot_offset = _bg_img.size * 0.5
	AudioManager.play("paper_handle", -6.0)
	AudioManager._pulse_gamepad(0.12, 0.0, seconds)
	_hold_tween = create_tween().set_parallel(true)
	_hold_tween.tween_property(ink, "offset_right", btn.size.x, seconds)
	_hold_tween.tween_property(_bg_img, "scale", _hold_bg_scale * 1.035, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hold_tween.chain().tween_callback(_complete_hold_choice.bind(btn, idx))


func _on_hold_choice_up(btn: Button) -> void:
	if _hold_button != btn or _hold_tween == null:
		return
	_cancel_hold_choice_tween()
	_hold_button = null
	AudioManager.stop_gamepad_vibration()
	var ink := btn.get_node_or_null("HoldInk") as ColorRect
	var back := create_tween().set_parallel(true)
	if ink != null:
		back.tween_property(ink, "offset_right", 0.0, 0.28).set_ease(Tween.EASE_OUT)
	back.tween_property(_bg_img, "scale", _hold_bg_scale, 0.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _complete_hold_choice(btn: Button, idx: int) -> void:
	_hold_tween = null
	_hold_button = null
	if not _showing_choices or not is_instance_valid(btn):
		return
	AudioManager.play("ink_decision", -4.0)
	AudioManager._pulse_gamepad(0.55, 0.8, 0.18)
	create_tween().tween_property(_bg_img, "scale", _hold_bg_scale, 0.7) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_on_choice(idx)


func _cancel_hold_choice_tween() -> void:
	if _hold_tween != null and _hold_tween.is_valid():
		_hold_tween.kill()
	_hold_tween = null


func _pulse_presence_for_paragraph(event_id: String, paragraph_index: int) -> void:
	if not is_instance_valid(_story_presence) or not _story_presence.has_preset():
		return
	var cues: Variant = BGMPlayer.scene_audio_contract(event_id, _event_cg_id).get("paragraph_cues", {})
	if not (cues is Dictionary):
		return
	var raw: Variant = (cues as Dictionary).get(str(paragraph_index), [])
	if not (raw is Array):
		return
	for cue in raw:
		if cue is Dictionary and str((cue as Dictionary).get("sfx", "")).begins_with("phone"):
			_story_presence.pulse_phone()
			return

## 선택 결과에만 속하는 CG/배경은 선택 전에 스포일러하지 않는다.
## 선택 키가 이벤트 공통 결과 키보다 우선한다. 지연 CG는 해당 결과 문단까지 현재 장면을 유지한다.
## result_cg가 result_background보다 우선하며, 결과 초상은 선택지 값 뒤 이벤트 값으로 복원한다.
func _choice_result_background_id(choice: Dictionary) -> String:
	var result_cg_id := str(choice.get("result_cg", _current.get("result_cg", "")))
	if result_cg_id.is_empty():
		var result_background_id: String = _resolve_story_background_id(str(choice.get(
			"result_background", _current.get("result_background", ""))))
		var result_background_path := ImageRegistry.get_background(result_background_id)
		if ImageRegistry.BACKGROUNDS.has(result_background_id) \
				and not result_background_path.is_empty() \
				and ImageRegistry.has_texture(result_background_path):
			return result_background_id
	var current_background_id := _event_background_id.strip_edges()
	var current_background_path := ImageRegistry.get_background(current_background_id)
	if ImageRegistry.BACKGROUNDS.has(current_background_id) \
			and not current_background_path.is_empty() \
			and ImageRegistry.has_texture(current_background_path):
		return current_background_id
	return ""

# The selected branch can end a call, meet the sender or leave someone
# behind. Derive it from the immutable event rule on play, reload and reflow.
func _apply_result_channel(choice: Dictionary) -> bool:
	var channels: Dictionary = _current_presentation.get("result_channels", {})
	var target := str(channels.get(str(_pending_result_choice_index), ""))
	if target not in ["narration", "in_person"]:
		return false
	# On a direct result load the original reveal page was never played.
	_event_portrait_revealed = true
	var meeting := target == "in_person"
	var actor := str(_current_presentation.get("remote_actor", ""))
	_current_presentation = {
		"channel": target,
		"scene_location": choice.get("result_background", _current_presentation.get("scene_location", "")),
		"participants": ["player", actor] if meeting else ["player"],
		"portrait_role": "present" if meeting else "none",
		"nameplate_role": "auto" if meeting else "hidden",
	}
	return true

func _apply_choice_result_visual(choice: Dictionary) -> void:
	if _current.has("family_pages"):
		return
	# The fifth-year curation can precede W240. Keep its own result surface.
	if int(_current.get("year_scene_year", 0)) == 5 and FULL_STORY_FLOW.is_full_run():
		var still := YEAR_MEMORY.selected_path(5)
		if not still.is_empty():
			_bg_img.texture = ImageRegistry.load_texture(still, 240)
			_set_living_background_blur(false)
			_show_portrait("", true)
			return
	if is_instance_valid(_shuttle_window):
		_shuttle_window.hide()
	# This visit changes location within results, not upon selecting a button.
	# The prose/result page (also on restore) owns the first visible cut.
	if str(_current.get("id", "")) in [M23_PARENTS, M27_JAEHYUK_PITCH] \
			or _is_first_ktx_choice() or _is_w96_return_choice() or _is_w220_cafe_choice():
		return
	var result_cg_id := str(choice.get("result_cg", _current.get("result_cg", "")))
	if result_cg_id != "":
		var result_cg_path := ImageRegistry.get_cg(result_cg_id)
		if result_cg_path != "" and ImageRegistry.has_texture(result_cg_path):
			var reveal_paragraph: int = maxi(0, int(choice.get(
				"result_cg_reveal_paragraph",
				_current.get("result_cg_reveal_paragraph", 0))))
			if reveal_paragraph > 0:
				# The added exchange of names still takes place at the stop.
				if _introduce_at_bus_stop(str(_current.get("id", "")), _pending_result_choice_index):
					reveal_paragraph += 1
				_event_cg_id = result_cg_id
				_event_cg_path = result_cg_path
				_event_cg_reveal_paragraph = reveal_paragraph
				return
			var result_cg_mode := (
				"finale"
				if DataRegistry.get_scene_direction_event_intent(
					str(_current.get("id", ""))) == "finale"
				else "time_cut")
			_begin_story_scene_transition(result_cg_mode)
			_bg_img.texture = ImageRegistry.load_texture(result_cg_path, _story_visual_turn())
			_current_uses_cg = true
			_event_cg_id = result_cg_id
			_event_cg_path = result_cg_path
			if not _read_only_replay:
				MetaProgression.record_cg_unlocked(result_cg_id)
			_apply_story_surface_palette(true)
			_configure_living_scene()
			BGMPlayer.update_event_ambience(_current, result_cg_id)
			_show_portrait(_resolved_choice_result_portrait_id(choice), true)
			if _hud_panel != null and is_instance_valid(_hud_panel):
				_hud_panel.visible = false
		return

	var channel_changed := _apply_result_channel(choice)
	var result_background_id := _resolve_story_background_id(
		str(choice.get("result_background", _current.get("result_background", ""))))
	if result_background_id == "":
		# A result portrait is an independent presentation override. Do not require
		# an otherwise unrelated background move before applying it.
		if channel_changed:
			_configure_living_scene()
		if channel_changed or choice.has("result_portrait"):
			_show_portrait(
				_resolved_choice_result_portrait_id(choice),
				bool(_current.get("bg_focus", false)))
		return
	var result_background_path := ImageRegistry.get_background(result_background_id)
	if result_background_path == "" or not ImageRegistry.has_texture(result_background_path):
		return
	var sinchon_offer := str(_current.get("id", "")) == SINCHON_OFFER
	if sinchon_offer and result_background_id == SINCHON_OFFER_SEDAN \
			and _event_background_id == result_background_id and _portrait_frame.visible:
		# This result stays at the stop with the same person and sound.
		return
	_begin_story_scene_transition("explicit_move")
	_bg_img.texture = ImageRegistry.load_texture(result_background_path)
	_event_background_id = result_background_id
	_current_uses_cg = false
	_apply_story_surface_palette(false)
	var result_event: Dictionary = _current.duplicate(true)
	result_event["background"] = result_background_id
	_configure_living_scene(result_event)
	if sinchon_offer:
		# Result paragraph 1 must not reopen the outdoor umbrella on cold load.
		_event_portrait_revealed = true
	_show_portrait(
		_resolved_choice_result_portrait_id(choice),
		bool(_current.get("bg_focus", false)))
	var result_ambience := str(choice.get("result_ambience", "")).strip_edges()
	if result_ambience == "current_housing":
		BGMPlayer.update_idle_ambience()
	elif result_ambience == "intentional_silence":
		BGMPlayer.clear_ambience_immediate()
	elif not result_ambience.is_empty():
		BGMPlayer.set_ambience(result_ambience)
		BGMPlayer.set_season_ambience("")
	else:
		BGMPlayer.update_event_ambience(result_event, "", result_background_id)

# A text reply or a walk to the station must not seal a weekly decision,
# consume a PIN, award money, or create a second scheduled event.
func _advance_prompt(next: Dictionary, index: int) -> void:
	_record_dialogue_choice(_current.choices[index], index)
	_stop_story_choice_countdown()
	_cancel_hold_choice_tween()
	_set_choice_dock_active(false)
	_set_portrait_choice_focus(false)
	_showing_choices = false
	# A portrait cut at the new table must start on the first paragraph,
	# never on the final page index of the previous conversation.
	_para_index = 0
	_current_transition_mode = "explicit_move" if _resolve_story_background_id(next.background) != _event_background_id else ""
	_current = next
	EventManager.current_event = _current
	if not next.has("door212") or next.door212.path not in ["0k","0kk"]:
		AudioManager.play("ink_confirm", -6.0)
	AudioManager.play_haptic(&"commit_choice")
	_render_current()
	if next.has("door212") and NIGHT_DOOR.P.tapping(next.door212):
		_complete_typing()
		_show_choices()


func _on_choice(idx: int):
	if _story_popup_open() or is_instance_valid(_activities):
		return
	if _transitioning or _story_scene_transition_active \
			or _pending_after_result:
		return
	var choices: Array = _current.get("choices", [])
	if idx < 0 or idx >= choices.size():
		return
	var choice: Dictionary = choices[idx]
	if not _choice_visible(choice, idx):
		return
	if _current.has("guarantor") or _current.has("arrival") or _current.has("three_paths") or _current.has("door212") or _current.has("changwon") or _current.has("first_day") or _current.has("last_coin") or _current.has("late_story"):
		if _read_only_replay or (choice.has("scene_prompt") and not _showing_choices):
			return
		var kind := "three_paths" if _current.has("three_paths") else ("arrival" if _current.has("arrival") else "guarantor")
		if _current.has("last_coin"): kind = "last_coin"
		if _current.has("late_story"): kind = "late_story"
		if _current.has("first_day"): kind = "first_day"
		if _current.has("changwon"): kind = "changwon"
		if _current.has("door212"): kind = "door212"
		var episode: GDScript = {"late_story":LATE_STORY, "last_coin":LAST_COIN, "first_day":FIRST_DAY, "changwon":CHANGWON, "door212":NIGHT_DOOR, "three_paths":THREE, "arrival":ARRIVAL, "guarantor":GUARANTOR}[kind]
		var key := kind + "_choice"
		var next: Dictionary = episode.advance(_current,idx,LocaleManager.language)
		if next.is_empty():
			return
		if kind == "door212" and NIGHT_DOOR.P.tapping(_current.door212):
			AudioManager.play("box_land", -13.0 if _current.door212.path == "0" else -4.0)
		if not next.has(key):
			_advance_prompt(next,idx)
			return
		_current = next
		EventManager.current_event = next
		idx = next[key]
		choices = next.choices
		choice = choices[idx]
	if _current.has("picnic") or _current.has("deadline") or (_current.has("weekend") and not _read_only_replay):
		if _read_only_replay or not _showing_choices:
			return
		var episode := PICNIC if _current.has("picnic") else (WEEKEND if _current.has("weekend") else DEADLINE)
		var next: Dictionary = episode.advance(_current,idx,LocaleManager.language)
		if next.is_empty():
			return
		if not next.has("family_result_pages"):
			_advance_prompt(next,idx)
			return
		_current = next
		EventManager.current_event = next
		choices = next.choices
		choice = choices[idx]
	if _current.has("family_door"):
		if _read_only_replay or not _showing_choices:
			return
		var family := DOOR.advance(_current,idx,LocaleManager.language)
		if family.is_empty():
			return
		if not family.has("family_choice"):
			_advance_prompt(family,idx)
			return
		_current = family
		EventManager.current_event = _current
		idx = family.family_choice
		choices = family.choices
		choice = choices[idx]
	if _current.has("autumn_answers"):
		if _read_only_replay or (choice.has("scene_prompt") and not _showing_choices):
			return
		var next_page := AUTUMN.new().advance(_current, idx, LocaleManager.language)
		if next_page.is_empty():
			return
		if next_page.choices.size() > 1:
			_advance_prompt(next_page, idx)
			return
		_current = next_page
		EventManager.current_event = _current
		idx = 0
		choices = _current.choices
		choice = choices[idx]
	if _current.has("trip_replies") and (choice.has("scene_prompt") or choice.has("trip_commit")):
		if not _showing_choices:
			return
		var trip_page := TRIP.step(_current, idx)
		if trip_page.is_empty():
			return
		if not TRIP.valid_ticket(trip_page.trip_replies):
			_advance_prompt(trip_page, idx)
			return
		_current = trip_page
		EventManager.current_event = trip_page
		idx = 0
		choices = _current.choices
		choice = choices[idx]
	if _current.has("reunion_replies") and choice.get("scene_prompt", false):
		if _showing_choices:
			var path := str(_current.reunion_replies) + str(idx)
			var fresh: Dictionary = DataRegistry.find_event(REUNION.FIRST)
			_advance_prompt(REUNION.resolve(fresh, {"id": REUNION.FIRST, "reunion_replies": path}, false), idx)
		return
	if _current.has("locker_step"):
		if not _showing_choices:
			return
		var next := LOCKER.next_step(_current, idx)
		if not next.is_empty():
			if next.locker_step != "signed":
				_advance_prompt(next, idx)
				return
			# All payment sizes settle the same original bank option.
			_current = next
			EventManager.current_event = next
			idx = 0
			choices = _current.choices
			choice = choices[idx]
	var expression_choice := GameState.is_expression_choice(choice)
	var current_event_id := str(_current.get("id", ""))
	var chapter5_choice_transaction := not _read_only_replay \
		and not expression_choice \
		and CHAPTER5_CAUSAL_ROUTE.is_owned_event(current_event_id)
	if chapter5_choice_transaction \
			and not GameState.chapter5_causal_choice_available(
				current_event_id, idx):
		return
	var chapter5_finale_choice_transaction := not _read_only_replay \
		and not expression_choice \
		and GameState.chapter5_finale_is_owned_event(current_event_id)
	if chapter5_finale_choice_transaction \
			and not GameState.chapter5_finale_choice_available(
				current_event_id, idx):
		return
	var v2_choice_transaction := not _read_only_replay and not expression_choice \
		and DEMO_CORE_LOOP_V2.story_choice_transaction_required(
			current_event_id, idx, _queue)
	if v2_choice_transaction \
			and not DEMO_CORE_LOOP_V2.story_choice_commit_available(
				current_event_id, idx, _queue):
		return
	var legacy_opening_send := not _read_only_replay \
		and not expression_choice \
		and DEMO_CORE_LOOP_V2.is_active() \
		and current_event_id \
			== DEMO_CORE_LOOP_V2.OPENING_APPLICATION_EVENT_ID
	var v2_choice_snapshot: Dictionary = (
		GameState.serialize().duplicate(true) if v2_choice_transaction else {})
	var chapter5_choice_snapshot: Dictionary = (
		GameState.serialize().duplicate(true)
		if chapter5_choice_transaction else {})
	var chapter5_finale_choice_snapshot: Dictionary = (
		GameState.serialize().duplicate(true)
		if chapter5_finale_choice_transaction else {})
	_stop_story_choice_countdown()
	if _read_only_replay \
			and current_event_id == DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID:
		var replay_choice_snapshot := \
			DEMO_CORE_LOOP_V2.first_bill_replay_snapshot_with_choice(
				_first_bill_replay_snapshot, idx)
		if replay_choice_snapshot.is_empty():
			return
		_first_bill_replay_snapshot = replay_choice_snapshot
		_first_bill_replay_fatal_choice = \
			DEMO_CORE_LOOP_V2.first_bill_replay_choice_is_fatal(
				_first_bill_replay_snapshot, idx)
	elif current_event_id == DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID:
		_first_bill_live_prechoice_snapshot = \
			DEMO_CORE_LOOP_V2.build_first_bill_replay_snapshot()
	var commitment_contract: Dictionary = EventManager.narrative_commitment_contract(
		current_event_id, GameState.turn) if not _read_only_replay else {}
	var owns_weekly_commitment := not commitment_contract.is_empty() \
			and not GameState.has_weekly_commitment_for_turn(GameState.turn)
	if owns_weekly_commitment:
		var commitment_background_id := _choice_result_background_id(choice)
		if not commitment_background_id.is_empty():
			# Store the concrete settled location before the result transition. Echoes
			# must not reinterpret a past room after a later move or marriage change.
			commitment_contract["scene_background_id"] = commitment_background_id
	var commitment_person_id := str(commitment_contract.get("person_id", ""))
	var commitment_baseline: Dictionary = GameState.weekly_commitment_snapshot(
		commitment_person_id) if owns_weekly_commitment else {}
	_pending_result_choice_index = idx
	_record_dialogue_choice(choice, idx)
	if (_current.get("choices", []) as Array).size() > 1 and not _suppress_choice_sound():
		var major := str(choice.get("choice_kind", "")) == "decision" or current_event_id in [
			"story_knee_choice", "arc_temptation_01", "arc_father_passing"]
		AudioManager.play("ink_decision" if major else "ink_confirm", -6.0)
	AudioManager.play_haptic(&"commit_choice")
	_play_story_ink_transition("choice", 0.65)
	_pulse_story_choice_commit()

	_pending_follow_up = ""
	if _read_only_replay and not _first_bill_replay_fatal_choice:
		_pending_follow_up = _choice_follow_up_id(choice, current_event_id, idx)
	var result: String = _fmt(_decision_result(current_event_id, idx, str(choice.get("result_text", ""))))
	var has_result_record: bool = not _read_only_replay \
		and result != "" and _story_choice_has_visible_result(choice)

	var before := Vector2i(GameState.health, GameState.mental)
	if not _read_only_replay:
		# Capture the offer before the chosen effects change cash, items or gates.
		var record_offer := not expression_choice and FULL_STORY_FLOW.is_full_run()
		var offered_decision := record_offer and RHYTHM_RECALL.offers_decision(
			choices, _visible_choice_indices(_current))
		if not GameState.choice_available(_current, choice) \
				or not GameState.apply_choice(_current, choice):
			if v2_choice_transaction:
				GameState.call(
					"_restore_serialized_snapshot_exact", v2_choice_snapshot)
			if chapter5_choice_transaction:
				GameState.call(
					"_restore_serialized_snapshot_exact",
					chapter5_choice_snapshot)
			if chapter5_finale_choice_transaction:
				GameState.call(
					"_restore_serialized_snapshot_exact",
					chapter5_finale_choice_snapshot)
			return
		# As in FullStoryFlow, follow-up requirements see the successful
		# choice's own flags. Gallery replay above uses its frozen selectors.
		_pending_follow_up = _choice_follow_up_id(choice, current_event_id, idx)
		if current_event_id in [YEAR_TWO.LOSS, YEAR_TWO.JANUARY, YEAR_FIVE.WEDDING, YEAR_FIVE.OFFER] or current_event_id in YEAR_FOUR.BOTTOM:
			result = _fmt(_decision_result(current_event_id, idx, str(choice.get("result_text", ""))))
		if record_offer:
			GameState.event_log.back()["offered_decision"] = offered_decision
		var lesson_chart := FULL_STORY_FLOW.append_lesson_chart(current_event_id, idx)
		if not lesson_chart.is_empty():
			_queue.push_front(lesson_chart)
		if v2_choice_transaction:
			var story_recorded := DEMO_CORE_LOOP_V2.note_story_choice(
				current_event_id, idx, _queue)
			if not story_recorded:
				GameState.call(
					"_restore_serialized_snapshot_exact",
					v2_choice_snapshot)
				push_error(
					"Core Loop V2 Story choice lost its exact receipt transaction" \
					if not legacy_opening_send else \
					"Legacy opening Send lost its exact application owner")
				return
		if chapter5_choice_transaction:
			var chapter5_record := GameState.record_chapter5_causal_choice(
				current_event_id, idx)
			if not bool(chapter5_record.get("ok", false)):
				GameState.call(
					"_restore_serialized_snapshot_exact",
					chapter5_choice_snapshot)
				push_error(
					"Chapter 5 causal choice lost its exact receipt transaction: %s"
					% str(chapter5_record.get("error", "unknown")))
				return
			# Chapter 5 owns its own calendar edges. This suppresses the stale
			# W217 -> W219 authored follow-up and admits only W210's second root,
			# after the return-call receipt now exists.
			_pending_follow_up = ""
			_queue_chapter5_same_turn_ingress()
		if chapter5_finale_choice_transaction:
			var finale_record := GameState.record_chapter5_finale_choice(
				current_event_id, idx)
			if not bool(finale_record.get("ok", false)):
				GameState.call(
					"_restore_serialized_snapshot_exact",
					chapter5_finale_choice_snapshot)
				push_error(
					"Chapter 5 finale choice lost its exact receipt transaction: %s"
					% str(finale_record.get("error", "unknown")))
				return
			# The ledger owns every terminal edge. In particular, it alone admits
			# the second W240 decision after the signature receipt exists.
			_pending_follow_up = ""
			_queue_chapter5_finale_same_turn_ingress()
		if not expression_choice:
			DEMO_CORE_LOOP_V2.note_post_demo_application_result(
				current_event_id, idx)
		if not expression_choice and owns_weekly_commitment:
			var forgone_choice_indexes: Array[int] = []
			for alternative_index in _visible_choice_indices(_current):
				if alternative_index != idx:
					forgone_choice_indexes.append(alternative_index)
			GameState.record_story_weekly_commitment(
				current_event_id, idx, commitment_baseline,
				forgone_choice_indexes, commitment_contract)
		if current_event_id == DEMO_CORE_LOOP_V2.FIRST_BILL_DECISION_ID:
			_capture_first_bill_replay_snapshot(idx)

	# 결과 텍스트 표시
	_showing_choices = false
	_choice_box.visible = false
	_set_choice_dock_active(false)
	_set_portrait_choice_focus(false)
	for c in _choice_box.get_children():
		c.queue_free()
	_apply_choice_result_visual(choice)

	if (int(_current.get("year_scene_year", 0)) in [1, 2, 3, 4] or (current_event_id == DECISION_PHONE.JOB_APP and choices.size() == 1)) and FULL_STORY_FLOW.is_full_run() and not _read_only_replay:
		# The cut or single-action outcome already has a reading surface; the choice receipt still commits normally.
		_after_result()
	elif result != "":
		if has_result_record:
			_show_story_result_record(choice)
		# Other events must keep their pre-effect formatted result.
		_apply_story_page_data(_localized_result_page_data(idx) if _has_result_location_cut(current_event_id, idx) \
			else _with_minjun_thought(_story_page_data(result), idx))
		_para_index = 0
		_pending_after_result = true
		_refresh_story_paragraph_presentation(
			_story_source_paragraph_index(_para_index))
		_apply_authored_result_location(true)
		if not _read_only_replay and not expression_choice and FULL_STORY_FLOW.is_full_run():
			_show_body_changes(Vector2i(GameState.health, GameState.mental) - before)
		if current_event_id == _object_insert.CLERK:
			_object_insert.scan()
		if current_event_id == "arc_father_passing_hospital_room":
			BGMPlayer.play_bedside_memory()
		AudioManager.play_scene_result_paragraph_cues(
			current_event_id, _event_cg_id, idx,
			_story_source_paragraph_index(_para_index))
		if not _open_interaction_on_result_start(current_event_id, idx):
			_start_typing(_paragraphs[0])
	else:
		_after_result()

func _mount_hands_on(beat: Control, params: Dictionary) -> void:
	var backdrop := str(params.get("backdrop_path", ""))
	beat.set_meta("hands_on_art_path", backdrop)
	var phone_id := backdrop.get_file().get_basename()
	if HANDS_ON_LOCATIONS.data.phone_glass_centers.has(phone_id):
		beat.set_meta("phone_glass_center", float(HANDS_ON_LOCATIONS.data.phone_glass_centers[phone_id]))
	beat.set_meta("hands_on_backdrop", not backdrop.is_empty())
	var grade: ShaderMaterial
	if not backdrop.is_empty() and _story_bg_material:
		grade = _story_bg_material.duplicate() as ShaderMaterial
		grade.set_shader_parameter("pane_overlay_enabled", false)
		grade.set_shader_parameter("blur_px", 0.0)
		beat.set_meta("hands_on_grade", grade)
	for property in ["font_path", "item_path", "backdrop_path"]:
		if params.has(property) and property in beat:
			beat.set(property, params[property])
	_interaction_beat = beat
	add_child(beat)
	if not backdrop.is_empty() and not "backdrop_path" in beat and beat.get_script() != FEED_BEAT:
		var art := TextureRect.new()
		art.texture = load(backdrop)
		art.material = grade
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beat.add_child(art)
		beat.move_child(art, 1)


func _after_result_or_beat() -> void:
	var rule: Dictionary = _hands_on_rule(str(_current.get("id", "")), "after_result", _pending_result_choice_index)
	if is_instance_valid(_interaction_beat):
		return
	if rule.get("kind") != "pin" or _read_only_replay:
		_after_result()
		return
	var pad: Control = PIN_PAD_BEAT.new()
	pad.name = "PinPadBeat"
	pad.set_meta("write_flag", rule.params.write_flag)
	pad.set("balance_after", float(GameState.money))
	pad.connect("completed", _on_interaction_beat_completed)
	_mount_hands_on(pad, rule.params)


## A hands-on beat that performs the act the page just described, before the
## choices open. Returns true while it owns the screen.
func _open_interaction_before_choices() -> bool:
	var event_id := str(_current.get("id", ""))
	var rule := _hands_on_rule(event_id, "before_choices")
	if rule.is_empty() or _read_only_replay or is_instance_valid(_interaction_beat) \
			or _interaction_before_choices_done == event_id:
		return false
	var beat: Control
	match rule.kind:
		"trace":
			beat = TRACE_WRITE_BEAT.new()
			beat.name = "TraceWriteBeat"
			beat.set("line_text", LocaleManager.ui("5년. 30억.", "Five years. Three billion won."))
		"feed":
			beat = FEED_BEAT.new()
			beat.set("params", rule.params)
		_:
			return false
	beat.connect("completed", _finish_before_choices.bind(event_id))
	_mount_hands_on(beat, rule.params)
	return true


func _finish_before_choices(_value: Variant, event_id: String) -> void:
	_interaction_beat.queue_free()
	_interaction_beat = null
	_interaction_before_choices_done = event_id
	_show_choices()
	if _showing_choices:
		_choice_click_guard.arm_confirm(get_viewport().gui_get_focus_owner())


func _on_interaction_beat_completed(value: Variant) -> void:
	if is_instance_valid(_interaction_beat):
		if _interaction_beat.has_meta("write_flag") and not _read_only_replay:
			GameState.flags[str(_interaction_beat.get_meta("write_flag"))] = str(value)
		_interaction_beat.queue_free()
	_interaction_beat = null
	_after_result()


func _year_journal_line() -> String:
	# Reuse the actual choice recorded during this year, rendered from the
	# active locale. The year-close action itself is already the newest row.
	var first_turn := maxi(1, GameState.turn - 47)
	for i in range(GameState.event_log.size() - 2, -1, -1):
		var entry: Dictionary = GameState.event_log[i]
		if int(entry.get("turn", 0)) < first_turn:
			break
		var recorded: Dictionary = DataRegistry.find_event(str(entry.get("event_id", "")))
		var choices: Array = recorded.get("choices", [])
		var index := int(entry.get("choice_index", -1))
		if index >= 0 and index < choices.size():
			return _fmt(str(choices[index].get("text", "")))
	return ""


func _quoted_reply(choice: Dictionary) -> String:
	# Inspect the template so punctuation in a custom name cannot be a reply.
	var text := str(choice.get("result_text", ""))
	var pairs := {"“": "”", "‘": "’", "「": "」", "『": "』", "\"": "\""}
	var start := text.length()
	var end := -1
	for opener in pairs:
		var left := text.find(opener)
		if left >= 0 and left < start:
			var right := text.find(pairs[opener], left + 1)
			if right > left + 1:
				start = left
				end = right
	# Straight single quotes may surround English texts. Ignore apostrophes
	# inside names and contractions, including those inside the quoted line.
	if text.contains("'"):
		var quoted := RegEx.create_from_string(r"(?<![\p{L}\p{N}])'([^\n]+?)'(?![\p{L}\p{N}])").search(text)
		if quoted != null and quoted.get_start() < start:
			return _fmt(quoted.get_string(1))
	return _fmt(text.substr(start + 1, end - start - 1)) if end > start else ""


func _open_interaction_on_result_start(event_id: String, choice_index: int) -> bool:
	var rule := _hands_on_rule(event_id, "result_start", choice_index)
	if rule.is_empty() or _read_only_replay or is_instance_valid(_interaction_beat):
		return false
	var kind := str(rule.kind)
	match kind:
		"trace":
			var journal := TRACE_WRITE_BEAT.new()
			if rule.params.get("source") == "net_assets":
				journal.caption = LocaleManager.ui("5년. 30억.", "Five years. Three billion won.")
				journal.line_text = LocaleManager.format_money(GameState.get_total_asset_value())
			else:
				journal.line_text = _year_journal_line()
				journal.file_record = rule.params.get("source") == "file_receipt"
				if journal.line_text.is_empty() and not rule.params.has("home_surface"):
					# Sparse legacy saves still have the current outdoor decision.
					journal.line_text = _fmt(str(_current.choices[choice_index].text))
			if journal.line_text.is_empty():
				journal.free()
				return false
			journal.completed.connect(_finish_result_start_beat)
			_mount_hands_on(journal, rule.params)
			return true
		"feed":
			var feed := FEED_BEAT.new()
			feed.params = rule.params
			feed.completed.connect(_finish_result_start_beat)
			_mount_hands_on(feed, rule.params)
			return true
		"pin":
			var pad: Control = PIN_PAD_BEAT.new()
			pad.name = "PinSendBeat"
			pad.set("mode", str(rule.params.get("mode", "send")))
			pad.set("balance_after", float(GameState.money))
			pad.set("expected_pin", str(GameState.flags.get(str(rule.params.read_flag), "")))
			if rule.params.get("mode", "send") == "send":
				pad.set("prompt_text", LocaleManager.ui("비밀번호를 보내세요", "Send the PIN"))
				pad.set("wrong_reply", LocaleManager.ui("“틀렸는데요. 본인 거요.”", "“That’s wrong. Your own.”"))
			else:
				pad.set("wrong_reply", _hands_on_text(str(rule.params.get("wrong_reply_key", ""))))
			pad.connect("completed", _finish_result_start_beat)
			_mount_hands_on(pad, rule.params)
			return true
		"scan":
			var scan: Control = SCAN_BEAT.new()
			scan.name = "ScanBeat"
			scan.set("item_label", LocaleManager.ui("참치마요 삼각김밥", "Tuna-mayo rice ball"))
			scan.set("price", float(rule.params.price))
			scan.connect("completed", _finish_result_start_beat)
			_mount_hands_on(scan, rule.params)
			return true
		"sign":
			var sign: Control = TRACE_WRITE_BEAT.new()
			sign.name = "SignBeat"
			if rule.params.get("caption") == "return_form":
				sign.set("caption", LocaleManager.ui("반환 동의서 · 서명", "Return consent form · Signature"))
			sign.set("line_text", _fmt("{name}"))
			sign.connect("completed", _finish_result_start_beat)
			_mount_hands_on(sign, rule.params)
			return true
		"type":
			var choices: Array = _current.get("choices", [])
			var line := ""
			if choice_index >= 0 and choice_index < choices.size():
				line = _fmt(str((choices[choice_index] as Dictionary).get("text", "")))
			line = line.strip_edges().trim_prefix("“").trim_suffix("”").trim_prefix("\"").trim_suffix("\"")
			if rule.params.get("source") == "result_quote" and choice_index >= 0 and choice_index < choices.size():
				line = _quoted_reply(choices[choice_index])
			if line.is_empty():
				return false
			var reply: Control = TYPE_REPLY_BEAT.new()
			reply.name = "TypeReplyBeat"
			reply.set("reply_text", line)
			if rule.params.get("header") == "hanbit":
				reply.set("header_text", LocaleManager.ui("한빛유통 채용팀", "Hanbit Distribution Recruiting"))
			reply.connect("completed", _finish_result_start_beat)
			_mount_hands_on(reply, rule.params)
			return true
	return false


func _finish_result_start_beat(_value: Variant = null) -> void:
	if is_instance_valid(_interaction_beat):
		_interaction_beat.queue_free()
	_interaction_beat = null
	_start_typing(_paragraphs[0])


func _after_result():
	if not _read_only_replay and FULL_STORY_FLOW.owns_session():
		# A saved result is an observation of the original choice, not a second
		# application. Seal it only after its final page, before clearing the
		# exact choice index required to verify the existing event receipt.
		if _pending_after_result and (_typing or _para_index < _paragraphs.size()):
			return
		var choices: Array = _current.get("choices", [])
		if _pending_result_choice_index < 0 \
				or _pending_result_choice_index >= choices.size() \
				or not FULL_STORY_FLOW.close_result(
					str(_current.get("id", "")), _pending_result_choice_index,
					GameState.is_expression_choice(choices[_pending_result_choice_index])):
			push_error("Full story preview could not close its exact result")
			return
	_pending_after_result = false
	_pending_result_choice_index = -1
	if is_instance_valid(_cash_slip):
		_cash_slip.clear()
	_clear_result_record_card()
	if _read_only_replay and _first_bill_replay_fatal_choice:
		_first_bill_replay_fatal_choice = false
		_pending_follow_up = ""
		_queue.clear()
		_finish_all()
		return
	if not _read_only_replay and _story_has_pending_fatal_state():
		_pending_follow_up = ""
		_queue.clear()
		_finish_all()
		return
	_next_transition_mode = ""
	_next_transition_contract = {}
	# 선택의 follow_up_event가 있으면 큐 맨 앞에 끼워 이어서 재생한다. 정본
	# 전환 원장이 same_location으로 묶은 직접 후속만 새 장면 페이드를 생략한다.
	if _pending_follow_up != "" and not DataRegistry.find_event(_pending_follow_up).is_empty():
		var transition := DataRegistry.get_story_transition(
				str(_current.get("id", "")), _pending_follow_up)
		_next_transition_contract = transition.duplicate(true)
		_next_transition_mode = str(transition.get("mode", ""))
		_queue.push_front(_pending_follow_up)
	_pending_follow_up = ""
	# EventManager가 중복으로 쌓아둔 follow_up은 비워준다 (apply_choice 경유 안 함)
	_load_next_event()

func _chapter_card_advance():
	AudioManager.play("ink_confirm")
	var choices: Array = _current.get("choices", [])
	if choices.size() > 0 and not _read_only_replay:
		if not GameState.apply_choice(_current, choices[0]):
			return
		if FULL_STORY_FLOW.owns_session() and not FULL_STORY_FLOW.close_result(
				str(_current.get("id", "")), 0,
				GameState.is_expression_choice(choices[0])):
			push_error("Full story preview could not close its chapter card")
			return
	_load_next_event()

func _add_chapter_ink_frame(ov: Control, palette: Dictionary) -> void:
	var black: float = float(palette["black"])
	var white: float = float(palette["white"])
	var line_col: Color = palette["line"]
	var text_col: Color = palette["dim"]
	var rule_col := Color(line_col.r, line_col.g, line_col.b, 0.055 + black * 0.035 + white * 0.030)
	for x in [0.18, 0.50, 0.82]:
		var rule := ColorRect.new()
		rule.color = rule_col
		rule.anchor_left = x
		rule.anchor_right = x
		rule.anchor_top = 0.12
		rule.anchor_bottom = 0.88
		rule.offset_left = -0.5
		rule.offset_right = 0.5
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(rule)
	for y in [0.18, 0.34, 0.66, 0.82]:
		var rule := ColorRect.new()
		rule.color = rule_col
		rule.anchor_left = 0.16
		rule.anchor_right = 0.84
		rule.anchor_top = y
		rule.anchor_bottom = y
		rule.offset_top = -0.5
		rule.offset_bottom = 0.5
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(rule)

	var file_box := VBoxContainer.new()
	file_box.anchor_left = 0.08
	file_box.anchor_right = 0.32
	file_box.anchor_top = 0.12
	file_box.anchor_bottom = 0.24
	file_box.add_theme_constant_override("separation", 5)
	file_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(file_box)

	var case_lbl := Label.new()
	case_lbl.text = _tr("기록 번호", "CASE FILE")
	_register_story_font(case_lbl, "font_size", 13)
	case_lbl.add_theme_color_override("font_color", text_col)
	case_lbl.modulate.a = 0.82
	_apply_font(case_lbl)
	file_box.add_child(case_lbl)

	var run_lbl := Label.new()
	run_lbl.text = _tr("50만원 / 30억 / 5년", "500 thousand won / 3 billion won / 5 YEARS")
	_register_story_font(run_lbl, "font_size", 13)
	run_lbl.add_theme_color_override("font_color", Color("#d7dce5").lerp(Color("#f8fbff"), white * 0.45))
	run_lbl.modulate.a = 0.78
	_apply_font(run_lbl, true)
	file_box.add_child(run_lbl)

func _render_chapter_card_cinematic():
	_clear_conversation()
	_ensemble.clear(_portrait)
	_apply_story_surface_palette(false, true)
	var palette := _story_palette()
	var black: float = float(palette["black"])
	var white: float = float(palette["white"])
	var focus_col: Color = palette["focus"]
	var text_col: Color = palette["text"]
	var dim_col: Color = palette["dim"]
	# 배경: Gangnam Ink 챕터 카드
	_bg_img.texture = null
	_bg_dim.color = Color("#030405", 0.98).lerp(Color("#000000", 0.99), black).lerp(Color("#101820", 0.96), white)
	# 일반 UI 숨김
	_portrait_frame.visible = false
	_name_panel.visible = false
	_text_panel.visible = false
	_continue_hint.visible = false
	if _hud_panel != null and is_instance_valid(_hud_panel):
		_hud_panel.visible = false
	if FULL_STORY_FLOW.is_full_run() and str(_current.get("id", "")) in [
			"chapter_card_33", "chapter_card_34", "chapter_card_35", "chapter_card_36", "chapter_card_37"]:
		# The ink card is not a place. Stop physical layers, not the score.
		BGMPlayer.clear_ambience_immediate()
	else:
		BGMPlayer.update_event_ambience(_current)

	# 오버레이 컨테이너
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ov)
	_chapter_overlay = ov
	_add_chapter_ink_frame(ov, palette)

	# 중앙 VBox
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.anchor_left = 0.12
	vbox.anchor_right = 0.88
	vbox.anchor_top = 0.22
	vbox.anchor_bottom = 0.78
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(vbox)

	# ① 챕터 번호 — 작게, 차갑게
	var num_lbl := Label.new()
	num_lbl.name = "ChapterTitle"
	num_lbl.text = _fmt(str(_current.get("title", "")))
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_register_story_font(num_lbl, "font_size", 17)
	num_lbl.add_theme_color_override("font_color", focus_col)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(num_lbl)
	num_lbl.modulate.a = 0.0
	vbox.add_child(num_lbl)

	# 회상에서도 해당 장의 연차를 표시한다.
	var chapter := str(_current.get("id", "")).trim_prefix("chapter_card_").to_int() - 32
	var sep := HBoxContainer.new()
	sep.name = "ChapterYears"
	sep.alignment = BoxContainer.ALIGNMENT_CENTER
	sep.add_theme_constant_override("separation", 7)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for year in range(1, 6):
		var mark := ColorRect.new()
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.custom_minimum_size = Vector2(36 if year == chapter else 20, 3)
		mark.color = focus_col if year == chapter else Color(dim_col, 0.60 if year < chapter else 0.24)
		sep.add_child(mark)
	sep.modulate.a = 0.0
	vbox.add_child(sep)

	# ③ 본문 파싱 — 첫 줄 = 부제(크게), 나머지 = 설명(작게)
	var desc: String = _fmt(str(_current.get("description", "")))
	var all_lines: PackedStringArray = desc.split("\n")
	var subtitle: String = all_lines[0].strip_edges() if all_lines.size() > 0 else ""
	var body_parts: Array = []
	for i in range(1, all_lines.size()):
		var l: String = all_lines[i].strip_edges()
		if l != "":
			body_parts.append(l)
	var body_text: String = "\n".join(body_parts)

	# 부제 레이블 (크게)
	var sub_lbl := Label.new()
	sub_lbl.name = "ChapterSubtitle"
	sub_lbl.text = subtitle
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_register_story_font(sub_lbl, "font_size", 52)
	sub_lbl.add_theme_color_override("font_color", text_col)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_font(sub_lbl, true)
	sub_lbl.modulate.a = 0.0
	vbox.add_child(sub_lbl)

	# 설명 레이블 (작게)
	var desc_lbl: RichTextLabel = null
	if body_text != "":
		desc_lbl = RichTextLabel.new()
		desc_lbl.name = "ChapterDescription"
		desc_lbl.bbcode_enabled = true
		desc_lbl.fit_content = true
		desc_lbl.scroll_active = false
		desc_lbl.text = "[center]" + body_text + "[/center]"
		_register_story_font(desc_lbl, "normal_font_size", 21)
		desc_lbl.add_theme_color_override("default_color", dim_col.lerp(text_col, 0.3))
		if _font:
			desc_lbl.add_theme_font_override("normal_font", _font)
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc_lbl.modulate.a = 0.0
		vbox.add_child(desc_lbl)

	# 클릭 힌트 — 하단 고정
	var hint := Label.new()
	hint.name = "ChapterHint"
	hint.text = _advance_legend()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_register_story_font(hint, "font_size", 16)
	hint.add_theme_color_override("font_color", dim_col)
	_apply_font(hint)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_bottom = -32
	hint.offset_top = -64
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.modulate.a = 0.0
	ov.add_child(hint)

	# 순차 페이드인 애니메이션
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(num_lbl, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sep, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.1)
	tw.tween_property(sub_lbl, "modulate:a", 1.0, 0.75).set_trans(Tween.TRANS_SINE)
	if desc_lbl != null:
		tw.tween_interval(0.3)
		tw.tween_property(desc_lbl, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.5)
	tw.tween_property(hint, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE)

func _refresh_chapter_card_language() -> void:
	if not is_instance_valid(_chapter_overlay):
		return
	var title := _chapter_overlay.find_child("ChapterTitle", true, false) as Label
	var subtitle := _chapter_overlay.find_child("ChapterSubtitle", true, false) as Label
	var description := _chapter_overlay.find_child("ChapterDescription", true, false) as RichTextLabel
	var hint := _chapter_overlay.find_child("ChapterHint", true, false) as Label
	if is_instance_valid(title):
		title.text = _fmt(str(_current.get("title", "")))
	var desc: String = _fmt(str(_current.get("description", "")))
	var lines: PackedStringArray = desc.split("\n")
	var subtitle_text := lines[0].strip_edges() if not lines.is_empty() else ""
	var body_parts: Array = []
	for index in range(1, lines.size()):
		var line := lines[index].strip_edges()
		if not line.is_empty():
			body_parts.append(line)
	if is_instance_valid(subtitle):
		subtitle.text = subtitle_text
	if is_instance_valid(description):
		description.text = "[center]%s[/center]" % "\n".join(body_parts)
	if is_instance_valid(hint):
		hint.text = _advance_legend()

# ── 스탯 변화 노출 ────────────────────────────────────────────
# First result page only. Cash already has a settled receipt on the last
# paragraph. No extra advance, timer, dialogue entry or saved state.
func _show_body_changes(delta: Vector2i) -> void:
	_clear_body_changes()
	if delta == Vector2i.ZERO: return
	_body_change_line = Readout.row(_text_panel, 22)
	_body_change_line.name = "BodyChanges"
	_body_change_line.set_meta("delta", delta)
	_body_change_line.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_body_change_line.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_body_change_line.offset_top = -32
	_body_change_line.offset_bottom = -5
	for key in ["hp", "mind"]:
		var amount := delta.x if key == "hp" else delta.y
		if amount == 0: continue
		Readout.inline_value(_body_change_line, Readout.title(key), "%+d" % amount, Readout.sign_color(amount))


func _clear_body_changes() -> void:
	if is_instance_valid(_body_change_line):
		_text_panel.remove_child(_body_change_line)
		_body_change_line.queue_free()
		_body_change_line = null


# 스탯 표시 정보: 한글/영문 이름
const STAT_INFO = {
	"money":            {"name": "돈", "name_en": "Money"},
	"health":           {"name": "건강", "name_en": "Health"},
	"mental":           {"name": "정신력", "name_en": "Mental"},
	"intelligence":     {"name": "지력", "name_en": "Intelligence"},
	"social_skill":     {"name": "사회성", "name_en": "Social"},
	"investment_skill": {"name": "투자감각", "name_en": "Investing"},
	"luck":             {"name": "운", "name_en": "Luck"},
	"reputation":       {"name": "평판", "name_en": "Reputation"},
	"appearance":       {"name": "외모", "name_en": "Appearance"},
	"addiction_tendency": {"name": "중독도", "name_en": "Addiction"},
	"gambling_tendency": {"name": "도박충동", "name_en": "Gambling Urge"},
	"work_performance": {"name": "업무성과", "name_en": "Performance"},
	"monthly_income":   {"name": "월수입", "name_en": "Monthly Income"},
}
## 스탯 표시 이름 — 현재 언어에 맞게
func _stat_display_name(key: String, ko_name: String) -> String:
	return LocaleManager.ui(
		ko_name, str(STAT_INFO.get(key, {}).get("name_en", key)))

# Explicit public-demo package gate. It uses the real StoryMode lifecycle,
# including a manual-slot roundtrip, authored choice application, result prose,
# _finish_all(), SceneTransition, and the controller return scene.
func _run_story_demo_real_flow_smoke() -> void:
	AudioManager.sfx_enabled = false
	var tree := get_tree()
	var verify_key := "story_demo_real_flow_verify"
	var raw_state: Variant = tree.get_meta(verify_key, {})
	if not raw_state is Dictionary:
		push_error("STORY_DEMO_REAL_FLOW_SMOKE: missing controller state")
		get_tree().quit(1)
		return
	var flow_state: Dictionary = (raw_state as Dictionary).duplicate(true)
	var route_choice := int(flow_state.get("choice", -1))
	if route_choice not in [0, 1]:
		push_error("STORY_DEMO_REAL_FLOW_SMOKE: invalid retained route")
		get_tree().quit(1)
		return
	var transition_guard := 0
	while _story_scene_transition_active and transition_guard < 240:
		await get_tree().process_frame
		transition_guard += 1
	if _story_scene_transition_active:
		push_error("STORY_DEMO_REAL_FLOW_SMOKE: StoryMode setup failed")
		get_tree().quit(1)
		return
	if bool(flow_state.get("manual_restart_resumed", false)) \
			and not bool(flow_state.get("exact_result_phase_verified", false)):
		var expected_fingerprint := str(flow_state.get(
			"resume_state_fingerprint", ""))
		var exact_result_resumed := str(_current.get("id", "")) \
				== "arc_temptation_01" \
			and _pending_after_result \
			and _pending_result_choice_index == route_choice \
			and not expected_fingerprint.is_empty() \
			and STORY_DEMO_CONTROLLER.real_flow_resume_state_fingerprint() \
				== expected_fingerprint
		if not exact_result_resumed:
			push_error(
				"STORY_DEMO_REAL_FLOW_SMOKE: exact result phase was not restored")
			get_tree().quit(1)
			return
		flow_state["exact_result_phase_verified"] = true
		tree.set_meta(verify_key, flow_state)
	if not bool(flow_state.get("manual_save", false)) \
			and not _story_demo_manual_save_roundtrip_smoke():
		push_error("STORY_DEMO_REAL_FLOW_SMOKE: StoryMode setup/manual save failed")
		get_tree().quit(1)
		return
	if not bool(flow_state.get("manual_save", false)):
		flow_state["manual_save"] = true
		tree.set_meta(verify_key, flow_state)
	var guard := 0
	while guard < 960:
		if _transitioning:
			return
		if _story_scene_transition_active:
			await get_tree().process_frame
			guard += 1
			continue
		if _direction_hold_active:
			_direction_hold_active = false
			_direction_hold_remaining = 0.0
		elif _direction_beat_waiting:
			_finish_direction_beat()
		elif _typing:
			_complete_typing()
		elif _showing_choices:
			var event_id := str(_current.get("id", ""))
			var choice_index := _story_demo_real_flow_choice_index(
				event_id, route_choice)
			var choices: Array = _current.get("choices", [])
			if choice_index < 0 or choice_index >= choices.size():
				push_error(
					"STORY_DEMO_REAL_FLOW_SMOKE: invalid choice for %s" % event_id)
				get_tree().quit(1)
				return
			_on_choice(choice_index)
			if _pending_after_result and event_id == "arc_temptation_01" \
					and not bool(flow_state.get(
						"result_checkpoint_saved", false)):
				if not _story_demo_result_cold_restart_checkpoint_smoke(
						event_id, choice_index):
					push_error(
						"STORY_DEMO_REAL_FLOW_SMOKE: result cold checkpoint failed")
					get_tree().quit(1)
					return
				flow_state["result_checkpoint_saved"] = true
				flow_state["manual_restart_pending"] = true
				tree.set_meta(verify_key, flow_state)
				_close_audio_settings()
				_transitioning = true
				_stop_story_choice_countdown()
				SceneTransition.go(STORY_DEMO_RETURN_SCENE)
				return
		else:
			_on_advance()
		if _transitioning:
			return
		await get_tree().process_frame
		guard += 1
	push_error("STORY_DEMO_REAL_FLOW_SMOKE: StoryMode did not finish")
	get_tree().quit(1)


func _story_demo_real_flow_choice_index(
		event_id: String, route_choice: int) -> int:
	match event_id:
		"arc_temptation_01": return route_choice
		"arc_temptation_fallout": return route_choice
		"arc_daeun_01_meet": return route_choice
		"arc_sangchul_01_meet": return route_choice
		"arc_sangchul_01_answer": return route_choice
		"arc_jaehyuk_01_reunion": return route_choice
		STORY_DEMO_CONTROLLER.M6_EVENT_ID:
			return 3 if route_choice == 1 else 0
	return 0


func _story_demo_result_cold_restart_checkpoint_smoke(
		event_id: String, choice_index: int) -> bool:
	if not _pending_after_result \
			or _pending_result_choice_index != choice_index \
			or str(_current.get("id", "")) != event_id:
		return false
	SaveManager.delete_save(STORY_DEMO_MANUAL_SLOT)
	_save_story_to_slot(STORY_DEMO_MANUAL_SLOT)
	if not SaveManager.has_save(STORY_DEMO_MANUAL_SLOT):
		return false
	var session := _story_demo_controller_session_snapshot()
	var completed: Array = session.get("completed_event_ids", [])
	var records: Array = session.get("choices", [])
	var matching_records := 0
	for record_variant in records:
		if record_variant is Dictionary:
			var record: Dictionary = record_variant
			if str(record.get("event_id", "")) == event_id \
					and int(record.get("choice_index", -1)) == choice_index:
				matching_records += 1
	return str(_story_save_notice).contains(str(STORY_DEMO_MANUAL_SLOT)) \
		and int(session.get("story_resume_slot", -1)) \
			== STORY_DEMO_MANUAL_SLOT \
		and completed.count(event_id) == 1 \
		and matching_records == 1 \
		and str(session.get("phase", "")) == "story"


func _story_demo_manual_save_roundtrip_smoke() -> bool:
	SaveManager.delete_save(STORY_DEMO_MANUAL_SLOT)
	var context := build_save_resume_context()
	if context.is_empty() \
			or not context.get("story_demo_controller_session", null) is Dictionary:
		return false
	var expected: Dictionary = (
		context.get("story_demo_controller_session", {}) as Dictionary).duplicate(true)
	var expected_state: Dictionary = expected.get("game_state", {}).duplicate(true)
	expected.erase("game_state")
	if not SaveManager.save_game(STORY_DEMO_MANUAL_SLOT, context):
		return false
	# Establish the exact normalized state that this slot restores. SaveManager
	# deliberately compacts history arrays and GameState normalizes legacy-shaped
	# dictionaries, so the second load must match this first verified load.
	if not SaveManager.load_game(STORY_DEMO_MANUAL_SLOT) \
			or not _restore_story_demo_controller_session(
				SaveManager.peek_loaded_resume_context()):
		SaveManager.clear_loaded_resume_context()
		SaveManager.delete_save(STORY_DEMO_MANUAL_SLOT)
		return false
	var expected_loaded_state: Dictionary = GameState.serialize().duplicate(true)
	SaveManager.clear_loaded_resume_context()
	var mutated: Dictionary = _story_demo_controller_session_snapshot()
	mutated["qa_manual_mutation"] = true
	var mutated_state: Dictionary = expected_loaded_state.duplicate(true)
	mutated_state["money"] = float(mutated_state.get("money", 0.0)) + 12345.0
	GameState.load_from_dict(mutated_state)
	if not _write_story_demo_controller_session(mutated) \
			or not SaveManager.load_game(STORY_DEMO_MANUAL_SLOT):
		SaveManager.delete_save(STORY_DEMO_MANUAL_SLOT)
		return false
	var loaded_context := SaveManager.peek_loaded_resume_context()
	if not _restore_story_demo_controller_session(loaded_context):
		SaveManager.clear_loaded_resume_context()
		SaveManager.delete_save(STORY_DEMO_MANUAL_SLOT)
		return false
	var actual := _story_demo_controller_session_snapshot()
	var actual_state: Dictionary = actual.get("game_state", {}).duplicate(true)
	actual.erase("game_state")
	var controller_matches := JSON.stringify(actual, "", true) \
			== JSON.stringify(expected, "", true)
	var slot_state_matches := JSON.stringify(actual_state, "", true) \
			== JSON.stringify(expected_loaded_state, "", true)
	var live_state_matches := JSON.stringify(actual_state, "", true) \
			== JSON.stringify(GameState.serialize(), "", true)
	var passed := controller_matches and slot_state_matches \
			and live_state_matches and not actual.has("qa_manual_mutation") \
			and not expected_state.is_empty()
	if not passed:
		push_error(("STORY_DEMO_REAL_FLOW_SMOKE: manual roundtrip mismatch " \
			+ "controller=%s slot_state=%s live_state=%s mutation=%s expected_empty=%s") % [
			controller_matches, slot_state_matches, live_state_matches,
			actual.has("qa_manual_mutation"), expected_state.is_empty()])
	SaveManager.clear_loaded_resume_context()
	SaveManager.delete_save(STORY_DEMO_MANUAL_SLOT)
	GameState.story_return_scene = STORY_DEMO_RETURN_SCENE
	GameState.story_replay_mode = false
	return passed


func _argument_value(args: PackedStringArray, prefix: String) -> String:
	for arg in args:
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return ""


# ── 종료 ──────────────────────────────────────────────────────
func _finish_all(dropped_casino_root: bool = false):
	if _transitioning:
		return
	var ret = GameState.story_return_scene
	if ret == "":
		ret = "res://scenes/MainGame.tscn"
	if not _read_only_replay and FULL_STORY_FLOW.owns_session() \
			and ret == "res://scenes/MainGame.tscn" \
			and not _story_has_pending_fatal_state():
		if not _queue.is_empty() or _pending_after_result \
				or _pending_result_choice_index >= 0 \
				or not (FULL_STORY_FLOW.close_chain() or (dropped_casino_root and FULL_STORY_FLOW.ready_to_advance())):
			push_error("Full story preview could not close its complete chain")
			return
	_transitioning = true
	_stop_story_choice_countdown()
	EventManager.current_event = {}
	_reset_scene_direction()
	if _read_only_replay:
		BGMPlayer.enter_ambient_bed(0.75)
		BGMPlayer.clear_ambience()
		BGMPlayer.end_gallery_replay()
	else:
		BGMPlayer.continue_story_score(0.75)
		BGMPlayer.update_idle_ambience()
	# MainGame 복귀만 주간 재시작을 막는다. 메인 메뉴 회상은 런 상태를 건드리지 않는다.
	GameState.returning_from_story = not _read_only_replay
	# 복귀 대상 (기본: MainGame)
	GameState.story_return_scene = ""
	GameState.story_replay_mode = false
	# The same instance-level static surface boundary as MainGame: assertions
	# exercise the real closure above without replacing the QA scene itself.
	if bool(get_meta("_screenshot_qa_static_surface", false)):
		return
	var ward_exit := str(_current.get("id", "")) == "arc_father_passing_hospital_room" and not _read_only_replay
	if _is_chapter_card:
		SceneTransition.cover_card_exit()
	SceneTransition.go(ret, true, 2.0 if ward_exit and not _living_reduced_motion() else -1.0)

# 트리에 붙지 않은 채 해제된 화면(검사 하네스)은 미리 만든 소품 컷을 직접 정리한다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_object_insert) and _object_insert.get_parent() == null:
		_object_insert.free()


func _exit_tree() -> void:
	if str(_current.get("id", "")) == PROLOGUE_DAD:
		AudioManager.stop_sound("handset_tv")
	_stop_story_choice_countdown()
	if str(_current.get("id", "")) == HYUNSU_CONNECTED_CALL:
		AudioManager.stop_sound("keyboard_phone")
	GameState.story_replay_mode = false
	if _read_only_replay:
		BGMPlayer.clear_ambience()
	BGMPlayer.end_gallery_replay()
	BGMPlayer.restore_ambience()
	SceneTransition.set_playtest_marker_context(
		SceneTransition.PLAYTEST_MARKER_CONTEXT_DEFAULT)

func _fmt(s: String) -> String:
	if _read_only_replay and _first_bill_replay_event_active():
		var frozen_first_bill := DEMO_CORE_LOOP_V2 \
			.validated_first_bill_replay_snapshot(_first_bill_replay_snapshot)
		# Preparation accepts only a complete snapshot. This guard also keeps direct
		# fixture/corruption calls from falling through to DemoCore's live formatter.
		return s if frozen_first_bill.is_empty() else \
			DEMO_CORE_LOOP_V2.format_first_bill_story_text(
				s, frozen_first_bill)
	if _read_only_replay:
		# Ordinary gallery closure currently owns exactly one dynamic token. Keep
		# unknown future tokens unresolved so they cannot silently read a live run;
		# the gallery audit rejects any such authored expansion.
		return LocaleManager.format_story_player_name(s, str(
			_gallery_replay_snapshot.get("player_name", "")))
	return DEMO_CORE_LOOP_V2.format_first_bill_story_text(s)

## UI 문자열 번역 헬퍼
func _tr(ko: String, en: String) -> String:
	return LocaleManager.ui(ko, en)
