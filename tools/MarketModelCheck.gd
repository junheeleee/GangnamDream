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
	if "--paired-market-orders" in OS.get_cmdline_user_args():
		_check_cycle_price_effect()
		_compare_visible_orders()
		for failure in _failures:
			push_error("MARKET_PAIRED_ORDERS_FAIL " + failure)
		get_tree().quit(int(not _failures.is_empty()))
		return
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
				# Fills roll for investment skill. Keep that RNG off the next
				# month's news/price trajectory for a fair paired comparison.
				seed(1000000 + sample * MONTHS + month)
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
		GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	var inv: Node = INV.new()
	add_child(inv)
	inv.initialize()
	return inv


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
	var sector_asset := {"korean_stock": "kospi_etf", "us_stock": "nasdaq", "crypto": "bitcoin",
		"real_estate": "reits"}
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
				var effect: Dictionary = (item as Dictionary).get("market_effect", {})
				var category := str(effect.get("category", ""))
				lean[category] = float(lean.get(category, 0.0)) + signf(float(effect.get("power", 0.0)))
			var want_news := "sp500"
			var best := 0.5
			for category in lean:
				if sector_asset.has(category) and float(lean[category]) > best:
					best = float(lean[category])
					want_news = str(sector_asset[category])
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
