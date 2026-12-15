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
	_check_pace()
	_check_bunched_markers()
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
			var silks := []
			for number in count:
				var visible := track._silk(number)
				_expect(not silks.has(visible), "two horses share the same colour")
				silks.append(visible)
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

# Matched cards and a separate control RNG. No strategy sees the private
# effective strength, incident, inside tip, splits or RNG state.
func _check_pace() -> void:
	var rng := RandomNumberGenerator.new()
	var control := RandomNumberGenerator.new()
	var count := 12000 if OS.has_environment("RACE_STUDY") else 250
	var seed_start := int(OS.get_environment("STUDY_SEED")) if OS.has_environment("STUDY_SEED") else 840000
	control.seed = seed_start * 17
	var learned := {}
	var followed := {}
	var wins := [0, 0, 0, 0, 0, 0, 0]
	var net := [0, 0, 0, 0, 0, 0, 0]
	var leader_wins := [0, 0]
	var styles := [0, 0]
	var last_rallies := 0
	var incidents := 0
	var divergent := 0
	var world := {}
	var oval := TRACK.Oval.new()
	for i in count:
		if i % 60 == 0:
			world.clear()
			learned.clear()
			followed.clear()
			rng.seed = seed_start + i
		var card := TRACK.HW.make_card(world, rng, 55, 1 + 4 * (i % 60))
		var horses: Array = card.horses
		var front := 0
		for horse in horses:
			front += int(horse.style == 0)
		var pace := TRACK.HW.pace_pressure(card.distance, front, card.weather in ["wind", "squall"], card.weather in ["rain", "squall"])
		var prices := []
		var plain := []
		var adjusted := []
		var value := []
		var watched := []
		var single := []
		var going := float(card.track_i) - 1.0
		for horse in horses:
			var form := {}
			for key in ["star_class", "star_dist", "star_cond", "star_jockey", "specialty", "condition", "age", "burst", "style"]:
				form[key] = horse[key]
			var score := TRACK.HW.public_read(form, pace)
			prices.append(float(horse.odds))
			plain.append(TRACK.HW.public_read(form, 0.0))
			adjusted.append(score)
			value.append(score * horse.odds)
			# Only what a player could recall from an earlier running of this horse.
			var line := float(learned.get(horse.name, 0.0))
			watched.append(score * (1.0 - 0.21 * going * line))
			single.append(score * (1.0 - 0.21 * going * float(followed.get(horse.name, 0.0))))
		var picks := [control.randi_range(0, horses.size() - 1), prices.find(prices.min()), plain.find(plain.max()),
			adjusted.find(adjusted.max()), value.find(value.max()), watched.find(watched.max()), single.find(single.max())]
		divergent += int(picks[2] != picks[3])
		var finish := TRACK.HR.simulate(card, rng)
		var first: Dictionary = finish.front()
		var leader: int = first.style
		styles[leader] += 1
		var early := 1
		var prev := -1.0
		for runner in finish:
			_expect(float(runner._ftime) > prev, "non-forward clock")
			prev = runner._ftime
			for segment in range(1, runner.splits.size()):
				_expect(runner.splits[segment] > runner.splits[segment-1], "non-monotone section")
			early += int(runner.splits[1] < first.splits[1])
			# Use the same projected turn-in as the live camera, after betting closes.
			learned[runner.name] = signf(TRACK.HR.bend_line(runner, 600.0))
		var focus_name: String = horses[picks[6]].name
		followed[focus_name] = learned[focus_name]
		leader_wins[leader] += int(early == 1)
		last_rallies += int(early == horses.size())
		incidents += int(card.affected >= 0)
		for k in picks.size():
			var paid := int(TRACK.HR.payout_win(card, picks[k], 10000, finish))
			wins[k] += int(paid > 0)
			net[k] += paid - 10000
		oval.configure(Rect2(0, 0, 880, 590), card.distance)
		_expect(oval.point(0).is_equal_approx(oval.point(oval.lap)), "course does not close")
		_expect(TRACK.HR.progress(first, 0.0) == 0 and TRACK.HR.progress(first, first._ftime) == 1.0, "bad timing")
		TRACK.HW.record(world, card, finish, i + 1)
	print("PACE_TRIAL seed=", seed_start, " races=", count, " random/favourite/card/pace/value/watched/single wins=", wins, " net=", net,
		" styles=", styles, " led_at_24pct=", leader_wins, " last_to_first=", last_rallies,
		" incidents=", incidents, " changed_picks=", divergent)
	_expect(leader_wins[0] * styles[1] > leader_wins[1] * styles[0], "early pace is identical for both styles")
	if count >= 10000:
		_expect(wins[3] > wins[0] and wins[3] > wins[2] and net[4] > net[0], "reading the card did not improve on blind play")
		_expect(wins[5] > wins[3] and wins[6] > wins[3], "previous running lines no longer help")

# Every ordered triple can be chosen. At the gate and the line all
# runners can be level, so use an entire field abreast around both laps.
func _check_bunched_markers() -> void:
	var oval := TRACK.Oval.new()
	var cases := 0
	for distance in [1600, 2000]:
		oval.configure(Rect2(20, 16, 890, 595), distance)
		for m in range(0, int(oval.lap), 50):
			var spots := PackedVector2Array()
			var tails := PackedVector2Array()
			for i in 7:
				var lane := oval.band * ((2.0 * i + 1.0) / 7.0 - 1.0)
				var pos := oval.point(m, lane)
				spots.append(pos)
				tails.append(pos - (oval.point(m - 1, lane) - oval.point(m + 1, lane)).normalized() * 23.56)
			for a in 7:
				for b in 7:
					for c in 7:
						if a == b or b == c or a == c:
							continue
						var ticket := [a, b, c]
						var reach := Vector2(oval.half + 10, oval.radius - oval.band - 16)
						var blocked: Array[Rect2] = [Rect2(oval.mid - reach, reach * 2)]
						for i in 7:
							if i not in ticket:
								blocked.append(Rect2(tails[i] - Vector2.ONE * 9, Vector2.ONE * 18))
						var tags := oval.marker_positions(ticket, spots, blocked)
						_expect(tags.size() == 3, "missing bunched marker")
						for idx in tags:
							var box := Rect2(tags[idx] - Vector2(24, 15), Vector2(48, 30))
							_expect(oval.view.encloses(box), "off-screen bib")
							for other in blocked:
								_expect(not box.intersects(other), "overlapping bib")
							blocked.append(box)
						cases += 1
	print("RACE_BIB_WITNESS cases=", cases)
