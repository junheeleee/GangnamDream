"""Verify the two fresh-title recordings produced by run_year_one_demo.py --capture-transitions."""
import argparse
import itertools
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageStat


TIME_CARDS = {
    "story_flashforward": "penthouse_view.png",
    "story_arrival": "goshiwon_room.png",
    "story_knee_door": "dad_house.jpg",
    "story_last_payment_wait": "bank_service_counter_rainy_day.png",
}


def require(value, message):
    if not value:
        raise ValueError(message)


def check(folder, sheets):
    rows = [json.loads(line) for line in (folder / "frames.jsonl").read_text().splitlines()]
    views = []

    def add(label, samples):
        for row in samples:
            require("image" in row, f"{label}: missing drawn frame {row['frame']}")
        views.append((label, samples))

    def after(block):
        return rows[block[-1]["frame"]:]

    def groups(surface):
        return [list(items) for key, items in itertools.groupby(rows, key=lambda r: r["surface"]) if key == surface]

    require(all(row["frame"] == i for i, row in enumerate(rows, 1)), "frame gap")
    for event, art in TIME_CARDS.items():
        block, = groups("time-" + event)
        fade = [r for r in block if r["card"] < 1]
        require(12 <= len(fade) <= 15, f"{event}: fade outside 0.4–0.5 s at 30 fps")
        require(all(r["art"] == art and not r["snapshot"] and not r["typing"] and not r["letters"] for r in fade), f"{event}: stale picture or early typing")
        require(all(b["card"] < a["card"] for a, b in zip(fade, fade[1:])), f"{event}: interrupted fade")
        opened = after(block)[:2]
        require(all(r["event"] == event and r["art"] == art and not r["snapshot"] for r in opened), f"{event}: previous picture on uncover")
        add(event, [block[len(block)//2], block[-len(fade)-1], fade[0], fade[len(fade)//2], *opened])
        # Independently confirm the window pixels brighten as the real black cover clears.
        for row in (fade[0], opened[-1]):
            require(Image.open(folder / row["image"]).size == (1280, 800), "wrong capture resolution")
        def brightness(row):
            with Image.open(folder / row["image"]) as image:
                return ImageStat.Stat(image.crop((80, 80, 1200, 520)).convert("L")).mean[0]
        require(brightness(fade[0]) < brightness(opened[-1]) * 0.3, f"{event}: captured pixels do not reveal the scene")

    for month, week, event in [(1, 2, "arc_intro_02_dad_call"), (2, 6, "arc_intro_03_sns")]:
        block, = groups(f"reading-{month}")
        visible = next(r for r in after(block) if r["cover"] == 0)
        between = after(block)[:visible["frame"] - block[-1]["frame"]]
        require(block[0]["turn"] == week and block[-1]["art"] != visible["art"], "unexpected reading or destination")
        for row in between:
            if row["cover"] < 1:
                require(row["event"] == event and row["art"] == "goshiwon_room.png" and not row["snapshot"], f"W{week}: wrong destination")
                if row["cover"] > 0:
                    require(not row["typing"] and not row["letters"], f"W{week}: text started under cover")
        add(f"W{week:02} reading", [block[-2], block[-1], between[0], between[len(between)//2], visible, rows[visible["frame"]]])

    chapter, = groups("chapter")
    chapter_next = after(chapter)
    uncovered = next(r for r in chapter_next if r["cover"] == 0)
    require(uncovered["surface"] == "reading-1", "chapter did not reveal the W2 reading")
    add("Chapter to W02", [chapter[-2], chapter[-1], chapter_next[0], chapter_next[4], chapter_next[8], uncovered])
    closings = [block for block in groups("settlement") if block[0]["turn"] == 49]
    require(len(closings) == 2, "missing W48 closing or its cold replay")
    settlement = closings[0]
    first = settlement[0]["frame"] - 1
    add("W48 to settlement", [rows[first - 2], rows[first - 1], settlement[0], settlement[3], settlement[7], settlement[-1]])
    ending = groups("year-end")[-1]
    add("W48 receipt to end", [closings[-1][-2], closings[-1][-1], ending[0], ending[3], ending[7], ending[-1]])
    title = after(ending)
    revealed = next(r for r in title if r["cover"] == 0)
    require(revealed["scene"] == "StartMenu.gd", "last card did not release to title")
    add("Year-end to title", [ending[-2], ending[-1], title[0], title[4], title[8], revealed])

    first_story = next(r["frame"] for r in rows if r["scene"] == "StoryMode.gd")
    live = rows[first_story-1:revealed["frame"]]
    transit = [r for r in live if r["scene"] in ("MainGame.gd", "") and not r["surface"]]
    require(transit and all(r["cover"] == 1 for r in transit), "uncovered hub or scene swap")
    reading_surfaces = {r["surface"] for r in live if r["surface"].startswith("reading-")}
    for surface in sorted(reading_surfaces | {"invitation", "settlement", "year-end"}):
        for block in groups(surface):
            destination = next(r for r in after(block) if r["cover"] < 1)
            require(destination["surface"] or destination["scene"] in ("StoryMode.gd", "StartMenu.gd"), f"exposed hub after {surface}")
            if destination["scene"] == "StoryMode.gd":
                stable = next(r for r in rows[destination["frame"]-1:] if r["cover"] == 0)
                fade = rows[destination["frame"]-1:stable["frame"]]
                require(all(r["event"] == stable["event"] and r["art"] == stable["art"] and not r["snapshot"] for r in fade), f"stale layer after {surface}")
                require(all(not r["letters"] and not r["typing"] for r in fade if r["cover"] > 0), f"early paragraph after {surface}")
    print(f"{folder.name}: {len(rows)} drawn frames, {len(transit)} fully covered intermediate frames, "
          f"{len(groups('invitation'))} invitations, {len(groups('settlement'))} settlement visits")
    for part, subset in [("prologue", views[:4]), ("year", views[4:])]:
        canvas = Image.new("RGB", (6 * 224, len(subset) * 182), "#171b21")
        draw = ImageDraw.Draw(canvas)
        for y, (label, samples) in enumerate(subset):
            draw.text((5, y*182+2), f"{folder.name.upper()}   {label}", fill="white")
            for x, r in enumerate(samples):
                with Image.open(folder / r["image"]) as image:
                    canvas.paste(image.resize((224, 140), Image.Resampling.LANCZOS), (224*x, y*182+18))
                draw.text((224*x+4, y*182+160), f"frame {r['frame']}", fill="#d6d9dd")
        canvas.save(sheets / f"{folder.name}-{part}.jpg", quality=91)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("sheets", type=Path)
    args = parser.parse_args()
    args.sheets.mkdir(exist_ok=True, parents=True)
    for locale in ("ko", "en"):
        check(args.evidence / locale, args.sheets)
