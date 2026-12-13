# 강남드림 첫 출근 · C1 C6

[x] 시범 구현·자동 확인 — 2026-12-13 사용자 승인. 첫 6개월에서 통장·생활비·구직과 3·8주 창고 근무를 먼저 체험한다. 기존 메인과 배포본을 유지하고 별도 후보에서 확인한다.

만지는 파일: scenes/MainGame.gd, scenes/StoryMode.gd, scenes/ui/WorkShift.gd, scenes/ui/Passbook.gd, scenes/ui/FreeActivities.gd, systems/LivingBudget.gd, systems/HanbitRecruitment.gd, systems/FullStoryFlow.gd, systems/YearOneFilm.gd, locale/first_shifts.json, tools/FullGameRuntimeTrace.gd, tools/ChapterStoryCheck.gd, tools/FirstShiftCheck.gd 및 해당 신규 .gd.uid, CLAUDE.md, docs/CODEX_QUEUE.md, docs/DECISIONS.md, docs/WORK_LOG.md, docs/BALANCE.md, 이 사양.

목표는 작업 전 일당 미지급, 작업 완료와 재개 시 단일 지급, 유급 경험의 지원 연결, 통장과 결산 일치다. 자동 검증과 사람 조작감 판정을 구분한다. 실제 패드 체감과 다음 직종 확대는 시범 플레이 뒤 검토한다.

추가 검증 범위 — tools/YearOneDemoCheck.gd의 실제 창고 예약·패드 입력·월말 금액, tools/SceneDirectionCheck.gd와 tools/FounderSeries.gd의 화면 없는 달력 준비. 창고 근무자 월말 검사에서 주간 합계와 따로 표시한 일당을 중복 기대한 문제를 검증한다.

2026-12-13 추가 사용자 지시 — 한 주 합계 최대 5회. 위 선언 범위 안에서 예약, 같은 주 추가 출근, 소득, 주간 초기화, 이전 저장 호환, 여섯 번째 거부를 검증한다. 이야기 없는 주는 통장에서 미리 신청할 수 있게 한다.

## Mac 2026.12.13.1

- 별도 사용자 폴더 GangnamDream_FirstShift_1213_demo에서 실행한다. 데모를 48주까지 진행할 수 있다. 기존 앱과 사용자 저장, 원격 main은 변경하지 않았다.
- 실제 실행에서 통장 Q/LB로 이번 주와 향후 3주에 한 번씩 대타를 신청·취소할 수 있다. 장면이 끝나야 출근한다. 예약이 있는 주에는 고정조부터 직접 처리한다. 추가 근무 없는 일반 주에는 이미 배운 고정조를 압축한다. 퇴근 기본 선택은 종료이며 다음 예약이 있을 때는 다음 근무로 안내한다. 추가 근무는 오른쪽 선택 또는 RT/R2로 시작한다.
- 기존 생활 계획 화면을 여는 경로와 상시 생활비 두 줄을 제거했다. 기본 지출에 실패하면 민준이 첫 부족을 기억한다. 채용 공고와 모의 면접은 13·17주 또는 29·33주로 이어진다.
- 5언어마다 FIRST_HALF_CHOICES=1, YEAR_ONE_CHECK_CONFIRM=pad, YEAR_ONE_BOOK_WAREHOUSE=1로 격리 부팅한 Mac 후보를 점검했다. 모두 48주 완료, 결산, 저장 재개 및 타이틀 복귀. 3주 근무를 별도 항목으로 검증했다. 8주 대타 수락 경로 77,300원, 거절 경로 7,300원.
- 별도 입력 재생에서 첫 네 주를 예약하고 5회씩 20번 완료했다. 다섯 번째 직후 RT를 눌러도 다음 작업이 시작되지 않았다. 이 경로의 1월 결산은 498,800 + 300,000 + 280,000 + 120,000 + 30,000 + 980,000 − 105,000 − 650,000 = 1,453,800원이다.
- ChapterStoryCheck에서 마우스 오분류 후 재처리와 B 취소, 주간 상한 및 재결산과 이전 저장 선납 처리를 확인했다. 실제 손맛, 소리와 반복 피로는 사람 판정 전이다. 이번 후보의 새 직접 작업은 물류창고로 한정한다.
- 승격한 원칙은 DECISIONS, 수치는 BALANCE 2026-12-13에 기록했다.

## 2026-12-13 네 직종 · C1 C6

[~] 착수 — 사용자 요청으로 시범판 이후 직종 확대와 검증을 계속한다. 만지는 파일: scenes/MainGame.gd, scenes/ui/Passbook.gd, scenes/ui/WorkShift.gd, scenes/ui/ServiceShift.gd 및 .uid, systems/LivingBudget.gd, systems/FullStoryFlow.gd, locale/first_shifts.json, tools/ChapterStoryCheck.gd, tools/YearOneDemoCheck.gd, tools/FullGameRuntimeTrace.gd, CLAUDE.md, docs/CODEX_QUEUE.md, docs/WORK_LOG.md, docs/BALANCE.md, docs/DECISIONS.md, docs/INPUT_MATRIX.md, 이 사양.

창고 외 편의점·배달·한빛 마감의 조작, 직접 완료 후 주간 합산, 예약 변경, 재직 확인, 마감 직종 전환, 5회 제한, 기존 저장 및 5언어 화면을 함께 확인한다. 본편과 첫해 데모에서 같은 코드를 사용한다.

추가 범위 — 검증 중 발견한 남은 생활 계획 코드는 scenes/ui/LivingPlan.gd에서 통장 내 근무표로 전환한다. 색상은 기존 브랜드·재질을 재사용한다. 언어 검사에서 확인한 기존 월말 키와 연말 현지화 경계는 scenes/MainGame.gd, systems/YearOneFilm.gd, autoloads/GameState.gd에 한정한다. tools/surface_coherence_baseline.json은 감소한 지표만 반영한다.
