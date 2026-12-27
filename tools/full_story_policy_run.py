#!/usr/bin/env python3
"""ORDER-838 D1 — new-story policy runs (measurement, not a product gate).

Subcommands:
  profiles            write tools/full_story_policy_profiles.json (6 policies × seeds)
  run                 run FullStoryPolicyRun.tscn headless for selected profiles,
                      each in its own user-data directory, N in parallel
  replay-romance      restore one captured slot, choose an offered index and record three scenes
  summary             summarize traces into ending distribution, M24/M48/M60
                      total assets, story gaps and decision-free months

The runner drives the real product flow (see tools/FullStoryPolicyRun.gd). It needs
`godot` on PATH (or GODOT=/path) and a clean, imported checkout.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import csv
import gzip
import hashlib
import io
import json
import lzma
import math
import os
import re
import secrets
import shutil
import statistics
import subprocess
import sys
import time
from collections import Counter, defaultdict
from contextlib import contextmanager, nullcontext
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROFILES = ROOT / "tools" / "full_story_policy_profiles.json"
SCENE = "res://tools/FullStoryPolicyRun.tscn"
BASE_SEED = 2026112400

# The eight warning scenes in the 836 B3 comparison. Count what the player
# saw even when a monthly crisis or another story branch opened the same scene.
BODY_WARNING_EVENTS = {
    "health_sleep_debt", "health_checkup_reminder", "health_insomnia",
    "work_burnout_monday", "drama_burnout_warning", "health_checkup_00",
    "health_burnout_signal", "health_mental_burnout_signal",
}

ACTION_FUNCS = {
    "contact": "_ap_contact_person",
    "rest": "_ap_free_time",
    "side_shift": "_ap_side_job",
    "apply": "_ap_job_hunt",
    "resume": "_ap_write_resume",
    "study": "_ap_study",
    "save": "_ap_save_money",
    "invest": "_ap_invest",
}

# Weights are a measurement assumption, not balance canon. [첫 실행 재조정]
POLICIES: dict[str, dict] = {
    "diligent": {
        "description": "성실: 직장·저축, 위험과 중독 회피",
        "actions": ["apply", "resume", "side_shift", "save", "study", "rest", "contact", "invest"],
        "effect_weights": {"money": 0.3, "health": 0.5, "mental": 0.3, "reputation": 0.5,
                           "intelligence": 0.3, "work_performance": 1.0, "social_skill": 0.2,
                           "tint": 0.2, "addiction_tendency": -3.0, "gambling_tendency": -3.0},
        "keyword_weights": {"출근": 1.0, "저축": 2.0, "베팅": -3.0, "대출": -2.0, "코인": -1.0},
    },
    "invest": {
        "description": "투자: 834 A 결정 일관",
        "actions": ["invest", "study", "save", "apply", "resume", "side_shift", "rest", "contact"],
        "effect_weights": {"investment_skill": 1.0, "money": 0.6, "intelligence": 0.3,
                           "mental": 0.1, "addiction_tendency": -1.0},
        "keyword_weights": {"투자": 3.0, "매수": 3.0, "주식": 3.0, "ETF": 3.0, "부동산": 2.0,
                            "포트폴리오": 2.0, "코인": 1.5, "공부": 1.0, "invest": 2.0,
                            # 834 B1: a choice that really buys, or builds investor identity.
                            "market_buy": 6.0, "tendency_invest": 1.0,
                            # 839 T1: a choice that opens the trading board.
                            "open_trading": 6.0},
    },
    "gamble": {
        "description": "도박: 834 B 결정 일관",
        "actions": ["side_shift", "invest", "contact", "rest", "apply", "resume", "study", "save"],
        "effect_weights": {"addiction_tendency": 1.0, "gambling_tendency": 2.0, "luck": 0.5, "money": 0.3},
        "keyword_weights": {"베팅": 3.0, "경마": 3.0, "카지노": 3.0, "홀덤": 3.0, "칩": 2.0,
                            "한 판": 2.0, "한 번만": 2.0, "race": 2.0, "casino": 2.0, "gambl": 2.0,
                            # 834 B2: a choice that opens a real racetrack/hold'em/casino session.
                            "_after_story": 6.0},
    },
    "people": {
        "description": "관계 우선: 사람 갈래 결정 우선",
        "actions": ["contact", "rest", "apply", "resume", "side_shift", "study", "save", "invest"],
        "effect_weights": {"social_skill": 0.8, "mental": 0.5, "reputation": 0.3, "tint": 0.3, "money": 0.1},
        "keyword_weights": {"아버지": 2.0, "다은": 2.0, "지연": 2.0, "현수": 2.0, "재혁": 1.0,
                            "만나": 2.0, "연락": 2.0, "전화": 2.0, "같이": 1.0, "함께": 1.0},
    },
    "overreach": {
        "description": "무리한 상승: 레버리지·밤샘·대출 수락",
        "actions": ["side_shift", "invest", "apply", "resume", "study", "save", "contact", "rest"],
        "effect_weights": {"money": 1.0, "investment_skill": 0.3, "work_performance": 0.5},
        "keyword_weights": {"대출": 3.0, "레버리지": 3.0, "올인": 3.0, "밤샘": 2.0, "야근": 2.0,
                            "수락": 2.0, "받는다": 1.0},
    },
    "recovery": {
        "description": "회복: 836 회복 결정 우선",
        "actions": ["rest", "contact", "study", "apply", "resume", "save", "side_shift", "invest"],
        "effect_weights": {"health": 1.0, "mental": 1.0, "addiction_tendency": -3.0,
                           "gambling_tendency": -3.0, "money": 0.1},
        "keyword_weights": {"쉬": 2.0, "병원": 3.0, "상담": 3.0, "끊": 3.0, "잠": 2.0,
                            "산책": 2.0, "거절": 1.0},
    },
}

# ORDER-839 T4: trading-board strategies on the investment policy's choices.
# The index and cycle profiles trade on the same starting seeds.
TRADING_STRATEGIES = {
    "trade_index": ("매매: 지수 적립", "index"),
    "trade_cycle": ("매매: 국면을 읽는 운용", "cycle"),
    "trade_lev": ("매매: 레버리지 추격", "leverage"),
    "trade_coin": ("매매: 코인 집중", "coin"),
}
# 835 E5 (user decision 2026-11-30): the reckless road to 30억 — every order
# into the meme coin, never sold. Appended after the existing strategies so
# their seeds do not move.
LATE_TRADING_STRATEGIES = {
    "trade_meme_allin": ("매매: 밈코인 몰빵·보유(835 E5)", "meme_allin"),
    "trade_mania_reader": ("매매: 열풍을 읽고 꼭지 전에 판다(835 E5)", "mania_reader"),
}
for _name, (_description, _strategy) in TRADING_STRATEGIES.items():
    # A measurement run keeps its board: neither the policy nor its exploration
    # picks "sell everything and delete the app".
    POLICIES[_name] = dict(POLICIES["invest"], description=_description, trading_strategy=_strategy,
                           never_choose_flags=["trading_app_deleted"])


# 841 M1: heroine policies. Weights are a measurement assumption. [첫 실행 재조정]
_ROMANCE_WORDS = {"만나": 1.0, "연락": 1.0, "같이": 1.0, "함께": 1.0, "고백": 2.0, "데이트": 2.0}
ROMANCE_POLICIES = {
    "romance_daeun": dict(POLICIES["people"], description="연애: 다은을 쫓는다(841 M1)",
                          keyword_weights=dict(_ROMANCE_WORDS, **{"다은": 3.0, "daeun": 3.0, "지연": -2.0, "jiyeon": -2.0}),
                          cast_weights={"daeun": 3.0, "jiyeon": -2.0}),
    "romance_jiyeon": dict(POLICIES["people"], description="연애: 지연을 쫓는다(841 M1)",
                           keyword_weights=dict(_ROMANCE_WORDS, **{"지연": 3.0, "jiyeon": 3.0, "다은": -2.0, "daeun": -2.0}),
                           cast_weights={"jiyeon": 3.0, "daeun": -2.0},
                           # M22 gives Daeun the route when she qualifies; a player
                           # chasing Jiyeon lets her go there (841 M2).
                           never_choose_flags=["daeun_chose_her"]),
}


# ORDER-840 G5: gambling strategies on the gambling policy's choices.
GAMBLE_STRATEGIES = {
    "gamble_skilled": ("도박: 숙련(홀덤 버릇 읽기·최소 판돈)", "skilled"),
    "gamble_random": ("도박: 무작위", "random"),
    "gamble_chase": ("도박: 추격(잃으면 판을 키움)", "chase"),
    "gamble_moderate": ("도박: 가끔(4주에 한 번 이하·최소 판돈)", "skilled"),
}
for _name, (_description, _strategy) in GAMBLE_STRATEGIES.items():
    POLICIES[_name] = dict(POLICIES["gamble"], description=_description, gamble_strategy=_strategy)
# The skilled player asks for help at rock bottom; random and chase may take
# "one more hand" (ruin), so ruin and recovery are both observed.
POLICIES["gamble_skilled"]["never_choose_flags"] = ["chose_deeper"]
# The occasional player passes the table invitation for four weeks after a
# visit; it is the run expected to reach the year-5 settlement.
POLICIES["gamble_moderate"]["never_choose_flags"] = ["chose_deeper"]
POLICIES["gamble_moderate"]["gamble_visit_gap_weeks"] = 4
for _name, (_description, _strategy) in LATE_TRADING_STRATEGIES.items():
    POLICIES[_name] = dict(POLICIES["invest"], description=_description, trading_strategy=_strategy,
                           never_choose_flags=["trading_app_deleted"])
POLICIES.update(ROMANCE_POLICIES)


def build_profiles(seeds: int, explore: float) -> dict:
    rows = []
    for name, spec in POLICIES.items():
        seed_group = "trade_index" if name == "trade_cycle" else name
        for i in range(seeds):
            actions = spec["actions"]
            rows.append({
                "id": f"{name}_s{i + 1:02d}",
                "description": spec["description"],
                "seed": BASE_SEED + 1000 * list(POLICIES).index(seed_group) + i,
                "locale": "ko",
                "input_mode": "keyboard",
                "default_choice": {"index": 0, "selection_mode": "policy"},
                "choice_policy": {
                    "explore_rate": explore,
                    "effect_weights": spec["effect_weights"],
                    "keyword_weights": spec["keyword_weights"],
                    **({"cast_weights": spec["cast_weights"]} if "cast_weights" in spec else {}),
                },
                "modal_policy": {"study_type": 0},
                "race_bets_per_visit": 3 if name == "gamble" or name in GAMBLE_STRATEGIES else 1,
                **({"gamble_strategy": spec["gamble_strategy"]} if "gamble_strategy" in spec else {}),
                **({"gamble_visit_gap_weeks": spec["gamble_visit_gap_weeks"]} if "gamble_visit_gap_weeks" in spec else {}),
                **({"trading_strategy": spec["trading_strategy"]} if "trading_strategy" in spec else {}),
                **({"never_choose_flags": spec["never_choose_flags"]} if "never_choose_flags" in spec else {}),
                "main_action_priority": actions,
                "main_function_priority": [ACTION_FUNCS[a] for a in actions],
                "survival_policy": None if name == "overreach" else {
                    "enter_health_at_or_below": 30,
                    "enter_mental_at_or_below": 30,
                    "resume_health_at_or_above": 45,
                    "resume_mental_at_or_above": 45,
                    "action_priority": ["rest", "contact"],
                    "function_priority": ["_ap_free_time", "_ap_contact_person"],
                },
                "asset_band_policy": None,
                "required_event_sequence": [],
                "required_edges": [],
                "required_event_occurrences": {},
                "target": {
                    "minimum_week": 1,
                    "ending_page_count": 6,
                    "minimum_total_assets": None,
                    "maximum_total_assets": None,
                    "required_flags_true": [],
                    "required_flags_false": [],
                    "required_ending_ids": [],
                    "forbidden_ending_ids": [],
                },
            })
    return {"schema_version": 1, "trace_schema_version": 1,
            "scope": {"purpose": "ORDER-838 D1 policy runs; measurement only",
                      "product_go": "HOLD", "human_density_gate": "OPEN"},
            "profiles": rows}


LADDER_POLICIES = ("diligent", "gamble", "trade_index", "trade_cycle", "trade_meme_allin", "trade_mania_reader")


def build_ladder_profiles(count: int) -> dict:
    if count <= 0:
        raise ValueError("sample count must be positive")
    document = build_profiles((count + len(LADDER_POLICIES) - 1) // len(LADDER_POLICIES), 0.15)
    profiles = {row["id"]: row for row in document["profiles"]}
    document["profiles"] = [
        profiles[f"{LADDER_POLICIES[i % len(LADDER_POLICIES)]}_s{i // len(LADDER_POLICIES) + 1:02d}"]
        for i in range(count)]
    return document


def profile_hash(profile_id: str, profiles_path: Path = PROFILES) -> str:
    data = profiles_path.read_bytes()
    return hashlib.sha256(data + b"\0" + profile_id.encode()).hexdigest()


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True,
                          check=True).stdout.strip()



@contextmanager
def ladder_lock(folder: Path):
    # Advisory OS locks are released even if the runner itself is killed.
    with (folder / ".ladder.lock").open("a+b") as lock:
        if os.name == "nt":
            import msvcrt
            lock.seek(0)
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        else:
            import fcntl
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        yield


def compress_ladder_trace(trace: Path) -> None:
    compressed = trace.with_suffix(".jsonl.xz")
    temporary = compressed.with_suffix(".xz.tmp")
    with trace.open("rb") as source, lzma.open(temporary, "wb", preset=1) as dest:
        shutil.copyfileobj(source, dest)
    temporary.replace(compressed)
    trace.unlink()


def resume_ladder_profile(folder: Path, profile: str, commit: str, profiles: Path) -> bool:
    trace = folder / (profile + ".jsonl.xz")
    summary_path = folder / (profile + ".summary.json")
    if summary_path.is_file():
        try:
            prior = json.loads(summary_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            prior = {}
        if prior.get("engine_verified") is True:
            raw = folder / (profile + ".jsonl")
            evidence = trace if trace.exists() else raw
            opener = lzma.open if evidence == trace else open
            with opener(evidence, "rb") as stream:
                header = json.loads(stream.readline())
            if (header.get("candidate_commit") != commit
                    or header.get("profile_hash") != profile_hash(profile, profiles)):
                raise ValueError(f"{profile}: different candidate or schedule")
            result = read_trace(evidence)
            log = (folder / (profile + ".log")).read_text(encoding="utf-8")
            dirs = re.findall(r"^STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR=(.+)$", log, re.MULTILINE)
            if (len(dirs) == 1 and re.fullmatch(r"GangnamDream_StoryNameplateQA_[0-9a-f]{32}", Path(dirs[0]).name)
                    and result["profile_id"] == profile and result["rhythm_trace_complete"]
                    and not result["errors"] and result["trace_sha256"] == prior.get("trace_sha256")
                    and engine_failure(folder, profile, Path(dirs[0]).name) is None):
                if evidence == raw:
                    compress_ladder_trace(raw)
                return True
            raise ValueError(f"{profile}: previously verified evidence no longer validates")
    # Keep engine failures and interrupted runs for investigation before retrying the exact seed.
    old_files = list(folder.glob(profile + ".*"))
    if old_files:
        attempt = folder / "attempts" / profile / secrets.token_hex(8)
        attempt.mkdir(parents=True)
        for old in old_files:
            old.rename(attempt / old.name)
    return False


def run_one(profile_id: str, out_dir: Path, timeout: int,
            capture_romance: bool = False, profiles_path: Path = PROFILES,
            ladder: bool = False, fixed_fps: int | None = None) -> tuple[str, int, str]:
    godot = os.environ.get("GODOT", "godot")
    out_dir = out_dir.resolve()
    trace = out_dir / f"{profile_id}.jsonl"
    summary_path = out_dir / f"{profile_id}.summary.json"
    engine_log = out_dir / f"{profile_id}.engine.log"
    console_log = out_dir / f"{profile_id}.log"
    # This profile is being replaced. A failed boot must not leave a previous
    # successful trace/summary visible to either report.
    for old in (trace, trace.with_suffix(".jsonl.gz"), trace.with_suffix(".jsonl.xz"), summary_path, engine_log):
        old.unlink(missing_ok=True)
    namespace = "GangnamDream_StoryNameplateQA_" + secrets.token_hex(16)
    env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE=namespace)
    scene = SCENE
    if capture_romance:
        slot_dir = out_dir / "romance_slots" / profile_id / namespace.removeprefix("GangnamDream_StoryNameplateQA_")
        slot_dir.mkdir(parents=True)
        env["GANGNAM_ROMANCE_SAVES"] = str(slot_dir)
        scene = "res://tools/RomanceChoiceCapture.tscn"
    frame_rate = fixed_fps or (60 if capture_romance else None)
    timing = ["--fixed-fps", str(frame_rate)] if frame_rate else []
    cmd = [godot, "--headless", *timing, "--path", str(ROOT), "--log-file", str(engine_log),
           "--script", "res://tools/StoryNameplateBootstrap.gd", "--scene", scene, "--",
           f"--profile={profile_id}", f"--profiles={profiles_path}",
           f"--trace-output={trace}", f"--candidate-commit={git('rev-parse', 'HEAD')}",
           f"--candidate-tree={git('rev-parse', 'HEAD^{tree}')}", "--candidate-dirty=false",
           f"--profile-hash={profile_hash(profile_id, profiles_path)}"]
    started = time.monotonic()
    code = 1
    problem = None
    with console_log.open("w", encoding="utf-8") as output:
        try:
            proc = subprocess.run(cmd, cwd=ROOT, env=env, stdout=output,
                                  stderr=subprocess.STDOUT, timeout=timeout)
            code = proc.returncode
        except subprocess.TimeoutExpired:
            problem = f"policy run timed out after {timeout}s"
            output.write(problem + "\n")
        except OSError as exc:
            problem = str(exc)
            output.write(problem + "\n")
    result = read_trace(trace if trace.is_file() else None)
    problem = problem or engine_failure(out_dir, profile_id, namespace)
    if not result["rhythm_trace_complete"] or result["profile_id"] != profile_id:
        problem = problem or "incomplete or mismatched policy trace"
    result["engine_exit_code"] = code
    result["engine_namespace"] = namespace
    result["elapsed_seconds"] = round(time.monotonic() - started, 2)
    result["engine_verified"] = code == 0 and problem is None
    if not result["engine_verified"]:
        result["errors"].append(problem or f"engine exit {code}")
    temporary_summary = summary_path.with_suffix(".json.tmp")
    temporary_summary.write_text(json.dumps({"id": profile_id, **result}, ensure_ascii=False), encoding="utf-8")
    temporary_summary.replace(summary_path)
    if trace.is_file() and ladder:
        compress_ladder_trace(trace)
    elif trace.is_file():
        subprocess.run(["gzip", "-f", str(trace)], check=True)
    return profile_id, code or int(problem is not None), problem or f"engine exit {code}"


def engine_failure(out_dir: Path, profile_id: str, namespace: str) -> str | None:
    for suffix in (".log", ".engine.log"):
        path = out_dir / (profile_id + suffix)
        if not path.is_file():
            return f"missing {path.name}"
        lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
        for line in lines:
            if re.search(r"SCRIPT ERROR|Parse Error|Compile Error|\bERROR:|ObjectDB instances leaked"
                         r"|resources still in use", line, re.IGNORECASE):
                return line.strip()
        marker = f"FULL_GAME_RUNTIME_TRACE_RUN_OK profile={profile_id} "
        storage = "STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR="
        dirs = [line[len(storage):] for line in lines if line.startswith(storage)]
        if len(dirs) != 1 or Path(dirs[0]).name != namespace or not Path(dirs[0]).is_absolute():
            return f"missing or mismatched isolated storage in {path.name}"
        if sum(line.startswith(marker) for line in lines) != 1:
            return f"missing or duplicate completion marker in {path.name}"
    return None


def streak_lengths(weeks: set[int]) -> list[int]:
    lengths = []
    previous = -1
    for week in sorted(weeks):
        if lengths and week == previous + 1:
            lengths[-1] += 1
        else:
            lengths.append(1)
        previous = week
    return lengths


def read_trace(path: Path | None) -> dict:
    weeks_story: set[int] = set()
    closed_weeks: set[int] = set()
    multi_offers: set[tuple[int, str]] = set()
    unmarked: set[tuple[int, str]] = set()
    decisions: set[int] = set()
    receipt_weeks: set[int] = set()
    saw_offer_marker = False
    danger: dict[int, bool] = {}
    warnings: set[int] = set()
    identity = None
    opened: set[int] = set()
    end_status = None
    previous_sequence = 0
    assets_by_week: dict[int, float] = {}
    money_by_week: dict[int, float] = {}
    ending = ""
    terminal_receipt = {}
    terminal_week = None
    unsettled_terminal = False
    terminal_pages = []
    last_week = 0
    errors: list[str] = []
    checkpoints = {}
    capital_decisions = []
    finale = {"w195_open": None, "property_entry": None, "receipts": {}}
    market_weeks = set()
    mania_weeks = set()
    boom_weeks = set()
    board_weeks = []
    home_boards = Counter()
    fills = Counter()
    peak_mortgage = 0.0
    events = Counter()
    final: dict = {}
    last_body: dict = {}
    low = {"health": None, "mental": None, "money": None}

    def observe_body(state: dict) -> None:
        # Opening, settlement and the choice which ended the run can all differ.
        for key in low:
            value = state.get(key)
            if type(value) in (int, float) and math.isfinite(value):
                last_body[key] = value
                if low[key] is None or value < low[key]:
                    low[key] = float(value)

    digest = hashlib.sha256()
    opener = {".gz": gzip.open, ".xz": lzma.open}.get(path.suffix, open) if path else open
    with opener(path, "rb") if path else nullcontext(()) as fh:
        for line in fh:
            digest.update(line)
            try:
                row = json.loads(line)
            except (UnicodeDecodeError, json.JSONDecodeError):
                errors.append("malformed trace record")
                continue
            week = int(row.get("week", 0) or 0)
            kind = row.get("record_type")
            source = (row.get("candidate_commit"), row.get("candidate_tree"), row.get("profile_id"))
            if kind == "run_start" and previous_sequence == 0:
                identity = source
            elif kind == "run_start":
                errors.append("duplicate trace start")
            if (source != identity or row.get("sequence") != previous_sequence + 1
                    or row.get("candidate_dirty") is not False or end_status is not None):
                if "inconsistent trace identity or sequence" not in errors:
                    errors.append("inconsistent trace identity or sequence")
            previous_sequence += 1
            if kind == "week_open":
                if week in opened or week != len(opened) + 1 or len(opened) != len(closed_weeks):
                    errors.append(f"unexpected week_open W{week}")
                opened.add(week)
            if kind == "week_close":
                if week not in opened or week in closed_weeks:
                    errors.append(f"unexpected week_close W{week}")
                # Historical traces stamped early endings W240. Count the actual closes.
                closed_weeks.add(week)
                last_week = max(last_week, week)
            payload = row.get("payload", {}) or {}
            if kind == "story_choice":
                event_id = str(payload.get("event_id", ""))
                if (event_id.startswith(("arc_y4_borrowed_name", "arc_y5_contract_execution"))
                        or event_id in {"arc_sangchul_03_network", "arc_jaehyuk_mirror_decision",
                                        "arc_y5_jaehyuk_guarantee_decision_reference",
                                        "arc_y5_startup_contract_execution_c3"}):
                    capital_decisions.append(f"W{week} {event_id}[{payload.get('authored_index')}]")
            if kind == "trading_order" and payload.get("filled") and payload.get("side") == "mortgage":
                capital_decisions.append(f"W{week} mortgage")
            if kind == "story_enter":
                event_id = str(payload.get("event_id", ""))
                weeks_story.add(week)
                events[event_id] += 1
                if event_id in BODY_WARNING_EVENTS:
                    warnings.add(week)
            elif kind == "trading_board_open":
                board_weeks.append(week)
                if "gangnam_share" in (payload.get("listed") or []):
                    home_boards["listed"] += 1
                    market = payload.get("market") or {}
                    boom = (market.get("market_context") or {}).get("gangnam_boom") or {}
                    if boom.get("active") is True:
                        home_boards["listed_in_boom"] += 1
                    if any(order[:2] == ["mortgage", "gangnam_share"] for order in payload.get("planned_orders", [])):
                        home_boards["mortgage_planned"] += 1
            elif kind == "trading_order" and payload.get("filled") is True:
                fills[payload["side"]] += 1
                peak_mortgage = max(peak_mortgage, payload["after"]["loans"].get("mortgage", 0))
            elif kind == "choice_offer":
                if len(payload.get("choices") or []) >= 2:
                    multi_offers.add((week, payload.get("event_id", "")))
            elif kind in ("week_open", "week_close"):
                state = payload.get("state") or payload.get("state_after") or payload.get("state_before") or {}
                if week == 195 and kind == "week_open":
                    finale["w195_open"] = {"route": state.get("player_route"), "net_assets": state.get("total_assets")}
                if week >= 195 and kind == "week_close":
                    causal = state.get("chapter5_causal") or {}
                    if causal.get("entry") and not finale["property_entry"]:
                        finale["property_entry"] = causal["entry"]
                    for event_id, receipt in ((state.get("chapter5_finale") or {}).get("receipts") or {}).items():
                        if receipt.get("stage") in ("filing", "nontransaction", "execution", "signature", "outbound"):
                            finale["receipts"][event_id] = {
                                key: receipt.get(key) for key in ("stage", "turn", "choice_index",
                                                                  "receipt_ids", "document_ids", "economic_outcome")}
                if kind == "week_close" and week in (48, 96, 144, 176, 192, 208, 240):
                    market = state.get("market") or {}
                    loans = market.get("loans")
                    if isinstance(loans, dict) and isinstance(market.get("net_assets"), (int, float)):
                        checkpoints[str(week // 4)] = {
                            "net_assets": market["net_assets"], "loans": dict(loans),
                            "decisions": capital_decisions.copy()}
                    capital_decisions.clear()
                if kind == "week_open" and isinstance(state.get("market"), dict):
                    market = state["market"]
                    context = market["market_context"]
                    market_weeks.add(week)
                    peak_mortgage = max(peak_mortgage, market["loans"].get("mortgage", 0))
                    if context.get("crypto_bubble", {}).get("active"):
                        mania_weeks.add(week)
                    if context.get("gangnam_boom", {}).get("active"):
                        boom_weeks.add(week)
                if kind == "week_open" and all(isinstance(state.get(k), (int, float))
                                               for k in ("health", "mental")):
                    danger[week] = min(state["health"], state["mental"]) < 40
                if kind == "week_close" and isinstance(state.get("event_log"), list):
                    receipt_weeks.add(week)
                    for receipt in state["event_log"]:
                        if receipt.get("turn") != week:
                            continue
                        offered = receipt.get("offered_decision")
                        if isinstance(offered, bool):
                            saw_offer_marker = True
                            if offered:
                                decisions.add(week)
                        else:
                            unmarked.add((week, receipt.get("event_id", "")))
                if isinstance(state, dict) and "total_assets" in state:
                    assets_by_week[week] = float(state["total_assets"])
                    money_by_week[week] = float(state.get("money", 0))
                    observe_body(state)
            elif kind == "early_ending":
                # The final choice may end an open week. Do not close that week
                # or use it as a monthly checkpoint, even when it is W240.
                state = payload.get("state", {})
                if (terminal_week is not None or week not in opened or week != len(opened)
                        or payload.get("week", week) != week or not isinstance(state, dict)
                        or state.get("turn", week) != week):
                    errors.append(f"inconsistent early ending W{week}")
                else:
                    terminal_week = week
                    observe_body(state)
                ending = str(payload.get("ending_id", "")) or ending
                terminal_receipt = payload.get("terminal_receipt") or {}
                unsettled_terminal = week == 240
            elif kind == "ending_page" and week == 240:
                terminal_pages.append(payload.get("page_index"))
            elif kind == "ending_open":
                if terminal_week is None and week == 240 and week in closed_weeks:
                    terminal_week = week
                ending = str(payload.get("ending_id", "")) or ending
            elif kind == "run_end":
                end_status = payload.get("status", "unknown")
                fs = payload.get("final_state") or {}
                if isinstance(fs, dict):
                    final = {k: fs.get(k) for k in ("total_assets", "lifetime_peak_net_won", "player_route", "tendency",
                                                    "tendency_realized")}
                    ending = ending or str(fs.get("ending_id", "") or "")
            elif kind == "trace_error":
                errors.append(str(payload.get("message", payload))[:160])
    def at(week: int) -> float | None:
        keys = [w for w in assets_by_week if w <= week]
        return assets_by_week[max(keys)] if keys and last_week >= week else None
    played = set(range(1, last_week + 1))
    # A game over may open the next week without closing it. Only closed
    # weeks contribute, including for historical W240 terminal records.
    source_known = bool(identity and all(identity))
    if unsettled_terminal:
        if (last_week != 239 or 240 not in opened or terminal_pages != list(range(6))
                or not isinstance(terminal_receipt, dict)
                or terminal_receipt.get("last_settled_week") != 239
                or terminal_receipt.get("ending_id") != ending
                or not re.fullmatch(r"[a-f0-9]{64}", str(terminal_receipt.get("autosave_sha256", "")))
                or terminal_receipt.get("ending_net_won") != final.get("total_assets")):
            errors.append("W240 pre-settlement terminal lacks matching accounting, save, or six ending pages")
    complete = bool(played) and end_status == "pass" and source_known and not errors and closed_weeks == played
    gaps = streak_lengths(played - weeks_story)
    months = set(range(1, last_week // 4 + 1))  # exclude the unfinished terminal month
    decided_months = {(w + 3) // 4 for w in decisions}
    ambiguous_months = {(w + 3) // 4 for w, _ in multi_offers & unmarked}
    missing = None
    if (months and saw_offer_marker and receipt_weeks == played
            and not ((months - decided_months) & ambiguous_months)):
        missing = sorted(months - decided_months)
    danger_gap = None
    if played and played.issubset(danger):
        silent = {w for w in played if danger[w] and w not in warnings}
        danger_gap = max(streak_lengths(silent), default=0)
    # A bound terminal save also carries the observed peak for policy
    # recorders that emitted it before run_end gained its own peak field.
    if complete and terminal_receipt and final.get("lifetime_peak_net_won") is None:
        final["lifetime_peak_net_won"] = terminal_receipt.get("lifetime_peak_net_won")
    return {"ending": ending or ("(none)" if last_week >= 240 else f"(stopped W{last_week})"),
            "terminal_week": terminal_week if complete and ending else None,
            "last_week": last_week, "m24": at(96), "m48": at(192), "m60": at(240),
            "terminal_receipt": terminal_receipt if complete else {},
            "capital_checkpoints": checkpoints if complete else {},
            "finale_route": finale if complete else None,
            "trace_sha256": digest.hexdigest() if path else None,
            "candidate_commit": identity[0] if source_known else None,
            "profile_id": identity[2] if source_known else None, "rhythm_trace_complete": complete,
            "market": {"observed_weeks": len(played), "mania_weeks": sorted(played & mania_weeks),
                       "gangnam_boom_weeks": sorted(played & boom_weeks), "board_weeks": board_weeks,
                       "order_fills": dict(fills), "peak_mortgage": peak_mortgage, "home_boards": dict(home_boards)}
                      if complete and played.issubset(market_weeks) else None,
            "gaps_ge4": [gap for gap in gaps if gap >= 4], "longest_gap": max(gaps, default=0),
            "decision_free_months": missing, "months_no_decision": len(missing) if missing is not None else None,
            "longest_body_warning_gap": danger_gap, "story_events": sum(events.values()),
            "health_min": low["health"], "mental_min": low["mental"], "cash_min": low["money"],
            "final": {**final, **last_body}, "errors": errors[:2]}


def fmt_won(v: float | None) -> str:
    if v is None:
        return "—"
    if abs(v) >= 1e8:
        return f"{v / 1e8:.1f}억"
    return f"{v / 1e4:,.0f}만"


def summary(out_dir: Path) -> str:
    by_policy: dict[str, list[dict]] = defaultdict(list)
    # Re-read every trace (plain or gzip) so new metrics apply to old runs;
    # fall back to the stored summary only when the trace is gone.
    seen: set[str] = set()
    for path in sorted([*out_dir.glob("*.jsonl"), *out_dir.glob("*.jsonl.gz"), *out_dir.glob("*.jsonl.xz")]):
        run_id = path.name.split(".jsonl")[0]
        if run_id in seen:
            continue
        seen.add(run_id)
        result = read_trace(path)
        saved = out_dir / f"{run_id}.summary.json"
        if saved.is_file():
            prior = json.loads(saved.read_text(encoding="utf-8"))
            if (prior.get("trace_sha256") == result["trace_sha256"]
                    and prior.get("candidate_commit") == result["candidate_commit"]
                    and prior.get("profile_id") == result["profile_id"]):
                result["engine_verified"] = prior.get("engine_verified")
                if result["engine_verified"] is False:
                    result["errors"].extend(e for e in prior.get("errors", []) if e not in result["errors"])
        by_policy[run_id.rsplit("_s", 1)[0]].append({"id": run_id, **result})
    for path in sorted(out_dir.glob("*.summary.json")):
        row = json.loads(path.read_text(encoding="utf-8"))
        if row["id"] not in seen:
            by_policy[row["id"].rsplit("_s", 1)[0]].append(row)
    lines = ["| 정책 | 런 | 엔딩 분포 | M24 중앙 | M48 중앙 | M60 중앙 | 4주+ 공백 평균 개수/전체 최장 주 | 결정 없는 달(평균) | 체력/정신 최저(중앙) | 현금 최저(중앙) |",
             "|---|---:|---|---:|---:|---:|---:|---:|---:|---:|"]
    detail = ["", "| 런 | 측정 커밋 | 마지막 정산 주 | 결말 주 | 엔딩 | M24 | M48 | M60 | 최장 공백 | 결정 없는 달 | 몸 경고 공백(주) | 체력/정신 최저 | 현금 최저 | 엔진 종료 | 오류 |",
              "|---|---|---:|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|"]
    ladder = ["", "| 런 | 월 | 순자산(원) | 대출잔액(원) | 해당 기간의 사다리 선택·대출매수 |",
              "|---|---:|---:|---:|---|"]
    market_table = ["", "| 런 | 관측 주 | 코인 열풍(주) | 강남 상승기(주) | 첫 매매판(주) | 매매판 방문 | 매수·대출매수·매도 체결 | 최대 주택대출 |",
                    "|---|---:|---:|---:|---:|---:|---|---:|"]
    for name, rows in sorted(by_policy.items()):
        endings = Counter(r["ending"] for r in rows)
        def med(key: str) -> str:
            vals = [r[key] for r in rows if r[key] is not None]
            return fmt_won(statistics.median(vals)) if vals else "—"
        measured = all(r.get("rhythm_trace_complete") for r in rows)
        gap_n = f"{statistics.mean(len(r['gaps_ge4']) for r in rows):.1f}" if measured else "—"
        gap_max = max(r["longest_gap"] for r in rows) if measured else "—"
        nodec = "—"
        if measured and all(r.get("decision_free_months") is not None for r in rows):
            nodec = f"{statistics.mean(r['months_no_decision'] for r in rows):.1f}"
        dist = ", ".join(f"{k} {v}" for k, v in endings.most_common())
        def med_num(key: str) -> str:
            vals = [r[key] for r in rows if r.get(key) is not None]
            return f"{statistics.median(vals):.0f}" if vals else "—"
        lines.append(f"| {name} | {len(rows)} | {dist} | {med('m24')} | {med('m48')} | {med('m60')} | "
                     f"{gap_n}/{gap_max} | {nodec} | {med_num('health_min')}/{med_num('mental_min')} | "
                     f"{med('cash_min') if any(r.get('cash_min') is not None for r in rows) else '—'} |")
        for r in rows:
            complete = r.get("rhythm_trace_complete")
            gap = r["longest_gap"] if complete else "—"
            missing = r.get("decision_free_months") if complete else None
            nodec_count = len(missing) if missing is not None else "—"
            warning = r.get("longest_body_warning_gap") if complete else None
            if r.get("engine_verified") is True and complete and not r.get("errors"):
                for month, cp in sorted(r.get("capital_checkpoints", {}).items(), key=lambda item: int(item[0])):
                    debt = sum(cp["loans"].values())
                    choices = ", ".join(cp["decisions"]) or "—"
                    ladder.append(f"| {r['id']} | {month} | {cp['net_assets']:,.0f} | {debt:,.0f} | {choices} |")
            market = r.get("market")
            if market is not None:
                visits = market["board_weeks"]
                counts = "/".join(str(market["order_fills"].get(side, 0)) for side in ("buy", "mortgage", "sell"))
                market_table.append(f"| {r['id']} | {market['observed_weeks']} | {len(market['mania_weeks'])} | "
                                    f"{len(market['gangnam_boom_weeks'])} | {visits[0] if visits else '—'} | "
                                    f"{len(visits)} | {counts} | {fmt_won(market['peak_mortgage'])} |")
            commit = (r.get("candidate_commit") or "")[:8] or "—"
            engine = {True: "통과", False: "오류"}.get(r.get("engine_verified"), "미확인")
            terminal = r.get("terminal_week") or "—"
            detail.append(f"| {r['id']} | {commit} | {r['last_week']} | {terminal} | {r['ending']} | {fmt_won(r['m24'])} | "
                          f"{fmt_won(r['m48'])} | {fmt_won(r['m60'])} | {gap} | "
                          f"{nodec_count} | {warning if warning is not None else '—'} | {r.get('health_min')}/{r.get('mental_min')} | "
                          f"{fmt_won(r.get('cash_min'))} | {engine} | {'; '.join(r['errors'])} |")
    total = Counter(r["ending"] for rows in by_policy.values() for r in rows)
    n = sum(total.values()) or 1
    top = total.most_common(1)[0] if total else ("—", 0)
    lines.append("")
    lines.append(f"전체 {n}런, 서로 다른 엔딩 {len(total)}종, 최다 엔딩 {top[0]} {top[1] / n:.0%}.")
    return "\n".join(lines + detail + (market_table if len(market_table) > 3 else []) + (ladder if len(ladder) > 3 else []))


def ladder_status(out_dir: Path, destination) -> None:
    schedule = json.loads((out_dir / "ladder_profiles.json").read_text(encoding="utf-8"))
    campaign_log = out_dir / "runner.log"
    exits = dict(re.findall(r"^(\S+) exit=(\d+) ", campaign_log.read_text(), re.MULTILINE)) if campaign_log.exists() else {}
    writer = csv.writer(destination, delimiter="\t", lineterminator="\n")
    months = (12, 24, 36, 44, 48, 52, 60)
    header = ["profile", "seed", "status", "engine_exit", "last_closed_week", "ending",
              "elapsed_seconds", "candidate", "trace_sha256", "board_visits", "order_fills"]
    for month in months:
        header.extend([f"M{month}_net_won", f"M{month}_loans_won", f"M{month}_decisions"])
    header.extend(["ending_net_won", "lifetime_peak_net_won", "terminal_autosave_sha256"])
    writer.writerow(header)
    for profile in schedule["profiles"]:
        pid = profile["id"]
        summary_path = out_dir / (pid + ".summary.json")
        engine_log = out_dir / (pid + ".engine.log")
        result = {}
        if summary_path.exists():
            result = json.loads(summary_path.read_text(encoding="utf-8"))
        if not result or not (out_dir / (pid + ".jsonl.xz")).is_file():
            status = "started_or_interrupted" if engine_log.exists() else "pending"
        elif result.get("engine_verified") and result.get("rhythm_trace_complete") and not result.get("errors"):
            if result.get("terminal_receipt"):
                status = "w240_before_settlement"
            else:
                status = "m60" if result["last_week"] == 240 else "early_ending"
        else:
            status = "failed"
        market = result.get("market") or {}
        exit_code = result.get("engine_exit_code", exits.get(pid))
        if exit_code is None and result.get("engine_verified") is True:
            exit_code = 0
        row = [pid, profile["seed"], status, exit_code,
               result.get("last_week"), result.get("ending"), result.get("elapsed_seconds"),
               result.get("candidate_commit"), result.get("trace_sha256"),
               len(market["board_weeks"]) if "board_weeks" in market else None,
               json.dumps(market["order_fills"], sort_keys=True) if "order_fills" in market else None]
        checkpoints = result.get("capital_checkpoints") or {}
        derived = out_dir / (pid + ".milestones.json")
        if derived.is_file():
            extra = json.loads(derived.read_text(encoding="utf-8"))
            if extra.get("sha256") == result.get("trace_sha256"):
                checkpoints = extra["checkpoints"]
        for month in months:
            checkpoint = checkpoints.get(str(month))
            if checkpoint:
                row.extend([checkpoint["net_assets"], json.dumps(checkpoint["loans"], sort_keys=True),
                            " | ".join(checkpoint["decisions"])])
            else:
                row.extend([None, None, None])
        final = result.get("final") or {}
        receipt = result.get("terminal_receipt") or {}
        row.extend([final.get("total_assets"), final.get("lifetime_peak_net_won"), receipt.get("autosave_sha256")])
        writer.writerow(row)


def ladder_bands(out_dir: Path, destination) -> None:
    table = io.StringIO()
    ladder_status(out_dir, table)
    table.seek(0)
    policies = defaultdict(list)
    for row in csv.DictReader(table, delimiter="\t"):
        policies[row["profile"].rsplit("_s", 1)[0]].append(row)
    writer = csv.writer(destination, delimiter="\t", lineterminator="\n")
    months = (12, 24, 36, 44, 48, 52, 60)
    header = ["policy", "scheduled", "verified", "early_endings", "failed", "m60_at_least_3bn",
              "m60_negative", "no_board", "endings"]
    for month in months:
        header.extend([f"M{month}_observed", f"M{month}_median_net_won"])
    header.extend(["w240_before_settlement", "terminal_net_observed", "terminal_net_at_least_3bn", "lifetime_peak_observed", "lifetime_peak_at_least_3bn"])
    writer.writerow(header)
    for policy, rows in policies.items():
        verified = [r for r in rows if r["status"] in ("m60", "early_ending", "w240_before_settlement")]
        finals = [float(r["M60_net_won"]) for r in verified if r["M60_net_won"]]
        endings = Counter(r["ending"] for r in verified)
        result = [policy, len(rows), len(verified), sum(r["status"] == "early_ending" for r in verified),
                  sum(r["status"] == "failed" for r in rows), sum(v >= 3_000_000_000 for v in finals),
                  sum(v < 0 for v in finals), sum(r["board_visits"] == "0" for r in verified),
                  json.dumps(endings, sort_keys=True, ensure_ascii=False)]
        for month in months:
            values = [float(r[f"M{month}_net_won"]) for r in verified if r[f"M{month}_net_won"]]
            result.extend([len(values), statistics.median(values) if values else None])
        result.append(sum(r["status"] == "w240_before_settlement" for r in verified))
        for column in ("ending_net_won", "lifetime_peak_net_won"):
            amounts = [float(r[column]) for r in verified if r.get(column)]
            result.extend([len(amounts), sum(value >= 3_000_000_000 for value in amounts)])
        writer.writerow(result)


def main() -> int:
    global ROOT
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("profiles")
    p.add_argument("--seeds", type=int, default=3)
    p.add_argument("--explore", type=float, default=0.15)
    r = sub.add_parser("run")
    r.add_argument("--out", type=Path, required=True)
    r.add_argument("--capture-romance", action="store_true",
                   help="Save each first reachable heroine choice to an isolated replay directory.")
    r.add_argument("--only", default="", help="comma-separated profile ids or policy names")
    r.add_argument("--bank-access-probe", action="store_true", help="Measure the skilled reader prioritizing earned private-bank access")
    r.add_argument("--ladder-samples", type=int, help="Run N real games, round-robin across the six capital ladder policies; retain lossless XZ traces")
    r.add_argument("--fixed-fps", type=int, help="Run ladder games with the specified Godot fixed frame rate")
    r.add_argument("--resume", action="store_true", help="Verify and reuse completed ladder seeds; archive interrupted attempts")
    r.add_argument("--candidate-root", type=Path, help="Clean product checkout for an exact ladder campaign")
    r.add_argument("--jobs", type=int, default=3)
    r.add_argument("--timeout", type=int, default=6000)
    s = sub.add_parser("summary")
    s.add_argument("--out", type=Path, required=True)
    bands = sub.add_parser("ladder-bands", help="Export verified policy medians and denominators as TSV")
    bands.add_argument("--out", type=Path, required=True)
    status = sub.add_parser("ladder-status", help="Export all scheduled seeds and their persisted year-end receipts as TSV")
    status.add_argument("--out", type=Path, required=True)
    sub.add_parser("check", help="the committed profiles equal a fresh `profiles` build")
    replay = sub.add_parser("replay-romance", help="replay one choice-phase slot from --capture-romance")
    replay.add_argument("--profile", required=True)
    replay.add_argument("--save", type=Path, required=True)
    replay.add_argument("--pick", type=int, required=True, help="Zero-based ordinal among visible choices")
    replay.add_argument("--locale", default="ko", choices=["ko", "en", "ja", "zh-CN", "zh-TW"])
    replay.add_argument("--out", type=Path, required=True, help="New JSON receipt file")
    args = ap.parse_args()
    if args.cmd == "ladder-bands":
        ladder_bands(args.out, sys.stdout)
        return 0
    if args.cmd == "ladder-status":
        ladder_status(args.out, sys.stdout)
        return 0
    if args.cmd == "replay-romance":
        if not args.save.is_file() or args.pick < 0 or args.out.exists():
            ap.error("replay needs an existing save, a nonnegative pick and a new receipt path")
        args.out.parent.mkdir(parents=True, exist_ok=True)
        namespace = "GangnamDream_StoryNameplateQA_" + secrets.token_hex(16)
        env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE=namespace,
                   ROMANCE_SOURCE_SAVE=str(args.save.resolve()), ROMANCE_PROFILE=args.profile,
                   ROMANCE_PICK=str(args.pick), ROMANCE_PAIR_OUT=str(args.out.resolve()),
                   ROMANCE_LANGUAGE=args.locale)
        command = [os.environ.get("GODOT", "godot"), "--headless", "--fixed-fps", "60",
                   "--path", str(ROOT), "--script", "res://tools/StoryNameplateBootstrap.gd",
                   "--scene", "res://tools/RomanceChoiceReplay.tscn"]
        return subprocess.run(command, cwd=ROOT, env=env).returncode
    if args.cmd == "check":
        expected = json.dumps(build_profiles(3, 0.15), ensure_ascii=False, indent=2) + "\n"
        if PROFILES.read_text(encoding="utf-8") != expected:
            print("FULL_STORY_POLICY_PROFILES_STALE: run `profiles` and commit", file=sys.stderr)
            return 1
        count = len(json.loads(expected)["profiles"])
        print(f"FULL_STORY_POLICY_PROFILES_OK profiles={count}")
        return 0
    if args.cmd == "profiles":
        PROFILES.write_text(json.dumps(build_profiles(args.seeds, args.explore), ensure_ascii=False,
                                       indent=2) + "\n", encoding="utf-8")
        print(f"wrote {PROFILES.relative_to(ROOT)}")
        return 0
    if args.cmd == "run":
        if args.fixed_fps is not None and args.fixed_fps < 1:
            ap.error("--fixed-fps must be positive")
        if args.resume or args.candidate_root or args.fixed_fps is not None:
            if args.ladder_samples is None:
                ap.error("--resume, --candidate-root and --fixed-fps require --ladder-samples")
        if args.candidate_root:
            ROOT = args.candidate_root.resolve(strict=True)
        if git("status", "--porcelain"):
            print("refusing to run on a dirty tree (trace identity must be clean)", file=sys.stderr)
            return 2
        args.out.mkdir(parents=True, exist_ok=True)
        ladder = args.ladder_samples is not None
        if args.bank_access_probe and not ladder:
            ap.error("--bank-access-probe requires --ladder-samples")
        with ladder_lock(args.out) if ladder else nullcontext():
            profiles_path = PROFILES
            if ladder:
                if (args.out / "ladder_profiles.json").exists() and not args.resume:
                    ap.error("existing ladder schedule: use --resume or a new output directory")
                if args.ladder_samples < 1 or args.capture_romance:
                    ap.error("ladder runs require a positive sample count and ordinary policy mode")
                document = build_ladder_profiles(args.ladder_samples)
                if args.bank_access_probe:
                    for row in document["profiles"]:
                        if row.get("trading_strategy") == "mania_reader":
                            row["bank_access_probe"] = True
                profiles_path = args.out.resolve() / "ladder_profiles.json"
                encoded = json.dumps(document, ensure_ascii=False, indent=2) + "\n"
                if profiles_path.exists() and profiles_path.read_text(encoding="utf-8") != encoded:
                    ap.error("output directory contains a different ladder schedule")
                if not profiles_path.exists():
                    profiles_path.write_text(encoded, encoding="utf-8")
            ids = [row["id"] for row in json.loads(profiles_path.read_text(encoding="utf-8"))["profiles"]]
            if args.only:
                wanted = [w.strip() for w in args.only.split(",") if w.strip()]
                ids = [i for i in ids if i in wanted or i.rsplit("_s", 1)[0] in wanted]
            if not ids:
                ap.error("no matching policy profiles")
            if ladder:
                commit = git("rev-parse", "HEAD")
                pin = args.out / "candidate_commit.txt"
                if pin.exists() and pin.read_text().strip() != commit:
                    ap.error("output directory belongs to a different candidate commit")
                if not pin.exists():
                    # Older campaigns predate the pin. Validate existing trace headers before adoption.
                    for path in [*args.out.glob("*.jsonl"), *args.out.glob("*.jsonl.xz")]:
                        opener = lzma.open if path.suffix == ".xz" else open
                        with opener(path, "rb") as stream:
                            header = stream.readline()
                        if header and json.loads(header).get("candidate_commit") != commit:
                            ap.error("existing trace belongs to a different candidate commit")
                    pin.write_text(commit + "\n")
                timing_path = args.out / "campaign_timing.json"
                if timing_path.exists():
                    if json.loads(timing_path.read_text()).get("fixed_fps") != args.fixed_fps:
                        ap.error("existing campaign uses a different frame rate")
                else:
                    timing_path.write_text(json.dumps({"fixed_fps": args.fixed_fps}) + "\n")
                if args.resume:
                    ids = [pid for pid in ids if not resume_ladder_profile(args.out, pid, commit, profiles_path)]
            failed = False
            with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
                for pid, code, tail in pool.map(lambda i: run_one(i, args.out, args.timeout, args.capture_romance, profiles_path, ladder, args.fixed_fps), ids):
                    print(f"{pid} exit={code} {tail}", flush=True)
                    failed |= code != 0
            return int(failed)
    print(summary(args.out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
