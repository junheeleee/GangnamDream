#!/usr/bin/env python3
"""Strict source-to-overlay gate for the Japanese beta localization."""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import re
import sys
from typing import Any

from ja_translation_pipeline import (
    RETIRED_FINANCE_HUD_UI_KEYS,
    RETIRED_OPENING_AND_MONTH_UI_KEYS,
    RETIRED_LIFE_PATH_UI_KEYS, DIALOGUE_NAMEPLATES,
    ROOT,
    Entry,
    RELATIONSHIP_PANEL_SOURCE_REPLACEMENTS,
    UiInventory,
    collect_catalog,
    collect_endings,
    collect_events,
    collect_ui_inventory,
    exact_translation_for_entry,
    premature_context_dictionary_keys,
    validate_translation,
)


TERM_REQUIREMENTS = {
    "강남": "カンナム",
    "고시원": "コシウォン",
    "전세": "チョンセ",
    "오빠": "オッパ",
    "한도원건설": "ハン・ドウォン建設",
    "정선 카지노": "チョンソン・カジノ",
    "한성전자": "ハンソン電子",
    "대현차": "テヒョン自動車",
    "코어코인": "コアコイン",
    "노바코인": "ノヴァコイン",
}
FORBIDDEN_OUTPUT = (
    "ハンPD建設",
    "コスピ",
    "ダエン",
    "ジヨンヌ",
    "お兄さん",
    "ヴィラ",
    "ギャンリング",
    "トライフル",
    "トライプル",
    "カンナム入城",
)


def read_json(path: pathlib.Path) -> Any:
    with path.open(encoding="utf-8") as handle:
        return json.load(handle)


def actual_events() -> dict[str, Any]:
    return {
        path.name: read_json(path)
        for path in sorted((ROOT / "content/events_ja").glob("*.json"))
    }


def check_text(entry: Entry, translated: Any, errors: list[str]) -> None:
    for error in validate_translation(entry, translated):
        errors.append(f"{entry.key}: {error}")
    if not isinstance(translated, str):
        return
    exact = exact_translation_for_entry(entry)
    if exact is not None and translated != exact:
        errors.append(f"{entry.key}: exact-canon mismatch {translated!r} != {exact!r}")
    for korean, japanese in TERM_REQUIREMENTS.items():
        if korean in entry.source and japanese not in translated:
            errors.append(f"{entry.key}: {korean!r} must remain {japanese!r}")
    for term in FORBIDDEN_OUTPUT:
        if term in translated:
            errors.append(f"{entry.key}: forbidden Japanese term {term!r}")
    if "트리플" in entry.source and "トリプル" not in translated:
        errors.append(f"{entry.key}: dice triple must use 'トリプル'")
    if "잠금" in entry.source and "解除" in translated:
        errors.append(f"{entry.key}: lock polarity reversed by '解除'")
    if "해금" in entry.source and "解除" in translated:
        errors.append(f"{entry.key}: game unlock must use '解放' or 'アンロック'")
    if "강남드림" not in entry.source and "カンナム・ドリーム" in translated:
        errors.append(f"{entry.key}: place name '강남' was expanded into the game title")


def walk_blueprint(
    path: str,
    blueprint: Any,
    actual: Any,
    entries: dict[str, Entry],
    errors: list[str],
) -> None:
    if isinstance(blueprint, dict) and set(blueprint) == {"$entry"}:
        entry_key = blueprint["$entry"]
        entry = entries.get(entry_key)
        if entry is None:
            errors.append(f"{path}: blueprint references unknown entry {entry_key}")
            return
        check_text(entry, actual, errors)
        return
    if isinstance(blueprint, dict):
        if not isinstance(actual, dict):
            errors.append(f"{path}: expected object, got {type(actual).__name__}")
            return
        expected_keys = set(blueprint)
        actual_keys = set(actual)
        if expected_keys != actual_keys:
            errors.append(
                f"{path}: key mismatch missing={sorted(expected_keys-actual_keys)[:8]} "
                f"extra={sorted(actual_keys-expected_keys)[:8]}"
            )
        for key in sorted(expected_keys & actual_keys):
            walk_blueprint(f"{path}.{key}", blueprint[key], actual[key], entries, errors)
        return
    if isinstance(blueprint, list):
        if not isinstance(actual, list):
            errors.append(f"{path}: expected array, got {type(actual).__name__}")
            return
        if len(blueprint) != len(actual):
            errors.append(f"{path}: array length {len(actual)} != {len(blueprint)}")
        for index, (expected, translated) in enumerate(zip(blueprint, actual)):
            walk_blueprint(f"{path}[{index}]", expected, translated, entries, errors)
        return
    if blueprint != actual:
        errors.append(f"{path}: literal mismatch {actual!r} != {blueprint!r}")


def check_scope(
    name: str,
    collector,
    actual: Any,
    errors: list[str],
) -> int:
    rows, blueprint = collector()
    entries = {entry.key: entry for entry in rows}
    before = len(errors)
    if name == "events":
        blueprint = index_event_files(blueprint, "source", errors)
        actual = index_event_files(actual, "ja", errors)
        for filename in sorted(blueprint.keys() & actual.keys()):
            expected = blueprint[filename]
            translated = actual[filename]
            shared = expected.keys() & translated.keys()
            if [event_id for event_id in expected if event_id in shared] != [
                event_id for event_id in translated if event_id in shared
            ]:
                errors.append(f"events.{filename}: shared event IDs are out of order")
    walk_blueprint(name, blueprint, actual, entries, errors)
    print(
        f"JA_AUDIT_SCOPE name={name} strings={len(rows)} errors={len(errors)-before}"
    )
    return len(rows)


def index_event_files(
    files: dict[str, Any], language: str, errors: list[str],
) -> dict[str, dict[str, Any]]:
    # DataRegistry merges events by ID but merges an event's choices by position.
    indexed = {}
    seen: dict[str, str] = {}
    for filename, rows in files.items():
        records = {}
        indexed[filename] = records
        if not isinstance(rows, list):
            errors.append(f"events.{filename} ({language}): expected event array")
            continue
        for index, row in enumerate(rows):
            event_id = row.get("id") if isinstance(row, dict) else None
            if not isinstance(event_id, str) or not event_id:
                errors.append(f"events.{filename}[{index}] ({language}): missing event ID")
                continue
            if event_id in seen:
                errors.append(
                    f"events.{filename}[{index}] ({language}): duplicate {event_id} in {seen[event_id]}"
                )
            seen[event_id] = filename
            records[event_id] = row
    return indexed


def _demo_runtime(errors: list[str]) -> tuple[dict[str, Any], dict[str, Any]]:
    import demo_localization_scope as demo_scope

    observed, runtime, scope_errors = demo_scope.build_scope()
    manifest = read_json(ROOT / "content/meta/demo_localization_scope.json")
    expected, expectation_errors = demo_scope.current_source_contract(manifest, observed, runtime)
    scope_errors.extend(expectation_errors)
    scope_errors.extend(demo_scope.compare_contract(
        expected, observed
    ))
    scope_errors.extend(demo_scope.boundary_errors(
        runtime["event_ids"], manifest
    ))
    errors.extend(f"demo source: {error}" for error in scope_errors)
    return observed, runtime


def retired_relationship_ui_entries(
    inventory: UiInventory,
) -> tuple[dict[str, Entry], list[str]]:
    """Allow finite unused dictionary rows, not historical source admissions.

    Targets kept by append-only dictionaries are optional and do not count as
    current coverage. A live call is always checked through the current source
    blueprint, and malformed source collection grants no extra-key exemption.
    There is no frozen target value, Git endpoint or predecessor reconstruction.
    """
    if inventory.errors:
        return {}, ["retired UI: current source inventory is invalid"]
    keys = {
        "건강/정신력이 0이 되거나 빚이 -1억을 넘으면 끝납니다.",
        "이번 달 승진 판정 대상!  (35% 확률)",
        "%.1f억", "%d만", "%d원",
        "행동력이 없습니다. 이번 달 거래 불가",
        "🔥 자산 20억 돌파 — 강남이 손에 잡힐 듯하다. 남은 건 10억.",
        "💰 자산 10억 돌파 — 30억의 3분의 1. 이제부터 가속이 붙는다.",
        *RETIRED_FINANCE_HUD_UI_KEYS,
        *RETIRED_OPENING_AND_MONTH_UI_KEYS,
        *RETIRED_LIFE_PATH_UI_KEYS,
        *(row[1] for row in RELATIONSHIP_PANEL_SOURCE_REPLACEMENTS),
    }
    live = set(inventory.blueprint) | {call.korean for call in inventory.calls}
    return {
        key: Entry(
            "ui::unused::" + hashlib.sha1(key.encode()).hexdigest()[:12],
            key,
            "unused compatibility dictionary row",
        )
        for key in sorted(keys - live)
    }, []


def check_ui_scope(actual: Any, errors: list[str]) -> int:
    """Keep retail UI exact while recognizing separately owned demo surfaces."""
    inventory = collect_ui_inventory()
    rows, blueprint = inventory.entries, inventory.blueprint
    entries = {entry.key: entry for entry in rows}
    before = len(errors)
    errors.extend(f"ui source: {error}" for error in inventory.errors)
    if not isinstance(actual, dict):
        errors.append("ui: expected object")
        actual = {}
    required_actual = {
        key: actual[key] for key in blueprint if key in actual
    }
    walk_blueprint("ui", blueprint, required_actual, entries, errors)

    _observed, runtime = _demo_runtime(errors)
    dynamic_keys = set(runtime["merged_pairs"])
    static_keys = set(blueprint)
    extra_keys = set(actual) - static_keys
    # ORDER-126's isolated M01-M06 controller is not part of the retail UI
    # denominator.  Its exact source/key count and target coverage belong to
    # story_demo_localization_audit; reuse that fail-closed source collector
    # here instead of copying its strings into a second allowlist.
    import story_demo_localization_audit as story_demo

    story_demo_pairs, story_demo_errors, _story_demo_counts = story_demo.ui_pairs()
    errors.extend(
        f"story demo UI source: {error}" for error in story_demo_errors
    )
    story_demo_keys = set(story_demo_pairs)
    story_demo_exclusive_keys = story_demo_keys - static_keys - dynamic_keys
    premature_context = set(premature_context_dictionary_keys(actual, inventory))
    if premature_context:
        errors.append(
            "ui: planned context rows appeared before implementation "
            f"{sorted(premature_context)[:8]}"
        )
    retired_entries, retired_errors = retired_relationship_ui_entries(inventory)
    errors.extend(f"ui source: {error}" for error in retired_errors)
    for key, entry in retired_entries.items():
        if key in actual:
            check_text(entry, actual[key], errors)
    from third_party_notice_ui import (
        NoticeSourceError, collect_third_party_notice_ui_entries, notice_ui_additions,
    )
    notice_entries = {}
    try:
        notice_entries = notice_ui_additions(
            collect_third_party_notice_ui_entries(ROOT), static_keys)
    except NoticeSourceError as exc:
        errors.append(f"ui notice source: {exc}")
    for key, pair in notice_entries.items():
        if key not in actual:
            errors.append(f"ui: missing notice source key {key!r}")
        else:
            # The JA validator uses its existing UI marker for newline parity;
            # full exchange IDs remain owned by the source provider.
            check_text(Entry("ui::" + pair.source, pair.source, pair.owner), actual[key], errors)
    from holdem_tutorial_ui import (
        HoldemTutorialSourceError, collect_holdem_tutorial_ui_entries,
        holdem_tutorial_ui_additions,
    )
    tutorial_entries = {}
    try:
        tutorial_entries = holdem_tutorial_ui_additions(
            collect_holdem_tutorial_ui_entries(ROOT),
            static_keys | {entry.source for entry in rows}, dynamic_keys, story_demo_keys,
            allow_partial_static=True)
    except HoldemTutorialSourceError as exc:
        errors.append(f"ui Holdem tutorial source: {exc}")
    for key, pair in tutorial_entries.items():
        if key not in actual:
            errors.append(f"ui: missing Holdem tutorial source key {key!r}")
        else:
            check_text(Entry("ui::" + pair.source, pair.source, pair.owner), actual[key], errors)
            # Use the same actual leaf as official exchange, including its
            # Arabic-digit quantity guard in addition to the UI-specific
            # forbidden-output rules above (neither replaces the other).
            from full_game_localization import Leaf, translation_errors
            from holdem_tutorial_ui import CATEGORY
            leaf = Leaf("ui", pair.source, pair.source_path, (pair.source,),
                        pair.source, CATEGORY)
            errors.extend(f"{pair.owner}: {error}"
                          for error in translation_errors(leaf, "ja", actual[key]))
    # Ending and general shift cards have full-game providers. Missing targets
    # remain INCOMPLETE in that inventory; they do not change the retail static
    # denominator or weaken any of its existing mandatory groups.
    from full_game_localization import (
        ContractError, aruba_general_ui_leaves, ending_coda_ui_leaves, translation_errors,
    )
    owned = (static_keys | {entry.source for entry in rows} | dynamic_keys
             | set(notice_entries) | set(tutorial_entries))
    coda_entries = {}
    try:
        coda_entries = {leaf.owner: leaf for leaf in ending_coda_ui_leaves(
            owned, story_demo_keys, allow_partial_static=True)}
    except ContractError as exc:
        errors.append(f"ui ending coda source: {exc}")
    aruba_entries = {}
    try:
        aruba_entries = {leaf.owner: leaf for leaf in aruba_general_ui_leaves(
            owned | set(coda_entries), story_demo_keys, allow_partial_static=True)}
    except ContractError as exc:
        errors.append(f"ui Aruba cards source: {exc}")
    for key, leaf in (coda_entries | aruba_entries).items():
        if key in actual:
            check_text(Entry("ui::" + key, key, leaf.source_path), actual[key], errors)
            errors.extend(f"{leaf.id}: {error}"
                          for error in translation_errors(leaf, "ja", actual[key]))
    for key, label in DIALOGUE_NAMEPLATES["ja"].items():
        if actual.get(key) != label:
            errors.append(f"ja: incorrect or missing dialogue nameplate {key!r}")
    unknown_extra = (
        extra_keys - set(DIALOGUE_NAMEPLATES["ja"]) - dynamic_keys - story_demo_exclusive_keys
        - premature_context - set(retired_entries) - set(notice_entries)
        - set(tutorial_entries) - set(coda_entries) - set(aruba_entries)
    )
    if unknown_extra:
        errors.append(
            f"ui: unknown extra keys count={len(unknown_extra)} "
            f"preview={sorted(unknown_extra)[:8]}"
        )
    for korean in sorted(extra_keys & dynamic_keys):
        entry = Entry(
            f"demo-ui::{hashlib.sha1(korean.encode()).hexdigest()[:12]}",
            korean,
            "24-week dynamic UI",
        )
        check_text(entry, actual[korean], errors)
    for korean in sorted(extra_keys & story_demo_exclusive_keys):
        pair = story_demo_pairs[korean]
        entry = Entry(
            f"story-demo-ui::{hashlib.sha1(korean.encode()).hexdigest()[:12]}",
            korean,
            pair.owner,
            format_template=pair.format_template,
        )
        check_text(entry, actual[korean], errors)
    dynamic_present = len(dynamic_keys & set(actual))
    story_demo_exclusive_present = len(
        story_demo_exclusive_keys & set(actual)
    )
    legacy_present = len(set(inventory.legacy_blueprint) & set(actual))
    context_present = len(set(inventory.planned_context_blueprint) & set(actual))
    stats = inventory.stats
    for key in ("migrated_context_ids", "planned_context_ids"):
        if type(stats.get(key)) is not int or stats[key] < 0:
            errors.append(f"ui source: missing/invalid inventory statistic {key}")
    print(
        "JA_AUDIT_SCOPE name=ui "
        f"legacy={legacy_present}/{len(inventory.legacy_blueprint)} "
        f"context={context_present}/{len(inventory.planned_context_blueprint)} "
        f"migrated={stats.get('migrated_context_ids', 'unavailable')}/"
        f"{stats.get('planned_context_ids', 'unavailable')} "
        f"demo_dynamic={dynamic_present}/{len(dynamic_keys)} "
        f"story_demo_extra={story_demo_exclusive_present}/"
        f"{len(story_demo_exclusive_keys)} "
        f"notice_chrome={len(set(notice_entries) & set(actual))}/{len(notice_entries)} "
        f"aruba_general={len(set(aruba_entries) & set(actual))}/{len(aruba_entries)} "
        f"holdem_tutorial={len(set(tutorial_entries) & set(actual))}/{len(tutorial_entries)} "
        f"errors={len(errors)-before}"
    )
    return len(rows)


def check_demo_scope(strict: bool, errors: list[str]) -> int:
    import demo_localization_scope as demo_scope

    observed, runtime = _demo_runtime(errors)
    before = len(errors)
    result, scope_errors = demo_scope.language_coverage("ja", runtime, strict)
    errors.extend(scope_errors)
    print(
        "JA_AUDIT_SCOPE name=demo "
        f"events={result['events']}/{result['total_events']} "
        f"strings={result['event_strings']}/{result['total_event_strings']} "
        f"dynamic={result['dynamic']}/{result['total_dynamic']} "
        f"catalog={result['catalog']}/{result['total_catalog']} "
        f"mode={'strict' if strict else 'skeleton'} "
        f"errors={len(errors)-before}"
    )
    return (
        observed["event_text_count"]
        + observed["dynamic_unique_keys"]
        + len(observed["catalog_asset_name_ids"])
    )


def check_shipping_visibility(errors: list[str]) -> None:
    source = (ROOT / "autoloads/LocaleManager.gd").read_text(encoding="utf-8")
    match = re.search(r"SHIPPING_LANGUAGES[^=]*=\s*\[([^\]]*)\]", source)
    if not match:
        errors.append("LocaleManager: SHIPPING_LANGUAGES declaration not found")
    elif not re.search(r'["\']ja["\']', match.group(1)):
        errors.append("LocaleManager: Japanese missing from built-in language selector")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--scope",
        choices=("all", "demo", "events", "endings", "ui", "catalog"),
        default="all",
    )
    parser.add_argument("--strict", action="store_true")
    args = parser.parse_args()
    errors: list[str] = []
    total = 0
    if args.strict and args.scope != "demo":
        parser.error("--strict is available only with --scope demo")
    scopes = ("events", "endings", "ui", "catalog") if args.scope == "all" else (args.scope,)
    if "demo" in scopes:
        total += check_demo_scope(args.strict, errors)
    if "events" in scopes:
        total += check_scope("events", collect_events, actual_events(), errors)
    if "endings" in scopes:
        total += check_scope(
            "endings",
            collect_endings,
            read_json(ROOT / "content/endings_ja.json"),
            errors,
        )
    if "ui" in scopes:
        total += check_ui_scope(read_json(ROOT / "locale/ui_ja.json"), errors)
    if "catalog" in scopes:
        total += check_scope(
            "catalog",
            collect_catalog,
            read_json(ROOT / "locale/catalog_ja.json"),
            errors,
        )
    check_shipping_visibility(errors)
    if errors:
        print(f"JA translation audit errors: {len(errors)}")
        for error in errors[:300]:
            print(f"  {error}")
        if len(errors) > 300:
            print(f"  ... {len(errors)-300} more")
        return 1
    print(f"JA translation audit: clean strings={total} status=beta")
    return 0


# Compatibility alias for existing provider-isolated product self-tests.
# There is one current checker; no predecessor wrappers or Git admissions.
_TUTORIAL_OLD_CHECK_UI_SCOPE = check_ui_scope

if __name__ == "__main__":
    sys.exit(main())
