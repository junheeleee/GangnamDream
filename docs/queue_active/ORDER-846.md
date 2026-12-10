# ORDER-846 — 사실 장부: 장면 전제를 게임 변수로

#### [ ] ORDER-846 · 사실 장부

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
- 고정 장면은 절대 막지 않는다. 일정이 비면 이야기가 끊긴다. 고정 장면은 `variant`나 `hide_choice`만 쓴다.
- 모름(옛 저장)은 `variant`면 대체 문단, `block`이면 막지 않음, `hide_choice`면 숨기지 않음.

### F4. 경과 시간 자리표시자

글에 박힌 “10개월” 같은 숫자를 계산으로 바꾼다. `{since:arc_intro_03_sns}` → 한국어 “8개월”, 영어 “eight months”, 일본어 “8か月”, 중국어 “8个月/8個月”. 4주 미만은 “몇 주”, 4주 이상은 달, 48주 이상은 해 단위. 번역 원장 검사가 자리표시자를 숫자로 세지 않게 예외를 둔다.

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
