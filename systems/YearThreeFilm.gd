extends RefCounted
## 3년차 영화 편성: W132 상철과의 대면에서 실제로 고른 선택만 M34의 대가 장면 하나를 연다.

const FILM := preload("res://systems/YearOneFilm.gd")

const CAFE := "arc_y3_imga_cafe"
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

const PRICE_READY := "imga_price_ready"
const NEWS := "arc_sangchul_year3"
const TRUTH_FATHER := "arc_y3_truth_heard_by_father"
const TRUTH_NONE := "arc_y3_truth_heard_by_none"

# 대면 다음 달(M34)과 그다음 달(M35)의 첫 빈 주.
const COST_WEEKS := [133, 134, 135, 136]
const TRUTH_WEEKS := [137, 138, 139, 140]


static func scheduled(week: int, father_passed: bool) -> String:
	if FILM.week_has_choice(week):
		return ""
	if week in COST_WEEKS:
		for id in ALL_COSTS:
			if FILM.read(id):
				return ""
		return cost_scene()
	if week in TRUTH_WEEKS and not FILM.read(TRUTH_FATHER) and not FILM.read(TRUTH_NONE):
		if GameState.flags.get(PRICE_READY,false):
			return "" if father_passed else TRUTH_FATHER
		if not confronted():
			return ""
		# W134 기사 뒤 아버지에게 전화한 판만, 아버지가 그 진실을 직접 듣는다.
		if not father_passed and FILM.choice_receipt(NEWS).get("choice_index") == 1:
			return TRUTH_FATHER
		return TRUTH_NONE
	return ""


# The cafe combines the four answers and the two ways of leaving. A
# scheduled or unfinished conversation is not proof of the player's answer.
static func _cafe_cost() -> String:
	var row := FILM.choice_receipt(CAFE)
	if row.get("turn") != 132 or not row.get("guarantor") is Dictionary:
		return ""
	var index: Variant = row.get("choice_index")
	# JSON saves restore whole-number choices as floats.
	if not (index is int or index is float) or not (index >= 0 and index < ALL_COSTS.size()) or int(index) != index:
		return ""
	return ALL_COSTS[int(index)]


static func confronted() -> bool:
	if not _cafe_cost().is_empty():
		return true
	return FILM.read(RECKONING) or FILM.read(BURIED_SILENCE) or FILM.read(STAIRWELL)


static func cost_scene() -> String:
	var cafe_cost := _cafe_cost()
	if not cafe_cost.is_empty():
		return cafe_cost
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
