"""Build only the isolated Korean episode from a committed game snapshot on macOS."""
import argparse
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
HOME = "GangnamDream_DaeunEP4_KO"
FEATURE = "daeun_ep4_ko"


def configure(stage):
    def edit(path, changes):
        source = path.read_text()
        for token, replacement in changes:
            if source.count(token) != 1:
                raise ValueError(f"Unexpected project configuration in {path}: {token}")
            source = source.replace(token, replacement)
        path.write_text(source)

    # Nothing in the regular release references this directory. Move the chapter
    # out of the excluded tools folder only inside the temporary export.
    target = stage / "ep4"
    target.mkdir()
    for p in (stage / "tools/daeun_ep4").iterdir():
        if p.suffix in (".gd", ".tscn", ".json", ".uid"):
            shutil.copyfile(p, target / p.name)
    # This is a new git archive, never the developer's checkout.
    shutil.rmtree(stage / "tools/daeun_ep4")
    edit(stage / "project.godot", [
        ('config/name="강남드림"', 'config/name="GangnamDream-Daeun"\n'
         'config/use_custom_user_dir=true\n' f'config/custom_user_dir_name="{HOME}"'),
        ('run/main_scene="res://scenes/SplashScreen.tscn"', 'run/main_scene="res://ep4/Episode.tscn"'),
    ])
    edit(stage / "export_presets.cfg", [
        ('application/bundle_identifier="dev.junheelee.gangnamdream"',
         'application/bundle_identifier="dev.junheelee.gangnamdream.daeun"'),
        ('name="macOS"\nplatform="macOS"\nrunnable=true\nadvanced_options=false\n'
         'dedicated_server=false\ncustom_features=""\nexport_filter="all_resources"\ninclude_filter="',
         'name="macOS"\nplatform="macOS"\nrunnable=true\nadvanced_options=false\n'
         f'dedicated_server=false\ncustom_features="{FEATURE}"\nexport_filter="all_resources"\ninclude_filter="ep4/*.json, '),
    ])


def run_engine(stage, engine, label, args):
    log = stage.parent / (label + ".log")
    with log.open("x") as stream:
        proc = subprocess.run([engine, "--headless", "--path", stage, *args],
                              stdout=stream, stderr=subprocess.STDOUT, cwd=stage)
    lines = log.read_text().splitlines()
    errors = [line for line in lines if re.search(r"ERROR:|Parse Error|Compile Error", line)]
    if proc.returncode or errors:
        raise RuntimeError(f"{label} failed ({proc.returncode})\n" +
                           "\n".join(errors[:12] or lines[-12:]))


def package(stage, engine, output):
    bundle = stage.parent / "GangnamDream-Daeun.zip"
    run_engine(stage, engine, "export", ["--export-release", "macOS", bundle])
    subprocess.run(["ditto", "-x", "-k", bundle, stage.parent], check=True)
    app, = stage.parent.glob("*.app")
    verify = ["codesign", "--verify", "--deep", "--strict", app]
    if subprocess.run(verify, capture_output=True).returncode:
        subprocess.run(["codesign", "--force", "--sign", "-", "--options", "runtime", app], check=True)
    subprocess.run(verify, check=True)
    if output.exists() or output.is_symlink():
        raise FileExistsError(output)
    shutil.move(str(app), str(output))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--source", default="HEAD")
    args = parser.parse_args()
    output = args.output.absolute()
    if output.suffix != ".app" or output.exists() or output.is_symlink():
        raise ValueError("Choose a new .app path")
    source = subprocess.check_output(["git", "rev-parse", "--verify", args.source+"^{commit}"],
                                     cwd=ROOT, text=True).strip()
    sys.path.insert(0, str(ROOT / "tools"))
    from build_year_one_demo import SOURCES
    with tempfile.TemporaryDirectory(dir=output.parent) as temp:
        stage = Path(temp) / "project"
        stage.mkdir()
        with tempfile.TemporaryFile() as archive:
            subprocess.run(["git", "archive", source, "--", *SOURCES], cwd=ROOT, stdout=archive, check=True)
            archive.seek(0)
            subprocess.run(["tar", "-xf", "-", "-C", stage], stdin=archive, check=True)
        configure(stage)
        run_engine(stage, args.godot.resolve(), "import", ["--import"])
        package(stage, args.godot.resolve(), output)
    print(output, source)


if __name__ == "__main__":
    main()
