# 체험판 쉼표 장면 초안과 시간 점프 문구 (Claude, 2026-12-05)

근거: [DEMO_FIXLOG](../DEMO_FIXLOG.md) RC 2026.12.03.3 실플레이 노트 5(급한 호흡)·6(시간 점프 검정 화면).

상태: **문구(§1)는 적용됐다(Codex `c33d959a2`). 쉼표 장면은 사용자 승인(12-05 "2 쉼표넣어")을 받았다. 확정분 7개와 냉장고 회수 문단의 5언어는 §5에 있다.**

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

{name}은 의자에 앉았다. 겨울에는 젖어서 앉지 못했던 의자였다.

전광판에 '3분'이 떴다. 그는 이어폰을 한쪽만 끼고 기다렸다.

> Wet ginkgo leaves had gathered under the bench at the stop. Every time a bus pulled in, the wind lifted them halfway and set them down again.
>
> {name} sat down. In winter, the bench had been too wet to sit on.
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

## 5. 승인 확정분 — 5언어 (2026-12-05 사용자 승인)

1년 체험판의 길이 추정(첫 플레이어 50~75분, 영화 설계 §6④) 때문에 12개를 다 넣지 않는다. **짝(설정→회수)이 있거나 비어 있는 달을 채우는 7개**만 넣는다.

| 월 | 장면 | 배경 | 남기는 이유 |
|---|---|---|---|
| M01 | 공용 냉장고 | `goshiwon_hallway` | M08 이름 테이프 회수의 설정 |
| M02 | 비 그친 정류장 | `sinchon_bus_stop_after_rain_night` | M10 의자·M11 붕어빵의 설정 |
| M07 | 복도의 젖은 우산 | `goshiwon_hallway` | 고시원 마지막 계절, 퇴실 전 공간 |
| M09 | 명절 선물세트 | `convenience_store_afternoon_v1` | 아버지 줄기(통화를 못 거는 손) |
| M10 | 정류장의 낙엽 | `sinchon_bus_stop_after_rain_night` | M02 젖은 의자의 회수, 빈 달 |
| M11 | 붕어빵 한 봉지 | `sinchon_bus_stop_after_rain_night` | M02 동전의 회수, 빈 달 |
| M12 | 첫눈 | `convenience_store_exterior_first_snow` | 절정 직전의 숨 |

보류하는 5개는 M03 열린 복도 창, M04 꽃잎 컵라면, M05 덜 마른 셔츠, M06 장마 전 계단, M08 얼음 컵이다. 첫 플레이어 실측에서 시간이 남으면 다시 넣는다. 원고는 §2·§2-2에 그대로 둔다.

수량 검사를 위해 원문의 숫자(영하 9도, 7분, 3분, 2월)는 모든 언어에서 아라비아 숫자로 맞췄다. 지명·음식은 각 언어 본문 표기를 따른다(JA コシウォン·プンオパン, ZH 考试院/考試院·鲫鱼饼/鯽魚餅).

### M01 · 공용 냉장고

- **JA:** 夜十一時、コシウォンの共用冷蔵庫を開けた。段ごとに名前を書いたテープが貼ってあった。{name}の段には、半分残ったキムチの容器と卵が二つ。\n\n廊下の奥の部屋で、誰かがラジオを小さくつけていた。明日の朝は氷点下9度だという。{name}は卵を一つ取り出しかけて、元に戻した。明日の朝の分だった。\n\n冷蔵庫の扉が閉まると、廊下の蛍光灯が一度ちらついた。
- **ZH-CN:** 晚上十一点，他打开考试院的公用冰箱。每一层都贴着写了名字的胶带。{name}那层放着半盒泡菜和两个鸡蛋。\n\n走廊尽头的房间里，有人把收音机开得很小声。说明天早上零下9度。{name}拿出一个鸡蛋，又放了回去。那是明天早上的份。\n\n冰箱门一关，走廊的日光灯闪了一下。
- **ZH-TW:** 晚上十一點，他打開考試院的公用冰箱。每一層都貼著寫了名字的膠帶。{name}那層放著半盒泡菜和兩顆雞蛋。\n\n走廊盡頭的房間裡，有人把收音機開得很小聲。說明天早上零下9度。{name}拿出一顆雞蛋，又放了回去。那是明天早上的份。\n\n冰箱門一關，走廊的日光燈閃了一下。

### M02 · 비 그친 정류장

- **JA:** 雨上がりの停留所のベンチは、まだ濡れていた。{name}は座らずに立っていた。電光掲示板の「まもなく到着」が、三度目に「7分」へ戻った。\n\n隣に立つ人が、プンオパン（あんこ入りの魚形の焼き菓子）の紙袋を胸に抱えていた。あんこの匂いが、濡れたアスファルトの匂いの間から漂ってきた。{name}はポケットの小銭を指先で数え、手を出した。\n\nバスが来た。紙袋を抱えた人が先に乗った。
- **ZH-CN:** 雨停后的公交站，长椅还是湿的。{name}没坐，站着等。电子屏上的“即将到站”第三次跳回了“7分钟”。\n\n旁边的人把一袋鲫鱼饼抱在胸前。红豆馅的甜味从湿柏油路的气味里飘过来。{name}用指尖数了数口袋里的硬币，又把手抽了出来。\n\n公交车来了。抱着纸袋的人先上了车。
- **ZH-TW:** 雨停後的公車站，長椅還是濕的。{name}沒坐，站著等。電子看板上的「即將到站」第三次跳回「7分鐘」。\n\n旁邊的人把一袋鯽魚餅抱在胸前。紅豆餡的甜味從濕柏油路的氣味裡飄過來。{name}用指尖數了數口袋裡的硬幣，又把手抽了出來。\n\n公車來了。抱著紙袋的人先上了車。

### M07 · 복도의 젖은 우산

- **JA:** 梅雨に入って三日目、コシウォンの廊下の壁に沿って濡れた傘が並んでいた。部屋ごとに一本ずつ、広げて乾かされることもなく水を垂らしていた。\n\n{name}は自分の傘を列の端に立てた。足もとにたまった水が前の傘の水とつながり、ドアのほうへ流れていった。\n\n誰かがその細い流れの上にティッシュを何枚か敷いていた。ティッシュはすぐに透き通った。
- **ZH-CN:** 雨季的第三天，考试院走廊的墙边排着一排湿伞。每个房间一把，都没撑开晾，只是往下滴水。\n\n{name}把自己的伞立在最末尾。伞下积的水和前面那些伞的水连在一起，往门口流去。\n\n有人在那条细细的水流上铺了几张纸巾。纸巾很快就变得透明。
- **ZH-TW:** 雨季的第三天，考試院走廊的牆邊排著一排濕傘。每個房間一把，都沒撐開晾，只是往下滴水。\n\n{name}把自己的傘立在最末尾。傘下積的水和前面那些傘的水連在一起，往門口流去。\n\n有人在那條細細的水流上鋪了幾張衛生紙。衛生紙很快就變得透明。

### M09 · 명절 선물세트

- **JA:** コンビニの入口に、秋夕（チュソク）の贈答セットが塔のように積まれていた。いちばん下の箱には「ご両親へ」という帯が巻かれていた。\n\n{name}は一度その前を通り過ぎてから戻り、値札を見た。携帯電話を出して父の番号を開いたが、通話ボタンではなく画面を消した。\n\nレジで彼が差し出したのは、カップ麺ひとつだけだった。贈答セットの塔はそのままだった。
- **ZH-CN:** 便利店门口，节日礼盒堆得像一座塔。最底下的盒子缠着一条“送给父母”的腰封。\n\n{name}从前面走过一次，又折回来看了价签。他掏出手机，点开父亲的号码，最后没按通话键，而是熄了屏。\n\n结账时，他只放下了一碗杯面。礼盒堆成的塔原样立在那里。
- **ZH-TW:** 便利商店門口，節日禮盒堆得像一座塔。最底下的盒子繞著一條「送給父母」的腰封。\n\n{name}從前面走過一次，又折回來看了價格標籤。他拿出手機，點開父親的號碼，最後沒按通話鍵，而是關掉了螢幕。\n\n結帳時，他只放下一碗泡麵。禮盒堆成的塔原樣立在那裡。

### M10 · 정류장의 낙엽

- **JA:** 停留所のベンチの下に、濡れたイチョウの葉が吹き寄せられていた。バスが止まるたびに、風がそれを半分持ち上げては下ろした。\n\n{name}はベンチに座った。冬には濡れていて座れなかったベンチだった。\n\n電光掲示板に「3分」と出た。彼は片耳だけイヤホンをして待った。
- **ZH-CN:** 公交站长椅下堆着湿透的银杏叶。每有公交车停下，风就把它们掀起一半，又放下。\n\n{name}在长椅上坐下。冬天时，这张长椅湿得没法坐。\n\n电子屏上跳出“3分钟”。他只戴上一边耳机，等着。
- **ZH-TW:** 公車站長椅下堆著濕透的銀杏葉。每有公車停下，風就把它們掀起一半，又放下。\n\n{name}在長椅上坐下。冬天時，這張長椅濕得沒法坐。\n\n電子看板跳出「3分鐘」。他只戴上一邊耳機，等著。

### M11 · 붕어빵 한 봉지

- **JA:** 停留所の横に、プンオパンの屋台トラックがまた止まっていた。2月に見た、あのトラックだった。\n\n{name}はポケットの小銭を数えなかった。「三つください」紙袋が手のひらを温めた。\n\nバスが来る前に一つ食べた。あんこは思ったより熱かった。
- **ZH-CN:** 公交站旁边，那辆鲫鱼饼小货车又停在那里了。正是2月见过的那一辆。\n\n{name}没数口袋里的硬币。“要三个。”纸袋把手心焐热了。\n\n公交车来之前，他吃了一个。红豆馅比想象中烫。
- **ZH-TW:** 公車站旁邊，那輛鯽魚餅小貨車又停在那裡了。正是2月見過的那一輛。\n\n{name}沒數口袋裡的硬幣。「要三個。」紙袋把手心焐熱了。\n\n公車來之前，他吃了一個。紅豆餡比想像中燙。

### M12 · 첫눈

- **JA:** コンビニのひさしの下に、初雪が斜めに吹き込んだ。店員がほうきで入口の前を掃き、すぐにまた白くなった地面を見て笑った。\n\n{name}はひさしの下に立ち、雪が積もる速さを眺めた。携帯電話を出して写真を撮った。送る相手を選びかけて、そのまま写真フォルダに残した。
- **ZH-CN:** 初雪斜斜地飘进便利店的遮雨棚下。店员拿扫帚扫了扫门口，见地面转眼又白了，笑了出来。\n\n{name}站在棚下，看着雪积起来的速度。他掏出手机拍了张照。挑了一会儿要发给谁，最后还是留在了相册里。
- **ZH-TW:** 初雪斜斜地飄進便利商店的遮雨棚下。店員拿掃帚掃了掃門口，看地面轉眼又白了，笑了出來。\n\n{name}站在棚下，看著雪積起來的速度。他拿出手機拍了張照。挑了一會兒要傳給誰，最後還是留在了相簿裡。

### M08 퇴실 · 공용 냉장고 이름 테이프 회수 문단

- **JA:** 荷物をすべて運び出したあと、{name}は共用冷蔵庫の扉をもう一度開けた。自分の段には、空のキムチの容器が一つ残っているだけだった。段の前に貼られた名前のテープを爪で剥がした。べたついた四角い跡が残った。隣の段のテープの「ヒョンス」という文字は、そのままだった。
- **ZH-CN:** 东西全部搬走后，{name}又打开了一次公用冰箱。他那层只剩一个空泡菜盒。他用指甲把那层前面的名字胶带抠了下来，留下一块黏糊糊的方形印子。隔壁那层胶带上写的“Hyunsu”还在原处。
- **ZH-TW:** 東西全部搬走後，{name}又打開了一次公用冰箱。他那層只剩一個空泡菜盒。他用指甲把那層前面的名字膠帶摳了下來，留下一塊黏黏的方形痕跡。隔壁那層膠帶上寫的「Hyunsu」還在原處。

현수가 같은 시기에 고시원을 떠난 경로에서는 마지막 문장을 바꾼다. KO "옆 칸도 비어 있었다." / EN "The next shelf was empty too." / JA 「隣の段も空だった。」 / ZH-CN “隔壁那层也空了。” / ZH-TW 「隔壁那層也空了。」

**배선 규칙(Codex):** 쉼표 장면은 선택 없는 장면이다. 효과·플래그·관계 변화가 없고, 그 달 예정 사건이 없는 주에만 놓는다. 1선택 자동 확정 전환(노트 4)이 생기지 않도록 선택 레일 없이 "계속"으로 넘어간다. 데모 텍스트·의미 핀과 번역 영수증은 Claude가 병합 직후 갱신한다.
