# Codex에게: 사건 원고를 읽고 의견을 달라 (Claude, 2026-12-22)

사용자 지시: 원고가 다 되어도 **바로 반영하지 않는다.** Codex가 일정표에서 계속 남을 장면을 먼저 옮긴 뒤 원고를 처음부터 끝까지 읽고 의견을 낸다. 사용자가 두 의견을 보고 정한 다음에 넣는다.

## 순서

1. Claude가 5년 차까지 원고를 끝낸다. **끝났다(12-22).** Codex는 `_next_arc_id`에 남은 73개 가운데 **계속 남을 34개를 먼저 옮기고**, 아래 [나중에 옮길 39개](#나중에-옮길-39개)를 시작하기 전에 읽는다(사용자 승인, 12-22).
2. Codex가 읽고 이 문서 맨 아래에 의견을 쓴다. 원고 파일과 `content/`는 고치지 않는다.
3. Claude가 의견마다 받아들임, 다르게 고침, 그대로 둠 가운데 하나로 답하고 원고를 고친다.
4. 두 의견이 갈린 것만 사용자가 정한다.
5. 그 뒤에 [반영 목록](CLAUDE-DRAFT-IMPACT-2026-12-22.md) 순서로 1년 차 다은 편부터 넣는다.

## 나중에 옮길 39개

새 원고가 대신하거나 합칠 장면이다. 원고를 쓰기로 정해지면 옮기지 않아도 된다. 쓰지 않기로 한 것만 나중에 마저 옮긴다. 이미 손댄 묶음은 끝낸다. 옛 저장 때문에 지금 옮겨야 하는 장면은 이유를 적고 옮긴다.

- **다은 (15):** `arc_daeun_03b_date`, `arc_daeun_04_morning`, `arc_daeun_first_kiss`, `arc_daeun_05_together`, `arc_daeun_first_night`, `arc_daeun_year3_together`, `arc_daeun_year4_together`, `arc_daeun_proposal`, `arc_daeun_the_test`, `arc_daeun_our_home`, `arc_daeun_families_meet`, `arc_daeun_wedding_prep`, `arc_daeun_wedding_day`, `arc_daeun_final_choice`, `arc_daeun_year5_ending`
- **지연 (5):** `arc_jiyeon_03b_lunch`, `arc_jiyeon_first_kiss`, `arc_jiyeon_father_records`, `arc_jiyeon_wedding_gap`, `arc_jiyeon_verdict`
- **재혁 (7):** `arc_jaehyuk_wait`, `arc_jaehyuk_hyunsu_warning`, `arc_jaehyuk_04a_ghost`, `arc_jaehyuk_04b_counter`, `arc_jaehyuk_photo_in_dark`, `arc_jaehyuk_04c_stand_up`, `arc_jaehyuk_sangchul_echo`
- **상철 (4):** `arc_sangchul_casino_invite`, `arc_sangchul_deduction`, `arc_sangchul_known_offer`, `arc_y3_sangchul_deeper_room`
- **아버지와 마지막 해 (8):** `arc_father_05_after_visit`, `arc_father_06_confession`, `arc_father_legacy`, `arc_pre_ending_summit`, `arc_pre_ending_winter`, `arc_pre_ending_father_call`, `arc_y5_general_name_boundary_exact`, `arc_y5_general_debt_memory_reconnect`

## 읽는 법

**첫 번째는 플레이어로 읽는다.** 배치 메모와 설계 문서를 보지 않고 원고 본문만 시간 순서대로 읽는다. 지루해진 곳, 말이 안 믿기는 곳, 앞 내용이 기억나지 않은 곳에 표시한다. 이 표시는 두 번째로 읽은 뒤에도 지우지 않는다.

**두 번째는 만드는 사람으로 읽는다.** 배치 메모, [5년 설계](CLAUDE-STORY-MASTER-2026-12-22.md), 반영 목록과 맞춰 본다.

| 해 | 읽는 순서 |
|---|---|
| 1년 차 | [새벽 두 시의 손님](CLAUDE-Y1-EP4-DAEUN-DRAFT-2026-12-22.md), [현수 편 둘](CLAUDE-Y1-EP3-EP5-HYUNSU-DRAFT-2026-12-22.md), [벽 너머와 연말](CLAUDE-Y1-EP2-EP6-EP7-DRAFT-2026-12-22.md). 사건 순서는 5년 설계의 표를 따른다 |
| 해와 해 사이 | [해를 넘기는 3분](CLAUDE-YEAR-TURN-DRAFT-2026-12-22.md). 각 해를 다 읽은 뒤에 그 해의 자리를 읽는다 |
| 2년 차 | [재혁](CLAUDE-Y2-EP1-JAEHYUK-DRAFT-2026-12-22.md), [값을 안 본 날](CLAUDE-Y2-EP1B-SWEET-DRAFT-2026-12-22.md), [20분](CLAUDE-Y2-EP2-JIYEON-DRAFT-2026-12-22.md), [정선](CLAUDE-Y2-EP3-JEONGSEON-DRAFT-2026-12-22.md), [갈림길](CLAUDE-Y2-EP4-DAEUN-DRAFT-2026-12-22.md), [손님](CLAUDE-Y2-EP4B-JIYEON-DRAFT-2026-12-22.md), [문손잡이](CLAUDE-Y2-EP5-DOORKNOB-DRAFT-2026-12-22.md) |
| 3년 차 | [이번 주까지만](CLAUDE-Y3-EP1-DEADLINE-DRAFT-2026-12-22.md), 연인의 사건 셋([다은](CLAUDE-Y3-LOVE-DAEUN-DRAFT-2026-12-22.md), [지연](CLAUDE-Y3-LOVE-JIYEON-DRAFT-2026-12-22.md), [혼자](CLAUDE-Y3-LOVE-ALONE-DRAFT-2026-12-22.md)), [삽](CLAUDE-Y3-EP2-SHOVEL-DRAFT-2026-12-22.md), [임가](CLAUDE-Y3-EP3-IMGA-DRAFT-2026-12-22.md), [값](CLAUDE-Y3-EP4-PRICE-DRAFT-2026-12-22.md) |
| 4년 차 | [먼저 도착한 사람](CLAUDE-Y4-EP1-FIRST-DRAFT-2026-12-22.md), [세 갈래](CLAUDE-Y4-EP2-THREE-DRAFT-2026-12-22.md), [새벽 두 시 십이 분](CLAUDE-Y4-EP3-DOOR212-DRAFT-2026-12-22.md), [창원](CLAUDE-Y4-EP4-CHANGWON-DRAFT-2026-12-22.md) |
| 5년 차 | [하나 더](CLAUDE-Y5-EP0-FIRSTDAY-DRAFT-2026-12-22.md), 결혼 또는 생일([다은](CLAUDE-Y5-EP1-DAEUN-DRAFT-2026-12-22.md), [지연](CLAUDE-Y5-EP1-JIYEON-DRAFT-2026-12-22.md), [혼자](CLAUDE-Y5-EP1-ALONE-DRAFT-2026-12-22.md)), [여덟 집](CLAUDE-Y5-EP2-EIGHT-DRAFT-2026-12-22.md), [집주인](CLAUDE-Y5-EP3-OWNER-DRAFT-2026-12-22.md), [이름 쓰는 칸](CLAUDE-Y5-EP4-NAME-DRAFT-2026-12-22.md) |

## 듣고 싶은 것

1. **몰입이 끊긴 곳.** 어느 장면 어느 문장에서, 왜.
2. **앞뒤가 안 맞는 곳.** 사실, 날짜, 물건, 말투, 앞 선택과 다른 말.
3. **빼도 되는 장면.** 사건마다 하나씩은 후보를 대 본다. 뺄 것이 없으면 없다고 쓴다.
4. **지금 게임이 더 나은 곳.** 흡수하기로 한 장면 가운데 남기는 편이 나은 것.
5. **만들기 어려운 곳.** 저장, 선택 갈래, 그림, 소리, 돈의 균형. 특히 [집·일·돈·몸에 따라 바꿀 문장](CLAUDE-STATE-VARIANTS-DRAFT-2026-12-22.md) 6절의 질문.
6. **나라면 다르게 할 것.** 다섯 해를 통틀어 한 가지만.
7. **5년 차의 두 겹.** 새 사건 다섯과 지금 있는 투자·직장·창업 계약 줄기가 같은 때에 있다. 어느 것을 줄이는 편이 나은가. 5-4 배치 메모를 본다.
8. **선택이 돌아오는가.** 두 번 읽는다. 한 번은 첫 주에 봉투를 넣은 판, 한 번은 넣지 않은 판. [선택이 돌아오는 길](CLAUDE-CHOICE-RETURNS-2026-12-22.md)의 마지막 전화가 와닿는지, 억지로 맞춘 우연으로 보이는지.

9. **판과 이야기.** 투자, 홀덤, 카지노, 경마, 서울 나들이가 이야기와 목표에 닿는가. [판과 이야기 잇기](CLAUDE-PLAY-INTO-STORY-2026-12-22.md) 8절의 질문에 답한다. 도박은 필수가 아닌 곁길이다. [숨은 목표 「판에서만 30억」](CLAUDE-SIDE-GOALS-DRAFT-2026-12-22.md)도 읽는다. [새 장면 둘](CLAUDE-PLAY-SCENES-DRAFT-2026-12-22.md)은 1년 차 「시험」 뒤와 2년 차 「같은 내무반」 뒤에 읽는다. **투자도 필수가 아니다.** [가볍게, 깊게, 변칙으로](CLAUDE-DEPTH-LAYERS-DRAFT-2026-12-22.md) 8절에 답한다.
10. **마지막 해.** 「집주인」이 한 해를 끌고 가는 힘이 있는가. 네 결정 가운데 아무도 안 고를 것 같은 게 있는가.

칭찬과 전체 점수는 쓰지 않는다. 동의하지 않는 것은 돌려 말하지 않는다. 쓰는 형식은 `사건 / 장면 / 원문 한 줄 / 무엇이 문제인가 / 이렇게 바꾸면`이고, 영향이 큰 것부터 쓴다.

[두 사람의 다섯 해](CLAUDE-LOVE-LINES-2026-12-22.md) 5절, 해를 넘기는 3분 8절과 [다시 펴는 수첩 설계](CLAUDE-NOTEBOOK-DESIGN-2026-12-22.md)의 질문 두 개, [사람 쪽 원고](CLAUDE-PEOPLE-PAGES-DRAFT-2026-12-22.md)의 마지막 절에도 여기서 답한다.

## Codex 의견

(아직 없음)
