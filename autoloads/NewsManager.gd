extends Node

const FULL_STORY_FLOW := preload("res://systems/FullStoryFlow.gd")
const COVERAGE_PROFILES := {
	"samsung": {"note": "kr_member", "direct": {"samsung": 1}, "indirect": {"kospi_etf": 0.16, "kospi_3x": 0.48}},
	"kakao": {"note": "kr_member", "direct": {"kakao": 1}, "indirect": {"kospi_etf": 0.16, "kospi_3x": 0.48}},
	"hyundai": {"note": "kr_member", "direct": {"hyundai": 1}, "indirect": {"kospi_etf": 0.16, "kospi_3x": 0.48}},
	"kr_member": {"note": "kr_member", "direct": {}, "indirect": {"kospi_etf": 0.12, "kospi_3x": 0.36}},
	"nvidia": {"note": "us_member", "direct": {"nvidia": 1}, "indirect": {"sp500": 0.1, "nasdaq": 0.19, "nasdaq_3x": 0.57, "ai_chip": 0.27}},
	"us_tech_member": {"note": "us_member", "direct": {}, "indirect": {"sp500": 0.1, "nasdaq": 0.19, "nasdaq_3x": 0.57}},
	"us_large_member": {"note": "us_member", "direct": {}, "indirect": {"sp500": 0.1}},
	"nasdaq": {"note": "index", "direct": {"nasdaq": 1}, "indirect": {"nasdaq_3x": 3}},
	"sp500": {"note": "index", "direct": {"sp500": 1}, "indirect": {}},
	"us_broad": {"note": "indices", "direct": {}, "indirect": {"sp500": 0.35}},
	"kr_market": {"note": "index", "direct": {"kospi_etf": 1}, "indirect": {"kospi_3x": 3}},
	"korean_chips": {"note": "korean_chips", "direct": {"samsung": 1}, "indirect": {"kospi_etf": 0.16, "kospi_3x": 0.48, "ai_chip": 0.32}},
	"samsung_ai": {"note": "korean_chips", "direct": {"samsung": 1}, "indirect": {"kospi_etf": 0.16, "kospi_3x": 0.48, "ai_chip": 0.23}},
	"ai_sector": {"note": "ai_orders", "direct": {}, "indirect": {"ai_chip": 0.4, "nvidia": 0.25}},
	"ai_cost": {"note": "ai_cost", "direct": {}, "indirect": {"ai_chip": 0.24}},
	"bitcoin": {"note": "single_coin", "direct": {"bitcoin": 1}, "indirect": {}},
	"ethereum": {"note": "single_coin", "direct": {"ethereum": 1}, "indirect": {}},
	"meme_coin": {"note": "single_coin", "direct": {"meme_coin": 1}, "indirect": {}},
	"unlisted_coin": {"note": "outside", "direct": {}, "indirect": {}},
	"crypto": {"note": "crypto", "direct": {"bitcoin": 1, "ethereum": 1, "meme_coin": 1}, "indirect": {}},
	"crypto_liquidity": {"note": "crypto_liquidity", "direct": {}, "indirect": {"bitcoin": 0.38, "ethereum": 0.38, "meme_coin": 0.5}},
	"altcoins": {"note": "altcoins", "direct": {"ethereum": 1, "meme_coin": 1}, "indirect": {}},
	"eth_etf_spill": {"note": "coin_flow", "direct": {"ethereum": 1}, "indirect": {"bitcoin": 0.32}},
	"core_etf_spill": {"note": "coin_flow", "direct": {}, "indirect": {"bitcoin": 0.32}},
	"alt_etf_spill": {"note": "coin_flow", "direct": {"ethereum": 1, "meme_coin": 1}, "indirect": {"bitcoin": 0.32}},
	"gangnam": {"note": "comps", "direct": {}, "indirect": {"gangnam_share": 0.65}},
	"housing": {"note": "housing", "direct": {"gangnam_share": 1}, "indirect": {"reits": 0.16}},
	"housing_readthrough": {"note": "other_housing", "direct": {}, "indirect": {"reits": 0.12}},
	"officetel": {"note": "officetel", "direct": {"officetel": 1}, "indirect": {"reits": 0.18}},
	"rent": {"note": "rent", "direct": {}, "indirect": {"officetel": 0.5, "reits": 0.26}},
	"mortgage": {"note": "mortgage", "direct": {}, "indirect": {"gangnam_share": 0.55, "officetel": 0.3, "reits": 0.12}},
	"startup_funding": {"note": "venture", "direct": {}, "indirect": {"seed_startup": 0.28, "ai_startup": 0.22}},
	"ai_funding": {"note": "ai_venture", "direct": {}, "indirect": {"ai_startup": 0.45}},
	"none": {"note": "general", "direct": {}, "indirect": {}},
}

signal news_generated(news_items: Array)

var last_news: Array = []

func generate_monthly_news():
	var pool: Array = DataRegistry.news_templates.duplicate()
	var rng: RandomNumberGenerator
	if FULL_STORY_FLOW.is_full_run():
		rng = preload("res://systems/MarketTape.gd").stream("news")
		for i in range(pool.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap = pool[i]
			pool[i] = pool[j]
			pool[j] = swap
	else:
		pool.shuffle()
	var count := rng.randi_range(3, 5) if rng else randi_range(3, 5)
	var selected: Array = []
	for i in range(mini(count, pool.size())):
		var template: Dictionary = pool[i]
		var item := published_article(template, _topic_index(template, GameState.year, GameState.month),
			GameState.year, GameState.month, GameState.turn)
		item["misleading"] = (rng.randf() if rng else randf()) < float(template.get("misleading_chance", 0.15))
		# Older internal scenarios keep their archived, same-month sector model.
		if not FULL_STORY_FLOW.is_full_run():
			item["market_effect"] = template.get("legacy_market_effect", template.get("market_effect", {}))
		selected.append(item)
		_apply_news_pressure(item)
	GameState.news_log.append_array(selected)
	if GameState.news_log.size() > 80:
		GameState.news_log = GameState.news_log.slice(GameState.news_log.size() - 80)
	last_news = selected
	news_generated.emit(selected)
	return selected


## Fear/greed change of one news item; a misleading item pushes the other way.
## InvestmentSystem reads the same table to centre full-run news (ORDER-839 T0).
func fear_delta(item: Dictionary, misleading: bool) -> int:
	var delta := 0
	match str(item.get("sentiment", "neutral")):
		"greed":
			delta = 7
		"fear":
			delta = -9
		"panic":
			delta = -16
		"euphoria":
			delta = 13
	if misleading:
		delta = int(round(float(delta) * -0.35))
	return delta

func _apply_news_pressure(item):
	var fear_delta_now: int = fear_delta(item, bool(item.get("misleading", false)))
	GameState.market_context["fear_greed"] = clamp(int(GameState.market_context.get("fear_greed", 50)) + fear_delta_now, 0, 100)

	# The monthly price step consumes this edition’s frozen asset exposures.
	if item.get("bubble_asset", "") != "":
		var bubble_assets: Array = GameState.market_context.get("bubble_assets", [])
		if not bubble_assets.has(item["bubble_asset"]):
			bubble_assets.append(item["bubble_asset"])
		GameState.market_context["bubble_assets"] = bubble_assets


## Each published edition owns its topic index, source and exposures. Translation
## only supplies words; changing language cannot change the company or an order.
func published_article(template: Dictionary, topic_index: int, year: int, month: int, week: int) -> Dictionary:
	var coverage: Dictionary = template.get("coverage", {})
	var topics: Array = template.get("topics", [])
	var index := clampi(topic_index, 0, maxi(0, topics.size() - 1))
	var profiles: Array = coverage.get("topic_profiles", [])
	var profile_id := str(profiles[index]) if index < profiles.size() else str(coverage.get("profile", "none"))
	var profile: Dictionary = COVERAGE_PROFILES.get(profile_id, COVERAGE_PROFILES.none)
	var asset_effects := {}
	var power := float(coverage.get("power", 0.0))
	for weights: Dictionary in [profile.direct, profile.indirect]:
		for asset_id in weights:
			asset_effects[asset_id] = power * float(weights[asset_id])
	var article := {
		"id": template.get("id", ""), "year": year, "month": month, "topic_index": index,
		"source_id": coverage.get("source", "press"), "impact_note": profile.note,
		"direct_assets": profile.direct.keys(), "asset_effects": asset_effects,
		"price_week": week + 4, "sentiment": template.get("sentiment", "neutral"),
	}
	if template.has("bubble_asset"):
		article["bubble_asset"] = template.bubble_asset
	# Keep a custom catalogue's text if its source is removed after this save.
	if coverage.is_empty():
		article["headline"] = template.get("headline", "")
		article["topics"] = topics
		article["locale"] = LocaleManager.language
		var custom_effect: Dictionary = template.get("market_effect", template.get("market_effects", {}))
		for asset in DataRegistry.assets:
			if asset.category == custom_effect.get("category"):
				asset_effects[asset.id] = float(custom_effect.get("power", 0.0))
	return article


func _catalog_entry(article_id: String) -> Dictionary:
	for row in DataRegistry.news_templates:
		if str(row.get("id", "")) == article_id:
			return row
	return {}


func _topic_index(template: Dictionary, year: int, month: int) -> int:
	var topics: Array = template.get("topics", [])
	return absi(hash("%s%d-%d" % [template.get("id", ""), year, month])) % maxi(1, topics.size())


## Old slot editions held all seven candidate names. Their trading screen used
## this same id/month hash. Project that historical display onto the new schema.
func resolve_article(row: Dictionary) -> Dictionary:
	if row.has("asset_effects") and row.has("topic_index"):
		return row
	var template: Dictionary = _catalog_entry(str(row.get("id", "")))
	if template.is_empty():
		template = row
	var year := int(row.get("year", GameState.year))
	var month := int(row.get("month", GameState.month))
	var week := 1 + 4 * ((year - 2026) * 12 + month - 1)
	var index := int(row.get("topic_index", _topic_index(template, year, month)))
	var resolved := published_article(template, index, year, month, week)
	resolved["misleading"] = bool(row.get("misleading", false))
	return resolved


func current_articles(asset_id: String = "") -> Array[Dictionary]:
	var related: Array[Dictionary] = []
	var general: Array[Dictionary] = []
	for i in range(GameState.news_log.size() - 1, -1, -1):
		var raw = GameState.news_log[i]
		if not raw is Dictionary:
			continue
		if int(raw.get("year", 0)) != GameState.year or int(raw.get("month", 0)) != GameState.month:
			continue
		var article := resolve_article(raw)
		if is_related(article, asset_id):
			related.append(article)
		else:
			general.append(article)
	related.append_array(general)
	return related


func is_related(article: Dictionary, asset_id: String) -> bool:
	return resolve_article(article).asset_effects.has(asset_id)


func headline(article: Dictionary) -> String:
	var template: Dictionary = _catalog_entry(str(article.get("id", "")))
	if template.is_empty():
		if article.get("locale", LocaleManager.language) != LocaleManager.language:
			return ""
		template = article
	var topics: Array = template.get("topics", [])
	var index := int(resolve_article(article).topic_index)
	var topic := str(topics[index]) if index >= 0 and index < topics.size() else ""
	return str(template.get("headline", "")).format({"topic": topic})


func source_label(article: Dictionary) -> String:
	return _article_copy(str(resolve_article(article).source_id))


func details(article: Dictionary) -> String:
	return _article_copy(str(resolve_article(article).impact_note))


func _article_copy(key: String) -> String:
	match key:
		"filing":
			return LocaleManager.ui("기업 공시", "Company filing")
		"policy":
			return LocaleManager.ui("정책 발표", "Policy announcement")
		"press":
			return LocaleManager.ui("언론 보도", "Press report")
		"community":
			return LocaleManager.ui("커뮤니티 동향", "Community discussion")
		"rumour":
			return LocaleManager.ui("시장 소문", "Market rumour")
		"research":
			return LocaleManager.ui("증권사 보고서", "Brokerage research")
		"kr_member":
			return LocaleManager.ui("이 회사는 코스피200 구성 종목이다. 지수에서는 다른 기업들과 비중을 나눈다.", "The company is one holding in the KOSPI 200. Other constituents dilute its weight in the index.")
		"us_member":
			return LocaleManager.ui("이 기업을 담은 지수나 테마 펀드는 여러 종목으로 나뉘어 있다. 개별주와 움직임의 폭이 다를 수 있다.", "Funds holding this company also own other stocks. Their moves can differ from the stock’s own return.")
		"index":
			return LocaleManager.ui("지수를 추종하는 상품은 지수의 움직임을 따른다. 레버리지 상품이라면 같은 움직임도 더 크게 반영된다.", "Index funds track their benchmark. Leveraged funds amplify a move in that same index.")
		"indices":
			return LocaleManager.ui("미국의 큰 기업은 여러 지수에 겹쳐 들어간다. 지수마다 비중은 다르다.", "Large US companies overlap across indices, with different weights in each.")
		"korean_chips":
			return LocaleManager.ui("국내 메모리 업체의 수주 전망이 달라졌다. 한성전자를 담은 지수와 AI 칩 테마에도 그 비중만큼 영향이 간다.", "The order outlook for Korean memory suppliers has changed. Index funds holding Hanseong and AI chip baskets share some of that exposure.")
		"ai_orders":
			return LocaleManager.ui("AI 사업 전망이 달라지면 서버에 들어갈 칩 주문 예상치도 바뀐다.", "Changes in AI activity can feed through to expected orders for server chips.")
		"ai_cost":
			return LocaleManager.ui("전력비가 오르면 서버를 늘리는 비용도 든다. 칩을 살 고객사의 예산에 부담이다.", "Higher electricity bills make it more expensive to add servers, squeezing customers’ chip budgets.")
		"single_coin":
			return LocaleManager.ui("기사 속 코인이 움직였다. 다른 코인은 각자의 호가로 거래된다.", "The report concerns this coin. Other coins trade on their own order books.")
		"outside":
			return LocaleManager.ui("이 코인은 민준의 앱에 상장되어 있지 않다.", "This coin is not listed in Minjun’s app.")
		"crypto":
			return LocaleManager.ui("거래 제도나 시장 전체의 수급 변화는 여러 코인 주문장에 함께 닿는다.", "Market-wide shifts in trading rules or demand reach multiple coin order books.")
		"crypto_liquidity":
			return LocaleManager.ui("거래소로 드나드는 자금이 달라지면 다른 거래소의 코인 호가에도 파장이 번진다.", "Changes in exchange flows can spill over into coin quotes on other venues.")
		"altcoins":
			return LocaleManager.ui("알트코인 수급에 관한 소식이다. 코어코인의 주문장은 별개다.", "This concerns demand for altcoins. Core Coin has a separate order book.")
		"coin_flow":
			return LocaleManager.ui("코어코인 ETF 기대감이 다른 코인 매수세로 번졌다는 보도다.", "The report describes interest in a Core Coin ETF spreading into demand for other coins.")
		"comps":
			return LocaleManager.ui("인근 단지의 호가는 강남 아파트 지분을 평가할 때 비교하는 가격이다.", "Asking prices in nearby complexes provide comparables for the Gangnam apartment share.")
		"housing":
			return LocaleManager.ui("주택 가격이 움직이면 보유 지분의 평가액과 부동산 펀드가 자금을 모으는 여건도 달라진다.", "Housing prices affect the value of a property share and the conditions in which real estate funds raise money.")
		"other_housing":
			return LocaleManager.ui("한 지역의 주택 소식이다. 리츠 시장에서는 투자금이 부동산으로 더 들어올지 가늠하는 참고 자료로 본다.", "This is a local housing story. REIT investors watch it for signs of changing demand for property investments.")
		"officetel":
			return LocaleManager.ui("오피스텔 거래 가격은 지분 가치에 닿고, 임대용 부동산을 보는 리츠 투자자도 참고한다.", "Officetel sale prices matter to fractional owners and are a reference for investors in income properties.")
		"rent":
			return LocaleManager.ui("전세에서 월세로 옮기는 세입자는 소형 임대주택과 임대 수입을 받는 펀드에도 영향을 준다.", "When tenants shift from deposits to monthly rent, demand can reach small rental units and rental-income funds.")
		"mortgage":
			return LocaleManager.ui("이자가 올라가면 대출로 살 수 있는 집의 가격도 낮아진다. 지분 투자자에게는 매수자 자금 사정이 관건이다.", "Higher interest limits how much a borrower can bid. Buyers’ financing matters to owners of property shares.")
		"venture":
			return LocaleManager.ui("다른 신생 기업의 투자·회수 조건은 다음 투자 라운드의 비교 사례가 된다.", "Funding and exits at other young firms give investors comparables for the next round.")
		"ai_venture":
			return LocaleManager.ui("비슷한 AI 기업의 평가액은 다음 투자 라운드에서 SAFE의 전환 조건을 협상할 때 참고가 된다.", "Valuations at similar AI firms are a reference when negotiating a SAFE’s conversion terms in a future round.")
		"general":
			return LocaleManager.ui("이번 달 시장 동향을 전하는 기사다.", "A report on this month’s market backdrop.")
	return ""
