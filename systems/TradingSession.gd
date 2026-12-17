extends RefCounted

const PORTFOLIO_MATH := preload("res://systems/BranchBeats.gd")
## Settled fills and closing positions for the next visit to the brokerage app.
# The broker lends against individual listed shares, never the 3x funds.
const CREDIT_STOCKS := ["samsung", "kakao", "hyundai", "nvidia"]
const CREDIT_FEE := 0.015
const LIQUIDATION_FRACTION := 0.35
const REGULAR := "habit_portfolio_regular"
const COPY := preload("res://locale/trading_bank.json")


# Division by the share price and JSON round trips can move an exact half
# won just below its boundary. Snap only at the precision of those operations.
static func round_sale(value: float) -> float:
	var half := floorf(value) + 0.5
	if absf(value - half) <= minf(0.0001, maxf(1.0, absf(value)) * 1e-13):
		value = half
	return GameState.settle_cash(value)

static func sale_fee(order: Dictionary) -> int:
	var gross := float(order.quantity) * float(order.price)
	return roundi(gross) - roundi(round_sale(gross - float(order.fee)))

static func sale_heading(asset_name: String, proceeds: float, margin_call: bool = false) -> String:
	var key := "trading.fill.margin" if margin_call else "trading.fill.sold"
	return str(COPY.data[key][LocaleManager.language]).format({
		"asset": asset_name, "amount": LocaleManager.format_whole_won(roundi(proceeds))})


## A legacy sale without a cash basis keeps its original profit as an estimate.
static func sale_line(sale: Dictionary) -> String:
	var profit := roundi(sale.profit)
	var received := float(sale.get("proceeds", sale.get("cash", 0)))
	var cost := int(sale.get("cost_won", roundi(received - float(sale.profit))))
	var key: String = "trading.fill.estimated" if sale.get("cost_estimated", not sale.has("cost_won")) else "trading.fill.realized"
	var rate := "%+.2f%%" % (100.0 * profit / cost) if cost > 0 else "—"
	return str(COPY.data[key][LocaleManager.language]).format({
		"profit": LocaleManager.format_whole_won(profit, true), "rate": rate})


## A displayed headline becomes evidence only when the player opens its story.
## Keep the publication with the viewed symbol across visits until quotes refresh.
static func note_article_read(asset: String, publication: Dictionary) -> void:
	if asset.is_empty() or publication.is_empty():
		return
	var reads: Dictionary = GameState.market_context.get("desk_article_reads", {})
	var opened := publication.duplicate(true)
	reads[asset] = opened
	# An article opened on a company page can also inform a purchase of its ETF.
	# Only the published exposure connects another symbol to that same reading.
	for related in opened.get("asset_effects", {}):
		reads[related] = opened
	GameState.market_context["desk_article_reads"] = reads


## Closing a desk visit remembers one decision. A monthly price publication
## consumes it once, even when the player sees that publication much later.
static func remember_decision(asset: String, orders: Array, evidence: Dictionary) -> void:
	if asset.is_empty():
		return
	var context: Dictionary = GameState.market_context
	var old: Dictionary = context.get("desk_decision", {})
	if orders.is_empty() and int(old.get("turn", -1)) == GameState.turn:
		return
	var quote := float(GameState.market_prices.get(asset, 0))
	if quote <= 0:
		return
	var action: String = "hold" if GameState.portfolio.has(asset) else "cash"
	var fees := 0
	var realized := 0
	var estimated := false
	for fill_row in orders:
		if fill_row.asset_id != asset:
			continue
		action = str(fill_row.side)
		if action == "sell":
			fees += sale_fee(fill_row)
			realized += roundi(fill_row.profit)
			estimated = estimated or bool(fill_row.get("cost_estimated", true))
		else:
			fees += roundi(fill_row.fee)
	var reads: Dictionary = context.get("desk_article_reads", {})
	var read: Dictionary = reads.get(asset, evidence)
	context["desk_decision"] = {"turn": GameState.turn, "asset": asset, "entry": quote,
		"action": action, "fees": fees, "realized": realized, "estimated": estimated,
		"article_opened": reads.has(asset), "evidence": read.duplicate(true),
		"cash_at_decision": roundi(GameState.money), "housing_at_decision": GameState.get_housing_expense()}


static func settle_price_review() -> void:
	var context: Dictionary = GameState.market_context
	context.erase("desk_article_reads")
	var decision: Dictionary = context.get("desk_decision", {})
	if decision.is_empty() or int(decision.turn) >= GameState.turn:
		return
	var asset := str(decision.asset)
	var price := float(GameState.market_prices.get(asset, 0))
	if price <= 0:
		return
	var position: Dictionary = GameState.portfolio.get(asset, {})
	var quantity := float(position.get("quantity", 0))
	var cost := PORTFOLIO_MATH.position_cost(position)
	var review: Dictionary = decision.duplicate(true)
	if decision.get("evidence", {}).get("kind") == "issue":
		var release: Dictionary = context.get("desk_issue", {}).get("companies", {}).get(asset, {})
		if release.has("actual") and release.consensus == decision.evidence.get("estimate"):
			review.results = {"consensus":release.consensus, "actual":release.actual}
	review["updated"] = GameState.turn
	review["cash_at_update"] = roundi(GameState.money)
	review["price"] = price
	review["value"] = roundi(PORTFOLIO_MATH.position_equity(position, price))
	review["cost"] = cost
	review["holding"] = quantity > 0
	review["estimated"] = bool(review.estimated) or (quantity > 0 and position.get("cost_estimated", not position.has("cost_won")))
	context["desk_review"] = review
	context.erase("desk_decision")


## Show the largest current holding by market value. Cash is not a holding.
static func regular_opening() -> String:
	var total := 0.0
	var largest := 0.0
	var asset := ""
	var ids := GameState.portfolio.keys()
	ids.sort()
	for id: String in ids:
		var quantity := float(GameState.portfolio[id].get("quantity", 0))
		if quantity <= 0:
			continue
		var quote := float(GameState.market_prices.get(id, 0))
		if quote <= 0:
			return str(COPY.data["habit.wait"][LocaleManager.language])
		var value := PORTFOLIO_MATH.position_equity(GameState.portfolio[id], quote)
		total += value
		if value > largest:
			asset = id
			largest = value
	if asset.is_empty():
		return str(COPY.data["habit.cash"][LocaleManager.language])
	var held: Dictionary = GameState.portfolio[asset]
	var cost := PORTFOLIO_MATH.position_cost(held)
	return str(COPY.data["habit.holding"][LocaleManager.language]).format({
		"asset": DataRegistry.get_asset(asset).get("name", asset),
		"weight": roundi(100.0 * largest / total),
		"profit": LocaleManager.format_whole_won(roundi(largest) - cost, true)})


const BANK_STEP := 1_000_000
const SELECTORS := ["last_board_gain", "last_board_loss", "last_board_concentrated"]

static func fill(asset_id: String, side: String, result: Dictionary) -> Dictionary:
	var order := {
		"asset_id": asset_id, "side": side, "price": result["price"],
		"quantity": result["quantity"],
	}
	if side == "buy":
		order["cash"] = -result["cash_committed"]
		order["fee"] = result["fee"]
	else:
		order["cash"] = result["proceeds"]
		order["fee"] = float(result["gross"]) * 0.005
		order["profit"] = result["profit"]
		if result.has("cost_won"):
			order["cost_won"] = result.cost_won
			order["cost_estimated"] = result.cost_estimated
	for key in ["principal", "mortgage_repaid", "mortgage_borrowed", "margin_borrowed"]:
		if result.get(key, 0) > 0:
			order[key] = int(result[key])
	return order


## Both legs are in whole won; a sale credits an already rounded net amount.
static func add_cash_legs(totals: Dictionary, book: Dictionary) -> void:
	for order in book.get("orders", []):
		var cash := roundi(order.cash)
		var buying: bool = order.side == "buy"
		var fee := roundi(order.fee) if buying else sale_fee(order)
		# The mortgage arrives as cash. Share credit goes directly to the
		# broker so the buy receipt only debits the investor's own cash.
		var credit := int(order.get("margin_borrowed", 0))
		var borrowed := int(order.get("mortgage_borrowed", 0)) + credit
		cash -= credit
		var repaid := int(order.get("mortgage_repaid", 0))
		var principal := int(order.get("principal", 0))
		if borrowed > 0:
			totals["borrowed"] = int(totals.get("borrowed", 0)) + borrowed
		if principal > 0:
			var recovered := mini(principal, roundi(order.quantity * order.price) - fee)
			cash += recovered
			repaid += recovered
		if repaid > 0:
			totals["repaid"] = int(totals.get("repaid", 0)) - repaid
		var leg := "purchase" if buying else "sale"
		totals[leg] = int(totals.get(leg, 0)) + cash + fee
		totals["fees"] = int(totals.get("fees", 0)) - fee
	var bank: Dictionary = book.get("bank", {})
	if not bank.is_empty():
		totals["borrowed"] = int(totals.get("borrowed", 0)) + int(bank.borrowed_won)
		totals["repaid"] = int(totals.get("repaid", 0)) - int(bank.repaid_won)


static func closing(orders: Array, portfolio: Dictionary, prices: Dictionary) -> Dictionary:
	var holdings := {}
	for asset in portfolio:
		var quantity := float(portfolio[asset].get("quantity", 0))
		var price := float(prices.get(asset, 0))
		if quantity > 0 and price <= 0:
			# Keep the fills. An unpriced position prevents a concentration claim.
			holdings.clear()
			break
		if quantity > 0:
			var value := PORTFOLIO_MATH.position_equity(portfolio[asset], price)
			if value > 0:
				holdings[asset] = value
	return {"orders": orders.duplicate(true), "holdings": holdings}


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)


static func valid(book: Variant, rounds: int) -> bool:
	if not book is Dictionary or not book.get("orders") is Array or not book.get("holdings") is Dictionary:
		return false
	if book.has("bank"):
		var bank: Variant = book["bank"]
		if not bank is Dictionary or bank.size() != 2:
			return false
		for key in ["borrowed_won", "repaid_won"]:
			var won: Variant = bank.get(key)
			if not _number(won) or won < 0 or fmod(float(won), BANK_STEP) != 0:
				return false
		if bank.borrowed_won == 0 and bank.repaid_won == 0:
			return false
	if book["orders"].size() != rounds:
		return false
	for row in book["orders"]:
		if not row is Dictionary or not row.get("asset_id") is String or row["asset_id"].is_empty() \
				or row.get("side") not in ["buy", "sell"]:
			return false
		for key in ["price", "quantity", "cash", "fee"]:
			if not _number(row.get(key)):
				return false
		if row["price"] <= 0 or row["quantity"] <= 0 or row["fee"] < 0:
			return false
		var gross := float(row["quantity"]) * float(row["price"])
		for key in ["principal", "mortgage_repaid", "mortgage_borrowed"]:
			if not row.has(key):
				continue
			if not _number(row[key]) or row[key] <= 0 or floorf(row[key]) != float(row[key]):
				return false
			if key != "principal" and row.asset_id != "gangnam_share":
				return false
			if (key == "mortgage_borrowed") != (row.side == "buy"):
				return false
		if row.has("margin_borrowed"):
			var margin: Variant = row.margin_borrowed
			if row.side != "buy" or row.has("mortgage_borrowed") or row.asset_id not in CREDIT_STOCKS \
					or not _number(margin) or margin <= 0 or floorf(margin) != margin or margin != -row.cash \
					or not is_equal_approx(row.fee, margin * CREDIT_FEE):
				return false
			gross -= float(margin)
		if row["side"] == "sell":
			if row.has("cost_won") and (not _number(row.cost_won) or row.cost_won < 0 \
					or floorf(row.cost_won) != float(row.cost_won) or not row.get("cost_estimated") is bool \
					or row.cash - row.cost_won != row.get("profit")):
				return false
			var principal := float(row.get("principal", 0))
			var raw := gross - float(row["fee"])
			var received := maxf(0.0, round_sale(raw) - principal)
			if row.cash < 0 or (row.cash == 0 and principal <= 0) or not _number(row.get("profit")) or row.profit > row.cash:
				return false
			# Older saves rounded the uncorrected float, sometimes one won lower.
			if received != float(row.cash) and (principal > 0 or roundf(raw) != float(row.cash)):
				return false
		elif row["cash"] >= 0 or row.has("profit") or not is_equal_approx(gross + float(row["fee"]), -float(row["cash"])):
			return false
	for asset in book["holdings"]:
		var value: Variant = book["holdings"][asset]
		if not asset is String or asset.is_empty() or not _number(value) or value <= 0:
			return false
	return true


## A v4 disk load reads JSON numbers as floats and drops typed-array metadata.
## Retries must compare the same persisted values as the original live fills.
static func same_persisted_book(saved: Dictionary, submitted: Dictionary) -> bool:
	if saved == submitted:
		return true
	var left: Variant = JSON.parse_string(JSON.stringify(saved, "", true, true))
	var right: Variant = JSON.parse_string(JSON.stringify(submitted, "", true, true))
	return left == right


static func previous_selector(receipts: Dictionary, before_week: int) -> String:
	var latest := 0
	var session: Dictionary = {}
	for item in receipts.values():
		if not item is Dictionary:
			continue
		var week := int(item.get("turn", 0))
		if item.get("activity_id") == "trading_floor" and week > latest and week < before_week:
			latest = week
			session = item
	var book: Variant = session.get("trade_book")
	if session.get("status") != "closed" or int(session.get("rounds", 0)) <= 0 or not valid(book, int(session.get("rounds", 0))):
		return ""
	var profit := 0.0
	for order in book["orders"]:
		profit += float(order.get("profit", 0))
	var won := roundi(profit)
	if won != 0:
		return "last_board_gain" if won > 0 else "last_board_loss"
	var total := 0.0
	var largest := 0.0
	for value in book["holdings"].values():
		total += float(value)
		largest = maxf(largest, float(value))
	return "last_board_concentrated" if total > 0 and largest / total >= 0.7 else ""
