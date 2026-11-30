import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/agent.dart';

/// Error thrown for any relay communication problem.
/// The UI shows [message] directly to the user (Arabic).
class RelayException implements Exception {
  final String message;
  const RelayException(this.message);

  @override
  String toString() => 'RelayException: $message';
}

/// Single HTTP client for the relay.
///
/// Base URL example: `http://192.168.1.10:8787`
/// The optional [token] is sent as `Authorization: Bearer <token>` on
/// every request when set. No token is ever logged or sent anywhere else.
class RelayApi {
  final String baseUrl;
  final String? token;
  final http.Client _client;

  RelayApi({required this.baseUrl, this.token, http.Client? client})
      : _client = client ?? http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty)
          'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(baseUrl);
    return base.replace(
      path: '${base.path}$path'.replaceAll('//', '/'),
      queryParameters: query,
    );
  }

  Future<Map<String, dynamic>> _getJson(String path,
      [Map<String, String>? query]) async {
    late http.Response res;
    try {
      res = await _client
          .get(_uri(path, query), headers: _headers)
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      throw const RelayException('تعذّر الاتصال بالوسيط. تأكد أنه يعمل وعلى نفس الشبكة.');
    }
    if (res.statusCode == 401) {
      throw const RelayException('الرمز غير صحيح. حدّث رمز الوسيط من الإعدادات.');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw RelayException('خطأ من الوسيط: ${res.statusCode}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _postJson(
      String path, Map<String, dynamic> body) async {
    late http.Response res;
    try {
      res = await _client
          .post(_uri(path), headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      throw const RelayException('تعذّر الاتصال بالوسيط. تأكد أنه يعمل وعلى نفس الشبكة.');
    }
    if (res.statusCode == 401) {
      throw const RelayException('الرمز غير صحيح. حدّث رمز الوسيط من الإعدادات.');
    }
    if (res.statusCode == 404) {
      throw const RelayException('العنصر غير موجود — قد يكون قد عُولج مسبقاً.');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw RelayException('خطأ من الوسيط: ${res.statusCode}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<bool> checkHealth() async {
    final json = await _getJson('/api/health');
    return json['ok'] == true;
  }

  Future<List<Agent>> listAgents() async {
    final json = await _getJson('/api/agents');
    final items = (json['agents'] as List<dynamic>? ?? []);
    return items
        .map((e) => Agent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Diff>> listDiffs() async {
    final json = await _getJson('/api/diffs');
    final items = (json['diffs'] as List<dynamic>? ?? []);
    return items
        .map((e) => Diff.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Diff> getDiff(String id) async {
    final json = await _getJson('/api/diffs/$id');
    return Diff.fromJson(json['diff'] as Map<String, dynamic>);
  }

  /// Approve a diff. This is the only path that applies a change.
  Future<Diff> approveDiff(String id) async {
    final json = await _postJson('/api/diffs/$id/approve', {});
    return Diff.fromJson(json['diff'] as Map<String, dynamic>);
  }

  Future<Diff> rejectDiff(String id, {String? reason}) async {
    final json = await _postJson(
      '/api/diffs/$id/reject',
      {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
    return Diff.fromJson(json['diff'] as Map<String, dynamic>);
  }

  Future<List<LogLine>> listLogs({String? agentId, int limit = 200}) async {
    final json = await _getJson('/api/logs', {
      if (agentId != null && agentId.isNotEmpty) 'agent': agentId,
      'limit': '$limit',
    });
    final items = (json['logs'] as List<dynamic>? ?? []);
    return items
        .map((e) => LogLine.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> stopAgent(String id) async {
    await _postJson('/api/agents/$id/stop', {});
  }

  void dispose() => _client.close();
}
