#!/usr/bin/env python3
"""Play the shared W1-W48 path in five locales. --pack tests the actual exported resources."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import uuid
import zipfile

ROOT = Path(__file__).resolve().parents[1]
DEVICES = {"ko": "pad", "en": "keyboard", "ja": "mouse", "zh-CN": "pad", "zh-TW": "keyboard"}
HARNESS = ("YearOneDemoCheck.gd", "YearOneDemoCheck.tscn", "FullGameRuntimeTrace.gd",
           "FullStoryPolicyRun.gd", "AudioMixClock.gd", "YearOneRetailCheck.gd", "YearOneRetailCheck.tscn")


def run(args):
    evidence = args.evidence or Path(tempfile.mkdtemp(prefix="gangnam-year-one-evidence-"))
    evidence.mkdir(exist_ok=True, parents=True)
    evidence = evidence.resolve()
    godot = os.environ.get("GODOT") or shutil.which("godot")
    if not godot:
        raise RuntimeError("GODOT executable required")
    bootstrap = (ROOT / "tools/StoryNameplateBootstrap.gd").read_text()
    setup, refusal = bootstrap.split("\nfunc _refuse(", 1)
    bootstrap = setup.rstrip() + "\n"
    if args.capture_transitions and args.pack:
        raise ValueError("Transition recording uses the source project")
    if args.retail_pack and not args.pack:
        raise ValueError("--retail-pack requires the matching --pack demo")
    if args.pack:
        # Test code lives in a separate read-only overlay. No product path is replaced.
        overlay = evidence / "year-one-tests.zip"
        with zipfile.ZipFile(overlay, "w") as bundle:
            for name in HARNESS:
                bundle.write(ROOT / "tools" / name, "tools/" + name)
        bootstrap += '\n\tif not ProjectSettings.load_resource_pack(OS.get_environment("YEAR_ONE_TEST_OVERLAY"), false):\n\t\tquit(1)\n'
    else:
        bootstrap += '\n\tProjectSettings.set_setting("application/config/year_one_demo", true)\n'
    script = evidence / "year_one_bootstrap.gd"
    script.write_text(bootstrap + "\nfunc _refuse(" + refusal)
    profiles = ROOT / "tools/full_story_policy_profiles.json"
    profile = "diligent_s01"
    commit = subprocess.check_output(["git", "rev-parse", args.source + "^{commit}"], cwd=ROOT, text=True).strip()
    tree = subprocess.check_output(["git", "rev-parse", commit + "^{tree}"], cwd=ROOT, text=True).strip()

    def play(locale):
        name = "GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex
        env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE=name, YEAR_ONE_CHECK_LOCALE=locale,
                   YEAR_ONE_CHECK_CONFIRM=DEVICES[locale], YEAR_ONE_TEST_OVERLAY=str(evidence / "year-one-tests.zip"))
        env["FIRST_HALF_CHOICES"] = "1" if args.first_half_choices else "0"
        env["STORY_CASH_CHECK"] = "1" if args.cash_choices else "0"
        env["FREE_ACTIVITY_CHECK"] = "1" if args.free_activities and locale == "ko" else "0"
        options = ["--main-pack", str(args.pack.resolve())] if args.pack else ["--path", str(ROOT)]
        logfile = evidence / (locale + "-engine.log")
        scene = "YearOneDemoCheck"
        display = ["--headless", "--fixed-fps", "60"]
        if args.capture_transitions:
            scene = "CardExitFrameCheck"
            env["CARD_EXIT_FRAMES"] = str(evidence / locale)
            display = ["--resolution", "1280x800", "--rendering-method", "gl_compatibility",
                       "--disable-vsync", "--fixed-fps", "30"]
        args_game = [godot, *options, *display, "--log-file", logfile,
                     "--script", script, "--scene", f"res://tools/{scene}.tscn", "--",
                     "--profile=" + profile, "--profiles=" + str(profiles), "--trace-output=" + str(evidence / (locale + ".jsonl")),
                     "--candidate-commit=" + commit, "--candidate-tree=" + tree, "--candidate-dirty=false",
                     "--profile-hash=" + hashlib.sha256(profiles.read_bytes() + b"\0" + profile.encode()).hexdigest()]
        stdout = evidence / (locale + ".log")
        with stdout.open("w") as stream:
            result = subprocess.run(args_game, cwd=evidence, env=env, stdout=stream, stderr=subprocess.STDOUT, timeout=600)
        logs = stdout.read_text() + logfile.read_text()
        marker = f"YEAR_ONE_DEMO_CHECK_OK locale={locale} confirm={DEVICES[locale]} settled=48 opening49=0 resumed=1"
        if result.returncode or marker not in logs or re.search(r"(?m)^(?:SCRIPT ERROR|ERROR):|Parse Error:|Compile Error:", logs):
            raise RuntimeError(f"{locale}: see {stdout}")
        print(marker, flush=True)
        if args.capture_transitions:
            return
        # Check the completed save even when the same run also made a manual save.
        # Give each import a fresh retail profile so they cannot mask each other.
        check_retail(locale, name, env, display, midgame=False)
        if args.first_half_choices:
            check_retail(locale, name, env, display, midgame=True)

    def check_retail(locale, name, env, display, *, midgame):
        retail_env = dict(env, YEAR_ONE_SOURCE_QA=name, YEAR_ONE_TEST_MIDGAME="1" if midgame else "0",
                          STORY_NAMEPLATE_QA_NAMESPACE="GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex)
        prefix = locale + ("-retail-midgame" if midgame else "-retail")
        retail_log = evidence / (prefix + "-engine.log")
        retail_stdout = evidence / (prefix + ".log")
        retail_source = ["--main-pack", str(args.retail_pack.resolve())] if args.retail_pack else ["--path", str(ROOT)]
        retail_boot = script if args.retail_pack else ROOT / "tools/StoryNameplateBootstrap.gd"
        retail = [godot, *retail_source, *display, "--log-file", retail_log,
                  "--script", str(retail_boot),
                  "--scene", "res://tools/YearOneRetailCheck.tscn"]
        with retail_stdout.open("w") as stream:
            result = subprocess.run(retail, cwd=evidence, env=retail_env, stdout=stream,
                                    stderr=subprocess.STDOUT, timeout=120)
        logs = retail_stdout.read_text() + retail_log.read_text()
        opened = (f"YEAR_ONE_RETAIL_MIDGAME locale={locale} week=8 scene=arc_temptation_clean" if midgame
                  else f"YEAR_ONE_RETAIL_OPEN locale={locale} W49 scene=")
        if result.returncode or opened not in logs or "YEAR_ONE_RETAIL_CONTINUE_OK" not in logs or re.search(r"(?m)^(?:SCRIPT ERROR|ERROR):|Parse Error:|Compile Error:", logs):
            raise RuntimeError(f"{locale}: see {retail_stdout}")
        print(f"YEAR_ONE_RETAIL_CONTINUE_OK locale={locale} week={8 if midgame else 49}", flush=True)
    with ThreadPoolExecutor(max_workers=3) as pool:
        list(pool.map(play, ("ko", "en") if args.capture_transitions else DEVICES))
    print(f"YEAR_ONE_DEMO_REPLAYS_OK locales={2 if args.capture_transitions else 5} evidence={evidence}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture-transitions", action="store_true", help="record the Korean and English rendered first-year card exits at 1280×800")
    parser.add_argument("--pack", type=Path)
    parser.add_argument("--retail-pack", type=Path, help="verify the demo save through the matching exported full game")
    parser.add_argument("--evidence", type=Path)
    choices = parser.add_mutually_exclusive_group()
    choices.add_argument("--first-half-choices", action="store_true", help="verify both loading-shift and first-meeting choices in five fresh games")
    choices.add_argument("--cash-choices", action="store_true", help="exercise both bankbook and repayment decisions with rapid inputs")
    parser.add_argument("--free-activities", action="store_true", help="exercise repeat investments and gambling in the Korean new game")
    parser.add_argument("--source", default="HEAD")
    run(parser.parse_args())
