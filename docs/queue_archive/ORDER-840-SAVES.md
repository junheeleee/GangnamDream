# 도박 저장 보호

[x] 완료 — 만진 파일: `docs/CODEX_QUEUE.md` `docs/queue_active/ORDER-840.md` `docs/queue_archive/ORDER-840-SAVES.md` `CLAUDE.md` `docs/WORK_LOG.md` `docs/DECISIONS.md` `autoloads/SaveManager.gd` `systems/CasinoWallet.gd` `systems/CasinoPractice.gd` `scenes/RaceTrack.gd` `scenes/HoldemClub.gd` `tools/ManualSaveCheck.gd` `locale/casino_visit.json` `scenes/ui/CasinoSheet.gd` `scenes/ui/FreeActivities.gd` `scenes/JeongseonCasino.gd` `scenes/BigWheelGame.gd` `scenes/RouletteTable.gd` `scenes/DaiSaiTable.gd` `tools/CasinoDepthCheck.gd` `docs/queue_backlog/CLAUDE-CODEX-HANDOFF-2026-12-10.md`

승격: [도박 사양](../queue_active/ORDER-840.md) · [사용자 결정](../DECISIONS.md)

## 적용 범위

- 회차마다 고유 번호를 만들고 마지막 베팅 주와 방문 번호를 같은 기기의 저장 슬롯 밖에 기록한다. 첫 마권 구매, 홀덤 첫 패 분배, 정선에서 첫 판돈 확정 직전에 기록하며 실패하면 판을 시작하지 않는다. 정상 퇴장 후에만 해당 방문 번호를 저장에 넣는다. 한 방문에서 여러 판을 치를 수 있다.
- 이전 슬롯이나 백업을 불러와 다른 슬롯에 저장해도 제한이 이어진다. 같은 주의 정상 정산본, 새 회차, 제한 기간 뒤의 베팅, 투자와 규칙 열람은 허용한다. 데모 기록은 본편으로 복사하되 이미 있는 본편 기록을 덮어쓰지 않는다.
- 연습 중에는 베팅한 포인트를 연습 파일에서 먼저 빼 두고 결과가 나오면 순손익으로 교체한다. 중간 종료 시 그 판의 포인트가 돌아오지 않는다. 룰렛·다이사이·빅휠의 숙련도는 판을 마칠 때만 올린다.
- 업데이트 전 저장은 내용이 같은 사본끼리만 연결한다. 고유 번호가 없어 내용이 다른 구버전 슬롯을 같은 회차로 추정하지 않는다. 저장 폴더를 통째로 되돌리거나 다른 기기에서 별도 기록 없이 실행하는 경우는 보호 범위 밖이다.

## 검증

변경 범위에 해당하는 로컬 검사 64종을 통과했다. 빈 파일 복구를 고친 뒤 수동 저장 검사를 다시 통과했다.

- ManualSaveCheck에서 수동 저장, 자동 저장, 다른 슬롯에 다시 저장, 다음 주, 정상 재방문, 새 회차, 구버전 재로드, 기록 쓰기 실패와 손상을 확인했다. 빈 객체만 들어 있는 파일도 정상 백업으로 복구한다. CasinoDepthCheck에서 퇴장 기록과 연습 재접속을 검사한다.
- Mac Godot 격리 프로필에서 8개 게임의 판돈을 각각 확정한 뒤 프로세스를 강제 종료했다. 재실행 후 같은 8개 슬롯에서 잔액·보상·패 분배·안내·포커스를 검사했다. 종료 전 24개, 재실행 후 49개 통과. 데모 경마에서 본편으로 옮기는 두 프로세스 검사 11개, 자유시간의 5언어 방문·포커스 복귀·투자 접근 검사 67개 통과.
- [Claude 인계](../queue_backlog/CLAUDE-CODEX-HANDOFF-2026-12-10.md)에 문구 검수를 요청했다. locale/casino_visit.json에서 replay_title, replay_week, wager_error, no_stake 네 항목의 5언어 안내와 날짜 순서를 검토한다. 실물 패드 체감은 별도다.
