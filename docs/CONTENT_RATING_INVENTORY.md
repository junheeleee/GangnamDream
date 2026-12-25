# 출시 콘텐츠·심의 사실 인벤토리

> 이 문서는 `content/meta/release_content_inventory.json`, frozen 공개 Git source, 현재 개발 소스에서 자동 생성한다.
> 최종 연령 등급·법률 의견·콘텐츠 삭제 결정이 아니며 수동 편집하지 않는다.

갱신 기준: 2026-12-02

## 가장 중요한 범위 판정

`export_presets.cfg`의 10개 retail/legacy preset은 모두 `all_resources`다. 따라서 legacy V2의 공식 24주 경로가
열지 않는 5년 사건·카지노·경마·홀덤·단타도 패키지에는 포함되며, 사건 130파일은
DataRegistry가 부팅 때 등록하고 도박·위험거래 노드 10개(직접 미니게임 9개 + 허브 1개)는 MainGame 진입 때 생성한다.
`패키지 포함`, `런타임 로드`, `공식 fresh-start 도달`을 같은 값으로 읽지 않는다.

공개 출시 데모는 checked-in profile 행이 아니다. clean source를 외부 staging한 뒤
기존 macOS preset을 파생하지만 `all_resources` 필터는 그대로인 다음 별도 제품이다.
M01~M06은 공개 월 범위이고 24주는 한 달 네 주를 센 내부 계측이다.

| 공개 프로필 | 빌드 | 공개 범위 | 내부 계측 | 파생 preset / 필터 |
|---|---|---:|---:|---|
| `story_demo_rc` | `tools/build_story_demo_macos.sh` | M01–M06 | W1–W24 · 정산 6회 | `Story Demo macOS` / `all_resources` |

따라서 M01~M06에서 실행되지 않는 5년 사건·도박 미니게임·후반 연애/엔딩
리소스도 공개 데모 PCK에 포함된다. 런타임 도달 범위로 심의·업로드
콘텐츠를 줄여 답하지 않으며, exact package hash와 전용 package audit를 함께 쓴다.

범위와 StoryMode 구조는 사용자 GO다. 일본어·간체·번체의 원어민 출시 claim은
각각 OPEN이며 자동 검사나 다른 언어의 판정으로 닫지 않는다.

## 공개 `story_demo_rc` exact 패키지 원장

- exact package source: `362578d8f4c0781fe35f643a74cc3037e7a80b21` / tree `e7f50b065b3369afa1894df8292756a95f94fd11`
- KO/EN 사건: 각각 127파일 · 1806건, ID와 원문 바이트 대조
- 실제 진입 사건: 1696건 · author-only 보관 원고: 110건
- KO/EN 엔딩: 각각 35건 · raster 298장 · 오디오 139개
- exact app PCK: 1481 entries · raw JSON 309개 · raster/audio import 1:1 연결 437개 · `0e6066434bd6679292ae5f41ae506da90bf06d1bef3af05acf419f7bea8f4c89`
- exact app ZIP: 실행 앱 7파일 · AppleDouble provenance 11파일 · 413881598 bytes · `956ac93524df6030ef984521550cec7dddafea381387a3df52194e43f5e61289`

위 수치는 현재 개발 HEAD에서 역산하지 않는다. exact Git source와 manifest에 묶인
PCK의 디렉터리·전 payload MD5·JSON·raster/audio import target과 ZIP의 실행 앱 roster를 직접 대조한다. 패키지의 전체
리소스 포함과 M01~M06 공개 플레이 도달은 서로 다른 사실이다.

| 공개 후보 축 | 후보 사건/파일 | ID SHA-256 | KO/EN 본문 SHA-256 |
|---|---:|---|---|
| 사행성·도박 | 137 / 43 | `e324a22a603bda179d3be12bee23fb8e8af3134e9cab56e953416e42d02bba7b` | `c6742aed2d813855eff4369aecc1a66f7c101ba214bff6fa90553bfe718200a9` |
| 선정성·성적 내용 | 123 / 25 | `f89bbbc2fe99a3b4f4ba265406dbb62623c251cdbcf3addc7c525c5764469e72` | `f198a07d3a814101aecf1710a5d9f405fa85cad6ba4ecdb115b283f31393a6bf` |
| 폭력성 | 18 / 15 | `1d403db1107800e1e7c4a8d9d78c08361a840c6901fd8e93de83e609bf585a70` | `ca092987894afe0f87d3cd9d17234c77a666f56c6d7bdb631f3d6b3ba3bb2be8` |
| 공포 | 146 / 51 | `2c0b31f28649c41920b109674331366623b3600076d16a694a647fae6f26a5cb` | `261c9def4d217e4a82aaaa8f1900c456c94d7859232ac9dcaee66a1e36b982c5` |
| 언어 | 2 / 2 | `09cf036c8dac9dcefd776b9cf27b96efa7ed0ee396e74264bea545b480c8eca1` | `fc1a0465f31a6a2df2deb4559825e67c7f762fa2ebfdbaa45ae63e2fb75131c3` |
| 범죄 | 73 / 40 | `4e0463a4d699a58c1c3fc7fa856c80b4218417badce2d62ec0403d389294c0dd` | `91b70d2bd432c47784ab9e442e8d5e7cd8710794da4a59a2c55f767ea8f17e70` |
| 음주·흡연·약물 | 81 / 38 | `3f79054d4c6640978ba106481fcd40aa5135292050de407217908e04f9a72dcc` | `8e82587453c1d090c036bbb328a91bb5dc920199e3aa2c730c5d3a5d2351e467` |

### 공개 후보의 정성 사실 20개

아래 소유 경로는 exact Git source에서 근거·사건을 대조하는 위치다. `docs/*`·
`tools/*`·`build/*` 자체는 preset exclude이며, 해당 출처·공시 사실이 게임에
실린 표현과 리소스에 적용된다는 뜻이지 문서 파일이 PCK에 들어간다는 뜻은 아니다.

- **사행성·도박**
  - `simulated_wagering` · strong — 게임 내 원화로 경마·홀덤과 정선 카지노 6종에 반복 베팅해 승패·손익을 정산한다. 실제 현금 결제·환전·양도는 없다.
    - exact 근거: `scenes/MainGame.gd`, `scenes/JeongseonCasino.gd`, `scenes/RaceTrack.gd`, `scenes/HoldemClub.gd`, `systems/Baccarat.gd`, `systems/Blackjack.gd`, `systems/SlotMachine.gd`, `systems/Roulette.gd`, `systems/BigWheel.gd`, `systems/DaiSai.gd`, `content/events/racetrack_events.json`
  - `lottery_purchase_and_fixed_win` · moderate — 플레이어가 게임 내 원화로 로또 또는 긁는 복권을 직접 살 수 있고, 작성된 후속에서 5천원 또는 5만원 당첨금을 받는다. 실제 현금 결제·환전은 없다.
    - exact 근거: `content/events/life_events.json`, `content/events/rare_encounter_events.json`, `content/meta/event_director.json`, `autoloads/DataRegistry.gd`
  - `addiction_debt_recovery` · moderate — 도박 손실 추격, 중독·금단, 빚과 회복을 반복 사건과 엔딩에서 다룬다.
    - exact 근거: `content/events/gambling_narrative.json`, `content/events/arc_addiction_recovery.json`, `content/endings.json`
  - `simulated_scalping` · moderate — 60초 캔들 차트에서 게임 내 원화 10만·50만·100만·300만원을 걸고 반복 매수·매도해 손익을 정산한다. 주식 단타를 모사하지만 게임 내부에서는 ‘도박장’ 메뉴와 회복 잠금 아래 두고, 수익 시 도박 성향·5회 이상 거래 시 중독 성향을 올린다. 실제 금융거래·현금 결제·환전은 없다.
    - exact 근거: `scenes/MainGame.gd`, `scenes/ScalpingGame.gd`, `content/events/arc_events.json`
- **선정성·성적 내용**
  - `implied_consensual_intimacy` · moderate — 본편 연애에서 키스와 상호 동의 분위기의 첫밤·결혼 첫날밤을 암시하지만 해부학적 묘사·나체·명시적 성행위는 없다.
    - exact 근거: `content/events/arc_daeun_romance.json`, `content/events/arc_date_milestones.json`, `content/events/arc_romance_specials.json`, `assets/cg`
  - `adult_swimwear_beach_dates` · mild — 본편의 성인 연애 해변 장면에서 다은과 지연이 원피스형 수영복과 커버업을 입은 초상·CG가 나온다. 지연 CG는 파라솔 아래 앉은 글래머 촬영 구도지만 나체·성행위·성적 신체 클로즈업은 없다.
    - exact 근거: `content/events/arc_season_dates.json`, `assets/characters/npc_daeun_sea_v2.png`, `assets/characters/npc_jiyeon_sea_v2.png`, `assets/cg/romance/sea_daeun_v3.png`, `assets/cg/romance/sea_jiyeon_v2.png`, `autoloads/ImageRegistry.gd`, `assets/ASSET_INDEX.md`
  - `inactive_legacy_swimwear_assets` · mild — 현재 ImageRegistry가 쓰지 않는 이전 해변 초상·CG 4장도 all_resources 패키지에는 남아 있다. 모두 성인 캐릭터의 원피스형 수영복·커버업 장면이며 활성본보다 강한 노출은 없지만, 현재 fresh-start 경로에서는 로드되지 않는다.
    - exact 근거: `assets/characters/npc_daeun_sea.png`, `assets/characters/npc_jiyeon_sea.png`, `assets/cg/romance/sea_daeun.png`, `assets/cg/romance/sea_jiyeon.png`, `autoloads/ImageRegistry.gd`
- **폭력성**
  - `bicycle_collision_minor_blood` · mild — 24주 선택 장면에서 세단이 자전거 앞바퀴를 쳐 민준이 넘어지고 충돌음이 재생되며 무릎에 피가 조금 난다. CG에는 충돌·혈흔·상처가 보이지 않는다.
    - exact 근거: `content/events/arc_events.json`, `assets/cg/jiyeon_crash_day_v3.png`, `autoloads/ImageRegistry.gd`, `assets/scene_audio_manifest.json`, `assets/audio/AUDIO_SOURCE_MANIFEST.json`
- **공포**
  - `financial_health_and_police_distress` · moderate — 사기 피해·경찰 연락, 가족 건강, 경제 불안과 협박을 현실적 비그래픽 문장으로 다루며 공포 연출·괴물·점프스케어는 없다.
    - exact 근거: `content/events/arc_events.json`, `content/events/core_loop_v2_events.json`, `assets/scene_audio_manifest.json`
  - `parental_illness_death_and_grief` · moderate — 본편 후반에는 아버지의 급성 악화 뒤 병동 방문·통화·연락 미룸을 직접 고르되 그 연락 방식이 생사를 결정하지 않는다. 앞선 의료 조정 기록에 따라 입원 지속·사망·확인 불가 경과가 갈리고, 사망 경로는 빈 병실의 애도 또는 사망 시각에 번 500만원을 확인하는 선택으로 이어진다. 시신·상처·자해 묘사는 없다.
    - exact 근거: `content/events/arc_drama.json`, `content/events_en/arc_drama.json`, `scenes/MainGame.gd`, `assets/scene_audio_manifest.json`
- **언어**
  - `limited_strong_language` · mild — 한영 사건에 제한적인 욕설 후보가 있으나 지속적·반복적인 강한 욕설 중심 작품은 아니다.
    - exact 근거: `content/events`, `content/events_en`
- **범죄**
  - `family_property_fraud_backstory` · moderate — 필수 프롤로그에서 아버지가 평생 모은 돈으로 사려던 강남 아파트가 사기로 날아갔고, 민준이 5년 안에 다시 집을 마련하겠다는 목표를 적는다. 플레이어는 이 사기의 가해자가 아니라 가족 피해를 출발점으로 삼는다.
    - exact 근거: `content/events/story_events.json`, `content/meta/narrative_spine.json`, `scenes/MainGame.gd`
  - `demo_money_mule_choice` · strong — 4주에 플레이어가 대포통장을 거절하거나 통장·카드·비밀번호를 넘겨 200만원을 받는다. 8주에는 모집책 검거 뉴스 또는 피해금 3천만원 반환 요청·경찰 연락 가능성과 추가 가담 선택이 오고, 수락 경로는 24주에 경찰의 초기 확인 전화나 모집책의 재접촉을 받는다. 혐의·처분이 확정됐다고 말하지 않는다.
    - exact 근거: `content/events/arc_events.json`, `content/events_en/arc_events.json`, `content/events/core_loop_v2_events.json`, `content/meta/narrative_spine.json`
  - `later_financial_and_property_crime` · strong — 본편에는 폰지·투자 사기, 내부자 거래, 지갑 현금 절취와 주거 사기 선택·결과가 비그래픽 텍스트로 더 등장한다. 재혁의 폰지 증거를 이용해 돈을 갈취하거나 사기를 함께 계속하는 선택도 플레이어가 직접 할 수 있다.
    - exact 근거: `content/events/arc_events.json`, `content/events/investment_events.json`, `content/events/amb_scenarios4.json`, `content/events/shadow_events.json`
- **음주·흡연·약물**
  - `adult_social_drinking` · moderate — 본편에서 소주·맥주·와인과 회식·데이트 음주가 반복되며 강권·숙취 결과도 있다. 음주 미니게임이나 유료 보상은 없다.
    - exact 근거: `content/events/amb_scenarios.json`, `content/events/arc_daeun.json`, `content/events/arc_daeun_romance.json`, `content/events/arc_romance_specials.json`, `content/events/korea_experience.json`, `autoloads/ImageRegistry.gd`, `assets/backgrounds/company_dinner_restaurant.png`
  - `tobacco_and_medicine_references` · mild — 담배는 경마장 냄새·편의점 진열 같은 배경 언급이며 흡연 행동은 확인되지 않았다. 처방약·복용은 건강 서사로 나오고 불법 약물 플레이는 확인되지 않았다.
    - exact 근거: `content/events/racetrack_events.json`, `content/events/core_loop_v2_events.json`, `content/events/life_events.json`, `content/events/arc_chapter_themes.json`
- **생성형 AI**
  - `pre_generated_assistance` · disclosure_required — 일부 2D 아트·서사·영문 현지화·프로그래밍/코드와 오디오 소스 선별·편집·배열·믹싱에 사전 생성 AI 보조를 사용했고 개발자가 선별·수정·검수했다. 오디오 원음은 텍스트-투-오디오나 코드 합성 파형이 아니라 현장·사물 녹음 또는 녹음된 실악기 샘플이다.
    - exact 근거: `docs/STEAM_PAGE.md`, `docs/ART_AI_AUDIT.md`, `assets/IMAGE_PROMPTS.md`, `assets/audio/AUDIO_SOURCE_MANIFEST.json`, `assets/audio/AUDIO_SOURCE_LEDGER.md`, `tools/build_sample_audio_assets.py`
  - `no_live_generation` · none — 플레이 중 모델 추론·외부 AI 엔드포인트·실시간 생성은 없다.
    - exact 근거: `autoloads`, `scenes`, `systems`, `ui_components`, `docs/STEAM_PAGE.md`
- **온라인 기능**
  - `offline_single_player` · none — 계정·서버·멀티플레이·채팅·원격 UGC·리더보드·텔레메트리·실결제 없는 오프라인 싱글플레이이며 모드는 로컬 데이터 파일만 읽는다.
    - exact 근거: `autoloads/ModLoader.gd`, `autoloads`, `scenes`, `systems`, `ui_components`
  - `steam_external_link` · external_link_only — 데모 종료 CTA의 한 동작만 OS 기본 브라우저로 Steam 위시리스트/스토어 URL을 연다.
    - exact 근거: `scenes/MainGame.gd`

아래 표는 별도 공개 데모가 아니라 기존 export preset 세 범위다.

| export preset 프로필 | feature | 공식 범위 | 콘텐츠 필터 |
|---|---|---:|---|
| `retail_full` | 없음 | 1–240주 | `all_resources` |
| `legacy_demo` | gangnam_demo | 1–24주 | `all_resources` |
| `v2_playtest` | gangnam_demo, core_loop_v2_playtest | 1–24주 | `all_resources` |

## 현재 개발 소스 코퍼스 (공개 후보 아님)

- KO/EN 사건: 각각 130파일 · 1882건, ID 일치
- 패키지 사건: 1882건 · 현재 shipping 사건: 1817건 · author-only reference 원고: 65건
- KO/EN 엔딩: 각각 35건
- 활성 스토리 이미지: 477장 · source raster: 606장
- 게임 pack 대상 raster: 598장 · ImageRegistry 외부 pack 대상: 121장
- `.gdignore` source-only 상점 스크린샷: 8장 · 출처 원장 오디오: 169개
- 사건 ID SHA-256: `ac3efb7d353f0c2c1f9a62b54c5f61745f19b02f91707b0fefe95892b5cb8a35`
- KO/EN 엔딩 본문 SHA-256: `e791d452b04a2a76e9f1fdc987624f55f5b0db8025a5ddf660d777c399a00fa8`

아래 current-source fingerprint는 표현의 최종 등급이 아니라 개발 코퍼스가 조용히 바뀌는 것을
막는 자동검색 래칫이다. fact의 사건 ID는 결정적 증거 앵커이지 후보 전부의 1:1
처분표가 아니다. 후보가 바뀌면 사람이 원문·이미지·음향·플레이를 다시 확인한다.

| 축 | 후보 사건/파일 | ID SHA-256 | KO/EN 본문 SHA-256 | 최고 사실 강도 |
|---|---:|---|---|---|
| 사행성·도박 | 137 / 37 | `f2d7c1ec7f6fe201bff1cdb4bf89b2630ef522b58e8c03bd44a62ea7b488314e` | `053728a9f50f6ebf844819d54cd127f9967f8b92c46c180c1b43daeaab3103c7` | strong, moderate |
| 선정성·성적 내용 | 132 / 29 | `81b1b3a8840d0819046d0e12a03f3c18cb5ed4d13fab902b744c7cbe167f861a` | `1aa859c2c024465a3973c5d21d7b09ac0493b980f011333945a3a277f56776e3` | moderate, mild |
| 폭력성 | 14 / 12 | `684ac39d646c69b6d6d0f0bad7405819a45340999ca68a0007e906258c68939c` | `e473e7947e406c75bc971c9fcf1d91a74698ea7e50ee9109bcde350498eeac89` | mild |
| 공포 | 128 / 47 | `66b07ac25d9b0869529a2784ff655eb616dfede022a90bedee96e2fa83143e1e` | `22c6d7571f6d2eb14b52741aae4778b95547d92b27c4bd6c48902d77f2bb0eb3` | moderate |
| 언어 | 2 / 2 | `09cf036c8dac9dcefd776b9cf27b96efa7ed0ee396e74264bea545b480c8eca1` | `a261d048ec4c052bf5d4511199f194698b709604961ba56b72aef444c5b73efe` | mild, moderate |
| 범죄 | 73 / 44 | `0a07dff13cec17d050076025b629cb172be0cc0bf0a1b1a4350cdd88e7d65e97` | `cb5b3cd6abc4241f1670f243a84f051954bbc9a2373e85203396c519d7a4f525` | moderate, strong |
| 음주·흡연·약물 | 75 / 38 | `ea2d928519935c0b372688ed9e71d102da7d5d559b6370f5301640fbda5934f6` | `c5060bf98508e7dad39819e07ba25a2a4a71b1389fa650b1e88c831d6bf7800e` | moderate, mild |
| 생성형 AI | 기술 축 | — | — | disclosure_required, none |
| 온라인 기능 | 기술 축 | — | — | none, external_link_only |

명시 검토한 검색 오탐(후보 해시에는 남겨 검색 규칙 변화도 드러낸다):
- 선정성·성적 내용: `callback_cut_sns_echo`, `arc_final_week`, `arc_35_path_cost`, `arc_year1_close_father_passed`, `callback_grind_mentality_echo`, `callback_slept_early_echo`, `callback_stayed_up_studying_echo`, `habit_portfolio_check`
- 폭력성: `arc_daeun_hometown_2`, `arc_daeun_hometown_2_father_passed`, `callback_ignored_hyunsu_warning_echo`, `callback_recommitted_to_job_echo`, `inv_portfolio_review`, `job_colleague_conflict`, `kx_coin_noraebang`, `startup_team_conflict`, `story_knee_choice`, `callback_jaehyuk_felt_kindness_echo`
- 범죄: `callback_tried_to_go_father_echo`, `arc_daeun_04b_future`, `arc_y2_fee_invoice`, `callback_midpoint_bet_echo`

## ImageRegistry 외부 source raster 129장

`all_resources`라 ImageRegistry 외부 구버전·마케팅·UI raster 중
121장도 게임 pack 대상이다. 나머지 8장 상점 스크린샷은 `.gdignore` 아래 source-only라 게임 pack에는 없다.
전체 129장은 원본·접촉표로 에이전트 시각 검토했지만 최종 사람 판정은
여전히 `user_required`다. 실제 pack 검사는 대상 raster의 각 `.import`가 가리키는 `.ctex`까지 확인한다.

- 경로 SHA-256: `b25821c29d1d6f3ecb81a931a3db976f1a43ed7956af167002258620f9b5d7c9`
- 경로+파일 SHA-256: `244430a1e8eb907c0932883ca21b21eb3cecc9588ec64e1d2ea80cc129addb72`
- 실제 pack 대상 외부 raster 경로 SHA-256: `f732beab753fffc34c230752d6371efc691eff1a9dd4b8e0abd943b1889aedad`
- 실제 pack 대상 외부 raster 경로+파일 SHA-256: `fc4f9634fb81ce6126dda2fd6be9438d0ca5d163d689a1649c22e8c85a799e91`
- `.gdignore` source-only 경로 SHA-256: `f53a4433d398f59a1f71b77af81a840587083f9eca7a7d89ba4d6b1e46dfb2a4`
- `story_and_legacy` 15장 · 게임 pack 포함 — 원본 해상도와 접촉표에서 나체·성행위·가시적 혈흔/고어·자해·흡연·불법 약물 묘사는 확인되지 않았다. 이전 수영복, 경제적 절망/도박 회복, 상처가 보이지 않는 충돌 구도는 축별 사실에 따로 기록했으며 최종 사용자 검토가 남는다.
- `retained_wedding_daeun_small_v1` 1장 · 게임 pack 포함 — 2026-11-14 원본 확인. wedding_daeun_small_v1은 다은 소형 결혼식 입장 와이드의 이전 원화다. 현행 ImageRegistry는 같은 ID의 v2를 가리키지만 v1도 all_resources 패키지 대상이다. 예복·부케·하객 실루엣·빈 좌석이 보이며 나체·성행위·가시적 혈흔/고어·자해·흡연·불법 약물 묘사는 확인되지 않았다. 최종 사람 검토는 별도다.
- `retained_daeun_regular_night_wait_v1` 1장 · 게임 pack 포함 — 2026-11-14 원본 확인. 이전 편의점 외부 밤 대기 컷은 현행 등록에서 제외했으나 all_resources 패키지에는 보존된다. 평상복 민준과 빈 편의점 계산대가 보이며 나체·성행위·혈흔·자해·약물 묘사는 확인되지 않았다. 최종 사람 검토는 별도다.
- `retained_hyunsu_exam_room_v1` 1장 · 게임 pack 포함 — 2026-11-14 원본 확인. 방 바닥의 큰 문제집과 침대가 보이는 이전 M07 원화다. 현행 ID는 v2를 가리키며 원본은 all_resources pack에 보존된다. 인물·가시적 폭력·성적 표현·약물 묘사 없음. 최종 사람 검토는 별도다.
- `retained_sangchul_cafe_stairs_v1` 1장 · 게임 pack 포함 — 2026-11-15 원본 확인. 동일 카페의 무인 하강 계단이며 오른쪽 통로를 넓혀 읽히게 한 현행 v2에 대체됐다. v1은 all_resources pack에 남는다. 인물·성적 표현·가시적 폭력·약물 묘사 없음. 최종 사람 검토는 별도다.
- `packaged_marketing` 10장 · 게임 pack 포함 — 패키지에 들어가는 키아트·캡슐·로고에는 별도로 누락된 더 강한 시각 표현이 확인되지 않았으며 최종 사용자 검토가 남는다.
- `source_only_store_screenshots` 8장 · source-only / 게임 pack 제외 — Steam 마케팅 스크린샷 8장은 assets/store/screenshots/.gdignore 아래라 게임 pack에는 없다. 이미 기록한 대포통장 선택, Moral dark 분위기, 해변 데이트, 엔딩 요약을 되풀이하며 더 강한 누락 표현은 확인되지 않았다. 상점 사용과 최종 사용자 검토는 별도 게이트다.
- `ui` 13장 · 게임 pack 포함 — UI에는 카드·칩·말 실루엣·시장 캔들·도박 행동 atlas가 있다. 폰 기종 구매는 종료됐고 flagship 셸만 세로 연락폰에 사용하며 starter/refurbished 셸은 all_resources pack의 출처 보존용 미사용 자산이다. 실제 현금 구매/환전이나 성적·약물·폭력 묘사는 확인되지 않았으며 최종 사용자 검토가 남는다.
- `m1m6_promise_cards` 9장 · 게임 pack 포함 — M01~M06 약속 선택판의 9개 장면 카드는 인물·브랜드·읽을 수 있는 문구·선택 결과를 선취하지 않는 무인 물성 장면이다. 생성 원본·해상도·해시는 ART_AI_AUDIT에서 확인했으며 최종 사용자 표면 판정은 별도 게이트다.
- `demo_hands_on_objects` 51장 · 게임 pack 포함 — 프로젝트의 실제 장소 원화를 바탕으로 사전 제작한 손조작 삽화 33장과 수첩 모서리 연차 원화 16장, 원룸 책상 배경 한 장, 기존 삼각김밥 소품. 호텔 창가 이체 탁자, 상환·은행·중개사무소 창구와 현재 주거 6종 등의 종이·유리·탁자, 골목 명세표·한강 휴대폰·편의점 출력물·옥상 수첩을 대조한다. 별도 스톡 사진은 사용하지 않았다.
- `demo_hands_on_feed` 6장 · 게임 pack 포함 — 주거 공간·여행지 해변·차 열쇠와 재혁이 찬 시계는 5db24482·2ccac804의 ImageGen 원화다. 12월 24일 재혁의 새 재회 초상과 역 앞 사진으로 군복 사진과 차량 옆 프로필을 ImageGen에서 다시 그렸다. 첫 통화는 군복 사진과 프로필, 이전 만남과 송금 뒤에는 프로필과 손목시계를 보여 준다.
- `year_one_object_inserts` 4장 · 게임 pack 포함 — 같은 장소의 게임 원화에서 생성한 상철의 손과 종이컵, 다은의 손짓과 계산대, 고시원의 월세 메모와 휴대폰. 실제 문단에서 구도와 소품을 대조했다.
- `jiyeon_message_attachment` 2장 · 게임 pack 포함 — 지연이 39주에 보낸 빈 카페 의자 사진. 게임용으로 생성한 원화를 답장 화면에서 확인했다.
- `demo_presence_windows` 3장 · 게임 pack 포함 — dd501564에서 프로젝트 배경의 창 유리를 따라 직접 그린 흑백 마스크. 카페·편의점·부동산 원화와 대조했다. 생성 그림이나 외부 사진을 사용하지 않았다.
- `retained_pre_844_backgrounds` 4장 · 게임 pack 포함 — 승인된 주민센터·아버지 집·빗속 정류장·마른 강남 밤거리로 등록부를 교체했다. 패키지에 포함되는 이전 배경 네 장을 함께 검수한다.

## 축별 실제 표현과 세 export-preset 범위

아래 fresh-start 판정은 `retail_full`·legacy `demo_rc`·내부 V2용이다.
`story_demo_rc`는 위의 frozen 정성 사실을 exact Git source에서 검증하고, PCK에서는
raw JSON과 raster/audio import roster를 대조했다. provenance용 docs/tools/build는
preset exclude다. 실제
M01~M06 fresh-start 도달은 아래 세 프로필의 도달 판정으로 대신하지 않는다.

### 사행성·도박

- **simulated_wagering · strong** — 게임 내 원화로 경마·홀덤과 정선 카지노 6종에 반복 베팅해 승패·손익을 정산한다. 실제 현금 결제·환전·양도는 없다.
  - 소유: `scenes/MainGame.gd`, `scenes/JeongseonCasino.gd`, `scenes/RaceTrack.gd`, `scenes/HoldemClub.gd`, `systems/Baccarat.gd`, `systems/Blackjack.gd`, `systems/SlotMachine.gd`, `systems/Roulette.gd`, `systems/BigWheel.gd`, `systems/DaiSai.gd`, `content/events/racetrack_events.json`
  - 사건: `racetrack_mentor_meet`, `race_first_visit`, `arc_sangchul_casino_invite`
  - `retail_full`: 패키지 포함 / 메인 진입 생성 / fresh-start 정적 가능 — Full scheduler and story flags open the interactive venues.
  - `legacy_demo`: 패키지 포함 / 메인 진입 생성 / fresh-start 정적 가능 — The week-4 money-mule choice can set gambling_tempted and leave at least KRW 1M; MainGame then guarantees racetrack_mentor_meet from week 12, whose authored follow-up can open the betting UI before week 24.
  - `v2_playtest`: 패키지 포함 / 메인 진입 생성 / fresh-start 차단 — No V2 1-24 bundle enters a wagering venue; full resources and nodes still load.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **lottery_purchase_and_fixed_win · moderate** — 플레이어가 게임 내 원화로 로또 또는 긁는 복권을 직접 살 수 있고, 작성된 후속에서 5천원 또는 5만원 당첨금을 받는다. 실제 현금 결제·환전은 없다.
  - 소유: `content/events/life_events.json`, `content/events/rare_encounter_events.json`, `content/meta/event_director.json`, `autoloads/DataRegistry.gd`
  - 사건: `lottery_last_change`, `lottery_result`, `rare_convenience_lottery`, `rare_lottery_result`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — The foreground-allowlisted rare_convenience_lottery can offer a ticket and rare_lottery_result prize. lottery_last_change and lottery_result are packaged and boot-registered but currently lack a normal foreground route.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — rare_convenience_lottery is in the legacy foreground allowlist and can offer its ticket before week 24 when its conditions win the draw. lottery_last_change is packaged and registered but is not a normal legacy foreground route.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — The official V2 weeks 1-24 use the contracted authored spine and do not draw these lottery events.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **addiction_debt_recovery · moderate** — 도박 손실 추격, 중독·금단, 빚과 회복을 반복 사건과 엔딩에서 다룬다.
  - 소유: `content/events/gambling_narrative.json`, `content/events/arc_addiction_recovery.json`, `content/endings.json`
  - 사건: `gambling_rock_bottom`, `recovery_first_week`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Registered full-game events follow gambling state and recovery flags.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — A valid dirty-money/no-job route can open the racetrack at week 13, raise addiction to 80, keep cash below the savings milestone, and leave week 23 for a weighted gambling_rock_bottom draw; choosing help defers recovery_first_week to week 24. Relapse and completion stay beyond the cutoff.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — The chain is registered but has no official V2 entry before week 24.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.
- **simulated_scalping · moderate** — 60초 캔들 차트에서 게임 내 원화 10만·50만·100만·300만원을 걸고 반복 매수·매도해 손익을 정산한다. 주식 단타를 모사하지만 게임 내부에서는 ‘도박장’ 메뉴와 회복 잠금 아래 두고, 수익 시 도박 성향·5회 이상 거래 시 중독 성향을 올린다. 실제 금융거래·현금 결제·환전은 없다.
  - 소유: `scenes/MainGame.gd`, `scenes/ScalpingGame.gd`, `content/events/arc_events.json`
  - 사건: `arc_jiyeon_03b_lunch`
  - `retail_full`: 패키지 포함 / 메인 진입 생성 / fresh-start 정적 가능 — Jiyeon's later lunch route can set scalping_introduced; sufficient investment skill then opens the eagerly created 60-second trading minigame.
  - `legacy_demo`: 패키지 포함 / 메인 진입 생성 / fresh-start 차단 — The node is created on MainGame entry, but a fresh 24-week legacy route cannot reach Jiyeon's later lunch introduction and skill gate.
  - `v2_playtest`: 패키지 포함 / 메인 진입 생성 / fresh-start 차단 — No V2 weeks 1-24 bundle sets scalping_introduced or opens this minigame; the node still loads and all resources remain packaged.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.

### 선정성·성적 내용

- **implied_consensual_intimacy · moderate** — 본편 연애에서 키스와 상호 동의 분위기의 첫밤·결혼 첫날밤을 암시하지만 해부학적 묘사·나체·명시적 성행위는 없다.
  - 소유: `content/events/arc_daeun_romance.json`, `content/events/arc_date_milestones.json`, `content/events/arc_romance_specials.json`, `assets/cg`
  - 사건: `arc_daeun_first_night_decision`, `arc_daeun_first_kiss_choice`, `arc_jiyeon_first_kiss_choice`, `arc_daeun_wedding_night_choice`, `arc_jiyeon_wedding_night_choice`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Later relationship routes can enter these registered chains.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — The 24-week demo contains introductions, not kissing/intimacy milestones.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — V2 weeks 1-24 stop before romantic intimacy; text and CG resources remain packaged.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.
- **adult_swimwear_beach_dates · mild** — 본편의 성인 연애 해변 장면에서 다은과 지연이 원피스형 수영복과 커버업을 입은 초상·CG가 나온다. 지연 CG는 파라솔 아래 앉은 글래머 촬영 구도지만 나체·성행위·성적 신체 클로즈업은 없다.
  - 소유: `content/events/arc_season_dates.json`, `assets/characters/npc_daeun_sea_v2.png`, `assets/characters/npc_jiyeon_sea_v2.png`, `assets/cg/romance/sea_daeun_v3.png`, `assets/cg/romance/sea_jiyeon_v2.png`, `autoloads/ImageRegistry.gd`, `assets/ASSET_INDEX.md`
  - 사건: `arc_season_sea_daeun_decision`, `arc_season_sea_jiyeon_decision`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Later Daeun/Jiyeon relationship and seasonal routes can reach the beach decisions and paired art.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — The official 24-week legacy route cannot establish the later relationship/season prerequisites.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — No V2 1-24 bundle reaches the later relationship beach routes; the art remains packaged.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **inactive_legacy_swimwear_assets · mild** — 현재 ImageRegistry가 쓰지 않는 이전 해변 초상·CG 4장도 all_resources 패키지에는 남아 있다. 모두 성인 캐릭터의 원피스형 수영복·커버업 장면이며 활성본보다 강한 노출은 없지만, 현재 fresh-start 경로에서는 로드되지 않는다.
  - 소유: `assets/characters/npc_daeun_sea.png`, `assets/characters/npc_jiyeon_sea.png`, `assets/cg/romance/sea_daeun.png`, `assets/cg/romance/sea_jiyeon.png`, `autoloads/ImageRegistry.gd`
  - `retail_full`: 패키지 포함 / 로드 없음 / fresh-start 차단 — all_resources includes the legacy PNGs, but no current runtime source or ImageRegistry mapping references them.
  - `legacy_demo`: 패키지 포함 / 로드 없음 / fresh-start 차단 — The same inactive legacy PNGs are packaged but unreferenced by the current runtime.
  - `v2_playtest`: 패키지 포함 / 로드 없음 / fresh-start 차단 — The same inactive legacy PNGs are packaged but unreferenced by the current runtime.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.

### 폭력성

- **bicycle_collision_minor_blood · mild** — 지연의 첫 만남에서 세단이 자전거 앞바퀴를 쳐 민준이 넘어지고 충돌음이 재생되며 무릎에 피가 조금 난다. CG에는 충돌·혈흔·상처가 보이지 않는다.
  - 소유: `content/events/arc_events.json`, `assets/cg/jiyeon_crash_day_v3.png`, `autoloads/ImageRegistry.gd`, `assets/scene_audio_manifest.json`, `assets/audio/AUDIO_SOURCE_MANIFEST.json`
  - 사건: `arc_jiyeon_01_crash`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — The full story can enter Jiyeon's first-meeting route.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Legacy route data can schedule the scene within its early arc.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — The V2 narrative spine explicitly owns arc_jiyeon_01_crash in weeks 9-12.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.

### 공포

- **financial_health_and_police_distress · moderate** — 사기 피해·경찰 연락, 가족 건강, 경제 불안과 협박을 현실적 비그래픽 문장으로 다루며 공포 연출·괴물·점프스케어는 없다.
  - 소유: `content/events/arc_events.json`, `content/events/core_loop_v2_events.json`, `assets/scene_audio_manifest.json`
  - 사건: `arc_temptation_fallout`, `v2_father_health_signal`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Full routes include financial, family-health, and intimidation consequences.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Early fraud consequences and pressure events are in the registered corpus.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — Weeks 8 and 21 explicitly own fraud/family-health distress roots.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **parental_illness_death_and_grief · moderate** — 본편 후반에는 아버지의 급성 악화 뒤 병동 방문·통화·연락 미룸을 직접 고르되 그 연락 방식이 생사를 결정하지 않는다. 앞선 의료 조정 기록에 따라 입원 지속·사망·확인 불가 경과가 갈리고, 사망 경로는 빈 병실의 애도 또는 사망 시각에 번 500만원을 확인하는 선택으로 이어진다. 시신·상처·자해 묘사는 없다.
  - 소유: `content/events/arc_drama.json`, `content/events_en/arc_drama.json`, `scenes/MainGame.gd`, `assets/scene_audio_manifest.json`
  - 사건: `arc_y4_father_crisis_contact`, `arc_y4_father_final_contact_present`, `arc_y4_father_final_contact_called`, `arc_y4_father_final_contact_missed`, `arc_y4_father_crisis_stabilized`, `arc_y4_father_outcome_unknown`, `arc_father_passing`, `arc_father_passing_platform`, `arc_father_passing_deal_room`, `arc_father_passing_hospital_room`, `arc_father_passing_deal_morning`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — The late full-game father-health chain separates crisis contact from its receipt-backed stable, death, or unknown medical outcome; confirmed death can then enter hospital/grief or deal-over-family follow-ups.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — The official legacy 24 weeks stop before the late father illness/death chain.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — V2 week 21 signals health uncertainty but does not enter the later death/grief events before week 24.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.

### 언어

- **limited_strong_language · mild** — 한영 사건에 제한적인 욕설 후보가 있으나 지속적·반복적인 강한 욕설 중심 작품은 아니다.
  - 소유: `content/events`, `content/events_en`
  - 사건: `arc_jaehyuk_aftermath`, `cafe_caught_honest`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Candidate events are in the full registered corpus.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — MainGame schedules cafe_00 from week 6; the player's listen, peek, and honest-apology choices can reach cafe_caught_honest.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — The V2 cafe_world_glimpse bundle owns cafe_00; its authored follow-up closure includes cafe_caught_honest.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **barracks_reunion_language · moderate** — 본편 50주 재회에서 민준과 재혁이 반가워서 서로 욕을 섞어 놀린다. 다리 위에서 집안 사정을 털어놓을 때는 욕을 멈춘다. 다리를 건넌 뒤 민준은 재혁의 돈을 잃게 한 선배를 욕한다. 다섯 언어의 별도 대사 파일에 최대 다섯 줄이 있다.
  - 소유: `locale/barracks_reunion.json`, `systems/BarracksReunion.gd`
  - 사건: `arc_jaehyuk_01_reunion`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Full story W50 uses BarracksReunion. The opening insult follows the W48 midnight call. Without that call the scene uses a different greeting.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — The 24-week demo does not reach the full-story reunion dialogue.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — The V2 playtest does not run the W50 full-story dialogue.
  - `story_demo_rc`: frozen 후보 fact roster에 없음 — 현재 개발 사실을 공개 후보에 포함됐다고 주장하지 않는다.

### 범죄

- **family_property_fraud_backstory · moderate** — 필수 프롤로그에서 아버지가 평생 모은 돈으로 사려던 강남 아파트가 사기로 날아갔고, 민준이 5년 안에 다시 집을 마련하겠다는 목표를 적는다. 플레이어는 이 사기의 가해자가 아니라 가족 피해를 출발점으로 삼는다.
  - 소유: `content/events/story_events.json`, `content/meta/narrative_spine.json`, `scenes/MainGame.gd`
  - 사건: `story_prologue_goal`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — A fresh game enters story_flashforward and its authored prologue closure includes story_prologue_goal.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — The same mandatory fresh-start prologue precedes the legacy 24-week route.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — MainGame's fresh-start branch enters story_flashforward before V2 routing; its closure includes story_prologue_goal.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.
- **demo_money_mule_choice · strong** — 4주에 플레이어가 대포통장 제안을 거절하거나 통장·카드·비밀번호를 넘겨 200만원을 받는다. 8주에는 모집책 검거 뉴스 또는 계좌로 오간 3천만원에 대한 은행의 확인과 우선 150만원 반환 요청, 추가 가담 선택이 나온다. 24주 반환 경로의 경찰은 날짜를 확인하고 출석 가능한 날을 묻는다. 추가 가담 경로에서는 모집책이 첫 계좌 거래를 거론하며 답을 재촉한다. 어느 장면도 혐의·처분 확정을 말하지 않는다.
  - 소유: `content/events/arc_events.json`, `content/events_en/arc_events.json`, `content/events/core_loop_v2_events.json`, `content/meta/narrative_spine.json`
  - 사건: `arc_temptation_01`, `arc_temptation_clean`, `arc_temptation_fallout`, `v2_dirty_trace_initial_call`, `v2_dirty_recruiter_week24`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — The opening full-game arc schedules the same crime fork.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — The legacy early arc includes the temptation and consequence chain.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — The V2 spine owns the week-4 fork, week-8 clean/fallout roots, and the applicable week-24 initial-call or recruiter-contact root.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.
- **later_financial_and_property_crime · strong** — 본편에는 폰지·투자 사기, 내부자 거래, 지갑 현금 절취와 주거 사기 선택·결과가 비그래픽 텍스트로 더 등장한다. 재혁의 폰지 증거를 이용해 돈을 갈취하거나 사기를 함께 계속하는 선택도 플레이어가 직접 할 수 있다.
  - 소유: `content/events/arc_events.json`, `content/events/investment_events.json`, `content/events/amb_scenarios4.json`, `content/events/shadow_events.json`
  - 사건: `arc_jaehyuk_04b_counter`, `inv_insider_tip`, `amb_wallet_00`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — The authored Jaehyuk counter route and weighted amb_wallet_00 event can reach extortion/continued-fraud and direct cash-theft choices. inv_insider_tip is packaged and registered but is not a normal foreground route.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — amb_wallet_00 is a weighted foreground event with min_turn 3, so its direct cash-theft choice can occur before week 24; the other listed crimes remain later.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — No V2 1-24 bundle enters the later crime set.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.

### 음주·흡연·약물

- **adult_social_drinking · moderate** — 본편에서 소주·맥주·와인과 회식·데이트 음주가 반복되며 강권·숙취 결과도 있다. 음주 미니게임이나 유료 보상은 없다.
  - 소유: `content/events/amb_scenarios.json`, `content/events/arc_daeun.json`, `content/events/arc_daeun_romance.json`, `content/events/arc_romance_specials.json`, `content/events/korea_experience.json`, `autoloads/ImageRegistry.gd`, `assets/backgrounds/company_dinner_restaurant.png`
  - 사건: `amb_hoesik_00`, `amb_hoesik_drink`, `arc_daeun_first_night`, `kx_hangang_chimaek`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Workplace and romance routes can enter repeated drinking scenes.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — amb_hoesik_00 is a foreground-allowlisted min_turn-8 event for employed players; its explicit drinking choice follows into amb_hoesik_drink. kx_hangang_chimaek remains packaged but is not a normal legacy foreground route.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 차단 — V2 weeks 1-24 contain no explicit alcohol-consumption scene.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **tobacco_and_medicine_references · mild** — 담배는 경마장 냄새·편의점 진열 같은 배경 언급이며 흡연 행동은 확인되지 않았다. 처방약·복용은 건강 서사로 나오고 불법 약물 플레이는 확인되지 않았다.
  - 소유: `content/events/racetrack_events.json`, `content/events/core_loop_v2_events.json`, `content/events/life_events.json`, `content/events/arc_chapter_themes.json`
  - 사건: `race_first_visit`, `v2_convenience_trial_shift`, `v2_father_health_signal`, `arc_y4_three_promises`, `arc_y4_three_promises_deal_only`
  - `retail_full`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Background tobacco and health-medicine references exist in full routes.
  - `legacy_demo`: 패키지 포함 / 부팅 등록 / fresh-start 정적 가능 — Early health/background references may be scheduled; no smoking action is owned.
  - `v2_playtest`: 패키지 포함 / 부팅 등록 / fresh-start 명시 계약 — Convenience-store tobacco display and the week-21 medicine signal are explicit V2 roots.
  - `story_demo_rc`: 동일 ID의 frozen 후보 정의만 적용 — 현재 개발 정의를 공개 후보에 소급하지 않는다.

### 생성형 AI

- **pre_generated_assistance · disclosure_required** — 일부 2D 아트·서사·영문 현지화·프로그래밍/코드와 오디오 소스 선별·편집·배열·믹싱에 사전 생성 AI 보조를 사용했고 개발자가 선별·수정·검수했다. 오디오 원음은 텍스트-투-오디오나 코드 합성 파형이 아니라 현장·사물 녹음 또는 녹음된 실악기 샘플이다.
  - 소유: `docs/STEAM_PAGE.md`, `docs/ART_AI_AUDIT.md`, `assets/IMAGE_PROMPTS.md`, `assets/audio/AUDIO_SOURCE_MANIFEST.json`, `assets/audio/AUDIO_SOURCE_LEDGER.md`, `tools/build_sample_audio_assets.py`
  - `retail_full`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — Production provenance applies to shipped content, not a player route.
  - `legacy_demo`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — The same all_resources source provenance applies to the demo package.
  - `v2_playtest`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — The same all_resources source provenance applies to the V2 package.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **no_live_generation · none** — 플레이 중 모델 추론·외부 AI 엔드포인트·실시간 생성은 없다.
  - 소유: `autoloads`, `scenes`, `systems`, `ui_components`, `docs/STEAM_PAGE.md`
  - `retail_full`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — Runtime source scan finds no model/client/API path.
  - `legacy_demo`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — Runtime source scan finds no model/client/API path.
  - `v2_playtest`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — Runtime source scan finds no model/client/API path.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.

### 온라인 기능

- **offline_single_player · none** — 계정·서버·멀티플레이·채팅·원격 UGC·리더보드·텔레메트리·실결제 없는 오프라인 싱글플레이이며 모드는 로컬 데이터 파일만 읽는다.
  - 소유: `autoloads/ModLoader.gd`, `autoloads`, `scenes`, `systems`, `ui_components`
  - `retail_full`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — Forbidden network API scan is zero; ModLoader reads local data.
  - `legacy_demo`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — Forbidden network API scan is zero; ModLoader reads local data.
  - `v2_playtest`: 패키지 포함 / 로드 없음 / fresh-start 해당 없음 — Forbidden network API scan is zero; ModLoader reads local data.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.
- **steam_external_link · external_link_only** — 데모 종료 CTA의 한 동작만 OS 기본 브라우저로 Steam 위시리스트/스토어 URL을 연다.
  - 소유: `scenes/MainGame.gd`
  - `retail_full`: 패키지 포함 / 지연 / fresh-start 정적 가능 — The CTA code is packaged; visibility depends on the completion surface.
  - `legacy_demo`: 패키지 포함 / 지연 / fresh-start 정적 가능 — The demo completion CTA can expose the external link.
  - `v2_playtest`: 패키지 포함 / 지연 / fresh-start 명시 계약 — The V2 completion CTA owns the wishlist action.
  - `story_demo_rc`: frozen 후보에도 동일 사실이 적용됨 / M01~M06 도달은 전용 route audit 소유 — exact source 근거와 1,806사건·PCK JSON/import roster를 분리 대조했다.

## 생성형 AI·온라인 공시 경계

- 사전 생성 보조: 일부 2D 아트, 서사, 영문 현지화, 프로그래밍/코드,
  오디오 소스 선별·편집·배열·믹싱.
- 오디오 원음은 현장·사물 녹음 또는 녹음된 실악기 샘플이며 텍스트-투-오디오·
  코드 합성 파형은 없다. 이 출처 사실이 오디오 제작 과정의 AI 보조 공시를 없애지는 않는다.
- 런타임 생성, 플레이 중 외부 AI 서비스: 없음.
- 오프라인 싱글플레이. 서버·멀티플레이·채팅·원격 UGC·텔레메트리·실결제 없음.
- 예외는 데모 CTA의 `OS.shell_open` Steam 위시리스트/스토어 링크 1곳이며,
  `user://mods/`는 로컬 데이터 모드다.

## 제출 직전 수동 절차

1. 공개 `story_demo_rc`는 전용 builder·manifest audit와 아래 app ZIP/PCK 내용 검사를 모두 실행한다.
   파생 preset도 `all_resources`라는 사실과 exact 1,806사건 원장을 심의·업로드 대조에 포함한다.
2. 제출 후보의 full/V2 실제 resource-pack ZIP도 아래 명령으로 검사하고 출력 해시를 보관한다.
3. Steam 파트너 설문과 국내 접수 화면을 다시 캡처해 문항·버전·빌드 해시를 묶는다.
4. 최종 등급·삭제·export 필터 변경은 사용자와 심의 주체가 결정한다.
5. 필수 심의 공시는 상점 마케팅에서 숨은 반전·Moral Tint를 공개할 허가가 아니다.

```bash
python3 tools/release_content_inventory.py --self-test
python3 tools/release_content_inventory.py \
  --pack-zip story_demo_rc=build/story_demo/macos/GangnamDream-StoryDemo.zip \
  --pack-zip retail_full=build/qa/release_content_inventory/full.zip \
  --pack-zip v2_playtest=build/qa/release_content_inventory/v2.zip
```

## 공식 공개 근거 (확인일 2026-08-03)

- [steam_content_survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey?l=english) — Public overview only; the live partner form must be captured again for the submitted build.
- [grac_rating_rules](https://www.law.go.kr/LSW/schlPubRulInfoP.do?chrClsCd=&schlPubRulSeq=2200000127949) — Public rule displayed as effective 2024-03-22; re-check the current submission rule.
- [gcrb_submission_guide](https://www.gcrb.or.kr/Images/usingGuide/using_guide_01.html) — Public submission guide; the live intake form and requested evidence remain authoritative.
- [game_industry_promotion_act](https://www.law.go.kr/LSW/lsInfoP.do?lsId=010196) — Statutory reference only; this ledger is not legal advice.

Steam 공개 문서는 설문을 General Content, Mature Content, Generative AI의
세 구획으로 나누며, 업로드된 성인 콘텐츠는 접근 불가여도 공개하라고 안내한다.
공개 페이지에는 파트너 전용 전체 문항이 없고 Steam 답변이 한국 등급분류를
자동 대체하지 않는다. 이 문서는 법률 자문이 아니다.
