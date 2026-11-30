# ORDER-837 · 넓은 재측정 18판

[x] [PR #51의 18판](https://github.com/junheeleee/GangnamDream/pull/51/commits/1b730203673bb3487ace19afcd90d2ddb9bd0330) 대조. 보고 원본은 `46beebfd`에서 대표 여섯 전략의 시드 01~03을 측정했다. 이 커밋은 본편의 월별 결정 편성·가용 선택 영수증 추가(`caf1c6f`) 전이다. 다음은 PR 표와 당시 프로필 이름을 대응한 엔딩이다.

| 런 ID 접두사 | s01 | s02 | s03 |
|---|---|---|---|
| diligent | with_daeun | healthy_retirement | healthy_retirement |
| people | late_call | late_call | with_daeun |
| recovery | with_daeun | with_daeun | with_daeun |
| invest | healthy_retirement | with_daeun | late_call |
| gamble | W171 crypto_ghost | writer | healthy_retirement |
| overreach | W71 burnout | W189 burnout | W42 burnout |

- PR 보고는 18판 모두 4주 이상 연속 공백 0건, 선택지가 둘 이상 제시되지 않은 달 0개였다. 이전 집계기 `longest_gap`은 1~3주 공백도 0을 반환했다. 현행 집계기는 실제 최장 길이를 돌려준다. 종료에서도 이전 판정은 엔딩과 trace 오류를 읽었고, 현재 판정은 콘솔·엔진 종료와 원본 SHA까지 확인한다.
- 같은 원시 파일 세 개에 PR 집계기와 현재 집계기를 적용했다. 성실·회복·추격의 최장 공백은 각각 **0→3, 0→3, 0→2주**였다. 이 세 판은 양쪽 모두 결정 없는 달 0이었다. 과거 검사는 선택 버튼 수를, 현행 검사는 서로 다른 효과가 실제로 가능했다고 표시한 영수증을 센다. 위의 18판 표와 이 세 파일의 모집단은 다르다.
- PR의 몸 경고 간격은 18판 최대 8주, `gamble_s02`와 `overreach_s01~03`이 8주다. PR에는 18판 개별 원시 추적·종료 로그가 실리지 않았다. 현행 정의의 공백 최장·월별 결정·위험 경고 수치는 이 18판에서 재산출할 수 없었다. 위 표적 세 판은 별도로 보존한다. 이번 작업은 일회성 측정 대조다.

## 원시 기록 재집계 방법

`tools/full_story_policy_run.py summary --out <런 폴더>`는 다음 기준으로 각 판의 원시 기록을 다시 읽는다.

- 공백은 종료한 주 중 StoryMode 진입이 없던 연속 주수다. 1~3주도 최장값에 들어간다. 원시 표에는 쉼표도 포함한다. 기준판에서는 4주가 나오면 해당 구간이 허용된 쉼표인지 확인한다.
- 결정 없는 달은 4주를 모두 마친 달 중 실제 선택 영수증에 `offered_decision=true`가 한 번도 없었던 달이다. 요약 JSON의 `decision_free_months`가 해당 월 목록이다. 효과 표식이 없던 옛 기록은 판정 보류한다.
- 몸 경고 공백은 주를 열 때 건강·정신 중 하나가 40 미만인 상태에서 836 B3의 경고 장면 8종 중 어느 것도 보지 못한 최장 연속 주수다. 월간 위기 등 다른 경로로 같은 장면을 봐도 공백이 끊긴다.
- 실행기는 종료 코드, 격리 경로, 완료 표식, 콘솔과 엔진 로그의 오류까지 확인한다. 원본 추적 SHA-256이 일치해야 재집계에 기존 종료 검수를 연결한다. 부팅 실패도 요약에 남는다. 기준판은 확인된 판 수를 표시하고, 미측정과 0을 구분한다.
