import 'package:material_ui/material_ui.dart';

class Styles {
  static Color scaffoldBackgroundColorLightMode = const Color(0xffb3d9d8);
  static Color scaffoldBackgroundColorDarkMode = const Color(0xff001e1e);
  static Color defaultWidgetForeColor = const Color(0xff00c0c0);
  static Color defaultWidgetBackColorLigthMode = const Color(0xfffdfdfd);
  static Color defaultWidgetBackColorDarkMode = const Color(0xff012525);
  static Color defaultBorderColorLigthMode = const Color(0xfffdfdfd);
  static Color defaultBorderColorDarkMode = const Color(0xff00bfbe);
  static Color defaultScrollColor = const Color(0xb86db1b1);
  static Color defaultTextColorLigthMode = const Color(0xff0c0c0c);
  static Color defaultTextColorDarkMode = const Color(0xffe9f4f5);
  static Color defaultSelectedCar = const Color(0xffffdc4f);
  static Color scaffoldNegativeColor = const Color(0xfffd3e3c);
  static Color scaffoldPositive = const Color(0xff2029d3);
  static Color carOnTheWayStatus = const Color(0xfff0ad4e);
  static Color carDeliveredStatus = const Color(0xff5bc0de);
  static Color carFinishedStatus = const Color(0xff5cb89c);

  static double defaultPadding = 18.0;

  static BorderRadius defaultBorderRadius = BorderRadius.circular(20);

  static ScrollbarThemeData scrollbarTheme =
      const ScrollbarThemeData().copyWith(
    thumbColor: WidgetStateProperty.all(defaultScrollColor),
    thumbVisibility: const WidgetStatePropertyAll(true),
    interactive: true,
  );
  Color getCarLineStatusColor(int status) {
    switch (status) {
      case 0:
        return Colors.white;
      case 1:
        return Styles.carOnTheWayStatus;
      case 2:
        return Styles.carDeliveredStatus;
      case 3:
        return Styles.carFinishedStatus;
      case 4:
        return Styles.scaffoldNegativeColor;
      case 5:
        return Styles.defaultScrollColor;
      default:
        return Styles.defaultWidgetForeColor;
    }
  }
}
