# ORDER-842 — 전체 연출 확산

#### [~] ORDER-842 · 전체 연출 확산

사용자 지시 2026-11-30 "코덱스 작업지시 쭉 시켜". C1·C6 기여: 대표 플레이의 몰입과 세 갈래의 장면 품질.
부모 계획 D0~D7: [ORDER-842-DIRECTION-ROLLOUT](../queue_backlog/ORDER-842-DIRECTION-ROLLOUT.md). 근거: [연출 진단과 첫 배치 설계](../queue_backlog/CLAUDE-DIRECTION-DESIGN-2026-11-30.md) §10·§12.
담당: Codex(구현·글·그림·소리·화면 QA). 검토: Claude(같은 조건 녹화 비교).
이 사양에는 지금 배치만 둔다. 배치가 끝나면 다음 단계를 부모 계획에서 올린다.

## 배치 1 — D0 main 녹색

Codex가 `8b12816f`(정적 감사 2건)와 `1fbb55ee`(도박 기록 기준·JA/ZH 원장)로 수리했다. main `4af9ad4c`의 정적 감사는 녹색이다. Godot job이 녹색이면 이 배치를 닫고, 빨가면 그 실패부터 고친다.

D0 확인. 제품 소스 `f95a34a`에서 정적·Godot 전체 작업과 24주 양쪽 입력이 [통과했다](https://github.com/junheeleee/GangnamDream/actions/runs/46462997947).

## 배치 2 — D1 공통 렌더러 기본값

[~] 착수 — StoryMode, MainGame, 공개 데모 컨트롤러, SceneTransition, AudioManager, BGMPlayer 및 관련 장면 음향 계약과 재생·장면·음악 검사. 3e174fc를 녹화 원본으로 보존한다.

첫 배치에서 검증한 문법을 배치 밖 모든 이야기 장면의 기본값으로 건다. 지금은 2월 SNS부터 옛 문법(HUD·회색 글상자·회색 플래시·옛 확정음·곡 재시작)으로 돌아가서 낙차가 크다.

- 이야기 중 HUD를 숨긴다. 숫자는 월말과 메뉴에서만 연다. 매매판·카지노·경마 안은 예외다.
- 장면 경계: 같은 장소면 컷 없이, 장소가 바뀌면 검정 페이드다. MainGame을 거치는 회색 플래시는 0이다.
- 곡: 같은 키면 이어서 재생한다. "첫 쪽 무음 → 둘째 쪽 재시작" 규칙을 없애고, 장(章)이나 명시된 큐에서만 바꾼다.
- UI 소리: 확정·이동·닫기는 `sfx_ink_*` 가족이다. `sfx_choice_made`와 카드음은 카지노·매매판 안에서만 쓴다.
- 말하지 않는 민준의 초상·이름표는 숨긴다.

소유 파일(예상): `scenes/StoryMode.gd`, `scenes/MainGame.gd`, `autoloads/SceneTransition.gd`, `autoloads/BGMPlayer.gd`, `autoloads/AudioManager.gd`, `assets/scene_audio_manifest.json`. 착수 때 정확한 범위를 선언한다.

끝난 증거: 2월 SNS → 카페, M04 상철 첫 만남, 3월 월말을 원본과 같은 조건(Movie Maker 1280×800, 분당 390자, 첫 선택)으로 녹화한다. 회색 프레임 0, 이야기 중 HUD 노출 0초, 장면 안 곡 재시작 0이어야 한다. 표적 검사와 KO/EN 화면도 확인한다.

배치 2가 끝나면 부모 계획의 D2(1줄 선택 → 확인 입력)와 D3(체험판 글 2차)를 이 사양으로 올린다.
