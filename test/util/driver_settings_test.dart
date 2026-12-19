import 'package:flutter_test/flutter_test.dart';
import 'package:mplusdelivery/core/api_exception.dart';
import 'package:mplusdelivery/util/driver_settings.dart';
import '../core/helpers.dart';

List<Map<String, String>> params() => [
      {'name': 'GPSAccuracy', 'value': '75'},
      {'name': 'GPSControl', 'value': '1'},
      {'name': 'AddImages', 'value': '0'},
      {'name': 'FTPServer', 'value': 'ftp.example'},
      {'name': 'FTPUser', 'value': 'u'},
      {'name': 'FTPassword', 'value': 'p'},
      {'name': 'FTPPort', 'value': '2121'},
      {'name': 'Unknown', 'value': 'x'},
    ];

void main() {
  group('DriverSettingsData.fromJson', () {
    test('parses known parameters', () {
      final s = DriverSettingsData.fromJson(params());
      expect(s.gpsAccuracy, 75);
      expect(s.gpsControl, isTrue);
      expect(s.addImages, isFalse);
      expect(s.ftpServer, 'ftp.example');
      expect(s.ftpUser, 'u');
      expect(s.ftpPassword, 'p');
      expect(s.ftpPort, 2121);
    });

    test('keeps defaults for null, wrong shape and invalid numbers', () {
      for (final json in [null, 'x', {}, <dynamic>[], [1, null]]) {
        final s = DriverSettingsData.fromJson(json);
        expect(s.gpsAccuracy, 50);
        expect(s.ftpPort, 21);
        expect(s.gpsControl, isFalse);
      }
      final s = DriverSettingsData.fromJson([
        {'name': 'GPSAccuracy', 'value': 'abc'},
        {'name': 'FTPPort', 'value': ''},
        {'name': 'GPSControl', 'value': null},
      ]);
      expect(s.gpsAccuracy, 50);
      expect(s.ftpPort, 21);
      expect(s.gpsControl, isTrue); // anything except '0' is on, like the old code
    });
  });

  group('DriverSettings cache', () {
    late Rig rig;
    late DriverSettings cache;
    late DateTime clock;
    String? user;

    setUp(() {
      clock = DateTime.utc(2026, 1, 1);
      user = 'u1';
      rig = Rig((r) async => jsonRes(params()));
      cache = DriverSettings(
        fetch: () => rig.api.post('Settings/GetParameters', {}),
        userKey: () => user,
        now: () => clock,
      );
    });

    Future<void> signIn() async {
      rig.handler = (r) async => r.url.path.endsWith('Auth/mobile/login')
          ? jsonRes(authJson())
          : jsonRes(params());
      await rig.auth.login('drv', 'pw');
    }

    test('fetches once and serves the cache', () async {
      await signIn();
      final a = await cache.get();
      final b = await cache.get();
      expect(identical(a, b), isTrue);
      expect(rig.count('Settings/GetParameters'), 1);
    });

    test('concurrent callers share one request', () async {
      await signIn();
      final r = await Future.wait([cache.get(), cache.get(), cache.get()]);
      expect(r.toSet().length, 1);
      expect(rig.count('Settings/GetParameters'), 1);
    });

    test('refresh, invalidate, ttl and user change reload', () async {
      await signIn();
      await cache.get();
      await cache.get(refresh: true);
      expect(rig.count('Settings/GetParameters'), 2);

      cache.invalidate();
      await cache.get();
      expect(rig.count('Settings/GetParameters'), 3);

      clock = clock.add(const Duration(minutes: 16));
      await cache.get();
      expect(rig.count('Settings/GetParameters'), 4);

      user = 'u2';
      await cache.get();
      expect(rig.count('Settings/GetParameters'), 5);
      await cache.get();
      expect(rig.count('Settings/GetParameters'), 5);
    });

    test('a failed load is not cached and the error reaches the caller', () async {
      await signIn();
      rig.handler = (r) async => jsonRes({'title': 'boom'}, 500);
      await expectLater(cache.get(), throwsA(isA<ApiException>()));
      rig.handler = (r) async => jsonRes(params());
      final s = await cache.get();
      expect(s.gpsAccuracy, 75);
    });

    test('a result that finishes after invalidate() is not stored', () async {
      await signIn();
      final first = cache.get();
      cache.invalidate();
      await first;
      await cache.get();
      expect(rig.count('Settings/GetParameters'), 2);
    });
  });
}
