extends RefCounted


static func blocked_line(choice: Dictionary) -> String:
	var conditions: Dictionary = choice.get("conditions", {})
	if conditions.has("min_money") and GameState.money < float(conditions["min_money"]):
		return LocaleManager.ui("주문 금액을 채우기 전에 계좌 잔액이 바닥났다.", "He ran out of cash before he could cover the order.")
	var cue := str(choice.get("skill_blocked_cue", choice.get("body_blocked_cue", "")))
	match cue:
		"notebook": return LocaleManager.ui("펜을 쥔 손이 자꾸 펴졌다.", "His fingers kept loosening around the pen.")
		"overnight_order": return LocaleManager.ui("호가를 읽고 나면 어느 줄이었는지 놓쳤다.", "He kept losing his place in the bids.")
		"terminal": return LocaleManager.ui("신발 한 짝을 신고 현관에 주저앉았다.", "He got one shoe on and sat down in the doorway.")
		"table": return LocaleManager.ui("잔을 입에 대고서야 비어 있는 줄 알았다.", "He brought the glass to his lips. It was empty.")
		"registry": return LocaleManager.ui("턱을 괸 팔꿈치가 책상에서 미끄러졌다.", "His elbow slipped and his chin dropped toward the desk.")
		"market": return LocaleManager.ui("금액을 나눠 적다 같은 칸에 두 번 썼다.", "Splitting up the order, he put two amounts in the same box.")
		"dinner": return LocaleManager.ui("코트를 걸치고도 한참 문틀을 짚고 섰다.", "Coat on, he stood with a hand braced against the doorframe.")
		"review": return LocaleManager.ui("부족액이 적힌 줄에서 자꾸 앞줄로 돌아갔다.", "His eyes kept slipping back a line above the shortfall.")
		"sleep": return LocaleManager.ui("눈을 감았다 뜨니 화면이 꺼져 있었다.", "When he opened his eyes again, the screen had gone dark.")
		"notebook_sum": return LocaleManager.ui("합계를 써 놓고도 계산기의 같은 키를 또 눌렀다.", "The total was already on the page. He pressed the same key again.")
		"basis": return LocaleManager.ui("평균 단가를 고쳐 쓸 자리에 오늘 종가를 옮겨 적었다.", "He copied the closing price into the space for his new average cost.")
		"exception": return LocaleManager.ui("밑줄은 손실 상한에서 끝났다. 뒷장의 단서는 그대로 접혀 있었다.", "His underline stopped at the loss cap. The page with the exception was still folded over.")
		"prototype": return LocaleManager.ui("첫 화면을 그렸다. 그다음 화면으로 갈 길이 없었다.", "He drew the opening screen. There was no way to get to the next one.")
		"sponsor": return LocaleManager.ui("약속은 팀장과 둘이서였다. 자기 이름을 회의에 올려 줄 사람은 아직 없었다.", "Dinner was just him and the team lead. Nobody had offered to bring his name up at the meeting.")
		"hyunsu_reply": return LocaleManager.ui("잘될 거라고 썼다가 현수가 보낸 말을 다시 읽었다. 지웠다.", "He typed that it would work out. Then he reread Hyunsu’s message and erased it.")
		"ward_call": return LocaleManager.ui("주말 얘기를 꺼내려는데 입에서는 서류라는 말이 먼저 나왔다.", "He meant to bring up the weekend. The first words out of his mouth were about the papers.")
		"quote": return LocaleManager.ui("견적을 다시 써 보다가 지난번에 보낸 금액을 그대로 남겼다.", "He started revising the quote. The figure from his last job was still there.")
	return ""
