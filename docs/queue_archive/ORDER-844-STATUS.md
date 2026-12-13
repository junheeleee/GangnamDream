# 현재 상태와 정산 표시

[~] 착수 — 만지는 파일: scenes/{StoryMode,MainGame,StartMenu,TradingFloor,CommitmentTask,CoreLoopPlanner,SeoulCycleBoard,ArubaGame,JeongseonCasino,RaceTrack,DaiSaiTable,SlotMachineGame,BigWheelGame,RouletteTable,BlackjackTable,BaccaratTable,HoldemClub,ScalpingGame}.gd, scenes/ui/{WorkChoice,StatusReadout,LivingPlan,FreeActivities,JanuaryReceipt,StoryCashSlip,WorkShift,Passbook}.gd, scenes/fx/{PinPadBeat,YearOneReading}.gd, systems/{LivingBudget,CareerLife,CareerYears,CareerTiming}.gd, locale/{living_plan,career_timing,first_shifts,brokerage}.json, tools/{audit_scope.json,ja_translation_pipeline.py,StatusReadoutCheck.gd,StatusReadoutCheck.tscn}, 관련 정본·큐·일지. 사용자 C6. 전 제품의 다중 수치 표면을 대조하고 실제 혼재한 곳만 정리한다. 현재·예상·확정 분리, 수치와 부호 유지, 5언어와 화면·입력 검증. 기존 플레이와 저장, 숨은 수치 비공개 유지.

[~] 착수 — 만지는 파일: tools/{YearOneDemoCheck,BaccaratAccountingCheck,TradingFloorFullStoryCheck,CareerLifeCheck}.gd, tools/surface_coherence_audit.py 및 그 기준 파일(개선 시에만). 표시 계약을 새 개별 값과 렌더링 구조에 맞춰 검증한다. 금액·세션·기록 판정 유지.

[~] 착수 — 만지는 파일: 사용자 요청에 따라 위 선언의 scenes/{MainGame,StartMenu,StoryMode,BlackjackTable,TradingFloor}.gd 및 systems/LivingBudget.gd의 미사용 함수, assets/ui/phone/{icon_calendar,icon_device,icon_games,icon_messages,phone_frame_starter,phone_frame_refurbished}와 해당 import 및 README, docs/archive/{DIET_CANDIDATES_callback,DIET_DIAGNOSIS,IP_BIBLE,IP_DESIGN,SPINE_LOOP_DESIGN,SPINE_PROPOSAL,SYSTEM_AUDIT}.md, docs/{CLEANUP_LEDGER,TECH_DEBT}.md, content/meta/release_content_inventory.json, tools/{public_year_one_scope,surface_coherence_baseline,audit_scope}.json 및 참조 검사. 사용 경로와 저장 호환 확인 후 실제 고립된 항목만 별도 커밋으로 정리한다.

[~] 착수 — 만지는 파일: systems/InvestmentSystem.gd. 세 표면에서 원금·평가·손익·추정 문구를 한 번만 포맷하고 각 셀로 보낸다. 매매 산식 불변.

[~] 착수 — 만지는 파일: locale/ui_{ja,zh-CN,zh-TW}.json, tools/chapter5_human_reject_audit.py, tools/{release_content_inventory,public_year_one_package}.py 및 생성 보고서(변경 필요 시). 삭제된 화면 전용 번역을 걷어내고 스핀·룰렛 표제를 반영한다. 호출 없는 카테고리 카드 고정 검사는 폐기 화면 재유입 방지로 전환하고, 실제 주거 계약·전후 이동 판정은 유지한다.

[~] 착수 — 만지는 파일: tools/story_demo_localization_audit.py. 사용되지 않는 StoryMode 인명 함수와 상수 제거에 맞춰 그 함수에만 있던 정적 인명 호출 5개의 차이를 확인한다. 공용 인명 번역은 유지한다.
