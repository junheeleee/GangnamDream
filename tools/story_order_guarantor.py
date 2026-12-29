"""Check the first question about the guarantor against this run's actual receipts."""
from copy import deepcopy

from story_order_spring import campaigns
from story_order_visit import require


PARENT = "756133c0bbb48eab9928f74834283e0653f2cc1452bf90b29a4fa9de665aad2d"
SEARCH = "arc_y3_shovel_search"
HILL = "arc_jaehyuk_04b_counter"
PHOTO = "arc_jaehyuk_photo_in_dark"
NEWS = "arc_y3_shovel_news"
LETTER = "arc_jaehyuk_mirror_decision"
CALL = "arc_y3_imga_call"
SEVEN = "arc_y3_imga_seven"
CHAIR = "arc_y3_imga_chair"
CAFE = "arc_y3_imga_cafe"
COSTS = tuple("arc_y3_cost_after_" + suffix for suffix in
              ("reported", "forgiven", "leveraged", "repaid", "buried", "distanced"))
LISTENERS = ("arc_y3_truth_heard_by_father", "arc_y3_truth_heard_by_none")
BATH = LISTENERS[0]
CLOSE = "arc_year3_close"
ORDER = {SEARCH: 114, HILL: 114, PHOTO: 116, NEWS: 116, LETTER: 120, CALL: 120,
         SEVEN: 120, CHAIR: 124, CAFE: 132}
OLD = {"arc_father_06_confession", "arc_sangchul_deduction", "arc_sangchul_known_offer",
       "arc_sangchul_known_reflex", "arc_y3_sangchul_deeper_room", "arc_after_scam",
       "arc_jaehyuk_04a_ghost", "arc_jaehyuk_mirror", "callback_father_confession_echo"}


def check_order(name, weeks):
    turns = [(w, key) for w, page in enumerate(weeks, 1) for key in page]
    ids = [key for w, key in turns]
    # These full campaigns all reached the W108 roster and W120 guarantee.
    # The drawer and never-met cases are exercised by GuarantorRouteCheck.
    require(not OLD.intersection(ids) and all(ids.count(k) == 1 for k in (SEARCH, LETTER, CALL))
            and all(w == ORDER[k] and ids.count(k) == 1 for w, k in turns if k in ORDER)
            and weeks[119][:2] == [LETTER, CALL]
            and sum(ids.count(k) for k in (HILL, PHOTO, NEWS)) == 1,
            f"{name}: duplicate or displaced shovel, guarantee or first call")
    require(ids.count(BATH) == ids.count(CLOSE) == 1 and LISTENERS[1] not in ids
            and CLOSE in weeks[143] and any(BATH in w for w in weeks[136:140]),
            f"{name}: missing Changwon or duplicate end of year")
    require((CHAIR in ids) == (CAFE in ids) and (CHAIR not in ids or SEVEN in ids),
            f"{name}: cafe without the notebook and envelope decision")


class GuarantorTrace:
    def __init__(self, name):
        self.name = name
        self.answers = {}
        self.flags = {}
        self.visits = {}

    def observe(self, kind, week, data):
        if kind == "story_choice" and data["event_id"] in ORDER:
            key = data["event_id"]
            answer = data.get("guarantor_choice")
            require(key not in self.answers and isinstance(data.get("guarantor"), dict)
                    and type(answer) is int and week == ORDER[key], f"{self.name}: invalid receipt for {key}")
            self.answers[key] = (week, answer, data["guarantor"])
        if kind == "story_choice" and data["event_id"] in (*COSTS, BATH, CLOSE):
            key = data["event_id"]
            # A single continue goes straight to the result. It has no menu.
            require(key not in self.visits, f"{self.name}: duplicate {key}")
            self.visits[key] = (week, data.get("guarantor_choice", data["authored_index"]))
        if kind == "week_close" and week in (96, 104, 108, 112, 114, 119, 120, 124, 132):
            flags = data["state_after"]["flags"]
            self.flags[week] = flags
            require(flags.get("guarantor_story_v1") is True
                    and bool(flags.get("imga_heard")) == (week >= 120)
                    and bool(flags.get("father_confession_heard")) == (week >= 120),
                    f"{self.name}: father spoke out of order at W{week}")

    def verify(self, final, weeks):
        check_order(self.name, weeks)
        log = [r for group in final["flags"]["full_story_flow_preview"]["read_receipts"].values()
               for r in group]
        recorded = [r for r in log if r["event_id"] in ORDER]
        live = self.answers
        require(len(recorded) == len(live) and
                {r["event_id"]: (r["turn"], r["choice_index"], r.get("guarantor")) for r in recorded} == live,
                f"{self.name}: reply or memory changed in the notebook")

        def pick(key):
            return next((r["choice_index"] for r in log if r["event_id"] == key), -1)

        _, route, memo = live[SEARCH]
        require(memo["sent"] == (pick("arc_jaehyuk_03_pitch") in (0, 1))
                and memo["roster"] == pick("arc_jaehyuk_hyunsu_warning")
                and (route != 2 or memo["roster"] == 2)
                and (HILL in live) == (route in (0, 2))
                and (HILL in live or (PHOTO in live) == memo["train"])
                and live[LETTER][2]["counter"] == pick(HILL)
                and live[CALL][2]["requested"], f"{self.name}: wrong clue, first bus or contract")
        met = any(self.flags[108].get(k) for k in ("arc_sangchul_met_seen", "sangchul_met"))
        require((SEVEN in live) == met, f"{self.name}: the first call did not end at the right time")
        # A smaller meeting can be followed by a different chapter. Even
        # when the week shifts, its subject must be the saved cafe decision.
        costs = [(w, k) for w, page in enumerate(weeks, 1) for k in page if k in COSTS]
        listeners = [(w, k) for w, page in enumerate(weeks, 1) for k in page if k in LISTENERS]
        require(pick("arc_sangchul_year3") != 1 and len(listeners) == 1 and listeners[0][1] == BATH,
                f"{self.name}: father was told before the bath")
        price = [r for r in log if r["event_id"] in (*COSTS, BATH, CLOSE)]
        require(len(price) == len(self.visits) == 2 + int(CAFE in live)
                and all(not r["expression"] and r.get("guarantor", {}).get("cafe") == pick(CAFE)
                        and self.visits.get(r["event_id"]) == (r["turn"], r["choice_index"])
                        for r in price), f"{self.name}: cafe answer lost at the bath or year end")
        bath = next(r["guarantor"] for r in price if r["event_id"] == BATH)
        require(bath["knock"] == (pick("arc_father_04_visit") == 3 and pick("arc_father_05_after_visit") == 0)
                and bath["pepper"] == (pick("arc_y2_twenty_menu") >= 0),
                f"{self.name}: unearned door or noodle shop memory")
        if CAFE not in live:
            require(not costs and pick(BATH) == 2, f"{self.name}: later meeting without the cafe")
        else:
            _, answer, notebook = live[CAFE]
            require(0 <= answer < len(COSTS) and len(costs) == 1
                    and 133 <= costs[0][0] <= 136 and costs[0][1] == COSTS[answer],
                    f"{self.name}: wrong consequence of cafe decision {answer}")
            require(all(bath[key] == notebook[key] for key in ("ward", "shoes", "envelope"))
                    and (answer != 2 or (pick("arc_y3_cost_of_knowing") < 0
                                        and final["flags"].get("used_sangchul_network_after"))),
                    f"{self.name}: wrong cafe memories or duplicated referral")
            require(notebook["envelope"] == (pick(CHAIR) == 0)
                    and notebook["favor"] == (pick("arc_y2_sangchul_first_favor") >= 0)
                    and notebook["coffee"] == any(r["event_id"] == "arc_invest_guidance"
                                                  and r["turn"] <= 48 for r in log)
                    and notebook["stain"] == any(r["event_id"] == "arc_year2_close" and r["turn"] == 96
                                                 and "family_door" in r for r in log),
                    f"{self.name}: unearned cafe memory")


def carry_report(controls, reference, fingerprint):
    # Both versions ask "신고할게요." and then present the closed-referral
    # question. Keep the same choice on both sides of the health comparison.
    for key, case in controls.items():
        # Validate the previous policy before translating its one authored
        # answer. The trace is checked against the translated policy below.
        require(reference[key]["policy"] == fingerprint(case),
                f"{key}: changed inputs before carrying the report")
        picks = case["choice_overrides"]
        report = picks["arc_sangchul_reckoning"]
        require(report == {"index": 0, "selection_mode": "direct"} and CAFE not in picks,
                f"{key}: missing the original report decision")
        picks[CAFE] = report.copy()
        reference[key]["policy"] = fingerprint(case)


def apply_guarantor(source, changes, fingerprint):
    prior = campaigns(source)
    require(fingerprint(prior) == PARENT == changes["parent"] and prior.keys() == changes["routes"].keys(),
            "wrong pre-guarantor campaigns")
    output = deepcopy(source)
    for name, patch in changes["routes"].items():
        original = prior[name]
        end = patch["closed"]
        require(type(end) is int and 144 <= end <= 240, f"{name}: invalid campaign length")
        weeks = (original["weeks"] + [None] * 240)[:end]
        for number, page in patch["weeks"].items():
            week = int(number)
            require(str(week) == number and 104 <= week <= end and isinstance(page, list)
                    and page != weeks[week-1] and all(type(k) is str and k for k in page),
                    f"{name}: unrelated change W{week}")
            weeks[week-1] = page
        require(None not in weeks and (end < 240) == ("terminal" in patch)
                and (end == 240 or patch["ending"] in ("burnout", "startup_exit")),
                f"{name}: incomplete run")
        check_order(name, weeks)
        new = dict(original, weeks=weeks, ending=patch["ending"], observed=patch["observed"],
                   decisions=patch["decisions"])
        new.pop("terminal", None)
        if patch.get("terminal"):
            new["terminal"] = patch["terminal"]
        if name in output["routes"]:
            output["routes"][name] = new
        else:
            output[name] = new
        if name in output["weekend"]:
            output["weekend"][name].update(ending=patch["ending"], health=patch.get("health", {}))
    return output


def check_controls(source, changes, fingerprint):
    key = next(iter(source["routes"]))
    for week, scene in ((103, SEARCH), (104, "arc_sangchul_deduction"),
                        (112, "arc_father_06_confession"), (114, "arc_after_scam"),
                        (120, CALL), (128, "arc_y3_sangchul_deeper_room"), (132, CAFE),
                        (137, LISTENERS[1]), (144, CLOSE)):
        broken = deepcopy(changes)
        broken["routes"][key]["weeks"][str(week)] = [scene, scene]
        try:
            apply_guarantor(source, broken, fingerprint)
        except ValueError:
            continue
        raise ValueError(f"accepted invalid guarantor visit at W{week}")
