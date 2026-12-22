# 설계 설명 — 시스템 아키텍처 · 데이터 흐름

## 1. 시스템 아키텍처 (그리기 → 이해 → 코드와 확인)

```mermaid
flowchart TB
  subgraph UI["화면 (lib/screens · lib/widgets)"]
    A["A 오늘의 한 편"]
    E["E 상황 고르기 시트"]
    B["B 작품 상세 · G 어디서 볼까"]
    F["F 한 줄 평가 시트 (Form)"]
    C["C 내 기록"]
    D["D 취향 리포트"]
  end
  subgraph VM["ViewModel = Provider (lib/providers)"]
    MP["MoodProvider<br/>지금 상황"]
    HP["HistoryProvider<br/>내 기록 목록"]
  end
  subgraph DATA["Repository (lib/data)"]
    R["NextwatchRepository<br/>async/await · http"]
    W["WeatherService"]
  end
  JS[("json-server<br/>mock_server/db.json")]
  OM[("Open-Meteo<br/>날씨 API")]

  E -- select --> MP
  MP -- watch --> A
  A -- GET /picks --> R
  B -- GET /titles/:id --> R
  F -- add --> HP
  HP -- watch --> C
  HP -- watch --> D
  HP -- POST · DELETE /history --> R
  R <--> JS
  W --> OM
  W -- applyWeather --> MP
```

| 층 | 하는 일 | 하지 않는 일 | 파일 |
|---|---|---|---|
| 화면 | 그리기, 사용자 입력 받기, 로딩 · 오류 · 빈 상태 | 서버 주소 · http를 모름 | `lib/screens/*`, `lib/widgets/*` |
| Provider (ViewModel) | 여러 화면이 같이 쓰는 상태를 들고, 바뀌면 `notifyListeners()` | 그리지 않음 | `lib/providers/mood_provider.dart`, `history_provider.dart` |
| Repository | json-server 요청 · JSON → 모델 변환 · 오류를 `ApiException` 하나로 | 상태를 들고 있지 않음 | `lib/data/nextwatch_repository.dart` |
| json-server | 데이터 저장 (db.json) | — | `mock_server/` |

**왜 Provider인가:** 평가는 F 시트에서 만들어지지만 C 내 기록과 D 취향 리포트 두 화면에 보여야 한다. 화면끼리 값을 직접 넘기면 탭을 옮길 때마다 다시 불러와야 하고, 한쪽만 바뀌는 문제가 생긴다. 그래서 목록을 `HistoryProvider` 한 곳에 두고 두 화면이 `context.watch`로 같이 본다.

**코드와 확인:** `main.dart`의 `MultiProvider`가 Repository · MoodProvider · HistoryProvider를 앱 맨 위에 둔다. 테스트 `test/history_provider_test.dart`가 "저장 성공 → 목록 맨 앞 + 알림 1번", "저장 실패 → 목록 그대로"를 확인한다.

## 2. 데이터 흐름 뷰 — 평가 하나 따라가기

```mermaid
sequenceDiagram
  actor U as 사용자
  participant F as F 평가 시트 (Form)
  participant HP as HistoryProvider
  participant R as Repository
  participant JS as json-server
  participant C as C 내 기록 · D 취향 리포트

  U->>F: 별 5개 + "편하게 틀어 두기 딱 좋았어요" → 저장
  F->>F: validate() — 별점 1~5, 한 줄 2~50자
  alt 검증 실패
    F-->>U: 칸 아래 오류 문구 (저장 안 함)
  else 검증 통과
    F->>HP: add(title, stars, comment)
    HP->>R: await addHistory(entry)
    R->>JS: POST /history {titleId, stars, comment, rating, watchedAt}
    alt 저장 성공 (201)
      JS-->>R: {..., id}
      R-->>HP: HistoryEntry(id)
      HP->>HP: 목록 맨 앞에 넣기 → notifyListeners()
      HP-->>C: 다시 그리기 (새 기록 · "내가 남긴 평가 1편")
      F-->>U: 시트 닫힘 + 스낵바 "저장했어요 · 되돌리기"
    else 실패 (서버 꺼짐 · 6초 초과)
      R-->>F: ApiException
      F-->>U: 시트 안 오류 문구 + "다시 시도" (목록은 바뀌지 않음)
    end
  end
```

- **되돌리기:** 스낵바 "되돌리기" → `HistoryProvider.undo()` → `DELETE /history/:id` → 목록에서 빼고 다시 그림.
- **상황 하나 따라가기:** E에서 "가볍게" → `MoodProvider.select('light')` → A가 `didChangeDependencies`에서 새 `GET /picks?mood=light` → FutureBuilder 로딩 → 카드가 `AnimatedSwitcher`로 바뀜.
- **날씨:** 앱 시작 → `WeatherService.now()` (기다리지 않음) → 비 · 추위면 `MoodProvider.applyWeather()`가 "몰입해서"로 → A에 "날씨로 골랐어요". 사용자가 고른 상황이 항상 이긴다.

## 3. 상태 목록

| 상태 | 누가 들고 있나 | 누가 바꾸나 | 누가 보나 |
|---|---|---|---|
| 지금 상황 (mood) | MoodProvider | E 시트 · 날씨 | A |
| 내 기록 목록 | HistoryProvider | F 저장 · 되돌리기 | C · D |
| 지금 보는 후보 번호 | A의 State (setState) | "다른 후보 보기" | A만 |
| 별점 · 저장 중 · 오류 | F의 State / FormField | 사용자 입력 | F만 |
