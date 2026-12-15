extends RefCounted
class_name HorseRace
## 경마 미니게임의 '수학적 뼈대' (순수 모델 — GameState 의존 없음, 헤드리스 테스트 가능).
##
## 핵심 설계:
##  - 말의 '진짜 강도(effective)'는 숨겨짐 → 레이스 결과를 결정.
##  - 가시 폼 신호(최근성적·기수·거리/마장 적성)는 effective의 노이즈 낀 단서.
##  - 배당(대중 추정)은 '화려한' 신호(기수·최근폼)에 쏠리고 '숨은' 적성을 저평가 → 밸류 발생.
##  - 정보력이 높으면 단서 노이즈↓ → 더 정확한 핸디캐핑.
## => "저평가된 말 찾기"가 스킬. 밸류 베팅 +EV, 인기마 추종 -EV.

const TAKE := 0.20   # 공제율 — 숙련+절제하면 이길 수 있되, 무지성·중독이면 나락
static func _name_pool() -> Array:
	return [
		LocaleManager.ui("번개", "Lightning"),
		LocaleManager.ui("질풍", "Gale"),
		LocaleManager.ui("흑운", "Black Cloud"),
		LocaleManager.ui("천리마", "Cheollima"),
		LocaleManager.ui("불꽃", "Spark"),
		LocaleManager.ui("새벽별", "Morning Star"),
		LocaleManager.ui("강철", "Ironclad"),
		LocaleManager.ui("행운아", "Lucky One"),
		LocaleManager.ui("폭풍", "Storm"),
		LocaleManager.ui("은하수", "Milky Way"),
		LocaleManager.ui("대박이", "Jackpot"),
		LocaleManager.ui("무쇠", "Cast Iron"),
		LocaleManager.ui("칼바람", "Knife Wind"),
		LocaleManager.ui("승리호", "Victory"),
		LocaleManager.ui("바람돌이", "Windrunner"),
		LocaleManager.ui("검은별", "Black Star"),
	]

static func _track_name(idx: int) -> String:
	match idx:
		0: return LocaleManager.ui("건조", "Dry")
		1: return LocaleManager.ui("양호", "Good")
		_: return LocaleManager.ui("다습", "Wet")

## 한 경주 생성. info_level 0~100 (지력/정보력) — 높을수록 가시 신호가 정확.
static func generate_race(rng: RandomNumberGenerator, info_level: float) -> Dictionary:
	var distances := [1200, 1400, 1600, 1800, 2000]
	var distance: int = distances[rng.randi() % distances.size()]
	var track: String = _track_name(rng.randi() % 3)
	var n: int = rng.randi_range(5, 7)
	var names: Array = _name_pool()
	for i in range(names.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = names[i]; names[i] = names[j]; names[j] = tmp

	var horses: Array = []
	for i in range(n):
		var base: float = rng.randf_range(0.55, 1.9)      # 클래스 (과거성적으로 가늠 가능)
		var dist_apt: float = rng.randf_range(0.78, 1.22) # 거리 적성 (숨은 강점 — 대중이 저평가)
		var cond_apt: float = rng.randf_range(0.82, 1.18) # 마장 적성 (숨은 강점)
		var jockey: float = rng.randf_range(0.85, 1.18)   # 기수 (관측 쉬움)
		# 이번 경주 진짜 강도
		var effective: float = base * dist_apt * cond_apt * jockey
		horses.append({
			"name": names[i], "effective": effective,    # effective 숨김
			"base": base, "dist_apt": dist_apt, "cond_apt": cond_apt, "jockey": jockey,
		})

	_compute_signals(horses, info_level, rng)
	_compute_odds(horses, rng)
	return {"distance": distance, "track": track, "horses": horses}

## 가시 신호 (★1~5). 클래스·기수는 비교적 잘 보이고(저노이즈),
## 적성(거리·마장)은 info_level에 따라 노이즈가 크게 갈린다 = 스킬·정보가 먹는 지점.
static func _compute_signals(horses: Array, info_level: float, rng: RandomNumberGenerator) -> void:
	var apt_noise: float = lerpf(0.26, 0.04, clampf(info_level / 100.0, 0.0, 1.0))
	for h in horses:
		# 클래스 신호: 과거 성적 — 모두에게 비교적 잘 보임 (작은 노이즈)
		var cl: float = clampf(float(h["base"]) * rng.randf_range(0.90, 1.10), 0.5, 2.0)
		h["sig_class"] = cl
		h["star_class"] = clampi(roundi((cl - 0.55) / 1.35 * 5.0), 1, 5)
		# 적성 신호: info_level이 정확도를 좌우
		var da: float = clampf(float(h["dist_apt"]) + rng.randf_range(-apt_noise, apt_noise), 0.6, 1.4)
		var ca: float = clampf(float(h["cond_apt"]) + rng.randf_range(-apt_noise, apt_noise), 0.6, 1.4)
		h["sig_dist"] = da
		h["sig_cond"] = ca
		h["star_dist"] = clampi(roundi((da - 0.6) / 0.8 * 5.0), 1, 5)
		h["star_cond"] = clampi(roundi((ca - 0.6) / 0.8 * 5.0), 1, 5)
		h["star_jockey"] = clampi(roundi((float(h["jockey"]) - 0.85) / 0.33 * 5.0), 1, 5)

## 개장 시점에는 클래스와 기수 쪽에 돈이 몰리고 거리·주로 적성은 덜 반영된다.
static func opening_score(h: Dictionary) -> float:
	var aptitude := float(h.dist_apt) * float(h.cond_apt)
	return float(h.base) * pow(float(h.jockey), 1.35) * pow(aptitude, 0.22)


static func _compute_odds(horses: Array, rng: RandomNumberGenerator) -> void:
	var pub: Array = []
	var sum_pub: float = 0.0
	for h in horses:
		var public_score := opening_score(h) * rng.randf_range(0.90, 1.12)
		pub.append(public_score)
		sum_pub += public_score
	for i in range(horses.size()):
		var implied: float = pub[i] / max(sum_pub, 0.001)
		horses[i]["public_probability"] = implied
		horses[i]["odds"] = quoted_odds((1.0 - TAKE) / max(implied, 0.001))   # 배당(단승)

## 레이스 시뮬 — effective 가중 순위 추첨(Plackett-Luce). 반환: 착순(말 dict 배열).
static func simulate(race: Dictionary, rng: RandomNumberGenerator) -> Array:
	if race.has("weather"):
		return _run_sections(race, rng)
	var pool: Array = race["horses"].duplicate()
	var order: Array = []
	while not pool.is_empty():
		var total: float = 0.0
		for h in pool:
			total += float(h["effective"])
		var r: float = rng.randf() * total
		var acc: float = 0.0
		var picked: int = pool.size() - 1
		for i in range(pool.size()):
			acc += float(pool[i]["effective"])
			if r <= acc:
				picked = i
				break
		order.append(pool[picked])
		pool.remove_at(picked)
	return order

# The race clock is compressed. Exponential arrival times with rates
# "effective" have the same weighted order as the legacy draw before
# incident costs. A monotone transform keeps margins watchable. Each
# horse gets exactly one private draw, independent of ticket and speed.
const MARKS := [0.0, 0.24, 0.60, 0.82, 1.0]


static func _run_sections(card: Dictionary, rng: RandomNumberGenerator) -> Array:
	var order: Array = card.horses.duplicate()
	var base := float(card.distance) / 100.0
	for h in order:
		var draw := -log(maxf(rng.randf(), 0.000001)) / maxf(h.effective, 0.01)
		var gap := 0.032 * log(1.0 + draw * 10.0)
		var lead := 1.0 if h.style == 0 else -1.0
		var pace := lead * (1.18 if h.burst else 0.83)
		var launch := (float(h.star_jockey) - 3.0) * 0.003 + float(h.condition) * 0.004
		var bend := float(h.get("bend_cost", 0.0)) + float(h.turn_cost)
		# Only a fraction of the final margin is known in the backstretch.
		# A closer saves energy early and makes it up in the run-in.
		h.splits = [0.0, base * (0.24 - 0.021 * pace - launch + gap * 0.10),
			base * (0.60 - 0.043 * pace - launch + gap * 0.28),
			base * (0.82 - 0.031 * pace + gap * 0.55 + bend * 0.8),
			base * (1.0 + gap + bend)]
		h._ftime = h.splits[4]
		h.duel_with = -1
		# Distribution of the final effort within the last split. Closers
		# build speed, early runners spend their reserves sooner.
		h.kick = -pace * 0.105
	_pair_at_break(order, base)
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a._ftime == b._ftime:
			return a.rid < b.rid
		return a._ftime < b._ftime)
	return order


# At the first timing mark, match adjacent lanes within roughly three
# metres. Resolve the closest pair first. No finish time, pick or new draw.
static func _pair_at_break(horses: Array, base: float) -> void:
	var pairs := []
	for i in range(1, horses.size()):
		var gap := absf(float(horses[i].splits[1]) - float(horses[i-1].splits[1]))
		if gap <= 0.03:
			pairs.append([gap, i])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	for pair in pairs:
		var right: int = pair[1]
		var left := right - 1
		if horses[left].duel_with >= 0 or horses[right].duel_with >= 0:
			continue
		var start := maxf(horses[left].splits[1], horses[right].splits[1])
		for i in [left, right]:
			var h: Dictionary = horses[i]
			h.duel_with = left if i == right else right
			h.duel_at = start
			h.duel_span = base * 0.18
			# A keen horse answers immediately. A patient horse takes
			# cover. Both still meet their next measured time exactly.
			h.answer = (0.0022 if h.burst else -0.0014) + 0.0004 * int(h.condition)


static func rival(horse: Dictionary, elapsed: float) -> int:
	var other := int(horse.get("duel_with", -1))
	if other >= 0 and elapsed >= horse.duel_at and elapsed < horse.duel_at + horse.duel_span:
		return other
	return -1


# Observable turn-in. A signed movement towards the rail or towards
# the outside peaks around the apex. It is a habit, not a promise to win.
static func bend_line(horse: Dictionary, remaining: float) -> float:
	if not horse.has("arc_m"):
		return 0.0
	var u := clampf((remaining - 400.0) / float(horse.arc_m), 0, 1)
	return (-1.0 if horse.rail else 1.0) * sin(u * PI)


static func progress(horse: Dictionary, elapsed: float) -> float:
	var times: Array = horse.splits
	for i in range(1, MARKS.size()):
		if elapsed < times[i]:
			var fraction := inverse_lerp(float(times[i-1]), float(times[i]), elapsed)
			fraction = maxf(0.0, fraction)
			# Ease out of the stalls, then respect all split times. The same
			# projection drives the map, close-up, replay and live order.
			if i == 1:
				fraction -= 0.94 * fraction * pow(1.0 - fraction, 10)
			elif i == 4:
				fraction -= float(horse.get("kick", 0.0)) * fraction * (1.0 - fraction)
			var position := lerpf(MARKS[i-1], MARKS[i], fraction)
			if i == 2 and rival(horse, elapsed) >= 0:
				var phase := (elapsed - float(horse.duel_at)) / float(horse.duel_span)
				position += float(horse.answer) * pow(sin(phase * PI), 2)
			return position
	return 1.0


# Quote once to a tenth. Combination prices still use unrounded probabilities.
static func quoted_odds(rate: float) -> float:
	return roundf(rate * 10.0) / 10.0

## 단승 정산. bet_idx = 베팅한 말 인덱스, finish = 착순.
static func payout_win(race: Dictionary, bet_idx: int, stake: float, finish: Array) -> float:
	if finish.is_empty():
		return 0.0
	var bet_horse = race["horses"][bet_idx]
	if finish[0] == bet_horse:
		return roundf(stake * quoted_odds(float(bet_horse["odds"])))
	return 0.0

# ── 조합 베팅 ─────────────────────────────────────────────────
# 대중 함의 승률(합≈1). 조합 배당은 이 확률을 Plackett-Luce로 조합해 산출.
static func _pub_probs(race: Dictionary, combination := false) -> Array:
	var p: Array = []
	for h in race["horses"]:
		var win := float(h.get("public_probability", (1.0 - TAKE) / float(h["odds"])))
		p.append(float(h.get("combination_probability", win)) if combination else win)
	return p

## 연승 배당 — 1·2착 안에 들면 적중 (안전, 낮은 배당)
static func place_odds(race: Dictionary, idx: int) -> float:
	var p: Array = _pub_probs(race)
	var pi: float = float(p[idx])
	var prob: float = pi                       # idx 1착
	for j in range(p.size()):
		if j == idx: continue
		prob += float(p[j]) * pi / max(1.0 - float(p[j]), 0.001)   # j 1착, idx 2착
	return quoted_odds(max(1.0, (1.0 - TAKE) / max(prob, 0.001)))

## 복승 배당 — 고른 2마리가 1·2착 (순서 무관, 중간 배당)
static func quinella_odds(race: Dictionary, a: int, b: int) -> float:
	if a == b:
		return 0.0
	var p: Array = _pub_probs(race, true)
	var pa: float = float(p[a]); var pb: float = float(p[b])
	var prob: float = pa * pb / max(1.0 - pa, 0.001) + pb * pa / max(1.0 - pb, 0.001)
	return quoted_odds(max(1.5, (1.0 - TAKE) / max(prob, 0.0001)))

## 쌍승은 두 마리의 순서까지 맞혀야 한다. 복승의 두 경우 중 하나만 계산한다.
static func exacta_odds(race: Dictionary, a: int, b: int) -> float:
	var n: int = race.horses.size()
	if a == b or mini(a, b) < 0 or maxi(a, b) >= n:
		return 0.0
	var p := _pub_probs(race, true)
	var prob := float(p[a]) * float(p[b]) / maxf(1.0 - float(p[a]), 0.001)
	return quoted_odds(maxf(1.5, (1.0 - TAKE) / maxf(prob, 0.0001)))


static func payout_exacta(race: Dictionary, a: int, b: int, stake: float, finish: Array) -> float:
	if finish.size() < 2 or stake <= 0:
		return 0.0
	var price := exacta_odds(race, a, b)
	if price > 0 and finish[0] == race.horses[a] and finish[1] == race.horses[b]:
		return roundf(stake * price)
	return 0.0


## 삼쌍승 배당 — 1·2·3착을 순서까지 정확히 (대박 배당)
static func trifecta_odds(race: Dictionary, a: int, b: int, c: int) -> float:
	if a == b or b == c or a == c:
		return 0.0
	var p: Array = _pub_probs(race, true)
	var pa: float = float(p[a]); var pb: float = float(p[b]); var pc: float = float(p[c])
	var prob: float = pa * (pb / max(1.0 - pa, 0.001)) * (pc / max(1.0 - pa - pb, 0.001))
	return quoted_odds(max(3.0, (1.0 - TAKE) / max(prob, 0.00001)))

static func payout_place(race: Dictionary, idx: int, stake: float, finish: Array) -> float:
	if finish.size() < 2: return 0.0
	if race["horses"][idx] == finish[0] or race["horses"][idx] == finish[1]:
		return roundf(stake * place_odds(race, idx))
	return 0.0

static func payout_quinella(race: Dictionary, a: int, b: int, stake: float, finish: Array) -> float:
	if finish.size() < 2: return 0.0
	var ha = race["horses"][a]; var hb = race["horses"][b]
	var top2 := [finish[0], finish[1]]
	if (ha in top2) and (hb in top2):
		return roundf(stake * quinella_odds(race, a, b))
	return 0.0

static func payout_trifecta(race: Dictionary, a: int, b: int, c: int, stake: float, finish: Array) -> float:
	if finish.size() < 3: return 0.0
	if finish[0] == race["horses"][a] and finish[1] == race["horses"][b] and finish[2] == race["horses"][c]:
		return roundf(stake * trifecta_odds(race, a, b, c))
	return 0.0
