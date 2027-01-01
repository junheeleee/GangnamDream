extends RefCounted
## What each remaining fifth-year episode needs to know about the run. Only
## settled answers count. A score or an unopened invitation is not an answer.
const VISITS := preload("res://systems/StoryVisits.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const ARRIVAL := preload("res://systems/FirstArrival.gd")
const FACT := preload("res://systems/ThreePathsFacts.gd")
const THREE := preload("res://systems/ThreePaths.gd")
const SHOVEL := preload("res://systems/ShovelScene.gd")
const HOME := preload("res://systems/FamilyDoor.gd")
const COST := preload("res://systems/YearThreeFilm.gd")
const AUTUMN := preload("res://systems/AutumnMeetings.gd")
const CLINIC := preload("res://systems/Door212.gd")
const DAY := preload("res://systems/FirstDay.gd")


static func opens(route: String) -> bool:
	match route:
		"jiyeon":
			# She was told “I’ll wait” at the gate. Other couples keep their
			# existing wedding.
			var gate := FILM.choice_receipt(ARRIVAL.P.SEOUL)
			if not gate.has("arrival") or int(gate.get("choice_index",-1)) != 0 or VISITS.daeun_live(): return false
			var home := FILM.choice_receipt(VISITS.RETURN)
			return (home.is_empty() or home.has("late_story")) and VISITS.jiyeon_status() == "together"
		"alone":
			return friend() and VISITS.partner() == "" and not VISITS.exam_couple() and not opens("jiyeon")
	return false


static func friend() -> bool:
	return GameState.flags.get("arc_intro_hyunsu_seen",false) or GameState.cast.get("hyunsu",{}).get("met",false)


static func read(name: String) -> bool:
	var f := GameState.flags
	match name:
		"alive": return HOME.father_here()
		"friend": return friend()
		"shoes": return SHOVEL.memory().shoes
		"jaehyuk": return FILM.choice_receipt(SHOVEL.COUNTER).has("guarantor") and FACT._answer(SHOVEL.COUNTER) == 0
		"hajin": return FILM.choice_receipt(DAY.ID).has("first_day")
		"leveraged": return COST.cost_scene() == COST.COST_LEVERAGED
		"window","wall":
			var talk: String = str(FILM.choice_receipt(AUTUMN.SCENES.w85).get("autumn_answers",""))
			return talk.begins_with("0" if name == "window" else "1")
		"asked": return f.get(THREE.JIYEON_ASKED,false)
		"told": return f.get("told_jiyeon_about_records",false)
		"article": return f.get("arc_jiyeon_father_records_seen",false) or f.get("told_jiyeon_about_records",false)
		"hotel": return FACT._answer(VISITS.WEDDING) == 0
		"clinic": return f.get(CLINIC.CLINIC_FLAG,false)
		"photo": return f.get("hyunsu_photo_by_goal",false) or f.get("hyunsu_photo_by_door",false)
		"declared": return f.get("declared_dream",false)
		"boxes": return DAY._work() != ""
		"rider": return _worked(["job_02"])
		"office": return _worked(["job_03","job_06","job_07","job_08","job_09","job_12"])
	push_error("Unknown late story fact: " + name)
	return false


static func _worked(jobs: Array) -> bool:
	for row in FILM.FLOW.snapshot().get("routine_receipts",{}).values():
		if row.get("status") == "applied" and row.get("job_id") in jobs: return true
	return false
