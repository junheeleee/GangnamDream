"""Replay story gestures separately with pad and mouse, and check pad-only activity coverage."""
from collections import Counter
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import uuid

ROOT = Path(__file__).resolve().parents[1]


# A choice button gives focus back to the pointer when the mouse actually moves.
# Remove only a focus-only callback; a drag elsewhere in the same file still counts.
HOVER_FOCUS_ONLY = re.compile(
    r"(?m)^([ \t]*)(\w+)\.gui_input\.connect\(func\(event: InputEvent\):\n"
    r"\1\tif event is InputEventMouseMotion and event\.relative != Vector2\.ZERO \\\n"
    r"\s*and not _story_popup_open\(\) and not \2\.disabled and not \2\.has_focus\(\):\n"
    r"\1\t\t\2\.grab_focus\(\)\n\1\)$"
)

# Each suite operates the real view. Check the suite result and the paths
# observed during controller input, never just subtract non-story filenames.
ACTIVITIES = {
    "ChapterStoryCheck": ("CHAPTER_STORY_TEST failures=0", ("WorkShift", "ServiceShift")),
    "DispatchCrewCheck": ("DISPATCH_CREW_OK", ("DispatchBoard",)),
    "SeoulTrailsCheck": ("TRAIL_CHECK_OK", ("EveningRoom", "SeoulGuide", "SeoulTrailView", "TitleBook")),
    "SeoulDateCheck": ("DATE_CHECK_OK", ("SeoulDateView",)),
    "SeoulLocalsCheck": ("LOCALS_CHECK_OK", ("SeoulAlley",)),
    "SeoulFairCheck": ("FAIR_CHECK_OK", ("SeoulFair",)),
}


def activity_widgets(godot, suite):
    marker, names = ACTIVITIES[suite]
    expected = {f"scenes/ui/{name}.gd" for name in names}
    namespace = "GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex
    env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE=namespace,
               HANDS_ON_QA_ACTIVITY=suite, VISIT_SHOTS="")
    # The alley sweep swaps ambience on every visit. Its teardown waits
    # for audio mix boundaries, which a simulated clock can outrun.
    clock = [] if suite == "SeoulLocalsCheck" else ["--fixed-fps", "60"]
    with tempfile.TemporaryDirectory() as directory:
        log = Path(directory) / "engine.log"
        result = subprocess.run(
            [godot, "--headless", *clock, "--quit-after", "48000",
             "--path", str(ROOT), "--log-file", str(log),
             "--script", "res://tools/StoryNameplateBootstrap.gd", "--scene",
             "res://tools/HandsOnPlaybackCheck.tscn"], env=env, text=True,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=360)
        match = re.search(r"(?m)^STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR=(.+)$", result.stdout)
        if not match or Path(match[1]).name != namespace:
            raise RuntimeError(f"{suite} isolation missing")
        for text in (result.stdout, log.read_text()):
            seen = set(re.findall(r"(?m)^HANDS_ON_ACTIVITY (\S+)$", text))
            if (result.returncode or not re.search(r"(?m)^" + re.escape(marker) + r"(?:\s|$)", text)
                    or re.search(r"(?m)^ERROR:|SCRIPT ERROR|Parse Error|Compile Error", text)
                    or not expected <= seen):
                print(text[-2200:], file=sys.stderr)
                raise RuntimeError(f"{suite} failed or pad coverage missing {expected - seen}")
        owned = Path(match[1])
        if owned.is_absolute() and not owned.is_symlink() and owned.is_dir():
            shutil.rmtree(owned)
        print(f"HANDS_ON_ACTIVITY_OK {suite} widgets={len(expected)}", flush=True)
        return expected


def story_widgets(godot, device, expected):
    namespace = "GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex
    env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE=namespace,
               HANDS_ON_QA_LANGUAGE="ko", HANDS_ON_QA_DEVICE=device,
               HANDS_ON_QA_CHAPTER="0", HANDS_ON_QA_ROW="", HANDS_ON_QA_ACTIVITY="")
    with tempfile.TemporaryDirectory() as directory:
        log = Path(directory) / "engine.log"
        result = subprocess.run(
            [godot, "--headless", "--fixed-fps", "60", "--quit-after", "48000", "--path", str(ROOT),
             "--log-file", str(log), "--script", "res://tools/StoryNameplateBootstrap.gd",
             "--scene", "res://tools/HandsOnPlaybackCheck.tscn"],
            env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
        output = result.stdout
        issues = re.findall(r"(?m)^.*(?:SCRIPT ERROR|^ERROR:|Parse Error|Compile Error|HANDS_ON_CHECK_FAIL).*$",
                            output + "\n" + log.read_text())
        actual = Counter(re.findall(r"(?m)^HANDS_ON_ROW ko (\S+) (\S+) event=(\S+) choice=(\d+)$", output))
        wanted = Counter({(device, *key): count for key, count in expected.items()})
        marker = f"HANDS_ON_CHECK_OK cases={sum(expected.values())} devices={device} locales=1 chapter=0"
        if result.returncode or issues or marker not in output or actual != wanted:
            print(output[-3000:], file=sys.stderr)
            raise RuntimeError(f"{device}: missing {wanted-actual}, unexpected {actual-wanted}, "
                               f"engine issues {issues[:3]}")
        match = re.search(r"(?m)^STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR=(.+)$", output)
        if not match or Path(match[1]).name != namespace:
            raise RuntimeError(f"{device}: missing isolated story namespace")
        owned = Path(match[1])
        if owned.is_absolute() and not owned.is_symlink() and owned.is_dir():
            shutil.rmtree(owned)
        return set(re.findall(r"(?m)^HANDS_ON_WIDGET (\S+)$", output))


def main():
    rows = json.loads((ROOT / "content/meta/hands_on_beats.json").read_text())
    expected = Counter()
    for row in rows:
        choices = row["choices"] or [0]
        if row["hook"] == "before_choices":
            choices = choices[:1]
        for event in [row["event_id"], *row.get("variants", [])]:
            for choice in choices:
                expected[(row["id"], event, str(choice))] += 1
    widgets = set((ROOT / "scenes/fx").glob("*Beat.gd"))
    # Catch a future drag surface even when it lives outside fx or uses another
    # filename. Decorative mouse hover alone is not an action that needs a pad.
    for folder in ("scenes", "ui_components"):
        for path in (ROOT / folder).rglob("*.gd"):
            source = HOVER_FOCUS_ONLY.sub("", path.read_text())
            if ("InputEventScreenDrag" in source or
                    ("InputEventMouseMotion" in source and re.search(r"\.relative\b", source))):
                widgets.add(path)
    widgets = {path.relative_to(ROOT).as_posix() for path in widgets}
    godot = os.environ.get("GODOT") or shutil.which("godot")
    if not godot:
        raise RuntimeError("Godot executable required")
    # A pointer must never rescue an unreachable gamepad-only control.
    seen = story_widgets(godot, "pad", expected)
    for suite in ACTIVITIES:
        seen.update(activity_widgets(godot, suite))
    if seen != widgets:
        raise RuntimeError(f"Unmatched pad widgets {widgets ^ seen}")
    story_widgets(godot, "mouse", expected)
    print(f"HANDS_ON_MOUSE_OK rows={len(rows)} cases={sum(expected.values())}")
    print(f"HANDS_ON_PAD_OK rows={len(rows)} cases={sum(expected.values())} widgets={len(widgets)}")


if __name__ == "__main__":
    main()
