# 실제로 나오는 장면의 남은 알기 어려운 문장 (Claude, 2026-12-26)

원고: [event_texts20.json](plain-korean/event_texts20.json). 17장면 34칸, 다섯 언어.

## 무작위 카드는 고치지 않는다

`callback_*_echo`, `amb_*`, `kx_*`에는 “자리를 잡았다. 우연한 인연이 일로 이어졌다.”처럼 메모 같은 문장이 수백 장 남아 있다. 새 본편에서는 이 카드들을 무작위로 뽑아 화면에 띄우지 않는다(`select_random_event`는 창업 인수 제안 추첨에만 쓰인다). 플레이 기록 354판에서도 허용 목록 84장이 무작위로 나온 판은 없었다. 그래서 이 묶음에서 뺐다. **나중에 무작위 카드를 다시 켜려면 먼저 글을 고쳐야 한다.**

일정표나 코드가 직접 부르는 카드는 앞선 묶음과 이번 묶음에서 다뤘다.

**정정(12-26):** 위 설명은 무작위 추첨에만 맞다. 회상 카드 141종은 `content/meta/rhythm_recall_ledger.json`에서 직접 불려 새 본편에 나온다. Claude가 이 목록을 빠뜨렸다. 이 카드들은 [회상 카드 점검](CLAUDE-RECALL-CARDS-2026-12-26.md)에서 따로 읽었다.

## 넣을 때

- [event_texts19](CLAUDE-PLAIN-KOREAN-RARE-2026-12-26.md)와 `arc_daeun_final_choice_decision`이 겹치지만 칸이 다르다(19는 본문, 20은 결과). 둘 다 넣는다.
- `arc_daeun_final_choice_decision` 첫 결과의 영어는 “부엌에 있는 사람을 얻으려고 바꾸지 않겠다”로 뜻이 뒤집혀 있었다. 이번에 바로잡았다.
- `jeongseon_big_loss_bus`는 문단마다 배경이 정해져 있어 문단 수를 전과 같게 맞췄다.
- `arc_y4_borrowed_name_jiyeon`의 담보 설명은 다은 쪽 `arc_y4_borrowed_name`의 문장과 같게 맞췄다.
- `full_game_volume_audit`과 `release_content_inventory` 기준표를 다시 계산해야 한다. 등급 표에서 공포 분류가 129에서 128로 준다.

## 확인

main `d248b88a9` 사본에 19번과 20번을 함께 넣고 정적 검사 76개를 넣기 전과 비교했다. 새로 실패한 것은 위 기준표 두 개와 19번 문서에 적은 인용 두 개뿐이다. 게임은 실행하지 않았다.
