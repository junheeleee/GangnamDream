#!/usr/bin/env python3
"""Compare every story entry in fresh, seeded 240-week playthroughs.

Run from an imported clean tree. The checked-in reference is never regenerated
by a test run. Raw player data and localized prose do not belong in it.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import gzip
import hashlib
import json
import lzma
import os
import secrets
from pathlib import Path
import subprocess
import sys
import zlib

import full_story_policy_run as policy
from story_order_arrival import (ArrivalTrace, apply_arrival, carry_call, spring_selections,
                                 check_controls as check_arrival_controls)
import story_order_first_guest as guest
import story_order_birthday as birthday
import story_order_referral as referral
import story_order_eight as eight
import story_order_owner as owner
from story_order_last_coin import LastCoinTrace, apply_last_coin, check_controls as check_last_coin_controls
from story_order_first_day import (FirstDayTrace, apply_first_day, check_recovery as check_first_day_recovery,
                                   check_controls as check_first_day_controls)
from story_order_changwon import (ChangwonTrace, apply_changwon,
                                  check_controls as check_changwon_controls)
from story_order_door212 import (NightTrace, apply_night, carry_seat,
                                 check_controls as check_night_controls)
from story_order_three import (ThreeTrace, apply_three, carry_floor,
                               check_controls as check_three_controls)
from story_order_door import DoorTrace
from story_order_guarantor import (GuarantorTrace, carry_report, apply_guarantor,
                                    check_controls as check_guarantor_controls)
from story_order_weekend import WeekendTrace, apply_weekend, check_controls as check_weekend_controls
from story_order_spring import SpringTrace, apply_spring, check_controls as check_spring_controls
from story_order_deadline import STRAIN, DeadlineTrace, apply_deadline, check_controls as check_deadline_controls
from story_order_visit import (ALTERNATES, PARENT, changed_route, check_family_controls,
                               recovery_cases)

HERE = Path(__file__).resolve().parent
REFERENCE = HERE / "story_order_reference.json"
FAMILY_RECORDING = "4dcaed6a93db8f53ac8f28e2adabc643b3efdeb0b1e3887b0a71859d5fafb70d"
DEADLINE_RECORDING = "599617ca4a76b99a41782d11cbcbaf79e3bed59372b47af269b0232b2736a03c"
WEEKEND_RECORDING = "9997e00bde4d4a98a0324ae28cd20eecc032a289d420f0926863d193a7e4b72d"
WEEKS = 240
FPS = 60
FEE_STEPS = ["arc_y2_fee_" + step for step in ("invoice", "price", "dinner", "taxi", "call")]
FEE_CASH = ((0, 0), (1200000, 2200000), (-147000, -147000, -98000),
            (-35000, -25000), (-500000, 0))


def require(ok, message):
    if not ok:
        raise ValueError(message)


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def fingerprint(value):
    encoded = json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    return hashlib.sha256(encoded.encode()).hexdigest()


def play(job):
    """Use a separate bootstrap namespace and empty user directories per game."""
    key, root, profiles, compact = job
    folder = root / key
    folder.mkdir()
    for name in ("home", "cache", "config", "data"):
        (folder / name).mkdir()
    os.environ.update(HOME=str(folder / "home"), XDG_CACHE_HOME=str(folder / "cache"),
                      XDG_CONFIG_HOME=str(folder / "config"), XDG_DATA_HOME=str(folder / "data"))
    policy.SCENE = "res://tools/StoryOrderRun.tscn"
    # The policy runner's ladder option changes only the final trace compression.
    name, code, error = policy.run_one(key, folder, 3600, profiles_path=profiles,
                                       fixed_fps=FPS, ladder=compact)
    if code:
        report = load(folder / f"{name}.summary.json")
        reasons = dict.fromkeys([error, *report.get("errors", [])])
        detail = " | ".join(str(item) for item in reasons if item)
        raise ValueError(f"{name} last W{report.get('last_week')} (exit {code}): {detail}")
    return name


def capture(destination, profiles, jobs, compact=False, *, paired=False, controls=None):
    require(not policy.git("status", "--porcelain", "-uno"), "tracked changes in game checkout")
    head = policy.git("rev-parse", "HEAD")
    destination.mkdir(parents=True)
    source = destination / "profiles.json"
    source.write_text(json.dumps({"profiles": profiles}, ensure_ascii=False, indent=2) + "\n")
    pending = [(row["id"], destination, source, compact) for row in profiles]
    if paired:
        # A second profile file preserves the original 15 profile hashes.
        rest = destination / "rest"
        rest.mkdir()
        alternate = rest / "profiles.json"
        alternate.write_text(json.dumps({"profiles": [rest_profile(profiles)]},
                                         ensure_ascii=False, indent=2) + "\n")
        pending.insert(0, (CHASE, rest, alternate, compact))
    for branch, profile in (controls or {}).items():
        leaf = destination / branch
        leaf.mkdir()
        alt = leaf / "profiles.json"
        alt.write_text(json.dumps({"profiles": [profile]}, ensure_ascii=False, indent=2) + "\n")
        pending.append((CHASE, leaf, alt, compact))
    with concurrent.futures.ProcessPoolExecutor(max_workers=jobs) as pool:
        for name in pool.map(play, pending):
            print("Finished", name, flush=True)
    require(head == policy.git("rev-parse", "HEAD") and not policy.git("status", "--porcelain", "-uno"),
            "checkout changed during play")


def open_trace(folder, name):
    """Read one finished trace. Never fall back to another copy on corruption."""
    gz = folder / f"{name}.jsonl.gz"
    xz = folder / f"{name}.jsonl.xz"
    require(gz.is_file() != xz.is_file(), f"{name}: expected exactly one gzip or XZ trace")
    if xz.is_file():
        return lzma.open(xz, "rb", format=lzma.FORMAT_XZ)
    return gzip.open(gz, "rb")


def project(folder, profile, source, commit, *, duration=WEEKS, before_choices=None,
            reunion_picks=None, fee=None, twenty=None, jeongseon=None, paired_choices=None,
            autumn=None, family=None, health=None, deadline=None, weekend=None, arrival=None, three=None, night=None, changwon=None, first_day=None, last_coin=None):
    """No set/sort operation on story IDs. Empty weeks and repeat visits both matter."""
    name = profile["id"]
    report = load(folder / f"{name}.summary.json")
    expected = policy.profile_hash(name, source)
    tree = policy.git("rev-parse", commit + "^{tree}")
    require(report.get("engine_verified") is True and report.get("rhythm_trace_complete") is True
            and report.get("last_week") == duration and report["candidate_commit"] == commit
            and report.get("profile_id") == name and report.get("errors") == []
            and report.get("engine_exit_code") == 0, f"{name}: incomplete run or mixed commits")
    digest = hashlib.sha256()
    visit = DoorTrace(name) if family is not None else None
    friday = DeadlineTrace(name, deadline) if deadline is not None else None
    trip = WeekendTrace(name, weekend) if deadline is not None else None
    spring = SpringTrace(name)
    guarantor = GuarantorTrace(name)
    visitor = ArrivalTrace(name)
    ceremony = LastCoinTrace(name) if last_coin is not None else None
    january = FirstDayTrace(name) if first_day is not None else None
    winter = ChangwonTrace(name) if changwon is not None else None
    midnight = NightTrace(name) if night is not None else None
    paths = ThreeTrace(name) if three is not None else None
    paid = []
    meetings = []
    terminal = []
    early = None
    weeks = [[] for _ in range(duration)]
    choices = []
    opened = []
    closed = []
    final = None
    evidence = set()
    start = False
    with open_trace(folder, name) as stream:
        for index, line in enumerate(stream, 1):
            digest.update(line)
            row = json.loads(line)
            week, data, kind = row["week"], row["payload"], row["record_type"]
            require(row["sequence"] == index and row["candidate_commit"] == commit
                    and row["candidate_tree"] == tree
                    and row["profile_hash"] == expected and row["seed"] == profile["seed"]
                    and row["profile_id"] == name and row["candidate_dirty"] is False
                    and row["state_injection"] is False and final is None,
                    f"{name}: invalid trace identity at row {index}")
            if arrival is not None:
                visitor.observe(kind, week, data)
            if paths is not None:
                paths.observe(kind, week, data)
            if midnight is not None:
                midnight.observe(kind, week, data)
            if winter is not None:
                winter.observe(kind, week, data)
            if january is not None:
                january.observe(kind, week, data)
            if ceremony is not None:
                ceremony.observe(kind, week, data)
            if visit is not None:
                guarantor.observe(kind, week, data)
                visit.observe(kind, week, data)
            if kind == "run_start":
                start = index == 1 and data.get("fresh_title") and not data.get("save_loaded")
            elif kind == "week_open":
                opened.append(week)
            elif kind == "week_close":
                closed.append(week)
                spring.observe(week, data["state_after"])
                if friday is not None:
                    friday.observe(week, data["state_after"])
                    trip.observe(week, data["state_after"])
                if health is not None:
                    health.append(data["state_after"]["health"])
                if autumn is not None:
                    state = data["state_after"]
                    for e in state["event_log"]:
                        if e["turn"] == week and e["event_id"].startswith(AUTUMN_PREFIX):
                            require(e["choice_index"] == 0, f"{name}: separate charges for a single conversation")
                            meetings.append([week, e["event_id"][len(AUTUMN_PREFIX):],
                                             e.get("autumn_answers"), e.get("choice_cash", 0)])
                    if week == 96 and meetings:
                        daeun, jiyeon = autumn_visits(name, autumn["visits"])
                        flags = state["flags"]
                        require(bool(flags.get("daeun_romance_started")) == daeun and
                                bool(flags.get("jiyeon_romance_started")) == jiyeon and
                                bool(flags.get("jiyeon_exam_accepted")) == jiyeon,
                                f"{name}: different partner after the exam")
                    if visit is not None and name in ACQUISITIONS and week in (159, 161):
                        target = {159: 98, 161: 100}[week] if friday else 100
                        if weekend is not None:
                            target = weekend["health"][str(week)]
                        require(state["health"] == target, f"{name}: changed condition before the ending")
                    if visit is None and name in ACQUISITIONS and week in (178, 226):
                        require(state["health"] == {178: 98, 226: 96}[week], f"{name}: changed condition before sale")
                    if visit is not None and name == CHASE and health is None and week in (170, 187):
                        # Both chase controls now defer the W136 checkup after repayment.
                        # Pin the observed decision as well as the two later health readings.
                        if friday is not None:
                            require([136, "health_checkup_00", 1] in choices,
                                    f"{name}: expected to put off the W136 checkup")
                        target = 72 if week == 170 else (73 if friday is not None else 88)
                        if three is not None:
                            target = 77 if week == 170 else 78
                        if night is not None:
                            target = 96 if week == 170 else 97
                        require(state["health"] == target,
                                f"{name}: W{week} health {state['health']}, expected {target}")
                    if visit is None and name == CHASE and week in (170, 187):
                        hp = 19 if week == 170 else (1 if duration < WEEKS else 40)
                        require(state["health"] == hp, f"{name}: changed condition before crisis")
                if jeongseon and autumn is None and week == 178 and name in ACQUISITIONS:
                    require(data["state_after"]["health"] == 3, f"{name}: different health before Monday")
                if jeongseon and week == 76:
                    check_jeongseon(name, jeongseon, choices, data["state_after"])
                if twenty and week in (63, 74):
                    after = data["state_after"]
                    require(not after["flags"].get("jiyeon_repair_cash_received"),
                            f"{name}: new advance also recorded as the old compensation")
                    for item in after["event_log"]:
                        if item.get("turn") == week and item["event_id"].startswith(TWENTY_PREFIX):
                            paid.append([week, item["event_id"][len(TWENTY_PREFIX):],
                                         item["choice_index"], item.get("choice_cash", 0)])
                if fee and week == fee["start"]:
                    receipts = [e for e in data["state_after"]["event_log"]
                                if e.get("turn") == week and e.get("event_id") in FEE_STEPS]
                    check_fee_receipts(name, fee, choices, receipts)
                if week == 50 and reunion_picks is not None:
                    # The first four replies share one scene and one transaction.
                    log = data["state_after"]["event_log"]
                    receipts = [entry for entry in log if entry.get("turn") == 50
                                and entry.get("event_id") == "arc_jaehyuk_01_reunion"]
                    require(len(receipts) == 1 and receipts[0].get("reunion_replies") == reunion_picks[:4]
                            and receipts[0].get("choice_index") == int(reunion_picks[4]),
                            f"{name}: changed a reply or saved contact at W50")
            elif kind == "story_enter":
                require(1 <= week <= min(WEEKS, duration + 1) and data["event_id"] and early is None and opened
                        and opened[-1] == week, f"{name}: misplaced story W{week}")
                if week == duration + 1:
                    require(len(closed) == duration, f"{name} premature ending")
                    terminal.append(data["event_id"])
                else:
                    weeks[week - 1].append(data["event_id"])
            elif kind == "early_ending":
                require(early is None and week == duration + 1 and opened and opened[-1] == week
                        and duration < WEEKS, f"{name} unexpected early ending")
                early = data["ending_id"]
            elif kind == "story_choice":
                choices.append([week, data["event_id"], data["authored_index"]])
            elif kind == "trading_order" and data.get("filled"):
                evidence.add("investment")
            elif kind == "race_settled" and data["rounds"] > 0:
                evidence.add("gambling")
            elif kind == "run_end":
                require(data["status"] == "pass" and not data["state_injection_detected"],
                        f"{name}: trace did not pass")
                final = data["final_state"]
    require(digest.hexdigest() == report["trace_sha256"], f"{name}: stale trace")
    # An early ending may follow story choices but has no settlement.
    # Compare its ordered scenes separately from the closed weeks.
    completed = list(range(1, duration + 1))
    if duration != WEEKS:
        # Removing the disclosure frees W102 for the startup offer.
        sale = autumn is not None and name in ACQUISITIONS
        if weekend is not None and weekend["ending"] == "burnout":
            sale = False
            require(name in ACQUISITIONS and duration == (173 if night else 183 if three else 181)
                    and not terminal
                    and [102, "drama_startup_offer", 0] in choices
                    and [148, "health_insomnia", 0] in choices
                    and [150, "arc_daeun_proposal_answer", 0] in choices
                    and [158 if three else 159, "work_burnout_monday", 0] in choices
                    and [163 if three else 166, "drama_burnout_warning", 0] in choices
                    and [168, "arc_daeun_families_meet", 0] in choices
                    and ([171, "health_checkup_00", 1] if night else [175, "arc_daeun_wedding_prep", 2]) in choices
                    and state["health"] == 0
                    and not any(c[1] == "startup_acquisition_offer" for c in choices),
                    f"{name}: wrong startup or burnout history")
        if sale:
            require(duration == (161 if visit is not None else 226) and terminal == ["startup_acquisition_offer"],
                    f"{name}: missing the acquisition meeting")
        expected_early = "startup_exit" if sale else "burnout"
        require(final and final["ending_id"] == early == expected_early and week == duration + 1,
                f"{name}: missing terminal event")
    expected_opens = completed if duration == WEEKS else completed + [duration + 1]
    require(start and opened == expected_opens and closed == completed and final
            and final["ending_id"] and sum(map(len, weeks)) + len(terminal) == report["story_events"],
            f"{name}: expected a fresh game, all {duration} weeks and an ending")
    if twenty:
        require(fingerprint([r for r in choices if r[0] < twenty["start"]]) == twenty["prior_choices"],
                f"{name}: different choices before the original accident")
        entered = [r for r in choices if r[1].startswith(TWENTY_PREFIX)]
        require(paid == twenty["receipts"] and entered ==
                [[w, TWENTY_PREFIX + step, i] for w, step, i, _ in paid],
                f"{name}: reply or transfer changed")
    if paired_choices is not None:
        paired_choices.extend(choices)
    if before_choices is not None:
        require(fingerprint([row for row in choices if row[0] < 50]) == before_choices,
                f"{name}: changed decisions before the reunion")
    flags = final["flags"]
    if autumn is not None:
        sale_week = 162 if visit is not None else 227
        if weekend is not None and weekend["ending"] != "startup_exit":
            sale_week = None
        check_autumn_run(name, autumn, meetings, choices, final, sale_week=sale_week)
    if friday is not None:
        friday.verify(final, choices, fingerprint)
        trip.verify(final, choices, fingerprint)
        spring.verify(final, choices)
        guarantor.verify(final, weeks)
    if arrival is not None:
        if midnight is not None:
            if winter is not None:
                if january is not None:
                    if ceremony is not None:
                        first_day = ceremony.compare(final, choices, last_coin, first_day, fingerprint)
                    changwon = january.compare(final, choices, first_day, changwon, fingerprint)
                night = winter.compare(final, choices, changwon, night, fingerprint)
            three = midnight.compare(final, choices, night, three, fingerprint)
        if paths is not None:
            arrival = paths.compare(final, choices, arrival, three, fingerprint)
        visitor.compare(final, choices, arrival, fingerprint)
    if visit is not None:
        require(fingerprint([row for row in choices if row[0] < 89]) == family["before"],
                f"{name}: changed answer before the first visit")
        require(visit.verify(final) == family["visit"], f"{name}: different visit, call or notebook")
    if jeongseon:
        if autumn is None and name in ACQUISITIONS:
            require([c for c in choices if c[1] == "work_burnout_monday"]
                    == [[149, "work_burnout_monday", 0], [179, "work_burnout_monday", 1]],
                    f"{name}: the overtime refusal must not cause the early ending")
        # The general log may have rolled off well before Oh returns in Year 5.
        replies = [entry.get("trip_replies") for rows in flags["full_story_flow_preview"]["read_receipts"].values()
                   for entry in rows if entry["event_id"] == JEONGSEON_ARRIVAL]
        require(replies == ([jeongseon["ticket"]] if jeongseon["ticket"] else []),
                f"{name}: lost or duplicated the trip before the ending")
    markers = {
        "job": ("has_job", "arc_first_job_week_seen"),
        "startup": ("startup_founded", "startup_joined", "startup_launched", "joined_startup"),
        "daeun": ("daeun_romance_started", "daeun_married"),
        "jiyeon": ("jiyeon_romance_started", "jiyeon_lovers_acknowledged"),
        "father_alive": ("father_crisis_stabilized",),
        "father_passed": ("father_passed",),
    }
    for label, keys in markers.items():
        if any(flags.get(k) for k in keys):
            evidence.add(label)
    require(not {"father_alive", "father_passed"}.issubset(evidence),
            f"{name}: contradictory father outcome")
    return {"seed": profile["seed"], "policy": fingerprint(profile),
            "weeks": weeks, "decisions": fingerprint(choices),
            "ending": final["ending_id"], "observed": sorted(evidence), **({"terminal": terminal} if terminal else {})}


def compare(reference, candidate, *, duration=WEEKS):
    require(set(reference) == set(candidate), "missing or extra route")
    for name, prior in reference.items():
        new = candidate[name]
        require(len(prior["weeks"]) == len(new["weeks"]) == duration, f"{name}: missing week")
        for w, (a, b) in enumerate(zip(prior["weeks"], new["weeks"]), 1):
            require(a == b, f"{name} W{w}: {a!r} -> {b!r}")
        require(prior.get("terminal", []) == new.get("terminal", []), f"{name}: terminal story changed")
        for key in ("seed", "policy", "decisions", "ending", "observed"):
            require(prior[key] == new[key], f"{name}: {key} changed")


def coverage(routes):
    required = {"job", "investment", "gambling", "startup", "daeun", "jiyeon",
                "father_alive", "father_passed"}
    seen = set().union(*(r["observed"] for r in routes.values()))
    require(not required - seen, f"unobserved routes: {sorted(required - seen)}")
    require(len({fingerprint(r["weeks"]) for r in routes.values()}) >= 10,
            "need at least ten distinct 240-week routes")


def profiles_for(reference):
    source = {p["id"]: p for p in load(policy.PROFILES)["profiles"]}
    result = []
    for name, rule in reference["cases"].items():
        require(name.isascii() and name.replace("_", "").isalnum(), f"bad profile id: {name}")
        row = source[rule["base"]].copy()
        row["id"] = name
        for field, value in rule.items():
            if field == "choice_policy":
                row[field] = {**row[field], **value}
            elif field != "base":
                row[field] = value
        result.append(row)
    return result


def validate_reference(reference, profiles):
    require(reference["fps"] == FPS and len(reference["commit"]) == 40, "baseline identity missing")
    routes = reference["routes"]
    require(set(routes) == {p["id"] for p in profiles}, "profile set changed")
    for p in profiles:
        record = routes[p["id"]]
        require(record["policy"] == fingerprint(p) and p["seed"] == record["seed"],
                f"{p['id']}: policy or seed changed")
        require(len(record["weeks"]) == WEEKS and all(
            isinstance(ids, list) and all(isinstance(k, str) and k for k in ids)
            for ids in record["weeks"]), "malformed reference week")
        require(record["ending"] and len(record["decisions"]) == 64, "incomplete reference")
    coverage(routes)
    years = set()
    for key, save in reference["saves"].items():
        week, event = key.split("-", 1)
        w = int(week)
        years.add((w - 1) // 48)
        require(1 <= w <= WEEKS and event in routes["romance_jiyeon_s01"]["weeks"][w - 1]
                and len(save["sha256"]) == 64 and len(save["choices"]) >= 2
                and len(set(save["choices"])) == len(save["choices"]),
                f"invalid original slot: {key}")
    require(years == set(range(5)), "need original saves from all five years")


def store_campaign(original):
    """An authored episode changed the choices, and thus later policy draws.

    Keep the migration record and its old saves intact. Check every changed
    week explicitly, including empty weeks and repeated entries. Run the
    shorter burnout case in addition to a full campaign of at least 12.
    """
    import copy
    data = load(HERE / "story_order_store.json")
    require(data["parent"] == fingerprint(original), "wrong pre-store reference")
    cases = {}
    for name, extra in data["additional"].items():
        require(name not in original["cases"], "cannot replace an original policy")
        cases[name] = copy.deepcopy(original["cases"][extra["case"]])
        cases[name]["choice_policy"]["keyword_weights"][extra["prefer"]] = 10000
    cases.update(original["cases"])
    profiles = profiles_for({"cases": cases})
    baseline = original["routes"]
    routes = {}
    for profile in profiles:
        name = profile["id"]
        patch = data["routes"][name]
        parent = data["additional"].get(name, {}).get("case", name)
        prior = baseline[parent]
        weeks = prior["weeks"][:patch.get("last_week", WEEKS)]
        require(0 < len(weeks) == patch.get("last_week", WEEKS), f"{name}: invalid length")
        for number, ids in patch["weeks"].items():
            week = int(number)
            require(1 <= week <= len(weeks) and str(week) == number and
                    isinstance(ids, list) and all(isinstance(i, str) and i for i in ids)
                    and weeks[week - 1] != ids, f"{name}: invalid change at {week}")
            weeks[week - 1] = ids
        entries = [item for group in weeks for item in group]
        require(entries.count("ep4_tuna") == 1 and "arc_daeun_01_meet" not in entries
                and "arc_daeun_02_regular" not in entries, f"{name}: duplicated meeting")
        require(entries.count("ep4_envelope") == entries.count("ep4_silence")
                and all(36 <= w <= 40 for w, ids in enumerate(weeks, 1) if "ep4_envelope" in ids),
                f"{name}: autumn reunion drift")
        meeting = next(w for w, ids in enumerate(prior["weeks"]) if "arc_daeun_01_meet" in ids)
        require(weeks[:meeting] == prior["weeks"][:meeting] and "ep4_tuna" in weeks[meeting],
                f"{name}: changed events before the new episode")
        routes[name] = dict(seed=prior["seed"], policy=fingerprint(profile), weeks=weeks,
                            decisions=patch["decisions"], ending=patch["ending"],
                            observed=patch["observed"])
        require(len(patch["decisions"]) == 64 and patch["ending"], f"{name}: missing outcome")
    require(set(routes) == set(data["routes"]), "store case set changed")
    full = {n: record for n, record in routes.items() if len(record["weeks"]) == WEEKS}
    require(len(full) >= len(baseline), "cannot trade a 240-week route for a short run")
    coverage(full)
    return dict(original, cases=cases, routes=routes), profiles


def room_campaign(reference):
    """Only visitors drew another tie-breaker when the fee became optional.

    Do not touch the migration or convenience-store records. A changed scene
    before or during the visit, even on a patched path, must still fail.
    """
    import copy
    data = load(HERE / "story_order_room.json")
    routes = copy.deepcopy(reference["routes"])
    require(data["parent"] == fingerprint(routes), "wrong pre-viewing reference")
    for name, patch in data["routes"].items():
        prior = routes[name]
        visits = [w for w, ids in enumerate(prior["weeks"], 1) if "arc_y1_room_viewing" in ids]
        require(visits == [33] and len(prior["weeks"]) == WEEKS, f"{name}: not a viewing route")
        require(set(patch) == {"weeks", "decisions", "ending", "observed"} and
                len(patch["decisions"]) == 64 and patch["decisions"] != prior["decisions"] and
                patch["ending"], f"{name}: invalid viewing outcome")
        for number, ids in patch["weeks"].items():
            week = int(number)
            require(visits[0] < week <= WEEKS and str(week) == number and
                    isinstance(ids, list) and all(isinstance(i, str) and i for i in ids)
                    and "arc_y1_room_viewing" not in ids and ids != prior["weeks"][week - 1],
                    f"{name}: invalid post-viewing week {number}")
            prior["weeks"][week - 1] = ids
        for field in ("decisions", "ending", "observed"):
            prior[field] = patch[field]
    coverage({k: v for k, v in routes.items() if len(v["weeks"]) == WEEKS})
    return dict(reference, routes=routes)


def reunion_campaign(reference, data):
    """Story edits only. Keep the earlier schedules and run inputs immutable.

    The locker predates this episode. The last build with the locker and
    without the reunion supplies an independent W1–50 scene commitment.
    Only the decision at the reunion itself may change within that prefix.
    """
    from copy import deepcopy
    routes = deepcopy(reference["routes"])
    require(data["parent"] == fingerprint(routes) and set(data["routes"]) == set(routes),
            "wrong reference or route set before the first train")
    require(data["before_reunion"] == "533746d855f24f58896e14b3da7ddb93c6fcdd69"
            and data["commit"] == "0064384cafffc85b093e1e01cca5f365ffef32c5",
            "unrecognized episode recordings")
    for name, patch in data["routes"].items():
        route = routes[name]
        weeks = route["weeks"]
        limit = patch.get("length", len(weeks))
        fields = {"weeks", "through_50", "through_49_choices", "reunion_picks"}
        require(fields <= patch.keys() <= fields | {"decisions", "ending", "observed", "length"}
                and type(limit) is int and (limit == WEEKS or
                     (limit == 170 and name in {"firm_job", "firm_water"})),
                f"{name}: invalid first-train outcome")
        require("arc_temptation_01" in weeks[3], f"{name}: missing January decision")
        del weeks[limit:]
        weeks.extend([None] * (limit - len(weeks)))
        for key, ids in patch["weeks"].items():
            w = int(key)
            require(4 < w <= limit and str(w) == key and isinstance(ids, list)
                    and all(type(item) is str and item for item in ids) and weeks[w-1] != ids,
                    f"{name}: invalid story edit at W{key}")
            weeks[w-1] = ids
        require(None not in weeks and patch["through_50"] == fingerprint(weeks[:50])
                and "arc_jaehyuk_01_reunion" in weeks[49],
                f"{name}: changed a scene before the reunion")
        for field in ("decisions", "ending", "observed"):
            if field in patch:
                route[field] = patch[field]
        picks = patch["reunion_picks"]
        require(isinstance(picks, str) and len(picks) == 5 and set(picks) <= {"0", "1"},
                f"{name}: invalid reunion replies")
        require(len(route["decisions"]) == len(patch["through_49_choices"]) == 64
                and route["ending"] and (limit == WEEKS or route["ending"] == "burnout"),
                f"{name}: incomplete reunion path")
    full = {k: v for k, v in routes.items() if len(v["weeks"]) == WEEKS}
    require(len(full) >= 13, "lost complete campaigns")
    coverage(full)
    return dict(reference, routes=routes, reunion=data["routes"])


def check_reunion_controls(reference, data):
    from copy import deepcopy
    name = "firm_walk"
    for edit in ({"weeks": {"2": []}}, {"weeks": {"49": ["unexpected"]}},
                 {"length": 170}, {"seed": 0}, {"through_50": ""}, {"reunion_picks": "0012"}):
        bad = deepcopy(data)
        bad["routes"][name].update(edit)
        try:
            reunion_campaign(reference, bad)
        except ValueError:
            continue
        raise ValueError("accepted a mutated episode record")


def check_fee_receipts(name, fee, choices, receipts):
    week = fee["start"]
    prior = [row for row in choices if row[0] < week]
    require(fingerprint(prior) == fee["prior_choices"], f"{name}: changed decisions before W{week}")
    invited = any(step == "arc_y1_jaehyuk_photo_reply" and index == 0
                  for _, step, index in prior)
    require(week == (58 if invited else 57), f"{name}: displaced the W57 invitation")
    expected = [(step, int(k), amounts[int(k)]) for step, k, amounts in
                zip(FEE_STEPS, fee["picks"], FEE_CASH)]
    actual = [(e["event_id"], e["choice_index"], e.get("choice_cash", 0)) for e in receipts]
    require(actual == expected, f"{name}: fee, guest, taxi or transfer mismatch W{week}")


def fee_campaign(reference, data):
    """A separate story addition, never a re-recording of a schedule migration.

    An office invitation takes precedence, even when the player passes on it.
    That leaves W57 empty in those recordings. Check the actual reply too.
    """
    from copy import deepcopy
    routes = deepcopy(reference["routes"])
    require(data["parent"] == fingerprint(routes) and set(data["routes"]) == set(routes)
            and data["before_fee"] == "43e2d88cc57be8b427f8b138ad9b19011b960a29"
            and data["commit"] == "9ee7ddf303c6c7ff905b45e55f01bff409c84bcc",
            "wrong pre-invoice routes or episode recordings")
    for name, patch in data["routes"].items():
        route = routes[name]
        weeks = route["weeks"]
        start = patch["start"]
        fields = {"weeks", "start", "prior_choices", "picks", "net", "decisions"}
        require(fields <= patch.keys() <= fields | {"length", "ending", "observed"}
                and type(start) is int and start in (57, 58) and len(patch["prior_choices"]) == 64,
                f"{name}: invalid office appointment")
        picks = patch["picks"]
        require(isinstance(picks, str) and len(picks) == len(FEE_STEPS)
                and all(k in "012" and int(k) < len(row) for k, row in zip(picks, FEE_CASH))
                and sum(row[int(k)] for k, row in zip(picks, FEE_CASH)) == patch["net"],
                f"{name}: invalid fee decisions")
        limit = 175 if name in {"firm_water", "firm_job"} else WEEKS
        require(patch.get("length", len(weeks)) == limit and len(weeks) <= limit,
                f"{name}: unexpected final settlement")
        weeks.extend([None] * (limit - len(weeks)))
        for key, ids in patch["weeks"].items():
            w = int(key)
            require(start <= w <= limit and str(w) == key and isinstance(ids, list)
                    and all(type(item) is str and item for item in ids) and weeks[w-1] != ids,
                    f"{name}: invalid edit at W{key}")
            weeks[w-1] = ids
        require(None not in weeks and weeks[start-1] == FEE_STEPS
                and [i for week in weeks for i in week if i in FEE_STEPS] == FEE_STEPS,
                f"{name}: missing, split or duplicate invoice")
        for followup in ("arc_jiyeon_01_crash", "arc_father_medication", "arc_jaehyuk_01b_real_face"):
            require(sum(ids.count(followup) for ids in weeks[start:61]) == 1,
                    f"{name}: lost or repeated {followup} after the invoice")
        for field in ("decisions", "ending", "observed"):
            if field in patch:
                route[field] = patch[field]
        require(len(route["decisions"]) == 64 and route["ending"]
                and (limit == WEEKS or route["ending"] == "burnout"), f"{name}: wrong outcome")
    full = {k: v for k, v in routes.items() if len(v["weeks"]) == WEEKS}
    require(len(full) >= 13, "lost complete campaigns")
    coverage(full)
    return dict(reference, routes=routes, fee=data["routes"])


def check_fee_controls(reference, data):
    from copy import deepcopy
    for edit in ({"weeks": {"56": []}}, {"weeks": {"57": FEE_STEPS * 2}}, {"length": 175},
                 {"net": 0}, {"seed": 0}, {"start": 58}, {"picks": "00112"}):
        bad = deepcopy(data)
        bad["routes"]["firm_walk"].update(edit)
        try:
            fee_campaign(reference, bad)
        except ValueError:
            continue
        raise ValueError("accepted a mutated fee record")


CHASE = "gamble_chase_job"
REST_WARNING = [166, "drama_burnout_warning"]
TWENTY_PREFIX = "arc_y2_twenty_"
TWENTY_AMOUNTS = {
    "signal": (100000, 100000), "receipt": (-63000, -63000),
    "message": (-37000, -37000), "bus": (-37000, 0, 0),
    "menu": (-6000, 0), "timer": (0, 0), "goodbye": (0, 0),
}


def rest_profile(profiles):
    """Same seed and loss-chasing strategy, with a preference for two days off."""
    from copy import deepcopy
    case = deepcopy(next(p for p in profiles if p["id"] == CHASE))
    case["choice_policy"]["keyword_weights"]["이틀 쉬면서"] = 5.0
    return case


def check_twenty_path(name, receipts, weeks):
    """Prove both the actual cash and how the second encounter was earned."""
    require(isinstance(receipts, list) and len(receipts) in (3, 6), f"{name}: missing Jiyeon replies")
    for row in receipts:
        require(isinstance(row, list) and len(row) == 4, f"{name}: broken receipt")
        week, step, pick, delta = row
        require(type(week) is int and step in TWENTY_AMOUNTS and type(pick) is int and
                0 <= pick < len(TWENTY_AMOUNTS[step]) and type(delta) is int and
                TWENTY_AMOUNTS[step][pick] == delta, f"{name}: malformed payment for {step}")
    inflated = receipts[1][2] == 1
    meal_week = 74 if inflated else 63
    meal = not inflated or receipts[2][2] != 1
    itinerary = [(63, "signal"), (63, "receipt"), (meal_week, "bus" if inflated else "message")]
    if meal:
        itinerary.extend((meal_week, step) for step in ("menu", "timer", "goodbye"))
    require([(w, step) for w, step, _, _ in receipts] == itinerary,
            f"{name}: missing or repeated transfer, appointment or meal")
    actual = [(w, event[len(TWENTY_PREFIX):]) for w, ids in enumerate(weeks, 1)
              for event in ids if event.startswith(TWENTY_PREFIX)]
    require(actual == itinerary, f"{name}: different Jiyeon scene order")
    table = [w for w, ids in enumerate(weeks, 1) for event in ids if event == "arc_y1_jiyeon_last_table"]
    require(table == ([meal_week + 1] if meal else []), f"{name}: incorrect next Friday")
    excluded = {"arc_jiyeon_01_crash", "arc_jiyeon_02_store", "arc_y1_jiyeon_second_crossing",
                "arc_y1_jiyeon_relationship_reentry"}
    if not meal:
        excluded.update(("arc_opp_jiyeon_bunyang", "arc_jiyeon_03_offer"))
    require(not excluded.intersection(event for week in weeks for event in week),
            f"{name}: old accident or unearned invitation")


def twenty_campaign(reference, data):
    """Layer the new episode only after the first replaced accident, never before it."""
    from copy import deepcopy
    routes = deepcopy(reference["routes"])
    require(data["parent"] == fingerprint(routes) and set(data["routes"]) == set(routes) and
            data["before_twenty"] == "c8b374673e97ed3374dc997dd5ab76b705248912" and
            data["commit"] == "375024fac658380c5c764677d01730d9bdf74d13",
            "wrong pre-episode routes or twenty-minute recordings")
    for name, patch in data["routes"].items():
        route = routes[name]
        weeks = route["weeks"]
        required = {"start", "prior_choices", "receipts", "weeks", "decisions"}
        require(required <= patch.keys() <= required | {"length", "ending", "observed", "terminal"}
                and len(patch["prior_choices"]) == 64 and len(patch["decisions"]) == 64,
                f"{name}: invalid episode records")
        start = patch["start"]
        require([w for w, ids in enumerate(weeks, 1) if "arc_jiyeon_01_crash" in ids] == [start]
                and start in (58, 59), f"{name}: missing original accident")
        length = patch.get("length", len(weeks))
        require(length == {CHASE: 170, "firm_job": 173, "firm_water": 173}.get(name, WEEKS),
                f"{name}: different last settlement")
        del weeks[length:]
        for key, ids in patch["weeks"].items():
            w = int(key)
            require(start <= w <= length and key == str(w) and isinstance(ids, list)
                    and all(type(i) is str and i for i in ids) and ids != weeks[w - 1],
                    f"{name}: invalid W{key} change")
            weeks[w - 1] = ids
        for key in ("decisions", "ending", "observed", "terminal"):
            if key in patch:
                route[key] = patch[key]
        if length < WEEKS:
            # The two founders take a phone call on their last Monday. The
            # gambler collapses before the first story of the unsettled week.
            terminal = [] if name == CHASE else [
                "arc_father_call_on_ktx_number", "arc_y4_father_call_answered_on_ktx", "work_burnout_monday"]
            require(route["ending"] == "burnout" and route.get("terminal", []) == terminal,
                    f"{name}: unexpected unclosed week")
        else:
            require(route["ending"] and not route.get("terminal"), f"{name}: extra terminal events")
        check_twenty_path(name, patch["receipts"], weeks)
    full = {k: r for k, r in routes.items() if len(r["weeks"]) == WEEKS}
    require(len(full) == 12, "missing full-length episode route")
    coverage(full)
    paired = data["rest"]
    require(len(paired["after_warning"]) == WEEKS - REST_WARNING[0] and
            paired["ending"] == "career_climber" and "gambling" in paired["observed"],
            "missing recovery route")
    recovery = dict(routes[CHASE], weeks=routes[CHASE]["weeks"][:REST_WARNING[0]] + paired["after_warning"])
    for key in ("policy", "decisions", "ending", "observed"):
        recovery[key] = paired[key]
    coverage({**full, "chase_rest": recovery})
    return dict(reference, routes=routes, twenty=data["routes"], rest=recovery)


def monday_campaign(reference):
    """Apply the W148 overtime refusal cost change after checking all episode fixtures."""
    from copy import deepcopy
    # Pin both pre-change records. Only these two founders reached the later
    # warning threshold on different dates after keeping the extra three HP.
    signatures = {
        "firm_job": (
            "a24e7a977d67e4c7d6692a5b7d7f030c25f98fe7a710d8bad8af841bb2450448",
            "f1579087fdd80b88d454aa5f7fba6f1928387d771839f697bf856dae5c8929ac"),
        "firm_water": (
            "b46db1d81114b1f2bfe7208a27d30e4e4c74fca4371f14f864c3c7e0a1526b9c",
            "a818eaba410c884003355674efa6c7fffcb4d45c4713418233f09f6487655bfa"),
    }
    routes = deepcopy(reference["routes"])
    for name, (before, replies) in signatures.items():
        record = routes[name]
        require(fingerprint(record) == before, f"{name}: changed pre-rest route")
        weeks = record["weeks"]
        weeks[165] = ["callback_showed_room_parents_echo"]
        weeks[170:] = [
            ["health_burnout_signal"], ["arc_y4_first_room"], ["callback_honest_comparison_echo"],
            ["arc_father_call_on_ktx_number", "arc_y4_father_call_answered_on_ktx"],
            ["arc_daeun_wedding_prep"], [], ["arc_y4_borrowed_name"], [],
        ]
        # Burnout now occurs before W179's first scene. No unclosed choices.
        del record["terminal"]
        record["decisions"] = replies
    return dict(reference, routes=routes)


def check_monday_controls(previous, reference):
    from copy import deepcopy
    bad = deepcopy(previous)
    bad["routes"]["firm_job"]["weeks"][147].clear()
    try:
        monday_campaign(bad)
    except ValueError:
        pass
    else:
        raise ValueError("accepted missing overtime choice")
    expected = reference["routes"]["firm_water"]
    require(len(expected["weeks"]) == 178 and expected["ending"] == "burnout"
            and "terminal" not in expected and expected["weeks"][170] == ["health_burnout_signal"],
            "missing delayed exhaustion")
    bad = deepcopy(expected)
    bad["terminal"] = ["work_burnout_monday"]
    try:
        compare({"founder": expected}, {"founder": bad}, duration=178)
    except ValueError:
        return
    raise ValueError("accepted duplicate refusal on a terminal week")


def check_twenty_controls(reference, data):
    from copy import deepcopy
    for mutate in (
        lambda r: r["receipts"][1].__setitem__(3, -80000),
        lambda r: r["receipts"][0].__setitem__(0, 62),
        lambda r: r["receipts"].pop(),
        lambda r: r["receipts"].append(r["receipts"][0]),
        lambda r: r["weeks"].__setitem__("57", []),
        lambda r: r["weeks"].__setitem__("64", ["arc_y1_jiyeon_last_table"]),
        lambda r: r["weeks"].__setitem__("75", ["arc_opp_jiyeon_bunyang"]),
    ):
        bad = deepcopy(data)
        mutate(bad["routes"]["firm_walk"])
        try:
            twenty_campaign(reference, bad)
        except ValueError:
            continue
        raise ValueError("accepted a broken appointment or payment")
    expected = twenty_campaign(reference, data)["routes"]["firm_water"]
    bad = deepcopy(expected)
    bad["terminal"].pop(0)
    try:
        compare({"trial": expected}, {"trial": bad}, duration=len(expected["weeks"]))
    except ValueError:
        return
    raise ValueError("ignored a lost choice on an unsettled week")


JEONGSEON_DECISION = "arc_sangchul_casino_decision"
JEONGSEON_ARRIVAL = "arc_sangchul_casino_arrival"


def check_jeongseon(name, record, choices, after):
    """One decision for declining, one more for returning. No stake on the trip."""
    require(fingerprint([x for x in choices if x[0] < 76]) == record["prior_choices"],
            f"{name}: different choices before Jeongseon")
    path = record["ticket"]
    # Preserve the real text message choice in the input trace. The old
    # arrival's sole authored result stays in slot 0 for saved games.
    stored = [[JEONGSEON_DECISION, int(not path)]]
    selected = stored.copy()
    if path:
        stored.append([JEONGSEON_ARRIVAL, 0])
        selected.append([JEONGSEON_ARRIVAL, int(path[-1])])
    flags = after["flags"]
    receipts = flags["full_story_flow_preview"]["read_receipts"]
    closed = [r for rows in receipts.values() for r in rows if r["turn"] == 76 and
              r["event_id"] in (JEONGSEON_DECISION, JEONGSEON_ARRIVAL)]
    log = [r for r in after["event_log"] if r.get("turn") == 76 and
           r["event_id"] in (JEONGSEON_DECISION, JEONGSEON_ARRIVAL)]
    require([x[1:] for x in choices if x[0] == 76] == selected and
            all([[r["event_id"], r["choice_index"]] for r in entries] == stored for entries in (log, closed)),
            f"{name}: replayed or missed the invitation")
    require(log[0].get("trip_replies") == "" and not log[0].get("choice_cash") and
            flags.get("arc_sangchul_casino_seen") and bool(flags.get("casino_arrived")) == bool(path) and
            bool(flags.get("casino_club_introduced")) == bool(path),
            f"{name}: wrong invitation or access")
    if not path:
        require(flags.get("declined_casino_week") == 76, f"{name}: lost the declined trip")
        return
    require(log[1].get("trip_replies") == closed[1].get("trip_replies") == path and
            log[1].get("choice_cash") == record["cash"] and
            bool(flags.get("casino_set_limit")) == (path[0] == "0") and
            bool(flags.get("casino_chips_loaded")) == (path[0] == "1"),
            f"{name}: changed a trip answer, the receipt or the payment")


def jeongseon_campaign(reference, data):
    """Keep the pre-trip routes intact. Riders answer the cashier once inside the trip."""
    from copy import deepcopy
    require(data["parent"] == fingerprint(reference["routes"]) and
            data["prior_rest"] == fingerprint(reference["rest"]) and
            data["parent"] == "f81381525868ad267bc534467c0463d2e6bac4950273a16a9f15492ee3e2e1a1" and
            set(data["routes"]) == set(reference["routes"]), "wrong pre-trip recordings")
    routes = deepcopy(reference["routes"])
    rest = deepcopy(reference["rest"])
    for name, route in [*routes.items(), ("rest", rest)]:
        patch = data["rest"] if name == "rest" else data["routes"][name]
        weeks = route["weeks"]
        ride = JEONGSEON_ARRIVAL in weeks[75]
        ticket = patch["ticket"]
        require(type(ticket) is str and ride == bool(ticket) and len(patch["prior_choices"]) == 64 and
                len(patch["decisions"]) == 64 and
                (not ride or (len(ticket) == 5 and all(d in options for d, options in
                    zip(ticket, ("012", "01", "012", "01", "01"))))),
                f"{name}: missing or invalid return ticket")
        require(patch["cash"] == ((-58000, -28000, -8000)[int(ticket[2])] if ride else 0),
                f"{name}: incorrect Jeongseon charge")
        require(patch["weeks"].get("76") == [JEONGSEON_DECISION] + ([JEONGSEON_ARRIVAL] if ride else []) and
                (ride or set(patch["weeks"]) == {"76"}), f"{name}: different invitation")
        for key, ids in patch["weeks"].items():
            w = int(key)
            require(key == str(w) and (w == 76 or 78 <= w <= len(weeks)) and
                    type(ids) is list and all(type(i) is str and i for i in ids) and ids != weeks[w - 1],
                    f"{name}: unsafe change at W{key}")
            weeks[w - 1] = ids
        require(not any(i.startswith("arc_sangchul_casino_") or i == "casino_chip_exchange"
                        for week in weeks[76:] for i in week), f"{name}: repeated the invitation or cashier")
        # The two exhausted founders used to run out of health before
        # Monday's first choice. No second shuttle means a different set of
        # later decisions. They now open W179 with 3 HP and push on (-4).
        # Require *that* scene exactly once, never an extra week or a refusal.
        if name in ("firm_water", "firm_job"):
            require(ride and len(weeks) == 178 and route["ending"] == "burnout"
                    and "terminal" not in route and not patch.keys() & {"ending", "observed"}
                    and weeks[148] == ["work_burnout_monday"]
                    and weeks[170] == ["health_burnout_signal"]
                    and weeks[173] == ["arc_father_call_on_ktx_number", "arc_y4_father_call_answered_on_ktx"]
                    and patch.get("terminal") == ["work_burnout_monday"],
                    f"{name}: changed exhaustion or the family call")
            route["terminal"] = patch["terminal"]
        else:
            require("terminal" not in patch, f"{name}: unexpected terminal scene")
        require({"ticket", "prior_choices", "cash", "weeks", "decisions"} <= patch.keys() <=
                {"ticket", "prior_choices", "cash", "weeks", "decisions", "ending", "observed", "terminal"} and
                (ride or not (patch.keys() & {"ending", "observed"})), f"{name}: unrelated outcome change")
        for field in ("decisions", "ending", "observed"):
            if field in patch:
                route[field] = patch[field]
    full = {k: r for k, r in routes.items() if len(r["weeks"]) == WEEKS}
    require(len(full) == 12 and len(rest["weeks"]) == WEEKS and
            sum(bool(x["ticket"]) for x in data["routes"].values()) == 9,
            "missing played trip or full route")
    coverage(full)
    coverage({**full, "chase_rest": rest})
    require([name for name in routes if routes[name]["ending"] != reference["routes"][name]["ending"]]
            == ["people_s03"] and routes["people_s03"]["ending"] == "with_daeun",
            "unexpected ending change after the trip")
    require(fingerprint(data) == "eeee7122f93f1a45b0a8bbb3081d7a7f883c655ce825292a8d85351638ef26d0", "unreviewed trip recording")
    return dict(reference, routes=routes, rest=rest, jeongseon=data)


def check_jeongseon_controls(reference, data):
    from copy import deepcopy
    for terminal in ([], ["work_burnout_monday"] * 2):
        wrong = deepcopy(data)
        wrong["routes"]["firm_water"]["terminal"] = terminal
        try:
            jeongseon_campaign(reference, wrong)
        except ValueError as error:
            require("changed exhaustion" in str(error), "unexpected exhaustion control failure")
            continue
        raise ValueError("accepted a missing or repeated final Monday")
    for field, value in (("ticket", ""), ("ticket", "00900"), ("cash", 0)):
        wrong = deepcopy(data)
        wrong["routes"]["firm_walk"][field] = value
        try:
            jeongseon_campaign(reference, wrong)
        except ValueError as error:
            require("ticket" in str(error) or "charge" in str(error), "unexpected trip control failure")
            continue
        raise ValueError("accepted an impossible trip")


AUTUMN_PREFIX = "arc_y2_autumn_"
AUTUMN_WARNING = [171, "drama_burnout_warning"]
ACQUISITIONS = ("firm_water", "firm_job")


def autumn_visits(name, rows):
    """One receipt per scene, including the parcel that has no question."""
    by_id = {}
    for week, step, reply, cash in rows:
        require(type(week) is int and step not in by_id and type(reply) is str
                and set(reply) <= set("01") and type(cash) is int,
                f"{name}: malformed autumn receipt")
        by_id[step] = reply
    store, stall, exam = (by_id.get(key, "") for key in ("store", "stall", "exam"))
    stayed = len(store) == 5
    daeun = stayed and stall.endswith("0")
    expected = []
    if store:
        require((stayed and store[3] == "0") or (len(store) == 4 and store[3] == "1"),
                f"{name}: wrong number of answers at the store")
        expected.append((81, "store", len(store)))
    if "hill" in by_id:
        expected.extend([(85, "hill", 3), (86, "guest", 1)])
    if stayed:
        expected.append((87, "stall", 2))
    if "hill" in by_id:
        expected.append((88, "exam", 1 if daeun else 2))
        if daeun or exam.endswith("1"):
            expected.append((92, "package", 0))
    require([(w, k, len(reply)) for w, k, reply, _ in rows] == expected,
            f"{name}: missing, repeated or incompatible meetings")
    for _, step, reply, cash in rows:
        costs = (0,)
        if step == "store":
            costs = (-18000 * int(reply[-1]),) if stayed else (-500, 0)
        elif step == "guest":
            costs = (-12000,)
        require(cash in costs, f"{name}: incorrect autumn charge")
    return daeun, len(exam) == 2 and exam.endswith("0")


def check_autumn_run(name, patch, rows, choices, final, *, sale_week=227):
    require(rows == patch["visits"], f"{name}: autumn payment or answer changed")
    if rows:
        require(fingerprint([c for c in choices if c[0] < rows[0][0]]) == patch["before"],
                f"{name}: changed a choice before the first new meeting")
    expected = [[w, AUTUMN_PREFIX + step, int(reply[-1:] or 0)] for w, step, reply, _ in rows]
    require([c for c in choices if c[1].startswith(AUTUMN_PREFIX)] == expected,
            f"{name}: incorrect final reply")
    # The general log can be truncated by year five. The permanent receipts
    # must still contain all the earlier replies, not just the final button.
    saved = [[e["turn"], e["event_id"], e["choice_index"], e.get("autumn_answers")]
             for events in final["flags"]["full_story_flow_preview"]["read_receipts"].values()
             for e in events if e["event_id"].startswith(AUTUMN_PREFIX)]
    require(sorted(saved) == [[w, AUTUMN_PREFIX + k, 0, r] for w, k, r, _ in rows],
            f"{name}: lost or duplicated a meeting before the ending")
    if rows and rows[0][1] == "store":
        bus = [c[2] for c in choices if c[1] == "ep4_bus" and c[0] <= 48]
        goal = [c[2] for c in choices if c[1] == "ep4_goal" and c[0] <= 48]
        require((bus in ([0], [1]) and not goal) or (bus == [2] and goal in ([0], [1])),
                f"{name}: missing the first year's agreement")
        if len(rows[0][2]) == 4:
            require(rows[0][3] == (0 if goal == [1] else -500),
                    f"{name}: coin returned without a promise or amount missing")
    if name in ACQUISITIONS and sale_week is not None:
        require(choices[-1] == [sale_week, "startup_acquisition_offer", 0],
                f"{name}: left without accepting the offer")


def autumn_campaign(reference, data):
    """Only patch weeks starting at a meeting the player actually attended."""
    from copy import deepcopy
    require(data["parent"] == fingerprint([reference["routes"], reference["rest"]]) and
            data["parent"] == "24120beef8e3526e09433477f8a9158766ec786d9fd8a1085bc7d52c9cb23157" and set(data["routes"]) == set(reference["routes"]),
            "wrong pre-autumn recordings")
    routes, rest = deepcopy(reference["routes"]), deepcopy(reference["rest"])
    for name, route in [*routes.items(), ("rest", rest)]:
        patch = data["rest"] if name == "rest" else data["routes"][name]
        visits = patch["visits"]
        autumn_visits(name, visits)
        if not visits:
            require(patch == {"visits": []}, f"{name}: patched a route without a new scene")
            continue
        proposed = patch["weeks"]
        start = visits[0][0]
        duration = 226 if name in ACQUISITIONS else 187 if name == CHASE else WEEKS
        weeks = route["weeks"]
        require(len(weeks) <= duration and str(start) in proposed,
                f"{name}: lost weeks or missing first scene")
        weeks.extend([None] * (duration - len(weeks)))
        for key, entries in proposed.items():
            w = int(key)
            require(str(w) == key and start <= w <= duration and isinstance(entries, list)
                    and all(isinstance(i, str) and i for i in entries) and weeks[w - 1] != entries,
                    f"{name}: unrelated or invalid week {key}")
            weeks[w - 1] = entries
        require(None not in weeks and
                [(w, eid) for w, events in enumerate(weeks, 1) for eid in events if eid.startswith(AUTUMN_PREFIX)]
                == [(w, AUTUMN_PREFIX + step) for w, step, _, _ in visits],
                f"{name}: gaps or extra meetings")
        if name in ACQUISITIONS:
            require(route["terminal"] == ["work_burnout_monday"] and
                    patch["terminal"] == ["startup_acquisition_offer"] and patch["ending"] == "startup_exit",
                    f"{name}: changed the sale")
        elif name == CHASE:
            require(patch["terminal"] == ["arc_y4_father_crisis_stabilized"] and
                    patch["ending"] == "burnout", "missing last call before exhaustion")
        else:
            require("terminal" not in patch, f"{name}: unexpected early ending")
        for field in ("decisions", "observed", "ending", "terminal"):
            if field in patch:
                route[field] = patch[field]
    full = {name: route for name, route in routes.items() if len(route["weeks"]) == WEEKS}
    require(len(full) == 12 and len(rest["weeks"]) == WEEKS and
            data["rest"]["visits"] == data["routes"][CHASE]["visits"], "missing recovery control")
    coverage(full)
    require(fingerprint(data) == "bea3de00ef819b24f9a206155a72c4294d8d06ad00b6ceb1662087c74438dccf", "unreviewed autumn recordings")
    return dict(reference, routes=routes, rest=rest, autumn=data)


def check_autumn_controls(reference, data):
    from copy import deepcopy
    for name, change, reason in (
        ("firm_job", lambda p: p["weeks"].update({"80": ["unexpected"]}), "invalid week"),
        ("firm_job", lambda p: p["visits"].pop(), "incompatible"),
        ("firm_job", lambda p: p["visits"][4].__setitem__(2, "00"), "incompatible"),
        ("firm_job", lambda p: p["terminal"].clear(), "sale"),
        ("trade_index_job", lambda p: p.update(ending="bad"), "without a new scene"),
        (CHASE, lambda p: p["visits"][2].__setitem__(3, -24000), "charge"),
    ):
        wrong = deepcopy(data)
        change(wrong["routes"][name])
        try:
            autumn_campaign(reference, wrong)
        except ValueError as error:
            require(reason in str(error), f"unexpected autumn control failure: {error}")
            continue
        raise ValueError("accepted a broken meeting")

    # A deferred first-year reply cannot be charged, even if the visit,
    # all four replies and the saved record agree. Check both directions.
    store = AUTUMN_PREFIX + "store"
    receipt = {"turn": 81, "event_id": store, "choice_index": 0, "autumn_answers": "0001"}
    final = {"flags": {"full_story_flow_preview": {"read_receipts": {"81": [receipt]}}}}
    for answer, cash in ((1, 0), (0, -500)):
        prior = [[17, "ep4_bus", 2], [17, "ep4_goal", answer]]
        choices = prior + [[81, store, 1]]
        rows = [[81, "store", "0001", cash]]
        patch = {"visits": rows, "before": fingerprint(prior)}
        check_autumn_run("coin", patch, rows, choices, final)
        rows[0][3] = -500 - cash
        try:
            check_autumn_run("coin", patch, rows, choices, final)
        except ValueError as error:
            require("coin returned" in str(error), f"unexpected coin failure: {error}")
            continue
        raise ValueError("accepted a payment inconsistent with the first year")


def check_pair(chase, rest, warning=REST_WARNING):
    first = next(((a, b) for a, b in zip(chase, rest) if a != b), None)
    require(first == (warning + [1], warning + [2]),
            f"loss-chasing control first changed at {first}")


def visit_reference(reference, profiles, data):
    parent = fingerprint([reference["routes"], reference["rest"]])
    require(data["parent"] == parent == PARENT, "wrong pre-visit recordings")
    controls = recovery_cases(profiles, data["selections"])
    rows = data["campaigns"]
    require(set(rows) == set(reference["routes"]) | {"rest", *ALTERNATES}, "missing family visit")
    updated = dict(reference)
    updated["routes"] = {k: changed_route(k, r, rows[k]) for k, r in reference["routes"].items()}
    updated["rest"] = changed_route("rest", reference["rest"], rows["rest"])
    chase = updated["routes"][CHASE]
    require(updated["rest"]["weeks"] == chase["weeks"] and updated["rest"]["ending"] == chase["ending"]
            and rows["rest"]["visit"] == rows[CHASE]["visit"], "changed trip with no burnout warning")
    for name, case in controls.items():
        route = changed_route(name, reference["routes"][CHASE], rows[name])
        require(route["seed"] == case["seed"] and rows[name]["before"] == rows[CHASE]["before"],
                f"{name}: changed inputs before the family")
        updated[name] = dict(route, policy=fingerprint(case))
    require(fingerprint(data) == FAMILY_RECORDING, "unreviewed family recordings")
    return updated, controls


def verify(root, reference, profiles, family, controls):
    source = root / "profiles.json"
    require(load(source)["profiles"] == profiles, "inputs changed")
    commit = policy.git("rev-parse", "HEAD")
    friday = reference["deadline"]
    actual = {}
    chase, recovered = [], []
    for profile in profiles:
        name = profile["id"]
        length = len(reference["routes"][name]["weeks"])
        actual[name] = project(root / name, profile, source, commit, duration=length,
                               before_choices=reference["reunion"][name]["through_49_choices"],
                               reunion_picks=reference["reunion"][name]["reunion_picks"],
                               fee=reference["fee"][name], twenty=reference["twenty"][name],
                               jeongseon=reference["jeongseon"]["routes"][name],
                               autumn=reference["autumn"]["routes"][name],
                               family=family["campaigns"][name], deadline=friday[name],
                               weekend=reference["weekend"].get(name), arrival=reference["arrival"][name],
                               three=reference["three"][name], night=reference["night"][name], changwon=reference["changwon"][name],
                      first_day=reference["first_day"][name],
                      last_coin=reference["last_coin"][name], paired_choices=chase if name == CHASE else None)
    observations = root / "observed.json"
    if observations.exists():
        require(load(observations) == actual, "observations changed on disk")
    else:
        with observations.open("x", encoding="utf-8") as file:
            json.dump(actual, file, ensure_ascii=False, indent=2)
    full = {}
    for name, expected in reference["routes"].items():
        duration = len(expected["weeks"])
        compare({name: expected}, {name: actual[name]}, duration=duration)
        if duration == WEEKS:
            full[name] = actual[name]
        else:
            print(f"STORY_ORDER_SHORT_OK {name} weeks={duration} ending={expected['ending']}")
    coverage(full)
    rest = root / "rest"
    alt = rest_profile(profiles)
    require(load(rest / "profiles.json") == {"profiles": [alt]}, "recovery policy changed")
    other = project(rest / CHASE, alt, rest / "profiles.json", commit,
                    before_choices=reference["reunion"][CHASE]["through_49_choices"],
                    reunion_picks=reference["reunion"][CHASE]["reunion_picks"],
                    fee=reference["fee"][CHASE], twenty=reference["twenty"][CHASE],
                    jeongseon=reference["jeongseon"]["rest"],
                    autumn=reference["autumn"]["rest"], family=family["campaigns"]["rest"], deadline=friday["rest"],
                    paired_choices=recovered, arrival=reference["arrival"]["rest"], three=reference["three"]["rest"], night=reference["night"]["rest"], changwon=reference["changwon"]["rest"],
                      first_day=reference["first_day"]["rest"],
                      last_coin=reference["last_coin"]["rest"])
    require(chase == recovered and not any(c[1] == "drama_burnout_warning" for c in chase),
            "different replies where no warning was offered")
    compare({"chase_rest": reference["rest"]}, {"chase_rest": other})
    full["chase_rest"] = other
    choices, hp, endings = {}, {}, {}
    for side, case in controls.items():
        path = root / side
        source = path / "profiles.json"
        require(load(source) == {"profiles": [case]}, f"{side}: changed comparison inputs")
        expected = reference[side]
        length = len(expected["weeks"])
        choices[side], hp[side] = [], []
        run = project(path / CHASE, case, source, commit, duration=length,
                      before_choices=reference["reunion"][CHASE]["through_49_choices"],
                      reunion_picks=reference["reunion"][CHASE]["reunion_picks"],
                      fee=reference["fee"][CHASE], twenty=reference["twenty"][CHASE],
                      jeongseon=reference["jeongseon"]["routes"][CHASE],
                      autumn=reference["autumn"]["routes"][CHASE],
                      family=family["campaigns"][STRAIN.get(side, side)], deadline=friday[side],
                      health=hp[side], paired_choices=choices[side], arrival=reference["arrival"][side],
                      three=reference["three"][side], night=reference["night"][side], changwon=reference["changwon"][side],
                      first_day=reference["first_day"][side],
                      last_coin=reference["last_coin"][side])
        compare({side: expected}, {side: run}, duration=length)
        endings[side] = run["ending"]
        if length == WEEKS:
            full[side] = run
    check_first_day_recovery(reference, spring_selections(family["selections"]),
                             guest.previous_choices(reference, referral.prior_choices(reference, eight.prior_choices(reference, owner.prior_choices(reference, choices)))), hp, endings)
    require(len(full) == 18, "missing full runs including the recovery case")
    print("STORY_ORDER_PAIR_OK previous W166 and W217 splits checked, current W161 calls, both pairs finish W240")
    print(f"STORY_ORDER_OK {commit} runs={len(full)} weeks={len(full)*WEEKS} "
          f"entries={sum(len(ids) for r in full.values() for ids in r['weeks'])}")


def failure_annotation(error):
    # A failed job otherwise exposes only the exit code in the checks API.
    # Keep the message on one workflow-command line, even for engine errors.
    detail = str(error)[:1500].replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
    return f"::error title=Story order check::{detail}"


def self_test():
    from copy import deepcopy
    # Include repeats, a first-week follow-up, a blank week and a last-week chain.
    weeks = [["a", "b", "a"]] + [[] for _ in range(238)] + [["c", "d"]]
    ref = {"test": dict(weeks=weeks, decisions="fixed", seed=42, policy="plan",
                        ending="finish", observed=["job"])}
    compare(ref, deepcopy(ref))
    for mutation in (
        lambda x: x["weeks"][0].pop(),
        lambda x: x["weeks"].__setitem__(0, ["a", "a", "b"]),
        lambda x: x["weeks"][1].append(x["weeks"][0].pop()),
        lambda x: x["weeks"].pop(1),
        lambda x: x["weeks"][-1].reverse(),
        lambda x: x.update(seed=43),
        lambda x: x.update(decisions="other"),
        lambda x: x.update(ending="missing"),
        lambda x: x.update(observed=[]),
    ):
        candidate = deepcopy(ref)
        mutation(candidate["test"])
        try:
            compare(ref, candidate)
        except ValueError:
            continue
        raise ValueError("accepted a mutated route")
    require(failure_annotation("route W220: 10%\r\n::endgroup::") ==
            "::error title=Story order check::route W220: 10%25%0D%0A::endgroup::",
            "unsafe story order annotation")
    test_trace_formats()
    print("STORY_ORDER_SELF_TEST_OK controls=9 episode_controls=6 autumn_controls=8 family_controls=10 friday_controls=6 weekend_controls=7 spring_controls=4 guarantor_controls=9 arrival_controls=9 three_controls=9 night_controls=7 changwon_controls=5 first_day_controls=4 last_coin_controls=5 first_guest_controls=5 birthday_controls=5 referral_controls=5 eight_controls=8 owner_controls=6 traces=6")


def test_trace_formats():
    from tempfile import TemporaryDirectory

    payload = '{"week":1,"event":"약속"}\n'.encode() * 2
    with TemporaryDirectory() as tmp:
        folder = Path(tmp)
        for suffix, codec in (("gz", gzip), ("xz", lzma)):
            raw = codec.compress(payload)
            (folder / f"{suffix}.jsonl.{suffix}").write_bytes(raw)
            (folder / f"both.jsonl.{suffix}").write_bytes(raw)
            with open_trace(folder, suffix) as stream:
                require(list(stream) == payload.splitlines(keepends=True), "trace bytes changed")
            (folder / f"short_{suffix}.jsonl.{suffix}").write_bytes(raw[:-1])
        for name in ("missing", "both", "short_gz", "short_xz"):
            try:
                with open_trace(folder, name) as stream:
                    stream.read()
            except (ValueError, EOFError, lzma.LZMAError, gzip.BadGzipFile):
                continue
            raise ValueError(f"accepted missing, duplicate or truncated trace: {name}")


def restore(saves, slots, output, *, ordinal=0, language="ko"):
    output.mkdir(parents=True)
    for label, expected in slots.items():
        week, event = label.split("-", 1)
        require(Path(label).name == label, "invalid slot name")
        src = saves / (label + ".save")
        dst = output / label
        dst.mkdir()
        for name in ("home", "data", "config", "cache"):
            (dst / name).mkdir()
        original = hashlib.sha256(src.read_bytes()).hexdigest()
        require(original == expected["sha256"], f"{label}: wrong source save")
        env = dict(os.environ, HOME=str(dst / "home"), XDG_CACHE_HOME=str(dst / "cache"),
                   XDG_DATA_HOME=str(dst / "data"), XDG_CONFIG_HOME=str(dst / "config"),
                   STORY_NAMEPLATE_QA_NAMESPACE="GangnamDream_StoryNameplateQA_" + secrets.token_hex(16),
                   ROMANCE_SOURCE_SAVE=str(src.resolve()), ROMANCE_PROFILE="romance_jiyeon_s01",
                   ROMANCE_PICK=str(ordinal), ROMANCE_LANGUAGE=language)
        env.pop("STORY_ORDER_JIYEON", None)
        if "watch" in expected:
            env["STORY_ORDER_JIYEON"] = ",".join(expected["watch"])
        command = [env.get("GODOT", "godot"), "--headless", "--fixed-fps", str(FPS),
                   "--path", str(policy.ROOT), "--script", "res://tools/StoryNameplateBootstrap.gd",
                   "--scene", "res://tools/StoryOrderResume.tscn"]
        log = dst / "replay.log"
        with log.open("wb") as stream:
            process = subprocess.run(command, cwd=policy.ROOT, env=env, stdout=stream,
                                     stderr=subprocess.STDOUT, timeout=120)
        require(original == hashlib.sha256(src.read_bytes()).hexdigest(), "save was modified")
        prefix = "STORY_ORDER_RESUME "
        receipts = [json.loads(line[len(prefix):]) for line in log.read_text().splitlines()
                    if line.startswith(prefix)]
        choices = expected["choices"]
        reply = dict(id=event, week=int(week), choices=choices, picked=choices[ordinal], status="continued")
        if "watch" in expected:
            reply.update(language=language, active=expected["active"], cash_change=expected["cash_change"])
        require(not process.returncode and "ERROR:" not in log.read_text() and receipts == [reply],
                f"{label}: restore mismatch {receipts}, expected {reply} (see {log})")
        print(f"RESTORED {label} {choices} {language} pick={choices[ordinal]}", flush=True)
    if slots and "watch" not in next(iter(slots.values())):
        print(f"STORY_ORDER_SAVES_OK count={len(slots)}")


# Private firm_walk fixtures from before the new accident. Keep these expectations
# independent of the live event data. Each entry gives common flags, then one
# (cash delta, additional flags) per button in the original on-screen order.
JIYEON_SLOTS = {
    "058-arc_jiyeon_01_crash": (("arc_jiyeon_crash_seen", "bicycle_wheel_bent"), (
        (0, "jiyeon_walked_away"), (80000, "jiyeon_repair_cash_received"), (0, "jiyeon_got_angry"))),
    "063-arc_jiyeon_02_store": (("arc_jiyeon_store_seen",), (
        (0,), (0, "jiyeon_acknowledged", "jiyeon_shared_phone"))),
    "066-arc_y1_jiyeon_second_crossing": (("jiyeon_shared_phone",), ((0,),) * 3),
    "067-arc_y1_jiyeon_relationship_reentry": (
        ("jiyeon_shared_phone", "jiyeon_kept_cafe_appointment"), ((0,),) * 3),
    "071-arc_y1_jiyeon_last_table": (("jiyeon_kept_cafe_appointment",), ((0,),) * 2),
    "078-arc_y2_jiyeon_chosen_door": (("arc_y2_jiyeon_door_seen",), ((0,),) * 3),
    "088-arc_jiyeon_03_offer": (("arc_jiyeon_offer_seen", "jiyeon_shared_phone"), (
        (0, "jiyeon_refused_coffee"), (0, "jiyeon_had_coffee"), (0, "jiyeon_honest"))),
}


def restore_jiyeon(root, jobs):
    hashes = load(root / "sha256.json")
    require(set(hashes) == set(JIYEON_SLOTS), "incomplete pre-episode Jiyeon fixtures")
    output = root / ("restore-" + secrets.token_hex(8))
    output.mkdir()
    tasks = []
    for label, (common, results) in JIYEON_SLOTS.items():
        watch = set(common).union(*(result[1:] for result in results))
        if label.startswith("066-"):
            watch.add("jiyeon_kept_cafe_appointment")
        for ordinal, (cash, *flags) in enumerate(results):
            slot = dict(sha256=hashes[label], choices=list(range(len(results))),
                        watch=sorted(watch), active=sorted((*common, *flags)), cash_change=cash)
            for language in ("ko", "en", "ja", "zh-CN", "zh-TW"):
                tasks.append((label, slot, ordinal, language))
    def run_one(task):
        label, slot, ordinal, language = task
        restore(root / "slots", {label: slot}, output / f"{label}-{language}-{ordinal}",
                ordinal=ordinal, language=language)
    with concurrent.futures.ThreadPoolExecutor(jobs) as pool:
        list(pool.map(run_one, tasks))
    print(f"STORY_ORDER_JIYEON_OK slots={len(hashes)} replies={len(tasks)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group(required=True)
    modes.add_argument("--self-test", action="store_true")
    modes.add_argument("--jiyeon-saves", type=Path,
                       help="pre-episode firm_walk archive with slots/*.save and sha256.json by slot stem")
    modes.add_argument("--run", type=Path, help="new directory for fresh runs and comparison")
    modes.add_argument("--ci-run", type=Path,
                       help="compare fresh routes on CI without the local QA save archive")
    modes.add_argument("--verify", type=Path, help="recheck existing traces at their original HEAD")
    parser.add_argument("--compact", action="store_true",
                        help="save new --run traces as XZ instead of gzip")
    parser.add_argument("--jobs", type=int, choices=range(1, 9),
                        help="parallel runs (default 4, or 1 with --compact)")
    parser.add_argument("--saves", type=Path, help="directory of pre-migration QA saves")
    args = parser.parse_args()
    if args.compact and not args.run:
        parser.error("--compact requires --run")
    if args.jiyeon_saves:
        if args.saves:
            parser.error("--jiyeon-saves uses a separate pre-episode archive")
        restore_jiyeon(args.jiyeon_saves.resolve(), args.jobs or 3)
        return
    if args.run and not args.saves:
        parser.error("--run requires --saves to guard old in-progress stories")
    reference = load(REFERENCE)
    profiles = profiles_for(reference)
    validate_reference(reference, profiles)
    reference, profiles = store_campaign(reference)
    previous = room_campaign(reference)
    data = load(HERE / "story_order_reunion.json")
    reunion = reunion_campaign(previous, data)
    episode = load(HERE / "story_order_fee.json")
    fee = fee_campaign(reunion, episode)
    twenty = load(HERE / "story_order_twenty.json")
    before_monday = twenty_campaign(fee, twenty)
    monday = monday_campaign(before_monday)
    trips = load(HERE / "story_order_jeongseon.json")
    pre_autumn = jeongseon_campaign(monday, trips)
    autumn = load(HERE / "story_order_autumn.json")
    previous_visits = autumn_campaign(pre_autumn, autumn)
    family = load(HERE / "story_order_family.json")
    before_friday, controls = visit_reference(previous_visits, profiles, family)
    friday = load(HERE / "story_order_deadline.json")
    require(fingerprint(friday) == DEADLINE_RECORDING, "unreviewed Friday recording")
    reference = apply_deadline(before_friday, friday, fingerprint, controls)
    reference["deadline"] = friday["campaigns"]
    weekend = load(HERE / "story_order_weekend.json")
    require(fingerprint(weekend) == WEEKEND_RECORDING, "unreviewed weekend recording")
    before_weekend = reference
    reference = apply_weekend(before_weekend, weekend, fingerprint)
    spring = load(HERE / "story_order_spring.json")
    require(fingerprint(spring) == "404c7056aaeedbf98f95dd0e52ceb11c7e49d06ab6e7d28aeba779b03f74c648", "unreviewed spring recording")
    before_spring = reference
    reference = apply_spring(before_spring, spring, fingerprint)
    before_guarantor = reference
    guarantor = load(HERE / "story_order_guarantor.json")
    require(fingerprint(guarantor) == "2c99fd58a7be7b7db5c48cb7af678e522c54a31622bf05e0a04ec41af35fe921", "unreviewed guarantor recording")
    reference = apply_guarantor(before_guarantor, guarantor, fingerprint)
    carry_report(controls, reference, fingerprint)
    before_arrival = reference
    arrival = load(HERE / "story_order_arrival.json")
    require(fingerprint(arrival) == "197e017400589f2867094c303d3efdea7a9a67de039b7ed8205cfb5d13ba9ed8", "unreviewed arrival recording")
    reference = apply_arrival(before_arrival, arrival, fingerprint)
    carry_call(controls, reference, fingerprint)
    before_three = reference
    three = load(HERE / "story_order_three.json")
    require(fingerprint(three) == "a6fae54b49d7129070a4afcb4f863ae2dc9be45182623964fc7e961ab5a13356", "unreviewed Three Paths recording")
    reference = apply_three(before_three, three, fingerprint)
    carry_floor(controls, reference, fingerprint)
    before_night = reference
    night = load(HERE / "story_order_door212.json")
    require(fingerprint(night) == "8d26d471b3c46f50db455c3d0207e7700c0e92f3e917ae8d125a8da7e349915e", "unreviewed night recording")
    reference = apply_night(before_night, night, fingerprint)
    carry_seat(controls, reference, fingerprint)
    winter = load(HERE / "story_order_changwon.json")
    require(fingerprint(winter) == "52508b55459b01d2a59c57279f716b7917d1bc1561537dc5c321bf6a112bbd31",
            "unreviewed Changwon recording")
    before_winter = reference
    reference = apply_changwon(reference, winter, fingerprint)
    january = load(HERE / "story_order_first_day.json")
    require(fingerprint(january) == "612432da95a1d7cec2079c676e11f6b9a3d0afccadc18063221e963e7b14dc96",
            "unreviewed January weekend recording")
    before_january = reference
    reference = apply_first_day(reference, january, fingerprint)
    ceremony = load(HERE / "story_order_last_coin.json")
    require(fingerprint(ceremony) == "52bf1024161ec8218cb93c33da0d78802ca0fb1a7004e87f78dde8b2c48ce458",
            "unreviewed spring wedding recording")
    before_ceremony = reference
    reference = apply_last_coin(reference, ceremony, fingerprint)
    visit = load(HERE / "story_order_first_guest.json")
    require(fingerprint(visit) == "f720faf5f5bd65b153d2ca7ba7499ee2c7520c654ae5d69537192599df7a2888",
            "unreviewed first guest recording")
    before_guest = reference
    reference = guest.apply_first_guest(reference, visit, fingerprint)
    dinner = load(HERE / "story_order_birthday.json")
    require(fingerprint(dinner) == "02c10cad7ed92b93e92b0f9eee4796762709f3e900caf72145e9064f4e96124c",
            "unreviewed March birthday recording")
    before_dinner = reference
    reference = birthday.apply_birthday(reference, dinner, fingerprint)
    call = load(HERE / "story_order_referral.json")
    require(fingerprint(call) == "4402667791286b96b45a9b7f8bb8e25a71fae5b21db1d82d2bfd91a95891f7da",
            "unreviewed May referral recording")
    before_call = reference
    reference = referral.apply_referral(reference, call, fingerprint)
    homes = load(HERE / "story_order_eight.json")
    require(fingerprint(homes) == "115872c2b5070f27226837770a49b85781e7bd37dba02dac49cdaa02ac18abb6",
            "unreviewed Eight Homes recording")
    before_homes = reference
    reference = eight.apply_eight(reference, homes, fingerprint)
    ownership = load(HERE / "story_order_owner.json")
    require(fingerprint(ownership) == "4a52b8d246b3983bcd2ef5fbaac865c9bcb080844d950a3cd7de81bce555879e",
            "unreviewed House Owner recording")
    before_owner = reference
    reference = owner.apply_owner(reference, ownership, fingerprint)
    if args.self_test:
        owner.check_controls(before_owner, ownership, fingerprint)
        eight.check_controls(before_homes, homes, fingerprint)
        referral.check_controls(before_call, call, fingerprint)
        birthday.check_controls(before_dinner, dinner, fingerprint)
        guest.check_controls(before_guest, visit, fingerprint)
        check_last_coin_controls(before_ceremony, ceremony, fingerprint)
        check_first_day_controls(before_january, january, fingerprint)
        check_changwon_controls(before_winter, winter, fingerprint)
        check_night_controls(before_night, night, fingerprint)
        check_three_controls(before_three, three, fingerprint)
        check_arrival_controls(before_arrival, arrival, fingerprint)
        check_weekend_controls(before_weekend, weekend, fingerprint)
        check_spring_controls(before_spring, spring, fingerprint)
        check_guarantor_controls(before_guarantor, guarantor, fingerprint)
        check_deadline_controls(before_friday, friday)
        check_family_controls(previous_visits, family)
        check_autumn_controls(pre_autumn, autumn)
        check_pair([AUTUMN_WARNING + [1]], [AUTUMN_WARNING + [2]], AUTUMN_WARNING)
        check_monday_controls(before_monday, monday)
        check_jeongseon_controls(monday, trips)
        check_reunion_controls(previous, data)
        check_fee_controls(reunion, episode)
        check_twenty_controls(fee, twenty)
        check_pair([REST_WARNING + [1]], [REST_WARNING + [2]])
        for mutated in ([], [[165, REST_WARNING[1], 2]], [REST_WARNING + [1]]):
            try:
                check_pair([REST_WARNING + [1]], mutated)
            except ValueError:
                continue
            raise ValueError("accepted an unrelated recovery choice")
        self_test()
        return
    # CI does not have the private pre-migration save fixtures. Keep the
    # normal migration gate strict and share capture, identity and comparison.
    root = (args.run or args.ci_run or args.verify).resolve()
    if args.run or args.ci_run:
        jobs = args.jobs or (1 if args.compact else 4)
        capture(root, profiles, jobs, compact=args.compact, paired=True, controls=controls)
    if args.saves:
        restore(args.saves, reference["saves"], root / ("restore-" + secrets.token_hex(8)))
    verify(root, reference, profiles, family, controls)


if __name__ == "__main__":
    try:
        main()
    except (OSError, EOFError, lzma.LZMAError, zlib.error, ValueError, KeyError,
            subprocess.SubprocessError, concurrent.futures.BrokenExecutor) as error:
        if os.environ.get("GITHUB_ACTIONS") == "true":
            print(failure_annotation(error), flush=True)
        sys.exit(f"STORY_ORDER_FAIL {error}")
