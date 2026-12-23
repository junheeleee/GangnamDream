extends RefCounted

const SOURCE := preload("res://locale/year_one_readings.json")
const SURFACE := preload("res://scenes/fx/YearOneReading.gd")

static func available(month: int) -> bool:
	return SOURCE.data.has(str(month)) and (month not in [1, 7] or GameState.housing == "gosiwon")

static func show_month(parent: Node, month: int) -> Control:
	var entry: Dictionary = SOURCE.data[str(month)]
	var reading := SURFACE.new()
	parent.add_child(reading)
	reading.set_meta("breather_month", month)
	var ambience := "street"
	if entry.background == "goshiwon_hallway":
		ambience = "goshiwon_hallway"
	elif entry.background.begins_with("convenience"):
		ambience = "convenience"
	BGMPlayer.set_ambience(ambience)
	reading.finished.connect(BGMPlayer.update_idle_ambience, CONNECT_ONE_SHOT)
	var saw_stop := preload("res://systems/FullStoryFlow.gd").read_quiet_month(2)
	reading.present(GameState.format_event_text(month_text(month, LocaleManager.language, saw_stop)), entry.background)
	return reading

static func month_text(month: int, language: String, saw_stop: bool) -> String:
	var body := str(SOURCE.data[str(month)][language])
	if month in [10, 11] and not saw_stop:
		var alternate: Dictionary = SOURCE.data["alternate_%d" % month][language]
		return body.replace(alternate.original, alternate.alternate)
	return body

static func with_departure(event_id: String, body: String) -> String:
	if event_id != "arc_goshiwon_goodbye":
		return body
	var echo := preload("res://systems/YearOneFilm.gd").room_echo()
	if not echo.is_empty():
		var parts := body.split("\n\n")
		parts[0] += ("" if LocaleManager.language in ["ja", "zh-CN", "zh-TW"] else " ") + echo
		body = "\n\n".join(parts)
	for record in GameState.event_log:
		if record.get("event_id") == "hyunsu_pass_news" and int(record.get("turn", GameState.turn)) < GameState.turn:
			return departure(body, true)
	return departure(body, false)

static func departure(body: String, hyunsu_has_left: bool) -> String:
	var lang := str(LocaleManager.language)
	var payoff := str(SOURCE.data.departure[lang])
	if hyunsu_has_left:
		var split := payoff.rfind("。", payoff.length() - 2) if lang in ["ja", "zh-CN", "zh-TW"] else payoff.rfind(". ", payoff.length() - 2)
		payoff = payoff.left(split + 1) + ("" if lang in ["ja", "zh-CN", "zh-TW"] else " ") + str(SOURCE.data.vacant_next[lang])
	var paragraphs := body.split("\n\n", false)
	paragraphs.insert(maxi(0, paragraphs.size() - 1), payoff)
	return "\n\n".join(paragraphs)
