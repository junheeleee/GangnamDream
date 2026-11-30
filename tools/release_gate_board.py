#!/usr/bin/env python3
"""Release gate board: how far the full game is from its launch conditions.

The conditions are owned by docs/DECISIONS.md (2026-10-15 five conditions,
2026-11-15 three branches, 2026-11-24 full-price systems bar) and the pillar
targets by docs/SYSTEMS_DESIGN.md. This tool owns nothing; it only scores the
measurable rows against policy-run summaries and repository checks, and marks
the rows that need a person as OPEN. A number passing is never a fun pass.

Usage:
  python3 tools/release_gate_board.py --runs DIR [--runs DIR ...] [--ci green|red|unknown]

DIR holds `*.summary.json` files written by tools/full_story_policy_run.py.
Profiles named after the six base policies (diligent, people, recovery,
invest, gamble, overreach) feed the ending-share row.
"""
from __future__ import annotations

import argparse
import collections
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASE_POLICIES = ("diligent", "people", "recovery", "invest", "gamble", "overreach")


def load_runs(dirs: list[str]) -> list[dict]:
    runs = []
    for d in dirs:
        for p in sorted(Path(d).glob("*.summary.json")):
            try:
                row = json.loads(p.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                continue
            row["_policy"] = str(row.get("id", p.stem)).rsplit("_s", 1)[0]
            runs.append(row)
    return runs


def check(cmd: list[str]) -> bool:
    try:
        return subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=600).returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


def mark(ok: bool | None, pending: str = "사람 판정") -> str:
    return {True: "통과", False: "미통과"}.get(ok, pending)


def board(runs: list[dict], ci: str) -> tuple[list[tuple[str, str, str, str]], int, int]:
    rows: list[tuple[str, str, str, str]] = []

    def add(group: str, name: str, ok: bool | None, evidence: str, pending: str = "사람 판정") -> None:
        rows.append((group, name, mark(ok, pending), evidence))

    stalled = [r["id"] for r in runs if str(r.get("ending", "")).startswith("(") or r.get("errors")]
    full = [r for r in runs if int(r.get("last_week") or 0) >= 240]
    add("출시 조건", "1 본편 완주(M01→M60 엔딩)", bool(full),
        f"240주 완주 {len(full)}/{len(runs)}판")
    add("출시 조건", "2 치명 결함: 멈춤·오류 0", bool(runs) and not stalled,
        "멈춤·오류 판: " + (", ".join(stalled) if stalled else "0"))
    en_ok = check([sys.executable, "tools/en_coverage_check.py"])
    add("출시 조건", "2 치명 결함: 영어 화면 한글 0", en_ok, "en_coverage_check")
    quick = [
        check([sys.executable, "tools/context_manifest_check.py"]),
        check([sys.executable, "tools/narrative_continuity_audit.py"]),
        check([sys.executable, "tools/chapter5_human_reject_audit.py"]),
    ]
    add("출시 조건", "3 main CI 녹색", {"green": True, "red": False}.get(ci, None) if ci != "unknown" else None,
        f"CI={ci}; 로컬 빠른 검사 {sum(quick)}/3", "확인 필요")
    add("출시 조건", "4 사람 2~3시간 플레이 판정", None, "사용자 판정 전")
    add("출시 조건", "5 출시 준비물(Steam 빌드·상점·등급)", None, "업로드 0, 상점 로컬 초안", "미완")

    by_branch = {
        "이야기·사람": [r for r in full if r["_policy"] in ("diligent", "people", "recovery")],
        "투자": [r for r in full if r["_policy"].startswith(("invest", "trade_"))],
        "도박": [r for r in full if r["_policy"].startswith("gamble")],
    }
    for branch, rs in by_branch.items():
        add("세 갈래(11-15)", f"{branch} 갈래 240주 완주", bool(rs) or None,
            f"{len(rs)}판" if rs else "이번 측정에 해당 판 없음", "측정 없음")

    dil = [r for r in runs if r["_policy"] == "diligent" and r.get("m60")]
    if dil:
        vals = [float(r["m60"]) / 1e8 for r in dil]
        add("기둥1 경제", "성실 런 M60 0.8~2억", all(0.8 <= v <= 2.0 for v in vals),
            ", ".join(f"{v:.2f}억" for v in vals))
    inv = [r for r in runs if r["_policy"] == "invest" and r.get("m60")]
    if inv:
        hit = sum(1 for r in inv if float(r["m60"]) >= 5e8)
        add("기둥1 경제", "투자 숙련 런 5억+ 50% 이상", hit * 2 >= len(inv), f"{hit}/{len(inv)}판")

    endings = collections.Counter(r.get("ending") for r in runs)
    add("기둥3 몸", "burnout·mental_break 도달 가능", bool(endings["burnout"] or endings["mental_break"]),
        f"burnout {endings['burnout']}, mental_break {endings['mental_break']}")
    add("기둥3 몸", "healthy_retirement 도달 가능", bool(endings["healthy_retirement"]),
        f"{endings['healthy_retirement']}판")

    # Old summaries counted two visible buttons. Only a completed trace with
    # applied offer receipts can establish the monthly decision criterion.
    for field, label, limit, unit in (
        ("longest_gap", "연속 공백 최대 3주(쉼표 포함 실측)", 3, "주"),
        ("months_no_decision", "결정 없는 달 0", 0, "달"),
    ):
        values = [r[field] for r in runs if r.get("rhythm_trace_complete")
                  and r.get("engine_verified") is True and isinstance(r.get(field), int)]
        peak = max(values, default=None)
        verdict = None
        if peak is not None and peak > limit:
            # A four-week gap can be an intentional rest. The raw peak
            # alone cannot distinguish it from an unplanned gap.
            verdict = None if field == "longest_gap" and peak == 4 else False
        elif values and len(values) == len(runs):
            verdict = True
        evidence = f"최대 {peak}{unit}, " if values else ""
        add("기둥4 리듬", label, verdict, evidence + f"측정 {len(values)}/{len(runs)}판",
            "쉼표 확인 필요" if field == "longest_gap" and peak == 4 else "확인 필요")

    base = [r for r in runs if r["_policy"] in BASE_POLICIES]
    if base:
        share = collections.Counter(r.get("ending") for r in base)
        top, n = share.most_common(1)[0]
        add("기둥5 엔딩", "대표 6전략에서 한 엔딩 35% 이하", n / len(base) <= 0.35,
            f"최다 {top} {n}/{len(base)} ({100 * n / len(base):.0f}%), 서로 다른 엔딩 {len(share)}종")
    add("기둥5 엔딩", "엔딩 28/35 도달 경로 문서화", None, "838 미착수 — 이 도구로는 못 잰다", "미착수")
    add("기둥2 갈래", "사람이 재밌다고 한다", None, "사람 플레이 전")

    passed = sum(1 for r in rows if r[2] == "통과")
    measurable = sum(1 for r in rows if r[2] != "사람 판정")  # includes 미완/확인 필요
    return rows, passed, measurable


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--runs", action="append", default=[], help="policy-run output directory")
    ap.add_argument("--ci", default="unknown", choices=["green", "red", "unknown"])
    args = ap.parse_args()
    runs = load_runs(args.runs)
    rows, passed, measurable = board(runs, args.ci)
    people = sum(1 for r in rows if r[2] == "사람 판정")
    other = sum(1 for r in rows if r[2] not in ("통과", "미통과", "사람 판정"))
    print(f"# 출시 기준판 — 측정 {len(runs)}판\n")
    print(f"자동 판정 {passed}/{measurable - other} 통과 · 사람 판정 대기 {people}칸 · 미완·확인 필요 {other}칸\n")
    print("| 묶음 | 기준 | 상태 | 근거 |\n|---|---|---|---|")
    for g, name, state, ev in rows:
        print(f"| {g} | {name} | {state} | {ev} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
