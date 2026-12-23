extends RefCounted
## Resolve at entry and on language changes. Never store a personalized copy
## in DataRegistry: loading another run must restore its own witness and receipt.

const OPENING := "ep4_tuna"
const MEMORY := "callback_daeun_first_kind_memory"


# The earlier scene and this one share the same trigger, choices and rewards.
# Only customers who wrote the serial number can be teased about it.
static func remember(source: Dictionary, flags: Dictionary) -> Dictionary:
	if not flags.get("ep4_spoke", false) and not flags.get("ep4_water", false):
		return source
	const FILM := preload("res://systems/YearOneFilm.gd")
	var event := source.duplicate(true)
	event.title = FILM.line("store_recall_title")
	event.description = FILM.line("store_recall")
	event.choices[0].text = FILM.line("store_recall_answer")
	event.choices[0].result_text = FILM.line("store_recall_result")
	event.choices[1].text = FILM.line("store_recall_other")
	event.choices[1].result_text = FILM.line("store_recall_other_result")
	return event


static func resolve(source: Dictionary, flags: Dictionary) -> Dictionary:
	var event := source.duplicate(true)
	var lines: Dictionary = source.store_lines
	var inserts := {}
	for key: String in lines:
		if not key.contains(":"):
			continue
		var token := key.get_slice(":", 0)
		var flag := key.get_slice(":", 1)
		if flags.get(flag, false) and flag != "default":
			inserts[token] = lines[key]
		elif not inserts.has(token):
			inserts[token] = lines.get(token + ":default", "")
	for token: String in inserts:
		var fragment: String = inserts[token]
		var marker := "[[%s]]" % token
		event.description = _insert(event.description, marker, fragment)
		for choice in event.choices:
			choice.result_text = _insert(choice.result_text, marker, fragment)
	if event.id == OPENING and flags.get("daeun_entered_shop", false):
		# The repeat-play doorway ends inside the shop.
		event.description = event.description.substr(event.description.find("\n\n") + 2)
		event.paragraph_backgrounds = ["convenience_night"]
		event.portrait_reveal_paragraph = 0
		event.cg_reveal_paragraph -= 1
	for choice in event.choices:
		if choice.has("result_exit_at"):
			var pages := []
			pages.resize(int(choice.result_exit_at))
			pages.fill("")
			pages.append(choice.result_exit_background)
			choice.result_paragraph_backgrounds = pages
	return event


static func _insert(source: String, marker: String, fragment: String) -> String:
	return source.replace(marker, fragment).replace("\n\n\n\n", "\n\n").strip_edges()


# More than one voice per paragraph. The time keeps the clerk anonymous
# until the incident report, and follows the walk back to the bus stop.
static func caption(event: Dictionary, index: int, page: int, week: int) -> String:
	# The ninth month ends on W36. A higher-priority story can delay the
	# envelope, in which case the September caption would backdate the visit.
	if event.id == "ep4_envelope" and week > 36:
		return preload("res://systems/YearOneFilm.gd").line("store_autumn")
	if index >= 0 and index < event.choices.size():
		var choice: Dictionary = event.choices[index]
		if choice.has("result_exit_at") and page >= int(choice.result_exit_at):
			return event.store_lines["result_exit_caption_%d" % index]
		if page >= int(choice.get("result_cg_reveal_paragraph", 0)):
			return event.store_lines.get("result_caption_%d" % index, event.store_lines.caption)
	return event.store_lines.caption
