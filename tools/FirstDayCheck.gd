extends Node
## Test prepared weeks, all endings and restoration, separately from full campaigns.
const F := preload("res://systems/FullStoryFlow.gd")
const A := preload("res://systems/FirstDay.gd")
var seen := {}
var prefixes := {}
var failure := ""
var settled := 0


func _ready() -> void:
	if not OS.get_user_data_dir().get_file().begins_with("GangnamDream_StoryNameplateQA_"):
		get_tree().quit(1)
		return
	call_deferred("_run")


func _prepare() -> bool:
	GameState.start_new_game()
	if not F.initialize_fresh_run(): return false
	var fixture := preload("res://tools/ManualSaveCheck.gd").new()
	fixture._purchase_prepared_reader(GameState.serialize().duplicate(true))
	var snapshot: Dictionary = GameState.serialize().duplicate(true)
	for w in [193,194,195,196,197,210]:
		fixture._production_prepared_owner(snapshot,w)
		prefixes[w] = GameState.serialize().duplicate(true)
	var ok: bool = fixture._failures.is_empty()
	failure = str(fixture._failures)
	fixture.free()
	return ok


func _at(w: int, lang: String) -> void:
	GameState.load_from_dict(prefixes[w].duplicate(true))
	LocaleManager.language = lang
	GameState.money = 1000000
	GameState.housing = "gosiwon"


func _locker_path(variant: int) -> void:
	var reads: Dictionary = GameState.flags[F.STATE_KEY].read_receipts
	for row in GameState.event_log:
		if row.event_id == A.LOCKER.OFFER:
			row.locker_step = "room" if variant == 0 else "station"
	if variant < 2: return
	GameState.flags.lent_account = true
	GameState.flags.erase("kept_clean_hands")
	for key in ["4","8"]:
		var receipt: Dictionary = reads[key][0]
		var index := 1 if key == "4" else variant-2
		var id := A.LOCKER.OFFER if key == "4" else A.LOCKER.BANK
		for entry in [receipt,receipt.applied_tuple,GameState.event_log[int(receipt.applied_sequence)-1]]:
			entry.event_id = id
			entry.choice_index = index


func _answer(id: String, path: Array, expected: int, includes := "", excludes := "") -> bool:
	var lang := LocaleManager.language
	failure = "%s %s %s opening" % [lang,id,path]
	var raw: Dictionary = DataRegistry.find_event(id)
	var current := A.resume(raw,{},false,lang)
	var script := PackedStringArray()
	for step in path:
		failure += " step%d" % step
		if current.is_empty() or step >= current.choices.size(): return false
		script.append(current.description)
		_cover(current.family_pages)
		var at: int = current.first_day.path.length()
		var number: int = [[21,25],[50,52],[63,72],[85,87]][at][step]
		if at == 2 and GameState.money < A.MEAL + A.LOAN:
			if current.choices.size() != 1: return false
			var frame := preload("res://scenes/StoryMode.gd").new()
			frame._current = current
			var skip: int = frame._direct_continue_choice_index()
			frame.free()
			if skip != -1: return false
			number = 72
		if current.choices[step].text != A.line(number,lang): return false
		seen[number] = true
		var saved := {"event_id":id,"first_day":current.first_day}
		var reloaded := A.resume(raw,JSON.parse_string(JSON.stringify(saved)),false,lang)
		if reloaded != current:
			failure += " reload %s %s" % [current.first_day,reloaded.get("first_day","absent")]
			return false
		current = A.advance(current,step,lang)
	failure += " answer"
	if current.get("first_day_choice") != expected: return false
	var choice: Dictionary = current.choices[expected]
	if choice.has("follow_up_event"): return false
	script.append(choice.result_text)
	_cover(current.family_result_pages)
	var text := "\n".join(script)
	if includes != "" and not text.contains(includes): return false
	if excludes != "" and text.contains(excludes): return false
	var altered := current.duplicate(true)
	altered.choices[expected].effects = {"money":999}
	if GameState.apply_choice(altered,altered.choices[expected]): return false
	failure += " apply"
	EventManager.current_event = current
	if not EventManager.resolve_current_event(expected): return false
	failure += " close"
	if not F.close_result(id,expected) or not F.close_result(id,expected) or not F.valid_session(): return false
	if not F.snapshot().chain.pending_event_ids.is_empty(): return false
	if GameState.apply_choice(current,choice): return false
	var ctx := {"event_id":id,"first_day":current.first_day,"pending_result_choice_index":expected}
	failure += " restore"
	GameState.load_from_dict(JSON.parse_string(JSON.stringify(GameState.serialize())))
	if not F.valid_session() or A.resume(raw,ctx,true,lang) != current: return false
	for other in ["ko","en","ja","zh-CN","zh-TW"]:
		var view := A.resume(raw,ctx,true,other)
		if view.get("family_result_pages") != current.family_result_pages: return false
	ctx.first_day = ctx.first_day.duplicate()
	ctx.first_day.path = "zzz"
	if not A.resume(raw,ctx,true,lang).is_empty(): return false
	settled += 1
	return true



func _cover(rows: Array) -> void:
	for row in rows: seen[int(row[1])] = true


func _checks() -> bool:
	if not _prepare(): return false
	const Y := preload("res://systems/YearFiveFilm.gd")
	for lang in ["ko","en","ja","zh-CN","zh-TW"]:
		for w in [193,197,210]:
			_at(w,lang)
			if A.due() != "" or (w == 210 and Y.first_night(w) != A.ID): return false
		for variant in range(4):
			for loan in range(3):
				for water in range(2):
					var week := 194 + (variant % 3)
					_at(week,lang)
					var cash := A.LOAN + A.MEAL - (1 if loan == 2 else 0)
					GameState.money = cash
					_locker_path(variant)
					if variant in [0,1]:
						GameState.flags.warehouse_basics = {"9" if variant == 0 else "110":{"sorted":3}}
					var roots := [A.ID]
					failure = "W%d entry %s" % [week,lang]
					if A.due() != A.ID:
						print("due fail ",GameState.turn, F.is_full_run(),F.valid_session(),A.FILM.choice_receipt(A.ID))
						return false
					if not F.begin_chain(roots) or not A.owns(A.ID):
						print("begin fail ",F.valid_session(),F.snapshot().chain)
						return false
					var route := [variant % 2,1-water,loan % 2,water]
					var expected := 0 if loan == 0 else 1
					if not _answer(A.ID,route,expected,A.line(43+variant,lang),
							A.line(79 if expected == 0 else 68,lang)): return false
					failure += " funds"
					if GameState.money != cash-A.MEAL-(A.LOAN if expected == 0 else 0): return false
					if A.lent_to_hajin() != (expected == 0) or A.due() != "" or Y.first_night(210) != "": return false
		var m := A._stamp()
		m.locker = "100"
		m.post = true
		m.store = true
		for path in ["","0"]:
			m.path = path
			_cover(A._menu(m,lang).family_pages)
		for n in range(104):
			if n not in [94,101,102] and not seen.has(n):
				failure = "unread line %d" % n
				return false
		seen.clear()
	return true


func _run() -> void:
	if not _checks():
		push_error(failure)
		get_tree().quit(1)
		return
	print("FIRST_DAY_OK ",settled)
	get_tree().quit(0)
