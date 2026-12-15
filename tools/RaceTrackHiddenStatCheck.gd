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
	_check_conditions()
	_check_archive()
	_check_lounge()
	if int(OS.get_environment("PRIVATE_SERIES")) > 0:
		_private_series(int(OS.get_environment("PRIVATE_SERIES")))
	_check_pace()
	if int(OS.get_environment("EQUITY_SERIES")) > 0:
		_equity_series()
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
	var roster := []
	for rid in TRACK.HW.ROSTER_SIZE:
		roster.append({"rid": rid})
	track._race = {"horses": roster}
	var identities := []
	var coats := []
	for gate in roster.size():
		var silk := track._silk(gate)
		_expect(not identities.has(silk), "duplicate roster silk")
		identities.append(silk)
		coats.append(TRACK.Oval.coat(roster[gate], gate))
	roster.reverse()
	for gate in roster.size():
		track._picks = [gate]
		_expect(TRACK.Oval.coat(roster[gate], gate) == coats[roster[gate].rid], "coat changed with gate")
		_expect(track._silk(gate) == identities[roster[gate].rid], "selection or gate changed the rider's silk")
	track._picks.clear()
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
	var world := {}
	for iteration in 192:
		# Keep the original cards as a legacy fallback. Also exercise both
		# pools on real recurring runners, including an older history entry.
		var legacy := iteration < 96
		var race := RACE.generate_race(rng, 50.0) if legacy else TRACK.HW.make_card(world, rng, 50.0, iteration)
		for combination in [false, true]:
			var sum := 0.0
			for weight in RACE._pub_probs(race, combination):
				_expect(weight > 0 and weight < 1, "invalid pool probability")
				sum += float(weight)
			_expect(is_equal_approx(sum, 1.0), "unbalanced pool")
		var card := race.duplicate(true)
		var result := RACE.simulate(race, rng)
		if not legacy:
			TRACK.HW.record(world, race, result, iteration)
			if iteration == 96:
				for runner in world.roster:
					if not runner.history.is_empty():
						runner.history[0].erase("bend")
		var a: int = race.horses.find(result[0])
		var b: int = race.horses.find(result[1])
		var c: int = race.horses.find(result[2])
		var prices := [float(card.horses[a].odds), RACE.place_odds(card, b),
			RACE.quinella_odds(card, b, a), RACE.trifecta_odds(card, a, b, c), RACE.exacta_odds(card, a, b)]
		var awards := [RACE.payout_win(race, a, 10000, result), RACE.payout_place(race, b, 10000, result),
			RACE.payout_quinella(race, b, a, 10000, result), RACE.payout_trifecta(race, a, b, c, 10000, result),
			RACE.payout_exacta(race, a, b, 10000, result)]
		for i in prices.size():
			_expect(awards[i] == roundi(float("%.1f" % prices[i]) * 10000), "ticket differs from displayed odds %d" % i)
		_expect(RACE.payout_win(race, b, 10000, result) == 0 and RACE.payout_place(race, c, 10000, result) == 0
			and RACE.payout_quinella(race, a, a, 10000, result) == 0
			and RACE.payout_exacta(race, b, a, 10000, result) == 0
			and RACE.payout_trifecta(race, b, a, c, 10000, result) == 0, "invalid or losing ticket paid")
		_expect(RACE.exacta_odds(card, a, a) == 0 and RACE.exacta_odds(card, -1, b) == 0
			and RACE.exacta_odds(card, a, card.horses.size()) == 0, "invalid exacta")
	print("RACE_TICKET_WITNESS races=192 quotes=960 misses=960")

# Save/load the actual measurements, including the start and the closing
# effort. No rerunning the race to make a highlight reel.
func _check_archive() -> void:
	const Study := TRACK.HW.Study
	var rng := RandomNumberGenerator.new()
	rng.seed = 840331
	var world := {}
	var restored := {}
	var samples := 0
	var reports := {}
	var gates := 0
	for race in 32:
		var card := TRACK.HW.make_card(world, rng, 55, 145 + race)
		var target: int = card.scout_gate
		_expect(target >= 0 and target < card.horses.size(), "staff note outside card")
		reports[card.scout_note] = true
		var clone := card.duplicate(true)
		clone.erase("scout_note")
		clone.erase("scout_gate")
		for runner in clone.horses:
			runner.erase("price_band")
		var other := RandomNumberGenerator.new()
		other.state = rng.state
		var ghost := TRACK.HR.simulate(clone, other)
		var finish := TRACK.HR.simulate(card, rng)
		for gate in card.horses.size():
			clone.horses[gate].price_band = card.horses[gate].price_band
		_expect(finish == ghost and rng.state == other.state, "lounge info affected racing")
		TRACK.HW.record(world, card, finish, 145 + race)
		restored = JSON.parse_string(JSON.stringify(world))
		for i in card.horses.size():
			var h: Dictionary = card.horses[i]
			var hist: Array = restored.roster[h.rid].history
			_expect(hist.size() <= TRACK.HW.HIST_KEEP, "archive not bounded")
			var row: Dictionary = hist[0]
			var film := Study.film_for(row)
			_expect(not film.is_empty() and int(film.gate) == i and Study.going(row) == card.track_i, "replay identity lost")
			if film.is_empty():
				continue
			_expect(not film.has("effective") and not film.has("live"), "private model stored in replay")
			var t := Study.seek(film, int(row.dist), 850)
			_expect(absf(row.dist * (1.0 - TRACK.HR.progress(film, t)) - 850) < 0.01, "camera not synchronised")
			for n in 41:
				var at: float = h._ftime * n / 40.0
				var actual := TRACK.HR.progress(h, at)
				var replay := TRACK.HR.progress(film, at)
				_expect(absf(actual-replay) < 0.00001, "archive changed the run")
				var m: float = row.dist * (1.0-actual)
				_expect(is_equal_approx(TRACK.HR.bend_line(film, m), TRACK.HR.bend_line(h, m)), "bend changed")
				samples += 1
			gates += 1
	var old := {"track": "Wet", "pos": 2, "dist": 1400, "n": 5}
	_expect(Study.film_for(old).is_empty() and Study.finishes([old], 2) == PackedStringArray(["2"]), "legacy record lost")
	var past: Dictionary = restored.roster[0].history[0]
	_expect(Study.comparable([old, past], Study.going(past)) == 1, "playable record not preferred")
	var invalid := past.duplicate(true)
	invalid.film.splits[1] = 0
	_expect(Study.film_for(invalid).is_empty(), "damaged timing read as live")
	_expect(reports.has("loose") and reports.has("stiff"), "one-sided scout")
	print("RACE_STUDY_WITNESS gates=", gates, " samples=", samples, " archive_bytes=", JSON.stringify(restored).to_utf8_buffer().size())


# The weather and field decide the bend before sale. Animation between
# timing marks must stay monotone at every speed, even in a close pair.
func _check_conditions() -> void:
	const HR := TRACK.HR
	var rng := RandomNumberGenerator.new()
	rng.seed = 25840
	var world := {}
	var buckets := [0, 0, 0, 0]
	var pairs := 0
	var checked := 0
	for turn in 192:
		var card := TRACK.HW.make_card(world, rng, 55, turn + 1)
		var wind: bool = card.weather in ["squall", "wind"]
		var crowded: bool = card.front >= 3
		var wet: bool = card.track_i == 2
		var hard := wet and (wind or crowded)
		_expect(card.testing_bend == hard, "wet-bend warning disagrees with field")
		if wet:
			buckets[int(wind) + 2 * int(crowded)] += 1
		var finish := HR.simulate(card, rng)
		for i in card.horses.size():
			var h: Dictionary = card.horses[i]
			var inside: bool = wet or (card.track_i == 1 and not crowded)
			var cost := (0.009 if hard else 0.0075) * (1 if inside else -1)
			_expect(is_equal_approx(h.turn_cost, -cost if h.rail else cost), "wrong turn cost")
			var last := 0.0
			for n in range(1, 101):
				var position := HR.progress(h, float(h._ftime) * n / 100.0)
				_expect(position > last and position <= 1.0, "runner stopped, reversed or overshot")
				last = position
			for mark in HR.MARKS.size():
				_expect(is_equal_approx(HR.progress(h, h.splits[mark]), HR.MARKS[mark]), "split moved")
			var late := TRACK.Oval._pace(h, card.distance, h._ftime)
			var earlier := TRACK.Oval._pace(h, card.distance, h._ftime - 0.5)
			_expect((late > earlier) == (h.style == 1), "final effort inconsistent with running style")
			checked += 1
			if h.duel_with < 0:
				continue
			var other: Dictionary = card.horses[h.duel_with]
			_expect(absi(h.duel_with - i) == 1 and other.duel_with == i, "unmatched neighbour")
			_expect(absf(h.splits[1] - other.splits[1]) <= 0.03, "pair too far apart")
			_expect(HR.rival(h, h.duel_at - 0.001) == -1 and HR.rival(h, h.duel_at) == h.duel_with
				and HR.rival(h, h.duel_at + h.duel_span) == -1, "duel shown outside encounter")
			var t: float = h.duel_at + h.duel_span * 0.5
			var alone := h.duplicate()
			alone.duel_with = -1
			_expect((HR.progress(h, t) > HR.progress(alone, t)) == h.burst, "incorrect response to rival")
			_expect(HR.progress(h, h._ftime) == HR.progress(alone, h._ftime), "duel changed finish")
			if i < h.duel_with:
				pairs += 1
		TRACK.HW.record(world, card, finish, turn + 1)
	_expect(buckets.min() > 0 and pairs > 0, "missing weather or encounter coverage")
	print("BEND_WITNESS runners=", checked, " pairs=", pairs, " wet/plusWind/plusField/both=", buckets)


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
		var going := TRACK.HW.Study.bend_bias(card.track_i, card.front)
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
							for other in tags:
								if idx < other:
									var cross = Geometry2D.segment_intersects_segment(spots[idx], tags[idx], spots[other], tags[other])
									_expect(cross == null, "crossing bunched marker leads")
							var box := Rect2(tags[idx] - Vector2(24, 15), Vector2(48, 30))
							_expect(oval.view.encloses(box), "off-screen bib")
							for other in blocked:
								_expect(not box.intersects(other), "overlapping bib")
							blocked.append(box)
						cases += 1
	print("RACE_BIB_WITNESS cases=", cases)

# 53 visits of three cards. A comparison of equal-stake opportunities,
# independent of the full-game life simulations, not a source of player cash.
func _equity_series() -> void:
	var paths := ["random", "favorite", "form", "pace", "watch", "single", "odds_line", "price_one", "value", "trust", "skip", "place", "pair", "exacta", "triple"]
	var disputes := {}
	var difficult := [0, 0, 0, 0, 0, 0]
	var count := int(OS.get_environment("EQUITY_SERIES"))
	var seed_start := int(OS.get_environment("STUDY_SEED"))
	var info := float(OS.get_environment("STUDY_SKILL"))
	var rng := RandomNumberGenerator.new()
	var read_rng := RandomNumberGenerator.new()
	var hits := {}
	var total := {}
	var positive := {}
	var tries := {}
	var distribution := {}
	for path in paths:
		hits[path] = 0
		total[path] = 0
		tries[path] = 0
		positive[path] = 0
		distribution[path] = []
	for seed_id in count:
		var world := {}
		var prior := {}
		var followed := {}
		var watched_price := {}
		var earnings := {}
		for path in paths:
			earnings[path] = 0
		rng.seed = seed_start + seed_id
		for n in 159:
			var week := 29 + (n / 3) * 4
			var card := TRACK.HW.make_card(world, rng, info, week)
			var horses: Array = card.horses
			var chosen := {}
			var assessed := []
			var by_value := []
			var by_price := []
			var sum := 0.0
			for h in horses:
				var line := 1.0 - 0.21 * TRACK.HW.Study.bend_bias(card.track_i, card.front) * float(prior.get(h.name, 0))
				var score := TRACK.HW.public_read(h, h.pace_pressure) * line
				by_price.append(line / float(h.odds))
				assessed.append(score)
				by_value.append(score * h.odds)
				sum += score
			var sorted := range(horses.size())
			sorted.sort_custom(func(a: int, b: int): return by_value[a] > by_value[b])
			for path in ["random", "favorite", "form", "pace"]:
				chosen[path] = preload("res://tools/MonthlyMarketRun.gd").study_pick(card, {}, path, hash([seed_id,n]))
			chosen.watch = assessed.find(assessed.max())
			chosen.single = preload("res://tools/MonthlyMarketRun.gd").study_pick(card, followed, "watch", 0)
			chosen.odds_line = by_price.find(by_price.max())
			chosen.price_one = preload("res://tools/MonthlyMarketRun.gd").study_pick(card, watched_price, "price_one", 0)
			chosen.value = sorted[0]
			read_rng.seed = hash([rng.state, "tip"])
			chosen.trust = TRACK.HW.gen_tip(card, read_rng, info, true).target
			var play := float(by_value[sorted[0]]) > sum * 1.20
			var finish := TRACK.HR.simulate(card, rng)
			var winner := horses.find(finish.front())
			# Each comparison counts only disagreements. Include cases in
			# which neither ticket pays, so they stay in the denominator.
			for baseline in ["favorite", "pace"]:
				for method in ["watch", "single", "odds_line", "price_one"]:
					if chosen[baseline] == chosen[method]:
						continue
					var key := "%s/%s" % [baseline, method]
					if not disputes.has(key):
						disputes[key] = [0, 0, 0]
					disputes[key][0] += 1
					disputes[key][1] += int(chosen[baseline] == winner)
					disputes[key][2] += int(chosen[method] == winner)
			if card.testing_bend:
				difficult[0] += 1
				difficult[1] += int(winner == chosen.favorite)
				difficult[2] += int(winner == chosen.price_one)
				if chosen.favorite != chosen.price_one:
					difficult[3] += 1
					difficult[4] += int(winner == chosen.favorite)
					difficult[5] += int(winner == chosen.price_one)
			var a: int = sorted[0]
			var b: int = sorted[1]
			var c: int = sorted[2]
			for path in paths:
				var paid := 0
				match path:
					"skip":
						if not play:
							continue
						paid = int(TRACK.HR.payout_win(card, a, 100000, finish))
					"place":
						paid = int(TRACK.HR.payout_place(card, a, 100000, finish))
					"pair":
						paid = int(TRACK.HR.payout_quinella(card, a, b, 100000, finish))
					"exacta":
						paid = int(TRACK.HR.payout_exacta(card, a, b, 100000, finish))
					"triple":
						paid = int(TRACK.HR.payout_trifecta(card, a, b, c, 100000, finish))
					_:
						paid = int(TRACK.HR.payout_win(card, chosen[path], 100000, finish))
				var change := paid - 100000 - (3000 if path == "trust" else 0)
				earnings[path] += change
				total[path] += change
				hits[path] += int(paid > 0)
				tries[path] += 1
			for horse in horses:
				prior[horse.name] = signf(TRACK.HR.bend_line(horse, 600.0))
			var subject: String = horses[chosen.single].name
			followed[subject] = prior[subject]
			subject = horses[chosen.price_one].name
			watched_price[subject] = prior[subject]
			TRACK.HW.record(world, card, finish, week)
		for path in paths:
			positive[path] += int(earnings[path] > 0)
			distribution[path].append(earnings[path])
	for path in paths:
		distribution[path].sort()
		print("SERIES %s n=%d hit=%.2f roi=%.2f positive=%d/%d p10/50/90=%d/%d/%d" % [
			path, tries[path], 100.0 * hits[path] / maxi(1, tries[path]), float(total[path]) / (1000.0 * maxi(1, tries[path])),
			positive[path], count, distribution[path][count/10], distribution[path][count/2], distribution[path][count*9/10]])

	print("WET_BEND all/favorite/observed, different/favorite/observed ", difficult)
	for key in disputes:
		print("DISAGREE ", key, " races/base/observed ", disputes[key])


# Two rounded quotes, the past replay and today's going are enough.
# No live flag, tip verdict, private racing draw or projected finish here.
func _check_lounge() -> void:
	const Study := TRACK.HW.Study
	_expect(Study.price_band(4.0, 3.4) == "shortened" and Study.price_band(4.0, 3.5) == "steady", "short quote boundary")
	_expect(Study.price_band(4.0, 4.6) == "drifted" and Study.price_band(4.0, 4.5) == "steady", "long quote boundary")
	_expect(Study.price_band(0, 3) == "" and Study.bend_note({}, 2, 0) == "scout", "fabricated debut clue")
	var sample := [{"odds": 2.0, "price_band": "shortened"}, {"odds": 4.2, "price_band": "shortened"},
		{"odds": 3.6, "price_band": "shortened"}, {"odds": 2.2}]
	_expect(Study.challenger(sample, 0, 3) == 2, "failed to exclude selected runner or order support")
	_expect(Study.challenger([sample[0], sample[3]], 0, 1) == 1, "missing course fallback")
	for inside in [true, false]:
		var film := {"rail": inside, "arc_m": 350.0}
		var line := "rail" if inside else "wide"
		for front in [2, 3]:
			_expect(Study.bend_note(film, 1, 600, front) == ("crowd_" if front == 3 else "room_") + line,
				"good track advice ignored the front group")
		for surface in 3:
			_expect(Study.bend_note(film, surface, 601) == "scout", "bend line revealed before passage")
			_expect(Study.bend_note(film, surface, 600) == ["dry_", "level_", "wet_"][surface] + line,
				"bend note missed the current going")
	print("RACE_LOUNGE_OK bands=3 sides=2 surfaces=3")


# Optional paired experiment. Use a common memory from the horse the
# observer followed, even if a second look would have changed the ticket.
func _private_series(count: int) -> void:
	const Study := TRACK.HW.Study
	const Policy := preload("res://tools/MonthlyMarketRun.gd")
	var rng := RandomNumberGenerator.new()
	var seed_start := int(OS.get_environment("STUDY_SEED"))
	var skill := int(OS.get_environment("STUDY_SKILL"))
	var track := TRACK.new()
	var results := {}
	var spread := [0, 0, 0]
	# One fixed ordered ticket, priced before the draw. Count gross
	# payouts only. These isolated trials assume access, never grant it.
	var tails := [0, 0, 0, 0]
	var splits := [[0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]]
	for seed_id in count:
		var added := 0
		var world := {}
		var memory := {}
		var profit := {}
		rng.seed = seed_start + seed_id
		for n in 159:
			var week := 29 + (n / 3) * 4
			var card := TRACK.HW.make_card(world, rng, skill, week)
			var horses: Array = card.horses
			var watched := Policy.study_pick(card, memory, "price_one", 0)
			var picks := {}
			if week >= 145:
				track._race = card
				track._picks = [watched]
				track._seat = "high_stakes"
				var course: int = track._study_pair()[1]
				track._seat = "private"
				var rival: int = track._study_pair()[1]
				var favorite := Policy.study_pick(card, {}, "favorite", 0)
				var supported := Study.challenger(horses, -1, favorite)
				var old := []
				var revised := []
				for gate in horses.size():
					var horse: Dictionary = horses[gate]
					var line := float(memory.get(horse.name, 0))
					if not horse.history.is_empty():
						var film := Study.film_for(horse.history[Study.comparable(horse.history, card.track_i)])
						if not film.is_empty():
							line = signf(TRACK.HR.bend_line(film, 600.0))
					old.append(Policy.archive_score(card, gate, line, false))
					revised.append(Policy.archive_score(card, gate, line, true))
				picks = {"favorite": favorite, "watch": watched, "band_only": supported,
					"previous": course if old[course] > old[watched] else watched,
					"pair": rival if revised[rival] > revised[watched] else watched,
					"all": revised.find(revised.max())}
			var quote := TRACK.HR.trifecta_odds(card, 0, 1, 2) if not picks.is_empty() else 0.0
			var finish := TRACK.HR.simulate(card, rng)
			var winner := horses.find(finish.front())
			if not picks.is_empty():
				if winner == 0 and finish[1] == horses[1] and finish[2] == horses[2]:
					tails[0] += 1
					var amounts := [10000000, 30000000, 100000000]
					for slot in amounts.size():
						var gross := TRACK.HR.payout_trifecta(card, 0, 1, 2, amounts[slot], finish)
						_expect(gross == roundf(quote * amounts[slot]), "private payout clipped")
						tails[slot + 1] += int(gross >= 3000000000)
				var hit := int(picks.pair == winner)
				var base := int(picks.favorite == winner)
				added += hit - base
				var bucket: Array = splits[card.track_i]
				bucket[0] += 1
				bucket[1] += base
				bucket[2] += hit
				if picks.favorite != picks.pair:
					bucket[3] += 1
					bucket[4] += base
					bucket[5] += hit
			for key in picks:
				if not results.has(key):
					results[key] = [0, 0, 0, 0, 0, 0, 0]
				var row: Array = results[key]
				var picked: int = picks[key]
				var net := int(TRACK.HR.payout_win(card, picked, 100000, finish)) - 100000
				profit[key] = profit.get(key, 0) + net
				row[0] += 1
				row[1] += int(picked == winner)
				row[2] += net
				if picked != picks.previous:
					row[3] += 1
					row[4] += int(picks.previous == winner)
					row[5] += int(picked == winner)
			memory[horses[watched].name] = signf(TRACK.HR.bend_line(horses[watched], 600.0))
			TRACK.HW.record(world, card, finish, week)
		spread[signi(added) + 1] += 1
		for key in profit:
			results[key][6] += int(profit[key] > 0)
	track.free()
	print("TARGET ", seed_start, " n=", count * 72, " hits/3B at 10M/30M/100M ", tails)
	print("MATCH ", seed_start, " fewer/same/more ", spread, " dry/good/wet ", splits)
	for key in results:
		print("PRIVATE_SERIES ", seed_start, " ", key, " n/hit/net/diff/old/new/profitable ", results[key])
