#!/usr/bin/env python3
"""변경 파일에 필요한 감사만 골라 실행한다.

전체 `tools/audit.sh`는 순차 10분이다. 작은 단위를 많이 통과시키는
`docs/WORK_UNIT.md` 규격에서는 단위마다 10분을 낼 수 없으므로, 변경 파일에
실제로 영향받는 검사만 고른다.

  python3 tools/audit_select.py                 # 워킹 트리 변경 기준으로 실행
  python3 tools/audit_select.py --base main     # main 대비 변경 기준
  python3 tools/audit_select.py --list          # 실행하지 않고 목록만
  python3 tools/audit_select.py --lane story-map  # 승인된 명시 차선
  python3 tools/audit_select.py --verify        # audit.sh 검사가 전부 등록됐는지
  python3 tools/audit_select.py -- a.json b.gd  # 파일을 직접 지정

안전 기본값: 어떤 규칙에도 매칭되지 않는 변경이 있으면 전체 감사를 요구한다.
표적 감사는 전체 감사가 필요한 변경을 숨기지 않는다. 전체 감사는 활성 오더,
챕터 승인, RC가 명시한 때만 실행한다.
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import os
import re
import secrets
import shlex
import shutil
import subprocess
import sys
import tempfile
from contextlib import ExitStack
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCOPE = ROOT / "tools" / "audit_scope.json"
AUDIT_SH = ROOT / "tools" / "audit.sh"
GODOT_TIMEOUT_SECONDS = 720  # Same wall-clock limit as audit.sh run_limited.
GODOT_SUCCESS_RE = re.compile(r"(?m)^[A-Z][A-Z0-9_]*_OK(?:\s|$)")
GODOT_FATAL_RE = re.compile(
    r"SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|\bERROR:",
    re.IGNORECASE,
)
GODOT_ALLOWED_ERROR_RE = re.compile(
    r"ERROR:\s+[0-9]+ resources still in use at exit",
    re.IGNORECASE,
)


def load_scope() -> dict:
    with SCOPE.open(encoding="utf-8") as handle:
        return json.load(handle)


def changed_files(base: str | None) -> list[str]:
    if base:
        cmd = ["git", "diff", "--name-only", f"{base}...HEAD"]
    else:
        cmd = ["git", "status", "--porcelain"]
    out = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, check=False)
    if out.returncode != 0:
        return []
    files: list[str] = []
    for line in out.stdout.splitlines():
        line = line.rstrip()
        if not line:
            continue
        files.append(line[3:].strip() if not base else line.strip())
    return [f for f in files if f]


def matches(path: str, patterns: list[str]) -> bool:
    for pattern in patterns:
        if fnmatch.fnmatch(path, pattern):
            return True
        # "content/**" 는 content/ 아래 전부를 뜻한다.
        if pattern.endswith("/**") and path.startswith(pattern[:-2]):
            return True
        if pattern.startswith("**/") and fnmatch.fnmatch(Path(path).name, pattern[3:]):
            return True
    return False


def select(files: list[str], scope: dict) -> tuple[list[dict], list[str]]:
    checks = scope["checks"]
    selected: list[dict] = []
    unmatched: list[str] = []
    for lane in scope.get("fast_lanes", []):
        lane_paths = lane.get("paths", [])
        if files and lane_paths and all(matches(path, lane_paths) for path in files):
            return lane_checks(lane, scope, files), []
    for path in files:
        hit = False
        for check in checks:
            if matches(path, check["paths"]):
                hit = True
                if check not in selected:
                    selected.append(check)
        if not hit:
            unmatched.append(path)
    for always in scope.get("always", []):
        if not any(c["tool"] == always for c in selected):
            found = next((c for c in checks if c["tool"] == always), None)
            if found:
                selected.append(found)
    return selected, unmatched


def named_lane(name: str, scope: dict) -> dict | None:
    return next(
        (lane for lane in scope.get("fast_lanes", []) if lane.get("id") == name),
        None,
    )


def lane_checks(lane: dict, scope: dict, files: list[str]) -> list[dict]:
    # Keep narrow translation runs fast, while honoring cross-language contracts
    # for the scene files actually touched, including an explicitly named lane.
    requested = set(lane.get("tools", []))
    for rule in lane.get("include_on_change", []):
        if any(matches(path, rule["paths"]) for path in files):
            requested.update(rule["tools"])
    selected = [check for check in scope["checks"] if check["tool"] in requested]
    for always in scope.get("always", []):
        found = next((check for check in scope["checks"] if check["tool"] == always), None)
        if found and found not in selected:
            selected.append(found)
    return selected


def registered_tools(scope: dict) -> set[str]:
    # run_check는 `tool`에 인자를 붙여 쓸 수 있게 돼 있다(`X.py --flag`).
    # 대조는 audit.sh가 부르는 파일 이름과 하는 것이므로 첫 토큰만 본다.
    # 이 구분이 없으면 인자를 단 등록이 MISSING으로 잘못 잡힌다.
    tools = {c["tool"].split()[0] for c in scope["checks"]}
    tools |= {t.split()[0] for t in scope.get("always", [])}
    return tools


def audit_sh_tools() -> set[str]:
    text = AUDIT_SH.read_text(encoding="utf-8")
    found = set(re.findall(r"python3 (tools/[\w_]+\.py)", text))
    found |= set(re.findall(r"res://(tools/[\w]+\.tscn)", text))
    return found


def godot_failure_reason(exit_status: int, output: str, marker: str | None = None) -> str | None:
    if exit_status != 0:
        return f"Godot 종료코드 {exit_status}"
    if marker and not re.search(r"(?m)^" + re.escape(marker) + r"(?:\s|$)", output):
        return f"Godot 완료 마커 없음: {marker}"
    if not GODOT_SUCCESS_RE.search(output):
        return "Godot 성공 마커 없음"
    fatal_lines = [
        line for line in output.splitlines()
        if GODOT_FATAL_RE.search(line) and not GODOT_ALLOWED_ERROR_RE.search(line)
    ]
    if fatal_lines:
        return f"Godot 오류 출력 감지: {fatal_lines[0].strip()}"
    return None


def godot_guard_self_test() -> bool:
    cases = (
        (0, "SYNTHETIC_CHECK_OK", True),
        (0, "Godot Engine", False),
        (0, "SYNTHETIC_CHECK_OK\nSCRIPT ERROR: late failure", False),
        (0, "SYNTHETIC_CHECK_OK\nERROR: late failure", False),
        (7, "SYNTHETIC_CHECK_OK", False),
        (0, "SYNTHETIC_CHECK_OK\nERROR: 2 resources still in use at exit", True),
    )
    for exit_status, output, expected in cases:
        passed = godot_failure_reason(exit_status, output) is None
        if passed != expected:
            print(
                "AUDIT_SELECT_GODOT_GUARD_FAIL "
                f"exit={exit_status} expected={int(expected)} output={output!r}"
            )
            return False
    partial = "MANUAL_SAVE_ACTIVITY_SESSION_CHECK_OK"
    marker = "MANUAL_SAVE_CHECK_OK"
    if godot_failure_reason(0, partial, marker) is None or godot_failure_reason(
        0, partial + "\n" + marker + " slots=10", marker
    ) is not None:
        print("AUDIT_SELECT_GODOT_GUARD_FAIL partial manual save receipts")
        return False
    print(f"AUDIT_SELECT_GODOT_GUARD_OK cases={len(cases) + 2}")
    return True


def run_check(check: dict, godot: str | None) -> int:
    tool = check["tool"]
    parts = shlex.split(tool)
    tool_path = parts[0]
    tool_args = parts[1:]
    if check.get("godot") and not godot:
        print(f"  ⚠ {tool} — Godot 없음, 건너뜀")
        return 0
    godot_log_path: Path | None = None
    if tool_path.endswith(".tscn"):
        if not godot:
            print(f"  ⚠ {tool} — Godot 없음, 건너뜀")
            return 0
        log_fd, log_name = tempfile.mkstemp(prefix="gangnam-audit-select-", suffix=".log")
        os.close(log_fd)
        godot_log_path = Path(log_name)
        cmd = [
            godot,
            "--headless",
            "--quit-after",
            str(check.get("quit_after_frames", 3600)),
            "--log-file",
            str(godot_log_path),
        ]
        if check.get("pre_autoload_qa"):
            cmd.extend(["--script", "res://tools/StoryNameplateBootstrap.gd", "--scene"])
        cmd.append(f"res://{tool_path}")
        scene_args = check.get("args", [])
        if scene_args:
            cmd.extend(["--", *scene_args])
    elif tool_path.endswith(".py"):
        cmd = ["python3", tool_path, *tool_args]
    elif tool_path.endswith(".sh"):
        # Some tracked scripts are 0644; run them through bash so a missing
        # executable bit cannot abort the whole selection.
        cmd = ["bash", tool_path, *tool_args]
    else:
        cmd = [tool_path, *tool_args]
    arg_label = ""
    if tool_path.endswith(".tscn") and check.get("args"):
        arg_label = " -- " + " ".join(check["args"])
    print(f"● {tool}{arg_label}")
    child_env = os.environ.copy()
    if godot:
        child_env["GODOT"] = godot
    with ExitStack() as resources:
        if check.get("pre_autoload_qa"):
            # These checks validate user:// before any save autoload can run.
            home = Path(resources.enter_context(tempfile.TemporaryDirectory(prefix="gangnam-audit-home-")))
            child_env.update({
                "HOME": str(home), "XDG_DATA_HOME": str(home / "data"),
                "XDG_CONFIG_HOME": str(home / "config"), "XDG_CACHE_HOME": str(home / "cache"),
                "APPDATA": str(home / "appdata"), "LOCALAPPDATA": str(home / "localappdata"),
                "STORY_NAMEPLATE_QA_NAMESPACE": "GangnamDream_StoryNameplateQA_" + secrets.token_hex(16),
            })
        try:
            proc = subprocess.run(
                cmd, cwd=ROOT, capture_output=True, text=True, check=False, env=child_env,
                timeout=GODOT_TIMEOUT_SECONDS if godot_log_path else None,
            )
        except subprocess.TimeoutExpired:
            # Keep the engine log and its last completed case for investigation.
            print(f"  ✗ {tool} 제한 시간 {GODOT_TIMEOUT_SECONDS}초 초과 · 로그 {godot_log_path}")
            return 1
    displayed_output = "\n".join(
        part for part in (proc.stdout, proc.stderr) if part
    )
    log_output = ""
    if godot_log_path is not None:
        try:
            log_output = godot_log_path.read_text(encoding="utf-8", errors="replace")
        finally:
            godot_log_path.unlink(missing_ok=True)
    combined_output = "\n".join(
        part for part in (displayed_output, log_output) if part
    )
    tail = displayed_output.strip().splitlines()
    for line in tail[-3:]:
        print(f"    {line}")
    if tool_path.endswith(".tscn"):
        reason = godot_failure_reason(proc.returncode, combined_output, check.get("success_marker"))
        if reason is not None:
            print(f"  ✗ {tool} 실패 — {reason}")
            return 1
        if check.get("success_marker"):
            print(f"    {check['success_marker']} 확인")
    if proc.returncode != 0:
        print(f"  ✗ {tool} 실패 (exit {proc.returncode})")
    return proc.returncode


def main() -> int:
    parser = argparse.ArgumentParser(add_help=True)
    parser.add_argument("--base", help="이 ref 대비 변경을 본다 (예: main)")
    parser.add_argument("--list", action="store_true", help="실행하지 않고 목록만")
    parser.add_argument("--lane", help="audit_scope.json에 선언된 명시 검사 차선")
    parser.add_argument("--verify", action="store_true",
                        help="audit.sh의 검사가 전부 등록됐는지 확인")
    parser.add_argument("files", nargs="*", help="파일을 직접 지정")
    args = parser.parse_args()

    scope = load_scope()

    if args.lane and (args.base or args.files):
        parser.error("--lane은 --base 또는 직접 파일 목록과 함께 쓸 수 없다")

    if args.verify:
        guard_ok = godot_guard_self_test()
        missing = sorted(audit_sh_tools() - registered_tools(scope))
        configured = {check["tool"] for check in scope["checks"]}
        for lane in scope.get("fast_lanes", []):
            for rule in lane.get("include_on_change", []):
                for tool in sorted(set(rule["tools"]) - configured):
                    print(f"Unknown conditional check in {lane['id']}: {tool}")
                    return 1
        stale = sorted(registered_tools(scope) - audit_sh_tools())
        for tool in missing:
            print(f"MISSING {tool} — audit.sh에 있으나 audit_scope.json에 없음")
        for tool in stale:
            if (ROOT / tool).exists():
                print(f"EXTRA   {tool} — scope에 있으나 audit.sh가 부르지 않음")
        if missing or not guard_ok:
            print(
                "AUDIT_SCOPE_VERIFY_FAIL "
                f"missing={len(missing)} godot_guard={int(guard_ok)}"
            )
            return 1
        print(f"AUDIT_SCOPE_VERIFY_OK registered={len(registered_tools(scope))}")
        return 0

    files = args.files or changed_files(args.base)
    if args.lane:
        lane = named_lane(args.lane, scope)
        if lane is None:
            available = ", ".join(
                sorted(str(item.get("id")) for item in scope.get("fast_lanes", []) if item.get("id"))
            ) or "없음"
            print(f"알 수 없는 검사 차선: {args.lane} (사용 가능: {available})")
            return 2
        owned_paths = lane.get("owned_paths", [])
        outside = [path for path in files if owned_paths and not matches(path, owned_paths)]
        if outside:
            print(f"검사 차선 {args.lane} 범위 밖 변경:")
            for path in outside:
                print(f"    {path}")
            print("  → 명시 차선으로 숨기지 말고 일반 영향 검사를 사용한다.")
            return 2
        selected = lane_checks(lane, scope, files)
        unmatched: list[str] = []
        print(f"명시 검사 차선 {args.lane} → 검사 {len(selected)}개")
    else:
        if not files:
            print("변경 없음 — 실행할 검사 없음")
            return 0
        selected, unmatched = select(files, scope)
        print(f"변경 파일 {len(files)}개 → 검사 {len(selected)}개")
    if unmatched:
        print()
        print("⚠ 매칭 규칙이 없는 변경:")
        for path in unmatched:
            print(f"    {path}")
        print("  → 안전을 위해 전체 감사가 필요하다: ./tools/audit.sh")
        print("  → 이 경로가 앞으로도 쓰인다면 tools/audit_scope.json에 규칙을 추가한다.")
        if not args.list:
            return 2

    for check in selected:
        print(f"  · {check['tool']}  — {check['why']}")
    if args.list:
        return 0

    godot = os.environ.get("GODOT") or shutil.which("godot")
    if not godot and any(c.get("godot", False) for c in selected):
        print("\n⚠ Godot 없음 — 런타임 검사는 건너뛴다. 배치 마감 전 CI에서 확인할 것.")

    print()
    failed = [c["tool"] for c in selected if run_check(c, godot) != 0]

    print()
    if failed:
        print("❌ 표적 감사 실패:")
        for tool in failed:
            print(f"   - {tool}")
        return 1
    print(f"✅ 표적 감사 통과 ({len(selected)}개)")
    print("   전체 감사는 활성 오더·챕터 승인·RC가 요구할 때만 실행한다.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
