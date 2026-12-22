import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

/// Repository — 화면과 Provider는 서버 주소나 http를 모른다. 요청은 모두 여기에서만 한다.
///
/// 화면 → Provider(ViewModel) → **Repository** → json-server
/// 모든 요청은 Future + async/await로 기다리고, 실패하면 [ApiException] 하나로 바꿔 던진다.
class NextwatchRepository {
  NextwatchRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static String get baseUrl {
    const fromEnv = String.fromEnvironment('API_BASE');
    if (fromEnv.isNotEmpty) return fromEnv;
    // 안드로이드 에뮬레이터는 PC의 localhost를 10.0.2.2로 본다.
    // 실기기는 --dart-define=API_BASE=http://<맥북 IP>:3000 으로 실행한다(README 2장).
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static const _timeout = Duration(seconds: 6);
  static const _jsonHeaders = {'Content-Type': 'application/json; charset=utf-8'};

  Future<dynamic> _send(Future<http.Response> Function(Uri uri) request, String path) async {
    try {
      final res = await request(Uri.parse('$baseUrl$path')).timeout(_timeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw ApiException('서버가 요청을 처리하지 못했어요 (코드 ${res.statusCode}).');
      }
      if (res.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on TimeoutException {
      throw ApiException('응답이 너무 늦어요. 네트워크를 확인해 주세요.');
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('추천 서버에 연결할 수 없어요.\njson-server가 켜져 있는지 확인해 주세요.');
    }
  }

  Future<dynamic> _get(String path) => _send((uri) => _client.get(uri), path);

  // ── 읽기 (GET) ─────────────────────────────────────────────

  /// GET /picks?mood=short&_sort=rank&_expand=title
  Future<List<Pick>> picks(String mood) async {
    final data = await _get('/picks?mood=$mood&_sort=rank&_order=asc&_expand=title') as List;
    return data.map((e) => Pick.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /titles/t3
  Future<TitleItem> title(String id) async {
    final data = await _get('/titles/$id') as Map<String, dynamic>;
    return TitleItem.fromJson(data);
  }

  /// GET /moods
  Future<List<Mood>> moods() async {
    final data = await _get('/moods') as List;
    return data.map((e) => Mood.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /history?_expand=title&_sort=watchedAt&_order=desc
  Future<List<HistoryEntry>> history() async {
    final data = await _get('/history?_expand=title&_sort=watchedAt,id&_order=desc,desc') as List;
    return data.map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /watchlist?_expand=title — 시연 데이터는 비어 있다(빈 상태 화면).
  Future<List<TitleItem>> watchlist() async {
    final data = await _get('/watchlist?_expand=title') as List;
    return data
        .map((e) => TitleItem.fromJson((e as Map<String, dynamic>)['title'] as Map<String, dynamic>))
        .toList();
  }

  /// GET /taste
  Future<TasteReport> taste() async {
    final data = await _get('/taste') as Map<String, dynamic>;
    return TasteReport.fromJson(data);
  }

  // ── 쓰기 (POST · DELETE) — 기말에서 새로 생김 ──────────────────

  /// POST /history — 한 줄 평가를 저장하고, 서버가 붙여 준 id를 돌려받는다.
  Future<HistoryEntry> addHistory(HistoryEntry entry) async {
    final data = await _send(
      (uri) => _client.post(uri, headers: _jsonHeaders, body: jsonEncode(entry.toJson())),
      '/history',
    ) as Map<String, dynamic>;
    return entry.copyWith(id: data['id'].toString());
  }

  /// DELETE /history/:id — 스낵바의 "되돌리기"
  Future<void> deleteHistory(String id) async {
    await _send((uri) => _client.delete(uri), '/history/$id');
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}
