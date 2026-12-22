import 'package:flutter/foundation.dart';

import '../data/nextwatch_repository.dart';
import '../models/models.dart';

/// HistoryProvider — F 한 줄 평가 시트에서 남긴 평가를 C 내 기록 · D 취향 리포트가 같이 쓴다.
///
/// 데이터 흐름: F "저장" → Form 검증 → [add] → Repository POST /history
///   → 성공하면 목록 맨 앞에 넣고 notifyListeners() → C · D가 다시 그려짐.
///   → 실패하면 예외를 그대로 던져 F가 오류 스낵바 + "다시 시도"를 보여 준다.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider(this._repo);
  final NextwatchRepository _repo;

  List<HistoryEntry> _entries = [];
  Future<void>? _loading;
  bool _loaded = false;

  List<HistoryEntry> get entries => List.unmodifiable(_entries);
  bool get loaded => _loaded;
  int get goodCount => _entries.where((e) => e.rating == 'good').length;

  /// 이번에 앱에서 새로 남긴(별점이 있는) 평가
  List<HistoryEntry> get myRatings => _entries.where((e) => e.stars != null).toList();

  double? get averageStars {
    final r = myRatings;
    if (r.isEmpty) return null;
    return r.map((e) => e.stars!).reduce((a, b) => a + b) / r.length;
  }

  /// C 내 기록의 FutureBuilder가 기다리는 Future. 한 번 불러오면 같은 Future를 돌려준다.
  Future<void> ensureLoaded() => _loading ??= _load();

  /// "다시 시도" — 새로 불러온다.
  Future<void> reload() => _loading = _load();

  Future<void> _load() async {
    try {
      _entries = await _repo.history();
      _loaded = true;
      notifyListeners();
    } catch (_) {
      _loading = null; // 다음 시도에서 다시 부르게
      rethrow;
    }
  }

  /// 평가 저장. 서버 저장이 성공한 뒤에만 화면 목록을 바꾼다(거짓 성공을 보이지 않기).
  Future<HistoryEntry> add({required TitleItem title, required int stars, required String comment}) async {
    final draft = HistoryEntry(
      id: 'draft',
      rating: HistoryEntry.ratingFromStars(stars),
      watchedAt: _today(),
      title: title,
      stars: stars,
      comment: comment.trim(),
    );
    final saved = await _repo.addHistory(draft);
    _entries = [saved, ..._entries];
    notifyListeners();
    return saved;
  }

  /// 스낵바 "되돌리기" — DELETE /history/:id
  Future<void> undo(HistoryEntry entry) async {
    await _repo.deleteHistory(entry.id);
    _entries = _entries.where((e) => e.id != entry.id).toList();
    notifyListeners();
  }

  static String _today() {
    final d = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }
}
