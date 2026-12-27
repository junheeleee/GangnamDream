# ORDER-838 · 다시 보기와 그림을 저장할 수 없을 때

## [x] 검증 · 저장 실패와 재시도

2026-12-27 · D3. 확인할 대상은 처음 본 장면의 선택, 처음 받은 그림의 연차, 이전 회차의 수집 기록이다. 예전 기록이 손상되거나 저장을 못 했는데 다음 시도에서 이미 받은 것으로 처리되는지 재현한다.

대상 파일은 autoloads/MetaProgression.gd, tools/GalleryReplaySnapshotCheck.gd, systems/LifePrints.gd, tools/LifeReviewCheck.gd, tools/chapter1_core_loop_v2_causal_ledger_check.py, 이 문서, docs/WORK_LOG.md, docs/CODEX_QUEUE.md와 CLAUDE.md다. 저장 위치·자료 형식·결말 조건은 유지한다. 본편과 내부 체험판의 기록을 합치지 않는다.

## 고친 경로

- 첫 청구서의 선택과 다시 보기, 한 번 본 일반 장면, 처음 받은 그림과 받은 주차, 선택으로 받은 생애 사진, 다은과 집에 돌아오는 장면을 확인했다. 저장이 실패한 뒤에도 이미 받은 것으로 남아 다음 만남에서 저장을 다시 못 하던 경우를 고쳤다.
- 원래 기록 옆에 먼저 쓰고 바이트를 모두 다시 읽어 비교한 뒤에만 교체한다. 쓰기 실패 시 해당 수집 변경을 되돌린다. 이전 회차의 결말과 그림 날짜는 유지한다. 저장에 실패한 순간의 장면을 새로 만들어 주지 않는다. 다음 실제 만남에서 정상적으로 수집할 수 있다.
- 옛 명단에 있는 그림에 새 날짜를 붙이지 않는다. 이미 기록한 첫 선택을 다른 선택으로 덮지 않는다. 다은의 사진을 이미 받은 판은 다시 보기만 추가할 수 있다.

## 검증 범위

실제 사용자 저장과 분리된 Godot 4.6.2 검사에서 쓰기 경로를 막은 뒤 다시 열었다. 변경 전 처음 본 장면 기록과 재시도 검사에서 다섯 곳, 인화와 귀갓길에서 네 곳이 실패했다. 변경 후 같은 검사에서 모두 통과했다. 이전 기록과 다시 얻은 항목을 디스크에서 다시 읽었다.

- GalleryReplaySnapshotCheck는 시작 장면 20개와 연결 장면 포함 51개, 5개 언어의 이름 보존을 검사한다. LifeReviewCheck는 일반 인화와 귀갓길 사진의 재시도, 다은의 결말 및 새 회차의 분리를 확인한다.
- ManualSaveCheck 10칸, AchievementPathCheck 28종, PlaytestFlavorCheck 14경로 충돌 0건을 확인했다. 첫 청구서 기록의 전달 지점 7개를 확인하고 직접 덮어쓰기, 검증 반전, 실패 시 복원 삭제를 각각 검사에서 거부했다.
- 이 묶음은 저장 실패와 재시도에 한정한다. 실제 디스크를 가득 채우거나 사용자의 저장을 바꾸지 않았다. 첫 플레이 감상과 두 번째 판의 재미는 별도다.

## [~] 서울 사진과 착용 업적을 함께 보관

서울 산책 사진 12장, 옷과 안경을 함께 착용한 경우, 결말 의상까지 함께 입은 경우를 확인한다. 중간에 저장이 실패하면 수집품만 남고 업적이 빠지는지 본다. autoloads/MetaProgression.gd, systems/EveningKeepsakes.gd, tools/AchievementPathCheck.gd와 이 문서, docs/CODEX_QUEUE.md, docs/WORK_LOG.md, CLAUDE.md에 한정한다.
