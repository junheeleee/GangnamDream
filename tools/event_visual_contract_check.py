#!/usr/bin/env python3
"""Check explicit event background, portrait, CG, and calendar contracts.

The normal release audit verifies locked contracts and tagged-event coverage while
reporting acknowledged production debt. Run with --strict before claiming the
season/location/wardrobe inventory complete; strict mode fails on any debt row.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

from event_lifecycle import audit_author_only


ROOT = Path(__file__).resolve().parents[1]
EVENT_DIR = ROOT / "content" / "events"
MANIFEST = ROOT / "assets" / "event_visual_contracts.json"


def load_json(path: Path) -> Any:
    with path.open("r", encoding="utf-8") as source:
        return json.load(source)


def load_events() -> dict[str, dict[str, Any]]:
    events: dict[str, dict[str, Any]] = {}
    for path in sorted(EVENT_DIR.glob("*.json")):
        payload = load_json(path)
        if not isinstance(payload, list):
            raise ValueError(f"event file is not an array: {path.relative_to(ROOT)}")
        for event in payload:
            event_id = str(event.get("id", ""))
            if not event_id:
                raise ValueError(f"event without id: {path.relative_to(ROOT)}")
            if event_id in events:
                raise ValueError(f"duplicate event id: {event_id}")
            events[event_id] = event
    return events


def normalized_months(value: Any) -> list[int]:
    if value is None:
        return []
    if isinstance(value, int):
        return [value]
    if isinstance(value, list):
        return sorted(int(month) for month in value)
    raise ValueError(f"invalid month condition: {value!r}")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--strict", action="store_true")
    args = parser.parse_args()

    errors: list[str] = []
    try:
        all_events = load_events()
        lifecycle = audit_author_only(ROOT)
        manifest = load_json(MANIFEST)
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"EVENT_VISUAL_CONTRACT_FAIL {exc}")
        return 1

    errors.extend(
        f"author-only lifecycle: {message}" for message in lifecycle.errors
    )
    events = {
        event_id: event
        for event_id, event in all_events.items()
        if event_id in lifecycle.product_event_ids
    }

    contracts = manifest.get("contracts", [])
    debt = manifest.get("known_debt", [])
    contract_ids: set[str] = set()
    debt_ids: set[str] = set()

    for contract in contracts:
        event_id = str(contract.get("id", ""))
        if not event_id or event_id in contract_ids:
            errors.append(f"duplicate or empty contract id: {event_id!r}")
            continue
        contract_ids.add(event_id)
        event = all_events.get(event_id)
        if event is None:
            errors.append(f"contract references missing event: {event_id}")
            continue
        for field in ("background", "paragraph_backgrounds", "portrait", "portrait_reveal_paragraph", "cg"):
            if field not in contract:
                continue
            expected = contract[field]
            actual = event.get(field)
            if expected is None:
                if actual not in (None, ""):
                    errors.append(f"{event_id} expected no {field}, got {actual!r}")
            elif actual != expected:
                errors.append(f"{event_id} expected {field}={expected!r}, got {actual!r}")
        if "portrait_if_known" in contract:
            expected_portraits = contract["portrait_if_known"]
            actual_portraits = event.get("portrait_if_known")
            if not isinstance(expected_portraits, dict) or not expected_portraits:
                errors.append(f"{event_id} contract portrait_if_known must be a nonempty object")
            elif actual_portraits != expected_portraits:
                errors.append(
                    f"{event_id} expected portrait_if_known={expected_portraits!r}, "
                    f"got {actual_portraits!r}"
                )
        if "cg_if_known" in contract:
            expected_cgs = contract["cg_if_known"]
            actual_cgs = event.get("cg_if_known")
            if not isinstance(expected_cgs, dict) or not expected_cgs:
                errors.append(f"{event_id} contract cg_if_known must be a nonempty object")
            elif actual_cgs != expected_cgs:
                errors.append(
                    f"{event_id} expected cg_if_known={expected_cgs!r}, got {actual_cgs!r}"
                )
        if "choice_result_cgs" in contract:
            expected_results = contract["choice_result_cgs"]
            if not isinstance(expected_results, dict) or not expected_results:
                errors.append(f"{event_id} contract choice_result_cgs must be a nonempty object")
            else:
                choices = event.get("choices") or []
                for raw_index, expected_cg in expected_results.items():
                    try:
                        choice_index = int(raw_index)
                    except (TypeError, ValueError):
                        errors.append(f"{event_id} invalid choice_result_cgs index: {raw_index!r}")
                        continue
                    if choice_index < 0 or choice_index >= len(choices):
                        errors.append(f"{event_id} result CG choice index out of range: {choice_index}")
                        continue
                    actual_cg = choices[choice_index].get("result_cg")
                    if actual_cg != expected_cg:
                        errors.append(
                            f"{event_id} choice {choice_index} expected result_cg={expected_cg!r}, "
                            f"got {actual_cg!r}"
                        )
        if "choice_result_cg_reveal_paragraphs" in contract:
            expected_reveals = contract["choice_result_cg_reveal_paragraphs"]
            if not isinstance(expected_reveals, dict) or not expected_reveals:
                errors.append(
                    f"{event_id} contract choice_result_cg_reveal_paragraphs must be a nonempty object"
                )
            else:
                choices = event.get("choices") or []
                for raw_index, expected_reveal in expected_reveals.items():
                    try:
                        choice_index = int(raw_index)
                    except (TypeError, ValueError):
                        errors.append(
                            f"{event_id} invalid choice_result_cg_reveal_paragraphs index: {raw_index!r}"
                        )
                        continue
                    if choice_index < 0 or choice_index >= len(choices):
                        errors.append(
                            f"{event_id} result CG reveal choice index out of range: {choice_index}"
                        )
                        continue
                    actual_reveal = choices[choice_index].get("result_cg_reveal_paragraph")
                    if actual_reveal != expected_reveal:
                        errors.append(
                            f"{event_id} choice {choice_index} expected "
                            f"result_cg_reveal_paragraph={expected_reveal!r}, got {actual_reveal!r}"
                        )
        exits = {}
        for index, choice in enumerate(event.get("choices", [])):
            if "result_portrait_exit_paragraph" not in choice:
                continue
            source = choice["result_portrait_exit_paragraph"]
            exits[str(index)] = source
            paragraphs = choice.get("result_text", "").split("\n\n")
            if type(source) is not int or not 0 <= source < len(paragraphs):
                errors.append(f"{event_id} choice {index} invalid portrait exit paragraph {source!r}")
        if exits != contract.get("choice_result_portrait_exit_paragraphs", {}):
            errors.append(f"{event_id} unexpected result portrait exits {exits!r}")
        if "choice_result_paragraph_backgrounds" in contract:
            expected_cuts = contract["choice_result_paragraph_backgrounds"]
            actual_cuts = {
                str(index): choice["result_paragraph_backgrounds"]
                for index, choice in enumerate(event.get("choices", []))
                if "result_paragraph_backgrounds" in choice
            }
            if not expected_cuts or expected_cuts != actual_cuts:
                errors.append(
                    f"{event_id} expected result paragraph locations {expected_cuts!r}, "
                    f"got {actual_cuts!r}"
                )
        if "choice_result_backgrounds" in contract:
            expected_results = contract["choice_result_backgrounds"]
            if not isinstance(expected_results, dict) or not expected_results:
                errors.append(
                    f"{event_id} contract choice_result_backgrounds must be a nonempty object"
                )
            else:
                choices = event.get("choices") or []
                for raw_index, expected_background in expected_results.items():
                    try:
                        choice_index = int(raw_index)
                    except (TypeError, ValueError):
                        errors.append(
                            f"{event_id} invalid choice_result_backgrounds index: {raw_index!r}"
                        )
                        continue
                    if choice_index < 0 or choice_index >= len(choices):
                        errors.append(
                            f"{event_id} result background choice index out of range: {choice_index}"
                        )
                        continue
                    actual_background = choices[choice_index].get("result_background")
                    if actual_background != expected_background:
                        errors.append(
                            f"{event_id} choice {choice_index} expected "
                            f"result_background={expected_background!r}, got {actual_background!r}"
                        )
        if "choice_result_portraits" in contract:
            expected_results = contract["choice_result_portraits"]
            if not isinstance(expected_results, dict) or not expected_results:
                errors.append(
                    f"{event_id} contract choice_result_portraits must be a nonempty object"
                )
            else:
                choices = event.get("choices") or []
                for raw_index, expected_portrait in expected_results.items():
                    try:
                        choice_index = int(raw_index)
                    except (TypeError, ValueError):
                        errors.append(
                            f"{event_id} invalid choice_result_portraits index: {raw_index!r}"
                        )
                        continue
                    if not isinstance(expected_portrait, str) or not expected_portrait.strip():
                        errors.append(
                            f"{event_id} choice {choice_index} expected result_portrait "
                            "must be a nonempty id"
                        )
                        continue
                    if choice_index < 0 or choice_index >= len(choices):
                        errors.append(
                            f"{event_id} result portrait choice index out of range: {choice_index}"
                        )
                        continue
                    actual_portrait = choices[choice_index].get("result_portrait")
                    if actual_portrait != expected_portrait:
                        errors.append(
                            f"{event_id} choice {choice_index} expected "
                            f"result_portrait={expected_portrait!r}, got {actual_portrait!r}"
                        )
        if "months" in contract:
            expected_months = normalized_months(contract["months"])
            actual_months = normalized_months((event.get("conditions") or {}).get("month"))
            if actual_months != expected_months:
                errors.append(
                    f"{event_id} expected months={expected_months}, got {actual_months}"
                )

    for item in debt:
        event_id = str(item.get("id", ""))
        issue = str(item.get("issue", "")).strip()
        if not event_id or event_id in debt_ids:
            errors.append(f"duplicate or empty debt id: {event_id!r}")
            continue
        debt_ids.add(event_id)
        if event_id not in all_events:
            errors.append(f"known debt references missing event: {event_id}")
        if not issue:
            errors.append(f"known debt has no issue text: {event_id}")

    covered = contract_ids | debt_ids
    coverage_tags = {str(tag) for tag in manifest.get("tag_coverage", [])}
    for event_id, event in events.items():
        tags = {str(tag) for tag in event.get("tags", []) or []}
        if tags & coverage_tags and event_id not in covered:
            errors.append(
                f"tagged event lacks visual contract/debt row: {event_id} tags={sorted(tags & coverage_tags)}"
            )

    if args.strict and debt:
        errors.append(f"strict mode: {len(debt)} acknowledged visual debt rows remain")

    if errors:
        for error in errors:
            print(f"EVENT_VISUAL_CONTRACT_FAIL {error}")
        return 1

    debt_list = ",".join(sorted(debt_ids)) if debt_ids else "none"
    print(
        "EVENT_VISUAL_CONTRACT_OK "
        f"locked={len(contracts)} tagged_coverage={len(coverage_tags)} "
        f"known_debt={len(debt)} debt_ids={debt_list}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
