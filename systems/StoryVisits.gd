extends RefCounted
## Evidence for optional contact. A stage is neither a location nor consent to
## date. Mandatory scenes (including hospital visits and reunions) own their
## own invitations. Unknown faces are never added to the phone by a lookup.
const RETURN := "arc_jiyeon_year5_return"
const DEPART := "arc_y3_jiyeon_departure"
const CALL := "arc_jiyeon_year4_call"
const SEOUL := "arc_jiyeon_year4_seoul"
const NEWS := "arc_jiyeon_year5_news"
const FEELINGS := "arc_jiyeon_y5_feelings"
const WEDDING := "arc_jiyeon_wedding_gap_decision"
const VERDICT := "arc_jiyeon_verdict_decision"
const DA_END := ["daeun_ended", "daeun_moved_on_accepted", "arc_daeun_05_breaking_seen"]
const J_END := ["jiyeon_left", "jiyeon_beautifully_apart", "jiyeon_respectfully_distanced",
	"jiyeon_hidden_feelings", "arc_jiyeon_year5_news_seen"]
const BLOCKED := {
	"jaehyuk":["jaehyuk_final_break","blocked_jaehyuk_guarantee","jaehyuk_reported",
		"jaehyuk_scammed","jaehyuk_publicly_exposed","took_high_road"],
	"sangchul":["cut_sangchul_network","sangchul_network_finally_cut","sangchul_network_fully_cut",
		"sangchul_reported","sangchul_cut_ties","sangchul_quietly_distanced"],
}


static func any_flag(keys: Array) -> bool:
	for key in keys:
		if GameState.flags.get(key, false): return true
	return false


static func fact(id: String) -> Dictionary:
	var scene: Variant = GameState.story_facts.get("scenes", {}).get(id)
	if scene is Dictionary and scene.get("last_week") != null and scene.get("choice") != null:
		return scene
	for i in range(GameState.event_log.size()-1,-1,-1):
		var row: Dictionary = GameState.event_log[i]
		if row.get("event_id") == id:
			return {"last_week":row.get("turn",0),"choice":row.get("choice_index",-1)}
	return scene if scene is Dictionary else {}


static func when(id: String) -> int:
	var value: Variant = fact(id).get("last_week")
	return int(value) if value is int or value is float else 0


static func chose(id: String) -> int:
	var value: Variant = fact(id).get("choice")
	return int(value) if value is int or value is float else -1


static func month(week: int) -> int:
	return maxi(0,week-1)/4


static func evening() -> int:
	# The bank has already rolled over. The room and its photographs still
	# belong to the month shown on the receipt.
	var pending: Dictionary = GameState.flags.get("full_story_month_cash_view",{}).get("pending",{})
	var closed := int(pending.get("closing_turn",0))
	return closed if closed > 0 and closed+1 == GameState.turn else GameState.turn


static func daeun_ended() -> bool:
	return any_flag(GameState.DAEUN_CHOICE_SEPARATION_FLAGS) or any_flag(DA_END)


static func daeun_live() -> bool:
	return any_flag(["daeun_romance_started","daeun_married"]) and not daeun_ended()


static func jiyeon_status() -> String:
	# A witnessed verdict overrides stale flags. A brief Seoul visit is not
	# the fifth-year decision, even when her cast stage says honest_together.
	if daeun_live(): return ""
	var verdict := chose(VERDICT)
	if verdict in [0,1,2]: return "left" if verdict == 1 else "together"
	if GameState.flags.get("jiyeon_left",false): return "left"
	if any_flag(["arc_jiyeon_wedding_gap_seen","arc_jiyeon_wedding_night_seen"]) or chose(WEDDING) >= 0:
		return "together"
	if any_flag(J_END) or when(NEWS)>0: return "apart"
	for id in [RETURN,FEELINGS]:
		var idx := chose(id)
		if idx >= 0: return "together" if idx==0 else "apart"
	if chose(SEOUL)==1 or chose("arc_jiyeon_year4_seoul_daeun")==0: return "apart"
	if GameState.flags.get("jiyeon_romance_started",false): return "together"
	return ""


static func partner() -> String:
	if daeun_live(): return "daeun"
	if GameState.flags.get("jiyeon_romance_started",false) and jiyeon_status()=="together":
		return "jiyeon"
	return ""


static func busan(week: int) -> bool:
	var opened := when(RETURN)
	if opened > 0: return month(week) <= month(opened)
	if GameState.flags.get("arc_jiyeon_year5_return_seen", false):
		# Old saves have no week on the event. Month 49 is the earliest
		# possible announcement. Never restart the countdown on each load.
		return week >= 193 and week <= 196 and not GameState.flags.get("arc_jiyeon_wedding_gap_seen",false)
	return any_flag(["arc_y3_jiyeon_departure_seen","arc_jiyeon_year4_call_seen",
		"arc_jiyeon_year5_news_seen","jiyeon_lovers_acknowledged"]) or when(DEPART)>0


static func hometown(week: int) -> bool:
	if GameState.flags.get("arc_daeun_hometown_2_seen",false) or when("arc_daeun_hometown_table_decision")>0:
		return false
	if GameState.flags.get("arc_daeun_hometown_1_seen",false): return true
	var departed := when("arc_y3_daeun_hometown_departure")
	if departed<=0 or week<departed: return false
	# Open ticket. Only a subsequent scene in Seoul places her back there.
	for id in ["arc_daeun_year4_together","arc_daeun_year4_quiet","arc_daeun_our_home","arc_daeun_proposal_answer","arc_daeun_wedding_day"]:
		if when(id)>departed: return false
	return true


static func channel(pid: String, week: int) -> String:
	var f: Dictionary = GameState.flags
	var actor: Dictionary = GameState.cast.get(pid,{})
	var stage: String = actor.get("stage","unknown")
	var known: bool = actor.get("met",false)
	if pid in BLOCKED and any_flag(BLOCKED[pid]): return ""
	match pid:
		"jiyeon":
			if jiyeon_status() in ["left","apart"] or any_flag(J_END): return ""
			if not (known or any_flag(["jiyeon_shared_phone","jiyeon_had_coffee","jiyeon_romance_started",
					"arc_jiyeon_year4_call_seen","jiyeon_lovers_acknowledged","arc_y3_jiyeon_departure_seen"])): return ""
			if busan(week): return "busan"
			if stage in ["disillusioned","distant","hurt","rejected_help"]: return ""
			if not any_flag(["jiyeon_shared_phone","jiyeon_had_coffee","jiyeon_honest",
					"jiyeon_kept_cafe_appointment","jiyeon_romance_started"]): return ""
		"daeun":
			if daeun_ended(): return ""
			if not (daeun_live() or any_flag(["daeun_close_bond","daeun_chose_her","daeun_together_path"]) and known): return ""
			if hometown(week):
				if chose("arc_y3_daeun_hometown_departure")==2: return ""
				return "phone"
			if stage in ["uncertain","wary","distant"]: return "phone"
		"father":
			if stage=="passed" or any_flag(["father_passed","arc_father_passing_seen"]): return ""
			if stage in ["health_crisis","hospitalized"] or f.get("father_crisis_stabilized",false): return "care"
			return "phone"
		"mother": return "phone"
		"hyunsu":
			if not (known or any_flag(["arc_intro_hyunsu_seen","hyunsu_reconnected","hyunsu_pass_news_seen"])): return ""
			if stage=="deployed" or any_flag(["hyunsu_pass_news_seen","hyunsu_departure_meal","hyunsu_drift_ignored","hyunsu_reconnected"]) or GameState.housing!="gosiwon":
				return "phone"
		"jaehyuk":
			if stage in ["betrayed","reported","blackmailed","retreating"]: return ""
			if not known and not f.get("arc_jaehyuk_reunion_seen",false): return ""
			if stage in ["guarded","suspect","uncomfortable"] or any_flag(["jaehyuk_refused","hyunsu_warned"]): return "phone"
		"sangchul":
			if f.get("arc_sangchul_year3_seen",false) or stage in ["cut_off","exposed"] or not (known or f.get("arc_sangchul_met_seen",false)): return ""
			if stage=="strained": return "phone"
		"minseo":
			if not any_flag(["got_minseo_card","minseo_real_talk"]): return ""
		"goshiwon_owner":
			if GameState.housing!="gosiwon" or not (known or when("arc_rescue_job")>0): return ""
		"boss":
			if GameState.current_job.is_empty() or not (known or when("arc_job_vs_invest")>0): return ""
			if int(f.get("job_started_turn",0)) > when("arc_job_vs_invest"): return ""
		"cafe_investor":
			if not (known or when("cafe_talk_01")>0): return ""
		"cafe_broker_kim":
			if not (known or when("cafe_cb_stole_smart")>0): return ""
			return "phone"
		"housing_counselor":
			if not (known or when("v2_m4_housing_consultation_anchor")>0): return ""
			return "phone"
		"mentor":
			if not (known or when("racetrack_mentor_meet")>0): return ""
			return "phone"
		"seongjun","jaewon":
			if not known: return ""
			return "phone"
		_: return ""
	return "local"


static func local_partner(week: int) -> String:
	var pid := partner()
	return pid if pid!="" and channel(pid,week)=="local" else ""
