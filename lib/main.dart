import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/core/services.dart';
import 'package:mplusdelivery/pages/delivery/delivery.dart';
import 'package:mplusdelivery/pages/login/login.dart';
import 'package:mplusdelivery/pages/login/settings.dart';
import 'package:mplusdelivery/theme/styles.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Services.init();
  runApp(MaterialApp(
    navigatorKey: Services.navigatorKey,
    scrollBehavior: MyCustomScrollBehavior(),
    theme: ThemeData(
        appBarTheme: AppBarTheme(
            backgroundColor: Styles.scaffoldBackgroundColorLightMode),
        scaffoldBackgroundColor: Styles.scaffoldBackgroundColorLightMode,
        scrollbarTheme: Styles.scrollbarTheme,
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Styles.defaultWidgetForeColor,
        )),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: Styles.defaultWidgetForeColor,
        ),
        colorScheme: ColorScheme.fromSeed(
            seedColor: Styles.defaultWidgetForeColor,
            surface: Colors.white,
            primary: Styles.defaultWidgetForeColor)),
    themeMode: ThemeMode.light,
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
