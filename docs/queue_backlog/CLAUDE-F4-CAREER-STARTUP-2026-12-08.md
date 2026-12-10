# 직장·창업 마지막 계약 — 축소 설계 (Claude, 2026-12-08)

[844 F4](../queue_active/ORDER-844.md#f4-자본-사다리-claude-설계--835-구현)의 남은 두 경로다. 사용자 판정(12-02)은 “세 경로 모두 완성, 부동산 먼저”였다. 부동산 실행은 끝났다. 이 문서는 직장·창업을 **반려된 16+16편 구조 없이** 여는 방법을 정한다.

## 1. 왜 실행 장면만 켜면 안 되는가

- 직장 실행 `arc_y5_contract_execution_career`는 앞 장면을 전제한다. ‘조건부 접수본에서 지키겠다고 약속한 임시 직원’, ‘현수가 거절한 이름’, ‘민서가 내준 저녁’이 그 예다. 그 장면들은 [ORDER-112](../queue_archive/ORDER-112.md) L3에서 반려됐다.
- 창업 실행 `arc_y5_startup_contract_execution_c3`와 M60 카운트다운은 공동창업자·수진·인수사를 전제한다. 이 인물이 나오는 Y5 장면 6편은 모두 `author_only`이고, [ORDER-113](../queue_archive/ORDER-113.md) L3에서 전량 반려됐다.
- 반려 사유는 공통이다. 5년의 끝이 서류·날짜·인계표 기입으로 끝난다. 사람과 시간이 중심이어야 한다.

## 2. 원칙

1. **이미 켜진 장면의 선택을 진입 사실로 쓴다.** 새 M48~M53 사슬을 만들지 않는다.
2. **경로당 장면 3~4편.** 제안(M52) → 경계(M55, 창업만) → 실행(M59) → 카운트다운(M60).
3. **기존 원고를 살리되, 반려된 장면을 부르는 문장만 실제 사실로 바꾼다.** 1년차·2년차에서 쓴 방식이다.
4. 실행은 언제나 사람 하나를 잃게 한다. 30억이 누군가의 이름이나 몸을 지나간다는 자본 사다리 3칸 원칙과 같다.

## 3. 진입 사실

| 경로 | 필요 (실제 생산자) | 제외 |
|---|---|---|
| 직장 | 재직 중(`has_job`) + `got_promoted_orthodox`(`orthodox_promotion_mirror`) 또는 `headhunted`(`amb_headhunter_00`) | 퇴사·무직 판, 부동산 계약을 이미 접수한 판 |
| 창업 | `startup_founded`(`startup_opportunity`) + `startup_growing`(`startup_first_user_traction`) | `startup_exit`(이미 매각), `joined_startup`만 있는 판(남의 회사) |

두 경로는 상호 배타다. 부동산 M57 접수 영수증이 있으면 둘 다 열지 않는다. 둘 다 성립하면 창업이 먼저다(자기 이름이 걸린 회사이기 때문).

## 4. 장면 배치

| 월 | 직장 | 창업 |
|---|---|---|
| M52 | `arc_y5_contract_cover_career` → 팀장의 추천. 새 전담팀 책임자 자리. 원고에서 임시 직원·현수·민서 문장을 지우고, 승진 또는 헤드헌팅 장면에서 실제로 있었던 일 한 줄을 읽게 한다 | `arc_y5_startup_offer_c0` → 인수 제안. 공동창업자는 `startup_team_conflict` 선택에 따라 남아 있거나 떠난 사람이다 |
| M55 | (없음) | `arc_y5_startup_boundary_cofounder` → 공동창업자가 자기 몫과 팀의 비용을 말한다 |
| M59 | `arc_y5_contract_execution_career` → 발령·거절·퇴직 | `arc_y5_startup_contract_execution_c3` → 경보와 이체 |
| M60 | `arc_final_countdown_career_executed` → 환승역 세 저녁 | `arc_final_countdown_startup_executed` → 세 문 |

수진(고객사 담당)은 새 인물이 아니다. 창업 줄기의 첫 사용자 장면에 실제로 나오는지 먼저 확인하고, 나오지 않으면 원고에서 ‘첫 고객’으로 바꾼다. 직장 M60의 현수는 그대로 둔다. 현수 관계를 끊는 플래그가 없어 모든 판에서 연락이 닿는다.

## 5. 작업 순서

1. **직장 먼저.** 4편 중 3편(M52·M59·M60)의 KO·EN 원고 수정 → JA·ZH-CN·ZH-TW 원고 → 진입 배선(`systems/` 연차 모듈, StoryMode 리터럴 금지) → 실행·거절·퇴직 각 한 판 런타임 검사 → `event_lifecycle` 해제.
2. **창업.** 같은 절차로 4편.
3. 각 경로의 실행 판과 미실행 판이 M60에서 다른 결말에 닿는지 확인한다([844 F4](../queue_active/ORDER-844.md) 3번).
4. 반려된 나머지 장면(직장 13편, 창업 12편)은 켜지 않는다. 117·118은 출시 후 보류 그대로다.

## 6. 숫자

발령 월 30만원·12개월·이탈 600만원, 지분 20%·32억원은 원고 숫자 그대로 쓰고 `[첫 실행 재조정]`으로 둔다. 32억원 이체는 결말 시점 순자산을 30억 위로 올리는 유일한 창업 경로다. 직장 경로는 30억을 직접 주지 않는다(불변 규칙: 성실만으로는 보장하지 않는다). 직장 실행은 ‘조직이 빌려준 권한’과 사람 사이의 선택이고, 결말은 비강남 결말 쪽으로 간다.

## 7. 진행 (12-08)

- **직장 원고 완료.** M59 실행 장면에서 반려된 앞 장면을 부르던 문장(임시 직원의 조건부 약속, 현수의 거절, 민서의 저녁)을 M52 회의실과 ‘다섯 해 동안 회사에 내준 저녁’으로 바꿨다(KO·EN). M52 제안과 어긋나던 발령 수당(월 30만원)은 45만원으로 맞췄다. 세 장면(M52·M59·M60)의 JA·ZH-CN·ZH-TW 원고를 쓰고 접수 72건을 남겼다. 아직 `author_only`다.
- **배선은 부동산과 같은 방식으로 한다(정정).** 부동산은 5장 피날레 장부(`Chapter5FinaleRoute`)가 아니라 `content/meta/r3_story.json`(장면 id 표) + `systems/R3PropertySettlement.gd`(정산) + GameState의 `_r3_final_event`(W235 예치 → W238 보증 → W239 아버지 → W240 서명/귀환)와 `r3_story_receipts`(저장 안전 영수증)로 편성한다. 5장 장부는 투자 안전판·일반판 두 프로필만 소유한다. 직장은 같은 틀로 `content/meta/career_contract_story.json`(M52 제안·M59 실행·M60 카운트다운 id), `systems/CareerContract.gd`(진입 판정 §3, 수당·이탈금 계산), GameState의 주차 라우터 한 곳(W207 제안, W235 실행, W240 카운트다운)과 영수증 키 하나로 만든다. 저장 복원은 `_restore_r3_story_reads`처럼 실제로 적용된 선택만 이어 준다. 런타임 검사는 `tools/R3PropertyFinanceCheck.gd`를 본떠 실행·거절·퇴직 세 판과 저장 왕복을 확인한다.
- **엔딩 라우팅은 사전 승인 항목이다.** 실행 결과가 결말을 바꾸는 부분(844 F4 3번)은 사용자 12-02 ‘완성’ 판정을 근거로 하되, 바꾸는 결말 목록을 이 문서에 먼저 적고 착수한다. 직장 실행은 30억을 직접 만들지 않으므로, 결말은 기존 비강남 결말 안에서 변주(`description_if_known`)로 읽는 것을 기본으로 한다.

## 8. Codex 구현 사양 (직장, 12-08)

Claude가 원고·번역(§7)까지 마쳤다. 배선은 W195~W240의 5장 인과 경로(`CHAPTER5_CAUSAL_ROUTE`, 투자형 진입 W195), 5장 피날레 장부(투자 안전판 W221, 일반판 W224), 부동산 R3와 맞물려 저장 불변식이 많으므로 Codex가 맡는다.

1. **데이터.** `content/meta/career_contract_story.json`: `{"offer": "arc_y5_contract_cover_career", "execution": "arc_y5_contract_execution_career", "countdown": "arc_final_countdown_career_executed", "offer_week": 207, "execution_week": 235, "countdown_week": 240}`.
2. **진입(W207, 한 번).** §3 조건 + 5장 인과 경로·R3 예치·5장 피날레 진입이 없는 판. 진입 판정은 `systems/CareerContract.gd`의 순수 함수로 두고, GameState에 영수증 키 하나(`career_contract_receipts`, 주차별 `{event_id, choice_index}`)를 둔다. 플래그·출연진·구 저장으로 진입을 추론하지 않는다.
3. **실행(W235).** M52 영수증이 있는 판만. 선택 0 발령 수락: `monthly_income` +450,000원 `[첫 실행 재조정]`, 12개월 안 퇴사 시 600만원 차감. 선택 1 거절: 변화 없음. 선택 2 퇴직: 기존 퇴직 함수 사용. 세 선택 모두 영수증만 남기고 새 플래그를 만들지 않는다.
4. **카운트다운(W240).** 실행 선택 0을 고른 판만. 세 선택(회사·국밥집·집)은 결정 선택이며, 독자는 엔딩이다. 엔딩 변주(`description_if_known`) 원고는 Claude가 쓴다. 대상은 기존 비강남 결말(`stable_success`·`ordinary_life` 등) 안의 변주이며, `finish_run` 라우팅은 바꾸지 않는다. 변주 키와 결말 목록이 정해지면 Claude가 5언어로 쓴다.
5. **검사.** `tools/R3PropertyFinanceCheck.gd`를 본떠 진입·비진입, 실행 3선택, 카운트다운 3선택, W235/W240 저장 왕복, 부동산 판과의 상호 배타를 확인한다. `event_lifecycle`에서 세 id를 빼고 inventory·volume·director·audio·direction 원장을 갱신한다(2년차 장면 활성화 때와 같은 목록).

## Codex 의견 (2026-12-10)

[x] 본편 직장 계약. 같은 성실 시드 4판을 새 게임에서 240주까지 진행했다. 195주 헤드헌터 면담을 거절하면 207주 제안이 없었다. 면담한 세 판에서는 207주 회의실 → 235주 인사 창구로 이어졌다. 발령 수락 판은 240주 국밥집에서 현수를 만난 뒤 마지막 연락을 보냈다. 거절·퇴직 판은 기존 마지막 서명으로 이어졌다. 네 판의 엔딩은 모두 상철 청산이었다.

- 235주 같은 준비 저장(기존 월급 280만원)에서 수락 325만원·거절 280만원·퇴직 0원. 당일 현금 차감은 세 판 모두 0원. 수락 뒤 12개월 안에 퇴직하면 교육비 600만원을 한 번 차감했다. 5언어 선택지와 결과문, W235·W240 저장 왕복, 3개 저녁의 선택값, 부동산 예치 경로 회귀를 Godot에서 확인했다.
- Claude 원고 요청. `stable_success`·`ordinary_life`의 `description_if_known`에 `career_evening_company`(회사), `career_evening_soup`(현수와 국밥), `career_evening_home`(집) 세 키의 짧은 후일담을 5언어로 부탁한다. 엔딩 화면은 해당 판의 기존 관계·가족 본문 뒤에 선택한 문단을 붙인다.
- 재현 기록은 `build/evidence/2026-12-10-career-contract/playthroughs.json`, 저장 검사는 같은 경로의 `CareerContractCheck.log`에 있다.
- 기존 낮·밤 배경 배선에서 뒤처진 모드 자산 목록과 중개사무소 두 장면의 표시 검사를 함께 갱신했다. 사무소라는 장소, 밤 원화, 사무실 환경음을 각각 확인한다.

### Codex 의견 · 창업 진입 (2026-12-10)

[~] 착수 — 만지는 파일: `scenes/MainGame.gd`, `autoloads/GameState.gd`, `autoloads/EventManager.gd`, `content/events/drama_events.json`의 첫 사용자 등장 조건, `tools/MoneyIntegrityCheck.gd`, 이 문서·844·작업 기록. 시드 13의 타사 합류 거절과 자기 지분 출자를 구별하고, 출자 후 첫 사용자 메일을 실제로 읽어야 성장 기록이 생기는지 확인한다. 출자금·인수 확률·기존 직장의 계약은 유지한다.

[~] F 레인 우선 수리 — `tools/ManualSaveCheck.gd`의 W207 불러오기에서 실제 밤 회의실 원화와 장소음을 대조한다.
같은 밤 회의실의 선택·전환 확인은 `tools/Chapter5CausalRouteCheck.gd`와 `tools/ScreenshotQA.gd`에서 함께 고친다. D1 병행 재측정은 `docs/queue_archive/ORDER-838-D1-RUNS.md`에 남긴다.
경제 모형 `tools/convergence_sim.py`도 실제 사건과 같은 첫 고객 조건을 읽게 한다.

[~] 835 E5 · 창업 30억 측정. `tools/FounderSeries.gd`, `tools/run_founder_series.py`, `tools/run_founder_replay.py`, `tools/founder_offer_cohort.py`의 성공 판정이 생애 최고 순자산을 사용하고 있었다. 12월 8일 결정대로 결말 시점 순자산으로 집계하고 생애 최고는 별도 열에 둔다. 기존 1,516판의 원본은 보존한다.
[~] W234 밤 사무소 검수에서 결과를 고르면 제품이 낮 원화로 바뀌었다. `scenes/StoryMode.gd`, `tools/StoryBackgroundContextCheck.gd`에서 실제 퇴장 전까지 도입부 사무소를 유지하고 강남대로로 나가는 문단을 대조한다.

#### 창업 원고 인계

시드 13에서 종전에는 99주에 동료의 무급 합류를 거절하고 평판이 33이 되어도 출자 제안이 다시 열리지 않았다. 240주까지 창업하지 않았다. 수리 뒤 같은 99주 선택에서 111주 자기 지분 계약(1,934만 2,374원 → 1,634만 2,374원), 119주 첫 고객의 메일로 이어졌다. 새 게임 시드 13~18 여섯 판 모두 출자한 뒤 8주에 답장을 읽었고 M60에 도달했다. 지분 출자와 남의 팀 취업은 별개다.

| 장면 | 새 원고에서 읽을 수 있는 사실 |
|---|---|
| M52 인수 제안 | 300만원을 내고 실제로 받은 지분 20%, 첫 사용자가 보낸 메일. 실사용자 400명이라는 숫자와 “지운 표를 다시 열었다”는 감사가 있다. 이름이나 전화번호는 주지 않았다. |
| M55 팀과의 경계 | `startup_team_conflict` 선택 0은 타협, 1은 지분 일부를 들고 퇴장, 2는 일주일 뒤 다시 대화했다. 그 장면을 읽은 적 없는 판도 있다. 이때는 갈등이나 화해를 전제로 쓰지 않는다. |
| M59 이체 또는 자리를 떠남 | 자기 지분 20%의 대금은 32억원이다. 기존 인수 엔딩에서 이미 매각한 판은 다시 지급하지 않는다. 이체와 팀에 남는 선택 각각의 반응이 필요하다. |
| M60 세 저녁 | 실제로 이체한 판의 선택이다. 첫 고객이 보낸 메일과 남은 팀을 사용할 수 있다. 떠난 공동창업자의 동석이나 수진과의 안면을 전제하는 문장은 5언어로 교체가 필요하다. |

[대기: Claude의 네 장면 5언어 원고] 현재 파일은 반려됐던 원고이며 M52는 수진의 전화를 받는 단일 선택, M55는 공동창업자가 현장에 있다는 전제, M59·M60은 수진과 함께 간다는 선택을 포함한다. 원고가 오면 직접 실행한 지분 매각 영수증과 연말 회고를 연결해 미실행 판과 비교한다.
