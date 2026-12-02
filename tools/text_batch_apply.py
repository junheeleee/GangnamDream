#!/usr/bin/env python3
"""Preview a Claude-authored JSON replacement table. Pass --apply to write.

The table is a JSON array. Each row has event_id, field, before and after.
Use a choice_index for choice fields. field is a key or a list of nested keys.
before and after are objects with exactly ko, en, ja, zh-CN and zh-TW strings.
The displayed content-rating changes are for review. Rating baselines are never
accepted by this command.
"""

import argparse
from dataclasses import replace
import json
import os
from pathlib import Path
import re
import sys
import tempfile

import full_game_localization as loc
import release_content_inventory as rating

ROOT = Path(__file__).resolve().parents[1]
LANGUAGES = ("ko", "en", *loc.LOCALES)
LEDGER = ROOT / "content/meta/full_game_localization.json"
DECODER = json.JSONDecoder()
SPACE = re.compile(r"\s*")


def targeted_edit(source, changes):
    """Locate by JSON path, then replace only selected quoted literals."""
    edits = []

    def scan(offset, path):
        offset = SPACE.match(source, offset).end()
        if path in changes:
            old, new = changes[path]
            actual, end = DECODER.raw_decode(source, offset)
            if actual != old:
                raise ValueError(f"{path}: original text changed")
            edits.append((offset, end, json.dumps(new, ensure_ascii=False)))
            return end
        if path not in parents:
            return DECODER.raw_decode(source, offset)[1]
        kind = source[offset]
        if kind not in "[{":
            raise ValueError(f"{path}: missing container")
        end_char = "]" if kind == "[" else "}"
        pos = SPACE.match(source, offset + 1).end()
        index = 0
        while source[pos] != end_char:
            key = index
            if kind == "{":
                key, pos = DECODER.raw_decode(source, pos)
                pos = SPACE.match(source, pos).end() + 1
            pos = SPACE.match(source, scan(pos, path + (key,))).end()
            if source[pos] == ",":
                pos = SPACE.match(source, pos + 1).end()
            index += 1
        return pos + 1

    parents = {path[:i] for path in changes for i in range(len(path))}
    scan(0, ())
    if len(edits) != len(changes):
        raise ValueError("missing text replacement path")
    chunks = []
    previous = 0
    for start, end, value in edits:
        chunks.extend((source[previous:start], value))
        previous = end
    return "".join([*chunks, source[previous:]])


def read(path):
    return path.read_bytes().decode("utf-8")


def load_languages(wanted):
    records = {}
    snapshots = {}
    for lang in LANGUAGES:
        folder = "events" if lang == "ko" else f"events_{lang}"
        for path in sorted((ROOT / "content" / folder).glob("*.json")):
            source = read(path)
            raw = loc.loads(source)
            rows = rating.event_array(raw, path)
            for index, event in enumerate(rows):
                eid = event["id"]
                if eid in wanted:
                    key = (lang, eid)
                    if key in records:
                        raise ValueError(f"duplicate event {key}")
                    prefix = ("events", index) if isinstance(raw, dict) else (index,)
                    records[key] = (path, prefix, event)
                    snapshots[path] = source
    return records, snapshots


def rating_fingerprints(edits):
    ko, owners, _ = rating.load_event_corpus(rating.EVENT_ROOT)
    en, _, _ = rating.load_event_corpus(rating.EVENT_EN_ROOT)
    axes = loc.read_json(ROOT / "content/meta/release_content_inventory.json")["content_axes"]

    def snapshot():
        result = {}
        for axis in axes:
            fp = rating.candidate_fingerprint(axis, ko, en, owners)
            if fp:
                result[axis["id"]] = {k: v for k, v in fp.items() if k not in ("event_ids", "files")}
        return result

    before = snapshot()
    for (lang, eid), (_, _, row) in edits.items():
        if lang == "ko":
            ko[eid] = row
        elif lang == "en":
            en[eid] = row
    after = snapshot()
    return {axis: {"before": fp, "after": after[axis]} for axis, fp in before.items() if after[axis] != fp}


def plan(rows):
    if not isinstance(rows, list) or not rows:
        raise ValueError("expected a nonempty JSON row array")
    for row in rows:
        if not isinstance(row, dict) or set(row) - {"event_id", "field", "choice_index", "before", "after"}:
            raise ValueError("unexpected replacement row or column")
    inventory = loc.collect(ROOT)
    leaves = {leaf.id: leaf for leaf in inventory["leaves"] if leaf.group == "events"}
    records, original = load_languages({row["event_id"] for row in rows})
    changes = {}
    ledger_source = read(LEDGER)
    ledger = loc.loads(ledger_source)
    if loc.digest(ledger["accepted"]) != ledger["accepted_sha256"]:
        raise ValueError("existing receipt ledger digest mismatch")
    seen = set()
    for row in rows:
        eid = row["event_id"]
        field = row["field"]
        path = tuple(field) if isinstance(field, list) else (field,)
        if not path or any(not isinstance(key, str) or not key for key in path):
            raise ValueError(f"{eid}: invalid field")
        if "choice_index" in row:
            index = row["choice_index"]
            if type(index) is not int or index < 0:
                raise ValueError(f"{eid}: invalid choice_index")
            path = ("choices", index, *path)
        leaf_id = f"events:{eid}:{loc.pointer(path)}"
        leaf = leaves.get(leaf_id)
        if leaf is None or leaf.runtime_support != "builtin_overlay_static_only" or leaf_id in seen:
            raise ValueError(f"{leaf_id}: unknown, unsupported, or duplicate field")
        seen.add(leaf_id)
        old, new = row["before"], row["after"]
        for cells in (old, new):
            if set(cells) != set(LANGUAGES) or any(not isinstance(v, str) or not v.strip() for v in cells.values()):
                raise ValueError(f"{leaf_id}: expected five nonempty strings")
        updated = replace(leaf, source=new["ko"])
        for lang in LANGUAGES:
            file, prefix, event = records[lang, eid]
            if loc.get_at(event, path) != old[lang]:
                raise ValueError(f"{leaf_id}/{lang}: original text mismatch")
            if lang in loc.LOCALES:
                errors = loc.translation_errors(updated, lang, new[lang])
                if errors:
                    raise ValueError(f"{leaf_id}/{lang}: {errors}")
                ledger["accepted"][lang][leaf_id] = {
                    "source_sha256": updated.source_sha256,
                    "target_sha256": loc.digest(new[lang]),
                }
            if old[lang] != new[lang]:
                changes.setdefault(file, {})[prefix + path] = (old[lang], new[lang])
                loc.set_at(event, path, new[lang])

    planned = {file: targeted_edit(original[file], patch) for file, patch in changes.items()}
    ledger["accepted_sha256"] = loc.digest(ledger["accepted"])
    ledger_text = json.dumps(ledger, ensure_ascii=False, indent=2) + "\n"
    original[LEDGER] = ledger_source
    if ledger_text != ledger_source:
        planned[LEDGER] = ledger_text
    return original, planned, rating_fingerprints(records)


def apply(original, planned):
    # Stage every byte before touching a destination. Retain prior bytes in
    # the same filesystem so a failed later rename can roll back earlier ones.
    with tempfile.TemporaryDirectory(prefix=".text-batch-", dir=ROOT) as folder:
        staged, backups = {}, {}
        for i, (file, value) in enumerate(planned.items()):
            staged[file] = Path(folder) / f"{i}.new"
            backups[file] = Path(folder) / f"{i}.old"
            for dest, text in ((staged[file], value), (backups[file], original[file])):
                dest.write_bytes(text.encode("utf-8"))
                dest.chmod(file.stat().st_mode & 0o777)
        written = []
        try:
            for file, snapshot in original.items():
                if read(file) != snapshot:
                    raise ValueError(f"{file}: source or translation changed during review")
            for file in planned:
                if read(file) != original[file]:
                    raise ValueError(f"{file}: changed during review")
                os.replace(staged[file], file)
                written.append(file)
        except BaseException:
            for file in reversed(written):
                os.replace(backups[file], file)
            raise


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("table", type=Path)
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()
    try:
        original, planned, ratings = plan(loc.read_json(args.table))
        if args.apply:
            lock = ROOT / ".text_batch_apply.lock"
            try:
                lock.mkdir()
            except FileExistsError:
                raise ValueError(f"another batch has claimed {lock}") from None
            try:
                apply(original, planned)
            finally:
                lock.rmdir()
        print(json.dumps({"applied": args.apply, "files": [str(p.relative_to(ROOT)) for p in planned],
                          "rating_fingerprint_changes": ratings}, ensure_ascii=False, indent=2))
    except (ValueError, KeyError, OSError, TypeError, IndexError) as error:
        print(f"TEXT_BATCH_ERROR {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
