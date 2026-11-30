# Deferred Queue Spec: ORDER-202

> 2026-11-13 실행 큐 밖으로 이동 · [출시 후 보류 원장](DEFERRED_2026-11-13.md). 아래 상태·판정은 당시 기록 그대로다.

> Canonical status and execution order are indexed in `docs/CODEX_QUEUE.md`.

#### [~] ORDER-202 [P0·전체 현지화] 현수·가족·건강·목표의 후속을 옮긴다

**[~] 2026-09-08 Codex 착수 — callback40~44 신규41종246leaf, A20/B21 두 배치·세 언어 text-only.**
선언 직전 ORDER201 수용25,080(각8,360)·meta9·batch58와 source manifest를 재확인한다.
공개 M01~M06 GO·별도 배경 제품53493fe·전체 HOLD를 유지한다.

## 깊이 3문

1. 사람이 다시 연락한 것과 혼자 떠올린 것, 새 집과 옛 방의 기억을 구분한다.
2. 검사·회신·이사라는 실제 사실과 계획·초대·아직 미도달을 같은 완료로 번역하지 않는다.
3. 42 기존3종18leaf를 보존하며 A20/B21만 저작한다. 45 이후와 KO/EN은 비소유다.

## 범위

### A: 20종 / 120leaf

- `callback_shared_doubt_echo`
- `callback_midpoint_bet_echo`
- `callback_midpoint_steady_echo`
- `callback_sangchul_personal_echo`
- `callback_honest_to_boss_echo`
- `callback_faced_comparison_echo`
- `callback_hyunsu_passed_echo`
- `callback_hyunsu_comforted_echo`
- `callback_hyunsu_departure_meal_echo`
- `callback_hyunsu_reconnected_echo`
- `callback_sangchul_quietly_distanced_echo`
- `callback_tried_to_go_father_echo`
- `callback_recovery_complete_echo`
- `callback_told_father_win_echo`
- `callback_said_bye_hyunsu_echo`
- `callback_remembered_goshiwon_echo`
- `callback_gangnam_vow_echo`
- `callback_gangnam_doubt_echo`
- `callback_goal_reaffirmed_echo`
- `callback_goal_questioned_echo`

6337 KO자·LF235·{name}28, source aggregate
`34c0a5a6aee3c8b3a3f5b235335dbd19eee13edc6b066a5b65022fb684277b79`.

### B: 21종 / 126leaf

- `callback_called_dad_milestone_echo`
- `callback_solo_celebration_echo`
- `callback_told_daeun_everything_echo`
- `callback_shared_with_sangchul_echo`
- `callback_restarted_after_scam_echo`
- `callback_looked_up_apartment_echo`
- `callback_picked_gangnam_target_echo`
- `callback_goal_grounded_echo`
- `callback_missed_gosiwon_echo`
- `callback_kept_milestone_secret_echo`
- `callback_told_daeun_investing_echo`
- `callback_showed_room_parents_echo`
- `callback_hid_room_parents_echo`
- `callback_birthday_rest_echo`
- `callback_birthday_work_echo`
- `callback_reached_out_35_echo`
- `callback_walked_alone_35_echo`
- `callback_went_hospital_echo`
- `callback_ignored_body_echo`
- `callback_hyunsu_drift_talked_echo`
- `callback_cut_sns_echo`

6409 KO자·LF191·{name}47, source aggregate
`81ee8612c85287eebbc1ca9ab8c573b3200379b7a119615fa6081e96cf237be1`.

전체41/246·12,746 KO자·82선택·LF426·{name}75.
전부 shipping·event_standard·protected=false·builtin_overlay_static_only.
신규 known/reader/memory/foreshadow/다른토큰/밖표시명0.
source aggregate `1ea258c630ee161bfde43ca684449aba5f7ab5484cc24fa994a3c8dfe13aed31`.

callback_events_40.json: 신규6/36, KO 9962B
`ab87af7750558fd28b457127b10f4898315051ef58d717f6ba98a2bd72492a34`.
callback_events_41.json: 신규4/24, KO 6567B
`44ec3af3a440d1973aeea9cfcb2ed993f2d4204e5dacbcfd76e8a5954662763b`.
callback_events_42.json: 신규3/18, KO 10230B
`026c73a28fe3ddf589d6e484de7b905ea0f9859971ed5a7bb3736a6c148a1fb3`.
callback_events_43.json: 신규14/84, KO 21936B
`352650c87e014dc5c52048a21715d1eedf30ea1c7d40bd2d6d9a6c854a49159d`.
callback_events_44.json: 신규14/84, KO 22087B
`3360daa81e613b91d12ce3df476e327dcdce90bf798831a3a19110fec3f457e8`.

40/41/43/44의 locale12파일은 신규다. 42는 기존
father_confession→sangchul_truth_buried→chose_money_father 세 행/18leaf 뒤에
quietly_distanced→tried_to_go_father→recovery_complete만 append한다.
기존행 object raw prefix·키/행순서·18leaf/언어와 portable 기록은 그대로 보존한다.
ja: 3668B / `4bb167d03a95c897284123662f16ed98bbba84b56fcf62a1b7b3426503220232`.
zh-CN: 2705B / `1cc70c8172dab580b7015d1b05a05b29736a10e0729ae345db0b408a8d282db9`.
zh-TW: 2858B / `41919f2dbc317d9a3f09941bd7610eb9c6c10b8ae2bb48c79c2ae5a73c211ef2`.
43은 A에 앞7종, B에 뒤7종이며 한 locale 저자가 파일전체를 소유한다.
선언 push 뒤 initial A121/B127행, 신규120/126 previous-null을 먼저 봉인한다.

## 조건·도달·독자

DataRegistry102~106에 KO5파일 등록. 각 root2선택, max_turn 없음.
source incoming deferred3: hyunsu_pass_news→departure_meal +16,
arc_daeun_money_gap→told_daeun_investing/everything 각각+12.
신규 outgoing/output flags0. director 정확root0/runtime 정확ID literal0.
M07~M60 story_map 직접·deferred 정적closure 교집합0.
전역 explicit/deferred 및 delayed-reachable 교집합은 incoming3이다.
callback 분류집합41을 reachable41로 잘못 읽지 않으며 실플레이 도달 증거는 아니다.

V2 selected exact ID/primary flag 및 supersession0.
metadata key/value 별도11참조:
state_sensitive3(departure_meal·다은 money-gap 두 후속),
story_rules presentation5(부모님방 두 장면은 창원 집 실제대면,
told_father_win/called_dad_milestone은 연결된 아버지원격전화,
sangchul_personal은 상철목소리회상),
communication coverage3(told_father_win/called_dad_milestone/sangchul_personal).
일반 metadata consumer와 직접ID literal0을 혼동하지 않는다.
없던 주거/직업/관계/생사 조건을 번역에서 새로 넣지 않는다.

부모 flag producer31개를 본문·모든 선택·known/memory/low_mental까지 읽는다.
`recovery_one_month_clean`, `arc_sangchul_stairwell`, `arc_father_passing_hospital_room`, `hyunsu_result_pass`, `hyunsu_result_fail`, `hyunsu_reunion_meet`, `hyunsu_pass_news`, `arc_hyunsu_night_talk`, `arc_midpoint_reckoning`, `arc_sangchul_offguard`, `arc_job_vs_invest`, `arc_social_comparison`, `arc_first_real_win`, `arc_goshiwon_goodbye`, `arc_gangnam_visit_alone`, `arc_hyunsu_drift`, `arc_goal_vertigo`, `arc_housing_new_life`, `arc_money_loneliness`, `arc_final_stretch`, `arc_daeun_money_gap`, `arc_sangchul_human`, `arc_after_scam`, `arc_gangnam_real_estate`, `arc_year_two_pressure`, `arc_35_birthday`, `arc_35_alone`, `arc_36_body_signal`, `arc_34_parents_visit`, `arc_money_loneliness_father_passed`, `arc_gangnam_real_estate_father_passed`.
이 부모/외부원문은 읽기 전용이다. 조건 최소주차는 회고의 몇년/몇달과 같은 수가 아니다.

## 인물·투자·기억 (40~42)

- shared_doubt: 과거 새벽라면 대화를 현재 복도의 현수가 실제로 회수한다.
  형은 친형이라는 설정이 아니다. 미도달/각자의노력을 남기며 목표성공을 보장하지 않는다.
- midpoint_bet/steady: 과거결심을 다시 고른다. 새 베팅 결과는 아직 모름,
  다른 접근도 성공확정이 아니다. effect의 돈을 결과 산문에 덧붙이지 않는다.
- sangchul_personal: 아들 전화/30년/침묵을 혼자 기억한다. 아들 또는 상철이 현재 나타나지 않는다.
- honest_to_boss: 실제팀장의 인정·일/투자 두목표 또는 일의의미다.
  cast_effect sangchul0이 팀장을 상철로 바꾸는 근거가 아니다. 승진/합격추가0.
- faced_comparison: 같은 식당의 다른 고교인연과 실제대화/고개인사다.
  새인연을 이전 양복동창과 동일인으로 만들거나 형을 혈연으로 번역하지 않는다.
- hyunsu_passed: 합격/4년수험의 기억과 자신의5년목표를 구분한다.
  결과 '옆에 있었다'는 회고다. 새현재동석/새합격연락을 만들지 않는다.
- comforted: 지금202호는 새입주자다. 3일고립·두음료·말없는동석은 옛기억,
  c1은 오늘 혼자 음료하나를 산다. 현수를 현재202호에 되살리지 않는다.
- departure_meal: 현재주거에서 과거식사를 떠올린다.
  c0 다음집의 기준3개를 적고 c1 부동산앱을 열었다가 입력없이닫음. 구매/이사성사추가0.
- reconnected: 현수의 실제취업 소식/감사카톡이고 두결과 모두 실제짧은답장이 있다.
  포기한시험과 새경로를 구분하고 공무원발령으로 바꾸지 않는다.
- quietly_distanced: 상철없는 시간을 되돌아봄. 과거카페장면에 현재재진입/화해/연락추가0.
- tried_to_go_father: '한 시간 전에' 이미 돌아가신 아버지의 빈침대/열차기억이
  오늘 일하는 중 떠오른다. 늦게라도갔음과 더일찍갔더라면을 구분한다.
  살아있는아버지/새발신/돌아가시기전도착으로 고치지 않는다.
- recovery_complete: 동그라미달력은 실제로 도박하지 않고 지낸 기간의 물성이다.
  광고를 흘려보거나 실제닫고 작은선택을 이어감이며 영구완치·미래실패불가가 아니다.

## 목표·관계·돈 (43)

- told_father_win: 첫5천만원때 전화했던 과거와 오늘 일요일 실제전화다.
  좋은일만 말한 것과 액수를 실제로 알린 것은 같지 않다. 두결과 아버지응답을 보존한다.
- said_bye_hyunsu: 퇴거날의 문두드림/인사는 과거, 오늘 카톡과 답장은 실제다.
  remembered_goshiwon은 비슷한 너비의 통로가 촉발한 회고다. 옛방 실제회귀추가0.
- gangnam_vow/doubt: 다시 거리에서 다짐/의문·행동점검한다. 마음의도달이 소유는 아니다.
- goal_reaffirmed/questioned: 과거계획·목표무게와 오늘멈춤의 회수다.
  자고난 다음아침 숫자는그대로/사람은조금다름, 또는 자기전작은일을 하기로결심이지 실행확정이 아니다.
- called_dad_milestone: 과거1억원 때 액수는 말하지 않은 전화, 오늘 실제아버지응답.
  solo_celebration: 오늘혼자캔따고마시기 vs 한명연락선택뒤 폰열기만 결과에 있다.
  초대승낙/답장/함께마심은 추가하지 않는다.
- told_daeun_everything: 30억목표·시작50만원을 알려준뒤 현재카페 실제다은대화다.
  손실도 숨기지 않을 미래책임이 남는다. 다은이 돈보태기/공동소유/결혼약속추가0.
- shared_with_sangchul: 실제상철대화/믿음변화. 과거공감과 현재응답을 구분한다.
- restarted_after_scam: 재혁사기 다음날 계획을 다시 편 기억,
  돈은 돌아오지 않았고 교훈을 얻었다. 상환·배상·체포·복구완료추가0.
- looked_up_apartment: 오늘 다시 건물앞. 안에서볼날은 상상/계획이며 집에들어간게 아니다.
- picked_gangnam_target: 25억자산/17억매물을 찜한 원문수치를 보존한다.
  오늘도 미거래매물이며 집한채의 구체적목표/상징을 생각함이지 계약·명의·매수성사가 아니다.

## 가족·건강·생활 (44)

- goal_grounded: 한강까지 다시 실제걸음/난간에서강봄. missed_gosiwon:
  이미 더넓은집에서 옛방천장 기억, 그리움은방보다그때자신. 현재고시원귀환0.
- kept_milestone_secret: 1억원을 혼자간직한뒤 오늘잔액을확인.
  c0 은행앱닫음, c1 연락처만오래봄. 발신/응답은 없다.
- told_daeun_investing: 현재카페의 다은 질문에 수익과손실계좌를 실제보여줌/다은응답,
  또는 선긋기/다은이 이후먼저묻지않음. 붉은색에 임의국가별등락의미를 덧붙이지 않는다.
- showed_room_parents/hid_room_parents: 과거서울방공개여부를 오늘창원집대면에서
  각각아버지/어머니와 이야기한다. showed에는 no father_passed가 있다.
  c1의 더좋은집으로이미옮김은 원문주장으로 유지하되 부모의방문초대를 방문성사로 만들지 않는다.
  hid에는 아버지를 현재동석/전화로 추가하지 않는다.
- birthday_rest/work: 35세생일선택의회고다. 쉬기·일의의미가 다르고,
  5년완주에필요한쉼은 이미240주엔딩완주라는 선언이 아니다.
- reached_out_35: 외로운과거연락과 오늘실제안부발신/답장 또는혼자견디기.
  상대이름·만남·약속날짜를 창작하지 않는다.
- walked_alone_35: 한강에서 혼자걷기/앞으로함께걷고싶은사람상상. 동행/연락완료0.
- went_hospital: 36세때 실제검사와 오늘몸을먼저챙기기로결심/페이스조절.
  부모의 '급한이상미확인'은 모든질병없음·진단·치료보장이 아니다.
- ignored_body: 원문c0 실제병원행선택을 보존, c1 다시미룸. 새검사결과/완치추가0.
- hyunsu_drift_talked: 과거물어준말을 오늘현수가 연락으로회수하고 두결과실제응답.
  배경/초상만으로 현재복도동석을 만들지 않는다.
- cut_sns: 서울2년째의삭제/비교중단 뒤 오늘들은소식.
  흔들리지않거나 궁금해도폰내려놓음이며 재설치/피드열기추가0.

## 원문 부채 — 번역으로 봉합하지 않는다

1. picked_target의 고정25억과 개정부모의 과거20억/현재{assets}.
2. 부모방두echo의 좁은방/이미더좋은집과 개정부모의 현재주거·식사시간선택;
   echo의 주거조건부재를 새조건/새이사장면으로 보충하지 않는다.
3. hyunsu_passed가 합격flag만으로 발령/퇴거까지 회고함; 재연결의 '서울에서5년'과 min80.
4. departure_meal의 시험끝난날이동 압축과 부모의 합격뒤발령·다음주이동.
5. quietly_distanced의 뒤에서호명/돌아보지않음과 부모의 같은테이블호명→세걸음퇴장.
6. faced_comparison의 지난번빨리나옴은 생산선택faced가 아닌 avoided결과의기억이다.
7. midpoint 두echo의 옛선택직접인용은 개정부모선택문과 다르다.
이 부채를 숨기거나 새스토리완성/도달증거로 세지 않는다. 고정KO·runtime 수정은 별도오더다.

## 소유권·검증

각 locale callback_events_40~44 열다섯 파일의 신규41종만 독립 KO직접저작.
EN중역/간번자동변환0, author동결뒤 다른저자/ROOT의 전체738 L2.
ROOT owns tools/full_game_localization.py·full_game_localization_self_test.py·
zh_translation_audit.py·audit_scope.json, portable원장, 이사양·CODEX_QUEUE·L3_PENDING·
CLAUDE·WORK_LOG·생성STATUS·전체현지화backlog.
실물정상/변조짝 오탐수리만 허용하며 본문을 검사맞춤으로 바꾸지 않는다.
필요하면 완료199 WORK_LOG절만 기존9/7 history 앞으로 원문 이동한다.
기존history bytes/EOF LF2와 이동절+HEAD 완전일치를 검사한다.
활성사양16,000B를 넘기면 완료결과만 queue_archive로 원문이동·정확경로등록한다.
KO/EN·runtime·save·fonts·routing·공개·human_gates·다른사건/catalog/endings 비소유.

source manifest `edf845a7164b8fedc9ec027be7a7edc381a3dcdf67ff58c2858d44a3237b64b8`.
저작전 initial6, 최종source/response/receipt6쌍.
A120/B126 각previous-null과 최종target/receipt/portable738 결속,
기존25,080/meta9/b58를 보존한다.
check/import --locale 언어 --batch sourceJSONL --response 응답; --source 없음.
named full-game-localization-overlays --list 후 선택검사·EN·diff·전량수용hash/L1.
전체audit/Godot/240주0. 공개 GO 유지·전체 INCOMPLETE·full/main/product HOLD,
동일큐이어보기 [~]·L3/원어민/화면 OPEN. 전체번역완료/제품후보발급이 아니다.

## 수용 결과 — L1/L2 완료, L3 OPEN

신규738·누적25,818 번역과 기존25,080/meta9 보존을 확인했다.
[완료 상세·지문·검사 경계](../queue_archive/ORDER-202_L1_L2_RESULTS.md)를 따른다.
이 사양과 단일 큐 [~]·L3 OPEN은 유지한다.
