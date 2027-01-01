"""The May call and bill share one decision. Recover the exact pre-May trace too."""
from copy import deepcopy

from story_order_arrival import with_answers
from story_order_spring import campaigns
from story_order_visit import require

PARENT = "8599c14491ad850158696aeda8fc1d58745326620f7ff9de2b2a5ce32e56f96b"
CALL = "arc_y5_house_referral"
WEEK = 209


def check_fee(name, m, delta):
    path = m["path"] + m["reply"]
    money = delta.get("scalar", {}).get("changed", {}).get("money", {})
    require(path in ("00", "01", "10", "11", "2") and m["reply"] == path[-1]
            and money.get("after", 0) - money.get("before", 0) == (6_000_000 if path == "2" else 0),
            f"{name}: the bill must not pay a referral fee")


def compare(name, final, choices, expected, live, assets, fingerprint):
    old, patch = expected
    flags = final["flags"]
    receipts = [r for group in flags["full_story_flow_preview"]["read_receipts"].values() for r in group]
    require(fingerprint(live) == patch["stamp"] and len(live) == int(len(old["weeks"]) >= WEEK),
            f"{name}: missing, repeated or changed May call")
    if live:
        week, event, first, m = live[0]
        for w in (225, 237):
            if patch["weeks"].get(str(w)) == ["arc_money_loneliness"]:
                require(m["reply"] == "2" and assets[w] - 6_000_000 < 100_000_000 <= assets[w],
                        f"{name}: the May fee no longer explains the threshold at W{w}")
        cafe = next((r for r in receipts if r["event_id"] == "arc_y3_imga_cafe" and "guarantor" in r), {})
        knows = any((r["event_id"] == "arc_y2_fee_price" and r["choice_index"] in (0, 1))
                    or (r["turn"] in (153, 177) and r.get("three_paths", {}).get("broker") == "jo")
                    or (r["event_id"] == "arc_father_passing" and r["choice_index"] == 1 and "changwon" in r)
                    or (r["event_id"] == "arc_father_passing_deal_morning" and r["choice_index"] == 0)
                    for r in receipts if r["turn"] < WEEK)
        require(week == WEEK and event == CALL and m["jo"] == knows
                and m["heard"] == (cafe.get("choice_index") in range(4))
                and first == int((m["path"] + m["reply"])[0])
                and [r for r in choices if r[1] == CALL] == [[WEEK, CALL, int(m["reply"])]],
                f"{name}: May recalled a fee or an introduction from a different route")
    previous = with_answers(name, old["weeks"], choices, patch["undo"])
    require(fingerprint(previous) == old["decisions"], f"{name}: earlier decisions differ")
    return previous


def apply_referral(source, changes, fingerprint):
    routes = campaigns(source)
    require(fingerprint(routes) == changes["parent"] == PARENT and routes.keys() == changes["routes"].keys(),
            "wrong campaigns before the referral")
    result = deepcopy(source)
    for name, old in routes.items():
        patch = changes["routes"][name]
        weeks = old["weeks"][:]
        reached = len(weeks) >= WEEK
        if not reached:
            require(not patch["weeks"] and not patch["undo"] and patch["stamp"] == fingerprint([])
                    and patch["decisions"] == old["decisions"] and patch["ending"] == old["ending"],
                    f"{name}: referral after early ending")
        else:
            require(patch["stamp"] != fingerprint([]) and patch["weeks"].get(str(WEEK)) == [CALL] + weeks[WEEK-1]
                    and str(WEEK) in patch["undo"], f"{name}: missing May dinner")
            pages = {"209"}
            replies = {"209"}
            if name == "diligent_s01":
                pages.update({"225", "237", "238", "240"})
                replies.update(pages | {"229", "235"})
                require(patch["weeks"].get("225") == ["arc_money_loneliness"]
                        and old["weeks"][236] == ["arc_money_loneliness"],
                        f"{name}: unexpected trigger for the call to Father")
            elif name in ("pressure", "rested", "overtime", "days_off"):
                pages.add("237")
                if name in ("overtime", "days_off"):
                    pages.add("238")
                    require(patch["weeks"].get("238") == ["arc_pre_ending_father_call"],
                            f"{name}: lost the call to Father after crossing 100M")
                replies.update(pages | {"240"})
                require(patch["weeks"].get("237") == ["arc_money_loneliness"],
                        f"{name}: missing the 100M crossing")
            require(patch["weeks"].keys() == pages and patch["undo"].keys() == replies
                    and patch["ending"] == old["ending"], f"{name}: unreviewed changes after May")
            for key in patch["weeks"].keys() | patch["undo"].keys():
                require(str(int(key)) == key and WEEK <= int(key) <= len(weeks), f"{name}: bad week {key}")
            for key, page in patch["weeks"].items():
                i = int(key) - 1
                require(type(page) is list and page != weeks[i] and all(isinstance(k,str) and k for k in page)
                        and (i == WEEK-1 or CALL not in page), f"{name}: duplicate or invalid dinner")
                weeks[i] = page
        prior, spring = result["last_coin"][name]
        result["last_coin"][name] = prior, dict(spring, referral=(old, patch))
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
    return result


def check_controls(source, changes, fingerprint):
    for name, week, page in (("firm_water", "209", [CALL]), ("care_s01", "209", []),
                             ("loss_s01", "208", [CALL]), ("loss_s01", "210", [CALL]),
                             ("care_s01", "209", [CALL, CALL])):
        invalid = deepcopy(changes)
        invalid["routes"][name]["weeks"][week] = page
        try:
            apply_referral(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"accepted an invalid referral on {name} W{week}")


def prior_choices(reference, choices):
    result = {}
    for name, rows in choices.items():
        prior, change = reference["last_coin"][name][1]["referral"]
        result[name] = with_answers(name, prior["weeks"], rows, change["undo"])
    for a, b in (("pressure", "rested"), ("overtime", "days_off")):
        require(choices[a] == choices[b], f"{a}: May answers diverged")
    return result
