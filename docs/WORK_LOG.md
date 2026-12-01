# WORK_LOG.md — 강남드림 작업 기록

## 2026-12-01

- 텍스트 품질 총괄 착수 (Claude, [기준·기준선](queue_backlog/CLAUDE-TEXT-QUALITY-2026-12-01.md)). 제품 사건 1,829개 기준선: 줄표 1,263(선택지 꼬리 617·결과문 407, 데모는 9·3), AI 부사 357, 해설 188. 배치 1: `arc_midgame`·`investment_events` 선택지 94개에서 의도·말투·결과를 덧붙이던 줄표 꼬리를 걷고 과거형을 현재형 행동으로, 5언어. 번역 접수 영수증 288개 갱신.

- main `aa512ba` Godot CI 수리 (Claude). ① UIStyle이 버튼 1px 테두리를 아랫선으로 바꿀 때 색을 배경에서 다시 만들어 범주 색 신호가 사라졌다(카페 카드≠휴식 카드) → 원래 색 유지. ② 스타일박스 속성마다 변경 신호가 나가 MainGame 첫 프레임 20→316ms → 신호를 묶어 박스당 한 번(약 70ms). ③ `CoreLoopV2BCheck`가 MainGame `_ready`의 벽시계 0.2초 페이드와 3프레임 경주를 했다 → MainGame 배치 직후 대기 중 전환을 멈춘다. ④ 어제 `arc_gangnam_real_estate` 수정의 번역 접수 영수증 24개 갱신(`full_body_translation_scope --self-test` 녹색). 프롤로그 두 줄 복원은 데모 보호 지문 갱신 승인 대기로 로컬 `claude/prologue-causal-lines-hold`에 보류.

- [842 D8 Claude 진행](queue_active/ORDER-842.md). 공통 종이 재질 셰이더·UIStyle 전역 적용, 선택지 번호·닫기 X·▶ 제거, 월말 영수증 매달, 분위기 곡 연속·월 2회, 정책 런 기록에 시장 상태. 창 배치(가운데 모달 → 낱장)는 사용자 시안 확인 뒤.

- [842 D8 UI 재질](queue_active/ORDER-842.md) (Claude). 사용자 결정 "버튼도 질감이 필요하다": UI `StyleBoxFlat` 245개·질감 0개 실측, DECISIONS 2026-12-01과 [UI 재질 원칙](UI_ART_DIRECTION.md#재질-원칙), Codex 배치 3 작성. D1·D2·D5 같은 조건 녹화 검토(HUD·회색 플래시·옛 확정음 0, 월말 표·장면별 곡 교체 2건 남음).

- [837 완료](queue_archive/ORDER-837.md). 성실·투자 각각 240주에서 결정 없는 달 0, 최대 연속 공백 3주. 5언어 회수 141개 검사를 통과했다.

- [본편 프롤로그를 담은 12월 맥 데모](queue_active/ORDER-829.md) `2026.12.01.1`. 서명 앱의 다섯 언어 24주 및 종료 후 이어하기를 확인했다. [매매판](queue_active/ORDER-839.md) 영어 뉴스 79건과 553개 주제를 원문 기사와 연결했다.
- [연출 배치 전체 감사](queue_active/ORDER-842.md). 첫 청구서·이름표·단일 선택 구 저장, 활동 정산표의 색 및 배포 음원 154개 고지를 바로잡았다.

- [몸이 붙잡는 선택](queue_active/ORDER-836.md). 다섯 장의 건강·집중 행동을 13개 판본에 적용했다. 5언어·임계값 양쪽·저장 복구·키보드와 패드를 확인했다. 투자·직장·창업·관계 능력 선택 7개, 20만원 체결 및 경고·회복·근로 선택이 닿는 결말 네 개도 확인했다.

- [827 목록 완료](queue_archive/ORDER-827.md). 2,140개 항목과 CI 기준 시간을 독립 대조했다. 삭제 0건.

- [첫해 리듬과 야간 근무 회수](queue_archive/ORDER-837.md). 첫 12개월 세 전략의 실제 결정과 빈 주를 다시 세고, 편의점 회수의 두 선택을 5언어·두 주차에서 재현했다.

- [엔딩·활동·악보](queue_active/ORDER-842.md) 전후 녹화. 엔딩 3종 KO/EN 12편, 활동 KO/EN 4편, 카지노와 두 첫 키스 음향 6편. [W62](queue_active/ORDER-833.md)의 네 도입을 다듬고 [활성 문서와 에셋](queue_archive/ORDER-828.md)의 원본·보관 동명이력을 대조했다.

- [단일 선택과 여섯 달 원고](queue_active/ORDER-842.md). 141건의 현재·구 저장 확인 경로를 대조하고, 6월 미반환금과 상철의 이사 비용을 유지하면서 동작을 대신 해석하던 문장을 걷었다. [매매 주문](queue_archive/ORDER-837.md)은 현금 0원 포함 5언어 20회로 입장과 첫 체결을 따로 확인했다.

- [842 공통 이야기 연출](queue_active/ORDER-842.md). main 감사 네 건의 수리를 확인하고 공통 이야기 화면에 수치 숨김, 장소 이동의 검정 페이드, 곡 이어 재생, 종이·펜 조작음을 적용했다. 한영 비교에서 2월 카페 곡 재시작 1→0회, 상철 사무실 회색 화면 6→0프레임. 3월 영수증 금액과 12초 선택 타이머를 확인했다.

## 2026-11-30

[2026-11-30 원문 보관](history/WORK_LOG_2026-11-30_day.md).

## 2026-11-29

[2026-11-29 원문 보관](history/WORK_LOG_2026-11-29_day.md).

## 이전 완료 기록

[2026-11-26 원문 보관](history/WORK_LOG_2026-11-26.md).

[2026-11-27~10-31 절](history/WORK_LOG_2026-11-28_before_g2.md), [2026-10-31 캡슐 절](history/WORK_LOG_2026-11-19_before_43.md)과 [2026-10-31 체크포인트](history/WORK_LOG_2026-10-31_order737_checkpoint.md)에 원문 보존.
원문39765B/SHA256 bb196b32a5e51c387e20fcdf3e211ec5ce2015a7d9e93d9076bf8053d0c53f35.
[2026-11-25 원문 보관](history/WORK_LOG_2026-11-25.md).
[2026-11-24 원문 보관](history/WORK_LOG_2026-11-24.md).
[2026-11-23 이전 원문·SHA 보관](history/WORK_LOG_2026-11-29_pre_w190_ci.md).
