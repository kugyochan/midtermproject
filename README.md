# Nextwatch v2

> 고민 30분 대신, 오늘 밤 한 편 — 추천 이유를 보고 2탭 만에 볼 작품을 정한다

GAI3008-01 응용모바일프로그래밍 · 2026-2 **기말 프로젝트** (개인) · 중간고사 UI 프로토타입을 **실제로 도는 Flutter 앱**으로 키웠습니다.
Flutter · Dart · Provider · json-server · Open-Meteo (Firebase 없음)

| 문서 | 내용 |
|---|---|
| [docs/goal.md](docs/goal.md) | 기말 정의서 — 문제 · 화면 5개 · 기술 계획 · 다크패턴 없는 설계 |
| [docs/architecture.md](docs/architecture.md) | 시스템 아키텍처 그림 · 데이터 흐름 뷰 · 상태 목록 |
| [docs/menu.md](docs/menu.md) | 자유 확장 메뉴 3줄 |
| [docs/user-review.md](docs/user-review.md) | 실기기 사용자 리뷰 기록 |
| [docs/store.md](docs/store.md) | 스토어 페이지 (이름 · 부제 · 설명 · 스크린샷 3장) |
| [docs/portfolio.md](docs/portfolio.md) | 포트폴리오 한 장 |
| [docs/progress.md](docs/progress.md) | 빌드 성공 커밋 기록 |
| [docs/prompt-log.md](docs/prompt-log.md) | AI 사용 기록 (수용 · 수정 · 폐기) |
| [AGENTS.md](AGENTS.md) | AI 도구 작업 규칙 |

---

## 1. 문제 정의

**평일 밤 OTT 이용자가 볼 작품을 고르다 지치는 순간을, 추천 이유와 함께 한 편을 먼저 보여 줘 2탭 안에 결정하는 순간으로 바꾼다.**

- 근거: 키노라이츠 리뷰 #12 "뭐하나 터치해서 넘어가고 볼라면 한참 기달려야되고" · 저니맵 최저점 3단계 "비교하기"(감정 −2)
- 성공 기준: "이걸로 볼래요"까지 탭 약 8 → 2, 결정까지 1분 안 (실기기 사용자 리뷰로 확인)

## 2. 화면 흐름 (5개, 모두 동작)

| A 오늘의 한 편 | E 상황 고르기 | G 어디서 볼까 | F 한 줄 평가 | C 내 기록 |
|---|---|---|---|---|
| <img src="docs/images/final/a_light.png" width="150"> | <img src="docs/images/final/e_mood.png" width="150"> | <img src="docs/images/final/g_where.png" width="150"> | <img src="docs/images/final/f_filled.png" width="150"> | <img src="docs/images/final/c_history_new.png" width="150"> |
| GET /picks · 카드 전환 애니메이션 | MoodProvider | GET /titles/:id | Form 검증 · POST /history | HistoryProvider · 바로 반영 |

| 비 오는 밤 (날씨 API) | 입력 검증 오류 | 저장 + 되돌리기 | B 작품 상세 | D 취향 리포트 |
|---|---|---|---|---|
| <img src="docs/images/final/a_weather.png" width="150"> | <img src="docs/images/final/f_errors.png" width="150"> | <img src="docs/images/final/f_saved.png" width="150"> | <img src="docs/images/final/b_detail.png" width="150"> | <img src="docs/images/final/d_taste.png" width="150"> |

**가장 중요한 한 장면:** 상황을 "가볍게"로 바꾸면 추천 카드가 부드럽게 바뀌고 → "이걸로 볼래요" → "다 봤어요 · 평가하기" → 별 5개 + 한 줄 → 저장하면 **내 기록 맨 위와 취향 리포트에 바로** 나타난다.

## 3. 최소 기술

| 기술 | 어디에 | 코드 |
|---|---|---|
| Future · async/await | json-server GET · POST · DELETE를 기다림 | `lib/data/nextwatch_repository.dart` |
| Stateless · Stateful | 카드 · 별점 줄 = Stateless / A 후보 번호 · F 저장 중 · 오류 = Stateful | `lib/screens/`, `lib/widgets/sheets.dart` |
| Form · 입력 검증 | 별점 1~5 필수 · 한 줄 2~50자 | `RateValidators`, `RateSheet` |
| FutureBuilder | 로딩 · 오류(다시 시도) · 빈 상태 · 데이터 | A · B · C · D · E |
| Provider | MoodProvider(E → A) · HistoryProvider(F → C · D) | `lib/providers/` |
| json-server | `/picks` `/titles` `/moods` `/history`(GET · POST · DELETE) `/taste` | `mock_server/` |
| 외부 API | Open-Meteo 날씨 (키 없음) — 비 · 추위면 "몰입해서" | `lib/data/weather_service.dart` |
| 애니메이션 | 추천 카드 `AnimatedSwitcher` 페이드 + 슬라이드, 동작 줄이기면 끔 | `PickSwitcher` |

## 4. 설계

```
화면 (A · B · C · D · E · F · G)
   ↓ context.watch / read
Provider (MoodProvider · HistoryProvider)
   ↓
Repository (async/await · http)          WeatherService → Open-Meteo
   ↓
json-server (mock_server/db.json)
```

그림과 데이터 흐름(평가 하나 따라가기)은 [docs/architecture.md](docs/architecture.md).

## 5. 실행 방법

필요한 것: Flutter 3.x, Node.js 18 이상

```bash
# 1) 서버 (터미널 1)
cd mock_server
npm install
npm start              # http://localhost:3000 · 같은 Wi-Fi에서도 접속 가능(--host 0.0.0.0)
npm run reset          # 시연 전: 저장된 평가를 지우고 처음 데이터로 (db.seed.json → db.json)

# 2) 앱 (터미널 2, 저장소 맨 위 폴더)
flutter pub get
flutter run -d chrome          # 또는 -d macos
```

### 실기기 (같은 Wi-Fi)

1. 맥북 IP 확인: `ipconfig getifaddr en0` (예: 192.168.0.12)
2. 폰을 USB로 연결 → `flutter devices`로 보이는지 확인
3. `flutter run -d <기기> --dart-define=API_BASE=http://192.168.0.12:3000`
   - iPhone: Xcode에서 Runner → Signing & Capabilities → Team(본인 Apple ID) 선택, 폰에서 설정 → 일반 → VPN 및 기기 관리 → 개발자 신뢰. "로컬 네트워크" 접근 허용.
   - Android: 개발자 옵션 → USB 디버깅 켜기
4. macOS 방화벽 창이 뜨면 node 허용

- 안드로이드 에뮬레이터는 자동으로 `http://10.0.2.2:3000`.
- **오류 상태 보기:** 서버를 끄고(Ctrl+C) "다시 시도" 또는 평가 저장 → 시트 안 오류 + 다시 시도.
- **빈 상태 보기:** 내 기록 → "보고 싶어요".
- **동작 줄이기:** iPhone 설정 → 손쉬운 사용 → 동작 → 동작 줄이기 / Android 설정 → 접근성 → 애니메이션 삭제.

## 6. 검증

```bash
flutter analyze      # 오류 · 경고 0
flutter test         # 11개 통과
```

| 테스트 | 확인하는 것 |
|---|---|
| `test/validators_test.dart` | 별점 1~5 필수, 한 줄 2~50자, 별점 → 3단계 |
| `test/history_provider_test.dart` | 저장 성공 → 목록 맨 앞 + 알림 / 실패 → 목록 그대로 / 되돌리기 |
| `test/rate_sheet_test.dart` (위젯) | 빈칸 저장 → 오류 문구 / 채우면 POST 1번 / 서버 실패 → 다시 시도 |

사용자 리뷰 — iPhone 실기기 4명 (본인 + 가족 3명): 처음 쓰는 3명 평균 33초 · 5탭, 모두 1분 안: [docs/user-review.md](docs/user-review.md)

## 7. 알리기

- 스토어 페이지: [docs/store.md](docs/store.md) · 이미지 `docs/store/store_1~3.png`
- 발표 영상 (6분 이내, 일부 공개): https://youtu.be/VW8Isaxd30E
- 발표 자료: `docs/발표자료_기말.pdf`

## 8. 중간고사 → 기말

| | 중간고사 (10/29) | 기말 (v2.0) |
|---|---|---|
| 데이터 | GET만 | GET + **POST · DELETE** (평가 저장 · 되돌리기) |
| 상태 | setState 금지, 화면 다시 열기 | **Provider**로 화면끼리 공유 |
| 평가 | 3단계 버튼 → 스낵바만 | **Form** 별점 + 한 줄, 검증, 저장 |
| 움직임 | 없음 | 추천 카드 전환 (AI 협업, 동작 줄이기 대응) |
| 외부 | 없음 | 날씨 API |
| 검증 | analyze | analyze + **테스트 11개** + 실기기 리뷰 |
