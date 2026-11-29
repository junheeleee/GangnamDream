# ORDER-833 — W190 CG 후속 main CI 수리

## [x] 2026-11-29 완료 — W190 CI 수리 한 단위·일회성

main `453e68f`의 [전체 CI](https://github.com/junheeleee/GangnamDream/actions/runs/46193304895) 종료 확인: 정적 141128788270·엔진 141128788076 모두 success. 기존 수집 81장 순서 보존·W190 두 장 추가와 생성 목록 수리는 [제품 독립 검수](../agent_reviews/ORDER-833-W190-ci-20261129.json)에 결속한다. 이 기록 이후 커밋이나 PR #45의 CI를 뜻하지 않는다.

근거: 사용자 Claude 인계의 main CI 수리 지시. 출발 source `09bff2a5de54873212e449d346bb5eb19b2495c5`.
실제 run46184392902/46184934541/46185152548은 정적 success·엔진 전체감사 failure다.

### 판정과 정확한 소유

- W190 CG2는 장면 전체를 담는 T1 수집CG다. 타이밍 중간상태6과 달라 수집 제외로 감추지 않는다.
- 기존81장의 목록·순서·화면 번호를 보존하고 새2를 끝에 추가한다. CG전체89/수집83/타이밍전용6을 정확히 고정하며 `>=` 완화는 하지 않는다.
- 제품 변경은 `autoloads/ImageRegistry.gd`(W190 CG2의 사전 위치만), `tools/Chapter5FinaleRouteCheck.gd`(갤러리 계약/부정검사만), 생성물 `assets/mod_asset_manifest.json`·`docs/MODDING.md` 네 경로다. 생성기는 수정하지 않고 `python3 tools/generate_mod_manifest.py`로 재생성한다.
- 검사에 W190 전 source `78239d8`의 기존81 순서를 독립 결속한다. 기존81의 newline+LF SHA는 `6e3f9b8b03e5be7879f5fca84d23769f188a5745eb5ecd71fc4cbdb407dc9766`이다. 추가ID는 `cg_father_belongings_cafe_w190`·`cg_father_belongings_desk_w190` 두 개뿐이다.
- 운영 소유: 이 파일, 부모833, CODEX_QUEUE·CLAUDE·DECISIONS·WORK_LOG/해당 history, `docs/agent_reviews/ORDER-833-W190-ci-20261129.json`와 agent_review_decisions의 이 단위 기록만.

5언어 산문·선택·효과·저장형식/실제저장·공개demo·기존PNG·타이밍CG6·해금ID·Claude839~841/G4 파일/crypto_ghost는 불변이다. 기존81 순서 고정은 갤러리 표시 회귀 수리이지 새 장면·보상·슬롯 추가가 아니다.

### 검증과 닫는 범위

먼저 기존 `generate_mod_manifest --check`와 고립 Chapter5FinaleRouteCheck의 실패를 보존한다. 재생성2경로 exact delta, 기존81 순서와 신규2 tail/누락/중복/순서변이 거절, timing6 비수집·런타임 가용성을 확인한다. `mod_layer_audit`, 고립 ModLayer/Compile/Chapter5FinaleRoute/GalleryReplaySnapshot, context/queue/선택 영향·diff를 확인한다. 작성자와 다른 검수자가 실제 diff·원로그를 읽은 뒤 제품 커밋·정상push·실제 main CI를 추적한다.

이 단위는 W190 CI 수리만 닫는다. 전체833·사람/청취·최신PR45 검수·병합·출시 GO를 대신하지 않는다. PR45는 main 녹색 뒤 Claude의 main 병합·분기 녹색 확인을 거쳐 계보를 확인하고 `--no-ff` 병합한다.
