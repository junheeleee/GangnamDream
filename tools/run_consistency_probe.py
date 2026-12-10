#!/usr/bin/env python3
"""Run ConsistencyProbe year-1 policy runs for the scene presupposition audit.

usage: GODOT=/path/to/godot python3 tools/run_consistency_probe.py OUT_DIR [--jobs N] [--profiles a,b] [--end-week 96]
Then:  python3 tools/scene_presupposition_audit.py --runs OUT_DIR

Each run prints STATE (live state at scene entry), SURF (each visible page)
and CHOICE lines to OUT_DIR/<profile>.log and stops after the W48 year card (or after --end-week).
Default profiles: every profile in tools/full_story_policy_profiles.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import subprocess
import time
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PROFILES = ROOT / "tools" / "full_story_policy_profiles.json"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("out", type=Path)
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--profiles", default="")
    ap.add_argument("--end-week", type=int, default=48)
    args = ap.parse_args()
    godot = os.environ.get("GODOT", "godot")
    args.out = args.out.resolve()
    args.out.mkdir(parents=True, exist_ok=True)
    ids = [p for p in args.profiles.split(",") if p] or [
        p["id"] for p in json.loads(PROFILES.read_text(encoding="utf-8"))["profiles"]]
    sha = subprocess.check_output(["git", "-C", str(ROOT), "rev-parse", "HEAD"], text=True).strip()
    tree = subprocess.check_output(["git", "-C", str(ROOT), "rev-parse", "HEAD^{tree}"], text=True).strip()

    def run(profile: str) -> tuple[str, object, int]:
        trace = args.out / f"{profile}.jsonl"
        trace.unlink(missing_ok=True)
        env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE="GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex,
                   CONSISTENCY_END_WEEK=str(args.end_week))
        cmd = [godot, "--path", str(ROOT), "--headless", "--fixed-fps", "25",
               "--script", "res://tools/StoryNameplateBootstrap.gd",
               "--scene", "res://tools/ConsistencyProbe.tscn", "--",
               f"--profile={profile}", f"--profiles={PROFILES}", f"--trace-output={trace}",
               f"--candidate-commit={sha}", f"--candidate-tree={tree}", "--candidate-dirty=false",
               "--profile-hash=" + hashlib.sha256(PROFILES.read_bytes() + b"\0" + profile.encode()).hexdigest()]
        start = time.time()
        with (args.out / f"{profile}.log").open("w", encoding="utf-8") as handle:
            try:
                code: object = subprocess.run(cmd, env=env, stdout=handle, stderr=subprocess.STDOUT,
                                              timeout=1500).returncode
            except subprocess.TimeoutExpired:
                code = "timeout"
        return profile, code, int(time.time() - start)

    failed = False
    with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
        for profile, code, seconds in pool.map(run, ids):
            print(profile, code, seconds, flush=True)
            failed |= code != 0
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
