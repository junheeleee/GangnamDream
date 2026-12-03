#!/usr/bin/env python3
"""Run the public M01–M06 demo with raw keyboard, controller or mouse events."""
import argparse
import os
from pathlib import Path
import subprocess
import threading
import uuid

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("device", choices=("pad", "keyboard", "mouse"))
parser.add_argument("--cafe", choices=("peek", "resume", "leave"), default="peek")
parser.add_argument("--language", choices=("ko", "en", "ja", "zh-CN", "zh-TW"))
parser.add_argument("--executable", default=os.environ.get("GODOT", "godot"))
parser.add_argument("--package", action="store_true", help="use the native executable's packaged main scene")
args = parser.parse_args()
language = args.language or ("ko" if args.device == "pad" else "en")
namespace = "GangnamDream_StoryDemo_RuntimeQA_" + uuid.uuid4().hex
env = dict(os.environ, STORY_DEMO_QA_BOOTSTRAP_NAME=namespace, STORY_DEMO_ALLOW_ISOLATED_QA="1",
           STORY_DEMO_INPUT_DEVICE=args.device, STORY_DEMO_INPUT_CAFE=args.cafe)
command = [args.executable, "--headless", "--max-fps", "120"]
if args.package:
    command += ["--verbose", "--", "--story-demo-input-check"]
else:
    command += ["--path", str(ROOT), "--script", str(ROOT / "tools/StoryDemoInputBootstrap.gd"),
                "res://playtests/order124/StoryChoiceM1M6Playtest.tscn", "--", "--demo-build"]
command += ["--story-demo-language=" + language]
with subprocess.Popen(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as process:
    timeout = threading.Timer(330, process.kill)
    timeout.start()
    success = False
    error = False
    try:
        for line in process.stdout:
            print(line, end="", flush=True)
            success |= "STORY_DEMO_INPUT_OK " + args.device in line
            error |= "SCRIPT ERROR:" in line or "ERROR:" in line
        status = process.wait()
    finally:
        timeout.cancel()
raise SystemExit(int(bool(status or error or not success)))
