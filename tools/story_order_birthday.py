"""The March supper is a single additional decision on the six solo campaigns."""
from copy import deepcopy

from story_order_spring import campaigns
from story_order_visit import require

PARENT = "0667c4bffb0f0fcb050e52d8d14923380bab90802d5824b8b95573585304918d"
DINNER = "arc_y5_late_birthday"
WEEK = 203


def check_gift(name, stamp, delta):
    cash = delta.get("scalar", {}).get("changed", {}).get("money", {})
    visitor = stamp["visitor"]
    require(visitor in ("jaehyuk", "warehouse", "delivery", "office", "manager")
            and cash.get("after", 0) - cash.get("before", 0) == (0 if visitor == "jaehyuk" else 30_000),
            f"{name}: the parcel and Jaehyuk are mutually exclusive")


def check_dinner(name, rows, choices, flags):
    require(len(rows) == 1, f"{name}: multiple spring episodes")
    week, _, answer, stamp = rows[0]
    prior = {key: reply for w, key, reply in choices if w < week}
    require(week == WEEK and stamp["path"] in ("0", "1") and answer in (0, 1, 2)
            and "arc_intro_04_hyunsu" in prior and stamp["gangnam"] == (prior["arc_intro_04_hyunsu"] == 1)
            and stamp["photo"] == ("arc_y3_hyunsu_picnic" in prior)
            and (stamp["visitor"] == "jaehyuk") == (prior.get("arc_jaehyuk_04b_counter") == 0)
            and stamp["hajin"] == ("arc_y5_first_table" in prior)
            and stamp["alive"] != bool(flags.get("father_passed")),
            f"{name}: supper does not match earlier replies")


def apply_birthday(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == changes["parent"] == PARENT and prior.keys() == changes["routes"].keys(),
            "wrong campaigns before the March supper")
    result = deepcopy(source)
    for name, patch in changes["routes"].items():
        old = prior[name]
        parent, previous = source["last_coin"][name]
        # Every full reference run knows Hyunsu. The other two stories already
        # have a signed spring receipt, even if the player deferred the wedding.
        solo = len(old["weeks"]) >= WEEK and previous["stamp"] == fingerprint([])
        if not solo:
            require(not patch["weeks"] and not patch["undo"] and patch["stamp"] == fingerprint([])
                    and all(patch[k] == old[k] for k in ("decisions","ending")), f"{name}: not a solo route")
            continue
        weeks = old["weeks"][:]
        require(old == parent and patch["stamp"] != fingerprint([]) and patch["weeks"].get(str(WEEK)) == [DINNER]
                and patch["undo"].get(str(WEEK)) == [], f"{name}: missing solo Sunday")
        for key in patch["weeks"].keys() | patch["undo"].keys():
            require(str(int(key)) == key and WEEK <= int(key) <= len(weeks), f"{name}: earlier week {key}")
        for key, page in patch["weeks"].items():
            i = int(key)-1
            require(type(page) is list and page != weeks[i] and all(type(k) is str and k for k in page)
                    and (i == WEEK-1 or DINNER not in page), f"{name}: invalid week {key}")
            weeks[i] = page
        result["last_coin"][name] = (old, patch)
        target = result["routes"][name] if name in result["routes"] else result[name]
        target.update(weeks=weeks, decisions=patch["decisions"], ending=patch["ending"])
    return result


def check_controls(source, changes, fingerprint):
    for name, key, week, value in (("care_s01", "undo", "203", []), ("firm_water", "weeks", "203", [DINNER]),
                                   ("loss_s01", "weeks", "203", []), ("loss_s01", "weeks", "202", [DINNER]),
                                   ("loss_s01", "weeks", "206", [DINNER])):
        invalid = deepcopy(changes)
        invalid["routes"][name][key][week] = value
        try:
            apply_birthday(source, invalid, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"accepted a broken birthday at {week}")
