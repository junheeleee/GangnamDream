# 체험판 쉼표 장면 초안과 시간 점프 문구 (Claude, 2026-12-05)

근거: [DEMO_FIXLOG](../DEMO_FIXLOG.md) RC 2026.12.03.3 실플레이 노트 5(급한 호흡)·6(시간 점프 검정 화면).

상태: **문구(§1)는 확정 원고이고 Codex 연출을 기다린다. 쉼표 장면(§2)은 사용자 승인 전 초안이라 배선하지 않는다.**

## 1. 시간 점프 검정 화면 문구 (확정, 5언어)

연출 규격은 노트 6을 따른다. 검정 0.4초 → 문구 페이드 인 0.6초 → 1.2초 유지 → 페이드 아웃 0.6초다. 클릭하면 건너뛰고, 저동작 설정에서는 정지 문구로 보인다. 시간·장소만 쓰고 장면 내용은 예고하지 않는다. 이 네 곳 밖에서는 쓰지 않는다.

| 들어가는 장면 | KO | EN | JA | ZH-CN | ZH-TW |
|---|---|---|---|---|---|
| `story_flashforward` | 어느 새벽 · 강남 | One dawn · Gangnam | ある夜明け・カンナム | 某个凌晨 · 江南 | 某個凌晨 · 江南 |
| `story_arrival` | 2026년 1월 · 신촌 | January 2026 · Shinchon | 2026年1月・新村 | 2026年1月 · 新村 | 2026年1月 · 新村 |
| `story_knee_door` | 6년 전 · 창원 | Six years earlier · Changwon | 6年前・昌原 | 6年前 · 昌原 | 6年前 · 昌原 |
| `story_last_payment_wait` | 하루 전 · 서울 | The day before · Seoul | 前日・ソウル | 前一天 · 首尔 | 前一天 · 首爾 |

- `story_last_payment_wait`는 회상에서 돌아오는 장면이다. 본문 첫 문장이 "어제 오후"라서, 문구는 "하루 전"으로 겹침을 피한다.
- 지명 표기는 각 언어 본문과 같다(EN Shinchon, JA 新村/昌原, ZH 新村/昌原).

## 2. 달마다 쉼표 장면 초안 (사용자 승인 대기, KO·EN)

원칙은 네 가지다.
- 선택 없이 서너 문단이다.
- 효과·플래그·관계 변화가 없다.
- 체험판에 이미 있는 장소 원화만 쓴다.
- 새 인물·직업·관계를 발명하지 않는다.

배치는 그 달 압박 장면 사이에서 예정 사건이 없는 주다(Codex가 실제 빈 주를 고른다). 승인되면 JA·ZH 번역과 데모 지문을 같은 커밋에서 맞춘다.

### M01 1월 · 공용 냉장고 (`goshiwon_hallway`)

밤 열한 시, 고시원 공용 냉장고 문을 열었다. 칸마다 이름을 쓴 테이프가 붙어 있었다. {name}의 칸에는 반쯤 남은 김치통과 달걀 두 개가 있었다.

복도 끝 방에서 누군가 라디오를 작게 틀어 놓았다. 내일 아침은 영하 9도라고 했다. {name}은 달걀 하나를 꺼냈다가 도로 넣었다. 내일 아침 몫이었다.

냉장고 문이 닫히자 복도 형광등이 한 번 깜빡였다.

> At eleven at night, he opened the shared refrigerator in the gosiwon. Every shelf had a strip of tape with a name on it. On {name}'s shelf: a half-empty kimchi tub and two eggs.
>
> Someone at the end of the hall had a radio on low. Tomorrow morning would be minus nine. {name} took out an egg, then put it back. That one was for tomorrow.
>
> When the refrigerator door shut, the hallway light flickered once.

### M02 2월 · 비 그친 정류장 (`sinchon_bus_stop_after_rain_night`)

비가 그친 뒤의 정류장 의자는 아직 젖어 있었다. {name}은 앉지 않고 서 있었다. 전광판의 '곧 도착'이 세 번째로 '7분'으로 바뀌었다.

옆에 선 사람이 붕어빵 봉투를 가슴께에 안고 있었다. 단팥 냄새가 젖은 아스팔트 냄새 사이로 왔다. {name}은 주머니 속 동전을 손끝으로 세다가 손을 뺐다.

버스가 왔다. 봉투를 안은 사람이 먼저 탔다.

> The bench at the stop was still wet after the rain. {name} stood instead. For the third time, "Arriving" on the display turned back into "7 min."
>
> The person beside him held a paper bag of bungeoppang, fish-shaped red-bean pastries, against their chest. Sweet red bean drifted through the smell of wet asphalt. {name} counted the coins in his pocket with his fingertips, then took his hand out.
>
> The bus came. The person with the bag got on first.

### M03 3월 · 열린 복도 창 (`goshiwon_hallway`)

3월 첫 주, 복도 끝 창문이 처음으로 열려 있었다. 누가 열어 둔 건지는 몰랐다.

찬 공기 사이로 어디선가 섬유유연제 냄새가 섞여 들어왔다. 겨우내 닫혀 있던 창틀에 먼지가 한 줄로 쌓여 있었다.

{name}은 방문 앞에서 잠깐 서 있다가, 겉옷 지퍼를 끝까지 올리지 않고 계단을 내려갔다.

> The first week of March, the window at the end of the hall was open for the first time. No one knew who had opened it.
>
> Fabric softener from somewhere came in with the cold air. A single line of winter dust lay along the frame.
>
> {name} stood at his door a moment, then went down the stairs without zipping his jacket all the way up.

### M04 4월 · 편의점 앞 의자 (`convenience_store_exterior_afternoon_v1`)

편의점 앞 플라스틱 의자에 앉아 컵라면 뚜껑을 눌러 두었다. 길 건너 가로수에서 꽃잎이 하나씩 떨어졌다.

하나가 뚜껑 위에 내려앉았다. {name}은 털지 않고 기다렸다.

뚜껑을 열자 꽃잎이 국물 위로 떠올랐다. 그는 젓가락으로 그것을 건져 의자 다리 옆에 놓았다.

> He sat on a plastic chair outside the convenience store, pressing down the lid of a cup of ramyeon. Across the street, petals fell from the trees one at a time.
>
> One landed on the lid. {name} left it there and waited.
>
> When he lifted the lid, the petal floated on the broth. He fished it out with his chopsticks and set it beside the chair leg.

### M05 5월 · 덜 마른 셔츠 (`goshiwon_room`)

5월 저녁, 방 안 건조대에 셔츠 두 장이 걸려 있었다. 바람이 들지 않는 방이라 마르는 데 이틀이 걸렸다.

{name}은 소매 끝을 손가락으로 집어 보았다. 아직 차가웠다. 내일 입을 건 오른쪽 것이었다.

그는 두 셔츠의 자리를 바꿔, 오른쪽 것을 선풍기 앞으로 돌려 놓았다.

> On a May evening, two shirts hung on the drying rack in his room. With no draft, they took two days to dry.
>
> {name} pinched the end of a sleeve. Still cold. The one on the right was for tomorrow.
>
> He swapped them, turning the right one to face the fan.

### M06 6월 · 장마 전 계단 (`convenience_store_night_steps_v1`)

편의점 앞 계단에 앉아 캔커피를 땄다. 공기가 눅눅했다. 계산대 라디오가 다음 주부터 장마라고 했다.

낮에 달궈진 아스팔트에서 열기가 아직 올라왔다. 자동문이 열릴 때마다 냉기가 발목을 스쳤다.

캔이 빈 뒤에도 {name}은 바로 일어나지 않았다. 문이 두 번 더 열리고 닫혔다.

> He sat on the steps outside the convenience store and cracked open a can of coffee. The air was heavy. The radio at the counter said the monsoon would start next week.
>
> Heat still rose off the asphalt from the afternoon. Every time the automatic doors opened, cold air brushed his ankles.
>
> Even after the can was empty, {name} didn't get up right away. The doors opened and closed twice more.

## 2-2. 7~12월 쉼표 장면 초안 (1년 체험판, 승인 대기, KO·EN)

이사(M08) 뒤에는 플레이어마다 집이 다르다. 그래서 집 안이 아니라 공통 장소(편의점·정류장)를 쓴다. M02 붕어빵과 M11 붕어빵은 1년의 작은 변화를 보여 주는 짝이다.

### M07 7월 · 복도의 젖은 우산 (`goshiwon_hallway`)

장마 셋째 날, 고시원 복도 벽을 따라 젖은 우산이 줄지어 서 있었다. 방마다 하나씩, 펴지 못한 채 물을 떨궜다.

{name}은 자기 우산을 맨 끝에 세웠다. 바닥에 고인 물이 앞 우산들의 물과 이어져 문 쪽으로 흘렀다.

누군가 휴지 몇 장을 물길 위에 깔아 두었다. 휴지는 금세 투명해졌다.

> On the third day of the monsoon, wet umbrellas stood in a row along the gosiwon hallway. One for each room, all dripping, none opened to dry.
>
> {name} stood his at the end of the line. The water pooling beneath it joined the water from the others and ran toward the door.
>
> Someone had laid a few tissues across the little stream. They went clear almost at once.

### M08 8월 · 편의점 얼음 컵 (`convenience_store_night_v2`)

자정이 넘어도 편의점 냉동고 앞이 가장 시원했다. {name}은 얼음 컵 하나를 들고 그 앞에서 조금 오래 서 있었다.

계산대 직원이 고개를 들지 않은 채 말했다. "봉투 필요하세요?"

"아니요." 얼음 컵이 손바닥에 들러붙었다. 문을 나서자 습기가 다시 목에 감겼다.

> Even after midnight, the freezer case was the coolest spot in the store. {name} held a cup of ice and stood in front of it a little too long.
>
> The clerk didn't look up. "Need a bag?"
>
> "No." The cup stuck to his palm. Out the door, the humidity wrapped around his neck again.

### M09 9월 · 명절 선물세트 (`convenience_store_afternoon_v1`)

편의점 입구에 명절 선물세트가 탑처럼 쌓여 있었다. 맨 아래 상자에는 '부모님께'라는 띠지가 둘러져 있었다.

{name}은 그 앞을 한 번 지나쳤다가 돌아와 가격표를 봤다. 휴대폰을 꺼내 아버지 번호를 눌렀다가, 통화 버튼 대신 화면을 껐다.

계산대에서 그는 컵라면 하나만 내밀었다. 선물세트 탑은 그대로였다.

> Holiday gift sets were stacked like a tower at the store entrance. The bottom box wore a band that said "For Your Parents."
>
> {name} walked past it once, then came back and read the price tag. He took out his phone and pulled up his father's number, then turned the screen off instead of calling.
>
> At the register he set down a single cup of ramyeon. The tower of gift sets stayed where it was.

### M10 10월 · 정류장의 낙엽 (`sinchon_bus_stop_after_rain_night`)

정류장 의자 밑으로 젖은 은행잎이 몰려 있었다. 버스가 설 때마다 바람이 그것들을 반쯤 들었다가 내려놓았다.

{name}은 의자에 앉았다. 봄에는 젖어서 앉지 못했던 의자였다.

전광판에 '3분'이 떴다. 그는 이어폰을 한쪽만 끼고 기다렸다.

> Wet ginkgo leaves had gathered under the bench at the stop. Every time a bus pulled in, the wind lifted them halfway and set them down again.
>
> {name} sat down. In spring, the bench had been too wet to sit on.
>
> The display read "3 min." He put one earbud in and waited.

### M11 11월 · 붕어빵 한 봉지 (`sinchon_bus_stop_after_rain_night`)

정류장 옆에 붕어빵 트럭이 다시 섰다. 2월에 봤던 그 트럭이었다.

{name}은 주머니 속 동전을 세지 않았다. "세 개요." 종이봉투가 손바닥을 데웠다.

버스가 오기 전에 하나를 먹었다. 단팥이 생각보다 뜨거웠다.

> The bungeoppang truck was back beside the bus stop. The same one he'd seen in February.
>
> {name} didn't count the coins in his pocket. "Three, please." The paper bag warmed his palm.
>
> He ate one before the bus came. The red bean was hotter than he expected.

### M12 12월 · 첫눈 (`convenience_store_exterior_first_snow`)

편의점 차양 아래로 첫눈이 비스듬히 들이쳤다. 직원이 빗자루로 입구 앞을 쓸었다가, 금세 다시 하얘진 바닥을 보고 웃었다.

{name}은 차양 밑에 서서 눈이 쌓이는 속도를 봤다. 휴대폰을 꺼내 사진을 찍었다. 보낼 사람을 고르다가 그냥 사진첩에 두었다.

> The first snow slanted in under the convenience store awning. The clerk swept the entrance, then laughed when the ground went white again almost at once.
>
> {name} stood under the awning and watched how fast it was piling up. He took a photo. He scrolled through who to send it to, then left it in his camera roll.

## 4. 공용 냉장고 이름 테이프 회수 (M08 퇴실 장면에 넣을 문단, 승인 대기)

M01 쉼표 장면의 '칸마다 이름 테이프'를 회수한다. 고시원 퇴실 장면의 마지막 문단 앞에 넣는다.

> KO: 짐을 다 뺀 뒤 {name}은 공용 냉장고 문을 한 번 더 열었다. 자기 칸에는 빈 김치통 하나만 남아 있었다. 칸 앞에 붙은 이름 테이프를 손톱으로 긁어 뗐다. 끈적한 자국이 네모나게 남았다. 옆 칸 테이프의 '현수'라는 글씨는 그대로였다.
>
> EN: After the last box was out, {name} opened the shared refrigerator one more time. All that was left on his shelf was an empty kimchi tub. He scratched the name tape off the shelf edge with his thumbnail. It left a sticky rectangle behind. On the next shelf, the tape that said "Hyunsu" was still there.

현수가 같은 시기에 고시원을 떠나는 경로라면 마지막 문장은 "옆 칸도 비어 있었다"로 바꾼다. 조건은 현수 퇴실 사실이 읽는다.

## 3. 승인 뒤 할 일

- Claude는 JA·ZH-CN·ZH-TW 번역, 번역 영수증, 데모 지문(텍스트·의미 핀), 분량 기준선을 맡는다.
- Codex는 각 달 빈 주에 배선한다. 원화는 위 기존 배경을 쓰고, 장소음은 기존 고시원·정류장·편의점을 재사용한다. 1선택 자동 확정 전환(노트 4)이 이 장면에서 튀지 않는지 확인한다.
- 측정은 첫 플레이어 체험판 시간 실측 하나다. 목표는 20~25분이고, 개발자 10분은 기준으로 쓰지 않는다.
