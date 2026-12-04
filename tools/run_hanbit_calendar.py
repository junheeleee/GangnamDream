#!/usr/bin/env python3
"""Verify both Hanbit replies through the full-game title and fresh isolated saves."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import uuid

from full_story_policy_run import PROFILES, ROOT, git, profile_hash


def main():
    if git("status", "--porcelain"):
        raise RuntimeError("Commit the candidate before recording the full-game replay.")
    profile = "diligent_s01"
    with tempfile.TemporaryDirectory(prefix="gangnam-hanbit-") as directory:
        for mode in ("accept", "decline"):
            folder = Path(directory)
            namespace = "GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex
            log = folder / (mode + ".log")
            trace = folder / (mode + ".jsonl")
            cmd = [
                os.environ.get("GODOT", "godot"), "--headless", "--fixed-fps", "60",
                "--path", str(ROOT), "--log-file", str(log),
                "--script", "res://tools/StoryNameplateBootstrap.gd",
                "--scene", "res://tools/HanbitCalendarReplay.tscn", "--",
                f"--profile={profile}", f"--profiles={PROFILES}", f"--trace-output={trace}",
                "--candidate-commit=" + git("rev-parse", "HEAD"),
                "--candidate-tree=" + git("rev-parse", "HEAD^{tree}"), "--candidate-dirty=false",
                "--profile-hash=" + profile_hash(profile),
            ]
            if mode == "decline":
                cmd.append("--decline-hanbit")
            p = subprocess.run(cmd, cwd=ROOT, env=dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE=namespace),
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=300)
            output = p.stdout + (log.read_text() if log.exists() else "")
            rows = [json.loads(line.split(" ", 1)[1]) for line in p.stdout.splitlines()
                    if line.startswith("HANBIT_CALENDAR_REPLAY ")]
            if (p.returncode or len(rows) != 1 or rows[0]["errors"]
                    or any(key in output for key in ("SCRIPT ERROR:", "ERROR:", "ObjectDB instances leaked"))):
                raise RuntimeError(f"{mode} replay failed\n{output[-3500:]}")
            print(mode, json.dumps(rows[0], ensure_ascii=False))
    print("HANBIT_CALENDAR_REPLAYS_OK")


if __name__ == "__main__":
    main()
