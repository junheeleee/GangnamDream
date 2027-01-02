extends Node

const IMAGE_REGISTRY_SCRIPT := preload("res://autoloads/ImageRegistry.gd")

const EVENT_PATHS = [
	"res://content/events/core_loop_v2_events.json",
	"res://content/events/story_events.json",
	"res://content/events/arc_events.json",
	"res://content/events/arc_hyunsu.json",
	"res://content/events/arc_pre_ending.json",
	"res://content/events/arc_y5_daeun_magnet.json",
	"res://content/events/arc_y5_eight_market.json",
	"res://content/events/arc_y5_eight_pen.json",
	"res://content/events/arc_y5_eight_door.json",
	"res://content/events/arc_y5_owner_window.json",
	"res://content/events/arc_y5_owner_call.json",
	"res://content/events/arc_y5_owner_visit.json",
	"res://content/events/arc_y5_owner_book.json",
	"res://content/events/arc_y5_owner_door.json",
	"res://content/events/arc_y5_house_referral.json",
	"res://content/events/arc_y5_late_birthday.json",
	"res://content/events/easter_eggs.json",
	"res://content/events/viral_events.json",
	"res://content/events/arc_addiction_recovery.json",
	"res://content/events/social_independence.json",
	"res://content/events/arc_drama.json",
	"res://content/events/arc_midgame.json",
	"res://content/events/arc_housing_keepsake.json",
	"res://content/events/ng_plus_events.json",
	"res://content/events/first_fee.json",
	"res://content/events/jiyeon_twenty.json",
	"res://content/events/autumn_meetings.json",
	"res://content/events/daeun_store.json",
	"res://content/events/arc_daeun.json",
	"res://content/events/arc_specialization.json",
	"res://content/events/chapter_cards.json",
	"res://content/events/scenario_cafe.json",
	"res://content/events/scenario_cafe_callback.json",
	"res://content/events/amb_scenarios.json",
	"res://content/events/amb_scenarios2.json",
	"res://content/events/amb_scenarios3.json",
	"res://content/events/amb_scenarios4.json",
	"res://content/events/amb_scenarios5.json",
	"res://content/events/amb_scenarios6.json",
	"res://content/events/life_events.json",
	"res://content/events/life_events2.json",
	"res://content/events/investment_events.json",
	"res://content/events/shadow_events.json",
	"res://content/events/relationship_events.json",
	"res://content/events/relationship_events2.json",
	"res://content/events/hidden_events.json",
	"res://content/events/drama_events.json",
	"res://content/events/drama_events2.json",
	"res://content/events/amb_scenarios7.json",
	"res://content/events/racetrack_events.json",
	"res://content/events/holdem_events.json",
	"res://content/events/gambling_narrative.json",
	"res://content/events/anxiety_events.json",
	"res://content/events/identity_events.json",
	"res://content/events/work_events.json",
	"res://content/events/korea_experience.json",
	"res://content/events/korea_leisure.json",
	"res://content/events/korea_fandom.json",
	"res://content/events/korea_food.json",
	"res://content/events/korea_survival.json",
	"res://content/events/korea_climate.json",
	"res://content/events/korea_geopolitics.json",
	"res://content/events/korea_fortune.json",
	"res://content/events/korea_admin.json",
	"res://content/events/korea_digital.json",
	"res://content/events/korea_education.json",
	"res://content/events/korea_holidays.json",
	"res://content/events/korea_workplace.json",
	"res://content/events/friendship_events.json",
	"res://content/events/rare_encounter_events.json",
	"res://content/events/butterfly_events.json",
	"res://content/events/chain_events.json",
	"res://content/events/callback_events.json",
	"res://content/events/callback_events_2.json",
	"res://content/events/callback_events_3.json",
	"res://content/events/callback_events_4.json",
	"res://content/events/callback_events_5.json",
	"res://content/events/callback_events_6.json",
	"res://content/events/callback_events_7.json",
	"res://content/events/callback_events_8.json",
	"res://content/events/callback_events_9.json",
	"res://content/events/callback_events_10.json",
	"res://content/events/callback_events_11.json",
	"res://content/events/callback_events_12.json",
	"res://content/events/callback_events_13.json",
	"res://content/events/callback_events_14.json",
	"res://content/events/callback_events_15.json",
	"res://content/events/callback_events_16.json",
	"res://content/events/callback_events_17.json",
	"res://content/events/callback_events_18.json",
	"res://content/events/callback_events_19.json",
	"res://content/events/callback_events_20.json",
	"res://content/events/callback_events_21.json",
	"res://content/events/callback_events_22.json",
	"res://content/events/callback_events_23.json",
	"res://content/events/callback_events_24.json",
	"res://content/events/callback_events_25.json",
	"res://content/events/callback_events_26.json",
	"res://content/events/callback_events_27.json",
	"res://content/events/callback_events_28.json",
	"res://content/events/callback_events_29.json",
	"res://content/events/callback_events_30.json",
	"res://content/events/callback_events_31.json",
	"res://content/events/callback_events_32.json",
	"res://content/events/callback_events_33.json",
	"res://content/events/callback_events_34.json",
	"res://content/events/callback_events_35.json",
	"res://content/events/callback_events_36.json",
	"res://content/events/callback_events_37.json",
	"res://content/events/callback_events_38.json",
	"res://content/events/callback_events_39.json",
	"res://content/events/callback_events_40.json",
	"res://content/events/callback_events_41.json",
	"res://content/events/callback_events_42.json",
	"res://content/events/callback_events_43.json",
	"res://content/events/callback_events_44.json",
	"res://content/events/callback_events_45.json",
	"res://content/events/callback_events_46.json",
	"res://content/events/callback_events_47.json",
	"res://content/events/callback_events_48.json",
	"res://content/events/callback_events_49.json",
	"res://content/events/callback_events_50.json",
	"res://content/events/callback_events_51.json",
	"res://content/events/callback_events_52.json",
	"res://content/events/callback_events_53.json",
	"res://content/events/callback_events_54.json",
	"res://content/events/callback_events_55.json",
	"res://content/events/callback_chapter_themes.json",
	"res://content/events/arc_new_characters.json",
	"res://content/events/arc_daeun_extension.json",
	"res://content/events/arc_daeun_romance.json",
	"res://content/events/arc_daeun_married.json",
	"res://content/events/arc_jiyeon_married.json",
	"res://content/events/arc_web_crossbeams.json",
	"res://content/events/arc_chapter_themes.json",
	"res://content/events/arc_year3_drama.json",
	"res://content/events/arc_year_close.json",
	"res://content/events/arc_romance_y5.json",
	"res://content/events/arc_h2_beats.json",
	"res://content/events/arc_date_milestones.json",
	"res://content/events/arc_season_dates.json",
	"res://content/events/arc_romance_specials.json",
]
const ASSETS_PATH = "res://content/assets.json"
const JOBS_PATH = "res://content/jobs.json"
const ITEMS_PATH = "res://content/items.json"
const ENDINGS_PATH = "res://content/endings.json"
const ENDINGS_EN_PATH = "res://content/endings_en.json"
const EVENT_LOCALE_DIR := "res://content/events_%s/"
const ENDINGS_LOCALE_PATH := "res://content/endings_%s.json"
const CATALOG_LOCALE_PATH := "res://locale/catalog_%s.json"
const EXTERNAL_EVENT_TEXT_FIELDS := [
	"title", "description", "subtitle", "description_orthodox",
	"description_unorthodox", "description_low_mental",
	"description_long_gosiwon", "description_long_apartment",
]
const EXTERNAL_EVENT_DICT_FIELDS := [
	"description_if_known", "description_memory_if_known", "description_if_moral",
]
const EXTERNAL_CHOICE_TEXT_FIELDS := ["text", "result_text", "tooltip", "bridge_summary"]
const EXTERNAL_CHOICE_DICT_FIELDS := ["text_if_moral"]
const EXTERNAL_ENDING_TEXT_FIELDS := [
	"title", "subtitle", "description", "detailed_description", "epilogue", "condition",
]
const EXTERNAL_ENDING_DICT_FIELDS := ["description_if_known"]
const NEWS_PATH = "res://content/news_templates.json"
const META_PATH = "res://content/meta/default_meta.json"
const ACHIEVEMENTS_PATH = "res://content/meta/achievements.json"
const CLUES_PATH = "res://content/meta/clues.json"
const THOUGHTS_PATH = "res://content/meta/thoughts.json"
const STORY_RULES_PATH = "res://content/meta/story_rules.json"
const DEMO_CORE_LOOP_V2_PATH = "res://content/meta/demo_core_loop_v2.json"
const SCENE_DIRECTION_MANIFEST_PATH = "res://assets/scene_direction_manifest.json"
const MOD_EVENT_ROOT_KEYS := [
	"id", "title", "description", "category", "rarity", "weight", "hidden",
	"conditions", "tags", "cooldown", "choices", "portrait", "portrait_if_known",
	"portrait_reveal_paragraph", "background", "paragraph_backgrounds", "cg",
	"cg_if_known", "cg_reveal_paragraph", "speaker", "one_time", "result_cg",
	"result_cg_reveal_paragraph", "result_background", "timed", "timer_seconds",
	"timer_default_choice", "description_orthodox", "description_unorthodox",
	"description_low_mental", "description_long_gosiwon", "description_if_known",
	"description_memory_if_known", "description_if_moral", "direction", "living_scene",
	"year_scene_year", "override",
]
const MOD_CHOICE_KEYS := [
	"text", "text_if_moral", "effects", "flags", "follow_up_event", "result_text",
	"result_cg", "result_cg_reveal_paragraph", "result_background", "result_ambience",
	"result_portrait",
	"opportunity", "cast_effects", "relationship_effects", "investment_effects",
	"tendency", "route", "grant_job", "grant_job_display",
	"first_paycheck_ratio", "replace_current_job", "conditions_note", "deferred_follow_up",
	"deferred_delay", "foreshadow", "bridge_summary", "clues", "give_items",
	"requires_item", "requires_story_fact", "housing_keepsake", "housing_upgrade", "year_scene",
	"opportunity_unavailable_fallback",
]
const MOD_EVENT_SCHEDULE_KEYS := [
	"id", "category", "rarity", "weight", "hidden", "conditions", "tags",
	"cooldown", "one_time", "timed", "timer_seconds", "timer_default_choice",
	"year_scene_year",
]
const MOD_CHOICE_SCHEDULE_KEYS := [
	"follow_up_event", "deferred_follow_up", "deferred_delay", "choice_kind",
	"v2_obligation_id", "v2_player_initiated_character",
	"opportunity_unavailable_fallback", "requires_story_fact",
]
## Source-owned, closed slots; not a mod-authored flag expression language.
const STORY_FACT_SLOTS := {
	"arc_jaehyuk_aftermath": [
		"jaehyuk_reported", "jaehyuk_used", "jaehyuk_victim", "jaehyuk_unknown",
	],
	"arc_daeun_later_echo": ["daeun_together", ""],
	"arc_y3_cost_of_knowing": [
		"sangchul_referral_open", "sangchul_referral_open", "sangchul_referral_open",
		"sangchul_referral_closed", "sangchul_referral_closed",
	],
}
const MOD_EXPRESSION_STATEFUL_KEYS := [
	"effects", "flags", "cast_effects", "relationship_effects",
	"investment_effects", "tendency", "route", "grant_job",
	"grant_job_display", "first_paycheck_ratio", "replace_current_job",
	"deferred_follow_up", "deferred_delay", "clues", "give_items",
	"housing_keepsake", "housing_upgrade", "year_scene", "opportunity",
	"opportunity_unavailable_fallback",
]

const JOB_TEXT_EN := {
	"job_01": {"name": "Convenience Store Night Shift", "description": "Hold the counter late at night: rude customers, parcels, cleaning, all alone. Minimum wage, but right now it is everything."},
	"job_02": {"name": "Delivery Rider", "description": "Ride until the phone battery and your body run out. Rainy-day bonuses help, but one accident can end everything."},
	"job_03": {"name": "SME Office Clerk", "description": "You check the clock more and more. Growth is uncertain, but the fixed paycheck keeps you standing."},
	"job_04": {"name": "Call Center Agent", "description": "Two hundred calls a day. Even when cursed at, you answer politely. Either your mind toughens or breaks."},
	"job_05": {"name": "Academy Teaching Assistant", "description": "Copying handouts, attendance, parent calls behind the instructor. The treatment is poor, but knowledge slowly accumulates."},
	"job_06": {"name": "Frontend Developer", "description": "A person who makes screens. Overtime is normal and CSS always strikes from behind. The salary curve is among the best."},
	"job_07": {"name": "Financial Analyst", "description": "Read the market every morning and publish investment views. Sometimes one report moves prices. The market is the teacher."},
	"job_08": {"name": "Corporate Entry-Level Employee", "description": "The brand name has weight. So does the internal competition. Survive office politics and company dinners, and stability follows."},
	"job_09": {"name": "Public Agency Contract Worker", "description": "More stable than private work, but the competition for a permanent seat is fierce. Stress is lower and knowledge builds steadily."},
	"job_10": {"name": "Real Estate Brokerage Assistant", "description": "Search listings, assist contracts, guide clients. The more ground you cover, the clearer the market becomes."},
	"job_11": {"name": "Startup Founder", "description": "A gamble to turn an idea into a product. No salary guarantee, but success has no ceiling. You live between investor meetings and code."},
	"job_12": {"name": "AI Automation Consultant", "description": "Sell AI solutions to companies. You need technical understanding and sales instinct. The market is hot, and so is the competition."},
	"job_13": {"name": "YouTube Creator", "description": "Content is the asset. Grow the channel and ads and sponsorships arrive. Riding trends is everything."},
	"job_14": {"name": "Insurance Salesperson", "description": "Start with acquaintances and expand outward. Network equals performance. Social skill rises, but relationships become products."},
	"job_15": {"name": "Global Company Sales", "description": "English meetings, global pressure, performance incentives. Commission matters more than base pay. Hit targets and Gangnam comes into view."},
}

const ASSET_TEXT_EN := {
	"samsung": {"name": "Hanseong Electronics", "tags": ["low volatility", "quarterly dividend", "Korean blue chip"], "description": "Hanseong Electronics asset. Volatility 8%, risk 2/5."},
	"kakao": {"name": "Daon", "tags": ["medium volatility", "no dividend", "domestic platform"], "description": "Daon asset. Volatility 13%, risk 3/5."},
	"hyundai": {"name": "Daehyeon Motor", "tags": ["medium volatility", "quarterly dividend", "export sensitive"], "description": "Daehyeon Motor asset. Volatility 10%, risk 3/5."},
	"kospi_etf": {"name": "KOSPI 200 ETF", "tags": ["low volatility", "diversified", "tracks KOSPI"], "description": "KOSPI 200 ETF asset. Volatility 6%, risk 2/5."},
	"sp500": {"name": "US Large-Cap ETF", "tags": ["low volatility", "USD asset", "US diversified"], "description": "US Large-Cap ETF asset. Volatility 7%, risk 2/5."},
	"nasdaq": {"name": "US Tech ETF", "tags": ["medium volatility", "USD asset", "tech concentrated"], "description": "US Tech ETF asset. Volatility 11%, risk 3/5."},
	"nvidia": {"name": "Encore", "tags": ["high volatility", "AI theme", "USD asset"], "description": "Encore asset. Volatility 20%, risk 4/5."},
	"ai_chip": {"name": "AI Semiconductor Theme", "tags": ["extreme volatility", "theme concentrated", "USD asset"], "description": "AI semiconductor theme asset. Volatility 24%, risk 5/5."},
	"bitcoin": {"name": "Corecoin", "tags": ["extreme volatility", "no dividend", "cycle sensitive"], "description": "Corecoin asset. Volatility 32%, risk 5/5."},
	"ethereum": {"name": "Novacoin", "tags": ["extreme volatility", "no dividend", "tech ecosystem"], "description": "Novacoin asset. Volatility 35%, risk 5/5."},
	"meme_coin": {"name": "Meme Coin", "tags": ["speculative", "no dividend", "social driven"], "description": "Meme coin asset. Volatility 90%, risk 5/5."},
	"reits": {"name": "REITs ETF", "tags": ["very low volatility", "monthly dividend", "indirect real estate"], "description": "REITs ETF asset. Volatility 4%, risk 2/5."},
	"gangnam_share": {"name": "Gangnam Apartment Fraction", "tags": ["very low volatility", "capital gain", "direct real estate"], "description": "Gangnam apartment fraction asset. Volatility 4%, risk 2/5."},
	"officetel": {"name": "Officetel Fractional Investment", "tags": ["low volatility", "rental income", "low liquidity"], "description": "Officetel fractional investment asset. Volatility 8%, risk 3/5."},
	"seed_startup": {"name": "Friend's Startup Seed", "tags": ["extreme volatility", "no dividend", "network dependent"], "description": "Friend's startup seed asset. Volatility 55%, risk 5/5."},
	"ai_startup": {"name": "AI Startup SAFE", "tags": ["extreme volatility", "no dividend", "long lock-up"], "description": "AI startup SAFE asset. Volatility 50%, risk 5/5."},
	"kospi_3x": {"name": "KOSPI 3x Leverage", "tags": ["extreme volatility", "amplified swings", "long-term danger"], "description": "KOSPI 3x leveraged asset. Volatility 28%, risk 5/5."},
	"nasdaq_3x": {"name": "US Tech 3x ETF", "tags": ["extreme volatility", "USD asset", "amplified swings"], "description": "US Tech 3x ETF asset. Volatility 34%, risk 5/5."},
}

const ITEM_TEXT_EN := {
	"artifact_sangchul_card": {"name": "Im Sangchul's Business Card", "description": "He handed it over the first day you met.\nA private number was written on the back.\nOnly later did you understand what that meant."},
	"artifact_daeun_note": {"name": "Daeun's Post-it Note", "description": "She left it on the fridge before going out.\n'Eat properly.' A short note."},
	"artifact_father_call": {"name": "23-Second Call", "description": "Saved as a screenshot of the call log.\nExplaining why it was saved is difficult."},
	"artifact_jiyeon_text": {"name": "That Morning's Text", "description": "It was the first text she sent.\n'Am I kind of strange?'\nYou answered that she was not."},
	"artifact_jaehyuk_photo": {"name": "Pojangmacha Selfie", "description": "Taken together on the night you met again.\nWhatever happened after, that night he was truly an old friend."},
	"artifact_hyunsu_card": {"name": "Hyunsu's Business Card", "description": "After four years studying for exams.\nSuit. Card. 'It's thanks to you, hyung.'\nYou kept it."},
	"gift_can_coffee": {"name": "Canned Coffee Set", "description": "Inexpensive, gentle, and made for someone enduring another long night."},
	"gift_socks": {"name": "Sock Set", "description": "A practical gift that reveals more care precisely because it is practical."},
	"gift_essay_book": {"name": "Essay Collection", "description": "A book with plenty of room for underlining. The giver's time is part of the gift."},
	"gift_exhibit_catalog": {"name": "Exhibition Catalog", "description": "Something you can only choose if you remember which exhibitions they loved."},
	"gift_scarf": {"name": "Scarf", "description": "Something chosen while thinking of a person who spends too long out in the cold."},
	"gift_perfume": {"name": "Perfume", "description": "A gift whose price arrives first. The pressure may reach them before the feeling does."},
	"gift_wallet": {"name": "Designer Wallet", "description": "A good gift for almost anyone, which may be why it feels special to no one."},
	"gift_necklace": {"name": "Necklace", "description": "The most expensive answer, and the one that misses hardest when it is not the right answer."},
}

const ACHIEVEMENT_TEXT_EN := {
	"five_lives": {"name": "Five Lives", "description": "Completed five total runs. Seoul is not easy.", "hint": "Play 5 runs"},
	"first_billion": {"name": "First KRW 100M", "description": "Finished a run with net assets of at least KRW 100 million.", "hint": "Finished a run with net assets of at least KRW 100 million."},
	"gangnam_dream": {"name": "Gangnam Dream", "description": "Reached the Gangnam Dream ending. Dream or reality?", "hint": "Reach the Gangnam Dream ending"},
	"survived_burnout": {"name": "Burnout Survivor", "description": "Hit bottom and lived through a burnout or mental break ending.", "hint": "Burnout / mental break ending"},
	"startup_exit": {"name": "Successful Exit", "description": "Reached the ending in which you sold your startup.", "hint": "Reached the ending in which you sold your startup."},
	"political_fix": {"name": "Power of Information", "description": "Profited from a political theme. The world belongs to those who know.", "hint": "Reach the political theme ending"},
	"stable_life": {"name": "Small Certain Happiness", "description": "Chose an ordinary but stable life. That takes courage too.", "hint": "Stable or ordinary life ending"},
	"investment_master": {"name": "Investment Master", "description": "Made investing the defining craft of five years. Learned to survive the market, not merely guess it.", "hint": "Reach the investment master ending"},
	"reputation_legend": {"name": "Beginning of a Legend", "description": "Your reputation became legendary. Your name is a brand.", "hint": "Reach the reputation legend ending"},
	"ten_lives": {"name": "Ten Lives", "description": "Lived ten lives. Gangnam no longer feels unfamiliar.", "hint": "Play 10 runs"},
	"beat_addiction": {"name": "Thirty Circles", "description": "Hit the bottom of gambling addiction and climbed back up. The strongest graduation.", "hint": "Complete the addiction recovery arc"},
	"four_seasons": {"name": "Four Seasons", "description": "Spent spring, summer, fall, and winter — all four — with one person.", "hint": "Some years are beautiful four times"},
	"kept_evidence": {"name": "What He Kept", "description": "At the moment of reckoning, drew out something he'd never thrown away — of his own will.", "hint": "Some things are kept for a decisive moment"},
	"drawer_truth": {"name": "The Truth in the Drawer", "description": "Some things only show after the credits end. She had known from the very beginning.", "hint": "Never say it, to the very end — and past the end"},
	"dawn_people": {"name": "Dawn People", "description": "Awake in her hours, five times. People awake at dawn recognize each other.", "hint": "Her time flows differently from everyone else's"},
	"first_pay": {"name": "Earned by Hand", "description": "Closed a month after completing a shift.", "hint": "Closed a month after completing a shift."},
	"month_clear": {"name": "Covered for the Month", "description": "Covered living costs for all four weeks of a month.", "hint": "Covered living costs for all four weeks of a month."},
	"hand_over": {"name": "My Turn to Teach", "description": "Welcomed a coworker to my own business.", "hint": "Welcomed a coworker to my own business."},
	"second_place": {"name": "Two Lights On", "description": "Expanded the business in the same line of work.", "hint": "Expanded the business in the same line of work."},
	"paid_profit": {"name": "After Fees", "description": "Sold shares at a profit after fees.", "hint": "Sold shares at a profit after fees."},
	"cash_out": {"name": "Cash Me Out", "description": "Left Jeongseon Casino with a net gain.", "hint": "Left Jeongseon Casino with a net gain."},
	"first_look": {"name": "In the Mirror", "description": "Wore unlocked clothes and glasses together.", "hint": "Wore unlocked clothes and glasses together."},
	"seoul_album": {"name": "Twelve Frames of Seoul", "description": "Kept twelve different photos from walks in Seoul.", "hint": "Kept twelve different photos from walks in Seoul."},
	"seoul_tailor": {"name": "Across Three Districts", "description": "Bought an outfit for yourself in each of Seongsu, Myeongdong and Gangnam.", "hint": "Bought an outfit for yourself in each of Seongsu, Myeongdong and Gangnam."},
	"work_pins": {"name": "A Résumé in Enamel", "description": "Collected badges from three different jobs.", "hint": "Collected badges from three different jobs."},
	"our_two_prints": {"name": "Two Days Together", "description": "Kept two photos of the same partner in different outfits.", "hint": "Kept two photos of the same partner in different outfits."},
	"wear_memory": {"name": "A Life Remembered", "description": "Wore a keepsake outfit from an ending you reached.", "hint": "Wore a keepsake outfit from an ending you reached."},
	"fifth_slot": {"name": "The Fifth Square", "description": "Finished five years with 96 five-shift weeks across at least three years.", "hint": "Fill all five squares often enough and you learn when to erase one."},
}

const CLUE_TEXT_EN := {
	"clue_hanpd_name": {"title": "Han Dowon Construction", "text": "At the Gangnam network meeting, someone mentioned 'Han Dowon Construction.' Im Sangchul changed the subject without moving a muscle. It is a name he wants to avoid."},
	"clue_father_broker": {"title": "The Broker Named Im", "text": "Before Father guaranteed the debt, a real estate broker in Gangnam introduced him to Park Sangjin and said Park could be trusted. The broker's surname was Im."},
	"clue_sangchul_past": {"title": "Sangchul's Road Up", "text": "A dock worker's son from a coastal town in Chungcheong. Night college, then Gangnam. On the way from poverty to the top, he opened doors for some and stepped on others."},
}

const THOUGHT_TEXT_EN := {
	"thought_whole_picture": {
		"title": "The Whole Picture",
		"description": "The pieces keep gathering in the same place in your head. Han Dowon Construction. The introducer who ruined Father. Sangchul's road up.\n\nIf you sit with them long enough, they may become one picture.",
		"conclusion": "Three nights. You matched registry records, old articles, and memory.\n\nThe name that avoided Han Dowon Construction. The broker named Im who introduced Park Sangjin to Father. The man who came up from Chungcheong by stepping over people.\n\nThey were one person. Im Sangchul.\n\nNo one told Minjun. He built a person from fragments himself.\nThat made it heavier.",
	},
}

var events: Array = []
var events_by_id: Dictionary = {}
var event_english_titles_by_id: Dictionary = {}
var assets: Array = []
var assets_by_id: Dictionary = {}
var jobs: Array = []
var jobs_by_id: Dictionary = {}
var items: Array = []
var items_by_id: Dictionary = {}
var endings: Array = []
var endings_by_id: Dictionary = {}
var news_templates: Array = []
var default_meta: Dictionary = {}
var achievements: Array = []
var achievements_by_id: Dictionary = {}
var clues: Array = []
var clues_by_id: Dictionary = {}
var thoughts: Array = []
var thoughts_by_id: Dictionary = {}
var story_rules: Dictionary = {}
var story_rules_by_event: Dictionary = {}
var demo_core_loop_v2: Dictionary = {}
var scene_direction_manifest: Dictionary = {}
var scene_direction_event_intents_by_id: Dictionary = {}
## Monotonic generation for consumers that memoize authored-data validation.
## Runtime content replacement must go through reload() or notify_content_override().
var content_revision: int = 0
# Display provenance is separate from saved inventory and live registry overrides.
var _inventory_display_loaded_language: String = ""
var _inventory_display_aliases: Dictionary = {}
var _inventory_display_loaded_names: Dictionary = {}
var _inventory_display_pending_language: String = ""
var _inventory_display_pending_revision: int = -1
var _inventory_display_pending_names: Dictionary = {}

func notify_content_override() -> void:
	content_revision += 1

## 한 선택지의 지연 예약을 저장 포맷과 같은 {event_id, delay} 목록으로 정규화한다.
## 기존 문자열과 문자열/객체 혼합 배열을 함께 받으며 빈 id는 예약하지 않는다.
func deferred_follow_ups(owner: Dictionary) -> Array:
	var raw: Variant = owner.get("deferred_follow_up", "")
	var default_delay: int = int(owner.get("deferred_delay", 6))
	var values: Array = raw if raw is Array else [raw]
	var result: Array = []
	for value in values:
		var event_id := ""
		var delay := default_delay
		if value is String:
			event_id = str(value).strip_edges()
		elif value is Dictionary:
			event_id = str((value as Dictionary).get("id", "")).strip_edges()
			delay = int((value as Dictionary).get("delay", default_delay))
		if not event_id.is_empty():
			result.append({"event_id": event_id, "delay": delay})
	return result

func deferred_follow_up_shape_is_valid(owner: Dictionary) -> bool:
	var raw: Variant = owner.get("deferred_follow_up", "")
	if owner.has("deferred_delay") and typeof(owner["deferred_delay"]) != TYPE_INT:
		return false
	if raw is String:
		return true
	if not raw is Array:
		return false
	for value in raw:
		if value is String:
			continue
		if not value is Dictionary:
			return false
		var entry: Dictionary = value
		if not entry.keys().all(func(key): return str(key) in ["id", "delay"]):
			return false
		if not entry.get("id", "") is String:
			return false
		if entry.has("delay") and typeof(entry["delay"]) != TYPE_INT:
			return false
	return true

func _ready():
	reload()

func reload():
	var lang := LocaleManager.language
	var target_catalog := _load_locale_catalog(lang)
	events.clear()
	events_by_id.clear()
	for path in EVENT_PATHS:
		for event in _load_array(path):
			events.append(event)
			events_by_id[event.get("id", "")] = event
	_apply_jaehyuk_article_text("ko")
	_rebuild_english_event_titles()

	# 비한국어는 완성된 EN을 안전망으로 먼저 적용한다. 준비 언어 오버레이가
	# 비어 있거나 일부만 번역돼도 한국어 본문이 화면에 새지 않는다.
	if lang != "ko":
		_apply_event_overlay("en")
		if lang != "en":
			_apply_event_overlay(lang)
	# Data mods are applied after localization so an explicit story rewrite is
	# never silently replaced by the built-in language overlay.
	_apply_event_mods()

	assets = _load_array(ASSETS_PATH)
	if lang != "ko":
		_apply_catalog_en_overlay(assets, ASSET_TEXT_EN)
		_apply_catalog_locale_overlay(assets, target_catalog, "assets")
	_apply_catalog_presets(assets, "assets")
	assets_by_id = _index_by_id(assets)
	jobs = _load_array(JOBS_PATH)
	if lang != "ko":
		_apply_catalog_en_overlay(jobs, JOB_TEXT_EN)
		_apply_catalog_locale_overlay(jobs, target_catalog, "jobs")
	_apply_catalog_presets(jobs, "jobs")
	jobs_by_id = _index_by_id(jobs)
	items = _load_array(ITEMS_PATH)
	if lang != "ko":
		_apply_catalog_en_overlay(items, ITEM_TEXT_EN)
		_apply_catalog_locale_overlay(items, target_catalog, "items")
	_apply_catalog_presets(items, "items")
	items_by_id = _index_by_id(items)
	_capture_inventory_display_snapshot(lang)
	endings = _load_array(ENDINGS_PATH)
	endings_by_id = _index_by_id(endings)
	if lang != "ko":
		_apply_endings_overlay("en")
		if lang != "en":
			_apply_endings_overlay(lang)
	news_templates = _load_array(NEWS_PATH)
	if lang != "ko":
		_apply_catalog_en_overlay(news_templates, _load_dict("res://locale/news_en.json"))
		_apply_catalog_locale_overlay(news_templates, target_catalog, "news")
	_apply_catalog_presets(news_templates, "news_templates")
	default_meta = _load_dict(META_PATH)
	achievements = _load_array(ACHIEVEMENTS_PATH)
	if lang != "ko":
		_apply_catalog_en_overlay(achievements, ACHIEVEMENT_TEXT_EN)
		_apply_catalog_locale_overlay(achievements, target_catalog, "achievements")
	achievements_by_id = _index_by_id(achievements)
	clues = _load_array(CLUES_PATH)
	if lang != "ko":
		_apply_catalog_en_overlay(clues, CLUE_TEXT_EN)
		_apply_catalog_locale_overlay(clues, target_catalog, "clues")
	clues_by_id = _index_by_id(clues)
	thoughts = _load_array(THOUGHTS_PATH)
	if lang != "ko":
		_apply_catalog_en_overlay(thoughts, THOUGHT_TEXT_EN)
		_apply_catalog_locale_overlay(thoughts, target_catalog, "thoughts")
	thoughts_by_id = _index_by_id(thoughts)
	story_rules = _load_dict(STORY_RULES_PATH)
	var raw_event_rules: Variant = story_rules.get("events", {})
	story_rules_by_event = raw_event_rules if raw_event_rules is Dictionary else {}
	demo_core_loop_v2 = _load_dict(DEMO_CORE_LOOP_V2_PATH)
	scene_direction_manifest = _load_dict(SCENE_DIRECTION_MANIFEST_PATH)
	scene_direction_event_intents_by_id.clear()
	var raw_intents: Variant = scene_direction_manifest.get("event_intents", {})
	if raw_intents is Dictionary:
		for intent_variant in raw_intents:
			var intent := str(intent_variant)
			var event_ids: Variant = (raw_intents as Dictionary).get(intent_variant, [])
			if not event_ids is Array:
				continue
			for event_id_variant in event_ids:
				scene_direction_event_intents_by_id[str(event_id_variant)] = intent
	content_revision += 1

func is_archived_property_execution(event_id: String) -> bool:
	var event: Dictionary = events_by_id.get(event_id, {})
	var tags: Variant = event.get("tags", [])
	return tags is Array and "author_only" in tags and "property_contract_execution" in tags

func find_event(event_id):
	return events_by_id.get(event_id, {})

func english_event_title(event_id: String, fallback: String = "") -> String:
	return str(event_english_titles_by_id.get(event_id, fallback))

func english_clue_title(clue_id: String, fallback: String = "") -> String:
	return str(CLUE_TEXT_EN.get(clue_id, {}).get("title", fallback))

func english_thought_title(thought_id: String, fallback: String = "") -> String:
	return str(THOUGHT_TEXT_EN.get(thought_id, {}).get("title", fallback))

func find_story_rule(event_id: String) -> Dictionary:
	var rule: Variant = story_rules_by_event.get(event_id, {})
	return rule if rule is Dictionary else {}

func story_prerequisites_met(event_id: String, context: Dictionary) -> bool:
	var logic: Variant = find_story_rule(event_id).get("logic", {})
	if not logic is Dictionary:
		return true
	var prerequisites: Variant = (logic as Dictionary).get("prerequisites", {})
	if not prerequisites is Dictionary or (prerequisites as Dictionary).is_empty():
		return true
	var all_clauses: Variant = (prerequisites as Dictionary).get("all", [])
	if all_clauses is Array:
		for clause in all_clauses:
			if not clause is Dictionary or not _story_clause_met(clause, context):
				return false
	var any_clauses: Variant = (prerequisites as Dictionary).get("any", [])
	if any_clauses is Array and not (any_clauses as Array).is_empty():
		for clause in any_clauses:
			if clause is Dictionary and _story_clause_met(clause, context):
				return true
		return false
	return true

func _story_clause_met(clause: Dictionary, context: Dictionary) -> bool:
	var actual: Variant = _story_context_value(context, str(clause.get("path", "")))
	var expected: Variant = clause.get("value")
	if clause.get("any") is Array:
		for sub in clause.any:
			if sub is Dictionary and _story_clause_met(sub, context):
				return true
		return false
	var op := str(clause.get("op", "eq"))
	match op:
		"has", "lacks":
			var present := false
			if actual is Dictionary:
				present = actual.has(expected)
				if present and clause.path == "flags":
					present = _story_value_truthy(actual[expected])
			elif actual is Array:
				present = _story_array_has(actual, expected)
			elif actual is String:
				present = str(expected) in actual
			return present if op == "has" else not present
		"contains", "not_contains":
			var values: Array = actual if actual is Array else [actual if actual != null else ""]
			for item in values:
				if str(expected) in str(item):
					return op == "contains"
			return op == "not_contains"
		"eq":
			return actual == expected
		"neq":
			return actual != expected
		"in":
			return expected is Array and _story_array_has(expected, actual)
		"not_in":
			return expected is Array and not _story_array_has(expected, actual)
		"gte":
			return (actual is int or actual is float) \
					and (expected is int or expected is float) \
					and float(actual) >= float(expected)
		"lte":
			return (actual is int or actual is float) \
					and (expected is int or expected is float) \
					and float(actual) <= float(expected)
		"truthy":
			return _story_value_truthy(actual)
		"falsy":
			return not _story_value_truthy(actual)
	return false

func _story_array_has(items: Array, value: Variant) -> bool:
	# Godot JSON parses numbers as floats. Array.has treats 2 and 2.0 as different keys.
	if value is int or value is float:
		for item in items:
			if (item is int or item is float) and item == value:
				return true
		return false
	return items.has(value)

func _story_value_truthy(value: Variant) -> bool:
	match typeof(value):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return value
		TYPE_INT, TYPE_FLOAT:
			return value != 0
		TYPE_STRING, TYPE_STRING_NAME:
			return not str(value).is_empty()
		TYPE_ARRAY, TYPE_DICTIONARY:
			return not value.is_empty()
	return true

func _story_context_value(context: Dictionary, path: String) -> Variant:
	if path.is_empty():
		return null
	var value: Variant = context
	for segment in path.split("."):
		if not value is Dictionary:
			return null
		value = (value as Dictionary).get(segment)
	return value

func get_story_presentation(event_id: String) -> Dictionary:
	var presentation: Variant = find_story_rule(event_id).get("presentation", {})
	return presentation if presentation is Dictionary else {}

func get_story_transition(from_event_id: String, to_event_id: String) -> Dictionary:
	var contracts: Variant = scene_direction_manifest.get("transition_edges", {})
	if contracts is Dictionary:
		var contract: Variant = (contracts as Dictionary).get(
			"%s->%s" % [from_event_id, to_event_id], {})
		if contract is Dictionary and not (contract as Dictionary).is_empty():
			return (contract as Dictionary).duplicate(true)
	# Unknown/modded edges must never inherit a decorative wipe. Shipping data
	# is required to be exhaustive by scene_direction_catalog.py.
	return {
		"mode": "none",
		"audio_policy": "continue",
		"reduced_motion": "static_update",
		"unclassified": true,
	}

func get_scene_direction_event_intent(event_id: String) -> String:
	return str(scene_direction_event_intents_by_id.get(event_id, "none"))

func get_scene_direction_background_profile(background_id: String) -> Dictionary:
	var profiles: Variant = scene_direction_manifest.get("background_profiles", {})
	if not profiles is Dictionary:
		return {}
	var profile: Variant = (profiles as Dictionary).get(background_id, {})
	return (profile as Dictionary).duplicate(true) if profile is Dictionary else {}

func get_scene_direction_activity_contract(activity_id: String) -> Dictionary:
	var contracts: Variant = scene_direction_manifest.get("activity_contracts", {})
	if not contracts is Dictionary:
		return {}
	var contract: Variant = (contracts as Dictionary).get(activity_id, {})
	return (contract as Dictionary).duplicate(true) if contract is Dictionary else {}

func get_scene_direction_ending_contract(ending_id: String) -> Dictionary:
	var contracts: Variant = scene_direction_manifest.get("ending_contracts", {})
	if not contracts is Dictionary:
		return {}
	var contract: Variant = (contracts as Dictionary).get(ending_id, {})
	return (contract as Dictionary).duplicate(true) if contract is Dictionary else {}

func get_all_events():
	return events

func get_events(category):
	if category.is_empty():
		return events
	var filtered: Array = []
	for event in events:
		if event.get("category", "") == category:
			filtered.append(event)
	return filtered

func _apply_event_mods() -> void:
	for path in ModLoader.enabled_event_pack_paths():
		var parsed: Variant = _parse_json(path)
		var raw_events: Variant = parsed.get("events", []) if parsed is Dictionary else parsed
		if not raw_events is Array:
			push_warning("Skipping event mod without an events array: %s" % path)
			continue
		var pack_ids: Dictionary = {}
		for raw_event in raw_events:
			if raw_event is Dictionary:
				pack_ids[str((raw_event as Dictionary).get("id", ""))] = true
		for raw_event in raw_events:
			if not raw_event is Dictionary:
				push_warning("Skipping non-object event in mod: %s" % path)
				continue
			var source := raw_event as Dictionary
			var event_id := str(source.get("id", ""))
			if event_id.is_empty() or not _is_safe_mod_event_id(event_id):
				push_warning("Skipping event mod with unsafe id '%s': %s" % [event_id, path])
				continue
			if events_by_id.has(event_id):
				if not bool(source.get("override", false)):
					push_warning("Built-in event id wins; add override=true to rewrite it: %s" % event_id)
					continue
				var base: Dictionary = events_by_id[event_id]
				var merged := _merge_mod_event_override(base, source, path)
				if merged.is_empty():
					continue
				var index := events.find(base)
				if index >= 0:
					events[index] = merged
				events_by_id[event_id] = merged
				if source.get("title", null) is String \
						and not str(source.get("title", "")).is_empty():
					event_english_titles_by_id[event_id] = str(source.get("title", ""))
				continue
			var clean := _sanitize_new_mod_event(source, pack_ids, path)
			if clean.is_empty():
				continue
			events.append(clean)
			events_by_id[event_id] = clean
			if not str(clean.get("title", "")).is_empty():
				event_english_titles_by_id[event_id] = str(clean.get("title", ""))

func _sanitize_new_mod_event(source: Dictionary, pack_ids: Dictionary, path: String) -> Dictionary:
	if not _mod_event_root_keys_valid(source, path):
		return {}
	if str(source.get("title", "")).strip_edges().is_empty() \
			or str(source.get("description", "")).strip_edges().is_empty():
		push_warning("Skipping event mod with empty title/description: %s" % path)
		return {}
	if str(source.get("category", "")) == "story" \
			or str(source.get("rarity", "common")) == "story" \
			or float(source.get("weight", 1.0)) <= 0.0 \
			or bool(source.get("hidden", false)):
		push_warning("Skipping non-random event mod '%s'; custom events must join the random pool" % source.get("id", ""))
		return {}
	if not source.get("conditions", {}) is Dictionary or not source.get("tags", []) is Array:
		push_warning("Skipping event mod with invalid conditions/tags: %s" % source.get("id", ""))
		return {}
	var raw_choices: Variant = source.get("choices", [])
	if not raw_choices is Array or (raw_choices as Array).is_empty():
		push_warning("Skipping event mod without choices: %s" % source.get("id", ""))
		return {}
	var clean_choices: Array = []
	for raw_choice in raw_choices:
		if not raw_choice is Dictionary:
			push_warning("Skipping event mod with a non-object choice: %s" % source.get("id", ""))
			return {}
		var choice := (raw_choice as Dictionary).duplicate(true)
		if not _mod_choice_valid(choice, {}, pack_ids, path):
			return {}
		clean_choices.append(choice)
	if not _mod_opportunity_topology_valid(clean_choices):
		push_warning("Skipping event mod with invalid opportunity exit topology: %s" % path)
		return {}
	var clean := source.duplicate(true)
	clean.erase("override")
	clean["hidden"] = false
	clean["rarity"] = str(clean.get("rarity", "common"))
	clean["weight"] = maxf(0.01, float(clean.get("weight", 1.0)))
	clean["cooldown"] = maxi(3, int(clean.get("cooldown", 3)))
	var tags: Array = clean.get("tags", []).duplicate()
	if not tags.has("modded"):
		tags.append("modded")
	clean["tags"] = tags
	clean["choices"] = clean_choices
	return clean


func _mod_opportunity_topology_valid(choices: Array) -> bool:
	var fallback_count := 0
	var opportunity_count := 0
	var unconditional_exit_count := 0
	for choice_value in choices:
		if not choice_value is Dictionary:
			return false
		var clean_choice: Dictionary = choice_value
		if bool(clean_choice.get("opportunity_unavailable_fallback", false)):
			fallback_count += 1
		var opportunity: Variant = clean_choice.get("opportunity", {})
		if opportunity is Dictionary \
				and not (opportunity as Dictionary).is_empty():
			opportunity_count += 1
		elif not bool(clean_choice.get(
				"opportunity_unavailable_fallback", false)) \
				and str(clean_choice.get("requires_item", "")).strip_edges().is_empty():
			unconditional_exit_count += 1
	if fallback_count > 1 or (fallback_count > 0 and opportunity_count == 0):
		return false
	if opportunity_count > 0 \
			and fallback_count == 0 and unconditional_exit_count == 0:
		return false
	return true

func story_choice_fact_layout_valid(event: Dictionary) -> bool:
	var event_id: Variant = event.get("id", "")
	if not event_id is String or not STORY_FACT_SLOTS.has(event_id):
		return false
	var raw_choices: Variant = event.get("choices", null)
	var slots: Array = STORY_FACT_SLOTS[event_id]
	if not raw_choices is Array or (raw_choices as Array).size() != slots.size():
		return false
	var choices: Array = raw_choices
	for index in range(choices.size()):
		if not choices[index] is Dictionary:
			return false
		var choice: Dictionary = choices[index]
		var expected: String = slots[index]
		if expected.is_empty():
			if choice.has("requires_story_fact"):
				return false
		else:
			var marker: Variant = choice.get("requires_story_fact", null)
			if not marker is String or marker != expected:
				return false
		for earlier in range(index):
			if choices[earlier] == choice:
				return false
	return true


func story_choice_fact_index(event: Dictionary, choice: Dictionary) -> int:
	if not story_choice_fact_layout_valid(event):
		return -1
	var choices: Array = event["choices"]
	for index in range(choices.size()):
		# Equality alone would admit a detached or forged choice at commit.
		if is_same(choices[index], choice):
			return index
	return -1


func _merge_mod_event_override(
		base: Dictionary,
		source: Dictionary,
		path: String) -> Dictionary:
	if not _mod_event_root_keys_valid(source, path):
		return {}
	var base_choices: Variant = base.get("choices", [])
	var source_choices: Variant = source.get("choices", [])
	if not base_choices is Array or not source_choices is Array:
		return {}
	if STORY_FACT_SLOTS.has(base.get("id", "")) \
			and not story_choice_fact_layout_valid(base):
		return {}
	# The sole count migration: retain the source-owned neutral fourth option
	# when a pre-repair three-choice aftermath text mod is loaded.
	var legacy_aftermath: bool = base.get("id", "") == "arc_jaehyuk_aftermath" \
		and story_choice_fact_layout_valid(base) \
		and (base_choices as Array).size() == 4 \
		and (source_choices as Array).size() == 3
	if (base_choices as Array).size() != (source_choices as Array).size() \
			and not legacy_aftermath:
		push_warning("Skipping event override with changed choice count: %s" % base.get("id", ""))
		return {}
	var merged := base.duplicate(true)
	for key in source.keys():
		var key_name := str(key)
		if key_name == "override" or key_name == "choices" or key_name in MOD_EVENT_SCHEDULE_KEYS:
			continue
		merged[key_name] = source[key]
	var merged_choices: Array = []
	for index in range((source_choices as Array).size()):
		var base_choice: Dictionary = (base_choices as Array)[index]
		if not (source_choices as Array)[index] is Dictionary:
			push_warning("Skipping event override with a non-object choice: %s" % base.get("id", ""))
			return {}
		var choice := ((source_choices as Array)[index] as Dictionary).duplicate(true)
		if STORY_FACT_SLOTS.has(base.get("id", "")):
			# A second gate could hide the only factually true response. Reject
			# this override (the loader retains base), not the player's history.
			for gate_key in ["requires_item", "opportunity", "opportunity_unavailable_fallback"]:
				if choice.has(gate_key):
					push_warning("Skipping story fact override with an extra choice gate: %s" % path)
					return {}
		if str(base_choice.get("choice_kind", "")).strip_edges().to_lower() \
				== "expression":
			for raw_key in choice.keys():
				if str(raw_key) in MOD_EXPRESSION_STATEFUL_KEYS:
					push_warning(
						"Skipping expression-choice override with stateful key '%s': %s"
						% [str(raw_key), path])
					return {}
		var allowed_core := _choice_produced_flags(base_choice)
		if not _mod_choice_valid(
				choice, allowed_core, {}, path,
				bool(base_choice.get(
					"opportunity_unavailable_fallback", false)),
				str(base_choice.get("requires_story_fact", ""))):
			return {}
		for schedule_key in MOD_CHOICE_SCHEDULE_KEYS:
			if base_choice.has(schedule_key):
				choice[schedule_key] = base_choice[schedule_key]
			else:
				choice.erase(schedule_key)
		if not bool(base_choice.get(
				"opportunity_unavailable_fallback", false)):
			choice["flags"] = _merged_choice_flags(base_choice, choice)
			_preserve_nested_choice_flags(base_choice, choice)
		merged_choices.append(choice)
	if legacy_aftermath:
		merged_choices.append((base_choices[3] as Dictionary).duplicate(true))
	if not _mod_opportunity_topology_valid(merged_choices):
		push_warning(
			"Skipping event override with invalid opportunity exit topology: %s" % path)
		return {}
	merged["choices"] = merged_choices
	return merged

func _mod_event_root_keys_valid(source: Dictionary, path: String) -> bool:
	for key in source.keys():
		if not str(key) in MOD_EVENT_ROOT_KEYS:
			push_warning("Skipping event mod with unsupported root key '%s': %s" % [key, path])
			return false
	return true

func _mod_choice_valid(
		choice: Dictionary,
		allowed_core_flags: Dictionary,
		pack_ids: Dictionary,
		path: String,
		inherited_opportunity_fallback: bool = false,
		inherited_story_fact: String = "") -> bool:
	for key in choice.keys():
		if not str(key) in MOD_CHOICE_KEYS:
			push_warning("Skipping event mod with unsupported choice key '%s': %s" % [key, path])
			return false
	if choice.has("requires_story_fact"):
		var marker: Variant = choice["requires_story_fact"]
		if inherited_story_fact.is_empty() or not marker is String \
				or marker != inherited_story_fact:
			push_warning("Skipping event mod with forged story fact: %s" % path)
			return false
	if str(choice.get("text", "")).strip_edges().is_empty() \
			or str(choice.get("result_text", "")).strip_edges().is_empty():
		push_warning("Skipping event mod with empty choice text/result: %s" % path)
		return false
	if choice.has("result_portrait"):
		var raw_result_portrait: Variant = choice.get("result_portrait")
		var result_portrait_id := str(raw_result_portrait).strip_edges() \
			if raw_result_portrait is String else ""
		if result_portrait_id.is_empty() \
				or not IMAGE_REGISTRY_SCRIPT.PORTRAITS.has(result_portrait_id):
			push_warning(
				"Skipping event mod with invalid result_portrait '%s': %s"
					% [str(raw_result_portrait), path])
			return false
	var fallback_marker: Variant = choice.get(
		"opportunity_unavailable_fallback", false)
	if choice.has("opportunity_unavailable_fallback") \
			and (not fallback_marker is bool or not bool(fallback_marker)):
		push_warning(
			"Skipping event mod with malformed opportunity fallback: %s" % path)
		return false
	if inherited_opportunity_fallback or bool(fallback_marker):
		var fallback_keys := [
			"text", "result_text", "opportunity_unavailable_fallback",
		]
		for key in choice.keys():
			if str(key) not in fallback_keys:
				push_warning(
					"Skipping stateful opportunity fallback key '%s': %s"
						% [str(key), path])
				return false
	for flag in _choice_produced_flags(choice).keys():
		if not str(flag).begins_with("mod_") and not allowed_core_flags.has(flag):
			push_warning("Skipping event mod with unnamespaced flag '%s': %s" % [flag, path])
			return false
	var immediate_target := str(choice.get("follow_up_event", ""))
	if not immediate_target.is_empty() and not pack_ids.is_empty() \
			and not pack_ids.has(immediate_target):
		push_warning("Skipping event mod with cross-pack follow-up '%s': %s" \
			% [immediate_target, path])
		return false
	if not deferred_follow_up_shape_is_valid(choice):
		push_warning("Skipping event mod with malformed deferred follow-up: %s" % path)
		return false
	for entry_value in deferred_follow_ups(choice):
		var target := str((entry_value as Dictionary).get("event_id", ""))
		if not pack_ids.is_empty() and not pack_ids.has(target):
			push_warning("Skipping event mod with cross-pack follow-up '%s': %s" % [target, path])
			return false
	return true

func _choice_produced_flags(choice: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for flag in choice.get("flags", []):
		if not str(flag).is_empty():
			result[str(flag)] = true
	var opportunity: Variant = choice.get("opportunity", {})
	if opportunity is Dictionary:
		for key in ["win_flag", "lose_flag"]:
			var flag := str((opportunity as Dictionary).get(key, ""))
			if not flag.is_empty():
				result[flag] = true
	var cast_effects: Variant = choice.get("cast_effects", {})
	if cast_effects is Dictionary:
		for cast_value in (cast_effects as Dictionary).values():
			if cast_value is Dictionary:
				for flag in (cast_value as Dictionary).get("flags", []):
					if not str(flag).is_empty():
						result[str(flag)] = true
	return result

func _merged_choice_flags(base_choice: Dictionary, mod_choice: Dictionary) -> Array:
	var result: Array = []
	for flag in base_choice.get("flags", []):
		if not result.has(flag):
			result.append(flag)
	for flag in mod_choice.get("flags", []):
		if str(flag).begins_with("mod_") and not result.has(flag):
			result.append(flag)
	return result

func _preserve_nested_choice_flags(base_choice: Dictionary, mod_choice: Dictionary) -> void:
	var base_opportunity: Variant = base_choice.get("opportunity", {})
	if base_opportunity is Dictionary:
		var opportunity: Dictionary = mod_choice.get("opportunity", {}).duplicate(true) \
				if mod_choice.get("opportunity", {}) is Dictionary else {}
		for key in ["win_flag", "lose_flag"]:
			if (base_opportunity as Dictionary).has(key):
				opportunity[key] = (base_opportunity as Dictionary)[key]
		if not opportunity.is_empty():
			mod_choice["opportunity"] = opportunity
	var base_cast: Variant = base_choice.get("cast_effects", {})
	if not base_cast is Dictionary:
		return
	var mod_cast: Dictionary = mod_choice.get("cast_effects", {}).duplicate(true) \
			if mod_choice.get("cast_effects", {}) is Dictionary else {}
	for cast_id in (base_cast as Dictionary).keys():
		var base_row: Variant = (base_cast as Dictionary)[cast_id]
		if not base_row is Dictionary or not (base_row as Dictionary).has("flags"):
			continue
		var mod_row: Dictionary = mod_cast.get(cast_id, {}).duplicate(true) \
				if mod_cast.get(cast_id, {}) is Dictionary else {}
		var flags: Array = (base_row as Dictionary).get("flags", []).duplicate()
		for flag in mod_row.get("flags", []):
			if str(flag).begins_with("mod_") and not flags.has(flag):
				flags.append(flag)
		mod_row["flags"] = flags
		mod_cast[cast_id] = mod_row
	if not mod_cast.is_empty():
		mod_choice["cast_effects"] = mod_cast

func _is_safe_mod_event_id(event_id: String) -> bool:
	if event_id.is_empty() or event_id.length() > 96:
		return false
	for i in range(event_id.length()):
		var cp := event_id.unicode_at(i)
		if not ((cp >= 97 and cp <= 122) or (cp >= 48 and cp <= 57) or cp == 95):
			return false
	return true

func _apply_catalog_presets(rows: Array, section: String) -> void:
	var index: Dictionary = _index_by_id(rows)
	for path in ModLoader.enabled_preset_paths():
		var parsed: Variant = _parse_json(path)
		if not parsed is Dictionary:
			push_warning("Skipping non-object balance preset: %s" % path)
			continue
		var patches: Variant = (parsed as Dictionary).get(section, [])
		if not patches is Array:
			push_warning("Skipping invalid preset section '%s': %s" % [section, path])
			continue
		for raw_patch in patches:
			if not raw_patch is Dictionary:
				continue
			var patch := raw_patch as Dictionary
			var row_id := str(patch.get("id", ""))
			if row_id.is_empty() or not index.has(row_id):
				push_warning("Preset cannot add unknown %s id '%s': %s" % [section, row_id, path])
				continue
			var base: Dictionary = index[row_id]
			var merged := _merge_existing_catalog_row(base, patch, path)
			var row_index := rows.find(base)
			if row_index >= 0:
				rows[row_index] = merged
			index[row_id] = merged

func _merge_existing_catalog_row(base: Dictionary, patch: Dictionary, path: String) -> Dictionary:
	var merged := base.duplicate(true)
	for key in patch.keys():
		var key_name := str(key)
		if key_name == "id":
			continue
		if not base.has(key_name):
			push_warning("Ignoring unknown preset field '%s' for %s in %s" % [key_name, base.get("id", ""), path])
			continue
		if patch[key] is Dictionary and base[key_name] is Dictionary:
			merged[key_name] = _merge_existing_catalog_dictionary(
				base[key_name] as Dictionary,
				patch[key] as Dictionary,
				path,
				"%s.%s" % [base.get("id", ""), key_name])
		elif not _catalog_values_compatible(base[key_name], patch[key]):
			push_warning("Ignoring preset type mismatch for '%s.%s' in %s" % [base.get("id", ""), key_name, path])
		else:
			merged[key_name] = patch[key]
	return merged

func _merge_existing_catalog_dictionary(
		base: Dictionary,
		patch: Dictionary,
		path: String,
		field_path: String) -> Dictionary:
	var merged := base.duplicate(true)
	for key in patch.keys():
		var key_name := str(key)
		if not base.has(key_name):
			push_warning("Ignoring unknown preset field '%s.%s' in %s" % [field_path, key_name, path])
			continue
		if patch[key] is Dictionary and base[key_name] is Dictionary:
			merged[key_name] = _merge_existing_catalog_dictionary(
				base[key_name] as Dictionary,
				patch[key] as Dictionary,
				path,
				"%s.%s" % [field_path, key_name])
		elif not _catalog_values_compatible(base[key_name], patch[key]):
			push_warning("Ignoring preset type mismatch for '%s.%s' in %s" % [field_path, key_name, path])
		else:
			merged[key_name] = patch[key]
	return merged

func _catalog_values_compatible(base_value: Variant, patch_value: Variant) -> bool:
	var base_type := typeof(base_value)
	var patch_type := typeof(patch_value)
	if base_type in [TYPE_INT, TYPE_FLOAT] and patch_type in [TYPE_INT, TYPE_FLOAT]:
		return true
	if base_type != patch_type:
		return false
	if base_type != TYPE_ARRAY:
		return true
	var base_array := base_value as Array
	var patch_array := patch_value as Array
	if patch_array.is_empty():
		return true
	if base_array.is_empty():
		return false
	for value in patch_array:
		if not _catalog_values_compatible(base_array[0], value):
			return false
	return true

func _rebuild_english_event_titles() -> void:
	event_english_titles_by_id.clear()
	for event_variant in events:
		if not event_variant is Dictionary:
			continue
		var event := event_variant as Dictionary
		var event_id := str(event.get("id", ""))
		var title := str(event.get("title", ""))
		if not event_id.is_empty() and not title.strip_edges().is_empty():
			event_english_titles_by_id[event_id] = title
	_overlay_english_event_titles(EVENT_LOCALE_DIR % "en")
	var community_dir := ModLoader.language_events_dir("en")
	if not community_dir.is_empty():
		_overlay_english_event_titles(community_dir)

func _overlay_english_event_titles(overlay_dir: String) -> void:
	var directory_path := ProjectSettings.globalize_path(overlay_dir) \
		if overlay_dir.begins_with("user://") else overlay_dir
	var directory := DirAccess.open(directory_path)
	if not directory:
		return
	directory.list_dir_begin()
	var file_name := directory.get_next()
	while not file_name.is_empty():
		if file_name.ends_with(".json"):
			for event_variant in _load_array(overlay_dir.path_join(file_name)):
				if not event_variant is Dictionary:
					continue
				var event := event_variant as Dictionary
				if not event.get("title", null) is String:
					continue
				var event_id := str(event.get("id", ""))
				var title := str(event.get("title", ""))
				if not event_id.is_empty() and not title.strip_edges().is_empty():
					event_english_titles_by_id[event_id] = title
		file_name = directory.get_next()
	directory.list_dir_end()

# The article's two conditional choices use their original localized text.
# Apply each language before community translations and data-mod overrides.
func _apply_jaehyuk_article_text(lang: String) -> void:
	var event: Dictionary = events_by_id.get("arc_jaehyuk_aftermath", {})
	var words: Dictionary = preload("res://locale/year_three_choices.json").data
	for choice: Dictionary in event.get("choices", []):
		var marker: String = choice.get("requires_story_fact", "")
		if marker in ["jaehyuk_reported", "jaehyuk_victim"] and words.get(marker, {}).has(lang):
			choice.merge(words[marker][lang], true)

func _apply_event_overlay(lang: String) -> void:
	_apply_event_overlay_dir(EVENT_LOCALE_DIR % lang, false)
	_apply_jaehyuk_article_text(lang)
	var community_dir := ModLoader.language_events_dir(lang)
	if not community_dir.is_empty():
		_apply_event_overlay_dir(community_dir, true)

func _apply_event_overlay_dir(overlay_dir: String, external: bool) -> void:
	var directory_path := ProjectSettings.globalize_path(overlay_dir) if overlay_dir.begins_with("user://") else overlay_dir
	var da := DirAccess.open(directory_path)
	if not da:
		return
	da.list_dir_begin()
	var fname := da.get_next()
	while fname != "":
		if fname.ends_with(".json"):
			for raw_event in _load_array(overlay_dir.path_join(fname)):
				var ev: Dictionary = _sanitize_external_event_overlay(raw_event) if external else raw_event
				var eid: String = str(ev.get("id", ""))
				if eid == "":
					continue
				if events_by_id.has(eid):
					var old = events_by_id[eid]
					var merged := _merge_event_overlay(old, ev)
					var idx = events.find(old)
					if idx >= 0:
						events[idx] = merged
					events_by_id[eid] = merged
		fname = da.get_next()

func _merge_event_overlay(base_event: Dictionary, overlay_event: Dictionary) -> Dictionary:
	var merged: Dictionary = base_event.duplicate(true)
	if overlay_event.has("description") and not overlay_event.has("description_cycle"):
		merged.erase("description_cycle")
	for key in overlay_event.keys():
		if key == "description_cycle":
			# Never mix languages within a body or let a translation change
			# the number of visits in a cycle. Fall back to the local base.
			var cycle: Variant = overlay_event[key]
			if cycle is Array and cycle.size() == base_event.get(key, []).size() and cycle.all(
					func(t: Variant) -> bool: return t is String and not t.strip_edges().is_empty()):
				merged[key] = cycle.duplicate()
			else:
				merged.erase(key)
		elif str(key) == "choices" and base_event.get("choices", []) is Array and overlay_event.get("choices", []) is Array:
			merged["choices"] = _merge_choice_overlay(base_event.get("choices", []), overlay_event.get("choices", []))
		elif overlay_event[key] is Dictionary and base_event.get(key, {}) is Dictionary:
			var nested: Dictionary = (base_event.get(key, {}) as Dictionary).duplicate(true)
			for nested_key in (overlay_event[key] as Dictionary).keys():
				nested[nested_key] = (overlay_event[key] as Dictionary)[nested_key]
			merged[key] = nested
		else:
			merged[key] = overlay_event[key]
	return merged

func _apply_endings_overlay(lang: String) -> void:
	var path := ENDINGS_EN_PATH if lang == "en" else ENDINGS_LOCALE_PATH % lang
	_apply_endings_overlay_path(path, false)
	var community_path := ModLoader.language_endings_path(lang)
	if not community_path.is_empty():
		_apply_endings_overlay_path(community_path, true)

func _apply_endings_overlay_path(path: String, external: bool) -> void:
	if not FileAccess.file_exists(path):
		return
	for raw_ending in _load_array(path):
		var ev: Dictionary = _sanitize_external_ending_overlay(raw_ending) if external else raw_ending
		var eid: String = str(ev.get("id", ""))
		if eid == "" or not endings_by_id.has(eid):
			continue
		var merged: Dictionary = (endings_by_id[eid] as Dictionary).duplicate(true)
		for key in ev.keys():
			if ev[key] is Dictionary and merged.get(key, {}) is Dictionary:
				var nested: Dictionary = (merged.get(key, {}) as Dictionary).duplicate(true)
				for nested_key in (ev[key] as Dictionary).keys():
					nested[nested_key] = (ev[key] as Dictionary)[nested_key]
				merged[key] = nested
			else:
				merged[key] = ev[key]
		if _contains_hangul(str(merged.get("condition", ""))):
			merged["condition"] = "Discover this ending through play."
		var idx = endings.find(endings_by_id[eid])
		if idx >= 0:
			endings[idx] = merged
		endings_by_id[eid] = merged

func _sanitize_external_event_overlay(raw_event: Variant) -> Dictionary:
	if not raw_event is Dictionary:
		return {}
	var source := raw_event as Dictionary
	var result: Dictionary = {"id": str(source.get("id", ""))}
	var cycle: Variant = source.get("description_cycle")
	if cycle is Array and not cycle.is_empty() and cycle.all(
			func(t: Variant) -> bool: return t is String and not t.strip_edges().is_empty()):
		result["description_cycle"] = cycle.duplicate()
	for key in EXTERNAL_EVENT_TEXT_FIELDS:
		if source.get(key) is String:
			result[key] = str(source[key])
	for key in EXTERNAL_EVENT_DICT_FIELDS:
		var clean: Dictionary = _text_dictionary(source.get(key))
		if not clean.is_empty():
			result[key] = clean
	var raw_choices: Variant = source.get("choices", [])
	if raw_choices is Array:
		var choices: Array = []
		for raw_choice in raw_choices:
			var choice: Dictionary = {}
			if raw_choice is Dictionary:
				for key in EXTERNAL_CHOICE_TEXT_FIELDS:
					if (raw_choice as Dictionary).get(key) is String:
						choice[key] = str((raw_choice as Dictionary)[key])
				for key in EXTERNAL_CHOICE_DICT_FIELDS:
					var clean: Dictionary = _text_dictionary((raw_choice as Dictionary).get(key))
					if not clean.is_empty():
						choice[key] = clean
			choices.append(choice)
		result["choices"] = choices
	return result

func _sanitize_external_ending_overlay(raw_ending: Variant) -> Dictionary:
	if not raw_ending is Dictionary:
		return {}
	var source := raw_ending as Dictionary
	var result: Dictionary = {"id": str(source.get("id", ""))}
	for key in EXTERNAL_ENDING_TEXT_FIELDS:
		if source.get(key) is String:
			result[key] = str(source[key])
	for key in EXTERNAL_ENDING_DICT_FIELDS:
		var clean: Dictionary = _text_dictionary(source.get(key))
		if not clean.is_empty():
			result[key] = clean
	return result

func _text_dictionary(raw_value: Variant) -> Dictionary:
	var result: Dictionary = {}
	if not raw_value is Dictionary:
		return result
	for key in (raw_value as Dictionary).keys():
		var value: Variant = (raw_value as Dictionary)[key]
		if key is String and value is String:
			result[str(key)] = str(value)
	return result

func _load_locale_catalog(lang: String) -> Dictionary:
	if lang in ["ko", "en"]:
		return {}
	var path := CATALOG_LOCALE_PATH % lang
	if not FileAccess.file_exists(path):
		return {}
	return _load_dict(path)

func _apply_catalog_locale_overlay(rows: Array, catalog: Dictionary, section: String) -> void:
	var overlay = catalog.get(section, {})
	if overlay is Dictionary and not overlay.is_empty():
		_apply_catalog_en_overlay(rows, overlay)

func _apply_catalog_en_overlay(rows: Array, overlay: Dictionary) -> void:
	for i in range(rows.size()):
		if not rows[i] is Dictionary:
			continue
		var row: Dictionary = (rows[i] as Dictionary).duplicate(true)
		var row_id := str(row.get("id", ""))
		if not overlay.has(row_id):
			rows[i] = row
			continue
		var data: Dictionary = overlay[row_id]
		for key in data:
			row[key] = data[key]
		rows[i] = row

func _contains_hangul(text: String) -> bool:
	for i in range(text.length()):
		var cp := text.unicode_at(i)
		if (cp >= 0xAC00 and cp <= 0xD7A3) or (cp >= 0x1100 and cp <= 0x11FF) or (cp >= 0x3130 and cp <= 0x318F):
			return true
	return false

func _merge_choice_overlay(base_choices: Array, overlay_choices: Array) -> Array:
	var merged_choices: Array = []
	var max_count := maxi(base_choices.size(), overlay_choices.size())
	for i in range(max_count):
		var base_choice: Dictionary = {}
		if i < base_choices.size() and base_choices[i] is Dictionary:
			base_choice = (base_choices[i] as Dictionary).duplicate(true)
		var overlay_choice: Dictionary = {}
		if i < overlay_choices.size() and overlay_choices[i] is Dictionary:
			overlay_choice = overlay_choices[i] as Dictionary
		for key in overlay_choice.keys():
			base_choice[key] = overlay_choice[key]
		merged_choices.append(base_choice)
	return merged_choices

func get_assets_by_category(category):
	var filtered: Array = []
	for asset in assets:
		if asset.get("category", "") == category:
			filtered.append(asset)
	return filtered

func get_asset(asset_id):
	return assets_by_id.get(asset_id, {})

func get_job(job_id):
	return jobs_by_id.get(job_id, {})

func get_item(item_id):
	return items_by_id.get(item_id, {})

func get_achievement(achievement_id):
	return achievements_by_id.get(achievement_id, {})

func get_ending(ending_id):
	return endings_by_id.get(ending_id, {})

func get_clue(clue_id):
	return clues_by_id.get(clue_id, {})

func get_thought(thought_id):
	return thoughts_by_id.get(thought_id, {})

func _index_by_id(rows):
	var indexed: Dictionary = {}
	for row in rows:
		indexed[row.get("id", "")] = row
	return indexed

func _load_array(path):
	var parsed = _parse_json(path)
	if parsed is Array:
		return parsed
	if parsed is Dictionary and parsed.has("items"):
		return parsed["items"]
	push_warning("Expected JSON array at %s" % path)
	return []

func _load_dict(path):
	var parsed = _parse_json(path)
	if parsed is Dictionary:
		return parsed
	push_warning("Expected JSON object at %s" % path)
	return {}

func _parse_json(path):
	if not FileAccess.file_exists(path):
		push_warning("Missing content file: %s" % path)
		return null
	var text = FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if parsed == null:
		push_warning("Invalid JSON file: %s" % path)
	return parsed

# Exact defaults written into earlier saves. Resolve them by item ID at
# display time only. Never rewrite a stored name, a preset or a custom label.
const LEGACY_INVENTORY_NAMES := {
	"artifact_sangchul_card": ["Lim Sangchul's Business Card", "Im Sangchul的名片", "Im Sangchul 的名片"],
	"artifact_daeun_note": ["Daeun留下的便利贴", "Daeun 留下的便利貼"],
	"artifact_hyunsu_card": ["Hyunsu的名片", "Hyunsu 的名片"],
}

# Capture builtin aliases without presets; a preset/custom saved name is not an alias.
func _capture_inventory_display_snapshot(lang: String) -> void:
	var source_rows: Array = _load_array(ITEMS_PATH)
	_inventory_display_aliases.clear()
	for raw_row in source_rows:
		if not raw_row is Dictionary:
			continue
		var source_id: Variant = (raw_row as Dictionary).get("id")
		if source_id is String and not source_id.is_empty():
			_inventory_display_aliases[source_id] = {}
	for item_id in LEGACY_INVENTORY_NAMES:
		if _inventory_display_aliases.has(item_id):
			for alias in LEGACY_INVENTORY_NAMES[item_id]:
				_inventory_display_aliases[item_id][alias] = true
	for alias_language in ["ko", "en", "ja", "zh-CN", "zh-TW"]:
		var defaults: Array = source_rows.duplicate(true)
		if alias_language != "ko":
			_apply_catalog_en_overlay(defaults, ITEM_TEXT_EN)
			_apply_catalog_locale_overlay(defaults, _load_locale_catalog(alias_language), "items")
		for raw_row in defaults:
			if not raw_row is Dictionary:
				continue
			var row: Dictionary = raw_row
			var row_id: Variant = row.get("id")
			var name_value: Variant = row.get("name")
			if not row_id is String or not _inventory_display_aliases.has(row_id):
				continue
			if name_value is String and not name_value.strip_edges().is_empty():
				_inventory_display_aliases[row_id][name_value] = true
	_inventory_display_loaded_names = _inventory_display_name_snapshot(items)
	_inventory_display_loaded_language = lang
	_inventory_display_pending_language = ""
	_inventory_display_pending_revision = -1
	_inventory_display_pending_names.clear()

func _inventory_display_name_snapshot(rows: Array) -> Dictionary:
	var result: Dictionary = {}
	for raw_row in rows:
		if not raw_row is Dictionary:
			continue
		var row: Dictionary = raw_row
		var row_id: Variant = row.get("id")
		if not row_id is String or row_id.is_empty():
			continue
		# Preserve field presence and raw type, including explicit empty/nonstring names.
		result[row_id] = {"name": row["name"]}.duplicate(true) if row.has("name") else {}
	return result

func get_inventory_display_name(item: Dictionary, legacy_fallback: String) -> String:
	var raw_id: Variant = item.get("id")
	if _inventory_display_loaded_language.is_empty() or not raw_id is String:
		return legacy_fallback
	var item_id: String = raw_id
	if not _inventory_display_aliases.has(item_id):
		return legacy_fallback
	if item.has("name"):
		var stored_name: Variant = item["name"]
		if not stored_name is String or not _inventory_display_aliases[item_id].has(stored_name):
			return legacy_fallback

	var lang: String = LocaleManager.language
	if item_id == "artifact_jaehyuk_photo" and GameState.cast_has_flag("jaehyuk", "first_train"):
		return preload("res://locale/barracks_reunion.json").data.print_title[lang]
	if lang != _inventory_display_loaded_language:
		# set_language emits before reload. Preview that reload, not its old memory
		# overrides; settings-only changes never enter this branch.
		if _inventory_display_pending_language != lang or _inventory_display_pending_revision != content_revision:
			var pending_rows: Array = _load_array(ITEMS_PATH)
			if lang != "ko":
				_apply_catalog_en_overlay(pending_rows, ITEM_TEXT_EN)
				_apply_catalog_locale_overlay(pending_rows, _load_locale_catalog(lang), "items")
			_apply_catalog_presets(pending_rows, "items")
			_inventory_display_pending_names = _inventory_display_name_snapshot(pending_rows)
			_inventory_display_pending_language = lang
			_inventory_display_pending_revision = content_revision
		var pending_name: Dictionary = _inventory_display_pending_names.get(item_id, {})
		return str(pending_name["name"]) if pending_name.has("name") else legacy_fallback

	# Same loaded language: honor live in-memory changes without rereading presets.
	var live_row: Variant = get_item(item_id)
	if not live_row is Dictionary or not live_row.has("name"):
		return legacy_fallback
	var baseline: Dictionary = _inventory_display_loaded_names.get(item_id, {})
	if not baseline.has("name"):
		return str(live_row["name"])
	if typeof(live_row["name"]) != typeof(baseline["name"]) or live_row["name"] != baseline["name"]:
		return str(live_row["name"])
	return str(baseline["name"])
