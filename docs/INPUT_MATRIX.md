# Input and Display Matrix

Updated: 2026-12-16

<a id="controller-pictures"></a>
## 입력 장치가 바뀔 때

게임이 받은 마지막 유효 입력을 따른다. 패드가 여러 대면 마지막으로 조작한 패드가 기준이다. 작은 스틱 떨림이나 키 반복으로 전환하지 않는다. 표시가 바뀌어도 확인 위치는 아래, 취소는 오른쪽이다.

| 게임에 들어온 정보 | 확인과 취소 | 어깨와 트리거 |
|---|---|---|
| Xbox, XInput, ROG Ally, Legion Go 양쪽, MSI Claw | 초록 A, 빨강 B | LB/RB, LT/RT |
| Steam Deck 이름을 확인 | 흰 A, B | L1/R1, L2/R2 |
| DualShock 4 | 파란 십자, 빨간 원 | L1/R1, L2/R2 |
| DualSense | 밝은 버튼에 짙은 십자, 원 | L1/R1, L2/R2 |
| Switch 배열 | 흰 B, A | L/R, ZL/ZR |
| 배열을 알 수 없음 | 네 버튼 중 누를 위치만 금색 | 공통 LB/RB, LT/RT |
| 키보드·마우스 | Enter 또는 Space, Esc. 클릭이 가능한 대화에는 왼쪽 버튼도 표시 | Q/E, PageUp/PageDown |

기기 이름과 원래 이름, 지원되는 제조사·제품 번호를 함께 쓴다. 게임이 가상 Xbox 패드만 받으면 외장 패드와 내장 패드의 구별이나 실물 각인 및 사용자 재지정까지 복원할 수 없다. 터치패드나 데스크톱 모드가 마우스를 보내면 마우스 안내가 나온다. 차트에서는 휠 한 칸이 봉 10개, 페이지 키 한 번이 72개다.

<a id="s731"></a>
## 월세와 건강 선택

영수증에서 이번 달 월세는 이미 반영한 지출이다. 다음 월세는 현재 집의 한 달치 월세와 지금 가진 현금을 비교한다. 음수 잔액에는 밀린 돈이 이미 들어 있으므로 한 번만 센다. 급여·식비·이자를 포함한 체험판의 생활비 예상은 별도다. 자유시간 이후에는 현재 현금으로 비교를 다시 하고 마감한 내역은 유지한다. 월세가 없거나 마지막 달이면 다음 월세를 표시하지 않는다.

- 방향키로 월세 목표를 선택해도 돈은 움직이지 않는다. ‘자세히’에서 취소하면 같은 영수증과 버튼으로 돌아온다. 확인 저장에 실패한 경우 취소로 정산을 건너뛸 수 없다.
- 몸과 마음의 경고 장면 8개와 지하철 장면에서 선택 직후 체력·멘탈을 표시한다. 기존 한계 구간으로 수치가 떨어지거나 구간 안에서 더 나빠질 때는 경고 문구도 붙인다. 식사와 주간 회복은 이 수치에 포함하지 않는다. 수치와 설명은 해당 선택지에 속하며 별도 포커스를 받지 않는다.
- 일반 대화에서는 선택 직후 더 나빠져 20 미만이 되는 항목에만 경고를 붙인다. 19에서 18로 내려가면 경고하고, 19에서 19로 유지되거나 20까지 회복되면 경고하지 않는다. 체력·멘탈이 함께 위험하면 둘 다 표시한다.
- 왼쪽은 행동과 몸 상태, 오른쪽은 비용과 지출 후 여유 또는 부족액이다. 설명 위에서도 같은 버튼의 클릭 방지와 길게 누르기가 적용된다. 결과 첫 쪽 하단은 실제 체력·멘탈 증감만, 기존 영수증은 마지막 문단에 행동과 실제 금액을 표시한다. 결과를 불러올 때 증감을 다시 띄우지 않는다. [화면과 입력 확인](queue_archive/ORDER-731-BODY.md)

**2026-12-16 확인** Godot 4.6.2에서 첫 정산 현금 398,800원과 월세 650,000원의 차이는 251,200원이었다. 2월에 127,700원이 밀린 경우 다음 월세까지 777,700원이 필요했다. 아래는 각 장면에서 선택 하나를 바꾼 뒤 같은 방식으로 플레이한 한국어 자동 진행 결과다. 최종 주차는 표본별 관찰값이다.

| 장면 | 선택 | 직후 체력 | 직후 멘탈 | 주말 체력 | 마친 주 |
|---|---|---|---|---|---|
| 37주 | 강행 | 8 → 2 | 66 → 58 | 2 | 39 |
| 37주 | 이틀 휴식 | 8 → 16 | 66 → 84 | 19 | 240 |
| 161주 | 미루기 | 10 → 5 | 64 → 61 | 2 | 163 |
| 161주 | 진료 | 10 → 15 | 64 → 62 | 15 | 201 |

네 경로에서 이전의 같은 플레이와 643주 마감 수치(현금·체력·멘탈), 선택 700건과 종료 시점이 일치했다. 체험판 5언어 완주와 이어하기를 확인했다. 별도 조건을 설정한 화면 검사에서 5언어별 월세·목표·건강 두 장면(960×600, 1280×800)과 정산 상세·부분 기록·저장 실패(1280×800) 55장을 확인했다. 가상 패드로 동선을 검사했다. 실기와 초면 플레이어의 이해도는 별도다.

<a id="e731"></a>
## 결말을 끝까지 읽는 조작

확인은 패드 아래쪽 버튼, Enter, Space 또는 클릭이다. 첫 장면부터 크레디트까지 순서대로 넘긴다. 지연의 서랍 장면이 있는 회차는 이 장면을 거쳐 후일담으로 간다. 이후 이동 버튼은 화면 아래에 고정된다. 왼쪽 스틱이나 방향키의 위아래와 마우스 휠로 본문을 읽고 좌우로 버튼을 고른다. 이전·다음 단축키는 화면에 표시한 좌우 트리거다.

| 쪽 | 처음 선택된 버튼 | 확인할 내용 |
|---|---|---|
| 3 | 자세히 | 긴 후일담의 마지막 줄까지 내려가도 이전·다음이 보인다. |
| 4 | 마지막 장 | 재직 주수, 알바 횟수, 직접 지킨 약속과 주차별 연락을 확인한다. |
| 5 | 마지막 기록 | 수첩에 남긴 답과 5년의 의미를 읽는다. |
| 6 | 이전 | 결과 복사, 다시 시작, 메인 메뉴는 직접 선택한다. 오른쪽 트리거로도 재시작되지 않는다. |

**기록의 범위** 재직 주수는 직장이 기록된 주간 처리 내역에서, 알바는 매주 완료한 횟수에서 읽는다. 두 수치는 겹칠 수 있다. 연락처·자유시간의 직접 활동과 이야기에서 확인한 문자·통화는 따로 표시한다. 같은 사건의 선택이 여러 저장 항목에 남아도 한 번만 읽는다. 오래된 저장에서 알 수 없는 수치는 대시로 표시한다. 달력이 이듬해로 넘어간 저장도 기록 마지막 주를 기준으로 표시한다. 식비 부족이나 알바 기록은 생활 쪽에 남기고 수첩의 답은 마지막 장에 둔다. 조기 결말에는 5년을 채웠다는 문구를 쓰지 않는다.

**2026-12-16 확인** Godot 4.6.2에서 [기존 30회](queue_archive/ORDER-731-FULL-30.md)의 마지막 자동 저장을 다섯 언어로 다시 열었다. 150건 모두 가상 패드 확인으로 여섯 쪽을 순서대로 열었고 넘치는 본문은 방향키로 끝에 닿았다. 한국어 완주 24건에서 알바 횟수가 이전 플레이 기록과 일치했다. 지연에게 문자를 보낸 23건만 66주 연락을 보여 줬다. 식비가 부족했던 14건도 선택한 수첩 내용을 읽을 수 있었다. 첫 장면 본문은 6종에서 15종으로 늘었다. 금액 차이를 제외하면 11종이다. 실제 분기 수와는 구분한다.

같은 시작 조건으로 10유형을 각각 한 번씩 새로 진행했다. 8회는 240주, 과로 163주와 손실 추격 204주는 조기 종료였다. 기존 회차와 종료 주차, 결말, 저장된 자산 비교 시점의 값은 모두 일치했다. 새 게임은 한국어 자동 입력이다. 이후 문장과 표시를 다듬고 저장 재생으로 확인했다. 지연 1번은 960×600과 1280×800에서 다섯 언어를 렌더링했다. 한국어·영어는 5년 차 두 경로의 회상, 카페 이동, 마지막 연락과 후일담까지 화면으로 검사했다. 실물 패드로 장시간 읽는 느낌과 처음 보는 사람의 이해도는 별도 확인한다. 다음은 첫 정산 월세와 37주 차 건강 선택이다.

<a id="tables840"></a>
## Gangnam club, Jeongseon and the brokerage

With a USB DualSense on macOS, Godot 4.6.2 identified one PlayStation pad without a brand override. A player exercised the face buttons, arrows, shoulder buttons, triggers and both sticks in an isolated input window. All 96 observed digital presses had a matching release, with no second press before a release. The 29 analog threshold crossings included both triggers. South activated confirm, East activated cancel. The player felt vibration. The test issued separate 80 ms and 140 ms pulses and verified a zero command after each stop. This covers one wired controller. Bluetooth, reconnect, sustained comfort and the other physical devices remain open.

With the pad detected and haptics muted, MarketPadCheck injected inputs into the live views. Its 374 assertions per configuration passed at 1280×800 in Korean and Simplified Chinese and at 960×600 in English, Japanese and Traditional Chinese. The checks covered a single focus after leaving help, simultaneous shoulder inputs while reviewing an order, a bouncing R2 with several bets, eight portrait states, revisiting the earnings note, cancelling a review and cashing out the VIP match once. The hand-operated window and scripted views are separate checks. The first temporary input logger failed during teardown. A repeat with the observer removed and audio drained exited normally. The logger is outside the game.

L1 jumps to a published item on wide trading screens, R1 moves between the list and order ticket. Narrow views change tabs. Return from a report restores focus to its button. R2 deals in baccarat and takes the selected VIP action where indicated. In the club lobby L2 and R2 change the buy-in. The selected amount stays visible with the remaining cash. [Five-year results](BALANCE.md#tables840).

## Month-end free time

On the Seoul map, move left from the pin case to Seoul in Pairs. Choose a companion when available, then a starting point and a destination. Select two pieces with South, Enter, Space or a click to swap them. East or Esc releases a held piece before leaving the board. West or X places a piece. Help and Skip keep the story and photos. Only unaided solves count for records.

Return in another month with the same companion to take the other route. Both photos unlock a frame. View past trips on the map or through the Seoul scrapbook in My room.

Open a seasonal activity with a partner who can meet in Seoul and select the date. Decide who starts. Use the D-pad, left stick or arrow keys to move. South, Enter, Space or a click rotates a path tile with Daeun or switches a group of lights with Jiyeon. West or X gives a hint. North or Y restarts. East or Esc steps back. Leaving the date restores focus to its entry in the seasonal activity. Only unassisted solves can set a personal best.

At the Han River, Seongsu and Gangnam, move left from the first activity to reach the seasonal activity. In Myeongdong move right. Use the D-pad, left stick or arrows to aim. South, Enter, Space or a click selects a square, bottle, junction or building. West or X starts practice with a hint or replays the lights. North or Y resets the attempt. With reduced motion the sequence stays on screen until you confirm. East or Esc goes back one level.

On the map, move up from Myeongdong or Seongsu to open Souvenir pins. Rows are districts and columns are seasons, starting with spring. Select an earned pin to put it on the map in My room. Select it again to take it off. Leaving a game or the pin case restores the originating control.

In My room, start on the Seoul map. Move down to the two columns of activities and rewards. East or Esc returns to the summary. The collection shows photos from all runs. The Seoul scrapbook only shows this run.

Select People of Seoul during an outing. Move with the D-pad, left stick or arrow keys. Press South, Enter or Space to play the selected cell, or click it. West or X shows a hint. North or Y resets the board. East or Esc backs out one level. Returning from the notebook restores focus to People of Seoul. In Personal bests, open the Local notebook under Seoul. Choose a stamped location to set the map cover in My room. Select it again to restore the map.

Choose an outing on the Seoul map. After choosing what to do, select Take a photo. Aim with the D-pad, stick, arrow keys or mouse. West or X toggles a hint. South, Enter or Space takes the shot. Review it, retake it or choose Add to scrapbook. East or Esc returns to the outing. The river cooking photo requires a confirmed order.

Open Seoul scrapbook in My room to see this playthrough's photos. Left and Right move between photos. Select Display in my room to show a photo or a pair. When Visit again is available, it is selected first. Confirm to return alone or with the same companion. Confirm any new purchase separately. Photograph Seoul tracks the 16 hidden views collected across playthroughs.

Open Wardrobe in My room from the first month. The initial list shows what you own. Move up to the filter or the selected tab. Use Left and Right and confirm a category. Select a garment, glasses and a pin independently, then choose Wear this. Back discards the preview. Unseen endings have numbered slots. In a Seoul shop, focus previews an item. Confirm opens the price and remaining balance with Back selected. Cancel returns to that item, then to the district's shop button.

Open Rewards from My room or Personal bests. The first new item is selected. Move up from the first row to the current tab, then use Left or Right and confirm to change tabs. Focus previews an item. Press South, Enter or Space, or click an unlocked item, to apply it. Select an equipped frame, title or photo again to remove it. Change clothes and glasses in the wardrobe. East or Esc restores focus to Rewards on the previous page.

Open Personal bests in My room. Select Seoul, Work or Markets & bets. Focusing a Seoul activity shows its best scores and unassisted records for all three stages. The river also offers an endless ride after stage three. A missed gate ends the ride. Leaving early discards the attempt. For More neighborhoods, confirm an unlocked location and use Back to return to the same entry. Select a date before choosing an action. At the riverside, choose the cooking time and then confirm the price.

Open My room from the month-end summary. The first action opens the Seoul map. Select a marker with the D-pad or arrow keys, then press South, Enter or Space to visit. A click on the marker also opens the stop. East or Esc returns one screen at a time and restores focus to the room button on exit. Purchases open with Back or the option to reconsider selected.

Steer with Left and Right on the river. Confirm to stamp leather. In Myeongdong, the free memory game asks you to repeat a sequence of snacks. To buy a snack, choose Order street food, pick a dish and confirm the price. Back returns to the same dish without charging you. In Gangnam, select two pieces to swap them. East or Esc closes the preview, releases a held piece, then leaves the board on successive presses. A second click on the same piece also releases it. West or X offers a hint for the last two games. The camera uses the left stick or directions to aim, West or X for a hint and South or Enter/Space for the shutter. Each activity also supports the mouse.

## Paid shifts

During a story, LB or Q opens the passbook. Select a job and then a week. Select the same job and week to cancel. East closes the passbook and restores story focus. Each shift keeps one cursor. South picks and places parcels, scans and confirms goods, hands over an order at the destination or checks a slip. The left stick or D-pad moves one step. A held axis must return to neutral before the next step. Mouse controls support dragging parcels and clicking products, decisions, adjacent intersections and handover.

At clock-out, South continues booked work or leaves by default. Up and Down change the next optional job. RT or Page Down accepts the displayed job directly. Right and South are equivalent. East exits optional work. A fifth completion closes admission until the next week.

When a further shift risks exhausting Health or Mental, the first acceptance displays a warning and selects Clock out. RT cannot confirm it. Choose Right, then South to proceed, or make a separate deliberate click. An unsafe roster booking can be declined before the work starts. The next two highlighted delivery stops can be served in either order. Day and night shifts share checkout experience. After three clean shifts the scanner presents the expiry time directly. The passbook and the next job show relative physical and mental effort. When an evening commitment leaves only the short midnight load for shift five, the arrows disappear and Up or Down cannot change focus. RT still takes the quoted job. The overnight offer during hiring needs an explicit reply and work completion.

## Table controls

In baccarat, RT/R2/ZR deals the displayed total once when chips are on the table. Release before dealing again. West opens the chip selector, Left/Right changes its value, and South or East returns. The Deal row remains available with South. At the track, West selects Tip/Skip, directions move between them, South buys the displayed tip or skips the race, and North opens rules. Trifecta uses South to buy after three picks. Dai Sai displays the wager for the highlighted roll. Roulette retains LB then South for the outside-bet spin.

### Private race analysis

In the private stand before buying a ticket, press R3 or N, click Race analysis, or use West, Down and South. The two panels open on your first two picks. With fewer picks, the second panel first looks for a runner whose win odds have shortened sharply since opening. If several qualify, the shortest current quote comes first. If none qualifies, the best remaining course fit appears. Each panel starts with the latest replay on today's surface if available. The upper arrows change runners and the lower arrows browse up to six starts, newest first. The number beside the name is today's gate. The saddle in each replay carries the gate from that run.

Focus starts on Next horse in the left panel. A gold outline marks one button at a time. The footer describes the focused arrow, including a wrap from newest to oldest. Up and Down skip unavailable rows. With no replays, Down leads straight to Race card. Release a held stick before moving in the new view. The scout explains how the recorded turn fits today's going once the replay reaches 600 m to go.

Use the D-pad, stick or arrow keys to move and South, Enter or Space to select. West or X on the keyboard pauses or resumes. North or Y on the keyboard starts both replays with 850 m left. The bottom row also offers playback from the start and half speed. Reduced motion opens the comparison paused. East or Escape returns to the same ticket. A shortcut preserves the previous cursor. Entering through the tool row returns to Race analysis. Reviewing a run has no charge and does not change the tip, price, selections, current race or payout.

The ticket row cycles through Place, Win, Quinella, Trifecta and Exacta. For Exacta, pick first and second in order. East removes the last pick. After studying a replay, return to the general stand for a smaller ticket on the same race. The lineup and prices stay fixed.

In the full game, a third action can appear after Exit on the results screen. Move left from Next race to reach it. South sends the result to the current partner and returns focus to Exit. Replaying the race does not settle the ticket again. The automated checks cover a partner in Busan, an absent partner, undoing a selection and a single charge. The capture test waits for the live turn and the result screen separately.

## Release Position

Gangnam Dream is designed around one semantic command model rather than literal focus traversal. Keyboard, mouse, and gamepad may present different labels, but they must reach the same decisions and never change simulation results.

The current public release demo is `story_demo_rc` M01-M12 (48 internal weeks),
whose structure and scope have user GO. The recorded 24-week keyboard, mouse,
planner, AP, and CTA runs below belong to the legacy/internal `demo_rc` W1-W24 V2
compatibility and regression lane; they are not the identity or public-candidate
proof of `story_demo_rc`.

This automated evidence may continue to protect shared input and display behavior.
It is not sufficient to claim Steam "Full Controller Support": the current
`story_demo_rc` still needs the named physical Steam Deck/DualSense/Switch Pro
blind passes, suspend/resume, and Steam overlay verification at release-candidate
time.

## Input Contract

| Surface | Keyboard | Mouse | Xbox / Steam Deck | DualSense | Switch Pro | Evidence |
|---|---|---|---|---|---|---|
| Legacy `demo_rc` title to W24 CTA | PASS | PASS | Contract only | Contract only | Contract only | Real W1-W24 V2 keyboard and mouse regression routes; not current public-candidate identity |
| Splash and story guide | Any key to start, Enter/Esc in guide | Click prompts | A starts, LT/RT pages, B returns | Cross starts, L2/R2 pages, Circle returns | B starts, ZL/ZR pages, A returns | [1280×800 software-device input and focus review](agent_reviews/controller-ui-20261130.json) |
| Title load/archive pages | PageUp/PageDown, Q/E | Direct click | LT/RT pages, LB/RB archive tabs | L2/R2 pages, L1/R1 archive tabs | ZL/ZR pages, L/R archive tabs | Raw trigger edge and modal capture. Shoulders change tabs, R3 retains the separate legacy time command |
| VN choices | Arrows + Enter/Esc | Direct click | D-pad + South/East | D-pad + Cross/Circle | D-pad + B/A | StoryMode route and brand screenshots |
| Legacy/internal AP decision | Arrows + Enter | Direct click | D-pad + A/B | D-pad + Cross/Circle | D-pad + B/A | Preserved one-screen regression board, no scroll; not a public `story_demo_rc` layer |
| Fresh Seoul Cycle | Arrows, Enter/Esc | Direct click | D-pad, A/B | D-pad, Cross/Circle | D-pad, B/A | Four local nodes; no fake trigger action |
| Legacy V2 planner | Arrows, Enter, X, Q/E | Direct click | D-pad, A/X, LB/RB | D-pad, Cross/Square, L1/R1 | D-pad, B/Y, L/R | Four-week planner, review, immutable reopen |
| Portrait contact phone | P, arrows, Enter/Esc, Q/E | Direct click | Y, D-pad, A/B, LB/RB | Triangle, D-pad, Cross/Circle, L1/R1 | X, D-pad, B/A, L/R | Messages/Contacts only, modal focus restore |
| Story settings/save pages | F10/Esc, PageUp/PageDown | Settings button | Menu/B, LT/RT save pages | Options/Circle, L2/R2 save pages | Plus/A, ZL/ZR save pages | Text/language/audio/motion/vibration gate, no scroll |
| Completion/month ledger | Y, PageUp/PageDown, Esc | Direct click | Y, LT/RT, B | Triangle, L2/R2, Circle | X, ZL/ZR, A | Triggers page only; never finish or exit |
| Casino hub and direct games | Q/E, PageUp/PageDown, X, Y, Enter, Esc | Direct click | LB/RB group, LT/RT stake, X/Y, A/B | L1/R1 group, L2/R2 stake, Square/Triangle, Cross/Circle | L/R group, ZL/ZR stake, Y/X, B/A | Nine scenes, 18 secondary routes, eight reversible major routes |
| Vibration | N/A | N/A | On/off + strength | On/off + strength | On/off + strength | Title/Main/Story persistence, immediate stop, named cue profiles; physical feel pending |

Physical-position names are canonical: South confirms, East cancels, West performs the contextual secondary action, and North opens details/rules. L1/R1 move between sibling tabs, groups, or action families; L2/R2 move a page or reversibly decrease/increase a coarse value. Except for a prepared baccarat deal, triggers never confirm, save, load, buy, commit, advance time, exit, or delete. `ControllerHints` owns all visible labels. No game scene may hardcode Xbox letters.

The keyboard equivalent is equally semantic: `Enter` confirms, `Esc` backs out, `X` performs the contextual secondary action, `Y` opens rules/details, `Q/E` change groups, `PageUp/PageDown` move pages or coarse values, `F10` opens settings, and `N` advances a finished week. Analog triggers press at `0.55`, re-arm only below `0.35`, and produce exactly one change per press. Keyboard input immediately replaces pad letters in visible hints.

Legacy/internal `demo_rc` W1-W24 V2 keyboard-only regression evidence:

```text
DEMO_INPUT_RUN_OK device=keyboard weeks=24 inputs=1101 events=59
start_job=unemployed end_job=job_01 axes=15/24
key_events=2206 mouse_events=0 cutoff=cta
```

Legacy/internal `demo_rc` W1-W24 V2 mouse-only regression evidence:

```text
DEMO_INPUT_RUN_OK device=mouse weeks=24 inputs=1035 events=59
start_job=unemployed end_job=job_01 axes=15/24
key_events=0 mouse_events=3111 cutoff=cta
```

The legacy mouse run exposed a clipped month-summary progression button. The
summary is now a single no-scroll surface and the legacy W24 CTA remains fully
visible at 1280x800. This preserved regression does not redefine the public demo.

## Display Contract

| Output | Aspect | Automated render | Result | Notes |
|---|---:|---:|---|---|
| 960x600 | 16:10 | Settings, AP, Living Scene | PASS | Minimum free-window contract; functional layout, not a handheld readability target |
| 1280x720 | 16:9 | Settings, AP, Living Scene | PASS | Low-height reference; hardware spot pass still required |
| 1280x800 | 16:10 | Repeated legacy V2 and Steam Deck regression QA | PASS | Primary Deck reference; public `story_demo_rc` candidate pass remains separate |
| 1600x900 | 16:9 | Settings, AP, Living Scene | PASS | Common desktop window size |
| 1920x1080 | 16:9 | Settings, AP, Living Scene, three glyph families | PASS | TV safe margin enforced |
| 2560x1440 | 16:9 | Settings, AP, Living Scene | PASS | Same command hierarchy |
| 3440x1440 | 21:9 | Settings, AP, Living Scene | PASS | Background view expands; decisions remain in safe composition |
| 3840x2160 | 16:9 | Settings, AP, Living Scene | PASS | UI/text geometry is sharp; raster-master enlargement is tracked separately |

The project uses an 800-pixel logical-height canvas and expands horizontally. UI scales with output resolution, while background art uses cover framing. Story text, portraits, and controls must remain inside a 2.5% TV-safe rectangle. Ultrawide may reveal additional environment but must never reveal hidden UI, offstage actors, or branch-dependent art.

Window settings expose:

- Windowed, borderless window, and fullscreen modes.
- 960x600, 1280x720, 1280x800, 1600x900, 1920x1080, 2560x1440, 3440x1440, and 3840x2160 window sizes.
- Reduce Motion.
- Vibration on/off and strength.
- Music and SFX levels plus language selection.

## Accessibility and Motion

Reduce Motion stops camera drift and portrait breathing, reduces weather speed and fireworks, and preserves all information. It does not remove rain/snow identity or alter timing and choices.

Story text has Small, Default, and Large levels. The event-scene settings hub applies them immediately and can switch the active language without leaving the scene. While open it freezes prose, AUTO, direction timing, and timed choices; closing restores the exact choice focus and countdown remainder. KO/EN 1280x720 and 1280x800 renders must keep every control and the Large body text inside the viewport without a scroll surface.

Rain and snow use canvas-UV-correct downward movement. `LivingSceneCheck` locks the shader sign and `ScreenshotQA` compares real rain frames; the current probe found a best displacement of `+24 px` downward with `0.9507` correlation.

Vibration is limited to named meaningful commits, danger/results, and sparse physical beats. Ambient navigation, focus, tabs, page movement, prose advance, hover, value preview, looping weather, and failed or disabled actions remain silent. Turning vibration off or setting strength to zero immediately stops an in-flight cue; all information remains visible and audible without haptics.

## Story interactions

When South, Enter or Space reveals answers, allow 200 ms between presses before confirming the first answer. Continued rapid presses restart this interval. Moving focus lets the player confirm immediately, even while the answers fade in. Apply the same protection after the final photo or tracing action. A loaded choice starts ready for input and does not repeat the preceding interaction.

StoryPlaybackCheck covers rapid confirmation, first-frame D-pad navigation and a fresh press after a pause. ManualSaveCheck reloads three completed photo feeds and checks the knee scene before and after its result cut. It also reloads the legacy single-answer window in five languages. The demo driver uses directional input to reach the intended story answer. These tests inject events and leave hardware feel for a separate pass.

Single continuous actions such as handwriting, signing and scanning accept a fresh held confirm with the cursor anywhere. Releasing pauses progress. Keep deliberate choices and PIN digits reachable from the initial focus by D-pad and confirm. Show the active device’s confirm label at the point of use.

Register each new story interaction in `content/meta/hands_on_beats.json`. Every row, event variant and enabled result must finish in the gamepad playback check. New standalone gesture widgets in `scenes/fx/*Beat.gd` and scripts handling touch or relative mouse drags in `scenes/` or `ui_components/` need a played case. For a new menu or activity outside StoryMode, exercise its normal entry, primary action, cancel and return focus in the input matrix.

## Automated Gates

- `tools/run_hands_on_pad_check.py` drives the authored hand interactions. It checks the observed cases against the registry, sends D-pad and confirm events, and fails on an unplayed gesture widget.

`InputMatrixCheck.tscn` currently requires:

```text
INPUT_MATRIX_CHECK_OK modes=3 resolutions=8 brands=3
direct_scenes=9 direct_routes=18 major_routes=8 modal_routes=8 boundary_routes=16 invalid_routes=8
keyboard_tasks=10 action_sets=4

CONTROLLER_SEMANTIC_CHECK_OK surfaces=4 major_actions=2 raw_routes=8
trigger_gate=1 reconnect_gate=2 modal_leaks=0 vibration=1
```

The ten keyboard tasks do more than toggle a control: Blackjack deals, Baccarat places a Player bet and deals, Slots starts the reels, Roulette stages a bet and spins, Big Wheel selects and spins, Dai Sai selects and rolls, Holdem buys in and deals, RaceTrack selects a horse and starts the race, the casino hub launches the highlighted table, and the resume assessment returns control to the AP surface. The same gate sends raw L2/R2 press, held jitter, and release events through all eight direct games. Each first-entry/rules tutorial consumes those edges without changing the hidden stake or buy-in. Seven tables clamp stake adjustments at both endpoints. Baccarat rejects an empty deal and charges a prepared wager once; an in-flight/result phase preserves value, money, round/session count, focus, phase, and visibility. A held trigger carried through disconnect/reconnect cannot fire until a neutral release has been observed, while a neutral reconnect preserves the first intentional press.

`ScreenshotQA --qa=display-matrix` passes in both Korean and English at 960x600, 1280x720, 1280x800, 1600x900, 1920x1080, 2560x1440, 3440x1440, and 3840x2160. Each of the sixteen runs captures title settings, a legacy `demo_rc` AP decision, and a StoryMode choice, and verifies exact PNG dimensions, TV-safe controls, active keyboard/controller focus, and distortion-free background cover. The 1080p passes also capture Xbox, PlayStation, and Nintendo title hints in both languages. These shared-surface renders remain regression evidence rather than a new public demo candidate.

This is a layout and routing result. The active AP stills, the sampled romance CG, and many world backgrounds are 1280x800 raster masters, so QHD and 4K currently use filtered enlargement rather than native high-resolution art. Native-master review remains a separate image-production gate and must not be inferred from a successful 4K screenshot.

## Remaining Hardware Gates

- Steam Deck LCD/OLED: cold boot, 30-minute controller-only current `story_demo_rc` M01-M06 pass, suspend/resume, overlay, on-screen keyboard, and battery/performance sample.
- DualSense over USB and Bluetooth: glyph detection, confirm/cancel, vibration intensity, reconnect, and no duplicate input.
- Switch Pro through Steam Input: Nintendo face labels, confirm/cancel orientation, reconnect, and rules/secondary actions.
- Mouse drag-resize at arbitrary in-between window sizes, including repeated resize while a modal is open.
- 4K television overscan/readability from normal sofa distance.

Until these passes are signed, store copy may say "controller-friendly design in progress" internally, but the Steam full-controller badge remains held.
