# Deferred Queue Spec: ORDER-209

> 2026-11-13 실행 큐 밖으로 이동 · [출시 후 보류 원장](DEFERRED_2026-11-13.md). 아래 상태·판정은 당시 기록 그대로다.

> 착수 — 소유: JA/CN/TW 새 locale27파일, portable 원장, 이 사양·queue/L3·CLAUDE/WORK/STATUS/backlog 및 아래 지정 도구. 선언 commit/push와 초기 source6 봉인 뒤 저작한다.

#### [~] ORDER-209 [P0·전체 현지화] 계절·동네·취미와 한국 생활

공개 M01~M06 BUILD2026.08.31.1 사용자 GO 유지. 본편 INCOMPLETE/HOLD, 원어민·화면·L3 OPEN.
실제 기준은 완료208 `2b308511eed0e568a2feba5ae4b191a6f2477499`의29,952(각9,984)/b71/meta9다. main/origin main과 번역 브랜치에서 신원을 확인했다.
기존 원장7,790,996B SHA `5895b94ead6e0dc3c7e19b43eb7cd4dfded993416619027792ff73bb3a529c6d`, accepted SHA `9ee0966de571b0969150b19d01bbe7443cc4868c977809ebf924e2e914939e4f`를 보존한다.
새39종·242leaf×3=726을 실제 재계측했다. 완료 뒤 계획30,678(각10,226)/b73.
KO직접저작, EN중역·간번자동변환0.

## 깊이 3문

1. 한국의 제도·지명·계절·생활 습관을 현지 국가의 것으로 바꾸지 않는다.
2. 먹기·사기·등록·선발신·답장·만남은 원문이 실제로 성립시킨 단계까지만 옮긴다.
3. 사주·뉴스·게시물·목표의 주장을 현재 사실이나 미래 결과 보증으로 높이지 않는다.

## 범위

### A 19종122leaf

- `kx_cold_snap`
- `kx_fine_dust`
- `kx_heatwave`
- `kx_monsoon`
- `kx_spring_cherry`
- `kx_kakao_emoticon`
- `kx_mukbang`
- `kx_naver_cafe`
- `kx_open_chat`
- `kx_viral_meme`
- `kx_english_academy`
- `kx_gosi_study`
- `kx_hagwon`
- `kx_suneung_day`
- `kx_claw_machine`
- `kx_coin_noraebang`
- `kx_hangang_chimaek`
- `kx_namsan_tower`
- `kx_pc_bang`

42선택·5,831 KO자·LF200·name0.
source aggregate `8239f4eb25416708cfeccab40c110acbc07b060671e1cf2830be88cea4d44a70`.
climate5/30, digital5/30, education4/24, experience5/38.
- `content/events/korea_climate.json`: 7085B `d38197dff44d7c136e45b5cbe16db30c04976326eeb6b984de3e49c8ff0d0733`.
- `content/events/korea_digital.json`: 6246B `fdc351bca5ee41a44ebe120136f88a01e68f3a53e075cf3d675cde26b54b1a83`.
- `content/events/korea_education.json`: 5438B `e54a12680988aab84a159bd0ea17aaede77dc2d757200051607e4e2797444e8c`.
- `content/events/korea_experience.json`: 7787B `898c7f474af3787c04b9a1373f433eca6435e84083c1bd76d3de70f1056e77ba`.

### B 20종120leaf

- `kx_kdrama_binge`
- `kx_kpop_concert`
- `kx_kpop_ticketing`
- `kx_photocard`
- `kx_delivery_app`
- `kx_gogi_buffet`
- `kx_malatang_tanghulu`
- `kx_street_food`
- `kx_tteokbokki`
- `kx_saju_cafe`
- `kx_tarot`
- `kx_yearly_fortune`
- `kx_civil_defense_siren`
- `kx_friend_military`
- `kx_north_korea_news`
- `kx_reserve_duty`
- `kx_us_korea_news`
- `kx_chuseok_traffic`
- `kx_holiday_alone`
- `kx_seollal_sebae`

40선택·6,343 KO자·LF201·name0.
source aggregate `c0a80954741d68704a3719cf24814e53cf9dddd2c2e98ba6f1ba02034172bc4a`.
fandom4/24, food5/30, fortune3/18, geopolitics5/30, holidays3/18.
- `content/events/korea_fandom.json`: 5449B `dc36c6b5695f56fc180463600f84da6bea05c70b9ad1a7862a6de43424ab9044`.
- `content/events/korea_food.json`: 7414B `f620c5231532ecc4d6d230343c40b5ef499dfd20e51a28ac4620404355884e72`.
- `content/events/korea_fortune.json`: 4143B `4364a573f682e01d2d0df6a77c71872f05535a2d2dd68a8f95ba1d80244ec5a1`.
- `content/events/korea_geopolitics.json`: 7435B `9215000d7f0e9835fca109747872eb52097308c9af83d582133276adb2edebd6`.
- `content/events/korea_holidays.json`: 4093B `826f211d93a12bc48dd8c9c2a4310fd5f5f049ec3af8294c37fd6b7aa48c0d8b`.

전체39종242leaf·82선택·12,174 KO자·LF401·name0.
전체 source aggregate `11ccf0332dc3b322c7bc5a5bb22e0296ffcf1aa19212318c923141f8549960d3`.
9 KO파일 읽기전용. 대응 JA/CN/TW9개씩27새 파일만 직접 저작하며 KO상대순서를 유지한다.
선언 직전 신규27부재/selected39미수용과 KO9 지문·source aggregate3를 실제 재확인했다. 초기 previous242null×3를 확인·봉인한 뒤만 저작한다.
초기A123행/B121행을 대상 변경 전에 봉인한다.

## 도달·조건·후속 소유

원문 선택output·direct/deferred·외부조건reader·ending known은 사전 조사0.
meta의 release_content_inventory에는 exact값3슬롯/2root(한강 legacy비foreground·성인음주 및 노래방 검색noise)와 한강설명 substring1이 있다. 이 감사 참조는 ingress가 아니다.
M07~M60 정적 명시ID·실행코드 ingress의 교집합0을 읽기전용 전수 대조했다. 같은 원문·runtime가 완료208에서도 불변임을 확인했다. 39종 실제 도달/플레이 주장은0.
ImageRegistry/Audio ID 참조는 ingress가 아니며, 조건만으로 모든 장면의 직업·동석을 보증하지 않는다.
봄4월/min13, 장마6~7월/min25, 폭염7~8월/min29, 한파12~2월/min45,
길거리겨울간식11~2월/min45, 설1~2월/min5를 원문대로 둔다.
수능min41, 추석/혼자명절min33은 실제 제품 달력 재검증/수정 권한이 아니다.
조건과 고정 산문의 간극·효과와 금액 차이는 KO후속 부채로 남긴다.

## 사실 안전선 A

- 미세먼지의 중국발 황사/국내 배출 표현은 원문 관점 그대로다. 인과를 새로 단정하거나 현시점 기사로 갱신하지 않는다.
- 벚꽃은4월 첫주와 일주일 반복, 장마는7월 산문/6~7월 조건, 폭염은8월 산문/7~8월 조건의 간극을 보존한다.
- 체감온도40도와기온-17도를 바꾸지 않는다. 카페커피1잔/2시간/6000원, 무료쉼터·보리차,12000원 온기/샤워/잠,
  호빵1개·어묵1개의 실제 행동을 합쳐 다른 소비로 만들지 않는다.
- 오픈채팅2030은20~30대이지2030년이 아니다. 월200은200만원 질문·주장, 실제10개초과 답장과 선발신 순서를 보존한다.
- 밈의33세백수/50만원은 인용이지 현재 강제 플레이어 상태가 아니다.6만초과리트윗과 자기게시물200개초과좋아요는 별개 실제 수치다.
- 먹방의1인분/4번째그릇·새벽1시와 그문화기원 설명을 원문대로, 새식사·주거동석 추가0.
- KakaoTalk/Daon 혼용은 원문 부채. 받은곰/2200원고양이구입·실제답장은 각행동대로,
  effect2000원에 맞춰2200원을 낮추지 않는다.
- Naver47만회원/200댓글, 하루30분·3개월,10/20/30억 게시물은 자기 소유가 아니다.
- 밤22시대치학원가, 부모/강남집값3분의1의 사교육비 주장을 개인예산·실제투자로 바꾸지 않는다.
- 수능11월셋째주목요일·증시1시간늦게·도입18세수험생을 보존한다. 주인공 응시기억의 당시나이를18세로 고정하지 않는다. 사촌에게 보낸 문자는 답장 없는 선발신이다.
- 고시·사시 등 오래된 시험표현은 현재 제도로 갱신0. 새벽3시 익명고시원 이웃과 복도 답변은 실제지만 현수로 실명화0.
- 영어학원은등록완료/19:30수업/교실발화,3개월30만원·1개월뒤 진전. 영어수업 속 영어문장은 발화대로 유지한다.
  다른선택의 Duolingo 실제설치/하루10분을 학원등록과 합치지 않는다.
- 코인노래방1000원4곡·추가2곡/88점, effect2000원간극을보존. 녹음파일저장은실제/다시듣기완료0,
  혼자에게들리는박수효과는타인동석0.
- PC방1500원/시간, 입장도입과c2(세번째선택)결국입장안함 원문간극보존.1판→3판·계란라면실제.
- 인형뽑기1회1000/2번이면된다는예상, 실제1회실패또는약1만원에인형/효과9000의차이를유지.
  사진만찍는선택을게시·좋아요로높이지않는다.
- 남산계단이미상승을케이블카새탑승으로바꾸지않는다.5년안에강남·김민준 자물쇠에썼다는행동은소유확정0. 이름은각언어용어집을따른다.
- 한강통닭1마리/캔맥주,한조각을먹는잠깐의5년목표망각을목표포기로바꾸지않는다.
  라면4000원/조합effect6000간극과강가혼자1시간은각선택대로다.

## 사실 안전선 B

- 티켓팅의실제1석성공과5초매진실패는별도선택,실패에암표구매를추가하지않는다.
  별도콘서트사건은티켓팅성공flag의후속이아니다. 원문8시에오전/오후추가지정0.
- 포토카드는게시·팬과만남·30분대화가실제인원문을보존.외국팬만남은전해들은이야기이지주인공추가동석0.
- 배달최소15000+3500=18500과실제19000간극을맞추지않는다.
  길거리간식c0effect2000/산문1000·무료국물,매운맛2단계/다섯접시/두접시/1인분은별개양이다.
- 사주5만원/3만원,앞으로2년가능성,황제카드·자기암시는보장된재산·엔딩예고가아니다.
- kx_reserve_duty의 민방위소집은예비군을마친상태,09:00/4시간/반나절을보존. 온라인대상확인은교육이수0.
  별도 kx_civil_defense_siren의14:00/연2회/카페선택의종료5분과합치지않는다.
- 군대가는친구의실제선발신과답장, '잘다녀와'를세글자라고한원문표현은번역수로억지수리0.
- 북한뉴스·동해·0.4%와후속회복,연2회훈련,18개월~2년복무,해외큰선거·한미관계보도·환율은원문상황이며
  현재뉴스로갱신하거나새매수·보유를만들지않는다.
- 추석실제6시간버스/어머니대면 또는실제통화답장은각선택대로. 설10만원세뱃돈수령은원문실제.
  백수발화와빈조건간극을새직업조건으로수리0. 명절친구2명과의만남은원문이성립시킨행동이다.

## 소유·검증·완료 경계

상기 원문 간극은 삭제/효과/메타/라우팅 수정 대상이 아니다. 기존 수용값·공개판·KO/EN·runtime/save/font/human gate byte보존.
ROOT는 portable/queue/L3/이사양/CLAUDE/WORK/STATUS/backlog 및 필요시
full_game_localization.py/self_test/zh_translation_audit.py/audit_scope.json을 소유한다.
신규726 전량 독립L2, 3언어독립저작, 실제 정상/변조쌍을 봉인한 뒤 오탐 가드만 수리한다.
완료 시 WORK_LOG의206절(2026-09-09 도움·경계·가족·인맥의 후속 번역)1,206B,
SHA `6ac630abd3b2f2bc0e0e51b57012556c40748fe74dc4cc413d36709dcf6c4756`만
9/7 history 앞으로 exact 이동할 수 있다. 기존 history61,095B/SHA `564b3f0dae86a144a58dec45495f88aaed1b14df6bedd6474ca9292056f66075`와 EOF LF2를 보존한다.
선언·수용기준의 숫자와 문구는 이 한 묶음의 일회성 계약이며 계속되는 규칙은 기존I18N정본이 소유한다.
source manifest `edf845a7164b8fedc9ec027be7a7edc381a3dcdf67ff58c2858d44a3237b64b8`.
초기6/최종source-response-receipt6쌍·기존원장값/순서/raw보존·전량hash/L1을 확인한다.
named lane --list 뒤 표적검사·EN·diff. 전체audit/Godot/240주0.
active spec16000B이내, 결과가크면결과만archive하고정확경로등록.
전체INCOMPLETE/HOLD·L3/원어민/화면OPEN을닫지않는다.


## 수용·검수 기록

신규726과 기존29,952를 대조·수용한 결과·지문·검사 경계는
[ORDER-209 L1/L2 기록](../queue_archive/ORDER-209_L1_L2_RESULTS.md)에 보존한다.
전체 INCOMPLETE/HOLD와 L3·원어민·화면 OPEN은 유지한다.
