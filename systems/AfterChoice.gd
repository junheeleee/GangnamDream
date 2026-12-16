extends RefCounted
## Consequences between the last story beat and weekly settlement. No entry
## means no recollection, including on saves from before these conversations.
const LINES := preload("res://locale/after_choice.json")
const FILM := preload("res://systems/YearOneFilm.gd")
const BUDGET := preload("res://systems/LivingBudget.gd")
const BOOK := "after_choice_v1"
const HOME := "current_housing"
const OCTOBER := {"sound": "tune", "commute": "cross", "counter": "counter", "photo": "photo"}


static func text(key: String) -> String:
	return LINES.data[key][LocaleManager.language]


static func _words(keys: Array) -> String:
	var parts := PackedStringArray()
	for key in keys:
		if key != "": parts.append(text(key))
	return "\n\n".join(parts)


static func pick(id: String) -> int:
	var receipt := FILM.choice_receipt(id)
	if receipt.get("turn", 0) > GameState.turn: return -1
	return int(receipt.get("choice_index", -1))


static func answer(key: String) -> int:
	var record: Dictionary = GameState.flags.get(BOOK, {}).get(key, {})
	if record.get("week", 999) > GameState.turn: return -1
	return int(record.get("pick", -1))


static func _part(key: String, first: String, second: String) -> String:
	match answer(key):
		0: return first
		1: return second
	return ""


static func _scene(key: String, keys: Array, bg := HOME) -> Dictionary:
	var choices := []
	if LINES.data.has(key + "_a"):
		choices = [text(key + "_a"), text(key + "_b")]
	return {"id": key, "text": _words(keys), "bg": bg, "choices": choices}


static func _vacancy() -> bool:
	return GameState.current_job.is_empty() and GameState.money < 0 \
		and (GameState.flags.get("rejected_rescue_job", false) or pick("arc_rescue_job") == 1) \
		and not DataRegistry.get_job("job_01").is_empty()


static func scene(week: int) -> Dictionary:
	if week != GameState.turn or GameState.is_game_over or week < 49: return {}
	var day := _day(week)
	if day.is_empty() or GameState.flags.get(BOOK, {}).has(day.id): return {}
	return day


static func _day(week: int) -> Dictionary:
	match week:
		49:
			if _vacancy():
				var offer := _scene("short", ["short"])
				offer.text += "\n\n" + text("short_gap") + "   " + BUDGET.won(BUDGET.position().shortfall)
				return offer
		50:
			if pick("arc_jaehyuk_01_reunion") >= 0:
				return _scene("cup", ["cup"], "gangnam_night")
		84:
			var bus := pick("arc_y2_hyunsu_night_bus")
			if bus in [0, 1]:
				return _scene("terminal", ["terminal", "terminal_seen" if bus == 0 else "terminal_missed"])
		86:
			if answer("terminal") >= 0:
				return _scene("rice", ["rice", "rice_" + str(answer("terminal")), "rice_end"], "park_bench_day")
		97: return _scene("coat", ["coat"])
		99:
			if answer("coat") >= 0:
				return _scene("parcel", ["parcel", "parcel_" + str(answer("coat")), "parcel_end"])
		102: return _scene("birthday", ["birthday"], "cafe")
		103:
			if answer("cup") >= 0:
				return _scene("name", ["cup_return" + str(answer("cup")), "name"])
		105:
			var pitch := pick("arc_jaehyuk_03_pitch")
			if pitch in [0, 1, 2]:
				return _scene("envelope", ["envelope", "envelope_wait" if pitch == 2 else "envelope_paid", "envelope_end"])
		113:
			if pick("arc_father_06_confession") >= 0: return _scene("ring", ["ring"])
		126:
			var stood := pick("arc_jaehyuk_04c_stand_up")
			if stood in [0, 1] and pick("arc_jaehyuk_04a_ghost") >= 0:
				return _scene("lost", ["lost", "lost_note" if stood == 0 else "lost_alarm", "lost_end"])
			var response := pick("arc_jaehyuk_04b_counter")
			if response in [0, 1, 2]:
				return _scene("other", ["other", "other_" + str(response), "other_end"])
		128:
			var call := "lost" if answer("lost") >= 0 else "other"
			if answer(call) >= 0 and answer("envelope") >= 0:
				var shared := answer("lost") == 0 or answer("other") == 1
				return _scene("bill", ["bill", _part("envelope", "bill_phone", "bill_water"),
					"bill_share" if shared else "bill_private", "bill_end"])
		134:
			var reply := pick("arc_sangchul_reckoning")
			if reply < 0:
				if pick("arc_sangchul_buried_silence") == 0: reply = 4
				elif pick("arc_sangchul_stairwell") == 0: reply = 5
			if reply >= 0 and reply <= 5:
				return _scene("outside", ["outside", "outside_" + str(reply), "outside_end"], "cafe")
		140:
			var told := pick("arc_y3_truth_heard_by_father") >= 0
			if told or pick("arc_y3_truth_heard_by_none") >= 0:
				return _scene("box", ["box", "box_told" if told else "box_silent",
					_part("outside", "box_chair", "box_tape"), "box_end"])
		154:
			var choice := pick("arc_y4_three_promises_deal_only")
			var middle := "clinic"
			if choice < 0:
				choice = pick("arc_y4_three_promises")
				middle = "date"
			if choice in [0, 1, 2]:
				return _scene("saturday", ["saturday", ["ward", middle, "deal"][choice], "saturday_end"], "street_day")
		168:
			var dinner := pick("arc_y4_family_table_missed")
			if dinner in [0, 1, 2]:
				return _scene("meal", ["meal", "meal_" + str(dinner), "meal_end"])
		169:
			if answer("meal") >= 0:
				return _scene("lunch", [_part("meal", "lunch_got", "lunch_left"), "lunch_end"])
		172:
			var room := pick("arc_y4_first_room")
			if room in [0, 1]:
				return _scene("door", ["door", "door_visit" if room == 0 else "door_post", "door_end"])
		183:
			var visit := pick("arc_y4_first_window")
			var list := pick("arc_y4_first_list")
			if visit in [0, 1] or list in [0, 1]:
				return _scene("keys", ["keys", "keys_" + str(visit if visit >= 0 else list + 2), "keys_end"])
		193:
			if answer("lunch") >= 0 and _morning() != "":
				return _scene("second", ["second", "second_" + _morning(), "second_end"])
		203:
			if answer("keys") >= 0:
				return _scene("measure", ["measure", _part("keys", "measure_call", "measure_post"), "measure_end"])
		211:
			var table := pick("arc_y5_first_table")
			if table in [0, 1]:
				return _scene("table", ["table", "table_phone" if table == 0 else "table_map", "table_end"])
		221:
			var phone := pick("arc_y5_first_call")
			var map := pick("arc_y5_first_map")
			if phone in [0, 1] or map in [0, 1]:
				var part := "visitor_phone" + str(phone) if phone >= 0 else "visitor_map" + str(map)
				return _scene("visitor", ["visitor", part, "visitor_end", _part("table", "visitor_cold", "visitor_hot")])
		230:
			var petition := pick("arc_y5_sangchul_petition")
			if petition in [0, 1, 2] and answer("outside") >= 0:
				return _scene("petition", ["petition", ["petition_done", "petition_no", "petition_wait"][petition],
					_part("box", "petition_self", "petition_dad")], "cafe")
		233:
			for kind in OCTOBER:
				var i := pick("arc_y5_october_" + kind)
				if i not in [0, 1]: continue
				var key: String = OCTOBER[kind]
				return _scene(key, [key, key + str(i), key + "_end"], "library" if key == "counter" else HOME)
	return {}


static func _morning() -> String:
	if pick("arc_father_passing") in [0, 1]: return "pass"
	if pick("arc_y4_father_crisis_stabilized") in [0, 1]: return "stable"
	return ""


# Replace the localized event once for play, result resume and language refresh.
# Keep the original choice order, costs, effects, flags and event identity.
static func morning(source: Dictionary) -> Dictionary:
	var key := _morning()
	if key == "": return source
	var variant := source.duplicate(true)
	var detail := ""
	if key == "pass":
		detail = "pass_train" if pick("arc_father_passing") == 0 else "pass_deal"
	else:
		detail = "stable_ask" if pick("arc_y4_father_crisis_stabilized") == 0 else "stable_time"
	variant.description = _words([key, detail, key + "_end"])
	for i in 2:
		variant.choices[i].text = text(key + ("_a" if i == 0 else "_b"))
		variant.choices[i].result_text = text(key + "_" + str(i))
	return variant


static func _hire() -> bool:
	var accept := {"grant_job": "job_01", "text": text("short_yes"), "result_text": text("short_started")}
	var event := {"id": "after_choice_night_shift", "choices": [accept]}
	return GameState.apply_choice(event, accept)


static func commit(week: int, key: String, option: int) -> String:
	var day := scene(week)
	if day.get("id") != key: return ""
	var silent: bool = day.choices.is_empty()
	if not silent and option not in [0, 1]: return ""
	var record := {"week": week, "pick": 0 if silent else option}
	var next := ""
	if key == "short" and option == 0:
		next = text("short_0") + "\n\n" + text("short_confirm") + "\n\n" + text("short_pay") + "   " \
			+ BUDGET.won(preload("res://systems/CareerLife.gd").starting_salary(DataRegistry.get_job("job_01")))
		record["pending"] = true
	elif not silent:
		var suffix := "r" if key in ["other", "meal", "keys", "outside"] else ""
		next = text(key + "_" + str(option) + suffix)
	var book: Dictionary = GameState.flags.get(BOOK, {})
	book[key] = record
	GameState.flags[BOOK] = book
	return next


static func confirm_job(option: int) -> String:
	var record: Dictionary = GameState.flags.get(BOOK, {}).get("short", {})
	if GameState.turn != 49 or not record.get("pending", false) or option not in [0, 1]: return ""
	record.erase("pending")
	if option == 0 and _vacancy() and _hire():
		record["hired"] = true
		return text("short_started")
	return text("short_wait")


static func opening(page: String, ending: String) -> Dictionary:
	var key := ""
	if page.begins_with("daeunEnd") and ending == "with_daeun" and not GameState.flags.get("daeun_divorced", false):
		key = "tune"
	elif page.begins_with("jiyeonEnd") and ending == "jiyeon_man":
		key = "cross"
	elif page.begins_with("freeEnd"):
		key = "photo" if answer("photo") >= 0 else "counter"
	if key.is_empty() or answer(key) < 0: return {}
	var bg := "park_bench_day" if key == "tune" and answer(key) == 1 else HOME
	if key == "counter": bg = "library"
	return {"line": text(key + "Open" + str(answer(key))), "place": bg, "title": text(key + "Title")}
