# 4년 차에 시작한 일과 마지막 장면, 패드 안내

[~] 착수 — 만지는 파일: `docs/CODEX_QUEUE.md` `docs/queue_archive/ORDER-731-FOUR.md` `CLAUDE.md` `docs/INPUT_MATRIX.md` `docs/WORK_LOG.md` `docs/CHOICE_CONSEQUENCE_SYSTEM.md` `docs/UI_ART_DIRECTION.md` `systems/AfterChoice.gd` `systems/LifeReview.gd` `systems/FourthYear.gd` `systems/FourthYear.gd.uid` `locale/fourth_year.json` `scenes/fx/YearOneReading.gd` `scenes/ui/WorkChoice.gd` `autoloads/ControllerHints.gd` `autoloads/FontKit.gd` `autoloads/PadPictures.gd` `autoloads/PadPictures.gd.uid` `tools/AfterChoiceCheck.gd` `tools/LifeReviewCheck.gd` `tools/InputMatrixCheck.gd` `tools/CoreLoopV2Check.gd` `tools/StoryPlaybackCheck.gd` `tools/ScreenshotQA.gd` `tools/ControllerSemanticCheck.gd` `tools/First30SecondsCheck.gd` `tools/MarketPadCheck.gd` `tools/audit_scope.json` `scenes/BaccaratTable.gd` `scenes/BigWheelGame.gd` `scenes/BlackjackTable.gd` `scenes/CommitmentTask.gd` `scenes/CommunicationPhone.gd` `scenes/CoreLoopPlanner.gd` `scenes/CoreLoopV2Completion.gd` `scenes/DaiSaiTable.gd` `scenes/HoldemClub.gd` `scenes/JeongseonCasino.gd` `scenes/MainGame.gd` `scenes/RaceTrack.gd` `scenes/RouletteTable.gd` `scenes/SeoulCycleBoard.gd` `scenes/SlotMachineGame.gd` `scenes/StartMenu.gd` `scenes/StoryMode.gd` `scenes/TradingFloor.gd` `scenes/TutorialOverlay.gd` `scenes/fx/DaeunAfterCredits.gd` `scenes/fx/HoldToAct.gd` `scenes/ui/DispatchBoard.gd` `scenes/ui/EveningRoom.gd` `scenes/ui/MarketChart.gd` `scenes/ui/Passbook.gd` `scenes/ui/RaceLounge.gd` `scenes/ui/RoomMenu.gd` `scenes/ui/SeoulAlley.gd` `scenes/ui/SeoulDateView.gd` `scenes/ui/SeoulFair.gd` `scenes/ui/SeoulGuide.gd` `scenes/ui/SeoulTrailView.gd` `scenes/ui/ServiceShift.gd` `scenes/ui/WorkShift.gd`

[직전 선택 화면](ORDER-731-BODY.md) · [열 가지 플레이 기록](ORDER-731-ECHO.md)

4년 차에 지금까지 해 온 일에서 고른 행동을 5년 차에 이어간다. 본편 후일담에는 실제로 마친 일만 보여 준다. 장면은 T2로 두고 기존 배경과 실제 플레이 기록을 사용한다. 관계, 경제 수치, 업적, 엔딩 판정은 그대로 둔다. 신규 원고를 따로 분리해 Claude 검수용으로 먼저 올리고 기존 번역 작업은 유지한다.

공통 본문과 선택지의 폭·시선 흐름, 게임 전반의 패드 안내를 함께 점검한다. 기종별 실제 버튼의 실루엣을 따라 그린 그림으로 표시하고, 키보드 전환과 여러 언어의 줄바꿈, 다중 포커스, 다시 불러오기와 열 가지 완주를 검증한다.

## Claude 문장 검수 인계

[검수 원고](../../locale/fourth_year.json) 97항목 · 한국어, 영어, 일본어, 간체, 번체. [기존 토요일](../../locale/after_choice.json)의 한 시간 또는 하루 선택 이후다. 원고 검토용 브랜치는 `codex/fourth-year-copy`다. 기존 번역 원장은 고치지 않았다. 검수·수락은 아직 남아 있다.

- hour/day 다음에는 그 판에서 가능한 일 두 개만 나온다. 선택한 일의 start → open → left/right → mark0/1 → again → a/b → 0/1 → end0/1 순서다. trade와 bet의 두 항목은 금액과 날짜를 실제 판에서 읽는다.
- 다은과 지연은 전화, 사진 및 메시지로만 접촉한다. 서로의 말투가 달라지는 구간과 중국어 인명, 어머니의 경상도 말씨를 우선 확인해 줘.
- 패드 전환 시 예전 영문 D-pad 문자열만 찾던 검사도 방향키 그림을 검증하도록 갱신한다.
