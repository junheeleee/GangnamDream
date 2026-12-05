# 첫해 영화 배치 재측정 · 2026-12-05

본편 새 게임에서 성실·투자·관계 세 정책이 W1부터 W48 결산과 두 쪽 끝 카드까지 도달했다. 각 정책의 기존 시드와 실제 선택 입력을 사용했다. 분석 대상은 재회·절정 10건의 CJK 원고를 기다리는 부분 편성이다.

[원본 재측정 로그·쪽 관측·사건별 시간·재현 스크립트](DEMO-Y1-FILM-EVIDENCE-2026-12-05.zip) · [이사 원인](DEMO-Y1-FILM-HOUSING-2026-12-05.md) · [원화 비교](DEMO-Y1-FILM-ART-2026-12-05.md) · [이전 준비도](DEMO-Y1-READINESS.md)

기존 모형과 같은 조건으로 실제 표시한 한국어 본문·결과·선택지의 공백 제외 320자당 1분, 표시 쪽당 2초, 선택 레일당 5초를 더했다. 조작·설정·월 정산 소요 시간은 제외했다. 끝 카드는 W48 결산 직후로 집계했다. 시드가 정책마다 다르므로 정책 간 차이에는 시드의 영향도 있다.

| 정책 | 이전 장면 | 이번 장면 | 이전 모형 분 | 이번 모형 분 |
|---|---:|---:|---:|---:|
| 성실 | 61 | 63 | 75.9 | 71.5 |
| 투자 | 62 | 63 | 76.7 | 72.2 |
| 관계 | 60 | 65 | 70.5 | 73.6 |

실행 커밋 `d9d692d7af` · Godot 4.6.2 · 한국어 새 저장. 세 정책 모두 W48 현금 결산을 확인하고 부재중 전화까지 읽은 뒤 W49 진입을 확인했다.

| W4 첫 제안과 W8 처리 | W47에서 관측한 사건 | 확인한 실행 |
|---|---|---|
| 수락 후 거래 지속 | `callback_crossed_line_early_echo` (비슷한 제안을 다시 만남) | 성실·투자 각 1회 |
| 수락 후 150만원 반환 | `callback_escaped_dirty_money_echo` (돌려준 돈과 남은 책임) | 같은 성실 시드의 별도 새 게임, W8에서 반환을 직접 선택 |
| 처음부터 거절 | W47 회수 없음 | 관계. 수락자의 사건이 섞이지 않았다. |

공개 데모의 신규 저장은 KO 패드·EN 키보드·JA 마우스·ZH-CN 패드·ZH-TW 키보드 모두 W2 냉장고와 W6 정류장을 한 번씩 읽고 W24까지 완주했다. 입력은 Godot에 전달한 모의 장치 이벤트였다. 본편·공개 데모 합계나 플레이어 실측 분량으로 합산하지 않았다.

## 월별 실제 등장

| 월 | 정책 | 장면 | 모형 분 | 인물 | 실제 사건 |
|---|---|---:|---:|---|---|
| 01 | 성실 | 16 | 11.2 | 민준 · 아버지 · 채권자 | W1 `story_flashforward`, W1 `story_arrival`, W1 `story_knee_door`, W1 `story_knee_witness`, W1 `story_knee_choice`, W1 `story_last_payment_wait`, W1 `story_last_payment_word`, W1 `story_last_payment_exit`, W1 `story_prologue_dad`, W1 `story_prologue_goal`, W1 `story_prologue_meal`, W1 `story_pressure`, W1 `chapter_card_33`, W2 `breather_m01`, W3 `arc_intro_02_dad_call`, W4 `arc_temptation_01` |
| 01 | 투자 | 16 | 11.3 | 민준 · 아버지 · 채권자 | W1 `story_flashforward`, W1 `story_arrival`, W1 `story_knee_door`, W1 `story_knee_witness`, W1 `story_knee_choice`, W1 `story_last_payment_wait`, W1 `story_last_payment_word`, W1 `story_last_payment_exit`, W1 `story_prologue_dad`, W1 `story_prologue_goal`, W1 `story_prologue_meal`, W1 `story_pressure`, W1 `chapter_card_33`, W2 `breather_m01`, W3 `arc_intro_02_dad_call`, W4 `arc_temptation_01` |
| 01 | 관계 | 16 | 10.8 | 민준 · 아버지 · 채권자 | W1 `story_flashforward`, W1 `story_arrival`, W1 `story_knee_door`, W1 `story_knee_witness`, W1 `story_knee_choice`, W1 `story_last_payment_wait`, W1 `story_last_payment_word`, W1 `story_last_payment_exit`, W1 `story_prologue_dad`, W1 `story_prologue_goal`, W1 `story_prologue_meal`, W1 `story_pressure`, W1 `chapter_card_33`, W2 `breather_m01`, W3 `arc_intro_02_dad_call`, W4 `arc_temptation_01` |
| 02 | 성실 | 4 | 10.0 | 김정훈 · 민준 · 박민호 · 이수현 · 카페의 남자 · 한빛 면접관 | W5 `v2_hanbit_interview`, W6 `arc_intro_03_sns`, W7 `cafe_00`, W8 `arc_temptation_fallout` |
| 02 | 투자 | 4 | 10.0 | 김정훈 · 민준 · 박민호 · 이수현 · 카페의 남자 · 한빛 면접관 | W5 `v2_hanbit_interview`, W6 `arc_intro_03_sns`, W7 `cafe_00`, W8 `arc_temptation_fallout` |
| 02 | 관계 | 4 | 8.4 | 김정훈 · 민준 · 박민호 · 이수현 · 카페의 남자 · 한빛 면접관 | W5 `v2_hanbit_interview`, W6 `arc_intro_03_sns`, W7 `cafe_00`, W8 `arc_temptation_clean` |
| 03 | 성실 | 5 | 7.4 | 민준 · 현수 | W9 `arc_intro_04_hyunsu`, W9 `arc_chapter1_close`, W10 `arc_job_first_rejection`, W11 `arc_money_check_mid`, W12 `arc_hyunsu_night_talk` |
| 03 | 투자 | 5 | 7.4 | 민준 · 현수 | W9 `arc_intro_04_hyunsu`, W9 `arc_chapter1_close`, W10 `arc_job_first_rejection`, W11 `arc_money_check_mid`, W12 `arc_hyunsu_night_talk` |
| 03 | 관계 | 6 | 7.7 | 민준 · 팀장 · 현수 | W9 `arc_intro_04_hyunsu`, W9 `arc_chapter1_close`, W10 `arc_job_first_rejection`, W10 `story_month_cash_note`, W11 `arc_money_check_low`, W12 `arc_hyunsu_night_talk` |
| 04 | 성실 | 7 | 8.6 | 경마신문을 든 남자 · 다은 · 민준 · 상철 · 팀장 | W13 `arc_gosiwon_wall`, W14 `racetrack_mentor_meet`, W14 `story_month_cash_note`, W15 `arc_sangchul_01_meet`, W15 `arc_sangchul_01_measure`, W15 `arc_sangchul_01_answer`, W16 `arc_daeun_01_meet` |
| 04 | 투자 | 7 | 8.6 | 경마신문을 든 남자 · 다은 · 민준 · 상철 · 팀장 | W13 `arc_gosiwon_wall`, W14 `racetrack_mentor_meet`, W14 `story_month_cash_note`, W15 `arc_sangchul_01_meet`, W15 `arc_sangchul_01_measure`, W15 `arc_sangchul_01_answer`, W16 `arc_daeun_01_meet` |
| 04 | 관계 | 7 | 9.1 | 다은 · 민준 · 상철 · 아버지 · 팀장 | W13 `arc_gosiwon_wall`, W14 `arc_sangchul_01_meet`, W14 `arc_sangchul_01_coffee`, W14 `arc_sangchul_01_answer`, W14 `story_month_cash_note`, W15 `arc_daeun_01_meet`, W16 `arc_father_01_call` |
| 05 | 성실 | 5 | 6.6 | 다은 · 민준 · 아버지 · 팀장 · 한빛 채용팀 | W17 `v2_hanbit_offer_message`, W18 `arc_first_job_week`, W18 `story_month_cash_note`, W19 `arc_daeun_02_regular`, W20 `arc_father_01_call` |
| 05 | 투자 | 5 | 6.6 | 다은 · 민준 · 아버지 · 팀장 · 한빛 채용팀 | W17 `v2_hanbit_offer_message`, W18 `arc_first_job_week`, W18 `story_month_cash_note`, W19 `arc_daeun_02_regular`, W20 `arc_father_01_call` |
| 05 | 관계 | 5 | 7.0 | 다은 · 민준 · 지연 · 팀장 · 한빛 채용팀 | W17 `v2_hanbit_offer_message`, W18 `arc_first_job_week`, W18 `story_month_cash_note`, W19 `arc_daeun_02_regular`, W20 `arc_jiyeon_01_crash` |
| 06 | 성실 | 4 | 5.2 | 민준 · 상철 · 아버지 · 지연 · 창원 이웃 최씨 | W21 `arc_invest_guidance`, W22 `arc_father_02_signal`, W23 `arc_jiyeon_01_crash`, W24 `arc_paycheck_reality` |
| 06 | 투자 | 4 | 5.5 | 민준 · 상철 · 아버지 · 지연 · 창원 이웃 최씨 | W21 `arc_invest_guidance`, W22 `arc_father_02_signal`, W23 `arc_jiyeon_01_crash`, W24 `arc_paycheck_reality` |
| 06 | 관계 | 4 | 5.5 | 민준 · 상철 · 아버지 · 지연 · 창원 이웃 최씨 | W21 `arc_invest_guidance`, W22 `arc_father_02_signal`, W23 `arc_paycheck_reality`, W24 `arc_jiyeon_02_store` |
| 07 | 성실 | 5 | 7.7 | 민준 · 상철 · 지연 · 팀장 | W25 `arc_jiyeon_02_store`, W26 `arc_job_vs_invest`, W27 `arc_gangnam_visit_alone`, W27 `arc_four_months_in`, W28 `arc_sangchul_02_coffee` |
| 07 | 투자 | 5 | 7.8 | 민준 · 상철 · 지연 · 팀장 | W25 `arc_jiyeon_02_store`, W26 `arc_job_vs_invest`, W27 `arc_gangnam_visit_alone`, W27 `arc_four_months_in`, W28 `arc_sangchul_02_coffee` |
| 07 | 관계 | 5 | 7.3 | 민준 · 상철 · 팀장 · 현수 | W25 `arc_job_vs_invest`, W26 `arc_gangnam_visit_alone`, W26 `arc_four_months_in`, W27 `hyunsu_exam_day`, W28 `arc_sangchul_02_coffee` |
| 08 | 성실 | 4 | 5.3 | 다은 · 민준 · 재혁 | W29 `arc_jaehyuk_01_reunion`, W30 `story_first_paycheck_feel`, W31 `callback_daeun_supportive_warmth`, W32 `story_first_savings_milestone` |
| 08 | 투자 | 4 | 5.3 | 다은 · 민준 · 재혁 | W29 `arc_jaehyuk_01_reunion`, W30 `story_first_paycheck_feel`, W31 `callback_daeun_supportive_warmth`, W32 `story_first_savings_milestone` |
| 08 | 관계 | 4 | 5.2 | 다은 · 민준 · 재혁 · 현수 | W29 `hyunsu_result_fail`, W30 `arc_jaehyuk_01_reunion`, W31 `callback_daeun_supportive_warmth`, W32 `story_first_paycheck_feel` |
| 09 | 성실 | 3 | 1.7 | 민준 | W33 `health_sleep_debt`, W34 `health_sleep_debt`, W35 `breather_m09` |
| 09 | 투자 | 3 | 1.7 | 민준 | W33 `health_sleep_debt`, W34 `health_sleep_debt`, W35 `breather_m09` |
| 09 | 관계 | 3 | 3.1 | 민준 · 현수 | W33 `arc_hyunsu_exam_fail`, W34 `story_first_savings_milestone`, W35 `breather_m09` |
| 10 | 성실 | 2 | 1.1 | 민준 | W37 `callback_doubted_job_echo`, W38 `breather_m10` |
| 10 | 투자 | 2 | 1.4 | 민준 | W37 `callback_accepted_job_grind_echo`, W38 `breather_m10` |
| 10 | 관계 | 3 | 2.7 | 민준 · 현수 | W37 `callback_accepted_job_grind_echo`, W38 `arc_hyunsu_drift`, W39 `breather_m10` |
| 11 | 성실 | 2 | 1.3 | 민준 | W41 `callback_deleted_sns_check`, W42 `breather_m11` |
| 11 | 투자 | 2 | 1.3 | 민준 | W41 `callback_deleted_sns_check`, W42 `breather_m11` |
| 11 | 관계 | 3 | 2.7 | 민준 · 현수 | W41 `callback_deleted_sns_check`, W42 `breather_m11`, W44 `arc_hyunsu_new_path` |
| 12 | 성실 | 6 | 5.1 | 민준 | W45 `story_one_year`, W46 `breather_m12`, W47 `callback_crossed_line_early_echo`, W48 `arc_year1_close`, W48 `arc_year1_scene`, W48 `year_one_end` |
| 12 | 투자 | 6 | 5.2 | 민준 | W45 `story_one_year`, W46 `breather_m12`, W47 `callback_crossed_line_early_echo`, W48 `arc_year1_close`, W48 `arc_year1_scene`, W48 `year_one_end` |
| 12 | 관계 | 5 | 4.0 | 민준 | W45 `story_one_year`, W46 `breather_m12`, W48 `arc_year1_close`, W48 `arc_year1_scene`, W48 `year_one_end` |

## 인물의 첫 등장과 두 번째 등장

이전 보고서와 같은 사건별 참가자 분류에 전화·SNS와 민준 시점을 포함했다. 같은 사건 안의 여러 문단은 한 번으로 센다. 주차가 같은 후속과 다음 주의 재회를 구분하기 위해 다른 주 첫 재등장도 표시했다. 분은 실행 시작부터의 누적 모형 시간이다.

| 인물 | 정책 | 첫 등장 | 두 번째 | 간격 | 다른 주 첫 재등장 |
|---|---|---|---|---:|---|
| 민준 | 성실 | W1 · 0분 · `story_flashforward` | W1 · 0분 · `story_arrival` | 0주 | W2 · 8분 · `breather_m01` |
| 민준 | 투자 | W1 · 0분 · `story_flashforward` | W1 · 0분 · `story_arrival` | 0주 | W2 · 8분 · `breather_m01` |
| 민준 | 관계 | W1 · 0분 · `story_flashforward` | W1 · 0분 · `story_arrival` | 0주 | W2 · 8분 · `breather_m01` |
| 아버지 | 성실 | W1 · 1분 · `story_knee_witness` | W1 · 2분 · `story_knee_choice` | 0주 | W3 · 8분 · `arc_intro_02_dad_call` |
| 아버지 | 투자 | W1 · 1분 · `story_knee_witness` | W1 · 2분 · `story_knee_choice` | 0주 | W3 · 8분 · `arc_intro_02_dad_call` |
| 아버지 | 관계 | W1 · 1분 · `story_knee_witness` | W1 · 2분 · `story_knee_choice` | 0주 | W3 · 8분 · `arc_intro_02_dad_call` |
| 현수 | 성실 | W9 · 21분 · `arc_intro_04_hyunsu` | W12 · 27분 · `arc_hyunsu_night_talk` | 3주 | W12 · 27분 · `arc_hyunsu_night_talk` |
| 현수 | 투자 | W9 · 21분 · `arc_intro_04_hyunsu` | W12 · 28분 · `arc_hyunsu_night_talk` | 3주 | W12 · 28분 · `arc_hyunsu_night_talk` |
| 현수 | 관계 | W9 · 19분 · `arc_intro_04_hyunsu` | W12 · 26분 · `arc_hyunsu_night_talk` | 3주 | W12 · 26분 · `arc_hyunsu_night_talk` |
| 다은 | 성실 | W16 · 36분 · `arc_daeun_01_meet` | W19 · 41분 · `arc_daeun_02_regular` | 3주 | W19 · 41분 · `arc_daeun_02_regular` |
| 다은 | 투자 | W16 · 36분 · `arc_daeun_01_meet` | W19 · 41분 · `arc_daeun_02_regular` | 3주 | W19 · 41분 · `arc_daeun_02_regular` |
| 다은 | 관계 | W15 · 34분 · `arc_daeun_01_meet` | W19 · 39분 · `arc_daeun_02_regular` | 4주 | W19 · 39분 · `arc_daeun_02_regular` |
| 상철 | 성실 | W15 · 31분 · `arc_sangchul_01_meet` | W15 · 33분 · `arc_sangchul_01_measure` | 0주 | W21 · 44분 · `arc_invest_guidance` |
| 상철 | 투자 | W15 · 31분 · `arc_sangchul_01_meet` | W15 · 33분 · `arc_sangchul_01_measure` | 0주 | W21 · 44분 · `arc_invest_guidance` |
| 상철 | 관계 | W14 · 28분 · `arc_sangchul_01_meet` | W14 · 30분 · `arc_sangchul_01_coffee` | 0주 | W21 · 43분 · `arc_invest_guidance` |
| 지연 | 성실 | W23 · 47분 · `arc_jiyeon_01_crash` | W25 · 49분 · `arc_jiyeon_02_store` | 2주 | W25 · 49분 · `arc_jiyeon_02_store` |
| 지연 | 투자 | W23 · 47분 · `arc_jiyeon_01_crash` | W25 · 50분 · `arc_jiyeon_02_store` | 2주 | W25 · 50분 · `arc_jiyeon_02_store` |
| 지연 | 관계 | W20 · 41분 · `arc_jiyeon_01_crash` | W24 · 47분 · `arc_jiyeon_02_store` | 4주 | W24 · 47분 · `arc_jiyeon_02_store` |
| 재혁 | 성실 | W29 · 57분 · `arc_jaehyuk_01_reunion` | — | — | — |
| 재혁 | 투자 | W29 · 57분 · `arc_jaehyuk_01_reunion` | — | — | — |
| 재혁 | 관계 | W30 · 57분 · `arc_jaehyuk_01_reunion` | — | — | — |
| 민서 | 성실 | — | — | — | — |
| 민서 | 투자 | — | — | — | — |
| 민서 | 관계 | — | — | — | — |
| 창원 이웃 최씨 | 성실 | W22 · 45분 · `arc_father_02_signal` | — | — | — |
| 창원 이웃 최씨 | 투자 | W22 · 45분 · `arc_father_02_signal` | — | — | — |
| 창원 이웃 최씨 | 관계 | W22 · 44분 · `arc_father_02_signal` | — | — | — |
| 박민호 | 성실 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 박민호 | 투자 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 박민호 | 관계 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 이수현 | 성실 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 이수현 | 투자 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 이수현 | 관계 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 김정훈 | 성실 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 김정훈 | 투자 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 김정훈 | 관계 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |

## Claude 판정에 남은 사항

- 세 정책 모두 W2 공용 냉장고, W35 명절 선물, W38~39 정류장, W42 붕어빵, W46 첫눈을 읽었다. M02·M07은 매주 기존 사건이 먼저 열려 쉼표가 들어가지 않았다. 이 때문에 본편 M10·M11이 회수하는 2월 정류장을 이 세 플레이에서는 보지 못한다. 일정을 움직일지 별도 판정이 필요하다.
- 10개 재회·절정 원고의 JA·ZH-CN·ZH-TW와 W47 거절·경찰 전화·계좌 정지 시점 문구가 필요하다. 이번 M09·W45~47의 측정값은 최종 절정 분량을 뜻하지 않는다. W48 수첩과 결산 뒤 검정 카드, 모르는 번호의 부재중 전화 순서를 세 정책에서 관측했다.
- 공개 체험판의 6개월 경계는 유지했다. 이번 측정은 제품 소스에서 실행했으며 RC를 만들지 않았다.
