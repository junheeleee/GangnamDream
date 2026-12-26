# SCENE_DIRECTION.md — 씬 연출 디렉션 키 (스키마 + 연출 대본)

> 정본 결정(2026-07-07, 유저 승인): **애니메이션 제작 없이, Godot 네이티브 기능만으로 연출을 완성한다.**
> 연출 = 타이밍·소리·정적·정지화면의 카메라. 준거: Disco Elysium/Kentucky Route Zero. 반례: 감정 강요 QTE("Press F").
> 분담: 스키마·연출 대본(이 문서)=Claude / StoryMode 렌더러 구현·사운드 소스 선택=Codex (`docs/CODEX_QUEUE.md` 5.5).
> 이 문서는 연출 언어의 정본이지 전 구간 적용 완료 증거가 아니다. 데모에서 검증한
> 문법의 240주 확산과 A/V 동기화는
> [`USER-P0N`](queue_active/USER-P0N.md)이 소유한다.

---

## 1. 스키마 — 이벤트 JSON 루트의 선택적 `direction` 키

```json
{
  "id": "arc_father_passing",
  "direction": { "pace": "slow", "amb": "cut", "sting": "loss", "camera": "drift", "hold": 1.2 }
}
```

| 필드 | 값 | 의미 (구현 가이드) |
|---|---|---|
| `pace` | `"slow"` \| `"beat"` | slow=타이핑 속도 ~0.6배. beat=문단(\n\n) 사이 0.5~0.8s 정지. 둘 다 스킵 입력은 항상 허용 — 연출이 조작을 가두면 안 됨 |
| `amb` | `"cut"` \| `"duck"` | cut=씬 진입 시 앰비언스 페이드아웃(소리가 먼저 사라진다). duck=−8dB로 가라앉힘. 씬 종료 시 자동 복원 |
| `sting` | `"reveal"` \| `"loss"` \| `"cold"` | 원샷 스팅어 — 의도만 명명, 실제 사운드는 Codex 선택. reveal=진실이 드러나는 낮은 현. loss=상실. cold=서늘함(상철 계열). **BGM 재시작 금지** — 스팅어는 레이어 |
| `camera` | `"slow_zoom"` \| `"drift"` | 배경 정지화면의 Ken Burns — slow_zoom=중앙 1.00→1.04 (씬 길이에 걸쳐), drift=수평 미세 팬. 초상화에는 적용하지 않음(호흡 스케일 1~2%는 Codex 재량의 전역 옵션) |
| `hold` | 0.5~2.0 (초) | 본문 타이핑 완료 후 선택지 등장까지 강제 정적. **최대 2.0** — 그 이상은 연출이 아니라 구속 |
| `visual` | `"black_future"` | 플래시포워드 전용 장면 로컬 Black 2단계 상당. 실제 moral/save 값은 불변이며 다음 장면에서 즉시 복원 |

- dik 변주가 발화해도 direction은 동일 적용(장면 단위 속성).
- **audit 등록 필수**: 첫 사용 시 `tools/audit.py` `EVENT_ROOT_KEYS`에 `"direction"` 추가 + 필드/값 화이트리스트 검사 한 줄(미지의 값이 조용히 무시되는 클래스 방지).
- EN 오버레이에는 direction을 두지 않는다(게임플레이·연출 키는 KR 소스에만 — 기존 원칙).

## 2. 사용 규율 (설교 방지 5원칙의 연출판)

1. **전체 이벤트의 ~5% 이하, 아크 정점 비트에만.** 일상 이벤트에 slow를 걸면 화폐가치가 죽는다 — 희소성이 곧 효과다.
2. **감정을 명령하지 않는다.** slow+sting+hold 풀스택은 런 전체에서 3~4회만(아버지·대면·이혼급). 나머지는 1~2개 필드만.
3. **조작 존중**: 어떤 연출도 스킵/입력을 막지 않는다. hold만 예외(≤2s).
4. 어둠의 장면과 빛의 장면에 같은 수준의 연출을 준다(2원칙: 어둠의 문장 품질과 동일).

컨트롤러 진동은 위 `direction` JSON의 새 필드가 아니다. 화면·소리와 같은 이름 있는
선택 확정, 위험 도착, 결과, 물리 비트에만 `AudioManager`의 중앙 profile을 요청한다.
포커스·탭·페이지·일반 대사 진행에는 진동을 붙이지 않으며, 진동 OFF/0%에서도 모든
정보와 장면 순서가 같아야 한다. 세부 소유권은 `docs/AUDIO_QA.md`와
`docs/CONTROLLER_UX_STRATEGY.md`가 가진다.

## 3. 연출 대본 (1차 — 정점 비트 16장면)

| 이벤트 id | direction | 의도 |
|---|---|---|
| `arc_temptation_01` | `{"sting":"cold"}` | 12초 타이머가 이미 연출의 본체 — 봉투가 열리는 순간의 서늘함 한 음만 |
| `arc_sangchul_01_meet` → 두 전희 → `arc_sangchul_01_answer` | `{"pace":"slow","camera":"drift"}` → `{"pace":"slow","camera":"slow_zoom","hold":0.8}` | 같은 초봄 사무실에서 관찰과 불편한 호의를 쌓고 세 가지 `왜` 직전에만 가까워진다. 악역 스팅·판결 음악은 금지 |
| `arc_sangchul_deduction` → 두 증거 경로 → `arc_sangchul_deduction_decision` | `{"pace":"beat"}` → `{"pace":"beat","sting":"reveal"}` | 검색 중에는 현재 주거 룸톤만 유지하고, 사건번호·주소·대표자가 합쳐지는 최종 링크에서만 진실의 현을 연다 |
| `arc_sangchul_casino_invite` → 두 계산 경로 → `arc_sangchul_casino_decision` → `arc_sangchul_casino_arrival` | `{"pace":"beat"}` → 무스코어 | 현재 주거의 문자·내면 계산·답장은 같은 룸톤으로 이어지고 악역 음악을 쓰지 않는다. 수락 결과의 승차권과 명시적 버스 이동 뒤에만 정선 외관·거리음·대면 전신으로 전환한다 |
| `hyunsu_reunion_later` → 사진/기억 경로 → `hyunsu_reunion_meet` | 메시지 무스코어 → `intimate` | 현재 주거의 취업 메시지와 두 회상은 작은 원격 초상·룸톤만 유지한다. 토요일 국밥집 도착 뒤에만 전신 현수와 사람 소리·친밀한 음악을 연다 |
| `arc_father_06_confession` | `{"pace":"slow","amb":"duck"}` | 고백은 느리게, 세상은 반 발 물러나서 |
| `arc_sangchul_confrontation` | `{"pace":"slow","amb":"cut","sting":"cold","hold":1.5}` | 풀스택 ① — 게임의 척추 대면 |
| `arc_sangchul_reckoning` | `{"pace":"beat","sting":"reveal"}` | 정산의 박자 |
| `arc_father_passing` | `{"pace":"slow","amb":"cut","sting":"loss","camera":"drift","hold":2.0}` | 풀스택 ② — 소리가 먼저 사라진다 |
| `arc_daeun_02b_dream` | `{"amb":"duck"}` | "강남 못 가도 민준씨는" — 편의점 소음이 가라앉는 순간 |
| `arc_daeun_04_morning` (고백) | `{"pace":"slow","camera":"drift"}` | 느린 아침 |
| `arc_daeun_first_night_decision` | `{"pace":"slow","amb":"duck","camera":"slow_zoom"}` | 현재 집에서 두 전희를 지난 뒤에만 가까워진다. 창밖 비는 소리와 도시광으로만 남기고 실내 입자는 쓰지 않는다 |
| `arc_daeun_proposal_answer` | `{"pace":"slow","camera":"slow_zoom","hold":1.0}` | 반지 — 축적 두 링크를 지난 최종 선택에서만 줌 |
| `arc_daeun_wedding_day` | `{"camera":"slow_zoom","sting":"reveal"}` | 텅 빈/채워진 신랑석이 보이는 줌 |
| `arc_daeun_final_choice_decision` | `{"pace":"slow","amb":"cut","sting":"loss","hold":1.5}` | 풀스택 ③ — 부엌의 생활음을 지난 뒤 서류 위의 결혼 |
| `arc_jiyeon_verdict_decision` | `{"pace":"slow","amb":"duck","sting":"cold"}` | 아버지의 목소리와 지연의 두려움을 분리해 들은 뒤 내리는 심판 |
| `arc_season_sea_daeun_decision` | `{"pace":"slow","amb":"duck","camera":"slow_zoom","hold":1.4}` | KTX 전희를 끝내고 동해에 실제 도착한 뒤에만 다은의 해방을 보여준다 |
| `arc_season_sea_jiyeon_decision` | `{"pace":"slow","amb":"duck","camera":"slow_zoom","hold":1.4}` | 부산행 KTX 전희 뒤 해운대에서만 지연의 균열을 가까이 본다 |
| `arc_season_fireworks_daeun_decision` | `{"pace":"slow","amb":"duck","camera":"slow_zoom","hold":1.4}` | 발사 전 한강 정적을 보존하고 첫 폭발과 동시에 표정·빛을 연다 |
| `arc_season_fireworks_jiyeon_decision` | `{"pace":"slow","amb":"duck","camera":"slow_zoom","hold":1.4}` | 잡은 손을 축적한 뒤 첫 불꽃에서만 지연의 비무장 상태를 드러낸다 |
| `arc_jiyeon_y5_feelings` | `{"camera":"drift","amb":"duck"}` | 재회의 밤공기 |
| `arc_37_burn_or_light` | `{"pace":"beat"}` | 마지막 해의 자문 — 박자만 |
| `age_39_final` | `{"pace":"slow","hold":1.5}` | 5년의 끝, 정적 |
| `story_flashforward` | `{"pace":"slow","amb":"cut","sting":"cold","camera":"slow_zoom","hold":1.5,"visual":"black_future"}` | 풀스택 ④ — 아직 정해지지 않은 어두운 미래 가능성 |

- 후속 후보(2차): 밴드 전이 moral beat(엔진 레벨 — Codex 재량), chapter_cards(`camera:drift` 일괄). 데모 플래시포워드 풀스택 ④는 2026-07-10 완료.
- **로맨스 명장면 4종 예약**(ROMANCE_SYSTEM.md 7절 구현 시): 어머니의 밥상 `{"pace":"slow","amb":"duck"}` / 밤 버스 `{"camera":"drift","hold":1.5}` / 좁은 방 `{"amb":"cut","hold":1.5}` / 벚꽃(어둠 변주) `{"pace":"slow","sting":"cold"}`.
- 여름 바다와 불꽃축제의 전희 링크는 `drift`·`duck`까지만 허용한다. 바다 CG·해변 앰비언스와 불꽃 CG·파티클·폭발음은 각 최종 `..._decision` 이전에 시작하지 않는다.
- `arc_daeun_first_night`의 네 링크는 실제 `current_housing`을 유지한다. 창밖은 `city_light`, 소리는 `rain_room`, 실내 비 입자는 0이며 같은 앰비언스·스코어를 링크마다 되감지 않는다.
- 현수 재회의 세 메시지 링크는 실제 `current_housing`과 무스코어 룸톤을 유지한다. `hyunsu_comforted` 회상 문구는 과거 선택과 일치해야 하며 식당 도착 전에는 대면 전신·카페 앰비언스·실물 명함을 보여주지 않는다.
- 적용 방법: 위 id의 KR 이벤트에 `direction` 키 추가는 렌더러 구현과 **같은 커밋**에서(키만 먼저 넣으면 audit 미지 키 ERROR).

## 4. 구현 순서 (Codex)

1. `tools/audit.py` EVENT_ROOT_KEYS + direction 필드 검사 → 2. StoryMode 렌더러(pace/hold → 타이핑 엔진, amb → BGMPlayer, sting → AudioManager 레이어, camera → 배경 TextureRect 트윈) → 3. 위 대본 16장면 키 삽입 → 4. `ScreenshotQA --qa=story-en` + `BGMContinuityCheck`(sting이 BGM 재시작 안 함) + 대면/프로포즈 씬 직접 확인.

## 5. 240주 전환 원장 계약

`assets/scene_direction_manifest.json`이 런타임 전환의 기계 판독 정본이다.
`tools/scene_direction_catalog.py`가 한영 사건 1,565개, 노출 경계 166개,
배경 91종, 활동 7종, 엔딩 35종을 전수 분류한다.

- 사건 경계 의도는 `same_location`, `time_cut`, `explicit_move`,
  `memory_cut`, `remote`, `finale`, `none` 중 하나다.
- 같은 장소·원격·전환 없음은 새 장면처럼 와이프하지 않는다.
- 미등록 사건·배경은 산문이나 해시로 추론하지 않고 `none`으로 실패 닫힘
  처리하며 전체 감사가 미분류를 차단한다.
- `StoryMode`, `MainGame`, `LivingSceneLayer`는 같은 계약을 읽는다.
  화면과 오디오는 번역 문구나 독립 타이머로 장소를 추측하지 않는다.
- 활동 진입은 메인 HUD와 초점을 넘기고, 복귀 계약이 원래 표면·오디오·
  초점을 되돌린다. 엔딩은 각 결말의 `finale` 곡선을 사용한다.
- Reduce Motion은 장면 순서와 정보는 보존하되 카메라 이동·스케일을 0으로
  만들고 짧은 정적 페이드만 사용한다.

```bash
python3 tools/scene_direction_catalog.py
python3 tools/full_run_direction_audit.py
godot --headless --path . res://tools/SceneDirectionCheck.tscn
```

정상 속도 전환 피로·멀미·감정 타이밍과 실기기 성능은 자동 통과로 대신할 수
없으며 `USER-P0N`의 사람 게이트로 남는다.

## 6. 손조작 문법

> 결정: [DECISIONS 2026-12-01](DECISIONS.md) 패키징 단계·본편 토대. 배치표·작업 순서는 [ORDER-844](queue_active/ORDER-844.md), 등록부는 `content/meta/hands_on_beats.json`이 소유한다.

1. **손은 이미 고른 것을 한다.** 손조작은 선택을 대신하지 않는다. 고른 행동을 몸으로 실행하는 것이며 결과·수치를 바꾸지 않는다. 예외는 입력값이 이후 장면의 독자를 가질 때뿐이다(비밀번호).
2. **동사는 일곱 개다.** 쓰기·누르기(비밀번호)·건네기(계산대)·서명·답장·피드 넘기기·**두드리기**(사용자 승인 2026-12-22, 게임 전체에서 세 번만), 그리고 길게 눌러 결정. 새 동사는 사용자 승인 사항이다.
3. **같은 동사는 의미를 바꿔 돌아온다.** 비밀번호는 마지막 50만원 → 대포통장 → 친구에게 송금 → 마지막 계약으로 이어진다. 수첩은 프롤로그 → 연말 → 마지막 줄로, 서명은 돌려준 돈 → 남의 이름 칸 → 보증 → 내 이름으로 돌아온다. 돌아올 때는 같은 소품·같은 소리를 쓰고 계절·조명·손때만 바꾼다.
4. **감정을 명령하지 않는다.** 슬픔·사과·포옹을 버튼으로 시키지 않는다. 몸이 하는 사무적 행위만 손에 준다(1절 "Press F" 반례).
5. **선택에 묶인다.** 선택지에 묶인 손조작은 그 선택을 고른 판에서만 열린다. 고르지 않은 길의 손은 보이지 않는다.
6. **언제나 건너뛸 수 있다.** 진행 입력은 즉시 완료한다. "조작 단순화" 설정에서는 자동으로 완료한다. 패드·마우스·키보드·터치가 같은 결과를 내고, 화면 키보드는 필요 없다.
7. **희소성.** 체험판 이후 장당 3~5회, 연속 두 달을 넘지 않는다. 연말 수첩은 예외다. 투자 매매판·도박판은 이미 손의 활동이므로 세지 않는다. `[첫 실행 재조정]`
8. **장면 층의 날씨는 바깥에만 있다.** 비·눈은 `outdoor` 배경이나 실내에서 보이는 창 영역에만 그린다. 산문이나 배경 원화가 날씨를 말할 때만 켠다.
