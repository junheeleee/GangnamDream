# 회사·회의실 장면이 늘 밤으로 보이는 문제 — 낮 일터 배경 (Claude 진단 → Codex 자산·배선, 2026-12-09)

> 사용자: “회사 장면들이 계속 밤인 거 같던데 왜 밤이지? 회사는 낮에 다니잖아.”

## 원인

- 사무실 기본 배경 `office` = `assets/backgrounds/office_desk.png`는 **야근하는 밤 사무실** 그림이다. 창밖 야경, 켜진 스탠드, 빈 자리들이 보인다.
- 이 한 장이 다음 경로에서 모두 쓰인다.
  - 사건 85개의 명시 배경(`"background": "office"`)
  - 일·직장 태그·“회사/사무실/직장” 단어가 있는 사건의 자동 배경(`ImageRegistry.gd` 902행 부근)
  - 현재 직장 배경(`current_workplace`, 683행·211행)
  - 이력서 화면(`MainGame.gd` `BG_OFFICE`·`resume`)
  - 아르바이트 미니게임(`ArubaGame.gd` 397행)
  - 5년차 지원 복귀 배경(`YearFiveChoices.gd` `APPLY_RETURN_BACKGROUND`)
- 낮의 회사는 따로 그린 적이 없다. `office_interview_day`는 작은 면접실 한 칸이라 팀 자리·회의 장면을 대신할 수 없다.

## 산문 기준 판정(Claude)

명시 배경이 `office`인 85개 중 산문이 실제로 밤·늦은 저녁인 것은 8개다.

| 밤으로 남길 사건 | 근거 |
|---|---|
| `overtime_delivery_00` | “또 야근이다. 저녁 여덟 시.” |
| `arc_y1_jaehyuk_open_door` | 저녁 방문, 퇴근한 자리의 종이컵·야근 식권 |
| `arc_y5_final_offer_career_boss` | 퇴근 방송 뒤, 불 꺼진 팀 자리 |
| `arc_y5_startup_after_goal_cofounder` | 그날 밤, 마지막 팀원이 나가는 순간 |
| `arc_y5_startup_boundary_cofounder` | 늦은 밤 사무실 |
| `arc_y5_startup_offer_c0` | 금요일 저녁, 장애 알림 |
| `callback_overtime_boundary_echo` | 눈치 야근의 압박 |
| `arc_y5_name_copy_delivered_hyunsu_career` | 퇴근 뒤 회계법인 1층, “이 밤” (장소가 로비라 별도 배경이 더 맞다) |

나머지 77개는 낮이거나 시간 언급이 없다. 회의, 발표, 오전 8시 37분, 오후 4시 20분, 점심, 업무 중 등이다. 시간 언급이 없는 일반 직장 장면도 낮이 기본이다.

## 같은 문제가 있는 다른 일터 배경 (사용자 추가 지적: “회의실도 밤이었던 거 같고”)

| 배경 | 그림 | 쓰는 사건 | 산문상 밤 | 나머지 |
|---|---|---|---|---|
| `meeting` (`investment_meeting.png`) | 밤 야경 회의실 | 41 | 9 | 32 (오후 세미나·임원 회의 전 아침·연말 면담·계약 회의실) |
| `realestate_office` | 비 오는 저녁 중개사무소 | 27 | 3 | 24 |
| `scalping_room` (`scalping_trading_room.png`) | 한밤 트레이딩 책상 | 단타 미니게임 | — | 국내 단타는 장중(09:00~15:30)이라 낮이 맞다 |

밤으로 남길 회의실 장면은 9개다.
- `arc_34_doors_open`(밤 9시 설명회 뒤)
- `arc_y5_career_reviewer_receipt_minseo`(막차)
- `arc_y5_final_offer`
- `arc_y5_startup_c2_sign_self`(새벽)
- `arc_y5_three_in_room_career`(밤 8시 10분)
- `arc_y5_three_in_room_decision`·`_blocked_review`·`_other_actor`(밤 9시 4x분)
- `arc_y5_startup_final_offer_acquirer`(퇴근 불이 꺼지는 저녁)

`arc_y5_final_offer`는 시각이 산문에 없다. 같은 묶음의 `three_in_room_decision`이 밤이라 밤으로 둔다.

밤으로 남길 중개사무소 장면은 3개다: `arc_pre_ending_summit`, `arc_y5_general_pre_ending_summit_exact`, `arc_invest_guidance`.

## Codex 지시

1. **자산:** `assets/backgrounds/office_day.png`, 1280×800. `office_desk`와 같은 층·같은 책상 배치의 오전~오후 버전이다.
   - 창밖은 낮의 도시이고, 천장 형광등이 켜져 있고, 스탠드는 꺼져 있다.
   - 주요 인물은 넣지 않는다(장소 배경 규칙). 빈 의자와 쓰던 흔적 정도만 둔다.
   - 아트 방향·후처리는 `GANGNAM_INK_ART_DIRECTION`을 따르고, 외주 0원 규칙을 지킨다.
2. **배선:**
   - `ImageRegistry`의 `"office"`가 `office_day.png`를 가리키게 한다.
   - 기존 밤 그림은 `"office_night"` 키로 보존한다.
   - 위 표 8개 사건의 `background`를 `"office_night"`로 바꾼다. `callback_hoesik_payoff`(회식 뒤)는 산문을 확인해 같이 판정한다.
   - `current_workplace` 기본값, 자동 배경, `BG_OFFICE`/`resume`, `ArubaGame`, `YearFiveChoices`는 낮 `office`를 따른다.
3. **같은 방식으로 회의실·중개사무소·단타 방:**
   - `meeting_day.png`·`realestate_office_day.png`를 같은 구도의 낮 버전으로 만든다.
   - 기본 키 `meeting`·`realestate_office`는 낮을 가리키게 하고, 기존 그림은 `meeting_night`·`realestate_office_night`로 보존한다.
   - 위 목록의 밤 장면만 `_night` 키로 바꾼다. `StoryMode.gd`의 W117·W177 회의실 고정 배경(5629·7220·7703~7734행)도 산문 시각을 확인해 맞춘다.
   - 단타 방은 장중 낮 버전을 만들어 미니게임 기본으로 쓴다.
4. **검증:** `godot --headless --import`, `scene_audio_contract_check`, `release_content_inventory`(배경 해시가 있으면), 그리고 `ScreenshotQA`에서 낮 사무실 장면 하나와 밤 장면 하나를 KO/EN으로 확인한다.

산문은 바꾸지 않는다. 그림을 산문에 맞춘다.
