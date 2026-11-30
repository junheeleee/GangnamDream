# 윤 사장 부채 갈래의 화면 겹침과 소리 전환

[x] 최초 로컬 QA. [원화 검수](../queue_archive/ORDER-840-YOON-LANDING-PREVIEW.md)의 계단참을 기존 격리 검토 씬에서 크기별 비교한다. 이미 보존된 프레임이 있으면 먼저 사용한다. 기존 본편의 하단 대사/번호 선택 기준과 실제 HoldemClub의 화면을 구분한다. 얼굴·손목·계단/본문·선택의 위치와 현행 카지노 환경음이 계단참에도 남는지, 테이블 복귀 시 상태를 읽는다. 시험 이미지 삽입/분리 음향안은 제품에서 동작하는 것으로 세지 않는다. 사전 네임스페이스·합성 상태·실제 슬롯/새 게임/Continue 0. Claude 소유 파일·수치·제품 변경과 실청취·사람 승인 없음.

2026-11-29 QA 판정: **960×600 본문은 HOLD.** 원화 SHA 5f72e0a6과 일치하는 보존 StoryMode 렌더 v5/v5-small 네 장을 독립 검수자(에이전트)와 대조했다. 1280×800 본문 상단 y550에서 손목은 보이고 손끝이 걸린다. 960 본문 패널은 y350부터라 “손목에 없다”는 줄에서 양손을 덮는다. 번호 선택(y422)에는 다시 보인다. 얼굴은 양쪽에 남는다. 다음: 작은 창에서 원화 프레이밍만 위로 조정한 대안과 동일 네 컷 대조. 전역 UI·본문 글자 축소 없이 손목/하행 계단이 읽혀야 한다. 네 컷은 격리 StoryMode이지 제품 배선이 아니다. 예전 HoldemClub 계단 그림(4b68e5ad)은 별개다.

현행 9c69dfd 격리 엔진(합성 W126, 두 해상도): 실제 홀덤장은 문단 y20, 버튼 y98/128, 계단에서도 테이블 그림·카지노 공간음과 사람 소리가 계속 재생된다. 거절 후 현금 불변, 판수 0, 종료 후 활동음 소유 해제. 별도 무음 시험에서 계단의 두 음층만 멈추고 테이블에서 재개했다. 거절은 1000만원 그대로, 대여는 700만원, 둘 다 베팅 0. 네 실행 모두 새 사전 격리·정확한 marker/exit0·오류/누수0. 새 렌더·실청취·제품 연결·사람 승인 없음.

### [x] 2026-11-30 작은 창 구도 검수

960×600에서는 윤 사장의 왼손목과 손가락이 세 번째 줄을 읽는 동안에도 보이도록 원화를 창 너비의 69%로 균등 축소했다. 그림은 수평 중앙에 두고 아래 끝을 대사창 상단 y350에 맞췄다. 양옆의 약 149px는 먹색(#08090d) 여백이다. 선택이 나와도 그림은 움직이지 않는다.

| 비교 화면 | 실제로 보인 것 | 판정 |
|---|---|---|
| 960 기존 | 대사창이 양손을 가리고 선택 화면에서 다시 드러난다. | 기준본 |
| 960 하단 기준 1.28배 확대 | 얼굴과 손목이 커지지만 대사창에 손끝이 걸리고 왼쪽 계단은 화면 하단에 일부만 남는다. | 보류 |
| 960 중앙 69% | 얼굴·입가, 맨 왼손목과 손끝(y185~228), 왼쪽 아래로 이어지는 계단 모서리(y300~349)가 대사·선택 양쪽에서 보인다. 인물이 작아져 담배 끝의 불씨까지 식별하기는 어렵다. | 격리 검토본 채택 |
| 1280×800 | 기존 구도. 본문·선택 각각 보존된 v5 PNG와 바이트 일치. | 기존안 유지 |

Godot 4.6.2에서 동일 원화 SHA-256 `5f72e0a6…`와 격리 StoryMode를 사용했다. 현행 소스의 960 기준 두 컷도 기존 v5-small과 바이트 일치했다. 독립 검수자가 두 해상도, 두 단계, 확대 대안까지 10컷을 원래 크기로 대조했다. 3줄 본문·두 선택의 금액/거절 문구·포커스가 유지됐고 최종 두 해상도에서 격리 경로·완료 표식·종료 코드 0·엔진 오류 0을 확인했다.

검토 PNG와 해시 목록은 `build/qa/yoon-landing-frame/{baseline-small,compact-first,compact,full}/` 및 `frames.json`에 있다. `fixture/`에 검토 씬을 보존했다. 일회성 화면 판정이며 본편 홀덤장에는 여전히 테이블 그림과 카지노 환경음이 나온다. 다음은 제품 연결을 맡을 때 실제 홀덤장 대사와 버튼 배치에서 다시 비교하고 테이블 복귀까지 연속 청취하는 일이다.

### [x] 사용자 요청 화면 개선 및 제품 연결

만지는 파일: scenes/{StoryMode,StartMenu,MainGame,TutorialOverlay,HoldemClub}.gd, autoloads/ImageRegistry.gd, assets/cg/story/yoon_landing.png 및 import, tools/art_resolution_baseline.json, locale/ui_{ja,zh-CN,zh-TW}.json, 관련 HUD·입력 검증, 현재 상태·작업일지·이 사양. 순자산/현금·컨디션 위계, 시작 명령과 재열람 도움말, 설정과 선택 포커스, 윤 사장 계단참 실제 진입/양갈래와 테이블 복귀를 검증한다.

체험판 독립 시작 경로 확인. 추가 선언 파일은 playtests/order124/StoryChoiceM1M6Playtest.gd의 홈과 월간 자산 표시다.

시작 전 글자·속도·음량을 본편/체험판이 공유하도록 scenes/ui/LaunchPreferences.gd 및 uid를 추가 선언한다.

표면 추가에 따른 검사 소유 파일: docs/ART_AI_AUDIT.md, tools/{story_demo_localization_audit,holdem_tutorial_ui,ja_translation_pipeline,zh_translation_audit}.py, 화면 지표 기준선과 출시 콘텐츠 원장, 독립 검수 보고·판정 원장. 기존 번역/자산은 그대로 두고 추가된 실측 행과 이동한 호출자를 대조한다.

2026-11-30 본편 홀덤장에 원화·대사·양 선택을 연결했다. 960 물리/논리 창에서는 중앙 69% 구도, 1280에서는 전면 구도를 사용한다. 대여 300만원, 거절 시 잔액 보존, 양쪽 판수·손익 0과 W+8 후속 자격 확인. 연속 마스터 녹음 4건에서 계단 양 채널은 2.96~3.15초 무음이고 테이블 소리가 돌아왔다. 시작·설정·도움말·순자산 HUD와 [독립 검수](../agent_reviews/game-ui-landing-20261130.json)를 완료했다. 다음은 837의 Claude 18판 대조. 사람 플레이·물리 패드·청취는 별도다.

### [x] 사용자 요청 · Steam Deck과 컨트롤러

착수 — 만지는 파일: autoloads/ControllerHints.gd, scenes/{StartMenu,StoryMode,TutorialOverlay}.gd, playtests/order124/StoryChoiceM1M6Playtest.gd, tools/InputMatrixCheck.gd 및 해당 표면 검사, docs/INPUT_MATRIX.md·큐·검수 기록. 실제 엔진의 East 취소, LB/RB 탭과 R3 시간 진행, 기종 전환 안내·포커스 복원과 1280×800 입력 경로를 검증한다.

본편과 체험판에서 사용 중인 장치로 안내를 갱신한다. 가이드 양 끝에서 입력을 차단하고 닫으면 원래 버튼·선택지를 복원한다. East 취소와 LB/RB 자료실 탭, R3 시간 진행을 분리했다. 1280×800 격리 실행에서 소프트웨어 패드 두 대, 원시 버튼·축 관찰 81건과 화면 10장 [검수 완료](../agent_reviews/controller-ui-20261130.json). 물리 Steam Deck, 진동, 절전 복귀와 Steam 오버레이는 실기 확인 대기.

### [x] main CI 수리 · 사용자 우선 지시

착수 — 만지는 파일: `scenes/MainGame.gd`, `locale/ui_{ja,zh-CN,zh-TW}.json`, `autoloads/ImageRegistry.gd`, `assets/cg_acting_manifest.json`, `tools/{cg_acting_contract_check.py,Chapter5FinaleRouteCheck.gd}`, `assets/mod_asset_manifest.json`, `docs/MODDING.md`, 이 사양·큐·현재 상태·일지. 바이탈 현재값의 현지화, 계단참의 연기·해상도와 갤러리 순서, 모드 목록을 확인한다.

[PR #51의 네 실패](https://github.com/junheeleee/GangnamDream/pull/51#issuecomment-7273341177)를 로컬에서 재현했다. 바이탈 현재값은 건강·정신력의 번역 서식으로 표시한다. 홀덤 전용 계단참은 맨 왼손목·시선·난간 자세와 검수 원화 1586×992를 등록하고 모드 목록도 재생성했다. 자료실은 기존 81장과 W190 두 장의 순서를 되찾았다. 별도 타이밍 CG 여섯 장과 홀덤 그림의 제외를 검수했다. 격리 Godot 종막 검사·갤러리 변조 39건, 표면 언어 자가검사 97건, 연기·해상도·모드 검사를 통과했다. 독립 대조에서 CJK 세 언어의 바이탈 두 값·경곗값 다섯 개 표기가 이전과 일치했다. 일회성 main 통합 수리.

### [x] 계단참 인물·환경음 계약

착수 — 만지는 파일: `assets/cast_detail_manifest.json`의 윤 사장 조연 등급, `assets/scene_audio_manifest.json`의 계단참 무음과 `tools/scene_audio_contract_check.py`의 해당 CG 전용 검증, 이 사양과 큐·상태·일지. 두 실패를 각각 재현하고 제품 수정 뒤 Godot으로 전체 감사를 실행한다.

윤 사장을 B등급 장면 조연으로 등록했다. 계단참 CG는 음악·사람·계절음을 모두 끄고, 선택 뒤 테이블로 돌아갈 때 카지노 환경음이 복귀한다. 수정 전 두 검사의 실패를 재현했으며, 독립 검수에서 미등록·엑스트라 배정과 무음 계약 변조 9종을 거부했다.

`7237499`를 별도 작업 폴더에 고정해 Godot 4.6.2로 `tools/audit.sh` 전체를 실행했다. 19:27:57~20:18:15 KST, 종료 코드 0, 예외 0. 전체 감사 안에서 CAST_DETAIL·SCENE_AUDIO와 82개 스크립트 컴파일이 통과했다. 원본 로그는 `build/qa/yoon-landing-full-audit-20261130/audit.log`. 별도 번역 범위 검사(지연 장면 일본어 결과문 3개)와 본편 분량 감사(기존 36건)는 이전 출력과 일치한다.
