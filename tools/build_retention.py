#!/usr/bin/env python3
"""Opt-in macOS retention for versioned Gangnam Dream deliveries in Downloads."""
from __future__ import annotations

import argparse
import collections
import datetime
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile

CONFIG = Path.home() / "Library/Application Support/GangnamDreamBuilds/retention.json"
DOWNLOADS = Path.home() / "Downloads"
NAME = re.compile(
    r"GangnamDream-(?:Public-)?(YearOneDemo|Full)-(20[0-9]{2}\.[0-9]{2}\.[0-9]{2}\.[1-9][0-9]*)"
    r"(\.app|-(macOS|Windows|Linux)\.zip)"
)
KEEP = 3


def require(ok, what):
    if not ok:
        raise ValueError(str(what))


def identity(volume):
    require(volume.parent == Path("/Volumes") and volume.resolve() == volume and volume.is_mount(), volume)
    info = plistlib.loads(subprocess.check_output(["/usr/sbin/diskutil", "info", "-plist", volume]))
    require(info.get("VolumeUUID") and info.get("MountPoint") == str(volume), volume)
    return info["VolumeUUID"]


def scan(folder):
    """Only inspect the delivery root and game folders. Never descend into apps or links."""
    require(folder.is_dir() and folder.resolve() == folder, folder)
    groups = collections.defaultdict(lambda: collections.defaultdict(list))
    for root, dirs, files in os.walk(folder):
        parent = Path(root)
        names = dirs + files
        dirs[:] = [n for n in dirs if not n.startswith(".") and not n.endswith(".app")
                   and (parent != folder or n.startswith(("GangnamDream-", "강남드림-")))
                   and not (parent / n).is_symlink()]
        for name in names:
            match = NAME.fullmatch(name)
            if not match:
                continue
            kind, version, _, platform = match.groups()
            date, number = version.rsplit(".", 1)
            try:
                key = (datetime.datetime.strptime(date, "%Y.%m.%d").date(), int(number))
            except ValueError:
                continue
            groups[kind][key].append((parent / name, platform))
    return groups


def snapshot(path):
    """Identity and modification guards. Never follow symlinks, packages on other disks or placeholders."""
    require(path.resolve() == path, path)
    result = {}
    device = path.lstat().st_dev
    def visit(p):
        s = p.lstat()
        require(s.st_dev == device and not getattr(s, "st_flags", 0) & 0x40000000, p)
        require(stat.S_ISREG(s.st_mode) or stat.S_ISDIR(s.st_mode), p)
        result[p.relative_to(path)] = (s.st_ino, s.st_mode, s.st_size, s.st_mtime_ns, s.st_ctime_ns)
        if stat.S_ISDIR(s.st_mode):
            for child in sorted(p.iterdir()):
                visit(child)
    visit(path)
    return result


def regular(tree):
    return {rel: info[2] for rel, info in tree.items() if stat.S_ISREG(info[1])}


def validate(path, platform):
    """A partial or unsigned app, or an unrelated archive, must never displace a good build."""
    version = NAME.fullmatch(path.name).group(2)
    if not platform:
        contents = path / "Contents"
        info = plistlib.loads((contents / "Info.plist").read_bytes())
        require(info.get("CFBundleVersion") == version and
                info.get("CFBundleIdentifier", "").split(".")[:3] == ["dev", "junheelee", "gangnamdream"], path)
        require(any(p.stat().st_size for p in (contents / "Resources").glob("GangnamDream*.pck")), path)
        subprocess.run(["/usr/bin/codesign", "--verify", "--deep", "--strict", path], check=True)
        return
    stem = path.name.removesuffix("-" + platform + ".zip").replace("Dream-Public-", "Dream-")
    with zipfile.ZipFile(path) as archive:
        names = {m.filename for m in archive.infolist() if m.file_size}
        if platform == "macOS":
            prefix = stem + ".app/Contents/"
            require(prefix + "Info.plist" in names and
                    any(n.startswith(prefix + "Resources/") and n.endswith(".pck") for n in names) and
                    any(n.startswith(prefix + "MacOS/") for n in names), path)
            info = plistlib.loads(archive.read(prefix + "Info.plist"))
            require(info.get("CFBundleVersion") == version, path)
        else:
            binary = ".exe" if platform == "Windows" else ".x86_64"
            require({stem + ".pck", stem + binary} == names, path)
        require(archive.testzip() is None, path)


def plan(folder):
    protected, stale = {}, {}
    for kind, versions in scan(folder).items():
        if len(versions) <= KEEP:
            continue
        complete = 0
        for key, entries in sorted(versions.items(), reverse=True):
            if not any(platform in (None, "macOS") for _, platform in entries):
                continue
            trees = {}
            try:
                for path, platform in entries:
                    trees[path] = snapshot(path)
                    validate(path, platform)
                    require(snapshot(path) == trees[path], path)
            except (OSError, ValueError, KeyError, subprocess.SubprocessError, zipfile.BadZipFile,
                    plistlib.InvalidFileException) as exc:
                print(f"보존 · 확인이 필요한 {kind} {key}: {exc}", file=sys.stderr)
                continue
            complete += 1
            if complete <= KEEP:
                protected.update(trees)
            elif not any((p.parent / ".keep").exists() for p in trees):
                stale.update(trees)
    return protected, stale


def digest(path, external=False):
    hasher = hashlib.sha256()
    with path.open("rb") as stream:
        if external and sys.platform == "darwin":
            import fcntl
            fcntl.fcntl(stream, 48, 1)  # Darwin F_NOCACHE
        for block in iter(lambda: stream.read(4 * 1024 * 1024), b""):
            hasher.update(block)
    return hasher.hexdigest()


def file_at(path, relative):
    return path if relative == Path(".") else path / relative


def copy_item(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    require(target.resolve() == target and not target.exists(), target)
    if sys.platform == "darwin":
        subprocess.run(["/usr/bin/ditto", source, target], check=True)
    elif source.is_dir():  # isolated filesystem tests on other hosts
        shutil.copytree(source, target, symlinks=True)
    else:
        shutil.copy2(source, target)


def archive(folder, volume, uuid, protected, stale):
    """Commit all verified copies before removing a single original. Keep partial copies on error."""
    def check_disk():
        require(identity(volume) == uuid, "설정한 외장 디스크가 연결되지 않았습니다")
    check_disk()
    needed = sum(sum(regular(tree).values()) for tree in stale.values())
    require(shutil.disk_usage(volume).free > needed + 1024**3, "외장 공간 부족")
    store = volume / "GangnamDream-Builds"
    require(store.resolve() == store, store)
    store.mkdir(mode=0o700, exist_ok=True)
    batch = Path(tempfile.mkdtemp(prefix=datetime.datetime.now().strftime("%Y%m%d-%H%M%S-"), dir=store))
    print(f"빌드 보관 위치 {batch}")
    copied, sums = {}, []
    for src, tree in stale.items():
        check_disk()
        require(snapshot(src) == tree, src)
        dst = batch / src.relative_to(folder)
        copy_item(src, dst)
        dest = snapshot(dst)
        require(set(tree) == set(dest) and regular(tree) == regular(dest), dst)
        for name in regular(tree):
            a, b = file_at(src, name), file_at(dst, name)
            value = digest(a)
            require(digest(b, external=True) == value, b)
            rel = str(b.relative_to(batch))
            require(not any(ch in rel for ch in "\n\r\\"), rel)
            sums.append(f"{value}  {rel}\n")
        copied[dst] = dest
    check_disk()
    manifest = batch / "SHA256SUMS.txt"
    with manifest.open("x") as stream:
        stream.writelines(sums)
        stream.flush()
        os.fsync(stream.fileno())
        if sys.platform == "darwin":
            import fcntl
            fcntl.fcntl(stream, 51)  # Darwin F_FULLFSYNC
    require(manifest.read_text() == "".join(sums), manifest)
    for path, tree in {**protected, **stale, **copied}.items():
        require(snapshot(path) == tree, path)
    processes = subprocess.check_output(["/bin/ps", "-ax", "-o", "comm="], text=True)
    for src, tree in stale.items():
        if str(src) + "/" in processes or (src.parent / ".keep").exists():
            print(f"보존 · 사용 중이거나 고정한 빌드 {src}")
            continue
        check_disk()
        for survivor, expected in protected.items():
            require(snapshot(survivor) == expected, survivor)
        dst = batch / src.relative_to(folder)
        require(snapshot(dst) == copied[dst] and snapshot(src) == tree, src)
        for name, info in reversed(list(tree.items())):
            path = file_at(src, name)
            require(path.resolve() == path and path.lstat().st_ino == info[0], path)
            if stat.S_ISDIR(info[1]):
                path.rmdir()  # never recursively delete unexpected additions
            else:
                require(snapshot(path)[Path(".")] == info, path)
                path.unlink()
        print(f"외장 보관 완료 {src.name}")
    return batch


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--configure", type=Path, help="Register the mounted external volume on this Mac")
    mode.add_argument("--after-build", action="store_true", help="Archive verified superseded builds if configured")
    args = parser.parse_args()
    if args.configure:
        uuid = identity(args.configure)
        CONFIG.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        with CONFIG.open("x") as stream:
            json.dump({"mount": str(args.configure), "uuid": uuid}, stream)
        print(f"설정 저장 {CONFIG}")
        return
    if not args.after_build:
        _, stale = plan(DOWNLOADS)
        print(f"이동 예정 {len(stale)}개")
        for path in stale:
            print(path)
        return
    if not CONFIG.exists():
        return
    import fcntl
    with CONFIG.open() as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        config = json.load(lock)
        protected, stale = plan(DOWNLOADS)
        if stale:
            archive(DOWNLOADS, Path(config["mount"]), config["uuid"], protected, stale)
        else:
            print("빌드 보관 · 이동할 이전 버전 없음")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        sys.exit(f"빌드 보관 중단 · 다음 빌드에서 다시 확인합니다. {exc}")
