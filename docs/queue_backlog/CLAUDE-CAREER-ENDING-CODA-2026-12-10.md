# 직장 결말 후일담 원고 (Claude, 12-10, Codex 요청 응답)

Codex 요청([F4 설계 Codex 의견](CLAUDE-F4-CAREER-STARTUP-2026-12-08.md#codex-의견-2026-12-10)): `stable_success`·`ordinary_life`의 `description_if_known`에 `career_evening_company`·`career_evening_soup`·`career_evening_home` 세 키, 5언어.

**Claude가 데이터에 직접 넣지 않은 이유.** 넣으면 `tools/audit.py`의 플래그 생산자 검사가 세 키를 “읽기만 하고 아무도 set 안 하는 플래그”로 잡아 ERROR 3(CI 빨강)이 된다. 이 키는 플래그가 아니라 `CareerContract.ending_key`가 카운트다운 영수증으로 고른다. 검사 도구 수정은 Codex 몫이라, Codex가 감사에 `CareerContract.ENDING_KEYS`를 생산자로 인정하는 줄과 함께 아래 원고를 넣는다. 넣은 뒤 `accept_changed`(번역 원장)·`full_body_translation_scope --self-test`·`zh_translation_audit`로 확인.

원고 원칙: 결말 본문 뒤에 붙는 2~3문장. 교훈·요약 없이 그다음에 실제로 생긴 일 하나와 현수와의 다음 연락으로 끝낸다. 국밥집은 “고시원 골목 끝”(5년차 국밥 장면과 같은 곳).

```json
{
 "ko": {
  "stable_success": {
   "career_evening_company": "그 반차의 밤 이후로 회사 일정표에는 {name}의 이름이 붙은 회의가 늘었다. 현수에게는 다음 주에 국밥 두 그릇 값을 먼저 보냈다. 답장은 사흘 뒤에 왔다. \"형, 다음엔 진짜 와요.\"",
   "career_evening_soup": "그날 임원 보고 자리에 없었던 일은 인사 기록 어디에도 적히지 않았다. 다음 분기 회의에서 {name}의 이름은 두 번째로 불렸다. 현수와의 국밥은 그 뒤로 한 달에 한 번이 됐다.",
   "career_evening_home": "그날 밤 꺼 둔 휴대폰에는 아침까지 부재중 전화가 쌓여 있었다. {name}은 회사에 먼저, 현수에게 그다음으로 전화를 걸었다. 두 통화 모두 짧게 끝났고, 둘 다 끊기 전에 다음 약속을 물었다."
  },
  "ordinary_life": {
   "career_evening_company": "새 배지는 지금도 목걸이 끈에 사원증과 겹쳐 걸려 있다. 현수와는 그날 이후 한동안 연락이 뜸했다. 가을에 {name}이 먼저 국밥집 사진을 보냈고, 현수는 \"아직 그 자리 있네요\"라고만 답했다.",
   "career_evening_soup": "회사는 그 저녁을 오래 기억했다. 다음 해 발령 명단에 {name}의 이름은 없었다. 현수와 국밥을 먹는 토요일은 그 뒤로도 이어졌다. 누가 먼저 계산하는지는 매번 달랐다.",
   "career_evening_home": "꺼 둔 휴대폰을 다시 켠 건 다음 날 아침이었다. 팀장에게는 사과를, 현수에게는 다음 주 토요일을 보냈다. 팀장은 읽기만 했고, 현수는 국밥집 위치를 다시 보냈다."
  }
 },
 "en": {
  "stable_success": {
   "career_evening_company": "After that half-day night, more meetings on the company calendar carried {name}'s name. The next week he sent Hyunsu the price of two bowls of gukbap first. The reply came three days later. \"Hyung, actually show up next time.\"",
   "career_evening_soup": "Missing the executive report that day was never written into any personnel record. At the next quarter's meeting, {name}'s name was the second one called. Gukbap with Hyunsu became a once-a-month thing after that.",
   "career_evening_home": "By morning the phone he had switched off that night held a stack of missed calls. {name} called the company first and Hyunsu second. Both calls were short, and both ended with a question about when next."
  },
  "ordinary_life": {
   "career_evening_company": "The new badge still hangs on his lanyard, overlapping his ID card. For a while after that night he and Hyunsu barely talked. In the fall {name} sent a photo of the gukbap place first, and Hyunsu only replied, \"Still the same table, huh.\"",
   "career_evening_soup": "The company remembered that evening for a long time. {name}'s name was not on the next year's promotion list. The Saturdays of gukbap with Hyunsu kept going after that. Who paid first was different every time.",
   "career_evening_home": "He didn't switch the phone back on until the next morning. He sent his team lead an apology and Hyunsu the following Saturday. The team lead only read it; Hyunsu sent the gukbap place's location again."
  }
 },
 "ja": {
  "stable_success": {
   "career_evening_company": "あの半休の夜から、会社の予定表には{name}の名前がついた会議が増えた。ヒョンスには翌週、クッパ二杯分の代金を先に送った。返事は三日後に来た。「ミンジュンさん、次はほんとに来てくださいよ」",
   "career_evening_soup": "あの日、役員報告の場にいなかったことは、人事記録のどこにも書かれなかった。次の四半期の会議で、{name}の名前は二番目に呼ばれた。ヒョンスとのクッパは、それから月に一度になった。",
   "career_evening_home": "その夜切っておいた携帯には、朝までに不在着信がたまっていた。{name}は先に会社へ、次にヒョンスへ電話をかけた。どちらの電話も短く終わり、どちらも切る前に次の約束を聞いた。"
  },
  "ordinary_life": {
   "career_evening_company": "新しいバッジは今も、ストラップの社員証に重ねて下げている。あの日のあと、ヒョンスとはしばらく連絡が途切れがちだった。秋に{name}のほうからクッパ屋の写真を送ると、ヒョンスは「まだあの席、ありますね」とだけ返した。",
   "career_evening_soup": "会社はあの夜を長く覚えていた。翌年の発令名簿に{name}の名前はなかった。ヒョンスとクッパを食べる土曜日は、そのあとも続いた。どちらが先に払うかは、毎回違った。",
   "career_evening_home": "切っておいた携帯を再び入れたのは、翌朝だった。チーム長には謝罪を、ヒョンスには次の土曜日を送った。チーム長は既読をつけただけで、ヒョンスはクッパ屋の場所をもう一度送ってきた。"
  }
 },
 "zh-CN": {
  "stable_success": {
   "career_evening_company": "从那个半天假的夜晚以后，公司日程表上挂着{name}名字的会议多了起来。下一周，他先给 Hyunsu 转了两碗汤饭的钱。回复三天后才来：“哥，下次真的要来啊。”",
   "career_evening_soup": "那天没出现在高管汇报上的事，没有写进任何人事记录。下个季度的会议上，{name}的名字是第二个被叫到的。和 Hyunsu 吃汤饭，从那以后变成了每月一次。",
   "career_evening_home": "那晚关掉的手机，到早上已经积了一串未接来电。{name}先给公司打，再给 Hyunsu 打。两通电话都很短，挂断前都问了下次的约定。"
  },
  "ordinary_life": {
   "career_evening_company": "新工牌至今还和员工证叠在一起，挂在挂绳上。那天以后，他和 Hyunsu 有一阵子很少联系。到了秋天，{name}先发了一张汤饭店的照片，Hyunsu 只回了一句：“那个位子还在啊。”",
   "career_evening_soup": "公司把那个晚上记了很久。第二年的任命名单上，没有{name}的名字。和 Hyunsu 吃汤饭的星期六，那之后也一直继续着。谁先结账，每次都不一样。",
   "career_evening_home": "关掉的手机，直到第二天早上才重新打开。他给组长发了道歉，给 Hyunsu 发了下周六。组长只显示已读，Hyunsu 又把汤饭店的位置发了一遍。"
  }
 },
 "zh-TW": {
  "stable_success": {
   "career_evening_company": "從那個半天假的夜晚之後，公司行事曆上掛著{name}名字的會議變多了。下一週，他先轉給 Hyunsu 兩碗湯飯的錢。回覆三天後才來：「哥，下次真的要來喔。」",
   "career_evening_soup": "那天沒出現在高層報告上的事，沒有寫進任何人事紀錄。下一季的會議上，{name}的名字是第二個被叫到的。和 Hyunsu 吃湯飯，從那之後變成每個月一次。",
   "career_evening_home": "那晚關掉的手機，到早上已經積了一串未接來電。{name}先打給公司，再打給 Hyunsu。兩通電話都很短，掛斷前都問了下次的約定。"
  },
  "ordinary_life": {
   "career_evening_company": "新識別證到現在還和員工證疊在一起，掛在掛繩上。那天之後，他和 Hyunsu 有一陣子很少聯絡。到了秋天，{name}先傳了一張湯飯店的照片，Hyunsu 只回了一句：「那個位子還在耶。」",
   "career_evening_soup": "公司把那個晚上記了很久。隔年的任命名單上，沒有{name}的名字。和 Hyunsu 吃湯飯的星期六，之後也一直持續著。誰先結帳，每次都不一樣。",
   "career_evening_home": "關掉的手機，直到隔天早上才重新開機。他傳了道歉給組長，傳了下週六給 Hyunsu。組長只顯示已讀，Hyunsu 又把湯飯店的位置傳了一次。"
  }
 }
}
```
