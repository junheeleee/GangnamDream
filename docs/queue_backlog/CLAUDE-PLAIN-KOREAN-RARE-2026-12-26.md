# 드물게 나오는 장면의 알기 어려운 문장 (Claude, 2026-12-26)

원고: [event_texts19.json](plain-korean/event_texts19.json). 8장면 29칸, 다섯 언어.

## 어떻게 골랐나

앞선 묶음에서 한 번도 손대지 않은 장면 가운데 게임에 연결된 것은 437개다. 플레이 기록 354판에 한 번이라도 나온 203개는 문제로 볼 문장이 거의 없었다. 기록에 한 번도 안 나온 장면에 옛 말투가 모여 있어 그중 심한 것부터 고쳤다. 계절·데이트 장면은 비유가 있어도 뜻이 바로 읽혀 그대로 뒀다.

| 장면 | 언제 나오나 |
|---|---|
| `arc_y3_father_deferred_call` | 3년 차, 미뤄 온 아버지 전화 |
| `arc_y5_general_pre_ending_summit_exact` | 5년 차 끝, 자산 25억원 이상 |
| `arc_opp_sangchul_win`, `arc_opp_sangchul_lose` | 상철의 재개발 권유에 돈을 넣은 뒤 |
| `arc_y4_father_outcome_unknown` | 4년 차, 아버지 소식을 아직 모를 때 |
| `arc_final_countdown_general_near_goal_passed` | 마지막 밤, 아버지가 돌아가신 판 |
| `arc_y2_open_door_cost` | 2년 차, 재개발 현장 정산서 |
| `arc_daeun_final_choice_decision` | 다은 몰래 서명하기 직전 |

## 넣을 때

- [event_texts18](CLAUDE-PLAIN-KOREAN-MISSED-2026-12-26.md)과 같이 넣어도 된다. 겹치는 장면은 없다.
- `arc_y5_general_pre_ending_summit_exact` 본문의 `[[c5read:0]]`은 다섯 언어 모두 그대로 있어야 한다.
- 같은 장면의 옛 id `arc_pre_ending_summit`은 고치지 않았다. `peak_scene_chain_audit`이 옛 문장의 낱말을 강제하고, 354판에서 한 번도 나오지 않았다.
- `content/meta/scene_presuppositions.json`의 `arc_y3_father_deferred_call` 인용 두 개를 바꾼다.
  - `주말 내내 병실 방문을 미뤘어요` → `병원에 간다고 해 놓고 안 갔어요`
  - `이번 주에 끝낸 대조표` → `표를 한 번 더 펼쳤다`
- `full_game_volume_audit`과 `release_content_inventory`는 글이 바뀌어 기준표를 다시 계산해야 한다.

## 확인

main `7f3754d4e` 사본에 18번과 19번을 함께 넣고 정적 검사 76개를 넣기 전과 비교했다. 새로 실패한 것은 위 기준표 두 개와 인용 검사뿐이고, 인용 네 개(18번 두 개, 19번 두 개)를 바꾸면 인용 검사도 통과한다. 게임은 실행하지 않았다.
