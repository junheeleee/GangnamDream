# Codex 새 문장 검수 (2026-12-16)

> [역사] Claude 검수 기록. 말투 정본은 [ROMANCE_SYSTEM](../ROMANCE_SYSTEM.md) 호칭 표와 [I18N_GLOSSARY_JA](../I18N_GLOSSARY_JA.md)가 소유한다.

## 범위

12-11~12-16 Codex가 `locale/*.json`(ui 제외 42개, 한국어 4,688문장)에 새로 쓴 글을 읽었다.
장면성 파일(chapter_story, year_one_continuity, minjun_thoughts, year_one_readings, later_outings,
month_visits, life_review, life_paths, career_afterword, career_years, seoul_walks, seoul_date,
seoul_trails, seoul_locals, casino_visit, evening, first_shifts, living_plan, year_two~five_choices)은 전부 읽고,
UI·규칙 문구는 표본과 패턴 검사로 봤다.

## 판정

- 문장 자체는 구체적이고 감각이 살아 있다. 해설로 끝나는 AI 말투는 이전 본편보다 훨씬 적다.
  ‘남았다’ 72건은 대부분 실제 사물이 남은 장면이라 그대로 둔다.
- **시점은 유지한다.** 월말 일지(chapter_story)·근무 메모(career_*)·수첩·속마음은 민준이 직접 적는 표면이라
  1인칭이 맞다. 장면 산문은 3인칭 과거형([DECISIONS 2026-12-16](../DECISIONS.md)).

## 고친 것 (5언어)

| 종류 | 위치 | 내용 |
|---|---|---|
| 호칭·말투 | month_visits 지연 26줄 | 연인 확인(`jiyeon_lovers_acknowledged`) 뒤 장면인데 “오빠”+존댓말이 섞였다. 반말로 통일(한국어·일본어). 도착·첫 계약 인사는 연인 전이라 존댓말 유지 |
| 호칭·말투 | casino_visit 지연 경마 답장 4줄 | `Visits.partner()`=연애 중에만 뜬다. 반말·“오빠”로 |
| 호칭·말투 | chapter_story 54·56월 지연 | 결혼 공백 뒤 함께인 판에서만 뜬다. 반말로 |
| 호칭·말투 | evening 사진 대사 4줄 | 다은 두 줄이 반말(“네가”), 지연 두 줄이 존댓말로 뒤바뀌어 있었다. 다은 존댓말·“민준씨”, 지연 반말로 |
| 호칭·말투 | seoul_date 민준→지연 2줄 | 민준은 지연에게 존댓말 기조다. “네가 눌러”→“지연 씨가 눌러요” |
| 뜻 불명 | chapter_story 9a·21shopb·34b·56jiyeon | “내 계산에서만”, “당신 거 말고”, “이틀을 붙잡고 열흘” 등을 읽히게 고쳤다 |
| 해설 문장 | chapter_story 36bb·56daeun, year_one_continuity 6곳, career_afterword 3곳 | “다른 손동작이었다”, “우리 얘기 같았다”, “보이기 시작했다” 같은 마무리 교훈을 지우거나 행동으로 바꿨다 |
| 영어 | chapter_story 36tail·48ab | “changed the subject”(화제를 바꿨다로 읽힘)를 주어 바꾸기로, 반복된 “scared”를 정리했다. 일지·연차 메모·후속 외출 영어는 자연스러워 그대로 |
| 일본어 1인칭 | career_afterword·years·timing·life | 민준 서술이 파일마다 僕/私로 갈렸다. 따옴표 밖 서술을 僕로 통일(일지·데이트 파일과 같게) |

## 남긴 것

- 다은의 “민준씨/민준 씨” 띄어쓰기는 본편도 섞여 있다(75/12). 정본 표기를 정할 때 함께 고친다.
- minjun_thoughts 일본어 속마음의 俺(14곳)은 속말로는 자연스러워 두었다. 같은 줄 반복만 다음 번역 손질 때 줄인다.
- 새 locale 장면은 아직 [장면 전제 원장](../../content/meta/scene_presuppositions.json) 밖이다. ORDER-846 사실 장부 F3가 locale 표면을 읽게 되면 편입한다.

## 5언어 번역 전수 검수 (같은 날, PR #114)

자동 대조(한국어 문장 1만 8천 개 × 4언어) 뒤 범위별로 읽고 고쳤다.

- 엔딩: 영어 시제 혼용 11곳, 박상진 표기, 일본어 아버지 대사. 중국어 엔딩 누락은 오판이었다(인덱스 대조 버그, id 대조로 전부 완비 확인).
- Codex 화면 글: 근무 메모 89키와 월말 일지 일부의 축약 번역을 원문대로 복원.
- 대만 번체 인용부호 「」 통일(239), 지연 말투 전환의 중국어 반영.
- 영어 2인칭 서술 → 3인칭: 1차 535개 사건, 2차 115개 사건. 편지·광고·대사·일반 격언은 유지.
- 교훈형 마무리 삭제: 콜백 68곳, 일반 사건 35곳(5언어 동시).
- 선택지 끝 '(얻는 것 / 잃는 것)' 라벨 185개 × 5언어 제거.
- UI: 업적 설명의 내부 ID(ordinary_life) 노출, 영어 프로즈의 KRW 표기.

남긴 것(데모 고정 계약 때문에 Codex 판단): 아르바이트 미니게임 `triangle gimbap`→kimbap,
오프닝 시네마틱의 `KRW 3 billion` 등 3줄, arc_temptation_01 여운 2줄의 일본어·중국어
(준비된 번역은 인계 문서). 영어 문장 첫머리 숫자 114곳은 영수증형 단문이라 유지.
