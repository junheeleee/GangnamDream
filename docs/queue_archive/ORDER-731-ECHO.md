# 약속을 지킨 자리와 매도한 날

[x] 완료 — 만진 파일: `CLAUDE.md` `docs/CODEX_QUEUE.md` `docs/queue_active/ORDER-731.md` `docs/queue_archive/ORDER-731-ECHO.md` `docs/WORK_LOG.md` `docs/history/WORK_LOG_2026-12-07_day.md` `docs/queue_backlog/CLAUDE-CODEX-HANDOFF-2026-12-10.md` `systems/AfterChoice.gd` `systems/LifeReview.gd` `scenes/MainGame.gd` `scenes/fx/YearOneReading.gd` `tools/AfterChoiceCheck.gd` `tools/LifeReviewCheck.gd`

[열 판에서 확인한 반복](ORDER-731-DEPTH.md)을 줄인다. 4년 차 약속과 식사 뒤에 실제 간 곳과 대화한 사람을 구분한다. 투자 첫 장면은 정산과 그 뒤 내린 결정이 맞아야 열리게 한다. 기존 다섯 언어 원문만 사용한다. 선택 비용·정산·결말 판정·사진 해금은 보존한다. 다른 경로, 구 저장, 언어 변경, 반복 표시를 대조하고 데모 저장에서 본편을 잇는다.

[x] 완료 — 만진 파일: `locale/after_choice.json` · 사용자가 짚은 “날짜가 남았다”와 반대 선택의 추정 회상을 다섯 언어에서 걷어낸다. 추가 문안은 인계 문서에서 Claude에게 검수를 요청한다.

[x] 완료 — 만진 파일: `systems/LifePaths.gd` `systems/CareerAfterword.gd` · 강남대로에서 수첩에 쓰는 장면 전용 그림을 후일담에 재사용하지 않는다.

[x] 완료 — 만진 파일: `content/events/arc_chapter_themes.json` `content/events_en/arc_chapter_themes.json` `content/events_ja/arc_chapter_themes.json` `content/events_zh-CN/arc_chapter_themes.json` `content/events_zh-TW/arc_chapter_themes.json` `content/events/arc_year_close.json` `content/events_en/arc_year_close.json` `content/events_ja/arc_year_close.json` `content/events_zh-CN/arc_year_close.json` `content/events_zh-TW/arc_year_close.json` `content/meta/full_game_localization.json` `locale/jiyeon_speech.json` · 지연과 떨어져 지내는 동안의 저녁과 연말 회상에서 설명 문장을 덜고 기존 아버지 회상을 쓴다.

[x] 완료 — 만진 파일: `tools/full_game_volume_baseline.json` `content/meta/release_content_inventory.json` `docs/CONTENT_RATING_INVENTORY.md` · 4년 차 중반 256자, 후반 96자 감소와 검색 대상 불변을 대조한다.

[x] 완료 — 만진 파일: `assets/IMAGE_PROMPTS.md` `assets/interaction/studio_desk_clear_v1.png` `assets/interaction/studio_desk_clear_v1.png.import` `scenes/fx/StudioDesk.gd` `scenes/fx/StudioDesk.gd.uid` `scenes/fx/TraceWriteBeat.gd` `scenes/ui/JanuaryReceipt.gd` `tools/InteractionArtCheck.gd` `tools/HandsOnPlaybackCheck.gd` · 원룸 결산 때 책상과 공책 비율을 바로잡고 필기 시 두 면을 함께 확대한다.

[x] 완료 — 만진 파일: `tools/public_year_one_scope.json` · 1년 차에 원룸을 얻으면 연말 필기에서도 새 책상 배경이 필요하다.

## 2026년 12월 16일 · 실제 선택이 남긴 차이

지하철을 타고 다은을 만나 한 시간을 걸었는데 회상에서 식탁이 생겼고, 민준이 병동에 전화한 날에는 아버지의 병실이 나왔다. 154주의 짧은 회상에 편의점 앞과 잠시 앉을 수 있는 바깥 벤치를 썼다. 벤치는 통화 장소가 특정되지 않아 고른 그림이다. 문단 수가 달라지는 번역에서도 해당 대목이 끝나면 다시 닫힌 가게로 돌아온다. 168~169주에는 같이 먹었을 때만 국 이야기를 꺼내고 다은이 오지 않은 자리에 다은과 한 대화가 붙지 않는다. 병동에 갔을 때와 통화만 했을 때, 연락을 미뤘을 때를 190주 계단 장면에서 구별한다. 아버지가 살아 계신 경로와 사별한 경로의 회상이 섞이지 않게 했다.

지연의 부산 왕복 원고는 보관본이다. 4년 차의 실제 호출부와 4장 검사에서 이 경계를 확인했다. 보관본의 ‘빈 의자’와 본편의 ‘설명할 책임만 식탁에 남았다’ 등을 걷어 냈다. 새 대사 제안은 [Claude 검수용 문서](../queue_backlog/CLAUDE-CODEX-HANDOFF-2026-12-10.md)에서만 다룬다. 사건 검색 대상과 분량 검사에 등록된 결함 28건에는 변동이 없다.

### 깊이 3문과 재현 근거

|항목|측정값 또는 위치|
|---|---|
|도달 경로|FULL_GAME_RUNTIME_TRACE_RUN_OK profile=trade_cycle_s01 weeks=192 story_occurrences=163 ending=late_call product_go=HOLD human_density_gate=OPEN terminal_week=240|
|생산자와 독자|`systems/LifeDecisions.gd:43` ↔ `systems/LifeReview.gd:85`, `systems/LifeReview.gd:107`|
|바꾸는 상태|141주 −5,442,767원 → 142주 알림 끄기 → 240주 손실 다음 날|
|포기 시 잃는 것|매도 0주 → `tradeStart0` 240주, `_response` 0건|
|같은 자리의 경쟁|후일담 1/6 첫 장면 1개. 매도 손익과 실제 대응 또는 매수 일지|
|서사 위치와 계층|4.153→154, 4.167→168·169, 4.185→190 T2, 5.240 T1|
|닫는 것|열 판에서 같은 투자 첫 장면 2건 → 0건. 240주 재산·결말 변경 0건|

### 데모 48주 저장부터 240주까지

Godot 자동 입력을 사용했다. [직전 비교](ORDER-731-DEPTH.md)와 같은 10개 저장에서 각각 192주를 플레이했다. 도박 두 유형은 같은 10주 일자리 수락 저장을 썼다. 다은의 저녁 결과를 줄인 뒤 해당 경로도 다시 완주했다. 매주 기록한 상태와 결말 판정은 직전 10판과 모두 같았다. 새로 등장하는 지연 전용 저녁을 이 표에 넣지 않았다.

|유형|추정 분|후일담 첫 장면|
|---|---:|---|
|직장과 저축|236.3|내 차례를 기다리며|
|인간관계|257.6|벤치 끝자리|
|다은과의 연애|257.7|세 번째 초인종|
|지연과의 연애|252.9|집으로 가는 길|
|무리한 선택|244.0|다음 사람의 질문|
|회복|248.8|두 사람의 속도|
|매매 반복|242.2|손실 다음 날|
|과열 추적|235.5|내 매매 원칙|
|도박 숙련|264.4|내일이면 다시 부산|
|손실 추격|229.8|마지막 판의 물음표|

500자/분과 결정 6초 기준으로 중앙값은 246.4분이다. 미니게임과 데모를 뺀 추정치다. 7판이 4~6시간, 3판이 4시간 미만이다. 4년 차 같은 주에 같은 줄을 본 글자 수의 겹침은 45쌍 중앙값 69.4%다. 투자 두 유형도 84.3%에서 84.1%로, 본문 반복을 체감할 만큼 줄였다고 보기는 어렵다. 다음은 4년 차에 두 사람이 같은 사건을 겪어도 그 뒤 직접 할 수 있는 일을 달리하는 쪽이 우선이다.

### 화면과 검증

- 매도 뒤 1~3주 내의 주차·종류·순손익이 맞는 대답만 쓴다. 저장에서 복원한 숫자도 읽고, 미응답·반대 답·미래 기록을 구별한다. ‘날짜가 남았다’로 끝나던 추정 회상 3개는 제거했다. 184주 원칙은 실제 선택이 있을 때만 당시 문구를 인용한다.
- 강남대로 돌턱은 부동산 계약을 실행하지 않은 240주 야외 필기 장면에 남겼다. 투자 내역은 휴대폰 차트, 일터와 방은 각 장면의 실제 장소를 쓴다. 이전 저장 10개와 새 저장 10개에 5개 언어를 적용해 100건 모두 패드 입력 모의 검사에서 후일담 6장에 도달했다. 투자 두 경로는 1280×800에서 화면을 직접 확인했다.
- 원룸 책상은 기존 방 배경의 침대 오른쪽 책상을 기준으로 만들었다. 공책이 놓인 전경과 필기 때 모두 가운데 제본선과 양쪽 끝을 보인다. 1280×800 전경에서 왼장과 오른장 폭은 위 164.1/163.4, 중간 193.7/193.3, 아래 221.9/221.8픽셀이다. 연차 세 가지와 다섯 언어, 960×600·1280×800·1920×1080에서 펜 이동과 세 줄 영역을 총 45회 확인했다. 1년 체험판 배포 준비본 미디어 407개에 책상을 포함했다.
- L1은 관련 검사와 구 저장 복원, L2는 화면 대조와 동일 조건의 자동 입력이다. L3 사람의 플레이시간과 몰입 평가, Claude의 최종 문구 판정은 열어 둔다. 이번 집계는 일회성 비교다.
