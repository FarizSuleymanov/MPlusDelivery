import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mplusdelivery/core/api_exception.dart';
import 'package:mplusdelivery/core/session.dart';
import 'helpers.dart';

void main() {
  test('login stores a driver session and posts to mobile/login', () async {
    final rig = Rig((r) async => jsonRes(authJson()));
    final s = await rig.auth.login('drv', 'Pass1234');
    expect(s.accessToken, 'A1');
    expect(rig.auth.isSignedIn, isTrue);
    expect(rig.calls.single.url.toString(), 'http://srv/api/v1/Auth/mobile/login');
    expect(rig.calls.single.body, contains('"userName":"drv"'));
    expect(Session.tryDecode(rig.store.value)!.refreshToken, 'R1');
  });

  test('login 401 gives wrong-credentials message and no session', () async {
    final rig = Rig((r) async => jsonRes({'detail': 'Invalid user name or password.'}, 401));
    await expectLater(
        rig.auth.login('x', 'y'),
        throwsA(isA<ApiException>()
            .having((e) => e.kind, 'kind', ApiErrorKind.unauthorized)
            .having((e) => e.message, 'message', 'İstifadəçi və ya şifrə yanlışdır!')));
    expect(rig.auth.isSignedIn, isFalse);
    expect(rig.store.value, isNull);
  });

  test('login 429 gives rate-limit message', () async {
    final rig = Rig((r) async => http.Response('', 429));
    await expectLater(rig.auth.login('x', 'y'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 429)));
  });

  test('login of a non-driver is refused and its refresh token revoked', () async {
    final rig = Rig((r) async => r.url.path.endsWith('login')
        ? jsonRes(authJson(role: 1))
        : http.Response('', 204));
    await expectLater(rig.auth.login('adm', 'Pass1234'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.forbidden)));
    expect(rig.auth.isSignedIn, isFalse);
    expect(rig.store.value, isNull);
    expect(rig.count('mobile/logout'), 1);
  });

  test('login network error and timeout are typed', () async {
    var rig = Rig((r) async => throw Exception('down'));
    await expectLater(rig.auth.login('a', 'b'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.network)));
    rig = Rig((r) => Completer<http.Response>().future);
    await expectLater(rig.auth.login('a', 'b'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.timeout)));
  });

  test('restore: valid session loads, expired refresh token clears storage', () async {
    var rig = Rig((r) async => jsonRes(authJson()));
    await rig.auth.login('drv', 'p');
    final raw = rig.store.value;

    final rig2 = Rig((r) async => http.Response('', 500))..store.value = raw;
    expect((await rig2.auth.restore())!.userName, 'drv');

    final rig3 = Rig((r) async => http.Response('', 500))
      ..store.value = raw
      ..now = t0.add(const Duration(days: 8));
    expect(await rig3.auth.restore(), isNull);
    expect(rig3.store.value, isNull);

    final rig4 = Rig((r) async => http.Response('', 500))..store.value = 'garbage';
    expect(await rig4.auth.restore(), isNull);
  });

  test('accessToken refreshes an expiring token with the refresh token', () async {
    final rig = Rig((r) async => r.url.path.endsWith('refresh')
        ? jsonRes(authJson(access: 'A2', refresh: 'R2'))
        : jsonRes(authJson()));
    await rig.auth.login('drv', 'p');
    expect(await rig.auth.accessToken(), 'A1'); // still valid
    expect(rig.count('refresh'), 0);

    rig.now = t0.add(const Duration(minutes: 20));
    expect(await rig.auth.accessToken(), 'A2');
    expect(rig.calls.last.body, contains('"refreshToken":"R1"'));
    expect(Session.tryDecode(rig.store.value)!.refreshToken, 'R2');
  });

  test('concurrent callers share one refresh (rotation safe)', () async {
    final gate = Completer<void>();
    final rig = Rig((r) async {
      if (r.url.path.endsWith('refresh')) {
        await gate.future;
        return jsonRes(authJson(access: 'A2', refresh: 'R2'));
      }
      return jsonRes(authJson());
    });
    await rig.auth.login('drv', 'p');
    rig.now = t0.add(const Duration(minutes: 20));
    final all = Future.wait([rig.auth.accessToken(), rig.auth.accessToken(), rig.auth.accessToken()]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    gate.complete();
    expect(await all, ['A2', 'A2', 'A2']);
    expect(rig.count('refresh'), 1);
  });

  test('rejected refresh token expires the session and notifies', () async {
    final rig = Rig((r) async =>
        r.url.path.endsWith('refresh') ? jsonRes({'detail': 'Session expired.'}, 401) : jsonRes(authJson()));
    await rig.auth.login('drv', 'p');
    var notified = 0;
    rig.auth.onSessionExpired.listen((_) => notified++);
    rig.now = t0.add(const Duration(minutes: 20));
    await expectLater(rig.auth.accessToken(),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.unauthorized)));
    await Future<void>.delayed(Duration.zero);
    expect(rig.auth.isSignedIn, isFalse);
    expect(rig.store.value, isNull);
    expect(notified, 1);
  });

  test('network error during refresh keeps the session', () async {
    final rig = Rig((r) async {
      if (r.url.path.endsWith('refresh')) throw Exception('offline');
      return jsonRes(authJson());
    });
    await rig.auth.login('drv', 'p');
    rig.now = t0.add(const Duration(minutes: 20));
    await expectLater(rig.auth.accessToken(),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.network)));
    expect(rig.auth.isSignedIn, isTrue);
    expect(rig.store.value, isNotNull);
  });

  test('logout clears local state and revokes remotely (even if server is down)', () async {
    var rig = Rig((r) async => r.url.path.endsWith('login') ? jsonRes(authJson()) : http.Response('', 204));
    await rig.auth.login('drv', 'p');
    await rig.auth.logout();
    expect(rig.auth.isSignedIn, isFalse);
    expect(rig.store.value, isNull);
    expect(rig.calls.last.body, contains('"refreshToken":"R1"'));

    rig = Rig((r) async => r.url.path.endsWith('login') ? jsonRes(authJson()) : throw Exception('down'));
    await rig.auth.login('drv', 'p');
    await rig.auth.logout();
    expect(rig.auth.isSignedIn, isFalse);
  });
}
