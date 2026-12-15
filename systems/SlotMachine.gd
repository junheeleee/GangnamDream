extends RefCounted
class_name SlotMachine

# 심볼 인덱스 상수
const SYM_SEVEN  := 0
const SYM_BAR    := 1
const SYM_CHERRY := 2
const SYM_BELL   := 3
const SYM_LEMON  := 4

const SYMBOL_COUNT := 5

# 표시용 이름 배열 (인덱스 = 심볼 ID)
const SYMBOL_NAMES: Array = ["SEVEN", "BAR", "CHERRY", "BELL", "LEMON"]

# 36 stops per reel. Gross return including stake over all 36³ stops:
# (200 + 8×50 + 216×20 + 216×15 + 3240×3 + 16200×1.5) / 46656 ≈ 90.41%.
const _REEL_STRIP: Array = [
	SYM_SEVEN,   # 1개
	SYM_BAR, SYM_BAR,   # 2개
	SYM_CHERRY, SYM_CHERRY, SYM_CHERRY, SYM_CHERRY, SYM_CHERRY, SYM_CHERRY,  # 6개
	SYM_BELL, SYM_BELL, SYM_BELL, SYM_BELL, SYM_BELL, SYM_BELL,  # 6개
	SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON,
	SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON,
	SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON,
	SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON, SYM_LEMON  # 21개
]

# 심볼별 이모지
func symbol_emoji(idx: int) -> String:
	match idx:
		SYM_SEVEN:  return "7️⃣"
		SYM_BAR:    return "🃏"
		SYM_CHERRY: return "🍒"
		SYM_BELL:   return "🔔"
		SYM_LEMON:  return "🍋"
		_:          return "❓"

# 릴 하나를 돌려 심볼 ID 반환
func _spin_reel(rng: RandomNumberGenerator) -> int:
	var pos: int = rng.randi_range(0, _REEL_STRIP.size() - 1)
	return _REEL_STRIP[pos]

# 메인 스핀 함수
# 반환 Dictionary:
#   reels      : Array[int]   — 3릴 심볼 ID
#   multiplier : float        — 배당 배수 (0.0 = 꽝)
#   is_win     : bool         — 당첨 여부
#   win_type   : String       — 당첨 종류 설명 ("", "1체리", "2체리", "체리3개", "BELL3", "BAR3", "777")
#   symbols    : Array[String]— 심볼 이름 배열 (표시용)
#   emojis     : Array[String]— 이모지 배열 (표시용)
func spin(rng: RandomNumberGenerator) -> Dictionary:
	return evaluate([_spin_reel(rng), _spin_reel(rng), _spin_reel(rng)])

func evaluate(reels: Array) -> Dictionary:
	var r0 := int(reels[0])
	var r1 := int(reels[1])
	var r2 := int(reels[2])

	# 체리 개수 집계
	var cherry_count: int = 0
	for sym in reels:
		if sym == SYM_CHERRY:
			cherry_count += 1

	var multiplier: float = 0.0
	var win_type: String = ""

	# 우선순위: 완전 일치 조합 먼저, 그 다음 부분 조합
	if r0 == SYM_SEVEN and r1 == SYM_SEVEN and r2 == SYM_SEVEN:
		multiplier = 200.0
		win_type = LocaleManager.ui("777 잭팟!", "777 Jackpot!")
	elif r0 == SYM_BAR and r1 == SYM_BAR and r2 == SYM_BAR:
		multiplier = 50.0
		win_type = "BAR BAR BAR"
	elif cherry_count == 3:
		multiplier = 20.0
		win_type = LocaleManager.ui("체리 3개", "3 Cherries")
	elif r0 == SYM_BELL and r1 == SYM_BELL and r2 == SYM_BELL:
		multiplier = 15.0
		win_type = "BELL BELL BELL"
	elif cherry_count == 2:
		multiplier = 3.0
		win_type = LocaleManager.ui("체리 2개", "2 Cherries")
	elif cherry_count == 1:
		multiplier = 1.5
		win_type = LocaleManager.ui("체리 1개", "1 Cherry")
	# else: 꽝 → multiplier = 0.0

	var is_win: bool = multiplier > 0.0

	var symbols: Array = []
	var emojis: Array = []
	for sym in reels:
		symbols.append(SYMBOL_NAMES[sym])
		emojis.append(symbol_emoji(sym))

	return {
		"reels":      reels,
		"multiplier": multiplier,
		"is_win":     is_win,
		"win_type":   win_type,
		"symbols":    symbols,
		"emojis":     emojis,
	}
