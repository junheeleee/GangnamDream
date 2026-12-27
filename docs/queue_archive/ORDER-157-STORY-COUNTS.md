# ORDER-157 · 본편에서 관측한 수량 경고

## [~] 검사 범위

2026-12-27. 18판 표본에서 남은 19건을 한국어 원문과 대조한다. 일본어 한자 수사와 중국어의 원화·알림·경마 표현을 해당 문맥 안에서만 비교한다. 금액과 시간, 순위, 마번이 달라질 때는 계속 경고해야 한다. 게임에 나가는 문장과 수용 기록, 등급 원장, 기존 판정 기준은 바꾸지 않는다.

이번 범위는 이 문서와 docs/CODEX_QUEUE.md, docs/WORK_LOG.md, tools/full_game_localization.py, tools/full_game_localization_self_test.py, tools/zh_translation_audit.py다.

### 추가 범위

남은 경고 두 줄의 같은 선택지가 아버지 별세 경로에도 있다. 일본어와 중국어 두 표기의 결과와 회상에는 이미 한국 돈임을 밝히고 있다. 두 경로의 선택지에도 통화만 맞춘다. 처음 범위에서 제외했던 content/events_ja, content/events_zh-CN, content/events_zh-TW 아래의 arc_midgame.json 세 파일, content/meta/full_game_localization.json의 해당 여섯 칸을 추가한다. 숫자 검사 수정과 본문 수정은 분리한다. 한국어 및 영어, 조건과 선택 효과, 회상의 내용은 유지한다.

### 순자산 경계 검사

두 장면을 불러와 보니 tools/FirstWinFactCheck.gd가 원룸 보증금을 빼지 않은 현금을 준비했다. 원룸은 모든 자산 경계에서 기준보다 500만 원이 많았다. 또 아버지 생존·별세에 따라 아이스크림을 먹은 뒤의 행동이 다른데 두 문장 전체가 똑같아야 통과했다. 이 검사 파일을 추가한다. 각 언어 원문과 실제 표시 내용은 각각 대조하고, 두 갈래에 공통인 결제·귀가·다음 목표와 실제 순자산, 재등장을 검사한다. 제품의 자산 계산은 유지한다. 마감 시 CLAUDE.md의 현재 상태 한 줄도 갱신한다.
