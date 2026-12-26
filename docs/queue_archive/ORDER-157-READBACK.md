# ORDER-157 · 지연과 홀덤 선택 결과

## [x] 점심과 찻집, 출근길, 관전석

2026-12-27 · C1·C4. 이 문서와 docs/CODEX_QUEUE.md, docs/WORK_LOG.md, content/events_zh-CN 및 content/events_zh-TW의 arc_events.json과 arc_pre_ending.json, 네 번역의 holdem_events.json, content/meta/full_game_localization.json, tools/zh_translation_audit.py와 tools/full_game_localization_self_test.py를 맡는다.

- 18판에 나온 선택 결과 중 중국어 두 표기에서 지연을 이름으로 부르는지 확인한다. 홀덤에서는 말과 행동, 카드를 펼친 장면과 반응이 원문처럼 줄로 구분되는지 본다.
- 두 장의 에이스를 뜻하는 A와 남은 영어 단어를 가려낸다. 실제 번역 원장에서 사라진 항목을 시험용 자료로만 검사하면 놓치므로 저장소 원장도 확인한다.
- 선택, 효과, 말투 조건, 저장은 유지한다. 실제 선택 결과와 기록, 다시 보기용 문장을 다섯 언어로 대조하고, 바뀐 번역만 검사를 거쳐 원장에 기록한다. 원어민 검수는 별개다.

홀덤의 두 줄 변경이 포함되는 사행성·도박 검토 목록도 대조한다. content/meta/release_content_inventory.json과 docs/CONTENT_RATING_INVENTORY.md에서 대상과 분류를 유지하고 바뀐 내용의 지문만 갱신한다.

### 주간 점검용 다섯 줄
- 점심 뒤 다음 약속을 묻는 사람, 코트를 치운 사람, 통근 시간을 적은 사람은 지연이다. 세 결과의 중국어 간체·번체에 첫 주어로 智妍을 넣었다.
- 홀덤을 구경하던 사람이 말을 건넨 뒤 팔꿈치를 치는 대목과 에이스가 두 장 나온 뒤 웃는 대목을 네 번역에서 원문과 같은 줄로 나눴다. 중국어 검사에서는 이 결과의 첫 줄에서만 카드 두 장을 나타내는 A를 인정한다.
- Godot에서 실제 선택을 적용하고 기록·결과·다시 보기용 문장을 5개 언어로 55건 대조했다. 24건만 의도대로 달라졌다. 주차와 친밀도는 재현 조건이다. 이 수치는 장면 해금이나 화면 배치 검사 수가 아니다.
- 번역 8파일의 14칸 외에 선택 순서·효과·조건 변경이 없다. 일본어와 간체·번체 원장 12칸을 맞췄다. 18판에 나온 장면의 앞선 경고 31건 중 19건이 남았다. 6건·6건·7건 순이며 검출만으로 오역이라 단정하지 않는다.
- 사행성 대상 136건과 파일 37개가 같고 검토 목록의 내용 지문만 바뀌었다. 영향 검사 66건 통과. 저장소의 번역 원장에 사라진 문구가 다시 들어오면 검사한다. 근거는 build/schedule731/result157의 before.log·after.log·projected.log·reconcile.log·remaining.json·impact-receipts.json이다.
