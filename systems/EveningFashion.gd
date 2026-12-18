extends RefCounted
## Wardrobe catalogue. These IDs are persistent, independent of display order.
const TEXT := preload("res://locale/seoul_fashion.json")
const TABS := ["basics","eyes","shops","work","pins","finale"]
# Optional souvenirs are not part of the job catalogue or completion totals.
const SILVER := "pin_spadeSilver"
const GOLD := "pin_spadeGold"
const LAUREL := "pin_laurel"
const RIVER := "pin_riverMoon"
const SUNSET := "pin_namsan"
const SKYLINE := "pin_seoul"
const TITLE_PINS := {LAUREL:5, RIVER:10, SUNSET:25, SKYLINE:50}
const SOUVENIRS := [SILVER, GOLD, LAUREL, RIVER, SUNSET, SKYLINE]
const SHOP := {
	"linenBlue":[1,79000], "kiln":[1,129000],
	"mint":[2,29000], "plum":[2,49000],
	"pearl":[3,189000], "midnight":[3,349000],
}
const GIFTS := {"daeun_fireworks":2,"daeun_sea":1,"jiyeon_home_window":1,"jiyeon_sea":3}
const SECRET := ["nightRide","stampBook","afterRain","apricot","blueHour"]
# Each recipe names an age-matched silhouette, pigment and fabric.
# 0 jersey, 1 pinstripe, 2 windowpane, 3 rugby stripe, 4 twill, 5 fine stripe.
const CUTS := ["unemployed","part_time","office","corporate"]
const STREET := {
	"apricot":[2,"ae694e",5],"blueHour":[3,"3f4a7c",2],
	"linenBlue":[2,"6894ae",4],"kiln":[1,"8b4939",2],
	"mint":[0,"4c8886",3],"plum":[0,"834267",5],
	"pearl":[3,"b2967f",4],"midnight":[3,"29446a",1],
	"nightRide":[1,"245565",5],"stampBook":[0,"ab7634",3],"afterRain":[2,"475a86",2],
}
const JOBS := {
	"job_01":[1,"334e74",2],"job_02":[1,"9b4127",4],"job_03":[2,"586e7b",5],
	"job_04":[2,"586e5b",0],"job_05":[2,"916743",2],"job_06":[0,"2e5652",5],
	"job_07":[3,"303f56",1],"job_08":[3,"565964",4],"job_09":[2,"404e68",2],
	"job_10":[3,"776453",2],"job_11":[0,"493c65",3],"job_12":[2,"235969",1],
	"job_13":[0,"984944",3],"job_14":[3,"5a354e",1],"job_15":[3,"244f4a",2],
}
const ENDINGS := {
	"gangnam_dream":[3,"805628",1],"empty_house":[2,"595359",2],"with_daeun":[1,"8b4b55",2],
	"jiyeon_man":[3,"6c253c",4],"jaehyuk_way":[3,"343e66",2],"late_call":[0,"815838",5],
	"stable_success":[3,"475578",4],"ordinary_life":[0,"65777a",3],"burnout":[1,"705b48",4],
	"mental_break":[0,"65546b",5],"bankruptcy":[1,"615651",2],"crypto_ghost":[1,"325258",2],
	"startup_exit":[2,"495572",1],"political_fix":[3,"653d4c",2],"lonely_rich":[3,"403b51",1],
	"investment_master":[3,"2f614c",1],"reputation_legend":[2,"983920",4],
	"healthy_retirement":[0,"4d6b45",3],"debt_spiral":[1,"604042",5],"orthodox_pinnacle":[3,"887253",4],
	"orthodox_hollow":[3,"494e54",1],"balanced_life":[2,"59816c",2],"unorthodox_legend":[1,"875336",5],
	"early_retirement":[0,"354e82",3],"creator_success":[1,"644b77",2],"instant_legend":[0,"98512e",5],
	"full_circle":[2,"724c39",4],"gangnam_dream_white":[3,"ada99e",1],"second_love":[2,"59426c",2],
	"guardian":[1,"516d4c",4],"gambling_recovery":[0,"496983",5],"career_climber":[3,"456583",1],
	"career_burnout":[2,"775658",4],"sangchul_reckoning":[1,"323843",1],"writer":[2,"73523d",2],
}


static func line(id: String) -> String:
	return TEXT.data[id][LocaleManager.language]


static func ending(id: String) -> String:
	return id.trim_prefix("end_") if id.begins_with("end_") else ""


static func badge(id: String) -> String:
	return id.trim_prefix("pin_") if id.begins_with("pin_") else ""


static func recipe(id: String) -> Array:
	if STREET.has(id): return STREET[id]
	if JOBS.has(id): return JOBS[id]
	return ENDINGS.get(ending(id),[])


static func name_of(id: String) -> String:
	if id in TITLE_PINS:
		return preload("res://locale/title_book.json").data["pin" if id==LAUREL else id][LocaleManager.language]
	if id in STREET or id == "noPin" or id in SOUVENIRS: return line(id)
	if ending(id) in ENDINGS: return str(DataRegistry.get_ending(ending(id)).get("title",""))
	var job := id if id in JOBS else badge(id)
	return str(DataRegistry.get_job(job).get("name",""))


static func styles(tab: int) -> Array:
	match tab:
		2: return SHOP.keys()+SECRET
		3: return JOBS.keys()
		4: return ["noPin"]+JOBS.keys().map(func(job): return "pin_"+job)
		5: return ENDINGS.keys().map(func(key): return "end_"+key)
	return []


static func hidden(id: String) -> bool:
	return id in SECRET or ending(id) in ENDINGS


static func for_sale(index: int, pid: String) -> Array:
	var list := []
	for id in SHOP:
		if SHOP[id][0] == index: list.append(id)
	for id in GIFTS:
		if not pid.is_empty() and id.begins_with(pid+"_") and GIFTS[id]==index: list.append(id)
	return list


static func job_unlocks(week: int) -> Array:
	# Preserve prior jobs proved by actual dated decisions. Never infer a
	# career from the player's chosen shirt or a job offer.
	var ids := []
	var f: Dictionary = GameState.flags
	var records: Variant = f.get("career_decisions")
	if records is Dictionary:
		for row in records.values():
			if not row is Dictionary or row.get("job") not in JOBS: continue
			var when := int(row.get("week",0))
			if when >= 1 and when <= week and row.job not in ids: ids.append(row.job)
	var current: String = GameState.current_job.get("id","")
	if current in JOBS and int(f.get("job_started_turn",week)) <= week and current not in ids: ids.append(current)
	return ids
