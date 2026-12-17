# CLAUDE.md — 강남드림 (Gangnam Dream)

> 현재 상태부터 읽는다.
> 작업별 정본은 [`docs/CONTEXT_INDEX.md`](docs/CONTEXT_INDEX.md), 기계 판독 계약은
> [`docs/context_manifest.json`](docs/context_manifest.json)에 있다.

## 현재 상태

| 항목 | 내용 |
|---|---|
| 목표 | Steam 유저 평가 "압도적으로 긍정적"(95%+). Metacritic 90은 방향이지 자동 판정 지표가 아니다. |
| 상품 정의 | **"나는 민준이다. 눈앞의 사람·돈·몸 사이에서 실제로 무엇을 할지 고르고, 흐른 시간 속에서 그 대가를 산다."** 240주를 카드 목록이 아니라 한 편의 소설·영화처럼 인과·장면·연기·전환·여운으로 겪는다. 플레이어를 구경꾼으로 부르거나 숨은 도덕 점수를 설명하지 않는다. |
| 현재 범위 | 1턴=1주, 240주·60개월(5년). 출시 데모는 M01~M12 본편을 공유하고 W48 끝 카드 뒤 종료하며 본편에서 같은 저장을 잇는다. 옛 RC는 보존한다. 본편은 M01~M60 전체의 장면·선택·회수·정점 상승을 한 작품으로 관리한다. 저장 호환 AP 데이터·엔진 삭제 GO는 아니다. |
| 품질 게이트 | 기존 출시 조건에 [이야기·사람/도박/투자 세 갈래](docs/DECISIONS.md#2026-11-15-정식판-세-갈래-필수--사용자-결정)와 [시스템 기준](docs/SYSTEMS_DESIGN.md) 추가. 12월 목표 철회, 새 날짜는 사용자. |
| 최근 검증 | [첫해](docs/queue_archive/ORDER-841-FIRST-YEAR-AGENCY.md)·[1~5년](docs/queue_archive/ORDER-841-YEARS-1-5-CONTINUITY.md)·[30회](docs/queue_archive/ORDER-731-FULL-30.md)·[결말·생활비](docs/INPUT_MATRIX.md#s731) |
| 다음 | [다섯 번째 칸](docs/queue_active/ORDER-844.md)과 [초면](docs/queue_active/ORDER-843.md). |
| Mac | [음악 .13](docs/AUDIO_QA.md)·[수치 .12](docs/queue_archive/ORDER-844-STATUS.md). 별도 빌드 전달 직후 `python3 tools/build_retention.py --after-build`. |
| 열려 있는 사람 게이트 | [`human_gates.json`](docs/human_gates.json)의 공개 GO1·역사 OPEN45와 [`agent_review_decisions.json`](docs/agent_review_decisions.json)의 내부 판정을 보존한다. OPEN45 전부 닫기는 현재 출시 조건이 아니다. 사람 1명 2~3시간 플레이·최종 출시 판정은 사용자이며 아직 발급하지 않았다. |
| 상점 | [832 대가 중심 A안](docs/queue_archive/ORDER-832.md) 5언어 로컬 초안. 실제 화면 6장·KO/EN 30/60초 영상 4개는 검토본. 최종 촬영·청취·사람 검수 별도, 업로드0. |
| 자산 조달 | **외주 0원.** 인물 디자인·작곡·UI 아트·유료 서체를 사지 않고 Codex와 무료 라이선스(임베딩이 허용된 OFL·CC0 등)로만 만든다. 인력·구매를 전제한 계획을 세우지 않는다. 생성 자산의 결함은 품질이 아니라 평균성이므로 동일 후처리·고정 서명·채택률로 이긴다. 정본은 `docs/DECISIONS.md` 2026-07-30 항목이 소유한다. |
| 추가 검증 | 저장·컴파일·EN 한글·번역 원장·서사 연속성·음악·공개 데모 제품 동작 검사는 유지한다. 과거 source/표적GO를 현재 main CI 녹색·대표 완주·사람 확인으로 확대하지 않는다. 외부 업로드/스토어 변경/지출/법률 인증은 별도 권한. |
| 갱신 | [세 해와 후일담](docs/queue_archive/ORDER-731-THREADS.md). |

사용자가 새 지시를 주면 그것이 위 순서보다 우선한다.

## 세션 시작

1. 이 파일의 `현재 상태`와 `불변 규칙`만 읽는다.
2. `git status --short --branch`로 현재 브랜치와 사용자 변경을 확인한다. 알 수 없는 변경은 되돌리지 않는다. 현재 사용자 소유 변경인 `project.godot`은 명시적 요청 없이는 수정·스테이징·복구하지 않는다.
3. 실행 우선순위·상태의 단일 정본은 [`docs/CODEX_QUEUE.md`](docs/CODEX_QUEUE.md)다. 그 활성 인덱스에서 실행할 항목 하나를 고르고, 해당 `docs/queue_active/<ID>.md` 하나만 읽는다.
4. [`docs/CONTEXT_INDEX.md`](docs/CONTEXT_INDEX.md)에서 작업 종류에 맞는 프로필을 골라 필수 문서만 읽는다.
5. 최근 작업이 필요하면 `docs/WORK_LOG.md` 앞부분만 읽는다. 부모 맥락이 필요할 때만 `docs/queue_backlog/`, 과거 근거가 필요할 때만 `docs/history/`, `docs/queue_archive/`, `docs/archive/`를 검색한다.
6. 설계 결정은 `docs/DECISIONS.md` 전체를 읽지 말고 먼저 `rg -n "<주제>" docs/DECISIONS.md`로 관련 절만 찾는다.

부팅 시 일지 보관본·릴리스 노트·과거 큐·감사 보고서 전체를 읽지 않는다.

## 정본 판정

같은 주제의 문서가 충돌하면 다음 순서로 판정한다.

1. 현재 대화의 최신 사용자 지시
2. 같은 주제의 최신 `docs/DECISIONS.md` 항목
3. `docs/context_manifest.json`이 지정한 도메인 정본 문서
4. 런타임 코드·데이터가 보여 주는 현재 동작
5. 계획서·감사 보고서·작업 이력·아카이브

**측정에서 나온 규칙과 추정에서 나온 규칙을 구분한다.** 실측값(개수·비율·파일 목록)은 접촉해도 바뀌지 않지만, 실물이 없는 상태에서 설계로 정한 수치(최소 왕복, 단위 크기, 채택 비율 같은 것)는 검증되지 않은 가정이다. 후자에는 `[첫 실행 재조정]` 표시를 달고 **방어 대상이 아니라 검증 대상**으로 다룬다. 첫 배치의 실물이 나오면 결과에 맞춰 고치고 근거를 남긴 뒤 표시를 뗀다. **표시가 붙은 수치를 근거로 사용자 제안이나 더 나은 대안을 반려하지 않는다.**

런타임이 정본과 다르면 런타임을 자동으로 정답 취급하지 않는다. 버그인지 정본이 낡았는지 확인하고, 한쪽만 조용히 바꾸지 말고 소유 문서와 구현을 같은 작업에서 정렬한다. 새로운 규칙은 기존 문서에 중복 작성하지 않고 정본 소유자 한 곳을 갱신한 뒤 필요하면 `DECISIONS.md`에 이유만 남긴다.

## 불변 규칙

### 작품과 시간

- 주제 스파인: **"같은 길을 오르면서, 같은 사람이 되지 않을 수 있을까."**
- 4대 가치 축: **돈, 사랑, 가족, 신념**. 결정적 장면은 둘 이상을 같은 프레임에 둔다.
- 33세 백수 김민준, 현금 50만원. 38세 전 30억은 첫 꿈이다. 삶을 달성률로 채점하지 않는다.
- 직장만으로 30억을 보장하지 않는다. 안정·관계·전문성도 결실이다. 큰돈은 드물고 위험한 기회를 요구한다.
- 현재 콘텐츠 동결이 기본이다. 버그·정합·QA·번역·승인된 인프라와 최신
  `DECISIONS` 근거가 있는 활성 코어 오더만 예외다. 그 밖의 새 아이디어는
  `docs/POST_LAUNCH_NOTES.md`에 기록한다. 사용자의 직접 지시는 동결을 해제할 수 있다.

### 인물과 서사

- 호칭·연애·결혼·이별은 [`docs/ROMANCE_SYSTEM.md`](docs/ROMANCE_SYSTEM.md)가 소유한다.
- 인물 나이·역할·첫 만남·세계관은 [`docs/STORY_BIBLE.md`](docs/STORY_BIBLE.md)와 [`docs/CANON_MAP.md`](docs/CANON_MAP.md)가 소유한다.
- 아버지 생사, 지연 관계 단계, 상철 진실, 통화·기억·장소 이동은 `content/meta/story_rules.json`과 [`docs/STORY_CONSISTENCY_SYSTEM.md`](docs/STORY_CONSISTENCY_SYSTEM.md)를 먼저 확인한다.
- 조건이 성립하지 않은 인물·직업·관계·장소를 산문이나 이미지가 발명하면 안 된다. 전화·메시지·기억의 초상은 실제 동석처럼 보이면 안 된다.
- 명장면은 루틴 압축으로 확보한 시간을 소설 밀도에 쓴다. 감각 구체, 시간 늘리기, 절제된 연기, 여운을 갖추며 짧은 교훈 카드로 대체하지 않는다.

### 선택과 MORAL_TINT

- 대화 선택은 [`docs/CHOICE_CONSEQUENCE_SYSTEM.md`](docs/CHOICE_CONSEQUENCE_SYSTEM.md)의
  표현·기억·결정 세 층을 쓴다. 표현 선택은 수치 없이 상대의 고유 반응 뒤
  합류할 수 있고, 기억에는 이름 있는 미래 독자, 결정에는 닫힌 길과 다음 장의
  변화가 있어야 한다. 마지막 장의 결정은 엔딩과 사람들의 이후가 직접 읽는다.
  모든 선택에 영구 플래그나 호감도를 붙이지 않는다.
- 최종 장면 배치와 분기 정본은 `content/meta/story_map.json`의 beat·장기 결정과 [`docs/CHOICE_CONSEQUENCE_SYSTEM.md`](docs/CHOICE_CONSEQUENCE_SYSTEM.md)다. 같은 맵의 월간 commitment·여유 계약은 반려된 작가용 역사 자료이며 새 제품 consumer가 읽지 않는다. [`docs/CORE_LOOP_V2.md`](docs/CORE_LOOP_V2.md)는 legacy/internal W1~W24 런타임·저장 호환 기준선과 W25~48 gap 증거다. 첫 만남 이후 관계는 플레이어의 선제 행동이나 그 행동에 근거한 상호 회신 없이 진전하지 않는다.
- 주간 행동·생활 빌드·스토리를 별도 선택층으로 겹치지 않는다. 직업·생계·회복 루틴과 시간·경제는 자동으로 흐르고 `쌓인 이력 → 지금 가능한 일`을 만든다. 플레이어가 고르는 구체 행동은 실제 StoryMode 장면의 표현·기억·결정이 소유하며, 선택의 exact fact/receipt가 다음 장면의 가능성·비용·참가자·결과를 바꾼다. 새 XP·스킬 포인트·상시 패시브나 이름만 바꾼 월간 행동판으로 이 연결을 흉내 내지 않는다.
- 새 고유 행동은 같은 사양과 기계 원장에 비용, 완료/만료, 다음 플레이 동사, 근거리 독자, 월말/장기 독자를 함께 선언해야 한다. 독자가 없는 플래그, 완료 뒤 죽은 카드, 문장만 달라지는 가짜 빌드는 완성 기능으로 세지 않는다. 끝까지 책임질 수 없는 반쪽 기능은 조용히 존치하거나 확장하지 않고 사용자에게 완성/제거 판정을 올린다.
- legacy/internal W1~W24 V2의 저장·영수증을 고칠 때만 `CORE_LOOP_V2 → 48주 인과 원장` 체인을 유지한다. 새 월간 코어와 후속 장은 story map에서 시작하며 거대 원장과 source hash를 복제하지 않는다. 각 배치의 파일 소유권·L1/L2/L3 증거·다음 세션 시작점을 WORK_LOG와 active spec에 남긴다.
- 직접 주의 핵심은 한 번의 장면 약속이다. 작성형 아크가 주간 갈등을 소유하면 일반 AP 3택을 다시 열지 않는다.
- 기억·결정 선택은 실제 비용, 놓친 길, 늦은 회수를 가져야 한다. 미래 결과를 선택 전에
  확정적으로 해설하지 않는다.
- `moral_tint`, route, 선악 등급, 정확한 숨은 확률은 플레이어에게 절대 노출하지 않는다.
- MORAL_TINT는 UI 색놀이가 아니라 세계 인식의 변화다. 사람층, 공간, 산문, 초상 연기, 재질이 서서히 달라지되 버튼이 밝아졌다는 식으로 도덕을 설명하지 않는다.
- [`docs/AP_REDESIGN.md`](docs/AP_REDESIGN.md)는 현재 내부 경제·호환 증거이며 최종 월간 선택 정본이 아니다. MORAL 정본은 [`docs/MORAL_TINT.md`](docs/MORAL_TINT.md)가 소유한다.

### 데이터와 현지화

- KR 사건은 `content/events/`, EN은 `content/events_en/`의 text-only 오버레이다. gameplay key는 KR에만 둔다.
- 새 플래그는 생산자와 실제 독자를 함께 가져야 한다. write-only·inert 기준선은 0이다.
- 사건 생명주기는 `content/meta/event_lifecycle.json`이 소유한다. `author_only`는
  package에는 있으나 제품에서 비도달인 reference 원고다. 숫자형 `weight=0`·
  `hidden=true`·정확한 `conditions={min_turn:9999}`·제품 진입 0일 때만 dead/inert
  감사에서 제외한다. 활성화할 때는 원장과 태그(있다면)에서 빼고 실제 ingress
  계약을 함께 갱신한다.
- 유저 표면 문자열은 `_tr(ko, en)`을 사용한다. 영어 표면에 한글이 새면 출시 차단이다.
- 새 한국어 장면에 줄표(—), 서술 속 ‘그녀’, ‘~는 걸 배웠다/깨달았다’, ‘그게 전부였다’를 쓰지 않는다. 교훈으로 끝내지 않는다. 새 장면 경고는 `python3 tools/new_scene_korean_audit.py --base <비교할 커밋>`으로 확인한다.
- EN 통화는 `billion/million won`, 라면은 `ramyeon`, 문맥으로 못 푸는 한국어 명사만 첫 등장에 짧게 설명한다.
- 선택적 가상화 원칙: 서울·강남·전세·정선·카카오톡·코스피는 실명, 변동 자산·기업·단지는 투명 아날로그를 쓴다. 기존 asset/event id는 저장 호환 때문에 바꾸지 않는다.

### 아트·오디오·입력

- **새 그림마다** 생성 전 기존 초상·동일 장소·인접 CG를 직접 보고 참조한다. 적용 전 실제 크기로 나란히 대조해 그림체가 다르면 다시 그린다.
- 주연은 투명 초상, 장소는 주연 없는 배경, 사건은 전용 CG. 공간·차량·복장·계절·나이·시선·어깨·손·소품 방향·반사를 확인한다.
- [화풍](docs/GANGNAM_INK_ART_DIRECTION.md)·[매 컷 대조](docs/ASSET_CONTINUITY_CHECKLIST.md)·사건별 `assets/*VISUAL_BIBLE.md`와 매니페스트를 따른다.
- 출시 오디오 원음은 실제 현장·사물 녹음 또는 녹음된 실악기 샘플만 쓴다(음악만 Suno 유료 생성곡 예외, DECISIONS 12-01). 코드 파형·생성 노이즈·런타임 합성은 금지.
- 마우스 호버와 키보드·패드 포커스는 같은 대상을 가리킨다. South=확인, East=취소 같은 의미 입력만 로직이 소유하고 실제 글리프는 `ControllerHints`가 결정한다.
- Steam/Steam Deck이 우선 출시 기준이다. 콘솔은 입력·10-foot 가독성·안전영역을 막지 않게 설계하되 승인·SDK·포팅 전에는 출시를 약속하지 않는다.

## 운영과 큐

- Claude는 설계·5언어 원고·판정·게임 문구 최종 검수, Codex는 교차 검토·구현·자산·빌드. 새 글은 [집필 규칙](docs/I18N_GLOSSARY.md)에 맞춰 병합 전 검수받는다. 결함은 오더, 반론은 `Codex 의견 (날짜)`에. 공유 파일은 자기 키·함수만.
- 사용자 브리핑은 오더 번호로 시작하지 않는다. 지금 고치는 대상·이유·플레이어가 체감할 변화와 다음 행동을 쉬운 한국어로 먼저 말하고, 오더 ID는 필요할 때 괄호 속 추적 정보로만 덧붙인다.
- 에이전트는 사용자의 지시를 무조건 긍정하지 않는다. 작품성·재미·정합성·유지보수성에 더 나은 대안이 있으면 근거와 비용으로 판단한다. 현재 위임된 개발·최종 검수의 권한과 증거 경계는 [`docs/WORK_UNIT.md`](docs/WORK_UNIT.md)의 판정 절을 따른다.
- **작업 중 발견한 것은 셋 중 하나로 처리한다.** ① **그냥 한다** — 오타·깨진 링크·죽은 주석·검사 오탐·실패 메시지 개선·등록 누락·재생성 문서·방금 헤맨 것을 스킬에 한 줄. ② **하면서 적는다** — 범위 안 판단은 근거를 커밋과 `WORK_LOG`에 남긴다. ③ **별도 판단한다** — 정본·서사·밸런스·신규 시스템·삭제·범위 확장·반쪽 기능·등급·법무는 [`docs/PROPOSALS.md`](docs/PROPOSALS.md)와 `WORK_UNIT`의 현재 권한 경계를 확인한다. 위임 범위의 판단을 사용자 재서명 대기로 돌리지 않되, 새 파일 범위는 별도 선언한다.
- **제안 자격은 "일하다 실제로 부딪혔는가"다.** 브레인스토밍 아이디어는 `docs/POST_LAUNCH_NOTES.md`로 간다. 열린 제안은 5건 상한·21일 만료이며 검사가 강제한다. **`권고`가 없는 제안은 판단을 떠넘기는 것이고, "안 하면 계속 무엇을 내는가"를 못 쓰면 그것은 제안이 아니라 취향이다.**
- 큰 작업과 [묶음](docs/DECISIONS.md)(작은 수정 5~10개)은 `CODEX_QUEUE.md` 프로토콜대로 `[~] 착수 — 만지는 파일: ...` 선언부터 푸시하고 끝나면 `[x]`·검증·`WORK_LOG`·다음 시작점을 쓴다. 오더 전환·하루 경과·자동 요약 때 새 세션. PR은 정적 감사·로컬 영향 검사 녹색이면 병합, 전체 감사는 main에서.
- 정본 규칙 변경, `finish_run` 라우팅, 밸런스 밴드 밖 수치, 큐에 없는 신규 시스템은 사용자 또는 활성 오더의 근거 없이 착수하지 않는다.
- 설계 문서의 "구현 예정"은 담당과 상태를 명시한다. 같은 기능을 Claude와 Codex가 이중 구현하지 않는다.
- Codex는 `main`에서 작업하고, Claude 브랜치 병합 요청이 있을 때 계보와 사용자 변경을 확인한 뒤 합친다.

## 검증

사건 활성화·배경·이야기 규칙 변경은 같은 커밋에서 검증:

```bash
python3 tools/context_manifest_check.py
python3 tools/audit_select.py -- <변경 파일...>
git diff --check
```

M01~M06 체험판은 전용 표적 차선만 쓰고 기존 24주·240주 검사는 실행하지 않는다.

- 아크 트리거 변경: `python3 tools/arc_flow_sim.py`
- 한영 사건·표면 변경: `python3 tools/en_coverage_check.py`
- 신규 바이너리 자산: 먼저 `godot --headless --import`
- 화면 작업: `ScreenshotQA.tscn`에서 해당 scope·KO/EN·목표 해상도만 우선 검증
- 오디오는 자동 검사와 별도로 실제 연속 청취가 필요하다.
- 전체 감사는 활성 오더가 명시한 공통 스키마·스케줄러·엔딩 변경, 챕터 승인,
  demo/full RC에서만 실행한다. 산문·번역·UI·월 배치 한 건은 영향 검사만 실행하며
  앞부분 수정 때문에 240주를 매번 다시 돌리지 않는다.

## 작업 종료

1. `CLAUDE.md`의 현재 상태를 한 줄로 갱신한다.
2. 구현 결과를 `docs/WORK_LOG.md`에 최신순으로 기록한다.
3. 새 설계 결정만 `docs/DECISIONS.md`, 수치 변경만 `docs/BALANCE.md`, 사용자 체험 노트만 `docs/DEMO_FIXLOG.md`에 쓴다.
4. 큐 상태와 활성 사양을 갱신한다.
5. 표적 검사·`git diff --check` 후 의도한 파일만 커밋. 매 푸시 전 해당 HEAD에서 `tools/`의 `chapter5_human_reject_audit.py`, `narrative_continuity_audit.py`, `context_manifest_check.py` 모두 python3로 통과. 작업 후 항상 원격 main에 푸시하고 커밋 일치를 확인한다(사용자 지시).
