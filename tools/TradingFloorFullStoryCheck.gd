extends Node
## ORDER-839 T1 regression: the trading board is a full-story activity.
## The portfolio habit scenes' first choice opens it (FullStoryFlow activity
## `trading_floor`), the habit calls again after four weeks at the earliest,
## orders have no quota or action-point cost, buys are cash
## ratios and sells holding ratios, only assets the story has opened are
## listed (a holding always stays), the hidden low-mental fee is capped, the
## chart keeps sixty months, and the session summary is what MainGame
## receipts. A run that has used the board keeps it while all in cash, and
## deleting the app closes it. Outside a full run the board still spends
## action points.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const HABIT := preload("res://systems/BranchHabit.gd")
const INV := preload("res://systems/InvestmentSystem.gd")
const BOARD := preload("res://scenes/TradingFloor.gd")

var _failures: Array[String] = []
var _closed := 0


func _ready() -> void:
	await get_tree().process_frame
	_check_ledger()
	_check_activity_source()
	_check_paycheck_quote_access()
	_check_unlocks()
	_check_sale_cost_basis()
	await _check_last_decision_review()
	await _check_full_run_session()
	await _check_pad_order_path()
	await _check_credit_trade()
	await _check_bank_steps()
	await _check_visible_cycle_orders()
	await _check_reader_funding()
	await _check_reader_mortgage_orders()
	await _check_legacy_session()
	_check_main_game_routes()
	_check_overheard_and_headlines()
	_check_saved_market_news_translation()
	_check_mortgage()
	_check_trade_boundaries()
	_check_market_bulletins()
	BGMPlayer.stop()
	await AudioManager.drain_pending_timers_for_exit()
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		var player := node as AudioStreamPlayer
		player.stop()
		player.stream = null
	# The audio thread releases stopped playbacks on its own mix boundary.
	await preload("res://tools/AudioMixClock.gd").drain(get_tree())
	GameState.flags.erase(FLOW.STATE_KEY)
	if not _failures.is_empty():
		for failure in _failures:
			push_error("TRADING_FLOOR_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("TRADING_FLOOR_CHECK_OK tiers=%d credit=1 ledger=1 source=1 pad_order=select/quote/fill unlock=6 session=1 legacy=1 routes=1 overheard=5 headlines=2 templates=79 aligned_topics=553 mortgage=5 bank=keyboard/pad/mouse/limits/receipt/monthly-interest reader_funding=locked/liquidate/fill/low-cash-exit" % [
		(BOARD.ledger().get("tiers", []) as Array).size()])
	get_tree().quit(0)


## ORDER-835 E5: the overheard line follows the mania's stage and is silent
## outside it; headlines come from the newest month only, without RNG.
func _check_overheard_and_headlines() -> void:
	var saved_market: Dictionary = GameState.market_context.duplicate(true)
	var saved_news: Array = GameState.news_log.duplicate(true)
	var lines := {}
	for case in [["calm", {}, 50], ["early", {"active": true}, 60], ["mid", {"active": true}, 75],
			["top", {"active": true}, 90], ["broke", {"burst_now": true}, 30]]:
		GameState.market_context["crypto_bubble"] = case[1]
		GameState.market_context["fear_greed"] = case[2]
		lines[case[0]] = BOARD.overheard_line()
	_expect(str(lines["calm"]).is_empty(), "an overheard line shows with no mania")
	for stage in ["early", "mid", "top", "broke"]:
		_expect(not str(lines[stage]).is_empty(), "no overheard line at the %s stage" % stage)
	_expect(lines["early"] != lines["mid"] and lines["mid"] != lines["top"] and lines["top"] != lines["broke"],
		"the overheard line does not change with the mania's stage")
	GameState.market_context = {}
	var saved_month: int = GameState.month
	GameState.month = 2
	GameState.news_log = [
		{"id": "old", "year": 2026, "month": 1, "headline": "old {topic}", "topics": ["a"]},
		{"id": "n1", "year": 2026, "month": 2, "headline": "one {topic}", "topics": ["b"]},
		{"id": "n2", "year": 2026, "month": 2, "headline": "two {topic}", "topics": ["c"]},
	]
	var heads: Array = BOARD.latest_headlines(3)
	_expect(heads == ["two c", "one b"], "headlines are not the newest month's: %s" % str(heads))
	# A logged item shows in the current language, not the one it was drawn in.
	var template: Dictionary = DataRegistry.news_templates[0]
	GameState.month = 3
	GameState.news_log = [{"id": str(template.get("id", "")), "year": 2026, "month": 3,
		"headline": "STALE {topic}", "topics": ["stale"]}]
	var fresh: Array = BOARD.latest_headlines(1)
	_expect(fresh.size() == 1 and not str(fresh[0]).contains("STALE"),
		"a logged headline keeps the language it was drawn in")
	# A disk load parses numeric dates as floats. It must not pick a new topic
	# or split the month's list when a fresh integer-dated item is appended.
	var row := {"id": "news_month_probe", "year": 2026, "month": 6,
		"headline": "{topic}", "topics": ["a", "b", "c", "d", "e", "f", "g"]}
	GameState.month = 6
	GameState.news_log = [row]
	var original: Array = BOARD.latest_headlines(1)
	GameState.news_log = JSON.parse_string(JSON.stringify(GameState.news_log))
	GameState.news_log.append(row)
	_expect(BOARD.latest_headlines(2) == original + original,
		"slot reload changed the topic or split headlines from the same month")
	GameState.month = saved_month
	GameState.market_context = saved_market
	GameState.news_log = saved_news


func _check_saved_market_news_translation() -> void:
	var language := LocaleManager.language
	var saved: Array = GameState.news_log.duplicate(true)
	LocaleManager.set_language("ko")
	var source: Array = DataRegistry.news_templates.duplicate(true)
	var saved_month: int = GameState.month
	GameState.month = 6
	var korean: Dictionary = BOARD._current_template("news_077").duplicate(true)
	korean["year"] = 2026
	korean["month"] = 6
	GameState.news_log = [korean]
	var original := BOARD.latest_headlines(1)
	LocaleManager.set_language("en")
	var unique_headlines := {}
	var topic_count := 0
	for row in source:
		var localized: Dictionary = BOARD._current_template(str(row["id"]))
		var topics: Array = localized.get("topics", [])
		var headline := str(localized.get("headline", ""))
		_expect(topics.size() == row["topics"].size() and not topics.has("")
			and headline.count("{topic}") == 1 and not unique_headlines.has(headline),
			"missing English news topics or repeated headline for " + str(row["id"]))
		for key in ["category", "sentiment", "coverage", "legacy_market_effect", "misleading_chance"]:
			_expect(localized.get(key) == row.get(key), "language changed news signal " + str(row["id"]))
		unique_headlines[headline] = true
		topic_count += topics.size()
	var translated := BOARD.latest_headlines(1)
	_expect(unique_headlines.size() == 79 and topic_count == 553
		and original.size() == 1 and "내집 마련 포기" in str(original[0])
		and translated.size() == 1 and "give up on buying a home" in str(translated[0]),
		"the same saved story must cover the same housing survey in KO and EN")
	GameState.news_log = JSON.parse_string(JSON.stringify(GameState.news_log))
	_expect(BOARD.latest_headlines(1) == translated, "saved English news changed on reload")
	LocaleManager.set_language("ko")
	_expect(BOARD.latest_headlines(1) == original, "the original subject changed on return to Korean")
	LocaleManager.set_language(language)
	GameState.month = saved_month
	GameState.news_log = saved


## Capture the actual month of each market announcement, then reopen that
## market snapshot in every locale without replaying the monthly simulation.
func _check_market_bulletins() -> void:
	var saved_context: Dictionary = GameState.market_context.duplicate(true)
	var saved_log: Array = GameState.action_log.duplicate(true)
	var saved_news: Array = GameState.news_log.duplicate(true)
	var language := LocaleManager.language
	var examples := {}
	var market := INV.new()
	GameState.market_context = {"cycle": "bull", "fear_greed": 50}
	GameState.news_log = []
	seed(835)
	for _month_index in range(480):
		for pair in [["gangnam_boom", "_gangnam_boom_month", "ended_now"],
				["crypto_bubble", "_crypto_bubble_month", "burst_now"]]:
			market.call(pair[1])
			var state: Dictionary = GameState.market_context[pair[0]]
			for flag in ["started_now", pair[2]]:
				if bool(state.get(flag, false)):
					var id := "%s/%s" % [pair[0], flag]
					var snapshot: Dictionary = {str(pair[0]): state.duplicate(true)}
					examples[id] = snapshot
					var headline := INV.gangnam_bulletin(state) if pair[0] == "gangnam_boom" else INV.crypto_bulletin(state)
					_expect(GameState.action_log.back().message == headline, "monthly log differs: " + id)
		if examples.size() == 4:
			break
	market.free()
	_expect(examples.size() == 4, "the market did not publish all four bulletins")
	var texts := {}
	for locale_id in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(locale_id)
		for id in examples:
			GameState.market_context = JSON.parse_string(JSON.stringify(examples[id]))
			var headlines := BOARD.latest_headlines(1)
			_expect(headlines.size() == 1, "saved market bulletin missing: " + str(id))
			if headlines.size() == 1:
				texts[headlines[0]] = true
		GameState.market_context = {"gangnam_boom": {"started_now": true}, "crypto_bubble": {"started_now": true, "active": true}}
		var both := BOARD.latest_headlines(2)
		_expect(both == [INV.gangnam_bulletin(GameState.market_context.gangnam_boom),
			INV.crypto_bulletin(GameState.market_context.crypto_bubble)]
			and BOARD.latest_headlines(1) == both.slice(0, 1) and not BOARD.overheard_line().is_empty(),
			"simultaneous headlines hid the housing signal or coin talk")
	GameState.market_context = {"gangnam_boom": {"active": true, "months": 2}, "crypto_bubble": null}
	_expect(BOARD.latest_headlines(2).is_empty() and BOARD.latest_headlines(0).is_empty(),
		"a quiet month repeated an earlier bulletin")
	_expect(texts.size() == 20, "four bulletins did not resolve independently in five languages")
	LocaleManager.set_language(language)
	GameState.market_context = saved_context
	GameState.action_log = saved_log
	GameState.news_log = saved_news


## ORDER-835 E5 3: a Gangnam share bought with a mortgage — two parts loan to
## one part cash at most, within the loan-to-value limit; refused beyond it;
## its interest joins the monthly bill.
func _check_mortgage() -> void:
	var saved := {"money": GameState.money, "portfolio": GameState.portfolio.duplicate(true),
		"loans": GameState.loans.duplicate(true), "prices": GameState.market_prices.duplicate(true)}
	GameState.portfolio = {}
	GameState.loans = {"bank": 0.0, "second": 0.0}
	GameState.market_prices["gangnam_share"] = 50_000_000.0
	GameState.money = 100_000_000.0
	var original_mental := int(GameState.mental)
	GameState.mental = 65
	var limited := BOARD.mortgage_loan_for(1_000_000)
	_expect(limited < 2_000_000 and limited <= (1_000_000 + limited) * 0.977 * 0.67
		and limited + 1 > (1_000_001 + limited) * 0.977 * 0.67, "post-fee LTV boundary")
	GameState.mental = 80
	_expect(BOARD.mortgage_loan_for(50_000_000) == 100_000_000, "half the cash does not carry a loan of twice that")
	_expect(not GameState.borrow_mortgage(200_000_000.0, 150_000_000.0), "a loan above the loan-to-value limit was granted")
	var interest_before := GameState.get_monthly_loan_interest()
	_expect(GameState.borrow_mortgage(100_000_000.0, 150_000_000.0), "a loan within the limit was refused")
	_expect(is_equal_approx(float(GameState.loans.get("mortgage", 0.0)), 100_000_000.0), "the mortgage is not recorded")
	_expect(GameState.get_monthly_loan_interest() > interest_before, "the mortgage adds no monthly interest")
	_expect(is_equal_approx(float(GameState.money), 200_000_000.0), "the loan did not reach the cash")
	GameState.mental = original_mental
	GameState.money = saved["money"]
	GameState.portfolio = saved["portfolio"]
	GameState.loans = saved["loans"]
	GameState.market_prices = saved["prices"]


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _check_ledger() -> void:
	var ledger := BOARD.ledger()
	_expect(not ledger.has("orders_per_session"), "unexpected order quota")
	var asset_ids := {}
	for asset in DataRegistry.assets:
		asset_ids[str(asset.get("id", ""))] = true
	for raw in ledger.get("tiers", []):
		var tier: Dictionary = raw
		for aid in tier.get("assets", []):
			_expect(asset_ids.has(str(aid)), "tier %s lists unknown asset %s" % [tier.get("id"), aid])
		for event_id in tier.get("requires_any_event", []):
			_expect(not DataRegistry.find_event(str(event_id)).is_empty(),
				"tier %s waits for missing scene %s" % [tier.get("id"), event_id])
		_expect(tier.get("available_from_start", false) or not (tier.get("requires_any", []) as Array).is_empty()
			or not (tier.get("requires_any_event", []) as Array).is_empty(),
			"tier %s opens with nothing" % tier.get("id"))


func _check_activity_source() -> void:
	_expect(FLOW.ACTIVITY_FLAGS.get("trading_floor", "") == "open_trading_after_story",
		"FullStoryFlow has no trading_floor activity flag")
	var sources: Array = FLOW.ACTIVITY_SOURCES.get("trading_floor", [])
	_expect(sources.size() == 2, "trading_floor sources are not the two portfolio habit scenes")
	for raw in sources:
		var pair: Array = raw
		var event: Dictionary = DataRegistry.find_event(str(pair[0]))
		var choices: Array = event.get("choices", [])
		_expect(choices.size() == 2, "%s does not have open/leave choices" % pair[0])
		if choices.size() > int(pair[1]):
			var flags: Array = (choices[int(pair[1])] as Dictionary).get("flags", [])
			_expect(flags.has("open_trading_after_story"), "%s choice %d does not open the board" % pair)
			_expect(not (choices[int(pair[1])] as Dictionary).has("market_buy"),
				"%s still buys from the scene" % pair[0])
	var habit_ledger := HABIT.ledger()
	for raw in habit_ledger.get("activities", []):
		var activity: Dictionary = raw
		if str(activity.get("id", "")) != "portfolio":
			continue
		_expect(HABIT._gap_after_go(habit_ledger, activity) == 4, "portfolio does not wait four weeks")
		for ev in activity.get("events", []):
			var go: Array = (ev as Dictionary).get("go", [])
			_expect(go.size() == 1 and int(go[0]) == 0, "portfolio go index is not the open choice")
	_expect(HABIT._gap_after_go(habit_ledger, {"id": "racetrack"}) == 1,
		"the shared return gap changed for other activities")
	var portfolio: Dictionary = {}
	for raw in habit_ledger.get("activities", []):
		if str((raw as Dictionary).get("id", "")) == "portfolio":
			portfolio = raw
	var lesson := {"investment_lesson_1": true}
	_expect(HABIT._eligible(portfolio, lesson, false), "a learner needs a purchase to reach the first order")
	_expect(HABIT._eligible(portfolio, lesson, true), "a holding does not open the board")
	_expect(HABIT._eligible(portfolio, {"invest_self_directed": true}, false),
		"'I have my own way' does not lead to the board")
	_expect(not HABIT._eligible(portfolio, {}, true), "the board opens without any investing choice")
	_expect(BOARD.unlocked_asset_ids({"invest_self_directed": true}, {}).has("kospi_etf"),
		"a self-directed investor sees no assets")
	var guidance: Dictionary = DataRegistry.find_event("arc_invest_guidance")
	for index in [0, 1]:
		var actual_flags := {}
		for flag_id in guidance.choices[index].flags:
			actual_flags[flag_id] = true
		_expect(HABIT._eligible(portfolio, actual_flags, false) == (index == 0),
				"the lesson and savings answers did not lead to their own account access")
	var own_way: Array = ((guidance.get("choices", []) as Array)[2] as Dictionary).get("flags", [])
	_expect(own_way.has("invest_self_directed"), "'I have my own way' does not record the investor")
	_expect(HABIT._eligible(portfolio, {"investment_lesson_1": true, "trading_board_opened": true}, false),
		"a trader all in cash loses the board")
	_expect(not HABIT._eligible(portfolio, {"investment_lesson_1": true,
		"trading_board_opened": true, "trading_app_deleted": true}, true),
		"deleting the app does not close the board")
	var regular: Dictionary = DataRegistry.find_event("habit_portfolio_regular")
	var leave: Array = ((regular.get("choices", []) as Array)[1] as Dictionary).get("flags", [])
	_expect(leave.has("trading_app_deleted"), "the delete-the-app choice does not record it")


func _check_paycheck_quote_access() -> void:
	var venues := preload("res://scenes/ui/FreeActivities.gd")
	var film := preload("res://systems/YearOneFilm.gd")
	var previous_flags := GameState.flags.duplicate(true)
	var previous_portfolio := GameState.portfolio.duplicate(true)
	var cash: float = GameState.money
	var event: Dictionary = DataRegistry.find_event("arc_paycheck_reality")
	GameState.portfolio.clear()
	for index in event.choices.size():
		GameState.flags.clear()
		for flag_id in event.choices[index].flags:
			GameState.flags[flag_id] = true
		_expect(venues.venue_available("trading") == (index == 1), "paycheck choice %d gave the wrong brokerage access" % index)
		_expect(not film.has_traded() and GameState.money == cash, "reading a quote created a purchase")
	GameState.flags = {"trading_board_opened": true, "trading_app_deleted": true}
	_expect(film.has_opened_broker() and not venues.venue_available("trading"), "deleting the app erased history or left the shortcut open")
	GameState.flags = previous_flags
	GameState.portfolio = previous_portfolio


func _check_unlocks() -> void:
	_expect(BOARD.unlocked_asset_ids({}, {}) == ["kospi_etf", "sp500", "samsung", "reits"], "starter assets missing before the first lesson")
	var first := BOARD.unlocked_asset_ids({"investment_lesson_1": true}, {})
	_expect(first == ["kospi_etf", "sp500", "samsung", "reits"], "first lesson opens %s" % str(first))
	var coins := BOARD.unlocked_asset_ids({"investment_lesson_1": true}, {},
		[{"event_id": "inv_crypto_mania", "turn": 60, "choice_index": 1}])
	_expect(coins.has("bitcoin") and coins.has("meme_coin"), "the crypto scene does not open coins")
	var property := BOARD.unlocked_asset_ids({"pb_access": true}, {})
	_expect(property.has("officetel") and property.has("gangnam_share"), "private banking opens %s" % str(property))
	var startup := BOARD.unlocked_asset_ids({}, {},
		[{"event_id": "arc_jaehyuk_03_pitch", "turn": 104, "choice_index": 0}])
	_expect(startup.has("seed_startup") and startup.has("ai_startup"), "a startup pitch does not open startup stakes")
	var held := BOARD.unlocked_asset_ids({}, {"nasdaq_3x": {"quantity": 1.0, "avg_price": 90000.0}})
	_expect(held.has("nasdaq_3x"), "a holding is not kept on the board")


func _fresh(full_run: bool) -> Array:
	GameState.start_new_game()
	GameState.flags.erase(FLOW.STATE_KEY)
	if full_run:
		GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.flags["investment_lesson_1"] = true
	var inv: Node = INV.new()
	add_child(inv)
	inv.initialize()
	var board: Control = BOARD.new()
	board.setup(inv)
	add_child(board)
	board.closed.connect(func(): _closed += 1)
	return [inv, board]


func _check_sale_cost_basis() -> void:
	GameState.start_new_game()
	GameState.mental = 100
	GameState.money = 5342300
	var market := INV.new()
	var basis := 1335575
	var symbol := "kospi_etf"
	GameState.market_prices[symbol] = 40000
	var buy: Dictionary = market.buy_asset(symbol, basis)
	var partial: Dictionary = market.sell_asset(symbol, 0.25)
	if "--stock-save-on-disk" in OS.get_cmdline_user_args():
		var isolated_name := OS.get_environment("STORY_NAMEPLATE_QA_NAMESPACE")
		if not isolated_name.begins_with("GangnamDream_StoryNameplateQA_") or OS.get_user_data_dir().get_file() != isolated_name:
			_expect(false, "disk save requires a fresh isolated namespace")
			market.free()
			return
		var before_reload: float = GameState.money
		_expect(SaveManager.save_game(1), "partial sale could not be saved")
		GameState.portfolio.clear()
		_expect(SaveManager.load_game(1) and GameState.money == before_reload
			and GameState.portfolio.has(symbol), "save did not restore the sale and its single cash movement")
		print("TRADING_COST_DISK_RESTORE cash=%s position=%s" % [GameState.money, GameState.portfolio.get(symbol)])
	else:
		var duplicate: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize(), "", true, true))
		GameState.load_from_dict(duplicate)
	var old_basis := int(GameState.portfolio[symbol].cost_won)
	_expect(partial.cost_won + old_basis == basis, "partial and disk-restored remaining basis disagree")
	GameState.market_prices[symbol] = 42100
	market.buy_asset(symbol, 222223)
	var other: Dictionary = market.buy_asset("samsung", 200000)
	var sale_preview := market.sale_quote(symbol, 1)
	var final: Dictionary = market.sell_asset(symbol, 1)
	_expect(buy.success and other.success and final == sale_preview and final.cost_won == old_basis + 222223
		and partial.profit + final.profit == partial.proceeds + final.proceeds - basis - 222223
		and GameState.portfolio.samsung.cost_won == 200000 and not GameState.portfolio.has(symbol),
		"mixed prices and partial liquidation must conserve each asset's whole-won entry costs")
	GameState.market_prices[symbol] = 40000
	GameState.portfolio[symbol] = {"quantity": 2, "avg_price": 39000}
	market.buy_asset(symbol, 200000)
	var old: Dictionary = market.sell_asset(symbol, 1)
	_expect(old.cost_estimated and old.cost_won == 278000, "legacy costs lost their estimate on a mixed buy")
	market.buy_asset(symbol, basis)
	var exact: Dictionary = market.sell_asset(symbol, 1)
	_expect(exact.proceeds == 1324910 and exact.profit == -10665 and not exact.cost_estimated,
		"unchanged-price purchase and sale must match the wallet")
	var leveraged: Dictionary = market.buy_asset_leveraged(symbol, 100000)
	var leveraged_sale: Dictionary = market.sell_asset(symbol, 1)
	_expect(leveraged.success and leveraged_sale.cost_won == 100000
		and leveraged_sale.proceeds == 97508 and leveraged_sale.profit == -2492, "leveraged cost is actual money paid")
	market.buy_asset_leveraged(symbol, 100000)
	market.buy_asset(symbol, 90000)
	GameState.market_prices[symbol] = 4000
	var before_call: float = GameState.money
	market._check_margin_calls()
	var received := roundi(GameState.money - before_call)
	var log_line := str(GameState.action_log.back())
	_expect(not GameState.portfolio.has(symbol) and received == 0
		and LocaleManager.format_whole_won(received - 190000, true) in log_line,
		"forced liquidation must use both spot and leveraged cash in the same position")
	print("TRADING_COST_WITNESS %s" % JSON.stringify({"basis": basis, "partial": partial, "remaining":old_basis,
		"final":final, "legacy":old, "round_trip":exact, "lev_sale":leveraged_sale}))
	market.free()


func _check_last_decision_review() -> void:
	var previously_closed := _closed
	var pair: Array = _fresh(true)
	var board: Control = pair[1]
	GameState.turn = 21
	GameState.week_of_month = 1
	GameState.mental = 100
	GameState.money = 5342300
	GameState.flags["crypto_seen"] = true
	GameState.market_context["crypto_bubble"] = {"active":true}
	GameState.market_context["fear_greed"] = 86
	GameState.market_prices["meme_coin"] = 100
	board.open()
	board._selected = "meme_coin"
	var opened := {"kind": "talk", "crypto_bubble": {"active":true}, "fear_greed":86}
	FLOW.TRADING_SESSION.note_article_read("meme_coin", opened)
	board._do_buy(100000)
	board._on_close()
	var pending: Dictionary = GameState.market_context.desk_decision.duplicate(true)
	_expect(pending.action == "buy" and pending.fees == 300 and pending.evidence.kind == "talk"
		and pending.article_opened and pending.cash_at_decision == 5242300
		and pending.housing_at_decision == GameState.get_housing_expense()
		and not GameState.market_context.has("desk_review"), "the buy did not retain the quote, read source and cash")
	board.open()
	board._on_close()
	_expect(pending == GameState.market_context.desk_decision, "same-week revisit replaced an actual order")
	GameState.turn = 25
	GameState.market_prices["meme_coin"] = 70
	GameState.market_context["crypto_bubble"] = {}
	GameState.add_settled_cash(2500000)
	FLOW.TRADING_SESSION.settle_price_review()
	var first: Dictionary = GameState.market_context.desk_review.duplicate(true)
	_expect(first.turn == 21 and first.updated == 25 and first.price == 70 and first.entry == 100
		and first.cost == 100000 and first.value == 69790 and first.realized == 0 and first.fees == 300,
		"an unrelated deposit or an incorrect rumour changed the position return")
	var archive: Dictionary = JSON.parse_string(JSON.stringify(GameState.serialize(), "", true, true))
	GameState.load_from_dict(archive)
	FLOW.TRADING_SESSION.settle_price_review()
	_expect(FLOW.TRADING_SESSION.same_persisted_book(first, GameState.market_context.desk_review), "reloading or settling again issued another review")
	var prior_language := str(LocaleManager.language)
	for lang in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		LocaleManager.set_language(lang)
		board.open()
		board._read_price_review()
		for frame in 3:
			await get_tree().process_frame
		var body: Label = board._review_amounts
		_expect(body.get_visible_line_count() >= 5 and body.size.y >= 5 * body.get_line_height(),
			"price review body did not allocate all decision rows in %s" % lang)
		var shown := str(board._review_amounts.text)
		_expect("-30,210" in shown and "69,790" in shown and "300" in shown and "{text}" not in shown
			and board._review.visible and not board._cancel.visible,
			"incorrect or unformatted review in %s" % lang)
		print("TRADING_REVIEW_LOCALE %s %s" % [lang, shown.replace("\n", " | ")])
		board._on_close()
		board._selected = "meme_coin"
		board._on_close()
	LocaleManager.set_language(prior_language)
	_expect(GameState.market_context.desk_decision.action == "hold", "holding a position produced a trade")
	GameState.turn = 29
	FLOW.TRADING_SESSION.settle_price_review()
	_expect(GameState.market_context.desk_review.action == "hold" and GameState.market_context.desk_review.fees == 0,
		"holding incurred a fee")
	board.open()
	board._selected = "samsung"
	board._on_close()
	GameState.turn = 33
	FLOW.TRADING_SESSION.settle_price_review()
	_expect(GameState.market_context.desk_review.action == "cash" and not GameState.market_context.desk_review.holding
		and GameState.market_context.desk_review.value == 0 and GameState.market_context.desk_review.evidence.is_empty(),
		"staying in cash invented a holding or attributed an unread headline")
	for node: Node in pair:
		node.queue_free()
	await get_tree().process_frame
	_closed = previously_closed


func _check_settled_fills(summary: Dictionary) -> void:
	var book: Dictionary = summary["trade_book"]
	_expect(FLOW.TRADING_SESSION.valid(book, 3), "a filled book did not have three valid orders")
	var orders: Array = book["orders"]
	_expect(orders[0]["side"] == "buy" and orders[1]["side"] == "sell" and orders[2]["side"] == "buy"
		and orders[0]["asset_id"] == "kospi_etf" and orders[0]["cash"] == -2500000
		and orders[0]["fee"] == 7500 and orders[1]["profit"] < 0,
		"the actual ETF fills, fee, or sale result were lost")
	var receipt := {"turn": 40, "activity_id": "trading_floor", "status": "closed", "rounds": 3, "trade_book": book}
	var history := {"40": receipt}
	_expect(FLOW.TRADING_SESSION.previous_selector(history, 41) == "last_board_loss", "sale fees disappeared")
	_expect(FLOW.TRADING_SESSION.previous_selector(history, 40).is_empty(), "a visit recalled itself")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(history))
	_expect(FLOW.TRADING_SESSION.previous_selector(restored, 41) == "last_board_loss", "saved orders lost their sign")
	var gain: Dictionary = restored["40"]["trade_book"]["orders"][1]
	gain["profit"] = 12000
	gain["cost_won"] = gain.cash - gain.profit
	_expect(FLOW.TRADING_SESSION.previous_selector(restored, 41) == "last_board_gain", "a sale gain disappeared")
	restored["40"]["trade_book"]["orders"].remove_at(1)
	_expect(FLOW.TRADING_SESSION.previous_selector(restored, 41).is_empty(), "a torn order book was trusted")
	restored["40"]["rounds"] = 2
	_expect(FLOW.TRADING_SESSION.previous_selector(restored, 41) == "last_board_concentrated",
		"a purchase was called a loss or its concentrated holding was missed")
	restored["40"]["trade_book"]["holdings"] = {"one": 69, "two": 31}
	_expect(FLOW.TRADING_SESSION.previous_selector(restored, 41).is_empty(), "balanced holdings looked concentrated")
	restored["40"]["trade_book"]["holdings"] = {"one": 70, "two": 30}
	_expect(FLOW.TRADING_SESSION.previous_selector(restored, 41) == "last_board_concentrated", "70% boundary")
	history["41"] = {"turn": 41, "activity_id": "trading_floor", "status": "cancelled", "rounds": 0}
	_expect(FLOW.TRADING_SESSION.previous_selector(history, 42).is_empty(), "an empty visit inherited an older sale")
	history["41"]["status"] = "closed"
	history["41"]["rounds"] = 1
	_expect(FLOW.TRADING_SESSION.previous_selector(history, 42).is_empty(), "an older save invented an order")


func _check_full_run_session() -> void:
	var pair := _fresh(true)
	var inv: Node = pair[0]
	var board: Control = pair[1]
	GameState.add_settled_cash(10_000_000.0 - float(GameState.money))
	GameState.mental = 80
	var ap_before := int(GameState.action_points)
	board.open()
	await get_tree().process_frame
	_expect(board.visible and int(board.call("filled_orders")) == 0, "a new session already has fills")
	_expect(bool(GameState.flags.get("trading_board_opened", false)), "opening the board is not recorded")
	_expect(not (board.call("_asset_ids") as Array).has("bitcoin"), "a locked asset is listed")
	# Reading a company disclosure can precede an order of a fund holding it.
	var publication := {"id": "test_filing", "asset_effects": {"samsung":0.05, "kospi_etf":0.006}}
	FLOW.TRADING_SESSION.note_article_read("samsung", publication)
	FLOW.TRADING_SESSION.remember_decision("kospi_etf", [], {})
	_expect(GameState.market_context.desk_decision.evidence == publication, "known ETF exposure lost the read article")
	GameState.market_context.erase("desk_decision")
	FLOW.TRADING_SESSION.remember_decision("sp500", [], {})
	_expect(GameState.market_context.desk_decision.evidence.is_empty(), "a domestic disclosure followed an unrelated US ETF")
	GameState.market_context.erase("desk_decision")
	# The fee warning gains a second line below 70 mental.
	GameState.mental = 52
	board.call("_refresh")
	await get_tree().process_frame
	await get_tree().process_frame
	var note: Label = board.get("_trade_label")
	var buy: HBoxContainer = board.get("_buy_row")
	_expect(not note.get_global_rect().intersects(buy.get_global_rect()) or not buy.is_visible_in_tree(),
		"the fee warning overlaps the buy buttons")
	GameState.mental = 80
	board.call("_select", "kospi_etf")
	var cash := float(GameState.money)
	board.call("_do_buy", int(floor(cash * 0.25)))
	var held: Dictionary = GameState.portfolio.get("kospi_etf", {})
	var value := float(held.get("quantity", 0.0)) * float(GameState.market_prices.get("kospi_etf", 0.0))
	_expect(absf(float(GameState.money) - cash * 0.75) <= 1.0, "a 25% buy did not take a quarter of the cash")
	_expect(value > cash * 0.25 * 0.99 and value < cash * 0.25, "the buy fee is not about 0.3%")
	_expect(int(GameState.action_points) == ap_before, "a full-run order spent action points")
	var loans := GameState.loans.duplicate(true)
	GameState.loans["mortgage"] = 12_000_000.0
	board.call("_refresh")
	var hud: GridContainer = board.get("_hud")
	var net_amount := LocaleManager.format_whole_won(roundi(GameState.money + value - GameState.get_loan_total()))
	var cash_amount := LocaleManager.format_whole_won(roundi(GameState.money))
	_expect(hud.get_child_count() == 6 and hud.get_child(1).text == net_amount and hud.get_child(3).text == cash_amount
		and hud.get_child(5).text == LocaleManager.format_whole_won(roundi(GameState.get_loan_total())),
		"the board lost the loan, holding, or exact spendable cash")
	GameState.loans = loans
	board.call("_do_sell", 0.5)
	board.call("_do_buy", int(floor(float(GameState.money) * 0.1)))
	_expect(int(board.call("filled_orders")) == 3, "three fills were not recorded")
	var summary: Dictionary = board.call("get_session_summary")
	_expect(int(summary.get("rounds", -1)) == 3, "the summary does not count three orders")
	_expect(float(summary.get("net", 0.5)) == floor(float(summary.get("net", 0.5))),
		"the session net is not whole won")
	_check_settled_fills(summary)
	var after_three := float(GameState.money)
	board.call("_do_buy", int(floor(float(GameState.money) * 0.1)))
	_expect(float(GameState.money) < after_three and board.filled_orders() == 4, "a fourth order was blocked")
	# A tired mind pays at most the capped hidden fee.
	GameState.mental = 0
	var fee: Dictionary = inv.buy_asset("sp500", 1_000_000.0)
	_expect(bool(fee.get("success", false)) and float(fee.get("fee", 1e9)) <= 1_000_000.0 * 0.0231,
		"the low-mental fee is not capped in a full run")
	for _m in range(30):
		inv.process_month(NewsManager.generate_monthly_news())
	_expect((GameState.price_history.get("kospi_etf", []) as Array).size() == 30,
		"the full-run chart does not keep its months")
	board._select("kospi_etf")
	await get_tree().process_frame
	await get_tree().process_frame
	_expect(board._chart_button.visible, "missing detailed chart")
	var before := _focus_key()
	var funds: float = GameState.money
	await _pad_press(JOY_BUTTON_Y)
	if board._detail != null:
		var detail: Control = board._detail
		_expect(detail.has_focus() and detail._cursor == 599, "chart did not open on the last close")
		await _pad_press(JOY_BUTTON_DPAD_LEFT)
		_expect(detail._cursor == 598, "candle cursor")
		await _pad_press(JOY_BUTTON_RIGHT_SHOULDER)
		_expect(detail._bars.size() == 120 and detail._cursor == 119, "weekly cursor")
		await _pad_press(JOY_BUTTON_RIGHT_SHOULDER)
		_expect(detail._bars.size() == 30 and detail._cursor == 29, "monthly cursor")
		await _pad_press(JOY_BUTTON_B)
		_expect(board._detail == null and board.visible and before == _focus_key(), "focus after chart close")
	else:
		_expect(false, "chart shortcut")
	_expect(GameState.money == funds and board.filled_orders() == 4, "chart submitted an order")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	board.call("_unhandled_input", cancel)
	_expect(not board.visible and _closed == 1, "Escape does not close the board once")
	board.queue_free()
	inv.queue_free()
	await get_tree().process_frame


func _pad_press(key: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = key
		event.pressed = down
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func _focus_key() -> String:
	var focused := get_viewport().gui_get_focus_owner()
	return str(focused.get_meta("trading_focus_key", "")) if focused else ""


func _board_button(board: Control, key: String) -> Button:
	for node: Button in board.find_children("*", "Button", true, false):
		if node.get_meta("trading_focus_key", "") == key and node.is_visible_in_tree() and not node.disabled:
			return node
	return null


func _pad_activate_key(board: Control, key: String) -> bool:
	var button := _board_button(board, key)
	if button == null:
		return false
	button.grab_focus()
	await _pad_press(JOY_BUTTON_A)
	return true


func _check_credit_trade() -> void:
	var pair := _fresh(true)
	var inv: Node = pair[0]
	var board: Control = pair[1]
	var stock := "samsung"
	GameState.investment_skill = 30
	GameState.money = 8_000_000
	GameState.market_prices[stock] = 100000.0
	board.open()
	board._select(stock, true)
	board._choose_tab("orders")
	await get_tree().process_frame
	_expect(_board_button(board, "buy:credit") == null, "credit before the leverage lesson")
	GameState.event_log.append({"event_id":"leverage_temptation"})
	GameState.investment_skill = 29
	board._refresh()
	_expect(_board_button(board, "buy:credit") == null, "credit below required skill")
	GameState.investment_skill = 30
	for id in ["kospi_3x", "bitcoin", "gangnam_share", "kospi_etf"]:
		board._select(id, true)
		_expect(_board_button(board, "buy:credit") == null, "credit on " + id)
	board._select(stock, true)
	await get_tree().process_frame
	await _pad_activate_key(board, "buy:1")
	if not await _pad_activate_key(board, "buy:credit"):
		_failures.append("credit order unreachable for an eligible stock")
	else:
		_expect(board._review.visible and board._cancel.has_focus(), "credit default did not protect cash")
		await _pad_press(JOY_BUTTON_B)
		_expect(GameState.money == 8_000_000 and board.filled_orders() == 0 and _focus_key() == "buy:credit", "credit cancel changed state")
		await _pad_activate_key(board, "buy:credit")
		await _pad_press(JOY_BUTTON_DPAD_RIGHT)
		await _pad_press(JOY_BUTTON_A)
		var book: Dictionary = board.get_session_summary().trade_book
		_expect(FLOW.TRADING_SESSION.valid(book, 1), "credit fill did not survive settlement")
		if book.orders.size() == 1 and GameState.portfolio.has(stock):
			var legs := {}
			FLOW.TRADING_SESSION.add_cash_legs(legs,book)
			_expect(legs.get("borrowed") == 2_000_000 and legs.get("fees") == -30_000 and legs.get("purchase") == -3_970_000, "broker credit cash legs")
			_expect(GameState.money == 6_000_000 and roundi(GameState.get_total_asset_value()) == 7_970_000, "credit inflated cash or equity")
			_expect(FLOW.TRADING_SESSION.valid(JSON.parse_string(JSON.stringify(book)), 1), "credit JSON roundtrip")
			var fake := book.duplicate(true)
			fake.orders[0].margin_borrowed += 1
			_expect(not FLOW.TRADING_SESSION.valid(fake, 1), "invalid credit receipt accepted")
			_expect(not MetaProgression._check_title_condition("margin_called"), "credit alone earned a liquidation title")
			_expect(_board_button(board, "buy:credit") == null and board._review_order_button.disabled, "mixed cash and credit")
			var snapshot: Dictionary = GameState.serialize().duplicate(true)
			GameState.start_new_game()
			GameState.call("_restore_serialized_snapshot_exact", snapshot)
			_expect(GameState.portfolio[stock].leveraged_amount == 2_000_000
				and GameState.money == 6_000_000 and roundi(GameState.get_total_asset_value()) == 7_970_000,
				"save restoration lost the collateral or counted borrowed money as income")
			var quote: Dictionary = inv.sale_quote(stock, 0.25)
			_expect(quote.principal == 500_000 and quote.cost_won == 500_000, "incorrect partial credit principal")
			board._do_sell(0.25)
			_expect(GameState.portfolio[stock].leveraged_amount == 1_500_000 and FLOW.TRADING_SESSION.valid(board.get_session_summary().trade_book, 2), "partial credit close")
			var cash: float = GameState.money
			GameState.market_prices[stock]=36_000
			inv._check_margin_calls()
			_expect(GameState.portfolio.has(stock) and not MetaProgression._check_title_condition("margin_called"), "premature liquidation")
			GameState.market_prices[stock]=35_000
			inv._check_margin_calls()
			_expect(not GameState.portfolio.has(stock) and MetaProgression._check_title_condition("margin_called"), "forced sale did not unlock")
			var mental: int = GameState.mental
			inv._check_margin_calls()
			_expect(GameState.mental == mental and GameState.money == cash, "double liquidation")
	board.queue_free()
	inv.queue_free()
	await get_tree().process_frame


func _check_pad_order_path() -> void:
	var pair := _fresh(true)
	var board: Control = pair[1]
	GameState.add_settled_cash(6_193_163.0 - GameState.money)
	board.open()
	await get_tree().process_frame
	await get_tree().process_frame
	var ids: Array = board.call("_asset_ids")
	var asset: String = ids[1]
	_expect(_focus_key() == "asset:" + str(ids[0]), "board did not open on first stock")
	await _pad_press(JOY_BUTTON_DPAD_DOWN)
	_expect(_focus_key() == "asset:" + asset, "D-pad did not reach second stock")
	await _pad_press(JOY_BUTTON_A)
	_expect(board.get("_selected") == asset, "stock confirmation did not select second stock")
	await _pad_activate_key(board, "tab:orders")
	await _pad_activate_key(board, "buy:0")
	await _pad_press(JOY_BUTTON_DPAD_RIGHT)
	_expect(_focus_key() == "buy:1", "d-pad did not reach adjacent 25% ratio")
	await _pad_press(JOY_BUTTON_A)
	_expect(board._quote_grid.get_child(1).text == LocaleManager.format_whole_won(1_548_290)
		and GameState.money == 6_193_163 and board.filled_orders() == 0 and not board._review.visible,
		"25% must select and show the priced order without a fill")
	await _pad_activate_key(board, "review_order")
	_expect(board._review.visible and board._confirm.has_focus() and int(board.filled_orders()) == 0, "opening review placed an order")
	await _pad_press(JOY_BUTTON_B)
	_expect(board.visible and not board._review.visible and _focus_key() == "review_order" and GameState.money == 6_193_163 and int(board.filled_orders()) == 0, "cancel changed wallet, fills or focus")
	await _pad_activate_key(board, "review_order")
	await _pad_press(JOY_BUTTON_A)
	var orders: Array = board.get_session_summary().get("trade_book", {}).get("orders", [])
	_expect(orders.size() == 1 and orders[0].asset_id == asset and orders[0].cash == -1_548_290 and GameState.money == 4_644_873 and GameState.portfolio.has(asset), "pad confirmation did not fill the selected stock exactly once")
	board.queue_free()
	pair[0].queue_free()
	await get_tree().process_frame


func _check_visible_cycle_orders() -> void:
	var pair := _fresh(true)
	var board: Control = pair[1]
	var driver := preload("res://tools/FullStoryPolicyRun.gd").new()
	driver.set("_profile", {"trading_strategy": "cycle"})
	GameState.money = 10_000_000.0
	GameState.mental = 80
	GameState.flags["arc_invest_first_loss_seen"] = true
	board.open()
	await get_tree().process_frame
	await _pad_activate_key(board, "tab:orders")
	await _pad_activate_key(board, "side:sell")
	_expect(board._review_order_button.disabled and not board._trade_label.text.is_empty(),
		"an empty holding must show the reason and disable order review")
	var quote := LocaleManager.format_whole_won(35_001)
	_expect(board.call("_quote_price", 35_001.4) == quote, "chart quotes must retain whole-won precision")
	GameState.price_history["nasdaq"] = [100]
	_expect("—" in str(board.call("_quote_change", "nasdaq")), "the first quote claimed a price movement")
	GameState.price_history["nasdaq"] = [100, 100]
	_expect("0.0%" in str(board.call("_quote_change", "nasdaq"))
			and "▲" not in str(board.call("_quote_change", "nasdaq")), "a flat quote was marked up")
	GameState.price_history["nasdaq"] = [100, 110]
	_expect("▲ +10.0%" in str(board.call("_quote_change", "nasdaq")), "an actual rise is missing")
	GameState.price_history["nasdaq"] = [100, 95]
	_expect("▼ -5.0%" in str(board.call("_quote_change", "nasdaq")), "an actual fall is missing")
	GameState.price_history["nasdaq"] = [100, 110, 95, 95]
	board.call("_select", "nasdaq")
	var chart: Control = board.get("_chart")
	_expect(chart.get("_closes") == PackedFloat64Array([100, 110, 95, 95]),
		"the chart must preserve rising, falling and flat monthly closes")
	for id in ["kospi_etf", "sp500"]:
		GameState.price_history[id] = [100, 101, 110]
	GameState.market_context["cycle"] = "bear"
	_expect(driver.call("_trading_plan", board) == [["buy", "nasdaq", 0.5]],
			"rising visible benchmarks must win over a hidden bear label")
	board.call("_select", "nasdaq")
	board.call("_do_buy", 5_000_000)
	GameState.price_history["sp500"] = [110, 105, 100]
	_expect(driver.call("_trading_plan", board) == [["buy", "sp500", 0.25]],
			"mixed benchmarks must give the neutral index order")
	GameState.price_history["kospi_etf"] = [110, 105, 100]
	GameState.market_context["cycle"] = "bull"
	_expect(driver.call("_trading_plan", board) == [["sell", "nasdaq", 1.0]],
			"falling visible benchmarks must win over a hidden bull label")
	board.call("_do_sell", 1.0)
	var summary: Dictionary = board.call("get_session_summary")
	_expect(summary["rounds"] == 2 and GameState.money < 10_000_000.0
			and not GameState.portfolio.has("nasdaq"), "cycle round trip must fill and pay fees")
	GameState.price_history.clear()
	_expect(driver.call("_trading_plan", board) == [["buy", "sp500", 0.25]],
			"an empty chart was treated as a trend")
	board.call("_on_close")
	driver.free()
	board.queue_free()
	pair[0].queue_free()
	await get_tree().process_frame


## Prepared replay of the cash and ETF position at reader s01 W162. Prices of
## unheld assets come from the normal board fixture, not the original run.
func _check_reader_funding() -> void:
	var pair := _fresh(true)
	var inv: Node = pair[0]
	var board: Control = pair[1]
	var reader := preload("res://tools/FullStoryPolicyRun.gd").new()
	reader.set("_profile", {"trading_strategy": "mania_reader"})
	GameState.money = -1_208_984.0
	GameState.portfolio = {"kospi_etf": {"quantity": 96.4628578807495, "avg_price": 32966.2143322691}}
	GameState.market_prices["kospi_etf"] = 37862.0507002794
	GameState.market_context = {"cycle": "bull", "fear_greed": 60,
			"crypto_bubble": {"active": true}, "gangnam_boom": {"active": false}}
	board.open()
	await get_tree().process_frame
	_expect(reader.call("_trading_plan", board) == [],
			"a locked signal asset caused a liquidation")
	GameState.event_log.append({"event_id": "inv_crypto_mania"})
	var plan: Array = reader.call("_trading_plan", board)
	_expect(plan == [["sell", "kospi_etf", 1.0], ["buy", "meme_coin", 0.5]],
			"the reader could not fund an unlocked signal from its ETF")
	board.call("_select", "kospi_etf")
	board.call("_do_sell", 1.0)
	_expect(GameState.money == 2_425_036.0 and int(board.call("filled_orders")) == 1,
			"the W162 ETF sale did not fund the second order with settled cash")
	board.call("_select", "meme_coin")
	board.call("_do_buy", int(floor(float(GameState.money) * 0.5)))
	_expect(GameState.portfolio.has("meme_coin") and int(board.call("filled_orders")) == 2,
			"the signal purchase did not settle on the actual board")
	GameState.money = -1.0
	GameState.market_context["crypto_bubble"] = {"active": false}
	_expect(reader.call("_trading_plan", board) == [["sell", "meme_coin", 1.0]],
			"low cash suppressed the signal exit")
	board.call("_do_sell", 1.0)
	_expect(not GameState.portfolio.has("meme_coin") and int(board.call("filled_orders")) == 3,
			"the sale did not settle with a negative cash balance")
	board.call("_on_close")
	reader.free()
	board.queue_free()
	inv.queue_free()
	await get_tree().process_frame


func _check_reader_mortgage_orders() -> void:
	var pair := _fresh(true)
	var board: Control = pair[1]
	var reader := preload("res://tools/FullStoryPolicyRun.gd").new()
	reader.set("_profile", {"trading_strategy": "mania_reader"})
	GameState.flags["arc_gangnam_real_estate_seen"] = true
	GameState.flags["arc_invest_first_loss_seen"] = true
	GameState.market_context["gangnam_boom"] = {"active": true, "count": 1}
	GameState.money = 1_000_000.0
	board.open()
	board.call("_select", "gangnam_share")
	await get_tree().process_frame
	await _pad_activate_key(board, "tab:orders")
	var order := ["mortgage", "gangnam_share", 0.5]
	_expect(not reader.call("_reader_can_fund_signal", board, order, GameState.money),
			"reader counted the mortgage toward the minimum cash contribution")
	_expect(reader.call("_find_visible_meta_value_button", board, "trading_focus_key", "buy:mortgage") == null,
			"the unavailable mortgage button accepted input")
	board.call("_do_mortgage_buy", 500_000, 1_000_000)
	_expect(GameState.money == 1_000_000 and GameState.loans.get("mortgage", 0) == 0
			and board.call("filled_orders") == 0 and not GameState.portfolio.has("gangnam_share"),
			"an unavailable mortgage order changed cash, debt, shares or order slots")
	GameState.money = 2_000_000.0
	GameState.mental = 80
	_expect(reader.call("_trading_plan", board) == [order] and reader.call("_trading_plan", board) == [order],
			"previewing an affordable purchase used up the boom entry")
	board.call("_refresh")
	await get_tree().process_frame
	var buy: Button = reader.call("_find_visible_meta_value_button", board, "trading_focus_key", "buy:mortgage")
	_expect(buy != null, "eligible mortgage button missing")
	if buy != null:
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_A
		await _bank_input(buy, pad)
		await _pad_press(JOY_BUTTON_A)
	_expect(GameState.money == 1_000_000 and GameState.loans.get("mortgage", 0) == 2_000_000
			and board.call("filled_orders") == 1 and GameState.portfolio.has("gangnam_share"),
			"minimum enabled mortgage order did not settle exactly once")
	var legs := {}
	FLOW.TRADING_SESSION.add_cash_legs(legs, board.get_session_summary().trade_book)
	_expect(legs.get("borrowed") == 2000000 and legs.purchase + legs.fees + legs.borrowed == -1000000,
		"mortgage cash misclassified as a trading transfer")
	GameState.market_context["gangnam_boom"] = {"active": false}
	GameState.price_history["kospi_etf"] = [120, 110, 100]
	GameState.price_history["sp500"] = [110, 105, 100]
	GameState.market_context["cycle"] = "bull"
	var bullish: Array = reader.call("_trading_plan", board)
	GameState.market_context["cycle"] = "bear"
	_expect(reader.call("_trading_plan", board) == bullish,
			"hidden phase changed reader orders on identical visible charts")
	var market: Node = pair[0]
	var quote: Dictionary = board.call("_order_quote", "sell", 1.0)
	var sold: Dictionary = market.sell_asset("gangnam_share", 1.0)
	_expect(GameState.loans.mortgage == 0 and GameState.money == 1976045 and quote.cash_change == 976045,
		"sale outside the trading board did not retire the same mortgage")
	var sell_order := FLOW.TRADING_SESSION.fill("gangnam_share", "sell", sold)
	var sale_book := FLOW.TRADING_SESSION.closing([sell_order], {}, {})
	FLOW.TRADING_SESSION.add_cash_legs(legs, sale_book)
	_expect(FLOW.TRADING_SESSION.valid(sale_book, 1) and legs.repaid == -2000000
		and legs.fees == -23955 and legs.purchase + legs.sale + legs.fees == -23955, "mortgage receipt legs")
	board.call("_on_close")
	reader.free()
	board.queue_free()
	pair[0].queue_free()
	await get_tree().process_frame


func _bank_input(button: Button, event: InputEvent) -> void:
	button.grab_focus()
	for down in [true, false]:
		event.set("pressed", down)
		get_viewport().push_input(event, true)
		await get_tree().process_frame


func _check_bank_steps() -> void:
	var pair := _fresh(true)
	var board: Control = pair[1]
	GameState.start_new_game()
	var event: Dictionary = DataRegistry.find_event("habit_portfolio_check")
	_expect(FLOW.initialize_fresh_run() and FLOW.begin_chain([event.id]) and GameState.apply_choice(event, event.choices[0])
		and FLOW.close_result(event.id, 0) and FLOW.close_chain() and FLOW.begin_activity("trading_floor"),
		"bank fixture failed its authored activity handoff")
	GameState.monthly_income = 0
	GameState.money = 10_000_000
	board.open()
	await get_tree().process_frame
	await _pad_activate_key(board, "account")
	var borrow: Button = board.get("_bank_borrow")
	var repay: Button = board.get("_bank_repay")
	_expect(borrow.disabled and repay.disabled, "no salary and no debt must disable both bank buttons")
	GameState.monthly_income = 3_000_000
	board.call("_refresh")
	await get_tree().process_frame
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	await _bank_input(borrow, key)
	_expect(GameState.money == 11_000_000 and GameState.loans.get("bank") == 1_000_000,
		"keyboard borrowing did not transfer exactly one million")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	await _bank_input(repay, pad)
	_expect(GameState.money == 10_000_000 and GameState.loans.get("bank") == 0,
		"controller repayment did not retire one million")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = borrow.get_global_rect().get_center()
	mouse.global_position = mouse.position
	await _bank_input(borrow, mouse)
	_expect(GameState.money == 11_000_000 and GameState.loans.get("bank") == 1_000_000,
		"mouse borrowing did not transfer one million")
	var summary: Dictionary = board.call("get_session_summary")
	var book: Dictionary = JSON.parse_string(JSON.stringify(summary.get("trade_book", {})))
	_expect(summary.rounds == 0 and summary.net == 1_000_000 and FLOW.TRADING_SESSION.valid(book, 0)
		and book.get("bank") == {"borrowed_won": 2_000_000.0, "repaid_won": 1_000_000.0},
		"bank-only activity did not preserve the cash flow and principal without consuming orders")
	var applied := FLOW.close_activity("trading_floor", summary.rounds, summary.net, summary.trade_book)
	_expect(applied and FLOW.valid_session(), "bank-only close could not produce a valid saved activity")
	var saved: Dictionary = GameState.serialize().duplicate(true)
	GameState.start_new_game()
	GameState.call("_restore_serialized_snapshot_exact", saved)
	var state := FLOW.snapshot()
	state.activity_receipts = JSON.parse_string(JSON.stringify(state.activity_receipts))
	GameState.flags[FLOW.STATE_KEY] = state
	saved = GameState.serialize().duplicate(true)
	_expect(FLOW.valid_session() and FLOW.close_activity("trading_floor", 0, summary.net, summary.trade_book)
		and GameState.serialize() == saved and GameState.money == 11_000_000, "restored financing replayed cash or principal")
	var interest: float = GameState.get_monthly_loan_interest()
	var terms: Label = board.get("_bank_terms")
	_expect(interest > 0 and terms.text.contains(LocaleManager.format_whole_won(roundi(interest))),
		"board did not show exact monthly interest")
	var cash_before := float(GameState.money)
	var expected_cash := cash_before + GameState.get_monthly_payable_income() - GameState.get_housing_expense() - interest
	GameState.apply_monthly_pressure()
	_expect(GameState.money == expected_cash and GameState.loans.get("bank") == 1_000_000,
		"month-end charged a different amount or changed principal")
	GameState.money = 999_999
	_expect(not board.call("transact_bank_step", false) and GameState.loans.get("bank") == 1_000_000
		and GameState.money == 999_999, "a partial repayment bypassed the full step")
	GameState.loans["bank"] = 54_000_000
	_expect(not board.call("transact_bank_step", true) and GameState.money == 999_999,
		"a borrow crossed the eligible principal limit")
	board.queue_free()
	pair[0].queue_free()
	await get_tree().process_frame


func _check_legacy_session() -> void:
	var pair := _fresh(false)
	var inv: Node = pair[0]
	var board: Control = pair[1]
	GameState.add_settled_cash(10_000_000.0 - float(GameState.money))
	GameState.action_points = 2
	board.open()
	await get_tree().process_frame
	board.call("_select", "kospi_etf")
	board.call("_do_buy", 1_000_000)
	_expect(int(GameState.action_points) == 1, "outside a full run a trade no longer spends action points")
	for _m in range(20):
		inv.process_month(NewsManager.generate_monthly_news())
	_expect((GameState.price_history.get("kospi_etf", []) as Array).size() == 12,
		"outside a full run the price history is not twelve months")
	board.call("_on_close")
	board.queue_free()
	inv.queue_free()
	await get_tree().process_frame


func _check_main_game_routes() -> void:
	var source := FileAccess.get_file_as_string("res://scenes/MainGame.gd")
	_expect(source.contains("func _open_trading_floor():"), "MainGame cannot open the board")
	_expect(source.contains("func _on_trading_floor_closed():"), "MainGame cannot close the board")
	var routed := source.find("\"trading_floor\":\n\t\t\t\t_open_trading_floor()")
	_expect(routed >= 0, "an entry save does not route back into the board")
	_expect(source.contains("trading_floor.closed.connect(_on_trading_floor_closed)"),
		"the board's close signal is not connected")

func _check_trade_boundaries() -> void:
	GameState.start_new_game()
	GameState.flags[FLOW.STATE_KEY] = {"profile": FLOW.PROFILE_FULL}
	GameState.money = 2000000
	GameState.mental = 80
	var market := INV.new()
	var symbol := "samsung"
	GameState.market_prices[symbol] = 70000
	market.buy_asset(symbol, 500000)
	var sale: Dictionary = market.sell_asset(symbol, 1.0)
	_expect(sale.proceeds == 496008, "binary float rounded a half won down")
	var order := FLOW.TRADING_SESSION.fill(symbol, "sell", sale)
	var book: Dictionary = JSON.parse_string(JSON.stringify(FLOW.TRADING_SESSION.closing([order], {}, {})))
	_expect(FLOW.TRADING_SESSION.valid(book, 1), "saved half-won fill would not load")
	book.orders[0].cash += 1
	book.orders[0].profit += 1
	_expect(not FLOW.TRADING_SESSION.valid(book, 1), "inflated receipt accepted")
	market.buy_asset_leveraged(symbol, 200000)
	var held: Dictionary = GameState.portfolio[symbol]
	_expect(INV.position_summary(held, 70000).value == 197000 and GameState._weekly_commitment_portfolio_value() == 197000,
		"borrowed amount treated as wealth")
	var first: Dictionary = market.sell_asset(symbol, 0.75)
	market._check_margin_calls()
	_expect(GameState.portfolio.has(symbol) and held.leveraged_amount == 50000 and first.principal == 150000,
		"partial sale causes false margin call")
	var last: Dictionary = market.sell_asset(symbol, 1.0)
	_expect(first.proceeds + last.proceeds == 195015 and first.profit + last.profit == -4985, "leveraged round trip created cash")
	GameState.mental = 65
	market.buy_asset(symbol, 1000000)
	GameState.market_prices[symbol] = 67900
	var loss := preload("res://systems/BranchBeats.gd").portfolio_pnl_ratio(GameState.portfolio, GameState.market_prices)
	_expect(is_equal_approx(loss, -0.05231), "story gate ignored entry costs")
	market.free()
