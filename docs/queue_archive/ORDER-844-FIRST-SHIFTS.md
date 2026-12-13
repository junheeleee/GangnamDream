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

[x] 구현·자동 검증 — 사용자 요청으로 시범판 이후 직종까지 확장했다. 만지는 파일: scenes/MainGame.gd, scenes/ui/Passbook.gd, scenes/ui/WorkShift.gd, scenes/ui/ServiceShift.gd 및 .uid, systems/LivingBudget.gd, systems/FullStoryFlow.gd, locale/first_shifts.json, tools/ChapterStoryCheck.gd, tools/YearOneDemoCheck.gd, tools/FullGameRuntimeTrace.gd, CLAUDE.md, docs/CODEX_QUEUE.md, docs/WORK_LOG.md, docs/BALANCE.md, docs/DECISIONS.md, docs/INPUT_MATRIX.md, 이 사양.

창고 외 편의점·배달·한빛 마감의 조작, 직접 완료 후 주간 합산, 예약 변경, 재직 확인, 마감 직종 전환, 5회 제한, 기존 저장 및 5언어 화면을 함께 확인한다. 본편과 첫해 데모에서 같은 코드를 사용한다.

추가 범위 — 검증 중 발견한 남은 생활 계획 코드는 scenes/ui/LivingPlan.gd에서 통장 내 근무표로 전환한다. 색상은 기존 브랜드·재질을 재사용한다. 언어 검사에서 확인한 기존 월말 키와 연말 현지화 경계는 scenes/MainGame.gd, systems/YearOneFilm.gd, autoloads/GameState.gd에 한정한다. tools/surface_coherence_baseline.json은 감소한 지표만 반영한다.

### Mac 2026.12.13.2 · 구현과 확인

- 일회성 빌드. 첫해 48주 데모와 240주 본편은 같은 구현을 쓴다. Mac 전용 분리 저장 루트는 GangnamDream_Shifts_1213_full이며 그 아래 GangnamDream_YearOneDemo_RC가 이번 데모의 저장 위치다. 저장 경로는 분리한 빌드 준비본에서만 지정했다. 기존 앱과 실제 저장은 건드리지 않았다. 서명과 두 PCK의 SHA-256을 검사했다. 데모는 언어별 248개 사건이다.
- 창고 일반 근무도 직접 수행한다. 편의점은 스캔 후 판매·폐기, 배달은 매번 다른 목적지와 공사 구간을 보고 이동·전달한다. 한빛은 오답을 재검수하며 같은 주 안에서도 통과 실적에 따라 다음 표가 바뀐다. 재직 기간이 달라지면 마감 근무를 받지 않는다. 마감 전에 리듬을 끊는 강제 AP 창은 없다. 기존 생활 계획 코드는 통장 내 근무표로 교체했다. 추가 일당은 이력과 월말 결산, 실적은 다음 작업표, 신청은 해당 주 근무와 취소에 연결된다.
- ChapterStoryCheck에서 이전 예약·선납, 직장 변경, 불완전 작업, 중복 입금, 잘못 누른 뒤 수정, 마우스 대차와 스캔·검수·이동, 패드 입력을 확인했다. 편의점과 한빛 한 번씩 첫 판정 하나를 틀린 합계는 130,000원이다. 입금 전 연체 842,700원과 식비 105,000원의 부족액은 947,700원이다.
- YearOneDemoCheck에 YEAR_ONE_CHECK_CONFIRM=pad, FIRST_HALF_CHOICES=1, YEAR_ONE_BOOK_WAREHOUSE=1, YEAR_ONE_MIXED_SHIFTS=1을 주고 Mac PCK를 격리 실행했다. 5언어마다 첫 4주 20회, 매주 여섯 번째 시도 차단, 26주 한빛 5회 384,000원, 48주 결산·재개·제목 복귀를 확인했다. 첫 식비 부족 장면과 아버지 연락이 22주에 겹쳐도 둘을 순서대로 검사한다. 각 데모 저장을 새 본편 프로세스에서 가져와 49주에 네 근무·생활 장부와 시작 금액을 대조했다. 새달 배당·현금 사건은 별도다.
- 본편 romance_jiyeon_s02 한 경로가 240주·231개 이야기 출현·jiyeon_man 엔딩까지 도달했다. 5언어 × 960×600·1280×800·1920×1080 × 통장·편의점·배달·한빛·마감 75개 화면을 렌더링했다. 통장 자식 영역 이탈 0건, 표본 육안 확인. 960×540 요청은 실제 960×600으로 조정됐다. 직종별 근무·대화·월말을 모두 사람이 검수했다는 뜻은 아니다.
- 브랜드 종이와 금색, 공통 재질로 정리했다. 기준을 완화하지 않고 스타일박스 253→250, 공통 소유자 밖 테마 지정 2105→2099, 팔레트 외 색상 680→672로 감소한 값만 기록했다. 미도달 스크립트와 언어 표면, 연말 5언어 템플릿, 기존 경제 밴드 검사를 통과했다.
- 승격은 DECISIONS의 한 주의 일당과 근무표, BALANCE의 직종별 추가 근무, INPUT_MATRIX의 Paid shifts다. 다음 실제 플레이에서는 첫 월세 전 근무 피로와 취업 직후 반복 의향, 실물 패드 진동과 조작감을 확인한다. 플레이 시간 두 배와 출시 판정은 별도다.

## 2026-12-13 직접 근무와 생존 · C1 C6

[x] 구현·자동 검증 완료 — 수정 파일: systems/LivingBudget.gd, systems/FullStoryFlow.gd, scenes/MainGame.gd, scenes/ui/WorkShift.gd, scenes/ui/ServiceShift.gd, scenes/ui/LivingPlan.gd, locale/first_shifts.json, tools/ChapterStoryCheck.gd, tools/YearOneDemoCheck.gd, tools/FounderSeries.gd, tools/SceneDirectionCheck.gd, docs/BALANCE.md, docs/DECISIONS.md, docs/INPUT_MATRIX.md, docs/CODEX_QUEUE.md, docs/WORK_LOG.md, CLAUDE.md 및 이 사양.

사용자 지시로 주 5회와 기본 일당을 유지한다. 연속 근무의 부담과 휴식, 생활비 부족, 숙련과 정확도, 마감 예상 및 과로 확인을 묶어 구현한다. 위험한 근무를 모르고 확정하지 않도록 한다. 동일 경로 재생과 언어별 UI 및 정산 회귀를 확인하고 자동 입력과 사람의 체감은 분리한다.

### Mac 2026.12.13.4 검증

- 일회성 검증으로 .2 빌드의 100개 조건을 최종 본편·데모에 재생했다. 별도 12회는 월말 목표액 4종, 건강 15 유지, 도보, 두 번째 주소 우선, 다섯 성향의 고정 일자리 거절 후 주 5회다. Godot 4.6.2, 60 고정 프레임, 매번 별도 저장 공간에서 배포 데이터 팩에 입력을 보냈다. 최종 112회 직접 근무는 총 5,774건이다.
- 고정직을 거절한 주 3회 비교 15개가 이전에 모두 과로였다. 현재 24주에 모두 생존, 건강 21~42, 생활비 부족 0주다. 처음부터 주 5회를 강행하고 고정직을 거절한 별도 다섯 경로는 모두 12주차에 과로로 끝났다. 혼합 5회의 8주 작업 입력은 983→580회다.
- 초기 재조정에서 기본만 하고 23주 부족한 경로가 24주 건강 55였다. 연속 부족 비용의 상한을 3에서 5로 올린 뒤 38이 됐다. 식사·도보 선택의 차이가 생겼다. 장기 부족으로도 취업과 이후 회복이 가능하지만 안전한 경로는 아니다.
- ChapterStoryCheck는 중복 지급·스트레스·회복·숙련·자동 스캔·배달 순서·위험 확인을 검사한다. SceneDirectionCheck는 주간 작업 증빙을 채운 상태에서 정산과 과로 결과 화면을 확인한다. BodyTide, MoneyIntegrity, InputMatrix, ControllerSemantic도 격리 검증했다. 5언어 48주 마감과 재개, 통장과 근무 120장 렌더링, 본편 240주 지연 엔딩 1회. 실제 손 피로와 체감 난도는 미관측이다.
- 승격은 DECISIONS의 주 5회와 생존, BALANCE의 근무 강도와 숙련, INPUT_MATRIX의 Paid shifts에 반영했다. 다음 확인은 사람 플레이에서 4·5회차의 퇴근 판단과 자동 스캔을 처음 이해하는 시점이다. 출시 승인은 별도다.

## 2026-12-13 주 5일 생계와 시간 충돌

[x] 구현·검증 — 수정 파일: systems/LivingBudget.gd, systems/FullStoryFlow.gd, systems/HanbitRecruitment.gd, scenes/MainGame.gd, scenes/StoryMode.gd, scenes/ui/WorkShift.gd, scenes/ui/ServiceShift.gd, scenes/ui/LivingPlan.gd, locale/first_shifts.json, tools/ChapterStoryCheck.gd, tools/YearOneDemoCheck.gd, tools/SceneDirectionCheck.gd, CLAUDE.md, docs/BALANCE.md, docs/DECISIONS.md, docs/INPUT_MATRIX.md, docs/CODEX_QUEUE.md, docs/WORK_LOG.md 및 이 사양.

사용자가 미취업 주 5일로 3개월 만에 쓰러지는 현상을 반려하고 개선을 지시했다. 직종과 숙련, 본업 유무를 실제 근무로 계산한다. 주 5회와 기본 일당을 유지하고 생계비·통장 예고를 재검토한다. 기존 공채와 사람을 만나러 가는 저녁에 한해 T3 일정 안내와 비용을 연결한다. 새 AP판과 강제 실패는 두지 않는다. 월말, 한 해, 겸업과 무직, 선택의 손익, 저장과 재개를 대조한다.

[x] 검증 범위 추가: tools/HanbitCalendarReplay.gd. 5주 면접·17주 합격을 요구하던 과거 재생 검사를 새 저장의 실제 지원·연습·면접·회신, 10주 고정직 선후와 월급으로 대조한다. 옛 저장의 날짜 검사는 유지한다.

### Mac 2026.12.13.5 검증

- 도달 경로 — SHIFT_EVENINGS_OK nights=2 short=40000 day=7 · HANBIT_CALENDAR_REPLAYS_OK · YEAR_ONE_DEMO_CHECK_OK ×5 · FULL_GAME_RUNTIME_TRACE_RUN_OK weeks=240 story_occurrences=230 ending=jiyeon_man
- 생산자 ↔ 독자 — systems/HanbitRecruitment.gd:92,102 ↔ systems/LivingBudget.gd:67,199,379 · scenes/StoryMode.gd:10545 ↔ scenes/ui/WorkShift.gd:213 · systems/LivingBudget.gd:324 ↔ tools/ChapterStoryCheck.gd:364
- 바꾸는 상태 — 미취업 주 5회 혼합 .4 5/5 12주 과로 → .5 15/15 48주 통과, 연말 건강 34~58·생활비 부족 0주. 같은 대표 설정에서 창고 위주 건강 25, 혼합 55, 낮 계산대 59.
- 포기 시 잃는 것 — 17주 특근 → 18주 v2_hanbit_interview 없음. 29주 재지원·33주 연습 → 38주 면접·41주 입사. 35주 arc_daeun_02_regular 저녁과 산책의 주간 잔액 차이 60,000원.
- 서사 위치와 계층 — 1년 차 공채·편의점의 기존 선택에 붙는 T3 일정 안내. 새 사건·AP·CG 0. 현재 거처에서 녹음·반장 연락, 기존 편의점 오후·밤 배경과 출고 연출을 사용했다.
- 닫는 것 — 취업 준비나 다은과 긴 저녁을 보낸 주의 5번째 일반 일감. 단축 근무와 퇴근은 남긴다. 주 5회에 고정 적용하던 건강 −6을 철회했다.
- 한빛 재생 검사의 첫 대상은 5주·17주 구 달력이었다. 새 달력에서는 10주 야간 고정직 거절 뒤 25주 입사 시 7월 168만·8월 224만, 유지 시 132만과 실제 승진 1회 뒤 147만 원을 관측했다. 옛 17주와 새 25·41주 회신을 분리했다. 이전 마감은 재계산하지 않는다.
- 일회성 자동 검증 — 44회·2,078주·직접 근무 8,262건. 48주 완주 41회, 과로 3회. 혼합 주 5회 대표 경로의 방향키와 확인 2,734회. 마지막 예고와 관측을 비교한 1,998주 중 14주의 건강 차이는 월 경계에서 발생했다. 급여·통장·접근성·영어·몸의 여파·연속성·전체 경제 밴드를 표적 검사했다. 5언어 3해상도 180장 자동 배치 검사, 5언어 데모 저장 재개와 승계, 본편 240주 한 경로를 따로 확인했다.
- 한계 — experience_grammar_check의 기존 StoryMode 리터럴 7개는 변경 전 파일로도 동일하다. ControllerSemanticCheck의 입력 판정은 통과했으나 이전과 같이 종료 시 자원 2개가 남았다. 전체 감사·실제 패드 피로·원어민·출시 승인은 미판정이다.
- 승격은 BALANCE의 주 5일의 생계와 숙련, DECISIONS의 미취업 근무와 약속한 시간, INPUT_MATRIX의 Paid shifts. 다음 확인은 주간·야간 부담을 처음 구분하는 순간과 17주 대타 제안의 실제 체감이다.
