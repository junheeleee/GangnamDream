extends RefCounted
## Only finished attempts. A new run never carries a streak, only its best.
const K := preload("res://systems/EveningKeepsakes.gd")
const M := K.WALKS
const P := K.P
const STORE := P.STORE
const SHIFTS := ["cover","store","delivery","duty"]
const TRAINING := ["resume","interview"]
const TABLES := P.TABLES
const VISITS := ["trading","race","holdem","baccarat","blackjack","slot","roulette","bigwheel","daisai"]
const METRICS := P.METRICS


static func book() -> Dictionary:
	var data: Variant = K.state().get(STORE)
	return data if data is Dictionary else {}


static func best(id: String) -> int:
	return P.positive(book().get(id))


static func merge(peaks: Dictionary) -> bool:
	var next := K.state().duplicate(true)
	var list := book().duplicate()
	var improved := false
	for id in peaks:
		if id not in SHIFTS and id not in VISITS and id not in TRAINING and id not in ["distance","crew"]: continue
		var result := P.positive(peaks[id])
		if result > best(id) or (id in TRAINING and peaks[id] == 0 and not list.has(id)):
			list[id] = result
			improved = true
	if not improved: return true
	next[STORE] = list
	return K._store(next)


static func training(id: String, score: int, maximum: int) -> bool:
	if id not in TRAINING or maximum <= 0 or score < 0 or score > maximum: return false
	return merge({id:roundi(score*10000.0/maximum)})


static func visit(peaks: Dictionary, key: String, report: Dictionary) -> void:
	if P.positive(report.get("rounds")) == 0: return
	if key == "casino":
		for id in TABLES:
			var win: int = P.positive(report.get("table_peaks",{}).get(id))
			peaks[id] = maxi(win,peaks.get(id,0))
	elif key == "trading":
		for order in report.get("trade_book",{}).get("orders",[]):
			if order.get("side") == "sell" and order.get("cost_estimated",true) == false:
				peaks[key] = maxi(P.positive(order.get("profit")),peaks.get(key,0))
	elif key in ["race","holdem"]:
		peaks[key] = maxi(P.positive(report.get("net")),peaks.get(key,0))


static func shifts(week: int) -> Dictionary:
	var flags: Dictionary = GameState.flags
	var streak := {}
	var peaks := {}
	for w in range(1,mini(week,240)+1):
		var rows := []
		for key in ["warehouse_basics","field_shifts"]:
			var row: Variant = flags.get(key,{}).get(str(w))
			if row is Dictionary: rows.append(row)
		rows.append_array(flags.get("dispatch_cover",{}).get(str(w),[]))
		for row in rows:
			if not row is Dictionary or P.positive(row.get("sorted")) == 0: continue
			var crew: Variant = row.get("crew")
			if crew is Dictionary:
				peaks["crew"] = maxi(peaks.get("crew",0),P.positive(crew.get("cash")))
			var job: String = preload("res://systems/LivingBudget.gd").trade(row.get("kind","cover"))
			streak[job] = (streak.get(job,0)+1) if row.get("returns") == 0 else 0
			peaks[job] = maxi(peaks.get(job,0),streak[job])
	return peaks


static func personal(index: int, tier: int) -> Dictionary:
	if not valid_stage(index,tier): return {}
	var raw: Variant = book().get(METRICS[index]+str(tier))
	return P.validated(index,tier,raw)


static func valid_stage(index: int,tier: int) -> bool:
	return index >= 0 and index < METRICS.size() and tier >= 0 and tier <= 2


static func beats(index: int, tier: int, attempt: Dictionary) -> bool:
	if not valid_stage(index,tier) or P.validated(index,tier,attempt).is_empty(): return false
	var prior := personal(index,tier)
	if prior.is_empty(): return true
	if attempt.value == prior.value: return index != 0 and attempt.ms < prior.ms
	return attempt.value < prior.value if index == 3 else attempt.value > prior.value


static func label(index: int, attempt: Dictionary) -> String:
	if attempt.is_empty(): return "—"
	var value := "%.2f%%" % (attempt.value/100.0) if index == 1 else str(attempt.value)
	if index != 0: value += "    ·    %.3f s" % (attempt.ms/1000.0)
	return value
