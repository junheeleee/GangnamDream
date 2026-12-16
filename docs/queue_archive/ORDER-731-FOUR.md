# 4년 차의 토요일과 후일담, 기기별 조작 안내

[x] 완료 — 만진 파일: `CLAUDE.md` `autoloads/ControllerHints.gd` `autoloads/FontKit.gd` `autoloads/PadPictures.gd` `autoloads/PadPictures.gd.uid` `docs/CHOICE_CONSEQUENCE_SYSTEM.md` `docs/CODEX_QUEUE.md` `docs/INPUT_MATRIX.md` `docs/UI_ART_DIRECTION.md` `docs/WORK_LOG.md` `docs/queue_archive/ORDER-731-FOUR.md` `locale/fourth_year.json` `scenes/BaccaratTable.gd` `scenes/BigWheelGame.gd` `scenes/BlackjackTable.gd` `scenes/CommitmentTask.gd` `scenes/CommunicationPhone.gd` `scenes/CoreLoopPlanner.gd` `scenes/CoreLoopV2Completion.gd` `scenes/DaiSaiTable.gd` `scenes/HoldemClub.gd` `scenes/JeongseonCasino.gd` `scenes/MainGame.gd` `scenes/RaceTrack.gd` `scenes/RouletteTable.gd` `scenes/SeoulCycleBoard.gd` `scenes/SlotMachineGame.gd` `scenes/StartMenu.gd` `scenes/StoryMode.gd` `scenes/TradingFloor.gd` `scenes/TutorialOverlay.gd` `scenes/fx/YearOneReading.gd` `scenes/ui/MarketChart.gd` `scenes/ui/Passbook.gd` `scenes/ui/RaceLounge.gd` `scenes/ui/WorkChoice.gd` `scenes/ui/WorkShift.gd` `systems/AfterChoice.gd` `systems/FourthYear.gd` `systems/FourthYear.gd.uid` `systems/LifeReview.gd` `tools/AfterChoiceCheck.gd` `tools/ControllerSemanticCheck.gd` `tools/CoreLoopV2Check.gd` `tools/First30SecondsCheck.gd` `tools/InputMatrixCheck.gd` `tools/LifeReviewCheck.gd` `tools/MarketPadCheck.gd` `tools/ScreenshotQA.gd` `tools/StoryPlaybackCheck.gd` `tools/audit_scope.json`

[직전 선택 화면](ORDER-731-BODY.md) · [열 가지 플레이 기록](ORDER-731-ECHO.md)

4년 차에 지금까지 해 온 일에서 고른 행동을 5년 차에 이어간다. 본편 후일담에는 실제로 마친 일만 보여 준다. 장면은 T2로 두고 기존 배경과 실제 플레이 기록을 사용한다. 관계, 경제 수치, 업적, 엔딩 판정은 그대로 둔다. 신규 원고를 따로 분리해 Claude 검수용으로 먼저 올리고 기존 번역 작업은 유지한다.

공통 본문과 선택지의 폭·시선 흐름, 게임 전반의 패드 안내를 함께 점검한다. 기종별 실제 버튼의 실루엣을 따라 그린 그림으로 표시하고, 키보드 전환과 여러 언어의 줄바꿈, 다중 포커스, 다시 불러오기와 열 가지 완주를 검증한다.

## Claude 문장 검수 인계

[검수 원고](../../locale/fourth_year.json) 97항목 · 한국어, 영어, 일본어, 간체, 번체. [기존 토요일](../../locale/after_choice.json)의 한 시간 또는 하루 선택 이후다. 원고 검토용 브랜치는 `codex/fourth-year-copy`다. 기존 번역 원장은 고치지 않았다. 검수·수락은 아직 남아 있다.

- hour/day 다음에는 그 판에서 가능한 일 두 개만 나온다. 선택한 일의 start → open → left/right → mark0/1 → again → a/b → 0/1 → end0/1 순서다. trade와 bet의 두 항목은 금액과 날짜를 실제 판에서 읽는다.
- 다은과 지연은 전화, 사진 및 메시지로만 접촉한다. 서로의 말투가 달라지는 구간과 중국어 인명, 어머니의 경상도 말씨를 우선 확인해 줘.
- 패드 전환 시 예전 영문 D-pad 문자열만 찾던 검사도 방향키 그림을 검증하도록 갱신한다.

## 데모를 마친 열 판에서 달라진 것

Godot 4.6.2로 지난 비교의 데모 저장 10개를 불러와 키보드 자동 입력으로 49주부터 240주까지 진행했다. 도박 두 유형은 10주에 일자리를 수락한 저장을 썼다. 10판에서 각각 192주를 마치고 6쪽을 모두 읽었다. 240주 시작 시점의 현금, 총자산, 체력과 멘탈, 최종 엔딩 ID는 직전 비교와 10판 모두 같았다.

| 유형 | 163주에 시작한 일 | 5년 차에 다시 선택한 뒤 후일담에 나온 것 | 추정 분 |
|---|---|---|---:|
| 직장과 저축 | 후배의 첫 업무 | 추천서 | 237.9 |
| 인간관계 | 엄마에게 계란찜 배우기 | 휴대폰 배경의 냄비 | 258.9 |
| 다은과의 연애 | 부엌 그리기 | 겹쳐 그린 싱크대 | 259.2 |
| 지연과의 연애 | 부산에 있는 지연과 통화하며 길 알려 주기 | 초시계에 찍힌 시간 두 개 | 254.4 |
| 무리한 선택 | 후배의 첫 업무 | 첫 수업 준비 | 245.6 |
| 회복 | 엄마에게 계란찜 배우기 | 엄마가 보낸 영상 | 250.1 |
| 매매 반복 | 지난 매도 두 건 비교 | 시간을 먼저 적은 새 노트 | 243.8 |
| 과열 추적 | 후배의 첫 업무 | 첫 수업 준비 | 237.1 |
| 도박 숙련 | 정산 날짜 찾기 | 열한 시에 온 연락 | 265.8 |
| 손실 추격 | 정산 날짜 찾기 | 잠들어도 된다는 문자 | 231.2 |

- 새 선택은 각 판에서 4년 차 두 번, 5년 차 한 번이다. 후일담 화면에 실제로 표시된 문장을 대조했다. 7갈래 중 혼자 영화를 보는 갈래는 열 판에서 자연 선택되지 않았다. 일곱 갈래의 두 답, 구 저장, 전 연인, 재입사와 중복 입력은 별도로 검사했다. 저장 뒤 0과 1이 소수형으로 읽힐 때 후속 장면이 사라지는 문제를 고쳤다.
- 같은 한국어 분량 계산법으로 분당 500자에 결정당 6초를 더했다. 데모와 미니게임을 빼면 중앙값은 246.4분에서 247.9분으로 늘었다. 4~6시간 7판, 4시간 미만 3판이다. 사람의 독서 속도나 몰입도는 측정하지 않았다.
- 45쌍에서 같은 주에 같은 줄을 본 글자 수의 겹침 중앙값은 4년 차 69.4%, 5년 차 57.1%였다. 4년 차는 이전과 같고 투자 두 유형만 따로 보면 84.1%에서 83.2%가 됐다. 후배를 가르치는 같은 결말이 두 판에서 나왔다. 다음 원고는 이 두 판의 직장 경험과 가르치는 내용부터 구분할 필요가 있다.

## 화면과 조작

- 본문과 선택지를 한 폭으로 정리했다. 그림을 별도 버튼으로 만들지 않고 글줄에 들어가는 원화로 그렸다. 기종별 버튼과 키캡, 마우스 왼쪽 버튼 및 휠을 확인했다. 오른쪽 클릭을 안내하는 동작은 추가하지 않았다. 키보드로 대화할 때의 기존 번역 두 건은 유지하고 안내를 표시할 때만 기호를 바꾼다.
- 일곱 갈래 × 두 단계 × 다섯 언어 × 일곱 입력 표시 × 두 해상도(1280×800, 960×600)로 980개 배치를 그렸다. 선택지 사이와 본문 간의 겹침, 화면 밖으로 나간 버튼, 확인 그림의 누락과 중복은 없었다. 한국어 시장·테이블 조작 검사 388건도 통과했다.
- 실제 연결된 DualSense의 명칭과 기기 번호, 화면 전환을 확인했다. 다른 기종은 이름과 입력을 주입해 확인했다. UMPC 실물과 Steam Input을 거친 사용자별 재지정은 미검증이다. [Steam의 게임별 버튼 그림 사례](https://partner.steamgames.com/doc/features/steam_controller/steam_input_gamepad_emulation_bestpractices), [ROG Ally 모드](https://rog.asus.com/us/support/faq/1050220/), [Legion Go 모드](https://download.lenovo.com/pccbbs/pubs/legion_go_8/user_guide/en/index.html)를 참고했다.
- 변경 범위에 해당하는 검사 160개를 작업 단계별로 실행했다. 데모 안내 두 건을 그림으로 바꾸며 발생했던 번역 목록 수 불일치는 기존 문구를 복구하고 출력 직전에 그림을 넣도록 고쳤다. 번역 검사 275개와 관련 검사를 재실행했다. 마지막 시점의 전체 CI 결과는 별도로 확인한다.

## 같은 달에 같은 종목을 사면 되는가

별도 실험이다. 투자 규칙은 바꾸지 않았다. 본편의 새 게임 초기화, 뉴스 생성과 월별 가격 계산을 같은 조건으로 400회 × 60개월 실행했다. 생활비와 스토리의 추가 충격을 섞지 않았다. 14종목 모두 종목별로 400개의 서로 다른 종가 경로가 나왔다. 대조군으로 난수를 똑같이 지정한 두 판에서는 60개월 모두 일치했다.

두 판을 한 쌍으로 묶고 첫 판의 월별 상승률 1위 종목을 다음 판 같은 달에 매수한다고 가정했다. 13~60개월, 200쌍, 9,600번의 한 달 보유를 비교했다. 건당 100만 원에 매수 0.3%, 매도 0.5%, 해당 종목의 월 배당과 원 단위 반올림을 적용했다. 각 달의 투자금은 따로 계산했다. 계좌 전체의 5년 복리 수익률이나 실제 해금 시점을 재현하는 실험은 아니다.

| 비교 | 첫 판 1위가 다음 판도 1위 | 복사한 거래의 흑자 비율 | 무작위 선택의 흑자 비율 |
|---|---:|---:|---:|
| 처음 열리는 4종목 | 26.20% | 51.85% | 51.92% |
| 차트가 있는 14종목을 모두 허용 | 17.90% | 50.38% | 50.23% |

- 기본 4종목에서 복사한 거래의 평균 손익은 +846원, 무작위는 +643원이었다. 같은 종목 비중을 유지하면서 거래한 달만 뒤섞은 모든 대응의 기대값과 비교하면 차이는 +641원이다. 200쌍별 차이로 구한 약 95% 구간은 −13~+1,295원이다. 달력을 외우는 이점이 뚜렷하지 않았다.
- 전체 14종목에서는 지난 판 1위의 33.4%가 밈 코인이었다. 매매 월만 섞어도 1위 일치율은 17.55%다. 따라 산 거래의 평균은 +30,458원, 달만 섞은 평균은 +28,445원이었다. 변동이 큰 종목에 많이 노출되는 효과와 날짜를 맞히는 효과는 구분해야 한다.
- 현재 판의 코스피 ETF는 지난달 올랐을 때 다음 달에도 오른 비율이 63.1%, 내렸을 때 47.8%였다. 비용을 빼기 전 등락 방향이다. 게임 안에서 추세를 관찰할 이유가 있다.
- 첫 공시의 금리와 소비 지표는 추가 100회에서 같은 값이었다. 환율은 두 종류였다. 발행 호수와 초기 두 종목의 가격을 사용하는 영향이다. 같은 저장의 지난 삼성전자 일봉 1,200개를 20건에서 복원했을 때 종가(소수점 둘째 자리)와 거래량은 같았다. 반면 12개월이 끝난 같은 상태를 100회 복원해 다음 달을 정산하니 삼성전자 종가는 원 단위로 99종이었다. 실제 게임이 해당 저장으로 매번 돌아가도록 허용하는지와 별개로, 앞으로 계산할 시세는 고정되지 않는다.
- 후속 검토 대상은 새 게임마다 시장 전용 난수 상태를 따로 만들고 저장에 포함하는 방식이다. 적용 전에 기존 저장과 두 번째 달 이후에 공개 정보가 쓰이는 순서를 대조한다.

승격: [입력 기기 기준](../INPUT_MATRIX.md#controller-pictures), [화면 구성](../UI_ART_DIRECTION.md), [약속을 이어 가는 조건](../CHOICE_CONSEQUENCE_SYSTEM.md).

### Claude 문장 검수 결과 (2026-12-16)

- 지연의 말투: 이 토요일은 서울 개찰구 재회 전후 어느 쪽이든 열린다(`_busan_call`이 `SEOUL in [-1,0]`). 그런데 원고는 한 줄이라 존댓말(“가 봐요”, “그쪽”)과 반말(“그럼 나도 한 바퀴 더.”, 민준의 “다 왔어”)이 섞여 있었다. 말투가 드러나는 지연·민준의 직접 발화를 간접화법이나 메신저 단어(‘도착?’, ‘사 먹은 시간도 포함?’)로 바꿔 두 상태 모두에서 맞게 했다. 5언어 모두 같은 방식이다. 회수 고리는 ‘도착?’(again) → 민준의 녹음 속 “도착.”(end0)이다.
- 다은: 존댓말 일관 규칙에 맞춰 반말 꼬리 세 곳(“~것 같은데”, “이건 발판.”, “전화기 자꾸 빠져.”)을 고쳤다. 일본어도 です・ます로 맞췄다.
- 전화·사진으로만 만나는 조건: 다은이 그린 발판이 민준의 종이에 있던 문장(daeun_end0)을 “다은의 사진을 보고 옮겨 그린 발판”으로, 지연이 ‘통화 목록’에서 한 말을 보여 주던 문장(jiyeon_again)을 ‘대화창 캡처’로 고쳤다.
- 번역이 한국어와 어긋난 곳: day(“저녁엔 뭘 할까”가 4언어에서 “하고 싶은 일이 하나 있었다”), trade_open(원문에 없는 “오늘 밤”), solo_mark0(한국어만 다른 장면이라 한국어를 번역 쪽 장면으로 맞춤).
- 어머니의 경상도 말씨는 대체로 자연스러웠다. mother_end0의 “당황했을꼬 싶어서”만 “허둥댔을까 싶어가”로 고쳤다.
- 이 파일은 번역 원장(full_game_localization) 수집 대상이 아니어서 수락할 영수증이 없다. AfterChoiceCheck·LifeReviewCheck 통과.

