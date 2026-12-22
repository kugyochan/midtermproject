# AGENTS.md — GAI3008 기말: Nextwatch v2 작업 규칙

이 파일은 Claude Code · Cursor · Copilot 같은 AI 도구가 함께 읽는다. 기준 문서: 기말 가이드 v2.3 (12/3), `docs/goal.md`.

## 목적
중간고사 UI 프로토타입을 **실제로 도는 Flutter 앱**으로 만든다. 개인 프로젝트이고, 모든 커밋은 본인(찬)이 본인 이름으로 남긴다. AI가 만든 코드는 사람이 읽고 판단한 뒤 커밋한다.

## 구조 (지킬 것)
```
lib/screens · lib/widgets   화면 — http를 직접 부르지 않는다
lib/providers               Provider(ChangeNotifier) — 화면끼리 나누는 상태
lib/data                    Repository · WeatherService — 요청은 여기에서만
lib/models                  JSON ↔ 모델
mock_server/                json-server (db.json, 시연 전 npm run reset)
test/                       단위 · 위젯 테스트 (가짜 Repository 사용)
```

## 반드시 (MUST)
- 서버 요청은 `NextwatchRepository`에만 둔다. 모든 요청은 async/await + timeout, 실패는 `ApiException`.
- 여러 화면이 같이 쓰는 상태는 Provider에 둔다(MoodProvider · HistoryProvider). 한 화면 안의 작은 상태는 StatefulWidget + setState.
- 서버를 기다리는 화면은 로딩 · 오류(다시 시도) · 빈 상태 · 데이터 4상태를 그린다.
- 저장은 **서버가 성공한 뒤에만** 화면에 반영한다(거짓 성공 금지).
- 입력은 Form validator로 검사하고, 규칙은 `RateValidators`처럼 테스트할 수 있게 뺀다.
- 애니메이션은 "왜 움직이는지" 한 문장이 있어야 하고, `MediaQuery.maybeDisableAnimationsOf`가 true면 끈다.
- 버튼에는 글자 또는 tooltip이 있어야 한다(스크린 리더). `Semantics(excludeSemantics: true)`로 버튼을 감싸지 않는다(탭 동작이 사라짐).
- 레이아웃은 창 너비(840 기준)로 분기한다.
- 끝나면 `flutter analyze`(오류 · 경고 0) · `flutter test` 통과를 확인한다.

## 하지 말 것 (MUST NOT)
- Firebase(Auth · Firestore 등) 사용 금지. 서버는 json-server.
- 로그인 · 결제 · 실제 개인정보 · 위치 권한 금지. 날씨는 서울 고정 좌표.
- 다크패턴 금지: 버튼 크기 차별, 평가 조르기, 이유 없이 미리 선택하기, 가입 강제.
- LLM API 호출 금지(AI 기능 없음). 추천 이유는 db.json의 준비된 데이터.
- `pubspec.yaml`에 패키지를 더하기 전에 이유를 말하고 사람에게 확인받는다. (지금: `http`, `provider`)

## 커밋 규칙
- 빌드가 성공할 때마다 커밋한다: analyze · test · build OK → 커밋 → `docs/progress.md`에 한 줄.
- 커밋 메시지: `무엇 — 왜` + 본문에 `AI: 수용/수정/폐기 + 이유` (예: `AI: 수정 — 낙관적 업데이트를 저장 성공 후 반영으로`).
- AI에게 맡긴 일은 `docs/prompt-log.md`에 번호를 붙여 적는다.
- 제출: 마지막 빌드 성공 커밋에 `git tag v2.0`.
