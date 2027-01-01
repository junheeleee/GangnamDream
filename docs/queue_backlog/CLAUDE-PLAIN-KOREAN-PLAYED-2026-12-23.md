# 읽어도 뜻이 안 잡히는 본문 3차: 실제로 자주 나오는 장면 (Claude, 2026-12-23)

기준은 [1차 문서](CLAUDE-PLAIN-KOREAN-Y1-2026-12-23.md)의 「무엇을 고쳤나」 표와 [집필 지침](../I18N_GLOSSARY.md)이다. 사용자가 [가장 먼저 잡을 문제](../DECISIONS.md)로 정했다(12-23).

12판을 끝까지 돌린 기록(`tools/story_order_reference.json`)에 실제로 나온 사건 가운데, 1·2차에서 고친 것과 새 원고가 통째로 대신할 묶음을 뺀 나머지를 모두 읽었다. 그중 114장면 336곳을 고쳤다. 사건 번호, 조건, 수치, 문단 수는 그대로다.

- 1~3차 한국어를 [`plain-korean/ko.json`](plain-korean/ko.json) 한 파일에 모았다. 꼴은 `{사건 번호: {필드 경로: 새 전문}}`이다. 네 언어도 같은 꼴로 붙인다.
- 네 언어가 모두 붙었다. 넣는 법은 [따로 적었다](CLAUDE-PLAIN-KOREAN-APPLY-2026-12-23.md).
- `chapter_card_34~37`은 연차 전환 개편에서 바뀔 자리라 뺐다(Codex 요청).
- 선택지 글을 바꾼 곳은 `arc_y2_chosen_door_none`의 2·3번뿐이다. 이 사건은 대신할 원고가 없으면 다음에 “주소를 보낸 사람”이 누구인지도 정해야 한다.
- 읽고 그대로 둔 장면: `habit_race_saturday`, `race_last_train_home`, `inv_crypto_mania`, `goshiwon_invest_night`, `callback_told_daeun_investing_echo`, `arc_daeun_regret_draft`, `arc_daeun_year3_apart`, `callback_daeun_married_echo`, `arc_daeun_year5_apart`, `arc_y5_final_week_jiyeon_outbound` 등. 이미 잘 읽힌다.

## 뜻이나 사실이 틀려 있던 곳

| 사건 | 문제 | 고친 것 |
|---|---|---|
| `arc_35_unorthodox_weight` | “빨간색이면 심장이 내려앉고 파란색이면”. 한국 주식 화면은 빨간색이 오른 것이다 | 색을 빼고 “떨어져 있으면”, “올라 있으면” |
| `arc_late_game_push` | “초록 숫자보다 빨간 숫자가 두 줄 많았다”. 같은 문제 | “번 날보다 잃은 날이 이틀 더 많았다” |
| `race_early_lesson` | “여섯 가지”라면서 다섯 개만 적고, 아저씨 말이 “느낌은 누적이야” | “느낌으로만 하면 결국 잃어” |
| `callback_freelance_second_client` | 일을 거절한 쪽이 “부탁드리겠다”고 말함 | “다음에 기회가 되면 하겠다고 했다” |
| `callback_chose_money_father_echo` | 휴대폰 메모장에 적다가 “펜을 내려놓았다” | 펜을 뺌 |
| `callback_father_promise` | 아버지가 자기를 “아빠”라고 부름 | “아버지는” |

## 고친 예

- **손가락으로 세는 1년** (`arc_y3_ledger_grind`)
  - 전: 통장은 늘었다. 달력은 정직했다. 두 장부가 서로 다른 말을 하고 있었다.
  - 후: 통장 잔고는 늘었다. 대신 1년 동안 만난 사람이 다섯도 안 됐다.
- **또 한강까지 걸었다** (`callback_goal_grounded_echo`)
  - 전: 숫자에서 벗어나 몸을 움직이는 것.
  - 후: 걷다 보니 돈 생각이 조금씩 줄었다.
- **이미 지난 시각** (`arc_y2_chosen_door_none`)
  - 전: 어느 문도 고르지 않은 것도 하루를 쓴 방식이었다. 지금은 지나간 한 약속을 어떻게 기록할지만 남았다. 직접 사과할지, 주소와 시각을 열린 기록으로 남길지, 끝낸 일만 남기고 연락 통로까지 닫을지 정해야 했다.
  - 후: 안 간 것도 자기가 정한 일이었다. 지금이라도 사과를 할지, 못 갔다고 적어만 둘지, 안 보이게 치워 버릴지 정해야 했다.
- **믿었던 쪽에서 온 청구서** (`arc_36_trust_crack`)
  - 전: {name}은 봉투와 그 사람의 얼굴을 번갈아 봤다. 관계에도 청구서가 온다면, 대개 믿음이라는 글씨로 먼저 도착했다.
  - 후: {name}은 봉투와 그 사람의 얼굴을 번갈아 봤다. 그동안 믿고 지냈으니 이 정도는 해 달라는 표정이었다.

## 고친 사건

`story_knee_door`, `story_knee_choice`, `story_prologue_goal`, `cafe_00`, `v2_hanbit_interview`, `v2_hanbit_offer_message`, `story_first_paycheck_feel`, `hyunsu_reunion_later`, `hyunsu_reunion_meet`, `arc_34_doors_open`, `arc_y2_hyunsu_night_bus`, `arc_year2_scene`, `arc_year3_scene`, `arc_year4_scene`, `arc_year5_scene`, `hyunsu_year4_echo`, `arc_36_trust_crack`, `arc_minseo_02_real`, `arc_minseo_03b_not_arrived`, `arc_y1_current_route_open_door`, `arc_y2_bank_limit_review`, `arc_35_alone`, `arc_sangchul_year3`, `arc_sangchul_buried_silence`, `callback_deleted_sns_check`, `callback_honest_comparison_echo`, `amb_headhunter_00`, `callback_daeun_year3_stable_echo`, `callback_asked_father_more_echo`, `callback_medication_visited_echo`, `callback_shared_doubt_echo`, `callback_enjoyed_work_echo`, `hyunsu_reunion_photo`, `habit_portfolio_check`, `callback_gangnam_doubt_echo`, `callback_jaehyuk_exploited_retaliate`, `callback_sangchul_truth_buried_echo`, `callback_gangnam_reason_father_echo`, `amb_freelance_first`, `habit_casino_trip`, `casino_comp_offer`, `gamble_high_room_invite`, `callback_rushed_to_father_echo`, `arc_after_scam`, `health_checkup_reminder`, `drama_startup_offer`, `health_insomnia`, `arc_sangchul_reckoning`, `callback_rushed_to_father_moment`, `arc_y4_family_table_missed`, `hyunsu_year5_call_father_passed`, `callback_medication_ignored_echo`, `race_early_lesson`, `race_number_three`, `race_coworker_encounter`, `arc_y2_worn_face`, `race_mentor_truth`, `race_big_win`, `callback_gangnam_vow_echo`, `arc_y4_family_commitment_none`, `arc_daeun_y5_feelings`, `callback_daeun_committed_gangnam_eve`, `callback_reached_out_35_echo`, `callback_midpoint_steady_echo`, `callback_goal_grounded_echo`, `callback_investment_lesson_echo`, `callback_freelance_second_client`, `leverage_temptation`, `callback_envy_fuel_cost`, `arc_y3_father_avoidance_document`, `sangchul_tip_warning`, `unorthodox_gray_zone_tip`, `arc_35_unorthodox_weight`, `callback_invest_mindset_echo`, `age_35_checkpoint`, `arc_sangchul_stairwell`, `arc_y4_marriage_talk`, `arc_father_passing_platform`, `arc_father_passing_deal_room`, `arc_father_passing_deal_morning`, `callback_chose_money_father_echo`, `arc_daeun_our_home_father_passed`, `arc_late_game_push`, `callback_rushed_to_father_moment_father_passed`, `callback_cut_sns_echo`, `callback_called_hyunsu_scam_echo`, `callback_jaehyuk_stood_up_aftermath`, `cafe_mind_01`, `arc_sangchul_offguard`, `arc_sangchul_human`, `race_number_three_result`, `arc_y2_chosen_door_none`, `arc_jiyeon_truth_moment`, `callback_jiyeon_honest_referral`, `callback_cafe_kindness_reunion`, `arc_sangchul_known_reflex`, `health_mental_burnout_signal`, `arc_y3_ledger_grind`, `callback_sangchul_leveraged_cost`, `callback_called_about_medication_echo`, `callback_declared_dream_check`, `arc_y4_network_bill`, `gamble_y5_empty_hands`, `callback_father_promise`, `work_burnout_monday`, `health_burnout_signal`, `drama_burnout_warning`, `callback_jiyeon_real_talk_echo`, `callback_avoided_comparison_echo`, `arc_money_loneliness_father_passed`, `callback_walked_alone_35_echo`, `arc_jiyeon_verdict_fear`, `arc_jiyeon_verdict_decision`, `callback_called_father_first_echo`
