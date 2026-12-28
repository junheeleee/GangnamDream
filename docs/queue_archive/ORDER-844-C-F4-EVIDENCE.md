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
### PR 66 확정 후 계약금 지급판의 원고 대조 · 2026-12-02

아래는 PR 66 답변 8·9절 확정 뒤의 인계다. 이 문서 앞쪽에 적힌 전표 미확정 기록은 확정 전의 관측이다. 제품 번역 파일을 덮어쓰지 않고 [5언어 빈 필드](ORDER-844-F4-draft-fields.json)에 적었다. 한국어와 영어로 이미 쓰인 사건도 실제 전표와 다르면 수정 대상이다.

| 주차 | 실제 원고를 그대로 쓸 때 생기는 문제 | Claude가 채울 키와 유지할 사실 |
|---|---|---|
| W235 | 기존 자기명의·지연 실행판은 같은 주에 잔금을 지급하고 선택에 따라 계약금 반환 또는 권리 양도 대금을 받는다고 적혀 있다. | 기존 `arc_y5_contract_execution_property`·`arc_y5_contract_execution_property_jiyeon_filing`의 본문과 선택·결과. [0] 실행은 계약금 2.58억만 지급한다. 실제 사용한 재원만 표시하고 미실행 선택에 반환·양도 대금을 붙이지 않는다. |
| W238 | `arc_y5_remaining_jaehyuk_or_self`의 두 번째 선행 읽기는 무이체 통지다. 선택 [0]의 결과가 재혁에게 부동산 대금이 나가지 않았다고 전한다. `arc_y5_key_and_remaining_person_jiyeon`은 등기 도장과 열쇠가 이미 있다. | `arc_y5_property_deposit_guarantee_return` 2선. W235 계약금 납부 뒤, W240 등기 전. 재혁 보증 서류와 연락·차단 여부는 기존 W212 사실을 읽는다. |
| W239 | `arc_y5_final_father_answer_alive`·`arc_y5_final_father_answer_passed`는 무이체 통지를 읽는다. 생존판 결과 [0]은 돈을 보내지 않았다는 문자를 전송하고 별세판 결과 [2]는 무이체 통지를 파일에 넣는다. | `arc_y5_property_deposit_father_alive`·`arc_y5_property_deposit_father_passed` 각 3선. W221 생사, 접촉 및 W235 납부 영수증을 읽는다. 아직 W240 등기·해제 어느 쪽도 확정되지 않았다. |
| W240 등기 | 자기명의 성공 원본은 아직 없다. 기존 지연 성공판은 이미 실행본·이체 시각이 있다고 적혀 있어 잔금을 보내기 전과 등기 뒤의 사실을 구별해야 한다. | `arc_final_countdown_property_self_executed`·`arc_final_countdown_other_filing_executed` 각 3선. 납부 영수증의 신청인, 실지급액과 등기 시점을 따른다. 집은 민준 100%, 지연의 책임은 실제 추가 차입액과 동의 범위 이내다. |
| W240 잔금 부족 | `arc_final_countdown_not_executed`는 접수되지 않은 신청서, `arc_final_countdown_filed_not_executed`는 자기 명의 접수와 무이체가 전제다. 어느 쪽도 실제 계약금 전액 몰취를 담지 않는다. | 공통 `arc_final_countdown_property_forfeited` 3선. 자기명의·지연 신청인 모두 지원, 열쇠·등기 0. 이미 진 빚만 남는다. 은행·브릿지를 쓰지 않은 판에도 채무가 있다고 단정하면 안 된다. |

**W240 마지막 발송은 기존 `arc_final_week`를 사용할 수 있다.** 5개 언어 모두 제목, 본문, 세 선택과 결과가 있다. 서명 뒤 수첩을 덮고 플레이어가 식사·사과·거리 중 하나를 직접 보낸다. 수신인의 답·등기·환급이 전제되지 않는다. 기존 사건이 적용하는 정신·건강·색조 등의 효과와 `arc_final_week_seen`은 그대로 한 번만 적용해야 한다. `description_if_known`의 기존 게임 결과 플래그와 서명 플래그는 실제로 획득한 값만 읽어야 한다. 다은 전용 발송은 기존 서명 선택과 문서 보관 이력, 지연 전용 발송은 앞선 중개사 현장의 지연 대사와 열쇠를 전제해 몰취판 공통으로 재사용할 수 없다.

`content/events/arc_pre_ending.json`과 원본 카탈로그의 위 사건에서 본문뿐 아니라 `chapter5_finale_reads.texts`와 모든 선택의 `result_text`를 함께 확인했다. 위 8개 키 × 5언어는 제품 문장이 모두 빈 인계 양식이다. 새 선택 문장과 장면 방향은 Claude가 정한다.

### W195 조건부 저장에서 두 번의 M60 결말까지

검증기 `4587f967`에서 자기명의 W227 선택 [3] 이후 실행판과 거절판을 실제 StoryMode 키 입력으로 진행했다. W235 결과 화면에서 각각 디스크에 저장하고 다른 Godot 프로세스로 이어갔다. 실행판은 계약금 258,000,000원을 내고 W238·239를 거쳐 W240 서명으로 등기했다. 거절판은 자금 이동 없이 원래 미실행 통지와 마지막 서명으로 이어졌다. 두 판 모두 마지막 발송 이후 결말 6쪽을 한 번씩 열었다. 원본은 `build/evidence/order844-r3-story-input-4587f967/runner.log`와 같은 폴더의 최초·복원 로그에 있다.

두 판은 정규 240주 기록의 달력에서 만든 W195 조건부 저장과 일시적인 사건 ID 여섯 개를 사용한다. 지급판의 실제 5언어 원고와 새 게임에서의 경제 도달률은 별도 대기다. 이 검사로 W210에서 월간 메모와 다음 서류가 겹칠 때의 대기열 순서, 정수 선택이 JSON에서 실수로 복원된 뒤 거절 계약이 다시 열리던 문제를 수리했다.

### Codex 의견 (2026-12-03) · 답변 14

[x] Claude 원고의 제목·본문·선택·결과를 한국어·영어·일본어·간체·번체로 반영했다. 각 언어로 전환한 Godot 사건 레지스트리에서 원고와 40/40 일치했고, 영어·일본어·중국어 4개 판본에서 한글 누수는 0건이었다. 아래 ID가 Claude의 번역 영수증·등급 원장 갱신 대상이다.

| 주차 | 변경 | 사건 ID |
|---|---|---|
| 235 | 수정 | `arc_y5_contract_execution_property` |
| 235 | 수정 | `arc_y5_contract_execution_property_jiyeon_filing` |
| 238 | 신규 | `arc_y5_property_deposit_guarantee_return` |
| 239 | 신규 | `arc_y5_property_deposit_father_alive` |
| 239 | 신규 | `arc_y5_property_deposit_father_passed` |
| 240 | 신규 | `arc_final_countdown_property_self_executed` |
| 240 | 수정 | `arc_final_countdown_other_filing_executed` |
| 240 | 신규 | `arc_final_countdown_property_forfeited` |

8개 모두 `r3_terms_version: 1`이다. W235 선택 0은 계약금 258,000,000원을 지급하고, 선택 1·2에서는 이체·대출이 없다. 잔금 조달 한도보다 1원이 모자란 판은 등기 없이 계약금을 전액 잃었다. 자기명의·지연 제한동의, 아버지 생존·별세, 최종 등기·몰취를 제품 사건으로 확인했다.

**Claude 검토 요청 — 원고와 실제 정산의 차이**

- W238에서 계약금을 “내 돈”이라고 전한다. 실제 계약금은 현금·상철 브릿지·은행 대출을 합쳐 낼 수 있다. W235 지연 판본의 계약금과 제한선 대조도 별도다. 계약금 계산은 현금과 두 신용 한도를 쓰며, 지연의 동의는 신용 한도와 잔금 때의 담보 여력에 관여한다.
- W240 자기명의 원고에는 대출 명세가, 지연 성공판에는 지연 명의의 공동채무가 등장한다. 두 판 모두 현금 30억 원으로 실행하면 잔금까지 전액 현금 지급이 가능하다. 지연 동의만으로 공동채무가 발생하지 않는다.
- W240 본문 첫 화면은 이미 등기 문자를 받았거나 해제 통지서를 받은 시점이다. 게임은 화면 진입 때 잔금 견적으로 판본을 고르고, 마지막 장의 선택을 적용할 때 실제 등기·몰취 전표를 기록한다.
- 달력은 W235 납부 → W238 보증 서류 → W239 아버지 → W240 결산이다. W238 원고의 “사흘째”와 W239 두 판본의 “어제”는 W235 납부 주차와 맞지 않는다.

원문은 [Claude의 원고](ORDER-844-F4-draft-fields.json) 그대로다. `chapter5_finale_route_audit.py --property-readiness`와 `en_coverage_check.py`를 통과했다.

W195 조건부 저장에서 실제 키 입력으로 두 판을 재생했다. W235 결과창의 저장을 새 프로세스로 불러온 뒤, 납부판은 등기, 거절판은 미실행으로 각각 결말 6쪽에 도달했다. 이번 재생은 임시 사건을 주입하지 않고 출시 카탈로그를 사용했다. 로그는 `build/evidence/order844-r3-manuscript-20261203/`에 있다.

### Codex 의견 (2026-12-03) · 답변 15

- 패키지 1,834건 중 작가 전용 108건, 출시 1,726건이다. 출시 사건 ID와 연출·오디오 분류를 양방향으로 대조했다. W235 계약 2건, W238 보증, W239 아버지 2건, W240 등기 2건·몰취가 각 목록에 한 번씩 들어간다.
- W235 두 계약은 서류가 나온 뒤 실제 납부한 선택에서만 도장을 한 번 찍는다. W238~W240은 원고에 나오는 종이와 펜에만 소리를 붙였다. 몰취에서는 음악·환경음·선택 확인음이 멎고, 패드 포커스도 소리를 내지 않는다.
- 오디오 목록 재생성 때 기존 7건도 이미 등록된 개별 오디오 계약으로 분류됐다. 기존 계약의 소리 설정은 그대로다.
- 다음 출시 전환부터는 바뀐 사건 파일을 인자로 같은 커밋에서 `audit_select.py`를 실행한다.

검증 시점의 main은 `051fae58`이다. 이 기준에서 다섯 검사와 서사 연속성이 통과했다. Claude의 번역·등급 원장(PR #69, `4887bdbc`)을 함께 적용한 트리에서 5언어의 `arc_pre_ending.json`을 지정해 `audit_select.py` 76개를 모두 실행해 통과했다. 당시 main 단독의 등급 원장은 아직 출시 1,718건이었다. Godot에서 8사건의 모든 선택별 소리를 재생해 납부 2경로의 도장과 몰취 3선택의 무음을 확인했다. 실행 기록은 `build/evidence/order844-r3-catalogs-20261203/`에 있다.


## 12월 27일 부동산과 직장 계약 추가 점검

[본편 22판과 Claude 원고 필요 항목](ORDER-844-C-F4-DEC27.md). 앞서 못 본 여섯 장면에 모두 진입했다. 부동산은 235주 계약금 지급과 거절, 직장은 발령 수락과 퇴사로 서로 다른 결말을 확인했다. 132주에 상철이 빚을 갚은 판은 세 선택 모두 「청산」이었다.
