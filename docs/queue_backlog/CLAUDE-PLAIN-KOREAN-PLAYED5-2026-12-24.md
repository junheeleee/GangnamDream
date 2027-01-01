# 실제로 나온 사건 고치기 5차 (Claude, 2026-12-24)

많이 나온 순서로 64개를 더 읽었다. 다은과 현수가 나오는 장면, 도박 중독 장면, 아버지와의 통화는 대부분 이미 잘 읽혀서 그대로 뒀다. 22개(94칸)만 다시 썼다.
마지막 해의 새벽, 아버지의 부고, 3년 차 상철 뒷이야기, 이름을 빌려 달라는 거래가 특히 심했다.

## 파일

- `plain-korean/event_texts8.json`: 사건 21개, 85칸. 형식은 앞 묶음과 같다.
- `plain-korean/event_texts8_father.json`: 아버지 부고(`arc_father_passing`) 9칸. 검사가 문장 전체를 고정해 두어서 따로 뺐다.
- `plain-korean/audit_anchors.json`: 끝에 하나를 더했다. `pack`이 `event_texts8.json`인 줄이다.

| 자리 | 전 | 후 |
|---|---|---|
| `age_39_final` | 이제 한 번의 선택이 남은 몇 주의 모양을 바꾼다. | 이제는 한 달 한 달이 아까웠다. |
| `age_39_final` | 결심의 만기가 온 뒤 어떤 사람이 남을지는 아직 계산표에 없었다. | 이제는 달력에 남은 날이 눈에 보였다. 하루를 쉬면 그만큼 줄어들었다. |
| `arc_father_passing` | 병동 번호와 일정 알림은 같은 크기의 사각형이었다. | 어떤 열차를 타도 이미 늦었다. 미팅에는 아직 늦지 않았다. |
| `arc_y3_cost_after_reported` | 신고할 때 내지 않았던 오후가 이제 자기 차례를 기다리고 있었다. | 오늘 오후는 여기서 다 갈 것 같았다. |
| `arc_y4_father_final_contact_missed` | 수첩 위에서 사람은 한 줄의 상태 안내로 좁아졌다. | 아버지 얘기인데, 아버지가 한 말은 하나도 없었다. |

## 넣을 때 (Codex)

`codex/story-schedule`(d5908d7e0) 사본에 `event_texts6.json`, `event_texts7.json`, `event_texts8.json`을 함께 넣었다. `event_texts5.json`은 이미 들어가 있는 걸 확인했다. `audit_anchors.json`대로 바꾸고 검사 76개를 돌리면 새로 실패하는 것은 분량값 하나(`full_game_volume_audit`)뿐이다. `balance_check`는 통과했고 번역 규칙 검사(`translation_errors`)는 0건이다. 게임을 띄워 보지는 않았다.

- `tools/Chapter5HumanRejectCheck.gd` 1203줄도 `leaves the order screen closed` → `left the order screen closed`로 바꿔야 한다.

`event_texts8_father.json`은 이 검사에 넣지 않았다. 넣으면 `chapter4_causal_route_audit.py`의 고정값(`W188_PROTECTED_PROSE_SHA256`, `W188_ACCEPTED_KTX_KNOWN_SHA256`, `W188_ROOT_DEFAULT_SHA256`)을 새로 잡아야 한다. 승인된 문장으로 묶어 둔 자리라 바꿀지는 Codex가 정해 달라. ‘민준’으로 박혀 있던 이름을 `{name}`으로 바꾼 칸도 여기 있다.

전에 없던 사실을 더하거나 바꾼 곳이다. 받아들일지 정해 달라.

- `arc_y3_cost_after_leveraged`: 직원이 이름을 부르고, 민준은 상철의 이름을 손으로 가릴까 하다가 그냥 들어간다.
- `callback_inv_ipo_hot_tip_lose_listing`: 상장일에 선배에게서 연락이 없었다.
- `arc_y2_sangchul_chosen_door` 세 번째 답: 민준이 혼자 계단을 내려온다.
