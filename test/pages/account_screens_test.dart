import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/core/services.dart';
import 'package:mplusdelivery/pages/changepassword.dart';
import 'package:mplusdelivery/pages/login/login.dart';
import 'package:mplusdelivery/pages/login/settings.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool obscured(WidgetTester tester, String label) =>
    tester.widget<TextField>(find.widgetWithText(TextField, label)).obscureText;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'server': 'http://localhost:1'});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
        appName: 'M+',
        packageName: 'x',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '');
    Services.init();
  });

  testWidgets('login: full-width button, password can be shown',
      (tester) async {
    // A short screen with the keyboard open must scroll, not overflow.
    tester.view.physicalSize = const Size(360, 340);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Login()));
    await tester.pumpAndSettle();

    expect(obscured(tester, 'Şifrə'), isTrue);
    await tester.ensureVisible(find.byTooltip('Şifrəni göstər'));
    await tester.tap(find.byTooltip('Şifrəni göstər'));
    await tester.pump();
    expect(obscured(tester, 'Şifrə'), isFalse);

    await tester.ensureVisible(find.text('Daxil ol'));
    await tester.tap(find.text('Daxil ol'));
    await tester.pump();
    expect(find.text('İstifadəçi adı və şifrəni daxil edin!'), findsOneWidget);
  });

  testWidgets('settings: shows an example and rejects a bad address',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Settings()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Məsələn: http://'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.text('Yadda saxla'));
    await tester.pump();
    expect(find.textContaining('http:// və ya https://'), findsOneWidget);
  });

  testWidgets('password rules update while typing', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ChangePassword()));
    expect(find.byIcon(Icons.check_circle), findsNothing);

    await tester.enterText(
        find.widgetWithText(TextField, 'Yeni şifrə'), 'abcdefg1');
    await tester.enterText(
        find.widgetWithText(TextField, 'Təkrar şifrə'), 'abcdefg1');
    await tester.pump();

    expect(find.byIcon(Icons.check_circle), findsNWidgets(4));
  });
}
