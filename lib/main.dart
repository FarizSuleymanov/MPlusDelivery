import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:mplusdelivery/pages/backoffice/backoffice.dart';
import 'package:mplusdelivery/pages/delivery/delivery.dart';
import 'package:mplusdelivery/pages/login/Settings.dart';
import 'package:mplusdelivery/pages/login/login.dart';
import 'package:mplusdelivery/pages/login/loginnew.dart';
import 'package:mplusdelivery/pages/login/register.dart';
import 'package:mplusdelivery/theme/styles.dart';

void main() async {
  runApp(MaterialApp(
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
      '/register': (context) => const Register(),
      '/delivery': (context) => const Delivery(),
      '/backoffice': (context) => const BackOffice(),
      '/settings': (context) => const Settings(),
      '/loginnew': (context) => const LoginNew(),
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
