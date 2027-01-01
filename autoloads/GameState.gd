extends Node
const JIYEON_SPEECH := preload("res://systems/JiyeonSpeech.gd")

const PORTFOLIO_MATH := preload("res://systems/BranchBeats.gd")

signal stats_changed()
signal money_changed(new_amount: float)
signal turn_advanced(new_turn: int)
signal game_over(ending_id: String)
signal log_added(entry: Dictionary)
signal run_started()
signal stat_threshold_crossed(stat_name: String, threshold: int)
signal tendency_awakened(kind: String)
signal clue_added(clue_id: String)
signal thought_completed(thought_id: String)
signal weekly_commitment_finalized(commitment: Dictionary)
# Codex 테마색 구독용 — norm(-1~+1) 부드러운 보간, stage(-2~+2) 이산 효과
signal moral_tint_changed(norm: float, stage: int)

const INITIAL_SETTLEMENT_SUBSIDY := 300_000.0
const STAT_THRESHOLDS: Array = [30, 50, 70]
const VISITS := preload("res://systems/StoryVisits.gd")
const MONTH_CASH_RECALL := preload("res://systems/MonthCashRecall.gd")
const PHONE_SYSTEM := preload("res://systems/PhoneSystem.gd")
const R3_PROPERTY := preload("res://systems/R3PropertySettlement.gd")
const CAPITAL_CREDIT := preload("res://systems/CapitalLadderCredit.gd")
const CHAPTER5_CAUSAL_ROUTE := preload("res://systems/Chapter5CausalRoute.gd")
const CHAPTER5_FINALE_ROUTE := preload("res://systems/Chapter5FinaleRoute.gd")
var unlocked_stat_thresholds: Dictionary = {}

const DEMO_FEATURE := "gangnam_demo"
const DEMO_TEST_ARG := "--demo-build"
const DEMO_TURN_LIMIT: int = 24   # 6개월 × 4주
const RUN_TURN_LIMIT: int = 240   # 5년 × 12개월 × 4주
# Durable origin marker for runs created after the Seoul Cycle enrollment
# boundary. Old saves omit this key and must never be inferred as fresh merely
# because their Month-One plan happens to be empty.
const CORE_LOOP_V2_ELIGIBLE_RUN_GENERATION := "seoul_cycle_eligible_v1"
# Save migration only: no current event may author this ambiguous legacy alias.
const LEGACY_FATHER_REASON_FLAG := "father_mentally_updated"

func is_demo_build() -> bool:
	# Export preset feature가 정본이다. 명시적 인자는 에디터/CI 게이트에서만 사용한다.
	if preload("res://systems/BuildFlavor.gd").is_year_one_demo():
		return false
	return OS.has_feature(DEMO_FEATURE) or OS.get_cmdline_user_args().has(DEMO_TEST_ARG)

func has_reached_demo_limit() -> bool:
	return is_demo_build() and turn > DEMO_TURN_LIMIT

var player_name = "김민준"
var player_background = "지방_상경"  # legacy — 신규 런은 player_route 사용
var player_route = "none"  # none | 직장형 | 투자형 | 창업형
var age = 33
var year = 2026
var month = 1
var week_of_month: int = 1
var turn = 1
var is_game_over = false

const HOUSING_DATA = {
	# 주거 = '삶의 질' 단계 (스트레스/건강에 영향). 강남 입성과는 별개.
	# 진짜 목표는 자산 30억 달성 → 강남 아파트 매매 엔딩.
	# 임차보증금은 계약에 묶인 자산이다. 이사할 때 이전 보증금과의 차액만 낸다.
	"gosiwon":   {"name": "고시원",     "emoji": "🏚", "expense": 650_000.0,   "deposit": 0.0,          "next": "oneroom",   "req_cash": 0.0},
	"oneroom":   {"name": "원룸",       "emoji": "🏠", "expense": 1_100_000.0, "deposit": 5_000_000.0,  "next": "villa",     "req_cash": 8_000_000.0},
	"villa":     {"name": "빌라 전세",  "emoji": "🏡", "expense": 900_000.0,   "deposit": 30_000_000.0, "next": "apartment", "req_cash": 40_000_000.0},
	"apartment": {"name": "아파트 전세","emoji": "🏢", "expense": 1_300_000.0, "deposit": 100_000_000.0,"next": "",          "req_cash": 130_000_000.0},
}

# 다은과의 실제 결혼 뒤 집은 경제 주거 사다리와 별개의 표현 사실이다.
# 아래 ID는 배경/생활음만 고르며 월세·보증금·소유권은 계속 housing이 소유한다.
const DAEUN_SHARED_HOME_BACKGROUND_ID := "daeun_newlywed_home"
const DAEUN_SHARED_HOME_AMBIENCE_HOUSING_ID := "oneroom"
const JIYEON_SHARED_HOME_BACKGROUND_ID := "jiyeon_newlywed_home"
const JIYEON_SHARED_HOME_AMBIENCE_HOUSING_ID := "apartment"

var housing: String = "gosiwon"

# ── 난이도 모드 ───────────────────────────────────────────────────
# 본편 밸런스(현실)는 불변 — 드라마/지옥고는 시작값과 월간 압박 계수만 다르다.
# 진입 장벽은 모드로 풀고, 의도된 긴장(현실)은 그대로 둔다.
const DIFFICULTY_DATA := {
	"드라마": {
		"name": "드라마 모드", "icon": "🎬", "stars": "★★☆☆☆",
		"tagline": "이야기가 먼저다",
		"desc": "시작 자금 200만 / 월간 압박 완화 / 베팅 성공률 +4%p. 드라마를 보러 온 사람을 위해.",
		"start_money": 2_000_000.0,
		"pressure_health": -1, "pressure_mental": -2,
		"opp_bonus": 0.04,
	},
	"현실": {
		"name": "현실 모드", "icon": "🌆", "stars": "★★★★☆",
		"tagline": "의도된 서울",
		"desc": "기본 밸런스. 통장 50만원, 5년, 30억. 개발자가 의도한 긴장 그대로.",
		"start_money": 500_000.0,
		"pressure_health": -2, "pressure_mental": -3,
		"opp_bonus": 0.0,
	},
	"지옥고": {
		"name": "지옥고 모드", "icon": "🔥", "stars": "★★★★★",
		"tagline": "서울은 원래 이렇다",
		"desc": "시작 자금 30만 / 월간 압박 강화 / 베팅 성공률 -4%p. 지옥고에서 강남까지.",
		"start_money": 300_000.0,
		"pressure_health": -3, "pressure_mental": -4,
		"opp_bonus": -0.04,
	},
}
const DIFFICULTY_TEXT_EN := {
	"드라마": {
		"name": "Drama Mode",
		"tagline": "Story first",
		"desc": "Start with KRW 2M / lighter monthly pressure / betting odds +4pp. For players here for the drama.",
	},
	"현실": {
		"name": "Reality Mode",
		"tagline": "Seoul as intended",
		"desc": "Default balance. KRW 500K, 5 years, KRW 3B. The intended tension.",
	},
	"지옥고": {
		"name": "Hell Room Mode",
		"tagline": "Seoul is like this",
		"desc": "Start with KRW 300K / harsher monthly pressure / betting odds -4pp. From a basement room to Gangnam.",
	},
}
var difficulty: String = "현실"

func get_difficulty_data() -> Dictionary:
	var data: Dictionary = DIFFICULTY_DATA.get(difficulty, DIFFICULTY_DATA["현실"]).duplicate(true)
	if LocaleManager.is_english() and DIFFICULTY_TEXT_EN.has(difficulty):
		for key in DIFFICULTY_TEXT_EN[difficulty]:
			data[key] = DIFFICULTY_TEXT_EN[difficulty][key]
	return data

# ── 대출 — 빚으로 판을 키운다 ─────────────────────────────────────
# 빚은 순자산(get_total_asset_value)에서 차감되고, 파산 판정도 순자산 기준.
# 빌린 돈을 베팅에 넣을 수 있지만, 날리면 순자산이 -1억(파산 라인)에 다가간다.
# 한도와 금리는 신용등급(get_credit_grade)이 결정한다. 금리는 변동금리 —
# 등급이 떨어지면(실직·자산 손실·과다 부채) 보유 중인 빚의 이자도 같이 오른다.
const LOAN_PRODUCTS := {
	"bank":   {"name": "1금융 신용대출", "name_en": "Prime bank credit loan", "emoji": "🏦"},
	"second": {"name": "제2금융 대출",   "name_en": "Secondary lender loan",  "emoji": "💳"},
	# ORDER-835 E5: only through borrow_mortgage (buying Gangnam with a loan).
	"mortgage": {"name": "주택담보대출", "name_en": "Mortgage", "emoji": "🏠"},
	"sangchul_bridge": {"name": "", "name_en": "", "emoji": "🏦"},
}
var loans: Dictionary = {"bank": 0.0, "second": 0.0}

var money = 1_000_000.0
var monthly_income = 0.0
var fixed_expense = 650_000.0
var health = 70
var mental = 70
var intelligence = 50
var social_skill = 40
var appearance = 50
var investment_skill = 12
var luck = 45

var action_points = 2
var max_action_points = 2
# AP 축 시스템 (돈 vs 사람) — docs/AP_REDESIGN.md Phase 1
var grind_streak_weeks: int = 0   # 연속 그라인드-only 주
var money_weeks_total: int = 0    # 통계: 돈축을 쓴 주
var human_weeks_total: int = 0    # 통계: 사람축을 챙긴 주
# 두 기존 합계는 한 주에 함께 오를 수 있다. 아래 원장은 도입 이후의 주만
# 네 갈래로 한 번씩 분류해, 이전 세이브의 겹침이나 공백을 추정하지 않는다.
var money_only_weeks_total: int = 0
var human_only_weeks_total: int = 0
var both_axes_weeks_total: int = 0
var unmarked_weeks_total: int = 0
var classified_weeks_total: int = 0
var loop_tint_spent: float = 0.0  # 루프 드립으로 깎은 tint 누적 (상한 -20)
# ── 몽타주 시간 압축 (docs/AP_REDESIGN.md Phase B) ──
# week_routine: 루틴 슬롯 2개 — "study"/"study_invest"/"rest"/"save"/"network".
# 몽타주가 이 배분대로 주를 흘려보낸다.
var week_routine: Array = []
# 이 달의 축 배분 — 월말 몽타주 요약("돈에 N주, 사람에게 M주")용. 월말마다 last_*로 넘긴다.
var month_money_weeks: int = 0
var month_human_weeks: int = 0
var last_month_money_weeks: int = 0
var last_month_human_weeks: int = 0
var tutorial_step = 3

var route_orthodox: int = 0
var route_unorthodox: int = 0
var month_focus: String = ""
# ── MORAL_TINT — 색으로 보는 자기 파괴 (docs/MORAL_TINT.md) ──
# −100(새까망/돈) ↔ 0(회색/시작) ↔ +100(새하양/인간). 플레이어에겐 숫자 미노출, 색으로만.
var moral_tint: float = 0.0
var moral_band_last: int = 0   # 직전 밴드(−2~+2). 전이 비네트 트리거용
var pending_tint_vignette: Dictionary = {}  # transient: {"from":int,"to":int} — UI가 표시 후 비움
var pending_scar_vignette: String = ""     # transient: "crossed_line"|"chose_money_over_father" — 첫 설정 시 한 번만
var housing_months: Dictionary = {}

# ── AP 행동 축 — 돈을 좇는 주간 vs 사람/회복에 남긴 주간 ─────────────
# 플레이어에게 도덕 점수를 보여주지 않고, 반복 루프가 어떤 삶의 모양으로 굳는지만 기록한다.
var action_axis_this_week: Dictionary = {"money": 0, "human": 0}
# 서울 지도 M1 — 이번 주 실제로 시간을 쓴 장소와 최근 동선. 수치 평가는 노출하지 않는다.
var action_places_this_week: Dictionary = {}
var action_records_this_week: Array = []
var recent_action_places: Array = []
# 사건 에코용 최근 2주 스냅샷. UI에는 수치로 노출하지 않고 EventManager가
# "내가 보낸 시간이 다음 사건을 불렀다"는 인과를 만드는 데만 쓴다.
var recent_action_weeks: Array = []
# 직접 결정 주간은 AP를 두 번 찍는 메뉴가 아니라 세 길 중 하나를 택하는 약속이다.
# pending은 취소 가능한 하위 화면에서 실제 행동이 확정될 때까지 기다리고,
# weekly_commitments는 다음 Echo가 선택과 포기한 길을 정확히 회수하는 저장 원장이다.
var pending_weekly_commitment: Dictionary = {}
var weekly_commitments: Array = []
# 범용 결정에서 지나친 길은 다음에 같은 길을 택할 때까지 남는다.
# localized prose가 아닌 action/person/turn/count와 당시 시장가격만 저장한다.
var forgone_path_debts: Dictionary = {}
# Core Loop V2는 8주 사람 GO 전까지 명시적 테스트 런에서만 사용한다.
# 한 사전 안에 일정·놓친 길·관계 단계를 묶어 기존 저장과 역호환한다.
var core_loop_v2_state: Dictionary = {}
# M49-M55의 선택·배우·문서 순서만 소유한다. 경제·AP·엔딩 상태와 분리해
# 손상되거나 구버전인 원장이 다른 플레이 표면을 오염시키지 않게 한다.
var chapter5_causal_state: Dictionary = CHAPTER5_CAUSAL_ROUTE.default_state()
# M56-M60의 안전 결말은 앞선 투자 문서 선택, 아버지의 확인 가능한 상태,
# 마지막 아홉 결정을 한 원장에 묶는다. 돈·AP·실제 엔딩 판정은 소유하지 않는다.
var r3_property_settlement: Dictionary = {}
var chapter5_finale_state: Dictionary = CHAPTER5_FINALE_ROUTE.default_state()
# 휴대폰은 기종이나 앱 상태를 저장하지 않는다. 이 사전은 폐기된 기종 구매를
# schema 3에서 한 번 정산했다는 이관 원장만 소유한다.
var phone_state: Dictionary = {}
# 인물별 연락 기록 — 리캡 카드의 "잔인한 통계"용 원장 (person_id → 횟수 / 마지막 턴)
var contact_counts: Dictionary = {}
var last_contact_turn: Dictionary = {}
# 현재 런에서 실제로 본 장면을 연차별로 기록한다. 영구 갤러리의 seen_scenes와
# 분리해야 이전 런의 기억이 이번 런 연말 후보에 섞이지 않는다.
var run_seen_scenes_by_year: Dictionary = {}
# 플레이어가 각 연말에 직접 남긴 한 장면. key는 year_scene_1..5, value는 event id.
var year_scenes: Dictionary = {}

func chapter5_causal_is_owned_event(event_id: String) -> bool:
	return CHAPTER5_CAUSAL_ROUTE.is_owned_event(event_id)

func _chapter5_causal_daeun_path_live() -> bool:
	return bool(flags.get("arc_daeun_met", false)) \
		and (bool(flags.get("daeun_chose_her", false)) \
		or bool(flags.get("daeun_together_path", false)) \
		or bool(flags.get("daeun_close_bond", false)) \
		or bool(flags.get("daeun_romance_started", false)) \
		or bool(flags.get("daeun_married", false)) \
		or bool(flags.get("daeun_final_together", false))) \
		and not VISITS.daeun_ended()

func chapter5_causal_guarantee_relocation_reserved() -> bool:
	# The expanded W209-W212 sequence replaces the singular old guarantee
	# mirror. Reserve it only while that old decision is genuinely unresolved.
	# If the property vertical never starts, MainGame releases the old scene at
	# W209 so an investment/Daeun run never loses Jaehyuk's canonical decision.
	return player_route == CHAPTER5_CAUSAL_ROUTE.ENTRY_PLAYER_ROUTE \
		and bool(flags.get("route_invest", false)) \
		and _chapter5_causal_daeun_path_live() \
		and bool(flags.get("arc_jaehyuk_reunion_seen", false)) \
		and bool(flags.get("arc_jaehyuk_aftermath_seen", false)) \
		and not bool(flags.get("arc_jaehyuk_mirror_seen", false)) \
		and not bool(flags.get("refused_jaehyuk_guarantee", false)) \
		and not bool(flags.get("vouched_jaehyuk_guarantee", false)) \
		and not bool(flags.get("blocked_jaehyuk_guarantee", false)) \
		and not bool(flags.get("jaehyuk_final_break", false))

func _chapter5_causal_entry_participants_ready() -> bool:
	# This vertical uses actual prior relationships. A direct week jump, legacy
	# gap, or a run that let Daeun go/cut Sangchul off must not fabricate four
	# people around a property contract merely because the calendar says W195.
	return bool(flags.get("arc_sangchul_met_seen", false)) \
		and not VISITS.any_flag(VISITS.SANGCHUL_CLOSED) \
		and _chapter5_causal_daeun_path_live() \
		and bool(flags.get("arc_minseo_02_seen", false)) \
		and chapter5_causal_guarantee_relocation_reserved()

func chapter5_causal_product_path_available() -> bool:
	return CHAPTER5_CAUSAL_ROUTE.product_path_available(
		chapter5_causal_state,
		player_route,
		bool(flags.get("route_invest", false)),
		_chapter5_causal_entry_participants_ready(),
		float(get_total_asset_value()))

func prepare_chapter5_causal_route_entry() -> bool:
	var result := CHAPTER5_CAUSAL_ROUTE.lock_entry(
		chapter5_causal_state,
		int(turn),
		player_route,
		bool(flags.get("route_invest", false)),
		_chapter5_causal_entry_participants_ready(),
		float(get_total_asset_value()))
	if not bool(result.get("ok", false)):
		return false
	chapter5_causal_state = (
		result.get("state", chapter5_causal_state) as Dictionary).duplicate(true)
	return true

func chapter5_causal_entry_snapshot() -> Dictionary:
	return CHAPTER5_CAUSAL_ROUTE.entry_snapshot(chapter5_causal_state)

func chapter5_causal_next_event_for_turn(at_turn: int = -1) -> String:
	if not chapter5_causal_product_path_available():
		return ""
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	return CHAPTER5_CAUSAL_ROUTE.next_event_for_turn(
		chapter5_causal_state, query_turn)

func chapter5_causal_ingress_available(event_id: String) -> bool:
	if not chapter5_causal_product_path_available():
		return false
	return CHAPTER5_CAUSAL_ROUTE.ingress_available(
		chapter5_causal_state, event_id, turn)

# A receipt remains valid after the player's abilities change on a later week.
func _chapter5_action_blocked(event_id: String, index: int) -> bool:
	if chapter5_causal_selected_choice(event_id) >= 0 or not _full_story_run():
		return false
	var choices: Array = DataRegistry.find_event(event_id).get("choices", [])
	return index >= 0 and index < choices.size() and story_choice_condition_blocked(choices[index])


func chapter5_causal_choice_available(
		event_id: String, choice_index: int) -> bool:
	if not chapter5_causal_product_path_available() or _chapter5_action_blocked(event_id, choice_index):
		return false
	return CHAPTER5_CAUSAL_ROUTE.choice_commit_available(
		chapter5_causal_state, event_id, choice_index, turn)

func record_chapter5_causal_choice(
		event_id: String, choice_index: int) -> Dictionary:
	if not chapter5_causal_product_path_available():
		return {
			"ok": false,
			"error": "product_path_unavailable",
			"idempotent": false,
			"state": chapter5_causal_state.duplicate(true),
		}
	if _chapter5_action_blocked(event_id, choice_index):
		return {"ok": false, "error": "choice_condition_unmet", "idempotent": false,
			"state": chapter5_causal_state.duplicate(true)}
	# Keep entry lock + authored receipt one atomic callback. MainGame normally
	# binds the entry before display, but direct QA/mod calls may arrive here
	# first; a bad event/index must not leave even a route identity behind.
	var candidate_state := chapter5_causal_state.duplicate(true)
	if not CHAPTER5_CAUSAL_ROUTE.entry_locked(candidate_state):
		var lock_result := CHAPTER5_CAUSAL_ROUTE.lock_entry(
			candidate_state,
			int(turn),
			player_route,
			bool(flags.get("route_invest", false)),
			_chapter5_causal_entry_participants_ready(),
			float(get_total_asset_value()))
		if not bool(lock_result.get("ok", false)):
			return {
				"ok": false,
				"error": "entry_lock_failed",
				"idempotent": false,
				"state": chapter5_causal_state.duplicate(true),
			}
		candidate_state = (
			lock_result.get("state", candidate_state) as Dictionary).duplicate(true)
	var result := CHAPTER5_CAUSAL_ROUTE.commit_choice(
		candidate_state, event_id, choice_index, turn)
	if bool(result.get("ok", false)):
		chapter5_causal_state = (
			result.get("state", chapter5_causal_state) as Dictionary).duplicate(true)
	return result

func close_chapter5_causal_route(reason: String) -> Dictionary:
	var result := CHAPTER5_CAUSAL_ROUTE.close_route(
		chapter5_causal_state, reason)
	if bool(result.get("ok", false)):
		chapter5_causal_state = (
			result.get("state", chapter5_causal_state) as Dictionary).duplicate(true)
	return result

func chapter5_causal_receipt_matches(
		event_id: String, choice_index: int, at_turn: int = -1) -> bool:
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	return CHAPTER5_CAUSAL_ROUTE.receipt_matches(
		chapter5_causal_state, event_id, choice_index, query_turn)

func chapter5_causal_selected_choice(event_id: String) -> int:
	return CHAPTER5_CAUSAL_ROUTE.selected_choice(
		chapter5_causal_state, event_id)

func chapter5_causal_receipt_snapshot(event_id: String) -> Dictionary:
	return CHAPTER5_CAUSAL_ROUTE.receipt_snapshot(
		chapter5_causal_state, event_id)

func chapter5_causal_choice_count(event_id: String) -> int:
	return CHAPTER5_CAUSAL_ROUTE.choice_count_for_event(event_id)

func chapter5_causal_event_sequence(event_id: String) -> int:
	return CHAPTER5_CAUSAL_ROUTE.event_sequence(event_id)

func chapter5_causal_week_completed(at_turn: int = -1) -> bool:
	if not chapter5_causal_product_path_available():
		return false
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	return CHAPTER5_CAUSAL_ROUTE.week_completed(
		chapter5_causal_state, query_turn)

func _chapter5_finale_source_choices() -> Dictionary:
	return {
		"m55_decision": chapter5_causal_selected_choice(
			"arc_y5_three_in_room_decision"),
		"w212_guarantee": chapter5_causal_selected_choice(
			"arc_y5_jaehyuk_guarantee_decision_reference"),
		"w215_final_door": chapter5_causal_selected_choice(
			"arc_sangchul_final_door"),
	}

func _chapter5_general_integral_value(raw_value: Variant) -> int:
	if typeof(raw_value) == TYPE_INT:
		return int(raw_value)
	if typeof(raw_value) == TYPE_FLOAT:
		var number := float(raw_value)
		if is_finite(number) and number == floor(number):
			return int(number)
	return -1

func _chapter5_general_exact_source_choice(
		event_id: String, flag_prefix: String, choice_count: int,
		min_turn: int, max_turn: int) -> int:
	if event_id.is_empty() or flag_prefix.is_empty() or choice_count < 1:
		return -1
	var selected_flags: Array[int] = []
	for choice_index in range(choice_count):
		var flag_id := "%s%d" % [flag_prefix, choice_index]
		if not flags.has(flag_id):
			continue
		var raw_flag: Variant = flags[flag_id]
		if not raw_flag is bool:
			return -1
		if bool(raw_flag):
			selected_flags.append(choice_index)
	if selected_flags.size() != 1:
		return -1
	var selected_choice: int = selected_flags[0]
	var matching_receipts := 0
	for raw_entry in event_log:
		if not raw_entry is Dictionary:
			continue
		var entry: Dictionary = raw_entry
		if str(entry.get("event_id", "")) != event_id:
			continue
		matching_receipts += 1
		var logged_choice := _chapter5_general_integral_value(
			entry.get("choice_index", null))
		var logged_turn := _chapter5_general_integral_value(
			entry.get("turn", null))
		if logged_choice != selected_choice \
				or logged_turn < min_turn or logged_turn > max_turn:
			return -1
	return selected_choice if matching_receipts == 1 else -1

func _chapter5_general_source_absent(
		event_id: String, flag_prefix: String, choice_count: int) -> bool:
	if flags.has("%s_seen" % event_id):
		return false
	for choice_index in range(choice_count):
		var flag_id := "%s%d" % [flag_prefix, choice_index]
		if flags.has(flag_id):
			return false
	for raw_entry in event_log:
		if raw_entry is Dictionary \
				and str((raw_entry as Dictionary).get("event_id", "")) == event_id:
			return false
	return true


func _chapter5_general_event_absent(event_id: String) -> bool:
	for raw_entry in event_log:
		if raw_entry is Dictionary \
				and str((raw_entry as Dictionary).get("event_id", "")) == event_id:
			return false
	return true

func _chapter5_general_finale_source_choices() -> Dictionary:
	var sources := {
		"m51_minseo_arrival": _chapter5_general_exact_source_choice(
			"arc_minseo_03_arrival", "chapter5_general_minseo_arrival_", 2,
			200, 219),
		"w211_name_boundary": _chapter5_general_exact_source_choice(
			"arc_y5_general_name_boundary_exact",
			"chapter5_general_name_boundary_", 2, 211, 211),
		"w220_debt_memory_reconnect": _chapter5_general_exact_source_choice(
			"arc_y5_general_debt_memory_reconnect",
			"chapter5_general_debt_memory_reconnect_", 2, 220, 220),
	}
	for source_choice in sources.values():
		if int(source_choice) < 0:
			return {}
	return sources


func _chapter5_finale_exact_true_flag(flag_id: String) -> bool:
	if not flags.has(flag_id):
		return false
	var raw_flag: Variant = flags[flag_id]
	return raw_flag is bool and bool(raw_flag)


func _chapter5_general_route_profile_allowed() -> bool:
	# A general ledger may coexist with a coherent investment identity when the
	# property vertical never locked. Career/startup, hybrid/unknown identities,
	# and malformed route flags must fall back instead of borrowing its cast.
	for flag_id in ["route_career", "route_invest", "route_startup"]:
		if not flags.has(flag_id):
			continue
		var raw_flag: Variant = flags[flag_id]
		if not raw_flag is bool:
			return false
		if flag_id != "route_invest" and bool(raw_flag):
			return false
	var invest_route := _chapter5_finale_exact_true_flag("route_invest")
	if player_route == "none":
		return tendency_realized.is_empty() and not invest_route
	if player_route == "투자형":
		return tendency_realized in ["", "invest"] and invest_route
	return false


func chapter5_general_finale_w211_available(at_turn: int = -1) -> bool:
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	if query_turn != 211 or not chapter5_causal_entry_snapshot().is_empty() \
			or not chapter5_finale_entry_snapshot().is_empty() \
			or not _chapter5_general_route_profile_allowed():
		return false
	var canonical_finale_state := CHAPTER5_FINALE_ROUTE.state_from_save(
		chapter5_finale_state, true, query_turn)
	if canonical_finale_state != CHAPTER5_FINALE_ROUTE.default_state():
		return false
	if str(_chapter5_finale_father_snapshot().get("life", "")) != "passed":
		return false
	var current_assets := float(get_total_asset_value())
	if not is_finite(current_assets) or current_assets < 2_500_000_000.0:
		return false
	# The bridge is earned only by an exact M51 receipt already present by W211.
	# A future-dated or conflicting source must not manufacture this slot.
	if _chapter5_general_exact_source_choice(
			"arc_minseo_03_arrival", "chapter5_general_minseo_arrival_", 2,
			200, query_turn) < 0:
		return false
	# Old general-finale roots and either of the later replacement sources make
	# this a stale save. Fail closed instead of replaying a new history over it.
	for source_spec in [
		[
			"arc_y5_general_name_boundary_exact",
			"chapter5_general_name_boundary_", 2,
		],
		[
			"arc_y5_general_debt_memory_reconnect",
			"chapter5_general_debt_memory_reconnect_", 2,
		],
		[
			"arc_y5_general_last_page_instruction",
			"chapter5_general_last_page_instruction_", 2,
		],
		["arc_father_legacy", "chapter5_general_father_legacy_", 3],
		["arc_pre_ending_summit", "chapter5_general_summit_", 2],
		["arc_endgame_sixmonths", "", 0],
	]:
		if not _chapter5_general_source_absent(
				str(source_spec[0]), str(source_spec[1]), int(source_spec[2])):
			return false
	return true


func chapter5_general_finale_w220_available(at_turn: int = -1) -> bool:
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	if query_turn != 220 or not chapter5_causal_entry_snapshot().is_empty() \
			or not chapter5_finale_entry_snapshot().is_empty() \
			or not _chapter5_general_route_profile_allowed():
		return false
	var canonical_finale_state := CHAPTER5_FINALE_ROUTE.state_from_save(
		chapter5_finale_state, true, query_turn)
	if canonical_finale_state != CHAPTER5_FINALE_ROUTE.default_state():
		return false
	if str(_chapter5_finale_father_snapshot().get("life", "")) != "passed":
		return false
	if _chapter5_general_exact_source_choice(
			"arc_minseo_03_arrival", "chapter5_general_minseo_arrival_", 2,
			200, 219) < 0:
		return false
	if _chapter5_general_exact_source_choice(
			"arc_y5_general_name_boundary_exact",
			"chapter5_general_name_boundary_", 2, 211, 211) < 0:
		return false
	if not _chapter5_general_source_absent(
			"arc_y5_general_last_page_instruction",
			"chapter5_general_last_page_instruction_", 2):
		return false
	# If the generic six-month stop already surfaced, the exact W220 replacement
	# may not appear later in the same run. Check both its common seen flag and its
	# event log through the fail-closed absence helper.
	if not _chapter5_general_source_absent(
			"arc_endgame_sixmonths", "", 0):
		return false
	return _chapter5_general_source_absent(
		"arc_y5_general_debt_memory_reconnect",
		"chapter5_general_debt_memory_reconnect_", 2)

func _chapter5_finale_father_snapshot() -> Dictionary:
	var father_passed := _chapter5_finale_exact_true_flag("father_passed") \
		or _chapter5_finale_exact_true_flag("arc_father_passing_seen") \
		or get_cast_stage("father") == "passed"
	var contact_receipts := {
		"present": _chapter5_finale_exact_true_flag(
			"father_crisis_contact_present"),
		"called": _chapter5_finale_exact_true_flag(
			"father_crisis_contact_called"),
		"missed": _chapter5_finale_exact_true_flag(
			"father_crisis_contact_missed"),
	}
	var contact_mode := "records_only"
	var contact_matches: Array[String] = []
	for mode in ["present", "called", "missed"]:
		if bool(contact_receipts[mode]):
			contact_matches.append(mode)
	if contact_matches.size() == 1:
		contact_mode = contact_matches[0]
	return {
		"life": "passed" if father_passed else "alive",
		"contact_mode": contact_mode,
	}

## The W235 tender and W240 signature replace the nontransaction receipt.
## The ordered payment pair is published together with its authored outcomes.
const FOUNDER_CONTRACT := preload("res://systems/FounderContract.gd")
const CAREER_AFTERWORD := preload("res://systems/CareerAfterword.gd")
const CAREER_CONTRACT := preload("res://systems/CareerContract.gd")
var career_contract_receipts: Dictionary = {}

const R3_STORY = preload("res://content/meta/r3_story.json")
const R3_DECLINE := "r3_story_declined_event"
const R3_READS := "r3_story_receipts"
const R3_CONSUMED := "r3_story_ending_consumed"

func _r3_story_event(event_id: String) -> bool:
	var ids: Dictionary = R3_STORY.data
	return event_id in ids.deposit.values() or event_id in ids.signature.values() \
		or event_id in ids.father.values() or event_id in [ids.forfeited, ids.guarantee] \
		or (event_id in [ids.outbound, CHAPTER5_FINALE_ROUTE.JIYEON_OUTBOUND] and _r3_paid_story())

func _r3_pair_released(filing: String) -> bool:
	var ids: Dictionary = R3_STORY.data
	if not ids.deposit.has(filing):
		return false
	for id in [ids.deposit[filing], ids.signature[filing], ids.forfeited, ids.guarantee, ids.father.alive, ids.father.passed]:
		var row: Dictionary = DataRegistry.find_event(id)
		if row.is_empty() or "author_only" in row.get("tags", []) or row.get("r3_terms_version") != 1:
			return false
	return not DataRegistry.find_event(ids.outbound).is_empty()

func _r3_paid_story() -> bool:
	return r3_property_settlement.get("status", "") in ["deposit_paid", "registered", "forfeited"]

func _r3_final_event(week: int, original: String) -> String:
	var ids: Dictionary = R3_STORY.data
	if _r3_paid_story():
		var filing: String = r3_property_settlement.filing
		var reads: Dictionary = flags.get(R3_READS, {})
		if week != turn or not _r3_pair_released(filing):
			return ""
		if week == 238 and not reads.has("238"):
			return str(ids.guarantee)
		if week == 239 and reads.has("238") and not reads.has("239"):
			var father: String = reads.get("father_life", "")
			return str(ids.father.get(father, ""))
		if week == 240 and reads.has("239"):
			if r3_property_settlement.status == "deposit_paid":
				return R3_PROPERTY.signature_id(filing, str(r3_closing_quote().get("status", "")))
			if not reads.has("outbound"):
				return CHAPTER5_FINALE_ROUTE.live_outbound(ids.outbound)
		return ""
	if week == 235 and week == turn and not flags.has(R3_DECLINE):
		var filing := r3_property_filing()
		if (original == ids.notice or (filing == "jiyeon" and original.is_empty())) and _r3_pair_released(filing):
			var event_id: String = ids.deposit[filing]
			if not r3_deposit_quote(event_id, filing).is_empty():
				return event_id
	return original

func _r3_story_receipt(event_id: String, index: int, week: int) -> bool:
	if week == 235:
		if index == 0:
			return _r3_paid_story() and r3_property_settlement.event_id == event_id
		var decline: Dictionary = flags.get(R3_DECLINE, {})
		return decline.get("event_id") == event_id and decline.get("choice_index") == index
	var ids: Dictionary = R3_STORY.data
	var reads: Dictionary = flags.get(R3_READS, {})
	var key := "outbound" if week == 240 and event_id in [ids.outbound, CHAPTER5_FINALE_ROUTE.JIYEON_OUTBOUND] else str(week)
	var read: Dictionary = reads.get(key, {})
	if read.get("event_id") == event_id and read.get("choice_index") == index:
		return true
	var closing: Dictionary = r3_property_settlement.get("closing", {})
	return week == 240 and closing.get("event_id") == event_id and closing.get("choice_index") == index

## Only the ordered choices actually applied to the run can restore an R3
## continuation. A cached flag alone must never skip the father or outbound.
func _restore_r3_story_reads() -> void:
	var ids: Dictionary = R3_STORY.data
	if not _r3_paid_story():
		flags.erase(R3_READS)
		flags.erase(R3_CONSUMED)
		var decline: Variant = flags.get(R3_DECLINE)
		if not decline is Dictionary or decline.get("event_id") not in ids.deposit.values() \
				or (decline.get("choice_index") != 1 and decline.get("choice_index") != 2) \
				or not R3_PROPERTY._has_applied(
					event_log, decline.event_id, 235, int(decline.choice_index)):
			flags.erase(R3_DECLINE)
		return
	flags.erase(R3_DECLINE)
	var father: Dictionary = chapter5_finale_entry_snapshot().get("father", _chapter5_finale_father_snapshot())
	var restored := {"father_life": father.life}
	var stages := [[235, r3_property_settlement.event_id], [238, ids.guarantee],
		[239, ids.father[father.life]]]
	if r3_property_settlement.status != "deposit_paid":
		stages.append([240, r3_property_settlement.closing.event_id])
		stages.append([240, ids.outbound])
	var cursor := 0
	for item in event_log:
		if cursor == stages.size():
			break
		if not item is Dictionary or item.get("turn") != stages[cursor][0]: continue
		if item.get("event_id") != stages[cursor][1] and not (cursor == 4 and item.get("event_id") == CHAPTER5_FINALE_ROUTE.JIYEON_OUTBOUND):
			continue
		var index: Variant = item.get("choice_index")
		if typeof(index) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(index)) or index != floori(index):
			continue
		var event: Dictionary = DataRegistry.find_event(item.event_id)
		if index < 0 or index >= event.get("choices", []).size() or (cursor == 0 and index != 0):
			continue
		if cursor in [1, 2, 4]:
			var key := "outbound" if cursor == 4 else str(int(item.turn))
			restored[key] = {"event_id": item.event_id, "choice_index": int(index)}
		cursor += 1
	flags[R3_READS] = restored
	if not restored.has("outbound"):
		flags.erase(R3_CONSUMED)

func _r3_record_story_choice(event_id: String, index: int) -> Dictionary:
	if _r3_story_receipt(event_id, index, turn):
		return {"ok": true, "idempotent": true}
	if not chapter5_finale_choice_available(event_id, index) or not _r3_applied_choice(event_id, index):
		return {"ok": false}
	if turn == 235:
		if index == 0:
			if not commit_r3_deposit(event_id, r3_property_filing()):
				return {"ok": false}
			var father: Dictionary = chapter5_finale_entry_snapshot().get("father", _chapter5_finale_father_snapshot())
			flags[R3_READS] = {"father_life": father.life}
			return {"ok": true}
		flags[R3_DECLINE] = {"event_id": event_id, "choice_index": index}
		return {"ok": true}
	var ids: Dictionary = R3_STORY.data
	if turn == 240 and event_id not in [ids.outbound, CHAPTER5_FINALE_ROUTE.JIYEON_OUTBOUND]:
		return {"ok": commit_r3_closing(event_id, index)}
	var key := "outbound" if turn == 240 else str(turn)
	flags[R3_READS][key] = {"event_id": event_id, "choice_index": index}
	return {"ok": true}

func chapter5_finale_is_owned_event(event_id: String) -> bool:
	if event_id == CHAPTER5_FINALE_ROUTE.JIYEON_OUTBOUND:
		return _r3_paid_story() or not chapter5_finale_entry_snapshot().is_empty()
	return event_id in FOUNDER_CONTRACT.WEEKS.values() or CAREER_CONTRACT.owns(event_id) or CHAPTER5_FINALE_ROUTE.is_owned_event(event_id) or _r3_story_event(event_id)

func prepare_chapter5_finale_route_entry() -> bool:
	# Once either profile is locked, later asset/relationship movement cannot
	# rewrite its cast or source choices. The reducer verifies the identical
	# candidate when a restored result page asks again.
	if not chapter5_finale_entry_snapshot().is_empty():
		return true
	if FOUNDER_CONTRACT.reserved():
		return false
	if career_contract_receipts.has(str(int(CAREER_CONTRACT.STORY.data.offer_week))) and not current_job.is_empty() and int(flags.get("job_started_turn", 0)) <= CAREER_CONTRACT.STORY.data.offer_week:
		return false
	var profile_id := ""
	var source_choices: Dictionary = {}
	var father := _chapter5_finale_father_snapshot()
	var actors: Dictionary = {}
	if int(turn) == CHAPTER5_FINALE_ROUTE.ENTRY_TURN:
		# M56 inherits only the completed M49-M55 investment paper trail.
		if not CHAPTER5_CAUSAL_ROUTE.route_complete(chapter5_causal_state):
			return false
		profile_id = CHAPTER5_FINALE_ROUTE.PROFILE_ID
		source_choices = _chapter5_finale_source_choices()
		actors = CHAPTER5_FINALE_ROUTE.ACTORS.duplicate(true)
	elif int(turn) == CHAPTER5_FINALE_ROUTE.GENERAL_ENTRY_TURN:
		# The general route locks before the W224 anniversary scene so its two
		# W220 branches can own different, durable roots through W240. The tested
		# near-goal profile must already be at the 2.5B threshold; M51 alone proves
		# only 2B and cannot authorize the later summit prose.
		var current_assets := float(get_total_asset_value())
		if not chapter5_causal_entry_snapshot().is_empty() \
				or not _chapter5_general_route_profile_allowed() \
				or str(father.get("life", "")) != "passed" \
				or not is_finite(current_assets) \
				or current_assets < 2_500_000_000.0 \
				or not _chapter5_general_event_absent(
					"arc_endgame_sixmonths") \
				or not _chapter5_general_source_absent(
					"arc_y5_general_last_page_instruction",
					"chapter5_general_last_page_instruction_", 2) \
				or not _chapter5_general_source_absent(
					"arc_father_legacy",
					"chapter5_general_father_legacy_", 3) \
				or not _chapter5_general_source_absent(
					"arc_pre_ending_summit",
					"chapter5_general_summit_", 2):
			return false
		source_choices = _chapter5_general_finale_source_choices()
		if source_choices.is_empty():
			return false
		profile_id = CHAPTER5_FINALE_ROUTE.GENERAL_PROFILE_ID
		actors = CHAPTER5_FINALE_ROUTE.GENERAL_ACTORS.duplicate(true)
	else:
		return false
	var result := CHAPTER5_FINALE_ROUTE.lock_entry(
		chapter5_finale_state,
		int(turn),
		CHAPTER5_FINALE_ROUTE.ROUTE_ID,
		profile_id,
		source_choices,
		father,
		actors)
	if not bool(result.get("ok", false)):
		return false
	chapter5_finale_state = (
		result.get("state", chapter5_finale_state) as Dictionary).duplicate(true)
	return true

func chapter5_finale_entry_snapshot() -> Dictionary:
	return CHAPTER5_FINALE_ROUTE.entry_snapshot(chapter5_finale_state)

## Read the existing R3 quote and M57 filing without treating either as a payment.
## The quoted amount is not a payment. Only the W235 settlement receipt owns it.
func chapter5_property_closing_facts() -> Dictionary:
	var cover := chapter5_causal_receipt_snapshot("arc_y5_contract_cover_investment")
	if cover.is_empty():
		return {}
	var observed_r3 := false
	for item: Dictionary in cover["receipts"]:
		if item.get("receipt_type") == "document_observation" and "GD-P25-R3" in item["document_ids"]:
			observed_r3 = true
	if not observed_r3:
		return {}
	var filing := CHAPTER5_FINALE_ROUTE.receipt_snapshot_for_event(
		chapter5_finale_state, "arc_y5_name_on_line_daeun_routed")
	var filed_self: bool = filing.get("choice_index", -1) == 3 and (
		"m57_filing_self_name_227" in filing.get("receipt_ids", []) and
		"Y5-PROPERTY-FILING-SELF-227" in filing.get("document_ids", []))
	var available := floori(get_available_cash())
	return {
		"document_id": "GD-P25-R3",
		"price_krw": R3_PROPERTY.PRICE,
		"quoted_deposit_krw": R3_PROPERTY.DEPOSIT,
		"balance_if_deposit_fully_paid_krw": R3_PROPERTY.PRICE - R3_PROPERTY.DEPOSIT,
		"available_cash_krw": available,
		"shortfall_before_documented_payments_krw": maxi(0, R3_PROPERTY.PRICE - available),
		"filing_receipt_ids": filing.get("receipt_ids", []).duplicate(),
		"self_filing_verified": filed_self,
	}

## Cash settlement is driven by the original M57 receipt, not a current partner
## name. For a limited filing the signed M55 terms and the actual W227 choice
## must both exist.
func r3_property_filing() -> String:
	var facts := chapter5_property_closing_facts()
	if facts.is_empty():
		return ""
	if facts.get("self_filing_verified", false):
		return "self"
	if joint_credit_terms().get("actor") != "jiyeon":
		return ""
	var flow_owner = load("res://systems/FullStoryFlow.gd")
	var flow: Dictionary = flags.get(flow_owner.STATE_KEY, {})
	var reads: Array = flow.get("read_receipts", {}).get("227", [])
	for spec: Dictionary in CAPITAL_CREDIT.providers()["joint_consent"]:
		if spec.get("actor") == "jiyeon":
			if not CAPITAL_CREDIT.applied_read(reads, str(spec["filing_event"]), 227, int(spec["filing_choice"])).is_empty():
				return "jiyeon"
	return ""


func r3_deposit_quote(event_id: String, filing: String) -> Dictionary:
	if turn != 235 or not r3_property_settlement.is_empty() or filing.is_empty() or r3_property_filing() != filing:
		return {}
	var event: Dictionary = DataRegistry.find_event(event_id)
	if event.get("r3_filing") != filing or "property_contract_execution" not in event.get("tags", []):
		return {}
	var bridge_room: int = property_execution_bridge_limit(event_id, 0)
	var cash := floori(money)
	var projected_bridge := mini(bridge_room, maxi(0, R3_PROPERTY.DEPOSIT - cash))
	var bank_room: int = floori(get_loan_limit("bank", projected_bridge) - float(loans.get("bank", 0)))
	return R3_PROPERTY.deposit_plan(cash, bridge_room, bank_room)


func _r3_applied_choice(event_id: String, choice_index: int) -> bool:
	if event_id.is_empty() or choice_index < 0 or event_log.is_empty():
		return false
	var last: Dictionary = event_log.back()
	return last.get("turn") == turn and last.get("event_id") == event_id and last.get("choice_index") == choice_index


func commit_r3_deposit(event_id: String, filing: String) -> bool:
	if turn != 235:
		return false
	if not r3_property_settlement.is_empty():
		return r3_property_settlement.get("status") == "deposit_paid" and r3_property_settlement.get("event_id") == event_id and r3_property_settlement.get("filing") == filing
	if not _r3_applied_choice(event_id, 0):
		return false
	var funding := r3_deposit_quote(event_id, filing)
	if funding.is_empty():
		return false
	var snapshot: Dictionary = serialize().duplicate(true)
	var blocked := is_blocking_signals()
	set_block_signals(true)
	var authorization := {"event_id": event_id, "turn": 235, "choice_index": 0,
		"document_id": R3_PROPERTY.DOCUMENT, "receipt_id": "r3_deposit_execution_accepted"}
	var funded: bool = funding.bridge == 0 or draw_property_execution_bridge(event_id, authorization, int(funding.bridge))
	if funded and funding.bank > 0:
		funded = borrow("bank", funding.bank)
	if funded:
		add_settled_cash(-R3_PROPERTY.DEPOSIT)
		r3_property_settlement = {"document_id": R3_PROPERTY.DOCUMENT, "status": "deposit_paid",
			"event_id": event_id, "filing": filing, "deposit": funding, "closing": {}}
	else:
		_restore_serialized_snapshot_exact(snapshot, false)
	set_block_signals(blocked)
	if funded:
		money_changed.emit(money)
		stats_changed.emit()
	return funded


func r3_closing_quote() -> Dictionary:
	if turn != 240 or r3_property_settlement.get("status") != "deposit_paid":
		return {}
	return R3_PROPERTY.closing_plan(floori(money), floori(get_mortgage_headroom(R3_PROPERTY.PRICE)))


func commit_r3_closing(event_id: String, choice_index: int) -> bool:
	if turn != 240:
		return false
	if r3_property_settlement.get("status") in ["registered", "forfeited"]:
		var settled: Dictionary = r3_property_settlement.closing
		return settled.event_id == event_id and settled.choice_index == choice_index
	if not _r3_applied_choice(event_id, choice_index):
		return false
	var closing := r3_closing_quote()
	if closing.is_empty() or choice_index not in [0, 1, 2] or event_id != R3_PROPERTY.signature_id(
			r3_property_settlement.filing, closing.status):
		return false
	var blocked := is_blocking_signals()
	set_block_signals(true)
	if closing.status == "registered":
		if closing.mortgage > 0 and not borrow_mortgage(closing.mortgage, R3_PROPERTY.PRICE):
			set_block_signals(blocked)
			return false
		add_settled_cash(-R3_PROPERTY.BALANCE)
	r3_property_settlement["status"] = closing.status
	r3_property_settlement["closing"] = {"cash": closing.cash, "mortgage": closing.mortgage,
		"event_id": event_id, "choice_index": choice_index}
	set_block_signals(blocked)
	money_changed.emit(money)
	stats_changed.emit()
	return true


func chapter5_finale_next_event_for_turn(at_turn: int = -1) -> String:
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	var original := CHAPTER5_FINALE_ROUTE.next_event_for_turn(chapter5_finale_state, query_turn)
	var assigned := _r3_final_event(query_turn, original)
	var spec: Dictionary = CAREER_CONTRACT.STORY.data
	if query_turn != turn or query_turn not in [int(spec.offer_week), int(spec.execution_week), int(spec.countdown_week), 219] or not assigned.is_empty():
		return assigned
	if not _full_story_run() or not r3_property_settlement.is_empty() or not chapter5_finale_entry_snapshot().is_empty() or not chapter5_causal_entry_snapshot().is_empty() or not r3_property_filing().is_empty():
		return ""
	var founder_event := FOUNDER_CONTRACT.next_event(query_turn)
	if not founder_event.is_empty():
		return founder_event
	return CAREER_CONTRACT.next_event(query_turn, career_contract_receipts, flags, event_log, not current_job.is_empty() and flags.get("has_job", false))

func chapter5_finale_ingress_available(event_id: String) -> bool:
	return not event_id.is_empty() and chapter5_finale_next_event_for_turn() == event_id

func chapter5_finale_choice_available(
		event_id: String, choice_index: int) -> bool:
	if event_id in FOUNDER_CONTRACT.WEEKS.values() or CAREER_CONTRACT.owns(event_id) or _r3_story_event(event_id):
		var event: Dictionary = DataRegistry.find_event(event_id)
		return chapter5_finale_ingress_available(event_id) and choice_index >= 0 and choice_index < event.get("choices", []).size()
	if _r3_paid_story() or (turn == 235 and not chapter5_finale_ingress_available(event_id)):
		return false
	return CHAPTER5_FINALE_ROUTE.choice_commit_available(
		chapter5_finale_state, event_id, choice_index, int(turn))

func record_chapter5_finale_choice(
		event_id: String, choice_index: int) -> Dictionary:
	if event_id in FOUNDER_CONTRACT.WEEKS.values() or CAREER_CONTRACT.owns(event_id):
		return {"ok": chapter5_finale_receipt_matches(event_id, choice_index)}
	if _r3_story_event(event_id):
		return _r3_record_story_choice(event_id, choice_index)
	if _r3_paid_story():
		return {"ok": false}
	# StoryMode snapshots the whole GameState before normal choice effects. This
	# wrapper changes only the finale ledger; a failed commit leaves it byte exact.
	var candidate_state := chapter5_finale_state.duplicate(true)
	var result := CHAPTER5_FINALE_ROUTE.commit_choice(
		candidate_state, event_id, choice_index, int(turn))
	if bool(result.get("ok", false)):
		chapter5_finale_state = (
			result.get("state", chapter5_finale_state) as Dictionary).duplicate(true)
	return result

func close_chapter5_finale_route(reason: String) -> Dictionary:
	var result := CHAPTER5_FINALE_ROUTE.close_route(
		chapter5_finale_state, reason)
	if bool(result.get("ok", false)):
		chapter5_finale_state = (
			result.get("state", chapter5_finale_state) as Dictionary).duplicate(true)
	return result

func chapter5_finale_receipt_matches(
		event_id: String, choice_index: int, at_turn: int = -1) -> bool:
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	if event_id in FOUNDER_CONTRACT.WEEKS.values():
		return FOUNDER_CONTRACT.WEEKS.get(query_turn) == event_id and FOUNDER_CONTRACT.choice(query_turn) == choice_index
	if CAREER_CONTRACT.owns(event_id):
		return career_contract_receipts.get(str(query_turn), {}) == {"event_id": event_id, "choice_index": choice_index}
	if _r3_story_event(event_id):
		return _r3_story_receipt(event_id, choice_index, query_turn)
	return CHAPTER5_FINALE_ROUTE.receipt_matches(
		chapter5_finale_state, event_id, choice_index, query_turn)

func chapter5_finale_week_completed(at_turn: int = -1) -> bool:
	var query_turn: int = int(turn) if at_turn < 0 else at_turn
	if FOUNDER_CONTRACT.choice(query_turn) >= 0 or career_contract_receipts.has(str(query_turn)):
		return true
	if _r3_paid_story() and query_turn >= 235:
		var reads: Dictionary = flags.get(R3_READS, {})
		return query_turn == 235 or reads.has(str(query_turn)) or (query_turn == 240 and reads.has("outbound"))
	return CHAPTER5_FINALE_ROUTE.week_completed(
		chapter5_finale_state, query_turn)

func chapter5_finale_holds_ending() -> bool:
	if FOUNDER_CONTRACT.awaiting_last_evening():
		return true
	if _r3_paid_story():
		return not chapter5_finale_ending_consumed()
	return CHAPTER5_FINALE_ROUTE.holds_ending(chapter5_finale_state)

func chapter5_finale_ending_ready() -> bool:
	if _r3_paid_story():
		return chapter5_finale_week_completed(240) and not chapter5_finale_ending_consumed()
	return CHAPTER5_FINALE_ROUTE.ending_ready(chapter5_finale_state)

func chapter5_finale_ending_consumed() -> bool:
	if _r3_paid_story():
		return r3_property_settlement.status != "deposit_paid" and flags.get(R3_CONSUMED) == true
	var canonical := CHAPTER5_FINALE_ROUTE.state_from_save(
		chapter5_finale_state, true, int(turn))
	return str(canonical.get("status", "")) == "open" \
		and str(canonical.get("ending_check", "")) == "consumed" \
		and CHAPTER5_FINALE_ROUTE.route_complete(canonical)

func consume_chapter5_finale_ending() -> Dictionary:
	if _r3_paid_story():
		if chapter5_finale_ending_consumed():
			return {"ok": true, "idempotent": true}
		if turn != RUN_TURN_LIMIT or not chapter5_finale_ending_ready():
			return {"ok": false}
		flags[R3_CONSUMED] = true
		finalize_action_axis_week(false)
		return {"ok": true, "idempotent": false}
	var result := CHAPTER5_FINALE_ROUTE.consume_ending_check(
		chapter5_finale_state)
	if bool(result.get("ok", false)):
		chapter5_finale_state = (
			result.get("state", chapter5_finale_state) as Dictionary).duplicate(true)
		if turn == RUN_TURN_LIMIT and not bool(result.get("idempotent", false)):
			# W240 ends here, without advancing the calendar or charging another
			# week's wear. Keep its actual choices in the ledger exactly once.
			finalize_action_axis_week(false)
	return result

func consume_chapter5_finale_ending_check() -> Dictionary:
	# Compatibility alias for in-flight callers; the public contract uses the
	# shorter name above.
	return consume_chapter5_finale_ending()

func _chapter5_finale_exact_source_keys(
		source: Dictionary, expected: Array[String]) -> bool:
	if source.size() != expected.size():
		return false
	for key in expected:
		if not source.has(key):
			return false
	return true

func _chapter5_finale_entry_value(path: String) -> Variant:
	var current: Variant = chapter5_finale_entry_snapshot()
	for component in path.split(".", false):
		if not current is Dictionary \
				or not (current as Dictionary).has(component):
			return null
		current = (current as Dictionary)[component]
	return current

func _chapter5_finale_entry_value_index(
		values: Array, value: Variant) -> int:
	# JSON numbers arrive as floats while reducer/save state deliberately keeps
	# exact choice indices as ints. Preserve exact string domains, then compare
	# only finite integral numeric values across that representation boundary.
	var direct_index := values.find(value)
	if direct_index >= 0:
		return direct_index
	var exact_value := _chapter5_general_integral_value(value)
	if exact_value < 0:
		return -1
	var matched_index := -1
	for index in range(values.size()):
		var exact_candidate := _chapter5_general_integral_value(values[index])
		if exact_candidate != exact_value:
			continue
		if matched_index >= 0:
			return -1
		matched_index = index
	return matched_index

func chapter5_finale_read_source_snapshot(source: Dictionary) -> Dictionary:
	var kind := str(source.get("kind", ""))
	var selected := -1
	var count := 0
	var receipt: Dictionary = {}
	if kind == "causal_event":
		if not _chapter5_finale_exact_source_keys(source, ["kind", "id"]):
			return {"ok": false}
		var event_id := str(source.get("id", ""))
		selected = chapter5_causal_selected_choice(event_id)
		count = chapter5_causal_choice_count(event_id)
		receipt = chapter5_causal_receipt_snapshot(event_id)
	elif kind == "finale_stage":
		if not _chapter5_finale_exact_source_keys(source, ["kind", "id"]):
			return {"ok": false}
		var stage := str(source.get("id", ""))
		selected = CHAPTER5_FINALE_ROUTE.selected_choice_for_stage(
			chapter5_finale_state, stage)
		count = CHAPTER5_FINALE_ROUTE.choice_count_for_stage(
			chapter5_finale_state, stage)
		receipt = CHAPTER5_FINALE_ROUTE.receipt_snapshot_for_stage(
			chapter5_finale_state, stage)
	elif kind == "entry_value":
		if not _chapter5_finale_exact_source_keys(
				source, ["kind", "path", "values"]) \
				or not source.get("values") is Array:
			return {"ok": false}
		var values: Array = source["values"]
		var value: Variant = _chapter5_finale_entry_value(
			str(source.get("path", "")))
		selected = _chapter5_finale_entry_value_index(values, value)
		count = values.size()
		if count < 1 or selected < 0:
			return {"ok": false}
		return {
			"ok": true,
			"index": selected,
			"count": count,
			"value": value,
		}
	else:
		return {"ok": false}
	if receipt.is_empty() or count < 1 or selected < 0 or selected >= count:
		return {"ok": false}
	return {
		"ok": true,
		"index": selected,
		"count": count,
		"receipt": receipt,
	}

func note_contact(person_id: String) -> void:
	contact_counts[person_id] = int(contact_counts.get(person_id, 0)) + 1
	last_contact_turn[person_id] = turn

func get_run_year_index() -> int:
	return clampi(floori(float(maxi(turn, 1) - 1) / 48.0) + 1, 1, 5)

func record_scene_fact(event_id: String, authored_index: int) -> void:
	STORY_FACTS.record(story_facts, event_id, authored_index, turn)
	if event_id == YEAR_THREE.DAEUN_EVENING and authored_index in [0, 1]:
		var visit: Dictionary = story_facts.scenes[event_id]
		if not visit.has("food_visit_home"):
			visit.food_visit_home = "newlywed" if uses_daeun_shared_home_presentation() else housing

func record_run_scene_seen(scene_id: String) -> bool:
	if scene_id.is_empty():
		return false
	var key := str(get_run_year_index())
	var scenes: Array = run_seen_scenes_by_year.get(key, [])
	if scenes.has(scene_id):
		return false
	scenes.append(scene_id)
	run_seen_scenes_by_year[key] = scenes
	return true

func _year_scene_family(scene_id: String) -> String:
	for prefix in ["cafe_", "arc_intro_", "arc_daeun_", "arc_jiyeon_", "arc_father_", "arc_sangchul_", "arc_jaehyuk_", "arc_hyunsu_"]:
		if scene_id.begins_with(prefix):
			return prefix
	return scene_id

func _year_scene_score(event: Dictionary, order: int) -> int:
	var score := order
	var tags: Array = event.get("tags", [])
	if tags.has("arc"):
		score += 30
	if str(event.get("rarity", "")) == "story":
		score += 20
	if bool(event.get("timed", false)):
		score += 25
	for tag in ["romance", "father", "daeun", "jiyeon", "sangchul", "jaehyuk", "hyunsu", "hidden"]:
		if tags.has(tag):
			score += 18
	if not str(event.get("cg", "")).is_empty() or not str(event.get("result_cg", "")).is_empty():
		score += 120
	else:
		for choice in event.get("choices", []):
			if choice is Dictionary and not str(choice.get("result_cg", "")).is_empty():
				score += 100
				break
	return score

func get_year_scene_candidates(year_index: int, limit: int = 4) -> Array:
	var scenes: Array = run_seen_scenes_by_year.get(str(clampi(year_index, 1, 5)), [])
	var rows: Array = []
	var families: Dictionary = {}
	for order in range(scenes.size() - 1, -1, -1):
		var scene_id := str(scenes[order])
		var event: Dictionary = DataRegistry.find_event(scene_id)
		if event.is_empty():
			continue
		var tags: Array = event.get("tags", [])
		if tags.has("chapter_card") or tags.has("year_close") or tags.has("year_scene_curation"):
			continue
		var family := _year_scene_family(scene_id)
		if families.has(family):
			continue
		var title := str(event.get("title", "")).strip_edges()
		if title.is_empty():
			continue
		var english_title := DataRegistry.english_event_title(scene_id, title)
		if year_index == 1:
			var keepsake := preload("res://systems/YearOneFilm.gd").keepsake_title(scene_id)
			if not keepsake.is_empty():
				title = keepsake.get(LocaleManager.language, keepsake.en)
				english_title = keepsake.en
		families[family] = true
		rows.append({
			"id": scene_id,
			"title": title,
			"title_en": english_title,
			"score": _year_scene_score(event, order),
			"order": order,
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_score := int(a.get("score", 0))
		var b_score := int(b.get("score", 0))
		if a_score == b_score:
			return int(a.get("order", 0)) > int(b.get("order", 0))
		return a_score > b_score)
	var candidates := rows.slice(0, mini(maxi(limit, 0), rows.size()))
	# Keep a place in the first retrospective for an appointment the player
	# actually chose. Earlier illustrated scenes still fill the other places.
	if year_index == 1 and not candidates.is_empty() and candidates.size() < rows.size():
		var visit := _year_one_calendar_memory(rows)
		if not visit.is_empty() and not candidates.has(visit):
			candidates[-1] = visit
		if candidates.size() >= 3:
			var groups := [["race_number_three", "race_first_visit"]]
			if flags.get("trading_board_opened", false) or flags.get("full_story_market_purchase_completed", false):
				groups.append(["habit_portfolio_regular", "habit_portfolio_check", "arc_ch1_invest_first_chart"])
			var reserved := [visit]
			for group: Array in groups:
				var witnessed: Dictionary = {}
				for id in group:
					for row: Dictionary in rows:
						if row.id == id:
							witnessed = row
							break
					if not witnessed.is_empty():
						break
				if witnessed.is_empty():
					continue
				if not candidates.has(witnessed):
					for slot in range(candidates.size() - 1, -1, -1):
						if candidates[slot] not in reserved:
							candidates[slot] = witnessed
							break
				reserved.append(witnessed)
	return candidates


func _year_one_calendar_memory(rows: Array) -> Dictionary:
	var visits := ["arc_y1_sangchul_open_door", "arc_y1_jaehyuk_open_door", "arc_y1_current_route_open_door"]
	var returns := ["arc_y1_jiyeon_last_table", "callback_daeun_supportive_warmth", "arc_y1_hyunsu_relationship_reentry", "arc_y1_jiyeon_relationship_reentry", "arc_daeun_02_regular", "arc_y1_jaehyuk_photo_reply"]
	for row: Dictionary in rows:
		if row.id == "arc_y1_jiyeon_last_table" and not preload("res://systems/YearOneFilm.gd").keepsake_title(row.id).is_empty():
			return row
	var latest: Dictionary = {}
	for row: Dictionary in rows:
		if row.id in visits:
			return row
		if row.id in returns and (latest.is_empty() or int(row.order) > int(latest.order)):
			latest = row
	return latest


func build_year_scene_choices(year_index: int) -> Array:
	var choices: Array = []
	for row in get_year_scene_candidates(year_index, 4):
		var title := str(row.get("title", row.get("id", "")))
		var english_title := str(row.get("title_en", title))
		choices.append({
			"text": LocaleManager.ui_format(
				"「%s」", "“%s”", title, english_title),
			"effects": {},
			"year_scene": {"year": year_index, "scene_id": str(row.get("id", ""))},
			# Foreign packs use the original Korean sentence as a stable lookup key.
			"result_text": (LocaleManager.ui(
				"그 해를 접으면, 「%s」부터 떠올랐다.",
				"When that year folded shut, “%s” was the scene that remained."
			) % (title if LocaleManager.is_korean() else english_title)) if LocaleManager.language in ["ko", "en"] else LocaleManager.ui_format(
				"그 해를 접으면, 「%s」이 가장 먼저 남았다.",
				"When that year folded shut, “%s” was the scene that remained.",
				title, english_title),
		})
	return choices

func record_year_scene(year_index: int, scene_id: String) -> bool:
	if year_index < 1 or year_index > 5 or scene_id.is_empty():
		return false
	for row in get_year_scene_candidates(year_index, 4):
		if str(row.get("id", "")) == scene_id:
			year_scenes["year_scene_%d" % year_index] = scene_id
			stats_changed.emit()
			return true
	return false

func get_year_scene_selection(year_index: int) -> String:
	return str(year_scenes.get("year_scene_%d" % clampi(year_index, 1, 5), ""))

func get_selected_year_scenes() -> Array:
	var selected: Array = []
	for year_index in range(1, 6):
		var scene_id := get_year_scene_selection(year_index)
		if scene_id.is_empty():
			continue
		var event: Dictionary = DataRegistry.find_event(scene_id)
		var title := str(event.get("title", scene_id))
		if year_index == 1:
			var keepsake := preload("res://systems/YearOneFilm.gd").keepsake_title(scene_id)
			title = str(keepsake.get(LocaleManager.language, title))
		selected.append({
			"year": year_index,
			"id": scene_id,
			"title": title,
		})
	return selected

# ── 성향(직장/투자/창업) — 플레이로 누적, 임계점에서 '자각' ──────────
# 죽은 트레이트 시스템을 대체: 선택이 아니라 행동이 정체성을 만든다.
const TENDENCY_KINDS := ["career", "invest", "found"]
const TENDENCY_NAMES := {"career": "직장형", "invest": "투자형", "found": "창업형"}
const TENDENCY_NAMES_EN := {"career": "Career", "invest": "Investor", "found": "Founder"}
const TENDENCY_DESC := {
	"career": "성실하게 쌓아 올린다. 월급과 승진, 신용이 무기다.",
	"invest": "돈이 돈을 벌게 한다. 시장을 읽고 베팅한다.",
	"found":  "내 것을 만든다. 위험하지만 천장이 없다.",
}
const TENDENCY_DESC_EN := {
	"career": "Build steadily. Salary, promotions, and credit are your weapons.",
	"invest": "Let money make money. Read the market and place the bet.",
	"found":  "Build something of your own. Risky, but the ceiling disappears.",
}
const TENDENCY_REALIZE_THRESHOLD := 12   # 1위가 이 점수 넘고
const TENDENCY_REALIZE_GAP := 4          # 2위와 격차가 이 이상이면 자각
## Decision/Boss에서 플레이어가 직접 확정한 행동 한 번의 정체성 증거.
## Quiet/Echo 몽타주나 월급 정산은 시간을 압축할 뿐 새 선택을 만들지 않는다.
const TENDENCY_DELIBERATE_ACTION_WEIGHT := 4
const TENDENCY_EVIDENCE_VERSION := 2
var tendency: Dictionary = {"career": 0, "invest": 0, "found": 0}
var tendency_realized: String = ""       # "" = 아직, 아니면 career/invest/found
var tendency_evidence_version: int = TENDENCY_EVIDENCE_VERSION

var reputation = 10
var gambling_tendency = 0
var addiction_tendency = 0

var current_job: Dictionary = {}
var job_tenure = 0
var work_performance = 50

var milestones_reached: Dictionary = {}  # "10m","100m","500m","1b","2b"
var portfolio: Dictionary = {}
var relationships: Array = []

# ── 스토리 인물 관계 (드라마 시스템) ──────────────────────────────
# 각 인물: { stage: 단계, affinity: 호감도(-100~100), met: 만났는가, flags: 인물별 기억 }
# stage는 인물별로 정의됨 (STORY_BIBLE 참조)
var cast: Dictionary = {}

# ── StoryMode(비주얼노벨 화면) 연동 ──────────────────────────────
var pending_story_queue: Array = []   # StoryMode에서 재생할 이벤트 ID 목록
var story_return_scene: String = ""    # StoryMode 종료 후 복귀할 씬 경로
var returning_from_story: bool = false # true면 MainGame이 달을 다시 시작하지 않음
var story_replay_mode: bool = false    # 회상 갤러리 열람 중에는 선택 효과를 적용하지 않음

func _default_cast() -> Dictionary:
	return {
		"jiyeon":   {"stage": "unknown", "affinity": 0,  "met": false, "flags": {}},
		"daeun":    {"stage": "unknown", "affinity": 0,  "met": false, "flags": {}},
		"jaehyuk":  {"stage": "unknown", "affinity": 0,  "met": false, "flags": {}},
		"father":   {"stage": "distant", "affinity": 40, "met": true,  "flags": {}},
		"sangchul": {"stage": "unknown", "affinity": 0,  "met": false, "flags": {}},
	}

var inventory: Array = []
var news_log: Array = []
var event_log: Array = []
var action_log: Array = []
const STORY_FACTS = preload("res://systems/StoryFacts.gd")
var story_facts: Dictionary = {}
var flags: Dictionary = {}
# 발견 레이어 — 단서/생각정리 (추리·분석의 재미)
var clues: Array = []              # 획득한 단서 id 목록
var thoughts_done: Array = []      # 완료한 생각(추론) id 목록
var active_thought: Dictionary = {}  # {"id": String, "turns_left": int} — 현재 정리 중인 생각 (1슬롯)
var deferred_events: Array = []  # [{event_id, trigger_turn}] — N턴 후 자동 발동 이벤트
var events_seen: int = 0   # 이번 런에서 플레이어가 실제 선택한 이벤트 수
# 랜덤 사건 편성 이력. 일반 사건 1회/런과 명시적 반복 사건의 긴 쿨다운을
# 저장/불러오기 뒤에도 보존한다. 보장 아크·후속 체인은 여기에 들어오지 않는다.
var random_event_counts: Dictionary = {}
var random_event_last_turns: Dictionary = {}
var peak_asset: float = 0.0   # 이번 런 최고 자산 (분석요소 — 정점 대비 결말 비교)
var run_theme_categories: Array = []
var run_theme: String = "자유런"
var market_prices: Dictionary = {}
var price_history: Dictionary = {}
var market_context = {
	"fear_greed": 50,
	"cycle": "neutral",
	"bubble_assets": [],
	"crash_risk": 0.04,
	"momentum": 0.0,
}

func _ready():
	randomize()

func new_game():
	# The modern title no longer asks for a route up front. Restarting from an
	# ending must use the same neutral identity boundary as New Story.
	start_new_game(player_name, player_background, "none")

func start_new_game(chosen_name: String = "김민준", chosen_background: String = "지방_상경", chosen_route: String = "none", starting_profile: String = "백수", chosen_theme: String = "자유런", chosen_difficulty: String = "현실"):
	var fallback_name := LocaleManager.ui("김민준", "Kim Minjun")
	if LocaleManager.is_english() and chosen_name == "김민준":
		chosen_name = fallback_name
	player_name = chosen_name if not chosen_name.strip_edges().is_empty() else fallback_name
	player_background = chosen_background
	player_route = chosen_route
	difficulty = chosen_difficulty if DIFFICULTY_DATA.has(chosen_difficulty) else "현실"
	age = 33   # 김민준 33세 시작 → 38세(=5년/60턴)가 강남 입성 마감
	year = 2026
	month = 1
	turn = 1
	is_game_over = false

	housing = "gosiwon"
	var diff_data: Dictionary = get_difficulty_data()
	money = settle_cash(float(diff_data.get("start_money", 500_000.0)))
	monthly_income = 0.0
	fixed_expense = 650_000.0
	health = 65
	mental = 60
	intelligence = 55
	social_skill = 45
	appearance = 50
	investment_skill = 15
	luck = 45
	week_of_month = 1
	action_points = 2
	max_action_points = 2
	grind_streak_weeks = 0
	money_weeks_total = 0
	human_weeks_total = 0
	money_only_weeks_total = 0
	human_only_weeks_total = 0
	both_axes_weeks_total = 0
	unmarked_weeks_total = 0
	classified_weeks_total = 0
	loop_tint_spent = 0.0
	week_routine = []
	month_money_weeks = 0
	month_human_weeks = 0
	last_month_money_weeks = 0
	last_month_human_weeks = 0
	tutorial_step = 3
	reputation = 5
	gambling_tendency = 0
	addiction_tendency = 0
	current_job = {}
	job_tenure = 0
	work_performance = 50
	milestones_reached = {}
	portfolio = {}
	loans = {"bank": 0.0, "second": 0.0}
	relationships = []
	cast = _default_cast()
	inventory = []
	clues = []
	active_thought = {}
	thoughts_done = []
	news_log = []
	event_log = []
	action_log = []
	flags = {}
	story_facts = {}
	deferred_events = []
	events_seen = 0
	random_event_counts = {}
	random_event_last_turns = {}
	peak_asset = 0.0
	run_theme_categories = []
	run_theme = "자유런"
	market_prices = {}
	price_history = {}
	unlocked_stat_thresholds = {}
	route_orthodox = 0
	route_unorthodox = 0
	moral_tint = 0.0
	moral_band_last = 0
	month_focus = ""
	housing_months = {}
	action_axis_this_week = {"money": 0, "human": 0}
	action_places_this_week = {}
	action_records_this_week = []
	recent_action_places = []
	recent_action_weeks = []
	pending_weekly_commitment = {}
	weekly_commitments = []
	forgone_path_debts = {}
	core_loop_v2_state = {
		"run_generation": CORE_LOOP_V2_ELIGIBLE_RUN_GENERATION,
	}
	chapter5_causal_state = CHAPTER5_CAUSAL_ROUTE.default_state()
	r3_property_settlement = {}
	chapter5_finale_state = CHAPTER5_FINALE_ROUTE.default_state()
	career_contract_receipts = {}
	phone_state = PHONE_SYSTEM.default_state()
	contact_counts = {}
	last_contact_turn = {}
	run_seen_scenes_by_year = {}
	year_scenes = {}
	tendency ={"career": 0, "invest": 0, "found": 0}
	tendency_realized = ""
	tendency_evidence_version = TENDENCY_EVIDENCE_VERSION
	market_context = {
		"fear_greed": 50,
		"cycle": "neutral",
		"bubble_assets": [],
		"crash_risk": 0.04,
		"momentum": 0.0,
	}

	_apply_route_bonus(chosen_route)
	_apply_starting_profile(starting_profile)
	_apply_run_theme(chosen_theme)
	_apply_title_perks()
	_init_market_prices()
	# NG+ 자각 이스터에그 표식 — 반복 플레이어 보상 (회귀 데자뷔)
	var _prev_runs: int = int(MetaProgression.data.get("total_runs", 0))
	if _prev_runs >= 1:
		flags["is_repeat_run"] = true
	if _prev_runs >= 4:
		flags["is_veteran_run"] = true
	add_log(LocaleManager.ui_format(
		"다시 시작한 아침. 출발점은 %s였다.",
		"Another beginning. He started out %s.",
		[_localized_profile_label(starting_profile)],
		[_localized_profile_label(starting_profile, true)]), "system")
	stats_changed.emit()
	run_started.emit()
	moral_tint_changed.emit(moral_tint_norm(), moral_stage())  # Codex 초기 시각 상태 설정

## 해금한 칭호가 다음 런 시작 보너스가 된다 — 수집의 실질 보상
func _apply_title_perks():
	var bonus: Dictionary = MetaProgression.get_run_start_bonus()
	if bonus.is_empty():
		return
	var parts: PackedStringArray = PackedStringArray()
	for stat in bonus:
		var amount = int(bonus[stat])
		if amount == 0:
			continue
		match str(stat):
			"money":
				_add_money_silent(float(amount))
				parts.append(LocaleManager.ui(
					"이전 삶에서 남긴 자금이 통장에 보태졌다.",
					"Money carried over from an earlier life appeared in the account."))
			"investment_skill":
				investment_skill += amount
				parts.append(LocaleManager.ui(
					"예전 시장에서 익힌 감각이 손끝에 먼저 돌아왔다.",
					"A feel learned in earlier markets returned to his fingertips."))
			"intelligence":
				intelligence += amount
				parts.append(LocaleManager.ui(
					"전에 익힌 생각의 순서가 이번에도 낯설지 않았다.",
					"The way he had learned to think before did not feel unfamiliar this time."))
			"social_skill":
				social_skill += amount
				parts.append(LocaleManager.ui(
					"처음 보는 얼굴 사이에서도 말문이 조금 빨리 트였다.",
					"Among unfamiliar faces, conversation came a little sooner."))
			"stress":
				mental = clampi(mental - amount, 0, 100)
				parts.append(LocaleManager.ui(
					"첫날의 숨이 전보다 가볍게 이어졌다.",
					"The first day's breathing came a little easier than before."))
			"luck":
				luck += amount
				parts.append(LocaleManager.ui(
					"낯선 우연 하나가 먼저 자리를 내주는 기분이었다.",
					"It felt as if one small coincidence had made room for him."))
			"mental":
				mental = clampi(mental + amount, 0, 100)
				parts.append(LocaleManager.ui(
					"다시 시작하는 아침에도 숨이 고르게 이어졌다.",
					"Even on the morning of another beginning, his breathing stayed even."))
	if not parts.is_empty():
		add_log(LocaleManager.ui(
			"🏆 이전 삶에서 익힌 것이 따라왔다. %s",
			"🏆 Something learned in an earlier life returned. %s"
		) % " · ".join(parts), "system")

func _localized_route_label(route: String) -> String:
	if not LocaleManager.is_english():
		return route
	var labels := {
		"직장형": "Career",
		"투자형": "Investor",
		"창업형": "Founder",
		"none": "Default",
	}
	return str(labels.get(route, route))

func _localized_profile_label(profile: String, english_only: bool = false) -> String:
	var labels := {
		"백수": "unemployed",
		"알바": "working part-time",
	}
	if english_only:
		return str(labels.get(profile, profile))
	match profile:
		"백수":
			return LocaleManager.ui("백수", "unemployed")
		"알바":
			return LocaleManager.ui("알바", "working part-time")
	return profile

func tendency_desc(kind: String) -> String:
	if LocaleManager.is_english():
		return str(TENDENCY_DESC_EN.get(kind, TENDENCY_DESC.get(kind, "")))
	return str(TENDENCY_DESC.get(kind, ""))

func get_loan_name(product: String) -> String:
	if product == "sangchul_bridge":
		var label := str(CAPITAL_CREDIT.providers()["sangchul_bridge"]["label"].get(LocaleManager.language, ""))
		return label if not label.is_empty() else LocaleManager.ui("대출", "Debt")
	var info: Dictionary = LOAN_PRODUCTS.get(product, {})
	return LocaleManager.ui(
		str(info.get("name", product)),
		str(info.get("name_en", info.get("name", product)))
	)

const STARTUP_BANK_PRINCIPAL := 3_000_000.0


func startup_preparation_read() -> bool:
	if not flags.get("arc_ch1_startup_idea_seen", false) or not flags.get("pending_spec_found_done", false):
		return false
	var flow = load("res://systems/FullStoryFlow.gd")
	var reads: Dictionary = flow.snapshot().get("read_receipts", {})
	var idea := false
	var specialization := false
	for week_reads in reads.values():
		for entry in week_reads:
			match entry.get("event_id"):
				"arc_ch1_startup_first_idea":
					idea = true
				"arc_spec_found":
					specialization = true
	return idea and specialization


func can_finance_startup() -> bool:
	if not _full_story_run() or turn < 97 or turn > 144 \
			or flags.get("startup_credit_reviewed", false) or flags.get("joined_startup", false) \
			or flags.get("startup_joined", false) or not startup_preparation_read():
		return false
	var terms: Dictionary = DataRegistry.find_event("startup_opportunity").get("conditions", {}).duplicate()
	var reserve_gate: float = float(terms.get("min_money", INF))
	terms.erase("min_money")
	var bank_balance := float(loans.get("bank", 0.0))
	return money < reserve_gate and money + STARTUP_BANK_PRINCIPAL >= reserve_gate \
			and bank_balance + STARTUP_BANK_PRINCIPAL <= get_loan_limit("bank") \
			and EventManager._check_conditions(terms)


func leave_current_job(voluntary: bool) -> bool:
	if current_job.is_empty():
		return false
	var eff := float(current_job.get("effective_salary",
		current_job.get("base_salary", 0.0)))
	monthly_income -= eff
	var fee := CAREER_CONTRACT.exit_fee(turn, current_job)
	if fee > 0:
		add_settled_cash(-fee)
	add_log(LocaleManager.ui("%s 퇴사", "Quit %s") % get_job_display_name(), "job")
	current_job = {}
	job_tenure = 0
	flags.erase("has_job")
	if voluntary:
		flags["just_quit_job"] = true
	return true


func get_job_display_name(job: Dictionary = {}) -> String:
	var source: Dictionary = current_job if job.is_empty() else job
	if source.is_empty():
		return LocaleManager.ui("무직", "Unemployed")
	var role := preload("res://systems/CareerLife.gd").role(source)
	if not role.is_empty():
		return role
	var authored_name_ko := str(source.get("display_name_ko", "")).strip_edges()
	var authored_name_en := str(source.get("display_name_en", "")).strip_edges()
	if not authored_name_ko.is_empty() or not authored_name_en.is_empty():
		return LocaleManager.ui(
			authored_name_ko if not authored_name_ko.is_empty() else authored_name_en,
			authored_name_en if not authored_name_en.is_empty() else authored_name_ko)
	var job_id := str(source.get("id", ""))
	if not job_id.is_empty():
		var localized: Dictionary = DataRegistry.get_job(job_id)
		if not localized.is_empty():
			return str(localized.get("name", source.get("name", job_id)))
	return str(source.get("name", LocaleManager.ui("직장", "Job")))

func _apply_route_bonus(route: String):
	match route:
		"직장형":
			# 커리어 준비된 30대 — 사회성·지력 높고 취업 빠름
			intelligence   += 8
			social_skill   += 8
			mental         = clampi(mental + 5, 0, 100)
			flags["route_career"] = true
			flags["job_priority"] = true   # 첫 달 취업 이벤트 우선 노출
		"투자형":
			# 10년간 시장 공부한 30대 — 투자감각 높지만 불안감 큼
			investment_skill += 18
			intelligence     += 5
			mental           = clampi(mental - 10, 0, 100)
			_add_money_silent(-100_000.0)  # 공부에 돈 씀
			flags["route_invest"] = true
			flags["has_received_paycheck"] = true  # 투자 즉시 가능
		"창업형":
			# 한방을 노리는 30대 — 운·사회성 높고 사업 빠름
			luck          += 12
			social_skill  += 10
			appearance    += 5
			mental        = clampi(mental - 8, 0, 100)
			_add_money_silent(-150_000.0)  # 사업 준비에 씀
			flags["route_startup"] = true
			flags["startup_intent"] = true  # 창업 이벤트 해금

func _apply_starting_profile(profile: String):
	match profile:
		"알바":
			# 편의점 알바생 — 수입은 있지만 몸이 먼저 닳는다
			_add_money_silent(300_000.0)  # 몇 달치 절약
			health         -= 8
			mental         = clampi(mental - 8, 0, 100)
			social_skill   += 5
			flags["part_time_worker"]      = true
			flags["has_received_paycheck"] = true
			var job = DataRegistry.get_job("job_01")
			if not job.is_empty():
				current_job    = job.duplicate(true)
				job_tenure     = 0
				monthly_income = float(job.get("base_salary", 1_320_000))
				flags["has_job"] = true
				flags["job_started_turn"] = 0
		"직장인":
			# 대기업 회사원 — 월급은 두둑하지만 삶이 없다
			_add_money_silent(2_000_000.0)  # 2년치 저축
			intelligence   += 8
			social_skill   += 5
			appearance     += 3
			mental         = clampi(mental - 15, 0, 100)
			health         -= 5
			flags["corporate_worker"]      = true
			flags["has_received_paycheck"] = true
			var job = DataRegistry.get_job("job_08")
			if not job.is_empty():
				current_job    = job.duplicate(true)
				job_tenure     = 0
				monthly_income = float(job.get("base_salary", 4_550_000))
				flags["has_job"] = true
				flags["job_started_turn"] = 0
		"유튜버":
			# 유튜버 지망생 — 구독자 3천명, 가능성과 불안정성 공존
			_add_money_silent(200_000.0)
			social_skill   += 15
			appearance     += 8
			luck           += 8
			intelligence   -= 5
			mental         = clampi(mental - 5, 0, 100)
			monthly_income  = 300_000.0   # 소액 광고 수입 (변동)
			flags["youtuber_start"]        = true
			flags["has_received_paycheck"] = true
		"코인폐인":
			# 코인 폐인 (히든) — 500만 시작, 중독 이미 진행 중
			_add_money_silent(4_500_000.0)  # 코인으로 4배 갔다가 원금 회복
			mental         -= 15
			mental         = clampi(mental - 20, 0, 100)
			luck           -= 5
			investment_skill += 10         # 차트는 읽을 줄 안다
			addiction_tendency  = 30
			gambling_tendency   = 25
			flags["coin_maniac"]            = true
			flags["had_first_investment"]   = true
			flags["entered_network"]        = false  # 인맥은 없다

func _roll_run_theme():
	var pool = ["investment", "jobs", "social", "health", "relationship", "gambling", "finance"]
	pool.shuffle()
	run_theme_categories = [pool[0], pool[1]]
	var label_map = {
		"investment": LocaleManager.ui("투자", "Investing"),
		"jobs": LocaleManager.ui("직장", "Jobs"),
		"social": LocaleManager.ui("인간관계", "Social"),
		"health": LocaleManager.ui("건강", "Health"),
		"relationship": LocaleManager.ui("연애", "Relationships"),
		"gambling": LocaleManager.ui("도박", "Gambling"),
		"finance": LocaleManager.ui("재정", "Finance"),
	}
	var english_labels = {
		"investment": "Investing", "jobs": "Jobs", "social": "Social",
		"health": "Health", "relationship": "Relationships", "gambling": "Gambling", "finance": "Finance"
	}
	var a = label_map.get(pool[0], pool[0])
	var b = label_map.get(pool[1], pool[1])
	add_log(LocaleManager.ui_format(
		"이번에는 %s와 %s에 얽힌 소식이 유난히 먼저 눈에 들어왔다.",
		"This time, news tied to %s and %s caught his eye first.",
		[a, b], [english_labels.get(pool[0], pool[0]), english_labels.get(pool[1], pool[1])]
	), "system")

func _apply_run_theme(theme: String) -> void:
	run_theme = theme
	match theme:
		"자유런":
			_roll_run_theme()
		"투자런":
			run_theme_categories = ["investment", "finance"]
			investment_skill += 5
			flags["theme_invest_run"] = true
			add_log(LocaleManager.ui(
				"📈 차트를 읽던 감각이 남아 있어, 이번에는 투자와 재정의 소식이 먼저 눈에 들어온다.",
				"📈 His feel for charts remained; this time, market and money news caught his eye first."),
				"system")
		"인맥런":
			run_theme_categories = ["social", "relationship"]
			social_skill += 10
			flags["theme_network_run"] = true
			add_log(LocaleManager.ui(
				"🤝 아는 사람들의 이름을 더듬어 보니, 이번에는 먼저 건넬 말이 떠올랐다.",
				"🤝 As he recalled familiar names, the first words to offer came more easily this time."),
				"system")
		"청렴런":
			run_theme_categories = ["jobs", "health"]
			reputation += 10
			flags["theme_clean_run"] = true
			flags["no_gambling"] = true   # EventManager가 gambling 카테고리 이벤트 차단
			add_log(LocaleManager.ui(
				"✨ 도박판에서 손을 떼기로 했다. 이번에는 일과 몸을 지키는 길만 본다.",
				"✨ He chose to stay away from gambling. This time, he would keep his eyes on work and his own health."),
				"system")
		_:
			_roll_run_theme()

func _init_market_prices():
	for asset in DataRegistry.assets:
		market_prices[asset.get("id", "")] = float(asset.get("initial_price", asset.get("base_price", 10_000.0)))

func advance_calendar() -> bool:
	if is_game_over:
		return false
	finalize_action_axis_week()   # 지난 주를 무엇에 썼는지 정산 (돈 vs 사람)
	turn += 1
	week_of_month += 1
	var month_ended := false
	if week_of_month > 4:
		week_of_month = 1
		month += 1
		month_ended = true
		# 지난 달의 축 배분을 몽타주/월말 요약이 읽을 수 있게 넘기고 새 달을 위해 리셋
		last_month_money_weeks = month_money_weeks
		last_month_human_weeks = month_human_weeks
		month_money_weeks = 0
		month_human_weeks = 0
		if month > 12:
			month = 1
			year += 1
			age += 1
	_tick_active_thought()
	turn_advanced.emit(turn)
	return month_ended

func get_housing_expense() -> float:
	return float(HOUSING_DATA.get(housing, HOUSING_DATA["gosiwon"]).get("expense", 800_000.0))

## The monthly bill shared by HUD pressure, month-end settlement, and the actual
## deduction. Keep housing and variable-rate debt in one read-only contract so
## each surface cannot quietly invent a different safety threshold.
func get_monthly_loan_interest() -> float:
	var total := 0.0
	for product in loans:
		total += float(loans[product]) * get_loan_rate(str(product))
	return maxf(0.0, settle_cash(total))

func get_monthly_required_cash() -> float:
	return get_housing_expense() + get_monthly_loan_interest()

func get_cash_reserve_target() -> float:
	return get_monthly_required_cash() * 3.0

## The 3B-won horizon remains the ending condition, but weekly progress is read
## against the next reachable rung. Cash-poor runs return to bills/reserve even
## when their portfolio is large: invested money cannot pay this month's bill.
func get_financial_rung() -> Dictionary:
	var required_cash: float = maxf(1.0, get_monthly_required_cash())
	var projected_cash: float = float(money) + maxf(0.0, float(monthly_income))
	if projected_cash < required_cash:
		return _make_financial_rung(
			"bills", LocaleManager.ui("이번 달 고정비", "This month's bills"),
			LocaleManager.ui("가용 현금", "Available cash"), projected_cash, 0.0, required_cash)

	var reserve_target: float = get_cash_reserve_target()
	if money < reserve_target:
		return _make_financial_rung(
			"reserve", LocaleManager.ui("3개월 비상금", "Three-month reserve"),
			LocaleManager.ui("현금", "Cash"), money, 0.0, reserve_target)

	var milestones: Array = [
		[3_000_000.0, LocaleManager.ui("첫 저축 300만", "First KRW 3M saved")],
		[8_000_000.0, LocaleManager.ui("원룸 이사 구간", "One-room move range")],
		[20_000_000.0, LocaleManager.ui("종잣돈 2천만", "KRW 20M seed money")],
		[40_000_000.0, LocaleManager.ui("빌라 전세 구간", "Villa jeonse range")],
		[100_000_000.0, LocaleManager.ui("자산 1억", "KRW 100M assets")],
		[130_000_000.0, LocaleManager.ui("아파트 전세 구간", "Apartment jeonse range")],
		[500_000_000.0, LocaleManager.ui("자산 5억", "KRW 500M assets")],
		[1_000_000_000.0, LocaleManager.ui("자산 10억", "KRW 1B assets")],
		[2_000_000_000.0, LocaleManager.ui("자산 20억", "KRW 2B assets")],
		[3_000_000_000.0, LocaleManager.ui("자산 30억 = 강남드림!", "KRW 3B assets = Gangnam Dream!")],
	]
	var total_assets: float = float(get_total_asset_value())
	var previous_target: float = reserve_target
	for milestone in milestones:
		var target := float(milestone[0])
		if total_assets < target:
			return _make_financial_rung(
				"wealth", str(milestone[1]), LocaleManager.ui("자산", "Assets"),
				total_assets, minf(previous_target, target), target)
		previous_target = maxf(previous_target, target)
	return _make_financial_rung(
		"achieved", LocaleManager.ui("자산 30억 = 강남드림!", "KRW 3B assets = Gangnam Dream!"),
		LocaleManager.ui("자산", "Assets"), total_assets, 0.0, GANGNAM_TARGET)

func _make_financial_rung(kind: String, label: String, basis_label: String,
		current: float, origin: float, target: float) -> Dictionary:
	var safe_current := maxf(0.0, current)
	var span := maxf(1.0, target - origin)
	return {
		"kind": kind,
		"label": label,
		"basis_label": basis_label,
		"current": safe_current,
		"origin": origin,
		"target": target,
		"remaining": maxf(0.0, target - safe_current),
		"progress": clampf((safe_current - origin) / span, 0.0, 1.0),
		"ultimate_progress": clampf(get_total_asset_value() / GANGNAM_TARGET, 0.0, 1.0),
	}

func get_housing_info() -> Dictionary:
	return HOUSING_DATA.get(housing, HOUSING_DATA["gosiwon"])

func get_housing_name(housing_id: String = "") -> String:
	var id := housing if housing_id.is_empty() else housing_id
	# `gangnam` is no longer reachable from the current economic ladder, but old
	# saves and ending snapshots can still carry it.  Keep its historical KO/EN
	# presentation exact instead of falling through to the gosiwon row.
	# Keep each Korean source beside its English fallback.  Apart maps can pass a
	# source inventory while still making an unlocalized runtime read too easy.
	var names := {
		"gosiwon": {"name_ko": "고시원", "name_en": "goshiwon"},
		"oneroom": {"name_ko": "원룸", "name_en": "one-room studio"},
		"villa": {"name_ko": "빌라 전세", "name_en": "villa jeonse"},
		"apartment": {"name_ko": "아파트 전세", "name_en": "apartment jeonse"},
		"gangnam": {"name_ko": "강남 아파트", "name_en": "Gangnam apartment"},
	}
	var row: Dictionary = names.get(id, {})
	var fallback_ko := str(HOUSING_DATA.get(
		id, HOUSING_DATA["gosiwon"]).get("name", id))
	return LocaleManager.ui(
		str(row.get("name_ko", fallback_ko)), str(row.get("name_en", id)))

func get_housing_display_name(housing_id: String = "") -> String:
	var id := housing if housing_id.is_empty() else housing_id
	var names := {
		"gosiwon": {"name_ko": "고시원", "name_en": "Goshiwon Room"},
		"oneroom": {"name_ko": "원룸", "name_en": "One-room Studio"},
		"villa": {"name_ko": "빌라 전세", "name_en": "Villa Jeonse"},
		"apartment": {"name_ko": "아파트 전세", "name_en": "Apartment Jeonse"},
		"gangnam": {"name_ko": "강남 아파트", "name_en": "Gangnam Apartment"},
	}
	var row: Dictionary = names.get(id, {})
	var fallback_ko := str(HOUSING_DATA.get(
		id, HOUSING_DATA["gosiwon"]).get("name", id))
	return LocaleManager.ui(
		str(row.get("name_ko", fallback_ko)),
		str(row.get("name_en", id.capitalize())))

## 결혼 완료 플래그에서만 계산하는 표현 전용 공동 주거 계약.
## 제안/약혼 상태를 결혼으로 앞당기지 않고, 이혼한 저장은 즉시 원래 경제 주거로 돌아간다.
func uses_daeun_shared_home_presentation() -> bool:
	return bool(flags.get("arc_daeun_wedding_day_seen", false)) \
			and not bool(flags.get("daeun_divorced", false))

## The ceremony is a decision, not the guest list, proposal or an ending ID.
## Old slots can retain the wedding night but lack a dated choice.
func uses_jiyeon_shared_home_presentation() -> bool:
	if uses_daeun_shared_home_presentation(): return false
	if not is_same(flags.get("arc_jiyeon_wedding_gap_seen"), true) \
			and not is_same(flags.get("arc_jiyeon_wedding_night_seen"), true):
		return false
	var day: Variant = story_facts.get("scenes", {}).get(VISITS.WEDDING, {}).get("last_week")
	if day != null and (typeof(day) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(day) \
			or day != int(day) or day < 1 or day > turn):
		return false
	return VISITS.jiyeon_status() == "together"

func uses_shared_home_presentation() -> bool:
	return uses_daeun_shared_home_presentation() or uses_jiyeon_shared_home_presentation()

## 빈 문자열은 소비자가 기존 housing 기반 배경 해석을 그대로 사용하라는 뜻이다.
func get_presentation_home_background_id() -> String:
	if uses_jiyeon_shared_home_presentation(): return JIYEON_SHARED_HOME_BACKGROUND_ID
	return DAEUN_SHARED_HOME_BACKGROUND_ID \
			if uses_daeun_shared_home_presentation() else ""

## 생활음 분류용 ID다. 경제 계산은 이 값을 읽지 않는다.
func get_presentation_home_ambience_housing_id() -> String:
	if uses_jiyeon_shared_home_presentation(): return JIYEON_SHARED_HOME_AMBIENCE_HOUSING_ID
	return DAEUN_SHARED_HOME_AMBIENCE_HOUSING_ID \
			if uses_daeun_shared_home_presentation() else housing

func get_presentation_home_name() -> String:
	if uses_jiyeon_shared_home_presentation(): return preload("res://systems/LifePaths.gd").line("jiyeonHome")
	if uses_daeun_shared_home_presentation():
		return LocaleManager.ui(
			"다은과 사는 작은 서울 신혼집",
			"small Seoul newlywed home with Daeun")
	return get_housing_name()

## HUD·상태 카드용 짧은 표시명. 문장 속 서술형 이름과 분리해 기존 EN 표기를 보존한다.
func get_presentation_home_display_name() -> String:
	if uses_jiyeon_shared_home_presentation(): return preload("res://systems/LifePaths.gd").line("jiyeonHomeShort")
	if uses_daeun_shared_home_presentation():
		return LocaleManager.ui("다은과 사는 신혼집", "Shared Home with Daeun")
	return get_housing_display_name()

## Read-only. Only the difference changes hands and the deposit remains an asset.
func next_housing_quote() -> Dictionary:
	var next_id := str(get_housing_info().get("next", ""))
	if next_id.is_empty(): return {}
	var target: Dictionary = HOUSING_DATA[next_id]
	var returned := housing_deposit(housing)
	var total := housing_deposit(next_id)
	var due := total - returned
	return {"id":next_id, "deposit":total, "returned":returned, "due":due,
		"balance":roundi(money), "after":roundi(money) - due,
		"monthly":int(target.expense), "required_cash":int(target.req_cash)}

func can_upgrade_housing() -> bool:
	var quote := next_housing_quote()
	return not quote.is_empty() and money >= quote.required_cash

## 이사 직전, 획득 순서가 가장 오래된 유물 하나를 선택 비트에 예약한다.
## inventory 배열은 획득 순서를 보존하므로 별도 시각/턴 카운터를 만들지 않는다.
func prepare_housing_keepsake() -> String:
	if not can_upgrade_housing() or flags.get("arc_housing_keepsake_seen", false):
		return ""
	var pending_id := str(flags.get("pending_housing_keepsake_id", ""))
	if pending_id != "" and has_item(pending_id):
		return pending_id
	flags.erase("pending_housing_keepsake_id")
	for owned in inventory:
		var item_id := str(owned.get("id", ""))
		if item_id.begins_with("artifact_") and int(owned.get("quantity", 0)) > 0:
			flags["pending_housing_keepsake_id"] = item_id
			return item_id
	return ""

func get_pending_housing_keepsake_name() -> String:
	var item_id := str(flags.get("pending_housing_keepsake_id", ""))
	var item: Dictionary = DataRegistry.get_item(item_id)
	return str(item.get("name", item_id))

## StoryMode의 보존/처분 선택이 끝나는 순간, 사용자가 원래 요청했던 이사를 완료한다.
func resolve_housing_keepsake(decision: String) -> Dictionary:
	var item_id := str(flags.get("pending_housing_keepsake_id", ""))
	if item_id == "" or not has_item(item_id) or decision not in ["keep", "leave"]:
		return {"success": false, "message": LocaleManager.ui("남겨 둔 유물을 찾을 수 없습니다.", "The selected keepsake could not be found.")}
	var result := upgrade_housing()
	if not result.get("success", false):
		flags.erase("arc_housing_keepsake_seen")
		return result
	if decision == "leave":
		remove_item(item_id, 1)
	flags.erase("pending_housing_keepsake_id")
	return result

func upgrade_housing() -> Dictionary:
	var quote := next_housing_quote()
	if quote.is_empty():
		return {"success": false, "message": LocaleManager.ui("이미 최고 등급 주거입니다.", "You already have the best available housing.")}
	if money < quote.required_cash:
		var message := preload("res://systems/LifePaths.gd").line("moveShort") % [
			LocaleManager.format_whole_won(quote.required_cash),
			LocaleManager.format_whole_won(ceili(quote.required_cash - money))]
		return {"success": false, "message": message}
	var current_id := housing
	var next_id: String = quote.id
	var next_info: Dictionary = HOUSING_DATA[next_id]
	add_money(-quote.due)
	housing = next_id
	fixed_expense = get_housing_expense()
	flags["housing_moved_once"] = true
	add_log(LocaleManager.ui("이사 %s → %s · 새 보증금 %s · 추가 납부 %s", "%s → %s · New deposit %s · Paid today %s") % [
		get_housing_name(current_id), get_housing_name(next_id),
		LocaleManager.format_whole_won(quote.deposit), LocaleManager.format_whole_won(quote.due)
	], "system")
	stats_changed.emit()
	return {"success": true, "housing": next_info}

func get_payable_job_salary() -> float:
	var full_month := float(current_job.get("effective_salary", current_job.get("base_salary", 0.0)))
	var proportion: float = clampf(float(current_job.get("pending_first_paycheck_ratio", 1.0)), 0.0, 1.0)
	return full_month * proportion


func get_monthly_payable_income() -> float:
	if not current_job.has("pending_first_paycheck_ratio"):
		return float(monthly_income)
	var full_month := float(current_job.get("effective_salary", current_job.get("base_salary", 0.0)))
	return maxf(0.0, float(monthly_income) - full_month + get_payable_job_salary())

func apply_monthly_pressure():
	fixed_expense = get_housing_expense()
	var loan_interest: float = get_monthly_loan_interest()
	var required_cash: float = float(fixed_expense) + loan_interest
	var reserve_target: float = required_cash * 3.0
	var payable_income := get_monthly_payable_income()
	add_money(payable_income - fixed_expense)
	# Mid-month hires may author an explicit first-pay ratio. The normal
	# monthly salary remains visible in the job UI; only this first deposit is
	# prorated, then the marker is consumed before the next month.
	if not current_job.is_empty() \
			and current_job.has("pending_first_paycheck_ratio"):
		current_job.erase("pending_first_paycheck_ratio")
	# 첫 월급 수령 플래그 — 투자 기능 잠금 해제 트리거
	if payable_income > 0 and not flags.get("has_received_paycheck", false):
		flags["has_received_paycheck"] = true
		if get_payable_job_salary() > 0.0:
			add_log(LocaleManager.ui("💳 첫 월급이 통장에 들어왔다. 이제 투자를 시작할 수 있다.", "💳 Your first paycheck hit the account. Investing is now available."), "job")

	# ── 대출 이자 — 빚은 숨만 쉬어도 매달 나간다 (변동금리: 현재 등급 기준) ──
	if loan_interest > 0.0:
		add_settled_cash(-loan_interest)
		modify_stat("mental", -1)
		add_log(LocaleManager.ui(
			"🏦 대출 이자 %s 납부 (원금 %s, 신용 %d등급).",
			"🏦 Loan interest paid: %s (principal %s, credit grade %d)."
		) % [format_money(loan_interest), format_money(get_loan_total()), get_credit_grade()], "money")

	# ── 서울살이 기본 압박 (난이도별 계수) ───────────────────────────
	var diff_data: Dictionary = get_difficulty_data()
	modify_stat("health", int(diff_data.get("pressure_health", -2)))
	modify_stat("mental", int(diff_data.get("pressure_mental", -3)))

	# ── 주거 패시브 + 거주 기간 추적 ────────────────────────────────
	housing_months[housing] = housing_months.get(housing, 0) + 1
	match housing:
		"gosiwon":
			modify_stat("mental", -1)
			modify_stat("mental", -1)
			if randf() < 0.25:
				add_log(LocaleManager.ui("🏚 고시원 생활: 옆방 소음, 공용 화장실... 정신이 갉아먹힌다.", "🏚 Goshiwon life: next-room noise, shared bathrooms... it wears down the mind."), "event")
		"villa", "apartment":
			modify_stat("mental", 1)  # 더 나은 주거 = 삶의 질 ↑

	# ── 인연 패시브 — 깊어진 관계가 서울살이의 바닥을 받쳐준다 ──────
	# (아크 보상은 엔딩 분기가 아니라 런 중 유지비 절감으로 환류)
	if get_cast_stage("father") in ["reconciled", "connected", "hopeful", "close"]:
		modify_stat("mental", 1)
		if randf() < 0.18:
			add_log(LocaleManager.ui("📞 아버지와 짧은 통화. 별 말은 없었지만 바닥이 생긴 기분이다.", "📞 A short call with Dad. Not much was said, but it felt like finding solid ground."), "relationship")
	if get_cast_stage("jiyeon") in ["honest_together", "lover"] \
			or get_cast_stage("daeun") in ["lover", "together", "close"]:
		modify_stat("mental", 1)
		if randf() < 0.18:
			add_log(LocaleManager.ui("💬 잠들기 전 주고받은 메시지 몇 줄이 하루를 닫아준다.", "💬 A few messages before sleep help close the day."), "relationship")
	if get_cast_stage("sangchul") in ["trusted", "mentoring", "guardian"] and turn % 4 == 0:
		modify_stat("investment_skill", 1)
		add_log(LocaleManager.ui("🏢 임상철의 지나가는 말들이 어느새 감각이 되고 있다.", "🏢 Im Sangchul's offhand comments are slowly becoming instinct."), "relationship")

	# ── 칭호 조건 플래그 자동 추적 ───────────────────────────────
	if money < 0:
		flags["was_broke_once"] = true
	if turn % 4 == 0 and _full_story_run():
		_record_month_end_credit()
	if mental <= 15:
		flags["reached_max_stress"] = true
	if monthly_income == 0:
		flags["unemployed_months"] = flags.get("unemployed_months", 0) + 1

	# 무직이면 정신/스트레스 추가 압박
	if monthly_income == 0:
		modify_stat("mental", -2)
		add_log(LocaleManager.ui("💸 수입이 없다. 통장 잔고가 줄어가는 게 느껴진다.", "💸 No income. You can feel the account balance shrinking."), "event")


	# ── 중독 단계별 월간 압박 ────────────────────────────────────
	if addiction_tendency >= 70:
		modify_stat("mental", -2)
		if randf() < 0.5:
			add_log(LocaleManager.ui("🎰 '딱 한 번만 더.' 그 생각이 오늘도 머릿속을 맴돌았다.", "🎰 'Just one more.' The thought circled your head again today."), "event")
	elif addiction_tendency >= 50:
		modify_stat("mental", -1)
		if randf() < 0.4:
			add_log(LocaleManager.ui("🎰 다음 판이 자꾸 눈에 밟힌다.", "🎰 The next hand keeps pulling at your attention."), "event")

	# ── 전문화 성향 월간 패시브 (3~5턴마다 소량 누적) ─────────────
	if flags.get("spec_elite", false) and turn % 3 == 0:
		work_performance = mini(work_performance + 1, 100)
	if flags.get("spec_social_climber", false) and turn % 5 == 0:
		modify_stat("social_skill", 1)
	if flags.get("spec_quant", false) and turn % 4 == 0:
		modify_stat("investment_skill", 1)
	if flags.get("spec_speculator", false):
		modify_hidden_stat("gambling_tendency", 1)
	if flags.get("spec_tech_founder", false) and turn % 5 == 0:
		modify_stat("luck", 1)
	if flags.get("spec_social_entrepreneur", false) and turn % 4 == 0:
		modify_stat("reputation", 1)

	# 현금 위기 — 취업 여부가 아니라 실제 청구서 완충으로 안전을 판정한다.
	# 한 달치도 없으면 위기, 세 달치 미만은 작은 정신 마모를 남긴다.
	var reserve_band := "safe"
	if money < 0:
		reserve_band = "negative"
		modify_stat("mental", -4)
		add_log(LocaleManager.ui("🆘 잔고가 마이너스다. 이러다 진짜 쫓겨난다.", "🆘 Your balance is negative. At this rate, you could really get pushed out."), "money")
	elif money < required_cash:
		reserve_band = "uncovered"
		modify_stat("mental", -2)
		add_log(LocaleManager.ui(
			"😰 잔고가 다음 달 고정비 %s보다 적다.",
			"😰 Your balance is below next month's fixed bills of %s.") % format_money(required_cash), "money")
	elif money < reserve_target:
		reserve_band = "thin"
		modify_stat("mental", -1)
	var previous_reserve_band := str(flags.get("cash_reserve_band", ""))
	# A garment acquired during married life persists through later drawdowns.
	if reserve_band == "safe" and flags.get("arc_daeun_wedding_night_seen", false):
		if int(flags.get("daeun_last_comfortable_month", -100)) == turn - 4:
			flags["daeun_anniversary_outfit"] = true
		flags["daeun_last_comfortable_month"] = turn
	flags["cash_reserve_band"] = reserve_band
	if reserve_band != previous_reserve_band:
		if reserve_band == "thin":
			add_log(LocaleManager.ui(
				"비상금이 아직 고정비 3개월치에 닿지 않았다.",
				"The cash reserve still falls short of three months of fixed bills."), "money")
		elif reserve_band == "safe" and not previous_reserve_band.is_empty():
			add_log(LocaleManager.ui(
				"고정비 3개월치가 현금으로 남았다. 이제야 한 달을 잃어도 즉시 무너지지 않는다.",
				"Three months of fixed bills now remain in cash. Losing one month no longer means immediate collapse."), "money")

	check_game_over()

func is_expression_choice(choice: Variant) -> bool:
	return choice is Dictionary \
		and str((choice as Dictionary).get(
			"choice_kind", "")).strip_edges().to_lower() == "expression"

## Cash is persisted and displayed in whole won. The ledger owns one explicit
## nearest-won rule independent of the caller: exact half-won values move away
## from zero.
func settle_cash(value: float) -> float:
	if not is_finite(value):
		push_error("Cannot settle non-finite cash: %s" % str(value))
		return 0.0
	return floor(value + 0.5) if value >= 0.0 else ceil(value - 0.5)


## Returns the exact whole-won stake an authored opportunity can commit from a
## supplied balance. A fixed-cost opportunity must also be affordable; ratio
## opportunities are bounded by the non-negative projected cash.
func opportunity_stake_for_cash(opp: Dictionary, cash: float) -> float:
	var available_cash := maxf(0.0, settle_cash(cash))
	var raw_stake := float(opp.get("cost", 0.0))
	if opp.has("stake_ratio"):
		raw_stake = available_cash * float(opp.get("stake_ratio", 0.0))
	var stake := settle_cash(raw_stake)
	if stake < 1.0 or stake > available_cash:
		return 0.0
	return stake


func opportunity_stake(opp: Dictionary) -> float:
	return opportunity_stake_for_cash(opp, float(money))


func opportunity_available(opp: Dictionary) -> bool:
	return opportunity_stake(opp) >= 1.0


func _projected_choice_cash(choice: Dictionary) -> float:
	var effects: Variant = choice.get("effects", {})
	var cash_delta := 0.0
	if effects is Dictionary:
		cash_delta = float((effects as Dictionary).get("money", 0.0))
	return settle_cash(float(money)) + settle_cash(cash_delta)


func _opportunity_choice_available(choice: Dictionary) -> bool:
	var raw_opportunity: Variant = choice.get("opportunity", {})
	if not raw_opportunity is Dictionary \
			or (raw_opportunity as Dictionary).is_empty():
		return false
	return opportunity_stake_for_cash(
		raw_opportunity as Dictionary, _projected_choice_cash(choice)) >= 1.0


const JAEHYUK_CHOICE_FACT_FLAGS := [
	"jaehyuk_reported", "took_high_road", "jaehyuk_exploited",
	"jaehyuk_partnered", "jaehyuk_scammed", "jaehyuk_trusted_fully", "jaehyuk_partial", "jaehyuk_refused",
]
# These invitations also run on the friendship path. Their "close" effect
# is a floor for a friend, not a breakup for a couple.
const DAEUN_SHARED_INVITATIONS := {
	"arc_daeun_05_together": [0, 1],
	"arc_daeun_year3_together": [0, 1, 2],
	"arc_daeun_year4_together": [0],
}
const DAEUN_CHOICE_SEPARATION_FLAGS := [
	"daeun_let_her_go", "daeun_breakup_accepted", "daeun_breakup_begged",
	"daeun_let_drift", "daeun_asked_finally", "daeun_romance_blocked",
	"daeun_divorced", "arc_daeun_year3_apart_seen", "arc_daeun_ghost_seen",
	"arc_daeun_year5_apart_seen",
]
const SANGCHUL_REFERRAL_CLOSURE_FLAGS := [
	"sangchul_reported", "sangchul_cut_ties", "sangchul_quietly_distanced",
]


func _story_choice_fact_available(event: Dictionary, choice: Dictionary) -> bool:
	if not DataRegistry.STORY_FACT_SLOTS.has(event.get("id", "")):
		return not choice.has("requires_story_fact")
	if DataRegistry.story_choice_fact_index(event, choice) < 0:
		return false
	var marker: String = choice.get("requires_story_fact", "")
	if marker.is_empty():
		return true
	if marker in ["sangchul_referral_open", "sangchul_referral_closed"]:
		var referral_closed := false
		for flag_id: String in SANGCHUL_REFERRAL_CLOSURE_FLAGS:
			var value: Variant = flags.get(flag_id, false)
			if not value is bool:
				return false
			if value:
				referral_closed = true
		return referral_closed if marker == "sangchul_referral_closed" else not referral_closed
	if marker == "daeun_together":
		if not flags.get("daeun_romance_started", false) is bool:
			return false
		for flag_id: String in DAEUN_CHOICE_SEPARATION_FLAGS:
			if not flags.get(flag_id, false) is bool or flags.get(flag_id, false):
				return false
		return flags.get("daeun_romance_started", false)
	# A malformed known history is not evidence that no history exists.
	for flag_id: String in JAEHYUK_CHOICE_FACT_FLAGS:
		if not flags.get(flag_id, false) is bool:
			return false
	var reported: bool = flags.get("jaehyuk_reported", false) or flags.get("took_high_road", false)
	var used_network: bool = flags.get("jaehyuk_exploited", false) or flags.get("jaehyuk_partnered", false)
	var scenes: Dictionary = story_facts.get("scenes", {})
	var counter: Variant = scenes.get("arc_jaehyuk_04b_counter", {}).get("choice")
	if counter != null:
		reported = counter == 0
		used_network = counter == 1 or counter == 2
	var pitch: Variant = scenes.get("arc_jaehyuk_03_pitch", {}).get("choice")
	var paid: bool = pitch == 0 or pitch == 1
	if pitch == null and not flags.get("jaehyuk_refused", false):
		# Saves predating scene receipts keep the transfer or its victim follow-up.
		paid = flags.get("jaehyuk_trusted_fully", false) or flags.get("jaehyuk_partial", false) or flags.get("jaehyuk_scammed", false)
	match marker:
		"jaehyuk_reported":
			return reported
		"jaehyuk_used":
			return used_network
		"jaehyuk_victim":
			return paid
		"jaehyuk_unknown":
			return not reported and not used_network and not paid
	return false


## The authored hospital transfer is a cash payment, not an opportunity or
## monthly bill. Keep its existing amount and receipt, and never charge an
## already-paid save again. Other events retain their historical cash rules.
func _chapter4_bill_payment_available(event: Dictionary, choice: Dictionary) -> bool:
	if not YEAR_FOUR.is_hospital_bill(event):
		return true
	var choices: Variant = event.get("choices", [])
	if not choices is Array or choices.size() != 3 or not choices.has(choice):
		return false
	if choice != choices[0]:
		return true
	if not is_same(choice, choices[0]):
		return false
	var effects: Variant = choice.get("effects", {})
	if not effects is Dictionary or effects.size() != 1 \
			or typeof(effects.get("money")) not in [TYPE_INT, TYPE_FLOAT] \
			or float(effects.get("money")) != -YEAR_FOUR.HOSPITAL_BILL:
		return false
	if choice.get("choice_kind", "") != "decision" \
			or choice.get("flags", []) != ["arc_y4_bill_night_seen",
				"arc_y4_bill_chose_payment", "father_care_left_open"]:
		return false
	return _chapter4_bill_open() and float(money) >= YEAR_FOUR.HOSPITAL_BILL


func chapter4_bill_shortfall(event: Dictionary) -> int:
	if not YEAR_FOUR.is_hospital_bill(event) or not _chapter4_bill_open():
		return 0
	return maxi(0, YEAR_FOUR.HOSPITAL_BILL - int(money))


func _chapter4_bill_open() -> bool:
	for outcome in ["arc_y4_bill_night_seen", "arc_y4_bill_chose_payment",
			"arc_y4_bill_chose_body_care", "arc_y4_bill_chose_father_care"]:
		var selected: Variant = flags.get(outcome, false)
		if not selected is bool or selected:
			return false
	if typeof(money) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var cash := float(money)
	return is_finite(cash) and floor(cash) == cash


## Authored story actions reuse the same inclusive thresholds as event routing.
func story_choice_condition_blocked(choice: Dictionary) -> bool:
	choice = YEAR_FOUR.dinner_requirement(choice)
	if not choice.has("conditions") or not _full_story_run():
		return false
	var conditions: Variant = choice.get("conditions")
	return not conditions is Dictionary or not EventManager._check_conditions(conditions)


## Single pure availability contract for authored choice exposure and commit.
## The fallback marker belongs to a separate, state-free choice and appears
## only when every opportunity sibling is unfunded. This preserves original
## choice indices and lets legacy one-choice saves exit without a free roll.
func choice_available(event: Variant, choice: Variant) -> bool:
	if not event is Dictionary or not choice is Dictionary:
		return false
	var event_id := str(event.get("id", ""))
	if DataRegistry.is_archived_property_execution(event_id) or ((event_id in FOUNDER_CONTRACT.WEEKS.values() or _r3_story_event(event_id) or CAREER_CONTRACT.owns(event_id)) and not chapter5_finale_ingress_available(event_id)):
		return false
	var authored: Dictionary = choice
	const THIRD := preload("res://systems/YearThreeFilm.gd")
	if event_id == THIRD.NEWS and flags.get(THIRD.PRICE_READY,false) and "sangchul_news_told_father" in authored.get("flags",[]):
		return false
	if event_id.begins_with("arc_y2_twenty_"):
		return YEAR_TWO.twenty_available(event, authored)
	if event_id.begins_with("arc_y2_fee_"):
		return YEAR_TWO.fee_choice_available(event, authored)
	if event_id == preload("res://systems/YearOneFilm.gd").ROOM_VIEWING:
		var index: int = event.get("choices", []).find(authored)
		if flags.get("arc_y1_room_viewing_seen", false) or index not in [0, 1, 2]:
			return false
		if index == 1:
			return true
		if housing != "gosiwon" or uses_shared_home_presentation() or not can_upgrade_housing():
			return false
		if index == 2 and not preload("res://systems/YearOneFilm.gd").room_offer():
			return false
		return money >= int(next_housing_quote().due) - int(authored.get("effects", {}).get("money", 0))
	if event_id == preload("res://systems/CareerLife.gd").WEDDING and int(authored.get("effects", {}).get("money", 0)) < 0:
		return money >= -int(authored.effects.money)
	if event_id == YEAR_FIVE.WEDDING and not event.has("late_story") and int(authored.get("effects", {}).get("money", 0)) < 0:
		var quote := YEAR_FIVE.wedding_quote(authored)
		return quote.gap == 0 or quote.product != ""
	if event_id == YEAR_FIVE.APPLY and event.choices.find(choice) == 2 and YEAR_FIVE.filed_condition() in ["cap", "review"]:
		return false
	if event_id in YEAR_FOUR.BOTTOM and "chose_deeper" in authored.get("flags", []):
		return YEAR_FOUR.stake(authored) > 0
	if event_id == YEAR_TWO.LOSS and (choice.has("market_sell") or choice.has("market_buy")):
		if YEAR_TWO.instrument().is_empty() or (choice.has("market_buy") and money < YEAR_TWO.BUDGET):
			return false
	if event.get("id") == "story_startup_bank_offer" and authored.get("follow_up_event") == "startup_opportunity":
		return can_finance_startup()
	if event.get("id") == "drama_startup_offer" and "joined_startup" in authored.get("flags", []) \
			and _full_story_run() and (current_job.is_empty() or flags.get("joined_startup", false)):
		return false
	if story_choice_condition_blocked(authored):
		return false
	if not _chapter4_bill_payment_available(event, authored):
		return false
	if not _story_choice_fact_available(event, authored):
		return false
	var required_item := str(authored.get("requires_item", ""))
	if not required_item.is_empty() and not has_item(required_item):
		return false
	if authored.has("opportunity_unavailable_fallback"):
		var fallback_marker: Variant = authored.get(
			"opportunity_unavailable_fallback", false)
		if not fallback_marker is bool or not bool(fallback_marker):
			return false
		var fallback_keys := [
			"text", "result_text", "opportunity_unavailable_fallback",
		]
		if authored.keys().any(func(key):
			return str(key) not in fallback_keys):
			return false
		var event_choices: Variant = (event as Dictionary).get("choices", [])
		if not event_choices is Array:
			return false
		var found_opportunity := false
		for sibling_value in event_choices as Array:
			if not sibling_value is Dictionary:
				continue
			var sibling: Dictionary = sibling_value
			var sibling_opportunity: Variant = sibling.get("opportunity", {})
			if not sibling_opportunity is Dictionary \
					or (sibling_opportunity as Dictionary).is_empty():
				continue
			found_opportunity = true
			var sibling_required_item := str(
				sibling.get("requires_item", ""))
			if not sibling_required_item.is_empty() \
					and not has_item(sibling_required_item):
				continue
			if _opportunity_choice_available(sibling):
				return false
		return found_opportunity
	var raw_opportunity: Variant = authored.get("opportunity", {})
	if raw_opportunity is Dictionary \
			and not (raw_opportunity as Dictionary).is_empty():
		return _opportunity_choice_available(authored)
	return true


func apply_choice(event, authored_choice) -> bool:
	if not choice_available(event, authored_choice):
		return false
	const DOOR := preload("res://systems/FamilyDoor.gd")
	const DEADLINE := preload("res://systems/JaehyukDeadline.gd")
	const WEEKEND := preload("res://systems/DaeunWeekend.gd")
	const PICNIC := preload("res://systems/HanRiverPicnic.gd")
	const LATE_STORY := preload("res://systems/LateStory.gd")
	if event.has("late_story") or LATE_STORY.owns(event.get("id","")):
		if not LATE_STORY.can_commit(event,authored_choice,LocaleManager.language):
			return false
	const LAST_COIN := preload("res://systems/LastCoin.gd")
	if event.has("last_coin") or LAST_COIN.owns(event.get("id","")):
		if not LAST_COIN.can_commit(event,authored_choice,LocaleManager.language):
			return false
	const FIRST_DAY := preload("res://systems/FirstDay.gd")
	if event.has("first_day") or FIRST_DAY.owns(event.get("id","")):
		if not FIRST_DAY.can_commit(event,authored_choice,LocaleManager.language):
			return false
	const CHANGWON := preload("res://systems/Changwon.gd")
	if event.has("changwon") or CHANGWON.owns(event.get("id","")):
		if not CHANGWON.can_commit(event,authored_choice,LocaleManager.language):
			return false
	const NIGHT_DOOR := preload("res://systems/Door212.gd")
	if event.has("door212") or NIGHT_DOOR.owns(event.get("id","")):
		if not NIGHT_DOOR.can_commit(event,authored_choice,LocaleManager.language):
			return false
	const THREE := preload("res://systems/ThreePaths.gd")
	if event.has("three_paths") or THREE.owns(event.get("id","")):
		if not THREE.can_commit(event,authored_choice,LocaleManager.language):
			return false
	const ARRIVAL := preload("res://systems/FirstArrival.gd")
	if event.has("arrival") or ARRIVAL.owns(event.get("id","")):
		if not ARRIVAL.can_commit(event,authored_choice,LocaleManager.language):
			return false
	const GUARANTOR := preload("res://systems/GuarantorStory.gd")
	if event.has("guarantor") or GUARANTOR.owns(event.get("id","")):
		if not GUARANTOR.can_commit(event,authored_choice,LocaleManager.language):
			return false
	if event.has("picnic") or event.get("id") == PICNIC.ID:
		if not PICNIC.can_commit(event,authored_choice,LocaleManager.language):
			return false
	if event.has("weekend") or event.get("id") == WEEKEND.SCENE.ID:
		if not WEEKEND.can_commit(event, authored_choice, LocaleManager.language):
			return false
	if event.has("deadline") or event.get("id") in DEADLINE.SCENE.EPISODE:
		if not DEADLINE.can_commit(event, authored_choice, LocaleManager.language):
			return false
	if event.has("family_door") or event.has("family_choice") or event.get("id") in DOOR.H.ORDER:
		if not DOOR.can_commit(event, authored_choice, LocaleManager.language):
			return false
	if str(event.get("id", "")).begins_with("arc_y2_fee_") and not YEAR_TWO.fee_can_commit(event.id):
		return false
	const AUTUMN := preload("res://systems/AutumnMeetings.gd")
	if event.has("autumn_answers") or str(event.get("id", "")).begins_with("arc_y2_autumn_"):
		if not AUTUMN.new().can_commit(event, authored_choice, LocaleManager.language):
			return false
	if event.has("trip_replies") and not preload("res://systems/JeongseonVisit.gd").can_commit(event, authored_choice):
		return false
	if event.has("reunion_replies"):
		const NIGHT := preload("res://systems/BarracksReunion.gd")
		if event.id != NIGHT.FIRST or authored_choice.get("scene_prompt", false) \
				or str(event.reunion_replies).length() != NIGHT.LAST or not NIGHT.valid(str(event.reunion_replies)) \
				or not NIGHT.receipt().is_empty() or NIGHT.recorded():
			return false
	const LOCKER := preload("res://systems/FirstLocker.gd")
	if event.has("locker_step"):
		if authored_choice.get("locker_prompt", false) or event.locker_step == "amount" \
				or not LOCKER.receipt(event.id).is_empty():
			return false
		if event.locker_step == "signed":
			var paid := int(authored_choice.get("locker_amount", -1))
			if paid < 0 or paid > mini(LOCKER.LIMIT, maxi(0, floori(money))) \
					or paid != -int(authored_choice.get("effects", {}).get("money", 1)):
				return false
	var choice: Dictionary = authored_choice
	# Persist the authored option identity beside its localized prose. StoryMode
	# result pages are observations of an already-applied choice; on reload this
	# index prevents a damaged resume context from splicing another option's
	# result text onto the state written by the original option.
	var receipt_choice_index := -1
	var raw_authored_choices: Variant = event.get("choices", [])
	if raw_authored_choices is Array:
		for authored_index in range((raw_authored_choices as Array).size()):
			var raw_candidate: Variant = \
				(raw_authored_choices as Array)[authored_index]
			if is_same(raw_candidate, authored_choice):
				receipt_choice_index = authored_index
				break
		if receipt_choice_index < 0:
			for authored_index in range((raw_authored_choices as Array).size()):
				if (raw_authored_choices as Array)[authored_index] \
						== authored_choice:
					receipt_choice_index = authored_index
					break
	# Expression choices only shape the current conversation. They must leave
	# the complete serialized run state untouched, including event counters,
	# logs, deferred callbacks, flags, and every stat/relationship surface.
	if str(event.get("id", "")) in FOUNDER_CONTRACT.WEEKS.values() and receipt_choice_index < 0:
		return false
	if CAREER_CONTRACT.owns(str(event.get("id", ""))) and receipt_choice_index not in [0, 1, 2]:
		return false
	if is_expression_choice(choice):
		return true
	# Early repeat saves already received the introduction's stat changes.
	# Preserve them and only register the actual meeting and chosen facts.
	if event.get("id") == "arc_daeun_01_meet" and turn == 35 \
			and preload("res://systems/YearOneFilm.gd").legacy_shop_choice():
		choice = choice.duplicate()
		choice["effects"] = {}
		choice["cast_effects"] = {"daeun": {"met": true}}
	# Applying a choice can change its flags before its read receipt is closed.
	# Verify the calendar owner while both sides of that receipt still agree.
	var market_owner_at_choice_start: bool = choice.get("market_buy") is Dictionary \
			and _full_story_run() and bool(load("res://systems/FullStoryFlow.gd").valid_session())
	var workday_employed: bool = event.get("id") == YEAR_THREE.THREE_YEAR and receipt_choice_index == 2 and not str(current_job.get("id", "")).is_empty()
	if workday_employed:
		choice = choice.duplicate()
		choice.result_text = YEAR_THREE.workday_text(str(choice.result_text), true)
	var offer_phone_choice: bool = event.get("id") == YEAR_TWO.OFFER and receipt_choice_index in [1, 2]
	var offer_had_number: bool = offer_phone_choice and YEAR_TWO.FILM.shared_number()
	var loss_choice_label := ""
	if event.get("id") == YEAR_TWO.LOSS:
		loss_choice_label = YEAR_TWO.choice_text(YEAR_TWO.LOSS, receipt_choice_index, str(choice.get("text", "")))
		if receipt_choice_index == 1 and YEAR_TWO.instrument().is_empty():
			# A quote may recover, or the last position may be sold before resuming.
			# Dismissing the stale offer must not earn a held-through-loss callback.
			choice = choice.duplicate()
			choice["effects"] = {}
			choice["flags"] = ["arc_invest_first_loss_seen"]
	var contract_terms := {}
	var terms_index: int = -1 if event.has("three_paths") else YEAR_FOUR.contract_index(str(event.get("id", "")), receipt_choice_index)
	if terms_index >= 0:
		contract_terms = YEAR_FOUR.terms(terms_index)
	if not contract_terms.is_empty() or (event.get("id") in YEAR_FOUR.BOTTOM and receipt_choice_index == 2):
		choice = choice.duplicate(true)
		choice.text = YEAR_FOUR.choice_text(event, receipt_choice_index, choice.text)
		if not contract_terms.is_empty():
			choice.result_text = YEAR_FOUR.contract_result(event.id, choice.result_text, contract_terms)
		else:
			choice.effects.money = -YEAR_FOUR.stake(authored_choice)
	var cash_before_choice: float = money
	var deposit_before_choice := housing_deposit(housing)
	var id := str(event.get("id", ""))
	var room_offer := false
	if id == preload("res://systems/YearOneFilm.gd").ROOM_VIEWING:
		room_offer = preload("res://systems/YearOneFilm.gd").room_offer()
		choice = choice.duplicate()
		choice.result_text = preload("res://systems/YearOneFilm.gd").room_result(receipt_choice_index, choice.result_text, room_offer)
	# The goodbye choice itself can end the relationship. Bind the spoken
	# register before applying effects and preserve it only on a valid receipt.
	var speech: String = JIYEON_SPEECH.live(id) if receipt_choice_index >= 0 and not event.get("legacy_ticket", false) else ""
	if not speech.is_empty():
		choice = JIYEON_SPEECH.spoken_choice(id, receipt_choice_index, choice, speech)
	var payment := {}
	if id in ["recovery_relapse_test", "recovery_one_month_clean"] and _full_story_run():
		choice = choice.duplicate(true)
		choice.result_text = YEAR_FIVE.result(id, receipt_choice_index, choice.result_text)
	if id in [YEAR_FIVE.WEDDING, YEAR_FIVE.OFFER, YEAR_FIVE.FILE, YEAR_FIVE.APPLY] and not event.has("late_story"):
		choice = choice.duplicate(true)
		choice.text = YEAR_FIVE.quoted_choice(event, receipt_choice_index, choice.text)
		if id == YEAR_FIVE.FILE or id == YEAR_FIVE.APPLY:
			choice.result_text = YEAR_FIVE.result(id, receipt_choice_index, choice.result_text)
		elif receipt_choice_index == 0:
			if id == YEAR_FIVE.WEDDING:
				payment = YEAR_FIVE.wedding_quote(choice)
				if payment.gap > 0 and not borrow(payment.product, payment.gap):
					return false
			else:
				payment["stake"] = opportunity_stake(choice.opportunity)
	if event.get("id") == "story_startup_bank_offer" and receipt_choice_index == 0:
		if not borrow("bank", STARTUP_BANK_PRINCIPAL):
			return false
	# Qualify on the cash brought to the viewing. Reserve the deposit before
	# charging the optional fee, so a valid 8M signing cannot become fee-only.
	if choice.get("housing_upgrade", false) and not upgrade_housing().get("success", false):
		return false
	if not event.is_empty() and event.has("id"):
		events_seen += 1
		EventManager.register_directed_event(event)
	var effect_payload: Dictionary = choice.get("effects", {}) as Dictionary
	if event.get("id") == "drama_startup_offer" and receipt_choice_index == 0 and _full_story_run():
		# This role pays in options. Only the salary of the job actually left stops.
		effect_payload = effect_payload.duplicate()
		effect_payload.erase("monthly_income")
		leave_current_job(true)
		preload("res://systems/CareerLife.gd").appoint("job_11", "options", 0)
	if _full_story_run() and id in ["drama_startup_offer", "startup_opportunity"] and receipt_choice_index == 0:
		if not flags.get("startup_growing", false):
			add_deferred_event("startup_first_user_traction", 8)
	# The bank replaces only the unpaid part of the contract with
	# personal debt. The passbook never enters the household balance.
	if event.has("last_coin") and LAST_COIN.RELEASED in choice.get("flags",[]):
		loans["bank"] += int(event.last_coin.shortfall)
	# These prices are spoken in the scene. Cash goes first and the bank
	# carries the rest, as it did when a borrowed name was released.
	if event.has("late_story"):
		var short := LATE_STORY.shortfall(effect_payload,money)
		if short > 0:
			effect_payload = effect_payload.duplicate()
			effect_payload.money = int(effect_payload.money) + short
			loans["bank"] += short
	var cash_before_effects: float = money
	apply_effects(effect_payload)
	var cash_paid: float = money - cash_before_effects
	var side_payment := 0.0
	if event.get("id") in ["amb_freelance_first", "callback_freelance_second_client"]:
		side_payment = cash_paid
	# Choice JSON historically owns item grants at the choice root. Keep support
	# for the older effects.give_items form without granting a duplicate when a
	# migrated choice happens to declare the same item in both places.
	var effect_grants: Array = effect_payload.get("give_items", []) as Array
	for raw_item_id in choice.get("give_items", []):
		var item_id := str(raw_item_id)
		if not effect_grants.has(raw_item_id) and not effect_grants.has(item_id):
			add_item(item_id, 1)
	if id == "arc_jaehyuk_photo_in_dark" and "deleted_jaehyuk_photo" in choice.get("flags", []):
		# A new decision removes the reunion snapshot (station or old stall).
		# Never rewrite an existing save or touch the army photo.
		remove_item("artifact_jaehyuk_photo", 1)
	for rel_effect in choice.get("relationship_effects", []):
		apply_relationship_effect(rel_effect)
	var investment_effects: Variant = choice.get("investment_effects", [])
	# Early authored cards stored one market modifier as an object, while
	# newer cards use an array. Accept both shapes so a dormant card cannot
	# iterate dictionary keys and crash when it is reactivated.
	if investment_effects is Dictionary:
		apply_investment_effect(investment_effects)
	elif investment_effects is Array:
		for investment_effect in investment_effects:
			if investment_effect is Dictionary:
				apply_investment_effect(investment_effect)
	var loss_fill := {}
	var market_legs := _apply_market_choice(choice, loss_fill, market_owner_at_choice_start)
	# 발견 레이어 — 선택지가 단서를 줄 수 있다: "clues": ["clue_x"]
	for clue_id in choice.get("clues", []):
		add_clue(str(clue_id))
	for flag_id in choice.get("flags", []):
		var fid := str(flag_id)
		var _was_set: bool = flags.get(fid, false)
		flags[fid] = true
		# 마인드셋 선택(arc_intro_02) → 성향 초기 시드
		match fid:
			"mindset_saver":    add_tendency("career", 6)
			"mindset_investor": add_tendency("invest", 6)
			"mindset_founder":  add_tendency("found", 6)
		# 흉터 플래그 최초 설정 → 비네트 대기 + 즉시 tint 상한 적용
		if not _was_set and fid in ["crossed_line", "chose_money_over_father"]:
			pending_scar_vignette = fid
			shift_moral_tint(0.0)  # delta=0, 상한만 즉시 적용
	# 이사 전 유물 비트 — 선택 결과와 원래 요청한 주거 상승을 한 원자적 장면으로 마친다.
	if choice.has("housing_keepsake"):
		resolve_housing_keepsake(str(choice["housing_keepsake"]))
	# 연말 큐레이션은 수치 효과 없이, 플레이어가 고른 실제 장면 ID만 런 기록에 남긴다.
	var year_scene: Variant = choice.get("year_scene", null)
	if year_scene is Dictionary:
		record_year_scene(int(year_scene.get("year", 0)), str(year_scene.get("scene_id", "")))
	# 선택지가 직접 성향 포인트를 줄 수도 있다: "tendency": {"invest": 2}
	for tk in choice.get("tendency", {}):
		add_tendency(str(tk), int(choice["tendency"][tk]))
	# 선택지가 루트 포인트를 줄 수도 있다: "route": "orthodox" | "unorthodox"
	if choice.has("route"):
		add_route_point(str(choice["route"]))
	# 선택지가 직접 직업을 줄 수도 있다. 기존 직업 교체는 명시한 선택지만 허용한다.
	var replace_current_job := bool(choice.get("replace_current_job", false))
	if choice.has("grant_job") and (current_job.is_empty() or replace_current_job):
		var gj = DataRegistry.get_job(str(choice["grant_job"]))
		if not gj.is_empty():
			var previous_job: Dictionary = current_job.duplicate(true)
			if not previous_job.is_empty():
				var previous_salary := float(previous_job.get(
					"effective_salary", previous_job.get("base_salary", 0.0)))
				monthly_income = maxf(0.0, monthly_income - previous_salary)
				var exit_fee := CAREER_CONTRACT.exit_fee(turn, previous_job)
				if exit_fee > 0:
					add_settled_cash(-exit_fee)
			current_job    = gj.duplicate(true)
			job_tenure     = 0
			work_performance = 50
			var new_salary: float = preload("res://systems/CareerLife.gd").start_contract(current_job)
			var display_names: Variant = choice.get("grant_job_display", {})
			if display_names is Dictionary:
				for language_key in ["ko", "en"]:
					var display_name := str(
						(display_names as Dictionary).get(
							language_key, "")).strip_edges()
					if not display_name.is_empty():
						current_job["display_name_%s" % language_key] = \
							display_name
			if choice.has("first_paycheck_ratio"):
				current_job["pending_first_paycheck_ratio"] = clampf(
					float(choice.get("first_paycheck_ratio", 1.0)),
					0.0, 1.0)
			monthly_income = new_salary if previous_job.is_empty() \
				else monthly_income + new_salary
			flags["has_job"] = true
			flags["job_started_turn"] = turn
			var new_tier := int(gj.get("tier", 1))
			if new_tier > int(flags.get("max_job_tier", 0)):
				flags["max_job_tier"] = new_tier
			if previous_job.is_empty():
				add_log(LocaleManager.ui("💼 취업: %s", "💼 Hired: %s") \
					% get_job_display_name(gj), "job")
			else:
				add_log(LocaleManager.ui("💼 이직: %s → %s", "💼 Changed jobs: %s → %s") \
					% [get_job_display_name(previous_job), get_job_display_name(gj)], "job")
	# 스토리 인물 관계 변화 (cast_effects)
	# 예: "cast_effects": { "jiyeon": { "affinity": 10, "stage": "interest", "met": true } }
	for person_id in choice.get("cast_effects", {}):
		var cast_effect: Dictionary = choice["cast_effects"][person_id]
		if person_id == "daeun" and receipt_choice_index in DAEUN_SHARED_INVITATIONS.get(event.get("id"), []) \
				and cast_effect.get("stage") == "close" and get_cast_stage("daeun") in ["lover", "together"] \
				and VISITS.daeun_live():
			cast_effect = cast_effect.duplicate()
			cast_effect.erase("stage")
		apply_cast_effect(str(person_id), cast_effect)
	# 결정적 기회 — 큰 베팅 (인물이 제공하는 30억 경로의 핵심)
	if choice.has("opportunity"):
		_resolve_opportunity(choice["opportunity"])
	# 시간차 후속은 모든 선택 경로가 공유하는 이 지점에서 한 번만 예약한다.
	# StoryMode는 EventManager.resolve_choice()를 거치지 않으므로 여기서 빠지면
	# JSON에 선언한 deferred_follow_up이 실제 VN 플레이에서 유실된다.
	for deferred_value in DataRegistry.deferred_follow_ups(choice):
		var deferred: Dictionary = deferred_value
		add_deferred_event(
			str(deferred.get("event_id", "")),
			int(deferred.get("delay", 6)))
	var wager_receipt := {}
	if event.get("id") in YEAR_FOUR.BOTTOM and receipt_choice_index == 2:
		wager_receipt = {"stake": int(-cash_paid), "remaining": int(money)}
		choice.result_text = YEAR_FOUR.wager_result(wager_receipt.stake, wager_receipt.remaining)
	if not payment.is_empty():
		payment["cash"] = int(money)
		payment["delta"] = int(money - cash_before_choice)
		choice.result_text = YEAR_FIVE.payment_text(id, choice.result_text, payment)
	var event_entry := {
		"turn": turn,
		"event_id": event.get("id", ""),
		"choice_index": receipt_choice_index,
		"choice": format_event_text(str(choice.get("text", ""))),
		"language": LocaleManager.language,
		"result": format_event_text(str(choice.get("result_text", ""))),
	}
	if id == JIYEON_SPEECH.VISITS.DEPART and receipt_choice_index >= 0:
		const OUT := preload("res://systems/LaterOutings.gd")
		event_entry.result = format_event_text(OUT.result(id, receipt_choice_index,
			choice.result_text, speech == JIYEON_SPEECH.TICKET))
	if id == LOCKER.TRACE and receipt_choice_index == 1 and LOCKER.lawyer_short(cash_before_choice):
		event_entry["lawyer_short"] = true
		event_entry["result"] = LOCKER.line("lawyer_short")
	if id == AUTUMN.AGE and AUTUMN.new().on_card(preload("res://systems/FullStoryFlow.gd").snapshot().get("chain", {})):
		flags[AUTUMN.HANDOFF] = true
	if event.has("weekend"):
		event_entry.weekend = event.weekend.duplicate()
	if event.has("picnic"):
		event_entry.picnic = event.picnic.duplicate()
	if event.has("late_story"):
		event_entry.late_story = event.late_story.duplicate(true)
	if event.has("last_coin"):
		event_entry.last_coin = event.last_coin.duplicate()
	if event.has("first_day"):
		event_entry.first_day = event.first_day.duplicate()
	if event.has("changwon"):
		event_entry.changwon = event.changwon.duplicate()
	if event.has("door212"):
		event_entry.door212 = event.door212.duplicate()
	if event.has("three_paths"):
		event_entry.three_paths = event.three_paths.duplicate()
	if event.has("arrival"):
		event_entry.arrival = event.arrival.duplicate()
	if event.has("guarantor"):
		event_entry.guarantor = event.guarantor.duplicate()
		if id == GUARANTOR.S.APPROACH and receipt_choice_index in [1,3] and event.guarantor.train:
			flags["shovel_station_photo"] = true
	if event.has("deadline"):
		event_entry.deadline = event.deadline.duplicate()
	if event.has("family_door"):
		event_entry["family_door"] = event.family_door.duplicate()
	if event.has("autumn_answers"):
		event_entry["autumn_answers"] = event.autumn_answers
	if event.has("trip_replies"):
		event_entry["trip_replies"] = event.trip_replies
	if event.has("reunion_replies"):
		event_entry["reunion_replies"] = event.reunion_replies
	if event.has("locker_step"):
		event_entry["locker_step"] = event.locker_step
		event_entry["locker_reply"] = event.locker_reply
		if event.has("locker_label"):
			event_entry["locker_label"] = event.locker_label
	if event.get("december_call", false):
		event_entry["december_call"] = true
	if room_offer:
		event_entry["room_offer"] = true
		if choice.get("housing_upgrade", false):
			event_entry["room_fee"] = -roundi(cash_paid)
	if not speech.is_empty():
		event_entry[speech] = true
		if speech == JIYEON_SPEECH.TICKET:
			flags["jiyeon_exam_ticket"] = true
	if workday_employed:
		event_entry["workday_employed"] = true
	if offer_phone_choice:
		event_entry["offer_had_number"] = offer_had_number
		event_entry["result"] = format_event_text(YEAR_TWO.offer_result(receipt_choice_index, str(choice.get("result_text", "")), offer_had_number))
	if id == "arc_sangchul_casino_decision" and receipt_choice_index == 1:
		flags["declined_casino_week"] = turn
	if id == "arc_sangchul_casino_arrival":
		flags["casino_arrived"] = true
	if id == "gamble_y5_last_table":
		event_entry["casino_door"] = true
		if receipt_choice_index == 1:
			flags["passed_casino_door"] = true
	if not payment.is_empty():
		event_entry["year_five_payment"] = payment
	if id == YEAR_FIVE.FILE and YEAR_FIVE.condition() != "":
		event_entry["filed_condition"] = YEAR_FIVE.condition()
	if not wager_receipt.is_empty():
		event_entry["wager"] = wager_receipt
	if not contract_terms.is_empty():
		event_entry["contract_terms"] = contract_terms
	if not loss_choice_label.is_empty():
		event_entry["choice"] = loss_choice_label
	if not loss_fill.is_empty():
		event_entry["loss_fill"] = loss_fill
		event_entry["result"] = YEAR_TWO.fill_text(loss_fill)
	elif event.get("id") == YEAR_TWO.LOSS and receipt_choice_index == 1 and YEAR_TWO.losses().is_empty():
		event_entry["closed_without_loss"] = true
		event_entry["result"] = YEAR_TWO.line("flat_end")
	elif event.get("id") == YEAR_TWO.JANUARY and receipt_choice_index == 2:
		var action := YEAR_TWO.contact()
		if action != "":
			event_entry["contact_action"] = action
			event_entry["choice"] = YEAR_TWO.line(action)
			event_entry["result"] = YEAR_TWO.line(action + "_end")
	if not market_legs.is_empty():
		event_entry["trade_legs"] = market_legs
	if side_payment > 0.0:
		event_entry["side_payment"] = side_payment
		if event.get("id") == "amb_freelance_first":
			event_entry["first_side_payment"] = side_payment
	if choice.get("cash_purpose") == "family_medical" and cash_paid < 0.0:
		event_entry["family_medical_cash"] = cash_paid
	# Keep actual settled cash; a conditional fill or refused loan cannot be inferred from authored effects.
	if housing_deposit(housing) != deposit_before_choice:
		event_entry["lease_cash"] = deposit_before_choice - housing_deposit(housing)
	if id == FOUNDER_CONTRACT.SALE and receipt_choice_index == 0:
		flags["startup_exit"] = true
		add_settled_cash(FOUNDER_CONTRACT.PROCEEDS)
	var choice_cash: float = money - cash_before_choice - float(event_entry.get("side_payment", 0)) - float(event_entry.get("family_medical_cash", 0))
	if choice_cash != 0 and _full_story_run():
		event_entry["choice_cash"] = choice_cash
	record_scene_fact(id, receipt_choice_index)
	if id == "arc_y1_daeun_second_crossing":
		event_entry["counter_clock"] = true
	event_log.append(event_entry)
	if CAREER_CONTRACT.owns(id):
		career_contract_receipts[str(int(turn))] = {"event_id": id, "choice_index": receipt_choice_index}
		if id == CAREER_CONTRACT.STORY.data.execution:
			if receipt_choice_index == 0:
				current_job["career_contract_start"] = int(turn)
				current_job["effective_salary"] = float(current_job.get("effective_salary", current_job.get("base_salary", 0))) + CAREER_CONTRACT.ALLOWANCE
				monthly_income += CAREER_CONTRACT.ALLOWANCE
			elif receipt_choice_index == 2:
				leave_current_job(true)
	var cash_event := str(event.get("id", ""))
	if cash_event in [MONTH_CASH_RECALL.NOTE, MONTH_CASH_RECALL.HELP] and MONTH_CASH_RECALL.due_id(flags, turn) == cash_event:
		if flags[MONTH_CASH_RECALL.VIEW]["followup"].has("overdrawn"):
			modify_stat("mental", -2)
		MONTH_CASH_RECALL.complete(flags, cash_event, turn)
	add_log("%s: %s" % [
		format_event_text(str(event.get("title", LocaleManager.ui("이벤트", "Event")))),
		format_event_text(str(choice.get("result_text", choice.get("text", "")))),
	], "event")
	return true

# ── 스토리 인물 관계 조작 ─────────────────────────────────────────
func _ensure_cast(person_id: String):
	if not cast.has(person_id):
		cast[person_id] = {"stage": "unknown", "affinity": 0, "met": false, "flags": {}}

func apply_cast_effect(person_id: String, effect: Dictionary):
	_ensure_cast(person_id)
	var c: Dictionary = cast[person_id]
	# A death receipt is monotonic. Historical callbacks may still attach useful
	# memory flags to Father, but they must not raise his live affinity or restore
	# a living relationship stage after he has passed.
	var father_is_passed := person_id == "father" and (
		bool(flags.get("father_passed", false))
		or bool(flags.get("arc_father_passing_seen", false))
		or str(c.get("stage", "unknown")) == "passed"
	)
	if father_is_passed:
		c["stage"] = "passed"
		for fk in effect.get("flags", []):
			(c["flags"] as Dictionary)[str(fk)] = true
		stats_changed.emit()
		return
	if effect.has("affinity"):
		c["affinity"] = clampi(int(c.get("affinity", 0)) + int(effect["affinity"]), -100, 100)
	if effect.has("stage"):
		c["stage"] = str(effect["stage"])
	if effect.has("met"):
		c["met"] = bool(effect["met"])
	for fk in effect.get("flags", []):
		(c["flags"] as Dictionary)[str(fk)] = true
	stats_changed.emit()

func get_cast_stage(person_id: String) -> String:
	_ensure_cast(person_id)
	return str(cast[person_id].get("stage", "unknown"))

func get_cast_affinity(person_id: String) -> int:
	_ensure_cast(person_id)
	return int(cast[person_id].get("affinity", 0))

func cast_has_met(person_id: String) -> bool:
	_ensure_cast(person_id)
	return bool(cast[person_id].get("met", false))

func cast_has_flag(person_id: String, flag: String) -> bool:
	_ensure_cast(person_id)
	return bool((cast[person_id].get("flags", {}) as Dictionary).get(flag, false))

## 의미 있는 인연이 하나라도 있는가 (옛 relationships[] 또는 cast 호감도 60+)
func has_any_close_relationship() -> bool:
	if not relationships.is_empty():
		return true
	for pid in cast:
		if str(pid) == "father" \
				and str(cast[pid].get("stage", "unknown")) == "passed":
			continue
		if int(cast[pid].get("affinity", 0)) >= 60:
			return true
	return false

# ── 결정적 기회 (큰 베팅) ─────────────────────────────────────────
## 인물이 제공하는 30억 경로의 핵심 메커니즘.
## 가진 돈의 일부/전부를 걸고, 성공 확률에 따라 크게 불리거나 잃는다.
## opportunity = {
##   "cost": 금액 or "stake_ratio": 0.0~1.0(현재현금 비율),
##   "success_rate": 0.0~1.0,        # luck 스탯이 보정
##   "win_multiplier": 3.0,          # 성공 시 베팅금 x배 (순이익)
##   "loss_ratio": 1.0,              # 실패 시 베팅금 x비율 손실
##   "luck_factor": 0.001,           # luck 1당 성공률 가산
##   "win_flag": "...", "lose_flag": "...",  # 결과 플래그(선택)
##   "skill_gain": 5                 # 결과 무관 투자감각 상승(선택)
## }
## 결과를 flags["_last_opportunity_result"]에 "win"/"lose"로 남겨 UI/후속이 참조.
func _resolve_opportunity(opp: Dictionary) -> String:
	var stake := opportunity_stake(opp)
	if stake < 1.0:
		return ""

	# 성공 확률 = 기본 + luck 보정 + 난이도 보정 + 멘토(임상철) affinity 보정
	var rate: float = float(opp.get("success_rate", 0.5))
	rate += float(luck) * float(opp.get("luck_factor", 0.002))
	rate += float(get_difficulty_data().get("opp_bonus", 0.0))
	# 임상철 affinity 보정: 관계가 깊을수록 기회 성공률 상승
	var sangchul_aff: int = get_cast_affinity("sangchul")
	if sangchul_aff >= 35:
		rate += 0.15
	elif sangchul_aff >= 25:
		rate += 0.10
	elif sangchul_aff >= 15:
		rate += 0.05
	rate = clampf(rate, 0.02, 0.98)

	# 투자감각 상승 (결과 무관 — 배움)
	if opp.has("skill_gain"):
		modify_stat("investment_skill", int(opp["skill_gain"]))

	var result := ""
	if randf() < rate:
		# 성공 — 원금 이동을 왕복시키지 않고 순이익을 한 번만 정산한다.
		var win := settle_cash(
			stake * float(opp.get("win_multiplier", 2.0)))
		add_settled_cash(win)
		modify_stat("mental", 2)
		result = "win"
		if opp.has("win_flag"):
			flags[str(opp["win_flag"])] = true
		add_log(LocaleManager.ui("📈 베팅 성공! %s 벌었다.", "📈 Bet won! You earned %s.") % format_money(win), "money")
	else:
		# 실패 — 실제 손실만 한 번 정산한다.
		var loss_ratio := clampf(
			float(opp.get("loss_ratio", 1.0)), 0.0, 1.0)
		var loss := settle_cash(stake * loss_ratio)
		add_settled_cash(-loss)
		modify_stat("mental", -9)
		result = "lose"
		if opp.has("lose_flag"):
			flags[str(opp["lose_flag"])] = true
		add_log(LocaleManager.ui("📉 베팅 실패. %s 잃었다.", "📉 Bet lost. You lost %s.") % format_money(loss), "money")
	flags["_last_opportunity_result"] = result
	return result

func apply_effects(effects):
	for key in effects:
		var value = effects[key]
		match key:
			"money":
				add_money(float(value))
			"monthly_income":
				monthly_income += float(value)
			"fixed_expense":
				fixed_expense = max(0.0, fixed_expense + float(value))
			"health", "mental", "intelligence", "social_skill", "appearance", "investment_skill", "luck":
				modify_stat(key, int(value))
			"stress":
				modify_stat("mental", -int(value))
			"reputation", "gambling_tendency", "addiction_tendency":
				modify_hidden_stat(key, int(value))
			"work_performance":
				work_performance = clampi(work_performance + int(value), 0, 100)
			"flag":
				flags[str(value)] = true
			"unflag":
				flags.erase(str(value))
			"action_points":
				action_points = clamp(action_points + int(value), 0, max_action_points + 2)
			"route_orthodox":
				route_orthodox = maxi(0, route_orthodox + int(value))
			"route_unorthodox":
				route_unorthodox = maxi(0, route_unorthodox + int(value))
			"tint":
				shift_moral_tint(float(value))
			"give_items":
				for item_id in value:
					add_item(str(item_id), 1)
	stats_changed.emit()

# ── MORAL_TINT 엔진 (docs/MORAL_TINT.md) ──
# 인간성=하양(+) / 돈=검정(−). 누적식. 흉터(crossed_line·죽음 외면)는 상한을 영구 고정.
func shift_moral_tint(delta: float) -> void:
	var old_band: int = moral_stage()
	moral_tint = clampf(moral_tint + delta, -100.0, 100.0)
	# 영구 얼룩 — 상한 고정 (아무리 착하게 굴어도 완전히는 못 돌아온다)
	if flags.get("crossed_line", false):
		moral_tint = minf(moral_tint, -20.0)        # 상철 끝까지 이용·재혁의 방식 → 양수 불가
	elif flags.get("chose_money_over_father", false):
		moral_tint = minf(moral_tint, 0.0)           # 죽음 외면 → 하양 불가
	# 밴드 전이 감지 — 넘었으면 비네트 대기열에 기록(표시는 UI가). from은 시작 밴드 유지.
	var new_band: int = moral_stage()
	if new_band != old_band:
		if pending_tint_vignette.is_empty():
			pending_tint_vignette = {"from": old_band, "to": new_band}
		else:
			pending_tint_vignette["to"] = new_band
		moral_band_last = new_band
	moral_tint_changed.emit(moral_tint_norm(), moral_stage())

# −2(새까망) ~ +2(새하양). 이산 효과(틀어짐·돈 글로우)용.
func moral_stage() -> int:
	if moral_tint >= 60.0: return 2
	if moral_tint >= 20.0: return 1
	if moral_tint <= -60.0: return -2
	if moral_tint <= -20.0: return -1
	return 0

# −1.0 ~ +1.0. Codex 테마색 부드러운 보간용.
func moral_tint_norm() -> float:
	return clampf(moral_tint / 100.0, -1.0, 1.0)

func apply_relationship_effect(effect):
	var rel_id = str(effect.get("id", effect.get("type", "unknown")))
	var found = false
	for rel in relationships:
		if rel.get("id", "") == rel_id:
			rel["affection"] = clamp(int(rel.get("affection", 40)) + int(effect.get("affection", 0)), 0, 100)
			rel["trust"] = clamp(int(rel.get("trust", 40)) + int(effect.get("trust", 0)), 0, 100)
			found = true
			break
	if not found:
		relationships.append({
			"id": rel_id,
			"name": effect.get("name", LocaleManager.ui("새 인연", "New Connection")),
			"type": effect.get("type", "friends"),
			"affection": clamp(int(effect.get("affection", 45)), 0, 100),
			"trust": clamp(int(effect.get("trust", 40)), 0, 100),
			"met_turn": turn,
		})
	stats_changed.emit()

## ORDER-834 B1: an authored story choice may actually trade, through the same
## InvestmentSystem the market screen uses (fees, average price, portfolio).
##   "market_sell": {"asset_id": "kospi_etf" | "*", "ratio": 1.0}
##   "market_buy":  {"asset_id": "kospi_etf", "amount": 200000}
##                  or {"asset_id": ..., "cash_ratio": 0.3, "min": 35000, "max": 5000000}
## A buy never spends more than the cash on hand; an unaffordable one is skipped.
const YEAR_FIVE := preload("res://systems/YearFiveChoices.gd")
const YEAR_FOUR := preload("res://systems/YearFourChoices.gd")
const YEAR_THREE := preload("res://systems/YearThreeChoices.gd")
const YEAR_TWO := preload("res://systems/YearTwoChoices.gd")
const INVESTMENT_SYSTEM_SCRIPT := "res://systems/InvestmentSystem.gd"

static func market_buy_amount(spec: Dictionary, cash: float) -> float:
	var amount := 0.0
	if spec.has("amount"):
		amount = float(spec["amount"])
	elif spec.has("cash_ratio"):
		amount = clampf(cash * float(spec["cash_ratio"]),
			float(spec.get("min", 0.0)), float(spec.get("max", INF)))
	amount = floorf(minf(amount, maxf(cash, 0.0)))
	return amount if amount >= 1.0 else 0.0

func _apply_market_choice(choice: Dictionary, loss_fill: Dictionary, market_owner_at_choice_start: bool) -> Dictionary:
	var orders := []
	var legs := {}
	var sell: Variant = choice.get("market_sell", null)
	var buy: Variant = choice.get("market_buy", null)
	if not sell is Dictionary and not buy is Dictionary:
		return legs
	var market: Node = load(INVESTMENT_SYSTEM_SCRIPT).new()
	if sell is Dictionary:
		var target := str((sell as Dictionary).get("asset_id", "*"))
		var ratio := float((sell as Dictionary).get("ratio", 1.0))
		if sell.get("target") == "loss_position":
			target = YEAR_TWO.instrument()
		for asset_id in portfolio.keys().duplicate():
			if target == "*" or str(asset_id) == target:
				var sold: Dictionary = market.sell_asset(str(asset_id), ratio)
				if sold.success:
					orders.append(preload("res://systems/TradingSession.gd").fill(str(asset_id), "sell", sold))
	if buy is Dictionary:
		var amount := market_buy_amount(buy, float(money))
		var asset_id := str((buy as Dictionary).get("asset_id", ""))
		var old_average := 0.0
		if buy.get("target") == "loss_position":
			asset_id = YEAR_TWO.instrument()
			old_average = float(portfolio.get(asset_id, {}).get("avg_price", 0))
		if amount > 0.0 and not asset_id.is_empty():
			var bought: Dictionary = market.buy_asset(asset_id, amount, true, market_owner_at_choice_start)
			if bought.success:
				orders.append(preload("res://systems/TradingSession.gd").fill(asset_id, "buy", bought))
				if buy.get("target") == "loss_position":
					loss_fill.merge(orders.back())
					loss_fill["old_average"] = old_average
					loss_fill["average"] = portfolio[asset_id].avg_price
	if sell is Dictionary and sell.get("target") == "loss_position" and not orders.is_empty():
		loss_fill.merge(orders.back())
	market.free()
	preload("res://systems/TradingSession.gd").add_cash_legs(legs, {"orders": orders})
	return legs

func apply_investment_effect(effect):
	var asset_id = str(effect.get("asset_id", ""))
	if asset_id.is_empty():
		return
	if not market_prices.has(asset_id):
		return
	market_prices[asset_id] *= 1.0 + float(effect.get("price_delta", 0.0))
	if bool(effect.get("bubble", false)):
		var bubble_assets: Array = market_context.get("bubble_assets", [])
		if not bubble_assets.has(asset_id):
			bubble_assets.append(asset_id)
		market_context["bubble_assets"] = bubble_assets

func _apply_whole_cash_delta_silent(amount: float) -> float:
	if not is_finite(amount) or amount != floor(amount):
		push_error("Rejected non-whole settled cash delta: %s" % str(amount))
		return 0.0
	var previous_money := float(money)
	if not is_finite(previous_money):
		push_error("Rejected cash transaction on non-finite live balance: %s" % str(money))
		return 0.0
	if previous_money != floor(previous_money):
		push_error("Normalized fractional live cash before transaction: %s" % str(money))
		previous_money = settle_cash(previous_money)
	money = previous_money + amount
	return amount


func _add_money_silent(amount: float) -> float:
	if not is_finite(amount):
		push_error("Rejected non-finite cash delta: %s" % str(amount))
		return 0.0
	return _apply_whole_cash_delta_silent(settle_cash(amount))


## Apply an amount already settled by the transaction owner. This path does no
## second rounding; it rejects malformed callers instead.
func add_settled_cash(amount: float) -> float:
	var applied := _apply_whole_cash_delta_silent(amount)
	money_changed.emit(money)
	stats_changed.emit()
	return applied


func add_money(amount) -> float:
	var cash_delta := float(amount)
	if not is_finite(cash_delta):
		push_error("Rejected non-finite cash delta: %s" % str(amount))
		return 0.0
	return add_settled_cash(settle_cash(cash_delta))

func modify_stat(stat_name, amount):
	var old_val: int = int(get(stat_name)) if get(stat_name) != null else 0
	match stat_name:
		"health":
			health = clamp(health + amount, 0, 100)
		"mental":
			mental = clamp(mental + amount, 0, 100)
		"intelligence":
			intelligence = clamp(intelligence + amount, 0, 100)
		"social_skill":
			social_skill = clamp(social_skill + amount, 0, 100)
		"appearance":
			appearance = clamp(appearance + amount, 0, 100)
		"investment_skill":
			investment_skill = clamp(investment_skill + amount, 0, 100)
		"luck":
			luck = clamp(luck + amount, 0, 100)
	# RPG 임계값 해금 감지 (상승할 때만)
	if amount > 0 and stat_name in ["investment_skill", "intelligence", "social_skill"]:
		var new_val: int = int(get(stat_name))
		for threshold in STAT_THRESHOLDS:
			var key = "%s_%d" % [stat_name, threshold]
			if old_val < threshold and new_val >= threshold and not unlocked_stat_thresholds.has(key):
				unlocked_stat_thresholds[key] = true
				stat_threshold_crossed.emit(stat_name, threshold)

func modify_hidden_stat(stat_name, amount):
	match stat_name:
		"stress":
			modify_stat("mental", -amount)
		"reputation":
			reputation = clamp(reputation + amount, -100, 100)
		"gambling_tendency":
			gambling_tendency = clamp(gambling_tendency + amount, 0, 100)
		"addiction_tendency":
			addiction_tendency = clamp(addiction_tendency + amount, 0, 100)

func spend_ap(amount: int = 1) -> bool:
	if action_points < amount:
		return false
	action_points -= amount
	stats_changed.emit()
	return true

# AP 축 기록 — 각 행동이 돈축("money")인지 사람·자기축("human")인지 알린다.
# docs/AP_REDESIGN.md Phase 1. 숫자는 도덕 점수가 아니라 시간의 모양 — UI는 칩/서술로만 보여준다.
func register_action_axis(axis: String, place_id: String = "", action_id: String = "",
		subject_id: String = "") -> void:
	match axis:
		"money":
			action_axis_this_week["money"] = int(action_axis_this_week.get("money", 0)) + 1
		"human":
			action_axis_this_week["human"] = int(action_axis_this_week.get("human", 0)) + 1
		_:
			return
	_register_action_place(place_id, axis)
	_register_action_record(action_id, axis, place_id, subject_id)
	stats_changed.emit()

const WEEKLY_COMMITMENT_ACTION_MATCHES := {
	"apply": ["apply"],
	"resume": ["resume"],
	"side_shift": ["side_shift"],
	"save": ["save"],
	"rest": ["rest"],
	"study": ["study", "study_read", "study_exercise", "study_meditation", "study_invest"],
	"contact": ["contact"],
	"invest": ["invest_buy", "invest_sell", "invest_leverage"],
	"gamble": ["gamble_racetrack", "gamble_holdem", "gamble_scalping", "gamble_casino"],
}

const WEEKLY_COMMITMENT_OUTCOME_KEYS := [
	"money", "portfolio", "total_assets", "monthly_income",
	"health", "mental", "intelligence", "social_skill", "appearance",
	"investment_skill", "luck", "reputation", "work_performance", "affinity",
]

const FORGONE_PATH_TRACKED_ACTIONS := [
	"apply", "resume", "side_shift", "save", "rest", "study", "contact", "invest",
]

func _forgone_path_key(action_id: String, person_id: String = "") -> String:
	var normalized_action := action_id.strip_edges().to_lower()
	if normalized_action not in FORGONE_PATH_TRACKED_ACTIONS:
		return ""
	if normalized_action == "contact":
		var normalized_person := person_id.strip_edges().to_lower()
		return "contact:%s" % normalized_person if not normalized_person.is_empty() else ""
	return normalized_action

func _forgone_market_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	for raw_asset_id in market_prices:
		var price := float(market_prices.get(raw_asset_id, 0.0))
		if price > 0.0:
			snapshot[str(raw_asset_id)] = price
	return snapshot

func _register_forgone_path_debts(record: Dictionary) -> Array:
	var updates: Array = []
	var person_id := str(record.get("person_id", "")).strip_edges().to_lower()
	for raw_id in record.get("forgone_ids", []):
		var action_id := str(raw_id).strip_edges().to_lower()
		var debt_key := _forgone_path_key(action_id, person_id)
		if debt_key.is_empty():
			continue
		var debt: Dictionary = (forgone_path_debts.get(debt_key, {}) as Dictionary).duplicate(true)
		if debt.is_empty():
			debt = {
				"action_id": action_id,
				"person_id": person_id if action_id == "contact" else "",
				"first_turn": turn,
				"count": 0,
			}
			if action_id == "invest":
				debt["market_snapshot"] = _forgone_market_snapshot()
		debt["last_turn"] = turn
		debt["count"] = mini(12, int(debt.get("count", 0)) + 1)
		debt["pressure_family"] = str(record.get("pressure_family", ""))
		forgone_path_debts[debt_key] = debt
		updates.append({
			"action_id": action_id,
			"person_id": str(debt.get("person_id", "")),
			"count": int(debt.get("count", 1)),
			"first_turn": int(debt.get("first_turn", turn)),
			"last_turn": turn,
		})
	return updates

func get_forgone_path_debt(action_id: String, person_id: String = "") -> Dictionary:
	var debt_key := _forgone_path_key(action_id, person_id)
	if debt_key.is_empty() or not forgone_path_debts.has(debt_key):
		return {}
	var value: Variant = forgone_path_debts.get(debt_key, {})
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}

## Read-only preview of the cost waiting behind a path. The cost is consumed only
## after the matching action actually succeeds; opening or canceling a modal is free.
func get_forgone_path_return(action_id: String, person_id: String = "") -> Dictionary:
	var normalized_action := action_id.strip_edges().to_lower()
	var debt := get_forgone_path_debt(normalized_action, person_id)
	if debt.is_empty():
		return {}
	var missed_count: int = maxi(1, int(debt.get("count", 1)))
	var first_turn := int(debt.get("first_turn", turn - 1))
	var weeks_elapsed := maxi(1, turn - first_turn)
	var result := {
		"action_id": normalized_action,
		"person_id": str(debt.get("person_id", "")),
		"missed_count": missed_count,
		"weeks_elapsed": weeks_elapsed,
	}
	match normalized_action:
		"contact":
			result["kind"] = "relationship_cooling"
			result["affinity"] = -mini(4, missed_count + floori(float(weeks_elapsed) / 12.0))
		"rest":
			result["kind"] = "accumulated_fatigue"
			result["health"] = -mini(3, missed_count)
			result["mental"] = -mini(3, maxi(1, ceili(float(missed_count) / 2.0)))
		"apply":
			result["kind"] = "application_delay"
			result["work_performance"] = -mini(6, missed_count * 2)
		"resume", "study":
			result["kind"] = "restart_friction"
			result["mental"] = -mini(3, missed_count)
		"invest":
			result["kind"] = "market_moved"
			var market_snapshot: Dictionary = debt.get("market_snapshot", {})
			var largest_asset_id := ""
			var largest_move := 0.0
			for raw_asset_id in market_snapshot:
				var old_price := float(market_snapshot.get(raw_asset_id, 0.0))
				var new_price := float(market_prices.get(raw_asset_id, 0.0))
				if old_price <= 0.0 or new_price <= 0.0:
					continue
				var price_move := (new_price - old_price) / old_price
				if absf(price_move) > absf(largest_move):
					largest_move = price_move
					largest_asset_id = str(raw_asset_id)
			if not largest_asset_id.is_empty():
				result["market_asset_id"] = largest_asset_id
				result["market_change_ratio"] = largest_move
		"side_shift":
			result["kind"] = "missed_shifts"
		"save":
			result["kind"] = "missed_savings"
		_:
			return {}
	return result

func _consume_forgone_path_return(action_id: String, person_id: String = "") -> Dictionary:
	var debt_key := _forgone_path_key(action_id, person_id)
	var result := get_forgone_path_return(action_id, person_id)
	if debt_key.is_empty() or result.is_empty():
		return {}
	match str(result.get("kind", "")):
		"relationship_cooling":
			var resolved_person := str(result.get("person_id", ""))
			if not resolved_person.is_empty():
				apply_cast_effect(resolved_person, {
					"affinity": int(result.get("affinity", 0)),
				})
		"accumulated_fatigue":
			modify_stat("health", int(result.get("health", 0)))
			modify_stat("mental", int(result.get("mental", 0)))
		"application_delay":
			if not current_job.is_empty():
				work_performance = clampi(
					work_performance + int(result.get("work_performance", 0)), 0, 100)
		"restart_friction":
			modify_stat("mental", int(result.get("mental", 0)))
	forgone_path_debts.erase(debt_key)
	result["resolved_turn"] = turn
	return result

func _weekly_commitment_portfolio_value() -> float:
	var total := 0.0
	for asset_id in portfolio:
		var holding: Dictionary = portfolio[asset_id]
		total += PORTFOLIO_MATH.position_equity(holding, float(
			market_prices.get(asset_id, holding.get("avg_price", 0.0))))
	return total

func _weekly_commitment_public_snapshot(person_id: String = "") -> Dictionary:
	var affinity := 0
	if not person_id.is_empty() and cast.has(person_id):
		var person: Dictionary = cast[person_id]
		affinity = int(person.get("affinity", 0))
	return {
		"money": settle_cash(float(money)),
		"portfolio": _weekly_commitment_portfolio_value(),
		"total_assets": get_total_asset_value(),
		"monthly_income": monthly_income,
		"health": health,
		"mental": mental,
		"intelligence": intelligence,
		"social_skill": social_skill,
		"appearance": appearance,
		"investment_skill": investment_skill,
		"luck": luck,
		"reputation": reputation,
		"work_performance": work_performance,
		"affinity": affinity,
		"job_id": str(current_job.get("id", "")),
		"resume_polished": bool(flags.get("resume_polished", false)),
		"interview_practiced": bool(flags.get("interview_practiced", false)),
	}

func weekly_commitment_snapshot(person_id: String = "") -> Dictionary:
	return _weekly_commitment_public_snapshot(person_id).duplicate(true)

func _weekly_commitment_outcome(before: Dictionary, after: Dictionary) -> Dictionary:
	var outcome: Dictionary = {}
	for key in WEEKLY_COMMITMENT_OUTCOME_KEYS:
		var delta := float(after.get(key, 0.0)) - float(before.get(key, 0.0))
		if absf(delta) >= 0.001:
			outcome[key] = delta
	var old_job_id := str(before.get("job_id", ""))
	var new_job_id := str(after.get("job_id", ""))
	if old_job_id != new_job_id:
		outcome["job_id"] = new_job_id
	if not bool(before.get("resume_polished", false)) \
			and bool(after.get("resume_polished", false)):
		outcome["resume_polished"] = true
	if not bool(before.get("interview_practiced", false)) \
			and bool(after.get("interview_practiced", false)):
		outcome["interview_practiced"] = true
	return outcome

func arm_weekly_commitment(commitment: Dictionary) -> bool:
	var choice_id := str(commitment.get("choice_id", "")).strip_edges().to_lower()
	if choice_id.is_empty() or not pending_weekly_commitment.is_empty():
		return false
	var commitment_turn := int(commitment.get("turn", turn))
	if commitment_turn != turn:
		return false
	var existing := get_weekly_commitment_for_turn(turn)
	var supplemental_to_cycle := bool(commitment.get(
		"supplemental_to_seoul_cycle", false)) \
		and str(existing.get("source", "")) == "seoul_cycle"
	if (not existing.is_empty() and not supplemental_to_cycle) \
			or (existing.is_empty() and action_points <= 0):
		return false
	var alternatives: Array = []
	for raw_id in commitment.get("forgone_ids", []):
		var alternative_id := str(raw_id).strip_edges().to_lower()
		if not alternative_id.is_empty() and alternative_id != choice_id \
				and not alternatives.has(alternative_id):
			alternatives.append(alternative_id)
	var person_id := str(commitment.get("person_id", ""))
	var armed_commitment := {
		"turn": turn,
		"pressure_id": str(commitment.get("pressure_id", "")),
		"pressure_family": str(commitment.get("pressure_family", "")),
		"choice_id": choice_id,
		"person_id": person_id,
		"forgone_ids": alternatives,
		"baseline": _weekly_commitment_public_snapshot(person_id),
	}
	if supplemental_to_cycle:
		armed_commitment["supplemental_to_seoul_cycle"] = true
	var scene_background_id := str(commitment.get("scene_background_id", "")).strip_edges()
	if not scene_background_id.is_empty():
		armed_commitment["scene_background_id"] = scene_background_id
	var chapter_intent_id := str(commitment.get("chapter_intent_id", "")).strip_edges()
	if not chapter_intent_id.is_empty():
		armed_commitment["chapter_intent_id"] = chapter_intent_id
	pending_weekly_commitment = armed_commitment
	return true

func cancel_pending_weekly_commitment(expected_turn: int = -1) -> void:
	if pending_weekly_commitment.is_empty():
		return
	if expected_turn >= 0 and int(pending_weekly_commitment.get("turn", -1)) != expected_turn:
		return
	pending_weekly_commitment = {}

func weekly_commitment_action_matches(choice_id: String, action_id: String) -> bool:
	var accepted: Array = WEEKLY_COMMITMENT_ACTION_MATCHES.get(choice_id, [choice_id])
	return accepted.has(action_id)

## Read-only owner/AP check for activities that must choose a random authored
## result before their transaction begins. A rejected click must not consume the
## global RNG and thereby change the next valid retry.
func weekly_commitment_action_preflight(action_id: String) -> Dictionary:
	var normalized_action := action_id.strip_edges().to_lower()
	if normalized_action.is_empty():
		return {"ok": false, "error": "missing_action"}
	if pending_weekly_commitment.is_empty():
		return {"ok": false, "error": "missing_pending_commitment"}
	if int(pending_weekly_commitment.get("turn", -1)) != turn:
		return {"ok": false, "error": "pending_turn_mismatch"}
	var choice_id := str(
		pending_weekly_commitment.get("choice_id", "")).strip_edges().to_lower()
	if not weekly_commitment_action_matches(choice_id, normalized_action):
		return {"ok": false, "error": "action_mismatch"}
	var supplemental_to_cycle := bool(pending_weekly_commitment.get(
		"supplemental_to_seoul_cycle", false))
	var existing_cycle_record := get_weekly_commitment_for_turn(turn)
	if supplemental_to_cycle:
		var existing_details: Dictionary = existing_cycle_record.get(
			"details", {}) if existing_cycle_record.get(
				"details", {}) is Dictionary else {}
		if str(existing_cycle_record.get("source", "")) != "seoul_cycle" \
				or str(existing_details.get("execution", "")) != "seoul_cycle":
			return {"ok": false, "error": "missing_seoul_cycle_owner"}
	else:
		if not existing_cycle_record.is_empty():
			return {"ok": false, "error": "turn_already_finalized"}
		if action_points <= 0:
			return {"ok": false, "error": "insufficient_ap"}
	return {
		"ok": true,
		"action_id": normalized_action,
		"supplemental": supplemental_to_cycle,
	}

func has_pending_weekly_commitment(commitment_turn: int = -1) -> bool:
	if pending_weekly_commitment.is_empty():
		return false
	return commitment_turn < 0 \
		or int(pending_weekly_commitment.get("turn", -1)) == commitment_turn

func pending_initial_settlement_subsidy() -> float:
	# This is a one-time opening buffer, not a January benefit. `month == 1`
	# becomes true again in every chapter year, so both the absolute turn gate
	# and a durable receipt are required for the 240-week ledger.
	return INITIAL_SETTLEMENT_SUBSIDY if turn <= 4 and not bool(flags.get("settlement_subsidy_received", false)) else 0.0


func claim_initial_settlement_subsidy() -> bool:
	var amount := pending_initial_settlement_subsidy()
	if amount <= 0.0:
		return false
	flags["settlement_subsidy_received"] = true
	add_money(amount)
	return true

## Complete a deterministic foreground action as one state transaction.
## Application cards, authored instant results, and recovery cards all share
## this path so AP, public effects, causal flags, axis history, and the weekly
## commitment cannot diverge. A late finalization failure restores the exact
## serialized state that existed before the action began.
func finalize_weekly_effect_action(
		action_id: String, effects: Dictionary, axis: String,
		place_id: String = "", subject_id: String = "",
		details: Dictionary = {}, flag_updates: Dictionary = {},
		deliberate_tendency_kind: String = "",
		defer_public_signals: bool = false,
		mutation: Callable = Callable(), signal_owners: Array = [],
		success_publisher: Callable = Callable()) -> Dictionary:
	var normalized_action := action_id.strip_edges().to_lower()
	var normalized_axis := axis.strip_edges().to_lower()
	var normalized_tendency_kind := deliberate_tendency_kind.strip_edges().to_lower()
	if normalized_action.is_empty():
		return {"ok": false, "error": "missing_action"}
	if normalized_axis not in ["money", "human"]:
		return {"ok": false, "error": "invalid_axis"}
	if not normalized_tendency_kind.is_empty() \
			and not tendency.has(normalized_tendency_kind):
		return {"ok": false, "error": "invalid_tendency_kind"}
	var action_preflight := weekly_commitment_action_preflight(normalized_action)
	if not bool(action_preflight.get("ok", false)):
		return action_preflight
	var supplemental_to_cycle := bool(action_preflight.get("supplemental", false))

	var snapshot: Dictionary = serialize().duplicate(true)
	var thresholds_before: Dictionary = unlocked_stat_thresholds.duplicate(true)
	var action_log_before: Array = action_log.duplicate(true)
	var transient_snapshot := {
		"pending_tint_vignette": pending_tint_vignette.duplicate(true),
		"pending_scar_vignette": pending_scar_vignette,
	}
	var signals_were_blocked := is_blocking_signals()
	var realized_before := tendency_realized
	if not signals_were_blocked:
		set_block_signals(true)
	var signal_owner_states := _block_weekly_transaction_signal_owners(
		signal_owners)
	if not supplemental_to_cycle and not spend_ap():
		_restore_weekly_transaction_signal_owners(signal_owner_states)
		if not signals_were_blocked:
			set_block_signals(false)
		return {"ok": false, "error": "insufficient_ap"}
	var mutation_result: Dictionary = {}
	if mutation.is_valid():
		var raw_mutation_result: Variant = mutation.call()
		if raw_mutation_result is Dictionary:
			mutation_result = (raw_mutation_result as Dictionary).duplicate(true)
		if mutation_result.is_empty() or not bool(mutation_result.get(
				"ok", mutation_result.get("success", false))):
			_restore_serialized_snapshot_exact(snapshot, false)
			pending_tint_vignette = (
				transient_snapshot["pending_tint_vignette"] as Dictionary
			).duplicate(true)
			pending_scar_vignette = str(
				transient_snapshot["pending_scar_vignette"])
			_restore_weekly_transaction_signal_owners(signal_owner_states)
			if not signals_were_blocked:
				set_block_signals(false)
			return {
				"ok": false,
				"error": str(mutation_result.get("error", "mutation_failed")),
				"rolled_back": true,
				"mutation_result": mutation_result,
			}
	elif not effects.is_empty():
		apply_effects(effects)
	var resolved_details: Dictionary = details.duplicate(true)
	if mutation_result.get("details", {}) is Dictionary \
			and not (mutation_result.get("details", {}) as Dictionary).is_empty():
		resolved_details = (
			mutation_result.get("details", {}) as Dictionary).duplicate(true)
	var scene_background_id := str(resolved_details.get(
		"scene_background_id", "")).strip_edges()
	if not scene_background_id.is_empty():
		# The action result chose this after the pressure card was armed. Promote
		# it into the durable receipt so later echoes retain the settled location.
		pending_weekly_commitment["scene_background_id"] = scene_background_id
	for raw_flag in flag_updates:
		var flag_id := str(raw_flag).strip_edges()
		if flag_id.is_empty():
			continue
		var flag_value: Variant = flag_updates[raw_flag]
		if flag_value == null:
			flags.erase(flag_id)
		else:
			flags[flag_id] = flag_value
	if supplemental_to_cycle:
		var synthetic_record := pending_weekly_commitment.duplicate(true)
		synthetic_record["source"] = "seoul_cycle_followup"
		synthetic_record["actual_action_id"] = normalized_action
		if str(synthetic_record.get("person_id", "")).is_empty():
			synthetic_record["person_id"] = subject_id.strip_edges().to_lower()
		var baseline: Dictionary = synthetic_record.get("baseline", {}) \
			if synthetic_record.get("baseline", {}) is Dictionary else {}
		synthetic_record.erase("baseline")
		synthetic_record.erase("supplemental_to_seoul_cycle")
		synthetic_record["outcome"] = _weekly_commitment_outcome(
			baseline, _weekly_commitment_public_snapshot(
				str(synthetic_record.get("person_id", ""))))
		if not resolved_details.is_empty():
			synthetic_record["details"] = resolved_details.duplicate(true)
		if not normalized_tendency_kind.is_empty():
			synthetic_record["identity_evidence"] = {
				"kind": normalized_tendency_kind,
				"weight": TENDENCY_DELIBERATE_ACTION_WEIGHT,
				"version": TENDENCY_EVIDENCE_VERSION,
			}
		if not _append_seoul_cycle_action_followup(
				turn, synthetic_record, resolved_details):
			_restore_serialized_snapshot_exact(snapshot, false)
			pending_tint_vignette = (
				transient_snapshot["pending_tint_vignette"] as Dictionary
			).duplicate(true)
			pending_scar_vignette = str(
				transient_snapshot["pending_scar_vignette"])
			_restore_weekly_transaction_signal_owners(signal_owner_states)
			if not signals_were_blocked:
				set_block_signals(false)
			return {
				"ok": false,
				"error": "seoul_cycle_followup_failed",
				"rolled_back": true,
			}
		pending_weekly_commitment = {}
		action_points = 0
		var realized_kind := ""
		if not normalized_tendency_kind.is_empty():
			realized_kind = _add_deliberate_tendency_without_signals(
				normalized_tendency_kind)
		var transaction := {
			"ok": true,
			"supplemental": true,
			"record": synthetic_record.duplicate(true),
			"realized_kind": realized_kind,
			"threshold_crossings": _stat_threshold_crossings_since(
				thresholds_before),
			"log_entries": _action_log_entries_since(action_log_before),
			"mutation_result": mutation_result,
		}
		if success_publisher.is_valid():
			transaction["success_publisher"] = success_publisher
		_restore_weekly_transaction_signal_owners(signal_owner_states)
		if not signals_were_blocked:
			set_block_signals(false)
			if defer_public_signals:
				transaction["signals_deferred"] = true
			else:
				_emit_weekly_effect_action_public_signals(
					synthetic_record, realized_kind,
					transaction["threshold_crossings"],
					transaction["log_entries"])
				_publish_weekly_transaction_success(transaction)
		return transaction

	register_action_axis(
		normalized_axis, place_id, normalized_action, subject_id)
	if not finalize_weekly_commitment(
			normalized_action, subject_id, resolved_details,
			normalized_tendency_kind):
		_restore_serialized_snapshot_exact(snapshot, false)
		pending_tint_vignette = (
			transient_snapshot["pending_tint_vignette"] as Dictionary
		).duplicate(true)
		pending_scar_vignette = str(
			transient_snapshot["pending_scar_vignette"])
		_restore_weekly_transaction_signal_owners(signal_owner_states)
		if not signals_were_blocked:
			set_block_signals(false)
		return {"ok": false, "error": "finalize_failed", "rolled_back": true}
	var record: Dictionary = get_weekly_commitment_for_turn(turn)
	var realized_kind := (
		tendency_realized
		if realized_before.is_empty() and not tendency_realized.is_empty()
		else "")
	var transaction := {
		"ok": true,
		"record": record,
		"realized_kind": realized_kind,
		"threshold_crossings": _stat_threshold_crossings_since(
			thresholds_before),
		"log_entries": _action_log_entries_since(action_log_before),
		"mutation_result": mutation_result,
	}
	if success_publisher.is_valid():
		transaction["success_publisher"] = success_publisher
	_restore_weekly_transaction_signal_owners(signal_owner_states)
	if not signals_were_blocked:
		set_block_signals(false)
		if defer_public_signals:
			transaction["signals_deferred"] = true
		else:
			_emit_weekly_effect_action_public_signals(
				record, realized_kind, transaction["threshold_crossings"],
				transaction["log_entries"])
			_publish_weekly_transaction_success(transaction)
	return transaction

func finalize_weekly_mutation_action(
		action_id: String, axis: String, mutation: Callable,
		place_id: String = "", subject_id: String = "",
		details: Dictionary = {}, flag_updates: Dictionary = {},
		deliberate_tendency_kind: String = "", signal_owners: Array = [],
		success_publisher: Callable = Callable()) -> Dictionary:
	return finalize_weekly_effect_action(
		action_id, {}, axis, place_id, subject_id, details, flag_updates,
		deliberate_tendency_kind, false, mutation, signal_owners,
		success_publisher)

func _emit_weekly_effect_action_public_signals(
		record: Dictionary, realized_kind: String,
		threshold_crossings: Array, log_entries: Array) -> void:
	money_changed.emit(money)
	moral_tint_changed.emit(moral_tint_norm(), moral_stage())
	stats_changed.emit()
	for raw_entry in log_entries:
		if raw_entry is Dictionary:
			log_added.emit((raw_entry as Dictionary).duplicate(true))
	weekly_commitment_finalized.emit(record.duplicate(true))
	_emit_stat_threshold_crossings(threshold_crossings)
	if not realized_kind.is_empty():
		tendency_awakened.emit(realized_kind)

func _block_weekly_transaction_signal_owners(owners: Array) -> Array:
	var states: Array = []
	var seen_instance_ids: Dictionary = {}
	for raw_owner in owners:
		if not is_instance_valid(raw_owner) or raw_owner == self:
			continue
		var owner: Object = raw_owner
		var instance_id := owner.get_instance_id()
		if seen_instance_ids.has(instance_id):
			continue
		seen_instance_ids[instance_id] = true
		var was_blocked := owner.is_blocking_signals()
		states.append({"owner": owner, "was_blocked": was_blocked})
		if not was_blocked:
			owner.set_block_signals(true)
	return states

func _restore_weekly_transaction_signal_owners(states: Array) -> void:
	for raw_state in states:
		if not raw_state is Dictionary:
			continue
		var state: Dictionary = raw_state
		var owner: Variant = state.get("owner")
		if is_instance_valid(owner):
			(owner as Object).set_block_signals(bool(state.get(
				"was_blocked", false)))

func _action_log_entries_since(before: Array) -> Array:
	var overlap_limit := mini(before.size(), action_log.size())
	var overlap := 0
	for candidate in range(overlap_limit, -1, -1):
		var matches := true
		for index in range(candidate):
			if before[before.size() - candidate + index] != action_log[index]:
				matches = false
				break
		if matches:
			overlap = candidate
			break
	var entries: Array = []
	for index in range(overlap, action_log.size()):
		var entry: Variant = action_log[index]
		entries.append(entry.duplicate(true) if entry is Dictionary else entry)
	return entries

func _publish_weekly_transaction_success(transaction: Dictionary) -> void:
	var publisher: Variant = transaction.get("success_publisher", Callable())
	if publisher is Callable and (publisher as Callable).is_valid():
		(publisher as Callable).call(transaction.get("mutation_result", {}))

func _stat_threshold_crossings_since(before: Dictionary) -> Array:
	var crossings: Array = []
	for stat_name in ["investment_skill", "intelligence", "social_skill"]:
		for raw_threshold in STAT_THRESHOLDS:
			var threshold := int(raw_threshold)
			var key := "%s_%d" % [stat_name, threshold]
			if bool(unlocked_stat_thresholds.get(key, false)) \
					and not bool(before.get(key, false)):
				crossings.append({
					"stat_name": stat_name,
					"threshold": threshold,
				})
	return crossings

func _emit_stat_threshold_crossings(crossings: Array) -> void:
	var emitted: Dictionary = {}
	for raw_crossing in crossings:
		if not raw_crossing is Dictionary:
			continue
		var crossing: Dictionary = raw_crossing
		var stat_name := str(crossing.get("stat_name", ""))
		var threshold := int(crossing.get("threshold", -1))
		var key := "%s_%d" % [stat_name, threshold]
		if stat_name not in ["investment_skill", "intelligence", "social_skill"] \
				or threshold not in STAT_THRESHOLDS \
				or not bool(unlocked_stat_thresholds.get(key, false)) \
				or emitted.has(key):
			continue
		emitted[key] = true
		stat_threshold_crossed.emit(stat_name, threshold)

func publish_deferred_weekly_effect_action(transaction: Dictionary) -> bool:
	if not bool(transaction.get("ok", false)) \
			or not bool(transaction.get("signals_deferred", false)) \
			or bool(transaction.get("signals_published", false)):
		return false
	var raw_record: Variant = transaction.get("record", {})
	if not raw_record is Dictionary:
		return false
	var record: Dictionary = raw_record
	if int(record.get("turn", -1)) != turn \
			or str(record.get("actual_action_id", "")).is_empty():
		return false
	transaction["signals_published"] = true
	transaction["signals_deferred"] = false
	var raw_crossings: Variant = transaction.get("threshold_crossings", [])
	var threshold_crossings: Array = (
		raw_crossings if raw_crossings is Array else [])
	var raw_log_entries: Variant = transaction.get("log_entries", [])
	var log_entries: Array = raw_log_entries if raw_log_entries is Array else []
	_emit_weekly_effect_action_public_signals(
		record, str(transaction.get("realized_kind", "")), threshold_crossings,
		log_entries)
	_publish_weekly_transaction_success(transaction)
	return true

func _append_seoul_cycle_action_followup(
		commitment_turn: int, action_record: Dictionary,
		action_details: Dictionary) -> bool:
	var bundle_id := str(action_record.get("pressure_id", "")).strip_edges()
	var action_id := str(action_record.get(
		"actual_action_id", "")).strip_edges().to_lower()
	if bundle_id.is_empty() or action_id.is_empty():
		return false
	for index in range(weekly_commitments.size() - 1, -1, -1):
		var raw_record: Variant = weekly_commitments[index]
		if not raw_record is Dictionary \
				or int((raw_record as Dictionary).get("turn", -1)) \
					!= commitment_turn:
			continue
		var record: Dictionary = (raw_record as Dictionary).duplicate(true)
		var details: Dictionary = record.get("details", {}) \
			if record.get("details", {}) is Dictionary else {}
		var week_baseline: Variant = details.get("week_baseline", {})
		if str(record.get("source", "")) != "seoul_cycle" \
				or str(details.get("execution", "")) != "seoul_cycle" \
				or not week_baseline is Dictionary \
				or (week_baseline as Dictionary).is_empty():
			return false
		var followups: Array = details.get("action_followups", []) \
			if details.get("action_followups", []) is Array else []
		for raw_followup in followups:
			if raw_followup is Dictionary \
					and str((raw_followup as Dictionary).get(
						"bundle_id", "")) == bundle_id:
				return false
		followups.append({
			"bundle_id": bundle_id,
			"action_id": action_id,
			"turn": commitment_turn,
			"outcome": (
				(action_record.get("outcome", {}) as Dictionary).duplicate(true)
				if action_record.get("outcome", {}) is Dictionary else {}
			),
			"details": action_details.duplicate(true),
		})
		if action_record.get("identity_evidence", {}) is Dictionary \
				and not (action_record.get("identity_evidence", {}) as Dictionary).is_empty():
			followups[-1]["identity_evidence"] = (
				action_record.get("identity_evidence", {}) as Dictionary
			).duplicate(true)
		details["action_followups"] = followups
		record["details"] = details
		record["outcome"] = _weekly_commitment_outcome(
			week_baseline as Dictionary,
			_weekly_commitment_public_snapshot(str(record.get("person_id", ""))))
		weekly_commitments[index] = record
		return true
	return false

func _restore_serialized_snapshot_exact(
		snapshot: Dictionary, emit_public_stats: bool = true) -> void:
	# The general save loader performs compatibility normalization. Transaction
	# rollback must then restore every serialized value byte-for-byte so a
	# migration or profile-dependent default cannot become part of a failed
	# action. The loader normally publishes stats; suppress that intermediate
	# normalized state and expose at most one signal after exact restoration.
	var signals_were_blocked := is_blocking_signals()
	if not signals_were_blocked:
		set_block_signals(true)
	load_from_dict(snapshot)
	for raw_key in snapshot:
		var value: Variant = snapshot[raw_key]
		if value is Dictionary or value is Array:
			value = value.duplicate(true)
		set(str(raw_key), value)
	if not signals_were_blocked:
		set_block_signals(false)
	if emit_public_stats:
		stats_changed.emit()
func finalize_weekly_commitment(action_id: String, subject_id: String = "",
		details: Dictionary = {}, deliberate_tendency_kind: String = "") -> bool:
	if pending_weekly_commitment.is_empty():
		return false
	if int(pending_weekly_commitment.get("turn", -1)) != turn:
		pending_weekly_commitment = {}
		return false
	var normalized_action := action_id.strip_edges().to_lower()
	var normalized_tendency_kind := deliberate_tendency_kind.strip_edges().to_lower()
	var choice_id := str(pending_weekly_commitment.get("choice_id", ""))
	if normalized_action.is_empty() \
			or not weekly_commitment_action_matches(choice_id, normalized_action):
		return false
	if not normalized_tendency_kind.is_empty() \
			and not tendency.has(normalized_tendency_kind):
		return false
	if has_weekly_commitment_for_turn(turn):
		pending_weekly_commitment = {}
		action_points = 0
		stats_changed.emit()
		return false
	var record := pending_weekly_commitment.duplicate(true)
	record["actual_action_id"] = normalized_action
	if str(record.get("person_id", "")).is_empty():
		record["person_id"] = subject_id.strip_edges().to_lower()
	var return_cost := _consume_forgone_path_return(
		choice_id, str(record.get("person_id", "")))
	if not return_cost.is_empty():
		record["return_cost"] = return_cost
	var baseline: Dictionary = record.get("baseline", {})
	record.erase("baseline")
	record["outcome"] = _weekly_commitment_outcome(
		baseline, _weekly_commitment_public_snapshot(str(record.get("person_id", ""))))
	if not details.is_empty():
		record["details"] = details.duplicate(true)
	var forgone_updates := _register_forgone_path_debts(record)
	if not forgone_updates.is_empty():
		record["forgone_debts"] = forgone_updates
	var chapter_intent_id := str(record.get("chapter_intent_id", "")).strip_edges()
	if not chapter_intent_id.is_empty() and not flags.has("chapter_intent_id"):
		flags["chapter_intent_id"] = chapter_intent_id
		flags["chapter_intent_turn"] = turn
	record["echoed_turn"] = -1
	if not normalized_tendency_kind.is_empty():
		record["identity_evidence"] = {
			"kind": normalized_tendency_kind,
			"weight": TENDENCY_DELIBERATE_ACTION_WEIGHT,
			"version": TENDENCY_EVIDENCE_VERSION,
		}
	weekly_commitments.append(record)
	while weekly_commitments.size() > 16:
		weekly_commitments.pop_front()
	pending_weekly_commitment = {}
	# 직접 결정 주간의 대가는 다른 두 길을 이번 주에 실행하지 못하는 것이다.
	# Quiet/Echo 루틴은 별도 경로라 이 닫힘의 영향을 받지 않는다.
	action_points = 0
	var realized_kind := ""
	var thresholds_before_identity: Dictionary = (
		unlocked_stat_thresholds.duplicate(true))
	if not normalized_tendency_kind.is_empty():
		realized_kind = _add_deliberate_tendency_without_signals(
			normalized_tendency_kind)
	stats_changed.emit()
	weekly_commitment_finalized.emit(record.duplicate(true))
	_emit_stat_threshold_crossings(
		_stat_threshold_crossings_since(thresholds_before_identity))
	if not realized_kind.is_empty():
		tendency_awakened.emit(realized_kind)
	return true

## Authored foreground choices can replace the generic AP decision for a direct
## week. The record stores data keys, never localized prose, so saves remain
## language-safe and can be rendered again after a locale change.
func record_story_weekly_commitment(event_id: String, choice_index: int,
		baseline: Dictionary, forgone_choice_indexes: Array[int],
		contract: Dictionary = {}) -> bool:
	var normalized_event_id := event_id.strip_edges()
	if normalized_event_id.is_empty() or choice_index < 0 \
			or has_weekly_commitment_for_turn(turn):
		return false
	var axis := str(contract.get("axis", "")).strip_edges().to_lower()
	if axis not in ["money", "human"]:
		axis = ""
	var person_id := str(contract.get("person_id", "")).strip_edges()
	var scene_background_id := str(contract.get(
		"scene_background_id", "")).strip_edges()
	var record := {
		"turn": turn,
		"source": "story_event",
		"pressure_id": "story:%s" % normalized_event_id,
		"pressure_family": "story",
		"choice_id": "story:%s:%d" % [normalized_event_id, choice_index],
		"actual_action_id": "story_choice",
		"person_id": person_id,
		"forgone_ids": [],
		"story_event_id": normalized_event_id,
		"story_choice_index": choice_index,
		"forgone_choice_indexes": forgone_choice_indexes.duplicate(),
		"week_kind": str(contract.get("week_kind", "decision")),
		"axis": axis,
		"consequence_timing": str(contract.get("consequence_timing", "immediate")),
		"outcome": _weekly_commitment_outcome(
			baseline, _weekly_commitment_public_snapshot(person_id)),
		"echoed_turn": -1,
	}
	if not scene_background_id.is_empty():
		record["scene_background_id"] = scene_background_id
	if not axis.is_empty():
		register_action_axis(axis, "", "story:%s" % normalized_event_id, person_id)
	pending_weekly_commitment = {}
	weekly_commitments.append(record)
	while weekly_commitments.size() > 16:
		weekly_commitments.pop_front()
	# The authored choice is the whole week's action. No second AP settlement.
	action_points = 0
	stats_changed.emit()
	weekly_commitment_finalized.emit(record.duplicate(true))
	return true

## Seoul Cycle replaces the ordinary AP picker for its week. Its saved
## capacity is already the scarce input, so this transaction must not depend
## on a leftover AP counter while still producing the same public weekly
## ledger used by echoes, monthly axis history, and long-run review.
func finalize_seoul_cycle_weekly_commitment(
		commitment: Dictionary, effects: Dictionary,
		axis: String, place_id: String = "") -> Dictionary:
	var commitment_turn := int(commitment.get("turn", turn))
	var choice_id := str(commitment.get(
		"choice_id", "")).strip_edges().to_lower()
	var normalized_axis := axis.strip_edges().to_lower()
	var details: Dictionary = commitment.get("details", {}) \
		if commitment.get("details", {}) is Dictionary else {}
	if commitment_turn != turn or choice_id.is_empty() \
			or normalized_axis not in ["money", "human"] \
			or str(details.get("execution", "")) != "seoul_cycle" \
			or has_weekly_commitment_for_turn(turn) \
			or has_pending_weekly_commitment(turn):
		return {"ok": false, "error": "invalid_seoul_cycle_commitment"}
	var person_id := str(commitment.get("person_id", "")).strip_edges()
	var baseline := _weekly_commitment_public_snapshot(person_id)
	if not effects.is_empty():
		apply_effects(effects)
	register_action_axis(
		normalized_axis, place_id, choice_id, person_id)
	details["week_baseline"] = baseline.duplicate(true)
	var record := {
		"turn": turn,
		"source": "seoul_cycle",
		"pressure_id": str(commitment.get("pressure_id", "")),
		"pressure_family": "seoul_cycle",
		"choice_id": choice_id,
		"actual_action_id": choice_id,
		"person_id": person_id,
		"axis": normalized_axis,
		"forgone_ids": (commitment.get("forgone_ids", []) as Array).duplicate() \
			if commitment.get("forgone_ids", []) is Array else [],
		"outcome": _weekly_commitment_outcome(
			baseline, _weekly_commitment_public_snapshot(person_id)),
		"details": details.duplicate(true),
		"echoed_turn": -1,
	}
	weekly_commitments.append(record)
	while weekly_commitments.size() > 16:
		weekly_commitments.pop_front()
	pending_weekly_commitment = {}
	action_points = 0
	stats_changed.emit()
	weekly_commitment_finalized.emit(record.duplicate(true))
	return {"ok": true, "record": record.duplicate(true)}

## Compatibility for pre-ORDER-37 callers and old checks.
func record_story_boss_commitment(event_id: String, choice_index: int,
		baseline: Dictionary, forgone_choice_indexes: Array[int]) -> bool:
	return record_story_weekly_commitment(event_id, choice_index, baseline,
		forgone_choice_indexes, {"week_kind": "boss"})

func is_story_weekly_commitment_record(record: Dictionary) -> bool:
	return str(record.get("source", "")) in ["story_event", "story_boss"]

func has_story_weekly_commitment(commitment_turn: int = -1) -> bool:
	var resolved_turn: int = turn if commitment_turn < 0 else commitment_turn
	return is_story_weekly_commitment_record(get_weekly_commitment_for_turn(resolved_turn))

func has_story_boss_commitment(commitment_turn: int = -1) -> bool:
	var resolved_turn: int = turn if commitment_turn < 0 else commitment_turn
	var record: Dictionary = get_weekly_commitment_for_turn(resolved_turn)
	if str(record.get("source", "")) == "story_boss":
		return true
	return str(record.get("source", "")) == "story_event" \
			and str(record.get("week_kind", "")) == "boss"

func has_weekly_commitment_for_turn(commitment_turn: int) -> bool:
	for index in range(weekly_commitments.size() - 1, -1, -1):
		var value = weekly_commitments[index]
		if value is Dictionary and int(value.get("turn", -1)) == commitment_turn:
			return true
	return false

func get_weekly_commitment_for_turn(commitment_turn: int) -> Dictionary:
	for index in range(weekly_commitments.size() - 1, -1, -1):
		var value = weekly_commitments[index]
		if value is Dictionary and int(value.get("turn", -1)) == commitment_turn:
			return (value as Dictionary).duplicate(true)
	return {}

## A Seoul-cycle week has one player commitment, followed by zero or more
## threshold/world scenes that are consequences of that same allocation.
## Attach those scene receipts to the existing record instead of inventing a
## second weekly choice that would overwrite what the player actually did.
func append_weekly_commitment_followup(
		commitment_turn: int, followup: Dictionary) -> bool:
	var kind := str(followup.get("kind", "")).strip_edges()
	var bundle_id := str(followup.get("bundle_id", "")).strip_edges()
	if kind not in ["node_trigger", "world"] or bundle_id.is_empty():
		return false
	for index in range(weekly_commitments.size() - 1, -1, -1):
		var raw_record: Variant = weekly_commitments[index]
		if not raw_record is Dictionary \
				or int((raw_record as Dictionary).get("turn", -1)) \
					!= commitment_turn:
			continue
		var record: Dictionary = (raw_record as Dictionary).duplicate(true)
		var details: Dictionary = record.get("details", {}) \
			if record.get("details", {}) is Dictionary else {}
		if str(details.get("execution", "")) != "seoul_cycle":
			return false
		var followups: Array = details.get("followups", []) \
			if details.get("followups", []) is Array else []
		for raw_existing in followups:
			if raw_existing is Dictionary \
					and str((raw_existing as Dictionary).get("kind", "")) == kind \
					and str((raw_existing as Dictionary).get(
						"bundle_id", "")) == bundle_id:
				return true
		var durable := followup.duplicate(true)
		durable["turn"] = commitment_turn
		followups.append(durable)
		details["followups"] = followups
		record["details"] = details
		weekly_commitments[index] = record
		return true
	return false

func refresh_seoul_cycle_weekly_commitment(commitment_turn: int) -> bool:
	for index in range(weekly_commitments.size() - 1, -1, -1):
		var raw_record: Variant = weekly_commitments[index]
		if not raw_record is Dictionary \
				or int((raw_record as Dictionary).get("turn", -1)) \
					!= commitment_turn:
			continue
		var record: Dictionary = (raw_record as Dictionary).duplicate(true)
		var details: Dictionary = record.get("details", {}) \
			if record.get("details", {}) is Dictionary else {}
		var baseline: Variant = details.get("week_baseline", {})
		if str(details.get("execution", "")) != "seoul_cycle" \
				or not baseline is Dictionary \
				or (baseline as Dictionary).is_empty():
			return false
		record["outcome"] = _weekly_commitment_outcome(
			baseline as Dictionary,
			_weekly_commitment_public_snapshot(str(record.get("person_id", ""))))
		weekly_commitments[index] = record
		return true
	return false

func get_unresolved_weekly_commitments(max_count: int = 2) -> Array:
	var unresolved: Array = []
	if max_count <= 0:
		return unresolved
	for value in weekly_commitments:
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		if int(record.get("turn", turn)) >= turn or int(record.get("echoed_turn", -1)) >= 0:
			continue
		unresolved.append(record.duplicate(true))
	while unresolved.size() > max_count:
		unresolved.pop_front()
	return unresolved

func consume_weekly_commitment_echoes(max_count: int = 2) -> Array:
	var unresolved_indices: Array[int] = []
	for index in range(weekly_commitments.size()):
		var value = weekly_commitments[index]
		if not value is Dictionary:
			continue
		var record: Dictionary = value
		if int(record.get("turn", turn)) < turn and int(record.get("echoed_turn", -1)) < 0:
			unresolved_indices.append(index)
	var returned: Array = []
	var first_returned := maxi(0, unresolved_indices.size() - maxi(0, max_count))
	for position in range(unresolved_indices.size()):
		var record_index := unresolved_indices[position]
		var updated: Dictionary = weekly_commitments[record_index]
		updated["echoed_turn"] = turn
		weekly_commitments[record_index] = updated
		if position >= first_returned:
			returned.append(updated.duplicate(true))
	return returned

func _register_action_place(place_id: String, axis: String) -> void:
	if not place_id in ["home", "store", "work", "river", "city", "underground", "expedition", "racetrack"]:
		return
	var visit: Dictionary = action_places_this_week.get(place_id, {
		"count": 0,
		"money": 0,
		"human": 0,
	}).duplicate(true)
	visit["count"] = int(visit.get("count", 0)) + 1
	visit[axis] = int(visit.get(axis, 0)) + 1
	action_places_this_week[place_id] = visit
	if recent_action_places.is_empty() or str(recent_action_places[-1]) != place_id:
		recent_action_places.append(place_id)
		while recent_action_places.size() > 8:
			recent_action_places.pop_front()

const ACTION_PLACE_ECHO_FAMILIES := {
	"money:home": ["self_development", "study", "spec"],
	"money:store": ["finance", "money", "daily_life"],
	"money:work": ["jobs", "job", "career", "work", "workplace", "spec", "side_job"],
	"money:river": ["self_development", "creative"],
	"money:city": ["social", "network", "career"],
	"money:underground": ["investment", "finance", "gambling", "risk", "holdem"],
	"money:expedition": ["gambling", "casino", "racetrack", "risk"],
	"money:racetrack": ["gambling", "racetrack", "risk"],
	"human:home": ["health", "rest", "daily_life", "family", "relationship"],
	"human:store": ["relationship", "romance", "social", "daeun"],
	"human:river": ["health", "rest", "leisure", "social", "relationship"],
	"human:city": ["relationship", "romance", "social", "network"],
}

const ACTION_ID_ECHO_FAMILIES := {
	"apply": ["jobs", "job", "career", "work", "workplace"],
	"resume": ["jobs", "job", "career", "work", "spec"],
	"interview": ["jobs", "job", "career", "work", "spec", "social"],
	"side_shift": ["jobs", "work", "side_job", "money", "daily_life"],
	"save": ["finance", "money", "daily_life", "daily"],
	"rest": ["health", "rest", "mental", "daily_life"],
	"study": ["self_development", "study", "spec"],
	"study_read": ["self_development", "study", "spec"],
	"study_exercise": ["health", "rest", "self_development", "study"],
	"study_meditation": ["health", "rest", "mental", "self_development"],
	"study_invest": ["investment", "finance", "self_development", "study"],
	"contact": ["relationship", "romance", "social", "family"],
	"date": ["relationship", "romance", "social"],
	"gift": ["relationship", "romance", "social"],
	"network": ["social", "network", "career"],
	"vip_network": ["social", "network", "career"],
	"invest_buy": ["investment", "finance", "money", "risk"],
	"invest_sell": ["investment", "finance", "money", "risk"],
	"invest_leverage": ["investment", "finance", "money", "risk"],
	"startup": ["career", "work", "workplace", "side_job"],
	"create": ["career", "creative", "side_job"],
	"gamble_racetrack": ["gambling", "racetrack", "risk"],
	"gamble_holdem": ["gambling", "holdem", "risk"],
	"gamble_scalping": ["investment", "gambling", "risk"],
	"gamble_casino": ["gambling", "casino", "risk"],
}

func _register_action_record(action_id: String, axis: String, place_id: String,
		subject_id: String) -> void:
	var normalized_id := action_id.strip_edges().to_lower()
	if normalized_id.is_empty():
		return
	var families: Array[String] = []
	for raw_family in ACTION_ID_ECHO_FAMILIES.get(normalized_id, []):
		var family := str(raw_family)
		if not family.is_empty() and not families.has(family):
			families.append(family)
	for raw_family in ACTION_PLACE_ECHO_FAMILIES.get("%s:%s" % [axis, place_id], []):
		var family := str(raw_family)
		if not family.is_empty() and not families.has(family):
			families.append(family)
	var normalized_subject := subject_id.strip_edges().to_lower()
	if not normalized_subject.is_empty() and not families.has(normalized_subject):
		families.append(normalized_subject)
	action_records_this_week.append({
		"id": normalized_id,
		"axis": axis,
		"place": place_id,
		"subject": normalized_subject,
		"families": families,
	})

func _remember_action_week(money_count: int, human_count: int) -> void:
	recent_action_weeks.append({
		"turn": turn,
		"money": money_count,
		"human": human_count,
		"places": action_places_this_week.duplicate(true),
		"actions": action_records_this_week.duplicate(true),
	})
	while recent_action_weeks.size() > 2:
		recent_action_weeks.pop_front()

func _merge_action_echo(target: Dictionary, family: String, strength: float) -> void:
	if family.is_empty():
		return
	target[family] = maxf(float(target.get(family, 0.0)), strength)

## 최근 행동이 어떤 사건 계열을 부를 수 있는지 반환한다.
## 최신 주=1.0, 한 주 전은 편성 데이터의 강도. EventManager가 가중치로 변환한다.
func get_recent_action_echoes(prior_week_strength: float = 0.55) -> Dictionary:
	var echoes: Dictionary = {}
	var total_weeks := recent_action_weeks.size()
	for index in range(total_weeks):
		var week: Dictionary = recent_action_weeks[index]
		var strength := 1.0 if index == total_weeks - 1 else prior_week_strength
		var money_count := int(week.get("money", 0))
		var human_count := int(week.get("human", 0))
		var places: Dictionary = week.get("places", {})
		var placed_money := 0
		var placed_human := 0
		for place_id in places:
			var visit: Dictionary = places.get(place_id, {})
			for axis in ["money", "human"]:
				var count := int(visit.get(axis, 0))
				if count <= 0:
					continue
				if axis == "money":
					placed_money += count
				else:
					placed_human += count
				for family in ACTION_PLACE_ECHO_FAMILIES.get("%s:%s" % [axis, place_id], []):
					_merge_action_echo(echoes, str(family), strength)
		# 매수·매도는 장소 없이 등록된다. 다른 돈축 행동과 같은 주여도 남은 횟수로 구분한다.
		if money_count > placed_money:
			_merge_action_echo(echoes, "investment", strength)
			_merge_action_echo(echoes, "finance", strength)
			_merge_action_echo(echoes, "money", strength)
		# 방어적 폴백. 현재 사람축 행동은 모두 장소를 전달하지만 저장 호환을 위해 남긴다.
		if human_count > placed_human:
			_merge_action_echo(echoes, "health", strength)
			_merge_action_echo(echoes, "rest", strength)
			_merge_action_echo(echoes, "relationship", strength)
	return echoes

func get_recent_action_records(prior_week_strength: float = 0.55) -> Array:
	var records: Array = []
	var total_weeks := recent_action_weeks.size()
	for offset in range(total_weeks):
		var week_index := total_weeks - 1 - offset
		var week: Dictionary = recent_action_weeks[week_index]
		var actions = week.get("actions", [])
		if not actions is Array:
			continue
		var strength := 1.0 if offset == 0 else prior_week_strength
		for action_index in range(actions.size() - 1, -1, -1):
			if not actions[action_index] is Dictionary:
				continue
			var record: Dictionary = actions[action_index].duplicate(true)
			record["strength"] = strength
			record["week_turn"] = int(week.get("turn", 0))
			record["slot"] = action_index
			records.append(record)
	return records

func get_recent_action_record_for_families(families: Array,
		prior_week_strength: float = 0.55) -> Dictionary:
	var wanted: Dictionary = {}
	for raw_family in families:
		var family := str(raw_family).to_lower()
		if not family.is_empty():
			wanted[family] = true
	for raw_record in get_recent_action_records(prior_week_strength):
		var record: Dictionary = raw_record
		for raw_family in record.get("families", []):
			var family := str(raw_family).to_lower()
			if wanted.has(family):
				var matched := record.duplicate(true)
				matched["matched_family"] = family
				return matched
	return {}

func get_latest_action_records(max_count: int = 2) -> Array:
	if recent_action_weeks.is_empty() or max_count <= 0:
		return []
	var latest = recent_action_weeks[-1].get("actions", [])
	if not latest is Array:
		return []
	var records: Array = []
	var seen: Dictionary = {}
	for action_index in range(latest.size() - 1, -1, -1):
		if not latest[action_index] is Dictionary:
			continue
		var record: Dictionary = latest[action_index]
		var identity: String = "%s:%s" % [str(record.get("id", "")), str(record.get("subject", ""))]
		if identity == ":" or seen.has(identity):
			continue
		seen[identity] = true
		records.push_front(record.duplicate(true))
		if records.size() >= max_count:
			break
	return records

# 주가 끝날 때 한 번 호출 — 그 주를 무엇에 썼는지 정산한다.
# 사람축을 한 번이라도 챙긴 주는 마모를 리셋. 돈에만 갈아넣은 주가 쌓이면 서서히 마모.
func finalize_action_axis_week(apply_weekly_wear: bool = true) -> void:
	var money_count := int(action_axis_this_week.get("money", 0))
	var human_count := int(action_axis_this_week.get("human", 0))
	_remember_action_week(money_count, human_count)
	var used_money := money_count > 0
	var used_human := human_count > 0
	if used_money and used_human:
		both_axes_weeks_total += 1
	elif used_money:
		money_only_weeks_total += 1
	elif used_human:
		human_only_weeks_total += 1
	else:
		unmarked_weeks_total += 1
	classified_weeks_total += 1
	if money_count > 0:
		money_weeks_total += 1
		month_money_weeks += 1
	if human_count > 0:
		human_weeks_total += 1
		month_human_weeks += 1
	if apply_weekly_wear and human_count > 0:
		grind_streak_weeks = 0
	elif apply_weekly_wear and money_count > 0:
		grind_streak_weeks += 1
		if grind_streak_weeks % 4 == 0:
			modify_stat("mental", -1)
			# 루프 드립은 총 -20까지만 — 240주 그라인더가 도덕 예산을 루프만으로 태우지 못하게
			if loop_tint_spent > -20.0:
				shift_moral_tint(-1.0)
				loop_tint_spent -= 1.0
			add_log(LocaleManager.ui(
				"한 달 내내 돈 쪽으로만 시간이 흘렀다. 피로가 조금 남았다.",
				"A full month went only toward money. A little fatigue remained."
			), "system")
	action_axis_this_week = {"money": 0, "human": 0}
	action_places_this_week = {}
	action_records_this_week = []

func restore_ap():
	action_points = max_action_points
	month_focus = ""
	stats_changed.emit()

func get_current_title() -> String:
	if mental <= 12: return LocaleManager.ui("번아웃 직전", "Near Burnout")
	if mental <= 20: return LocaleManager.ui("벼랑 끝의 청년", "On the Edge")
	if get_total_asset_value() < -50_000_000: return LocaleManager.ui("파산 위기자", "Bankruptcy Risk")
	# 삶의 모양 티어 — 자산보다 먼저. 칭호가 잔고가 아니라 삶의 모양을 비춘다.
	# 결혼 판정은 예식 아크 기준(_romance_is_married 미러) — 잃었으면(이혼/떠남) 내려간다.
	if (flags.get("arc_daeun_wedding_day_seen", false) and not flags.get("daeun_divorced", false)) \
			or (flags.get("arc_jiyeon_wedding_gap_seen", false) and not flags.get("jiyeon_left", false)):
		return LocaleManager.ui("가정을 이룬 사람", "Built a Home")
	if (flags.get("daeun_romance_started", false) and not flags.get("daeun_divorced", false)) \
			or (flags.get("jiyeon_romance_started", false) and not flags.get("jiyeon_left", false)):
		return LocaleManager.ui("누군가의 사람", "Someone's Person")
	var total = get_total_asset_value()
	if total >= 3_000_000_000: return LocaleManager.ui("강남드림 달성자", "Gangnam Dreamer")
	if total >= 500_000_000: return LocaleManager.ui("신흥 자산가", "Emerging Wealth")
	if total >= 100_000_000: return LocaleManager.ui("중산층 진입", "Middle Class")
	# 비정석 특수 상태
	if flags.get("creator_viral", false): return LocaleManager.ui("크리에이터", "Creator")
	if flags.get("startup_exit", false): return LocaleManager.ui("스타트업 엑시터", "Startup Exiter")
	if flags.get("startup_launched", false): return LocaleManager.ui("창업가", "Founder")
	if flags.get("creator_monetized", false): return LocaleManager.ui("유튜버", "YouTuber")
	if flags.get("creator_started", false): return LocaleManager.ui("콘텐츠 크리에이터", "Content Creator")
	# 루틴 누적 티어 (AP_REDESIGN 루틴 심화) — 몸과 머리에 쌓인 시간이 이름이 된다.
	if int(flags.get("study_count_exercise", 0)) >= 12: return LocaleManager.ui("몸이 기억하는 사람", "Kept the Habit")
	if int(flags.get("study_count_read", 0)) >= 20: return LocaleManager.ui("읽는 사람", "The Reader")
	var diff = route_orthodox - route_unorthodox
	if diff >= 18: return LocaleManager.ui("엘리트 코스", "Elite Track")
	if diff >= 8: return LocaleManager.ui("착실한 청년", "Diligent Striver")
	if diff <= -18: return LocaleManager.ui("위험한 몽상가", "Dangerous Dreamer")
	if diff <= -8: return LocaleManager.ui("이단아", "Outlier")
	if route_orthodox >= 10 and route_unorthodox >= 10: return LocaleManager.ui("내 방식대로", "My Own Way")
	if get_total_asset_value() >= 3_000_000_000: return LocaleManager.ui("강남 입성자", "Gangnam Resident")
	if housing == "apartment" and job_tenure >= 12: return LocaleManager.ui("안정적인 직장인", "Stable Worker")
	var job_search_evidence := bool(flags.get("resume_polished", false))
	var v2_run := bool(core_loop_v2_state.get("enabled", false))
	if v2_run:
		job_search_evidence = job_search_evidence \
			or bool(flags.get("opening_interview_application_sent", false))
		var raw_application_statuses: Variant = core_loop_v2_state.get(
			"application_statuses", {})
		if not job_search_evidence and raw_application_statuses is Dictionary:
			for raw_status in (raw_application_statuses as Dictionary).values():
				if not str(raw_status).strip_edges().is_empty():
					job_search_evidence = true
					break
	else:
		job_search_evidence = job_search_evidence \
			or bool(flags.get("mindset_investor", false)) \
			or bool(flags.get("mindset_saver", false))
	if current_job.is_empty() and turn >= 8 and job_search_evidence:
		return LocaleManager.ui("취업 준비생", "Job Seeker")
	if housing == "gosiwon" and turn >= 18: return LocaleManager.ui("고시원 장기거주자", "Long-Term Goshiwon Tenant")
	if turn <= 4: return LocaleManager.ui("서울 상경 초보", "Seoul Newcomer")
	return LocaleManager.ui("서울 생존자", "Seoul Survivor")

func add_route_point(route_type: String, focus_label: String = ""):
	if route_type == "orthodox":
		route_orthodox += 1
	elif route_type == "unorthodox":
		route_unorthodox += 1
	if month_focus.is_empty() and not focus_label.is_empty():
		month_focus = focus_label

func get_route_identity() -> String:
	var diff = route_orthodox - route_unorthodox
	var total = route_orthodox + route_unorthodox
	if total == 0: return LocaleManager.ui("📍 방향 없음", "📍 No Direction")
	if diff >= 15: return LocaleManager.ui("🏆 정석 엘리트", "🏆 Orthodox Elite")
	if diff >= 7:  return LocaleManager.ui("📘 정석 지향", "📘 Orthodox Leaning")
	if diff <= -15: return LocaleManager.ui("🔥 완전 아웃사이더", "🔥 Full Outsider")
	if diff <= -7:  return LocaleManager.ui("🌊 비정석 지향", "🌊 Unorthodox Leaning")
	return LocaleManager.ui("⚖️ 균형형", "⚖️ Balanced")

func get_route_label() -> String:
	return LocaleManager.ui("%s  (정석 %d / 비정석 %d)", "%s  (Orthodox %d / Unorthodox %d)") % [
		get_route_identity(), route_orthodox, route_unorthodox
	]

# ── 플레이 스타일 진단 (분석요소) ──────────────────────────────
# 런 종료 시 플레이어의 행동 패턴을 한 줄로 분류. 도달 자산이 아니라
# "어떻게 살았는가"를 비춰주는 거울. 리플레이 동기 부여.
func get_playstyle_label() -> String:
	var total: float = float(get_total_asset_value())
	var gamble: int = int(gambling_tendency)
	var addict: int = int(addiction_tendency)
	var diff: int = route_orthodox - route_unorthodox
	# 우선순위: 극단 패턴부터
	if addict >= 60 or gamble >= 60:
		return LocaleManager.ui("🎰 승부사 — 한 방에 모든 걸 건 사람", "🎰 Gambler — staked everything on one hit")
	if peak_asset >= 1_000_000_000 and total < peak_asset * 0.4:
		return LocaleManager.ui("📉 롤러코스터 — 정점에서 미끄러진 사람", "📉 Rollercoaster — slid down from the peak")
	if has_any_close_relationship() and reputation >= 60:
		return LocaleManager.ui("🤝 관계형 — 사람으로 버틴 사람", "🤝 Relationship-Driven — survived through people")
	if diff >= 12:
		return LocaleManager.ui("📘 원칙주의자 — 규칙대로 끝까지 간 사람", "📘 Principled — stayed with the rules to the end")
	if diff <= -12:
		return LocaleManager.ui("🔥 개척자 — 남들 안 가는 길로 간 사람", "🔥 Trailblazer — took the road others avoided")
	if health <= 35 or mental <= 35:
		return LocaleManager.ui("🥀 소진형 — 자신을 갈아 넣은 사람", "🥀 Burnout Type — spent yourself to keep going")
	if housing == "gosiwon" and turn >= 120:
		return LocaleManager.ui("🪨 생존형 — 바닥에서 끝까지 버틴 사람", "🪨 Survivor — endured from the bottom to the end")
	if events_seen >= 80:
		return LocaleManager.ui("🧭 탐험가 — 모든 문을 열어본 사람", "🧭 Explorer — opened every door")
	return LocaleManager.ui("⚖️ 균형형 — 중심을 잃지 않은 사람", "⚖️ Balanced — kept your center")

# ── 성향 시스템 ────────────────────────────────────────────────
func add_tendency(kind: String, amount: int = 1):
	if not tendency.has(kind):
		return
	tendency[kind] = int(tendency[kind]) + amount
	stats_changed.emit()
	# 한 행동은 방금 쌓은 성향만 자각시킬 수 있다. 투자 행동이 이미 앞선
	# 직장 점수를 뒤늦게 확정하는 식의 반대 경로 자각을 금지한다.
	check_tendency_realization(kind)

## 플레이어가 화면에서 직접 확정한 행동만 한 칸의 정체성 증거로 기록한다.
## 3회가 12점 문을 넘고, 한 행동(4점) 차이가 기존 격차 문과 정확히 맞는다.
func add_deliberate_tendency(kind: String):
	add_tendency(kind, TENDENCY_DELIBERATE_ACTION_WEIGHT)

## A weekly transaction must become fully observable only after its receipt,
## pending lock, AP close, score, and possible route realization all agree.
## Suppress the intermediate stat/passive signals and replay the public wake-up
## after the caller has completed the transaction boundary.
func _add_deliberate_tendency_without_signals(kind: String) -> String:
	if not tendency.has(kind):
		return ""
	var signals_were_blocked := is_blocking_signals()
	if not signals_were_blocked:
		set_block_signals(true)
	tendency[kind] = int(tendency[kind]) + TENDENCY_DELIBERATE_ACTION_WEIGHT
	var realized_kind := check_tendency_realization(kind)
	if not signals_were_blocked:
		set_block_signals(false)
	return realized_kind

func has_investor_route_identity() -> bool:
	return player_route == CHAPTER5_CAUSAL_ROUTE.ENTRY_PLAYER_ROUTE \
		and bool(flags.get("route_invest", false))

func _normalized_tendency_scores(raw_scores: Variant) -> Dictionary:
	var normalized := {"career": 0, "invest": 0, "found": 0}
	if not raw_scores is Dictionary:
		return normalized
	for kind in normalized:
		var raw_value: Variant = (raw_scores as Dictionary).get(kind, 0)
		if (raw_value is int or raw_value is float) \
				and is_finite(float(raw_value)):
			normalized[kind] = maxi(0, int(raw_value))
	return normalized

func _tendency_kind_for_player_route(route: String) -> String:
	match route:
		"직장형":
			return "career"
		"투자형":
			return "invest"
		"창업형":
			return "found"
	return ""

func _normalize_tendency_route_flags(kind: String) -> void:
	for route_flag in ["route_career", "route_invest", "route_startup"]:
		flags.erase(route_flag)
	match kind:
		"career":
			player_route = "직장형"
			flags["route_career"] = true
		"invest":
			player_route = "투자형"
			flags["route_invest"] = true
		"found":
			player_route = "창업형"
			flags["route_startup"] = true
		_:
			player_route = "none"

func _saved_route_kind(data: Dictionary) -> String:
	var raw_flags: Variant = data.get("flags", {})
	var saved_flags: Dictionary = raw_flags if raw_flags is Dictionary else {}
	var route_kind := _tendency_kind_for_player_route(
		str(data.get("player_route", "none")))
	var flagged_kinds: Array[String] = []
	for kind in ["career", "invest", "found"]:
		var flag_id: String = str({
			"career": "route_career",
			"invest": "route_invest",
			"found": "route_startup",
		}[kind])
		if bool(saved_flags.get(flag_id, false)):
			flagged_kinds.append(kind)
	if flagged_kinds.size() != 1:
		return ""
	var flagged_kind: String = flagged_kinds[0]
	if route_kind.is_empty():
		return ""
	return flagged_kind if route_kind == flagged_kind else ""

func _normalize_loaded_tendency_identity(
		data: Dictionary, saved_evidence_version: int) -> void:
	tendency = _normalized_tendency_scores(tendency)
	var realized_kind := str(tendency_realized).strip_edges().to_lower()
	var claimed_realization := not realized_kind.is_empty()
	if realized_kind not in ["career", "invest", "found"]:
		realized_kind = ""
	var saved_route_kind := _saved_route_kind(data)
	if saved_evidence_version < TENDENCY_EVIDENCE_VERSION:
		# Legacy realization always wrote one matching player_route/route flag
		# pair. A claimed realization without that pair is damaged data; never
		# manufacture a permanent route from the claim alone.
		if not realized_kind.is_empty() \
				and realized_kind != saved_route_kind:
			realized_kind = ""
			saved_route_kind = ""
		elif realized_kind.is_empty():
			realized_kind = saved_route_kind
		# Old uncommitted scores mixed direct actions with Quiet/month-end votes.
		# With no provenance, preserving them would fabricate progress under the
		# new scale. An already committed legacy route becomes one canonical V2
		# threshold receipt so the exact route also survives every later roundtrip.
		if realized_kind.is_empty():
			tendency = {"career": 0, "invest": 0, "found": 0}
		else:
			tendency = {"career": 0, "invest": 0, "found": 0}
			tendency[realized_kind] = TENDENCY_REALIZE_THRESHOLD
	elif claimed_realization and (
			realized_kind.is_empty()
			or saved_route_kind != realized_kind
			or int(tendency.get(realized_kind, 0)) < TENDENCY_REALIZE_THRESHOLD):
		# Version 2 owns an exact evidence schema. A claimed realization without
		# its earned score and one matching route/flag pair is damaged data, not a
		# repair source; fail closed instead of manufacturing a permanent route.
		realized_kind = ""
		saved_route_kind = ""
	if realized_kind.is_empty():
		tendency_realized = ""
		# Evidence-version 2 can still represent an explicitly selected legacy
		# start route. Preserve that exact one-flag pair across save/load without
		# calling it a newly earned tendency realization. Missing, mismatched, or
		# competing route flags fail closed to the modern neutral boundary.
		_normalize_tendency_route_flags(
			saved_route_kind
			if saved_evidence_version >= TENDENCY_EVIDENCE_VERSION else "")
	else:
		tendency_realized = realized_kind
		_normalize_tendency_route_flags(realized_kind)
	tendency_evidence_version = TENDENCY_EVIDENCE_VERSION

func get_dominant_tendency() -> String:
	var best := ""
	var best_v := -1
	for k in TENDENCY_KINDS:
		var v := int(tendency.get(k, 0))
		if v > best_v:
			best_v = v
			best = k
	return best if best_v > 0 else ""

func tendency_name(kind: String) -> String:
	if LocaleManager.is_english():
		return str(TENDENCY_NAMES_EN.get(kind, ""))
	return str(TENDENCY_NAMES.get(kind, ""))

## 현재 성향 라벨 (자각했으면 확정, 아니면 '~ 기질')
func get_tendency_label() -> String:
	if not tendency_realized.is_empty():
		return tendency_name(tendency_realized)
	var dom := get_dominant_tendency()
	if dom.is_empty():
		return LocaleManager.ui("아직 모르는 길", "Unknown Path")
	return tendency_name(dom) + LocaleManager.ui(" 기질", " Leaning")

## 자각 판정: 1위가 임계점 넘고 2위와 격차 충분 + 아직 미자각 → 자각한 kind 반환(없으면 "")
func check_tendency_realization(trigger_kind: String = "") -> String:
	if not tendency_realized.is_empty():
		return ""
	var ranked: Array = []
	for k in TENDENCY_KINDS:
		ranked.append([int(tendency.get(k, 0)), k])
	ranked.sort_custom(func(a, b): return a[0] > b[0])
	var top: Array = ranked[0]
	var second: Array = ranked[1]
	if not trigger_kind.is_empty() and str(top[1]) != trigger_kind:
		return ""
	if top[0] >= TENDENCY_REALIZE_THRESHOLD and (top[0] - second[0]) >= TENDENCY_REALIZE_GAP:
		tendency_realized = top[1]
		_apply_tendency_passive(top[1])
		tendency_awakened.emit(top[1])
		return top[1]
	return ""

## 자각 시 1회 보상(드라마식 정체성 = 실제 능력). 죽은 트레이트 패시브를 대체.
func _apply_tendency_passive(kind: String):
	# 자각 = '성향(route) 정체성' 확정. player_route/route 플래그를 켜서
	# 이후 route 전용 이벤트(EventManager의 player_route 조건)가 반응하게 한다.
	for pending_flag in [
		"pending_spec_career", "pending_spec_invest", "pending_spec_found",
	]:
		flags.erase(pending_flag)
	_normalize_tendency_route_flags(kind)
	match kind:
		"career":
			work_performance = clampi(work_performance + 12, 0, 100)
			modify_stat("social_skill", 3)
			flags["pending_spec_career"] = true  # 전문화 분기 이벤트 큐
		"invest":
			modify_stat("investment_skill", 6)
			modify_stat("intelligence", 2)
			flags["pending_spec_invest"] = true
		"found":
			flags["founder_awakened"] = true
			modify_stat("luck", 3)
			modify_stat("intelligence", 2)
			flags["pending_spec_found"] = true

func add_item(item_id, quantity):
	var item = DataRegistry.get_item(item_id)
	if item.is_empty():
		return
	for owned in inventory:
		if owned.get("id", "") == item_id:
			owned["quantity"] = int(owned.get("quantity", 0)) + quantity
			stats_changed.emit()
			return
	var owned_item = item.duplicate(true)
	owned_item["quantity"] = quantity
	inventory.append(owned_item)
	stats_changed.emit()

func remove_item(item_id, quantity):
	for i in range(inventory.size()):
		if inventory[i].get("id", "") == item_id:
			inventory[i]["quantity"] = int(inventory[i].get("quantity", 1)) - quantity
			if int(inventory[i]["quantity"]) <= 0:
				inventory.remove_at(i)
			stats_changed.emit()
			return true
	return false

func has_item(item_id: String) -> bool:
	for owned in inventory:
		if owned.get("id", "") == item_id and int(owned.get("quantity", 0)) > 0:
			return true
	return false

func add_log(message, log_type):
	var entry = {
		"turn": turn,
		"date": get_date_string(),
		"message": message,
		"type": log_type,
	}
	action_log.append(entry)
	if action_log.size() > 120:
		action_log.pop_front()
	log_added.emit(entry)

func get_date_string():
	return LocaleManager.ui(
		"%d년 %d월 %d주차", "%04d-%02d W%d") % [
			year, month, week_of_month]

func format_money(amount):
	return LocaleManager.format_money(float(amount))

func format_money_compact(amount) -> String:
	return LocaleManager.format_money(float(amount), true)

func notebook_motive_sentence() -> String:
	if bool(flags.get("notebook_motive_family", false)):
		return LocaleManager.ui(
			"아버지에게 다시 집을 마련해 드린다",
			"I will give my father a home again."
		)
	if bool(flags.get("notebook_motive_proof", false)):
		return LocaleManager.ui(
			"우리를 무너뜨린 세계에 내 이름으로 선다",
			"I will stand in my own name inside the world that broke us."
		)
	if bool(flags.get("notebook_motive_survival", false)):
		return LocaleManager.ui(
			"다시는 돈 앞에 무릎 꿇지 않는다",
			"I will never kneel before money again."
		)
	return LocaleManager.ui("30억. 5년 안에.", "Three billion won. Five years.")

func format_event_text(text: String, include_player_name: bool = true) -> String:
	if text.contains("{startup_credit_interest}"):
		var interest := settle_cash(STARTUP_BANK_PRINCIPAL * get_loan_rate("bank"))
		text = text.replace("{startup_credit_interest}", LocaleManager.format_whole_won(int(interest)))
	if text.contains("{month_cash_entry}"):
		var view: Dictionary = flags.get("full_story_month_cash_view", {})
		text = text.replace("{month_cash_entry}", MONTH_CASH_RECALL.entry_text(view.get("followup", {})))
	var job_name: String = get_job_display_name()
	var total_assets: float = get_total_asset_value()
	var loan_total: float = get_loan_total()
	var formatted := text \
		.replace("{job}", job_name) \
		.replace("{housing}", get_housing_name(housing)) \
		.replace("{month}", str(month)) \
		.replace("{year}", str(year)) \
		.replace("{week}", str(week_of_month)) \
		.replace("{turn}", str(turn)) \
		.replace("{cash_position}", cash_position_sentence()) \
		.replace("{money}", format_money(money)) \
		.replace("{cash}", format_money(money)) \
		.replace("{assets}", format_money(total_assets)) \
		.replace("{total_assets}", format_money(total_assets)) \
		.replace("{net_worth}", format_money(total_assets)) \
		.replace("{income}", format_money(monthly_income)) \
		.replace("{expense}", format_money(fixed_expense)) \
		.replace("{debt}", format_money(loan_total)) \
		.replace("{loan}", format_money(loan_total)) \
		.replace("{notebook_motive}", notebook_motive_sentence()) \
		.replace("{keepsake}", get_pending_housing_keepsake_name())
	return LocaleManager.format_story_player_name(formatted, player_name) \
		if include_player_name else formatted

func get_available_cash() -> float:
	# Negative `money` is the unpaid-cost ledger, not an overdraft facility.
	# Player-facing bank surfaces therefore show zero spendable cash alongside
	# the exact positive arrears amount.
	return maxf(0.0, money)

func get_arrears() -> float:
	return maxf(0.0, -money)

func cash_position_label() -> String:
	var arrears := get_arrears()
	if arrears > 0.0:
		return LocaleManager.ui("체납 %s", "ARREARS %s") % format_money(arrears)
	return LocaleManager.ui(
		"계좌 잔액 %s", "BALANCE %s") % format_money(get_available_cash())

func cash_position_sentence() -> String:
	var arrears := get_arrears()
	if arrears > 0.0:
		return LocaleManager.ui(
			"계좌 잔액은 %s이고, 밀린 비용은 %s이었다",
			"The account balance was %s, with %s in arrears"
		) % [format_money(get_available_cash()), format_money(arrears)]
	return LocaleManager.ui(
		"계좌 잔액은 %s이었다",
		"The account balance was %s"
	) % format_money(get_available_cash())

static func housing_deposit(home: String) -> int:
	return int(HOUSING_DATA.get(home, {}).get("deposit", 0))

func get_total_asset_value():
	var total = money
	for asset_id in portfolio:
		var holding: Dictionary = portfolio[asset_id]
		total += PORTFOLIO_MATH.position_equity(holding, float(market_prices.get(asset_id, holding.get("avg_price", 0.0))))
	return total + housing_deposit(housing) + R3_PROPERTY.asset_value(r3_property_settlement) \
		+ preload("res://systems/LifePaths.gd").equity_value() - get_loan_total()

## ── 경제 런 궤적/페이스 — 척추(경제 런)의 심장 ──────────────────
## 30억까지 얼마나 왔고, "우승 궤적" 대비 앞서/뒤처져 있는가.
## 매주 "안전 vs 한 방" 결정을 살리는 압박 신호. (UI 가시화는 별도)
##
## 절대 needed_cagr(50만→30억)는 시작부터 ~470%/년이라 거의 항상 포화 →
## 변별력이 없다. 그래서 상태는 *현실적 우승 궤적 벤치마크* 대비로 잡는다:
##   - 시드 단계(0~24개월): 시작자금 → 8천만(종잣돈) 선형
##   - 성장 단계(24~60개월): 8천만 → 30억 지수 성장 (후반 가속 = 베팅/복리)
## ratio = 현재자산 / 벤치마크. 중앙값 런(~2억 종착)은 'behind', 우승 런은 'on_track'으로 갈리도록 보정.
## 반환: { target, current, progress_pct, months_elapsed, months_left,
##         benchmark, ratio, needed_cagr(참고용), status, via }
const GANGNAM_TARGET := 3_000_000_000.0
const PACE_SEED := 80_000_000.0       # 종잣돈 기준 (24개월 목표)
const PACE_SEED_MONTH := 24.0
const PACE_START := 500_000.0
func get_run_pace() -> Dictionary:
	var current: float = get_total_asset_value()
	var me: int = max(1, (age - 33) * 12 + month)          # 경과 개월 (시작=1)
	var months_left: int = max(0, (38 - age) * 12 - month + 1)
	var years_left: float = float(months_left) / 12.0

	# 우승 궤적 벤치마크
	var benchmark: float = 0.0
	if me <= int(PACE_SEED_MONTH):
		var t: float = float(me - 1) / max(1.0, PACE_SEED_MONTH - 1.0)   # 0..1
		benchmark = PACE_START + (PACE_SEED - PACE_START) * t
	else:
		var t2: float = float(me - PACE_SEED_MONTH) / max(1.0, 60.0 - PACE_SEED_MONTH)  # 0..1
		benchmark = PACE_SEED * pow(GANGNAM_TARGET / PACE_SEED, clampf(t2, 0.0, 1.0))
	benchmark = max(benchmark, PACE_START)
	var ratio: float = current / benchmark

	# 참고용 절대 수익률 (표시/디버그)
	var needed_cagr: float = -1.0
	if current > 0.0 and years_left > 0.0 and current < GANGNAM_TARGET:
		needed_cagr = pow(GANGNAM_TARGET / current, 1.0 / years_left) - 1.0

	var status: String = "danger"
	if current >= GANGNAM_TARGET:
		status = "achieved"
	elif current <= 0.0:
		status = "danger"            # 빚더미 — 기적이 필요
	elif ratio >= 1.3:
		status = "ahead"
	elif ratio >= 0.7:
		status = "on_track"          # 우승 궤적 위
	elif ratio >= 0.35:
		status = "behind"            # 공격적 운용/레버리지 필요
	elif ratio >= 0.12:
		status = "long_shot"         # 큰 베팅·운이 필요
	else:
		status = "danger"

	var via := "balanced"
	if route_orthodox - route_unorthodox >= 6:
		via = "orthodox"
	elif route_unorthodox - route_orthodox >= 6:
		via = "unorthodox"
	return {
		"target": GANGNAM_TARGET,
		"current": current,
		"progress_pct": current / GANGNAM_TARGET * 100.0,
		"months_elapsed": me,
		"months_left": months_left,
		"benchmark": benchmark,
		"ratio": ratio,
		"needed_cagr": needed_cagr,
		"status": status,
		"via": via,
	}

# ── 신용등급 — 자산·직장·부채가 대출의 조건을 정한다 ──────────────
## 신용점수 1~100. 고용·근속·소득·순자산이 올리고, 부채 비율·신용 사건이 깎는다.
func get_credit_score(additional_debt: float = 0.0) -> int:
	var s := 30.0
	if monthly_income > 0:
		s += 15.0                                            # 고용 상태
		s += minf(float(job_tenure) * 0.5, 12.0)             # 근속 (최대 +12)
		s += minf(monthly_income / 1_000_000.0 * 2.0, 14.0)  # 소득 (최대 +14)
	var net: float = get_total_asset_value()
	s += clampf(net / 10_000_000.0, 0.0, 20.0)               # 순자산 1천만당 +1 (최대 +20)
	var debt: float = get_loan_total() + additional_debt
	if debt > 0.0:
		var ratio: float = debt / maxf(1.0, maxf(0.0, net) + debt)
		s -= ratio * 25.0                                    # 부채 비율 (최대 -25)
	if flags.get("was_broke_once", false):
		s -= 8.0                                             # 잔고 바닥 이력
	s += clampf(float(reputation) * 0.1, 0.0, 5.0)           # 평판 (최대 +5)
	return clampi(int(s), 1, 100)

# Store the last observed negative closing, never infer missed months on load.
func _record_month_end_credit() -> void:
	if money >= 0:
		flags.erase("negative_cash_closed_turn")
		flags.erase("negative_cash_months")
		flags.erase("consecutive_cash_arrears")
		return
	var prior := int(flags.get("negative_cash_closed_turn", -1))
	if prior == turn:
		return
	var previous_months := int(flags.get("negative_cash_months", 2 if flags.get("consecutive_cash_arrears", false) else 1))
	flags["negative_cash_months"] = mini(3, previous_months + 1) if prior == turn - 4 else 1
	if prior == turn - 4:
		flags["consecutive_cash_arrears"] = true
	else:
		flags.erase("consecutive_cash_arrears")
	flags["negative_cash_closed_turn"] = turn


## 1(우량)~10(위험) 등급. 1~3 우량 / 4~6 보통 / 7~8 주의 / 9~10 위험.
func get_credit_grade(additional_debt: float = 0.0) -> int:
	var grade := clampi(10 - (get_credit_score(additional_debt) - 5) / 10, 1, 10)
	return mini(grade + 1, 10) if flags.get("consecutive_cash_arrears", false) else grade

func get_credit_grade_label() -> String:
	var g := get_credit_grade()
	if g <= 3: return LocaleManager.ui("우량", "Prime")
	if g <= 6: return LocaleManager.ui_context(
		"ui.credit.standard_grade", "보통", "Standard")
	if g <= 8: return LocaleManager.ui("주의", "Watch")
	return LocaleManager.ui("위험", "Risk")

## 변동금리 — 매달 현재 등급으로 이자를 계산한다.
## 한국 법정 최고금리(연 20%, 2021.7~) 초과 금지 — 월 환산 상한으로 클램프.
const LEGAL_MAX_MONTHLY_RATE := 0.0153   # (1+0.0153)^12 ≈ 1.200 → 연 ~20%
func get_loan_rate(product: String) -> float:
	var g := get_credit_grade()
	var r := 0.02
	match product:
		# 1금융 은행 신용대출: 1등급 월 0.4%(연 ~4.9%) ~ 7등급 월 0.88%(연 ~11.1%)
		"bank":   r = 0.004 + float(g - 1) * 0.0008
		# 2금융 저축은행: 1등급 월 ~1.10%(연 ~14%) ~ 저신용 법정상한(연 ~20%)
		"sangchul_bridge": r = 2.0 * (0.004 + float(g - 1) * 0.0008)
		"second": r = 0.011 + float(g - 1) * 0.0005
		# 주택담보: 1등급 월 0.30%(연 ~3.7%) ~ 10등급 월 0.48%(연 ~5.9%). [첫 실행 재조정]
		"mortgage": r = 0.003 + float(g - 1) * 0.0002
	return minf(r, LEGAL_MAX_MONTHLY_RATE)   # 법정 최고금리 초과 차단

# ── 대출 조작 ─────────────────────────────────────────────────────
func get_loan_total() -> float:
	var t := 0.0
	for p in loans:
		t += float(loans[p])
	return t

func get_sangchul_bridge_offer_limit() -> int:
	if turn < 207 or not flags.get("entered_network", false) or not _full_story_run():
		return 0
	var spec: Dictionary = CAPITAL_CREDIT.providers()["sangchul_bridge"]
	var week: String = str(int(spec["introduction_week"]))
	var flow_owner = load("res://systems/FullStoryFlow.gd")
	var flow: Dictionary = flags.get(flow_owner.STATE_KEY, {})
	return CAPITAL_CREDIT.bridge_offer(spec, flow.get("read_receipts", {}).get(week, []),
		chapter5_causal_receipt_snapshot(str(spec["offer_event"])))


func get_sangchul_bridge_credit() -> int:
	# The general bank desk can display an outstanding bridge for repayment.
	# The property settlement owns the only draw.
	return 0


func property_execution_bridge_limit(event_id: String, choice_index: int) -> int:
	var spec: Dictionary = CAPITAL_CREDIT.providers()["sangchul_bridge"]
	if flags.get("sangchul_bridge_drawn", false) or float(loans.get("sangchul_bridge", 0)) > 0 \
			or not CAPITAL_CREDIT.is_execution_choice(spec, event_id, choice_index, int(turn)):
		return 0
	return get_sangchul_bridge_offer_limit()


func draw_property_execution_bridge(event_id: String, accepted_receipt: Dictionary, amount: int) -> bool:
	var spec: Dictionary = CAPITAL_CREDIT.providers()["sangchul_bridge"]
	if amount <= 0 or not CAPITAL_CREDIT.bridge_accepted(spec, event_id, accepted_receipt, int(turn)) \
			or amount > property_execution_bridge_limit(event_id, int(spec["execution_choice"])):
		return false
	# The surrounding R3 transaction publishes the single final state change.
	if _apply_whole_cash_delta_silent(float(amount)) != float(amount):
		return false
	loans["sangchul_bridge"] = float(amount)
	flags["sangchul_bridge_drawn"] = true
	return true


func joint_credit_terms() -> Dictionary:
	if turn < 217 or turn > RUN_TURN_LIMIT or not _full_story_run():
		return {}
	var filing := CHAPTER5_FINALE_ROUTE.receipt_snapshot_for_stage(chapter5_finale_state, "filing")
	for spec in CAPITAL_CREDIT.providers()["joint_consent"]:
		var proof: Dictionary
		if spec["ledger"] == "causal":
			# All four original W227 Daeun filings withdraw, hold, or replace the signed scope.
			if not filing.is_empty():
				continue
			proof = chapter5_causal_receipt_snapshot(str(spec["event"]))
		else:
			if not filing.is_empty() and (filing.get("event_id") != spec["filing_event"] \
					or filing.get("choice_index") != spec["filing_choice"]):
				continue
			var flow_owner = load("res://systems/FullStoryFlow.gd")
			var flow: Dictionary = flags.get(flow_owner.STATE_KEY, {})
			var reads: Dictionary = flow.get("read_receipts", {})
			var filing_reads: Array = reads.get(str(int(spec["filing_week"])), [])
			var superseded := false
			for entry in filing_reads:
				if entry is Dictionary and entry.get("event_id") == spec["filing_event"] \
						and entry.get("choice_index") != spec["filing_choice"]:
					superseded = true
			if superseded:
				continue
			var entries: Array = reads.get(str(int(spec["week"])), [])
			proof = CAPITAL_CREDIT.applied_read(entries, str(spec["event"]), int(spec["week"]), int(spec["choice"]))
		var terms: Dictionary = CAPITAL_CREDIT.signed_terms(spec, proof, int(turn), flags)
		if not terms.is_empty():
			return terms
	return {}


func _joint_principal(product: String) -> float:
	var principal: float
	match product:
		"bank": principal = float(flags.get("joint_credit_bank", 0.0))
		"mortgage": principal = float(flags.get("joint_credit_mortgage", 0.0))
		_: return 0.0
	return clampf(principal, 0.0, float(loans.get(product, 0.0)))


func joint_mortgage_allowance() -> float:
	var terms := joint_credit_terms()
	return maxf(0.0, float(terms.get("limit", 0)) - _joint_principal("bank"))


func _solo_bank_limit(grade: int) -> float:
	return monthly_income * float(20 - 2 * grade) if monthly_income > 0 and grade < 8 else 0.0


func get_loan_limit(product: String, additional_debt: float = 0.0) -> float:
	var g := get_credit_grade(additional_debt)
	match product:
		"bank":
			# 1금융은 직장 + 신용 7등급 이내. 무직·저신용은 문턱을 못 넘는다.
			var solo := _solo_bank_limit(g)
			var terms := joint_credit_terms()
			if terms.is_empty() or g >= 8:
				return solo
			var extra := minf(float(terms["income"]) * float(20 - 2 * g),
				maxf(0.0, float(terms["limit"]) - _joint_principal("mortgage")))
			return solo + extra        # 1등급 소득 18배 ~ 7등급 6배
		"sangchul_bridge":
			return get_sangchul_bridge_credit()
		"second":
			# 제2금융은 누구나 — 대신 등급이 낮을수록 한도도 작고 이자는 비싸다.
			return 10_000_000.0 + float(10 - g) * 4_000_000.0  # 1등급 4,600만 ~ 10등급 1,000만
	return 0.0

## ORDER-835 E5: a Gangnam share bought with a loan, the way a gap purchase
## works: the loan may reach two thirds of what the home share is worth after
## this purchase (one part own money, two parts debt). [첫 실행 재조정]
const MORTGAGE_LTV := 0.67

func get_home_value() -> float:
	var holding: Dictionary = portfolio.get("gangnam_share", {})
	return PORTFOLIO_MATH.position_equity(holding, float(market_prices.get("gangnam_share", 0.0)))

func get_mortgage_headroom(purchase_value: float) -> float:
	var owed: float = float(loans.get("mortgage", 0.0))
	return maxf(0.0, (get_home_value() + purchase_value) * MORTGAGE_LTV + joint_mortgage_allowance() - owed)

func borrow_mortgage(amount: float, purchase_value: float) -> bool:
	var settled_amount := settle_cash(amount)
	if settled_amount < 1.0 or settled_amount > get_mortgage_headroom(purchase_value) + 1.0:
		return false
	var owed: float = settle_cash(float(loans.get("mortgage", 0.0)))
	var own_room := maxf(0.0, (get_home_value() + purchase_value) * MORTGAGE_LTV - owed)
	if settled_amount > own_room + 1.0:
		flags["joint_credit_mortgage"] = _joint_principal("mortgage") + settled_amount - own_room
	loans["mortgage"] = owed + settled_amount
	add_settled_cash(settled_amount)
	add_log(LocaleManager.ui("🏠 주택담보대출 %s — 매달 이자가 먼저 나간다.", "🏠 Mortgage %s — interest comes first every month.") % format_money(settled_amount), "money")
	stats_changed.emit()
	return true

func borrow(product: String, amount: float) -> bool:
	var settled_amount := settle_cash(amount)
	if settled_amount < 1.0 or not LOAN_PRODUCTS.has(product) or product == "sangchul_bridge":
		return false
	var owed: float = settle_cash(float(loans.get(product, 0.0)))
	if owed + settled_amount > get_loan_limit(product):
		return false
	if product == "bank":
		var solo_room := maxf(0.0, _solo_bank_limit(get_credit_grade()) - owed)
		if settled_amount > solo_room:
			flags["joint_credit_bank"] = _joint_principal("bank") + settled_amount - solo_room
	loans[product] = owed + settled_amount
	preload("res://systems/CasinoRisk.gd").note_credit(flags, turn, roundi(settled_amount))
	add_settled_cash(settled_amount)
	var info: Dictionary = LOAN_PRODUCTS[product]
	add_log(LocaleManager.ui("%s %s %s 대출 실행 — 매달 이자가 먼저 나간다.", "%s %s borrowed: %s — interest comes first every month.") % [
		info["emoji"], get_loan_name(product), format_money(settled_amount)
	], "money")
	stats_changed.emit()
	return true

func repay(product: String, amount: float) -> bool:
	var requested := settle_cash(amount)
	var owed: float = settle_cash(float(loans.get(product, 0.0)))
	var available_cash := maxf(0.0, settle_cash(float(money)))
	if owed < 1.0 or requested < 1.0 or available_cash < 1.0:
		return false
	var paid := minf(requested, minf(owed, available_cash))
	var joint := _joint_principal(product)
	if joint > 0.0:
		match product:
			"bank": flags["joint_credit_bank"] = maxf(0.0, joint - paid)
			"mortgage": flags["joint_credit_mortgage"] = maxf(0.0, joint - paid)
	loans[product] = owed - paid
	add_settled_cash(-paid)
	var info: Dictionary = LOAN_PRODUCTS[product]
	add_log(LocaleManager.ui("%s %s %s 상환 — 남은 원금 %s.", "%s %s repaid: %s — remaining principal %s.") % [
		info["emoji"], get_loan_name(product), format_money(paid), format_money(loans[product])
	], "money")
	stats_changed.emit()
	return true

func get_wealth_tier():
	var total = get_total_asset_value()
	if total >= 600_000_000:
		return LocaleManager.ui("강남 입성권", "Gangnam Threshold")
	if total >= 200_000_000:
		return LocaleManager.ui("내 집 마련", "Homeowner Track")
	if total >= 80_000_000:
		return LocaleManager.ui("전세 탈출", "Beyond Jeonse")
	if total >= 20_000_000:
		return LocaleManager.ui("종잣돈 모으는 중", "Building Seed Money")
	return LocaleManager.ui("고시원 생존자", "Goshiwon Survivor")

func _divorce_ending_for_assets(total_assets: float) -> String:
	# 외로운 부자는 실제 강남 입성 결말이다. 다은을 잃었어도 목표 미달이면
	# 부자 엔딩을 꾸며내지 않고 그냥 사람의 전용 결별 변주로 회수한다.
	return "lonely_rich" if total_assets >= GANGNAM_TARGET else "ordinary_life"

func _full_story_run() -> bool:
	return bool(load("res://systems/FullStoryFlow.gd").is_full_run())


func addiction_ends_run() -> bool:
	return addiction_tendency >= 90 and (not _full_story_run()
		or bool(flags.get("chose_deeper", false)) or bool(flags.get("relapsed", false)))


func check_game_over():
	if is_game_over:
		return
	# 자산 마일스톤 플래그 자동 추적 (이벤트 조건용)
	var total_now = get_total_asset_value()
	if total_now > peak_asset:
		peak_asset = total_now
	# 30억은 한 번 닿으면 달성한 목표다. 즉시 종결을 M60으로 늦추더라도
	# 이후 고정비나 변동으로 현재 자산이 내려갔다고 그 성취를 지우지 않는다.
	# peak_asset은 기존 저장 필드이므로 새 저장 스키마나 호환 플래그가 필요 없다.
	var gangnam_goal_reached: bool = peak_asset >= GANGNAM_TARGET
	if total_now >= 100_000_000 and not flags.get("asset_100m_reached", false):
		flags["asset_100m_reached"] = true
		add_log(LocaleManager.ui("💰 자산 1억 돌파 — 종잣돈이 생겼다.", "💰 Assets passed KRW 100M — real seed money has formed."), "money")
	if total_now >= 500_000_000 and not flags.get("asset_500m_reached", false):
		flags["asset_500m_reached"] = true
		add_log(LocaleManager.ui("💰 자산 5억 돌파 — 길이 보이기 시작한다.", "💰 Assets passed KRW 500M — the path is starting to appear."), "money")
	if total_now >= 1_000_000_000 and not flags.get("asset_1b_reached", false):
		flags["asset_1b_reached"] = true
		add_log(LocaleManager.ui("💰 자산 10억 돌파 — 30억의 3분의 1.", "💰 Assets passed KRW 1B — one third of the goal."), "money")
	if total_now >= 2_000_000_000 and not flags.get("asset_2b_reached", false):
		flags["asset_2b_reached"] = true
		add_log(LocaleManager.ui("🔥 자산 20억 돌파 — 강남이 손에 잡힐 듯하다.", "🔥 Assets passed KRW 2B — Gangnam feels close."), "money")
	if total_now >= 2_700_000_000 and not flags.get("asset_2_7b_reached", false):
		flags["asset_2_7b_reached"] = true
		add_log(LocaleManager.ui("🔥 자산 27억 — 마지막 고비다. 강남 입성이 코앞이다.", "🔥 Assets reached KRW 2.7B — the final wall. Gangnam is right there."), "money")
	# ── 즉시 게임오버 (실패) ──────────────────────────
	if health <= 0:
		finish_run("burnout"); return
	if mental <= 0:
		finish_run("mental_break"); return
	# 파산 = 순자산 기준 (현금 + 포트폴리오 - 대출원금). 빌린 돈을 날리면 여기로 온다.
	if total_now < -200_000_000:
		finish_run("debt_spiral"); return
	if total_now < -100_000_000:
		finish_run("bankruptcy"); return
	# The full story never ends a run on a number alone (DECISIONS 2026-11-26):
	# at 70 AddictionArc guarantees the rock-bottom scene, and only a run that
	# chose to go deeper there, or relapsed, can be ruined by addiction.
	if addiction_ends_run():
		finish_run("crypto_ghost"); return

	# M56-M60 owns the final document/person decisions for its locked route.
	# Immediate failures above stay immediate; every success or time-limit ending
	# below waits until the W240 outbound receipt releases one canonical check.
	if chapter5_finale_holds_ending():
		return

	# 다은의 믿음을 서류로 이용한 런은 30억을 먼저 달성해도 그 결산을
	# 건너뛰지 않는다. StoryMode의 기존 최종 선택이 끝난 뒤 같은 호출에서
	# 결혼 유지/이혼 결과에 맞는 성공 엔딩으로 다시 판정된다.
	var daeun_reckoning_pending: bool = bool(flags.get("daeun_married", false)) \
			and flags.get("used_daeun_as_means", false) \
			and not flags.get("arc_daeun_final_choice_seen", false) \
			and not flags.get("daeun_divorced", false)
	if gangnam_goal_reached and daeun_reckoning_pending:
		return

	# ══ NG+ 전용 엔딩 — MetaProgression 조건 필요 ══════════
	var _mp_meta = MetaProgression.data

	# full_circle: 상철 진실 알고 시작, 30억, 아버지 생존, 상철에게서 아버지 빚을 실제로 받아냄.
	# 엔딩 본문이 "그 사람한테서 빚을 갚았다"고 말하므로, 그 행위(배상 요구)를 실제로 한 런만 도달한다.
	if _mp_meta.get("sangchul_truth_ever_known", false) \
			and gangnam_goal_reached \
			and flags.get("father_reconciled", false) \
			and not flags.get("father_passed", false) \
			and flags.get("cleared_father_debt_from_sangchul", false):
		# 첫해 현재 30억은 아래 instant_legend가 단독 소유한다. 그 뒤의
		# full_circle은 마지막 서명보다 앞서 닫지 않는다.
		if age > 33:
			if not flags.get("arc_final_week_seen", false):
				return
			finish_run("full_circle"); return

	# second_love: 다은 경험 후 재도전, 다은과 함께 + 자산 10억
	if _mp_meta.get("daeun_ending_ever_seen", false) \
			and flags.get("ng_committed_to_daeun", false) \
			and VISITS.daeun_live() \
			and flags.get("arc_daeun_04b_seen", false) \
			and total_now >= 1_000_000_000.0:
		finish_run("second_love"); return

	# guardian: 아버지 잃은 경험 후 재도전, 아버지 우선으로 지킴
	if _mp_meta.get("father_passed_ever", false) \
			and flags.get("ng_father_priority", false) \
			and flags.get("father_reconciled", false) \
			and not flags.get("father_passed", false):
		finish_run("guardian"); return

	# 창업 인수는 강남 매매와 다른 삶의 정점이다. 실제 인수 이벤트가 32억원을
	# 지급하므로 일반 30억 분기보다 먼저 판정해야 전용 결산과 CG가 도달한다.
	if flags.get("startup_exit", false):
		# A reserved acquisition finishes with the normal W240 pay/rent,
		# work receipt and calendar save, after both final replies.
		if turn == 240 and _full_story_run() and FOUNDER_CONTRACT.choice(235) == 0:
			return
		finish_run("startup_exit"); return

	# ── 첫해 30억 = 즉시 비밀 엔딩 ──────────────────────
	# 현재 자산으로 첫해 안에 30억을 만든 순간만 신화로 즉시 닫는다.
	# 과거 peak만으로 나중에 이 비밀 엔딩이 발동해서는 안 된다.
	if total_now >= 3_000_000_000:
		# ★ 히든 이스터에그 — 첫 해(33세=챕터1)에 30억은 거의 불가능한 초고속 달성.
		#   변칙 플레이(경마/투자 대박)에 대한 보상 엔딩. 인물 아크는 챕터2+라
		#   아직 아무도 못 만난 상태 → 빈 집 대신 '신화' 엔딩으로 인정해준다.
		if age <= 33:
			finish_run("instant_legend"); return

	# ── 일반 30억 = M60 마지막 서명 뒤 성공 엔딩 ────────
	# 34세 이후의 도달은 후반 인물 아크와 최종 선택을 건너뛰지 않는다.
	# W237~240의 마지막 서명을 본 뒤 기존 관계·도덕 분기로 결산한다.
	if gangnam_goal_reached:
		if not flags.get("arc_final_week_seen", false):
			return
		# 아버지를 잃고 도착한 집에는 생존 변주를 씌울 수 없다.
		if flags.get("father_passed", false):
			finish_run("empty_house"); return
		# ── 결혼 분기 (배우자 실을 강남 엔딩에서 회수) ──
		# 아내를 배신하고(이혼) 강남 = 직접 버린 '외로운 부자'. crossed_line보다 먼저.
		if flags.get("daeun_divorced", false):
			finish_run(_divorce_ending_for_assets(peak_asset)); return
		# 결혼 유지한 채 강남 = 따뜻하게 온 진엔딩(두 부모 방 있는 집, 둘이 함께).
		if flags.get("daeun_married", false) and not VISITS.daeun_ended():
			finish_run("gangnam_dream"); return       # dik: daeun_married 변주
		# 지연과 강남 도달 = 그녀 세계에 진입 성공(보내지 않았을 때). dik: jiyeon_reached 변주.
		if VISITS.partner()=="jiyeon":
			finish_run("gangnam_dream"); return       # dik: jiyeon_reached 변주
		# 어떤 사람이 되어 입성했는가로 엔딩 분기
		if flags.get("fell_to_darkness", false) or flags.get("crossed_line", false):
			finish_run("jaehyuk_way"); return        # 최재혁의 방식
		if relationships.is_empty() and not has_any_close_relationship():
			# 아버지도 없거나(별세/미화해) → 진짜 빈 집
			if not flags.get("father_reconciled", false) or flags.get("father_passed", false):
				finish_run("empty_house"); return     # 빈 집
			finish_run("lonely_rich"); return         # 외로운 부자 — 돈만 남음
		# 진엔딩: White 밴드(tint ≥ +60) 유지한 채로 30억 — 극악 난이도 0.1%
		if moral_stage() >= 2:
			finish_run("gangnam_dream_white"); return
		finish_run("gangnam_dream"); return           # 강남드림 (정상)

	# 크리에이터 성공 (바이럴 + 3억 달성 — 강남보다 낮아도 인정)
	if flags.get("creator_viral", false) and total_now >= 300_000_000:
		finish_run("creator_success"); return
	# 정계 입성 (보좌관 → 국회의원 당선 — 강남 대신 여의도)
	if flags.get("political_winner", false):
		finish_run("political_fix"); return

	# ── 38세 = 타임리밋 (5년 종료) ────────────────────
	if age >= 38 or chapter5_finale_ending_consumed():
		var total = get_total_asset_value()
		# 이혼(강남 미달 엣지 — 서명했으나 끝내 못 닿음): 버렸는데 얻지도 못한 결말
		if flags.get("daeun_divorced", false):
			finish_run(_divorce_ending_for_assets(total)); return
		# 연인 엔딩. 결혼(이혼은 위에서 분기)도 같은 사람의 결말이다. 결혼 경로가
		# 연애 플래그 없이 도착해도 배우자를 지우지 않는다(with_daeun의 daeun_married 변주).
		if VISITS.daeun_live():
			finish_run("with_daeun"); return          # 다은과 연인·부부
		# 지연이 떠남(안주를 견디지 못함) = 자기를 지키고 그녀를 잃음. ordinary에 jiyeon_left 변주.
		if flags.get("jiyeon_left", false):
			finish_run("ordinary_life"); return       # dik: jiyeon_left 변주
		if flags.get("jiyeon_romance_started", false) \
				and preload("res://systems/YearFiveChoices.gd").jiyeon_status() == "together":
			finish_run("jiyeon_man"); return          # 한지연의 남자 (Y5 formalize)
		# 도박 중독을 이겨낸 사람 — 강남엔 못 갔어도, 가장 깊은 구덩이에서 올라왔다.
		# 30억 도달자는 이미 위에서 gangnam_dream 분기 → 여기 오는 건 미달자.
		# 이 런의 진짜 서사가 '회복'이었던 사람에게 주는 구원 엔딩.
		if flags.get("beat_addiction", false):
			finish_run("gambling_recovery"); return
		# 임상철 청산 — 신고로 아버지를 빚에서 해방시킨 사람.
		# 강남(30억)은 위에서 이미 분기 → 여기 오는 건 강남을 포기하고 진실을 택한 사람.
		# 이 런의 진짜 결말이 '아버지'였던 사람에게 닿는 도덕적 B 엔딩 (late_call 형제).
		if (flags.get("sangchul_reported", false) or flags.get("cleared_father_debt_from_sangchul", false)) \
				and not flags.get("father_passed", false):
			finish_run("sangchul_reckoning"); return
		# 평판 전설 (평판 80+)
		if reputation >= 80:
			finish_run("reputation_legend"); return
		# 정석의 정점 (1B+, 정석 압도)
		if total >= 1_000_000_000 and route_orthodox - route_unorthodox >= 15:
			finish_run("orthodox_pinnacle"); return
		# 아웃사이더의 승리 (500M+, 비정석 압도)
		if total >= 500_000_000 and route_unorthodox - route_orthodox >= 15:
			finish_run("unorthodox_legend"); return
		# 조기 은퇴 (500M+, 무직 선택)
		if total >= 500_000_000 and current_job.is_empty():
			finish_run("early_retirement"); return
		# 재테크 달인. 5억 달성의 기존 조건을 보존하되, 투자 성향을 실제로
		# 자각하고 비정석 경로를 압도적으로 걸은 고숙련 투자자는 1억부터
		# 이 결산을 소유한다. 월급/수익률이 아니라 삶의 정체성을 판정한다.
		var committed_investor: bool = tendency_realized == "invest" \
				and investment_skill >= 85 \
				and route_unorthodox - route_orthodox >= 15
		if (investment_skill >= 55 and total >= 500_000_000) \
				or (committed_investor and total >= 100_000_000):
			finish_run("investment_master"); return
		# 안정 성공 (1B+, 위 조건 미해당)
		if total >= 1_000_000_000:
			finish_run("stable_success"); return
		# 나만의 균형 (1억+, 정석·비정석 균등 10+ each)
		if total >= 100_000_000 and route_orthodox >= 8 and route_unorthodox >= 8 \
				and abs(route_orthodox - route_unorthodox) <= 5:
			finish_run("balanced_life"); return
		# 갈아탄 사다리 (이직/커리어 성장 — 직장 유지 + 이직 성공 or 최고 직급 + 1억+).
		# 전략·자산 정체성에 해당하지 않는 직장인의 결산이어야 한다.
		if not current_job.is_empty() and total >= 100_000_000 \
				and (flags.get("job_changed_success", false) or int(flags.get("max_job_tier", 0)) >= 4):
			finish_run("career_climber"); return
		# 아버지 화해 — 살아 계신 아버지와 화해한 런의 결산(사용자 승인 2026-11-25).
		# 건강한 삶보다 먼저: 루틴이 건강·정신을 거의 늘 70+로 유지해 그 아래에선 가려졌다.
		if flags.get("father_reconciled", false) and not flags.get("father_passed", false):
			finish_run("late_call"); return           # 늦은 전화 (화해)
		if total >= 100_000_000:
			var work_route := CAREER_AFTERWORD.route()
			if not work_route.is_empty():
				finish_run(work_route); return
		# 건강한 삶 (건강+정신 양호, 관계 있음)
		if health >= 70 and mental >= 70 and has_any_close_relationship():
			finish_run("healthy_retirement"); return
		# 공허한 성공 (정석 많이 쌓았는데 자산 없음 — 허탈한 결말)
		if route_orthodox >= 20 and total < 300_000_000:
			finish_run("orthodox_hollow"); return
		# 버텨온 것들 (직장 유지 + 번아웃 경험 or 이직 시도 — 낮은 자산의 직장인 결산)
		# career_climber(A)는 위에서 1억+ 잡음 → 여기 오면 1억 미만의 직장인
		if not current_job.is_empty() \
				and (flags.get("burnout_acknowledged", false) or flags.get("job_change_trigger", false)):
			finish_run("career_burnout"); return
		# 기록자 — 강남드림 실패 수기가 소설이 됐다
		# 조건: 이벤트 90개 이상 경험(탐험가 성향) + 지력 65+ + 고시원 + 자산 3억 미만
		# 실패의 기록이 가장 많은 사람에게 닿는 아이러니한 A 엔딩
		if events_seen >= 90 and intelligence >= 65 \
				and housing == "gosiwon" and total < 300_000_000:
			finish_run("writer"); return
		finish_run("ordinary_life")                   # 평범한 결말

func finish_run(ending_id):
	is_game_over = true
	var _final_total = get_total_asset_value()
	if _final_total > peak_asset:
		peak_asset = _final_total
	MetaProgression.record_run({
		"ending_id": ending_id,
		"turn": turn,
		"age": age,
		"total_assets": _final_total,
		"trait": "",
		"run_theme": run_theme,
		"tendency_realized": tendency_realized,
		"route_orthodox": route_orthodox,
		"route_unorthodox": route_unorthodox,
		"events_seen": events_seen,
		"peak_asset": peak_asset,
		"playstyle": get_playstyle_label(),
	})
	game_over.emit(ending_id)

func serialize():
	return {
		"player_name": player_name,
		"player_background": player_background,
		"age": age,
		"year": year,
		"month": month,
		"week_of_month": week_of_month,
		"turn": turn,
		"is_game_over": is_game_over,
		"housing": housing,
		"money": settle_cash(float(money)),
		"monthly_income": monthly_income,
		"fixed_expense": fixed_expense,
		"health": health,
		"mental": mental,
		"intelligence": intelligence,
		"social_skill": social_skill,
		"appearance": appearance,
		"investment_skill": investment_skill,
		"luck": luck,
		"reputation": reputation,
		"action_points": action_points,
		"max_action_points": max_action_points,
		"grind_streak_weeks": grind_streak_weeks,
		"money_weeks_total": money_weeks_total,
		"human_weeks_total": human_weeks_total,
		"money_only_weeks_total": money_only_weeks_total,
		"human_only_weeks_total": human_only_weeks_total,
		"both_axes_weeks_total": both_axes_weeks_total,
		"unmarked_weeks_total": unmarked_weeks_total,
		"classified_weeks_total": classified_weeks_total,
		"loop_tint_spent": loop_tint_spent,
		"week_routine": week_routine,
		"month_money_weeks": month_money_weeks,
		"month_human_weeks": month_human_weeks,
		"last_month_money_weeks": last_month_money_weeks,
		"last_month_human_weeks": last_month_human_weeks,
		"tutorial_step": tutorial_step,
		"route_orthodox": route_orthodox,
		"route_unorthodox": route_unorthodox,
		"moral_tint": moral_tint,
		"moral_band_last": moral_band_last,
		"action_axis_this_week": action_axis_this_week,
		"action_places_this_week": action_places_this_week,
		"action_records_this_week": action_records_this_week,
		"recent_action_places": recent_action_places,
		"recent_action_weeks": recent_action_weeks,
		"pending_weekly_commitment": pending_weekly_commitment,
		"weekly_commitments": weekly_commitments,
		"forgone_path_debts": forgone_path_debts,
		"core_loop_v2_state": core_loop_v2_state,
		"chapter5_causal_state": chapter5_causal_state,
		"chapter5_finale_state": chapter5_finale_state,
		"r3_property_settlement": r3_property_settlement,
		"career_contract_receipts": career_contract_receipts,
		"phone_state": phone_state,
		"contact_counts": contact_counts,
		"last_contact_turn": last_contact_turn,
		"run_seen_scenes_by_year": run_seen_scenes_by_year,
		"year_scenes": year_scenes,
		"tendency": tendency,
		"tendency_realized": tendency_realized,
		"tendency_evidence_version": tendency_evidence_version,
		"month_focus": month_focus,
		"housing_months": housing_months,
		"gambling_tendency": gambling_tendency,
		"addiction_tendency": addiction_tendency,
		"current_job": current_job,
		"job_tenure": job_tenure,
		"work_performance": work_performance,
		"milestones_reached": milestones_reached,
		"portfolio": portfolio,
		"loans": loans,
		"relationships": relationships,
		"cast": cast,
		"player_route": player_route,
		"inventory": inventory,
		"news_log": news_log,
		"event_log": event_log,
		"action_log": action_log,
		"flags": flags,
		"story_facts": story_facts,
		"clues": clues,
		"thoughts_done": thoughts_done,
		"active_thought": active_thought,
		"deferred_events": deferred_events,
		"market_prices": market_prices,
		"price_history": price_history,
		"market_context": market_context,
		"run_theme_categories": run_theme_categories,
		"run_theme": run_theme,
		"unlocked_stat_thresholds": unlocked_stat_thresholds,
		"difficulty": difficulty,
		"events_seen": events_seen,
		"random_event_counts": random_event_counts,
		"random_event_last_turns": random_event_last_turns,
		"peak_asset": peak_asset,
	}

# Old slots can contain "close" after a date. Require the actual romantic
# choice first and a later invitation that used to overwrite it. A seen
# flag, a gallery unlock or the date on the calendar cannot prove either.
func _daeun_choice_week(id: String, indices: Array) -> int:
	var row: Dictionary = story_facts.get("scenes", {}).get(id, {})
	var week: Variant = row.get("last_week")
	var index: Variant = row.get("choice")
	if not (week is int or week is float) or not (index is int or index is float):
		return 0
	if not is_finite(week) or week < 1 or week > turn or int(week) != week \
			or not is_finite(index) or int(index) != index or int(index) not in indices:
		return 0
	return int(week)


func _restore_daeun_after_invitation() -> void:
	var daeun: Variant = cast.get("daeun")
	var jiyeon: Variant = cast.get("jiyeon", {})
	if not daeun is Dictionary or daeun.get("stage") != "close" or not is_same(daeun.get("met"), true):
		return
	if not jiyeon is Dictionary or jiyeon.get("stage") in ["lover", "honest_together"] \
			or VISITS.any_flag(["jiyeon_romance_started", "jiyeon_lovers_acknowledged", "jiyeon_together"]) \
			or VISITS.daeun_ended():
		return
	var started := 0
	if is_same(flags.get("daeun_romance_started"), true):
		started = maxi(_daeun_choice_week("arc_daeun_04b_future", [3]),
			_daeun_choice_week("arc_daeun_y5_feelings", [0]))
	if is_same(flags.get("daeun_married"), true):
		started = maxi(started, _daeun_choice_week("arc_daeun_proposal_answer", [0]))
	if started == 0 or _daeun_choice_week("arc_daeun_y5_feelings", [1]) > 0:
		return
	for id in DAEUN_SHARED_INVITATIONS:
		if _daeun_choice_week(id, DAEUN_SHARED_INVITATIONS[id]) > started:
			cast = cast.duplicate()
			cast.daeun = daeun.duplicate()
			cast.daeun.stage = "lover"
			return


func load_from_dict(data):
	# Missing legacy identity keys must never inherit the previously loaded slot.
	# Sanitize them before the generic allowlisted assignment, then migrate below.
	# Present-but-malformed keys are the same as missing keys and cannot inherit
	# values from the previously loaded slot or hit a typed-property assignment.
	var raw_saved_tendency: Variant = data.get("tendency", {})
	tendency = ((raw_saved_tendency as Dictionary).duplicate(true)
		if raw_saved_tendency is Dictionary else {})
	var raw_saved_realized: Variant = data.get("tendency_realized", "")
	tendency_realized = str(raw_saved_realized) \
		if raw_saved_realized is String else ""
	var raw_saved_player_route: Variant = data.get("player_route", "none")
	player_route = str(raw_saved_player_route) \
		if raw_saved_player_route is String else "none"
	var raw_saved_evidence_version: Variant = data.get(
		"tendency_evidence_version", 0)
	var saved_tendency_evidence_version := 0
	if (raw_saved_evidence_version is int \
			or raw_saved_evidence_version is float) \
			and is_finite(float(raw_saved_evidence_version)):
		saved_tendency_evidence_version = maxi(
			0, int(raw_saved_evidence_version))
	tendency_evidence_version = saved_tendency_evidence_version
	var int_fields = [
		"age", "year", "month", "week_of_month", "turn",
		"health", "mental", "intelligence", "social_skill", "appearance",
		"investment_skill", "luck", "reputation",
		"gambling_tendency", "addiction_tendency",
		"job_tenure", "work_performance",
		"action_points", "max_action_points", "tutorial_step",
		"grind_streak_weeks", "money_weeks_total", "human_weeks_total",
		"money_only_weeks_total", "human_only_weeks_total",
		"both_axes_weeks_total", "unmarked_weeks_total", "classified_weeks_total",
		"month_money_weeks", "month_human_weeks",
		"last_month_money_weeks", "last_month_human_weeks",
		"route_orthodox", "route_unorthodox", "events_seen",
		"moral_band_last", "tendency_evidence_version",
	]
	r3_property_settlement = R3_PROPERTY.from_save(data.get("r3_property_settlement", {}), data.get("turn"), data.get("event_log"))
	story_facts = STORY_FACTS.from_save(data)
	var allowed = serialize().keys()
	for key in data:
		if not allowed.has(key):
			continue
		var value = data[key]
		if key in ["r3_property_settlement", "story_facts", "career_contract_receipts"]:
			continue
		if key == "tendency_evidence_version":
			# Keep malformed direct migration input away from the typed property;
			# the normalized numeric value captured above owns this field.
			tendency_evidence_version = saved_tendency_evidence_version
			continue
		if key in ["tendency", "tendency_realized", "player_route"]:
			continue
		if key == "phone_state":
			# A typed Dictionary property cannot safely accept malformed legacy
			# JSON through set(). Normalize from an empty dictionary instead of
			# accidentally inheriting the device from the previous in-memory run.
			if value is Dictionary:
				phone_state = (value as Dictionary).duplicate(true)
			else:
				phone_state = {}
			continue
		if key == "chapter5_causal_state" or key == "chapter5_finale_state":
			# Nested choice/actor/document receipts use an exact schema. Defer all
			# validation until after the generic assignment loop so malformed input
			# can never be cast into the typed property or inherit a prior run.
			if key == "chapter5_causal_state":
				chapter5_causal_state = (
					(value as Dictionary).duplicate(true) if value is Dictionary else {})
			else:
				chapter5_finale_state = (
					(value as Dictionary).duplicate(true) if value is Dictionary else {})
			continue
		if int_fields.has(key) and value is float:
			value = int(value)
		set(key, value)
	chapter5_causal_state = CHAPTER5_CAUSAL_ROUTE.state_from_save(
		data.get("chapter5_causal_state", null),
		data.has("chapter5_causal_state"))
	chapter5_finale_state = CHAPTER5_FINALE_ROUTE.state_from_save(
		data.get("chapter5_finale_state", null),
		data.has("chapter5_finale_state"), int(turn))
	career_contract_receipts = CAREER_CONTRACT.from_save(data.get("career_contract_receipts"), event_log, turn)
	_restore_r3_story_reads()
	# Older saves used an internal-only reflection flag for the authored phone
	# conversation in which Father actually heard why Gangnam mattered. Preserve
	# that earned memory under the concrete receipt now used by the story, then
	# remove the ambiguous alias so later selectors cannot invent a second past.
	if bool(flags.get(LEGACY_FATHER_REASON_FLAG, false)):
		flags["father_heard_gangnam_reason"] = true
		flags.erase(LEGACY_FATHER_REASON_FLAG)
	# `kept_clean_hands` is the specific receipt for refusing the Week-4
	# bank-account offer. An older cafe callback reused that flag for a later
	# honest investment, so dirty-account saves could hold both mutually
	# exclusive facts and receive false clean prose/achievements. Keep the
	# concrete `lent_account` history and remove the polluted alias plus the two
	# clean-consequence flags it could have produced. Past stat effects cannot be
	# inferred safely from a save and are intentionally not reversed.
	if bool(flags.get("lent_account", false)) \
			and bool(flags.get("kept_clean_hands", false)):
		flags.erase("kept_clean_hands")
		flags.erase("arc_temptation_clean_seen")
		flags.erase("stayed_clean")
	# `daeun_married` is Minjun's own engagement (arc_daeun_proposal_answer).
	# Older saves also wrote it when a released Daeun's wedding photo surfaced
	# (arc_daeun_year3_apart), so the run later replayed Minjun's own wedding with
	# her and ended in with_daeun. That photo is recorded by its own receipt
	# `arc_daeun_year3_apart_seen`; drop the polluted alias unless the engagement
	# really happened or the married arc already started on this save.
	if bool(flags.get("daeun_married", false)) \
			and bool(flags.get("arc_daeun_year3_apart_seen", false)) \
			and not bool(flags.get("arc_daeun_proposal_seen", false)) \
			and not bool(flags.get("arc_daeun_our_home_seen", false)):
		flags.erase("daeun_married")
	# 구버전 세이브 호환 — cast 없으면 기본값 채움
	if cast == null or cast.is_empty():
		cast = _default_cast()
	if data.get("cast") is Dictionary and data.get("flags") is Dictionary and data.has("turn"):
		_restore_daeun_after_invitation()
	# 구 저장은 자동 반복 점수와 직접 행동 점수를 구분할 수 없다. 확정된
	# 레거시 경로만 보존하고, 미확정 점수는 새 증거 버전에서 fail-closed로 시작한다.
	_normalize_loaded_tendency_identity(data, saved_tendency_evidence_version)
	# 구버전 세이브 호환 — AP 행동 축
	if typeof(action_axis_this_week) != TYPE_DICTIONARY or action_axis_this_week.is_empty():
		action_axis_this_week = {"money": 0, "human": 0}
	# 이 원장이 생기기 전 저장에는 네 갈래의 교집합을 복원할 자료가 없다.
	# 기존 money/human 합계를 억지로 쪼개지 않고, 로드 이후 끝나는 주부터 기록한다.
	if not data.has("classified_weeks_total"):
		money_only_weeks_total = 0
		human_only_weeks_total = 0
		both_axes_weeks_total = 0
		unmarked_weeks_total = 0
		classified_weeks_total = 0
	else:
		money_only_weeks_total = maxi(0, int(data.get("money_only_weeks_total", 0)))
		human_only_weeks_total = maxi(0, int(data.get("human_only_weeks_total", 0)))
		both_axes_weeks_total = maxi(0, int(data.get("both_axes_weeks_total", 0)))
		unmarked_weeks_total = maxi(0, int(data.get("unmarked_weeks_total", 0)))
		# 저장값이 일부만 남아도 네 배타 카운터의 합을 정본으로 삼는다.
		classified_weeks_total = money_only_weeks_total + human_only_weeks_total \
			+ both_axes_weeks_total + unmarked_weeks_total
	if not data.has("action_places_this_week") or typeof(action_places_this_week) != TYPE_DICTIONARY:
		action_places_this_week = {}
	if not data.has("action_records_this_week") or typeof(action_records_this_week) != TYPE_ARRAY:
		action_records_this_week = []
	if not data.has("recent_action_places") or typeof(recent_action_places) != TYPE_ARRAY:
		recent_action_places = []
	if not data.has("recent_action_weeks") or typeof(recent_action_weeks) != TYPE_ARRAY:
		recent_action_weeks = []
	while recent_action_weeks.size() > 2:
		recent_action_weeks.pop_front()
	if not data.has("pending_weekly_commitment") \
			or typeof(pending_weekly_commitment) != TYPE_DICTIONARY:
		pending_weekly_commitment = {}
	if not pending_weekly_commitment.is_empty() \
			and int(pending_weekly_commitment.get("turn", -1)) != turn:
		pending_weekly_commitment = {}
	if not data.has("weekly_commitments") or typeof(weekly_commitments) != TYPE_ARRAY:
		weekly_commitments = []
	var valid_commitments: Array = []
	for value in weekly_commitments:
		if value is Dictionary and not str(value.get("choice_id", "")).is_empty():
			valid_commitments.append((value as Dictionary).duplicate(true))
	weekly_commitments = valid_commitments
	while weekly_commitments.size() > 16:
		weekly_commitments.pop_front()
	if not data.has("forgone_path_debts") or typeof(forgone_path_debts) != TYPE_DICTIONARY:
		forgone_path_debts = {}
	var valid_forgone_debts: Dictionary = {}
	for raw_key in forgone_path_debts:
		var raw_value: Variant = forgone_path_debts.get(raw_key, {})
		if not raw_value is Dictionary:
			continue
		var debt: Dictionary = (raw_value as Dictionary).duplicate(true)
		var action_id := str(debt.get("action_id", "")).strip_edges().to_lower()
		var person_id := str(debt.get("person_id", "")).strip_edges().to_lower()
		var expected_key := _forgone_path_key(action_id, person_id)
		if expected_key.is_empty() or expected_key != str(raw_key):
			continue
		debt["count"] = clampi(int(debt.get("count", 1)), 1, 12)
		debt["first_turn"] = maxi(1, int(debt.get("first_turn", 1)))
		debt["last_turn"] = maxi(
			int(debt.get("first_turn", 1)), int(debt.get("last_turn", debt.get("first_turn", 1))))
		valid_forgone_debts[expected_key] = debt
	forgone_path_debts = valid_forgone_debts
	if not data.has("core_loop_v2_state") or typeof(core_loop_v2_state) != TYPE_DICTIONARY:
		core_loop_v2_state = {}
	else:
		core_loop_v2_state = core_loop_v2_state.duplicate(true)
	# 폐기된 schema-2 기종 구매는 실제 런타임이 만들 수 있었던 리퍼폰
	# 18만 원 영수증 한 건에 한해 환불한다. schema 3에는 정산 완료가 저장되므로
	# 직후 저장을 다시 불러와도 돈이 두 번 늘지 않는다. 손상·위조 영수증과
	# 알 수 없는 키는 정산 없이 제거한다.
	var phone_migration: Dictionary = PHONE_SYSTEM.migration_result(
		phone_state if data.has("phone_state") else {}, turn)
	phone_state = (phone_migration.get(
		"state", PHONE_SYSTEM.default_state()) as Dictionary).duplicate(true)
	var legacy_phone_refund := float(phone_migration.get("refund_amount", 0.0))
	if legacy_phone_refund > 0.0:
		money += legacy_phone_refund
	if not data.has("run_seen_scenes_by_year") or typeof(run_seen_scenes_by_year) != TYPE_DICTIONARY:
		run_seen_scenes_by_year = {}
	else:
		var migrated_run_scenes: Dictionary = {}
		for raw_year_key in run_seen_scenes_by_year:
			var raw_scenes: Variant = run_seen_scenes_by_year.get(raw_year_key, [])
			if not raw_scenes is Array:
				continue
			var scenes: Array = []
			for raw_scene_id in raw_scenes as Array:
				var scene_id := str(raw_scene_id)
				if scene_id == "v2_demo_first_bill":
					scene_id = "v2_demo_first_bill_opening"
				if not scenes.has(scene_id):
					scenes.append(scene_id)
			migrated_run_scenes[str(raw_year_key)] = scenes
		run_seen_scenes_by_year = migrated_run_scenes
	# Earlier year-one saves kept the actual café visit in the story receipts.
	# Nothing about the bus-stop reunion, a purchase or a declined date is implied.
	if not flags.get("jiyeon_kept_cafe_appointment", false):
		var film = load("res://systems/YearOneFilm.gd")
		if film.read("arc_y1_jiyeon_relationship_reentry"):
			flags["jiyeon_kept_cafe_appointment"] = true
	if not data.has("year_scenes") or typeof(year_scenes) != TYPE_DICTIONARY:
		year_scenes = {}
	if not data.has("random_event_counts") or typeof(random_event_counts) != TYPE_DICTIONARY:
		random_event_counts = {}
	if not data.has("random_event_last_turns") or typeof(random_event_last_turns) != TYPE_DICTIONARY:
		random_event_last_turns = {}
	# 구버전 세이브 호환 — 몽타주 루틴
	if typeof(week_routine) != TYPE_ARRAY:
		week_routine = []
	# Only a genuinely missing legacy field may be inferred from categories.
	# An explicit free theme is the player's saved starting choice, not a gap.
	if run_theme == "자유런" and not run_theme_categories.is_empty() \
			and not data.has("run_theme"):
		var cat_str = ",".join(run_theme_categories)
		if "investment" in cat_str and "finance" in cat_str:
			run_theme = "투자런"
		elif "social" in cat_str and "relationship" in cat_str:
			run_theme = "인맥런"
		elif "jobs" in cat_str and "health" in cat_str:
			run_theme = "성실런"
	# 구버전 세이브 호환 — unlocked_stat_thresholds 없으면 빈 딕셔너리 유지 (기본값)
	if typeof(unlocked_stat_thresholds) != TYPE_DICTIONARY:
		unlocked_stat_thresholds = {}
	# 구버전 세이브 호환 — loans 없으면 무대출 상태
	if typeof(loans) != TYPE_DICTIONARY or loans.is_empty():
		loans = {"bank": 0.0, "second": 0.0}
	else:
		var normalized_loans: Dictionary = {}
		for raw_product in loans:
			var raw_principal: Variant = loans.get(raw_product, 0.0)
			if not (raw_principal is int or raw_principal is float) \
					or not is_finite(float(raw_principal)):
				continue
			normalized_loans[str(raw_product)] = maxf(
				0.0, settle_cash(float(raw_principal)))
		for product in ["bank", "second"]:
			if not normalized_loans.has(product):
				normalized_loans[product] = 0.0
		loans = normalized_loans
	# 구버전 세이브 호환 — difficulty 없거나 미지 값이면 현실 모드
	if not DIFFICULTY_DATA.has(difficulty):
		difficulty = "현실"
	# 구버전 세이브 호환 — deferred_events 없으면 빈 배열
	if typeof(deferred_events) != TYPE_ARRAY:
		deferred_events = []
	# The generic loader only assigns present keys; never inherit a previous slot's discovery.
	if not data.has("clues") or typeof(clues) != TYPE_ARRAY:
		clues = []
	if not data.has("thoughts_done") or typeof(thoughts_done) != TYPE_ARRAY:
		thoughts_done = []
	if not data.has("active_thought") or typeof(active_thought) != TYPE_DICTIONARY:
		active_thought = {}
	# All legacy migrations, including the retired-phone refund above, must
	# finish before cash is normalized. Saving and loading the result again is
	# therefore idempotent without a save-schema bump.
	money = settle_cash(float(money))
	stats_changed.emit()

## 그림자 이벤트 — N턴 후 자동 발동 예약
func add_deferred_event(event_id: String, delay: int) -> void:
	const GUARANTOR := preload("res://systems/GuarantorStory.gd")
	if preload("res://systems/LateStory.gd").retired(event_id):
		return
	if GUARANTOR.retired(event_id,flags) or (event_id in GUARANTOR.S.ORDER and GUARANTOR.enabled(flags)):
		return
	if event_id == JIYEON_SPEECH.VISITS.BUSAN_POSTCARD and JIYEON_SPEECH.VISITS.already_knows_busan():
		return
	if event_id.is_empty():
		return
	var trigger_turn: int = turn + maxi(delay, 0)
	for entry in deferred_events:
		if str(entry.get("event_id", "")) == event_id:
			entry["trigger_turn"] = mini(int(entry.get("trigger_turn", trigger_turn)), trigger_turn)
			return
	deferred_events.append({"event_id": event_id, "trigger_turn": trigger_turn})

func has_deferred_event(event_id: String) -> bool:
	for entry in deferred_events:
		if str(entry.get("event_id", "")) == event_id:
			return true
	return false

## 지정한 예약 사건 하나만 현재 턴에 원자적으로 인수한다.
## due_turn을 주면 그 정확한 예약 주차만 허용하며, 같은 턴에 준비된 다른
## 사건은 순서나 내용이 바뀌지 않은 채 큐에 남는다.
func claim_deferred_event(event_id: String, due_turn: int = -1) -> Dictionary:
	var normalized_id := event_id.strip_edges()
	if normalized_id.is_empty():
		return {}
	var selected_index := -1
	var selected_trigger := 2147483647
	for index in range(deferred_events.size()):
		var raw_entry: Variant = deferred_events[index]
		if not raw_entry is Dictionary:
			continue
		var entry: Dictionary = raw_entry
		if str(entry.get("event_id", "")).strip_edges() != normalized_id:
			continue
		var trigger_turn := int(entry.get("trigger_turn", 9999))
		if trigger_turn > turn \
				or (due_turn >= 0 and trigger_turn != due_turn):
			continue
		if trigger_turn < selected_trigger:
			selected_index = index
			selected_trigger = trigger_turn
	if selected_index < 0:
		return {}
	var claimed: Dictionary = (
		deferred_events[selected_index] as Dictionary
	).duplicate(true)
	deferred_events.remove_at(selected_index)
	claimed["event_id"] = normalized_id
	claimed["trigger_turn"] = selected_trigger
	claimed["claimed_turn"] = int(turn)
	return claimed

## 현재 턴에 발동할 가장 이른 그림자 이벤트 하나를 반환한다.
## 한 주에 여러 예약이 겹쳐도 나머지는 큐에 남겨 다음 호출에서 이어 간다.
func pop_ready_deferred_events() -> Array:
	var selected_index := -1
	var selected_turn := 2147483647
	for index in range(deferred_events.size()):
		var entry: Dictionary = deferred_events[index]
		var trigger_turn := int(entry.get("trigger_turn", 9999))
		if trigger_turn <= turn and trigger_turn < selected_turn:
			selected_index = index
			selected_turn = trigger_turn
	if selected_index < 0:
		return []
	var event_id := str(deferred_events[selected_index].get("event_id", ""))
	deferred_events.remove_at(selected_index)
	return [event_id] if not event_id.is_empty() else []

# ── 발견 레이어: 단서/생각정리 엔진 (추리·분석의 재미) ──────────────
## 단서 획득 (이미 있으면 무시). 신규면 true.
func add_clue(clue_id: String) -> bool:
	if clue_id == "" or clues.has(clue_id):
		return false
	clues.append(clue_id)
	var c: Dictionary = DataRegistry.get_clue(clue_id)
	var title: String = str(c.get("title", clue_id))
	var english_title := DataRegistry.english_clue_title(clue_id, title)
	add_log(LocaleManager.ui_format(
		"🔎 단서 발견: %s", "🔎 Clue found: %s",
		title, english_title), "system")
	clue_added.emit(clue_id)
	stats_changed.emit()
	return true

func has_clue(clue_id: String) -> bool:
	return clues.has(clue_id)

func is_thought_done(thought_id: String) -> bool:
	return thoughts_done.has(thought_id)

## 필요한 단서를 모두 모았고, 아직 정리/완료하지 않은 생각 목록
func available_thoughts() -> Array:
	var out: Array = []
	for t in DataRegistry.thoughts:
		var tid: String = str(t.get("id", ""))
		if tid == "" or thoughts_done.has(tid):
			continue
		if str(active_thought.get("id", "")) == tid:
			continue
		var ok: bool = true
		for req in t.get("required_clues", []):
			if not clues.has(str(req)):
				ok = false
				break
		if ok:
			out.append(t)
	return out

## 생각정리 시작 (1슬롯 — 이미 정리 중이면 실패). 시간이 걸린다 = 기회비용.
func start_thought(thought_id: String) -> bool:
	if not active_thought.is_empty():
		return false
	if thoughts_done.has(thought_id):
		return false
	var t: Dictionary = DataRegistry.get_thought(thought_id)
	if t.is_empty():
		return false
	for req in t.get("required_clues", []):
		if not clues.has(str(req)):
			return false
	var turns: int = max(1, int(t.get("processing_turns", 1)))
	active_thought = {"id": thought_id, "turns_left": turns}
	var title: String = str(t.get("title", thought_id))
	var english_title := DataRegistry.english_thought_title(thought_id, title)
	add_log(LocaleManager.ui_format(
		"💭 생각 정리 시작: %s (%d주)",
		"💭 Started working it out: %s (%d weeks)",
		[title, turns], [english_title, turns]), "system")
	stats_changed.emit()
	return true

## 매주 호출 (advance_calendar) — 정리 중인 생각 진행, 완료 시 결론 적용
func _tick_active_thought() -> void:
	if active_thought.is_empty():
		return
	var left: int = int(active_thought.get("turns_left", 0)) - 1
	if left <= 0:
		var tid: String = str(active_thought.get("id", ""))
		active_thought = {}
		_complete_thought(tid)
	else:
		active_thought["turns_left"] = left

func _complete_thought(thought_id: String) -> void:
	if thought_id == "" or thoughts_done.has(thought_id):
		return
	thoughts_done.append(thought_id)
	var t: Dictionary = DataRegistry.get_thought(thought_id)
	var oc: Dictionary = t.get("on_complete", {})
	for fk in oc.get("flags", []):
		flags[str(fk)] = true
	var eff = oc.get("effects", {})
	if eff is Dictionary and not eff.is_empty():
		apply_effects(eff)
	var unlock: String = str(oc.get("unlock_event", ""))
	if unlock != "":
		add_deferred_event(unlock, 0)
	var title: String = str(t.get("title", thought_id))
	var english_title := DataRegistry.english_thought_title(thought_id, title)
	add_log(LocaleManager.ui_format(
		"💡 결론에 도달: %s", "💡 Reached a conclusion: %s",
		title, english_title), "system")
	thought_completed.emit(thought_id)
	stats_changed.emit()
