import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/core/services.dart';
import 'package:mplusdelivery/pages/delivery/delivery.dart';
import 'package:mplusdelivery/pages/login/login.dart';
import 'package:mplusdelivery/pages/login/settings.dart';
import 'package:mplusdelivery/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Services.init();
  runApp(MaterialApp(
    navigatorKey: Services.navigatorKey,
    scrollBehavior: MyCustomScrollBehavior(),
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: ThemeMode.system,
    title: 'M+ Delivery',
    initialRoute: '/login',
    routes: {
      '/login': (context) => const Login(),
      '/delivery': (context) => const Delivery(),
      '/settings': (context) => const Settings(),
    },
  ));
}

class MyCustomScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}
