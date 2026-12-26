# 그 화면만 보고는 뜻을 알 수 없는 회상 문장 (Claude, 2026-12-23)

사용자가 「다시 돈을 걸까?」 창에서 “그때 하던 계산은 똑같다”가 무슨 말인지 모르겠다고 짚었다. 같은 유형을 찾으려고 `locale/`에서 ‘그날, 그때, 그 말’처럼 앞일을 가리키는 짧은 한국어 문장 876개를 뽑아 읽었다. 그중 앞뒤 화면을 함께 확인해도 뜻이 통하지 않는 9개를 고쳤다. 조건과 동작은 그대로다.

**읽는 기준.** 회상 문장은 그 화면만 보고 누구와 있었던 무슨 일인지 알 수 있어야 한다. 몇 년 전 장면을 기억해야만 풀리면 고친다. 바로 앞 문단이 설명해 주는 문장은 그대로 둔다.

### `year_five_choices.json` · `saved_pause`

- 문제: 무슨 봉투이고 무슨 계산인지 없다
- 지금: 봉투를 맡긴 날, 은행에서 나오면서 이번이 마지막이라고 했다. 지금 손에 든 돈은 달라도 그때 하던 계산은 똑같다.
- 바꿈: 도박으로 딴 돈을 은행에 맡기던 날, 이제 끝이라고 생각했다. 그런데 또 ‘한 번만 더’를 생각하고 있다.

### `year_five_choices.json` · `bank_before_loss`

- 문제: 같은 봉투. 무엇이 끝인지 없다
- 지금: 봉투를 맡기고 나오면서 이제 끝이라고 생각했다. 그런데 그 뒤로도 거래 내역은 한참 이어졌다.
- 바꿈: 도박으로 딴 돈을 은행에 맡기고 나오면서 이제 끝이라고 생각했다. 그런데 거래 내역에는 그 뒤에도 돈을 건 날이 한참 이어졌다.

### `year_five_choices.json` · `left_envelope`

- 문제: 무엇을 올해만 더 하는지, 왜 빈 봉투인지 없다
- 지금: 올해만 더 해 보자고 빈 봉투를 서랍에 넣었다. 다시 꺼내 보니 접힌 자리만 반질반질했다.
- 바꿈: 딴 돈을 은행에 맡기려고 산 봉투는 비운 채로 서랍에 넣었다. 올해까지만 더 걸기로 했다. 다시 꺼내 보니 접힌 자리만 반질반질했다.

### `year_three_choices.json` · `enough`

- 문제: ‘그 말’이 상철의 사과라는 말이 없다
- 지금: 상철의 번호에서 손가락이 멎었다. 그 말 한마디면 됐다고 한 건 민준이었다. 통화 버튼에서 손을 뗐다.
- 바꿈: 상철의 번호에서 손가락이 멎었다. 미안하다는 말 한마디면 됐다고 한 건 민준이었다. 통화 버튼에서 손을 뗐다.

### `year_three_choices.json` · `silence`

- 문제: ‘묻겠다’가 질문으로도 읽힌다
- 지금: 상철의 대화창을 열었다. ‘그날 물어보려던 건’까지 쓰고 지웠다. 그대로 묻겠다고 물잔을 든 사람이 자기였다.
- 바꿈: 상철의 대화창을 열었다. ‘그날 물어보려던 건’까지 쓰고 지웠다. 아버지 일을 더 캐묻지 않겠다고 한 사람은 자기였다.

### `year_three_choices.json` · `turned`

- 문제: 경마장에 갔다가 돌아온 이야기인 줄 알 수 없다
- 지금: 지난주 메모에는 말 이름을 한 줄도 적지 않았다. 민준은 그날 비워 둔 칸에 이번 주 장 볼 목록을 적었다.
- 바꿈: 지난번 토요일엔 마권을 사지 않고 돌아왔다. 민준은 경마에 쓴 돈을 적으려고 비워 둔 칸에 이번 주 장 볼 목록을 적었다.

### `year_three_choices.json` · `passed`

- 문제: 무슨 빈자리인지 없다
- 지금: 지난번 빈자리는 그대로 두고 왔다. 민준은 그날 비워 둔 장부 한 칸에 이번 주 장 볼 목록을 썼다.
- 바꿈: 지난번엔 칩을 바꾸지 않고 돌아왔다. 민준은 도박에 쓴 돈을 적으려고 비워 둔 칸에 이번 주 장 볼 목록을 썼다.

### `after_choice.json` · `outside_1`

- 문제: 누가 무슨 말에 됐다고 했는지 없다
- 지금: 그 말 한마디면 됐다고 했다. 말뜻을 확인하듯 상철이 이쪽을 봤다. 카페를 나오면서 민준이 제일 먼저 한 일은 방금 한 대답이 정말 내 뜻이 맞는지 되묻는 일이었다.
- 바꿈: 상철이 미안하다고 했을 때 민준은 그 말 한마디면 됐다고 했다. 말뜻을 확인하듯 상철이 이쪽을 봤다. 카페를 나오면서 민준은 그 대답이 정말 진심이었는지부터 생각했다.

### `year_one_continuity.json` · `echo_arc_36_trust_crack_1`

- 문제: ‘그 사람’이 누구인지 없고 문장이 끊긴다
- 지금: 그 사람이 말했던 사정을 집에서 한 번 더 적어 봤다. 들은 얘기는 두 줄이었다. 그 사람이 자기 이름으로는 왜 안 되는지, 그 다음 줄에 쓸 말은 없었다. 펜을 내려놨다.
- 바꿈: 이름을 빌려 달라던 사람의 사정을 집에서 한 번 더 적어 봤다. 두 줄이면 끝났다. 왜 자기 이름으로는 못 하는지는 끝내 듣지 못했다. 펜을 내려놨다.

## 화면을 보고 정할 것 (Codex)

아래 다섯 줄은 어떤 글 옆에 뜨는지에 따라 읽힐 수도 있어 고치지 않았다. 실제 화면에서 홀로 뜨면 알려 준다. Claude가 다시 쓴다.

- `year_five_choices.json`: `autumn_team0`, `autumn_team1`, `autumn_changed1`
- `life_review.json`: `repay0`, `loss0`

## 넣을 때

- 길어진 문장이 있다. 창과 수첩 칸에 다 들어가는지 다섯 언어로 확인한다.
- 이번에 읽은 것은 `locale/`의 짧은 회상 문장이다. `content/events/`의 기억별 문단(약 525개)은 아직 이 기준으로 읽지 않았다.

## 다섯 언어 원문

```json
{
 "year_five_choices": {
  "saved_pause": {
   "ko": "도박으로 딴 돈을 은행에 맡기던 날, 이제 끝이라고 생각했다. 그런데 또 ‘한 번만 더’를 생각하고 있다.",
   "en": "The day I put my winnings in the bank, I thought I was done gambling. Now I’m thinking “just one more” again.",
   "ja": "ギャンブルで勝った金を銀行に預けた日、もう終わりだと思った。なのにまた「あと一回だけ」と考えている。",
   "zh-CN": "把赌赢的钱存进银行那天，我以为自己不会再赌了。可现在又在想“再来一次就好”。",
   "zh-TW": "把賭贏的錢存進銀行那天，我以為自己不會再賭了。可現在又在想「再來一次就好」。"
  },
  "bank_before_loss": {
   "ko": "도박으로 딴 돈을 은행에 맡기고 나오면서 이제 끝이라고 생각했다. 그런데 거래 내역에는 그 뒤에도 돈을 건 날이 한참 이어졌다.",
   "en": "When I left the bank after depositing my winnings, I thought I was done gambling. On the statement, the bets went on for another page.",
   "ja": "ギャンブルで勝った金を銀行に預けて出たとき、これで終わりだと思った。明細には、そのあとも賭けた日が長く続いていた。",
   "zh-CN": "把赌赢的钱存好，走出银行时，我以为自己不会再赌了。可明细上，后面还有长长一串下注记录。",
   "zh-TW": "把賭贏的錢存好，走出銀行時，我以為自己不會再賭了。可明細上，後面還有一長串下注紀錄。"
  },
  "left_envelope": {
   "ko": "딴 돈을 은행에 맡기려고 산 봉투는 비운 채로 서랍에 넣었다. 올해까지만 더 걸기로 했다. 다시 꺼내 보니 접힌 자리만 반질반질했다.",
   "en": "I’d bought an envelope to take my winnings to the bank. It went into the drawer empty. I’d gamble until the end of the year and no longer. When I took it out again, the crease was worn smooth.",
   "ja": "勝った金を銀行に預けようと買った封筒は、空のまま引き出しに入れた。賭けるのは今年いっぱいまでと決めた。また出してみると、折り目だけが光っていた。",
   "zh-CN": "本来买了个信封，想把赢的钱存进银行，最后却空着收进了抽屉。我决定只再赌到年底。再拿出来时，折痕都磨亮了。",
   "zh-TW": "本來買了個信封，想把贏的錢存進銀行，最後卻空著收進了抽屜。我決定只再賭到年底。再拿出來時，摺痕都磨亮了。"
  }
 },
 "year_three_choices": {
  "enough": {
   "ko": "상철의 번호에서 손가락이 멎었다. 미안하다는 말 한마디면 됐다고 한 건 민준이었다. 통화 버튼에서 손을 뗐다.",
   "en": "His thumb stopped at Sangchul’s number. Sangchul had said he was sorry, and Minjun was the one who’d told him that was enough. He lifted his thumb off Call.",
   "ja": "サンチョルの番号で指が止まった。すまないの一言で十分だと言ったのは自分だ。発信ボタンから指を離した。",
   "zh-CN": "手指停在相哲的号码上。当初相哲道了歉，说有那一句就够了的人是他自己。他松开了通话键。",
   "zh-TW": "手指停在相哲的號碼上。當初相哲道了歉，說有那一句就夠了的人是他自己。他鬆開了通話鍵。"
  },
  "silence": {
   "ko": "상철의 대화창을 열었다. ‘그날 물어보려던 건’까지 쓰고 지웠다. 아버지 일을 더 캐묻지 않겠다고 한 사람은 자기였다.",
   "en": "He opened Sangchul’s chat, typed “What I wanted to ask that day,” then erased it. He was the one who’d said he wouldn’t ask any more about what happened to his father.",
   "ja": "サンチョルとのトークに「あの日聞きたかったのは」と打って消した。父のことはもう聞かないと言ったのは自分だった。",
   "zh-CN": "他打开和相哲的聊天，打下“那天我想问的是”，又删掉了。说不再追问父亲那件事的人是他自己。",
   "zh-TW": "他打開和相哲的對話，打下「那天我想問的是」，又刪掉了。說不再追問父親那件事的人是他自己。"
  },
  "turned": {
   "ko": "지난번 토요일엔 마권을 사지 않고 돌아왔다. 민준은 경마에 쓴 돈을 적으려고 비워 둔 칸에 이번 주 장 볼 목록을 적었다.",
   "en": "That last Saturday, he’d turned back without buying a betting slip. In the space he’d left for racing money, he wrote this week’s shopping list.",
   "ja": "この前の土曜は馬券を買わずに引き返した。競馬に使った金を書くつもりで空けておいた欄に、今週の買い物を書いた。",
   "zh-CN": "上回那个星期六，他没买马票就回来了。本来留着记赛马开销的那一栏，他写上了这周的购物清单。",
   "zh-TW": "上次那個星期六，他沒買馬票就回來了。本來留著記賽馬開銷的那一欄，他寫上了這週的購物清單。"
  },
  "passed": {
   "ko": "지난번엔 칩을 바꾸지 않고 돌아왔다. 민준은 도박에 쓴 돈을 적으려고 비워 둔 칸에 이번 주 장 볼 목록을 썼다.",
   "en": "Last time, he’d gone home without buying any chips. In the space he’d left for gambling money, he wrote this week’s shopping list.",
   "ja": "この前はチップに替えずに帰った。ギャンブルに使った金を書くつもりで空けておいた欄に、今週の買い物を書いた。",
   "zh-CN": "上回他没换筹码就回来了。本来留着记赌钱开销的那一栏，他写上了这周的购物清单。",
   "zh-TW": "上次他沒換籌碼就回來了。本來留著記賭錢開銷的那一欄，他寫上了這週的購物清單。"
  }
 },
 "after_choice": {
  "outside_1": {
   "ko": "상철이 미안하다고 했을 때 민준은 그 말 한마디면 됐다고 했다. 말뜻을 확인하듯 상철이 이쪽을 봤다. 카페를 나오면서 민준은 그 대답이 정말 진심이었는지부터 생각했다.",
   "en": "When Sangchul said he was sorry, Minjun had told him that was enough. Sangchul looked over as if to check what he meant. Walking out of the café, the first thing Minjun wondered was whether he’d really meant it.",
   "ja": "サンチョルがすまないと言ったとき、ミンジュンはその一言で十分だと答えた。言葉の意味を確かめるように、サンチョルがこちらを見た。カフェを出ながら、ミンジュンはまず、あの返事が本心だったのかを考えた。",
   "zh-CN": "相哲说对不起的时候，敏俊回答说有那一句就够了。相哲看了过来，像在确认这话的意思。走出咖啡馆，敏俊先想的是，刚才那句回答是不是真心的。",
   "zh-TW": "相哲說對不起的時候，敏俊回答說有那一句就夠了。相哲看了過來，像在確認這話的意思。走出咖啡館，敏俊先想的是，剛才那句回答是不是真心的。"
  }
 },
 "year_one_continuity": {
  "echo_arc_36_trust_crack_1": {
   "ko": "이름을 빌려 달라던 사람의 사정을 집에서 한 번 더 적어 봤다. 두 줄이면 끝났다. 왜 자기 이름으로는 못 하는지는 끝내 듣지 못했다. 펜을 내려놨다.",
   "en": "At home he wrote down what the man asking to use his name had told him. It took two lines. He’d never heard why the man couldn’t use his own. He put the pen down.",
   "ja": "名前を貸してくれと言ってきた人の事情を、家でもう一度書いてみた。二行で終わった。なぜ自分の名前ではだめなのかは、最後まで聞けなかった。ペンを置いた。",
   "zh-CN": "回家后，他把那个来借他名字的人说的难处又写了一遍。两行就写完了。为什么不能用自己的名字，那人始终没说。他放下了笔。",
   "zh-TW": "回家後，他把那個來借他名字的人說的難處又寫了一遍。兩行就寫完了。為什麼不能用自己的名字，那人始終沒說。他放下了筆。"
  }
 }
}
```

## 확인을 부탁했던 다섯 문장 (12-23 밤)

Codex가 적어 준 “다시 쓸 때 필요한 사실”대로 썼다. 다섯 언어는 [`plain-korean/recall.json`](plain-korean/recall.json)에 있다. 두 줄을 넘는지는 화면에서 확인해야 한다.

| 키 | 새 문장 |
|---|---|
| `year_five_choices.autumn_team0` | 도서관에서 창업하고 첫 돈이 들어온 날 얘기를 했다. 월급날보다 내 몫부터 계산했다고, 이름까지 밝히고 녹음했다. |
| `year_five_choices.autumn_team1` | 첫 입금 얘기를 이름 없이 써 냈다. 그 뒤로 달력에 돈 받을 날과 줄 날을 다른 색으로 칠한다. |
| `year_five_choices.autumn_changed1` | 토요일에 같이 나가기로 한 약속이 없어졌다. 알람을 끄고 다시 누웠다. |
| `life_review.loss0` | 돈을 잃은 날, 알람만 맞추고 누웠다. 얼마를 잃었는지 며칠은 계속 생각날 것 같다. |
| `life_review.repay0` | 그날은 알림을 끄고 쉬었다. 가끔 다시 켜고 싶어진다. |
