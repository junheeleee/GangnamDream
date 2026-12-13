extends Node

signal job_changed(new_job: Dictionary)
signal promoted(job: Dictionary, bonus: float)

const LIFE := preload("res://systems/CareerLife.gd")
const EXPERIENCE := [0, 0, 6, 18, 30]


# Track completed paid months, separately from promotions and signing a job.
# Legacy total months still count, but a same-day hire isn't a prior posting.
func career_lock(job: Dictionary) -> String:
	var tier := int(job.get("tier", 1))
	if tier <= 1: return ""
	var months := int(GameState.flags.get("career_months_total", 0))
	var past := int(GameState.flags.get("paid_job_tier", 0))
	if not GameState.flags.has("paid_job_tier") and months > 0:
		past = int(GameState.flags.get("max_job_tier", 0))
	if past < tier - 1 or months < EXPERIENCE[tier]:
		return LIFE.line("prerequisite") % [tier - 1, EXPERIENCE[tier], months]
	return ""


func apply_for_job(job_id):
	var job = DataRegistry.get_job(job_id)
	if job.is_empty():
		return {"success": false, "message": LocaleManager.ui("존재하지 않는 직업입니다.", "Job does not exist.")}
	var lock := career_lock(job)
	if not lock.is_empty(): return {"success": false, "message": lock}
	if not _check_requirements(job.get("requirements", {})):
		return {"success": false, "message": LocaleManager.ui("지원 조건이 부족합니다.", "You do not meet the requirements.")}
	if not GameState.current_job.is_empty():
		quit_job(false)
	GameState.current_job = job.duplicate(true)
	GameState.job_tenure = 0
	GameState.work_performance = 50
	GameState.flags["job_started_turn"] = GameState.turn
	var base_sal := LIFE.start_contract(GameState.current_job)
	GameState.monthly_income += base_sal
	GameState.flags["has_job"] = true
	# 취업 준비 보너스: 이력서 완성 +10, 면접 연습 +7
	var prep_bonus = 0
	var used_resume_prep := bool(GameState.flags.get("resume_polished", false))
	var used_interview_prep := bool(GameState.flags.get("interview_practiced", false))
	if used_resume_prep:
		prep_bonus += 10
		GameState.flags.erase("resume_polished")
	if used_interview_prep:
		prep_bonus += 7
		GameState.flags.erase("interview_practiced")
	# 외모 보정: 첫인상이 좋으면 업무 스타트 유리
	var appear_bonus := 0
	if GameState.appearance >= 80:
		appear_bonus = 10
	elif GameState.appearance >= 60:
		appear_bonus = 5
	GameState.work_performance = clamp(GameState.work_performance + prep_bonus + appear_bonus, 0, 100)
	# 최고 직업 티어 갱신 — 다음 티어 잠금 해제에 사용
	var job_tier: int = int(job.get("tier", 1))
	if job_tier > int(GameState.flags.get("max_job_tier", 0)):
		GameState.flags["max_job_tier"] = job_tier
	var prep_log := ""
	if used_resume_prep and used_interview_prep:
		prep_log = LocaleManager.ui(
			". 준비해 간 서류와 답변은 채용 자리에서도 그대로 쓰였다.",
			". The documents and answers prepared beforehand were used again during hiring.")
	elif used_resume_prep:
		prep_log = LocaleManager.ui(
			". 준비해 간 서류는 채용 자리에서도 그대로 쓰였다.",
			". The documents prepared beforehand were used again during hiring.")
	elif used_interview_prep:
		prep_log = LocaleManager.ui(
			". 연습해 둔 답변은 채용 자리에서도 그대로 쓰였다.",
			". The answers rehearsed beforehand were used again during hiring.")
	GameState.add_log(LocaleManager.ui("%s 취업. 월급 %s%s", "Hired at %s. Salary %s%s") % [GameState.get_job_display_name(job), GameState.format_money(base_sal), prep_log], "job")
	job_changed.emit(GameState.current_job)
	return {"success": true, "message": LocaleManager.ui("취업 완료", "Hired")}

func quit_job(voluntary):
	if GameState.leave_current_job(voluntary) and voluntary:
		job_changed.emit({})

func process_monthly_job():
	if GameState.current_job.is_empty():
		# 무직 스트레스는 apply_monthly_pressure()에서 이미 처리됨 (+6/월)
		# 여기서 추가로 더하면 이중 계산이 됨 — 제거
		return
	var job = GameState.current_job
	GameState.job_tenure += 1
	if float(job.get("effective_salary", job.get("base_salary", 0))) > 0:
		GameState.flags["paid_job_tier"] = maxi(int(GameState.flags.get("paid_job_tier", 0)), int(job.get("tier", 1)))
		GameState.flags["career_months_total"] = int(GameState.flags.get("career_months_total", 0)) + 1
	GameState.modify_stat("mental", -int(job.get("stress_per_month", 6)) / 2)
	for stat in job.get("stat_gains", {}):
		if randf() < 0.55:
			GameState.modify_stat(stat, int(job["stat_gains"][stat]))
	GameState.work_performance = clamp(GameState.work_performance + randi_range(-4, 8), 0, 100)
	if job.has("review_balance"):
		job.review_months += 1
		if job.review_months >= 6 and GameState.work_performance >= 60:
			var raise_by := int(job.review_balance)
			job.erase("review_balance")
			job.erase("review_months")
			job.effective_salary += raise_by
			GameState.monthly_income += raise_by
			GameState.add_log(LIFE.line("review_done") % LIFE.BUDGET.won(raise_by), "job")
		elif job.review_months >= 6:
			GameState.add_log(LIFE.line("review_wait") % GameState.work_performance, "job")
	var promo_count = int(GameState.current_job.get("promotion_count", 0))
	var max_promo = int(job.get("max_promotions", 3))
	if not job.has("review_balance") and GameState.job_tenure >= int(job.get("promotion_threshold", 999)) and GameState.work_performance >= 60 and randf() < 0.35 and promo_count < max_promo:
		_promote(job)

func get_available_jobs():
	var rows: Array = []
	for job in DataRegistry.jobs:
		var row = job.duplicate(true)
		var reason := career_lock(job)
		row["locked"] = not reason.is_empty()
		row["lock_reason"] = reason
		row["eligible"] = reason.is_empty() and _check_requirements(job.get("requirements", {}))
		row["base_salary"] = LIFE.starting_salary(job)
		rows.append(row)
	return rows

func _promote(job):
	var bonus = float(job.get("promotion_bonus", 0.0))
	GameState.monthly_income += bonus
	GameState.current_job["effective_salary"] = float(GameState.current_job.get("effective_salary",
		GameState.current_job.get("base_salary", 0.0))) + bonus
	GameState.add_money(bonus * 2.0)
	GameState.modify_hidden_stat("reputation", 6)
	# 승진 = 직장 내 관계망 확장 → 사회성 직접 반영
	GameState.modify_stat("social_skill", 1)
	GameState.job_tenure = 0
	var promo_count = int(GameState.current_job.get("promotion_count", 0)) + 1
	if not GameState.current_job.is_empty():
		GameState.current_job["promotion_count"] = promo_count
		preload("res://systems/CareerLife.gd").after_promotion(promo_count)
	var max_promo = int(job.get("max_promotions", 3))
	GameState.add_log(LocaleManager.ui("⬆ 승진 (%d/%d): 월급 +%s", "⬆ Promotion (%d/%d): salary +%s") % [promo_count, max_promo, GameState.format_money(bonus)], "job")
	promoted.emit(job, bonus)
	# 승진할 때마다 직장 내 암투 이벤트 트리거
	if GameState._full_story_run() and not preload("res://systems/CareerContract.gd").corporate():
		return
	var drama_ev = DataRegistry.find_event("drama_office_politics")
	if not drama_ev.is_empty() and randf() < 0.6:
		EventManager.queue_event(drama_ev)

func _check_requirements(req):
	for key in req:
		var val = req[key]
		match key:
			"min_intelligence":
				if GameState.intelligence < int(val): return false
			"min_social", "min_social_skill":
				if GameState.social_skill < int(val): return false
			"min_appearance":
				if GameState.appearance < int(val): return false
			"min_investment_skill":
				if GameState.investment_skill < int(val): return false
			"min_money":
				if GameState.money < float(val): return false
			"flag":
				if not GameState.flags.get(str(val), false): return false
	return true
