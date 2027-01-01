# ART_AI_AUDIT.md — 활성 이미지 품질 감사

> `autoloads/ImageRegistry.gd`에서 파생한 출시 활성 에셋만 다룬다. 삭제·미등록 원화는 런타임 품질 판정에 포함하지 않는다.

## 판정 규칙

- `PASS-A`: 키 비주얼·CG 기준 통과. 얼굴, 손, 시선, 소품, 크롭을 원본 해상도로 재검수했다.
- `PASS-B`: 게임 화면 기준 통과. 정체성·공간 논리·뭉개진 글자·그레이딩을 확인했다.
- `PASS-S`: 작은 보조 표면 기준 통과.
- `REPAIRED-A/S`: 이번 감사에서 수리 후 재검수했다.
- `FAIL`/`PENDING`: 출시 게이트 미통과. 최종 감사에서는 허용하지 않는다.
- 각 행의 12자리 `Hash`는 사람이 판정한 정확한 파일을 고정한다. 같은 경로의 픽셀이 바뀌면 자동 감사가 실패하며 원본 재검수 뒤에만 해시를 갱신한다.

## 감사 결과

- 기존 설문 원장 대조 시점: **263장** (`CG 78 / Portrait 93 / Background 92`).
  2월 결과 배경 3장 채택 뒤 실제 활성 레지스트리는 **270장** (`CG 81 / Portrait 93 / Background 96`). 세 레지스트리의 중복 ID는 같은 파일 한 번으로 집계한다.
- 기존 257장 전수 방법: 종류별 콘택트시트 24장으로 얼굴·실루엣·그레이딩·공간을 1차 비교하고, 손·반사·차량·카운터·정류장처럼 오독 위험이 있는 컷과 키 비주얼 10장은 원본 해상도로 다시 열었다. ORDER-547 신규 6장은 아래 별도 범위로 검수한다.
- 런타임 수리: 배경이 구워진 `main_character_50s.png`를 본편의 `player_hollow` 슬롯에서 제외하고 같은 민준의 투명 피로 초상으로 통합했다. 현재 이벤트가 없는 박재원의 죽은 초상 등록도 제거했다.
- M14 상담 창구·퇴장 배경 2장 추가 뒤 **272장** (`CG 81 / Portrait 93 / Background 98`).
- 이미지 수리: `ending_crypto_ghost.png`의 비현실적인 6면 모니터 벽을 정본 고시원 안의 휴대폰 1대·낡은 노트북 1대로 교체했다. 방 크기, 작은 불투명창, 침대/책상 방향, 민준 신원, 다섯 손가락, 무문자 차트를 원본에서 재검수했다.
- 아버지 의상 정합: 작업복 하나를 집·병원·통화에 돌려 쓰지 않는다. 같은 얼굴을 작업/외출, 세대감 있는 집 생활복, 쇠약 생활복, 입원 환자복으로 분리하고 피부색·투명 가장자리·의상 장소 계약을 원본 해상도에서 재검수했다.
- 1·3·5년 외형 정합: 민준·다은·지연·현수·재혁·상철·아버지의 32개 `y3`/`y5` 초상을 중립/표정 콘택트시트와 1280x800 한국어·960x600 영어 실제 StoryMode 프레임으로 비교했다. 얼굴·헤어·체형·대표 복식은 같은 사람으로 유지되고, 시간 차이는 자세·눈의 피로·정돈 정도로만 읽힌다. 병원·결혼·계절·2020년 아버지 회상 초상은 자동 교체되지 않는다.
- 안정적인 성공 엔딩: `ending_stable_success_v1.png`를 원본과 1280x800 실제 엔딩 모달에서 재검수했다. 38세 민준, 소형 서울 집, 뒤집힌 휴대폰 한 대, 안도하는 비렌즈 시선, 비강남·비럭셔리 공간, 손·창·침대 원근과 중앙 크롭을 확인했다.
- 특별 정합: 사고 컷은 검은 장축 세단·한국식 왼쪽 운전석·운전석 문·자전거 두 바퀴를 유지한다. 정류장은 카메라가 벤치 등받이 뒤를 보며 좌석이 도로를 향한다. 편의점 CG는 다은이 카운터 안, 민준이 출입문 쪽에 있다. 다은 결혼식 9종은 한 프레임에 가족 상태를 과적하지 않고 `다은 어머니 반응 1 → 신랑석 상태 4 → 커플 와이드 2 → 커플 근접 2`로 분리한다. 어머니는 혼주 한복과 딸을 향한 시선, 아버지는 혼주 정장과 통로를 향한 시선, 별세 경로는 완전히 빈 예약석, 현수 재회 경로는 배우자·아이 없는 현수 단독을 지킨다. 커플 컷의 식별 인물은 민준·다은뿐이며 민준 선입장/다은 후입장·소형/풀 의상·상호 시선을 유지한다.
- 글자 게이트: 전경 핵심 소품에는 판독을 요구하는 AI 글자가 없다. 투자 차트·포장지·책등의 작은 표식은 언어처럼 읽히지 않는 비서사 질감이며, 실제 UI 카피를 대신하지 않는다.
- 기존 257장 판정: **FAIL 0 / PENDING 0**. 이 과거 판정은 ORDER-547 신규 6장의 승인으로 확대하지 않는다. 비활성 원화는 향후 다시 등록할 때 새 감사 대상이 된다.

### 상황별 복장

- 기존 원화의 배치와 초상 구도를 조정했다. 등록 경로 467개를 Godot 색인으로 확인했다. 초상 109, CG 120, 사진 등 30, 연차별 그림 묶음 33, 배경 175다. 묶음 하나는 경로 하나로 셌다. 원화 픽셀과 사람 판정 해시는 그대로다.
- 사건 1,841건에 지정된 기본 초상, 조건부 초상, 선택 결과, 표정 전환과 동석 인물을 수집했다. 사건과 초상을 묶어 중복을 제거한 1,063쌍에 1·3·5년 차, 무직·생계·사무·금융 네 상태를 대입했다. 12,756개 경로가 모두 유효했다. 작가 전용 70건, 조건상 도달할 수 없는 조합, 인물이 숨겨지는 서술과 CG도 입력에 포함된다. 실제 변경 장면 수로 환산하지 않는다.
- 다은은 편의점 근무와 퇴근 직후의 연속성을 지키고 야간 접수, 집에서 요리, 길에서 주고받은 질문의 회상을 구분했다. 지연은 카페 재회·역 배웅·부산 사무실과 집을 나눴다. 아버지는 안부·입원·첫해 통화 회상을 분리했다. 민준은 면접과 제안서 검토, 현장의 연장 면담을 구분했다. 성준의 청첩장 사진은 사원증 위로 구도를 잡았다.
- 독립 검수자 visual_review가 실화면 25종과 이전 6장, 초상 색인 109개, 대사와 변경 코드를 확인했다. 현수의 개인 연락은 사복으로 유지했다. 추가로 확인한 현수 화면 5장에서는 첫 명함, 회계법인 사진의 메시지 액자, 군청 사진과 국밥집의 명찰, 야근 중 영상통화 구도를 구별했다. 군청 사진에 회계법인 회식 장소가 붙지 않도록 원격 위치도 공통 인물 기준으로 맞췄다.
- 격리한 Godot 4.6.2에서 한국어 960×600 기본 25장과 분기 5장, 영어·일본어·중국어 간체와 번체 1280×800 각 16장을 확인했다. 전후 비교는 인물이 보이는 15개 장면으로 한정했다. 준비한 상태에서 띄운 표본이며 전 분기 연속 플레이와 사람 검수는 미실시다.

### ORDER-844 §21 · 실제본 공책과 재혁의 라운지

Claude의 §21 판정으로 새벽·첫 고지서·강남대로 및 아버지 기록 네 컷의 승인 해시를 갱신했다. 고시원 낮 전경은 §23 체험판 RC에서 승인 픽셀로 교체했다. 신규 호텔 전경과 이체 근접, 여덟 장소의 연차 원화는 제작자와 다른 에이전트가 최종 픽셀을 대조했다. 3년 차는 기존 종이의 흠을 보존하도록 한 차례 고친 뒤 통과했다. [전경·근접과 수첩 비교](queue_backlog/ORDER-844-21-lounge-wear.pdf).

### ORDER-547 다은의 일요일 오후·선택 결과

- 신규 6장만 대상이다. 기존 257장 픽셀과 과거 사람 판정은 변경하거나 재판정하지 않았다.
- 저작과 다른 에이전트가 최종 원본 6장의 정체성·의상·시선·소품·편의점 동선·낮/밤을 직접 확인했다. 이는 위임된 에이전트 관찰이며 사람·원어민·물리 패드 판정이 아니다. 정확한 입력·프롬프트·생성 원본·교정 이력·전체 SHA-256은 `docs/agent_reviews/ORDER-547-assets.json`에 남긴다.
- 비저자가 KO/EN 960x600·1280x800의 표적 PNG108장을 원본 해상도로 전수 확인했다. root는 새 격리 full 앱에서 KO W34 정상 Continue→W35 본문·선택0/결과→W36 첫 문단을 확인했다. 신규6장만 아래 등급으로 마감하며 전체547은 기존 NG+ 회귀 때문에 HOLD다. 선택1/2와 cold는 준비 fixture/같은 OS 프로세스 관측이며 자연 입력·새 OS cold가 아니다. 1280x800 결과 CG와 1586x992 배경은 네이티브 4K/출시 master를 뜻하지 않는다.

### M01-M06 독립 선택판 UI 장면

아래 9장은 최초 검수 당시 독립 체험판
직접 로드 자산이다. 원본 해상도와 KO/EN 960x600·1280x800 실제 카드 크롭을
별도로 확인했다. 선택 전 표면이므로 인물, 판독 문자, 상표, 합격/거절, 계약 완료,
통화 응답, 미래 관계 결과가 없는지를 `PASS-S` 기준으로 판정했다.

| Asset | Size | Hash | Result | Evidence |
|---|---:|---|:---:|---|
| `assets/ui/m1m6_promises/survival_shift.png` | 1536x640 | `6a30225fa029` | PASS-S | 무인 서비스 카운터·앞치마·기록지·영수 프린터만 있고 고용주·임금·성과가 없다. |
| `assets/ui/m1m6_promises/father_call.png` | 1536x640 | `152b1c1398a4` | PASS-S | 정본 고시원 방향, 휴대폰 1대, 무응답·질환·화자 선취 0. |
| `assets/ui/m1m6_promises/account_risk.png` | 1536x640 | `ecaef851aac9` | PASS-S | 무문자 서류·봉투·계산기·꺼진 휴대폰만 있고 잔액·승인·거래 화면이 없다. |
| `assets/ui/m1m6_promises/job_result_notice.png` | 1536x640 | `c412ebc82981` | PASS-S | 창·스카이라인 없는 고시원 호환 책상에 중립 알림광·닫힌 지원 폴더만 있고 합격/거절 색·기호·직장이 없다. |
| `assets/ui/m1m6_promises/family_signal.png` | 1536x640 | `f65e06106852` | PASS-S | 정본 고시원 방향, 휴대폰·접힌 무문자 약봉지 1개, 진단·사망·응답 선취 0. |
| `assets/ui/m1m6_promises/room_viewing.png` | 1536x1024 | `6b15ee9304b4` | PASS-S | 낡은 빈 방·줄자·열쇠만 있고 계약·입주·주거 성공이 없다. |
| `assets/ui/m1m6_promises/livelihood_next.png` | 1536x1024 | `ad495cd2d2b8` | PASS-S | 무인 직원 통로·작업화·빈 보드·폴더만 있고 채용·복귀 결과가 없다. |
| `assets/ui/m1m6_promises/work_deadline.png` | 1536x1024 | `6ea9fa5cf911` | PASS-S | 무문자 봉투·무눈금 시계·카드·펜만 있고 제출 결과가 없다. |
| `assets/ui/m1m6_promises/sangchul_field_door.png` | 1536x1024 | `28eb6c9dbeee` | PASS-S | 무인 현장 입구·흐린 쪽지·장갑만 있고 만남·거래·위험 결과가 없다. |

프롬프트와 생성 원본은 `assets/IMAGE_PROMPTS.md`, 사용 범위와 재사용 금지는
`assets/ASSET_INDEX.md`가 소유한다. 이 가운데 상철 현장 입구는 45주 정규 장면에서도 사용한다. 해당 원화의 화면 검수와 해시는 아래 활성 배경 표에 함께 기록했다.

서로 다른 생성 배치의 표면 차이는 카드 런타임의 공통
`gangnam_ink_card_v1` 그레이드로 정리한다. 이는 명도·채도·종이 결·잉크 번짐만
통일하며 장면의 인물·문자·결과 정보를 새로 만들지 않는다.

### 이번 수리 이력

- 모드: OpenAI 내장 ImageGen 이미지 편집.
- 입력 참조: 이전 `ending_crypto_ghost.png`, 정본 `goshiwon_room.png`, 투명 `main_character_tired.png`.
- 최종 프롬프트: “정본 고시원 구조와 동일한 좁은 방, 동일한 33세 민준, 휴대폰 1대와 낡은 노트북 1대만 있는 코인 손실 후 장면. 모니터 벽·추가 화면·텍스트·로고를 제거하고, 자연스러운 다섯 손가락과 휴대폰/노트북을 향한 시선, Gangnam Ink 반사실 애니메이션 질감을 유지한다.”
- 생성 원본: `$HOME/.codex/generated_images/019ea951-048b-7770-a3e3-ff333c6843da/exec-6a8364f4-5f1f-4b68-b5b3-d1ee3f35bf20.png`.
- 출시 경로: `assets/cg/ending_crypto_ghost.png` (중앙 16:10 크롭 후 1280x800).

### Chapter 5 저작 장소·시간 배경

- 모드: OpenAI 내장 ImageGen 생성/참조 편집. `hospital_clinic_day`는 기존 야간 외래 진료실의 구조를 보존해 오전광으로 교정했고, 나머지 다섯 장소는 사건별 기능 구조와 Gangnam Ink 표면을 고정해 생성했다.
- 출시 경로: `assets/backgrounds/{hospital_clinic_day,subway_station_stairs,subway_station_lost_found,hanjeongsik_restaurant_day,concert_hall_night,villa_renovation_day}.png` (각 1280x800).
- 검수: 오전 외래 진료실, 역 계단·개찰구, 역무실·분실물 접수대, 토요일 낮 한정식 2인석, 무상표 야간 콘서트 홀, 화곡동 노후 빌라 보수 현장의 시간·동선·가구/설비·무문자·무주연 대역·UI 크롭을 원본 해상도에서 확인했다. 콘서트 홀의 관객과 무대 인물은 식별 불가능한 C-tier 공공장소 질감만 허용했다.
- 등급 한계: 생성 원본은 P1 반복 배경의 2560x1600 중간 마스터 계약보다 작다. 현재 파일은 B+/`PASS-B` 런타임 후보이며 A급 또는 출시 마스터가 아니다.

### 생활 routine 공원 배경

- 모드: OpenAI 내장 ImageGen 신규 생성. 서울 생활공원의 빈 벤치·이어지는 보행로·식재 경계·가로등·평범한 저중층 건물을 요구했고, 전경 인물·소지품·글자·상표·한강/관광지 신호를 금지했다.
- 생성 원본: `$CODEX_HOME/generated_images/019fabe6-f383-7b53-a060-7220e3ce36f4/exec-044fff4d-ac93-4d2f-9ed4-966526e08fee.png` (1586x992 RGB 불투명, SHA-256 `e405ce52acef7ceaa4f4286a404ca1501da794bf27b090119e26ec01f52825d9`).
- 출시 경로: `assets/backgrounds/park_bench_day.png`. 사방 1px을 제거한 exact 1584x990 중앙 크롭 뒤 1280x800으로 축소했다.
- 검수: 비어 있는 목재/금속 벤치, 실제 보행·배수 동선, 하단 35~40% 저세부 UI 영역, 우측 초상 뒤에도 남는 장소 신호, 원경의 비식별 C-tier 보행자만 있음을 원본과 런타임본에서 확인했다. W216 6월에는 정확하며, 짙은 녹음 때문에 전계절 master로 과장하지 않는다.
- 등급 한계: 원본이 2560x1600 미만이므로 B+/`PASS-B` 런타임 후보일 뿐 A급 출시 master가 아니다. 전체 계약과 exact prompt는 `assets/ROUTINE_VIGNETTE_VISUAL_BIBLE.md`가 소유한다.

### 아버지 별세 공간 분리 배경

- 모드: OpenAI 내장 ImageGen 신규 생성. 기존 `hospital_corridor.png`와 `regional_train_window_summer.png`는 화풍 참조로만 사용했다.
- 공통 프롬프트 축: 확정된 `STYLE_SUMMARY`와 Gangnam Ink 가이드, 반사실 한국 만화형 디지털 페인팅, 저채도 차콜·슬레이트, 절제된 실용광, 무인 재사용 배경, 무상표·무문자·1280x800 안전 구도.
- 생성 원본: `$HOME/.codex/generated_images/019ea951-048b-7770-a3e3-ff333c6843da/exec-999b0bbe-fd05-4554-a394-679852313c2c.png`, `$HOME/.codex/generated_images/019ea951-048b-7770-a3e3-ff333c6843da/exec-3f31fb84-10d9-408b-ba71-d0284ac25493.png`.
- 출시 경로: `assets/backgrounds/seoul_station_ktx_platform_winter.png`, `assets/backgrounds/changwon_hospital_room_empty.png` (중앙 16:10 크롭 후 1280x800).

### 지연 첫 키스 무인 세단 배경 · 7월판 기록

- 모드: OpenAI 내장 ImageGen 편집. 정본 `first_kiss_jiyeon.png`의 두 인물만 제거하고 차체 시점과 실내 구조를 보존했다.
- 교체 전 경로 `assets/backgrounds/jiyeon_sedan_night_interior.png` (1280x800). 12월판은 아래 재검 기록 참조.
- 검수: 왼쪽 운전대·검은 가죽·수평 대시보드·동일 차급, 인물/반사/상표/문자 부재, CG 전후 KO/EN 게임 크롭을 확인했다.

### 현수 재회 전용 국밥집 배경

- 모드: OpenAI 내장 ImageGen 편집. 기존 `restaurant_korean.png`는 화풍과 실내 밀도만 참조하고 고깃집 구조는 계승하지 않았다.
- 생성 원본: `$HOME/.codex/generated_images/019ea951-048b-7770-a3e3-ff333c6843da/exec-d9718f8d-5cc7-4b24-b31d-8da461d7cb04.png`.
- 출시 경로: `assets/backgrounds/gukbap_restaurant_night.png` (1280x800).
- 검수: 전경 빈 두 사람 식탁·금속 물컵 2개·수저통, 열린 탕 주방, 젖은 옛 고시원 골목, 무그릴·무고기·무음식·무상표·무문자·무주연 대역을 원본 해상도에서 확인했다. 배경 손님은 저대비 익명 인물로만 남는다.

### 데모 생계 authored 백필 배경

- 모드: OpenAI 내장 ImageGen 신규 생성 2건과 이삿짐 배경 계절·수량 정합 편집.
- 신규 생성 프롬프트 축: Gangnam Ink 저채도 한국 VN/만화 현실감, 무인 재사용 장소, 무상표·무문자, 1280x800 하단 대화 안전영역. 야간 재고조사는 선반·상자·핸드카트·바코드 스캐너가 실제 동선으로 이어지는 형광등 창고, 이삿짐 대타는 소형 트럭·적재함·램프·현관·손수레가 작동하는 서울 주거 골목을 요구했다.
- 생성 원본: `$HOME/.codex/generated_images/019fabe6-f383-7b53-a060-7220e3ce36f4/exec-20e914c5-f9f1-40f0-9858-4d3323ea8c0b.png`, `$HOME/.codex/generated_images/019fabe6-f383-7b53-a060-7220e3ce36f4/exec-26ea5f3b-4a79-4b1d-91d2-8671d6ef3e58.png`.
- 계절 수리 프롬프트: “트럭·램프·현관·상자·담요·손수레·카메라와 하단 여백은 유지하고, 잎 없는 식생만 서울 5월의 절제된 회녹색 잎과 늦봄 해질녘으로 바꾼다. 인물·문자·상표·새 물체는 추가하지 않는다.” 이후 외부 대기 상자가 산문의 여섯 개와 정확히 맞도록 한 개 추가와 한 개 제거를 각각 단일 변경으로 수행했다.
- 편집 원본: `$HOME/.codex/generated_images/019fc52b-842a-7ab0-b34d-eef40762a296/exec-0d2b3a58-2abf-47c7-be24-018134c5c34e.png`, `$HOME/.codex/generated_images/019fc52b-842a-7ab0-b34d-eef40762a296/exec-db098ba6-5e76-483e-87f7-cb2b15bdd656.png`, 최종 `$HOME/.codex/generated_images/019fc52b-842a-7ab0-b34d-eef40762a296/exec-21e91576-9470-40be-9b16-1c2a45f7aa30.png`.
- 출시 경로: `assets/backgrounds/warehouse_inventory_night.png`, `assets/backgrounds/moving_truck_loading_dusk.png` (1280x800).
- 검수: 창고는 선반·핸드카트·스캐너·셔터/출입문 원근과 무인·무문자·하단 안전영역을 확인했다. 이삿짐은 5월 식생, 외부 대기 상자 정확히 6개, 적재함 안의 기적재 상자, 접힌 담요, 트럭 램프·현관·손수레·도로/보도 동선, 무인·무상표·무문자와 하단 안전영역을 확인했다.

### 24주 첫 결산 전용 배경·연기 초상

- 모드: OpenAI 내장 ImageGen 신규 생성 2건. 원 호출 프롬프트 기록이
  유실되어 `assets/IMAGE_PROMPTS.md`에는 결과물·정본·참조 입력에서
  복원한 재현 프롬프트로 명시했다. 정확한 원문으로 취급하지 않으며,
  민준 나이는 2026년 시작 정본인 33세로 정합성 교정했다.
- 배경 생성 원본: `/Users/junheelee/.codex/generated_images/019fabe6-f383-7b53-a060-7220e3ce36f4/exec-25d687d2-d0bf-46c0-89d0-0c3712e485b9.png`
  (1586x992 RGB, SHA-256 `c33af17a136820a8bc3547d97902ab660ade010c7056be927477ea1964acd3f0`).
  최초 후처리본은 은행 앱을 열었다는 산문과 달리 휴대폰 화면이
  완전히 꺼져 있어 정합 검수에서 폐기했다.
- 배경 교정 원본: `/Users/junheelee/.codex/generated_images/019fc841-af3c-7442-b2bc-971d6c553cd4/exec-62dbbbde-2fcb-4d0b-ad41-fe4c59f9523b.png`
  (1586x992 RGB, SHA-256 `3d9db6b4b24e3c24196da86eb35b4fa62bb4dadefcb4a1bb2119ecc742b42312`).
  원 배경을 정밀 편집 대상으로 삼아 단일 휴대폰 화면만 아주 어두운
  무상표·무문자 모바일 뱅킹 상태로 켰다. 교정 원본을 1280x800 RGB로
  리사이즈했으며 전체 편집 프롬프트는 `assets/IMAGE_PROMPTS.md`에 보관한다.
- 초상 생성 원본: `/Users/junheelee/.codex/generated_images/019fabe6-f383-7b53-a060-7220e3ce36f4/exec-8c08e2c4-ac4b-448b-a61d-7ee283bc5bc9.png`
  (1024x1536 RGB, SHA-256 `334475989c71bde8be8390ee6cc736773955b3b199a20053ce9ef02f87d00d14`).
  단색 마젠타 크로마를 제거하고 512x768 RGBA로 리사이즈했다.
- 출시 경로/해시: `assets/backgrounds/v2_first_bill_desk_closeup.png`
  `bddf7fe462c6b46ab4b9a7d1ff3d02225e59c1e18c61ea2d291c02d03344883b`,
  `assets/characters/main_character_first_bill_decision.png`
  `3a0a0dc3ea0ca92964aba4f3de245313ef40d96957fbf55b39af4166da648339`.
- 시각 검수: 배경은 정본 고시원의 왼쪽 침대·낮은 책상·검은 스탠드·오른쪽
  스위치를 유지하고, 휴대폰·펼친 수첩·펜·영수증·물컵이 중복 없이
  물리적으로 연결된다. 휴대폰은 낮은 청회색 빛으로 켜져 있어 은행 앱 상태가
  읽히지만 실제 앱 UI·잔액·숫자·문자·은행명·상표는 판독되지 않는다. 하단 30%는
  대사 안전 영역으로 남았다. 초상은 정본 33세 민준의 얼굴·검은 크루넥·마른
  체형을 유지하고 수첩 방향 하향 시선·다문 입·읽히는 어깨로 영웅적 결의,
  분노, 악역 눈빛, 붕괴를 피했으며 투명 가장자리와 실제 게임 크롭을 확인했다.
- 실행 검수: Godot 4.6.2 전용 `core-loop-v2` ScreenshotQA로 한국어
  960x600과 영어 1280x800에서 opening, 세 후보별 decision, 세 ledger 상태,
  편의점 choice 3 및 창고 choice 6 결과를 실제 StoryMode 프레임으로 출력했다.
  신규 배경 cover 크롭과 투명 초상 합성에는 잘림·겹침이 없었고, 영어 창고
  결과의 금액 배지도 `+KRW 280K`로 줄여 최종 재렌더에서 잘림 없이 통과했다.
  이 전용 렌더는 전체 24주 `demo-experience` 완주가 아니다. 해당 입력 자동화는
  Week 1 V2 planner에서 멈추므로 별도 열린 게이트로 기록한다.

### 4월 주거복지 상담사 초상

- 모드: OpenAI 내장 ImageGen 신규 생성. 전체 프롬프트와 금지 조건은
  `assets/IMAGE_PROMPTS.md`에 보관한다.
- 생성 원본: `/Users/junheelee/.codex/generated_images/019fabe6-f383-7b53-a060-7220e3ce36f4/exec-3d90daf2-2cf3-459f-a420-80f06add1f73.png`.
- 출시 경로/해시: `assets/characters/npc_housing_counselor.png`
  `47fa4926baa149933ddf824fc908976f5405dfafcaeed118a76ebe398c65779d`
  (1023x1537 RGBA). 단색 녹색 크로마를 소프트 매트·디스필·1px 가장자리
  수축으로 제거했고, 인물 내부의 종이·펜·명찰은 불투명하게 보존했다.
- 원본 검수: 49세 한국인 여성, 짙은 남색 카디건과 무지 목걸이 명찰, 종이와
  펜을 든 두 손, 상담 상대를 향한 차분한 시선, 무문자·무상표·투명 가장자리를
  원본 해상도로 확인했다.
- 실행 검수: Godot 4.6.2 전용 `core-loop-v2` ScreenshotQA로 한국어 960x600과
  영어 1280x800의 선택·결과 프레임을 출력했다. 주민센터 배경과의 크기·광원,
  이름표, 의도적 우측 bleed, 선택지 안전영역, 영어 최장 선택지 줄바꿈에서
  잘림·녹색 테두리·종이/손 겹침이 없음을 확인했다.

## 키 비주얼 상위 10컷

일반 CG보다 2배 엄격하게 얼굴 동일성, 손, 시선, 장면 동사, 스토어 크롭, 작은 캡슐 축소를 함께 확인했다.

| Surface | Asset | Strict result | Evidence |
|---|---|:---:|---|
| 타이틀·캡슐 원본 | `assets/keyart/gangnam_dream_keyart_cast_v1.png` | PASS-A | 민준·다은·지연 정체성, 세 인물 분리, 실제 타이포 오버레이 여백 통과. |
| 데모 첫 면접 | `assets/cg/demo/first_interview_v1.png` | PASS-A | 낮 시간 사무실, 상호 시선, 이력서 손, 양측 좌석 동선 통과. |
| 데모 다은 첫 친절 | `assets/cg/demo/daeun_first_kindness_v2.png` | PASS-A | 직원/손님 카운터 경계, 삼각김밥 두 개, 손과 출입문 방향 통과. |
| 지연 첫 사고 | `assets/cg/jiyeon_crash_day_v3.png` | PASS-A | 왼쪽 운전석 문, 검은 세단, 자전거 두 바퀴, 상호 시선 통과. |
| 지연 불꽃놀이 | `assets/cg/romance/fireworks_jiyeon.png` | PASS-A | 맞잡은 두 손의 구조, 지연 정체성, 렌즈 아닌 민준 시선 통과. |
| 다은 바다 | `assets/cg/romance/sea_daeun_v3.png` | PASS-A | 머리/신체 비율, 산호색 휴양복, 자연스러운 보행 손 통과. |
| White 엔딩 | `assets/cg/ending_gangnam_dream_white_v2.png` | REPAIRED-A | 불가능한 유리 반사를 제거했다. 맑은 오전, 38세 민준, 등기 폴더, 도시를 향한 비렌즈 시선과 단일 신체를 확인했다. |
| Full Circle 엔딩 | `assets/cg/ending_full_circle_v1.png` | PASS-A | 전화 손, 이삿짐 1개, 아버지 비등장, 맑은 오전 크롭 통과. |
| 지연 엔딩 | `assets/cg/ending_jiyeon_man_v2.png` | PASS-A | 두 인물 모두 거울 안에만 한 번 등장하며 중복 몸·역반사 없음. |
| 다은 엔딩 | `assets/cg/ending_with_daeun_v1.png` | PASS-A | 라면/물 정확히 2인분, 상호 시선, 가까운 손, 작은 집의 존엄 통과. |
| 안정적인 성공 엔딩 | `assets/cg/ending_stable_success_v1.png` | PASS-A | 38세 민준·소형 서울 집·뒤집힌 휴대폰 1대·조용한 안도·비럭셔리 공간과 실제 엔딩 크롭 통과. |

### 12월 14일 서울·다은 교체분

독립 검수 에이전트 visual_review가 최종 파일 6장, 다은 비교표 15컷, 한국어 1280×800 지도와 성수·명동 화면을 확인했다. 이번 6행의 PASS-B와 해시는 이 범위의 에이전트 검수 기록이다. 과거 사람 판단은 새 파일로 이월하지 않았다. 다은과 대화창의 실제 조합 및 다른 언어의 원어민 검수는 포함하지 않는다. 명동의 가판대 가림과 성수 인용문의 줄바꿈은 검수 뒤 UI에서 조정했다.

## 전수 판정표

| Kind | Asset | Registry IDs | Raster | Alpha | Hash | Verdict | Review |
|---|---|---|---:|:---:|:---:|:---:|---|
| CG | `assets/cg/story/notebook_first_line_v1.png` | `cg_notebook_first_line` | 1586x992 | no | `797bff60ee90` | PASS-B | Codex · KO 수첩 문단/첫 청구서 1280×800 대조. 오른쪽 검은 관절등과 왼쪽 침구, 첫 줄의 오른손 펜끝을 확인. |
| Portrait | `assets/characters/npc_father_borrowed_suit.png` | `father_borrowed_suit` | 1024x1536 | yes | `336b4b942519` | REPAIRED-A | 에이전트 검수. 두 팔과 팔꿈치 외곽 복원. 기존 의상 참조용으로 유지. 상견례는 부모 동석 CG 사용. |
| Portrait | `assets/characters/npc_daeun_mom.png` | `eun_mom` | 1024x1536 | yes | `eef10fdaf05a` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `npc_daeun_hometown_warm·npc_mother`. 여름 본가 식탁, 회청색 꽃무늬 옷. |
| Portrait | `assets/characters/npc_jiyeon_mom.png` | `yeon_mom` | 1024x1536 | yes | `2ae251919b2a` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `npc_jiyeon_normal_y3·npc_mother`. 58세, 진주 귀걸이와 자주색 재킷. 딸과 마주 보는 시선. |
| Portrait | `assets/characters/npc_daeun_regular_offduty_v1.png` | `daeun_regular_offduty` | 1024x1536 | yes | `12d60a9b1419` | PASS-B | 12/14 비저자 에이전트 · 남색 니트와 청바지, 웃음 컷의 머리 비율과 주머니 경계 대조. |
| Background | `assets/backgrounds/gangnam_rooftop_gathering.png` | `gangnam_rooftop_gathering` | 1585x992 | no | `c1ff18ed41e0` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `hotel_lounge_night·rooftop_night`. 루프탑 모임. 화단 너머 소파에 앉은 친구들과 지연 자리 분리. |
| Background | `assets/backgrounds/changwon_holiday_table_three.png` | `changwon_holiday_table_three` | 1587x991 | no | `c6c19f895798` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `dad_house`. 현관·옷·소파·TV, 밥과 수저 세 벌. |
| Background | `assets/backgrounds/changwon_holiday_table_two.png` | `changwon_holiday_table_two` | 1587x991 | no | `7f75feeb65aa` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `changwon_holiday_table_three`. 같은 구도에서 안쪽 한 자리만 빈 상. |
| Background | `assets/backgrounds/seoul_express_terminal_holiday.png` | `seoul_express_terminal_holiday` | 1586x992 | no | `1f3d1199e71c` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `seoul_bus_terminal_night`. 설 대합실, 실내 가족과 유리창 너머 차도·버스 분리. |
| Background | `assets/backgrounds/jiyeon_seoul_cafe_two_coffees.png` | `jiyeon_seoul_cafe_two_coffees` | 1586x992 | no | `42c815522680` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `cafe`. 비 내리는 창·의자·화병, 대사창 위 종이컵과 머그. 첫 시안 얼음 제외. |
| Background | `assets/backgrounds/coin_karaoke_booth.png` | `coin_karaoke_booth` | 1586x992 | no | `66f2fe3dadca` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `pc_bang_interior`. 마이크·탬버린·방음벽, 작은 부스와 심야 조명. |
| Background | `assets/backgrounds/intercity_coach_window.png` | `intercity_coach_window` | 1586x992 | no | `b21a865559b8` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `regional_train_window_summer`. 전면 도로·산·운전석·커튼·독립 좌석, 실내에는 계절 효과 없음. |
| Background | `assets/backgrounds/seoul_neighborhood_market.png` | `seoul_neighborhood_market` | 1586x992 | no | `87f975bc499a` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `convenience_store_afternoon_v1`. 카트와 채소대, 아이가 다가올 통로와 가로수 반사광. |
| Background | `assets/backgrounds/seoul_omakase_counter.png` | `seoul_omakase_counter` | 1586x992 | no | `7d882ce18dfd` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `sangchul_private_dining`. 조리대·식기 원근, 익명 조리사와 손님 뒷모습. |
| Background | `assets/backgrounds/station_claw_arcade.png` | `station_claw_arcade` | 1586x992 | no | `525679c4a0f8` | PASS-B | 12/14 에이전트 원화·게임 화면 대조. 기준 `gangnam_station_exit`. 집게·봉제 인형·배출구와 역 출구, 보도와 차도 분리. |
| Background | `assets/backgrounds/convenience_store_afternoon_v1.png` | `convenience_afternoon` | 1586x992 | no | `0b2c0d1cbdbf` | PASS-B | ORDER-547 비저자 원본/KO·EN 크롭: 오후 실내·익명 직원·동선. native KO 본문 확인. |
| Background | `assets/backgrounds/convenience_store_exterior_afternoon_v1.png` | `convenience_afternoon_exterior` | 1586x992 | no | `ffe34676416a` | PASS-B | ORDER-547 비저자 원본/KO·EN 크롭: 동일 가게·마른 오후·붉은 의자. native KO 본문/결과 전 확인. |
| CG | `assets/cg/romance/daeun_regular_bunsik_v1.png` | `cg_daeun_regular_bunsik` | 1280x800 | no | `488a43473bbb` | PASS-A | Codex · KO 편의점 정면은 본인 왼쪽 핀, 분식집은 오른쪽 귀 위 모발. 36×27px 밖은 원본 픽셀과 일치. |
| CG | `assets/cg/romance/daeun_regular_walk_v1.png` | `cg_daeun_regular_walk` | 1280x800 | no | `8e826619252d` | PASS-A | Codex · 휴일 산책 선택의 본인 오른쪽 귀 위 핀을 모발로 복원. 알람·장바구니·시선과 하단 대화창을 대조. |
| CG | `assets/cg/romance/daeun_regular_night_wait_v2.png` | `cg_daeun_regular_night_wait` | 1280x800 | no | `26086d669d60` | REPAIRED-A | 문 밖 민준과 유리 안 POS 뒤 근무 중인 다은. 독립 원본 대조 및 실제 KO 선택2의 낮·밤·다음 장면 검수. v1은 이전 원화로 보존. |
| CG | `assets/cg/demo/daeun_first_kindness_v2.png` | `cg_demo_daeun_first_kindness` | 1280x800 | no | `57c66e239667` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/demo/father_first_call_v1.png` | `cg_demo_father_first_call` | 1280x800 | no | `2394e4fb0911` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/demo/first_interview_v1.png` | `cg_demo_first_interview` | 1280x800 | no | `0302e91d9b1b` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_balanced_life_v1.png` | `cg_ending_balanced_life` | 1280x800 | no | `21e16dcd2351` | PASS-A | 집 식탁의 주간 수첩·닫힌 노트북·퇴근 가방·한 끼가 서로 겹치지 않고, 펜 손과 비렌즈 시선을 확인했다. |
| CG | `assets/cg/ending_bankruptcy_v2.png` | `cg_ending_bankruptcy` | 1280x800 | no | `8a6a62f91b56` | REPAIRED-A | 계산기와 추심 전화 거절 동작을 분리하고, 정본 고시원 구조·양손·통화 화면 무문자·하단 안전 크롭을 확인했다. |
| CG | `assets/cg/ending_burnout_v1.png` | `cg_ending_burnout` | 1280x800 | no | `cc9cfdcbf19b` | PASS-A | 1인칭 침상 시점, 한 손·다섯 손가락, 테이프 고정 캐뉼라와 연결된 링거, 닿지 않은 뒤집힌 휴대폰, 형광등·커튼·침상 축을 확인했다. |
| CG | `assets/cg/ending_career_burnout_v1.png` | `cg_ending_career_burnout` | 1280x800 | no | `1ddcbed9eef4` | PASS-A | 종점 버스 출구, 일어서는 자세, 좌석 지지 손·휴대폰 손, 젖은 터미널 동선과 비렌즈 시선을 확인했다. |
| CG | `assets/cg/ending_career_climber_v1.png` | `cg_ending_career_climber` | 1280x800 | no | `3eb678eb6f1c` | PASS-A | 기업 로비, 전화와 제안 봉투 손, 유리면 자기 시선이라는 카메라 근거, 타인 실루엣·개찰 동선을 확인했다. |
| CG | `assets/cg/ending_creator_success_v1.png` | `cg_ending_creator_success` | 1280x800 | no | `46b2bec77b40` | PASS-A | 촬영 카메라 전원 손, 실재 카메라 렌즈를 향한 동기 있는 시선, 편집 화면·방음재·택배 소품의 무문자 상태를 확인했다. |
| CG | `assets/cg/ending_crypto_ghost.png` | `cg_ending_crypto_ghost` | 1280x800 | no | `f1123667e2e2` | REPAIRED-A | 모니터 벽 제거. 정본 고시원·휴대폰 1대·노트북 1대·민준 손/시선 확인. |
| CG | `assets/cg/ending_next_hand.png` | `cg_ending_next_hand` | 1280x800 | no | `1c0c54d0bdec` | PASS-A | 고시원 밥상·멈춘 숟가락·출전표를 같은 컷에서 확인. 한영 엔딩의 하단 문장과 손·표가 겹치지 않는다. |
| CG | `assets/cg/ending_debt_spiral_v2.png` | `cg_ending_debt_spiral` | 1280x800 | no | `c1132abe46b9` | REPAIRED-A | 정본 고시원 바닥에 주저앉은 자세, 무릎을 감싼 두 손, 테이블 위 추심 서류·닫힌 기기와 자해 없는 연출을 확인했다. |
| CG | `assets/cg/ending_early_retirement_v1.png` | `cg_ending_early_retirement` | 1280x800 | no | `1bebefa3c0e7` | PASS-A | 알람 없는 아침, 물줄기·드리퍼·서버가 연결된 양손 동작, 접은 출근 셔츠와 잠든 휴대폰을 확인했다. |
| CG | `assets/cg/ending_empty_house.png` | `cg_ending_empty_house` | 1280x800 | no | `d21de2b8eb78` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_father.png` | `cg_ending_father` | 1280x720 | no | `14df7d7a5fd1` | PASS-A | 병실 방문 사건용 CG이며 엔딩 35종에는 재사용하지 않는다. |
| CG | `assets/cg/ending_full_circle_v1.png` | `cg_ending_full_circle` | 1280x800 | no | `5aa16651d688` | PASS-A | 전화 손, 이삿짐 1개, 아버지 비등장, 맑은 오전 크롭 통과. |
| CG | `assets/cg/ending_gambling_recovery_v2.png` | `cg_ending_gambling_recovery` | 1280x800 | no | `6e62b8ee30f1` | REPAIRED-A | 정본 고시원, 달력 동그라미를 닫는 마커 손, 상자 안에 치운 휴대폰, 식사와 비렌즈 옆얼굴을 확인했다. |
| CG | `assets/cg/ending_gangnam_dream.png` | `cg_ending_gangnam_dream` | 1280x800 | no | `ade2697c386b` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_gangnam_dream_white_v2.png` | `cg_ending_gangnam_dream_white` | 1280x800 | no | `2ecb4124891b` | REPAIRED-A | 불가능한 반사를 제거하고, 맑은 오전·등기 폴더·단일 신체·도시를 향한 시선과 열린 이삿짐 상자를 확인했다. |
| CG | `assets/cg/ending_guardian_v1.png` | `cg_ending_guardian` | 1280x800 | no | `e718fc365262` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_healthy_retirement_v1.png` | `cg_ending_healthy_retirement` | 1280x800 | no | `070c51d3acec` | PASS-A | 한강 보행·자전거 동선, 운동복, 허리 손·수건 손, 숨을 고르며 강을 보는 비렌즈 시선을 확인했다. |
| CG | `assets/cg/ending_instant_legend_v1.png` | `cg_ending_instant_legend` | 1280x800 | no | `438f4b8f1eaf` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_investment_master_v1.png` | `cg_ending_investment_master` | 1280x800 | no | `b671cbc0c278` | PASS-A | 노트와 노트북을 분리하고, 화면을 닫는 오른손·쉬는 왼손·기기를 보는 시선과 생활형 작업실을 확인했다. |
| CG | `assets/cg/ending_jaehyuk_way_v1.png` | `cg_ending_jaehyuk_way` | 1280x800 | no | `f974369bd4e4` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_jiyeon_man_v2.png` | `cg_ending_jiyeon_man` | 1280x800 | no | `2108aca4dd22` | PASS-A | 두 인물 모두 거울 안에만 한 번 등장하며 중복 몸·역반사 없음. |
| CG | `assets/cg/ending_late_call_v1.png` | `cg_ending_late_call` | 1280x800 | no | `48530a33df31` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_lonely_rich_v1.png` | `cg_ending_lonely_rich` | 1280x800 | no | `5720225db3d9` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_mental_break_v1.png` | `cg_ending_mental_break` | 1280x800 | no | `8a9bcb0baeb0` | PASS-A | 상담실 낮빛, 깍지 낀 두 손, 아래로 떨어진 민준 시선, 기록 중인 상담자 손과 빈 메모지를 확인했다. |
| CG | `assets/cg/ending_ordinary_life_v1.png` | `cg_ending_ordinary_life` | 1280x800 | no | `1cc083083901` | PASS-A | 비 오는 외곽 방, 한 그릇 라면, 내려놓기 전 휴대폰 손, 자기 방의 침대·창·조명 축을 확인했다. |
| CG | `assets/cg/ending_orthodox_hollow_v2.png` | `cg_ending_orthodox_hollow` | 1280x800 | no | `6560bc238400` | REPAIRED-A | 5개 언어 본문과 같은 38세. 검은 머리, 목과 양손, 닫힌 폴더, 뒤집힌 휴대폰과 창밖 시선을 대조했다. |
| CG | `assets/cg/ending_orthodox_pinnacle_v1.png` | `cg_ending_orthodox_pinnacle` | 1280x800 | no | `4961031e9136` | PASS-A | 민준과 후배의 얼굴·헤어·복식이 1초 안에 구분되고 시선은 후배→민준·민준→물잔으로 맞는다. |
| CG | `assets/cg/ending_political_fix_v1.png` | `cg_ending_political_fix` | 1280x800 | no | `4772ea079a08` | PASS-A | 의원 사무실 문턱, 닫힌 서류철 손, 복도 인물과 한강·여의도 방향, 비렌즈 시선을 확인했다. |
| CG | `assets/cg/ending_reputation_legend_v1.png` | `cg_ending_reputation_legend` | 1280x800 | no | `57eae11532c5` | PASS-A | 업계 행사에서 상대가 먼저 건네는 빈 명함, 상대→민준·민준→상대 시선과 구분되는 배경 인물을 확인했다. |
| CG | `assets/cg/ending_sangchul_reckoning_v1.png` | `cg_ending_sangchul_reckoning` | 1280x800 | no | `26d15506e66a` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_second_love_v1.png` | `cg_ending_second_love` | 1280x800 | no | `66f9d3dcbb3a` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_stable_success_v1.png` | `cg_ending_stable_success` | 1280x800 | no | `4d6293b7b4b6` | PASS-A | 38세 민준의 얼굴·양손·비렌즈 시선, 뒤집힌 휴대폰 1대, 비강남 소형 서울 집을 확인했다. |
| CG | `assets/cg/ending_startup_exit_v1.png` | `cg_ending_startup_exit` | 1280x800 | no | `bda90d752c8d` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/ending_unorthodox_legend_v1.png` | `cg_ending_unorthodox_legend` | 1280x800 | no | `978e2d3c0f95` | PASS-A | 출근 인파와 교차하는 진행축, 수첩을 잡은 손·메신저백 손, 젖은 횡단보도와 비렌즈 시선을 확인했다. |
| CG | `assets/cg/ending_with_daeun_v1.png` | `cg_ending_with_daeun` | 1280x800 | no | `21c36e45f590` | PASS-A | 라면/물 정확히 2인분, 상호 시선, 가까운 손, 작은 집의 존엄 통과. |
| CG | `assets/cg/ending_writer_v1.png` | `cg_ending_writer` | 1280x800 | no | `03d330c703d4` | PASS-A | 정본 고시원 구조, 원고 위 손, 작은 창을 보는 38세 민준, 책·봉투·휴대폰의 무문자 상태를 확인했다. |
| CG | `assets/cg/jaehyuk_reveal.png` | `cg_jaehyuk_reveal` | 1280x800 | no | `c6c31329850a` | PASS-B | 12/24 독립 에이전트 검수. 자료를 짚는 손, 두 물컵 안쪽과 커피 두 잔 바깥쪽 배치, 머리 위 여백. |
| CG | `assets/cg/y5_three_in_room_v2.png` | `cg_y5_three_in_room` | 1280x800 | no | `1cd4ec82fa41` | PASS-B | 12/24 독립 에이전트 검수. 왼쪽 상철, 가운데 재혁, 오른쪽 다은과 앞쪽 민준. 보증서와 손, 종이컵 네 개. |
| CG | `assets/cg/jiyeon_crash_day_v3.png` | `cg_jiyeon_crash` | 1280x800 | no | `a714c2c2bc7e` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/amusement_lost_child_daeun_v1.png` | `cg_romance_amusement_lost_child_daeun` | 1280x800 | no | `2bcf894fbedf` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/amusement_photo_strip_jiyeon_v1.png` | `cg_romance_amusement_photo_strip_jiyeon` | 1280x800 | no | `f77e4c758f9c` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/breakup_daeun_v1.png` | `cg_romance_breakup_daeun` | 1280x800 | no | `c0ab501e6bef` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/breakup_jiyeon_v1.png` | `cg_romance_breakup_jiyeon` | 1280x800 | no | `cb61e2c4c854` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/cherry_daeun.png` | `cg_romance_cherry_daeun` | 1280x800 | no | `4488bcb12fcf` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/cherry_jiyeon.png` | `cg_romance_cherry_jiyeon` | 1280x800 | no | `bad749c24970` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/fireworks_daeun.png` | `cg_romance_fireworks_daeun` | 1280x800 | no | `55a23dd2f660` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/fireworks_jiyeon.png` | `cg_romance_fireworks_jiyeon` | 1280x800 | no | `1354cbbac3cb` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/first_kiss_daeun.png` | `cg_romance_first_kiss_daeun` | 1280x800 | no | `18b029318d6c` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/first_kiss_jiyeon.png` | `cg_romance_first_kiss_jiyeon` | 1280x800 | no | `78e4b95de0c8` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/first_snow_daeun_v1.png` | `cg_romance_first_snow_daeun` | 1280x800 | no | `5857dc6151f0` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/first_snow_jiyeon_v1.png` | `cg_romance_first_snow_jiyeon` | 1280x800 | no | `d46927dc8c1e` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/hometown_night_bus_daeun_v1.png` | `cg_romance_hometown_night_bus_daeun` | 1280x800 | no | `de561a4ec23c` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/namsan_lock_daeun_v1.png` | `cg_romance_namsan_lock_daeun` | 1280x800 | no | `ca5967b07803` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/namsan_lock_jiyeon_v1.png` | `cg_romance_namsan_lock_jiyeon` | 1280x800 | no | `904008f0e271` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/narrow_room_jiyeon_v1.png` | `cg_romance_narrow_room_jiyeon` | 1280x800 | no | `9f2a8ea1e861` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/proposal_daeun_v1.png` | `cg_romance_proposal_daeun` | 1280x800 | no | `43dd3019f278` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/sea_daeun_v3.png` | `cg_romance_sea_daeun` | 1280x800 | no | `ab8f1fc8ff17` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/sea_jiyeon_v2.png` | `cg_romance_sea_jiyeon` | 1280x800 | no | `66255a056e3d` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/wedding_daeun_father_reaction_hyunsu_v1.png` | `cg_romance_wedding_daeun_father_reaction_hyunsu` | 1280x800 | no | `ef39c024821d` | REPAIRED-A | 부모가 신랑석 앞줄에 한 뼘 떨어져 앉고 어머니가 회청색 한복 위에 손수건을 쥔다. 재회한 현수는 한 줄 뒤에 앉는다. Codex 게임 화면 대조. Claude 원고·화풍 검토 대기. |
| CG | `assets/cg/romance/wedding_daeun_father_reaction_passed_hyunsu_v1.png` | `cg_romance_wedding_daeun_father_reaction_passed_hyunsu` | 1280x800 | no | `c6e1465d86a6` | REPAIRED-A | 아버지 예약석은 완전히 비어 있고 정본 얼굴과 통로 시선을 유지한 현수만 한 줄 뒤에 단독 착석한다. 대체 혼주·배우자·아이·영정이 없다. |
| CG | `assets/cg/romance/wedding_daeun_father_reaction_passed_v1.png` | `cg_romance_wedding_daeun_father_reaction_passed` | 1280x800 | no | `624d3649c593` | REPAIRED-A | 신랑석 앞줄 통로측 예약석이 완전히 비어 있으며 이름 있는 대체 하객·영정·유령 표현이 없다. |
| CG | `assets/cg/romance/wedding_daeun_father_reaction_v1.png` | `cg_romance_wedding_daeun_father_reaction` | 1280x800 | no | `68e37e4e6856` | REPAIRED-A | 부모가 신랑석 앞줄에 한 뼘 떨어져 앉고 어머니가 회청색 한복 위에 손수건을 쥔다. Codex 게임 화면 대조. Claude 원고·화풍 검토 대기. |
| CG | `assets/cg/romance/wedding_daeun_full_v1.png` | `cg_romance_wedding_daeun_full` | 1280x800 | no | `9f5802b4cdd7` | REPAIRED-A | 풀 패키지 커플 와이드. 식별 인물은 민준·다은뿐이며 긴 베일·비즈 드레스·상호 시선·꽃다발 손과 후입장 동선 통과. |
| CG | `assets/cg/romance/wedding_daeun_full_close_v1.png` | `cg_romance_wedding_daeun_full_close` | 1280x800 | no | `44cf880b8e84` | REPAIRED-A | 풀 패키지 커플 근접. 같은 얼굴·정장·드레스·베일, 자연스러운 눈맞춤과 해부학적 손, 낮은 대화창 안전 크롭 통과. |
| CG | `assets/cg/romance/wedding_daeun_mother_reaction_v1.png` | `cg_romance_wedding_daeun_mother_reaction` | 1280x800 | no | `e2565e08f7f7` | REPAIRED-A | 다은 어머니 단독 반응. 분홍 저고리·아이보리 동정·짙은 자주 치마의 혼주 한복, 무릎 위 두 손, 딸을 향한 비렌즈 시선 통과. |
| CG | `assets/cg/romance/wedding_daeun_small_v2.png` | `cg_romance_wedding_daeun_small` | 1280x800 | no | `9ab8ff3097e9` | REPAIRED-A | 소형식 와이드. 기존 얼굴 앵커·근접 컷 대조 독립 에이전트 판정: 얼굴·시선·손·소형 홀·대사 안전영역 통과. 이전 v1 `1ca0ee918da7`은 보존, 사람 판정과는 별도. |
| CG | `assets/cg/romance/wedding_daeun_small_close_v1.png` | `cg_romance_wedding_daeun_small_close` | 1280x800 | no | `6f7858061cf4` | REPAIRED-A | 소형식 커플 근접. 정본 얼굴·머리핀·성인 체형·민준과의 눈맞춤·양손 꽃다발과 안전 크롭 통과. |
| CG | `assets/cg/romance/wedding_gap_jiyeon_v1.png` | `cg_romance_wedding_gap_jiyeon` | 1280x800 | no | `62dc408b02a7` | REPAIRED-A | 예식장 세 버전 실화면 대조. 지연 머리 약 80px, 정수리부터 테이블까지 약 3.6배. 어깨선·민준·한 회장·이름표 유지. |
| CG | `assets/cg/romance/wedding_morning_daeun_v1.png` | `cg_romance_wedding_morning_daeun` | 1280x800 | no | `2ef8ad7e7552` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/romance/wedding_morning_jiyeon_v1.png` | `cg_romance_wedding_morning_jiyeon` | 1280x800 | no | `a6407b70c350` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/seollal_sebae_family_v1.png` | `cg_seollal_sebae_family` | 1280x800 | no | `35aa01cae632` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/start.png` | `cg_start` | 1280x720 | no | `ad731564a6fe` | PASS-A | 원본 프레임의 손·눈·시선·동작·소품·안전 크롭 확인. |
| CG | `assets/cg/story/final_week_phone_dark_v1.png` | `cg_final_week_phone_dark` | 1280x800 | no | `303e5d3959dc` | PASS-B | 독립 에이전트: 소등 완결문 뒤 dark, KO/EN 실제 viewport3컷·두 크기에서 휴대폰/연결부/대화창 크롭 대조. 시간축 무깜빡임·실청취·4K·사람 판정 아님. |
| CG | `assets/cg/story/final_week_phone_green_v1.png` | `cg_final_week_phone_green` | 1280x800 | no | `ae90ac705dae` | PASS-B | 초록등 완결문 뒤 green, 실제 viewport5컷(Black1) 대조. Black은 회녹색 점등으로 약해짐. 두 원화의 픽셀동일·시간축 무깜빡임·실청취·사람 판정 아님. |
| CG | `assets/cg/story/knee_witness_v1.png` | `cg_story_knee_witness` | 1280x800 | no | `26af46f0846e` | REPAIRED-A | 문틈, 무릎·작업복, 붉은 보증서 도장·채권자 휴대폰. 같은 구도에서 장판·벽지의 붉은 기운을 줄인 원화를 Codex가 화면 대조. |
| CG | `assets/cg/story/knee_palm_v1.png` | `cg_story_knee_palm` | 1280x800 | no | `f9e3673634eb` | REPAIRED-A | 같은 문틈과 인물, 바닥에 닿은 손바닥과 채권자의 종이. |
| CG | `assets/cg/story/knee_help_v1.png` | `cg_story_knee_help` | 1280x800 | no | `795269bf289f` | REPAIRED-A | 붙잡은 팔꿈치와 57세 아버지가 민준을 올려다보는 결과만. |
| Portrait | `assets/characters/main_character_cold_snap.png` | `player_cold_snap` | 512x768 | yes | `901d65c00414` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/main_character_corporate.png` | `player_corporate`, `player_suit` | 512x768 | yes | `8a30f925f3c5` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/main_character_determined.png` | `player_determined`, `player_moral_black` | 512x768 | yes | `efc1a01995e8` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/main_character_first_bill_decision.png` | `player_first_bill_decision` | 512x768 | yes | `faaaf17c4046` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/main_character_happy.png` | `player_happy`, `player_moral_white` | 512x768 | yes | `2953bf83caed` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/main_character_heatwave.png` | `player_heatwave` | 512x768 | yes | `9b84aedea6eb` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/main_character_monsoon.png` | `player_monsoon` | 512x768 | yes | `fe08b2394c5e` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/main_character_neutral_goshiwon.png` | `player_moral_gray`, `player_normal`, `player_offduty_neutral` | 512x768 | yes | `7f447ff4b973` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/main_character_office.png` | `player_office` | 512x768 | yes | `0eec42964b0d` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/main_character_part_time.png` | `player_part_time` | 512x768 | yes | `8a20f168ed90` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/main_character_shocked.png` | `player_shocked` | 512x768 | yes | `ffefc1216c98` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/main_character_tired.png` | `player_hollow`, `player_sad`, `player_tired` | 512x768 | yes | `6094f3e78d58` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/main_character_unemployed.png` | `player_romance_casual`, `player_unemployed` | 512x768 | yes | `4ad27d9b23fd` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_boss.png` | `sangchul_normal` | 512x768 | yes | `33348d66a94c` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_cafe_broker_kim.png` | `cafe_broker_kim` | 512x768 | yes | `68ffd6b2068c` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_cafe_investor.png` | `cafe_investor` | 512x768 | yes | `e1da7d0bfb81` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_close_friend.png` | `hyunsu`, `hyunsu_normal` | 512x768 | yes | `9bcef117393e` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_amusement.png` | `daeun_amusement` | 512x768 | yes | `e3aa8ca6922b` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_cherry.png` | `daeun_cherry` | 512x768 | yes | `b2ba0a209f30` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_fireworks.png` | `daeun_fireworks` | 512x768 | yes | `6c361beddc48` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_first_snow.png` | `daeun_first_snow` | 512x768 | yes | `7bbf4fa470a2` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_hometown_warm.png` | `daeun_hometown_warm` | 512x768 | yes | `94795d54ea43` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_hometown_worried.png` | `daeun_hometown_worried` | 512x768 | yes | `635ba1882608` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_namsan.png` | `daeun_namsan` | 512x768 | yes | `bfac0b7f75b0` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_proposal.png` | `daeun_proposal` | 512x768 | yes | `b6a9563b240b` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_sad.png` | `daeun_sad` | 512x768 | yes | `156a2ecfa25f` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_sea_v2.png` | `daeun_sea` | 512x768 | yes | `ca33b0f7a63b` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_daeun_smile.png` | `daeun_smile` | 512x768 | yes | `84c628e1a982` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_wedding_night.png` | `daeun_wedding_night` | 512x768 | yes | `311a9a02444a` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_father.png` | `father_normal`, `father_proud` | 512x768 | yes | `681cf81a52f6` | REPAIRED-A | 에이전트 검수. 작업복 양팔의 외곽 복원. 서울역·식당에서 소매와 허리선 확인. |
| Portrait | `assets/characters/npc_father_past.png` | `father_past` | 512x768 | yes | `07f2ea3cd19e` | PASS-B | 2020년 57세 상태. 현재 63세 정본과 얼굴·작업복을 유지하고 흰머리·깊은 주름만 줄였으며, 채무 굴욕 장면의 하향 시선과 투명 가장자리를 원본 및 실제 화면에서 확인. |
| Portrait | `assets/characters/npc_father_home.png` | `father_home` | 512x768 | yes | `4293759b1355` | PASS-B | 정본 얼굴·세대감 있는 생활복·정상 피부색·불투명 내부와 투명 가장자리 확인. |
| Portrait | `assets/characters/npc_father_home_weak.png` | `father_home_weak` | 512x768 | yes | `acb090dd4689` | PASS-B | 동일 생활복·쇠약 연기·정상 피부색·녹색 가장자리 제거 확인. |
| Portrait | `assets/characters/npc_father_hospitalized.png` | `father_hospitalized` | 512x768 | yes | `558cfd71b022` | PASS-B | 정본 얼굴·청회색 환자복·병동 전용 의상·투명 분리 확인. |
| Portrait | `assets/characters/npc_father_weak.png` | `father_weak` | 512x768 | yes | `a90451dde6bc` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_goshiwon_owner.png` | `goshiwon_owner` | 512x768 | yes | `0c8657261a92` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_housing_counselor.png` | `housing_counselor` | 1023x1537 | yes | `47fa4926baa1` | PASS-B | 49세 주민센터 주거복지 상담사, 남색 카디건·무지 명찰·종이·펜·두 손·차분한 시선·투명 가장자리와 KO 960x600/EN 1280x800 게임 크롭 확인. |
| Portrait | `assets/characters/npc_hyunsu_accounting.png` | `hyunsu_accounting` | 512x768 | yes | `f7e8db534c04` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_hyunsu_civil_service.png` | `hyunsu_civil_service` | 512x768 | yes | `f065573d0092` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jaehyuk.png` | `jaehyuk_charisma`, `jaehyuk_cornered`, `jaehyuk_friendly` | 1024x1536 | yes | `4d6be0673e25` | PASS-B | 12/24 독립 에이전트 검수. 카페에서 웃는 표정과 갈색 셔츠의 양쪽 소매. |
| Portrait | `assets/characters/npc_jaehyuk_shadow.png` | `jaehyuk_shadow` | 1024x1536 | yes | `a9bf09e3cdc9` | PASS-B | 12/24 독립 에이전트 검수. 시선을 돌린 표정과 갈색 셔츠. |
| Portrait | `assets/characters/npc_jiyeon_amusement.png` | `jiyeon_amusement` | 512x768 | yes | `c4b783d88992` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_cherry.png` | `jiyeon_cherry` | 512x768 | yes | `257625b00998` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_cold.png` | `jiyeon_cold` | 512x768 | yes | `55aee896a744` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_fireworks.png` | `jiyeon_fireworks` | 512x768 | yes | `fbd1a99d07ae` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_first_snow.png` | `jiyeon_first_snow` | 512x768 | yes | `cc52884a6d99` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_namsan.png` | `jiyeon_namsan` | 512x768 | yes | `a43d2d0a31ee` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_narrow_door.png` | `jiyeon_narrow_door` | 512x768 | yes | `29c7b2e96459` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_narrow_room.png` | `jiyeon_narrow_room` | 512x768 | yes | `017cf4b1161d` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_sea_v2.png` | `jiyeon_sea` | 512x768 | yes | `9543a813ef2b` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_warm.png` | `jiyeon_warm` | 512x768 | yes | `9d09b4c52ccc` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_jiyeon_wedding_night.png` | `jiyeon_wedding_night` | 512x768 | yes | `befbef49d00a` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_mentor.png` | `jiyeon_normal` | 512x768 | yes | `d0b0fd4c0956` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/jiyeon_offer_umbrella.png` | `jiyeon_offer_umbrella` | 768x1024 | yes | `0d1a85aa1270` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_minseo.png` | `minseo`, `minseo_normal` | 512x768 | yes | `3f402386bae0` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_mother.png` | `mother` | 512x768 | yes | `c84b6204b4b9` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_romantic_interest.png` | `daeun_normal` | 512x768 | yes | `365240e125ae` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_sangchul_serious.png` | `sangchul_serious` | 512x768 | yes | `6cd4c705e3c1` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_seongjun.png` | `seongjun` | 512x768 | yes | `2cab47234ec6` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_team_lead.png` | `boss` | 512x768 | yes | `2abc6ffd61c2` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/npc_tip_seller.png` | `tip_seller` | 512x768 | yes | `761d08cf8b2a` | PASS-B | 투명 분리·얼굴 정체성·의상 실루엣 확인. |
| Portrait | `assets/characters/main_character_corporate_y3.png` | `player_corporate_y3` | 1024x1536 | yes | `2c761639e5b0` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_corporate_y5.png` | `player_corporate_y5` | 1024x1536 | yes | `187df4b20d88` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_office_y3.png` | `player_office_y3` | 1024x1536 | yes | `dc10d9a2e138` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_office_y5.png` | `player_office_y5` | 1024x1536 | yes | `3910103ad76e` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_part_time_y3.png` | `player_part_time_y3` | 1024x1536 | yes | `abb15611dc4b` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_part_time_y5.png` | `player_part_time_y5` | 1024x1536 | yes | `ba04b34fde3d` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_tired_y3.png` | `player_tired_y3` | 1024x1536 | yes | `224f05627a5c` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_tired_y5.png` | `player_tired_y5` | 1024x1536 | yes | `666246b719df` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_unemployed_y3.png` | `player_unemployed_y3` | 1024x1536 | yes | `5ca977828b5d` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/main_character_unemployed_y5.png` | `player_unemployed_y5` | 1024x1536 | yes | `526a07cb84c8` | PASS-B | Codex · 민준 33세 기준 눈매·코·턱, 어깨선, 왼쪽으로 기운 고개와 머리·눈가·면도 흔적, 투명 경계 비교. |
| Portrait | `assets/characters/npc_daeun_normal_y3.png` | `daeun_normal_y3` | 1024x1536 | yes | `01447b5d9e4d` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_normal_y5.png` | `daeun_normal_y5` | 1024x1536 | yes | `4df00c45fc76` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_sad_y3.png` | `daeun_sad_y3` | 1024x1536 | yes | `20b609e2512e` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_sad_y5.png` | `daeun_sad_y5` | 1024x1536 | yes | `6247fae4df80` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_smile_y3.png` | `daeun_smile_y3` | 1024x1536 | yes | `b598b0a296d2` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_smile_y5.png` | `daeun_smile_y5` | 1024x1536 | yes | `64319e1198b4` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_father_home_y3.png` | `father_home_y3` | 1024x1536 | yes | `88192f37088c` | PASS-B | 아버지 얼굴·세대감 있는 생활복·중간 연차 노화와 투명 가장자리 확인. |
| Portrait | `assets/characters/npc_father_home_y5.png` | `father_home_y5` | 1024x1536 | yes | `5c1d65242400` | PASS-B | 아버지 얼굴·세대감 있는 생활복·최종 연차 노화와 투명 가장자리 확인. |
| Portrait | `assets/characters/npc_hyunsu_normal_y3.png` | `hyunsu_normal_y3` | 1024x1536 | yes | `26afe50c8c60` | PASS-B | 현수 둥근 안경·통통한 체형·올리브/버건디 실루엣과 중간 연차 확인. |
| Portrait | `assets/characters/npc_hyunsu_normal_y5.png` | `hyunsu_normal_y5` | 1024x1536 | yes | `25eb07f7209d` | PASS-B | 현수 둥근 안경·통통한 체형·올리브/버건디 실루엣과 최종 연차 확인. |
| Portrait | `assets/characters/npc_jaehyuk_normal_y3.png` | `jaehyuk_normal_y3` | 1024x1536 | yes | `cb1f3aa86b1a` | PASS-B | 12/24 독립 에이전트 검수. 회색 정장과 흰 셔츠, 양쪽 보조개와 이마. |
| Portrait | `assets/characters/npc_jaehyuk_normal_y5.png` | `jaehyuk_normal_y5` | 1024x1536 | yes | `04e62f6d9832` | PASS-B | 12/24 독립 에이전트 검수. 입을 다문 웃음, 넓은 턱과 회의실 점퍼. |
| Portrait | `assets/characters/npc_jaehyuk_shadow_y3.png` | `jaehyuk_shadow_y3` | 1024x1536 | yes | `7554ba9c1e72` | PASS-B | 12/24 독립 에이전트 검수. 눈썹과 입의 긴장, 회색 소매와 어깨선. |
| Portrait | `assets/characters/npc_jaehyuk_shadow_y5.png` | `jaehyuk_shadow_y5` | 1024x1536 | yes | `e9635e43c332` | PASS-B | 12/24 독립 에이전트 검수. 짧은 머리, 이마와 눈썹의 긴장, 점퍼와 옅은 회색 티. |
| Portrait | `assets/characters/npc_jiyeon_cold_y3.png` | `jiyeon_cold_y3` | 1024x1536 | yes | `3cc09f6e047b` | PASS-B | 지연 긴 흑발·고급 재단·차가운 표정의 중간 연차와 게임 크롭 확인. |
| Portrait | `assets/characters/npc_jiyeon_cold_y5.png` | `jiyeon_cold_y5` | 1024x1536 | yes | `3726690585c6` | PASS-B | 지연 긴 흑발·고급 재단·차가운 표정의 최종 연차와 게임 크롭 확인. |
| Portrait | `assets/characters/npc_jiyeon_normal_y3.png` | `jiyeon_normal_y3` | 1024x1536 | yes | `21233649eba4` | PASS-B | 지연 얼굴·긴 웨이브·중간 연차의 위험한 침착과 투명 가장자리 확인. |
| Portrait | `assets/characters/npc_jiyeon_normal_y5.png` | `jiyeon_normal_y5` | 1024x1536 | yes | `a3ba834aa091` | PASS-B | 지연 얼굴·긴 웨이브·최종 연차의 위험한 침착과 투명 가장자리 확인. |
| Portrait | `assets/characters/npc_jiyeon_warm_y3.png` | `jiyeon_warm_y3` | 1024x1536 | yes | `d1fef67da360` | PASS-B | 지연 정체성·절제된 온기·중간 연차 표정과 게임 크롭 확인. |
| Portrait | `assets/characters/npc_jiyeon_warm_y5.png` | `jiyeon_warm_y5` | 1024x1536 | yes | `d2c0789ba714` | PASS-B | 지연 정체성·절제된 온기·최종 연차 표정과 게임 크롭 확인. |
| Portrait | `assets/characters/npc_sangchul_normal_y3.png` | `sangchul_normal_y3` | 1024x1536 | yes | `d9f1ef735095` | PASS-B | 상철 백발 섞인 머리·중년 체형·중간 연차 자세와 재혁 비유사성 확인. |
| Portrait | `assets/characters/npc_sangchul_normal_y5.png` | `sangchul_normal_y5` | 1024x1536 | yes | `2cb1362297c9` | PASS-B | 상철 백발 섞인 머리·중년 체형·최종 연차 자세와 재혁 비유사성 확인. |
| Portrait | `assets/characters/npc_sangchul_serious_y3.png` | `sangchul_serious_y3` | 1024x1536 | yes | `8b4ab6c5c733` | PASS-B | 상철 정체성·무거운 표정·중간 연차와 게임 크롭 확인. |
| Portrait | `assets/characters/npc_sangchul_serious_y5.png` | `sangchul_serious_y5` | 1024x1536 | yes | `9b64b5dc1a69` | PASS-B | 상철 정체성·무거운 표정·최종 연차와 게임 크롭 확인. |
| Background | `assets/backgrounds/amusement_park_parade_day.png` | `amusement_park_parade` | 1280x800 | no | `d7077312283e` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/amusement_photo_booth_evening.png` | `amusement_photo_booth` | 1280x800 | no | `b343c106c888` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/amusement_roller_coaster_day.png` | `amusement_roller_coaster` | 1280x800 | no | `9629d6993f4b` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/aruba_delivery_street.png` | `aruba_delivery` | 1280x800 | no | `82f9531e9aff` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/burnout_hospital_room.png` | `burnout` | 1280x800 | no | `958398df156a` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/cafe_seoul.png` | `cafe` | 1280x800 | no | `a8e34c6e5f11` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/sangchul_cafe_stairs_v2.png` | `sangchul_cafe_stairs` | 1584x990 | no | `71062bf8de8c` | PASS-B | W132 신고 갈래 하강만; 아래참 바닥과 오른쪽 성인 폭 통로가 대사판 위에서 이어짐. v1 보존. |
| Background | `assets/backgrounds/bank_exterior_wet_day.png` | `bank_exterior_wet_day` | 1280x800 | no | `b70a3f1bc6d0` | PASS-B | 원화 검수: 동일한 창구와 유리 출입문, 겨울 가로수·젖은 보도·유리에 남은 물방울. 활동 중인 비를 나타내는 빗줄기·인물·문자 없음. P1 마스터 아님. |
| Background | `assets/backgrounds/bank_loan_counter_day.png` | `bank_loan_counter_day` | 1280x800 | no | `a8ed4f63e44f` | PASS-B | M14 무표기 상담 창구 하나와 직원 쪽 프린터. 날씨·인물 선취 없음. P1 마스터 아님. |
| Background | `assets/backgrounds/bank_loan_exit_day.png` | `bank_loan_exit_day` | 1280x800 | no | `0169edd24ee5` | PASS-B | 마지막 결과에서 은행을 등지고 보는 건조한 겨울 거리. 글자·인물·낙우 없음. P1 마스터 아님. |
| Background | `assets/backgrounds/bank_service_counter_rainy_day.png` | `bank_service_counter_rainy_day` | 1280x800 | no | `6013624b5aa9` | PASS-B | 독립 원화 검수: 2월 앙상한 가로수와 유리 너머의 비, 건조한 은행 실내·고객 동선·창구 두 곳·무표기 단말·하단 안전 크롭. 인물·거래 물품 없음. P1 마스터 아님. |
| Background | `assets/backgrounds/casino_interior.png` | `casino` | 1280x800 | no | `b8a8b18fa8fc` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/changwon_hospital_room_empty.png` | `changwon_hospital_room_empty` | 1280x800 | no | `2f6125ab80ed` | PASS-B | 아버지 별세 뒤 비워진 병상·정돈된 시트·IV 스탠드·창원 야경, 인물·시신·문자·로고 없음 확인. |
| Background | `assets/backgrounds/cherry_blossom_path.png` | `cherry_blossom_path` | 1672x941 | no | `a721f10fb5a7` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/chuseok_highway.png` | `chuseok_highway` | 1672x941 | no | `4ac567c34bdb` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/demo_presence/community_center.jpg` | `community_center` | 1280x800 | no | `2eb5c0ac0eab` | PASS-B | Claude 844 원화 5절 채택. 현장·창·전경을 원본에서 대조했다. |
| Background | `assets/backgrounds/company_dinner_restaurant.png` | `company_dinner_restaurant` | 1672x941 | no | `9471dbec617d` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/concert_hall_night.png` | `concert_hall_night` | 1280x800 | no | `880d4b341eed` | PASS-B | 야간 콘서트 홀·무대/좌석/통로 원근, 식별 불가능한 관객/공연자 질감, 무상표·무문자와 하단 안전 크롭 확인. P1 마스터 아님. |
| Background | `assets/backgrounds/convenience_store_exterior_first_snow.png` | `convenience_first_snow_exterior` | 1280x800 | no | `40bff4511687` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/convenience_store_night_v2.png` | `convenience_night`, `convenience_store` | 1280x800 | no | `b0d81368510f` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/convenience_rear_comparison_v1.png` | `convenience_rear_comparison` | 1584x990 | no | `c1023b6f7ff3` | PASS-B | W224 뒤편 작은 탁자에 비교본 한 부. 인물·점내 동선·날씨·읽히는 문서 없음. |
| Background | `assets/backgrounds/convenience_rear_table_clear_v1.png` | `convenience_rear_table_clear` | 1584x990 | no | `0cde758a60c3` | PASS-B | W224 같은 구도, 비교본을 넣은 뒤 두 갈래 공통의 빈 테이블. |
| Background | `assets/backgrounds/daeun_mother_home_dining_summer.png` | `daeun_mother_home_dining` | 1280x800 | no | `e7e916f7292f` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/daeun_newlywed_home_night.png` | `daeun_newlywed_home` | 1280x800 | no | `92fd4356827a` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/convenience_store_night_dry_v1.png` | `convenience_night_dry` | 1586x992 | no | `f95a01deb0b5` | PASS-B | 독립 원화: 냉장고·통로·계산대·문 배치 유지, 외부 빗방울/광택 없음, 인물·읽히는 상표 없음. |
| Background | `assets/backgrounds/demo_presence/dad_house.jpg` | `dad_house` | 1280x800 | no | `7ed06e53c4fc` | PASS-B | Claude 844 원화 5절 채택. 현장·창·전경을 원본에서 대조했다. |
| Background | `assets/backgrounds/family_soup_restaurant_w167_v1.png` | `family_soup_restaurant_w167` | 1584x990 | no | `0c9307fcbbb2` | PASS-B | W167 입장만, 예약 인원·메뉴·식사 시점을 정하지 않은 식당과 동선. 실화면 별도. |
| Background | `assets/backgrounds/changwon_family_stairwell_v1.png` | `changwon_family_stairwell` | 1280x800 | no | `f9df2d92fa5e` | PASS-B | 무인·실내 건조한 창원 계단. 등 돌린 뒤의 주관 시점만. |
| Background | `assets/backgrounds/fine_dust_sky.png` | `fine_dust_sky` | 1672x941 | no | `760852144b1a` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/gangnam_apartment.png` | `gangnam_apartment` | 1280x800 | no | `8457faa568e9` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/gangnam_day.png` | `gangnam_day` | 1280x800 | no | `602f13f63566` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/first_savings_bank_overview_v1.png` | `first_savings_bank_overview` | 1584x990 | no | `ad6fc6c7aac9` | PASS-B | 본편 첫 저축 도입과 선택만. 손 하나·휴대폰 하나·추상 내역, 금액과 매수 결과 없음. |
| Background | `assets/backgrounds/finale_cafe_rear_papers_v1.png` | `finale_cafe_rear_papers` | 1584x990 | no | `82c55b547814` | PASS-B | 카페 안쪽 작은 탁자·맞은편 빈 의자·구분된 종이 두 묶음. 비·창·사람·접수 결과 없음. |
| Background | `assets/backgrounds/finale_intake_blue_pen_v1.png` | `finale_intake_blue_pen` | 1584x990 | no | `0086fa291712` | PASS-B | 접수 창구의 파란 펜과 고정 쇠줄. 작은 화면 선택 창과 겹친 첫 구도에서 펜·쇠줄을 위로 올림. 인물·날인·제출한 서류·읽히는 표식 없음. |
| Background | `assets/backgrounds/finale_notice_desk_v1.png` | `finale_notice_desk` | 1584x990 | no | `4aae01bafb3a` | PASS-B | W235 현재 자료 문단만. 휴대폰과 서로 떨어진 종이, 읽히는 내용·확정된 발신 없음. |
| Background | `assets/backgrounds/gangnam_boulevard_final_notebook_v1.png` | `gangnam_boulevard_final_notebook` | 1584x990 | no | `27af649b5241` | PASS-B | 독립 원화와 5언어 실제 창: 마른 대로 밤·수첩·손·별지, 읽히는 글자와 말해지지 않은 물건 없음. |
| Background | `assets/backgrounds/demo_presence/gangnam_night.jpg` | `gangnam_night` | 1280x800 | no | `8b685ba44111` | PASS-B | Claude 답변 10 승인. 마른 차도·보도를 검수했다. |
| Background | `assets/backgrounds/gangnam_station_exit.png` | `gangnam_station` | 1280x800 | no | `76b8b9f30054` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/gangnam_boulevard_winter_dusk.png` | `gangnam_boulevard_winter_dusk` | 1280x800 | no | `a296f76ccf6c` | PASS-B | 마른 저녁 대로·보행 동선과 횡단보도, 비·눈·문자·거래 없음. P1 마스터 아님. |
| Background | `assets/backgrounds/goshiwon_hallway.png` | `goshiwon_hallway` | 3840x2400 | no | `bc2192e633c4` | REPAIRED-A | 전체 프레임 3x 마스터. 배전함·문틀·중앙 원근·바닥 반사·신발 선반 100% A/B와 타일 이음새 없음 확인. |
| Background | `assets/backgrounds/goshiwon_room.png` | `goshiwon`, `goshiwon_room` | 1280x800 | no | `afd4fe596c85` | PASS-B | Claude §21 승인. §23 RC에 고시원 스탠드 아래 같은 실제본 수첩을 반영. |
| Background | `assets/backgrounds/hyunsu_exam_room_v2.png` | `hyunsu_exam_room` | 1584x990 | no | `13b60f15ac90` | PASS-B | M07 같은 고시원 문틀·재질. 현수의 작은 책상·스툴, 바닥의 실제 비율 문제집. 인물·캔·읽히는 시험지 없음. |
| Background | `assets/backgrounds/goshiwon_moveout_wet_street_v1.png` | `goshiwon_moveout_wet_street` | 1584x990 | no | `ae7b95b3dd9d` | PASS-B | M08 현관을 나온 첫 갈래 전용. 기존 외벽 재질과 젖은 아스팔트, 내리는 비·사람·주소 없음. |
| Background | `assets/backgrounds/goshiwon_shared_kitchen.png` | `goshiwon_shared_kitchen` | 1280x800 | no | `b166a892e8c8` | PASS-B | 같은 건물 재질, 싱크대·2구 조리기·건조대·선반·공용 냉장고 동선, 무인·무문자, 현수 우측 초상과 하단 대화창 실제 합성 확인. |
| Background | `assets/backgrounds/goshiwon_shared_washbasin_v1.png` | `goshiwon_shared_washbasin` | 1584x990 | no | `52e30cbb8e5e` | PASS-B | M07 선택1 세면 구간만. 같은 고시원 문틀과 타일, 성인 높이 도기 세면대와 물줄기, 거울 속 인물·주방·날씨 없음. |
| Background | `assets/backgrounds/gym_interior.png` | `exercise`, `gym` | 1280x800 | no | `0a35a04d00b8` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/hagwon_street.png` | `hagwon_street` | 1672x941 | no | `e3700c446b37` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/seoul_trip_map.png` | `trip_map` | 1586x992 | no | `3443524cbe4a` | PASS-B | 12/14 비저자 에이전트 · 강·도로와 네 지명의 대비, 선택 표시. 이동용 약도. |
| Background | `assets/backgrounds/seoul_trip_myeongdong.png` | `trip_myeongdong` | 1586x992 | no | `bac08563dc0a` | PASS-B | 12/14 비저자 에이전트 · 노점·군중의 원근과 반사광. 남산타워와 음식은 오른쪽에 있다. |
| Background | `assets/backgrounds/seoul_trip_seongsu.png` | `trip_seongsu` | 1586x992 | no | `f59000d059d3` | PASS-B | 12/14 비저자 에이전트 · 벽돌·가죽 진열장·골목의 원근과 석양. |
| Background | `assets/backgrounds/seoul_subway_transfer_passage_v1.png` | `seoul_subway_transfer_passage` | 1584x990 | no | `cf2ff1c14e0d` | PASS-B | W57 환승 통로. 성인 눈높이, 비켜설 벽 쪽 공간, 원경 통행인 3명. 객차·개찰구·역명·주연 없음. |
| Background | `assets/backgrounds/seoul_subway_commuters_w57_v1.png` | `seoul_subway_commuters_w57` | 1584x990 | no | `5f2051da41be` | PASS-B | W57 승차 이후와 W161의 달리는 객차. 닫힌 열차, 기존 좌석·손잡이, 익명 통근객. |
| Background | `assets/backgrounds/seoul_subway_stopped_w161_v1.png` | `seoul_subway_stopped_w161` | 1584x990 | no | `8e5d2b80ffc8` | PASS-B | W161 정차 두 위치만. 같은 승객·객실, 진입 가능한 열린 문과 노란 점자블록. 독립 원화 검수; 실화면 별도. |
| Background | `assets/backgrounds/seoul_subway_platform_bench_w161_v1.png` | `seoul_subway_platform_bench_w161` | 1584x990 | no | `b6d8effd990a` | PASS-B | W161 하차·예약 갈래만. 같은 역 타일·점자블록, 통행을 막지 않는 역용 금속 벤치. 독립 원화 검수; 실화면 별도. |
| Background | `assets/backgrounds/seoul_station_convenience_w161_v1.png` | `seoul_station_convenience_w161` | 1584x990 | no | `1bd338b8228b` | PASS-B | W161 역 안 커피 문단. 소형 매점과 이어지는 역사 동선, 그림 속 대화창·인물·구입 행동 없음. 실화면 별도. |
| Background | `assets/backgrounds/convenience_delivery_cart_evening.png` | `convenience_delivery_cart` | 1586x992 | no | `87b037bfccec` | PASS-B | Codex가 960×600 제품 화면을 검수했다. 39주 납품과 48주 회고에서 앞쪽 손수레와 음료 상자, 뒤쪽 계단과 서비스 문이 구별된다. |
| Background | `assets/backgrounds/convenience_store_night_steps_v1.png` | `convenience_night_steps` | 1584x990 | no | `55b4c85cba0e` | PASS-B | W69 첫 결과만. 마른 밤, 대화창에 가리지 않는 낮은 계단과 기존 실내 구조. |
| Background | `assets/backgrounds/seoul_bus_terminal_departure_v1.png` | `seoul_bus_terminal_departure` | 1584x990 | no | `ad5182c25b97` | PASS-B | W82 승차 뒤 닫힌 버스 문, 창 너머 손 하나, 기존 터미널 구조. |
| Background | `assets/backgrounds/changwon_station_arrival_gate_v1.png` | `changwon_station_arrival_gate` | 1584x990 | no | `a0254f1e490a` | PASS-B | W57 창원 방문의 실제 도착 문장부터. 공용 대합실 쪽 검표대, 아버지 초상은 분리. |
| Background | `assets/backgrounds/changwon_home_medication_table_v1.png` | `changwon_home_medication_table` | 1584x990 | no | `2eb77acc0df8` | PASS-B | W57 창원 집 식탁. 기존 집 가구·현관, 실제 크기의 약봉투와 물컵, 하단 대화창 회피. |
| Background | `assets/backgrounds/hangang_riverside_walk.png` | `hangang_riverside` | 1280x800 | no | `e183a744fa21` | PASS-B | 강물·하늘의 청색을 낮추고 벤치·다리·가로등 위치와 노출을 Codex가 전후 대조. |
| Background | `assets/backgrounds/hanjeongsik_restaurant_day.png` | `hanjeongsik_restaurant_day` | 1280x800 | no | `d10ef79ed318` | PASS-B | 토요일 12:30 낮빛·한정식 2인석·절제된 선행 반찬·식당 통로, 무그릴·무고기·무완식 흔적·무인·무문자 확인. P1 마스터 아님. |
| Background | `assets/backgrounds/heatwave_city.png` | `heatwave_city` | 1672x941 | no | `f1bd780a20d9` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/holdem_club_interior.png` | `holdem_club` | 1280x800 | no | `88906def8eb0` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/hometown_train_station.png` | `hometown_train_station` | 1280x800 | no | `23055ac86c5b` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/hotel_lounge_day.png` | `hotel_lounge_day` | 1584x990 | no | `859461ece33e` | PASS-B | 12/24 독립 에이전트 검수. 창가 2인석, 가로수, 택시, 커피·물컵 두 쌍. 송금 근접에서도 잔과 서류 크기 확인. |
| Background | `assets/backgrounds/hotel_lounge_night.png` | `hotel_lounge_night` | 1584x990 | no | `4919d36af286` | PASS-B | 밤 8시 37분의 보관 원고용. 낮 제안과 분리. |
| Background | `assets/backgrounds/hospital_clinic.png` | `hospital_clinic` | 1280x800 | no | `b3bf477bde01` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/hospital_clinic_day.png` | `hospital_clinic_day` | 1280x800 | no | `250f9aee9639` | PASS-B | 금요일 오전 9:20 서울 동네 외래 진료실, 책상·환자 의자·진찰대·커튼·진단기기와 무인·무문자·비입원실 확인. P1 마스터 아님. |
| Background | `assets/backgrounds/hospital_outpatient_cashier_w161_v1.png` | `hospital_outpatient_cashier_w161` | 1584x990 | no | `b34faf05ebea` | PASS-B | W161 진료 선택 마무리 한 문단. 기존 외래 재질의 낮은 수납대·빈 트레이·통행 가능한 짧은 복도. 독립 원화 검수; 실화면 별도. |
| Background | `assets/backgrounds/hospital_night_intake_w164_v1.png` | `hospital_night_intake_w164` | 1584x990 | no | `451e566daecc` | PASS-B | W164 다은 동반 도착 이후. 접수대와 닫힌 진료실 문 옆 대기석, 밤·무인·무문자. 실화면 별도. |
| Background | `assets/backgrounds/hospital_corridor.png` | `hospital` | 1280x800 | no | `093c49491ff5` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/investment_meeting.png` | `meeting_night` | 1280x800 | no | `be5850434ab5` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/investment_phone.png` | `investment`, `investment_phone`, `trading` | 1587x991 | no | `e7f47ef7786e` | PASS-B | Codex · 민준의 왼손·검은 소매와 기기 상하 턱·수화기·단자를 첫 통장 장면과 대조. |
| Background | `assets/backgrounds/jeongseon_casino_entrance.png` | `jeongseon_casino_entrance` | 1280x800 | no | `f6f89679781e` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/jeongseon_casino_exterior.png` | `jeongseon_casino_exterior` | 1280x800 | no | `9a75a100f407` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/jiyeon_newlywed_home_night.png` | `jiyeon_newlywed_home` | 1280x800 | no | `12d80a5fd425` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/jiyeon_sedan_first_snow_interior.png` | `jiyeon_sedan_first_snow` | 1280x800 | no | `7c94031a0536` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/jiyeon_sedan_night_interior.png` | `jiyeon_sedan_night` | 1586x992 | no | `e8ca4e5be921` | PASS-B | 12/14 에이전트 원화·화면 대조. 첫눈과 같은 운전석·중앙 화면·송풍구·미러. 무인·무상표. |
| Background | `assets/backgrounds/jjimjilbang.png` | `jjimjilbang` | 1672x941 | no | `bfc44b61d4c4` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/late_night_room.png` | `late_night` | 1280x800 | no | `bc90cceef10b` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/library.png` | `library` | 1280x800 | no | `481604b1b302` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/military_base_gate.png` | `military_base_gate` | 1672x941 | no | `2953edc1022e` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/military_training_ground.png` | `military` | 1280x800 | no | `2b0b094c0068` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/moving_truck_loading_dusk.png` | `moving_truck_loading_dusk` | 1280x800 | no | `b88cfae60078` | PASS-B | 5월 회녹색 식생·외부 대기 상자 6개·기적재 상자·담요·트럭 램프·현관·손수레·도로/보도 동선과 무인·무문자·하단 안전 크롭 확인. |
| Background | `assets/backgrounds/namsan_cable_car_night.png` | `namsan_cable_car` | 1280x800 | no | `e1b2e1060d24` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/namsan_observation_deck_night.png` | `namsan_observation_deck` | 1280x800 | no | `06cc636a9026` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/namsan_tonkatsu_restaurant_night.png` | `namsan_tonkatsu_restaurant` | 1280x800 | no | `2aa09e3a4d0f` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/namsan_tower_view.png` | `namsan_tower` | 1280x800 | no | `c2a359611d16` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/office_desk.png` | `office_night` | 1280x800 | no | `aee5532e04e8` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/office_interview_day.png` | `office_interview_day` | 1280x800 | no | `cb0fd6d1bbe6` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/oneroom_apartment.png` | `apartment`, `apartment_balcony` | 1280x800 | no | `02ad719e013e` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/open_chat_screen.png` | `open_chat_screen` | 1672x941 | no | `a4cd56bf2d62` | PASS-B | Codex · 민준의 왼손·검은 소매와 기기 상하 턱·수화기·단자를 첫 통장 장면과 대조. |
| Background | `assets/backgrounds/park_bench_day.png` | `park_bench_day` | 1280x800 | no | `0b817aece624` | PASS-B | 서울 생활공원·빈 벤치·연결된 보행/식재/배수 동선·원경 비식별 보행자·무문자/무상표·하단 UI 안전을 원본과 런타임본에서 확인. W216 6월 B+ 후보이며 P1 master 아님. |
| Background | `assets/backgrounds/pc_bang_interior.png` | `pc_bang` | 1280x800 | no | `952b5aece3f5` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/penthouse_view.png` | `gangnam_penthouse`, `penthouse` | 1280x800 | no | `9f60451b3797` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/pojangmacha.png` | `pojangmacha` | 1280x800 | no | `6d0a7f370d4d` | PASS-B | 주황 천막과 전구의 색상 및 테이블·출입구의 위치를 유지하고 채도를 낮춘 화면을 Codex가 전후 대조. |
| Background | `assets/backgrounds/racetrack_betting_hall.png` | `racetrack_betting` | 1280x800 | no | `f9c63951e221` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/racetrack_private.png` | `racetrack_private` | 1586x992 | no | `7bf8842bca04` | PASS-B | 과천 전용실 창틀·관람선·가구와 실제 마권 UI 크롭 확인. |
| Background | `assets/backgrounds/racetrack_track_view.png` | `racetrack_track` | 1280x800 | no | `c227e7e5b95d` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/realestate_office.png` | `realestate_office_night` | 1280x800 | no | `6812946f1d84` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/regional_train_window_summer.png` | `ktx_window`, `regional_train_window` | 1280x800 | no | `72b77ff89bdb` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/gukbap_restaurant_night.png` | `gukbap_restaurant_night` | 1280x800 | no | `b11e247d4bb9` | PASS-B | 빈 두 사람 식탁·물컵 2개·수저통, 열린 탕 주방, 옛 고시원 골목, 무그릴·무고기·무음식·무문자·무주연 대역 확인. |
| Background | `assets/backgrounds/baekban_closing_meal_w161_v1.png` | `baekban_closing_meal_w161` | 1584x990 | no | `6125c159bcd8` | PASS-B | W161 마감 백반 한 사람 상. 대사창 위 실제 크기 국과 숟가락, 독립 원화 판정. |
| Background | `assets/backgrounds/baekban_closing_empty_w161_v1.png` | `baekban_closing_empty_w161` | 1584x990 | no | `169a3807823f` | PASS-B | W161 마지막 문단. 같은 테이블과 그릇, 국물 없이 비운 뒤 놓인 숟가락. 실화면 별도. |
| Background | `assets/backgrounds/restaurant_korean.png` | `restaurant` | 1280x800 | no | `6bfbb44882d4` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/rooftop_daytime.png` | `rooftop_day` | 1280x800 | no | `dae74239d78c` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/rooftop_night.png` | `rooftop_night` | 1280x800 | no | `4afecc8f14ce` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/saju_cafe.png` | `saju_cafe` | 1672x941 | no | `f7a1ec7fbcd1` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/sangchul_private_dining.png` | `sangchul_private_dining` | 1280x800 | no | `101f90adb67f` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/scalping_trading_room.png` | `scalping_room_night` | 1280x800 | no | `bdc205e3ad1b` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/demo_presence/street_rainy_bus_stop_wallet.jpg` | `street_rainy_bus_stop_wallet` | 1280x800 | no | `31949d3fb8fc` | PASS-B | Claude 844 원화 5절 채택. 현장·창·전경을 원본에서 대조했다. |
| Background | `assets/backgrounds/seoul_bus_terminal_night.png` | `seoul_bus_terminal_night` | 1280x800 | no | `4d0fdbd04d29` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/seoul_cold_snap_street.png` | `cold_snap_street` | 1280x800 | no | `9864aa265d41` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/seoul_rainy_street.png` | `street_rainy` | 1280x800 | no | `6b4909a89eb3` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/seoul_station_ktx_platform_winter.png` | `seoul_station_ktx_platform_winter` | 1280x800 | no | `35b6f9957c36` | PASS-B | 겨울 서울 고속철 승강장·열린 무상표 열차 문·촉지도·레일 원근, 인물·상표·문자 없음 확인. |
| Background | `assets/backgrounds/seoul_subway.png` | `subway` | 1280x800 | no | `e0dee873fcdf` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/sinchon_crash_approach_rain_dusk.png` | `sinchon_crash_approach_rain_dusk` | 1280x800 | no | `eec2e12c5a59` | PASS-B | 사고 전 봄비 신촌 이면도로. 인물·차량·자전거·문자 없음. |
| Background | `assets/backgrounds/sinchon_crash_exit_rain_dusk.png` | `sinchon_crash_exit_rain_dusk` | 1280x800 | no | `881cda4c0d03` | PASS-B | 사고 지점을 등지고 걷는 구간. 인물·차량·자전거·문자 없음. |
| Background | `assets/backgrounds/sinchon_crash_impact_rain_dusk.png` | `sinchon_crash_impact_rain_dusk` | 1280x800 | no | `cabcde43c5ea` | PASS-B | 접촉 직후의 검은 세단·앞바퀴·빗물. 닫힌 문, 지연·얼굴·유혈·문자 없음. |
| Background | `assets/backgrounds/sinchon_bus_stop_after_rain_night.png` | `sinchon_bus_stop_after_rain_night` | 1280x800 | no | `a290627b54d1` | PASS-B | 비가 막 그친 밤. 빈 정류장·도착 안내판·젖은 보도. 빗줄기 없음. |
| Background | `assets/backgrounds/sinchon_bus_stop_sedan_night.png` | `sinchon_bus_stop_sedan_night` | 1280x800 | no | `71c970ee6f01` | PASS-B | 동일 위치에 정차한 검은 세단과 열린 왼쪽 운전석 문. 얼굴·번호·상표 없음. |
| Background | `assets/backgrounds/sinchon_bus_stop_distant_bus_night.png` | `sinchon_bus_stop_distant_bus_night` | 1280x800 | no | `d367aea74a8d` | PASS-B | 젖은 도로 너머의 먼 전조등. 정류장과 세단은 카메라 바깥. |
| Background | `assets/backgrounds/sinchon_main_road_bus_stop_rain_overcast.png` | `sinchon_main_road_bus_stop_rain_overcast` | 1280x800 | no | `bdb84c997540` | PASS-B | 비 내리는 신촌 대로의 빈 정류장. 앞 재회와 시간대·날씨 분리. |
| Background | `assets/backgrounds/sinchon_offer_sedan_rain.png` | `sinchon_offer_sedan_rain` | 1280x800 | no | `0e60568189e3` | PASS-B | 같은 정류장, 검은 세단과 열린 왼쪽 운전석 문. 인물은 별도 배치. |
| Background | `assets/backgrounds/sinchon_offer_station_approach_rain.png` | `sinchon_offer_station_approach_rain` | 1280x800 | no | `56dae38fbc31` | PASS-B | 비 내리는 보도에서 역 입구 쪽을 봄. 역사 안이 아니다. |
| Background | `assets/backgrounds/sinchon_offer_cafe_two_coffees.png` | `sinchon_offer_cafe_two_coffees` | 1280x800 | no | `c39155c5db6e` | PASS-B | 대사창 위 두 잔과 창밖 젖은 거리. 실내 날씨 효과 없음. |
| Background | `assets/backgrounds/street_seoul_day.png` | `street`, `street_day` | 1280x800 | no | `c7730fce4f73` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/subway_station_lost_found.png` | `subway_station_lost_found` | 1280x800 | no | `eaca16aa8259` | PASS-B | 역무실 분실물 접수대·보안 유리·보관 선반·인접 개찰구와 공용 동선, 무인·무문자 확인. P1 마스터 아님. |
| Background | `assets/backgrounds/subway_station_stairs.png` | `subway_station_stairs` | 1280x800 | no | `ba8585a9abf4` | PASS-B | 퇴근 뒤 역 계단·손잡이·개찰구·대합 공간의 물리 동선, 열차 객실 오독 없음과 무인·무문자 확인. P1 마스터 아님. |
| Background | `assets/backgrounds/subway_station_coin_lockers.png` | `subway_station_coin_lockers` | 1280x800 | no | `583d3270f61d` | PASS-B | 독립 원화 검수: 창 없는 역사 통로·닫힌 무표기 보관함·꺼진 단말, 인물·물건·시간대·열차 없음과 하단 안전 크롭. P1 마스터 아님. |
| Background | `assets/backgrounds/suneung_test_hall.png` | `suneung_test_hall` | 1672x941 | no | `4b72655552ff` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/trading_screen_night.png` | `trading_room` | 1280x800 | no | `9bebd361a8e1` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/v2_first_bill_desk_closeup.png` | `v2_first_bill_desk_closeup` | 1280x800 | no | `7760088b9dd1` | PASS-B | 정본 고시원 책상/침대/스위치 기하, 휴대폰·수첩·펜·영수증·물컵 단일성, 어두운 뱅킹 화면의 무판독 문자·하단 안전 크롭 확인. |
| Background | `assets/backgrounds/villa_renovation_day.png` | `villa_renovation_day` | 1280x800 | no | `9286b4d25aee` | PASS-B | 토요일 이른 시간 노후 빌라 실내, 사다리·벽 철거·바닥 보양·작업등·공구·폐기물과 문/복도 동선, 무인·무문자 확인. P1 마스터 아님. |
| Background | `assets/backgrounds/warehouse_inventory_night.png` | `warehouse_inventory_night` | 1280x800 | no | `b3d45d908fd4` | PASS-B | 선반·상자·핸드카트·바코드 스캐너·셔터/출입문 원근, 무인·무상표·무문자와 하단 안전 크롭 확인. |
| Background | `assets/backgrounds/winter_bungeoppang_stall.png` | `winter_street_bungeoppang` | 1280x800 | no | `ff57cae9f68a` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/year2_winter_last_night.png` | `year2_winter_street_night` | 1280x800 | no | `f9f019f44357` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/year3_hangang_winter_night.png` | `year3_hangang_winter_night` | 1280x800 | no | `b8387ccb4707` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/year4_winter_rooftop.png` | `year4_winter_rooftop` | 1280x800 | no | `46803837d191` | PASS-B | 동선·문/창/가구·간판/인쇄물·게임 크롭 확인. |
| Background | `assets/backgrounds/seoul_station_parents_concourse.png` | `seoul_station_parents_concourse` | 1280x800 | no | `bcf17350a3b7` | PASS-B | 오후 다섯 시 합류 공간, 늦가을 빛과 비어 있는 통로. |
| Background | `assets/backgrounds/seoul_station_parents_ticket_gate.png` | `seoul_station_parents_ticket_gate` | 1280x800 | no | `c7fdfeff4a9c` | PASS-B | 밤의 표 확인 지점. 떠난 열차·비·눈·문자 없음. |
| Background | `assets/backgrounds/parents_visit_food_bag_in_transit.png` | `parents_visit_food_bag_in_transit` | 1280x800 | no | `e08cb9a97695` | PASS-B | 어머니 무릎의 닫힌 반찬 가방. 이동수단·얼굴·상표를 보여 주지 않음. |
| Background | `assets/backgrounds/seoul_station_first_ktx_predawn.png` | `seoul_station_first_ktx_predawn` | 1280x800 | no | `f5fc71079390` | PASS-B | 동트기 전 서울역 승강장, 문이 닫힌 열차와 마른 바닥. 사람·비·눈·문자 없음. |
| Background | `assets/backgrounds/ktx_changwon_first_train_predawn.png` | `ktx_changwon_first_train_predawn` | 1280x800 | no | `1d45394e0806` | PASS-B | 푸른 좌석과 창 밖으로 흐르는 늦가을 풍경. 병원·인물·비·눈·문자 없음. |
| Background | `assets/backgrounds/seoul_station_visitor_sticker.png` | `seoul_station_visitor_sticker` | 1280x800 | no | `763df189e31c` | PASS-B | 서울 도착 통로, 코트와 오른손 검지의 작은 스티커. 모공·카메라 질감을 없애 강남 잉크의 무광 붓결·낮은 채도로 재작화. 얼굴·비·눈·문자 없음. |
| Background | `assets/backgrounds/police_evidence_reception.png` | `police_evidence_reception` | 1280x800 | no | `338988ecbf96` | PASS-B | 증거 제출 첫 대목용으로 원화 독립 대조: 무광 잉크·민원석·서류 전달구, 인물·상호·체포 없음. 장소는 본문이 식별한다. P1 마스터·사람 판정 아님. |
| Background | `assets/backgrounds/placeholder_gray.png` | `placeholder_gray` | 1280x800 | no | `34d58fc99c19` | PASS-S | 단색 회색 임시 화면(인물·글자·장소 없음). 전용 배경이 생기기 전 새 장면에만 쓰며, 출시 전 교체 여부는 content/meta/scene_asset_requests.json이 소유한다. |
| Background | `assets/backgrounds/withdrawal_corridor_w177_v1.png` | `withdrawal_corridor_w177` | 1584x990 | no | `1a44f6742b55` | PASS-B | W177 철회 결과 전용 1인칭 삽입. 손·작은 접수표 비율, 기존 검토실 재질, 동선과 16:9 중앙 크롭 독립 확인. 게임 창·청취 별도. |
| Background | `assets/backgrounds/ktx_changwon_winter_night_w188_v1.png` | `ktx_changwon_winter_night_w188` | 1584x990 | no | `5d2ece543d13` | PASS-B | W188 탑승 결과만. 객실 구조·겨울밤 이동 창·대사창 위 크롭 독립 확인; 인물·새벽·내리는 눈 없음. 실제 창·청취 별도. |
| Background | `assets/backgrounds/year4_rooftop_door_inside_w192_v1.png` | `year4_rooftop_door_inside_w192` | 1584x990 | no | `e6d13518d2c4` | PASS-B | W192 닫힌 단일 철문의 반대편, 동일 유리 두 장·반전 손잡이·겨울밤과 대사창 크롭 독립 확인. 실기기·청취 별도. |
| Background | `assets/ui/m1m6_promises/sangchul_field_door.png` | `sangchul_field_door` | 1536x1024 | no | `28eb6c9dbeee` | PASS-B | 12.07.1 45주 도착·선택·도면 반환 화면에서 대사창 위 골목과 열린 문턱을 확인했다. 다음 장면에서 고시원으로 전환한다. |
| Background | `assets/backgrounds/sangchul_old_office_landing_w216_v1.png` | `sangchul_old_office_landing_w216` | 1584x990 | no | `f801eeb7492c` | PASS-B | W216 옛 사무실 밖 계단참 원화 독립 검수. 닫힌 문·하행 계단과 열린 오른쪽 통로·꺼진 복합기; 인물·문자 없음. 실제 대사창은 별도 확인. |

### Late father's empty chair — scoped admission

| Type | Path | Registry ID | Size | Alpha | Hash | Verdict | Notes |
|---|---|---|---|---|---|---|---|
| CG | `assets/cg/story/final_father_record_goshiwon_open_v1.png` | `cg_final_father_record_goshiwon_open` | 1280x800 | no | `bf15bb9efa81` | PASS-B | 독립 원화·1280/960 실화면: 낮은 책상·빈 이동식 좌식의자·약봉지/서류/열린 수첩. compact는 상향 구도·하단 dark matte, 의자/램프 윗부분 크롭. |
| CG | `assets/cg/story/final_father_record_goshiwon_closed_v1.png` | `cg_final_father_record_goshiwon_closed` | 1280x800 | no | `908d9a11445a` | PASS-B | 같은 수첩 닫힘, 두 크기에서 소품 노출. Black은 의자/침대 저대비, OPEN보다 미세하게 밝고 따뜻함. 시간적 무깜빡임·마스터 승인 아님. |
| CG | `assets/cg/story/final_father_record_general_open_v1.png` | `cg_final_father_record_general_open` | 1280x800 | no | `542821d92630` | PASS-B | 빈 의자/탁상 근접으로 다른 집 구조를 발명하지 않음. 독립1280/960: 수첩·두 서류·약봉지 전체 노출, EN 가독성 확인. |
| CG | `assets/cg/story/final_father_record_general_closed_v1.png` | `cg_final_father_record_general_closed` | 1280x800 | no | `18e021b9c8f7` | PASS-B | 무링 수첩 닫힘·두 서류/약봉지·빈 의자 유지. 두 크기·하단 matte 확인, 원화 사이 미세 질감/색차는 남음. |

### W190 유품 — 별도 에이전트 검수

두 새 CG는 기존 사람 판정의 승계가 아니다. y3 정본·원화 및 실제 renderer의
5언어×2장면×2해상도×본문/선택40컷을 독립 에이전트가 전수 대조했다. 카페 초기
가림은 재구도 후 해소했다. compact에서 수첩·손 하단 일부는 패널 아래지만
얼굴·핵심 동작·안내·빈 봉투는 식별된다. 실청취·사람·원어민 승인 아님.

| Type | Path | Registry ID | Size | Alpha | Hash | Verdict | Notes |
|---|---|---|---|---|---|---|---|
| CG | `assets/cg/story/father_belongings_cafe_w190_v1.png` | `cg_father_belongings_cafe_w190` | 1280x800 | no | `a504b8cb2177` | PASS-B | 두 y3 얼굴·겨울 외투·빈 약봉지·A5. 초기 UI 가림 수리 후 두 크기/5언어 전수 확인. |
| CG | `assets/cg/story/father_belongings_desk_w190_v1.png` | `cg_father_belongings_desk_w190` | 1280x800 | no | `4fec57c6739f` | PASS-B | 검은 소매·정상 비율·현재 거처 구조 비발명. 두 크기/5언어 원문·3선택 확인. |
| CG | `assets/cg/story/yoon_landing.png` | `yoon_landing` | 1586x992 | no | `5f72e0a6c071` | PASS-B | 독립 제품 렌더 검수. 960 맨손목·손끝·하행 계단, 1280 맨손목·난간. |


| Background | `assets/backgrounds/bank_statement_kiosk.png` | `bank_statement_kiosk` | 1536x960 | no | `f06a8873d886` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/broker_source_table.png` | `broker_source_table` | 1536x960 | no | `51ed06f61333` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/finance_badge_counter.png` | `finance_badge_counter` | 1536x960 | no | `3d4828c83f61` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/meeting_day.png` | `meeting` | 1536x960 | no | `5169ac94c14d` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/office_day.png` | `current_workplace, office` | 1536x960 | no | `513b8eaa4580` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/realestate_office_day.png` | `realestate_office` | 1536x960 | no | `2d34dd332a43` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/redevelopment_checkin.png` | `redevelopment_checkin` | 1536x960 | no | `84c8e7693420` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/redevelopment_site_office.png` | `redevelopment_site_office` | 1536x960 | no | `179a75ad304c` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/rental_viewing.png` | `rental_viewing` | 1536x960 | no | `9a300aa53ce9` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/residence_mailboxes.png` | `residence_mailboxes` | 1536x960 | no | `83bdf3ad28af` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/scalping_room_day.png` | `scalping_room` | 1536x960 | no | `2522d93029e1` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |
| Background | `assets/backgrounds/showhome_reception.png` | `showhome_reception` | 1536x960 | no | `25b69fc15d92` | PASS-B | 12-10 장소 원화 대조. 인물 없는 공간·출입 동선·빛의 방향 확인. |

| CG | `assets/cg/story/cast_station_v1.png` | `cg_cast_station` | 1280x800 | no | `fbdc907d2fb5` | REPAIRED-A | 에이전트 검수. 서울역 대합실에서 아버지는 표를 살피고 어머니는 가방을 건넨다. |
| CG | `assets/cg/story/cast_supper_v1.png` | `cg_cast_supper` | 1280x800 | no | `9376e24e4720` | REPAIRED-A | 에이전트 검수. 젓가락을 내려놓은 아버지가 아들의 답을 기다린다. |
| CG | `assets/cg/story/cast_gate_v1.png` | `cg_cast_gate` | 1280x800 | no | `984c2f121b68` | REPAIRED-A | 에이전트 검수. 주소를 묻지 않고 개찰구로 향한다. |
| CG | `assets/cg/story/cast_room_v1.png` | `cg_cast_room` | 1280x800 | no | `f343f4a5ba2d` | REPAIRED-A | 에이전트 검수. 부모님이 좁은 고시원에 들어선다. |
| CG | `assets/cg/story/cast_flat_v1.png` | `cg_cast_flat` | 1280x800 | no | `d176049b0869` | REPAIRED-A | 에이전트 검수. 부모님이 원룸 안을 찬찬히 둘러본다. |
| CG | `assets/cg/story/cast_skyline_v1.png` | `cg_cast_skyline` | 1280x800 | no | `56860b1d7dd1` | REPAIRED-A | 에이전트 검수. 거실에서 세 사람이 잠시 차를 마신다. |
| CG | `assets/cg/story/cast_bus_v1.png` | `cg_cast_bus` | 1280x800 | no | `0f4c9f6db6e8` | REPAIRED-A | 에이전트 검수. 터미널에서 어머니가 아들에게 먼저 걸어온다. |
| CG | `assets/cg/story/cast_threshold_v1.png` | `cg_cast_threshold` | 1280x800 | no | `50ed132e53d4` | REPAIRED-A | 에이전트 검수. 방문 앞에서 아버지의 발이 멈춘다. |
| CG | `assets/cg/story/cast_depart_v1.png` | `cg_cast_depart` | 1280x800 | no | `4ea64cd40697` | REPAIRED-A | 에이전트 검수. 버스를 타기 직전 아버지가 돌아본다. |
| CG | `assets/cg/story/cast_alone_v1.png` | `cg_cast_alone` | 1280x800 | no | `288a2034722d` | REPAIRED-A | 에이전트 검수. 홀로 서울에 온 어머니가 아들을 알아본다. |
| CG | `assets/cg/story/cast_door_v1.png` | `cg_cast_door` | 1280x800 | no | `10d8bcbec0b1` | REPAIRED-A | 에이전트 검수. 어머니가 고시원 복도에서 안을 살핀다. |
| CG | `assets/cg/story/cast_meal_v1.png` | `cg_cast_meal` | 1280x800 | no | `ed6c3346c2f1` | REPAIRED-A | 에이전트 검수. 아들은 웃으며 지낸 이야기를 꺼낸다. |
| CG | `assets/cg/story/cast_window_v1.png` | `cg_cast_window` | 1280x800 | no | `52b73ed1ba5f` | REPAIRED-A | 에이전트 검수. 서울을 떠나는 버스에서 어머니가 손을 흔든다. |
| CG | `assets/cg/story/cast_teacup_v1.png` | `cg_cast_teacup` | 1280x800 | no | `d9c40752fe51` | REPAIRED-A | 에이전트 검수. 찻잔을 놓은 어머니와 지연 사이에 질문이 남는다. |
| CG | `assets/cg/story/cast_grip_v1.png` | `cg_cast_grip` | 1280x800 | no | `376f2fb2ce4f` | REPAIRED-A | 에이전트 검수. 테이블 아래에서 지연이 민준의 손을 감싼다. |
| CG | `assets/cg/story/cast_leave_v1.png` | `cg_cast_leave` | 1280x800 | no | `c61c33177044` | REPAIRED-A | 에이전트 검수. 차를 마신 어머니가 일어서자 지연이 고개를 숙인다. |
| CG | `assets/cg/story/cast_eggs_v1.png` | `cg_cast_eggs` | 1280x800 | no | `2f7597a5fa2f` | REPAIRED-A | 에이전트 검수. 시골집 저녁 밥상에서 모녀가 손님을 맞는다. |
| CG | `assets/cg/story/cast_soup_v1.png` | `cg_cast_soup` | 1280x800 | no | `24e7c367c395` | REPAIRED-A | 에이전트 검수. 국그릇이 다가오고 다은은 물컵을 만지작거린다. |
| CG | `assets/cg/story/cast_laugh_v1.png` | `cg_cast_laugh` | 1280x800 | no | `98ecbde4d754` | REPAIRED-A | 에이전트 검수. 역에서 열어 본 계란말이 이야기에 모녀가 웃는다. |
| CG | `assets/cg/story/cast_plate_v1.png` | `cg_cast_plate` | 1280x800 | no | `0042c89e6ec6` | REPAIRED-A | 에이전트 검수. 계란말이와 낡은 반찬통에 두 집의 기억이 겹친다. |
| CG | `assets/cg/story/cast_thanks_v1.png` | `cg_cast_thanks` | 1280x800 | no | `6917355e9c84` | REPAIRED-A | 에이전트 검수. 빈 밥그릇을 보고 어머니가 처음으로 미소 짓는다. |
| CG | `assets/cg/story/cast_blush_v1.png` | `cg_cast_blush` | 1280x800 | no | `105cb07f18b0` | REPAIRED-A | 에이전트 검수. 계란말이를 알아본 민준 앞에서 다은이 수줍게 답한다. |
| CG | `assets/cg/story/cast_distant_v1.png` | `cg_cast_distant` | 1280x800 | no | `426b74d4433d` | REPAIRED-A | 에이전트 검수. 부모님 사이에 의자 하나가 비고 계산서가 도착한다. |
| CG | `assets/cg/romance/family_parents_table_v1.png` | `cg_family_parents_table` | 1280x800 | no | `8f62c642f353` | REPAIRED-A | 에이전트 검수. 같은 식탁 옆자리에서 아버지 양팔이 식탁 뒤로 이어지고 어머니의 손과 물잔이 대화창 위에 남음. |
| CG | `assets/cg/romance/family_parents_answer_v1.png` | `cg_family_parents_answer` | 1280x800 | no | `376f48f5b6a1` | REPAIRED-A | 에이전트 검수. 아버지가 민준에게 고개를 들고 어머니가 시선을 올림. 식기·격자·소매 유지. |
| CG | `assets/cg/romance/family_table.png` | `cg_romance_family_table` | 1280x800 | no | `d49e199726bf` | REPAIRED-A | 한정식집에서 다은·민준의 옷과 두 사람 몫의 수저·물잔·시선을 확인. |
| CG | `assets/cg/romance/married_dinner.png` | `cg_romance_married_dinner` | 1280x800 | no | `32d0fb255a42` | PASS-A | 다은의 니트 옷과 민준의 셔츠, 식탁 위 계란말이와 손의 원근을 확인. |
| CG | `assets/cg/romance/married_window.png` | `cg_romance_married_window` | 1280x800 | no | `3bba8fe73b7e` | PASS-A | 신혼집 소파의 솔기, 지연이 거둔 눈과 민준의 자세를 확인. |
| Portrait | `assets/characters/npc_daeun_date_laugh.png` | `daeun_date_laugh` | 1024x1536 | yes | `7cbd0beba8be` | PASS-B | 12/14 비저자 에이전트 · 눈매·턱선, 입가의 손과 교차한 팔. |
| Portrait | `assets/characters/npc_daeun_family.png` | `daeun_family` | 1024x1536 | yes | `ac9007f80b8d` | PASS-B | 12/14 비저자 에이전트 · 머리핀, 이목구비, 어깨 경사와 모은 손. |
| Portrait | `assets/characters/npc_daeun_home_glow.png` | `daeun_home_glow` | 1024x1536 | yes | `cf4767cc3e25` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_home_hurt.png` | `daeun_home_hurt` | 1024x1536 | yes | `f5193e272e74` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_office.png` | `daeun_office` | 1024x1536 | yes | `901193bd9ad4` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_jiyeon_home_boundary.png` | `jiyeon_home_boundary` | 1024x1536 | yes | `6c3ee5de421f` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_jiyeon_home_hesitate.png` | `jiyeon_home_hesitate` | 1024x1536 | yes | `28ebdbaa7a40` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_jiyeon_home_window.png` | `jiyeon_home_window` | 1024x1536 | yes | `55816eb80386` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |

| Portrait | `assets/characters/npc_daeun_home_calculator.png` | `daeun_home_calculator` | 1024x1536 | yes | `c67d1eadb701` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |
| Portrait | `assets/characters/npc_daeun_venue_relief.png` | `daeun_venue_relief` | 1024x1536 | yes | `25e3722acb84` | PASS-B | 동일 인물의 어깨·얼굴·소품을 원본과 게임 프레임에서 대조. 독립 에이전트 검수. |

Inventory: 195 CG / 116 portraits / 191 backgrounds / 502 total.

## 4년 차 창원 병실

민준이 내려다본 장면이다. 입원복의 잔체크는 `npc_father_hospitalized`, 침구와 밤 조명은 `changwon_hospital_room_empty`, 사물의 윤곽과 질감은 `y2_door_room`과 대조했다. 1280×800 본편에서 매듭과 두 손이 대화창 위에 보였다.

| 종류 | 파일 | 등록 이름 | 크기 | 투명 | Hash | 판정 | 확인한 부분 |
|---|---|---|---|---|---|---|---|
| CG | `assets/cg/story/y4_shoelace.png` | `y4_shoelace` | 1586x992 | no | `0e4bb25c17d0` | PASS-B | 화면 왼쪽의 아버지 오른손 검지가 매듭을 누르고 왼손이 고리를 돌린다. 손가락과 신발의 크기, 끈이 묶이는 방향을 확인했다. |

## 3년 차 창원 방문과 연말

두 에이전트가 원화를 확인하고 본편 1280×800 화면과 대조했다. 아래 세 판정은 에이전트의 화면 검수 결과다. 사람의 감상과 출시 승인은 별도다.

| 종류 | 파일 | 등록 이름 | 크기 | 투명 | Hash | 판정 | 확인한 부분 |
|---|---|---|---|---|---|---|---|
| Background | `assets/backgrounds/changwon_bath_tiles.png` | `changwon_bath_tiles` | 1586x992 | no | `d447f433a274` | PASS-B | 나란히 놓인 낮은 의자 두 개와 바가지가 대화창 위에 보인다. 김이 낀 동안에는 이름표와 목소리만 쓴다. |
| Background | `assets/backgrounds/changwon_bath_bench.png` | `changwon_bath_bench` | 1586x992 | no | `e8ed07d08c34` | PASS-B | 실내와 이어지는 타일 가로띠, 은행잎과 바나나우유 세 병, 빨대 세 개가 보인다. 긴 대사도 병을 가리지 않는다. |
| CG | `assets/cg/story/y3_slipping_hand.png` | `y3_slipping_hand` | 1586x992 | no | `e40f3f441d91` | PASS-B | 민준이 내려다보는 오른손의 손가락 다섯 개와 바닥에 엇갈려 떨어진 쇠젓가락 두 짝을 확인했다. 대화창은 손목 아래에서 시작한다. |

2026-12-17 · `assets/cg/life/sunday.png` (1536×1024, e00a6bf55ec1) 한 장에 크레딧 뒤 사물 네 컷. 이미지 생성 도구로 제작하고 머리를 먼저 먹은 붕어빵 한 개가 접시에 온전히 놓이도록 수정했다. 나머지는 물기를 빼는 두 그릇, 도서관의 연필과 차트, 버스의 도시락 가방이다. 게임에서는 한 칸씩 가장자리 5px을 덜어 표시한다. 신규 사람 판정은 받지 않았다.

2026-12-16 · 다은과 정류장에서 함께 귀가하는 장면 두 장을 추가했다. 두 파일은 전용 연출에서만 읽으며 아래 기존 표와 연차별 시트 집계는 그대로 둔다. 새 원화와 적용 화면에서 5년 차 가르마, 다은의 핀과 외투, 같은 빵 두 개, 민준 왼손 약지의 가는 금반지, 소매와 설탕, 자막 위치를 대조했다. 원화와 해시는 [그림 기록](../assets/IMAGE_PROMPTS.md#walk731)에 있다. 독립 검수와 사용자 판정은 남아 있다.

과천 프라이빗 라운지까지의 기존 집계는 개발본 ImageRegistry 경로 467개였다. 위 전수표는 405행이다. 화면용 보조 그림 한 장을 포함하고, 사진용 시트 26장, 서울 활동용 시트 한 장, 연차용 시트 33장과 부부 스케치 3장은 별도다. 서울 산책 16컷과 활동 4개, 연인 사진 32컷, 기록 기념사진 8컷은 실제 게임에서 시트의 각 영역을 따로 불러온다.

서울 산책은 기존 한강·성수·명동·강남·남산의 그림과 대조한 AI 생성 원화 4장이다. 각 1536×1024 시트에서 4칸을 분리해 보여 준다. 독립 시각 검수 `visual_review`가 원본 16컷과 적용 화면을 확인했다. 원화 SHA-256 앞 10자는 한강 `fc6294c8cc`, 도심 `4107cdd642`, 북쪽 `cc7909aac5`, 남쪽 `006edfcf7d`다. 명동 아래 인쇄 흔적은 표시 영역에서 제외하고 겨울밤 문구를 보정해 재확인했다. 실제 출력은 엽서 크기다. 해상도 기준의 확대 부담은 유지한다.

### 2026-12-14 개인 기록 사진

- `assets/cg/life/record_city.png` · 한강의 자전거, 성수 공방의 은행잎 카드지갑, 명동의 호떡, 강남의 옥상. 서울 산책과 같은 배경 원화를 참조해 제작했다.
- `assets/cg/life/record_life.png` · 상하차가 끝난 작업대, 장 마감 뒤 책상, 경마장 관중석, 카지노 테이블. 인물이나 상표, 실재 앱 화면이 없다.
- 생성한 두 시트 모두 1536×1024다. 사진첩·방·보상 화면에서 획득한 한 컷씩만 불러온다. 네 가장자리를 9px씩 안으로 잡고 인접 컷 노출을 막는다. 의상 세 색은 기존 연차별 원화의 옷 부분에만 런타임으로 적용한다.
- 독립 검수자 visual_review가 두 시트의 8컷을 기존 서울·노동·투자 원화와 비교하고 한국어 캡처 24장을 확인했다. 두 시트는 개발본 PASS-B다. 이후 축소 사진의 뭉개짐, 모서리의 점 장식, 렌즈 반사, 연필 양 끝의 노출을 각각 밉맵·자개 문양·좌우 광량·화면 구도로 조정했다. 사용자 요청에 따른 안경 두 종 위치 보정도 이후 작업이다. 사람의 출시 승인은 별도다.

### 2026-12-14 민준의 안경

- 내 방·옷장·기록 보상은 `EveningPortrait.gd`와 `evening_eyewear.gdshader`를 함께 쓴다. 원화 512×768 기준 비취색은 이전보다 오른쪽 2px, 먹빛은 이전 위치 유지. 렌즈 너비와 기울기를 양쪽 동공에 맞추고 안경다리는 얼굴에 고정한 채 머리카락 아래로 숨긴다. 금속테·뿔테의 굵기와 반사, 콧대·광대의 그림자를 구분했다. 본편 얼굴·커플 사진·해금 상태는 건드리지 않았다.
- 4·100·228주, 네 기본 복장과 안경 일곱 가지로 Godot에서 84컷을 따로 확대해 확인했다. 미착용 12컷은 변경 전후가 바이트 단위로 같다. `LifeReviewCheck`는 자동 차림과 옷 색 세 가지까지 포함해 192조합을 확인한다. 한국어 960×600·1280×800, 영어 1280×720에서 내 방·옷장·보상을 확인했다.
- 독립 검수자 visual_review는 방·옷장 8장, 착용 24장, 미착용 4장, 변경 전 3장을 따로 검토했다. 위치 수정이 더 필요한 테는 없었다. 초기 원화가 512×768, 중후반이 1024×1536이어서 확대하면 초반 얼굴보다 안경만 선명하다는 의견에 따라 마지막으로 테 경계를 원화 해상도에 맞췄다. 실물 Steam Deck과 사용자 취향은 별도 확인이 필요하다.

### 2026-12-14 연인 사진과 민준의 연차

- 기존 초상과 장소를 참고해 한 화면 안에서 두 사람이 상호작용하는 두 시트를 제작했다. 다은 `duet_d4.png`(1061874d98)는 명동의 호떡·우산과 한강 저녁, 지연 `duet_j4.png`(d7483e549b)는 성수 공방과 강남 옥상이다. 각 1254×1254에서 사방 7px를 뺀 613×613 네 영역을 사용한다. 파일별 해시와 크기는 해상도 원장에서 확인한다.
- 독립 검수자 visual_review가 8컷과 두 크기의 게임 화면 22장을 확인했다. 개발본 PASS-B. 인물과 소품의 경계, 배지 위치, 글자 잘림을 확인했다. 다은의 우산 아래 웃는 표정은 기존 컷과 닮았고 지연 공방의 귀걸이는 작은 스터드에서 마름모로 바뀌었다. 이후 간직한 시점으로 날짜 표시를 다듬고, 첫 포즈 회상과 비활성 글자 대비, 배지 이름 줄바꿈을 보완했다.
- 2026-12-14 후속 작업에서 기존 CG 95개와 실제 사건을 대조했다. 64개는 민준의 연차별 그림을 사용한다. ‘공허한 성공’은 5개 언어 본문과 같이 38세로 거실 원화를 교체했다. 30개는 시점이 정해진 첫해, 원경·손·소품, 다른 인물 전용 등으로 원화를 유지한다. 엔딩 35개 중 31개에 연차 그림을 연결하고 한 개는 위와 같이 교체했다. 나머지는 첫해의 ‘instant_legend’, 손만 나오는 ‘burnout’, 야경 앞 원경인 ‘gangnam_dream’이다.
- 원화와 민준의 평상복·사무직 연차 초상을 참조해 OpenAI 이미지 생성 도구로 제작했다. `assets/cg/years/`의 33개 시트 중 16개는 커플 사진 32컷의 3·5년 차, 17개는 원래 장면의 특정 영역과 삶의 사진 8컷에 사용하는 그림이다. 1년 차 원화를 포함한 지연 옥상 첫 포즈 3컷은 같은 벤치에 앉히고 몸 앞의 난간을 뺐다. 사진관에서 4·100·228주에 찍고 다른 주에 다시 열어 사진과 날짜를 비교했다.
- 격리한 Godot에서 원본 크기의 변형 117건과 KO/EN 1280×800 엔딩 35개씩을 확인했다. 첫 ScreenshotQA는 캡처 직후 종료 시 리소스 3개가 남았다. 같은 촬영 함수에 오디오 종료 대기를 붙인 격리 재실행에서 양쪽 로그가 깨끗했다. 개발용 시각 점검이다. 사용자 본인의 최종 판정과 패키지 실기 검수는 남아 있다.
- 독립 시각 검수에서 옥상 세 시점과 38세 거실을 대조했다. 지연 네 컷 사진 중 웃는 장면의 턱 밑 잔상을 발견해 네 칸을 각각 4·6·8·6픽셀 맞췄다. 두 번째 대조에서 발견한 눈꺼풀과 입가 겹침은 지연의 얼굴을 원본으로 보존해 수정했다. 100·228주에 눈가와 코·입 쪽 표본이 원본과 같고 민준의 머리카락 표본은 바뀌는지 자동 검사한다.

### 2026-12-14 민준의 표정과 면도 자국

- 기존 그림은 저장소의 원본에서 작업했다. 민준의 입과 턱 위치, 얼굴 각도, 눈 아래, 손과 다른 인물에 가려지는 경계를 컷별로 잡았다. 입술과 턱선의 먹선을 남기고 주변 피부의 색과 밝기로 짧은 수염과 푸른 그늘을 줄였다. 초상 23장 중 작업복과 피로 표정은 턱선을 따로 따라갔다.
- 얼굴 보정 단계의 PNG 122개는 초상 23개, 연차 시트 31개, 커플 사진 원본 8개, 나머지 장면 원본 60개다. 커플 사진은 32컷의 세 시점을 포함한다. 연차 시트 33개 중 얼굴이 보이지 않는 뒷모습 두 시트와 민준이 없는 배경, 미사용 30대·50대 초상은 그대로 뒀다.
- 원본과 같은 해상도로 다시 읽어 287곳을 대조했다. 146,799,356픽셀 중 827,994픽셀의 RGB가 바뀌었다. 얼굴 범위 밖 차이 0, 투명도 차이 0, 동공 24곳의 중심 반경 2.3px(512 기준) 차이 0. Godot의 안경 7종과 미착용을 4복장·3시점에서 대조하고 연차별 장면 117건의 로딩과 크기, 원화 캐시를 확인했다. 장면과 초상의 기존 감사표 해시 77개를 갱신했다.
- 새 서울 스케치북은 기존 인물과 장소를 참고한 다은·지연 사계절 8컷과 결혼 후 두 사람의 그림 4컷이다. 부부 그림은 첫 시안의 수염을 제거해 다시 그렸다. 사계절 시트 두 개와 부부 시트 한 개를 분리했다. 5년 차 예식 뒤에만 현재 상대와의 두 포즈가 열린다. 신규 그림은 개발본 대조 단계다.

### 2026-12-14 민준의 연차별 앞머리

- 얼굴 보정 뒤 네 복장을 나란히 보니 평상복과 작업복은 1·3·5년 차 구분이 어려웠고 정장은 5년 차에 이마가 다시 가려졌다. 사용자 요청으로 앞머리도 별도로 수정했다. 첫해와 3년 차 출근복·정장은 기준으로 유지하고 3년 차 평상복·작업복·피로, 5년 차 다섯 초상을 다듬었다.
- 기존 출근복 원화의 머릿결을 기준으로 가르마 너비, 머리카락이 넘어가는 각도, 드러나는 이마와 눈썹 경계를 각각 맞췄다. 8장 모두 투명도, 눈동자, 얼굴 아래쪽과 옷이 얼굴 보정 단계와 일치한다. 같은 옷장에서 4·100·228주에 연차별 4복장과 안경 7종·미착용 96조합을 다시 렌더링했다. 기존 장면·커플 사진은 얼굴 보정 상태를 유지했다.
- 연차 캡처에서 카페와 첫해 회고는 민준의 시점이다. 세 시점의 카페와 두 선택 화면은 텍스처를 불러오되 초상을 숨기는지 검사한다. 같은 출근복을 실제로 보여 주는 공동 채무 장면에서 연차별 경로, 화면 표시와 면적을 확인한다. 현수는 복도 도입에서 네 문단 진행한 뒤 검사한다. 이야기와 등장 시점은 바꾸지 않았다.
- Godot 4.6.2, 1280×800에서 한국어와 영어로 각각 35장을 저장했다. 언어별 일곱 인물의 48·97·193주 비교 21장을 포함한다. 별도로 민준의 공동 채무·병원비·마지막 주 장면을 세 시점과 두 언어로 대조했다. 같은 장면에서 주차만 바꿔 보는 검사이므로 본편에 그 장면이 세 번 등장한다는 뜻은 아니다.

### 2026-12-14 장면과 커플 사진 속 민준

- [연차별 초상 기준](../assets/CAST_TIME_VISUAL_BIBLE.md#kim-minjun)에 맞춰 23개 시트에서 88컷을 국소 보정했다. 3년 차는 장면·엔딩 등 38컷과 커플 사진 32컷, 5년 차는 장면·엔딩 등 10컷과 커플 사진 8컷이다. 두 시점에 걸친 같은 구도가 있다. 첫해 원화와 뒷모습, 별도 부부 스케치는 유지했다.
- 새 그림을 생성하지 않았다. 같은 구도의 머릿결과 이마를 참고해 3년 차 가르마는 좁게, 5년 차는 이마가 조금 더 보이도록 했다. 얼굴 각도가 달라지는 12컷은 해당 시점의 원화만 사용했다. 고개를 숙이거나 옆을 보는 컷은 차이가 작다. 눈썹에 머리카락이 붙어 보이는 시안은 버렸다.
- 수정 전후 PNG를 다시 읽어 737,928픽셀의 색상 변경을 확인했다. 지정한 영역 밖, 투명도, 양 눈의 기준점 주변에서 바뀐 픽셀은 없었다. Godot에서 장면별 크기와 원화 보존·캐시 117건, 10개 장면의 세 시점 30건, 사진 시트 8개의 주차 전환과 역순 조회 56건을 대조했다. 같은 구도의 연차 비교는 검사용이다.
- LifeReviewCheck에서 다은과 지연의 32개 포즈를 검증하고 120주에 저장한 사진을 228주에 다시 열어 촬영 당시 모습이 유지되는 것을 확인했다. 촬영 조건과 이야기의 시점은 변경하지 않았다. 개발본 자동 검사와 육안 검수 단계다.

### 컷 연결

[x] 2026-12-14 · 844 C6 · 기존 원화 유지. 대화 중 인물·배경 전환 및 5언어 회귀 검사.

- 도달 경로 — `DAEUN_STORE_AUDIO_OK paths=15 cold_result_v4=30 night_followup=5 full_owner=1`. 주차 이력은 검사에서 준비하고 실제 연락처 버튼으로 진입했다.
- 생산자 ↔ 독자 — `content/meta/story_rules.json:812` ↔ `scenes/StoryMode.gd:11122`. 29개 사건의 대면·연락·회상·독백 구분, 7개 사건의 결과 13가지.
- 바꾸는 상태 — 35주 인사 후 김다은 초상·이름표 1→0. 5년 차 지연은 강남 거리→메시지→카페 또는 혼자 남은 거리. 다은의 근무 외 복장 16곳. 원화·대사·선택 효과 변경 0.
- 포기 시 잃는 것 — 35주 `arc_daeun_02_regular`의 식사·산책·심야 재방문 CG. 4번은 실내로 돌아온다.
- 서사 위치 — 1장 `m09_relationship_reentry`, 2장 서울역, 4장 연말, 5장 207주 제안·지연의 연락.
- 장면 계층 — T2 만남·회수, T3 후일담.
- 닫는 것 — 초상·이름·배지 조기 노출, 선택 후 잔상, 표정 변경 시 재등장, 인사말·기차표 삽입 뒤 위치 오류. 이야기 경로 폐쇄 0.
- Godot 자동 재생 — CG 참조 52건 포함 107사건, 언어별 171경로. KO 785, EN 810, JA 787, 중국어 간체·번체 각 785화면 상태. CG·초상 중첩 0, 언어별 장면 순서 차이 0. 한국어 전환 전후 화면과 KO·EN 기본 대화 캡처 별도 확인.
- 집중 검사 — 23개월 부모님 20경로·언어 전환 8회, 190주 유품 60경로, 207주 제안 15경로, 5장 19사건·47선택. 배경 176개 연출·음향 목록 일치. 마트 재회에서 다은을 숨겼다. 거리 배경은 [후속 작업](#장소-배경)에서 교체했다.
- 승격 — [장면 표시 규칙](STORY_CONSISTENCY_SYSTEM.md#runtime-visual-grammar), [다은 복장](../assets/CHARACTER_VISUAL_BIBLE.md#kim-daeun), [편의점 동선](../assets/CONVENIENCE_STORE_VISUAL_BIBLE.md#regular-afternoon-and-night-return). 일회성 — 검사용 분기 이력과 화면 비교. 별도 품질 판정 대기.

### 장소 배경

[x] 2026-12-14 · 844 C6 · 11사건의 장소, 1사건의 결혼식 좌석. 외부 배포·출시 승인 0.

- 도달 경로 — `LOCATION_PARITY_OK 195 1017`, `TRACE_DONE 39 pages=201 views=46 issues=0` (KO), `TRACE_DONE 39 pages=213 views=46 issues=0` (EN). 사건·주차를 주입하고 StoryMode에서 본문과 결과를 진행했다.
- 생산자 ↔ 독자 — `content/events/life_events.json:4321` ↔ `scenes/StoryMode.gd:7300`, `content/events/social_independence.json:395` ↔ `tools/StoryPresenceCheck.gd:418`.
- 바꾸는 상태 — 마트·코인노래방·인형뽑기·오마카세·시외버스 배경 0→5. 국밥집·귀갓길·경찰서 기존 원화 재사용. 행사비·호감도·주차·조건 변경 0.
- 포기 시 잃는 것 — `omakase_peer_invite` W20+ 0번만 카운터, 1·2번은 사무실. `callback_amusement_child_reunion` W40+ 유실 아동을 도운 이력.
- 서사 위치 — 1장 이후 생활·직장·가족, 5장 결혼 준비. 동료 초대·가족 대화 T2, 재회·귀가 T3.
- 장면 계층 — T2 선택·이동, T3 후일담. 결혼 준비는 카페·다은 초상·견적 3갈래를 유지하고 5언어 모두 어른들이 오가기 편한 두 자리를 부탁한다. 사별 뒤 특정인의 참석을 단정하지 않는다.
- 닫는 것 — 실내에 남던 거리와 계절음, 귀가 후 남던 경마장 인물, 초대 거절 후 이동 위험. 진행 경로 폐쇄 0.
- 원화 — 내장 이미지 생성, 기준 5장과 대조한 해시·소품·장소 구조는 전수표. 1586×992 원본 유지. 정확한 16:10 대비 세로 0.75픽셀 차이로 비율 경고 5건. KO 1280×800·EN 960×600 자막·크롭 대조. 노래방·오마카세·버스·국밥집은 원화 명암을 사용해 그림자가 두 번 곱해지는 현상을 막았다.
- Godot — 12사건 39경로 × 5언어. JA·간체·번체 각 201화면 상태. 장소·초상·음향 키·계절음 비교. `STORY_PRESENCE_CHECK_OK` 결과 위치 12개 재구성·KO/EN 전환. `DAEUN_STORE_AUDIO_OK paths=15 cold_result_v4=30 night_followup=5 full_owner=1`. 연속 청취·사람 플레이 별도.
- 출시 목록 — 기존 스케치 3장과 신규 배경 5장 반영. 심의 후보 7축 ID·건수 변동 0. 원문과 연출 변경에 따른 내용 지문 6개 갱신. 기존 공개판 자료 보존.
- 다음 — 장소가 자동 추정되는 대사 중 귀향·환승·도착 시점부터 확인. `story_hometown_nostalgia` 생존·사별 분기는 TV 속 터미널과 직접 방문을 구분한다.

### 귀향과 환승

[x] 2026-12-14 · 844 C6 · 사건 15개 · 원화 4장

- 도달 경로 — `LOCATION_PARITY_OK 285 1464` · `TRACE_DONE 57 pages=292 views=83 issues=0` KO · `TRACE_DONE 57 pages=296 views=83 issues=0` EN · JA/간체/번체 각 292개 상태. 주차·주거·플래그를 준비한 Godot 본문·선택 결과 표본. 240주차는 취업·제안·수락 선택을 적용하고 본편 239주 완료 상태에서 진입. 실제 5년 완주 횟수 0.
- 생산자 ↔ 독자 — `content/events/story_events.json:811` · `content/events/relationship_events.json:918` · `content/events/arc_year3_drama.json:709` · `content/events/arc_pre_ending.json:1904` ↔ `scenes/StoryMode.gd:5822` · `scenes/StoryMode.gd:7384` · `tools/StoryPresenceCheck.gd:472`.
- 바꾸는 상태 — 본가 식탁 0→2, 설 대합실 0→1, 지연 퇴장 뒤 두 잔 0→1. W240 환승역의 저녁 목적지 1→3. `GAMEPLAY_UNCHANGED 15 events 5 locales`. 방문 일정·선택지·경제·호감도·저장 필드 변경 0.
- 포기 시 잃는 것 — `amb_holiday_00` W10+ 1번 귀성 포기 → 터미널·본가 0. `arc_final_countdown_career_executed` W240 2번 귀가 → 임원 보고·현수 식사 0.
- 서사 위치 — 1장 이후 귀향·상경, 4장 부산 귀환 전 서울 방문, 5장 환승역의 세 저녁. 장면 계층 T2 가족·관계, T3 환승, 5장 직장 종막.
- 닫는 것 — 방문 전에 보이던 본가·병원·카페, 주거 오인, 퇴장 뒤 지연 이름표, 원룸의 아파트 생활음. 진행 경로 폐쇄 0.
- 원화 — 내장 이미지 생성. 기준·해시·식기 수·창가 배치는 전수표. 1587×991 두 장과 1586×992 두 장은 16:10 대비 세로 1픽셀 미만의 비율 경고. KO 1280×800·EN 960×600 화면 확인. 어두운 원화 네 곳의 이중 음영 제거.
- 복원 — `STORY_PRESENCE_CHECK_OK` 이동 표본 17개 × KO→EN→KO. `CAREER_CONTRACT_OK` · `LIFE_REVIEW_OK` · `MONTH_VISITS_CHECK_OK views=45`. 재생·대화 이력·장면 전환·4장 관계 검사 통과. 어머니 이름표 누락 3→0. 변경 산문 17개 × 5언어. JA·간체·번체 영수증 51개.
- 연속 청취 — Godot Master, 귀향 9.85초·상경 8.73초·지연 10.87초. `FULL_RUN_AUDIO_AUDIT_OK routes=2 locales=ko/en weeks=960 activities=8 endings=2`. 실제 기기 청취·원어민 검수 미포함.
- 검증 — `STORY_MAP_OK months=60` · `PEAK_SCENE_CHAIN_AUDIT peaks=31 pass=31 debt=0`. 결별·부산 체류·혼인 검사 반례 5/5 거부. 출시 목록 433→437, 심의 후보 지문 2개 갱신, 후보 ID·개수 변경 0.
- 다음 — 지연의 가족·친구 모임에서 실제 동석자와 화자, 통화와 대면 구분. `jiyeon_mother` · `jiyeon_world_gap`.

### 동석과 화자

[x] 2026-12-14 · 844 C6 · 연출 지정 109건 · 신규 원화 4장

- 도달 경로 — `TRACE_DONE 354 pages=2294 views=0 issues=0` KO, EN 2315·JA 2309·간체 2294·번체 2294. 언어별 본문 109·선택 232·조건 13. 별도 193개 본문 × 5언어. Godot 주차·관계·직업·거주 조건 주입. 연속 240주 0회.
- 생산자 ↔ 독자 — `content/meta/story_rules.json:811` · `content/events/relationship_events.json:2128` · `content/events/arc_h2_beats.json:286` ↔ `scenes/StoryMode.gd:8672` · `scenes/fx/StoryEnsemble.gd:36` · `tools/story_consistency_audit.py:718` · `tools/StoryPresenceCheck.gd:533`.
- 바꾸는 상태 — 대면 초상 최대 1→3, 발화 인물 15명, 청자 RGB 1→0.82/0.82/0.84, 전환 160ms·동작 감소 0ms. 지연 모임 고시원→루프탑, 어머니 면담 카페→빗길, 현수 면접 통화 카페→현재 주거. `GAMEPLAY_UNCHANGED 4 events 5 locales`.
- 포기 시 잃는 것 — `arc_34_parents_visit` W89~92 1번 식사 유지 → 방 동행 0. 2번 방 동행 → 식당 잔류 0. `content/meta/story_rules.json:2897`.
- 서사 위치 — 2장 `m23_parents_visit_crisis_chain` · 3장 `arc_y3_hyunsu_verdict` · 5장 `arc_y5_three_in_room`. 장면 계층 T2 대면·통신, T3 소품 삽입.
- 닫는 것 — 통화 중 대면 동석, 사별 뒤 아버지 등장, 퇴장 뒤 화자 표시. 진행 경로 폐쇄 0.
- L1 — `STORY_CONSISTENCY_AUDIT_OK events=1841 ledger=321 (17.4%) logic=132 remote=121 staged=109` · `NEGATIVE_STAGING_OK 6/6` · `PEAK_SCENE_CHAIN_AUDIT peaks=31 pass=31 debt=0`. 원화 437→441.
- L2 — `CAST_COVERAGE 1771 297 109 15930`. 비플레이어 기본 초상 지정 297건 + 5건. KO 3177·EN 3205·JA 3194·간체 3177·번체 3177개 화면 상태. 이름표 우측 이탈·통신/CG 동석 충돌 0. `STORY_PRESENCE_CHECK_OK` · `STORY_PLAYBACK_CHECK_OK` · `STORY_DIALOGUE_HISTORY_CHECK_OK`.
- L3 — KO 1280×800 `TRACE_DONE 24 pages=174 views=91 issues=0` · EN 960×600 `TRACE_DONE 14 pages=110 views=59 issues=0`. 에이전트 표본 대조. 루프탑 하체 잘림 시안 1장 폐기. 내장 이미지 생성으로 소파·화단 구도 재제작. 1585×992 원화 비율 경고 1건, 16:10 표시 시 세로 약 1.4픽셀 차이. 원어민·실기 판정 0.
- 추가 검증 — `STORY_NAMEPLATE_CHECK_OK cases=24 wedding=8 custody=4 morning_cg=8 pages=264` · `STORY_BACKGROUND_CONTEXT_CHECK_OK cases=48 intro_pages=160 result_pages=120`. W207~엔딩 KO·EN 12장씩. 검사 종료 시 오디오 5→0. 다은 출근복·주 5회 선택 안내 검증. 정선 귀가 두 갈래 결과 차창 1→3문단. 정적 검사 타입 명시 8개, 오류 10→0.
- 관측 — M01~60 한국어 정적 글자 151410→151377, 규칙 연결 71→73, 구조 부채 목록 28→28. 모드 원화 목록 재생성. 심의 후보 ID·건수 변경 0. `SPEECH_REGISTER_AUDIT_OK events_ko=1841 events_en=1841`.
- 미해결 — 중간 변경분 자동 선별 144개 중 89개 실행, 경로상 Godot 미탐지 55개 별도. 실패 15개 중 정적·모드·표면·볼륨·말투 5개 재검 통과. 번역·선물·자산·구형 코어 검사 10개 미통과. 위의 Godot 검증은 별도 격리 실행.
- 다음 — 한 문단에 인용문과 서술이 섞인 장면의 읽기 호흡 및 대화 기록 표본. `arc_34_parents_visit` 본문 4번째 문단부터.

### 대화와 원화 재검

[x] 2026-12-14 · 844 C6 · 연기 49건 · 기존 미통과 검사 10/10 · 교체 배경 1장

- 도달 경로 — Godot 4.6.2 조건 준비 후 `TRACE_DONE 354 pages=2550 views=0 issues=0` KO. EN 2563·JA 2557·간체 2550·번체 2550. 언어별 본문 109·선택 결과 232·조건 13. `STORY_DEMO_FOUR_LANGUAGE_CHECK_OK locales=5 routes=5 months=30 weeks=120 settlements=30 ap_surface=0 save=5 story=10`.
- 생산자 ↔ 독자 — `content/events/arc_romance_specials.json:138` · `content/events/arc_midgame.json:3646` · `content/meta/story_rules.json:819,821,829` ↔ `scenes/StoryMode.gd:4153,6389,6739,8784` · `scenes/fx/StoryEnsemble.gd:73` · `tools/story_consistency_audit.py:718`.
- 바꾸는 상태 — 다은 본가 식탁 원문 2번 대화 기록 1→4개. 부모 방문 3·4문단 + 표 회상 0·1개. 상철 첫 만남 독법 1→3. 검증 표본 68문단→157개 대사·서술. 초점 전환 160→200ms, 숨 고르기 0→180ms, 동작 감소·길게 누르기 0ms. 상견례 아버지 배율 1→0.90, 다은 1→1.18, 가로세로 동일.
- 포기 시 잃는 것 — `arc_34_parents_visit` W89~92 식당 잔류→방 동행 0, 방 동행→식당 잔류 0. `content/meta/story_rules.json:2897`.
- 서사 위치 — 2장 `m23_parents_visit_crisis_chain` · 3장 `arc_daeun_hometown_table_daughter` · 5장 `arc_jiyeon_verdict_decision`.
- 장면 계층 — T2 동석·대화, T3 반찬 가방 삽입. 닫는 것 없음.
- L1 — 기존 실패 10→0. JA UI 3064·파이프라인 76건, ZH 일반·자체 12879건, 전체 번역 범위 54건, 선물 문구, 데모 핵심 루프, 1장 선택 원장 일반·자체 474건, 자산 기록 17건. 결혼식·인수 제안 번역 7×3개 대조 오류 0. 스토리 물량 관측값 변화 0, 선행 구조 부채 28개·판정 HOLD 유지.
- L2 — 화면 상태 12770개. 언어별 발화 15명, 대화 기록 표본 누락 0/157. `tools/StoryPresenceCheck.gd:535` 5언어 재배치·첫 글자 복원. `tools/StoryBackgroundContextCheck.gd:1869` `M23_PARENTS_OK paths=20 cold_results=25 cold_prose=10 cold_choices=20 locale_rebinds=8 call_handoffs=20`. 수동·동작 감소·길게 누르기·자동 5장면씩 `PACE cases=20 failure_count=0`.
- L3 — 에이전트 표본. KO 1280×800·EN 960×600 각 25경로 218상태 105장, 아버지 재조정 후 각 7경로 70상태 29장. 투명 퇴장 시안 1건 폐기. 상견례 양복 하단이 대화창 위에서 끊긴 시안 1건 폐기.
- 원화 — `assets` 621개·19개 시트, 별도 확대 92개, 루트 아이콘 2개. 활성 감사 원장 379개, 손조작·장소 56쌍, 시각 계약 438건. 지연 야간판 중앙 시계 2→0, 첫눈판 운전대·중앙 화면·가죽 시트·창틀 대조. 생성 이력 `assets/IMAGE_PROMPTS.md`. 비율 알림 22개 유지. 16대10 근사 21개와 상철 현관 원화 3대2 1개. 전 파일 원본 배율 검수·사람 승인 0.
- 다음 — 실제 기기에서 분리된 대사 클릭 수와 긴 자동 재생 호흡 점검. 상철 첫 만남 3경로·다은 본가 식탁·부모 방문의 선택 직전부터.

### 상견례

- 도달 경로 — `TRACE_DONE 3 pages=27 views=13 issues=0` · `M23_PARENTS_OK paths=20 cold_results=25 cold_prose=10 cold_choices=20 locale_rebinds=8 call_handoffs=20`
- 생산자 ↔ 독자 — `content/events/arc_daeun_married.json:61` · `content/meta/story_rules.json:822` · `autoloads/ImageRegistry.gd:596` ↔ `scenes/StoryMode.gd:7477` · `tools/StoryPresenceCheck.gd:537`
- 바꾸는 상태 — 상견례 초상 3→0, 부모 동석 CG 0→2, 기본 대화창 높이 210→150, 수집 CG 87→87. 등록 CG 95→97. 이전 양복 소매 오른쪽 경계 x=994 고정, 새 원화 y=900/1100/1300/1500에서 x=996/1003/992/919.
- 포기 시 잃는 것 — `arc_daeun_families_meet` W168+ · 선택 0 고개를 든 부모, 선택 1 숙인 부모. 결과 마지막 문단 공통 `street_day`.
- 서사 위치 — `scenes/MainGame.gd:9285` · 부모 방문 M23, 상견례 W198 검증.
- 장면 계층 — T2. 닫는 것 없음.
- L1·L2 — `CHAPTER5_GALLERY_INVENTORY_GUARD_OK negatives=60 gallery=21 registry=16 timing=18 paired=5` · `FAMILY_TABLE_OK routes 30 pages 270` · `STORY_PRESENCE_CHECK_OK` · 화면 상태 6×언어 전환 5회.
- L3 에이전트 대조 — 상견례 5언어, 아버지 어깨·팔꿈치·어머니 손·잔·식탁·격자·시선·이름표. 부모 방문 4경로 43상태 16장. 당시 개별 초상을 유지한 서울역과 역 앞 식당은 [후속 작업](#가족-방문과-식탁)에서 교체했다. 이전 검수에서 소매의 수직 절단을 놓쳐 양복과 작업복 두 원화를 교체했다.
- 다음 — 실기에서 대화 속도·선택 직전 정지 시간 확인. 자동 게이트는 도달 가능성과 계약 충족의 증거이지 재미·깊이·문체의 증거가 아니다.

### 가족 방문과 식탁

- 도달 경로 — `TRACE_DONE 45 pages=430 views=108 issues=0` · `M23_PARENTS_OK paths=20 cold_results=25 cold_prose=10 cold_choices=20 locale_rebinds=8 call_handoffs=20`
- 생산자 ↔ 독자 — `content/events/relationship_events.json:954` · `content/meta/story_rules.json:812` · `autoloads/ImageRegistry.gd:604` ↔ `scenes/StoryMode.gd:8944` · `scenes/fx/StoryConversationShot.gd:60` · `tools/StoryPresenceCheck.gd:635`.
- 바꾸는 상태 — 대화용 장면 0→23. 동석 8사건 + 어머니 단독 1사건. 등록 CG 97→120, 수집 87→87. 대면 초상 109개 중 가장자리에 닿는 소매 14개와 투명 여백 안에서 수직으로 잘린 5개에 한해 외곽 보정. 원본 초상 변경 0. 자동 진행에서 선택 직전 +320ms, 수동·길게 누르기·동작 감소 +0ms.
- 포기 시 잃는 것 — `arc_34_parents_visit` W89~92 집 방문 대신 개찰구. `rel_family_visit_seoul` W152 검증, 방문 거절 시 도착·식사·귀가 0컷. 사별 분기 아버지 0명. 다은 식탁 선택 0 빈 그릇, 1 붉어진 얼굴. 두 갈래 모두 두 번째 문단부터 밤 버스.
- 서사 위치 — 2장 M23 서울역 · 3장 W123 본가, 4장 W152 가족 방문·지연 어머니 표본. 장면 계층 T2 대화, T3 찻잔·손·반찬통. 닫는 것 없음.
- L1 — `CG_ACTING_CHECK_OK active=120 actor_contracts=190 missing=0 stale=0` · `CHAPTER5_GALLERY_INVENTORY_GUARD_OK negatives=83 gallery=21 registry=16 timing=41 paired=5`. 기존 원화 해상도 경고 22건 별도. 새 경고 0건.
- L2 — 동석 109사건, 언어당 341개 조합, 5언어 12,770화면 검사 후 가족 방문 보완. 최종 9사건 45경로×5언어 큰 글씨, 2,150상태, 23컷 전부 표시. 서울행 부모의 두 선택지에서 손을 잡아끄는 묘사 교체. 저장·언어 전환 시 터미널 계절음 유지, 식당 회식음 0. `FAMILY_TABLE_OK languages=5 histories=4 readers=4 restored_pages=80` · `STORY_PRESENCE_CHECK_OK` · `CG_RUNTIME_CHECK_OK`. 현수가 등장하는 서술과 실제 답변을 분리 검사.
- L3 에이전트 대조 — KO 1280×800·EN 960×600 큰 글씨 각 108장. 터미널에서 아들에게 웃는 어머니와 표를 쥔 아버지 사이의 거리, 빈 의자, 복도, 가방, 찻잔 손잡이, 시선과 자막 경계. 두 서울 방문에서 남색 겉옷은 이동 중 복장을 이어 입는다. 창원 자택과 병상 복장은 별도. `docs/DECISIONS.md:205`의 부부 관계 유지. 초상 비교용 109장은 같은 임시 배경에서 구도만 비교.
- 남은 확인 — 실제 기기에서 자동 진행과 직접 넘기기의 체감 차이, 부부 사이의 거리가 읽히는지 확인. 플레이어 감상과 출시 승인은 별도.

### 2026-12-23 · 같은 내무반

아래 네 장은 에이전트가 원본과 1280×800 게임 화면에서 대조했다. 신규 등록분의 판정과 해시는 이 검수에 한한다. 별도 사람 검수나 출시 승인을 뜻하지 않는다.

| Kind | Path | IDs | Size | Alpha | Hash | Verdict | Review |
|---|---|---|---|---|---|---|---|
| Portrait | `assets/characters/npc_jaehyuk_reunion_smile.png` | `jaehyuk_reunion_smile` | 1024x1536 | yes | `a510952703ef` | PASS-B | 12/24 독립 에이전트 검수. 양쪽 보조개, 짧은 밤색 머리, 코트와 목도리. |
| Portrait | `assets/characters/npc_jaehyuk_reunion_mom.png` | `jaehyuk_reunion_mom` | 1024x1536 | yes | `80913a53d094` | PASS-B | 12/24 독립 에이전트 검수. 어머니의 전화를 받으며 숙인 고개와 입을 다문 웃음. |
| Portrait | `assets/characters/npc_jaehyuk_reunion_river.png` | `jaehyuk_reunion_river` | 1024x1536 | yes | `e08315a4df5d` | PASS-B | 12/24 독립 에이전트 검수. 목도리를 건넨 뒤의 옷깃과 한강 바람에 붉어진 코. |
| Background | `assets/cg/jaehyuk_first_train.png` | `jaehyuk_first_train` | 1586x992 | no | `5b329cf139a2` | PASS-B | 12/24 독립 에이전트 검수. 왼쪽 민준의 검은 앞머리와 붉은 목도리, 오른쪽 재혁의 드러난 이마와 어깨동무. |


### 2026-12-23 · 값을 안 본 날

원화의 구도와 인물 정합성을 에이전트가 대조했다. 출시 승인과 사람 검수는 별도다.

| Kind | Path | IDs | Size | Alpha | Hash | Verdict | Review |
|---|---|---|---|---|---|---|---|
| Portrait | `assets/characters/npc_director_jo.png` | `director_jo` | 1024x1536 | yes | `a261ef0f6422` | PASS-B | 둥근 턱과 안경, 회색 외투. 상철과 구별하고 옆선과 양팔을 확인했다. |
| Background | `assets/cg/first_fee_taxi.png` | `first_fee_taxi` | 1586x992 | no | `db94dfa84c93` | PASS-A | 재회 사진의 민준, 밤 한강과 뒷좌석 안전띠. 창틀 위 손목과 손가락, 얼굴을 대조했다. |

## 두 번째 해의 가을과 시험 날

이번 15장은 에이전트가 삽화 원본 세 장과 배경·초상 비교표, 게임의 문단별 연출 검사를 대조했다. 여기서 판정한 범위는 화면에 쓰이는 그림이다. 플레이어 감상과 출시 승인은 따로 남아 있다.

| 종류 | 파일 | 등록 이름 | 크기 | 투명 | Hash | 판정 | 확인한 부분 |
|---|---|---|---|---|---|---|---|
| CG | `assets/cg/story/autumn_hill_v1.png` | `autumn_hill` | 1586x992 | no | `de1a86041aaa` | PASS-A | 계단에 나란히 앉은 높이와 서로를 향한 시선, 지연 손에 든 구두 한 켤레를 확인했다. |
| CG | `assets/cg/story/autumn_lunch_v1.png` | `autumn_lunch` | 1585x992 | no | `847cd007c6af` | PASS-A | 그늘을 만드는 손과 종이, 다은의 어깨와 머리핀, 도시락 양쪽을 잡은 손을 확인했다. |
| CG | `assets/cg/story/autumn_noodles_v1.png` | `autumn_noodles` | 1586x992 | no | `de03cf2fd22d` | PASS-A | 지연의 왼손이 닿은 문과 바닥의 양발, 파란 슬리퍼와 겹쳐 놓은 빈 그릇 두 개를 확인했다. |
| Portrait | `assets/characters/npc_daeun_autumn_button_v1.png` | `daeun_autumn_button` | 1024x1536 | yes | `5debebcb1ee3` | PASS-B | 연둣빛 셔츠의 엇갈린 단추와 무릎 위 두 손, 대화창 아래 가려지는 부분을 확인했다. |
| Portrait | `assets/characters/npc_jiyeon_autumn_exam_v1.png` | `jiyeon_autumn_exam` | 1024x1536 | yes | `a1f4961d3d8c` | PASS-B | 시험장에 멘 가방과 어깨끈을 쥔 두 손을 확인했다. |
| Portrait | `assets/characters/npc_jiyeon_autumn_tear_v1.png` | `jiyeon_autumn_tear` | 1024x1536 | yes | `ddec42ab8017` | PASS-B | 국숫집의 검은 옷, 목걸이와 눈길을 확인했다. |
| Background | `assets/backgrounds/autumn_basement_v1.png` | `autumn_basement` | 1586x992 | no | `ef2fc7945b4e` | PASS-B | 높은 창과 낮은 침구, 출입문이 열리는 방향을 확인했다. |
| Background | `assets/backgrounds/autumn_gate_am_v1.png` | `autumn_gate_am` | 1586x992 | no | `bc345e92dbbc` | PASS-B | 교문 왼쪽에 기다리는 사람들과 닫힌 문을 확인했다. |
| Background | `assets/backgrounds/autumn_gate_open_v1.png` | `autumn_gate_open` | 1585x992 | no | `0f518c6116ba` | PASS-B | 오전의 학교와 같은 위치에서 문이 밀려 열린 모습을 확인했다. |
| Background | `assets/backgrounds/autumn_gate_pm_v1.png` | `autumn_gate_pm` | 1585x992 | no | `c2662a0c910f` | PASS-B | 같은 학교 앞에서 사람이 빠진 자리와 늦은 햇빛을 확인했다. |
| Background | `assets/backgrounds/autumn_jamb_v1.png` | `autumn_jamb` | 1586x992 | no | `ffcb3422b695` | PASS-B | 문틀에 남은 키 표시와 밥상, 이불의 거리를 확인했다. |
| Background | `assets/backgrounds/autumn_plaza_v1.png` | `autumn_plaza` | 1586x992 | no | `f790959baa01` | PASS-B | 점심 삽화와 같은 벤치와 유리 건물, 길의 방향을 확인했다. |
| Background | `assets/backgrounds/autumn_stairs_v1.png` | `autumn_stairs` | 1586x992 | yes | `a72c804eb085` | PASS-B | 언덕의 난간과 벽돌담, 그늘에 남은 계단을 확인했다. |
| Background | `assets/backgrounds/autumn_terminal_v1.png` | `autumn_terminal` | 1586x992 | no | `d93a3870ef4f` | PASS-B | 승강장에 선 버스와 대기석, 점자블록 사이의 거리를 확인했다. |
| Background | `assets/backgrounds/autumn_vacant_v1.png` | `autumn_vacant` | 1585x992 | no | `3225587e9623` | PASS-B | 같은 승강장에서 버스가 떠난 뒤의 빈자리를 확인했다. |

## 2년 차 문손잡이

세 장 모두 본문에 쓰는 삽화다. 원본을 직접 대조한 에이전트의 판정이며 사람의 감상이나 출시 승인은 별도다.

| 종류 | 파일 | 등록 이름 | 크기 | 투명 | Hash | 판정 | 확인한 부분 |
|---|---|---|---|---|---|---|---|
| CG | `assets/cg/story/y2_door_room_v1.png` | `y2_door_room` | 1586x992 | no | `bd14d9c0eced` | PASS-A | 고시원 복도로 이어지는 문틀과 나사 네 개, 손잡이에 걸린 보자기의 매듭을 확인했다. |
| CG | `assets/cg/story/y2_door_home_v1.png` | `y2_door_home` | 1585x992 | no | `1f14559c9b2b` | PASS-A | 이사한 집 쪽 복도에는 옆방의 호수가 없다. 문과 매듭의 위치는 고시원 장면과 같다. |
| CG | `assets/cg/story/y2_door_ward_v1.png` | `y2_door_ward` | 1586x992 | no | `b71a6c2e4344` | PASS-A | 닫힌 병실 문 너머 아버지의 시선과 무릎 위 두 손, 손잡이를 감싼 민준의 오른손을 확인했다. |

## 3년 차 설 밥상

원본과 본문 화면을 대조한 에이전트의 판정이다. 사람의 감상과 출시 승인은 별도다.

| 종류 | 파일 | 등록 이름 | 크기 | 투명 | Hash | 판정 | 확인한 부분 |
|---|---|---|---|---|---|---|---|
| CG | `assets/cg/story/y3_six_bowls_v1.png` | `y3_six_bowls` | 1585x992 | no | `c04d04be40fd` | PASS-A | 민준과 재혁 사이에 앉은 어머니가 밥그릇을 들고 밥을 뜬다. 웃는 세 얼굴과 손, 맞은편 빈 자리의 수저, 뒤쪽 밥솥을 확인했다. |

## 5년 차 신촌 편의점

첫해 편의점 창가와 5년 차 민준 초상을 참고해 생성했다. 왼쪽은 검은 코트의 민준, 오른쪽은 둥근 안경과 올리브색 패딩을 입은 정하진이다.

| 종류 | 파일 | 등록 이름 | 크기 | 투명 | Hash | 판정 | 확인한 부분 |
|---|---|---|---|---|---|---|---|
| CG | `assets/cg/story/y5_tuna.png` | `y5_tuna` | 1586x992 | no | `bbf9c6678af9` | PASS-B | 두 사람의 등이 나란히 굽고 유리에는 각자의 얼굴이 비친다. 두 손에 든 삼각김밥과 하진 옆 캐리어의 크기를 확인했다. |

## 5년 차 언덕 위 집의 밤 (임시)

낮 그림 `rental_viewing.png`를 어둡게 바꾼 파일이다. 새로 그린 밤 그림이 아니며 [교체 목록](LATE_STORY_ASSETS.md)에 남아 있다. 같은 이름으로 바꾸면 이 행도 새 그림으로 다시 판정한다.

| 종류 | 파일 | 등록 이름 | 크기 | 투명 | Hash | 판정 | 확인한 부분 |
|---|---|---|---|---|---|---|---|
| Background | `assets/backgrounds/hill_house_night.png` | `hill_house_night` | 1536x960 | no | `d574e908bb30` | PASS-B | 임시. 창과 마루의 위치가 낮 그림과 같고 밤 장면으로 읽힌다. 새 원화 교체 대상이다. |
