# 2026-12-05 밤샘 검토 기록

### 밤샘 작업 결과

**main CI 수리.** 첫 청구서 재생 기록을 장면 진입에서 캡처하고 실제 화면 표시 후 저장 문단을 복원하는 순서를 검사한다. 장면 재생·미래 장면 색·첫 상환 PIN 검사는 시간 카드를 정상 종료한 뒤 본 화면을 검증한다. 인과 원장·반례 자가검사, 전환 3종, PIN 5언어 × 2입력, 수동 저장, 체험판 30개월 조합을 로컬에서 통과했다.

| 번호 | 상태 | 확인한 내용과 증거 |
|---|---|---|
| 1 | 완료 | 집 여섯 곳·은행·라운지·중개사무소 PIN 정렬. [세 화면 비율 27장](../queue_archive/ORDER-843-FIRST-PLAYER-CAPTURES.zip) |
| 2 | 완료 | 5언어 × 6개월 카드에서 사건 제목이 빠지고 지표·목표 줄이 유지된다. [30장](../queue_archive/ORDER-843-FIRST-PLAYER-ART.zip) |
| 3 | 원화 완료 · 원고 인계 | 첫 수첩·검정 소매, 집 6곳의 1·3·5년 차 마모 대조. [전후 그림](../queue_archive/ORDER-843-FIRST-PLAYER-ART.zip) · [Claude 원고 필요](../DEMO_FIXLOG.md) |
| 4 | 완료 | 무릎 회상 세 컷의 장판·벽지·그림자 보정. [앞뒤 장면 비교](../queue_archive/ORDER-843-FIRST-PLAYER-CAPTURES.zip) |
| 5 | 완료 | 시간 점프 4곳 × 5언어, 저동작·건너뛰기와 영어 한글 누출 검사. [제품 자막](../../locale/prologue_time_cards.json) |
| 6 | 완료 | 프롤로그 4곳과 월별 대표 장면 끝 1.5초 여운·새 입력 대기. [사건 목록](../../content/meta/scene_end_holds.json) |
| 7 | 제작 완료 · 화풍 판정 대기 | [월별 PNG 12장·원화별 색온도와 채도](../queue_archive/DEMO-ART-CONTACT-2026-12-05.md) |
| 8 | 조사 완료 · 제보 장면 미특정 | 단일 선택 확정 15건. [목록과 전환 전후 30장](../queue_archive/DEMO-SINGLE-CHOICE-2026-12-05.md) |
| 9 | 조사 완료 | 3정책 본편 새 게임 W1~48, 번역·손조작·원화·종료/저장 경계. [월별 준비도](../queue_archive/DEMO-Y1-READINESS.md) |
| 10 | 조사 완료 | 이름 있는 인물의 첫·두 번째 등장과 누적 읽기 추정 분. [정책별 인물표](../queue_archive/DEMO-Y1-READINESS.md#이름-있는-인물의-첫-등장과-재등장) |
| 11 | 조사 완료 | 몰빵 11판 신규 도달·5판 이탈. 숙련 기존 유일 성공 시드는 한빛 편성 후 매매 기회가 23회에서 0회로 줄었다. [짝지은 시드와 실제 체결](../queue_archive/DEMO-Y1-E5-DIAGNOSIS.md) |

원본에 있는 SNS 게시자 3명과 초상 없이 대사·연락으로 나온 인물까지 월별 표에 포함했다. 현행 게임의 M06까지 새 저장 완주도 다섯 언어에서 확인했다(한국어·간체 패드, 영어·번체 키보드, 일본어 마우스).

공개 데모 종료는 M06이다. 1년판 종료 지점 변경과 RC 제작은 아침 사용자 결정 대기다.

- 밤샘 10 완료. [준비도 보고서의 인물표](../queue_archive/DEMO-Y1-READINESS.md#이름-있는-인물의-첫-등장과-재등장)에 정책별 첫·두 번째 사건의 주차·누적 읽기 추정 분과 다른 주 재등장을 기록했다. 재혁은 세 경로 모두 W48까지 두 번째 별도 사건이 관측되지 않았다.

- 밤샘 9 완료. 성실·투자·관계 모두 본편 새 게임에서 W48 보스와 후속 회상을 거쳐 W49 진입 시점에 결산 48회를 확인했다. M07~M12 실제 23사건의 185개 번역 필드는 5언어 모두 기입됐다. 병원 복도로 표시된 수면부족 장면을 재검토 후보로 남겼다. [준비도·실행 원본](../queue_archive/DEMO-Y1-READINESS.md).

- 밤샘 8 조사 완료. 공개 데모에서 선택지 하나가 이어 읽기로 확정되는 사건 15개를 확인했다. [목록과 전환 직전·직후 30장](../queue_archive/DEMO-SINGLE-CHOICE-2026-12-05.md). 노트 4의 실제 제보 시점은 여전히 미확정이다.

- 밤샘 7 완료. 세 정책의 48주 실행, 현재 체험판 분기와 1장 지도·후속 선택을 대조해 월별 RGB PNG 12장과 색온도·채도 표를 만들었다. [원화 대조표](../queue_archive/DEMO-ART-CONTACT-2026-12-05.md). 화풍 판정은 Claude 대기.

- 밤샘 6 완료. 결과의 마지막 글자 뒤 1.5초, 새 입력으로 건너뛰기 및 수동 읽기 정지를 실행 검증했다. 프롤로그는 story_knee_choice, story_last_payment_exit, story_prologue_dad, story_prologue_goal. M01~M06은 arc_temptation_01, arc_temptation_clean/fallout(갈래별), arc_daeun_01_meet, arc_sangchul_01_meet, arc_jaehyuk_01_reunion, order124_m6_first_bill. [연출 원장](../../content/meta/scene_end_holds.json).

- 밤샘 5 완료. 네 시간·장소 카드에 승인된 5언어 자막을 등록했다. Godot 20회 진입·저동작·건너뛰기, 영어 한글 누출 0건. [원장](../DEMO_FIXLOG.md).
- 밤샘 1·2·3·4는 main 559985db에 반영된 기존 수리다. [PIN 27장·무릎 전후 10장](../queue_archive/ORDER-843-FIRST-PLAYER-CAPTURES.zip), [월 카드 30장·첫 수첩 전후·주거 6곳 연차별 그림](../queue_archive/ORDER-843-FIRST-PLAYER-ART.zip)의 파일 수와 압축 무결성을 재확인했다.

- [체험판 첫 플레이](../DEMO_FIXLOG.md). 월 카드 예고 제거, 새 수첩과 민준 손 교체, 장면 끝 여운과 프롤로그 시간 카드 연결. 5언어 새 게임 완주 및 원화 대조표 기록. Claude 원고 병합 뒤 RC.

- [첫 실플레이 수리 1·2](../queue_active/ORDER-843.md#codex-의견-2026-12-05--첫-실플레이). 원화마다 그려진 유리 중앙에 PIN 입력판을 맞췄다. 아버지 회상 세 컷은 장판과 벽지에 돌던 붉은 갈색을 줄이고 그림자를 중성으로 보정했다.

[12월 4일 작업 기록](../history/WORK_LOG_2026-12-04_day.md)
