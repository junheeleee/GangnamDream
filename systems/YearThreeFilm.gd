extends RefCounted
## 3년차 영화 편성: W132 상철과의 대면에서 실제로 고른 선택만 M34의 대가 장면 하나를 연다.

const FILM := preload("res://systems/YearOneFilm.gd")

const RECKONING := "arc_sangchul_reckoning"
const BURIED_SILENCE := "arc_sangchul_buried_silence"
const STAIRWELL := "arc_sangchul_stairwell"

const COST_REPORTED := "arc_y3_cost_after_reported"
const COST_FORGIVEN := "arc_y3_cost_after_forgiven"
const COST_LEVERAGED := "arc_y3_cost_after_leveraged"
const COST_REPAID := "arc_y3_cost_after_repaid"
const COST_BURIED := "arc_y3_cost_after_buried"
const COST_DISTANCED := "arc_y3_cost_after_distanced"

# 대면 선택 번호 순서: 신고, 용서, 이용, 아버지 빚을 갚게 함.
const RECKONING_COSTS := [COST_REPORTED, COST_FORGIVEN, COST_LEVERAGED, COST_REPAID]
const ALL_COSTS := [COST_REPORTED, COST_FORGIVEN, COST_LEVERAGED, COST_REPAID, COST_BURIED, COST_DISTANCED]

# 대면 다음 달(M34)의 첫 빈 주.
const COST_WEEKS := [133, 134, 135, 136]


static func scheduled(week: int) -> String:
	if FILM.week_has_choice(week) or not week in COST_WEEKS:
		return ""
	for id in ALL_COSTS:
		if FILM.read(id):
			return ""
	return cost_scene()


static func cost_scene() -> String:
	if FILM.choice_receipt(BURIED_SILENCE).get("choice_index") == 0:
		return COST_BURIED
	if FILM.choice_receipt(STAIRWELL).get("choice_index") == 0:
		return COST_DISTANCED
	var reckoning: Dictionary = FILM.choice_receipt(RECKONING)
	if reckoning.is_empty():
		return ""
	var index := int(reckoning.get("choice_index", -1))
	if index < 0 or index >= RECKONING_COSTS.size():
		return ""
	return str(RECKONING_COSTS[index])
