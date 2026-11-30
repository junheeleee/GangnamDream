# Deferred Queue Spec: ORDER-204

> 2026-11-13 실행 큐 밖으로 이동 · [출시 후 보류 원장](DEFERRED_2026-11-13.md). 아래 상태·판정은 당시 기록 그대로다.

> Canonical status and execution order are indexed in `docs/CODEX_QUEUE.md`.

#### [~] ORDER-204 [P0·전체 현지화] 소비·습관·도박·인연의 후속을 옮긴다

선행 ORDER203을 수용·commit/push한 뒤 선언한다.
기준26,538(각8,846)·meta9·b62 및 원문42/252·신규9파일 부재를 선언 직전 다시 검증한다.
공개 M01~M06 GO·별도 배경 제품53493fe·전체 HOLD를 유지한다.

## 깊이 3문

1. 회고≠오늘 방문·거래·동석.
2. 인물확신≠시스템 보장.
3. 불일치를 새 승인·행동으로 봉합하지 않는다.

## 범위

### A: 22종 / 132leaf

- `callback_yolo_resisted_echo`
- `callback_yolo_accepted_echo`
- `callback_yolo_regretted_echo`
- `callback_talked_about_bihon_echo`
- `callback_found_solo_peace_echo`
- `callback_sns_detoxed_echo`
- `callback_sns_compared_echo`
- `callback_bought_first_luxury_echo`
- `callback_resisted_luxury_echo`
- `callback_car_envy_resolved_echo`
- `callback_car_envy_felt_echo`
- `callback_did_staycation_echo`
- `callback_frugal_pride_echo`
- `callback_networked_golf_echo`
- `callback_rejected_godsaeng_echo`
- `callback_godsaeng_for_show_echo`
- `callback_learned_to_rest_echo`
- `callback_godsaeng_overdrive_echo`
- `callback_joined_geojibang_echo`
- `callback_left_geojibang_echo`
- `callback_followed_leading_room_echo`
- `callback_learned_invest_wisdom_echo`

6239 KO자·LF196·{name}66, source aggregate
`97d64c98e9d88ebbb69787c7033f1d35c334c22f5389f53f4574e7e9534c641c`.

### B: 20종 / 120leaf

- `callback_fought_margin_call_echo`
- `callback_gig_grinder_echo`
- `callback_gig_cautious_echo`
- `callback_committed_to_course_echo`
- `callback_completed_30day_echo`
- `callback_attended_seminar_echo`
- `callback_casino_set_limit_echo`
- `callback_casino_chips_loaded_echo`
- `callback_casino_lost_track_echo`
- `callback_casino_declined_comp_echo`
- `callback_casino_accepted_comp_echo`
- `callback_holdem_saw_warning_echo`
- `callback_holdem_skill_pivoted_echo`
- `callback_race_mentor_truth_echo`
- `callback_race_left_last_line_echo`
- `callback_race_chased_final_echo`
- `callback_went_sogaeting_echo`
- `callback_confessed_coworker_echo`
- `callback_met_ex_echo`
- `callback_tried_dating_app_echo`

6085 KO자·LF180·{name}59, source aggregate
`334ac2c9378bfc72d912aa04a4b82130648af9a961aaac878cf641925d4cfcde`.

전체42/252·12,324 KO자·84선택·LF376·{name}125.
전부 shipping·event_standard·protected=false·builtin_overlay_static_only.
신규 known/reader/memory/foreshadow/다른토큰0.
source aggregate `6c458d86f4eeee726d911400625c8dc2c3765fdfe872f792c984424b3b2a4d47`.

callback_events_48.json: 신규14/84, KO 20379B
`3a950bd7cb33ab5333baa129fd590f3fe94794371262331e941b0a08a725c729`.
callback_events_49.json: 신규14/84, KO 21065B
`11c46797a6782a96c2184939fad44b3538e881856edb91bc88bb85954a114d7b`.
callback_events_50.json: 신규14/84, KO 21496B
`7885d12603d64a17541338cbc178abeeb6803500fb7938c4525af5db7cf0fd84`.

locale48~50 신규9파일·252leaf/언어 부재·미수용 확인.
A=48전체14+49앞8, B=49뒤6+50전체14; 49는 한 locale저자가 소유한다.
리딩방echo둘은 A, 51이후 비소유.
선언 push 뒤 initial A133/B121행·132/120 previous-null을 봉인한다.

## 조건·도달·독자

DataRegistry110~112 KO3파일, 각2선택·max_turn 없음·primary flag/min_turn24~88.
gig_grinder만 추가 month[6,7]이다. 회고시점과 최소턴은 별개다.
incoming/outgoing deferred·신규 output/그 독자·director root/runtime event ID literal0.
기존 primary의 외부 no_flag는 10슬롯/8종:
casino_chip_exchange(2), shadow_old_promise, shadow_promise_again, flex_sns_envy(2),
flex_hotel_staycation, godsaeng_start, leading_room_joined, debt_invest_margin_call.
두 shadow는 현재제안만 생성하며 신규협업동의가 아니다.
M07~M60 정적closure 및 전역 explicit/deferred/delayed reachable 교집합0.
callback분류42≠reachable/실플레이.

meta JSON25의 selected ID/primary flag: 값0·키2(story_rules.events의 casino_declined_comp_echo/accepted_comp_echo).
둘 다 internal/current_housing/participants=[player], local portrait/hidden nameplate,
현재주거 background/ambience와 player_determined 또는 player_tired다.
V2 두원장/lifecycle의 selected ID/primary flag0.
메타consumer≠직접ID literal.
현재주거 회상 둘을 카지노입장/호텔숙박/직원대면으로 바꾸지 않는다.

primary42→부모30종(생산자부재0) 전량독해.
`casino_chip_exchange`, `casino_no_clocks`, `casino_comp_offer`, `holdem_all_in_stranger`, `holdem_skill_transfers`, `race_mentor_truth`, `race_last_bettor`, `romance_blind_date`, `romance_coworker_tension`, `romance_ex_message`, `romance_dating_app`, `selfdev_coding_course`, `selfdev_invest_seminar`, `selfdev_language_app`, `yolo_spend_moment`, `yolo_morning_after`, `bihon_friend_talk`, `solo_life_discovery`, `flex_sns_envy`, `flex_luxury_first`, `flex_imported_car`, `flex_hotel_staycation`, `flex_golf_invite`, `flex_frugal_identity`, `godsaeng_start`, `godsaeng_paradox`, `geojibang_chat`, `leading_room_joined`, `debt_invest_margin_call`, `gig_delivery_night`.
gambling_narrative7·life_events7·social_independence10·viral_events6, 네 파일의 읽기전용30종.
learned_invest_wisdom은 leading_room_joined와 debt_invest_margin_call 두 경로가 만든다.
출력flag≠특정부모경험/현재직업·주거·연애 확정.

## 소비·비교 (48)

- yolo_resisted: 과거콘서트15만원절제와 오늘유혹. 15만원/30억원을 유지한다.
  c0 오늘지갑닫음, c1 절제/보상균형. effect10만원을 산문에 넣거나 실제오늘공연을 만들지 않는다.
  습관→목표는 서술의확신이며 게임의수익보장이 아니다.
- yolo_accepted/regretted: 실제과거소비의다음날 생각과 오늘유사선택.
  경험의가치/합리화벗어남, 후회로바뀜/다시반복했는지점검을 각각 보존한다.
  새콘서트예매·가격·현재입장·환불완료 추가0.
- talked_about_bihon: 과거친구의비혼결심을 오늘떠올림.
  c0 자기선택임을정리, c1 목표우선으로미룸. 주인공의현재혼인/평생비혼확정·친구오늘동석0.
  비혼은 결혼하지않겠다는선택이지 이혼/사별/연애불능이 아니다.
- found_solo_peace: 오늘조용한방의혼자있음과 연결그리움. 평온≠아무도필요없음.
  현재미혼·동거종료·실제전화·새동행을 덧붙이지 않는다.
- sns_detoxed: 과거앱삭제 뒤 피드안봄, 오늘화려한근황은 전해들음.
  c1 이제봐도안흔들린다는평가를 재설치/피드재개실행으로 바꾸지 않는다.
- sns_compared: 과거계속보던피드를 오늘도넘김. 비교의비용/분석으로전환.
  c0에 명시되지않은 앱삭제·차단·실제매수를 추가하지 않는다.
- bought_first_luxury/resisted_luxury: 과거첫명품과 지금곁의물건,
  또는 사진만찍고나온기억과 오늘유혹. 소비에대한평가이지 오늘새지갑결제/차입이 아니다.
  없는 명품종류/브랜드/가격을 부모에서 주입하지 않는다.
- car_envy_resolved/felt: 과거친구차를보고축하/속쓰림과 오늘유사순간.
  내페이스·준비/질투를동력으로·덜쓰림을 구분하며 새차매수·리스계약·상환을 만들지 않는다.
  부모의리스와echo의샀다는차이는 아래 원문부채로 남긴다.
- did_staycation: 과거호텔하룻밤과 오늘지친날의평가/저렴한휴식능력.
  오늘예약·체크인·번아웃의학진단/영구회복 추가0.
- frugal_pride: 과거절약이유를말함, 오늘누군가검소함을의아해함.
  당당함유지/결과로보이기로함은 지금목표도달·자산증명·구체잔액공개가 아니다.
- networked_golf: 과거참석과 오늘새초대. c0 또가는선택, c1 자리를가려감.
  초대·참여선택을 실제수주·매매·송금·승진성사로 바꾸지 않는다.
  테이블은 인맥비유, 새실내모임이 아니다.

## 습관·배움 (49)

- rejected_godsaeng/godsaeng_for_show: 오늘새벽5시인증을봄/오늘계정에뭘올릴지고민.
  자기리듬/좋은습관선택, 내적동기/보여주기의마중물효과를 구분한다.
  새게시물업로드·계정삭제·직업성공을 원문없이 완료하지 않는다.
- learned_to_rest/godsaeng_overdrive: 과거하루쉼/최적화와 오늘번아웃기운·한계.
  쉼·죄책감·속도조절·회복시간을 지키며 지금240주/5년엔딩완주로 해석하지 않는다.
  시스템은 시간표비유, 새메커닉/진단이 아니다.
- joined_geojibang/left_geojibang: 지출검열채팅방의과거와 오늘소비판단.
  전자는 나간뒤에도남은감각/1원까지검열단계졸업,
  후자는 자기원칙/해이해졌는지점검. 현재재가입·새게시글/답장0.
  거지방=극단적절약채팅, 빈곤주거시설 아님.
- followed_leading_room: 과거추천종목실제매수와 오늘정보유혹.
  원문비싼교훈/자기판단·검증을 유지하되 새오늘매매·수익률/사기금반환0.
  리딩방은 종목추천채팅방이며 독서모임이 아니다.
- learned_invest_wisdom: 과거깨달음과 오늘솔깃한제안.
  c0 여러번사기를피했다는원문회고, c1 의심/기회균형.
  producer둘의경험을 합치거나 현재제안을검증·매수완료로 만들지 않는다.
- fought_margin_call: 과거돈을구해강제매각을막음과 오늘레버리지유혹.
  운을인정/줄임 또는위기대응회고. 지금주가회복·채무상환·손실복구·신규차입0.
  margin call/강제매각/레버리지≠전화·연속행동.
- gig_grinder/cautious: 과거빗속배달/그만둠과 오늘비/무리여부갈림길.
  몇천원·며칠은 어림값. 특정4,800/48,000/180,000 값을 부모/effects에서 삽입하지 않는다.
  임금단가인식/몸의가치·균형은 오늘새직장채용/부업종료·사고발생이 아니다.
- committed_to_course: 1,900원강의결제/완강목표의회고.
  c0는 그때완강의평가, c1은 사놓고안들은강의점검. 모든분기에완강확정을 퍼뜨리지 않는다.
- completed_30day: 실제30일연속습관완료의회고·오늘새습관고민.
  c0 30일을5년축소판으로봄, c1 더긴습관에도전. 5년/목표완주확정0.
- attended_seminar: 과거실제배움과 오늘정보앞에서회고.
  배우는태도/실전검증의차이이며 오늘새세미나출석·상철현재동석·새투자성공추가0.
  갓생·거지방·리딩방·호캉스는 문화뜻 보존, 새서비스명0.

## 도박·인연 (50)

- casino_set_limit/chips_loaded/lost_track: 과거칩교환/과잉교환/한게임더와 오늘의유혹.
  칩한도·시간으로끊음/아예안감의평가를 지키되 현재카지노재방문·승패·현금금액을 추가하지 않는다.
  '따면그만둔다'는함정이라는회수와 시간을잃은오싹함을 삭제하지 않는다.
- casino_declined_comp/accepted_comp: 집에서혼자숙박제안을되짚는다.
  부모는 거절/가능날짜문의 전송시각만, 답장·예약·방문0.
  accepted flag/받아들이는쪽회고는 실제예약·숙박·배팅완료가 아니다.
  declined c0 달력빈칸그대로덮음/c1 거절이유부담내려놓음,
  accepted c0 '가고싶은이유'만 적음/'무료'는 생각/다음줄 비움; c1 자기시간 기록.
  현재직원메시지·새발신·읽음·응답·예약·객실체험0.
- holdem_saw_warning: 과거타인의올인실패를보고떠남, 오늘판이커지는유혹.
  타인의추락≠주인공파산. c1의이길때떠남서술과 부모사실범위는 부채로분리한다.
- holdem_skill_pivoted: 과거테이블빈도줄이기, 오늘확률/리스크감각을일·투자에씀.
  능력전용≠확정수익, 새창업·계약·카드승리/도박완치추가0.
- race_mentor_truth: 과거정보지장수와함께나옴, 오늘그를떠올림.
  c0 두사람건졌다는그날의의미/c1 그뒤소식끊겨영영벗어났기를바람.
  오늘연락·답장·만남·지속금도박/회복완료0. 형은혈연아님.
- race_left_last_line/chased_final: 과거마지막경주줄에서나옴/크게걸고잃음과 오늘만회유혹.
  손실받아들임/큰손실이멈추게했다는차이를 유지하며 원금회복·오늘새베팅/모든중독완치0.
- went_sogaeting: 과거실제소개팅, 오늘만날지생각. 열린마음/목표우선평가.
  새약속·응답·현재연인·실제동석추가0.
- confessed_coworker: 과거감정표현과 오늘망설임. 표현후회없음/때장소의신중함.
  특정고백문장·상대수락/거절·교제성사를 만들지 않는다.
- met_ex: 과거옛연인과실제만난회고, 오늘지나간인연생각.
  매듭정리/앞을봄이며 재결합·현재재연락·현재카페동석0. 옛연인실명을 임의지정하지 않는다.
- tried_dating_app: 과거사용시도와 오늘외로움/연결욕구.
  c0 시도한자신인정/c1 실제앱삭제·삶집중. 매칭/대면성공을 공통결과로 추가하지 않는다.

## 원문 부채 — 번역 수리0

1. 두 car echo의 '샀다'와 부모의 직접 '리스'/월리스비는 차이가 있다.
2. learned_invest_wisdom은 리딩방거절뿐 아니라 반대매매수용도 만든다.
   후자를 리딩방매수/피해경험으로 새로 잇지 않는다.
3. committed_to_course producer는 완강목표/5강청취까지다. callback c0의완강회고를
   flag자체의전분기완료증거로 세지 않으며 c1의미청취점검을 보존한다.
4. holdem_saw_warning c1은 이길때떠나는어려움을해냈다고 하지만
   부모는 남은칩현금화/퇴장만 명시한다. 현재/과거수익액·승리사실을 추가하지 않는다.
5. 동료부모의점심제안과echo의감정표현은 강도가다르고,
   옛연인부모는 발신에서카페대면으로조율장면없이넘어간다.
   과거만남 유지, 수락/조율 창작0.
6. gig부모의우천결과48,000원과effect180,000은 어긋난다.
   새echo의몇천원어림표현에 그수치를 주입하거나 부모를 수정하지 않는다.
고정주거·도박배경/현재회상, 직업없는office·min_turn/과거기간 불일치는
별도KO/runtime 검토이며 번역만으로 닫지 않는다.

## 소유권·검증

locale 신규9파일42종: KO직접저작·EN중역/간번자동변환0.
author동결 뒤 다른저자/ROOT의 전체756 L2.
ROOT owns tools/full_game_localization.py·full_game_localization_self_test.py·
zh_translation_audit.py·audit_scope.json, portable원장, 이사양·CODEX_QUEUE·L3_PENDING·
CLAUDE·WORK_LOG·생성STATUS·전체현지화backlog.
실물정상/변조짝 오탐수리만 허용; 본문검사맞춤0.
완료201 WORK_LOG절만 9/7 history 앞으로 원문이동 가능.
기존bytes/EOF LF2와 이동절+HEAD exact 검사.
활성사양16,000B를 넘기면 완료결과만 queue_archive로 원문이동·정확경로등록한다.
KO/EN·runtime·save·fonts·routing·공개·human_gates·다른사건/catalog/endings 비소유.

source manifest `edf845a7164b8fedc9ec027be7a7edc381a3dcdf67ff58c2858d44a3237b64b8`.
저작전 initial6, 최종source/response/receipt6쌍.
A132/B120 각previous-null과 최종target/receipt/portable756 결속.
ORDER203 수용 이후 실제26,538/meta9/b62 보존을 검증하고 수용27,294(각9,098)/b64가 계획값이다.
named full-game-localization-overlays --list 후 선택검사·EN·diff·전량수용hash/L1.
전체audit/Godot/240주0. 공개 GO 유지·전체 INCOMPLETE·full/main/product HOLD,
동일큐이어보기 [~]·L3/원어민/화면 OPEN. 전체번역완료/제품후보발급이 아니다.

수용·검증 기록: [L1/L2 결과](../queue_archive/ORDER-204_L1_L2_RESULTS.md).
