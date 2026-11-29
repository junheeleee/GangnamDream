# W134 기사와 W143 컨설턴트

실제 엔진에서 확인한 범위 추가: W133 사용 거래의 +10 예약이 W143에 도착하면 W145 보충편성 하한 때문에 폐기됐다. `autoloads/EventManager.gd`와 `scenes/MainGame.gd`의 만기 예약 조회 및 기존 `tools/EventDirectorCheck.gd`를 한정 수리한다. 출처 선택·예약 +10/기존 W145 보충편성·다른 예약은 보존. 기사 수정에 따라 `content/meta/release_content_inventory.json` 범죄 원문 지문과 재생성 `docs/CONTENT_RATING_INVENTORY.md`만 동기화한다. 후보·강도·설문·동결 데모는 바꾸지 않는다.

[~] 2026-11-29 W133 후속. W134 `arc_sangchul_year3{,_father_passed}`에서 실제 신고한 경로만 신고와 입건 기사를 잇는다. 입건을 유죄로 쓰지 않는다. W143 `callback_used_sangchul_after_echo`는 거래를 이어 온 컨설턴트가 보낸 다음 제안이지 상철의 새 소개나 확인되지 않은 세 번째 거래가 아니다. 현금/지연/플래그/기본 기사/부친 생사별 선택 고정.

범위: `content/events{,_en,_ja,_zh-CN,_zh-TW}/{arc_year3_drama,callback_events_55}.json`의 W134 신고 본문 두 값과 W143 본문·선택/결과, 공식 CJK 수용 원장. 검증: W132 네 판단 및 조용한 결별/묻기와 생사, W133 세 선택·지연/일반 W143 시점, 5언어·데모 보호·구 결과 독립 대조. 기존 재고·다른 연차·Claude 시스템 불변.
