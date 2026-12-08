extends RefCounted
## 2년차를 한 편으로 묶는 편성. 1년차에 실제로 읽은 문과 그 선택만 다음 장면을 연다.
## 옛 월간 약속(selected commitment)은 읽지 않는다.

const FILM := preload("res://systems/YearOneFilm.gd")

const SOURCE_REVIEW := "arc_y2_sangchul_source_review"
const SANGCHUL_DOOR := "arc_y2_sangchul_chosen_door"
const DOOR_NONE := "arc_y2_chosen_door_none"
const COST := "arc_y2_open_door_cost"
const COST_EXPLANATION := "arc_y2_open_door_cost_explanation"
const COST_CANCEL := "arc_y2_open_door_cost_cancel_repeat"
const HOSPITAL := "arc_y2_hospital_door"

const Y1_SANGCHUL_DOOR := "arc_y1_sangchul_open_door"
const Y1_NO_DOOR := "arc_y1_open_door_none"
const FATHER_HOSPITAL := "arc_father_03_hospital"

# 기존 고정 장면이 없는 주만 쓴다(준비도 보고 W49~96 편성 기준).
const SOURCE_WEEKS := [54, 55]
const DOOR_WEEKS := [78, 79]
const COST_WEEKS := [83, 84]
const HOSPITAL_WEEKS := [91, 92]


static func scheduled(week: int, father_passed: bool) -> String:
	if FILM.week_has_choice(week):
		return ""
	if week in SOURCE_WEEKS and FILM.read(Y1_SANGCHUL_DOOR) and not FILM.read(SOURCE_REVIEW):
		return SOURCE_REVIEW
	if week in DOOR_WEEKS:
		if FILM.read(SOURCE_REVIEW) and not FILM.read(SANGCHUL_DOOR):
			return SANGCHUL_DOOR
		if FILM.read(Y1_NO_DOOR) and not FILM.read(DOOR_NONE):
			return DOOR_NONE
	if week in COST_WEEKS and FILM.read(SANGCHUL_DOOR):
		var cost := cost_for(int(FILM.choice_receipt(SANGCHUL_DOOR).get("choice_index", -1)))
		if not cost.is_empty() and not FILM.read(cost):
			return cost
	if week in HOSPITAL_WEEKS and not father_passed and FILM.read(FATHER_HOSPITAL) and not FILM.read(HOSPITAL):
		return HOSPITAL
	return ""


## M20 상철 현장에서 실제로 고른 문이 M21의 청구 형태를 정한다.
static func cost_for(door_choice: int) -> String:
	match door_choice:
		0:
			return COST_EXPLANATION  # 사람들 앞에서 물었고, 담당자와의 검토 약속이 남았다.
		1:
			return COST  # 한 구역에 실제로 들어갔고, 그 정산서가 온다.
		2:
			return COST_CANCEL  # 출입증을 돌려줬고, 같은 사람들의 다음 좌석이 온다.
	return ""
