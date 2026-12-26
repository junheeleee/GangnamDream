# 분양을 권하지 않은 지연 (Claude, 2026-12-26)

Codex 요청: [ORDER-731-TITLES의 「분양을 권하지 않은 지연」](../queue_archive/ORDER-731-TITLES.md). 실제 분양 제안(`arc_opp_jiyeon_seen`)은 자산 2억 원부터 나온다. 그래서 돈이 없는 판에서는 지연이 권한 적 없는 분양의 이유를 털어놓고, 민준은 받은 적 없는 제안서를 들고 상철을 찾아갔다.

원고는 `plain-korean/event_texts17.json`(사건 18칸, 5개 국어)과 `jiyeon_speech17.json`(말투표 8칸)이다. 일정, 조건, 플래그, 효과는 바꾸지 않는다.

## 어떤 판에서 무엇이 나오나

**`arc_jiyeon_truth_moment`**

| 판 | 지연이 하는 말 | 키 |
|---|---|---|
| 권유받은 적 없음 | 말을 꺼내려다 말았다. “처음에는 오빠도 손님으로 봤어요.” | 기본 본문, `jiyeon_seen_by_gifts` |
| 거절함 | “아빠한테 뭐라고 하지 싶었어요. 근데 솔직히 마음이 놓이기도 했어요.” | `refused_jiyeon_deal`, `jiyeon_seen_by_gifts&refused_jiyeon_deal` |
| 계약함 | “제가 잘 생각했다고 했잖아요. 그날 이 얘기부터 했어야 했는데.” | `took_jiyeon_deal`, `jiyeon_seen_by_gifts&took_jiyeon_deal` |

- 계약한 판의 말은 `arc_opp_jiyeon_bunyang` 첫 선택 결과의 “잘 생각했어요”를 받는다. 결과가 이미 나왔든 아니든 맞는 문장이다.
- 첫 선택 결과에서 “분양 계약을 다시 짚었다”를 뺐다. 계약이 없는 판에서도 나오기 때문이다. 이제 지연이 회사에서 맡은 일을 적어 본다.
- 두 번째 선택지는 “그럼 저를 이용하려고 만난 거잖아요.”로 바꿨다. 이를 회상하는 `callback_confronted_jiyeon_respect`도 맞췄다.

**`arc_sangchul_jiyeon_reveal`**: `arc_opp_jiyeon_seen` 여부로 나눈다. 권유받은 적이 없으면 제안서도, “결정을 앞두고”도 나오지 않는다. 상철은 “그 집, 요즘 분양 받을 사람 찾고 다닐 텐데”라고 한다. 추론하고 제안도 받은 판은 `arc_sangchul_deduction_seen&arc_opp_jiyeon_seen`이고 지금 본문 그대로다(한국어 따옴표만 통일).

## 요청에는 없었지만 같은 문제라 함께 고친 것

- `arc_jiyeon_truth_warned` 4칸. 상철의 경고를 들은 판의 고백도 “권한 이유”를 전제했다. 떠올리는 상철의 말도 실제로 한 적 없는 말(“네 돈을 노리는 거야”)이어서, `arc_sangchul_jiyeon_reveal` 첫 선택 결과에 나오는 말로 바꿨다.
- `arc_opp_jiyeon_bunyang`에 `arc_jiyeon_truth_seen` 갈래 추가. 고백한 뒤 자산이 2억을 넘으면 지연이 처음 꺼내는 얘기처럼 분양을 권하던 문제다. 부산에 간 판(`arc_y3_jiyeon_departure_seen`)은 지금 본문을 먼저 쓴다.

## 넣을 때

- **`description_if_known`의 순서를 원고에 적힌 순서대로 둔다.** 먼저 맞는 키가 이긴다. 겹친 조건(`A&B`)이 앞에 와야 한다. 분양 장면은 기존 부산 갈래 뒤에 붙인다.
- `jiyeon_speech17.json`은 `jiyeon_polite_speech`·`jiyeon_plain_speech`에 같은 이름으로 넣는다. 지연이 부르는 “민준 씨”는 기존 방식대로 이름 그대로 두었다.
- 새 선택자가 생겼으니 다시 보기에서 옛 기록(`jiyeon_seen_by_gifts`, 기본 본문, `arc_sangchul_deduction_seen`)이 어느 글로 열리는지 확인한다. 옛 기록만으로는 제안을 받았는지 알 수 없다.
- 중국어 번역 검사에서 ‘세 가지/三个’가 걸리면 지금 본문에서도 똑같이 뜨는 오탐이다.
- 시드 2026129400(제안 없음)과 거절·계약 판에서 88주와 127주를 확인한다.

사본에 넣고 정적 검사 76개를 돌렸다. 실패 8개는 main에서도 실패한다. 게임은 실행하지 않았다.
