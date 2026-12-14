# CODEX_QUEUE.md — Codex 작업 대기열·실행 스펙

[x] [음악](AUDIO_QA.md)

[x] [첫해 경마](queue_active/ORDER-839.md)

---

## 2026-11-01 사용자 우선 지시 — 연속 대표 플레이

구 월별 절차보다 우선한 [지시 원문](queue_archive/CODEX_QUEUE_2026-09.md#2026-11-01-사용자-우선-지시--연속-대표-플레이)과 [M60 완주 증거](queue_active/ORDER-731.md).

[~] 착수 — 서울 동행. 예식 뒤 둘의 그림과 입구 안내 포함. 만지는 파일: scenes/ui/SeoulGuide.gd, assets/cg/life/sketch_pair.png, assets/cg/life/sketch_pair.png.import, systems/SeoulDate.gd, systems/EveningKeepsakes.gd, systems/EveningFashion.gd, scenes/ui/SeoulFair.gd, scenes/ui/SeoulDateView.gd, scenes/ui/DateBoard.gd, scenes/MainGame.gd, locale/seoul_date.json, locale/seoul_fashion.json, tools/SeoulDateCheck.gd, tools/SeoulDateCheck.tscn, tools/LifeReviewCheck.gd, autoloads/ImageRegistry.gd, assets/cg/life/sketch_d.png, assets/cg/life/sketch_j.png, assets/cg/life/sketch_d.png.import, assets/cg/life/sketch_j.png.import, tools/art_resolution_baseline.json, CLAUDE.md, docs/CODEX_QUEUE.md, docs/WORK_LOG.md, docs/INPUT_MATRIX.md, docs/ROMANCE_SYSTEM.md, docs/DECISIONS.md, docs/queue_active/ORDER-844.md

[~] 착수 — 민준의 눈가·입가·턱 국소 보정. 만지는 파일: assets/characters/main_character_*.png (활성 23종), assets/cg/years/*.png, assets/cg/life/*.png, assets/cg/ending_*.png, assets/cg/demo/*.png, assets/cg/romance/*.png, assets/cg/story/father_belongings_cafe_w190_v1.png, assets/CAST_TIME_VISUAL_BIBLE.md, assets/CHARACTER_VISUAL_BIBLE.md, docs/ART_AI_AUDIT.md, docs/CODEX_QUEUE.md, docs/WORK_LOG.md, docs/DECISIONS.md, docs/queue_active/ORDER-844.md, CLAUDE.md

[~] 착수 — 사용자 추가 요청으로 민준 머리의 연차 차이를 강화. 만지는 파일: assets/characters/main_character_{unemployed,part_time,office,corporate,tired}_y{3,5}.png, assets/CAST_TIME_VISUAL_BIBLE.md, assets/CHARACTER_VISUAL_BIBLE.md, docs/ART_AI_AUDIT.md, docs/CODEX_QUEUE.md, docs/WORK_LOG.md, docs/DECISIONS.md, docs/queue_active/ORDER-844.md, CLAUDE.md

## 운영 프로토콜 v3 (2026-08-03 사용자 지시 — 분석·계획·설계·검토 반복)

> 사용자 결정: Codex와 Claude 모두 분석·오더 분해·구현·검토를 할 수 있다.
> 사람 이름으로 지휘권을 나누지 않고 **단일 실행 큐, 작은 사양, 선언 커밋,
> 정확한 파일 소유권과 증거**로 충돌을 막는다. 현재 개발·최종 검수 위임의
> 권한과 증거 경계는 [WORK_UNIT.md](WORK_UNIT.md)의 판정 절을 따른다.

**루프**: 실물·장기 파급 분석 → 작은 사양·검증 설계 → 선언 → 구현 → 표적 검증·수리.
새 범위는 별도 선언하며 배치·검수 규격은 [WORK_UNIT](WORK_UNIT.md)을 따른다.

**착수 선언**: 실행자는 오더에 착수하는 순간 큐와 사양을 `[~]`로 바꾸고, 정확한
파일 범위를 적은 **선언 커밋을 작업 커밋과 분리해 먼저 만든다.** 다른 에이전트는
그 범위를 건드리지 않는다. 원격 push는 사용자가 요청한 동기화 흐름에서만 하며,
로컬 선언 커밋 자체가 작업 소유권의 정본이다. 완료 시 증거를 남기고 `[x]`로 닫아
아카이브한다.
**실제 플레이**: 위 2026-11-01 연속 지시가 과거 월별 절차를 대체한다.
**정본 승격 판정 (2026-07-30 유저 승인 — 완료 조건)**: 오더를 `[x]`로 닫기 전에 **그 오더가 만든 규범 문장을 훑어 각각을 둘 중 하나로 판정한다** — ⓐ 계속 유효한 규칙이면 정본 소유자 문서에 승격하고 완료 보고에 `승격: <파일>:<절>`을 적는다, ⓑ 이 오더에서만 유효한 작업 지시면 `일회성`으로 명시한다. 판정하지 않은 규범 문장을 남긴 채 닫지 않는다.

정본 승격 이유는 [보존본](queue_archive/CODEX_QUEUE_2026-09.md#정본-승격-이유)에 있다.

승격 시 주의: 정본 소유자 한 곳만 갱신하고 다른 문서에 복사하지 않는다. 본문에 오더 번호나 진행 상태를 쓰지 않는다 — 오더가 끝나도 유효한 문장이어야 한다. 기존 정본에 이미 같은 규칙이 있는지 먼저 확인하되, **오더는 한국어이고 `assets/*VISUAL_BIBLE.md` 등 자산 정본은 영어이므로 한쪽 언어로만 검색하면 있는 규칙을 없다고 오판한다.** 두 언어로 확인하거나 소유자 문서의 해당 절을 직접 읽는다.

**작업 단위 규격**: 판정 가능한 한 단위·깊이3문·증거·배치·독립 검수·권한과 인간 증거의 구분은 [WORK_UNIT.md](WORK_UNIT.md)가 소유한다.

**Codex 사전 승인 대기 항목**(오더 없이 착수 금지): 정본 규칙 변경 / finish_run·엔딩 라우팅 / 밸런스 밴드 밖 수치 / 오더에 없는 신규 시스템 / **반쪽 기능의 완성 또는 제거**. 반쪽을 자기 판단으로 완성하는 것은 수리처럼 보이는 오더 밖 신규 작업이며, 이 저장소가 반쪽을 쌓아 온 경로다. 만들 근거도 지울 근거도 정본 인용이어야 하고, 인용할 정본이 없으면 판단이 아니라 의견이므로 `POST_LAUNCH_NOTES.md`에 기록만 한다. 그 외(표면·아트·QA·기존 큐 항목)는 기존처럼 자율.
**Tier1 정점 산문**(§8 레지스트리)은 Codex가 초안 작성까지, 커밋 후 Claude 판정·리터치를 받는다(불합격 시 리라이트).

### 출시 기준 실행 필터 (2026-10-15)

출시 정본은 [기존 조건](DECISIONS.md#2026-10-15-본편-출시-완료-조건과-목표일--사용자-승인)과 [정식판 세 갈래 결정](DECISIONS.md#2026-11-15-정식판-세-갈래-필수--사용자-결정)이다.
11월 24일 사용자 결정으로 기존 12월 중순 목표를 연기했다. 새 출시일과 최종 출시는 사용자가 정한다.

| 기준 | 현재 실행 범위·남은 일 |
|---|---|
| C3 CI | [계단참 인물·무음](queue_backlog/ORDER-840-YOON-LANDING-FRAME.md) 수리. `7237499` 전체 감사 통과. |
| C1 대표 완주 | 같은 런 31.3→31.4로 M60 엔딩·크레디트. [실제 증거](queue_active/ORDER-731.md). 사람 판정 별도. |
| C2 치명 결함 | W192/W200 결과 닫기 뒤 정상 재개. [830](queue_archive/ORDER-830.md) 구현 마감·청취/사람OPEN 보존, 다음 W188 임종 수리. |
| C4 사람·고지 | [696](queue_archive/ORDER-696.md) 16.2 인계·[728](queue_archive/ORDER-728.md) 본편 빈 기록지 준비·사람2~3h 미완료. [720](queue_archive/ORDER-720.md) 고지 준비렌더15·CJKshipping0. |
| C5 출시 준비물 | [737](queue_archive/ORDER-737.md) offline캡슐 실물4·소형2 독립GO/native0. 725영상·727상점 도구준비. 실촬영/영상/5언어최종/외부 미완. |
| C6 본편 세 갈래 | 이야기·사람/도박/투자 모두 필수. 현재 서사와 에셋 우선, 설계 범위 확정 및 정식 출시 후보에서 각 갈래 대표 플레이 검증 미완. |

5언어 유지. JA/zh 새 번역 일시 중지(11-13 인계), 화면 QA는 별도다.
기존 78개 중 612는 M18 마감, 157 조건부 축소 유지, 76개 출시 후 보류다.
[근거·미충족 조건](queue_backlog/RELEASE_PRIORITY_2026-10-15.md).
새 오더는 C1~C6 기여를 선언해야 하며, 어느 기준에도 기여하지 않으면 사용자 승인 전 착수하지 않는다.

### 실행 오더 인덱스

> **우선순위와 상태의 단일 정본은 이 표다.** 실플레이는 연속한다.
> 맨 위의 실행 가능 범위를 고른다. **gate가 `출시 후 보류`면 실행 제외**다.
> `[~]`는 착수 후 미완료 이력일 뿐 동시 실행·출시 차단이 아니다.
> 이전 사양 경로·상태·원어민 OPEN·인간 REJECT는 보존한다.
> 157은 부모 조정 항목이다. 새 제품/고지/준비물 구현은 exact 파일을 소유하는 작은 자식 선언 뒤에만 한다.

이어보기는 같은 큐의 보류 L3 행이다.
파서 계약상 `[~]`·`· L3 OPEN`을 보존하되 보류 gate가 우선하므로 자동 재착수하지 않는다.

| 순서 | 상태 | 항목 | 실행 사양 | 현재 게이트 |
|---:|:---:|---|---|---|
| 1 | [~] | ORDER-844 · 본편 토대 | [844](queue_active/ORDER-844.md) | [~] 서울 동행 · 실기 대기 |
| 2 | [~] | ORDER-846 · 사실 장부 | [846](queue_active/ORDER-846.md) | W93 후속 대조 · F3 판정·F4 원고 |
| 3 | [~] | ORDER-843 · 체험판 패키징 | [843](queue_active/ORDER-843.md) | Mac .4 근무 4종 · 12.11.7 세 플랫폼 · 외부 플레이 |
| 4 | [~] | ORDER-845 · 해마다 영화 | [845](queue_active/ORDER-845.md) | 10월 8판 · 사람 감상 |
| 5 | [~] | ORDER-842 · 전체 연출 확산 | [842](queue_active/ORDER-842.md) | 공개 UI 검수 · 서울 금색 포커스 |
| 6 | [~] | ORDER-833 ·원고 | [833](queue_active/ORDER-833.md) | 영어 감수·CJK·회상 · 후반 경로 |
| 7 | [~] | ORDER-834 · 투자·도박 갈래 챕터 연결 | [834](queue_active/ORDER-834.md) | W22 수업·W52 책 경로 확인 · 연차 선택 공백 |
| 8 | [~] | ORDER-835 · 경제 순환 | [835](queue_active/ORDER-835.md) | 창업 77/1000 · 투자 상한·체험판 실플레이 |
| 9 | [~] | ORDER-836 · 몸·마음 독자 | [836](queue_active/ORDER-836.md) | W240 직장 소진·은퇴 실런 · E1·감상 |
| 10 | [~] | ORDER-838 · 엔딩 도달·재플레이 | [838](queue_active/ORDER-838.md) | D1 18판 7결말 · D3 2회차 guardian |
| 11 | [~] | ORDER-839 · 투자 매매 | [839](queue_active/ORDER-839.md) | 매매 손익·다음 시세 완주 · Deck·플레이어 검수 |
| 12 | [~] | ORDER-840 · 도박 | [840](queue_active/ORDER-840.md) | 제보·자유 방문·재방문 검수 · 추격 난이도·사람 플레이 |
| 13 | [~] | ORDER-841 · 연애 | [841](queue_active/ORDER-841.md) | [x] 월말 만남·부산 12/14 / M5 사람 플레이 |
| 14 | [~] | ORDER-829 · 체험판 M01~M06 품질 | [829](queue_active/ORDER-829.md) | 맥 데모 12.01.2 · 감상은 843 |
| 15 | [~] | ORDER-157 · 본편 일본어·중국어 전체 번역 | [157](queue_active/ORDER-157.md) | 새 번역 일시 중지 |
| 16 | [~] | ORDER-149 · 프롤로그 세 비트의 강조·리듬 | [149](queue_active/ORDER-149.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 17 | [~] | ORDER-302 · 체험판 대본 사실·영어 정합 수리 | [302](queue_active/ORDER-302.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 18 | [~] | ORDER-156 · Ch5 생활 routine 실제 배경 | [156](queue_active/ORDER-156.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 19 | [~] | ORDER-151 · Ch5 장소·기간·카지노 맥락 | [151](queue_active/ORDER-151.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 20 | [~] | ORDER-150 · Ch5 human REJECT 수리 | [150](queue_active/ORDER-150.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 21 | [ ] | ORDER-148 · 5장 종막의 부정 종결 습관을 푼다(사실은 유지) | [148](queue_active/ORDER-148.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 22 | [~] | ORDER-135 · 일반 경로 | [135](queue_active/ORDER-135.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 23 | [~] | ORDER-119 · 표면 언어 | [119](queue_active/ORDER-119.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 24 | [~] | ORDER-118 · startup | [118](queue_active/ORDER-118.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 25 | [~] | ORDER-117 · career | [117](queue_active/ORDER-117.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 26 | [~] | ORDER-99 · SAVE-P0 | [99](queue_active/ORDER-99.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |
| 27 | [~] | ORDER-97 · LOC-0.5 | [97](queue_active/ORDER-97.md) | 출시 후 보류 · 잔여 의무는 5조건 밖 |

[활성 L3 검수 대기 행 이어보기](CODEX_QUEUE_L3_PENDING.md) <!-- queue-index-include -->

| 32 | [~] | ORDER-731 · 연속 대표 플레이 | [731](queue_active/ORDER-731.md) | M60 완료 · 사람 검수 별도 |

### legacy V2 보존선과 본편 M07~M60 관리선

공개 M01~M06 `story_demo_rc` BUILD `2026.08.31.1`의 사용자 GO와 저장 호환을 보존한다.
내부 24주 범위·구 V2 경계 원문은 [이동 기록](queue_backlog/RELEASE_PRIORITY_2026-10-15.md#공개-데모legacy-원문)에 있다.

본편 관리·출시 전 착수는 위 C1~C5 필터를 따른다. 과거의 전수 원어민·밀도·
Chapter 5 두 경로 재플레이 요구는 [보류 분류 기록](queue_backlog/RELEASE_PRIORITY_2026-10-15.md)에
역사 지시로 보존했으며 별도 출시 차단 조건이 아니다. 공개 데모 바이트와 사용자 GO,
legacy 저장 호환·제품 동작 검사는 유지한다. 역사 인간 OPEN45는 가짜 done으로 바꾸지 않는다.

### legacy 부모 계획과 본편 범위

출시 후 보류 오더 60건은 [보류 이동 목록](queue_backlog/DEFERRED_POST_LAUNCH_2026-11-20.md)으로 옮겼다(완료 판정 아님).

부모 참조와 사람 게이트 소유 원문은 [이동 보존본](queue_archive/CODEX_QUEUE_2026-09.md#legacy-부모-계획과-본편-범위)에 그대로 있다.

### 완료·반려 이력

**정본은 [`queue_archive/CODEX_QUEUE_2026-08.md`](queue_archive/CODEX_QUEUE_2026-08.md)다**
(그 이전은 [2026-07 스냅샷](queue_archive/CODEX_QUEUE_2026-07.md)).
완료 항목과 복구 오더로 이관한 반려 시도는 여기 쌓지 않고 그리로 내린다 —
**예산이 모자라면 압축이 아니라 이동이다.**

- 상세 작업 결과는 [WORK_LOG.md](WORK_LOG.md), 사용자 노트와 라운드 판정은
  [DEMO_FIXLOG.md](DEMO_FIXLOG.md), 설계 결정은 [DECISIONS.md](DECISIONS.md)가 정본이다.

## 공통 검증 (모든 항목)
```bash
python3 tools/audit_select.py --list -- <변경 파일...>  # 영향 목록만 확인
git diff --check
```
- 커밋 전 병합 후보는 `git diff --cached --name-only`의 경로를 명시한다. `--base`는 커밋된 HEAD 비교여서 아직 인덱스에만 있는 병합 변경을 0건으로 보고할 수 있다.
- 보류 legacy 오더별 표적 검증 지시는 [보존 기록](queue_backlog/RELEASE_PRIORITY_2026-10-15.md#보류-legacy-검증-지시-원문)으로 이동했다. 제품 검사는 삭제하지 않았다.
- 카피·번역 변경은 해당 언어 감사, 화면 변경은 해당 ScreenshotQA 범위만 더한다.
- `./tools/audit.sh`와 240주 검사는 활성 사양이 공통 스키마·스케줄러·엔딩을
  바꾸거나 챕터 승인·demo/full RC를 판정할 때만 실행한다.
- 완료 시 CLAUDE.md 현재 상태 + docs/WORK_LOG.md 갱신, 이 파일 해당 항목에 `[x]`+날짜.
