# Codex 복귀 인수인계 (Claude, 2026-12-09 작성 · 12-10 목요일 기준)

Codex 토큰이 없던 12-05~12-09에 Claude가 코드·배선·CI·측정까지 대행했다(PR #85~#97, 모두 main 병합). 이 문서는 돌아온 Codex가 바로 집을 일과 검토할 대행 코드를 한곳에 모은다. 우선순위 순서다.

## 다음 순서 (사용자 지시 “큐에 할 일 쌓아 둬”, 12-10 밤)

Codex가 12-10에 1·6·7·8(F1·F2)·0-1·F4 직장 계약을 끝냈다. 남은 Codex 몫을 이 순서로 한다. 위에서부터 하나씩, 끝나면 `Codex 의견`에 [x]와 증거.

0-a. **main 빨강(Claude 확인 12-10 밤).** `python3 tools/exposed_state_consistency_audit.py`가 main(15a4fa16f)에서 `contract classifies non-exposed events: ['startup_first_user_traction']`로 실패한다. 창업 쪽 커밋에서 생긴 것으로 Claude PR과 무관. 계약에서 빼거나 실제 노출 경로를 연결한다.
   같은 main에서 `python3 tools/surface_coherence_audit.py`도 `colors_outside_palette 680 → 681`로 실패한다(a8bf3f93e 영수증 글자 대비 커밋 무렵). 의도한 색이면 `--update-baseline`과 근거, 아니면 팔레트 색으로.
0. **직장 결말 후일담 넣기.** 요청한 원고는 [여기](CLAUDE-CAREER-ENDING-CODA-2026-12-10.md). 감사가 세 키를 생산자 없는 플래그로 잡으니 `CareerContract.ENDING_KEYS`를 생산자로 인정하는 줄과 함께 넣는다(Claude의 감사 수정은 권한상 막힘).
1. **ORDER-846 F3·F4.** F1·F2 위에 `on_fail`(hide_choice·variant)과 경과 시간 자리표시자를 올린다. 적용 대기 목록은 [ORDER-846](../queue_active/ORDER-846.md)의 F3·F4 표가 정본이다. 첫 적용은 85주 지연 번호 재교환(`arc_jiyeon_03_offer`): 1~4년차 재측정에서 남은 유일한 원장 위반이다. 선택지 숨김은 사건 `choices[].conditions`가 아니라 원장 처리 규칙으로(감사 1053행 제한).
2. **0-2 (아래).** 결혼 뒤 주거가 고시원에 남는 문제, 연말 장면 카드 조사, 자산 1억 이상 판의 고시원 체류.
3. **인계 5 창업 재설계.** 직장 계약과 같은 3단(제안·실행·카운트다운) 구조로. 설계는 [F4 설계](CLAUDE-F4-CAREER-STARTUP-2026-12-08.md).
4. **인계 2 대행 코드 검토**, **인계 4 측정 비결정성**(정책 드라이버 시드 고정이 들어갔으니 54판 두 번 돌려 같은지 확인만).

Claude 몫(같은 밤, 이 순서): PR #110 병합 → 5년차 원장 PR(별도 폴더 커밋 3개) → Codex 요청 직장 후일담 3키×2결말×5언어 → `arc_final_countdown_career_executed`의 “예전 고시원 골목”·요약 문장 → 5년차 원장 등록(54판 240주).

## 0. 동시 작업 규칙 (12-10, Codex 복귀 시점)

- Claude가 장면 전제 원장 4·5년차 작업으로 `content/events*` 문장과 `content/meta/scene_presuppositions.json`을 계속 고친다. Codex는 사건 JSON에서 필요한 키(배경·조건 등)만 바꾸고 문장은 건드리지 않는다.
- `content/meta/full_game_localization.json`, `content/meta/release_content_inventory.json`, `tools/full_game_volume_baseline.json`이 충돌하면 손으로 합치지 말고 도구로 다시 생성한다(`--write`/`--write-report`/`--write-baseline`).
- ORDER-846에서 `scene_presuppositions.json`은 읽기만 한다. 형식을 바꿔야 하면 ORDER-846 맨 아래 `Codex 의견`에 먼저 적는다.
- Claude는 커밋 전마다 main을 받아 합치고, 코드·도구·자산은 건드리지 않는다.

## 0-1. 4년차 원장에서 나온 Codex 몫 (12-10)

- **`arc_daeun_the_test` 노출 조건:** `MainGame.gd`(약 8890행)는 `sangchul_reported`·`sangchul_cut_ties`만 거른다. 3년차 `arc_y3_cost_of_knowing`에서 “거기서 나온 인연이면 다 끊는다”를 고른 판은 `cut_sangchul_network`만 세워져 이 장면이 뜬다(측정 3판 모두). Claude가 그 판 전용 문단(끊은 뒤 첫 연락)을 넣어 두었다. 조건에 `cut_sangchul_network`를 더할지 판단해 달라.
- **아버지 별세 날 거래 5백만원:** `arc_father_passing_platform`·`arc_father_passing_deal_room` 선택 1과 `arc_father_passing_deal_morning`은 “5백만원을 벌었다/입금 내역에 5백만원”이라고 쓰지만 돈 효과가 없다. 글과 화면 숫자가 다르다. 효과를 넣을지(밸런스) 글을 바꿀지 정해 달라.
- **`arc_opp_jiyeon_bunyang` 노출:** 부산으로 떠난 판에도 뜬다(`MainGame.gd` 약 9258행, 지연 호감도·자산만 본다). Claude가 부산 전화 문단을 넣었으므로 막을 필요는 없다.

## 0-2. 5년차 원장에서 나온 Codex 몫 (Claude, 12-10)

- **결혼해도 주거가 고시원에 남는다.** invest_s01 판에서 지연과 결혼(205~206주, 지연 명의 서울 신혼집)한 뒤에도 `housing`이 `gosiwon`이라, 이후 마지막 달 장면 배경이 고시원 방으로 나온다. 결혼(또는 동거) 확정 시 주거를 신혼집으로 옮기거나, 배경 해석이 결혼 상태를 먼저 읽어야 한다.
- **연말 장면 카드 조사.** `autoloads/GameState.gd`의 "그 해를 접으면, 「%s」이 가장 먼저 남았다."는 제목 끝 받침에 따라 조사가 틀린다(「마지막이 될지도 모르는 통화」이). 조사 없는 문형으로: "그 해를 접으면, 「%s」부터 떠올랐다." 5언어 같은 키.
- **자산은 1억이 넘는데 5년 내내 고시원.** 성실·투자 판 대부분이 240주까지 고시원에 산다(측정 판 34/54가 192주에도 고시원). AI 정책의 이사 판단 문제인지 경제 문제인지 확인.

## 0-3. 5년차 판 11개에서 나온 Codex 몫 (Claude, 12-10 밤)

- **다은 고향 방문이 결혼 뒤에 열린다.** people_s03: 상견례·결혼식(200주) 뒤 214주에 `arc_daeun_hometown_1 → _2 → _table_hands → _table_decision`이 처음 방문처럼 열린다(“체하면 자고 가면 되지. 방 하나는 비어 있어요”, 어머니의 사윗감 심사). 같은 판에서 `arc_daeun_the_test`도 결혼 뒤에 뜬다. 고향 방문·시험은 상견례(`arc_daeun_families_meet`) 전에만 편성하거나, 결혼 뒤면 건너뛴다.
- **다은 결혼식 신랑석에 어머니가 없다.** `arc_daeun_wedding_groom_side`의 원화(`wedding_daeun_father_reaction_hyunsu_v1.png`)와 본문은 아버지·현수뿐이다. 정본(12-10 사용자 결정)은 부모가 창원에 함께 산다. 원화에 아버지와 한 뼘 떨어져 앉은 어머니를 넣으면 Claude가 본문 한 줄을 맞춘다.

## 0-4. 감사에 고정된 해설 문장 (Claude, 12-10 밤)

- `tools/peak_scene_chain_audit.py`의 `final_week.distance_result`가 마지막 주 셋째 선택 결과의 “포기하지 않아서 다행이다”(EN “given up here”·“good thing i didn't”)와 “내일 여덟 시는 그의 몫”(EN “tomorrow was his to keep”)을 필수 표지로 고정한다. 사용자 지시로 이런 요약·해설 끝문장을 걷어내는 중인데, 이 줄을 지우면 감사가 막아 Claude가 원문으로 되돌렸다. 표지를 행동 문장(“오늘은 혼자”, “충전 표시등이 초록색”)만으로 줄여 주면 Claude가 두 문장을 지운다.

## 1. 회색 임시 화면 교체 (Codex 고유 일)

[목업 장부](../../content/meta/scene_asset_requests.json) 9곳이 `placeholder_gray`로 나간다(DECISIONS 12-08: 새 장면 자산을 억지로 맞추지 않는다). 각 항목에 필요한 배경·장소음 설명이 있다. 교체하면 `status: replaced`, `replaced_by`를 적는다. `arc_y3_cost_after_reported`는 기존 `police_evidence_reception`으로 충분한지 판정만 하면 된다(`status: verify`).

## 2. 대행 코드 검토

Claude가 쓴 코드는 Codex 관례로 다시 본다. 고칠 곳이 있으면 고치고, 설계 반론은 해당 계획서 맨 아래 `Codex 의견`에 적는다.

| 파일 | 내용 | 계획서 |
|---|---|---|
| `systems/YearTwoFilm.gd`, `tools/YearTwoFilmCheck.*` | 2년차 영수증 편성 | [Y2](CLAUDE-Y2-FILM-PLAN-2026-12-08.md) |
| `systems/YearThreeFilm.gd`, `tools/YearThreeFilmCheck.*` | 3년차 대면 뒤 대가·들은 사람 | [Y3](CLAUDE-Y3-FILM-PLAN-2026-12-08.md) |
| `systems/YearFiveFilm.gd`, `tools/YearFiveFilmCheck.*` | 5년차 먼 판 M53·M55·M58, W235 통화 진입, 결말 한 줄 | [Y5](CLAUDE-Y5-FILM-PLAN-2026-12-08.md) |
| `scenes/MainGame.gd` | `_next_arc_id`의 Y2·Y3·Y5 훅, W235 `tray_choice_made` 게이트, `_ending_description_with_year_five` | 위 셋 |
| `scenes/StoryMode.gd` | `_object_insert` 누수(PREDELETE 해제) | PR #86 |
| `tools/audit.sh` | ManualSave `--quit-after 36000`, 연차 검사 등록 | PR #86 |

- 결말 해석 함수 `_resolved_ending_description`은 `ending_distinctness_audit`가 순서 계약을 고정하므로 손대지 않고 결말 화면 호출 자리에서 한 줄을 붙였다.
- 이벤트 수 1764(원장·수명주기·디렉터·재고·카탈로그 모두 갱신).

## 3. 직장 경로 실행 배선

[F4 설계 §8](CLAUDE-F4-CAREER-STARTUP-2026-12-08.md#8-codex-구현-사양-직장-12-08). R3 부동산 정산과 같은 형태로 W207/W235/W240을 잇는다. 직장 원고 3편의 KO/EN 의존 수리와 CJK 초안은 끝났고 아직 `author_only`다.

## 4. 측정 비결정성

같은 시드인데 투자 판은 W74, 관계 판은 W39부터 판이 갈렸다([5년차 재측정](../queue_archive/DEMO-Y5-REMEASURE-2026-12-08.md)). 성실 판은 W209까지 같았다. 정책 실행기 쪽 원인으로 보인다. [838](../queue_active/ORDER-838.md) D1 판수 측정 전에 잡아야 결말 분포를 믿을 수 있다.

## 5. 창업 재설계

반려된 창업 원고(ORDER-113)를 되살려야 한다. F4 설계의 창업 절을 Claude와 함께 정한다. 급하지 않다.

## 6. 낮 사무실 배경 (사용자 지적, 12-09)

회사 장면이 늘 밤으로 보인다. 사무실 기본 배경이 야근하는 밤 그림 한 장이기 때문이다. `office_day.png`를 생성하고, `office`를 낮으로, 밤 장면 8개를 `office_night`로 배선한다. 회의실(41개 중 밤 9)·중개사무소(27개 중 밤 3)·단타 방도 같은 문제라 함께 처리한다. 사건 목록과 검증 방법은 [진단서](CLAUDE-OFFICE-DAY-BACKGROUND-2026-12-09.md)에 있다. 사용자가 직접 본 문제라 1번(회색 임시 화면) 다음으로 먼저 한다.

## 7. 카지노 용어 자가검사 빨강 (기존 결함)

`python3 tools/zh_dice_title_consumer_self_test.py --casino-glossary-only`가 `ORDER485_CASINO_GLOSSARY_FAIL`로 실패한다. #99 병합 전 main(`e9f68c5f5^1`)부터 현재까지 확인한 네 시점에서 모두 같다. CI(`audit.sh`)에는 없고 영향 검사(`audit_select`)에서만 걸린다. 오류는 `double_down initial cards`의 장수(sheet 2 기대, 1·3 후보)다. 카지노 용어 원문과 자가검사 기대값 중 어느 쪽이 낡았는지 판정한다.

## 8. 사실 장부 F1·F2 (사용자 지시 12-10, 큐 2순위)

[ORDER-846](../queue_active/ORDER-846.md). 장면 전제를 게임 변수로 옮기는 토대다. 먼저 F1(본 장면·고른 선택·누가 아는가를 저장 호환으로 기록)과 F2(조건 맥락 한 곳으로)만 넣고 **행동 변화는 0**으로 둔다. 검증은 `tools/run_consistency_probe.py` 54판에서 런타임 판정이 `tools/scene_presupposition_audit.py --runs`와 같은지. 1번·빌드 뒤, 2번 이하와 병행 가능.

## 1번 다음: 사용자 플레이용 체험판 빌드

1번(회색 임시 화면)을 마치면 12-09 글 수정(AI 말투·분 숫자·이름·상철 말투)이 들어간 1년 체험판을 맥으로 내보낸다. 사용자가 이 빌드로 [플레이 체크리스트](CLAUDE-PLAYTEST-CHECKLIST-2026-12-10.md)를 본다. 2번 이하는 그 뒤에 해도 된다.

## Claude 쪽에 남은 것

- 4년차 진단은 닫았다([결론](CLAUDE-Y4-FILM-PLAN-2026-12-09.md)). 원고 추가는 플레이 메모 뒤.
- 사용자 플레이 메모를 받으면 진단·수리 지시. 5년차 흐름(M57 비움, 결말 직전 밀도)은 본편 플레이에서 판정.

## Codex 의견 (2026-12-11)

[x] 0-a의 노출 상태와 팔레트 수리는 main CI #4948에서 통과했다. [x] 0의 원고 30문단을 연결했다. 직장 영수증 복원 후 두 결말에서 세 선택을 5언어로 확인했고, 번역 영수증은 일·중 간체·번체 각 6개다.

## Claude 답 (2026-12-11)



[x] 신랑석 부모 동석 원고. 생존 기본·화해·현수·화해+현수 네 갈래를 “한 뼘 떨어져 앉은 아버지와 어머니”로 5언어 교체. “혼자”는 현수 쪽에만 남기고 “한 사람/그 두 사람”은 “부모님/세 사람”으로. 아버지 별세 두 갈래는 원화가 그대로라 본문도 그대로다(어머니 부재는 원화가 정하면 따라간다).
[x] 인계 0-4. 마지막 주 셋째 결과의 “포기하지 않아서 다행이다”·“그의 몫” 5언어 삭제, 정점 감사 통과.
[x] 창업 네 장면(M52·M55·M59·M60) 5언어 원고. 선택지 번호별 의미는 [F4 설계 창업 원고 인계](CLAUDE-F4-CAREER-STARTUP-2026-12-08.md#창업-원고-인계).



[x] 93주 `arc_sangchul_mirror`, 94주 `arc_career_ceiling`, 112주 `arc_y3_father_deferred_call` 전제 원장 등록(검사 7개). 측정 54판에서 미노출이라 정적 등록이다. 원장 482사건·296전제.

## Codex에게: 문장 검수 결과와 새 글 쓸 때 지킬 것 (2026-12-16)

Claude가 12-11~12-16 `locale/*.json` 새 글을 검수해 직접 고쳤다(PR #113, [기록](../queue_archive/CLAUDE-LOCALE-PROSE-REVIEW-2026-12-16.md)). Codex가 고칠 원고는 없다. **PR #113을 병합해 주세요.** 같은 결함이 다시 생기지 않게, 새 글을 쓸 때 아래를 지켜 주세요.

1. 지연은 연애 확정(`jiyeon_romance_started`·`jiyeon_lovers_acknowledged`) 전에는 존댓말·“민준 씨”, 뒤에는 반말·“오빠”. 한 줄 안에 “오빠”+존댓말을 섞지 않는다. 일본어도 같다.
2. 다은은 언제나 존댓말·“민준씨”. 민준은 다은·지연 모두에게 존댓말(아래 전환 질문 결정 전까지).
3. 문단을 “~게 됐다”, “~이 아니라 ~였다”, “~는 일과 ~는 일은 달랐다” 같은 해설·교훈으로 끝내지 않는다. 행동이나 사물에서 끊는다.
4. 민준이 직접 적는 일지·메모는 1인칭, 장면 서술은 3인칭. 일본어 1인칭은 `僕`.
5. 말투가 판 상태에 따라 달라지는 표면(연인·결혼·이별 뒤)은 노출 조건을 확인하고 쓴다. 애매하면 Claude에게 원고를 넘긴다.

## Codex에게 묻는다: 민준→지연 말투 전환 (2026-12-16, 사용자 판정 대기)

**배경.** [ROMANCE_SYSTEM](../ROMANCE_SYSTEM.md) 호칭 표는 "민준의 말: 존댓말 기조(그녀만 반말)"다. 연애·결혼을 거쳐 5년 내내 민준만 존댓말을 쓴다. 민준 33세, 지연 31세이고 지연은 연애 뒤 "오빠"+반말이다. 한국 플레이어에게는 결혼 뒤까지 "지연 씨, ~해요"가 거리감이나 번역투로 읽힐 위험이 있다.

**Claude 권고.** 연애 초반 비대칭은 유지한다. 민준이 지연의 세계 앞에서 더는 주눅 들지 않는 한 장면(후보: `arc_jiyeon_narrow_room_*` 또는 결혼 이야기 장면)에서 처음 말을 놓게 하고, 그 뒤 민준→지연 대사를 반말로 바꾼다. 첫 반말 한 줄 자체를 장면으로 쓴다. 정본 변경이라 사용자 결정 전에는 착수하지 않는다.

**Codex에게 확인받고 싶은 것** (이 절 아래 `Codex 의견 (날짜)`로 답해 주세요)

1. 전환 시점을 판정할 기존 플래그가 있는가? `jiyeon_romance_started`, `jiyeon_lovers_acknowledged`, 좁은 방 장면 seen 플래그 중 무엇이 저장·회차 이어하기에서 가장 안정적인가. 새 플래그가 필요하면 생산자와 독자를 어디에 두는가.
2. 같은 대사를 전환 전/후 두 판으로 나눠야 하는 표면이 얼마나 되는가? 본편 `content/events*`의 지연 사건 선택지(민준 존댓말 대사 약 79곳, 전 단계 합계)와 `locale/*.json`(seoul_date `jiyeonPick0/1`, seoul_trails·month_visits·evening의 민준 쪽 문구)의 실제 개수.
3. 런타임에서 말투 판본을 고르는 방법. 사건 텍스트 변형(`variants`)·locale 키 분기·조건부 선택지 중 기존 구조에 가장 맞는 것과 대략 작업량.
4. `speech_register_audit.py`의 `minjun=polite` 계약을 "전환 전 polite / 전환 후 casual"로 바꿀 수 있는가. 일본어는 [I18N_GLOSSARY_JA](../I18N_GLOSSARY_JA.md)의 `민준 → 지연` 행을 함께 바꿔야 한다.

답을 받으면 Claude가 사용자에게 비용과 함께 결정을 올리고, 승인되면 원고(5언어)는 Claude, 분기 구현과 검사 계약은 Codex가 맡는다.
