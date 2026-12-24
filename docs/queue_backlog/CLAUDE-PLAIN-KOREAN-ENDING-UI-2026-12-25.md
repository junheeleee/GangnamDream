# 결말 화면·월말 수첩 문구 다시 쓰기 (Claude, 2026-12-25)

[쉬운 한국어 기준](CLAUDE-PLAIN-KOREAN-Y1-2026-12-23.md)으로 코드 안에 박혀 있던 문구 82개를 5개 국어로 고쳤다. 사건 원고가 아니라 `_tr`·`LocaleManager.ui` 문자열이라 지금까지 빠져 있었다.

## 무엇을 고쳤나

| 자리 | 개수 | 전 | 후 |
|---|---:|---|---|
| 인물 후일담 (`_ending_cast_epilogue`) | 26 | 임상철의 죄책감은 좋은 지렛대였다. | 임상철이 아버지 일로 미안해하는 걸 알고 그걸 이용했다. |
| 결말 한 줄 요약 (`_ending_run_summary`) | 39 | 다른 세계의 사람이 그를 선택했다. 강남은 그렇게 왔다. | 강남에 산다. 지연과 함께 사는 집이다. |
| 몸·밤 기록 (`_core_loop_v2_condition_metric`) | 6 | 생각은 남아도 잠은 왔다 | 생각이 많아도 잠은 잤다 |
| 다음 회차 힌트 | 4 | 다시 시작한다면, 아버지 전화를 먼저 받을 수 있을지 모른다... | 아버지에게 조금 더 일찍 전화했다면 어땠을까? |
| 투자 발자취·최고 자산 | 3 | 가격표 너머의 위험을 살피기 시작했다 | 사기 전에 얼마나 잃을 수 있는지부터 따졌다 |
| 월말 수첩 (`MonthCashRecall.gd`) | 4 | 금액 앞의 빼기표가 종이에 눌러쓴 자국처럼 남았다. | 앞에 붙은 빼기표를 다시 들여다봤다. |

영어 후일담은 한 화면에서 ‘I’와 ‘Minjun’이 섞여 있었다. 모두 ‘he’로 맞췄다. 그 가운데 세 줄은 한국어가 멀쩡해서 영어만 바꿨다.

## 넣는 법 (Codex)

1. `plain-korean/code_strings1.json`의 `before`를 파일에서 찾아 `after`의 ko·en으로 바꾼다. `count`는 그 문구가 나오는 횟수다.
2. `locale/ui_ja.json`, `ui_zh-CN.json`, `ui_zh-TW.json`은 한국어 문구가 키다. 옛 키를 새 한국어로 바꾸고 값도 같이 바꾼다.
3. `plain-korean/code_strings1_anchors.json`은 옛 문구를 외우고 있는 검사 두 개(`chapter4_causal_route_audit.py`, `chapter1_core_loop_v2_causal_ledger_check.py`)의 기준 문구다. 같은 커밋에서 바꾼다.
4. 번역 원장(`full_game_localization.json`)의 해시는 평소처럼 갱신한다.

main 사본에 넣고 정적 검사 75개를 돌렸다. 원래부터 실패하던 8개 말고 새 실패는 없다. 게임은 실행하지 않았다.

## 고치지 않은 것

- 월말 영수증 뒤에 붙는 글(`chapter_story`, `year_one_continuity`, `month_visits`, `rent_reserve`)과 `life_review`는 다 읽었다. 바로 읽히는 문장이라 그대로 둔다.
- `EndingSystem.gd`의 ‘마지막 서명·연락·행동·포기’ 카드 11개는 문제가 있는 말투지만, 이 카드를 여는 마지막 주 사건이 지금 일정표에 없다. 다시 쓸 일이 생기면 그때 고친다.
- `MainGame.gd`의 `_month_narration`, `_contact_flavor`, 주간 행동판 문구는 옛 화면 전용이라 건드리지 않았다.

다음은 `content/endings.json`의 결말 본문과 갈래 본문이다.
