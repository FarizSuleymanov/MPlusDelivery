import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'api_exception.dart';
import 'auth_service.dart';

/// Authenticated JSON client for dapi. Adds the bearer token, a timeout, maps errors to
/// [ApiException] and on 401 refreshes the token once and retries (otherwise expires the session).
class ApiClient {
  ApiClient({
    required http.Client client,
    required AuthService auth,
    required Future<String> Function() serverUrl,
    this.timeout = const Duration(seconds: 30),
  })  : _client = client,
        _auth = auth,
        _serverUrl = serverUrl;

  final http.Client _client;
  final AuthService _auth;
  final Future<String> Function() _serverUrl;
  final Duration timeout;

  /// [path] is relative to `{server}/api/`, e.g. `LocationPoints/GetOrderReport`.
  /// [timeout] overrides the default for calls that are known to be slow.
  Future<dynamic> post(String path,
      [Map<String, dynamic>? body, Duration? timeout]) async {
    final res = await _send('POST', path, body ?? const {}, timeout);
    return _decode(res);
  }

  Future<dynamic> get(String path) async => _decode(await _send('GET', path, null));

  Future<Uint8List> getBytes(String path) async =>
      (await _send('GET', path, null)).bodyBytes;

  dynamic _decode(http.Response res) {
    if (res.body.isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<http.Response> _send(String method, String path, Map<String, dynamic>? body,
      [Duration? limit]) async {
    final base = await _serverUrl();
    final uri = Uri.parse('$base/api/$path');
    for (var attempt = 0;; attempt++) {
      final token = await _auth.accessToken();
      final headers = {
        'Authorization': 'Bearer $token',
        if (body != null) 'Content-Type': 'application/json',
      };
      http.Response res;
      try {
        final req = method == 'GET'
            ? _client.get(uri, headers: headers)
            : _client.post(uri, headers: headers, body: jsonEncode(body));
        res = await req.timeout(limit ?? timeout);
      } on TimeoutException {
        throw ApiException.timeout();
      } catch (_) {
        throw ApiException.network();
      }

      if (res.statusCode == 401) {
        if (attempt == 0) {
          await _auth.refresh(staleAccessToken: token); // throws + expires session if rejected
          continue;
        }
        await _auth.expire();
        throw ApiException.fromResponse(401, res.body);
      }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw ApiException.fromResponse(res.statusCode, utf8.decode(res.bodyBytes, allowMalformed: true));
      }
      return res;
    }
  }
}
