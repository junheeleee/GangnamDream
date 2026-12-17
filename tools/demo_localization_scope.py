#!/usr/bin/env python3
"""Lock the exact player-visible localization surface of the 24-week V2 demo.

Prepared languages are intentionally allowed to be incomplete.  The default
mode validates source reachability, runtime routing, hidden-language state, and
every target row that already exists; ``--strict`` additionally requires full
coverage of the demo-only surface.  It never treats the 24-week CTA as a retail
ending and never expands the wave into weeks 25-240.
"""

from __future__ import annotations

import argparse
import copy
import hashlib
import json
import re
import subprocess
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Iterable


ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT / "tools"
if str(TOOLS) not in sys.path:
    sys.path.insert(0, str(TOOLS))

import i18n_coverage_check as coverage  # noqa: E402
import release_content_inventory as release_inventory  # noqa: E402


MANIFEST_PATH = ROOT / "content/meta/demo_localization_scope.json"
RELEASE_LEDGER_PATH = ROOT / "content/meta/release_content_inventory.json"
DEMO_CONTRACT_PATH = ROOT / "content/meta/demo_core_loop_v2.json"
OPENING_PATH = ROOT / "scenes/OpeningCinematic.gd"
TUTORIAL_PATH = ROOT / "scenes/TutorialOverlay.gd"
IMAGE_REGISTRY_PATH = ROOT / "autoloads/ImageRegistry.gd"
LOCALE_MANAGER_PATH = ROOT / "autoloads/LocaleManager.gd"
PREPARED_LANGUAGES = ("ja", "zh-CN", "zh-TW")

GD_SUFFIX_PAIR = re.compile(
    r'"(?P<stem>[A-Za-z_][A-Za-z0-9_]*)"\s*:\s*'
    r'(?P<ko>"(?:\\.|[^"\\])*")\s*,\s*'
    r'"(?P=stem)_en"\s*:\s*(?P<en>"(?:\\.|[^"\\])*")',
    re.DOTALL,
)
GD_T_ET_PAIR = re.compile(
    r'"t"\s*:\s*(?P<ko>"(?:\\.|[^"\\])*")\s*,\s*'
    r'"et"\s*:\s*(?P<en>"(?:\\.|[^"\\])*")',
    re.DOTALL,
)
# Only constants reachable through a legal 24-week V2 action belong here.
# Aruba's legacy SCENARIOS_* card mode and MainGame's legacy AP pools are not
# reachable while V2 owns the demo, so including them would make the manifest
# broader than the product being reviewed.
DEMO_GD_PAIR_BLOCKS: tuple[tuple[str, str, str], ...] = (
    ("scenes/ArubaGame.gd", "CUSTOMER_TYPES", "suffix"),
    ("scenes/ArubaGame.gd", "DEL_ORDERS_DATA", "suffix"),
    ("scenes/JobHuntMiniGame.gd", "RESUME_QUESTION_POOL", "suffix"),
    ("scenes/JobHuntMiniGame.gd", "INTERVIEW_QUESTION_POOL", "suffix"),
    (
        "scenes/MainGame.gd",
        "SIDE_JOB_VIGNETTES_CONVENIENCE",
        "t_et",
    ),
)
DEMO_ACTIVITY_BUNDLE_ACTIONS: dict[str, str] = {
    "m1_convenience_trial_shift": "side_shift",
    "m2_rain_delivery_shift": "side_shift",
    "m1_youth_center_resume_clinic": "resume",
    "m2_youth_center_mock_interview": "interview",
}

EVENT_TEXT_FIELDS = (
    "title",
    "description",
    "description_orthodox",
    "description_unorthodox",
    "description_low_mental",
    "description_long_gosiwon",
)
EVENT_DICT_FIELDS = (
    "description_if_known",
    "description_memory_if_known",
    "description_if_moral",
)
CHOICE_TEXT_FIELDS = ("text", "result_text", "bridge_summary", "foreshadow")
CHOICE_DICT_FIELDS = ("text_if_moral",)
HANGUL = re.compile(r"[\u1100-\u11ff\u3130-\u318f\uac00-\ud7a3]")
PLACEHOLDER = re.compile(
    r"\{[^{}]+\}|%(?:\d+\$)?[-+#0 .\d]*[a-zA-Z]|"
    r"\[/?(?:b|i|u|s|center|right|fill|color(?:=[^\]]+)?|font(?:=[^\]]+)?|"
    r"font_size(?:=[^\]]+)?|url(?:=[^\]]+)?|img(?:=[^\]]+)?)]"
)
OPENING_LITERAL = re.compile(
    r'"(?P<stem>title|body)_(?P<lang>ko|en)"\s*:\s*'
    r'(?P<literal>"(?:\\.|[^"\\])*")'
)

ROUTE_FUNCTIONS: dict[str, tuple[str, ...]] = {
    "scenes/MainGame.gd": (
        "_core_loop_v2_present_pre_bundle_declines",
        "_core_loop_v2_localized",
        "_core_loop_v2_final_decline_messages",
        "_localized_pair",
        "_on_aruba_closed",
    ),
    "scenes/ArubaGame.gd": ("_loc",),
    "scenes/JobHuntMiniGame.gd": ("_loc",),
    "scenes/CoreLoopPlanner.gd": (
        "_rebuild",
        "_build_record_surface",
        "_localized",
    ),
    "scenes/CommunicationPhone.gd": ("_optional_phone_copy", "_localized"),
    "scenes/OpeningCinematic.gd": ("_localized",),
    "scenes/TutorialOverlay.gd": ("_localized_slide",),
    "scenes/StartMenu.gd": (
        "_theme_text",
        "_difficulty_text",
        "_format_start_money",
        "_title_wordmark",
        "_notice_localized",
    ),
    "scenes/StoryMode.gd": (
        "_story_money",
        "_stat_display_name",
    ),
    "systems/DemoCoreLoopV2.gd": ("_first_bill_localized_player_name",),
    "autoloads/GameState.gd": ("get_date_string", "get_job_display_name"),
    "autoloads/ImageRegistry.gd": ("get_person_info",),
}

ROUTE_REQUIRED_FRAGMENTS: dict[tuple[str, str], str] = {
    ("scenes/MainGame.gd", "_localized_pair"): (
        "return LocaleManager.ui(korean, english)"
    ),
    ("scenes/MainGame.gd", "_on_aruba_closed"): (
        "mood = _localized_pair(_sj_v)"
    ),
    ("scenes/ArubaGame.gd", "_loc"): (
        "return LocaleManager.ui(korean, english)"
    ),
    ("scenes/JobHuntMiniGame.gd", "_loc"): (
        "return LocaleManager.ui(korean, english)"
    ),
    ("scenes/TutorialOverlay.gd", "_localized_slide"): (
        "LocaleManager.ui(body_ko, body_en)"
    ),
}


@dataclass(frozen=True)
class TextLeaf:
    event_id: str
    tokens: tuple[Any, ...]
    source: str
    owner: str

    @property
    def path(self) -> str:
        parts: list[str] = [self.event_id]
        for token in self.tokens:
            parts.append(f"[{token}]" if isinstance(token, int) else str(token))
        return "::".join(parts)


@dataclass(frozen=True)
class Pair:
    source_id: str
    korean: str
    english: str


def read_json(path: Path) -> Any:
    with path.open(encoding="utf-8") as handle:
        return json.load(handle)


def sha_rows(rows: Iterable[str]) -> str:
    return hashlib.sha256("\n".join(rows).encode("utf-8")).hexdigest()


def _add_leaf(
    leaves: list[TextLeaf], event_id: str, tokens: tuple[Any, ...],
    value: Any, owner: str,
) -> None:
    if isinstance(value, str) and value.strip():
        leaves.append(TextLeaf(event_id, tokens, value, owner))


def event_text_leaves(
    event_ids: Iterable[str], events: dict[str, dict[str, Any]],
    owners: dict[str, str],
) -> list[TextLeaf]:
    leaves: list[TextLeaf] = []
    for event_id in sorted(event_ids):
        event = events[event_id]
        owner = owners[event_id]
        for field in EVENT_TEXT_FIELDS:
            _add_leaf(leaves, event_id, (field,), event.get(field), owner)
        for field in EVENT_DICT_FIELDS:
            value = event.get(field)
            if isinstance(value, dict):
                for variant in sorted(value):
                    _add_leaf(
                        leaves, event_id, (field, str(variant)),
                        value[variant], owner,
                    )
        choices = event.get("choices", [])
        if not isinstance(choices, list):
            continue
        for index, raw_choice in enumerate(choices):
            if not isinstance(raw_choice, dict):
                continue
            for field in CHOICE_TEXT_FIELDS:
                _add_leaf(
                    leaves, event_id, ("choices", index, field),
                    raw_choice.get(field), owner,
                )
            for field in CHOICE_DICT_FIELDS:
                value = raw_choice.get(field)
                if isinstance(value, dict):
                    for variant in sorted(value):
                        _add_leaf(
                            leaves,
                            event_id,
                            ("choices", index, field, str(variant)),
                            value[variant],
                            owner,
                        )
    return leaves


def collect_json_suffix_pairs(value: Any, path: str = "$") -> tuple[list[Pair], list[str]]:
    pairs: list[Pair] = []
    errors: list[str] = []
    if isinstance(value, dict):
        ko_stems = {
            key[:-3] for key, child in value.items()
            if key.endswith("_ko") and isinstance(child, str)
        }
        en_stems = {
            key[:-3] for key, child in value.items()
            if key.endswith("_en") and isinstance(child, str)
        }
        for stem in sorted(ko_stems | en_stems):
            ko_value = value.get(f"{stem}_ko")
            en_value = value.get(f"{stem}_en")
            source_id = f"{path}.{stem}"
            if not isinstance(ko_value, str) or not ko_value.strip():
                errors.append(f"{source_id}: missing/non-string Korean pair value")
                continue
            if not isinstance(en_value, str) or not en_value.strip():
                errors.append(f"{source_id}: missing/non-string English pair value")
                continue
            pairs.append(Pair(source_id, ko_value, en_value))
        for key, child in value.items():
            child_pairs, child_errors = collect_json_suffix_pairs(
                child, f"{path}.{key}"
            )
            pairs.extend(child_pairs)
            errors.extend(child_errors)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            child_pairs, child_errors = collect_json_suffix_pairs(
                child, f"{path}[{index}]"
            )
            pairs.extend(child_pairs)
            errors.extend(child_errors)
    return pairs, errors


def collect_json_inline_pairs(
    value: Any, path: str = "$",
) -> tuple[list[Pair], list[str]]:
    """Collect runtime dictionaries authored as sibling ``ko``/``en`` values.

    The demo contract mostly uses ``*_ko``/``*_en`` siblings, but the first-bill
    finale keeps its state-indexed copy in ``{\"ko\": ..., \"en\": ...}``
    dictionaries.  Both shapes reach the same localized runtime lookup and must
    therefore belong to the same exact demo surface.
    """
    pairs: list[Pair] = []
    errors: list[str] = []
    if isinstance(value, dict):
        has_ko = "ko" in value
        has_en = "en" in value
        if has_ko or has_en:
            korean = value.get("ko")
            english = value.get("en")
            if not isinstance(korean, str) or not korean.strip():
                errors.append(f"{path}: missing/non-string Korean inline pair value")
            elif not isinstance(english, str) or not english.strip():
                errors.append(f"{path}: missing/non-string English inline pair value")
            else:
                pairs.append(Pair(path, korean, english))
        for key, child in value.items():
            child_pairs, child_errors = collect_json_inline_pairs(
                child, f"{path}.{key}"
            )
            pairs.extend(child_pairs)
            errors.extend(child_errors)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            child_pairs, child_errors = collect_json_inline_pairs(
                child, f"{path}[{index}]"
            )
            pairs.extend(child_pairs)
            errors.extend(child_errors)
    return pairs, errors


def collect_opening_pairs() -> tuple[list[Pair], list[str]]:
    text = OPENING_PATH.read_text(encoding="utf-8")
    values: dict[tuple[str, str], list[str]] = {}
    errors: list[str] = []
    for match in OPENING_LITERAL.finditer(text):
        try:
            decoded = json.loads(match.group("literal"))
        except json.JSONDecodeError as exc:
            errors.append(f"OpeningCinematic: invalid string literal ({exc})")
            continue
        values.setdefault((match.group("stem"), match.group("lang")), []).append(
            decoded
        )
    pairs: list[Pair] = []
    for stem in ("title", "body"):
        ko_values = values.get((stem, "ko"), [])
        en_values = values.get((stem, "en"), [])
        if len(ko_values) != len(en_values):
            errors.append(
                f"OpeningCinematic {stem}: ko/en count {len(ko_values)}/{len(en_values)}"
            )
            continue
        for index, (ko_value, en_value) in enumerate(zip(ko_values, en_values)):
            pairs.append(Pair(
                f"scenes/OpeningCinematic.gd::BEATS[{index}].{stem}",
                ko_value,
                en_value,
            ))
    return sorted(pairs, key=lambda row: row.source_id), errors


def _gd_call_body(source: str, open_paren: int) -> tuple[str, int]:
    """Return one balanced GDScript call body without evaluating code."""
    depth = 0
    in_string = False
    escaped = False
    for index in range(open_paren, len(source)):
        char = source[index]
        if in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            continue
        if char == '"':
            in_string = True
        elif char == "(":
            depth += 1
        elif char == ")":
            depth -= 1
            if depth == 0:
                return source[open_paren + 1:index], index + 1
    raise ValueError("unterminated _localized_slide call")


def _gd_call_args(body: str) -> list[str]:
    args: list[str] = []
    start = 0
    depth = 0
    in_string = False
    escaped = False
    for index, char in enumerate(body):
        if in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            continue
        if char == '"':
            in_string = True
        elif char in "([{":
            depth += 1
        elif char in ")]}":
            depth -= 1
        elif char == "," and depth == 0:
            args.append(body[start:index].strip())
            start = index + 1
    args.append(body[start:].strip())
    return args


def _gd_concat_string(expression: str) -> str:
    literal = re.compile(r'"(?:\\.|[^"\\])*"')
    values: list[str] = []
    cursor = 0
    residue: list[str] = []
    for match in literal.finditer(expression):
        residue.append(expression[cursor:match.start()])
        values.append(json.loads(match.group(0)))
        cursor = match.end()
    residue.append(expression[cursor:])
    if not values or re.sub(r"[\s+()]", "", "".join(residue)):
        raise ValueError("localized tutorial argument is not a literal concatenation")
    return "".join(values)


def collect_core_loop_tutorial_pairs() -> tuple[list[Pair], list[str]]:
    """Collect the mandatory three-slide first-planner explanation."""
    source = TUTORIAL_PATH.read_text(encoding="utf-8")
    block_match = re.search(
        r'(?ms)^\t\t"core_loop_v2":\s*\n(?P<body>.*?)^\t\t"main_game":\s*$',
        source,
    )
    if block_match is None:
        return [], ["TutorialOverlay: core_loop_v2 slide block not found"]
    block = block_match.group("body")
    pairs: list[Pair] = []
    errors: list[str] = []
    cursor = 0
    slide_index = 0
    needle = "_localized_slide("
    while True:
        call_start = block.find(needle, cursor)
        if call_start < 0:
            break
        open_paren = call_start + len(needle) - 1
        try:
            body, cursor = _gd_call_body(block, open_paren)
            args = _gd_call_args(body)
        except ValueError as exc:
            errors.append(f"TutorialOverlay core_loop_v2[{slide_index}]: {exc}")
            break
        if len(args) != 5:
            errors.append(
                "TutorialOverlay core_loop_v2[%d]: expected 5 arguments, got %d"
                % (slide_index, len(args))
            )
            slide_index += 1
            continue
        for field, ko_index, en_index in (
            ("title", 1, 2), ("body", 3, 4)
        ):
            try:
                korean = _gd_concat_string(args[ko_index])
                english = _gd_concat_string(args[en_index])
            except (ValueError, json.JSONDecodeError) as exc:
                errors.append(
                    f"TutorialOverlay core_loop_v2[{slide_index}].{field}: {exc}"
                )
                continue
            if not korean.strip() or not english.strip():
                errors.append(
                    f"TutorialOverlay core_loop_v2[{slide_index}].{field}: empty pair"
                )
                continue
            pairs.append(Pair(
                "scenes/TutorialOverlay.gd::core_loop_v2[%d].%s"
                % (slide_index, field),
                korean,
                english,
            ))
        slide_index += 1
    if slide_index != 3:
        errors.append(
            f"TutorialOverlay core_loop_v2: expected 3 slides, found {slide_index}"
        )
    return pairs, errors


def _gd_const_array_block(text: str, name: str) -> str:
    match = re.search(
        rf"(?ms)^const\s+{re.escape(name)}\s*(?::=|=)\s*\[\s*\n(.*?)^\]\s*$",
        text,
    )
    if match is None:
        raise ValueError(f"GDScript const array not found: {name}")
    return match.group(1)


def collect_demo_gd_pairs() -> tuple[list[Pair], list[str], dict[str, int]]:
    """Collect non-literal lookup pairs from reachable demo activities."""
    pairs: list[Pair] = []
    errors: list[str] = []
    owner_counts: dict[str, int] = {}
    for relative, const_name, pair_kind in DEMO_GD_PAIR_BLOCKS:
        path = ROOT / relative
        owner = f"{relative}::{const_name}"
        try:
            block = _gd_const_array_block(
                path.read_text(encoding="utf-8"), const_name
            )
        except ValueError as exc:
            errors.append(f"{relative}: {exc}")
            continue
        pattern = GD_SUFFIX_PAIR if pair_kind == "suffix" else GD_T_ET_PAIR
        matches = list(pattern.finditer(block))
        if not matches:
            errors.append(f"{owner}: no localized pairs found")
            continue
        owner_counts[owner] = len(matches)
        for index, match in enumerate(matches):
            stem = match.groupdict().get("stem") or "t"
            try:
                korean = json.loads(match.group("ko"))
                english = json.loads(match.group("en"))
            except json.JSONDecodeError as exc:
                errors.append(f"{owner}[{index}].{stem}: invalid literal ({exc})")
                continue
            if not korean.strip() or not english.strip():
                errors.append(f"{owner}[{index}].{stem}: empty pair value")
                continue
            pairs.append(Pair(
                f"{owner}[{index}].{stem}", korean, english
            ))
    return pairs, errors, owner_counts


def collect_event_runtime_pairs(
    event_ids: Iterable[str], events: dict[str, dict[str, Any]],
) -> list[Pair]:
    pairs: list[Pair] = []

    def walk(value: Any, path: str) -> None:
        if isinstance(value, dict):
            if isinstance(value.get("ko"), str) and isinstance(value.get("en"), str):
                pairs.append(Pair(path, value["ko"], value["en"]))
            for key, child in value.items():
                walk(child, f"{path}.{key}")
        elif isinstance(value, list):
            for index, child in enumerate(value):
                walk(child, f"{path}[{index}]")

    for event_id in sorted(event_ids):
        walk(events[event_id], f"event::{event_id}")
    return pairs


def _gd_const_block(text: str, name: str) -> str:
    match = re.search(
        rf"(?ms)^const\s+{re.escape(name)}\s*=\s*\{{\s*\n(.*?)^\}}\s*$",
        text,
    )
    if match is None:
        raise ValueError(f"ImageRegistry: const {name} not found")
    return match.group(1)


def _decode_gd_literal(raw: str) -> str:
    return json.loads(f'"{raw}"')


def collect_person_pairs(
    event_ids: Iterable[str], events: dict[str, dict[str, Any]],
) -> tuple[list[Pair], list[str]]:
    text = IMAGE_REGISTRY_PATH.read_text(encoding="utf-8")
    errors: list[str] = []
    try:
        info_block = _gd_const_block(text, "PERSON_INFO")
        en_block = _gd_const_block(text, "PERSON_NAMES_EN")
    except ValueError as exc:
        return [], [str(exc)]
    info = {
        key: _decode_gd_literal(name)
        for key, name in re.findall(
            r'^\s*"([^"]+)"\s*:\s*\{\s*"name"\s*:\s*"((?:\\.|[^"\\])*)"',
            info_block,
            re.MULTILINE,
        )
    }
    names_en = {
        key: _decode_gd_literal(name)
        for key, name in re.findall(
            r'^\s*"([^"]+)"\s*:\s*"((?:\\.|[^"\\])*)"',
            en_block,
            re.MULTILINE,
        )
    }
    portrait_ids: set[str] = set()

    def walk(value: Any) -> None:
        if isinstance(value, dict):
            for key, child in value.items():
                if key == "portrait" and isinstance(child, str) and child:
                    portrait_ids.add(child)
                walk(child)
        elif isinstance(value, list):
            for child in value:
                walk(child)

    for event_id in event_ids:
        walk(events[event_id])
    person_ids: set[str] = set()
    for portrait_id in portrait_ids:
        matches = [
            key for key in info
            if portrait_id == key or portrait_id.startswith(f"{key}_")
        ]
        if not matches:
            errors.append(f"demo portrait has no PERSON_INFO owner: {portrait_id}")
            continue
        person_ids.add(max(matches, key=len))
    pairs: list[Pair] = []
    for person_id in sorted(person_ids):
        ko_value = info.get(person_id, "")
        if person_id not in names_en:
            errors.append(f"PERSON_NAMES_EN missing demo person: {person_id}")
            continue
        en_value = names_en[person_id]
        if ko_value == "{name}" and en_value == "{name}":
            continue
        if not ko_value or not en_value:
            errors.append(f"PERSON_INFO {person_id}: empty ko/en name")
            continue
        pairs.append(Pair(
            f"autoloads/ImageRegistry.gd::PERSON_INFO.{person_id}",
            ko_value,
            en_value,
        ))
    return pairs, errors


def merge_pairs(pairs: Iterable[Pair]) -> tuple[dict[str, str], list[str]]:
    merged: dict[str, str] = {}
    errors: list[str] = []
    for pair in pairs:
        prior = merged.get(pair.korean)
        if prior is not None and prior != pair.english:
            errors.append(
                f"ambiguous Korean UI key {pair.korean!r}: {prior!r} != {pair.english!r}"
            )
        else:
            merged[pair.korean] = pair.english
    return merged, errors


def build_scope() -> tuple[dict[str, Any], dict[str, Any], list[str]]:
    errors: list[str] = []
    ledger = read_json(RELEASE_LEDGER_PATH)
    events, owners, _files = release_inventory.load_event_corpus(
        ROOT / "content/events"
    )
    week, prologue, chapter = release_inventory.v2_reachable_event_surfaces(
        ledger, events, errors
    )
    event_ids = sorted(week | prologue | chapter)
    leaves = event_text_leaves(event_ids, events, owners)

    demo_contract = read_json(DEMO_CONTRACT_PATH)
    demo_pairs, pair_errors = collect_json_suffix_pairs(demo_contract)
    demo_inline_pairs, inline_pair_errors = collect_json_inline_pairs(demo_contract)
    opening_pairs, opening_errors = collect_opening_pairs()
    tutorial_pairs, tutorial_errors = collect_core_loop_tutorial_pairs()
    event_pairs = collect_event_runtime_pairs(event_ids, events)
    person_pairs, person_errors = collect_person_pairs(event_ids, events)
    activity_pairs, activity_errors, activity_owner_counts = (
        collect_demo_gd_pairs()
    )
    all_pairs = sorted(
        demo_pairs + demo_inline_pairs + opening_pairs + event_pairs
        + tutorial_pairs + person_pairs + activity_pairs,
        key=lambda row: row.source_id,
    )
    merged_pairs, merge_errors = merge_pairs(all_pairs)
    errors.extend(
        pair_errors + inline_pair_errors + opening_errors + tutorial_errors
        + person_errors
        + activity_errors
        + merge_errors
    )

    owner_counts = Counter(owners[event_id] for event_id in event_ids)
    catalog_asset_ids = [
        str(row.get("id", ""))
        for row in read_json(ROOT / "content/assets.json")[:4]
    ]
    asset_rows = {
        str(row.get("id", "")): row
        for row in read_json(ROOT / "content/assets.json")
        if isinstance(row, dict)
    }
    catalog_sources = [
        f"{asset_id}\t{asset_rows.get(asset_id, {}).get('name', '')}"
        for asset_id in catalog_asset_ids
    ]

    observed = {
        "week_1_24_event_count": len(week),
        "week_1_24_event_ids_sha256": sha_rows(sorted(week)),
        "prologue_event_count": len(prologue),
        "prologue_event_ids_sha256": sha_rows(sorted(prologue)),
        "chapter_event_count": len(chapter),
        "chapter_event_ids_sha256": sha_rows(sorted(chapter)),
        "visible_event_count": len(event_ids),
        "visible_event_ids_sha256": sha_rows(event_ids),
        "event_text_count": len(leaves),
        "event_text_ko_chars": sum(len(leaf.source) for leaf in leaves),
        "event_text_sha256": sha_rows(
            f"{leaf.event_id}\0{leaf.path}\0{leaf.source}" for leaf in leaves
        ),
        "event_owner_counts": {
            owner: owner_counts[owner] for owner in sorted(owner_counts)
        },
        "demo_json_pair_occurrences": len(demo_pairs),
        "demo_json_unique_keys": len(merge_pairs(demo_pairs)[0]),
        "demo_json_pairs_sha256": sha_rows(
            f"{pair.source_id}\0{pair.korean}\0{pair.english}"
            for pair in sorted(demo_pairs, key=lambda row: row.source_id)
        ),
        "demo_inline_pair_occurrences": len(demo_inline_pairs),
        "demo_inline_pairs_sha256": sha_rows(
            f"{pair.source_id}\0{pair.korean}\0{pair.english}"
            for pair in sorted(demo_inline_pairs, key=lambda row: row.source_id)
        ),
        "opening_pair_occurrences": len(opening_pairs),
        "opening_pairs_sha256": sha_rows(
            f"{pair.source_id}\0{pair.korean}\0{pair.english}"
            for pair in opening_pairs
        ),
        "tutorial_pair_occurrences": len(tutorial_pairs),
        "tutorial_pairs_sha256": sha_rows(
            f"{pair.source_id}\0{pair.korean}\0{pair.english}"
            for pair in tutorial_pairs
        ),
        "event_runtime_pair_occurrences": len(event_pairs),
        "person_pair_occurrences": len(person_pairs),
        "activity_gd_pair_occurrences": len(activity_pairs),
        "activity_gd_pair_owner_counts": {
            owner: activity_owner_counts[owner]
            for owner in sorted(activity_owner_counts)
        },
        "activity_gd_pairs_sha256": sha_rows(
            f"{pair.source_id}\0{pair.korean}\0{pair.english}"
            for pair in activity_pairs
        ),
        "dynamic_pair_occurrences": len(all_pairs),
        "dynamic_unique_keys": len(merged_pairs),
        "dynamic_pairs_sha256": sha_rows(
            f"{pair.source_id}\0{pair.korean}\0{pair.english}"
            for pair in all_pairs
        ),
        "dynamic_unique_sha256": sha_rows(
            f"{korean}\0{merged_pairs[korean]}" for korean in sorted(merged_pairs)
        ),
        "demo_ending_count": 0,
        "catalog_asset_name_ids": catalog_asset_ids,
        "catalog_asset_names_sha256": sha_rows(catalog_sources),
        "receipt_only_event_ids": ["callback_escaped_dirty_trace"],
    }
    runtime = {
        "events": events,
        "owners": owners,
        "event_ids": event_ids,
        "leaves": leaves,
        "pairs": all_pairs,
        "merged_pairs": merged_pairs,
        "catalog_asset_ids": catalog_asset_ids,
        "catalog_asset_names": {
            asset_id: str(asset_rows.get(asset_id, {}).get("name", ""))
            for asset_id in catalog_asset_ids
        },
    }
    return observed, runtime, errors


def compare_contract(expected: Any, observed: Any, path: str = "source_contract") -> list[str]:
    errors: list[str] = []
    if isinstance(expected, dict):
        if not isinstance(observed, dict):
            return [f"{path}: expected object"]
        if set(expected) != set(observed):
            errors.append(
                f"{path}: keys differ missing={sorted(set(expected)-set(observed))} "
                f"extra={sorted(set(observed)-set(expected))}"
            )
        for key in sorted(set(expected) & set(observed)):
            errors.extend(compare_contract(expected[key], observed[key], f"{path}.{key}"))
        return errors
    if expected != observed:
        errors.append(f"{path}: observed {observed!r} != contract {expected!r}")
    return errors


CURRENT_CONTRACT_MANIFEST_SHA256 = "3c30eebc4d32689bdcbf20179b107e9745e5e965d00b18834e90d738ef3aea06"
# These are the approved current demo surfaces, not a seal on unrelated runtime,
# UI dictionaries, translation receipts, or validator implementation bytes.
CURRENT_GOSHIWON_ART = "assets/backgrounds/goshiwon_room.png"
CURRENT_GOSHIWON_SHA256 = "afd4fe596c859352eec3f67515174db958dd516537268ff66e7875419ca06c59"
CURRENT_CONTRACT_KO_PATH = "content/events/arc_events.json"
CURRENT_CONTRACT_TEXT_PINS = (
    (40767, "f6b2fc837269a7bba45dfe39a2ae2376381bee70f03c8656c1073cc74cc8d433"),
    (40769, "43ec49da45e09df4fff5a6dc1da61510bb7ea7f69e128953f3b9544ae880ffb2"),
    (41264, "6e4b8f4aee6e49bdec906072dcf14599552cb9e294c135ac7c3a3ca42512dbdc"),
    (41603, "55c4c06837c492bee6c900989895d777cf724cd1a2bdd82ebd7ccb75d357cc4f"),
    (39207, "c6049cf60ecf983e504ce66457982c0b7015098cd49b6e38316de7f41b607281"),
    (39204, "ecf855f3cb75f6bd854391fcd94aa46c1c7cb50936bc4828f05f294b47a1b446"),
    (38640, 'a13adfff6371f6505a27b7b3e1143da8af7339b4e13ce60be8eba9c8bf2554d4'),
    (38925, "c220302c09fcfb905032d7e7dacfd86c2f1ac404271d6ed382f42b14183ffc32"),
    # 2026-12-02 prologue causal facts (diagnosis, rent auto-debit), Claude text owner.
    (38961, "7107f3bd7c02ae0352dd56a821bd672d7b0c3ea486db75deeb8f6c0f2d9e0ae7"),
    # 2026-12-03 Hanbit calendar: January application, February interview (ORDER-843 I7), Claude text owner.
    (38961, "c40c9f3581923d55160b8528c74c5f2e2a063e85a64d3bd3e9d17e239eb4a82c"),
    # 2026-12-03 the W2-W8 Mapo interview is in January/February: heater, not air conditioner.
    (38961, "dccf9872b572bdf1d0a150dd65d3c01d9bdbf56da18918da6f0bf317c07d9438"),
    # 2026-12-03 deposit 1,000 + rent 55 named in the same chain: first month 1,055, not 1,070.
    (38961, "bc9ad6c1a45b88db58b788062e2a9ebc59466de9a9d605f31ce34a576912f683"),
    # 2026-12-05 playtest note 8: the first notebook is a new, cheapest one, so five years of wear can show.
    (38986, "d5cc246c81c59bf4ad9de48bd311e25c419295aca4aa3ea7789212940ea524be"),
    # ORDER-842: first cash and the first meeting at the counter.
    (39483, "e0ce8e166e7bbc9c7f737dd04a217a1c50de95b3e6e6fc7156d09af01f9ef5a6"),
    (39548, "b06ac17e7a35248bb2259b52ba5367e54c69c497f1ab4d262d61ca00a2885eed"),
    (39532, "d99b2a57ab4b8faf84a475c180123c0fd67f7da382df44ce21839f5119035b75"),
    (39700, '96d196f331c1d76da7ea011e01ba98dbce1ae1ad103e7c1cf54976785035751d'),
    # 2026-12-09 user note: narrator summary/aphorism endings removed from demo prose (Claude text owner).
    (39659, "3bc491860249c08eb085311f6fabd99429e189efd5b6f44d5d2280cc63bb876e"),
    # 2026-12-09 user note: durations in minutes are written as digits (20분, 30분).
    (39657, "f7d809041a864e9ca828814a32fc318aa6a5e4f175c1664788b30f31fe572fef"),
    # 2026-12-09 translationese pass: 그녀 -> the character's name (or dropped) in demo prose.
    (39653, "3e904963383b0bdd796f29ef67983226e7ef89009e9d7905d9cd9fd063fa9873"),
    # 2026-12-10 consistency ledger: the first Daeun night no longer claims short-term work runs without income.
    (39647, "214e92f2fe9f5c565ca68086295c146d1d9bbbd4ea9b331a57c58741814703c3"),
    # 2026-12-12: the phone turns silent on input, without a second time card.
    (39620, "befe8b8d9a9f44a54ec93090a537ad81a8b989227cee1e6896e81f744d09d505"),
    # 2026-12-16: include the two existing arc_temptation_01 choice epilogues.
    (39678, "e039a0e06d5d27cb14d564ad46132ed85eefd710f5e56a53f7db2bbc8c6297f3"),
    # Actual question, answer and first-month expenses in both apartment visits.
    (39500, "59afb40c06f35392456522e7cfc434e0be4da29fba0fe4c7b1a40a1297da5cc1"),
)
CURRENT_CONTRACT_EVENT_SEMANTICS_SHA256 = "4fc2e77e2bcf93327d9848dd37dfaafd676ac213530518edd40a6cee80105c0c"
# Keep the pre-829 presentation transitions explicit instead of blessing an
# unexplained whole-body jump.  The dd3 pin folds the independently
# reviewed ORDER-829 products fee80c2/f469d93/a5029fc/c9c938b/ad39a94/d31ad9b;
# P7 c7e173f and P6c dd3c62d did not move this Korean demo boundary.
CURRENT_CONTRACT_EVENT_SEMANTICS_PINS = (
    ("7ec060a6cc2d1d55fde8395a81b2a84c40862e69", CURRENT_CONTRACT_EVENT_SEMANTICS_SHA256),
    ("86c381fa63ed3f49c5b6c27f439b544266a1cb54", "298f2f90aea80684a69fe1a0f15ff21414e83a697f6ea38e11f5c2f1829fb6df"),
    ("699622cf0a09ec926fbe2501d27e16b8e03556e8", "95707ed0936076d3dc19d28c71597cdee1b1b4ddb1d30f9242eac82535cd4872"),
    ("dd3c62d53019dd05266be653bb9ef5b697f86b9c", "539269752a299232b19508fa7573fb65394cb22240da24d55885bb869baa7340"),
    ("ORDER-831", "7bc7ee8a4a8ff96c1a1b90f0bac1bd11193084a690b518efba38a4103f0b81fe"),
    # ORDER-830: only the crash and later reunion presentation changed
    # (761f1b3/d8224bb). The ORDER-831 text and pair pins stay current.
    ("ORDER-830 Jiyeon presentation", "58599da0dd097a7d38c289910779876d241d74801157565c2549152b7ac87f8f"),
    ("ORDER-829 opening direction", "cc5e4a6d92735ff55f422a554a89345f28e3aeea8f48d2976a30448de76489d0"),
    ("ORDER-829 clock notation", "903cea82f5b46b57fb6363bc660c70e8ad1a669e621710225ff654f7af0a727c"),
    ('ORDER-842 demo manuscript', '933a02125d2ac06c855b59546955ff1cdb33099cd74ce5f525592d4e1bbd299c'),
    ("ORDER-841 Daeun named in the Sunday call", "1fb0194b97b4b41539ed9cfe1e9f9eccf010443df3cf57f6a4e0111bc161a166"),
    ("2026-12-02 prologue causal facts", "e14eb79084a38ebd485dc96b2d8ea35626693daadb7c6775a3cd9d3262ee4d11"),
    ("ORDER-844 first repayment bank", "f7ec88a8d67c2e6e0f1d4f68202efb0b8c03f675d4f62ce8683f7f69d2be3b6e"),
    ("2026-12-03 Hanbit calendar months", "11f9d0734e27c619ec4e8f413d7a2fe17047be48a485d452a400a34e2341e82a"),
    ("2026-12-03 January interview heater", "2c6720771d4c331c0694599b205273f163a37003bd325d3f39ec065a26e2625c"),
    ("2026-12-03 Sangchul first month 1,055", "701efe576440e5e7fcd499f7e61999360d16d8d8c7af2638361db505e13c8507"),
    ("2026-12-03 Hanbit Distribution job title", "e7272b24ac81ab2633edebf8a4acc30c4c407d504196442432c0f53aee5b211f"),
    ("2026-12-05 new cheapest notebook", "ffa070d1f86d9a225bd96fadc13674119a77aeb0d8ae7ef51432b0499eb452a3"),
    ("ORDER-842 first cash and first meeting", "3c850534ddc28049b3a157da405101108c24486a15cecee4527a7a7b6b6a4342"),
    ("W8 shift or rest", "24795488d5f0ca89f7293b3d202860c7dd53b7e462f89af5f660c9b96af23b84"),
    ("W6 optional feed exit", "e299620c379e9ff1d53fc6907f2feac1009ce9935e8c5ef8f46b1766ec1869d4"),
    ('First-year choice continuity', '8e7dea9b4ba5b153b21489211241091b488cad76175f3818636521fb99380042'),
    ("2026-12-09 narrator summary sweep", "a04af3d1b002b4881a2fdb741a38d2c06bf4e818b56d7d348b20c5477b9ede32"),
    ("2026-12-09 minutes as digits", "67bc0def0b18a7bf6ad1fb06d35b60a5b172eb29aa9fefc57861b19c6cc4b318"),
    ("2026-12-09 names instead of 그녀", "ccb4701a22ee6eef8b7a6b12ee4564d5eb8d6f21851e6cb5e10eb810e9bd5b34"),
    ("2026-12-10 consistency ledger", "5a428020f31c2419fd9d58fb76afa0b775be97b553a3f74af40ff2767740cebb"),
    ("2026-12-12 opening phone handoff", "1e720fb3204608435e5e9c740765e6a240769cee9e1f92aba77b52127eb2e4fc"),
    ("2026-12-17 Sangchul conversation", "5f04e1bca7906f1cc8399f46a1904e302d89c2beca3d58b75fd6938c20faca28"),
)
CURRENT_CONTRACT_PAIR_PINS = (
    (
        "manifest",
        "04a2b4b8e81cc82596086eb00c752b8631371f8253d5ab233a3300e82374aa42",
        "c6fc4356fb7d4523da67c9012ddc84c9a81e093c53fdc01192681842642f37f9",
        "7bf0b1d04317d13ad78cbae022e9be4d6a7f2ddef6414cc6febb993088ed3bdf",
    ),
    (
        "dd3c62d53019dd05266be653bb9ef5b697f86b9c",
        "2f068e1e2a35c71e87b3448447b9e9944db355b891af173cccdfef6331b18d1b",
        "e0013d1746887c613429aa790aed32ef1379ac0eeec1b4eb405b7458c8c00419",
        "c661d991d4458512bbe5e8035cc182e5b762744e1d3a3dc29c19d205ac418555",
    ),
    (
        "ORDER-831",
        "722087bb45dc0dfb6c7b43ef745d1744c44f9bdface4b93788cbe239f4ce4bda",
        "6a5260dc7bbab322f290aaee2d344f7df214696a41158da5dfcb23c4d7a187f9",
        "4e4c1d504cfae881165c1b2ea7d15a3a3648d49ac5190177b102f72321863bb6",
    ),
    ('ORDER-842 June desk', '722087bb45dc0dfb6c7b43ef745d1744c44f9bdface4b93788cbe239f4ce4bda', '6a5260dc7bbab322f290aaee2d344f7df214696a41158da5dfcb23c4d7a187f9', '4e4c1d504cfae881165c1b2ea7d15a3a3648d49ac5190177b102f72321863bb6'),
    # 2026-12-03 English grant_job_display: Hanbit Distribution, matching the event prose.
    (
        "2026-12-03 Hanbit Distribution job title",
        "722087bb45dc0dfb6c7b43ef745d1744c44f9bdface4b93788cbe239f4ce4bda",
        "074401730b9bc11af8bc42d99b9fab2618cda049328aafb901c6b6934e4c7ba0",
        "d8f3054fee669ee4de06055ba5a78558aa8143e909a97190fd43cf875b7c4d3a",
    ),
    (
        "2026-12-16 opening won and triangle kimbap",
        "722087bb45dc0dfb6c7b43ef745d1744c44f9bdface4b93788cbe239f4ce4bda",
        "aab3c978b149a4e7dd2de31b7a27c2f6ce35e1592c952a58338895649f5fe674",
        "f39cca26332108c7189f414aee751d6cafd75f7a2a67140da47d9cd7b435d70c",
    ),
)
# These two subsets changed for the first time since the archived manifest.
CURRENT_CONTRACT_SCENE_PINS = {
    "opening_pairs_sha256": "a984b522213628544bde10f67b224c80fedd24115a1d34398377c48bd8bb7a87",
    "activity_gd_pairs_sha256": "cd3df6b50456566ff5e0761c571ae8ef9e117b78d227d1192584302a15a64062",
}
CURRENT_CONTRACT_SOURCE_FIELDS = (
    "event_text_ko_chars",
    "event_text_sha256",
    "demo_inline_pairs_sha256",
    "dynamic_pairs_sha256",
    "dynamic_unique_sha256",
)


def _contract_require(ok: bool, detail: str) -> None:
    if not ok:
        raise ValueError("Demo current source contract: " + detail)


def _contract_json(raw: bytes) -> Any:
    from full_game_localization import loads
    value = loads(raw.decode("utf-8"))
    json.dumps(value, ensure_ascii=False, allow_nan=False)
    return value


def _current_contract_proof() -> dict[str, Any]:
    manifest_raw = MANIFEST_PATH.read_bytes()
    manifest = _contract_json(manifest_raw)
    sources = {owner: (ROOT / owner).read_bytes()
               for owner in manifest["source_contract"]["event_owner_counts"]}
    return {"manifest": manifest_raw, "sources": sources,
            "goshiwon_sha256": hashlib.sha256((ROOT / CURRENT_GOSHIWON_ART).read_bytes()).hexdigest()}


def _current_contract_view(
    manifest: dict[str, Any], observed: dict[str, Any], runtime: dict[str, Any],
    proof: dict[str, Any],
) -> dict[str, Any]:
    """Protect the actual demo event semantics and text, independently of Git."""
    ordered = lambda value: json.dumps(value, ensure_ascii=False, allow_nan=False, separators=(",", ":"))
    _contract_require(hashlib.sha256(proof["manifest"]).hexdigest() == CURRENT_CONTRACT_MANIFEST_SHA256,
                      "demo manifest changed")
    _contract_require(proof["goshiwon_sha256"] == CURRENT_GOSHIWON_SHA256, "demo goshiwon artwork changed")
    sealed = _contract_json(proof["manifest"])
    _contract_require(ordered(manifest) == ordered(sealed), "submitted manifest is not bound to raw")
    expected = copy.deepcopy(sealed["source_contract"])
    stored_text_pin, current_text_pin = CURRENT_CONTRACT_TEXT_PINS[0], CURRENT_CONTRACT_TEXT_PINS[-1]
    stored_pair_pin, current_pair_pin = CURRENT_CONTRACT_PAIR_PINS[0], CURRENT_CONTRACT_PAIR_PINS[-1]
    _contract_require((expected["event_text_ko_chars"], expected["event_text_sha256"])
                      == stored_text_pin,
                      "stored demo text expectation changed")
    _contract_require(
        tuple(expected[field] for field in CURRENT_CONTRACT_SOURCE_FIELDS[2:])
        == stored_pair_pin[1:],
        "stored demo pair expectation changed",
    )
    _contract_require(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS[0][1]
                      == CURRENT_CONTRACT_EVENT_SEMANTICS_SHA256,
                      "historical demo semantics expectation changed")
    sources = proof["sources"]
    _contract_require(set(sources) == set(expected["event_owner_counts"]), "demo source owner population changed")
    disk_events, disk_owners = {}, {}
    for owner, raw in sources.items():
        payload = _contract_json(raw)
        rows = payload if isinstance(payload, list) else payload["events"]
        for row in rows:
            event_id = row["id"]
            _contract_require(event_id not in disk_events, "duplicate event identity")
            disk_events[event_id], disk_owners[event_id] = row, owner
    ids = runtime["event_ids"]
    _contract_require(isinstance(ids, list) and ids == sorted(set(ids)) and len(ids) == 72
                      and sha_rows(ids) == expected["visible_event_ids_sha256"], "demo event identity changed")
    for event_id in ids:
        _contract_require(runtime["owners"][event_id] == disk_owners[event_id]
                          and ordered(runtime["events"][event_id]) == ordered(disk_events[event_id]),
                          "runtime event is not bound to current raw " + event_id)
    semantics = sha_rows(
        f"{event_id}\0{disk_owners[event_id]}\0{ordered(disk_events[event_id])}" for event_id in ids)
    _contract_require(semantics == CURRENT_CONTRACT_EVENT_SEMANTICS_PINS[-1][1],
                      "protected demo event gameplay/text/condition order changed")
    leaves = event_text_leaves(ids, disk_events, disk_owners)
    _contract_require(len(leaves) == 472 and runtime["leaves"] == leaves, "demo leaf identity/order changed")
    leaf_hash = sha_rows(f"{leaf.event_id}\0{leaf.path}\0{leaf.source}" for leaf in leaves)
    _contract_require((sum(len(leaf.source) for leaf in leaves), leaf_hash) == current_text_pin,
                      "current demo text fingerprint changed")
    _contract_require(expected["event_text_count"] == 467, "stored demo leaf count changed")
    expected["event_text_count"] = 472
    expected.update(CURRENT_CONTRACT_SCENE_PINS)
    expected["event_text_ko_chars"], expected["event_text_sha256"] = current_text_pin
    for field, value in zip(CURRENT_CONTRACT_SOURCE_FIELDS[2:], current_pair_pin[1:]):
        expected[field] = value
    _contract_require(not compare_contract(expected, observed), "observed scope differs from approved demo")
    return expected


def current_source_contract(
    manifest: dict[str, Any], observed: dict[str, Any], runtime: dict[str, Any],
) -> tuple[dict[str, Any], list[str]]:
    """Exact current expectation; ordinary unrelated appends cannot alter it."""
    expected = copy.deepcopy(manifest.get("source_contract", {})) if isinstance(manifest, dict) else {}
    try:
        return _current_contract_view(manifest, observed, runtime, _current_contract_proof()), []
    except (OSError, ValueError, KeyError, TypeError, IndexError, AttributeError) as exc:
        return expected, ["Demo current expectation rejected: " + str(exc)]


def _value_at_tokens(value: Any, tokens: tuple[Any, ...]) -> Any:
    current = value
    for token in tokens:
        if isinstance(token, int):
            if not isinstance(current, list) or token >= len(current):
                return None
            current = current[token]
        else:
            if not isinstance(current, dict) or token not in current:
                return None
            current = current[token]
    return current


def _source_text_present(value: Any) -> bool:
    return isinstance(value, str) and bool(value.strip())


def event_overlay_topology_errors(
    lang: str,
    event_id: str,
    base: dict[str, Any],
    overlay: dict[str, Any],
) -> list[str]:
    """Require the target row to mirror only the source's text topology.

    Without this exact shape, an overlay can invent an optional variant or
    bridge summary that the Korean event never authored, and runtime merge will
    expose it even though leaf coverage never counted it.
    """
    errors: list[str] = []
    expected_event_keys = {"id"}
    for field in EVENT_TEXT_FIELDS:
        if _source_text_present(base.get(field)):
            expected_event_keys.add(field)
    for field in EVENT_DICT_FIELDS:
        source = base.get(field)
        if isinstance(source, dict) and any(
            _source_text_present(value) for value in source.values()
        ):
            expected_event_keys.add(field)
    base_choices = base.get("choices", [])
    if isinstance(base_choices, list) and base_choices:
        expected_event_keys.add("choices")

    actual_event_keys = set(overlay)
    if actual_event_keys != expected_event_keys:
        errors.append(
            f"{lang}:{event_id}: text topology mismatch "
            f"missing={sorted(expected_event_keys-actual_event_keys)} "
            f"extra={sorted(actual_event_keys-expected_event_keys)}"
        )
    if overlay.get("id") != event_id:
        errors.append(f"{lang}:{event_id}: overlay id mismatch")

    for field in EVENT_DICT_FIELDS:
        source = base.get(field)
        target = overlay.get(field)
        if not isinstance(source, dict) or not isinstance(target, dict):
            continue
        expected_variants = {
            str(key) for key, value in source.items()
            if _source_text_present(value)
        }
        if set(target) != expected_variants:
            errors.append(
                f"{lang}:{event_id}:{field}: text variants mismatch "
                f"missing={sorted(expected_variants-set(target))} "
                f"extra={sorted(set(target)-expected_variants)}"
            )

    target_choices = overlay.get("choices", [])
    if not isinstance(base_choices, list) or not isinstance(target_choices, list):
        return errors
    for index, base_choice in enumerate(base_choices):
        if index >= len(target_choices) or not isinstance(base_choice, dict) \
                or not isinstance(target_choices[index], dict):
            continue
        expected_choice_keys: set[str] = set()
        for field in CHOICE_TEXT_FIELDS:
            if _source_text_present(base_choice.get(field)):
                expected_choice_keys.add(field)
        for field in CHOICE_DICT_FIELDS:
            source = base_choice.get(field)
            if isinstance(source, dict) and any(
                _source_text_present(value) for value in source.values()
            ):
                expected_choice_keys.add(field)
        target_choice = target_choices[index]
        if set(target_choice) != expected_choice_keys:
            errors.append(
                f"{lang}:{event_id}:choice:{index}: text topology mismatch "
                f"missing={sorted(expected_choice_keys-set(target_choice))} "
                f"extra={sorted(set(target_choice)-expected_choice_keys)}"
            )
        for field in CHOICE_DICT_FIELDS:
            source = base_choice.get(field)
            target = target_choice.get(field)
            if not isinstance(source, dict) or not isinstance(target, dict):
                continue
            expected_variants = {
                str(key) for key, value in source.items()
                if _source_text_present(value)
            }
            if set(target) != expected_variants:
                errors.append(
                    f"{lang}:{event_id}:choice:{index}:{field}: variants mismatch"
                )
    return errors


def load_overlay_events(lang: str) -> tuple[dict[str, dict[str, Any]], list[str]]:
    errors: list[str] = []
    rows = coverage.load_event_directory(
        str(ROOT / "content" / f"events_{lang}"), errors
    )
    return rows, errors


def _common_target_errors(source: str, target: str) -> list[str]:
    errors: list[str] = []
    if HANGUL.search(target):
        errors.append("Hangul remains")
    if sorted(PLACEHOLDER.findall(source)) != sorted(PLACEHOLDER.findall(target)):
        errors.append("placeholder mismatch")
    if source.count("\n\n") != target.count("\n\n"):
        errors.append("paragraph mismatch")
    return errors


def _validate_target_text(lang: str, key: str, source: str, target: str) -> list[str]:
    errors = _common_target_errors(source, target)
    if lang in ("zh-CN", "zh-TW"):
        # ORDER-82 owns Chinese regional semantics.  Keep this demo collector
        # as the topology/coverage source while reusing the language-specific
        # script, won, number, terminology, and name gate for every existing
        # target row.
        import zh_translation_audit as zh_audit

        errors.extend(zh_audit.validate_text(lang, key, source, target))
        return list(dict.fromkeys(errors))
    if lang != "ja":
        return errors
    # Lazy import keeps the exact Japanese terminology gate reusable by the
    # demo-only translation collector without a module-import cycle.
    import ja_translation_audit as ja_audit
    from ja_translation_pipeline import Entry

    entry = Entry(key, source, f"24-week demo / {key}")
    ja_errors: list[str] = []
    ja_audit.check_text(entry, target, ja_errors)
    errors.extend(ja_errors)
    return list(dict.fromkeys(errors))


def language_coverage(
    lang: str, runtime: dict[str, Any], strict: bool,
) -> tuple[dict[str, int], list[str]]:
    errors: list[str] = []
    overlays, load_errors = load_overlay_events(lang)
    errors.extend(load_errors)
    base_events: dict[str, dict[str, Any]] = runtime["events"]
    event_ids: list[str] = runtime["event_ids"]
    leaves: list[TextLeaf] = runtime["leaves"]

    covered_events = 0
    covered_strings = 0
    for event_id in event_ids:
        overlay = overlays.get(event_id)
        if overlay is None:
            continue
        covered_events += 1
        structural_errors: list[str] = []
        coverage.validate_event(
            lang, event_id, base_events[event_id], overlay, structural_errors
        )
        base_choices = base_events[event_id].get("choices", [])
        target_choices = overlay.get("choices", [])
        if isinstance(base_choices, list) and isinstance(target_choices, list) \
                and len(base_choices) != len(target_choices):
            structural_errors.append(
                f"{lang}:{event_id}: choice count {len(target_choices)} != {len(base_choices)}"
            )
        structural_errors.extend(event_overlay_topology_errors(
            lang, event_id, base_events[event_id], overlay
        ))
        errors.extend(structural_errors)

    for leaf in leaves:
        overlay = overlays.get(leaf.event_id)
        if overlay is None:
            continue
        translated = _value_at_tokens(overlay, leaf.tokens)
        if not isinstance(translated, str):
            continue
        if not translated.strip():
            errors.append(f"{lang}:event::{leaf.path}: empty translation")
            continue
        covered_strings += 1
        for error in _validate_target_text(
            lang, f"event::{leaf.path}", leaf.source, translated
        ):
            errors.append(f"{lang}:event::{leaf.path}: {error}")

    ui_path = ROOT / "locale" / f"ui_{lang}.json"
    ui_table = read_json(ui_path) if ui_path.is_file() else {}
    if not isinstance(ui_table, dict):
        errors.append(f"{ui_path.relative_to(ROOT)}: expected object")
        ui_table = {}
    covered_dynamic = 0
    for korean, english in sorted(runtime["merged_pairs"].items()):
        translated = ui_table.get(korean)
        if not isinstance(translated, str):
            continue
        if not translated.strip():
            errors.append(f"{lang}:dynamic:{korean!r}: empty translation")
            continue
        covered_dynamic += 1
        for error in _validate_target_text(
            lang,
            f"ui::demo::{hashlib.sha1(korean.encode()).hexdigest()[:12]}",
            korean,
            translated,
        ):
            errors.append(f"{lang}:dynamic:{korean!r}: {error}")

    catalog_path = ROOT / "locale" / f"catalog_{lang}.json"
    catalog = read_json(catalog_path) if catalog_path.is_file() else {}
    assets = catalog.get("assets", {}) if isinstance(catalog, dict) else {}
    if not isinstance(assets, dict):
        errors.append(f"{catalog_path.relative_to(ROOT)}.assets: expected object")
        assets = {}
    covered_catalog = 0
    for asset_id in runtime["catalog_asset_ids"]:
        row = assets.get(asset_id)
        if not isinstance(row, dict) or not isinstance(row.get("name"), str):
            continue
        translated_name = row["name"]
        if not translated_name.strip():
            errors.append(f"{lang}:catalog:assets:{asset_id}: empty name")
            continue
        covered_catalog += 1
        source_name = runtime["catalog_asset_names"].get(asset_id, "")
        for error in _validate_target_text(
            lang, f"catalog::assets::{asset_id}::name", source_name,
            translated_name,
        ):
            errors.append(f"{lang}:catalog:assets:{asset_id}: {error}")

    totals = {
        "events": len(event_ids),
        "event_strings": len(leaves),
        "dynamic": len(runtime["merged_pairs"]),
        "catalog": len(runtime["catalog_asset_ids"]),
    }
    covered = {
        "events": covered_events,
        "event_strings": covered_strings,
        "dynamic": covered_dynamic,
        "catalog": covered_catalog,
    }
    if strict:
        for key, total in totals.items():
            if covered[key] != total:
                errors.append(
                    f"{lang}: strict {key} coverage {covered[key]}/{total}"
                )
    return {**covered, **{f"total_{key}": value for key, value in totals.items()}}, errors


def empty_chinese_event_coverage_fixture(
    runtime: dict[str, Any],
) -> tuple[dict[str, int], list[str]]:
    """Exercise strict empty coverage independently of installed translations."""
    from unittest.mock import patch

    with patch(f"{__name__}.load_overlay_events", return_value=({}, [])):
        return language_coverage("zh-CN", runtime, True)


def shipping_visibility_errors(codes: list[str]) -> list[str]:
    expected = ["ko", "en", *PREPARED_LANGUAGES]
    return [] if codes == expected else [f"built-in language menu {codes} != {expected}"]


def shipping_languages() -> list[str]:
    source = LOCALE_MANAGER_PATH.read_text(encoding="utf-8")
    match = re.search(
        r"SHIPPING_LANGUAGES[^=]*=\s*\[([^\]]*)\]", source
    )
    if match is None:
        return []
    return re.findall(r'"([^"]+)"', match.group(1))


def _route_block_errors(
    relative: str, function_name: str, block: str,
) -> tuple[list[str], int]:
    errors: list[str] = []
    found = block.count("LocaleManager.is_english()")
    found += len(re.findall(
        r"LocaleManager\.language\s*==\s*[\"']en[\"']", block
    ))
    if found:
        errors.append(
            f"{relative}:{function_name}: prepared locale uses is_english()"
        )
    required = ROUTE_REQUIRED_FRAGMENTS.get((relative, function_name), "")
    if required and required not in block:
        errors.append(
            f"{relative}:{function_name}: missing translated lookup route"
        )
    return errors, found


def activity_contract_errors(contract: dict[str, Any]) -> list[str]:
    """Prove that every extracted activity pool still has a legal V2 owner."""
    errors: list[str] = []
    bundles = contract.get("scene_bundles", {})
    months = contract.get("months", [])
    offered: set[str] = set()
    if isinstance(months, list):
        for month in months:
            if not isinstance(month, dict):
                continue
            raw_offers = month.get("offers", [])
            if isinstance(raw_offers, list):
                offered.update(str(value) for value in raw_offers)
    for bundle_id, action_id in DEMO_ACTIVITY_BUNDLE_ACTIONS.items():
        bundle = bundles.get(bundle_id) if isinstance(bundles, dict) else None
        if not isinstance(bundle, dict):
            errors.append(f"demo activity bundle missing: {bundle_id}")
            continue
        if str(bundle.get("action_id", "")) != action_id:
            errors.append(
                f"demo activity bundle {bundle_id}: action_id is not {action_id}"
            )
        if bundle_id not in offered:
            errors.append(f"demo activity bundle is not legally offered: {bundle_id}")

    main_path = ROOT / "scenes/MainGame.gd"
    try:
        dispatch = release_inventory.gd_function_block(
            main_path, "_core_loop_v2_begin_action_bundle"
        )
        side_shift = release_inventory.gd_function_block(
            main_path, "_core_loop_v2_open_side_shift"
        )
    except ValueError as exc:
        return errors + [str(exc)]
    for fragment in (
        '"side_shift":\n\t\t\t_core_loop_v2_open_side_shift(bundle_id)',
        '"resume":\n\t\t\t_ap_write_resume(true)',
        '"interview":\n\t\t\t_ap_interview_prep(true)',
    ):
        if fragment not in dispatch:
            errors.append(f"MainGame V2 activity dispatch missing: {fragment!r}")
    for fragment in (
        '"job_01" if bundle_id == "m1_convenience_trial_shift" else "job_02"',
        'if bundle_id == "m2_rain_delivery_shift"',
    ):
        if fragment not in side_shift:
            errors.append(f"MainGame V2 side-shift route missing: {fragment!r}")
    return errors


def route_errors() -> tuple[list[str], int]:
    errors: list[str] = []
    bypasses = 0
    for relative, functions in ROUTE_FUNCTIONS.items():
        path = ROOT / relative
        for function_name in functions:
            try:
                block = release_inventory.gd_function_block(path, function_name)
            except ValueError as exc:
                errors.append(str(exc))
                continue
            block_errors, found = _route_block_errors(
                relative, function_name, block
            )
            errors.extend(block_errors)
            bypasses += found
    planner = release_inventory.gd_function_block(
        ROOT / "scenes/CoreLoopPlanner.gd", "_rebuild"
    )
    if '_localized(_month_data, "title")' not in planner:
        errors.append("CoreLoopPlanner._rebuild: month title bypasses pair lookup")
    errors.extend(activity_contract_errors(read_json(DEMO_CONTRACT_PATH)))
    return errors, bypasses


def boundary_errors(event_ids: Iterable[str], manifest: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    event_set = set(event_ids)
    for event_id in manifest.get("receipt_only_event_ids", []):
        if event_id in event_set:
            errors.append(f"receipt-only event entered visible scope: {event_id}")
    if "v2_dirty_trace_initial_call" not in event_set:
        errors.append("visible dirty-trace replacement root is missing")
    return errors


def run_self_test(
    manifest: dict[str, Any], observed: dict[str, Any], runtime: dict[str, Any],
) -> list[str]:
    failures: list[str] = []
    cases = 0

    changed = copy.deepcopy(observed)
    changed["visible_event_count"] -= 1
    cases += 1
    if not compare_contract(manifest["source_contract"], changed):
        failures.append("event-count mutation was not rejected")

    changed = copy.deepcopy(observed)
    changed["dynamic_unique_keys"] -= 1
    cases += 1
    if not compare_contract(manifest["source_contract"], changed):
        failures.append("dynamic-key mutation was not rejected")

    inline_pairs, inline_errors = collect_json_inline_pairs({
        "first_bill": {"ko": "첫 청구서", "en": "The First Bill"}
    })
    cases += 1
    if inline_errors or len(inline_pairs) != 1:
        failures.append("inline ko/en pair was not collected exactly once")

    _broken_inline, broken_inline_errors = collect_json_inline_pairs({
        "first_bill": {"ko": "첫 청구서"}
    })
    cases += 1
    if not broken_inline_errors:
        failures.append("incomplete inline ko/en pair was not rejected")

    tutorial_pairs, tutorial_errors = collect_core_loop_tutorial_pairs()
    cases += 1
    if tutorial_errors or len(tutorial_pairs) != 6:
        failures.append("three-slide first-planner tutorial was not collected exactly")

    changed_ids = list(runtime["event_ids"]) + ["callback_escaped_dirty_trace"]
    cases += 1
    if not boundary_errors(changed_ids, manifest):
        failures.append("receipt-only foreground mutation was not rejected")

    # Both replies are independently visible. A missing row falls through to English.
    temptation_id = "arc_temptation_01"
    source = runtime["events"][temptation_id]
    target = {key: source[key] for key in ("id", "title", "description")}
    target["choices"] = [{k: row[k] for k in CHOICE_TEXT_FIELDS if k in row}
                         for row in source["choices"]]
    cases += 1
    if event_overlay_topology_errors("ja", temptation_id, source, target):
        failures.append("complete foreshadow fixture rejected")
    for index in (0, 1):
        missing = copy.deepcopy(target)
        del missing["choices"][index]["foreshadow"]
        cases += 1
        if not event_overlay_topology_errors("ja", temptation_id, source, missing):
            failures.append(f"missing choice {index} foreshadow accepted")

    base = runtime["events"]["story_prologue_goal"]
    overlay = copy.deepcopy(base)
    overlay["choices"].append(copy.deepcopy(overlay["choices"][0]))
    mutation_errors: list[str] = []
    coverage.validate_event("ja", "story_prologue_goal", base, overlay, mutation_errors)
    if len(overlay["choices"]) != len(base["choices"]):
        mutation_errors.append("choice count mismatch")
    cases += 1
    if not mutation_errors:
        failures.append("extra-choice mutation was not rejected")

    cases += 1
    if not shipping_visibility_errors(["ko", "en"]):
        failures.append("missing built-in languages were not rejected")

    overlays, overlay_errors = load_overlay_events("ja")
    source_event = runtime["events"]["story_prologue_goal"]
    target_event = copy.deepcopy(overlays.get("story_prologue_goal", {}))
    target_event["description_low_mental"] = "存在しない追加文"
    cases += 1
    if overlay_errors or not event_overlay_topology_errors(
        "ja", "story_prologue_goal", source_event, target_event
    ):
        failures.append("invented event-text topology was not rejected")

    cases += 1
    if not _validate_target_text("ja", "self-test-empty", "제목", ""):
        failures.append("empty existing Japanese target was not rejected")

    cases += 1
    if not _validate_target_text(
        "ja", "self-test-catalog", "한성전자", "x"
    ):
        failures.append("invalid Japanese catalog name was not rejected")

    cases += 1
    short_errors = _validate_target_text(
        "ja", "self-test-short-korean", "돈", "Money"
    )
    if not any("no Japanese glyphs" in error for error in short_errors):
        failures.append("short Korean source with English target was not rejected")

    aruba_block = release_inventory.gd_function_block(
        ROOT / "scenes/ArubaGame.gd", "_loc"
    )
    mutated_aruba = aruba_block.replace(
        "return LocaleManager.ui(korean, english)",
        "return english if LocaleManager.is_english() else korean",
    )
    cases += 1
    mutation_errors, _mutation_count = _route_block_errors(
        "scenes/ArubaGame.gd", "_loc", mutated_aruba
    )
    if not mutation_errors:
        failures.append("Aruba direct-English route mutation was not rejected")

    mutated_contract = copy.deepcopy(read_json(DEMO_CONTRACT_PATH))
    mutated_contract["scene_bundles"][
        "m1_youth_center_resume_clinic"
    ]["action_id"] = "rest"
    cases += 1
    if not activity_contract_errors(mutated_contract):
        failures.append("demo activity-owner mutation was not rejected")

    _zh_result, zh_errors = empty_chinese_event_coverage_fixture(runtime)
    cases += 1
    if any("strict is unavailable" in error for error in zh_errors):
        failures.append("Chinese strict mode still uses the pre-ORDER-82 refusal")
    if not any("strict events coverage" in error for error in zh_errors):
        failures.append("empty Chinese event coverage was not rejected by strict mode")

    cases += 1
    wrong_region = _validate_target_text(
        "zh-CN", "self-test-cn-script", "강남에서 목표는 30억원.",
        "在江南，目標是30億韓元。",
    )
    if not any("regional script mismatch" in error for error in wrong_region):
        failures.append("Traditional Chinese mutation passed the Simplified gate")

    if failures:
        return failures
    print(f"DEMO_I18N_SELF_TEST_OK cases={cases}")
    return []


def current_source_contract_self_test() -> tuple[list[str], int]:
    """Current demo mutations, with no old tool/Git/receipt history dependency."""
    failures, cases = [], 0

    def check(ok, label):
        nonlocal cases
        cases += 1
        if not ok:
            failures.append("Demo source boundary: " + label)

    manifest = read_json(MANIFEST_PATH)
    observed, runtime, scope_errors = build_scope()
    proof = _current_contract_proof()
    original_inputs = copy.deepcopy((manifest, observed, runtime, proof))
    expected, errors = current_source_contract(manifest, observed, runtime)
    check(not scope_errors and not errors and not compare_contract(expected, observed), "current positive")
    check((manifest, observed, runtime, proof) == original_inputs, "no input mutation")
    check({key for key in expected if expected[key] != manifest["source_contract"][key]}
          == set(CURRENT_CONTRACT_SOURCE_FIELDS) | set(CURRENT_CONTRACT_SCENE_PINS) | {"event_text_count"}, "only approved source expectation fields")
    check(len(compare_contract(manifest["source_contract"], observed)) == 8,
          "generic comparator stays exact")
    check(len(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS) == 27
          and len(CURRENT_CONTRACT_TEXT_PINS) == 24
          and len(CURRENT_CONTRACT_PAIR_PINS) == 6,
          "reviewed pin histories stay explicit")

    def rejects(m=manifest, o=observed, r=runtime, p=proof):
        try:
            _current_contract_view(m, o, r, p)
        except (OSError, ValueError, KeyError, TypeError, IndexError, AttributeError):
            return True
        return False

    check(rejects(p={**proof, "goshiwon_sha256": "10caf8f946cd1de2ca9de3b7f838c162dda68b95c146aff4e2ae92502e1b98e3"}),
          "previous goshiwon illustration is rejected")
    for key in observed:
        check(rejects(o={**observed, key: None}), "observed field " + key)
    current_source_pins = (
        *CURRENT_CONTRACT_TEXT_PINS[-1], *CURRENT_CONTRACT_PAIR_PINS[-1][1:],
    )
    for field, value in (*zip(CURRENT_CONTRACT_SOURCE_FIELDS, current_source_pins),
                         *CURRENT_CONTRACT_SCENE_PINS.items(),
                         ("event_text_count", 466), ("visible_event_count", 71), ("extra", True)):
        altered = copy.deepcopy(manifest)
        altered["source_contract"][field] = value
        check(rejects(m=altered), "submitted manifest field " + field)
    for field in (*CURRENT_CONTRACT_SOURCE_FIELDS, *CURRENT_CONTRACT_SCENE_PINS):
        check(rejects(o={**observed, field: manifest["source_contract"][field]}),
              "historical source pin " + field)
    for raw in (b"", proof["manifest"] + b"\n"):
        check(rejects(p={**proof, "manifest": raw}), "changed demo manifest")
    for ids in (runtime["event_ids"][:-1], [*runtime["event_ids"], "unknown"],
                [*runtime["event_ids"], runtime["event_ids"][0]], list(reversed(runtime["event_ids"]))):
        check(rejects(r={**runtime, "event_ids": ids}), "event population/order")
    for leaves in (runtime["leaves"][:-1], list(reversed(runtime["leaves"]))):
        check(rejects(r={**runtime, "leaves": leaves}), "leaf population/order")
    first_id = runtime["event_ids"][0]
    check(rejects(r={**runtime, "owners": {**runtime["owners"], first_id: "content/events/elsewhere.json"}}),
          "forged runtime owner")
    check(rejects(p={**proof, "sources": {**proof["sources"], "content/events/elsewhere.json": b"[]"}}),
          "extra raw owner")

    def rebound_event(event_id, change):
        owner = runtime["owners"][event_id]
        changed_runtime = copy.deepcopy(runtime)
        payload = _contract_json(proof["sources"][owner])
        rows = payload if isinstance(payload, list) else payload["events"]
        changed = next(row for row in rows if row["id"] == event_id)
        change(changed)
        changed_runtime["events"][event_id] = copy.deepcopy(changed)
        changed_runtime["leaves"] = event_text_leaves(runtime["event_ids"], changed_runtime["events"], runtime["owners"])
        changed_observed = dict(observed)
        changed_observed["event_text_ko_chars"] = sum(len(leaf.source) for leaf in changed_runtime["leaves"])
        changed_observed["event_text_sha256"] = sha_rows(
            f"{leaf.event_id}\0{leaf.path}\0{leaf.source}" for leaf in changed_runtime["leaves"])
        changed_proof = {**proof, "sources": {**proof["sources"], owner: json.dumps(payload, ensure_ascii=False).encode()}}
        return changed_observed, changed_runtime, changed_proof

    # Rebind raw, runtime and reported text: the independent semantic pin must
    # still reject protected text, effects, flags and condition-priority changes.
    for label, change in (
        ("description", lambda row: row.update(description=str(row.get("description", "")) + " 변조")),
        ("gameplay", lambda row: row.update(weight=12345)),
        ("condition order", lambda row: row.update(conditions={"min_turn": 1, "max_turn": 9})),
    ):
        changed_observed, changed_runtime, changed_proof = rebound_event(first_id, change)
        check(rejects(o=changed_observed, r=changed_runtime, p=changed_proof), "rebound protected " + label)

    # Invert only the reviewed presentation changes. All 72 rows, including
    # choice key order, must then reproduce the previous full-row fingerprint.
    crash_id, reunion_id = "arc_jiyeon_01_crash", "arc_jiyeon_02_store"
    stop, sedan = "sinchon_bus_stop_after_rain_night", "sinchon_bus_stop_sedan_night"
    previous_events = copy.deepcopy(runtime["events"])
    # Undo only the two branches of the first Sangchul conversation.
    previous_fields = read_json(ROOT / "tools/fixtures/sangchul_first_conversation_previous_fields.json")
    check(len(previous_fields) == 5 and {row[0] for row in previous_fields} ==
          {"arc_sangchul_01_measure", "arc_sangchul_01_coffee"}, "first visit text fields")
    for event_id, path, prior_value in previous_fields:
        target = previous_events[event_id]
        for key in path[:-1]:
            target = target[key]
        target[path[-1]] = prior_value
    check(sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    ) == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-12 opening phone handoff"],
          "only the first conversation changed after the opening phone handoff")
    # Reverse precisely the four reviewed opening strings. Any additional
    # change to story flags, choices, ordering or prose must still fail.
    opening = previous_events["story_flashforward"]
    opening["description"] += " 남자가 고개를 돌릴 때쯤 진동이 멎는다. 화면에 부재중 전화가 하나 더 쌓인다."
    opening["choices"][0]["text"] = "5년 전으로 돌아간다"
    opening["choices"][0]["result_text"] = "5년 전, 서울."
    previous_events["story_arrival"]["choices"][0]["text"] = "눈을 감는다. 여섯 해 전으로 돌아간다"
    check(sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    ) == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-10 consistency ledger"],
          "reversing only the opening phone handoff reproduces the consistency ledger")
    # 2026-12-10: undo the consistency-ledger fixes.
    for event_id, path, prior_value in read_json(ROOT / "tools/fixtures/consistency_y1_previous_fields.json"):
        target = previous_events[event_id]
        for key in path[:-1]:
            target = target[key]
        target[path[-1]] = prior_value
    check(sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    ) == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-09 names instead of 그녀"],
          "reversing only the consistency fixes reproduces the 그녀-pass demo")
    # 2026-12-09: undo the 그녀 pass, then minute digits, then the narrator-summary sweep.
    for event_id, path, prior_value in read_json(ROOT / "tools/fixtures/geunyeo_names_previous_fields.json"):
        target = previous_events[event_id]
        for key in path[:-1]:
            target = target[key]
        target[path[-1]] = prior_value
    check(sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    ) == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-09 minutes as digits"],
          "reversing only the 그녀 pass reproduces the minute-digits demo")
    for event_id, path, prior_value in read_json(ROOT / "tools/fixtures/minutes_digits_previous_fields.json"):
        target = previous_events[event_id]
        for key in path[:-1]:
            target = target[key]
        target[path[-1]] = prior_value
    check(sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    ) == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-09 narrator summary sweep"],
          "reversing only the minute digits reproduces the narrator-sweep demo")
    # Then reverse the narrator-summary sweep; the rest of the
    # boundary chain then replays unchanged from the first-year snapshot.
    for event_id, path, prior_value in read_json(ROOT / "tools/fixtures/narrator_sweep_previous_fields.json"):
        target = previous_events[event_id]
        for key in path[:-1]:
            target = target[key]
        target[path[-1]] = prior_value
    check(sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    ) == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["First-year choice continuity"],
          "reversing only the narrator-summary sweep reproduces the first-year demo")
    # Reverse the reviewed name, contact and choice fields before testing older snapshots.
    previous_fields = read_json(ROOT / "tools/fixtures/year_one_continuity_previous_fields.json")
    for event_id, path, prior_value in previous_fields:
        target = previous_events[event_id]
        for key in path[:-1]:
            target = target[key]
        if prior_value is None:
            target.pop(path[-1])
        else:
            target[path[-1]] = prior_value
    before_continuity = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_continuity == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["W6 optional feed exit"],
          "reversing only the reviewed first-year fields reproduces the previous demo")
    prior_like = previous_events["arc_intro_03_sns"]["choices"][2]
    prior_like["text"] = "끝까지 봤다. 좋아요도 눌렀다"
    prior_like["result_text"] = "끝까지 보고 좋아요도 눌렀다. 숫자가 하나 늘어난 뒤에도 {name}은 화면을 끄지 못했다."
    before_feed = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_feed == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["W8 shift or rest"],
          "only the like label and result change when players can leave the feed early")
    prior_shift = previous_events["arc_temptation_clean"]
    prior_shift["choices"].pop()
    prior_shift["choices"][0]["text"] = '접속 기기와 이체 한도를 확인하고, 남은 야간 자리를 받는다'
    prior_shift["choices"][0]["result_text"] = '{name}은 비밀번호를 바꾸고 하루 이체 한도를 낮췄다. 접속 기기 목록에는 지금 손에 든 휴대폰 하나만 남았고, 모집책 번호는 차단 목록 맨 아래 그대로 있었다.\n\n반장에게 전화하자 이번 주에 남은 것은 목요일과 토요일 새벽 자리뿐이었다. {name}은 둘 다 받겠다고 했다. 통화를 끊은 뒤 새 근무 시각을 월세 메모 옆에 적었다.'
    prior_shift["description"] = '첫 제안을 거절한 뒤 몇 주가 지나, {name}은 새벽 4시 20분 상하차를 마치고 방으로 돌아왔다. 장갑을 벗자 손바닥의 물집이 터져 있었고, 은행 앱에는 월세 자동이체까지 사흘, 부족한 잔액이 먼저 떴다. 그 아래 뜬 보안 알림도 넘기지 않았다.\n\nTV에 대포통장 모집책 검거 자막이 지나갔다. 반장에게서 문자가 왔다. ‘오늘도 한 명 비었다.’'
    before_shift = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_shift == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["ORDER-842 first cash and first meeting"],
          "only reviewed W8 shift prose and the rest choice changed")
    # Revert exactly the five Korean fields extended in the first-scene pass.
    prior = previous_events["arc_temptation_01"]
    prior["choices"][0]["result_text"] = '번호를 차단하고 반장에게 전화를 걸었다. “내일 새벽에 자리 나면 연락 주세요.” 한참 뒤에 대답이 왔다. “4시 20분까지 와.”\n\n{name}은 휴대폰 알람을 04:20보다 일찍 맞췄다.'
    prior["choices"][1]["result_text"] = '\'가능합니다\'라고 보내자 지하철 보관함 번호가 왔다. {name}은 통장과 체크카드를 봉투에 넣고 비밀번호를 전송했다. 상대는 곧바로 답했다. "이제 계좌는 열어보지 마세요."\n\n한 시간 뒤 같은 보관함에는 현금 200만원이 있었다. 방으로 돌아온 {name}은 월세 메모에 동그라미를 쳤다. 수첩의 수입 칸에는 금액만 쓰고, 출처 앞에서 펜을 멈췄다.'
    prior = previous_events["arc_daeun_01_meet"]
    prior["description"] = '생활비 때문에 단기 일을 이어오던 때였다. 잠이 오지 않은 새벽, 불이 켜진 24시간 편의점에 들어갔다.\n\n삼각김밥 하나를 들고 계산대에 섰다. 카드를 꺼내다 손가락 옆에 찍힌 자기 이름을 내려다봤다. ‘통장이랑 체크카드만.’ 그때 그 문자가 잠깐 스쳤다. 카드를 내밀려는데 직원이 진열대의 작은 빨간 표시를 가리켰다.\n\n"그거 오늘 1+1 행사예요. 하나 더 가져가세요."\n\n{name}은 카드를 계산대에 내려놓고 냉장고로 돌아갔다.'
    prior["choices"][0]["result_text"] = '"...행사인 줄 몰랐어요. 감사합니다."\n직원이 웃었다. "김다은이에요. 야간에 일해요."\n\n{name}도 자기 이름을 말했다. 둘은 처음으로 서로의 이름을 불렀다.'
    prior["choices"][1]["result_text"] = '{name}은 고개를 꾸벅 숙였다. “고맙습니다.”\n\n하나 값만 찍힌 영수증을 봉지에 넣었다. 삼각김밥 두 개가 비닐 속에서 포개졌다.'
    before_first_scenes = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_first_scenes == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-05 new cheapest notebook"],
          "only the first cash and first meeting prose changed in the protected demo")
    # Undo the new cheapest notebook first; the demo must then match the job-title pin.
    notebook_row = previous_events["story_prologue_goal"]
    new_notebook = "고시원 책상에 제일 싼 새 수첩을 폈다. 표지 비닐도 아직 다 벗기지 않았다."
    check(str(notebook_row.get("description", "")).count(new_notebook) == 1, "new cheapest notebook present once")
    notebook_row["description"] = str(notebook_row["description"]).replace(new_notebook, "고시원 책상에 낡은 수첩을 폈다.")
    before_notebook = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_notebook == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-03 Hanbit Distribution job title"],
          "restoring just the worn notebook restores the Hanbit job-title demo")
    # Undo the English job title next; the demo must then match the 1,055 pin.
    offer_row = previous_events["v2_hanbit_offer_message"]
    display = offer_row["choices"][0]["grant_job_display"]
    check(display.get("en") == "Hanbit Distribution Operations Support (Contract)", "Hanbit Distribution job title")
    display["en"] = "Hanbit Logistics Operations Support (Contract)"
    before_job_title = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_job_title == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-03 Sangchul first month 1,055"],
          "restoring just the Hanbit Logistics title restores the 1,055 demo")
    # Undo Sangchul's first-month figure next; the demo must then match the heater pin.
    for event_id in ("arc_sangchul_01_measure", "arc_sangchul_01_coffee"):
        row_text = json.dumps(previous_events[event_id], ensure_ascii=False)
        check(row_text.count("1,055만원") == 1, "first month 1,055 present once in " + event_id)
        restored_row = json.loads(row_text.replace("1,055만원", "1,070만원"))
        previous_events[event_id].clear()
        previous_events[event_id].update(restored_row)
    before_first_month = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_first_month == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-03 January interview heater"],
          "restoring just the 1,070 first month restores the heater demo")
    # Undo the January interview heater next; the demo must then match the Hanbit pin.
    interview_room = previous_events["arc_intro_01_meal"]
    heater = json.dumps(interview_room, ensure_ascii=False)
    check(heater.count("난방기 소리. 오토바이 소리.") == 2, "January interview heater present in both variants")
    restored_room = json.loads(heater.replace("난방기 소리. 오토바이 소리.", "에어컨 소리. 오토바이 소리."))
    interview_room.clear()
    interview_room.update(restored_room)
    before_heater = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_heater == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-03 Hanbit calendar months"],
          "restoring just the air-conditioner line restores the Hanbit-calendar demo")
    # Undo the 2026-12-03 Hanbit calendar months next; the demo must then match
    # the reviewed first-repayment-bank pin exactly.
    interview, offer = previous_events["v2_hanbit_interview"], previous_events["v2_hanbit_offer_message"]
    check(interview["description"].count("1월에 보낸 운영지원") == 1
          and offer["description"].count("1월에 보낸 지원서와 2월") == 1, "Hanbit calendar months present once")
    interview["description"] = interview["description"].replace("1월에 보낸 운영지원", "3월에 보낸 운영지원")
    offer["description"] = offer["description"].replace("1월에 보낸 지원서와 2월", "3월에 보낸 지원서와 4월")
    before_hanbit_months = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_hanbit_months == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["ORDER-844 first repayment bank"],
          "restoring just the March/April Hanbit months restores the first-repayment-bank demo")
    for event_id in ("story_last_payment_wait", "story_last_payment_word"):
        check(previous_events[event_id]["background"] == "bank_service_counter_rainy_day", "bank counter " + event_id)
        previous_events[event_id]["background"] = "community_center"
    before_bank = sha_rows(
        f"{eid}\0{runtime['owners'][eid]}\0{json.dumps(previous_events[eid], ensure_ascii=False, separators=(',', ':'))}"
        for eid in runtime["event_ids"]
    )
    check(before_bank == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["2026-12-02 prologue causal facts"],
          "only the two bank backgrounds changed in the protected demo")
    # Undo the 2026-12-02 prologue causal facts first; the rest of the demo must
    # then match the reviewed Sunday-call pin exactly.
    prologue_goal, pressure = previous_events["story_prologue_goal"], previous_events["story_pressure"]
    diagnosis = " 의사는 아버지에게 조심하라고만 했다. 몇 년이라는 말은 없었다."
    rent_alert = " 잠금화면에 알림이 두 줄. 고시원비 650,000원, 말일 자동이체 예정."
    check(prologue_goal["description"].count(diagnosis) == 1 and pressure["description"].count(rent_alert) == 1,
          "prologue causal facts present once")
    prologue_goal["description"] = prologue_goal["description"].replace(diagnosis, "")
    pressure["description"] = pressure["description"].replace(rent_alert, "")
    before_prologue_facts = sha_rows(
        f"{event_id}\0{runtime['owners'][event_id]}\0"
        f"{json.dumps(previous_events[event_id], ensure_ascii=False, allow_nan=False, separators=(',', ':'))}"
        for event_id in runtime["event_ids"]
    )
    check(before_prologue_facts == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["ORDER-841 Daeun named in the Sunday call"],
          "removing just the prologue causal facts restores the Sunday-call demo")
    sunday = previous_events["arc_father_quiet_call"]
    check(set(sunday["description_if_known"]) == {"daeun_first_kind"}, "only the name-asked Sunday variant")
    del sunday["description_if_known"]
    before_romance = sha_rows(
        f"{event_id}\0{runtime['owners'][event_id]}\0"
        f"{json.dumps(previous_events[event_id], ensure_ascii=False, allow_nan=False, separators=(',', ':'))}"
        for event_id in runtime["event_ids"]
    )
    check(before_romance == dict(CURRENT_CONTRACT_EVENT_SEMANTICS_PINS)["ORDER-842 demo manuscript"],
          "removing just the named Sunday call restores the exact previous demo")
    crash, reunion = previous_events[crash_id], previous_events[reunion_id]
    check(runtime["owners"][crash_id] == runtime["owners"][reunion_id] == CURRENT_CONTRACT_KO_PATH
          and crash.get("background") == "sinchon_crash_approach_rain_dusk"
          and type(crash.get("cg_reveal_paragraph")) is int and crash["cg_reveal_paragraph"] == 2
          and reunion.get("background") == stop and reunion.get("paragraph_backgrounds") == [stop] + [sedan] * 4
          and type(reunion.get("portrait_reveal_paragraph")) is int and reunion["portrait_reveal_paragraph"] == 1
          and reunion["choices"][1].get("result_portrait") == "jiyeon_warm",
          "reviewed crash and reunion presentation")
    crash["background"] = reunion["background"] = "street_rainy"
    crash.pop("cg_reveal_paragraph", None)
    reunion.pop("paragraph_backgrounds", None)
    reunion.pop("portrait_reveal_paragraph", None)
    reunion["choices"][1].pop("result_portrait", None)
    # Restore the two orthographic clock edits before comparing the older Jiyeon fixture.
    temptation = previous_events["arc_temptation_01"]
    temptation["description"] = temptation["description"].replace("새벽 2시", "새벽 두 시")
    refusal = temptation["choices"][0]
    refusal["result_text"] = refusal["result_text"].replace("4시 20분까지 와.", "네 시 이십 분까지 와.")
    previous_semantics = sha_rows(
        f"{event_id}\0{runtime['owners'][event_id]}\0"
        f"{json.dumps(previous_events[event_id], ensure_ascii=False, allow_nan=False, separators=(',', ':'))}"
        for event_id in runtime["event_ids"]
    )
    check(previous_semantics == "0448eeb4678e8e2f3e33a4e24f5bba00add9691dc4bd18c5963cad6644b28d40",
          "undoing the reviewed Jiyeon presentation and clock notation preserves the independently verified pre-presentation layout with the D3 manuscript")

    for label, event_id, change in (
        ("crash background", crash_id, lambda row: row.update(background="street_rainy")),
        ("crash reveal", crash_id, lambda row: row.update(cg_reveal_paragraph=1)),
        ("crash effect", crash_id, lambda row: row["choices"][0]["effects"].update(mental=99)),
        ("crash routing", crash_id, lambda row: row["choices"][0].update(deferred_delay=99)),
        ("reunion background", reunion_id, lambda row: row.update(background="street_rainy")),
        ("reunion driving plate", reunion_id, lambda row: row["paragraph_backgrounds"].__setitem__(2, stop)),
        ("reunion reveal", reunion_id, lambda row: row.update(portrait_reveal_paragraph=0)),
        ("reunion result portrait", reunion_id, lambda row: row["choices"][1].update(result_portrait="jiyeon_normal")),
        ("reunion effect", reunion_id, lambda row: row["choices"][1]["effects"].update(social_skill=99)),
        ("reunion routing", reunion_id, lambda row: row["choices"][1].update(follow_up_event="arc_jiyeon_03_offer")),
    ):
        changed_observed, changed_runtime, changed_proof = rebound_event(event_id, change)
        try:
            _current_contract_view(manifest, changed_observed, changed_runtime, changed_proof)
        except ValueError as exc:
            check(str(exc) == "Demo current source contract: protected demo event gameplay/text/condition order changed",
                  "exact semantic rejection: " + label)
        else:
            check(False, "exact semantic rejection: " + label)
    for bad in (None, [], {}, {"event_ids": []}):
        check(rejects(r=bad), "malformed runtime")
    # Unrelated source formatting and out-of-scope prose are not demo behavior.
    owner = runtime["owners"][first_id]
    whitespace = {**proof, "sources": {**proof["sources"], owner: proof["sources"][owner] + b"\n"}}
    check(not rejects(p=whitespace), "unrelated source whitespace does not pin whole file")
    check((manifest, observed, runtime, proof) == original_inputs, "all fixtures preserve inputs")
    return failures, cases


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--lang", choices=("all",) + PREPARED_LANGUAGES, default="all"
    )
    parser.add_argument("--strict", action="store_true")
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--print-observed", action="store_true")
    args = parser.parse_args()

    observed, runtime, errors = build_scope()
    if args.print_observed:
        print(json.dumps(observed, ensure_ascii=False, indent=2))
        return 1 if errors else 0
    if not MANIFEST_PATH.is_file():
        print("DEMO_I18N_SCOPE_FAIL — manifest missing")
        return 1
    manifest = read_json(MANIFEST_PATH)
    expected, expectation_errors = current_source_contract(manifest, observed, runtime)
    errors.extend(expectation_errors)
    errors.extend(compare_contract(expected, observed))
    errors.extend(boundary_errors(runtime["event_ids"], manifest))
    routes, bypasses = route_errors()
    errors.extend(routes)

    shipping = shipping_languages()
    errors.extend(shipping_visibility_errors(shipping))

    print(
        "DEMO_I18N_SCOPE "
        f"events={observed['visible_event_count']} "
        f"strings={observed['event_text_count']} endings=0 "
        f"dynamic_pairs={observed['dynamic_pair_occurrences']} "
        f"dynamic_keys={observed['dynamic_unique_keys']} "
        f"catalog={len(observed['catalog_asset_name_ids'])}"
    )
    languages = PREPARED_LANGUAGES if args.lang == "all" else (args.lang,)
    for lang in languages:
        result, lang_errors = language_coverage(lang, runtime, args.strict)
        errors.extend(lang_errors)
        mode = "strict" if args.strict else "skeleton"
        print(
            "DEMO_I18N_COVERAGE "
            f"lang={lang} events={result['events']}/{result['total_events']} "
            f"strings={result['event_strings']}/{result['total_event_strings']} "
            f"dynamic={result['dynamic']}/{result['total_dynamic']} "
            f"catalog={result['catalog']}/{result['total_catalog']} mode={mode}"
        )
        print(
            "DEMO_I18N_ROUTE "
            f"language={lang} translated_lookup={result['dynamic']} "
            f"direct_english_bypass={bypasses} shipping={int(lang in shipping)}"
        )

    if args.self_test:
        current_manifest = {**manifest, "source_contract": expected}
        errors.extend(run_self_test(current_manifest, observed, runtime))
        current_failures, current_cases = current_source_contract_self_test()
        errors.extend(current_failures)
        print(f"DEMO_I18N_CURRENT_SOURCE_SELF_TEST_{'FAIL' if current_failures else 'OK'} cases={current_cases}")
    if errors:
        print(f"DEMO_I18N_SCOPE_FAIL errors={len(errors)}")
        for error in errors[:200]:
            print(f"  {error}")
        if len(errors) > 200:
            print(f"  ... {len(errors) - 200} more")
        return 1
    print("DEMO_I18N_SCOPE_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
