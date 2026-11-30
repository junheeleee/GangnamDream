# Steam Next Fest 준비 체크리스트

> [역사] 해당 시점의 계획·계측·판정 기록이며 현재 착수·출시 근거가 아니다.

기준일: 2026-09-01. 일정과 자격은 Valve의 공식 Steamworks 문서를 기준으로 한다.

> **현재 제출 대상:** 공개 데모는 `story_demo_rc` BUILD `2026.08.31.1`,
> M01~M06이다. 한 달 네 주이므로 내부 계측은 24주·정산 6회지만 범위를
> M07~M24로 넓히지 않는다. 사용자는 이 exact 구조와 출시 데모 범위에 GO했다.
> 옛 W1~W24 `demo_rc`/V2는 내부 호환·회귀 이력일 뿐 Next Fest 제출물이나
> 기본 외부 후보가 아니다. 본편 M01~M60과 Chapter 5는 HOLD이고,
> JA·zh-CN·zh-TW 원어민 지원 언어 claim은 OPEN이다.

## 2026년 10월 일정

| 마감/행사 | PDT | 한국 시각(KST) | 강남드림 작업 |
|---|---|---|---|
| 참가 등록 마감 | 8월 31일 23:59 | 9월 1일 15:59 | 유저가 최종 참가 여부 결정 및 Steamworks에서 등록 |
| 공식 트레일러 수집 | 9월 7일 | 9월 8일 전후 | 공개 스토어의 최신 트레일러 유지 |
| Press Preview용 제출 권장 마감 | 9월 21일 | 9월 22일 전후 | 데모 빌드와 스토어 페이지 심사 제출 |
| 필수 항목 심사 제출 마감 | 10월 5일 | 10월 6일 전후 | 재제출 여유를 두고 완료 |
| Press Preview 시작 | 10월 8일 10:00 | 10월 9일 02:00 | 참가 시 데모 공개 여부 선택 |
| Next Fest | 10월 19일 10:00 ~ 10월 26일 10:00 | 10월 20일 02:00 ~ 10월 27일 02:00 | 행사 전 데모 공개 및 실제 설치 스모크 |

공식 일정: [Steam Next Fest: October 2026](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest/2026october?l=english)

## 자격과 주의

- 기본 게임의 스토어 페이지가 공개 상태여야 한다.
- 행사 시작 전 누구나 플레이할 수 있는 데모가 있어야 한다.
- 정식 게임은 2026년 10월 26일 행사 종료 뒤 출시해야 한다.
- 한 타이틀은 Next Fest에 한 번만 참가할 수 있다. 다음 예정 회차는 2027년 2월이다.
- 데모 길이에 대한 Valve의 최소/최대 요구는 없다. 강남드림의 제품 범위는
  M01~M06이며 내부 24주 표식은 범위 모순이 아니다.
- Steam 심사는 약속한 기능과 실행 여부를 보는 심사이지 전체 QA가 아니다.
- 빌드와 스토어 자산은 해당 마감보다 최소 3~5영업일 먼저 제출한다.
- 데모는 행사 전 언제든 공개할 수 있지만, 데모 출시 알림 메일은 출시 후 14일 안에 한 번만 보낼 수 있다.

일반 규칙: [Steam Next Fest documentation](https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest?l=english)

## 저장소 준비 상태 — 현재 M01~M06 story_demo_rc

- [x] exact BUILD `2026.08.31.1`, profile `story_demo_rc`, 제품/package/manifest
      identity 봉인
- [x] M01~M06·내부 24주·정산 6회 완주와 사용자 구조·범위 GO
- [x] StoryMode 선택·장면 현지 행동만 노출하고 AP·`주력/함께/여력`·계획판 0
- [x] 한국어·영어·일본어·간체·번체 패키지 자동 패리티와 save/resume 계약
- [x] macOS 무인자 부팅, 검은 cover/input 해제, codesign·package audit
- [ ] JA·zh-CN·zh-TW 원어민 자연스러움 판정 및 지원 언어 claim
- [x] 스토어 설명, 태그, 실제 인게임 스크린샷 8장
- [ ] 30초/60초 트레일러 완성 (`ORDER-11`)
- [ ] 실제 Steam App ID로 플레이스홀더 교체
- [ ] Steamworks 기본 게임 스토어 페이지 공개 및 심사 통과
- [ ] Steamworks 데모 앱/Depot 구성 및 심사 통과
- [ ] 제출할 각 OS의 exact `story_demo_rc` 패키지 발급과 Steam 설치·첫 실행·
      저장 경로 스모크
- [ ] 현행 M01~M06 외부 신규 플레이어 세션으로 참가 시기 확인

Legacy W1~W24의 `gangnam_demo`, `--demo-build`, V2 서울 보드, W24 CTA,
Windows/macOS/Linux 해시는 계속 회귀·저장 호환 증거로 보존한다. 위 체크박스를
닫거나 Next Fest depot에 올리는 근거로는 쓰지 않는다.

## 2026-09-24 점검 — 저장소에서 확인한 막힘

- **공개 체험판 Windows·Linux(Steam Deck) 빌더가 없다.** `story_demo_rc` 전용
  builder는 `tools/build_story_demo_macos.sh` 하나다. `Windows Demo`·
  `Linux / Steam Deck Demo` preset은 legacy W1~W24 앱이므로 대신 올리지 않는다.
  같은 staging·manifest 절차의 Windows/Linux builder가 위 "각 OS의 exact 패키지"
  항목의 선행 작업이다. 2026-09-26 `tools/build_story_demo_desktop.sh`를 추가했다
  (`BUILD_PIPELINE.md` 해당 절). 실제 Godot으로 한 번 돌려 zip과 manifest를
  만들고, Windows PC와 Steam Deck에서 직접 실행해 봐야 닫힌다. 새 플랫폼 패키지가 다른 identity를 만들면 GO가 자동
  이전되지 않는다(`MASTER_RELEASE_AUDIT.md` Gate C).
- **상점 그래픽 규격 재확인 필요.** 현재 캡슐은 616x353 / 231x87 / 460x215이고
  세로 캡슐·라이브러리 자산(캡슐·히어로·로고)이 없다. Steam이 캡슐 규격을
  상향하고 세로 캡슐을 추가했다는 기억에 근거한 의심이며, 이 점검 환경에서는
  Steamworks 문서 접근이 막혀 확인하지 못했다. 파트너 화면에서 확인한다.
- **퍼블리셔 표기 불일치.** Demo·V2 preset은 `Junpac Games`, 정식 `Windows`
  preset의 `company_name`은 비어 있다.
- **외부 플레이테스트 0건.** 아래 참가 결정 게이트의 첫 조건이 미착수다.
  절차는 `PLAYTEST_KIT.md` 현행 절.
- **10월 회차 일정.** 등록 마감(9/1 KST)과 Press Preview 권장 제출(9/22 전후)은
  지났다. 필수 심사 제출 마감(10/6 전후)까지 위 막힘과 외부 플레이테스트를 모두
  닫기는 어렵다. 등록 여부를 파트너 화면에서 확인하고, 미등록이면 2027년 2월
  회차를 기본안으로 둔다.

## 참가 결정 게이트

10월 참가 여부는 자동으로 확정하지 않는다. 한 번뿐인 기회이므로 등록 전에 아래 증거를 모으고 유저가 결정한다.

- 현행 exact M01~M06 스토리 데모 무설명 외부 플레이테스트 5~10명 완료
- 치명적 진행 막힘 0건
- M06 뒤 기억나는 선택과 그 선택이 돌아온 장면을 각각 하나 이상 말한다
- 계속하고 싶은 인물·갈등과 그 이유가 각각 하나 이상 나온다
- 가장 자주 나온 혼란/이탈 원인 세 가지를 수정하고 재검증
- 최신 트레일러와 스토어 첫 화면이 실제 데모 품질을 정확히 대표

위 게이트와 Steamworks 등록 상태를 실제 파트너 화면에서 확인한 뒤 참가 여부를
사용자가 결정한다. 충족하지 못하면 2027년 2월 회차를 검토한다. 일정 연기는
실패가 아니라, 한 번뿐인 노출 기회를 덜 미완성인 빌드에 쓰기 위한 선택이다.
