import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mplusdelivery/core/api_exception.dart';
import 'helpers.dart';

Future<Rig> signedIn(Future<http.Response> Function(http.Request r) api) async {
  final rig = Rig((r) async {
    final p = r.url.path;
    if (p.endsWith('mobile/login')) return jsonRes(authJson());
    if (p.endsWith('mobile/refresh')) return jsonRes(authJson(access: 'A2', refresh: 'R2'));
    return api(r);
  });
  await rig.auth.login('drv', 'p');
  return rig;
}

void main() {
  test('POST sends bearer + JSON body and decodes JSON (incl. unicode)', () async {
    final rig = await signedIn((r) async => jsonRes([{'name': 'Çatdırılmış', 'order': 3}]));
    final data = await rig.api.post('LocationPoints/GetOrderReport', {'a': 1});
    expect(data, [{'name': 'Çatdırılmış', 'order': 3}]);
    final c = rig.calls.last;
    expect(c.url.toString(), 'http://srv/api/LocationPoints/GetOrderReport');
    expect(c.headers['Authorization'], 'Bearer A1');
    expect(c.body, '{"a":1}');
  });

  test('empty 200 body decodes to null', () async {
    final rig = await signedIn((r) async => http.Response('', 200));
    expect(await rig.api.post('X/Y'), isNull);
  });

  test('401 -> one refresh -> retry with new token succeeds', () async {
    var n = 0;
    final rig = await signedIn((r) async {
      n++;
      return r.headers['Authorization'] == 'Bearer A2' ? jsonRes({'ok': true}) : http.Response('', 401);
    });
    expect(await rig.api.post('X/Y'), {'ok': true});
    expect(n, 2);
    expect(rig.count('mobile/refresh'), 1);
  });

  test('401 again after refresh expires the session', () async {
    final rig = await signedIn((r) async => http.Response('', 401));
    var notified = 0;
    rig.auth.onSessionExpired.listen((_) => notified++);
    await expectLater(rig.api.post('X/Y'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.unauthorized)));
    await Future<void>.delayed(Duration.zero);
    expect(rig.auth.isSignedIn, isFalse);
    expect(notified, 1);
  });

  test('refresh rejected on 401 expires session', () async {
    final rig = Rig((r) async {
      final p = r.url.path;
      if (p.endsWith('mobile/login')) return jsonRes(authJson());
      if (p.endsWith('mobile/refresh')) return jsonRes({'detail': 'x'}, 401);
      return http.Response('', 401);
    });
    await rig.auth.login('drv', 'p');
    await expectLater(rig.api.post('X/Y'), throwsA(isA<ApiException>()));
    expect(rig.auth.isSignedIn, isFalse);
  });

  test('parallel 401s trigger a single refresh', () async {
    final rig = await signedIn((r) async =>
        r.headers['Authorization'] == 'Bearer A2' ? jsonRes({'ok': 1}) : http.Response('', 401));
    final res = await Future.wait([rig.api.post('A/B'), rig.api.post('C/D'), rig.api.post('E/F')]);
    expect(res, everyElement({'ok': 1}));
    expect(rig.count('mobile/refresh'), 1);
  });

  test('expired access token is refreshed before the call (no 401 round trip)', () async {
    final rig = await signedIn((r) async => jsonRes({'t': r.headers['Authorization']}));
    rig.now = t0.add(const Duration(minutes: 20));
    expect(await rig.api.post('X/Y'), {'t': 'Bearer A2'});
    expect(rig.count('mobile/refresh'), 1);
  });

  test('status mapping: 403, 409 (ProblemDetails and plain text), 400, 500', () async {
    Future<ApiException> err(http.Response res) async {
      final rig = await signedIn((r) async => res);
      try {
        await rig.api.post('X/Y');
      } on ApiException catch (e) {
        return e;
      }
      fail('no exception');
    }

    var e = await err(http.Response('', 403));
    expect(e.kind, ApiErrorKind.forbidden);
    expect(e.message, 'Bu əməliyyat üçün səlahiyyətiniz yoxdur!');

    e = await err(jsonRes({'detail': 'Stale data'}, 409));
    expect((e.kind, e.message), (ApiErrorKind.conflict, 'Stale data'));

    e = await err(http.Response('Plain conflict text', 409));
    expect(e.message, 'Plain conflict text');

    e = await err(jsonRes({'title': 'Bad Request', 'detail': 'Wrong value'}, 400));
    expect((e.kind, e.message), (ApiErrorKind.badRequest, 'Wrong value'));

    e = await err(http.Response('<html>stack trace</html>' * 50, 500));
    expect((e.kind, e.message), (ApiErrorKind.server, 'Xəta yarandı!'));
  });

  test('network error and timeout', () async {
    var rig = await signedIn((r) async => throw Exception('down'));
    await expectLater(rig.api.post('X/Y'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.network)));
    expect(rig.auth.isSignedIn, isTrue);

    rig = await signedIn((r) => Completer<http.Response>().future);
    await expectLater(rig.api.post('X/Y'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.timeout)));
  });

  test('call without a session is unauthorized and sends nothing', () async {
    final rig = Rig((r) async => http.Response('', 200));
    await expectLater(rig.api.post('X/Y'),
        throwsA(isA<ApiException>().having((e) => e.kind, 'k', ApiErrorKind.unauthorized)));
    expect(rig.calls, isEmpty);
  });

  test('getBytes returns raw bytes with bearer', () async {
    final rig = await signedIn((r) async => http.Response('abc', 200));
    expect(await rig.api.getBytes('Fiche/GetFicheImage?fileName=a.jpg'), [97, 98, 99]);
  });
}
