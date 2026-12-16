# 도박 저장 보호

[~] 착수 — 만지는 파일: `docs/CODEX_QUEUE.md` `docs/queue_active/ORDER-840.md` `docs/queue_archive/ORDER-840-SAVES.md` `CLAUDE.md` `docs/WORK_LOG.md` `docs/DECISIONS.md` `autoloads/SaveManager.gd` `systems/CasinoWallet.gd` `systems/CasinoPractice.gd` `scenes/RaceTrack.gd` `scenes/HoldemClub.gd` `tools/ManualSaveCheck.gd` `locale/casino_visit.json` `scenes/ui/CasinoSheet.gd` `scenes/ui/FreeActivities.gd` `scenes/JeongseonCasino.gd` `scenes/BigWheelGame.gd` `scenes/RouletteTable.gd` `scenes/DaiSaiTable.gd` `tools/CasinoDepthCheck.gd`

경마·홀덤·정선 여섯 종에서 이전 저장, 강제 종료, 정상 이어하기를 검증한다. 연습 포인트와 다른 회차는 분리한다.

선택한 방침은 이전 저장의 이야기와 잔액을 그대로 불러오되 마지막으로 판돈을 건 주까지 재베팅과 보상 중복을 막는 것이다. 룰렛·빅휠·다이사이는 퇴장할 때도 숙련도가 한 번 더 오르는 것을 확인했다.
