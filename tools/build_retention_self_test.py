#!/usr/bin/env python3
"""Exercise build rotation in isolated directories, without using user settings or Downloads."""
import contextlib
import hashlib
import io
from pathlib import Path
import plistlib
import shutil
import tempfile
import unittest
from unittest import mock
import zipfile

import build_retention as br


def app(folder, number, kind="YearOneDemo", day="2026.12.12"):
    version = f"{day}.{number}"
    path = folder / ("GangnamDream-검사-" + version) / "build" / f"GangnamDream-{kind}-{version}.app"
    contents = path / "Contents"
    (contents / "Resources").mkdir(parents=True)
    (contents / "Resources/GangnamDream.pck").write_bytes(b"simulated pck")
    (contents / "Info.plist").write_bytes(plistlib.dumps({
        "CFBundleVersion": version, "CFBundleIdentifier": "dev.junheelee.gangnamdream.test"
    }))
    return path


def package(path, platform):
    stem = path.stem
    archive = path.parent / f"{stem}-{platform}.zip"
    with zipfile.ZipFile(archive, "x") as out:
        if platform == "macOS":
            for f in path.rglob("*"):
                if f.is_file():
                    out.write(f, str(f.relative_to(path.parent)))
            out.writestr(path.name + "/Contents/MacOS/GangnamDream", b"test")
        else:
            out.writestr(stem + ".pck", b"pack")
            out.writestr(stem + (".exe" if platform == "Windows" else ".x86_64"), b"binary")
    return archive


class Rotation(unittest.TestCase):
    def setUp(self):
        sandbox = tempfile.TemporaryDirectory()
        self.addCleanup(sandbox.cleanup)
        self.base = Path(sandbox.name).resolve()
        self.downloads = self.base / "Downloads"
        self.drive = self.base / "external"
        self.drive.mkdir()
        self.downloads.mkdir()
        self.stack = contextlib.ExitStack()
        self.addCleanup(self.stack.close)
        self.stack.enter_context(contextlib.redirect_stdout(io.StringIO()))
        self.stack.enter_context(contextlib.redirect_stderr(io.StringIO()))
        self.disk = self.stack.enter_context(mock.patch.object(br, "identity", return_value="disk"))
        run = br.subprocess.run
        def fake_signature(args, **kwargs):
            if args[0] == "/usr/bin/codesign":
                if (args[-1] / "unsigned").exists():
                    raise br.subprocess.CalledProcessError(1, args)
                return None
            return run(args, **kwargs)
        self.stack.enter_context(mock.patch.object(br.subprocess, "run", side_effect=fake_signature))

    def builds(self, kind="YearOneDemo"):
        return [app(self.downloads, i, kind) for i in (8, 9, 10, 11)]

    def rotate(self):
        return br.archive(self.downloads, self.drive, "disk", *br.plan(self.downloads))

    def test_numeric_versions_independent_groups_and_sidecars(self):
        demo = self.builds()
        full = self.builds("Full")
        newest = app(self.downloads, 1, "Full", "2026.12.13")
        notes = full[0].parent / "검수.md"
        notes.write_text("preserve")
        companion = package(demo[0], "Linux")
        protected, stale = br.plan(self.downloads)
        self.assertEqual(set(protected), set(demo[1:] + full[2:] + [newest]))
        self.assertEqual(set(stale), {demo[0], full[0], full[1], companion})
        batch = self.rotate()
        self.assertEqual(notes.read_text(), "preserve")
        self.assertTrue(all(p.exists() for p in protected))
        self.assertFalse(any(p.exists() for p in stale))
        manifest = (batch / "SHA256SUMS.txt").read_text().splitlines()
        self.assertEqual(len(manifest), 7)
        for line in manifest:
            digest, name = line.split("  ", 1)
            self.assertEqual(digest, hashlib.sha256((batch / name).read_bytes()).hexdigest())
        self.assertFalse(br.plan(self.downloads)[1])

    def test_complete_archives_only(self):
        groups = []
        for p in self.builds():
            groups.append([package(p, plat) for plat in ("macOS", "Linux", "Windows")])
            shutil.rmtree(p)
        self.assertEqual(set(br.plan(self.downloads)[1]), set(groups[0]))
        groups[-1][0].write_bytes(b"interrupted")
        self.assertFalse(br.plan(self.downloads)[1])
        groups[-1][0].unlink()
        self.assertFalse(br.plan(self.downloads)[1])

    def test_failed_latest_cannot_evict(self):
        builds = self.builds()
        (builds[-1] / "unsigned").touch()
        self.assertFalse(br.plan(self.downloads)[1])
        (builds[-1] / "unsigned").unlink()
        (builds[-1] / "Contents/Resources/GangnamDream.pck").unlink()
        self.assertFalse(br.plan(self.downloads)[1])

    def test_symlinks_pins_and_unrelated_folders(self):
        builds = self.builds()
        pin = builds[0].parent / ".keep"
        pin.touch()
        self.assertFalse(br.plan(self.downloads)[1])
        pin.unlink()
        (builds[-1] / "outside").symlink_to(self.drive)
        outside = app(self.base / "outside", 98)
        (self.downloads / "GangnamDream-Link").symlink_to(outside.parent)
        app(self.downloads / "personal", 97)
        (self.downloads / "GangnamDream-StoryDemo-2026.12.13.20.app").mkdir()
        self.assertFalse(br.plan(self.downloads)[1])

    def test_full_base_id_and_malformed_date(self):
        builds = self.builds("Full")
        plist = builds[-1] / "Contents/Info.plist"
        info = plistlib.loads(plist.read_bytes())
        info["CFBundleIdentifier"] = "dev.junheelee.gangnamdream"
        plist.write_bytes(plistlib.dumps(info))
        app(self.downloads, 1, "Full", "2026.13.99")
        self.assertEqual(list(br.plan(self.downloads)[1]), [builds[0]])

    def test_configured_hook_rechecks_and_retries(self):
        builds = self.builds()
        config = self.base / "settings.json"
        with mock.patch.object(br, "CONFIG", config), mock.patch.object(br, "DOWNLOADS", self.downloads):
            with mock.patch.object(br.sys, "argv", ["retention", "--configure", str(self.drive)]):
                br.main()
            with mock.patch.object(br.sys, "argv", ["retention", "--after-build"]):
                self.disk.side_effect = OSError("offline")
                with self.assertRaises(OSError):
                    br.main()
                self.assertTrue(all(p.exists() for p in builds))
                self.disk.side_effect = None
                br.main()
                br.main()
        self.assertFalse(builds[0].exists())
        self.assertTrue(all(p.exists() for p in builds[1:]))
        self.assertEqual(len(list((self.drive / "GangnamDream-Builds").iterdir())), 1)

    def test_device_swap(self):
        builds = self.builds()
        self.disk.side_effect = ["disk", "wrong disk"]
        with self.assertRaises(ValueError):
            self.rotate()
        self.assertTrue(all(p.exists() for p in builds))

    def test_change_during_copy(self):
        builds = self.builds()
        copy = br.copy_item
        def race(src, dst):
            copy(src, dst)
            (builds[-1] / "new.txt").touch()
        with mock.patch.object(br, "copy_item", side_effect=race), self.assertRaises(ValueError):
            self.rotate()
        self.assertTrue(all(p.exists() for p in builds))

    def test_corrupt_second_copy_preserves_all_sources(self):
        builds = self.builds() + self.builds("Full")
        copy = br.copy_item
        def corrupt(src, dst):
            copy(src, dst)
            if src == builds[4]:
                (dst / "Contents/Resources/GangnamDream.pck").write_bytes(b"x" * len(b"simulated pck"))
        with mock.patch.object(br, "copy_item", side_effect=corrupt), self.assertRaises(ValueError):
            self.rotate()
        self.assertTrue(all(p.exists() for p in builds))

    def test_running_and_missing_config(self):
        paths = self.builds()
        with mock.patch.object(br.subprocess, "check_output", return_value=str(paths[0]) + "/Contents/MacOS/test"):
            self.rotate()
        self.assertTrue(paths[0].exists())
        with mock.patch.object(br, "CONFIG", self.base / "unconfigured"), mock.patch.object(br, "plan") as scan, \
                mock.patch.object(br.sys, "argv", ["retention", "--after-build"]):
            br.main()
            scan.assert_not_called()


if __name__ == "__main__":
    unittest.main()
