# 833 영어 감수에 함께 실행한 별도 본편 CJK 원장 감사

착수 커밋 f091ab5와 A7 수정본에서 아래 결과가 같았다. `python3 tools/full_body_translation_scope.py`의 오류 78개와 종합 상태 1줄이다. 한국어 원문은 `content/events/`, 일본어·간체·번체 대상은 각 `content/events_ja/`, `content/events_zh-CN/`, `content/events_zh-TW/`에서 아래 같은 파일명으로 찾는다. 수용 기록은 `content/meta/full_game_localization.json`이다. 현재 공개 데모의 영어·일본어 UI/데모·중문 감사는 별도로 통과했다.

각 로케일에 원문 지문 21건과 사라진 한국어 선택 4건이 있다. 기존 수용 키로 확인할 수 없는 현행 대상은 일본어 59, 중문 각 56이며 원문 지문 오류와 겹칠 수 있다. 두 판의 전체 키 비교에서 증가·감소한 항목은 없었다.

| 사건 파일과 ID | 종류 | 언어 | 키 |
| --- | --- | --- | --- |
| arc_midgame.json · `arc_35_birthday` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.daeun_daily_life` |
| arc_chapter_themes.json · `arc_35_path_cost` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.daeun_shared_first_work_cafe` · `description_if_known.jiyeon_year4_wants_more` |
| arc_midgame.json · `arc_father_quiet_call` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.daeun_first_kind` |
| arc_midgame.json · `arc_final_year_start` | 현행 대상 수용 미확인 | ja | `description_memory_if_known.arc_year_three_crossroads_seen&never_stop` · `description_memory_if_known.arc_year_three_crossroads_seen&pivoted_to_safe` · `description_memory_if_known.arc_year_three_crossroads_seen&plays_hand` |
| arc_midgame.json · `arc_hyunsu_drift` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.jiyeon_acknowledged` |
| arc_web_crossbeams.json · `arc_jiyeon_father_records` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.warned_about_jiyeon` |
| arc_year3_drama.json · `arc_jiyeon_year3` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.jiyeon_referral_met` |
| arc_midgame.json · `arc_paycheck_reality` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.jiyeon_repair_cash_received` |
| arc_chapter_themes.json · `arc_y4_bill_night_jiyeon` | 옛 원문 지문 | ja/zh-CN/zh-TW | `choices/0/result_text` · `choices/1/result_text` · `choices/2/result_text` · `description_memory_if_known/arc_y4_borrowed_name_own_name_counteroffer` · `description_memory_if_known/arc_y4_borrowed_name_partner_review_only` · `description_memory_if_known/arc_y4_borrowed_name_reduced_to_self` · `description_memory_if_known/arc_y4_borrowed_name_requested_complete_terms` · `description_memory_if_known/arc_y4_borrowed_name_withdrew_request` |
| arc_chapter_themes.json · `arc_y4_bill_night_jiyeon` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].result_text` · `choices[1].result_text` · `choices[2].result_text` · `description_memory_if_known.arc_y4_borrowed_name_own_name_counteroffer` · `description_memory_if_known.arc_y4_borrowed_name_partner_review_only` · `description_memory_if_known.arc_y4_borrowed_name_reduced_to_self` · `description_memory_if_known.arc_y4_borrowed_name_requested_complete_terms` · `description_memory_if_known.arc_y4_borrowed_name_withdrew_request` |
| arc_chapter_themes.json · `arc_y4_body_witness_jiyeon` | 옛 원문 지문 | ja/zh-CN/zh-TW | `choices/0/result_text` · `choices/1/text` · `description` |
| arc_chapter_themes.json · `arc_y4_body_witness_jiyeon` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].result_text` · `choices[1].text` · `description` |
| arc_chapter_themes.json · `arc_y4_family_partner_collision_jiyeon` | 옛 원문 지문 | ja/zh-CN/zh-TW | `choices/2/result_text` · `description` |
| arc_chapter_themes.json · `arc_y4_family_partner_collision_jiyeon` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[2].result_text` · `description` |
| arc_chapter_themes.json · `arc_y4_family_table_missed` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.jiyeon_lovers_acknowledged` |
| arc_chapter_themes.json · `arc_y4_three_promises_jiyeon_and_deal` | 옛 원문 지문 | ja/zh-CN/zh-TW | `description_memory_if_known/plays_hand` |
| arc_chapter_themes.json · `arc_y4_three_promises_jiyeon_and_deal` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_memory_if_known.plays_hand` |
| callback_events_5.json · `callback_freelance_second_client` | 옛 원문 지문 | ja/zh-CN/zh-TW | `choices/2/result_text` |
| callback_events_5.json · `callback_freelance_second_client` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[2].result_text` |
| gambling_narrative.json · `gamble_high_room_invite` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].result_text` · `choices[0].text` · `choices[1].result_text` · `choices[1].text` · `description` · `title` |
| gambling_narrative.json · `gamble_y5_empty_hands` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].result_text` · `choices[0].text` · `choices[1].result_text` · `choices[1].text` · `description` · `title` |
| gambling_narrative.json · `gamble_y5_last_table` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].result_text` · `choices[0].text` · `choices[1].result_text` · `choices[1].text` · `description` · `title` |
| gambling_narrative.json · `gamble_y5_stop_ahead` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].result_text` · `choices[0].text` · `choices[1].result_text` · `choices[1].text` · `description` · `title` |
| investment_events.json · `habit_portfolio_check` | 현재 한국어 키 없음 | ja/zh-CN/zh-TW | `choices/2/result_text` · `choices/2/text` |
| investment_events.json · `habit_portfolio_check` | 옛 원문 지문 | ja/zh-CN/zh-TW | `choices/0/text` · `choices/1/result_text` · `choices/1/text` |
| investment_events.json · `habit_portfolio_check` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].text` · `choices[1].result_text` · `choices[1].text` |
| investment_events.json · `habit_portfolio_regular` | 현재 한국어 키 없음 | ja/zh-CN/zh-TW | `choices/2/result_text` · `choices/2/text` |
| investment_events.json · `habit_portfolio_regular` | 옛 원문 지문 | ja/zh-CN/zh-TW | `choices/0/text` · `choices/1/result_text` · `choices/1/text` |
| investment_events.json · `habit_portfolio_regular` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `choices[0].text` · `choices[1].result_text` · `choices[1].text` |
| arc_hyunsu.json · `hyunsu_year4_echo` | 현행 대상 수용 미확인 | ja/zh-CN/zh-TW | `description_if_known.daeun_gangnam_first` · `description_if_known.hyunsu_passed&daeun_gangnam_first` |
