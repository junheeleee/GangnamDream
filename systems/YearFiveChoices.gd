extends RefCounted

const VISITS := preload("res://systems/StoryVisits.gd")
const WORDS := preload("res://locale/year_five_choices.json")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const WEDDING := "arc_jiyeon_wedding_gap_decision"
const HY_VIDEO := "hyunsu_year5_call"
const HY_BEREAVED := "hyunsu_year5_call_father_passed"
const HY_HELP := "arc_hyunsu_lifeline_call"
const HY_MEET := "hyunsu_reunion_meet"
# One flag, jaehyuk_exploited, can come from either the demand for money
# or the later guarantee. Only the counteroffer distinguishes those paths.
const JH_COUNTER := "arc_jaehyuk_04b_counter"
const JH_MIRROR := "arc_jaehyuk_mirror_decision"
const JH_WITNESS := "callback_jaehyuk_reported_witness"
const JH_RETURN := "callback_jaehyuk_exploited_retaliate"
const JH_PARTNER := "callback_jaehyuk_partnered_reckoning"
const JH_PHOTO := "arc_jaehyuk_photo_in_dark"
const JH_RECOVERY := "arc_jaehyuk_04c_stand_up"
const NO_RECORD := -1
const UNCERTAIN := -2
const OFFER := "arc_opp_jiyeon_bunyang"
const TERMS := "arc_y5_three_in_room_decision_other_actor"
const FILE := "arc_y5_room_consent_receipt_jiyeon"
const APPLY := "arc_y5_name_on_line_jiyeon"
const SETTLEMENT := preload("res://systems/GambleSettlement.gd")
const LAST_TABLE := "gamble_y5_last_table"
const FATHER_ECHO := "callback_gangnam_reason_father_echo"
const FATHER_CALL := "arc_pre_ending_father_call"
const APPLY_RETURN_BACKGROUND := "office"
const CONDITIONS := ["cap", "review", "copies"]

# StoryMode and the ending narration resolve names after joining the
# paragraphs. Do not expand a token inside a saved name a second time.
const DEFERRED_NAME_LINES := [
	"casino_return", "old_casino_result_0", "old_casino_result_1", "gift_paid", "gift_debt",
	"left_first", "together_first", "talkLater", "talkWait", "talkYear", "talkUnknown",
	"dinnerPlace", "nameOnPaper", "callFirst", "beforeCalling",
	"far_coda_y5_far_signed_petition", "far_coda_y5_far_refused_petition",
]


static func line(key: String, fields: Dictionary = {}) -> String:
	var text := str(WORDS.data[key][LocaleManager.language]).format(fields)
	if not text.contains("{name}") or key in DEFERRED_NAME_LINES:
		return text
	# Person notes, the last message and the record are printed directly.
	if LocaleManager.story_vocative_suffix(GameState.player_name) == "야":
		text = text.replace("{name}이었다.", "{name}였다.")
	return LocaleManager.format_story_player_name(text, GameState.player_name)


static func receipt(id: String, week: int) -> Dictionary:
	for i in range(GameState.event_log.size() - 1, -1, -1):
		var entry: Dictionary = GameState.event_log[i]
		if entry.get("event_id") == id and int(entry.get("turn", -1)) == week:
			return entry
	for entry: Dictionary in FLOW.snapshot().get("read_receipts", {}).get(str(week), []):
		if entry.get("event_id") == id:
			return entry
	return {}


static func condition() -> String:
	var index := int(receipt(TERMS, 219).get("choice_index", -1))
	return CONDITIONS[index] if index >= 0 and index < CONDITIONS.size() else ""


static func filed_condition() -> String:
	var filed := receipt(FILE, 220)
	if filed.has("filed_condition"):
		return str(filed.filed_condition)
	# An older save filed the common packet. Its signed condition still
	# governs what can be done at the counter.
	return condition() if int(filed.get("choice_index", -1)) == 0 else ""


# September reuses the old event IDs, but not all of the original answers.
# Use the signed receipt rather than the partner at the time of the callback.
static func paths_paper(paper: Dictionary) -> String:
	var m: Variant = paper.get("three_paths")
	if not m is Dictionary or m.get("part") != "desk" or paper.get("turn") != 177: return ""
	var partner: Variant = m.get("partner")
	var ix: Variant = paper.get("choice_index")
	if partner not in ["","daeun","jiyeon"] or not m.get("original") is bool: return ""
	if typeof(ix) not in [TYPE_INT,TYPE_FLOAT] or ix < 0 or ix > 4 or ix != int(ix): return ""
	if ix == 2: return "declined"
	if ix >= 3:
		if partner == "jiyeon": return "asked"
		return "signed" if partner == "daeun" and ix == 3 else ""
	if not m.original: return "requested" if ix == 0 else "filed"
	if partner == "": return "filed" if ix == 1 else ""
	return "filed" if ix == 0 else "review"


static func earlier_paper() -> String:
	const FOUR := preload("res://systems/YearFourChoices.gd")
	for id in [FOUR.SEOUL, FOUR.SEOUL_GAP]:
		var paper := receipt(id, 177)
		if paper.is_empty(): continue
		if paper.has("three_paths"): return line("old_counter") if paths_paper(paper) == "filed" else ""
		var terms: Variant = paper.get("contract_terms")
		if not terms is Dictionary: return ""
		var index: int = FOUR.contract_index(id, int(paper.get("choice_index", -1)))
		if index == 1 and terms.get("stage") == "filed" and terms.get("owner") == "self" \
				and terms.get("principal") == FOUR.COUNTER_PRINCIPAL and terms.get("loss_cap") == FOUR.LOSS_CAP:
			return line("old_counter")
		if index == 0 and terms.get("stage") == "quote" and terms.get("condition") == "direct":
			return line("old_annex")
		return ""
	for id in ["arc_y4_borrowed_name_self", "arc_y4_borrowed_name_document_gap"]:
		var paper := receipt(id, 177)
		if paper.has("three_paths"): return line("old_counter") if paths_paper(paper) == "filed" else ""
		if int(paper.get("choice_index", -1)) == 1:
			return line("old_counter")
		if paper.get("contract_terms", {}).get("condition") == "direct":
			return line("old_annex")
	return ""


static func wedding_quote(choice: Dictionary) -> Dictionary:
	var cost := -int(choice.effects.money)
	var gap := maxi(0, cost - int(GameState.money))
	var product := ""
	if gap > 0:
		for kind in ["bank", "second"]:
			var ceiling := GameState.get_loan_limit(kind)
			if kind == "bank":
				ceiling = minf(ceiling, GameState._solo_bank_limit(GameState.get_credit_grade()))
			if gap + int(GameState.loans.get(kind, 0)) <= ceiling:
				product = kind
				break
	return {"cost": cost, "gap": gap, "product": product}


static func money(amount: int) -> String:
	return LocaleManager.format_whole_won(amount)


static func quoted_choice(event: Dictionary, idx: int, original: String) -> String:
	var id := str(event.get("id", ""))
	if id == FATHER_ECHO and idx == 0:
		return line("dad_write" if EventManager.father_death_is_monotonic() else "dad_tell")
	if id == WEDDING and event.has("last_coin"):
		# The guest-list prompt shares the date, but has no price. The
		# later spoken answers keep their words and use the budget row.
		return original
	if id == WEDDING and idx == 0:
		var quote := wedding_quote(event.choices[idx])
		if quote.gap == 0:
			return line("cash_gift", {"cost": money(quote.cost)})
		return line("fund_gift", {"cost": money(quote.cost), "gap": money(quote.gap), "bank": line("lender_" + str(quote.product))})
	if id == OFFER and idx == 0:
		var opp: Dictionary = event.choices[idx].opportunity
		var stake := GameState.opportunity_stake(opp)
		return line("offer", {"stake": money(int(stake)), "loss": money(int(GameState.settle_cash(stake * float(opp.loss_ratio))))})
	if (id == FILE and idx == 0) or (id == APPLY and idx == 1):
		var term := filed_condition() if id == APPLY else condition()
		if term != "":
			return line(("file_" if id == FILE else "apply_") + term)
	return original


static func description(id: String, original: String) -> String:
	const AFTER := preload("res://systems/AfterChoice.gd")
	if id in [AFTER.LATE.NIGHT, AFTER.LATE.CROSSING] or id in AFTER.LATE.FINAL_LETTERS:
		return AFTER.LATE.opening(id,original,GameState.flags.get(AFTER.BOOK,{}))
	var spec: Dictionary = GameState.CAREER_CONTRACT.STORY.data
	if id in [spec.offer, spec.execution, AFTER.FIFTH.YEAR.PETITION]:
		return AFTER.FIFTH.description(id, original, GameState.flags.get(AFTER.BOOK, {}))
	if id==VISITS.RETURN:
		var memory := preload("res://systems/MonthVisits.gd").memory()
		if memory!="": return original+"\n\n"+memory
	if id == FATHER_ECHO:
		if GameState.get_total_asset_value() >= GameState.GANGNAM_TARGET:
			return line("dad_goal_met")
		return line("dad_goal_past" if GameState.peak_asset >= GameState.GANGNAM_TARGET else "dad_goal_open")
	if id == "recovery_one_month_clean" and SETTLEMENT.ran(GameState.flags):
		return line("run_clean")
	if id == LAST_TABLE and SETTLEMENT.casino_rounds(GameState.flags) >= 2:
		original = line("casino_return")
	var echo := SETTLEMENT.opening(GameState.flags, id)
	if not echo.is_empty():
		return echo + "\n\n" + original
	if id == WEDDING:
		var event: Dictionary = DataRegistry.find_event(id)
		var quote := wedding_quote(event.choices[0])
		if quote.gap > 0 and quote.product == "":
			return original + "\n\n" + line("unfunded", {"cost": money(quote.cost), "gap": money(quote.gap)})
	if id != FILE and id != APPLY:
		return original
	var term := filed_condition() if id == APPLY else condition()
	if term == "":
		return original
	var text := line(("desk_" if id == FILE else "window_") + term)
	if id == APPLY and not receipt(FILE, 220).has("filed_condition"):
		text = line("old_window_" + term)
	var old := earlier_paper() if id == FILE else ""
	return text if old.is_empty() else text + "\n\n" + old


static func result(id: String, idx: int, original: String) -> String:
	const LATE := preload("res://systems/LateChoices.gd")
	if id == LATE.NIGHT and idx in [0,1,2]:
		return LATE.line("nightAnswer" + str(idx))
	if id == "recovery_relapse_test" and idx == 1:
		return line("run_slip" if SETTLEMENT.ran(GameState.flags) else "pen_slip")
	if id == "recovery_one_month_clean" and SETTLEMENT.ran(GameState.flags):
		return line("run_result")
	if id == FATHER_ECHO and idx == 0:
		return line("dad_notebook" if EventManager.father_death_is_monotonic() else "dad_phone")
	if idx == 0 and id in [WEDDING, OFFER]:
		var paid: Dictionary = receipt(id, GameState.turn).get("year_five_payment", {})
		if not paid.is_empty():
			return payment_text(id, original, paid)
	if (id == FILE and idx == 0) or (id == APPLY and idx == 1):
		var term := filed_condition() if id == APPLY else condition()
		if term != "":
			return line(("filed_" if id == FILE else "applied_") + term)
	return original


static func payment_text(id: String, original: String, paid: Dictionary) -> String:
	if id == WEDDING:
		var fields := {"cost": money(paid.cost), "cash": money(paid.cash)}
		if int(paid.gap) > 0:
			fields["gap"] = money(paid.gap)
			fields["bank"] = line("lender_" + str(paid.product))
			return line("gift_debt", fields) + wedding_aftermath(original)
		return line("gift_paid", fields) + wedding_aftermath(original)
	return line("gain" if paid.delta >= 0 else "loss", {"delta": money(absi(int(paid.delta))), "cash": money(paid.cash)}) + "\n\n" + original


static func wedding_aftermath(original: String) -> String:
	var pages := original.split("\n\n", false)
	return "\n\n" + "\n\n".join(pages.slice(1)) if pages.size() > 1 else ""


static func jiyeon_status() -> String:
	return VISITS.jiyeon_status()


# JSON returns a float for a saved choice. Array membership distinguishes
# 1.0 from 1, while int() alone would turn a damaged 1.5 into an apology.
static func _choice_index(row: Dictionary, field := "choice_index") -> int:
	var raw: Variant = row.get(field)
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(raw): return -1
	if raw < 0 or raw > 2 or raw != int(raw): return -1
	return int(raw)


# Both the ending scene and the receipt card read the same validated message.
static func _jiyeon_message(personal: Dictionary) -> int:
	const FINALE := preload("res://systems/Chapter5FinaleRoute.gd")
	var index := _choice_index(personal)
	if index < 0 or not GameState.flags.get("arc_final_week_seen", false): return -1
	if GameState.chapter5_finale_is_owned_event(FINALE.JIYEON_OUTBOUND) \
			and not GameState.chapter5_finale_receipt_matches(FINALE.JIYEON_OUTBOUND, index, 240): return -1
	return index


static func final_message() -> String:
	const FINALE := preload("res://systems/Chapter5FinaleRoute.gd")
	var personal := receipt(FINALE.JIYEON_OUTBOUND, 240)
	if not personal.is_empty():
		var index := _jiyeon_message(personal)
		return line(["jiyeon_meal", "sorry", "eight"][index]) if index >= 0 else ""
	var idx := _choice_index(receipt("arc_final_week", 240))
	return line(["meal", "sorry", "eight"][idx]) if idx >= 0 else ""


# The branch keys are shared by dating and married endings. Older slots
# sometimes have only the wedding choice, first night or the later verdict.
static func dating_ending(ending_id: String) -> bool:
	if ending_id != "jiyeon_man" or jiyeon_status() != "together": return false
	if GameState.uses_jiyeon_shared_home_presentation(): return false
	if VISITS.any_flag(["jiyeon_kept_by_diminishing", "jiyeon_stayed_as_selves"]): return false
	for id in [WEDDING, VISITS.VERDICT]:
		var row := VISITS.fact(id)
		var week: Variant = row.get("last_week")
		if typeof(week) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(week) \
				or week < 1 or week > GameState.turn or week != int(week): continue
		var choice := _choice_index(row, "choice")
		if choice in ([0, 1] if id == WEDDING else [0, 2]): return false
	return true


static func _dated_choice(id: String, earliest: int) -> int:
	var fact := VISITS.fact(id)
	if fact.is_empty() or (fact.get("last_week") == null and fact.get("choice") == null): return NO_RECORD
	var week: Variant = fact.get("last_week")
	if typeof(week) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(week) \
			or week != int(week) or week < earliest or week > mini(GameState.turn, 240):
		return UNCERTAIN
	var choice := _choice_index(fact, "choice")
	if choice < 0: return UNCERTAIN
	var entry := receipt(id, int(week))
	if not entry.is_empty() and _choice_index(entry) != choice: return UNCERTAIN
	return choice


# The verdict comes after the wedding. A wedding photo alone says nothing
# about how the couple answered that later question.
static func married_afterword() -> String:
	if jiyeon_status() != "together": return ""
	var verdict := _dated_choice(VISITS.VERDICT, 228)
	var changed: bool = is_same(GameState.flags.get("jiyeon_kept_by_diminishing"), true)
	var showed_text: bool = is_same(GameState.flags.get("jiyeon_stayed_as_selves"), true)
	if verdict == 1: return ""
	# Old slots may only have a single outcome flag. Conflicting or
	# malformed evidence cannot establish which promise the couple made.
	if verdict == UNCERTAIN or (changed and showed_text) \
			or (changed and verdict == 2) or (showed_text and verdict == 0):
		return line("notebookEdge")
	if verdict == NO_RECORD and GameState.turn >= 228:
		if changed: verdict = 0
		if showed_text: verdict = 2
	if verdict == 0: return line("fatherOffice")
	if verdict == 2: return line("firstTextTogether")
	if GameState.flags.get("arc_jiyeon_verdict_seen", false): return line("notebookEdge")
	match _dated_choice(WEDDING, 205):
		0: return line("groomGuests")
		1: return line("guestList")
	return line("notebookEdge") if GameState.uses_jiyeon_shared_home_presentation() else ""


# The earlier conversation also exists on Daeun's route. Only the year-five
# catch-up scene belongs exclusively to Jiyeon. In year four require the
# actual speech marker, never the identity of the partner at the end.
static func jiyeon_talk() -> String:
	const TALK := "arc_y4_marriage_talk"
	if not GameState.flags.get("arc_y4_marriage_talk_seen", false): return ""
	var row := VISITS.fact(TALK)
	var week: Variant = row.get("last_week")
	if typeof(week) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(week) \
			or week < 175 or week > mini(GameState.turn, 240) or week != int(week): return ""
	var choice := _choice_index(row, "choice")
	if choice not in [0, 1]: return ""
	var read := receipt(TALK, int(week))
	if not read.is_empty() and _choice_index(read) != choice: return ""
	var spoke_plainly: bool = is_same(read.get("jiyeon_plain_speech"), true)
	if week < 193 and not spoke_plainly: return ""
	if choice == 1: return "talkWait"
	# Only the spoken variant explicitly proposed moving in.
	return "talkLater" if spoke_plainly else "talkYear"


static func dating_finale() -> String:
	const FINALE := preload("res://systems/Chapter5FinaleRoute.gd")
	var talk := jiyeon_talk()
	var sent := _jiyeon_message(receipt(FINALE.JIYEON_OUTBOUND, 240)) if GameState.turn >= 240 else -1
	var opening := talk if not talk.is_empty() else "talkUnknown"
	var closing: String = ["dinnerPlace", "nameOnPaper", "callFirst"][sent] if sent >= 0 else "beforeCalling"
	return line(opening) + "\n\n" + line(closing)


# The notebook covers the hearing. Here the same answer can mean something
# different depending on what actually happened two years earlier.
static func petition_afterword() -> String:
	const FILM := preload("res://systems/YearFiveFilm.gd")
	const EIGHT := preload("res://systems/EightHomes.gd")
	if EIGHT.started(): return LocaleManager.saved_story_line(EIGHT.memory(false))
	if GameState.turn < FILM.PETITION_WEEKS[0] or GameState.flags.get("sangchul_reported", false):
		return ""
	var reply := _dated_choice(FILM.PETITION, FILM.PETITION_WEEKS[0])
	var marked := _single_marker(FILM.PETITION_FLAGS)
	if reply == NO_RECORD:
		# Older saves may only have the same marker the notebook reads.
		if marked < 0: return ""
		reply = marked
	else:
		if VISITS.when(FILM.PETITION) not in FILM.PETITION_WEEKS: return ""
		if reply == UNCERTAIN or (marked != NO_RECORD and marked != reply):
			return line("petitionCafe")
	var past := _petition_memory()
	return line(past + ["Signed", "Declined", "Waited"][reply])


static func _single_marker(keys: Array) -> int:
	var found := NO_RECORD
	for i in keys.size():
		var value: Variant = GameState.flags.get(keys[i], false)
		if is_same(value, false): continue
		if not is_same(value, true) or found != NO_RECORD: return UNCERTAIN
		found = i
	return found


static func _petition_memory() -> String:
	const FILM := preload("res://systems/YearFiveFilm.gd")
	const Y3 := preload("res://systems/YearThreeFilm.gd")
	const IMAGES := {
		Y3.COST_REPAID: "deposit", Y3.COST_FORGIVEN: "coffee",
		Y3.COST_LEVERAGED: "badge", Y3.COST_BURIED: "seat", Y3.COST_DISTANCED: "mail",
	}
	var memory := "petition"
	var marked := _single_marker(FILM.PETITION_SOURCES)
	# An old relationship flag by itself doesn't put Minjun at the bank,
	# in the priority line, or in seat B-17.
	for i in FILM.PETITION_COSTS.size():
		var id: String = FILM.PETITION_COSTS[i]
		var choice := _dated_choice(id, Y3.COST_WEEKS[0])
		if choice == NO_RECORD: continue
		if memory != "petition" or choice != 0 or VISITS.when(id) not in Y3.COST_WEEKS \
				or (marked != NO_RECORD and marked != i):
			return "petition"
		memory = IMAGES[id]
	return memory


# The bereavement belongs to the call, even if Father died later on another
# route. A later attempt to ask for help can supersede either video call.
static func hyunsu_afterword() -> String:
	var video := _friend_answer(HY_VIDEO, 200)
	var bereaved := _friend_answer(HY_BEREAVED, 200)
	var help := _friend_answer(HY_HELP, 145)
	var met := _friend_answer(HY_MEET, 73)
	var call_id := HY_BEREAVED if bereaved in [0, 1] else HY_VIDEO
	var reply := bereaved if call_id == HY_BEREAVED else video
	# These versions are mutually exclusive. Never guess which one was seen.
	if video in [0, 1] and bereaved in [0, 1]: reply = UNCERTAIN
	var week := _friend_week(call_id) if reply in [0, 1] else 0
	if help in [0, 1] and _friend_week(HY_HELP) >= week:
		if help == 1: return line("hyNoCall")
		var promised := met == 1 and _friend_week(HY_MEET) < _friend_week(HY_HELP)
		return line("hyKeptCall" if promised else "hyHelp")
	if reply in [0, 1]:
		if call_id == HY_BEREAVED:
			return line("hyBereaved" if reply == 0 else "hyBereavedSoon")
		if reply == 1: return line("hySoon")
		# Recall the exchange itself, not just the choice to start it.
		if _friend_answer("hyunsu_reunion_memory", 73) == 0 and _friend_week("hyunsu_reunion_memory") < week:
			return line("hyDoor")
		if _friend_answer("hyunsu_reunion_photo", 73) == 0 and _friend_week("hyunsu_reunion_photo") < week:
			return line("hyPhoto")
		var kitchen := _friend_answer("arc_hyunsu_night_talk", 1) >= 0 and _friend_week("arc_hyunsu_night_talk") < week
		return line("hyKitchen" if kitchen else "hyThanks")
	if help == NO_RECORD and is_same(GameState.flags.get("called_hyunsu_for_help"), true):
		return line("hyHelp")
	# Passing the exam, receiving a posting, and taking a private job are
	# different events. Friendship alone proves none of them.
	var news := _friend_answer("hyunsu_pass_news", 80)
	if news in [0, 1]: return line("hySoup" if news == 0 else "hyBoxes")
	if met in [0, 1]: return line("hyCard")
	if _friend_answer("hyunsu_reunion_later", 73) in [0, 1]: return line("hyFirstJob")
	var exam := _friend_answer("hyunsu_result_pass", 25)
	if exam == 0 or (exam == NO_RECORD and is_same(GameState.flags.get("hyunsu_passed"), true)):
		return line("hyExam")
	if met == NO_RECORD and is_same(GameState.flags.get("hyunsu_reconnected"), true): return line("hyCard")
	return ""


# Only called after validating the answer. The rolling log can have lost both
# conversations. Their order must then come from the same weekly receipts.
static func _friend_week(id: String) -> int:
	var week := VISITS.when(id)
	if week > 0: return week
	const FILM := preload("res://systems/YearOneFilm.gd")
	return int(FILM.choice_receipt(id).get("turn", 0))


static func _friend_answer(id: String, earliest: int, markers: Array = []) -> int:
	const FILM := preload("res://systems/YearOneFilm.gd")
	var answer := _dated_choice(id, earliest)
	# Some saves retain only the read receipt. Never let an older receipt
	# override a damaged choice or a different answer in the story history.
	var row := FILM.choice_receipt(id)
	if not row.is_empty():
		var week: Variant = row.get("turn")
		var recorded := _choice_index(row)
		if typeof(week) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(week) \
				or week != int(week) or week < earliest or week > mini(GameState.turn, 240) or recorded < 0:
			return UNCERTAIN
		if answer != NO_RECORD and (answer != recorded or VISITS.when(id) != int(week)):
			return UNCERTAIN
		answer = recorded
	if markers.is_empty() or answer == UNCERTAIN: return answer
	var marked := _single_marker(markers)
	if marked == NO_RECORD: return answer
	if GameState.turn < earliest or (answer != NO_RECORD and marked != answer): return UNCERTAIN
	return marked


static func _jaehyuk_loss() -> String:
	const AFTER := preload("res://systems/AfterChoice.gd")
	var photo := _friend_answer(JH_PHOTO, 116, ["jaehyuk_night_was_real", "deleted_jaehyuk_photo"])
	var recovery := _friend_answer(JH_RECOVERY, 124)
	const NIGHT := preload("res://systems/BarracksReunion.gd")
	if NIGHT.recorded() and photo == 0:
		if recovery in [0, 1]:
			return NIGHT.line("jhPhotoNote" if recovery == 0 else "jhPhotoAlarm")
		return NIGHT.line("jhKept")
	if NIGHT.recorded() and photo == 1 and recovery not in [0, 1]:
		return NIGHT.line("jhDeleted")
	if recovery in [0, 1]:
		if photo == 0: return line("jhPhotoNote" if recovery == 0 else "jhPhotoAlarm")
		return AFTER.text("memory_note" if recovery == 0 else "memory_alarm")
	if photo == 0:
		return AFTER.text("memory_photo") if _friend_answer("arc_jaehyuk_aftermath", 116) >= 0 else line("jhKept")
	return line("jhDeleted" if photo == 1 else "jhLoss")


static func jaehyuk_afterword(stage: String) -> String:
	const STAGES := ["reported", "blackmailed", "partner_in_crime"]
	if stage == "betrayed": return _jaehyuk_loss()
	if stage not in STAGES: return ""
	var counter := _friend_answer(JH_COUNTER, 114)
	if counter != NO_RECORD and counter != STAGES.find(stage): return line("jhTable")
	var week := maxi(114, _friend_week(JH_COUNTER))
	if stage == "partner_in_crime":
		var share := _friend_answer(JH_PARTNER, week + 14)
		if share in [0, 1]: return line("jhRecording" if share == 0 else "jhShort")
		return line("jhPartner")
	var guarantee := _friend_answer(JH_MIRROR, week, [
		"refused_jaehyuk_guarantee", "vouched_jaehyuk_guarantee", "blocked_jaehyuk_guarantee"])
	if stage == "reported":
		var witness := _friend_answer(JH_WITNESS, week, ["jaehyuk_testified"])
		if witness in [0, 1]: return line("jhCourt" if witness == 0 else "jhStatement")
		if guarantee == 0: return line("jhReportNo")
		if guarantee == 1: return line("jhReportSigned")
		if guarantee == 2: return line("jhReportUnread")
		return line("jhReport")
	var refund := _friend_answer(JH_RETURN, week + 12, ["jaehyuk_standoff_won"])
	if refund == 0: return line("jhTransfer")
	if refund != 1: return line("jhDemand")
	# The request may arrive in year five, long after the phone call.
	if guarantee not in [0, 1, 2]: return line("jhSettled")
	var asked := _friend_week(JH_MIRROR)
	if asked >= week and asked < _friend_week(JH_RETURN):
		return line(["jhSettledNo", "jhSettledSigned", "jhSettledUnread"][guarantee])
	return line("jhSettled")
