extends RefCounted
## ORDER-840 G4 — the gambling branch's fifth year (full run only).
##
## Reads what the run actually did at the tables (FullStoryFlow activity
## receipts for the racetrack, the hold'em club and Jeongseon) and what the
## story wrote (the year-5 settlement choices, the hold'em regulars).
## - gamble_net(): lifetime net across closed gambling sessions, whole won.
##   The settlement beats read it ("gamble_net_min"/"gamble_net_max").
## - is_gamble_run(): the run's money went through the tables more than
##   through the trading board. The ruin ending (crypto_ghost) is then shown
##   with its gambling title and text; the ending id never changes.
## - aftermath(): the year-5 lines the ending's aftermath page reads.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const GAMBLE_ACTIVITIES := ["racetrack", "holdem", "jeongseon_casino"]
const GAMBLE_VISIT_FLAGS := ["racetrack_visited", "holdem_visited", "casino_club_introduced"]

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


static func gamble_net(flags: Dictionary) -> int:
	var total := 0
	for raw in _receipts(flags):
		var r: Dictionary = raw if raw is Dictionary else {}
		if GAMBLE_ACTIVITIES.has(str(r.get("activity_id", ""))) and str(r.get("status", "")) == "closed":
			total += int(r.get("net", 0))
	return total


static func sessions(flags: Dictionary, activities: Array) -> int:
	var n := 0
	for raw in _receipts(flags):
		var r: Dictionary = raw if raw is Dictionary else {}
		if activities.has(str(r.get("activity_id", ""))) and str(r.get("status", "")) == "closed":
			n += 1
	return n


static func is_gamble_run(flags: Dictionary) -> bool:
	var visited := false
	for flag_id in GAMBLE_VISIT_FLAGS:
		if bool(flags.get(flag_id, false)):
			visited = true
	if not visited:
		return false
	return sessions(flags, GAMBLE_ACTIVITIES) >= sessions(flags, ["trading_floor"])


static func _tr(ko: String, en: String) -> String:
	return LocaleManager.ui(ko, en)


## The aftermath page's year-5 gambling lines, in story order. Empty when the
## run never sat at a table or made none of these choices.
static func aftermath(flags: Dictionary) -> Array:
	var lines: Array = []
	if bool(flags.get(STOPPED_AHEAD_FLAG, false)):
		lines.append(_tr("그해 겨울에 넣은 봉투는 아직 은행에 있다. 꺼내러 간 적은 없다.",
			"The envelope he deposited that winter is still at the bank. He has not gone back for it."))
	elif bool(flags.get(LAST_TABLE_LEFT_FLAG, false)):
		lines.append(_tr("마지막이라고 정한 밤, 민준은 칩을 바꾸고 일어섰다. 그 뒤로 그 계단을 다시 내려간 적은 없다.",
			"On the night he called the last, Minjun cashed out and stood up. He has not gone down those stairs since."))
	elif bool(flags.get(LAST_TABLE_SAT_FLAG, false)):
		lines.append(_tr("마지막이라던 판은 마지막이 아니었다. 새벽 첫차 시간표를 민준은 아직 외운다.",
			"The last table was not the last. Minjun still knows the first-train timetable by heart."))
	if bool(flags.get(LEDGER_FACED_FLAG, false)):
		lines.append(_tr("출력한 내역은 서랍 맨 아래에 있다. 줄마다 볼펜 자국이 남아 있다.",
			"The printed statements sit at the bottom of a drawer, a pen mark on every line."))
	elif bool(flags.get(LEDGER_BURIED_FLAG, false)):
		lines.append(_tr("버린 영수증의 숫자는 가끔 꿈에 나온다. 깨고 나면 기억나지 않는다.",
			"The numbers on the receipts he threw away come back in dreams. They are gone when he wakes."))
	if bool(flags.get(YOON_LENT_FLAG, false)):
		lines.append(_tr("수첩 맨 뒤의 300만원은 지우지 않았다. 윤 사장 번호는 여전히 없는 번호다.",
			"He never crossed out the 3 million won on the notebook's last page. Boss Yoon's number is still out of service."))
	if bool(flags.get(HAN_QUIT_FLAG, false)):
		lines.append(_tr("한 선생이 두고 간 종이에는 날짜만 있었다. 민준은 그 아래에 날짜를 몇 개 더 적었다.",
			"The page Ms. Han left had only dates. Minjun has added a few more under them."))
	return lines


## The ruin ending (crypto_ghost) as a gambling run sees it. Same id, grade,
## route and CG; only the words change.
static func ruin_text() -> Dictionary:
	return {
		"title": _tr("다음 판", "The Next Hand"),
		"subtitle": _tr("판이 하루가 되고, 하루가 판돈이 됐다. 결국 전부를 걸었다.",
			"The tables became his days, and his days became the stake. In the end he bet everything."),
		"description": _tr("다음 판에서 눈을 뗄 수 없게 됐다.\n\n밥상 앞에서도 손이 먼저 움직였다. 숟가락을 든 채로 오늘 밤 걸 돈을 가늠했다. 한 번만 더, 그러고 나면. 그 생각을 되풀이하는 사이 국은 식고 밥알은 굳어 갔다.\n\n잠자리에 누우면 천장에 초록 펠트가 깔렸다. 눈을 감아도 카드 넘어가는 소리와 출발 신호가 들렸다. 어느 순간부터 테이블이 집이 되고, 집은 다음 판을 기다리는 곳이 됐다.\n\n강남 아파트를 사려던 남자가, 첫차 시간과 출전표로 하루를 채우고 있었다.\n\n판은 끝나지 않았다. {name}이 자리에서 일어나지 않았기 때문이다.",
			"He could no longer take his eyes off the next hand.\n\nEven at the dinner table his hands moved first. Spoon raised, he weighed what he would put down tonight. Just once more, and then. While the thought went round, the soup went cold and the rice hardened.\n\nWhen he lay down, green felt spread across the ceiling. With his eyes shut he still heard cards turning and the starting bell. At some point the table became home, and home became the place where he waited for the next hand.\n\nThe man who meant to buy a Gangnam apartment filled his days with first-train times and race cards.\n\nThe game never ended, because {name} never got up from his seat."),
	}
