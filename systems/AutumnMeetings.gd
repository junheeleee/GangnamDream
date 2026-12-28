extends RefCounted
## A receipt opens an encounter. Popularity, an unused invitation and a saved
## choice displayed on the screen are not evidence of an answer.
const FLOW := preload("res://systems/FullStoryFlow.gd")
const SCHEDULE := preload("res://systems/StoryScheduler.gd")
const AGE := "arc_34_two_years_in"
const HANDOFF := "autumn_age_stall"
const FRIDAY := "arc_y2_twenty_goodbye"
const PRIOR := ["ep4_bill", "ep4_envelope", "ep4_bus", "ep4_goal", FRIDAY]
const DAYS := ["sep", "w85", "w86", "w87", "w88", "nov"]


static func _read(found: Dictionary, row: Variant, week: String = "") -> void:
	if not row is Dictionary or row.get("event_id") not in PRIOR:
		return
	var id: String = row.event_id
	var t: Variant = row.get("turn")
	var choice: Variant = row.get("choice_index")
	if typeof(t) not in [TYPE_INT, TYPE_FLOAT] or typeof(choice) not in [TYPE_INT, TYPE_FLOAT] \
			or t < 1 or t > 240 or choice < 0 or choice > 3 \
			or int(t) != t or int(choice) != choice or (week != "" and week != str(int(t))):
		found[id] = Vector2i.ZERO
		return
	var value := Vector2i(int(t), int(choice))
	found[id] = value if found.get(id, value) == value else Vector2i.ZERO


static func origin() -> Dictionary:
	var f := GameState.flags
	var receipts: Variant = f.get(FLOW.STATE_KEY, {})
	var found := {}
	if receipts is Dictionary and receipts.get("read_receipts") is Dictionary:
		for week in receipts.read_receipts:
			var rows: Variant = receipts.read_receipts[week]
			if rows is Array:
				for row in rows:
					_read(found, row, str(week))
	# Legacy saves may have only an event log. A disagreement invalidates
	# that witness instead of letting a later flag invent a new meeting.
	for row in GameState.event_log:
		_read(found, row)
	var meeting: Vector2i = found.get(FRIDAY, Vector2i.ZERO)
	var details := {
		"start":"", "fee":"none", "story":false, "lunch":false,
		"friday": meeting.x >= 63 and meeting.x <= 74 and meeting.y in [0, 1] \
			and f.get("jiyeon_kept_cafe_appointment") == true and not f.get("twenty_closed", false)
	}
	var bill: Vector2i = found.get("ep4_bill", Vector2i.ZERO)
	var bus: Vector2i = found.get("ep4_bus", Vector2i.ZERO)
	if f.get("ep4_coin") != true or bill.y not in [0, 1, 2] or bill.x < 1 or bill.x > bus.x \
			or bus.x > 48 or bus.y not in [0, 1, 2]:
		return details
	var first: String = ["spoke", "water", "repair"][bill.y]
	var marker: String = ["ep4_spoke", "ep4_water", "ep4_repaired"][bill.y]
	if f.get(marker) != true:
		return details
	if bill.y == 2:
		if found.get("ep4_envelope") != Vector2i(bus.x, 0) or bus.x <= bill.x:
			return details
	elif bill.x != bus.x:
		return details
	if bus.y == 2:
		var notebook: Vector2i = found.get("ep4_goal", Vector2i.ZERO)
		if notebook.x != bus.x or notebook.y not in [0, 1]:
			return details
		details.story = notebook.y == 0
		details.fee = "agreed" if details.story else "pending"
	elif f.get("ep4_lunch") == true:
		details.fee = "agreed"
		details.lunch = true
	else:
		return details
	details.start = first
	return details


# Rebuild only the visible part from the choices. Do not mutate money, time,
# relationship or voice when opening a save or switching languages.
var blocks := []
var question := ""
var cost := 0
var flags := {}
var _answers := ""
var _start := 0


func _ask(id: String) -> int:
	if _answers.is_empty():
		question = id
		return -1
	blocks.append(id + _answers[0])
	_start = blocks.size()
	var reply := int(_answers[0])
	_answers = _answers.substr(1)
	return reply


func _store(seed: Dictionary) -> void:
	blocks = ["d_store", "d_" + seed.start, "d_sheets"]
	var n := _ask("d_numbers")
	if n < 0: return
	blocks.append_array([["d_adding", "d_wish"][n], "d_tomorrow", "d_foil"])
	var r := _ask("d_room")
	if r < 0: return
	blocks.append_array([["d_ramen", "d_tape"][r], "d_thursday", "d_bench"])
	var lunch := _ask("d_lunch")
	if lunch < 0: return
	blocks.append_array([["d_sleep", "d_try"][lunch], "d_list"])
	if seed.fee == "agreed": blocks.append("d_credit")
	blocks.append_array(["d_shade", "d_signature"])
	var answer := _ask("d_answer")
	if answer < 0: return
	if answer == 1:
		blocks.append_array(["d_silence", "d_terminal"])
		if seed.fee == "agreed": blocks.append("d_refund")
		blocks.append("d_departure")
		if seed.fee == "agreed":
			blocks.append("d_wallet")
			cost = 500
		flags = {"arc_daeun_fork_seen":true, "arc_daeun_fork_receipt_seen":true, "daeun_let_her_go":true}
		return
	blocks.append_array(["d_rules", "d_told" if seed.story else "d_untold", "d_pen", "d_phone"])
	var visit := _ask("d_saturday")
	if visit < 0: return
	blocks.append(["d_flat", "d_hometown"][visit])
	cost = 18000 * visit
	flags = {"arc_daeun_fork_seen":true, "arc_daeun_fork_receipt_seen":true, "daeun_chose_her":true}


func _hill(left: bool) -> void:
	blocks = ["j_noodles", "j_left" if left else "j_busy", "j_magazine"]
	var place := _ask("j_home")
	if place < 0: return
	blocks.append_array([["j_window", "j_wall"][place], "j_sunday", "j_hill", "j_line"])
	var ask := _ask("j_ask")
	if ask < 0: return
	blocks.append_array([["j_not_asking", "j_timing"][ask], "j_heels"])
	var shoe := _ask("j_slipper")
	if shoe < 0: return
	blocks.append_array([["j_borrow", "j_when"][shoe], "j_return"])


func _noodles() -> void:
	blocks = ["j_two", "j_two_weeks"]
	var guest := _ask("j_guest")
	if guest < 0: return
	blocks.append_array([["j_customer", "j_cover"][guest], "j_circle"])
	flags = {"arc_jiyeon_offer_seen":true, "arc_jiyeon_03b_seen":true,
		"arc_jiyeon_real_reason_seen":true, "jiyeon_real_talk":true}
	cost = 12000


func _stall() -> void:
	blocks = ["d_pancake"]
	var reply := _ask("d_stall")
	if reply < 0: return
	blocks.append_array([["d_button", "d_visit"][reply], "d_ask"])
	var future := _ask("d_future")
	if future < 0: return
	flags = {"arc_daeun_03b_seen":true, "arc_daeun_04b_seen":true}
	if future == 0:
		blocks.append_array(["d_yes", "d_first_kiss", "d_number", "d_blanket"])
		flags.merge({"arc_daeun_first_kiss_seen":true, "arc_daeun_04_seen":true, "daeun_together_path":true,
			"daeun_close_bond":true, "daeun_romance_started":true})
	else:
		blocks.append("d_friend")
		flags["daeun_uncertain"] = true


func _exam(daeun: String, asked: bool) -> void:
	if daeun == "lovers":
		blocks = ["j_other_night", "j_other_gate"]
		var response := _ask("j_tell")
		if response < 0: return
		blocks.append_array([["j_sorry", "j_test"][response], "j_wave"])
		return
	blocks = ["j_evening"]
	if daeun == "left": blocks.append("j_bus")
	var sms := _ask("j_text")
	if sms < 0: return
	blocks.append_array([["j_alarms", "j_later"][sms], "j_morning", "j_afternoon"])
	if daeun == "left": blocks.append("j_departure")
	if daeun == "friend": blocks.append("j_friend")
	if asked: blocks.append("j_asked")
	blocks.append("j_choose")
	var answer := _ask("j_answer")
	if answer < 0: return
	blocks.append(["j_accept", "j_decline"][answer])
	if answer == 0:
		flags["jiyeon_romance_started"] = true
		flags["jiyeon_exam_accepted"] = true
		flags["arc_jiyeon_first_kiss_seen"] = true


static func _valid(s: Variant, size: int) -> bool:
	return s is String and s.length() == size and s.replace("1", "").replace("0", "").is_empty()


# prior holds completed answers by day. No answer to a question and never
# having that encounter are distinct. Only allow the next unanswered day.
func show(seed: Dictionary, prior: Dictionary, day: String, answer: String) -> bool:
	blocks = []
	question = ""
	flags = {}
	cost = 0
	if day not in DAYS or answer.length() > 5 or not _valid(answer, answer.length()):
		return false
	_start = 0
	_answers = answer
	var daeun := "skip"
	var asked := false
	var finished := 0
	for item: String in DAYS:
		var count := 0
		match item:
			"sep":
				if not seed.start.is_empty():
					count = 5
					var past: Variant = prior.get(item)
					if _valid(past, 4) and past[3] == "1": count = 4
			"w85": count = 3 if seed.friday else 0
			"w86": count = 1 if seed.friday else 0
			"w87": count = 2 if daeun == "stayed" else 0
			"w88": count = (1 if daeun == "lovers" else 2) if seed.friday else 0
			"nov":
				if seed.friday and (daeun == "lovers" or prior.w88[1] == "1"):
					if day != item or prior.size() != finished or not answer.is_empty(): return false
					flags["autumn_package_seen"] = true
					blocks = ["j_package"]
					if daeun == "lovers": blocks.append("j_read_together")
					return true
		if count == 0:
			if item == day: return false
			continue
		if item == day:
			if prior.size() != finished: return false
			match day:
				"sep": _store(seed)
				"w85": _hill(daeun == "left")
				"w86": _noodles()
				"w87": _stall()
				"w88": _exam(daeun, asked)
			if _answers.is_empty(): return true
			blocks = []
			flags = {}
			cost = 0
			return false
		var earlier: Variant = prior.get(item)
		if not _valid(earlier, count): return false
		finished += 1
		match item:
			"sep":
				if count == 5 and earlier[3] != "0": return false
				daeun = "left" if count == 4 else "stayed"
			"w85": asked = earlier[1] == "1"
			"w87": daeun = "lovers" if earlier[1] == "0" else "friend"
	return false


# These keys bind receipts to their event. The calendar remains the owner of dates.
const SCENES := {
	"sep":"arc_y2_autumn_store", "w85":"arc_y2_autumn_hill",
	"w86":"arc_y2_autumn_guest", "w87":"arc_y2_autumn_stall",
	"w88":"arc_y2_autumn_exam", "nov":"arc_y2_autumn_package",
}


static func _witness(seen: Dictionary, row: Variant, at: String) -> bool:
	if not row is Dictionary:
		return true
	var day: Variant = SCENES.find_key(row.get("event_id"))
	if day == null:
		return not row.has("autumn_answers")
	var turn: Variant = row.get("turn")
	var index: Variant = row.get("choice_index")
	var answers: Variant = row.get("autumn_answers")
	if typeof(turn) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(turn) \
			or turn != int(turn) or turn < 81 or turn > 92 or turn > GameState.turn \
			or (at != "" and at != str(int(turn))) or not answers is String \
			or typeof(index) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(index) or index != 0:
		return false
	if not valid_receipt(row.event_id, int(turn), answers):
		return false
	var item := [int(turn), answers, int(index)]
	if seen.has(day):
		return seen[day] == item
	seen[day] = item
	return true


# A missing answer is different from a completed page with no question.
# Event log appears at payment. Read receipts appear at closing the result.
func committed(seed: Dictionary) -> Variant:
	var found := {}
	var book: Variant = GameState.flags.get(FLOW.STATE_KEY, {})
	if not book is Dictionary:
		return null
	var reads: Variant = book.get("read_receipts", {})
	if not reads is Dictionary:
		return null
	for week in reads:
		var pages: Variant = reads[week]
		if not pages is Array: return null
		for page in pages:
			if not _witness(found, page, str(week)): return null
	for page in GameState.event_log:
		if not _witness(found, page, ""): return null
	var resolved := {}
	var last := 0
	for day: String in DAYS:
		if not found.has(day): continue
		var prior: Array = found[day]
		if prior[0] <= last or not show(seed, resolved, day, prior[1]) or not question.is_empty():
			return null
		last = prior[0]
		resolved[day] = prior[1]
	return resolved


func _mark_answer(day: String) -> void:
	match day:
		"sep":
			flags["autumn_store_seen"] = true
			if flags.get("daeun_chose_her", false):
				flags["autumn_store_stayed"] = true
		"w85": flags["autumn_hill_seen"] = true
		"w86": flags["autumn_guest_seen"] = true
		"w88": flags["autumn_exam_seen"] = true


# On reload, regenerate the change from paid answers, never a supplied amount.
func settlement(day: String, answer: String) -> Dictionary:
	var seed: Dictionary = origin()
	var prior: Variant = committed(seed)
	if prior == null or prior.has(day) or not show(seed, prior, day, answer) or not question.is_empty():
		return {}
	if day == "sep" and cost == 18000 and GameState.money < cost:
		return {}
	_mark_answer(day)
	return {"effects":{"money":-cost}, "flags":flags.keys()}


# Only answer strings survive a save. Rebuild text and speakers after a
# language change. Use the receipt, not the wallet or current partner, for
# a result that has already been paid for.
var words: Dictionary = preload("res://locale/autumn_meetings.json").data
var voices: Dictionary = preload("res://content/meta/autumn_speakers.json").data


func _passage(keys: Array, lang: String) -> Dictionary:
	var lines := PackedStringArray()
	var pages := []
	for id: String in keys:
		if not words.has(id) or not voices.has(id):
			return {}
		var actors: Array = voices[id]
		var text: String = words[id].get(lang, "")
		var body := text.split("\n\n", false)
		if body.size() != actors.size() or body.is_empty():
			return {}
		for index in body.size():
			pages.append([id, index, actors[index]])
		lines.append(text)
	return {"text": "\n\n".join(lines), "pages": pages}


# An answered line belongs to history. It must not appear a second time in
# the following paragraph. The November package has only a continue action.
func page(seed: Dictionary, prior: Dictionary, day: String, path: String, lang: String) -> Dictionary:
	if not show(seed, prior, day, path):
		return {}
	if question == "" and day != "nov":
		return {}
	var passage := _passage(_suffix(), lang)
	if passage.is_empty() or passage.pages.is_empty():
		return {}
	var header: Dictionary = DataRegistry.find_event(SCENES[day])
	var scene: Dictionary = {"id":SCENES[day], "title":header.get("title", ""), "autumn_answers":path, "description":passage.text,
		"autumn_pages":passage.pages, "autumn_question":question, "choices":[]}
	var opening := preload("res://systems/AutumnStage.gd").cut(scene, -1, 0)
	if opening.is_empty():
		return {}
	scene.background = "current_housing" if opening.ambience == "current_housing" else opening.background
	if day == "nov":
		scene.choices.append({"text":words.continue_label[lang]})
		return scene
	for i in 2:
		var label: String = words.get(question + str(i), {}).get(lang, "")
		if label.is_empty():
			return {}
		var option := {"text":label, "choice_kind":"expression", "scene_prompt":true}
		if question == "d_saturday" and i == 1:
			option.autumn_fare = 18000
			option.conditions = {"min_money":option.autumn_fare}
		scene.choices.append(option)
	return scene


# The two existing gallery slots keep their old recordings. New encounters
# use the committed answers from this run, including what was said about Daeun.
const STALL_MEMORY := "arc_daeun_first_kiss"
const GATE_MEMORY := "arc_jiyeon_first_kiss"


func remember(id: String, line: Array) -> bool:
	var stall := id == SCENES.w87
	if stall:
		if line[0] != "d_first_kiss" or line[1] != 5:
			return false
	elif id != SCENES.w88 or line[0] != "j_accept" or line[1] != 0:
		return false
	var root := STALL_MEMORY if stall else GATE_MEMORY
	var day := "w87" if stall else "w88"
	var answers: Variant = committed(origin())
	if answers == null or not answers.has(day) or answers[day] not in ["00", "10"]:
		return false
	if current_read(id).is_empty():
		return false
	var details := {"answer":answers[day]}
	if not stall:
		details["asked"] = answers.w85[1] == "1"
		details["daeun"] = "friend" if answers.has("w87") else ("left" if answers.has("sep") else "skip")
	return MetaProgression.record_scene_replay_pair(root, {
		"scene_id":root, "schema":MetaProgression.SCENE_REPLAY_SCHEMA,
		"player_name":GameState.player_name, "housing":GameState.housing,
		"turn":GameState.turn, "moral_tint":GameState.moral_tint, "autumn":details,
	})


# Rebuild just the witnessed exchange in the menu language. Answers are
# spoken in place. Continuing cannot open a different branch or settle again.
func replay(snapshot: Dictionary, lang: String) -> Dictionary:
	var root: String = snapshot.scene_id
	var details: Dictionary = snapshot.autumn
	_answers = details.answer
	if root == STALL_MEMORY:
		_stall()
	elif root == GATE_MEMORY:
		_exam(details.daeun, details.asked)
	else:
		return {}
	var passage := _passage(blocks, lang)
	if passage.is_empty() or not _answers.is_empty() or not question.is_empty():
		return {}
	return {"id":root, "description":passage.text, "autumn_pages":passage.pages,
		"background":"pojangmacha" if root == STALL_MEMORY else "current_housing",
		"choices":[{"text":words.continue_label[lang]}]}


func _suffix() -> Array:
	return blocks.slice(_start)


func _finish(scene: Dictionary, seed: Dictionary, prior: Dictionary, day: String,
		ticket: String, index: int, lang: String) -> Dictionary:
	if not show(seed, prior, day, ticket) or question != "":
		return {}
	_mark_answer(day)
	var option := {"text":scene.choices[index].text, "effects":{"money":-cost}, "flags":flags.keys()}
	if day != "nov":
		var result := _passage(_suffix(), lang)
		if result.is_empty() or result.pages.is_empty():
			return {}
		option.result_text = result.text
		scene.autumn_result_pages = result.pages
	scene.choices = [option]
	scene.autumn_answers = ticket
	return scene


# Resolve the current press from persisted answers. A caller cannot inject
# an amount or a different response via a translated button.
func advance(event: Dictionary, index: int, lang: String) -> Dictionary:
	var day: Variant = SCENES.find_key(event.get("id"))
	var path: Variant = event.get("autumn_answers")
	if day == null or not path is String or index < 0 or index > 1:
		return {}
	var seed := origin()
	var prior: Variant = committed(seed)
	if prior == null or prior.has(day):
		return {}
	var scene := page(seed, prior, day, path, lang)
	if scene.is_empty() or index >= scene.choices.size():
		return {}
	var option: Dictionary = scene.choices[index]
	if option.has("autumn_fare") and GameState.money < option.autumn_fare:
		return {}
	var ticket: String = "" if day == "nov" else path + str(index)
	if not show(seed, prior, day, ticket):
		return {}
	if question != "":
		return page(seed, prior, day, ticket, lang)
	return _finish(scene, seed, prior, day, ticket, index, lang)


func resume(id: String, context: Dictionary, result: bool, lang: String) -> Dictionary:
	var day: Variant = SCENES.find_key(id)
	if day == null or context.get("event_id", context.get("id", id)) != id:
		return {}
	var seed := origin()
	var earlier: Variant = committed(seed)
	if earlier == null:
		return {}
	if not result:
		if earlier.has(day):
			return {}
		var path: Variant = context.get("autumn_answers", "")
		if not path is String:
			return {}
		return page(seed, earlier, day, path, lang)
	if not earlier.has(day) or day == "nov":
		return {}
	var paid: String = earlier[day]
	if context.get("autumn_answers") != paid:
		return {}
	var prior := {}
	for key in DAYS:
		if key == day:
			break
		if earlier.has(key):
			prior[key] = earlier[key]
	var scene := page(seed, prior, day, paid.left(-1), lang)
	if scene.is_empty():
		return {}
	return _finish(scene, seed, prior, day, paid, int(paid[-1]), lang)


# Result payloads contain only one authored option at index zero. The
# answer string preserves the actual button that was selected.
func can_commit(event: Dictionary, choice: Dictionary, lang: String) -> bool:
	var day: Variant = SCENES.find_key(event.get("id"))
	var ticket: Variant = event.get("autumn_answers")
	if day == null or not ticket is String or event.get("choices") != [choice]:
		return false
	if day == "nov":
		if ticket != "":
			return false
	elif ticket == "" or ticket.length() > 5 or not _valid(ticket, ticket.length()):
		return false
	var path: String = "" if day == "nov" else ticket.left(-1)
	var index: int = 0 if day == "nov" else int(ticket[-1])
	var chain: Dictionary = FLOW.snapshot().get("chain", {})
	var queue: Array = chain.get("pending_event_ids", [])
	if queue.is_empty() or queue[0] != event.id or chain.get("turn") != GameState.turn:
		return false
	if not valid_receipt(event.id, GameState.turn, ticket):
		return false
	var source := {"id":event.id, "autumn_answers":path}
	var rebuilt := advance(source, index, lang)
	return not rebuilt.is_empty() and rebuilt.choices == [choice] and not choice.has("scene_prompt")


# Both closed_results and read_receipts must receive the same answer.
# Refuse to manufacture a read from an unconfirmed button, or to take
# a previous week's result for a new question.
func current_read(id: String) -> Dictionary:
	var day: Variant = SCENES.find_key(id)
	if day == null:
		return {}
	var found := {}
	for row in GameState.event_log:
		if not row is Dictionary or row.get("event_id") != id:
			continue
		if not found.is_empty() or row.get("turn") != GameState.turn:
			return {}
		found = row
	if found.is_empty():
		return {}
	var full: Variant = committed(origin())
	if full == null or not full.has(day) or full[day] != found.get("autumn_answers"):
		return {}
	return {"autumn_answers":full[day]}

# Even after older log entries age out, keep the actual day and final answer
# shape bound to the same scene. Choice zero alone is not proof of a meeting.
static func valid_receipt(id: String, at: int, ticket: Variant) -> bool:
	if not ticket is String or ticket.length() > 5 or not _valid(ticket, ticket.length()):
		return false
	var day: Variant = SCENES.find_key(id)
	if day == null:
		return false
	var rows: Array = SCHEDULE.TABLE.data.slots.autumn_meetings
	for row in rows:
		if row.id != id:
			continue
		if at < row.weeks[0] or at > row.weeks[1]:
			return false
		match day:
			"sep": return ticket.length() in [4, 5] and (ticket[3] == "1") == (ticket.length() == 4)
			"w85": return ticket.length() == 3
			"w86": return ticket.length() == 1
			"w87": return ticket.length() == 2
			"w88": return ticket.length() in [1, 2]
			"nov": return ticket.is_empty()
	return false


func due(week: int, after_age: bool = false) -> String:
	var id := SCHEDULE.pick("autumn_meetings", week, GameState.flags)
	if id.is_empty():
		return ""
	if id == SCENES.w87 and not after_age:
		for item in GameState.deferred_events:
			if item is Dictionary and item.get("event_id") == AGE and item.get("trigger_turn") == week:
				return ""
	var seed := origin()
	var paid: Variant = committed(seed)
	var day: String = SCENES.find_key(id)
	if paid == null or paid.has(day):
		return ""
	if day == "w85" and not paid.has("sep") and GameState.flags.get("arc_daeun_fork_seen", false):
		return ""
	if not show(seed, paid, day, ""):
		return ""
	return id if question != "" or day == "nov" else ""


# An old result that was already on screen will never pass through apply_choice.
# It must close with precisely its original follow-up, even after reloading.
func on_card(chain: Dictionary) -> bool:
	if GameState.flags.get(HANDOFF, false) or chain.get("turn") != GameState.turn:
		return false
	var queued: Variant = chain.get("pending_event_ids")
	return queued is Array and not queued.is_empty() and queued[0] == AGE \
			and due(GameState.turn, true) == SCENES.w87
