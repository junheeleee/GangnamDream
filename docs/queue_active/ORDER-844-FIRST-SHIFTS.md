# 강남드림 첫 출근 · C1 C6

[~] 착수 — 2026-12-13 사용자 승인. 첫 6개월에서 통장·생활비·구직과 3·8주 창고 근무를 먼저 체험한다. 기존 메인과 배포본을 유지하고 별도 후보에서 확인한다.

만지는 파일: scenes/MainGame.gd, scenes/StoryMode.gd, scenes/ui/WorkShift.gd, scenes/ui/Passbook.gd, scenes/ui/FreeActivities.gd, systems/LivingBudget.gd, systems/HanbitRecruitment.gd, systems/FullStoryFlow.gd, systems/YearOneFilm.gd, locale/first_shifts.json, tools/FullGameRuntimeTrace.gd, tools/ChapterStoryCheck.gd, tools/FirstShiftCheck.gd 및 해당 신규 .gd.uid, CLAUDE.md, docs/CODEX_QUEUE.md, docs/DECISIONS.md, docs/WORK_LOG.md, docs/BALANCE.md, 이 사양.

목표는 작업 전 일당 미지급, 작업 완료와 재개 시 단일 지급, 유급 경험의 지원 연결, 통장과 결산 일치다. 자동 검증과 사람 조작감 판정을 구분한다. 실제 패드 체감과 다음 직종 확대는 시범 플레이 뒤 검토한다.

추가 검증 범위 — tools/YearOneDemoCheck.gd의 실제 창고 예약·패드 입력·월말 금액, tools/SceneDirectionCheck.gd와 tools/FounderSeries.gd의 화면 없는 달력 준비. 창고 근무자 월말 검사에서 주간 합계와 따로 표시한 일당을 중복 기대한 문제를 검증한다.

2026-12-13 추가 사용자 지시 — 한 주 합계 최대 5회. 위 선언 범위 안에서 예약, 같은 주 추가 출근, 소득, 주간 초기화, 이전 저장 호환, 여섯 번째 거부를 검증한다. 이야기 없는 주는 통장에서 미리 신청할 수 있게 한다.
