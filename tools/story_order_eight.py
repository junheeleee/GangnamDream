"""Check June's five answers and recover the pre-June trace week by week."""
from copy import deepcopy

from story_order_arrival import with_answers
from story_order_spring import campaigns
from story_order_visit import require

PARENT = "8835328a3fdc05dc8b721e8aecc62b4f680be0c666e1d40c16db8de032a18bdb"
MARKET, PEN, DOOR = ("arc_y5_eight_" + suffix for suffix in ("market", "pen", "door"))
OLD = "arc_y5_sangchul_petition"
WEEKS = {MARKET: 212, PEN: 213, DOOR: 216}
ANSWERS = ["y5_far_signed_petition", "y5_far_refused_petition", "eight_changwon_together",
           "eight_name_restored", "y5_far_petition_unanswered"]


def charge(name, event, m, delta):
    money = delta.get("scalar", {}).get("changed", {}).get("money", {})
    owed = 50_000 if event == MARKET and m["loan"] == "0" else 0
    require(m["path"] == "" and money.get("after", 0) - money.get("before", 0) == owed,
            f"{name}: wrong glasses repayment at {event}")


def compare(name, final, choices, expected, live, fingerprint):
    old, patch = expected
    flags = final["flags"]
    require(fingerprint(live) == patch["stamp"] and [r[1] for r in live] ==
            (list(WEEKS) if len(old["weeks"]) >= 216 else []), f"{name}: missing June receipt")
    if live:
        receipts = {r["event_id"]: r for group in flags["full_story_flow_preview"]["read_receipts"].values()
                    for r in group}
        market, pen, door = [r[3] for r in live]
        journey = receipts.get("arc_sangchul_casino_arrival", {}).get("trip_replies", "")
        funeral = receipts.get("arc_father_passing", {}).get("changwon", {})
        require(OLD not in receipts and market["loan"] == journey[2:3] and
                market["used"] == pen["used"] and market["loss"] == pen["loss"] and
                pen["funeral"] == bool(funeral.get("met")) and door["box"] == pen["box"],
                f"{name}: another run's history at the optician, cafe or door")
        visible = ANSWERS if pen["used"] else ANSWERS[:3] + ANSWERS[-1:]
        choice = int(pen["reply"])
        require(choice in range(len(visible)) and [key for key in ANSWERS if flags.get(key)] == [visible[choice]]
                and door["waited"] == (visible[choice] == ANSWERS[-1]), f"{name}: wrong petition answer")
    previous = with_answers(name, old["weeks"], choices, patch["undo"])
    for w in WEEKS.values():
        require([r for r in choices if r[0] == w and r[1] not in WEEKS] ==
                [r for r in previous if r[0] == w], f"{name}: existing choices at W{w} changed")
    require(fingerprint(previous) == old["decisions"], f"{name}: pre-June decisions differ")
    return previous


def check_recall(name, old, patch):
    """One vacated October slot advances the queue. Keep the other five runs intact."""
    weeks = old["weeks"]
    june = {str(w) for w in WEEKS.values()}
    changed = set(patch["weeks"]) - june
    answers = set(patch["undo"]) - june
    if OLD not in weeks[228]:
        require(not changed and not answers, f"{name}: altered a run without the former petition")
        return
    pages = patch["weeks"]
    require(pages.get("229") == weeks[232][:1] and "233" in changed
            and len(pages["233"]) >= 1 and pages["233"][0].startswith(("cb_", "callback_"))
            and pages["233"][1:] == weeks[232][1:], f"{name}: displaced another October scene")
    if weeks[236][0].startswith(("cb_", "callback_")):
        require(pages["233"][0] == weeks[236][0], f"{name}: skipped the December memory")
    expected = {"229", "233"}
    if name in ("trade_index_job", "gamble_small_job"):
        expected.update(("237", "238"))
        quit_job = name == "gamble_small_job"
        call = "arc_pre_ending_father_call"
        require(pages.get("237") == (["arc_quit_job"] if quit_job else [call])
                and pages.get("238") == ([call] if quit_job else []) + ["story_month_cash_note"],
                f"{name}: quit, call or cash reminder is out of order")
    elif name not in ("trade_cycle_job", "diligent_s01", "founder_s01"):
        expected.add("237")
        require(len(pages.get("237", [])) == 1 and pages["237"][0].startswith("callback_"),
                f"{name}: missing the last recall")
    if name in ("diligent_s01", "trade_cycle_job", "trade_index_job"):
        expected.add("240")
        countdown = "arc_final_countdown" + ("_career_executed" if name == "trade_index_job" else "")
        require(pages.get("240") == [countdown, "arc_final_week"] and "235" in answers,
                f"{name}: countdown must follow the change at signing")
    require(changed == expected and answers - changed <= {"230", "234", "235", "236", "240"},
            f"{name}: unexpected change after June")


def apply_eight(source, changes, fingerprint):
    routes = campaigns(source)
    require(fingerprint(routes) == changes["parent"] == PARENT and routes.keys() == changes["routes"].keys(),
            "wrong campaigns before Eight Homes")
    result = deepcopy(source)
    for name, old in routes.items():
        patch = changes["routes"][name]
        weeks = old["weeks"][:]
        require(patch["ending"] == old["ending"], f"{name}: ending changed")
        if len(weeks) < 212:
            require(not patch["weeks"] and not patch["undo"] and patch["stamp"] == fingerprint([])
                    and patch["decisions"] == old["decisions"], f"{name}: June after early ending")
        else:
            check_recall(name, old, patch)
            for event, w in WEEKS.items():
                require(patch["weeks"].get(str(w)) == [event] + weeks[w-1] and str(w) in patch["undo"],
                        f"{name}: missing or repeated {event}")
            require(patch["stamp"] != fingerprint([]) and patch["weeks"].keys() <= patch["undo"].keys(),
                    f"{name}: missing June trace")
            for key in patch["weeks"].keys() | patch["undo"].keys():
                require(str(int(key)) == key and 212 <= int(key) <= len(weeks), f"{name}: bad week {key}")
            for key, page in patch["weeks"].items():
                i = int(key) - 1
                require(type(page) is list and page != weeks[i] and all(isinstance(k,str) and k for k in page)
                        and OLD not in page and all(WEEKS.get(k,i+1) == i+1 for k in page),
                        f"{name}: repeated or misplaced petition")
                weeks[i] = page
        prior, spring = result["last_coin"][name]
        result["last_coin"][name] = prior, dict(spring, eight=(old, patch))
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
    return result


def check_controls(source, changes, fingerprint):
    for name, week, page in (("firm_water", "212", [MARKET]), ("care_s01", "212", []),
                             ("loss_s01", "211", [PEN]), ("loss_s01", "229", [OLD]),
                             ("care_s01", "216", [DOOR, DOOR]), ("care_s01", "233", []),
                             ("pressure", "229", ["arc_quit_job"]), ("trade_index_job", "240", [])):
        invalid = deepcopy(changes)
        invalid["routes"][name]["weeks"][week] = page
        try:
            apply_eight(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"accepted an invalid petition on {name} W{week}")


def prior_choices(reference, choices):
    result = {}
    for name, rows in choices.items():
        prior, change = reference["last_coin"][name][1]["eight"]
        result[name] = with_answers(name, prior["weeks"], rows, change["undo"])
    for a, b in (("pressure", "rested"), ("overtime", "days_off")):
        require(choices[a] == choices[b], f"{a}: June answers diverged")
    return result
