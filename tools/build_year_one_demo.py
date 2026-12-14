#!/usr/bin/env python3
"""Stage a fixed Git revision and export a dated, local three-platform year-one RC on macOS."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import zipfile

from story_demo_rc_presets import DEMO_PRESETS, demo_presets
from story_demo_successor_package_audit import pck_inventory

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ("assets", "autoloads", "content", "locale", "playtests", "scenes", "systems",
           "tools", "ui_components", "project.godot", "export_presets.cfg", "icon.png",
           "icon.png.import", "icon.svg", "icon.svg.import", "steam_input")
NAMESPACE = "GangnamDream_YearOneDemo_RC"


def digest(path):
    value = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            value.update(block)
    return value.hexdigest()


def stage_project(stage, source, version, full_game_app_id=None):
    stage.mkdir()
    # git archive omits local caches, player edits and untracked playtest fixtures.
    with tempfile.TemporaryFile() as archive:
        subprocess.run(["git", "archive", source, "--", *SOURCES], cwd=ROOT, stdout=archive, check=True)
        archive.seek(0)
        subprocess.run(["tar", "-xf", "-", "-C", stage], stdin=archive, check=True)
    project = stage / "project.godot"
    text = project.read_text()
    settings = f'[application]\nconfig/year_one_demo=true\nconfig/version="{version}"\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="{NAMESPACE}"'
    if full_game_app_id is not None:
        if not re.fullmatch(r"[1-9][0-9]*", full_game_app_id):
            raise ValueError("expected a positive Steam App ID for the full game")
        settings += f'\nconfig/full_game_steam_app_id="{full_game_app_id}"'
    assert text.count("[application]") == 1 and "config/year_one_demo" not in text
    assert "locale/include_text_server_data" not in text and "[internationalization]" not in text
    # Use an ASCII bundle and executable name so macOS signs the same normalized resource paths after extraction.
    if text.count('config/name="강남드림"') != 1:
        raise ValueError("unexpected product name in the source project")
    text = text.replace('config/name="강남드림"', f'config/name="GangnamDream-YearOneDemo-{version}"')
    project.write_text(text.replace("[application]", settings) + "\n[internationalization]\nlocale/include_text_server_data=true\n")
    preset = stage / "export_presets.cfg"
    text = demo_presets(preset.read_text()).replace('custom_features="gangnam_demo"', 'custom_features="year_one_demo"')
    text = text.replace("binary_format/embed_pck=true", "binary_format/embed_pck=false")
    text = text.replace('dev.junheelee.gangnamdream.demo"', 'dev.junheelee.gangnamdream.yearonedemo"')
    text = text.replace('application/short_version=""', f'application/short_version="{version.rsplit(".",1)[0]}"')
    text = text.replace('application/version=""', f'application/version="{version}"')
    preset.write_text(text)


def build(args):
    source = subprocess.check_output(["git", "rev-parse", "--verify", args.source + "^{commit}"], cwd=ROOT, text=True).strip()
    version = args.version
    if not re.fullmatch(r"20\d\d\.\d\d\.\d\d\.[1-9]\d*", version):
        raise ValueError("expected YYYY.MM.DD.N")
    if args.output.exists() or args.work.exists():
        raise FileExistsError("use fresh output and staging directories")
    args.work.mkdir(parents=True)
    stage = args.work / "project"
    stage_project(stage, source, version, args.full_game_app_id)
    if args.public_year_one:
        from public_year_one_package import project
        project(stage)
    packages = args.work / "packages"
    packages.mkdir()
    executable = str(args.godot.resolve())
    def engine(label, arguments):
        log = args.work / (label + ".log")
        with log.open("w") as stream:
            subprocess.run([executable, "--path", stage, "--headless", *arguments], stdout=stream, stderr=subprocess.STDOUT, check=True)
        if re.search(r"(?m)^(?:SCRIPT ERROR|ERROR):|Parse Error:|Compile Error:", log.read_text()):
            raise RuntimeError(f"engine error in {log}")

    engine("import", ["--import"])
    artifacts = {}
    for platform, preset, ext in zip(("Windows", "macOS", "Linux"), DEMO_PRESETS, (".exe", ".zip", ".x86_64")):
        files = args.work / platform
        files.mkdir()
        stem = "GangnamDream-YearOneDemo-" + version
        raw = files / (stem + ext)
        engine("export-" + platform, ["--export-release", preset, raw])
        package = packages / f"{stem}-{platform}.zip"
        if platform == "macOS":
            subprocess.run(["ditto", "-x", "-k", raw, files], check=True)
            app, = files.glob("*.app")
            verify = ["codesign", "--verify", "--deep", "--strict", app]
            if subprocess.run(verify, capture_output=True).returncode:
                subprocess.run(["codesign", "--force", "--sign", "-", "--options", "runtime", app], check=True)
            subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
            subprocess.run(["ditto", "-c", "-k", "--sequesterRsrc", "--keepParent", app, package], check=True)
            pack, = (app / "Contents/Resources").glob("*.pck")
        else:
            pack = raw.with_suffix(".pck")
            with zipfile.ZipFile(package, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=3) as bundle:
                for file in sorted(files.iterdir()):
                    bundle.write(file, file.name)
        if args.public_year_one:
            from public_year_one_package import verify
            checked = verify(pack, stage)
        else:
            checked = pck_inventory(pack, stage)
        artifacts[platform] = {"file": package.name, "bytes": package.stat().st_size,
                               "sha256": digest(package), "pck_sha256": digest(pack), "pck_entries": checked["entries"]}
    manifest = {"version": version, "source_commit": source, "feature": "year_one_demo",
                "save_scope": NAMESPACE, "last_playable_week": 48, "packages": artifacts}
    if args.public_year_one:
        manifest["distribution"] = "public-year-one"
    (packages / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    (packages / "SHA256SUMS.txt").write_text("".join(f'{v["sha256"]}  {v["file"]}\n' for v in artifacts.values()))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    os.rename(packages, args.output)
    if sys.platform == "darwin":
        result = subprocess.run([sys.executable, "-IB", ROOT / "tools/build_retention.py", "--after-build"])
        if result.returncode:
            print("빌드는 성공했지만 이전 버전 보관은 완료되지 않았습니다.", file=sys.stderr)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--source", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--full-game-app-id", help="Steam App ID of the retail game for the completed-demo title")
    parser.add_argument("--public-year-one", action="store_true", help="export the reviewed public W1–W48 content scope")
    build(parser.parse_args())
