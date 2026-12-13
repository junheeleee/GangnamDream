# 직업과 다섯 해

## Codex 의견 (2026-12-11) · 첫해 262판 공개 검토

[x] 본편 승계·장부·전화·반복·산책. [네 경로와 5언어 결과](../queue_archive/ORDER-844-DEC10-PLAYTEST.md#codex-의견-2026-12-11--첫해-262판-공개-검토).

[공개 후보·창업 경로](../queue_archive/ORDER-844-DEC11-FINAL.md).

[x] 표적 감사에 엔진 720초 제한과 저장 검사 완료 표식을 적용했다. 10슬롯 검증.

### 2026-12-13 · 직업과 다섯 해

[x] 사용자 요청. 같은 입력으로 240주를 다시 플레이하고 직업별 결정, 현금, 근무와 결말을 대조한다. 주 5회 유지. 기존 세이브와 첫해 채용을 보존한다.
만지는 파일: `systems/CareerLife.gd`, `locale/career_life.json`, `systems/CareerContract.gd`, `systems/JobSystem.gd`, `systems/LivingBudget.gd`, `systems/FullStoryFlow.gd`, `systems/GambleStakeLadder.gd`, `scenes/HoldemClub.gd`, `scenes/MainGame.gd`, `scenes/StoryMode.gd`, `scenes/ui/Passbook.gd`, `scenes/ui/WorkShift.gd`, `scenes/ui/ServiceShift.gd`, `autoloads/GameState.gd`, `autoloads/EventManager.gd`, `content/events{,_en,_ja,_zh-CN,_zh-TW}/{arc_daeun_married,life_events}.json`, `tools/CareerLifeCheck.gd`, `tools/CareerLifeCheck.tscn`, `tools/audit_scope.json`, `docs/queue_archive/ORDER-844-CAREER-LIVES.md`, `docs/BALANCE.md`, `docs/DECISIONS.md`, `docs/WORK_LOG.md`, `CLAUDE.md`, 이 사양과 큐.

### 비교한 결과

- 한국어 현실 난이도, 2026.12.13.6 Mac 본편 패키지. 타이틀부터 입력한 33판에서 7,512주 마감, 근무 8,417회, 별도 직업·생활 선택 398회. 같은 방침 29판은 23→25완주. 고정 배송과 편의점·한빛·창업 반대 선택 4판을 더해 총 29판이 240주와 엔딩 6쪽을 확인했다. 조기 종료는 생계 부족 38주, 과로 120주, 도박 중독 184주, 매각 210주 마감 뒤다.
- 174주에 6,756,804원인 두 판은 175주 추가 지출 없이 약속하고 완주했다. 99주 옵션 합류는 이후 강제 창고 근무 142→0회, 126주 전용 계약과 174주 재계약 이후 월 90→180만원. 191주 편의점 동업 뒤 한빛 전담팀 발령 없음. 소액 홀덤 표본은 145주 3판, 153주 2판. 도박 엔딩 ‘다음 판’은 이미 표시 분기가 있었다.
- 등록 직업 실험은 첫 주 지능 85·외모 60으로 채용 함수를 호출한 별도 표본이다. 정상 입사 접근성이나 전용 원고 15종의 증거로 해석하지 않는다. 조작 자동화는 피로도 설문과 다르다.
- CareerLifeCheck 5언어, CareerContractCheck, FounderContractCheck, GambleStakeLadderCheck, GambleSettlementCheck 통과. 통장·직업 선택·홀덤 5언어 3해상도 45화면과 데모 5언어 48주 종료·복원 확인. 본편용 검사기가 데모의 타이틀 복귀에서 대기해 데모 전용 YearOneDemoCheck로 재검증했다.
- 공동점주 계약의 저장 슬롯 10과 월별 회상 4회 디스크 재개 통과. ManualSaveCheck 전체는 W1 진행부터 실패했다. 원격 기준 e9b94a92f와 변경 후의 실패·스크립트 오류 441줄이 동일했다. 연쇄 실패 포함. 다음은 실제 직접 근무와 수동 저장 검사 진행 순서 대조, 68주 노선과 191주 출자 결정을 처음 보는 사람의 이해도 확인이다. 전체 감사와 출시 승인은 미확정.

최종 비교에서 직업 15종 모두 같은 직업 240주 유지 표본을 확보했다. 235주에 퇴사했던 개발자와 대기업 사원은 잔류로 한 번 더 비교했다. 직업·생활 전용 스크립트는 기존 원화 포맷터를 함께 쓰고, 근무 장부는 LivingBudget.WORK를 읽는다. 금액과 노동 규칙은 유지했다. 밸런스 밴드와 전략 발산 검사를 통과했다. tools/audit.py의 지적은 기준 15개에서 5개로 줄었다. 이번 범위 밖의 투자·첫해 타입 4곳과 기존 무효 사건 1개가 남았다. 중국어 감사는 기준과 같은 22건 미통과다. 초기 광범위 검사 결과를 전체 통과로 사용하지 않는다.
