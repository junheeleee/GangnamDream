# 회상 카드 점검 (Claude, 2026-12-26)

원고: [event_texts21.json](plain-korean/event_texts21.json). 8장면 15칸, 다섯 언어.

Codex가 [교정 20 기록](../queue_archive/ORDER-731-TITLES.md)에서 새 본편에 직접 연결된 카드를 알려 줬다. 그 표의 49종, `rhythm_recall_ledger.json`의 141종, 앞 사건이 참조하는 5종을 합쳐 겹치는 것을 뺀 159종의 한국어를 모두 읽었다. 116종은 앞선 묶음에서 고친 적이 있고, 나머지도 대부분 뜻이 바로 읽혔다. 아래만 고친다.

| 장면 | 고친 이유 |
|---|---|
| `callback_sent_money_instead_echo` | 돈을 보낸 지 두 달 반 만에 “잘 받았다”는 답이 왔다 |
| `callback_accepted_job_grind_echo` | 화면에 나온 적 없는 “다다음 금요일 저녁 일곱 시”를 {name}이 먼저 말했다. 직원이 먼저 말하게 했다 |
| `callback_pride_motive_check` | “절반은 자존심, 절반은 진짜 원하는 것” 같은 메모 문장 |
| `callback_rejected_rescue_job_echo` | “자존심 혹은 고집이 가끔 떠오른다” |
| `callback_declined_sangchul_deal_echo` | “잃지 않은 것과 놓친 것을 따로 적었다” |
| `callback_jaehyuk_exploited_echo` | “이용당해 본 손가락이 먼저 거절 버튼을 눌렀다” |
| `callback_escaped_dirty_money_echo` | “그 숫자 앞에 잔액 대신 그날 날짜를 적었다” |
| `callback_hyunsu_comforted_echo` | 선택지 “그게 별 거였나 생각하니 따뜻해진다” |

`callback_hyunsu_departure_meal_echo`는 현수가 합격한 옛 저장에서만 이어지므로 그대로 뒀다.

## 확인

main `99de47429` 사본에 넣고 정적 검사 76개를 넣기 전과 비교했다. 새로 실패한 것은 없다. 기준표와 인용문도 바꿀 것이 없다. 선택 효과, 플래그, 약속 날짜는 그대로다. 게임은 실행하지 않았다.
