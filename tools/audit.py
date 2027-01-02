#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
강남드림 정적 감사 (audit) — 플레이 없이 옛/새 시스템 모순을 잡는다.

검사 항목
  1) GDScript dangling 호출    : self.call("_x") / Callable(self,"_x") / 헬퍼에 넘긴 "_x"
                                 문자열이 가리키는 함수가 정의돼 있는가
  2) 폐기 키워드 스캔          : age=30, 65세, 은퇴, 가짜 랜덤 인물 이름 등 옛 설계 잔재
  3) 이벤트 JSON 무결성        : 파싱/중복 id/없는 follow_up/없는 portrait·background·cg
                                 /빈 result_text/모르는 cast 인물
  4) 플래그 교차 검증          : 코드/JSON에서 읽는 플래그가 실제로 어딘가에서 set되는가
                                 (← 문자열 플래그라 오타·이름 불일치가 조용히 죽는 버그)

ERROR가 하나라도 있으면 exit code 1.  WARNING은 통과(코드 0)하되 보고만 한다.
"""
import ast
import json, os, re, sys, glob
from pathlib import Path

from event_director_audit import MAIN_GAME, year_one_receipt_owned_ids
from event_lifecycle import audit_author_only
import story_schedule
from event_schedule import DeferredFollowUpError, deferred_follow_ups
from story_choice_fact_audit import story_fact_layout_errors

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ── 색/출력 헬퍼 ──────────────────────────────────────────────
class C:
    R = "\033[31m"; Y = "\033[33m"; G = "\033[32m"; B = "\033[36m"; Z = "\033[0m"; BOLD = "\033[1m"

errors = []
warns = []
def err(msg):  errors.append(msg)
def warn(msg): warns.append(msg)

def rel(p): return os.path.relpath(p, ROOT)

# ══════════════════════════════════════════════════════════════
# 0) ImageRegistry에서 유효한 portrait/background/cg/cast id 추출
# ══════════════════════════════════════════════════════════════
def dict_keys_from_const(text, const_name):
    """const NAME = { "key": ..., ... } 블록의 키들을 뽑는다."""
    m = re.search(r'const\s+%s\s*=\s*\{' % re.escape(const_name), text)
    if not m:
        return set()
    i = m.end()
    depth = 1
    body_start = i
    while i < len(text) and depth > 0:
        if text[i] == '{': depth += 1
        elif text[i] == '}': depth -= 1
        i += 1
    body = text[body_start:i-1]
    return set(re.findall(r'"([^"]+)"\s*:', body))

img_path = os.path.join(ROOT, "autoloads", "ImageRegistry.gd")
VALID_PORTRAITS = VALID_BACKGROUNDS = VALID_CG = set()
VALID_AMBIENCE = {"current_housing", "intentional_silence"}
CAST_IDS = set()
if os.path.exists(img_path):
    itext = open(img_path, encoding="utf-8").read()
    VALID_PORTRAITS  = dict_keys_from_const(itext, "PORTRAITS")
    VALID_BACKGROUNDS = dict_keys_from_const(itext, "BACKGROUNDS")
    VALID_CG         = dict_keys_from_const(itext, "CG")
    CAST_IDS         = dict_keys_from_const(itext, "PERSON_INFO")  # 인물 id 집합

audio_path = os.path.join(ROOT, "autoloads", "BGMPlayer.gd")
if os.path.exists(audio_path):
    atext = open(audio_path, encoding="utf-8").read()
    VALID_AMBIENCE |= dict_keys_from_const(atext, "AMBIENCE_TRACKS")

# ══════════════════════════════════════════════════════════════
# 1) GDScript dangling 동적 호출
# ══════════════════════════════════════════════════════════════
GD_DIRS = ["autoloads", "scenes", "systems", "ui_components"]
# 문자열이 "함수 이름"으로 쓰이는 정밀 패턴 (딕셔너리 키/람다 내부 오탐 방지)
DISPATCH_PATTERNS = [
    r'Callable\(\s*self\s*,\s*"(_\w+)"',   # Callable(self, "_x")
    r'\bcall\(\s*"(_\w+)"',                # self.call("_x") / .call("_x")
    r'\bconnect\(\s*"(_\w+)"',             # .connect("_x")  (구식 문자열 연결)
    r'"fn"\s*:\s*"(_\w+)"',                # {"fn": "_x"}  (액션 카드)
]
# fn 이름을 위치 인자로 받는 헬퍼 — 이 줄에선 "_x" 토큰 전부가 함수 후보
HELPER_LINE_FUNCS = ("_cat_modal_button(", "_add_category_card(")

# ':=' 추론이 Variant(.get())를 받는 패턴.
# Dictionary.get()/Object.get()은 Variant를 반환 → Godot 'inferred from Variant'
# 경고를 에러로 승격해 스크립트 컴파일이 통째로 실패한다(게임 안 켜짐).
# 헤드리스 --check-only는 autoload-not-found에서 조기 중단해 이걸 못 잡으므로 grep으로 방어.
INFER_RHS_RE  = re.compile(r':=\s*(.+)$')
CAST_WRAP_RE  = re.compile(r'^\s*(str|int|float|bool|String|StringName)\s*\(')
# 배열 리터럴을 바로 인덱싱 → Variant ( var x := [...][i] )
INFER_LIT_IDX = re.compile(r':=\s*\[.*\]\s*\[')

# Only a direct call with a declared, concrete return type is safe here.
# In f(d.get(...)).get(...) the outer result is still a Variant.
TYPED_RETURN = re.compile(
    r"^(?:static[ \t]+)?func[ \t]+(\w+)\([^\n]*\)[ \t]*->[ \t]*(\w+)[ \t]*:", re.M
)


def typed_local_call(rhs, typed_returns):
    # This conservative subset of GDScript also parses as a Python
    # expression. When syntax differs, keep the original warning.
    try:
        expr = ast.parse(rhs.strip(), mode="eval").body
    except (ValueError, SyntaxError, RecursionError):
        return False
    return (isinstance(expr, ast.Call) and isinstance(expr.func, ast.Name)
            and expr.func.id in typed_returns)


def check_gdscript():
    gd_files = []
    for d in GD_DIRS:
        gd_files += glob.glob(os.path.join(ROOT, d, "**", "*.gd"), recursive=True)
    # 전체 정의된 함수 (전역 풀 — 상속/타파일 정의 오탐 방지)
    global_defs = set()
    per_file_text = {}
    for f in gd_files:
        t = open(f, encoding="utf-8").read()
        per_file_text[f] = t
        global_defs |= set(re.findall(r'^func\s+(_?\w+)', t, re.M))

    def report(f, ln_no, ref, file_defs):
        if ref in file_defs or ref in global_defs:
            return
        err('%s:%d  문자열로 호출되지만 정의 없는 함수 → "%s"  (눌러도 무반응 버그)'
            % (rel(f), ln_no, ref))

    for f, t in per_file_text.items():
        typed_returns = {name for name, result in TYPED_RETURN.findall(t)
                         if result not in {"Variant", "void"}}
        file_defs = set(re.findall(r'^func\s+(_?\w+)', t, re.M))
        for ln_no, line in enumerate(t.splitlines(), 1):
            for pat in DISPATCH_PATTERNS:
                for ref in re.findall(pat, line):
                    report(f, ln_no, ref, file_defs)
            if any(h in line for h in HELPER_LINE_FUNCS):
                for ref in re.findall(r'"(_\w+)"', line):
                    report(f, ln_no, ref, file_defs)
            # := 가 Variant(.get())를 추론 받는 컴파일-실패 패턴
            mi = INFER_RHS_RE.search(line)
            if mi:
                rhs = mi.group(1)
                bad = (".get(" in rhs and not CAST_WRAP_RE.match(rhs)
                       and not typed_local_call(rhs, typed_returns)) \
                      or INFER_LIT_IDX.search(line) is not None
                if bad:
                    err('%s:%d  := 가 Variant(.get()/배열인덱싱)를 추론 → "경고=에러"로 컴파일 실패(게임 안 켜짐). 명시적 타입 지정(: String 등).  %s'
                        % (rel(f), ln_no, line.strip()[:60]))

# ══════════════════════════════════════════════════════════════
# 2) 폐기 키워드 스캔
# ══════════════════════════════════════════════════════════════
# (정규식, 설명)
DEPRECATED = [
    (r'\bage\s*=\s*30\b',          "시작 나이 30 (→ 33이어야 함)"),
    (r'\bage\s*=\s*20\b',          "시작 나이 20 (옛 설계)"),
    (r'65세',                      "옛 마감 65세 (→ 38세)"),
    (r'은퇴\s*조건',                "은퇴 시스템 (드라마 피벗으로 폐기)"),
    (r'(이수민|박지훈|김나연|이준호|최서연)',
                                   "가짜 랜덤 인물 이름 (named cast로 대체됨)"),
]
# 코드(.gd/.json)는 항상 검사. .md는 "살아있는 진실 문서"만 검사한다.
# (WORK_LOG/RELEASE_NOTES/BALANCE/ROADMAP/GAME_DESIGN 등은 과거 기록·구버전이라 제외)
LIVING_DOCS = {"CLAUDE.md", "STORY_BIBLE.md"}
SCAN_SKIP_DIRS = (".git", ".godot", "assets", "tools")

def _scan_target(path):
    fn = os.path.basename(path)
    if fn.endswith(".gd") or fn.endswith(".json"):
        return True
    if fn.endswith(".md"):
        return fn in LIVING_DOCS
    return False

def check_deprecated():
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in SCAN_SKIP_DIRS]
        for fn in filenames:
            p = os.path.join(dirpath, fn)
            if not _scan_target(p):
                continue
            try:
                lines = open(p, encoding="utf-8").read().splitlines()
            except Exception:
                continue
            for pat, desc in DEPRECATED:
                for ln_no, line in enumerate(lines, 1):
                    if "audit-ignore" in line:   # 라인 단위 예외 (문서에서 패턴 자체를 설명할 때)
                        continue
                    if re.search(pat, line):
                        warn('%s:%d  폐기 키워드 [%s] → %s'
                             % (rel(p), ln_no, desc, line.strip()[:70]))

# ══════════════════════════════════════════════════════════════
# 3) 이벤트 JSON 무결성
# ══════════════════════════════════════════════════════════════
def load_events(path):
    d = json.load(open(path, encoding="utf-8"))
    if isinstance(d, list):
        return d
    if isinstance(d, dict):
        if "events" in d and isinstance(d["events"], list):
            return d["events"]
        # id→event 형태
        vals = list(d.values())
        if vals and all(isinstance(v, dict) for v in vals):
            return vals
    return []

def check_events():
    # 모든 json 파싱 검증
    all_json = glob.glob(os.path.join(ROOT, "content", "**", "*.json"), recursive=True)
    for p in all_json:
        try:
            json.load(open(p, encoding="utf-8"))
        except Exception as e:
            err("%s  JSON 파싱 실패: %s" % (rel(p), e))

    event_files = glob.glob(os.path.join(ROOT, "content", "events", "*.json"))
    all_events = {}      # id -> (file)
    events_by_file = {}
    for p in event_files:
        try:
            evs = load_events(p)
        except Exception:
            continue
        events_by_file[p] = evs
        for e in evs:
            eid = e.get("id")
            if not eid:
                err("%s  id 없는 이벤트: %s" % (rel(p), str(e.get("title", "?"))[:30]))
                continue
            if eid in all_events:
                err('중복 이벤트 id "%s"  (%s + %s)' % (eid, rel(all_events[eid]), rel(p)))
            else:
                all_events[eid] = p
    known_ids = set(all_events.keys())

    # 허용 카테고리 화이트리스트
    VALID_CATEGORIES = {
        "finance", "family", "jobs", "social", "gambling", "health",
        "investment", "relationship", "disasters", "politics", "comedy",
        "military", "story", "romance", "housing", "daily_life",
        "self_development", "career", "reflection",
    }

    for p, evs in events_by_file.items():
        for e in evs:
            eid = e.get("id", "?")
            # 카테고리 화이트리스트 검증
            cat = str(e.get("category", ""))
            if cat and cat not in VALID_CATEGORIES:
                warn('%s  [%s] 미등록 category → "%s"' % (rel(p), eid, cat))
            # 이미지 참조 검증 (없으면 placeholder로 폴백되지만 오타 가능성)
            if "portrait_cut" in e:
                cut = e["portrait_cut"]
                paragraphs = str(e.get("description", "")).split("\n\n")
                if (not isinstance(cut, dict)
                        or type(cut.get("source_paragraph")) is not int
                        or not 0 <= cut["source_paragraph"] < len(paragraphs)
                        or cut.get("portrait") not in VALID_PORTRAITS):
                    err('%s [%s] portrait_cut requires a source paragraph and registered portrait' % (rel(p), eid))
            port = e.get("portrait")
            if port and VALID_PORTRAITS and port not in VALID_PORTRAITS:
                warn('%s  [%s] 모르는 portrait id → "%s"' % (rel(p), eid, port))
            portrait_variants = e.get("portrait_if_known")
            if portrait_variants is not None:
                if not isinstance(portrait_variants, dict) or not portrait_variants:
                    err('%s  [%s] portrait_if_known은 비어 있지 않은 {flag: portrait_id} 객체여야 함'
                        % (rel(p), eid))
                else:
                    for flag_id, portrait_id in portrait_variants.items():
                        if not isinstance(flag_id, str) or not flag_id.strip():
                            err('%s  [%s] portrait_if_known 플래그 키가 비어 있음' % (rel(p), eid))
                        if not isinstance(portrait_id, str) or not portrait_id.strip():
                            err('%s  [%s] portrait_if_known[%s] 초상 ID가 비어 있음'
                                % (rel(p), eid, flag_id))
                        elif VALID_PORTRAITS and portrait_id not in VALID_PORTRAITS:
                            err('%s  [%s] portrait_if_known[%s] 모르는 portrait id → "%s"'
                                % (rel(p), eid, flag_id, portrait_id))
            bg = e.get("background")
            if bg and VALID_BACKGROUNDS and bg not in VALID_BACKGROUNDS:
                warn('%s  [%s] 모르는 background id → "%s"' % (rel(p), eid, bg))
            for paragraph_index, paragraph_bg in enumerate(e.get("paragraph_backgrounds", [])):
                if VALID_BACKGROUNDS and paragraph_bg not in VALID_BACKGROUNDS:
                    err('%s  [%s] paragraph_backgrounds[%d] 모르는 background id → "%s"'
                        % (rel(p), eid, paragraph_index, paragraph_bg))
            cg = e.get("cg")
            if cg and VALID_CG and cg not in VALID_CG:
                warn('%s  [%s] 모르는 cg id → "%s"' % (rel(p), eid, cg))
            cg_variants = e.get("cg_if_known")
            if cg_variants is not None:
                if not isinstance(cg_variants, dict) or not cg_variants:
                    err('%s  [%s] cg_if_known은 비어 있지 않은 {flag: cg_id} 객체여야 함'
                        % (rel(p), eid))
                else:
                    for flag_id, variant_cg_id in cg_variants.items():
                        if not isinstance(flag_id, str) or not flag_id.strip():
                            err('%s  [%s] cg_if_known 플래그 키가 비어 있음' % (rel(p), eid))
                        if not isinstance(variant_cg_id, str) or not variant_cg_id.strip():
                            err('%s  [%s] cg_if_known[%s] CG ID가 비어 있음'
                                % (rel(p), eid, flag_id))
                        elif VALID_CG and variant_cg_id not in VALID_CG:
                            err('%s  [%s] cg_if_known[%s] 모르는 cg id → "%s"'
                                % (rel(p), eid, flag_id, variant_cg_id))
            result_cg = e.get("result_cg")
            result_bg = e.get("result_background")
            result_reveal = e.get("result_cg_reveal_paragraph")
            if result_cg and VALID_CG and result_cg not in VALID_CG:
                err('%s  [%s] 모르는 공통 result_cg id → "%s"' % (rel(p), eid, result_cg))
            if result_bg and VALID_BACKGROUNDS and result_bg not in VALID_BACKGROUNDS:
                err('%s  [%s] 모르는 공통 result_background id → "%s"'
                    % (rel(p), eid, result_bg))
            if result_cg and result_bg:
                err('%s  [%s] 공통 result_cg와 result_background를 동시에 지정할 수 없음'
                    % (rel(p), eid))
            if result_reveal is not None:
                if not result_cg:
                    err('%s  [%s] result_cg_reveal_paragraph에는 공통 result_cg가 필요함'
                        % (rel(p), eid))
                if not isinstance(result_reveal, int) or isinstance(result_reveal, bool) \
                        or result_reveal < 1:
                    err('%s  [%s] result_cg_reveal_paragraph는 1 이상의 정수여야 함'
                        % (rel(p), eid))
            # choices
            for ci, ch in enumerate(e.get("choices", [])):
                if "result_exit_at" in ch or "result_exit_background" in ch:
                    if not eid.startswith("ep4_") or not ch.get("result_cg") or type(ch.get("result_exit_at")) is not int or not (
                            0 < ch["result_exit_at"] < len(ch["result_text"].split("\n\n"))) or ch.get("result_exit_background") not in VALID_BACKGROUNDS:
                        err(f"{eid} [{ci}] invalid illustrated return to the store")
                if "result_paragraph_backgrounds" in ch:
                    pages = ch["result_paragraph_backgrounds"]
                    text = ch.get("result_text", "")
                    if not isinstance(pages, list) or len(pages) != len(text.split("\n\n")) or not all(
                            isinstance(bg, str) and bg in VALID_BACKGROUNDS for bg in pages):
                        err('%s  [%s] 선택지%d 결과 문단별 장소 수 또는 배경 id 오류' % (rel(p), eid, ci))
                result_cg = ch.get("result_cg")
                result_bg = ch.get("result_background")
                result_ambience = ch.get("result_ambience")
                result_portrait = ch.get("result_portrait")
                result_reveal = ch.get("result_cg_reveal_paragraph")
                if result_cg and VALID_CG and result_cg not in VALID_CG:
                    err('%s  [%s] 선택지%d 모르는 result_cg id → "%s"'
                        % (rel(p), eid, ci, result_cg))
                if result_bg and VALID_BACKGROUNDS and result_bg not in VALID_BACKGROUNDS:
                    err('%s  [%s] 선택지%d 모르는 result_background id → "%s"'
                        % (rel(p), eid, ci, result_bg))
                if result_cg and result_bg:
                    err('%s  [%s] 선택지%d result_cg와 result_background를 동시에 지정할 수 없음'
                        % (rel(p), eid, ci))
                if result_ambience is not None:
                    if not isinstance(result_ambience, str) or result_ambience not in VALID_AMBIENCE:
                        err('%s  [%s] 선택지%d 모르는 result_ambience id → "%s"'
                            % (rel(p), eid, ci, result_ambience))
                    if not result_bg:
                        err('%s  [%s] 선택지%d result_ambience에는 result_background가 필요함'
                            % (rel(p), eid, ci))
                if "result_portrait" in ch:
                    if not isinstance(result_portrait, str) or not result_portrait.strip():
                        err('%s  [%s] 선택지%d result_portrait는 비어 있지 않은 portrait id여야 함'
                            % (rel(p), eid, ci))
                    elif VALID_PORTRAITS and result_portrait not in VALID_PORTRAITS:
                        err('%s  [%s] 선택지%d 모르는 result_portrait id → "%s"'
                            % (rel(p), eid, ci, result_portrait))
                if result_reveal is not None:
                    if not result_cg:
                        err('%s  [%s] 선택지%d result_cg_reveal_paragraph에는 result_cg가 필요함'
                            % (rel(p), eid, ci))
                    if not isinstance(result_reveal, int) or isinstance(result_reveal, bool) \
                            or result_reveal < 1:
                        err('%s  [%s] 선택지%d result_cg_reveal_paragraph는 1 이상의 정수여야 함'
                            % (rel(p), eid, ci))
                fu = ch.get("follow_up_event", "")
                if fu and fu not in known_ids:
                    err('%s  [%s] 선택지%d follow_up_event "%s" 가 존재하지 않음 (스토리 체인 끊김)'
                        % (rel(p), eid, ci, fu))
                try:
                    delayed_links = deferred_follow_ups(ch)
                except DeferredFollowUpError as exc:
                    err('%s  [%s] 선택지%d deferred_follow_up 형식 오류: %s'
                        % (rel(p), eid, ci, exc))
                    delayed_links = []
                for dfu, _delay in delayed_links:
                    if dfu not in known_ids:
                        err('%s  [%s] 선택지%d deferred_follow_up "%s" 가 존재하지 않음 '
                            '(그림자 체인 끊김)' % (rel(p), eid, ci, dfu))
                # follow_up이 있는 '이어지는 선택지'는 result_text 없이 바로 다음 노드로
                # 내려가는 게 정상(연속 분기). 그 경우는 빈 result_text를 경고하지 않는다.
                if "result_text" in ch and not str(ch["result_text"]).strip() and not fu:
                    warn('%s  [%s] 선택지%d result_text 가 비어 있음' % (rel(p), eid, ci))
                ce = ch.get("cast_effects", {})
                if isinstance(ce, dict):
                    for pid in ce.keys():
                        if CAST_IDS and pid not in CAST_IDS:
                            warn('%s  [%s] 선택지%d 모르는 cast 인물 → "%s"' % (rel(p), eid, ci, pid))

def check_romance_visual_manifest():
    path = os.path.join(ROOT, "assets", "romance_visual_manifest.json")
    if not os.path.exists(path):
        err("assets/romance_visual_manifest.json  로맨스 비주얼 계약 누락")
        return
    try:
        root = json.load(open(path, encoding="utf-8"))
    except Exception as e:
        err("%s  JSON 파싱 실패: %s" % (rel(path), e))
        return
    t0_rows = root.get("t0", []) if isinstance(root, dict) else []
    t1_rows = root.get("t1", []) if isinstance(root, dict) else []
    t2_rows = root.get("t2", []) if isinstance(root, dict) else []
    if not isinstance(t0_rows, list) or len(t0_rows) != 10:
        err("%s  T0 계약은 정확히 10개여야 함" % rel(path))
        return
    if not isinstance(t1_rows, list):
        err("%s  T1 계약은 배열이어야 함" % rel(path))
        return
    if not isinstance(t2_rows, list) or len(t2_rows) != 2:
        err("%s  T2 이별 계약은 정확히 2개여야 함" % rel(path))
        return
    rows = t0_rows + t1_rows + t2_rows

    events = {}
    for event_path in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            for event in load_events(event_path):
                events[str(event.get("id", ""))] = event
        except Exception:
            continue

    player_spec = root.get("player_outfit", {})
    player_portrait = str(player_spec.get("portrait", "")) if isinstance(player_spec, dict) else ""
    if player_portrait not in VALID_PORTRAITS:
        err('%s  모르는 Minjun portrait id → "%s"' % (rel(path), player_portrait))

    owners = set()
    valid_visibility = {"pov", "cropped_left", "visible_left", "visible_right"}
    for row in rows:
        if not isinstance(row, dict):
            err("%s  로맨스 비주얼 계약 행이 dictionary가 아님" % rel(path))
            continue
        event_id = str(row.get("event_id", ""))
        if not event_id or event_id in owners:
            err('%s  비어 있거나 중복된 event_id → "%s"' % (rel(path), event_id))
            continue
        owners.add(event_id)
        event = events.get(event_id)
        if not event:
            err('%s  없는 이벤트 계약 → "%s"' % (rel(path), event_id))
            continue
        cg_id = str(row.get("cg", ""))
        portrait_id = str(row.get("heroine_portrait", ""))
        choice_index = row.get("choice_index")
        placement = str(row.get("cg_placement", "choice_result" if choice_index is not None else "event"))
        actual_cg = str(event.get("cg", ""))
        if placement == "event_result":
            actual_cg = str(event.get("result_cg", ""))
        elif placement == "choice_result":
            choices = event.get("choices", [])
            if not isinstance(choice_index, int) or isinstance(choice_index, bool) \
                    or choice_index < 0 or choice_index >= len(choices):
                err('%s  [%s] choice_index 범위 오류' % (rel(path), event_id))
                actual_cg = ""
            else:
                actual_cg = str(choices[choice_index].get("result_cg", ""))
        elif placement != "event":
            err('%s  [%s] cg_placement 값 오류 → "%s"' % (rel(path), event_id, placement))
            actual_cg = ""
        if actual_cg != cg_id:
            err('%s  [%s] CG가 romance manifest와 다름' % (rel(path), event_id))
        if str(event.get("portrait", "")) != portrait_id:
            err('%s  [%s] 초상화 의상이 romance manifest와 다름' % (rel(path), event_id))
        if cg_id not in VALID_CG:
            err('%s  [%s] 모르는 CG id → "%s"' % (rel(path), event_id, cg_id))
        portrait_visibility = str(row.get("portrait_visibility", "visible"))
        if not portrait_id and portrait_visibility != "hidden_before_reveal":
            err('%s  [%s] 빈 heroine_portrait에는 hidden_before_reveal 계약이 필요함'
                % (rel(path), event_id))
        elif portrait_id and portrait_id not in VALID_PORTRAITS:
            err('%s  [%s] 모르는 portrait id → "%s"' % (rel(path), event_id, portrait_id))
        if not str(row.get("heroine_outfit", "")).strip():
            err('%s  [%s] heroine_outfit 계약 누락' % (rel(path), event_id))
        if not str(row.get("eye_line", "")).strip():
            err('%s  [%s] eye_line 계약 누락' % (rel(path), event_id))
        if str(row.get("player_visibility", "")) not in valid_visibility:
            err('%s  [%s] player_visibility 값 오류' % (rel(path), event_id))
        season_months = row.get("season_months")
        if season_months is not None:
            if not isinstance(season_months, list) or not season_months \
                    or any(not isinstance(month, int) or isinstance(month, bool)
                           or month < 1 or month > 12 for month in season_months):
                err('%s  [%s] season_months 계약 오류' % (rel(path), event_id))

# ══════════════════════════════════════════════════════════════
# 4) 플래그 교차 검증 — 읽기만 하고 아무도 set 안 하는 플래그를 잡는다
# ══════════════════════════════════════════════════════════════
# 게임 플래그 SET 위치:
#   JSON: choices[].flags[], effects.flag, opportunity.win_flag/lose_flag
#   GD  : flags["x"] = ... 또는 원자 트랜잭션의 flag_updates["x"] = ...
# 게임 플래그 READ 위치:
#   GD  : f.get("x") / flags.get("x") / f.has("x") / flags.has("x")
#   JSON: conditions.flag / conditions.no_flag
# cast 플래그(인물별 네임스페이스):
#   SET : cast_effects.<pid>.flags[]
#   READ: cast_has_flag("pid","flag"), conditions.cast_flag {person,flag}
FLAG_SET_GD   = re.compile(
    r'\b(?:flags|flag_updates)\["([A-Za-z0-9_]+)"\]\s*=\s*[^=]')
FLAG_KEY_CONSTANT = re.compile(r'^const\s+(\w+)\s*(?::=|=)\s*"([A-Za-z0-9_]+)"', re.M)
FLAG_SET_CONSTANT_GD = re.compile(r'\b(?:flags|flag_updates)\[(\w+)\]\s*=(?!=)')
# A generated choice can grant a flag when it is committed. Match only
# a standalone append to the choice itself, never a cast member's flags.
CHOICE_FLAG_APPEND_GD = re.compile(
    r'^\s*(?:choice|option)\.flags\.append\(\s*([A-Z][A-Z0-9_]*)\s*\)\s*(?:#.*)?$'
)
FLAG_READ_GD  = [
    re.compile(r'\bf\.get\("([A-Za-z0-9_]+)"'),
    re.compile(r'\bflags\.get\("([A-Za-z0-9_]+)"'),
    re.compile(r'\bf\.has\("([A-Za-z0-9_]+)"'),
    re.compile(r'\bflags\.has\("([A-Za-z0-9_]+)"'),
    re.compile(r'\bflags\["([A-Za-z0-9_]+)"\]\s*=='),
]
CAST_READ_GD  = re.compile(r'cast_has_flag\(\s*"([a-z0-9_]+)"\s*,\s*"([A-Za-z0-9_]+)"')
# Localized event builders also write cast_effects on a duplicated choice.
# Only accept actual single-line assignments or appends with literal flags.
CAST_WRITE_GD = re.compile(
    r'^\s*\w+\.cast_effects\.([a-z0-9_]+)\.flags'
    r'(?:\s*=\s*\[\s*((?:"[a-zA-Z0-9_]+"\s*,\s*)*"[a-zA-Z0-9_]+"\s*,?)\s*\]'
    r'|\.append\(\s*("[a-zA-Z0-9_]+")\s*\))\s*(?:#.*)?$'
)


# Old saves can legitimately carry these receipts even after the current
# authored producer has been retired. Keep each exception pinned to its exact
# surviving reader: an added reader, typo, or unrelated producerless flag must
# still fail the general cross-check.
LEGACY_SAVE_ONLY_FLAG_READERS = {
    "startup_collab_joined": frozenset({
        "content/events/callback_events_51.json "
        "[callback_startup_collab_echo]",
    }),
}

def _legacy_save_only_flag_reader_allowed(name, locations):
    expected = LEGACY_SAVE_ONLY_FLAG_READERS.get(name)
    return expected is not None and frozenset(locations) == expected

def _known_condition_flags(raw_key):
    """Known-variant keys may require several flags with `a&b` syntax."""
    if not isinstance(raw_key, str):
        return []
    return [part.strip() for part in raw_key.split("&") if part.strip()]

def _walk_event_flags(ev, game_sets, game_reads_json, cast_sets, cast_reads_json, where):
    cond = ev.get("conditions", {})
    if isinstance(cond, dict):
        for key in ("flag", "no_flag"):
            v = cond.get(key)
            if isinstance(v, str) and v:
                game_reads_json.setdefault(v, []).append(where)
            elif isinstance(v, list):  # no_flag 배열 지원
                for fl in v:
                    if isinstance(fl, str) and fl:
                        game_reads_json.setdefault(fl, []).append(where)
        cf = cond.get("cast_flag")
        if isinstance(cf, dict):
            p, fl = str(cf.get("person", "")), str(cf.get("flag", ""))
            if p and fl:
                cast_reads_json.setdefault((p, fl), []).append(where)
    # description_if_known 키 = 렌더링 엔진이 flags.get()으로 읽는 플래그
    dik = ev.get("description_if_known", {})
    if isinstance(dik, dict):
        for condition_key in dik.keys():
            # Computed from settled wagers when the scene is read, then saved in its gallery snapshot.
            if ev.get("id") in ("gamble_y5_stop_ahead", "gamble_y5_empty_hands") and condition_key == "gamble_race_only":
                continue
            # StoryMode derives these two shuttle introductions from the previous choice receipt.
            if ev.get("id") == "habit_casino_trip" and condition_key in ("shuttle_last_entered", "shuttle_last_waited"):
                continue
            # These two readers use the last settled brokerage receipt. A fresh
            # or legacy save has no selector until it contains verified orders.
            if ev.get("id") in ("habit_portfolio_check", "habit_portfolio_regular") and condition_key in (
                "last_board_gain", "last_board_loss", "last_board_concentrated"
            ):
                continue
            for fl in _known_condition_flags(condition_key):
                game_reads_json.setdefault(fl, []).append(where)
    # DaeunStore.resolve selects a slot only when that marker actually occurs.
    if str(ev.get("id", "")).startswith("ep4_") and isinstance(ev.get("store_lines"), dict):
        paragraphs = [ev.get("description", ""), *(c.get("result_text", "") for c in ev.get("choices", []))]
        for key in ev["store_lines"]:
            marker, _, flag = key.partition(":")
            if flag and flag != "default" and any(f"[[{marker}]]" in text for text in paragraphs):
                game_reads_json.setdefault(flag, []).append(where)
    memory_dik = ev.get("description_memory_if_known", {})
    if isinstance(memory_dik, dict):
        for condition_key in memory_dik.keys():
            for fl in _known_condition_flags(condition_key):
                if fl in ("gambling_partner:daeun", "gambling_partner:jiyeon"):
                    continue  # Live cast stage and separation facts, frozen for replays.
                if fl.startswith((
                    "relationship_memory:",
                    "future_story_source:",
                    "obligation_receipt:",
                    # Typed receipt reader. It is resolved by StoryMode from
                    # the finalized activity-task receipt, not a GameState
                    # boolean flag. demo_core_loop_v2_audit validates the
                    # bundle/outcome vocabulary and every reader separately.
                    "activity_task_outcome:",
                )):
                    continue
                game_reads_json.setdefault(fl, []).append(where)
    pik = ev.get("portrait_if_known", {})
    if isinstance(pik, dict):
        for condition_key in pik.keys():
            for fl in _known_condition_flags(condition_key):
                game_reads_json.setdefault(fl, []).append(where)
    cik = ev.get("cg_if_known", {})
    if isinstance(cik, dict):
        for condition_key in cik.keys():
            for fl in _known_condition_flags(condition_key):
                game_reads_json.setdefault(fl, []).append(where)
    # 생각정리(thoughts.json) on_complete.flags = 완료 시 set되는 플래그
    oc = ev.get("on_complete", {})
    if isinstance(oc, dict):
        for fl in oc.get("flags", []):
            if isinstance(fl, str) and fl:
                game_sets.add(str(fl))
    for ch in ev.get("choices", []):
        for fl in ch.get("flags", []):
            game_sets.add(str(fl))
        eff = ch.get("effects", {})
        if isinstance(eff, dict) and isinstance(eff.get("flag"), str):
            game_sets.add(eff["flag"])
        opp = ch.get("opportunity", {})
        if isinstance(opp, dict):
            for key in ("win_flag", "lose_flag"):
                if isinstance(opp.get(key), str) and opp[key]:
                    game_sets.add(opp[key])
        ce = ch.get("cast_effects", {})
        if isinstance(ce, dict):
            for pid, pe in ce.items():
                if isinstance(pe, dict):
                    for fl in pe.get("flags", []):
                        cast_sets.add((str(pid), str(fl)))

def check_flags():
    game_sets = set()           # set되는 게임 플래그 전체
    cast_sets = set()           # set되는 (인물, 플래그) 전체
    game_reads_gd   = {}        # flag -> [위치]
    game_reads_json = {}
    cast_reads_gd   = {}
    cast_reads_json = {}

    # Events, endings and thoughts use the condition/choice flag schema.
    # Hands-on beats select event choices by index and declare flags in params.
    content_dir = os.path.join(ROOT, "content")
    flag_files = glob.glob(os.path.join(content_dir, "events*", "*.json"))
    flag_files.extend(glob.glob(os.path.join(content_dir, "endings*.json")))
    flag_files.append(os.path.join(content_dir, "meta", "thoughts.json"))
    # The countdown receipt selects these ending paragraphs by index.
    with open(os.path.join(ROOT, "systems", "CareerContract.gd"), encoding="utf-8") as f:
        career_keys = json.loads(re.search(r"^const ENDING_KEYS := (\[.*?\])$", f.read(), re.M)[1])
    for p in flag_files:
        try:
            evs = load_events(p)
        except Exception:
            continue
        for ev in evs:
            if not isinstance(ev, dict):
                continue
            where = "%s [%s]" % (rel(p), ev.get("id", "?"))
            if os.path.dirname(p) == content_dir and ev.get("id") in ("stable_success", "ordinary_life"):
                variants = ev.get("description_if_known", {})
                ev = {**ev, "description_if_known": {k: v for k, v in variants.items() if k not in career_keys}}
            _walk_event_flags(ev, game_sets, game_reads_json,
                              cast_sets, cast_reads_json, where)

    for flag, location in story_schedule.flag_reads():
        game_reads_json.setdefault(flag, []).append(location)

    beat_path = os.path.join(content_dir, "meta", "hands_on_beats.json")
    for beat in load_events(beat_path):
        params = beat["params"]
        if params.get("write_flag"):
            game_sets.add(params["write_flag"])
        if params.get("read_flag"):
            where = "%s [%s]" % (rel(beat_path), beat["id"])
            game_reads_json.setdefault(params["read_flag"], []).append(where)

    # ── GDScript 수집 ──
    for d in GD_DIRS:
        for f in glob.glob(os.path.join(ROOT, d, "**", "*.gd"), recursive=True):
            source = Path(f).read_text(encoding="utf-8")
            flag_constants = dict(FLAG_KEY_CONSTANT.findall(source))
            for ln_no, line in enumerate(source.splitlines(), 1):
                if "audit-ignore" in line:
                    continue
                for m in FLAG_SET_GD.finditer(line):
                    game_sets.add(m.group(1))
                for key in FLAG_SET_CONSTANT_GD.findall(line):
                    if key in flag_constants:
                        game_sets.add(flag_constants[key])
                grant = CHOICE_FLAG_APPEND_GD.fullmatch(line)
                if grant and grant[1] in flag_constants:
                    game_sets.add(flag_constants[grant[1]])
                for pat in FLAG_READ_GD:
                    for name in pat.findall(line):
                        game_reads_gd.setdefault(name, []).append("%s:%d" % (rel(f), ln_no))
                write = CAST_WRITE_GD.fullmatch(line)
                if write:
                    for flag in re.findall(r'"([a-zA-Z0-9_]+)"', write[2] or write[3]):
                        cast_sets.add((write[1], flag))
                for m in CAST_READ_GD.finditer(line):
                    cast_reads_gd.setdefault((m.group(1), m.group(2)), []).append(
                        "%s:%d" % (rel(f), ln_no))

    # ── 대조: 읽기만 하고 set 없는 플래그 → ERROR ──
    for name, locs in sorted(game_reads_gd.items()):
        if name not in game_sets:
            err('플래그 "%s" 를 코드가 읽지만 아무도 set 안 함 (패널/분기 조용히 죽음)  %s'
                % (name, locs[0]))
    for name, locs in sorted(game_reads_json.items()):
        if name not in game_sets \
                and not _legacy_save_only_flag_reader_allowed(name, locs):
            err('플래그 "%s" 를 이벤트 조건이 읽지만 아무도 set 안 함 (이벤트 영영 안 뜸)  %s'
                % (name, locs[0]))
    for (pid, fl), locs in sorted(cast_reads_gd.items()):
        if (pid, fl) not in cast_sets:
            err('cast 플래그 %s.%s 를 코드가 읽지만 어떤 cast_effects도 set 안 함  %s'
                % (pid, fl, locs[0]))
    for (pid, fl), locs in sorted(cast_reads_json.items()):
        if (pid, fl) not in cast_sets:
            err('cast 플래그 %s.%s 를 이벤트 조건이 읽지만 어떤 cast_effects도 set 안 함  %s'
                % (pid, fl, locs[0]))

# ══════════════════════════════════════════════════════════════
# 5) serialize 완전성 — GameState var 선언 vs serialize() 키 대조
#    (run_theme/events_seen 류: 변수는 추가했는데 저장 누락 → 로드 시 조용히 리셋)
# ══════════════════════════════════════════════════════════════
# 의도적으로 저장하지 않는 transient 변수 (씬 전환용 임시 상태)
SERIALIZE_EXEMPT = {
    "pending_story_queue", "story_return_scene", "returning_from_story", "story_replay_mode",
    "pending_tint_vignette", "pending_scar_vignette",
}

def check_serialize():
    gs_path = os.path.join(ROOT, "autoloads", "GameState.gd")
    if not os.path.exists(gs_path):
        return
    src = open(gs_path, encoding="utf-8").read()
    var_names = re.findall(r'^var\s+([a-z_][a-z0-9_]*)\b', src, re.M)
    m = re.search(r'func serialize\(\):\s*\n\treturn \{(.*?)\n\t\}', src, re.S)
    if not m:
        warn("GameState.serialize() 본문을 찾지 못해 완전성 검사 건너뜀")
        return
    ser_keys = set(re.findall(r'"([a-z_][a-z0-9_]*)"\s*:', m.group(1)))
    for v in var_names:
        if v not in ser_keys and v not in SERIALIZE_EXEMPT:
            err('GameState.%s 가 serialize()에 없음 — 저장 후 로드하면 조용히 기본값으로 리셋. '
                '저장 대상이면 serialize()에 추가, transient면 audit.py SERIALIZE_EXEMPT에 등록' % v)

# ══════════════════════════════════════════════════════════════
# 6) 이벤트 키 화이트리스트 — effects/conditions/opportunity/cast_effects의
#    미지의 키를 잡는다 ("metal": 5 같은 오타는 apply_effects가 조용히 무시함)
# ══════════════════════════════════════════════════════════════
OPPORTUNITY_KEYS = {"cost", "stake_ratio", "success_rate", "win_multiplier",
                    "loss_ratio", "luck_factor", "win_flag", "lose_flag", "skill_gain"}
CAST_EFFECT_KEYS = {"affinity", "stage", "met", "flags"}
# 이벤트 루트에서 허용되는 키 (스키마)
EVENT_ROOT_KEYS = {"store_lines", "id", "title", "description", "category", "rarity", "weight",
                   "hidden", "conditions", "tags", "cooldown", "choices",
                   "portrait", "portrait_if_known", "portrait_cut", "portrait_reveal_paragraph", "background", "bg_focus", "paragraph_backgrounds", "cg", "cg_if_known", "cg_reveal_paragraph", "speaker", "one_time", "_file",
                   "result_cg", "result_cg_reveal_paragraph", "result_background",
                   "timed", "timer_seconds",
                   "description_orthodox", "description_unorthodox",
                   "description_low_mental", "description_long_gosiwon",
                   "description_cycle", "description_if_known", "description_memory_if_known",
                   "description_if_moral", "direction", "chapter5_causal_reads",
                   "chapter5_finale_reads", "r3_filing", "r3_terms_version"}
EVENT_ROOT_KEYS.update({"year_scene_year", "timer_default_choice", "living_scene"})
MORAL_PERCEPTION_KEYS = {"deep_black", "black", "gray", "white", "deep_white"}
DIRECTION_KEYS = {"pace", "amb", "sting", "camera", "hold", "visual"}
DIRECTION_VALUES = {
    "pace": {"slow", "beat"},
    "amb": {"cut", "duck"},
    "sting": {"reveal", "loss", "cold"},
    "camera": {"slow_zoom", "drift"},
    "visual": {"black_future"},
}
LIVING_SCENE_KEYS = {"effect", "intensity", "blur_px", "memory"}
LIVING_SCENE_EFFECTS = {"none", "rain", "snow", "memory", "city_light", "fireworks"}
# apply_choice()가 실제로 처리하는 선택지 키 + 주석용 키
CHOICE_KEYS = {"text", "text_if_moral", "conditions", "body_blocked_cue", "skill_blocked_cue", "effects", "flags", "follow_up_event",
               "follow_up_requires_flags", "result_text",
               "result_cg", "result_cg_reveal_paragraph", "result_background", "result_ambience", "result_exit_at", "result_exit_background", "result_paragraph_backgrounds", "result_portrait_exit_paragraph",
               "result_portrait",
               "opportunity", "cast_effects", "relationship_effects", "cash_purpose",
               "investment_effects", "market_buy", "market_sell", "tendency", "route", "grant_job",
               "grant_job_display", "first_paycheck_ratio", "replace_current_job",
               "conditions_note", "deferred_follow_up", "deferred_delay",
               "foreshadow", "bridge_summary", "clues", "give_items", "requires_item", "requires_story_fact", "housing_keepsake", "housing_upgrade",
               "year_scene", "choice_kind", "october_cart_appointment", "v2_obligation_id",
               "v2_player_initiated_character",
               "opportunity_unavailable_fallback"}
# StoryMode reads these location overrides only on the specified result.
RESULT_LOCATION_KEYS = {
    ("arc_year_one_mark", 2): {"contact_backgrounds"},
    ("arc_sangchul_human", 3): {"shift_background"},
}
CHOICE_KINDS = {"expression", "memory", "decision"}
EXPRESSION_CHOICE_KEYS = {
    "text", "choice_kind", "follow_up_event", "result_text",
    "result_cg", "result_cg_reveal_paragraph", "result_background",
    "result_ambience", "result_portrait",
}

def _match_arm_keys(src, func_pattern):
    """함수 본문 안 match 문의 따옴표 키들을 수집 (코드가 진실 — 목록 자동 동기화)."""
    m = re.search(func_pattern, src)
    if not m:
        return set()
    body = src[m.end():]
    nxt = re.search(r'\nfunc ', body)
    if nxt:
        body = body[:nxt.start()]
    keys = set()
    for line in body.splitlines():
        s = line.strip()
        if re.match(r'^"[a-z_]', s) and s.endswith(':'):
            keys.update(re.findall(r'"([a-z_][a-z0-9_]*)"', s))
    return keys

def _check_moral_text_map(value, label):
    if not isinstance(value, dict) or not value:
        err('%s는 비어 있지 않은 object여야 함' % label)
        return
    for key, text in value.items():
        if key not in MORAL_PERCEPTION_KEYS:
            err('%s 미지원 밴드 "%s"' % (label, key))
        if not isinstance(text, str) or not text.strip():
            err('%s.%s는 빈 값이 아닌 문자열이어야 함' % (label, key))

def _check_chapter5_causal_reads(value, label):
    expected_keys = {
        "source_event_ids", "optional_source_event_ids", "texts", "mode",
    }
    if not isinstance(value, dict) or set(value) != expected_keys:
        err('%s는 exact causal-read object여야 함' % label)
        return
    source_ids = value.get("source_event_ids")
    optional_ids = value.get("optional_source_event_ids")
    text_rows = value.get("texts")
    if value.get("mode") != "prepend":
        err('%s.mode는 prepend여야 함' % label)
    if not isinstance(source_ids, list) or not source_ids \
            or any(not isinstance(item, str) or not item for item in source_ids) \
            or len(set(source_ids)) != len(source_ids):
        err('%s.source_event_ids는 중복 없는 비어 있지 않은 문자열 배열이어야 함' % label)
        return
    if not isinstance(optional_ids, list) \
            or any(not isinstance(item, str) or item not in source_ids
                   for item in optional_ids) \
            or len(set(optional_ids)) != len(optional_ids):
        err('%s.optional_source_event_ids는 source_event_ids의 중복 없는 부분집합이어야 함' % label)
    if not isinstance(text_rows, list) or len(text_rows) != len(source_ids):
        err('%s.texts는 source_event_ids와 같은 크기의 배열이어야 함' % label)
        return
    for row_index, row in enumerate(text_rows):
        if not isinstance(row, list) or not row \
                or any(not isinstance(text, str) or not text.strip() for text in row) \
                or len(set(row)) != len(row):
            err('%s.texts[%d]는 선택별 서로 다른 비어 있지 않은 문자열 배열이어야 함' \
                % (label, row_index))

CHAPTER5_FINALE_INLINE_READ_IDS = {
    "arc_final_countdown_property_not_executed",
    "arc_y5_general_father_legacy_voice_exact",
    "arc_y5_general_father_legacy_cafe_exact",
    "arc_y5_general_debt_memory_voice_exact",
    "arc_y5_general_debt_memory_cafe_exact",
    "arc_y5_general_pre_ending_summit_exact",
    "arc_y5_general_final_record_seal",
}


def _check_chapter5_finale_reads(value, label, event_id="", description=""):
    expected_keys = {"sources", "texts", "mode"}
    if not isinstance(value, dict) or set(value) != expected_keys:
        err('%s는 exact finale-read object여야 함' % label)
        return
    sources = value.get("sources")
    text_rows = value.get("texts")
    mode = value.get("mode")
    expected_mode = (
        "inline_slots"
        if event_id in CHAPTER5_FINALE_INLINE_READ_IDS else "prepend"
    )
    if mode != expected_mode:
        err('%s.mode는 %s여야 함' % (label, expected_mode))
    if not isinstance(sources, list) or not sources:
        err('%s.sources는 비어 있지 않은 배열이어야 함' % label)
        return
    for source_index, source in enumerate(sources):
        source_label = '%s.sources[%d]' % (label, source_index)
        if not isinstance(source, dict):
            err('%s는 object여야 함' % source_label)
            continue
        kind = source.get("kind")
        if kind in {"causal_event", "finale_stage"}:
            if set(source) != {"kind", "id"} \
                    or not isinstance(source.get("id"), str) \
                    or not source.get("id"):
                err('%s는 kind+id exact source여야 함' % source_label)
        elif kind == "entry_value":
            values = source.get("values")
            if set(source) != {"kind", "path", "values"} \
                    or not isinstance(source.get("path"), str) \
                    or not source.get("path") \
                    or not isinstance(values, list) or not values \
                    or any(isinstance(item, bool)
                           or not isinstance(item, (str, int)) for item in values) \
                    or len({str(item) for item in values}) != len(values):
                err('%s는 kind+path+고유 values exact source여야 함' % source_label)
        else:
            err('%s.kind가 지원되지 않음: %r' % (source_label, kind))
    if not isinstance(text_rows, list) or len(text_rows) != len(sources):
        err('%s.texts는 sources와 같은 크기의 배열이어야 함' % label)
        return
    for row_index, row in enumerate(text_rows):
        if not isinstance(row, list) or not row \
                or any(not isinstance(text, str) or not text.strip() for text in row) \
                or len(set(row)) != len(row):
            err('%s.texts[%d]는 선택별 서로 다른 비어 있지 않은 문자열 배열이어야 함' \
                % (label, row_index))
        elif any("[[c5read:" in text for text in row):
            err('%s.texts[%d]는 inline slot 토큰을 포함할 수 없음' \
                % (label, row_index))
    if mode == "inline_slots":
        if not isinstance(description, str) or not description.strip():
            err('%s inline_slots는 비어 있지 않은 description이 필요함' % label)
            return
        positions = []
        for source_index in range(len(sources)):
            token = "[[c5read:%d]]" % source_index
            if description.count(token) != 1:
                err('%s description은 %s를 정확히 한 번 포함해야 함' \
                    % (label, token))
                return
            positions.append(description.find(token))
        if positions != sorted(positions) or len(set(positions)) != len(positions):
            err('%s inline slot 토큰은 source 순서대로 나타나야 함' % label)
        scrubbed = description
        for source_index in range(len(sources)):
            scrubbed = scrubbed.replace("[[c5read:%d]]" % source_index, "")
        if "[[c5read:" in scrubbed:
            err('%s description에 미지원 inline slot 토큰이 남음' % label)
    elif isinstance(description, str) and "[[c5read:" in description:
        err('%s prepend description에 inline slot 토큰이 있으면 안 됨' % label)

def check_event_registry_coverage():
    """모든 이벤트 JSON이 런타임 DataRegistry에 실제로 연결됐는지 확인한다."""
    registry_path = os.path.join(ROOT, "autoloads", "DataRegistry.gd")
    registry_src = open(registry_path, encoding="utf-8").read()
    registered_list = re.findall(r'res://content/events/([^"\n]+\.json)', registry_src)
    registered = set(registered_list)
    disk = {
        os.path.basename(path)
        for path in glob.glob(os.path.join(ROOT, "content", "events", "*.json"))
    }
    duplicates = sorted(name for name in registered if registered_list.count(name) > 1)
    missing = sorted(disk - registered)
    dangling = sorted(registered - disk)
    if duplicates:
        err("DataRegistry EVENT_PATHS 중복 등록: %s" % ", ".join(duplicates))
    if missing:
        err("DataRegistry EVENT_PATHS 미등록 이벤트 파일: %s" % ", ".join(missing))
    if dangling:
        err("DataRegistry EVENT_PATHS가 없는 파일을 참조: %s" % ", ".join(dangling))

def check_event_keys():
    gs = open(os.path.join(ROOT, "autoloads", "GameState.gd"), encoding="utf-8").read()
    em = open(os.path.join(ROOT, "autoloads", "EventManager.gd"), encoding="utf-8").read()
    effect_keys = _match_arm_keys(gs, r'func apply_effects\([^)]*\):')
    cond_keys = _match_arm_keys(em, r'func _check_conditions\([^)]*\):')
    if not effect_keys or not cond_keys:
        warn("apply_effects/_check_conditions 파싱 실패 — 키 화이트리스트 검사 건너뜀")
        return
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        for e in evs:
            if not isinstance(e, dict):
                continue
            eid = e.get("id", "?")
            for k in e.keys():
                if k not in EVENT_ROOT_KEYS:
                    warn('%s  [%s] 모르는 이벤트 루트 키 "%s"' % (rel(p), eid, k))
            if "description_cycle" in e:
                cycle = e["description_cycle"]
                texts = [e.get("description"), *cycle] if isinstance(cycle, list) else []
                if len(texts) < 2 or any(not isinstance(t, str) or not t.strip() for t in texts) \
                        or len(set(texts)) != len(texts):
                    err(f"{rel(p)} [{eid}] description_cycle requires distinct nonempty bodies")
                elif isinstance(e.get("paragraph_backgrounds"), list):
                    # StoryMode aligns a shorter visit to the final locations.
                    for index, text in enumerate(cycle):
                        if len(text.split("\n\n")) > len(e["paragraph_backgrounds"]):
                            err(f"{rel(p)} [{eid}] description_cycle[{index}] exceeds the available locations")
            if "chapter5_causal_reads" in e:
                _check_chapter5_causal_reads(
                    e.get("chapter5_causal_reads"),
                    '%s  [%s].chapter5_causal_reads' % (rel(p), eid))
            if "r3_filing" in e and (e["r3_filing"] not in ("self", "jiyeon")
                                     or "property_contract_execution" not in e.get("tags", [])):
                err('%s [%s] r3_filing must identify a self or limited Jiyeon property settlement' % (rel(p), eid))
            if "chapter5_finale_reads" in e:
                _check_chapter5_finale_reads(
                    e.get("chapter5_finale_reads"),
                    '%s  [%s].chapter5_finale_reads' % (rel(p), eid),
                    str(eid), e.get("description", ""))
            if "year_scene_year" in e:
                year_scene_year = e.get("year_scene_year")
                if not isinstance(year_scene_year, int) or isinstance(year_scene_year, bool) \
                        or year_scene_year < 1 or year_scene_year > 5:
                    err('%s  [%s] year_scene_year는 1~5 정수여야 함' % (rel(p), eid))
                if "year_scene_curation" not in e.get("tags", []):
                    err('%s  [%s] year_scene_year 이벤트에 year_scene_curation 태그 누락' % (rel(p), eid))
            if e.get("timed", False):
                timer_seconds = e.get("timer_seconds", 0)
                if not isinstance(timer_seconds, int) or isinstance(timer_seconds, bool) or timer_seconds < 1:
                    err('%s  [%s] timed 이벤트의 timer_seconds는 1 이상 정수여야 함' % (rel(p), eid))
                timer_default = e.get("timer_default_choice", 0)
                choice_count = len(e.get("choices", []))
                if not isinstance(timer_default, int) or isinstance(timer_default, bool) \
                        or timer_default < 0 or timer_default >= choice_count:
                    err('%s  [%s] timer_default_choice %s가 선택지 범위 0..%d 밖' \
                        % (rel(p), eid, timer_default, max(0, choice_count - 1)))
            direction = e.get("direction")
            if direction is not None:
                if not isinstance(direction, dict):
                    err('%s  [%s] direction은 object여야 함' % (rel(p), eid))
                else:
                    for dk, dv in direction.items():
                        if dk not in DIRECTION_KEYS:
                            err('%s  [%s] direction 미지 필드 "%s"' % (rel(p), eid, dk))
                        elif dk == "hold":
                            if not isinstance(dv, (int, float)) or isinstance(dv, bool) or not 0.5 <= float(dv) <= 2.0:
                                err('%s  [%s] direction.hold는 0.5~2.0초 숫자여야 함' % (rel(p), eid))
                        elif dv not in DIRECTION_VALUES.get(dk, set()):
                            err('%s  [%s] direction.%s 값 "%s"를 렌더러가 처리하지 않음' % (rel(p), eid, dk, dv))
            living_scene = e.get("living_scene")
            if living_scene is not None:
                if not isinstance(living_scene, dict):
                    err('%s  [%s] living_scene은 object여야 함' % (rel(p), eid))
                else:
                    for lk, lv in living_scene.items():
                        if lk not in LIVING_SCENE_KEYS:
                            err('%s  [%s] living_scene 미지 필드 "%s"' % (rel(p), eid, lk))
                        elif lk == "effect" and lv not in LIVING_SCENE_EFFECTS:
                            err('%s  [%s] living_scene.effect 값 "%s"를 렌더러가 처리하지 않음' % (rel(p), eid, lv))
                        elif lk == "intensity" and (not isinstance(lv, (int, float)) or isinstance(lv, bool) or not 0.0 <= float(lv) <= 0.65):
                            err('%s  [%s] living_scene.intensity는 0.0~0.65 숫자여야 함' % (rel(p), eid))
                        elif lk == "blur_px" and (not isinstance(lv, (int, float)) or isinstance(lv, bool) or not 0.0 <= float(lv) <= 2.0):
                            err('%s  [%s] living_scene.blur_px는 0.0~2.0 숫자여야 함' % (rel(p), eid))
                        elif lk == "memory" and not isinstance(lv, bool):
                            err('%s  [%s] living_scene.memory는 bool이어야 함' % (rel(p), eid))
            if "description_if_moral" in e:
                _check_moral_text_map(
                    e.get("description_if_moral"),
                    '%s  [%s] description_if_moral' % (rel(p), eid))
            cg_reveal = e.get("cg_reveal_paragraph")
            if cg_reveal is not None:
                if not isinstance(cg_reveal, int) or isinstance(cg_reveal, bool) or cg_reveal < 1:
                    err('%s  [%s] cg_reveal_paragraph는 1 이상의 문단 인덱스여야 함' % (rel(p), eid))
                if not str(e.get("cg", "")):
                    err('%s  [%s] cg_reveal_paragraph에는 cg가 필요함' % (rel(p), eid))
            paragraph_backgrounds = e.get("paragraph_backgrounds")
            if paragraph_backgrounds is not None:
                if not isinstance(paragraph_backgrounds, list) or len(paragraph_backgrounds) < 2:
                    err('%s  [%s] paragraph_backgrounds는 2개 이상의 배경 ID 배열이어야 함' % (rel(p), eid))
                elif any(not isinstance(bg, str) or not bg.strip() for bg in paragraph_backgrounds):
                    err('%s  [%s] paragraph_backgrounds의 모든 항목은 빈 값이 아닌 문자열이어야 함' % (rel(p), eid))
                else:
                    paragraph_texts = [("description", e.get("description", ""))]
                    for variant_key in ["description_orthodox", "description_unorthodox",
                                        "description_low_mental", "description_long_gosiwon"]:
                        if variant_key in e:
                            paragraph_texts.append((variant_key, e.get(variant_key, "")))
                    known_map = e.get("description_if_known", {})
                    if isinstance(known_map, dict):
                        for flag_id, text in known_map.items():
                            paragraph_texts.append(("description_if_known.%s" % flag_id, text))
                    moral_map = e.get("description_if_moral", {})
                    if isinstance(moral_map, dict):
                        for moral_band, text in moral_map.items():
                            paragraph_texts.append(("description_if_moral.%s" % moral_band, text))
                    for variant_name, variant_text in paragraph_texts:
                        paragraph_count = len([part for part in str(variant_text).split("\n\n") if part.strip()])
                        if paragraph_count and len(paragraph_backgrounds) != paragraph_count:
                            err('%s  [%s] paragraph_backgrounds %d개가 %s 문단 %d개와 일치하지 않음'
                                % (rel(p), eid, len(paragraph_backgrounds), variant_name, paragraph_count))
            portrait_reveal = e.get("portrait_reveal_paragraph")
            if portrait_reveal is not None:
                if not isinstance(portrait_reveal, int) or isinstance(portrait_reveal, bool) or portrait_reveal < 1:
                    err('%s  [%s] portrait_reveal_paragraph는 1 이상의 문단 인덱스여야 함' % (rel(p), eid))
                if not str(e.get("portrait", "")):
                    err('%s  [%s] portrait_reveal_paragraph에는 portrait가 필요함' % (rel(p), eid))
                if str(e.get("cg", "")) and not (eid == "ep4_tuna" and
                        0 < e["portrait_reveal_paragraph"] < e.get("cg_reveal_paragraph", 0) < len(e["description"].split("\n\n"))):
                    err('%s  [%s] portrait_reveal_paragraph는 전체화면 cg와 함께 쓸 수 없음' % (rel(p), eid))
            cond = e.get("conditions", {})
            if isinstance(cond, dict):
                for k in cond.keys():
                    if k not in cond_keys:
                        err('%s  [%s] 조건 키 "%s" 를 EventManager가 처리하지 않음 — 조건이 조용히 무시돼 이벤트가 잘못 뜸'
                            % (rel(p), eid, k))
            event_choices = e.get("choices", [])
            for fact_error in story_fact_layout_errors(e):
                err('%s  [%s] %s' % (rel(p), eid, fact_error))
            fallback_choices = [
                ch for ch in event_choices
                if isinstance(ch, dict)
                and ch.get("opportunity_unavailable_fallback") is True
            ]
            opportunity_choices = [
                ch for ch in event_choices
                if isinstance(ch, dict)
                and isinstance(ch.get("opportunity"), dict)
                and ch.get("opportunity")
            ]
            if len(fallback_choices) > 1:
                err('%s  [%s] opportunity_unavailable_fallback 선택은 최대 1개여야 함'
                    % (rel(p), eid))
            if fallback_choices and not opportunity_choices:
                err('%s  [%s] opportunity fallback에 기회 선택 형제가 없음'
                    % (rel(p), eid))
            for ci, ch in enumerate(event_choices):
                if not isinstance(ch, dict):
                    continue
                for k in ch.keys():
                    if k not in CHOICE_KEYS and k not in RESULT_LOCATION_KEYS.get((eid, ci), ()):
                        warn('%s  [%s] 선택지%d 모르는 키 "%s"' % (rel(p), eid, ci, k))
                if "cash_purpose" in ch:
                    charge = ch.get("effects", {}).get("money") if isinstance(ch.get("effects"), dict) else None
                    if ch["cash_purpose"] != "family_medical" or type(charge) not in (int, float) or charge >= 0:
                        err('%s  [%s] 선택지%d 가족·의료 영수증에 실제 음수 금액이 필요함' % (rel(p), eid, ci))
                if "conditions" in ch or "body_blocked_cue" in ch or "skill_blocked_cue" in ch:
                    skill_gate = "skill_blocked_cue" in ch
                    allowed = ({"min_intelligence", "min_social_skill", "min_reputation", "min_investment_skill"}
                               if skill_gate else {"min_health", "min_mental"})
                    cue = ch.get("skill_blocked_cue" if skill_gate else "body_blocked_cue")
                    conditions = ch.get("conditions")
                    bounds = dict(conditions) if isinstance(conditions, dict) else {}
                    cash = bounds.pop("min_money", None)
                    buy = ch.get("market_buy", {})
                    debit = ch.get("effects", {}).get("money") if isinstance(ch.get("effects"), dict) else None
                    has_alternative = any(isinstance(other, dict) and not other.get("conditions")
                                          for other in event_choices)
                    cash_transfer = (conditions == {"min_money": cash} and type(cash) is int and cash > 0
                                     and type(debit) is int and debit == -cash and not buy
                                     and "skill_blocked_cue" not in ch and "body_blocked_cue" not in ch)
                    # A non-paying answer can replace a transfer below its exact
                    # threshold. The unconditional alternative must still exist.
                    ceiling = bounds.get("max_money")
                    shortfall = (conditions == {"max_money": ceiling} and type(ceiling) is int
                                 and ceiling >= 0 and debit is None and not buy
                                 and "skill_blocked_cue" not in ch and "body_blocked_cue" not in ch
                                 and bool(ch.get("follow_up_event")) and any(
                                     isinstance(other, dict)
                                     and other.get("conditions") == {"min_money": ceiling + 1}
                                     and isinstance(other.get("effects"), dict)
                                     and other["effects"].get("money") == -(ceiling + 1)
                                     and other.get("follow_up_event") == ch["follow_up_event"]
                                     for other in event_choices))
                    valid_threshold = (len(bounds) == 1 and set(bounds) <= allowed
                                       and all(type(value) is int and 1 <= value <= 100 for value in bounds.values())
                                       and ("min_money" not in conditions or
                                            (isinstance(buy, dict) and type(cash) is int
                                             and cash > 0 and cash == buy.get("amount")))
                                       and not (skill_gate and "body_blocked_cue" in ch)
                                       and isinstance(cue, str) and bool(cue.strip()))
                    if not has_alternative or not (cash_transfer or shortfall or valid_threshold):
                        err(f"{rel(p)} [{eid}] choice {ci} has an invalid story action condition or no alternative")
                if "choice_kind" in ch:
                    choice_kind = ch.get("choice_kind")
                    if choice_kind not in CHOICE_KINDS:
                        err('%s  [%s] 선택지%d choice_kind "%s"는 expression/memory/decision 중 하나여야 함'
                            % (rel(p), eid, ci, choice_kind))
                    elif choice_kind == "expression":
                        permanent_keys = sorted(set(ch) - EXPRESSION_CHOICE_KEYS)
                        if permanent_keys:
                            err('%s  [%s] 선택지%d expression 선택은 현재 장면 밖 상태를 바꾸는 키를 가질 수 없음: %s'
                                % (rel(p), eid, ci, permanent_keys))
                        if not isinstance(ch.get("result_text"), str) or not ch.get("result_text", "").strip():
                            err('%s  [%s] 선택지%d expression 선택에는 고유한 비어 있지 않은 result_text가 필요함'
                                % (rel(p), eid, ci))
                if "opportunity_unavailable_fallback" in ch:
                    if ch.get("opportunity_unavailable_fallback") is not True:
                        err('%s  [%s] 선택지%d opportunity_unavailable_fallback은 bool true여야 함'
                            % (rel(p), eid, ci))
                    fallback_keys = {
                        "text", "result_text", "opportunity_unavailable_fallback",
                    }
                    stateful_keys = sorted(set(ch) - fallback_keys)
                    if stateful_keys:
                        err('%s  [%s] 선택지%d 현금 부족 fallback은 무상태여야 함: %s'
                            % (rel(p), eid, ci, stateful_keys))
                if "follow_up_requires_flags" in ch:
                    required_flags = ch.get("follow_up_requires_flags")
                    if (
                        not isinstance(required_flags, list)
                        or not required_flags
                        or any(
                            not isinstance(flag, str) or not flag.strip()
                            for flag in required_flags
                        )
                        or not str(ch.get("follow_up_event", "")).strip()
                    ):
                        err(
                            '%s  [%s] 선택지%d follow_up_requires_flags는 '
                            '비어 있지 않은 플래그 배열과 follow_up_event가 필요함'
                            % (rel(p), eid, ci)
                        )
                if "text_if_moral" in ch:
                    _check_moral_text_map(
                        ch.get("text_if_moral"),
                        '%s  [%s] 선택지%d text_if_moral' % (rel(p), eid, ci))
                if "year_scene" in ch:
                    year_scene = ch.get("year_scene")
                    if not isinstance(year_scene, dict):
                        err('%s  [%s] 선택지%d year_scene은 object여야 함' % (rel(p), eid, ci))
                    else:
                        year_index = year_scene.get("year", 0)
                        scene_id = year_scene.get("scene_id", "")
                        if not isinstance(year_index, int) or isinstance(year_index, bool) \
                                or year_index < 1 or year_index > 5 or not isinstance(scene_id, str):
                            err('%s  [%s] 선택지%d year_scene의 year/scene_id 형식 오류' \
                                % (rel(p), eid, ci))
                eff = ch.get("effects", {})
                if isinstance(eff, dict):
                    for k in eff.keys():
                        if k not in effect_keys:
                            err('%s  [%s] 선택지%d 효과 키 "%s" 를 apply_effects가 처리하지 않음 — 효과가 조용히 무시됨'
                                % (rel(p), eid, ci, k))
                opp = ch.get("opportunity", {})
                if isinstance(opp, dict):
                    for k in opp.keys():
                        if k not in OPPORTUNITY_KEYS:
                            err('%s  [%s] 선택지%d opportunity 키 "%s" 미지원' % (rel(p), eid, ci, k))
                ce = ch.get("cast_effects", {})
                if isinstance(ce, dict):
                    for pid, pe in ce.items():
                        if isinstance(pe, dict):
                            for k in pe.keys():
                                if k not in CAST_EFFECT_KEYS:
                                    err('%s  [%s] 선택지%d cast_effects.%s 키 "%s" 미지원'
                                        % (rel(p), eid, ci, pid, k))

# ══════════════════════════════════════════════════════════════
# 7) 인물 stage 상태기계 — content/meta/cast_stages.json 이 정본.
#    선언 안 된 stage를 set/read하면 ERROR (acquaint vs acquaintance,
#    trust vs trusted 같은 "같은 단계의 두 이름" 서사 모순을 잡는다)
# ══════════════════════════════════════════════════════════════
def check_cast_stages():
    sp = os.path.join(ROOT, "content", "meta", "cast_stages.json")
    if not os.path.exists(sp):
        warn("content/meta/cast_stages.json 없음 — stage 상태기계 검사 건너뜀")
        return
    canon = {k: set(v) for k, v in json.load(open(sp, encoding="utf-8")).items()
             if not k.startswith("_")}

    def check(pid, stage, where):
        if pid not in canon:
            err('%s  cast_stages.json에 선언 안 된 인물 "%s"' % (where, pid))
        elif stage not in canon[pid]:
            err('%s  %s의 stage "%s" 가 cast_stages.json에 없음 — 오타거나 같은 단계의 다른 이름 (서사 모순)'
                % (where, pid, stage))

    # JSON: cast_effects.stage (set) + conditions.cast_stage (read)
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        for e in evs:
            if not isinstance(e, dict):
                continue
            where = "%s [%s]" % (rel(p), e.get("id", "?"))
            cs = e.get("conditions", {}).get("cast_stage", {})
            if isinstance(cs, dict) and cs.get("person"):
                pid = str(cs["person"])
                vals = ([cs["is"]] if "is" in cs else []) \
                     + list(cs.get("in", [])) \
                     + ([cs["not"]] if "not" in cs else [])
                for s in vals:
                    check(pid, str(s), where)
            for ch in e.get("choices", []):
                ce = ch.get("cast_effects", {})
                if isinstance(ce, dict):
                    for pid, pe in ce.items():
                        if isinstance(pe, dict) and "stage" in pe:
                            check(str(pid), str(pe["stage"]), where)

    # GD: get_cast_stage("pid") 비교가 들어간 줄의 문자열 리터럴 검사
    GD_STAGE = re.compile(r'get_cast_stage\(\s*"([a-z_]+)"\s*\)')
    for d in GD_DIRS:
        for f in glob.glob(os.path.join(ROOT, d, "**", "*.gd"), recursive=True):
            for ln_no, line in enumerate(open(f, encoding="utf-8").read().splitlines(), 1):
                if "audit-ignore" in line:
                    continue
                m = GD_STAGE.search(line)
                if not m:
                    continue
                pid = m.group(1)
                # 같은 줄의 나머지 문자열 리터럴 = 비교 대상 stage 후보
                rest = line[m.end():]
                for s in re.findall(r'"([a-z_]+)"', rest):
                    check(pid, s, "%s:%d" % (rel(f), ln_no))

# ══════════════════════════════════════════════════════════════
# 8) 인물 시간 외형 — 관계 stage와 분리된 1·3·5년 앵커 계약.
#    런타임은 이 파일에 명시된 반복 초상만 교체하며, 상황복/회상은 고정한다.
# ══════════════════════════════════════════════════════════════
def check_cast_visual_years():
    path = os.path.join(ROOT, "content", "meta", "cast_visual_years.json")
    if not os.path.exists(path):
        err("content/meta/cast_visual_years.json 없음 — 1·3·5년 외형 계약 소실")
        return
    try:
        data = json.load(open(path, encoding="utf-8"))
    except Exception as exc:
        err("content/meta/cast_visual_years.json 파싱 실패: %s" % exc)
        return

    expected_windows = [
        ("y1", 1, 96, [1, 2]),
        ("y3", 97, 192, [3, 4]),
        ("y5", 193, 240, [5]),
    ]
    windows = data.get("stage_windows", [])
    actual_windows = []
    if isinstance(windows, list):
        for row in windows:
            if isinstance(row, dict):
                actual_windows.append((
                    row.get("id"),
                    row.get("min_turn"),
                    row.get("max_turn"),
                    row.get("chapters"),
                ))
    if actual_windows != expected_windows:
        err("cast_visual_years stage_windows가 1·2장=y1, 3·4장=y3, 5장=y5 정본과 다름: %s"
            % actual_windows)

    characters = data.get("characters", {})
    if not isinstance(characters, dict):
        err("cast_visual_years characters가 Dictionary가 아님")
        return
    required_a = {"minjun", "daeun", "jiyeon", "hyunsu", "jaehyuk", "sangchul", "father"}
    declared_a = {
        cid for cid, row in characters.items()
        if isinstance(row, dict) and row.get("tier") == "A_story_anchor"
    }
    if declared_a != required_a:
        err("cast_visual_years A급 핵심 인물 집합 불일치 expected=%s actual=%s"
            % (sorted(required_a), sorted(declared_a)))

    owners = {}
    for character_id, row in characters.items():
        where = "content/meta/cast_visual_years.json [%s]" % character_id
        if not isinstance(row, dict):
            err("%s 인물 계약이 Dictionary가 아님" % where)
            continue
        tier = row.get("tier")
        if tier not in {"A_story_anchor", "B_scene_actor"}:
            err("%s 지원하지 않는 tier=%s" % (where, tier))
        if tier == "A_story_anchor":
            start_age = row.get("start_age")
            ages = row.get("anchor_ages", {})
            expected_ages = {
                "y1": start_age,
                "y3": start_age + 2 if isinstance(start_age, int) else None,
                "y5": start_age + 4 if isinstance(start_age, int) else None,
            }
            if not isinstance(start_age, int) or ages != expected_ages:
                err("%s anchor_ages는 시작 나이,+2,+4여야 함 expected=%s actual=%s"
                    % (where, expected_ages, ages))

        fixed = row.get("fixed_portraits", [])
        if not isinstance(fixed, list):
            err("%s fixed_portraits가 Array가 아님" % where)
            fixed = []
        for portrait_id in fixed:
            if portrait_id not in VALID_PORTRAITS:
                err('%s 고정 portrait "%s"가 ImageRegistry에 없음' % (where, portrait_id))

        overrides = row.get("portrait_overrides", {})
        if not isinstance(overrides, dict):
            err("%s portrait_overrides가 Dictionary가 아님" % where)
            continue
        if tier == "A_story_anchor" and not overrides:
            err("%s A급 인물인데 런타임 반복 초상 앵커가 없음" % where)
        for base_id, variants in overrides.items():
            if base_id in owners and owners[base_id] != character_id:
                err('%s portrait "%s"가 %s와 중복 소유됨'
                    % (where, base_id, owners[base_id]))
            owners[base_id] = character_id
            if base_id not in VALID_PORTRAITS:
                err('%s 기준 portrait "%s"가 ImageRegistry에 없음' % (where, base_id))
            if base_id in fixed:
                err('%s portrait "%s"가 교체와 고정에 동시에 선언됨' % (where, base_id))
            if not isinstance(variants, dict) or set(variants) != {"y3", "y5"}:
                err('%s portrait "%s"는 y3·y5 두 변형을 모두 가져야 함: %s'
                    % (where, base_id, variants))
                continue
            for stage_id in ("y3", "y5"):
                target_id = variants.get(stage_id)
                if target_id not in VALID_PORTRAITS:
                    err('%s %s target portrait "%s"가 ImageRegistry에 없음'
                        % (where, stage_id, target_id))
                if target_id == base_id:
                    err('%s %s target이 기준 portrait와 같아 시간 변화가 무효: %s'
                        % (where, stage_id, base_id))

    father = characters.get("father", {})
    if isinstance(father, dict):
        father_overrides = father.get("portrait_overrides", {})
        father_fixed = father.get("fixed_portraits", [])
        if "father_past" in father_overrides or "father_past" not in father_fixed:
            err("father_past는 2020년 고정 회상이며 시간 외형 교체 대상이 될 수 없음")

# ══════════════════════════════════════════════════════════════
# 9) 죽은 아크 이벤트 — 트리거 전용(min_turn>=9999)인데 코드/follow_up
#    어디서도 호출 안 되는 이벤트. 작성됐지만 영원히 안 뜨는 죽은 콘텐츠.
#    (← 난개발로 구버전 아크가 신버전으로 교체되며 안 지워진 잔재)
# ══════════════════════════════════════════════════════════════
def check_dead_arc_events(author_only_exempt=frozenset()):
    # GD 코드 전체 텍스트 (id 문자열 참조 탐색용)
    code = ""
    for d in GD_DIRS:
        for f in glob.glob(os.path.join(ROOT, d, "**", "*.gd"), recursive=True):
            code += open(f, encoding="utf-8").read()
    # follow_up 타깃 수집 (KR 이벤트)
    follow_targets = set()
    trigger_only = []   # (id, file)
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        for e in evs:
            if not isinstance(e, dict):
                continue
            for key in ("follow_up", "follow_up_event"):
                v = e.get(key)
                if isinstance(v, str) and v:
                    follow_targets.add(v)
            try:
                follow_targets.update(target for target, _delay in deferred_follow_ups(e))
            except DeferredFollowUpError:
                pass
            for ch in e.get("choices", []) or []:
                v = ch.get("follow_up_event")
                if isinstance(v, str) and v:
                    follow_targets.add(v)
                try:
                    follow_targets.update(
                        target for target, _delay in deferred_follow_ups(ch))
                except DeferredFollowUpError:
                    pass
            cond = e.get("conditions", {}) or {}
            mt = cond.get("min_turn", 0)
            if isinstance(mt, (int, float)) and mt >= 9999:
                trigger_only.append((e.get("id"), p))
    # 생각정리(thoughts) on_complete.unlock_event 도 정당한 트리거 경로
    tp = os.path.join(ROOT, "content", "meta", "thoughts.json")
    if os.path.exists(tp):
        try:
            for t in json.load(open(tp, encoding="utf-8")):
                ue = (t.get("on_complete", {}) or {}).get("unlock_event")
                if isinstance(ue, str) and ue:
                    follow_targets.add(ue)
        except Exception:
            pass
    # Core Loop V2 resolves authored roots from its machine-readable bundle
    # contract rather than hard-coding every event ID in GDScript. Count only
    # executable existing_roots here; planned_scene_id remains design data and
    # must not make an unfinished event look reachable.
    v2_contract_path = os.path.join(
        ROOT, "content", "meta", "demo_core_loop_v2.json")
    if os.path.exists(v2_contract_path):
        try:
            v2_contract = json.load(
                open(v2_contract_path, encoding="utf-8"))
            for bundle in (
                    v2_contract.get("scene_bundles", {}) or {}).values():
                if not isinstance(bundle, dict):
                    continue
                for root_id in bundle.get("existing_roots", []) or []:
                    if isinstance(root_id, str) and root_id:
                        follow_targets.add(root_id)
        except Exception:
            pass
    for rows in story_schedule.read().values():
        follow_targets.update(story_schedule.targets(rows))
    follow_targets.update(_r3_direct_receipt_owned_ids())
    for eid, p in trigger_only:
        if not eid:
            continue
        if eid in author_only_exempt:
            continue
        if ('"%s"' % eid) in code or eid in follow_targets:
            continue
        err('%s [%s] 트리거 전용(min_turn>=9999)인데 코드/follow_up 어디서도 호출 안 됨 '
            '— 영원히 안 뜨는 죽은 아크 (구버전 잔재거나 _next_arc_id 트리거 누락)'
            % (rel(p), eid))

# ══════════════════════════════════════════════════════════════
# 10) 죽은 cast-stage 분기 — 코드/조건이 비교하는 cast stage인데
#     어떤 이벤트도 그 stage를 set하지 않는 경우. 도달 불가 분기.
#     (← 다은 with_daeun 엔딩이 committed를 안 보던 버그의 거울상:
#      엔딩이 lover를 보는데 lover를 set하는 이벤트가 사라진 경우)
# ══════════════════════════════════════════════════════════════
def check_dead_cast_branches():
    # set 소스 ① 이벤트 cast_effects.stage
    set_pairs = set()
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        for e in evs:
            if not isinstance(e, dict):
                continue
            srcs = [e.get("cast_effects", {})] + \
                   [c.get("cast_effects", {}) for c in e.get("choices", []) or []]
            for ce in srcs:
                if isinstance(ce, dict):
                    for pid, pe in ce.items():
                        if isinstance(pe, dict) and "stage" in pe:
                            set_pairs.add((str(pid), str(pe["stage"])))
    # set 소스 ② GameState.gd 초기/리셋 stage 리터럴 ("father":{"stage":"distant"} 등)
    gs = os.path.join(ROOT, "autoloads", "GameState.gd")
    casts_seen = set(pid for pid, _ in set_pairs)
    if os.path.exists(gs):
        gtext = open(gs, encoding="utf-8").read()
        for pid, st in re.findall(r'"([a-z_]+)"\s*:\s*\{\s*"stage"\s*:\s*"([a-z_]+)"', gtext):
            set_pairs.add((pid, st)); casts_seen.add(pid)
    # 모든 인물의 초기 unknown 은 reset 경로에서 항상 set됨
    for pid in casts_seen:
        set_pairs.add((pid, "unknown"))

    # read 소스 ① GD: get_cast_stage("pid") ... "stage"
    GD_STAGE = re.compile(r'get_cast_stage\(\s*"([a-z_]+)"\s*\)')
    for d in GD_DIRS:
        for f in glob.glob(os.path.join(ROOT, d, "**", "*.gd"), recursive=True):
            for ln_no, line in enumerate(open(f, encoding="utf-8").read().splitlines(), 1):
                if "audit-ignore" in line:
                    continue
                m = GD_STAGE.search(line)
                if not m:
                    continue
                pid = m.group(1)
                for s in re.findall(r'"([a-z_]+)"', line[m.end():]):
                    if (pid, s) not in set_pairs:
                        err('%s:%d  get_cast_stage("%s") 가 "%s" 와 비교하지만 이 stage를 '
                            'set하는 이벤트가 없음 — 도달 불가 죽은 분기'
                            % (rel(f), ln_no, pid, s))
    # read 소스 ② conditions.cast_stage (is/in/not)
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        for e in evs:
            if not isinstance(e, dict):
                continue
            cs = e.get("conditions", {}).get("cast_stage", {})
            if not (isinstance(cs, dict) and cs.get("person")):
                continue
            pid = str(cs["person"])
            vals = ([cs["is"]] if "is" in cs else []) + list(cs.get("in", []))
            # "not" 비교는 set 안 돼도 의미가 없을 뿐 도달성과 무관하므로 제외
            for s in vals:
                if (pid, str(s)) not in set_pairs:
                    err('%s [%s] conditions.cast_stage 가 %s="%s" 를 요구하지만 이 stage를 '
                        'set하는 이벤트가 없음 — 절대 발동 안 됨'
                        % (rel(p), e.get("id", "?"), pid, s))

# ══════════════════════════════════════════════════════════════
# 11) 구조 부채 래칫 — write-only 플래그 / inert 이벤트 수를 baseline에
#     고정하고, 늘어나면 ERROR. (난개발이 다시 자라지 못하게 하는 톱니.
#     Phase 2 정리로 수가 줄면 baseline을 낮춰 톱니를 조인다.)
#     baseline: tools/debt_baseline.json
# ══════════════════════════════════════════════════════════════
def _gather_game_flags():
    """(set되는 플래그, 참조되는 플래그).
    write-only 오탐(정상 배선된 플래그를 죽었다고 잘못 잡는 것)을 막기 위해
    참조 판정을 넓게 잡는다: JSON 조건(flag/no_flag) + GD 코드의 모든 문자열
    리터럴(f.get/match/배열 등 간접 읽기까지 포함)."""
    game_sets, reads = set(), {flag for flag, _ in story_schedule.flag_reads()}
    # 게임플레이 플래그는 이벤트 파일에서만 set/조건읽기 된다 (설정 JSON 제외 — 오탐 방지)
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        for ev in evs:
            if not isinstance(ev, dict):
                continue
            gr_json = {}
            _walk_event_flags(ev, game_sets, gr_json, set(), {}, "x")
            reads |= set(gr_json.keys())
    # Declarative story prerequisites read the same GameState flags without
    # repeating them in MainGame.gd. Keep the debt ratchet aware of that
    # canonical reader so moving a gate into story_rules does not create a
    # false write-only flag.
    try:
        story_rules = json.load(open(
            os.path.join(ROOT, "content", "meta", "story_rules.json"),
            encoding="utf-8",
        ))
        for rule in story_rules.get("events", {}).values():
            prerequisites = (
                rule.get("logic", {}).get("prerequisites", {})
                if isinstance(rule, dict) else {}
            )
            if not isinstance(prerequisites, dict):
                continue
            for group in ("all", "any"):
                clauses = prerequisites.get(group, [])
                if not isinstance(clauses, list):
                    continue
                for clause in clauses:
                    path = str(clause.get("path", "")) if isinstance(clause, dict) else ""
                    if path.startswith("flags.") and len(path) > len("flags."):
                        reads.add(path[len("flags."):])
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        pass
    # 엔딩 description_if_known 키도 read — _show_ending()이 flags.get()으로 읽는다.
    # (events/*.json만 스캔하면 엔딩 변주가 읽는 플래그가 write-only로 오탐됨)
    try:
        endings = json.load(open(os.path.join(ROOT, "content", "endings.json"), encoding="utf-8"))
        for en in endings:
            if isinstance(en, dict) and isinstance(en.get("description_if_known"), dict):
                for condition_key in en["description_if_known"].keys():
                    reads |= set(_known_condition_flags(condition_key))
    except Exception:
        pass
    LIT = re.compile(r'"([A-Za-z0-9_]+)"')
    for d in GD_DIRS:
        for f in glob.glob(os.path.join(ROOT, d, "**", "*.gd"), recursive=True):
            text = open(f, encoding="utf-8").read()
            for line in text.splitlines():
                if "audit-ignore" in line:
                    continue
                for m in FLAG_SET_GD.finditer(line):
                    game_sets.add(m.group(1))
            # 코드 내 모든 문자열 리터럴을 '참조'로 간주 (보수적 — 오탐 방지)
            reads |= set(LIT.findall(text))
    # The general finale records six source choices through a prefix+index reducer.
    # The concrete flags therefore do not appear as full literals in GDScript;
    # admit them as reads only when the exact ledger, product binding, and KO
    # source-choice placement all agree.
    reads |= _chapter5_general_finale_source_flag_reads()
    # The v2 entry gate also rejects stale runs that already consumed the old
    # generic W224/W234 stops. Those flags are read through a prefix+index
    # absence check, so admit the concrete literals only when the exact gate
    # and the original choice writers still agree.
    reads |= _chapter5_general_finale_stale_blocker_flag_reads()
    # Direct-receipt finale roots also mirror a deliberately frozen set of
    # compatibility flags for old saves/tools. Treat only that exact, audited
    # flag shape as consumed by the receipt contract.
    reads |= _chapter5_general_finale_compatibility_flag_reads()
    return game_sets, reads

def _choice_is_inert(ch):
    # Expression choices deliberately branch only the immediate response and
    # then rejoin. They are authored dialogue, not inert gameplay promises.
    if ch.get("choice_kind") == "expression":
        return False
    if isinstance(ch.get("effects"), dict) and ch["effects"]:
        return False
    if ch.get("flags"):
        return False
    if ch.get("follow_up_event") or ch.get("deferred_follow_up"):
        return False
    if isinstance(ch.get("cast_effects"), dict) and ch["cast_effects"]:
        return False
    if isinstance(ch.get("opportunity"), dict) and ch["opportunity"]:
        return False
    return True

def _chapter5_causal_direct_receipt_owned_ids(
        ledger=None, system_source=None, main_source=None, story_source=None):
    """Return only the exact Chapter 5 roots proven wired to receipt ingress.

    These weight-zero/hidden roots deliberately keep their authored choices
    free of ordinary effects: the immutable causal reducer is their mechanical
    consequence.  Exempting a tag or every weight-zero row would hide genuinely
    inert content, so require the dedicated ledger, immutable owned-ID list, and
    both runtime consumers together.
    """
    try:
        if ledger is None:
            ledger = json.load(open(os.path.join(
                ROOT, "content", "meta", "chapter5_causal_ledger.json"),
                encoding="utf-8"))
        if system_source is None:
            system_source = open(os.path.join(
                ROOT, "systems", "Chapter5CausalRoute.gd"),
                encoding="utf-8").read()
        if main_source is None:
            main_source = open(os.path.join(
                ROOT, "scenes", "MainGame.gd"), encoding="utf-8").read()
        if story_source is None:
            story_source = open(os.path.join(
                ROOT, "scenes", "StoryMode.gd"), encoding="utf-8").read()
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        return set()
    if not isinstance(ledger, dict) \
            or ledger.get("schema_version") != 1 \
            or ledger.get("ledger_id") != "chapter5_m49_m55_causal_route_v1" \
            or ledger.get("expected_root_count") != 19 \
            or ledger.get("expected_choice_count") != 47:
        return set()
    roots = ledger.get("roots", [])
    if not isinstance(roots, list) or len(roots) != 19:
        return set()
    ledger_ids = []
    total_choices = 0
    for root in roots:
        if not isinstance(root, dict):
            return set()
        event_id = root.get("event_id")
        choices = root.get("choices")
        if not isinstance(event_id, str) or not event_id \
                or event_id in ledger_ids \
                or not isinstance(choices, list) or not choices:
            return set()
        for choice in choices:
            if not isinstance(choice, dict) \
                    or not isinstance(choice.get("receipts"), list) \
                    or not choice.get("receipts"):
                return set()
        ledger_ids.append(event_id)
        total_choices += len(choices)
    if total_choices != 47:
        return set()
    owned_match = re.search(
        r'const\s+OWNED_EVENT_IDS[^=]*=\s*\[(.*?)\n\]',
        system_source, re.S)
    if not owned_match:
        return set()
    owned_ids = re.findall(r'"([^"]+)"', owned_match.group(1))
    if owned_ids != ledger_ids:
        return set()
    required_system = (
        "static func next_event_for_turn(",
        "static func commit_choice(",
        "static func receipt_matches(",
    )
    required_main = (
        "func _route_chapter5_causal_week(",
        "GameState.chapter5_causal_next_event_for_turn()",
        "GameState.chapter5_causal_week_completed()",
    )
    required_story = (
        "func _chapter5_causal_live_ingress_allowed(",
        "GameState.chapter5_causal_choice_available(",
        "GameState.record_chapter5_causal_choice(",
    )
    if any(marker not in system_source for marker in required_system) \
            or any(marker not in main_source for marker in required_main) \
            or any(marker not in story_source for marker in required_story):
        return set()
    return set(ledger_ids)

def _chapter5_finale_direct_receipt_owned_ids(
        ledger=None, system_source=None, main_source=None, story_source=None):
    """Recognize only the exact M56-M60 receipt-owned finale inventory."""
    try:
        if ledger is None:
            ledger = json.load(open(os.path.join(
                ROOT, "content", "meta", "chapter5_finale_ledger.json"),
                encoding="utf-8"))
        if system_source is None:
            system_source = open(os.path.join(
                ROOT, "systems", "Chapter5FinaleRoute.gd"),
                encoding="utf-8").read()
        if main_source is None:
            main_source = open(os.path.join(
                ROOT, "scenes", "MainGame.gd"), encoding="utf-8").read()
        if story_source is None:
            story_source = open(os.path.join(
                ROOT, "scenes", "StoryMode.gd"), encoding="utf-8").read()
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        return set()
    if not isinstance(ledger, dict) \
            or ledger.get("schema_version") != 1 \
            or ledger.get("ledger_id") != "chapter5_m56_m60_safe_finale_v1" \
            or ledger.get("expected_root_count") != 11 \
            or ledger.get("expected_active_root_count") != 9 \
            or ledger.get("expected_choice_count") != 30 \
            or ledger.get("expected_active_choice_count") != 24:
        return set()
    roots = ledger.get("roots", [])
    if not isinstance(roots, list) or len(roots) != 11:
        return set()
    ledger_ids = []
    total_choices = 0
    for root in roots:
        if not isinstance(root, dict):
            return set()
        event_id = root.get("event_id")
        choices = root.get("choices")
        if not isinstance(event_id, str) or not event_id \
                or event_id in ledger_ids \
                or not isinstance(choices, list) or not choices:
            return set()
        for choice in choices:
            if not isinstance(choice, dict) \
                    or not isinstance(choice.get("receipt_ids"), list) \
                    or not choice.get("receipt_ids"):
                return set()
        ledger_ids.append(event_id)
        total_choices += len(choices)
    if total_choices != 30:
        return set()
    owned_match = re.search(
        r'const\s+OWNED_EVENT_IDS[^=]*=\s*\[(.*?)\n\]',
        system_source, re.S)
    if not owned_match:
        return set()
    owned_ids = re.findall(r'"([^"]+)"', owned_match.group(1))
    if owned_ids != ledger_ids:
        return set()
    required_system = (
        "static func next_event_for_turn(",
        "static func commit_choice(",
        "static func consume_ending_check(",
    )
    required_main = (
        "func _route_chapter5_finale_week(",
        "GameState.chapter5_finale_next_event_for_turn()",
        "GameState.chapter5_finale_week_completed()",
    )
    required_story = (
        "func _chapter5_finale_live_ingress_allowed(",
        "GameState.chapter5_finale_choice_available(",
        "GameState.record_chapter5_finale_choice(",
    )
    if any(marker not in system_source for marker in required_system) \
            or any(marker not in main_source for marker in required_main) \
            or any(marker not in story_source for marker in required_story):
        return set()
    return set(ledger_ids)

def _chapter5_general_finale_direct_receipt_owned_ids(
        ledger=None, system_source=None, main_source=None, story_source=None):
    """Recognize only the exact ORDER-138 general finale v2 inventory."""
    try:
        if ledger is None:
            ledger = json.load(open(os.path.join(
                ROOT, "content", "meta", "chapter5_general_finale_ledger.json"),
                encoding="utf-8"))
        if system_source is None:
            system_source = open(os.path.join(
                ROOT, "systems", "Chapter5FinaleRoute.gd"),
                encoding="utf-8").read()
        if main_source is None:
            main_source = open(os.path.join(
                ROOT, "scenes", "MainGame.gd"), encoding="utf-8").read()
        if story_source is None:
            story_source = open(os.path.join(
                ROOT, "scenes", "StoryMode.gd"), encoding="utf-8").read()
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        return set()
    if not isinstance(ledger, dict) \
            or ledger.get("schema_version") != 1 \
            or ledger.get("ledger_id") \
                != "chapter5_general_near_goal_passed_finale_v2" \
            or ledger.get("expected_root_count") != 8 \
            or ledger.get("expected_active_root_count") != 6 \
            or ledger.get("expected_choice_count") != 17 \
            or ledger.get("expected_active_choice_count") != 13:
        return set()
    roots = ledger.get("roots", [])
    if not isinstance(roots, list) or len(roots) != 8:
        return set()
    ledger_ids = []
    total_choices = 0
    for root in roots:
        if not isinstance(root, dict):
            return set()
        event_id = root.get("event_id")
        choices = root.get("choices")
        if not isinstance(event_id, str) or not event_id \
                or event_id in ledger_ids \
                or not isinstance(choices, list) or not choices:
            return set()
        for choice in choices:
            if not isinstance(choice, dict) \
                    or not isinstance(choice.get("receipt_ids"), list) \
                    or not choice.get("receipt_ids"):
                return set()
        ledger_ids.append(event_id)
        total_choices += len(choices)
    if total_choices != 17:
        return set()
    owned_match = re.search(
        r'const\s+GENERAL_OWNED_EVENT_IDS[^=]*=\s*\[(.*?)\n\]',
        system_source, re.S)
    if not owned_match:
        return set()
    owned_ids = re.findall(r'"([^"]+)"', owned_match.group(1))
    if owned_ids != ledger_ids:
        return set()
    required_system = (
        "static func next_event_for_turn(",
        "static func commit_choice(",
        "static func consume_ending_check(",
        "static func profile_for_event(",
    )
    required_main = (
        "func _route_chapter5_finale_week(",
        "GameState.chapter5_finale_next_event_for_turn()",
        "GameState.chapter5_finale_week_completed()",
    )
    required_story = (
        "func _chapter5_finale_live_ingress_allowed(",
        "GameState.chapter5_finale_choice_available(",
        "GameState.record_chapter5_finale_choice(",
    )
    if any(marker not in system_source for marker in required_system) \
            or any(marker not in main_source for marker in required_main) \
            or any(marker not in story_source for marker in required_story):
        return set()
    return set(ledger_ids)

def _chapter5_general_finale_source_flag_reads(
        ledger=None, game_source=None):
    """Recognize exact prefix-index source flags consumed by ORDER-138 v2."""
    source_specs = (
        ("m51_minseo_arrival", "arc_minseo_03_arrival",
         "chapter5_general_minseo_arrival_", 2,
         "content/events/arc_new_characters.json"),
        ("w211_name_boundary",
         "arc_y5_general_name_boundary_exact",
         "chapter5_general_name_boundary_", 2,
         "content/events/arc_pre_ending.json"),
        ("w220_debt_memory_reconnect",
         "arc_y5_general_debt_memory_reconnect",
         "chapter5_general_debt_memory_reconnect_", 2,
         "content/events/arc_pre_ending.json"),
    )
    try:
        if ledger is None:
            ledger = json.load(open(os.path.join(
                ROOT, "content", "meta", "chapter5_general_finale_ledger.json"),
                encoding="utf-8"))
        if game_source is None:
            game_source = open(os.path.join(
                ROOT, "autoloads", "GameState.gd"),
                encoding="utf-8").read()
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        return set()
    if not _chapter5_general_finale_direct_receipt_owned_ids(ledger=ledger):
        return set()
    entry = ledger.get("entry_contract", {}) if isinstance(ledger, dict) else {}
    expected_domains = {
        key: list(range(choice_count))
        for key, _, _, choice_count, _ in source_specs
    }
    if not isinstance(entry, dict) \
            or entry.get("source_choice_keys") != expected_domains:
        return set()
    if any(game_source.count(f'"{event_id}"') < 1
           or game_source.count(f'"{prefix}"') < 1
           for _, event_id, prefix, _, _ in source_specs):
        return set()
    if "func _chapter5_general_exact_source_choice(" not in game_source \
            or "func _chapter5_general_finale_source_choices()" not in game_source:
        return set()

    result = set()
    loaded = {}
    for _, event_id, prefix, choice_count, relative in source_specs:
        try:
            if relative not in loaded:
                loaded[relative] = {
                    str(row.get("id", "")): row
                    for row in load_events(os.path.join(ROOT, relative))
                    if isinstance(row, dict)
                }
            event = loaded[relative].get(event_id)
        except (OSError, ValueError, TypeError, json.JSONDecodeError):
            return set()
        choices = event.get("choices", []) if isinstance(event, dict) else []
        if not isinstance(choices, list) or len(choices) != choice_count:
            return set()
        for index, choice in enumerate(choices):
            expected_flag = f"{prefix}{index}"
            flags = choice.get("flags", []) if isinstance(choice, dict) else []
            if not isinstance(flags, list) \
                    or flags.count(expected_flag) != 1 \
                    or sum(isinstance(flag, str) and flag.startswith(prefix)
                           for flag in flags) != 1:
                return set()
            result.add(expected_flag)
    return result

def _chapter5_general_finale_stale_blocker_flag_reads(
        ledger=None, game_source=None):
    """Recognize legacy choice flags consumed by the v2 stale-run guard."""
    blocker_specs = (
        ("arc_father_legacy", "chapter5_general_father_legacy_", 3,
         "content/events/arc_year3_drama.json"),
        ("arc_pre_ending_summit", "chapter5_general_summit_", 2,
         "content/events/arc_pre_ending.json"),
    )
    try:
        if ledger is None:
            ledger = json.load(open(os.path.join(
                ROOT, "content", "meta", "chapter5_general_finale_ledger.json"),
                encoding="utf-8"))
        if game_source is None:
            game_source = open(os.path.join(
                ROOT, "autoloads", "GameState.gd"),
                encoding="utf-8").read()
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        return set()
    if not _chapter5_general_finale_direct_receipt_owned_ids(ledger=ledger) \
            or "func _chapter5_general_source_absent(" not in game_source:
        return set()

    result = set()
    loaded = {}
    for event_id, prefix, choice_count, relative in blocker_specs:
        call_pattern = (
            r'_chapter5_general_source_absent\s*\(\s*"'
            + re.escape(event_id)
            + r'"\s*,\s*"'
            + re.escape(prefix)
            + r'"\s*,\s*'
            + str(choice_count)
            + r'\s*\)'
        )
        if not re.search(call_pattern, game_source, re.S):
            return set()
        try:
            if relative not in loaded:
                loaded[relative] = {
                    str(row.get("id", "")): row
                    for row in load_events(os.path.join(ROOT, relative))
                    if isinstance(row, dict)
                }
            event = loaded[relative].get(event_id)
        except (OSError, ValueError, TypeError, json.JSONDecodeError):
            return set()
        choices = event.get("choices", []) if isinstance(event, dict) else []
        if not isinstance(choices, list) or len(choices) != choice_count:
            return set()
        for index, choice in enumerate(choices):
            expected_flag = f"{prefix}{index}"
            flags = choice.get("flags", []) if isinstance(choice, dict) else []
            if not isinstance(flags, list) \
                    or flags.count(expected_flag) != 1 \
                    or sum(isinstance(flag, str) and flag.startswith(prefix)
                           for flag in flags) != 1:
                return set()
            result.add(expected_flag)
    return result

def _chapter5_general_finale_compatibility_flag_reads(ledger=None):
    """Recognize the exact compatibility mirrors on ORDER-138 owned roots."""
    expected = {
        "arc_y5_general_father_legacy_voice_exact": (
            "content/events/arc_year3_drama.json",
            (
                ("arc_y5_general_father_legacy_voice_exact_seen",
                 "arc_father_legacy_seen", "chapter5_general_father_legacy_0"),
                ("arc_y5_general_father_legacy_voice_exact_seen",
                 "arc_father_legacy_seen", "chapter5_general_father_legacy_1"),
            ),
        ),
        "arc_y5_general_father_legacy_cafe_exact": (
            "content/events/arc_year3_drama.json",
            (
                ("arc_y5_general_father_legacy_cafe_exact_seen",
                 "arc_father_legacy_seen", "chapter5_general_father_legacy_0"),
                ("arc_y5_general_father_legacy_cafe_exact_seen",
                 "arc_father_legacy_seen", "chapter5_general_father_legacy_1"),
            ),
        ),
        "arc_y5_general_debt_memory_voice_exact": (
            "content/events/arc_pre_ending.json",
            (
                ("arc_y5_general_debt_memory_voice_exact_seen",
                 "chapter5_general_debt_memory_voice_0"),
                ("arc_y5_general_debt_memory_voice_exact_seen",
                 "chapter5_general_debt_memory_voice_1"),
            ),
        ),
        "arc_y5_general_debt_memory_cafe_exact": (
            "content/events/arc_pre_ending.json",
            (
                ("arc_y5_general_debt_memory_cafe_exact_seen",
                 "chapter5_general_debt_memory_cafe_0"),
                ("arc_y5_general_debt_memory_cafe_exact_seen",
                 "chapter5_general_debt_memory_cafe_1"),
            ),
        ),
        "arc_y5_general_pre_ending_summit_exact": (
            "content/events/arc_pre_ending.json",
            (
                ("arc_y5_general_pre_ending_summit_exact_seen",
                 "arc_pre_ending_summit_seen", "chapter5_general_summit_0"),
                ("arc_y5_general_pre_ending_summit_exact_seen",
                 "arc_pre_ending_summit_seen", "chapter5_general_summit_1"),
            ),
        ),
    }
    admitted = {
        "arc_y5_general_father_legacy_voice_exact_seen",
        "arc_y5_general_father_legacy_cafe_exact_seen",
        "arc_y5_general_debt_memory_voice_exact_seen",
        "chapter5_general_debt_memory_voice_0",
        "chapter5_general_debt_memory_voice_1",
        "arc_y5_general_debt_memory_cafe_exact_seen",
        "chapter5_general_debt_memory_cafe_0",
        "chapter5_general_debt_memory_cafe_1",
        "arc_y5_general_pre_ending_summit_exact_seen",
    }
    try:
        if ledger is None:
            ledger = json.load(open(os.path.join(
                ROOT, "content", "meta", "chapter5_general_finale_ledger.json"),
                encoding="utf-8"))
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        return set()
    owned = _chapter5_general_finale_direct_receipt_owned_ids(ledger=ledger)
    if not owned or not set(expected).issubset(owned):
        return set()
    loaded = {}
    try:
        for event_id, (relative, expected_choices) in expected.items():
            if relative not in loaded:
                loaded[relative] = {
                    str(row.get("id", "")): row
                    for row in load_events(os.path.join(ROOT, relative))
                    if isinstance(row, dict)
                }
            event = loaded[relative].get(event_id)
            choices = event.get("choices", []) if isinstance(event, dict) else []
            if len(choices) != len(expected_choices):
                return set()
            for choice, expected_flags in zip(choices, expected_choices):
                flags = choice.get("flags", []) if isinstance(choice, dict) else []
                if flags != list(expected_flags):
                    return set()
    except (OSError, ValueError, TypeError, json.JSONDecodeError):
        return set()
    return admitted

def _r3_direct_receipt_owned_ids(state=None):
    # These eight choices are recorded by GameState, outside event JSON. Only
    # read the executable slots for which the finale has ingress and a writer.
    if state is None:
        with open(os.path.join(ROOT, "autoloads", "GameState.gd"), encoding="utf-8") as source:
            state = source.read()
    with open(os.path.join(ROOT, "content", "meta", "r3_story.json"), encoding="utf-8") as source:
        r3 = json.load(source)
    required = ('preload("res://content/meta/r3_story.json")',
                'var assigned := _r3_final_event(query_turn, original)',
                'return _r3_record_story_choice(event_id, choice_index)',
                'commit_r3_deposit(event_id, r3_property_filing())',
                'commit_r3_closing(event_id, index)', 'return str(ids.guarantee)',
                'return str(ids.father.get(father, ""))',
                'return R3_PROPERTY.signature_id(filing,',
                'flags[R3_READS][key] = {"event_id": event_id, "choice_index": index}')
    if not all(binding in state for binding in required):
        return set()
    return {r3["deposit"][filing] for filing in ("self", "jiyeon")} | {
        r3["signature"][filing] for filing in ("self", "jiyeon")
    } | {r3["guarantee"], r3["father"]["alive"], r3["father"]["passed"], r3["forfeited"]}

def _jiyeon_direct_receipt_owned_ids():
    # Each applied choice opens the following stage. At the bank, the filed
    # choice determines whether the player's joint-credit terms survive.
    with open(os.path.join(ROOT, "scenes", "MainGame.gd"), encoding="utf-8") as source:
        main = source.read()
    with open(os.path.join(ROOT, "autoloads", "GameState.gd"), encoding="utf-8") as source:
        state = source.read()
    with open(os.path.join(ROOT, "content", "meta", "capital_credit_providers.json"), encoding="utf-8") as source:
        providers = json.load(source)["joint_consent"]
    contract = re.search(r"const JIYEON_CONSENT_WEEKS := \{([^}]+)\}", main)
    if not contract or not all(key in main for key in (
            "_jiyeon_consent_scene(t, f)", "for week: int in JIYEON_CONSENT_WEEKS:",
            "not GameState.CAPITAL_CREDIT.applied_read(")):
        return set()
    stages = {int(week): event for week, event in re.findall(r'(\d+): "([^"]+)"', contract[1])}
    for provider in providers:
        if provider["actor"] == "jiyeon" and provider["ledger"] == "full_story_read" and (
                stages.get(provider["week"]) == provider["event"]
                and stages.get(provider["filing_week"]) == provider["filing_event"]
                and 'entry.get("choice_index") != spec["filing_choice"]' in state):
            return set(stages.values())
    return set()

def _career_direct_receipt_owned_ids():
    with open(os.path.join(ROOT, "autoloads", "GameState.gd"), encoding="utf-8") as source:
        state = source.read()
    with open(os.path.join(ROOT, "systems", "CareerContract.gd"), encoding="utf-8") as source:
        owner = source.read()
    with open(os.path.join(ROOT, "content", "meta", "career_contract_story.json"), encoding="utf-8") as source:
        stages = json.load(source)
    if 'return CAREER_CONTRACT.next_event(' not in state or 'career_contract_receipts[str(int(turn))] =' not in state:
        return set()
    return {stages[key] for key in ("offer", "execution", "countdown") if "return spec." + key in owner}


def _founder_direct_receipt_owned_ids():
    state = (Path(ROOT) / "autoloads/GameState.gd").read_text()
    owner = (Path(ROOT) / "systems/FounderContract.gd").read_text()
    if "FOUNDER_CONTRACT.next_event(query_turn)" not in state or "add_settled_cash(FOUNDER_CONTRACT.PROCEEDS)" not in state:
        return set()
    return set(re.findall(r'^const (?:OFFER|TEAM|SALE|DINNER) := "([^"]+)"', owner, re.M))


def _last_coin_direct_receipt_owned_ids(*, state=None):
    root = Path(ROOT)
    schedule = json.loads((root / "content/meta/story_schedule.json").read_text())
    magnet = "arc_y5_daeun_magnet"
    if not any(row["id"] == magnet and row["weeks"] == [197, 197]
               for row in schedule["slots"].get("last_coin", [])):
        return set()
    for path, links in (
        ("systems/LastCoin.gd", ('SCHEDULE.pick("last_coin",', '_settle(m,option)',
                                'option.flags.append(CROSSED)', 'option.flags.append(RELEASED)')),
        ("systems/FullStoryFlow.gd", ('LAST_COIN.due()', 'LAST_COIN.valid_record(', 'receipt.last_coin =')),
        ("autoloads/GameState.gd", ('LAST_COIN.can_commit(', 'event.last_coin.shortfall', 'event_entry.last_coin =')),
    ):
        owner = state if path == "autoloads/GameState.gd" and state is not None else (root / path).read_text()
        if not all(link in owner for link in links):
            return set()
    birthday = "arc_y5_late_birthday"
    birthday_code = (root / "systems/LateBirthday.gd").read_text()
    spring = (root / "systems/LastCoin.gd").read_text()
    if (any(row["id"] == birthday and row["weeks"] == [203,203]
            for row in schedule["slots"].get("late_birthday", []))
            and '.pick("late_birthday",' in birthday_code and 'SOUP.due()' in spring
            and 'SOUP.settle(m,option)' in spring and 'SOUP.valid(m)' in spring):
        referral = "arc_y5_house_referral"
        owner_code = (root / "systems/HouseReferral.gd").read_text()
        if (any(row["id"] == referral and row["weeks"] == [209,209]
                for row in schedule["slots"].get("house_referral", []))
                and '.pick("house_referral",' in owner_code and 'REFERRAL.due()' in spring
                and 'REFERRAL.settle(m,i,option)' in spring and 'REFERRAL.valid(m)' in spring):
            homes = (root / "systems/EightHomes.gd").read_text()
            eight = {"arc_y5_eight_"+name: [w,w] for name,w in (("market",212),("pen",213),("door",216))}
            if ({row["id"]:row["weeks"] for row in schedule["slots"].get("eight_homes", [])} == eight
                    and '.pick("eight_homes",' in homes and 'EIGHT.due()' in spring
                    and 'EIGHT.settle(m,i,option)' in spring and 'EIGHT.valid(m)' in spring):
                owner = (root / "systems/HouseOwner.gd").read_text()
                visits = {"arc_y5_owner_"+name: [w,w] for name,w in (
                    ("window",221),("call",226),("visit",227),("book",231),("door",235))}
                if ({row["id"]:row["weeks"] for row in schedule["slots"].get("house_owner", [])} == visits
                        and '.pick("house_owner",' in owner and 'OWNER.due()' in spring
                        and 'OWNER.settle(m,i,option)' in spring and 'OWNER.valid(m)' in spring):
                    return {magnet, birthday, referral, *eight, *visits}
                return {magnet, birthday, referral, *eight}
            return {magnet, birthday, referral}
        return {magnet, birthday}
    return {magnet}


def _chapter5_direct_receipt_owned_ids():
    return _chapter5_causal_direct_receipt_owned_ids() \
        | _chapter5_finale_direct_receipt_owned_ids() \
        | _chapter5_general_finale_direct_receipt_owned_ids() \
        | _r3_direct_receipt_owned_ids() \
        | _last_coin_direct_receipt_owned_ids() \
        | _founder_direct_receipt_owned_ids() \
        | _career_direct_receipt_owned_ids() \
        | _jiyeon_direct_receipt_owned_ids()

def _inert_event_ids(event_rows, author_only_exempt=frozenset(),
                     direct_receipt_owned=frozenset()):
    inert = []
    for ev in event_rows:
        if not isinstance(ev, dict):
            continue
        chs = ev.get("choices", []) or []
        if ev.get("id") in author_only_exempt \
                or ev.get("id") in direct_receipt_owned:
            continue
        if len(chs) >= 2 and all(_choice_is_inert(choice) for choice in chs):
            inert.append(ev.get("id", "?"))
    return inert

def check_structural_debt(author_only_exempt=frozenset()):
    # 1) write-only 플래그: set되지만 코드/조건 어디서도 안 읽힘
    game_sets, reads = _gather_game_flags()
    write_only = sorted(f for f in game_sets if f not in reads)
    # 2) inert 이벤트: 선택지 2개+인데 전 선택지가 기계적 영향 0
    event_rows = []
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        event_rows.extend(evs)
    direct_receipt_owned = _chapter5_direct_receipt_owned_ids() | year_one_receipt_owned_ids(
        MAIN_GAME.read_text(encoding="utf-8"))
    inert = _inert_event_ids(
        event_rows, author_only_exempt, direct_receipt_owned)
    metrics = {"write_only_flags": len(write_only), "inert_events": len(inert)}

    bp = os.path.join(ROOT, "tools", "debt_baseline.json")
    baseline = {}
    if os.path.exists(bp):
        try:
            baseline = json.load(open(bp, encoding="utf-8"))
        except Exception:
            baseline = {}

    print(C.B + "● 구조 부채 래칫" + C.Z)
    for k, cur in metrics.items():
        base = baseline.get(k)
        if base is None:
            print("  %s: %d  (baseline 미설정 — tools/debt_baseline.json 생성 필요)" % (k, cur))
        elif cur > base:
            err('구조 부채 증가: %s %d→%d. 새로 추가한 항목을 배선(읽기/효과)하거나 제거할 것 '
                '(의도된 증가면 tools/debt_baseline.json 갱신)' % (k, base, cur))
            print("  %s%s: %d (baseline %d) ▲%s" % (C.R, k, cur, base, C.Z))
        elif cur < base:
            print("  %s%s: %d (baseline %d) ▼ — baseline 낮춰 톱니를 조이세요%s"
                  % (C.G, k, cur, base, C.Z))
        else:
            print("  %s: %d (baseline 유지)" % (k, cur))

def _self_test_chapter5_direct_wiring():
    wired = _chapter5_direct_receipt_owned_ids()
    r3_wired = _r3_direct_receipt_owned_ids()
    jiyeon_wired = _jiyeon_direct_receipt_owned_ids()
    if len(jiyeon_wired) != 5 or jiyeon_wired & r3_wired:
        raise AssertionError("expected five distinct Jiyeon consent stages")
    career_wired = _career_direct_receipt_owned_ids()
    if career_wired != {
        "arc_y5_contract_cover_career",
        "arc_y5_contract_execution_career",
        "arc_final_countdown_career_executed",
    }:
        raise AssertionError("expected career offer, execution and countdown receipt owners")
    founder_wired = _founder_direct_receipt_owned_ids()
    if len(founder_wired) != 4:
        raise AssertionError("expected all four late founder stages")
    dedicated = r3_wired | jiyeon_wired | career_wired | founder_wired
    coin_wired = _last_coin_direct_receipt_owned_ids()
    if coin_wired != {"arc_y5_daeun_magnet", "arc_y5_late_birthday", "arc_y5_house_referral",
                          "arc_y5_eight_market", "arc_y5_eight_pen", "arc_y5_eight_door",
                          "arc_y5_owner_window", "arc_y5_owner_call", "arc_y5_owner_visit",
                          "arc_y5_owner_book", "arc_y5_owner_door"} or coin_wired & dedicated:
        raise AssertionError("expected the W197 to W235 receipt owners")
    dedicated |= coin_wired
    if len(r3_wired) != 8 or not dedicated.issubset(wired) or len(wired - dedicated) != 38:
        raise AssertionError("expected eight R3 roots beside the existing finale routes")
    with open(os.path.join(ROOT, "autoloads", "GameState.gd"), encoding="utf-8") as source:
        missing_commit = source.read().replace("return _r3_record_story_choice(event_id, choice_index)", "return {}")
    if _r3_direct_receipt_owned_ids(state=missing_commit):
        raise AssertionError(
            "R3 roots without a receipt writer remained exempt")
    causal_wired = _chapter5_causal_direct_receipt_owned_ids()
    if len(causal_wired) != 19:
        raise AssertionError("causal receipt/direct wiring was not recognized")
    general_wired = _chapter5_general_finale_direct_receipt_owned_ids()
    if len(general_wired) != 8:
        raise AssertionError("general finale receipt/direct wiring was not recognized")
    event_id = sorted(causal_wired)[0]
    rows = [
        {"id": event_id, "choices": [{"text": "a"}, {"text": "b"}]},
        {"id": "arbitrary_hidden_inert", "choices": [
            {"text": "a"}, {"text": "b"},
        ]},
    ]
    if _inert_event_ids(rows, direct_receipt_owned=wired) != [
            "arbitrary_hidden_inert"]:
        raise AssertionError("receipt exemption hid an arbitrary inert event")
    story_source = open(os.path.join(
        ROOT, "scenes", "StoryMode.gd"), encoding="utf-8").read()
    broken_story = story_source.replace(
        "GameState.record_chapter5_causal_choice(",
        "GameState.record_removed_chapter5_causal_choice(")
    broken_wired = _chapter5_causal_direct_receipt_owned_ids(
        story_source=broken_story)
    if broken_wired:
        raise AssertionError("missing StoryMode receipt binding remained exempt")
    if _inert_event_ids(rows, direct_receipt_owned=broken_wired) != [
            event_id, "arbitrary_hidden_inert"]:
        raise AssertionError("removed binding did not make the owned root inert")
    general_event_id = sorted(general_wired)[0]
    general_rows = [{
        "id": general_event_id,
        "choices": [{"text": "a"}, {"text": "b"}],
    }]
    if _inert_event_ids(
            general_rows, direct_receipt_owned=general_wired):
        raise AssertionError("general finale owned root remained inert")
    system_source = open(os.path.join(
        ROOT, "systems", "Chapter5FinaleRoute.gd"), encoding="utf-8").read()
    broken_system = system_source.replace(
        "const GENERAL_OWNED_EVENT_IDS:",
        "const REMOVED_GENERAL_OWNED_EVENT_IDS:")
    broken_general = _chapter5_general_finale_direct_receipt_owned_ids(
        system_source=broken_system)
    if broken_general or _inert_event_ids(
            general_rows, direct_receipt_owned=broken_general) != [general_event_id]:
        raise AssertionError("removed general owned-ID binding remained exempt")
    general_source_reads = _chapter5_general_finale_source_flag_reads()
    if len(general_source_reads) != 6:
        raise AssertionError("general prefix-index source reads were not recognized")
    game_source = open(os.path.join(
        ROOT, "autoloads", "GameState.gd"), encoding="utf-8").read()
    missing_magnet = game_source.replace("event_entry.last_coin =", "event_entry.removed_last_coin =")
    if _last_coin_direct_receipt_owned_ids(state=missing_magnet):
        raise AssertionError("magnet without a receipt writer remained exempt")
    broken_game = game_source.replace(
        '"chapter5_general_debt_memory_reconnect_"',
        '"removed_chapter5_general_debt_memory_reconnect_"')
    if _chapter5_general_finale_source_flag_reads(game_source=broken_game):
        raise AssertionError("missing general prefix reader remained exempt")
    stale_blocker_reads = _chapter5_general_finale_stale_blocker_flag_reads()
    if len(stale_blocker_reads) != 5:
        raise AssertionError("general stale-run blocker reads were not recognized")
    broken_stale_game = game_source.replace(
        '"chapter5_general_father_legacy_"',
        '"removed_chapter5_general_father_legacy_"')
    if _chapter5_general_finale_stale_blocker_flag_reads(
            game_source=broken_stale_game):
        raise AssertionError("missing general stale-run blocker remained exempt")
    compatibility_reads = _chapter5_general_finale_compatibility_flag_reads()
    if len(compatibility_reads) != 9:
        raise AssertionError("general compatibility mirrors were not recognized")
    compatibility_ledger = json.load(open(os.path.join(
        ROOT, "content", "meta", "chapter5_general_finale_ledger.json"),
        encoding="utf-8"))
    broken_compatibility_ledger = dict(compatibility_ledger)
    broken_compatibility_ledger["ledger_id"] = "removed_general_finale"
    if _chapter5_general_finale_compatibility_flag_reads(
            ledger=broken_compatibility_ledger):
        raise AssertionError("invalid general ledger kept compatibility exemption")
    legacy_reader = (
        "content/events/callback_events_51.json "
        "[callback_startup_collab_echo]"
    )
    if not _legacy_save_only_flag_reader_allowed(
            "startup_collab_joined", [legacy_reader]):
        raise AssertionError("exact legacy-save-only reader was not recognized")
    if _legacy_save_only_flag_reader_allowed(
            "startup_collab_joined", [legacy_reader, "extra [reader]"]):
        raise AssertionError("extra legacy flag reader remained exempt")
    if _legacy_save_only_flag_reader_allowed(
            "arbitrary_missing_flag", [legacy_reader]):
        raise AssertionError("arbitrary producerless flag remained exempt")
    print("AUDIT_CHAPTER5_DIRECT_WIRING_SELF_TEST_OK cases=17")

# ══════════════════════════════════════════════════════════════
# 8) EN/KR 조건 일치 검사 — events_en/ 파일의 conditions가
#    KR 원본과 다를 경우 WARNING. (수동 번역 시 조건 불일치 회귀 방지)
# ══════════════════════════════════════════════════════════════
def check_en_conditions():
    """EN overlay 파일이 KR 조건을 실제로 덮어씌우는 경우만 검출한다.
    EN에 "conditions" 키 자체가 없으면 KR 조건이 그대로 유지돼 안전하므로 무시."""
    kr_dir = os.path.join(ROOT, "content", "events")
    en_dir = os.path.join(ROOT, "content", "events_en")
    if not os.path.isdir(en_dir):
        return

    for en_path in glob.glob(os.path.join(en_dir, "*.json")):
        fname = os.path.basename(en_path)
        kr_path = os.path.join(kr_dir, fname)
        if not os.path.exists(kr_path):
            continue
        try:
            kr_list = json.load(open(kr_path, encoding="utf-8"))
            en_list = json.load(open(en_path, encoding="utf-8"))
        except Exception:
            continue
        kr_map = {e["id"]: e for e in kr_list if isinstance(e, dict) and "id" in e}
        en_map = {e["id"]: e for e in en_list if isinstance(e, dict) and "id" in e}
        for eid, en_ev in en_map.items():
            if eid not in kr_map:
                continue
            if "conditions" not in en_ev:
                continue  # EN에 조건 키 없음 → KR 조건 유지, 안전
            kr_cond = kr_map[eid].get("conditions", {})
            en_cond = en_ev["conditions"]
            if kr_cond != en_cond:
                warn('EN/KR 조건 불일치 [%s] %s\n    KR: %s\n    EN: %s'
                     % (fname, eid, kr_cond, en_cond))

# ══════════════════════════════════════════════════════════════
# 9) 영어 콘텐츠 한글 문자 금지 — 영어 플레이 중 한글 노출 회귀 방지
# ══════════════════════════════════════════════════════════════
def check_en_content_no_hangul():
    targets = []
    en_dir = os.path.join(ROOT, "content", "events_en")
    if os.path.isdir(en_dir):
        targets.extend(sorted(glob.glob(os.path.join(en_dir, "*.json"))))
    endings_en = os.path.join(ROOT, "content", "endings_en.json")
    if os.path.exists(endings_en):
        targets.append(endings_en)

    bad = []
    hangul_re = re.compile(r"[가-힣]")
    for path in targets:
        try:
            with open(path, encoding="utf-8") as f:
                for lineno, line in enumerate(f, 1):
                    if hangul_re.search(line):
                        bad.append("%s:%d: %s" % (rel(path), lineno, line.strip()[:160]))
                        break
        except Exception as e:
            err("영어 콘텐츠 한글 검사 실패 [%s]: %s" % (rel(path), e))

    if bad:
        err("영어 콘텐츠에 한글 문자가 남아 있습니다. 영어판은 로마자/영문 설명만 사용하세요.\n    "
            + "\n    ".join(bad[:20])
            + ("\n    ... 외 %d건" % (len(bad) - 20) if len(bad) > 20 else ""))

# ══════════════════════════════════════════════════════════════
# ══════════════════════════════════════════════════════════════
# 13) 발견 레이어 무결성 — 단서/생각정리(clues.json/thoughts.json)
#     이벤트가 주는 clue id·생각의 required_clues·unlock_event가
#     실제로 정의돼 있는지 대조 (← 오타로 조용히 죽는 추론 경로 방지)
# ══════════════════════════════════════════════════════════════
def check_clues_thoughts():
    cp = os.path.join(ROOT, "content", "meta", "clues.json")
    tp = os.path.join(ROOT, "content", "meta", "thoughts.json")
    if not os.path.exists(cp) or not os.path.exists(tp):
        return
    try:
        clue_rows = json.load(open(cp, encoding="utf-8"))
        thought_rows = json.load(open(tp, encoding="utf-8"))
    except Exception as e:
        err("clues.json/thoughts.json 파싱 실패: %s" % e)
        return
    clue_ids = set()
    for c in clue_rows:
        cid = c.get("id", "")
        if cid in clue_ids:
            err("clues.json 중복 id: %s" % cid)
        clue_ids.add(cid)
    # 이벤트가 주는 clue id가 실제로 존재하는지
    for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(p)
        except Exception:
            continue
        for e in evs:
            if not isinstance(e, dict):
                continue
            for ch in e.get("choices", []) or []:
                for cid in ch.get("clues", []) or []:
                    if str(cid) not in clue_ids:
                        err("%s [%s] 없는 단서 id 부여: %s (clues.json에 없음)"
                            % (rel(p), e.get("id", "?"), cid))
    # 생각의 required_clues / unlock_event 검증
    thought_ids = set()
    for t in thought_rows:
        tid = t.get("id", "")
        if tid in thought_ids:
            err("thoughts.json 중복 id: %s" % tid)
        thought_ids.add(tid)
        for req in t.get("required_clues", []) or []:
            if str(req) not in clue_ids:
                err("thoughts.json [%s] 없는 required_clue: %s" % (tid, req))
        ue = (t.get("on_complete", {}) or {}).get("unlock_event")
        if ue and not DataRegistry_has_event(ue):
            err("thoughts.json [%s] unlock_event 없는 이벤트: %s" % (tid, ue))

_ALL_EVENT_IDS = None
def DataRegistry_has_event(eid):
    global _ALL_EVENT_IDS
    if _ALL_EVENT_IDS is None:
        _ALL_EVENT_IDS = set()
        for p in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
            try:
                for e in load_events(p):
                    if isinstance(e, dict) and e.get("id"):
                        _ALL_EVENT_IDS.add(e["id"])
            except Exception:
                pass
    return eid in _ALL_EVENT_IDS

def check_dik_shadowing():
    """description_if_known 섀도잉 — 첫 매치 키가 뒤 키를 영원히 가리는 죽은 변주 검출.
    ① 앞 키가 이벤트 트리거 필수 플래그(conditions.flag)면 항상 매치 → 뒤 키 전부 사망.
    ② 뒤 키의 모든 세터 선택지가 앞 키도 함께 set(부분집합)이면 뒤 키 완전 섀도잉.
    (2026-07-02 도입 시점에 denied_sangchul_mirror 죽은 변주 1건 검출·수정)"""
    setters = {}
    dik_owners = []  # (owner_label, dik_dict, trigger_flag)
    for f in glob.glob(os.path.join(ROOT, "content", "events", "*.json")):
        try:
            evs = load_events(f)
        except Exception:
            continue
        for e in evs:
            if not isinstance(e, dict):
                continue
            for ci, c in enumerate(e.get("choices", []) or []):
                for fl in (c.get("flags") or []):
                    setters.setdefault(fl, set()).add((e.get("id"), ci))
            dik = e.get("description_if_known")
            if isinstance(dik, dict) and len(dik) >= 2:
                dik_owners.append(("event:" + str(e.get("id")), dik,
                                   (e.get("conditions") or {}).get("flag")))
            memory_dik = e.get("description_memory_if_known")
            if isinstance(memory_dik, dict) and len(memory_dik) >= 2:
                dik_owners.append(("event-memory:" + str(e.get("id")), memory_dik,
                                   (e.get("conditions") or {}).get("flag")))
    try:
        for e in json.load(open(os.path.join(ROOT, "content", "endings.json"), encoding="utf-8")):
            dik = e.get("description_if_known") if isinstance(e, dict) else None
            if isinstance(dik, dict) and len(dik) >= 2:
                dik_owners.append(("ending:" + str(e.get("id")), dik, None))
    except Exception:
        pass
    for owner, dik, trig in dik_owners:
        keys = list(dik.keys())
        for i, late in enumerate(keys):
            late_flags = set(_known_condition_flags(late))
            for early in keys[:i]:
                early_flags = set(_known_condition_flags(early))
                trigger_flags = set(_known_condition_flags(trig))
                if trigger_flags and early_flags and early_flags.issubset(trigger_flags):
                    errors.append("dik 섀도잉: %s의 '%s'는 트리거 필수 키 '%s' 뒤라 영원히 발화 불가 — 앞으로 이동할 것" % (owner, late, early))
                elif early_flags and early_flags.issubset(late_flags):
                    errors.append("dik 섀도잉: %s의 복합 조건 '%s'는 더 넓은 선행 조건 '%s' 뒤라 발화 불가 — 구체 키를 앞으로" % (owner, late, early))
                elif len(late_flags) == 1 and len(early_flags) == 1:
                    late_flag = next(iter(late_flags))
                    early_flag = next(iter(early_flags))
                    ls, es = setters.get(late_flag, set()), setters.get(early_flag, set())
                    if ls and ls.issubset(es):
                        errors.append("dik 섀도잉: %s의 '%s'는 '%s'와 항상 함께 set되는데 뒤 순서라 발화 불가 — 구체 키를 앞으로" % (owner, late, early))

def main():
    print(C.BOLD + "═══ 강남드림 정적 감사 ═══" + C.Z)
    lifecycle = audit_author_only(ROOT)
    for message in lifecycle.errors:
        err("author-only lifecycle: %s" % message)
    check_gdscript()
    check_deprecated()
    check_events()
    check_romance_visual_manifest()
    check_flags()
    check_serialize()
    check_event_registry_coverage()
    check_event_keys()
    check_cast_stages()
    check_cast_visual_years()
    check_dead_arc_events(lifecycle.exempt_ids)
    check_dead_cast_branches()
    check_structural_debt(lifecycle.exempt_ids)
    check_dik_shadowing()
    check_en_conditions()
    check_en_content_no_hangul()
    check_clues_thoughts()

    if errors:
        print("\n" + C.R + C.BOLD + "● ERROR (%d)" % len(errors) + C.Z)
        for m in errors:
            print(C.R + "  ✗ " + C.Z + m)
    if warns:
        print("\n" + C.Y + C.BOLD + "● WARNING (%d)" % len(warns) + C.Z)
        for m in warns:
            print(C.Y + "  ! " + C.Z + m)
    if not errors and not warns:
        print(C.G + "\n✓ 모순 없음 — 깨끗합니다." + C.Z)

    print()
    print("요약: %sERROR %d%s, %sWARNING %d%s"
          % (C.R, len(errors), C.Z, C.Y, len(warns), C.Z))
    sys.exit(1 if errors else 0)

if __name__ == "__main__":
    if "--self-test-chapter5-direct-wiring" in sys.argv:
        try:
            _self_test_chapter5_direct_wiring()
        except AssertionError as exc:
            print("AUDIT_CHAPTER5_DIRECT_WIRING_SELF_TEST_FAIL %s" % exc)
            sys.exit(1)
    else:
        main()
