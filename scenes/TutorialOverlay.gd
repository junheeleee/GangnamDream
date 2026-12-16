extends Control
class_name TutorialOverlay
## TutorialOverlay — 미니게임 첫 진입 시 뜨는 튜토리얼 오버레이.
## TutorialOverlay.maybe_show("game_id", parent) 한 줄로 붙인다.
## 세션당 1회만 표시 (static _seen 딕셔너리로 추적).

signal dismissed
signal completed

const CARD_BACK_TEX := preload("res://assets/ui/card_back.png")
const CHIP_TEX := preload("res://assets/ui/chips/chip_10k.svg")
const UI_ICON_PATHS := {
	"goal": "res://assets/ui/icons/icon_goal.svg",
	"ap": "res://assets/ui/icons/icon_ap.svg",
	"health": "res://assets/ui/icons/icon_health.svg",
	"invest": "res://assets/ui/icons/icon_invest.svg",
	"scalping": "res://assets/ui/icons/icon_scalping.svg",
	"racetrack": "res://assets/ui/icons/icon_racetrack.svg",
}

# ── 세션 추적 (정적 — 앱 실행 중 유지) ──────────────────────────
static var _seen: Dictionary = {}

static func maybe_show(game_id: String, parent: Control) -> TutorialOverlay:
	if _seen.get(game_id, false):
		return null
	return _show(game_id, parent)

static func force_show(game_id: String, parent: Control) -> TutorialOverlay:
	return _show(game_id, parent)

static func _show(game_id: String, parent: Control) -> TutorialOverlay:
	var slides: Array = _get_slides(game_id)
	if slides.is_empty():
		return null
	_seen[game_id] = true
	var overlay := TutorialOverlay.new()
	overlay._slides = slides
	overlay._game_id = game_id
	parent.add_child(overlay)
	return overlay

# ── 슬라이드 콘텐츠 ─────────────────────────────────────────────
# 각 항목: {icon, title, body}
static func _localized_slide(icon: String, title_ko: String, title_en: String, body_ko: String, body_en: String) -> Dictionary:
	return {
		"icon": icon,
		"title": LocaleManager.ui(title_ko, title_en),
		"body": _clean_body_for_surface(LocaleManager.ui(body_ko, body_en)),
	}

static func _clean_body_for_surface(text: String) -> String:
	var out := text
	var replacements := [
		["7️⃣ 7️⃣ 7️⃣", "777"],
		["🃏 🃏 🃏", "BAR BAR BAR"],
		["🍒 🍒 🍒", LocaleManager.ui("체리 체리 체리", "Cherry Cherry Cherry")],
		["🔔 🔔 🔔", LocaleManager.ui("벨 벨 벨", "Bell Bell Bell")],
		["🍒 🍒", LocaleManager.ui("체리 2개", "Two cherries")],
		["1️⃣", "1."],
		["2️⃣", "2."],
		["3️⃣", "3."],
		["7️⃣", "7"],
		["🍒", LocaleManager.ui("체리", "Cherry")],
		["🔔", LocaleManager.ui("벨", "Bell")],
		["💡 ", LocaleManager.ui("힌트: ", "Tip: ")],
		["💡", LocaleManager.ui("힌트:", "Tip:")],
		["⚠ ", LocaleManager.ui("주의: ", "Warning: ")],
		["⚠", LocaleManager.ui("주의:", "Warning:")],
		["🎉 ", ""],
	]
	for pair in replacements:
		out = out.replace(str(pair[0]), str(pair[1]))

	for token in [
		"🔵 ", "🔴 ", "🟡 ", "🟢 ", "⚫ ", "🟣 ",
		"💰 ", "❤ ", "🧠 ", "💼 ", "📈 ", "🎰 ",
		"🃏 ", "🏇 ", "👥 ", "⭐ ", "📊 ", "📖 ",
		"✨ ", "🚀 ", "🎯 ", "🏠 ",
	]:
		out = out.replace(token, "")
	return out

static func _get_slides(game_id: String) -> Array:
	match game_id:
		"baccarat":
			return [_localized_slide(
				"🃏", "첫 베팅", "Your first bet",
				"칩 금액과 베팅할 쪽을 고르고 딜을 누르세요.",
				"Choose a chip amount and a side, then deal."),
				_localized_slide(
				"🃏",
				"바카라 — 기본 규칙",
				"Baccarat — Basic Rules",
				(
					"카드 합이 [b]9에 가까운[/b] 쪽이 이겨요!\n"
					+ "10·J·Q·K = [b]0점[/b]  /  A = [b]1점[/b]  /  나머지 = 숫자 그대로\n\n"
					+ "[color=#4a9eff]🔵 뱅커 베팅[/color] — 이기면 베팅금의 [b]0.95배[/b] 수익\n"
					+ "   (5% 커미션, 하지만 이길 확률이 제일 높아요)\n"
					+ "[color=#ff5555]🔴 플레이어 베팅[/color] — 이기면 [b]1배[/b] 수익\n"
					+ "[color=#f0c040]🟡 타이 베팅[/color] — 이기면 [b]8배[/b] 수익\n"
					+ "   (두 패가 완전히 같을 때만 — 잘 안 나와요!)\n\n"
					+ "[color=#aaffaa]💡 처음이라면 [b]뱅커[/b]에 꾸준히 베팅해보세요.\n"
					+ "   카지노 게임 중 손실이 제일 적은 베팅이에요.[/color]"
				),
				(
					"Bet on which hand lands closest to [b]9[/b].\n"
					+ "10/J/Q/K = [b]0[/b]  /  A = [b]1[/b]  /  other cards keep their value\n\n"
					+ "[color=#4a9eff]🔵 Banker[/color] — pays [b]0.95x[/b] profit when it wins\n"
					+ "   (5% commission, but the strongest base odds)\n"
					+ "[color=#ff5555]🔴 Player[/color] — pays [b]1x[/b] profit\n"
					+ "[color=#f0c040]🟡 Tie[/color] — pays [b]8x[/b] profit\n"
					+ "   (only when both hands tie exactly)\n\n"
					+ "[color=#aaffaa]💡 New players should start with steady [b]Banker[/b] bets.\n"
					+ "   It is one of the lowest-loss casino bets.[/color]"
				)
			)]
		"blackjack":
			return [_localized_slide(
				"🂡",
				"블랙잭 — 기본 규칙",
				"Blackjack — Basic Rules",
				(
					"[b]21[/b]에 가장 가깝게 만들어야 해요!\n"
					+ "A = 1 또는 11  /  J·Q·K = 10  /  나머지 = 숫자\n\n"
					+ "[b][히트][/b]  카드 1장 더 받기\n"
					+ "[b][스탠드][/b]  이 패로 승부\n"
					+ "[b][더블다운][/b]  베팅 2배 + 카드 딱 1장만 더\n"
					+ "[b][스플릿][/b]  같은 카드 2장이면 두 패로 나누기\n\n"
					+ "딜러는 A를 11로 세는 [b]소프트17[/b]에서는 더 받고, 그 밖의 17 이상에서는 멈춰요.\n"
					+ "21을 넘으면 [color=#ff5555][b]버스트[/b][/color] — 자동 패배!\n"
					+ "처음 2장이 A+10이면 [color=#f0c040][b]블랙잭[/b][/color] — 1.5배 수익!\n\n"
					+ "[color=#aaffaa]💡 화면의 [b]힌트 보기[/b] 버튼을 누르면\n"
					+ "   지금 상황에서 최선의 선택을 알려줘요![/color]"
				),
				(
					"Get as close to [b]21[/b] as possible without going over.\n"
					+ "A = 1 or 11  /  J/Q/K = 10  /  other cards keep their value\n\n"
					+ "[b][Hit][/b]  Take one more card\n"
					+ "[b][Stand][/b]  Keep this hand\n"
					+ "[b][Double][/b]  Double the bet and take exactly one card\n"
					+ "[b][Split][/b]  Split two equal cards into two hands\n\n"
					+ "The dealer draws on [b]soft 17[/b] (an ace counted as 11) and stops on all other totals of 17 or more.\n"
					+ "Over 21 is a [color=#ff5555][b]bust[/b][/color] — instant loss.\n"
					+ "A+10 on the first two cards is [color=#f0c040][b]blackjack[/b][/color] — 1.5x profit.\n\n"
					+ "[color=#aaffaa]💡 Use [b]Show Hint[/b] to see the basic-strategy move.[/color]"
				)
			)]
		"holdem":
			return [
				_localized_slide(
					"♠",
					"텍사스 홀덤 — 기본 규칙",
					"Texas Hold'em — Basic Rules",
					(
						"내 [b]2장[/b] + 공개 [b]5장[/b] 중 최강 [b]5장[/b] 조합!\n\n"
						+ "[b][콜][/b]  상대방 베팅에 맞추기\n"
						+ "[b][레이즈][/b]  더 많이 베팅하기\n"
						+ "[b][체크][/b]  그냥 넘기기 (베팅 없을 때만)\n"
						+ "[b][폴드][/b]  포기 (베팅금 포기)\n\n"
						+ "[color=#aaffaa]💡 내 패 점수는 승률이 아니에요.\n"
						+ "   점수만으로는 콜이 이득인지([b]+EV[/b]) 알 수 없어요.[/color]"
					),
					(
						"Build the best [b]5-card[/b] hand from your [b]2 hole cards[/b] and [b]5 community cards[/b].\n\n"
						+ "[b][Call][/b]  Match the current bet\n"
						+ "[b][Raise][/b]  Put in more money\n"
						+ "[b][Check][/b]  Pass when no bet is owed\n"
						+ "[b][Fold][/b]  Give up the hand and your committed chips\n\n"
						+ "[color=#aaffaa]💡 Your hand score is not a win probability.\n"
						+ "   The score alone cannot tell you if a call is profitable ([b]+EV[/b]).[/color]"
					)
				),
				_localized_slide(
					"🏆",
					"홀덤 — 패 순위 (강한 순)",
					"Hold'em — Hand Rankings",
					(
						"[b]1위[/b]  로열 플러시  — A K Q J 10 같은 무늬\n"
						+ "[b]2위[/b]  스트레이트 플러시  — 연속 숫자 + 같은 무늬\n"
						+ "[b]3위[/b]  포카드  — 같은 숫자 4장\n"
						+ "[b]4위[/b]  풀하우스  — 쓰리카드 + 원페어\n"
						+ "[b]5위[/b]  플러시  — 같은 무늬 5장\n"
						+ "[b]6위[/b]  스트레이트  — 연속 숫자 5장\n"
						+ "[b]7위[/b]  쓰리카드  — 같은 숫자 3장\n"
						+ "[b]8위[/b]  투페어  — 페어 2쌍\n"
						+ "[b]9위[/b]  원페어  — 같은 숫자 2장\n"
						+ "[b]10위[/b]  하이카드  — 아무것도 없을 때 가장 높은 카드\n\n"
						+ "[color=#aaffaa]💡 처음엔 페어 이상이 나오면 레이즈해보세요![/color]"
					)
					,
					(
						"[b]1[/b]  Royal Flush — A K Q J 10, same suit\n"
						+ "[b]2[/b]  Straight Flush — sequence, same suit\n"
						+ "[b]3[/b]  Four of a Kind — four cards of one rank\n"
						+ "[b]4[/b]  Full House — three of a kind + pair\n"
						+ "[b]5[/b]  Flush — five cards, same suit\n"
						+ "[b]6[/b]  Straight — five-card sequence\n"
						+ "[b]7[/b]  Three of a Kind — three cards of one rank\n"
						+ "[b]8[/b]  Two Pair — two separate pairs\n"
						+ "[b]9[/b]  One Pair — one pair\n"
						+ "[b]10[/b]  High Card — no made hand\n\n"
						+ "[color=#aaffaa]💡 Early on, consider raising when you make at least a pair.[/color]"
					)
				)
			]
		"slot":
			return [_localized_slide(
				"🎰",
				"슬롯머신 — 기본 규칙",
				"Slot Machine — Basic Rules",
				(
					"[b]SPIN[/b] 버튼을 눌러 3개 릴을 돌려요!\n"
					+ "배당은 원금을 포함해요.\n\n"
					+ "[color=#f0c040][b]7️⃣ 7️⃣ 7️⃣[/b][/color]  = [b]200배[/b]  🎉 대박 잭팟!\n"
					+ "[b]BAR BAR BAR[/b]  = [b]50배[/b]\n"
					+ "[b]🍒 🍒 🍒[/b]  = [b]20배[/b]\n"
					+ "[b]🔔 🔔 🔔[/b]  = [b]15배[/b]\n"
					+ "[b]🍒 🍒[/b]  (딱 2개)  = [b]3배[/b]\n"
					+ "[b]🍒[/b]  (1개)  = [b]1.5배[/b]  (작은 당첨)\n\n"
					+ "[color=#aaffaa]💡 레몬 세 개는 꽝이에요.\n"
					+ "   판돈을 올려도 당첨 확률은 같아요.[/color]"
				),
				(
					"Press [b]SPIN[/b] to roll the three reels.\n"
					+ "Payouts include your stake.\n\n"
					+ "[color=#f0c040][b]7 7 7[/b][/color]  = [b]200x[/b] jackpot\n"
					+ "[b]BAR BAR BAR[/b]  = [b]50x[/b]\n"
					+ "[b]Cherry Cherry Cherry[/b]  = [b]20x[/b]\n"
					+ "[b]Bell Bell Bell[/b]  = [b]15x[/b]\n"
					+ "[b]Two cherries[/b]  = [b]3x[/b]\n"
					+ "[b]One cherry[/b]  = [b]1.5x[/b]\n\n"
					+ "[color=#aaffaa]💡 Three lemons pay nothing.\n"
					+ "   Bet size does not change the odds.[/color]"
				)
			)]
		"roulette":
			return [_localized_slide(
				"🎡",
				"룰렛 — 기본 규칙",
				"Roulette — Basic Rules",
				(
					"0~36 숫자 중 하나에 공이 떨어져요.\n"
					+ "베팅 후 [b]SPIN[/b]을 누르세요!\n\n"
					+ "[b]쉬운 베팅 (약 48.6% 확률) → 1배 수익[/b]\n"
					+ "  🔴 빨강 / ⚫ 검정  /  홀수 / 짝수\n"
					+ "  낮음(1-18) / 높음(19-36)\n\n"
					+ "[b]중간 베팅 (약 32.4%) → 2배 수익[/b]\n"
					+ "  1묶음(1-12) / 2묶음(13-24) / 3묶음(25-36)\n\n"
					+ "[b]단일숫자 (2.7%) → 35배 수익[/b]\n"
					+ "  숫자 하나를 정확히 맞추면 대박!\n\n"
					+ "[color=#ff5555]⚠ 0이 나오면 빨강/검정/홀짝 등 모두 패배해요.[/color]\n"
					+ "[color=#aaffaa]💡 처음이라면 빨강 또는 검정부터 해보세요![/color]"
				),
				(
					"The ball lands on one number from 0 to 36.\n"
					+ "Place a bet, then press [b]SPIN[/b].\n\n"
					+ "[b]Even-money bets (about 48.6%) → 1x profit[/b]\n"
					+ "  Red / Black / Odd / Even / Low / High\n\n"
					+ "[b]Dozens (about 32.4%) → 2x profit[/b]\n"
					+ "  1-12 / 13-24 / 25-36\n\n"
					+ "[b]Straight number (2.7%) → 35x profit[/b]\n"
					+ "  Hit the exact number for the biggest standard payout.\n\n"
					+ "[color=#ff5555]⚠ If 0 hits, red/black/odd/even style bets lose.[/color]\n"
					+ "[color=#aaffaa]💡 New players should start with red or black.[/color]"
				)
			)]
		"bigwheel":
			return [_localized_slide(
				"🎯",
				"빅휠 — 기본 규칙",
				"Big Wheel — Basic Rules",
				(
					"먼저 [b]구역 하나[/b]를 고르세요. 배당은 원금을 뺀 수익이에요.\n\n"
					+ "[color=#e74c3c]🔴 1배[/color]  24칸 — 제일 많이 있어요 (이기기 쉬움)\n"
					+ "[color=#3498db]🔵 2배[/color]  15칸\n"
					+ "[color=#2ecc71]🟢 5배[/color]  7칸\n"
					+ "[color=#f39c12]🟡 10배[/color]  4칸\n"
					+ "[color=#9b59b6]🟣 20배[/color]  2칸\n"
					+ "[color=#f1c40f]조커 A · B 45:1[/color]  각 1칸, 따로 베팅해요.\n\n"
					+ "[color=#aaffaa]💡 처음이라면 [b]1배[/b]로 시작해보세요.\n"
					+ "   가장 자주 이길 수 있어요![/color]"
				),
				(
					"Bet on the segment where the [b]pointer stops[/b].\n\n"
					+ "[color=#e74c3c]Red 1x[/color]  24 slots — most common\n"
					+ "[color=#3498db]Blue 2x[/color]  15 slots\n"
					+ "[color=#2ecc71]Green 5x[/color]  7 slots\n"
					+ "[color=#f39c12]Yellow 10x[/color]  4 slots\n"
					+ "[color=#9b59b6]Purple 20x[/color]  2 slots\n"
					+ "[color=#f1c40f]Jokers A and B 45:1[/color]  1 slot each, separate bets\n\n"
					+ "[color=#aaffaa]💡 Start with [b]1x[/b] if you want frequent wins.[/color]"
				)
			)]
		"daisai":
			return [_localized_slide(
				"🎲",
				"다이사이 — 기본 규칙",
				"Dai Sai — Basic Rules",
				(
					"세 개의 주사위를 굴려 결과에 베팅하는 게임이에요.\n\n"
					+ "[b]BIG[/b]  합계 11~17  → [b]1배[/b] 수익\n"
					+ "[b]SMALL[/b]  합계 4~10  → [b]1배[/b] 수익\n"
					+ "단, [color=#ff5555][b]트리플[/b][/color]이 나오면 BIG/SMALL은 패배!\n\n"
					+ "[b]싱글[/b]  선택 숫자가 나온 개수만큼 수익\n"
					+ "[b]페어[/b]  같은 숫자 2개 이상 → [b]8배[/b]\n"
					+ "[b]ANY TRIPLE[/b]  아무 트리플 → [b]24배[/b]\n"
					+ "[b]특정 트리플[/b]  예: 333 정확히 → [b]150배[/b]\n"
					+ "[b]합계 베팅[/b]  4~17 합계를 정확히 맞추면 6~60배\n\n"
					+ "[color=#aaffaa]💡 처음이라면 BIG/SMALL로 흐름을 보고,\n"
					+ "   대박을 노릴 때만 트리플이나 합계에 소액 베팅하세요.[/color]"
				),
				(
					"Roll three dice and bet on the result.\n\n"
					+ "[b]BIG[/b]  Total 11-17  → [b]1x[/b] profit\n"
					+ "[b]SMALL[/b]  Total 4-10  → [b]1x[/b] profit\n"
					+ "But any [color=#ff5555][b]triple[/b][/color] makes BIG/SMALL lose.\n\n"
					+ "[b]Single[/b]  Pays by how many times your number appears\n"
					+ "[b]Pair[/b]  Two or more of the same number → [b]8x[/b]\n"
					+ "[b]Any Triple[/b]  Any triple → [b]24x[/b]\n"
					+ "[b]Specific Triple[/b]  Exact triple, e.g. 333 → [b]150x[/b]\n"
					+ "[b]Total[/b]  Exact total from 4-17 pays 6x-60x\n\n"
					+ "[color=#aaffaa]💡 Start with BIG/SMALL, then use small stakes for triples or totals.[/color]"
				)
			)]
		"scalping":
			return [_localized_slide(
				"⚡",
				"스캘핑 트레이딩 — 기본 규칙",
				"Scalping Trading — Basic Rules",
				(
					"[b]60초[/b] 안에 사고 팔아 수익을 내세요!\n\n"
					+ "[b]캔들 차트 읽는 법[/b]\n"
					+ "  🟢 초록 막대 = 가격 [b]오름[/b]\n"
					+ "  🔴 빨간 막대 = 가격 [b]내림[/b]\n\n"
					+ "[b]이동평균선[/b]\n"
					+ "  [color=#f0c040]노란선 MA5[/color] = 5개 평균 (단기 추세)\n"
					+ "  [color=#4a90e8]파란선 MA20[/color] = 20개 평균 (장기 추세)\n\n"
					+ "노란선이 파란선 [b]위[/b]로 올라오면 → [color=#00c896][b]BUY 신호[/b][/color]\n"
					+ "노란선이 파란선 [b]아래[/b]로 내려오면 → [color=#ff5252][b]SELL 신호[/b][/color]\n\n"
					+ "[color=#aaffaa]💡 타이밍이 전부예요!\n"
					+ "   수익이 나면 빨리 파세요 — 60초는 짧아요![/color]"
				),
				(
					"Buy and sell within [b]60 seconds[/b] to lock in profit.\n\n"
					+ "[b]Candles[/b]\n"
					+ "  Green bars mean price moved [b]up[/b]\n"
					+ "  Red bars mean price moved [b]down[/b]\n\n"
					+ "[b]Moving averages[/b]\n"
					+ "  [color=#f0c040]Yellow MA5[/color] = short-term trend\n"
					+ "  [color=#4a90e8]Blue MA20[/color] = long-term trend\n\n"
					+ "Yellow crossing [b]above[/b] blue → [color=#00c896][b]BUY signal[/b][/color]\n"
					+ "Yellow crossing [b]below[/b] blue → [color=#ff5252][b]SELL signal[/b][/color]\n\n"
					+ "[color=#aaffaa]💡 Timing is everything. If you are ahead, take profit quickly.[/color]"
				)
			)]
		"trading", "invest":
			return [_localized_slide(
				"📊",
				"투자 화면 — 기본 규칙",
				"Investment Screen — Basic Rules",
				(
					"종목을 선택하고 사고팔아 자산을 늘려요!\n\n"
					+ "[b]캔들 차트 읽는 법[/b]\n"
					+ "  🟢 초록 막대 = 그달 가격이 [b]올랐어요[/b]\n"
					+ "  🔴 빨간 막대 = 그달 가격이 [b]내렸어요[/b]\n\n"
					+ "[b]이동평균선[/b]\n"
					+ "  [color=#f0c040]노란선 MA5[/color] = 5개월 평균 (단기)\n"
					+ "  [color=#4a90e8]파란선 MA20[/color] = 20개월 평균 (장기)\n"
					+ "  → 노란선이 파란선 위로 오면 상승 신호!\n\n"
					+ "[b]매수[/b] = 종목 사기  /  [b]매도[/b] = 종목 팔기\n"
					+ "보유 중인 종목의 [b]손익(%)[/b]이 실시간으로 표시돼요.\n\n"
					+ "[color=#aaffaa]💡 처음엔 [b]코스피 ETF[/b]나 [b]S&P500[/b]처럼\n"
					+ "   변동성이 낮은 종목부터 시작해보세요![/color]"
				),
				(
					"Pick an asset, buy or sell, and grow your net worth.\n\n"
					+ "[b]Candles[/b]\n"
					+ "  Green bars mean the monthly price moved [b]up[/b]\n"
					+ "  Red bars mean the monthly price moved [b]down[/b]\n\n"
					+ "[b]Moving averages[/b]\n"
					+ "  [color=#f0c040]Yellow MA5[/color] = 5-month average\n"
					+ "  [color=#4a90e8]Blue MA20[/color] = 20-month average\n"
					+ "  Yellow above blue usually signals strength.\n\n"
					+ "[b]Buy[/b] adds a position. [b]Sell[/b] closes part or all of it.\n"
					+ "Your current profit/loss is shown in real time.\n\n"
					+ "[color=#aaffaa]💡 Start with lower-volatility assets such as KOSPI ETF or S&P 500.[/color]"
				)
			)]
		"racetrack":
			var rules := LocaleManager.ui(
				"[b]마권 고르기[/b]\n연승    한 마리가 1착 또는 2착\n단승    한 마리가 1착\n복승    두 마리가 순서와 관계없이 1착과 2착\n삼쌍승    세 마리가 고른 순서대로 1착, 2착, 3착\n\n말을 고른 뒤 금액을 확인하고 베팅하세요.\n별은 최근 성적입니다. 결과를 보장하지 않습니다.\n\n[color=#ff8981]경마는 중독될 수 있고 베팅한 돈을 모두 잃을 수 있습니다.[/color]",
				"[b]Choose a ticket[/b]\nPlace    One horse finishes first or second.\nWin    One horse finishes first.\nQuinella    Pick the top two in either order.\nTrifecta    Pick the top three in exact order.\n\nPick your horses and check the stake before betting.\nStars show recent form. They do not guarantee a win.\n\n[color=#ff8981]Gambling can be addictive. You can lose your entire stake.[/color]")
			var exacta := "\n" + preload("res://scenes/ui/CasinoSheet.gd").line("exacta") + "    " + preload("res://scenes/ui/CasinoSheet.gd").line("exacta_rule")
			return [{
				"icon": "racetrack",
				"title": LocaleManager.ui("경마 기본 규칙", "Horse Racing Basics"),
				"body": rules.insert(rules.find("\n\n"), exacta)
			}]
		"story_guide":
			return [
				_localized_slide("ap", "장면에서 선택하기", "Choosing in a scene",
					"대사가 나오면 확인 버튼을 한 번 눌러 문장을 끝까지 펼치세요. 다시 누르면 다음 대사로 넘어갑니다.\n\n선택지가 나타나면 방향키나 방향 패드로 답을 고르고 확인하세요. 지난 대사는 상단의 대화 기록에서 다시 읽을 수 있습니다.",
					"Press confirm once to reveal the rest of a line, then again to advance.\n\nWhen choices appear, use the arrows or D-pad to highlight an answer and confirm it. Open Dialogue History at the top to reread an earlier line."),
				{"icon":"invest","title":LocaleManager.ui("순자산과 현금","Net worth and cash"),
					"body":preload("res://systems/LifePaths.gd").line("moneyHelp")},
				_localized_slide("health", "건강과 정신력", "Health and mental state",
					"건강은 민준의 몸 상태, 정신력은 마음의 여력을 보여 줍니다. 시간이 흐르거나 선택의 대가를 치르면 수치가 달라집니다.\n\n장면 설정에서 글자 크기와 출력 속도를 조절할 수 있습니다.",
					"Health shows how Minjun is doing physically. Mental state shows how much strain he can bear. Both can change as time passes and choices take their toll.\n\nOpen Scene Settings to adjust text size and reading speed."),
			]
		"core_loop_v2":
			return [
				_localized_slide(
					"goal",
					"한 달에 네 번 쓸 수 있는 여력",
					"Four Weeks of Capacity",
					(
						"민준에게는 이번 달을 버틸 [b]주간 여력 네 개[/b]가 있습니다.\n"
							+ "숫자가 높을수록 한 주에 더 많은 일을 밀어붙일 수 있습니다.\n\n"
							+ "좋은 여력을 지금 써도 되고, 더 급한 주를 위해 남겨도 됩니다.\n"
							+ "한 번 쓴 여력은 다시 굴리거나 되돌릴 수 없습니다."
					),
					(
						"Minjun has [b]four weekly capacity pieces[/b] for the month.\n"
							+ "A higher number can push an obligation further in one week.\n\n"
							+ "Spend a strong week now, or save it for something more urgent.\n"
							+ "Once spent, a capacity piece cannot be rerolled or taken back."
					)
				),
				_localized_slide(
					"ap",
					"같은 한 주를 두 곳에 쓸 수 없다",
					"One Week Cannot Serve Two Places",
					(
						"아래에서 여력 하나를 고른 뒤, 서울 보드의 [b]사람·직업·생계·회복[/b] 중\n"
							+ "한 곳에 놓습니다. 확정하기 전에는 늘어날 진전과 대가를 정확히 볼 수 있습니다.\n\n"
							+ "다른 곳에 시간을 쓰는 동안에도 마감과 세계의 시간은 흐릅니다.\n"
							+ "낮은 숫자도 실패로 되감기지 않고, 한 주의 흔적으로 남습니다."
					),
					(
						"Choose one capacity piece below, then place it on one [b]person, career,\n"
							+ "livelihood, or recovery[/b] node. Before confirming, you see the exact progress and cost.\n\n"
							+ "Deadlines and the city's time keep moving while you work elsewhere.\n"
							+ "Even a weak week moves forward and leaves a trace instead of resetting."
					)
				),
				_localized_slide(
					"health",
					"클록이 차면 장면이 열린다",
					"Progress Opens the Scene",
					(
						"한 일의 진행이 끝까지 차면 편의점 근무, 문서 작성, 통화 같은\n"
							+ "[b]실제 수행 장면[/b]이 열립니다. 대화의 성공을 숫자로 판정하지는 않습니다.\n\n"
							+ "방향키로 이동하고, 확인 버튼으로 고르며, 확정 전에는 취소 버튼으로 돌아갑니다.\n"
							+ "민준이 모르는 만남과 위기는 그 주가 왔을 때 따로 찾아옵니다."
					),
					(
						"Fill an obligation's progress to open its [b]actual performance scene[/b]:\n"
							+ "a shift, a document, or a phone call. A number never decides whether a relationship succeeds.\n\n"
							+ "Move with the directional controls, confirm to choose, and cancel before commitment.\n"
							+ "Meetings and pressure Minjun cannot predict arrive when their week comes."
					)
				)
			]
		"main_game":
			const Paths := preload("res://systems/LifePaths.gd")
			return [
				{"icon":"goal","title":Paths.line("onfile"),"body":Paths.line("intro")+"\n\n"+Paths.line("years")},
				{"icon":"invest","title":Paths.line("now"),"body":Paths.line("moneyHelp")},
				{"icon":"ap","title":Paths.line("record"),"body":Paths.line("weekHelp")},
			]
	return []

# ── 인스턴스 ─────────────────────────────────────────────────────
var _slides: Array = []
var _game_id: String = ""
var _slide_idx: int = 0

var _font: Font
var _font_bold: Font
var _body_lbl: RichTextLabel
var _guide_close: Button
var _previous_btn: Button
var _page_lbl: Label
var _next_btn: Button
var _icon_tex: TextureRect
var _title_lbl: Label
var _ui_icon_cache: Dictionary = {}
var _previous_focus: Control = null
var _last_advance_frame: int = -1
var _fresh_input_required := true
var _fresh_input_ready_frame := 0
var _completed_run := false
var _closing := false

func _ready() -> void:
	_font      = FontKit.ui_regular()
	_font_bold = FontKit.ui_bold()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 200
	_build_ui()
	if _game_id == "story_guide":
		ControllerHints.input_mode_changed.connect(_refresh_guide_shortcuts.unbind(2))
	_show_slide(0)
	_arm_fresh_input_gate()
	var owner := get_viewport().gui_get_focus_owner()
	if owner is Control and not is_ancestor_of(owner):
		_previous_focus = owner as Control
	_next_btn.grab_focus()
	set_process(true)

func _process(_delta: float) -> void:
	if not is_instance_valid(_next_btn):
		return
	if _fresh_input_required \
			and Engine.get_process_frames() >= _fresh_input_ready_frame \
			and not _advance_input_is_held():
		_fresh_input_required = false
		_next_btn.disabled = false
	var owner := get_viewport().gui_get_focus_owner()
	if owner == _next_btn or (owner != null and is_ancestor_of(owner)):
		return
	if owner is Control and _game_id != "story_guide":
		_previous_focus = owner as Control
	_next_btn.grab_focus()

func _input(event: InputEvent) -> void:
	ControllerHints.track_input_source(event)
	# A regular tutorial has only Next. GUI focus alone does not consume
	# edge directions and table shortcuts in the parent's _unhandled_input.
	if _game_id != "story_guide":
		if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			ControllerHints.suspend_table_stick(get_parent() as Control, event)
			get_viewport().set_input_as_handled()
			return
		if event.is_action("ui_left") or event.is_action("ui_right") \
				or event.is_action("ui_up") or event.is_action("ui_down") \
				or event.is_action("ui_focus_next") or event.is_action("ui_focus_prev") \
				or ControllerHints.secondary_pressed(event) or ControllerHints.details_pressed(event):
			get_viewport().set_input_as_handled()
			return
	# Focused guide buttons own confirm. Dispatch once on press, including
	# Previous and Close, before the generic tutorial advance can see it.
	if _game_id == "story_guide" and event.is_action("ui_accept"):
		if event.is_action_pressed("ui_accept") and not _fresh_input_required:
			var focused := get_viewport().gui_get_focus_owner() as Button
			if is_instance_valid(focused) and is_ancestor_of(focused) and not focused.disabled:
				focused.pressed.emit()
			else:
				_on_next()
		get_viewport().set_input_as_handled()
		return
	if _game_id == "story_guide" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_dismiss(false)
		return
	# The tutorial owns the whole first-entry surface, not only its focused Next
	# button. Consume tab and major navigation in the early input phase so the
	# surface behind this overlay cannot switch tabs/pages or change a stake.
	# Still pass trigger press/release through ControllerHints so its hysteresis
	# latch cannot emerge from the modal in a stale held state.
	if _is_major_input_event(event):
		var direction := ControllerHints.major_direction(event)
		if _game_id == "story_guide" and direction != 0 and not _fresh_input_required:
			var page := clampi(_slide_idx + direction, 0, _slides.size() - 1)
			if page != _slide_idx:
				_slide_idx = page
				_show_slide(page)
		get_viewport().set_input_as_handled()
		return
	if event.is_action("gd_tab_prev") or event.is_action("gd_tab_next"):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton \
			and int((event as InputEventJoypadButton).button_index) in [
				JOY_BUTTON_LEFT_SHOULDER,
				JOY_BUTTON_RIGHT_SHOULDER,
			]:
		get_viewport().set_input_as_handled()
		return
	# Focused buttons consume GUI input before _unhandled_input. Reject keyboard
	# repeats and the second edge of a pointer double-click here so neither path
	# can advance a newly displayed slide.
	if event is InputEventKey and (event as InputEventKey).echo:
		if event.is_action("ui_accept") or event.is_action("ui_cancel"):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT \
				and mouse_event.pressed and mouse_event.double_click:
			get_viewport().set_input_as_handled()

func _is_major_input_event(event: InputEvent) -> bool:
	if event.is_action("gd_major_prev") or event.is_action("gd_major_next"):
		return true
	if event is InputEventJoypadMotion:
		var axis := (event as InputEventJoypadMotion).axis
		return axis == JOY_AXIS_TRIGGER_LEFT or axis == JOY_AXIS_TRIGGER_RIGHT
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		if event.is_action("ui_accept") or event.is_action("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	if _fresh_input_required:
		if event.is_action("ui_accept") or event.is_action("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		_on_next()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_dismiss(false)
		get_viewport().set_input_as_handled()

func _advance_input_is_held() -> bool:
	return Input.is_action_pressed("ui_accept") \
		or Input.is_action_pressed("ui_cancel") \
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func _arm_fresh_input_gate() -> void:
	if _game_id != "story_guide":
		ControllerHints.suspend_table_stick(get_parent() as Control)
	_fresh_input_required = true
	_fresh_input_ready_frame = Engine.get_process_frames() + 1
	if is_instance_valid(_next_btn):
		_next_btn.disabled = true

func _exit_tree() -> void:
	# The session guard is provisional until the first-entry explanation is
	# actually completed. Parent teardown or a scene change must not lose it.
	if _game_id == "core_loop_v2" and not _completed_run:
		_seen.erase(_game_id)

func _f(n: Object, bold: bool = false) -> void:
	var ft: Font = _font_bold if bold else _font
	if ft and n:
		n.add_theme_font_override("font", ft)
		if n is RichTextLabel:
			n.add_theme_font_override("normal_font", ft)
			n.add_theme_font_override("bold_font", _font_bold if _font_bold else ft)

func _build_ui() -> void:
	# 배경 (어두운 반투명 오버레이)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 0.82)
	add_child(bg)

	# 카드 패널 (중앙 정렬)
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left   = -320
	card.offset_right  = 320
	card.offset_top    = -192 if _game_id == "story_guide" else -258
	card.offset_bottom = 192 if _game_id == "story_guide" else 258
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color             = Color("#090b0f")
	card_sb.border_color         = Color("#4b5562")
	card_sb.set_border_width_all(1)
	card_sb.border_width_left = 4
	card_sb.set_corner_radius_all(3)
	card_sb.content_margin_left   = 28
	card_sb.content_margin_right  = 28
	card_sb.content_margin_top    = 24
	card_sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", card_sb)
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	vbox.add_child(header)
	_icon_tex = TextureRect.new()
	_icon_tex.custom_minimum_size = Vector2(36, 36)
	_icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_icon_tex)
	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color("#f0f3f6"))
	_f(_title_lbl, true)
	header.add_child(_title_lbl)
	if _game_id == "story_guide":
		var close := Button.new()
		_guide_close = close
		close.text = LocaleManager.ui("닫기", "Close")
		close.custom_minimum_size = Vector2(70, 40)
		close.pressed.connect(_dismiss.bind(false))
		header.add_child(close)

	# 구분선
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#343a43")
	vbox.add_child(sep)

	# 본문
	_body_lbl = RichTextLabel.new()
	_body_lbl.bbcode_enabled = true
	_body_lbl.scroll_active = true
	_body_lbl.fit_content = false
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.custom_minimum_size = Vector2(0, 80)
	_body_lbl.add_theme_constant_override("line_separation", 4)
	_body_lbl.add_theme_font_size_override("normal_font_size", 16)
	_body_lbl.add_theme_color_override("default_color", Color("#c8d0da"))
	_f(_body_lbl)
	vbox.add_child(_body_lbl)

	# 하단 행 (페이지 + 버튼)
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 12)
	vbox.add_child(bottom_row)

	_page_lbl = Label.new()
	_page_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_lbl.add_theme_font_size_override("font_size", 17)
	_page_lbl.add_theme_color_override("font_color", Color("#7d8794"))
	_f(_page_lbl)
	bottom_row.add_child(_page_lbl)
	if _game_id == "story_guide":
		_previous_btn = Button.new()
		_previous_btn.text = LocaleManager.ui("이전", "Previous")
		_previous_btn.custom_minimum_size = Vector2(92, 44)
		_previous_btn.pressed.connect(func():
			if _slide_idx > 0:
				_slide_idx -= 1
				_show_slide(_slide_idx)
				if _slide_idx == 0:
					_next_btn.grab_focus())
		bottom_row.add_child(_previous_btn)

	_next_btn = Button.new()
	_next_btn.custom_minimum_size = Vector2(180, 44)
	_next_btn.add_theme_font_size_override("font_size", 16)
	# Keyboard/pad activation and pointer clicks commit on the same press edge.
	# _on_next guards that edge when BaseButton and _unhandled_input both see it.
	_next_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	var btn_sb := StyleBoxFlat.new()
	btn_sb.bg_color = Color("#151a20")
	btn_sb.border_color = Color("#788390")
	btn_sb.border_width_left = 1; btn_sb.border_width_right = 1
	btn_sb.border_width_top = 1; btn_sb.border_width_bottom = 1
	btn_sb.set_corner_radius_all(3)
	btn_sb.content_margin_left  = 16
	btn_sb.content_margin_right = 16
	_next_btn.add_theme_stylebox_override("normal", btn_sb)
	var btn_hov := btn_sb.duplicate()
	btn_hov.bg_color = Color("#20262d")
	btn_hov.border_color = Color("#dce3eb")
	_next_btn.add_theme_stylebox_override("hover", btn_hov)
	var btn_focus := btn_hov.duplicate()
	btn_focus.set_border_width_all(3)
	_next_btn.add_theme_stylebox_override("focus", btn_focus)
	_next_btn.add_theme_color_override("font_color", Color("#f0f3f6"))
	_next_btn.add_theme_color_override("font_focus_color", Color("#ffffff"))
	_f(_next_btn, true)
	_next_btn.pressed.connect(_on_next)
	bottom_row.add_child(_next_btn)

func _show_slide(idx: int) -> void:
	if idx >= _slides.size():
		_dismiss()
		return
	if is_instance_valid(_previous_btn):
		_previous_btn.disabled = idx == 0
	_body_lbl.scroll_to_line(0)
	var slide: Dictionary = _slides[idx]
	_set_slide_icon(slide)
	_title_lbl.text = str(slide.get("title", ""))
	_body_lbl.text  = str(slide.get("body", ""))

	var total: int = _slides.size()
	if total > 1:
		_page_lbl.text = "%d / %d" % [idx + 1, total]
	else:
		_page_lbl.text = ""

	if idx < total - 1:
		_next_btn.text = LocaleManager.ui("다음 ›", "Next ›")
	else:
		_next_btn.text = LocaleManager.ui("이해했어요", "Got it")
	if _game_id == "story_guide":
		_refresh_guide_shortcuts()
		# Keep all four edges inside the modal; automatic geometric search can
		# otherwise land on a title command visible behind the dimmed panel.
		for button: Button in [_guide_close, _previous_btn, _next_btn]:
			var here := button.get_path_to(button)
			button.focus_neighbor_left = here
			button.focus_neighbor_right = here
			button.focus_neighbor_top = here
			button.focus_neighbor_bottom = here
		var first := _next_btn if _previous_btn.disabled else _previous_btn
		_guide_close.focus_neighbor_bottom = _guide_close.get_path_to(first)
		_guide_close.focus_next = _guide_close.focus_neighbor_bottom
		_guide_close.focus_previous = _guide_close.get_path_to(_next_btn)
		_next_btn.focus_neighbor_top = _next_btn.get_path_to(_guide_close)
		_next_btn.focus_neighbor_left = _next_btn.get_path_to(first)
		_next_btn.focus_next = _next_btn.focus_neighbor_top
		_next_btn.focus_previous = _next_btn.get_path_to(_guide_close if _previous_btn.disabled else _previous_btn)
		_previous_btn.focus_neighbor_top = _previous_btn.get_path_to(_guide_close)
		_previous_btn.focus_previous = _previous_btn.focus_neighbor_top
		_previous_btn.focus_neighbor_right = _previous_btn.get_path_to(_next_btn)
		_previous_btn.focus_next = _previous_btn.focus_neighbor_right

func _refresh_guide_shortcuts() -> void:
	_page_lbl.text = "%d / %d" % [_slide_idx + 1, _slides.size()]
	_guide_close.text = LocaleManager.ui("닫기", "Close")
	if ControllerHints.is_pad_active():
		_page_lbl.text = ControllerHints.legend("[%s]  %s  [%s]" % [
			ControllerHints.trigger_l(), _page_lbl.text, ControllerHints.trigger_r()])
		_guide_close.text += ControllerHints.legend("  [%s]" % ControllerHints.east())

func _set_slide_icon(slide: Dictionary) -> void:
	if not is_instance_valid(_icon_tex):
		return
	var icon_id := _icon_id_for_slide(slide)
	if icon_id == "card":
		_icon_tex.texture = CARD_BACK_TEX
		_icon_tex.modulate = Color.WHITE
	elif icon_id == "chip":
		_icon_tex.texture = CHIP_TEX
		_icon_tex.modulate = Color.WHITE
	else:
		_icon_tex.texture = _ui_icon_texture(icon_id)
		_icon_tex.modulate = Color("#dce3eb")

func _icon_id_for_slide(slide: Dictionary) -> String:
	match _game_id:
		"baccarat", "blackjack", "holdem":
			return "card"
		"slot", "roulette", "bigwheel":
			return "chip"
		"racetrack":
			return "racetrack"
		"scalping":
			return "scalping"
		"trading", "invest":
			return "invest"
	var icon := str(slide.get("icon", ""))
	if _game_id in ["core_loop_v2", "story_guide"] and UI_ICON_PATHS.has(icon):
		return icon
	if _game_id == "main_game" and icon == "📊":
		return "health"
	if _game_id == "main_game" and icon == "⚡":
		return "ap"
	if _game_id == "main_game" and icon == "⚖":
		return "invest"
	return "goal"

func _ui_icon_texture(icon_id: String) -> Texture2D:
	if _ui_icon_cache.has(icon_id):
		return _ui_icon_cache[icon_id]
	var path: String = str(UI_ICON_PATHS.get(icon_id, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		_ui_icon_cache[icon_id] = null
		return null
	var res := load(path)
	var tex: Texture2D = res if res is Texture2D else null
	_ui_icon_cache[icon_id] = tex
	return tex

func _on_next() -> void:
	if _fresh_input_required:
		return
	var frame := Engine.get_process_frames()
	if frame == _last_advance_frame:
		return
	_last_advance_frame = frame
	_slide_idx += 1
	if _slide_idx >= _slides.size():
		_dismiss(true)
	else:
		_show_slide(_slide_idx)
		_arm_fresh_input_gate()

func _dismiss(finished: bool = false) -> void:
	if _closing:
		return
	_closing = true
	_completed_run = finished
	var restore_focus := _previous_focus
	if is_instance_valid(restore_focus):
		tree_exited.connect(func():
			if is_instance_valid(restore_focus):
				restore_focus.call_deferred("grab_focus"), CONNECT_ONE_SHOT)
	if finished:
		emit_signal("completed")
	elif _game_id == "core_loop_v2":
		# An interrupted first-entry explanation must be available next time the
		# planner opens instead of becoming a permanently lost one-frame flash.
		_seen.erase(_game_id)
	emit_signal("dismissed")
	queue_free()
