extends RefCounted
## ORDER-836 M1 — the body warns before it ends the run.
##
## Health and mental each sit in one of four bands (SYSTEMS_DESIGN §3,
## thresholds `[첫 실행 재조정]`): stable >=60, caution 40~59, danger 20~39,
## collapse <20. When a stat drops into a lower band, the next free full-story
## week (no arc/milestone owns it) plays one existing scene that shows the body,
## never the number. Each band fires at most once per chapter per stat, and a
## caution scene is never reused, so a slide toward burnout/mental_break always
## passes through a danger scene first (D1 2026-11-24: two burnout runs had none).
## Collapse is its own band: falling from danger into collapse speaks again, and
## a stat that stays in danger/collapse is reminded once in each new chapter.
## Danger scenes repeat only after every eligible one was seen (oldest first).
##
## State lives in one flag, read and written only here:
##   flags["body_band_state"] = {"last": {"health": int, "mental": int},
##                               "fired": ["health:2:3", "health:3:3", ...], "used": [event_id],
##                               "last_turn": int, "danger_since": int}
##
## ORDER-836 B3: free weeks are rare in story-dense stretches (G5 2026-11-29:
## 22, 31 and 58 weeks in danger without a body scene, then burnout). When a
## stat sits in danger or collapse and OVERDUE_WEEKS have passed since the last
## body scene (or since it entered danger), overdue_scene() returns one danger
## scene that MainGame plays after the week's arc or milestone, in the same queue.

const STATE_FLAG := "body_band_state"
const STATS: Array[String] = ["health", "mental"]
const BAND_STABLE := 0
const BAND_CAUTION := 1
const BAND_DANGER := 2
const BAND_COLLAPSE := 3
## Weeks a danger/collapse stat may go without a body scene before one is
## added to a story week. Measured 2026-11-30 (18 policy runs on main
## 46beebfd): the longest silent stretch in danger is 8 weeks in every run.
const OVERDUE_WEEKS := 8

# Existing shipped scenes in five languages. Order is preference.
const SCENES := {
	"health": {
		BAND_CAUTION: ["health_sleep_debt", "health_checkup_reminder"],
		BAND_DANGER: ["work_burnout_monday", "drama_burnout_warning", "health_checkup_00",
				"health_burnout_signal"],
	},
	"mental": {
		BAND_CAUTION: ["health_insomnia"],
		BAND_DANGER: ["health_mental_burnout_signal", "health_burnout_signal"],
	},
}
# Scenes whose prose assumes a workplace (drama_burnout_warning's push result
# reads "월말 실적은 나왔다" and pays overtime money).
const NEEDS_JOB: Array[String] = ["work_burnout_monday", "drama_burnout_warning"]


static func band_of(value: Variant) -> int:
	var v := float(value) if (value is int or value is float) else 100.0
	if v >= 60.0:
		return BAND_STABLE
	if v >= 40.0:
		return BAND_CAUTION
	if v >= 20.0:
		return BAND_DANGER
	return BAND_COLLAPSE


static func chapter_of(turn: int) -> int:
	return clampi(int((maxi(turn, 1) - 1) / 48) + 1, 1, 5)


static func _state(flags: Dictionary) -> Dictionary:
	var raw: Variant = flags.get(STATE_FLAG, {})
	var state: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	if not state.get("last", null) is Dictionary:
		state["last"] = {}
	if not state.get("fired", null) is Array:
		state["fired"] = []
	if not state.get("used", null) is Array:
		state["used"] = []
	if not (state.get("last_turn", null) is int or state.get("last_turn", null) is float):
		state["last_turn"] = 0
	if not (state.get("danger_since", null) is int or state.get("danger_since", null) is float):
		state["danger_since"] = 0
	return state


static func _worst_band(values: Dictionary) -> int:
	var worst := BAND_STABLE
	for stat: String in STATS:
		worst = maxi(worst, band_of(values.get(stat, 100)))
	return worst


## Remembers when the worse stat first entered danger, and forgets it once
## both stats are back above danger.
static func _track_danger(state: Dictionary, values: Dictionary, turn: int) -> void:
	if _worst_band(values) >= BAND_DANGER:
		if int(state.get("danger_since", 0)) <= 0:
			state["danger_since"] = turn
	else:
		state["danger_since"] = 0


static func _pick(stat: String, band: int, used: Array, has_job: bool) -> String:
	var key := BAND_DANGER if band >= BAND_DANGER else BAND_CAUTION
	var eligible: Array[String] = []
	for event_id: String in (SCENES[stat] as Dictionary).get(key, []):
		if event_id in NEEDS_JOB and not has_job:
			continue
		eligible.append(event_id)
		if not used.has(event_id):
			return event_id
	# Every scene for this band was already seen. A danger band still speaks
	# (the warning guarantee outranks novelty); a caution band stays quiet.
	if key == BAND_DANGER and not eligible.is_empty():
		var oldest := eligible[0]
		for event_id in eligible:
			if used.find(event_id) < used.find(oldest):
				oldest = event_id
		return oldest
	return ""


## Returns the event to play this free week ("" for none) and records it.
## `values` maps stat -> current value; `event_exists` filters ids the data
## registry cannot resolve. Pure on everything except flags[STATE_FLAG].
static func take_scene(flags: Dictionary, values: Dictionary, turn: int,
		has_job: bool, event_exists: Callable) -> String:
	var state := _state(flags)
	var last: Dictionary = state["last"]
	var fired: Array = state["fired"]
	var used: Array = state["used"]
	var chapter := chapter_of(turn)
	var chosen := ""
	# Danger before caution, health before mental: the worse signal speaks first.
	var order: Array = []
	for stat: String in STATS:
		order.append([stat, band_of(values.get(stat, 100))])
	order.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[1]) > int(b[1]))
	for row: Array in order:
		var stat := str(row[0])
		var band := int(row[1])
		var previous := int(last.get(stat, BAND_STABLE))
		var fired_key := "%s:%d:%d" % [stat, band, chapter]
		# A stat still sitting in danger/collapse when a new chapter opens
		# speaks once more for that chapter (D1 2026-11-26 gamble_s02: health
		# 24 -> 2 over 44 silent weeks after one W31 danger scene).
		var sustained := band == previous and band >= BAND_DANGER and not fired.has(fired_key)
		if band < previous or (band == previous and not sustained):
			# Same or better: remember the recovery so a later slide speaks again.
			last[stat] = band
			continue
		if chosen.is_empty() and not fired.has(fired_key):
			var event_id := _pick(stat, band, used, has_job)
			if not event_id.is_empty() and bool(event_exists.call(event_id)):
				chosen = event_id
				fired.append(fired_key)
				used.erase(event_id)  # a reused danger scene moves to the back
				used.append(event_id)
				last[stat] = band
			elif event_id.is_empty():
				# Nothing left to show for this band; do not wait on it forever.
				last[stat] = band
		elif fired.has(fired_key):
			last[stat] = band
		# Otherwise keep it pending for the next free week.
	state["last"] = last
	state["fired"] = fired
	state["used"] = used
	_track_danger(state, values, turn)
	if not chosen.is_empty():
		state["last_turn"] = turn
	flags[STATE_FLAG] = state
	return chosen


## ORDER-836 B3. A danger scene for a story week, or "". Only when the worse
## stat is in danger/collapse and OVERDUE_WEEKS have passed since the last body
## scene and since it entered danger. Records the scene like take_scene() does.
static func overdue_scene(flags: Dictionary, values: Dictionary, turn: int,
		has_job: bool, event_exists: Callable) -> String:
	var state := _state(flags)
	_track_danger(state, values, turn)
	var chosen := ""
	var since: int = maxi(int(state.get("last_turn", 0)), int(state.get("danger_since", 0)))
	if _worst_band(values) >= BAND_DANGER and since > 0 and turn - since >= OVERDUE_WEEKS:
		# The worse stat speaks; health before mental on a tie.
		var stat := "health"
		if band_of(values.get("mental", 100)) > band_of(values.get("health", 100)):
			stat = "mental"
		var used: Array = state["used"]
		var event_id := _pick(stat, BAND_DANGER, used, has_job)
		if not event_id.is_empty() and bool(event_exists.call(event_id)):
			chosen = event_id
			used.erase(event_id)
			used.append(event_id)
			state["used"] = used
			state["last_turn"] = turn
			var last: Dictionary = state["last"]
			last[stat] = band_of(values.get(stat, 100))
			state["last"] = last
	flags[STATE_FLAG] = state
	return chosen


static func blocked_choice_line(cue: String) -> String:
	match cue:
		"notebook": return LocaleManager.ui("펜을 쥔 손이 자꾸 펴졌다.", "His fingers kept loosening around the pen.")
		"overnight_order": return LocaleManager.ui("호가를 읽고 나면 어느 줄이었는지 놓쳤다.", "He kept losing his place in the bids.")
		"terminal": return LocaleManager.ui("신발 한 짝을 신고 현관에 주저앉았다.", "He got one shoe on and sat down in the doorway.")
		"table": return LocaleManager.ui("잔을 입에 대고서야 비어 있는 줄 알았다.", "He brought the glass to his lips. It was empty.")
		"registry": return LocaleManager.ui("턱을 괸 팔꿈치가 책상에서 미끄러졌다.", "His elbow slipped and his chin dropped toward the desk.")
		"market": return LocaleManager.ui("금액을 나눠 적다 같은 칸에 두 번 썼다.", "Splitting up the order, he put two amounts in the same box.")
		"dinner": return LocaleManager.ui("코트를 걸치고도 한참 문틀을 짚고 섰다.", "Coat on, he stood with a hand braced against the doorframe.")
		"review": return LocaleManager.ui("부족액이 적힌 줄에서 자꾸 앞줄로 돌아갔다.", "His eyes kept slipping back a line above the shortfall.")
		"sleep": return LocaleManager.ui("눈을 감았다 뜨니 화면이 꺼져 있었다.", "When he opened his eyes again, the screen had gone dark.")
		"notebook_sum": return LocaleManager.ui("합계를 써 놓고도 계산기의 같은 키를 또 눌렀다.", "The total was already on the page. He pressed the same key again.")
	return ""
