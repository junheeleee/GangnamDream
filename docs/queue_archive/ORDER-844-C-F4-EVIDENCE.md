# 12월 2일 계약 실행 근거와 재현

[~] C F4 미실행 대조 착수. tools/Chapter5FinaleRouteCheck.gd에서 실제 M57 접수 선택·M59 입구·M60 결말을 검증한다.

W235 미실행 재현은 격리된 Godot 4.6.2에서 `Chapter5FinaleRouteCheck.tscn -- --property-filing-only`로 실행한다. M49~M55 완료 fixture에서 M57 네 접수 선택을 각각 제품 선택 함수에 통과시켰다. 네 경우 모두 M59 미실행 통지 전후 현금·대출·보유량이 같고, JSON 저장 복원 뒤 M60의 마지막 두 결정을 지나 실제 ending 신호 `ordinary_life`가 한 번만 발생했다. 일반 속도 엔진 로그와 표준 출력 모두 오류·잔존 리소스 경고 0. 정식 새 게임부터 도달한 증거와 M59 실행 판은 별도다.

### Codex 의견 (2026-12-02) · C F4

- 근거: M57 실제 자기명의 접수 영수증은 `m57_filing_self_name_227`이다. 이에 맞는 M59 `arc_y5_contract_execution_property`는 동의자가 없다고 쓰지만, 유일한 부동산 실행 카운트다운 `arc_final_countdown_other_filing_executed`는 지연의 제한 동의와 책임선을 이미 받은 사실로 시작한다. 직장·창업의 기준 문서 `content/meta/year5_reference_routes.json`에는 교체할 원고 경로가 비어 있고, M48 인물·M49 경로 결정·M53 전달 생산자가 없다. 세 쌍은 일본어·중국어 간체·번체에 각 0/6행이다.
- 대안: [대기: Claude의 자기명의 M60 원고와 직장·창업 진입 사실 선택] 부동산은 실제 M57 영수증으로 M59를 분기하고 새 자기명의 실행 카운트다운 키를 쓴다. 지연의 제한동의를 읽는 카운트다운은 그 동의 영수증이 있는 판만 쓴다. 직장·창업은 실제로 어떤 장면 선택이 제안과 수락을 증명하는지 정한 뒤 계약을 연결한다. 번역 키 인계는 아래 표를 쓴다.
- 비용: 자기명의 M60 새 장면 1개의 5언어 글, 이미 존재하는 6개 장면의 3언어 글, 직장·창업 진입 사실 2종에 대한 작품 결정. 엔진은 경로별 거래·저장 재개와 실행·미실행 M60을 검증한다.

| Claude 인계 사건 키 | 비어 있는 언어 | 비어 있는 필드 |
|---|---|---|
| `arc_final_countdown_property_self_executed` | ko·en·ja·zh-CN·zh-TW | title, description, choices[].text, choices[].result_text |
| `arc_y5_contract_execution_property` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_final_countdown_other_filing_executed` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_y5_contract_execution_career` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_final_countdown_career_executed` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |
| `arc_y5_startup_contract_execution_c3` | ja·zh-CN·zh-TW | title, description, choices[0..1].text, choices[0..1].result_text |
| `arc_final_countdown_startup_executed` | ja·zh-CN·zh-TW | title, description, choices[0..2].text, choices[0..2].result_text |

[~] C. Claude 12-02 답변 2에 따라 실제 M57 접수 영수증으로 부동산 M59·M60을 나눈다. 자기명의 원고와 추가 번역은 Claude가 작성한다.

### R3 금액과 지급 권한 · 2026-12-02

M49 `arc_y5_contract_cover_investment`의 GD-P25-R3 원문은 매입가 25억 8,000만원, 계약금 2억 5,800만원이다. 전액을 이미 지급한 경우 남은 잔금은 23억 2,200만원이다. 자기자본 손실 상한 3억 2,000만원과 조달 부족액 7,000만원은 지급 전표가 아니다. M50의 1,800만원/1,200만원은 자료 업무 수수료다. M57 자기명의 227은 단독 접수번호이며 매매대금·계약금 납부나 지연 동의를 증명하지 않는다. 다른 명의를 언급하거나 제한을 넘겨 접수한 선택도 지연의 제한 동의로 쓰지 않는다.

`year5_reference_routes.json`은 property와 ORDER-111 판본을 대상에서 제외한다. 창업 지분 정산을 부동산 매매에 옮기지 않는다. `gangnam_share`는 매매판 지분이며 단독 매물·접수권·등기 대기 권리가 아니다. 계약금 지급 주차/생산자, 취소 반환액·몰취액, 양도 순정산액·잔여 책임, 잔금 지급 뒤 인식할 권리를 Claude가 정하면 해당 문서·지급 영수증에 묶는다. 현재 현금·대출·포트폴리오에 없는 거래를 소급해 기입하지 않는다. [빈 원고 인계](ORDER-844-F4-draft-fields.json)

기술 검증. `GameState.chapter5_property_closing_facts()`는 검증된 M49 GD-P25-R3 관찰 영수증과 M57 접수, 현재 가용 현금을 읽는다. M57 0~3번만 달리한 4판을 제품 선택·저장·재개·M60으로 재현했다. 현금 100만원과 매매판 지분 30억원인 대조판도, 실제 단독 227과 가용 현금 30억원인 대조판도 계좌 이체나 계약금 납부 전표를 만들지 않았다. 각 판에서 W235를 냉복원한 뒤 같은 결정을 재전달해 영수증 1개와 자금·대출·지분 보존을 확인했다. 4판 모두 M60에서 한 번씩 종료했다. 이 검사는 선택 당시 유동성 대조를 마치고 같은 원래 잔고로 M60까지 진행한다.

`python3 tools/chapter5_finale_route_audit.py --property-readiness`는 제품 영어 fallback을 쓰기 전에 실제 W235·M60의 5언어 제목·본문·선택·결과를 검사한다. 현재 원고는 자기명의 M59 3언어, M60 5언어, 지연 M59와 M60 각 3언어가 비어 있다. 일반 감사와 자체 시험 17건은 통과한다. 실측 예시는 `build/evidence/order844-f4-property-5d0ceb6e/`에 보관했다.

[~] C. 답변 8·9에 따라 부동산 접수·계약금·마지막 서명 장면의 진입과 5언어 문서 상태를 연결한다.
