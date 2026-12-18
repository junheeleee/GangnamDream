extends RefCounted
## The current story opens without a selectable run theme. Read committed
## play here, never add route points, wages, relationships or gambling plays.
const FLOW := preload("res://systems/FullStoryFlow.gd")
const VISITS := preload("res://systems/StoryVisits.gd")
const SETTLEMENT := preload("res://systems/GambleSettlement.gd")
const TRADES := "title_intraday_months"


# Called on the same closing order book as the monthly ledger. A second
# visit, a reverse order, or trading two different securities is insufficient.
static func record_trades(week: int, orders: Array) -> void:
	if not FLOW.is_full_run() or week < 1 or week > GameState.RUN_TURN_LIMIT: return
	var bought := {}
	for order in orders:
		var id := str(order.get("asset_id",""))
		if id.is_empty() or id=="gangnam_share" or order.get("quantity",0)<=0: continue
		if order.side=="buy":
			bought[id]=true
		elif order.side=="sell" and bought.has(id):
			var months: Dictionary = GameState.flags.get(TRADES,{})
			months[_month(week)]=true
			GameState.flags[TRADES]=months
			return


# Free time at settlement can still be open after the calendar advances.
static func _month(week: int) -> String:
	# A March receipt at W12 can host activities on W12 or W13.
	var closing_week := week-1 if week>1 and week%4==1 else week
	return str((closing_week-1)/4+1)


# Promotion resets the promotion clock. Count uninterrupted weeks at the
# same employer from the actual work receipts, including previous employers.
static func tenure(flags: Dictionary, through: int) -> int:
	var rows: Dictionary = flags.get(FLOW.STATE_KEY,{}).get("routine_receipts",{})
	var job := ""
	var weeks := 0
	var longest := 0
	for week in range(1,through+1):
		var row: Dictionary = rows.get(str(week),{})
		var id := str(row.get("job_id","")) if row.get("status")=="applied" else ""
		if id.is_empty() or id!=job: weeks=0
		if not id.is_empty(): weeks+=1
		longest=maxi(longest,weeks)
		job=id
	return longest/4


static func _friends() -> int:
	var people := {}
	for id in GameState.contact_counts:
		if int(GameState.contact_counts[id])>0: people[id]=true
	for id in GameState.cast:
		var person: Dictionary = GameState.cast[id]
		if person.get("met",false) and int(person.get("affinity",0))>=60:
			people[id]=true
	return people.size()


# These conditions supplement the original IDs for the full-story path.
# A month with both purchases and sales still counts once.
static func earned(through: int, ending: String) -> Dictionary:
	if not FLOW.is_full_run(): return {}
	var flags := GameState.flags
	var job_months := tenure(flags, through)
	var traded := {}
	var ledger: Dictionary = flags.get("free_trade_cash_legs",{})
	for key in ledger:
		var row: Dictionary = ledger[key]
		var w := int(key)
		if w>0 and (row.get("purchase",0)<0 or row.get("sale",0)>0):
			traded[_month(w)]=true
	var evenings := 0
	for walks in flags.get("seoul_walks",{}).values():
		if walks is Dictionary and walks.values().has(true): evenings+=1
	var friends := _friends()
	var office := maxi(job_months, GameState.route_orthodox)
	var independent := maxi(traded.size(), GameState.route_unorthodox)
	var arrival := through==GameState.RUN_TURN_LIMIT and ending in ["gangnam_dream","gangnam_dream_white"]
	var clean: bool = arrival and GameState.get_total_asset_value()>=GameState.GANGNAM_TARGET \
		and SETTLEMENT.sessions(flags,SETTLEMENT.GAMBLE_ACTIVITIES)==0 \
		and int(flags.get("free_casino_rounds",0))==0
	return {
		"gangnam_resident":arrival,
		"one_year_worker":job_months>=12,
		"three_year_worker":job_months>=36,
		"steady_youth":office>=10,
		"elite_course":office>=20,
		"outsider_title":independent>=10,
		"dangerous_dreamer":independent>=20,
		"my_own_way":office>=10 and independent>=10,
		"free_spirit":evenings>=10,
		"social_king_title":friends>=5,
		"seoul_love":VISITS.partner()!="",
		"clean_run_title":clean,
		"network_run_title":arrival and friends>=5,
		"scalping_master_title":flags.get(TRADES,{}).values().count(true)>=15,
	}
