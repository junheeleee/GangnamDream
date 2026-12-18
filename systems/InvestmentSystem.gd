extends Node

const TAPE := preload("res://systems/MarketTape.gd")
const PORTFOLIO_MATH := preload("res://systems/BranchBeats.gd")

const TRADING_SESSION := preload("res://systems/TradingSession.gd")

const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")

signal price_updated(asset_id: String, new_price: float, change_pct: float)
signal trade_executed(asset_id: String, action: String, quantity: float, price: float)
signal portfolio_updated()

var cycle_timer: int = 0

## Share of the gap to 50 that fear/greed closes each full-run month. [첫 실행 재조정]
const FULL_RUN_FEAR_GREED_REVERSION := 0.15
## Full-run cap on the hidden low-mental buy fee (legacy: up to 20%). [첫 실행 재조정]
const FULL_RUN_MENTAL_FEE_CAP := 0.02
## Full-run strength of the bull/bear drift (legacy 1.0). [첫 실행 재조정]
const FULL_RUN_CYCLE_BIAS_SCALE := 1.5
const FULL_RUN_PRICE_HISTORY_MONTHS := 60
## ORDER-835 E5 (user decision 2026-11-30): a crypto mania starts in a bull
## month, shows itself as a headline and a fear/greed climb, and always ends in
## a crash. Only a reader who sells before the top keeps the run; holding the
## meme coin through it loses almost everything. Full run only. Measured on the
## engine by tools/MarketModelCheck.gd. All values [첫 실행 재조정].
const CRYPTO_BUBBLE_START_CHANCE := 0.25
const CRYPTO_BUBBLE_HAZARD := 0.06
const CRYPTO_BUBBLE_HAZARD_PER_GREED := 0.03
## Fear/greed at which a mania always breaks: the top. A reader sells before it.
const CRYPTO_BUBBLE_TOP_GREED := 92
const CRYPTO_BUBBLE_GREED_PUSH := 9
const CRYPTO_BUBBLE_BONUS := 0.6
## Share of the price lost the month the mania breaks, per asset.
const CRYPTO_BUBBLE_BURST := {
	"meme_coin": [0.85, 0.97],
	"bitcoin": [0.40, 0.60],
	"ethereum": [0.45, 0.65],
}
## Outside a mania the meme coin bleeds; holding it is not a plan. It does
## not ride the ordinary bull/bear cycle either: only a mania lifts it.
const MEME_IDLE_DRIFT := -0.08
## Fear/greed the month a mania breaks (panic), so greed does not feed the
## next bull by itself.
const CRYPTO_BUBBLE_PANIC := 25
## ORDER-835 E5 3: a Gangnam boom starts rarely, lifts Gangnam for a year or
## two and ends with a regulation headline, then cools. A share bought with a
## loan in the boom is the road from a crypto win to 30억. [첫 실행 재조정]
const GANGNAM_BOOM_START_CHANCE := 0.06
const GANGNAM_BOOM_MIN_MONTHS := 12
const GANGNAM_BOOM_END_HAZARD := 0.08
const GANGNAM_BOOM_COOL_MONTHS := 6
## Monthly drift added while the boom runs and while it cools, per asset.
const GANGNAM_BOOM_RISE := {"gangnam_share": 0.035, "officetel": 0.015, "reits": 0.01}
const GANGNAM_COOL_DRIFT := {"gangnam_share": -0.015, "officetel": -0.01, "reits": -0.005}
static var _news_expectation_cache: Dictionary = {}

func initialize():
	var uninitialized_market := _market_is_uninitialized()
	if GameState.market_prices.is_empty():
		for asset in DataRegistry.assets:
			GameState.market_prices[asset.get("id", "")] = float(asset.get("initial_price", asset.get("base_price", 10_000.0)))
	_restore_cycle_timer()
	if uninitialized_market:
		_roll_cycle(TAPE.stream("opening") if FULL_STORY_FLOW.is_full_run() else null)

func _market_is_uninitialized() -> bool:
	# start_new_game already fills prices. Only the untouched first-week market
	# may make its initial roll; a loaded market must keep its published state.
	if GameState.turn != 1 or GameState.week_of_month != 1 \
			or GameState.market_context.has("cycle_timer") \
			or GameState.flags.has("monthly_economy_turn") \
			or not GameState.news_log.is_empty() \
			or not GameState.price_history.is_empty():
		return false
	var context: Dictionary = GameState.market_context.duplicate()
	context.erase(TAPE.RUN_SEED)
	if context != {
		"fear_greed": 50,
		"cycle": "neutral",
		"bubble_assets": [],
		"crash_risk": 0.04,
		"momentum": 0.0,
	}:
		return false
	for entry in GameState.action_log:
		if not entry is Dictionary or str(entry.get("type", "")) == "market":
			return false
	return true

func _restore_cycle_timer() -> void:
	# JSON decodes integers as floats. Missing or corrupt legacy countdowns
	# cannot reconstruct elapsed months, so preserve the market and expire at 0.
	var saved: Variant = GameState.market_context.get("cycle_timer", 0)
	cycle_timer = 0
	if (saved is int or saved is float) and is_finite(float(saved)) \
			and float(saved) == floor(float(saved)) \
			and float(saved) >= 0.0 and float(saved) <= 11.0:
		cycle_timer = int(saved)
	GameState.market_context["cycle_timer"] = cycle_timer

# These are fictional indicators. Prices consume only the previous publication.
# Drawing from a separate stream keeps the event, crypto and housing clocks intact.
const ISSUERS := TRADING_SESSION.CREDIT_STOCKS
const REPORT_ASSETS := ["samsung", "kakao", "hyundai", "nvidia", "kospi_etf", "reits", "gangnam_share", "officetel",
	"sp500", "nasdaq", "ai_chip", "kospi_3x", "nasdaq_3x"]


static func _exposure(id: String, macro: Dictionary) -> int:
	var fx := int(macro.fx)
	var spending := int(macro.spending)
	var rates := int(macro.rates)
	match id:
		"samsung": return 2 * fx + spending
		"hyundai": return fx + spending - rates
		"kakao": return 2 * spending - rates
		"nvidia", "nasdaq", "nasdaq_3x", "ai_chip": return spending - 2 * rates
		"gangnam_share", "reits", "officetel": return -2 * rates
		"sp500": return spending - rates
	return fx + spending - rates


static func publish_desk(context: Dictionary, prices: Dictionary, publications: Array = []) -> void:
	var last: Dictionary = context.get("desk_issue", {})
	var number := int(last.get("number", 0)) + 1
	var rng := RandomNumberGenerator.new()
	# The edition belongs to the playthrough, not to sub-won rounding in
	# a previous quote. Keep imported pre-seed reports reproducible.
	if context.has(TAPE.RUN_SEED):
		rng.seed = hash([int(context[TAPE.RUN_SEED]), number, "desk"])
	else:
		rng.seed = hash([number, roundi(float(prices.get("kospi_etf", 0)) * 100),
			roundi(float(prices.get("samsung", 0)) * 100)])
	var issue := {"number":number, "fx":rng.randi_range(-1, 1),
		"rates":rng.randi_range(-1, 1), "spending":rng.randi_range(-1, 1), "companies":{}}
	# Use the exact subject of this month's filing. Sector spillover never
	# changes a different company's published figures. The article's own
	# price effect is still queued once by _lead_items.
	var filings := {}
	var previews := {}
	for item in publications:
		var event := str(item.get("id", ""))
		if event in ["news_028", "news_056"]:
			issue.fx = 1
		for subject in item.get("direct_assets", []):
			if event in ["news_010","news_047"]:
				filings[subject] = event
			if event == "news_046":
				previews[subject] = true
	var effects := {}
	for id in REPORT_ASSETS:
		var shift := 0.0 if last.is_empty() else 0.003 * _exposure(id, last)
		if id in ISSUERS:
			var prev: Dictionary = last.get("companies", {}).get(id, {})
			var expected := int(prev.get("estimate", rng.randi_range(-6, 9)))
			var until := 1 + posmod(-number - ISSUERS.find(id), 3)
			if not prev.is_empty():
				until = 3 if int(prev.until) == 1 else int(prev.until) - 1
			if filings.has(id):
				until = 3
			if previews.has(id):
				until = 1
			var row := {"until":until}
			if filings.has(id) or int(prev.get("until", 0)) == 1:
				# A profitable quarter can disappoint if traders expected even more.
				row.consensus = expected
				var gap: int = rng.randi_range(-10, 10) + 2 * int(prev.get("pulse", 0))
				if filings.has(id):
					row.actual = -37 if filings[id] == "news_010" else expected + 10
				else:
					row.actual = expected + gap
					shift += 0.003 * gap
				expected = roundi(0.35 * row.actual)
			var pulse := rng.randi_range(-1, 1)
			row.pulse = pulse
			row.estimate = clampi(expected + pulse * 3 + _exposure(id, issue), -25, 35)
			issue.companies[id] = row
			shift += 0.007 * int(prev.get("pulse", 0))
		if id in ["kospi_3x", "nasdaq_3x"]:
			shift *= 3.0
		effects[id] = shift
	context.desk_issue = issue
	context.desk_effects = effects


static func public_note(id: String, context: Dictionary) -> Dictionary:
	var issue: Dictionary = context.get("desk_issue", {})
	if issue.is_empty() or id not in REPORT_ASSETS:
		return {}
	var row: Dictionary = issue.companies.get(id, {}).duplicate()
	row.merge({"kind":"issue", "asset":id, "rates":issue.rates, "fx":issue.fx, "spending":issue.spending})
	return row


func process_month(news_items):
	var rng: RandomNumberGenerator
	if FULL_STORY_FLOW.is_full_run():
		rng = TAPE.stream("settlement")
		_steady_full_run_market(news_items)
		_crypto_bubble_month(rng)
		_gangnam_boom_month(rng)
	_restore_cycle_timer()
	cycle_timer -= 1
	if cycle_timer <= 0:
		_roll_cycle(rng)
	else:
		GameState.market_context["cycle_timer"] = cycle_timer
	# ORDER-835 E5: in a full run this month's headlines move next month's
	# prices, so reading them before trading pays. A misleading item moves its
	# sector the other way, at a third of the strength (as fear/greed does).
	var price_news: Array = news_items
	if FULL_STORY_FLOW.is_full_run():
		price_news = _restore_published_lead(GameState.market_context.get("news_lead", []))
		GameState.market_context["news_lead"] = _lead_items(news_items)
		publish_desk(GameState.market_context, GameState.market_prices, news_items)
	for asset in DataRegistry.assets:
		_update_asset(asset, price_news, FULL_STORY_FLOW.is_full_run(), rng)
	_record_price_history()
	_apply_dividends()
	_check_margin_calls()
	if FULL_STORY_FLOW.is_full_run():
		TRADING_SESSION.settle_price_review()
	portfolio_updated.emit()

static func purchase_rate() -> float:
	var surcharge := clampf(float(70 - GameState.mental) / 250.0, 0.0, 0.2)
	if FULL_STORY_FLOW.is_full_run():
		surcharge = minf(surcharge, FULL_RUN_MENTAL_FEE_CAP)
	return 0.003 + surcharge

func buy_fee(committed: float) -> float:
	return committed * purchase_rate()


func sale_proceeds(gross: float) -> float:
	return TRADING_SESSION.round_sale(gross * 0.995)


## `allow_below_min`: an authored story choice may name a smaller stake than the
## trading screen's minimum ("1만원을 입금했다"); fractional quantity is fine.
func buy_asset(asset_id, amount_krw, allow_below_min: bool = false, market_owner_at_choice_start: bool = false):
	var asset = DataRegistry.get_asset(asset_id)
	if asset.is_empty():
		return {"success": false, "message": LocaleManager.ui("존재하지 않는 자산입니다.", "Asset does not exist.")}
	var cash_committed := GameState.settle_cash(float(amount_krw))
	if cash_committed < 1.0:
		return {"success": false, "message": LocaleManager.ui("매수할 수 없습니다", "Cannot buy")}
	var current_price = float(GameState.market_prices.get(asset_id, asset.get("initial_price", asset.get("base_price", 10_000.0))))
	if current_price <= 0.0:
		return {"success": false, "message": LocaleManager.ui("자산 가격 정보가 없습니다.", "Asset price data is unavailable.")}
	var min_invest = float(asset.get("min_invest", current_price))
	if cash_committed < min_invest and not allow_below_min:
		return {"success": false, "message": LocaleManager.ui("최소 투자 금액은 %s입니다.", "Minimum investment is %s.") % GameState.format_money(min_invest)}
	if cash_committed > GameState.money:
		return {"success": false, "message": LocaleManager.ui("잔액이 부족합니다.", "Insufficient balance.")}

	var fee := buy_fee(cash_committed)
	var quantity = max(0.0, cash_committed - fee) / current_price
	_add_position(asset_id, quantity, current_price, cash_committed)
	_record_full_story_market_purchase(market_owner_at_choice_start)
	GameState.add_settled_cash(-cash_committed)
	if randf() < 0.35:
		GameState.modify_stat("investment_skill", 1)
	GameState.flags["had_first_investment"] = true
	GameState.add_log(LocaleManager.ui("%s 매수: %s", "Bought %s: %s") % [asset.get("name", asset_id), GameState.format_money(cash_committed)], "trade")
	trade_executed.emit(asset_id, "buy", quantity, current_price)
	portfolio_updated.emit()
	return {
		"success": true,
		"message": LocaleManager.ui("매수 완료", "Purchase complete"),
		"quantity": quantity,
		"price": current_price,
		"fee": fee,
		"cash_committed": cash_committed,
		"net_invested": maxf(0.0, cash_committed - fee),
	}

## Cash paid, including entry fees. Older saves only kept the average fill price.
## Their pre-fee value is an estimate until the old position has been sold.
static func position_cost(holding: Dictionary) -> int:
	return PORTFOLIO_MATH.position_cost(holding)


static func position_summary(holding: Dictionary, price: float) -> Dictionary:
	var cost := position_cost(holding)
	var value: int = roundi(PORTFOLIO_MATH.position_equity(holding, price))
	return {"cost": cost, "value": value, "gain": value - cost,
		"estimated": holding.get("cost_estimated", not holding.has("cost_won"))}


static func position_values(row: Dictionary) -> Dictionary:
	var words := preload("res://locale/brokerage.json").data
	var lang: String = LocaleManager.language
	var estimate: String = (" · " + str(words.approx[lang])) if row.get("estimated", false) else ""
	var rate := "%+.1f%%" % (100.0 * float(row.gain) / float(row.cost)) if int(row.cost) > 0 else "—"
	return {"cost": LocaleManager.format_whole_won(int(row.cost)) + estimate,
		"value": LocaleManager.format_whole_won(int(row.value)),
		"gain": LocaleManager.format_whole_won(int(row.gain), true) + " (" + rate + ")" + estimate,
		"sign": signi(int(row.gain))}


func _add_position(asset_id: String, units: float, price: float, paid: float) -> void:
	var holding: Dictionary = GameState.portfolio.get(asset_id, {})
	var previous_units := float(holding.get("quantity", 0))
	var previous_gross: float = previous_units * float(holding.get("avg_price", price))
	var estimated := previous_units > 0 and not holding.has("cost_won")
	holding["cost_won"] = position_cost(holding) + roundi(paid)
	if estimated:
		holding["cost_estimated"] = true
	holding["quantity"] = previous_units + units
	holding["avg_price"] = (previous_gross + units * price) / (previous_units + units)
	GameState.portfolio[asset_id] = holding


func sale_quote(asset_id: String, sell_ratio: float) -> Dictionary:
	if not GameState.portfolio.has(asset_id):
		return {"success": false, "message": LocaleManager.ui("보유하지 않은 자산입니다.", "You do not own this asset.")}
	var holding: Dictionary = GameState.portfolio[asset_id]
	var ratio := clampf(sell_ratio, 0.0, 1.0)
	var average := float(holding.get("avg_price", 0))
	var price := float(GameState.market_prices.get(asset_id, average))
	if price <= 0.0:
		price = average
	var units := float(holding.get("quantity", 0)) * ratio
	var gross := units * price
	var after_fee := sale_proceeds(gross)
	var principal: int = roundi(float(holding.get("leveraged_amount", 0)) * ratio)
	var proceeds := maxf(0.0, after_fee - principal)
	var mortgage_repaid := 0
	if asset_id == "gangnam_share" and FULL_STORY_FLOW.is_full_run():
		var due: int = ceili(float(GameState.loans.get("mortgage", 0.0)) * ratio)
		mortgage_repaid = mini(due, maxi(0, roundi(GameState.money + proceeds)))
	if units <= 0 or (after_fee < 1 and principal <= 0):
		return {"success": false, "message": LocaleManager.ui("매도할 수 없습니다", "Cannot sell")}
	# Assign whole won proportionally. A final sale takes the exact remainder.
	var cost := roundi(position_cost(holding) * ratio)
	return {
		"success": true, "message": LocaleManager.ui("매도 완료", "Sale complete"),
		"quantity": units, "price": price, "gross": gross, "proceeds": proceeds,
		"principal": principal, "mortgage_repaid": mortgage_repaid,
		"cost_won": cost, "cost_estimated": holding.get("cost_estimated", not holding.has("cost_won")),
		"profit": roundi(proceeds) - cost, "ratio": ratio,
	}


func sell_asset(asset_id, sell_ratio):
	var sale := sale_quote(asset_id, sell_ratio)
	if not sale.success:
		return sale
	var holding: Dictionary = GameState.portfolio[asset_id]
	if sale.ratio == 1.0:
		GameState.portfolio.erase(asset_id)
	else:
		holding["cost_won"] = position_cost(holding) - int(sale.cost_won)
		holding["cost_estimated"] = sale.cost_estimated
		holding["quantity"] = float(holding.quantity) - float(sale.quantity)
		if holding.has("leveraged_amount"):
			holding["leveraged_amount"] = float(holding.leveraged_amount) - sale.principal
	GameState.add_settled_cash(sale.proceeds)
	if sale.mortgage_repaid > 0:
		GameState.repay("mortgage", sale.mortgage_repaid)
	var asset: Dictionary = DataRegistry.get_asset(asset_id)
	var heading: String = TRADING_SESSION.sale_heading(str(asset.get("name", asset_id)), sale.proceeds - sale.mortgage_repaid)
	GameState.add_log(heading + " · " + TRADING_SESSION.sale_line(sale), "trade")
	trade_executed.emit(asset_id, "sell", sale.quantity, sale.price)
	portfolio_updated.emit()
	return sale


func _record_full_story_market_purchase(market_owner_at_choice_start: bool = false) -> void:
	# Advice, background flags and a current holding cannot prove a purchase.
	# Keep this durable witness scoped to the full owner, before cash observers
	# run; failed buys and sells never call it. Existing v4 flags persist it.
	if market_owner_at_choice_start or (FULL_STORY_FLOW.is_full_run() and FULL_STORY_FLOW.valid_session()):
		GameState.flags["full_story_market_purchase_completed"] = true

func get_asset_rows():
	var rows: Array = []
	for asset in DataRegistry.assets:
		var id = str(asset.get("id", ""))
		var price = float(GameState.market_prices.get(id, asset.get("initial_price", 0.0)))
		var owned = GameState.portfolio.get(id, {})
		var owned_value := PORTFOLIO_MATH.position_equity(owned, price)
		rows.append({
			"id": id,
			"name": asset.get("name", id),
			"category": asset.get("category", ""),
			"price": price,
			"owned_value": owned_value,
			"risk_level": asset.get("risk_level", 1),
		})
	return rows

# Legacy scenarios still use their original global draws in the same order.
static func _draw(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng else randf()

func _roll_cycle(rng: RandomNumberGenerator = null):
	cycle_timer = rng.randi_range(5, 11) if rng else randi_range(5, 11)
	GameState.market_context["cycle_timer"] = cycle_timer
	var fear_greed = int(GameState.market_context.get("fear_greed", 50))
	var roll = _draw(rng)
	var cycle = "neutral"
	if roll < 0.25 or fear_greed < 30:
		cycle = "bear"
	elif roll > 0.72 or fear_greed > 70:
		cycle = "bull"
	GameState.market_context["cycle"] = cycle
	GameState.market_context["crash_risk"] = clampf(0.02 + max(0.0, float(fear_greed - 70)) / 450.0, 0.02, 0.98)
	# ORDER-835 E5: a full run never announces the phase; it has to be read.
	if not FULL_STORY_FLOW.is_full_run():
		GameState.add_log(LocaleManager.ui("시장 국면 전환: %s", "Market cycle shifted: %s") % _cycle_display_name(cycle), "market")

func _update_asset(asset, news_items, record_session := false, rng: RandomNumberGenerator = null):
	var id = str(asset.get("id", ""))
	var old_price = float(GameState.market_prices.get(id, asset.get("initial_price", 10_000.0)))
	var volatility = float(asset.get("volatility", 0.1))
	var fear_greed = float(GameState.market_context.get("fear_greed", 50))
	var cycle_bias = 0.0
	match str(GameState.market_context.get("cycle", "neutral")):
		"bull":
			cycle_bias = volatility * 0.25
		"bear":
			cycle_bias = -volatility * 0.28
	if FULL_STORY_FLOW.is_full_run():
		# Reading the cycle should pay (ORDER-839 T4, user decision 2026-11-28):
		# at 1.0x cycle reading beat the index by ~15% only, inside salary noise.
		cycle_bias *= FULL_RUN_CYCLE_BIAS_SCALE
	var greed_bias = (fear_greed - 50.0) / 1000.0 * float(asset.get("fear_greed_sensitivity", 0.1))
	var random_move = (_draw(rng) + _draw(rng) + _draw(rng) - 1.5) * volatility
	var news_bias = _news_bias_for_asset(asset, news_items)
	# Independent market-wide centring is not an article's direct effect.
	var market_drift := 0.0
	if FULL_STORY_FLOW.is_full_run():
		market_drift = -float(_news_expectations().power.get(id, 0.0)) * news_items.size()
	var bubble_bonus = 0.0
	if GameState.market_context.get("bubble_assets", []).has(id):
		bubble_bonus = volatility * 0.6
	var crash = 0.0
	# 크래시: 확률 소폭 완화, 피해 범위 축소 (-12~38% → 예전 -18~45%)
	if _draw(rng) < float(GameState.market_context.get("crash_risk", 0.05)) * volatility * 1.0:
		crash = -rng.randf_range(0.12, 0.38) if rng else -randf_range(0.12, 0.38)
	# 장기적 양의 드리프트 +0.6%/월 (연 7.2% 기대수익 — 실제 주식 시장 평균에 근접)
	var drift = 0.006
	var burst_range: Array = []
	if FULL_STORY_FLOW.is_full_run() and CRYPTO_BUBBLE_BURST.has(id):
		var mania: Dictionary = GameState.market_context.get("crypto_bubble", {})
		if bool(mania.get("active", false)):
			bubble_bonus = maxf(bubble_bonus, volatility * CRYPTO_BUBBLE_BONUS)
		elif bool(mania.get("burst_now", false)):
			burst_range = CRYPTO_BUBBLE_BURST[id]
		elif id == "meme_coin":
			drift = MEME_IDLE_DRIFT
		if id == "meme_coin":
			cycle_bias = 0.0
	if FULL_STORY_FLOW.is_full_run() and GANGNAM_BOOM_RISE.has(id):
		var boom: Dictionary = GameState.market_context.get("gangnam_boom", {})
		if bool(boom.get("active", false)):
			drift += float(GANGNAM_BOOM_RISE[id])
		elif int(boom.get("cool", 0)) > 0:
			drift += float(GANGNAM_COOL_DRIFT[id])
	var listed_effect := 0.0
	if FULL_STORY_FLOW.is_full_run():
		listed_effect = float(GameState.market_context.get("desk_effects", {}).get(id, 0.0))
	var total_change = clamp(cycle_bias + greed_bias + random_move + news_bias + market_drift + bubble_bonus + crash + drift + listed_effect, -0.65, 0.95)
	if not burst_range.is_empty():
		var low := float(burst_range[0])
		var high := float(burst_range[1])
		total_change = -rng.randf_range(low, high) if rng else -randf_range(low, high)
	var new_price = max(10.0, old_price * (1.0 + total_change))
	if record_session:
		# Keep sub-won precision without compounding JSON float drift across
		# a reload. The chart, holdings and the next session share this close.
		new_price = roundf(new_price * 10000.0) / 10000.0
		TAPE.record(asset, old_price, new_price, news_bias, cycle_bias + greed_bias + listed_effect, FULL_RUN_PRICE_HISTORY_MONTHS)
	GameState.market_prices[id] = new_price
	price_updated.emit(id, new_price, (new_price - old_price) / max(old_price, 0.01))

func _news_bias_for_asset(asset, news_items) -> float:
	var bias := 0.0
	for news in news_items:
		if news.has("asset_effects") and not news.has("market_effect"):
			bias += float(news.asset_effects.get(asset.id, 0.0))
		else:
			# An old lead with no surviving edition can only reproduce its sector.
			var effect: Dictionary = news.get("market_effect", news.get("market_effects", {}))
			if effect.get("category", "") == asset.get("category", ""):
				bias += float(effect.get("power", 0.0))
	return bias


## Publish now, price next month. The hidden error scales the resolved exposures
## once; it is never disclosed in the reader's source or headline.
static func _lead_items(news_items: Array) -> Array:
	var out: Array = []
	for raw in news_items:
		if not raw is Dictionary:
			continue
		var article := NewsManager.resolve_article(raw)
		var effects: Dictionary = article.asset_effects.duplicate()
		if bool(raw.get("misleading", false)):
			for asset_id in effects:
				effects[asset_id] = float(effects[asset_id]) * -0.35
		out.append({"id": article.id, "topic_index": article.topic_index,
			"source_id": article.source_id, "price_week": article.price_week, "asset_effects": effects})
	return out


## Before publications stored their subjects the pending queue contained just
## category/power. The original issue is still in the dated log of a normal
## save. Preserve unidentified archived queues without inventing a subject.
func _restore_published_lead(lead: Array) -> Array:
	if lead.is_empty() or not lead[0] is Dictionary or lead[0].has("asset_effects"):
		return lead
	var month := int(GameState.month) - 1
	var year := int(GameState.year)
	if month == 0:
		month = 12
		year -= 1
	var previous := []
	for article in GameState.news_log:
		if article is Dictionary and int(article.get("month", -1)) == month and int(article.get("year", -1)) == year:
			previous.append(article)
	return _lead_items(previous) if previous.size() == lead.size() else lead


static func gangnam_bulletin(state: Variant) -> String:
	if not state is Dictionary:
		return ""
	if bool(state.get("ended_now", false)):
		return LocaleManager.ui(
			"정부, 강남 주택대출 규제 발표…오르던 호가 제자리",
			"Gangnam asking prices stall after government announces mortgage curbs")
	if bool(state.get("started_now", false)):
		return LocaleManager.ui(
			"강남 아파트 호가 다시 올라…집주인들 매물 거둬",
			"Gangnam apartment asking prices rise again as owners pull listings")
	return ""


static func crypto_bulletin(state: Variant) -> String:
	if not state is Dictionary:
		return ""
	if bool(state.get("burst_now", false)):
		return LocaleManager.ui(
			"거래소, 밈코인 상장폐지 발표…코인 시장 급락",
			"Crypto market tumbles as exchange announces meme coin delisting")
	if bool(state.get("started_now", false)):
		return LocaleManager.ui(
			"밈코인 열풍, 경제면 넘어 종합 뉴스 첫머리로",
			"Meme coin frenzy spills off the business pages and into the lead story")
	return ""


## ORDER-835 E5 3: start, run, end or cool this month's Gangnam boom.
func _gangnam_boom_month(rng: RandomNumberGenerator = null) -> void:
	var boom: Dictionary = GameState.market_context.get("gangnam_boom", {}).duplicate()
	boom["started_now"] = false
	boom["ended_now"] = false
	if bool(boom.get("active", false)):
		boom["months"] = int(boom.get("months", 0)) + 1
		if int(boom["months"]) >= GANGNAM_BOOM_MIN_MONTHS and _draw(rng) < GANGNAM_BOOM_END_HAZARD:
			boom["active"] = false
			boom["ended_now"] = true
			boom["cool"] = GANGNAM_BOOM_COOL_MONTHS
			GameState.add_log(gangnam_bulletin(boom), "market")
	elif int(boom.get("cool", 0)) > 0:
		boom["cool"] = int(boom["cool"]) - 1
	elif _draw(rng) < GANGNAM_BOOM_START_CHANCE:
		boom["active"] = true
		boom["started_now"] = true
		boom["months"] = 0
		boom["count"] = int(boom.get("count", 0)) + 1
		GameState.add_log(gangnam_bulletin(boom), "market")
	GameState.market_context["gangnam_boom"] = boom


## ORDER-835 E5: start, feed or break this month's crypto mania. Runs after the
## news and before prices, so the board shows the climb the same month.
func _crypto_bubble_month(rng: RandomNumberGenerator = null) -> void:
	var mania: Dictionary = GameState.market_context.get("crypto_bubble", {}).duplicate()
	mania["burst_now"] = false
	mania["started_now"] = false
	if not bool(mania.get("active", false)):
		if str(GameState.market_context.get("cycle", "neutral")) == "bull" \
				and _draw(rng) < CRYPTO_BUBBLE_START_CHANCE:
			mania["active"] = true
			mania["started_now"] = true
			mania["count"] = int(mania.get("count", 0)) + 1
			GameState.add_log(crypto_bulletin(mania), "market")
	if bool(mania.get("active", false)):
		var fear_greed: int = mini(100, int(GameState.market_context.get("fear_greed", 50)) + CRYPTO_BUBBLE_GREED_PUSH)
		GameState.market_context["fear_greed"] = fear_greed
		var hazard := CRYPTO_BUBBLE_HAZARD + maxf(0.0, float(fear_greed - 75)) * CRYPTO_BUBBLE_HAZARD_PER_GREED
		if fear_greed >= CRYPTO_BUBBLE_TOP_GREED:
			hazard = 1.0
		if not bool(mania["started_now"]) and _draw(rng) < hazard:
			mania["active"] = false
			mania["burst_now"] = true
			GameState.market_context["fear_greed"] = maxi(0, fear_greed - CRYPTO_BUBBLE_PANIC)
			GameState.add_log(crypto_bulletin(mania), "market")
	GameState.market_context["crypto_bubble"] = mania


## ORDER-839 T0 (full run only): fear/greed had no pull back to the middle and
## the news set leans fearful, so the index sank to about 13 and 82% of months
## in years 3-5 were bear (60 months x 200 seeds). Each month the drawn news is
## centred on zero and fear/greed drifts FULL_RUN_FEAR_GREED_REVERSION of the
## way back to 50. NewsManager has already applied this month's items.
func _steady_full_run_market(news_items: Array) -> void:
	var fear_greed := float(GameState.market_context.get("fear_greed", 50))
	fear_greed -= float(_news_expectations()["fear"]) * float(news_items.size())
	fear_greed += (50.0 - fear_greed) * FULL_RUN_FEAR_GREED_REVERSION
	GameState.market_context["fear_greed"] = clampi(int(round(fear_greed)), 0, 100)


## Expected fear/greed delta of one drawn news item, and expected price effect
## per quoted asset of one drawn item, over the shipped templates.
static func _news_expectations() -> Dictionary:
	if not _news_expectation_cache.is_empty():
		return _news_expectation_cache
	var templates: Array = DataRegistry.news_templates
	var fear := 0.0
	var power := {}
	for raw in templates:
		if not raw is Dictionary:
			continue
		var item: Dictionary = raw
		var chance := float(item.get("misleading_chance", 0.15))
		fear += (1.0 - chance) * float(NewsManager.fear_delta(item, false)) \
			+ chance * float(NewsManager.fear_delta(item, true))
		var topics: Array = item.get("topics", [])
		var topic_count := maxi(1, topics.size())
		for index in range(topic_count):
			var article := NewsManager.published_article(item, index, 2026, 1, 1)
			for asset_id in article.asset_effects:
				var expected := float(article.asset_effects[asset_id]) * (1.0 - 1.35 * chance)
				power[asset_id] = float(power.get(asset_id, 0.0)) + expected / topic_count
	var count := float(maxi(templates.size(), 1))
	for category in power:
		power[category] = float(power[category]) / count
	_news_expectation_cache = {"fear": fear / count, "power": power}
	return _news_expectation_cache

func _record_price_history():
	for asset in DataRegistry.assets:
		var id = str(asset.get("id", ""))
		var price = float(GameState.market_prices.get(id, 0.0))
		if not GameState.price_history.has(id):
			GameState.price_history[id] = []
		var hist: Array = GameState.price_history[id]
		hist.append(price)
		# The full-run chart shows the whole story so MA20 can draw (ORDER-839 T1).
		var keep := FULL_RUN_PRICE_HISTORY_MONTHS if FULL_STORY_FLOW.is_full_run() else 12
		while hist.size() > keep:
			hist.pop_front()

func _apply_dividends():
	for asset_id in GameState.portfolio:
		var asset = DataRegistry.get_asset(asset_id)
		if asset.get("category", "") in ["korean_stock", "real_estate"]:
			var holding: Dictionary = GameState.portfolio[asset_id]
			var raw_dividend = float(holding.get("quantity", 0.0)) * float(GameState.market_prices.get(asset_id, 0.0)) * 0.002
			var dividend_won := GameState.settle_cash(raw_dividend)
			if dividend_won >= 1.0:
				GameState.add_settled_cash(dividend_won)
				var opening: Dictionary = GameState.flags.get("full_story_month_cash_view", {}).get("opening", {})
				if opening.get("turn") == GameState.turn:
					opening["dividends"] = int(opening.get("dividends", 0)) + roundi(dividend_won)

func buy_asset_leveraged(asset_id: String, amount_krw: float) -> Dictionary:
	var asset = DataRegistry.get_asset(asset_id)
	if asset.is_empty():
		return {"success": false, "message": LocaleManager.ui("존재하지 않는 자산", "Asset does not exist")}
	var cash_committed := GameState.settle_cash(amount_krw)
	if cash_committed < 1.0:
		return {"success": false, "message": LocaleManager.ui("매수할 수 없습니다", "Cannot buy")}
	var current_price = float(GameState.market_prices.get(asset_id, 0.0))
	if current_price <= 0:
		return {"success": false, "message": LocaleManager.ui("가격 정보 없음", "No price data")}
	if cash_committed > GameState.money:
		return {"success": false, "message": LocaleManager.ui("잔액 부족", "Insufficient balance")}
	var fee := cash_committed * TRADING_SESSION.CREDIT_FEE
	# 2배 수량으로 매수 (레버리지 효과)
	var quantity = (cash_committed * 2.0 - fee) / current_price
	_add_position(asset_id, quantity, current_price, cash_committed)
	var holding: Dictionary = GameState.portfolio[asset_id]
	holding["leveraged_amount"] = float(holding.get("leveraged_amount", 0.0)) + cash_committed
	_record_full_story_market_purchase()
	GameState.add_settled_cash(-cash_committed)
	GameState.modify_stat("investment_skill", 1)
	GameState.add_log(LocaleManager.ui(
		"⚡ 레버리지 매수: {asset}에 {cash}을 투입해 두 배 규모의 포지션을 열었다.",
		"⚡ Leveraged buy: Committed {cash} to {asset} and opened a position twice that size."
	).format({
		"asset": asset.get("name", asset_id),
		"cash": GameState.format_money(cash_committed),
	}), "trade")
	trade_executed.emit(asset_id, "leverage_buy", quantity, current_price)
	portfolio_updated.emit()
	return {
		"success": true,
		"quantity": quantity,
		"price": current_price,
		"fee": fee,
		"cash_committed": cash_committed,
		"exposure": cash_committed * 2.0,
		"margin_borrowed": cash_committed,
	}

func _check_margin_calls():
	var to_erase: Array = []
	for asset_id in GameState.portfolio.keys():
		var holding: Dictionary = GameState.portfolio[asset_id]
		var leveraged_amount = float(holding.get("leveraged_amount", 0.0))
		if leveraged_amount <= 0.0:
			continue
		var current_price = float(GameState.market_prices.get(asset_id, 0.0))
		var position_value = float(holding.get("quantity", 0.0)) * current_price
		var total_exposure = leveraged_amount * 2.0
		# 마진콜: 포지션 가치가 전체 노출액의 35% 아래로 하락 시 강제 청산
		if position_value < total_exposure * TRADING_SESSION.LIQUIDATION_FRACTION:
			var liquidation_value := maxf(0.0, GameState.settle_cash(position_value * 0.85) - leveraged_amount)
			if liquidation_value >= 1.0:
				GameState.add_settled_cash(liquidation_value)
			to_erase.append(asset_id)
			var asset = DataRegistry.get_asset(asset_id)
			var cost := position_cost(holding)
			var sale := {"proceeds": liquidation_value, "cost_won": cost, "profit": liquidation_value - cost,
				"cost_estimated": holding.get("cost_estimated", not holding.has("cost_won"))}
			GameState.flags["margin_called_happened"] = true
			var heading: String = TRADING_SESSION.sale_heading(str(asset.get("name", asset_id)), liquidation_value, true)
			GameState.add_log(heading + " · " + TRADING_SESSION.sale_line(sale), "trade")
			GameState.modify_stat("mental", -20)
	for id in to_erase:
		GameState.portfolio.erase(id)

func apply_market_shock():
	_restore_cycle_timer()
	# 시장 충격: 크래시 위험 2.5배 상승, 약세장 전환
	GameState.market_context["crash_risk"] = float(GameState.market_context.get("crash_risk", 0.05)) * 2.5
	GameState.market_context["fear_greed"] = max(10, int(GameState.market_context.get("fear_greed", 50)) - 25)
	if str(GameState.market_context.get("cycle", "neutral")) != "bear":
		GameState.market_context["cycle"] = "bear"
		cycle_timer = TAPE.stream("shock").randi_range(2, 4) if FULL_STORY_FLOW.is_full_run() else randi_range(2, 4)
		GameState.market_context["cycle_timer"] = cycle_timer

func get_market_forecast() -> String:
	var cycle = str(GameState.market_context.get("cycle", "neutral"))
	var fear_greed = int(GameState.market_context.get("fear_greed", 50))
	var crash_risk = float(GameState.market_context.get("crash_risk", 0.05))
	if crash_risk > 0.10:
		return LocaleManager.ui("⚠ 폭락 경보 — 현금 비중 늘리기 권장", "⚠ Crash warning — increase cash weighting")
	if cycle == "bull" and fear_greed > 65:
		return LocaleManager.ui("🟢 상승 지속 예상 — 성장주 유리", "🟢 Uptrend likely — growth assets favored")
	if cycle == "bear" or fear_greed < 35:
		return LocaleManager.ui("🔴 하락 압력 — 방어 자산 권장", "🔴 Downside pressure — defensive assets recommended")
	if cycle == "bull":
		return LocaleManager.ui("🟡 상승 국면 — 단기 변동 주의", "🟡 Bullish phase — watch short-term volatility")
	return LocaleManager.ui("⚪ 횡보 예상 — 분산 투자 유지", "⚪ Sideways market likely — maintain diversification")

func _cycle_display_name(cycle: String) -> String:
	match cycle:
		"bull":
			return LocaleManager.ui("상승장", "Bull Market")
		"bear":
			return LocaleManager.ui("하락장", "Bear Market")
		"neutral":
			return LocaleManager.ui("횡보장", "Sideways")
		_:
			return cycle
