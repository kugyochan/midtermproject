import 'package:flutter_test/flutter_test.dart';
import 'package:nextwatch/providers/history_provider.dart';

import 'fakes.dart';

/// 테스트 2 — HistoryProvider: 저장이 성공해야만 목록이 바뀌고, 화면에 알린다.
void main() {
  test('평가를 저장하면 목록 맨 앞에 들어가고 notifyListeners가 불린다', () async {
    final repo = FakeRepository();
    final provider = HistoryProvider(repo);
    await provider.ensureLoaded();
    var notified = 0;
    provider.addListener(() => notified++);

    final saved = await provider.add(title: sampleTitle, stars: 5, comment: '  여운이 길었어요  ');

    expect(provider.entries.first.id, saved.id);
    expect(provider.entries.length, 2);
    expect(provider.myRatings.single.comment, '여운이 길었어요'); // 앞뒤 공백 정리
    expect(repo.posted.single.rating, 'good');
    expect(notified, 1);
  });

  test('POST가 실패하면 예외를 던지고 목록은 그대로', () async {
    final provider = HistoryProvider(FakeRepository(failPost: true));
    await provider.ensureLoaded();

    await expectLater(
      provider.add(title: sampleTitle, stars: 3, comment: '그냥 그랬어요'),
      throwsA(anything),
    );
    expect(provider.entries.length, 1);
  });

  test('되돌리기 하면 목록에서 빠진다', () async {
    final provider = HistoryProvider(FakeRepository());
    await provider.ensureLoaded();
    final saved = await provider.add(title: sampleTitle, stars: 2, comment: '별로였어요');
    await provider.undo(saved);
    expect(provider.entries.where((e) => e.id == saved.id), isEmpty);
  });
}
