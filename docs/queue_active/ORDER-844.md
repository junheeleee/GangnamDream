# ORDER-844 — 본편 토대: 체험판 장치를 60개월 문법으로

#### [ ] ORDER-844 · C6 · 본편 토대

사용자 지시 2026-12-01: "너는 틀만 잡으면서 일단 게임 전체 토대를 다져". 결정: [DECISIONS 2026-12-01](../DECISIONS.md).

설계·판정: Claude(이 문서). 구현·데이터·자산·빌드: Codex.
선행: [843 Codex 지시 0](ORDER-843.md)(PR #62 회귀 3건 수리·병합). 그 뒤 이 오더가 843보다 먼저 간다.

## 왜 지금인가 (실측 2026-12-01, `claude/game-launch-prep-5l8u32` `817ee33f`)

체험판에서 만든 몰입 장치가 체험판 전용 상수로 묶여 있다. 이대로 M06까지 다듬으면 본편으로 넓힐 때 다시 짜야 한다.

| 장치 | 현재 | 본편에 필요한 것 |
|---|---|---|
| 손조작 장면 | `StoryMode.gd`의 `INTERACTION_*` 상수 3개에 사건 id 6개를 직접 적었다. 전부 M01~M03. | 데이터 등록부와 60개월 배치 |
| 장면 층(빛·먼지·비) | `StoryPresence.gd` `PRESETS`의 배경 5개, 제품 배경 97종 중 5종. 실내 3곳에 비를 하드코딩했다(843 지시 1) | 배경마다 공간 종류와 날씨 규칙 |
| 음악 | 843 큐시트가 체험판 8곡 | 장별 큐시트 |
| 30억 길 | 공격적 숙련 3판 중 0판. 진입 원금이 2천만원대라 상승기를 다 먹어도 1억대([835 E5](ORDER-835.md)) | 자본 사다리 |

## 토대 원칙

1. **체험판 전용 코드 0.** 장치는 사건 id를 코드에 적지 않는다. 데이터 등록부와 그것을 읽는 공용 코드, 둘을 대조하는 전역 검사로 만든다. 체험판은 그 등록부의 첫 행들일 뿐이다.
2. **장치마다 전역 검사 하나.** 새 행이 깨지면 그 행을 쓴 PR이 빨갛게 된다. 사람이 기억하지 않아도 본편이 틀어지지 않게 한다.
3. **문법은 [SCENE_DIRECTION §6 손조작 문법](../SCENE_DIRECTION.md#6-손조작-문법)이 소유한다.** 이 문서는 배치와 작업 순서만 가진다.

## F1. 등록부 (Codex, 가장 먼저)

**F1a 손조작 등록부** `content/meta/hands_on_beats.json`
- 행: `event_id`, `hook`(`before_choices`·`result_start`·`after_result`·`body_end`(선택 없는 장면)), `choices`(결과 훅일 때 열리는 선택 index 목록, 비우면 전부), `kind`(`pin`·`trace`·`scan`·`sign`·`type`·`feed`), `params`(글은 키로만, 표면 문자열은 `locale/`와 `_tr`), `echo_of`(앞선 같은 동사 행 id, 첫 행은 null), `readers`(입력값을 읽는 이후 사건. PIN만 해당).
- `StoryMode.gd`는 상수 3개를 지우고 이 등록부를 읽는다. 동작은 바꾸지 않는다. PR #62의 7곳이 그대로 재생되어야 한다.
- 길게 눌러 결정(`HOLD_CHOICE_SECONDS`)도 같은 등록부의 `kind: hold`로 옮긴다.

**F1b 장면 층 등록부** `content/meta/scene_presence.json`
- 배경 id마다 `space`(`indoor`·`outdoor`·`vehicle`), `window`(실내에서 바깥이 보이는 창의 UV 사각형 목록, 없으면 빈 목록), `lights`, `dust`, `phone`을 적는다. 현재 `PRESETS` 5개를 옮긴다.
- **비는 바깥에만 내린다.** `outdoor`이거나 `window` 사각형 안에서만 그린다. 비는 산문이나 배경 원화가 비를 말할 때만 켠다. 배경 id 이름(`_rainy`)이나 사건 태그 중 하나가 근거여야 한다. 843 지시 1(실내 비)은 이 규칙으로 닫는다.
- 상위 배경부터 채운다. 실측한 사건 수 순서: `current_housing` 211, `goshiwon_room` 100, `cafe` 97, `office` 66, `late_night` 53, `convenience_night` 41, `street` 31, `gangnam_night` 27, `meeting` 24, `realestate_office` 23, `pojangmacha` 22, `investment_phone` 19. 이 12개가 배경이 지정된 사건의 약 3분의 2다. 나머지는 빈 행(층 없음)으로 명시한다. 빈 행도 "검토함"의 증거다.

**F1c 전역 검사** `tools/experience_grammar_check.py`(+`--self-test`, `audit_select.py`에 등록)
- 등록부의 `event_id`가 제품 사건에 있다(`author_only` 제외). 선택 index가 실제 선택 수 안에 있다. `kind`·`hook`이 허용 목록 안에 있다.
- `params` 문자열 키가 5언어 모두에 있다.
- `echo_of`가 앞선 달의 같은 `kind`를 가리킨다.
- `readers`가 실제 사건이고, 그 사건이 등록부 입력값을 읽는다.
- 예산: 체험판 이후 장당 3~5행이고, 연속 두 달을 넘지 않는다. 연말 수첩은 예외다. `[첫 실행 재조정]`
- `scene_presence.json`의 `indoor`·`vehicle` 행에 `window` 없이 비가 켜지면 실패한다.
- 제품 배경 97종이 모두 행을 가진다. 빈 행도 행으로 센다.
- `StoryMode.gd`·`StoryPresence.gd`에 사건 id나 배경 id 문자열 리터럴이 새로 생기면 실패한다. 기존 목록을 기준선으로 고정하는 래칫이다.

## F2. 60개월 손조작 배치표 (Claude 설계, Codex 구현은 장 단위 묶음)

동사는 여섯 개로 고정하고, 같은 동사가 의미를 바꿔 돌아온다. 아래는 설계값이다. 각 장 묶음에서 원고를 읽은 뒤 Claude가 확정한다. `[첫 실행 재조정]`

| 장 | 월 | 사건 | 동사·훅 | 열리는 조건 | 메아리 |
|---|---|---|---|---|---|
| 1 | M01 | `story_prologue_goal` | 쓰기, 선택 전 | 항상 | 수첩 1 — "5년. 30억." |
| 1 | M01 | `story_last_payment_wait` | 누르기(이체), 결과 뒤 | 항상 | PIN 1 — 마지막 50만원 |
| 1 | M01 | `story_prologue_meal` | 건네기, 결과 시작 | 선택 0 | — |
| 1 | M01 | `arc_temptation_01` | 누르기(전송), 결과 시작 | 넘긴다(1) | PIN 2 — 같은 네 자리 |
| 1 | M02 | `arc_temptation_fallout` | 서명, 결과 시작 | 돌려준다(0) | 서명 1 |
| 1 | M03 | `v2_hanbit_offer_message` | 답장, 결과 시작 | 0·1 | 답장 1 |
| 1 | M11 | `arc_jaehyuk_01_reunion` | 피드 넘기기, 선택 전 | 항상 | 피드 1 — 재혁의 성공한 겉모습 |
| 1 | M12 | `arc_year1_close` | 쓰기, 결과 시작 | 수첩을 끝까지 쓴다(0) | 수첩 2 — 첫해 한 줄 |
| 2 | M15 | `arc_father_medication` | 답장, 결과 시작 | 어머니에게만 보낸다(1) | 답장 2 — 아버지를 건너뛴 문자 |
| 2 | M24 | `arc_father_04_visit` | 길게 누르기 | 문을 여는 선택(0·1·2) | — |
| 2 | M24 | `arc_year2_close` | 쓰기, 결과 시작 | 명세표 뒷면에 적는다(1) | 수첩 3 |
| 3 | M27 | `arc_jaehyuk_03_pitch` | 누르기(송금), 결과 시작 | 300만원을 보낸다(0) | PIN 3 — 친구에게 |
| 3 | M29 | `arc_jaehyuk_wait` | 피드 넘기기, 본문 끝 | 항상 | 피드 2 — 멈춘 피드, 같은 화면 |
| 3 | M34 | `arc_y3_cost_of_knowing` | 답장, 결과 시작 | 묶음에서 확정(메시지 장면) | 답장 3 |
| 3 | M36 | `arc_year3_close` | 쓰기, 결과 시작 | 기록을 고르는 세 선택 모두 | 수첩 4 |
| 4 | M45 | `arc_y4_borrowed_name` | 서명, 결과 시작 | 공동 채무자 칸을 지우고 자기 명의(0) | 서명 2 — 남의 이름을 지운 칸 |
| 4 | M47 | `arc_y4_father_crisis_contact` | 길게 누르기 | 방문 | — |
| 4 | M48 | `arc_year4_close` | 쓰기, 결과 시작 | 빈칸까지 적는다(0) | 수첩 5 |
| 5 | M53 | `arc_y5_jaehyuk_guarantee_decision_reference` | 서명, 결과 시작 | 전자서명 칸에 실제 서명(1) | 서명 3 — 아버지의 보증과 같은 칸 |
| 5 | M57 | `arc_y5_name_on_line_daeun_routed` 외 같은 달 판본 | 서명, 결과 시작 | 내 이름으로 접수(1·3) | 서명 4 — 이름을 적는 사람 |
| 5 | M59 | `arc_y5_contract_execution_property` (현재 `author_only`, 아래 F4) | 누르기(이체), 결과 시작 | 계약을 실행하는 판 | PIN 4 — M01과 같은 네 자리로 25억대 계약 |
| 5 | M60 | `arc_final_countdown` 외 같은 달 판본 | 쓰기, 결과 시작 | 세 선택 모두(고른 줄을 쓴다) | 수첩 6 — "5년. 30억." 아래 마지막 줄 |
| 5 | M60 | `arc_y5_final_week_daeun_outbound` | 답장, 결과 시작 | 먼저 보내는 선택 | 답장 4 |

- 체험판 뒤 17행, 장당 2~5행. 투자 매매판·도박판은 이미 손으로 하는 활동이므로 예산에서 뺀다.
- PIN은 M01에 플레이어가 친 값을 M04·M27·M59가 읽는다. 틀리면 그 장면의 상대가 반응하고, 세 번째에는 통과한다(843 I5와 같다). M59는 상대가 없으므로 은행 화면이 거절 문구를 띄운다.
- 연말 손조작은 그 선택이 쓰는 행동일 때만 열린다. 수첩의 글은 고정 문장이 아니다. 그해 연말 정산(`arc_year*_close`)이 이미 고른 영수증 한 줄을 적는다. M60은 프롤로그의 "5년. 30억." 아래에 실제 결과를 적는다. 30억에 닿지 않은 판에서 그 줄을 지우지 않는다.

## F3. 이미지·소리 토대 (Codex)

- **소품 근접컷 다섯 장이 23행을 받친다.** 은행 단말 키패드, 수첩 펼친 면, 서류 서명란, 휴대폰 대화창·피드, 편의점 계산대다. 연차별 변주는 같은 원화에 계절·조명·손때만 바꾼다(`ASSET_CONTINUITY_CHECKLIST`). 장면마다 새 그림을 만들지 않는다.
- **장별 음악 큐시트.** 843 체험판 8곡을 먼저 만든다. 그다음 Codex가 장별로 실제 재생된 음악 키 사용량을 실측해 표로 올리고, 장마다 새 키를 2~3개까지 제안한다. 판정은 Claude가 녹화 청취로 한다. 키 추가 없이 기존 키의 파일 교체로 끝나는 곳을 먼저 한다.
- **손조작 효과음.** 동사마다 실제 녹음 하나로 고정한다(키패드·펜·스캐너·종이·휴대폰 진동). 메아리 행은 같은 소리를 쓴다.

## F4. 자본 사다리 (Claude 설계 → 835 구현)

설계 정본은 [835 E5 4](ORDER-835.md#e5-4--자본-사다리-claude-설계-2026-12-01)다. 이 오더는 그 측정이 녹색이어야 닫힌다.

**발견(실측)과 판정:** 마지막 계약을 실제로 실행하는 사건 6개가 전부 `author_only`였다. `arc_y5_contract_execution_property`·`_career`, `arc_y5_startup_contract_execution_c3`와 각 `arc_final_countdown_*_executed`다. 제품에서는 M59에 "실행하지 않음" 통지만 열렸다. **사용자 판정(2026-12-02): 완성.** 근거는 "엔딩 방식이 많아야 리플레이성이 생긴다"는 것이다. 세 경로(부동산·직장·창업)를 모두 살리고, 부동산을 먼저 한다.

**Codex 작업(F4):**
1. 경로마다 실행 사건과 카운트다운 사건 한 쌍을 `event_lifecycle.json`의 `author_only`에서 뺀다.
2. 실제 진입(ingress) 계약과 M59 실행 조건을 원고 그대로 연결한다.
3. 실행 판과 미실행 판이 M60에서 서로 다른 결말에 닿는지 각각 한 판씩 재현한다.
4. 5언어 표면과 서사 연속성 감사를 녹색으로 만든다.

조건이 성립하지 않으면 지금처럼 미실행 통지가 열린다. 실행 경로를 쉽게 만들지 않는다.

## 작업 순서 (Codex)

1. F1a·F1c: 등록부와 검사를 만든다. PR #62의 7곳을 동작 변경 없이 옮기고, 검사 자체 시험을 녹색으로 만든다.
2. F1b: 장면 층 등록부와 실내 비 수리(843 지시 1 흡수). 상위 12개 배경을 채우고 나머지는 빈 행으로 둔다.
3. 835 E5 4 자본 사다리를 구현하고, 1,000판 정책 측정을 돌린다.
4. 843 체험판 패키징(이미지·효과음·RC·외부 5명). 새 장치는 전부 등록부 행으로 넣는다.
5. F2 장 묶음: 2장 → 3장 → 4장 → 5장 순서로 간다. 묶음마다 5언어, 패드·마우스 녹화 1편, 검사 녹색을 확인한다. 1장 M11·M12는 4번과 함께 한다.
6. [SYSTEMS_DESIGN](../SYSTEMS_DESIGN.md) 기준선 표를 같은 방법으로 다시 잰다.
7. **엔딩 도달.** F4와 자본 사다리 뒤 [838](ORDER-838.md) D1 정책 런을 다시 돌린다. 목표는 SYSTEMS_DESIGN 기둥 5다.
   - 엔딩 35개 중 28개 이상이 도달 가능하다.
   - 한 엔딩이 35%를 넘지 않는다.
   - 정책마다 다른 엔딩이 2개 이상 나온다.
   - 직전 실측은 18판에서 5종, 최다 엔딩 44%였다.
   - 막힌 엔딩은 새 엔딩을 만들지 않고 생산자 사건을 연결해 연다.

## 연속 실행 레인 (Claude, 2026-12-02 사용자 "코덱스를 미친듯이 굴려")

멈추지 않는다. 레인끼리는 파일이 겹치지 않으므로 병렬 작업으로 돌려도 된다. 한 항목이 끝나면 같은 레인의 다음 항목으로 바로 넘어간다. 사용자나 Claude의 응답을 기다리는 항목은 건너뛰고, 오더에 `[대기: 사유]`를 적는다. 반론은 WORK_UNIT ④를 따른다.

| 레인 | 소유 파일 | 순서 |
|---|---|---|
| A 병합 | `tools/run_story_background_context_check.py`, `StoryPlaybackCheck`, `scenes/fx/*Beat.gd` | 843 지시 0의 남은 2건 → PR #62 병합 → main CI 녹색 |
| B 토대 | `StoryMode.gd`, `StoryPresence.gd`, `content/meta/hands_on_beats.json`·`scene_presence.json`, `tools/experience_grammar_check.py` | A 병합 뒤 F1a → F1b(실내 비) → F1c → 843 "조작 단순화" 설정 → I4 SNS 피드 → F2 장 묶음(2→5장, 문구 키만 만들고 문장은 Claude) |
| C 경제 | `systems/`, `GameState` 경제 함수, `tools/FullStoryPolicyRun.gd`, `BALANCE.md`, `event_lifecycle.json` | 835 E5 4 궤적표·조정 → F4 계약 실행 부동산→직장→창업 → 838 D1 엔딩 재측정 |
| D 그림 | `assets/` 이미지·매니페스트 | 소품 근접컷 5장(F3) → 창 마스크 3장 → 843 P3 배경 4종 → OFL 손글씨 서체 |
| E 소리 | `assets/audio/`, `AUDIO_SOURCE_*` | 843 P2 효과음 교체 목록. 손조작 동사별 실제 녹음 1개. Suno는 `[대기: 사용자 유료 요금제]` |
| F 도구 | `tools/` 신규 파일만 | ① `tools/text_batch_apply.py`: Claude 글 배치용. 사건 id·선택 index·필드별 교체 표를 받아 5언어 원문을 문자열 단위로 바꾸고(서식 보존), 번역 영수증 갱신과 등급 지문 차이 보고까지 한 번에 한다. ② 현재 main에서 대표 2판의 주차별 노출 사건표를 다시 만든다(`queue_archive/ORDER-833-foreground-weeks.tsv` 형식). ③ 기존 실패 정리: `full_game_localization_self_test` 4건, `full_game_volume_audit` 기준선, ManualSaveCheck 환경 4건. 원인이 환경이면 검사에 환경 판정을 넣고, 제품이면 고친다. |
| G 빌드 | 빌드·상점 산출물 | A~E가 체험판 범위에서 끝나면 843 P4 RC(Win·mac·Linux) → Claude 출구 판정 → `[대기: 사용자 외부 시험]` |

- 커밋 단위는 작게 쪼갠다. 레인 접두어를 붙인다(예: `B: F1a 등록부`). 푸시 전 필수 감사 3종은 매번 돌린다.
- Claude는 main에 들어온 커밋을 레인 순서대로 검수한다. 결함은 같은 레인 맨 앞에 지시로 추가한다.

## 완료 조건

1. `StoryMode.gd`·`StoryPresence.gd`에 사건 id·배경 id 리터럴 0(래칫 기준선 이하).
2. `experience_grammar_check.py --self-test`와 본 검사가 녹색이고 `audit_select`에 등록되어 있다.
3. 실내 배경에서 비 0. 같은 세 장면(카페·편의점·부동산)의 전후 녹화로 확인한다.
4. F2 23행이 모두 재생된다. 행마다 5언어, 패드와 마우스로 한 번씩 녹화로 확인한다.
5. 835 E5 4 목표 밴드가 1,000판 측정으로 확인된다.
6. 5기둥 기준선을 다시 잰다. 숫자 통과를 재미 통과로 주장하지 않으며, 사람 플레이는 별도 게이트다.

[~] C F4 미실행 대조 착수. tools/Chapter5FinaleRouteCheck.gd에서 실제 M57 접수 선택·M59 입구·M60 결말을 검증한다.

W235 미실행 재현은 격리된 Godot 4.6.2에서 `Chapter5FinaleRouteCheck.tscn -- --property-filing-only`로 실행한다. M49~M55 완료 fixture에서 M57 네 접수 선택을 각각 제품 선택 함수에 통과시켰다. 네 경우 모두 M59 미실행 통지 전후 현금·대출·보유량이 같고, JSON 저장 복원 뒤 M60의 마지막 두 결정을 지나 실제 ending 신호 `ordinary_life`가 한 번만 발생했다. 일반 속도 엔진 로그와 표준 출력 모두 오류·잔존 리소스 경고 0. 정식 새 게임부터 도달한 증거와 M59 실행 판은 별도다.

### Codex 의견 (2026-12-02) · C F4

- 근거: M57 실제 자기명의 접수 영수증은 `m57_filing_self_name_227`이다. 이에 맞는 M59 `arc_y5_contract_execution_property`는 동의자가 없다고 쓰지만, 유일한 부동산 실행 카운트다운 `arc_final_countdown_other_filing_executed`는 지연의 제한 동의와 책임선을 이미 받은 사실로 시작한다. 직장·창업의 기준 문서 `content/meta/year5_reference_routes.json`에는 교체할 원고 경로가 비어 있고, M48 인물·M49 경로 결정·M53 전달 생산자가 없다. 세 쌍은 일본어·중국어 간체·번체에 각 0/6행이다.
- 대안: [대기: Claude의 자기명의 M60 원고와 직장·창업 진입 사실 선택] 부동산은 실제 M57 영수증으로 M59를 분기하고 새 자기명의 실행 카운트다운 키를 쓴다. 지연의 제한동의를 읽는 카운트다운은 그 동의 영수증이 있는 판만 쓴다. 직장·창업은 실제로 어떤 장면 선택이 제안과 수락을 증명하는지 정한 뒤 계약을 연결한다. 번역 키 인계는 아래 표를 쓴다.
- 비용: 자기명의 M60 새 장면 1개의 5언어 글, 이미 존재하는 6개 장면의 3언어 글, 직장·창업 진입 사실 2종에 대한 작품 결정. 엔진은 경로별 거래·저장 재개와 실행·미실행 M60을 검증한다.

| Claude 인계 사건 키 | 비어 있는 언어 | 비어 있는 필드 |
|---|---|---|
| `arc_final_countdown_property_self_executed` | ko·en·ja·zh-CN·zh-TW | title, description, choices[].text, choices[].result_text |
| `arc_y5_contract_execution_property` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_final_countdown_other_filing_executed` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_y5_contract_execution_career` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_final_countdown_career_executed` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_y5_startup_contract_execution_c3` | ja·zh-CN·zh-TW | title, description, choices[0..1].text, choices[0..1].result_text |
| `arc_final_countdown_startup_executed` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
