# 장면 끝에 붙는 ‘지난 선택’ 고치기 (Claude, 2026-12-23)

장면 본문 끝에 `[지난 선택]`으로 붙는 회상 184칸을 모두 읽었다. 앞에서 무엇을 골랐는지는 안 적고 느낌만 한마디 남긴 문장이 많았다.
몇 달, 몇 년 뒤에 뜨는 글이라 플레이어가 그때 일을 기억한다고 볼 수 없다. 누가 언제 무엇을 했는지부터 쓰도록 128칸을 고쳤다. 겹치는 문장을 빼면 약 100개다.

## 파일

`plain-korean/event_recalls.json`. 5개 국어, `{사건: {칸: {언어: 새 문장}}}`. 칸 이름은 첫 묶음과 같은 `/description_memory_if_known/<조건>` 꼴이다. `gambling_rock_bottom` 두 사건만 `/description_if_known/...`이고 마지막 문단만 바뀌었다.
제품에 안 나오는 사건(`arc_y1_hyunsu_result_fail_after_move`, `arc_y4_body_witness_jiyeon`, `arc_y4_three_promises_jiyeon_and_deal`)은 뺐다.

| 자리 | 전 | 후 |
|---|---|---|
| `arc_y4_three_promises` | 방향을 틀어 손실을 줄이기로 했던 날처럼, 이번에도 포기할 창구를 먼저 적어야 했다. 안전은 셋 다 된다고 쓰는 말이 아니었다. | 3년 차에 횡단보도 앞에서 민준은 계획에서 무리한 부분을 지웠다. 오늘도 세 약속을 다 지키려고 하면 무리였다. |
| `arc_y4_bill_night` | 앞서 민준은 명의 서류에서 남의 이름을 지우고 자기 명의의 축소안만 남겼다. 오늘 밤 청구서 곁으로 떨리는 손을 내렸다. | 얼마 전 민준은 계약서에서 다른 사람 이름을 지우고, 혼자 책임질 수 있는 금액으로 낮췄다. |
| `arc_final_week` | 마지막 일주일에 들어서자, 시간은 돈으로 되살 수 없다는 말이 처음으로 숫자처럼 정확해졌다. | 첫해 주거 상담에서 민준은 길에서 쓰는 시간을 줄이고 싶다고 했다. 이제 남은 시간은 일주일이었다. |
| `arc_father_06_confession` | 계단을 내려가며 지우려 했던 장면이, 아버지 입에서 나온 이름과 함께 끝내 돌아왔다. | 아버지가 무릎을 꿇던 날, 민준은 못 본 척하고 집을 나와 버렸다. 그게 누구 때문이었는지는 오늘 처음 들었다. |
| `arc_year1_close` | 몸부터 눕히는 선택은 뒤로 밀렸다. 한 해의 마지막 장에는 해결한 일뿐 아니라 버틴 밤도 남았다. | 그날은 일찍 자지 못했다. 피곤했지만 쉬는 건 뒤로 미뤘다. |

## 넣을 때 (Codex)

- 최신 main을 합친 사본에 넣고 정적 검사 76개를 넣기 전과 비교했다. 새로 실패하는 것은 `chapter5_human_reject_audit`, `story_graph_contract_audit`, `full_game_volume_audit`, `zh_translation_audit` 넷이고, 이유는 모두 글이 바뀌면 다시 기록하는 지문값과 분량값이다. 문장 자체를 지적한 것은 고쳐서 없앴다.
- 사본에서 게임을 띄워 보지는 않았다.
- `arc_sangchul_confrontation` 회상에 ‘민준’이 글자로 박혀 있던 것을 `{name}`으로 바꿨다. 본문에는 아직 ‘민준’으로 남아 있다.

## 읽고 그대로 둔 것

- 회상 나머지 56칸은 잘 읽힌다.
- 사건 파일 밖에 있는 짧은 글도 다 읽었다. 선택 뒤에 나오는 글(`late_choices`), 일요일(`sunday`), 다시 찾아온 이야기(`return_visit`), 4년 차와 5년 차, 서울 나들이, 월별 연락, 카지노, 근무 글이다. 이쪽은 말투가 자연스러워서 걸린 줄만 고쳤다.

## `locale_lines.json`에 더한 26줄

- `return_visit.jiyeonStart`: “음성 메시지이 왔다”를 “음성 메시지가 왔다”로 고쳤다. 맞춤법 오류다.
- 중국어에서 상철이 `尚哲`, 재혁이 `载赫`으로 적힌 곳을 모두 다른 곳과 같은 `相哲`, `宰赫`으로 맞췄다. `casino_visit`, `later_outings`, `trading_bank`, `year_one_continuity`, `year_four_choices`에 있었다.
- `year_four_choices`의 신청 선택지는 “자기 명의 반대안 접수” 같은 서류 말투를 “내 이름으로만 신청한다”로 바꿨다. 자리표시 `{principal}`, `{cap}`, `{solo}`는 그대로다.
- 나머지는 `year_two_choices`, `later_outings`, `minjun_thoughts`, `first_shifts`, `year_one_readings`에서 무슨 말인지 바로 안 들어오던 줄이다.

## 아직 안 읽은 것

첫 묶음의 사건 174개 밖에 있는 사건 본문. 12번 완주에서 안 나온 다른 갈래와 가끔 뜨는 사건들이다.
