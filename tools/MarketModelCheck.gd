extends Node
## ORDER-839 T0 regression: the full-run market no longer sinks into a
## permanent bear. Measured 2026-11-27 on the real engine (60 months x 200
## seeds): fear/greed had no mean reversion and the news set leaned fearful,
## so the index sat near 13 by M60, 82% of months in years 3-5 were bear and
## the US large-cap ETF ended at 0.26x. In a full run fear/greed now drifts
## back toward 50 each month and the drawn news is centred on zero (sentiment
## and each category's price effect), so the long-run market follows the
## engine's own cycles and drift. The approved demo market is pinned: the same
## seed must give the same 24 months of prices as before the repair.
## `market_boom` in a full run raises fear/greed instead of netting -5. A
## monthly saver with the engine's true phase as an oracle ends at least
## 30% above the index at the median (1.5x phase bias in the full run).
## --paired-market-orders separately measures real fills from visible charts.
## ORDER-835 E5: 30억 needs reading, not nerve. With 125만 saved a month and
## the crypto board open from M14, a saver who puts everything into the meme
## coin and never sells reaches 30억 in about 1% of seeds and ends below the
## index saver at the median; a saver who rides a mania from its headline with
## half of the index and sells when fear/greed reaches 80 reaches 30억 in at
## least twice that. 835 E5 3: adding Gangnam bought with a loan early in a
## boom, the whole skilled road ends at or above the index saver at the median.

const INV := preload("res://systems/InvestmentSystem.gd")
const FLOW := preload("res://systems/FullStoryFlow.gd")
const SEEDS := 200
const MONTHS := 60
const LEGACY_SEED := 7
const LEGACY_MONTHS := 24
## Demo-path fingerprint (fear/greed and four prices each month, seed 7),
## recorded on the engine before the repair.
const LEGACY_PIN := "251eceb9612a5f2d52746a833e9bfaa1"
const E5_SEEDS := 1000
const E5_SAVE := 1_250_000.0
const E5_OPEN_MONTH := 13
const E5_TARGET := 3_000_000_000.0

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	if "--published-news" in OS.get_cmdline_user_args():
		_check_published_articles()
		for failure in _failures:
			push_error("PUBLISHED_NEWS_CHECK_FAIL " + failure)
		get_tree().quit(int(not _failures.is_empty()))
		return
	if "--paired-market-orders" in OS.get_cmdline_user_args():
		_check_cycle_price_effect()
		_compare_visible_orders()
		for failure in _failures:
			push_error("MARKET_PAIRED_ORDERS_FAIL " + failure)
		get_tree().quit(int(not _failures.is_empty()))
		return
	if "--chart-study" in OS.get_cmdline_user_args():
		_chart_study()
		get_tree().quit(int(not _failures.is_empty()))
		return
	_check_saved_market()
	_check_tape()
	_check_issues()
	var legacy := _legacy_fingerprint()
	_expect(legacy == LEGACY_PIN, "demo market changed: %s" % legacy)
	_check_cycle_price_effect()
	var stats := _full_run_stats()
	var e5 := _crypto_road_stats()
	var reading := _reading_edges()
	print("MARKET_E5_READING chart_edge=%.2f news_edge=%.2f" % [reading["chart"], reading["news"]])
	print("MARKET_E5_ROAD allin_30=%.3f reader_30=%.3f allin_med=%.2f reader_med=%.2f index_med=%.2f reader_5=%.2f" % [
		e5["allin_30"], e5["reader_30"], e5["allin_med"] / 1e8, e5["reader_med"] / 1e8, e5["index_med"] / 1e8,
		e5["reader_5"]])
	print("MARKET_E5_MONTH_END_HITS seeds=%d allin=%d reader=%d rotator=%d" % [
		E5_SEEDS, e5.allin_month_hits, e5.reader_month_hits, e5.rotator_month_hits])
	print("MARKET_E5_ROTATOR rotator_30=%.3f rotator_5=%.2f rotator_med=%.2f" % [
		e5["rotator_30"], e5["rotator_5"], e5["rotator_med"] / 1e8])
	_check_main_game_boom()
	if not _failures.is_empty():
		for failure in _failures:
			push_error("MARKET_MODEL_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("MARKET_MODEL_CHECK_OK fg_m60=%d bear_late=%.2f kospi=%.2f sp500=%.2f nasdaq=%.2f coin=%.2f cycle_edge=%.2f legacy=1 boom=1" % [
		stats["fg"], stats["bear"], stats["kospi_etf"], stats["sp500"], stats["nasdaq"], stats["bitcoin"],
		stats["cycle_edge"]])
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _check_issues() -> void:
	var context := {}
	var quarters := 0
	var misses := 0
	var beats := 0
	var surprises := 0
	for n in 61:
		var prices := {"kospi_etf":10000 + n, "samsung":100000 - n}
		var saved: Dictionary = JSON.parse_string(JSON.stringify(context))
		var last := INV.public_note("samsung", context)
		INV.publish_desk(context, prices)
		INV.publish_desk(saved, prices)
		_expect(saved == context, "reloading changed a publication")
		var now := INV.public_note("samsung", context)
		_expect(not now.has("desk_effects") and not now.has("companies"), "future effects in trading notes")
		_expect(not context.desk_effects.has("meme_coin"), "macro impact replaced crypto rules")
		if n == 0:
			_expect(context.desk_effects.samsung == 0, "news affected unpublished period")
			continue
		_expect(is_equal_approx(context.desk_effects.reits, -0.006 * last.rates), "wrong interest period")
		_expect(now.has("actual") == (last.until == 1), "wrong quarter")
		_expect(now.until == (3 if last.until == 1 else last.until - 1), "earnings countdown skipped a month")
		if now.has("actual"):
			quarters += 1
			_expect(now.consensus == last.estimate, "consensus changed after the fact")
			misses += int(now.actual < now.consensus)
			beats += int(now.actual > now.consensus)
			surprises += int(now.actual > 0 and now.actual < now.consensus)
	_expect(quarters == 20 and misses > 0 and beats > 0, "one-way earnings")
	var edition := {}
	INV.publish_desk(edition, {}, [{"id":"news_010","direct_assets":["samsung"]},
		{"id":"news_047","direct_assets":["nvidia"]}, {"id":"news_046","direct_assets":["hyundai"]},
		{"id":"news_028"}])
	var issuers: Dictionary = edition.desk_issue.companies
	_expect(issuers.samsung.actual == -37 and not issuers.kakao.has("actual"), "filing assigned to the wrong company")
	_expect(issuers.nvidia.actual > issuers.nvidia.consensus and edition.desk_issue.fx == 1, "filing contradicts the note")
	_expect(edition.desk_effects.samsung == 0 and issuers.hyundai.until == 1, "lookahead on filing or wrong preview")
	INV.publish_desk(edition, {})
	_expect(edition.desk_issue.companies.hyundai.actual is int and edition.desk_issue.companies.hyundai.until == 3, "promised release missing")
	print("ISSUE_TEST releases=", quarters, " misses=", misses, " beats=", beats, " positive_misses=", surprises)


func _check_published_articles() -> void:
	seed(121233)
	var market := _fresh_market(true)
	var saved_language := LocaleManager.language
	LocaleManager.set_language("ko")
	var known := {}
	for asset in DataRegistry.assets:
		known[asset.id] = true
	var subjects := 0
	var publications := []
	for template in DataRegistry.news_templates:
		for index in range(template.topics.size()):
			var article := NewsManager.published_article(template, index, 2026, 9, 33)
			var title := NewsManager.headline(article)
			_expect(title.contains(str(template.topics[index])), "headline subject: %s/%d" % [template.id, index])
			_expect(not NewsManager.source_label(article).is_empty() and not NewsManager.details(article).is_empty(), "missing source or detail")
			for asset_id in article.asset_effects:
				_expect(known.has(asset_id), "unknown news target: " + str(asset_id))
			_expect(article.price_week == 37, "price response is not the following month")
			if "--dump-news-coverage" in OS.get_cmdline_user_args():
				print("PUBLISHED_NEWS_EDITION ", JSON.stringify({"id": template.id, "index": index,
					"headline": title, "source": NewsManager.source_label(article), "direct": article.direct_assets,
					"effects": article.asset_effects, "details": NewsManager.details(article), "week": article.price_week,
					"old_category": template.legacy_market_effect.category, "old_power": template.legacy_market_effect.power}))
			publications.append(article)
			subjects += 1
	_expect(subjects == 553, "published news coverage: %d" % subjects)
	for language in ["en", "ja", "zh-CN", "zh-TW", "ko"]:
		LocaleManager.set_language(language)
		var rendered := {}
		for article in publications:
			var loaded: Dictionary = JSON.parse_string(JSON.stringify(article))
			var translated := NewsManager.headline(loaded)
			_expect(translated != "" and not translated.contains("{topic}"), "unresolved headline " + language)
			_expect(loaded.asset_effects.size() == article.asset_effects.size() and loaded.source_id == article.source_id,
				"save changed news exposure or source")
			for asset_id in article.asset_effects:
				_expect(loaded.asset_effects.has(asset_id) and is_equal_approx(loaded.asset_effects[asset_id], article.asset_effects[asset_id]), "saved effect drifted")
			rendered[translated] = true
		_expect(rendered.size() == subjects, "missing news subject in %s" % language)
	for row in [
		["news_010", 0, "samsung", -0.056, "sp500", "kospi_etf", -0.00896],
		["news_010", 2, "kakao", -0.056, "samsung", "kospi_etf", -0.00896],
		["news_012", 1, "gangnam_share", 0.00975, "bitcoin", "ethereum", 0.0],
		["news_047", 0, "nvidia", 0.05, "samsung", "nasdaq", 0.0095],
	]:
		var template := NewsManager._catalog_entry(row[0])
		var issue := NewsManager.published_article(template, row[1], 2026, 9, 33)
		var lead: Array = INV._lead_items([issue])
		var empty := [{"asset_effects": {}}]
		var former := {}
		for asset in DataRegistry.assets:
			var old_bias: float = market._news_bias_for_asset(asset, [{"market_effect": template.legacy_market_effect}])
			if not is_zero_approx(old_bias):
				former[asset.id] = old_bias * 100.0
		print("PUBLISHED_NEWS_BEFORE ", issue.id, " ", JSON.stringify(former))
		var results := {}
		for id in [row[2], row[4], row[5]]:
			var asset: Dictionary = DataRegistry.get_asset(id)
			var direct: float = market._news_bias_for_asset(asset, lead)
			var quotes := []
			for items in [empty, lead]:
				GameState.market_prices[id] = 100_000.0
				seed(121233)
				market._update_asset(asset, items)
				quotes.append(float(GameState.market_prices[id]))
			_expect(is_equal_approx((quotes[1] - quotes[0]) / 100_000.0, direct), "counterfactual close: " + str(id))
			results[id] = {"article_pp": direct * 100, "without": quotes[0], "with": quotes[1]}
		_expect(is_equal_approx(float(results[row[2]].article_pp), float(row[3]) * 100.0)
			and is_zero_approx(float(results[row[4]].article_pp)) and is_equal_approx(float(results[row[5]].article_pp), float(row[6]) * 100.0),
			"unexpected news attribution " + str(issue.id))
		print("PUBLISHED_NEWS_PRICES ", issue.id, " ", NewsManager.headline(issue), " ", JSON.stringify(results))
		issue["misleading"] = true
		var rumour: Array = INV._lead_items([issue])
		_expect(is_equal_approx(float(rumour[0].asset_effects[row[2]]), float(row[3]) * -0.35), "misleading news wasn't inverted once")
	var selected: Dictionary = NewsManager.published_article(NewsManager._catalog_entry("news_010"), 2, 2026, 9, 33)
	market.process_month([selected])
	var pending: Array = GameState.market_context.news_lead
	_expect(pending.size() == 1 and int(pending[0].topic_index) == 2 and not pending[0].asset_effects.has("samsung"), "lost publication in month lead")
	var pending_slot: Array = JSON.parse_string(JSON.stringify(pending))
	_expect(market._restore_published_lead(pending_slot) == pending_slot and is_equal_approx(float(pending_slot[0].asset_effects.kakao), -0.056), "published lead drifted on slot load")
	# A pre-publication slot held an anonymous sector queue and a dated
	# article with all seven possible names. Its old trade screen used id - month.
	GameState.year = 2026
	GameState.month = 10
	GameState.turn = 37
	var previous := NewsManager._catalog_entry("news_010").duplicate(true)
	previous["year"] = 2026
	previous["month"] = 9
	previous["market_effect"] = previous.legacy_market_effect
	previous.erase("coverage")
	previous.erase("legacy_market_effect")
	var old_queue := [{"market_effect": previous.market_effect}]
	GameState.news_log = [previous]
	GameState.market_context["news_lead"] = old_queue
	var old_title := NewsManager.headline(previous)
	_expect(SaveManager.save_game(2), "could not write old market save")
	GameState.market_context["news_lead"] = []
	_expect(SaveManager.load_game(2), "could not reopen old market save")
	var restored: Array = market._restore_published_lead(GameState.market_context.news_lead)
	var original: Dictionary = NewsManager.resolve_article(GameState.news_log[0])
	_expect(restored[0].id == previous.id and restored[0].topic_index == original.topic_index
		and NewsManager.headline(GameState.news_log[0]) == old_title and restored[0].asset_effects == original.asset_effects,
		"old slot did not restore its dated publication")
	print("PUBLISHED_NEWS_OLD_SLOT slot=2 repaired=", restored[0].id, " ", old_title, " ", restored[0].asset_effects)
	GameState.news_log = []
	_expect(market._restore_published_lead(old_queue) == old_queue, "unidentified old leads were fabricated")
	LocaleManager.set_language(saved_language)
	market.queue_free()
	print("PUBLISHED_NEWS_CHECK templates=", DataRegistry.news_templates.size(), " subjects=", subjects, " languages=5 unrelated=0%p")


func _check_cycle_price_effect() -> void:
	var asset: Dictionary = DataRegistry.get_asset("nasdaq")
	for full_run in [false, true]:
		var inv := _fresh_market(full_run)
		var quotes := {}
		for phase in ["bull", "neutral", "bear"]:
			GameState.market_context = {"cycle": phase, "fear_greed": 50, "crash_risk": 0}
			GameState.market_prices["nasdaq"] = 100_000.0
			seed(839)
			inv.call("_update_asset", asset, [])
			quotes[phase] = GameState.market_prices["nasdaq"]
		var exposure := 100_000.0 * float(asset["volatility"]) * (1.5 if full_run else 1.0)
		_expect(is_equal_approx(quotes["bull"] - quotes["neutral"], exposure * 0.25)
				and is_equal_approx(quotes["neutral"] - quotes["bear"], exposure * 0.28),
				"same-seed NASDAQ phase spread changed: %s" % quotes)
		print("MARKET_PHASE_PRICE full_run=%s same_quote=100000 %s" % [full_run, quotes])
		inv.free()


## An equal-deposit counterfactual. Both desks use identical month-by-month
## prices, the ordinary order planner and actual engine fills including fees.
## The salary, expenses and months a player can open the board are measured
## independently by the 240-week full-story profiles.
func _compare_visible_orders() -> void:
	var driver := preload("res://tools/FullStoryPolicyRun.gd").new()
	var board := preload("res://scenes/TradingFloor.gd").new()
	var pairs: Array = []
	var market_medians := {"index": [], "cycle": [], "shifted": []}
	var better := 0
	var better_than_shifted := 0
	for sample in range(SEEDS):
		var row := {}
		var paired_market_hash := ""
		var observations: Array = []
		for strategy in ["index", "cycle", "shifted"]:
			driver.set("_profile", {"trading_strategy": "index" if strategy == "index" else "cycle"})
			seed(10000 + sample)
			var inv := _fresh_market(true)
			GameState.money = 0.0
			GameState.mental = 80
			GameState.flags["investment_lesson_1"] = true
			var bought := 0
			var sold := 0
			var fees := 0.0
			var market: PackedStringArray = []
			for month in range(MONTHS):
				GameState.add_settled_cash(1_000_000.0)
				if month == 12:
					GameState.flags["arc_invest_first_loss_seen"] = true
				var live_history := GameState.price_history
				if strategy == "index":
					var sample_charts := {}
					for id in ["kospi_etf", "sp500"]:
						var prices: Array = live_history.get(id, [])
						sample_charts[id] = prices.slice(-3)
					observations.append(sample_charts)
				elif strategy == "shifted":
					# Negative control: exactly the same stock of signals, buy
					# sizes and sell rules, paired with the wrong trading month.
					GameState.price_history = observations[(month + 24) % MONTHS]
				var plan: Array = driver.call("_trading_plan", board)
				GameState.price_history = live_history
				_expect(plan.size() <= 3, "planner exceeded the monthly order allowance")
				for order: Array in plan:
					var id := str(order[1])
					var fill: Dictionary
					if order[0] == "buy":
						fill = inv.buy_asset(id, floor(GameState.money * float(order[2])))
						bought += int(fill.get("success", false))
					else:
						fill = inv.sell_asset(id, float(order[2]))
						sold += int(fill.get("success", false))
					if fill.get("success", false):
						fees += float(FLOW.TRADING_SESSION.fill(id, order[0], fill)["fee"])
				# Fills draw for skill. Compare paths without manually reseeding.
				inv.process_month(NewsManager.generate_monthly_news())
				market.append(JSON.stringify(GameState.market_prices))
			var digest := "|".join(market).sha256_text()
			if strategy == "index":
				paired_market_hash = digest
			else:
				_expect(digest == paired_market_hash, "different price path at paired seed %d" % sample)
			var wealth := roundi(GameState.get_total_asset_value())
			row[strategy] = {"wealth": wealth, "buys": bought, "sales": sold, "fees": roundi(fees)}
			market_medians[strategy].append(wealth)
			inv.free()
		better += int(row["cycle"]["wealth"] > row["index"]["wealth"])
		better_than_shifted += int(row["cycle"]["wealth"] > row["shifted"]["wealth"])
		row["seed"] = 10000 + sample
		row["market_sha256"] = paired_market_hash
		pairs.append(row)
	board.free()
	driver.free()
	_expect(better * 2 > SEEDS and better_than_shifted * 2 > SEEDS,
			"visible timing must beat index saving and shifted decisions on a majority of paired markets")
	var medians := {}
	for strategy in market_medians:
		var values: Array = market_medians[strategy]
		values.sort()
		medians[strategy] = (float(values[(values.size() - 1) >> 1]) + float(values[values.size() >> 1])) * 0.5
	var med_index: float = medians["index"]
	var med_cycle: float = medians["cycle"]
	var med_shifted: float = medians["shifted"]
	var report := {"pairs": pairs, "outperformed": better, "index_median": med_index,
		"cycle_median": med_cycle, "shifted_median": med_shifted,
		"outperformed_shifted": better_than_shifted, "ratio": med_cycle / med_index}
	var path := OS.get_environment("MARKET_PAIR_REPORT")
	if not path.is_empty():
		var file := FileAccess.open(path, FileAccess.WRITE)
		_expect(file != null, "cannot open paired market report")
		if file:
			file.store_string(JSON.stringify(report, "  ") + "\n")
	print("MARKET_PAIRED_ORDERS pairs=%d better=%d index=%.0f cycle=%.0f shifted=%.0f beat_shifted=%d ratio=%.3f" %
			[SEEDS, better, med_index, med_cycle, med_shifted, better_than_shifted, med_cycle / med_index])


func _fresh_market(full_run: bool) -> Node:
	GameState.start_new_game()
	GameState.flags.erase(FLOW.STATE_KEY)
	if full_run:
		_expect(FLOW.initialize_fresh_run(), "could not open a new full market")
	var inv: Node = INV.new()
	add_child(inv)
	inv.initialize()
	return inv


# The same twelve months must follow a save regardless of unrelated draws.
func _next_year(inv: Node) -> Array:
	var year := []
	for month in 12:
		if month == 3:
			inv.apply_market_shock()
		var edition: Array = NewsManager.generate_monthly_news()
		inv.process_month(edition)
		var quotes := {}
		for id in GameState.market_prices:
			quotes[id] = roundi(float(GameState.market_prices[id]) * 100)
		year.append(JSON.stringify([quotes, GameState.market_context.desk_issue,
			edition.map(func(item): return [item.id, item.misleading]),
			GameState.market_context.cycle, GameState.market_context.cycle_timer]))
	return year


func _check_saved_market() -> void:
	var first := {}
	for sample in 48:
		seed(8000 + sample)
		var opening := _fresh_market(true)
		opening.process_month(NewsManager.generate_monthly_news())
		var issue: Dictionary = GameState.market_context.desk_issue
		first[[issue.fx, issue.rates, issue.spending]] = true
		opening.queue_free()
	_expect(first.size() >= 12, "opening macro reports repeat across new games")
	seed(288)
	var inv := _fresh_market(true)
	var start: Dictionary = GameState.serialize().duplicate(true)
	_next_year(inv)
	var saved: Dictionary = GameState.serialize().duplicate(true)
	var old := saved.duplicate(true)
	old.market_context.erase(INV.TAPE.RUN_SEED)
	for snapshot: Dictionary in [start, saved, old]:
		# JSON changes integer types and the order of keys in the save.
		GameState.load_from_dict(snapshot.duplicate(true))
		inv.initialize()
		var expected := _next_year(inv)
		seed(10945)
		GameState.load_from_dict(JSON.parse_string(JSON.stringify(snapshot)))
		inv.initialize()
		_expect(expected == _next_year(inv), "restoring a save rerolled its market")
	inv.queue_free()
	print("MARKET_RESTORE opening_reports=", first.size(), " checkpoints=3 months=36")


func _legacy_fingerprint() -> String:
	seed(LEGACY_SEED)
	var inv := _fresh_market(false)
	var parts: PackedStringArray = []
	for _m in range(LEGACY_MONTHS):
		inv.process_month(NewsManager.generate_monthly_news())
		parts.append("%d:%s" % [int(GameState.market_context.get("fear_greed", 50)),
			",".join(["kospi_etf", "sp500", "nasdaq", "bitcoin"].map(
				func(id): return str(int(round(float(GameState.market_prices.get(id, 0.0))))) ))])
	inv.queue_free()
	return "|".join(parts).md5_text()


func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2])


func _full_run_stats() -> Dictionary:
	var ratios := {"kospi_etf": [], "sp500": [], "nasdaq": [], "bitcoin": []}
	var fg_end: Array = []
	var bear_late := 0
	var index_end: Array = []
	var cycle_end: Array = []
	for s in range(SEEDS):
		seed(2000 + s)
		var inv := _fresh_market(true)
		var start := {}
		for id in ratios:
			start[id] = float(GameState.market_prices.get(id, 1.0))
		var index_units := 0.0
		var cycle_cash := 0.0
		var cycle_units := 0.0
		var cycle_asset := ""
		for m in range(MONTHS):
			# A monthly saver: the index keeps buying the US large-cap ETF; the
			# cycle reader holds tech in a bull, cash in a bear, the index otherwise.
			var sp: float = float(GameState.market_prices.get("sp500", 1.0))
			index_units += 1_000_000.0 / sp
			cycle_cash += 1_000_000.0
			var cycle := str(GameState.market_context.get("cycle", "neutral"))
			var want := "nasdaq" if cycle == "bull" else ("" if cycle == "bear" else "sp500")
			if want != cycle_asset:
				if cycle_asset != "":
					cycle_cash += cycle_units * float(GameState.market_prices.get(cycle_asset, 0.0)) * 0.995
					cycle_units = 0.0
				cycle_asset = want
			if cycle_asset != "":
				cycle_units += cycle_cash * 0.997 / float(GameState.market_prices.get(cycle_asset, 1.0))
				cycle_cash = 0.0
			inv.process_month(NewsManager.generate_monthly_news())
			if m >= 24 and str(GameState.market_context.get("cycle", "")) == "bear":
				bear_late += 1
		index_end.append(index_units * float(GameState.market_prices.get("sp500", 0.0)))
		cycle_end.append(cycle_cash + (cycle_units * float(GameState.market_prices.get(cycle_asset, 0.0))
			if cycle_asset != "" else 0.0))
		fg_end.append(int(GameState.market_context.get("fear_greed", 50)))
		for id in ratios:
			ratios[id].append(float(GameState.market_prices.get(id, 0.0)) / maxf(float(start[id]), 1.0))
		inv.queue_free()
	GameState.flags.erase(FLOW.STATE_KEY)
	var stats := {"fg": int(_median(fg_end)),
		"bear": float(bear_late) / float(SEEDS * (MONTHS - 24))}
	for id in ratios:
		stats[id] = _median(ratios[id])
	_expect(stats["fg"] >= 40 and stats["fg"] <= 60, "fear/greed median at M60 %d outside 40-60" % stats["fg"])
	_expect(stats["bear"] < 0.5, "bear share in years 3-5 %.2f not below 0.5" % stats["bear"])
	_expect(stats["kospi_etf"] >= 1.0, "KOSPI200 ETF median %.2f below 1.0 after five years" % stats["kospi_etf"])
	_expect(stats["sp500"] >= 0.95, "US large-cap ETF median %.2f below 0.95 after five years" % stats["sp500"])
	# Skill should pay: reading the cycle beats saving into the index (839 T4).
	stats["cycle_edge"] = _median(cycle_end) / maxf(_median(index_end), 1.0)
	_expect(stats["cycle_edge"] >= 1.30, "cycle reading beats the index by only %.2fx" % stats["cycle_edge"])
	return stats


func _crypto_road_stats() -> Dictionary:
	var allin_end: Array = []
	var reader_end: Array = []
	var rotator_end: Array = []
	var index_end: Array = []
	var allin_hits := 0
	var reader_hits := 0
	var rotator_hits := 0
	for s in range(E5_SEEDS):
		seed(5000 + s)
		var inv := _fresh_market(true)
		var allin_cash := 0.0
		var allin_meme := 0.0
		var reader_cash := 0.0
		var reader_meme := 0.0
		var reader_index := 0.0
		var index_units := 0.0
		# 835 E5 3: the reader who also moves into Gangnam with a loan early in
		# a boom and sells when the regulation headline ends it.
		var rot := {"cash": 0.0, "meme": 0.0, "index": 0.0, "home": 0.0, "loan": 0.0}
		var allin_peak := 0.0
		var reader_peak := 0.0
		var rotator_peak := 0.0
		var allin_value := 0.0
		var reader_value := 0.0
		var rotator_value := 0.0
		for m in range(MONTHS):
			var meme := float(GameState.market_prices.get("meme_coin", 1.0))
			var sp := float(GameState.market_prices.get("sp500", 1.0))
			var mania: Dictionary = GameState.market_context.get("crypto_bubble", {})
			var fear_greed := int(GameState.market_context.get("fear_greed", 50))
			index_units += E5_SAVE * 0.997 / sp
			allin_cash += E5_SAVE
			reader_cash += E5_SAVE
			if m >= E5_OPEN_MONTH:
				allin_meme += allin_cash * 0.997 / meme
				allin_cash = 0.0
				# The reader acts on what the board shows: the mania headline,
				# no delisting notice yet, and the fear/greed number.
				if bool(mania.get("active", false)) and fear_greed < 80:
					# Rides with half of what the index holds, never all of it.
					reader_cash += reader_index * 0.5 * sp * 0.995
					reader_index *= 0.5
					reader_meme += reader_cash * 0.997 / meme
					reader_cash = 0.0
				elif reader_meme > 0.0 and (fear_greed >= 80 or not bool(mania.get("active", false))):
					reader_cash += reader_meme * meme * 0.995
					reader_meme = 0.0
				reader_index += reader_cash * 0.997 / sp
				reader_cash = 0.0
				_rotate(rot, mania, fear_greed, meme, sp)
			else:
				rot["cash"] = float(rot["cash"]) + E5_SAVE
			inv.process_month(NewsManager.generate_monthly_news())
			var meme_close := float(GameState.market_prices["meme_coin"])
			var sp_close := float(GameState.market_prices["sp500"])
			var home_close := float(GameState.market_prices["gangnam_share"])
			allin_value = allin_cash + allin_meme * meme_close
			reader_value = reader_cash + reader_meme * meme_close + reader_index * sp_close
			rotator_value = float(rot.cash) + float(rot.meme) * meme_close + float(rot.index) * sp_close \
					+ float(rot.home) * home_close - float(rot.loan)
			allin_peak = maxf(allin_peak, allin_value)
			reader_peak = maxf(reader_peak, reader_value)
			rotator_peak = maxf(rotator_peak, rotator_value)
		allin_hits += int(allin_peak >= E5_TARGET)
		reader_hits += int(reader_peak >= E5_TARGET)
		rotator_hits += int(rotator_peak >= E5_TARGET)
		allin_end.append(allin_value)
		reader_end.append(reader_value)
		rotator_end.append(rotator_value)
		index_end.append(index_units * float(GameState.market_prices["sp500"]))
		inv.queue_free()
	GameState.flags.erase(FLOW.STATE_KEY)
	var share := func(values: Array, line: float) -> float:
		return float(values.filter(func(v): return float(v) >= line).size()) / float(values.size())
	var e5 := {
		"allin_month_hits": allin_hits, "reader_month_hits": reader_hits, "rotator_month_hits": rotator_hits,
		"allin_30": share.call(allin_end, E5_TARGET), "reader_30": share.call(reader_end, E5_TARGET),
		"reader_5": share.call(reader_end, 500_000_000.0),
		"rotator_30": share.call(rotator_end, E5_TARGET), "rotator_5": share.call(rotator_end, 500_000_000.0),
		"rotator_med": _median(rotator_end),
		"allin_med": _median(allin_end), "reader_med": _median(reader_end), "index_med": _median(index_end),
	}
	# Design target: all-in at most 1%, a reader 5-10% (835 E5, [첫 실행 재조정]).
	# The gate keeps a seed-noise margin and asks the reader for twice the all-in.
	_expect(e5["allin_30"] <= 0.015, "meme all-in reaches 30억 in %.3f of seeds (max 0.015)" % e5["allin_30"])
	_expect(e5["reader_30"] >= 0.025, "mania reader reaches 30억 in only %.3f of seeds (min 0.025)" % e5["reader_30"])
	_expect(e5["reader_30"] >= 2.0 * e5["allin_30"], "reading pays only %.3f vs all-in %.3f" % [e5["reader_30"], e5["allin_30"]])
	_expect(e5["allin_med"] < e5["index_med"], "meme all-in median %.0f not below index %.0f" % [e5["allin_med"], e5["index_med"]])
	# The whole skilled road (read the mania, then Gangnam with a loan in a boom)
	# beats the index saver at the median and reaches 30억 at least twice as
	# often as the all-in (835 E5 3). The mania reader alone gives up some median.
	_expect(e5["rotator_med"] >= e5["index_med"], "skilled road median %.0f below index %.0f" % [e5["rotator_med"], e5["index_med"]])
	_expect(e5["rotator_30"] >= 2.0 * e5["allin_30"], "the skilled road pays only %.3f vs all-in %.3f" % [e5["rotator_30"], e5["allin_30"]])
	return e5


## One month of the rotator: savings in, interest out, the mania read as the
## reader does, then Gangnam with a loan early in a boom, sold when it ends.
func _rotate(rot: Dictionary, mania: Dictionary, fear_greed: int, meme: float, sp: float) -> void:
	var home_price := float(GameState.market_prices.get("gangnam_share", 1.0))
	var boom: Dictionary = GameState.market_context.get("gangnam_boom", {})
	rot["cash"] = float(rot["cash"]) + E5_SAVE - float(rot["loan"]) * 0.004
	if bool(mania.get("active", false)) and fear_greed < 80:
		rot["cash"] = float(rot["cash"]) + float(rot["index"]) * 0.5 * sp * 0.995
		rot["index"] = float(rot["index"]) * 0.5
		rot["meme"] = float(rot["meme"]) + maxf(0.0, float(rot["cash"])) * 0.997 / meme
		rot["cash"] = minf(0.0, float(rot["cash"]))
	elif float(rot["meme"]) > 0.0 and (fear_greed >= 80 or not bool(mania.get("active", false))):
		rot["cash"] = float(rot["cash"]) + float(rot["meme"]) * meme * 0.995
		rot["meme"] = 0.0
	if float(rot["home"]) > 0.0 and not bool(boom.get("active", false)):
		rot["cash"] = float(rot["cash"]) + float(rot["home"]) * home_price * 0.99 - float(rot["loan"])
		rot["home"] = 0.0
		rot["loan"] = 0.0
	elif float(rot["home"]) == 0.0 and bool(boom.get("active", false)) and int(boom.get("months", 0)) < 4:
		var own := float(rot["cash"]) + float(rot["index"]) * sp * 0.995
		rot["index"] = 0.0
		if own > 0.0:
			rot["loan"] = own * 2.0
			rot["home"] = own * 3.0 * 0.99 / home_price
			rot["cash"] = 0.0
	if float(rot["cash"]) > 0.0:
		rot["index"] = float(rot["index"]) + float(rot["cash"]) * 0.997 / sp
		rot["cash"] = 0.0


## ORDER-835 E5 2: with the phase hidden, a saver who reads only the chart
## (5- vs 20-month average of the US large-cap ETF: tech when the short line is
## above, cash below) or only the headlines (next month in the sector this
## month's headlines lean toward, by their visible tone) against a saver who
## only buys the index. Rumours are not marked; the news reader is fooled by them.
func _reading_edges() -> Dictionary:
	var chart_end: Array = []
	var news_end: Array = []
	var index_end: Array = []
	for s in range(SEEDS):
		seed(7000 + s)
		var inv := _fresh_market(true)
		var index_units := 0.0
		var chart := {"cash": 0.0, "units": 0.0, "asset": ""}
		var reader := {"cash": 0.0, "units": 0.0, "asset": ""}
		for m in range(MONTHS):
			var sp := float(GameState.market_prices.get("sp500", 1.0))
			index_units += 1_000_000.0 * 0.997 / sp
			var hist: Array = GameState.price_history.get("sp500", [])
			var want_chart := "sp500"
			if hist.size() >= 20:
				want_chart = "nasdaq" if _mean_tail(hist, 5) > _mean_tail(hist, 20) else ""
			_rebalance(chart, want_chart)
			var lean := {}
			for item in NewsManager.last_news:
				for asset_id in item.asset_effects:
					# A reader sees the subject, the direction of the story
					# and whether a fund holds it, never a hidden coefficient.
					var weight := 1.0 if item.direct_assets.has(asset_id) else 0.25
					lean[asset_id] = float(lean.get(asset_id, 0.0)) + weight * signf(float(item.asset_effects[asset_id]))
			var want_news := "sp500"
			var best := 0.0
			# The article can name a single stock. The model measures a reader
			# with these listed markets open, using its public subject and tone.
			for asset_id in ["kospi_etf", "sp500", "samsung", "reits", "nasdaq", "hyundai", "kakao", "nvidia", "bitcoin", "ethereum"]:
				if float(lean.get(asset_id, 0.0)) > best:
					best = float(lean[asset_id])
					want_news = asset_id
			_rebalance(reader, want_news)
			inv.process_month(NewsManager.generate_monthly_news())
		index_end.append(index_units * float(GameState.market_prices.get("sp500", 0.0)))
		chart_end.append(_holding_value(chart))
		news_end.append(_holding_value(reader))
		inv.queue_free()
	GameState.flags.erase(FLOW.STATE_KEY)
	var index_med := maxf(_median(index_end), 1.0)
	var edges := {"chart": _median(chart_end) / index_med, "news": _median(news_end) / index_med}
	# Headlines lead prices by a month in a full run: reading them must pay.
	# The chart edge is recorded only (measured 1.00 on 2026-11-30).
	_expect(edges["news"] >= 1.20, "reading the headlines beats the index by only %.2fx" % edges["news"])
	return edges


func _mean_tail(values: Array, count: int) -> float:
	var total := 0.0
	for i in range(values.size() - count, values.size()):
		total += float(values[i])
	return total / float(count)


## Saves 100만 this month, then holds only `want` ("" = cash).
func _rebalance(book: Dictionary, want: String) -> void:
	book["cash"] = float(book["cash"]) + 1_000_000.0
	if str(book["asset"]) != want and str(book["asset"]) != "":
		book["cash"] = float(book["cash"]) + float(book["units"]) \
			* float(GameState.market_prices.get(str(book["asset"]), 0.0)) * 0.995
		book["units"] = 0.0
	book["asset"] = want
	if want != "":
		book["units"] = float(book["units"]) + float(book["cash"]) * 0.997 \
			/ float(GameState.market_prices.get(want, 1.0))
		book["cash"] = 0.0


func _holding_value(book: Dictionary) -> float:
	var held := 0.0
	if str(book["asset"]) != "":
		held = float(book["units"]) * float(GameState.market_prices.get(str(book["asset"]), 0.0))
	return float(book["cash"]) + held


func _check_main_game_boom() -> void:
	var source := FileAccess.get_file_as_string("res://scenes/MainGame.gd")
	var at := source.find("\"market_boom\":")
	_expect(at >= 0, "MainGame has no market_boom branch")
	if at < 0:
		return
	var body := source.substr(at, 700)
	var gate := body.find("FULL_STORY_FLOW.is_full_run()")
	var shock := body.find("apply_market_shock()")
	_expect(gate >= 0 and shock > gate, "market_boom does not skip the shock in a full run")


func _check_tape() -> void:
	seed(7305)
	var inv := _fresh_market(true)
	var prefix := []
	for month in MONTHS:
		inv.process_month(NewsManager.generate_monthly_news())
		if month == 11:
			prefix = INV.TAPE.bars(INV.TAPE.days("samsung"), 1)
	_expect(not INV.TAPE.available("gangnam_share") and not INV.TAPE.available("seed_startup"), "illiquid valuation became an exchange trade")
	for id in INV.TAPE.STYLES:
		var days := INV.TAPE.days(id)
		var daily := INV.TAPE.bars(days, 1)
		var weekly := INV.TAPE.bars(days, 5)
		var monthly := INV.TAPE.bars(days, 20)
		_expect(daily.size() == 1200 and weekly.size() == 240 and monthly.size() == 60, id + " incomplete history")
		if id == "samsung":
			_expect(daily.slice(0, 240) == prefix, "later markets changed previous candles")
		for i in daily.size():
			var b: Dictionary = daily[i]
			_expect(b.v > 0 and b.l > 0 and b.h >= maxf(b.o,b.c) and b.l <= minf(b.o,b.c), id + " bad tick bounds")
			if i % 20 == 19:
				var sum := 0
				var month := floori(i / 20.0)
				var m: Dictionary = monthly[month]
				for w in range(month * 4, month * 4 + 4):
					sum += weekly[w].v
					_expect(weekly[w].h <= m.h and weekly[w].l >= m.l and weekly[w].c == daily[5*w+4].c, "weekly candle")
				_expect(m.c == GameState.price_history[id][month] and b.c == m.c and m.o == daily[i-19].o and m.v == sum, id + " inconsistent aggregation")
		for j in 3:
			var window: int = INV.TAPE.WINDOWS[j]
			var sum := 0.0
			for k in window:
				sum += daily[-1-k].c
			_expect(daily[window-2].ma[j] == 0 and is_equal_approx(sum / window, daily[-1].ma[j]), "MA window")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(GameState.market_context))
	GameState.market_context = restored
	var replay := INV.TAPE.days("samsung")
	for i in prefix.size():
		_expect(prefix[i].v == replay[i].v, "reload changed volume")
		for field in ["o", "h", "l", "c"]:
			_expect(is_equal_approx(prefix[i][field], replay[i][field]), "reload changed " + field)
	var flat := []
	for i in 21:
		flat.append({"o":100.0, "h":100.0, "l":100.0, "c":100.0, "v":100})
	flat[20].h = 105.0
	flat[20].l = 95.0
	flat[20].c = 96.0
	flat[20].v = 200
	var spike: Dictionary = INV.TAPE.bars(flat,1).back()
	_expect(spike.failed_break and spike.panic and spike.relative_volume == 2 and spike.cross == 0, "false breakout / volume baseline")
	var crosses := []
	for i in 65:
		var price := 100.0 + (absf(i - 20.0) if i < 40 else 60.0 - i)
		crosses.append({"o":price,"h":price,"l":price,"c":price,"v":1})
	var signs := []
	for bar in INV.TAPE.bars(crosses,1):
		if bar.cross: signs.append(bar.cross)
	_expect(signs == [1,-1], "missing or repeated 5/20 crossover")
	GameState.market_context.erase(INV.TAPE.KEY)
	_expect(INV.TAPE.days("samsung").is_empty(), "invented an old tape")
	inv.process_month([])
	_expect(INV.TAPE.days("samsung").size() == 20, "old save did not start at the first new auction")
	inv.free()
	print("MARKET_TAPE_OK symbols=", INV.TAPE.STYLES.size(), " days=1200 weeks=240 months=60")


# Price-only counterfactual. Replay the same settled series for each policy,
# including the board's 50% buy, full sale, fees and dividends. Mark to market
# after month 60. Only the last completed bar is used at each decision.
func _chart_study() -> void:
	var strategies := ["index", "fast", "trend", "both", "cautious"]
	var outcomes := {"index":[], "fast":[], "trend":[], "both":[], "cautious":[]}
	var totals := {}
	var fills := 0
	for sample in SEEDS:
		seed(7000 + sample)
		var market := _fresh_market(true)
		for month in MONTHS:
			market.process_month(NewsManager.generate_monthly_news())
		var daily := INV.TAPE.bars(INV.TAPE.days("kospi_etf"), 1)
		var quotes: Array = GameState.price_history.kospi_etf
		market.free()
		for month in range(2, MONTHS - 1):
			var i := (month+1)*20 - 1
			var b: Dictionary = daily[i]
			var move: float = quotes[month+1] / quotes[month] - 1.0
			var keys := ["all", "fast+" if b.ma[0] > b.ma[1] else "fast-", "trend+" if b.ma[1] > b.ma[2] else "trend-"]
			var cross := 0
			for k in range(i-4,i+1):
				if daily[k].cross != 0:
					cross = daily[k].cross
			if cross: keys.append("gold" if cross > 0 else "dead")
			if b.relative_volume >= 1.6: keys.append("volume")
			if b.failed_break: keys.append("failure")
			for key in keys:
				var tally: Array = totals.get_or_add(key, [0,0,0.0])
				tally[0] += 1
				tally[1] += int(move > 0)
				tally[2] += move
		for policy in strategies:
			var inv := _fresh_market(true)
			GameState.money = 0.0
			GameState.mental = 80
			for month in range(2, MONTHS):
				GameState.market_prices.kospi_etf = quotes[month]
				inv._apply_dividends()
				if month == MONTHS - 1: break
				GameState.add_settled_cash(1000000)
				var ma: Array = daily[(month+1)*20-1].ma
				var fast: bool = ma[0] > ma[1]
				var trend: bool = ma[1] > ma[2]
				var buy: bool = {"index":true, "fast":fast, "trend":trend, "both":fast and trend, "cautious":fast or trend}[policy]
				if buy:
					_expect(inv.buy_asset("kospi_etf", floor(GameState.money / 2)).success, "chart buy")
					fills += 1
				elif GameState.portfolio.has("kospi_etf"):
					_expect(inv.sell_asset("kospi_etf", 1.0).success, "chart sale")
					fills += 1
			outcomes[policy].append(roundi(GameState.get_total_asset_value()))
			inv.free()
	for policy in strategies:
		var values: Array = outcomes[policy].duplicate()
		var wins := 0
		for i in SEEDS: wins += int(values[i] > outcomes.index[i])
		values.sort()
		print("CHART_RESULTS ",policy," median=",(values[99]+values[100])*0.5," beats_index=",wins)
	print("CHART_STUDY ",totals," orders=",fills," errors=",_failures.size())
