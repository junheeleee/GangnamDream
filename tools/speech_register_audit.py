#!/usr/bin/env python3
"""Lock the authored Korean speech-register repairs from ORDER-45."""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
EVENT_ROOT = ROOT / "content" / "events"
EVENT_ROOT_EN = ROOT / "content" / "events_en"
ENDING_PATHS = {
    "ko": ROOT / "content" / "endings.json",
    "en": ROOT / "content" / "endings_en.json",
}


def flatten_strings(value: Any) -> list[str]:
    if isinstance(value, str):
        return [value]
    if isinstance(value, list):
        result: list[str] = []
        for item in value:
            result.extend(flatten_strings(item))
        return result
    if isinstance(value, dict):
        result = []
        for item in value.values():
            result.extend(flatten_strings(item))
        return result
    return []


def iter_string_paths(
    value: Any, path: tuple[str | int, ...] = ()
) -> list[tuple[tuple[str | int, ...], str]]:
    if isinstance(value, str):
        return [(path, value)]
    result: list[tuple[tuple[str | int, ...], str]] = []
    if isinstance(value, list):
        for index, item in enumerate(value):
            result.extend(iter_string_paths(item, path + (index,)))
    elif isinstance(value, dict):
        for key, item in value.items():
            result.extend(iter_string_paths(item, path + (key,)))
    return result


def value_at_path(value: Any, path: tuple[str | int, ...]) -> Any:
    current = value
    for part in path:
        if not isinstance(current, (dict, list)):
            return None
        try:
            current = current[part]
        except (IndexError, KeyError, TypeError):
            return None
    return current


def load_events(event_root: Path) -> dict[str, tuple[str, dict[str, Any]]]:
    events: dict[str, tuple[str, dict[str, Any]]] = {}
    errors: list[str] = []
    for path in sorted(event_root.glob("*.json")):
        payload = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(payload, list):
            errors.append(f"{path.name}: root is not an array")
            continue
        for event in payload:
            if not isinstance(event, dict) or not isinstance(event.get("id"), str):
                continue
            event_id = event["id"]
            if event_id in events:
                errors.append(
                    f"duplicate event id {event_id}: "
                    f"{events[event_id][0]} and {path.name}"
                )
                continue
            events[event_id] = (path.name, event)
    if errors:
        raise ValueError("\n".join(errors))
    return events


def load_endings() -> dict[str, dict[str, dict[str, Any]]]:
    endings: dict[str, dict[str, dict[str, Any]]] = {}
    for language, path in ENDING_PATHS.items():
        payload = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(payload, list):
            raise ValueError(f"{path.name}: root is not an array")
        language_endings: dict[str, dict[str, Any]] = {}
        for ending in payload:
            if not isinstance(ending, dict) or not isinstance(ending.get("id"), str):
                continue
            ending_id = ending["id"]
            if ending_id in language_endings:
                raise ValueError(f"{path.name}: duplicate ending id {ending_id}")
            language_endings[ending_id] = ending
        endings[language] = language_endings
    return endings


# Contracts are deliberately event-scoped. A phrase such as "다은아" can be
# correct when spoken by her mother, while it violates Minjun's established
# register in the final-choice scene.
CONTRACTS: dict[str, dict[str, Any]] = {
    "arc_opp_jiyeon_bunyang": {
        "file": "arc_events.json",
        "required": [
            "오빠한테만 말하는 거예요",
            "왜 저한테 이걸 주는 거예요?",
            "고마워요. 근데 이건 제 힘으로 하고 싶어요.",
        ],
        "forbidden": [
            "너한테만 말하는 거야",
            "왜 나한테 이걸 줘?",
            "잘 생각했어.",
            "넌 진짜 이상한 사람이야",
        ],
    },
    "arc_jiyeon_y5_feelings": {
        "file": "arc_romance_y5.json",
        "required": ["이번 달에 서울 올라와요. 보고 싶으면 연락해요."],
        "forbidden": ["이번 달에 서울 올라와. 보고 싶으면 연락해."],
    },
    "jiyeon_world_gap": {
        "file": "relationship_events.json",
        "required": [
            "오늘 좀 멋있었어.",
            "그게 멋있어요?",
            "오늘 좀 불편했지?",
        ],
        "forbidden": [
            "오늘 멋있었어요.", "오늘 좀 멋있었어요.",
            "그게 멋있어?",
            "오늘 좀 불편했죠?",
        ],
    },
    "jiyeon_mother": {
        "file": "relationship_events.json",
        "required": ["엄마한테 문자 왔어. 오빠 눈빛이 좋대.", "엄마가 오빠 무슨 일 하냐고 또 물어봤어."],
        "forbidden": ["엄마가 문자 했어요.", "엄마가 당신 직업 물어봤어요.", "엄마한테 문자 왔어요.", "또 물어봤어요."],
    },
    "jiyeon_gangnam_moment": {
        "file": "relationship_events.json",
        "required": ["'왔어?'", "'...네.'", "'축하해. 진심으로.'"],
        "forbidden": ["'왔어요?'", "'축하해요. 진심으로.'"],
    },
    "arc_jiyeon_verdict_decision": {
        "file": "arc_jiyeon_married.json",
        "required": ["바뀔게요. 당신 세계에 맞출게요. 뭐든 할게요."],
        "forbidden": ["바뀔게. 당신 세계에 맞출게. 뭐든 할게."],
    },
    "arc_jiyeon_narrow_room_2": {
        "file": "arc_romance_specials.json",
        "required": ["오늘은 뭐가 거짓이었어요?"],
        "forbidden": ["오늘은 뭐가 거짓이었어?"],
    },
    "arc_jiyeon_narrow_room_decision": {
        "file": "arc_romance_specials.json",
        "required": ["불기 전에 먹어요."],
        "forbidden": ['불기 전에 먹어."'],
    },
    "arc_jiyeon_wedding_night": {
        "file": "arc_romance_specials.json",
        "required": ["왜 그렇게 서 있어요.", "한 모금도 안 마셨잖아요."],
        "forbidden": ['왜 그렇게 서 있어."', '한 모금도 안 마셨잖아."'],
    },
    "arc_jiyeon_wedding_night_window": {
        "file": "arc_romance_specials.json",
        "required": ["뭘 봤는데요?", "지금 제 앞에 서 있는 사람이요."],
        "forbidden": ['"뭘 봤는데?"', "지금 내 앞에 서 있는 사람."],
    },
    "arc_jiyeon_wedding_night_glass": {
        "file": "arc_romance_specials.json",
        "required": ["그럼 핑계 없이 긴장한 거네요.", "알았어요."],
        "forbidden": ["그럼 핑계 없이 긴장한 거네.", '"알았지."'],
    },
    "arc_jiyeon_wedding_night_choice": {
        "file": "arc_romance_specials.json",
        "required": ["천하의 한지연이 말이 없네요."],
        "forbidden": ["천하의 한지연이 말이 없네."],
    },
    "callback_jiyeon_gangnam_called_echo": {
        "file": "callback_events_23.json",
        "required": ['"됐어요"라고 했다'],
        "forbidden": ['"됐어"라고 했다'],
    },
    "arc_daeun_later_echo": {
        "file": "arc_events.json",
        "required": ["거의 다 왔어요.", "저도 여기 있어요, 민준씨."],
        "forbidden": ['"거의 다 왔어."', '"나도 여기 있어."'],
    },
    "callback_daeun_understood_echo": {
        "file": "callback_events_18.json",
        "required": [
            "민준씨한테만 하는 말이에요",
            "같이 생각할 수 있을 줄 몰랐어요.",
        ],
        "forbidden": [
            "너한테만 하는 말이야",
            "같이 할 수 있을 줄 몰랐어.",
        ],
    },
    "arc_daeun_year3_together": {
        "file": "arc_daeun_extension.json",
        "required": [
            "그날이 아직도 생각나요. 이렇게 가까워질 줄은 몰랐어요.",
            "지금 다은씨랑 보내는 이 저녁이 조금 더 길었으면 좋겠어요.",
        ],
        "forbidden": [
            "그날이 아직도 생각나. 이렇게 가까워질 줄은 몰랐어.",
            "지금 너랑 보내는 이 저녁이 조금 더 길었으면 좋겠어.",
        ],
    },
    "arc_daeun_year5_ending": {
        "file": "arc_daeun_extension.json",
        "required": [
            "같이 온 거예요. 다은씨 아니었으면 중간에 접었어요.",
            "다은씨가 있어서 포기 안 한 거예요.",
            "저는 벌써 다 가진 것 같은데요.",
        ],
        "forbidden": [
            "같이 온 거야. 너 아니었으면",
            "네가 있어서 포기 안 한 거야.",
            "나는 벌써 다 가진 것 같은데.",
        ],
    },
    "arc_daeun_final_choice_name": {
        "file": "arc_daeun_married.json",
        "required": ['"다은씨."', '"...아니에요."'],
        "forbidden": ['"다은아."', '"...아니야."'],
    },
    "arc_daeun_final_choice_decision": {
        "file": "arc_daeun_married.json",
        "required": ["다은씨, 우리 그냥... 좀 늦게 가요.", "다은씨. 우리 그냥… 좀 늦게 가요."],
        "forbidden": ["다은아, 우리 그냥", "다은아. 우리 그냥"],
    },
    "arc_daeun_money_gap": {
        "file": "arc_midgame.json",
        "required": [
            "다음 커피는 제가 살게요",
            "저 요즘 돈 생각이 많아요",
            "끝자리까지 외우세요?",
        ],
        "forbidden": [
            "다음 커피는 내가 살게",
            "나 요즘 돈 생각이 많아",
            "진짜 대단하다.",
            "끝자리까지 외워?",
        ],
    },
    "callback_told_daeun_investing_echo": {
        "file": "callback_events_44.json",
        "required": [
            # 6b174219: Daeun addresses the player's chosen name, still polite.
            "{name}씨, 그때 돈 얘기 했잖아요.",
            "보여 줘서 고마워요. {name}씨가 뭘 걱정했는지 이제 조금 알 것 같아요.",
            "그럼 가끔 이렇게 안부만 물어봐도 돼요?",
        ],
        "forbidden": [
            "너 그때 돈 얘기 했었잖아.",
            "말해줘서 고마워. 네 세계가 조금 보여서 좋아.",
            "응, 천천히 말해도 돼.",
            "그럼 가끔 이렇게 안부만 물어봐도 돼?",
        ],
    },
    "callback_heeded_sangchul_warning_result": {
        "file": "callback_events_12.json",
        "required": ["그때 경고 덕분에 안 갔어요. 고마워요."],
        "forbidden": ["그때 경고 덕분에 안 갔어. 고마워."],
    },
    "callback_dismissed_sangchul_warning_result": {
        "file": "callback_events_12.json",
        "required": ["말씀이 맞았어요."],
        "forbidden": ["네 말이 맞았어."],
    },
    "callback_took_sangchul_tip_result": {
        "file": "callback_events_12.json",
        "required": ['"잘됐어요."라고만 했다'],
        "forbidden": ['"됐어."라고만 했다'],
    },
    "callback_sangchul_deal_regret_echo": {
        "file": "callback_events_17.json",
        "required": ["그때 안 한 게 아쉬웠어요."],
        "forbidden": ["그때 안 한 게 아쉬워."],
    },
    "arc_y3_hyunsu_verdict": {
        "file": "arc_h2_beats.json",
        "required": ["다시 하죠 뭐. 저는 이 속도로 사는 사람이에요."],
        "forbidden": ["다시 하지 뭐. 나는 이 속도로 사는 사람이야."],
    },
    "arc_jiyeon_year5_return": {
        "file": "arc_year3_drama.json",
        "required": [
            "그럼 강남에서 봐, 오빠. 꼭.",
            "이번엔 내가 기다릴게.",
        ],
        "forbidden": ["처음으로 존댓말이 사라진 문장"],
    },
    "arc_jiyeon_father_records": {
        "file": "arc_web_crossbeams.json",
        "required": [
            "그게 무슨 말이에요.",
            "저는... 그냥 아빠 회사인 줄 알았어요.",
        ],
        "forbidden": [
            "그게 무슨 말이야.",
            "나는... 그냥 아빠 회사인 줄 알았어.",
        ],
    },
}


ENDING_CONTRACTS: dict[tuple[str, str], dict[str, list[str]]] = {
    ("ko", "gangnam_dream"): {
        "required": [
            "거봐. 오빠는 원래 이런 사람이었잖아.",
            '"내일이죠?" "네."',
        ],
        "forbidden": [
            "거봐요. 당신 이런 사람이었잖아요.",
            '"내일이죠?" "응."',
        ],
    },
    ("ko", "jiyeon_man"): {
        "required": [
            "오빠, 아직 안 자?",
            "…뭘 봐, 오빠.",
            "왔네, 오빠.",
            "오빠가 스스로 나올 사람인 걸 알아서야.",
        ],
        "forbidden": [
            "자, 오빠?",
            "거봐요. 당신",
            "오셨네요.",
            "당신이 스스로 나올 사람인 걸 알아서예요.",
        ],
    },
    ("en", "gangnam_dream"): {
        "required": [
            "This is who you were all along, oppa.",
            '"Tomorrow, right?" "Yes."',
        ],
        "forbidden": [
            "This is who you were all along.",
            '"Tomorrow, right?" "Yeah."',
        ],
    },
    ("en", "jiyeon_man"): {
        "required": [
            "Still awake, oppa?",
            "What are you looking at, oppa?",
            "You made it, oppa.",
            "walk out on your own, oppa.",
        ],
        "forbidden": [
            "You up, oppa?",
            "Sleeping, oppa?",
            '"You made it."',
        ],
    },
}


def check_intimate_lines(events: dict, errors: list[str]) -> None:
    """Check authored variants without treating all Jiyeon scenes as intimate."""
    locale = ROOT / "locale"

    def read(name: str) -> dict:
        return json.loads((locale / (name + ".json")).read_text(encoding="utf-8"))

    readings = read("jiyeon_speech")
    close = readings["jiyeon_plain_speech"]
    polite = readings["jiyeon_polite_speech"]
    if "오늘 좀 멋있었어요." not in polite.get("jiyeon_world_gap", {}).get("result_text0", {}).get("ko", ""):
        errors.append("rooftop: missing early register")
    for lang, question in (("ko", "저 좀 이상한 사람이죠?"), ("ja", "私、ちょっと変わった人ですよね？")):
        first = polite["arc_jiyeon_05_epilogue"]["description"][lang]
        quote = close["arc_jiyeon_verdict_decision"]["result_text2"][lang]
        if question not in first or question not in quote:
            errors.append(f"{lang}: old message must be quoted in its original voice")
    languages = {"ko", "ja", "en", "zh-CN", "zh-TW"}
    for event_id, fields in (*close.items(), *polite.items()):
        if event_id not in events or not fields or not isinstance(fields, dict):
            errors.append(f"invalid speech event {event_id}")
            continue
        base = events[event_id][1]
        allowed = {"description": base["description"]}
        for key, text in base.get("description_if_known", {}).items():
            allowed[f"known/{key}"] = text
        for n, choice in enumerate(base["choices"]):
            for name in ("text", "result_text"):
                if name in choice:
                    allowed[f"{name}{n}"] = choice[name]
        for key, translations in fields.items():
            if key not in allowed or not isinstance(translations, dict) or not translations:
                errors.append(f"{event_id}: unknown or empty speech field {key}")
                continue
            for lang, text in translations.items():
                if lang not in languages or not isinstance(text, str) or not text.strip():
                    errors.append(f"{event_id}.{key}: invalid {lang} line")
                elif text.count("{name}") != allowed[key].count("{name}"):
                    errors.append(f"{event_id}.{key}: {lang} lost speaker placeholder")

    for event_id, key, token in (
        ("arc_y4_marriage_talk", "text1", "기다려 줘"),
        ("arc_jiyeon_wedding_guest_list", "known/hyunsu_reconnected", "없어?"),
        ("arc_jiyeon_wedding_guest_list_father_passed", "description", "없어?"),
        ("arc_jiyeon_wedding_night_choice", "text1", "말이 없네."),
        ("arc_jiyeon_wedding_night_choice", "result_text1", "말이 없네."),
        ("arc_jiyeon_verdict_decision", "text1", "미안해."),
        ("arc_jiyeon_verdict_decision", "result_text2", "지금도 그래."),
        ("arc_y5_saturday_jiyeon", "result_text1", "살게."),
        ("arc_y5_october_commute", "description", "뛰었어."),
    ):
        if token not in close.get(event_id, {}).get(key, {}).get("ko", ""):
            errors.append(f"{event_id}.{key}: missing close reading {token}")
    for untouched in ("arc_jiyeon_wedding_gap_decision", "jiyeon_mother",
                      "arc_jiyeon_year4_seoul_daeun", "arc_jiyeon_year4_call"):
        if untouched in close or polite.get(untouched, {}).get("description"):
            errors.append(f"{untouched}: wrong recipient or before reunion")
    for event_id, answer in (("arc_jiyeon_year4_seoul", "기다릴게."),
                             ("arc_jiyeon_y5_feelings", "보고 싶었어.")):
        for n, choice in enumerate(events[event_id][1]["choices"]):
            if (answer in choice.get("result_text", "")) != (n == 0):
                errors.append(f"{event_id}[{n}]: first reply on wrong route")
    for field in flatten_strings(polite):
        if any(word in field for word in ("오빠", "オッパ", "Oppa", "oppa")):
            errors.append("premature intimate address in the polite reading")
    date = read("seoul_date")
    for n in range(2):
        key = f"jiyeonPickClose{n}"
        if set(date.get(key, {})) != languages or not all(date[key].values()):
            errors.append(f"missing date choice {key}")
        elif "요." in date[key]["ko"] or "지연 씨" not in date[f"jiyeonPick{n}"]["ko"]:
            errors.append(f"{key}: date registers mixed")
    phone = read("month_visits")
    for key, token in (("askhello", "나네요."), ("didbag", "아직이요."),
                       ("didcall", "들려?"), ("didletter", "그랬어.")):
        if token not in phone[key]["ko"]:
            errors.append(f"{key}: distance contact register changed")


def main() -> int:
    try:
        events = load_events(EVENT_ROOT)
        events_en = load_events(EVENT_ROOT_EN)
        endings = load_endings()
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(f"SPEECH_REGISTER_AUDIT_FAIL load: {exc}")
        return 1

    errors: list[str] = []
    for event_id, contract in CONTRACTS.items():
        record = events.get(event_id)
        if record is None:
            errors.append(f"{event_id}: event missing")
            continue
        source_file, event = record
        if source_file != contract["file"]:
            errors.append(
                f"{event_id}: expected {contract['file']}, found {source_file}"
            )
        blob = "\n".join(flatten_strings(event))
        for fragment in contract["required"]:
            if fragment not in blob:
                errors.append(f"{event_id}: required fragment missing: {fragment}")
        for fragment in contract["forbidden"]:
            if fragment in blob:
                errors.append(f"{event_id}: forbidden fragment remains: {fragment}")

    for event_id, (_, event) in events.items():
        if "jiyeon" not in event_id:
            continue
        en_record = events_en.get(event_id)
        if en_record is None:
            if any("오빠" in text for _, text in iter_string_paths(event)):
                errors.append(f"{event_id}: English overlay missing for oppa register")
            continue
        for path, ko_text in iter_string_paths(event):
            if "오빠" not in ko_text:
                continue
            en_text = value_at_path(en_record[1], path)
            if not isinstance(en_text, str) or "oppa" not in en_text.lower():
                rendered_path = ".".join(str(part) for part in path)
                errors.append(
                    f"{event_id}:{rendered_path}: English overlay drops "
                    "Jiyeon's oppa register"
                )

    for (language, ending_id), contract in ENDING_CONTRACTS.items():
        ending = endings.get(language, {}).get(ending_id)
        if ending is None:
            errors.append(f"{language}:{ending_id}: ending missing")
            continue
        blob = "\n".join(flatten_strings(ending))
        for fragment in contract["required"]:
            if fragment not in blob:
                errors.append(
                    f"{language}:{ending_id}: required fragment missing: {fragment}"
                )
        for fragment in contract["forbidden"]:
            if fragment in blob:
                errors.append(
                    f"{language}:{ending_id}: forbidden fragment remains: {fragment}"
                )

    check_intimate_lines(events, errors)
    if errors:
        print("SPEECH_REGISTER_AUDIT_FAIL")
        for error in errors:
            print(f"  - {error}")
        return 1

    print(
        "SPEECH_REGISTER_AUDIT_OK "
        f"events_ko={len(events)} events_en={len(events_en)} "
        f"event_contracts={len(CONTRACTS)} "
        f"ending_contracts={len(ENDING_CONTRACTS)} "
        "daeun=polite jiyeon=staged minjun=mutual_after_acceptance"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
