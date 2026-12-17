extends RefCounted
## Each lobby owns exactly one wallet. Trial chips never enter GameState, even
## transiently (signals, saves, ending checks and Steam may run mid-hand).
const Risk := preload("res://systems/CasinoRisk.gd")
const Sheet := preload("res://scenes/ui/CasinoSheet.gd")
const Book := preload("res://systems/CasinoPractice.gd")
const Invitation := preload("res://systems/CasinoInvitation.gd")
const FLOOR := "jeongseon_floor"
const HOSTS := {"blackjack":"seo", "baccarat":"seo", "roulette":"jang", "daisai":"jang", "slot":"yun", "bigwheel":"yun"}
var invitation := ""
var stamped := false
var book: Book
var practice: bool:
	get:
		return book != null
var chips := 0
var money: float:
	get:
		return float(chips) if practice else float(GameState.money)
var row := {}
var played := false
var pending := false
var _approved := false
var _over := false
var _bills := false
var _credit := false
var _risk := 0
var _in_play := 0
var _opening := 0
var _assets_before := 0.0


func caption() -> String:
	return Sheet.line("chip_name") if practice else ""


func amount(value: float, signed := false) -> String:
	return Book.points(value, signed) if practice else Sheet.Readout.won(value, signed)


func label(value: float) -> String:
	return Book.points(value) if practice else GameState.format_money(value)


func compact(value: int) -> String:
	if not practice:
		return GameState.format_money_compact(value)
	if value % 10000 == 0 and LocaleManager.language != "en":
		return str(value / 10000) + Sheet.line("ten_thousand")
	return str(value / 1000) + "K P" if value % 1000 == 0 else Book.points(value)


func stakes(options: Array) -> Array:
	return options.filter(func(v): return v <= Book.OPENING_LIMIT) if practice else options


func begin(trial: bool) -> void:
	if trial:
		book = Book.new()
		chips = book.current.balance
		return
	Book.unlock()
	var saved: Dictionary = GameState.flags.get(Risk.KEY, {})
	if saved.get("week") == GameState.turn:
		row = saved.duplicate(true)


func set_limit(limit: int) -> void:
	row = Risk.fresh(GameState.turn, int(money), limit, roundi(GameState.get_total_asset_value()))


# The cost here is incremental for a split/double. money already excludes the
# original stake. Only unpaid commission must be reserved a second way.
func authorize(host: Control, cost: int, retry: Callable, fees := 0) -> bool:
	if practice:
		# Blackjack decisions after the deal (split / double) keep their normal cost.
		if _in_play == 0 and cost > Book.OPENING_LIMIT:
			return false
		if not book.store(_in_play + cost):
			Sheet.wager_notice(host, -1)
			return false
		_in_play += cost
		return true
	if row.is_empty():
		return Sheet.accept_wager(host)
	if pending:
		return false
	var after := int(money) - fees - cost
	var over := _in_play + cost - int(row.net) > int(row.limit)
	var bills := after < roundi(GameState.get_monthly_required_cash())
	var credit := Risk.credit_at_risk(after)
	var recovery := not played and Risk.recovering(GameState.flags)
	if not _approved and (over or bills or credit or recovery):
		pending = true
		var sheet := Sheet.new()
		sheet.warning(host, self, cost + _in_play, after, over, bills, credit, recovery, func():
			pending = false
			_approved = true
			retry.call()
			_approved = false)
		return false
	if not Sheet.accept_wager(host):
		return false
	if _in_play == 0:
		_opening = cost
		# In baccarat, money still includes fees from earlier hands.
		_assets_before = GameState.get_total_asset_value() - fees
	_in_play += cost
	_over = _over or over
	_bills = _bills or bills
	_credit = _credit or credit
	return true


func add_money(value: float) -> void:
	if practice:
		chips += roundi(value)
	else:
		GameState.add_money(value)


func add_log(message: String, kind: String) -> void:
	if not practice:
		GameState.add_log(message, kind)


func record_minigame_play(id: String, completed_rounds := 1) -> void:
	if not practice:
		MetaProgression.record_minigame_play(id, completed_rounds)


func settle(id: String, stake: int, net: float) -> void:
	if practice:
		book.record(id, roundi(net))
	else:
		if not row.is_empty():
			if _opening > 0:
				Risk.remember_peak(_assets_before + net)
			var delta := Risk.settle(row, _opening if _opening > 0 else stake, roundi(net), not played, _bills, _credit, _over)
			_risk += delta
			if delta > 0:
				GameState.modify_hidden_stat("addiction_tendency", delta)
			GameState.flags[Risk.KEY] = row.duplicate(true)
			Risk.played(GameState.flags, GameState.turn)
			_remember(id, stake, roundi(net))
		if invitation == id and not stamped and id in Invitation.TABLES:
			stamped = true
			Invitation.stamp(id, roundi(net))
		GameState.stats_changed.emit()
	played = true
	_in_play = 0
	_opening = 0
	_over = false
	_bills = false
	_credit = false


# One small receipt per game. A push breaks a streak and changing tables
# cannot carry a string of wins into the next game.
func _remember(id: String, stake: int, net: int) -> void:
	if not HOSTS.has(id) or not Invitation.Flow.is_full_run():
		return
	var floor_book: Dictionary = GameState.flags.get(FLOOR, {})
	var receipt: Dictionary = floor_book.get(id, {})
	var same: bool = int(receipt.get("week", -1)) == GameState.turn
	var previous := int(receipt.get("run", 0)) if same and floor_book.get("last") == id else 0
	var run := previous + signi(net) if signi(previous) == signi(net) else signi(net)
	receipt.run = run
	receipt.net = net
	receipt.week = GameState.turn
	receipt.visits = int(receipt.get("visits", 0)) + int(not same)
	receipt.big = stake > 0 and net >= 8 * stake
	floor_book[id] = receipt
	floor_book.last = id
	if absi(net) > absi(int(floor_book.get("swing", 0))):
		floor_book.swing = net
	if net <= -1000000 and row.net < 0:
		var partner := preload("res://systems/StoryVisits.gd").partner()
		if not partner.is_empty() and int(floor_book.get("call_week", -1)) != GameState.turn:
			floor_book.call_week = GameState.turn
			var thought := Sheet.line("floor_da" if partner == "daeun" else "floor_ji")
			add_log(thought, "money")
			floor_book.thought = partner
	GameState.flags[FLOOR] = floor_book


func finish() -> void:
	if practice or not played or row.is_empty():
		return
	if _risk > 0:
		GameState.modify_hidden_stat("gambling_tendency", mini(5, _risk))
	var key := "broken" if row.over > 0 else "kept"
	add_log(Sheet.line(key) + "  ·  " + Sheet.line("net") + "  " + Sheet.Readout.won(row.net, true), "money")
