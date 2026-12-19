import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mplusdelivery/core/api_client.dart';
import 'package:mplusdelivery/core/auth_service.dart';
import 'package:mplusdelivery/core/session_store.dart';

final t0 = DateTime.utc(2026, 12, 19, 10);

Map<String, dynamic> authJson({
  String access = 'A1',
  String refresh = 'R1',
  int role = 2,
  int expiresIn = 900,
  DateTime? refreshExpires,
}) =>
    {
      'accessToken': access,
      'tokenType': 'Bearer',
      'expiresIn': expiresIn,
      'refreshToken': refresh,
      'refreshExpiresUtc':
          (refreshExpires ?? t0.add(const Duration(days: 7))).toIso8601String(),
      'user': {'guid': 'g-1', 'userName': 'drv', 'fullName': 'Driver One', 'role': role},
    };

http.Response jsonRes(Object body, [int status = 200]) => http.Response(
    jsonEncode(body), status,
    headers: {'content-type': 'application/json; charset=utf-8'});

class Rig {
  Rig(this.handler) {
    client = _Recording(this);
    auth = AuthService(
      client: client,
      store: store,
      serverUrl: () async => 'http://srv',
      now: () => now,
      timeout: const Duration(milliseconds: 200),
    );
    api = ApiClient(
      client: client,
      auth: auth,
      serverUrl: () async => 'http://srv',
      timeout: const Duration(milliseconds: 200),
    );
  }

  Future<http.Response> Function(http.Request r) handler;
  final calls = <http.Request>[];
  final store = MemorySessionStore();
  DateTime now = t0;
  late final http.Client client;
  late final AuthService auth;
  late final ApiClient api;

  int count(String pathEnd) => calls.where((c) => c.url.path.endsWith(pathEnd)).length;
}

class _Recording extends http.BaseClient {
  _Recording(this.rig);
  final Rig rig;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().bytesToString();
    final req = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..body = body;
    rig.calls.add(req);
    final res = await rig.handler(req);
    return http.StreamedResponse(
        Stream.value(res.bodyBytes), res.statusCode,
        headers: res.headers, request: request);
  }
}
