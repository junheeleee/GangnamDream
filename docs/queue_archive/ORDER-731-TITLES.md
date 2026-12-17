# 칭호와 사진첩

[x] 2026-12-17 구현 및 검증. 사진첩은 장면 감상, 칭호는 회차별 획득과 대표 표시를 맡는다. 50종과 기존 보너스, 결말 판정, 연습 분리를 유지한다. 5언어, 저장 복원, 패드와 키보드, 엔딩 6쪽을 확인했다.

만지는 파일은 autoloads/MetaProgression.gd, 필요시 GameState.gd 및 SaveManager.gd, scenes/MainGame.gd, StartMenu.gd, StoryMode.gd의 저장 창 제목, scenes/ui/RoomMenu.gd, EveningRoom.gd, 필요시 옷장 장식, 새 칭호 도감과 휘장 모듈·uid, locale/ 칭호 표기, tools/ScreenshotQA.gd 및 관련 검사·audit_scope.json과 작업 기록이다. 새 원고가 필요한 변경은 codex/ 브랜치에서 검수한다.

검사에서 발견한 번역 위치 변경도 함께 반영한다. content/meta/demo_localization_scope.json에서 칭호 분야 두 건의 호출 위치를 옮기고, tools/ja_translation_pipeline.py에 폐기한 표기만 명시한다. 이미 번역된 칭호 본문은 유지한다.

## 구현 결과와 Claude 문구 검수

게임 변경은 [검수 브랜치](https://github.com/junheeleee/GangnamDream/commit/bf914f35b98a1dcdeca263df1001ecf57ea47c0d)에 있다. `codex/titles-731`의 `locale/title_book.json` 38개 항목을 5언어로 확인한 뒤 병합한다. 처음 얻은 시기, 대표 지정과 해제, 월계수 핀, 11개 생활 목표의 힌트를 확인해 주세요. 특히 직업과 생활 방식의 분류, 잠긴 칭호에서 결말을 먼저 밝히지 않는지 살펴봐 주세요.

- 사진첩의 장면과 사진은 그대로 둔다. 시작 화면 기록, 내 방, 엔딩 여섯 번째 페이지에서 같은 도감을 연다. 10개 분야별 문양 50종을 한 번에 다섯 개씩 보여 준다. 미획득 중 39종은 이름과 조건을 감춘다. 다음 시작 보너스는 기존 계산을 쓴다.
- 대표 칭호는 이 기기의 프로필을 따라가며 방과 저장 창에 표시한다. 서로 다른 칭호 다섯 개를 모으면 옷장 배지 탭에서 월계수 핀을 쓸 수 있다. 옷장 완성도와 돈에 더하지 않는다.
- 기존 저장 형식과 슬롯별 회차 구분을 유지한다. 본편 달력과 월말 활동 저장이 성공하면 칭호 획득 주를 기록한다. 이번 회차 목록은 현재 주까지 처음 얻은 것만 표시한다. 옛 기록에 날짜가 없으면 보유 상태만 표시한다.

## 확인한 범위

- 별도 저장 공간에서 Godot 실제 화면으로 세 진입점과 포커스 복귀, 마우스에서 패드로 전환, 어깨 버튼과 트리거, 키보드와 힌트, 대표 해제와 재지정, 배지 착용과 재로드를 확인했다. 1280×800 한국어와 960×600 영어 화면을 캡처했다. 960×600에서 5언어 50종씩 250건의 상세 영역을 검사했다. `ScreenshotQA --qa=title-en`에 잠긴 이름과 힌트 누출 및 프로필 변경 검사를 추가했다.
- 카지노 여섯 게임의 플레이 기록 함수를 연습과 본편에서 각각 20회씩 호출했다. 연습 칭호 0개, 본편 6개였다. 같은 칭호의 중복 보너스, 새 회차와 이전 슬롯 복원, 과거 주차 필터를 확인했다. 첫 시험은 화면 준비 뒤 새 게임을 시작해 본편 진입 조건을 충족하지 못했다. 새 게임을 먼저 시작하고 본편을 초기화한 뒤 달력 저장과 재로드를 재검증했다.
- 컴파일, 수동 저장, 입력, 자금, 방, 엔딩, 번역 표적 검사를 통과했다. 전체 CI, 실물 패드와 전체 5년 사람 플레이 결과는 포함하지 않는다. 다음은 문구 검수가 끝난 브랜치와 통합 후 같은 프로필에서 새 게임을 시작해 도감과 사진첩을 차례로 확인한다.

## 칭호 획득 연출과 단계별 보상

[~] 2026-12-17 착수. 사용자가 요청한 다음 묶음으로 10·25·50종 보상과 획득 연출을 만든다. 첫 5종 보상, 기존 칭호와 보유 기록을 유지하고 본편에서 얻을 수 있는지 확인한다. C1 엔딩과 C3 조작에서 독서와 포커스를 보호한다.

만지는 파일은 검수 브랜치의 autoloads/MetaProgression.gd, 필요시 GameState.gd, scenes/MainGame.gd, scenes/ui/TitleBook.gd, TitleSeal.gd, EveningInsignia.gd, EveningRoom.gd, RoomMenu.gd, 월말·자유시간의 진입부와 새 획득 연출 모듈, systems/EveningFashion.gd, EveningKeepsakes.gd, locale/title_book.json, 관련 tools/ 검사와 uid, 작업 기록이다. 새 5언어 문구는 앞선 도감과 함께 검수한다.

본편 기록과 기존 조건을 대조한 뒤 systems/TitleEvidence.gd, scenes/ui/TitleAward.gd, scenes/ui/JanuaryReceipt.gd, scenes/ui/FreeActivities.gd를 명시한다. 취업·서울 산책·연락·체결·도박과 결말의 확정 내역을 읽고 승진 때 초기화되는 근속 수치와 예전 시작 테마의 누락을 보완한다. 주식은 같은 방문에서 매수 뒤 매도한 같은 종목이 있는 달만 기록한다.
