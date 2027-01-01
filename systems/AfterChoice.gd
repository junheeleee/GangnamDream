extends RefCounted
## Consequences between the last story beat and weekly settlement. No entry
## means no recollection, including on saves from before these conversations.
const LINES := preload("res://locale/after_choice.json")
const REUNION := preload("res://systems/BarracksReunion.gd")
const FILM := preload("res://systems/YearOneFilm.gd")
const BUDGET := preload("res://systems/LivingBudget.gd")
const THREAD := preload("res://systems/LifeThreads.gd")
const FOUR := preload("res://systems/FourthYear.gd")
const FIFTH := preload("res://systems/FifthPromises.gd")
const SUNDAY := preload("res://systems/Sunday.gd")
const LATE := preload("res://systems/LateChoices.gd")
const VISIT := preload("res://systems/ReturnVisit.gd")
const BOOK := "after_choice_v1"
const MORNING_EVENT := "story_four_year"
const HOME := "current_housing"
const AUTUMN_REPLIES := {
	"office": "library", "delivery": "cafe", "team": HOME, "client": HOME,
	"shift": "library", "changed": HOME,
}
const OCTOBER := {"sound": "tune", "commute": "cross", "counter": "counter", "photo": "photo"}


static func text(key: String) -> String:
	# The miscut seal spells out Minjun minus a final consonant. Other
	# names may be a single character or have no final consonant at all.
	if key == "window_end" and not LocaleManager._is_default_player_name(GameState.player_name):
		key = "window_end_saved"
	var template: String = LINES.data[key][LocaleManager.language]
	if template.contains("{pair}"):
		template = _embroidery(template)
	if not template.contains("{signature}"):
		return LocaleManager.saved_story_line(template)
	# The saved Army contact uses the full name. Format the prose on either
	# side first, so tokens in a player's name never get expanded again.
	var parts := template.split("{signature}")
	for i in parts.size():
		parts[i] = LocaleManager.format_story_player_name(parts[i], GameState.player_name)
	return LocaleManager.localize_player_name(GameState.player_name).join(parts)


# Only the original name and two Hangul syllables match the stitched detail.
# Resolve the paired clause before inserting any free-form saved name.
static func _embroidery(template: String) -> String:
	var given := LocaleManager.localize_story_player_name(GameState.player_name)
	var suffix := "이" if LocaleManager.story_vocative_suffix(given) == "아" else ""
	var parts := template.replace("{familiar}", suffix).split("{pair}")
	if parts.size() != 3:
		return "".join(parts)
	var detail := parts[1]
	if given.length() == 2 and _is_syllable(given.unicode_at(0)) and _is_syllable(given.unicode_at(1)):
		detail = detail.replace("{first}", given[0]).replace("{second}", given[1])
	elif not LocaleManager._is_default_player_name(GameState.player_name):
		detail = ""
	return parts[0] + detail + parts[2]


static func _is_syllable(point: int) -> bool:
	return point >= 0xAC00 and point <= 0xD7A3


# The laundromat and the last notebook page recall the same Saturday.
# Replay a line the player read, rather than describing a different appointment.
const PATH_PAGES := preload("res://systems/ThreePathsPages.gd")
const SATURDAY_LINES := {
	"path_father":[23,29,"hospital"], "path_deal":[37,54,"meeting"],
	"path_daeun":[55,57,"convenience_afternoon_exterior"],
	"path_jiyeon":[71,75,"seoul_station_parents_concourse"],
	"path_clinic":[77,82,"hospital_clinic_day"],
}


static func _passage(key: String) -> String:
	if SATURDAY_LINES.has(key):
		return LocaleManager.saved_story_line(PATH_PAGES.line(SATURDAY_LINES[key][1], LocaleManager.language))
	if key in ["visit", "call", "later"]:
		return preload("res://systems/LifeDecisions.gd").line(key)
	return text(key)


static func _words(keys: Array) -> String:
	var parts := PackedStringArray()
	for key in keys:
		if key != "": parts.append(_passage(key))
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


# A cut belongs to a complete localized passage, not to a fixed page number.
# The next passage returns to the present unless it has its own location.
static func _scene(key: String, keys: Array, bg := HOME, locations := {}) -> Dictionary:
	var choices := []
	if LINES.data.has(key + "_a"):
		choices = [text(key + "_a"), text(key + "_b")]
	var day := {"id": key, "text": _words(keys), "bg": bg, "choices": choices}
	if not locations.is_empty():
		var places := {}
		var current := bg
		var start := 0
		for part in keys:
			if part == "": continue
			var place: String = locations.get(part, bg)
			if place != current:
				places[start] = place
				current = place
			start += _passage(part).split("\n\n", false).size()
		day["places"] = places
	return day


static func result_place(day: Dictionary, option: int) -> String:
	match day.id:
		FOUR.PLAN, FOUR.ACT, FOUR.RETURN: return FOUR.place(day, option)
		"meal": return "family_soup_restaurant_w167" if option == 0 else HOME
		"window": return "bank_statement_kiosk"
		"lift": return "seoul_subway_transfer_passage"
		"stairs": return "subway_station_stairs"
		"table": return HOME if option == 0 else "family_soup_restaurant_w167"
		"visitor": return "street_day" if option == 0 else "subway_station_coin_lockers"
		"change": return "gangnam_apartment" if option == 0 else "realestate_office_night"
	return day.bg


static func _vacancy() -> bool:
	return GameState.current_job.is_empty() and GameState.money < 0 \
		and (GameState.flags.get("rejected_rescue_job", false) or pick("arc_rescue_job") == 1) \
		and not DataRegistry.get_job("job_01").is_empty()


# The same source lines are also used in the epilogue, where names are
# inserted later. Only render the weekly view, before joining other scenes.
static func _weekly_view(day: Dictionary) -> Dictionary:
	if day.is_empty(): return day
	for key in ["text", "memory"]:
		if day.has(key): day[key] = LocaleManager.saved_story_line(day[key])
	for i in day.choices.size():
		day.choices[i] = LocaleManager.saved_story_line(day.choices[i])
	return day


static func scene(week: int) -> Dictionary:
	if week != GameState.turn or GameState.is_game_over or week < 49: return {}
	var day: Dictionary = THREAD.scene(week, GameState.flags.get(BOOK, {}))
	if day.is_empty() and week >= 207: day = FIFTH.scene(week, GameState.flags.get(BOOK, {}))
	var book: Dictionary = GameState.flags.get(BOOK, {})
	day = _weekly_view(day)
	if day.get("id") == FIFTH.FAMILY: SUNDAY.phone(day,book)
	if day.get("id") == FIFTH.FAMILY and week == 229 and not book.has("petition"):
		# Leave the cafe before going home. Previously the player answered
		# the call at home and was back on the same crossing the next week.
		var crossing := _crossing()
		if not crossing.is_empty():
			day.places = {0:crossing.bg, crossing.text.split("\n\n",false).size():day.bg}
			day.text = crossing.text + "\n\n" + day.text
	if day.is_empty(): day = _weekly_view(VISIT.scene(week,book))
	if day.is_empty(): day = _day(week, book)
	if day.is_empty(): day = SUNDAY.scene(week,book)
	if day.is_empty(): day = _weekly_view(LATE.scene(week,book))
	# The board post can arrive on the last day of its three-week window.
	# Never take the Sunday appointment's slot to make up a late reply.
	if day.is_empty() and week in [211, 212] and not book.has("table"):
		var offer := LATE._read("arc_y5_first_table", 210, 212, 2)
		if offer >= 0:
			day = _scene("table", ["table_phone" if offer == 0 else "table_map", "table", "table_end"],
				HOME, {"table_map":"family_soup_restaurant_w167"})
	if day.is_empty() or book.has(day.id): return {}
	return day


static func _crossing() -> Dictionary:
	# The June reply already contains the walk home. Only the older October
	# scene needs a separate crossing (and its winter coat).
	if preload("res://systems/EightHomes.gd").started(): return {}
	var petition := pick("arc_y5_sangchul_petition")
	if petition in [0, 1, 2] and answer("outside") >= 0:
		return _scene("petition", ["petition", ["petition_done", "petition_no", "petition_wait"][petition],
			_part("box", "petition_self", "petition_dad")], "cafe")
	return {}


# The pitch may land the same week as the napkin. Only the original
# receipt distinguishes a partial stake from a partial refund.
const PITCH := "arc_jaehyuk_03_pitch"
const WARNING := "arc_jaehyuk_hyunsu_warning"


static func _memory(book: Dictionary, key: String, at: int, first: String, second: String) -> String:
	match FIFTH._choice(book, key, at):
		0: return first
		1: return second
	return ""


static func _bank(book: Dictionary) -> Dictionary:
	var stake := LATE._read(PITCH, 1, 109, 3)
	if stake < 0: return {}
	var parts: Array = ["window", ["window_full", "window_paid", "window_wait"][stake]]
	if stake != 2:
		var warning := LATE._read(WARNING, int(FILM.choice_receipt(PITCH).turn), 109, 3)
		if warning >= 0:
			parts.append(["window_refund", "window_defend", "window_link"][warning])
		parts.append(_memory(book, "envelope", 105, "window_phone", "window_notes"))
	parts.append_array(["window_end", "window_machine"])
	return _scene("window", parts, "bank_service_counter_rainy_day", {"window_machine":"bank_statement_kiosk"})


static func _laundry(book: Dictionary, extra := "") -> Dictionary:
	return _scene("floor", ["floor", _memory(book, "winter", 143, "floor_key", "floor_tape"),
		"floor_end", _memory(book, "door", 172, "floor_case", "floor_coats"), "floor_plan", extra])


static func _suit() -> Dictionary:
	# A visit can end at the door. Never infer a conversation from the trip.
	const DOOR := preload("res://systems/FamilyDoor.gd")
	var visit := -1
	if DOOR.active(DOOR.H.WARD):
		# New visits were on Saturday, with a one-week delay after a transfer.
		# A week or a flag alone does not tell the cleaner what he saw.
		var history: Variant = DOOR.history(FILM.FLOW.snapshot())
		if history is Dictionary and history.has(DOOR.H.WARD) and history[DOOR.H.WARD].turn < GameState.turn:
			visit = history[DOOR.H.WARD].choice_index
	else:
		visit = LATE._read("arc_father_04_visit", 96, 96, 4)
	var reply := "coat_address" if visit < 0 else "coat_visit" + str(visit)
	return _scene("coat", ["coat", reply, "coat_end"])


static func _jacket(book: Dictionary) -> Dictionary:
	var coat := FIFTH._choice(book, "coat", 97)
	var lift := FIFTH._choice(book, "lift", 175)
	if coat < 0 or lift < 0: return {}
	var bill := LATE._bill()
	var start := "" if bill < 0 else "pocket_night" + str(bill)
	return _scene("pocket", [start, "pocket", "pocket_sew" if coat == 0 else "pocket_name",
		"pocket_lift" if lift == 0 else "pocket_supper", "pocket_end"])


# Read the actual offer and choice, even if the relationship changed since.
# A review copy, a counteroffer and an application for missing terms are distinct.
static func _paper() -> Dictionary:
	const P := preload("res://systems/YearFourChoices.gd")
	const LEADS := {P.SEOUL:"borrow_jiyeon", P.SEOUL_GAP:"borrow_missing",
		P.DOCUMENT_GAP:"borrow_gap", P.CONTRACT:"borrow_alone", "arc_y4_borrowed_name":"borrow_daeun"}
	for id in LEADS:
		var receipt := FILM.choice_receipt(id)
		if receipt.has("three_paths"):
			if GameState.turn < 177: return {}
			# Keep the print shop and its choice. Jiyeon did not take a morning
			# train to Seoul, and a signed name is not a second application.
			var echo := {"lead":"", "result":"", "later":""}
			match preload("res://systems/YearFiveChoices.gd").paths_paper(receipt):
				"filed":
					echo.result = "borrow1"
					echo.later = "fine_offer"
				"review": echo.later = "fine_copy"
				"declined": echo.later = "fine_closed"
				"signed": echo.lead = "borrow_daeun"
				"requested", "asked": pass
				_: return {}
			return echo
		var choices: Array = DataRegistry.find_event(id).get("choices", [])
		var ix := LATE._read(id, 177, 177, choices.size())
		if ix < 0: continue
		var gap: bool = id == P.DOCUMENT_GAP
		# The older incomplete form flags its counteroffer as reduced_to_self.
		# Use the same filed/quote distinction as the original screen.
		if P.contract_index(id, ix) == 1:
			return {"lead":LEADS[id], "result":"borrow1" if gap else "borrow_offer", "later":"fine_offer"}
		var flags: Array = choices[ix].get("flags", [])
		if "arc_y4_borrowed_name_reduced_to_self" in flags:
			return {"lead":LEADS[id], "result":"borrow_solo", "later":"fine_solo"}
		if "arc_y4_borrowed_name_partner_review_only" in flags:
			return {"lead":LEADS[id], "result":"borrow_wait", "later":"fine_copy"}
		if "arc_y4_borrowed_name_withdrew_request" in flags:
			return {"lead":LEADS[id], "result":"borrow2" if gap else "who_signed", "later":"fine_closed"}
		if "arc_y4_borrowed_name_requested_complete_terms" in flags:
			return {"lead":LEADS[id], "result":"borrow0", "later":"fine_missing"}
	return {}


static func _library(book: Dictionary, extra := "") -> Dictionary:
	var walk := ""
	if FIFTH._choice(book, "walkback", 159) == 0:
		walk = _memory(book, "walk", 149, "place_park", "place_back")
	return _scene("place", [extra, "place", walk, "place_end"], "library")


# The clinic and Daeun share the same middle slot. It belongs to the
# Saturday the player actually saw, even if they have a different partner now.
const PROMISE := "arc_y4_three_promises"
const REPAIR := "arc_36_unexpected_hand"
const NIGHT := "arc_y4_body_witness"


static func _kept_promise() -> String:
	var clinic := LATE._read(PROMISE + "_deal_only", 153, 153, 3)
	var date := LATE._read(PROMISE, 153, 153, 3)
	if (clinic < 0) == (date < 0): return ""
	var row := FILM.choice_receipt(PROMISE if date >= 0 else PROMISE + "_deal_only")
	if row.has("three_paths"):
		var m: Variant = row.three_paths
		if not m is Dictionary or m.get("part") != "sat" or m.get("partner") not in ["","daeun","jiyeon"]: return ""
		var person := "path_clinic" if m.partner == "" else "path_" + str(m.partner)
		return ["path_father",person,"path_deal"][maxi(clinic, date)]
	return ["ward", "clinic" if clinic >= 0 else "date", "deal"][maxi(clinic, date)]


static func saturday_memory() -> Dictionary:
	var key := _kept_promise()
	if not SATURDAY_LINES.has(key): return {}
	var source: Array = SATURDAY_LINES[key]
	return {"title":PATH_PAGES.line(source[0], LocaleManager.language), "line":_passage(key), "place":source[2]}


static func _rescheduled_appointment() -> String:
	var kept := _kept_promise()
	# The new Monday shows the actual visit, not a booking for a different day.
	if kept.is_empty() or SATURDAY_LINES.has(kept): return ""
	var missed := "saturday_date" if LATE._read(PROMISE, 153, 153, 3) >= 0 else "saturday_clinic"
	var memory := ""
	for suffix in ["_person_deal", "_father_deal", ""]:
		var choice := LATE._read(REPAIR + suffix, 157, 157, 2)
		if choice < 0: continue
		if memory != "": return ""
		match suffix:
			"_person_deal" when kept == "ward":
				memory = missed if choice == 0 else "saturday_deal"
			"_father_deal" when kept in ["date", "clinic"]:
				memory = "saturday_ward" if choice == 0 else "saturday_deal"
			"" when kept == "deal":
				memory = "saturday_ward" if choice == 0 else missed
			_: return ""
	return memory


# Only Daeun was at the door. The late-night call from Busan is video,
# and on the solo route Hyunsu first hears about it a week later.
static func _night_record() -> Dictionary:
	const CALLERS := {"":"signal_d", "_hyunsu":"signal_h", "_jiyeon":"signal_j"}
	var night := {}
	for suffix in CALLERS:
		var choice := LATE._read(NIGHT + suffix, 164, 164, 3)
		if choice < 0: continue
		if not night.is_empty(): return {}
		night = {"caller":CALLERS[suffix], "choice":choice}
	return night


static func _signal() -> Dictionary:
	var night := _night_record()
	if night.is_empty(): return {}
	var caller: String = night.caller
	var moment := "signal_" if caller == "signal_h" else caller
	var day := _scene("signal", ["signal", "signal_step", moment + str(night.choice), caller, "signal_end"],
			"convenience_night_steps", {"signal":"convenience_night_dry"})
	day.caller = caller
	return day


static func _day(week: int, book: Dictionary) -> Dictionary:
	match week:
		49:
			if _vacancy():
				var offer := _scene("short", ["short"])
				offer.text += "\n\n" + text("short_gap") + "   " + BUDGET.won(BUDGET.position().shortfall)
				return offer
		50:
			var nickname := pick(REUNION.FIRST)
			if nickname in [0, 1] and REUNION.recorded():
				# The new scene has already gone home on the first train.
				return {"id": "cup", "bg": HOME, "source_pick": nickname,
					"text": REUNION.line("call" + str(nickname)) + "\n\n" + REUNION.line("bus"),
					"choices": [REUNION.line("bus_a"), REUNION.line("bus_b")]}
			if nickname >= 0:
				return _scene("cup", ["cup"], "gangnam_night")
		84:
			var bus := pick("arc_y2_hyunsu_night_bus")
			if bus in [0, 1]:
				return _scene("terminal", ["terminal", "terminal_seen" if bus == 0 else "terminal_missed"])
		86:
			if answer("terminal") >= 0:
				return _scene("rice", ["rice", "rice_" + str(answer("terminal")), "rice_end"], "park_bench_day")
		97: return _suit()
		99:
			var coat := FIFTH._choice(book, "coat", 97)
			if coat >= 0:
				var room := "parcel_home"
				if GameState.housing in ["gosiwon", "oneroom", "villa", "apartment"]:
					room = "parcel_" + GameState.housing
				return _scene("parcel", [room, "parcel", "parcel_" + str(coat), "parcel_end"])
		102:
			var birthday := LATE._read("arc_35_birthday", 1, week, 3)
			if birthday >= 0:
				return _scene("birthday", ["birthday", "birthday_day" + str(birthday), "birthday_end"], "cafe")
		103:
			var cup := FIFTH._choice(book, "cup", 50)
			if cup >= 0:
				var nickname: int = FIFTH._index(book.cup.get("source_pick"), 2)
				if nickname >= 0:
					var day := _scene("name", ["name"])
					day.text = REUNION.line("caller" + str(nickname)) + " " + REUNION.line("echo" + str(cup)) + "\n\n" + day.text
					return day
				return _scene("name", ["cup_return" + str(cup), "name"])
		105:
			var pitch := LATE._read(PITCH, 1, week, 3)
			if pitch >= 0:
				var opening := "envelope_today" if FILM.choice_receipt(PITCH).turn == week else "envelope"
				return _scene("envelope", [opening, ["envelope_full", "envelope_paid", "envelope_wait"][pitch],
					_memory(book, "name", 103, "envelope_loan", "envelope_plate"), "envelope_end"])
		109:
			return _bank(book)
		113:
			if pick("arc_father_06_confession") >= 0: return _scene("ring", ["ring"])
		121:
			if pick("arc_jaehyuk_aftermath") >= 0:
				return _scene("manual", ["manual", _memory(book, "name", 103, "manual_no", "manual_yes"), "manual_end"])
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
		130:
			if answer("manual") >= 0 and answer("window") >= 0:
				return _scene("pen", ["pen", _part("window", "pen_guide", "pen_self"),
					_part("manual", "pen_show", "pen_hide"), "pen_end"])
		134:
			var reply := pick("arc_sangchul_reckoning")
			if reply < 0:
				if pick("arc_sangchul_buried_silence") == 0: reply = 4
				elif pick("arc_sangchul_stairwell") == 0: reply = 5
			if reply >= 0 and reply <= 5:
				return _scene("outside", ["outside", "outside_" + str(reply), "outside_end"], "cafe")
		140:
			# The new visit took place in person. Neither phone memory happened.
			if FILM.choice_receipt("arc_y3_truth_heard_by_father").has("guarantor"): return {}
			var told := pick("arc_y3_truth_heard_by_father") >= 0
			if told or pick("arc_y3_truth_heard_by_none") >= 0:
				return _scene("box", ["box", "box_told" if told else "box_silent",
					_part("outside", "box_chair", "box_tape"), "box_end"])
		143:
			var day := LATE._read("arc_35_birthday", 1, week, 3)
			if day in [0, 1, 2]:
				return _scene("winter", ["winter",
					_memory(book, "birthday", 102, "winter_crown", "winter_crop"),
					"winter_letters", ["winter_plan", "winter_rest", "winter_dad"][day], "winter_end"])
		149:
			# A delayed receipt can precede settlement in the very same week.
			var cost := LATE._read("arc_35_path_cost", 1, week, 3)
			if cost in [0, 1, 2]:
				return _scene("walk", ["walk", "walk_" + str(cost), "walk_end"], "park_bench_day")
		152:
			if answer("outside") >= 0:
				return _scene("hold", ["hold", _part("outside", "hold_chair", "hold_door"),
					"hold_end"], "sinchon_bus_stop_distant_bus_night")
		154:
			var memory := _kept_promise()
			if SATURDAY_LINES.has(memory):
				return _scene("saturday", ["saturday", memory, "saturday_end"], "street_day",
					{memory:SATURDAY_LINES[memory][2]})
			if memory != "":
				return _scene("saturday", ["saturday", memory, "saturday_end"], "street_day", {
					"clinic": "hospital_night_intake_w164", "date": "convenience_afternoon_exterior",
					"deal": "meeting", "ward": "park_bench_day"})
		158:
			if answer("hold") >= 0:
				return _scene("friend", [_part("hold", "return_help", "return_no"), "return_end"])
		159:
			var walk := _memory(book, "walk", 149, "walkback_tail", "walkback_park")
			if walk != "":
				return _scene("walkback", [walk, "walkback_end",
					_memory(book, "walk", 149, "walk_pair", "walk_seat")], "park_bench_day")
		163:
			var plan := _weekly_view(FOUR.scene(week, book))
			if not plan.is_empty():
				var repair := _rescheduled_appointment()
				if repair != "": plan.text = text(repair) + "\n\n" + plan.text
			return plan
		176, 179, 215, 219:
			return _weekly_view(FOUR.scene(week, book))
		165:
			return _signal()
		168:
			var dinner := pick("arc_y4_family_table_missed")
			if dinner in [0, 1, 2]:
				return _scene("meal", ["meal", "meal_" + str(dinner), "meal_end"], HOME,
					{"meal_0": "family_soup_restaurant_w167"})
			if pick("arc_y4_family_partner_collision_jiyeon") == 0:
				return _scene("reply_jiyeon", ["reply_jiyeon"])
			if pick("arc_y4_family_partner_collision") == 0:
				return _scene("reply", ["reply"])
		169:
			var seoul := pick("arc_y4_family_partner_collision_jiyeon")
			if seoul in [0, 1]:
				var reply := answer("reply_jiyeon")
				var lead := "reply_next_jiyeon" + str(reply) if seoul == 0 and reply in [0, 1] else ""
				return _scene("lunch", [lead, "reply_next", "lunch_end"])
			if answer("reply") >= 0:
				return _scene("lunch", ["reply_next" + str(answer("reply")), "reply_next", "lunch_end"])
			# The father can bring up the soup only if they actually ate together.
			# No errand, taxi or conversation with Daeun on an on-time solo visit.
			if answer("meal") >= 0:
				var soup := "reply_next" if pick("arc_y4_family_table_missed") == 0 else ""
				return _scene("lunch", [_part("meal", "lunch_got", "lunch_left"), soup, "lunch_end"],
					HOME, {"lunch_left": "street_day"})
			if pick("arc_y4_family_partner_collision") == 1 or pick("arc_y4_family_commitment_none") == 0:
				return _scene("lunch", ["reply_next", "lunch_end"])
		172:
			var room := pick("arc_y4_first_room")
			if room in [0, 1]:
				return _scene("door", ["door", _memory(book, "winter", 143, "door_key", "door_tape"),
					"door_visit" if room == 0 else "door_post", "door_end"])
		175:
			var reply := LATE.train_reply(true)
			if not reply.is_empty():
				var part := "lift_" + reply.trim_suffix("0")
				return _scene("lift", ["lift", part, "lift_end"],
					"seoul_station_parents_concourse", {"lift_end": "seoul_subway_transfer_passage"})
		178:
			var paper := _paper()
			if not paper.is_empty():
				return _scene("borrow", ["borrow", paper.lead, paper.result, "borrow_end"], "street_day")
		181: return _jacket(book)
		183:
			var visit := pick("arc_y4_first_window")
			var list := pick("arc_y4_first_list")
			if visit in [0, 1] or list in [0, 1]:
				return _scene("keys", ["keys", "keys_" + str(visit if visit >= 0 else list + 2), "keys_end"])
		184:
			var stamp := _memory(book, "borrow", 178, "fine_0", "fine_1")
			if stamp != "":
				return _scene("fine", ["fine", stamp, _paper().get("later", ""),
					_memory(book, "pen", 130, "fine_quote", "fine_ask"), "fine_end"])
		190:
			if _morning() != "" and answer("lift") >= 0 and pick(MORNING_EVENT) >= 0:
				return _stairs()
		193:
			if answer("lunch") >= 0 and _morning() != "":
				return _scene("second", ["second", "second_live" if _morning() == "stable" else "second_pass", "second_end"])
		197:
			if answer("door") >= 0:
				return _laundry(book)
		198:
			# Make room for the earlier suitcase and winter letter when
			# the player has just faced a related question about housing.
			if FIFTH._choice(book,"door",172) >= 0 and FIFTH._choice(book,"winter",143) >= 0:
				for path in ["daeun","rent"]:
					if SUNDAY._pick(book,VISIT.REPLY,197,path) >= 0:
						return _laundry(book, "floor_kitchen" if path == "daeun" else "floor_rent")
		203:
			if answer("keys") >= 0:
				return _scene("measure", ["measure", _part("keys", "measure_call", "measure_post"), "measure_end"])
		205: return _second_call(book)
		208:
			match FIFTH._choice(book, "home", 205):
				0:
					var reply := _phone_reply()
					var part := ""
					if not reply.is_empty(): part = "eat_thanks" if reply.pick == 0 else "eat_soon"
					return _scene("eat", ["eat_me", "eat_end", part], "gukbap_restaurant_night")
				1: return _scene("eat", ["eat_mom"])
		214:
			var seat := _table_reply(book)
			if seat >= 0:
				var offer := LATE._read("arc_y5_first_table", 210, 212, 2)
				var detail: String = ["firstnight_phone", "firstnight_map"][offer] if offer >= 0 else ""
				var opening := "firstnight_cold" if seat == 0 else "firstnight_hot"
				var restaurant := "restaurant" if seat == 0 else "gukbap_restaurant_night"
				return _scene("firstnight", [opening, "firstnight", detail, "firstnight_ask"],
					"convenience_night_steps", {opening:restaurant})
		217:
			var plan := FIFTH._choice(book, "firstnight", 214)
			if plan >= 0:
				var offer := LATE._read("arc_y5_first_table", 210, 212, 2)
				var update: String = ["firstnight_call_arrival", "firstnight_map_arrival"][offer] if offer >= 0 else ""
				return _scene("ice", ["firstnight_later", "firstnight_road" if plan == 0 else "firstnight_house",
					update, "firstnight_reply"])
		221: return _station_photo(book)
		224: return _viewing()
		225:
			var visit := FIFTH._choice(book, "change", 224)
			if visit >= 0:
				return _scene("change_return", ["change_return" + str(visit), "change_return"])
		230:
			return _crossing()
		232:
			if pick("arc_y5_october_counter") >= 0 or pick("arc_y5_october_photo") >= 0:
				return _library(book)
		233:
			for kind in OCTOBER:
				var i := pick("arc_y5_october_" + kind)
				if i not in [0, 1]: continue
				var key: String = OCTOBER[kind]
				return _scene(key, [key, key + str(i), key + "_end"], "library" if key == "counter" else HOME)
			var done := FIFTH.YEAR.autumn_answer()
			if done.get("key") in AUTUMN_REPLIES:
				var key := "autumn_" + str(done.key)
				var day := _scene(key, [key + str(done.pick), key], AUTUMN_REPLIES[done.key])
				day.source_pick = done.pick
				return day
		234:
			if FIFTH._choice(book,"place",232) >= 0:
				return _scene("place_last", ["place_recall",
					_memory(book, "place", 232, "place_front", "place_door"), "place_last"], "library")
			if FIFTH._choice(book,VISIT.FINAL,232) >= 0 and FIFTH._choice(book,"counter",233) >= 0 \
					and pick("arc_y5_october_counter") in [0,1] and not book.has("place_last"):
				return _library(book, "place_visit")
		237:
			if answer("pocket") >= 0 and answer("change_return") >= 0 and _morning() != "":
				var father := _morning()
				if father == "stable" and FOUR.VISITS.channel("father",week) == "": father = "quiet"
				return _scene("closing", ["closing", _part("pocket", "closing_lining", "closing_button"), "closing_end",
					"closing_" + father, "closing_last", _part("change_return", "closing_inside", "closing_outside")])
	return {}


# If Dad recovered, this memory already belongs to his ending. After a
# funeral the ending recalls the trip or the meeting instead. Bring the
# earlier contact back on the stairs, without changing how the story ends.
static func _stairs() -> Dictionary:
	var key := _morning()
	var parts := ["stairs", "stairs_" + key]
	var places := {"stairs_end": "subway_station_stairs"}
	var contact := pick("arc_y4_father_crisis_contact")
	if key == "pass" and contact in [0, 1, 2]:
		var suffix: String = ["present", "called", "missed"][contact]
		var follow := pick("arc_y4_father_final_contact_" + suffix)
		var ward := FILM.choice_receipt("arc_y4_father_crisis_contact")
		if (ward.get("turn") == 185 and ward.has("changwon")) or (follow >= 0 and follow <= (3 if contact == 2 else 2)):
			var memory: String = ["visit", "call", "later"][contact]
			parts.append(memory)
			places[memory] = "changwon_hospital_room_empty" if contact == 0 else HOME
	parts.append(_part("lift", "stairs_elevator", "stairs_noodle"))
	parts.append("stairs_end")
	return _scene("stairs", parts, "seoul_subway_transfer_passage", places)


static func _table_reply(book: Dictionary) -> int:
	var seat := FIFTH._choice(book, "table", 211)
	return seat if seat >= 0 else FIFTH._choice(book, "table", 212)


static func _station_photo(book: Dictionary) -> Dictionary:
	const CALL := "arc_y5_first_call"
	const MAP := "arc_y5_first_map"
	var phone := not FILM.choice_receipt(CALL).is_empty()
	var map := not FILM.choice_receipt(MAP).is_empty()
	var offer := LATE._read("arc_y5_first_table", 210, 212, 2)
	var seat := _table_reply(book)
	var sender := ""
	if phone or map:
		# An old save can retain the actual reply without the initial post.
		if phone and map: return {}
		if offer >= 0 and (offer == 0) != phone: return {}
		var reply := LATE._read(CALL if phone else MAP, 218, 220, 2)
		if reply < 0: return {}
		sender = ("visitor_phone" if phone else "visitor_map") + str(reply)
	else:
		# All three main-story slots can be occupied. Only a photo already
		# received from this family can lead here. Do not simulate a call or ad.
		if offer < 0 or seat < 0: return {}
		if FIFTH._choice(book, "firstnight", 214) < 0 or FIFTH._choice(book, "ice", 217) != 0: return {}
		sender = "visitor_sibling"
	var landmark: String = ["visitor_cold", "visitor_hot"][seat] if seat >= 0 else ""
	return _scene("visitor", [sender, "visitor", landmark, "visitor_end"])


# The phone scene can show the office, a face or a pause. Only the call
# itself and Minjun's reply are reliable across all its opening variants.
static func _phone_reply() -> Dictionary:
	const LIVE := "hyunsu_year5_call"
	const LOSS := "hyunsu_year5_call_father_passed"
	var loss := not FILM.choice_receipt(LOSS).is_empty()
	if loss and not FILM.choice_receipt(LIVE).is_empty(): return {}
	var call := LATE._read(LOSS if loss else LIVE, 200, 205, 2)
	if call < 0: return {}
	return {"loss": loss, "pick": call}


static func _second_call(book: Dictionary) -> Dictionary:
	if FIFTH._choice(book, "rice", 86) != 0: return {}
	var reply := _phone_reply()
	if reply.is_empty(): return {}
	var meal := FIFTH._choice(book, "terminal", 84)
	var lunch: String = ["home_photo", "home_table"][meal] if meal >= 0 else ""
	var opening: String = ("home_loss" if reply.loss else "home") + str(reply.pick)
	return _scene("home", [opening, "home", lunch, "home_end"])


# Net worth determines whether the original goal was met. Neither that
# goal nor the current balance is a quote for the apartment downstairs.
static func _viewing() -> Dictionary:
	var crossing := LATE._read(LATE.CROSSING, 222, 224, 3)
	if crossing < 0: return {}
	var assets := "change_no"
	if GameState.get_total_asset_value() >= GameState.GANGNAM_TARGET:
		assets = "change_cash" if GameState.get_available_cash() >= GameState.GANGNAM_TARGET else "change_yes"
	var reply := "change_noise" if crossing == 2 else "change_end"
	return _scene("change", ["change", "change_office", "change_past" + str(crossing), assets, reply],
		"realestate_office_night", {"change":"gangnam_night"})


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
	# StoryMode will format these lines once, using the correct snapshot.
	var lang := LocaleManager.language
	variant.description = "\n\n".join([LINES.data[key][lang], LINES.data[detail][lang], LINES.data[key + "_end"][lang]])
	for i in 2:
		variant.choices[i].text = LINES.data[key + ("_a" if i == 0 else "_b")][lang]
		variant.choices[i].result_text = LINES.data[key + "_" + str(i)][lang]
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
	var book: Dictionary = GameState.flags.get(BOOK, {})
	var record := {"week": week, "pick": 0 if silent else option}
	if day.has("source_pick"):
		record["source_pick"] = day.source_pick
	var next := ""
	if key == "short" and option == 0:
		next = text("short_0") + "\n\n" + text("short_confirm") + "\n\n" + text("short_pay") + "   " \
			+ BUDGET.won(preload("res://systems/CareerLife.gd").starting_salary(DataRegistry.get_job("job_01")))
		record["pending"] = true
	elif key == "cup" and day.has("source_pick"):
		next = REUNION.line("bus" + str(option))
	elif key.begins_with("late_"):
		next = LocaleManager.saved_story_line(LATE.result(day,option,record))
	elif key in VISIT.KEYS:
		next = LocaleManager.saved_story_line(VISIT.result(day,option,record))
	elif key in SUNDAY.KEYS:
		next = SUNDAY.result(day,option,record)
	elif key in FIFTH.KEYS:
		next = LocaleManager.saved_story_line(FIFTH.result(day, option, record))
		if key == FIFTH.FAMILY and day.has("places"):
			book["petition"] = {"week":week,"pick":0}
	elif key in THREAD.STEPS:
		next = LocaleManager.saved_story_line(THREAD.result(day, option, record))
	elif key in [FOUR.PLAN, FOUR.ACT, FOUR.RETURN]:
		next = LocaleManager.saved_story_line(FOUR.result(day, option, record))
	elif key == "signal":
		next = _words(["signal_" + str(option) + "r", day.caller + str(option) + "r"])
	elif not silent:
		var suffix := "r" if key in ["other", "meal", "keys", "outside", "fine", "walk"] else ""
		next = text(key + "_" + str(option) + suffix)
		if key == "window":
			next += "\n\n" + text("window_expenses" if pick(PITCH) == 2 else "window_copy")
		if key == "place" and week == 234:
			# The late arrival is part of this lecture, before the player leaves.
			next += "\n\n" + _words(["place_front" if option == 0 else "place_door", "place_last"])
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


# The recording/card stays in the ending. Replace only the generic afterword
# when this run also contains the matching decision made in week 233.
static func autumn_after(memory: Dictionary) -> String:
	var done: Dictionary = memory.answer
	if GameState.turn <= 233 or done.key not in AUTUMN_REPLIES: return memory.after
	var key := "autumn_" + str(done.key)
	var book: Dictionary = GameState.flags.get(BOOK, {})
	var reply := FIFTH._choice(book, key, 233)
	if reply < 0 or book[key].get("source_pick") != done.pick: return memory.after
	return text(key + "_after" + str(reply))


static func opening(page: String, ending: String) -> Dictionary:
	var key := ""
	if page.begins_with("daeunEnd") and ending == "with_daeun" and not GameState.flags.get("daeun_divorced", false):
		key = "tune"
	elif page.begins_with("jiyeonEnd") and ending == "jiyeon_man":
		key = "cross"
	elif page.begins_with("freeEnd"):
		key = "photo" if answer("photo") >= 0 else "counter"
	if key.is_empty() or answer(key) < 0: return {}
	if key == "tune":
		if pick("arc_daeun_wedding_night_choice") == 0:
			return {"line": text("tuneNight" + str(answer(key))), "place": HOME, "title": text("tuneNight")}
		if FIFTH._choice(GameState.flags.get(BOOK, {}), "signal", 165) >= 0 \
				and _night_record().get("caller") == "signal_d":
			return {"line": text("tuneTogether" + str(answer(key))), "place": HOME, "title": text("tuneTogether")}
	var bg := "park_bench_day" if key == "tune" and answer(key) == 1 else HOME
	if key == "counter": bg = "library"
	return {"line": text(key + "Open" + str(answer(key))), "place": bg, "title": text(key + "Title")}
