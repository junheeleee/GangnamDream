extends Node
## ORDER-840 G4 regression (full run):
## - The year-3 elevator scene and the three year-5 settlement scenes exist in
##   five languages with the same choices, and every choice writes a flag the
##   settlement reads.
## - The beat ledger offers them by the lifetime gambling net from activity
##   receipts: ahead -> the envelope, behind -> settling up, still playing ->
##   the last table; stopping ahead closes the last table.
## - The high-stakes tier needs the year-3 acceptance; declining closes it.
## - A gambling run's ruin ending shows its gambling title/text/subtitle in all
##   five languages; an investing run keeps the crypto text; the id stays.
## - The aftermath page reads the year-5 choices and the hold'em regulars.

const FLOW := preload("res://systems/FullStoryFlow.gd")
const SET := preload("res://systems/GambleSettlement.gd")
const BEATS := preload("res://systems/GambleBranchBeats.gd")
const LADDER := preload("res://systems/GambleStakeLadder.gd")
const REG := preload("res://systems/HoldemRegulars.gd")
const SCENES := ["gamble_high_room_invite", "gamble_y5_stop_ahead", "gamble_y5_last_table", "gamble_y5_empty_hands"]
const LANGS := ["en", "ja", "zh-CN", "zh-TW"]

var _failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_scenes()
	_check_beats()
	_check_ladder()
	_check_ending()
	_check_aftermath()
	_check_pace()
	_check_free_visits()
	_check_race_only()
	_check_promises()
	_check_invitation()
	GameState.flags.erase(FLOW.STATE_KEY)
	if not _failures.is_empty():
		for failure in _failures:
			push_error("GAMBLE_SETTLEMENT_CHECK_FAIL " + failure)
		get_tree().quit(1)
		return
	print("GAMBLE_SETTLEMENT_CHECK_OK scenes=%d langs=5 beats=1 ladder=1 ending=1 aftermath=1 pace=1 invitations=1 promises=1" % SCENES.size())
	get_tree().quit(0)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _overlay(lang: String, event_id: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(
		"res://content/events_%s/gambling_narrative.json" % lang))
	for raw in (parsed if parsed is Array else []):
		if (raw as Dictionary).get("id", "") == event_id:
			return raw
	return {}


func _check_scenes() -> void:
	var readers := [SET.STOPPED_AHEAD_FLAG, SET.KEPT_GOING_FLAG, SET.LAST_TABLE_SAT_FLAG, SET.LAST_TABLE_LEFT_FLAG,
		SET.LEDGER_FACED_FLAG, SET.LEDGER_BURIED_FLAG, SET.HIGH_ROOM_ACCEPTED_FLAG, SET.HIGH_ROOM_DECLINED_FLAG]
	for event_id in SCENES:
		var ev: Dictionary = DataRegistry.find_event(event_id)
		_expect(not ev.is_empty(), "%s is missing" % event_id)
		var choices: Array = ev.get("choices", [])
		_expect(choices.size() == 2, "%s does not have two choices" % event_id)
		for raw in choices:
			var flags: Array = (raw as Dictionary).get("flags", [])
			var opens_table: bool = event_id == SET.LAST_TABLE and raw == choices[0]
			if opens_table:
				_expect(flags.has("open_casino_after_story") and FLOW.ACTIVITY_SOURCES.jeongseon_casino.has([SET.LAST_TABLE, 0]), "the door must open the actual casino")
			_expect(flags.size() == (2 if opens_table else 1) and readers.has(str(flags[0])), "%s writes an unread flag %s" % [event_id, str(flags)])
		for lang in LANGS:
			var o := _overlay(lang, event_id)
			_expect(not o.is_empty() and str(o.get("title", "")) != "" and str(o.get("description", "")) != ""
				and str(o.get("description", "")).contains("{name}") == str(ev.get("description", "")).contains("{name}"),
				"%s has no %s text" % [event_id, lang])
			_expect((o.get("choices", []) as Array).size() == choices.size(), "%s %s choices differ" % [event_id, lang])


func _receipts(nets: Array, activity: String = "holdem") -> Dictionary:
	var receipts := {}
	for i in range(nets.size()):
		receipts[str(100 + i)] = {"turn": 100 + i, "activity_id": activity, "status": "closed", "rounds": 3, "net": nets[i]}
	return {FLOW.STATE_KEY: {"profile": FLOW.PROFILE_FULL, "activity_receipts": receipts}}


func _y5_ledger() -> Dictionary:
	var out := {"min_gap_weeks": 3, "beats": []}
	for raw in BEATS.ledger().get("beats", []):
		if SCENES.has(str((raw as Dictionary).get("event_id", ""))):
			(out["beats"] as Array).append(raw)
	return out


func _check_beats() -> void:
	_expect(SET.gamble_net(_receipts([300000, -100000])) == 200000, "the gambling net does not sum closed sessions")
	var mixed := _receipts([500000])
	(mixed[FLOW.STATE_KEY]["activity_receipts"] as Dictionary)["200"] = {"activity_id": "trading_floor", "status": "closed", "net": 9000000}
	(mixed[FLOW.STATE_KEY]["activity_receipts"] as Dictionary)["201"] = {"activity_id": "racetrack", "status": "cancelled", "net": -70000}
	_expect(SET.gamble_net(mixed) == 500000, "the net counts trading or cancelled sessions")
	var data := _y5_ledger()
	_expect((data["beats"] as Array).size() == SCENES.size(), "the ledger does not carry the four scenes")
	var always := func(_id: String) -> bool: return true
	var ahead := _receipts([800000])
	ahead["holdem_visited"] = true
	_expect(BEATS.take_scene(ahead, 195, true, always, data, {"gamble_net": SET.gamble_net(ahead)}) == "gamble_y5_stop_ahead",
		"a run ahead in year 5 does not get the envelope")
	var behind := _receipts([-800000])
	behind["racetrack_visited"] = true
	_expect(BEATS.take_scene(behind, 195, true, always, data, {"gamble_net": SET.gamble_net(behind)}) == "",
		"the losing settlement comes before W200")
	_expect(BEATS.take_scene(behind, 201, true, always, data, {"gamble_net": SET.gamble_net(behind)}) == "gamble_y5_empty_hands",
		"a run behind in year 5 does not settle up")
	var stopped := _receipts([800000])
	stopped["holdem_visited"] = true
	stopped[SET.STOPPED_AHEAD_FLAG] = true
	_expect(BEATS.take_scene(stopped, 210, true, always, data, {"gamble_net": SET.gamble_net(stopped)}) == "",
		"the last table comes after stopping ahead")
	var playing := _receipts([800000])
	playing["holdem_visited"] = true
	playing[SET.KEPT_GOING_FLAG] = true
	_expect(BEATS.take_scene(playing, 210, true, always, data, {"gamble_net": SET.gamble_net(playing)}) == "gamble_y5_last_table",
		"a run that kept going does not reach the last table")
	var declined := {"arc_sangchul_casino_seen": true, "holdem_visited": true, "holdem_quit": true}
	_expect(BEATS.take_scene(declined, 205, true, always, data) == "", "a folded hold’em hand never admits a casino visit")
	var regular := _receipts([0], "jeongseon_casino")
	_expect(SET.casino_rounds(regular) == 3 and BEATS.take_scene(regular, 205, true, always, data) == SET.LAST_TABLE, "settled casino rounds admit the door even on a net-zero night")
	regular["in_recovery_started"] = true
	_expect(not SET.last_table_available(regular), "even a regular may stop gambling")
	var never := _receipts([])
	_expect(BEATS.take_scene(never, 210, true, always, data, {"gamble_net": 0}) == "", "a run that never gambled settles up")
	var invited := {"casino_club_introduced": true}
	_expect(BEATS.take_scene(invited, 98, true, always, data, {"gamble_net": 0}) == "gamble_high_room_invite",
		"the year-3 elevator scene does not come after Sangchul's introduction")


func _check_ladder() -> void:
	var flags := {"casino_club_introduced": true}
	_expect(str(LADDER.tier("holdem", flags, 110, 30_000_000.0).get("id", "")) != "high_stakes",
		"the high-stakes room opens without the elevator")
	flags[SET.HIGH_ROOM_ACCEPTED_FLAG] = true
	_expect(str(LADDER.tier("holdem", flags, 110, 30_000_000.0).get("id", "")) == "high_stakes",
		"accepting the elevator does not open the room")
	var declined := {"casino_club_introduced": true, SET.HIGH_ROOM_DECLINED_FLAG: true}
	_expect(str(LADDER.tier("holdem", declined, 180, 300_000_000.0).get("id", "")) != "private",
		"declining still leads to the private game")


func _check_visits_without_wagers(mg: Node, base: Dictionary) -> void:
	const LIFE := preload("res://systems/CareerLife.gd")
	var flags := _receipts([])
	var turn: int = GameState.turn
	GameState.turn = 174
	GameState.flags = flags
	for flag in ["casino_club_introduced", "casino_arrived", "casino_set_limit", "racetrack_visited", "holdem_visited"]:
		flags[flag] = true
		_expect(not SET.is_gamble_run(flags), "%s alone counted as a wager" % flag)
		flags.erase(flag)

	flags["casino_club_introduced"] = true
	flags["casino_arrived"] = true
	flags["casino_chips_loaded"] = true
	flags[FLOW.STATE_KEY].activity_receipts["78"] = {
		"turn": 78, "activity_id": "jeongseon_casino", "status": "cancelled",
		"source_event_id": "casino_chip_exchange", "choice_index": 1, "rounds": 0, "net": 0,
	}
	_expect(SET.close_free_visit(flags, 80, "casino", 1, 0, 0), "could not record a walk through the lobby")
	_expect(SET.last_table_available(flags) and LIFE.scene(174).get("id") == "field_turn",
		"browsing must keep the invitation and the ordinary work scene")
	_expect(mg.call("_gamble_ending_display", base) == base, "an unplayed visit changed the ruin ending")

	_expect(SET.close_free_visit(flags, 80, "casino", 2, 1, 0) and LIFE.scene(174).get("id") == "table",
		"one real push must count even with zero net winnings")
	_expect(mg.call("_gamble_ending_display", base).has("gamble_subtitle"), "a played visit lost its ending")
	GameState.turn = turn
	var legacy := _receipts([])
	legacy["free_casino_rounds"] = 1
	_expect(SET.is_gamble_run(legacy) and SET.sessions(legacy, SET.GAMBLE_ACTIVITIES) == 0,
		"old casino rounds must survive without inventing a session count")


func _check_ending() -> void:
	var words: Dictionary = SET.ruin_text()
	_expect(str(words.get("title", "")) != "" and str(words.get("subtitle", "")) != ""
		and str(words.get("description", "")).contains("{name}"), "the gambling ruin text is missing")
	for lang in ["ja", "zh-CN", "zh-TW"]:
		var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://locale/ui_%s.json" % lang))
		for key in ["title", "subtitle", "description"]:
			# words are the KO source while the check runs in Korean.
			_expect(LocaleManager.language != "ko" or (table is Dictionary and (table as Dictionary).has(str(words[key]))),
				"the gambling ruin %s has no %s text" % [key, lang])
	var mg: Node = load("res://scenes/MainGame.gd").new()
	GameState.start_new_game()
	var base: Dictionary = EndingSystem.get_ending("crypto_ghost")
	_check_visits_without_wagers(mg, base)
	GameState.flags = _receipts([-5000000, -3000000])
	GameState.flags["racetrack_visited"] = true
	var shown: Dictionary = mg.call("_gamble_ending_display", base)
	_expect(str(shown.get("id", "")) == "crypto_ghost" and str(shown.get("title", "")) != str(base.get("title", ""))
		and shown.has("gamble_subtitle") and not shown.has("description_if_known"),
		"a gambling run's ruin ending keeps the crypto text")
	_expect(mg.call("_get_ending_cg_path", shown) == "res://assets/cg/ending_next_hand.png"
		and ResourceLoader.exists("res://assets/cg/ending_next_hand.png")
		and mg.call("_get_ending_cg_path", base) == "res://assets/cg/ending_crypto_ghost.png",
		"the gambling and trading ruin must retain distinct authored frames")
	var trader := _receipts([-100000])
	trader["racetrack_visited"] = true
	for i in range(3):
		(trader[FLOW.STATE_KEY]["activity_receipts"] as Dictionary)["30%d" % i] = {"activity_id": "trading_floor", "status": "closed", "net": 0}
	GameState.flags = trader
	_expect(str((mg.call("_gamble_ending_display", base) as Dictionary).get("title", "")) == str(base.get("title", "")),
		"an investing run's ruin ending turns into the gambling one")
	GameState.flags = {}
	_expect(str((mg.call("_gamble_ending_display", base) as Dictionary).get("title", "")) == str(base.get("title", "")),
		"outside a full run the ruin ending changes")
	mg.free()
	var source := FileAccess.get_file_as_string("res://scenes/MainGame.gd")
	_expect(source.contains("_ending_data = _gamble_ending_display(EndingSystem.get_ending(ending_id))"),
		"the ending screen does not use the gambling display")


func _check_aftermath_page(flags: Dictionary) -> void:
	var mg: Node = load("res://scenes/MainGame.gd").new()
	var expected := SET.aftermath(flags)
	var original := GameState.flags
	for earned in [true, false]:
		GameState.flags = _receipts([])
		if earned:
			GameState.flags.merge(flags, true)
		for compact in [true, false]:
			var page := VBoxContainer.new()
			mg.call("_ending_cast_epilogue", page, "ordinary_life", compact)
			var shown: Array[String] = []
			for label in page.find_children("*", "Label", true, false):
				shown.append((label as Label).text)
			for memory in expected:
				var text := str(mg.call("_ending_plain_text", memory))
				_expect(shown.count(text) == int(earned),
					"settlement memory count differs (earned=%s compact=%s): %s" % [earned, compact, text])
			page.free()
	GameState.flags = original
	mg.free()


func _check_aftermath() -> void:
	_expect(SET.aftermath({}).is_empty(), "a run with no gambling has aftermath lines")
	var flags := {SET.STOPPED_AHEAD_FLAG: true, SET.LEDGER_FACED_FLAG: true}
	_expect(SET.aftermath(flags).size() == 2, "the aftermath does not read the year-5 choices")
	REG.settle_debt(flags, 120, 3_000_000)
	REG.settle_quit(flags, 130)
	_expect(bool(flags.get(SET.YOON_LENT_FLAG, false)) and bool(flags.get(SET.HAN_QUIT_FLAG, false)),
		"the regulars' leaving is not a plain flag")
	_expect(SET.aftermath(flags).size() == 4, "the aftermath does not read the regulars")
	_check_aftermath_page(flags)
	const HW := preload("res://systems/HorseWorld.gd")
	var world := {}
	var runners := [{"rid": 0, "name_id": 0, "odds": 4.5}, {"rid": 1, "name_id": 5, "odds": 3.5},
		{"rid": 2, "name_id": 2, "odds": 2.5}]
	for week in [4, 4, 8, 12, 12]:
		HW.Study.settle(world, week, runners, [1], runners[1], 10000, true, true)
	var book: Dictionary = world.notebook
	_expect(book.months == 3 and book.counts["5"] == 5 and book.guide == [5, 0, 5]
		and book.public == [5, 0, 5], "settled months, horse identity or duel")
	var loaded: Dictionary = JSON.parse_string(JSON.stringify({"horse_world": world}))
	var replay: Dictionary = loaded.horse_world.notebook
	var nameplate := HW.display_name(runners[1])
	var ahead := SET.race_memory(loaded)
	_expect(ahead.contains(nameplate) and SET.aftermath(loaded) == [ahead], "favorite missing after save")
	replay.net = -1000000
	replay.worst = -1000000
	replay.last_text = "daeun"
	var behind := SET.race_memory(loaded)
	_expect(behind.contains(nameplate) and behind != ahead and behind.contains(SET._race_word("echo_daeun"))
		and not behind.contains(SET._race_word("echo_jiyeon")), "win/loss or partner crossed")
	_expect(SET.race_memory({"horse_world": {"last_finished_ticket": {}}}).is_empty(), "old save fabricated a notebook")
	var refused := {}
	REG.settle_debt(refused, 120, 0)
	_expect(not refused.has(SET.YOON_LENT_FLAG), "refusing the loan reads as lending")



func _check_pace() -> void:
	var factors: Array = SET.pace().get("bet_factor_by_year", [])
	_expect(factors.size() == 5 and float(factors[0]) < float(factors[2]), "the pace ledger has no early discount")
	# Year 1: a +20 week becomes +10; a quiet week every two lowers by one.
	var flags := _receipts([])
	_expect(SET.weekly_pace(flags, 10, 30) == 30, "the first call does not just remember the start")
	# Quiet weeks lower addiction by one every `decay_every_weeks` of them.
	var every := maxi(1, int(SET.pace().get("decay_every_weeks", 1)))
	var raised := SET.weekly_pace(flags, 11, 50)
	var expect := 30 + ceili(20.0 * float(factors[0])) - (1 if every == 1 else 0)
	_expect(raised == expect, "a year-1 week is not scaled (%d, want %d)" % [raised, expect])
	var value := raised
	for i in range(every):
		value = SET.weekly_pace(flags, 12 + i, value)
	_expect(value == raised - 1, "quiet weeks do not lower addiction (%d)" % value)
	# A week with a session does not decay; year 4 is not discounted.
	var late := _receipts([-100000])
	(late[FLOW.STATE_KEY]["activity_receipts"] as Dictionary)["160"] = {"turn": 160, "activity_id": "racetrack", "status": "closed", "net": -50000}
	SET.weekly_pace(late, 159, 40)
	_expect(SET.weekly_pace(late, 160, 52) == 52, "a year-4 gambling week is still discounted or decays")
	var round_trip: Dictionary = JSON.parse_string(JSON.stringify(late))
	_expect(SET.weekly_pace(round_trip, 161, 52) == 52 - (1 if every == 1 else 0), "the pace does not survive a save")
	var source := FileAccess.get_file_as_string("res://scenes/MainGame.gd")
	_expect(source.contains("GameState.turn_advanced.connect(_on_turn_advanced_gamble_pace)")
		and source.contains("if not FULL_STORY_FLOW.is_full_run():\n\t\treturn\n\tvar kept := GAMBLE_SETTLEMENT.weekly_pace("),
		"the week close does not apply the full-run pace")

func _check_free_visits() -> void:
	var flags := _receipts([-100000])
	flags["free_activity_cash"] = {"95": {"gambling": 20000, "trading": 500000}}
	flags["free_casino_rounds"] = 12
	_expect(SET.gamble_net(flags) == -80000 and not SET.gambled_in_week(flags, 95)
		and SET.casino_rounds(flags) == 12, "legacy cash or casino rounds inferred a week's bets")
	_expect(SET.close_free_visit(flags, 98, "casino", 1, 12, 0)
		and SET.gambled_in_week(flags, 98) and SET.sessions(flags, ["jeongseon_casino"]) == 1
		and SET.gamble_net(flags) == -80000, "twelve even-money rounds were lost")
	_expect(SET.close_free_visit(flags, 98, "casino", 2, 0, 0)
		and SET.sessions(flags, ["jeongseon_casino"]) == 1, "walking out counted as play")
	_expect(SET.close_free_visit(flags, 98, "holdem", 1, 4, 7000)
		and SET.close_free_visit(flags, 98, "race", 1, 1, -2000), "venues shared a receipt")
	# The cash report can include e.g. a separate loan to a hold'em regular.
	flags["free_activity_cash"]["98"] = {"gambling": -2995000}
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(flags))
	_expect(not SET.close_free_visit(loaded, 98, "holdem", 1, 4, 7000)
		and SET.gamble_net(loaded) == -75000 and SET.sessions(loaded, SET.GAMBLE_ACTIVITIES) == 4
		and not SET.gambled_in_week(loaded, 99), "restoring posted a second visit or mistook a loan for a loss")
	loaded[SET.PACE_FLAG] = {"start": 10, "quiet": 1}
	_expect(SET.weekly_pace(loaded, 98, 10) == 10 and loaded[SET.PACE_FLAG].quiet == 0,
		"a free visit counted as a quiet week")


func _check_promises() -> void:
	const Y5 := preload("res://systems/YearFiveChoices.gd")
	var original := GameState.flags
	var language := LocaleManager.language
	for lang in ["ko"] + LANGS:
		LocaleManager.language = lang
		for place in ["holdem", "casino", "race"]:
			var flags := _receipts([])
			flags[FLOW.STATE_KEY]["read_receipts"] = {"206": [{"event_id": SET.LAST_TABLE, "choice_index": 1}]}
			flags[SET.LAST_TABLE_LEFT_FLAG] = true
			flags["passed_casino_door"] = true
			SET.close_free_visit(flags, 205, place, 1, 2, 10000)
			SET.close_free_visit(flags, 206, place, 1, 0, 0)
			_expect(SET.visit_memory(flags) == Y5.line("bus_pause") and SET.aftermath(flags) == [Y5.line("door_passed")],
				lang + " a previous bet or a walkout changed the promise")
			SET.close_free_visit(flags, 206, place, 2, 1, 0)
			_expect(SET.visit_memory(flags).is_empty() and SET.aftermath(flags) == [Y5.line("bus_back")],
				lang + " same-week push was missed")
			flags[FLOW.STATE_KEY].read_receipts["221"] = [{"event_id": SET.ENVELOPE, "choice_index": 0}]
			flags[SET.STOPPED_AHEAD_FLAG] = true
			_expect(SET.visit_memory(flags) == Y5.line("saved_pause"), "stale door promise")
			SET.close_free_visit(flags, 223, place, 1, 1, -10000)
			var loaded: Dictionary = JSON.parse_string(JSON.stringify(flags))
			_expect(SET.aftermath(loaded) == [Y5.line("saved_back")] and SET.opening(loaded, SET.PAPER).contains(Y5.line("bank_before_loss")),
				lang + " deposit or later play lost after restore")
		for run in [false, true]:
			var f := _receipts([])
			GameState.flags = f
			f["in_recovery_started"] = true
			f["told_family_addiction" if run else "sought_help"] = true
			f[FLOW.STATE_KEY].read_receipts = {"82": [{"event_id": "recovery_first_week", "choice_index": int(run)}]}
			_expect(SET.visit_memory(f) == Y5.line("call_home" if run else "call_group"), "recovery help")
			_expect(Y5.description("recovery_relapse_test", "").begins_with(Y5.line("run_urge" if run else "pen_urge")), "recovery scene")
			_expect(Y5.result("recovery_relapse_test", 1, "") == Y5.line("run_slip" if run else "pen_slip"), "relapse memory")
			f.beat_addiction = true
			SET.close_free_visit(f, 100, "casino", 1, 0, 0)
			_expect(SET.aftermath(f) == [Y5.line("recover_run" if run else "recover_pen")], "walkout broke recovery")
			SET.close_free_visit(f, 101, "holdem", 1, 1, 0)
			_expect(SET.aftermath(f) == [Y5.line("family_back" if run else "group_back")] and not f.has("beat_addiction"), "relapse and clean ending together")
	GameState.flags = original
	LocaleManager.language = language


func _check_invitation() -> void:
	const Wallet := preload("res://systems/CasinoWallet.gd")
	const Card := Wallet.Invitation
	var original := GameState.flags
	var before := [GameState.money, GameState.turn, GameState.month, GameState.addiction_tendency]
	GameState.flags = _receipts([])
	GameState.turn = 130
	GameState.money = 25000000
	GameState.month = 6
	_expect(not Card.accepts("baccarat"), "not invited")
	GameState.flags["gamble_high_room_accepted"] = true
	var w := Wallet.new()
	w.set_limit(50000)
	w.settle("blackjack", 10000, 10000)
	_expect(Card.record().is_empty() and Card.accepts("blackjack"), "regular table stamped")
	for i in 3:
		var game := "baccarat" if i == 1 else "blackjack"
		_expect(Card.accepts(game), "lost offered or continuing match")
		w.invitation = game
		w.stamped = false
		w.settle(game, 10000, 10000)
		_expect(Card.record().marks.size() == i + 1, "bad match length")
		if i == 0:
			GameState.money = 15000000
			GameState.month = 7
			GameState.flags[Card.KEY] = JSON.parse_string(JSON.stringify(Card.record()))
			_expect(not Card.accepts("blackjack") and not Card.accepts("slot"), "wrong table or broken resume")
	GameState.money = 25000000
	_expect(Card.record().best == 3 and Card.record().won == 1 and not Card.accepts("baccarat"), "win or month lock")
	_expect(SET.aftermath(GameState.flags) == [SET._word("invite_sweep")], "missing signed card")
	var card := Card.record().duplicate(true)
	var trial := Wallet.new()
	trial.book = Wallet.Book.new()
	trial.invitation = "baccarat"
	trial.settle("baccarat", 10000, 10000)
	_expect(card == Card.record() and not trial.stamped, "practice rewrote the story invitation")
	GameState.month = 8
	_expect(Card.accepts("baccarat"), "month rollover")
	for i in 3:
		w.invitation = "blackjack" if i == 1 else "baccarat"
		w.stamped = false
		w.settle(w.invitation, 10000, [-10000, 0, 10000][i])
	_expect(Card.record().played == 2 and Card.result(Card.record()) == 0 and Card.record().best == 3 and Card.record().won == 1,
		"push, previous best or lifetime wins")
	GameState.flags = original
	GameState.money = before[0]
	GameState.turn = before[1]
	GameState.month = before[2]
	GameState.addiction_tendency = before[3]


func _check_race_only() -> void:
	var track := _receipts([0], "racetrack")
	var history: Dictionary = track[FLOW.STATE_KEY].activity_receipts
	_expect(SET.race_only(track), "a settled race can break even")
	history["101"] = {"activity_id": "holdem", "status": "cancelled", "rounds": 0}
	history["102"] = {"activity_id": "trading_floor", "status": "closed", "rounds": 3}
	_expect(SET.race_only(track), "cancelled visit or trade rewrote a race")
	history["103"] = {"activity_id": "holdem", "status": "closed", "rounds": 1, "net": 0}
	_expect(not SET.race_only(track), "a settled hand can also break even")
	var free := {}
	SET.close_free_visit(free, 90, "race", 1, 0, 0)
	_expect(not SET.race_only(free), "a walk through the racetrack is not a wager")
	SET.close_free_visit(free, 90, "race", 2, 1, -1000)
	SET.close_free_visit(free, 90, "casino", 1, 0, 0)
	_expect(SET.race_only(free), "leaving the lobby should not change the notebook")
	var old := free.duplicate(true)
	old.free_casino_rounds = 1
	_expect(not SET.race_only(old), "a legacy casino session was lost")
	var prior := free.duplicate(true)
	prior[SET.FREE_VISITS].previous_cash = 32000
	_expect(not SET.race_only(prior), "unclassified old winnings were attributed to racing")
	SET.close_free_visit(free, 90, "casino", 2, 1, 0)
	_expect(not SET.race_only(free), "a same-week casino hand was lost")
	for lang in LANGS:
		for id in [SET.ENVELOPE, SET.PAPER]:
			var reading: Dictionary = _overlay(lang, id).get("description_if_known", {})
			_expect(not str(reading.get("gamble_race_only", "")).is_empty(), "missing race version " + id + lang)
