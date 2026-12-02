#!/usr/bin/env python3
"""Replay R3 from a previously recorded W195 calendar through a fresh engine."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parents[1]
SCENE = "res://tools/R3StoryInputCheck.tscn"


def extract_boundary(trace: Path, output: Path) -> str:
    digest = hashlib.sha256()
    boundary = None
    with trace.open("rb") as stream:
        for raw in stream:
            digest.update(raw)
            if boundary is None:
                record = json.loads(raw)
                if record.get("week") == 195 and record.get("record_type") == "week_open":
                    boundary = record["payload"]["state"]
    if boundary is None:
        raise ValueError("source must contain an actual W195 week_open")
    output.write_text(json.dumps(boundary, ensure_ascii=False), encoding="utf-8")
    return digest.hexdigest()


def run(godot: str, home: Path, boundary: Path, case: str, cold: bool, out: Path) -> None:
    label = f"{case}-{'restore' if cold else 'entry'}"
    log = out / f"{label}.log"
    engine_log = out / f"{label}.engine.log"
    env = {
        **os.environ, "HOME": str(home), "XDG_DATA_HOME": str(home / "data"),
        "XDG_CONFIG_HOME": str(home / "config"), "XDG_CACHE_HOME": str(home / "cache"),
        "R3_UI_BOUNDARY": str(boundary), "R3_UI_RESTORE": str(int(cold)), "R3_UI_CASE": case,
    }
    command = [
        godot, "--headless", "--path", str(ROOT), "--fixed-fps", "60",
        "--audio-driver", "Dummy", "--log-file", str(engine_log), SCENE,
    ]
    with log.open("w", encoding="utf-8") as stream:
        result = subprocess.run(command, env=env, cwd=ROOT, stdout=stream,
                                stderr=subprocess.STDOUT, timeout=480, check=False)
    marker = f"R3_INPUT_ENDING_OK case={case}" if cold else "R3_INPUT_SAVED result"
    console = log.read_text(encoding="utf-8")
    if result.returncode or marker not in console or any(
        token in console for token in ("SCRIPT ERROR:", "ERROR:", "ObjectDB instances leaked")
    ):
        raise RuntimeError(f"{label} failed; see {log}")
    print(next(line for line in console.splitlines() if line.startswith(marker)), flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--trace", type=Path, required=True, help="full-story trace containing W195")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="gd-r3-ui-") as tmp:
        stage = Path(tmp)
        boundary = stage / "w195.json"
        source_hash = extract_boundary(args.trace, boundary)
        print(f"R3_INPUT_FIXTURE W195 source_sha256={source_hash}", flush=True)
        for case in ("paid", "declined"):
            home = stage / case
            home.mkdir()
            run(args.godot, home, boundary, case, False, out)
            run(args.godot, home, boundary, case, True, out)


if __name__ == "__main__":
    main()
