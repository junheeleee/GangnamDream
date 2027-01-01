#!/usr/bin/env python3
"""Keep the list of pictures and sounds the late fifth-year episodes still need.

docs/late_story_assets.json is written by hand. This tool compares it with what
content/meta/late_story.json really shows, so a stand-in cannot be forgotten.

    python3 tools/late_story_assets.py            # check
    python3 tools/late_story_assets.py --write    # redraw docs/LATE_STORY_ASSETS.md
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BOOK = ROOT / "content/meta/late_story.json"
LIST = ROOT / "docs/late_story_assets.json"
PAGE = ROOT / "docs/LATE_STORY_ASSETS.md"
REGISTRY = ROOT / "autoloads/ImageRegistry.gd"
FITS = {"맞음", "임시"}


def numbers(text: str) -> set[int]:
    out: set[int] = set()
    for token in str(text).split():
        ends = token.rsplit(":", 1)[-1].split("-")
        out.update(range(int(ends[0]), int(ends[-1]) + 1))
    return out


def problems(book: dict, wanted: dict, registry: str) -> list[str]:
    errors = []
    used, faceless, inserts = set(), set(), {}
    for name, info in book["books"].items():
        remote, faces = set(), {}
        inserts[name] = set()
        for shot in info["stage"]:
            rows = numbers(shot["rows"])
            if "place" in shot:
                used.add((name, shot["place"], shot.get("sound", "")))
            if "call" in shot:
                remote |= rows
            if "with" in shot:
                remote -= rows
                for n in rows:
                    faces[n] = set(shot.get("faces", {}))
            if shot.get("insert"):
                inserts[name] |= rows
        # A requested picture will show the speaker itself.
        drawn = set().union(*(numbers(r["rows"]) for r in wanted["pictures"] if r["book"] == name), set())
        for who, text in info["say"].items():
            if who != "player" and any(n not in remote | drawn and who not in faces.get(n, ()) for n in numbers(text)):
                faceless.add((name, who))
    places = {(r["book"], r["place"], r.get("sound", "")): r for r in wanted["places"]}
    people = {(r["book"], r["who"]): r for r in wanted["faces"]}
    for label, real, listed in (("장소", used, set(places)), ("얼굴", faceless, set(people))):
        errors += [f"{label} 목록에 없음: {' / '.join(x)}" for x in sorted(real - listed)]
        errors += [f"{label} 이제 안 씀: {' / '.join(x)}" for x in sorted(listed - real)]
    for row in wanted["places"]:
        if row["fit"] not in FITS:
            errors.append(f"판정이 없음: {row['place']}")
        if row["fit"] == "임시" and not (row.get("need") and row.get("see")):
            errors.append(f"무엇으로 바꿀지 없음: {row['book']} {row['place']}")
    for row in wanted["faces"]:
        if not (row.get("need") and row.get("see")):
            errors.append(f"얼굴 설명이 없음: {row['who']}")
    for kind in ("pictures", "sounds"):
        for row in wanted[kind]:
            prefix = book["books"].get(row["book"], {}).get("prefix")
            if prefix is None or not row.get("need"):
                errors.append(f"{kind} 줄이 비었음: {row}")
                continue
            words = json.loads((ROOT / f"locale/late_{row['book']}.json").read_text(encoding="utf-8"))
            lost = [n for n in numbers(row["rows"]) if f"{prefix}{n:03d}" not in words]
            if lost:
                errors.append(f"없는 칸: {row['book']} {lost}")
            if kind == "pictures" and numbers(row["rows"]) <= inserts[row["book"]]:
                errors.append(f"그림이 이미 들어감, 목록에서 뺄 것: {row['title']}")
    for row in wanted["places"] + wanted["faces"] + wanted["pictures"]:
        for ref in row.get("see", []):
            if not (ROOT / ref).exists() and f'"{ref}"' not in registry:
                errors.append(f"참고 그림이 없음: {ref}")
    return errors


def page(wanted: dict) -> str:
    title = wanted["titles"]
    out = ["# 5년 차 그림과 소리 교체 목록", "",
           "<!-- tools/late_story_assets.py --write 가 만든다. docs/late_story_assets.json 을 고친다. -->", "",
           wanted["note"], "",
           "번호는 `locale/late_<편>.json`의 뒤 세 자리다. 장면과 번호를 잇는 곳은 `content/meta/late_story.json`의 `stage`다.", "",
           "## 1. 새로 그릴 장면 그림", "", "| 편 | 칸 | 장면 | 그릴 것 | 참고 |", "|---|---|---|---|---|"]
    see = lambda r: " ".join(f"`{x}`" for x in r.get("see", [])) or "-"
    out += [f"| {title[r['book']]} | {r['rows']} | {r['title']} | {r['need']} | {see(r)} |" for r in wanted["pictures"]]
    out += ["", "## 2. 얼굴이 없는 사람", "", "| 편 | 사람 | 그릴 것 | 참고 |", "|---|---|---|---|"]
    out += [f"| {title[r['book']]} | `{r['who']}` | {r['need']} | {see(r)} |" for r in wanted["faces"]]
    out += ["", "## 3. 임시로 쓰는 장소", "", "| 편 | 지금 쓰는 것 | 지금 소리 | 바꿀 것 | 참고 |", "|---|---|---|---|---|"]
    out += [f"| {title[r['book']]} | `{r['place']}` | {r.get('sound') or '-'} | {r['need']} | {see(r)} |"
            for r in wanted["places"] if r["fit"] == "임시"]
    out += ["", "## 4. 녹음이 필요한 소리", "", "| 편 | 칸 | 소리 |", "|---|---|---|"]
    out += [f"| {title[r['book']]} | {r['rows']} | {r['need']} |" for r in wanted["sounds"]]
    out += ["", "## 5. 그대로 써도 되는 장소", ""]
    out += [f"- {title[r['book']]}: `{r['place']}`" + (f". {r['need']}" if r.get("need") else "")
            for r in wanted["places"] if r["fit"] == "맞음"]
    return "\n".join(out) + "\n"


def main() -> int:
    book = json.loads(BOOK.read_text(encoding="utf-8"))
    wanted = json.loads(LIST.read_text(encoding="utf-8"))
    registry = REGISTRY.read_text(encoding="utf-8")
    errors = problems(book, wanted, registry)
    # The check must notice a place that nobody listed.
    probe = json.loads(json.dumps(wanted))
    probe["places"].pop()
    if not problems(book, probe, registry):
        errors.append("빠진 장소를 찾지 못함")
    if "--write" in sys.argv:
        PAGE.write_text(page(wanted), encoding="utf-8")
    elif not PAGE.exists() or PAGE.read_text(encoding="utf-8") != page(wanted):
        errors.append("LATE_STORY_ASSETS.md가 낡음: --write로 다시 만들 것")
    for line in errors:
        print("LATE_STORY_ASSETS_ERROR", line)
    if not errors:
        print("LATE_STORY_ASSETS_OK 임시 장소=%d 그림=%d 얼굴=%d 소리=%d" % (
            sum(r["fit"] == "임시" for r in wanted["places"]), len(wanted["pictures"]),
            len(wanted["faces"]), len(wanted["sounds"])))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
