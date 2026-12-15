extends RefCounted
## Only completed starts go into the archive. The camera needs the measured
## intervals, a line and a gait, never the random state or a future result.
const HR := preload("res://systems/HorseRace.gd")


# Compare the two published win quotes in tenths. Only retain the band.
# A shortening price says nothing certain about the tip or the winner.
static func price_band(opening: float, current: float) -> String:
	var start := roundi(opening * 10.0)
	var now := roundi(current * 10.0)
	if mini(start, now) <= 0:
		return ""
	if now * 100 <= start * 85:
		return "shortened"
	if now * 100 >= start * 115:
		return "drifted"
	return "steady"


# Among the runners drawing fresh interest, compare the shortest quote.
# Keep the course match if none stands out. Never replace a second pick.
static func challenger(horses: Array, first: int, fallback: int) -> int:
	var next := -1
	for gate in horses.size():
		if gate == first or horses[gate].get("price_band", "") != "shortened":
			continue
		if next < 0 or horses[gate].odds < horses[next].odds:
			next = gate
	return next if next >= 0 else fallback


# Wait until the projected run reaches the bend. The same archived line
# can be helpful today and costly next time, or neutral on good going.
static func bend_note(film: Dictionary, surface: int, remaining: float) -> String:
	if film.is_empty() or remaining > 600.0 or surface not in [0, 1, 2]:
		return "scout"
	var line := HR.bend_line(film, 600.0)
	if is_zero_approx(line):
		return "scout"
	if surface == 1:
		return "level_rail" if line < 0 else "level_wide"
	if line < 0:
		return "wet_rail" if surface == 2 else "dry_rail"
	return "wet_wide" if surface == 2 else "dry_wide"


static func capture(card: Dictionary, h: Dictionary) -> Dictionary:
	if not h.has("splits"):
		return {}
	var at_60 := 1
	for other in card.horses:
		if other.splits[2] < h.splits[2]:
			at_60 += 1
	var film := {
		"splits": h.splits.duplicate(), "gate": card.horses.find(h),
		"kick": h.kick, "mid": at_60, "rider": int(h.star_jockey),
		"weather": card.weather
	}
	if h.duel_with >= 0:
		for key in ["duel_with", "duel_at", "duel_span", "answer"]:
			film[key] = h[key]
	return film


# Saves made before the private lounge have only a translated track label.
static func going(row: Dictionary) -> int:
	if row.has("track_i"):
		return int(row.track_i)
	match str(row.get("track", "")):
		"건조", "Dry", "乾燥", "干燥": return 0
		"양호", "Good", "良好", "良": return 1
		"다습", "Wet", "湿潤", "潮湿", "潮濕": return 2
	return -1


static func film_for(row: Dictionary) -> Dictionary:
	var film = row.get("film")
	if not film is Dictionary or not film.get("splits") is Array:
		return {}
	var times: Array = film.splits
	if times.size() != HR.MARKS.size() or times[0] != 0:
		return {}
	for i in range(1, times.size()):
		if not (times[i] is int or times[i] is float) or not is_finite(times[i]) or times[i] <= times[i-1]:
			return {}
	if not film.has_all(["gate", "kick", "mid", "rider", "weather"]) or not row.has_all(["bend", "dist", "pos", "n"]):
		return {}
	if going(row) not in [0, 1, 2] or int(row.bend) not in [-1, 1] or int(row.dist) <= 0:
		return {}
	if film.weather not in ["wind", "rain", "squall", "clear", "cloud"]:
		return {}
	if int(film.get("duel_with", -1)) >= 0 and (not film.has_all(["duel_at", "duel_span", "answer"]) or film.duel_span <= 0):
		return {}
	var replay: Dictionary = film.duplicate()
	replay.rail = int(row.bend) < 0
	replay.arc_m = 350.0 if int(row.dist) in [1600, 1800] else 450.0
	return replay


# Compare different distances at the same distance to the post. Do not
# stretch a slow horse's finish to match a fast one.
static func seek(film: Dictionary, distance: int, remaining: int) -> float:
	if film.is_empty() or remaining >= distance:
		return 0.0
	var low := 0.0
	var high := float(film.splits.back())
	for step in 21:
		var t := (low + high) * 0.5
		if distance * (1.0 - HR.progress(film, t)) > remaining:
			low = t
		else:
			high = t
	return high


static func comparable(history: Array, surface: int) -> int:
	var latest := -1
	for index in history.size():
		if film_for(history[index]).is_empty():
			continue
		if going(history[index]) == surface:
			return index
		if latest < 0:
			latest = index
	return maxi(0, latest)


static func finishes(history: Array, surface: int) -> PackedStringArray:
	var places := PackedStringArray()
	for row in history:
		if going(row) == surface:
			places.append(str(int(row.pos)))
	return places


# The race model gives rider-sensitive horses extra upside and downside.
# The other two specialities can still benefit on a demanding race day.
static func partnership(h: Dictionary, testing: bool) -> String:
	if int(h.specialty) == 2:
		return "touch_good" if float(h.jockey) >= 1.0 else "touch_risk"
	if testing and int(h.star_jockey) != 3:
		return "steady_hands" if int(h.star_jockey) > 3 else "hard_ride"
	return "distance" if int(h.specialty) == 0 else "surface"


# A steward's account of this archived run, not a second roll of the paid tip.
static func report(h: Dictionary, row: Dictionary, film: Dictionary, surface: int, front: int) -> Array:
	if not film.is_empty():
		var gain := int(film.mid) - int(row.pos)
		if gain >= 2 and int(row.pos) == 1:
			return ["late_win", int(film.mid)]
		if gain <= -2 and int(film.mid) == 1:
			return ["lost_lead", int(row.pos)]
		if absi(gain) >= 2:
			return ["rallied" if gain > 0 else "faded", absi(gain)]
		if int(row.bend) != 0 and going(row) == surface:
			return ["inside" if int(row.bend) < 0 else "wide"]
		if int(film.get("duel_with", -1)) >= 0:
			return ["answer" if float(film.answer) > 0.0 else "patient"]
		return ["held" if gain == 0 else ("gained" if gain > 0 else "lost")]
	if h.poor_appetite:
		return ["feed"]
	if front >= 3:
		return ["crowd" if h.style == 0 else "wait"]
	return ["break" if h.style == 0 else "late"]
