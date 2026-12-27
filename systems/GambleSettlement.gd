extends RefCounted
## ORDER-840 G4 — the gambling branch's fifth year (full run only).
##
## Reads what the run actually did at the tables (FullStoryFlow activity
## receipts for the racetrack, the hold'em club and Jeongseon) and what the
## story wrote (the year-5 settlement choices, the hold'em regulars).
## - gamble_net(): lifetime net across closed gambling sessions, whole won.
##   The settlement beats read it ("gamble_net_min"/"gamble_net_max").
## - is_gamble_run(): actual wagers and at least as many settled visits as
##   trading sessions. The ruin ending (crypto_ghost) is then shown
##   with its gambling title and text; the ending id never changes.
## - aftermath(): the year-5 lines the ending's aftermath page reads.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const GAMBLE_ACTIVITIES := ["racetrack", "holdem", "jeongseon_casino"]
# Story receipts belong to the calendar (one per scheduled week). Free visits
# can repeat in the same week, so their counters live outside that contract.
const FREE_VISITS := "free_gamble_visits"
const FREE_VENUES := {"race": "racetrack", "holdem": "holdem", "casino": "jeongseon_casino"}

## Year-5 decisions (content/events/gamble_settlement_events.json).
const STOPPED_AHEAD_FLAG := "gamble_stopped_ahead"
const KEPT_GOING_FLAG := "gamble_kept_going"
const LAST_TABLE_SAT_FLAG := "gamble_last_table_sat"
const LAST_TABLE_LEFT_FLAG := "gamble_last_table_left"
const LEDGER_FACED_FLAG := "gamble_ledger_faced"
const LEDGER_BURIED_FLAG := "gamble_ledger_buried"
## Year-3 decision: the Gangnam high-stakes room (stake ladder reads it).
const HIGH_ROOM_ACCEPTED_FLAG := "gamble_high_room_accepted"
const HIGH_ROOM_DECLINED_FLAG := "gamble_high_room_declined"
## Hold'em regulars' facts as plain flags so a beat can require them.
const YOON_LENT_FLAG := "holdem_yoon_lent"
const HAN_QUIT_FLAG := "holdem_han_quit"


static func _receipts(flags: Dictionary) -> Array:
	var state: Variant = flags.get(FLOW.STATE_KEY, {})
	if not state is Dictionary:
		return []
	var receipts: Variant = (state as Dictionary).get("activity_receipts", {})
	return (receipts as Dictionary).values() if receipts is Dictionary else []


const LAST_TABLE := "gamble_y5_last_table"

static func casino_rounds(flags: Dictionary) -> int:
	var total := int(flags.get("free_casino_rounds", 0))
	for raw in _receipts(flags):
		if raw is Dictionary and raw.get("activity_id") == "jeongseon_casino" and raw.get("status") == "closed":
			total += int(raw.get("rounds", 0))
	return total


static func last_table_available(flags: Dictionary) -> bool:
	if flags.get(STOPPED_AHEAD_FLAG, false) or flags.get("in_recovery_started", false):
		return false
	return flags.get("casino_club_introduced", false) or flags.get("jeongseon_first_visit", false) \
		or flags.has("jeongseon_session_win") or flags.has("jeongseon_session_loss") \
		or flags.get(KEPT_GOING_FLAG, false) or casino_rounds(flags) > 0


static func _free_week(flags: Dictionary, week: int) -> Dictionary:
	return flags.get(FREE_VISITS, {}).get("weeks", {}).get(str(week), {})


static func free_visit_number(flags: Dictionary, week: int, venue: String) -> int:
	var row: Dictionary = _free_week(flags, week).get(FREE_VENUES.get(venue, ""), {})
	return int(row.get("closed", 0)) + 1


static func _previous_free_cash(flags: Dictionary) -> int:
	# Old saves have classified weekly cash but no hand counts or venue for it.
	var total := 0
	for week in flags.get("free_activity_cash", {}).values():
		total += int(week.get("gambling", 0))
	return total


static func close_free_visit(flags: Dictionary, week: int, venue: String, number: int, rounds: int, net: int, recent_choices: Array = []) -> bool:
	if week < 1 or rounds < 0 or not FREE_VENUES.has(venue) or number != free_visit_number(flags, week, venue):
		return false
	var ledger: Dictionary = flags.get(FREE_VISITS, {})
	if ledger.is_empty():
		ledger = {"previous_cash": _previous_free_cash(flags), "weeks": {}}
		flags[FREE_VISITS] = ledger
	var weeks: Dictionary = ledger.weeks
	var venues: Dictionary = weeks.get(str(week), {})
	var activity: String = FREE_VENUES[venue]
	var row: Dictionary = venues.get(activity, {"closed": 0, "played": 0, "rounds": 0, "net": 0})
	if activity == "racetrack":
		row["last_rounds"] = rounds
		row["last_net"] = net
		var after_decline := false
		var flow: Dictionary = flags.get(FLOW.STATE_KEY, {})
		var scheduled: Dictionary = flow.get("activity_receipts", {}).get(str(week), {})
		row["after_scheduled"] = scheduled.get("activity_id") == "racetrack" and scheduled.get("status") in ["closed", "cancelled"]
		for read: Dictionary in recent_choices + flow.get("read_receipts", {}).get(str(week), []):
			if int(read.get("turn", week)) != week:
				continue
			if read.get("event_id") in preload("res://systems/BranchHabit.gd").RACE_EVENTS and int(read.get("choice_index", -1)) == 1:
				after_decline = true
		row["after_decline"] = int(after_decline)
	row.closed = number
	if rounds > 0:
		preload("res://systems/CasinoRisk.gd").played(flags, week)
		row.played = int(row.played) + 1
		row.rounds = int(row.rounds) + rounds
		row.net = int(row.net) + net
	venues[activity] = row
	weeks[str(week)] = venues
	return true


static func gamble_net(flags: Dictionary) -> int:
	var free: Dictionary = flags.get(FREE_VISITS, {})
	var total := _previous_free_cash(flags) if free.is_empty() else int(free.previous_cash)
	for venues in free.get("weeks", {}).values():
		for row in venues.values():
			total += int(row.net)
	for raw in _receipts(flags):
		var r: Dictionary = raw if raw is Dictionary else {}
		if GAMBLE_ACTIVITIES.has(str(r.get("activity_id", ""))) and str(r.get("status", "")) == "closed":
			total += int(r.get("net", 0))
	return total


static func sessions(flags: Dictionary, activities: Array) -> int:
	var n := 0
	for venues in flags.get(FREE_VISITS, {}).get("weeks", {}).values():
		for activity in activities:
			n += int(venues.get(activity, {}).get("played", 0))
	for raw in _receipts(flags):
		var r: Dictionary = raw if raw is Dictionary else {}
		if activities.has(str(r.get("activity_id", ""))) and str(r.get("status", "")) == "closed":
			n += 1
	return n


# Only settled wagers count. A second venue breaks a track-only history
# even at net zero. Opening a lobby or playing a practice hand does not.
static func race_only(flags: Dictionary) -> bool:
	var free: Dictionary = flags.get(FREE_VISITS, {})
	if int(flags.get("free_casino_rounds", 0)) > 0 or int(free.get("previous_cash", 0)) != 0:
		return false  # Older unclassified cash cannot prove a track-only run.
	if free.is_empty() and _previous_free_cash(flags) != 0:
		return false
	var raced := false
	for venues: Dictionary in free.get("weeks", {}).values():
		for activity in GAMBLE_ACTIVITIES:
			if int(venues.get(activity, {}).get("played", 0)) <= 0:
				continue
			if activity != "racetrack":
				return false
			raced = true
	for row in _receipts(flags):
		if not row is Dictionary or row.get("status") != "closed" or row.get("activity_id") not in GAMBLE_ACTIVITIES:
			continue
		if int(row.get("rounds", 0)) <= 0:
			continue
		if row.activity_id != "racetrack":
			return false
		raced = true
	return raced


static func is_gamble_run(flags: Dictionary) -> bool:
	var played := sessions(flags, GAMBLE_ACTIVITIES)
	# Visiting a venue or exchanging chips opens its doors without placing a bet.
	# Some older saves have casino hand counts but no per-visit ledger.
	if played == 0 and int(flags.get("free_casino_rounds", 0)) <= 0:
		return false
	return played >= sessions(flags, ["trading_floor"])


static func _tr(ko: String, en: String) -> String:
	return LocaleManager.ui(ko, en)


const WORDS := preload("res://locale/year_five_choices.json")
const RISK := preload("res://systems/CasinoRisk.gd")
const ENVELOPE := "gamble_y5_stop_ahead"
const PAPER := "gamble_y5_empty_hands"


# Read the original choice even after the 100-event history window rolls off.
static func decision(flags: Dictionary, id: String) -> Dictionary:
	var reads: Dictionary = flags.get(FLOW.STATE_KEY, {}).get("read_receipts", {})
	for week in reads:
		for row: Dictionary in reads[week]:
			if row.get("event_id") == id and int(row.get("choice_index", -1)) >= 0:
				return {"week": int(week), "pick": int(row.choice_index)}
	return {}


static func ran(flags: Dictionary) -> bool:
	return decision(flags, "recovery_first_week").get("pick", -1) == 1


static func _word(key: String) -> String:
	return WORDS.data[key][LocaleManager.language]


# A positive round count counts even on a push. Opening a table or buying
# information alone cannot rewrite a promise. Free time follows story choices.
static func returned_since(flags: Dictionary, week: int) -> bool:
	if week < 1:
		return false
	var weeks: Dictionary = flags.get(FREE_VISITS, {}).get("weeks", {})
	for key in weeks:
		if int(key) >= week:
			for row: Dictionary in weeks[key].values():
				if int(row.get("rounds", 0)) > 0:
					return true
	for row in _receipts(flags):
		if row is Dictionary and int(row.get("turn", 0)) > week and row.get("activity_id") in GAMBLE_ACTIVITIES \
				and row.get("status") == "closed" and int(row.get("rounds", 0)) > 0:
			return true
	return false


static func _promise(flags: Dictionary) -> Dictionary:
	var door := decision(flags, LAST_TABLE)
	var bank := decision(flags, ENVELOPE)
	if int(bank.get("week", 0)) > int(door.get("week", 0)):
		if bank.pick == 0:
			return {"key": "saved", "week": bank.week}
	elif door.get("pick") == 1:
		return {"key": "bus", "week": door.week}
	return {}


static func support(flags: Dictionary) -> String:
	if flags.get("told_family_addiction", false):
		return _word("call_home")
	if flags.get("sought_help", false):
		return _word("call_group")
	return ""


static func visit_memory(flags: Dictionary) -> String:
	if RISK.recovering(flags):
		return support(flags)
	if flags.get("relapsed", false):
		return ""
	var promise := _promise(flags)
	if promise.is_empty() or returned_since(flags, promise.week):
		return ""
	return _word(promise.key + "_pause")


static func opening(flags: Dictionary, id: String) -> String:
	if id == "recovery_first_week":
		return support(flags)
	if id == "recovery_relapse_test":
		return _word("run_urge" if ran(flags) else "pen_urge")
	if id not in [ENVELOPE, LAST_TABLE, PAPER]:
		return ""
	var lines := PackedStringArray()
	if flags.get(LEDGER_BURIED_FLAG, false) and id != PAPER:
		lines.append(_word("paper_back"))
	elif flags.get(LEDGER_FACED_FLAG, false) and id != PAPER:
		lines.append(_word("ink_back"))
	if flags.get(KEPT_GOING_FLAG, false) and id != ENVELOPE:
		lines.append(_word("left_envelope"))
	if id != LAST_TABLE and flags.get(LAST_TABLE_LEFT_FLAG, false):
		var door := decision(flags, LAST_TABLE)
		lines.append(_word("bus_back" if returned_since(flags, int(door.get("week", 0))) else "door_passed"))
	if id == PAPER and flags.get(STOPPED_AHEAD_FLAG, false) and returned_since(flags, int(decision(flags, ENVELOPE).get("week", 0))):
		lines.append(_word("bank_before_loss"))
	return "\n\n".join(lines)


static func _door_memory(flags: Dictionary) -> String:
	if flags.get("passed_casino_door", false):
		return preload("res://locale/year_five_choices.json").data.door_passed[LocaleManager.language]
	for activity in _receipts(flags):
		if activity is Dictionary and activity.get("source_event_id") == LAST_TABLE and activity.get("status") in ["closed", "cancelled"]:
			var key: String = "door_played" if int(activity.get("rounds", 0)) > 0 else "door_watched"
			return preload("res://locale/year_five_choices.json").data[key][LocaleManager.language]
	return ""


## The aftermath page's year-5 gambling lines, in story order. Empty when the
## run never sat at a table or made none of these choices.
static func aftermath(flags: Dictionary) -> Array:
	var lines: Array = []
	if flags.get("relapsed", false):
		if flags.get("told_family_addiction", false):
			lines.append(_word("family_back"))
		elif flags.get("sought_help", false):
			lines.append(_word("group_back"))
	elif flags.get("beat_addiction", false):
		lines.append(_word("recover_run" if ran(flags) else "recover_pen"))
	var door := _door_memory(flags)
	var promise := _promise(flags)
	if not promise.is_empty() and returned_since(flags, promise.week):
		lines.append(_word(promise.key + "_back"))
	elif bool(flags.get(STOPPED_AHEAD_FLAG, false)):
		lines.append(_tr("그해 겨울에 넣은 봉투는 아직 은행에 있다. 꺼내러 간 적은 없다.",
			"The envelope I deposited that winter is still at the bank. I've never gone back for it."))
	elif not door.is_empty():
		if flags.get(LAST_TABLE_LEFT_FLAG, false) and returned_since(flags, int(decision(flags, LAST_TABLE).get("week", 0))):
			lines.append(_word("bus_back"))
		else:
			lines.append(door)
	elif bool(flags.get(LAST_TABLE_LEFT_FLAG, false)):
		lines.append(_tr("마지막이라고 정한 밤, 칩을 바꾸고 일어섰다. 그 뒤로 그 계단을 다시 내려간 적은 없다.",
			"On the night I called the last, I cashed out and stood up. I haven't gone down those stairs since."))
	elif bool(flags.get(LAST_TABLE_SAT_FLAG, false)):
		lines.append(_tr("마지막이라던 판은 마지막이 아니었다. 새벽 첫차 시간표를 아직도 외운다.",
			"The last table wasn't the last. I still know the first-train timetable by heart."))
	if bool(flags.get(LEDGER_FACED_FLAG, false)):
		lines.append(_tr("출력한 내역은 서랍 맨 아래에 있다. 줄마다 볼펜 자국이 남아 있다.",
			"The printed statements sit at the bottom of a drawer, a pen mark on every line."))
	elif bool(flags.get(LEDGER_BURIED_FLAG, false)):
		lines.append(_tr("버린 영수증의 숫자는 가끔 꿈에 나온다. 깨고 나면 기억나지 않는다.",
			"The numbers on the receipts I threw away come back in dreams. They're gone when I wake."))
	var invitation: Dictionary = flags.get(preload("res://systems/CasinoInvitation.gd").KEY, {})
	var swing := int(flags.get("jeongseon_floor", {}).get("swing", 0))
	if invitation.get("seals", {}).size() == 2:
		lines.append(preload("res://scenes/ui/CasinoSheet.gd").line("vip_complete"))
	elif absi(swing) >= 1000000:
		lines.append(preload("res://scenes/ui/CasinoSheet.gd").line("floor_receipt") % preload("res://scenes/ui/StatusReadout.gd").won(swing, true))
	elif int(invitation.get("played", 0)) > 0:
		lines.append(_word("invite_sweep" if int(invitation.get("best", 0)) == 3 else "invite_keep"))
	if bool(flags.get(YOON_LENT_FLAG, false)):
		lines.append(_tr("수첩 맨 뒤의 300만원은 지우지 않았다. 윤 사장 번호는 여전히 없는 번호다.",
			"I never crossed out the 3 million won on the notebook's last page. Boss Yoon's number is still out of service."))
	if bool(flags.get(HAN_QUIT_FLAG, false)):
		lines.append(_tr("한 선생이 두고 간 종이에는 날짜만 있었다. 그 아래에 날짜를 몇 개 더 적었다.",
			"The page Ms. Han left had only dates. I've added a few more under them."))
	var club := preload("res://systems/HoldemRegulars.gd").echo(flags)
	if not club.is_empty():
		lines.append(club)
	var track := race_memory(flags)
	if not track.is_empty():
		lines.append(track)
	return lines


# This is a recollection of settled tickets, not an additional receipt.
# Old runs without a notebook must never be assigned a horse or a partner.
static func race_memory(flags: Dictionary) -> String:
	const HW := preload("res://systems/HorseWorld.gd")
	const Cash := preload("res://systems/LivingBudget.gd")
	var book: Dictionary = flags.get("horse_world", {}).get("notebook", {})
	var id := str(book.get("favorite", ""))
	var count := int(book.get("counts", {}).get(id, 0))
	var best := int(book.get("best", 0))
	var worst := int(book.get("worst", 0))
	if count < 1 or not id.is_valid_int() or int(id) < 0 or int(id) >= HW.name_entry_pool().size():
		return ""
	if int(book.get("months", 0)) < 3 and maxi(best, -worst) < 1000000 and not book.has("shared"):
		return ""
	var net := int(book.get("net", 0))
	var parts := PackedStringArray()
	parts.append(_race_word("memory") % [HW.display_name({"name_id": int(id)}), count])
	if best >= 1000000 and best >= -worst:
		parts.append(_race_word("turn") % Cash.won(best))
	elif worst <= -1000000:
		parts.append(_race_word("bottom") % Cash.won(-worst))
	parts.append(_race_word("even") if net == 0 else _race_word("ahead" if net > 0 else "behind") % Cash.won(absi(net)))
	var last := str(book.get("last_text", ""))
	if last in ["daeun", "jiyeon"]:
		parts.append(_race_word("echo_" + last))
	elif int(book.get("guide", [0, 0, 0])[2]) >= 5:
		parts.append(_race_word("echo_guide"))
	return " ".join(parts)


static func _race_word(key: String) -> String:
	var row: Dictionary = preload("res://locale/casino_visit.json").data["book_" + key]
	return LocaleManager.saved_story_line(str(row.get(LocaleManager.language, row.en)))


## The ruin ending (crypto_ghost) as a gambling run sees it. Same id, grade,
## route. The ending screen also selects the matching illustration.
static func ruin_text() -> Dictionary:
	return {
		"title": _tr("다음 판", "The Next Hand"),
		"subtitle": _tr("판이 하루가 되고, 하루가 판돈이 됐다. 결국 전부를 걸었다.",
			"The tables became his days, and his days became the stake. In the end he bet everything."),
		"description": _tr("다음 판에서 눈을 뗄 수 없게 됐다.\n\n밥상 앞에서도 손이 먼저 움직였다. 숟가락을 든 채로 오늘 밤 걸 돈을 가늠했다. 한 번만 더, 그러고 나면. 그 생각을 되풀이하는 사이 국은 식고 밥알은 굳어 갔다.\n\n잠자리에 누우면 천장에 초록 펠트가 깔렸다. 눈을 감아도 카드 넘어가는 소리와 출발 신호가 들렸다. 어느 순간부터 테이블이 집이 되고, 집은 다음 판을 기다리는 곳이 됐다.\n\n강남 아파트를 사려던 남자가, 첫차 시간과 출전표로 하루를 채우고 있었다.\n\n판은 끝나지 않았다. {name}이 자리에서 일어나지 않았기 때문이다.",
			"He could no longer take his eyes off the next hand.\n\nEven at the dinner table his hands moved first. Spoon raised, he weighed what he would put down tonight. Just once more, and then. While the thought went round, the soup went cold and the rice hardened.\n\nWhen he lay down, green felt spread across the ceiling. With his eyes shut he still heard cards turning and the starting bell. At some point the table became home, and home became the place where he waited for the next hand.\n\nThe man who meant to buy a Gangnam apartment filled his days with first-train times and race cards.\n\nThe game never ended, because {name} never got up from his seat."),
	}



# ── Addiction pace (ORDER-840 G5, user decision 2026-11-29) ───────
## Full run only. Called when a week closes: the week's addiction rise (all
## sources) is scaled by the year, and a week without a gambling session
## lowers it every few such weeks. Returns the addiction to keep.
const PACE_FLAG := "gamble_addiction_pace"
const STAKE_LEDGER_PATH := "res://content/meta/gamble_stake_ledger.json"
static var _pace_cache: Dictionary = {}


static func pace() -> Dictionary:
	if _pace_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STAKE_LEDGER_PATH))
		_pace_cache = (parsed as Dictionary).get("addiction_pace", {}) if parsed is Dictionary else {}
	return _pace_cache


static func gambled_in_week(flags: Dictionary, week: int) -> bool:
	for row in _free_week(flags, week).values():
		if int(row.get("rounds", 0)) > 0:
			return true
	for raw in _receipts(flags):
		var r: Dictionary = raw if raw is Dictionary else {}
		if int(r.get("turn", -1)) == week and GAMBLE_ACTIVITIES.has(str(r.get("activity_id", ""))) \
				and str(r.get("status", "")) == "closed":
			return true
	return false


static func weekly_pace(flags: Dictionary, closed_week: int, addiction_now: int) -> int:
	var raw: Variant = flags.get(PACE_FLAG, null)
	if not raw is Dictionary:
		flags[PACE_FLAG] = {"start": addiction_now, "quiet": 0}
		return addiction_now
	var st: Dictionary = raw
	var start := int(st.get("start", addiction_now))
	var delta := addiction_now - start
	if delta > 0:
		var factors: Array = pace().get("bet_factor_by_year", [1.0])
		var year := clampi(floori(float(maxi(closed_week, 1) - 1) / 48.0), 0, factors.size() - 1)
		delta = ceili(float(delta) * float(factors[year]))
	var quiet := int(st.get("quiet", 0))
	if gambled_in_week(flags, closed_week):
		quiet = 0
	else:
		quiet += 1
		if quiet >= maxi(1, int(pace().get("decay_every_weeks", 2))):
			quiet = 0
			delta -= 1
	var kept := clampi(start + delta, 0, 100)
	st["start"] = kept
	st["quiet"] = quiet
	flags[PACE_FLAG] = st
	return kept
