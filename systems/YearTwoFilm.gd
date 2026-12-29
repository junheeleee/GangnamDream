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
const JIYEON_DOOR := "arc_y2_jiyeon_chosen_door"

const Y1_SANGCHUL_DOOR := "arc_y1_sangchul_open_door"
const Y1_NO_DOOR := "arc_y1_open_door_none"
const FATHER_HOSPITAL := "arc_father_03_hospital"
const Y1_JIYEON_TABLE := "arc_y1_jiyeon_last_table"

# 기존 고정 장면이 없는 주만 쓴다(준비도 보고 W49~96 편성 기준).
const SOURCE_WEEKS := [54, 55]
const DOOR_WEEKS := [78, 79]
const COST_WEEKS := [83, 84]
const HOSPITAL_WEEKS := [91, 92]


static func can_help_at_office(week: int) -> bool:
	# The earlier coffee invitation was for investors. Helping with the copier
	# only needs the office visit, even if the player declined that dinner.
	const VISITS := preload("res://systems/StoryVisits.gd")
	if VISITS.channel("sangchul", week) != "local" or VISITS.channel("father", week) != "phone":
		return false
	for id in FILM.FIRST_MEETINGS["sangchul"]:
		var first := VISITS.when(id)
		if first > 0:
			return first <= 48
	# Old saves without a dated introduction may still have the coffee receipt.
	var coffee := VISITS.when("arc_sangchul_02_coffee")
	return coffee > 0 and coffee <= 48


static func scheduled(week: int, father_passed: bool) -> String:
	if FILM.week_has_choice(week):
		return ""
	if week in SOURCE_WEEKS and FILM.read(Y1_SANGCHUL_DOOR) and not FILM.read(SOURCE_REVIEW):
		return SOURCE_REVIEW
	# M20 문은 한 판에 하나다. 상철 갈래가 먼저, 다음이 1년차 금요일 자리에 간 지연, 마지막이 놓친 문이다.
	if week in DOOR_WEEKS and not _m20_door_read():
		if FILM.choice_receipt(SOURCE_REVIEW).get("choice_index") in [0, 1]:
			return SANGCHUL_DOOR
		if FILM.choice_receipt(Y1_JIYEON_TABLE).get("choice_index") == 0 \
				and not bool(GameState.flags.get("daeun_romance_started", false)):
			return JIYEON_DOOR
		if FILM.read(Y1_NO_DOOR):
			return DOOR_NONE
	if week in COST_WEEKS and FILM.read(SANGCHUL_DOOR):
		var cost: String = door_cost(GameState.flags)
		if not cost.is_empty() and not FILM.read(cost):
			return cost
	const DOOR := preload("res://systems/FamilyDoor.gd")
	if week in HOSPITAL_WEEKS and DOOR.active(DOOR.H.WARD):
		if not father_passed:
			var visit := DOOR.hospital_week(week)
			if not visit.is_empty():
				return visit
		return preload("res://systems/AutumnMeetings.gd").new().due(week)
	# Older runs still use the weekend card and a separate December visit.
	if week in HOSPITAL_WEEKS and not father_passed and FILM.read(FATHER_HOSPITAL) and not FILM.read(HOSPITAL) \
			and FILM.choice_receipt(FATHER_HOSPITAL).get("choice_index") != 0:
		return HOSPITAL
	if week >= 81 and week <= 92:
		return preload("res://systems/AutumnMeetings.gd").new().due(week)
	return ""


## M20 상철 현장에서 실제로 고른 문(선택 플래그)이 M21의 청구 형태를 정한다.
static func door_cost(flags: Dictionary) -> String:
	if flags.get("y2_sangchul_door_asked", false):
		return COST_EXPLANATION  # 사람들 앞에서 물었고, 담당자와의 검토 약속이 남았다.
	if flags.get("y2_sangchul_door_one_zone", false):
		return COST  # 한 구역에 실제로 들어갔고, 그 정산서가 온다.
	if flags.get("y2_sangchul_door_returned", false):
		return COST_CANCEL  # 출입증을 돌려줬고, 같은 사람들의 다음 좌석이 온다.
	return ""


static func _m20_door_read() -> bool:
	return FILM.read(SANGCHUL_DOOR) or FILM.read(JIYEON_DOOR) or FILM.read(DOOR_NONE)
