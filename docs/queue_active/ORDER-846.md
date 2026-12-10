# ORDER-846 — 사실 장부: 장면 전제를 게임 변수로

#### [~] ORDER-846 · 사실 장부

**사용자 지시.**
- 2026-12-10: “기록장치만 만들게 아니라 실제 게임의 변수들로 만들어서 그걸 기록하고 백엔드에서 나중에 써먹는건 어때” · “이 게임을 시스템화 하고싶어” · “응 그 순서로 진행해”.

**출발점:** [장면 전제 원장 1년차](../queue_backlog/CLAUDE-CONSISTENCY-LEDGER-2026-12-10.md). 지금 원장(`content/meta/scene_presuppositions.json`)은 사후 검사다. 장면이 나온 뒤 틀렸다고 알려 줄 뿐이다. 이 오더는 같은 전제를 게임이 장면을 띄우기 **전에** 읽게 만든다.
**역할:** 코드(GameState·EventManager·StoryMode·MainGame·SaveManager)는 Codex. 원장의 실패 처리 판정, 대체 문단(5언어), 검수는 Claude.
**기여:** C6 본편 이야기 갈래, 출시 조건 “정합성”.

## 지금 있는 것 (12-10 확인)

- `DataRegistry.story_prerequisites_met(event_id, context)`: `story_rules.json`의 `logic.prerequisites`를 `all/any` 절로 판정한다. 연산자 `eq neq in not_in gte lte truthy falsy`.
- `MainGame._story_rule_context()`가 주는 값은 `turn`, `player.job`, `player.investment_skill`, `player.total_asset_value`, `cast.sangchul.affinity`, `flags`뿐이다.
- StoryMode는 `description_if_known`·`description_memory_if_known`을 플래그로 고른다.
- 없는 것: 어떤 장면을 **몇 주에** 봤는지, **몇 번째 선택**을 했는지, **누가 무엇을 아는지**.

## 만들 것

### F1. 사실 장부 (GameState, 저장 호환)

`GameState.story_facts` 사전 하나를 추가한다. 기본값 `{}`, 저장 키 추가만 하고 기존 키는 바꾸지 않는다.

```
story_facts = {
  "scenes": { "<event_id>": {"first_week": 15, "last_week": 15, "count": 1, "choice": 0} },
  "knows":  { "<person>": { "<fact_id>": 15 } }
}
```

- `scenes`: StoryMode 선택 확정과 `EventManager` 해결 경로 **둘 다**에서 쓴다. 쓰는 곳은 한 함수(`GameState.record_scene_fact(event_id, authored_index)`)로 모은다.
- `knows`: `story_rules.json` 선택 단위의 새 키 `facts.establish: [{"who": "daeun", "fact": "minjun_name"}]`가 쓴다. 생산자 없는 `knows` 조건은 정적 검사가 실패시킨다.
- 옛 저장: `<id>_seen` 플래그가 있으면 `scenes[id] = {"first_week": null, "count": 1, "choice": null}`로 채운다. 주와 선택을 모르는 항목은 “모름”이다. 모름에 걸린 조건은 아래 F3의 중립 처리로 간다.

### F2. 맥락 한 곳 (`StoryFacts.context(at_turn)`)

`_story_rule_context`를 공용 함수로 옮기고 원장과 같은 경로를 준다.

| 경로 | 값 |
|---|---|
| `week`, `month` | 현재 주, `(week-1)/4 % 12 + 1` |
| `money`, `assets`, `loans.*`, `holdings`, `inventory` | GameState 그대로 |
| `housing`, `job`, `health`, `mental` | GameState 그대로 (`job`은 `current_job.id`) |
| `cast.<who>.met`, `cast.<who>.stage` | `GameState.cast` |
| `flags` | 참인 플래그 집합 (`has`/`lacks`) |
| `seen` | `story_facts.scenes`의 키 |
| `chose` | `"<event_id>:<index>"` 집합 |
| `knows.<who>` | 그 사람이 아는 사실 집합 |
| `since.<event_id>` | 그 장면 첫 주부터 지난 주 수(모르면 null) |

연산자에 `has`, `lacks`, `contains`, `not_contains`를 더한다. `tools/scene_presupposition_audit.py`의 판정과 **같은 결과**여야 한다(F6 대조).

**사용자 예시(12-10): “scene 103이 발동되려면 a·b·c가 특정 조건을 성립하고 scene 10·50에서 특정 선택을 한 경우”.** F2 맥락으로 `story_rules.json`의 `logic.prerequisites`에 그대로 쓴다.

```json
{"all": [
  {"path": "cast.daeun.stage", "op": "eq", "value": "close"},
  {"path": "money", "op": "gte", "value": 3000000},
  {"path": "flags", "op": "lacks", "value": "father_passed"},
  {"path": "chose", "op": "has", "value": "scene_10:0"},
  {"path": "chose", "op": "has", "value": "scene_50:2"},
  {"path": "since.scene_10", "op": "gte", "value": 12}
]}
```

조건을 쌓을수록 그 장면을 보는 판이 줄어든다. F6에 **열린 비율**(54판 중 몇 판) 보고를 넣고, 정적 검사로 동시에 성립할 수 없는 조건 조합을 잡는다.

### F3. 전제 → 실행 (원장에 `on_fail` 추가)

원장의 각 검사에 실패 처리를 하나 붙인다. 기본은 `audit_only`(지금과 같음).

| `on_fail` | 런타임 동작 | 쓸 수 있는 곳 |
|---|---|---|
| `audit_only` | 아무것도 안 함, 검사만 | 전부 |
| `variant:<key>` | 인용 문단 대신 같은 사건의 대체 문단 `description_if_fact.<key>`를 쓴다 | 고정 장면 포함 전부 |
| `hide_choice:<n>` | 그 선택지를 숨긴다(최소 1개는 남아야 함) | 전부 |
| `block` | 그 사건을 예약·추첨 후보에서 뺀다 | 무작위·회수 사건만. 고정 일정 장면 금지 |

- **첫 적용 대상(12-10 2년차 원장):** `arc_jiyeon_03_offer` 선택 1·2의 결과가 번호를 처음 주고받는다. 측정 판 대부분은 1년차에 이미 번호를 교환했다(`jiyeon_shared_phone`). 선택 결과 단위의 변형(`result_text_if_fact.<key>`)이 필요하다. 지금 엔진은 선택 결과 변형이 없다.
- **적용 대기 목록(12-10, 1~3년차 원장에서 미룬 것).** 장부가 들어오면 아래를 원래 의도대로 되돌린다. 지금 원고는 “어느 판에도 맞는 중립 문장”으로 임시 처리돼 있다. 원래 문장은 각 커밋 직전 판에 있다.

  | 사건 | 지금(임시) | 장부로 할 일 | 조건 |
  |---|---|---|---|
  | `arc_jiyeon_03_offer` 선택 1·2 결과 | 번호를 처음 주고받음(대부분 판에서 재교환) | `result_text_if_fact` 변형 | `jiyeon_shared_phone` 있음 |
  | `arc_jaehyuk_aftermath` 선택 0 | “그때 모아 둔 자료를 꺼내 본다” | 원문 “경찰에 넘겼던 증거를 떠올린다”/“제출했던 자료의 사본” 복원 + `hide_choice:0` | `jaehyuk_reported` 없음이면 숨김 |
  | `arc_jaehyuk_aftermath` 선택 2 | “기사를 끝까지 읽는다”, “사람들이 하나씩 잃은 돈” | 원문 “피해자로서…”, “{name}의 돈도 그 안에” 복원 + `hide_choice:2` | 투자한 판만(`jaehyuk_refused` 없음) |
  | `arc_daeun_05_together` | “노트북 화면” | `variant`로 보유 종목 있는 판만 “투자 화면” | `holdings` 비어 있지 않음 |
  | `story_three_year` 선택 2 | “장보기, 운동, 공부” | `variant`로 직업 판은 “출근, 운동, 공부” | `job` 있음 |
  | `arc_daeun_hometown_2`, `…_table_daughter` | “반찬통에 담아 오던”, “{name}의 방으로” | `variant`로 그때 고시원이던 판만 “고시원으로” | 다은이 반찬을 가져오던 주의 `housing` |

  주의: `tools/audit.py`(선택지 검사, 약 1053행)는 `choices[].conditions`를 돈·능력치·몸 임계로만 허용한다. 12-10에 `flag` 조건으로 숨기려다 CI가 막았다. `hide_choice`는 사건 JSON의 `conditions`가 아니라 원장 `on_fail`로 구현하고, 숨긴 선택의 원래 인덱스는 그대로 둔다(저장·영수증 호환).
- 고정 장면은 절대 막지 않는다. 일정이 비면 이야기가 끊긴다. 고정 장면은 `variant`나 `hide_choice`만 쓴다.
- 모름(옛 저장)은 `variant`면 대체 문단, `block`이면 막지 않음, `hide_choice`면 숨기지 않음.

### F4. 경과 시간 자리표시자

글에 박힌 “10개월” 같은 숫자를 계산으로 바꾼다. `{since:arc_intro_03_sns}` → 한국어 “8개월”, 영어 “eight months”, 일본어 “8か月”, 중국어 “8个月/8個月”. 4주 미만은 “몇 주”, 4주 이상은 달, 48주 이상은 해 단위. 번역 원장 검사가 자리표시자를 숫자로 세지 않게 예외를 둔다.

- **적용 대기 목록(12-10).** 지금 원고는 숫자를 빼거나 측정값으로 고정해 두었다. 장부가 들어오면 자리표시자로 바꾼다.

  | 사건 | 지금 | 자리표시자 |
  |---|---|---|
  | `callback_medication_ignored_echo` | “그날 어머니가 보낸 문장”(원래 “석 달 전”, 실측 11주) | `{since:ignored_medication_signal}` |
  | `callback_sent_money_instead_echo` | “두 달 반 전”(실측 9주에 맞춘 고정값) | `{since:sent_money_instead}` |
  | `callback_daeun_married_echo` | “몇 달이 지났다” | `{since:arc_daeun_year3_apart}` |
  | `arc_quit_job` | “그동안의 출근과 야근”(원래 “몇 달”, 실측 1년 반 이상) | `{since:첫 출근}` |
  | `arc_35_alone` | “서울에 산 지 2년이 넘었다” | `{since:게임 시작}` |
  | `egg_gambling_mirror` | “처음 서울에 올라와”(원래 “5년 전”, 실측 2년 8개월) | `{since:게임 시작}` |

  시기 조건으로 막아 둔 회수도 장부의 경과로 바꿀 수 있다: `callback_jiyeon_took_money_weight`(“사고 다음 날”, 지금 `max_turn 30`) → 사고 뒤 1주 이내, `callback_jiyeon_got_angry_aftermath`(지금 `max_turn 30`) → 사고 뒤 몇 주 이내, `callback_shared_doubt_echo`(지금 `min_turn 76`) → 현수 재회 뒤.

### F5. 같은 장부를 읽는 곳 (뒤 단계)

연말 회고, 결말의 “사람들의 이후”, 지난 선택 회상은 지금 장면마다 플래그를 따로 뒤진다. F1~F2가 들어간 뒤 이들이 `story_facts`를 읽게 옮긴다. 이 오더에서는 목록만 만들고 옮기기는 별도 판단.

### F6. 검증

1. F1·F2만 넣은 상태(행동 변화 0)에서 `tools/run_consistency_probe.py` 54판을 돌린다. 프로브가 찍는 `seen/chose`와 `story_facts`가 일치하고, 원장 120개 검사의 런타임 판정과 `scene_presupposition_audit.py --runs` 판정이 같아야 한다.
2. 정적 검사 추가: `require` 경로가 F2 표에 있는지, `block`이 고정 장면에 없는지, `variant` 키가 사건에 있는지, `knows` 조건마다 생산자가 있는지.
3. F3 켠 뒤 54판 재측정: 위반 0, 일정 장면 누락 0, 각 `variant`·`hide_choice`가 실제로 한 번 이상 발동.
4. 저장: 옛 저장 3종(W12, W30, W47) 불러오기 → 모름 처리로 진행 가능.
5. 열린 비율: `scene_presupposition_audit.py --runs`가 조건 있는 사건마다 “열린 판 수 / 전체 판 수”를 출력한다. 0판인 사건과 조건끼리 모순인 사건은 실패, 5% 미만은 경고.

## 순서

1. Codex: F1·F2 (행동 변화 없음) + F6-1.
2. Claude: 1년차 120개 검사에 `on_fail`을 판정해 적고, 필요한 대체 문단을 5언어로 쓴다.
3. Codex: F3·F4 + F6-2~4.
4. Claude: 2~5년차 원장(연차별), 같은 방식으로 `on_fail`까지.

## 하지 않는 것

- 장면을 숨은 점수로 고르지 않는다. 사실은 “있었던 일”만 담고 호감도·도덕 점수를 새로 만들지 않는다.
- 플레이어 화면에 사실 장부를 그대로 보여 주지 않는다.
- 기존 플래그·저장 키 이름을 바꾸지 않는다.

## 완료 조건

- F1·F2·F3·F4 구현, F6 1~4 통과 기록.
- 1년차 120개 검사 모두 `on_fail` 판정 완료(대부분 `audit_only`로 남아도 됨, 판정 근거 한 줄).
- `docs/STORY_CONSISTENCY_SYSTEM.md`의 원장 절을 런타임 규칙으로 갱신.

### Codex 의견 (2026-12-10)

[x] F1·F2·F6-1. 장면 선택을 공용 해결 경로에서 기록하고 표현 선택은 본편에서 결과를 닫은 뒤 기존 읽기 영수증과 함께 기록한다. 옛 저장의 방문 플래그는 첫 주·선택 미상으로 복원한다. 장면 전제 원장 형식 변경은 필요하지 않았다.

맥 후보 e7a0a2a65의 W1~48 54판에서 장면 진입 3,664회·회차별 고유 선택 합계 3,492건을 대조했다. 런타임 조건 4,123개 판정이 독립 검사와 일치했다. 원장의 서로 다른 전제 104개가 실제 노출됐고 위반은 0이었다. F3·F4는 후속이다. [검증 근거](../queue_archive/ORDER-844-DEC10-PLAYTEST.md).

[x] F2·F6 재검증 — `systems/StoryFacts.gd`, `tools/StoryFactsCheck.gd`, `tools/scene_presupposition_audit.py`, `tools/story_fact_parity.py`. 최근 생활 기록을 판단하는 전제, 오타 경로·빈 실행 기록, W12·30·47 구 저장의 주차 미상을 확인한다. 전제 원장과 사건 문장은 Claude 소유다.
7개 판에서 연속 주에 같은 장소를 다시 찾으면 측정 로그가 두 번째 방문을 누락했다. `tools/ConsistencyProbe.gd`도 실제 장면 인스턴스를 구별하도록 수정한다.
측정 실행기 `tools/run_consistency_probe.py`의 상대 경로와 실패 종료 코드도 함께 검증한다.

54개 새 게임을 48주까지 다시 진행했다. 장면 진입 3,670회, 선택 3,493건, 장면 전제 조건 판정 4,125건을 별도 판독기와 대조했다. 서로 다른 111개 사건에서 전제 104개를 관찰했고 위반은 0건이다. 같은 장소 연속 방문, 빈 기록, 없는 경로, 발화자 지식 누락에 대한 실패 대조군도 확인했다. 원본은 `build/evidence/2026-12-10-846-runs/`에 있다.

#### F5 독자 목록

| 표면 | 현재 읽는 근거 | 장부를 연결할 때 지킬 점 |
|---|---|---|
| 연말 회고 후보와 이미지 | `GameState.build_year_scene_choices`, `_year_one_calendar_memory`의 실제 방문·선택, 연말에 저장한 선택 | 여러 번 만난 사람의 마지막 현장과 플레이어가 따로 고른 기억을 보존한다. |
| 결말 첫 장과 사람들의 이후 | `MainGame._resolved_ending_description`, `_ending_description_with_year_five`, `_ending_cast_epilogue`의 최종 관계와 계약·가족 이력 | 예전 만남만으로 혼인·재회·사망 여부를 추론하지 않는다. |
| 지난 선택을 읽는 장면과 갤러리 | `StoryMode._known_flag_condition_matches`, `_live_story_memory_condition_matches` 및 갤러리에 남긴 변주 | 처음 본 주와 선택이 미상인 옛 저장에서도 열 수 있어야 하며, 갤러리는 당시 문단을 복원한다. |

F5는 목록 작성 범위다. 기존 독자 동작은 유지했다. 1년차 전제의 `on_fail` 판정과 5언어 대체 문단은 아직 main에 없다.

[x] F6-5 첫해 조건 도달성 측정 — 만지는 파일: `tools/ConsistencyProbe.gd`, `tools/scene_presupposition_audit.py`, `docs/queue_active/ORDER-846.md`. 새 게임 54판에서 주차별 사건 전제의 실제 엔진 판정과 실제 노출을 구분하고, 조건의 후보 주 및 관찰하지 못한 기간을 함께 기록한다. 원장과 F3 실패 처리는 이 배치 밖이다.

[x] F6-1 마지막 선택 대조. `tools/story_fact_parity.py`에서 장부에만 추가된 선택과 잘못된 마지막 인덱스도 잡는다. 선택창 없이 ‘시작’을 누르는 장 카드는 실제 다음 주 저장 영수증에서 확인한다.
장 카드 시작 54회를 실제 주간 저장에서 추가 확인했다. 총 3,547개 고유 선택(일반 선택 화면 3,493개 포함)에서 집합과 마지막 선택이 모두 일치했다. 유령 선택·틀린 마지막 선택·카드 접수증 누락 대조군이 각각 실패했다.


54개 정책의 새 게임을 동일한 본편 `93a8d5518`에서 1~48주까지 실행했다. 2,592개 회차·주차 가운데 누락은 없었다. 전제 21개 중 첫해에 후보 주가 있는 사건은 6개였다. 37주 새 방 사건은 14판에서 전제가 성립하고 12판에서 보였다. 20~30주 직장·투자 사건은 44판에서 전제가 성립하고 30판에서 보였다. `people_s01`은 20~30주 내내 전제에 맞았으나 해당 장면을 보지 않았다.

홀덤 기술·직장 전문화·엘리트/인맥 전문화 후속 4개는 관찰한 첫해에 0판이었다. 이들의 조건 범위는 240주까지여서 첫해 표본 경고로 남겼다. 나머지 15개는 후보 주가 모두 49주 이후라 미관찰이다. 후보 기간 전체에서 0판이거나 증명된 모순이면 오류, 양수이면서 5% 미만이면 경고다. 사건 전제 21개와 인용 전제 240개의 정적 모순은 없었다. 별도 사실 장부 대조에서 54판의 장면 진입 3,670회·선택 3,547건·인용 조건 판정 4,125건이 일치했다.

재현은 `python3 tools/scene_presupposition_audit.py --runs <측정 폴더> --all-profiles`로 한다. 첫해 증거와 21개 사건별 표는 `build/evidence/2026-12-10-846-gates-frozen/README.md`와 같은 폴더의 `audit.json`에 있다. 검사창 종료 시 음원 해제 오류가 난 두 판은 공용 음원 정리 뒤 다시 실행했으며 채택한 54개 기록의 엔진 오류는 0건이다.
