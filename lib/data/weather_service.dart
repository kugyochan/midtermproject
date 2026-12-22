import 'dart:convert';

import 'package:http/http.dart' as http;

/// 외부 API 하나: Open-Meteo 날씨 (무료 · 키 없음). https://open-meteo.com
///
/// 비가 오거나 추운 밤이면 A 화면의 상황을 "몰입해서"로 먼저 골라 둔다.
/// 실패해도 앱은 날씨 없이 그대로 동작한다(null을 돌려줌).
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  // 서울 (연세대 신촌). 위치 권한을 묻지 않으려고 고정 좌표를 쓴다.
  static const _url = 'https://api.open-meteo.com/v1/forecast'
      '?latitude=37.5665&longitude=126.9780&current=temperature_2m,precipitation,weather_code&timezone=Asia%2FSeoul';

  Future<WeatherNow?> now() async {
    try {
      final res = await _client.get(Uri.parse(_url)).timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final cur = (jsonDecode(res.body) as Map<String, dynamic>)['current'] as Map<String, dynamic>;
      return WeatherNow(
        temperature: (cur['temperature_2m'] as num).toDouble(),
        precipitation: (cur['precipitation'] as num).toDouble(),
        code: (cur['weather_code'] as num).toInt(),
      );
    } catch (_) {
      return null; // 날씨는 "있으면 좋은 것" — 실패를 사용자에게 알리지 않는다.
    }
  }
}

class WeatherNow {
  const WeatherNow({required this.temperature, required this.precipitation, required this.code});
  final double temperature;
  final double precipitation;
  final int code; // WMO 날씨 코드: 51 이상이면 비 · 눈

  bool get isRainy => precipitation > 0 || code >= 51;
  bool get isCold => temperature <= 3;

  /// "몰입해서"를 먼저 골라 둘 만한 밤인가
  bool get suggestsDeep => isRainy || isCold;

  String get label {
    if (code >= 71 && code <= 77) return '눈 오는 밤';
    if (isRainy) return '비 오는 밤';
    if (isCold) return '추운 밤 (${temperature.round()}°C)';
    return '맑은 밤';
  }
}
