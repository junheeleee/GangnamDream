extends RefCounted
## Versioned replay of settled sessions. The monthly auction sets the endpoint.
## Store its inputs once, materialize ticks only when a player studies a symbol.
## Reconstructing old candles never advances the campaign or the next edition.
const RUN_SEED := "market_seed_v1"
const KEY := "tape_v1"
const DAYS := 20
const TICKS := 6
const WINDOWS := [5, 20, 60]
const STYLES := {
	"samsung":"earnings", "nvidia":"earnings", "hyundai":"value", "kakao":"theme",
	"ai_chip":"squeeze", "reits":"income", "meme_coin":"squeeze",
	"bitcoin":"crypto", "ethereum":"crypto", "kospi_3x":"leverage", "nasdaq_3x":"leverage",
	"kospi_etf":"index", "sp500":"index", "nasdaq":"index",
}


# The issue number advances once per close. Other systems, player orders and
# opening the chart must not consume the next edition's random draws.
static func stream(domain: String) -> RandomNumberGenerator:
	var context: Dictionary = GameState.market_context
	var number := int(context.get("desk_issue", {}).get("number", 0))
	if not context.has(RUN_SEED):
		# A pre-seed save must migrate identically every time it is opened.
		context[RUN_SEED] = hash([number, int(context.get("fear_greed", 50)),
			roundi(float(GameState.market_prices.get("kospi_etf", 0)) * 100),
			roundi(float(GameState.market_prices.get("samsung", 0)) * 100)])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(context[RUN_SEED]), number, domain])
	return rng


static func record(asset: Dictionary, opening: float, closing: float, news: float, pressure: float, limit: int) -> void:
	var id := str(asset.id)
	# Private shares and direct property have valuations, not exchange trades.
	if not STYLES.has(id):
		return
	var context: Dictionary = GameState.market_context
	var issue: Dictionary = context.get("desk_issue", {})
	var company: Dictionary = issue.get("companies", {}).get(id, {})
	var surprise := int(company.get("actual", 0)) - int(company.get("consensus", 0))
	var forecast := int(company.get("pulse", 0))
	if int(company.get("until", 0)) == 1:
		forecast += clampi(int(company.get("estimate", 0)), -10, 10)
	var history: Array = GameState.price_history.get(id, [])
	if not context.get(KEY) is Dictionary:
		context[KEY] = {}
	var book: Dictionary = context[KEY]
	if not book.get(id) is Array:
		book[id] = []
	var rows: Array = book[id]
	if history.is_empty() or rows.size() > history.size():
		rows.clear()
	# A reproducible seed plus the known publication and auction terms. Keep
	# exact closing prices in price_history only, including after JSON reload.
	var ticket: int = hash([id, int(issue.get("number", 0)), roundi(opening * 100), roundi(closing * 100)])
	rows.append([opening, ticket, roundi(float(asset.volatility) * 1000), roundi(news * 10000), surprise, forecast, roundi(pressure * 10000)])
	if rows.size() > limit:
		rows.pop_front()


static func _rows(id: String) -> Array:
	var book: Variant = GameState.market_context.get(KEY)
	if not book is Dictionary or not STYLES.has(id):
		return []
	var rows: Variant = book.get(id)
	var history: Array = GameState.price_history.get(id, [])
	if not rows is Array or rows.is_empty() or rows.size() > history.size():
		return []
	return rows


static func available(id: String) -> bool:
	return not _rows(id).is_empty()


static func days(id: String) -> Array:
	var rows := _rows(id)
	var history: Array = GameState.price_history.get(id, [])
	var result := []
	var rng := RandomNumberGenerator.new()
	for i in rows.size():
		var spec: Variant = rows[i]
		if not spec is Array or spec.size() != 7:
			return []
		for number in spec:
			if not (number is int or number is float) or not is_finite(number):
				return []
		var index := history.size() - rows.size() + i
		if spec[0] <= 0 or spec[2] <= 0 or history[index] <= 0:
			return []
		rng.seed = int(spec[1])
		_month(result, rng, STYLES[id], spec, float(history[index]))
	return result


static func _month(out: Array, rng: RandomNumberGenerator, style: String, spec: Array, close: float) -> void:
	var first := float(spec[0])
	var vol := float(spec[2]) / 1000.0
	var news := clampf(float(spec[3]) / 10000.0, -vol, vol)
	var surprise := clampf(float(spec[4]) * 0.003, -vol, vol)
	var preview := clampf(float(spec[5]) * 0.003, -vol, vol)
	# Persistent demand is more visible near the close. Concentrate part of
	# the already booked drift in late sessions, with noisy participation.
	var flow := clampf(float(spec[6]) / 10000.0, -vol, vol) * rng.randf_range(0.15, 0.95)
	var move := log(close / first)
	var event_day := rng.randi_range(4, 14)
	var speculative := style in ["theme", "squeeze"]
	var runup := 0.0
	if speculative and rng.randf() < (0.52 if style == "squeeze" else 0.28):
		runup = vol * rng.randf_range(0.22, 0.55)
	var selloff := move < -maxf(0.08, vol * 0.85)
	var shocks := PackedFloat64Array()
	var total := 0.0
	# Condition random intraday returns on this month's realized move. A filing
	# gaps, speculative buying can unwind, and a crash clusters around one day.
	for day in DAYS:
		var impact := 0.0
		if day == 1:
			impact += news * 0.6
		if day == event_day:
			impact += surprise * (1.15 if style == "earnings" else 0.65) + runup
			if selloff:
				impact += move * 0.55
		if day == event_day + 2:
			impact -= runup * 0.85
		if day >= 16:
			impact += (preview + flow) / 4.0
		if style == "income" and day == 19:
			impact -= 0.002
		for t in TICKS:
			var change := rng.randfn() * vol * 0.055
			if style == "value":
				change -= total * 0.032
			if t == 0:
				change += impact * 0.45
			else:
				change += impact * 0.55 / (TICKS - 1)
			total += change
			shocks.append(change)
	var drift := (move - total) / shocks.size()
	var price := first
	var base_volume := rng.randi_range(85000, 170000)
	for day in DAYS:
		var trades := 0
		var bar := {"o":0.0, "h":0.0, "l":INF}
		for t in TICKS:
			var index := day * TICKS + t
			var step := shocks[index] + drift
			price = close if index == shocks.size() - 1 else maxf(10.0, price * exp(step))
			if t == 0:
				bar.o = price
			bar.h = maxf(bar.h, price)
			bar.l = minf(bar.l, price)
			trades += roundi(base_volume * rng.randf_range(0.5, 1.5) * (0.5 + absf(step) / vol * 11))
		bar.c = price
		var activity := rng.randf_range(0.72, 1.28)
		if day >= 16:
			activity *= 1.0 + absf(flow + preview) / vol
		bar.v = roundi(trades * activity)
		out.append(bar)


## Always aggregate the original sessions, never resample on a tab change.
static func bars(sessions: Array, stride: int) -> Array:
	var result := []
	if stride not in [1, 5, DAYS]:
		return result
	var sums := [0.0, 0.0, 0.0]
	var volume := 0
	var side := 0
	for start in range(0, sessions.size() - stride + 1, stride):
		var b: Dictionary = sessions[start].duplicate()
		for k in range(start + 1, start + stride):
			var next: Dictionary = sessions[k]
			b.h = maxf(b.h, next.h)
			b.l = minf(b.l, next.l)
			b.c = next.c
			b.v += next.v
		var i := result.size()
		b.ma = []
		for j in WINDOWS.size():
			var length: int = WINDOWS[j]
			sums[j] += b.c
			if i >= length:
				sums[j] -= result[i - length].c
			b.ma.append(sums[j] / length if i + 1 >= length else 0.0)
		b.cross = 0
		if i >= 19:
			var sign_now := signf(b.ma[0] - b.ma[1])
			if not is_equal_approx(b.ma[0], b.ma[1]):
				if side != 0 and side != int(sign_now):
					b.cross = int(sign_now)
				side = int(sign_now)
		b.relative_volume = 0.0
		b.failed_break = false
		b.panic = false
		if i >= 20:
			b.relative_volume = float(b.v) * 20 / volume
			var resistance := 0.0
			var spread := 0.0
			for k in range(i - 20, i):
				resistance = maxf(resistance, result[k].h)
				spread += result[k].h - result[k].l
			b.failed_break = b.h > resistance and b.c < resistance
			b.panic = b.relative_volume >= 1.6 and result[i - 1].c - b.c > spread * 0.08
			volume -= result[i - 20].v
		volume += b.v
		result.append(b)
	return result
