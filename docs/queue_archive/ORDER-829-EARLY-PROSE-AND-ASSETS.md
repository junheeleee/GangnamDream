# 체험판 6월 두 연락·월말 자산·마지막 페이지의 수리 기록

### [x] P1a · 6월 두 연락의 사실과 선택 체감

`v2_dirty_trace_initial_call`·`v2_dirty_recruiter_week24`의 설명과 두 결과만 소유한다.
`content/events{,_en}/core_loop_v2_events.json` 및 `content/events_{ja,zh-CN,zh-TW}/story_demo_events.json`.
정본 1월 200만 원 수령, 2월 반환 150만/미반환 50만·별개 세 세트/300만을 구분한다.
행정 부정문을 통화·휴식 시간의 손실과 남긴 증거 차이로 대체한다. 신규 범죄 판정·
현금 차감·선택 키·패키지 변경0. 기존 M6 경로 및 5언어 감사/실제 표시 확인. 다음 P1b가
동적 결말의 위시리스트 동기, 한 가지를 고르는 규칙, 상철 메모와 B의 비용을 마감한다.

`fee80c2`: 5개 언어 30문구. 정확 소스 격리에서 StoryChoiceM1M6·5언어·CoreLoopV2E
3개 통과(표준 오류 0). 비응답/증거 보존이 식사와 시간을 각각 끊는다. 효과나 새 송금 없음.
새 RC/실화면/사람 평가는 별도.

### [x] P3 · 월말 화면의 30억 진척

격리 KO/EN 12컷에서 1~5월 전환과 6월 회고에 순자산·남은 목표액이 모두 없음을 확인.
`playtests/order124/StoryChoiceM1M6Playtest.gd` 두 월말 표시와 KO/EN/JA/간체/번체 1줄,
정확 키 검사/실화면 fixture의 해당 범위만. 순자산은 실제 GameState 값을 읽고 30억까지
남은 값을 원 단위로 표시한다. 현금/시간/경제/저장/8.31 역사본 보존. P1 작업과 사전 충돌0.

`b4c57f3`: 5언어 × 월말/회고 6개 × 1280×800·960×600 = 격리 실렌더 60장.
엔진 정산 30건의 순자산·목표액을 상태값과 대조했다. 새 RC의 시각 확인은 별도.

### [x] P1b · 금요일 선택과 마지막 페이지

`v2_demo_first_bill`의 설명과 지출 대조 선택·결과(소스 5 / 체험판 2), `v2_demo_first_bill_ledger`
제목·진행 동작·결과만 `content/events{,_en}/core_loop_v2_events.json` 및
`content/events_{ja,zh-CN,zh-TW}/story_demo_events.json`에서 수정한다. 체험판이 덮는
인트로는 `playtests/order124/StoryChoiceM1M6Playtest.gd`와 `locale/ui_{ja,zh-CN,zh-TW}.json`의
기존 키를 맞춘다. 같은 책상·휴대폰·수첩, 실제 작성 문단의 기존 펜 음향을 유지한다.
마지막에는 30억 목표와 강남 매물을 한 자리에 놓고 문의 직전에서 자른다. 실제 문의·
계약·새 결과는 없으며 어느 분기에도 명함·메모지의 소지를 가정하지 않는다.
다음 월요일, 잔액, 사람과의 약속, 이미 일어난 통장 사건·W24 영수증과 선택 효과는 보존.
legacy의 `content/meta/demo_core_loop_v2.json` 두 수요일 연락의 `trace_copy` 독자도
같은 물건/사실로 동기화한다. 이전 문구를 글자 단위로 고정하던 V2 검사만 새 두 제목과
선택 문장의 정확 일치로 바꾼다. 기존 시간·효과·토큰·렌더 계약은 보존. 8.31 ZIP/PCK 및 역사 자체 검사 불변.

`f469d93`+`a5029fc`: 독립 5언어·원문 검수, StoryChoiceM1M6·5언어 엔진·CoreLoopV2E 통과
(최종 오류0). 기존 독자 거절 EN 1문구는 정확 결과로 수리 후 재검했다. 새 RC와 5언어
종막 실화면은 남음: 기존 ScreenshotQA의 구 V2 종막 선행 검사에는 CN/TW 전용 기대가 없다.

### [x] P6A · 상철 첫 만남의 4월과 세 번의 실내 정적

공개 M04가 읽는 `arc_sangchul_01_meet`의 기본·정석·비정석 설명을 KO/EN/JA/
간체/번체 모두 4월로 맞춘다. valid full-run은 현재처럼 날짜 접두만 제거하고,
공개 체험판·read-only·preview·손상 owner는 4월 원문을 그대로 읽는다. 보증금·월세·
관리비·`{name}`·선택·효과·플래그·명함·핵심 대사는 바꾸지 않는다.

같은 실내 체인의 감각 반복은 `arc_sangchul_01_meet` 기본 설명에서 벽시계만,
`arc_sangchul_01_coffee`에서 실제 종이컵 소리와 두 문답의 자연스러운 말투,
`arc_sangchul_01_answer`에서 젖은 도로의 타이어 소리 정확 1회로 분리한다.
`arc_sangchul_01_measure`와 선택·결과 원문은 수정하지 않는다. 사건 ID·토폴로지·
수치·상태·배경·초상·오디오는 불변이다.

만지는 파일은 `content/events/arc_events.json`, `content/events_en/arc_events.json`,
`content/events_ja/story_demo_events.json`, `content/events_zh-CN/story_demo_events.json`,
`content/events_zh-TW/story_demo_events.json`, `scenes/StoryMode.gd`,
`tools/ManualSaveCheck.gd`, `tools/english_hangul_audit.py`, 이 사양,
`docs/WORK_LOG.md`, `CLAUDE.md`뿐이다. 날짜 투영의 기존 exact 제외·저장 검사를
약화하지 않고 새 접두와 세 감각 소유를 5언어에서 직접 확인한다. 역사 ORDER-543,
8.31 ZIP/PCK, `project.godot`, P6B/P6C, 새 RC와 사람 판정은 건드리지 않는다.

선언 `542358e5` 뒤 제품 `602b839b`에서 5언어 × 기본·정석·비정석 15잎을 4월로
바꾸고 full-run의 정확 접두 제거를 함께 옮겼다. 기본 만남은 벽시계, 커피는 종이컵
밑면, 대답은 기존 젖은 타이어 1회만 소유한다. 기준 `e9ac5fc` 구조 대조에서 언어별
변경은 meet 설명 3필드와 coffee 설명 1필드뿐이며 meet 선택과 answer 사건 전체,
measure·ID·효과·플래그·배경·초상·오디오는 동일하다.

최종 제품 바이트에서 JSON5, 공개5언어 14사건/100잎/123 UI, EN 한글 self-test41와
실제 EN/coverage, i18n·다국어·기본 정적 감사를 통과했다. 격리 Godot 4.6.2는
CompileCheck 69 exact marker 1, Manual 정상 15잎/5언어와 v4 기록 5, demo/V2
원문 유지 marker 각1, 두 stream 모두 engine/script/parse 오류0이다. 넓은
`demo_localization_scope --self-test`는 손대지 않은 `e9ac5fc`에서도 옛 전체본문 pin
6건이 실패하므로 이번 통과로 세거나 미선언 도구를 고치지 않았다. 실제 M04 화면·
원어민·사람·새 RC·출시는 여전히 별도다.

### [x] P6c · 재혁의 재회, 내무반의 11년과 제대 뒤 10년

`arc_jaehyuk_01_reunion`의 제목·기본/정석/비정석 설명·선택1 결과만 5언어에서
정합한다. 처음 같은 내무반에 있던 때(22세)는 지금(민준 33세)보다 11년 전이고,
제대 뒤 끊긴 연락의 10년은 그대로다. 포장마차에서 예전 습관이 드러나는 작은 행동을
보여 주되 투자 권유·의혹의 확정·재회 이후의 새 사실은 보태지 않는다.
`content/events{,_en}/arc_events.json`, `content/events_{ja,zh-CN,zh-TW}/story_demo_events.json`,
`tools/full_body_translation_scope.py`의 기존 8잎 봉인과 이 사양만 소유한다.
사건 ID·분기·선택문·효과·사진 유물·시각·음향·8.31 역사본·기존 수용 원장은 유지한다.
`dd3c62d`: 언어별 다섯 문구, 원래 여덟 잎의 보호 지문만 재결속. 5언어 엔진
30정산과 데모 감사 통과. 광역 원장 기존 오류 48건은 같은 비교에서 증가0.

### [x] P2 · 단일 진행 연출

M02 거절 결과, M04 상철 두 연결부, M06 수첩의 단일 동작은 가짜 선택 레일 대신
마지막 문단의 진행 입력으로 연결한다. 실제 `StoryMode`를 구동하는
`tools/StoryChoiceM1M6Check.gd`에서 네 사건의 선택 레일·버튼0과 기존 동작/효과를 확인한다.
새 플래그·수치·추가 선택0. 실제 버튼이 열릴 때만 exact 원인을 수리한다.
KO/EN 앞 세 장면의 진행 표시와 M06 실제 진행→결과를 엔진으로 검증(버튼0·M06 효과/새
수용 기록0). 기존 3장면의 효과/분기는 별도 수용 계약 그대로. 제품 코드 변경0.

### [x] P5 · 3월 계산대에서 계좌의 이름 한 번

`arc_daeun_01_meet.description`의 카드 행동에만 1월 문자의 짧은 메아리를 넣는다.
최초 제안은 어느 분기든 읽은 사실. 현재 결제 카드가 이전에 넘기거나 해지한 것이라고
단정하지 않는다. 점원은 이 생각을 모르며 할인·첫 만남·선택·효과는 그대로다.
`content/events{,_en}/arc_daeun.json`와 JA/간체/번체의 `story_demo_events.json` 각 한 잎.
5언어 독립 검수와 기존 분기·저장·읽기 엔진, 서사·EN·데모 번역 감사 통과. 새 장면/상태0.

### [x] P4 · 6월, 거절한 사람의 이름

기존 6월 선택 직전, clean의 M01 거절과 M02 야간 두 자리를 받았다는 정확 수용
기록이 있을 때만 반장의 문자를 한 번 보여 준다. 급한 빈자리 외에 다음 교대 명단에
이름을 넣어 주겠다는 신뢰이며 새 임금·근무 확정·답장·플래그·관계 수치0.
반장은 1월 범죄 제안을 모른다. KO/EN 컨트롤러와 JA/간체/번체 UI 1줄,
데모 검사 키 수·clean/두 B 분기·옛 저장/중복 읽기 경계를 같은 변경에서 확인한다.
5언어 독립 검수, 정확 경로 엔진 검사 통과. clean 1회, 두 B·M02 수용 누락·
이전 문맥 없는 저장0. 언어 전환 뒤에도 같은 장면이며 새 소득/기록/근무0.
