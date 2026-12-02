# ORDER-844 E·F 검증 기록

## E 착수 (2026-12-02)

손조작 음원 파일과 `assets/audio/AUDIO_SOURCE_MANIFEST.json`·`AUDIO_SOURCE_LEDGER.md`를 소유한다. 기존 곡을 유지한다.

### F 착수 (2026-12-02)

첫 단위는 `tools/text_batch_apply.py`다. 위치별 원문 대조·5언어 교체·영수증 갱신·등급 변화 보고를 소유한다.

F① 완료. 도구는 기존 사건 두 선택을 바꾼 KO·EN·JA·zh-CN·zh-TW 실물 교환표의 미리보기·적용에 성공했다. 등급 crime 축 지문 변화와 원문 불일치 재시도를 검출했다. 역변환 뒤 5언어와 영수증 파일은 모두 바이트 단위 원복됐다.

F③ [~] 2026-12-02. `tools/full_game_localization_self_test.py`의 동결 숫자 검사·실제 소비자인 `tools/zh_translation_audit.py`와 `tools/ManualSaveCheck.gd`의 환경 전제, `tools/full_game_volume_audit.py` 구조 발견을 현재 소스에서 확인한다.

F② [~] 2026-12-02. 원격 main `2d345a45b`의 두 새 게임을 서로 다른 정책으로 격리 실행하고 `tools/foreground_weeks.py`와 `docs/queue_archive/ORDER-844-foreground-weeks.tsv`에 실제 선택 기록을 대조한다.

### Codex 의견 (2026-12-02) · F③ 본편 분량 기준선

- 근거. 현재 검사에서 지연 경로의 M39·41·42·45·46·48 여섯 `fallback0`가 `story_map.json`의 `EXPAND`와 `event_lifecycle.json`의 `author_only_event_ids`에 함께 있다. 실측 결과는 구조 발견 36개이며 이 여섯 건이 기존 기준선에 새로 생겼다.
- 대안. 2026-12-02 판정 요청. 결정 뒤 작품에서 실제로 도달할 수 있는 집합을 다시 측정해 기준선을 갱신한다. 여섯 건을 관측 부채로 일괄 수용하면 이후에도 소실을 검출할 수 없다.
- 비용. 진입을 선택하면 여섯 달의 조건·후속 장면을 각각 재현해야 한다. 보류를 선택하면 서사 지도와 수명 원장을 일치시킨 뒤 `full_game_volume_audit.py`를 재실행한다.

Claude가 여섯 경로 보류를 승인했다. ORDER-841에서 지연의 5년 차 진입을 측정한 뒤 재판정한다. 여섯 사건은 수명 원장의 저자 전용 목록에 유지된다. 분량 기준선은 기존 발견 30건을 그대로 두고 지정한 여섯 건만 추가했다. 60개월 지도와 현행 원고를 기준으로 관측값·원본 해시를 다시 산출했다.

F③ 급여 통지의 두 브랜드 검사에서 같은 KakaoBank 토큰을 연달아 소비한 결함을 수리했다. 전체 번역 자체 시험 275개와 zh 자체 시험 12,785개 통과. 개별 슬롯 검사도 Godot 4.6.2·격리 HOME·pre-autoload에서 전체 10슬롯과 성공 마커를 확인했다. 저장 실패를 의도적으로 만드는 검사 안의 경고는 원문 로그에 남긴다. 실패한 단언 0건.

## F② main 전경 표 (2026-12-02)

원격 main `2d345a45b35d87282b75a058a8a529bf9072f260`에서 새 기록 공간을 두 개 생성해 일반 진행으로 실행했다. [240주 전경 표](ORDER-844-foreground-weeks.tsv)는 각 판의 최종 `read_receipts`에 있는 사건 ID와 0부터 세는 선택 번호를 순서대로 적었다. 월과 주를 건너뛰어 붙이지 않는다. `completed`는 그 주의 완료 영수증, `observed`는 진행 중 관측, `unobserved`는 도달 전이다.

| 정책·시드 | 완료 주 | 결말 | 선택 기록 | 전경이 기록된 주 | 원본 JSONL SHA-256 |
|---|---:|---|---:|---:|---|
| `diligent_s01` | 240 | `with_daeun` | 235 | 176 | `9005f13c0ca2324974b229513d49dd7bf0defe030479a4dffeaea28c8c9b9d8f` |
| `gamble_s01` | 240 | `jiyeon_man` | 272 | 213 | `2af1cfe9e84e55c7ae1dc88db2ae8a80dcc8dbd7498a416ee9e07c6a1962bc80` |

실행 도구 `tools/full_story_policy_run.py run`은 각 판의 엔진 종료·성공 표시·상태 주입 여부를 확인했다. `tools/foreground_weeks.py`는 압축 해제한 원본의 SHA-256·프로필·커밋·종결 기록을 다시 확인한 후 표를 만든다. 도박 판에서 임포트 캐시 읽기가 오래 걸려 같은 캐시의 로컬 사본으로 연결했다. main의 추적된 604개 임포트 항목을 대조해 원본 파일·캐시 출력의 MD5가 모두 일치했다. 두 정책의 관측이며 도달률 또는 사람 체험 판정은 별도다.
