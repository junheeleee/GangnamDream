#!/usr/bin/env python3
"""Validate the hidden random-event director against the live event catalog."""

from __future__ import annotations

import json
import re
import sys
from functools import lru_cache
from pathlib import Path
from typing import Any

from event_lifecycle import audit_author_only
import story_schedule
from event_schedule import deferred_follow_ups, deferred_target_ids


ROOT = Path(__file__).resolve().parents[1]
REGISTRY = ROOT / "autoloads" / "DataRegistry.gd"
MANIFEST = ROOT / "content" / "meta" / "event_director.json"
MAIN_GAME = ROOT / "scenes" / "MainGame.gd"
CHAPTER5_CAUSAL_ROUTE = ROOT / "systems" / "Chapter5CausalRoute.gd"
CHAPTER5_FINALE_ROUTE = ROOT / "systems" / "Chapter5FinaleRoute.gd"
EVENT_MANAGER = ROOT / "autoloads" / "EventManager.gd"
EXPECTED_CATALOG_RANDOM = 1180
EXPECTED_DIRECTED_RANDOM = 998
EXPECTED_FOREGROUND_RANDOM = 65
EXPECTED_BRIDGE_RANDOM = 19
# Core V2's authored hidden beats include the First Bill fragments plus the
# fresh-only application Send and pre-plan calculation. They are reached by
# runtime substitution or bundle/story links, never by the random director.
EXPECTED_REGISTERED_EVENTS = 1817
EXPECTED_DIRECT_ONLY_EVENTS = {
    "story_startup_bank_offer",
    "story_month_cash_note",
    "story_month_cash_help",
    "arc_y3_father_avoidance_document",
    "arc_y3_father_deferred_call",
    "v2_hyunsu_player_reachout",
    "v2_hyunsu_study_followup",
    "v2_opening_application_send",
    "v2_opening_return_math",
}
EXPECTED_CALLBACK_TOTAL = 627
EXPECTED_CHAIN_TOTAL = 13
MAX_DORMANT_CALLBACKS = 561
MAX_DORMANT_CHAINS = 0
EXPECTED_PROPERTY_LADDER_INGRESS = {
    "arc_opp_sangchul_lose",
    "arc_opp_sangchul_realty",
    "arc_opp_sangchul_win",
    "inv_ipo_hot_tip",
    "inv_redev_zone_tip",
    "sangchul_tip_redev",
}
# These ordered roots are selected by MainGame's cash/route/receipt router.
# They stay out of the broad foreground allowlist so random selection cannot
# bypass the ladder's thresholds or repeat one of its earned entrances.
EXPECTED_PROPERTY_LADDER_MANUAL_ROOTS = {
    "inv_ipo_hot_tip",
    "inv_redev_zone_tip",
    "sangchul_tip_redev",
}
EXPECTED_REACHABLE_CALLBACKS = {
    "callback_amusement_child_reunion",
    "callback_amusement_photo_found",
    "callback_cafe_stole_gambled_result",
    "callback_chaebol_met_dinner",
    "callback_child_cost_grind",
    "callback_chose_money_father_echo",
    "callback_daeun_breakup_begged_echo",
    "callback_daeun_committed_gangnam_eve",
    "callback_daeun_daily_life_echo",
    "callback_daeun_deferred_silence",
    "callback_daeun_gangnam_first_echo",
    "callback_daeun_married_echo",
    "callback_daeun_supportive_warmth",
    "callback_declined_sangchul_deal_echo",
    "callback_escaped_dirty_trace",
    "callback_father_confession_echo",
    "callback_father_promise",
    "callback_formal_complaint_filed_echo",
    "callback_guarantee_default",
    "callback_guarantee_refused_news",
    "callback_hoesik_caved_reputation",
    "callback_hoesik_left_early_office",
    "callback_hyunsu_departure_meal_echo",
    "callback_interview_lie_confessed_echo",
    "callback_investment_lesson_echo",
    "callback_inv_ipo_hot_tip_lose_listing",
    "callback_inv_ipo_hot_tip_win_listing",
    "callback_jaehyuk_exploited_retaliate",
    "callback_jaehyuk_partnered_reckoning",
    "callback_jaehyuk_reported_witness",
    "callback_jaehyuk_testified_echo",
    "callback_jeonse_auction_insured",
    "callback_jeonse_protected_safe",
    "callback_jeonse_scam_narrow",
    "callback_jiyeon_busan_postcard",
    "callback_jiyeon_honest_referral",
    "callback_jiyeon_together_pressure",
    "callback_jiyeon_took_deal_consequence",
    "callback_kkondae_respect",
    "callback_lied_interview_surfaces",
    "callback_medication_ignored_echo",
    "callback_medication_visited_echo",
    "callback_mindset_investor_echo",
    "callback_mystery_info_reported_outcome",
    "callback_pension_self_fund",
    "callback_recycling_neighbor",
    "callback_redev_bet_failed_result",
    "callback_redev_bet_taken_result",
    "callback_resume_lie_confessed_echo",
    "callback_resume_lie_confessed_outcome",
    "callback_rushed_to_father_echo",
    "callback_sangchul_leveraged_cost",
    "callback_sangchul_tip_lose_awkward",
    "callback_sangchul_tip_win_payoff",
    "callback_sangchul_truth_buried_echo",
    "callback_sent_money_instead_echo",
    "callback_shadow_investors_proposal",
    "callback_tax_windfall",
    "callback_told_daeun_everything_echo",
    "callback_told_daeun_investing_echo",
    "callback_truth_echo",
    "callback_used_sangchul_after_echo",
}
EXPECTED_IMPLICIT_BRIDGE_ROOTS = {
    "amb_idea_stolen_00",
    "anxiety_child_cost_calc",
    "anxiety_pension_crisis",
    "butterfly_resume_lie_caught",
    "callback_jaehyuk_reported_witness",
    "callback_lied_interview_surfaces",
}
EXPECTED_CAUSAL_PRODUCER_ROOTS = EXPECTED_IMPLICIT_BRIDGE_ROOTS | {
    "butterfly_mystery_info_result_scam",
}
EXPECTED_REACHABLE_CHAINS = {
    "chain_banchan_reunion",
    "chain_banchan_reunion_declined",
    "chain_banchan_son",
    "chain_celeb_return",
    "chain_envelope_guilt",
    "chain_envelope_owner_return",
    "chain_exec_interview",
    "chain_exec_meal",
    "chain_exec_meal_arrival",
    "chain_interior_offer",
    "chain_neighbor_civil_servant",
    "chain_neighbor_moving",
    "chain_scammer_again",
}
EXPECTED_CONTENT_DIET = {
    "foreground_min_description_chars": 160,
    "foreground_min_result_chars": 80,
    "material_money_abs": 50000,
    "material_tint_abs": 4,
    "material_stat_abs": 7,
    "material_stats": [
        "mental",
        "health",
        "reputation",
        "social_skill",
        "intelligence",
        "investment_skill",
        "luck",
        "appearance",
    ],
    "excluded_categories": ["comedy"],
    "excluded_id_prefixes": ["korea_"],
    "bridge_min_turn": 25,
    "bridge_single_choice_only": True,
    "bridge_requires_stateful_condition": True,
    "bridge_fallback_event_ids": ["survival_rent_due"],
    "foreground_include_bridge_producers": True,
    "implicit_bridge_root_excluded_tags": ["korea"],
    "foreground_requires_causal_context": True,
}
EXPECTED_REPEATABLE = {
    "convenience_store_meal",
    "delivery_app_temptation",
    "health_insomnia",
}
EXPECTED_DEMO_DECISIONS = [1, 4, 8, 10, 13, 16, 20, 23, 24]
EXPECTED_DEMO_BOSSES = [4, 24]
EXPECTED_DEMO_ECHOES = [6, 9, 17, 21]
EXPECTED_DEMO_SUMMARIES = [4, 12, 24]
EXPECTED_FULL_DECISIONS = [
    29, 35, 37, 45,
    49, 53, 57, 61, 67, 85, 92, 94, 96,
    97, 99, 107, 111, 114, 123, 131, 135, 139, 140,
    145, 149, 153, 157, 161, 164, 167, 169, 174, 177,
    181, 185, 188, 190, 192,
    193, 195, 196, 197, 200, 201, 203, 204, 207, 208, 209,
    210, 211, 212, 215, 216, 217, 219, 220,
    221, 224, 225, 227, 229, 230, 234, 235, 237, 238, 239, 240,
]
EXPECTED_FULL_BOSSES = [45, 92, 140, 192, 237, 240]
EXPECTED_FULL_ECHOES = [
    33, 51, 63, 75, 86, 98, 109, 121, 136,
    151, 159, 171, 184, 199, 231,
]
EXPECTED_FULL_SUMMARIES = [
    36, 48, 60, 72, 84, 96, 108, 120, 132,
    144, 156, 168, 180, 192, 204, 216, 228, 240,
]


def fail(message: str) -> None:
    print(f"ERROR event director: {message}")


def load_registered_events() -> list[dict[str, Any]]:
    source = REGISTRY.read_text(encoding="utf-8")
    try:
        block = source.split("const EVENT_PATHS = [", 1)[1].split("]", 1)[0]
    except IndexError as exc:
        raise RuntimeError("DataRegistry EVENT_PATHS could not be parsed") from exc
    paths = re.findall(r'"res://([^\"]+\.json)"', block)
    events: list[dict[str, Any]] = []
    for relative in paths:
        raw = json.loads((ROOT / relative).read_text(encoding="utf-8"))
        if not isinstance(raw, list):
            raise RuntimeError(f"registered event file is not an array: {relative}")
        for event in raw:
            if not isinstance(event, dict) or not str(event.get("id", "")):
                raise RuntimeError(f"invalid event row in {relative}")
            events.append(event)
    return events


def is_catalog_random(event: dict[str, Any]) -> bool:
    conditions = event.get("conditions", {})
    min_turn = int(conditions.get("min_turn", 1)) if isinstance(conditions, dict) else 1
    return not (
        float(event.get("weight", 1.0)) <= 0.0
        or min_turn >= 9999
        or str(event.get("rarity", "")) == "story"
    )


def follow_up_targets(events: list[dict[str, Any]]) -> set[str]:
    independent = json.loads(MANIFEST.read_text(encoding="utf-8"))["scope"].get("independent_choice_targets", {})
    targets: set[str] = set()
    for event in events:
        direct = str(event.get("follow_up_event", ""))
        if direct:
            targets.add(direct)
        for choice in event.get("choices", []):
            if not isinstance(choice, dict):
                continue
            target = str(choice.get("follow_up_event", ""))
            if target and independent.get(event.get("id")) != target:
                targets.add(target)
            targets.update(deferred_target_ids(choice))
    return targets


@lru_cache(maxsize=1)
def deferred_choice_edges() -> dict[str, set[str]]:
    source = (ROOT / "autoloads" / "GameState.gd").read_text(encoding="utf-8")
    return parse_deferred_choice_edges(source)


def parse_deferred_choice_edges(source: str) -> dict[str, set[str]]:
    """Attribute literal reservations to positive event-ID guards in apply_choice."""
    body = source.split("func apply_choice(", 1)[1].split("\nfunc ", 1)[0]
    event_id = r'event\.get\("id"(?:, "")?\)'
    identity = event_id
    if re.search(r'^\tvar id := str\(' + event_id + r'\)$', body, re.MULTILINE):
        identity = f"(?:{event_id}|id)"
    literal = r'"[a-z0-9_]+"'
    selector = re.compile(
        rf'{identity} (?:== ({literal})|in \[({literal}(?:,\s*{literal})*)\])'
    )
    guards: list[tuple[int, set[str]]] = []
    edges: dict[str, set[str]] = {}
    for line in body.splitlines():
        statement = line.lstrip("\t")
        if not statement or statement.startswith("#"):
            continue
        indent = len(line) - len(statement)
        while guards and guards[-1][0] >= indent:
            guards.pop()
        if statement.startswith(("if ", "elif ")) and statement.endswith(":"):
            condition = statement.split(" ", 1)[1][:-1]
            if " or " not in condition:
                for term in condition.split(" and "):
                    match = selector.fullmatch(term)
                    if match:
                        sources = set(re.findall(r'"([a-z0-9_]+)"', match.group(1) or match.group(2)))
                        if guards:
                            sources &= guards[-1][1]
                        guards.append((indent, sources))
        elif guards:
            target = re.match(r'add_deferred_event\("([a-z0-9_]+)",', statement)
            if target:
                for source_id in guards[-1][1]:
                    edges.setdefault(source_id, set()).add(target.group(1))
    return edges

def event_follow_up_targets(event: dict[str, Any]) -> set[str]:
    targets = set(deferred_choice_edges().get(str(event.get("id", "")), set()))
    for key in ("follow_up_event", "next_event"):
        target = str(event.get(key, ""))
        if target:
            targets.add(target)
    targets.update(deferred_target_ids(event))
    for choice in event.get("choices", []):
        if not isinstance(choice, dict):
            continue
        for key in ("follow_up_event", "next_event"):
            target = str(choice.get(key, ""))
            if target:
                targets.add(target)
        targets.update(deferred_target_ids(choice))
    return targets


def main_game_helper_event_ids(
    source: str, helper_name: str, registered_ids: set[str]
) -> set[str]:
    try:
        helper_block = source.split(f"func {helper_name}(", 1)[1].split(
            "\nfunc ", 1
        )[0]
    except IndexError as exc:
        raise RuntimeError(f"MainGame.{helper_name} could not be parsed") from exc
    return {
        event_id
        for event_id in re.findall(r'"([a-z0-9_]+)"', helper_block)
        if event_id in registered_ids
    }


def year_one_receipt_owned_ids(main_source: str) -> set[str]:
    """Follow the first-year contact, appointment, closing, and January receipt dispatch."""
    film = (ROOT / "systems/YearOneFilm.gd").read_text(encoding="utf-8")
    flow = (ROOT / "systems/FullStoryFlow.gd").read_text(encoding="utf-8")
    constants = dict(re.findall(r'const (\w+) := "(arc_y1_[a-z0-9_]+)"', film))
    owned = set()
    # The menu can replace a scheduled root. Credit its alternatives only
    # while both roots reach the director and the selected ID reaches play.
    slots = story_schedule.read(main_source)
    invitations = slots["first_year_choices"]
    roots = {row["id"] for row in invitations}
    if {constants["REENTRY"], constants["DOOR"]} <= roots and all(edge in main_source for edge in (
        "YEAR_ONE_FILM.options(first_event_id)", "first_event_id = await invitation.selected",
        "event_ids[0] = first_event_id",
    )):
        for symbol, literal in re.findall(r'choices\[(?:(\w+)|"(arc_y1_[a-z0-9_]+)")\] =', film):
            if literal or symbol in constants:
                owned.add(literal or constants[symbol])
    # The second shop visit bypasses the invitation menu. Only count it if the
    # three answers are persisted and actually read on the next shop visit.
    crossing = constants.get("DAEUN")
    state = (ROOT / "autoloads/GameState.gd").read_text(encoding="utf-8")
    story = (ROOT / "scenes/StoryMode.gd").read_text(encoding="utf-8")
    if (crossing and any(row["id"] == crossing and row["when"]["meeting_receipt"]["event"] == "arc_daeun_01_meet"
                         for row in slots["first_year_reunion"])
            and f'if id == "{crossing}":\n\t\tevent_entry["counter_clock"] = true' in state
            and 'event_log.append(event_entry)' in state
            and 'YEAR_ONE_CONTINUITY.with_store_greeting(event_id, desc_raw)' in story
            and '== DAEUN and entry.get("counter_clock", false)' in film
            and 'last = int(entry.get("choice_index", -1))' in film
            and 'line("counter_clock_%d" % last)' in film):
        owned.add(crossing)
    if "YEAR_ONE_FILM.closing_call()" in main_source and "story_queue.append(YEAR_ONE_FILM.CALL)" in main_source:
        owned.add(constants["CALL"])
    if "static func year_one_first_line_outcome()" in flow:
        owned.update(row["id"] for row in slots["first_year_returns"] if "first_line" in row["when"])
    return owned


def scheduled_arc_ids(events: list[dict[str, Any]]) -> set[str]:
    by_id = {str(event["id"]) for event in events}
    choice_counts = {str(event["id"]): len(event.get("choices", [])) for event in events}
    source = MAIN_GAME.read_text(encoding="utf-8")
    try:
        block = source.split("func _next_arc_id(", 1)[1].split("\nfunc ", 1)[0]
    except IndexError as exc:
        raise RuntimeError("MainGame._next_arc_id could not be parsed") from exc
    # Count only returned scenes. The offer ID in the helper is a receipt
    # lookup, and a pending reservation alone cannot open a scene.
    if "_jaehyuk_investment_event_id(" in block:
        try:
            block += "\n" + source.split("func _jaehyuk_investment_event_id(", 1)[1].split("\nfunc ", 1)[0]
        except IndexError as exc:
            raise RuntimeError("Missing Jaehyuk investment follow-up router") from exc
    scheduled = {
        event_id
        for event_id in re.findall(r'\breturn\s+"([^"]+)"', block)
        if event_id in by_id
    }
    for rows in story_schedule.read().values():
        for row in rows:
            prior = row["when"].get("unless_read", [])
            for event in (row["when"].get("meeting_receipt", {}).get("event"),
                          row["when"].get("closed_visit", {}).get("after"),
                          *([prior] if isinstance(prior, str) else prior)):
                if event and event not in by_id:
                    raise ValueError(f"Unregistered reading before {row['id']}: {event}")
            answer = row["when"].get("choice_receipt")
            if answer and answer["index"] >= choice_counts.get(answer["event"], 0):
                raise ValueError(f"Unregistered choice before {row['id']}: {answer}")
            previous = row["when"].get("week_after_choice")
            if previous and previous not in by_id:
                raise ValueError(f"Unregistered choice before {row['id']}: {previous}")
        for event_id in story_schedule.targets(rows):
            if event_id not in by_id:
                raise ValueError(f"Unregistered story schedule target: {event_id}")
            scheduled.add(event_id)
    # Chapter 4 uses small typed routers so its relationship and medical
    # variants remain readable. Their literal event IDs are product ingress,
    # even though _next_arc_id returns the helper result rather than a literal.
    for helper_name in (
        "_story_graph_contract_event_id",
        "_property_ladder_event_id",
        "_chapter_four_causal_arc_id",
        "_chapter_four_father_outcome_id",
    ):
        scheduled.update(main_game_helper_event_ids(source, helper_name, by_id))
    scheduled.update(year_one_receipt_owned_ids(source))
    if 'CHAPTER5_FINALE_ROUTE.live_outbound(' in source:
        finale = (ROOT / "systems/Chapter5FinaleRoute.gd").read_text(encoding="utf-8")
        scheduled.update(set(re.findall(r'const JIYEON_OUTBOUND := "([a-z_0-9]+)"', finale)) & by_id)
    # A live scheduler root may be replaced by a monotonic-state variant in
    # EventManager. Treat those explicit target literals as product ingress so
    # state/visual/audio audits cannot silently omit the replacement scene.
    event_manager_source = EVENT_MANAGER.read_text(encoding="utf-8")
    try:
        variant_block = event_manager_source.split(
            "const FATHER_PASSED_EVENT_VARIANTS := {", 1
        )[1].split("}", 1)[0]
    except IndexError as exc:
        raise RuntimeError(
            "EventManager.FATHER_PASSED_EVENT_VARIANTS could not be parsed"
        ) from exc
    scheduled.update(
        event_id
        for event_id in re.findall(
            r':\s*(?:\\\s*)?"([a-z0-9_]+)"', variant_block
        )
        if event_id in by_id
    )
    # The startup router also inspects prerequisite receipts. Only its actual
    # returned scene IDs are new roots.
    startup_body = source.split("func _full_story_startup_offer_id(", 1)[1].split("\nfunc ", 1)[0]
    scheduled.update(re.findall(r'^\s*return "([a-z0-9_]+)"', startup_body, re.MULTILINE))
    chapter5_source = CHAPTER5_CAUSAL_ROUTE.read_text(encoding="utf-8")
    try:
        owned_block = chapter5_source.split(
            "const OWNED_EVENT_IDS:", 1)[1].split("]", 1)[0]
    except IndexError as exc:
        raise RuntimeError(
            "Chapter5CausalRoute.OWNED_EVENT_IDS could not be parsed") from exc
    scheduled.update(
        event_id
        for event_id in re.findall(r'"([a-z0-9_]+)"', owned_block)
        if event_id in by_id
    )
    chapter5_finale_source = CHAPTER5_FINALE_ROUTE.read_text(encoding="utf-8")
    for const_name, expected_count in (
        ("OWNED_EVENT_IDS", 11),
        ("GENERAL_OWNED_EVENT_IDS", 8),
    ):
        match = re.search(
            rf"const\s+{const_name}[^=]*=\s*\[(.*?)\n\]",
            chapter5_finale_source,
            re.S,
        )
        if match is None:
            raise RuntimeError(
                f"Chapter5FinaleRoute.{const_name} could not be parsed")
        owned_ids = re.findall(r'"([a-z0-9_]+)"', match.group(1))
        if len(owned_ids) != expected_count or len(set(owned_ids)) != expected_count:
            raise RuntimeError(
                f"Chapter5FinaleRoute.{const_name} exact inventory drifted")
        scheduled.update(event_id for event_id in owned_ids if event_id in by_id)
    return scheduled


def exposed_event_reachability(
    events: list[dict[str, Any]], manifest: dict[str, Any]
) -> tuple[set[str], set[str]]:
    """Return runtime roots and their explicit/deferred follow-up closure."""
    by_id = {str(event["id"]): event for event in events}
    content_diet = manifest.get("content_diet", {})
    roots = {
        str(event_id)
        for key in ("foreground_event_ids", "bridge_event_ids")
        for event_id in content_diet.get(key, [])
        if str(event_id) in by_id
    }
    roots |= scheduled_arc_ids(events)

    reachable = set(roots)
    pending = list(roots)
    while pending:
        source_id = pending.pop()
        for target_id in event_follow_up_targets(by_id[source_id]):
            if target_id not in by_id or target_id in reachable:
                continue
            reachable.add(target_id)
            pending.append(target_id)
    return roots, reachable


def delayed_event_reachability(
    events: list[dict[str, Any]], manifest: dict[str, Any]
) -> tuple[set[str], set[str], set[str], set[str]]:
    by_id = {str(event["id"]): event for event in events}
    callback_ids = {
        event_id for event_id in by_id if event_id.startswith("callback_")
    }
    chain_ids = {event_id for event_id in by_id if event_id.startswith("chain_")}
    delayed_ids = callback_ids | chain_ids
    content_diet = manifest.get("content_diet", {})
    exposed_ids = {
        str(event_id)
        for key in ("foreground_event_ids", "bridge_event_ids")
        for event_id in content_diet.get(key, [])
        if str(event_id) in by_id
    }
    scheduler_ids = scheduled_arc_ids(events)

    enabled_ids = exposed_ids | scheduler_ids
    reachable = (enabled_ids - delayed_ids) | (callback_ids & enabled_ids)
    explicit_chain_targets: set[str] = set()

    def drain_explicit_edges(pending: list[str]) -> None:
        while pending:
            source_id = pending.pop()
            for target in event_follow_up_targets(by_id[source_id]):
                if target not in by_id:
                    continue
                if target in chain_ids:
                    explicit_chain_targets.add(target)
                if target in reachable:
                    continue
                reachable.add(target)
                pending.append(target)

    drain_explicit_edges(list(reachable))

    producers_by_flag: dict[str, set[str]] = {}
    for event in events:
        for flag in event_produced_flags(event):
            producers_by_flag.setdefault(flag, set()).add(str(event["id"]))

    # Chain rows are random-pool consumers of prior flags, not standalone roots.
    # An allowlisted chain is live only when every required flag can be produced
    # by an already reachable event. Explicit follow-ups remain valid entrances.
    chain_candidates = (chain_ids & enabled_ids) | explicit_chain_targets
    while True:
        newly_reachable: list[str] = []
        for event_id in sorted(chain_candidates - reachable):
            required_flags = bridge_condition_flags(by_id[event_id])
            has_reachable_producers = all(
                bool(producers_by_flag.get(flag, set()) & reachable)
                for flag in required_flags
            )
            if event_id in explicit_chain_targets \
                    or (required_flags and has_reachable_producers) \
                    or not required_flags:
                reachable.add(event_id)
                newly_reachable.append(event_id)
        if not newly_reachable:
            break
        drain_explicit_edges(newly_reachable)
        chain_candidates |= explicit_chain_targets

    return (
        callback_ids,
        chain_ids,
        reachable & callback_ids,
        reachable & chain_ids,
    )


def is_directed_random(
    event: dict[str, Any], manifest: dict[str, Any], direct_targets: set[str]
) -> bool:
    event_id = str(event.get("id", ""))
    scope = manifest.get("scope", {})
    prefixes = tuple(str(value) for value in scope.get("excluded_id_prefixes", []))
    return (
        str(event.get("category", "")) != "story"
        and str(event.get("rarity", "")) != "story"
        and float(event.get("weight", 1.0)) > 0.0
        and not event_id.startswith(prefixes)
        and not (scope.get("exclude_follow_up_targets", True) and event_id in direct_targets)
    )


def event_has_follow_up(event: dict[str, Any]) -> bool:
    if str(event.get("follow_up_event", "")) or deferred_follow_ups(event):
        return True
    return any(
        str(choice.get("follow_up_event", ""))
        or deferred_follow_ups(choice)
        for choice in event.get("choices", [])
        if isinstance(choice, dict)
    )


def event_has_stateful_condition(event: dict[str, Any]) -> bool:
    conditions = event.get("conditions", {})
    return isinstance(conditions, dict) and any(
        str(key) not in {"min_turn", "max_turn"} for key in conditions
    )


def event_produced_flags(event: dict[str, Any]) -> set[str]:
    return {
        str(flag)
        for choice in event.get("choices", [])
        if isinstance(choice, dict)
        for flag in choice.get("flags", [])
        if str(flag)
    }


def bridge_condition_flags(event: dict[str, Any]) -> set[str]:
    conditions = event.get("conditions", {})
    if not isinstance(conditions, dict):
        return set()
    result: set[str] = set()
    if str(conditions.get("flag", "")):
        result.add(str(conditions["flag"]))
    for key in ("flags_all", "flags_any"):
        result.update(str(flag) for flag in conditions.get(key, []) if str(flag))
    return result


def choice_material_signature(choice: dict[str, Any]) -> str:
    payload = {
        "effects": choice.get("effects", {}),
        "flags": choice.get("flags", []),
        "follow_up_event": choice.get("follow_up_event", ""),
        "deferred_follow_up": choice.get("deferred_follow_up", ""),
        "route": choice.get("route", ""),
        "tendency": choice.get("tendency", {}),
        "give_items": choice.get("give_items", []),
        "clues": choice.get("clues", []),
        "relationship_effects": choice.get("relationship_effects", []),
        "investment_effects": choice.get("investment_effects", []),
    }
    return json.dumps(payload, ensure_ascii=False, sort_keys=True)


def choice_has_material_stake(
    choice: dict[str, Any], rules: dict[str, Any]
) -> bool:
    effects = choice.get("effects", {})
    if not isinstance(effects, dict):
        effects = {}
    if abs(float(effects.get("money", 0.0))) >= float(rules["material_money_abs"]):
        return True
    if abs(float(effects.get("tint", 0.0))) >= float(rules["material_tint_abs"]):
        return True
    threshold = float(rules["material_stat_abs"])
    if any(
        abs(float(effects.get(str(stat), 0.0))) >= threshold
        for stat in rules["material_stats"]
    ):
        return True
    for key in (
        "flags",
        "route",
        "tendency",
        "give_items",
        "clues",
        "relationship_effects",
        "investment_effects",
    ):
        if choice.get(key):
            return True
    return False


def event_has_material_choice_contrast(
    event: dict[str, Any], rules: dict[str, Any]
) -> bool:
    choices = [choice for choice in event.get("choices", []) if isinstance(choice, dict)]
    if len(choices) < 2 or len(choices) != len(event.get("choices", [])):
        return False
    signatures = {choice_material_signature(choice) for choice in choices}
    return len(signatures) >= 2 and any(
        choice_has_material_stake(choice, rules) for choice in choices
    )


def event_passes_content_exclusions(
    event: dict[str, Any], rules: dict[str, Any]
) -> bool:
    if str(event.get("category", "")) in rules["excluded_categories"]:
        return False
    event_id = str(event.get("id", ""))
    return not any(
        event_id.startswith(str(prefix)) for prefix in rules["excluded_id_prefixes"]
    )


def meets_foreground_source_contract(
    event: dict[str, Any], manifest: dict[str, Any], direct_targets: set[str],
    bridge_trigger_flags: set[str],
) -> bool:
    if not is_directed_random(event, manifest, direct_targets):
        return False
    rules = manifest.get("content_diet", {})
    if not isinstance(rules, dict) or not event_passes_content_exclusions(event, rules):
        return False
    if event_has_follow_up(event):
        return True
    if bool(rules.get("foreground_include_bridge_producers", True)):
        excluded_tags = {
            str(tag) for tag in rules.get("implicit_bridge_root_excluded_tags", [])
        }
        event_tags = {str(tag) for tag in event.get("tags", [])}
        if not (event_tags & excluded_tags) \
                and event_produced_flags(event) & bridge_trigger_flags \
                and event_has_material_choice_contrast(event, rules):
            return True
    choices = event.get("choices", [])
    if not isinstance(choices, list) or len(choices) < 2:
        return False
    if len(str(event.get("description", ""))) < int(
        rules["foreground_min_description_chars"]
    ):
        return False
    if any(
        not isinstance(choice, dict)
        or len(str(choice.get("result_text", "")))
        < int(rules["foreground_min_result_chars"])
        for choice in choices
    ):
        return False
    return event_has_material_choice_contrast(event, rules)


def meets_bridge_source_contract(
    event: dict[str, Any], manifest: dict[str, Any], direct_targets: set[str]
) -> bool:
    if not is_directed_random(event, manifest, direct_targets):
        return False
    rules = manifest.get("content_diet", {})
    if not isinstance(rules, dict) or not event_passes_content_exclusions(event, rules):
        return False
    choices = event.get("choices", [])
    if not isinstance(choices, list) or len(choices) != 1:
        return False
    if event_has_follow_up(event) or not event_has_stateful_condition(event):
        return False
    choice = choices[0]
    return isinstance(choice, dict) and bool(str(choice.get("result_text", "")))


def is_foreground_random(
    event: dict[str, Any], manifest: dict[str, Any], direct_targets: set[str]
) -> bool:
    if not is_directed_random(event, manifest, direct_targets):
        return False
    rules = manifest.get("content_diet", {})
    return isinstance(rules, dict) and str(event.get("id", "")) in rules.get(
        "foreground_event_ids", []
    )


def is_bridge_random(
    event: dict[str, Any], manifest: dict[str, Any], direct_targets: set[str]
) -> bool:
    if not is_directed_random(event, manifest, direct_targets):
        return False
    rules = manifest.get("content_diet", {})
    return isinstance(rules, dict) and str(event.get("id", "")) in rules.get(
        "bridge_event_ids", []
    )


def validate_multiplier_map(value: Any, owner: str, errors: list[str]) -> None:
    if not isinstance(value, dict):
        errors.append(f"{owner} category_multipliers must be an object")
        return
    for category, multiplier in value.items():
        if not isinstance(category, str) or not category:
            errors.append(f"{owner} has an empty category key")
        if not isinstance(multiplier, (int, float)) or not 0.25 <= float(multiplier) <= 2.0:
            errors.append(f"{owner}.{category} multiplier outside 0.25..2.0")


def validate_manifest(manifest: dict[str, Any], events: list[dict[str, Any]]) -> list[str]:
    errors: list[str] = []
    by_id = {str(event["id"]): event for event in events}
    direct_targets = follow_up_targets(events)
    try:
        property_ladder_ingress = main_game_helper_event_ids(
            MAIN_GAME.read_text(encoding="utf-8"),
            "_property_ladder_event_id",
            set(by_id),
        )
    except (OSError, RuntimeError) as exc:
        errors.append(str(exc))
        property_ladder_ingress = set()
    if property_ladder_ingress != EXPECTED_PROPERTY_LADDER_INGRESS:
        errors.append(
            "property ladder ingress drifted: "
            f"expected {sorted(EXPECTED_PROPERTY_LADDER_INGRESS)}, "
            f"got {sorted(property_ladder_ingress)}"
        )
    property_ladder_manual_roots = (
        property_ladder_ingress & EXPECTED_PROPERTY_LADDER_MANUAL_ROOTS
    )

    if manifest.get("schema") != 1:
        errors.append("schema must be 1")
    default = manifest.get("default_policy", {})
    if not isinstance(default, dict) or default.get("once_per_run") is not True:
        errors.append("default policy must be once_per_run=true")
    if int(default.get("max_per_run", 0)) != 1:
        errors.append("default max_per_run must be 1")
    if int(default.get("cooldown", 0)) < 3:
        errors.append("default cooldown must be at least 3")
    if float(default.get("repeat_decay", 0.0)) != 1.0:
        errors.append("default repeat decay must be 1.0")

    recent = manifest.get("recent_action", {})
    if not isinstance(recent, dict):
        errors.append("recent_action must be an object")
    else:
        if abs(float(recent.get("max_multiplier", 0.0)) - 2.6) > 0.0001:
            errors.append("latest action echo must remain 2.6x")
        if abs(float(recent.get("prior_week_strength", 0.0)) - 0.55) > 0.0001:
            errors.append("prior-week action strength must remain 0.55")
        if abs(float(recent.get("prior_week_multiplier", 0.0)) - 1.88) > 0.0001:
            errors.append("prior-week action echo must remain 1.88x")

    content_diet = manifest.get("content_diet", {})
    if not isinstance(content_diet, dict):
        errors.append("content_diet must be an object")
    else:
        for key, expected in EXPECTED_CONTENT_DIET.items():
            if content_diet.get(key) != expected:
                errors.append(f"content_diet.{key} drifted")
        expected_bridge_ids = sorted(
            str(event["id"])
            for event in events
            if meets_bridge_source_contract(event, manifest, direct_targets)
        )
        bridge_trigger_flags = {
            flag
            for event_id in expected_bridge_ids
            for flag in bridge_condition_flags(by_id[event_id])
        }
        expected_foreground_ids = sorted(
            str(event["id"])
            for event in events
            if str(event["id"]) not in property_ladder_manual_roots
            if meets_foreground_source_contract(
                event, manifest, direct_targets, bridge_trigger_flags
            )
        )
        implicit_bridge_roots = {
            str(event["id"])
            for event in events
            if str(event["id"]) in expected_foreground_ids
            and event_produced_flags(event) & bridge_trigger_flags
            and not event_has_follow_up(event)
        }
        causal_producer_roots = {
            str(event["id"])
            for event in events
            if str(event["id"]) in expected_foreground_ids
            and event_produced_flags(event) & bridge_trigger_flags
        }
        if implicit_bridge_roots != EXPECTED_IMPLICIT_BRIDGE_ROOTS:
            errors.append(
                "implicit bridge roots drifted: "
                f"expected {sorted(EXPECTED_IMPLICIT_BRIDGE_ROOTS)}, "
                f"got {sorted(implicit_bridge_roots)}"
            )
        if causal_producer_roots != EXPECTED_CAUSAL_PRODUCER_ROOTS:
            errors.append(
                "causal producer roots drifted: "
                f"expected {sorted(EXPECTED_CAUSAL_PRODUCER_ROOTS)}, "
                f"got {sorted(causal_producer_roots)}"
            )
        actual_foreground_ids = content_diet.get("foreground_event_ids", [])
        actual_bridge_ids = content_diet.get("bridge_event_ids", [])
        if actual_foreground_ids != expected_foreground_ids:
            errors.append("foreground_event_ids no longer match the KO source quality audit")
        if actual_bridge_ids != expected_bridge_ids:
            errors.append("bridge_event_ids no longer match the safe one-choice audit")

    pacing = manifest.get("demo_pacing", {})
    if not isinstance(pacing, dict):
        errors.append("demo_pacing must be an object")
    else:
        if int(pacing.get("min_turn", 0)) != 1 or int(pacing.get("max_turn", 0)) != 24:
            errors.append("demo_pacing must cover turns 1..24 exactly")
        expected_lists = {
            "decision_weeks": EXPECTED_DEMO_DECISIONS,
            "boss_weeks": EXPECTED_DEMO_BOSSES,
            "echo_weeks": EXPECTED_DEMO_ECHOES,
            "full_summary_weeks": EXPECTED_DEMO_SUMMARIES,
        }
        for key, expected in expected_lists.items():
            actual = pacing.get(key, [])
            if actual != expected:
                errors.append(f"demo_pacing.{key} drifted: expected {expected}, got {actual}")
            if not isinstance(actual, list) or any(
                not isinstance(turn, int) or turn < 1 or turn > 24 for turn in actual
            ):
                errors.append(f"demo_pacing.{key} must contain only turns 1..24")
        decisions = set(pacing.get("decision_weeks", []))
        bosses = set(pacing.get("boss_weeks", []))
        echoes = set(pacing.get("echo_weeks", []))
        if not 8 <= len(decisions) <= 10:
            errors.append("demo pacing must expose 8..10 direct decision weeks")
        if len(bosses) != 2 or not bosses.issubset(decisions):
            errors.append("demo pacing must expose two bosses inside decision weeks")
        if not 3 <= len(echoes) <= 5 or decisions & echoes:
            errors.append("demo pacing must expose 3..5 echoes outside decision weeks")
        if any(turn % 4 != 0 for turn in pacing.get("full_summary_weeks", [])):
            errors.append("full demo summaries must land on month-end turns")

    full_pacing = manifest.get("full_run_pacing", {})
    if not isinstance(full_pacing, dict):
        errors.append("full_run_pacing must be an object")
    else:
        if int(full_pacing.get("min_turn", 0)) != 25 \
                or int(full_pacing.get("max_turn", 0)) != 240:
            errors.append("full_run_pacing must cover turns 25..240 exactly")
        expected_full_lists = {
            "decision_weeks": EXPECTED_FULL_DECISIONS,
            "boss_weeks": EXPECTED_FULL_BOSSES,
            "echo_weeks": EXPECTED_FULL_ECHOES,
            "full_summary_weeks": EXPECTED_FULL_SUMMARIES,
        }
        for key, expected in expected_full_lists.items():
            actual = full_pacing.get(key, [])
            if actual != expected:
                errors.append(f"full_run_pacing.{key} drifted: expected {expected}, got {actual}")
            if not isinstance(actual, list) or any(
                not isinstance(turn, int) or turn < 25 or turn > 240 for turn in actual
            ):
                errors.append(f"full_run_pacing.{key} must contain only turns 25..240")
        full_decisions = set(full_pacing.get("decision_weeks", []))
        full_bosses = set(full_pacing.get("boss_weeks", []))
        full_echoes = set(full_pacing.get("echo_weeks", []))
        if not full_bosses.issubset(full_decisions):
            errors.append("full-run bosses must be direct decision weeks")
        if full_decisions & full_echoes:
            errors.append("full-run echo weeks must not overlap direct decisions")
        if any(turn % 4 != 0 for turn in full_pacing.get("full_summary_weeks", [])):
            errors.append("full-run summaries must land on month-end turns")
        all_decisions = set(EXPECTED_DEMO_DECISIONS) | full_decisions
        chapter_counts = [
            sum((chapter - 1) * 48 < turn <= chapter * 48 for turn in all_decisions)
            for chapter in range(1, 6)
        ]
        if chapter_counts != [13, 9, 10, 15, 31]:
            errors.append(f"chapter direct-decision counts drifted: {chapter_counts}")
        if not 72 <= len(all_decisions) <= 80:
            errors.append(f"full run must expose 72..80 direct weeks, got {len(all_decisions)}")

    scope = manifest.get("scope", {})
    if scope.get("excluded_id_prefixes") != ["arc_"]:
        errors.append("scope must exclude scheduled arc_ ids")
    if scope.get("exclude_follow_up_targets") is not True:
        errors.append("scope must exclude direct follow-up and deferred targets")

    chapters = manifest.get("chapter_windows", [])
    if not isinstance(chapters, list) or len(chapters) != 5:
        errors.append("chapter_windows must contain five rows")
    else:
        expected_start = 1
        for index, row in enumerate(chapters):
            if not isinstance(row, dict):
                errors.append(f"chapter row {index} is not an object")
                continue
            start = int(row.get("min_turn", -1))
            end = int(row.get("max_turn", -1))
            if start != expected_start or end < start:
                errors.append(f"chapter {row.get('id', index)} is not contiguous at turn {expected_start}")
            expected_start = end + 1
            validate_multiplier_map(row.get("category_multipliers"), f"chapter.{row.get('id', index)}", errors)
        if expected_start != 241:
            errors.append("chapter windows must cover turns 1..240 exactly")

    bands = manifest.get("asset_bands", [])
    if not isinstance(bands, list) or len(bands) != 5:
        errors.append("asset_bands must contain five rows")
    else:
        previous_max: float | None = None
        for index, row in enumerate(bands):
            if not isinstance(row, dict):
                errors.append(f"asset band {index} is not an object")
                continue
            minimum = float(row["min_assets"]) if "min_assets" in row else None
            maximum = float(row["max_assets"]) if "max_assets" in row else None
            if index == 0 and minimum is not None:
                errors.append("first asset band must be open below")
            if index > 0 and minimum != previous_max:
                errors.append(f"asset band {row.get('id', index)} does not meet previous ceiling")
            if maximum is not None and minimum is not None and maximum <= minimum:
                errors.append(f"asset band {row.get('id', index)} has an invalid range")
            if index < len(bands) - 1 and maximum is None:
                errors.append(f"asset band {row.get('id', index)} needs a ceiling")
            if index == len(bands) - 1 and maximum is not None:
                errors.append("last asset band must be open above")
            previous_max = maximum
            validate_multiplier_map(row.get("category_multipliers"), f"assets.{row.get('id', index)}", errors)

    employment = manifest.get("employment", {})
    if not isinstance(employment, dict):
        errors.append("employment must be an object")
    else:
        for state in ("unemployed", "employed"):
            row = employment.get(state, {})
            if not isinstance(row, dict):
                errors.append(f"employment.{state} must be an object")
            else:
                validate_multiplier_map(row.get("category_multipliers"), f"employment.{state}", errors)
        for key in ("requires_job_tags", "requires_no_job_tags"):
            if not isinstance(employment.get(key), list):
                errors.append(f"employment.{key} must be an array")

    relationships = manifest.get("relationships", {})
    if not isinstance(relationships, dict):
        errors.append("relationships must be an object")
    else:
        named = relationships.get("named_cast_tags", [])
        if not isinstance(named, list) or not named:
            errors.append("named_cast_tags must be a non-empty array")
        introductions = relationships.get("introduction_events", {})
        if not isinstance(introductions, dict):
            errors.append("introduction_events must be an object")
        else:
            for person_id, event_ids in introductions.items():
                if person_id not in named:
                    errors.append(f"introduction owner {person_id} is not a named cast tag")
                for event_id in event_ids:
                    if event_id not in by_id or not is_directed_random(by_id[event_id], manifest, direct_targets):
                        errors.append(f"cast introduction is not in the directed pool: {event_id}")
                    elif person_id not in by_id[event_id].get("tags", []):
                        errors.append(f"cast introduction {event_id} lacks tag {person_id}")

    repeatable = manifest.get("repeatable_events", {})
    if not isinstance(repeatable, dict) or set(repeatable) != EXPECTED_REPEATABLE:
        errors.append("repeatable_events must contain only the three approved everyday events")
    else:
        for event_id, policy in repeatable.items():
            if event_id not in by_id or not is_directed_random(by_id[event_id], manifest, direct_targets):
                errors.append(f"repeatable event is not in the directed pool: {event_id}")
                continue
            if int(policy.get("max_per_run", 0)) != 2:
                errors.append(f"{event_id} max_per_run must be 2")
            if int(policy.get("cooldown", 0)) < 24:
                errors.append(f"{event_id} cooldown must be at least 24 weeks")
            if abs(float(policy.get("repeat_decay", 0.0)) - 0.35) > 0.0001:
                errors.append(f"{event_id} repeat_decay must be 0.35")
    context = manifest.get("context_requirements", {})
    expected_context = {
        "delivery_app_temptation": {"has_job": True},
        "romance_034": {"has_job": True},
        "romance_045": {"active_romance": True},
        "health_back_pain": {"housing_in": ["gosiwon"]},
        "rare_goshiwon_neighbor_success": {"housing_in": ["gosiwon"]},
    }
    if context != expected_context:
        errors.append("explicit job, romance, and goshiwon contradiction gates drifted")
    return errors


def main() -> int:
    try:
        manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
        registered_events = load_registered_events()
        lifecycle = audit_author_only(ROOT)
    except (OSError, ValueError, RuntimeError) as exc:
        fail(str(exc))
        return 1
    if not isinstance(manifest, dict):
        fail("manifest root must be an object")
        return 1

    lifecycle_errors = [
        f"author-only lifecycle: {message}" for message in lifecycle.errors
    ]
    registered_ids = {str(event["id"]) for event in registered_events}
    if registered_ids != set(lifecycle.packaged_event_ids):
        missing = sorted(set(lifecycle.packaged_event_ids) - registered_ids)
        extra = sorted(registered_ids - set(lifecycle.packaged_event_ids))
        lifecycle_errors.append(
            "registered/package event IDs differ: "
            f"missing={missing[:8]} extra={extra[:8]}"
        )
    events = [
        event
        for event in registered_events
        if str(event["id"]) in lifecycle.product_event_ids
    ]

    errors = validate_manifest(manifest, events)
    reservations = deferred_choice_edges()
    for founder_event in ("drama_startup_offer", "startup_opportunity"):
        if "startup_first_user_traction" not in reservations.get(founder_event, set()):
            errors.append(f"{founder_event} lost its deferred first-customer visit")
    errors.extend(lifecycle_errors)
    catalog_random = [event for event in events if is_catalog_random(event)]
    direct_targets = follow_up_targets(events)
    directed_random = [
        event for event in events if is_directed_random(event, manifest, direct_targets)
    ]
    foreground_random = [
        event for event in events if is_foreground_random(event, manifest, direct_targets)
    ]
    bridge_random = [
        event for event in events if is_bridge_random(event, manifest, direct_targets)
    ]
    try:
        callback_ids, chain_ids, reachable_callbacks, reachable_chains = \
            delayed_event_reachability(events, manifest)
    except RuntimeError as exc:
        errors.append(str(exc))
        callback_ids, chain_ids = set(), set()
        reachable_callbacks, reachable_chains = set(), set()
    if len(events) != EXPECTED_REGISTERED_EVENTS:
        errors.append(
            "registered event count drifted: "
            f"expected {EXPECTED_REGISTERED_EVENTS}, got {len(events)}"
        )
    by_id = {str(event["id"]): event for event in events}
    for event_id in sorted(EXPECTED_DIRECT_ONLY_EVENTS):
        event = by_id.get(event_id)
        if event is None:
            errors.append(f"direct-only V2 event is not registered: {event_id}")
            continue
        if (
            not bool(event.get("hidden", False))
            or float(event.get("weight", 1.0)) != 0.0
            or int(event.get("conditions", {}).get("min_turn", 0)) != 9999
        ):
            errors.append(
                f"direct-only V2 event can leak into random scheduling: {event_id}"
            )
        if any(
            str(candidate["id"]) == event_id
            for pool in (
                catalog_random,
                directed_random,
                foreground_random,
                bridge_random,
            )
            for candidate in pool
        ):
            errors.append(f"direct-only V2 event entered a random pool: {event_id}")
    if len(catalog_random) != EXPECTED_CATALOG_RANDOM:
        errors.append(
            f"catalog random count drifted: expected {EXPECTED_CATALOG_RANDOM}, got {len(catalog_random)}"
        )
    if len(directed_random) != EXPECTED_DIRECTED_RANDOM:
        errors.append(
            f"runtime directed count drifted: expected {EXPECTED_DIRECTED_RANDOM}, got {len(directed_random)}"
        )
    if len(foreground_random) != EXPECTED_FOREGROUND_RANDOM:
        errors.append(
            "foreground random count drifted: "
            f"expected {EXPECTED_FOREGROUND_RANDOM}, got {len(foreground_random)}"
        )
    if len(bridge_random) != EXPECTED_BRIDGE_RANDOM:
        errors.append(
            f"bridge random count drifted: expected {EXPECTED_BRIDGE_RANDOM}, got {len(bridge_random)}"
        )
    overlap = {
        str(event["id"]) for event in foreground_random
    } & {str(event["id"]) for event in bridge_random}
    if overlap:
        errors.append(f"foreground and bridge pools overlap: {sorted(overlap)}")
    if len(callback_ids) != EXPECTED_CALLBACK_TOTAL:
        errors.append(
            "callback corpus count drifted: "
            f"expected {EXPECTED_CALLBACK_TOTAL}, got {len(callback_ids)}"
        )
    if len(chain_ids) != EXPECTED_CHAIN_TOTAL:
        errors.append(
            f"chain corpus count drifted: expected {EXPECTED_CHAIN_TOTAL}, got {len(chain_ids)}"
        )
    missing_reachable = EXPECTED_REACHABLE_CALLBACKS - reachable_callbacks
    if missing_reachable:
        errors.append(
            "previously reachable callbacks became dormant: "
            f"{sorted(missing_reachable)}"
        )
    if reachable_chains != EXPECTED_REACHABLE_CHAINS:
        errors.append(
            "reachable chain corpus drifted: "
            f"expected {sorted(EXPECTED_REACHABLE_CHAINS)}, "
            f"got {sorted(reachable_chains)}"
        )
    dormant_callbacks = callback_ids - reachable_callbacks
    dormant_chains = chain_ids - reachable_chains
    if len(dormant_callbacks) > MAX_DORMANT_CALLBACKS:
        errors.append(
            "dormant callback corpus increased: "
            f"baseline<={MAX_DORMANT_CALLBACKS}, got {len(dormant_callbacks)}"
        )
    if len(dormant_chains) > MAX_DORMANT_CHAINS:
        errors.append(
            "dormant chain corpus increased: "
            f"baseline<={MAX_DORMANT_CHAINS}, got {len(dormant_chains)}"
        )

    if errors:
        for message in errors:
            fail(message)
        return 1
    print(
        "WARNING event director: dormant delayed corpus remains pending design "
        f"callback={len(dormant_callbacks)} chain={len(dormant_chains)}"
    )
    print(
        "EVENT_DIRECTOR_AUDIT_OK "
        f"events={len(events)} catalog_random={len(catalog_random)} "
        f"directed_random={len(directed_random)} once={len(directed_random) - len(EXPECTED_REPEATABLE)} "
        f"foreground={len(foreground_random)} bridge={len(bridge_random)} "
        f"bridge_roots={len(EXPECTED_IMPLICIT_BRIDGE_ROOTS)} "
        f"causal_roots={len(EXPECTED_CAUSAL_PRODUCER_ROOTS)} "
        f"repeatable={len(EXPECTED_REPEATABLE)} "
        f"callback_reachable={len(reachable_callbacks)} "
        f"chain_reachable={len(reachable_chains)} chapters=5 asset_bands=5"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
