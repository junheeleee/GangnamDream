# ORDER-844 — 본편 토대: 체험판 장치를 60개월 문법으로

#### [~] ORDER-844 · C6 · 본편 토대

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
| 5 | M59 | `arc_y5_contract_execution_property`·지연 제한 동의판 | 누르기(이체), 결과 시작 | 계약을 실행하는 판 | PIN 4 — M01과 같은 네 자리로 계약금 2억 5,800만원 |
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

1. F1a·F1c 손조작 등록부, 7곳 동작 보존, 전역 검사 자체 시험.
2. F1b 장면 층 등록부와 카페·편의점·부동산 전후 녹화.
3. 835 E5 4 정책 1,000판 → F4 → 체험판 패키징 → F2 장 묶음·838 D1 재측정.

[단계별 실행 순서·엔딩 재측정 기준](../queue_archive/ORDER-844-SEQUENCE.md)

## 연속 실행 레인 (Claude, 2026-12-02 사용자 "코덱스를 미친듯이 굴려")

멈추지 않는다. 레인끼리는 파일이 겹치지 않으므로 병렬 작업으로 돌려도 된다. 한 항목이 끝나면 같은 레인의 다음 항목으로 바로 넘어간다. 사용자나 Claude의 응답을 기다리는 항목은 건너뛰고, 오더에 `[대기: 사유]`를 적는다. 반론은 WORK_UNIT ④를 따른다.

| 레인 | 소유 파일 | 순서 |
|---|---|---|
| A 병합 [x] | `tools/run_story_background_context_check.py`, `StoryPlaybackCheck`, `scenes/fx/*Beat.gd` | 843 지시 0의 남은 2건 → PR #62 병합 → main CI 녹색 |
| B 토대 [~] | `StoryMode.gd`, `StoryPresence.gd`, `content/meta/hands_on_beats.json`·`scene_presence.json`, `tools/experience_grammar_check.py` | A 병합 뒤 F1a → F1b(실내 비) → F1c → 843 "조작 단순화" 설정 → I4 SNS 피드 → F2 장 묶음(2→5장, 문구 키만 만들고 문장은 Claude) |
| C 경제 | `systems/`, `GameState` 경제 함수, `tools/FullStoryPolicyRun.gd`, `BALANCE.md`, `event_lifecycle.json` | 835 E5 4 궤적표·조정 → F4 계약 실행 부동산→직장→창업 → 838 D1 엔딩 재측정 |
| D 그림 [~] | `assets/` 이미지·매니페스트 | 소품 근접컷 5장(F3) → 창 마스크 3장 → 843 P3 배경 4종 → OFL 손글씨 서체 |
| E 소리 [~] | `assets/audio/`, `AUDIO_SOURCE_*` | 843 P2 효과음 교체 목록. 손조작 동사별 실제 녹음 1개. Suno 최종 음악은 `[대기: 사용자가 완성본을 직접 플레이한 뒤 결정]`. 그때까지 기존 곡 유지 |
| F 도구 [~] | `tools/` 신규 파일만 | ① `tools/text_batch_apply.py`: Claude 글 배치용. 사건 id·선택 index·필드별 교체 표를 받아 5언어 원문을 문자열 단위로 바꾸고(서식 보존), 번역 영수증 갱신과 등급 지문 차이 보고까지 한 번에 한다. ② 현재 main에서 대표 2판의 주차별 노출 사건표를 다시 만든다(`queue_archive/ORDER-833-foreground-weeks.tsv` 형식). ③ 기존 실패 정리: `full_game_localization_self_test` 4건, `full_game_volume_audit` 기준선, ManualSaveCheck 환경 4건. 원인이 환경이면 검사에 환경 판정을 넣고, 제품이면 고친다. |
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

[12월 2~4일 레인 기록·Codex 의견](../queue_archive/ORDER-844-DECEMBER-LANES.md)

### Codex 의견 (2026-12-10)

[x] 인계 1·6. 회색 9곳·낮 일터 4곳. 맥 12.10.2 5언어 W48 복원. [기록](../queue_archive/ORDER-844-DEC10-PLAYTEST.md).

[x] 0-1. 절연 후 배우자 명의 거래 차단. 별세 날 500만원은 거래 다음 날 한 번, 병실은 0원. 부산 전화 보존.

[x] 인계 7. 중국어 더블다운 카드 2+1 및 카지노 번역 호출 3개, 260건 통과.

## Codex 의견 (2026-12-11)

[x] 직장 후일담 2결말·3선택·5언어 복원 1회. [원고](../queue_backlog/CLAUDE-CAREER-ENDING-CODA-2026-12-10.md).

[x] 혼전 거래·신랑석 2장·예식 색감 9컷. [비교](../queue_archive/ORDER-844-DEC10-PLAYTEST.md#다은-결혼식). Claude: 생존 기본·화해·현수의 “혼자”, “한 사람”, “그 두 사람”을 부모 동석에 맞춰 5언어 검토.

[x] W240 마지막 연락. 5언어 소등·충전등, 옛 문단 저장 복원.

## Codex 의견 (2026-12-11) · 첫해 262판 공개 검토

[x] 본편 승계·장부·전화·반복·산책. [네 경로와 5언어 결과](../queue_archive/ORDER-844-DEC10-PLAYTEST.md#codex-의견-2026-12-11--첫해-262판-공개-검토).

[공개 후보·창업 경로](../queue_archive/ORDER-844-DEC11-FINAL.md).

[x] 표적 감사에 엔진 720초 제한과 저장 검사 완료 표식을 적용했다. 10슬롯 검증.

### 2026-12-13 · 직업과 다섯 해

[~] 착수 — 사용자 요청. 같은 입력으로 240주를 다시 플레이하고 직업별 결정, 현금, 근무와 결말을 대조한다. 주 5회 유지. 기존 세이브와 첫해 채용을 보존한다.
만지는 파일: `systems/CareerLife.gd`, `locale/career_life.json`, `systems/CareerContract.gd`, `systems/JobSystem.gd`, `systems/LivingBudget.gd`, `systems/FullStoryFlow.gd`, `systems/GambleStakeLadder.gd`, `scenes/HoldemClub.gd`, `scenes/MainGame.gd`, `scenes/StoryMode.gd`, `scenes/ui/Passbook.gd`, `scenes/ui/WorkShift.gd`, `scenes/ui/ServiceShift.gd`, `autoloads/GameState.gd`, `autoloads/EventManager.gd`, `content/events{,_en,_ja,_zh-CN,_zh-TW}/{arc_daeun_married,life_events}.json`, `tools/CareerLifeCheck.gd`, `tools/CareerLifeCheck.tscn`, `tools/audit_scope.json`, `docs/queue_archive/ORDER-844-CAREER-LIVES.md`, `docs/BALANCE.md`, `docs/DECISIONS.md`, `docs/WORK_LOG.md`, `CLAUDE.md`, 이 사양과 큐.
