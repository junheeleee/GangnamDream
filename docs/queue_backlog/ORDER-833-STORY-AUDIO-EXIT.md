# 이벤트 설정 검사 종료 후 남는 재생 자원

[~] 기존 W202/카페 설정 QA 종료 뒤 남는 close·paper_handle·행진곡 playback 정리. tools/StoryAudioSettingsCheck.gd 종료 처리와 tools/audit.sh 해당 검사 한 줄의 teardown_strict만 소유. 성공·실패 양쪽 기존 검사/비교·음량/언어/집중/시간·저장 격리 유지. 양성 960×600/1280×800 및 실패 음성 대조, 종료 코드/마커/로그(누수 포함)를 대조. 제품의 재생·원음·autoload·기존 게임/저장·Claude 소유 검사 고정값 변경0.
