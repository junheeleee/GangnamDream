# 2년차를 영화 한 편으로 — 설계와 실행 순서 (Claude, 2026-12-08)

[1년차 영화 설계](CLAUDE-Y1-FILM-PLAN-2026-12-05.md)의 규칙 R1~R7을 그대로 쓴다. 근거는 [2년차 준비도](../queue_archive/DEMO-Y2-READINESS.md)다. 이 기간에는 Codex 토큰이 소진되어 Claude가 원고·번역·배선·검증을 모두 맡는다(사용자 12-08).

## 1. 진단

1. **1년차 결정이 2년차로 넘어오지 않는다.** W45에 고른 문(근무지·상철·재혁·없음)과 W47 회수를 직접 읽는 2년차 장면이 세 판 모두 0이다.
2. **봄(M14~M17)이 얇다.** 달마다 2~4분이다. 상철·재혁 두 번째 등장이 12~13주 뒤에야 온다.
3. **지연이 거의 없다.** 세 판 중 한 판에서 회수 한 장면만 나왔다.
4. **보스 장(M24)이 병실 하나로 끝난다.** 설계의 거울·월급 천장은 표시 0이다. 한 해의 문과 청구를 책상 위에 모으는 장면 `arc_y2_year_boss_receipts`가 꺼져 있다.
5. **꺼진 원고 13편은 품질이 충분하다.** 다만 반려된 월간 약속(`m20_*`, `m21_*` selected commitment)을 진입 조건으로 전제한다. 지금 제품에는 그 생산자가 없다. 그래서 1년차처럼 **실제 장면 영수증**으로 다시 묶는다.

## 2. 해의 질문

**“호의에 값을 매기기 시작하면, 사람이 남는가.”**

1년차의 문은 ‘누가 나를 들여보내 주는가’였다. 2년차에는 그 문이 청구서와 사람을 함께 들고 돌아온다.

## 3. 뼈대 (실제 영수증 기준)

| 막 | 월 | 장면 | 여는 조건(실제 기록) |
|---|---|---|---|
| 도입 | M13 | 기존 `arc_year_one_mark` | 유지 |
| 도입 | M14 | **`arc_y2_sangchul_source_review`** | W45 상철 문을 읽은 판. 상철이 첫 소개 자리를 다시 연다 |
| 고조 | M20 | **`arc_y2_sangchul_chosen_door`** | W45 상철 문 + M14 확인 장면을 읽은 판. 재개발 현장 두 번째 문 |
| 고조 | M20 | **`arc_y2_chosen_door_none`** | W45 ‘모두 지난 시각’을 읽은 판. 같은 실수가 다시 하루를 가져간다 |
| 반전 | M21 | **`arc_y2_open_door_cost`** / `_explanation` / `_cancel_repeat` | M20 상철 문의 선택별: 한 구역만 들어감→정산서, 사람들 앞에서 물음→기다린 담당자, 출입증 반납→반복 초대 |
| 반전 | M23 | **`arc_y2_hospital_door`** | 아버지 생존 판. 기존 W89 `arc_father_03_hospital` 다음 주말 |
| 보스 | M24 | 기존 `arc_father_04_visit`. 이어 **`arc_y2_year_boss_receipts`**, 기존 `arc_year2_close` | 병실 문(M23)의 선택을 W96 병실 장면이 읽는다 |

재혁·근무지 문을 고른 판의 M20~21은 기존 `arc_jaehyuk_02b_favor`(W80), 근무지 장면이 맡는다. 지연 갈래(`arc_y2_jiyeon_chosen_door`, `_relationship_fork`)는 1년차 지연 금요일 영수증이 있는 판의 M20·M22로 넣는다(2단계). `arc_y2_daeun_relationship_fork`는 활성 `arc_daeun_03_fork`와 같은 갈림을 다시 연다. 그래서 켜지 않는다(중복 판정). `arc_y2_casino_chosen_door`는 M19 `arc_sangchul_casino_*`와 정선 도착이 겹친다. 이것도 켜지 않는다. `arc_y2_money_structure`는 열린 빚 영수증 생산자가 없어 보류한다.

## 4. 실행 순서

1. **1단계(상철 갈래 + 보스).** source_review → chosen_door → open_door_cost 3종, chosen_door_none, hospital_door, year_boss_receipts. 모두 8편이고, 각각 JA·ZH-CN·ZH-TW 원고와 접수, 진입 배선, 런타임 검사를 갖춘다.
2. **2단계(지연 갈래).** jiyeon_chosen_door, jiyeon_relationship_fork. 1년차 지연 금요일·재진입 영수증을 읽는다.
3. **재측정.** 세 정책 W49~W96과 대조군(상철 문·지연·없음)으로 월별 분과 인물 간격을 1년차 보고 형식으로 낸다.

## 5. 원문 수정 원칙

옛 월간 약속을 전제한 문장(‘이미 고른 열린 빚’, ‘선택한 약속’)은 번역 전에 실제 장면 사실로 고친다. 유급 근무 확인 번호처럼 이 판에서 생기지 않은 사실은 발명하지 않는다.
