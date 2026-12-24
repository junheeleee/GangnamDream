"""Play the isolated cut or exercise every fork using the real StoryMode buttons."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import secrets
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LANGS = ("ko", "en", "ja", "zh-CN", "zh-TW")

def events_for(lang):
    folder = "events" if lang == "ko" else "events_" + lang
    return json.loads((ROOT / "content" / folder / "jiyeon_twenty.json").read_text(encoding="utf-8"))


IDS = [x["id"] for x in events_for("ko")]
IDS.append("arc_y1_jiyeon_last_table")
# Name, answers in file order (dash = MUST NOT APPEAR), start, optional balance on reunion.
CASES = [
    ("honest", "000-0000", 6000, None),
    ("water", "101-1111", 5999, None),
    ("broke", "000-1110", 0, None),
    ("return", "11-00011", 0, 43000),
    ("exact", "01-01100", 0, 37000),
    ("apology", "11-21010", 0, 36999),
    ("empty", "01-21101", 0, 0),
    ("decline", "01-1----", 50000, None),
    ("decline_low", "11-1----", 0, 36999),
]


def check_sources():
    originals = events_for("ko")
    audio = json.loads((ROOT / "assets/scene_audio_manifest.json").read_text(encoding="utf-8"))
    window = json.loads((ROOT / "locale/twenty_window.json").read_text(encoding="utf-8"))
    assert len(set(IDS)) == len(IDS) == 8 and set(IDS[:-1]) <= audio["events"].keys()
    for key in ("scene", "message", "meeting", "meal"):
        assert set(window[key]) == set(LANGS)
    for lang in LANGS:
        events = events_for(lang)
        assert [e["id"] for e in events] == IDS[:-1]
        assert window["message"][lang].strip() and window["message"][lang] in window["scene"][lang]
        for src, event in zip(originals, events):
            if lang != "ko":
                assert set(event) == {"id", "title", "description", "choices"}
                assert all(set(c) == {"text", "result_text"} for c in event["choices"])
            assert len(event["choices"]) == len(src["choices"])
            pairs = [(src["title"], event["title"]), (src["description"], event["description"])]
            for a, b in zip(src["choices"], event["choices"]):
                pairs.extend((a[k], b[k]) for k in ("text", "result_text"))
            for ko, line in pairs:
                assert line.strip() and line.count("{name}") == ko.count("{name}"), (lang, line)
                assert line.count("\n\n") == ko.count("\n\n"), (lang, line)
                assert "{" not in line.replace("{name}", "") and "｜" not in line and "¶" not in line


def verify(row, lang, route, start, summer):
    assert row["lang"] == lang, row
    assert row["visits"] == [key for key, n in zip(IDS, route) if n != "-"], row
    cash = start
    expected = []
    offers = {}
    delayed = route[1] == "1"
    for i, (key, n) in enumerate(zip(IDS, route)):
        if n == "-":
            continue
        if i == 3 and summer is not None:
            cash = summer
        turn = 74 if delayed and i >= 3 else 63
        expected.append([key, int(n), turn + (i == 7)])
        offers[key] = [0, 1]
        if i == 3 and cash < 37000:
            offers[key] = [1, 2]
        if i == 4 and cash < 6000:
            offers[key] = [1]
        if i == 0:
            cash += 100000
        if i == 1:
            cash -= 63000
        if i == 2 or (i == 3 and n == "0"):
            cash -= 37000
        if i == 4 and n == "0":
            cash -= 6000
    for i, key in enumerate(IDS):
        if route[i] == "-":
            continue
        ambient, cues = row["sound"][key]
        assert ambient == ("rain", "street", "room", "rain", "cafe", "cafe", "street", "room")[i], (key, ambient)
        sounds = {0: ["traffic_pass", "bicycle_impact"], 2: ["phone_vibrate"], 5: ["phone_vibrate"]}
        assert [token.split(":")[-1] for token in cues] == sounds.get(i, []), (key, cues)
    assert row["answers"] == expected and row["offers"] == offers, row
    assert row["money"] == cash >= 0, row
    flags = row["flags"]
    closed = route[3] == "1"
    for key in ("arc_jiyeon_crash_seen", "twenty_repair_advance", "twenty_bicycle_fixed"):
        assert flags.get(key), row
    for key in ("arc_jiyeon_store_seen", "jiyeon_acknowledged", "jiyeon_shared_phone", "jiyeon_kept_cafe_appointment"):
        assert bool(flags.get(key)) != closed, row
    assert not flags.get("jiyeon_repair_cash_received"), row
    assert bool(flags.get("twenty_inflated")) == delayed, row
    assert bool(flags.get("twenty_closed")) == closed, row
    assert bool(flags.get("twenty_medical")) == (route[3] == "2"), row


def run(lang, case, capture=None):
    name, route, start, summer = case
    # StoryNameplateBootstrap refuses a pre-existing save directory before autoloads.
    with tempfile.TemporaryDirectory(prefix="jiyeon-reading-") as temp:
        env = {k: v for k, v in os.environ.items() if not k.startswith("TWENTY_")}
        for key in ["HOME", "CFFIXED_USER_HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_CONFIG_HOME"]:
            env[key] = temp
        env.update(STORY_NAMEPLATE_QA_NAMESPACE="GangnamDream_StoryNameplateQA_" + secrets.token_hex(16),
                   TWENTY_LANG=lang, TWENTY_CASH=str(start))
        cmd = [env.get("GODOT", "godot"), "--path", str(ROOT), "--log-file", str(Path(temp) / "play.log")]
        if route:
            env["TWENTY_ANSWERS"] = json.dumps({k: int(n) for k, n in zip(IDS, route) if n != "-"})
            cmd += ["--fixed-fps", "60", "--audio-driver", "Dummy"]
            if capture:
                folder = capture.resolve() / lang / name
                folder.mkdir(parents=True)
                env["TWENTY_CAPTURE"] = str(folder)
                cmd += ["--windowed", "--resolution", "1280x800", "--position", "-4000,-3500"]
            else:
                cmd.append("--headless")
        if name == "broke":
            env["TWENTY_NAME"] = "Luca"
        if summer is not None:
            env["TWENTY_SUMMER"] = str(summer)
        cmd += ["--script", "res://tools/StoryNameplateBootstrap.gd", "--scene", "res://tools/jiyeon_twenty/Episode.tscn"]
        result = subprocess.run(cmd, env=env, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                text=True, timeout=180 if route else None)
        output = result.stdout
        if result.returncode or "SCRIPT ERROR:" in output or "ERROR:" in output:
            raise RuntimeError(f"{lang}/{name}\n{output[-4000:]}")
        rows = [json.loads(s.removeprefix("TWENTY_RESULT ")) for s in output.splitlines()
                if s.startswith("TWENTY_RESULT ")]
        if route:
            assert len(rows) == 1, output[-2000:]
            if capture:
                (folder / "result.json").write_text(json.dumps(rows[0], ensure_ascii=False), encoding="utf-8")
            verify(rows[0], lang, route, start, summer)
        if rows:
            print(lang, name, rows[0]["money"], rows[0]["affinity"], flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lang", choices=LANGS)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--case", choices=[case[0] for case in CASES])
    parser.add_argument("--jobs", type=int, default=1, choices=range(1, 5))
    parser.add_argument("--capture", type=Path)
    parser.add_argument("--cash", type=int, default=50000)
    args = parser.parse_args()
    check_sources()
    if args.check:
        tasks = [(lang, case) for lang in LANGS if args.lang in (None, lang)
                 for case in CASES if args.case in (None, case[0])]
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            list(pool.map(lambda pair: run(*pair, args.capture), tasks))
        print("TWENTY_OK", len(tasks))
    elif args.case or args.capture or args.cash < 0:
        parser.error("Use --check for automatic cases and screenshots. Cash must be nonnegative.")
    else:
        run(args.lang or "ko", ("play", None, args.cash, None))
