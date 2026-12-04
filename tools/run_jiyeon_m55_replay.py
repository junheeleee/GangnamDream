#!/usr/bin/env python3
"""Play fresh full-game titles through Jiyeon's signed scope and W227 filing."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import gzip
import json
import os
from pathlib import Path
import shutil
import subprocess
import uuid

from full_story_policy_run import PROFILES, ROOT, git, profile_hash


def replay(engine, output, filing, revision, tree):
    profile = "romance_jiyeon_s02"
    trace = output / f"filing-{filing}.jsonl"
    log = output / f"filing-{filing}.log"
    env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE="GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex)
    command = [
        engine, "--headless", "--fixed-fps", "60", "--path", ROOT,
        "--script", "res://tools/StoryNameplateBootstrap.gd",
        "--scene", "res://tools/JiyeonM55Replay.tscn", "--",
        f"--profile={profile}", f"--profiles={PROFILES}", f"--trace-output={trace}",
        f"--candidate-commit={revision}", f"--candidate-tree={tree}", "--candidate-dirty=false",
        f"--profile-hash={profile_hash(profile)}", f"--jiyeon-filing={filing}",
    ]
    with log.open("w") as handle:
        result = subprocess.run(command, cwd=ROOT, env=env, stdout=handle,
                                stderr=subprocess.STDOUT, timeout=1800)
    if trace.is_file():
        with trace.open("rb") as source, gzip.open(str(trace) + ".gz", "wb", compresslevel=2) as compressed:
            shutil.copyfileobj(source, compressed)
        trace.unlink()
    raw = log.read_text()
    marker = "JIYEON_M55_REPLAY "
    reports = [json.loads(line[len(marker):]) for line in raw.splitlines() if line.startswith(marker)]
    if result.returncode or len(reports) != 1 or not reports[0]["success"] or any(
            text in raw for text in ("SCRIPT ERROR:", "ERROR:", "ObjectDB instances leaked")):
        raise RuntimeError(f"Jiyeon M55 replay failed; see {log}")
    return reports[0]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="new directory to store logs and compressed product traces")
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--filing", type=int, nargs="+", choices=(0, 1, 2), default=[0, 1, 2],
                        help="withdraw (0), file within scope (1), or file outside scope (2)")
    args = parser.parse_args()
    if len(set(args.filing)) != len(args.filing):
        parser.error("Each filing choice needs its own output file.")
    if git("status", "--porcelain", "--untracked-files=no"):
        parser.error("Commit tracked changes before recording a source revision.")
    revision = git("rev-parse", "HEAD")
    tree = git("rev-parse", "HEAD^{tree}")
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    with ThreadPoolExecutor(max_workers=2) as workers:
        futures = [workers.submit(replay, args.godot, output, choice, revision, tree) for choice in args.filing]
        results = [future.result() for future in futures]
    (output / "result.json").write_text(json.dumps({"commit": revision, "runs": results}, indent=2) + "\n")
    print(f"JIYEON_M55_REPLAYS_OK {output}")


if __name__ == "__main__":
    main()
