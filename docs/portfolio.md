# 포트폴리오 — Nextwatch v2

**찬 · 연세대학교 글로벌인재대학 · GAI3008-01 응용모바일프로그래밍 기말 (개인, 2026-2)**
저장소: https://github.com/kugyochan/midtermproject (태그 `v2.0`) · 발표 영상: (YouTube 링크)

<img src="store/store_1.png" width="220"> <img src="images/final/f_filled.png" width="220"> <img src="images/final/c_history_new.png" width="220">

## 한 줄 소개
OTT 이용자가 평일 밤 볼 작품을 고르다 지치는 순간을, **추천 이유와 함께 한 편**을 먼저 보여 줘 2탭 안에 정하게 바꾼 Flutter 앱.

## 문제 → 근거
- 유사 앱(키노라이츠) 리뷰 17건 분석, 대표 리뷰 #12 "뭐하나 터치해서 넘어가고 볼라면 한참 기달려야되고"
- 사용자 저니 6단계 중 최저점 = "비교하기" (감정 −2)

## 내가 한 일
| 단계 | 한 일 |
|---|---|
| 기획 (중간고사) | 현행 분석, 저니맵, 피쉬본 · 5 Why, 닐슨 원칙 카드 10장, 셀프 논증 쟁점 5개, 디자인 가이드 |
| 구현 (기말) | Flutter 화면 7개(A–G), Provider 2개, Repository, Form 검증, json-server POST/DELETE, 날씨 API, 전환 애니메이션 |
| 검증 | 테스트 11개(단위 · Provider · 위젯), 실기기 사용자 리뷰 __명 |
| 알리기 | 스토어 페이지, 6분 발표 영상 |

## 설계 결정 3가지
1. **저장이 성공한 뒤에만 화면에 반영** — AI가 제안한 낙관적 업데이트를 고쳤다. 서버가 꺼져 있는데 "저장됨"으로 보이면 거짓 피드백(닐슨 P01).
2. **애니메이션은 이유가 있을 때만** — 추천이 바뀌었다는 신호로만 쓰고, 동작 줄이기면 끈다. Hero · 3D 뒤집기 제안은 버렸다.
3. **다크패턴 없는 설계** — 결정 버튼과 "다른 후보 보기"를 같은 크기로, 평가를 조르지 않고, 날씨로 미리 고를 때는 이유를 보여 준다.

## 결과
- 탭 수: 약 8 → 2 ("이걸로 볼래요"까지)
- 사용자 리뷰: 평균 결정 시간 __초 (목표 60초) — [user-review.md](user-review.md)

## 배운 점
- (직접 쓰기) 예: 중간고사에서 "감점"이던 POST · Provider가 왜 필요한지, 직접 상태를 나눠 보고 알게 됐다.
- (직접 쓰기) AI 코드를 그대로 쓰지 않고 "왜 이 코드인가"를 판단하는 기준(원칙 카드 · 리뷰 근거)이 있어야 했다.

## 기술
Flutter 3 · Dart · Provider · http · json-server 0.17 · Open-Meteo · flutter_test · Git/GitHub · Claude (AI 보조, 기록: prompt-log.md)
