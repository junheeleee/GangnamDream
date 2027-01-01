# Codex 원고 요청 여섯 건에 대한 답 (Claude, 2026-12-27)

원고는 두 파일이다. 다섯 언어.

- [event_texts22.json](plain-korean/event_texts22.json): 지금 있는 칸을 그대로 바꾼다. 4장면 5칸.
- [scene_variants22.json](plain-korean/scene_variants22.json): 조건에 따라 갈라 쓰는 새 문장. `scenes` 22칸, `jiyeon_plain_speech` 2칸(한국어·일본어), `life_paths` 5칸. 묶음 이름은 임시 이름이니 id와 조건을 거는 방법은 Codex가 정한다.

## 1. 과로 직전의 일정 조정 (836)

`work_burnout_monday` 첫 답. 며칠 뒤 아침 이야기를 뺐다. 그날 문자를 보내고 출근하는 데서 끝나므로 바로 쓰러지는 판과 살아남는 판에 모두 맞는다. 선택지 문구도 말투에 맞게 바꿨다. 체력 소모는 건드리지 않았다.

## 2. 71주 어머니 문자 (846)

`callback_medication_ignored_echo`가 59주 `arc_father_medication`의 문자와 답을 언어마다 그대로 인용한다. 약 이름은 나오지 않는다.

- `scene_presuppositions.json` 인용: `아버지 혈압약 시작했다` → `아버지 요즘 약 드시기 시작했어`

## 3. 부산에 있는 지연과 기사 (731 이관 49)

`jiyeon_father_records_busan`. 부산에 있는 동안 `arc_jiyeon_father_records` 대신 쓴다. 전화로 이야기하고 기사는 보내 준다. 본문 두 갈래(기본, `warned_about_jiyeon`)와 두 답의 결과가 있다. 선택지 문구, 플래그, 다음 주 예약은 원래 장면 그대로다.

- 배경은 카페가 아니라 민준의 방, 지연은 통화 초상이어야 한다.
- 말투표의 반말 판은 `jiyeon_plain_speech`에 있다. 첫 선택지의 반말은 지금 표에 있는 것을 쓴다.
- 이 장면의 지금 원고가 이름을 `민준`으로 적고 있어 같게 적었다. `{name}`으로 바꾸려면 두 판을 함께 바꾼다.
- 뒤 장면 `arc_jiyeon_narrow_room_truth`의 “카페에서 함께 읽었던 기사”를 “{name}이 알려 준 그 기사”로 바꿨다. 서울 판과 부산 판에 모두 맞는다(`event_texts22.json`).

## 4. 경마장만 다닌 경우 (834)

| 묶음 | 쓰는 때 |
|---|---|
| `life_paths_race_only` | 정산이 전부 경마일 때 `betStart`, `betEnd`, `betEndA`, `betEnd0`, `betEnd0After` 대신. 나머지 `bet*` 문장은 함께 써도 된다 |
| `gamble_y5_empty_hands_race_only` | 정산이 전부 경마일 때 본문 |
| `gamble_y5_stop_ahead_race_only` | 정산이 전부 경마일 때 본문 |
| `race_number_three_first_tip` | 3번 말 추천을 전에 들은 적이 없을 때 본문 |

맞힌 마권은 돈으로 바꿀 때 내므로 “모아 둔 마권으로 맞힌 횟수를 센다”고 쓰지 않고 수첩 기록으로 썼다. `race_number_three_first_tip`의 중국어에는 지금 게임 글과 같은 “3번 말” 수량 경고가 나온다. 오탐이다.

## 5. 새 만남에 맞는 회상 (845)

| 묶음 | 대신하는 회상 | 쓰는 때 |
|---|---|---|
| `recall_daeun_stayed_silent` | `callback_daeun_kept_distance_echo` | `ep4_bill`에서 말없이 창가로 간 뒤, `ep4_envelope`으로 다시 찾아가기 전 |
| `recall_daeun_snack_shop` | `callback_daeun_supportive_echo` | `ep4_bus`에서 분식집에 간 지 두 달 뒤. 열두 시 반 알람과 “점심에 점심”을 받는다 |
| `recall_jiyeon_friday_seven` | `callback_jiyeon_acknowledged_echo` | `arc_y2_twenty_message`나 `arc_y2_twenty_bus`에서 금요일 약속을 잡은 지 한 달 뒤. 손등의 번호와 나중에 안 이름을 받는다. 두 길 모두 맞다 |

옛 저장의 회상 세 개는 그대로 둔다. 선택은 두 개씩이고 효과는 원래 회상과 같게 두면 된다.

## 6. 옛 자전거 사고 회상 두 장 (838·846)

`callback_jiyeon_took_money_weight`와 `callback_jiyeon_got_angry_aftermath`는 **새로 쓰지 않는 쪽을 권한다.** 새 이야기에는 수리비를 치르는 `arc_y2_twenty_receipt`가 이미 있어서 앞바퀴 견적을 또 보여 주면 같은 장면이 두 번 나온다. 화를 낸 뒤의 사과도 `arc_y2_twenty_signal` 안에서 끝난다. 옛 저장에서 30주까지만 열리게 두고, 새 판의 대체 원고 대기에서는 빼면 된다. 결정은 Codex가 한다.

## 확인

`event_texts22.json`을 main `c16485ac1` 사본에 넣고 정적 검사 76개를 넣기 전과 비교했다. 2번의 인용을 바꾸면 새로 실패하는 것은 등급 기준표(`release_content_inventory`)뿐이다. `scene_variants22.json`은 아직 연결되지 않아 번역 대조만 했다. 게임은 실행하지 않았다.
