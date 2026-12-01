# ORDER-842 보관 — D0·D1 배치

[활성 사양](../queue_active/ORDER-842.md)에서 옮긴 완료 배치다.

## [x] 배치(보관) 1 — D0 main 녹색

정적 감사 두 건은 `8b12816`, 주간 도박 기록과 JA/ZH 원장은 `1fbb55e`에서 수리했다. 제품 소스 `f95a34a`에서 정적·Godot 전체 작업과 24주 양쪽 입력이 [통과했다](https://github.com/junheeleee/GangnamDream/actions/runs/46462997947). PR #56 병합 시점까지의 차이는 문서다.

## [x] 배치(보관) 2 — D1 공통 렌더러 기본값

착수 범위 — StoryMode, MainGame, 공개 데모 컨트롤러, SceneTransition, AudioManager, BGMPlayer 및 관련 장면 음향 계약과 재생·장면·음악 검사. 3e174fc를 녹화 원본으로 보존한다.

첫 배치에서 검증한 문법을 배치 밖 모든 이야기 장면의 기본값으로 건다. 지금은 2월 SNS부터 옛 문법(HUD·회색 글상자·회색 플래시·옛 확정음·곡 재시작)으로 돌아가서 낙차가 크다.

- 이야기 중 HUD를 숨긴다. 숫자는 월말과 메뉴에서만 연다. 매매판·카지노·경마 안은 예외다.
- 장면 경계: 같은 장소면 컷 없이, 장소가 바뀌면 검정 페이드다. MainGame을 거치는 회색 플래시는 0이다.
- 곡: 같은 키면 이어서 재생한다. "첫 쪽 무음 → 둘째 쪽 재시작" 규칙을 없애고, 장(章)이나 명시된 큐에서만 바꾼다.
- UI 소리: 확정·이동·닫기는 `sfx_ink_*` 가족이다. `sfx_choice_made`와 카드음은 카지노·매매판 안에서만 쓴다.
- 말하지 않는 민준의 초상·이름표는 숨긴다.

실제 변경은 `StoryMode`, `MainGame`, `SceneTransition`, `BGMPlayer`, `AudioManager`, `SeoulCycleBoard`, `CommitmentTask`와 결혼식 무음 계약이다. 재생 위치, 장면 맥락, 회상, 초상, HUD 가시성을 기존 Godot 검사에 반영했다.

