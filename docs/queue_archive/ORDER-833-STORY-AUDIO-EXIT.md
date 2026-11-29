# 이벤트 설정 검사 종료 후 남는 재생 자원

[x] 기존 W202/카페 설정 QA 종료 뒤 남는 close·paper_handle·행진곡 playback 정리. tools/StoryAudioSettingsCheck.gd 종료 처리와 tools/audit.sh 해당 검사 한 줄의 teardown_strict만 소유. 성공·실패 양쪽 기존 검사/비교·음량/언어/집중/시간·저장 격리 유지. 양성 960×600/1280×800 및 실패 음성 대조, 종료 코드/마커/로그(누수 포함)를 대조. 제품의 재생·원음·autoload·기존 게임/저장·Claude 소유 검사 고정값 변경0.

qa157: 동결 검사 SHA256 5dd34aea9580f00932917aaac86b82d862906451e558492bb10ad08a49b6c644. 기능 단언/실패 43곳 원문 보존. 기존 3자원 종료 누수→960×600@240·1280×800@60 각각 exit0·정확한 OK 1·stderr/엔진/종료경고0. 마지막 EN 결과 전환의 임시 상태 변조는 원래 FAIL 1·exit1·OK0·추가 오류0. /private/tmp/settings-exit.6xjjZ3Pm/{small,large,negative}.log. 격리 컴파일 78 및 영향 검사 11개 통과. 제품 음향·실사용 저장·사람 청취 별도. 일회성.
