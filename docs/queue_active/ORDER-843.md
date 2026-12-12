# ORDER-843 — 체험판 패키징: 손으로 하는 장면·장면 이미지·효과음

#### [~] ORDER-843 · 체험판 패키징

사용자 지시 2026-12-01: "좀 더 사용자 참여형 게임이 되게… 비밀번호 입력하는 장면이면 ATM 창 앞에서 직접 비번 네 자리를 맞게 입력한다던지… 인터랙티브 무비 형태로", "효과음은 다시 만들든 어디서 구하든", "이미지는 전부 코덱스가 생성하게 하고 너는 총괄 지시", "이제 게임 패키징 단계에 들어가야겠어". 결정: [DECISIONS 2026-12-01](../DECISIONS.md).

총괄·판정: Claude. 실행: Codex(장면 이미지·효과음·글 초안·빌드). Claude는 상호작용 시스템 코드와 통합, 검수를 맡는다.
현행 데모 M01~M12. [x] 본편에서 같은 저장 재개. [844 본편 토대](ORDER-844.md)가 PR #62 뒤를 잇는다. 새 손조작·장면 층은 844 등록부의 행으로만 넣는다. 지시 1(실내 비)은 844 F1b가 흡수한다.

### 12월 12일 민준 시점과 대화 기록

[~] 착수 — 만지는 파일: scenes/StoryMode.gd, locale/minjun_thoughts.json, tools/public_year_one_package.py, tools/StoryDialogueHistoryCheck.gd, CLAUDE.md, docs/WORK_LOG.md, docs/CODEX_QUEUE.md, 이 절과 docs/queue_archive/MINJUN-VOICE-1212.md. 사용자 요청에 따른 로컬 검토본. 기존 장면 안의 T3 내면 비트다. 첫해 상환과 통장 제안, 재혁의 권유, 병실 등 정점의 기존 등급·선택·배경·초상·음향·direction을 그대로 쓴다. 새 사건·보상·전환 없이 읽고 넘기는 문단을 더한다. 기록에는 현재 화면에 드러난 부분과 실제 확정한 답만 보인다.

- 추가 사용자 제보. scenes/ui/ChoiceClickGuard.gd, scenes/fx/YearOneReading.gd와 위 입력 검사에서 대화→선택 연타를 다룬다.

- 사용자 추가 요청에 따른 전 인물 5년 재편집. scenes/MainGame.gd, systems/YearOneFilm.gd, systems/ChapterStory.gd, locale/minjun_thoughts.json, locale/chapter_story.json, docs/STORY_BIBLE.md, 기존 사건 5언어 원문과 해당 번역 원장. 대조 대상은 전체 사건과 엔딩, 본편 4경로. 약속·선택 귀속과 기존 저장은 유지한다.

- 연차별 서사와 재혁·지연 시점 검토. systems/YearTwoChoices.gd, scenes/ui/DecisionPhone.gd, scenes/fx/YearOneInvitation.gd, locale/ui_*.json, tools/ChapterStoryCheck.*. 첫해 승계 시 이미 만난 상대와 한 약속을 유지한다.

- 사용자 추가 지시. 알바와 취업 준비, 생계비를 직접 다룰 시간, 최소 두 배 목표. systems/{HanbitRecruitment,FullStoryFlow,LivingBudget}.gd, scenes/{ArubaGame,JobHuntMiniGame}.gd, scenes/ui/LivingPlan.gd, locale/living_plan.json, tools/{FullGameRuntimeTrace,YearOneDemoCheck}.gd. 구버전 수신함과 새 지원 기록은 나눈다. 소요 시간은 새 게임 진행 기록과 실제 사람 측정을 구분한다.

- [~] 첫 달 정착금과 사용 가능액 대조. autoloads/GameState.gd의 지급 조건을 미리보기와 공유. docs/{BALANCE,DECISIONS,DEMO_FIXLOG,STORY_BIBLE}.md와 docs/history/WORK_LOG_2026-12-05_night.md에 근거 보존.

## 완료 조건 (패키징 출구)

1. 체험판 RC 1개: Windows·macOS·Steam Deck(Linux) Demo 프리셋, 5언어, 새 저장으로 1년 완주.
2. 손으로 하는 장면 I1~I8 구현, 각 장면 KO/EN 녹화와 패드·키보드·마우스 입력 확인.
3. 체험판에서 들리는 효과음 전부를 실제 녹음 원음으로 교체하거나 유지 근거를 남긴다(출처·라이선스 원장).
4. 아래 장면 이미지 목록 납품, 시각 연속성 체크리스트 통과.
5. 상점 자산(캡슐 5종·스크린샷 6장 이상·30/60초 영상) 갱신본. 업로드는 사용자.
6. 외부 플레이어 5명 체험판 시험 → 계속/멈춤 판정(기준은 아래 P5).
7. 손조작 8곳을 패드만으로, Steam Deck 실기(또는 사용자 확인)에서 끝까지 진행.

## 역할 분담

사용자 지시 2026-12-01 "너는 설계만 해, 코덱스 일 시키고", 2026-12-02 "글은 너가 담당": 구현·자산·빌드는 Codex, 글(5언어)과 설계·검수·판정은 Claude. 7곳 손조작 코드(`scenes/fx/*Beat.gd`, PR #62)는 이 지시 전 Claude 구현분이며 Codex가 이어받는다.

| 일 | Codex | Claude |
|---|---|---|
| 상호작용 장면 | 구현·수리·자산 교체·녹화 | 사양·입력 매핑·녹화 검수 |
| 장면 이미지·창 마스크 | 생성·후처리·매니페스트 등록 | 목록·지시·검수 |
| 효과음·음악 | 확보·편집·라이선스 원장 | 교체 목록·큐 시트·청취 판정 |
| 글(5언어) | 문자열 키·교차 읽기 | 작성·번역·영수증·지문 |
| 빌드·상점 | 빌드 실행·자산 제작 | 출구 조건 판정 |

## P1 — 손으로 하는 장면 (체험판 8곳)

원칙: 결정의 무게가 있는 순간에만 쓴다. 한 달에 두 번을 넘기지 않는다. 실패해도 이야기는 멈추지 않는다(세 번 틀리면 자동 진행). 입력은 마우스·키보드·패드 모두, 패드 글리프는 `ControllerHints`. 결과를 미리 알려 주는 안내 문구를 쓰지 않는다.

| # | 사건 | 상호작용 | Codex 자산 | 상태 |
|---|---|---|---|---|
| I1 | `story_last_payment_wait`·`_word` | 은행 창구 PIN 패드에 비밀번호 네 자리 → 마지막 상환 이체, 잔고가 50만원으로 줄어드는 화면 | 창구 PIN 패드 근접 이미지, 키 누름음·확인음 | 코드 완료(임시 모양), 자산 대기 |
| I2 | `story_prologue_goal` | 수첩 첫 줄을 비워 두고 "5년. 30억."을 펜 획으로 따라 쓴다 | 수첩 펼친 면 근접 이미지(손 없음), 볼펜 긁는 소리 | 코드 완료(임시 모양), 자산·손글씨 서체 대기 |
| I3 | `story_prologue_meal` | 삼각김밥 바코드를 스캐너에 대거나 진열대에 돌려놓는다 | 편의점 계산대 근접, 스캐너 삑 | 코드 완료(임시 모양), 자산 대기 |
| I4 | `arc_intro_03_sns` | 피드를 손으로 넘긴다. "앱 삭제"는 아이콘 길게 누르기 → 흔들림 → 삭제 | 휴대폰 화면 틀, 가상 SNS 피드 3장 | 대기(피드 이미지 필요) |
| I5 | `arc_temptation_01` | 길게 눌러 결정(완료). "넘긴다" 결과에서 자기 통장 비밀번호 네 자리를 직접 입력해 전송 | 휴대폰 문자 화면, 키 입력음 | 코드 완료: 은행에서 친 네 자리를 요구, 틀리면 상대 문자 |
| I6 | `arc_temptation_fallout` | 길게 눌러 결정(완료). 반환 동의서 서명란에 서명 획 | 동의서 근접, 서명 펜 소리 | 코드 완료: 이름 서명 |
| I7 | `v2_hanbit_offer_message` | 답장을 직접 친다(키 누를 때마다 정해진 문장이 한 자씩), 전송은 길게 누르기 | 휴대폰 메시지 화면 | 코드 완료: 두 글자씩, 보내기 |
| I8 | `cafe_listen_01` | "폴더를 슬쩍 펼쳐본다"는 길게 눌러 천천히 연다(완료). 펼친 순간 서류 근접 컷 | 서류 폴더 근접 컷 | 길게 누르기 완료, 근접 컷 대기 |

**패드·Steam Deck 동등 (사용자 지시 2026-12-01).** 모든 조작은 패드만으로 끝까지 된다. 키보드·자유 입력을 요구하지 않는다(Deck 화면 키보드 금지). Deck 터치는 마우스와 같은 대상을 가리킨다. 진동은 기존 햅틱 설정을 따른다. 설정에 "조작 단순화"(길게 누르기·따라 쓰기를 확인 한 번으로)를 둔다.

| 조작 | 패드 | 마우스·터치 | 키보드 |
|---|---|---|---|
| 길게 누르기 | South 유지 | 누른 채 유지 | Enter 유지 |
| 키패드(PIN) | 방향키·스틱으로 칸 이동, South 누름, East 지우기 | 칸 클릭·탭 | 숫자키 |
| 따라 쓰기·서명 | 왼쪽 스틱으로 획을 따라감(안내선 흡착), 또는 South 유지로 자동 | 드래그 | Enter 유지로 자동 |
| 스캔·밀기 | 스틱을 목표 방향으로, South 확정 | 드래그 | 방향키+Enter |
| 넘기기(피드) | 오른쪽 스틱·방향키 위아래 | 휠·드래그 | 방향키 |
| 문자 입력 | 아무 버튼이나 누를 때마다 정해진 문장이 한 자씩 | 클릭 | 아무 키 |

Claude 선행 작업: `scenes/fx/` 아래 공용 상호작용 위젯과 사건 연결 규칙. 위젯은 자산이 없을 때 종이·잉크 재질의 임시 모양으로 동작해, Codex 자산이 오면 경로만 바꾼다.

## P2 — 효과음 교체

- 출시 오디오 규칙 유지: 실제 녹음 원음만. 코드 합성·생성 노이즈 금지.
- 확보 경로(외주 0원): ① Codex가 직접 녹음할 수 있는 사물 소리, ② Sonniss GDC 무료 묶음(상업 사용 허용, 원문 라이선스 보관), ③ Freesound CC0 녹음만(CC-BY는 표기 원장 동반 시에만, NC 금지). BBC 효과음은 비상업 조건이라 금지.
- 산출: `assets/audio/AUDIO_SOURCE_MANIFEST.json`에 파일마다 출처·라이선스·편집 내역. 체험판에서 실제로 재생되는 키 목록부터(장면 음향 매니페스트 기준).
- 우선 교체: UI 확인·포커스 계열, 휴대폰 진동·알림, 종이·펜, 스캐너, 키패드, 결정음. 사용자 지적: "클릭음 구분감".
- 검수: 같은 장면 녹화로 이전/이후 청취. 최종 청취는 사람.

## P2b — 음악 (Suno, 사용자 결정 2026-12-01)

**보류(사용자 2026-12-02):** 최종 음악은 사용자가 게임 완성본을 직접 플레이하고 느낀 뒤 만든다. 체험판 RC와 외부 시험은 기존 곡으로 진행하며, 아래 큐시트는 그때의 출발점이다.

- 조건: 생성 시점에 Suno 유료 요금제(상업 사용)여야 한다. 요금제 가입은 사용자 지출 결정. 곡마다 `AUDIO_SOURCE_MANIFEST.json`에 생성일·요금제·프롬프트·선택한 테이크를 적는다. 프롬프트에 실존 작곡가·가수·곡명을 넣지 않는다. 연주곡만(가사 없음).
- 생성 버튼은 사용자(또는 브라우저 접근이 되는 Codex). 곡당 6~10테이크에서 고르고, Codex가 길이 편집·루프점·페이드·−23 LUFS 맞춤, Claude가 장면 녹화로 청취 판정.
- 기존 키의 파일만 바꾼다(코드 변경 없음). 체험판 8곡:

| 키 | 쓰이는 곳 | 길이 | 프롬프트 방향 |
|---|---|---|---|
| `notebook` | 수첩 "5년. 30억.", 결정의 여운(메인 테마 "같은 길") | 2:30 한 방향, 1:10 되돌림점 | solo felt piano, low cello line, slow 64bpm, restrained, Korean indie film score, melancholic but determined, sparse |
| `menu` | 타이틀 | 1:30 루프 | 위 테마의 첫 4마디를 피아노 단독으로, rain-room ambience feel, minimal |
| `early` | 고시원 밤 | 2:00 루프 | ambient piano and soft tape hiss, late night small room, 58bpm, quiet, lonely |
| `survival` | 일·생계 장면 | 2:00 루프 | muted plucked guitar and brushed percussion, steady 84bpm, tired but moving, understated |
| `family` | 아버지 통화·창원 | 2:00 | upright piano, warm, hesitant phrasing, unresolved ending, 60bpm |
| `crisis` | 쉬운 돈·대포통장 | 1:30 루프 | low drone, ticking pulse, detuned piano notes, tense minimal thriller underscore, 70bpm |
| `ambition` | 강남의 밤 | 2:00 루프 | cold electric piano, distant city pad, pulsing bass, 92bpm, glossy and lonely |
| `daeun` | 편의점 야간 | 1:45 | soft nylon guitar and celesta, gentle, small warmth at 2am, 76bpm |

## P3 — 장면 이미지 (Codex 생성)

- P1 소품 근접 이미지 8종(위 표).
- 체험판 배경 중 장면 층 프리셋이 없는 곳: `community_center`, `dad_house`, `gangnam_night`, `street_rainy_bus_stop_wallet`. 이미지가 정해지면 Claude가 조명·비·먼지 프리셋을 단다.
- 규칙: [아트 방향](../GANGNAM_INK_ART_DIRECTION.md)·[연속성 체크리스트](../ASSET_CONTINUITY_CHECKLIST.md). 1280×800, 주요 인물 없는 배경, 손·얼굴 없는 근접 소품.

## P4 — 빌드·상점

- 데모 프리셋으로 RC 빌드, 버전은 날짜형. 기존 공개본 `2026.08.31.1`은 보존.
- 상점: 832 A안 문구 유지, 캡슐 5종(헤더 920×430, 작은 462×174, 메인 1232×706, 세로 748×896, 라이브러리 히어로 3840×1240)과 스크린샷 6장을 새 화면으로. 손으로 하는 장면이 영상 앞 15초에 나온다.
- AI 생성 자산 고지 문안은 기존 원장 유지.

## P5 — 외부 시험과 판정

- 5명, 각자 처음부터 체험판 끝까지. 질문 세 개: ① 다음 달이 궁금했나 ② 30억이 처음 마음에 걸린 장면 ③ 손으로 한 장면 중 기억나는 것.
- 계속: 5명 중 3명 이상이 ①에 "예". 멈춤: 그 미만이면 본편 상용화를 멈추고 체험판을 포트폴리오로 정리한다.

## Codex 지시 (Claude, 2026-12-01) — 위에서부터

0. [x] PR #62 병합 f2329984. [main CI](https://github.com/junheeleee/GangnamDream/actions/runs/46845973335) 통과. [회귀 3건](../queue_archive/ORDER-843-G-INPUT.md)

1. **[버그] 실내에 비가 내린다.** `scenes/fx/StoryPresence.gd`의 `cafe`·`convenience_night`·`realestate_office` 프리셋에서 `rain`을 뺀다(빗줄기 입자가 유리 안팎을 구분하지 못해 매장 안에 비가 오는 것처럼 보인다). 빛(펜던트·형광등)은 유지. 실내 비는 창 마스크(유리 영역만 흰색인 1280×800 이미지, 배경별 1장)를 만든 뒤 그 영역에만 다시 건다. 확인: 세 배경 정지 화면에서 실내 바닥·계산대·탁자 위 빗줄기 0. 사용자 발견(2026-12-01 "왜 매장 안에 비가 와").
2. [G 입력 검수](../queue_archive/ORDER-843-G-INPUT.md). **PR #62 이어받기**: 병합 뒤 main에서 손조작 7곳을 패드로 한 번씩 진행·녹화. 문제는 고치고 기록.
3. **"조작 단순화" 설정**: 설정 화면에 켬/끔. 켜면 길게 누르기·따라 쓰기·스캔·문자 입력이 확인 한 번으로 끝난다(`_on_advance`가 쓰는 `auto_complete()` 재사용). 저장·5언어 문자열.
4. **P1 자산 8종 + P3 배경 4종 + 창 마스크 3장**(위 표). 받은 뒤 `backdrop_path`·`item_path`·`font_path`로 교체. 손글씨 서체는 OFL(예: 나눔손글씨 계열)만.
5. **P2 효과음 우선 교체**: 키패드 누름·확인, 볼펜, 스캐너, 휴대폰 키 입력·전송, 결정음, UI 확정·이동.
6. **I4 SNS 피드**(`arc_intro_03_sns`): 피드 3장 이미지 → 넘기기·길게 눌러 삭제.
7. **[Claude로 이관 12-02] 텍스트 배치 2**: [기준](../queue_backlog/CLAUDE-TEXT-QUALITY-2026-12-01.md)대로 남은 선택지 줄표 꼬리(파일별), 결과문 교훈 마무리. 5언어·번역 영수증·등급 원장(위임 조건).
8. **빌드·상점(P4)** → Claude 출구 판정 → 사용자 외부 시험(P5).

녹화 절차: Movie Maker(`--write-movie … --fixed-fps 30`, `xvfb-run`, `--rendering-driver opengl3`)와 `Input.parse_input_event`의 패드 이벤트로 조작한다. 선택 타이머는 벽시계라 녹화 중에는 남은 시간을 영상 시간에 맞춘다.

[12월 2일 RC·상점 산출물](../queue_archive/ORDER-843-RC-20261202.md) · [패드·키보드 18회](../queue_archive/ORDER-843-G-INPUT.md). 조작 단순화의 표시 키 두 개는 Claude 인계.

### Codex 의견 (2026-12-02)

- 근거. 손조작을 닫은 전체 재생 검사 156조건·1,050쪽, 종료 경고 0.
- 대안. 경고가 재현되면 verbose 로그로 잔존 리소스 소유자를 확인한다.
- 비용. 제품 수명 변경 보류, 검사 한 번으로 확인.

[I7·I8 편성 검증](../queue_archive/ORDER-843-RC-20261202.md#codex-의견-2026-12-03--i7i8-편성-검증)

### Codex 의견 (2026-12-03) · 답변 23 첫 플레이 후보

고시원 전경·데모 지문·이미지 판정 원장을 한 커밋에 반영했다. RC 2026.12.03.3 세 플랫폼을 만들고 Mac 배포 앱에서 5언어 × 3입력 15회 완주와 이어하기를 확인했다. Claude 출구 판정 대기. [빌드 위치·해시·실행 한 줄·KO/EN 녹화와 검증 범위](../queue_archive/ORDER-843-RC-20261202.md#202612033)

### Codex 의견 (2026-12-05) · 첫 실플레이

- [x] 집 6종·은행·라운지·중개사까지 9종 PIN 유리 위치 등록. Mac 세 창 크기에서 27장 캡처, 각 화면에서 12키의 경계와 마우스 3690·확인을 검증했다. 5언어 패드·마우스 장면 검사 50건 통과.
- [x] 무릎 CG 세 원화에 같은 색 보정을 적용하고 정류장 통화와 첫 상환 사이에서 전후를 비교했다. [캡처·재현 도구](../queue_archive/ORDER-843-FIRST-PLAYER-CAPTURES.zip).

[첫 실플레이 추가 수리와 Claude 인계](../DEMO_FIXLOG.md). 월 카드 30장·원화 55장·수첩 1/3/5년 차. 원고 병합 뒤 RC.

**Codex 의견 (2026-12-05)** · [재측정](../queue_archive/DEMO-Y1-FILM-REMEASURE-2026-12-05.md) · [W47 원고 접수 완료](../DEMO_FIXLOG.md#첫해-연말-회수-접수).

### Codex 의견 (2026-12-05) · 첫해 체험판 RC

[x] 본편 공용 W1~W48, 저장 복원·끝 카드 후 제목 복귀. RC 2026.12.05.1 3종·5언어 완주. [경로·해시·실행·실기 검증 범위](../queue_archive/DEMO-Y1-RC-2026-12-05.md). 사용자 실플레이 대기.

#### Codex 의견 (2026-12-05)

[1년 RC 노트 1 전환 점검표](../queue_archive/DEMO-CARD-EXITS-2026-12-05.md). 창원 카드 뒤 고시원 재노출을 수리했다.

첫 10분 녹화. 수첩·삼각김밥 A 유지. 손조작 전수 패드 검사.

### Codex 의견 (2026-12-07)

[첫 반년·1년판 평론 검수](../queue_backlog/DEMO-REVIEW-2026-12-07.md)

## Codex 의견 (2026-12-11)

[x] 공개 2026.12.11.3 세 패키지. 5언어 W48, 편의점 세 경로 W49 승계. [증거](../queue_archive/ORDER-844-DEC11-FINAL.md).

[x] 공개 2026.12.11.7 세 플랫폼. 매매 복기·도박 위기·다음 월세 목표, 5언어 W48과 정식판 W49 승계. [플레이 기록](../queue_archive/ORDER-840-MARKET-PLAYTEST-20261211.md).

[x] 공개 .10 패드 W48·본편 W240. [창·테이블·엔딩 입력 검수](../queue_archive/ORDER-843-CONTROLLER-20261211.md).
