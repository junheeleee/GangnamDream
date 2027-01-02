"""Follow Hajin's May choice through November, including cash already returned."""
from copy import deepcopy

from story_order_arrival import with_answers
from story_order_referral import CALL as MAY
from story_order_spring import campaigns
from story_order_visit import require

PARENT = "ef43ed53cae721a78b3257f197d9ad945e2906a59fc42091c1c349d38e427bce"
WINDOW, CALL, VISIT, BOOK, DOOR = ("arc_y5_owner_" + k for k in ("window", "call", "visit", "book", "door"))
WEEKS = {WINDOW: 221, CALL: 226, VISIT: 227, BOOK: 231, DOOR: 235}
PRICE = 30_000_000
FEES = {"120": 1_200_000, "220": 2_200_000, "floor": 1_800_000, "loss": 5_000_000, "may": 6_000_000}


def answer(event, m):
    i = int((m["path"] + m["reply"])[0])
    if event == BOOK and m["route"] != "warned" and i and int(m["cash"]) < PRICE:
        require(not m["path"], "accepted a purchase without enough cash")
        return i + 1
    return i


def due(m):
    return sum(FEES[key] for key in m["fees"]) - int(m["returned"])


def charge(name, event, m, delta):
    i = answer(event, m)
    money = delta.get("scalar", {}).get("changed", {}).get("money", {})
    change = 0
    if event == CALL and i == 0:
        change = -int(m["cash"])
    if event == BOOK and m["route"] != "warned":
        if i == 1:
            require(m["path"] == "1" and int(m["cash"]) == PRICE, f"{name}: wrong purchase")
            change = -PRICE
        if i == 3 and m["used"]:
            change = 2_000_000
    if event == DOOR:
        if m["ending"] == "police":
            change = -min(int(m["cash"]), due(m))
        if m["ending"] == "name" and i == 1:
            change = -40_000
    require(money.get("after", 0) - money.get("before", 0) == change,
            f"{name}: expected {change} won at {event}")
    return i


def check_path(name, flags, live):
    rows = [r for group in flags["full_story_flow_preview"]["read_receipts"].values() for r in group]
    may, = [r["last_coin"] for r in rows if r["event_id"] == MAY]
    route = "paid" if not may["path"] else ("warned" if may["reply"] == "1" else "unpaid")
    entries = {event: m for _, event, _, m in live}
    expected = [CALL] if route == "paid" else [WINDOW]
    denied = route == "paid" and entries[CALL]["reply"] == "1"
    ending = "gone"
    if not denied:
        if route != "warned":
            expected.append(VISIT)
        expected.append(BOOK)
        book = entries[BOOK]
        fees = []
        for row in sorted(rows, key=lambda r: r["turn"]):
            event, i = row["event_id"], row["choice_index"]
            if event == "arc_y2_fee_price" and i in (0, 1):
                fees.append(("120", "220")[i])
            if row["turn"] == 153 and "three_paths" in row and i == 2:
                fees.append("floor")
            if (event == "arc_father_passing" and i == 1 and "changwon" in row) or (
                    event == "arc_father_passing_deal_morning" and i == 0):
                fees.append("loss")
        if route == "paid":
            fees.append("may")
        require(book["fees"] == fees and book["recorded"] == (may["path"] == "1"),
                f"{name}: receipts or call recording from another run")
        ending = ("police", "buy", "name", "gone")[answer(BOOK, book)]
        if route == "warned" and book["reply"] == "1":
            ending = ""
    if ending:
        expected.append(DOOR)
        door = entries[DOOR]
        returned = entries[CALL]["cash"] if route == "paid" and not denied else "0"
        require(door["fees"] == entries.get(BOOK, {}).get("fees", []) and door["returned"] == returned
                and door["ending"] == ending, f"{name}: inconsistent November outcome")
        require(bool(flags.get("owner_repayment_in_parts")) ==
                (ending == "police" and due(door) > int(door["cash"])), f"{name}: wrong repayment")
    for key, outcome in (("owner_notebook_given", "police"), ("owner_paid_for_release", "buy"),
                         ("owner_signed_instead", "name")):
        require(bool(flags.get(key)) == (ending == outcome), f"{name}: wrong flag {key}")
    require([e for _, e, _, _ in live] == expected and all(m["route"] == route for m in entries.values()),
            f"{name}: wrong branch after the May decision")


def compare(name, final, choices, expected, live, fingerprint):
    old, patch = expected
    require(fingerprint(live) == patch["stamp"], f"{name}: changed owner receipts")
    if len(old["weeks"]) >= 221:
        check_path(name, final["flags"], live)
    previous = with_answers(name, old["weeks"], choices, patch["undo"])
    # Each full-length seeded route takes the fee and denies the introduction.
    # Saturday moves by one week. Every pre-existing answer must stay identical.
    restored = [[226 if w == 227 and e.startswith("arc_y5_saturday_") else w, e, i]
                for w, e, i in choices if e not in WEEKS]
    require(previous == restored, f"{name}: an existing decision changed")
    require(fingerprint(previous) == old["decisions"], f"{name}: pre-August decisions differ")
    return previous


def apply_owner(source, changes, fingerprint):
    routes = campaigns(source)
    require(fingerprint(routes) == changes["parent"] == PARENT and routes.keys() == changes["routes"].keys(),
            "wrong campaigns before the owner follow-up")
    result = deepcopy(source)
    for name, old in routes.items():
        patch = changes["routes"][name]
        weeks = old["weeks"][:]
        require(patch["ending"] == old["ending"], f"{name}: ending changed")
        if len(weeks) < 221:
            require(not patch["weeks"] and not patch["undo"] and patch["stamp"] == fingerprint([])
                    and patch["decisions"] == old["decisions"], f"{name}: owner after early ending")
        else:
            require(weeks[225] in (["arc_y5_saturday_solo"], ["arc_y5_saturday_daeun"],
                                   ["arc_y5_saturday_jiyeon"]) and not weeks[226],
                    f"{name}: cannot move the Saturday invitation")
            expected = {"226": [CALL], "227": weeks[225], "235": [DOOR] + weeks[234]}
            require(patch["stamp"] != fingerprint([]) and patch["weeks"] == expected
                    and patch["undo"].keys() == expected.keys(), f"{name}: displaced a scene after May")
            for key, page in expected.items():
                weeks[int(key) - 1] = page
        prior, spring = result["last_coin"][name]
        result["last_coin"][name] = prior, dict(spring, owner=(old, patch))
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
    return result


def check_controls(source, changes, fingerprint):
    for name, week, page in (("firm_water", "221", [WINDOW]), ("care_s01", "220", [WINDOW]),
                             ("care_s01", "227", [CALL]), ("care_s01", "231", [BOOK, BOOK]),
                             ("care_s01", "235", [VISIT]), ("pressure", "240", [])):
        invalid = deepcopy(changes)
        invalid["routes"][name]["weeks"][week] = page
        try:
            apply_owner(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"accepted invalid owner event on {name} W{week}")


def prior_choices(reference, choices):
    result = {}
    for name, rows in choices.items():
        prior, change = reference["last_coin"][name][1]["owner"]
        result[name] = with_answers(name, prior["weeks"], rows, change["undo"])
    for a, b in (("pressure", "rested"), ("overtime", "days_off")):
        require(choices[a] == choices[b], f"{a}: owner answers diverged")
    return result
