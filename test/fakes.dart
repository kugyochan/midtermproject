import 'package:nextwatch/data/nextwatch_repository.dart';
import 'package:nextwatch/models/models.dart';

/// 테스트용 가짜 Repository — json-server 없이 Provider와 화면을 검사한다.
class FakeRepository extends NextwatchRepository {
  FakeRepository({this.failPost = false});

  bool failPost;
  final posted = <HistoryEntry>[];
  int _nextId = 100;

  @override
  Future<List<HistoryEntry>> history() async => [
        HistoryEntry(id: 'h1', rating: 'good', watchedAt: '2026-10-24', title: sampleTitle),
      ];

  @override
  Future<HistoryEntry> addHistory(HistoryEntry entry) async {
    if (failPost) throw ApiException('추천 서버에 연결할 수 없어요.');
    posted.add(entry);
    return entry.copyWith(id: '${_nextId++}');
  }

  @override
  Future<void> deleteHistory(String id) async {}
}

final sampleTitle = TitleItem.fromJson({
  'id': 't3',
  'title': '패스트 라이브즈',
  'type': '영화',
  'year': 2023,
  'runtime': '106분',
  'genres': ['로맨스', '드라마'],
  'color': 'FF3D5A73',
  'synopsis': '어린 시절 헤어진 두 사람이 24년 뒤 뉴욕에서 다시 만난다.',
  'ott': [
    {'name': '티빙', 'kind': '구독', 'price': '구독 중'},
  ],
});
