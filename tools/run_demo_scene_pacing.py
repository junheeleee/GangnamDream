#!/usr/bin/env python3
"""Check the public month cards and story pacing, each in fresh player storage."""
import argparse
import os
from pathlib import Path
import subprocess
import uuid

ROOT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", type=Path, help="save 30 rendered 1280×800 month cards")
    parser.add_argument("--executable", default=os.environ.get("GODOT", "godot"))
    options = parser.parse_args()
    for scene, marker in [("DemoMonthCardCheck", "DEMO_MONTH_CARD_CHECK_OK"),
                          ("DemoScenePacingCheck", "DEMO_SCENE_PACING_OK")]:
        env = dict(os.environ,
                   STORY_NAMEPLATE_QA_NAMESPACE="GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex,
                   STORY_DEMO_QA_BOOTSTRAP_NAME="GangnamDream_StoryDemo_RuntimeQA_" + uuid.uuid4().hex,
                   STORY_DEMO_ALLOW_ISOLATED_QA="1")
        flags = ["--headless"]
        if options.capture and scene == "DemoMonthCardCheck":
            env["MONTH_CARD_CAPTURE"] = str(options.capture.resolve())
            flags = ["--resolution", "1280x800", "--rendering-method", "gl_compatibility"]
        command = [options.executable, *flags, "--path", str(ROOT), "--script",
                   "res://tools/StoryNameplateBootstrap.gd", f"res://tools/{scene}.tscn", "--"]
        if scene == "DemoMonthCardCheck":
            command.append("--demo-build")
        result = subprocess.run(command, env=env, text=True, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, timeout=90)
        print(result.stdout, end="")
        if result.returncode or marker not in result.stdout or "ERROR:" in result.stdout:
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
