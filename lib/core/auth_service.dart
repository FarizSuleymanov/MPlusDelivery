import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_exception.dart';
import 'session.dart';
import 'session_store.dart';

/// Login, token refresh (single flight) and logout against dapi `api/v1/Auth/mobile/*`.
class AuthService {
  AuthService({
    required http.Client client,
    required SessionStore store,
    required Future<String> Function() serverUrl,
    this.timeout = const Duration(seconds: 30),
    DateTime Function()? now,
  })  : _client = client,
        _store = store,
        _serverUrl = serverUrl,
        _now = now ?? (() => DateTime.now().toUtc());

  /// The mobile app is for drivers only.
  static const driverRole = 2;

  final http.Client _client;
  final SessionStore _store;
  final Future<String> Function() _serverUrl;
  final Duration timeout;
  final DateTime Function() _now;

  Session? _session;
  Future<void>? _refreshing;
  final _expired = StreamController<void>.broadcast();

  Session? get session => _session;
  bool get isSignedIn => _session != null;

  /// Emits when the session can no longer be renewed (user must sign in again).
  Stream<void> get onSessionExpired => _expired.stream;

  /// Loads the stored session. Returns null (and clears storage) if absent or its refresh token expired.
  Future<Session?> restore() async {
    final s = Session.tryDecode(await _store.read());
    if (s == null || !s.refreshValid(_now()) || s.role != driverRole) {
      _session = null;
      await _store.clear();
      return null;
    }
    _session = s;
    return s;
  }

  Future<Session> login(String userName, String password) async {
    final json = await _post('Auth/mobile/login',
        {'userName': userName, 'password': password}, loginCall: true);
    final s = Session.fromAuthResponse(json!, _now());
    if (s.role != driverRole) {
      // Not a driver: revoke the just-issued refresh token and refuse.
      await _logoutRemote(s.refreshToken);
      throw ApiException(ApiErrorKind.forbidden,
          'Bu tətbiq yalnız sürücülər üçündür!',
          statusCode: 403);
    }
    await _save(s);
    return s;
  }

  /// Valid access token; refreshes it first if it is about to expire.
  Future<String> accessToken() async {
    var s = _session;
    if (s == null) throw _unauthorized();
    if (!s.accessValid(_now())) {
      await refresh(staleAccessToken: s.accessToken);
      s = _session;
      if (s == null) throw _unauthorized();
    }
    return s.accessToken;
  }

  /// Renews tokens. Concurrent callers share one network call. If the session's access token
  /// already differs from [staleAccessToken], somebody else refreshed it and nothing is done.
  /// Throws [ApiException] network/timeout if the server is unreachable (session is kept);
  /// expires the session when the refresh token is rejected.
  Future<void> refresh({String? staleAccessToken}) async {
    final s = _session;
    if (s == null) throw _unauthorized();
    if (staleAccessToken != null && s.accessToken != staleAccessToken) return;
    final running = _refreshing;
    if (running != null) return running;
    final f = _doRefresh(s).whenComplete(() => _refreshing = null);
    _refreshing = f;
    return f;
  }

  Future<void> _doRefresh(Session s) async {
    if (!s.refreshValid(_now())) {
      await expire();
      throw _unauthorized();
    }
    try {
      final json = await _post('Auth/mobile/refresh', {'refreshToken': s.refreshToken});
      await _save(Session.fromAuthResponse(json!, _now()));
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized) {
        await expire();
        throw _unauthorized();
      }
      rethrow;
    }
  }

  Future<void> logout() async {
    final s = _session;
    _session = null;
    await _store.clear();
    if (s != null) await _logoutRemote(s.refreshToken);
  }

  /// Local sign-out because the server rejected the session; notifies listeners.
  Future<void> expire() async {
    final had = _session != null;
    _session = null;
    await _store.clear();
    if (had) _expired.add(null);
  }

  Future<void> _save(Session s) async {
    _session = s;
    await _store.write(s.encode());
  }

  Future<void> _logoutRemote(String refreshToken) async {
    try {
      await _post('Auth/mobile/logout', {'refreshToken': refreshToken});
    } catch (_) {
      // Best effort: the token also expires on its own.
    }
  }

  ApiException _unauthorized() =>
      ApiException(ApiErrorKind.unauthorized, 'Sessiya başa çatıb!', statusCode: 401);

  Future<Map<String, dynamic>?> _post(String path, Map<String, dynamic> body,
      {bool loginCall = false}) async {
    final base = await _serverUrl();
    final uri = Uri.parse('$base/api/v1/$path');
    http.Response res;
    try {
      res = await _client
          .post(uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(body))
          .timeout(timeout);
    } on TimeoutException {
      throw ApiException.timeout();
    } catch (_) {
      throw ApiException.network();
    }
    if (res.statusCode == 429) {
      throw ApiException(ApiErrorKind.server,
          'Çox sayda cəhd edildi, bir az sonra yenidən cəhd edin!',
          statusCode: 429);
    }
    if (res.statusCode == 401 && loginCall) {
      throw ApiException(ApiErrorKind.unauthorized,
          'İstifadəçi və ya şifrə yanlışdır!',
          statusCode: 401);
    }
    if (res.statusCode == 403 && loginCall) {
      throw ApiException(ApiErrorKind.forbidden,
          'Bu tətbiq yalnız sürücülər üçündür!',
          statusCode: 403);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException.fromResponse(res.statusCode, res.body);
    }
    if (res.body.isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  void dispose() => _expired.close();
}
