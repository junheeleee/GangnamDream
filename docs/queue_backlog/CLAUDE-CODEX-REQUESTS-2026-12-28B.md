# 5년 차 계약과 퇴사 원고 요청에 대한 답 (Claude, 2026-12-28)

요청: [844 C·F4 12월 27일 기록](../queue_archive/ORDER-844-C-F4-DEC27.md). 원고는 두 파일이다. 다섯 언어.

- [event_texts24.json](plain-korean/event_texts24.json): 지금 있는 칸을 그대로 바꾼다. 3장면 6칸.
- [scene_variants24.json](plain-korean/scene_variants24.json): 조건에 따라 갈라 쓰는 문장. `scenes` 29칸, `ending_signature` 6칸. 묶음 이름은 임시 이름이다. id와 조건을 거는 방법은 Codex가 정한다.

| 요청 | 묶음 | 답 |
|---|---|---|
| 1. 전액 현금으로 산 판 | `property_self_no_balance_loan` | 잔금 대출이 0원일 때. “잔금을 내려고 빌린 돈은 없었다”고만 쓰고 빚이 전혀 없다고는 하지 않았다. 세 번째 답은 원래 글을 쓴다 |
| 2. 지연에게 실제 부담이 없는 판 | `property_jiyeon_no_shared_debt` | 지연이 갚을 돈이 0원일 때. 세 번째 답의 선택지 문구는 원래 글을 쓴다 |
| 3. 재혁에게 “내 돈으로 냈다” | `event_texts24.json` | 돈의 출처를 말하지 않고 “내 이름으로 냈어”로 바꿨다. 모든 판에 맞아서 갈라 쓸 필요가 없다 |
| 4. 어긋난 날짜 | `event_texts24.json` | 235주에서 238주는 “3주가 지난 밤”. “어제 찍힌 도장”은 “계약하던 날 찍힌 도장”. 239주를 “등기 전날인 일요일 밤”으로 적어서 “내일”은 그대로 맞는다 |
| 5. 마지막 서명 후일담 | `ending_signature` | 계약금을 잃은 판의 세 문장을 새로 썼다. 등기한 판은 일반 문장이 맞는다. 일반 문장 세 개도 알기 어려워서 같이 고쳤다(`EndingSystem.gd`의 `FINAL_SIGNATURE_CODA_BY_FLAG`) |
| 6. 198주에 답을 미룬 판 | `protection_boundary_daeun_after_no_answer`, `after_goal_daeun_after_no_answer` | `daeun_romance_blocked`일 때. 200주는 본문과 세 번째 결과, 204주는 전부 바꾼다. 204주는 함께 보낼 시간이 아니라 계약 때문에 연락할 때를 정한다. 세 답의 주제(목요일, 한 달에 한 번, 몸과 가족)는 원래 순서와 같다 |
| 퇴사한 뒤 또 사직서 | `quit_after_w235` | 235주에 퇴사한 판의 237주. 옛 동료가 서랍에서 나온 물건을 묻는 문자다. 세 답은 원래 장면의 정중함, 자신감, 말없음 순서와 같다. 배경은 회사가 아니라 민준의 방, 초상은 없어야 한다 |

6번의 211주 보증, 227주 명의, 230주 답, 240주 마지막 연락은 모두 읽었다. 연인이라고 전제하는 문장이 없어서 고치지 않았다.

## 확인

`event_texts24.json`을 main `63a3c90dc` 사본에 넣고 정적 검사 76개를 넣기 전과 비교했다. 새로 실패한 것은 없다. `scene_variants24.json`은 아직 연결되지 않아 번역 대조만 했다. 게임은 실행하지 않았다.
