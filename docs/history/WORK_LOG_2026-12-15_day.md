# 강남드림 작업 기록 2026년 12월 15일

## 2026-12-15

- 840 [경마](../BALANCE.md#finish840) · [8종 30회](../queue_archive/ORDER-840-EIGHT.md) · [VIP 48회](../queue_archive/ORDER-840-RETURNS.md) · [월말 24회](../queue_archive/ORDER-840-MIXED-20261215.md) · [추격](../BALANCE.md#race-chase) · [핀](../BALANCE.md#casino-practice) · [정산](../BALANCE.md#settlement840).

- ORDER-843 T2 [체험판 10경로](../DEMO_FIXLOG.md#demo10) 월말·경마·회고·승계 W48→49.

- ORDER-844 T2 [패드·저장](../INPUT_MATRIX.md#story-interactions). StoryMode → ChoiceClickGuard. 본문 연타12 오선택0, ↓→A 1회, 지연 5언어·피드3 복원 A 0→1, 무릎 전환 중복0. 실기 별도. EventDirectorCheck의 기본급 455만 원·입사 386만 7,500원·6개월 심사, 3년 차 사별 전후 음악 검증. FullGameRuntimeTrace 잔여 선택 시 실패. 한빛 수락·거절 W33, 영향 검사 81건, 경제 모의 12,000회. CI 실패명 표시. 검사 예외 추가 0.

- ORDER-844 T2. 실패 9건 수리. StoryMode 저장 복원만 전환 생략. 지연 ‘빌려온 목소리’ 단일 선택 저장 후 새 StoryMode에서 5언어 모두 첫 확인 0→1, `arc_jiyeon_verdict_decision` 진행. 대기 중 효과 없음. 무릎 사건 CG·W207 회의실→카페 강제 전환 없이 재현·수리. 최초 연출·전환 중 저장 차단 유지. 버전·경제·분기 불변.
- `ImageRegistry.gd`의 상견례 CG에 부모님 컷과 귀갓길을 연결했다. 현수 4년 차 문자 연출표 이동 1건만 원격으로 변경. W207 사복과 발화자, 통화 종료 시 상대·위치 제거, 상철 15개 원문과 발화별 페이지, 바카라 1판 순이익·최고 기록 95,000원, W209 보증 대체 분기, W216 연락 가능한 지연, 도박 회상 45건, 튜토리얼 완료와 포커스 복귀, 거래소 첫 표시와 5언어 닫기 문구를 검증했다. 기준값 완화 없음.
- 격리 Godot 4.6.2·정적·영향 95건·TutorialInput 통과. `SINGLE_CHOICE_CONTINUATION_OK cases=140 applied=135 chapter_cards=5`, `MANUAL_SAVE_CHECK_OK`. 독립 검수 visual_review의 복원 전환 2건은 준비 저장·동일 프로세스로 재현해 수정 전후 검사·코드 재확인. 실기·자연 진행·출시 판정은 별도다.

- 가족 CG 10컷 인물 식별 수정. 대화 연출용 CG에서만 `player`와 `eun_mom`을 민준과 다은 어머니의 기존 원화 기준에 연결했다. 지연 어머니 `yeon_mom`은 별도의 장면 인물로 등록했다. 이름표, 동석 명단과 결혼식 배우 목록은 유지한다. 두 어머니가 배경 인물로 내려가거나 동일인이 중복 등록되면 검사가 실패한다.

- [상황별 복장](../ART_AI_AUDIT.md#상황별-복장) T2. 민준·다은·지연·아버지·현수·성준의 대화, 회상, 외출, 월말 연락을 점검했다. 초상은 사건·연락 주제·기록 당시 주차로 고르고 화면의 이름과 발화자는 유지한다. 현수의 취업 사진, 군청 사진, 영상을 구별한다. 새 파일 자산, 선택 효과, 세이브 형식 변경은 없다. `story_rules.json` 변경 후 `full_game_volume_baseline.json`에서 해당 해시 한 줄만 갱신했다. 알려진 28건과 관측치는 동일하다.
- 격리 QA에서 CastVisualTime·StoryPresence·StoryPlayback·StoryBackgroundContext·GalleryReplaySnapshot·StoryDialogueHistory·CGRuntime 통과. 월말 연락 45, 앨범 45, 서울 코스와 답장 1,005개 화면 검사 통과. 사건 1,841건의 초상 경로 12,756조합, 수정 후 5언어 94개 실화면을 별도로 확인했다.
- 영향 검사 150개 중 재검사 포함 141개 통과. 나머지 9개는 수정 전 코드에서도 재현했다. `experience_grammar_check` 본 검사와 자체 검사 2개(기존 장면 ID 2개), RoutineBackgroundContext(216주 휴식), StoryNameplate 단일 선택(지연의 음성 선택 결과), ManualSave(카지노 복귀·날짜 문구 등), CoreChoiceSlice·AddictionArc(거울 분기), TutorialInput(해제된 객체), TextMaterial(거래창 닫기)이다. 저장·선택·밸런스와 기준값은 건드리지 않았다.

- [서울 두 컷 답장·외출복](../ROMANCE_SYSTEM.md) T2. 첫 정산은 새 게임 W1~4로 도달했다(`FAIR_CHECK_OK 116`). 이후는 준비한 월말이다. 내 방 → 서울 지도 → 같은 사람·같은 출발지에서 두 달에 걸쳐 두 행선지를 방문 → 다음 정산 연락처에서 한 장을 고른다. 평소 만남을 택하면 사진은 다음 달에도 남는다. 보낸 사진에만 답장이 남고 같은 코스로 다시 받을 수 없다.
- `SeoulTrails.commit`(251) 촬영 → `MonthVisits.commit`(152)에서 그달 대화와 실제 외출복을 한 번 저장 → `SeoulTrails.note`(139)와 `_afterword`(171)가 여행첩·액자·종막에서 회수한다. 다은이 노래를 이어 부른 남산 사진과 한강의 첫차 방송은 후일담도 다르다. 미리보기 취소, 빠른 재입력, 송신 뒤 옷 교체, 옛 저장, 다른 사람 옷, 귀향·부산·결별, 뒤늦은 다른 코스와 전시 우선순위를 확인했다.
- `EveningRoom`은 사진·날짜·당시 대사와 인물 초상을 나란히 두고 전송할 때만 종이 위에 답장과 서명을 보이고 `ink_move`를 재생한다. 서울 동행·데이트·답장의 외출복 판정은 `EveningKeepsakes`(276)이 맡는다. 960×600·1280×800 실창 각 5언어 1,005상태, 퍼즐 1,440조건, W208 저장과 W232 재저장·복원, 연락처 45상태. 실물 패드와 연속 5년 체감은 미확인.
- 검수 중 일반 연락 가림, 연타 전송, 추후 미답장 코스에 의한 후일담 교체, 다은의 근무복 고정을 수정했다. 기존 검사의 명패 표본·반환형·배경 초점 판정도 보완했다. 이야기 밖의 노동·월말 9개 화면은 별도 경로로 패드 입력 시 표시된 스크립트까지 검사했다(`HANDS_ON_PAD_OK rows=30 cases=50 widgets=14`).

- 영향 검사 39건 통과. 서울 골목을 가속 검사할 때 종료 시 남던 환경음은 실제 시간으로 재검사했다. 300상태씩 4회 반복 후 매번 플레이어 17개, 재생 중 0개, 리소스 370개였다. 골목 패드 검사도 실제 시간으로 실행해 종료 시 남는 객체 경고가 없음을 확인했다. 게임 재생 속도와 음원은 그대로 뒀다.

- [Mac 빌드 보관](../BUILD_PIPELINE.md#mac-전달본-자동-보관). 패키지 발행 뒤 데모와 본편을 따로 세고 외장 디스크를 재확인한다. 숫자순·손상·중단·재시도·실행 중 보호 등 임시 폴더 검사 10건. 서명된 앱의 복사본 8개 중 6개를 남기고 두 개를 이전해 파일 14개와 서명을 다시 확인했다. 게임 데이터와 구 RC는 자동 보관에서 제외했다.
- 기존 Mac 시험 패키지의 UIStyle이 불러오는 GangnamPalette와 UID가 복사 목록에 없어 이전 커밋에서도 검사가 실패했다. 시험용 패키지의 파일 목록만 보완했다.

- [두 컷](../ROMANCE_SYSTEM.md) 12갈래·1440·515×2.
