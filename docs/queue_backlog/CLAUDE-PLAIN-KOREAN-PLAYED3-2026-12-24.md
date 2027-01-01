# 실제로 나온 사건 고치기 3차 (Claude, 2026-12-24)

플레이 기록에서 많이 나온 순서로 43개를 더 읽었다. 편의점, 부산 전화, 아버지와의 통화처럼 이미 잘 읽히는 장면은 그대로 뒀다.
재혁이 잠적한 뒤 이야기, 정선 가는 길, 4년 차에 약속 세 개가 겹친 토요일과 몸이 아팠던 새벽이 특히 심했다. Codex가 정한 재혁 장면 3개와 5년 차 대출 서류 문장도 이번에 고쳤다.

## 파일

- `plain-korean/event_texts5.json`: 사건 22개, 102칸. 형식은 앞 묶음과 같다. 칸 이름 하나가 새로 있다. `/description_orthodox`(`arc_jaehyuk_03_pitch`).
- `plain-korean/locale_lines2.json`: `year_five_choices` 17줄. 형식은 `locale_lines.json`과 같다.

| 자리 | 전 | 후 |
|---|---|---|
| `arc_jaehyuk_04a_ghost` | 누군가를 믿은 사람이 자기 이름을 내주는 네모난 칸은 닮아 있었다. | 아버지도 아는 사람을 믿고 이런 칸에 이름을 썼다. |
| `arc_jaehyuk_ghost_read` | 그는 가까움을 증거처럼 내밀었고, 사람들은 자기 기억을 담보로 돈을 보냈다. | 다들 재혁과 아는 사이였다. 그래서 믿고 돈을 보냈다. |
| `arc_sangchul_casino_cost` | 카지노에 들어가는 데 필요한 것은 입장권이 아니라 멈출 숫자일지도 몰랐다. | 그 돈을 다 잃으면 정말 그만둘 수 있을까. |
| `arc_y4_three_promises_deal_only` | 누구도 대신 갈 수 없는 세 창구였다. | 셋 다 누가 대신 해 줄 수 없었다. |
| `year_five_choices.applied_cap` | 접수 번호는 지연이 그은 선 아래 한 건에만 찍혔다. | 3억 원으로 낮춰 쓴 신청서에만 접수 번호가 찍혔다. |

## 재혁

- `arc_jaehyuk_02_bond`: 본문, 선택지, 결과 전부. 「같은 내무반」 뒤에 이어지는 말투로 맞췄다.
- `arc_jaehyuk_02b_favor`: 선택지와 결과만. 본문은 `barracks_reunion.favor`를 쓰므로 손대지 않았다.
- `arc_jaehyuk_03_pitch`: 본문, `description_orthodox`, 선택지, 결과. “원금의 세 배”와 “이번 주까지”는 그대로 뒀다.
- 사진을 찍은 곳을 ‘포장마차 앞’이라고 적은 줄은 장소를 뺐다. 역 앞에서 찍은 새 이야기와도 맞는다.

## 넣을 때 (Codex)

최신 main(120ddc96c) 사본에 `event_texts4.json`과 함께 넣고 검사 76개를 돌렸다. 앞 문서의 인용문 하나와 아래 하나를 같이 바꾸면 새로 실패하는 것은 분량값 하나(`full_game_volume_audit`)뿐이다. 번역 규칙 검사(`translation_errors`)는 사건 102칸에서 0건이다. 게임을 띄워 보지는 않았다.

- `content/meta/scene_presuppositions.json`의 `arc_jaehyuk_ghost_decision` 인용문: “돈을 잃었다는 사실은 이미 확정됐다” → “돈을 잃은 건 이제 분명했다”

`arc_y4_three_promises`, `arc_y4_body_witness`와 다른 갈래 둘은 시각을 “세 시 십팔 분” 대신 “3시 18분”으로 적었다. 5개 국어 모두 같다.

전에 없던 사실을 더하거나 바꾼 곳이다. 받아들일지 정해 달라.

- `arc_jaehyuk_ghost_decision` 두 번째 답: 피해자들 “중심에 섰다”를 “자료를 정리하는 일을 맡았다”로 바꿨다.
- `arc_sangchul_casino_cost`: 민준이 잃어도 되는 금액을 정하고, 그만큼 잃으면 일어나기로 한다. 전에는 금액을 정했는지 알 수 없었다.
- `arc_jiyeon_03_offer`: 민준은 바빠서 그날 일을 잊고 있었다. 지연이 민준을 더 궁금해했다는 설명은 뺐다. 민준이 알 수 없는 마음이다.
- `arc_y4_body_witness` 세 번째 답: 다은이 아직 복도에 있는지 민준은 모른다.
- `year_five_choices.old_counter`, `old_annex`: 4년 차(177주) 서류를 “작년”이라고 적었다.

## 남은 것

- 아직 안 읽은 사건 243개. 이어서 많이 나온 순서로 읽는다.
- 5년 차 회의실과 창구 장면의 본문(`arc_y5_three_in_room_*`, `arc_y5_room_consent_receipt_*`, `arc_y5_name_on_line_*`)은 갈래가 여럿이라 한꺼번에 읽고 고친다. 다음 묶음에 넣는다.
