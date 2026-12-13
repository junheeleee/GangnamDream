# 현재 상태와 정산 표시

## 2026-12-13 확인 결과

Mac 로컬 테스트판 2026.12.13.12. 새 게임은 StoryMode 통장과 근무표, MainGame 월말 결산을 쓴다. 옛 AP 검사 배경을 새 게임 화면의 근거로 쓰지 않는다. 화면 확인에는 패키지에서 직접 연 1주·26주 통장, 근무 완료와 월말 결산을 사용했다.

- 체력·멘탈·현금, 선택 비용, 근무 부담과 급여, 결산, 보유 원금·평가손익·주문·대출, 경마·카지노 현금과 손익의 [표시 원칙](../UI_ART_DIRECTION.md)을 통일했다. 확정·예상 및 추정 표기, 원 단위, 보상, 숨긴 능력치, 저장 형식은 유지했다.
- [정리 근거](../CLEANUP_LEDGER.md)와 별도 커밋 d3fda0a3b. 폐기된 정적 문구 키 14개와 53개를 일본어와 두 중국어 사전에서 제거했다. 옛 인명 함수 단독 호출 5개는 한지연·김다은·최재혁·임상철·현수로 확인했다. 공용 번역은 보존했다. 과거 저장·시나리오·QA에서 여전히 열리는 AP 경로는 유지한다.
- 준비한 24개 화면 상태를 한국어·영어·일본어·중국어 간체·번체와 960×600, 1280×800, 1920×1080에서 렌더링했다. 360개에서 수치 노드의 화면 이탈과 입력 가로채기, 라벨 줄 잘림은 검출되지 않았다. UI 소유자 밖 테마 재정의 2099→2046, 팔레트 밖 색 672→661, 스타일 생성 250→239로 감사 기준을 조였다.
- 실제 데모 팩 5언어 키보드 48주 및 이어하기, 한국어·영어 패드 모의 입력의 2월 정산·미납, 한국어 혼합 근무 4주 20회·월말 5주문·경마장·재방문·저장·48주를 확인했다. 전환 차단 중 검사 입력을 보내던 문제는 검사 순서를 고쳐 해소했다. 별도 240주 본편 고정 직업 비교에서는 콜센터 경로의 주별 마감·근무 기록 240쌍, 직업 기록 10쌍과 엔딩 두 장면이 .11과 일치했다. 직업 조건을 설정한 대조 실험이다.
- 컴파일 180개, 직업·창업, 번역·선택·연도·저장, 휴대폰·투자·경마·도박 검사를 통과했다. 고정 프레임 가속 종료에서 보였던 효과음 잔류는 실제 시간으로 실행한 회계·저장 검사에서 재현되지 않았다. 데모 언어별 이벤트 248개, 두 팩의 구 휴대폰 파일 부재, 본편 스테이지 소스 855개 일치, 로컬 임시 서명 두 건을 검증했다. 새 빌드는 이전 테스트 저장과 격리된다.
- 다음 확인은 실물 패드로 통장·결산에서 금액을 구분하는 속도와 소형 화면 가독성이다. 전체 CI, 모든 분기 실플레이, 외부 배포와 공증은 이번 확인 범위 밖이다.

## 착수 시 선언 범위

아래는 변경 후보를 포함한다. 실제 변경은 7bf318d2a, d3fda0a3b, 0e890e823, 585e3e5a9에서 확인한다.

[x] scenes/{StoryMode,MainGame,StartMenu,TradingFloor,CommitmentTask,CoreLoopPlanner,SeoulCycleBoard,ArubaGame,JeongseonCasino,RaceTrack,DaiSaiTable,SlotMachineGame,BigWheelGame,RouletteTable,BlackjackTable,BaccaratTable,HoldemClub,ScalpingGame}.gd, scenes/ui/{WorkChoice,StatusReadout,LivingPlan,FreeActivities,JanuaryReceipt,StoryCashSlip,WorkShift,Passbook}.gd, scenes/fx/{PinPadBeat,YearOneReading}.gd, systems/{LivingBudget,CareerLife,CareerYears,CareerTiming}.gd, locale/{living_plan,career_timing,first_shifts,brokerage}.json, tools/{audit_scope.json,ja_translation_pipeline.py,StatusReadoutCheck.gd,StatusReadoutCheck.tscn}, 관련 정본·큐·일지. 사용자 C6. 전 제품의 다중 수치 표면을 대조하고 실제 혼재한 곳만 정리한다. 현재·예상·확정 분리, 수치와 부호 유지, 5언어와 화면·입력 검증. 기존 플레이와 저장, 숨은 수치 비공개 유지.

[x] tools/{YearOneDemoCheck,BaccaratAccountingCheck,TradingFloorFullStoryCheck,CareerLifeCheck}.gd, tools/surface_coherence_audit.py 및 그 기준 파일(개선 시에만). 표시 계약을 새 개별 값과 렌더링 구조에 맞춰 검증한다. 금액·세션·기록 판정 유지.

[x] 사용자 요청에 따라 위 선언의 scenes/{MainGame,StartMenu,StoryMode,BlackjackTable,TradingFloor}.gd 및 systems/LivingBudget.gd의 미사용 함수, assets/ui/phone/{icon_calendar,icon_device,icon_games,icon_messages,phone_frame_starter,phone_frame_refurbished}와 해당 import 및 README, docs/archive/{DIET_CANDIDATES_callback,DIET_DIAGNOSIS,IP_BIBLE,IP_DESIGN,SPINE_LOOP_DESIGN,SPINE_PROPOSAL,SYSTEM_AUDIT}.md, docs/{CLEANUP_LEDGER,TECH_DEBT}.md, content/meta/release_content_inventory.json, tools/{public_year_one_scope,surface_coherence_baseline,audit_scope}.json 및 참조 검사. 사용 경로와 저장 호환 확인 후 실제 고립된 항목만 별도 커밋으로 정리한다.

[x] systems/InvestmentSystem.gd. 세 표면에서 원금·평가·손익·추정 문구를 한 번만 포맷하고 각 셀로 보낸다. 매매 산식 불변.

[x] locale/ui_{ja,zh-CN,zh-TW}.json, tools/chapter5_human_reject_audit.py, tools/{release_content_inventory,public_year_one_package}.py 및 생성 보고서(변경 필요 시). 삭제된 화면 전용 번역을 걷어내고 스핀·룰렛 표제를 반영한다. 호출 없는 카테고리 카드 고정 검사는 폐기 화면 재유입 방지로 전환하고, 실제 주거 계약·전후 이동 판정은 유지한다.

[x] tools/story_demo_localization_audit.py. 사용되지 않는 StoryMode 인명 함수와 상수 제거에 맞춰 그 함수에만 있던 정적 인명 호출 5개의 차이를 확인한다. 공용 인명 번역은 유지한다.
