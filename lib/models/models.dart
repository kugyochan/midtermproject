import 'dart:ui';

/// json-server 응답을 화면에서 쓰기 좋게 바꾼 모델.

class Ott {
  final String name;
  final String kind; // 구독 · 대여
  final String price;

  Ott.fromJson(Map<String, dynamic> j)
      : name = j['name'] as String,
        kind = j['kind'] as String,
        price = j['price'] as String;

  bool get subscribed => price == '구독 중';
}

class TitleItem {
  final String id;
  final String title;
  final String type; // 영화 · 드라마
  final int year;
  final String runtime;
  final List<String> genres;
  final Color color;
  final String synopsis;
  final List<Ott> ott;

  TitleItem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        title = j['title'] as String,
        type = j['type'] as String,
        year = j['year'] as int,
        runtime = j['runtime'] as String,
        genres = List<String>.from(j['genres'] as List),
        color = Color(int.parse(j['color'] as String, radix: 16)),
        synopsis = j['synopsis'] as String,
        ott = (j['ott'] as List).map((e) => Ott.fromJson(e as Map<String, dynamic>)).toList();

  String get meta => '$type · $year · $runtime · ${genres.join('/')}';
}

/// "오늘의 한 편" 후보. 추천 결과는 db.json에 미리 정해 둔 임의 결과다.
class Pick {
  final String id;
  final String mood;
  final int rank;
  final int matchPercent;
  final List<String> reasons;
  final String aiComment;
  final TitleItem title;

  Pick.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        mood = j['mood'] as String,
        rank = j['rank'] as int,
        matchPercent = j['matchPercent'] as int,
        reasons = List<String>.from(j['reasons'] as List),
        aiComment = j['aiComment'] as String,
        title = TitleItem.fromJson(j['title'] as Map<String, dynamic>);
}

class Mood {
  final String id;
  final String label;
  final String desc;
  final String icon;

  Mood.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        label = j['label'] as String,
        desc = j['desc'] as String,
        icon = j['icon'] as String;
}

/// 내 기록 한 줄. 기말: 별점(1~5) · 한 줄 평가를 json-server에 POST로 저장한다.
class HistoryEntry {
  final String id;
  final String rating; // good · soso · bad (별점에서 정해짐)
  final String watchedAt;
  final TitleItem title;
  final int? stars; // 1~5 (중간고사 시연 데이터에는 없음)
  final String? comment; // 한 줄 평가 2~50자

  HistoryEntry({
    required this.id,
    required this.rating,
    required this.watchedAt,
    required this.title,
    this.stars,
    this.comment,
  });

  HistoryEntry.fromJson(Map<String, dynamic> j)
      : id = j['id'].toString(),
        rating = j['rating'] as String,
        watchedAt = j['watchedAt'] as String,
        title = TitleItem.fromJson(j['title'] as Map<String, dynamic>),
        stars = j['stars'] as int?,
        comment = j['comment'] as String?;

  /// POST /history 로 보내는 몸통. title은 _expand로 다시 붙으므로 titleId만 보낸다.
  Map<String, dynamic> toJson() => {
        'titleId': title.id,
        'rating': rating,
        'stars': stars,
        'comment': comment,
        'watchedAt': watchedAt,
      };

  HistoryEntry copyWith({String? id}) => HistoryEntry(
        id: id ?? this.id,
        rating: rating,
        watchedAt: watchedAt,
        title: title,
        stars: stars,
        comment: comment,
      );

  /// 별점 → 3단계 평가 (4~5 좋았어요 · 3 그저 그랬어요 · 1~2 별로였어요)
  static String ratingFromStars(int stars) => stars >= 4 ? 'good' : (stars == 3 ? 'soso' : 'bad');
}

class GenreShare {
  final String name;
  final int percent;

  GenreShare.fromJson(Map<String, dynamic> j)
      : name = j['name'] as String,
        percent = j['percent'] as int;
}

class TasteReport {
  final int basedOn;
  final String summary;
  final List<GenreShare> genres;
  final List<String> keywords;
  final List<String> howItWorks;

  TasteReport.fromJson(Map<String, dynamic> j)
      : basedOn = j['basedOn'] as int,
        summary = j['summary'] as String,
        genres = (j['genres'] as List).map((e) => GenreShare.fromJson(e as Map<String, dynamic>)).toList(),
        keywords = List<String>.from(j['keywords'] as List),
        howItWorks = List<String>.from(j['howItWorks'] as List);
}
