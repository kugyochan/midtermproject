import 'package:flutter_test/flutter_test.dart';
import 'package:nextwatch/models/models.dart';
import 'package:nextwatch/widgets/sheets.dart';

/// 테스트 1 — F 한 줄 평가의 입력 검증 규칙 (별점 1~5 필수, 한 줄 2~50자)
void main() {
  group('별점 검증', () {
    test('고르지 않으면 오류', () {
      expect(RateValidators.stars(null), isNotNull);
      expect(RateValidators.stars(0), isNotNull);
    });
    test('1~5개는 통과', () {
      for (var n = 1; n <= 5; n++) {
        expect(RateValidators.stars(n), isNull);
      }
    });
  });

  group('한 줄 평가 검증', () {
    test('빈칸 · 공백만 · 1자는 오류', () {
      expect(RateValidators.comment(''), isNotNull);
      expect(RateValidators.comment('   '), isNotNull);
      expect(RateValidators.comment('좋'), isNotNull);
    });
    test('2자 · 50자는 통과, 51자는 오류', () {
      expect(RateValidators.comment('좋아'), isNull);
      expect(RateValidators.comment('가' * 50), isNull);
      expect(RateValidators.comment('가' * 51), isNotNull);
    });
  });

  test('별점 → 3단계 평가', () {
    expect(HistoryEntry.ratingFromStars(5), 'good');
    expect(HistoryEntry.ratingFromStars(4), 'good');
    expect(HistoryEntry.ratingFromStars(3), 'soso');
    expect(HistoryEntry.ratingFromStars(1), 'bad');
  });
}
