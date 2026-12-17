# 발령을 받는 날과 마지막 대화

[~] 확인 중. 만지는 파일은 `CLAUDE.md`, `docs/CODEX_QUEUE.md`, `docs/WORK_LOG.md`, `docs/CHOICE_CONSEQUENCE_SYSTEM.md`, 이 문서, `docs/CONTENT_RATING_INVENTORY.md`, `autoloads/GameState.gd`, `scenes/MainGame.gd`, `systems/{AfterChoice,FifthPromises,YearFourChoices,YearFiveChoices,Chapter5FinaleRoute,FullStoryFlow,LifeReview}.gd`, `systems/FifthPromises.gd.uid`, `locale/{after_choice,fifth_promises,year_five_choices}.json`, `content/events*/arc_chapter_themes.json`, `content/events/arc_drama.json`, `content/meta/*.json`, `assets/*manifest.json`, `assets/event_visual_contracts.json`, `tools/{AfterChoice,ChapterFourRelationship,Chapter5FinaleRoute,LifeReview}Check.gd`, `tools/*audit.py`, `tools/arc_flow_sim.py`, `tools/event_lifecycle.py`, `tools/full_game_volume_baseline.json`, `tools/audit_scope.json`, `tools/audit.sh`이다.

[열 판 비교](ORDER-731-THREADS.md) 이후 사용자 지시. 207주는 임시 권한으로 처음 회의를 맡는 날이다. 229주 탄원서와 235주 발령에서 앞서 한 일에 따라 다른 부탁을 받고 마지막 대화까지 이어지게 한다. 원래 선택과 수당, 책임, 계약 체결, 해고·퇴직 및 결말 판정은 보존한다. T2로 기존 회의실, 카페와 집의 연출에 잇고 새로 불러온 인물을 그 자리에 세우지 않는다. 같은 저장에서 한 선택만 바꾼 비교와 한국어 데모부터 이어 한 열 판을 구분한다. 문구 최종 검수는 Claude에게 인계한다. 12월 17일 사용자 지시로 [지연 연결](../queue_backlog/CLAUDE-CODEX-HANDOFF-2026-12-10.md#jiyeon-guard-20261216)도 진행한다. 말투 전환 이후의 식사와 회신, 서류 완비와 누락, 진료비와 연말, 마지막 연락을 확인한다.

## Claude 문구 검수 인계

[원고](../../locale/fifth_promises.json)와 이 절은 `codex/fifth-promises-copy`에서 먼저 볼 수 있다. 207주 clock·wait는 176주 주문 시각 확인·기다리기를 떠올린 경우다. teach는 후배를 맡았던 경우, rota는 그 밖의 회의다. direct와 log 중 고른 쪽만 235주 hand와 count로 이어진다. 거절·퇴직 시 새 팀을 지휘하지 않는다. 탄원서의 ink0~2는 서명·거절·보류 순이며 어머니께 말하거나 혼자 녹음한다. 아버지가 살아 계시면 늦은 전화에서 ride0~1로 돌아온다. 다은 결혼 장면은 219주에 남긴 부엌과 어머니의 요리 기록에 따라 kitchen 또는 stove로 답한다. 문장의 리듬, 경상도 말씨, 다은의 존댓말과 각 언어의 호칭을 확인해 줘. 마지막 판정 대기 중이다.

늦은 전화 중 연락망에서 빠졌거나 합계만 제출했다면 noRing과 noClock에서 그때의 버릇이 돌아온다. 탄원서를 늦게 만난 판은 later로 그날 밤을 회상한다.

지연과 서로 말을 놓은 부부가 새벽에 예전 문자를 다시 보는 결말에서 민준만 존댓말로 돌아갔다. oldReply와 closeReply의 한·일 말끝을 대조해 줘. 다른 세 언어는 두 답이 같다. 이별이나 원래 존댓말을 유지한 저장에는 적용하지 않는다.

지연과의 식사 뒤 회신, 다음 날 아버지 이야기, 서류 완비·누락 결과와 후속 원고는 인계 문서를 따랐다. 177주 단독 접수 영어 대사의 호칭 oppa와 중문 횟수, [240주 저녁 제안](../../locale/year_five_choices.json)의 jiyeon_meal을 함께 봐 줘. 지연이 대답하기 전이라 민준이 보낸 내용만 남는다. 153주와 164주는 서울 재회 전이다. 두 장면의 지연 전용 초고와 5년 차 별도 동의서 초고는 현재 이야기에 넣지 않았다.

## 새 장면 쓰기

한국어 사건과 엔딩은 새 ID, 별도 원고는 새 한국어 항목만 검사한다. 기존 ID의 수정과 사건 파일 간 이동, 다른 언어와 UI 번역은 제외한다. 따옴표 안의 대사와 서술을 구별한다. 마지막 문장이 교훈으로 끝나는지는 표현만으로 확정할 수 없으므로 경고가 뜨면 문맥을 확인한다. 검사는 원문을 바꾸거나 병합을 막지 않는다.

- `python3 tools/new_scene_korean_audit.py --self-test`로 예문과 현재 작업을 확인한다. 커밋 전에는 HEAD, 커밋 후에는 직전 커밋과 비교한다. 여러 커밋은 `--base`로 범위를 정한다. CI는 푸시 전 기준이나 PR의 공통 조상을 사용한다.
- 별도 저장소에서 기존 사건을 이동·수정하고 새 장면과 후속 원고에 표현 6곳을 넣었다. 커밋 전, 두 커밋을 묶은 푸시와 PR 입력에서 모두 6건을 찾았다. 기존 원고를 기준으로 변경이 없을 때는 0건이었다.
