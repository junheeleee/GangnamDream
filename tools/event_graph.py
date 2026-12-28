#!/usr/bin/env python3
"""
event_graph.py — 강남드림 이벤트 흐름도 (CDN 불필요, file:// 로컬 열기 가능)
실행: python3 tools/event_graph.py
결과: tools/event_graph.html
"""
import json, glob, os, sys, html as html_mod

import story_schedule

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def scheduled_sections():
    # One card can have both a dated slot and a later recovery window.
    windows = {}
    specializations = set()
    for slot, rows in story_schedule.read().items():
        for row in rows:
            first, last = row["weeks"]
            label = f"{first}주" if first == last else (
                f"{first}주부터" if last is None else f"{first}~{last}주")
            if "age" in row["when"]:
                label = f"{row['when']['age']}세 · 아직 보지 않은 경우"
            if "prologue_done" in row["when"].get("all", []):
                label = "프롤로그를 마친 뒤"
            if row["when"].get("jiyeon_shared_number"):
                label += " · 지연과 연락처를 주고받은 뒤"
            if "week_after_choice" in row["when"]:
                label = "지연과 두 번째로 만난 다음 주" if slot == "jiyeon_promises" else "선택한 다음 주"
            if slot == "spring_meetings":
                label += " · 다른 선택이 없는 주"
                if row["when"].get("reunion_photo"):
                    label += " · 재혁과 반갑게 재회한 뒤"
                if "choice_receipt" in row["when"]:
                    since = row["when"]["choice_receipt"]["min_week"]
                    label += f" · {since}주 이후 사진을 보내고 사무실 초대를 수락"
                if "after_meeting" in row["when"]:
                    label += f" · 지연을 처음 만난 지 {row['when']['after_meeting']['weeks']}주 이상"
            if slot in ("jiyeon_recovery", "jaehyuk_recovery") and "full_run" in row["when"]:
                label += " · 본편에서 놓친 만남" if row["when"]["full_run"] else " · 이전 진행 방식"
            if row["id"] == "arc_jaehyuk_01b_real_face":
                full_start = next(branch["from_week"] for branch in row["when"]["any_of"] if "from_week" in branch)
                label = f"재회 후 · 이전 진행 방식 {first}주부터 · 본편 {full_start}주부터"
            if "arc_jaehyuk_01b_seen" in row["when"].get("all", []):
                label += " · 재혁이 과거를 털어놓은 뒤"
            if "arc_jaehyuk_bond_seen" in row["when"].get("all", []):
                label += " · 재혁과 가까워진 뒤"
            if "meeting_receipt" in row["when"]:
                low, high = row["when"]["meeting_receipt"]["weeks_ago"]
                interval = str(low) if low == high else f"{low}~{high}"
                label += f" · 첫 만남 {interval}주 뒤"
                if row["when"].get("housing") == "gosiwon":
                    label += " · 고시원 거주"
            if "first_line" in row["when"]:
                decision = {"refused": "제안을 거절함", "returned": "돈을 돌려줌",
                            "handed_over": "통장과 카드를 넘김"}[row["when"]["first_line"]]
                label += f" · {decision} · {row['reserve_from']}주부터 따로 예약"
            if "closed_visit" in row["when"]:
                rule = row["when"]["closed_visit"]
                venue = {"racetrack": "경마장", "holdem": "홀덤", "jeongseon_casino": "정선 카지노"}[rule["activity"]]
                label += f" · {venue} 첫 방문 후 {rule['min_weeks']}주 이상 · 지난주까지 이용을 마친 기록"
            if row["when"].get("free_week"):
                label += " · 아직 선택하지 않은 주"
            if row["when"].get("has_invitations"):
                label += " · 가능한 약속이 있을 때"
            if row["when"].get("can_upgrade_housing"):
                label += " · 고시원에서 원룸으로 이사할 수 있을 때"
            if slot == "jeongseon_invitation":
                label += f" · 두 번째 커피 이후 · 현금 {row['when']['min_money']:,}원 이상 · 상철과 연락 중"
            if slot == "first_month_home":
                label += " · 새집 첫날을 본 뒤"
            if slot == "track_regular":
                if row["when"]["full_run"]:
                    label += " · 경마장 방문"
                    if "any_of" in row["when"]:
                        label += " 또는 편의점 재방문 후 경마에 관심"
                else:
                    label += " · 이전 진행 방식, 경마에 관심이 있고 현금 100만 원 이상"
            if "arc_sangchul_met_seen" in row["when"].get("all", []) and slot == "visit_followups":
                label += " · 상철을 처음 만난 뒤"
            if "arc_gangnam_visit_alone_seen" in row["when"].get("all", []):
                label += " · 강남 방문 후 놓친 장면"
            if row["when"].get("job") == "":
                label += " 무직"
            if row["when"].get("after_flag_week") == "job_started_turn":
                label += " · 취업 다음 주부터"
            if "max_job_tenure" in row["when"]:
                label += f" · 근속 {row['when']['max_job_tenure']}개월 이하"
                label += " · " + row["when"].get("job", "그 외 직업")
            if row["when"].get("exclude_housing") == "gosiwon":
                label += " · 고시원 퇴실 후"
            if row["when"].get("unless_shared_home"):
                label += " · 공동주거 중 제외"
            if slot == "first_night_recovery":
                label += " · 퇴실 장면 뒤 누락된 첫날"
            if slot == "jaehyuk_consequences":
                if row["id"] == "arc_jaehyuk_mirror":
                    release = next(c["from_week"] for c in row["when"]["any_of"] if "from_week" in c)
                    label += f" · 후일담 이후. 5년 차에 보증을 부탁할 예정이었다면 {release}주부터"
                elif row["id"] == "arc_jaehyuk_aftermath":
                    label += " · 재혁이 사라지거나 민준이 반격한 뒤"
            if row["when"].get("father_passed") is False:
                label += " · 아버지 생존"
            if "arc_midpoint_reckoning_seen" in row["when"].get("all", []):
                label += " · 반환점 이후"
            if row["when"].get("unless_finale_locked"):
                label += " · 종막 경로가 정해지기 전"
            if row["when"].get("unless_w220_reserved"):
                label += " · 220주에 별도 장면이 있으면 221주부터"
            if "arc_minseo_01_seen" in row["when"].get("all", []):
                label += " · 민서와 처음 만난 뒤"
            if slot == "third_year_returns":
                prerequisites = row["when"].get("all", [])
                if "arc_sangchul_confrontation_seen" in prerequisites:
                    label += " · 상철과 대면한 뒤"
                if "arc_jiyeon_epilogue_seen" in prerequisites:
                    label += " · 지연 에필로그 이후"
                if "arc_jiyeon_real_reason_seen" in prerequisites:
                    label += " · 지연이 독립을 준비하는 이유를 들은 뒤"
                if "arc_y3_jiyeon_departure_seen" in prerequisites:
                    label += " · 지연이 부산으로 떠난 뒤"
                if "arc_jiyeon_year4_call_seen" in prerequisites:
                    label += " · 부산에서 온 전화를 받은 뒤"
                    if row["when"].get("unless_daeun_ended"):
                        label += " · 다은과 연애 중이면 우선"
                if row["when"].get("daeun_photo_ready"):
                    label += " · 이별 뒤 마지막 소식에서 24주 경과. 날짜가 없으면 121주부터"
                if row["id"] == "arc_daeun_year3_together":
                    label += " · 다은과 계속 만나는 경우"
            if row["when"].get("unless_deferred") or row["when"].get("unless_deferred_event") == row["id"]:
                label += " · 예약된 장면 우선"
            if slot == "late_year_reactions":
                label += " · 앞선 일정이 없을 때"
                when = row["when"]
                if "entered_network" in when.get("all", []):
                    label += " · 상철의 모임에 참여한 경우"
                    if "sangchul_truth_known" in when.get("none", []):
                        label += " · 상철의 진실을 알기 전"
                if when.get("has_local_partner"):
                    label += " · 현재 연인을 직접 만날 수 있을 때"
                    if "daeun_married" in when.get("none", []):
                        label += " · 다은과 결혼한 경우 제외"
                if row["id"] == "arc_y4_marriage_talk":
                    label += " / 193주부터 지연을 직접 만날 수 있는 연인 경로에서 놓친 대화 회수"
                alternatives = []
                for branch in when.get("any_of", []):
                    if "min_grind_streak_weeks" in branch:
                        alternatives.append(f"돈에만 시간을 쓴 기간이 연속 {branch['min_grind_streak_weeks']}주 이상")
                    if "min_money_week_lead" in branch:
                        alternatives.append(f"돈에 쓴 주가 사람을 챙긴 주보다 누계로 {branch['min_money_week_lead']}주 이상 많음")
                if alternatives:
                    label += " · " + " 또는 ".join(alternatives)
                if "min_grind_streak_weeks" in when:
                    label += f" · 다은과 가까워진 뒤 돈에만 {when['min_grind_streak_weeks']}주 이상 연속으로 시간을 쓴 경우"
                if "min_money_weeks" in when:
                    label += f" · 돈에 시간을 쓴 주가 총 {when['min_money_weeks']}주 이상"
                if "max_human_weeks" in when:
                    label += f" · 사람을 챙긴 주가 총 {when['max_human_weeks']}주 이하"
                if "min_human_weeks" in when:
                    label += f" · 사람을 챙긴 주가 총 {when['min_human_weeks']}주 이상"
                if when.get("unless_sangchul_closed"):
                    label += " · 상철의 사정을 알거나 그를 이용했고 아직 관계가 이어지는 경우"
                if "arc_y2_hyunsu_night_bus_seen" in when.get("all", []):
                    label += " · 현수와 막차 통화 후 합격이나 진로 전환 기록이 없을 때"
                elif "arc_intro_hyunsu_seen" in when.get("all", []):
                    label += " · 현수와 처음 만난 뒤"
            if slot == "friend_check_ins":
                if row["when"].get("daeun_recall_ready"):
                    label += " · 마지막 해 진입 후. 횡단보도 회상이 먼저였다면 8주 뒤부터"
                elif "max_mental" in row["when"]:
                    label += f" · 현수와 다시 연락하고 명함 보유, 멘탈 {row['when']['max_mental']} 이하"
                elif "unless_deferred_event" in row["when"]:
                    label += " · 이전 저장에서 불합격 장면을 보지 않았고 예약도 없을 때"
                else:
                    label += " · 현수가 진로를 바꾼 뒤 첫 재회"
            if slot in ("asset_milestones", "fourth_year_pressures") and "min_assets" in row["when"]:
                label += f" · 순자산 {row['when']['min_assets'] // 100_000_000}억 원 이상"
            if row["id"] == "arc_36_body_signal":
                label = f"161주 · 놓친 경우 {label}"
            if "jaehyuk_scammed" in row["when"].get("all", []):
                label += " · 재혁이 연락을 끊고 사기 피해를 확인한 뒤"
            if slot == "asset_milestones":
                cond = row["when"]
                if "player_route" in cond:
                    label += f" · {cond['player_route']}"
                if "assets_below" in cond:
                    label += f" · 순자산 {cond['assets_below']:,}원 미만"
                if "arc_final_stretch_seen" in cond.get("all", []):
                    label += " · 20억 장면 이후"
                if "daeun_let_her_go" in cond.get("all", []):
                    label += " · 다은을 떠나보내고 소식이 끊긴 뒤"
                relation = cond.get("relationship", {})
                if relation.get("person") == "jiyeon" and "min_affinity" in relation:
                    label += f" · 지연 호감도 {relation['min_affinity']} 이상"
                if "arc_opp_jiyeon_seen" in cond.get("all", []):
                    label = "분양 결과가 나온 뒤"
            if slot == "jiyeon_disclosure":
                required = row["when"].get("all", [])
                if "arc_jiyeon_truth_seen" in required:
                    label += " · 지연의 고백을 들은 뒤"
                else:
                    label += " · 지연의 제안 이후 · 연락처 교환, 커피 또는 솔직한 대화"
                    label += " · 상철의 폭로 필요" if "arc_sangchul_jiyeon_reveal_seen" in required else " · 폭로 없이도 가능"
            if slot == "resignation":
                label += " · 자발적 퇴사 직후"
            if slot == "hanbit_recruitment":
                hiring = row["when"]["hanbit"]
                if hiring.get("legacy"):
                    label += " · 이전 저장의 지원 기록" if row["id"] == "v2_hanbit_interview" else " · 이전 저장의 면접 기록"
                elif "submitted" in hiring:
                    label += f" · {hiring['submitted']}주 지원, {hiring['practiced']}주 면접 연습"
                else:
                    label += f" · {hiring['interviewed']}주 면접 완료"
            if "hanbit_fieldwork" in row["when"].get("present", []):
                label += " 한빛 준비"
            if slot in ("specialization", "specialization_outcomes"):
                specializations.add(row["id"])
                if slot == "specialization" and (first, last) == (1, None):
                    label = "진로 선택 대기"
                required = list(row["when"].get("all", []))
                if row["when"].get("story_rule"):
                    for clause in story_schedule.rule_clauses(row["id"]):
                        path = clause["path"]
                        if path == "player.job.id":
                            required.append("직업 조건")
                        elif path.startswith("flags."):
                            if clause["op"] == "eq" and clause["value"] is True:
                                required.append(path[6:])
                            elif clause["op"] == "gte":
                                required.append(f"{path[6:]} ≥ {clause['value']}")
                if required:
                    label += " · " + ", ".join(required)
            if "min_route_total" in row["when"]:
                label += f" · 두 경향의 합 {row['when']['min_route_total']} 이상"
            for target in story_schedule.targets([row]):
                detail = ""
                if target == "arc_father_03_hospital":
                    detail = " · 부모님 방문 이후"
                if target == "arc_father_05_after_visit":
                    detail = " · 병문안 이후"
                if slot == "fork_receipts" and target == "arc_jiyeon_03_offer":
                    detail = " · 다은을 보내고 나서" + (" · 후회한 뒤" if first < 88 else " · 마지막 주")
                if slot == "fork_opening":
                    if target == "arc_jiyeon_03_offer":
                        detail = " · 가게에서 다시 만나거나 카페 약속을 지킴"
                    elif target == "arc_y2_relationship_fork_unattached":
                        detail = " · 두 사람 모두 만나지 않는 경우"
                if row.get("prefer", {}).get("orthodox_at_least_tied"):
                    detail = " · 정통 우세 또는 동점" if target == row["id"] else " · 비정통 우세"
                if "father_passed" in row.get("prefer", {}):
                    passed = (target == row["id"]) == row["prefer"]["father_passed"]
                    detail = " · 아버지 별세" if passed else " · 아버지 생존"
                if "warned_about_jiyeon" in row.get("prefer", {}).get("all", []):
                    detail = " · 사전 경고 있음" if target == row["id"] else " · 사전 경고 없음"
                if "jiyeon_lovers_acknowledged" in row.get("prefer", {}).get("all", []):
                    detail = " · 서로 마음을 확인함" if target == row["id"] else " · 서로 마음을 확인하지 못함"
                windows.setdefault(target, []).append((first, label + detail))
    characters = {
        "arc_34_parents_visit": ("부모님이 오신 날", "father"),
        "arc_father_03_hospital": ("아버지 3: 병원", "father"),
        "arc_father_04_visit": ("아버지 4: 방문", "father"),
        "arc_father_05_after_visit": ("아버지 5: 방문 이후", "father"),
        "arc_daeun_03_fork": ("다은 3: 분기", "daeun"),
        "arc_daeun_03_fork_hold_receipt": ("남아 달라고 한 뒤", "daeun"),
        "arc_daeun_03_fork_release_receipt": ("떠나보낸 뒤", "daeun"),
        "arc_daeun_03b_date": ("포장마차", "daeun"),
        "arc_daeun_04_morning": ("다음 날 아침", "daeun"),
        "arc_jiyeon_03_offer": ("지연 3: 갚고 싶어요", "jiyeon"),
        "arc_sangchul_casino_invite": ("정선 초대", "sangchul"),
        "arc_sangchul_year3": ("신문 기사", "sangchul"),
        "arc_sangchul_year3_father_passed": ("신문 기사", "sangchul"),
        "arc_jiyeon_year3": ("다시 묻는 안부", "jiyeon"),
        "arc_jiyeon_real_reason": ("아버지 회사가 아닌 것", "jiyeon"),
        "arc_y3_jiyeon_departure": ("각자의 방향", "jiyeon"),
        "arc_jiyeon_year4_call": ("부산에서 온 전화", "jiyeon"),
        "arc_jiyeon_year4_seoul_daeun": ("서울에 잠깐 (두 마음)", "jiyeon"),
        "arc_jiyeon_year4_seoul": ("서울에 잠깐", "jiyeon"),
        "arc_jiyeon_year5_return": ("서울로", "jiyeon"),
        "arc_jiyeon_year5_news": ("부산의 소식", "jiyeon"),
        "arc_jiyeon_truth_warned": ("지연 진실(경고): 미리 알았던 것들", "jiyeon"),
        "arc_jiyeon_truth_moment": ("지연 진실: 그때 말 못 한 것들", "jiyeon"),
        "arc_jiyeon_05_epilogue": ("지연 에필로그", "jiyeon"),
        "arc_jaehyuk_aftermath": ("재혁 에필로그", "jaehyuk"),
        "arc_jaehyuk_mirror": ("재혁의 보증 부탁", "jaehyuk"),
        "arc_opp_jiyeon_bunyang": ("지연 기회: 분양권", "jiyeon"),
        "arc_opp_jiyeon_win": ("지연 기회 결과: 프리미엄", "jiyeon"),
        "arc_opp_jiyeon_lose": ("지연 기회 결과: 취소", "jiyeon"),
        "arc_jiyeon_01_crash": ("지연 1: 접촉", "jiyeon"),
        "arc_jiyeon_02_store": ("지연 2: 또, 너", "jiyeon"),
        "arc_jaehyuk_01_reunion": ("재혁 1: 10년 만에", "jaehyuk"),
        "arc_jaehyuk_01b_real_face": ("재혁 1b: 야, 사실 나도...", "jaehyuk"),
        "arc_jaehyuk_02_bond": ("재혁 2: 형 동생", "jaehyuk"),
        "arc_jaehyuk_02b_favor": ("재혁 2b: 조건 없는 도움", "jaehyuk"),
        "arc_jaehyuk_03_pitch": ("재혁 3: 마지막 기회", "jaehyuk"),
        "arc_y1_jaehyuk_photo_reply": ("사진 한 장", "jaehyuk"),
        "arc_y1_jaehyuk_open_door": ("술잔 다음의 일터", "jaehyuk"),
    }
    for event_id in sorted(windows, key=lambda key: (key in specializations, min(windows[key])[0])):
        group = "spec" if event_id in specializations else "schedule"
        label = " / ".join(text for _, text in sorted(windows[event_id], key=lambda item: item[0]))
        title, group = characters.get(event_id, (None, group))
        yield event_id, title, group, label


# 아크 이벤트 순서 (MainGame._next_arc_id 기준 — 직접 관리하는 주요 분기점)
ARC_SEQUENCE = [
    ("story_arrival",          "프롤로그 1: 눈을 뜬다",          "prologue",   None),
    ("story_prologue_dad",     "프롤로그 2: 아버지 전화",         "prologue",   None),
    ("story_prologue_goal",    "프롤로그 3: 강남",                "prologue",   None),
    ("story_prologue_meal",    "프롤로그 4: 첫 끼니",             "prologue",   None),
    ("story_pressure",         "프롤로그 5: 더는 못 미룬다",      "prologue",   None),
    ("v2_opening_application_send", "V2 새 진입: 실제 지원",       "prologue",   "첫 계획 전"),
    *scheduled_sections(),
    ("arc_jiyeon_03b_lunch",      "지연 3b: 그녀의 세계",              "jiyeon",  "t≥27, offer_seen"),
    ("arc_jaehyuk_hyunsu_warning","재혁↔현수: 너무 늦은 연락",         "jaehyuk", "t≥39, pitch_seen"),
    ("arc_jaehyuk_04a_ghost",     "재혁 4a: 연락 두절",                "jaehyuk", "t≥42, invested"),
    ("arc_jaehyuk_04b_counter",   "재혁 4b: 역으로",                   "jaehyuk", "t≥42, suspected"),
    ("arc_jaehyuk_04c_stand_up",  "재혁 4c: 0에서 다시",               "jaehyuk", "t≥44, ghost+scammed"),
    ("arc_sangchul_jiyeon_reveal","지연↔상철: 두 세계",                "jiyeon",  "t≥35, offer_seen"),
    ("story_six_months",       "마일스톤: 6개월",                 "milestone",  "t=6"),
    ("story_one_year",         "마일스톤: 1년",                   "milestone",  "t=12"),
    ("story_one_half_year",    "마일스톤: 18개월",                "milestone",  "t=18"),
    ("story_two_year",         "마일스톤: 2년",                   "milestone",  "t=24"),
    ("age_35_checkpoint",      "마일스톤: 35세",                  "milestone",  "t=30"),
    ("story_three_year",       "마일스톤: 3년",                   "milestone",  "t=36"),
    ("story_four_year",        "마일스톤: 4년",                   "milestone",  "t=48"),
    ("age_39_final",           "마일스톤: 최후",                  "milestone",  "t=54"),
]

ARC_COLOR = {
    "prologue":    ("#e8a000", "#1a1200"),
    "intro":       ("#c678dd", "#1a0a1a"),
    "temptation":  ("#e06c75", "#1a0a0a"),
    "cafe":        ("#d4a76a", "#1a1008"),
    "daeun":       ("#98c379", "#0a1a0a"),
    "jiyeon":      ("#e8a0c0", "#1a0a12"),
    "father":      ("#e06c75", "#1a0808"),
    "jaehyuk":     ("#d19a66", "#1a1008"),
    "sangchul":    ("#56b6c2", "#081214"),
    "spec":        ("#61afef", "#080f1a"),
    "schedule":    ("#61afef", "#080f1a"),
    "milestone":   ("#f0b429", "#1a1400"),
}

def load_events():
    events = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "content/events", "*.json"))):
        try:
            data = json.load(open(path, encoding="utf-8"))
            if isinstance(data, list):
                for ev in data:
                    eid = ev.get("id", "")
                    if eid:
                        ev["_file"] = os.path.basename(path)
                        events[eid] = ev
        except Exception as e:
            print(f"  warn: {path}: {e}", file=sys.stderr)
    return events

def follow_chain(eid, events, visited=None):
    """follow_up_event 체인을 재귀로 수집."""
    if visited is None:
        visited = set()
    if eid in visited or eid not in events:
        return []
    visited.add(eid)
    ev = events[eid]
    result = [ev]
    for choice in ev.get("choices", []):
        fu = choice.get("follow_up_event", "")
        if fu and fu not in visited:
            result.extend(follow_chain(fu, events, visited))
    return result

def render_event_card(ev, events, depth=0):
    eid = ev.get("id", "")
    title = ev.get("title", eid)
    desc = (ev.get("description", "") or "").replace("\n", "<br>")
    choices = ev.get("choices", [])
    bg = ev.get("background", "")
    portrait = ev.get("portrait", "")
    indent = depth * 32

    lines = []
    lines.append(f'<div class="event-card" style="margin-left:{indent}px">')
    lines.append(f'  <div class="event-id">{html_mod.escape(eid)}</div>')
    lines.append(f'  <div class="event-title">{html_mod.escape(title)}</div>')
    if desc:
        lines.append(f'  <div class="event-desc">{desc}</div>')
    meta = []
    if bg: meta.append(f"배경: {bg}")
    if portrait: meta.append(f"인물: {portrait}")
    if meta:
        lines.append(f'  <div class="event-meta">{" | ".join(meta)}</div>')

    for i, ch in enumerate(choices):
        ch_text = ch.get("text", "")
        ch_result = (ch.get("result_text", "") or "").replace("\n", "<br>")
        ch_flags = ch.get("flags", [])
        ch_fu = ch.get("follow_up_event", "")
        ch_effects = ch.get("effects", {})

        eff_parts = []
        for k, v in ch_effects.items():
            sign = "+" if v > 0 else ""
            eff_parts.append(f"{k}: {sign}{v}")

        lines.append(f'  <div class="choice">')
        lines.append(f'    <div class="choice-header">')
        lines.append(f'      <span class="choice-num">선택 {i+1}</span> {html_mod.escape(ch_text)}')
        if eff_parts:
            lines.append(f'      <span class="effects">[{", ".join(eff_parts[:4])}]</span>')
        if ch_flags:
            lines.append(f'      <span class="flags">🚩 {", ".join(ch_flags)}</span>')
        if ch_fu:
            lines.append(f'      <span class="follow-up">→ {html_mod.escape(ch_fu)}</span>')
        lines.append(f'    </div>')
        if ch_result:
            lines.append(f'    <div class="result-text">{ch_result}</div>')
        lines.append(f'  </div>')

    lines.append('</div>')
    return "\n".join(lines)

def render_arc_section(arc_id, arc_label, arc_type, condition, events):
    color, bg = ARC_COLOR.get(arc_type, ("#abb2bf", "#1e2127"))
    chain = follow_chain(arc_id, events)

    lines = []
    cond_html = f'<span class="condition">조건: {html_mod.escape(condition)}</span>' if condition else ""
    lines.append(f'<div class="arc-section" id="arc-{html_mod.escape(arc_id)}" style="border-color:{color};background:{bg}">')
    lines.append(f'  <div class="arc-header" style="color:{color}" onclick="toggle(this)">')
    lines.append(f'    <span class="arc-type">[{arc_type}]</span> {html_mod.escape(arc_label)} {cond_html}')
    lines.append(f'    <span class="arc-count">{len(chain)}단계</span>')
    lines.append(f'  </div>')
    lines.append(f'  <div class="arc-body">')
    for i, ev in enumerate(chain):
        lines.append(render_event_card(ev, events, depth=i))
    if not chain:
        lines.append(f'    <div class="missing">⚠ 이벤트 없음 (JSON에 미정의)</div>')
    lines.append(f'  </div>')
    lines.append('</div>')
    return "\n".join(lines)

CSS = """
* { box-sizing: border-box; margin: 0; padding: 0; }
body { background: #1e2127; color: #abb2bf; font-family: 'Segoe UI', 'Noto Sans KR', sans-serif; }
#toolbar { position: sticky; top: 0; z-index: 100; padding: 8px 16px; background: #21252b;
           border-bottom: 2px solid #3e4451; display: flex; gap: 8px; align-items: center; flex-wrap: wrap; }
#toolbar h1 { font-size: 14px; color: #e5c07b; }
input[type=text] { background: #282c34; border: 1px solid #3e4451; color: #abb2bf;
                   padding: 5px 10px; border-radius: 4px; width: 260px; font-size: 12px; }
.btn { background: #2c313a; border: 1px solid #3e4451; color: #abb2bf;
       padding: 4px 10px; border-radius: 4px; cursor: pointer; font-size: 12px; }
.btn:hover { background: #3e4451; }
#content { padding: 16px; max-width: 1100px; margin: 0 auto; }
.arc-section { border-left: 4px solid; border-radius: 6px; margin-bottom: 10px;
               padding: 0; overflow: hidden; }
.arc-header { padding: 10px 14px; cursor: pointer; display: flex; align-items: center;
              gap: 8px; font-size: 13px; font-weight: 600; user-select: none; }
.arc-header:hover { filter: brightness(1.15); }
.arc-type { font-size: 10px; opacity: 0.7; background: rgba(255,255,255,0.08);
            padding: 1px 6px; border-radius: 3px; }
.arc-count { margin-left: auto; font-size: 11px; opacity: 0.6; }
.condition { font-size: 10px; opacity: 0.7; background: rgba(255,255,255,0.06);
             padding: 1px 8px; border-radius: 10px; font-weight: 400; }
.arc-body { padding: 10px 12px; display: none; }
.arc-body.open { display: block; }
.event-card { background: rgba(255,255,255,0.04); border-radius: 5px;
              padding: 8px 12px; margin-bottom: 8px; border-left: 2px solid rgba(255,255,255,0.1); }
.event-id { font-size: 10px; color: #5c6370; font-family: monospace; }
.event-title { font-size: 13px; font-weight: 600; color: #e5c07b; margin: 2px 0; }
.event-desc { font-size: 11px; color: #7a8a9a; margin-bottom: 4px; }
.event-meta { font-size: 10px; color: #4b5263; margin-bottom: 4px; }
.choice { font-size: 11px; padding: 5px 0 5px 10px; border-left: 2px solid #3e4451; margin: 4px 0; }
.choice-header { display: flex; flex-wrap: wrap; align-items: baseline; gap: 6px; }
.choice-num { background: #3e4451; color: #abb2bf; padding: 0 5px; border-radius: 3px;
              font-size: 10px; flex-shrink: 0; }
.result-text { font-size: 11px; color: #7a8a9a; margin-top: 4px; padding-left: 4px;
               border-left: 2px solid #4b5263; white-space: pre-wrap; line-height: 1.6; }
.effects { color: #98c379; font-size: 10px; font-family: monospace; }
.flags { color: #e5c07b; font-size: 10px; }
.follow-up { color: #61afef; font-size: 10px; font-family: monospace; }
.missing { color: #5c6370; font-style: italic; padding: 8px; }
.section-title { font-size: 11px; color: #3e4451; padding: 6px 0 2px; font-weight: 600;
                 letter-spacing: 1px; text-transform: uppercase; }
"""

JS = """
function toggle(header) {
  var body = header.nextElementSibling;
  body.classList.toggle('open');
}
function expandAll() {
  document.querySelectorAll('.arc-body').forEach(b => b.classList.add('open'));
}
function collapseAll() {
  document.querySelectorAll('.arc-body').forEach(b => b.classList.remove('open'));
}
function filterType(type) {
  document.querySelectorAll('.arc-section').forEach(sec => {
    if (!type) { sec.style.display = ''; return; }
    var h = sec.querySelector('.arc-type');
    sec.style.display = (h && h.textContent.includes(type)) ? '' : 'none';
  });
}
function doSearch() {
  var val = document.getElementById('search').value.trim().toLowerCase();
  document.querySelectorAll('.arc-section').forEach(sec => {
    if (!val) { sec.style.display = ''; return; }
    sec.style.display = sec.textContent.toLowerCase().includes(val) ? '' : 'none';
  });
}
"""

def generate(events, out_path):
    type_buttons = ""
    seen_types = list(dict.fromkeys(a[2] for a in ARC_SEQUENCE))
    for t in seen_types:
        c, _ = ARC_COLOR.get(t, ("#abb2bf", ""))
        type_buttons += f'<button class="btn" style="border-color:{c};color:{c}" onclick="filterType(\'{t}\')">{t}</button>'

    sections_html = []
    prev_type = None
    for arc_id, arc_label, arc_type, condition in ARC_SEQUENCE:
        if arc_type != prev_type:
            sections_html.append(f'<div class="section-title">{arc_type}</div>')
            prev_type = arc_type
        label = arc_label or events.get(arc_id, {}).get("title") or arc_id
        sections_html.append(render_arc_section(arc_id, label, arc_type, condition, events))

    page = f"""<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
<title>강남드림 — 이벤트 흐름도</title>
<style>{CSS}</style>
</head>
<body>
<div id="toolbar">
  <h1>🗺 강남드림 이벤트 흐름도</h1>
  <input type="text" id="search" placeholder="ID / 텍스트 검색…" oninput="doSearch()"/>
  <button class="btn" onclick="expandAll()">전체 펼치기</button>
  <button class="btn" onclick="collapseAll()">전체 접기</button>
  <button class="btn" onclick="filterType('')">전체 보기</button>
  {type_buttons}
</div>
<div id="content">
{"".join(sections_html)}
</div>
<script>{JS}</script>
</body>
</html>"""

    with open(out_path, "w", encoding="utf-8") as f:
        f.write(page)
    print(f"✅ {out_path}  ({len(ARC_SEQUENCE)}개 아크, 이벤트 {len(events)}개 로드됨)")

if __name__ == "__main__":
    print("이벤트 로딩 중...")
    events = load_events()
    print(f"  총 {len(events)}개")
    out = os.path.join(ROOT, "tools", "event_graph.html")
    generate(events, out)
    print(f"브라우저로 열기: open \"{out}\"")
