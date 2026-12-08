extends RefCounted
## 5년차 영화 편성(목표에서 먼 판). 5장 인과 경로·피날레 장부·부동산 R3 밖의 판에서,
## 그 판이 실제로 남긴 사람만 M53 국밥집과 M55 창원 병실에 앉힌다.

const FILM := preload("res://systems/YearOneFilm.gd")

const GUKBAP := "arc_y5_gukbap_hyunsu"
const TRAY := "arc_y5_hospital_tray_father"
const ALL := [GUKBAP, TRAY]

# 기존 고정 장면이 없는 달의 첫 빈 주(12-08 세 정책 측정 기준).
const GUKBAP_WEEKS := [209, 210, 211, 212]
const TRAY_WEEKS := [217, 218, 219, 220]

# 일반 판 5년차 장면(W211 이름의 경계 이후)은 25억 이상에서만 열린다. 그 아래가 목표에서 먼 판이다.
const FAR_FROM_GOAL_WON := 2_500_000_000.0


static func scheduled(week: int, father_passed: bool) -> String:
	if not far_from_goal() or FILM.week_has_choice(week):
		return ""
	var flags: Dictionary = GameState.flags
	if week in GUKBAP_WEEKS and not FILM.read(GUKBAP) and hyunsu_ready(flags):
		return GUKBAP
	# 4년차 위기 뒤 아버지는 계속 입원 중이다(정본 father.life: hospitalized). 그 판만 병실로 간다.
	if week in TRAY_WEEKS and not FILM.read(TRAY) and not father_passed \
			and bool(flags.get("father_crisis_stabilized", false)) \
			and not bool(flags.get("father_passed", false)):
		return TRAY
	return ""


static func hyunsu_ready(flags: Dictionary) -> bool:
	# W200 영상통화를 받았고, 국밥집에서 실제로 마주 앉은 적이 있는 판(재취업 재회) 또는 합격 판.
	return bool(flags.get("hyunsu_year5_call_seen", false)) \
		and (bool(flags.get("hyunsu_passed", false)) or bool(flags.get("hyunsu_reconnected", false)))


static func far_from_goal() -> bool:
	if not GameState.chapter5_causal_entry_snapshot().is_empty():
		return false
	if not GameState.chapter5_finale_entry_snapshot().is_empty():
		return false
	if GameState.chapter5_finale_holds_ending():
		return false
	var assets := float(GameState.get_total_asset_value())
	return is_finite(assets) and assets < FAR_FROM_GOAL_WON
