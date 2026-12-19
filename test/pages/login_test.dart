import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mplusdelivery/core/services.dart';
import 'package:mplusdelivery/pages/login/login.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/helpers.dart';

Future<Rig> pump(WidgetTester tester, Future<http.Response> Function(http.Request) h,
    {Map<String, Object> prefs = const {'server': 'http://srv'}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  PackageInfo.setMockInitialValues(
      appName: 'M+', packageName: 'x', version: '9.9.9', buildNumber: '1', buildSignature: '');
  final rig = Rig(h);
  Services.configure(authService: rig.auth, apiClient: rig.api);
  await tester.pumpWidget(MaterialApp(
    routes: {
      '/delivery': (_) => const Scaffold(body: Text('DELIVERY PAGE')),
      '/settings': (_) => const Scaffold(body: Text('SETTINGS PAGE')),
    },
    home: const Login(),
  ));
  await tester.pumpAndSettle();
  return rig;
}

void main() {
  testWidgets('no server configured -> goes to settings', (tester) async {
    await pump(tester, (r) async => http.Response('', 500), prefs: {});
    expect(find.text('SETTINGS PAGE'), findsOneWidget);
  });

  testWidgets('stored valid session skips login', (tester) async {
    final seed = Rig((r) async => jsonRes(authJson()));
    await seed.auth.login('drv', 'p');
    SharedPreferences.setMockInitialValues({'server': 'http://srv'});
    final rig = Rig((r) async => http.Response('', 500))..store.value = seed.store.value;
    Services.configure(authService: rig.auth, apiClient: rig.api);
    PackageInfo.setMockInitialValues(
        appName: 'M+', packageName: 'x', version: '1', buildNumber: '1', buildSignature: '');
    await tester.pumpWidget(MaterialApp(
      routes: {'/delivery': (_) => const Scaffold(body: Text('DELIVERY PAGE'))},
      home: const Login(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('DELIVERY PAGE'), findsOneWidget);
  });

  testWidgets('empty fields show a message and send nothing', (tester) async {
    final rig = await pump(tester, (r) async => jsonRes(authJson()));
    expect(find.text('9.9.9'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_forward));
    await tester.pump();
    expect(find.text('İstifadəçi adı və şifrəni daxil edin!'), findsOneWidget);
    expect(rig.calls, isEmpty);
  });

  testWidgets('wrong password: message shown, password cleared, stays on login', (tester) async {
    final rig = await pump(tester, (r) async => jsonRes({'detail': 'x'}, 401));
    await tester.enterText(find.byType(TextFormField).at(0), 'drv');
    await tester.enterText(find.byType(TextFormField).at(1), 'badpass1');
    await tester.tap(find.byIcon(Icons.arrow_forward));
    await tester.pumpAndSettle();
    expect(find.text('İstifadəçi və ya şifrə yanlışdır!'), findsOneWidget);
    expect(find.text('badpass1'), findsNothing);
    expect(find.text('DELIVERY PAGE'), findsNothing);
    expect(rig.auth.isSignedIn, isFalse);
  });

  testWidgets('successful driver login opens the delivery page', (tester) async {
    final rig = await pump(tester, (r) async => jsonRes(authJson()));
    await tester.enterText(find.byType(TextFormField).at(0), ' drv ');
    await tester.enterText(find.byType(TextFormField).at(1), 'Pass1234');
    await tester.tap(find.byIcon(Icons.arrow_forward));
    await tester.pumpAndSettle();
    expect(find.text('DELIVERY PAGE'), findsOneWidget);
    expect(rig.calls.single.body, contains('"userName":"drv"')); // trimmed
  });

  testWidgets('non-driver account is refused with a message', (tester) async {
    await pump(tester, (r) async => r.url.path.endsWith('login')
        ? jsonRes(authJson(role: 1))
        : http.Response('', 204));
    await tester.enterText(find.byType(TextFormField).at(0), 'adm');
    await tester.enterText(find.byType(TextFormField).at(1), 'Pass1234');
    await tester.tap(find.byIcon(Icons.arrow_forward));
    await tester.pumpAndSettle();
    expect(find.text('Bu tətbiq yalnız sürücülər üçündür!'), findsOneWidget);
    expect(find.text('DELIVERY PAGE'), findsNothing);
  });

  testWidgets('network error message is shown', (tester) async {
    await pump(tester, (r) async => throw Exception('offline'));
    await tester.enterText(find.byType(TextFormField).at(0), 'drv');
    await tester.enterText(find.byType(TextFormField).at(1), 'Pass1234');
    await tester.tap(find.byIcon(Icons.arrow_forward));
    await tester.pumpAndSettle();
    expect(find.text('Serverə qoşulmaq mümkün olmadı!'), findsOneWidget);
  });
}
