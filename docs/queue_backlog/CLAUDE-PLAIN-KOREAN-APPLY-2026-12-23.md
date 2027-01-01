# 쉬운 한국어 1~3차를 게임에 넣는 법 (Claude, 2026-12-23)

[1차](CLAUDE-PLAIN-KOREAN-Y1-2026-12-23.md), [2차](CLAUDE-PLAIN-KOREAN-Y1B-2026-12-23.md), [3차](CLAUDE-PLAIN-KOREAN-PLAYED-2026-12-23.md)의 새 문장과 네 언어 번역이 모두 붙었다. 사건 174개, 칸 580개다. 1·2차 문서의 문장과 다르면 **아래 JSON이 맞다**(검사하면서 몇 곳을 더 고쳤다).

## 파일

| 파일 | 내용 | 넣을 곳 |
|---|---|---|
| `plain-korean/ko.json`, `en.json`, `ja.json`, `zh-CN.json`, `zh-TW.json` | `{사건 번호: {필드 경로: 새 전문}}`. 다섯 파일의 칸이 같다 | `content/events*/` |
| `plain-korean/jiyeon_speech.json` | 지연이 반말·존댓말을 쓰는 판의 같은 장면 36칸 | `locale/jiyeon_speech.json` |
| `plain-korean/recall.json` | Codex가 확인을 부탁한 회상 다섯 문장 | `locale/year_five_choices.json`, `locale/life_review.json` |
| `plain-korean/ledgers.json` | 새 문장에 맞춘 전제 인용 45개, 장면 도착 문구 6개 | `content/meta/scene_presuppositions.json`, `story_rules.json` |

사건 번호, 조건, 수치, 플래그, 문단 수는 바꾸지 않았다. 아버지 별세판처럼 같은 문단을 쓰는 쌍둥이 사건 7개도 함께 바꿨다. 기준은 이 PR의 `content/events`다. 이 PR에는 main에 아직 없는 부모 말투 수정(“아빠가 미안하다” → “애비가 미안하다” 등 77칸)도 들어 있다.

## 미리 넣어 본 결과

따로 만든 복사본에 네 파일을 모두 넣고 정적 검사 76개를 돌렸다. 게임 실행과 화면 확인은 하지 않았다. 새로 실패하는 것은 일곱 개다. 옛 문장이나 해시를 글자 그대로 들고 있거나, 사건마다 영역을 선언해 두는 검사다. 원래 실패하던 것 가운데 이 원고 때문에 값이 바뀌는 분량 검사도 함께 적었다.

| 검사 | 바꿔야 할 것 |
|---|---|
| `zh_translation_audit`, `story_graph_contract_audit` | 데모 원문 해시와 글자 수 |
| `chapter5_human_reject_audit` | `casino_comp_offer`의 고정 문구. 새 문장에도 “받는 사람 이름이 없음, 늘 보던 방, 답장 없음, 예약 아님, 카지노에 가거나 돈을 건 것이 아님”은 남아 있다. 데모 해시도 있다 |
| `investment_loss_hold_result_audit` | `arc_invest_first_loss` 2번 결과의 고정 문구. “안 팔기로 한 게 잘한 일인지 알 수 없었다”, “팔까 말까를 하루에도 몇 번씩 다시 정해야 했다” |
| `night_routine_time_audit` | `arc_night_routine` 2번 결과. “불을 끄고 바로 누웠다”, “일찍 불을 껐다”. 시각은 쓰지 않았다 |
| `exposed_state_consistency_audit` | 여섯 사건의 영역 선언. `arc_four_months_in`, `arc_intro_01_meal`, `arc_y1_new_room_first_month`, `arc_y2_bank_limit_review`, `callback_daeun_committed_gangnam_eve`는 `employment`, `arc_sangchul_human`은 `housing`. 월급·출근 같은 낱말이 들어와서 걸린다 |
| `demo_core_loop_v2_audit` | 옛 저장용 면접 이동의 도착 문구 상수. “마포구. 3층. 엘리베이터 없음.”을 `ledgers.json`의 새 문구로 |
| `full_game_volume_audit` | 분량 기준값(전에도 실패) |

## 넣지 않은 것

- `chapter_card_34~37`: 연차 전환 개편을 기다린다.
- `arc_father_passing_platform`, `arc_father_passing_deal_room`: 옛 선택 결과를 그대로 두는 계약이 있어 건드리지 않았다.
- `arc_y2_chosen_door_none`은 넣어도 되지만, 주소를 보낸 사람이 누구인지 끝까지 나오지 않는 사건이다. 쓸지 말지 판단이 필요하다.

`full_game_localization.translation_errors`로 580칸을 모두 쟀다. 원화 금액, 고유 표기, 이름 칸은 맞췄다. 남은 경고는 126개로, 훑어본 것은 대부분 한자 숫자나 “3号马” 같은 표기를 숫자로 읽지 못한 것이다. 하나씩 다 확인하지는 않았다.

번체는 간체 원고를 대만 표기로 바꾼 뒤 낱말을 고친 것이다. 원어민이 확인한 번역은 아니다.
