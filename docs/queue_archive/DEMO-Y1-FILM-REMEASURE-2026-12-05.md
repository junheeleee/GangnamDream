# 첫해 영화 배치 재측정 · 2026-12-05

본편 새 게임에서 성실·투자·관계 세 정책이 W1부터 W48 결산과 두 쪽 끝 카드까지 도달했다. 각 정책의 기존 시드와 실제 선택 입력을 사용했다. Claude가 승인한 10장면과 W47 거절 회수를 반영한 main에서 다시 측정했다.

[원본 재측정 로그·쪽 관측·사건별 시간·재현 스크립트](DEMO-Y1-FILM-EVIDENCE-2026-12-05.zip) · [이사 원인](DEMO-Y1-FILM-HOUSING-2026-12-05.md) · [원화 비교](DEMO-Y1-FILM-ART-2026-12-05.md) · [이전 준비도](DEMO-Y1-READINESS.md)

기존 모형과 같은 조건으로 실제 표시한 한국어 본문·결과·선택지의 공백 제외 320자당 1분, 표시 쪽당 2초, 선택 레일당 5초를 더했다. 조작·설정·월 정산 소요 시간은 제외했다. 끝 카드는 W48 결산 직후로 집계했다. 시드가 정책마다 다르므로 정책 간 차이에는 시드의 영향도 있다.

| 정책 | 이전 장면 | 이번 장면 | 이전 모형 분 | 이번 모형 분 |
|---|---:|---:|---:|---:|
| 성실 | 61 | 65 | 75.9 | 77.5 |
| 투자 | 62 | 66 | 76.7 | 79.0 |
| 관계 | 60 | 66 | 70.5 | 76.7 |

실행 소스 [e72331759](https://github.com/junheeleee/GangnamDream/commit/e72331759fb5e3bdebeeb46c60b4fd7b8211d9d2). 실제 플레이 시간은 사용자별로 달라진다. 직전 부분 편성의 연간 모형 분은 성실 71.5, 투자 72.2, 관계 73.6이었다.

### 후반부와 플레이어가 고른 문

| 정책 | M09 | M10 | M11 | M12 | W45에 고른 문 | W47에 실제로 읽은 장면 |
|---|---:|---:|---:|---:|---|---|
| 성실 | 5.1분 | 1.1분 | 2.7분 | 6.9분 | `arc_y1_current_route_open_door` | `callback_crossed_line_early_echo` |
| 투자 | 5.7분 | 2.1분 | 2.7분 | 7.0분 | `arc_y1_sangchul_open_door` | `callback_crossed_line_early_echo` |
| 관계 | 4.8분 | 1.3분 | 2.7분 | 7.4분 | `arc_y1_jaehyuk_open_door` | `callback_refused_first_line_year_end` |

- 세 정책 모두 W6 SNS 직전에 2월 정류장을 읽었다. M7 우산과 M12 첫눈은 해당 월에 빈 주가 없어 세 판에서 열리지 않았다. M9 명절 선물은 성실·관계에서만 열렸다. M10 정류장과 M11 붕어빵은 세 판 모두 열렸다.
- W35에 성실은 다은, 투자·관계는 지연에게 먼저 연락했다. 세 정책은 전부 고시원에 남았다. 별도 성실 대조군은 W19·W25 연락처를 닫았다. W29에 실제 계약 가능 자금으로 주거 업그레이드를 호출한 뒤 고시원 퇴실과 원룸 입주를 거쳐 W35 연락처에서 현수를 골랐고 W48 연말 수첩 다음에 전화가 열렸다. 이사 대조군은 자연 정책 빈도에 넣지 않았다.
- 또 다른 새 게임에서 연락처와 일정을 닫아 W35 무연락, W45 어느 곳에도 가지 않은 장면을 읽었다. W8에 150만원을 반환한 대조군은 W47에 반환 회수를 읽었다. 이렇게 세 정책과 대조군을 합쳐 승인된 10개 장면 전부의 실제 표시를 확인했다.
- 월 구분은 4주 단위다. 문서에서 M11 절정으로 부르는 W45는 실제 달력의 M12 첫 주다. 재측정 표는 런타임 달력을 따른다.
- 보호된 공개 체험판은 새 저장 5언어에서 W2·W6을 각각 한 번 읽고 W24로 끝났다. KO·ZH-CN은 패드 입력, EN·ZH-TW는 키보드, JA는 마우스를 Godot에 주입했다. RC는 생성하지 않았다.

Claude는 [설계 §10](../queue_backlog/CLAUDE-Y1-FILM-PLAN-2026-12-05.md)에서 구조·분량을 통과로 판정하고 W47 신규 사건의 일본어·간체·번체 24잎을 접수했다. 수정된 중국어 표현을 포함한 최종 소스에서 세 정책과 대조군의 사건 순서가 판정 후보와 모두 일치했다. M10 분량과 자연 이사 여부는 실플레이로 확인할 항목이다.

상철 현장의 입구를 첫 만남 증거로 확인했다. 중개사무소·카페 첫 만남은 각각 입구를 열었고, 첫 만남 없이 커피 기록만 있는 저장은 열지 않았다. 여섯 가지 조합 검사 후 세 정책과 대조군 세 판을 재실행했다. 판정본과 사건 순서·월별 시간 표가 같았다.

## 월별 실제 등장

| 월 | 정책 | 장면 | 모형 분 | 인물 | 실제 사건 |
|---|---|---:|---:|---|---|
| 01 | 성실 | 16 | 11.2 | 민준 · 아버지 · 채권자 | W1 `story_flashforward`, W1 `story_arrival`, W1 `story_knee_door`, W1 `story_knee_witness`, W1 `story_knee_choice`, W1 `story_last_payment_wait`, W1 `story_last_payment_word`, W1 `story_last_payment_exit`, W1 `story_prologue_dad`, W1 `story_prologue_goal`, W1 `story_prologue_meal`, W1 `story_pressure`, W1 `chapter_card_33`, W2 `breather_m01`, W3 `arc_intro_02_dad_call`, W4 `arc_temptation_01` |
| 01 | 투자 | 16 | 11.3 | 민준 · 아버지 · 채권자 | W1 `story_flashforward`, W1 `story_arrival`, W1 `story_knee_door`, W1 `story_knee_witness`, W1 `story_knee_choice`, W1 `story_last_payment_wait`, W1 `story_last_payment_word`, W1 `story_last_payment_exit`, W1 `story_prologue_dad`, W1 `story_prologue_goal`, W1 `story_prologue_meal`, W1 `story_pressure`, W1 `chapter_card_33`, W2 `breather_m01`, W3 `arc_intro_02_dad_call`, W4 `arc_temptation_01` |
| 01 | 관계 | 16 | 10.8 | 민준 · 아버지 · 채권자 | W1 `story_flashforward`, W1 `story_arrival`, W1 `story_knee_door`, W1 `story_knee_witness`, W1 `story_knee_choice`, W1 `story_last_payment_wait`, W1 `story_last_payment_word`, W1 `story_last_payment_exit`, W1 `story_prologue_dad`, W1 `story_prologue_goal`, W1 `story_prologue_meal`, W1 `story_pressure`, W1 `chapter_card_33`, W2 `breather_m01`, W3 `arc_intro_02_dad_call`, W4 `arc_temptation_01` |
| 02 | 성실 | 5 | 10.6 | 김정훈 · 민준 · 박민호 · 이수현 · 카페의 남자 · 한빛 면접관 | W5 `v2_hanbit_interview`, W6 `breather_m02`, W6 `arc_intro_03_sns`, W7 `cafe_00`, W8 `arc_temptation_fallout` |
| 02 | 투자 | 5 | 10.6 | 김정훈 · 민준 · 박민호 · 이수현 · 카페의 남자 · 한빛 면접관 | W5 `v2_hanbit_interview`, W6 `breather_m02`, W6 `arc_intro_03_sns`, W7 `cafe_00`, W8 `arc_temptation_fallout` |
| 02 | 관계 | 5 | 9.0 | 김정훈 · 민준 · 박민호 · 이수현 · 카페의 남자 · 한빛 면접관 | W5 `v2_hanbit_interview`, W6 `breather_m02`, W6 `arc_intro_03_sns`, W7 `cafe_00`, W8 `arc_temptation_clean` |
| 03 | 성실 | 5 | 7.4 | 민준 · 현수 | W9 `arc_intro_04_hyunsu`, W9 `arc_chapter1_close`, W10 `arc_job_first_rejection`, W11 `arc_money_check_mid`, W12 `arc_hyunsu_night_talk` |
| 03 | 투자 | 5 | 7.4 | 민준 · 현수 | W9 `arc_intro_04_hyunsu`, W9 `arc_chapter1_close`, W10 `arc_job_first_rejection`, W11 `arc_money_check_mid`, W12 `arc_hyunsu_night_talk` |
| 03 | 관계 | 6 | 7.7 | 민준 · 팀장 · 현수 | W9 `arc_intro_04_hyunsu`, W9 `arc_chapter1_close`, W10 `arc_job_first_rejection`, W10 `story_month_cash_note`, W11 `arc_money_check_low`, W12 `arc_hyunsu_night_talk` |
| 04 | 성실 | 7 | 8.6 | 경마신문을 든 남자 · 다은 · 민준 · 상철 · 팀장 | W13 `arc_gosiwon_wall`, W14 `racetrack_mentor_meet`, W14 `story_month_cash_note`, W15 `arc_sangchul_01_meet`, W15 `arc_sangchul_01_measure`, W15 `arc_sangchul_01_answer`, W16 `arc_daeun_01_meet` |
| 04 | 투자 | 7 | 8.6 | 경마신문을 든 남자 · 다은 · 민준 · 상철 · 팀장 | W13 `arc_gosiwon_wall`, W14 `racetrack_mentor_meet`, W14 `story_month_cash_note`, W15 `arc_sangchul_01_meet`, W15 `arc_sangchul_01_measure`, W15 `arc_sangchul_01_answer`, W16 `arc_daeun_01_meet` |
| 04 | 관계 | 7 | 9.1 | 다은 · 민준 · 상철 · 아버지 · 팀장 | W13 `arc_gosiwon_wall`, W14 `arc_sangchul_01_meet`, W14 `arc_sangchul_01_coffee`, W14 `arc_sangchul_01_answer`, W14 `story_month_cash_note`, W15 `arc_daeun_01_meet`, W16 `arc_father_01_call` |
| 05 | 성실 | 5 | 6.7 | 다은 · 민준 · 아버지 · 팀장 · 한빛 채용팀 | W17 `v2_hanbit_offer_message`, W18 `arc_first_job_week`, W18 `story_month_cash_note`, W19 `arc_y1_daeun_second_crossing`, W20 `arc_father_01_call` |
| 05 | 투자 | 5 | 6.6 | 다은 · 민준 · 아버지 · 팀장 · 한빛 채용팀 | W17 `v2_hanbit_offer_message`, W18 `arc_first_job_week`, W18 `story_month_cash_note`, W19 `arc_daeun_02_regular`, W20 `arc_father_01_call` |
| 05 | 관계 | 5 | 7.0 | 다은 · 민준 · 지연 · 팀장 · 한빛 채용팀 | W17 `v2_hanbit_offer_message`, W18 `arc_first_job_week`, W18 `story_month_cash_note`, W19 `arc_y1_daeun_second_crossing`, W20 `arc_jiyeon_01_crash` |
| 06 | 성실 | 4 | 5.2 | 민준 · 상철 · 아버지 · 지연 · 창원 이웃 최씨 | W21 `arc_invest_guidance`, W22 `arc_father_02_signal`, W23 `arc_jiyeon_01_crash`, W24 `arc_paycheck_reality` |
| 06 | 투자 | 4 | 5.5 | 민준 · 상철 · 아버지 · 지연 · 창원 이웃 최씨 | W21 `arc_invest_guidance`, W22 `arc_father_02_signal`, W23 `arc_jiyeon_01_crash`, W24 `arc_paycheck_reality` |
| 06 | 관계 | 4 | 5.6 | 민준 · 상철 · 아버지 · 지연 · 창원 이웃 최씨 | W21 `arc_invest_guidance`, W22 `arc_father_02_signal`, W23 `arc_paycheck_reality`, W24 `arc_y1_jiyeon_second_crossing` |
| 07 | 성실 | 4 | 6.4 | 민준 · 상철 · 지연 · 현수 | W25 `arc_y1_jiyeon_second_crossing`, W26 `hyunsu_exam_day`, W27 `hyunsu_result_fail`, W28 `arc_sangchul_02_coffee` |
| 07 | 투자 | 4 | 6.4 | 민준 · 상철 · 지연 · 현수 | W25 `arc_y1_jiyeon_second_crossing`, W26 `hyunsu_exam_day`, W27 `hyunsu_result_fail`, W28 `arc_sangchul_02_coffee` |
| 07 | 관계 | 4 | 5.8 | 민준 · 상철 · 팀장 · 현수 | W25 `arc_job_vs_invest`, W26 `hyunsu_exam_day`, W27 `hyunsu_result_fail`, W28 `arc_sangchul_02_coffee` |
| 08 | 성실 | 4 | 5.4 | 민준 · 재혁 · 팀장 · 현수 | W29 `arc_job_vs_invest`, W30 `arc_jaehyuk_01_reunion`, W31 `arc_hyunsu_exam_fail`, W32 `story_first_paycheck_feel` |
| 08 | 투자 | 4 | 4.9 | 다은 · 민준 · 재혁 · 팀장 · 현수 | W29 `arc_job_vs_invest`, W30 `arc_jaehyuk_01_reunion`, W31 `callback_daeun_supportive_warmth`, W32 `arc_hyunsu_exam_fail` |
| 08 | 관계 | 4 | 5.5 | 민준 · 재혁 · 현수 | W29 `arc_jaehyuk_01_reunion`, W30 `story_first_paycheck_feel`, W31 `arc_hyunsu_exam_fail`, W32 `story_first_savings_milestone` |
| 09 | 성실 | 4 | 5.1 | 다은 · 민준 · 현수 | W33 `story_first_savings_milestone`, W34 `breather_m09`, W35 `arc_daeun_02_regular`, W36 `arc_hyunsu_drift` |
| 09 | 투자 | 4 | 5.7 | 민준 · 지연 | W33 `story_first_paycheck_feel`, W34 `story_first_savings_milestone`, W35 `arc_y1_jiyeon_relationship_reentry`, W36 `health_sleep_debt` |
| 09 | 관계 | 4 | 4.8 | 민준 · 지연 · 현수 | W33 `callback_accepted_job_grind_echo`, W34 `breather_m09`, W35 `arc_y1_jiyeon_relationship_reentry`, W36 `arc_hyunsu_drift` |
| 10 | 성실 | 2 | 1.1 | 민준 | W37 `callback_doubted_job_echo`, W38 `breather_m10` |
| 10 | 투자 | 3 | 2.1 | 민준 · 현수 | W37 `arc_hyunsu_drift`, W38 `health_sleep_debt`, W39 `breather_m10` |
| 10 | 관계 | 2 | 1.3 | 다은 · 민준 | W37 `callback_daeun_first_kind_memory`, W38 `breather_m10` |
| 11 | 성실 | 3 | 2.7 | 민준 · 현수 | W41 `callback_deleted_sns_check`, W42 `arc_hyunsu_new_path`, W43 `breather_m11` |
| 11 | 투자 | 3 | 2.7 | 민준 · 현수 | W41 `callback_deleted_sns_check`, W42 `breather_m11`, W43 `arc_hyunsu_new_path` |
| 11 | 관계 | 3 | 2.7 | 민준 · 현수 | W41 `callback_deleted_sns_check`, W42 `arc_hyunsu_new_path`, W43 `breather_m11` |
| 12 | 성실 | 6 | 6.9 | 민준 · 현장 담당자 | W45 `arc_y1_current_route_open_door`, W46 `story_one_year`, W47 `callback_crossed_line_early_echo`, W48 `arc_year1_close`, W48 `arc_year1_scene`, W48 `year_one_end` |
| 12 | 투자 | 6 | 7.0 | 민준 · 상철 | W45 `arc_y1_sangchul_open_door`, W46 `story_one_year`, W47 `callback_crossed_line_early_echo`, W48 `arc_year1_close`, W48 `arc_year1_scene`, W48 `year_one_end` |
| 12 | 관계 | 6 | 7.4 | 민준 · 수사관 · 재혁 | W45 `arc_y1_jaehyuk_open_door`, W46 `story_one_year`, W47 `callback_refused_first_line_year_end`, W48 `arc_year1_close`, W48 `arc_year1_scene`, W48 `year_one_end` |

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
| 현수 | 성실 | W9 · 22분 · `arc_intro_04_hyunsu` | W12 · 28분 · `arc_hyunsu_night_talk` | 3주 | W12 · 28분 · `arc_hyunsu_night_talk` |
| 현수 | 투자 | W9 · 22분 · `arc_intro_04_hyunsu` | W12 · 28분 · `arc_hyunsu_night_talk` | 3주 | W12 · 28분 · `arc_hyunsu_night_talk` |
| 현수 | 관계 | W9 · 20분 · `arc_intro_04_hyunsu` | W12 · 26분 · `arc_hyunsu_night_talk` | 3주 | W12 · 26분 · `arc_hyunsu_night_talk` |
| 다은 | 성실 | W16 · 37분 · `arc_daeun_01_meet` | W19 · 41분 · `arc_y1_daeun_second_crossing` | 3주 | W19 · 41분 · `arc_y1_daeun_second_crossing` |
| 다은 | 투자 | W16 · 37분 · `arc_daeun_01_meet` | W19 · 41분 · `arc_daeun_02_regular` | 3주 | W19 · 41분 · `arc_daeun_02_regular` |
| 다은 | 관계 | W15 · 34분 · `arc_daeun_01_meet` | W19 · 40분 · `arc_y1_daeun_second_crossing` | 4주 | W19 · 40분 · `arc_y1_daeun_second_crossing` |
| 상철 | 성실 | W15 · 32분 · `arc_sangchul_01_meet` | W15 · 34분 · `arc_sangchul_01_measure` | 0주 | W21 · 45분 · `arc_invest_guidance` |
| 상철 | 투자 | W15 · 32분 · `arc_sangchul_01_meet` | W15 · 34분 · `arc_sangchul_01_measure` | 0주 | W21 · 45분 · `arc_invest_guidance` |
| 상철 | 관계 | W14 · 29분 · `arc_sangchul_01_meet` | W14 · 30분 · `arc_sangchul_01_coffee` | 0주 | W21 · 44분 · `arc_invest_guidance` |
| 지연 | 성실 | W23 · 47분 · `arc_jiyeon_01_crash` | W25 · 50분 · `arc_y1_jiyeon_second_crossing` | 2주 | W25 · 50분 · `arc_y1_jiyeon_second_crossing` |
| 지연 | 투자 | W23 · 47분 · `arc_jiyeon_01_crash` | W25 · 50분 · `arc_y1_jiyeon_second_crossing` | 2주 | W25 · 50분 · `arc_y1_jiyeon_second_crossing` |
| 지연 | 관계 | W20 · 42분 · `arc_jiyeon_01_crash` | W24 · 47분 · `arc_y1_jiyeon_second_crossing` | 4주 | W24 · 47분 · `arc_y1_jiyeon_second_crossing` |
| 재혁 | 성실 | W30 · 58분 · `arc_jaehyuk_01_reunion` | — | — | — |
| 재혁 | 투자 | W30 · 58분 · `arc_jaehyuk_01_reunion` | — | — | — |
| 재혁 | 관계 | W29 · 55분 · `arc_jaehyuk_01_reunion` | W45 · 69분 · `arc_y1_jaehyuk_open_door` | 16주 | W45 · 69분 · `arc_y1_jaehyuk_open_door` |
| 민서 | 성실 | — | — | — | — |
| 민서 | 투자 | — | — | — | — |
| 민서 | 관계 | — | — | — | — |
| 창원 이웃 최씨 | 성실 | W22 · 46분 · `arc_father_02_signal` | — | — | — |
| 창원 이웃 최씨 | 투자 | W22 · 46분 · `arc_father_02_signal` | — | — | — |
| 창원 이웃 최씨 | 관계 | W22 · 45분 · `arc_father_02_signal` | — | — | — |
| 박민호 | 성실 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 박민호 | 투자 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 박민호 | 관계 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 이수현 | 성실 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 이수현 | 투자 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 이수현 | 관계 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 김정훈 | 성실 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 김정훈 | 투자 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
| 김정훈 | 관계 | W6 · 14분 · `arc_intro_03_sns` | — | — | — |
