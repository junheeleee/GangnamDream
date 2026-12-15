extends RefCounted
class_name HorseWorld
## 경마 '세계' 레이어 — 영속 명마 로스터 + 과거전적 + 정보상 팁(진짜/가짜).
## HorseRace(순수 레이스 수학) 위에 '학습되는 세계'를 얹는다:
##  - 말은 영속 정체성(클래스·선호거리·선호마장·주행스타일·기수)을 갖고 재등장.
##  - 매 경주 결과가 각 말의 전적(history)에 누적 → 플레이어가 폼을 '기억'으로 읽음.
##  - 정보상 팁: 한 마리를 지목. 절반은 진짜(저평가 노림수), 절반은 함정(작전).
##    안목(지력)이 높으면 신뢰도 단서가 진실과 잘 맞아 = 정보 비대칭이 스킬.
## 상태는 GameState.flags["horse_world"]에 직렬화 → 씬 리로드·세이브 견딤.

const HR := preload("res://systems/HorseRace.gd")
const Study := preload("res://systems/RaceStudy.gd")
const ROSTER_SIZE := 14
const HIST_KEEP := 6

static func name_entry_pool() -> Array:
	return [
		{"id": 0, "name": LocaleManager.ui("번개", "Lightning")},
		{"id": 1, "name": LocaleManager.ui("질풍", "Gale")},
		{"id": 2, "name": LocaleManager.ui("흑운", "Black Cloud")},
		{"id": 3, "name": LocaleManager.ui("천리마", "Cheollima")},
		{"id": 4, "name": LocaleManager.ui("불꽃", "Spark")},
		{"id": 5, "name": LocaleManager.ui("새벽별", "Morning Star")},
		{"id": 6, "name": LocaleManager.ui("강철", "Ironclad")},
		{"id": 7, "name": LocaleManager.ui("행운아", "Lucky One")},
		{"id": 8, "name": LocaleManager.ui("폭풍", "Storm")},
		{"id": 9, "name": LocaleManager.ui("은하수", "Milky Way")},
		{"id": 10, "name": LocaleManager.ui("대박이", "Jackpot")},
		{"id": 11, "name": LocaleManager.ui("무쇠", "Cast Iron")},
		{"id": 12, "name": LocaleManager.ui("칼바람", "Knife Wind")},
		{"id": 13, "name": LocaleManager.ui("승리호", "Victory")},
		{"id": 14, "name": LocaleManager.ui("바람돌이", "Windrunner")},
		{"id": 15, "name": LocaleManager.ui("검은별", "Black Star")},
		{"id": 16, "name": LocaleManager.ui("적토마", "Red Hare")},
		{"id": 17, "name": LocaleManager.ui("청룡", "Blue Dragon")},
	]

static func track_name(idx: int) -> String:
	match idx:
		0: return LocaleManager.ui("건조", "Dry")
		1: return LocaleManager.ui("양호", "Good")
		_: return LocaleManager.ui("다습", "Wet")

static func style_name(idx: int) -> String:
	return LocaleManager.ui("선행", "Front-runner") if idx == 0 else LocaleManager.ui("추입", "Closer")

static func display_name(horse: Dictionary) -> String:
	if horse.has("name_id"):
		for entry in name_entry_pool():
			if int(entry["id"]) == int(horse["name_id"]):
				return str(entry["name"])
	return str(horse.get("name", "?"))

# ── 로스터 보장 (최초 1회 영속 명마 생성) ───────────────────────
static func ensure(world: Dictionary, rng: RandomNumberGenerator) -> void:
	if world.has("roster") and not (world["roster"] as Array).is_empty():
		return
	var names: Array = name_entry_pool()
	for i in range(names.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t = names[i]; names[i] = names[j]; names[j] = t
	var roster: Array = []
	for i in range(ROSTER_SIZE):
		var entry: Dictionary = names[i]
		roster.append({
			"id": i,
			"name_id": int(entry["id"]),
			"name": str(entry["name"]),
			"cls": rng.randf_range(0.70, 1.70),          # 영속 클래스(진짜 실력 기반)
			"dist_pref": [1200, 1400, 1600, 1800, 2000][rng.randi() % 5],
			"cond_pref": rng.randi() % 3,                  # 선호 마장 (TRACKS 인덱스)
			"style": rng.randi() % 2,                       # 0 선행 / 1 추입
			"jockey": rng.randf_range(0.90, 1.15),
			"history": [],                                  # [{turn,dist,track,pos,n,bend}]
			"starts": 0, "wins": 0,
		})
	world["roster"] = roster

# ── 오늘의 출주표 생성 ──────────────────────────────────────────
## 로스터에서 n마리 추첨 → 이번 경주 거리/마장에 맞춰 영속 정체성을 폼으로 환산.
## 반환 race는 HorseRace 정산/시뮬과 호환(horses[]에 base/dist_apt/cond_apt/jockey/
## effective/odds/sig_* 포함) + 각 horse에 rid/style/history/recent 부가.
static func make_card(world: Dictionary, rng: RandomNumberGenerator, info_level: float, week := 1) -> Dictionary:
	ensure(world, rng)
	var roster: Array = world["roster"]
	var distance: int = [1200, 1400, 1600, 1800, 2000][rng.randi() % 5]
	var track_i: int = rng.randi() % 3
	var track: String = track_name(track_i)
	var n: int = rng.randi_range(5, 7)

	# 로스터에서 무작위 n마리
	var pool: Array = roster.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t = pool[i]; pool[i] = pool[j]; pool[j] = t
	var runners: Array = pool.slice(0, n)

	var horses: Array = []
	# One staff observation per card. Use the same paddock draw as the
	# public form band, before rumours, prices, incidents or the race draw.
	var stable := {"gate": -1, "offset": 0.0}
	for r in runners:
		var dist_fit: float = clampf(1.0 - abs(float(distance) - float(r["dist_pref"])) / 1600.0, 0.0, 1.0)
		var dist_apt: float = 0.82 + 0.40 * dist_fit
		var cd: int = int(r["cond_pref"])
		var diff: int = abs(cd - track_i)
		var cond_fit: float = 1.0 if diff == 0 else (0.5 if diff == 1 else 0.2)
		var cond_apt: float = 0.86 + 0.32 * cond_fit
		# 주행스타일 × 마장 상호작용 (다습=추입 유리, 건조=선행 유리)
		if track_i == 2 and int(r["style"]) == 1: cond_apt *= 1.05
		elif track_i == 0 and int(r["style"]) == 0: cond_apt *= 1.04
		var jockey: float = clampf(float(r["jockey"]) * rng.randf_range(0.98, 1.02), 0.85, 1.18)
		var base: float = float(r["cls"])                       # 관측 가능 클래스(전적·★)
		var today_form: float = rng.randf_range(0.86, 1.14)     # 숨은 당일 컨디션
		# Derive permanent traits from the saved entry, including old saves.
		var identity := int(r.get("name_id", r.id)) * 37 + int(r.id) * 11
		var age := 3 + identity % 3 + clampi((week - 1) / 48, 0, 4)
		var family := 0 if r.dist_pref <= 1400 else (2 if r.dist_pref >= 1800 else 1)
		var specialty := (identity / 3) % 3
		var burst := (identity / 9) % 2 == 0
		# Fixed for this save, including old rosters. Not a field on the
		# card. Banked turns and long strides can be read in the replay.
		var rail: bool = hash([int(r.id), int(r.get("name_id", r.id)), roundi(float(r.cls) * 10000)]) % 2 == 0
		# A visible paddock observation of the one daily form draw. A poor
		# appetite is evidence about that draw, not another penalty.
		var condition := 1 if today_form >= 1.055 else (-1 if today_form < 0.945 else 0)
		var deviation := today_form - (1.0 + condition * 0.10)
		if stable.gate < 0 or absf(deviation) > absf(stable.offset):
			stable = {"gate": horses.size(), "offset": deviation}
		var appetite := condition < 0 and (identity + distance / 200 + track_i) % 2 == 0
		var maturity := 1.0 - absf(float(age) - 5.0) * (0.015 if distance < 1600 else 0.025)
		var effective: float = base * dist_apt * cond_apt * jockey * today_form * maturity
		if specialty == 0:
			effective *= 1.0 + (dist_apt - 1.0) * 0.55
		elif specialty == 1:
			effective *= 1.0 + (cond_apt - 1.0) * 0.65
		else:
			effective *= 1.0 + (jockey - 1.0) * 0.65
		horses.append({
			"name": display_name(r), "name_id": int(r.get("name_id", -1)), "rid": int(r["id"]), "style": int(r["style"]),
			"dist_pref": int(r["dist_pref"]), "cond_pref": int(r["cond_pref"]),
			"condition": condition, "poor_appetite": appetite, "age": age, "family": family,
			"specialty": specialty, "burst": burst, "rail": rail,
			"card_form": effective / today_form * (1.0 + 0.10 * condition),
			"base": base, "dist_apt": dist_apt, "cond_apt": cond_apt, "jockey": jockey,
			"effective": effective,
			"history": (r["history"] as Array).duplicate(),
			"recent": _recent_str(r["history"]),
			"record": LocaleManager.ui("%d전 %d승", "%d starts %d wins") % [int(r["starts"]), int(r["wins"])],
		})

	HR._compute_signals(horses, info_level, rng)
	HR._compute_odds(horses, rng)

	# 개장 배당 기준 중하위 말의 호조. 마감 시장에도 소문이 일부 반영되지만
	# 실제 당일 상승 폭과 제보의 진위는 공개하지 않는다.
	var live: int = -1
	if rng.randf() < 0.5:
		var cand: Array = []
		for i in range(horses.size()):
			if float(horses[i]["odds"]) >= 4.0:
				cand.append(i)
		if cand.is_empty():
			for i in range(horses.size()): cand.append(i)
		live = int(cand[rng.randi() % cand.size()])
		horses[live]["effective"] = float(horses[live]["effective"]) * 1.70
	var card := {"distance": distance, "track": track, "track_i": track_i, "horses": horses, "live": live}
	card.scout_gate = stable.gate
	card.scout_note = "loose" if stable.offset > 0.025 else ("stiff" if stable.offset < -0.025 else "even")
	_set_race_day(card, rng.state)
	return card


# All runners see the same forecast. A fresh weather stream keeps a paid
# tip, viewing another stand or the animation clock out of the race draw.
static func _set_race_day(card: Dictionary, state: int) -> void:
	var day := RandomNumberGenerator.new()
	day.seed = hash(["race_day", state])
	var horses: Array = card.horses
	var front := 0
	for h in horses:
		if h.style == 0:
			front += 1
	var wet := int(card.track_i) == 2
	var wind := day.randf() < 0.28
	card.weather = ("rain" if wet else ("clear" if card.track_i == 0 else "cloud"))
	if wind:
		card.weather = "squall" if wet else "wind"
	card.pace = "duel" if front >= 3 else ("free" if front == 1 else "steady")
	card.front = front
	# Use one condition for the published forecast, course and closing pool.
	card.testing_bend = wet and (wind or front >= 3)
	# The public card describes a tendency, never the eventual placings.
	# Long races, a headwind and early competition cost a leader energy.
	var pressure := pace_pressure(int(card.distance), front, wind, wet)
	for h in horses:
		var sign := -1 if h.style == 0 else 1
		var fit := 1.0 + sign * pressure
		# Stronger riders can settle a tiring front-runner and find room
		# on a wet bend. The same five marks are shown on the race card.
		var ride := (float(h.star_jockey) - 3.0) * 0.025
		if wind or wet or front >= 3:
			fit += ride
		# A runner with a pronounced kick gains more in an early duel
		# and risks being left behind in a slow race. No place is forced.
		if h.burst:
			fit += sign * pressure * 0.24
		h.effective *= fit
		h.card_form *= fit
		h.pace_pressure = pressure
		# A short, balanced stride holds the turn on wet days. The longer
		# stride can recover on a dry straight. Neutral going gives neither
		# advantage. The saddle's line actually changes on the last bend.
		var footing := 1.0 if wet else (-1.0 if card.track_i == 0 else 0.0)
		h.turn_cost = (-0.006 if h.rail else 0.006) * footing
		if card.testing_bend:
			h.turn_cost *= 1.5
		h.arc_m = 350.0 if int(card.distance) in [1600, 1800] else 450.0
		h.incident = ""
	# Occasional small racing incidents. There is no knowledge of a pick
	# or stake here. Prices have closed; never change a quote or force a win.
	card.incident = ""
	card.affected = -1
	_close_board(card)
	if day.randf() >= 0.36:
		return
	var runner := day.randi_range(0, horses.size() - 1)
	var target: Dictionary = horses[runner]
	var event := ""
	if target.style == 0:
		event = "gust" if wind else ("pressed" if front >= 2 else "rhythm")
	else:
		event = "spray" if wet else ("gap" if target.star_jockey >= 3 else "wide")
	var helpful := event in ["gap", "rhythm"]
	# Signed fractional time cost comes into play only in the last
	# two sections. Paying for advice cannot change this incident.
	target.bend_cost = -0.006 if helpful else (0.016 - 0.002 * int(target.star_jockey))
	target.incident = event
	card.incident = event
	card.affected = runner


# Close two pools before the incident draw. Combination prices compound
# each runner's error, so that pool reacts more to form and past bends.
# Neither pool uses the ticket, the player's funds or the finish order.
static func _close_board(card: Dictionary) -> void:
	var singles: Array[float] = []
	var combinations: Array[float] = []
	var single_total := 0.0
	var combo_total := 0.0
	var going := float(card.track_i) - 1.0
	var combo_bend := 0.20 if card.testing_bend else 0.12
	for i in card.horses.size():
		var h: Dictionary = card.horses[i]
		var paper := HR.opening_score(h)
		var form := float(h.card_form) / paper
		# No remembered line on debut or in a save from before bend tracking.
		var line: float = 0.0 if h.history.is_empty() else float(h.history[0].get("bend", 0))
		var single := paper * pow(form, 0.65) * (1.0 - line * going * 0.060)
		var combo := paper * pow(form, 0.87) * (1.0 - line * going * combo_bend)
		if i == card.live:
			single *= 1.18
			combo *= 1.28
		single_total += single
		combo_total += combo
		singles.append(single)
		combinations.append(combo)
	for i in card.horses.size():
		var h: Dictionary = card.horses[i]
		var opening := float(h.public_probability)
		h.combination_probability = lerpf(combinations[i] / combo_total, opening, 0.09)
		h.public_probability = lerpf(singles[i] / single_total, opening, 0.14)
		var opening_quote := float(h.odds)
		h.odds = HR.quoted_odds((1.0 - HR.TAKE) / float(h.public_probability))
		h.price_band = Study.price_band(opening_quote, h.odds)


static func pace_pressure(distance: int, front: int, wind: bool, wet: bool) -> float:
	var pressure := (float(distance) - 1600.0) / 400.0 * 0.095
	pressure += 0.15 if front >= 3 else (-0.16 if front == 1 else 0.0)
	return pressure + (0.10 if wind else 0.0) + (0.055 if wet else 0.0)


# This estimator deliberately accepts only what the player can see. It
# never sees effective, the random incident, the live tip or the outcome.
static func public_read(h: Dictionary, pressure: float) -> float:
	var skill := 0.55 + 0.27 * int(h.star_class)
	var distance := 0.74 + 0.09 * int(h.star_dist)
	var surface := 0.74 + 0.09 * int(h.star_cond)
	var rider := 0.84 + 0.055 * int(h.star_jockey)
	var focus := [distance, surface, rider]
	var strength := float(focus[int(h.specialty)])
	var maturity := 1.0 - absf(float(h.age) - 5.0) * 0.018
	skill *= maturity * (1.0 + (strength - 1.0) * 0.55)
	if h.burst:
		pressure *= 1.24
	var form := 1.0 + 0.10 * int(h.condition)
	return skill * distance * surface * rider * form * (1.0 + (-pressure if h.style == 0 else pressure))


## 최근 전적 문자열 (예: "1-3-2", 최신이 왼쪽)
static func _recent_str(history: Array) -> String:
	if history.is_empty():
		return LocaleManager.ui("신마", "Debut")
	var parts: Array = []
	for k in range(min(history.size(), 5)):
		parts.append(str(int(history[k]["pos"])))
	return "-".join(parts)

# ── 경주 결과를 로스터 전적에 기록 ──────────────────────────────
static func record(world: Dictionary, race: Dictionary, finish: Array, turn: int) -> void:
	var roster: Array = world["roster"]
	var by_id: Dictionary = {}
	for r in roster:
		by_id[int(r["id"])] = r
	for pos in range(finish.size()):
		var h: Dictionary = finish[pos]
		var rid: int = int(h["rid"])
		if not by_id.has(rid): continue
		var r: Dictionary = by_id[rid]
		var hist: Array = r["history"]
		var entry := {"turn": turn, "dist": int(race["distance"]),
			"bend": int(signf(HR.bend_line(h, 600.0))),
			"track": str(race["track"]), "pos": pos + 1, "n": finish.size()}
		if race.has("track_i"):
			entry.track_i = int(race.track_i)
		var film := Study.capture(race, h)
		if not film.is_empty():
			entry.film = film
		hist.push_front(entry)
		while hist.size() > HIST_KEEP:
			hist.pop_back()
		r["starts"] = int(r["starts"]) + 1
		if pos == 0:
			r["wins"] = int(r["wins"]) + 1

# ── 정보상 팁 (진짜/가짜) ───────────────────────────────────────
## 한 마리를 지목. is_true면 진짜 저평가(밸류), 아니면 함정(작전세력 띄우기).
## cred(신뢰도 단서)는 지력이 높을수록 진실과 잘 맞는다 = 정보 간파 스킬.
static func gen_tip(race: Dictionary, rng: RandomNumberGenerator, info_level: float, trusted: bool = false) -> Dictionary:
	var horses: Array = race["horses"]
	var live: int = int(race.get("live", -1))
	# 진짜 팁은 'live one'(숨은 호조마)을 가리킨다. live가 있어도 정보상이 항상 알진 않음(0.7).
	# 단골이 아니고 호조마가 없으면 함정만 나온다. 당첨과 수익을 보장하지 않는다.
	var is_true: bool = live >= 0 and rng.randf() < 0.70
	var target: int
	if trusted:
		is_true = true
		target = live if live >= 0 else _most_underpriced(horses)
	elif is_true:
		target = live
	else:
		target = _trap_pick(horses, rng)
		if target == live:
			target = (live + 1) % horses.size()
	# 신뢰도 단서: 안목(지력)이 진실을 드러내는 정도. 안목<40이면 edge=0 → 순수 노이즈라
	# 진짜/가짜 구분 불가(속는다). 안목이 높을수록 신뢰도가 진실과 정렬 = 정보 비대칭이 스킬.
	var edge: float = clampf((info_level - 40.0) / 55.0, 0.0, 1.0)
	var truth: float = 1.0 if is_true else 0.0
	var cred: float = clampf(0.5 + (truth - 0.5) * edge + rng.randf_range(-0.30, 0.30), 0.0, 1.0)
	var nm: String = display_name(horses[target])
	var claims_true: Array = [
		LocaleManager.ui("%s, 새벽 조교에서 시계가 미쳤다더라. 오늘 터진다.", "%s clocked absurdly fast at dawn training. This is the one."),
		LocaleManager.ui("%s 마방에 돈 좀 만지는 사람들이 붙었어. 조용히 사 둬.", "People with real money are circling %s. Buy quietly."),
		LocaleManager.ui("%s 컨디션 정점이래. 배당 좋을 때 잡아.", "%s is peaking today. Grab the odds while they last."),
	]
	var claims_fake: Array = [
		LocaleManager.ui("%s 무조건이야. 내 말 믿어, 전 재산 걸어도 돼.", "%s is a lock. Trust me, you could put everything on it."),
		LocaleManager.ui("%s에 큰손이 들어왔대. 따라가면 대박.", "A big player is moving on %s. Follow it and cash big."),
		LocaleManager.ui("%s 오늘 작정했다더라. 한 방에 인생 역전.", "%s is going all out today. One hit could change your life."),
	]
	var pool: Array = claims_true if is_true else claims_fake
	var claim: String = (pool[rng.randi() % pool.size()] as String) % nm
	if trusted and live < 0:
		claim = LocaleManager.ui("배당을 쭉 봐. 내 돈이면 %s 쪽이야.", "Look down the odds. For my money, it’s %s.") % nm
	var price: int = 3000
	return {"target": target, "is_true": is_true, "cred": cred, "price": price,
		"claim": claim, "name": nm}

static func _most_underpriced(horses: Array) -> int:
	var s: float = 0.0
	for h in horses: s += float(h["effective"])
	var best: float = -1.0; var bi: int = 0
	for i in range(horses.size()):
		var ratio: float = (float(horses[i]["effective"]) / s) * float(horses[i]["odds"])
		if ratio > best: best = ratio; bi = i
	return bi

static func _trap_pick(horses: Array, rng: RandomNumberGenerator) -> int:
	# 인기는 있으나 실제 가치 낮은(고평가) 말 = 그럴듯한 함정
	var s: float = 0.0
	for h in horses: s += float(h["effective"])
	var worst: float = 9e9; var wi: int = 0
	for i in range(horses.size()):
		var ratio: float = (float(horses[i]["effective"]) / s) * float(horses[i]["odds"])
		# 너무 인기 없는 말은 함정으로 안 그럴듯 → 배당 12 이하만 후보
		if float(horses[i]["odds"]) <= 12.0 and ratio < worst:
			worst = ratio; wi = i
	return wi
