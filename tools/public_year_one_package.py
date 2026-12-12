"""Project the reviewed year-one shipping inventory into an isolated Git export."""
from pathlib import Path
import json
import re

SCOPE = Path("tools/public_year_one_scope.json")
LOCALES = ("", "_en", "_ja", "_zh-CN", "_zh-TW")
MEDIA = {".webp", ".png", ".jpg", ".ogg", ".wav", ".mp3"}


# The shared crisis scene can run before week 48.
CRISIS_FORMATS = {"account": 1, "empty": 0, "loan": 1, "stake": 1, "lost": 2, "spent": 0, "again": 0}
CRISIS_LANGUAGES = {"ko", "en", "ja", "zh-CN", "zh-TW"}


def verify_crisis_words(rows):
    if set(rows) != set(CRISIS_FORMATS):
        raise ValueError(f"packed gambling crisis keys differ: {set(rows) ^ set(CRISIS_FORMATS)}")
    for key, count in CRISIS_FORMATS.items():
        translations = rows[key]
        if set(translations) != CRISIS_LANGUAGES:
            raise ValueError(f"gambling crisis languages differ: {key}")
        for language, template in translations.items():
            if (not isinstance(template, str) or not template.strip()
                    or re.findall(r"%[%a-zA-Z]?", template) != ["%s"] * count
                    or "<null>" in template):
                raise ValueError(f"invalid gambling crisis format: {key}/{language}")


def read(path):
    return json.loads(path.read_text())


def write(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n")


def subset(data, keys):
    return {k: v for k, v in data.items() if k in keys}


def project(stage):
    stage = Path(stage).resolve()
    # Never project over the original data, an imported project or a working tree.
    if ((stage / ".godot").exists() or any((p / ".git").exists() for p in [stage, *stage.parents])
            or 'config/year_one_demo=true' not in (stage / "project.godot").read_text()):
        raise ValueError("year-one staging directory required before import")
    policy = read(stage / SCOPE)
    events = set(policy["events"])
    media = set(policy["media"])
    endings = set(policy["early_endings"])
    content = stage / "content"
    published = {}
    for suffix in LOCALES:
        ids = set()
        for path in sorted((content / ("events" + suffix)).glob("*.json")):
            original = read(path)
            rows = [row for row in original if row["id"] in events]
            if rows:
                write(path, rows)
                ids.update(row["id"] for row in rows)
            else:
                path.unlink()
        if ids != events:
            raise ValueError(f"event scope mismatch {suffix}: {sorted(ids ^ events)}")
        old = content / f"endings{suffix}.json"
        rows = [row for row in read(old) if row["id"] in endings]
        if {row["id"] for row in rows} != endings:
            raise ValueError(f"early endings missing {suffix}")
        write(content / f"year_one_early_endings{suffix}.json", rows)
        old.unlink()
        published[suffix or "ko"] = len(ids)
    registry = stage / "autoloads/DataRegistry.gd"
    src = registry.read_text().replace("res://content/endings", "res://content/year_one_early_endings")
    src = re.sub(r'^\s*"res://(content/events/[^"]+)",$', lambda m: m[0] if (stage / m[1]).exists() else "", src, flags=re.M)
    registry.write_text(src)
    code = "\n".join(p.read_text() for folder in ("autoloads","systems","scenes","ui_components")
                     for p in (stage / folder).rglob("*.gd"))
    for p in (content / "meta").glob("*.json"):
        if p.name.startswith("chapter5_") or f"res://content/meta/{p.name}" not in code:
            p.unlink()
    # This map also serves a legacy first-year viewer. Never ship its later chapters.
    path = content / "meta/story_map.json"
    obj = read(path)
    obj["chapters"] = [c for c in obj["chapters"] if c["chapter"] == 1]
    for key in ("vertical_slices", "long_term_decisions", "carryover_slots", "commitment_causality"):
        obj.pop(key, None)
    obj["scope"]["months"] = [1, 12]
    write(path, obj)
    for name in ("story_rules", "scene_end_holds"):
        path = content / "meta" / (name + ".json")
        if path.exists():
            data = read(path)
            if name == "story_rules":
                data["events"] = subset(data["events"], events)
            else:
                data = subset(data, events)
            write(path, data)
    path = content / "meta/hands_on_beats.json"
    write(path, [row for row in read(path) if row["month"] <= 12 and row["event_id"] in events])
    for name in ("gamble_branch", "invest_branch", "rhythm_recall"):
        path = content / f"meta/{name}_ledger.json"
        key = "recalls" if name == "rhythm_recall" else "beats"
        obj = read(path)
        obj[key] = [row for row in obj[key] if row["event_id"] in events]
        write(path, obj)
    # Shared code preloads these containers. Keep only text that the first year can display.
    for year, keys in {
        "two": "sell buy bought sold flat close flat_end watch bet line_again home_again",
        "three": "", "four": " ".join(CRISIS_FORMATS), "five": "offer gain loss left apart door_passed door_watched door_played",
    }.items():
        path = stage / f"locale/year_{year}_choices.json"
        rows = subset(read(path), keys.split())
        if year == "four":
            verify_crisis_words(rows)
        write(path, rows)
    path = stage / "locale/year_one_continuity.json"
    write(path, {key: value for key, value in read(path).items()
                 if not key.startswith(("echo_arc_", "note_arc_")) or key.rsplit("_", 1)[0][5:] in events})
    thoughts = stage / "locale/minjun_thoughts.json"
    write(thoughts, subset(read(thoughts), events | {"label"}))
    thread = stage / "locale/chapter_story.json"
    write(thread, {k: v for k, v in read(thread).items() if 1 <= int(k) <= 12})
    write(stage / "locale/later_outings.json", {})
    story_mode = stage / "scenes/StoryMode.gd"
    script = story_mode.read_text()
    placeholder = stage / "assets/year_one_unused_cut.tres"
    placeholder.write_text('[gd_resource type="Resource" format=3]\n\n[resource]\n')
    for path in (stage / "assets").glob("*.tres"):
        clock = re.match(r"([wm])(\d+)_", path.name)
        if clock and int(clock[2]) > (48 if clock[1] == "w" else 12):
            script = script.replace("res://assets/" + path.name, "res://assets/" + placeholder.name)
            path.unlink()
    story_mode.write_text(script)
    source_manifest = stage / "assets/audio/AUDIO_SOURCE_MANIFEST.json"
    provenance = read(source_manifest)
    provenance["assets"] = {name: row for name, row in provenance["assets"].items()
                            if "assets/audio/" + name in media}
    write(source_manifest, provenance)
    for path in (stage / "assets").glob("*.json"):
        if f"res://assets/{path.name}" not in code:
            path.unlink()
            continue
        obj = read(path)
        if "events" in obj:
            obj["events"] = subset(obj["events"], events)
        if "event_intents" in obj:
            obj["event_intents"] = {k: [e for e in row if e in events] for k,row in obj["event_intents"].items()}
        if "transition_edges" in obj:
            obj["transition_edges"] = {k:v for k,v in obj["transition_edges"].items() if set(k.split("->")) <= events}
        if "ending_contracts" in obj:
            obj["ending_contracts"] = subset(obj["ending_contracts"], endings)
        write(path, obj)
    missing = [path for path in media if not (stage / path).is_file()]
    if missing:
        raise ValueError(f"media missing in source: {missing}")
    for path in (stage / "assets").rglob("*"):
        if path.suffix.lower() in MEDIA and path.relative_to(stage).as_posix() not in media:
            path.unlink()
            Path(str(path) + ".import").unlink(missing_ok=True)
    # The sound loader eagerly opens its entire table on boot.
    sounds = stage / "autoloads/AudioManager.gd"
    sounds.write_text(re.sub(r'^\s*"[^"]+": "res://(assets/audio/[^"]+)",$',
        lambda m: m[0] if m[1] in media else "", sounds.read_text(), flags=re.M))
    # Only runtime and legally required files enter the export.
    preset = stage / "export_presets.cfg"
    preset.write_text(preset.read_text().replace('exclude_filter="tools/*, docs/*, build/*"',
        'exclude_filter="tools/*, docs/*, build/*, assets/store/*"'))
    preset.write_text(preset.read_text().replace("assets/audio/*.md", "assets/audio/AUDIO_THIRD_PARTY_NOTICES.md"))
    return {"events_by_locale": published, "early_endings": sorted(endings), "media_count": len(media)}


def verify(pack, stage):
    """Compare the finished PCK to its input scope, including imported binary payloads."""
    from release_content_inventory import parse_pck_directory, pck_entry_bytes
    from story_demo_successor_package_audit import pck_inventory

    inventory = pck_inventory(pack, stage)
    header, entries, errors = parse_pck_directory(pack)
    if errors:
        raise ValueError(errors)
    policy = read(stage / SCOPE)
    paths = set(entries)
    expected_media = {p for p in policy["media"] if Path(p).suffix in MEDIA}
    actual_media = {p[:-7] for p in paths if p.startswith("assets/") and p.endswith(".import")
                    and Path(p[:-7]).suffix in MEDIA}
    if expected_media != actual_media:
        raise ValueError(f"packed media scope differs: {sorted(expected_media ^ actual_media)}")
    expected_locale = {p.relative_to(stage).as_posix() for p in (stage / "locale").glob("*.json")}
    if expected_locale != {p for p in paths if p.startswith("locale/") and p.endswith(".json")}:
        raise ValueError("packed locale file set differs")
    with pack.open("rb") as f:
        def payload(name):
            return pck_entry_bytes(f, header["base_offset"], entries[name])
        verify_crisis_words(json.loads(payload("locale/year_four_choices.json")))
        if set(json.loads(payload("locale/minjun_thoughts.json"))) - set(policy["events"]) - {"label"}:
            raise ValueError("demo includes thoughts from a later year")
        if set(json.loads(payload("locale/chapter_story.json"))) != {str(i) for i in range(1, 13)}:
            raise ValueError("demo must include just the first twelve months of the chapter story")
        for p in expected_locale:
            if payload(p) != (stage / p).read_bytes():
                raise ValueError(f"packed locale differs: {p}")
        imported = set()
        for path in paths:
            if path.endswith(".import"):
                for dep in re.findall(rb'path(?:\.\w+)?="res://([^"]+)"', payload(path)):
                    name = dep.decode()
                    if name not in paths:
                        raise ValueError(f"broken import: {path} -> {name}")
                    imported.add(name)
        orphan = {p for p in paths if p.startswith(".godot/imported/")} - imported
        if orphan:
            raise ValueError(f"unclaimed imported payloads: {sorted(orphan)}")
        for suffix in LOCALES:
            files = [p for p in paths if p.startswith("content/events" + suffix + "/")]
            ids = [r["id"] for p in files for r in json.loads(payload(p))]
            if sorted(ids) != policy["events"]:
                raise ValueError(f"event IDs differ: {suffix}")
            ep = f"content/year_one_early_endings{suffix}.json"
            if sorted(r["id"] for r in json.loads(payload(ep))) != sorted(policy["early_endings"]):
                raise ValueError(f"ending IDs differ: {suffix}")
    return {"pck_sha256": inventory["sha256"], "pck_bytes": inventory["bytes"],
            "entries": len(paths), "event_count_per_language": len(policy["events"]),
            "early_endings": policy["early_endings"], "raster_and_audio_files": len(actual_media),
            "orphan_imports": 0}
