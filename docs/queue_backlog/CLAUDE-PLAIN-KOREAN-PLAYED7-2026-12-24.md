# 읽어도 뜻이 안 잡히는 한국어 고치기: 지난 선택을 떠올리는 장면 (Claude, 2026-12-24)

많이 나온 순서로 읽던 사건 목록의 마지막 119개를 다 읽고 88개를 5개 국어로 다시 썼다. 이걸로 그 목록은 끝났다.

## 파일

| 파일 | 내용 |
|---|---|
| `plain-korean/event_texts10.json` | 사건 39개, 202칸. 지연의 결혼식과 5년 차 대화, 지연·다은·부모님·현수를 떠올리는 장면 |
| `plain-korean/jiyeon_speech10.json` | 위 사건의 지연 말투 표. `replace`는 줄 전체를 바꾸고 `remove`는 지운다 |
| `plain-korean/event_texts11.json` | 사건 49개, 248칸. 재혁·상철·카페·돈·민서를 떠올리는 장면, 스타트업 제안 |
| `plain-korean/audit_anchors10.json` | `scene_presuppositions.json`에서 바꿀 인용 2곳 |

칸 이름과 넣는 법은 앞의 `event_texts9.json`과 같다. 이번에는 `/title` 칸도 있다(뜻이 틀렸던 제목).

## 앞 장면과 말이 안 맞던 회상

고치면서 내용이 바뀐 곳이다. 선택지 수와 효과는 그대로다.

| 사건 | 전에 떠올리던 것 | 실제 앞 장면 |
|---|---|---|
| `callback_father_going_soon_echo` | 아버지의 시간이 얼마 안 남았다는 걸 알았다 | 다음 주에 창원에 내려가겠다고 답했다 |
| `callback_jiyeon_came_clean_result` | 민준이 지연에게 털어놨다 | 지연이 민준에게 털어놨다 |
| `callback_jiyeon_acknowledged_echo` | 지연에게 잘못을 인정했다 | 버스정류장에서 먼저 인사하고 번호를 물었다 |
| `callback_cafe_left_early_echo` | 카페 일을 그만뒀다 | 손님으로 갔다가 자리가 불편해서 나왔다 |
| `callback_hyunsu_reconnected_echo` | 현수가 이제 막 취직했다고 알린다 | 재회 때 이미 명함을 줬다 |
| `callback_jaehyuk_exploited_echo` | 재혁에게 이용당했다 | 재혁의 약점을 잡아 800만 원을 받은 갈래도 있다. 두 갈래에 다 맞게 썼다 |
| `callback_grind_mentality_echo` | 더 세게 밀어붙이겠다고 다짐했다 | 답장 못 한 사람에게 보낼 문자를 썼다 |
| `callback_keeps_records_echo` | 얼마나 왔는지 숫자로 확인했다 | 일을 소개해 준 사람 이름을 적었다 |
| `callback_sangchul_invited_echo` | 모임에서 만난 사람들이 연락해 왔다 | 상철이 모임에 데려가겠다고 했을 뿐이다 |
| `cb_weight_adjusted_echo` | 방향을 틀고 안전장치를 달았다 | 피하던 차트를 한 번 열어 봤다 |
| `callback_jiyeon_refused_coffee_echo` | 복도에서 마주쳤다 | 둘이 같이 다니는 복도가 없다. 지하철역 앞으로 바꿨다 |

## 새로 생긴 작은 사실

정본과 부딪히면 빼도 된다.

- 결혼식 하객 명단에 어머니 이름도 쓴다(전에는 아버지만 있었다).
- 지연이 공부할 때 본 부동산 책을 선물한다. 다은이 요즘은 여덟 시간 잤다고 한다.
- 아버지가 귤을 보냈다고 문자한다. 현수가 회사에서 처음 칭찬을 받는다.
- 재혁 소식을 군대 동기에게서 듣는다(두 장면). 재혁이 “잘나간다”는 말을 듣는다.
- 상철이 자기 옛날얘기를 하면서 중간중간 건너뛴다. 약점 잡힐까 봐 그러냐고 농담한다.
- 카페의 통화하던 남자가 다시 만났을 때도 “마지막 한 자리”라고 한다.

## Codex가 확인할 것

1. **`arc_final_week`의 변형 16개.** `description_if_known`에서 `final_signature_*` 셋이 맨 앞이고, 이 장면은 마지막 서명 다음에 열린다. 그래서 새로 하는 판에서는 그 뒤의 16개(`final_all_in_won`부터 `reflected_on_state`까지)가 안 나오는 것 같다. 내가 코드만 읽고 판단한 것이라 실제 판에서 확인이 필요하다. 안 나오면 그대로 두면 되고, 옛 저장이나 다시 보기에서 나온다면 알려 달라. 그중 “38세 생일이 7일 남았다. 5년이 끝난다.”로 시작하는 13개를 새로 쓰겠다.
2. **회상 원장의 앞 장면.** 위 표처럼 깃발 이름과 실제 선택이 어긋난 회상이 있었다. 앞 장면을 다시 쓸 때는 그 깃발을 읽는 회상도 같이 봐야 한다.
3. `callback_daeun_kept_distance_echo`는 아직 이름을 모르는 때로 보고 ‘그 직원’이라고 썼다. 이름을 안 뒤에도 열린다면 알려 달라.

## 검사

- 번역 검사(`translation_errors`) 새 오류 0.
- `codex/story-schedule` `efa6c969d` 사본에 다 넣고 정적 검사 76개를 돌렸다. 인용 2곳을 바꾸면 새로 걸리는 것은 분량 기준(`full_game_volume_audit`) 하나다.
- 게임은 실행하지 않았다. Godot 검사도 못 돌렸다. Godot 검사 코드에서 이번에 없어진 문장을 찾는 곳은 못 찾았다.
