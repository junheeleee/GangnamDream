extends RefCounted
class_name TexasHoldem
## 텍사스 홀덤 수학 모델 — 순수 로직, GameState 의존 없음, 헤드리스 테스트 가능.
##
## 핵심 설계:
##  - 표준 52장 덱, 셔플, 패 평가 (베스트 5장)
##  - 핸드 강도(0-1) 추정 → AI 베팅 결정의 기반
##  - AI 3등급 (tight/balanced/loose) — 성향·운에 따라 행동 다름
##  => "팟 오즈 계산 + 핸드 리딩"이 스킬. 무지성 콜/폴드 → -EV.

const SUITS := ["♠","♥","♦","♣"]
const VAL_NAMES := ["","","2","3","4","5","6","7","8","9","10","J","Q","K","A"]

## ── 덱 ──────────────────────────────────────────────────────────
static func new_deck() -> Array:
	var deck: Array = []
	for s in range(4):
		for v in range(2, 15):
			deck.append({"suit": s, "value": v})
	return deck

static func shuffle(deck: Array, rng: RandomNumberGenerator) -> void:
	for i in range(deck.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = deck[i]; deck[i] = deck[j]; deck[j] = tmp

## ── 카드 표시 ────────────────────────────────────────────────────
static func card_str(c: Dictionary) -> String:
	return VAL_NAMES[int(c["value"])] + SUITS[int(c["suit"])]

static func card_color(c: Dictionary) -> String:
	return "#e85d5d" if int(c["suit"]) in [1, 2] else "#e8eaf0"  # 하트·다이아 빨강

## ── 핸드 평가 ────────────────────────────────────────────────────
## best_hand(cards: 5~7장) → [rank, kicker1, kicker2, ...]
## rank: 0=하이카드, 1=원페어, 2=투페어, 3=트리플, 4=스트레이트,
##       5=플러시, 6=풀하우스, 7=포카드, 8=스트레이트플러시
static func best_hand(cards: Array) -> Array:
	if cards.size() <= 5:
		return _eval5(cards)
	var best: Array = [0]
	var n := cards.size()
	for i in range(n - 4):
		for j in range(i + 1, n - 3):
			for k in range(j + 1, n - 2):
				for l in range(k + 1, n - 1):
					for m in range(l + 1, n):
						var h := [cards[i], cards[j], cards[k], cards[l], cards[m]]
						var ev := _eval5(h)
						if ev > best:
							best = ev
	return best

static func rank_name(rank: int) -> String:
	match rank:
		0: return LocaleManager.ui("하이카드", "High Card")
		1: return LocaleManager.ui("원페어", "One Pair")
		2: return LocaleManager.ui("투페어", "Two Pair")
		3: return LocaleManager.ui("트리플", "Three of a Kind")
		4: return LocaleManager.ui("스트레이트", "Straight")
		5: return LocaleManager.ui("플러시", "Flush")
		6: return LocaleManager.ui("풀하우스", "Full House")
		7: return LocaleManager.ui("포카드", "Four of a Kind")
		8: return LocaleManager.ui("스트레이트 플러시", "Straight Flush")
	return "???"

static func _eval5(cards: Array) -> Array:
	var vals: Array = []
	var suits: Array = []
	for c in cards:
		vals.append(int(c["value"]))
		suits.append(int(c["suit"]))

	var is_flush: bool = (suits.count(suits[0]) == 5)
	var str_high: int = _straight_high(vals)

	# 카운트 테이블
	var cnt: Dictionary = {}
	for v in vals:
		cnt[v] = cnt.get(v, 0) + 1

	# (count, value) 내림차순 정렬
	var groups: Array = []
	for v in cnt:
		groups.append([cnt[v], v])
	groups.sort_custom(func(a, b):
		if a[0] != b[0]: return a[0] > b[0]
		return a[1] > b[1])

	var kickers: Array = []
	for g in groups:
		kickers.append(g[1])

	var rank: int = 0
	match groups[0][0]:
		4: rank = 7
		3: rank = 6 if groups[1][0] == 2 else 3
		2: rank = 2 if groups[1][0] == 2 else 1
		_: rank = 0

	if is_flush and str_high > 0:
		return [8, str_high]
	if is_flush:
		vals.sort(); vals.reverse()
		return [5] + vals
	if str_high > 0:
		return [4, str_high]
	return [rank] + kickers

## 스트레이트 최고 카드 반환 (없으면 0). A-low(5-high wheel) 지원.
static func _straight_high(vals: Array) -> int:
	var uniq: Array = []
	var seen: Dictionary = {}
	for v in vals:
		if not seen.has(v):
			seen[v] = true
			uniq.append(v)
	uniq.sort()
	# A-low: A-2-3-4-5
	if uniq.has(14) and uniq.has(2) and uniq.has(3) and uniq.has(4) and uniq.has(5):
		return 5
	for start in range(uniq.size() - 4):
		if uniq[start + 4] - uniq[start] == 4 and uniq.slice(start, start + 5).size() == 5:
			# verify all 5 unique
			var five: Array = uniq.slice(start, start + 5)
			var ok := true
			for fi in range(4):
				if five[fi + 1] - five[fi] != 1:
					ok = false; break
			if ok:
				return five[4]
	return 0

## ── 핸드 강도 추정 (0.0~1.0) ───────────────────────────────────
## hole 2장 + community 0~5장 → 현재 핸드 강도
static func hand_strength(hole: Array, community: Array) -> float:
	if community.is_empty():
		# 프리플랍: 홀 카드 휴리스틱
		var h0: int = hole[0]["value"]
		var h1: int = hole[1]["value"]
		var hi := maxi(h0, h1)
		var lo := mini(h0, h1)
		var suited: bool = hole[0]["suit"] == hole[1]["suit"]
		var paired: bool = h0 == h1
		var connected: bool = abs(h0 - h1) <= 2
		var score := (float(hi + lo) - 4.0) / 24.0   # 범위 맞춤
		if paired:   score += 0.25
		if suited:   score += 0.06
		if connected: score += 0.05
		return clampf(score, 0.0, 1.0)

	# 포스트플랍: 실제 핸드 랭크
	var all_cards: Array = hole + community
	var hand := best_hand(all_cards)
	var rank_score := float(hand[0]) / 8.0
	var kicker_bonus := float(hand[1] if hand.size() > 1 else 2) / 140.0
	return clampf(rank_score * 0.88 + kicker_bonus + 0.04, 0.0, 1.0)

# A seated opponent judges only its own two cards and the visible board.
# Top pair can stand a small bet. A pair already on the board is much
# less convincing. This is a decision score, not an equity readout.
static func table_strength(hole: Array, board: Array) -> float:
	if board.is_empty():
		return hand_strength(hole, board)
	var score := best_hand(hole + board)
	var high := 0
	var matches := false
	for c in board:
		high = maxi(high, int(c.value))
	for c in hole:
		matches = matches or c.value == score[1]
	var kicker := maxi(int(hole[0].value), int(hole[1].value))
	var made := int(score[0])
	var result := 0.08 + 0.016 * kicker
	if made == 1 and matches:
		result = (0.51 if score[1] >= high else 0.34) + 0.009 * kicker
	elif made == 2:
		result = 0.68 if matches or hole[0].value == score[2] or hole[1].value == score[2] else 0.32
	elif made >= 3:
		result = minf(0.99, 0.79 + (made - 3) * 0.05)
		if made == 3 and not matches:
			result = 0.34
	if board.size() == 5 and best_hand(board) == score:
		result = 0.34
	elif board.size() < 5 and made < 2:
		var suits := [0, 0, 0, 0]
		for c in hole + board:
			suits[int(c.suit)] += 1
		if suits.has(4):
			result += 0.11
	return result


## ── AI 행동 결정 ──────────────────────────────────────────────────
## aggression 0.0(tight)~1.0(loose/aggressive)
## → {"action": "fold"/"check"/"call"/"raise", "amount": int,
##    "bluff": bool, "strength": float}
## bluff_rate < 0 keeps the old aggression-linked bluff odds (ORDER-840 G2
## regulars pass their own); the rng draws are the same either way.
static func ai_decide(hole: Array, community: Array, pot: int, to_call: int,
		stack: int, aggression: float, rng: RandomNumberGenerator,
		bluff_rate: float = -1.0, read: Dictionary = {}) -> Dictionary:
	if not read.is_empty():
		return _regular_decision(hole, community, pot, to_call, stack, aggression, rng, bluff_rate, read)
	var strength := hand_strength(hole, community)
	# 약간의 노이즈 — AI도 항상 완벽하지 않음
	var adj := strength + rng.randf_range(-0.09, 0.09)
	# 블러프
	var bluffing := false
	if rng.randf() < (aggression * 0.12 if bluff_rate < 0.0 else bluff_rate):
		bluffing = adj < 0.55
		adj = maxf(adj, 0.55)
	adj = clampf(adj, 0.0, 1.0)
	var tag := {"bluff": bluffing, "strength": strength}

	var min_raise := mini(maxi(to_call * 2, 10_000), stack)

	if to_call == 0:
		if adj > 0.55 + aggression * 0.12:
			var raise_sz := mini(int(float(pot) * (0.4 + aggression * 0.4)), stack)
			raise_sz = maxi(raise_sz, min_raise)
			return {"action": "raise", "amount": raise_sz}.merged(tag)
		return {"action": "check", "amount": 0}.merged(tag)
	else:
		var pot_odds := float(to_call) / float(maxi(pot + to_call, 1))
		var fold_thr := pot_odds + 0.28 - aggression * 0.18
		if adj < fold_thr:
			return {"action": "fold", "amount": 0}.merged(tag)
		if adj > 0.68 + aggression * 0.10:
			var raise_sz := mini(int(float(pot) * (0.6 + aggression * 0.4) + float(to_call)), stack)
			raise_sz = maxi(raise_sz, to_call + min_raise)
			return {"action": "raise", "amount": raise_sz}.merged(tag)
		return {"action": "call", "amount": to_call}.merged(tag)

# The opponent cannot see Minjun's current hand. "read" contains only
# public behaviour, legal action limits and the table's stake level.
static func _regular_decision(hole: Array, board: Array, pot: int, due: int, stack: int,
		agg: float, rng: RandomNumberGenerator, rate: float, read: Dictionary) -> Dictionary:
	var strength := table_strength(hole, board)
	var level := int(read.level)
	var skill := 1.0 + 0.25 * level
	var pressure := float(read.pressure)
	var steals := float(read.steals)
	var tight := float(read.tight)
	var style := str(read.style)
	var facing := due > 0
	var price := float(mini(stack, due)) / maxi(pot + mini(stack, due), 1)
	var noise := 0.095 - 0.018 * level
	var value := strength + rng.randf_range(-noise, noise)
	var bluff_roll := rng.randf()
	var sizing_roll := rng.randf()
	var call_at := 0.235 + price * (1.04 + 0.12 * level) - 0.105 * agg
	var raise_at := (0.77 if facing else 0.63) - 0.135 * agg
	var size := 0.32 + 0.38 * agg + sizing_roll * 0.17
	# Park calls a habitual aggressor. Yoon builds the pot early.
	# Do steals from folders. Han traps a raiser before the river.
	var trap := false
	match style:
		"stayer":
			call_at -= 0.07 + skill * pressure * 0.12
			raise_at += 0.06
		"builder":
			size += 0.18 if board.size() <= 3 else 0.05
			raise_at -= 0.06 if board.size() <= 3 else 0.0
		"bluffer":
			rate += tight * 0.13 * skill
			size += 0.11 * tight
		"counter":
			trap = not facing and board.size() < 5 and value > 0.65 and sizing_roll < 0.24 + pressure * 0.44
			call_at += (price - 0.22) * 0.35
	call_at -= skill * (0.055 * pressure + 0.09 * steals)
	# A bluff is an actual bet. A capped actor cannot signal one on a call.
	var can_push := bool(read.can_push) and stack > due
	var weak := strength < 0.40
	var bluff := can_push and weak and bluff_roll < rate * (0.38 if facing else 1.0) * (0.65 if board.is_empty() else 1.0)
	if read.get("multi", false) and facing:
		call_at += 0.025
	if read.get("reraised", false):
		bluff = false
		raise_at += 0.15
		call_at += 0.07
	var minimum := int(read.minimum)
	var inc := maxi(minimum, roundi((pot + due) * size))
	# Higher tables balance the size and frequency of bets on paired boards.
	if level > 0 and board.size() == 5 and strength < 0.72:
		raise_at += 0.06 * level
	if can_push and not trap and (bluff or value >= raise_at):
		return {"action":"raise", "amount":mini(stack, due + inc), "bluff":bluff, "strength":strength}
	if not facing:
		return {"action":"check", "amount":0, "bluff":false, "strength":strength}
	var call := value >= call_at
	return {"action":"call" if call else "fold", "amount":mini(stack, due) if call else 0,
		"bluff":false, "strength":strength}


# Seats run clockwise. A folded hand contributes chips but has no score.
# Each stake threshold creates one pot. An unmatched last bet is returned.
static func settle_pots(committed: Array, scores: Array, button: int) -> Dictionary:
	var payouts: Array[int] = []
	payouts.resize(committed.size())
	payouts.fill(0)
	var winners: Array[int] = []
	var levels := committed.duplicate()
	levels.sort()
	var previous := 0
	for level in levels:
		if level == previous:
			continue
		var owners: Array[int] = []
		var best: Array = []
		var tied: Array[int] = []
		for offset in range(1, committed.size() + 1):
			var seat := (button + offset) % committed.size()
			if committed[seat] < level:
				continue
			owners.append(seat)
			var score: Array = scores[seat]
			if score.is_empty():
				continue
			if best.is_empty() or score > best:
				tied.clear()
				best = score
			if score == best:
				tied.append(seat)
		var width := int(level) - previous
		previous = int(level)
		if owners.size() == 1 or tied.is_empty():
			for seat in owners:
				payouts[seat] += width
			continue
		var chips := width * owners.size()
		# Odd chips go to the first tied seat left of the dealer.
		@warning_ignore("integer_division")
		var share := chips / tied.size()
		for i in tied.size():
			var seat := tied[i]
			payouts[seat] += share + int(i < chips % tied.size())
			if not winners.has(seat):
				winners.append(seat)
	return {"payouts": payouts, "winners": winners}
