# 병합 뒤 홀덤·정선·매매의 활동 저장 검증

[~] PR45 병합 뒤 미발행 후보 b86a1c5를 제품 3경로만 현행에 재결속한다: scenes/MainGame.gd의 _full_story_pending_activity_save_is_valid, systems/FullStoryFlow.gd의 close_activity, tools/ManualSaveCheck.gd의 실제 홀덤·정선·매매 취소/정산 6경로 및 정상 경로 회귀. 틀린 활동으로 재시도·중복 종료를 거절하고 같은 활동의 정상 재시도는 유지. 현재 아버지 직접 진행·글자 크기 QA와 기존 종료 마커를 보존한다. 원판 반례→격리된 현행 6경로·독립 검수 후에만 반영. 공개 데모·실사용자 저장·저장 형식·Claude 보호 코드·G4 엔딩·투자 해금 로직·과거 판정은 변경하지 않는다.
