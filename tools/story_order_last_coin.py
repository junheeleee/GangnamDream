"""Check the drawer, the name on the contract and the ceremony as separate decisions."""
from copy import deepcopy

import story_order_first_guest as guest
import story_order_birthday as birthday
import story_order_referral as referral
import story_order_eight as eight
import story_order_owner as owner
from story_order_arrival import with_answers
from story_order_spring import campaigns
from story_order_visit import require

PARENT = "2c1343aece2ade1f23ee3c4697ac42fc8a2df7c3fdfaffd7c17c1bbc287a444b"
MAGNET = "arc_y5_daeun_magnet"
PREP = "arc_daeun_wedding_prep"
DAY = "arc_daeun_wedding_day"
WEEKS = {MAGNET: 197, PREP: 199, DAY: 203}
SPRING = {**WEEKS, **guest.WEEKS, birthday.DINNER: birthday.WEEK}


def _records(rows):
    return [[r["turn"], r["event_id"], r["choice_index"], r["last_coin"]] for r in rows if "last_coin" in r]


class LastCoinTrace:
    def __init__(self, name):
        self.name = name
        self.live, self.logged, self.may_assets = [], [], {}

    def observe(self, kind, week, data):
        if kind == "week_open" and week in (225, 237):
            self.may_assets[week] = data["state"]["total_assets"]
        if kind == "week_close" and (week in SPRING.values() or week == referral.WEEK or week in eight.WEEKS.values() or week in owner.WEEKS.values()):
            self.logged.extend(_records(r for r in data["state_after"]["event_log"] if r["turn"] == week))
        if kind != "story_choice":
            return
        delta = data.get("state_delta", {})
        tail = _records(delta.get("event_log", {}).get("appended_tail", []))
        event = data["event_id"]
        if event not in WEEKS and not tail and "last_coin" not in data:
            return
        m, reply, saved = data["last_coin"], data["authored_index"], data["last_coin_choice"]
        expected = 0 if event == DAY else int((m["path"] + m["reply"])[0])
        if event in owner.WEEKS:
            expected = owner.charge(self.name, event, m, delta)
        if event in eight.WEEKS:
            eight.charge(self.name, event, m, delta)
        if event == referral.CALL:
            referral.check_fee(self.name, m, delta)
        if event == birthday.DINNER:
            birthday.check_gift(self.name, m, delta)
            expected = reply
        if event in guest.WEEKS:
            guest.charge(self.name, event, reply, delta)
            expected = reply
        display = m["tier"] + 1 if event == PREP and reply == 2 else reply + 1
        require(event == m["id"] and (referral.WEEK if event == referral.CALL else SPRING.get(event, eight.WEEKS.get(event, owner.WEEKS.get(event)))) == week and m["reply"] == str(reply)
                and saved == expected and data["display_index"] == display and data["choice_text"].strip()
                and tail == [[week, event, saved, m]], f"{self.name}: wrong wedding answer at {week}")
        if event == MAGNET:
            released = m["signed"] and (m["path"] + m["reply"])[int(m["drawer"])] == "0"
            money = delta.get("scalar", {}).get("changed", {}).get("money", {})
            charge = money.get("before", 0) - money.get("after", 0)
            require(charge == (36_000_000 - m["shortfall"] if released else 0),
                    f"{self.name}: wrong cost of removing the name")
        self.live.extend(tail)

    def compare(self, final, choices, expected, january, fingerprint):
        prior, patch = expected
        flags = final["flags"]
        log = [r for group in flags["full_story_flow_preview"]["read_receipts"].values() for r in group]
        require(self.live == self.logged == _records(log), f"{self.name}: saved receipts disagree")
        spring_choices = choices
        owner_undo = {}
        if "owner" in patch:
            autumn = [r for r in self.live if r[1] in owner.WEEKS]
            spring_choices = owner.compare(self.name, final, choices, patch["owner"], autumn, fingerprint)
            owner_undo = patch["owner"][1]["undo"]
            self.live = [r for r in self.live if r[1] not in owner.WEEKS]
        june_undo = {}
        if "eight" in patch:
            june = [r for r in self.live if r[1] in eight.WEEKS]
            spring_choices = eight.compare(self.name, final, spring_choices, patch["eight"], june, fingerprint)
            june_undo = patch["eight"][1]["undo"]
            self.live = [r for r in self.live if r[1] not in eight.WEEKS]
        may_undo = {}
        if "referral" in patch:
            may = [r for r in self.live if r[1] == referral.CALL]
            spring_choices = referral.compare(self.name, final, spring_choices, patch["referral"], may, self.may_assets, fingerprint)
            may_undo = patch["referral"][1]["undo"]
            self.live = [r for r in self.live if r[1] != referral.CALL]
        require(fingerprint(self.live) == patch["stamp"]
                and [r[1] for r in self.live] == [k for _, k, _ in choices if k in SPRING],
                f"{self.name}: different wedding in the saved game")
        if self.live and self.live[0][1] == birthday.DINNER:
            birthday.check_dinner(self.name, self.live, choices, flags)
        elif self.live and self.live[0][1] == guest.HOUSE:
            guest.check_guest(self.name, self.live, choices, flags)
        elif self.live:
            magnet, _, day = [r[-1] for r in self.live]
            released = magnet["signed"] and magnet["reply"] == "0"
            require(bool(flags.get("daeun_name_released")) == released
                    and day["crossed"] == bool(flags.get("daeun_third_promise_crossed"))
                    and day["coin"] == magnet["coin"] and day["hajin"]
                    and bool(flags.get("daeun_coin_renewed")) == bool(day["coin"])
                    and bool(flags.get("daeun_pinky_ring")) != bool(day["coin"]),
                    f"{self.name}: release, guest or coin does not match the promises")
        previous = with_answers(self.name, prior["weeks"], spring_choices, patch["undo"])
        require(fingerprint(previous) == prior["decisions"], f"{self.name}: pre-wedding answers changed")
        # Reconstruct the old decision stream without discarding the live January receipt.
        earlier, base = january
        original = with_answers(self.name, earlier["weeks"], previous, base["undo"])
        undo = {}
        for w in base["undo"].keys() | patch["undo"].keys() | may_undo.keys() | june_undo.keys() | owner_undo.keys():
            old = [r for r in original if r[0] == int(w)]
            if old != [r for r in choices if r[0] == int(w)]:
                undo[w] = [r[2] for r in old]
        return earlier, dict(base, undo=undo)


def apply_last_coin(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == changes["parent"] == PARENT and prior.keys() == changes["routes"].keys(),
            "wrong campaigns before the wedding")
    result = deepcopy(source)
    result["last_coin"] = {}
    for name, patch in changes["routes"].items():
        old = prior[name]
        weeks = old["weeks"][:]
        wedding = any(DAY in page for page in weeks)
        if not wedding:
            require(not patch["weeks"] and not patch["undo"] and patch["stamp"] == fingerprint([])
                    and all(patch[k] == old[k] for k in ("decisions", "ending")), f"{name}: unrelated route")
        for key in patch["weeks"].keys() | patch["undo"].keys():
            require(str(int(key)) == key and 175 <= int(key) <= len(weeks), f"{name}: unrelated week {key}")
        for key, page in patch["weeks"].items():
            i = int(key)-1
            require(i+1 in (175, 197, 199, 200, 201, 202, 203, 228, 230) and page != weeks[i]
                    and type(page) is list and all(type(k) is str and k for k in page), f"{name}: invalid week {key}")
            weeks[i] = page
        visits = [(k, w) for w, page in enumerate(weeks, 1) for k in page if k in WEEKS]
        require(visits == (list(WEEKS.items()) if wedding else []), f"{name}: duplicate or displaced wedding")
        result["last_coin"][name] = (old, patch)
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
    return result


def check_controls(source, changes, fingerprint):
    for name, key, week, value in (("care_s01", "undo", "174", []), ("care_s01", "weeks", "197", []),
                                   ("care_s01", "weeks", "199", [PREP, PREP]), ("care_s01", "weeks", "203", [PREP]),
                                   ("pressure", "weeks", "203", [DAY])):
        invalid = deepcopy(changes)
        invalid["routes"][name][key][week] = value
        try:
            apply_last_coin(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError("accepted a broken wedding route")
