"""Exercise every registered story gesture with gamepad events and no pointer input."""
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
    namespace = "GangnamDream_StoryNameplateQA_" + uuid.uuid4().hex
    env = dict(os.environ, STORY_NAMEPLATE_QA_NAMESPACE=namespace,
               HANDS_ON_QA_LANGUAGE="ko", HANDS_ON_QA_DEVICE="pad",
               HANDS_ON_QA_CHAPTER="0", HANDS_ON_QA_ROW="")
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
        actual = Counter(re.findall(r"(?m)^HANDS_ON_ROW ko pad (\S+) event=(\S+) choice=(\d+)$", output))
        seen = set(re.findall(r"(?m)^HANDS_ON_WIDGET (\S+)$", output))
        marker = f"HANDS_ON_CHECK_OK cases={sum(expected.values())} devices=pad locales=1 chapter=0"
        if result.returncode or issues or marker not in output or actual != expected or seen != widgets:
            print(output[-3000:], file=sys.stderr)
            raise RuntimeError(f"Missing cases {expected-actual}, unexpected {actual-expected}, "
                               f"unmatched widgets {widgets ^ seen}, engine issues {issues[:3]}")
        match = re.search(r"(?m)^STORY_NAMEPLATE_PRE_AUTOLOAD_USER_DIR=(.+)$", output)
        if match and Path(match[1]).name == namespace:
            owned = Path(match[1])
            if owned.is_absolute() and not owned.is_symlink() and owned.is_dir():
                shutil.rmtree(owned)
    print(f"HANDS_ON_PAD_OK rows={len(rows)} cases={sum(expected.values())} widgets={len(widgets)}")


if __name__ == "__main__":
    main()
