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
	reading.present(GameState.format_event_text(entry[LocaleManager.language]), entry.background)
	return reading

static func with_departure(event_id: String, body: String) -> String:
	if event_id != "arc_goshiwon_goodbye":
		return body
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
