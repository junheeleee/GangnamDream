# 5년 차 계약 장면 고치기 (Claude, 2026-12-24)

집 계약서가 온 날부터 네 사람 회의, 접수 창구, 마지막 서명까지 38개 사건을 읽고 33개(252칸)를 5개 국어로 다시 썼다.
이 부분은 “회색 네모”, “돈이 대신 말하게 된다”, “버튼이 식었다”처럼 무슨 뜻인지 알 수 없는 문장이 거의 모든 장면에 있었다. 장면 앞에 붙는 지난 선택 문장도 같이 고쳤다.

## 파일

- `plain-korean/event_texts6.json`: 사건 19개, 148칸. 계약서가 온 날부터 네 사람 회의까지.
- `plain-korean/event_texts7.json`: 사건 14개, 104칸. 지연과 하는 회의, 접수 창구, 등기 전후, 마지막 서명.
- `plain-korean/audit_anchors.json`: 문장이 바뀌어서 같이 고쳐야 하는 검사 문구. `file`, `before`, `after`.

칸 이름은 앞 묶음과 같다. `/chapter5_causal_reads/texts/0/1`, `/chapter5_finale_reads/texts/0/1`이 새로 있다. 끝의 숫자 두 개는 배열 번호다.

| 자리 | 전 | 후 |
|---|---|---|
| `arc_y5_contract_reviewer_delivery_sangchul` | 문서의 조달 전제를 숨길 여지는 사라졌다. | 돈이 모자란다는 걸 상철에게 먼저 말한 셈이었다. |
| `arc_y5_final_offer_reference_delivery` | 나중에는 어느 문장이 먼저였는지조차 돈이 대신 말하게 된다. | 두 사람이 서로 다른 서류를 보고 얘기하면, 나중에 누구 말이 맞는지 가릴 수 없게 된다. |
| `arc_y5_jaehyuk_guarantee_decision_reference` | 전자서명 버튼은 눌리지 않은 채 식었다. | 재혁에게서는 답이 없었다. |
| `arc_final_countdown` | 서로 다른 사정들이 같은 단위가 되자, 목소리는 숫자 사이에서 작아졌다. | 그날 무슨 얘기를 했는지는 어디에도 없었다. |

## 넣을 때 (Codex)

최신 main(8b54634ca) 사본에 `event_texts5.json`, `locale_lines2.json`과 함께 넣었다. 검사 76개를 돌렸다. `audit_anchors.json`대로 검사 문구를 바꾸면 새로 실패하는 것은 분량값 하나(`full_game_volume_audit`)뿐이다. `balance_check`는 통과했고, 번역 규칙 검사(`translation_errors`)는 252칸에서 0건이다. 게임을 띄워 보지는 않았다.

Godot으로 돌리는 검사는 여기서 못 돌렸다. 아래는 옛 문장을 찾고 있어서 같이 바꿔야 한다.

- `tools/Chapter5HumanRejectCheck.gd` 730줄: “대화방은 닫히지 않았다” → “재혁을 차단하지 않고”
- `tools/StoryBackgroundContextCheck.gd`의 `W197_FOLDER_STARTS`: 새 본문은 “{name}은 계약서를 키보드 옆에 놓고”로 시작한다. 종이 소리는 그 문장에 그대로 맞는다.
- `tools/StoryNameplateCheck.gd`의 `_target_quote`: 의사의 첫마디(`arc_y5_burnout_check_reference`)와 민준의 질문(`arc_y5_after_goal_daeun`)이 바뀌었다.

소리와 장면이 맞는지 볼 곳이다. `arc_y5_protection_boundary_daeun` 세 번째 답에서 다은은 줄을 긋지 않고 ‘야간’에 동그라미를 친다. `arc_y5_contract_reviewer_delivery_sangchul` 세 번째 답의 휴대폰 진동은 남겨 두었다.

전에 없던 사실을 더하거나 바꾼 곳이다. 받아들일지 정해 달라.

- `arc_y5_final_push_deadline_investment`: 1천8백만원은 민준이 자료를 정리해 주고 받을 돈이라고 분명히 적었다. 전에는 내는 돈인지 받는 돈인지 알 수 없었다.
- `arc_y5_guarantee_protected_show_daeun` 세 번째 답: 다은이 자기 이름이 있는 계약서도 같이 갖고 있었느냐고 묻고, 민준이 그렇다고 답한다.
- `arc_y5_after_goal_daeun`: 민준이 목요일 저녁 7시 칸에 다은의 이름을 적는다. 냅킨은 접어서 챙긴다.
- `arc_y5_name_on_line_jiyeon` 네 번째 답과 `arc_y5_contract_execution_property_jiyeon_filing`: 지연이 책임지는 돈을 3억원이라고 다시 적었고, 지연은 계약 자리에 오지 않는다.
- `arc_final_countdown_property_not_executed`: 끼워 넣는 네 문장의 끝이 맞지 않아 “발송 시각을 놓였고”로 나오고 있었다. 본문과 끼워 넣는 문장을 함께 바꿨다. 둘 중 하나만 넣으면 안 된다.

고치지 못한 것이 하나 있다. 계약금은 금요일 오후 3시까지라고 하는데, 다음 장면은 그다음 월요일이고 그 기한이 어떻게 됐는지 아무도 말하지 않는다. 문장이 아니라 줄거리 문제라 Codex가 정해 달라.
