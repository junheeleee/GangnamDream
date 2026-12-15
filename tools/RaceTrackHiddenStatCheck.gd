extends Node
## ORDER-840 G1 regression: addiction is a hidden stat. In a full run the
## racetrack HUD and its result warning never print the addiction level as a
## number or gauge; the habit shows in the hands instead. The approved demo
## keeps its gauge.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const TRACK := preload("res://scenes/RaceTrack.gd")

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	var language := str(LocaleManager.language)
	LocaleManager.set_language("ko")
	await _check(true, 82)
	await _check(true, 45)
	await _check(true, 10)
	await _check(false, 82)
	_check_tickets()
	await _check_live_order()
	var source := FileAccess.get_file_as_string("res://scenes/RaceTrack.gd")
	var warn_at := source.find("'딱 한 번만 더'")
	var gate_at := source.rfind("FULL_STORY_FLOW.is_full_run()", warn_at)
	_expect(warn_at > 0 and gate_at > 0 and warn_at - gate_at < 400,
		"the result warning with the addiction number is not gated to the demo")
	GameState.flags.erase(FLOW.STATE_KEY)
	LocaleManager.set_language(language)
	if not _failures.is_empty():
		for failure in _failures:
			push_error("RACETRACK_HIDDEN_STAT_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("RACETRACK_HIDDEN_STAT_CHECK_OK full=3 demo=1 warning_gate=1")
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _check(full_run: bool, addiction: int) -> void:
	GameState.start_new_game()
	GameState.flags.erase(FLOW.STATE_KEY)
	if full_run:
		GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.addiction_tendency = addiction
	var track: Control = TRACK.new()
	add_child(track)
	await get_tree().process_frame
	track.call("_refresh_top")
	var hud: String = str((track.get("_hud") as RichTextLabel).text)
	if full_run:
		_expect(not hud.contains("중독") and not hud.contains("/100") and not hud.contains("▰"),
			"full run addiction %d shows a gauge: %s" % [addiction, hud])
		_expect(hud.contains("손가락") == (addiction >= 40 and addiction < 70),
			"addiction %d hand line mismatch: %s" % [addiction, hud])
	else:
		_expect(hud.contains("%d/100" % addiction), "the demo lost its gauge: %s" % hud)
	track.queue_free()
	await get_tree().process_frame


# Exercise the actual race presenter. Gate numbers, ticket slots and current
# places are deliberately different. A pick below third must remain visible.
func _check_live_order() -> void:
	var track := TRACK.new()
	add_child(track)
	await get_tree().process_frame
	for count in [5, 6, 7]:
		var horses := []
		for idx in count:
			horses.append({"rid": idx + 10, "name": "H%d" % idx})
		track._race = {"horses": horses}
		track._finish = horses.duplicate()
		track._finish.reverse()
		var expected := range(count)
		expected.reverse()
		for bet in TRACK.BET_PICKS.size():
			track._bet_type = bet
			track._picks = [count - 1, 0, 3].slice(0, TRACK.BET_PICKS[bet])
			var ticket := track._picks.duplicate()
			var accents := []
			for idx in ticket:
				_expect(track._bib(idx) == "#%d" % (idx + 1), "badge number came from rank")
				var ink := track._ticket_color(idx)
				_expect(not accents.has(ink), "duplicate ticket colours")
				accents.append(ink)
			_expect(not accents.has(track._ticket_color(2)), "unselected horse has a ticket badge")
			track._rng.seed = count * 10 + bet
			for trial in 8:
				track._prepare_runners()
				track._race_t = 0.0
				_expect(track._live_order(horses) == range(count), "finish leaked at the gate")
				for moment in [1.6, 3.31, track._race_dur + 0.2]:
					track._race_t = moment
					var order := track._live_order(horses)
					_expect(order.size() == count and order[0] == track._current_display_leader(), "live field or leader mismatch")
					for slot in ticket.size():
						var idx: int = ticket[slot]
						_expect(idx in order and track._ticket_color(idx) == accents[slot], "lost ticket marker")
				_expect(track._live_order(horses) == expected, "live and settled positions differ")
				_expect(track._picks == ticket, "live order rewrote the ticket")
	track.queue_free()
	await get_tree().process_frame

func _check_tickets() -> void:
	const RACE := preload("res://systems/HorseRace.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 840
	for iteration in 96:
		var race := RACE.generate_race(rng, 50.0)
		var result := RACE.simulate(race, rng)
		var a: int = race.horses.find(result[0])
		var b: int = race.horses.find(result[1])
		var c: int = race.horses.find(result[2])
		var prices := [float(race.horses[a].odds), RACE.place_odds(race, b),
			RACE.quinella_odds(race, b, a), RACE.trifecta_odds(race, a, b, c)]
		var awards := [RACE.payout_win(race, a, 10000, result), RACE.payout_place(race, b, 10000, result),
			RACE.payout_quinella(race, b, a, 10000, result), RACE.payout_trifecta(race, a, b, c, 10000, result)]
		for i in 4:
			_expect(awards[i] == roundi(float("%.1f" % prices[i]) * 10000), "ticket differs from displayed odds %d" % i)
		_expect(RACE.payout_win(race, b, 10000, result) == 0 and RACE.payout_place(race, c, 10000, result) == 0
			and RACE.payout_quinella(race, a, a, 10000, result) == 0
			and RACE.payout_trifecta(race, b, a, c, 10000, result) == 0, "invalid or losing ticket paid")
	print("RACE_TICKET_WITNESS races=96 quotes=384 misses=384")
