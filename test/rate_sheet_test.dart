import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextwatch/providers/history_provider.dart';
import 'package:nextwatch/widgets/sheets.dart';
import 'package:provider/provider.dart';

import 'fakes.dart';

/// 테스트 3 (위젯) — F 한 줄 평가 시트: 빈칸이면 오류 문구, 채우면 POST가 한 번 간다.
void main() {
  Future<FakeRepository> pumpSheet(WidgetTester tester, {bool failPost = false}) async {
    final repo = FakeRepository(failPost: failPost);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => HistoryProvider(repo),
        child: MaterialApp(home: Scaffold(body: RateSheet(item: sampleTitle))),
      ),
    );
    return repo;
  }

  testWidgets('빈칸으로 저장하면 오류 문구가 보이고 저장되지 않는다', (tester) async {
    final repo = await pumpSheet(tester);
    await tester.tap(find.text('저장'));
    await tester.pump();

    expect(find.text('별점을 1개 이상 골라 주세요.'), findsOneWidget);
    expect(find.text('한 줄 평가를 적어 주세요.'), findsOneWidget);
    expect(repo.posted, isEmpty);
  });

  testWidgets('별 4개 + 한 줄을 채우면 저장된다', (tester) async {
    final repo = await pumpSheet(tester);
    await tester.tap(find.byKey(const ValueKey('star-4')));
    await tester.enterText(find.byType(TextFormField), '잔잔해서 좋았어요');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(repo.posted.single.stars, 4);
    expect(repo.posted.single.comment, '잔잔해서 좋았어요');
  });

  testWidgets('서버 저장이 실패하면 오류 문구와 다시 시도 버튼', (tester) async {
    await pumpSheet(tester, failPost: true);
    await tester.tap(find.byKey(const ValueKey('star-3')));
    await tester.enterText(find.byType(TextFormField), '그저 그랬어요');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(find.textContaining('저장하지 못했어요'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
  });
}
