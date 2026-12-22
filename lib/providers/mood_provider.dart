import 'package:flutter/foundation.dart';

import '../data/weather_service.dart';

/// MoodProvider — E 상황 고르기 시트에서 고른 상황을 A 오늘의 한 편이 같이 쓴다.
class MoodProvider extends ChangeNotifier {
  String _mood = 'default';
  bool _userChose = false;
  WeatherNow? _weather;

  String get mood => _mood;
  WeatherNow? get weather => _weather;

  /// 날씨가 상황을 골라 둔 상태인지 — 화면에 "날씨로 골랐어요"를 알린다(미리 체크된 옵션 숨기지 않기).
  bool get chosenByWeather => !_userChose && _weather != null && _weather!.suggestsDeep && _mood == 'deep';

  static const labels = {'default': '기본', 'short': '2시간 이내', 'light': '가볍게', 'deep': '몰입해서'};
  String get label => labels[_mood] ?? _mood;

  /// 사용자가 E 시트에서 고름 — 날씨보다 항상 우선한다.
  void select(String mood) {
    _userChose = true;
    if (mood == _mood) {
      notifyListeners(); // "날씨로 골랐어요" 문구를 지운다
      return;
    }
    _mood = mood;
    notifyListeners();
  }

  /// 앱을 열 때 한 번. 사용자가 아직 고르지 않았고 비 · 추위면 "몰입해서"를 골라 둔다.
  void applyWeather(WeatherNow? w) {
    _weather = w;
    if (w != null && !_userChose && w.suggestsDeep) {
      _mood = 'deep';
    }
    notifyListeners();
  }
}
