extends RefCounted
## 5년차 영화 편성(목표에서 먼 판). 5장 인과 경로·피날레 장부·부동산 R3 밖의 판에서,
## 그 판이 실제로 남긴 사람만 M53 국밥집과 M55 창원 병실에 앉힌다.

const FILM := preload("res://systems/YearOneFilm.gd")
const Y3 := preload("res://systems/YearThreeFilm.gd")
const WORDS := preload("res://locale/year_five_choices.json")

const OUTING_STATE := "later_outings"
const GUKBAP := "arc_y5_gukbap_hyunsu"
const TRAY := "arc_y5_hospital_tray_father"
const PETITION := "arc_y5_sangchul_petition"
const ALL := [GUKBAP, TRAY, PETITION]

# 기존 고정 장면이 없는 달의 첫 빈 주(12-08 세 정책 측정 기준).
const GUKBAP_WEEKS := [209, 210, 211, 212]
const TRAY_WEEKS := [217, 218, 219, 220]
const PETITION_WEEKS := [229, 230, 231, 232]

# 일반 판 5년차 장면(W211 이름의 경계 이후)은 25억 이상에서만 열린다. 그 아래가 목표에서 먼 판이다.
const FAR_FROM_GOAL_WON := 2_500_000_000.0


# An evening of the player's own on an otherwise empty week. A save entering
# later in the year only receives the parts for which it has an actual choice.
static func walk_beat(month_index: int) -> Dictionary:
	if month_index not in [53, 55, 58]:
		return {}
	var book: Dictionary = GameState.flags.get("sinchon_walk", {})
	var route := int(book.get("route", -1))
	var memory := int(book.get("memory", -1))
	var key := ""
	var options: Array[String] = []
	var place := "current_housing"
	var entry := ""
	match month_index:
		53:
			if book.has("route"):
				return {}
			entry = "route"
			key = "route_first"
			options.assign(["route_walk", "route_voice"])
		55:
			if route not in [0, 1] or book.has("memory"):
				return {}
			entry = "memory"
			if route == 0:
				key = "route_street"
				place = "sinchon_bus_stop_distant_bus_night"
				options.assign(["route_corner", "route_bus"])
			else:
				key = "route_record"
				options.assign(["route_keep", "route_short"])
		58:
			if route not in [0, 1] or memory not in [0, 1] or book.has("finished"):
				return {}
			entry = "finished"
			key = "route_end_%d%d" % [route, memory]
	var labels: Array[String] = []
	for option in options:
		labels.append(str(WORDS.data[option][LocaleManager.language]))
	return {"entry": entry, "text": str(WORDS.data[key][LocaleManager.language]), "place": place, "options": labels}


static func scheduled(week: int, father_passed: bool) -> String:
	if FILM.week_has_choice(week):
		return ""
	var flags: Dictionary = GameState.flags
	if week in GUKBAP_WEEKS and not preload("res://systems/LateStory.gd").retired(GUKBAP) and not FILM.read(GUKBAP) and hyunsu_ready(flags) and booked("soup"):
		return GUKBAP
	# 4년차 위기 뒤 아버지는 계속 입원 중이다(정본 father.life: hospitalized). 그 판만 병실로 간다.
	if week in TRAY_WEEKS and not FILM.read(TRAY) and not father_passed \
			and bool(flags.get("father_crisis_stabilized", false)) \
			and preload("res://systems/StoryVisits.gd").channel("father",week)!="" and booked("ward"):
		return TRAY
	if week in PETITION_WEEKS and far_from_goal() and not FILM.read(PETITION) and petition_ready(flags):
		return PETITION
	return ""


# 3년차 W132 대면을 끝까지 치르고(신고 제외) M34 대가 장면을 거친 판만, W135 기사로
# 입건된 상철이 선고 전 탄원서를 들고 온다. 그달에 지연 심판이 있었으면 열지 않는다.
const PETITION_SOURCES := ["cleared_father_debt_from_sangchul", "sangchul_forgiven", "sangchul_leveraged", "sangchul_truth_buried", "sangchul_quietly_distanced"]
const PETITION_COSTS := [Y3.COST_REPAID, Y3.COST_FORGIVEN, Y3.COST_LEVERAGED, Y3.COST_BURIED, Y3.COST_DISTANCED]


static func booked(key: String) -> bool:
	return GameState.flags.get(OUTING_STATE, {}).get(key, {}).get("stage", 0) == 2


static func petition_ready(flags: Dictionary) -> bool:
	if not bool(flags.get("arc_sangchul_year3_seen", false)) or bool(flags.get("sangchul_reported", false)) \
			or bool(flags.get("arc_jiyeon_verdict_seen", false)):
		return false
	var source := false
	for flag in PETITION_SOURCES:
		source = source or bool(flags.get(flag, false))
	if not source:
		return false
	for id in PETITION_COSTS:
		if FILM.read(id):
			return true
	return false


# M55 병실 선택은 W235 아버지 통화의 첫 장이 읽는다(description_if_known).
const TRAY_FLAGS := ["y5_far_father_told", "y5_far_father_unspoken", "y5_far_father_shown"]


static func tray_choice_made(flags: Dictionary) -> bool:
	for flag in TRAY_FLAGS:
		if bool(flags.get(flag, false)):
			return true
	return false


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


# An autumn Saturday belongs to one invitation. Both halves are normal StoryMode
# decisions. Only closed results in this run count, including after a reload.
const VISITS := preload("res://systems/StoryVisits.gd")
const SEPTEMBER := {
	"": "arc_y5_saturday_solo", "daeun": "arc_y5_saturday_daeun", "jiyeon": "arc_y5_saturday_jiyeon",
}
const OCTOBER := {
	"solo": "arc_y5_october_photo", "daeun": "arc_y5_october_sound", "jiyeon": "arc_y5_october_commute",
	"changed": "arc_y5_october_free", "counter": "arc_y5_october_counter", "delivery": "arc_y5_october_delivery",
	"team": "arc_y5_october_team", "office": "arc_y5_october_office", "client": "arc_y5_october_client",
	"shift": "arc_y5_october_shift",
}


static func _speaker() -> String:
	var job: String = GameState.current_job.get("id", "")
	if GameState.flags.get("startup_exit", false) and job == "job_11":
		return "shift"
	if not GameState.flags.get("startup_exit", false) and (job == "job_11" or GameState.flags.get("startup_founded", false)):
		return "team"
	const PATHS := preload("res://systems/LifePaths.gd")
	if PATHS.working():
		match PATHS.trade():
			"store": return "counter"
			"delivery": return "delivery"
	match job:
		"job_01": return "counter"
		"job_02": return "delivery"
		"job_04", "job_05", "job_10", "job_14", "job_15": return "client"
		"office", "job_03", "job_06", "job_07", "job_08", "job_09", "job_12", "job_13": return "office"
	return "shift"


static func _companion(week: int) -> String:
	var pid := VISITS.local_partner(week)
	return pid if pid != "" and GameState.cast.get(pid, {}).get("met", false) else ""


static func _answered(reads: Dictionary, first: int, ids: Dictionary) -> Dictionary:
	for week in range(first, first + 3):
		for row in reads.get(str(week), []):
			var key: Variant = ids.find_key(row.get("event_id", ""))
			var pick: Variant = row.get("choice_index", -1)
			# Disk JSON restores 0/1 as floats. Array membership is type-sensitive.
			if not (pick is int or pick is float) or (pick != 0 and pick != 1):
				continue
			if key != null and row.get("turn", week) == week:
				return {"key": key, "pick": int(pick)}
	return {}


# Two independent offers. A save made after the first summer can still start the second.
const FIRST_NIGHTS := [
	{"offer": 170, "reply": 182, "start": {"room": "arc_y4_first_room"},
		"answers": {"window": "arc_y4_first_window", "list": "arc_y4_first_list"}},
	{"offer": 210, "reply": 218, "start": {"table": "arc_y5_first_table"},
		"answers": {"call": "arc_y5_first_call", "map": "arc_y5_first_map"}},
]


static func first_night(week: int) -> String:
	if not FILM.FLOW.is_full_run():
		return ""
	for pair in FIRST_NIGHTS:
		var offer: bool = week >= pair.offer and week < pair.offer + 3
		if not offer and (week < pair.reply or week >= pair.reply + 3):
			continue
		var reads: Dictionary = FILM.FLOW.snapshot().get("read_receipts", {})
		if not reads.get(str(week), []).is_empty():
			return ""
		# Hajin already met the player in January. A later legacy save
		# with only the old post still gets its dinner call or map.
		if pair.offer == 210 and FILM.choice_receipt("arc_y5_first_table").has("first_day"):
			return ""
		var sent := _answered(reads, pair.offer, pair.start)
		if offer:
			return pair.start.values()[0] if sent.is_empty() else ""
		if sent.is_empty() or not _answered(reads, pair.reply, pair.answers).is_empty():
			return ""
		return pair.answers.values()[sent.pick]
	return ""


static func first_night_pages() -> PackedStringArray:
	var pages := PackedStringArray()
	if not FILM.FLOW.is_full_run() or GameState.turn < FIRST_NIGHTS[0].reply:
		return pages
	var reads: Dictionary = FILM.FLOW.snapshot().get("read_receipts", {})
	for pair in FIRST_NIGHTS:
		if GameState.turn < pair.reply:
			continue
		var sent := _answered(reads, pair.offer, pair.start)
		var done := _answered(reads, pair.reply, pair.answers)
		if sent.is_empty() or done.is_empty() or pair.answers.keys()[sent.pick] != done.key:
			continue
		pages.append(WORDS.data["first_" + done.key + str(done.pick)][LocaleManager.language])
	return pages


static func autumn(week: int) -> String:
	if week not in [226, 227, 228, 230, 231, 232] or not FILM.FLOW.is_full_run():
		return ""
	var reads: Dictionary = FILM.FLOW.snapshot().get("read_receipts", {})
	if not reads.get(str(week), []).is_empty():
		return ""
	var sent := _answered(reads, 226, SEPTEMBER)
	if week <= 228:
		return SEPTEMBER[_companion(week)] if sent.is_empty() else ""
	if sent.is_empty() or not _answered(reads, 230, OCTOBER).is_empty():
		return ""
	if sent.pick == 0:
		return OCTOBER[_speaker()]
	if sent.key == "":
		return OCTOBER.solo
	return OCTOBER[sent.key] if _companion(week) == sent.key else OCTOBER.changed


static func autumn_answer() -> Dictionary:
	if not FILM.FLOW.is_full_run() or GameState.turn < 230:
		return {}
	var reads: Dictionary = FILM.FLOW.snapshot().get("read_receipts", {})
	var sent := _answered(reads, 226, SEPTEMBER)
	var done := _answered(reads, 230, OCTOBER)
	if sent.is_empty() or done.is_empty():
		return {}
	# Never infer a remembered date or trade from the final job or current partner.
	if done.key in ["solo", "daeun", "jiyeon", "changed"]:
		var expected: String = "solo" if sent.key == "" else sent.key
		var missed_date: bool = done.key == "changed" and sent.key != ""
		if sent.pick != 1 or (done.key != expected and not missed_date):
			return {}
	elif sent.pick != 0:
		return {}
	done["after_key"] = "work" if sent.pick == 0 else done.key
	return done


static func autumn_memory() -> Dictionary:
	var done := autumn_answer()
	if done.is_empty(): return {}
	var event: Dictionary = DataRegistry.find_event(OCTOBER[done.key])
	if event.is_empty():
		return {}
	var lang := LocaleManager.language
	return {
		"answer": done,
		"title": event.title,
		"place": event.background,
		"line": WORDS.data["autumn_" + done.key + str(done.pick)][lang],
		"after": WORDS.data["autumn_after_" + done.after_key + str(done.pick)][lang],
	}


# 결말은 M55 병실 선택을 마지막 문단 바로 앞의 한 줄로 읽는다. 엔딩 라우팅(finish_run)은 바꾸지 않는다.
const PETITION_FLAGS := ["y5_far_signed_petition", "y5_far_refused_petition", "y5_far_petition_unanswered"]


static func ending_coda(flags: Dictionary) -> String:
	var lines: Array[String] = []
	for group in [TRAY_FLAGS, PETITION_FLAGS]:
		for flag in group:
			if bool(flags.get(flag, false)):
				lines.append(str(WORDS.data["far_coda_" + flag][LocaleManager.language]))
				break
	return "\n\n".join(lines)


static func with_ending_coda(prose: String, flags: Dictionary) -> String:
	var coda := ending_coda(flags)
	if coda.is_empty() or prose.strip_edges().is_empty():
		return prose
	var last := prose.rstrip("\n").rfind("\n\n")
	if last < 0:
		return prose + "\n\n" + coda
	return prose.substr(0, last) + "\n\n" + coda + prose.substr(last)
