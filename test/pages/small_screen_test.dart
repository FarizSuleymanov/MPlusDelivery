// Every screen on a small phone with a doubled system font: no layout may overflow.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/core/api_client.dart';
import 'package:mplusdelivery/core/auth_service.dart';
import 'package:mplusdelivery/core/services.dart';
import 'package:mplusdelivery/core/session.dart';
import 'package:mplusdelivery/core/session_store.dart';
import 'package:mplusdelivery/model/fiche.dart';
import 'package:mplusdelivery/model/points.dart';
import 'package:mplusdelivery/pages/changepassword.dart';
import 'package:mplusdelivery/pages/delivery/delivery.dart';
import 'package:mplusdelivery/pages/delivery/fichedetail.dart';
import 'package:mplusdelivery/pages/delivery/ficheimages.dart';
import 'package:mplusdelivery/pages/delivery/pointfiches.dart';
import 'package:mplusdelivery/pages/login/login.dart';
import 'package:mplusdelivery/pages/login/settings.dart';
import 'package:mplusdelivery/theme/app_theme.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _name = 'Bravo Supermarket, Nərimanov filialı';

Map<String, dynamic> _point(int status) => {
      'sharingHeaderGuid': 'h',
      'clientCode': 'c$status',
      'clientName': _name,
      'clientLatitude': 40.4,
      'clientLongitude': 49.8,
      'status': status,
      'distance': 128,
      'hasPassedFiche': true,
    };

Map<String, dynamic> _line(double delivered) => {
      'lineNo': 0,
      'itemCode': '42766000123',
      'itemName': 'Bizim Süfrə pomidor pastası şüşə qabda 800 qram',
      'amount': 1200,
      'deliveredAmount': delivered,
      'unit': 'ədəd',
      'lineTotal': 125000.5,
      'orderRecNo': 0,
    };

Map<String, dynamic> get _fiche => {
      'ficheType': 0,
      'sharingLineGuid': 'l',
      'series': 'MPP',
      'number': 601612,
      'total': 1250000.75,
      'hasPassedFiche': true,
      'pointFicheDetails': [_line(1200), _line(400), _line(0)],
    };

Future<void> _setUp() async {
  SharedPreferences.setMockInitialValues({'server': 'http://srv'});
  FlutterSecureStorage.setMockInitialValues({});
  PackageInfo.setMockInitialValues(
      appName: 'M+',
      packageName: 'x',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/geolocator'),
          (call) async => switch (call.method) {
                'isLocationServiceEnabled' => true,
                'checkPermission' => 3,
                'getCurrentPosition' => {'latitude': 40.4, 'longitude': 49.8},
                _ => null,
              });

  final client = MockClient((request) async {
    final Object body = switch (request.url.path.split('/').last) {
      'GetOrderReport' => [
          {'name': 'Gözləyən', 'order': 124},
          {'name': 'Yolda', 'order': 1},
          {'name': 'Bitmiş', 'order': 125},
          {'name': 'Ötürülüb', 'order': 17},
        ],
      'GetSortedPoints' => [_point(1), _point(0)],
      'GetDeliveredPoints' => [_point(2)],
      'GetPointFiches' => [_fiche],
      _ => [],
    };
    return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
  });
  final now = DateTime.now().toUtc();
  final store = MemorySessionStore()
    ..value = Session(
      accessToken: 'a',
      accessExpires: now.add(const Duration(hours: 1)),
      refreshToken: 'r',
      refreshExpires: now.add(const Duration(days: 1)),
      userGuid: 'g',
      userName: 'drv',
      fullName: 'Məhəmmədəli Abdullayev',
      role: 2,
    ).encode();
  final auth = AuthService(
      client: client, store: store, serverUrl: () async => 'http://srv');
  await auth.restore();
  Services.configure(
      authService: auth,
      apiClient: ApiClient(
          client: client, auth: auth, serverUrl: () async => 'http://srv'));
}

Future<void> _open(WidgetTester tester, Widget page, ThemeData theme) async {
  await tester.pumpWidget(MaterialApp(
    key: UniqueKey(),
    theme: theme,
    debugShowCheckedModeBanner: false,
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: RepaintBoundary(key: const Key('shot'), child: child)),
    home: page,
  ));
  await tester.pumpAndSettle();
}

/// Lays out the lazy part of the screen too.
Future<void> _scroll(WidgetTester tester) async {
  final list = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  if (list.evaluate().isEmpty) return;
  for (var i = 0; i < 6; i++) {
    await tester.drag(list.first, const Offset(0, -250), warnIfMissed: false);
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('no overflow (${theme.brightness.name})', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(_setUp);

      final errors = <String>[];
      var screen = '';
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(
          '$screen: ${d.exceptionAsString()} ${d.context ?? ''} ${d.informationCollector?.call().join(' ') ?? ''}');

      Future<void> check(String name, Widget page) async {
        screen = name;
        await _open(tester, page, theme);
        await _scroll(tester);
      }

      await check('settings', const Settings());
      await check('password', const ChangePassword());

      screen = 'home';
      await _open(tester, const Delivery(), theme);
      await _scroll(tester);
      for (final tab in [Icons.local_shipping, Icons.check_circle]) {
        screen = 'tab $tab';
        await tester.tap(find
            .descendant(
                of: find.byType(BottomNavigationBar),
                matching: find.byIcon(tab))
            .first);
        await tester.pumpAndSettle();
        await _scroll(tester);
      }

      final point = Point.fromJson(_point(2));
      await check('invoices', PointFiches(point, false));
      final fiche = Fiche.fromJson(_fiche);
      await check('detail', FicheDetail(fiche, false, false, 'c'));
      screen = 'amount dialog';
      await tester.drag(find.byType(ListView), const Offset(0, 3000));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
          tester.element(find.text('1200 / 1200 ədəd')),
          alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(find.text('1200 / 1200 ədəd'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await _scroll(tester);
      await tester.tap(find.text('Ləğv et'));
      await tester.pumpAndSettle();
      await check('photos', FicheImages(fiche, 'c'));
      // Login last: it restores the (empty) stored session.
      await tester.runAsync(() => Services.auth.logout());
      await check('login', const Login());

      FlutterError.onError = old;
      expect(errors, isEmpty, reason: errors.join('\n\n'));
    });
  }
}
