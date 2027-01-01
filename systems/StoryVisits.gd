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
const DA_MOVE := "callback_daeun_deferred_silence"
const DA_PHOTO := "arc_daeun_year3_apart"
const DA_PHOTO_ECHO := "callback_daeun_married_echo"
const DA_STORE_MEMORY := "arc_daeun_later_echo"
const DA_CROSSING := "arc_daeun_year5_apart"
const DA_END := ["daeun_ended", "daeun_moved_on_accepted", "arc_daeun_05_breaking_seen"]
const J_END := ["jiyeon_left", "jiyeon_beautifully_apart", "jiyeon_respectfully_distanced",
	"jiyeon_hidden_feelings", "arc_jiyeon_year5_news_seen"]
const SANGCHUL_CLOSED := ["cut_sangchul_network","sangchul_network_finally_cut","sangchul_network_fully_cut",
		"sangchul_reported","sangchul_cut_ties","sangchul_quietly_distanced",
		"sangchul_network_final_use","sangchul_leverage_stopped"]
const BLOCKED := {
	"jaehyuk":["jaehyuk_final_break","blocked_jaehyuk_guarantee","jaehyuk_reported",
		"jaehyuk_scammed","jaehyuk_publicly_exposed","took_high_road"],
	"sangchul":SANGCHUL_CLOSED,
}


static func any_flag(keys: Array, flags: Dictionary = GameState.flags) -> bool:
	for key in keys:
		if flags.get(key, false): return true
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


static func _read_week(id: String) -> int:
	# Older runs can still have a dated read after the short event log rolled off.
	# A flag by itself is not evidence that a particular week was played.
	var week := when(id)
	if week > 0:
		return week
	var flow: Variant = GameState.flags.get(preload("res://systems/FullStoryFlow.gd").STATE_KEY)
	if flow is Dictionary and flow.get("read_receipts") is Dictionary:
		for rows in flow.read_receipts.values():
			if not rows is Array:
				continue
			for row in rows:
				if row is Dictionary and row.get("event_id") == id:
					var turn: Variant = row.get("turn")
					if turn is int or turn is float:
						return int(turn)
	return 0


static func daeun_photo_ready(week: int) -> bool:
	# Only the waiting path sends the Busan text. Don't let the photo race a
	# reservation that was pushed back by a fixed scene or a month boundary.
	if GameState.has_deferred_event(DA_MOVE):
		return false
	var departure := "arc_daeun_05_breaking"
	if GameState.flags.get("daeun_let_her_go", false):
		departure = "arc_daeun_ghost"
	elif GameState.flags.get("daeun_let_drift", false):
		departure = "arc_daeun_05_uncertain"
	var last_news := maxi(_read_week(departure), _read_week(DA_MOVE))
	# Six in-game months from the actual news. With only old flags left, use
	# the second half of year three without writing a date into the save.
	return week >= last_news + 24 if last_news > 0 else week >= 121


static func daeun_recall_ready(id: String, week: int) -> bool:
	if id == DA_MOVE:
		return not any_flag(["arc_daeun_year3_apart_seen", "daeun_last_call", "daeun_moved_on_accepted"]) and _read_week(id) == 0
	if id == DA_PHOTO_ECHO:
		var photo := _read_week(DA_PHOTO)
		return (photo == 0 or week >= photo + 12) and _read_week(id) == 0
	# Either fifth-year memory may have come first on a resumed run.
	var previous := DA_STORE_MEMORY if id == DA_CROSSING else DA_CROSSING
	if not GameState.flags.get(previous + "_seen", false):
		return true
	var last := _read_week(previous)
	return last == 0 or week >= last + 8


# Both the scene and its new gallery snapshot use the same reading.
static func sangchul_recall_allowed(id: String, selector: String) -> bool:
	if id != "arc_y4_network_bill" or selector != "used_sangchul_knowingly":
		return true
	for flag in SANGCHUL_CLOSED:
		if not GameState.flags.get(flag, false):
			continue
		# W146 can reverse W134, but not a later refusal or a report.
		if flag in ["cut_sangchul_network", "sangchul_network_final_use"] \
				and GameState.flags.get("sangchul_used_fully", false):
			continue
		return false
	return true


static func daeun_live() -> bool:
	return any_flag(["daeun_romance_started","daeun_married"]) and not daeun_ended()


const HILL := "jiyeon_hill_home"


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
		# “I’ll keep being your customer” leaves the door on the hill open.
		if idx >= 0: return "together" if idx==0 or GameState.flags.get(HILL,false) else "apart"
	if chose(SEOUL)==1 or chose("arc_jiyeon_year4_seoul_daeun")==0: return "apart"
	if GameState.flags.get("jiyeon_romance_started",false): return "together"
	return ""


# The exam answer is the invitation. A high affinity or a later reconciliation
# alone must never turn the earlier farewell into a date.
static func exam_couple() -> bool:
	return is_same(GameState.flags.get("jiyeon_exam_accepted"), true) \
		and not daeun_live() and not any_flag(J_END) and jiyeon_status() not in ["apart", "left"]


const BUSAN_POSTCARD := "callback_jiyeon_busan_postcard"
const EXAM_TICKET := "jiyeon_exam_ticket"


static func already_knows_busan() -> bool:
	# A later breakup cannot turn a farewell into news again.
	return is_same(GameState.flags.get(EXAM_TICKET), true) or exam_couple()


static func partner() -> String:
	if daeun_live(): return "daeun"
	if GameState.flags.get("jiyeon_romance_started",false) and jiyeon_status()=="together":
		return "jiyeon"
	return ""


static func busan(week: int) -> bool:
	var opened := when(RETURN)
	# Her own office and flat are already in Seoul in the newer spring.
	if GameState.flags.get(HILL,false): return opened > 0 and week < opened
	if opened > 0: return month(week) <= month(opened)
	if GameState.flags.get("arc_jiyeon_year5_return_seen", false):
		# Old saves have no week on the event. Month 49 is the earliest
		# possible announcement. Never restart the countdown on each load.
		return week >= 193 and week <= 196 and not GameState.flags.get("arc_jiyeon_wedding_gap_seen",false)
	return any_flag(["arc_y3_jiyeon_departure_seen","arc_jiyeon_year4_call_seen",
		"arc_jiyeon_year5_news_seen","jiyeon_lovers_acknowledged"]) or when(DEPART)>0


static func hometown(week: int) -> bool:
	# The trip starts on the train. Both versions of the family dinner
	# converge on the same night bus, after the last choice at the table.
	var departure := when("arc_daeun_hometown_1")
	var home := when("arc_daeun_hometown_table_decision")
	if home > 0 and home <= week:
		return false
	if home == 0 and GameState.flags.get("arc_daeun_hometown_2_seen", false):
		return false
	if departure > 0:
		return departure <= week
	# Old saves may retain only the flags after history trimming.
	return GameState.flags.get("arc_daeun_hometown_1_seen", false)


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
