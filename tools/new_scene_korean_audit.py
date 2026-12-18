#!/usr/bin/env python3
"""Report prose habits in newly added Korean scenes. Warnings do not fail CI."""
import argparse
import io
import json
import os
from pathlib import Path
import re
import subprocess
import tarfile

ROOT = Path(__file__).resolve().parents[1]
PATHS = ("content/events", "content/endings.json", "locale")
QUOTED = re.compile(r'''“[^”]*”|「[^」]*」|『[^』]*』|"[^"]*"|‘[^’]*’|'[^']*' ''', re.X)
RULES = (
    ("줄표", re.compile("—")),
    ("배움·깨달음 요약", re.compile(r"는\s*(?:걸|것을)\s*(?:배웠|깨달았)")),
    ("전부였다는 마무리", re.compile(r"그게\s*전부였다")),
)
PRONOUN = re.compile(r"(?<![가-힣])그녀(?!석)")
# Match complete pronouns and common contractions, not 내일, 나중, 내렸다,
# 나왔다 or the unit suffix in 한 달 내에.
FIRST_PERSON = re.compile(
    r"(?<![가-힣A-Za-z0-9_])(?:내(?:가|게(?:서|는|도|로)?|겐)?|"
    r"나(?:는|를|의|도|와|만|까지|조차|부터|랑|한테|에게|에게서|로서|로서는|보다|처럼|밖에)?|"
    r"나더러|나한테서|나에겐|나에게는|나한테는|나한텐|나만의|나와는|나보다도)(?![가-힣A-Za-z0-9_])"
)
# 내 also occurs as the connective of 내다, e.g. 소리 내 읽었다.
NON_PRONOUN_PREFIX = re.compile(r"(?<![가-힣])(?:소리|용기|힘|짜증|화|시간|돈|값)(?:을|를)?\s+$")
# A reviewer decides whether the last sentence draws a lesson for the reader.
LESSON = re.compile(
    r"(?:결국|정작|정말|진짜|가장|무엇보다|보다)\s*중요한\s*(?:건|것은)|"
    r"중요한\s*(?:건|것은)\s*.+(?:이다|였다|었다|아니다)|"
    r"(?:결국|진정한|진짜)\s*(?:행복|성공|사랑|가족|인생|삶|돈|관계)(?:이란|란|은|는).+|"
    r"(?:돈|성공|사랑|가족)(?:이|가)\s*전부(?:가)?\s*아니다|"
    r"(?:소중한|중요한)\s*(?:것|건).*(?:알았다|깨달았다|배웠다)|"
    r"(?:인생|삶|세상|사람|사랑|행복|성공|가족)(?:이란|란|이라는 건|라는 건|은|는)\s*"
    r".*(?:법이다|것이다|거다|거였다|이다|야 한다|달려 있다|오는 게 아니다)|"
    r"(?:누구나|우리(?:는| 모두)|사람이라면).*(?:해야|어야|아야|지 말아야)\s*한다|"
    r"(?:잊지 말아야|명심해야|기억해야)\s*한다|(?:이것|그것)이\s*.+교훈이었다"
)


def warnings(text, dialogue=False, *, choice=False):
    for name, pattern in RULES:
        for match in pattern.finditer(text):
            yield name, match.start()
    if dialogue:
        return
    narration = QUOTED.sub(lambda m: " " * len(m[0]), text)
    for match in PRONOUN.finditer(narration):
        yield "서술 속 그녀", match.start()
    if not choice:
        for match in FIRST_PERSON.finditer(narration):
            if match[0] == "내" and NON_PRONOUN_PREFIX.search(narration[:match.start()]):
                continue
            yield "서술 속 1인칭", match.start()
    # A closing quotation is the end of the scene too. Do not inspect an
    # earlier narrator sentence when the scene ends in direct speech.
    end = text.rstrip()
    if end and narration[len(end) - 1] != " ":
        last = re.search(r"[^.!?。\n]+[.!?。]*$", narration[:len(end)])
        if last and LESSON.search(last[0]):
            yield "마지막 문장이 교훈인지 확인", last.start()


def entries(obj, path=(), spoken=False):
    if isinstance(obj, dict):
        for k, v in obj.items():
            if k in ("en", "ja", "zh-CN", "zh-TW"):
                continue
            yield from entries(v, path + (k,), spoken or k in ("dialogue", "speech", "quote")
                               or (k in ("line", "text") and bool(obj.get("speaker"))))
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            yield from entries(v, path + (str(i),), spoken)
    elif isinstance(obj, str):
        yield path, obj, spoken


def scenes(name, data):
    if name.startswith("locale/"):
        for path, text, spoken in entries(data):
            if "ko" in path:
                yield (name, *path[:path.index("ko")]), [(path, text, spoken)]
    else:
        for row in data:
            # The same event can move between chapter files.
            yield ("ending" if name == PATHS[1] else "event", row["id"]), entries(row)


def findings(old, current):
    known = {key for name, data in old for key, _ in scenes(name, data)}
    for name, data in current:
        for key, fields in scenes(name, data):
            if key in known:
                continue
            for path, text, spoken in fields:
                choice = "choices" in path and path[-1] == "text"
                for rule, pos in warnings(text, spoken, choice=choice):
                    line = text.count("\n", 0, pos) + 1
                    start = max(text.rfind("\n", 0, pos) + 1, pos - 32)
                    excerpt = text[start:pos + 78].split("\n")[0].strip()
                    yield name, f"{'.'.join(key[1:])} {'.'.join(path)} {line}행 [{rule}] {excerpt}"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def base_ref():
    event = os.getenv("GITHUB_EVENT_PATH")
    if event:
        payload = json.loads(Path(event).read_text(encoding="utf-8"))
        if "pull_request" in payload:
            return git("merge-base", payload["pull_request"]["base"]["sha"], "HEAD").decode().strip()
        before = payload.get("before")
        if before and before.strip("0"):
            return before
    if git("status", "--porcelain", "--", *PATHS):
        return "HEAD"
    return "HEAD^"


def target(name):
    return name.endswith(".json") and not name.startswith(("locale/catalog_", "locale/ui_"))


def previous(ref):
    files = git("ls-tree", "-r", "--name-only", "-z", ref, "--", *PATHS).decode().split("\0")
    paths = [f for f in files if target(f)]
    if not paths:
        return
    archive = git("archive", "--format=tar", ref, "--", *paths)
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        for entry in tar:
            if entry.isfile() and target(entry.name):
                yield entry.name, json.load(tar.extractfile(entry))


def current():
    for folder in PATHS:
        path = ROOT / folder
        for f in sorted(path.rglob("*.json")) if path.is_dir() else [path]:
            name = f.relative_to(ROOT).as_posix()
            if target(name) and f.is_file():
                yield name, json.loads(f.read_text(encoding="utf-8"))


def self_test():
    for phrase in ("그녀는 문을 열었다.", "밤—낮", "그게 전부였다.",
                   "기다리는 걸 배웠다.", "믿는 걸 깨달았다.",
                   "결국 중요한 건 마음이었다.", "사람은 정직하게 살아야 한다."):
        assert len(list(warnings(phrase))) == 1, phrase
    assert [rule for rule, _ in warnings('“그녀야?” 그녀가 고개를 저었다.')] == ["서술 속 그녀"]
    assert list(warnings("돈이 전부가 아니다.\n\n"))
    for phrase in ('"그녀를 알아?"', '“그녀가\n왔다.” 민준이 웃었다.',
                   "인생은 짧은 법이다. 민준은 물을 마셨다.",
                   "결국 중요한 건 돈이었다.\n「집에 갈까?」", "내일은 병원에 가야 한다."):
        assert not list(warnings(phrase)), phrase
    for phrase in ("내가 대답했다.", "나 혼자 남았다.", "이건 나에게 온 편지였다.",
                   "‘내 생각’이라고 적어 둔 문장을 소리 내 읽었다. 누구한테 들었지 싶더니, 내 말투였다.",
                   "나는 한참 그 자리에 있었다.", "그 말은 내게 한 말이었다."):
        assert [rule for rule, _ in warnings(phrase)] == ["서술 속 1인칭"], phrase
    for phrase in ("“나는 갈게.” 다은이 말했다.", "‘내 생각’으로 적었다.",
                   "나중에 만나자던 재혁이 먼저 나왔다. 내일은 비가 내린다.",
                   "소리 내 읽었다.", "용기 내 물었다.", "이틀 내에 확인했다.", "면접 날 비가 왔다.", "화가 난 채 문을 닫았다."):
        assert not list(warnings(phrase)), phrase
    assert not list(warnings("내가 갈게.", dialogue=True))
    assert [r for r, _ in warnings("“내가 갈게.” 그게 전부였다.")] == ["전부였다는 마무리"]
    old = [("content/events/a.json", [{"id": "old", "text": "그녀"}]),
           ("locale/test.json", {"old": {"ko": "그녀"}})]
    new = [("content/events/b.json", [{"id": "old", "text": "그녀는 앉았다."},
                                      {"id": "new", "dialogue": "그녀지?",
                                       "choices": [{"result_text": "그녀가 웃었다."}]}]),
           ("locale/test.json", {"old": {"ko": "그녀가 웃었다."},
                                 "new": {"ko": "그게 전부였다.", "en": "—"}}),
           ("content/endings.json", [{"id": "ep", "description": "사람은 정직해야 한다."}])]
    hits = list(findings(old, new))
    mixed = [("locale/late_choices.json", {"pencil": {"ko": "내 말투였다.", "ja": "—"}}),
             ("content/events/c.json", [{"id": "mixed", "dialogue": "내가 갈게.",
                                         "choices": [{"text": "내가 먼저 간다", "result_text": "나는 웃었다."}]}])]
    fresh = list(findings([], mixed))
    assert len(fresh) == 2 and "choices.0.result_text" in fresh[1][1], fresh
    assert len(hits) == 3 and "choices.0.result_text" in hits[0][1], hits


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", help="비교할 Git 커밋")
    parser.add_argument("--self-test", action="store_true", help="검사 전 예문으로 규칙 확인")
    args = parser.parse_args()
    if args.self_test:
        self_test()
    ref = args.base or base_ref()
    hits = list(findings(previous(ref), current()))
    for name, message in hits:
        if os.getenv("GITHUB_ACTIONS"):
            escaped = message.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
            print(f"::warning file={name}::{escaped}")
        else:
            print(f"경고 {name} {message}")
    print(f"새 한국어 장면 검사 기준 {ref} / 경고 {len(hits)}건")


if __name__ == "__main__":
    main()
